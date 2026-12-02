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
            // Anyone sitting down goes straight to the top of the list.
            if o.sitting { v += 1e6 }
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
                m.ai = .idle; m.hate = [:]; m.moveGoal = nil; m.fled = false; m.topHitter = 0
            } else { m.moveGoal = .point(m.home) }
        case .fleeing:
            fleeThink(m)
        case .combat:
            // A monster in a fight notices anyone sitting nearby, whether or not they have done anything to it.
            for a in actors where a.sitting && a.alive && a.isCharacter && m.hate[a.id] == nil
                && a.pos.dist(m.pos) <= t.aggro + 2 && map.sees(m.pos, a.pos) { m.hate[a.id] = 1 }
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
        if let ot = actor(o.target), ot.alive, hostile(p, ot), ot.ai == .combat || ot.ai == .fleeing { t = ot }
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
            // Otherwise only keep chasing what they told it to attack.
            if a.autoAttack {
                if let t = actor(a.target), t.alive, hostile(a, t) {
                    if a.chase && a.cast == nil { a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3) }
                } else { a.autoAttack = false; a.chase = false }
            }
            return
        }
        guard time >= a.thinkAt else { return }
        a.thinkAt = time + 0.25
        if partyInCombat { a.sitting = false }      // incoming: on your feet
        if a.cast != nil { return }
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
        if time >= a.gcdAt {
            for r in a.rules where runRule(a, r) { return }
        } else if case .none = a.pull {} else { return }   // mid-pull: do not drift back to formation between actions
        defaultBehavior(a)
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
        if a.stance == .melee, let t = t {
            a.target = t.id; a.autoAttack = true
            a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3)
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
        if r.action == Special.pull { return pullStep(a, r) }
        guard let ab = Abilities.all[r.action], a.abilities.contains(ab.id), ready(a, ab) else { return false }
        // A puller flopping right on top of the camp gains nothing: get some distance first.
        guard let tgt = ruleTarget(a, r, ab) else { return false }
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
            if ab.isLongBuff && partyInCombat { return nil }
            if ab.target == .me { guard !hasEffect(a, ab, minLeft: 2) else { return nil } }
            else {
                let pool = ab.target == .group ? allies.filter { $0.isCharacter } : allies
                guard let p = pool.first(where: { !hasEffect($0, ab, minLeft: 2) }) else { return nil }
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
        a.abilities.compactMap { Abilities.all[$0] }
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
