import Foundation
import GameCore
import SwiftGodot

/// Choosing where to go and who goes: every zone and trial on the left, the party on the right.
extension Game {
    var scenario: Scenario { World.scenario(scenarioID) ?? World.zones[0].scenarios[0] }
    var cap: Int { guild.partyCap(scenario) }
    var isTrial: Bool { !scenario.classes.isEmpty }
    /// No helpers outside the group: a trial, or an endgame fight that takes the group alone.
    var groupOnly: Bool { isTrial || scenario.noHelpers }

    /// Solo trials are listed only for classes you have someone to send.
    func listed(_ z: Zone) -> [Scenario] {
        z.scenarios.filter { s in (!s.solo || guild.save.roster.contains { $0.cls == s.classes[0] }) && guild.unlocked(s) }
    }
    func allowed(_ c: Hero, in s: Scenario) -> Bool { s.classes.isEmpty || s.seats.contains { $0.contains(c.cls) } }
    /// Each seat and who may take it: "Cleric + Enchanter/Bard".
    func who(_ s: Scenario) -> String { s.seats.map { $0.map { $0.info.name }.joined(separator: "/") }.joined(separator: " + ") }
    func classes(_ ids: [UUID]) -> [ClassKind] { ids.compactMap { guild.hero($0)?.cls } }
    /// The gear a trial gives, as it would be handed over.
    func prizes(_ s: Scenario) -> [Item] {
        var r = RNG(seed: 1)
        return s.prizes.compactMap { Loot.items[$0]?.make(level: s.levels.lowerBound, rng: &r) }
    }

    /// Keep whoever may go; a solo trial with nobody chosen takes your highest of its class.
    func fit(_ s: Scenario) {
        party = Array(party.filter { guild.hero($0).map { allowed($0, in: s) } ?? false }.prefix(guild.partyCap(s)))
        if !s.classes.isEmpty || s.noHelpers { helpers = [] }
        while !s.admits(classes(party)) && !party.isEmpty { party.removeLast() }
        if s.solo && party.isEmpty, let c = guild.save.roster.filter({ $0.cls == s.classes[0] }).max(by: { $0.level < $1.level }) { party = [c.id] }
    }

    /// Opens on the place and group of the last adventure, or else on whoever is being looked at and the highest levels.
    func openAdventure() {
        guard !guild.save.roster.isEmpty else { return }
        screen = .adventure
        showChosen = true
        if !party.isEmpty {
            party = party.filter { guild.index(of: $0) != nil }; helpers = helpers.filter { guild.index(of: $0) != nil }
            if World.scenario(scenarioID) == nil { scenarioID = World.zones[0].scenarios[0].id }
            fit(scenario)
            if !party.isEmpty { return }
        }
        func ids(_ list: [String]?) -> [UUID] { (list ?? []).compactMap { UUID(uuidString: $0) }.filter { guild.index(of: $0) != nil } }
        scenarioID = World.zones[0].scenarios[0].id
        let last = ids(guild.settings.lastParty)
        if !last.isEmpty {
            if let s = guild.settings.lastScenario, World.scenario(s) != nil { scenarioID = s }
            party = Array(last.prefix(cap))
            helpers = ids(guild.settings.lastHelpers).filter { !party.contains($0) }
            fit(scenario)
            return
        }
        var order = guild.save.roster.sorted { $0.level > $1.level }.map { $0.id }
        if let sel = selected, let i = order.firstIndex(of: sel) { order.insert(order.remove(at: i), at: 0) }
        party = Array(order.prefix(cap))
    }

    /// Sets out: the battle takes the screen, and the hall waits underneath for it to end.
    func enter() {
        guard screen == .adventure, battle == nil, let sim = guild.startBattle(scenario, party: party, helpers: helpers) else { return }
        let b = Battle()
        b.given = sim; b.guild = guild; b.muted = muted
        b.onLeave = { [unowned self] in self.home(); self.backFromBattle() }
        battle = b
        music.stop(); musicSpan = nil
        ui.visible = false; card.visible = false; assigning = false
        for p in panes { p.box.visible = false }
        addChild(node: b)
    }

