import Foundation

public enum Slot: String, CaseIterable, Codable, Identifiable {
    case weapon, offhand, ranged, head, face, ear, neck, shoulders, back, chest, arms, wrist, hands, waist, legs, feet, ring
    public var id: String { rawValue }
    public var label: String { rawValue.capitalized }
}

public enum ArmorType: Int, Codable, Comparable {
    case cloth, leather, chain, plate
    public static func < (a: ArmorType, b: ArmorType) -> Bool { a.rawValue < b.rawValue }
    public var label: String { ["Cloth", "Leather", "Chain", "Plate"][rawValue] }
}

extension Item {
    /// A bare item of a kind, for the front end to draw samples of.
    public init(id: UInt64, name: String, slot: Slot, level: Int, rarity: Int) {
        self.init(id: id, name: name, slot: slot, level: level, rarity: rarity, armor: nil, weapon: nil)
    }
}

public enum WeaponKind: String, Codable, CaseIterable { case blade, blunt, pierce, great, staff, fist }

public struct Item: Codable, Identifiable, Equatable {
    public var id: UInt64
    public var name: String
    public var slot: Slot
    public var level: Int
    public var rarity: Int            // 0 common, 1 magic, 2 rare
    public var armor: ArmorType?
    public var weapon: WeaponKind?
    public var casterOffhand = false
    public var ac = 0.0, dmg = 0.0, delay = 0.0, hp = 0.0, mana = 0.0
    public var stats = Stats()
    /// If set, only these classes may use the item, on top of the usual armor and weapon rules.
    public var classes: [ClassKind]?
    /// Weapon and attack speed bonus from wearing it, as a fraction (0.21 is 21% haste).
    public var haste: Double?
    /// Set on items from the loot tables: the class list alone decides who may use them.
    public var fixed: Bool?

    /// The loot table entry this came from, found by name so that gear in older saves gains its effects too.
    public var source: LootItem? { fixed == true ? Loot.byName[name] : nil }
    /// A spell the weapon sometimes casts on what it hits, and the level you must be for it to work.
    public var proc: Ability? { source?.proc.flatMap { Abilities.all[$0] } }
    /// Levels here are compressed against the source, so a proc never asks for more than the level of the monster that dropped the weapon.
    public var procLevel: Int { min(source?.procLevel ?? 1, level) }
    public var focus: Focus? { source?.focus }
    public var bane: Bane? { source?.bane }
    /// A spell you can cast from the item while wearing it, at no mana.
    public var click: Ability? { source?.click.flatMap { Abilities.all[$0] } }

    public func usable(by c: ClassKind) -> Bool {
        if let only = classes, !only.contains(c) { return false }
        if fixed == true { return true }
        let i = c.info
        switch slot {
        case .weapon: return weapon.map { i.weapons.contains($0) } ?? false
        case .offhand: return casterOffhand ? i.mpl >= 10 : i.shield
        case .ranged: return [.warrior, .paladin, .ranger, .shadowKnight, .rogue].contains(c)
        case .ring: return true
        case .neck: return armor.map { $0 <= i.armor } ?? true
        default: return (armor ?? .cloth) <= i.armor
        }
    }

    /// The level you must be to equip it. Low gear is free for anyone; from item level 6 up you
    /// must be within four levels of it, so a new character cannot be dressed in end-game gear.
    public var requiredLevel: Int { level <= 5 ? 1 : level - 4 }

    public func canEquip(_ c: Character) -> Bool { usable(by: c.cls) && c.level >= requiredLevel }

    /// Resist points against an element. Only gear from the loot tables carries any: a piece
    /// resists the element of the place it drops in, more if it is rare. See `Loot.dropElement`.
    public func resist(_ e: Element) -> Int {
        guard slot != .weapon, slot != .ranged, let s = source, Loot.dropElement[s.id] == e else { return 0 }
        return s.rare ? 6 + level / 3 : 3 + level / 5
    }

    public var summary: String { properties.joined(separator: ", ") }

