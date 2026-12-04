import Foundation
import GameCore
import SwiftGodot

/// The Guild Hall: who is in the guild, the one being looked at, and what is in the stash.
/// Gear is changed here; scripts, hotkeys and the rest of an adventurer's card are shown only, for now.
extension Game {
    /// How much of the left column the buttons at its foot take.
    var hallFoot: Double { 12 + 34 + 44 + (guild.readyTrials.isEmpty ? 0 : 52) + (incomingCount > 0 ? 40 : 0) + 26 }

    func paintHall() {
        let l = ui
        l.box(0, 0, 210, size.y, grey(0, 0.25))
        l.box(size.x - 270, 0, 270, size.y, grey(0, 0.25))
        l.text("Counted", 14, 32, 20, grey(1))
        l.text(guild.slotName, 14, 52, 12, dim, clip: 186)
        l.text("STASH: \(guild.save.stash.count) ITEMS", size.x - 258, 26, 10, bronze)

        // The foot of the left column, from the bottom up.
        var y = size.y - 12 - 34
        // Fordwatch carries the mark of whoever has most to say: waiting to hear, has work, or newly come.
        let marks = Set(Story.business(quests, level: partyLevel).values)
        let mark = marks.contains("?") ? "  ?" : marks.contains("!") ? "  !" : marks.contains("+") ? "  +" : ""
        button(nil, "Fordwatch" + mark, 10, y, 93, 30, on: !guild.save.roster.isEmpty, size: 12) { [unowned self] in self.openTown() }
        button(nil, "Recruit", 107, y, 93, 30, size: 12) { [unowned self] in self.openRecruit() }
        y -= 44
        button(nil, "Adventure  (Return)", 10, y, 190, primary: true, on: !guild.save.roster.isEmpty) { [unowned self] in self.openAdventure() }
        if incomingCount > 0 {
            y -= 40
            let n = incomingCount
            button(nil, n == 1 ? "New gear: 1 piece" : "New gear: \(n) pieces", 10, y, 190, primary: true) { [unowned self] in self.assigning = true }
        }
        if let r = guild.readyTrials.first {
            y -= 52
            let kind = r.trial.solo ? "Trial ready" : r.trial.seats.count == 2 ? "Duo ready" : "Trio ready"
            let hot = over(nil, 10, y, 190, 46)
            l.box(10, y, 190, 46, Color(r: 0.62, g: 0.45, b: 0.12, a: hot ? 1 : 0.88)); l.edge(10, y, 190, 46, rgb(0xFFD24A))
            l.text(kind, 18, y + 16, 12, grey(1))
            l.text(r.trial.name, 18, y + 29, 10, grey(1, 0.95), clip: 176)
            l.text(r.party.map { $0.name }.joined(separator: " + "), 18, y + 41, 9, grey(1, 0.8), clip: 176)
            hit(nil, 10, y, 190, 46) { [unowned self] in
                self.openAdventure(); self.scenarioID = r.trial.id; self.party = r.party.map { $0.id }; self.fit(r.trial); self.showChosen = true
            }
        }
        if !guild.save.roster.isEmpty {
            y -= 26
            groupFigures(14, y + 4, now: GroupRules.maxGroup(level: guild.topLevel), have: guild.save.roster.count)
            if let n = GroupRules.nextTier(after: guild.topLevel) { l.text("+1 at level \(n.level)", 200, y + 16, 10, yellow.faded(0.8), .right, width: 90) }
        }

        if guild.index(of: selected) == nil {
            let cx = 210 + (size.x - 480) / 2
            l.text("Every guild starts with one adventurer.", cx, size.y / 2 - 20, 20, grey(1), .center, width: 600)
            button(nil, "Choose your first adventurer", cx - 130, size.y / 2 + 4, 260, primary: true) { [unowned self] in self.openRecruit() }
        }
    }

    /// Six small figures: filled for each place in the group the guild may take out now, yellow
    /// for one nobody can fill, hollow for those still to come.
    func groupFigures(_ x: Double, _ y: Double, now: Int, have: Int) {
        for i in 0..<6 {
            let cx = x + 6 + Double(i) * 15
            let c = i < now ? (i < have ? grey(1) : yellow) : grey(1, 0.3)
            if i < now {
                ui.oval(cx, y + 3, 3, 3, fill: c); ui.box(cx - 4.5, y + 7, 9, 7, c)
            } else {
                ui.oval(cx, y + 3, 3, 3, stroke: c); ui.edge(cx - 4.5, y + 7, 9, 7, c)
            }
        }
    }

