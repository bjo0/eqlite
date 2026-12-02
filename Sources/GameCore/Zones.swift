import Foundation

public struct MobTemplate {
    public let key: String
    public let name: String
    public let level: Int
    public let kind: MobKind
    public let faction: String          // monsters of one faction help each other; "" helps nobody
    public let hp: Double, dmg: Double  // multipliers on the level baseline
    public let abilities: [String]
    public let flees: Bool
    public let immune: Set<StatusKind>
    public let named: Bool
    public let summons: Bool            // drags its target back if they run
    public let color: UInt32
    public let size: Double
    public let aggro: Double, assist: Double
    public let speed: Double
    public let xp: Double
}

public struct Scenario: Identifiable {
    public let id: String
    public let name: String
    public let blurb: String
    public let levels: ClosedRange<Int>
    public let maxParty: Int
    public let objective: String        // template key that must die
    public let templates: [String: MobTemplate]
    public let floor: UInt32, wall: UInt32
    public let build: () -> Layout
    public var objectiveName: String { templates[objective]?.name ?? objective }
}

public struct Zone: Identifiable {
    public let id: String
    public let name: String
    public let blurb: String
    public let scenarios: [Scenario]
}

public func mobHP(_ l: Int) -> Double { let L = Double(l); return L * L * 1.2 + L * 20 + 15 }
public func mobDmg(_ l: Int) -> Double { 3 + Double(l) * 2 }

let bossImmune: Set<StatusKind> = [.mez, .charm, .fear, .root, .stun]

private func M(_ key: String, _ name: String, _ lv: Int, _ kind: MobKind = .humanoid, f: String, hp: Double = 1, dmg: Double = 1,
               ab: [String] = [], flees: Bool = true, immune: Set<StatusKind> = [], named: Bool = false, summons: Bool = false,
               color: UInt32, size: Double = 0.38, aggro: Double = 5.5, assist: Double = 5, speed: Double = 4.3) -> MobTemplate {
    MobTemplate(key: key, name: name, level: lv, kind: kind, faction: f, hp: hp, dmg: dmg, abilities: ab,
                flees: flees && kind != .undead, immune: immune, named: named, summons: summons, color: color,
                size: named ? max(size, 0.48) : size, aggro: aggro, assist: assist, speed: speed, xp: named ? 4 : 1)
}

private func table(_ t: [MobTemplate]) -> [String: MobTemplate] { Dictionary(uniqueKeysWithValues: t.map { ($0.key, $0) }) }

public enum World {
    public static let zones: [Zone] = [tuskhold, mirefang, emberdeep]

    public static func scenario(_ id: String) -> Scenario? {
        for z in zones { if let s = z.scenarios.first(where: { $0.id == id }) { return s } }
        return nil
    }

    // MARK: Tuskhold — orc hill fort, levels 1-10

