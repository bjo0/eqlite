import Foundation
import GameCore
import SwiftGodot

/// One row of a menu that drops from something clicked.
struct PopRow {
    var text: String
    var on = false
    /// The menu stays up after this row is clicked: a list where several may be ticked.
    var keep = false
    var act: (() -> Void)? = nil
    /// A thin line between groups of rows.
    static let line = PopRow(text: "")
}

/// What can be changed on an adventurer's card: which abilities sit on the bar, the buffs kept up
/// unasked, the level a spell is cast at, the script, the hotkeys, and where they stand in a fight.
/// Every change is written to the save as it is made.
extension Game {
    /// Changes the adventurer being looked at, and saves.
    func edit(_ change: (inout Hero) -> Void) {
        guard let i = guild.index(of: selected) else { return }
        change(&guild.save.roster[i])
        guild.persist()
    }

    var shown: Hero? { guild.index(of: selected).map { guild.save.roster[$0] } }

    // MARK: Menus

    /// Opens a menu just under a rectangle given in the pane's own measure. The rows are asked for
    /// again each frame, so a tick shows as soon as it is made.
    func openMenu(_ p: Pane?, _ x: Double, _ y: Double, _ w: Double, _ rows: @escaping () -> [PopRow]) {
        popup = ((p?.x ?? 0) + x, (p?.y ?? 0) + y, w, rows)
    }

    func paintPopup() {
        guard let m = popup else { return }
        let l = top
        let rows = m.rows()
        hits.append((0, 0, size.x, size.y, { [unowned self] in self.popup = nil }))
        let rowH = min(24.0, (size.y - 20) / Double(max(1, rows.count)))
        let fs = rowH >= 22 ? 12 : 10
        let h = Double(rows.count) * rowH + 8
        let x = max(6, min(m.x, size.x - m.w - 6))
        let y = m.y + h > size.y - 6 ? max(6, size.y - 6 - h) : m.y
        l.box(x, y, m.w, h, Color(r: 0.11, g: 0.1, b: 0.085, a: 1)); l.edge(x, y, m.w, h, rgb(0xC8A860), 1)
        var cy = y + 4
        for r in rows {
            if r.text.isEmpty { l.box(x + 8, cy + rowH / 2, m.w - 16, 1, grey(1, 0.18)); cy += rowH; continue }
            if r.act != nil && mouse.x >= x && mouse.x < x + m.w && mouse.y >= cy && mouse.y < cy + rowH { l.box(x + 3, cy, m.w - 6, rowH, grey(1, 0.14)) }
            if r.on { l.text("✓", x + 9, cy + rowH / 2 + Double(fs) * 0.36, fs, green) }
            l.text(r.text, x + 26, cy + rowH / 2 + Double(fs) * 0.36, fs, grey(1, r.act == nil ? 0.5 : r.on ? 1 : 0.9), clip: m.w - 34)
            if let act = r.act {
                let keep = r.keep
                hits.append((x, cy, m.w, rowH, { [unowned self] in act(); if !keep { self.popup = nil } }))
            }
            cy += rowH
        }
    }

    // MARK: Small parts

    /// A box showing what is chosen, with a mark that it opens a menu.
    func pick(_ p: Pane, _ words: String, _ x: Double, _ y: Double, _ w: Double, h: Double = 22, color: Color = grey(1, 0.95), size: Int = 11, menuWidth: Double? = nil, rows: @escaping () -> [PopRow]) {
        let l = p.layer
        let hot = over(p, x, y, w, h)
        l.box(x, y, w, h, grey(1, hot ? 0.2 : 0.1)); l.edge(x, y, w, h, grey(1, 0.3))
        l.text(words, x + 7, y + h / 2 + Double(size) * 0.36, size, color, clip: w - 26)
        l.text("▾", x + w - 15, y + h / 2 + 4, 10, grey(1, 0.6))
        hit(p, x, y, w, h) { [unowned self] in self.openMenu(p, x, y + h + 2, max(w, menuWidth ?? w), rows) }
    }

