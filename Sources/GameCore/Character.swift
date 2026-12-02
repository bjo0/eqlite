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
    public static func name(_ id: String) -> String {
        switch id {
        case pull: return "Pull nearest monster to camp"
        case stand: return "Stand up"
        case heal: return "Heal as needed (picks who and which spell)"
        case tap: return "Lifetap as needed (when I need the health)"
        default: return Abilities.all[id]?.name ?? id
        }
    }
}

public func defaultRules(_ c: ClassKind) -> [Rule] {
    switch c {
    case .warrior:
        return [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.selfHPBelow, 35, "bulwark"), Rule(.always, 0, "kick")]
    case .cleric:
        return [Rule(.always, 0, Special.heal), Rule(.selfHPBelow, 25, "divineaura"), Rule(.allyDead, 0, "rez"),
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
                Rule(.adds, 1, "root"), Rule(.targetLacksEffect, 0, "snare"), Rule(.targetLacksEffect, 0, "swarm"),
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
        return [Rule(.targetLacksEffect, 0, "slow"), Rule(.always, 0, Special.heal),
                Rule(.targetLacksEffect, 0, "poison"), Rule(.selfManaBelow, 40, "cannibalize"), Rule(.noPet, 0, "spirit"),
                Rule(.allyMissingBuff, 0, "sow"), Rule(.selfManaAbove, 70, "frost")]
    case .necromancer:
        return [Rule(.noPet, 0, "skeleton"), Rule(.always, 0, Special.tap), Rule(.enemyFleeing, 0, "darksnare"),
                Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "boil"), Rule(.targetLacksEffect, 0, "plague")]
    case .wizard:
        return [Rule(.selfManaBelow, 20, "harvest"), Rule(.enemyCasting, 0, "concuss"), Rule(.enemiesNearMe, 3, "thunderclap"),
                Rule(.targetHPBelow, 90, "conflag"), Rule(.targetHPBelow, 90, "shock")]
    case .magician:
        return [Rule(.noPet, 0, "elemental"), Rule(.allyMissingBuff, 0, "fireshield"), Rule(.targetHPBelow, 90, "lavabolt"),
                Rule(.targetHPBelow, 90, "burn")]
    case .enchanter:
        return [Rule(.adds, 1, "mez"), Rule(.targetLacksEffect, 0, "languor"), Rule(.allyMissingBuff, 0, "clarity"),
                Rule(.targetLacksEffect, 0, "tash"),
                Rule(.targetHPBelow, 85, "choke")]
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
    public var race: Race
    public var cls: ClassKind
    public var level = 1
    public var xp = 0.0
    public var base: Stats
    /// Stat points left to place. You get these once, at creation; levels do not add more.
    public var unspent = Character.creationPoints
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
    /// Known spells deliberately left out of the spell slots.
    public var benched: [String]?
    /// How much this character does by itself when you are not driving. Absent means the usual:
    /// the whole script in the group, support only as a helper outside it. Optional for old saves.
    public var tactics: Tactics?
    /// Abilities the script must leave alone. You can still cast them yourself. Optional for old saves.
    public var scriptOff: [String]?

    public static let levelCap = 35
    public static let creationPoints = 20

    public init(name: String, race: Race, cls: ClassKind, level: Int = 1) {
        self.name = name; self.race = race; self.cls = cls
        self.level = max(1, min(Character.levelCap, level))
        base = race.info.stats + cls.info.bonus
        unspent = Character.creationPoints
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
    /// Solo kills of an even-level monster needed for the next level: about 1 at level 1, 4 at 10,
    /// 7 at 20, 13 at 35. Deliberately far gentler than the game this imitates.
    public static func killsPerLevel(_ level: Int) -> Double { 0.8 + 0.35 * Double(level - 1) }
    /// One even-level solo kill is worth 15 x level squared (see Simulation.reward).
    public var xpToNext: Double { (15 * Double(level * level) * Character.killsPerLevel(level)).rounded() }

    public var maxHP: Double {
        let i = cls.info
        let g = gear.values.reduce(0) { $0 + $1.hp }
        return (25 + Double(level) * i.hpl * (1 + Double(stats[.sta]) / 150) + g).rounded()
    }
    public var maxMana: Double {
        let i = cls.info
        guard let cs = i.castStat, i.mpl > 0 else { return 0 }
        let g = gear.values.reduce(0) { $0 + $1.mana }
        // EverQuest's own rule: (casting stat / 5 + 2) mana per level. Hybrids get 70% of it.
        let per = (Double(stats[cs]) / 5 + 2) * (i.mpl >= 10 ? 1 : 0.7)
        return ((Double(level) * per + g) * race.info.mana).rounded()
    }
    public var ac: Double {
        let g = gear.values.reduce(0) { $0 + $1.ac }
        return (Double(level) * cls.info.acl + Double(stats[.agi]) / 8 + g + race.info.ac).rounded()
    }
    public var weapon: (dmg: Double, delay: Double) {
        // Worn haste: only the best item counts, as in EverQuest.
        let h = 1 + (gear.values.compactMap { $0.haste }.max() ?? 0)
        if let w = self[.weapon] { return (w.dmg, w.delay / h) }
        if cls == .monk { return (3 + Double(level) * 0.5, 2.2 / h) }
        return (2, 2.8 / h)
    }
    public func learnedAt(_ id: String) -> Int { cls.info.abilities.first { $0.0 == id }?.1 ?? 1 }

    /// The level an ability is cast as: your own, unless you have turned it down. Never below
    /// the level you learned it at. Effect size and mana cost both follow this.
    public func castLevel(_ id: String) -> Int { min(level, max(learnedAt(id), ranks?[id] ?? level)) }

    public mutating func setRank(_ id: String, _ lvl: Int?) {
        var r = ranks ?? [:]
        if let l = lvl, l < level { r[id] = max(learnedAt(id), l) } else { r[id] = nil }
        ranks = r
    }

    public var known: [String] { cls.info.abilities.filter { $0.1 <= level }.map { $0.0 } }

    /// How many spells can be memorized at once. Skills (kick, taunt, feign death) do not use slots.
    public static let spellSlots = 8

    public var knownSpells: [String] { known.filter { Abilities.all[$0]?.spell ?? false } }

    /// The spells ready to cast. Until you choose otherwise, the ones the character's script uses
    /// come first and the rest fill the remaining slots in the order they were learned.
    public var memorized: [String] {
        let out = Set(benched ?? [])
        let pool = knownSpells.filter { !out.contains($0) }
        guard pool.count > Character.spellSlots else { return pool }
        var keep: [String] = []
        let heals = pool.filter { id in
            guard let ab = Abilities.all[id], !ab.target.hostile else { return false }
            return ab.isHeal || ab.statusKinds.contains(.regen)
        }
        let wanted = rules.flatMap { $0.action == Special.heal ? heals : $0.action == Special.tap ? ["lifetap"] : [$0.action] }
        for id in wanted + pool where pool.contains(id) && !keep.contains(id) && keep.count < Character.spellSlots {
            keep.append(id)
        }
        return pool.filter(keep.contains)
    }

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

    /// What the character can actually use in a zone: every skill, plus the memorized spells.
    public var loadout: [String] {
        let mem = Set(memorized)
        return known.filter { !(Abilities.all[$0]?.spell ?? false) || mem.contains($0) }
    }

    /// Memorize or set aside a spell. Memorizing only works while a slot is free. The first
    /// change makes the current choice explicit, so nothing else shuffles in or out by itself.
    public mutating func setMemorized(_ id: String, _ on: Bool) {
        let mem = memorized
        var b = knownSpells.filter { !mem.contains($0) }
        if on {
            guard mem.count < Character.spellSlots else { return }
            b.removeAll { $0 == id }
        } else if !b.contains(id) { b.append(id) }
        benched = b.isEmpty ? nil : b
    }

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

    /// Points already placed, beyond what race and class give.
    public var placedPoints: Int { base.total - (race.info.stats + cls.info.bonus).total }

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