    /// What the item does, one property to an entry.
    public var properties: [String] {
        var p: [String] = []
        if dmg > 0 { p.append("\(Int(dmg)) dmg / \(String(format: "%.1f", delay))s") }
        if ac > 0 { p.append("AC \(Int(ac))") }
        if hp > 0 { p.append("+\(Int(hp)) HP") }
        if mana > 0 { p.append("+\(Int(mana)) mana") }
        if let h = haste, h > 0 { p.append("\(Int((h * 100).rounded()))% haste") }
        for s in Stat.allCases where stats[s] != 0 { p.append("\(stats[s] > 0 ? "+" : "")\(stats[s]) \(s.label)") }
        for e in Element.allCases where resist(e) > 0 { p.append("+\(resist(e)) \(e.label) resist") }
        if let pr = proc { p.append("procs \(pr.name)" + (procLevel > 1 ? " (level \(procLevel))" : "")) }
        if let cl = click { p.append("click: \(cl.name)") }
        if let f = focus { p.append(f.label) }
        if let b = bane { p.append(b.label) }
        if let a = armor, slot != .offhand { p.append(a.label) }
        if let only = classes { p.append(only.map { $0.info.short }.joined(separator: " ")) }
        if requiredLevel > 1 { p.append("requires level \(requiredLevel)") }
        return p
    }

    /// Rough desirability of this item for a class, used by "equip best".
    public func score(for c: ClassKind) -> Double {
        let i = c.info
        var s = ac + hp / 6 + (i.mpl > 0 ? mana / 5 : 0) + (haste ?? 0) * (i.mpl >= 10 ? 10 : 60)
        // A rogue without a piercing weapon cannot backstab, which is most of what a rogue does.
        // A bow is fired now and then, not swung all fight, so its damage counts for much less.
        if dmg > 0 { s += dmg / max(0.5, delay) * (slot == .ranged ? 3 : 12) * (c == .rogue && weapon != .pierce ? 0.5 : 1) }
        if proc != nil { s += 4 + Double(level) * 0.3 }
        if click != nil { s += 2 + Double(level) * 0.15 }
        if focus != nil && i.mpl > 0 { s += 6 }
        for e in Element.allCases { s += Double(resist(e)) * 0.3 }
        for st in Stat.allCases {
            let w: Double
            if st == i.castStat { w = 1.3 }
            else if st == .sta { w = 0.8 }
            else if i.mpl >= 10 { w = 0.1 }
            else { w = (st == .str) ? 1 : (st == .agi || st == .dex) ? 0.6 : 0.1 }
            s += Double(stats[st]) * w
        }
        return s
    }

    static let tiers = ["Crude", "Worn", "Sturdy", "Fine", "Superior", "Runed", "Enchanted", "Ancient"]
    static let armorNames = [
        ["Cap", "Robe", "Sleeves", "Pants", "Sandals"],
        ["Hood", "Jerkin", "Armguards", "Leggings", "Boots"],
        ["Coif", "Hauberk", "Sleeves", "Leggings", "Boots"],
        ["Helm", "Breastplate", "Vambraces", "Greaves", "Sabatons"],
    ]
    static let weaponTable: [WeaponKind: (String, Double, Double)] = [
        .blade: ("Longsword", 2.6, 1.0), .blunt: ("Mace", 2.8, 1.08), .pierce: ("Dagger", 2.0, 0.8),
        .great: ("Greatsword", 3.6, 1.45), .staff: ("Staff", 3.2, 1.2), .fist: ("Fighting Claws", 2.2, 0.9),
    ]
    /// The shared sets of classes a locked item can be made for: archetypes and a few pairings.
    static let lockGroups: [[ClassKind]] = [
        [.warrior, .paladin, .shadowKnight], [.cleric, .druid, .shaman], [.necromancer, .wizard, .magician, .enchanter],
        [.monk, .rogue, .ranger, .bard], [.warrior, .paladin, .shadowKnight, .ranger, .bard], [.paladin, .cleric],
        [.shadowKnight, .necromancer], [.ranger, .druid], [.rogue, .bard],
    ]

