import Foundation

public typealias ActorID = Int
public enum Team { case party, enemy }
public enum GroupMode { case follow, hold }
/// When the scripted group joins a fight the player starts.
/// auto: following, as soon as you attack; camped, when the monster reaches camp (at once if you drive the tank).
/// withMe: as soon as you attack, in either mode. onCall: only what you call, or what turns on one of them.
public enum EngageRule: String, CaseIterable { case auto, withMe, onCall }
/// `left`: the party ran for the zone line, and at least one of them got over it.
public enum Outcome { case victory, defeat, left }

/// How a monster "considers" against a character, by the gap in level. The same gaps set the
/// experience it is worth (`conMult`): green is worth nothing.
public enum Con: CaseIterable {
    case green, lightBlue, blue, white, yellow, red

    public init(diff: Int) {
        self = diff >= 3 ? .red : diff >= 1 ? .yellow : diff == 0 ? .white : diff >= -3 ? .blue : diff >= -5 ? .lightBlue : .green
    }

    public var phrase: String {
        switch self {
        case .green: return "no match for you, and worth no experience"
        case .lightBlue: return "an easy fight, worth a little experience"
        case .blue: return "a fight you should win"
        case .white: return "an even fight"
        case .yellow: return "a hard fight"
        case .red: return "far beyond you: you stand no chance alone"
        }
    }
}
public enum DmgKind { case melee, spell, dot }
public enum FX {
    case number(ActorID, Double, DmgKind)
    case heal(ActorID, Double)
    case text(ActorID, String)
    case beam(ActorID, ActorID, Hue)     // caster, target, and what kind of spell it was
    case swing(ActorID, ActorID, Bool)   // attacker, target, ranged: for the front end to animate
    case sound(String)      // named cue for the front end; the core never plays audio itself
    case found(String, String)   // a quest item in hand: its name, and how it stands ("2 of 5 for …")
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
    public init(kind: StatusKind, mag: Double, until: Double, src: ActorID, ability: String) {
        self.kind = kind; self.mag = mag; self.until = until; self.src = src; self.ability = ability
    }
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
    case duck(ActorID)      // toggle: breaks a cast, and no spells until you stand
    case autoAttack(ActorID)   // toggle
    case autoUse(ActorID, String)   // toggle: repeat this ability whenever it is ready
    case tactics(ActorID, Tactics?)   // how much it does by itself; nil = the usual for where it stands
    case scriptOff(ActorID, String)   // toggle: the script leaves this ability alone
    case scriptBackup(ActorID, String) // toggle: the script casts it only when nobody else with it can
    case reserve(ActorID, Int?)       // percent of mana kept back from lesser spells; nil = the usual for the class
    case reserveFlip(ActorID, String) // toggle: whether this ability waits for the reserve
    case bar(ActorID, String)         // toggle: on the numbered bar, or in the spell menu
    case buffPlan(ActorID, String, [String]?)   // keep this buff up on these names ("*" = everyone); nil = stop
    case steer(ActorID, Vec2?)      // walk in a direction until told otherwise (keyboard movement); nil stops
    case macro(ActorID, String)     // run slash commands, separated by new lines or semicolons
    case rank(ActorID, String, Int?)   // cast this ability as a lower level; nil = full power
    case use(ActorID, String)       // walk to an object in the zone and use it
    case control(ActorID?)
    case mode(GroupMode)
    case assist(ActorID)
    case engage(EngageRule)
    case run(Bool)          // everyone runs for the zone line, or stops running and stands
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
    public var rdmg = 0.0, rdelay = 0.0     // the bow or thrown weapon in the ranged slot, if any
    public var ammo = 0                     // shots left for it on this outing
    public var proc: Ability?
    public var bane: [String: (deal: Double, take: Double)] = [:]   // worn bonuses against one enemy
    public var castHaste = 0.0, buffHaste = 0.0, buffExtend = 0.0   // worn spellcasting bonuses
    public var dex = 75.0, agi = 75.0, meleeFactor = 0.0, dbl = 0.0, hateMult = 1.0
    public var color: UInt32 = 0xFFFFFF
    public var pos = Vec2.zero, home = Vec2.zero
    public var alive = true, feigned = false
    /// Sitting restores mana and health far faster, and makes you the first thing a monster goes for.
    public var sitting = false
    /// Scripted caster low on mana in a fight, with nothing after it: sits between casts and holds its nukes.
    public internal(set) var meditating = false
    public var ducking = false
    /// Unit vector this actor is looking along. A monster looks at what it is fighting, otherwise where it walks.
    public var facing = Vec2(0, 1)
    /// An idle monster that has spotted someone: when it will act on it. 0 = has not.
    public var noticeAt = 0.0
    /// A friend has called for help: when the breath it takes to look up is over, who called and who they are fighting.
    var helpAt = 0.0, helpBy = 0, helpOn = 0
    /// Called by a friend standing at the same fire: it comes however far the friend is led.
    var helpClose = false
    /// Hidden: monsters that are not already after you do not notice you. Sneaking: slow, quiet movement.
    public var hidden = false, sneaking = false
    /// A monster whose pockets have already been picked.
    public var picked = false
    /// Wielding a piercing weapon (needed to backstab).
    public var pierce = false
    /// Recent damage taken, fading by a quarter each second: a quarter of it is damage per second.
    var hurt = 0.0
    public var target: ActorID?
    public var autoAttack = false, chase = false
    public var hate: [ActorID: Double] = [:]
    public var effects: [Status] = []
    /// The part of a point of lingering damage not yet taken off: see `damage`. Starts at a half, so it rounds fairly.
    var dotOwed = 0.5
    public var cooldowns: [String: Double] = [:]
    public var cast: Cast?
    /// The songs a bard is singing in a loop, in order, each with who it is sung at.
    public var melody: [(ability: String, target: ActorID)] = []
    var melodyAt = 0
    public var moveGoal: MoveGoal?
    public var ai: MobAI = .idle
    public var abilities: [String] = []
    public var rules: [Rule] = []
    public var stance: Stance = .melee
    public var idle = 0.0
    public var pull: PullState = .none
    /// An ability the player ordered that is waiting for the character to get into range.
    public var queued: (ability: String, target: ActorID)?
    /// Direction the player is holding on the keyboard, if any.
    public var steer: Vec2?
    var useGoal: String?
    /// False for helpers who came along outside the group. Each helper counts as on their own.
    public var grouped = true
    /// Direct damage this monster has taken, by who gets the credit: 0 for the group as a whole,
    /// or a helper's own id. Thorns are credited to nobody.
    var dmgBy: [ActorID: Double] = [:]
    /// Highest level among the group members who have damaged this monster.
    var topHitter = 0
    public var roam = 0.0
    public var diedAt = 0.0
    var swingAt = 0.0, thinkAt = 0.0, gcdAt = 0.0, repathAt = 0.0, roamAt = 0.0, summonAt = 0.0, fleeUntil = 0.0, fearAt = 0.0
    var path: [Vec2] = []
    var pathGoal: Vec2?
    var fled = false
    /// How many times it has called others to it (see MobTemplate.calls).
    var called = 0
    var feignedAt = 0.0
    /// A monster's memory of someone lying feigned: who, and when it gives up on them.
    var forgetAt: [ActorID: Double] = [:]
    var gcdLen = 1.0
    var backOffFrom: ActorID?      // a monster just swung at this caster
    var hopUntil = 0.0
    var pullFrom = Vec2.zero
    var fleeTo: ActorID?
    var spawn = -1

    init(id: ActorID, name: String) { self.id = id; self.name = name }

    public func has(_ k: StatusKind) -> Bool { effects.contains { $0.kind == k } }
    public func mag(_ k: StatusKind) -> Double { effects.reduce(0) { $1.kind == k ? max($0, $1.mag) : $0 } }
    /// The worst debuff of a kind (a negative magnitude), or 0.
    public func neg(_ k: StatusKind) -> Double { effects.reduce(0) { $1.kind == k ? min($0, $1.mag) : $0 } }
    public func sum(_ k: StatusKind) -> Double { effects.reduce(0) { $1.kind == k ? $0 + $1.mag : $0 } }
    /// Hit point and armor buffs from different spells add up; stat buffs do not (the best one counts).
    public var effMaxHP: Double {
        maxHP + sum(.hpBuff) + mag(.sta) / 150 * Double(level) * (character?.cls.info.hpl ?? 0)
    }
    /// The numbered bar and the spell menu: everything usable, split by where it is shown.
    public var bar: [String] { abilities.filter { character?.onBar($0) ?? true } }
    public var menu: [String] { abilities.filter { !(character?.onBar($0) ?? true) } }
    public var hpPct: Double { 100 * hp / max(1, effMaxHP) }
    public var manaPct: Double { maxMana > 0 ? 100 * mana / maxMana : 100 }
    public var isCharacter: Bool { character != nil }
    public var kind: MobKind? { tmpl?.kind }
    public var named: Bool { tmpl?.named ?? false }

