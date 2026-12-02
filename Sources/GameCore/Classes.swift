import Foundation

public enum Stance: String, Codable, CaseIterable { case melee, ranged }

// MARK: Races

public struct RaceInfo {
    public let name: String
    public let blurb: String
    public let stats: Stats
    public let classes: [ClassKind]
    public var regen = 1.0      // hit point regeneration multiplier
    public var ac = 0.0         // natural armor
    public var xp = 1.0         // experience multiplier
    public var stunResist = 0.0
    public var hate = 1.0       // threat generated multiplier
    public var mana = 1.0
    public var speed = 1.0
}

public enum Race: String, CaseIterable, Codable, Identifiable {
    case human, barbarian, lorekin, woodElf, highElf, darkElf, halfElf, dwarf, halfling, gnome, ogre, troll, saurian
    public var id: String { rawValue }
    public var info: RaceInfo { Race.table[self]! }

    static let table: [Race: RaceInfo] = [
        .human: RaceInfo(name: "Human", blurb: "Average at everything, welcome everywhere. Can be nearly any class.",
                         stats: Stats([75, 75, 75, 75, 75, 75, 75]),
                         classes: [.warrior, .cleric, .paladin, .ranger, .shadowKnight, .druid, .monk, .bard, .rogue, .necromancer, .wizard, .magician, .enchanter]),
        .barbarian: RaceInfo(name: "Barbarian", blurb: "Big northern folk. Strong and tough, not subtle.",
                             stats: Stats([103, 95, 82, 70, 70, 60, 55]), classes: [.warrior, .rogue, .shaman]),
        .lorekin: RaceInfo(name: "Lorekin", blurb: "Scholar-caste humans with towering intellect and frail bodies. +5% mana.",
                           stats: Stats([60, 70, 70, 70, 83, 107, 70]),
                           classes: [.cleric, .paladin, .shadowKnight, .necromancer, .wizard, .magician, .enchanter], mana: 1.05),
        .woodElf: RaceInfo(name: "Wood Elf", blurb: "Quick forest dwellers. +5% run speed.",
                           stats: Stats([65, 65, 95, 80, 80, 75, 75]), classes: [.warrior, .ranger, .druid, .bard, .rogue], speed: 1.05),
        .highElf: RaceInfo(name: "High Elf", blurb: "Graceful, wise and charismatic casters. +5% mana.",
                           stats: Stats([55, 65, 85, 70, 95, 92, 80]), classes: [.cleric, .paladin, .wizard, .magician, .enchanter], mana: 1.05),
        .darkElf: RaceInfo(name: "Dark Elf", blurb: "Cunning and brilliant, disliked by most. Draw 5% less hate.",
                           stats: Stats([60, 65, 90, 75, 83, 99, 60]),
                           classes: [.warrior, .cleric, .shadowKnight, .rogue, .necromancer, .wizard, .magician, .enchanter], hate: 0.95),
        .halfElf: RaceInfo(name: "Half Elf", blurb: "Agile wanderers between two worlds.",
                           stats: Stats([70, 70, 90, 85, 60, 75, 75]), classes: [.warrior, .paladin, .ranger, .druid, .bard, .rogue]),
        .dwarf: RaceInfo(name: "Dwarf", blurb: "Stout and stubborn. +6 natural armor.",
                         stats: Stats([90, 90, 70, 90, 83, 60, 45]), classes: [.warrior, .cleric, .paladin, .rogue], ac: 6),
        .halfling: RaceInfo(name: "Halfling", blurb: "Small, nimble and easy to overlook. Learn 5% faster, draw 10% less hate.",
                            stats: Stats([70, 75, 95, 90, 80, 67, 50]), classes: [.warrior, .cleric, .druid, .ranger, .rogue], xp: 1.05, hate: 0.9),
        .gnome: RaceInfo(name: "Gnome", blurb: "Tinkerers with sharp minds. +3% mana.",
                         stats: Stats([60, 70, 85, 85, 67, 98, 60]),
                         classes: [.warrior, .cleric, .rogue, .necromancer, .wizard, .magician, .enchanter], mana: 1.03),
        .ogre: RaceInfo(name: "Ogre", blurb: "Enormous. Strongest and toughest race, shrugs off most stuns. Slow learners.",
                        stats: Stats([130, 122, 70, 70, 67, 60, 37]), classes: [.warrior, .shadowKnight, .shaman], xp: 0.87, stunResist: 0.75),
        .troll: RaceInfo(name: "Troll", blurb: "Regenerates wounds three times faster. Slow learners.",
                         stats: Stats([108, 109, 83, 75, 60, 52, 40]), classes: [.warrior, .shadowKnight, .shaman], regen: 3, xp: 0.85),
        .saurian: RaceInfo(name: "Saurian", blurb: "Scaled outcasts: regenerate twice as fast, +10 natural armor. Slow learners.",
                           stats: Stats([70, 70, 90, 85, 80, 75, 55]),
                           classes: [.warrior, .shadowKnight, .monk, .shaman, .necromancer], regen: 2, ac: 10, xp: 0.85),
    ]
}

