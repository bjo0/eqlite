import Foundation

public typealias ActorID = Int
public enum Team { case party, enemy }
public enum GroupMode { case follow, hold }
public enum Outcome { case victory, defeat }
public enum DmgKind { case melee, spell, dot }
public enum FX {
    case number(ActorID, Double, DmgKind)
    case heal(ActorID, Double)
    case text(ActorID, String)
    case beam(ActorID, ActorID, Bool)
    case sound(String)      // named cue for the front end; the core never plays audio itself
}
public enum MobAI { case idle, combat, returning, fleeing }
public enum MoveGoal { case point(Vec2), actor(ActorID, Double) }
public enum PullState { case none, going(ActorID), returning }
public enum CastResult { case ok, outOfRange, noLOS, invalid, notReady }

public struct Cast {
    public let ability: Ability
    public let target: ActorID
    public let start: Double
    public let done: Double
}

public struct Status {
    public var kind: StatusKind
    public var mag: Double
    public var until: Double
    public var src: ActorID
    public var ability: String
}

/// Everything the player (or, later, a remote player) can ask for. The simulation is only
/// ever changed by these plus the passage of time.
public enum Command {
    case move(ActorID, Vec2)
    case attack(ActorID, ActorID)
    case target(ActorID, ActorID?)
    case cast(ActorID, String, ActorID?)
    case stop(ActorID)
    case stand(ActorID)
    case sit(ActorID)       // toggle
    case control(ActorID?)
    case mode(GroupMode)
    case assist(ActorID)
}

public final class Actor {
    public let id: ActorID
    public var name: String
    public var baseTeam: Team = .enemy
    public var character: Character?
    public var tmpl: MobTemplate?
    public var owner: ActorID?
    public var charmedBy: ActorID?
    public var level = 1
    public var maxHP = 10.0, hp = 10.0, maxMana = 0.0, mana = 0.0
    public var ac = 0.0, wdmg = 1.0, wdelay = 2.0, speed = 4.0, radius = 0.36
    public var dex = 75.0, agi = 75.0, meleeFactor = 0.0, dbl = 0.0, hateMult = 1.0
    public var color: UInt32 = 0xFFFFFF
    public var pos = Vec2.zero, home = Vec2.zero
    public var alive = true, feigned = false
    /// Sitting restores mana and health far faster, and makes you the first thing a monster goes for.
    public var sitting = false
    public var target: ActorID?
    public var autoAttack = false, chase = false
    public var hate: [ActorID: Double] = [:]
    public var effects: [Status] = []
    public var cooldowns: [String: Double] = [:]
    public var cast: Cast?
    public var moveGoal: MoveGoal?
    public var ai: MobAI = .idle
    public var abilities: [String] = []
    public var rules: [Rule] = []
    public var stance: Stance = .melee
    public var idle = 0.0
    public var pull: PullState = .none
    /// An ability the player ordered that is waiting for the character to get into range.
    public var queued: (ability: String, target: ActorID)?
    /// Highest level among the characters who have damaged this monster. Experience is judged against it.
    public var topHitter = 0
    public var roam = 0.0
    public var diedAt = 0.0
    var swingAt = 0.0, thinkAt = 0.0, gcdAt = 0.0, repathAt = 0.0, roamAt = 0.0, summonAt = 0.0, fleeUntil = 0.0, fearAt = 0.0
    var path: [Vec2] = []
    var pathGoal: Vec2?
    var fled = false
    var feignedAt = 0.0
    var pullFrom = Vec2.zero
    var fleeTo: ActorID?
    var spawn = -1

    init(id: ActorID, name: String) { self.id = id; self.name = name }

    public func has(_ k: StatusKind) -> Bool { effects.contains { $0.kind == k } }
    public func mag(_ k: StatusKind) -> Double { effects.reduce(0) { $1.kind == k ? max($0, $1.mag) : $0 } }
    public func sum(_ k: StatusKind) -> Double { effects.reduce(0) { $1.kind == k ? $0 + $1.mag : $0 } }
    public var effMaxHP: Double { maxHP + mag(.hpBuff) }
    public var hpPct: Double { 100 * hp / max(1, effMaxHP) }
    public var manaPct: Double { maxMana > 0 ? 100 * mana / maxMana : 100 }
    public var isCharacter: Bool { character != nil }
    public var kind: MobKind? { tmpl?.kind }
    public var named: Bool { tmpl?.named ?? false }

    func refresh(from c: Character) {
        var c = c
        c.ensureSkills()
        let i = c.cls.info, r = c.race.info
        character = c
        name = c.name; level = c.level
        maxHP = c.maxHP; maxMana = c.maxMana; ac = c.ac
        let w = c.weapon
        wdmg = w.dmg; wdelay = w.delay
        speed = 4.0 * r.speed
        dex = Double(c.stats[.dex]); agi = Double(c.stats[.agi])
        meleeFactor = i.melee
        dbl = min(0.6, i.dbl * Double(c.level))
        hateMult = r.hate
        color = i.color
        abilities = c.known
        rules = c.rules
        stance = c.stance
    }
}

struct SpawnState {
    let point: SpawnPoint
    var respawnAt: Double?
}

