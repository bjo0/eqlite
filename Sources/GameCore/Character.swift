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
/// `action` is an ability id, or "@pull" / "@stand".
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
    public static func name(_ id: String) -> String {
        switch id {
        case pull: return "Pull nearest monster to camp"
        case stand: return "Stand up"
        default: return Abilities.all[id]?.name ?? id
        }
    }
}

public func defaultRules(_ c: ClassKind) -> [Rule] {
    switch c {
    case .warrior:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.selfHPBelow, 35, "bulwark"), Rule(.always, 0, "kick")]
    case .cleric:
        return [Rule(.tankHPBelow, 50, "completeheal"), Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 70, "minorheal"),
                Rule(.selfHPBelow, 25, "divineaura"), Rule(.allyDead, 0, "rez"), Rule(.enemyCasting, 0, "holymight"),
                Rule(.allyMissingBuff, 0, "fortitude"), Rule(.selfManaAbove, 75, "smite")]
    case .paladin:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.allyHPBelow, 20, "layhands"), Rule(.enemyCasting, 0, "bash"),
                Rule(.enemyCasting, 0, "holymight"), Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 45, "minorheal"),
                Rule(.allyDead, 0, "rez")]
    case .ranger:
        return [Rule(.enemyFleeing, 0, "snare"), Rule(.allyHPBelow, 35, "minorheal"), Rule(.targetLacksEffect, 0, "snare"),
                Rule(.always, 0, "kick"), Rule(.always, 0, "aimedshot"), Rule(.allyMissingBuff, 0, "sow")]
    case .shadowKnight:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.selfHPBelow, 60, "lifetap"),
                Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "plague"), Rule(.noPet, 0, "skeleton")]
    case .druid:
        return [Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 65, "minorheal"), Rule(.enemyFleeing, 0, "snare"),
                Rule(.adds, 1, "root"), Rule(.targetLacksEffect, 0, "snare"), Rule(.targetLacksEffect, 0, "swarm"),
                Rule(.allyMissingBuff, 0, "sow"), Rule(.selfManaAbove, 60, "lavabolt"), Rule(.selfManaAbove, 60, "burn")]
    case .monk:
        return [Rule(.rememberedByAtMost, 1, Special.stand), Rule(.enemiesOnMe, 2, "feign"), Rule(.selfHPBelow, 40, "mend"),
                Rule(.partyRested, 60, Special.pull), Rule(.enemyCasting, 0, "stunfist"), Rule(.always, 0, "flyingkick")]
    case .bard:
        return [Rule(.adds, 1, "lullaby"), Rule(.allyMissingBuff, 0, "anthem"), Rule(.allyMissingBuff, 0, "cantata"),
                Rule(.allyMissingBuff, 0, "hymn")]
    case .rogue:
        return [Rule(.enemiesOnMe, 1, "evade"), Rule(.always, 0, "backstab"), Rule(.targetLacksEffect, 0, "envenom")]
    case .shaman:
        return [Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 65, "minorheal"), Rule(.targetLacksEffect, 0, "slow"),
                Rule(.targetLacksEffect, 0, "poison"), Rule(.selfManaBelow, 40, "cannibalize"), Rule(.noPet, 0, "spirit"),
                Rule(.allyMissingBuff, 0, "sow"), Rule(.selfManaAbove, 70, "frost")]
    case .necromancer:
        return [Rule(.noPet, 0, "skeleton"), Rule(.selfHPBelow, 50, "lifetap"), Rule(.enemyFleeing, 0, "darksnare"),
                Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "boil"), Rule(.targetLacksEffect, 0, "plague"),
                Rule(.selfManaAbove, 50, "lifetap")]
    case .wizard:
        return [Rule(.selfManaBelow, 20, "harvest"), Rule(.enemyCasting, 0, "concuss"), Rule(.enemiesNearMe, 3, "thunderclap"),
                Rule(.targetHPBelow, 90, "conflag"), Rule(.targetHPBelow, 90, "shock")]
    case .magician:
        return [Rule(.noPet, 0, "elemental"), Rule(.allyMissingBuff, 0, "fireshield"), Rule(.targetHPBelow, 90, "lavabolt"),
                Rule(.targetHPBelow, 90, "burn")]
    case .enchanter:
        return [Rule(.adds, 1, "mez"), Rule(.targetLacksEffect, 0, "languor"), Rule(.allyMissingBuff, 0, "clarity"),
                Rule(.targetLacksEffect, 0, "tash"), Rule(.targetHPBelow, 85, "choke")]
    }
}