    static let suffix = ["of Might", "of the Bear", "of the Cat", "of the Hawk", "of the Owl", "of the Sage", "of Grace"]

    public static func make(slot: Slot, level: Int, rarity: Int, armor: ArmorType = .cloth, weapon: WeaponKind = .blade,
                            caster: Bool = false, rng: inout RNG, owner: String? = nil, lock: [ClassKind]? = nil) -> Item {
        let L = Double(level)
        var it = Item(id: rng.next(), name: "", slot: slot, level: level, rarity: rarity)
        var base: String
        var pool: [Stat]
        switch slot {
        case .weapon:
            it.weapon = weapon
            let (nm, dl, mul) = weaponTable[weapon]!
            it.delay = dl
            it.dmg = ((3 + L * 0.55) * mul + Double(rarity)).rounded()
            base = nm
            pool = weapon == .staff ? [.int, .wis] : [.str, .dex, .sta]
        case .offhand:
            if caster {
                it.casterOffhand = true; it.mana = (5 + L * 2).rounded(); base = "Tome"; pool = [.int, .wis, .cha]
            } else {
                it.armor = .chain; it.ac = (3 + L * 0.6).rounded(); base = "Shield"; pool = [.sta, .str, .wis]
            }
        case .neck:
            base = "Amulet"; it.hp = (L * 1.5).rounded(); pool = Stat.allCases
        case .ring:
            base = "Ring"; it.hp = L.rounded(); pool = Stat.allCases
        default:
            it.armor = armor
            let am = [0.4, 0.65, 0.85, 1.0][armor.rawValue]
            let sm = slot == .chest ? 1.5 : slot == .legs ? 1.2 : 1.0
            it.ac = ((1.5 + L * 0.45) * am * sm).rounded()
            let idx = [Slot.head, .chest, .arms, .legs, .feet].firstIndex(of: slot) ?? 0
            base = "\(armor.label) \(armorNames[armor.rawValue][idx])"
            pool = armor == .cloth ? [.int, .wis, .cha, .sta] : armor == .plate ? [.str, .sta, .wis, .cha] : [.str, .sta, .agi, .dex, .wis]
        }
        if let lock = lock, !lock.isEmpty {
            // Locked gear carries the stats its classes actually want.
            it.classes = lock
            let cast = Array(Set(lock.compactMap { $0.info.castStat })).sorted { $0.rawValue < $1.rawValue }
            let allCasters = lock.allSatisfy { $0.info.mpl >= 10 }
            let noMana = lock.allSatisfy { $0.info.mpl == 0 }
            let mostlyCasters = lock.filter { $0.info.castStat != nil }.count * 2 > lock.count
            pool = allCasters ? cast + [.sta] : (noMana || !mostlyCasters) ? [.str, .sta, .agi, .dex] : [.str, .sta] + cast
        }
        var name = "\(tiers[min(tiers.count - 1, level / 5)]) \(base)"
        if rarity > 0 {
            let main = rng.pick(pool)
            it.stats[main] += rarity == 1 ? 2 + level / 4 : 3 + level / 3
            if rarity > 1 {
                let second = rng.pick(pool)
                it.stats[second] += 2 + level / 6
            }
            if slot != .weapon { it.hp += (Double(rarity) * L * 1.2).rounded() }
            if main == .int || main == .wis { it.mana += (Double(rarity) * L).rounded() }
            name += " " + suffix[main.rawValue]
        }
        if let o = owner { name = "\(o)'s \(base)" }
        it.name = name
        return it
    }