    /// A small square button with one mark on it.
    func key(_ p: Pane, _ mark: String, _ x: Double, _ y: Double, on: Bool = true, w: Double = 22, h: Double = 22, _ act: @escaping () -> Void) {
        let l = p.layer
        let hot = on && over(p, x, y, w, h)
        l.box(x, y, w, h, grey(1, on ? (hot ? 0.24 : 0.1) : 0.04)); l.edge(x, y, w, h, grey(1, on ? 0.3 : 0.12))
        l.text(mark, x + w / 2, y + h / 2 + 4.5, 12, grey(1, on ? 1 : 0.3), .center, width: w)
        if on { hit(p, x, y, w, h, act) }
    }

    /// A number with a button either side of it.
    func stepper(_ p: Pane, _ words: String, _ x: Double, _ y: Double, _ w: Double, color: Color = grey(1, 0.95), down: (() -> Void)?, up: (() -> Void)?) {
        key(p, "−", x, y, on: down != nil) { down?() }
        p.layer.text(words, x + w / 2, y + 15, 11, color, .center, width: w - 48)
        key(p, "+", x + w - 22, y, on: up != nil) { up?() }
    }

    // MARK: Abilities

    func setPlan(_ id: String, _ names: [String]) {
        edit { c in
            var plan = c.buffPlan ?? [:]
            plan[id] = names.isEmpty ? nil : names
            c.buffPlan = plan
        }
    }

    func buffRows(_ id: String) -> [PopRow] {
        let plan = shown?.buffPlan?[id] ?? []
        var rows = [PopRow(text: "Off", on: plan.isEmpty) { [unowned self] in self.setPlan(id, []) },
                    PopRow(text: "Everyone who comes along", on: plan.contains("*")) { [unowned self] in self.setPlan(id, ["*"]) },
                    PopRow.line]
        for m in guild.save.roster {
            let name = m.name
            rows.append(PopRow(text: name, on: plan.contains(name), keep: true) { [unowned self] in
                var now = (self.shown?.buffPlan?[id] ?? []).filter { $0 != "*" }
                if let i = now.firstIndex(of: name) { now.remove(at: i) } else { now.append(name) }
                self.setPlan(id, now)
            })
        }
        return rows
    }

