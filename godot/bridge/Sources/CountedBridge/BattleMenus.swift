import Foundation
import GameCore
import SwiftGodot

/// One line of a menu: something to click (ticked or not when it is a switch), or a rule between groups.
struct MenuRow {
    var text = ""
    var on: Bool? = nil
    var closes = false
    var act: (() -> Void)? = nil
    static let line = MenuRow()
    /// A few words of explanation between rows, not to be clicked.
    static func note(_ s: String) -> MenuRow { MenuRow(text: s) }
}

/// The menus over the ability bar: every spell and buff a character has, with what can be done with
/// the one pointed at, and the right-click menu of a bar button. Drawn by the game itself, so they
/// stay open while the fight goes on underneath.
extension Battle {
    var menuOpen: Bool { spellsOpen || barMenu != nil || partyMenu != nil }
    func closeMenus() { spellsOpen = false; barMenu = nil; partyMenu = nil }

    /// Who a back-up is standing behind right now, in a few words.
    func backupNote(_ a: Actor, _ ab: Ability) -> String {
        sim.dutyHolder(besides: a, ab).map { "\($0.name) has it" } ?? "nobody else can now, so yours"
    }

    /// Up to eight lower levels to offer, from just below your own down to where you learned it.
    func rankChoices(_ a: Actor, _ id: String) -> [Int] {
        guard let c = a.character else { return [] }
        let lo = c.learnedAt(id), hi = c.level - 1
        guard hi >= lo else { return [] }
        let step = max(1, (hi - lo + 7) / 8)
        var out = Array(stride(from: hi, through: lo, by: -step))
        if out.last != lo { out.append(lo) }
        return out
    }

    /// The switches every spell has: who it is kept up on, and how the script treats it.
    func keepRows(_ a: Actor, _ id: String, _ ab: Ability, always: Bool) -> [MenuRow] {
        guard ab.isBuff else { return [] }
        let me = a.id, plan = a.character?.buffPlan?[id] ?? []
        guard always || (ab.target == .ally && !ab.petOnly) else {
            return [.line, MenuRow(text: "Keep up", on: !plan.isEmpty) { [unowned self] in self.sim.enqueue(.buffPlan(me, id, plan.isEmpty ? ["*"] : nil)) }]
        }
        var rows: [MenuRow] = [.line, MenuRow(text: "Keep up on everyone", on: plan.contains("*")) { [unowned self] in
            self.sim.enqueue(.buffPlan(me, id, plan.contains("*") ? nil : ["*"]))
        }]
        for m in sim.characters {
            let name = m.name
            rows.append(MenuRow(text: "Keep up on \(name)", on: plan.contains(name)) { [unowned self] in
                var p = plan.filter { $0 != "*" }
                if let i = p.firstIndex(of: name) { p.remove(at: i) } else { p.append(name) }
                self.sim.enqueue(.buffPlan(me, id, p))
            })
        }
        return rows
    }

    /// A panel of rows standing on `bottom`, with an optional heading and a few words under it.
    /// A click on a row does what it says; rows that are switches show a tick when on.
    func menuPanel(_ x: Double, bottom: Double? = nil, top: Double? = nil, width w: Double, title: String? = nil, desc: String? = nil, _ rows: [MenuRow]) {
        let l = hud
        var descH = 0.0
        if let d = desc, let f = uiFont { descH = Double(f.getMultilineStringSize(text: d, alignment: .left, width: w - 20, fontSize: 10).y) + 6 }
        let head = (title != nil ? 22.0 : 0) + descH
        func noteH(_ s: String) -> Double { Double(uiFont?.getMultilineStringSize(text: s, alignment: .left, width: w - 20, fontSize: 10).y ?? 14) + 6 }
        let h = head + rows.reduce(0) { $0 + ($1.act != nil ? 21 : $1.text.isEmpty ? 7 : noteH($1.text)) } + 10
        let x = max(4, min(x, size.x - w - 4)), y = max(4, min(top ?? ((bottom ?? size.y) - h), size.y - h - 4))
        l.plaque(x, y, w, h, yellow.faded(0.7))
        l.box(x + 1, y + 1, w - 2, h - 2, Color(r: 0.07, g: 0.06, b: 0.05, a: 0.75))
        hits.append((x, y, w, h, {}))        // a click on the panel itself, between rows, does nothing
        var cy = y + 5
        if let t = title {
            l.text(t, x + 10, cy + 14, 12, yellow, clip: w - 40)
            l.text("x", x + w - 16, cy + 13, 11, dim)
            hits.append((x + w - 26, cy, 24, 20, { [unowned self] in self.closeMenus() }))
            cy += 22
        }
        if let d = desc, let f = uiFont {
            l.drawMultilineString(font: f, pos: V(x + 10, cy + 10), text: d, alignment: .left, width: w - 20, fontSize: 10, modulate: dim)
            cy += descH
        }
        for r in rows {
            guard let act = r.act else {
                if r.text.isEmpty { l.box(x + 8, cy + 3, w - 16, 1, grey(1, 0.18)); cy += 7 }
                else if let f = uiFont {
                    l.drawMultilineString(font: f, pos: V(x + 10, cy + 12), text: r.text, alignment: .left, width: w - 20, fontSize: 10, modulate: dim)
                    cy += noteH(r.text)
                }
                continue
            }
            let over = mouse.x >= x && mouse.x < x + w && mouse.y >= cy && mouse.y < cy + 21
            if over { l.box(x + 3, cy, w - 6, 21, yellow.faded(0.22)) }
            if r.on == true { l.text("✓", x + 9, cy + 15, 11, green) }
            l.text(r.text, x + 24, cy + 15, 11, grey(1, 0.95), clip: w - 30)
            let closes = r.closes
            hits.append((x, cy, w, 21, { [unowned self] in act(); if closes { self.closeMenus() } }))
            cy += 21
        }
    }

