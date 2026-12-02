import Foundation

/// Scripted healing: who to heal, with which spell, and when not to.
///
/// The ideas are EverQuest's. The slow, cheap-per-point heal is started early so that it lands
/// when the tank is low; a heal that would mostly overheal is not cast; a heal already on its
/// way is counted before another is started; heals make monsters hate the healer, so a tank who
/// has not built aggro yet is left alone unless they are in real danger; and with two healers,
/// the best one watches the tank while the other covers everyone else and patches the tank only
/// in an emergency.
extension Simulation {
    /// Overhealing more than this share of a heal means it is not worth casting yet.
    static let healWaste = 0.2
    /// A heal that would leave the healer near the top of a monster's hate list waits until the
    /// target is predicted to be below this share of their health when it lands.
    static let healAggroFloor = 0.5
    /// Share of the damage expected during a cast that a healer counts on when sizing a heal.
    static let healForesight = 0.3
    /// Lifetap: below this share of health when the spell lands, any tap is worth it.
    static let tapDanger = 0.45

    /// Damage per second this actor has been taking over the last few seconds.
    func incomingDPS(_ t: Actor) -> Double { t.hurt * 0.25 }

    /// What one cast of this spell restores on `t`: at once, and per second for how long.
    func healSize(_ a: Actor, _ line: Ability, on t: Actor) -> (now: Double, rate: Double, dur: Double) {
        let ab = spell(a, line)
        let L = Double(min(max(castLevel(a, line), ab.from), ab.to))
        var now = 0.0, rate = 0.0, dur = 0.0
        for e in ab.effects {
            switch e {
            case .heal(let b, let pl): now += b + pl * L
            case .healPct(let p): now += t.effMaxHP * p
            case .status(.regen, let d, let m, let pl): rate = m + pl * L; dur = d
            default: break
            }
        }
        return (now, rate, dur)
    }

    /// Healing from other casters that will land on `t` within `within` seconds.
    func healsInFlight(on t: Actor, within: Double, except a: Actor) -> Double {
        var sum = 0.0
        for c in actors where c !== a && c.alive && team(c) == .party {
            guard let cast = c.cast, cast.ability.isHeal, cast.done - time <= within else { continue }
            let hits = cast.target == t.id || (cast.ability.target == .group && c.pos.dist(t.pos) <= max(cast.ability.radius, 8) && t.isCharacter)
            if hits { sum += healSize(c, cast.ability, on: t).now }
        }
        return sum
    }

    /// Whether landing `amount` of healing on `t` would put the healer close to the top of a monster's hate list.
    func healWouldPull(_ a: Actor, _ t: Actor, _ amount: Double) -> Bool {
        let add = amount * Simulation.healHate * a.hateMult
        for m in engaged where m.alive && m.ai == .combat && !m.has(.mez) && m.target != a.id
            && (m.hate[t.id] != nil || m.hate[a.id] != nil) {
            let top = m.hate.filter { $0.key != a.id }.values.max() ?? 0
            if (m.hate[a.id] ?? 0) + add > top * 0.9 { return true }
        }
        return false
    }

    private func healerWeight(_ c: Actor) -> Int {
        guard let cls = c.character?.cls else { return 0 }
        guard scriptAbilities(c).contains(where: { isDirectHeal($0) }) else { return 0 }
        switch cls {
        case .cleric: return 3
        case .druid, .shaman: return 2
        default: return 1
        }
    }

    private func isDirectHeal(_ id: String) -> Bool {
        guard let ab = Abilities.all[id] else { return false }
        return ab.spell && ab.isHeal && ab.target == .ally
    }

    /// Can this healer still do the job right now?
    private func healerUp(_ c: Actor) -> Bool {
        guard c.alive, !incapacitated(c), !c.feigned else { return false }
        let costs = scriptAbilities(c).filter(isDirectHeal).compactMap { Abilities.all[$0] }.map { cost(c, $0) }
        guard let cheapest = costs.min() else { return false }
        return c.mana >= cheapest
    }

    /// The party's main healer: the best healing class that is on its feet with mana.
    func mainHealer() -> Actor? {
        var best: Actor?
        var bw = 0
        for c in characters where healerUp(c) {
            let w = healerWeight(c)
            if w > bw { bw = w; best = c }
        }
        return best
    }

    struct HealChoice { let ability: Ability; let target: Actor; let desperate: Bool }