    func abilitiesPanel(_ p: Pane, _ c: Hero, _ x: Double, _ y: Double, _ w: Double) -> Double {
        let l = p.layer
        return panel(p, "Abilities", x, y, w) { draw, px, py, pw in
            var cy = py
            cy += self.para(p, "Everything you know is ready in a zone. Ticked abilities sit on the numbered bar (the first ten get a key); the rest are in the Spells menu beside it.", px, cy, pw, 10, dim, draw: draw) + 8
            let unread = c.unread ?? []
            if !unread.isEmpty {
                let h = self.para(p, "New since you last looked: " + unread.compactMap { Abilities.all[$0]?.name }.joined(separator: ", "), px, cy, pw - 90, 12, yellow, draw: draw)
                if draw { self.button(p, "Got it", px + pw - 78, cy - 2, 78, 24, size: 11) { [unowned self] in self.edit { $0.unread = nil } } }
                cy += max(h, 24) + 8
            }
            for id in c.itemAbilities {
                guard let ab = Abilities.all[id] else { continue }
                if draw { l.text("\(ab.name) · from gear", px + 48, cy + 12, 12, yellow) }
                cy += 16
                cy += self.para(p, ab.desc, px + 48, cy, pw - 48, 10, dim, draw: draw) + 7
            }
            if let pr = c[.weapon]?.proc {
                if draw { l.text("\(pr.name) · weapon proc" + (c.proc == nil ? " (needs level \(c[.weapon]?.procLevel ?? 1))" : ""), px + 48, cy + 12, 12, yellow) }
                cy += 16
                cy += self.para(p, pr.desc, px + 48, cy, pw - 48, 10, dim, draw: draw) + 7
            }
            let rw = 210.0, rx = px + pw - rw
            let fresh = unread.isEmpty ? [] : c.learned(since: 0)
            for (id, lv) in c.cls.info.abilities {
                guard let ab = Abilities.all[id] else { continue }
                let known = lv <= c.level, isNew = unread.contains(id)
                // A row out of sight is measured and not drawn.
                let show = draw && cy < p.h && cy > -120
                if show {
                    if known {
                        // The tick: on the numbered bar, or in the Spells menu.
                        let on = c.onBar(id), hot = self.over(p, px, cy, 16, 16)
                        l.box(px + 1, cy + 1, 14, 14, on ? rgb(0x3478F6, hot ? 1 : 0.85) : grey(1, hot ? 0.2 : 0.08)); l.edge(px + 1, cy + 1, 14, 14, grey(1, 0.4))
                        if on { l.text("✓", px + 3, cy + 13, 11, grey(1)) }
                        self.hit(p, px - 2, cy - 2, 20, 20) { [unowned self] in
                            self.edit { c in var pins = c.barPins ?? [:]; pins[id] = !on; c.barPins = pins }
                        }
                    }
                    l.text("\(lv)", px + 40, cy + 12, 11, dim, .right, width: 22)
                    l.text(ab.name + (isNew ? "  · new" : ""), px + 48, cy + 12, 12, isNew ? yellow : grey(1, known ? 1 : 0.5))
                    if known { l.text(self.abilityStats(ab, c), px + pw, cy + 12, 9, dim, .right, width: 220) }
                }
                var left = cy + 16, right = cy + 20
                left += self.para(p, ab.desc, px + 48, left, pw - 48 - rw - 14, 10, grey(1, known ? 0.6 : 0.35), draw: show)
                // Newly learned: where it has gone, how to use it and why, until "Got it".
                if isNew, let n = fresh.first(where: { $0.id == id }) {
                    left += 2 + self.para(p, [n.place, n.how, n.why].filter { !$0.isEmpty }.joined(separator: " "), px + 48, left + 2, pw - 48 - rw - 14, 10, yellow.faded(0.9), draw: show)
                }
                if known && ab.isBuff {
                    let plan = c.buffPlan?[id] ?? []
                    let words = plan.isEmpty ? "auto-buff: off" : plan.contains("*") ? "auto-buff: everyone" : "auto-buff: " + plan.joined(separator: ", ")
                    if show { self.pick(p, words, rx, right, rw, h: 20, color: plan.isEmpty ? grey(1, 0.6) : green, size: 10, menuWidth: 230, rows: { [unowned self] in self.buffRows(id) }) }
                    right += 24
                }
                if known, let note = c.buffPairNote(id) {
                    right += self.para(p, note, rx, right, rw, 9, green, draw: show, align: .right) + 4
                }
                if lv < c.level && (ab.spell || ab.mpl > 0) {
                    let at = c.castLevel(id), top = c.level
                    if show {
                        self.stepper(p, at < top ? "cast as level \(at)" : "full power", rx + rw - 170, right, 170, color: at < top ? yellow : grey(1, 0.6),
                                     down: at > lv ? { [unowned self] in self.edit { $0.setRank(id, at - 1) } } : nil,
                                     up: at < top ? { [unowned self] in self.edit { $0.setRank(id, at + 1) } } : nil)
                    }
                    right += 26
                }
                cy = max(left, right) + 7
            }
            return cy - py
        }
    }

    // MARK: Hotkeys

