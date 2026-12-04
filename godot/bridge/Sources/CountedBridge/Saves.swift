import Foundation
import GameCore
import SwiftGodot

/// The list of saves: play one, start one, copy one, name one, throw one away, keep a waypoint
/// of the one being played, and start again from a waypoint. The game opens on the save played
/// last; the Guild Hall has a button that leads here.
extension Game {
    static let when: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; f.doesRelativeDateFormatting = true
        return f
    }()

    func saveSummary(_ s: SaveSlot) -> String {
        let r = s.data.roster
        guard !r.isEmpty else { return "No adventurers yet" }
        let top = r.map { $0.level }.max() ?? 1
        var parts = ["\(r.count) adventurer\(r.count == 1 ? "" : "s")", "highest level \(top)"]
        let n = s.data.cleared.count
        if n > 0 { parts.append("\(n) camp\(n == 1 ? "" : "s") cleared") }
        return parts.joined(separator: " · ")
    }

    /// Opens a save in the hall. Edda greets a guild that has not started yet, once; after that
    /// an empty guild goes straight to choosing its first adventurer.
    func play(_ id: UUID) {
        stopVoice()
        guild.play(id)
        talk = nil; note = nil; journal = false; popup = nil; macroEdit = nil; renaming = nil; deleting = nil
        selected = guild.save.roster.first?.id
        detailPane.scroll = 0
        home()
        greet()
    }

    func greet() {
        hush = false; sittingOutings = 0; sittingBeat = false; sittingGrave = false; sittingSaid = []; ledgerClosed = false
        // The town went to sleep earlier today: there is nothing to do but come back tomorrow.
        if let d = guild.save.asleep {
            if d == Sitting.day() { toNight(); return }
            guild.save.asleep = nil; guild.persist()
        }
        say(to: "scene", "intro")
        if talk == nil && guild.save.roster.isEmpty { openRecruit() }
        nudgeTrials()
    }

    func beginRename(_ id: UUID) {
        renaming = id; deleting = nil
        saveField.text = guild.slots.first { $0.id == id }?.name ?? ""
        saveField.grabFocus()
        saveField.selectAll()
    }

    func commitRename() {
        if let id = renaming { guild.renameSlot(id, to: saveField.text) }
        renaming = nil
        saveField.releaseFocus()
    }

    /// The name being typed sits over its card, where the name was.
    func placeSaveField() {
        let p = savesPane
        guard screen == .saves, let id = renaming, let i = guild.slots.firstIndex(where: { $0.id == id }) else { saveField.visible = false; return }
        let y = p.y + 10 + Double(i) * saveRow + 3 - p.scroll
        saveField.visible = y >= p.y && y + 30 <= p.y + p.h
        saveField.setPosition(V(p.x + 12, y)); saveField.setSize(V(300, 30))
    }

    var saveRow: Double { 100 }

    func paintSavesScreen() {
        let l = ui
        l.text("Counted", size.x / 2, 44, 28, grey(1), .center, width: 400)
        l.text("Saves", size.x / 2, 70, 14, dim, .center, width: 400)
        let w = min(780, size.x - 40), x = (size.x - w) / 2, y = size.y - 50
        button(nil, "‹  Guild Hall  (Esc)", x, y, 180) { [unowned self] in self.commitRename(); self.screen = .hall }
        button(nil, "Keep a waypoint of \(guild.slotName)", x + w - 330, y, 330) { [unowned self] in self.guild.keepWaypoint() }
        para(nil, "A waypoint is a copy kept as it stood, to start again from.", x + 190, y + 10, w - 190 - 340, 10, dim)
    }

    func paintSaves(_ p: Pane) {
        let l = p.layer
        var y = 10 - p.scroll
        let gold = Color(r: 1, g: 0.84, b: 0.35, a: 1), sky = Color(r: 0.55, g: 0.8, b: 1, a: 1)
        for s in guild.slots {
            defer { y += saveRow }
            guard y > -saveRow, y < p.h else { continue }
            let current = s.id == guild.slotID, waypoint = s.kept != nil
            // The copy in the list is as it was last written; the one being played is ahead of it only in memory.
            let shown = current ? SaveSlot(id: s.id, name: s.name, saved: s.saved, data: guild.save, kept: nil) : s
            let h = saveRow - 10, w = p.w - 10
            l.box(0, y, w, h, Color(r: 0.09, g: 0.08, b: 0.065, a: waypoint ? 0.6 : 0.9))
            l.edge(0, y, w, h, current ? gold.faded(0.8) : waypoint ? sky.faded(0.4) : bronze.faded(0.45), current ? 1.5 : 1)
            var tx = 14.0
            if renaming != s.id {
                l.text(s.name, tx, y + 26, 16, grey(1), clip: w - 400)
                tx += min(w - 400, Double(uiFont?.getStringSize(text: s.name, alignment: .left, width: -1, fontSize: 16).x ?? 100)) + 10
            } else { tx += 310 }
            for (on, words, c) in [(waypoint, "WAYPOINT", sky), (current, "LAST PLAYED", gold)] where on {
                let tw = Double(uiFont?.getStringSize(text: words, alignment: .left, width: -1, fontSize: 9).x ?? 60) + 12
                l.box(tx, y + 13, tw, 15, c); l.text(words, tx + tw / 2, y + 24, 9, grey(0), .center, width: tw)
                tx += tw + 6
            }
            l.text(saveSummary(shown), 14, y + 46, 12, grey(1, 0.8), clip: w - 30)
            var dx = 14.0
            for c in shown.data.roster.sorted(by: { $0.level > $1.level }).prefix(8) {
                l.oval(dx + 4, y + 60, 4, 4, fill: rgb(c.cls.info.color))
                l.text("\(c.level)", dx + 12, y + 64, 10, grey(1, 0.75))
                dx += c.level >= 10 ? 34 : 28
            }
            if shown.data.roster.count > 8 { l.text("+\(shown.data.roster.count - 8)", dx, y + 64, 10, dim) }
            l.text((waypoint ? "Kept " : "") + Game.when.string(from: s.kept ?? s.saved), 14, y + 81, 10, dim)

            // The buttons, from the right: the one that plays it, then the small ones.
            let id = s.id, by = y + (h - 30) / 2
            var bx = w - 14
            if renaming == s.id {
                bx -= 70; button(p, "Done", bx, by, 70, 30, size: 12) { [unowned self] in self.commitRename() }
                continue
            }
            if waypoint {
                bx -= 130; button(p, "Play from here", bx, by, 130, 30, size: 12) { [unowned self] in self.guild.playFrom(id); self.play(self.guild.slotID) }
            } else {
                bx -= 90; button(p, "Play", bx, by, 90, 30, primary: current, size: 12) { [unowned self] in self.play(id) }
            }
            let sure = deleting == s.id
            bx -= sure ? 128 : 66
            let dw: Double = sure ? 120 : 58
            let hot = over(p, bx, by + 2, dw, 26)
            l.box(bx, by + 2, dw, 26, sure ? Color(r: 0.5, g: 0.1, b: 0.08, a: hot ? 1 : 0.85) : grey(1, hot ? 0.2 : 0.09)); l.edge(bx, by + 2, dw, 26, red.faded(0.4))
            l.text(sure ? "Throw it away?" : "Delete", bx + dw / 2, by + 19, 11, sure ? grey(1) : Color(r: 1, g: 0.5, b: 0.45, a: 1), .center, width: dw)
            hit(p, bx, by + 2, dw, 26) { [unowned self] in
                if sure { self.deleteSave(id) } else { self.deleting = id }
            }
            if !waypoint {
                bx -= 58; button(p, "Copy", bx, by + 2, 50, 26, size: 11) { [unowned self] in if let n = self.guild.copySlot(id) { self.beginRename(n) } }
            }
            bx -= 72; button(p, "Rename", bx, by + 2, 64, 26, size: 11) { [unowned self] in self.beginRename(id) }
        }
        // An empty guild, beside the ones there are.
        let hot = over(p, 0, y, p.w - 10, 42)
        l.box(0, y, p.w - 10, 42, grey(1, hot ? 0.1 : 0.03)); l.edge(0, y, p.w - 10, 42, grey(1, 0.3))
        // Hidden, for play testing: made with Option (Alt) held down, a save may wake the sleeping town.
        let testing = Input.isKeyPressed(keycode: .alt)
        l.text(testing ? "+  New save for play testing: it may wake the town at night" : "+  New save", (p.w - 10) / 2, y + 26, 13, testing ? yellow : grey(1, 0.85), .center, width: 520)
        hit(p, 0, y, p.w - 10, 42) { [unowned self] in self.beginRename(self.guild.newSlot(mayPass: Input.isKeyPressed(keycode: .alt))) }
        y += 52
        p.tall = y + p.scroll
        scrollMark(p)
    }

    /// Throwing away the save being played opens the next one in its place.
    func deleteSave(_ id: UUID) {
        let wasCurrent = id == guild.slotID
        guild.deleteSlot(id)
        deleting = nil
        if wasCurrent { selected = guild.save.roster.first?.id; detailPane.scroll = 0 }
    }
}
