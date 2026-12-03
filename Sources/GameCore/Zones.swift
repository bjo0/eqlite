import Foundation

public struct MobTemplate {
    public let key: String
    public let name: String
    public var level: Int
    public let kind: MobKind
    public let faction: String          // monsters of one faction help each other; "" helps nobody
    public var hp: Double, dmg: Double  // multipliers on the level baseline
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
    /// The share of a blow's damage it takes, and of a spell's. 1 is ordinary; a stone thing takes
    /// little from weapons, a mirrored one little from spells.
    public var weapon = 1.0, magic = 1.0
    /// Health it gets back every second, fighting or not, for each of its levels.
    public var mend = 0.0
    /// Health it gets back every second for each of its levels, but only while under half its health:
    /// a wall in the middle of the fight that only enough damage at once breaks through.
    public var rally = 0.0
    /// The share of a spell's damage it shrugs off, by element. Below zero it is hurt more. A
    /// status spell of that element is also resisted more (or less) often: see `Simulation.resisted`.
    public var resist: [Element: Double] = [:]
    /// Others it calls to its side each time it loses another quarter of its health: which kind, and how many.
    public var calls: (key: String, count: Int)?
    /// The enemy it belongs to, for gear made against that enemy (see `Bane`).
    public var bane: String?

    /// What the one looking at it should know before choosing who to bring, in plain words.
    public var traits: [String] {
        var t: [String] = []
        if weapon < 0.75 { t.append("weapons barely mark it") }
        if magic < 0.75 { t.append("spells slide off it") }
        if mend > 0 { t.append("closes its own wounds") }
        if rally > 0 { t.append("heals itself fast once under half its health") }
        if calls != nil { t.append("calls others to it as it weakens") }
        if bane != nil { t.append("commission gear is made against it") }
        let shrugs = Element.allCases.filter { (resist[$0] ?? 0) >= 0.2 }.map { $0.label }
        if !shrugs.isEmpty { t.append("shrugs off " + shrugs.joined(separator: " and ")) }
        let weak = Element.allCases.filter { (resist[$0] ?? 0) < 0 }.map { $0.label }
        if !weak.isEmpty { t.append("weak to " + weak.joined(separator: " and ")) }
        let names: [(StatusKind, String)] = [(.mez, "mesmerized"), (.slow, "slowed"), (.root, "rooted"), (.snare, "snared"), (.stun, "stunned"), (.fear, "frightened"), (.charm, "charmed")]
        let no = names.filter { immune.contains($0.0) }.map { $0.1 }
        if !no.isEmpty { t.append("cannot be " + no.joined(separator: ", ")) }
        return t
    }
}

public struct Scenario: Identifiable {
    public let id: String
    public let name: String
    public let blurb: String
    public let levels: ClosedRange<Int>
    public let maxParty: Int
    public let objective: String        // template key that must die
    public var templates: [String: MobTemplate]
    public let floor: UInt32, wall: UInt32
    /// Trials only: the class each seat was built for. One seat is a solo trial, two a duo, three a trio.
    public var classes: [ClassKind] = []
    /// Other classes that may take each seat instead, seat by seat. Empty: only the class it was built for.
    public var alts: [[ClassKind]] = []
    /// Companions the trial supplies. They fight beside you, and the trial is lost if one dies.
    public var wards: [Ward] = []
    /// Loot item id of the class gear a solo trial gives for winning it. Found nowhere else.
    public var reward: String?
    /// A duo's gear: one piece for each seat, in seat order, each for the classes that seat takes.
    public var seatRewards: [String] = []
    /// Everything winning gives, solo or seat by seat.
    public var prizes: [String] { (reward.map { [$0] } ?? []) + seatRewards }
    /// A scenario that must have been won (by anyone in the guild) before this one is offered.
    public var requires: String?
    /// How many times the guild has won this before, for a repeatable commission: each rank makes its
    /// monsters tougher and its prize stronger (see `ranked`).
    public var rank = 0
    /// Endgame fights that take only the group: nobody along as a helper outside it.
    public var noHelpers: Bool { World.noHelpers.contains(id) }
    /// This commission at a rank: monsters a fifth tougher and a tenth harder-hitting for each win before.
    public func ranked(_ r: Int) -> Scenario {
        var s = self
        s.rank = r
        s.templates = templates.mapValues { var m = $0; m.hp *= 1 + 0.2 * Double(r); m.dmg *= 1 + 0.1 * Double(r); return m }
        return s
    }
    /// Classes this place is kinder to than most, for the adventure screen. Empty: nothing out of the ordinary.
    public var suits: [ClassKind] = []
    public let build: () -> Layout
    public var solo: Bool { classes.count == 1 }
    public var objectiveName: String { templates[objective]?.name ?? objective }
    /// The classes that may sit in each seat.
    public var seats: [[ClassKind]] { classes.indices.map { [classes[$0]] + ($0 < alts.count ? alts[$0] : []) } }
    /// Whether these adventurers can each take a seat of their own. Any party may enter a scenario that is not a trial.
    public func admits(_ party: [ClassKind]) -> Bool {
        if classes.isEmpty { return true }
        func place(_ i: Int, _ free: [[ClassKind]]) -> Bool {
            if i == party.count { return true }
            return free.indices.contains { j in
                guard free[j].contains(party[i]) else { return false }
                var rest = free; rest.remove(at: j)
                return place(i + 1, rest)
            }
        }
        return place(0, seats)
    }
}