    func refresh(from c: Character) {
        var c = c
        c.ensureSkills()
        let i = c.cls.info
        character = c
        name = c.name; level = c.level
        maxHP = c.maxHP; maxMana = c.maxMana; ac = c.ac
        let w = c.weapon
        wdmg = w.dmg; wdelay = w.delay
        pierce = c[.weapon]?.weapon == .pierce
        speed = 4.0
        dex = Double(c.stats[.dex]); agi = Double(c.stats[.agi])
        meleeFactor = i.melee
        dbl = min(0.6, i.dbl * Double(c.level))
        color = i.color
        abilities = c.loadout + c.itemAbilities
        rdmg = c[.ranged]?.dmg ?? 0; rdelay = c[.ranged]?.delay ?? 0
        ammo = rdmg > 0 ? Simulation.quiver : 0
        proc = c.proc
        (castHaste, buffHaste, buffExtend) = c.focus
        bane = c.bane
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
    public internal(set) var map: GameMap
    public let start: Vec2
    public let exit: Vec2
    public private(set) var actors: [Actor] = []
    var index: [ActorID: Actor] = [:]
    var nextID = 1
    public var rng: RNG
    public var time = 0.0
    var secAccum = 0.0
    public var log: [String] = []
    public var fx: [FX] = []
    /// Fog of war (see SimSight.swift): tiles the party has ever seen, and tiles in view right now.
    public internal(set) var explored: [Bool] = [], lit: [Bool] = []
    var sightFrom: [ActorID: Int] = [:], sightTiles: [ActorID: [Int]] = [:]
    /// How long an idle monster takes between spotting someone and coming for them. Break its line
    /// of sight or back out of its notice range before then and it loses interest.
    public static var noticeDelay = 1.2
    /// How far past its assist radius a called monster still answers once it has looked up.
    public static var answerReach = 1.2
    /// Two monsters this near each other are at one fire: hit one and the other always comes.
    /// Parting them takes a lull. Further apart than this, the one hit can be led away.
    public static var fireReach = 3.0
    public var loot: [Item] = []
    /// What the guild holds when the run sets out (worn or in the stash): each name at its best level.
    public var held: [String: Int] = [:]
    /// The chance that a piece already held drops all the same.
    public static var repeatKeep = 0.65
    public private(set) var repeatsCut = 0
    /// Levers, doors, inscriptions and the like, and the puzzles made of them (see SimProps.swift).
    public internal(set) var props: [Prop] = []
    public internal(set) var puzzles: [Puzzle] = []
    /// The guild's quest log. Kills, finds and solved puzzles are written into it as they happen.
    public var quests = QuestLog()
    /// Set when someone reads something or starts talking; the front end shows it and clears it.
    public var reading: String?
    public var talkTo: String?
    /// A field-book note that has just come to mind (see SimHints.swift); shown by the front end, not cleared by it.
    public var hint: String?
    var hintAt = 0.0
    /// No new field-book note before this much game time has passed. The front end calls it while a
    /// voice is speaking, so the next note waits for the last to finish instead of cutting it off.
    public func holdHints(for seconds: Double) { hintAt = max(hintAt, time + seconds) }
    /// Weapon procs that went off, by name, for the harness.
    public var procs: [String: Int] = [:]
    public var outcome: Outcome?
    public var kills = 0
    public var deaths = 0
    /// Adventurers who have died at least once on this run, and whether the win, when it came, was
    /// a near thing: half the party down, or those left standing on a third of their health. For
    /// what is said afterwards (see `Remarks`).
    public var fell: Set<UUID> = []
    public var closeCall = false
    /// For what is said after a trial (see `Afterwords`): how often the party used each ability, the
    /// least health each adventurer or companion was left with (as a fraction), the most monsters
    /// that were on the party at once, and how much health monsters gave back to one another.
    public internal(set) var used: [String: Int] = [:]
    public internal(set) var lowest: [ActorID: Double] = [:]
    public internal(set) var mostAtOnce = 0
    public internal(set) var foeHealing = 0.0
    /// Experience multiplier the guild has earned: faster with each adventurer at the level cap (see AppModel.xpBoost).
    public var xpBoost = 1.0
    /// Group members who have been told they are too far below the group to gain experience.
    public var leftBehind: Set<Int> = []

    public var mode: GroupMode = .follow
    /// The party is running for the zone line (see `crossLine`), and who has got over it. Those are
    /// out of the zone for the rest of the run: nothing can reach them and they can do nothing.
    public internal(set) var running = false
    public internal(set) var escaped: [Actor] = []
    /// How near the end of the passage counts as over the line.
    public static let lineReach = 1.6
    public var camp: Vec2
    /// Counts for the harness: steps casters took out of a monster's reach, and those that ended inside an idle monster's notice range.
    public var hops = 0, hopsIntoAdds = 0
    public var controlled: ActorID?
    public var assistOverride: ActorID?
    public internal(set) var engageRule = EngageRule.auto
    public internal(set) var assist: Actor?          // what the party is killing right now
    /// Healing attempted and healing that actually filled missing health, for tuning healer scripts.
    public internal(set) var healTried = 0.0, healLanded = 0.0
    /// Times a monster turned from someone else onto a character with healing spells.
    public internal(set) var healerPulls = 0
    /// Backstabs attempted, and how many of them were from behind with a piercing weapon.
    public internal(set) var backstabsTried = 0, backstabsBehind = 0
    /// Swings a monster turned back on the attacker, counted per attacker.
    public internal(set) var riposted: [ActorID: Int] = [:]
    /// Bookkeeping for simcheck: per ability, how often a status was put on top of one still running
    /// (count, most time thrown away, sum of the fraction thrown away), and how often it landed at all.
    public internal(set) var clipped: [String: (Int, Double, Double)] = [:]
    public internal(set) var landed: [String: Int] = [:]
    public internal(set) var mainAssist: Actor?      // who picks it (the tank)
    /// A direct damage spell has broken a root on a monster in this run: the field book has a note for that.
    public internal(set) var rootBroken = false
    public internal(set) var engaged: [Actor] = []   // monsters currently fighting the party
    public var partyInCombat: Bool { !engaged.isEmpty }

    var pending: [Command] = []
    /// True while the commands the player queued are being applied, as against a script's.
    var byPlayer = false
    var macroRuns: [ActorID: MacroRun] = [:]
    var trigActor: ActorID?
    var trigState: [MacroTrigger: Bool] = [:]
    var spawns: [SpawnState] = []

    public init(scenario: Scenario, party: [Character], outside: Set<UUID> = [], seed: UInt64, quests: QuestLog = QuestLog()) {
        self.scenario = scenario
        self.quests = quests
        let layout = scenario.build()
        map = layout.map
        start = layout.start
        exit = layout.exit
        camp = layout.start
        rng = RNG(seed: seed)
        for (i, c) in party.enumerated() {
            let a = Actor(id: nextID, name: c.name); nextID += 1
            a.baseTeam = .party
            a.refresh(from: c)
            a.grouped = !outside.contains(c.id)
            a.hp = a.maxHP; a.mana = a.maxMana
            a.pos = slot(i, party.count, around: start)
            add(a)
        }
        // Companions a trial supplies: outfitted the same way every time, and in the group.
        var kit = RNG(seed: 4242)
        for (i, w) in scenario.wards.enumerated() {
            var c = Character(name: w.name, cls: w.cls, level: w.level)
            c.outfit(level: w.level, rng: &kit); c.autoSpend(); c.ensureSkills()
            let a = Actor(id: nextID, name: c.name); nextID += 1
            a.baseTeam = .party
            a.refresh(from: c)
            a.hp = a.maxHP; a.mana = a.maxMana
            a.pos = slot(party.count + i, party.count + scenario.wards.count, around: start)
            add(a)
            wardIDs.append(a.id)
        }
        for (i, sp) in layout.spawns.enumerated() {
            spawns.append(SpawnState(point: sp, respawnAt: nil))
            spawnMob(i)
        }
        props = layout.props; puzzles = layout.puzzles
        for z in puzzles { for id in z.start { setOn(id, true) } }
        say("You have entered \(scenario.name). Objective: slay \(scenario.objectiveName).")
        boons()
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
        let p = c + Vec2(steadyCos(a), steadySin(a)) * (1.2 + Double(ring) * 1.1)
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
    public func meleeRange(_ a: Actor, _ t: Actor) -> Double { 1.0 + a.radius + t.radius }
    public func castLevel(_ a: Actor, _ ab: Ability) -> Int { a.character?.castLevel(ab.id) ?? a.level }
    /// The rank of a spell line this actor casts right now (see Ability.resolved).
    public func spell(_ a: Actor, _ ab: Ability) -> Ability {
        ab.ranks.isEmpty ? ab : ab.resolved(level: castLevel(a, ab), cls: a.character?.cls)
    }
    public func cost(_ a: Actor, _ ab: Ability) -> Double {
        a.baseTeam == .enemy ? 0 : spell(a, ab).cost(level: castLevel(a, ab))
    }
    /// After finishing an ability there is a short recovery before the next can start.
    /// Returns how much of it is left, 1 down to 0, or nil when ready.
    public func recovery(_ a: Actor) -> Double? {
        time < a.gcdAt ? min(1, (a.gcdAt - time) / max(0.01, a.gcdLen)) : nil
    }
    public func cooldownLeft(_ a: Actor, _ ab: Ability) -> Double { max(0, (a.cooldowns[ab.id] ?? 0) - time) }
    /// Recast time of the rank being cast, for display.
    public func recast(_ a: Actor, _ ab: Ability) -> Double { spell(a, ab).cd }
    /// Bard songs are sung, not cast: the bard keeps swinging and walking, and a hit does not stop the song.
    public func isSong(_ a: Actor, _ ab: Ability) -> Bool { ab.spell && a.character?.cls == .bard }
    /// Busy with a spell that roots you to the spot. A bard mid-song is not.
    func castingSpell(_ a: Actor) -> Bool { a.cast.map { !isSong(a, $0.ability) } ?? false }
    /// How much time a buff, debuff or song may have left before it is worth casting again. Anything
    /// short is started so that it lands just as the old one runs out; a long buff, which only goes
    /// up between fights, gets a little more room.
    func renewAt(_ a: Actor, _ ab: Ability) -> Double {
        let sp = spell(a, ab)
        return sp.isLongBuff && !sp.target.hostile ? 10 : sp.cast + 0.5
    }

    /// Arrows or stones carried into a zone. They are not picked up again, and the quiver is
    /// filled in town, so a long outing can outlast it.
    public static let quiver = 60

    public func ready(_ a: Actor, _ ab: Ability) -> Bool {
        cooldownLeft(a, ab) <= 0 && a.mana >= cost(a, ab) && time >= a.gcdAt && !(ab.id == "shoot" && a.ammo <= 0)
    }

    func moveSpeed(_ a: Actor) -> Double {
        // Slowing effects add up rather than multiply. A monster hurt badly enough to flee limps
        // (25% slower when it turns at 20% health, 65% slower near death), and snare stacks on top
        // of that: a snared runner crawls at first and, a little more hurt, cannot move at all.
        var slow = a.mag(.snare)
        let fleeing = isEnemyMob(a) && a.ai == .fleeing
        if fleeing { slow += 1 - clamp(0.35 + 0.4 * a.hpPct / 20, 0.35, 0.75) }
        var s = a.speed * max(0, 1 - slow) * (1 + a.mag(.speed))
        if isEnemyMob(a) && (a.ai == .idle || a.ai == .returning) { s *= 0.5 }
        if a.sneaking { s *= sneakSpeed(a) }
        return s
    }

    // MARK: Step

    public func enqueue(_ c: Command) { pending.append(c) }

    public func step(_ dt: Double) {
        byPlayer = true
        for c in pending { apply(c) }
        byPlayer = false
        pending.removeAll()
        guard outcome == nil else { return }
        time += dt
        secAccum += dt
        let second = secAccum >= 1
        if second { secAccum -= 1 }
        updateAssist()
        tickProps()
        checkTriggers()
        runMacros()
        for a in actors where a.alive {
            expire(a)
            if second { tickSecond(a) }
            guard a.alive else { continue }
            think(a)
            guard a.alive else { continue }
            advanceCast(a)
            if a.id == controlled { continueMelody(a) }
            let was = a.pos
            move(a, dt)
            face(a, movedFrom: was)
            melee(a)
            a.idle += dt
        }
        if second { respawnCheck(); checkHints() }
        crossLine()
        mostAtOnce = max(mostAtOnce, engaged.count)
        for a in actors where a.isCharacter && a.effMaxHP > 0 { lowest[a.id] = min(lowest[a.id] ?? 1, a.alive ? a.hp / a.effMaxHP : 0) }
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
        a.hurt *= 0.75
        for e in a.effects where e.kind == .dot || e.kind == .leech {
            let d = damage(index[e.src], a, e.mag, .dot, element: Abilities.elements[e.ability])
            if e.kind == .leech, let s = index[e.src], s.alive { heal(s, s, d) }
            if !a.alive { return }
        }
        // Regeneration
        var regen = a.mag(.regen)
        if a.baseTeam == .party {
            let resting = a.sitting || !a.isCharacter      // pets do not need to sit
            regen += a.effMaxHP * (partyInCombat ? (resting ? 0.004 : 0.002) : (resting ? 0.02 : 0.006))
            if a.maxMana > 0 {
                let base = 1 + Double(a.level) * 0.25
                // Meditating means sitting down. On your feet you get a fifth of it.
                if a.sitting && a.mana < a.maxMana { train(a, "meditate") }
                a.mana = min(a.maxMana, a.mana + base * (a.sitting ? 1 + skillMod(a, "meditate", 0.8) : 0.2) + a.mag(.manaRegen))
            }
        } else if isEnemyMob(a) && a.ai == .idle {
            regen += a.effMaxHP * 0.05
        }
        // Stone and glass close their own wounds: hurt them faster than that, or not at all.
        if let m = a.tmpl, m.mend > 0, a.charmedBy == nil { regen += m.mend * Double(a.level) }
        if let m = a.tmpl, m.rally > 0, a.charmedBy == nil, a.hp < a.maxHP * 0.5 { regen += m.rally * Double(a.level) }
        if regen > 0 && a.hp < a.effMaxHP { a.hp = min(a.effMaxHP, a.hp + regen) }
        // Charm is never safe.
        if let cid = a.charmedBy, let c = index[cid] {
            let cha = Double(c.character?.stats[.cha] ?? 75)
            let p = 0.02 + Double(max(0, a.level - c.level + 3)) * 0.008 - (cha - 75) / 4000
            if rng.chance(max(0.004, p)) { breakCharm(a) }
        }
        // Hate fades. Nobody drops off the list this way: a monster still knows who it was fighting.
        if isEnemyMob(a) && !a.hate.isEmpty && a.ai != .idle {
            for (id, h) in a.hate { a.hate[id] = max(1, h * Simulation.hateKeep) }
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
        // Running for the zone line: nothing else is done on the way. A charmed monster is left to fight.
        if running, a.baseTeam == .party {
            if castingSpell(a) { interrupt(a) }
            a.autoAttack = false; a.queued = nil; a.steer = nil; a.useGoal = nil; a.pull = .none
            a.sitting = false; a.ducking = false; a.feigned = false
            a.chase = false; a.moveGoal = .point(exit)
            return
        }
        if a.baseTeam == .enemy && a.charmedBy == nil { mobThink(a) }
        else if a.owner != nil || a.charmedBy != nil { petThink(a) }
        else { partyThink(a) }
    }

    // MARK: Movement

    func move(_ a: Actor, _ dt: Double) {
        if let dir = a.steer, a.id == controlled {
            // Keyboard movement: straight in the held direction, sliding along walls.
            guard !castingSpell(a), !a.feigned, !a.has(.root), !incapacitated(a), !a.has(.fear) else { return }
            let v = dir.norm * (moveSpeed(a) * dt)
            let full = a.pos + v
            if map.walk(full) { a.pos = full }
            else if map.walk(Vec2(a.pos.x + v.x, a.pos.y)) { a.pos.x += v.x }
            else if map.walk(Vec2(a.pos.x, a.pos.y + v.y)) { a.pos.y += v.y }
            a.sitting = false; a.ducking = false; a.idle = 0
            movedWhileHidden(a)
            return
        }
        guard let goal = a.moveGoal, !a.feigned, !castingSpell(a) else { return }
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
        a.sitting = false; a.ducking = false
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
        movedWhileHidden(a)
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
        guard a.autoAttack, !castingSpell(a), !a.feigned, !incapacitated(a), !a.has(.fear),
              let t = actor(a.target), t.alive, hostile(a, t) else { return }
        // Pets and charmed monsters never wake a mesmerized monster, even mid-fight.
        if t.has(.mez) && (a.owner != nil || a.charmedBy != nil) { return }
        // Nor does a member acting by itself, unless it is the one whose job it is (see mayWake).
        if t.has(.mez) && a.isCharacter && a.id != controlled && !mayWake(a, t) { return }
        guard a.pos.dist(t.pos) <= meleeRange(a, t), time >= a.swingAt else { return }
        a.swingAt = time + a.wdelay / (1 + a.mag(.haste)) * (1 + a.mag(.slow))
        a.sitting = false
        a.idle = 0
        swing(a, t)
        if a.alive && t.alive && rng.chance(a.dbl) { swing(a, t) }
    }

    /// The character you are driving picks up whatever attacks them, if they have nothing targeted.
    func autoTarget(victim t: Actor, attacker a: Actor) {
        guard t.id == controlled, isEnemyMob(a), a.alive else { return }
        if let cur = actor(t.target), cur.alive { return }
        t.target = a.id
        if t.autoAttack { t.chase = true }
    }

    func weaponHit(_ a: Actor, ranged: Bool = false) -> Double {
        if let c = a.character {
            // A bow is drawn with the arm but aimed with the hand: dexterity counts as strength does for a blade.
            let s = Double(c.stats[ranged ? .dex : .str]) + a.mag(ranged ? .dex : .str)
            return ((ranged ? a.rdmg : a.wdmg) * (0.5 + s / 100) + Double(a.level) * a.meleeFactor) * rng.range(0.7, 1.3) * (1 + a.mag(.atk))
        }
        return a.wdmg * rng.range(0.6, 1.2) * (1 + a.mag(.atk) + a.neg(.atk))
    }

    func swing(_ a: Actor, _ t: Actor, mult: Double = 1, floor: Double = 1, canRiposte: Bool = true, ranged: Bool = false) {
        train(a, "offense"); train(t, "defense")
        reveal(a); a.sneaking = false
        autoTarget(victim: t, attacker: a)
        fx.append(.swing(a.id, t.id, ranged))
        // A monster that can see the blow coming may turn it aside and strike back at once.
        let rip = canRiposte ? riposteChance(t, against: a) : 0
        if rip > 0 && rng.chance(rip) {
            fx.append(.text(t.id, "riposte"))
            riposted[a.id, default: 0] += 1
            if team(a) == .party { addHate(t, a, 1) }
            swing(t, a, canRiposte: false)
            return
        }
        // Scripted casters step back once each time something swings at them (see partyThink).
        if t.isCharacter && t.stance == .ranged && t.id != controlled && isEnemyMob(a) { t.backOffFrom = a.id }
        let hit = clamp(0.8 + Double(a.level - t.level) * 0.03 + (a.dex + a.mag(.dex) - t.agi - t.mag(.agi)) / 1000
                        + skillMod(a, "offense", 0.25) - skillMod(t, "defense", 0.25), 0.25, 0.97)
        if !rng.chance(hit) {
            fx.append(.text(t.id, "miss"))
            if isEnemyMob(t) && team(a) == .party { addHate(t, a, 1) }
            return
        }
        let ac = max(0, t.ac + t.sum(.acBuff) + t.mag(.agi) / 8)
        let d = weaponHit(a, ranged: ranged) * mult * (1 - ac / (ac + 10 + 10 * Double(a.level)))
        damage(a, t, max(floor, d), .melee)
        if ranged { return }
        // A weapon's proc: about two a minute at 100 dexterity, whatever the weapon's speed.
        if let p = a.proc, t.alive, a.alive, rng.chance(a.wdelay * (0.5 + (a.dex + a.mag(.dex)) / 200) / 30) {
            procs[p.name, default: 0] += 1
            fx.append(.text(a.id, p.name))
            resolve(a, p, t)
        }
        let ds = t.mag(.ds)
        // Thorns hurt the attacker but are nobody's damage when the experience is handed out.
        if ds > 0 && a.alive { damage(t, a, ds, .dot, credit: false) }
    }

    // MARK: Damage, healing, hate

    @discardableResult
    func damage(_ src: Actor?, _ t: Actor, _ raw: Double, _ kind: DmgKind, credit: Bool = true, element: Element? = nil) -> Double {
        guard t.alive else { return 0 }
        if let s = src, kind != .dot { autoTarget(victim: t, attacker: s) }
        var amt = t.has(.invuln) ? 0 : raw * (1 - t.mag(.mitigate))
        // Some monsters are made of the wrong stuff for a blade, or for a spell.
        if let m = t.tmpl, src !== t { amt *= kind == .melee ? m.weapon : m.magic }
        if let e = element, src !== t { amt *= 1 - resistShare(t, e) }
        // Gear made against this enemy: its wearer (and their pet) hurts it more, and is hurt less by it.
        if let tag = t.tmpl?.bane, let s = src, s !== t, let b = (s.isCharacter ? s : actor(s.owner ?? s.charmedBy))?.bane[tag] { amt *= 1 + b.deal }
        if let tag = src?.tmpl?.bane, let b = t.bane[tag] { amt *= 1 - b.take }
        if amt > 0, let i = t.effects.firstIndex(where: { $0.kind == .rune }) {
            let ab = min(amt, t.effects[i].mag)
            t.effects[i].mag -= ab; amt -= ab
            if t.effects[i].mag <= 0 { t.effects.remove(at: i) }
        }
        // Lingering damage comes a little each second, and a weak spell's second is less than half a
        // point: rounded on its own it would never hurt at all. What is left over is carried to the next.
        if kind == .dot {
            t.dotOwed += amt
            amt = t.dotOwed.rounded(.down)
            t.dotOwed -= amt
        } else { amt = amt.rounded() }
        if let s = src, s !== t, isEnemyMob(t), team(s) == .party {
            // Who gets the credit for this damage. Pets and charmed monsters count as their master.
            if amt > 0 && credit, let who = s.isCharacter ? s : actor(s.owner ?? s.charmedBy) {
                t.dmgBy[who.grouped ? 0 : who.id, default: 0] += amt
                if who.grouped { t.topHitter = max(t.topHitter, who.level) }
            }
            addHate(t, s, max(1, amt) * s.hateMult)
        }
        guard amt > 0 else { return 0 }
        t.hp -= amt
        t.hurt += amt
        // Some call others to them at three quarters, a half and a quarter of their health.
        if let c = t.tmpl?.calls, t.hp > 0, t.called < 3, t.hp < t.maxHP * (1 - 0.25 * Double(t.called + 1)) {
            t.called += 1
            say("\(t.name) calls, and is answered!")
            fx.append(.text(t.id, "CALLS"))
            let around = [Vec2(2.5, 0), Vec2(-2.5, 0), Vec2(0, 2.5), Vec2(0, -2.5), Vec2(2, 2), Vec2(-2, -2)]
            run((0..<c.count).map { i in let p = t.pos + around[i % around.count]; return Act.spawn(c.key, p.x - 0.5, p.y - 0.5) }, at: t.pos)
        }
        reveal(t); if kind != .dot { t.sneaking = false }
        fx.append(.number(t.id, amt, kind))
        // Being hit gets you to your feet. Lingering damage over time does not, or you could never rest it off.
        if t.sitting && kind != .dot && src !== t { t.sitting = false; fx.append(.text(t.id, "stands")) }
        if t.has(.mez) {
            t.effects.removeAll { $0.kind == .mez }
            fx.append(.text(t.id, "awakened"))
        }
        // A direct damage spell breaks root, every time (to-do 87). A blow does not, nor does damage
        // over time. The one exception is the caster's own spell on a root they cast themselves,
        // which breaks it three times in ten: rooting a thing and burning it where it stands is a
        // wizard's whole trade, but somebody else's bolt sets the parked monster loose.
        if kind == .spell && t.has(.root) {
            let own = src.map { s in t.effects.contains { $0.kind == .root && $0.src == s.id } } ?? false
            let breaks = !own || rng.chance(0.3)
            if breaks {
                t.effects.removeAll { $0.kind == .root }
                fx.append(.text(t.id, "root breaks"))
                if isEnemyMob(t) { rootBroken = true }
            }
        }
        if kind != .dot, let c = t.cast, c.ability.spell, !isSong(t, c.ability) {
            train(t, "channeling")
            if rng.chance(0.3 - skillMod(t, "channeling", 0.4)) { interrupt(t) }
        }
        if t.hp <= 0 { kill(t, by: src) }
        return amt
    }

    func heal(_ src: Actor, _ t: Actor, _ amount: Double) {
        guard t.alive else { return }
        let healed = min(amount, t.effMaxHP - t.hp).rounded()
        if team(src) == .party && src !== t || src.isCharacter { healTried += amount; healLanded += max(0, healed) }
        guard healed > 0 else { return }
        t.hp += healed
        if isEnemyMob(src) { foeHealing += healed }
        fx.append(.heal(t.id, healed))
        guard team(src) == .party else { return }
        // Healing someone makes everything fighting them hate the healer.
        for m in engaged where m.alive && (m.hate[t.id] != nil || m.hate[src.id] != nil) {
            m.hate[src.id, default: 0] += healed * Simulation.healHate * src.hateMult
        }
    }

    func addHate(_ m: Actor, _ on: Actor, _ amt: Double) {
        m.hate[on.id, default: 0] += amt
        m.noticeAt = 0; m.helpAt = 0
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
    /// - its own faction joins from anywhere inside their assist radius, after the breath it takes
    ///   them to look up (`answerCall`). One standing at the same fire (within `fireReach`) then
    ///   comes however far its friend has been drawn: only a lull (or a mesmerize) keeps it there.
    ///   One a few paces further off comes only if its friend or its target is still near enough
    ///   by then, so a monster hit from far off and drawn straight away leaves that one behind;
    /// - any other hostile monster joins if the target is also within 1.5x its own aggro radius
    ///   and in sight (the commotion makes it notice sooner than it otherwise would);
    /// - nothing joins against a target it would not normally attack.
    func callForHelp(_ m: Actor, _ on: Actor) {
        let f = m.tmpl?.faction ?? ""
        for o in actors where o.alive && o !== m && isEnemyMob(o) && o.ai == .idle && !o.has(.lull) && !o.has(.mez) {
            guard let ot = o.tmpl, o.pos.dist(m.pos) <= ot.assist, considersPrey(o, on) else { continue }
            let kin = !f.isEmpty && ot.faction == f
            // Beasts of one pack do not stop to think: they come at once. (They never come for a druid or ranger: see considersPrey.)
            if kin && Simulation.noticeDelay > 0 && ot.kind != .animal {
                if o.helpAt == 0 {
                    o.helpAt = time + Simulation.noticeDelay; o.helpBy = m.id; o.helpOn = on.id
                    o.helpClose = o.pos.dist(m.pos) <= Simulation.fireReach
                    o.moveGoal = nil; o.path = []
                    let d = (m.pos - o.pos).norm
                    if d != .zero { o.facing = d }
                    fx.append(.text(o.id, "?"))
                }
            } else if kin || (o.pos.dist(on.pos) <= ot.aggro * 1.5 && map.sees(o.pos, on.pos)) { addHate(o, on, 1) }
        }
    }

    /// The breath is over. An idle monster called from its own fire joins if the friend is still
    /// fighting, wherever it has got to: leading the friend away does not part them, that takes a
    /// lull. One called from a few paces off joins only if the friend is still fighting within reach
    /// of it (a little past its assist radius), or if it can see the one being fought close by.
    /// Otherwise it goes back to what it was doing.
    func answerCall(_ o: Actor) -> Bool {
        guard o.helpAt > 0, time >= o.helpAt else { return false }
        o.helpAt = 0
        guard let ot = o.tmpl, !o.has(.lull), !o.has(.mez), let m = index[o.helpBy], m.alive, m.ai == .combat || m.ai == .fleeing,
              let on = index[o.helpOn], on.alive, !on.feigned, team(on) == .party, considersPrey(o, on) else { return false }
        if !o.helpClose {
            let near = o.pos.dist(m.pos) <= ot.assist * Simulation.answerReach
            let sees = o.pos.dist(on.pos) <= ot.aggro * 1.5 && map.sees(o.pos, on.pos)
            guard near || sees else { return false }
        }
        addHate(o, on, 1)
        return true
    }

    func interrupt(_ a: Actor) {
        a.melody = []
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
        t.effects = []; t.cast = nil; t.melody = []; t.moveGoal = nil; t.hate = [:]; t.feigned = false; t.autoAttack = false
        t.charmedBy = nil; t.pull = .none; t.queued = nil; t.sitting = false; t.ducking = false
        say("\(t.name) has been slain\(by.map { " by \($0.name)" } ?? "")!")
        fx.append(.sound(t.isCharacter ? "partyDeath" : "death"))
        // Your target is dead: the character you are driving stops swinging rather than carrying
        // auto-attack over to whatever comes next.
        if let c = actor(controlled), c.target == t.id {
            c.autoAttack = false; c.chase = false; c.target = nil
        }
        for p in actors where p.alive && p.owner == t.id { kill(p, by: nil) }
        for c in actors where c.alive && c.charmedBy == t.id { breakCharm(c) }
        if t.isCharacter {
            deaths += 1
            if let c = t.character { fell.insert(c.id) }
            checkHints(death: true)
            // Dying takes back a little of what was learned, once past the first few levels. It
            // never takes a level: the loss stops at the start of the one you are in.
            if var c = t.character, c.level > Simulation.deathFreeLevel {
                let loss = min(c.xp, (c.xpToNext * Simulation.deathCost).rounded())
                if loss >= 1 {
                    c.xp -= loss; t.character = c
                    say("\(c.name) loses \(Int(loss)) experience.")
                }
            }
        }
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
        default: return 0   // green: nothing to learn
        }
    }

    func reward(_ m: Actor) {
        guard let t = m.tmpl else { return }
        kills += 1
        if t.key == scenario.objective { objectiveDead = true }
        var found: [Story.Found] = []
        tell(Story.killed(t.key, in: scenario.id, &quests, rng: &rng, found: &found))
        for f in found {
            let left = f.need - f.have
            fx.append(.found(f.name, f.need == 1 ? "for \(f.quest)" : left == 0 ? "\(f.have) of \(f.need): that is all of them, for \(f.quest)" : "\(f.have) of \(f.need) for \(f.quest): \(left) to go"))
        }
        // Experience goes to whoever did most of the direct damage: the group as a whole, or a
        // helper outside it. Thorns count for nobody, so a recruit wearing a veteran's thorns
        // only has to land one blow of their own to claim the kill.
        let alive = actors.filter { $0.alive && $0.isCharacter }
        let winner = m.dmgBy.max { ($0.value, -$0.key) < ($1.value, -$1.key) }?.key
        var living: [Actor] = []
        if winner == 0 { living = alive.filter { $0.grouped } }
        else if let w = actor(winner), w.alive { living = [w] }
        if winner == nil { say("Nobody landed a blow of their own on \(t.name): no experience.") }
        else if let w = actor(winner), winner != 0 { say("\(w.name) did most of the damage to \(t.name) and takes the experience.") }
        let n = Double(max(1, living.count))
        // Each member's share shrinks with the square root of group size, not linearly.
        let pool = 15 * Double(t.level * t.level) * t.xp / n.squareRoot()
        var gains: [String] = []
        let need = living.count > 1 ? Simulation.keepUpLevel(living.map { $0.level }) : 0
        for a in living {
            guard var c = a.character else { continue }
            // Two thirds: too far under the middle of the group, and the lesson goes over your head.
            if a.level < need && c.level < Character.levelCap {
                if !leftBehind.contains(a.id) {
                    leftBehind.insert(a.id)
                    say("\(c.name) is too far below the rest of the group to learn from its kills: level \(need) would keep up. A gentler place, or the others along as helpers outside the group, would teach more.")
                }
                fx.append(.text(a.id, "no xp"))
                continue
            }
            // Within the group, a veteran who joins in the killing makes the monster trivial for everyone.
            let gain = (pool * conMult(t.level - max(c.level, a.grouped ? m.topHitter : 0)) * xpBoost).rounded()
            if gain >= 1 && c.level < Character.levelCap {
                gains.append(alive.count == 1 ? "\(Int(gain))" : "\(c.name) +\(Int(gain))")
                fx.append(.text(a.id, "+\(Int(gain)) xp"))
            }
            let was = c.level
            if c.addXP(gain) {
                let pct = a.hpPct
                a.refresh(from: c)
                a.hp = a.effMaxHP * pct / 100
                say("DING! \(c.name) is now level \(c.level).")
                fx.append(.text(a.id, "LEVEL \(c.level)!")); fx.append(.sound("levelup-\(c.cls.rawValue)"))
                // What the level brought, in a line each: the whole of it is told on the card that ends the fight.
                for l in c.learned(since: was) {
                    say("\(c.name): \(l.short)")
                    if l.fresh { fx.append(.text(a.id, "NEW: \(l.name)")) }
                }
            } else { a.character = c }
        }
        if living.isEmpty {} else if gains.isEmpty { say("\(t.name) was too easy to teach anyone anything.") }
        else { say(alive.count == 1 ? "You gain \(gains[0]) experience." : "Experience: " + gains.joined(separator: ", ")) }
        if let rolled = Loot.roll(t.key, level: t.level, rng: &rng) {
            // Each kind of monster has its own table: see LootTables.swift.
            let drops = rolled.filter(keepDrop)
            for it in drops { loot.append(it); say("Loot: \(it.name)") }
            if !drops.isEmpty { fx.append(.sound("loot")) }
        } else if rng.chance(0.2) {
            let it = Item.generate(level: t.level, rarity: 0, rng: &rng)
            if keepDrop(it) { loot.append(it); say("Loot: \(it.name)"); fx.append(.sound("loot")) }
        }
    }

    /// To-do 102: a piece the guild already has, or that has already dropped on this run, is less
    /// likely to drop again; when it does not, nothing drops in its place. "Already has" is the
    /// same name at the same level or better, so a stronger one of the same name drops as ever.
    func keepDrop(_ it: Item) -> Bool {
        let have = max(held[it.name] ?? 0, loot.filter { $0.name == it.name }.map { $0.level }.max() ?? 0)
        guard have >= it.level, Simulation.repeatKeep < 1 else { return true }
        if rng.chance(Simulation.repeatKeep) { return true }
        repeatsCut += 1
        return false
    }

    /// What a death costs: this share of the current level's experience, above this level.
    public static var deathCost = 0.05, deathFreeLevel = 5

    var objectiveDead = false
    /// The objective left without a fight: the zone is over all the same.
    var objectiveGone = false
    /// The objective is dead and the party chose to stay on: the zone is won whatever happens next, short of a wipe.
    public private(set) var won = false

    /// Victory is an offer to leave, not an order. Staying sets the zone going again.
    public func stay() {
        guard outcome == .victory else { return }
        outcome = nil; won = true
    }
    var objectiveCalled = false
    /// Companions the trial supplied, who must live.
    public internal(set) var wardIDs: [ActorID] = []

    /// Aggro tuning.
    /// - A point of damage is a point of hate, whoever deals it and however.
    /// - Healing someone a monster is fighting counts the same as damaging the monster.
    /// - Hate fades: each second every entry keeps `hateKeep` of its value (half gone in about
    ///   eight seconds). So what a monster cares about is who has hurt it lately. A fighter doing
    ///   steady damage loses the monster to a caster who starts out-damaging them mid-fight.
    static let healHate = 1.0
    static let hateKeep = 0.92
    static let tauntLead = 1.3
    /// Sitting: a monster weighs a sitter's hate at `sitHateMult` times its value, plus
    /// `sitHateBase + sitHatePerLevel` x the monster's level. Tempting, not automatic.
    static let sitHateMult = 1.5
    /// A group member more than this many levels under the group's highest is singled out. Each
    /// level beyond it multiplies their hate (to a cap), adds flat hate, and widens the range they are noticed at.
    /// Feign death: the monster furthest from the body forgets after `feignFirst` seconds, each
    /// nearer one `feignEach` later, and the nearest of all `feignNearest` after that.
    public static var feignFirst = 3.0, feignEach = 3.0, feignNearest = 9.0
    static let runtGap = 4
    /// The "French dating rule". A member of a group learns from its kills only at or above
    /// `keepUpShare` of the group's median level; anyone within `keepUpNear` of the median always does.
    /// One proportion keeps the slack growing with level: four levels low down, a third of the median above 12.
    /// With an even number the middle is the higher of the two middle levels, not their average: in
    /// a pair it is the stronger one, so a level 1 beside a level 6 learns nothing (that is what
    /// helpers are for), and a level 2 does.
    public static var keepUpShare = 2.0 / 3, keepUpNear = 4
    public static func keepUpLevel(_ levels: [Int]) -> Int {
        guard levels.count > 1 else { return 0 }
        let s = levels.sorted()
        let median = Double(s[s.count / 2])
        return max(1, min(Int((median * keepUpShare - 1e-9).rounded(.up)), Int((median - Double(keepUpNear)).rounded(.down))))
    }
    static let runtHateMult = 0.5
    static let runtHateCap = 6.0
    static let runtHatePerLevel = 2.0
    static let sitHateBase = 1.0
    static let sitHatePerLevel = 0.25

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

    /// Takes these out of the world without killing them.
    func remove(_ gone: Set<ActorID>) {
        actors.removeAll { gone.contains($0.id) }
        index = Dictionary(uniqueKeysWithValues: actors.map { ($0.id, $0) })
    }

    /// The zone line, at the far end of the passage the party came in by. While anything is after
    /// the party, each adventurer who reaches it is out of the zone and safe, whether the order to
    /// run was given or they walked there themselves; their pet goes with them. Whatever was after them forgets them, and so
    /// turns on whoever it still has a grudge against, or walks home. When nobody is left inside
    /// alive the run ends, and it is not a defeat. If the fight ends first, the running stops.
    func crossLine() {
        guard actors.contains(where: { $0.alive && isEnemyMob($0) && !$0.hate.isEmpty }) else {
            if running { running = false; say("Nothing is following. The party stops.") }
            return
        }
        for a in actors where a.isCharacter && a.alive && a.pos.dist(exit) <= Simulation.lineReach {
            var gone: Set<ActorID> = [a.id]
            for p in actors where p.owner == a.id { gone.insert(p.id) }
            for m in actors {
                m.hate = m.hate.filter { !gone.contains($0.key) }
                if let t = m.target, gone.contains(t) { m.target = nil }
            }
            escaped.append(a)
            remove(gone)
            for c in actors where c.alive && c.charmedBy == a.id { breakCharm(c) }
            if controlled == a.id { controlled = characters.first { $0.alive && !wardIDs.contains($0.id) }?.id }
            say("\(a.name) is over the zone line.")
        }
    }

    /// Killing the objective wins the zone, but only once the fight is over: whatever is still
    /// after the party has to be dealt with first, and a party that dies to it has lost.
    func checkOutcome() {
        guard outcome == nil else { return }
        if !actors.contains(where: { $0.isCharacter && $0.alive }) {
            // Somebody got out: the run is over, and what was carried goes home with them.
            if !escaped.isEmpty {
                outcome = .left; running = false
                say("The party is out of \(scenario.name).")
                return
            }
            outcome = .defeat
            fx.append(.sound("defeat"))
            say("Your party has been wiped out.")
            return
        }
        if let w = wardIDs.compactMap({ actor($0) }).first(where: { !$0.alive }) {
            outcome = .defeat
            fx.append(.sound("defeat"))
            say("\(w.name) has fallen. The trial is lost.")
            return
        }
        guard objectiveDead || objectiveGone, !won else { return }
        let fighting = actors.contains { $0.alive && isEnemyMob($0) && ($0.ai == .combat || $0.ai == .fleeing) && !$0.hate.isEmpty }
        if fighting {
            if !objectiveCalled { objectiveCalled = true; say("\(scenario.objectiveName) is \(objectiveDead ? "dead" : "gone"). Finish the fight.") }
            return
        }
        let party = characters, up = party.filter { $0.alive }
        closeCall = (party.count > 1 && up.count * 2 <= party.count)
            || up.reduce(0) { $0 + $1.hp } < 0.34 * up.reduce(0) { $0 + $1.effMaxHP }
        outcome = .victory; fx.append(.sound("victory")); say(objectiveDead ? "Victory! \(scenario.objectiveName) is dead." : "It is over. \(scenario.objectiveName) is gone.")
        for r in scenario.prizes.compactMap({ Loot.items[$0] }) {
            var it = r.make(level: scenario.levels.lowerBound, rng: &rng)
            // A commission won again gives its piece again, a tenth stronger for each win before.
            if scenario.rank > 0 {
                let k = 1 + 0.1 * Double(scenario.rank)
                it.ac = (it.ac * k).rounded(); it.hp = (it.hp * k).rounded(); it.mana = (it.mana * k).rounded()
                for s in Stat.allCases where it.stats[s] > 0 { it.stats[s] = Int((Double(it.stats[s]) * k).rounded()) }
                it.level += scenario.rank
            }
            loot.append(it); say("Trial reward: \(it.name)")
        }
    }

    // MARK: Casting

    func validTarget(_ a: Actor, _ ab: Ability, _ t: Actor) -> Bool {
        switch ab.target {
        case .enemy, .targetAE: return t.alive && hostile(a, t) && (ab.onlyVs == nil || ab.onlyVs == t.kind)
        case .ally: return t.alive && !hostile(a, t) && (!ab.petOnly || t.owner != nil || t.charmedBy != nil)
        case .corpse: return !t.alive && t.isCharacter
        case .me, .group, .pbae: return true
        }
    }

    @discardableResult
    public func tryCast(_ a: Actor, _ line: Ability, _ tgtIn: Actor?) -> CastResult {
        let ab = spell(a, line)
        guard a.alive, a.cast == nil, !incapacitated(a), !a.has(.fear) else { return .notReady }
        if ab.spell && a.ducking { return .notReady }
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
        if ab.id != "hide" && ab.id != "sneak" && ab.id != "pickpocket" { reveal(a) }
        a.sitting = false
        if !isSong(a, ab) { a.moveGoal = nil }
        a.idle = 0
        // Worn focus effects shorten the cast: spells of two seconds or more, and lasting beneficial ones.
        var quick = 0.0
        if ab.spell && !ab.isItem && !isSong(a, ab) {
            if ab.cast >= 2 { quick = a.castHaste }
            if ab.cast >= 3 { quick = max(quick, a.mag(.castHaste)) }
            if ab.isBuff && ab.isLongBuff { quick = max(quick, a.buffHaste) }
        }
        a.cast = Cast(ability: ab, target: tgt.id, start: time, done: time + ab.cast * (1 - quick))
        if ab.cast <= 0 { advanceCast(a) }
        return .ok
    }

    func advanceCast(_ a: Actor) {
        guard let c = a.cast, time >= c.done else { return }
        a.cast = nil
        let ab = c.ability
        guard let t = index[c.target], validTarget(a, ab, t) else { return }
        // A song that has been sung through joins the loop, or takes it over if it was not part of it.
        if isSong(a, ab) {
            if let i = a.melody.firstIndex(where: { $0.ability == ab.id }) { a.melody[i].target = t.id; a.melodyAt = i + 1 }
            else { a.melody = [(ab.id, t.id)]; a.melodyAt = 0 }
        }
        if let ch = a.character {
            let id = ab.spell ? Skills.school(ab, cls: ch.cls) : ab.id
            if ab.spell || Skills.abilitySkills.contains(id) { train(a, id) }
            // A spell cast with poor skill can fizzle: half the mana gone, nothing happens.
            if ab.spell && !ab.isItem && rng.chance(clamp(0.30 - 0.36 * ratio(a, id), 0.01, 0.30)) {
                a.mana -= (cost(a, ab) / 2).rounded()
                a.gcdAt = time + 1.0; a.gcdLen = 1.0
                let song = isSong(a, ab)
                fx.append(.text(a.id, song ? "missed note" : "fizzle"))
                if a.id == controlled { say(song ? "\(a.name) misses a note." : "\(a.name)'s \(ab.name) fizzles!") }
                return
            }
        }
        a.mana -= cost(a, ab)
        if ab.cd > 0 { a.cooldowns[ab.id] = time + ab.cd }
        if ab.id == "shoot" { a.cooldowns[ab.id] = time + max(1, a.rdelay) }
        // One song runs straight into the next: that is what lets a bard weave several.
        a.gcdLen = isSong(a, ab) ? 0.1 : ab.spell ? 1.0 : 0.4
        a.gcdAt = time + a.gcdLen
        resolve(a, ab, t)
    }

    /// A bard sings its melody round and round: one song loops by itself, several take turns.
    /// It goes on until the bard is stopped. Songs whose target is gone drop out.
    func continueMelody(_ a: Actor) {
        guard !a.melody.isEmpty, a.cast == nil, time >= a.gcdAt, !a.feigned, !incapacitated(a), !a.has(.fear) else { return }
        var tries = a.melody.count
        while tries > 0, !a.melody.isEmpty {
            tries -= 1
            let i = a.melodyAt % a.melody.count
            let m = a.melody[i]
            // A scripted bard lets a lullaby go once the party turns to kill what it is on.
            guard let ab = Abilities.all[m.ability], let t = index[m.target], validTarget(a, ab, t),
                  !(a.id != controlled && ab.statusKinds.contains(.mez) && t === assist) else { a.melody.remove(at: i); continue }
            // A song still running is not sung over: its turn comes round again when it is about to lapse.
            let running = ab.target.hostile ? debuffHolding(a, t, ab) : (!ab.statusKinds.isEmpty && hasEffect(a, ab, minLeft: renewAt(a, ab)))
            if !running && !wouldWake(a, ab, t) && tryCast(a, ab, t) == .ok { return }
            a.melodyAt = i + 1
        }
    }

    func resisted(_ a: Actor, _ t: Actor, _ ab: Ability) -> Bool {
        var p = a.baseTeam == .enemy ? 0.08 + Double(t.level - a.level) * 0.03 : 0.04 + Double(t.level - a.level) * 0.045
        p -= t.mag(.vuln)
        let kinds = ab.statusKinds
        let charmLike = kinds.contains(.mez) || kinds.contains(.lull) || ab.effects.contains { if case .charm = $0 { return true }; return false }
        if charmLike, let c = a.character { p -= Double(c.stats[.cha] - 75) / 800 }
        if t.named { p += 0.08 }
        // What the target is made of, or is wearing, turns some spells aside altogether.
        if let e = ab.element { p += resistShare(t, e) * Simulation.resistChance }
        return rng.chance(clamp(p, 0.01, 0.9))
    }

    /// Half of a target's share against an element is also its extra chance to resist the spell outright.
    public static var resistChance = 0.5

    /// The share of a spell of this element the target turns aside: a monster's by what it is, a
    /// character's by the resist points on their gear. Below zero for a monster weak to it.
    func resistShare(_ t: Actor, _ e: Element) -> Double {
        if let c = t.character { return Character.resistShare(c.resist(e)) }
        return t.tmpl?.resist[e] ?? 0
    }

    public func resolve(_ a: Actor, _ ab: Ability, _ tgt: Actor) {
        if a.isCharacter, !wardIDs.contains(a.id) { used[ab.id, default: 0] += 1 }
        let targets: [Actor]
        switch ab.target {
        case .enemy, .ally, .corpse: targets = [tgt]
        case .me: targets = [a]
        case .group: targets = actors.filter { $0.alive && !hostile(a, $0) && $0.pos.dist(a.pos) <= 18 }
        case .pbae: targets = actors.filter { $0.alive && hostile(a, $0) && $0.pos.dist(a.pos) <= ab.radius }
        case .targetAE: targets = actors.filter { $0.alive && hostile(a, $0) && $0.pos.dist(tgt.pos) <= ab.radius }
        }
        if tgt !== a { fx.append(.beam(a.id, tgt.id, ab.hue)) }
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
        let L = Double(min(max(castLevel(a, ab), ab.from), ab.to))
        if let mx = ab.maxTarget, isEnemyMob(t), t.level > mx {
            fx.append(.text(t.id, "too powerful")); hateFor(ab, a, t); return
        }
        // Melee abilities with their own skill hit harder (or softer) with practice.
        let knack = Skills.abilitySkills.contains(ab.id) ? 1 + skillMod(a, ab.id, 0.5) : 1
        switch e {
        case .dmg(let b, let pl):
            damage(a, t, (b + pl * L) * rng.range(0.85, 1.15) * knack, ab.spell ? .spell : .melee, element: ab.element)
        case .dmgVs(let k, let b, let pl):
            if t.kind == k { damage(a, t, (b + pl * L) * rng.range(0.85, 1.15), .spell, element: ab.element) }
        case .shot(let m):
            // A bow needs room: no shooting something that is already in your face.
            let close = a.pos.dist(t.pos) <= meleeRange(a, t) + 1
            if a.rdmg > 0 && close && ab.id == "shoot" { fx.append(.text(a.id, "too close")); return }
            if a.rdmg > 0 && !close && a.ammo > 0 {
                a.ammo -= 1
                if a.ammo == 0 { fx.append(.text(a.id, "out of arrows")) }
                swing(a, t, mult: m * knack, canRiposte: false, ranged: true)
            } else { swing(a, t, mult: m * knack) }
        case .weapon(let m, let backstab):
            // A backstab needs a piercing weapon and the monster's back. Without them it is an ordinary swing.
            var ok = true
            if backstab {
                if !a.pierce && a.isCharacter { ok = false; fx.append(.text(a.id, "needs a piercing weapon")) }
                else if !behind(a, t) { ok = false; fx.append(.text(a.id, "not behind it")) }
                backstabsTried += 1; if ok { backstabsBehind += 1 }
            }
            swing(a, t, mult: ok ? m * knack : 1, floor: backstab && ok ? Double(a.level) : 1)
        case .heal(let b, let pl):
            heal(a, t, (b + pl * L) * rng.range(0.95, 1.05))
        case .healPct(let p):
            heal(a, t, t.effMaxHP * p * knack)
        case .lifetap(let b, let pl):
            let d = damage(a, t, (b + pl * L) * rng.range(0.85, 1.15), .spell, element: ab.element)
            if a.alive { heal(a, a, d) }
        case .status(let k, let dur, let m, let pl):
            guard t.alive else { return }
            if let im = t.tmpl?.immune, im.contains(k) { fx.append(.text(t.id, "immune")); hateFor(ab, a, t); return }
            let mag = m + pl * L
            let dur = !ab.target.hostile && dur >= 60 && !ab.isItem ? dur * (1 + a.buffExtend) : dur
            let fresh = !t.effects.contains { $0.ability == ab.id && $0.kind == k }
            if let old = t.effects.first(where: { $0.ability == ab.id && $0.kind == k }), a.isCharacter {
                let left = old.until - time
                var c = clipped[ab.id] ?? (0, 0, 0)
                c.0 += 1; c.1 = max(c.1, left); c.2 += left / max(1, dur)
                clipped[ab.id] = c
            }
            landed[ab.id, default: 0] += 1
            // Buffs in one stacking group do not add up: a weaker one does not take hold over a stronger.
            if let g = ab.stack {
                func rival(_ e: Status) -> Bool { e.kind == k && e.ability != ab.id && Abilities.all[e.ability]?.stack == g }
                if t.effects.contains(where: { rival($0) && $0.mag > mag }) { return }
                t.effects.removeAll(where: rival)
            }
            t.effects.removeAll { $0.ability == ab.id && $0.kind == k }
            t.effects.append(Status(kind: k, mag: mag, until: time + dur, src: a.id, ability: ab.id))
            switch k {
            case .stun, .mez: interrupt(t); t.moveGoal = nil; if k == .mez && fresh { fx.append(.sound("mez")) }
                // A monster that is stunned or asleep loses its grip: anyone it was holding fast is free to move.
                if isEnemyMob(t) { for o in actors where o.effects.contains(where: { $0.kind == .root && $0.src == t.id }) { o.effects.removeAll { $0.kind == .root && $0.src == t.id } } }
            case .hpBuff: if fresh { t.hp += mag }
            case .fear: t.fearAt = 0; interrupt(t)
            default: break
            }
            if k != .lull && k != .dot || ab.target.hostile && k == .dot { hateFor(ab, a, t) }
        case .taunt:
            guard isEnemyMob(t) else { return }
            // Harder to taunt something above your level.
            if rng.chance(0.85 + skillMod(a, "taunt", 0.5) - 0.05 * Double(max(0, t.level - a.level))) {
                let mx = t.hate.values.max() ?? 0
                // Taunt puts you clear of the top of the list for now. The lead fades with everything
                // else, and a big enough nuke or heal takes the monster straight back.
                t.hate[a.id] = max(t.hate[a.id] ?? 0, mx * Simulation.tauntLead + 10)
                addHate(t, a, 0)
                fx.append(.text(t.id, "taunted"))
            } else { fx.append(.text(t.id, "taunt failed")) }
        case .feign:
            a.autoAttack = false; a.target = nil; a.moveGoal = nil; a.chase = false; a.sitting = false
            if rng.chance((a.character?.cls == .monk ? 0.92 : 0.82) + skillMod(a, "feign", 0.4)) {
                a.feigned = true; a.feignedAt = time
                // Who forgets, and when, goes by distance: the furthest loses interest first and
                // walks home, then the next, and the nearest stands over the body longest. Getting
                // up between two of them leaving is how a camp is split.
                let after = actors.filter { $0.alive && isEnemyMob($0) && $0.hate[a.id] != nil }
                    .sorted { ($0.pos.dist(a.pos), $0.id) > ($1.pos.dist(a.pos), $1.id) }
                for (i, m) in after.enumerated() {
                    // Something well above you, or with a name, is slower to be fooled.
                    let stubborn = min(2, max(1, 1 + 0.08 * Double(m.level - a.level))) * (m.named ? 1.5 : 1)
                    var wait = Simulation.feignFirst + Simulation.feignEach * Double(i)
                    if i == after.count - 1 { wait += Simulation.feignNearest }
                    m.forgetAt[a.id] = time + wait * stubborn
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
            makePet(a, k, level: ab.petLevel)
        case .manaGain(let b, let pl):
            a.mana = min(a.maxMana, a.mana + b + pl * L)
        case .selfDmg(let b, let pl):
            a.hp = max(1, a.hp - (b + pl * L))
        case .dropHate:
            evade(a)
        case .hide:
            hide(a)
        case .sneak:
            sneak(a)
        case .pickPocket:
            pickPocket(a, t)
        }
    }

    func hateFor(_ ab: Ability, _ a: Actor, _ t: Actor) {
        if ab.target.hostile, isEnemyMob(t), team(a) == .party { addHate(t, a, (12 + Double(a.level) * 3) * a.hateMult) }
    }

    func makePet(_ o: Actor, _ kind: String, level: Int? = nil) {
        let (nm, hm, dm, col): (String, Double, Double, UInt32) =
            kind == "animation" ? ("animation", 0.5, 0.5, 0xB0A0E0) : kind == "elemental" ? ("elemental", 0.75, 0.6, 0xC08040) : kind == "spirit" ? ("spirit wolf", 0.5, 0.55, 0xA0C0FF) : ("skeleton", 0.55, 0.6, 0xE0E0D0)
        let p = Actor(id: nextID, name: "\(o.name)'s \(nm)"); nextID += 1
        p.baseTeam = .party; p.owner = o.id
        p.level = max(1, level ?? o.level - 1)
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
            actor(controlled)?.steer = nil
            controlled = id
            if let a = actor(id) { a.pull = .none }
        case .mode(let m):
            mode = m
            if m == .hold {
                camp = (actor(controlled) ?? mainAssist ?? characters.first)?.pos ?? start
                say("Camp set. The party holds here.")
            } else { say("The party follows.") }
        case .run(let on):
            guard on != running else { return }
            if on {
                guard actors.contains(where: { $0.alive && isEnemyMob($0) && !$0.hate.isEmpty }) else { say("Nothing is after you. Leave when you like."); return }
                running = true
                say("Run for the zone line!")
            } else {
                running = false
                for a in actors where a.alive && a.baseTeam == .party { a.moveGoal = nil; a.path = [] }
                say("The party turns and stands.")
            }
        case .engage(let r):
            engageRule = r
            if r == .onCall { assistOverride = nil }
        case .assist(let id):
            assistOverride = id
        case .move(let id, let p):
            guard let a = actor(id), a.alive, map.walk(p) else { return }
            if a.feigned { a.feigned = false }
            if castingSpell(a) { interrupt(a) }
            a.moveGoal = .point(p); a.chase = false; a.path = []; a.queued = nil; a.useGoal = nil
        case .use(let id, let pid):
            guard let a = actor(id) else { return }
            order(a, toUse: pid)
        case .attack(let id, let tid):
            guard let a = actor(id), a.alive, let t = actor(tid), t.alive, hostile(a, t) else { return }
            if a.feigned { a.feigned = false }
            a.target = tid; a.autoAttack = true; a.chase = true; a.queued = nil
            if mode == .follow && engageRule != .onCall { assistOverride = tid }
        case .target(let id, let tid):
            guard let a = actor(id) else { return }
            // A new target picked by the player stops the swinging: stepping through targets with
            // attack on would otherwise send the adventurer running at whatever the step landed on.
            // A script that changes target keeps attacking, and goes after the new one.
            if byPlayer && tid != a.target {
                if a.chase { a.moveGoal = nil; a.path = [] }     // and stops walking at the old one
                a.autoAttack = false; a.chase = false
            }
            a.target = tid
            if a.autoAttack { a.chase = true }
        case .autoAttack(let id):
            // Auto-attack is only ever switched on by the player asking for it.
            guard let a = actor(id), a.alive else { return }
            if a.autoAttack { a.autoAttack = false; a.chase = false; return }
            a.feigned = false; a.sitting = false; a.queued = nil
            a.autoAttack = true; a.chase = true
            if mode == .follow, engageRule != .onCall, let t = actor(a.target), t.alive, hostile(a, t) { assistOverride = t.id }
        case .stop(let id):
            guard let a = actor(id) else { return }
            a.moveGoal = nil; a.autoAttack = false; a.chase = false; a.queued = nil
            interrupt(a)
        case .buffPlan(let id, let abID, let names):
            guard let a = actor(id), var c = a.character else { return }
            var plan = c.buffPlan ?? [:]
            if let n = names, !n.isEmpty { plan[abID] = n } else { plan[abID] = nil }
            c.buffPlan = plan
            a.character = c
        case .steer(let id, let dir):
            guard let a = actor(id), a.alive else { return }
            if let d = dir, d.length > 0.01 {
                // Starting to walk does what a move order does: stands you up, breaks a cast, drops other orders.
                if a.feigned { a.feigned = false }
                if castingSpell(a) { interrupt(a) }
                a.steer = d; a.moveGoal = nil; a.path = []; a.chase = false; a.queued = nil
            } else { a.steer = nil }
        case .macro(let id, let text):
            let lines = Macro(name: "", text: text).lines
            if actor(id) != nil && !lines.isEmpty { macroRuns[id] = MacroRun(lines: lines) }
        case .autoUse(let id, let abID):
            guard let a = actor(id), var c = a.character else { return }
            var list = c.autoUse ?? []
            if let i = list.firstIndex(of: abID) { list.remove(at: i) } else {
                list.append(abID)
                c.scriptOff?.removeAll { $0 == abID }      // asking for it outranks having switched it off
            }
            c.autoUse = list
            a.character = c
        case .tactics(let id, let t):
            guard let a = actor(id), var c = a.character else { return }
            c.tactics = t
            a.character = c
            a.pull = .none
        case .bar(let id, let abID):
            guard let a = actor(id), var c = a.character else { return }
            var pins = c.barPins ?? [:]
            pins[abID] = !c.onBar(abID)
            c.barPins = pins
            a.character = c
        case .scriptOff(let id, let abID):
            guard let a = actor(id), var c = a.character else { return }
            var list = c.scriptOff ?? []
            if let i = list.firstIndex(of: abID) { list.remove(at: i) } else {
                list.append(abID)
                c.autoUse?.removeAll { $0 == abID }
            }
            c.scriptOff = list.isEmpty ? nil : list
            if c.scriptBackup != nil { c.scriptBackup?.removeAll { $0 == abID }; if c.scriptBackup?.isEmpty ?? true { c.scriptBackup = nil } }
            a.character = c
        case .reserve(let id, let pct):
            guard let a = actor(id), var c = a.character else { return }
            c.reserve = pct.map { max(0, min(95, $0)) }
            a.character = c
        case .reserveFlip(let id, let abID):
            guard let a = actor(id), var c = a.character else { return }
            var list = c.reserveFlip ?? []
            if let i = list.firstIndex(of: abID) { list.remove(at: i) } else { list.append(abID) }
            c.reserveFlip = list.isEmpty ? nil : list
            a.character = c
        case .scriptBackup(let id, let abID):
            guard let a = actor(id), var c = a.character else { return }
            var list = c.scriptBackup ?? []
            if let i = list.firstIndex(of: abID) { list.remove(at: i) } else {
                list.append(abID)
                c.scriptOff?.removeAll { $0 == abID }
                if c.scriptOff?.isEmpty ?? false { c.scriptOff = nil }
            }
            c.scriptBackup = list.isEmpty ? nil : list
            a.character = c
        case .rank(let id, let abID, let lvl):
            guard let a = actor(id), var c = a.character else { return }
            c.setRank(abID, lvl)
            a.character = c
        case .sit(let id):
            guard let a = actor(id), a.alive, !a.feigned else { return }
            if a.sitting { a.sitting = false; return }
            interrupt(a)
            a.sitting = true; a.ducking = false; a.moveGoal = nil; a.autoAttack = false; a.chase = false; a.queued = nil
        case .duck(let id):
            guard let a = actor(id), a.alive, !a.feigned else { return }
            if a.ducking { a.ducking = false; return }
            // Ducking is the quick way to abandon a spell: it breaks the cast and drops any cast you had lined up.
            interrupt(a)
            a.ducking = true; a.sitting = false; a.queued = nil
        case .stand(let id):
            actor(id)?.sitting = false; actor(id)?.ducking = false
            if let a = actor(id), a.feigned { a.feigned = false; say("\(a.name) stands up.") }
        case .cast(let id, let abID, let tid):
            guard let a = actor(id), a.alive, let ab = Abilities.all[abID], a.abilities.contains(abID) else { return }
            a.queued = nil
            if ab.spell && a.ducking { say("\(a.name) cannot cast while ducking."); return }
            var t = actor(tid)
            switch ab.target {
            case .enemy, .targetAE:
                if t == nil || !t!.alive || !hostile(a, t!) { t = actor(a.target) }
            case .ally:
                if t == nil || !t!.alive || hostile(a, t!) {
                    // A friendly target you picked (U key, or clicking) wins over guessing.
                    if let cur = actor(a.target), cur.alive, !hostile(a, cur) { t = cur } else {
                    t = ab.isHeal ? actors.filter { $0.alive && team($0) == .party }.min { $0.hpPct < $1.hpPct } : a
                    }
                }
            case .corpse:
                if t == nil || t!.alive { t = actors.first { !$0.alive && $0.isCharacter } }
            default: t = a
            }
            // A bard already singing chains the new song onto the loop; picking one that is in a
            // chain of several takes it back out.
            if isSong(a, ab), let c = a.cast, isSong(a, c.ability), a.melody.isEmpty { a.melody = [(c.ability.id, c.target)] }
            if isSong(a, ab), !a.melody.isEmpty, let t = t, validTarget(a, ab, t) {
                if let i = a.melody.firstIndex(where: { $0.ability == ab.id }) {
                    if a.melody.count > 1 {
                        a.melody.remove(at: i); say("\(a.name) drops \(ab.name) from the melody.")
                        if a.cast?.ability.id == ab.id { a.cast = nil }
                    }
                    return
                }
                if a.melody.count >= 4 { a.melody.removeFirst() }
                a.melody.append((ab.id, t.id))
                a.melodyAt = a.melody.count - 1
                say("\(a.name) adds \(ab.name) to the melody.")
                if a.cast != nil || time < a.gcdAt { return }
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
    public func resultCharacters() -> [Character] { (actors + escaped).compactMap { $0.character } }
}