    /// The button that opens the spell menu, beside Attack.
    func spellButton(_ a: Actor, _ x: Double, _ y: Double) {
        let l = hud
        let off = a.menu + a.bar.dropFirst(10)
        l.plaque(x, y, 92, 52, yellow.faded(0.8), spellsOpen ? 2 : 1)
        l.text(spellsOpen ? "Spells ▴" : "Spells ▾", x + 46, y + 17, 11, yellow, .center, width: 92)
        l.text("and buffs", x + 46, y + 31, 9, dim, .center, width: 92)
        l.text(off.isEmpty ? "all on the bar" : "\(off.count) not on the bar", x + 46, y + 44, 9, rgb(0x6FA8FF), .center, width: 92)
        hits.append((x, y, 92, 52, { [unowned self] in let open = !self.spellsOpen; self.closeMenus(); self.spellsOpen = open }))
        spellsAt = x
        // Until this adventurer's menu has been opened in this battle, what is only in it is named
        // above the button, which glows: a spell that is not on the bar is otherwise easy to miss.
        if spellsOpen { spellsSeen.insert(a.id) }
        let names = off.compactMap { Abilities.all[$0]?.name }
        guard !names.isEmpty, !spellsSeen.contains(a.id), !menuOpen, let f = uiFont else { return }
        let beat = 0.5 + 0.5 * sin(clock * 4)
        l.edge(x - 2, y - 2, 96, 56, yellow.faded(0.35 + 0.65 * beat), 2)
        let said = names.count == 1 ? "\(names[0]) is only in here" : names.count == 2 ? "\(names[0]) and \(names[1]) are only in here"
            : "\(names[0]), \(names[1]) and \(names.count - 2) more are only in here"
        let tw = Double(f.getStringSize(text: said, alignment: .left, width: -1, fontSize: 11).x) + 18
        let bx = max(6, min(x + 46 - tw / 2, size.x - tw - 6)), by = y - 30
        l.plaque(bx, by, tw, 22, yellow.faded(0.9))
        l.box(bx + 1, by + 1, tw - 2, 20, grey(0, 0.55))
        l.text(said, bx + tw / 2, by + 15, 11, yellow, .center, width: tw)
        l.text("▾", x + 46, y - 1, 10, yellow, .center, width: 20)
        hits.append((bx, by, tw, 22, { [unowned self] in self.closeMenus(); self.spellsOpen = true }))
    }

    /// Whatever menu is open, drawn last so it lies over everything and takes the click first.
    func paintMenus(_ ctrl: Actor?) {
        guard menuOpen else { return }
        // A click anywhere off the menu closes it and goes no further.
        hits.append((0, 0, size.x, size.y, { [unowned self] in self.closeMenus() }))
        if let id = partyMenu, let who = sim.actor(id), let r = partyRects.first(where: { $0.id == id }) { partyOptions(who, x: r.x + r.w + 6, top: r.y) }
        else if partyMenu != nil { partyMenu = nil }
        guard spellsOpen || barMenu != nil else { return }
        guard let a = ctrl, a.alive else { spellsOpen = false; barMenu = nil; return }
        let bottom = size.y - 68
        if let id = barMenu, let ab = Abilities.all[id], let slot = barRects.first(where: { $0.id == id }) { barOptions(a, id, ab, x: slot.x, bottom: bottom) }
        else if barMenu != nil { barMenu = nil }
        if spellsOpen { spellList(a, bottom: bottom) }
    }