    static let orcs = table([
        M("wolf", "Hill Wolf", 1, .animal, f: "", color: 0x9A9A8A, size: 0.32),
        M("snake", "Grass Snake", 1, .animal, f: "", color: 0x6FA060, size: 0.26),
        M("gwolf", "Gray Wolf", 2, .animal, f: "", color: 0x777777, size: 0.34),
        M("pawn", "Orc Pawn", 1, f: "orc", color: 0x5E8C4A),
        M("grunt", "Orc Grunt", 2, f: "orc", color: 0x4F7D3C),
        M("rukk", "Scout Rukk", 4, f: "orc", hp: 2.2, dmg: 1.15, named: true, color: 0x2E6B2E),
        M("bear", "Brown Bear", 4, .animal, f: "", hp: 1.2, color: 0x8B5A2B, size: 0.44),
        M("legion", "Orc Legionnaire", 4, f: "orc", color: 0x5E8C4A),
        M("cent", "Orc Centurion", 5, f: "orc", hp: 1.1, color: 0x3F6F30),
        M("oshm", "Orc Shaman", 4, f: "orc", hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
        M("vorg", "Taskmaster Vorg", 7, f: "orc", hp: 2.6, dmg: 1.2, immune: [.charm], named: true, color: 0x2E6B2E),
        M("ocent", "Orc Centurion", 6, f: "orc", hp: 1.1, color: 0x3F6F30),
        M("oleg", "Orc Veteran", 7, f: "orc", hp: 1.15, color: 0x4F7D3C),
        M("oshm2", "Orc Oracle", 7, f: "orc", hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
        M("oguard", "Royal Guard", 8, f: "orc", hp: 1.3, dmg: 1.1, color: 0x2F5F7F),
        M("krag", "Warlord Krag", 10, f: "orc", hp: 5, dmg: 1.4, flees: false, immune: bossImmune, named: true, color: 0xB03030, size: 0.6),
    ])

    static let tuskhold = Zone(id: "tuskhold", name: "Tuskhold", blurb: "An orc hill fort above the farmlands. Where every adventurer learns to pull one at a time.", scenarios: [
        Scenario(id: "tusk1", name: "The Lower Slope", blurb: "Lone pawns, wolves and a few pairs. Learn to pull singles back to camp. Kill Scout Rukk.",
                 levels: 1...3, maxParty: 6, objective: "rukk", templates: orcs, floor: 0x5C7A3E, wall: 0x2F4A22) {
            var b = MapBuilder(48, 30, open: true, seed: 11)
            b.scatter(45)
            b.mob("wolf", 9, 8, roam: 5); b.mob("wolf", 10, 22, roam: 5); b.mob("snake", 14, 15, roam: 3)
            b.mob("pawn", 16, 10); b.mob("pawn", 18, 21); b.mob("pawn", 22, 15, roam: 4)
            b.camp(["pawn", "pawn"], 27, 8); b.camp(["grunt", "pawn"], 28, 23)
            b.mob("grunt", 33, 15, roam: 5); b.mob("gwolf", 36, 6, roam: 5)
            b.camp(["grunt", "grunt"], 38, 20)
            b.camp(["rukk", "grunt", "pawn"], 44, 14, respawn: nil)
            return b.finish(start: Vec2(3.5, 15.5))
        },
        Scenario(id: "tusk2", name: "Trainer's Hill", blurb: "Camps of two and three with shamans who heal. Stun the healer, or kill it first. Kill Taskmaster Vorg.",
                 levels: 3...6, maxParty: 6, objective: "vorg", templates: orcs, floor: 0x657F45, wall: 0x3A3A2A) {
            var b = MapBuilder(54, 34, open: true, seed: 23)
            b.scatter(40)
            b.block(20, 6, 2, 9); b.block(34, 19, 2, 9)
            b.mob("bear", 10, 8, roam: 5); b.mob("bear", 9, 26, roam: 5)
            b.camp(["legion", "legion"], 15, 17)
            b.camp(["legion", "cent", "oshm"], 27, 9); b.camp(["legion", "legion", "cent"], 27, 26)
            b.mob("legion", 30, 17, roam: 7)
            b.camp(["cent", "cent", "oshm"], 40, 8); b.camp(["cent", "legion", "oshm"], 42, 26)
            b.camp(["vorg", "cent", "cent", "oshm"], 49, 17, respawn: nil)
            return b.finish(start: Vec2(3.5, 17.5))
        },
        Scenario(id: "tusk3", name: "The Warlord's Hall", blurb: "Indoors. Tight rooms, a wanderer in the hall, and a warlord with four friends who cannot be mesmerized himself.",
                 levels: 6...10, maxParty: 6, objective: "krag", templates: orcs, floor: 0x6B5B45, wall: 0x2A241C) {
            var b = MapBuilder(56, 36)
            b.room(2, 15, 7, 6); b.room(14, 14, 8, 8); b.room(27, 4, 9, 8); b.room(27, 24, 9, 8); b.room(40, 13, 13, 10)
            b.hall(8, 17, 14, 17); b.hall(21, 16, 31, 11); b.hall(21, 19, 31, 24); b.hall(31, 17, 40, 17)
            b.camp(["ocent", "ocent", "oshm2"], 18, 18)
            b.mob("oleg", 26, 17, roam: 4)
            b.camp(["oleg", "oleg", "ocent"], 31, 7); b.camp(["ocent", "oshm2"], 34, 9)
            b.camp(["oleg", "oleg", "oshm2"], 31, 28); b.camp(["ocent", "ocent"], 34, 26)
            b.camp(["oguard", "oguard"], 42, 17)
            b.camp(["krag", "oshm2", "oshm2", "oguard", "oguard"], 49, 17, respawn: nil)
            return b.finish(start: Vec2(5.5, 18.5))
        },
    ])

    // MARK: Mirefang Ruins — frogfolk and the drowned dead, levels 8-19

    static let frogs = table([
        M("forager", "Mirefang Forager", 8, f: "frog", color: 0x4FA08A),
        M("fwar", "Mirefang Warrior", 9, f: "frog", hp: 1.1, color: 0x3F8F6A),
        M("mystic", "Mirefang Mystic", 9, f: "frog", hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x8FD0C0),
        M("leech", "Mire Leech", 8, .animal, f: "", color: 0x705070, size: 0.3),
        M("sentinel", "Mirefang Sentinel", 10, f: "frog", hp: 1.25, color: 0x2F7F5A),
        M("oorb", "Tidecaller Oorb", 12, f: "frog", hp: 3, dmg: 1.1, ab: ["mobnuke", "mobheal"], immune: [.charm], named: true, color: 0x30B0D0),
        M("knight", "Mirefang Knight", 11, f: "frog", hp: 1.2, color: 0x3F8F6A),
        M("arcanist", "Mirefang Arcanist", 12, f: "frog", hp: 0.75, ab: ["mobnuke"], color: 0xA0C0F0),
        M("elder", "Mystic Elder", 12, f: "frog", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0x8FD0C0),
        M("cguard", "Court Guard", 13, f: "frog", hp: 1.35, dmg: 1.1, color: 0x2F5F7F),
        M("crawler", "Bog Crawler", 11, .animal, f: "bog", hp: 1.1, color: 0x6A6040, size: 0.42),
        M("uggul", "Froglord Uggul", 15, f: "frog", hp: 5.5, dmg: 1.45, ab: ["stomp"], flees: false, immune: bossImmune, named: true, color: 0xC0A020, size: 0.62),
        M("skel", "Restless Skeleton", 14, .undead, f: "dead", hp: 0.9, color: 0xD8D8C8),
        M("ghoul", "Drowned Ghoul", 15, .undead, f: "dead", hp: 1.2, ab: ["mobdot"], color: 0x7A9A7A),
        M("shade", "Wailing Shade", 16, .undead, f: "dead", hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
        M("bknight", "Bone Knight", 17, .undead, f: "dead", hp: 1.35, dmg: 1.1, color: 0xB0B0A0, size: 0.42),
        M("lord", "The Ghoul Lord", 19, .undead, f: "dead", hp: 6, dmg: 1.5, ab: ["mobtap", "mobdot"], immune: bossImmune, named: true, summons: true, color: 0x50C050, size: 0.62),
    ])

    static let mirefang = Zone(id: "mirefang", name: "Mirefang Ruins", blurb: "A drowned city claimed by frogfolk, with something older and deader in the lower halls. Crowd control stops being optional here.", scenarios: [
        Scenario(id: "mire1", name: "Upper Causeways", blurb: "Packs of three with healers, leeches in the corridors. Kill Tidecaller Oorb.",
                 levels: 8...12, maxParty: 6, objective: "oorb", templates: frogs, floor: 0x4A6A6A, wall: 0x1F2E33) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 7, 7); b.room(13, 5, 10, 9); b.room(13, 22, 10, 9); b.room(28, 13, 10, 10)
            b.room(43, 4, 10, 9); b.room(43, 23, 10, 9); b.room(50, 14, 8, 8)
            b.hall(8, 16, 17, 13); b.hall(8, 19, 17, 22); b.hall(22, 9, 32, 13); b.hall(22, 26, 32, 22)
            b.hall(37, 15, 47, 12); b.hall(37, 20, 47, 23); b.hall(37, 17, 50, 17)
            b.camp(["forager", "forager", "fwar"], 17, 9); b.camp(["forager", "fwar", "mystic"], 17, 26)
            b.mob("leech", 26, 9, roam: 3); b.mob("leech", 26, 26, roam: 3)
            b.camp(["fwar", "fwar", "mystic"], 31, 15); b.camp(["sentinel", "forager"], 35, 20)
            b.camp(["sentinel", "sentinel", "mystic"], 48, 8); b.camp(["sentinel", "fwar", "fwar", "mystic"], 48, 27)
            b.camp(["oorb", "sentinel", "sentinel"], 54, 18, respawn: nil)
            return b.finish(start: Vec2(5.5, 17.5))
        },
        Scenario(id: "mire2", name: "The Drowned Court", blurb: "A pillared great hall with alcoves. Arcanists hit hard from range; the Froglord comes with his whole court.",
                 levels: 11...15, maxParty: 6, objective: "uggul", templates: frogs, floor: 0x44646E, wall: 0x1B2A30) {
            var b = MapBuilder(60, 36)
            b.room(2, 15, 6, 6); b.room(10, 14, 36, 8)
            b.block(20, 17, 2, 2); b.block(30, 17, 2, 2); b.block(40, 17, 2, 2)
            b.room(14, 5, 8, 7); b.room(28, 5, 8, 7); b.room(14, 24, 8, 7); b.room(28, 24, 8, 7); b.room(49, 11, 9, 14)
            b.hall(7, 17, 10, 17); b.hall(17, 11, 17, 14); b.hall(31, 11, 31, 14); b.hall(17, 21, 17, 24); b.hall(31, 21, 31, 24)
            b.hall(45, 17, 49, 17)
            b.camp(["knight", "knight", "elder"], 15, 17); b.camp(["knight", "arcanist"], 25, 15)
            b.mob("crawler", 26, 20, roam: 4)
            b.camp(["knight", "knight", "arcanist", "elder"], 36, 18)
            b.camp(["knight", "arcanist"], 18, 8); b.camp(["cguard", "elder", "knight"], 32, 8)
            b.camp(["crawler", "crawler"], 18, 27); b.camp(["cguard", "cguard", "arcanist"], 32, 27)
            b.camp(["uggul", "cguard", "cguard", "elder", "arcanist"], 54, 18, respawn: nil)
            return b.finish(start: Vec2(4.5, 18.5))
        },
        Scenario(id: "mire3", name: "Halls of the Restless", blurb: "Undead never flee and clerics hurt them badly. The Ghoul Lord drags runners back to him.",
                 levels: 14...19, maxParty: 6, objective: "lord", templates: frogs, floor: 0x55505E, wall: 0x1E1B24) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 6, 7); b.room(12, 4, 9, 9); b.room(12, 22, 9, 9); b.room(26, 12, 9, 11)
            b.room(40, 4, 9, 9); b.room(40, 22, 9, 9); b.room(51, 13, 7, 9)
            b.hall(7, 15, 16, 12); b.hall(7, 19, 16, 22); b.hall(20, 8, 30, 12); b.hall(20, 26, 30, 22)
            b.hall(34, 14, 44, 12); b.hall(34, 20, 44, 22); b.hall(48, 8, 54, 13); b.hall(48, 26, 54, 21)
            b.camp(["skel", "skel", "ghoul"], 16, 8); b.camp(["skel", "ghoul", "shade"], 16, 26)
            b.mob("skel", 24, 9, roam: 3); b.mob("ghoul", 24, 26, roam: 3)
            b.camp(["bknight", "skel", "skel"], 29, 15); b.camp(["ghoul", "shade"], 31, 20)
            b.camp(["bknight", "bknight", "shade"], 44, 8); b.camp(["bknight", "ghoul", "ghoul", "shade"], 44, 26)
            b.camp(["lord", "bknight", "bknight"], 54, 17, respawn: nil)
            return b.finish(start: Vec2(4.5, 17.5))
        },
    ])

    // MARK: Emberdeep — volcanic caverns, levels 18-35

    static let ember = table([
        M("gob", "Cinder Goblin", 18, f: "gob", color: 0xC07040),
        M("flame", "Goblin Flamecaller", 19, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
        M("witch", "Goblin Witchdoctor", 19, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
        M("brute", "Goblin Brute", 20, f: "gob", hp: 1.35, dmg: 1.1, color: 0x905030, size: 0.44),
        M("beetle", "Magma Beetle", 18, .animal, f: "", hp: 1.2, color: 0xD04020, size: 0.4),
        M("skrit", "King Skrit", 23, f: "gob", hp: 5.5, dmg: 1.45, flees: false, immune: bossImmune, named: true, color: 0xFFD040, size: 0.58),
        M("giant", "Forge Giant", 23, .giant, f: "forge", hp: 2.2, dmg: 1.5, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.62, assist: 6),
        M("smelter", "Giant Smelter", 25, .giant, f: "forge", hp: 2, dmg: 1.35, ab: ["mobnuke"], flees: false, immune: [.charm], color: 0xD07040, size: 0.62, assist: 6),
        M("sprite", "Ember Sprite", 22, .summoned, f: "forge", hp: 0.6, ab: ["mobnuke"], flees: false, color: 0xFFB040, size: 0.28),
        M("hound", "Lava Hound", 22, .animal, f: "hound", hp: 1.0, color: 0xE05020, size: 0.36, speed: 4.8),
        M("brann", "Forgemaster Brann", 28, .giant, f: "forge", hp: 7, dmg: 1.7, ab: ["stomp"], flees: false, immune: bossImmune, named: true, summons: true, color: 0xFF4020, size: 0.8),
        M("drake", "Emberscale Drake", 29, .dragon, f: "wyrm", hp: 2, dmg: 1.3, ab: ["drakefire"], flees: false, immune: [.charm, .fear], color: 0xC03030, size: 0.5),
        M("zealot", "Emberscale Zealot", 29, f: "wyrm", hp: 0.9, ab: ["mobheal", "mobnuke"], color: 0xE08060),
        M("wguard", "Wyrmguard", 30, f: "wyrm", hp: 1.8, dmg: 1.4, flees: false, color: 0x903030, size: 0.46),
        M("vaskyr", "Vaskyr the Ember Wyrm", 34, .dragon, f: "wyrm", hp: 42, dmg: 2.6, ab: ["breath", "dragonfear"], flees: false,
          immune: [.mez, .charm, .fear, .root, .stun, .snare], named: true, summons: true, color: 0xFF2010, size: 1.15, aggro: 9, assist: 4),
    ])

    static let emberdeep = Zone(id: "emberdeep", name: "Emberdeep", blurb: "Goblin warrens, a giants' forge, and at the bottom a dragon that takes two full groups.", scenarios: [
        Scenario(id: "ember1", name: "Cinder Tunnels", blurb: "A long winding warren. Packs of four with casters; long pulls past wandering beetles. Kill King Skrit.",
                 levels: 18...23, maxParty: 6, objective: "skrit", templates: ember, floor: 0x6A4A3A, wall: 0x2A1814) {
            var b = MapBuilder(60, 36)
            b.room(2, 3, 8, 7); b.room(16, 3, 10, 8); b.room(32, 3, 10, 8); b.room(48, 5, 9, 9)
            b.room(46, 20, 11, 10); b.room(30, 22, 10, 9); b.room(14, 21, 10, 10); b.room(2, 22, 8, 9)
            b.hall(9, 6, 16, 6); b.hall(25, 7, 32, 7); b.hall(41, 7, 48, 8); b.hall(52, 13, 52, 20)
            b.hall(39, 25, 46, 25); b.hall(23, 26, 30, 26); b.hall(9, 26, 14, 26)
            b.mob("beetle", 12, 6, roam: 3)
            b.camp(["gob", "gob", "gob"], 20, 7); b.camp(["gob", "flame", "witch"], 36, 7)
            b.mob("brute", 29, 7, roam: 3)
            b.camp(["brute", "gob", "flame", "witch"], 52, 9)
            b.camp(["brute", "brute", "flame"], 51, 25); b.mob("beetle", 48, 22, roam: 3); b.mob("beetle", 54, 28, roam: 3)
            b.camp(["gob", "gob", "flame", "witch"], 35, 26); b.camp(["brute", "brute", "witch", "flame"], 18, 26)
            b.camp(["skrit", "brute", "brute", "witch"], 5, 26, respawn: nil)
            return b.finish(start: Vec2(5.5, 6.5))
        },
        Scenario(id: "ember2", name: "The Giants' Forge", blurb: "Few monsters, each one a wall of hit points that stomps and stuns. Slow them or bleed mana. Kill Forgemaster Brann.",
                 levels: 22...28, maxParty: 6, objective: "brann", templates: ember, floor: 0x5A4040, wall: 0x241414) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 7, 8); b.room(13, 6, 20, 24); b.room(40, 4, 16, 12); b.room(40, 22, 16, 11)
            b.block(19, 12, 3, 3); b.block(19, 21, 3, 3); b.block(26, 12, 3, 3); b.block(26, 21, 3, 3)
            b.hall(8, 18, 13, 18); b.hall(32, 10, 40, 10); b.hall(32, 26, 40, 26)
            b.mob("giant", 16, 9); b.mob("giant", 16, 26); b.mob("giant", 24, 18, roam: 4)
            b.camp(["giant", "sprite"], 30, 8); b.camp(["giant", "sprite"], 30, 27)
            b.camp(["hound", "hound", "hound", "hound"], 46, 27); b.camp(["smelter", "hound", "hound"], 53, 26)
            b.camp(["smelter", "giant"], 43, 9)
            b.camp(["brann", "smelter", "sprite", "sprite"], 52, 9, respawn: nil)
            return b.finish(start: Vec2(5.5, 18.5))
        },
        Scenario(id: "ember3", name: "RAID: The Wyrm's Roost", blurb: "Twelve adventurers. Vaskyr breathes fire on everyone, roars the raid into a panicked run, and cannot be controlled. Chain the big heals.",
                 levels: 28...35, maxParty: 12, objective: "vaskyr", templates: ember, floor: 0x503030, wall: 0x200C0C) {
            var b = MapBuilder(62, 40)
            b.room(2, 17, 7, 7); b.room(14, 12, 14, 16); b.room(34, 6, 25, 28)
            b.hall(8, 20, 14, 20); b.hall(27, 19, 34, 19, w: 3)
            b.camp(["drake", "zealot", "zealot"], 18, 15); b.camp(["drake", "wguard"], 18, 25)
            b.camp(["wguard", "wguard", "zealot"], 25, 20)
            b.camp(["drake", "drake"], 38, 10); b.camp(["drake", "drake"], 38, 30)
            b.camp(["wguard", "zealot", "zealot"], 40, 20)
            b.mob("vaskyr", 52, 20, respawn: nil)
            return b.finish(start: Vec2(5.5, 20.5))
        },
    ])
}