public struct Ward {
    public let name: String
    public let cls: ClassKind
    public let level: Int
    public init(_ name: String, _ cls: ClassKind, _ level: Int) { self.name = name; self.cls = cls; self.level = level }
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

func M(_ key: String, _ name: String, _ lv: Int, _ kind: MobKind = .humanoid, f: String, hp: Double = 1, dmg: Double = 1,
               ab: [String] = [], flees: Bool = true, immune: Set<StatusKind> = [], named: Bool = false, summons: Bool = false,
               color: UInt32, size: Double = 0.38, aggro: Double = 5.5, assist: Double = 5, speed: Double = 4.3,
               weapon: Double = 1, magic: Double = 1, mend: Double = 0,
               resist: [Element: Double]? = nil, calls: (String, Int)? = nil) -> MobTemplate {
    var t = MobTemplate(key: key, name: name, level: lv, kind: kind, faction: f, hp: hp, dmg: dmg, abilities: ab,
                flees: flees && kind != .undead, immune: immune, named: named, summons: summons, color: color,
                size: named ? max(size, 0.48) : size, aggro: aggro, assist: assist, speed: speed, xp: named ? 4 : 1)
    t.weapon = weapon; t.magic = magic; t.mend = mend
    // Things born in the fire, the drowned dead, and the frogs of the mire each have an element of their own.
    if (kind == .giant && f == "forge") || kind == .dragon || kind == .summoned || f == "hound" { t.resist = [.fire: 0.5, .cold: -0.3] }
    else if f == "dead" { t.resist = [.cold: 0.4, .fire: -0.25] }
    else if f == "frog" { t.resist = [.poison: 0.4, .disease: 0.4] }
    if let r = resist { t.resist = r }
    if let c = calls { t.calls = (c.0, c.1) }
    return t
}

func table(_ t: [MobTemplate]) -> [String: MobTemplate] { Dictionary(uniqueKeysWithValues: t.map { ($0.key, $0) }) }

public enum World {
    public static let zones: [Zone] = [tuskhold, mirefang, emberdeep, reach, rimefall, sallowmere, wyrmspine]

    public static func scenario(_ id: String) -> Scenario? {
        for z in zones + trials { if let s = z.scenarios.first(where: { $0.id == id }) { return s } }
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
        M("krag", "Warlord Krag", 10, f: "orc", hp: 4, dmg: 1.4, flees: false, immune: bossImmune, named: true, color: 0xB03030, size: 0.6),
    ])

