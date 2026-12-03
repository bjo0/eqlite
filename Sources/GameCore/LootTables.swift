import Foundation

/// Loot tables taken from the real game. Each kind of monster here stands in for one or more
/// EverQuest monsters and drops what they drop, with their stats and drop chances.
///
/// Source: EverQuest Legends wiki (eqlwiki.com) monster pages for Crushbone, Upper and Lower Guk,
/// Solusek's Eye and Nagafen's Lair, read 2026-12-01. Item names here are our own; `from` is the
/// source item. See "Loot tables" in docs/formulas-and-status.md for the rules of the conversion.
public struct LootItem {
    public let id: String, name: String, from: String
    public let slot: Slot
    public var ac = 0.0, hp = 0.0, mana = 0.0, haste = 0.0
    public var stats = Stats()
    public var classes: [ClassKind]?
    public var weapon: WeaponKind?
    public var dmg = 0.0, delay = 0.0     // as in the source: delay in tenths of a second
    public var caster = false, rare = false
    /// Ability ids from Loot.effects: a spell the weapon casts on a hit now and then (from
    /// `procLevel` up), and one the wearer can cast from the item.
    public var proc: String?, procLevel = 1, click: String?
    /// A standing bonus to the wearer's spellcasting.
    public var focus: Focus?
    /// A bonus that only counts against one enemy (see `Bane`).
    public var bane: Bane?

    /// Plain weapons of the source game, in damage per second, by kind. Unique weapons keep their
    /// advantage over these when converted to this game's damage scale.
    static let plainDps: [WeaponKind: Double] = [.blade: 2.14, .blunt: 2.0, .pierce: 1.75, .great: 3.04, .staff: 2.6, .fist: 2.0]
    /// The same for bows: the source's plain bow, and what a plain bow of a level does here.
    static let plainBowDps = 1.5
    static func bowDps(_ level: Int) -> Double { (3 + Double(level) * 0.55) * 1.3 / 3.5 }

    public func make(level: Int, rng: inout RNG) -> Item {
        var it = Item(id: rng.next(), name: name, slot: slot, level: max(1, level), rarity: rare ? 2 : 1)
        it.ac = ac; it.hp = hp; it.mana = mana; it.stats = stats; it.classes = classes; it.fixed = true
        if haste > 0 { it.haste = haste }
        if slot == .offhand { it.casterOffhand = caster }
        if let k = weapon, slot == .weapon {
            let (_, dl, mul) = Item.weaponTable[k]!
            let ours = (3 + Double(level) * 0.55) * mul / dl
            // Up to level 10 the plain weapons of the source are rusty and bronze, a quarter weaker.
            let theirs = LootItem.plainDps[k]! * (level <= 10 ? 0.75 : 1)
            it.weapon = k; it.delay = delay / 10; it.dmg = max(1, (dmg * ours / theirs).rounded())
        }
        if slot == .ranged {
            it.delay = delay / 10; it.dmg = max(1, (dmg * LootItem.bowDps(level) / LootItem.plainBowDps).rounded())
        }
        return it
    }
}

/// Worn bonuses to spellcasting. Only the best of each kind counts.
/// Gear made against one enemy: while fighting that enemy and its own, the wearer deals this much
/// more damage (their pets too) and takes this much less. Pieces add up. Worth nothing anywhere else.
public struct Bane {
    public let tag: String      // the scenario whose monsters it is made against
    public let deal: Double, take: Double
    public var label: String {
        "against \(World.scenario(tag)?.name ?? tag): \(Int((deal * 100).rounded()))% more damage dealt, \(Int((take * 100).rounded()))% less taken"
    }
}

public enum Focus {
    case castHaste(Double)     // spells of two seconds or more are cast this much faster
    case buffHaste(Double)     // lasting beneficial spells are cast this much faster
    case buffExtend(Double)    // lasting beneficial spells last this much longer
    public var label: String {
        switch self {
        case .castHaste(let v): return "spells of 2s or more cast \(Int(v * 100))% faster"
        case .buffHaste(let v): return "buffs cast \(Int(v * 100))% faster"
        case .buffExtend(let v): return "buffs last \(Int(v * 100))% longer"
        }
    }
}

public struct LootRoll {
    public let chance: Double
    public let picks: [(String, Double)]   // item id (or Loot.plain) and weight
    public let count: Int
}

public enum Loot {
    /// Stands for the plain gear common monsters carry (rusty and bronze weapons, cloth, netted,
    /// mesh and raw-hide armor): a common item from the generator at the monster's level.
    public static let plain = "@plain"
    /// Many source items come from a rare monster that sometimes appears in place of a common one.
    /// Here the common monster carries that table, at this chance of it having been the rare one.
    public static let rareSpawn = 0.10

    static let noCasters = "-NEC WIZ MAG ENC"
    static let casters = "NEC WIZ MAG ENC", priests = "CLR DRU BRD SHM", robed = "CLR DRU BRD SHM NEC WIZ MAG ENC"
    static let archers = "WAR PAL RNG SHD ROG"
    static let heavy = "WAR CLR PAL SHD BRD", blades = "WAR PAL RNG SHD BRD ROG"

    static func classes(_ s: String) -> [ClassKind]? {
        if s == "ALL" { return nil }
        let neg = s.hasPrefix("-")
        let names = Set((neg ? String(s.dropFirst()) : s).split(separator: " ").map(String.init))
        return ClassKind.allCases.filter { names.contains($0.info.short) != neg }
    }

    static func I(_ id: String, _ name: String, _ from: String, _ slot: Slot, ac: Double = 0, hp: Double = 0, mana: Double = 0,
                          haste: Double = 0, _ st: [Stat: Int] = [:], cls: String = "ALL", w: (WeaponKind, Double, Double)? = nil,
                          caster: Bool = false, rare: Bool = false, proc: String? = nil, at: Int = 1, click: String? = nil,
                          bow: (Double, Double)? = nil, focus: Focus? = nil) -> LootItem {
        var it = LootItem(id: id, name: name, from: from, slot: slot)
        it.ac = ac; it.hp = hp; it.mana = mana; it.haste = haste; it.classes = classes(cls); it.caster = caster; it.rare = rare
        for (k, v) in st { it.stats[k] = v }
        if let w = w { it.weapon = w.0; it.dmg = w.1; it.delay = w.2 }
        if let b = bow { it.dmg = b.0; it.delay = b.1 }
        it.focus = focus
        it.proc = proc.map { "i." + $0 }; it.procLevel = at; it.click = click.map { "i." + $0 }
        return it
    }