    func paintRoster(_ p: Pane) {
        let l = p.layer
        var y = -p.scroll
        for c in guild.save.roster {
            let on = selected == c.id
            if on { l.box(0, y, p.w - 8, 38, rgb(0x3478F6, 0.3)) } else if over(p, 0, y, p.w - 8, 38) { l.box(0, y, p.w - 8, 38, grey(1, 0.06)) }
            l.oval(12, y + 19, 5, 5, fill: rgb(c.cls.info.color))
            l.text(c.name, 24, y + 16, 13, grey(1), clip: p.w - 70)
            l.text("\(c.level) \(c.cls.info.name)", 24, y + 30, 10, dim, clip: p.w - 40)
            if !(c.unread ?? []).isEmpty {
                l.box(p.w - 42, y + 11, 30, 15, yellow); l.text("new", p.w - 27, y + 22, 9, grey(0), .center, width: 30)
            }
            let id = c.id
            hit(p, 0, y, p.w - 8, 38) { [unowned self] in self.selected = id; self.detailPane.scroll = 0 }
            y += 40
        }
        p.tall = y + p.scroll
        scrollMark(p)
    }

    func abilityStats(_ line: Ability, _ c: Hero) -> String {
        var parts: [String] = []
        let ab = line.resolved(level: c.castLevel(line.id), cls: c.cls)
        let cost = ab.cost(level: c.castLevel(ab.id))
        let n = line.ranks(for: c.cls).count
        if n > 1 { parts.append("rank \((line.ranks(for: c.cls).lastIndex { ($0.levels[c.cls] ?? 1) <= c.castLevel(line.id) } ?? 0) + 1) of \(n)") }
        if cost > 0 { parts.append("\(Int(cost)) mana") }
        if ab.cast > 0 { parts.append("\(String(format: "%.1f", ab.cast))s cast") }
        if ab.cd > 0 { parts.append("\(Int(ab.cd))s cd") }
        return parts.joined(separator: " · ")
    }