    public static func generate(level: Int, rarity: Int, rng: inout RNG, owner: String? = nil) -> Item {
        let roll = rng.int(18)
        let slot: Slot
        switch roll {
        case 0...3: slot = .weapon
        case 4...5: slot = .offhand
        case 6...7: slot = .head
        case 8...9: slot = .chest
        case 10...11: slot = .arms
        case 12...13: slot = .legs
        case 14...15: slot = .feet
        case 16: slot = .neck
        default: slot = .ring
        }
        let armor = ArmorType(rawValue: rng.int(4))!
        let weapon = rng.pick(WeaponKind.allCases)
        let caster = rng.chance(0.4)
        // Magic gear is usually made for somebody: named drops always, other magic items 60% of the time.
        var lock: [ClassKind]?
        if rarity > 0 && (owner != nil || rng.chance(0.6)) {
            let plain = make(slot: slot, level: 1, rarity: 0, armor: armor, weapon: weapon, caster: caster, rng: &rng)
            let able = ClassKind.allCases.filter { plain.usable(by: $0) }
            // Mostly shared between a few classes, as in EverQuest; one time in four it is for a single class.
            let shared = lockGroups.map { $0.filter(able.contains) }.filter { $0.count > 1 }
            if !shared.isEmpty && rng.chance(0.75) { lock = rng.pick(shared) } else if !able.isEmpty { lock = [rng.pick(able)] }
        }
        return make(slot: slot, level: max(1, level), rarity: rarity, armor: armor, weapon: weapon, caster: caster, rng: &rng, owner: owner, lock: lock)
    }
}

/// Identical items gathered into one entry with a count, in the order first seen. Two items are
/// identical when everything but their id matches.
public func stacked(_ items: [Item]) -> [(item: Item, count: Int)] {
    var out: [(item: Item, count: Int)] = []
    var byName: [String: [Int]] = [:]
    for it in items {
        var plain = it
        plain.id = 0
        if let i = byName[it.name]?.first(where: { var o = out[$0].item; o.id = 0; return o == plain }) {
            out[i].count += 1
        } else {
            byName[it.name, default: []].append(out.count)
            out.append((it, 1))
        }
    }
    return out
}

/// Every copy of one name, whatever its level or its roll, with the best of them first.
public struct ItemGroup: Identifiable {
    public var name: String
    /// Best first.
    public var items: [Item]
    public var id: String { name }
    public var best: Item { items[0] }
    public var count: Int { items.count }
    /// The copies that differ from one another, best first, each with how many there are of it.
    public var kinds: [(item: Item, count: Int)] { stacked(items) }
    /// False when every copy is the same but for its id.
    public var mixed: Bool { kinds.count > 1 }
}

extension Item {
    /// What an item is worth with nobody in mind, to break a tie between two of a level and a rarity.
    var worth: Double { ac + hp / 6 + mana / 5 + (dmg > 0 ? dmg / max(0.5, delay) * 12 : 0) + (haste ?? 0) * 40 + Double(stats.total) }

    /// Whether this is the better of two items. For an adventurer, one they can wear now beats one
    /// they cannot, and of two they can wear the one that scores higher for their class wins. With
    /// nobody in mind, or where that does not settle it, the higher level wins, then the rarer,
    /// then the one with more on it.
    public func better(than o: Item, for c: Character? = nil) -> Bool {
        if let c = c {
            let a = canEquip(c), b = o.canEquip(c)
            if a != b { return a }
            if a {
                let x = score(for: c.cls), y = o.score(for: c.cls)
                if x != y { return x > y }
            }
        }
        if level != o.level { return level > o.level }
        if rarity != o.rarity { return rarity > o.rarity }
        if worth != o.worth { return worth > o.worth }
        return id < o.id
    }
}

/// Items gathered by name, in the order each name is first seen, the best copy of each first.
public func grouped(_ items: [Item], for c: Character? = nil) -> [ItemGroup] {
    var out: [ItemGroup] = []
    var at: [String: Int] = [:]
    for it in items {
        if let i = at[it.name] { out[i].items.append(it) } else { at[it.name] = out.count; out.append(ItemGroup(name: it.name, items: [it])) }
    }
    for i in out.indices { out[i].items.sort { $0.better(than: $1, for: c) } }
    return out
}