    static let tuskhold = Zone(id: "tuskhold", name: "Tuskhold", blurb: "An orc hill fort above the farmlands. Where every adventurer learns to pull one at a time.", scenarios: [
        Scenario(id: "tusk1", name: "The Lower Slope", blurb: "Lone pawns and wolves: you can start this alone. Scout Rukk has company, so bring a friend at level 6.",
                 levels: 1...3, maxParty: 6, objective: "rukk", templates: orcs, floor: 0x5C7A3E, wall: 0x2F4A22) {
            var b = MapBuilder(48, 30, open: true, seed: 11)
            b.scatter(45)
            b.mob("wolf", 9, 8, roam: 5); b.mob("wolf", 10, 22, roam: 5); b.mob("snake", 14, 15, roam: 3)
            b.mob("pawn", 16, 10); b.mob("pawn", 18, 21); b.mob("pawn", 22, 15, roam: 4)
            b.mob("pawn", 27, 8); b.mob("pawn", 28, 23)
            b.mob("grunt", 33, 15, roam: 5); b.mob("gwolf", 36, 6, roam: 5)
            b.camp(["grunt", "pawn"], 38, 20)
            b.camp(["rukk", "pawn"], 44, 14, respawn: nil)
            b.prop("tusk1.marker", .sign, "Boundary Stone", 12, 11, note: "marker")
            b.prop("tusk1.box", .chest, "Rukk's Strongbox", 37, 16, needs: .has("boxkey", 1), refusal: "The strongbox is locked. One of the orcs below must carry the key.", acts: [.item("orders")])
            return b.finish(start: Vec2(3.5, 15.5))
        },
        Scenario(id: "tusk2", name: "Trainer's Hill", blurb: "Pairs, some with shamans who heal. Stun the healer, or kill it first. Kill Taskmaster Vorg.",
                 levels: 3...6, maxParty: 6, objective: "vorg", templates: orcs, floor: 0x657F45, wall: 0x3A3A2A) {
            var b = MapBuilder(54, 34, open: true, seed: 23)
            b.scatter(40)
            b.block(20, 6, 2, 9); b.block(34, 19, 2, 9)
            b.mob("bear", 10, 8, roam: 5); b.mob("bear", 9, 26, roam: 5)
            b.mob("legion", 15, 17)
            b.camp(["legion", "oshm"], 27, 9); b.camp(["legion", "legion"], 27, 26)
            b.mob("legion", 30, 17, roam: 7)
            b.camp(["cent", "oshm"], 40, 8); b.camp(["cent", "legion"], 42, 26)
            b.camp(["vorg", "cent", "oshm"], 49, 17, respawn: nil)
            b.prop("tusk2.cairn", .sign, "Cairn", 24, 4, note: "cairn")
            b.prop("tusk2.drill", .sign, "Drill Post", 37, 16, note: "drill")
            b.prop("tusk2.shield", .lever, "Shield Peg", 44, 30); b.prop("tusk2.horn", .lever, "Horn Peg", 46, 30); b.prop("tusk2.spear", .lever, "Spear Peg", 48, 30)
            b.prop("tusk2.jory", .cage, "Stockade Cage", 46, 32, talk: "jory", needs: .flag("solved.tusk2.pegs"), refusal: "The cage is pegged shut three ways. A boy inside whispers: \"The pegs! There's an order, it's on the drill post!\"")
            b.puzzle("tusk2.pegs", "The stockade pegs", .order, ["tusk2.shield", "tusk2.spear", "tusk2.horn"],
                     solve: [.say("The last peg slides free and the cage door drops open.")],
                     fail: [.say("A horn sounds from the stockade wall!"), .spawn("legion", 43, 28), .spawn("legion", 49, 28)])
            return b.finish(start: Vec2(3.5, 17.5))
        },
        Scenario(id: "tusk3", name: "The Warlord's Hall", blurb: "Indoors. Tight rooms, a wanderer in the hall, and a warlord with a healer and a guard who cannot be mesmerized himself.",
                 levels: 6...10, maxParty: 6, objective: "krag", templates: orcs, floor: 0x6B5B45, wall: 0x2A241C) {
            var b = MapBuilder(56, 36)
            b.room(2, 15, 7, 6); b.room(14, 14, 8, 8); b.room(27, 4, 9, 8); b.room(27, 24, 9, 8); b.room(40, 13, 13, 10)
            b.hall(8, 17, 14, 17); b.hall(21, 16, 31, 11); b.hall(21, 19, 31, 24); b.hall(31, 17, 40, 17)
            b.camp(["ocent", "oshm2"], 18, 18)
            b.mob("oleg", 26, 17, roam: 4)
            b.camp(["oleg", "ocent"], 31, 7)
            b.camp(["oleg", "oleg", "oshm2"], 31, 28)
            b.camp(["oguard", "oguard"], 42, 17)
            b.camp(["krag", "oshm2", "oguard"], 49, 17, respawn: nil)
            b.room(14, 26, 7, 5); b.hall(17, 22, 17, 25)
            b.door("tusk3.vault", "The vault door", 17, 23, 2, 1)
            b.prop("tusk3.boast1", .sign, "Daubed Wall", 28, 5, note: "boast1"); b.prop("tusk3.boast2", .sign, "Daubed Wall", 28, 30, note: "boast2")
            b.prop("tusk3.wolf", .banner, "Wolf Banner", 15, 15); b.prop("tusk3.tower", .banner, "Tower Banner", 20, 15)
            b.prop("tusk3.sheaf", .banner, "Sheaf Banner", 15, 20); b.prop("tusk3.bear", .banner, "Bear Banner", 20, 20)
            b.prop("tusk3.pay", .chest, "Pay Chest", 17, 29, acts: [.item("ingot"), .loot("q.kragcloak"), .note("paychit")])
            b.prop("tusk3.reckoning", .sign, "Krag's Shield-Rack", 51, 14, note: "reckoning")
            b.puzzle("tusk3.banners", "The warlord's banners", .order, ["tusk3.wolf", "tusk3.bear", "tusk3.sheaf", "tusk3.tower"],
                     solve: [.open("tusk3.vault"), .spawn("oguard", 15, 28), .spawn("oguard", 19, 28), .say("Something heavy moves in the wall to the south.")],
                     fail: [.say("The banners snap back on their poles. Boots in the hall!"), .spawn("oleg", 22, 17)])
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
        Scenario(id: "mire1", name: "Upper Causeways", blurb: "Pairs and trios with healers, leeches in the corridors. Kill Tidecaller Oorb.",
                 levels: 8...12, maxParty: 6, objective: "oorb", templates: frogs, floor: 0x4A6A6A, wall: 0x1F2E33) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 7, 7); b.room(13, 5, 10, 9); b.room(13, 22, 10, 9); b.room(28, 13, 10, 10)
            b.room(43, 4, 10, 9); b.room(43, 23, 10, 9); b.room(50, 14, 8, 8)
            b.hall(8, 16, 17, 13); b.hall(8, 19, 17, 22); b.hall(22, 9, 32, 13); b.hall(22, 26, 32, 22)
            b.hall(37, 15, 47, 12); b.hall(37, 20, 47, 23); b.hall(37, 17, 50, 17)
            b.camp(["forager", "fwar"], 17, 9); b.camp(["forager", "mystic"], 17, 26)
            b.mob("leech", 26, 9, roam: 3); b.mob("leech", 26, 26, roam: 3)
            b.camp(["fwar", "fwar", "mystic"], 31, 15); b.camp(["sentinel", "forager"], 35, 20)
            b.camp(["sentinel", "mystic"], 48, 8); b.camp(["sentinel", "fwar", "mystic"], 48, 27)
            b.camp(["oorb", "sentinel", "sentinel"], 54, 18, respawn: nil)
            b.room(28, 2, 8, 5); b.hall(30, 7, 30, 8)
            b.door("mire1.cistern", "The cistern door", 30, 7, 2, 2)
            b.prop("mire1.ebb", .sign, "Office of Ebb", 14, 6, note: "ebb"); b.prop("mire1.flood", .sign, "Office of Flood", 14, 29, note: "flood")
            b.prop("mire1.slack", .sign, "Office of Slack", 51, 5, note: "slack")
            b.prop("mire1.high", .stone, "Stone of High Water", 29, 14); b.prop("mire1.ebbs", .stone, "Stone of Ebb", 36, 14)
            b.prop("mire1.floods", .stone, "Stone of Flood", 29, 21); b.prop("mire1.low", .stone, "Stone of Low Water", 36, 21)
            b.prop("mire1.oolu", .person, "Oolu the Unsung", 31, 3, talk: "oolu")
            b.prop("mire1.chest", .chest, "Cistern Coffer", 34, 3, acts: [.loot("q.pendant")])
            b.puzzle("mire1.dial", "The tide stones", .order, ["mire1.ebbs", "mire1.low", "mire1.floods", "mire1.high"],
                     solve: [.open("mire1.cistern"), .say("Water runs somewhere behind the north wall, and a door you had taken for stone stands open.")],
                     fail: [.say("The water answers wrongly. Something slides out of the channel."), .spawn("leech", 31, 18), .spawn("leech", 34, 18)])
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
            b.room(41, 5, 6, 6); b.hall(43, 11, 43, 13)
            b.door("mire2.vault", "The petitioners' vault", 43, 12, 2, 1)
            b.prop("mire2.plaque", .sign, "Usher's Plaque", 11, 15, note: "petition")
            b.prop("mire2.p1", .plate, "Worn Flagstone", 21, 15); b.prop("mire2.p2", .plate, "Worn Flagstone", 31, 15); b.prop("mire2.p3", .plate, "Worn Flagstone", 41, 15)
            b.prop("mire2.chest", .chest, "Seal Casket", 44, 6, acts: [.item("seal"), .loot("q.sash"), .note("compact")])
            b.puzzle("mire2.plates", "The audience floor", .together(9), ["mire2.p1", "mire2.p2", "mire2.p3"],
                     solve: [.open("mire2.vault"), .say("All three flagstones stay down. A door opens in the north wall of the hall.")])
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
            b.room(27, 1, 7, 5); b.hall(29, 6, 29, 7)
            b.door("mire3.oratory", "The oratory door", 29, 6, 2, 2, needs: .any([.active("restless"), .done("restless")]), refusal: "The door is sealed with a river over a flame. It wants a word you do not have.")
            b.prop("mire3.confession", .sign, "The Regent's Altar", 30, 1, note: "confession")
            b.prop("mire3.roll", .sign, "The Court Roll", 47, 5, note: "courtroll")
            for (i, x) in [28, 29, 31, 32, 30].enumerated() { b.prop("mire3.c\(i)", .candle, "Vigil Candle", x, i == 4 ? 4 : (i == 0 || i == 3 ? 3 : 2)) }
            b.puzzle("mire3.candles", "The vigil", .lights(["mire3.c0": ["mire3.c1", "mire3.c4"], "mire3.c1": ["mire3.c0", "mire3.c2"], "mire3.c2": ["mire3.c1", "mire3.c3"],
                                                              "mire3.c3": ["mire3.c2", "mire3.c4"], "mire3.c4": ["mire3.c3", "mire3.c0"]]),
                     ["mire3.c0", "mire3.c1", "mire3.c2", "mire3.c3", "mire3.c4"],
                     solve: [.weaken("lord", 0.15), .say("Five flames stand steady. Far off in the halls something old feels itself remembered, and is the weaker for it.")])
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
        M("vaskyr", "Vaskyr the Ember Wyrm", 32, .dragon, f: "wyrm", hp: 6.5, dmg: 1.2, ab: ["breath", "dragonfear"], flees: false,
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
            b.room(28, 13, 9, 6); b.hall(33, 19, 33, 21)
            b.camp(["witch", "flame"], 34, 17)
            b.prop("ember1.wall", .sign, "Sooted Wall", 28, 13, note: "backwards")
            b.prop("ember1.board", .sign, "The King's Knot-Board", 8, 23, note: "knotboard")
            b.prop("ember1.stone", .idol, "Idol of the Stone", 29, 15); b.prop("ember1.chain", .idol, "Idol of the Chain", 31, 14); b.prop("ember1.scale", .idol, "Idol of the Scale", 33, 14)
            b.prop("ember1.bell", .idol, "Idol of the Bell", 35, 15); b.prop("ember1.flame", .idol, "Idol of the Flame", 30, 17)
            b.prop("ember1.chest", .chest, "Offering Bowl", 32, 16, needs: .flag("solved.ember1.idols"), refusal: "The bowl is hot enough to blister. The idols are still singing into it.", acts: [.loot("q.idol")])
            b.puzzle("ember1.idols", "The five idols", .order, ["ember1.bell", "ember1.chain", "ember1.flame", "ember1.scale", "ember1.stone"],
                     solve: [.say("The long note under the mountain falters. For a moment the tunnels are only tunnels.")],
                     fail: [.say("The idols shriek. Goblins come running!"), .spawn("gob", 33, 20), .spawn("gob", 34, 20), .spawn("brute", 34, 21)])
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
            b.prop("ember2.slate", .sign, "Shift-Slate", 14, 18, note: "slate")
            b.prop("ember2.roster", .sign, "The Relief Roster", 54, 5, note: "roster")
            b.prop("ember2.cradle", .brazier, "The First Fire", 24, 10, needs: .all([.stage("firstfire", 1), .not(.flag("slain.vaskyr"))]),
                   refusal: "Under the grate of the first crucible something the size of a wine cask glows without burning. It ticks, like a kettle deciding. It is not yours to lift.",
                   acts: [.item("firstfire"), .say("It comes out of the coals as if it had been waiting to be lifted. It is warm as bread and the weight of a sleeping child, and it turns, slowly, toward whoever is speaking. Behind you the other three crucibles sink to a sullen red.")])
            b.prop("ember2.k1", .brazier, "First Crucible", 23, 13); b.prop("ember2.k2", .brazier, "Second Crucible", 23, 22)
            b.prop("ember2.k3", .brazier, "Third Crucible", 30, 13); b.prop("ember2.k4", .brazier, "Fourth Crucible", 30, 22)
            b.puzzle("ember2.crucibles", "The four crucibles", .lights(["ember2.k1": ["ember2.k2", "ember2.k3"], "ember2.k2": ["ember2.k4"], "ember2.k3": ["ember2.k4"], "ember2.k4": ["ember2.k1"]]),
                     ["ember2.k1", "ember2.k2", "ember2.k3", "ember2.k4"],
                     solve: [.loot("q.chainlink"), .weaken("brann", 0.1), .say("All four crucibles roar. The forge is drawing again, and something far below is the cooler for it. A link of the old chain glows in the nearest coals.")])
            return b.finish(start: Vec2(5.5, 18.5))
        },
        Scenario(id: "ember3", name: "The Wyrm's Roost", blurb: "Your own group and nobody else: there is no raid to hide in. Vaskyr breathes fire on everyone, roars you into a panicked run, and cannot be controlled. Ring the bells, light the crucibles below first, and chain the big heals.",
                 levels: 28...35, maxParty: 6, objective: "vaskyr", templates: ember, floor: 0x503030, wall: 0x200C0C) {
            var b = MapBuilder(62, 40)
            b.room(2, 17, 7, 7); b.room(14, 12, 14, 16); b.room(34, 6, 25, 28)
            b.hall(8, 20, 14, 20); b.hall(27, 19, 34, 19, w: 3)
            b.camp(["drake", "zealot", "zealot"], 18, 15); b.camp(["drake", "wguard"], 18, 25)
            b.camp(["wguard", "wguard", "zealot"], 25, 20)
            b.camp(["drake", "drake"], 38, 10); b.camp(["drake", "drake"], 38, 30)
            b.camp(["wguard", "zealot", "zealot"], 40, 20)
            b.mob("vaskyr", 52, 20, respawn: nil)
            b.prop("ember3.clause", .sign, "Bronze Doorframe", 13, 20, note: "clause")
            b.prop("ember3.nix", .person, "A Hooded Goblin", 3, 18, talk: "nix", needs: .any([.active("firstfire"), .done("firstfire")]),
                   refusal: "A hooded goblin sits against the wall with her red hands open in her lap. She looks at each of you in turn and says nothing. It is not time.")
            b.prop("ember3.chain", .stone, "The Slack Chain", 26, 26, needs: .has("firstfire", 1),
                   refusal: "One link of the great chain, as long as a man, lying slack across the floor and away into the dark. There is nothing in your hands that it wants.",
                   acts: [.flag("end.returned"), .flag("debt.settled"), .depart("vaskyr"), .loot("q.scale"),
                          .say("You lay the First Fire on the slack chain and step back. Nothing rings. From the far dark comes a sound you have heard through rock for a long time and never this close: I am here. Then a great head, lowered with terrible care. She takes it up in her mouth as a cat takes a kitten, and it cracks, and the note it has been answering for three hundred years stops in the middle. She does not look at you. A scale the size of a shield slides from her flank as she turns, and then the Roost is only a cave with a broken chain in it.")])
            b.prop("ember3.crown", .bell, "Bell of the Crown", 15, 13); b.prop("ember3.sheaf", .bell, "Bell of the Sheaf", 26, 13); b.prop("ember3.coin", .bell, "Bell of the Coin", 20, 27)
            b.puzzle("ember3.bells", "The tithe bells", .chain(9), ["ember3.sheaf", "ember3.coin", "ember3.crown"],
                     solve: [.strip("vaskyr", "dragonfear"), .say("The third bell is answered from the dark: a sound like a name being admitted to. Vaskyr's roar will hold no terror for you now.")],
                     fail: [.say("The bells jangle and die. Wings shift in the dark."), .spawn("drake", 27, 19)])
            return b.finish(start: Vec2(5.5, 20.5))
        },
    ])