// MARK: Persistent character

public struct Character: Codable, Identifiable {
    public var id = UUID()
    public var name: String
    public var race: Race
    public var cls: ClassKind
    public var level = 1
    public var xp = 0.0
    public var base: Stats
    public var unspent = 20
    public var gear: [String: Item] = [:]     // keyed by Slot.rawValue
    public var rules: [Rule]
    public var stance: Stance
    /// Use-based skills, by id. Optional so saves from before skills existed still load.
    public var skills: [String: Double]?

    public static let levelCap = 35

    public init(name: String, race: Race, cls: ClassKind, level: Int = 1) {
        self.name = name; self.race = race; self.cls = cls
        self.level = max(1, min(Character.levelCap, level))
        base = race.info.stats + cls.info.bonus
        unspent = 20 + 5 * (self.level - 1)
        rules = defaultRules(cls)
        stance = cls.info.stance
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
    public var xpToNext: Double { Double(60 * level * level + 40) }

    public var maxHP: Double {
        let i = cls.info
        let g = gear.values.reduce(0) { $0 + $1.hp }
        return (25 + Double(level) * i.hpl * (1 + Double(stats[.sta]) / 150) + g).rounded()
    }
    public var maxMana: Double {
        let i = cls.info
        guard let cs = i.castStat, i.mpl > 0 else { return 0 }
        let g = gear.values.reduce(0) { $0 + $1.mana }
        return ((10 + Double(level) * i.mpl * (1 + Double(stats[cs]) / 150) + g) * race.info.mana).rounded()
    }
    public var ac: Double {
        let g = gear.values.reduce(0) { $0 + $1.ac }
        return (Double(level) * cls.info.acl + Double(stats[.agi]) / 8 + g + race.info.ac).rounded()
    }
    public var weapon: (dmg: Double, delay: Double) {
        if let w = self[.weapon] { return (w.dmg, w.delay) }
        if cls == .monk { return (3 + Double(level) * 0.5, 2.2) }
        return (2, 2.8)
    }
    public var known: [String] { cls.info.abilities.filter { $0.1 <= level }.map { $0.0 } }

    /// Returns true if at least one level was gained.
    public mutating func addXP(_ x: Double) -> Bool {
        guard level < Character.levelCap else { return false }
        xp += x
        var dinged = false
        while xp >= xpToNext && level < Character.levelCap {
            xp -= xpToNext; level += 1; unspent += 5; dinged = true
        }
        if dinged { ensureSkills() }      // newly learned abilities get a starting skill
        return dinged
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

    /// Spends all unspent points sensibly. Used by the test harness and the "auto" button.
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
/// You start alone and earn companions as the world gets more dangerous.
public enum GroupRules {
    /// (level reached, group size)
    public static let tiers: [(level: Int, size: Int)] = [(1, 1), (3, 2), (6, 3), (9, 4), (12, 5), (15, 6)]

    public static func maxGroup(level: Int) -> Int { tiers.last { level >= $0.level }?.size ?? 1 }
    public static func nextTier(after level: Int) -> (level: Int, size: Int)? { tiers.first { $0.level > level } }

    /// Party limit for a scenario. Raids open their full size once you are high enough to enter them.
    public static func cap(for s: Scenario, topLevel: Int) -> Int {
        let g = maxGroup(level: topLevel)
        if s.maxParty > 6 { return topLevel >= s.levels.lowerBound ? s.maxParty : g }
        return min(s.maxParty, g)
    }
}

public struct SaveData: Codable {
    public var roster: [Character] = []
    public var stash: [Item] = []
    public var cleared: [String] = []
    public init() {}
}
