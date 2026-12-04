import Foundation

// MARK: Programmable behavior

public enum CondKind: String, Codable, CaseIterable, Identifiable {
    case always, inCombat, outOfCombat
    case selfHPBelow, selfManaBelow, selfManaAbove
    case allyHPBelow, tankHPBelow, allyDead, allyMissingBuff
    case targetLacksEffect, targetHPBelow, targetHPAbove
    case adds, lostAggro, enemiesOnMe, enemiesNearMe, enemyCasting, enemyFleeing
    case noPet, partyRested, rememberedByAtMost
    public var id: String { rawValue }

    public var usesValue: Bool {
        switch self {
        case .selfHPBelow, .selfManaBelow, .selfManaAbove, .allyHPBelow, .tankHPBelow, .targetHPBelow, .targetHPAbove,
             .adds, .enemiesOnMe, .enemiesNearMe, .partyRested, .rememberedByAtMost: return true
        default: return false
        }
    }
    public var isPercent: Bool {
        switch self {
        case .adds, .enemiesOnMe, .enemiesNearMe, .rememberedByAtMost: return false
        default: return usesValue
        }
    }
    public var label: String {
        switch self {
        case .always: return "Always"
        case .inCombat: return "In combat"
        case .outOfCombat: return "Out of combat"
        case .selfHPBelow: return "My HP below %"
        case .selfManaBelow: return "My mana below %"
        case .selfManaAbove: return "My mana above %"
        case .allyHPBelow: return "An ally's HP below % (targets them)"
        case .tankHPBelow: return "Tank's HP below % (targets tank)"
        case .allyDead: return "An ally is dead (targets them)"
        case .allyMissingBuff: return "An ally lacks this buff (long buffs: out of combat)"
        case .targetLacksEffect: return "Assist target lacks this effect"
        case .targetHPBelow: return "Assist target HP below %"
        case .targetHPAbove: return "Assist target HP above %"
        case .adds: return "Loose adds at least N (targets one)"
        case .lostAggro: return "A monster is attacking someone else (targets it)"
        case .enemiesOnMe: return "Monsters attacking me at least N"
        case .enemiesNearMe: return "Monsters within 5 of me at least N"
        case .enemyCasting: return "A monster is casting (targets it)"
        case .enemyFleeing: return "A monster is fleeing (targets it)"
        case .noPet: return "I have no pet"
        case .partyRested: return "Nothing engaged, party mana above %"
        case .rememberedByAtMost: return "Feigned, and at most N monsters would return"
        }
    }
}

/// One line of a character's script: when `cond` holds, do `action`.
/// `action` is an ability id, or "@pull" / "@stand" / "@heal".
public struct Rule: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var cond: CondKind
    public var value: Int
    public var action: String
    public init(_ cond: CondKind, _ value: Int = 0, _ action: String) { self.cond = cond; self.value = value; self.action = action }
}

public enum Special {
    public static let pull = "@pull"
    public static let stand = "@stand"
    /// Heal whoever needs it with the right spell (see SimHealing.swift). The condition is ignored.
    public static let heal = "@heal"
    /// Lifetap when the health is needed (see smartTap in SimHealing.swift). The condition is ignored.
    public static let tap = "@tap"
    /// Put every damage-over-time spell on the group's target (see smartDots in SimAI.swift). The condition is ignored.
    public static let dots = "@dots"
    public static let root = "@root"
    public static func name(_ id: String) -> String {
        switch id {
        case pull: return "Pull nearest monster to camp"
        case stand: return "Stand up"
        case heal: return "Heal as needed (picks who and which spell)"
        case tap: return "Lifetap as needed (when I need the health)"
        case dots: return "Damage over time on the group's target"
        case root: return "Root adds nobody can mesmerize"
        default: return Abilities.all[id]?.name ?? id
        }
    }
}

