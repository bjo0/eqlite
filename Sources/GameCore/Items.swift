import Foundation

public enum Slot: String, CaseIterable, Codable, Identifiable {
    case weapon, offhand, head, chest, arms, legs, feet, neck, ring
    public var id: String { rawValue }
    public var label: String { rawValue.capitalized }
}

public enum ArmorType: Int, Codable, Comparable {
    case cloth, leather, chain, plate
    public static func < (a: ArmorType, b: ArmorType) -> Bool { a.rawValue < b.rawValue }
    public var label: String { ["Cloth", "Leather", "Chain", "Plate"][rawValue] }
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

    public func usable(by c: ClassKind) -> Bool {
        let i = c.info
        switch slot {
        case .weapon: return weapon.map { i.weapons.contains($0) } ?? false
        case .offhand: return casterOffhand ? i.mpl >= 10 : i.shield
        case .neck, .ring: return true
        default: return (armor ?? .cloth) <= i.armor
        }
    }

    public var summary: String {
        var p: [String] = []
        if dmg > 0 { p.append("\(Int(dmg)) dmg / \(String(format: "%.1f", delay))s") }
        if ac > 0 { p.append("AC \(Int(ac))") }
        if hp > 0 { p.append("+\(Int(hp)) HP") }
        if mana > 0 { p.append("+\(Int(mana)) mana") }
        for s in Stat.allCases where stats[s] != 0 { p.append("+\(stats[s]) \(s.label)") }
        if let a = armor, slot != .offhand { p.append(a.label) }
        return p.joined(separator: ", ")
    }

    /// Rough desirability of this item for a class, used by "equip best".
    public func score(for c: ClassKind) -> Double {
        let i = c.info
        var s = ac + hp / 6 + (i.mpl > 0 ? mana / 5 : 0)
        if dmg > 0 { s += dmg / max(0.5, delay) * 12 }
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
    static let suffix = ["of Might", "of the Bear", "of the Cat", "of the Hawk", "of the Owl", "of the Sage", "of Grace"]

    public static func make(slot: Slot, level: Int, rarity: Int, armor: ArmorType = .cloth, weapon: WeaponKind = .blade,
                            caster: Bool = false, rng: inout RNG, owner: String? = nil) -> Item {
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
        return make(slot: slot, level: max(1, level), rarity: rarity, armor: armor, weapon: weapon, caster: rng.chance(0.4), rng: &rng, owner: owner)
    }
}