    /// The best direct heal for `t`, or nil if none is worth casting yet.
    /// `fastOnly` limits the choice to quick spells (a backup healer patching the tank).
    func chooseHeal(_ a: Actor, for t: Actor, fastOnly: Bool = false) -> HealChoice? {
        let dps = incomingDPS(t)
        let maxHP = t.effMaxHP
        struct Opt { let ab: Ability; let cast: Double; let eff: Double; let amt: Double; let perMana: Double; let landPct: Double }
        var opts: [Opt] = []
        for id in scriptAbilities(a) where isDirectHeal(id) {
            guard let line = Abilities.all[id], ready(a, line) else { continue }
            let ct = spell(a, line).cast
            let amt = healSize(a, line, on: t).now
            guard amt > 0 else { continue }
            let coming = healsInFlight(on: t, within: ct, except: a)
            let land = t.hp + coming - dps * ct
            // For "is it worth it" only half the expected damage is counted: the monster may die
            // or be stunned before the cast ends. For "will they live" all of it is.
            // Between fights people mend by themselves while the spell is being cast.
            let mending = partyInCombat ? 0 : maxHP * 0.02 * ct
            let missing = min(maxHP, max(0, maxHP - (t.hp + coming + mending - dps * ct * Simulation.healForesight)))
            let eff = min(amt, missing)
            opts.append(Opt(ab: line, cast: ct, eff: eff, amt: amt, perMana: eff / max(1, cost(a, line)), landPct: land / maxHP))
        }
        if fastOnly, let quickest = opts.map({ $0.cast }).min() { opts = opts.filter { $0.cast <= max(quickest + 1.2, 3.2) } }
        guard !opts.isEmpty else { return nil }
        // Spells that land while the target is still standing, with a little margin.
        let inTime = opts.filter { $0.landPct > 0.08 }
        if inTime.isEmpty {
            // Nothing lands in time by the numbers: throw the quickest thing and hope.
            guard t.hp < maxHP, let o = opts.min(by: { ($0.cast, -$0.eff) < ($1.cast, -$1.eff) }) else { return nil }
            return HealChoice(ability: o.ab, target: t, desperate: true)
        }
        // Between fights there is no hurry: only heals that land in full are worth the mana.
        let slack = partyInCombat ? Simulation.healWaste : 0
        var useful = inTime.filter { $0.eff >= $0.amt * (1 - slack) }
        // Mind the hate list: while the target is not in danger, skip heals that would bring the monster over.
        useful = useful.filter { $0.landPct < Simulation.healAggroFloor || !healWouldPull(a, t, $0.eff) }
        guard var o = useful.max(by: { $0.perMana < $1.perMana }) else { return nil }
        if dps > 0 {
            // Cannot keep up with the cheap one: take whatever restores the most per second.
            func perSecond(_ x: Opt) -> Double { x.eff / (x.cast + 1.5) }
            if perSecond(o) < dps * 0.9, let faster = useful.max(by: { perSecond($0) < perSecond($1) }) { o = faster }
        }
        return HealChoice(ability: o.ab, target: t, desperate: false)
    }

    /// A heal over time or regeneration worth putting on `t` now.
    func chooseOverTime(_ a: Actor, for t: Actor) -> Ability? {
        for id in scriptAbilities(a) {
            guard let line = Abilities.all[id], line.spell, line.target == .ally, !line.isHeal, ready(a, line) else { continue }
            let s = healSize(a, line, on: t)
            guard s.rate > 0, !t.effects.contains(where: { $0.kind == .regen && $0.mag >= s.rate && $0.until - time > 3 }) else { continue }
            if s.dur >= 60 {
                // Long regeneration: keep it on whoever is tanking.
                if partyInCombat || t.hpPct < 90 { return line }
            } else {
                // Short heal over time: for steady damage that is not yet worth a big heal.
                let total = s.rate * s.dur
                let missingSoon = t.effMaxHP - t.hp + incomingDPS(t) * s.dur * 0.5
                if partyInCombat && incomingDPS(t) > 0 && t.hpPct > 45 && missingSoon >= total * (1 - Simulation.healWaste) { return line }
            }
        }
        return nil
    }

    private func castHeal(_ a: Actor, _ ab: Ability, _ t: Actor) -> Bool {
        switch tryCast(a, ab, t) {
        case .ok: return true
        case .outOfRange: a.moveGoal = .actor(t.id, max(1.2, ab.range - 1.5)); return true
        case .noLOS: a.moveGoal = .actor(t.id, 1.5); return true
        default: return false
        }
    }