    func hotkeysPanel(_ p: Pane, _ c: Hero, _ x: Double, _ y: Double, _ w: Double) -> Double {
        let l = p.layer
        return panel(p, "Hotkeys: your own commands for when you are driving \(c.name)", x, y, w) { draw, px, py, pw in
            var cy = py
            cy += self.para(p, "Each hotkey runs a list of slash commands in order. Give it a key, a trigger, or both. A hotkey's key overrides the built-in use of that key.", px, cy, pw, 10, dim, draw: draw) + 8
            for m in c.macros ?? [] {
                let id = m.id
                let lines = m.lines.joined(separator: "\n")
                let th = self.para(p, lines, px + 190, cy + 3, pw - 190 - 110, 10, grey(1, 0.75), draw: false)
                let h = max(40, th + 10)
                if draw {
                    l.box(px, cy, pw, h, grey(1, 0.04))
                    l.text(m.name.isEmpty ? "(no name)" : m.name, px + 8, cy + 16, 12, grey(1), clip: 130)
                    if !m.key.isEmpty { l.box(px + 148, cy + 5, 26, 18, grey(1, 0.12)); l.edge(px + 148, cy + 5, 26, 18, grey(1, 0.3)); l.text(m.key.uppercased(), px + 161, cy + 18, 11, yellow, .center, width: 26) }
                    l.text(m.trigger.label, px + 8, cy + 31, 9, dim, clip: 176)
                    self.para(p, lines, px + 190, cy + 3, pw - 190 - 110, 10, grey(1, 0.75))
                    self.button(p, "Edit", px + pw - 100, cy + 6, 62, 24, size: 11) { [unowned self] in self.openMacro(id) }
                    self.key(p, "×", px + pw - 30, cy + 7) { [unowned self] in self.edit { $0.macros?.removeAll { $0.id == id } } }
                }
                cy += h + 4
            }
            if draw {
                self.button(p, "Add hotkey", px, cy + 2, 110, 26, size: 11) { [unowned self] in
                    let m = Macro(name: "Open", text: "/assist\n/attack on")
                    self.edit { $0.macros = ($0.macros ?? []) + [m] }
                    self.openMacro(m.id)
                }
                self.button(p, self.showCommands ? "Hide commands" : "Show commands", px + 118, cy + 2, 130, 26, size: 11) { [unowned self] in self.showCommands.toggle() }
            }
            cy += 32
            if self.showCommands { cy += self.para(p, Macro.help, px, cy + 4, pw, 10, dim, draw: draw) + 8 }
            return cy - py
        }
    }

    /// The card for one hotkey: its name, its key, when it fires by itself, and its commands.
    func openMacro(_ id: UUID) {
        guard let m = shown?.macros?.first(where: { $0.id == id }) else { return }
        macroEdit = id
        macroName.text = m.name; macroKey.text = m.key; macroText.text = m.text
        popup = nil
    }

    func closeMacro() {
        guard let id = macroEdit else { return }
        let name = macroName.text.trimmingCharacters(in: .whitespaces), key = String(macroKey.text.trimmingCharacters(in: .whitespaces).suffix(1)), text = macroText.text
        edit { c in
            guard let i = c.macros?.firstIndex(where: { $0.id == id }) else { return }
            c.macros?[i].name = name; c.macros?[i].key = key; c.macros?[i].text = text
        }
        macroEdit = nil
        for f in [macroName, macroKey] as [Control] { f.releaseFocus() }
        macroText.releaseFocus()
    }

    var macroCard: (x: Double, y: Double, w: Double, h: Double) { ((size.x - 560) / 2, max(10, (size.y - 330) / 2), 560, 330) }

    func placeMacro() {
        let on = macroEdit != nil && screen == .hall
        macroName.visible = on; macroKey.visible = on; macroText.visible = on
        guard on else { return }
        let k = macroCard
        macroName.setPosition(V(k.x + 24, k.y + 78)); macroName.setSize(V(200, 30))
        macroKey.setPosition(V(k.x + 236, k.y + 78)); macroKey.setSize(V(50, 30))
        macroText.setPosition(V(k.x + 24, k.y + 140)); macroText.setSize(V(k.w - 48, 120))
    }