    /// Clicking someone on the party list: in if out, out if in, and making room when full.
    func toggle(_ c: Hero) {
        guard allowed(c, in: scenario) else { return }
        helpers.removeAll { $0 == c.id }
        if let i = party.firstIndex(of: c.id) { party.remove(at: i); return }
        // Full already: the newcomer takes the last place rather than the click doing nothing.
        if party.count >= cap && !party.isEmpty { party.removeLast() }
        // A trial has a seat for each: whoever is in the newcomer's seat makes way.
        while !scenario.admits(classes(party) + [c.cls]) && !party.isEmpty { party.removeLast() }
        // One of each class.
        party.removeAll { guild.hero($0)?.cls == c.cls }
        party.append(c.id)
    }

    /// Who in the chosen group is too far below it to gain experience.
    var tooLow: [Hero] {
        let chosen = party.compactMap { guild.hero($0) }
        let need = Simulation.keepUpLevel(chosen.map { $0.level })
        return isTrial ? [] : chosen.filter { $0.level < need && $0.level < Hero.levelCap }
    }

    var keepUpWarning: String? {
        let low = tooLow
        guard !low.isEmpty else { return nil }
        let need = Simulation.keepUpLevel(party.compactMap { guild.hero($0)?.level })
        let names = low.map { "\($0.name) (\($0.level))" }.joined(separator: ", ")
        let lowest = low.map { $0.level }.min() ?? 1
        let place = World.zones.flatMap { $0.scenarios }.last { $0.levels.lowerBound <= lowest }
        let go = place.map { $0.id == scenario.id ? "" : " \($0.name) (\($0.levels.lowerBound)–\($0.levels.upperBound)) is nearer their size." } ?? ""
        return "\(names) will gain no experience in this group: it takes level \(need) to keep up (two thirds of the group's middle level).\(go) Or make the higher ones helpers, and they will."
    }

    var capLine: String {
        let top = guild.topLevel, s = scenario
        if s.solo {
            let ward = s.wards.first.map { " \($0.name) comes with you and must live." } ?? ""
            return "A solo trial: one \(who(s)), nobody else, no helpers.\(ward) Nothing in it comes back once it is dead."
        }
        if isTrial { return "A \(s.classes.count == 2 ? "duo: two" : "trio: three") adventurers and no helpers. One seat each: \(who(s))." }
        if s.maxParty > 6 && cap == s.maxParty { return "Raid: up to \(cap) adventurers, one of each class. This one asks for \(World.rungAsks[s.id] ?? "everything")." }
        if s.maxParty > 6 {
            let why = guild.raidLock(s) ?? "The raid is fought at level \(s.levels.lowerBound)."
            return "A raid for \(s.maxParty). \(why) Until then you can walk in with your group and read what is at the door; the dragon is not for a group."
        }
        let next = GroupRules.nextTier(after: top).map { " The next slot opens at level \($0.level)." } ?? ""
        return "Your highest character is level \(top), so you can take \(cap == 1 ? "one adventurer" : "up to \(cap)").\(next)"
    }

    // MARK: Drawing

    /// The lines on the right of a place's row: its levels, its size, and how the guild stands with it.
    func facts(_ s: Scenario) -> [(String, Color)] {
        var out: [(String, Color)] = [("Lv \(s.levels.lowerBound)–\(s.levels.upperBound)", grey(1, 0.9))]
        out.append((s.solo ? "\(who(s)) alone" : !s.classes.isEmpty ? (s.classes.count == 2 ? "two only" : "three only") : s.maxParty > 6 ? "raid of \(s.maxParty)" : "up to \(guild.partyCap(s))", dim))
        if s.classes.count > 1 { out.append((who(s), orange)) }
        if guild.isCommission(s) && guild.rank(s) > 0 { out.append(("rank \(guild.rank(s) + 1)" + (guild.rank(s) >= World.topRank ? " (top)" : ""), purple)) }
        else if guild.save.cleared.contains(s.id) { out.append(("cleared", green)) }
        if s.noHelpers { out.append(("no helpers", orange)) }
        if !s.classes.isEmpty, let r = guild.readyParty(s) { out.append(("ready: " + r.map { $0.name }.joined(separator: " + "), yellow)) }
        return out
    }