    // MARK: The Sundered Reach — three places off the main road that the usual group is wrong for, levels 10-29

    static let wildOnes: Set<StatusKind> = [.mez, .slow]
    static let stoneOnes: Set<StatusKind> = [.mez, .charm, .fear, .slow]
    static let glassOnes: Set<StatusKind> = [.mez, .slow, .root, .snare, .charm]

    static let sundered = table([
        M("stag", "Antler Stag", 10, .animal, f: "herd", flees: true, immune: wildOnes, color: 0xA8845A, size: 0.42, speed: 5.0),
        M("boar", "Tusked Boar", 11, .animal, f: "herd", hp: 1.25, dmg: 2.6, flees: false, immune: wildOnes, color: 0x6A4A3A, size: 0.4, speed: 4.8),
        M("dwolf", "Dire Wolf", 11, .animal, f: "pack", hp: 0.9, dmg: 2.8, flees: false, immune: wildOnes, color: 0x5A5A66, size: 0.38, speed: 5.4),
        M("gbear", "Grizzled Bear", 12, .animal, f: "", hp: 1.5, dmg: 1.15, flees: false, immune: wildOnes, color: 0x7A5230, size: 0.5),
        M("lynx", "Wood Lynx", 12, .animal, f: "pack", hp: 0.8, dmg: 3.2, flees: false, immune: wildOnes, color: 0xC0A070, size: 0.32, speed: 5.6),
        M("greymane", "Old Greymane", 14, .animal, f: "pack", hp: 4.5, dmg: 1.6, flees: false, immune: bossImmune, named: true, color: 0xB8B8C8, size: 0.6, speed: 5.4),

        M("shard", "Slag Shard", 16, .summoned, f: "slag", hp: 1.0, flees: false, immune: stoneOnes, color: 0x8A8078, size: 0.3, speed: 3.8, weapon: 0.08, mend: 1.1),
        M("golem", "Quarry Golem", 17, .summoned, f: "slag", hp: 1.4, dmg: 1.0, flees: false, immune: stoneOnes, color: 0x9A9088, size: 0.5, speed: 3.3, weapon: 0.08, mend: 1.1),
        M("cutter", "Stonecutter", 18, .summoned, f: "slag", hp: 1.2, dmg: 1.15, flees: false, immune: stoneOnes, color: 0xB0A090, size: 0.44, speed: 3.5, weapon: 0.08, mend: 1.1),
        M("hulk", "Basalt Hulk", 19, .summoned, f: "slag", hp: 1.8, dmg: 1.1, ab: ["stomp"], flees: false, immune: stoneOnes, color: 0x5A5560, size: 0.6, speed: 3.0, weapon: 0.08, mend: 1.1),
        M("heart", "The Quarry Heart", 21, .summoned, f: "slag", hp: 2.4, dmg: 1.05, flees: false, immune: bossImmune.union(stoneOnes), named: true, color: 0xE0B060, size: 0.7, speed: 3.0, weapon: 0.08, mend: 1.1),

        M("page", "Glasswrought Page", 24, f: "glass", hp: 0.85, dmg: 1.3, flees: false, immune: glassOnes, color: 0xA8D0E0, magic: 0.2, mend: 2.2),
        M("duelist", "Glasswrought Duelist", 25, f: "glass", dmg: 1.55, flees: false, immune: glassOnes, color: 0x88B8D8, magic: 0.2, mend: 2.2),
        M("chanter", "Glasswrought Chanter", 25, f: "glass", hp: 0.75, ab: ["mobheal", "mobnuke"], flees: false, immune: glassOnes, color: 0xD0C0F0, magic: 0.2, mend: 2.2),
        M("warden", "Mirror Warden", 27, f: "glass", hp: 1.3, dmg: 1.6, flees: false, immune: glassOnes, color: 0x6090B0, size: 0.44, magic: 0.2, mend: 2.2),
        M("queen", "The Silvered Queen", 29, f: "glass", hp: 4, dmg: 1.3, ab: ["mobnuke"], flees: false, immune: bossImmune.union(glassOnes), named: true, color: 0xF0F0FF, size: 0.6, magic: 0.2, mend: 2.2),
    ])