public func defaultRules(_ c: ClassKind) -> [Rule] {
    switch c {
    case .warrior:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.selfHPBelow, 35, "bulwark"), Rule(.always, 0, "kick")]
    case .cleric:
        return [Rule(.always, 0, Special.heal), Rule(.always, 0, Special.root), Rule(.selfHPBelow, 25, "divineaura"), Rule(.allyDead, 0, "rez"),
                Rule(.allyMissingBuff, 0, "fortitude"), Rule(.enemyCasting, 0, "holymight"), Rule(.selfManaAbove, 75, "smite")]
    case .paladin:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.allyHPBelow, 20, "layhands"), Rule(.enemyCasting, 0, "bash"),
                Rule(.enemyCasting, 0, "holymight"), Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 45, "minorheal"),
                Rule(.allyDead, 0, "rez")]
    case .ranger:
        return [Rule(.enemyFleeing, 0, "snare"), Rule(.allyHPBelow, 35, "minorheal"), Rule(.targetLacksEffect, 0, "snare"),
                Rule(.always, 0, "kick"), Rule(.always, 0, "aimedshot"), Rule(.allyMissingBuff, 0, "sow")]
    case .shadowKnight:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.always, 0, Special.tap),
                Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "plague"), Rule(.noPet, 0, "skeleton")]
    case .druid:
        return [Rule(.always, 0, Special.heal), Rule(.enemyFleeing, 0, "snare"),
                Rule(.always, 0, Special.root), Rule(.targetLacksEffect, 0, "snare"), Rule(.always, 0, Special.dots),
                Rule(.allyMissingBuff, 0, "sow"), Rule(.selfManaAbove, 60, "burn")]
    case .monk:
        return [Rule(.rememberedByAtMost, 1, Special.stand), Rule(.enemiesOnMe, 2, "feign"), Rule(.selfHPBelow, 40, "mend"),
                Rule(.partyRested, 60, Special.pull), Rule(.enemyCasting, 0, "stunfist"), Rule(.always, 0, "flyingkick")]
    case .bard:
        return [Rule(.adds, 1, "lullaby"), Rule(.allyMissingBuff, 0, "anthem"), Rule(.allyMissingBuff, 0, "cantata"),
                Rule(.allyMissingBuff, 0, "hymn")]
    case .rogue:
        return [Rule(.enemiesOnMe, 1, "evade"), Rule(.always, 0, "backstab"), Rule(.targetLacksEffect, 0, "envenom")]
    case .shaman:
        return [Rule(.targetLacksEffect, 0, "slow"), Rule(.always, 0, Special.heal), Rule(.always, 0, Special.root),
                Rule(.always, 0, Special.dots), Rule(.selfManaBelow, 40, "cannibalize"), Rule(.noPet, 0, "spirit"),
                Rule(.allyMissingBuff, 0, "sow"), Rule(.selfManaAbove, 70, "frost")]
    case .necromancer:
        return [Rule(.noPet, 0, "skeleton"), Rule(.always, 0, Special.tap), Rule(.enemyFleeing, 0, "darksnare"),
                Rule(.always, 0, Special.root), Rule(.targetLacksEffect, 0, "darksnare"), Rule(.always, 0, Special.dots),
                Rule(.allyMissingBuff, 0, "shielding"), Rule(.allyMissingBuff, 0, "pethaste"), Rule(.allyHPBelow, 50, "petheal")]
    case .wizard:
        return [Rule(.selfManaBelow, 20, "harvest"), Rule(.always, 0, Special.root), Rule(.enemyCasting, 0, "concuss"), Rule(.enemiesNearMe, 3, "thunderclap"),
                Rule(.allyMissingBuff, 0, "shielding"), Rule(.targetHPBelow, 90, "conflag"), Rule(.targetHPBelow, 90, "shock")]
    case .magician:
        return [Rule(.noPet, 0, "elemental"), Rule(.allyHPBelow, 50, "petheal"), Rule(.allyMissingBuff, 0, "shielding"), Rule(.allyMissingBuff, 0, "fireshield"), Rule(.targetHPBelow, 90, "lavabolt"),
                Rule(.targetHPBelow, 90, "burn")]
    case .enchanter:
        return [Rule(.adds, 1, "mez"), Rule(.always, 0, Special.root), Rule(.targetLacksEffect, 0, "languor"), Rule(.allyMissingBuff, 0, "clarity"), Rule(.allyMissingBuff, 0, "shielding"),
                Rule(.targetLacksEffect, 0, "tash"),
                Rule(.always, 0, Special.dots)]
    }
}

// MARK: Persistent character

/// How much a character does by itself when nobody is driving it.
public enum Tactics: String, Codable, CaseIterable, Identifiable {
    /// The whole script: fight, pull, heal, buff.
    case full
    /// Heals, buffs and cures only. No attacks, no pulling, nothing aimed at a monster.
    case support
    /// Nothing from the script: only the abilities set to auto-repeat and the buffs set to keep up.
    case manual
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .full: return "Full script"
        case .support: return "Support only"
        case .manual: return "Only what I set"
        }
    }
    public var help: String {
        switch self {
        case .full: return "runs the whole script: fights, pulls, heals and buffs"
        case .support: return "heals, buffs and cures; never attacks, pulls or casts on a monster"
        case .manual: return "ignores the script: only auto-repeat abilities and kept-up buffs"
        }
    }
}