    func paintMacro() {
        guard let id = macroEdit, screen == .hall, let m = shown?.macros?.first(where: { $0.id == id }) else { return }
        let l = card, k = macroCard
        drawOn = card
        defer { drawOn = nil }
        hits.append((0, 0, size.x, size.y, {}))
        l.box(0, 0, size.x, size.y, grey(0, 0.6))
        l.box(k.x, k.y, k.w, k.h, Color(r: 0.09, g: 0.075, b: 0.055, a: 1)); l.edge(k.x, k.y, k.w, k.h, rgb(0xC8A860), 1.5)
        l.text("Hotkey", k.x + 24, k.y + 36, 18, rgb(0xFFD24A))
        l.text("NAME", k.x + 24, k.y + 70, 9, dim); l.text("KEY", k.x + 236, k.y + 70, 9, dim); l.text("FIRES BY ITSELF", k.x + 320, k.y + 70, 9, dim)
        l.text("COMMANDS, ONE TO A LINE", k.x + 24, k.y + 132, 9, dim)
        // The trigger is a menu, drawn here by hand as the panes' own are.
        let tx = k.x + 320, ty = k.y + 78, tw = k.w - 320 - 24
        let hot = over(nil, tx, ty, tw, 30)
        l.box(tx, ty, tw, 30, grey(1, hot ? 0.2 : 0.1)); l.edge(tx, ty, tw, 30, grey(1, 0.3))
        l.text(m.trigger.label, tx + 8, ty + 20, 11, grey(1, 0.95), clip: tw - 28); l.text("▾", tx + tw - 16, ty + 19, 10, grey(1, 0.6))
        hits.append((tx, ty, tw, 30, { [unowned self] in
            self.openMenu(nil, tx, ty + 32, tw) { [unowned self] in
                let now = self.shown?.macros?.first(where: { $0.id == id })?.trigger
                return MacroTrigger.allCases.map { t in PopRow(text: t.label, on: t == now) { [unowned self] in
                    self.edit { c in if let i = c.macros?.firstIndex(where: { $0.id == id }) { c.macros?[i].trigger = t } }
                } }
            }
        }))
        button(nil, "Done", k.x + k.w - 24 - 120, k.y + k.h - 52, 120, 32, primary: true) { [unowned self] in self.closeMacro() }
        button(nil, "Delete this hotkey", k.x + 24, k.y + k.h - 52, 160, 32, size: 12) { [unowned self] in
            self.macroEdit = nil
            self.edit { $0.macros?.removeAll { $0.id == id } }
        }
    }

    // MARK: Script

    func scriptActions(_ c: Hero) -> [String] {
        c.cls.info.abilities.map { $0.0 } + c.itemAbilities + [Special.pull, Special.stand, Special.heal, Special.tap, Special.dots, Special.root]
    }