public final class Simulation {
    public let scenario: Scenario
    public let map: GameMap
    public let start: Vec2
    public private(set) var actors: [Actor] = []
    var index: [ActorID: Actor] = [:]
    var nextID = 1
    public var rng: RNG
    public var time = 0.0
    var secAccum = 0.0
    public var log: [String] = []
    public var fx: [FX] = []
    public var loot: [Item] = []
    public var outcome: Outcome?
    public var kills = 0
    public var deaths = 0

    public var mode: GroupMode = .follow
    public var camp: Vec2
    public var controlled: ActorID?
    public var assistOverride: ActorID?
    public internal(set) var assist: Actor?          // what the party is killing right now
    public internal(set) var mainAssist: Actor?      // who picks it (the tank)
    public internal(set) var engaged: [Actor] = []   // monsters currently fighting the party
    public var partyInCombat: Bool { !engaged.isEmpty }

    var pending: [Command] = []
    var spawns: [SpawnState] = []

    public init(scenario: Scenario, party: [Character], seed: UInt64) {
        self.scenario = scenario
        let layout = scenario.build()
        map = layout.map
        start = layout.start
        camp = layout.start
        rng = RNG(seed: seed)
        for (i, c) in party.enumerated() {
            let a = Actor(id: nextID, name: c.name); nextID += 1
            a.baseTeam = .party
            a.refresh(from: c)
            a.hp = a.maxHP; a.mana = a.maxMana
            a.pos = slot(i, party.count, around: start)
            add(a)
        }
        for (i, sp) in layout.spawns.enumerated() {
            spawns.append(SpawnState(point: sp, respawnAt: nil))
            spawnMob(i)
        }
        say("You have entered \(scenario.name). Objective: slay \(scenario.objectiveName).")
    }

    func add(_ a: Actor) { actors.append(a); index[a.id] = a }
    public func actor(_ id: ActorID?) -> Actor? { id.flatMap { index[$0] } }
    public var characters: [Actor] { actors.filter { $0.isCharacter } }

    func spawnMob(_ i: Int) {
        let sp = spawns[i].point
        guard let t = scenario.templates[sp.key] else { return }
        let a = Actor(id: nextID, name: t.name); nextID += 1
        a.tmpl = t; a.level = t.level
        a.maxHP = (mobHP(t.level) * t.hp).rounded(); a.hp = a.maxHP
        a.wdmg = mobDmg(t.level) * t.dmg; a.wdelay = 2.0
        a.ac = Double(t.level) * 3
        a.speed = t.speed; a.radius = t.size; a.color = t.color
        a.dbl = t.named ? 0.2 : 0.05
        a.pos = sp.pos; a.home = sp.pos; a.roam = sp.roam
        a.abilities = t.abilities
        a.spawn = i
        a.roamAt = rng.range(0, 6)
        add(a)
    }

    func slot(_ i: Int, _ n: Int, around c: Vec2) -> Vec2 {
        if n <= 1 { return c }
        let ring = i < 6 ? 0 : 1
        let per = ring == 0 ? min(n, 6) : n - 6
        let a = Double(ring == 0 ? i : i - 6) / Double(max(1, per)) * 2 * Double.pi + Double(ring) * 0.5
        let p = c + Vec2(cos(a), sin(a)) * (1.2 + Double(ring) * 1.1)
        return map.walk(p) ? p : c
    }

    func say(_ s: String) {
        log.append(s)
        if log.count > 300 { log.removeFirst(100) }
    }

    // MARK: Queries

    public func team(_ a: Actor) -> Team { (a.baseTeam == .party || a.charmedBy != nil) ? .party : .enemy }
    public func hostile(_ a: Actor, _ b: Actor) -> Bool { team(a) != team(b) }
    public func isEnemyMob(_ a: Actor) -> Bool { a.baseTeam == .enemy && a.charmedBy == nil }
    func incapacitated(_ a: Actor) -> Bool { a.has(.mez) || a.has(.stun) }
    func meleeRange(_ a: Actor, _ t: Actor) -> Double { 1.0 + a.radius + t.radius }
    public func cost(_ a: Actor, _ ab: Ability) -> Double { a.baseTeam == .enemy ? 0 : ab.cost(level: a.level) }
    public func cooldownLeft(_ a: Actor, _ ab: Ability) -> Double { max(0, (a.cooldowns[ab.id] ?? 0) - time) }
    public func ready(_ a: Actor, _ ab: Ability) -> Bool {
        cooldownLeft(a, ab) <= 0 && a.mana >= cost(a, ab) && time >= a.gcdAt
    }

    func moveSpeed(_ a: Actor) -> Double {
        var s = a.speed * (1 - a.mag(.snare)) * (1 + a.mag(.speed))
        if isEnemyMob(a) {
            if a.ai == .idle || a.ai == .returning { s *= 0.5 }
            if a.ai == .fleeing { s *= 0.8 }
        }
        return s
    }

    // MARK: Step

    public func enqueue(_ c: Command) { pending.append(c) }