    /// The "@tap" script action: lifetap when the health is needed, judged the way healers judge a heal.
    /// The tap must land nearly in full, counting heals already on their way and the damage coming in.
    /// That is enough for a caster; a fighter waits until it is in danger.
    func smartTap(_ a: Actor) -> Bool {
        guard let line = scriptAbilities(a).compactMap({ Abilities.all[$0] }).first(where: { $0.spell && $0.isLifetap }),
              ready(a, line) else { return false }
        let foe = assist.flatMap { $0.alive && !$0.has(.mez) ? $0 : nil }
            ?? engaged.first { $0.alive && $0.ai == .combat && $0.target == a.id && !$0.has(.mez) }
        guard let m = foe, hostile(a, m) else { return false }
        let ab = spell(a, line)
        let L = Double(min(max(castLevel(a, line), ab.from), ab.to))
        var amt = 0.0
        for e in ab.effects { if case .lifetap(let b, let pl) = e { amt += b + pl * L } }
        guard amt > 0 else { return false }
        let ct = ab.cast, maxHP = a.effMaxHP, dps = incomingDPS(a)
        let coming = healsInFlight(on: a, within: ct, except: a)
        let landPct = (a.hp + coming - dps * ct) / maxHP
        let missing = min(maxHP, max(0, maxHP - (a.hp + coming - dps * ct * Simulation.healForesight)))
        let danger = landPct < Simulation.tapDanger
        guard danger || min(amt, missing) >= amt * (1 - Simulation.healWaste) else { return false }
        // A fighter stops swinging to cast, and health comes back free once the fight is over. Trials
        // (simcheck tap) showed every early tap costs it fights, so it waits until it is in danger.
        if a.stance == .melee && !danger { return false }
        return castHeal(a, line, m)
    }

    /// The "@heal" script action. Returns true if it started (or walked toward) a heal.
    func smartHeal(_ a: Actor) -> Bool {
        let allies = actors.filter { $0.alive && team($0) == .party && $0.pos.dist(a.pos) < 30 }
        let tank = mainAssist.flatMap { $0.alive && $0.pos.dist(a.pos) < 30 ? $0 : nil }
        let main = mainHealer()
        let isMain = main == nil || main === a
        let backupUp = characters.contains { $0 !== a && healerWeight($0) > 0 && healerUp($0) }

        // Everyone hurt at once: one group heal instead of several small ones.
        if let gh = scriptAbilities(a).compactMap({ Abilities.all[$0] }).first(where: { $0.spell && $0.isHeal && $0.target == .group }), ready(a, gh) {
            let amt = healSize(a, gh, on: a).now
            let ct = spell(a, gh).cast
            let hurt = allies.filter { t in
                t.isCharacter && t.pos.dist(a.pos) <= max(gh.radius, 8)
                    && t.effMaxHP - (t.hp + healsInFlight(on: t, within: ct, except: a)) >= amt * (1 - Simulation.healWaste)
            }
            if hurt.count >= 3 && tryCast(a, gh, a) == .ok { return true }
        }

        // The tank. The main healer owns this; a backup steps in only when it is about to go wrong.
        if let tk = tank {
            if isMain {
                if let c = chooseHeal(a, for: tk) { return castHeal(a, c.ability, tk) }
            } else {
                let dps = incomingDPS(tk)
                let left = dps > 0 ? tk.hp / dps : .infinity
                let coming = healsInFlight(on: tk, within: max(1.5, min(left - 0.5, 6)), except: a)
                let dying = left < 6 && coming <= 0
                if (dying || (tk.hpPct < 30 && coming <= 0)), let c = chooseHeal(a, for: tk, fastOnly: true) {
                    return castHeal(a, c.ability, tk)
                }
            }
        }

        // Everyone else, worst off first. With a backup healer around, the main healer leaves
        // them alone unless they are badly hurt.
        let others = allies.filter { $0 !== tank }.sorted { $0.hpPct < $1.hpPct }
        for t in others {
            if isMain && backupUp && t !== a && t.hpPct >= 40 { continue }
            if t.hpPct >= 80 { break }
            if let c = chooseHeal(a, for: t) { return castHeal(a, c.ability, t) }
        }

        // Nothing urgent: keep healing over time on the tank.
        if let tk = tank, let hot = chooseOverTime(a, for: tk) { return castHeal(a, hot, tk) }
        return false
    }

    /// A scripted healer lets go of a heal that someone else has made pointless, as a player
    /// would by ducking. Mana is only spent when a spell finishes, so this costs nothing.
    func dropWastedHeal(_ a: Actor) {
        guard let c = a.cast, c.ability.spell, c.ability.isHeal, c.ability.target == .ally,
              time - c.start >= 1, c.done - time > 0.5, let t = index[c.target], t.alive else { return }
        let left = c.done - time
        let amt = healSize(a, c.ability, on: t).now
        let land = t.hp + healsInFlight(on: t, within: left, except: a) - incomingDPS(t) * left * Simulation.healForesight
        if t.effMaxHP - land < amt * 0.5 {
            a.cast = nil
            fx.append(.text(a.id, "holds the heal"))
        }
    }
}