    /// The right-click menu of a party frame: how much of their script runs when you are not driving
    /// them, and how much mana they keep back.
    func partyOptions(_ a: Actor, x: Double, top: Double) {
        let me = a.id
        var rows: [MenuRow] = [.note("When you are not driving \(a.name):")]
        for t in Tactics.allCases {
            rows.append(MenuRow(text: "\(t.label): \(t.help)", on: sim.tactics(a) == t, closes: true) { [unowned self] in self.sim.enqueue(.tactics(me, t)) })
        }
        if a.maxMana > 0 {
            rows.append(.line)
            rows.append(.note("Mana kept back for heals, crowd control and debuffs. Damage cast unasked waits until mana is above it; a spell's own menu can move it to the other side."))
            rows.append(MenuRow(text: "The usual for a \(a.character?.cls.rawValue ?? "caster") (\(sim.usualReserve(a))%)", on: a.character?.reserve == nil, closes: true) { [unowned self] in self.sim.enqueue(.reserve(me, nil)) })
            for p in [0, 25, 50, 75] {
                rows.append(MenuRow(text: p == 0 ? "Nothing kept back" : "Keep \(p)%", on: a.character?.reserve == p, closes: true) { [unowned self] in self.sim.enqueue(.reserve(me, p)) })
            }
        }
        menuPanel(x, top: top, width: 470, title: a.name, rows)
    }

    /// The spell menu: the list on the left, and what can be done with the pointed-at spell on the right.
    func spellList(_ a: Actor, bottom: Double) {
        let l = hud
        // Those not on the numbered bar first, then the bar, so every spell can be found in one place.
        let ids = (a.menu + a.bar.dropFirst(10) + a.bar.prefix(10)).filter { Abilities.all[$0] != nil }
        guard !ids.isEmpty else { spellsOpen = false; return }
        let sel = spellSel.flatMap { ids.contains($0) ? $0 : nil } ?? ids[0]
        let shown = min(ids.count, 16)
        spellScroll = max(0, min(spellScroll, ids.count - shown))
        let w = 220.0, h = Double(shown) * 23 + 8
        let x = max(4, min(spellsAt, size.x - w - 280)), y = bottom - h
        l.plaque(x, y, w, h, yellow.faded(0.7))
        l.box(x + 1, y + 1, w - 2, h - 2, Color(r: 0.07, g: 0.06, b: 0.05, a: 0.75))
        hits.append((x, y, w, h, {}))
        spellRect = (x, y, w, h)
        var hover: String?
        for (i, id) in ids[spellScroll..<(spellScroll + shown)].enumerated() {
            guard let ab = Abilities.all[id] else { continue }
            let ry = y + 4 + Double(i) * 23
            let cd = sim.cooldownLeft(a, ab), cost = sim.cost(a, ab)
            let over = mouse.x >= x && mouse.x < x + w && mouse.y >= ry && mouse.y < ry + 23
            if id == sel { l.box(x + 3, ry, w - 6, 22, yellow.faded(0.25)) } else if over { l.box(x + 3, ry, w - 6, 22, yellow.faded(0.1)) }
            if !(a.character?.buffPlan?[id] ?? []).isEmpty { l.text("✓", x + 7, ry + 15, 10, green) }
            l.text(sim.spell(a, ab).name, x + 20, ry + 15, 11, grey(1), clip: w - 70)
            l.text(cd > 0 ? "\(Int(cd.rounded(.up)))s" : cost > 0 ? "\(Int(cost))" : "", x + w - 20, ry + 15, 10, cd > 0 ? orange : rgb(0x6FA8FF), .right, width: 60)
            l.text("▸", x + w - 15, ry + 14, 9, dim)
            if over { hover = id }
            hits.append((x, ry, w, 23, { [unowned self] in self.spellSel = id }))
        }
        if ids.count > shown {
            // More than fit: a thumb down the right edge, moved with the wheel.
            let th = (h - 8) * Double(shown) / Double(ids.count)
            l.box(x + w - 4, y + 4 + (h - 8 - th) * Double(spellScroll) / Double(ids.count - shown), 2, th, grey(1, 0.4))
        }
        // Pointing selects at once. Only a pointer heading right, toward the options, waits a moment,
        // so crossing other rows on the way there does not switch spell.
        if hover != spellHover { spellHover = hover; spellHoverAt = clock }
        let dx = mouse.x - spellMouse.x, dy = abs(mouse.y - spellMouse.y)
        if dx > 1 && dx > dy * 0.6 { spellAimAt = clock }
        spellMouse = mouse
        if let hv = hover, clock - spellAimAt > 0.15 || clock - spellHoverAt > 0.3 { spellSel = hv }
        if let ab = Abilities.all[sel] { spellOptions(a, sel, ab, x: x + w + 6, bottom: bottom) }
    }