    public func step(_ dt: Double) {
        for c in pending { apply(c) }
        pending.removeAll()
        guard outcome == nil else { return }
        time += dt
        secAccum += dt
        let second = secAccum >= 1
        if second { secAccum -= 1 }
        updateAssist()
        for a in actors where a.alive {
            expire(a)
            if second { tickSecond(a) }
            guard a.alive else { continue }
            think(a)
            guard a.alive else { continue }
            advanceCast(a)
            move(a, dt)
            melee(a)
            a.idle += dt
        }
        if second { respawnCheck() }
        separate()
        checkOutcome()
    }

    func expire(_ a: Actor) {
        guard !a.effects.isEmpty else { return }
        a.effects.removeAll { $0.until <= time }
        if a.charmedBy != nil && !a.has(.charm) { breakCharm(a) }
        if a.hp > a.effMaxHP { a.hp = a.effMaxHP }
    }

    func tickSecond(_ a: Actor) {
        for e in a.effects where e.kind == .dot {
            damage(index[e.src], a, e.mag, .dot)
            if !a.alive { return }
        }
        // Regeneration
        var regen = a.mag(.regen)
        if a.baseTeam == .party {
            let r = a.character?.race.info.regen ?? 1
            let resting = a.sitting || !a.isCharacter      // pets do not need to sit
            regen += a.effMaxHP * (partyInCombat ? (resting ? 0.004 : 0.002) : (resting ? 0.02 : 0.006)) * r
            if a.maxMana > 0 {
                let base = 1 + Double(a.level) * 0.25
                // Meditating means sitting down. On your feet you get a fifth of it.
                if a.sitting && a.mana < a.maxMana { train(a, "meditate") }
                a.mana = min(a.maxMana, a.mana + base * (a.sitting ? 1 + skillMod(a, "meditate", 0.8) : 0.2) + a.mag(.manaRegen))
            }
        } else if isEnemyMob(a) && a.ai == .idle {
            regen += a.effMaxHP * 0.05
        }
        if regen > 0 && a.hp < a.effMaxHP { a.hp = min(a.effMaxHP, a.hp + regen) }
        // Charm is never safe.
        if let cid = a.charmedBy, let c = index[cid] {
            let cha = Double(c.character?.stats[.cha] ?? 75)
            let p = 0.02 + Double(max(0, a.level - c.level + 3)) * 0.008 - (cha - 75) / 4000
            if rng.chance(max(0.004, p)) { breakCharm(a) }
        }
        // Monsters in a fight keep shouting for help: drag one past its friends and they come too.
        if isEnemyMob(a) && (a.ai == .combat || a.ai == .fleeing), let t = topHate(a) { callForHelp(a, t) }
    }

    func think(_ a: Actor) {
        if incapacitated(a) { a.moveGoal = nil; return }
        if a.has(.fear) {
            a.autoAttack = false
            if time >= a.fearAt {
                a.fearAt = time + 1.5
                let p = a.pos + Vec2(rng.range(-7, 7), rng.range(-7, 7))
                if map.walk(p) { a.moveGoal = .point(p) }
            }
            return
        }
        if a.baseTeam == .enemy && a.charmedBy == nil { mobThink(a) }
        else if a.owner != nil || a.charmedBy != nil { petThink(a) }
        else { partyThink(a) }
    }

    // MARK: Movement

    func move(_ a: Actor, _ dt: Double) {
        guard let goal = a.moveGoal, !a.feigned, a.cast == nil else { return }
        if a.has(.root) || incapacitated(a) { return }
        let dest: Vec2
        let stop: Double
        switch goal {
        case .point(let p): dest = p; stop = 0.15
        case .actor(let id, let r):
            guard let t = index[id], t.alive else { a.moveGoal = nil; return }
            dest = t.pos; stop = r
        }
        if a.pos.dist(dest) <= stop {
            if case .point = goal { a.moveGoal = nil }
            return
        }
        a.sitting = false
        var wp = dest
        if map.clear(a.pos, dest) {
            a.path = []
        } else {
            if a.path.isEmpty || a.pathGoal == nil || a.pathGoal!.dist(dest) > 1.0 || time >= a.repathAt {
                a.path = map.path(from: a.pos, to: dest)
                a.pathGoal = dest
                a.repathAt = time + 0.7
            }
            while a.path.count > 1 && map.clear(a.pos, a.path[1]) { a.path.removeFirst() }
            while let f = a.path.first, a.pos.dist(f) < 0.25 { a.path.removeFirst() }
            if let f = a.path.first { wp = f } else if case .point = goal { a.moveGoal = nil; return }
        }
        let d = (wp - a.pos)
        let stepLen = min(moveSpeed(a) * dt, d.length)
        let v = d.norm * stepLen
        let full = a.pos + v
        if map.walk(full) { a.pos = full }
        else if map.walk(Vec2(a.pos.x + v.x, a.pos.y)) { a.pos.x += v.x }
        else if map.walk(Vec2(a.pos.x, a.pos.y + v.y)) { a.pos.y += v.y }
        a.idle = 0
    }