// MARK: Classes

public struct ClassInfo {
    public let name: String
    public let short: String
    public let blurb: String
    public let armor: ArmorType
    public let hpl: Double          // hit points per level
    public let mpl: Double          // mana per level (0 = no mana)
    public let acl: Double          // innate AC per level
    public let castStat: Stat?
    public let melee: Double        // flat melee damage per level
    public let dbl: Double          // double attack chance per level
    public let stance: Stance
    public let tank: Bool
    public let bonus: Stats
    public let weapons: [WeaponKind]
    public let shield: Bool
    public let color: UInt32
    public var abilities: [(String, Int)]   // (ability id, level learned)
}

public enum ClassKind: String, CaseIterable, Codable, Identifiable {
    case warrior, cleric, paladin, ranger, shadowKnight, druid, monk, bard, rogue, shaman, necromancer, wizard, magician, enchanter
    public var id: String { rawValue }
    public var info: ClassInfo { ClassKind.table[self]! }

    /// Spell lines are learned at the level of their first real spell for the class; the levels
    /// written in `raw` only apply to skills and to lines without a ladder.
    static let table: [ClassKind: ClassInfo] = {
        var t = raw
        for (k, var i) in t {
            i.abilities = i.abilities.map { id, lv in (id, Abilities.all[id]?.firstLevel(k) ?? lv) }.sorted { ($0.1, $0.0) < ($1.1, $1.0) }
            t[k] = i
        }
        return t
    }()

    /// Each class's original kit: the abilities listed before the first "armor"-style addition in `raw`.
    static let core: [ClassKind: Set<String>] = {
        let n: [ClassKind: Int] = [.warrior: 5, .cleric: 11, .paladin: 10, .ranger: 10, .shadowKnight: 9, .druid: 12, .monk: 5,
                                   .bard: 7, .rogue: 6, .shaman: 11, .necromancer: 9, .wizard: 9, .magician: 7, .enchanter: 14]
        return raw.mapValues { i in Set(i.abilities.prefix(n[ClassKind.allCases.first { $0.info.name == i.name }!] ?? 0).map { $0.0 }) }
    }()

