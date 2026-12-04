import Foundation

// A single buff and the group spell of the same kind (Barkskin and Circle of Bark), both asked for
// by one caster. Each used to be followed on its own, so mana could go on both for the same
// people. Here the two are weighed as one job (to-do 86). The pairs are found from the stacking
// groups and the `.group` target, never from a list of names.

public struct BuffPair {
    public let single: Ability      // the lines, not the ranks
    public let group: Ability
    /// True when the group spell, as this caster casts it now, is at least as strong as the single
    /// one in everything the single one does: then either does the job and the mana decides. False
    /// when the single spell is the stronger: cheaper is no longer better, so the single one goes
    /// on the people it was asked for and the group spell is only for the rest.
    public let byCost: Bool
    public let singleCost: Double, groupCost: Double
    /// How many people must be wanting it before the group spell is the cheaper way.
    public var groupFrom: Int { max(1, Int((groupCost / max(1, singleCost)).rounded(.up))) }
}

extension Character {
    /// How strong each lasting effect of this spell is, as this character casts it now.
    func buffStrength(_ ab: Ability) -> [StatusKind: Double] {
        let lv = castLevel(ab.id)
        let sp = ab.ranks.isEmpty ? ab : ab.resolved(level: lv, cls: cls)
        let L = Double(min(max(lv, sp.from), sp.to))
        var out: [StatusKind: Double] = [:]
        for fx in sp.effects { if case .status(let k, _, let m, let pl) = fx { out[k] = m + pl * L } }
        return out
    }

    func buffCost(_ ab: Ability) -> Double {
        let lv = castLevel(ab.id)
        return (ab.ranks.isEmpty ? ab : ab.resolved(level: lv, cls: cls)).cost(level: lv)
    }

    /// Asked to keep this buff up, by a plan or by an "ally is missing this" rule.
    public func asksForBuff(_ id: String) -> Bool {
        buffPlan?[id] != nil || rules.contains { $0.cond == .allyMissingBuff && $0.action == id }
    }

    /// The pair this buff belongs to, when the other half is known and asked for as well.
    public func buffPair(_ id: String) -> BuffPair? {
        guard let ab = Abilities.all[id], let g = ab.stack, ab.isBuff, ab.target == .ally || ab.target == .group,
              level >= learnedAt(id), asksForBuff(id) else { return nil }
        let want: TargetKind = ab.target == .ally ? .group : .ally
        guard let other = cls.info.abilities.map({ $0.0 }).compactMap({ Abilities.all[$0] }).first(where: {
            $0.id != id && $0.stack == g && $0.isBuff && $0.target == want && level >= learnedAt($0.id) && asksForBuff($0.id)
        }) else { return nil }
        let single = ab.target == .ally ? ab : other, group = ab.target == .ally ? other : ab
        let s = buffStrength(single), gr = buffStrength(group)
        let groupCovers = s.allSatisfy { (gr[$0.key] ?? 0) >= $0.value }
        let singleCovers = gr.allSatisfy { (s[$0.key] ?? 0) >= $0.value }
        // Each better at something: they are not one job, and each is left to its own instruction.
        guard groupCovers || singleCovers else { return nil }
        return BuffPair(single: single, group: group, byCost: groupCovers, singleCost: buffCost(single), groupCost: buffCost(group))
    }

    /// What the buff planner says under a buff that shares its people with another.
    public func buffPairNote(_ id: String) -> String? {
        guard let p = buffPair(id) else { return nil }
        let mine = id == p.single.id
        if p.byCost {
            let n = p.groupFrom
            return mine ? "shares the job with \(p.group.name): cast only while fewer than \(n) need it"
                        : "shares the job with \(p.single.name): cast when \(n) or more need it (\(Int(p.groupCost)) mana against \(Int(p.singleCost)) each)"
        }
        return mine ? "stronger than \(p.group.name) at this level: goes on its own people first"
                    : "weaker than \(p.single.name) at this level: only for those \(p.single.name) is not kept on"
    }
}

extension Simulation {
    /// Off only in the test harness, to measure what following each instruction on its own used to cost.
    public static var weighBuffPairs = true

    /// Who an instruction to keep a buff up is for: the plan's people, or everyone for a blanket rule.
    private func wantedFor(_ a: Actor, _ ab: Ability) -> [Actor] {
        if a.character?.buffPlan?[ab.id] != nil { return buffTargets(a, ab) }
        return characters.filter { $0.alive && $0.pos.dist(a.pos) < 30 }
    }

    /// For a buff that is half of a pair both asked for: whether to cast it now, and on whom. `nil`
    /// means there is no pair and the instruction is followed as it always was; `.some(nil)` means
    /// hold it, the other half is doing the job or nobody needs it.
    func pairedBuff(_ a: Actor, _ ab: Ability) -> Actor?? {
        guard Simulation.weighBuffPairs, let c = a.character, let p = c.buffPair(ab.id) else { return nil }
        // A rule the script may not follow just now (tactics, switched off) is not an instruction.
        for half in [p.single, p.group] where c.buffPlan?[half.id] == nil && !scriptMay(a, half) { return nil }
        let left = renewAt(a, p.single)
        let wantS = wantedFor(a, p.single), wantG = wantedFor(a, p.group)
        func near(_ t: Actor) -> Bool { t.pos.dist(a.pos) <= 18 }
        if !p.byCost {
            // The single spell is the stronger. It goes on its own people as ever; the group spell
            // is for those it was not asked for, and is not spent on people who will get the single one.
            if ab.id == p.single.id { return nil }
            let rest = wantG.filter { t in near(t) && !wantS.contains { $0 === t } && !covered(a, t, p.group, minLeft: left) }
            return .some(rest.first)
        }
        // One job. Anyone holding either spell (or anything of the kind at least as strong as the
        // single one) is done. The group spell once, or the single one for each who needs it and is
        // in the group spell's reach: whichever is less mana. Someone out of reach does not hold the
        // group spell back for the rest, and gets the single one after it, if it was asked for them.
        var seen = Set<ActorID>()
        let all = (wantS + wantG).filter { seen.insert($0.id).inserted }
        let needy = all.filter { !covered(a, $0, p.single, minLeft: left) && !covered(a, $0, p.group, minLeft: left) }
        let inReach = needy.filter(near)
        let group = !inReach.isEmpty && p.groupCost <= p.singleCost * Double(inReach.count)
        if ab.id == p.group.id { return .some(group ? inReach.first : nil) }
        if group { return .some(nil) }      // the group spell first; whoever it misses is seen to afterwards
        return .some(inReach.first ?? needy.first { t in wantS.contains { $0 === t } })
    }
}