    func separate() {
        let live = actors.filter { $0.alive && !$0.feigned }
        for i in 0..<live.count {
            for j in (i + 1)..<max(i + 1, live.count) {
                let a = live[i], b = live[j]
                let d = a.pos.dist(b.pos)
                guard d < 0.55 else { continue }
                var dir = (a.pos - b.pos).norm
                if d < 1e-6 { dir = Vec2(Double(a.id % 3) - 1, Double(b.id % 3) - 1 + 0.5).norm }
                let pa = a.pos + dir * 0.03, pb = b.pos - dir * 0.03
                if map.walk(pa) { a.pos = pa }
                if map.walk(pb) { b.pos = pb }
            }
        }
    }

    // MARK: Melee

    func melee(_ a: Actor) {
        guard a.autoAttack, a.cast == nil, !a.feigned, !incapacitated(a), !a.has(.fear),
              let t = actor(a.target), t.alive, hostile(a, t) else { return }
        guard a.pos.dist(t.pos) <= meleeRange(a, t), time >= a.swingAt else { return }
        a.swingAt = time + a.wdelay / (1 + a.mag(.haste)) * (1 + a.mag(.slow))
        a.sitting = false
        a.idle = 0
        swing(a, t)
        if a.alive && t.alive && rng.chance(a.dbl) { swing(a, t) }
    }

    func weaponHit(_ a: Actor) -> Double {
        if let c = a.character {
            let s = Double(c.stats[.str])
            return (a.wdmg * (0.5 + s / 100) + Double(a.level) * a.meleeFactor) * rng.range(0.7, 1.3) * (1 + a.mag(.atk))
        }
        return a.wdmg * rng.range(0.6, 1.2) * (1 + a.mag(.atk))
    }

    func swing(_ a: Actor, _ t: Actor, mult: Double = 1) {
        train(a, "offense"); train(t, "defense")
        let hit = clamp(0.8 + Double(a.level - t.level) * 0.03 + (a.dex - t.agi) / 1000
                        + skillMod(a, "offense", 0.25) - skillMod(t, "defense", 0.25), 0.25, 0.97)
        if !rng.chance(hit) {
            fx.append(.text(t.id, "miss"))
            if isEnemyMob(t) && team(a) == .party { addHate(t, a, 1) }
            return
        }
        let ac = t.ac + t.mag(.acBuff)
        let d = weaponHit(a) * mult * (1 - ac / (ac + 10 + 10 * Double(a.level)))
        damage(a, t, max(1, d), .melee)
        let ds = t.mag(.ds)
        if ds > 0 && a.alive { damage(t, a, ds, .dot) }
    }

    // MARK: Damage, healing, hate

    @discardableResult
    func damage(_ src: Actor?, _ t: Actor, _ raw: Double, _ kind: DmgKind) -> Double {
        guard t.alive else { return 0 }
        var amt = t.has(.invuln) ? 0 : raw * (1 - t.mag(.mitigate))
        if amt > 0, let i = t.effects.firstIndex(where: { $0.kind == .rune }) {
            let ab = min(amt, t.effects[i].mag)
            t.effects[i].mag -= ab; amt -= ab
            if t.effects[i].mag <= 0 { t.effects.remove(at: i) }
        }
        amt = amt.rounded()
        if let s = src, s !== t, isEnemyMob(t), team(s) == .party {
            // Pets and charmed monsters count as their master. Thorns count as whoever is wearing them,
            // not whoever cast them: that is what makes power-leveling work.
            if amt > 0 { t.topHitter = max(t.topHitter, (s.character ?? actor(s.owner ?? s.charmedBy)?.character)?.level ?? 0) }
            addHate(t, s, max(1, amt) * s.hateMult)
        }
        guard amt > 0 else { return 0 }
        t.hp -= amt
        fx.append(.number(t.id, amt, kind))
        if t.has(.mez) {
            t.effects.removeAll { $0.kind == .mez }
            fx.append(.text(t.id, "awakened"))
        }
        if kind == .spell && t.has(.root) && rng.chance(0.3) { t.effects.removeAll { $0.kind == .root } }
        if kind != .dot, let c = t.cast, c.ability.spell {
            train(t, "channeling")
            if rng.chance(0.3 - skillMod(t, "channeling", 0.4)) { interrupt(t) }
        }
        if t.hp <= 0 { kill(t, by: src) }
        return amt
    }

    func heal(_ src: Actor, _ t: Actor, _ amount: Double) {
        guard t.alive else { return }
        let healed = min(amount, t.effMaxHP - t.hp).rounded()
        guard healed > 0 else { return }
        t.hp += healed
        fx.append(.heal(t.id, healed))
        guard team(src) == .party else { return }
        // Healing someone makes everything fighting them hate the healer.
        for m in engaged where m.alive && (m.hate[t.id] != nil || m.hate[src.id] != nil) {
            m.hate[src.id, default: 0] += healed * 0.5 * src.hateMult
        }
    }

    func addHate(_ m: Actor, _ on: Actor, _ amt: Double) {
        m.hate[on.id, default: 0] += amt
        if m.ai != .combat && m.ai != .fleeing {
            m.ai = .combat
            m.path = []
            fx.append(.sound("aggro"))
            callForHelp(m, on)
        }
    }

    /// Would this monster bother attacking this character at all? Monsters far beneath you
    /// ("green") leave you alone, and animals leave druids and rangers alone.
    func considersPrey(_ m: Actor, _ a: Actor) -> Bool {
        if a.level - m.level > 8 { return false }
        if m.kind == .animal, let c = a.character?.cls, c == .druid || c == .ranger { return false }
        return true
    }