    func spellOptions(_ a: Actor, _ id: String, _ ab: Ability, x: Double, bottom: Double) {
        let me = a.id
        let group = ab.target == .ally && !ab.petOnly
        var rows: [MenuRow] = []
        if group {
            for m in sim.characters where m.alive {
                let on = m.id
                rows.append(MenuRow(text: "Cast on \(m.name)", closes: true) { [unowned self] in self.cast(id: id, on: on) })
            }
        }
        if group || ab.petOnly {
            for p in sim.pets(of: a) {
                let on = p.id
                rows.append(MenuRow(text: "Cast on \(p.name)", closes: true) { [unowned self] in self.cast(id: id, on: on) })
            }
        } else { rows.append(MenuRow(text: "Cast", closes: true) { [unowned self] in self.cast(id: id) }) }
        rows += keepRows(a, id, ab, always: false)
        rows.append(.line)
        let backup = a.character?.scriptBackup?.contains(id) ?? false
        rows.append(MenuRow(text: backup ? "Back-up only (\(backupNote(a, ab)))" : "Back-up only: leave it to others who have it", on: backup) { [unowned self] in self.sim.enqueue(.scriptBackup(me, id)) })
        if sim.cost(a, ab) > 0 { rows.append(MenuRow(text: "Waits for the mana reserve", on: sim.waitsForReserve(a, ab)) { [unowned self] in self.sim.enqueue(.reserveFlip(me, id)) }) }
        if !(a.character?.onBar(id) ?? true) { rows.append(MenuRow(text: "Put on the bar", on: false) { [unowned self] in self.sim.enqueue(.bar(me, id)) }) }
        menuPanel(x, bottom: bottom, width: 270, title: sim.spell(a, ab).name, desc: ab.desc, rows)
    }

    /// The right-click menu of a bar button: how the script treats the spell, who it is kept up on, and how hard it is cast.
    func barOptions(_ a: Actor, _ id: String, _ ab: Ability, x: Double, bottom: Double) {
        let me = a.id
        let auto = a.character?.autoUse?.contains(id) ?? false, off = a.character?.scriptOff?.contains(id) ?? false
        let backup = a.character?.scriptBackup?.contains(id) ?? false
        var rows: [MenuRow] = [
            MenuRow(text: "Auto-repeat when ready", on: auto) { [unowned self] in self.sim.enqueue(.autoUse(me, id)) },
            MenuRow(text: "Never cast by itself (only when I press it)", on: off) { [unowned self] in self.sim.enqueue(.scriptOff(me, id)) },
            MenuRow(text: backup ? "Back-up only (\(backupNote(a, ab)))" : "Back-up only: leave it to others who have it", on: backup) { [unowned self] in self.sim.enqueue(.scriptBackup(me, id)) },
        ]
        if sim.cost(a, ab) > 0 { rows.append(MenuRow(text: "Waits for the mana reserve", on: sim.waitsForReserve(a, ab)) { [unowned self] in self.sim.enqueue(.reserveFlip(me, id)) }) }
        rows.append(MenuRow(text: "Move to the spell menu", on: false, closes: true) { [unowned self] in self.sim.enqueue(.bar(me, id)) })
        rows += keepRows(a, id, ab, always: true)
        rows.append(.line)
        let now = sim.castLevel(a, ab)
        rows.append(MenuRow(text: "Full power (level \(a.level))", on: now >= a.level, closes: true) { [unowned self] in self.sim.enqueue(.rank(me, id, nil)) })
        for lv in rankChoices(a, id) {
            rows.append(MenuRow(text: "Cast as level \(lv)", on: now == lv, closes: true) { [unowned self] in self.sim.enqueue(.rank(me, id, lv)) })
        }
        menuPanel(x, bottom: bottom, width: 320, title: sim.spell(a, ab).name, desc: ab.desc, rows)
    }
}