    static let raw: [ClassKind: ClassInfo] = [
        .warrior: ClassInfo(
            name: "Warrior", short: "WAR",
            blurb: "The tank. Most hit points, best armor, reliable taunt. No magic, no tricks, no versatility: a warrior alone is a slow death, a warrior with a healer is a wall.",
            armor: .plate, hpl: 18, mpl: 0, acl: 4.5, castStat: nil, melee: 0.45, dbl: 0.02, stance: .melee, tank: true,
            bonus: Stats([10, 10, 5, 0, 0, 0, 0]), weapons: [.blade, .blunt, .pierce, .great], shield: true, color: 0xC79C6E,
            abilities: [("taunt", 1), ("kick", 1), ("throw", 1), ("bash", 6), ("bulwark", 15)]),
        .cleric: ClassInfo(
            name: "Cleric", short: "CLR",
            blurb: "The healer. Best heals in the game, culminating in Complete Restoration: a ten second cast that refills anyone. Also resurrection, stuns, and bonus damage to undead.",
            armor: .plate, hpl: 10, mpl: 10, acl: 3, castStat: .wis, melee: 0.15, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 5, 0, 0, 10, 0, 0]), weapons: [.blunt, .staff], shield: true, color: 0xF0F0F0,
            abilities: [("minorheal", 1), ("smite", 1), ("fortitude", 5), ("lull", 8), ("greaterheal", 10), ("holymight", 12),
                        ("rez", 14), ("divineaura", 16), ("completeheal", 20), ("groupheal", 24), ("lingerheal", 26),
                        ("armor", 1), ("wardundead", 4), ("root", 7), ("word", 9), ("symbol", 11), ("piety", 15), ("fear", 21)]),
        .paladin: ClassInfo(
            name: "Paladin", short: "PAL",
            blurb: "Holy knight. A tank with a few cleric spells, stuns for holding aggro, and Lay on Hands: one full heal on a very long timer.",
            armor: .plate, hpl: 15, mpl: 4, acl: 4, castStat: .wis, melee: 0.35, dbl: 0.012, stance: .melee, tank: true,
            bonus: Stats([10, 5, 0, 0, 5, 0, 10]), weapons: [.blade, .blunt, .great], shield: true, color: 0xF58CBA,
            abilities: [("taunt", 1), ("bash", 1), ("layhands", 1), ("minorheal", 6), ("holymight", 9), ("lull", 12), ("root", 15),
                        ("fortitude", 18), ("greaterheal", 22), ("rez", 26),
                        ("smite", 1), ("wardundead", 1), ("armor", 15), ("symbol", 24)]),
        .ranger: ClassInfo(
            name: "Ranger", short: "RNG",
            blurb: "Woodland fighter. Solid melee and archery plus low-level druid magic: snare, root, a small heal. Animals ignore rangers unless provoked.",
            armor: .chain, hpl: 13, mpl: 4, acl: 2.6, castStat: .wis, melee: 0.4, dbl: 0.015, stance: .melee, tank: false,
            bonus: Stats([5, 10, 10, 0, 0, 0, 0]), weapons: [.blade, .blunt, .pierce, .great], shield: false, color: 0xABD473,
            abilities: [("aimedshot", 1), ("kick", 1), ("taunt", 1), ("snare", 4), ("burn", 6), ("minorheal", 8), ("root", 10),
                        ("thorns", 12), ("lull", 14), ("sow", 18),
                        ("swarm", 3), ("skin", 7), ("agility", 12), ("coat", 13), ("storm", 15), ("firearrow", 15), ("selfatk", 17), ("strength", 26)]),
        .shadowKnight: ClassInfo(
            name: "Shadow Knight", short: "SHD",
            blurb: "Dark knight. A tank with necromancer tricks: life taps, fear, snare, later feign death, and Harm Touch: one massive hit on a very long timer.",
            armor: .plate, hpl: 15, mpl: 4, acl: 4, castStat: .int, melee: 0.35, dbl: 0.012, stance: .melee, tank: true,
            bonus: Stats([10, 5, 0, 0, 0, 10, 0]), weapons: [.blade, .blunt, .pierce, .great], shield: true, color: 0x9E4B4B,
            abilities: [("taunt", 1), ("bash", 1), ("harmtouch", 1), ("lifetap", 5), ("fear", 8), ("plague", 10), ("darksnare", 12),
                        ("feign", 24), ("skeleton", 20),
                        ("blight", 1), ("selfatk", 16), ("venom", 18), ("wardundead", 18), ("boil", 28), ("pethaste", 29), ("selfrune", 31)]),
        .druid: ClassInfo(
            name: "Druid", short: "DRU",
            blurb: "Nature priest. Snare, root, damage over time, decent heals, run speed, thorns, evacuation. Animals ignore druids unless provoked, and can be charmed.",
            armor: .leather, hpl: 9, mpl: 10, acl: 1.8, castStat: .wis, melee: 0.12, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 10, 0, 0, 10, 0, 0]), weapons: [.blunt, .staff], shield: false, color: 0xFF7D0A,
            abilities: [("burn", 1), ("minorheal", 1), ("snare", 2), ("thorns", 5), ("root", 6), ("swarm", 8), ("sow", 9), ("lull", 10),
                        ("charmanimal", 12), ("greaterheal", 16), ("regrowth", 18), ("evac", 22),
                        ("skin", 1), ("whirl", 3), ("lingerheal", 4), ("storm", 4), ("selfatk", 6), ("strength", 7), ("coat", 7), ("groupskin", 9),
                        ("pethaste", 18), ("word", 21), ("immolate", 25)]),
        .monk: ClassInfo(
            name: "Monk", short: "MNK",
            blurb: "The puller. Top melee damage with bare fists, and Feign Death: drop to the floor and monsters lose interest, the furthest first and the nearest last. Stand up between two of them leaving: that is how you split a camp.",
            armor: .leather, hpl: 13, mpl: 0, acl: 3.5, castStat: nil, melee: 0.5, dbl: 0.022, stance: .melee, tank: false,
            bonus: Stats([5, 5, 10, 10, 0, 0, 0]), weapons: [.fist, .blunt, .staff], shield: false, color: 0x00FF96,
            abilities: [("feign", 1), ("throw", 1), ("flyingkick", 1), ("mend", 5), ("stunfist", 10)]),
        .bard: ClassInfo(
            name: "Bard", short: "BRD",
            blurb: "Jack of all trades. Songs cost no mana but last only seconds, so a bard is always weaving several: haste, regeneration, mana, speed, lullabies, snares.",
            armor: .plate, hpl: 12, mpl: 0, acl: 3, castStat: nil, melee: 0.3, dbl: 0.008, stance: .melee, tank: false,
            bonus: Stats([5, 0, 0, 10, 0, 0, 10]), weapons: [.blade, .blunt, .pierce], shield: true, color: 0xC8A2FF,
            abilities: [("anthem", 1), ("hymn", 4), ("march", 5), ("chant", 8), ("lullaby", 10), ("largo", 12), ("cantata", 15),
                        ("battle", 1), ("binding", 20), ("psalm", 25)]),
        .rogue: ClassInfo(
            name: "Rogue", short: "ROG",
            blurb: "Backstabber. Enormous damage from behind a monster with a piercing weapon. Evade sheds hate when it turns round, and Hide with Sneak walks past monsters unseen.",
            armor: .chain, hpl: 12, mpl: 0, acl: 2.6, castStat: nil, melee: 0.45, dbl: 0.018, stance: .melee, tank: false,
            bonus: Stats([0, 0, 10, 10, 0, 0, 0]), weapons: [.pierce, .blade, .blunt], shield: false, color: 0xFFF569,
            abilities: [("backstab", 1), ("throw", 1), ("sneak", 1), ("hide", 3), ("pickpocket", 6), ("evade", 8), ("envenom", 12), ("disarm", 14), ("doubt", 18)]),
        .shaman: ClassInfo(
            name: "Shaman", short: "SHM",
            blurb: "Tribal priest. Slows monster attacks dramatically, which is worth more than any heal. Also heals, poisons, buffs, and trades its own health for mana.",
            armor: .chain, hpl: 10, mpl: 10, acl: 2.2, castStat: .wis, melee: 0.2, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 5, 0, 0, 10, 0, 5]), weapons: [.blunt, .staff, .pierce], shield: true, color: 0x2459FF,
            abilities: [("frost", 1), ("minorheal", 1), ("poison", 4), ("root", 6), ("slow", 8), ("sow", 9), ("regrowth", 12),
                        ("cannibalize", 23), ("greaterheal", 18), ("quicken", 20), ("spirit", 24),
                        ("skin", 1), ("strength", 1), ("dexterity", 1), ("armor", 3), ("agility", 3), ("stamina", 6), ("malaise", 18),
                        ("affliction", 19), ("charmanimal", 25), ("blight", 34)]),
        .necromancer: ClassInfo(
            name: "Necromancer", short: "NEC",
            blurb: "Master of slow death. Stacks damage over time, drains life, fears, snares, commands a skeleton, and can feign death.",
            armor: .cloth, hpl: 7, mpl: 10.5, acl: 1, castStat: .int, melee: 0.08, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 0, 0, 10, 0, 10, 0]), weapons: [.pierce, .staff, .blunt], shield: false, color: 0x8A7BA8,
            abilities: [("lifetap", 1), ("plague", 1), ("skeleton", 4), ("fear", 5), ("darksnare", 7), ("boil", 10), ("pact", 12),
                        ("feign", 16), ("charmundead", 18),
                        ("shielding", 1), ("selfatk", 3), ("venom", 4), ("wardundead", 6), ("petheal", 7), ("leech", 9), ("pethaste", 11),
                        ("selfrune", 14), ("fireshield", 15), ("armor", 16), ("word", 20), ("divineaura", 20), ("blight", 21), ("mez", 22), ("root", 34)]),
        .wizard: ClassInfo(
            name: "Wizard", short: "WIZ",
            blurb: "Pure burst damage. The biggest nukes, area spells, a stun, root, and evacuation. Runs out of mana fast and dies faster if it steals aggro.",
            armor: .cloth, hpl: 7, mpl: 11, acl: 1, castStat: .int, melee: 0.08, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 10, 0, 0, 0, 10, 0]), weapons: [.staff, .pierce, .blunt], shield: false, color: 0x69CCF0,
            abilities: [("shock", 1), ("root", 4), ("thunderclap", 5), ("conflag", 8), ("concuss", 10), ("pillar", 12), ("snare", 16),
                        ("evac", 18), ("harvest", 20),
                        ("shielding", 1), ("fireshield", 2), ("selfrune", 13), ("whirl", 17)]),
        .magician: ClassInfo(
            name: "Magician", short: "MAG",
            blurb: "Summoner. A sturdy elemental pet does half the work; fire bolts, damage shields and pet haste do the rest.",
            armor: .cloth, hpl: 7, mpl: 10.5, acl: 1, castStat: .int, melee: 0.08, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 10, 0, 0, 0, 10, 0]), weapons: [.staff, .pierce, .blunt], shield: false, color: 0xE06030,
            abilities: [("elemental", 1), ("burn", 1), ("fireshield", 5), ("burnout", 8), ("lavabolt", 10), ("bladerain", 12), ("malaise", 16),
                        ("shielding", 1), ("thunderclap", 1), ("petheal", 7)]),
        .enchanter: ClassInfo(
            name: "Enchanter", short: "ENC",
            blurb: "Crowd control. Mesmerize takes extra monsters out of the fight until someone hits them. Also stuns, lull, slow, haste, mana regeneration, and charm: any monster can be your pet, until it isn't.",
            armor: .cloth, hpl: 7, mpl: 10.5, acl: 1, castStat: .int, melee: 0.08, dbl: 0, stance: .ranged, tank: false,
            bonus: Stats([0, 0, 0, 0, 0, 10, 10]), weapons: [.staff, .pierce, .blunt], shield: false, color: 0xB070E0,
            abilities: [("animation", 1), ("mez", 1), ("choke", 2), ("dazzle", 3), ("lull", 4), ("tash", 5), ("root", 6), ("languor", 9), ("quicken", 10),
                        ("charm", 12), ("clarity", 14), ("blur", 16), ("rune", 18), ("aemez", 22),
                        ("shielding", 1), ("strength", 1), ("armor", 3), ("whirl", 7), ("fear", 16), ("fireshield", 25)]),
    ]
}