    func scriptPanel(_ p: Pane, _ c: Hero, _ x: Double, _ y: Double, _ w: Double) -> Double {
        let l = p.layer
        return panel(p, "Script: what \(c.name) does when you are not driving", x, y, w) { draw, px, py, pw in
            var cy = py
            cy += self.para(p, "Checked top to bottom several times a second; the first rule that applies and is ready fires. With no rule firing, melee characters attack the party's target and everyone else holds formation. Rules for abilities not yet learned are skipped.", px, cy, pw, 10, dim, draw: draw) + 10

            if draw {
                l.text("By themselves they:", px, cy + 15, 11, grey(1, 0.9))
                let words = c.tactics.map { "\($0.label): \($0.help)" } ?? "Usual: full script in the group, support only as a helper"
                self.pick(p, words, px + 124, cy, pw - 124, rows: { [unowned self] in
                    let now = self.shown?.tactics
                    return [PopRow(text: "Usual: full script in the group, support only as a helper", on: now == nil) { [unowned self] in self.edit { $0.tactics = nil } }]
                        + Tactics.allCases.map { t in PopRow(text: "\(t.label): \(t.help)", on: now == t) { [unowned self] in self.edit { $0.tactics = t } } }
                })
            }
            cy += 30
            if let off = c.scriptOff, !off.isEmpty {
                let h = self.para(p, "Never cast by the script: " + off.map { Abilities.all[$0]?.name ?? $0 }.joined(separator: ", "), px, cy + 4, pw - 70, 10, orange, draw: draw)
                if draw { self.button(p, "Clear", px + pw - 60, cy, 60, 22, size: 10) { [unowned self] in self.edit { $0.scriptOff = nil } } }
                cy += max(h + 4, 22) + 6
            }
            // Spells left to another member who has the same one, and cast here only when nobody else can.
            let mine = c.scriptBackup ?? []
            let known = c.cls.info.abilities.filter { $0.1 <= c.level }.map { $0.0 }
            let bh = self.para(p, (mine.isEmpty ? "Back-up only for: nothing." : "Back-up only for: " + mine.map { Abilities.all[$0]?.name ?? $0 }.joined(separator: ", ") + ".")
                               + " Left to another member who has the same spell and can cast it; yours when nobody can.", px, cy + 4, pw - 90, 10, mine.isEmpty ? dim : orange, draw: draw)
            if draw {
                self.pick(p, "Change", px + pw - 80, cy, 80, menuWidth: 240, rows: { [unowned self] in
                    let now = self.shown?.scriptBackup ?? []
                    return known.map { id in PopRow(text: Abilities.all[id]?.name ?? id, on: now.contains(id), keep: true) { [unowned self] in
                        self.edit { c in
                            var list = c.scriptBackup ?? []
                            if let i = list.firstIndex(of: id) { list.remove(at: i) } else { list.append(id); c.scriptOff?.removeAll { $0 == id } }
                            c.scriptBackup = list.isEmpty ? nil : list
                        }
                    } }
                })
            }
            cy += max(bh + 4, 22) + 10

            // The rules, one to a row: when, how much, what, and its place in the order.
            let actions = self.scriptActions(c)
            let condW = min(250, (pw * 0.36).rounded()), valW = 86.0
            let actX = px + 22 + condW + 6 + valW + 22, actW = px + pw - 78 - actX
            for (i, r) in c.rules.enumerated() {
                let show = draw && cy < p.h && cy > -30
                if show {
                    let rid = r.id
                    func change(_ f: @escaping (inout Rule) -> Void) { self.edit { c in if let k = c.rules.firstIndex(where: { $0.id == rid }) { f(&c.rules[k]) } } }
                    let learned = c.cls.info.abilities.first { $0.0 == r.action }.map { $0.1 <= c.level } ?? true
                    l.text("\(i + 1)", px + 16, cy + 15, 11, dim, .right, width: 18)
                    self.pick(p, r.cond.label, px + 22, cy, condW, menuWidth: 290, rows: {
                        CondKind.allCases.map { k in PopRow(text: k.label, on: k == r.cond) { change { $0.cond = k } } }
                    })
                    if r.cond.usesValue {
                        let step = r.cond.isPercent ? 5 : 1
                        self.stepper(p, "\(r.value)\(r.cond.isPercent ? "%" : "")", px + 22 + condW + 6, cy, valW,
                                     down: r.value > 0 ? { change { $0.value = max(0, $0.value - step) } } : nil,
                                     up: r.value < 100 ? { change { $0.value = min(100, $0.value + step) } } : nil)
                    }
                    l.text("→", actX - 17, cy + 15, 12, dim)
                    self.pick(p, Special.name(r.action), actX, cy, actW, color: grey(1, learned ? 0.95 : 0.45), menuWidth: 300, rows: {
                        actions.map { a in PopRow(text: Special.name(a), on: a == r.action) { change { $0.action = a } } }
                    })
                    let n = c.rules.count
                    self.key(p, "↑", px + pw - 72, cy, on: i > 0) { [unowned self] in self.edit { $0.rules.swapAt(i, i - 1) } }
                    self.key(p, "↓", px + pw - 48, cy, on: i < n - 1) { [unowned self] in self.edit { $0.rules.swapAt(i, i + 1) } }
                    self.key(p, "×", px + pw - 22, cy) { [unowned self] in self.edit { c in c.rules.removeAll { $0.id == rid } } }
                }
                cy += 26
            }
            cy += 6
            if draw {
                self.button(p, "Add rule", px, cy, 100, 26, size: 11) { [unowned self] in self.edit { $0.rules.append(Rule(.always, 0, actions[0])) } }
                let sure = self.resetting == c.id
                self.button(p, sure ? "Reset: are you sure?" : "Reset to class default", px + 108, cy, 170, 26, size: 11) { [unowned self] in
                    if sure { self.edit { $0.rules = defaultRules($0.cls) }; self.resetting = nil } else { self.resetting = c.id }
                }
            }
            return cy + 30 - py
        }
    }
}
