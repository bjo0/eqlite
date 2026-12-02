import Foundation

extension Simulation {

    // MARK: Who is the party killing?

    func updateAssist() {
        engaged = actors.filter { $0.alive && isEnemyMob($0) && ($0.ai == .combat || $0.ai == .fleeing) && !$0.hate.isEmpty }
        let chars = actors.filter { $0.isCharacter && $0.alive && !$0.feigned }
        mainAssist = chars.first { $0.character!.cls.info.tank } ?? chars.first { $0.stance == .melee } ?? chars.first
        if let o = actor(assistOverride), o.alive, isEnemyMob(o) { assist = o; return }
        assistOverride = nil
        guard let ma = mainAssist else { assist = nil; return }
        if ma.id == controlled, let t = actor(ma.target), t.alive, isEnemyMob(t), ma.autoAttack { assist = t; return }
        // In hold mode the party only fights what reaches camp. That is what makes pulling work.
        let cands = engaged.filter { mode == .hold ? $0.pos.dist(camp) <= 11 : $0.pos.dist(ma.pos) <= 22 }
        if let cur = assist, cur.alive, !cur.has(.mez), cands.contains(where: { $0 === cur }) { return }
        let awake = cands.filter { !$0.has(.mez) }
        func order(_ a: Actor, _ b: Actor) -> Bool {
            // Healers and casters first, then whatever is closest to dying.
            let ca = a.abilities.isEmpty ? 1 : 0, cb = b.abilities.isEmpty ? 1 : 0
            if a.named != b.named { return !a.named }
            if ca != cb { return ca < cb }
            if a.hpPct != b.hpPct { return a.hpPct < b.hpPct }
            return a.id < b.id
        }
        assist = (awake.isEmpty ? cands : awake).min(by: order)
    }

    // MARK: Monsters

    /// Highest hate among targets the monster can currently see as alive.
    func topHate(_ m: Actor) -> Actor? {
        var best: Actor?
        var bh = -1.0
        let rooted = m.has(.root)
        for (id, h) in m.hate {
            guard let o = index[id], o.alive, !o.feigned, team(o) == .party else { continue }
            var v = h
            // A rooted monster hits whatever is in reach.
            if rooted && o.pos.dist(m.pos) <= meleeRange(m, o) { v += 1e9 }
            // Sitting down looks like weakness: your hate counts double, plus a flat bonus.
            if o.sitting { v = v * Simulation.sitHateMult + Simulation.sitHateBase + Simulation.sitHatePerLevel * Double(m.level) }
            if v > bh || (v == bh && id < (best?.id ?? Int.max)) { bh = v; best = o }
        }
        return best
    }

    func proximity(_ m: Actor) -> Bool {
        guard let t = m.tmpl else { return false }
        let r = m.has(.lull) ? 1.2 : t.aggro
        var best: Actor?
        var bd = Double.infinity
        for a in actors where a.alive && !a.feigned && team(a) == .party {
            let d = a.pos.dist(m.pos)
            guard d <= r, d < bd else { continue }
            guard considersPrey(m, a) else { continue }
            guard notices(m, a) else { continue }
            guard map.sees(m.pos, a.pos) else { continue }
            best = a; bd = d
        }
        guard let b = best else { return false }
        addHate(m, b, 1)
        return true
    }

