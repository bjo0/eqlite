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

    /// Plain weapons of the source game, in damage per second, by kind. Unique weapons keep their
    /// advantage over these when converted to this game's damage scale.
    static let plainDps: [WeaponKind: Double] = [.blade: 2.14, .blunt: 2.0, .pierce: 1.75, .great: 3.04, .staff: 2.6, .fist: 2.0]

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
        return it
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
    static let heavy = "WAR CLR PAL SHD BRD", blades = "WAR PAL RNG SHD BRD ROG"

    static func classes(_ s: String) -> [ClassKind]? {
        if s == "ALL" { return nil }
        let neg = s.hasPrefix("-")
        let names = Set((neg ? String(s.dropFirst()) : s).split(separator: " ").map(String.init))
        return ClassKind.allCases.filter { names.contains($0.info.short) != neg }
    }

    private static func I(_ id: String, _ name: String, _ from: String, _ slot: Slot, ac: Double = 0, hp: Double = 0, mana: Double = 0,
                          haste: Double = 0, _ st: [Stat: Int] = [:], cls: String = "ALL", w: (WeaponKind, Double, Double)? = nil,
                          caster: Bool = false, rare: Bool = false) -> LootItem {
        var it = LootItem(id: id, name: name, from: from, slot: slot)
        it.ac = ac; it.hp = hp; it.mana = mana; it.haste = haste; it.classes = classes(cls); it.caster = caster; it.rare = rare
        for (k, v) in st { it.stats[k] = v }
        if let w = w { it.weapon = w.0; it.dmg = w.1; it.delay = w.2 }
        return it
    }

    public static let items: [String: LootItem] = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })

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

        // ---- Mirefang Ruins (Upper and Lower Guk)
        I("chshield", "Carapace Shield", "Chitin Shell Shield", .offhand, ac: 15, cls: "WAR CLR PAL RNG SHD DRU BRD ROG SHM"),
        I("charmor", "Carapace Armor", "Chitin Shell Armor", .chest, ac: 17, rare: true),
        I("goldring", "Gold Ring", "Gold Ring", .ring, ac: 1),
        I("reed", "Rush-Woven Ring", "Reed Ring", .ring, hp: 10, [.dex: 2]),
        I("moss", "Mossy Mask", "Moss Mask", .face, ac: 2),
        I("elfgloves", "Soft-Hide Gloves", "Elf-Hide Gloves", .hands, ac: 4, [.dex: 5, .agi: 5], cls: "BRD ROG"),
        I("trollbelt", "Thick-Hide Belt", "Troll-hide Belt", .waist, ac: 5, [.str: 5, .sta: 5], cls: "BRD ROG", rare: true),
        I("sbracer", "Silvered Bracer", "Silver-Plated Bracer", .wrist, ac: 7, cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("ghoulbane", "Gravebane", "Ghoulbane", .weapon, cls: "PAL", w: (.blade, 15, 34), rare: true),
        I("gsleeves", "Mirescale Sleeves", "Gatorscale Sleeves", .arms, ac: 6, hp: 15, [.int: 4]),
        I("glegs", "Mirescale Leggings", "Gatorscale Leggings", .legs, ac: 7, hp: 15, [.wis: 4]),
        I("shingaunt", "Knight's Gauntlets", "Shin Gauntlets", .hands, ac: 7, cls: heavy),
        I("shingreaves", "Knight's Greaves", "Shin Greaves", .legs, ac: 10, cls: heavy),
        I("mtunic", "Rune-Etched Tunic", "Mithril-Runed Tunic", .chest, ac: 10, [.sta: 3, .wis: 5], cls: noCasters, rare: true),
        I("falchion", "Etched Falchion", "Runed Falchion", .weapon, cls: "WAR PAL RNG SHD DRU BRD ROG", w: (.blade, 11, 34)),
        I("tiara", "Court Tiara", "Platinum Tiara", .head, ac: 3, hp: 35, mana: 50, cls: robed, rare: true),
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
        I("reaver", "Night Reaver", "Dark Reaver", .weapon, cls: "SHD", w: (.great, 20, 42), rare: true),
        I("hood", "Headsman's Hood", "Executioners Hood", .head, ac: 5, [.str: 4, .dex: 9], cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("exaxe", "Headsman's Axe", "Executioner's Axe", .weapon, cls: "WAR", w: (.great, 25, 50), rare: true),
        I("emace", "Lacquered Black Mace", "Enameled Black Mace", .weapon, cls: noCasters, w: (.blunt, 8, 28)),
        I("echest", "Lacquered Black Chestplate", "Enameled Black Chestplate", .chest, ac: 25, cls: heavy, rare: true),
        I("barbute", "Skull-Faced Helm", "Skull-shaped Barbute", .head, ac: 13, hp: 35, cls: heavy),
        I("ssoy", "Shortsword of the Mire", "Short Sword of the Ykesha", .weapon, cls: blades, w: (.blade, 9, 24), rare: true),
        I("robes", "Gleaming Robes", "Shining Metallic Robes", .chest, ac: 10, [.int: 9], cls: casters, rare: true),
        I("sleggings", "Silverthread Leggings", "Silversilk Leggings", .legs, ac: 4, hp: 12, [.agi: 4], cls: robed),
        I("guise", "Trickster's Guise", "Guise of the Deceiver", .face, ac: 4, [.cha: 13], cls: "BRD ROG"),
        I("bonedirk", "Sawtooth Bone Dirk", "Serrated Bone Dirk", .weapon, cls: "ROG", w: (.pierce, 8, 27), rare: true),

        // ---- Emberdeep (Solusek's Eye and Nagafen's Lair)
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
        I("flamberge", "Volcanic Glass Flamberge", "Obsidian Flamberge", .weapon, cls: "WAR PAL SHD", w: (.great, 20, 50), rare: true),
        I("parmband", "Pale Gold Armband", "Platinum Armband", .arms, [.str: 3, .wis: 3]),
        I("vambraces", "Giantforged Vambraces", "Mithril Vambraces", .arms, ac: 14, [.str: 7], cls: blades, rare: true),
        I("greaves", "Giantforged Greaves", "Mithril Greaves", .legs, ac: 14, [.str: 7], cls: blades, rare: true),
        I("jade", "Jade Ring", "Jade Ring", .ring, ac: 1),
        I("pendant", "Lava-Rune Pendant", "Runed Lava Pendant", .neck, ac: 5, [.str: 6], rare: true),
        I("kboots", "Hound-Hide Boots", "Kobold-Hide Boots", .feet, ac: 5, hp: 10, [.agi: 3]),
        I("shard", "Volcanic Glass Shard", "Obsidian Shard", .weapon, cls: "-CLR PAL DRU MNK SHM", w: (.pierce, 6, 25), rare: true),
        I("dbelt", "Emberscale Belt", "Drakescale Belt", .waist, ac: 5, [.dex: 3], rare: true),
        I("hoop", "Volcanic Bead Hoop", "Obsidian Bead Hoop", .ear, ac: 2, [.int: 3, .agi: 3]),
        I("torque", "Burnished Torque", "Polished Mithril Torque", .neck, ac: 7, [.wis: 13, .int: 13], cls: "WAR PAL RNG SHD MNK BRD ROG"),
        I("tcrown", "Forgemaster's Crown", "Crown of King Tranix", .head, ac: 13, [.cha: 15], rare: true),
        I("rsword", "Razing Greatsword", "Razing Sword of Skarlon", .weapon, cls: "WAR PAL SHD", w: (.great, 25, 40), rare: true),
        I("pmask", "Burnished Mask", "Polished Mithril Mask", .face, ac: 5, [.wis: 7, .int: 7]),
        I("crystal", "Channelling Crystal", "Rokyls Channelling Crystal", .offhand, ac: 10, hp: 50, mana: 50, cls: "BRD NEC WIZ MAG ENC", caster: true, rare: true),
        I("amring", "Amethyst Signet", "Djarns Amethyst Ring", .ring, hp: 80, [.agi: 9], rare: true),
        I("eboots", "Gilded Flame Boots", "Golden Efreeti Boots", .feet, ac: 5, [.wis: 9, .int: 9]),
        I("mbreast", "Giantforged Breastplate", "Mithril Breastplate", .chest, ac: 17, hp: 30, [.agi: 15], cls: "WAR CLR PAL RNG SHD BRD ROG", rare: true),
        I("pauldrons", "Zealot's Pauldrons", "Carnal Pauldrons", .shoulders, ac: 9, mana: 15, [.dex: 7], cls: heavy),
        I("wstaff", "Writhing Staff", "Staff of Writhing", .weapon, [.cha: -9], cls: "BRD NEC WIZ MAG ENC", w: (.blunt, 9, 33)),
        I("hamulet", "Stone Heart Amulet", "Petrified Erudite Heart Amulet", .neck, ac: 2, mana: 15, [.int: 5], cls: "BRD NEC WIZ MAG ENC", rare: true),
        I("painb", "Agonizer", "Painbringer", .weapon, cls: "WAR", w: (.blade, 7, 23), rare: true),
        I("ushield", "Horned Shield", "Shield of the Slain Unicorn", .offhand, ac: 9, cls: "WAR"),
        I("rbracer", "Rune-Etched Bracer", "Runed Mithril Bracer", .wrist, ac: 4, [.str: 3, .wis: 5]),
        I("ripper", "Flesh-Render", "Fleshripper", .weapon, cls: "WAR SHD", w: (.great, 20, 42), rare: true),
        I("bulwark", "Wyrmscale Bulwark", "Bladestopper", .offhand, ac: 25, hp: 50, [.sta: 15], cls: "WAR CLR PAL RNG SHD BRD ROG SHM", rare: true),
        I("cloak", "Cloak of Embers", "Cloak of Flames", .back, ac: 10, hp: 50, haste: 0.36, [.agi: 9, .dex: 9], rare: true),
        I("gfm", "Gauntlets of the Ember Wyrm", "Gauntlets of Fiery Might", .hands, ac: 10, [.str: 7, .sta: 7, .dex: 7], cls: "WAR PAL RNG SHD MNK BRD ROG", rare: true),
        I("kosh", "Gilded Fang", "Gold Plated Koshigatana", .weapon, cls: "WAR RNG SHD BRD ROG NEC WIZ MAG ENC", w: (.pierce, 9, 25), rare: true),
        I("crook", "Elder's Crook", "Hierophant's Crook", .weapon, [.str: 9, .wis: 9, .dex: 9], cls: "DRU", w: (.staff, 20, 44), rare: true),
        I("orb", "Orb of the Wyrm", "Orb of Tishan", .weapon, mana: 35, [.str: 9, .sta: 9], cls: "BRD NEC WIZ MAG ENC", w: (.blunt, 7, 25), rare: true),
        I("blight", "Scourge Hammer", "Blight, Hammer of the Scourge", .weapon, [.sta: 9, .wis: 9, .int: 9], cls: "SHM", w: (.staff, 23, 47), rare: true),
    ]

    private static func R(_ chance: Double, _ picks: [(String, Double)], count: Int = 1) -> LootRoll { LootRoll(chance: chance, picks: picks, count: count) }
    private static func P(_ chance: Double) -> LootRoll { R(chance, [(plain, 1)]) }
    private static let rs = rareSpawn

    /// Keyed by monster template. The comment names the source monsters.
    public static let tables: [String: [LootRoll]] = [
        // ---- Tuskhold. Animals carry only pelts in the source, which have no use here.
        "wolf": [], "snake": [], "gwolf": [], "bear": [],
        "pawn": [P(0.25), R(0.10, [("belt", 1)])],                                       // orc pawn
        "grunt": [P(0.25), R(0.10, [("belt", 1)])],
        "rukk": [P(0.5), R(0.5, [("armband", 1), ("stick", 1)])],                        // orc scoutsman, Chokehold
        "legion": [P(0.25), R(0.23, [("pads", 1)]), R(rs * 0.25, [("bracers", 1)])],     // orc legionnaire; orc warlord
        "oleg": [P(0.25), R(0.23, [("pads", 1)]), R(rs * 0.25, [("bracers", 1)])],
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
        "forager": [P(0.25), R(rs * 0.2, [("reed", 1)])],                                 // froglok gaz warrior; realist
        "fwar": [P(0.25), R(rs * 0.2, [("reed", 1)])],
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
        "giant": [P(0.2), R(0.17, [("vambraces", 1), ("greaves", 1)])],                   // fire giant warrior
        "smelter": [P(0.2), R(0.17, [("vambraces", 1), ("greaves", 1)])],                 // fire giant wizard
        "sprite": [R(0.06, [("jade", 1)]), R(rs * 0.3, [("pendant", 1)])],                // imp protector; lava elemental
        "hound": [R(rs, [("kboots", 6), ("shard", 2), ("hoop", 3), ("dbelt", 1)])],       // kobold predator, Singe
        "brann": [R(0.85, [("torque", 3), ("tcrown", 1)]),                                // King Tranix
                  R(1, [("vambraces", 1), ("greaves", 1), ("rsword", 1), ("pmask", 3), ("crystal", 1)])],   // Warlord Skarlon, Magus Rokyl
        "drake": [R(rs, [("eboots", 3), ("amring", 1)])],                                 // Efreeti Lord Djarn
        "zealot": [P(0.2), R(rs, [("pauldrons", 7), ("mbreast", 3), ("wstaff", 3), ("hamulet", 1)])],       // kobold priest, kobold noble
        "wguard": [P(0.2), R(rs, [("ushield", 3), ("painb", 1), ("rbracer", 2), ("ripper", 2)])],           // kobold champion, kobold king
        "vaskyr": [R(1, [("bulwark", 1), ("cloak", 1), ("gfm", 1), ("kosh", 1), ("crook", 1), ("orb", 1), ("blight", 1)], count: 3)],   // Lord Nagafen
    ]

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
                if id == plain { out.append(Item.generate(level: level, rarity: 0, rng: &rng)) }
                else if let it = items[id] { out.append(it.make(level: level, rng: &rng)) }
            }
        }
        return out
    }
}