    /// A monster fighting or fleeing stirs up idle monsters it passes, depending on how they
    /// consider its target:
    /// - its own faction joins from anywhere inside their assist radius;
    /// - any other hostile monster joins if the target is also within 1.5x its own aggro radius
    ///   and in sight (the commotion makes it notice sooner than it otherwise would);
    /// - nothing joins against a target it would not normally attack.
    func callForHelp(_ m: Actor, _ on: Actor) {
        let f = m.tmpl?.faction ?? ""
        for o in actors where o.alive && o !== m && isEnemyMob(o) && o.ai == .idle && !o.has(.lull) && !o.has(.mez) {
            guard let ot = o.tmpl, o.pos.dist(m.pos) <= ot.assist, considersPrey(o, on) else { continue }
            let kin = !f.isEmpty && ot.faction == f
            if kin || (o.pos.dist(on.pos) <= ot.aggro * 1.5 && map.sees(o.pos, on.pos)) { addHate(o, on, 1) }
        }
    }

    func interrupt(_ a: Actor) {
        guard a.cast != nil else { return }
        a.cast = nil
        fx.append(.text(a.id, "interrupted"))
    }

    func breakCharm(_ a: Actor) {
        guard let cid = a.charmedBy else { return }
        a.charmedBy = nil
        a.effects.removeAll { $0.kind == .charm }
        a.hate = [:]; a.target = nil; a.autoAttack = false; a.moveGoal = nil
        say("\(a.name) shakes off the charm!")
        fx.append(.text(a.id, "CHARM BREAK"))
        if a.alive, let c = index[cid], c.alive { a.ai = .idle; addHate(a, c, 300 + Double(a.level) * 20) } else { a.ai = .returning }
    }

    func kill(_ t: Actor, by: Actor?) {
        guard t.alive else { return }
        let wasEnemy = isEnemyMob(t)
        t.alive = false; t.hp = 0; t.diedAt = time
        t.effects = []; t.cast = nil; t.moveGoal = nil; t.hate = [:]; t.feigned = false; t.autoAttack = false
        t.charmedBy = nil; t.pull = .none; t.queued = nil; t.sitting = false
        say("\(t.name) has been slain\(by.map { " by \($0.name)" } ?? "")!")
        fx.append(.sound(t.isCharacter ? "partyDeath" : "death"))
        for p in actors where p.alive && p.owner == t.id { kill(p, by: nil) }
        for c in actors where c.alive && c.charmedBy == t.id { breakCharm(c) }
        if t.isCharacter { deaths += 1 }
        guard t.baseTeam == .enemy else { return }
        if t.spawn >= 0, let r = spawns[t.spawn].point.respawn { spawns[t.spawn].respawnAt = time + r }
        if wasEnemy { reward(t) }
    }

    func conMult(_ diff: Int) -> Double {
        if diff >= 0 { return min(1.5, 1 + 0.1 * Double(diff)) }
        switch diff {
        case -1: return 0.85
        case -2: return 0.7
        case -3: return 0.5
        case -4: return 0.3
        case -5: return 0.15
        default: return 0.03
        }
    }

    func reward(_ m: Actor) {
        guard let t = m.tmpl else { return }
        kills += 1
        if t.key == scenario.objective { objectiveDead = true }
        let living = actors.filter { $0.alive && $0.isCharacter }
        let n = Double(max(1, living.count))
        // Each member's share shrinks with the square root of group size, not linearly: a soloer
        // levels faster per kill than a full group, but not six times faster.
        let pool = 15 * Double(t.level * t.level) * t.xp / n.squareRoot()
        for a in living {
            guard var c = a.character else { continue }
            // A veteran doing the killing makes the monster trivial for everyone. A veteran who only
            // buffs and heals does not.
            let gain = pool * conMult(t.level - max(c.level, m.topHitter)) * c.race.info.xp
            if c.addXP(gain) {
                let pct = a.hpPct
                a.refresh(from: c)
                a.hp = a.effMaxHP * pct / 100
                say("DING! \(c.name) is now level \(c.level).")
                fx.append(.text(a.id, "LEVEL \(c.level)!")); fx.append(.sound("ding"))
            } else { a.character = c }
        }
        if t.named {
            let short = t.name.split(separator: " ").last.map(String.init) ?? t.name
            let it = Item.generate(level: t.level + 2, rarity: 2, rng: &rng, owner: short)
            loot.append(it); say("Loot: \(it.name)"); fx.append(.sound("loot"))
            if rng.chance(0.6) { let b = Item.generate(level: t.level + 1, rarity: 1, rng: &rng); loot.append(b); say("Loot: \(b.name)") }
        } else if rng.chance(0.2) {
            let r = rng.unit()
            let it = Item.generate(level: t.level, rarity: r < 0.06 ? 2 : r < 0.35 ? 1 : 0, rng: &rng)
            loot.append(it); say("Loot: \(it.name)"); fx.append(.sound("loot"))
        }
    }

    var objectiveDead = false