public struct Character: Codable, Identifiable {
    public var id = UUID()
    public var name: String
    /// Only in a save from when there were races, until `rebase` has carried it over.
    public var race: Race?
    public var cls: ClassKind
    public var level = 1
    public var xp = 0.0
    public var base: Stats
    /// Creation points not yet in `base`. Always 0 once a character exists: `init` places all of
    /// them (`autoSpend`), and loading an older save places any that were left (to-do 81).
    public var unspent = 0
    public var gear: [String: Item] = [:]     // keyed by Slot.rawValue
    public var rules: [Rule]
    public var stance: Stance
    /// Use-based skills, by id. Optional so saves from before skills existed still load.
    public var skills: [String: Double]?
    /// Abilities deliberately cast below full power: ability id -> the level to cast it as.
    /// Absent means full power, which keeps growing as you level. Optional for old saves.
    public var ranks: [String: Int]?
    /// Abilities set to fire by themselves whenever they are ready, while you are driving. Optional for old saves.
    public var autoUse: [String]?
    /// Player-written hotkeys for this character. Optional for old saves.
    public var macros: [Macro]?
    /// Buffs this character keeps up without being asked: ability id -> who gets it.
    /// "*" means everyone who came along; otherwise character names. Optional for old saves.
    public var buffPlan: [String: [String]]?
    /// Spells and abilities learned out in the world and not yet read about on this adventurer's card (to-do 88).
    public var unread: [String]?
    /// Left over from when spells had to be memorized. Unused; kept so old saves still load.
    public var benched: [String]?
    /// Set once the script has been offered the "@dots" rule, so removing it by hand sticks.
    public var dotsOffered: Bool?
    /// The same for "@root".
    public var rootOffered: Bool?
    /// Abilities moved on to or off the numbered bar by hand: id -> on the bar. Optional for old saves.
    public var barPins: [String: Bool]?
    /// How much this character does by itself when you are not driving. Absent means the usual:
    /// the whole script in the group, support only as a helper outside it. Optional for old saves.
    public var tactics: Tactics?
    /// Abilities the script must leave alone. You can still cast them yourself. Optional for old saves.
    public var scriptOff: [String]?
    /// Abilities this character is only the back-up for: the script leaves them to another member
    /// who has the same spell and can cast it now, and steps in when nobody can. Optional for old saves.
    public var scriptBackup: [String]?
    /// Percent of mana kept back for the spells that matter; lesser spells cast unasked wait until
    /// mana is at or above it. Absent means the usual for the class. Optional for old saves.
    public var reserve: Int?
    /// Abilities whose side of the reserve was switched by hand: damage that may dip into it, or
    /// anything else that must wait for it. Optional for old saves.
    public var reserveFlip: [String]?
    /// Trials this adventurer has won, by scenario id. Optional for old saves.
    public var passed: [String]?

    public static let levelCap = 50
    public static let creationPoints = 20

    public init(name: String, cls: ClassKind, level: Int = 1) {
        self.name = name; self.cls = cls
        self.level = max(1, min(Character.levelCap, level))
        base = cls.start
        unspent = Character.creationPoints
        rules = defaultRules(cls)
        stance = cls.info.stance
        autoSpend()
        var rng = RNG(seed: UInt64(truncatingIfNeeded: name.hashValue))
        let i = cls.info
        equip(Item.make(slot: .weapon, level: 1, rarity: 0, weapon: i.weapons[0], rng: &rng))
        equip(Item.make(slot: .chest, level: 1, rarity: 0, armor: i.armor, rng: &rng))
        ensureSkills()
    }

    public subscript(slot: Slot) -> Item? { gear[slot.rawValue] }

    /// Equips and returns whatever was in the slot.
    @discardableResult public mutating func equip(_ it: Item) -> Item? {
        let old = gear[it.slot.rawValue]
        gear[it.slot.rawValue] = it
        return old
    }

    public var stats: Stats { gear.values.reduce(base) { $0 + $1.stats } }
    /// Solo kills of an even-level monster needed for the next level: about 1 at level 1, 4 at 10,
    /// 7 at 20, 13 at 35, 18 at 50. Deliberately far gentler than the game this imitates.
    public static func killsPerLevel(_ level: Int) -> Double { 0.8 + 0.35 * Double(level - 1) }
    /// One even-level solo kill is worth 15 x level squared (see Simulation.reward).
    public var xpToNext: Double { (15 * Double(level * level) * Character.killsPerLevel(level)).rounded() }