    func mobThink(_ m: Actor) {
        guard time >= m.thinkAt, let t = m.tmpl else { return }
        m.thinkAt = time + 0.2
        for id in Array(m.hate.keys) {
            if let o = index[id], o.alive, team(o) == .party { continue }
            m.hate[id] = nil
        }
        switch m.ai {
        case .idle:
            if proximity(m) { return }
            if m.roam > 0 && m.moveGoal == nil && time >= m.roamAt {
                m.roamAt = time + rng.range(3, 9)
                let p = m.home + Vec2(rng.range(-m.roam, m.roam), rng.range(-m.roam, m.roam))
                if map.walk(p) { m.moveGoal = .point(p) }
            }
        case .returning:
            // Still remembers someone who has since stood up? Back we go.
            if topHate(m) != nil { m.ai = .combat; return }
            if proximity(m) { return }
            if m.pos.dist(m.home) < 0.6 {
                m.ai = .idle; m.hate = [:]; m.moveGoal = nil; m.fled = false; m.dmgBy = [:]; m.topHitter = 0
            } else { m.moveGoal = .point(m.home) }
        case .fleeing:
            fleeThink(m)
        case .combat:
            // A monster in a fight notices anyone sitting nearby, whether or not they have done anything to it.
            for a in actors where a.sitting && a.alive && a.isCharacter && m.hate[a.id] == nil && notices(m, a)
                && a.pos.dist(m.pos) <= t.aggro && map.sees(m.pos, a.pos) { m.hate[a.id] = 1 }
            guard let tgt = topHate(m) else {
                // Nobody left standing that it hates. Feigned players stay on the list until it gets home.
                m.target = nil; m.autoAttack = false; m.ai = .returning; m.moveGoal = .point(m.home)
                return
            }
            m.target = tgt.id; m.autoAttack = true
            if t.flees && !m.fled && m.hp < m.effMaxHP * 0.2 && !m.has(.root) { startFlee(m, from: tgt); return }
            if t.summons && m.pos.dist(tgt.pos) > 7 && time >= m.summonAt {
                m.summonAt = time + 8
                tgt.pos = m.pos + Vec2(0.8, 0); if !map.walk(tgt.pos) { tgt.pos = m.pos }
                tgt.moveGoal = nil; tgt.path = []
                say("\(m.name) summons \(tgt.name)!")
                fx.append(.text(tgt.id, "SUMMONED"))
            }
            if m.cast != nil { return }
            if time >= m.gcdAt {
                for id in m.abilities {
                    guard let ab = Abilities.all[id], ready(m, ab) else { continue }
                    var target: Actor? = tgt
                    switch ab.target {
                    case .ally:
                        target = actors.filter { $0.alive && isEnemyMob($0) && $0.ai != .idle && $0.hpPct < 55 && $0.pos.dist(m.pos) <= ab.range }
                            .min { $0.hpPct < $1.hpPct }
                    case .pbae:
                        if tgt.pos.dist(m.pos) > ab.radius * 0.8 { target = nil }
                    default: break
                    }
                    guard let tt = target else { continue }
                    if tryCast(m, ab, tt) == .ok {
                        if ab.cast > 0 { say("\(m.name) begins to cast \(ab.name).") }
                        return
                    }
                }
            }
            m.moveGoal = .actor(tgt.id, meleeRange(m, tgt) - 0.3)
        }
    }

    func startFlee(_ m: Actor, from threat: Actor) {
        m.ai = .fleeing; m.fled = true; m.autoAttack = false; m.fleeUntil = time + 10
        say("\(m.name) turns to flee!")
        fx.append(.text(m.id, "flees"))
        let f = m.tmpl?.faction ?? ""
        let friend = f.isEmpty ? nil : actors.filter { $0.alive && $0 !== m && isEnemyMob($0) && $0.ai == .idle && $0.tmpl?.faction == f && $0.pos.dist(m.pos) < 30 }
            .min { $0.pos.dist(m.pos) < $1.pos.dist(m.pos) }
        m.fleeTo = friend?.id
        if friend == nil {
            let away = (m.pos - threat.pos).norm
            for _ in 0..<6 {
                let p = m.pos + away * rng.range(5, 10) + Vec2(rng.range(-4, 4), rng.range(-4, 4))
                if map.walk(p) { m.moveGoal = .point(p); break }
            }
        }
    }

    func fleeThink(_ m: Actor) {
        if time >= m.fleeUntil || m.hp > m.effMaxHP * 0.4 { m.ai = .combat; return }
        if let f = actor(m.fleeTo), f.alive, f.ai == .idle {
            m.moveGoal = .actor(f.id, 1.5)
            if m.pos.dist(f.pos) < 2.4 {
                // Reached its friends: they come back with it.
                if let t = topHate(m) { addHate(f, t, 5) }
                m.ai = .combat
            }
        }
    }

    // MARK: Pets and charmed monsters

