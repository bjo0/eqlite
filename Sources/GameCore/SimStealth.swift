import Foundation

/// Facing, backstab position, and the rogue's hide, sneak and evade.
extension Simulation {
    /// Half the width of the arc behind a monster that counts as "behind", as a cosine:
    /// 0 means the whole rear half.
    static let behindCos = 0.0
    /// Evade leaves a monster with this share of its hate for you (picked evenly in the range).
    static let evadeKeep = (0.4, 0.7)
    /// Cosine of half the cone in front of a monster where it notices someone sneaking (56 degrees each side).
    static let sightCos = 0.559

    /// Monsters look at what they are fighting; everyone else looks where they are going.
    /// Something stunned, mesmerized or playing dead does not turn.
    func face(_ a: Actor, movedFrom old: Vec2) {
        if incapacitated(a) || a.feigned { return }
        var d = Vec2.zero
        if let t = actor(a.target), t.alive, t !== a, hostile(a, t), a.autoAttack || a.cast != nil { d = t.pos - a.pos }
        if d.length < 0.05 { d = a.pos - old }
        if d.length > 1e-4 { a.facing = d.norm }
    }

    /// Is `a` standing behind `t`?
    public func behind(_ a: Actor, _ t: Actor) -> Bool {
        let d = a.pos - t.pos
        if d.length < 0.05 { return true }
        let n = d.norm
        return t.facing.x * n.x + t.facing.y * n.y < -Simulation.behindCos
    }

    /// Monsters that fight with weapons or claws and wits riposte from this level up; animals and summoned things never do.
    static let riposteLevel = 12
    /// Off only for the harness, to compare with and without mid-fight meditation.
    public static var midFightMeditate = true

    /// The chance `t` turns a melee swing from `a` back on them. Only monsters do it, only against
    /// swings from the front, and not while stunned, mesmerized or running in fear.
    public func riposteChance(_ t: Actor, against a: Actor) -> Double {
        guard isEnemyMob(t), let m = t.tmpl, m.level >= Simulation.riposteLevel,
              m.kind != .animal, m.kind != .summoned,
              !incapacitated(t), !t.has(.fear), !behind(a, t) else { return 0 }
        return min(0.12, 0.04 + Double(m.level) * 0.002)
    }

    /// Where `a` should stand to be at a monster's back, or nil if it is already there or is the one
    /// the monster is fighting. Attackers fan out so they do not all make for one spot.
    func rearSpot(_ a: Actor, _ t: Actor) -> Vec2? {
        guard isEnemyMob(t), t.target != a.id, !behind(a, t) else { return nil }
        let ang = [0, 0.5, -0.5, 0.9, -0.9][abs(a.id) % 5]
        let b = Vec2(-t.facing.x, -t.facing.y)
        let dir = Vec2(b.x * steadyCos(ang) - b.y * steadySin(ang), b.x * steadySin(ang) + b.y * steadyCos(ang))
        let spot = t.pos + dir * (meleeRange(a, t) - 0.4)
        return map.walk(spot) ? spot : nil
    }

    /// Would a backstab count right now?
    public func canBackstab(_ a: Actor, _ t: Actor) -> Bool { (a.pierce || !a.isCharacter) && behind(a, t) }

    /// Rob a humanoid that is not watching: from behind it, or unseen while it is idle. One go per
    /// monster. 75% at even level, 5% either way per level of difference; caught, it turns on you.
    func pickPocket(_ a: Actor, _ t: Actor) {
        guard isEnemyMob(t), t.kind == .humanoid else { say("\(t.name) has no pockets."); return }
        guard !t.picked else { say("\(t.name) has nothing left worth taking."); return }
        guard behind(a, t) || (t.ai == .idle && a.hidden) else { say("\(t.name) is watching \(a.name)'s hands."); return }
        let p = max(0.1, min(0.95, 0.75 + 0.05 * Double(a.level - t.level)))
        if rng.chance(p) {
            t.picked = true
            let it = Loot.roll(t.tmpl?.key ?? "", level: t.level, rng: &rng)?.first ?? Item.generate(level: t.level, rarity: 0, rng: &rng)
            loot.append(it)
            say("\(a.name) lifts \(it.name) from \(t.name).")
            fx.append(.text(a.id, "lifted")); fx.append(.sound("loot"))
        } else {
            reveal(a); a.sneaking = false
            say("\(t.name) catches \(a.name)'s hand in its pocket.")
            fx.append(.text(a.id, "caught"))
            addHate(t, a, 20 + Double(t.level) * 5)
        }
    }

    func reveal(_ a: Actor) {
        guard a.hidden else { return }
        a.hidden = false
        fx.append(.text(a.id, "revealed"))
    }

    /// Only rogues can move while hidden, and only while sneaking.
    func movedWhileHidden(_ a: Actor) {
        if a.hidden && !(a.sneaking && a.character?.cls == .rogue) { reveal(a) }
    }

    /// Sneaking is slow at low level and improves with level and skill: under half speed at level 1,
    /// about three quarters at the level cap.
    func sneakSpeed(_ a: Actor) -> Double { clamp(0.45 + 0.3 * Double(a.level) / 35 + skillMod(a, "sneak", 0.3), 0.35, 0.85) }

    /// Does this monster notice this character by itself (before anyone has attacked it)?
    func notices(_ m: Actor, _ a: Actor) -> Bool {
        // Named monsters see through hiding. Nothing else does, undead included.
        if a.hidden && !m.named { return false }
        if a.sneaking {
            // A sneaker is only noticed inside the cone the monster is looking down (about 112 degrees wide).
            let n = (a.pos - m.pos).norm
            return m.facing.x * n.x + m.facing.y * n.y > Simulation.sightCos
        }
        return true
    }

    func stealthChance(_ a: Actor, _ skill: String) -> Double { clamp(0.8 + skillMod(a, skill, 0.6), 0.3, 0.98) }

    func hide(_ a: Actor) {
        a.cooldowns["evade"] = a.cooldowns["hide"]
        if a.hidden { a.hidden = false; fx.append(.text(a.id, "steps out")); return }
        // Something is already after you: hiding now is an evade.
        if actors.contains(where: { $0.alive && isEnemyMob($0) && $0.hate[a.id] != nil }) { evade(a); return }
        a.autoAttack = false; a.chase = false
        if rng.chance(stealthChance(a, "hide")) {
            a.hidden = true
            fx.append(.text(a.id, "hides"))
        } else { fx.append(.text(a.id, "hide failed")) }
    }

    func sneak(_ a: Actor) {
        if a.sneaking {
            a.sneaking = false
            fx.append(.text(a.id, "stops sneaking"))
            movedWhileHidden(a)
            return
        }
        if rng.chance(stealthChance(a, "sneak")) { a.sneaking = true; fx.append(.text(a.id, "sneaks")) }
        else { fx.append(.text(a.id, "sneak failed")) }
    }

    /// Duck out of the fight for a moment. Each monster after you keeps only part of its hate for you.
    func evade(_ a: Actor) {
        a.cooldowns["hide"] = max(a.cooldowns["hide"] ?? 0, a.cooldowns["evade"] ?? 0)
        guard rng.chance(stealthChance(a, a.character?.known.contains("hide") == true ? "hide" : "evade")) else {
            fx.append(.text(a.id, "evade failed")); return
        }
        for m in actors where isEnemyMob(m) {
            if let h = m.hate[a.id] { m.hate[a.id] = max(1, h * rng.range(Simulation.evadeKeep.0, Simulation.evadeKeep.1)) }
        }
        fx.append(.text(a.id, "evades"))
    }
}