    func paintZones(_ p: Pane) {
        let l = p.layer
        var y = 14 - p.scroll
        for z in World.zones + World.trials {
            let rows = listed(z)
            y += panel(p, z.name, 14, y, p.w - 28) { draw, px, py, pw in
                var cy = py
                cy += self.para(p, z.blurb, px, cy, pw, 11, dim, draw: draw) + 4
                if let s = z.scenarios.first(where: { !self.guild.unlocked($0) }), let need = s.requires.flatMap({ World.scenario($0) }) {
                    cy += self.para(p, "\(z.scenarios.filter { !self.guild.unlocked($0) }.count) more open once the guild has won \(need.name).", px, cy, pw, 10, orange, draw: draw) + 4
                } else if rows.count < z.scenarios.count {
                    cy += self.para(p, rows.isEmpty ? "A trial for every class. Recruit someone and theirs appears here." : "\(z.scenarios.count - rows.count) more, for classes you have not recruited.", px, cy, pw, 10, dim, draw: draw) + 4
                }
                for s in rows {
                    let right = self.facts(s)
                    let lw = pw - 190
                    var lh = 18 + self.para(p, s.blurb, px + 8, cy + 24, lw, 10, dim, draw: false)
                    let bring = s.suits.isEmpty ? "" : "Bring: " + s.suits.map { $0.info.name }.joined(separator: ", ")
                    if !bring.isEmpty { lh += 14 }
                    let rh = Double(right.count) * 13
                    let h = max(lh, rh) + 14
                    if draw { self.zoneTops[s.id] = cy + p.scroll }
                    if draw && cy < p.h && cy + h > 0 {
                        let chosen = self.scenarioID == s.id
                        l.box(px, cy, pw, h, chosen ? rgb(0x3478F6, 0.3) : grey(1, self.over(p, px, cy, pw, h) ? 0.09 : 0.04))
                        if chosen { l.edge(px, cy, pw, h, rgb(0x3478F6, 0.8)) }
                        l.text(s.name, px + 8, cy + 19, 13, grey(1))
                        let bh = self.para(p, s.blurb, px + 8, cy + 24, lw, 10, dim)
                        if !bring.isEmpty { l.text(bring, px + 8, cy + 24 + bh + 12, 10, green, clip: lw) }
                        for (n, f) in right.enumerated() { l.text(f.0, px + pw - 8, cy + 17 + Double(n) * 13, n == 0 ? 11 : 10, f.1, .right, width: 176) }
                        self.hit(p, px, cy, pw, h) { [unowned self] in
                            self.scenarioID = s.id
                            // A trial the guild is ready for, chosen with nobody fit to go: take who would.
                            if !s.classes.isEmpty, !s.admits(self.classes(self.party)) || self.party.count < s.seats.count, let r = self.guild.readyParty(s) { self.party = r.map { $0.id } }
                            self.fit(s)
                        }
                    }
                    cy += h + 4
                }
                return cy - py
            } + 12
        }
        p.tall = y + p.scroll
        scrollMark(p)
    }

