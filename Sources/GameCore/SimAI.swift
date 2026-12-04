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
        // What the player is attacking. Whether the group piles in on it is the player's setting.
        let me = actor(controlled)
        if engageRule != .onCall, let c = me, c.alive, c.autoAttack, engageRule == .withMe || c === ma,
           let t = actor(c.target), t.alive, isEnemyMob(t) { assist = t; return }
        var cands: [Actor]
        if engageRule == .onCall, let c = me, c.alive {
            // Waiting for the call: the group only defends itself. A monster that is on the player, or
            // on the player's pet, is left alone.
            cands = engaged.filter { m in
                guard let t = actor(m.target), t.alive, team(t) == .party else { return false }
                return t !== c && t.owner != c.id && t.charmedBy != c.id
            }
        } else {
            // In hold mode the party only fights what reaches camp. That is what makes pulling work.
            cands = engaged.filter { mode == .hold ? $0.pos.dist(camp) <= 11 : $0.pos.dist(ma.pos) <= 22 }
            // Nothing at camp, but something held just outside it (crowd control reaches out to 14):
            // go and kill that rather than keep it mesmerized for ever.
            if cands.isEmpty && mode == .hold { cands = engaged.filter { $0.pos.dist(camp) <= 14 && ($0.has(.mez) || $0.has(.root)) } }
        }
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
        // Loose monsters before parked ones: a rooted add is left standing until the rest are dead.
        let loose = awake.filter { !$0.has(.root) }
        // Only mesmerized monsters left: with a player driving, the group waits. It is the player's
        // call to wake one (attack it, or call it with G), or it wakes when the spell runs out.
        // With nobody driving, the group gets on with it.
        let asleep = me == nil ? cands : []
        assist = (loose.isEmpty ? (awake.isEmpty ? asleep : awake) : loose).min(by: order)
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
            // So does being far below the rest of your group: the runt gets picked off.
            let over = outclassed(o)
            if over > 0 {
                v = v * min(Simulation.runtHateCap, 1 + Simulation.runtHateMult * Double(over)) + Simulation.runtHatePerLevel * Double(over) * Double(m.level)
            }
            if v > bh || (v == bh && id < (best?.id ?? Int.max)) { bh = v; best = o }
        }
        return best
    }

    /// How many levels a group member is below the point where monsters single them out: more than
    /// `runtGap` levels under the highest in the group. Helpers outside the group neither count
    /// towards the highest nor are singled out, so power-levelling is untouched.
    func outclassed(_ a: Actor) -> Int {
        guard a.isCharacter, a.grouped else { return 0 }
        let top = characters.filter { $0.alive && $0.grouped }.map { $0.level }.max() ?? a.level
        return max(0, top - a.level - Simulation.runtGap)
    }

    func proximity(_ m: Actor) -> Bool {
        guard let t = m.tmpl else { return false }
        let r = m.has(.lull) ? 1.2 : t.aggro
        var best: Actor?
        var bd = Double.infinity
        for a in actors where a.alive && !a.feigned && team(a) == .party {
            let d = a.pos.dist(m.pos)
            // The runt of a group is noticed from further off.
            let reach = m.has(.lull) ? r : r * min(2, 1 + 0.1 * Double(outclassed(a)))
            guard d <= reach, d < bd else { continue }
            guard considersPrey(m, a) else { continue }
            guard notices(m, a) else { continue }
            guard map.sees(m.pos, a.pos) else { continue }
            best = a; bd = d
        }
        guard let b = best else { m.noticeAt = 0; return false }
        // It takes a moment to react: time enough to duck back round the corner.
        if Simulation.noticeDelay > 0 {
            if m.noticeAt == 0 {
                m.noticeAt = time + Simulation.noticeDelay
                m.moveGoal = nil; m.path = []
                let d = (b.pos - m.pos).norm
                if d != .zero { m.facing = d }
                fx.append(.text(m.id, "?"))
                return false
            }
            if time < m.noticeAt { return false }
        }
        m.noticeAt = 0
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
            if answerCall(m) { return }
            if proximity(m) { return }
            if m.noticeAt > 0 || m.helpAt > 0 { return }      // staring at someone: no wandering off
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
            // Rooted, it cannot run, so it does not try: it turns and fights to the last (to-do 87).
            // Once the root is gone it may run again.
            if m.has(.root) { m.ai = .combat; m.fled = false; fx.append(.text(m.id, "turns to fight")); return }
            fleeThink(m)
        case .combat:
            // A monster in a fight notices anyone sitting nearby, whether or not they have done anything to it.
            for a in actors where a.alive && a.isCharacter && (a.sitting || outclassed(a) > 0) && m.hate[a.id] == nil && notices(m, a)
                && a.pos.dist(m.pos) <= t.aggro && map.sees(m.pos, a.pos) { m.hate[a.id] = 1 }
            // Someone lying feigned is remembered for a while, longest by whatever stands nearest.
            for (id, at) in m.forgetAt {
                guard let o = index[id], o.alive, o.feigned, m.hate[id] != nil else { m.forgetAt[id] = nil; continue }
                if time >= at { m.forgetAt[id] = nil; m.hate[id] = nil; fx.append(.text(m.id, "loses interest")) }
            }
            guard let tgt = topHate(m) else {
                m.target = nil; m.autoAttack = false
                // Nobody left standing that it hates. It waits over a body it still suspects, and goes home when it stops caring.
                if !m.forgetAt.isEmpty { m.moveGoal = nil; m.path = []; return }
                m.ai = .returning; m.moveGoal = .point(m.home)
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
        // What its owner is fighting: a monster already in the fight, or one the owner has started
        // swinging at, even before that monster has noticed anybody.
        if let ot = actor(o.target), ot.alive, hostile(p, ot), !ot.has(.mez),
           ot.ai == .combat || ot.ai == .fleeing || (o.autoAttack && isEnemyMob(ot)) { t = ot }
        if t == nil, let a = assist, a.alive, !a.has(.mez) { t = a }
        if t == nil { t = engaged.first { ($0.hate[o.id] != nil || $0.hate[p.id] != nil) && !$0.has(.mez) } }
        if let t = t {
            p.target = t.id; p.autoAttack = true
            p.moveGoal = .actor(t.id, meleeRange(p, t) - 0.3)
            if let spot = rearSpot(p, t) { p.moveGoal = .point(spot) }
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
            // The same goes for a pet: called between fights when there is none.
            if a.cast == nil, time >= a.gcdAt, !a.sitting, !a.ducking, !a.feigned, free, !partyInCombat, a.steer == nil, a.moveGoal == nil { _ = keepPet(a) }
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
        // Incoming: on your feet. A caster running low sits back down between casts while nothing wants it.
        a.meditating = partyInCombat && wantsToMeditate(a)
        if partyInCombat && !a.meditating { a.sitting = false }
        if castingSpell(a) { if a.rules.contains(where: { $0.action == Special.heal }) { dropWastedHeal(a) }; return }
        if a.feigned {
            for r in a.rules where r.action == Special.stand {
                // Lying next to a camp that will never look away: after a while, just get up and run.
                if (wouldReturn(a) <= r.value && safeToStand(a)) || time - a.feignedAt > 45 {
                    a.feigned = false
                    // Get some distance before flopping again, or a puller noticed on standing never leaves the spot.
                    a.pullFrom = a.pos
                    say("\(a.name) stands up.")
                    break
                }
            }
            return
        }
        // A caster who has just been swung at takes one short step out of reach and then stops,
        // rather than running: far enough to break melee, not so far the tank loses the monster.
        if time < a.hopUntil { return }
        if a.backOffFrom == nil, a.stance == .ranged, let parked = parkedInReach(a) { a.backOffFrom = parked.id }
        if let mid = a.backOffFrom {
            a.backOffFrom = nil
            if let m = index[mid], m.alive, !a.has(.root), a.pos.dist(m.pos) < meleeRange(m, a) + 0.5 {
                if let p = hopSpot(a, from: m) {
                    hops += 1
                    if actors.contains(where: { $0.alive && isEnemyMob($0) && $0.ai == .idle && $0.pos.dist(p) <= ($0.tmpl?.aggro ?? 5) }) { hopsIntoAdds += 1 }
                    a.moveGoal = .point(p); a.hopUntil = time + 0.75; a.sitting = false
                    return
                }
            }
        }
        if a.cast != nil {
            // A bard mid-song: nothing new to start, but keep fighting and keeping up.
        } else if time >= a.gcdAt {
            // Planned buffs go up between fights before anything else; short ones (songs) are refreshed
            // mid-fight too, but only once nothing more urgent wants doing.
            if !partyInCombat && plannedBuff(a, mayMove: true) { return }
            if !partyInCombat && keepPet(a) { return }
            // What the player set to repeat keeps going when they look away, ahead of the script.
            if runAutos(a, enemy: assist, mayMove: true) { return }
            if tactics(a) != .manual { for r in a.rules where runRule(a, r) { return } }
            if tactics(a) != .manual && runGear(a) { return }
            // Mid-fight a lost pet is called back only once nothing in the script wanted doing first.
            if keepPet(a) { return }
            if partyInCombat && plannedBuff(a, mayMove: true) { return }
        } else if case .none = a.pull {} else { return }   // mid-pull: do not drift back to formation between actions
        // Nothing better to start: carry on with the song already going.
        if partyInCombat { continueMelody(a) }
        defaultBehavior(a)
        if a.meditating, a.cast == nil, a.moveGoal == nil, time >= a.gcdAt { a.sitting = true }
    }

    /// Where a caster steps to get out of a monster's reach. Tries a ring of spots and takes the best:
    /// out of reach, close to the rest of the group, and not inside the notice range of a monster
    /// that is not in the fight yet (nor next to another one that is). nil when boxed in.
    func hopSpot(_ a: Actor, from m: Actor, step: Double = 2.6) -> Vec2? {
        var away = (a.pos - m.pos).norm
        if away.length < 0.5 { away = Vec2(1, 0) }
        let others = characters.filter { $0 !== a && $0.alive }
        var center = a.pos
        if !others.isEmpty { center = others.reduce(Vec2(0, 0)) { $0 + $1.pos } * (1.0 / Double(others.count)) }
        let mobs = actors.filter { $0.alive && $0 !== m && isEnemyMob($0) && !$0.has(.mez) }
        let reach = meleeRange(m, a)
        var best: Vec2?, bestScore = Double.infinity
        for i in 0..<12 {
            let ang = Double(i) * .pi / 6
            let dir = Vec2(away.x * steadyCos(ang) - away.y * steadySin(ang), away.x * steadySin(ang) + away.y * steadyCos(ang))
            let p = a.pos + dir * step
            guard map.walk(p), map.clear(a.pos, p) else { continue }
            let gap = p.dist(m.pos)
            // Has to open some distance, and not by running through the monster.
            guard gap > a.pos.dist(m.pos) + 0.5 else { continue }
            var score = p.dist(center) - min(gap, reach + 2) * 1.5
            for o in mobs {
                let d = min(p.dist(o.pos), ((a.pos + p) * 0.5).dist(o.pos))
                if o.ai == .idle {
                    let r = o.has(.lull) ? 1.2 : (o.tmpl?.aggro ?? 5)
                    if d <= r + 1 { score += 100 } else if d <= r + 4 { score += (r + 4 - d) * 3 }
                } else if o.ai == .combat || o.ai == .fleeing {
                    let r = meleeRange(o, a) + 1
                    if d <= r { score += 8 } else if d <= r + 2 { score += (r + 2 - d) * 2 }
                }
            }
            if score < bestScore { bestScore = score; best = p }
        }
        return best
    }

    /// Mid-fight meditation for scripted casters: below half mana (and then on up to 65%), as long as
    /// sitting down would not bring a monster over.
    func wantsToMeditate(_ a: Actor) -> Bool {
        guard Simulation.midFightMeditate, a.stance == .ranged, a.maxMana > 0, a.character?.cls != .bard, !a.feigned, a.id != controlled else { return false }
        if case .none = a.pull {} else { return false }
        return a.manaPct < (a.sitting ? 65 : 50) && safeToSit(a)
    }

    /// Sitting multiplies what a monster thinks of you. Safe means no monster in the fight is on this
    /// character now, and none would rate it, seated, above 70% of what it feels for its current target.
    func safeToSit(_ a: Actor) -> Bool {
        for m in engaged where m.ai == .combat && !m.has(.mez) {
            if m.target == a.id { return false }
            let mine: Double
            if let h = m.hate[a.id] { mine = h }
            else if a.pos.dist(m.pos) <= (m.tmpl?.aggro ?? 5) + 1 { mine = 1 }
            else { continue }
            let top = m.hate[m.target ?? -1] ?? 0
            let seated = mine * Simulation.sitHateMult + Simulation.sitHateBase + Simulation.sitHatePerLevel * Double(m.level)
            if seated > top * 0.7 { return false }
        }
        return true
    }

    /// Nothing but damage: the spells a caster saving mana goes without.
    func onlyDamage(_ ab: Ability) -> Bool {
        ab.target.hostile && ab.effects.allSatisfy {
            switch $0 {
            case .dmg, .dmgVs: return true
            case .status(let k, _, _, _): return k == .dot
            default: return false
            }
        }
    }

    /// How much this character does by itself: what the player chose, or the usual for where it stands.
    /// Helpers outside the group default to support, so they do not take the kills they came to give away.
    public func tactics(_ a: Actor) -> Tactics { a.character?.tactics ?? (a.grouped ? .full : .support) }

    /// May the script use this ability without being asked?
    public func scriptMay(_ a: Actor, _ ab: Ability) -> Bool {
        if a.character?.scriptOff?.contains(ab.id) ?? false { return false }
        if yields(a, ab) { return false }
        switch tactics(a) {
        case .full: return true
        case .support: return !ab.target.hostile
        case .manual: return false
        }
    }

    /// Marked as only the back-up for this ability, and someone whose job it is can do it right now.
    public func yields(_ a: Actor, _ ab: Ability) -> Bool {
        guard a.character?.scriptBackup?.contains(ab.id) ?? false else { return false }
        return dutyHolder(besides: a, ab) != nil
    }

    /// Another member who has this spell (or one from the same stacking group) as a main job and is
    /// in a state to cast it: alive, awake, nearby, allowed by tactics, with the mana, not on a long
    /// cooldown. A character the player is driving counts only if it has the spell on auto-repeat.
    public func dutyHolder(besides a: Actor, _ ab: Ability) -> Actor? {
        characters.first { o in
            guard o !== a, o.alive, !incapacitated(o), !o.has(.fear), !o.feigned, o.pos.dist(a.pos) <= 40, let c = o.character else { return false }
            let theirs = o.abilities.compactMap { Abilities.all[$0] }.first { $0.id == ab.id }
                ?? o.abilities.compactMap { Abilities.all[$0] }.first { ab.stack != nil && $0.stack == ab.stack }
            guard let line = theirs, !(c.scriptBackup?.contains(line.id) ?? false) else { return false }
            guard cooldownLeft(o, line) <= 6, o.mana >= cost(o, line), manaFor(o, line) else { return false }
            if o.id == controlled { return c.autoUse?.contains(line.id) ?? false }
            return scriptMay(o, line)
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
            guard let ab = Abilities.all[id], a.abilities.contains(id), ready(a, ab), let t = autoTarget(a, ab, enemy: enemy),
                  !wouldWake(a, ab, t) else { continue }
            // A reserve set by hand holds auto-repeat too; the usual one for a class does not.
            if a.character?.reserve != nil && !manaFor(a, ab) { continue }
            switch tryCast(a, ab, t) {
            case .ok: return true
            case .outOfRange where mayMove: a.moveGoal = .actor(t.id, max(1.2, ab.range - 1.5)); return true
            case .noLOS where mayMove: a.moveGoal = .actor(t.id, 1.5); return true
            default: continue
            }
        }
        return false
    }

    /// A caster with a pet spell calls the pet when it has none, and again when it dies, without
    /// being asked. A charmed monster counts as the pet. "Never cast by itself" on the spell, or
    /// doing nothing unasked, turns it off.
    func keepPet(_ a: Actor) -> Bool {
        guard a.isCharacter, !a.hidden, !a.sneaking, pets(of: a).isEmpty else { return false }
        let line = a.abilities.compactMap { Abilities.all[$0] }.first { ab in
            ab.effects.contains { if case .pet = $0 { return true }; return false }
        }
        guard let ab = line, scriptMay(a, ab), ready(a, ab), manaFor(a, ab) else { return false }
        if case .ok = tryCast(a, ab, a) { return true }
        return false
    }

    public func pets(of a: Actor) -> [Actor] { actors.filter { $0.alive && ($0.owner == a.id || $0.charmedBy == a.id) } }

    /// Who a planned buff is meant for.
    func buffTargets(_ a: Actor, _ ab: Ability) -> [Actor] {
        guard let names = a.character?.buffPlan?[ab.id] else { return [] }
        return characters.filter { $0.alive && (names.contains("*") || names.contains($0.name)) }
    }

    /// Casts the first planned buff that someone is missing. Long buffs only between fights.
    func plannedBuff(_ a: Actor, mayMove: Bool) -> Bool {
        guard let plan = a.character?.buffPlan, !plan.isEmpty else { return false }
        for id in a.abilities where plan[id] != nil {
            guard let ab = Abilities.all[id], ready(a, ab), !yields(a, ab) else { continue }
            if ab.isLongBuff && partyInCombat { continue }
            // A self-only buff is for the caster whoever is named. A group buff counts only those it
            // would reach, and a short one (a song) goes by the caster's own copy so that a late
            // arrival does not cut it short for everyone else.
            var want = buffTargets(a, ab)
            if ab.target == .me || (ab.target == .group && !spell(a, ab).isLongBuff) { want = [a] }
            if ab.target == .group { want = want.filter { $0.pos.dist(a.pos) <= 18 } }
            if ab.petOnly { want = pets(of: a) }
            // Half of a pair (the single spell and the group one of a kind, both asked for): the two
            // are weighed as one job, and this half is cast only when it is the cheaper way.
            let paired = pairedBuff(a, ab)
            if let p = paired, p == nil { continue }
            guard let t = paired.flatMap({ $0 }) ?? want.first(where: { !covered(a, $0, ab, minLeft: renewAt(a, ab)) }) else { continue }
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
            let adds = looseAdds().filter { !debuffHolding(a, $0, ab) }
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
            if debuffHolding(a, t, ab) { return nil }
            return t
        case .pbae:
            return engaged.contains { $0.pos.dist(a.pos) <= ab.radius && !debuffHolding(a, $0, ab) } ? a : nil
        case .me, .group:
            // Buffs and songs: recast when about to lapse. Self-heals: when hurt. Anything else is a judgment call.
            if !ab.statusKinds.isEmpty && !ab.statusKinds.contains(.invuln) && !ab.statusKinds.contains(.mitigate) {
                return covered(a, a, ab, minLeft: renewAt(a, ab)) ? nil : a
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
            if t.has(.mez) {
                // Only mesmerized monsters are left, and this is the next to die. Everyone walks up
                // to it, but one member wakes it: the warrior, with a taunt first so that it turns
                // on the warrior and nobody else.
                a.autoAttack = false
                a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3)
                guard mayWake(a, t) else { return }
                if let taunt = Abilities.all["taunt"], a.abilities.contains("taunt"), scriptMay(a, taunt), cooldownLeft(a, taunt) <= 0 {
                    switch tryCast(a, taunt, t) {
                    case .ok, .notReady: break
                    default: a.autoAttack = a.pos.dist(t.pos) <= meleeRange(a, t)   // cannot taunt from here: just hit it
                    }
                } else { a.autoAttack = true }
                return
            }
            // Standing in reach of a parked monster wastes the root: it hits whoever is nearest. Whoever
            // the kill target is on walks out of its reach and the fight follows; the rest follow the fight.
            if !t.has(.root), t.target == a.id, time >= a.hopUntil, let parked = parkedInReach(a), let p = hopSpot(a, from: parked, step: 3.5) {
                a.moveGoal = .point(p); a.hopUntil = time + 1.2
                return
            }
            if time < a.hopUntil, case .point = a.moveGoal { return }
            a.moveGoal = .actor(t.id, meleeRange(a, t) - 0.3)
            // Anyone the monster is not fighting works their way round to its back, out of reach of ripostes.
            if let spot = rearSpot(a, t) { a.moveGoal = .point(spot) }
            return
        }
        a.target = t?.id
        a.autoAttack = false
        let leader = actor(controlled).flatMap { $0.alive ? $0 : nil } ?? mainAssist
        if mode == .follow && leader === a { restIfIdle(a); return }
        // The rest wait where they are while the one in front scouts ahead unseen.
        if mode == .follow, let l = leader, l.hidden || l.sneaking, !partyInCombat { restIfIdle(a); return }
        let anchor = mode == .hold ? camp : (leader?.pos ?? a.pos)
        let chars = characters
        let i = chars.firstIndex { $0 === a } ?? 0
        let spot = slot(i, chars.count, around: anchor)
        let d = a.pos.dist(spot)
        // Casters mid-fight stay where they are rather than shuffling back and forth.
        if partyInCombat && a.stance == .ranged && t != nil && d < 14 { return }
        if d > (mode == .hold ? 0.8 : 2.2) { a.moveGoal = .point(spot) } else { restIfIdle(a) }
    }

    /// What the gear lets a scripted character do that no rule of theirs mentions: a click effect
    /// that protects them is kept up (one for the whole party is saved for a fight), one that hurts goes on the party's target, and a bow or
    /// thrown weapon is used on the party's target while it is still out of reach.
    func runGear(_ a: Actor) -> Bool {
        guard let c = a.character else { return false }
        for id in c.itemAbilities where !a.rules.contains(where: { $0.action == id }) {
            guard let ab = Abilities.all[id], a.abilities.contains(id), scriptMay(a, ab), ready(a, ab) else { continue }
            if id == "shoot" || ab.target.hostile {
                guard tactics(a) == .full, let t = assist, t.alive, hostile(a, t), !wouldWake(a, ab, t), map.sees(a.pos, t.pos) else { continue }
                let d = a.pos.dist(t.pos)
                // In reach of a blade, the blade is better.
                if id == "shoot" && (a.stance != .melee || d < meleeRange(a, t) + 3 || d > ab.range) { continue }
                if case .ok = tryCast(a, ab, t) { return true }
            } else if ab.target == .me || ab.target == .group, case .status(let k, _, _, _)? = ab.effects.first, !a.has(k), ab.target == .me || partyInCombat {
                if case .ok = tryCast(a, ab, a) { return true }
            }
        }
        return false
    }

    /// Scripted characters sit to recover between fights and get up when they are full.
    func restIfIdle(_ a: Actor) {
        guard !partyInCombat, a.moveGoal == nil, a.cast == nil else { return }
        a.sitting = a.manaPct < 99 || a.hpPct < 97
    }

    // MARK: Rules

    func runRule(_ a: Actor, _ r: Rule) -> Bool {
        if r.action == Special.stand { return false }
        if r.action == Special.pull { return tactics(a) == .full && engageRule != .onCall && pullStep(a, r) }
        if r.action == Special.heal { return smartHeal(a) }
        if r.action == Special.tap { return smartTap(a) }
        if r.action == Special.dots { return smartDots(a) }
        if r.action == Special.root { return smartRoot(a) }
        guard let ab = Abilities.all[r.action], a.abilities.contains(ab.id), scriptMay(a, ab), ready(a, ab) else { return false }
        // A puller flopping right on top of the camp gains nothing: get some distance first.
        guard let tgt = ruleTarget(a, r, ab) else { return false }
        // Nothing that would hurt a mesmerized monster, an area spell that reaches one included.
        if wouldWake(a, ab, tgt) { return false }
        // Save the backstab for when it will count: defaultBehavior is walking us round to the monster's back.
        if ab.isBackstab && !canBackstab(a, tgt) { return false }
        // Saving mana: heals, crowd control and debuffs still go out, plain damage waits.
        if a.meditating && onlyDamage(spell(a, ab)) { return false }
        if !manaFor(a, ab) { return false }
        // Told to wait for the call, with nothing called yet: no crowd control or taunts either.
        if ab.target.hostile && engageRule == .onCall && assist == nil && actor(controlled) != nil { return false }
        // Whatever the rule's condition, a debuff or damage-over-time spell still running is left alone.
        if ab.target.hostile && tgt !== a && debuffHolding(a, tgt, ab) { return false }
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

    /// Priests in a group keep their mana for healing: damage over time only above this much, direct
    /// damage only above the higher mark. Nobody else holds back, and neither does a priest alone.
    public static var priestDotMana = 70.0, priestNukeMana = 80.0

    /// Enchanters in a group keep half their mana for mesmerize unless told otherwise.
    public static var enchanterReserve = 50.0

    /// Does this ability wait for the mana reserve? Damage and damage over time do unless switched
    /// by hand; everything else (heals, crowd control, debuffs, buffs) does not unless switched.
    public func waitsForReserve(_ a: Actor, _ line: Ability) -> Bool {
        let ab = spell(a, line)
        guard cost(a, ab) > 0 else { return false }
        return (ab.isDotLine || onlyDamage(ab)) != (a.character?.reserveFlip?.contains(line.id) ?? false)
    }

    /// The share of mana (percent) below which this ability is not cast unasked. Zero: no limit.
    /// A reserve set by hand counts everywhere; the usual one for a class only in a group.
    public func reserveLine(_ a: Actor, _ line: Ability) -> Double {
        guard let c = a.character, waitsForReserve(a, line) else { return 0 }
        if let r = c.reserve { return Double(r) }
        guard characters.count > 1 else { return 0 }
        switch c.cls {
        case .cleric, .druid, .shaman: return spell(a, line).isDotLine ? Simulation.priestDotMana : Simulation.priestNukeMana
        case .enchanter: return Simulation.enchanterReserve
        default: return 0
        }
    }

    /// The reserve as shown to the player: what was set, or the usual for the class.
    public func usualReserve(_ a: Actor) -> Int {
        guard characters.count > 1, let cls = a.character?.cls else { return 0 }
        switch cls {
        case .cleric, .druid, .shaman: return Int(Simulation.priestDotMana)
        case .enchanter: return Int(Simulation.enchanterReserve)
        default: return 0
        }
    }

    func manaFor(_ a: Actor, _ line: Ability) -> Bool { a.manaPct >= reserveLine(a, line) }

    /// Puts each damage-over-time spell the script may use on the group's target, one at a time, and
    /// keeps them up. Only the target everyone is on: an add is likely to be mesmerized, and damage
    /// would wake it. Not on a monster about to die, where most of the spell would go to waste.
    func smartDots(_ a: Actor) -> Bool {
        guard !a.meditating, let m = assist, m.alive, !m.has(.mez), hostile(a, m) else { return false }
        guard m.hpPct > 30 || m.named else { return false }
        for line in scriptAbilities(a).compactMap({ Abilities.all[$0] }) where line.isDotLine {
            guard ready(a, line), manaFor(a, line), !debuffHolding(a, m, line) else { continue }
            switch tryCast(a, line, m) {
            case .ok: return true
            case .outOfRange: a.moveGoal = .actor(m.id, max(1.2, line.range - 1.5)); return true
            case .noLOS: a.moveGoal = .actor(m.id, 1.5); return true
            default: continue
            }
        }
        return false
    }

    /// "@root": park what nobody can mesmerize. Root theory, as players describe it:
    /// - root is the stand-in for mesmerize, so it is left alone while a mesmerizer can do the job;
    /// - a rooted monster hits whoever is nearest, so the best time is before it reaches anyone, and
    ///   the next best is when it is on someone who can step away (a caster, not the tank);
    /// - it is recast just before it runs out, and nothing is thrown at a parked monster;
    /// - it also stops a monster that turns to run when nobody has snared it.
    func smartRoot(_ a: Actor) -> Bool {
        guard let line = Abilities.all["root"], a.abilities.contains("root"), scriptMay(a, line), ready(a, line) else { return false }
        let ab = spell(a, line)
        func rootable(_ m: Actor) -> Bool {
            m.alive && hostile(a, m) && !m.has(.mez) && !(m.tmpl?.immune.contains(.root) ?? false)
                && !covered(a, m, ab, minLeft: ab.cast + 1.5)
        }
        var pick: Actor?
        // A runner nobody has slowed: hold it before it fetches friends.
        if let f = engaged.first(where: { $0.ai == .fleeing && !$0.has(.snare) && rootable($0) }) { pick = f }
        if pick == nil {
            var adds = engaged.filter { m in
                m !== assist && m.ai == .combat && rootable(m) && (mode == .follow || m.pos.dist(camp) <= 16)
            }
            // Leave to a mesmerizer what a mesmerizer can hold.
            if !mezzers(besides: a).isEmpty { adds.removeAll { !($0.tmpl?.immune.contains(.mez) ?? false) } }
            // Rooted next to a fighter it just keeps hitting the fighter: only one that has not reached the
            // melee is worth it. On its way in comes first, then one that is on a caster who can step away.
            let fighters = characters.filter { $0.alive && $0.stance == .melee }
            adds.removeAll { m in fighters.contains { $0.pos.dist(m.pos) <= meleeRange(m, $0) + 1.2 } }
            // The main healer leaves it to anyone else who can.
            if a.character?.cls == .cleric, characters.contains(where: { $0 !== a && $0.alive && $0.abilities.contains("root") && tactics($0) == .full && $0.stance == .ranged }) { adds = [] }
            func rank(_ m: Actor) -> Double {
                let reached = characters.contains { $0.alive && $0.pos.dist(m.pos) <= meleeRange(m, $0) + 0.5 }
                return (reached ? 1 : 0) + m.pos.dist(a.pos) / 100
            }
            pick = adds.min { rank($0) < rank($1) }
        }
        guard let m = pick else { return false }
        switch tryCast(a, line, m) {
        case .ok: return true
        default: return false     // out of range or sight: not worth walking toward an add for
        }
    }

    /// Living party members other than `a` who can mesmerize (enchanter, bard lullaby, necromancer).
    func mezzers(besides a: Actor) -> [Character] {
        characters.filter { $0 !== a && $0.alive && !incapacitated($0) && tactics($0) == .full
            && ($0.abilities.contains("mez") || $0.abilities.contains("lullaby")) }.compactMap { $0.character }
    }

    /// A parked (rooted) monster that is not the kill target and has this character in reach.
    func parkedInReach(_ a: Actor) -> Actor? {
        engaged.first { m in m !== assist && m.has(.root) && !m.has(.mez) && m.pos.dist(a.pos) <= meleeRange(m, a) + 0.6 }
    }

    /// A debuff is not cast again while it still has time to run: only so late that the new one
    /// lands as the old one lapses. That goes for damage over time with a hit up front too. A spell
    /// that is mostly direct damage with a brief rider (a stun) is cast freely.
    func debuffHolding(_ a: Actor, _ t: Actor, _ line: Ability) -> Bool {
        let ab = spell(a, line)
        var longest = 0.0, direct = false
        for e in ab.effects {
            switch e {
            case .status(_, let d, _, _): longest = max(longest, d)
            case .dmg, .dmgVs, .weapon, .lifetap, .taunt: direct = true
            default: break
            }
        }
        guard longest > 0, !(direct && longest < 10) else { return false }
        // Nothing to gain from a spell the monster shrugs off entirely: treat it as already done.
        if !direct, let im = t.tmpl?.immune, !ab.statusKinds.isEmpty, ab.statusKinds.allSatisfy({ im.contains($0) }) { return true }
        return covered(a, t, ab, minLeft: ab.cast + 0.5)
    }

    /// The target has this effect with time to spare, or someone else is already casting it there.
    func covered(_ a: Actor, _ t: Actor, _ ab: Ability, minLeft: Double) -> Bool {
        if hasEffect(t, ab, minLeft: minLeft, by: a) { return true }
        return actors.contains { o in
            guard o !== a, o.alive, let c = o.cast, c.ability.id == ab.id else { return false }
            return c.target == t.id || (c.ability.target == .group && o.pos.dist(t.pos) <= 18)
        }
    }

    func hasEffect(_ t: Actor, _ ab: Ability, minLeft: Double = 0, by: Actor? = nil) -> Bool {
        if ab.effects.contains(where: { if case .charm = $0 { return true }; return false }) { return t.charmedBy != nil }
        if t.effects.contains(where: { $0.ability == ab.id && $0.until - time > minLeft }) { return true }
        // A buff from the same stacking group counts when it is at least as strong in every way:
        // casting ours over it would add nothing.
        guard let g = ab.stack, let a = by else { return false }
        let sp = spell(a, ab)
        let L = Double(min(max(castLevel(a, sp), sp.from), sp.to))
        return sp.effects.allSatisfy { fx in
            guard case .status(let k, _, let m, let pl) = fx else { return true }
            return t.effects.contains { $0.kind == k && $0.until - time > minLeft && Abilities.all[$0.ability]?.stack == g && $0.mag >= m + pl * L }
        }
    }

    // MARK: Leaving the mesmerized alone

    /// Does this ability hurt what it lands on? Any damage at all wakes a mesmerized monster.
    func damaging(_ ab: Ability) -> Bool {
        ab.effects.contains {
            switch $0 {
            case .dmg, .dmgVs, .shot, .weapon, .lifetap: return true
            case .status(let k, _, _, _): return k == .dot
            default: return false
            }
        }
    }

    /// The member who wakes a mesmerized monster when its turn comes: a scripted warrior, if the
    /// party has one on its feet. nil means there is none, and anyone may.
    func waker() -> Actor? {
        characters.first { $0.alive && $0.id != controlled && $0.character?.cls == .warrior && $0.stance == .melee
            && tactics($0) == .full && !incapacitated($0) && !$0.has(.fear) && !$0.feigned }
    }

    /// May this character, acting by itself, damage this mesmerized monster? Only the monster the
    /// party has turned to kill, and then only the waker.
    func mayWake(_ a: Actor, _ m: Actor) -> Bool {
        guard m === assist else { return false }
        guard let w = waker() else { return true }
        return w === a
    }

    /// Would this ability, used on this target, damage a mesmerized monster that is not this
    /// character's to wake? Counts everything an area spell would reach.
    func wouldWake(_ a: Actor, _ line: Ability, _ tgt: Actor) -> Bool {
        let ab = spell(a, line)
        guard ab.target.hostile, damaging(ab) else { return false }
        let hit: [Actor]
        switch ab.target {
        case .pbae: hit = actors.filter { $0.pos.dist(a.pos) <= ab.radius }
        case .targetAE: hit = actors.filter { $0.pos.dist(tgt.pos) <= ab.radius }
        default: hit = [tgt]
        }
        return hit.contains { $0.alive && $0.has(.mez) && hostile(a, $0) && !mayWake(a, $0) }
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
            let hurt = (ab.petOnly ? pets(of: a) : allies).filter { $0.hpPct < v }
            guard let p = hurt.min(by: { $0.hpPct < $1.hpPct }) else { return nil }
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
            let left = renewAt(a, ab)
            if ab.target == .me { guard !covered(a, a, ab, minLeft: left) else { return nil } }
            else if let paired = pairedBuff(a, ab) {
                // The single spell and the group one of a kind, both asked for: one job, settled by mana.
                guard let p = paired else { return nil }
                allyPick = p
            } else {
                // A group buff only reaches those nearby: someone off pulling is not a reason to cast it.
                // A short one (a song) goes by the caster's own copy, so a late arrival does not cut it short.
                var pool = ab.target == .group ? allies.filter { $0.isCharacter && $0.pos.dist(a.pos) <= 18 } : allies
                if ab.target == .group && !spell(a, ab).isLongBuff { pool = [a] }
                if ab.petOnly { pool = pets(of: a) }
                guard let p = pool.first(where: { !covered(a, $0, ab, minLeft: left) }) else { return nil }
                allyPick = p
            }
        case .targetLacksEffect:
            guard let m = assist, !covered(a, m, ab, minLeft: 0) else { return nil }
        case .targetHPBelow:
            // "Wait until it is hurt" would wait for ever on something that closes its own wounds: there, one blow landed is enough.
            guard let m = assist, m.hpPct < v || ((m.tmpl?.mend ?? 0) > 0 && m.hurt > 0) else { return nil }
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