    func respawnCheck() {
        for i in spawns.indices {
            if let at = spawns[i].respawnAt, time >= at {
                spawns[i].respawnAt = nil
                spawnMob(i)
            }
        }
        let before = actors.count
        actors.removeAll { !$0.alive && !$0.isCharacter && time - $0.diedAt > 12 }
        if actors.count != before { index = Dictionary(uniqueKeysWithValues: actors.map { ($0.id, $0) }) }
    }

    func checkOutcome() {
        if objectiveDead { outcome = .victory; fx.append(.sound("victory")); say("Victory! \(scenario.objectiveName) is dead."); return }
        if !actors.contains(where: { $0.isCharacter && $0.alive }) {
            outcome = .defeat
            fx.append(.sound("defeat"))
            say("Your party has been wiped out.")
        }
    }

    // MARK: Casting

    func validTarget(_ a: Actor, _ ab: Ability, _ t: Actor) -> Bool {
        switch ab.target {
        case .enemy, .targetAE: return t.alive && hostile(a, t)
        case .ally: return t.alive && !hostile(a, t)
        case .corpse: return !t.alive && t.isCharacter
        case .me, .group, .pbae: return true
        }
    }

    @discardableResult
    public func tryCast(_ a: Actor, _ ab: Ability, _ tgtIn: Actor?) -> CastResult {
        guard a.alive, a.cast == nil, !incapacitated(a), !a.has(.fear) else { return .notReady }
        guard ready(a, ab) else { return .notReady }
        let needsTarget = ab.target == .enemy || ab.target == .targetAE || ab.target == .ally || ab.target == .corpse
        let t = needsTarget ? tgtIn : a
        guard let tgt = t, validTarget(a, ab, tgt) else { return .invalid }
        if needsTarget && tgt !== a {
            let reach = ab.range + (ab.spell ? 0 : a.radius + tgt.radius - 0.7)
            if a.pos.dist(tgt.pos) > reach { return .outOfRange }
            if !map.sees(a.pos, tgt.pos) { return .noLOS }
        }
        if a.feigned { a.feigned = false }
        a.sitting = false
        a.moveGoal = nil
        a.idle = 0
        a.cast = Cast(ability: ab, target: tgt.id, start: time, done: time + ab.cast)
        if ab.cast <= 0 { advanceCast(a) }
        return .ok
    }

    func advanceCast(_ a: Actor) {
        guard let c = a.cast, time >= c.done else { return }
        a.cast = nil
        let ab = c.ability
        guard let t = index[c.target], validTarget(a, ab, t) else { return }
        if let ch = a.character {
            let id = ab.spell ? Skills.school(ab, cls: ch.cls) : ab.id
            if ab.spell || Skills.abilitySkills.contains(id) { train(a, id) }
            // A spell cast with poor skill can fizzle: half the mana gone, nothing happens.
            if ab.spell && rng.chance(clamp(0.30 - 0.36 * ratio(a, id), 0.01, 0.30)) {
                a.mana -= (cost(a, ab) / 2).rounded()
                a.gcdAt = time + 1.0
                fx.append(.text(a.id, "fizzle"))
                if a.id == controlled { say("\(a.name)'s \(ab.name) fizzles!") }
                return
            }
        }
        a.mana -= cost(a, ab)
        if ab.cd > 0 { a.cooldowns[ab.id] = time + ab.cd }
        a.gcdAt = time + (ab.spell ? 1.0 : 0.4)
        resolve(a, ab, t)
    }

    func resisted(_ a: Actor, _ t: Actor, _ ab: Ability) -> Bool {
        var p = a.baseTeam == .enemy ? 0.08 + Double(t.level - a.level) * 0.03 : 0.04 + Double(t.level - a.level) * 0.045
        p -= t.mag(.vuln)
        let kinds = ab.statusKinds
        let charmLike = kinds.contains(.mez) || kinds.contains(.lull) || ab.effects.contains { if case .charm = $0 { return true }; return false }
        if charmLike, let c = a.character { p -= Double(c.stats[.cha] - 75) / 800 }
        if t.named { p += 0.08 }
        return rng.chance(clamp(p, 0.01, 0.9))
    }

    func resolve(_ a: Actor, _ ab: Ability, _ tgt: Actor) {
        let targets: [Actor]
        switch ab.target {
        case .enemy, .ally, .corpse: targets = [tgt]
        case .me: targets = [a]
        case .group: targets = actors.filter { $0.alive && !hostile(a, $0) && $0.pos.dist(a.pos) <= 18 }
        case .pbae: targets = actors.filter { $0.alive && hostile(a, $0) && $0.pos.dist(a.pos) <= ab.radius }
        case .targetAE: targets = actors.filter { $0.alive && hostile(a, $0) && $0.pos.dist(tgt.pos) <= ab.radius }
        }
        if tgt !== a { fx.append(.beam(a.id, tgt.id, ab.target.hostile)) }
        let isLull = ab.statusKinds.contains(.lull)
        for t in targets {
            if ab.target.hostile && ab.spell && ab.id != "harmtouch" && resisted(a, t, ab) {
                fx.append(.text(t.id, "resist"))
                if isEnemyMob(t) && team(a) == .party {
                    if !isLull || rng.chance(0.35) { addHate(t, a, 10 + Double(a.level) * 2) }
                }
                continue
            }
            for e in ab.effects { applyEffect(e, a, t, ab) }
        }
    }