    /// Resist points from everything worn, and the share of a spell of that element they turn aside.
    public func resist(_ e: Element) -> Int { gear.values.reduce(0) { $0 + $1.resist(e) } }
    public static func resistShare(_ points: Int) -> Double { min(0.75, Double(points) / Double(points + 150)) }

    public var maxHP: Double {
        let i = cls.info
        let g = gear.values.reduce(0) { $0 + $1.hp }
        return (25 + Double(level) * i.hpl * (1 + Double(stats[.sta]) / 150) + g).rounded()
    }
    public var maxMana: Double {
        let i = cls.info
        guard let cs = i.castStat, i.mpl > 0 else { return 0 }
        let g = gear.values.reduce(0) { $0 + $1.mana }
        // EverQuest's own rule: (casting stat / 5 + 2) mana per level. Hybrids get 70% of it, and
        // only for the levels from 9 on, where their first spells come.
        let hybrid = i.mpl < 10
        let per = (Double(stats[cs]) / 5 + 2) * (hybrid ? 0.7 : 1)
        return (Double(hybrid ? max(0, level - 8) : level) * per + g).rounded()
    }
    public var ac: Double {
        let g = gear.values.reduce(0) { $0 + $1.ac }
        return (Double(level) * cls.info.acl + Double(stats[.agi]) / 8 + g).rounded()
    }
    public var weapon: (dmg: Double, delay: Double) {
        // Worn haste: only the best item counts, as in EverQuest.
        let h = 1 + (gear.values.compactMap { $0.haste }.max() ?? 0)
        if let w = self[.weapon] { return (w.dmg, w.delay / h) }
        if cls == .monk { return (3 + Double(level) * 0.5, 2.2 / h) }
        return (2, 2.8 / h)
    }
    /// What the gear adds to the abilities: click effects, and Shoot with something in the ranged slot.
    public var itemAbilities: [String] {
        var out = Slot.allCases.compactMap { self[$0]?.click?.id }
        if self[.ranged] != nil { out.append("shoot") }
        return out.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }
    /// Worn spellcasting bonuses: the best of each kind.
    public var focus: (castHaste: Double, buffHaste: Double, buffExtend: Double) {
        var f = (0.0, 0.0, 0.0)
        for it in gear.values {
            switch it.focus {
            case .castHaste(let v): f.0 = max(f.0, v)
            case .buffHaste(let v): f.1 = max(f.1, v)
            case .buffExtend(let v): f.2 = max(f.2, v)
            case nil: break
            }
        }
        return f
    }
    /// Worn bonuses against one enemy, by that enemy's tag: every piece adds, and no more than
    /// three fifths of a blow is ever turned aside.
    public var bane: [String: (deal: Double, take: Double)] {
        var out: [String: (deal: Double, take: Double)] = [:]
        for b in gear.values.compactMap({ $0.bane }) {
            let was = out[b.tag] ?? (0, 0)
            out[b.tag] = (was.deal + b.deal, min(0.6, was.take + b.take))
        }
        return out
    }
    /// The weapon's proc, if this character is high enough for it to work.
    public var proc: Ability? { self[.weapon].flatMap { level >= $0.procLevel ? $0.proc : nil } }
    public func learnedAt(_ id: String) -> Int { cls.info.abilities.first { $0.0 == id }?.1 ?? 1 }

    /// The level an ability is cast as: your own, unless you have turned it down. Never below
    /// the level you learned it at. Effect size and mana cost both follow this.
    public func castLevel(_ id: String) -> Int { min(level, max(learnedAt(id), ranks?[id] ?? level)) }

    public mutating func setRank(_ id: String, _ lvl: Int?) {
        var r = ranks ?? [:]
        if let l = lvl, l < level { r[id] = max(learnedAt(id), l) } else { r[id] = nil }
        ranks = r
    }

    /// Everything learned by this level: the class's original kit first, then the rest, each by level.
    /// Keeping the original kit in front means the number keys stay where they were.
    public var known: [String] {
        let got = cls.info.abilities.filter { $0.1 <= level }.map { $0.0 }
        let core = ClassKind.core[cls] ?? []
        return got.filter(core.contains) + got.filter { !core.contains($0) }
    }

    public var knownSpells: [String] { known.filter { Abilities.all[$0]?.spell ?? false } }