    func paintDetail(_ p: Pane) {
        guard let i = guild.index(of: selected) else { return }
        let c = guild.save.roster[i]
        let l = p.layer
        let x = 14.0, w = p.w - 28
        var y = 14 - p.scroll
        l.text(c.name, x, y + 24, 24, grey(1))
        l.text("Level \(c.level) \(c.cls.info.name)   ·   \(c.stance == .melee ? "fights in melee" : "stays at range")", x + w, y + 22, 12, dim, .right, width: 320)
        y += 36
        y += para(p, c.cls.info.blurb, x, y, w, 12, dim) + 8
        l.text("XP", x, y + 10, 10, dim)
        l.bar(x + 22, y + 1, w - 22 - 230, 10, c.xp / max(1, c.xpToNext), purple)
        l.text(c.level >= Hero.levelCap ? "level cap" : "\(Int(c.xp)) / \(Int(c.xpToNext)) · \(Int(max(0, c.xpToNext - c.xp))) to level \(c.level + 1)", x + w, y + 10, 10, dim, .right, width: 220)
        y += 24

        let wl = ((w - 12) * 0.5).rounded(), wr = w - 12 - wl
        let hs = panel(p, "Stats", x, y, wl) { draw, px, py, pw in
            var cy = py
            for s in Stat.allCases {
                if draw {
                    l.text(s.label, px, cy + 13, 12, grey(1, 0.9))
                    l.text("\(c.stats[s])", px + 70, cy + 13, 12, grey(1), .right, width: 36)
                    l.text(s.help, px + 80, cy + 13, 10, dim, clip: pw - 80)
                }
                cy += 19
            }
            cy += 6
            cy += self.para(p, "HP \(Int(c.maxHP))   Mana \(Int(c.maxMana))   AC \(Int(c.ac))   Weapon \(Int(c.weapon.dmg)) / \(String(format: "%.1f", c.weapon.delay))s", px, cy, pw, 12, grey(1), draw: draw) + 4
            let worn = Element.allCases.filter { c.resist($0) > 0 }
            if !worn.isEmpty {
                cy += self.para(p, "Resists: " + worn.map { "\($0.label) \(c.resist($0)) (\(Int((Hero.resistShare(c.resist($0)) * 100).rounded()))% turned aside)" }.joined(separator: "   "), px, cy, pw, 10, dim, draw: draw)
            }
            return cy - py
        }
        let skills = Skills.relevant(c)
        let hk = panel(p, "Skills: capped at \(Int(c.skillCap)) for level \(c.level)", x + wl + 12, y, wr) { draw, px, py, pw in
            for (n, id) in skills.enumerated() where draw {
                let cy = py + Double(n) * 19
                let share = c.skill(id) / max(1, c.skillCap)
                l.text(Skills.name(id), px, cy + 12, 11, grey(1, 0.9), clip: 108)
                l.bar(px + 112, cy + 4, pw - 112 - 44, 7, share, share >= Skills.par ? green : orange)
                l.text("\(Int(c.skill(id)))", px + pw, cy + 12, 11, grey(1), .right, width: 34)
            }
            let rows = Double(skills.count) * 19
            return rows + 4 + self.para(p, "They improve with use. Green is at or above par (70% of cap) and gives a bonus; orange is below par and costs you.", px, py + rows + 4, pw, 10, dim, draw: draw)
        }
        y += max(hs, hk) + 12
        y += gearPanel(p, i, x, y, w) + 12

        y += panel(p, "Abilities", x, y, w) { draw, px, py, pw in
            var cy = py
            cy += self.para(p, "Everything you know is ready in a zone: the first ten on the numbered bar, the rest in the Spells menu beside it.", px, cy, pw, 10, dim, draw: draw) + 8
            let unread = c.unread ?? []
            if !unread.isEmpty {
                cy += self.para(p, "New since you last looked: " + unread.compactMap { Abilities.all[$0]?.name }.joined(separator: ", "), px, cy, pw, 12, yellow, draw: draw) + 8
            }
            for id in c.itemAbilities {
                guard let ab = Abilities.all[id] else { continue }
                if draw { l.text("\(ab.name) · from gear", px + 30, cy + 12, 12, yellow) }
                cy += 16
                cy += self.para(p, ab.desc, px + 30, cy, pw - 30, 10, dim, draw: draw) + 7
            }
            if let pr = c[.weapon]?.proc {
                if draw { l.text("\(pr.name) · weapon proc" + (c.proc == nil ? " (needs level \(c[.weapon]?.procLevel ?? 1))" : ""), px + 30, cy + 12, 12, yellow) }
                cy += 16
                cy += self.para(p, pr.desc, px + 30, cy, pw - 30, 10, dim, draw: draw) + 7
            }
            for (id, lv) in c.cls.info.abilities {
                guard let ab = Abilities.all[id] else { continue }
                let known = lv <= c.level, isNew = unread.contains(id)
                // A row out of sight is measured and not drawn.
                let show = draw && cy < p.h && cy > -80
                if show {
                    l.text("\(lv)", px + 22, cy + 12, 11, dim, .right, width: 22)
                    l.text(ab.name + (isNew ? "  · new" : ""), px + 30, cy + 12, 12, isNew ? yellow : grey(1, known ? 1 : 0.5))
                    if known { l.text(self.abilityStats(ab, c), px + pw, cy + 12, 9, dim, .right, width: 220) }
                }
                cy += 16
                cy += self.para(p, ab.desc, px + 30, cy, pw - 30, 10, grey(1, known ? 0.6 : 0.35), draw: show) + 7
            }
            return cy - py
        } + 14
        p.tall = y + p.scroll
        scrollMark(p)
    }