    func applyEffect(_ e: Effect, _ a: Actor, _ t: Actor, _ ab: Ability) {
        let L = Double(a.level)
        // Melee abilities with their own skill hit harder (or softer) with practice.
        let knack = Skills.abilitySkills.contains(ab.id) ? 1 + skillMod(a, ab.id, 0.5) : 1
        switch e {
        case .dmg(let b, let pl):
            damage(a, t, (b + pl * L) * rng.range(0.85, 1.15) * knack, ab.spell ? .spell : .melee)
        case .dmgVs(let k, let b, let pl):
            if t.kind == k { damage(a, t, (b + pl * L) * rng.range(0.85, 1.15), .spell) }
        case .weapon(let m, let backstab):
            let watched = t.target == a.id
            if backstab && watched { fx.append(.text(a.id, "it's watching you")) }
            swing(a, t, mult: backstab && watched ? 1 : m * knack)
        case .heal(let b, let pl):
            heal(a, t, (b + pl * L) * rng.range(0.95, 1.05))
        case .healPct(let p):
            heal(a, t, t.effMaxHP * p * knack)
        case .lifetap(let b, let pl):
            let d = damage(a, t, (b + pl * L) * rng.range(0.85, 1.15), .spell)
            if a.alive { heal(a, a, d) }
        case .status(let k, let dur, let m, let pl):
            guard t.alive else { return }
            if let im = t.tmpl?.immune, im.contains(k) { fx.append(.text(t.id, "immune")); hateFor(ab, a, t); return }
            if k == .stun, let r = t.character?.race.info.stunResist, rng.chance(r) { fx.append(.text(t.id, "shrugs it off")); return }
            let mag = m + pl * L
            let fresh = !t.effects.contains { $0.ability == ab.id && $0.kind == k }
            t.effects.removeAll { $0.ability == ab.id && $0.kind == k }
            t.effects.append(Status(kind: k, mag: mag, until: time + dur, src: a.id, ability: ab.id))
            switch k {
            case .stun, .mez: interrupt(t); t.moveGoal = nil; if k == .mez { fx.append(.sound("mez")) }
            case .hpBuff: if fresh { t.hp += mag }
            case .fear: t.fearAt = 0; interrupt(t)
            default: break
            }
            if k != .lull && k != .dot || ab.target.hostile && k == .dot { hateFor(ab, a, t) }
        case .taunt:
            guard isEnemyMob(t) else { return }
            if rng.chance(0.85 + skillMod(a, "taunt", 0.5)) {
                let mx = t.hate.values.max() ?? 0
                t.hate[a.id] = mx + 10 + L
                addHate(t, a, 0)
                fx.append(.text(t.id, "taunted"))
            } else { fx.append(.text(t.id, "taunt failed")) }
        case .feign:
            a.autoAttack = false; a.target = nil; a.moveGoal = nil; a.chase = false; a.sitting = false
            if rng.chance((a.character?.cls == .monk ? 0.92 : 0.82) + skillMod(a, "feign", 0.4)) {
                a.feigned = true; a.feignedAt = time
                for m in actors where m.alive && isEnemyMob(m) && m.hate[a.id] != nil {
                    let p = 0.55 - Double(m.level - a.level) * 0.04 - (m.named ? 0.2 : 0)
                    if rng.chance(p) { m.hate[a.id] = nil }
                }
                say("\(a.name) drops to the ground.")
                fx.append(.text(a.id, "feign death"))
            } else {
                say("\(a.name) falls over, fooling nobody.")
                fx.append(.text(a.id, "feign failed"))
            }
        case .blur:
            guard isEnemyMob(t) else { return }
            if !t.named && rng.chance(0.75) { t.hate = [:]; fx.append(.text(t.id, "forgets")) } else { hateFor(ab, a, t) }
        case .rez:
            guard !t.alive, t.isCharacter else { return }
            t.alive = true; t.hp = t.maxHP * 0.3; t.mana = 0; t.pos = a.pos
            say("\(t.name) has been resurrected by \(a.name).")
        case .evac:
            for p in actors where p.alive && team(p) == .party && p.pos.dist(a.pos) <= 20 {
                p.pos = start; p.moveGoal = nil; p.path = []; p.cast = nil; p.pull = .none
            }
            for m in actors where isEnemyMob(m) { m.hate = [:] }
            mode = .follow; camp = start; assistOverride = nil
            say("\(a.name) evacuates the party to the zone entrance!")
        case .charm(let dur, let only):
            guard isEnemyMob(t), t.owner == nil else { return }
            if let o = only, t.kind != o { fx.append(.text(t.id, "wrong kind")); return }
            if let im = t.tmpl?.immune, im.contains(.charm) { fx.append(.text(t.id, "immune")); hateFor(ab, a, t); return }
            for o in actors where o.alive && o.charmedBy == a.id { breakCharm(o) }
            t.effects.append(Status(kind: .charm, mag: 1, until: time + dur, src: a.id, ability: ab.id))
            t.charmedBy = a.id; t.hate = [:]; t.target = nil; t.cast = nil; t.ai = .combat
            say("\(t.name) is charmed by \(a.name).")
            fx.append(.text(t.id, "charmed"))
        case .pet(let k):
            for o in actors where o.alive && o.owner == a.id { o.alive = false; o.diedAt = time - 100 }
            makePet(a, k)
        case .manaGain(let b, let pl):
            a.mana = min(a.maxMana, a.mana + b + pl * L)
        case .selfDmg(let b, let pl):
            a.hp = max(1, a.hp - (b + pl * L))
        case .dropHate(let f):
            for m in actors where isEnemyMob(m) { if let h = m.hate[a.id] { m.hate[a.id] = h * (1 - f) } }
            fx.append(.text(a.id, "evades"))
        }
    }