    /// Scripts written before "@heal" existed used one fixed rule per heal spell. For the priest
    /// classes, swap those rules for the single smart one, leaving the rest of the script alone.
    public mutating func upgradeHealScript() {
        guard [.cleric, .druid, .shaman].contains(cls), !rules.contains(where: { $0.action == Special.heal }) else { return }
        func old(_ r: Rule) -> Bool {
            (r.cond == .allyHPBelow || r.cond == .tankHPBelow) && (Abilities.all[r.action]?.isHeal ?? false)
        }
        guard let i = rules.firstIndex(where: old) else { return }
        rules[i] = Rule(.always, 0, Special.heal)
        rules = rules.enumerated().filter { $0.offset == i || !old($0.element) }.map { $0.element }
    }

    /// Scripts written before "@dots" existed had one rule per damage-over-time spell, or none for the
    /// newer ones. Once per character: swap those rules for the single smart one where the first
    /// stood, or add it ahead of the plain damage spells (so after the debuffs).
    public mutating func upgradeDotScript() {
        guard dotsOffered != true else { return }
        dotsOffered = true
        guard [.druid, .shaman, .necromancer, .enchanter].contains(cls), !rules.contains(where: { $0.action == Special.dots }) else { return }
        func old(_ r: Rule) -> Bool { Abilities.all[r.action]?.isDotLine ?? false }
        func nuke(_ r: Rule) -> Bool {
            guard let ab = Abilities.all[r.action], ab.target.hostile, !ab.isDotLine else { return false }
            return ab.effects.allSatisfy { if case .dmg = $0 { return true }; return false }
        }
        if let i = rules.firstIndex(where: old) {
            rules[i] = Rule(.always, 0, Special.dots)
            rules = rules.enumerated().filter { $0.offset == i || !old($0.element) }.map { $0.element }
        } else {
            rules.insert(Rule(.always, 0, Special.dots), at: rules.firstIndex(where: nuke) ?? rules.count)
        }
    }

    /// Once per character: casters with Root get the smart "@root" rule, in place of an old
    /// "adds: root" rule where there was one, otherwise straight after the smart heal (or first).
    public mutating func upgradeRootScript() {
        guard rootOffered != true else { return }
        rootOffered = true
        guard [.cleric, .druid, .shaman, .wizard, .enchanter, .necromancer].contains(cls), !rules.contains(where: { $0.action == Special.root }) else { return }
        if let i = rules.firstIndex(where: { $0.action == "root" && $0.cond == .adds }) {
            rules[i] = Rule(.always, 0, Special.root)
        } else if let h = rules.firstIndex(where: { $0.action == Special.heal }) {
            rules.insert(Rule(.always, 0, Special.root), at: h + 1)
        } else if let m = rules.firstIndex(where: { $0.action == "mez" }) {
            rules.insert(Rule(.always, 0, Special.root), at: m + 1)
        } else {
            rules.insert(Rule(.always, 0, Special.root), at: 0)
        }
    }

    /// Scripts written before "@tap" existed lifetapped on a fixed health or mana threshold.
    /// Swap those rules for the single smart one, leaving the rest of the script alone.
    public mutating func upgradeTapScript() {
        guard !rules.contains(where: { $0.action == Special.tap }) else { return }
        func old(_ r: Rule) -> Bool {
            (r.cond == .selfHPBelow || r.cond == .selfManaAbove) && (Abilities.all[r.action]?.isLifetap ?? false)
        }
        guard let i = rules.firstIndex(where: old) else { return }
        rules[i] = Rule(.always, 0, Special.tap)
        rules = rules.enumerated().filter { $0.offset == i || !old($0.element) }.map { $0.element }
    }

    /// What the character can use in a zone: everything it knows. There are no spell slots.
    public var loadout: [String] { known }

    /// Whether an ability sits on the numbered bar or in the spell menu. Lasting buffs start in the menu.
    public func onBar(_ id: String) -> Bool { barPins?[id] ?? (Abilities.all[id]?.barByDefault ?? true) }

    /// Returns true if at least one level was gained.
    public mutating func addXP(_ x: Double) -> Bool {
        guard level < Character.levelCap else { return false }
        xp += x
        var dinged = false
        while xp >= xpToNext && level < Character.levelCap {
            xp -= xpToNext; level += 1; dinged = true
        }
        if dinged { ensureSkills() }      // newly learned abilities get a starting skill
        return dinged
    }