    func paintStash(_ p: Pane) {
        let l = p.layer
        let who = guild.index(of: selected).map { guild.save.roster[$0] }
        let items = guild.save.stash.sorted { ($0.level, $0.rarity) > ($1.level, $1.rarity) }
        let rowH = 36.0
        var y = -p.scroll
        for it in items {
            defer { y += rowH }
            guard y > -rowH, y < p.h else { continue }
            let ok = who.map { it.canEquip($0) } ?? true
            let fade = ok ? 1.0 : 0.45
            l.text(it.name, 12, y + 14, 12, rarity(it.rarity).faded(fade), clip: p.w - 44)
            l.text("\(it.slot.label) · lv \(it.level) · \(it.summary)", 12, y + 27, 9, dim.faded(fade), clip: p.w - 24)
            if let c = who, ok {
                let gain = it.score(for: c.cls) - (c[it.slot]?.score(for: c.cls) ?? 0)
                if gain > 0.5 { l.text("▲", p.w - 38, y + 14, 10, green) } else if gain < -0.5 { l.text("▼", p.w - 38, y + 14, 10, red) }
            }
            // Thrown away for good: asked for twice, the second click on the word that replaces the cross.
            let sure = discarding == it.id
            let hot = over(p, p.w - 26, y, 20, 20) || (sure && over(p, p.w - 96, y, 90, 20))
            if sure { l.box(p.w - 96, y + 1, 88, 17, Color(r: 0.5, g: 0.1, b: 0.08, a: 1)); l.text("throw away?", p.w - 52, y + 14, 10, grey(1), .center, width: 88) }
            else { l.text("×", p.w - 20, y + 14, 12, grey(1, hot ? 0.95 : 0.3)) }
            let id = it.id
            hit(p, sure ? p.w - 96 : p.w - 26, y, sure ? 90 : 20, 20) { [unowned self] in
                if sure { self.guild.save.stash.removeAll { $0.id == id }; self.guild.persist(); self.discarding = nil } else { self.discarding = id }
            }
        }
        if items.isEmpty { para(p, "Nothing yet. What the party carries out of a zone alive is kept here.", 12, 8, p.w - 24, 11, dim) }
        p.tall = Double(items.count) * rowH
        scrollMark(p)
    }

    // MARK: Gear (to-do 98)

    /// What wearing `new` in place of `old` would change, in the words of the stats: "+2 AC, -5 HP".
    func change(_ new: Item, from old: Item?) -> String {
        var parts: [String] = []
        func add(_ d: Double, _ unit: String) {
            guard abs(d) >= 0.05 else { return }
            let n = abs(d) >= 10 || d == d.rounded() ? String(Int(d.rounded())) : String(format: "%.1f", d)
            parts.append((d > 0 ? "+" : "") + n + " " + unit)
        }
        add(new.ac - (old?.ac ?? 0), "AC")
        if new.dmg > 0 || (old?.dmg ?? 0) > 0 {
            func rate(_ it: Item?) -> Double { it.map { $0.dmg > 0 ? $0.dmg / max(0.5, $0.delay) : 0 } ?? 0 }
            add(rate(new) - rate(old), "damage a second")
        }
        add(new.hp - (old?.hp ?? 0), "HP")
        add(new.mana - (old?.mana ?? 0), "mana")
        for s in Stat.allCases { add(Double(new.stats[s] - (old?.stats[s] ?? 0)), s.label) }
        add(((new.haste ?? 0) - (old?.haste ?? 0)) * 100, "% haste")
        for e in Element.allCases { add(Double(new.resist(e) - (old?.resist(e) ?? 0)), "\(e.label.lowercased()) resist") }
        return parts.isEmpty ? "no change in the numbers" : parts.joined(separator: ", ")
    }

    func wear(_ it: Item, _ i: Int) {
        guild.save.stash.removeAll { $0.id == it.id }
        if let old = guild.save.roster[i].equip(it) { guild.save.stash.append(old) }
        guild.persist()
    }

    func takeOff(_ s: Slot, _ i: Int) {
        guard let it = guild.save.roster[i][s] else { return }
        guild.save.roster[i].gear[s.rawValue] = nil
        guild.save.stash.append(it)
        guild.persist()
    }

