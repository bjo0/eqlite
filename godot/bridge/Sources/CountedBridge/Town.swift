import Foundation
import GameCore
import SwiftGodot

/// Fordwatch: who is in town and what they want, talking to them, and the journal beside it.
/// The talking itself is shared with the battle (Telling.swift); here what is said is paid for
/// and written into the save at once.
extension Game: Teller {
    var cards: Layer { card }
    var placeName: String { "Fordwatch" }
    var partyLevel: Int { guild.topLevel }
    var quests: QuestLog {
        get { guild.save.story ?? QuestLog() }
        set { guild.save.story = newValue }
    }

    /// Outside a battle a reward is handed over as it is earned, and the save is written.
    func told(_ news: [String]) -> [String] {
        let paid = guild.payRewards()
        guild.persist()
        return paid
    }
    func storyChanged() { guild.persist() }
    var canFold: Bool { false }

    /// From the journal straight to the adventure screen, with the place a quest wants already chosen.
    func goPlace(_ sc: String) -> (() -> Void)? {
        { [unowned self] in
            self.endTalk(); self.journal = false; self.stopVoice()
            self.openAdventure()
            guard self.screen == .adventure, World.scenario(sc) != nil else { return }
            self.scenarioID = sc
            self.fit(self.scenario)
            self.showChosen = true
        }
    }

    /// The journal is a sidebar down the right of the town, as wide as the window allows.
    var townRight: Double { max(280, min(360, size.x - townLeft - 420)) }

    var townLeft: Double { 250 }

    /// The next chapter of the account that has come due and not been read, if any.
    var unreadChapter: Note? {
        let log = quests
        return Story.chapters.first { Story.test($0.when, log, level: partyLevel) && !log.has("read." + $0.note.id) }?.note
    }

    func open(chapter n: Note) {
        quests.set("read." + n.id)
        guild.persist()
        openNote(n)
    }

    /// Walking into town. A chapter that has come due is put in front of the player, once.
    func openTown() {
        guard !guild.save.roster.isEmpty else { return }
        screen = .town
        journalPane.scroll = 0
        if let n = unreadChapter { open(chapter: n) }
    }

    /// The keys while a card is up: a number asks about that thing, Esc puts the card away.
    func storyKey(_ code: Key) {
        if note != nil {
            if code == .escape || code == .enter || code == .kpEnter || code == .space { closeNote() }
            return
        }
        if let t = talk {
            if code == .escape { endTalk() }
            else if let i = [Key.key1, .key2, .key3, .key4, .key5, .key6, .key7, .key8, .key9].firstIndex(of: code), i < t.options.count { say(to: t.npc, t.options[i]) }
            return
        }
        if journal, code == .escape || code == .j { journal = false; stopVoice() }
    }

    func paintTown() {
        let l = ui
        let w = townLeft
        l.box(0, 0, w, size.y, grey(0, 0.25))
        l.text("Fordwatch", 14, 34, 20, grey(1))
        var y = 44.0
        y += para(nil, "The last toll town on the Orl, between the orc hills and the drowned city.", 14, y, w - 28, 10, dim) + 12

        let log = quests
        let here = Story.inTown(log, level: partyLevel)
        let foot: Double = 12 + 34 + 8 + (unreadChapter != nil ? 56 : 0) + 30
        let rowH = max(26, min(44, (size.y - y - foot) / Double(max(1, here.count))))
        for (i, n) in here.enumerated() {
            let hot = over(nil, 8, y, w - 16, rowH - 2)
            if talk?.npc == n.id { l.box(8, y, w - 16, rowH - 2, rgb(0x3478F6, 0.3)) } else if hot { l.box(8, y, w - 16, rowH - 2, grey(1, 0.07)) }
            let mid = y + rowH / 2
            l.oval(20, mid - 1, 5, 5, fill: rgb(n.color))
            l.text(n.name, 32, mid - 1, 13, grey(1), clip: w - 96)
            if rowH >= 36 { l.text(n.title, 32, mid + 13, 10, dim, clip: w - 80) }
            if i < 9 { l.text("\(i + 1)", w - 14, mid + 13, 9, grey(1, 0.3), .right, width: 20) }
            let mark = Story.mark(n, log, level: partyLevel)
            if !mark.isEmpty { l.text(mark, w - 16, mid + 4, 18, yellow, .right, width: 30) }
            if Story.isNew(n, log) {
                let nx = w - (mark.isEmpty ? 48 : 70)
                l.box(nx, mid - 12, 30, 14, green); l.text("NEW", nx + 15, mid - 2, 9, grey(0), .center, width: 30)
            }
            let id = n.id
            hit(nil, 8, y, w - 16, rowH - 2) { [unowned self] in self.say(to: id) }
            y += rowH
        }
        // The key to the marks beside the names.
        y += 6
        l.text("!", 16, y + 12, 13, yellow); l.text("work", 26, y + 11, 10, dim)
        l.text("?", 62, y + 12, 13, yellow); l.text("report", 73, y + 11, 10, dim)
        l.box(118, y + 1, 30, 13, green); l.text("NEW", 133, y + 11, 9, grey(0), .center, width: 30); l.text("not yet met", 153, y + 11, 10, dim)

        var by = size.y - 12 - 34
        button(nil, "‹  Guild Hall  (Esc)", 10, by, w - 20) { [unowned self] in self.endTalk(); self.screen = .hall }
        if let n = unreadChapter {
            by -= 56
            let hot = over(nil, 10, by, w - 20, 48)
            l.box(10, by, w - 20, 48, Color(r: 0.62, g: 0.45, b: 0.12, a: hot ? 1 : 0.88)); l.edge(10, by, w - 20, 48, rgb(0xFFD24A))
            l.text("Read on", 20, by + 19, 13, grey(1))
            l.text(n.title, 20, by + 36, 10, grey(1, 0.9), clip: w - 40)
            hit(nil, 10, by, w - 20, 48) { [unowned self] in self.open(chapter: n) }
        }

        let jx = size.x - townRight
        l.box(jx, 0, townRight, size.y, grey(0, 0.25))
        l.text("Journal", jx + 14, 34, 17, grey(1))
        if talk == nil && note == nil {
            let mid = townLeft + (jx - townLeft) / 2, mw = min(420, jx - townLeft - 40)
            l.text("Who do you want to speak to?", mid, size.y / 2 - 14, 17, dim, .center, width: mw)
            para(nil, "Click someone on the left, or press their number. The journal on the right lists the work in hand and takes you to where it is.", mid - mw / 2, size.y / 2 + 4, mw, 11, dim)
        }
    }

    /// The journal as a page of the town screen: the same paragraphs the card shows in a battle.
    func paintJournalPane(_ p: Pane) {
        let l = p.layer
        l.box(0, 0, p.w, p.h, Color(r: 0.09, g: 0.08, b: 0.065, a: 0.9)); l.edge(0, 0, p.w, p.h, bronze.faded(0.5))
        var y = 14 - p.scroll
        for q in journalBody() {
            let x = 14 + q.indent, w = p.w - 34 - q.indent
            let h = para(p, q.text, x, y, w, q.size, q.color, draw: false)
            if y + h > 0 && y < p.h {
                if let act = q.act {
                    if over(p, 6, y - 2, p.w - 16, h + 4) { l.box(6, y - 2, p.w - 16, h + 4, yellow.faded(0.16)) }
                    hit(p, 6, y - 2, p.w - 16, h + 4, act)
                }
                para(p, q.text, x, y, w, q.size, q.color)
            }
            y += h + q.gap
        }
        p.tall = y + p.scroll + 10
        scrollMark(p)
    }
}