    /// Points already placed, beyond what the class gives.
    public var placedPoints: Int { base.total - cls.start.total }

    /// Carries over a character saved when its race set its stats: it gets the stats of its class,
    /// and keeps every point that was placed where it was placed.
    public mutating func rebase() {
        guard let r = race else { return }
        let was = r.oldStats + cls.info.bonus
        var now = cls.start
        for s in Stat.allCases { now[s] += max(0, base[s] - was[s]) }
        base = now; race = nil
    }

    /// Fills every slot with plain gear of the given level. Used by the test harness.
    public mutating func outfit(level: Int, rng: inout RNG) {
        let i = cls.info
        equip(Item.make(slot: .weapon, level: level, rarity: 0, weapon: i.weapons[0], rng: &rng))
        for s in [Slot.head, .chest, .arms, .legs, .feet] { equip(Item.make(slot: s, level: level, rarity: 0, armor: i.armor, rng: &rng)) }
        if i.shield || i.mpl >= 10 { equip(Item.make(slot: .offhand, level: level, rarity: 0, caster: !i.shield, rng: &rng)) }
        equip(Item.make(slot: .neck, level: level, rarity: 0, rng: &rng))
        equip(Item.make(slot: .ring, level: level, rarity: 0, rng: &rng))
    }

    /// Places the creation points where the class wants them: a caster's two in three into the stat
    /// its mana comes from and the rest into stamina, anyone else's half into strength and half into
    /// stamina. Done for every character as it is made; the player is never asked (to-do 81).
    public mutating func autoSpend() {
        let i = cls.info
        while unspent > 0 {
            if let cs = i.castStat, i.mpl >= 10 { base[unspent % 3 == 0 ? .sta : cs] += 1 }
            else { base[unspent % 2 == 0 ? .sta : .str] += 1 }
            unspent -= 1
        }
    }
}

/// How many adventurers you may take out, by the level of your highest character.
/// You start alone and earn companions as the world gets more dangerous. Each seat opens when your
/// highest has outrun the level the last one opened at (to-do 57): a newcomer started then could no
/// longer learn beside them under the two-thirds rule, so somebody has to go back for them.
public enum GroupRules {
    /// (level reached, group size)
    public static let tiers: [(level: Int, size: Int)] = [(1, 1), (6, 2), (11, 3), (17, 4), (26, 5), (40, 6)]

    public static func maxGroup(level: Int) -> Int { tiers.last { level >= $0.level }?.size ?? 1 }
    public static func nextTier(after level: Int) -> (level: Int, size: Int)? { tiers.first { $0.level > level } }

    /// Party limit for a scenario. A raid seats its fourteen once you are at its level and the guild has
    /// earned it (`World.raidLock`); until then you may walk in with your group, to read what is at the door.
    public static func cap(for s: Scenario, topLevel: Int, raidOpen: Bool = true) -> Int {
        let g = maxGroup(level: topLevel)
        if s.maxParty > 6 { return raidOpen && topLevel >= s.levels.lowerBound ? s.maxParty : g }
        return min(s.maxParty, g)
    }
}

public struct SaveData: Codable {
    public var roster: [Character] = []
    public var stash: [Item] = []
    public var cleared: [String] = []
    /// Commissions won, by scenario id, and how many times: the rank each is played at next.
    public var ranks: [String: Int]?
    /// The story so far. Optional so that saves from before there was one still load.
    public var story: QuestLog?
    /// Remarks already heard after a fight, by id: none is said twice in a save. Optional for old saves.
    public var remarks: [String]?
    /// Scenarios the guild has set foot in, for the remark on a first visit. Optional for old saves.
    public var visited: [String]?
    /// Trials lost, by scenario id, since each was last won: trying again is what gets praised.
    public var tries: [String: Int]?
    /// How many times each adventurer has gone out to a place that is not a trial, by id, to know
    /// who is usually left at home.
    public var outings: [String: Int]?
    /// Pieces in the stash that have come in and not yet been handed out or put by, oldest first,
    /// by id (to-do 98). Only the Godot game keeps it.
    public var incoming: [UInt64]?
    /// The day (see `Sitting.day`) on which Edda closed the ledger and the town went to sleep
    /// (to-do 95). While it is still that day the game opens on the night screen and nothing can
    /// be played. Only the Godot game keeps it.
    public var asleep: String?
    /// Set when the save is made, by a hidden choice, and never after: this save may wake the
    /// town and play on. For play testing.
    public var mayPass: Bool?
    public init() {}
}