    /// Every slot as a row: what is worn in it, and under that the pieces in the stash this
    /// adventurer's class can wear there, each with what it would change and who else in the
    /// guild it would be better for. A click wears one. The game does not choose for the player.
    func gearPanel(_ p: Pane, _ i: Int, _ x: Double, _ y: Double, _ w: Double) -> Double {
        let c = guild.save.roster[i]
        let l = p.layer
        let stash = guild.save.stash
        return panel(p, "Equipment: click a piece from the stash to wear it", x, y, w) { draw, px, py, pw in
            var cy = py
            for s in Slot.allCases {
                let worn = c[s]
                let show = draw && cy < p.h && cy > -60
                if show {
                    l.box(px, cy, pw, 1, grey(1, 0.07))
                    l.text(s.label.uppercased(), px, cy + 17, 10, self.bronze)
                }
                if let it = worn {
                    if show {
                        l.text(it.name, px + 84, cy + 17, 13, self.rarity(it.rarity), clip: pw - 84 - 90)
                        let hot = self.over(p, px + pw - 78, cy + 4, 78, 18)
                        l.text("take off", px + pw - 4, cy + 17, 10, grey(1, hot ? 0.95 : 0.45), .right, width: 74)
                        self.hit(p, px + pw - 78, cy + 4, 78, 18) { [unowned self] in self.takeOff(s, i) }
                    }
                    cy += 22
                    cy += self.para(p, it.summary, px + 84, cy, pw - 84, 10, dim, draw: show) + 4
                } else {
                    if show { l.text("empty", px + 84, cy + 17, 12, grey(1, 0.3)) }
                    cy += 24
                }
                // The stash's pieces for this slot, alike ones counted once, the best first.
                var kinds: [(item: Item, count: Int, gain: Double)] = []
                let base = worn?.score(for: c.cls) ?? 0
                for it in stash where it.slot == s && it.usable(by: c.cls) {
                    if let k = kinds.firstIndex(where: { $0.item.name == it.name && $0.item.summary == it.summary }) { kinds[k].count += 1 }
                    else { kinds.append((it, 1, it.score(for: c.cls) - base)) }
                }
                kinds.sort { $0.gain > $1.gain }
                let better = kinds.filter { $0.gain > 0.5 }, rest = kinds.filter { $0.gain <= 0.5 }
                let open = self.openSlots.contains(s.rawValue)
                for k in better + (open ? rest : []) {
                    let it = k.item
                    let tooLow = c.level < it.requiredLevel
                    let wanted = self.guild.save.roster.filter { o in
                        o.id != c.id && it.usable(by: o.cls) && it.score(for: o.cls) - (o[s]?.score(for: o.cls) ?? 0) > 0.5
                    }
                    let sumH = self.para(p, it.summary, px + 98, cy + 19, pw - 98 - 8, 10, dim, draw: false)
                    let h = 22 + sumH + (wanted.isEmpty ? 0 : 13) + 5
                    if draw && cy < p.h && cy + h > 0 {
                        let hot = !tooLow && self.over(p, px + 84, cy, pw - 84, h - 2)
                        l.box(px + 84, cy, pw - 84, h - 2, grey(1, hot ? 0.12 : 0.045))
                        l.text("›", px + 89, cy + 15, 12, dim)
                        l.text(it.name + (k.count > 1 ? "  ×\(k.count)" : ""), px + 98, cy + 15, 12, self.rarity(it.rarity).faded(tooLow ? 0.5 : 1), clip: pw * 0.45)
                        let mark = k.gain > 0.5 ? "▲" : k.gain < -0.5 ? "▼" : ""
                        let tint = tooLow ? orange : k.gain > 0.5 ? green : k.gain < -0.5 ? red.faded(0.85) : dim
                        l.text(tooLow ? "needs level \(it.requiredLevel)" : self.change(it, from: worn), px + pw - 24, cy + 15, 10, tint, .right, width: pw * 0.5)
                        if !mark.isEmpty && !tooLow { l.text(mark, px + pw - 18, cy + 15, 10, tint) }
                        self.para(p, it.summary, px + 98, cy + 19, pw - 98 - 8, 10, dim)
                        if !wanted.isEmpty {
                            l.text("also better for: " + wanted.map { "\($0.name) (\($0.cls.info.short))" }.joined(separator: ", "), px + 98, cy + 19 + sumH + 11, 10, yellow.faded(0.75), clip: pw - 106)
                        }
                        if !tooLow { self.hit(p, px + 84, cy, pw - 84, h - 2) { [unowned self] in self.wear(it, i) } }
                    }
                    cy += h
                }
                if !rest.isEmpty {
                    let n = rest.reduce(0) { $0 + $1.count }
                    let words = open ? "hide the \(n) that \(n == 1 ? "is" : "are") no better" : "\(n) more in the stash, no better  ›"
                    if draw && cy < p.h && cy > -20 {
                        let hot = self.over(p, px + 84, cy, 260, 16)
                        l.text(words, px + 89, cy + 12, 10, grey(1, hot ? 0.9 : 0.45))
                        self.hit(p, px + 84, cy, 260, 16) { [unowned self] in
                            if open { self.openSlots.remove(s.rawValue) } else { self.openSlots.insert(s.rawValue) }
                        }
                    }
                    cy += 18
                } else if better.isEmpty && worn != nil {
                    if draw && cy < p.h && cy > -20 { l.text("nothing for this slot in the stash", px + 89, cy + 12, 10, grey(1, 0.28)) }
                    cy += 18
                }
                cy += 4
            }
            return cy - py
        }
    }
}