    func paintAdventure() {
        let l = ui
        let x = size.x - 394, w = 380.0
        l.box(size.x - 408, 0, 408, size.y, grey(0, 0.25))
        var y = 14.0
        let s = scenario
        // The guild hall's "Trial ready" button, for whoever came here another way.
        for r in guild.readyTrials.filter({ $0.trial.id != scenarioID }).prefix(2) {
            let kind = r.trial.solo ? "Trial ready" : r.trial.seats.count == 2 ? "Duo ready" : "Trio ready"
            button(nil, "\(kind): \(r.trial.name), " + r.party.map { $0.name }.joined(separator: " + "), x, y, w, 28, primary: true, size: 11) { [unowned self] in
                self.scenarioID = r.trial.id; self.party = r.party.map { $0.id }; self.fit(r.trial); self.showChosen = true
            }
            y += 34
        }
        y += panel(nil, "Party for \(s.name): \(party.count) of \(cap)", x, y, w) { draw, px, py, pw in
            var cy = py
            cy += self.para(nil, self.capLine, px, cy, pw, 10, yellow, draw: draw) + 5
            let won = self.prizes(s)
            for (n, it) in won.enumerated() {
                let rank = self.guild.rank(s)
                let words = won.count == 1 && World.commissionGear.contains(where: { $0.name == it.name })
                    ? "Reward: \(it.name) (\(it.summary)), for the guild's \((it.classes ?? []).map { $0.info.name }.joined(separator: " or ")). Found nowhere else. Won \(rank) time\(rank == 1 ? "" : "s") so far: each win makes the next harder and its piece stronger" + (rank > 0 ? ", this one \(rank * 10)% stronger." : ".")
                    : won.count == 1 ? "Reward: \(it.name) (\(it.summary)). Found nowhere else, and given once to each adventurer."
                    : "\(s.seats[n].map { $0.info.short }.joined(separator: "/")) seat: \(it.name) (\(it.summary))." + (n == won.count - 1 ? " Found nowhere else." : "")
                cy += self.para(nil, words, px, cy, pw, 10, green, draw: draw) + 4
            }
            cy += self.para(nil, self.cap == 1 ? "Click a character to take them instead." : "Click to add or remove. When the party is full, clicking someone new swaps out the last one added. The first tank listed leads.", px, cy, pw, 10, dim, draw: draw) + 6
            for c in self.guild.save.roster {
                let n = self.party.firstIndex(of: c.id), helping = self.helpers.contains(c.id)
                let ok = self.allowed(c, in: s)
                let rw = self.groupOnly ? pw : pw - 66
                if draw {
                    if n != nil { l.box(px, cy, rw, 22, rgb(0x3478F6, 0.3)) } else if helping { l.box(px, cy, rw, 22, green.faded(0.18)) }
                    else if ok && self.over(nil, px, cy, rw, 22) { l.box(px, cy, rw, 22, grey(1, 0.07)) }
                    let fade = ok ? 1.0 : 0.35
                    if let n = n { l.text("\(n + 1)", px + 6, cy + 16, 12, grey(1)) }
                    l.oval(px + 28, cy + 11, 5, 5, fill: rgb(c.cls.info.color, fade))
                    l.text(c.name, px + 40, cy + 16, 12, grey(1, fade), clip: rw - 150)
                    l.text("\(c.level) \(c.cls.info.name)", px + rw - 6, cy + 16, 11, dim.faded(fade), .right, width: 120)
                    if ok { self.hit(nil, px, cy, rw, 22) { [unowned self] in self.toggle(c) } }
                    if !self.groupOnly {
                        l.text(helping ? "helper ✓" : "helper", px + pw - 2, cy + 16, 10, helping ? green : grey(1, self.over(nil, px + pw - 64, cy, 64, 22) ? 0.9 : 0.5), .right, width: 62)
                        self.hit(nil, px + pw - 64, cy, 64, 22) { [unowned self] in
                            if helping { self.helpers.removeAll { $0 == c.id } } else if self.helpers.count < 6 {
                                self.party.removeAll { $0 == c.id }
                                self.helpers.append(c.id)
                            }
                        }
                    }
                }
                cy += 24
            }
            cy += 4
            if let warn = self.keepUpWarning { cy += self.para(nil, warn, px, cy, pw, 10, orange, draw: draw) + 5 }
            // One press does what the warning advises: the ones who keep up walk beside as helpers.
            let low = Set(self.tooLow.map { $0.id })
            if !self.groupOnly, !low.isEmpty, low.count < self.party.count {
                let strong = self.party.filter { !low.contains($0) }
                let names = strong.compactMap { self.guild.hero($0)?.name }
                if draw {
                    self.button(nil, names.count == 1 ? "Make \(names[0]) a helper" : "Make the others helpers", px, cy, 200, 24, size: 11) { [unowned self] in
                        self.party.removeAll { strong.contains($0) }
                        self.helpers = Array((self.helpers + strong).prefix(6))
                    }
                }
                cy += 30
            }
            if s.noHelpers { cy += self.para(nil, "The group alone: nobody may come along as a helper outside it.", px, cy, pw, 10, orange, draw: draw) + 4 }
            if !self.groupOnly {
                cy += self.para(nil, "Helpers come along outside the group, for power-leveling. Experience for each kill goes to whoever did most of the direct damage: your group, or a helper. So helpers should buff and heal, and let the group land the blows.", px, cy, pw, 9, dim, draw: draw)
            }
            return cy - py
        } + 10
        button(nil, "Guild Hall  (Esc)", x, y, 130) { [unowned self] in self.screen = .hall }
        button(nil, "Enter \(s.name)  (Return)", x + 138, y, w - 138, primary: true, on: !party.isEmpty) { [unowned self] in self.enter() }
    }
}