    func hateFor(_ ab: Ability, _ a: Actor, _ t: Actor) {
        if ab.target.hostile, isEnemyMob(t), team(a) == .party { addHate(t, a, (12 + Double(a.level) * 3) * a.hateMult) }
    }

    func makePet(_ o: Actor, _ kind: String) {
        let (nm, hm, dm, col): (String, Double, Double, UInt32) =
            kind == "elemental" ? ("elemental", 0.75, 0.6, 0xC08040) : kind == "spirit" ? ("spirit wolf", 0.5, 0.55, 0xA0C0FF) : ("skeleton", 0.55, 0.6, 0xE0E0D0)
        let p = Actor(id: nextID, name: "\(o.name)'s \(nm)"); nextID += 1
        p.baseTeam = .party; p.owner = o.id
        p.level = max(1, o.level - 1)
        p.maxHP = (mobHP(p.level) * hm).rounded(); p.hp = p.maxHP
        p.wdmg = mobDmg(p.level) * dm; p.wdelay = 2
        p.ac = Double(p.level) * 3; p.speed = 4.8; p.radius = 0.3; p.color = col
        p.pos = o.pos + Vec2(0.6, 0.4)
        if !map.walk(p.pos) { p.pos = o.pos }
        add(p)
    }

    // MARK: Player commands

    func apply(_ c: Command) {
        switch c {
        case .control(let id):
            controlled = id
            if let a = actor(id) { a.pull = .none }
        case .mode(let m):
            mode = m
            if m == .hold {
                camp = (actor(controlled) ?? mainAssist ?? characters.first)?.pos ?? start
                say("Camp set. The party holds here.")
            } else { say("The party follows.") }
        case .assist(let id):
            assistOverride = id
        case .move(let id, let p):
            guard let a = actor(id), a.alive, map.walk(p) else { return }
            if a.feigned { a.feigned = false }
            if a.cast != nil { interrupt(a) }
            a.moveGoal = .point(p); a.chase = false; a.path = []; a.queued = nil
        case .attack(let id, let tid):
            guard let a = actor(id), a.alive, let t = actor(tid), t.alive, hostile(a, t) else { return }
            if a.feigned { a.feigned = false }
            a.target = tid; a.autoAttack = true; a.chase = true; a.queued = nil
            if mode == .follow { assistOverride = tid }
        case .target(let id, let tid):
            actor(id)?.target = tid
        case .stop(let id):
            guard let a = actor(id) else { return }
            a.moveGoal = nil; a.autoAttack = false; a.chase = false; a.queued = nil
            if a.cast != nil { interrupt(a) }
        case .sit(let id):
            guard let a = actor(id), a.alive, !a.feigned else { return }
            if a.sitting { a.sitting = false; return }
            if a.cast != nil { interrupt(a) }
            a.sitting = true; a.moveGoal = nil; a.autoAttack = false; a.chase = false; a.queued = nil
        case .stand(let id):
            actor(id)?.sitting = false
            if let a = actor(id), a.feigned { a.feigned = false; say("\(a.name) stands up.") }
        case .cast(let id, let abID, let tid):
            guard let a = actor(id), a.alive, let ab = Abilities.all[abID], a.abilities.contains(abID) else { return }
            a.queued = nil
            var t = actor(tid)
            switch ab.target {
            case .enemy, .targetAE:
                if t == nil || !t!.alive || !hostile(a, t!) { t = actor(a.target) }
            case .ally:
                if t == nil || !t!.alive || hostile(a, t!) {
                    t = ab.isHeal ? actors.filter { $0.alive && team($0) == .party }.min { $0.hpPct < $1.hpPct } : a
                }
            case .corpse:
                if t == nil || t!.alive { t = actors.first { !$0.alive && $0.isCharacter } }
            default: t = a
            }
            switch tryCast(a, ab, t) {
            case .ok: break
            case .outOfRange, .noLOS:
                // Walk into range and fire when we get there (see partyThink).
                if let t = t, t !== a { a.queued = (ab.id, t.id); a.target = hostile(a, t) ? t.id : a.target; a.chase = false }
            case .invalid: say("\(ab.name): no valid target.")
            case .notReady: say("\(ab.name) is not ready.")
            }
        }
    }

    /// Call when leaving: copies of the characters with the experience they earned.
    public func resultCharacters() -> [Character] { actors.compactMap { $0.character } }
}