    func petThink(_ p: Actor) {
        guard time >= p.thinkAt else { return }
        p.thinkAt = time + 0.25
        guard let o = actor(p.charmedBy ?? p.owner), o.alive else { return }
        var t: Actor?
        if let ot = actor(o.target), ot.alive, hostile(p, ot), !ot.has(.mez), ot.ai == .combat || ot.ai == .fleeing { t = ot }
        if t == nil, let a = assist, a.alive, !a.has(.mez) { t = a }
        if t == nil { t = engaged.first { ($0.hate[o.id] != nil || $0.hate[p.id] != nil) && !$0.has(.mez) } }
        if let t = t {
            p.target = t.id; p.autoAttack = true
            p.moveGoal = .actor(t.id, meleeRange(p, t) - 0.3)
        } else {
            p.autoAttack = false; p.target = nil
            p.moveGoal = p.pos.dist(o.pos) > 2.5 ? .actor(o.id, 1.5) : nil
        }
    }

    // MARK: Party members

    func partyThink(_ a: Actor) {
        if a.id == controlled {
            // The player drives this one. Finish an order that needed us to get closer first.
            if let q = a.queued {
                if let ab = Abilities.all[q.ability], let t = index[q.target], validTarget(a, ab, t), !a.feigned {
                    if a.cast == nil {
                        switch tryCast(a, ab, t) {
                        case .ok: a.queued = nil
                        case .outOfRange: a.moveGoal = .actor(t.id, max(1.2, ab.range - 0.6))
                        case .noLOS: a.moveGoal = .actor(t.id, 1.5)
                        case .notReady: break          // cooling down: keep the order
                        case .invalid: a.queued = nil
                        }
                    }
                    if a.queued != nil { return }
                } else { a.queued = nil }
            }
            // Buffs the player has asked this character to keep up, when they are standing free.
            // A bard can sing on the move; everyone else has to be standing free.
            let free = (a.steer == nil && a.moveGoal == nil) || a.character?.cls == .bard
            if a.cast == nil, time >= a.gcdAt, !a.sitting, !a.ducking, !a.feigned, free { _ = plannedBuff(a, mayMove: false) }
            // Abilities the player has set to repeat fire as soon as they are ready and make sense.
            if a.cast == nil, time >= a.gcdAt, !a.sitting, !a.feigned { _ = runAutos(a, enemy: actor(a.target), mayMove: false) }
            // Otherwise only keep chasing what they told it to attack.
            if a.autoAttack {
                if let t = actor(a.target), t.alive, hostile(a, t) {
                    if a.chase && !castingSpell(a) { a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3) }
                }      // no target: attack stays on, as the player left it
            }
            return
        }
        guard time >= a.thinkAt else { return }
        a.thinkAt = time + 0.25
        if partyInCombat { a.sitting = false }      // incoming: on your feet
        if castingSpell(a) { if a.rules.contains(where: { $0.action == Special.heal }) { dropWastedHeal(a) }; return }
        if a.feigned {
            for r in a.rules where r.action == Special.stand {
                // Lying next to a camp that will never look away: after a while, just get up and run.
                if (wouldReturn(a) <= r.value && safeToStand(a)) || time - a.feignedAt > 20 {
                    a.feigned = false
                    say("\(a.name) stands up.")
                    break
                }
            }
            return
        }
        // A caster who has just been swung at takes one short step out of reach and then stops,
        // rather than running: far enough to break melee, not so far the tank loses the monster.
        if time < a.hopUntil { return }
        if let mid = a.backOffFrom {
            a.backOffFrom = nil
            if let m = index[mid], m.alive, !a.has(.root), a.pos.dist(m.pos) < meleeRange(m, a) + 0.5 {
                var away = (a.pos - m.pos).norm
                if away.length < 0.5 { away = Vec2(1, 0) }
                for ang in [0.0, 0.7, -0.7, 1.4, -1.4] {
                    let dir = Vec2(away.x * cos(ang) - away.y * sin(ang), away.x * sin(ang) + away.y * cos(ang))
                    let p = a.pos + dir * 2.6
                    if map.walk(p) && map.clear(a.pos, p) {
                        a.moveGoal = .point(p); a.hopUntil = time + 0.75; a.sitting = false
                        return
                    }
                }
            }
        }
        if a.cast != nil {
            // A bard mid-song: nothing new to start, but keep fighting and keeping up.
        } else if time >= a.gcdAt {
            // Planned buffs go up between fights before anything else; short ones (songs) are refreshed
            // mid-fight too, but only once nothing more urgent wants doing.
            if !partyInCombat && plannedBuff(a, mayMove: true) { return }
            // What the player set to repeat keeps going when they look away, ahead of the script.
            if runAutos(a, enemy: assist, mayMove: true) { return }
            if tactics(a) != .manual { for r in a.rules where runRule(a, r) { return } }
            if partyInCombat && plannedBuff(a, mayMove: true) { return }
        } else if case .none = a.pull {} else { return }   // mid-pull: do not drift back to formation between actions
        // Nothing better to start: carry on with the song already going.
        if partyInCombat { continueMelody(a) }
        defaultBehavior(a)
    }

    /// How much this character does by itself: what the player chose, or the usual for where it stands.
    /// Helpers outside the group default to support, so they do not take the kills they came to give away.
    public func tactics(_ a: Actor) -> Tactics { a.character?.tactics ?? (a.grouped ? .full : .support) }

    /// May the script use this ability without being asked?
    public func scriptMay(_ a: Actor, _ ab: Ability) -> Bool {
        if a.character?.scriptOff?.contains(ab.id) ?? false { return false }
        switch tactics(a) {
        case .full: return true
        case .support: return !ab.target.hostile
        case .manual: return false
        }
    }

    /// The abilities the script may pick from by itself (smart healing, pulling).
    func scriptAbilities(_ a: Actor) -> [String] {
        a.abilities.filter { id in Abilities.all[id].map { scriptMay(a, $0) } ?? false }
    }

    /// Fires the first auto-repeat ability that is ready and makes sense. True if it cast or is walking in.
    func runAutos(_ a: Actor, enemy: Actor?, mayMove: Bool) -> Bool {
        guard let autos = a.character?.autoUse else { return false }
        for id in autos {
            guard let ab = Abilities.all[id], a.abilities.contains(id), ready(a, ab), let t = autoTarget(a, ab, enemy: enemy) else { continue }
            switch tryCast(a, ab, t) {
            case .ok: return true
            case .outOfRange where mayMove: a.moveGoal = .actor(t.id, max(1.2, ab.range - 1.5)); return true
            case .noLOS where mayMove: a.moveGoal = .actor(t.id, 1.5); return true
            default: continue
            }
        }
        return false
    }

    /// Who a planned buff is meant for.
    func buffTargets(_ a: Actor, _ ab: Ability) -> [Actor] {
        guard let names = a.character?.buffPlan?[ab.id] else { return [] }
        return characters.filter { $0.alive && (names.contains("*") || names.contains($0.name)) }
    }

    /// Casts the first planned buff that someone is missing. Long buffs only between fights.
    func plannedBuff(_ a: Actor, mayMove: Bool) -> Bool {
        guard let plan = a.character?.buffPlan, !plan.isEmpty else { return false }
        for id in a.abilities where plan[id] != nil {
            guard let ab = Abilities.all[id], ready(a, ab) else { continue }
            if ab.isLongBuff && partyInCombat { continue }
            let need = buffTargets(a, ab).first { !hasEffect($0, ab, minLeft: renewAt(a, ab)) }
            guard let t = need else { continue }
            // Group and self buffs are cast on yourself and reach whoever is near.
            let tgt = (ab.target == .ally) ? t : a
            switch tryCast(a, ab, tgt) {
            case .ok: return true
            case .outOfRange where mayMove: a.moveGoal = .actor(tgt.id, max(1.2, ab.range - 1.5)); return true
            case .noLOS where mayMove: a.moveGoal = .actor(tgt.id, 1.5); return true
            default: continue
            }
        }
        return false
    }

    /// Who an auto-repeating ability should land on right now, or nil to hold it.
    /// It never starts a fight and never moves you: the target must already be fighting and in reach.
    func autoTarget(_ a: Actor, _ ab: Ability, enemy: Actor?) -> Actor? {
        // Mesmerize is for the extras, never the monster the party is killing.
        if ab.statusKinds.contains(.mez) {
            let sp = spell(a, ab)
            let adds = looseAdds().filter { !debuffHolding($0, sp) }
            if ab.target == .pbae {
                if let k = assist, k.pos.dist(a.pos) <= ab.radius { return nil }
                return adds.contains { $0.pos.dist(a.pos) <= ab.radius } ? a : nil
            }
            let clear = adds.filter { m in ab.target != .targetAE || assist.map { $0.pos.dist(m.pos) > ab.radius } ?? true }
            return clear.filter { $0.pos.dist(a.pos) <= ab.range }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        }
        switch ab.target {
        case .enemy, .targetAE:
            guard let t = enemy, t.alive, isEnemyMob(t), t.ai != .idle, !t.has(.mez) else { return nil }
            if ab.isBackstab && !canBackstab(a, t) { return nil }
            if debuffHolding(t, spell(a, ab)) { return nil }
            return t
        case .pbae:
            let sp = spell(a, ab)
            return engaged.contains { $0.pos.dist(a.pos) <= ab.radius && !debuffHolding($0, sp) } ? a : nil
        case .me, .group:
            // Buffs and songs: recast when about to lapse. Self-heals: when hurt. Anything else is a judgment call.
            if !ab.statusKinds.isEmpty && !ab.statusKinds.contains(.invuln) && !ab.statusKinds.contains(.mitigate) {
                return hasEffect(a, ab, minLeft: renewAt(a, ab)) ? nil : a
            }
            return ab.isHeal && a.hpPct < 50 ? a : nil
        case .ally:
            guard ab.isHeal else { return nil }
            return actors.filter { $0.alive && team($0) == .party && $0.hpPct < 60 && $0.pos.dist(a.pos) <= ab.range }.min { $0.hpPct < $1.hpPct }
        case .corpse:
            return nil
        }
    }

    /// Monsters that remember a feigned character and have nobody else to fight: they come back when it stands.
    func wouldReturn(_ a: Actor) -> Int {
        actors.filter { $0.alive && isEnemyMob($0) && $0.hate[a.id] != nil && topHate($0) == nil }.count
    }

    /// Nothing that has forgotten you is close enough to notice you getting up.
    func safeToStand(_ a: Actor) -> Bool {
        !actors.contains { m in
            m.alive && isEnemyMob(m) && m.hate[a.id] == nil && !m.has(.mez)
                && m.pos.dist(a.pos) <= (m.tmpl?.aggro ?? 5) + 1.5 && map.sees(m.pos, a.pos)
        }
    }

    func defaultBehavior(_ a: Actor) {
        let t = assist
        if a.stance == .melee, tactics(a) == .full, let t = t {
            a.target = t.id; a.autoAttack = true
            a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3)
            // Backstabbers work their way round to the monster's back while it is busy with someone else.
            if a.pierce && a.abilities.contains("backstab") && t.target != a.id && !behind(a, t) {
                let spot = t.pos - t.facing * (meleeRange(a, t) - 0.4)
                if map.walk(spot) { a.moveGoal = .point(spot) }
            }
            return
        }
        a.target = t?.id
        a.autoAttack = false
        let leader = actor(controlled).flatMap { $0.alive ? $0 : nil } ?? mainAssist
        if mode == .follow && leader === a { restIfIdle(a); return }
        let anchor = mode == .hold ? camp : (leader?.pos ?? a.pos)
        let chars = characters
        let i = chars.firstIndex { $0 === a } ?? 0
        let spot = slot(i, chars.count, around: anchor)
        let d = a.pos.dist(spot)
        // Casters mid-fight stay where they are rather than shuffling back and forth.
        if partyInCombat && a.stance == .ranged && t != nil && d < 14 { return }
        if d > (mode == .hold ? 0.8 : 2.2) { a.moveGoal = .point(spot) } else { restIfIdle(a) }
    }

    /// Scripted characters sit to recover between fights and get up when they are full.
    func restIfIdle(_ a: Actor) {
        guard !partyInCombat, a.moveGoal == nil, a.cast == nil else { return }
        a.sitting = a.manaPct < 99 || a.hpPct < 97
    }

    // MARK: Rules

    func runRule(_ a: Actor, _ r: Rule) -> Bool {
        if r.action == Special.stand { return false }
        if r.action == Special.pull { return tactics(a) == .full && pullStep(a, r) }
        if r.action == Special.heal { return smartHeal(a) }
        if r.action == Special.tap { return smartTap(a) }
        guard let ab = Abilities.all[r.action], a.abilities.contains(ab.id), scriptMay(a, ab), ready(a, ab) else { return false }
        // A puller flopping right on top of the camp gains nothing: get some distance first.
        guard let tgt = ruleTarget(a, r, ab) else { return false }
        // Save the backstab for when it will count: defaultBehavior is walking us round to the monster's back.
        if ab.isBackstab && !canBackstab(a, tgt) { return false }
        if r.action == "feign" {
            // Noticed on the way out: that counts as the pull. Turn around before even thinking about flopping.
            if case .going = a.pull { a.pull = .returning; a.pullFrom = a.pos }
            if case .returning = a.pull, a.pos.dist(a.pullFrom) < 9, a.hpPct > 35 { return false }
        }
        switch tryCast(a, ab, tgt) {
        case .ok: return true
        case .outOfRange: a.moveGoal = .actor(tgt.id, max(1.2, ab.range - 1.5)); return true
        case .noLOS: a.moveGoal = .actor(tgt.id, 1.5); return true
        default: return false
        }
    }

    /// A debuff that does no direct damage is not worth casting again while it still has time to
    /// run: only in its last 10 seconds, or its second half if it is shorter than 20.
    func debuffHolding(_ t: Actor, _ ab: Ability) -> Bool {
        var shortest = Double.infinity
        for e in ab.effects {
            switch e {
            case .status(_, let d, _, _): shortest = min(shortest, d)
            case .dmg, .dmgVs, .weapon, .lifetap, .taunt: return false
            default: break
            }
        }
        return shortest < .infinity && hasEffect(t, ab, minLeft: min(10, shortest / 2))
    }

    func hasEffect(_ t: Actor, _ ab: Ability, minLeft: Double = 0) -> Bool {
        if ab.effects.contains(where: { if case .charm = $0 { return true }; return false }) { return t.charmedBy != nil }
        return t.effects.contains { $0.ability == ab.id && $0.until - time > minLeft }
    }

    /// Engaged monsters that are neither the kill target nor already under control.
    func looseAdds() -> [Actor] {
        engaged.filter { m in
            m !== assist && m.ai == .combat && !m.has(.mez) && !m.has(.root)
                && (mode == .follow || m.pos.dist(camp) <= 14)
        }
    }

    func partyRested(_ pct: Int) -> Bool {
        if partyInCombat { return false }
        let chars = characters
        if chars.contains(where: { !$0.alive }) && chars.contains(where: { $0.alive && $0.abilities.contains("rez") }) { return false }
        for c in chars where c.alive {
            if c.hpPct < 75 { return false }
            if c.maxMana > 0 && c.manaPct < Double(pct) { return false }
        }
        return true
    }

    /// Evaluates the rule's condition and picks who the ability should land on. nil = rule does not fire.
    func ruleTarget(_ a: Actor, _ r: Rule, _ ab: Ability) -> Actor? {
        let v = Double(r.value)
        var enemyPick: Actor?
        var allyPick: Actor?
        var corpsePick: Actor?
        let allies = actors.filter { $0.alive && team($0) == .party && $0.pos.dist(a.pos) < 30 }
        switch r.cond {
        case .always: break
        case .inCombat: guard partyInCombat else { return nil }
        case .outOfCombat: guard !partyInCombat else { return nil }
        case .selfHPBelow: guard a.hpPct < v else { return nil }; allyPick = a
        case .selfManaBelow: guard a.manaPct < v else { return nil }
        case .selfManaAbove: guard a.manaPct > v else { return nil }
        case .allyHPBelow:
            guard let p = allies.filter({ $0.hpPct < v }).min(by: { $0.hpPct < $1.hpPct }) else { return nil }
            allyPick = p
        case .tankHPBelow:
            guard let tk = mainAssist, tk.alive, tk.hpPct < v else { return nil }
            allyPick = tk
        case .allyDead:
            guard let c = actors.first(where: { !$0.alive && $0.isCharacter }) else { return nil }
            corpsePick = c
        case .allyMissingBuff:
            // A buff plan for this ability replaces the blanket rule.
            if a.character?.buffPlan?[ab.id] != nil { return nil }
            if ab.isLongBuff && partyInCombat { return nil }
            let left = isSong(a, ab) ? renewAt(a, ab) : 2
            if ab.target == .me { guard !hasEffect(a, ab, minLeft: left) else { return nil } }
            else {
                // A group buff only reaches those nearby: someone off pulling is not a reason to cast it.
                let pool = ab.target == .group ? allies.filter { $0.isCharacter && $0.pos.dist(a.pos) <= 18 } : allies
                guard let p = pool.first(where: { !hasEffect($0, ab, minLeft: left) }) else { return nil }
                allyPick = p
            }
        case .targetLacksEffect:
            guard let m = assist, !hasEffect(m, ab) else { return nil }
        case .targetHPBelow: guard let m = assist, m.hpPct < v else { return nil }
        case .targetHPAbove: guard let m = assist, m.hpPct > v else { return nil }
        case .adds:
            let adds = looseAdds()
            guard adds.count >= r.value, let p = adds.first(where: { !hasEffect($0, ab, minLeft: 3) }) else { return nil }
            enemyPick = p
        case .lostAggro:
            let stray = engaged.filter { m in
                guard m.ai == .combat, !m.has(.mez), m.pos.dist(a.pos) < 14, let t = actor(m.target) else { return false }
                return t !== a && t.isCharacter
            }
            guard let p = stray.first(where: { $0 === assist }) ?? stray.first else { return nil }
            enemyPick = p
        case .enemiesOnMe:
            guard engaged.filter({ $0.ai == .combat && $0.target == a.id && !$0.has(.mez) }).count >= r.value else { return nil }
        case .enemiesNearMe:
            guard engaged.filter({ $0.pos.dist(a.pos) <= 5 }).count >= r.value else { return nil }
        case .enemyCasting:
            guard let p = engaged.first(where: { $0.cast != nil && ($0.cast!.done - time) > 0.4 }) else { return nil }
            enemyPick = p
        case .enemyFleeing:
            guard let p = engaged.first(where: { $0.ai == .fleeing && !hasEffect($0, ab) }) else { return nil }
            enemyPick = p
        case .noPet:
            guard !actors.contains(where: { $0.alive && $0.owner == a.id }) else { return nil }
        case .partyRested: guard partyRested(r.value) else { return nil }
        case .rememberedByAtMost: return nil
        }
        switch ab.target {
        case .enemy, .targetAE:
            if let e = enemyPick { return e }
            guard let m = assist, !m.has(.mez) else { return nil }
            return m
        case .ally: return allyPick ?? a
        case .corpse: return corpsePick ?? actors.first { !$0.alive && $0.isCharacter }
        case .pbae:
            return engaged.contains { $0.pos.dist(a.pos) <= ab.radius } ? a : nil
        case .me, .group: return a
        }
    }

    // MARK: Pulling

    /// Cheapest ranged thing this character can use to get a monster's attention.
    func pullAbility(_ a: Actor) -> Ability? {
        scriptAbilities(a).compactMap { Abilities.all[$0] }
            .filter { $0.target == .enemy && $0.range >= 8 && ready(a, $0) && !$0.statusKinds.contains(.mez) && !$0.statusKinds.contains(.lull)
                && !$0.effects.contains { if case .charm = $0 { return true }; return false } }
            .min { ($0.cast, $0.mana + $0.mpl) < ($1.cast, $1.mana + $1.mpl) }
    }

    /// The "@pull" action: walk out, tag the nearest idle monster, run it back to camp.
    /// Only works while the party is holding a camp.
    func pullStep(_ a: Actor, _ r: Rule) -> Bool {
        guard mode == .hold else { a.pull = .none; return false }
        switch a.pull {
        case .none:
            guard r.cond == .partyRested ? partyRested(r.value) : !partyInCombat else { return false }
            let idle = actors.filter { $0.alive && isEnemyMob($0) && $0.ai == .idle }
            guard let m = idle.min(by: { $0.pos.dist(camp) < $1.pos.dist(camp) }) else { return false }
            a.pull = .going(m.id)
            return true
        case .going(let id):
            guard let m = index[id], m.alive, isEnemyMob(m) else { a.pull = .none; return true }
            a.autoAttack = false
            if m.ai != .idle || actors.contains(where: { isEnemyMob($0) && $0.alive && $0.hate[a.id] != nil }) {
                a.pull = .returning; a.pullFrom = a.pos
                return true
            }
            let ab = pullAbility(a)
            if let ab = ab, a.pos.dist(m.pos) <= ab.range - 0.5, map.sees(a.pos, m.pos) {
                tryCast(a, ab, m)
                return true
            }
            a.moveGoal = .actor(id, ab != nil ? 1.5 : 0.8)
            return true
        case .returning:
            a.autoAttack = false
            let chasing = actors.contains { isEnemyMob($0) && $0.alive && $0.hate[a.id] != nil }
            if a.pos.dist(camp) < 2.0 || !chasing { a.pull = .none; return false }
            a.moveGoal = .point(camp)
            return true
        }
    }
}