    static let reach = Zone(id: "reach", name: "The Sundered Reach", blurb: "Three places off the main road where the usual group is the wrong one. Look at what lives there before you choose who goes.", scenarios: [
        Scenario(id: "reach1", name: "The Antler Wood", blurb: "Beasts in packs, too wild to mesmerize and too quick to outrun. They leave druids and rangers alone until provoked, and an animal can be charmed, snared or rooted. Kill Old Greymane.",
                 levels: 10...14, maxParty: 6, objective: "greymane", templates: sundered, floor: 0x4E6A3A, wall: 0x263A1E,
                 suits: [.druid, .ranger]) {
            var b = MapBuilder(56, 34, open: true, seed: 41)
            b.scatter(70)
            b.block(18, 10, 3, 6); b.block(30, 20, 3, 6); b.block(40, 6, 2, 7)
            b.mob("stag", 11, 9, roam: 5, respawn: 900); b.mob("stag", 12, 25, roam: 5, respawn: 900)
            b.camp(["boar", "boar", "boar"], 17, 19, respawn: 900); b.camp(["dwolf", "dwolf", "dwolf", "lynx"], 24, 8, respawn: 900)
            b.mob("gbear", 25, 24, roam: 4, respawn: 900)
            b.camp(["dwolf", "dwolf", "lynx", "lynx"], 33, 14, respawn: 900); b.camp(["boar", "boar", "boar", "stag"], 36, 28, respawn: 900)
            b.mob("gbear", 42, 18, roam: 4, respawn: 900)
            b.camp(["lynx", "lynx", "dwolf", "dwolf"], 45, 8, respawn: 900); b.camp(["dwolf", "dwolf", "dwolf", "lynx"], 46, 27, respawn: 900)
            b.camp(["greymane", "dwolf", "dwolf", "lynx"], 52, 17, respawn: nil)
            b.prop("reach1.blaze", .sign, "The Blazed Oak", 28, 17, note: "blaze")
            return b.finish(start: Vec2(3.5, 17.5))
        },
        Scenario(id: "reach2", name: "The Slag Quarry", blurb: "Walking stone. Weapons barely mark it and it cannot be slowed or mesmerized, but it is slow on its feet and spells bite it as deep as anything. Root it, burn it, keep moving. Kill the Quarry Heart.",
                 levels: 16...21, maxParty: 6, objective: "heart", templates: sundered, floor: 0x6A6660, wall: 0x2C2A28,
                 suits: [.wizard, .magician, .necromancer, .druid]) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 8, 8); b.room(14, 4, 14, 12); b.room(14, 21, 14, 12); b.room(33, 11, 12, 14); b.room(49, 12, 9, 12)
            b.hall(9, 16, 14, 12); b.hall(9, 19, 14, 24); b.hall(27, 10, 33, 15); b.hall(27, 26, 33, 21); b.hall(44, 18, 49, 18, w: 3)
            b.block(20, 9, 2, 2); b.block(20, 26, 2, 2); b.block(38, 17, 2, 2)
            b.mob("shard", 17, 7, roam: 3, respawn: 900); b.camp(["golem", "shard"], 23, 12, respawn: 900)
            b.mob("shard", 17, 30, roam: 3, respawn: 900); b.camp(["golem", "cutter"], 23, 24, respawn: 900)
            b.camp(["cutter", "shard", "shard"], 36, 14, respawn: 900); b.camp(["hulk", "golem"], 41, 21, respawn: 900)
            b.mob("cutter", 36, 22, roam: 3, respawn: 900)
            b.camp(["heart", "cutter"], 54, 18, respawn: nil)
            b.prop("reach2.yard", .sign, "The Stacked Stones", 34, 12, note: "stoneyard"); b.prop("reach2.face", .sign, "The Quarry Face", 56, 13, note: "quarryface")
            return b.finish(start: Vec2(5.5, 18.5))
        },
        Scenario(id: "reach3", name: "The Mirror Halls", blurb: "A court of living glass. Spells slide off it: no mesmerizing, no slowing, no rooting, and a fire bolt does a fifth of its work. What is left is steel, fists and someone to hold the second one. Kill the Silvered Queen.",
                 levels: 24...29, maxParty: 6, objective: "queen", templates: sundered, floor: 0x586878, wall: 0x1C2630,
                 suits: [.monk, .rogue, .ranger, .paladin, .shadowKnight, .warrior]) {
            var b = MapBuilder(60, 36)
            b.room(2, 15, 7, 7); b.room(13, 12, 12, 12); b.room(29, 3, 11, 10); b.room(29, 23, 11, 10); b.room(44, 12, 14, 12)
            b.hall(8, 18, 13, 18); b.hall(24, 15, 31, 12); b.hall(24, 20, 31, 23); b.hall(39, 8, 46, 12); b.hall(39, 28, 46, 23)
            b.block(18, 17, 2, 2); b.block(50, 17, 2, 2)
            b.camp(["page", "duelist"], 16, 14, respawn: 900); b.camp(["page", "chanter"], 21, 21, respawn: 900)
            b.camp(["duelist", "duelist", "chanter"], 34, 7, respawn: 900); b.mob("page", 28, 15.5, roam: 2, respawn: 900)
            b.camp(["warden", "duelist", "page"], 34, 28, respawn: 900); b.mob("duelist", 28, 20.5, roam: 2, respawn: 900)
            b.camp(["warden", "warden", "chanter"], 47, 15, respawn: 900)
            b.camp(["queen", "warden", "chanter"], 55, 19, respawn: nil)
            b.prop("reach3.bench", .sign, "The Physicians' Bench", 30, 4, note: "bench"); b.prop("reach3.mirror", .sign, "The Queen's Glass", 56, 13, note: "queensglass")
            return b.finish(start: Vec2(5.5, 18.5))
        },
    ])
}