    public static let items: [String: LootItem] = Dictionary(uniqueKeysWithValues: (list + epicList + World.trialRewards + World.seatRewards + World.commissionGear).map { ($0.id, $0) })
    public static let byName: [String: LootItem] = Dictionary((list + epicList + World.trialRewards + World.seatRewards + World.commissionGear).map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })

    /// The element each table item resists: that of the first place whose monsters drop it. The
    /// hill's orcs curse and frighten (magic), the mire rots (disease), the deep burns (fire).
    /// These are ours: the source items' own resist numbers were not looked up.
    public static let dropElement: [String: Element] = {
        var d: [String: Element] = [:]
        for (zone, el) in [("tuskhold", Element.magic), ("mirefang", .disease), ("emberdeep", .fire), ("rimefall", .cold), ("sallowmere", .poison), ("wyrmspine", .magic)] {
            guard let z = World.zones.first(where: { $0.id == zone }) else { continue }
            for key in Set(z.scenarios.flatMap { $0.templates.keys }).sorted() {
                for r in tables[key] ?? [] { for (id, _) in r.picks where id != plain && d[id] == nil { d[id] = el } }
            }
        }
        return d
    }()

    /// The spells items cast: weapon procs and click effects. Ids start "i." (see Ability.isItem).
    /// Numbers are the source spell's; damage over time is per second, as everywhere here.
    public static let effects: [Ability] = {
        var l: [Ability] = []
        func E(_ id: String, _ name: String, cast: Double = 0, cd: Double = 0, tgt: TargetKind = .enemy, _ fx: [Effect], _ desc: String) {
            l.append(Ability(id: "i." + id, name: name, mana: 0, mpl: 0, cast: cast, cd: cd, range: 12, target: tgt,
                             radius: 0, spell: true, effects: fx, desc: desc))
        }
        func E(pbae id: String, _ name: String, radius: Double, _ fx: [Effect], _ desc: String) {
            l.append(Ability(id: "i." + id, name: name, mana: 0, mpl: 0, cast: 0, cd: 0, range: 12, target: .pbae,
                             radius: radius, spell: true, effects: fx, desc: desc))
        }
        // Weapon procs.
        E("dismiss", "Banish the Dead", [.dmgVs(.undead, 150, 0)], "150 damage to the undead; nothing to anything else.")                       // Dismiss Undead
        E("sapstr", "Sap Strength", [.st(.atk, 180, -0.08)], "The monster hits 8% less hard for three minutes.")                                // Steal Strength
        E("frenzy", "Headsman's Frenzy", tgt: .me, [.st(.haste, 18, 0.2)], "You attack 20% faster for 18 seconds.")                             // Haste
        E("mirebite", "Mire's Bite", [.dmg(75, 0), .st(.stun, 1)], "75 damage and a moment's stun, which breaks a spell being cast.")          // Ykesha
        E("engulf", "Engulfing Dark", [.st(.snare, 60, 0.4), .st(.dot, 60, 1.83)], "Snares by 40% and deals 11 damage every six seconds for a minute.")   // Engulfing Darkness
        E("shatter", "Glass Shatter", [.dmg(30, 0), .st(.acBuff, 60, -6)], "30 damage and 6 less armor for a minute.")                         // Obsidian Shatter
        E("feedback", "Chaotic Feedback", [.dmg(45, 0), .st(.stun, 1)], "45 damage and a moment's stun.")                                      // Chaotic Feedback
        E(pbae: "wordpain", "Word of Agony", radius: 5, [.dmg(26, 0)], "26 damage to every monster near you.")                                 // Word of Pain
        E(pbae: "wordshadow", "Word of Dusk", radius: 5, [.dmg(55, 0)], "55 damage to every monster near you.")                                // Word of Shadow
        E("unsummon", "Banish the Summoned", [.dmgVs(.summoned, 235, 0)], "235 damage to summoned creatures; nothing to anything else.")       // Dismiss Summoned
        E(pbae: "quake", "Earth Shudder", radius: 6, [.dmg(230, 0)], "230 damage to every monster near you.")                                  // Earthquake
        E("unravel", "Greater Unravelling", [.st(.vuln, 660, 0.25)], "The monster resists spells 25% less for eleven minutes.")                // Tashania
        E("scourge", "Scourge", [.dmg(58, 0), .st(.dot, 72, 16.3)], "58 damage, then 98 every six seconds for 72 seconds.")                    // Scourge
        // The Wyrmspine's weapons (to-do 20). Ours, not the source's.
        E("rimebite", "Rimebite", [.dmg(180, 0), .st(.slow, 30, 0.2)], "180 damage, and the monster attacks 20% slower for half a minute.")
        E("fenvenom", "Fen Venom", [.dmg(60, 0), .st(.dot, 36, 22)], "60 damage, then 132 every six seconds for 36 seconds.")
        E("soulfeast", "Soul Feast", [.lifetap(190, 0)], "Takes 190 health from the monster and gives it to you.")
        // The duos' and trios' gear (Trials.swift). Ours.
        E("gormhunger", "Gorm's Hunger", [.lifetap(220, 0)], "Takes 220 health from the monster and gives it to you.")
        E("jarlrime", "Jarl's Rime", [.dmg(220, 0), .st(.slow, 30, 0.15)], "220 damage, and the monster attacks 15% slower for half a minute.")
        E("oathfire", "Oath-Fire", [.dmg(90, 0), .dmgVs(.undead, 320, 0)], "90 damage, and 320 more to the undead.")
        E("slagburn", "Slag Burn", [.dmg(120, 0), .st(.dot, 30, 15)], "120 damage, then 90 every six seconds for half a minute.")
        E("forgeheart", "Forge-Heart", [.dmg(260, 0)], "260 damage.")
        E("thornlash", "Thornlash", [.dmg(180, 0), .st(.snare, 30, 0.4)], "180 damage, and the monster is snared by 40% for half a minute.")
        E("thaneward", "Thane's Ward", cd: 600, tgt: .me, [.st(.rune, 5400, 300)], "Absorbs the next 300 damage you take. Ten minute cooldown.")
        E("lamplight", "Verger's Light", cast: 2, cd: 90, tgt: .ally, [.heal(800, 0)], "Heals 800. A minute and a half to come ready again.")
        E("briarguard", "Briar Guard", cast: 2.5, cd: 0, tgt: .ally, [.st(.ds, 600, 32)], "Anything that hits the target takes 32 damage, for ten minutes.")
        // The commissions' gear (Trials.swift). Ours.
        E("unbroken", "Unbroken", cd: 300, tgt: .me, [.st(.rune, 5400, 700)], "Absorbs the next 700 damage you take. Five minute cooldown.")
        E("stillmind", "Still Mind", cast: 1.5, cd: 60, [.st(.mez, 30)], "Puts the monster to sleep for half a minute, if it can sleep. A minute to come ready again.")
        E("tolling", "The Tolling", cd: 300, tgt: .me, [.st(.rune, 5400, 500)], "Absorbs the next 500 damage you take. Five minute cooldown.")
        E("longwinter", "Long Winter", cast: 1.5, cd: 40, [.dmg(150, 0), .st(.dot, 36, 30)], "150 damage, then 180 every six seconds for 36 seconds. Forty seconds to come ready again.")
        E("drovehorn", "The Drove-Mother's Call", cd: 90, tgt: .group, [.st(.castHaste, 60, 0.25)], "The party's spells of three seconds or more are cast 25% faster for a minute. A minute and a half to come ready again.")
        E("tallystrike", "Tally-Strike", [.dmg(240, 0)], "240 damage.")
        E("coalfist", "Coal-Fist", cd: 120, tgt: .me, [.st(.atk, 45, 0.3)], "You hit 30% harder for 45 seconds. Two minutes to come ready again.")
        E("raiserbane", "Raiser's Bane", [.dmg(120, 0), .dmgVs(.undead, 300, 0)], "120 damage, and 300 more to the undead.")
        E("kingsrest", "King's Rest", cd: 120, tgt: .group, [.st(.rune, 5400, 400)], "Absorbs the next 400 damage each of the party takes. Two minutes to come ready again.")
        E("hroddthirst", "Hrodd's Thirst", [.lifetap(280, 0)], "Takes 280 health from the monster and gives it to you.")
        E("twoshields", "Second Shield", cast: 1, cd: 75, [.st(.atk, 60, -0.15)], "The monster hits 15% less hard for a minute. Seventy-five seconds to come ready again.")
        E("bramblecrown", "Bramble-Crown's Draw", cd: 120, tgt: .me, [.st(.atk, 45, 0.3)], "You hit 30% harder for 45 seconds. Two minutes to come ready again.")
        E("secondwatch", "The Second Watch", cast: 2, cd: 90, tgt: .group, [.st(.regen, 60, 25)], "The party regains 25 health a second for a minute. A minute and a half to come ready again.")
        E("leashrot", "Leash-Rot", cast: 1.5, cd: 40, [.st(.dot, 48, 45)], "270 damage every six seconds for 48 seconds. Forty seconds to come ready again.")
        E("breakerfire", "Breaker's Fire", [.dmg(300, 0)], "300 damage.")
        E("smokefire", "Smoke-Father's Fire", cast: 1.5, cd: 30, [.dmg(650, 0)], "650 damage. Half a minute to come ready again.")
        E("glassfall", "Glassfall", cast: 2, cd: 45, [.dmg(900, 0)], "900 damage. Forty-five seconds to come ready again.")
        E("watchfulbite", "The Lord's Bite", [.dmg(260, 0)], "260 damage.")
        E("slabshadow", "Slab-King's Shadow", cd: 120, tgt: .me, [.st(.haste, 45, 0.3)], "You attack 30% faster for 45 seconds. Two minutes to come ready again.")
        // Click effects.
        E("ward", "Wyrmscale Ward", cd: 600, tgt: .me, [.st(.rune, 5400, 350)], "Absorbs the next 350 damage you take. Ten minute cooldown.")  // Rune IV
        return l
    }()

    public static let list: [LootItem] = [
        // ---- Tuskhold (Crushbone)
        I("belt", "Tuskhold Belt", "Crushbone Belt", .waist, ac: 1, cls: "WAR SHD ROG SHM"),
        I("pads", "Tuskhold Shoulderpads", "Crushbone Shoulderpads", .shoulders, ac: 1, cls: noCasters),
        I("armband", "Fang-Studded Armband", "Armband of Serrated Teeth", .arms, [.str: 1, .sta: 2, .dex: 1], cls: noCasters),
        I("stick", "Whittled Walking Stick", "Carved Walking Stick", .weapon, mana: 5, [.str: 1, .wis: 1], w: (.blunt, 6, 25)),
        I("stiletto", "Rib Stiletto", "Rib-bone Stiletto", .weapon, [.str: 1, .agi: 1, .dex: 1], cls: "WAR PAL RNG SHD MNK BRD ROG NEC WIZ MAG ENC", w: (.pierce, 4, 18)),
        I("splint", "Barbed Splintmail", "Spiky Splintmail", .chest, ac: 12, hp: 15, [.sta: 5], cls: "WAR RNG SHD SHM", rare: true),
        I("whip", "Slaver's Whip", "Leather Whip", .weapon, cls: blades, w: (.blade, 5, 30)),
        I("earring", "Brass Ear Hoop", "Brass Earring", .ear, ac: 2),
        I("shield", "Polished Brass Shield", "Shiny Brass Shield", .offhand, ac: 10, cls: "WAR CLR PAL RNG SHD DRU BRD ROG SHM"),
        I("grimoire", "Cadet's Primer", "Crushbone Cadet's Grimoire", .offhand, mana: 5, [.int: 2, .wis: 2], cls: casters, caster: true, rare: true),
        I("bracers", "Battle Bracers", "Bracers of Battle", .wrist, ac: 3, [.str: 1, .dex: 3], cls: noCasters),
        I("shirt", "Filthy Padded Shirt", "Disgusting Padded Shirt", .chest, ac: 12, hp: 9, [.wis: 2], cls: noCasters),
        I("mask", "Mouldering Wood Mask", "Rotting Faydark Mask", .face, ac: 5, hp: 5, mana: 5, [.sta: 2]),
        I("daxe", "Hill-Dwarf Axe", "Dwarven Axe", .weapon, cls: blades, w: (.blade, 6, 26)),
        I("d2axe", "Hill-Dwarf Great Axe", "Dwarven Two-Handed Axe", .weapon, cls: blades, w: (.great, 14, 43)),
        I("tapestry", "Torn Tapestry", "Torn Elvish Tapestry", .back, ac: 6, [.cha: 4]),
        I("bandolier", "Tooth Bandolier", "Bandolier of Teeth", .shoulders, hp: 10, [.str: 1]),
        I("tunic", "Stoutfolk Ringmail Tunic", "Dwarven Ringmail Tunic", .chest, ac: 12, cls: "WAR CLR PAL RNG SHD BRD ROG"),
        I("crown", "Warlord's Crown", "Crown of Crush", .head, ac: 10, [.str: 5], cls: "WAR CLR PAL RNG SHD BRD ROG SHM", rare: true),
        I("dirk", "Envoy's Dirk", "Dragoon Dirk", .weapon, [.dex: 2], cls: "WAR RNG SHD BRD ROG NEC WIZ MAG ENC", w: (.pierce, 6, 23), rare: true),
        I("shoes", "Scout's Soft Shoes", "Wood Elf Scout Shoes", .feet, ac: 2, [.agi: 2, .dex: 1], cls: "RNG DRU MNK ROG SHM NEC WIZ MAG ENC"),

        I("longbow", "Weathered Greenwood Longbow", "Deteriorated Ancient Faydark Longbow", .ranged, hp: 5, mana: 5, cls: archers, bow: (14, 55)),

        // ---- Mirefang Ruins (Upper and Lower Guk)
        I("fork", "Etched Bone Fork", "Runed Bone Fork", .ranged, cls: "WAR RNG SHD BRD ROG", bow: (5, 29)),
        I("chshield", "Carapace Shield", "Chitin Shell Shield", .offhand, ac: 15, cls: "WAR CLR PAL RNG SHD DRU BRD ROG SHM"),
        I("charmor", "Carapace Armor", "Chitin Shell Armor", .chest, ac: 17, rare: true),
        I("goldring", "Gold Ring", "Gold Ring", .ring, ac: 1),
        I("reed", "Rush-Woven Ring", "Reed Ring", .ring, hp: 10, [.dex: 2]),
        I("moss", "Mossy Mask", "Moss Mask", .face, ac: 2),
        I("elfgloves", "Soft-Hide Gloves", "Elf-Hide Gloves", .hands, ac: 4, [.dex: 5, .agi: 5], cls: "BRD ROG"),
        I("trollbelt", "Thick-Hide Belt", "Troll-hide Belt", .waist, ac: 5, [.str: 5, .sta: 5], cls: "BRD ROG", rare: true),
        I("sbracer", "Silvered Bracer", "Silver-Plated Bracer", .wrist, ac: 7, cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("ghoulbane", "Gravebane", "Ghoulbane", .weapon, cls: "PAL", w: (.blade, 15, 34), rare: true, proc: "dismiss", at: 20),
        I("gsleeves", "Mirescale Sleeves", "Gatorscale Sleeves", .arms, ac: 6, hp: 15, [.int: 4]),
        I("glegs", "Mirescale Leggings", "Gatorscale Leggings", .legs, ac: 7, hp: 15, [.wis: 4]),
        I("shingaunt", "Knight's Gauntlets", "Shin Gauntlets", .hands, ac: 7, cls: heavy),
        I("shingreaves", "Knight's Greaves", "Shin Greaves", .legs, ac: 10, cls: heavy),
        I("mtunic", "Rune-Etched Tunic", "Mithril-Runed Tunic", .chest, ac: 10, [.sta: 3, .wis: 5], cls: noCasters, rare: true),
        I("falchion", "Etched Falchion", "Runed Falchion", .weapon, cls: "WAR PAL RNG SHD DRU BRD ROG", w: (.blade, 11, 34)),
        I("tiara", "Court Tiara", "Platinum Tiara", .head, ac: 3, hp: 35, mana: 50, cls: robed, rare: true, focus: .buffHaste(0.30)),
        I("tome", "Silver-Clasped Tome", "Black Tome with Silver Runes", .offhand, mana: 30, [.int: 4], cls: casters, caster: true),
        I("shroud", "Pale Shroud", "Shimmering White Shroud", .back, ac: 5, mana: 20, cls: priests, rare: true),
        I("totem", "Silver Frog Totem", "Mithril Frog Totem", .offhand, mana: 35, [.agi: 5], cls: priests, caster: true),
        I("gilded", "Gilded Mantle", "Gilded Cloth", .shoulders, ac: 3, [.str: 5, .agi: 9], cls: robed),
        I("necklace", "White Gold Chain", "White Gold Necklace", .neck, [.cha: 5], rare: true),
        I("fcrown", "Crown of the Drowned Court", "Crown of the Froglok Kings", .head, ac: 12, rare: true),
        I("dgaunt", "Dusk-Mail Gauntlets", "Dark Mail Gauntlets", .hands, ac: 10, mana: 50, [.dex: 5], cls: blades),
        I("brig", "Studded Brigandine", "Brigandine Tunic", .chest, ac: 17, [.str: 7, .sta: 4], cls: "WAR CLR PAL RNG SHD BRD ROG SHM", rare: true),
        I("moonring", "Moon Opal Ring", "Moonstone Ring", .ring, mana: 30, [.str: 3]),
        I("sash", "Rippling Black Sash", "Flowing Black Silk Sash", .waist, haste: 0.21, rare: true),
        I("cinch", "Knotted Cinch Cord", "Braided Cinch Cord", .waist, ac: 2, hp: 8, [.int: 4], cls: casters),
        I("cowl", "Sigil Cowl", "Runed Cowl", .head, ac: 2, [.wis: 5, .int: 9], cls: "BRD NEC WIZ MAG ENC", rare: true),
        I("bcape", "Stitched Black Mantle", "Embroidered Black Cape", .shoulders, ac: 4, hp: 15, mana: 20, cls: robed),
        I("bsleeves", "Stitched Black Sleeves", "Embroidered Black Sleeves", .arms, ac: 4, hp: 10, mana: 25, cls: robed, rare: true),
        I("epaulets", "Blacksteel Epaulets", "Adamantite Epaulets", .shoulders, ac: 9, [.wis: 7], cls: heavy),
        I("reaver", "Night Reaver", "Dark Reaver", .weapon, cls: "SHD", w: (.great, 20, 42), rare: true, proc: "sapstr", at: 30),
        I("hood", "Headsman's Hood", "Executioners Hood", .head, ac: 5, [.str: 4, .dex: 9], cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("exaxe", "Headsman's Axe", "Executioner's Axe", .weapon, cls: "WAR", w: (.great, 25, 50), rare: true, proc: "frenzy", at: 30),
        I("emace", "Lacquered Black Mace", "Enameled Black Mace", .weapon, cls: noCasters, w: (.blunt, 8, 28)),
        I("echest", "Lacquered Black Chestplate", "Enameled Black Chestplate", .chest, ac: 25, cls: heavy, rare: true),
        I("barbute", "Skull-Faced Helm", "Skull-shaped Barbute", .head, ac: 13, hp: 35, cls: heavy),
        I("ssoy", "Shortsword of the Mire", "Short Sword of the Ykesha", .weapon, cls: blades, w: (.blade, 9, 24), rare: true, proc: "mirebite", at: 37),
        I("robes", "Gleaming Robes", "Shining Metallic Robes", .chest, ac: 10, [.int: 9], cls: casters, rare: true, focus: .castHaste(0.15)),
        I("sleggings", "Silverthread Leggings", "Silversilk Leggings", .legs, ac: 4, hp: 12, [.agi: 4], cls: robed),
        I("guise", "Trickster's Guise", "Guise of the Deceiver", .face, ac: 4, [.cha: 13], cls: "BRD ROG"),
        I("bonedirk", "Sawtooth Bone Dirk", "Serrated Bone Dirk", .weapon, cls: "ROG", w: (.pierce, 8, 27), rare: true, proc: "engulf", at: 27),

        // ---- Emberdeep (Solusek's Eye and Nagafen's Lair)
        I("boulder", "Hurling Stone", "Throwing Boulder", .ranged, cls: "WAR SHD ROG", bow: (18, 35)),
        I("eyepatch", "Blue-Stone Eyepatch", "Turquoise Eyepatch", .face, ac: 2, [.sta: 2, .cha: 2, .int: 2]),
        I("obring", "Volcanic Glass Ring", "Obsidian Ring", .ring, ac: 3, hp: 10, [.dex: 3]),
        I("impgloves", "Sprite-Skin Gloves", "Impskin Gloves", .hands, ac: 2, mana: 10, [.int: 5], rare: true),
        I("stoneband", "Emberstone Band", "Glowing Stone Band", .ring, ac: 2),
        I("dtotem", "Wyrm Totem", "Platinum Dragon Totem", .offhand, hp: 30, mana: 50, cls: priests, caster: true, rare: true),
        I("cboots", "Scorched Boots", "Charred Boots", .feet, ac: 6, [.agi: 3], cls: heavy),
        I("cgaunt", "Scorched Gauntlets", "Charred Gauntlets", .hands, ac: 7, [.dex: 3, .int: 5], cls: heavy, rare: true),
        I("ftunic", "Overseer's Tunic", "Foreman's Tunic", .chest, ac: 10, [.str: 3, .wis: 3], cls: noCasters),
        I("scim", "Volcanic Glass Scimitar", "Obsidian Scimitar", .weapon, [.agi: 6], cls: "WAR PAL RNG SHD DRU BRD ROG", w: (.blade, 7, 27), rare: true),
        I("scepter", "Cinder Scepter", "Scepter of Flame", .weapon, mana: 15, cls: noCasters, w: (.blunt, 7, 29)),
        I("lordring", "Ring of the Goblin King", "Ring of Goblin Lords", .ring, ac: 4, [.str: 3, .int: 3]),
        I("flamberge", "Volcanic Glass Flamberge", "Obsidian Flamberge", .weapon, cls: "WAR PAL SHD", w: (.great, 20, 50), rare: true, proc: "shatter", at: 17),
        I("parmband", "Pale Gold Armband", "Platinum Armband", .arms, [.str: 3, .wis: 3]),
        I("vambraces", "Giantforged Vambraces", "Mithril Vambraces", .arms, ac: 14, [.str: 7], cls: blades, rare: true),
        I("greaves", "Giantforged Greaves", "Mithril Greaves", .legs, ac: 14, [.str: 7], cls: blades, rare: true),
        I("jade", "Jade Ring", "Jade Ring", .ring, ac: 1),
        I("pendant", "Lava-Rune Pendant", "Runed Lava Pendant", .neck, ac: 5, [.str: 6], rare: true),
        I("kboots", "Hound-Hide Boots", "Kobold-Hide Boots", .feet, ac: 5, hp: 10, [.agi: 3]),
        I("shard", "Volcanic Glass Shard", "Obsidian Shard", .weapon, cls: "-CLR PAL DRU MNK SHM", w: (.pierce, 6, 25), rare: true, proc: "shatter", at: 16),
        I("dbelt", "Emberscale Belt", "Drakescale Belt", .waist, ac: 5, [.dex: 3], rare: true),
        I("hoop", "Volcanic Bead Hoop", "Obsidian Bead Hoop", .ear, ac: 2, [.int: 3, .agi: 3]),
        I("torque", "Burnished Torque", "Polished Mithril Torque", .neck, ac: 7, [.wis: 13, .int: 13], cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("tcrown", "Forgemaster's Crown", "Crown of King Tranix", .head, ac: 13, [.cha: 15], rare: true),
        I("rsword", "Razing Greatsword", "Razing Sword of Skarlon", .weapon, cls: "WAR PAL SHD", w: (.great, 25, 40), rare: true),
        I("pmask", "Burnished Mask", "Polished Mithril Mask", .face, ac: 5, [.wis: 7, .int: 7]),
        I("crystal", "Channelling Crystal", "Rokyls Channelling Crystal", .offhand, ac: 10, hp: 50, mana: 50, cls: "BRD NEC WIZ MAG ENC", caster: true, rare: true, focus: .buffExtend(0.15)),
        I("amring", "Amethyst Signet", "Djarns Amethyst Ring", .ring, hp: 80, [.agi: 9], rare: true, focus: .castHaste(0.15)),
        I("eboots", "Gilded Flame Boots", "Golden Efreeti Boots", .feet, ac: 5, [.wis: 9, .int: 9], focus: .buffHaste(0.30)),
        I("mbreast", "Giantforged Breastplate", "Mithril Breastplate", .chest, ac: 17, hp: 30, [.agi: 15], cls: "WAR CLR PAL RNG SHD BRD ROG", rare: true),
        I("pauldrons", "Zealot's Pauldrons", "Carnal Pauldrons", .shoulders, ac: 9, mana: 15, [.dex: 7], cls: heavy),
        I("wstaff", "Writhing Staff", "Staff of Writhing", .weapon, [.cha: -9], cls: "BRD NEC WIZ MAG ENC", w: (.blunt, 9, 33), proc: "feedback", at: 28),
        I("hamulet", "Stone Heart Amulet", "Petrified Erudite Heart Amulet", .neck, ac: 2, mana: 15, [.int: 5], cls: "BRD NEC WIZ MAG ENC", rare: true),
        I("painb", "Agonizer", "Painbringer", .weapon, cls: "WAR", w: (.blade, 7, 23), rare: true, proc: "wordpain", at: 17),
        I("ushield", "Horned Shield", "Shield of the Slain Unicorn", .offhand, ac: 9, cls: "WAR"),
        I("rbracer", "Rune-Etched Bracer", "Runed Mithril Bracer", .wrist, ac: 4, [.str: 3, .wis: 5]),
        I("ripper", "Flesh-Render", "Fleshripper", .weapon, cls: "WAR SHD", w: (.great, 20, 42), rare: true, proc: "wordshadow", at: 35),
        I("bulwark", "Wyrmscale Bulwark", "Bladestopper", .offhand, ac: 25, hp: 50, [.sta: 15], cls: "WAR CLR PAL RNG SHD BRD ROG SHM", rare: true, click: "ward"),
        I("cloak", "Cloak of Embers", "Cloak of Flames", .back, ac: 10, hp: 50, haste: 0.36, [.agi: 9, .dex: 9], rare: true),
        I("gfm", "Gauntlets of the Ember Wyrm", "Gauntlets of Fiery Might", .hands, ac: 10, [.str: 7, .sta: 7, .dex: 7], cls: "WAR PAL RNG SHD MNK BRD ROG", rare: true),
        I("kosh", "Gilded Fang", "Gold Plated Koshigatana", .weapon, cls: "WAR RNG SHD BRD ROG NEC WIZ MAG ENC", w: (.pierce, 9, 25), rare: true, proc: "unsummon", at: 30),
        I("crook", "Elder's Crook", "Hierophant's Crook", .weapon, [.str: 9, .wis: 9, .dex: 9], cls: "DRU", w: (.staff, 20, 44), rare: true, proc: "quake", at: 30),
        I("orb", "Orb of the Wyrm", "Orb of Tishan", .weapon, mana: 35, [.str: 9, .sta: 9], cls: "BRD NEC WIZ MAG ENC", w: (.blunt, 7, 25), rare: true, proc: "unravel", at: 40),
        I("blight", "Scourge Hammer", "Blight, Hammer of the Scourge", .weapon, [.sta: 9, .wis: 9, .int: 9], cls: "SHM", w: (.staff, 23, 47), rare: true, proc: "scourge", at: 30),
        // Earned in the story (Story.swift): quest rewards and what puzzles guard.
        I("q.buckler", "Lamplighter's Buckler", "quest", .offhand, ac: 4, hp: 5),
        I("q.boots", "Rourke's Running Boots", "quest", .feet, ac: 3, [.agi: 3, .sta: 2]),
        I("q.tamring", "Honest Factor's Signet", "quest", .ring, hp: 10, [.cha: 3]),
        I("q.hallring", "Lamplighter's Band", "quest", .ring, hp: 10, [.sta: 2]),
        I("q.kragcloak", "Warlord's Tally Cloak", "quest", .back, ac: 5, [.str: 3, .sta: 3], rare: true),
        I("q.pendant", "Tidewarden's Pendant", "quest", .neck, hp: 15, mana: 15, [.wis: 4, .int: 4], rare: true),
        I("q.charm", "Ferryman's Reed Charm", "quest", .ear, hp: 15, [.agi: 2]),
        I("q.sash", "Petitioner's Sash", "quest", .waist, ac: 6, hp: 20, [.str: 3, .dex: 3], rare: true),
        I("q.sealring", "Regent's Mourning Ring", "quest", .ring, hp: 25, mana: 25, [.sta: 4], rare: true),
        I("q.idol", "The Unsung Idol", "quest", .offhand, mana: 40, [.int: 6, .wis: 6], caster: true, rare: true),
        I("q.chainlink", "Wyrmchain Link", "quest", .neck, ac: 8, hp: 40, [.str: 4, .sta: 6], rare: true),
        I("q.bell", "Clapper of the Tithe Bell", "quest", .weapon, hp: 30, [.str: 6, .sta: 6], w: (.blunt, 12, 30), rare: true),
        I("q.mantle", "Marrane Mantle", "quest", .shoulders, ac: 9, hp: 35, mana: 35, rare: true),
        I("q.wardcloak", "Woodward's Green Cloak", "quest", .back, ac: 6, hp: 20, [.agi: 4, .dex: 3]),
        I("q.lamppin", "Guildmistress's Lamp Pin", "quest", .neck, hp: 25, [.sta: 4, .cha: 3]),
        I("q.scale", "Vaskyr's Shed Scale", "quest", .offhand, ac: 14, hp: 60, [.sta: 8], rare: true),
        I("q.factorchain", "First Factor's Chain", "quest", .neck, ac: 6, hp: 50, mana: 50, [.cha: 8], rare: true),
        I("q.hitch", "The Left-Hand Hitch", "quest", .ear, hp: 40, mana: 60, [.int: 6, .wis: 6], rare: true),
        I("q.lamp", "The Lamp over the Door", "quest", .offhand, hp: 50, mana: 50, [.wis: 5, .int: 5, .sta: 5], rare: true),
        I("q.openlink", "A Filing from the Open Link", "quest", .ring, ac: 8, hp: 90, mana: 90, [.sta: 9, .wis: 7, .int: 7], rare: true),
    ]

    static func R(_ chance: Double, _ picks: [(String, Double)], count: Int = 1) -> LootRoll { LootRoll(chance: chance, picks: picks, count: count) }
    static func P(_ chance: Double) -> LootRoll { R(chance, [(plain, 1)]) }
    static let rs = rareSpawn

    /// Keyed by monster template. The comment names the source monsters.
    public static let tables: [String: [LootRoll]] = baseTables.merging(epicTables) { a, _ in a }
    static let baseTables: [String: [LootRoll]] = [
        // ---- Tuskhold. Animals carry only pelts in the source, which have no use here.
        "wolf": [], "snake": [], "gwolf": [], "bear": [],
        "pawn": [P(0.25), R(0.10, [("belt", 1)])],                                       // orc pawn
        "grunt": [P(0.25), R(0.10, [("belt", 1)])],
        "rukk": [P(0.5), R(0.5, [("armband", 1), ("stick", 1)]), R(0.10, [("longbow", 1)])],                        // orc scoutsman, Chokehold
        "legion": [P(0.25), R(0.23, [("pads", 1)]), R(rs * 0.25, [("bracers", 1)]), R(rs * 0.25, [("longbow", 1)])],     // orc legionnaire; orc warlord
        "oleg": [P(0.25), R(0.23, [("pads", 1)]), R(rs * 0.25, [("bracers", 1)]), R(rs * 0.25, [("longbow", 1)])],
        "cent": [P(0.25), R(0.20, [("belt", 1)]), R(rs, [("bracers", 1), ("pads", 1)])], // orc centurion; orc warden
        "ocent": [P(0.25), R(0.20, [("belt", 1)]), R(rs, [("bracers", 1), ("pads", 1)])],
        "oshm": [P(0.25), R(0.20, [("belt", 1)])],                                       // orc oracle
        "oshm2": [P(0.25), R(0.20, [("belt", 1)]), R(rs, [("shirt", 1), ("mask", 1)])],  // orc oracle; The Prophet
        "vorg": [R(0.25, [("whip", 1), ("earring", 1)]), R(0.75, [("shield", 4), ("grimoire", 1)]),   // orc taskmaster, orc trainer
                 R(0.5, [("stiletto", 1), ("splint", 1)])],                                          // Bloodgurgler
        "oguard": [P(0.35), R(rs, [("daxe", 1), ("d2axe", 1), ("tapestry", 1), ("bandolier", 1)])],   // royal guard; Lord Darish
        "krag": [R(0.9, [("tunic", 3), ("crown", 1)]), R(0.25, [("bracers", 1)]),                     // Emperor Crush, orc warlord
                 R(0.6, [("dirk", 1), ("shoes", 1)])],                                               // Ambassador D'Vinn

        // ---- Mirefang Ruins
        "forager": [P(0.25), R(rs * 0.2, [("reed", 1)]), R(rs * 0.25, [("fork", 1)])],                                 // froglok gaz warrior; realist
        "fwar": [P(0.25), R(rs * 0.2, [("reed", 1)]), R(rs * 0.25, [("fork", 1)])],     // froglok gaz squire
        "mystic": [P(0.25), R(rs * 0.25, [("moss", 1)])],                                 // froglok nokta shaman; idealist
        "leech": [R(rs, [("chshield", 5), ("goldring", 3), ("charmor", 2)])],             // giant heart spider
        "sentinel": [P(0.25), R(rs, [("elfgloves", 6), ("trollbelt", 1)])],               // froglok sentinel; the froglok warden
        "oorb": [P(0.5), R(0.85, [("sbracer", 4), ("ghoulbane", 1)])],                    // the froglok shin lord
        "knight": [P(0.25), R(0.045, [("shingaunt", 1), ("shingreaves", 1)]), R(rs, [("falchion", 3), ("mtunic", 1)])],   // shin knight; crusader
        "arcanist": [P(0.2), R(rs, [("tome", 3), ("tiara", 1)])],                         // froglok tactician
        "elder": [P(0.2), R(rs, [("totem", 3), ("shroud", 1)])],                          // froglok herbalist
        "cguard": [P(0.25), R(rs, [("gilded", 17), ("necklace", 3)])],                    // froglok noble
        "crawler": [R(rs, [("gsleeves", 1), ("glegs", 1)])],                              // ancient crocodile
        "uggul": [R(0.6, [("fcrown", 1)]),                                                // the froglok king and his court
                  R(1, [("falchion", 3), ("mtunic", 1), ("tome", 3), ("tiara", 1), ("totem", 3), ("shroud", 1), ("gilded", 3), ("necklace", 1)])],
        "skel": [P(0.2), R(rs, [("dgaunt", 3), ("brig", 1)])],                            // ghoul sentinel
        "ghoul": [P(0.2), R(rs, [("moonring", 3), ("sash", 1)])],                         // frenzied ghoul
        "shade": [P(0.2), R(rs, [("cinch", 3), ("cowl", 1), ("bcape", 3), ("bsleeves", 1)])],             // ghoul sage, ghoul ritualist
        "bknight": [P(0.2), R(rs, [("epaulets", 3), ("reaver", 1), ("hood", 3), ("exaxe", 1), ("emace", 3), ("echest", 1)])],  // cavalier, executioner, savant
        "lord": [R(1, [("barbute", 3), ("ssoy", 1)]), R(1, [("sleggings", 3), ("robes", 1)]),              // the ghoul lord, the ghoul arch magi
                 R(0.5, [("guise", 4), ("bonedirk", 1)])],                                               // ghoul assassin

        // ---- Emberdeep
        "gob": [P(0.2), R(0.25, [("goldring", 1)]), R(rs * 0.225, [("eyepatch", 1)])],    // inferno goblin; torturer
        "flame": [P(0.2), R(rs, [("obring", 3), ("impgloves", 1)])],                      // inferno goblin wizard; Kindle
        "witch": [P(0.2), R(rs * 0.75, [("stoneband", 6), ("dtotem", 1)])],               // inferno goblin shaman; goblin high shaman
        "brute": [P(0.2), R(rs, [("cboots", 3), ("cgaunt", 1), ("ftunic", 3), ("scim", 1)])],   // inferno goblin captain, flame goblin foreman
        "beetle": [],                                                                     // lava beetle
        "skrit": [R(0.67, [("scepter", 1), ("lordring", 1)]), R(1, [("cboots", 3), ("cgaunt", 1), ("ftunic", 3), ("scim", 1)]),   // Solusek goblin king
                  R(0.5, [("parmband", 3), ("flamberge", 1)])],                           // reckless efreeti
        "giant": [P(0.2), R(0.17, [("vambraces", 1), ("greaves", 1)]), R(0.2, [("boulder", 1)])],                   // fire giant warrior
        "smelter": [P(0.2), R(0.17, [("vambraces", 1), ("greaves", 1)]), R(0.08, [("boulder", 1)])],                 // fire giant wizard
        "sprite": [R(0.06, [("jade", 1)]), R(rs * 0.3, [("pendant", 1)])],                // imp protector; lava elemental
        "hound": [R(rs, [("kboots", 6), ("shard", 2), ("hoop", 3), ("dbelt", 1)])],       // kobold predator, Singe
        "brann": [R(0.85, [("torque", 3), ("tcrown", 1)]),                                // King Tranix
                  R(1, [("vambraces", 1), ("greaves", 1), ("rsword", 1), ("pmask", 3), ("crystal", 1)])],   // Warlord Skarlon, Magus Rokyl
        "drake": [R(rs, [("eboots", 3), ("amring", 1)])],                                 // Efreeti Lord Djarn
        "zealot": [P(0.2), R(rs, [("pauldrons", 7), ("mbreast", 3), ("wstaff", 3), ("hamulet", 1)])],       // kobold priest, kobold noble
        "wguard": [P(0.2), R(rs, [("ushield", 3), ("painb", 1), ("rbracer", 2), ("ripper", 2)])],           // kobold champion, kobold king
        "vaskyr": [R(1, [("bulwark", 1), ("cloak", 1), ("gfm", 1), ("kosh", 1), ("crook", 1), ("orb", 1), ("blight", 1)], count: 3)],   // Lord Nagafen
    ]

    // MARK: Plain gear
    // What common monsters carry, with the source's names, armor and damage/delay. Three tiers by
    // the monster's level: rusty and cloth up to 10, bronze and netted to 19, fine steel and banded above.
    // These are ordinary items: the usual armor and weapon rules decide who can use them.

    static let plainWeapons: [[(String, WeaponKind, Double, Double)]] = [
        [("Rusty Dagger", .pierce, 3, 24), ("Rusty Short Sword", .blade, 4, 28), ("Rusty Long Sword", .blade, 5, 35), ("Rusty Broad Sword", .blade, 5, 36),
         ("Rusty Mace", .blunt, 5, 38), ("Rusty Axe", .blade, 5, 36), ("Rusty Two Handed Sword", .great, 9, 50), ("Rusty Battle Axe", .blade, 6, 42),
         ("Rusty Two Handed Battle Axe", .great, 9, 49), ("Rusty Scimitar", .blade, 5, 35), ("Rusty Rapier", .pierce, 4, 31), ("Rusty Spear", .pierce, 5, 38),
         ("Rusty Warhammer", .blunt, 4, 30), ("Rusty Morning Star", .blunt, 6, 44), ("Rusty Flail", .blunt, 5, 37), ("Rusty Halberd", .great, 10, 56),
         ("Rusty Bastard Sword", .blade, 6, 42), ("Rusty Shortened Spear", .pierce, 4, 32), ("Rusty Two Handed Hammer", .staff, 7, 45)],
        [("Bronze Dagger", .pierce, 3, 22), ("Bronze Short Sword", .blade, 4, 27), ("Bronze Long Sword", .blade, 5, 32), ("Bronze Broad Sword", .blade, 5, 32),
         ("Bronze Mace", .blunt, 6, 38), ("Bronze Axe", .blade, 5, 33), ("Bronze Two Handed Sword", .great, 9, 47), ("Bronze Battle Axe", .blade, 6, 37),
         ("Bronze Two Handed Battle Axe", .great, 9, 46), ("Bronze Scimitar", .blade, 5, 32), ("Bronze Rapier", .pierce, 4, 28), ("Bronze Spear", .pierce, 5, 32),
         ("Bronze Warhammer", .blunt, 5, 33), ("Bronze Morning Star", .blunt, 7, 43), ("Bronze Flail", .blunt, 6, 37), ("Bronze Halberd", .great, 10, 52),
         ("Bronze Bastard Sword", .blade, 7, 42), ("Bronze Shortened Spear", .pierce, 5, 34), ("Bronze Two Handed Hammer", .staff, 8, 45), ("Bronze Main Gauche", .pierce, 3, 23)],
        [("Fine Steel Dagger", .pierce, 3, 19), ("Fine Steel Short Sword", .blade, 4, 23), ("Fine Steel Long Sword", .blade, 6, 28),
         ("Fine Steel Two Handed Sword", .great, 12, 43), ("Fine Steel Scimitar", .blade, 5, 24), ("Fine Steel Rapier", .pierce, 5, 23),
         ("Fine Steel Spear", .pierce, 6, 27), ("Fine Steel Warhammer", .blunt, 6, 30), ("Fine Steel Morning Star", .blunt, 8, 38), ("Fine Steel Great Staff", .staff, 9, 36)],
    ]
    /// The source's plain weapons of each tier against its fine steel, which `LootItem.plainDps` describes.
    static let plainTier = [0.75, 0.78, 1.0]
    static let plainBows: [[(String, Double, Double)]] = [
        [("Hunting Bow", 5, 43), ("Short Bow", 6, 40)], [("Short Bow", 6, 40), ("Longbow", 8, 51)], [("Longbow", 8, 51)],
    ]
    static let armorSlots: [Slot] = [.head, .face, .neck, .shoulders, .chest, .back, .arms, .wrist, .hands, .waist, .legs, .feet]
    /// Set name, the armor type it counts as here, armor by slot (0 = no such piece), piece names.
    static let plainArmor: [[(String, ArmorType, [Double], [String])]] = [
        [("Cloth", .cloth, [2, 1, 1, 1, 4, 2, 2, 1, 2, 1, 3, 2], ["Cap", "Veil", "Choker", "Shawl", "Shirt", "Cape", "Sleeves", "Wristband", "Gloves", "Cord", "Pants", "Sandals"]),
         ("Tattered", .leather, [3, 2, 2, 2, 0, 0, 0, 2, 3, 2, 0, 0], ["Skullcap", "Mask", "Gorget", "Shoulderpads", "", "", "", "Wristbands", "Gloves", "Belt", "", ""]),
         ("Patchwork", .leather, [0, 0, 0, 0, 6, 3, 3, 0, 0, 0, 4, 3], ["", "", "", "", "Tunic", "Cloak", "Sleeves", "", "", "", "Pants", "Boots"]),
         ("Raw-hide", .leather, [4, 2, 3, 3, 8, 4, 4, 3, 4, 3, 5, 4], ["Skullcap", "Mask", "Gorget", "Shoulderpads", "Tunic", "Cloak", "Sleeves", "Wristbands", "Gloves", "Belt", "Leggings", "Boots"])],
        [("Netted", .cloth, [2, 1, 1, 1, 4, 2, 2, 1, 2, 1, 3, 0], ["Cap", "Mask", "Choker", "Mantle", "Shirt", "Cape", "Sleeves", "Wristband", "Gloves", "Girth", "Pants", ""]),
         ("Mesh", .leather, [4, 2, 3, 3, 8, 4, 4, 3, 4, 3, 5, 0], ["Helm", "Mask", "Gorget", "Mantle", "Tunic", "Cape", "Armbands", "Bracers", "Gauntlets", "Girth", "Leggings", ""]),
         ("Leather", .leather, [4, 2, 3, 3, 8, 4, 4, 3, 4, 3, 5, 4], ["Skullcap", "Mask", "Gorget", "Shoulderpads", "Tunic", "Cloak", "Sleeves", "Wristbands", "Gloves", "Belt", "Leggings", "Boots"]),
         ("Ringmail", .chain, [7, 3, 5, 5, 12, 6, 6, 5, 6, 5, 7, 5], ["Coif", "Visor", "Neckguard", "Mantle", "Coat", "Cape", "Sleeves", "Bracelet", "Gloves", "Skirt", "Pants", "Boots"])],
        [("Ringmail", .chain, [7, 3, 5, 5, 12, 6, 6, 5, 6, 5, 7, 5], ["Coif", "Visor", "Neckguard", "Mantle", "Coat", "Cape", "Sleeves", "Bracelet", "Gloves", "Skirt", "Pants", "Boots"]),
         ("Banded", .chain, [8, 4, 5, 6, 15, 7, 7, 6, 7, 6, 8, 6], ["Helm", "Mask", "Gorget", "Mantle", "Mail", "Cloak", "Sleeves", "Bracer", "Gauntlets", "Belt", "Leggings", "Boots"]),
         ("Bronze", .plate, [10, 5, 6, 8, 17, 0, 8, 7, 9, 7, 10, 8], ["Helm", "Mask", "Collar", "Pauldron", "Breastplate", "", "Vambraces", "Bracers", "Gauntlets", "Girdle", "Greaves", "Boots"])],
    ]

    /// One piece of plain gear for a monster of this level: a weapon three times in ten, a bow or a
    /// shield or tome now and then, otherwise a piece of armor.
    public static func plainItem(level: Int, rng: inout RNG) -> Item {
        let lv = max(1, level), tier = lv <= 10 ? 0 : lv <= 19 ? 1 : 2
        let roll = rng.unit()
        if roll < 0.30 {
            let (name, k, dmg, delay) = rng.pick(plainWeapons[tier])
            var it = Item(id: rng.next(), name: name, slot: .weapon, level: lv, rarity: 0)
            let (_, dl, mul) = Item.weaponTable[k]!
            let ours = (3 + Double(lv) * 0.55) * mul / dl
            it.weapon = k; it.delay = delay / 10
            it.dmg = max(1, (dmg * ours / (LootItem.plainDps[k]! * plainTier[tier])).rounded())
            return it
        }
        if roll < 0.35 {
            let (name, dmg, delay) = rng.pick(plainBows[tier])
            var it = Item(id: rng.next(), name: name, slot: .ranged, level: lv, rarity: 0)
            it.delay = delay / 10; it.dmg = max(1, (dmg * LootItem.bowDps(lv) / LootItem.plainBowDps).rounded())
            return it
        }
        // The source has no plain shield or tome in these sets, so those still come from the generator.
        if roll < 0.45 { return Item.make(slot: .offhand, level: lv, rarity: 0, caster: rng.chance(0.4), rng: &rng) }
        while true {
            let (set, type, acs, names) = rng.pick(plainArmor[tier])
            let i = rng.int(armorSlots.count)
            guard acs[i] > 0 else { continue }
            var it = Item(id: rng.next(), name: "\(set) \(names[i])", slot: armorSlots[i], level: lv, rarity: 0)
            it.armor = type; it.ac = acs[i]
            return it
        }
    }

    /// What one kill drops, or nil if this kind of monster has no table.
    public static func roll(_ key: String, level: Int, rng: inout RNG) -> [Item]? {
        guard let rolls = tables[key] else { return nil }
        var out: [Item] = []
        for r in rolls where rng.chance(r.chance) {
            var picks = r.picks
            for _ in 0..<min(r.count, picks.count) {
                var x = rng.unit() * picks.reduce(0) { $0 + $1.1 }
                let i = picks.firstIndex { x -= $0.1; return x < 0 } ?? picks.count - 1
                let id = picks.remove(at: i).0
                if id == plain { out.append(plainItem(level: level, rng: &rng)) }
                else if let it = items[id] { out.append(it.make(level: level, rng: &rng)) }
            }
        }
        return out
    }
}
