import Foundation

// To-do 20: what lies past the Wyrm's Roost. Three places for levels 35 to 50: leveling dungeons
// that dress a guild for the dragon at the end of each, and five raids for fourteen at level 50
// (to-do 58): a ladder, each rung a different question and each dropping what helps with the next. The fights are
// in the manner of the great set pieces of the game this imitates (the two old dragons, the
// dragons of the jungle continent, the temple of dragons on the ice), under our own names.

extension World {
    static let frostOnes: [Element: Double] = [.cold: 0.5, .fire: -0.3]
    static let rotOnes: [Element: Double] = [.poison: 0.5, .disease: 0.4, .cold: -0.25]
    static let graveOnes: [Element: Double] = [.cold: 0.4, .magic: 0.3, .fire: -0.3]
    static let wyrmImmune: Set<StatusKind> = [.mez, .charm, .fear, .root, .stun, .snare]
    /// The dragons no slow will take on: their rungs have to be out-healed or out-lasted as they come.
    static let wyrmUnslowed = wyrmImmune.union([.slow])

    // MARK: Rimefall — the cold side of the Wyrmspine, levels 35-45

    static let rime = table([
        M("rwolf", "Rime Wolf", 35, .animal, f: "rpack", dmg: 1.2, color: 0xC8D8E8, size: 0.36, speed: 5.2, resist: frostOnes),
        M("thrall", "Frostbound Thrall", 35, f: "frost", hp: 1.1, color: 0x8098B0, resist: frostOnes),
        M("fgiant", "Frost Giant", 36, .giant, f: "frost", hp: 2.2, dmg: 1.5, ab: ["stomp"], flees: false, immune: [.charm], color: 0x7090C0, size: 0.62, assist: 6, resist: frostOnes),
        M("rimecaller", "Giant Rimecaller", 37, .giant, f: "frost", hp: 1.8, dmg: 1.2, ab: ["icebolt", "mobheal"], flees: false, immune: [.charm], color: 0xA0C0F0, size: 0.6, assist: 6, resist: frostOnes),
        M("mammoth", "Tundra Mammoth", 37, .animal, f: "", hp: 2.0, dmg: 1.3, flees: false, color: 0x8A6A4A, size: 0.6),
        M("hrothmar", "Jarl Hrothmar", 40, .giant, f: "frost", hp: 8, dmg: 1.8, ab: ["stomp"], flees: false, immune: bossImmune, named: true, summons: true, color: 0x4060C0, size: 0.8, resist: frostOnes),

        M("gspider", "Rimeglass Spider", 38, .animal, f: "web", ab: ["venomspit"], flees: false, color: 0xB0E0E8, size: 0.36, speed: 4.8),
        M("weaver", "Glass Weaver", 39, .animal, f: "web", hp: 0.8, ab: ["venomspit", "mobdot"], flees: false, color: 0xD0F0F8, size: 0.4),
        M("icegolem", "Ice Golem", 40, .summoned, f: "ice", hp: 1.9, dmg: 1.3, flees: false, immune: [.mez, .charm, .fear], color: 0x90C8E0, size: 0.56, speed: 3.6, resist: frostOnes),
        M("wraith", "Frost Wraith", 40, .undead, f: "ice", hp: 0.75, ab: ["icebolt", "mobfear"], color: 0xB8C0F0, resist: frostOnes),
        M("keeper", "The Maze Keeper", 43, .summoned, f: "ice", hp: 7.5, dmg: 1.6, ab: ["icebolt", "stomp"], flees: false, immune: bossImmune, named: true, summons: true, color: 0x60E0FF, size: 0.76, resist: frostOnes),

        M("rdrake", "Rime Drake", 41, .dragon, f: "rime", hp: 2, dmg: 1.3, ab: ["drakefrost"], flees: false, immune: [.charm, .fear], color: 0x70A8E0, size: 0.5, resist: frostOnes),
        M("acolyte", "Rimesworn Acolyte", 41, f: "rime", hp: 0.9, ab: ["mobheal", "icebolt"], color: 0xA8C8E8, resist: frostOnes),
        M("rguard", "Rimesworn Guard", 42, f: "rime", hp: 1.8, dmg: 1.4, flees: false, color: 0x486890, size: 0.46, resist: frostOnes),
        M("ysmere", "Ysmere the Rime Wyrm", 45, .dragon, f: "rime", hp: 50, dmg: 7, ab: ["rimebreath", "dragonfear"], flees: false,
          immune: wyrmImmune, named: true, summons: true, color: 0x40B0FF, size: 1.15, aggro: 9, assist: 4, resist: frostOnes),
    ])

    static let rimefall = Zone(id: "rimefall", name: "Rimefall", blurb: "The cold side of the Wyrmspine: a road the frost giants hold, a maze of ice under it, and at the bottom a dragon nobody ever chained.", scenarios: [
        Scenario(id: "rime1", name: "The Giants' Road", blurb: "Open snow. Wolves in packs, mammoths that will not run, and frost giants in pairs with a healer. What drops here turns aside cold. Kill Jarl Hrothmar.",
                 levels: 35...40, maxParty: 6, objective: "hrothmar", templates: rime, floor: 0xA8B8C8, wall: 0x506070) {
            var b = MapBuilder(60, 36, open: true, seed: 61)
            b.scatter(50)
            b.block(18, 8, 3, 7); b.block(31, 21, 3, 7); b.block(43, 7, 2, 8)
            b.camp(["rwolf", "rwolf", "rwolf"], 11, 9); b.mob("mammoth", 12, 26, roam: 5)
            b.camp(["thrall", "thrall", "fgiant"], 22, 19); b.camp(["rwolf", "rwolf", "rwolf", "rwolf"], 25, 6)
            b.mob("mammoth", 27, 29, roam: 5)
            b.camp(["fgiant", "rimecaller"], 35, 12); b.camp(["fgiant", "thrall", "thrall"], 38, 27)
            b.mob("fgiant", 41, 19, roam: 4)
            b.camp(["fgiant", "fgiant", "rimecaller"], 48, 9); b.camp(["fgiant", "rimecaller", "thrall"], 48, 28)
            b.camp(["hrothmar", "fgiant", "rimecaller"], 55, 18, respawn: nil)
            b.prop("rime1.stone", .sign, "The Toll Stone", 8, 17, note: "tollstone")
            return b.finish(start: Vec2(3.5, 18.5))
        },
        Scenario(id: "rime2", name: "The Rimeglass Maze", blurb: "A winding warren of ice. Spiders that spit venom, golems that cannot be mesmerized, wraiths that frighten. Kill the Maze Keeper.",
                 levels: 38...43, maxParty: 6, objective: "keeper", templates: rime, floor: 0x7890A8, wall: 0x283848) {
            var b = MapBuilder(60, 36)
            b.room(2, 3, 8, 7); b.room(16, 3, 10, 8); b.room(32, 3, 10, 8); b.room(48, 5, 9, 9)
            b.room(46, 20, 11, 10); b.room(30, 22, 10, 9); b.room(14, 21, 10, 10); b.room(2, 22, 8, 9)
            b.hall(9, 6, 16, 6); b.hall(25, 7, 32, 7); b.hall(41, 7, 48, 8); b.hall(52, 13, 52, 20)
            b.hall(39, 25, 46, 25); b.hall(23, 26, 30, 26); b.hall(9, 26, 14, 26)
            b.mob("gspider", 12, 6, roam: 3)
            b.camp(["gspider", "gspider", "weaver"], 20, 7); b.camp(["icegolem", "wraith"], 36, 7)
            b.mob("icegolem", 29, 7, roam: 3)
            b.camp(["gspider", "gspider", "weaver", "weaver"], 52, 9)
            b.camp(["icegolem", "icegolem", "wraith"], 51, 25); b.mob("gspider", 48, 22, roam: 3)
            b.camp(["wraith", "wraith", "icegolem"], 35, 26); b.camp(["icegolem", "icegolem", "weaver", "wraith"], 18, 26)
            b.camp(["keeper", "icegolem", "wraith"], 5, 26, respawn: nil)
            b.prop("rime2.wall", .sign, "Scratched Ice", 17, 4, note: "threewinds")
            return b.finish(start: Vec2(5.5, 6.5))
        },
        rung(up: 8, Scenario(id: "rime3", name: "RAID: Ysmere's Hollow", blurb: "The first rung, at level 50: tanking and healing. Fourteen adventurers, one of each calling. She hits harder than anything you have met, and no one tank stands under it for long unless her arm is slowed, and kept slowed. Her breath is cold and slows yours; her roar scatters the raid unless the horns are sounded. What she drops holds more mana and swings faster. Kill Ysmere the Rime Wyrm.",
                 levels: 40...45, maxParty: 14, objective: "ysmere", templates: rime, floor: 0x6880A0, wall: 0x182838) {
            var b = MapBuilder(62, 40)
            b.room(2, 17, 7, 7); b.room(14, 12, 14, 16); b.room(34, 6, 25, 28)
            b.hall(8, 20, 14, 20); b.hall(27, 19, 34, 19, w: 3)
            b.camp(["rdrake", "acolyte", "acolyte"], 18, 15); b.camp(["rdrake", "rguard"], 18, 25)
            b.camp(["rguard", "rguard", "acolyte"], 25, 20)
            b.camp(["rdrake", "rdrake"], 38, 10); b.camp(["rdrake", "rdrake"], 38, 30)
            b.camp(["rguard", "acolyte", "acolyte"], 40, 20)
            b.mob("ysmere", 52, 20, respawn: nil)
            b.prop("rime3.east", .bell, "Horn of the East Wind", 15, 13); b.prop("rime3.north", .bell, "Horn of the North Wind", 26, 13); b.prop("rime3.west", .bell, "Horn of the West Wind", 20, 27)
            b.puzzle("rime3.horns", "The three winds", .order, ["rime3.north", "rime3.west", "rime3.east"],
                     solve: [.strip("ysmere", "dragonfear"), .say("The third horn dies away and the hollow is very still. Whatever she roars now, you have already heard the worst of the wind.")],
                     fail: [.say("The horns bray against each other. Something uncoils in the dark."), .spawn("rdrake", 27, 19)])
            return b.finish(start: Vec2(5.5, 20.5))
        }),
    ])

    // MARK: Sallowmere — the fen on the far side, levels 41-48

    static let sallow = table([
        M("swarder", "Scaled Warder", 41, f: "scale", hp: 1.2, dmg: 1.1, color: 0x5A8A4A, resist: rotOnes),
        M("shexer", "Scaled Hexer", 42, f: "scale", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0x9AC07A, resist: rotOnes),
        M("sfang", "Fane Knife", 42, f: "scale", hp: 0.9, dmg: 1.6, color: 0x3A6A3A, speed: 4.8, resist: rotOnes),
        M("croc", "Mere Crocodile", 42, .animal, f: "", hp: 1.6, dmg: 1.2, flees: false, color: 0x4A5A3A, size: 0.5),
        M("bloat", "Bloated Dead", 43, .undead, f: "sdead", hp: 1.5, ab: ["mobdot"], color: 0x8AA080, size: 0.44),
        M("ushael", "Hierophant Ushael", 46, f: "scale", hp: 8, dmg: 1.5, ab: ["venomspit", "mobheal", "mobfear"], flees: false, immune: bossImmune, named: true, summons: true, color: 0xD0E040, size: 0.6, resist: rotOnes),

        M("vine", "Strangler Vine", 44, .summoned, f: "rot", hp: 1.5, dmg: 1.2, flees: false, immune: [.mez, .charm, .fear], color: 0x3A7A2A, size: 0.44, speed: 3.4, resist: rotOnes),
        M("mdrake", "Mire Drake", 45, .dragon, f: "rot", hp: 2, dmg: 1.3, ab: ["drakerot"], flees: false, immune: [.charm, .fear], color: 0x6A9A3A, size: 0.5, resist: rotOnes),
        M("tender", "Garden Tender", 45, f: "rot", hp: 0.9, ab: ["mobheal", "venomspit"], color: 0xB0D070, resist: rotOnes),
        M("morkaleth", "Morkaleth the Rot Wyrm", 48, .dragon, f: "rot", hp: 150, dmg: 4.8, ab: ["rotbreath", "buffet"], flees: false,
          immune: wyrmUnslowed, named: true, summons: true, color: 0x80D020, size: 1.15, aggro: 9, assist: 4, resist: rotOnes),
    ])

    static let sallowmere = Zone(id: "sallowmere", name: "Sallowmere", blurb: "The fen on the far side of the Wyrmspine. A scaled people keep a drowned temple there, and tend the garden of the thing they pray to.", scenarios: [
        Scenario(id: "sallow1", name: "The Sunken Fane", blurb: "Warders in threes with a hexer who heals and rots, knives that hit far harder than they look, and the dead of the fen. What drops here turns aside poison. Kill Hierophant Ushael.",
                 levels: 41...46, maxParty: 6, objective: "ushael", templates: sallow, floor: 0x4A5A44, wall: 0x1A2418) {
            var b = MapBuilder(60, 36)
            b.room(2, 14, 6, 7); b.room(12, 4, 9, 9); b.room(12, 22, 9, 9); b.room(26, 12, 9, 11)
            b.room(40, 4, 9, 9); b.room(40, 22, 9, 9); b.room(51, 13, 7, 9)
            b.hall(7, 15, 16, 12); b.hall(7, 19, 16, 22); b.hall(20, 8, 30, 12); b.hall(20, 26, 30, 22)
            b.hall(34, 14, 44, 12); b.hall(34, 20, 44, 22); b.hall(48, 8, 54, 13); b.hall(48, 26, 54, 21)
            b.camp(["swarder", "swarder", "shexer"], 16, 8); b.camp(["swarder", "sfang", "shexer"], 16, 26)
            b.mob("croc", 24, 9, roam: 3); b.mob("bloat", 24, 26, roam: 3)
            b.camp(["swarder", "sfang", "sfang"], 29, 15); b.camp(["bloat", "bloat"], 31, 20)
            b.camp(["swarder", "swarder", "shexer", "sfang"], 44, 8); b.camp(["bloat", "bloat", "croc"], 44, 26)
            b.camp(["ushael", "swarder", "swarder", "shexer"], 54, 17, respawn: nil)
            b.prop("sallow1.litany", .sign, "The Tenders' Litany", 27, 13, note: "litany")
            return b.finish(start: Vec2(4.5, 17.5))
        },
        rung(up: 5, Scenario(id: "sallow2", name: "RAID: The Rot Garden", blurb: "The second rung: mana that lasts. Fourteen, in the open. No slow will take on him, his poison goes on working after it lands, and he is a very long time dying. Whoever heals must still be healing at the end. What he drops hits harder. Kill Morkaleth the Rot Wyrm.",
                 levels: 44...48, maxParty: 14, objective: "morkaleth", templates: sallow, floor: 0x4E6A3A, wall: 0x22341A) {
            var b = MapBuilder(62, 40, open: true, seed: 73)
            b.scatter(60)
            b.block(20, 10, 3, 6); b.block(20, 24, 3, 6); b.block(34, 17, 2, 6)
            b.camp(["vine", "vine", "tender"], 14, 14); b.camp(["vine", "mdrake"], 14, 27)
            b.camp(["mdrake", "tender", "tender"], 27, 20)
            b.camp(["mdrake", "mdrake"], 38, 9); b.camp(["mdrake", "vine", "vine"], 38, 31)
            b.mob("morkaleth", 52, 20, respawn: nil)
            b.prop("sallow2.root", .idol, "Censer of the Root", 26, 9); b.prop("sallow2.leaf", .idol, "Censer of the Leaf", 30, 31)
            b.prop("sallow2.seed", .idol, "Censer of the Seed", 10, 21); b.prop("sallow2.fruit", .idol, "Censer of the Fruit", 42, 20)
            b.puzzle("sallow2.censers", "The four censers", .order, ["sallow2.seed", "sallow2.root", "sallow2.leaf", "sallow2.fruit"],
                     solve: [.weaken("morkaleth", 0.12), .say("Smoke the colour of old hay rolls across the garden. Far off something vast coughs, and coughs again.")],
                     fail: [.say("The censers gutter. The garden leans toward you."), .spawn("vine", 28, 18), .spawn("vine", 28, 22)])
            return b.finish(start: Vec2(4.5, 20.5))
        }),
    ])

    // MARK: The Wyrmspine — the high places where the rest of the brood lies, levels 45-50

    static let spine = table([
        M("risen", "Aerie Risen", 45, .undead, f: "aerie", hp: 0.9, color: 0xD0D0B8, resist: graveOnes),
        M("bdrake", "Bone Drake", 46, .undead, f: "aerie", hp: 1.9, dmg: 1.35, ab: ["drakefrost"], immune: [.charm, .fear], color: 0xE8E0C8, size: 0.5, resist: graveOnes),
        M("lich", "Aerie Chanter", 46, .undead, f: "aerie", hp: 0.8, ab: ["mobtap", "mobfear"], color: 0x9080C0, resist: graveOnes),
        M("sevrane", "Sevrane the Unburied", 49, .undead, f: "aerie", hp: 34, dmg: 2.6, ab: ["gravebreath", "dragonfear"], immune: wyrmImmune,
          named: true, summons: true, color: 0xE0E0A0, size: 1.15, aggro: 9, assist: 4, weapon: 0.6, mend: 10, resist: graveOnes, calls: ("risen", 3)),

        M("bguard", "Broodsworn", 47, f: "brood", hp: 1.8, dmg: 1.4, flees: false, color: 0x806040, size: 0.46),
        M("bpriest", "Broodsworn Singer", 47, f: "brood", hp: 0.9, ab: ["mobheal", "mobnuke"], color: 0xC0A070),
        M("cindrel", "Cindrel", 47, .dragon, f: "c1", hp: 14, dmg: 1.9, ab: ["breath"], flees: false, immune: wyrmImmune, named: true, color: 0xFF5020, size: 0.85, aggro: 7, assist: 0),
        M("hoarfel", "Hoarfel", 48, .dragon, f: "c2", hp: 14, dmg: 1.9, ab: ["rimebreath"], flees: false, immune: wyrmUnslowed, named: true, color: 0x50B8FF, size: 0.85, aggro: 7, assist: 0, resist: frostOnes),
        M("vennath", "Vennath", 49, .dragon, f: "c3", hp: 14, dmg: 1.9, ab: ["rotbreath"], flees: false, immune: wyrmImmune, named: true, color: 0x80D830, size: 0.85, aggro: 7, assist: 0, resist: rotOnes),
        M("orrowyn", "Orrowyn the Eldest", 50, .dragon, f: "c4", hp: 60, dmg: 7, ab: ["stormbreath", "buffet", "dragonfear"], flees: false, immune: wyrmUnslowed,
          named: true, summons: true, color: 0xD0B0FF, size: 1.1, aggro: 8, assist: 0, mend: 6, resist: [.magic: 0.4]),

        M("skywarder", "Sky Warder", 49, .dragon, f: "sky", hp: 3, dmg: 1.5, ab: ["drakefire"], flees: false, immune: [.charm, .fear, .mez], color: 0xB08040, size: 0.6),
        M("wyrmling", "Stormling", 48, .dragon, f: "sky", hp: 1.2, dmg: 1.2, flees: false, immune: [.charm, .fear], color: 0xC0C0FF, size: 0.4, resist: [.magic: 0.3]),
        M("athravane", "Athravane the Unchained", 52, .dragon, f: "sky", hp: 100, dmg: 6, ab: ["stormbreath", "buffet", "dragonfear"], flees: false, immune: wyrmImmune,
          named: true, summons: true, color: 0xF0F0FF, size: 1.3, aggro: 10, assist: 4, mend: 6, resist: [.magic: 0.4, .fire: 0.3, .cold: 0.3], calls: ("wyrmling", 2)),
    ])

    static let wyrmspine = Zone(id: "wyrmspine", name: "The Wyrmspine", blurb: "The high places. A dragon that died and did not stop, the hall where the brood sleeps, and above them all the one the Compact never reached.", scenarios: [
        rung(up: 4, Scenario(id: "spine1", name: "RAID: The Bone Aerie", blurb: "The third rung: damage, and fast. Fourteen. Sevrane is dead, which clerics and paladins may be glad of. She closes her own wounds, her breath drinks the raid to mend her, and blades barely mark her: what cannot out-pace her mending cannot kill her. Each quarter of her health she calls three of the risen. Kill Sevrane the Unburied.",
                 levels: 45...49, maxParty: 14, objective: "sevrane", templates: spine, floor: 0x6A6658, wall: 0x24221C,
                 suits: [.cleric, .paladin]) {
            var b = MapBuilder(62, 40)
            b.room(2, 17, 7, 7); b.room(13, 8, 12, 24); b.room(31, 5, 28, 30)
            b.hall(8, 20, 13, 20); b.hall(24, 19, 31, 19, w: 3)
            b.camp(["bdrake", "lich"], 18, 12); b.camp(["bdrake", "risen", "risen"], 18, 27)
            b.camp(["lich", "lich", "risen", "risen"], 21, 20)
            b.camp(["bdrake", "bdrake"], 36, 9); b.camp(["bdrake", "lich", "risen"], 36, 31)
            b.mob("sevrane", 51, 20, respawn: nil)
            b.prop("spine1.cairn", .sign, "The Climbers' Cairn", 3, 18, note: "cairnspine")
            return b.finish(start: Vec2(5.5, 20.5))
        }),
        rung(up: 3, Scenario(id: "spine2", name: "RAID: The Hall of the Brood", blurb: "The fourth rung: the right answer four times running. Fourteen, four dragons, one after another with no rest between: fire, then cold, then rot, and each is weak to something and shrugs off something else. Two of them cannot be slowed. The Eldest mends as she fights. Kill Orrowyn the Eldest.",
                 levels: 46...50, maxParty: 14, objective: "orrowyn", templates: spine, floor: 0x5A4A50, wall: 0x1E161A) {
            var b = MapBuilder(66, 40)
            b.room(2, 16, 5, 8); b.room(10, 10, 10, 20); b.room(23, 10, 10, 20); b.room(36, 10, 10, 20); b.room(49, 8, 14, 24)
            b.hall(6, 20, 10, 20, w: 3); b.hall(19, 20, 23, 20, w: 3); b.hall(32, 20, 36, 20, w: 3); b.hall(45, 20, 49, 20, w: 3)
            b.camp(["bguard", "bpriest"], 12, 13)
            b.mob("cindrel", 16, 24, respawn: nil)
            b.camp(["bguard", "bguard", "bpriest"], 25, 13)
            b.mob("hoarfel", 29, 25, respawn: nil)
            b.camp(["bguard", "bpriest", "bpriest"], 38, 13)
            b.mob("vennath", 42, 25, respawn: nil)
            b.mob("orrowyn", 57, 20, respawn: nil)
            b.prop("spine2.lintel", .sign, "The Lintel", 8, 19, note: "broodhall")
            return b.finish(start: Vec2(4.5, 20.5))
        }),
        rung(up: 2, Scenario(id: "spine3", name: "RAID: The Open Sky", blurb: "The last rung: all of it. Fourteen, in everything the ladder gave you. She hits like the first, lasts like the second and mends like the third. Storm breath, wings, a roar, and stormlings called down at each quarter of her health. Nothing here weakens her first. Kill Athravane the Unchained.",
                 levels: 48...50, maxParty: 14, objective: "athravane", templates: spine, floor: 0x70788A, wall: 0x2A3040) {
            var b = MapBuilder(62, 40)
            b.room(2, 17, 7, 7); b.room(14, 11, 12, 18); b.room(32, 4, 28, 32)
            b.hall(8, 20, 14, 20); b.hall(25, 19, 32, 19, w: 3)
            b.camp(["skywarder", "skywarder"], 22, 13); b.camp(["skywarder", "skywarder"], 22, 27)
            b.mob("athravane", 50, 20, respawn: nil)
            b.prop("spine3.link", .sign, "A Link Never Closed", 15, 20, note: "openlink")
            b.prop("spine3.ysolde", .person, "A Woman in the Link", 15, 21, talk: "ysolde", needs: .any([.active("opensky"), .done("opensky")]),
                   refusal: "A woman is sitting in the gap of the great link, as if she were the piece that is missing from it. Your eyes will not settle on her face. She looks past you, down the path, for someone who has not come.")
            return b.finish(start: Vec2(5.5, 20.5))
        }),
    ])
}

// MARK: What is written there

extension Story {
    static let epicNotes: [Note] = [
        Note(id: "tollstone", title: "The Toll Stone", text: "A standing stone at the foot of the road, cut in the square letters of Orlenne and half buried in drift:\n\nHERE THE COMPACT ENDS. BEYOND THIS STONE NO FIRE IS OWED AND NONE IS KEPT. WHAT SLEEPS ABOVE SLEEPS OF ITS OWN WILL.\n\nUnder it, scratched much later with a knife: She sang for three hundred years and they all heard her. Now she has stopped. Ask yourself what they do next.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("The old bargain ends at this stone. Past it, nothing is owed, and whatever sleeps up there never agreed to anything. Someone added later: the dragon under the mountain sang for three hundred years and the others all heard her. Now she is silent. What will they do?"),
        Note(id: "threewinds", title: "Scratched Ice", text: "Somebody lost in the maze kept a tally on the wall, and under the tally wrote the only thing they had learned:\n\nThe hollow below has three horns. She was hatched in a north wind, she hunts on a west wind, and the east wind is the one that brings her home. Sound them as her life goes and she has nothing left to tell you.",
             by: ["narrator", "narrator"])
            .plain("A clue for the three horns in the hollow below. Sound them in the order of her life: north wind (hatched), then west wind (hunting), then east wind (coming home)."),
        Note(id: "litany", title: "The Tenders' Litany", text: "Painted on the wall in green that has not faded, the words the scaled people say over the garden:\n\nSEED BEFORE ROOT. ROOT BEFORE LEAF. LEAF BEFORE FRUIT. HE WHO IS THE GARDEN BREATHES WHAT WE BURN, AND IS THE GENTLER FOR IT.\n\nBelow, a row of handprints, small ones among them.",
             by: ["narrator", "narrator", "narrator"])
            .plain("The scaled people's chant goes in order: seed, root, leaf, fruit. They burn something whose smoke keeps the one they call the garden calm. Children take part too."),
        Note(id: "cairnspine", title: "The Climbers' Cairn", text: "A cairn of flat stones, and under the top stone a page in oilcloth:\n\nWe came up to see whether the old one was truly dead. She is. She does not know it. When we hurt her she called, and what answered were the ones we had already buried on the way up. Bring priests.",
             by: ["narrator", "narrator"])
            .plain("A warning from climbers who came before you. The old dragon on this mountain is dead but still moving. When she is hurt she calls, and the dead rise to help her. Bring priests, who are good against the undead."),
        Note(id: "broodhall", title: "The Lintel", text: "Four names are cut over the door, in a script made for claws and not for chisels. Somebody has chalked the common tongue beside each:\n\nCINDREL, WHO IS WARM. HOARFEL, WHO IS PATIENT. VENNATH, WHO IS HUNGRY. ORROWYN, WHO REMEMBERS THEIR SISTER UNDER THE MOUNTAIN, AND WHO TOOK HER.",
             by: ["narrator", "narrator"])
            .plain("The names of the four dragons in this hall and what each is like. The last, Orrowyn, remembers their sister under the mountain and who took her. The dragons know what was done."),
        Note(id: "openlink", title: "A Link Never Closed", text: "One link of a chain as long as a man, lying on the floor of the cave with its ends a hand apart. It was forged, and carried up here, and never shut.\n\nCast into it: FOR THE ELDER, WHEN SHE CONSENTS.\n\nShe did not.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("Orlenne made one link of a chain for the Elder dragon too, and left it open for the day she agreed to be chained. She never agreed."),
    ]
}

// MARK: What they carry
// These pieces are ours: nothing here was looked up in the game this imitates. They are a step
// above what Vaskyr drops, and each place's gear resists the breath of the dragon at its end.

extension Loot {
    private static let plate = "WAR CLR PAL RNG SHD BRD ROG SHM", melee = "WAR PAL RNG SHD MNK BRD ROG"

    static let epicList: [LootItem] = [
        // Rimefall: the Road and the Maze
        I("xr.helm", "Jarl's Horned Helm", "ours", .head, ac: 18, hp: 60, [.str: 8], cls: heavy, rare: true),
        I("xr.cloak", "Mammoth-Hide Cloak", "ours", .back, ac: 9, hp: 45, [.sta: 7]),
        I("xr.belt", "Giant's Girdle", "ours", .waist, ac: 8, hp: 40, [.str: 9, .sta: 5]),
        I("xr.bracer", "Rimecaller's Bracer", "ours", .wrist, ac: 6, mana: 45, [.wis: 7, .int: 7]),
        I("xr.ring", "Ring of Frozen Breath", "ours", .ring, hp: 55, mana: 55, rare: true),
        I("xr.fang", "Rime Wolf Fang", "ours", .ear, hp: 30, [.agi: 6, .dex: 6]),
        I("xr.axe", "Hrothmar's Cleaver", "ours", .weapon, cls: "WAR PAL SHD", w: (.great, 25, 44), rare: true, proc: "rimebite", at: 38),
        I("xr.silk", "Rimeglass Silk Robe", "ours", .chest, ac: 12, hp: 40, mana: 80, [.int: 10], cls: casters, rare: true),
        I("xr.legs", "Spiderchitin Greaves", "ours", .legs, ac: 16, hp: 40, [.agi: 8], cls: plate),
        I("xr.fists", "Keeper's Ice Knuckles", "ours", .weapon, [.sta: 6], cls: "MNK", w: (.fist, 9, 23), rare: true, proc: "rimebite", at: 40),
        I("xr.wand", "Shard of the Maze", "ours", .offhand, mana: 70, [.int: 8, .wis: 8], cls: robed, caster: true, rare: true, focus: .castHaste(0.15)),
        I("xr.mask", "Frost Wraith's Veil", "ours", .face, ac: 5, hp: 30, mana: 30, [.cha: 6]),
        // Ysmere
        I("xy.spear", "Ysmere's Tooth", "ours", .weapon, [.dex: 8], cls: "WAR RNG SHD BRD ROG", w: (.pierce, 10, 24), rare: true, proc: "rimebite", at: 40),
        I("xy.scale", "Rimescale Breastplate", "ours", .chest, ac: 30, hp: 100, [.sta: 12], cls: heavy, rare: true),
        I("xy.crown", "Crown of the First Snow", "ours", .head, ac: 10, hp: 60, mana: 100, [.wis: 12, .int: 12], cls: robed, rare: true, focus: .buffExtend(0.2)),
        I("xy.cloak", "Cloak of Still Air", "ours", .back, ac: 12, hp: 70, haste: 0.40, [.agi: 10, .dex: 10], rare: true),
        I("xy.staff", "Staff of the Long Winter", "ours", .weapon, mana: 60, [.wis: 10, .int: 10], cls: "DRU SHM NEC WIZ MAG ENC", w: (.staff, 22, 44), rare: true),
        I("xy.band", "Band of Held Breath", "ours", .ring, hp: 90, [.sta: 9], rare: true),
        // Sallowmere: the Fane
        I("xs.mail", "Scaled Hauberk", "ours", .chest, ac: 24, hp: 60, [.str: 8], cls: plate),
        I("xs.fetish", "Hexer's Fetish", "ours", .offhand, mana: 60, [.wis: 10], cls: priests, caster: true),
        I("xs.dirk", "Fane Knife", "ours", .weapon, [.agi: 7], cls: "WAR RNG SHD BRD ROG", w: (.pierce, 9, 23), rare: true, proc: "fenvenom", at: 42),
        I("xs.hide", "Crocodile-Hide Sleeves", "ours", .arms, ac: 10, hp: 35, [.sta: 6]),
        I("xs.eye", "Hierophant's Eye", "ours", .neck, hp: 50, mana: 70, [.int: 8, .wis: 8], rare: true),
        I("xs.boots", "Mere-Walker Boots", "ours", .feet, ac: 9, hp: 40, [.agi: 9]),
        I("xs.gloves", "Gloves of the Laying-Out", "ours", .hands, ac: 7, mana: 50, [.wis: 9, .int: 9], cls: robed),
        I("xs.mace", "Censer of the Fane", "ours", .weapon, mana: 40, [.wis: 9], cls: "CLR DRU SHM PAL", w: (.blunt, 11, 28), rare: true),
        // Morkaleth
        I("xm.rib", "Rot Wyrm's Rib", "ours", .offhand, ac: 30, hp: 90, [.sta: 12], cls: plate, rare: true),
        I("xm.talon", "Morkaleth's Talon", "ours", .weapon, [.str: 8], cls: blades, w: (.blade, 12, 25), rare: true, proc: "fenvenom", at: 44),
        I("xm.robe", "Robe of the Rot Garden", "ours", .chest, ac: 14, hp: 70, mana: 120, [.int: 12], cls: casters, rare: true),
        I("xm.sash", "Sash of Green Things", "ours", .waist, ac: 8, hp: 60, mana: 60, [.wis: 10], cls: priests, rare: true),
        I("xm.gaunt", "Talon Gauntlets", "ours", .hands, ac: 14, hp: 50, [.str: 10, .dex: 10], cls: melee, rare: true),
        I("xm.ear", "Spore-Drop Earring", "ours", .ear, hp: 60, mana: 40, [.sta: 6], rare: true),
        // The Wyrmspine: Sevrane
        I("xv.wing", "Sevrane's Wingbone", "ours", .weapon, [.str: 10], cls: "WAR PAL SHD", w: (.great, 27, 45), rare: true, proc: "soulfeast", at: 45),
        I("xv.hood", "Hood of the Unburied", "ours", .head, ac: 9, hp: 70, mana: 90, [.int: 12], cls: casters, rare: true),
        I("xv.greaves", "Aerie Bone Greaves", "ours", .legs, ac: 26, hp: 80, [.sta: 10], cls: heavy, rare: true),
        I("xv.wraps", "Chanter's Wraps", "ours", .wrist, ac: 8, hp: 45, [.agi: 8, .str: 8], cls: melee),
        I("xv.charm", "Knucklebone Charm", "ours", .neck, hp: 70, mana: 70, rare: true, focus: .castHaste(0.2)),
        I("xv.fists", "Marrow Knuckles", "ours", .weapon, [.str: 8, .sta: 8], cls: "MNK", w: (.fist, 10, 22), rare: true, proc: "soulfeast", at: 45),
        // The brood
        I("xb.cinder", "Cindrel's Heart-Scale", "ours", .shoulders, ac: 16, hp: 80, [.str: 10, .sta: 10], cls: "WAR CLR PAL RNG SHD BRD ROG SHM MNK", rare: true),
        I("xb.hoar", "Hoarfel's Frozen Eye", "ours", .offhand, mana: 110, [.int: 12, .wis: 12], cls: robed, caster: true, rare: true, focus: .buffHaste(0.3)),
        I("xb.venn", "Vennath's Fang", "ours", .weapon, [.dex: 10], cls: "WAR RNG SHD BRD ROG", w: (.pierce, 10, 23), rare: true, proc: "fenvenom", at: 46),
        I("xb.mantle", "Mantle of the Eldest", "ours", .back, ac: 14, hp: 100, mana: 100, rare: true),
        I("xb.bow", "Broodhorn Bow", "ours", .ranged, [.dex: 8], cls: archers, rare: true, bow: (16, 30)),
        I("xb.ring", "Ring of the Brood", "ours", .ring, hp: 80, mana: 80, [.str: 6, .int: 6, .wis: 6], rare: true),
        // Athravane
        I("xu.blade", "The Last Link", "ours", .weapon, [.str: 10, .sta: 10], cls: blades, w: (.blade, 13, 24), rare: true, proc: "soulfeast", at: 48),
        I("xu.maul", "Chainbreaker", "ours", .weapon, [.str: 14], cls: "WAR PAL SHD", w: (.great, 30, 46), rare: true, proc: "quake", at: 48),
        I("xu.plate", "Breastplate of the Unchained", "ours", .chest, ac: 36, hp: 140, [.sta: 14, .str: 10], cls: heavy, rare: true),
        I("xu.robe", "Robe of the Open Sky", "ours", .chest, ac: 16, hp: 90, mana: 160, [.int: 14, .wis: 14], cls: robed, rare: true),
        I("xu.circlet", "Circlet of Ended Songs", "ours", .head, ac: 12, hp: 90, mana: 90, [.cha: 12], rare: true, focus: .castHaste(0.2)),
        I("xu.wraps", "Sky-Fall Wraps", "ours", .weapon, [.agi: 10, .str: 10], cls: "MNK", w: (.fist, 11, 22), rare: true, proc: "rimebite", at: 48),
        I("xu.staff", "Staff of the Wyrmspine", "ours", .weapon, mana: 80, [.wis: 12, .int: 12], cls: "DRU SHM NEC WIZ MAG ENC", w: (.staff, 24, 44), rare: true, proc: "scourge", at: 48),
        I("xu.ear", "The Silence After", "ours", .ear, hp: 80, mana: 80, rare: true),
    ]

    static let epicTables: [String: [LootRoll]] = [
        "rwolf": [R(rs, [("xr.fang", 1)])], "mammoth": [R(rs, [("xr.cloak", 1)])],
        "thrall": [P(0.25), R(rs * 0.5, [("xr.belt", 1)])],
        "fgiant": [P(0.2), R(0.12, [("xr.belt", 3), ("xr.cloak", 2), ("xr.helm", 1)])],
        "rimecaller": [P(0.2), R(0.12, [("xr.bracer", 3), ("xr.ring", 1)])],
        "hrothmar": [R(1, [("xr.helm", 2), ("xr.axe", 1), ("xr.ring", 1)]), R(0.6, [("xr.belt", 1), ("xr.bracer", 1), ("xr.cloak", 1)])],
        "gspider": [R(rs, [("xr.legs", 3), ("xr.silk", 1)])], "weaver": [R(rs, [("xr.silk", 1), ("xr.legs", 2)])],
        "icegolem": [R(rs, [("xr.legs", 2), ("xr.fists", 1)])],
        "wraith": [P(0.2), R(rs, [("xr.mask", 3), ("xr.wand", 1)])],
        "keeper": [R(1, [("xr.wand", 1), ("xr.fists", 1), ("xr.silk", 1)]), R(0.6, [("xr.mask", 1), ("xr.legs", 1)])],
        "rdrake": [R(rs, [("xr.ring", 1), ("xr.helm", 1)])], "acolyte": [P(0.2), R(rs, [("xr.bracer", 2), ("xr.wand", 1)])],
        "rguard": [P(0.2), R(rs, [("xr.helm", 1), ("xr.axe", 1)])],
        "ysmere": [R(1, [("xy.spear", 1), ("xy.scale", 1), ("xy.crown", 1), ("xy.cloak", 1), ("xy.staff", 1), ("xy.band", 1)], count: 3)],

        "swarder": [P(0.25), R(rs, [("xs.mail", 2), ("xs.boots", 2)])],
        "shexer": [P(0.2), R(rs, [("xs.fetish", 2), ("xs.gloves", 2), ("xs.eye", 1)])],
        "sfang": [P(0.2), R(rs, [("xs.boots", 3), ("xs.dirk", 1)])],
        "croc": [R(rs * 1.5, [("xs.hide", 1)])], "bloat": [R(rs, [("xs.gloves", 1), ("xs.hide", 1)])],
        "ushael": [R(1, [("xs.eye", 1), ("xs.mace", 1), ("xs.dirk", 1)]), R(0.6, [("xs.mail", 1), ("xs.fetish", 1), ("xs.gloves", 1)])],
        "vine": [R(rs, [("xs.hide", 1), ("xs.boots", 1)])], "mdrake": [R(rs, [("xs.eye", 1), ("xs.mail", 2)])],
        "tender": [P(0.2), R(rs, [("xs.fetish", 1), ("xs.mace", 1)])],
        "morkaleth": [R(1, [("xm.rib", 1), ("xm.talon", 1), ("xm.robe", 1), ("xm.sash", 1), ("xm.gaunt", 1), ("xm.ear", 1)], count: 3)],

        "risen": [P(0.15)], "bdrake": [R(rs, [("xv.wraps", 2), ("xv.greaves", 1)])], "lich": [P(0.2), R(rs, [("xv.wraps", 2), ("xv.hood", 1)])],
        "sevrane": [R(1, [("xv.wing", 1), ("xv.hood", 1), ("xv.greaves", 1), ("xv.wraps", 1), ("xv.charm", 1), ("xv.fists", 1)], count: 3)],
        "bguard": [P(0.25), R(rs, [("xv.wraps", 1)])], "bpriest": [P(0.2), R(rs, [("xv.charm", 1), ("xv.wraps", 3)])],
        "cindrel": [R(1, [("xb.cinder", 1), ("xb.bow", 1)])], "hoarfel": [R(1, [("xb.hoar", 1), ("xb.ring", 1)])],
        "vennath": [R(1, [("xb.venn", 1), ("xb.ring", 1)])],
        "orrowyn": [R(1, [("xb.mantle", 1), ("xb.cinder", 1), ("xb.hoar", 1), ("xb.venn", 1), ("xb.bow", 1), ("xb.ring", 1)], count: 2)],
        "skywarder": [R(0.25, [("xb.ring", 1), ("xv.charm", 1), ("xm.ear", 1), ("xy.band", 1)])], "wyrmling": [],
        "athravane": [R(1, [("xu.blade", 1), ("xu.maul", 1), ("xu.plate", 1), ("xu.robe", 1), ("xu.circlet", 1), ("xu.wraps", 1), ("xu.staff", 1), ("xu.ear", 1)], count: 4)],
    ]
}

extension World {
    /// The raids in the order they are climbed. Each wants the one before it won.
    public static let ladder = ["rime3", "sallow2", "spine1", "spine2", "spine3"]
    /// What each rung asks of a raid, in a few words, for the adventure screen.
    public static let rungAsks: [String: String] = [
        "rime3": "tanking and healing", "sallow2": "mana that lasts", "spine1": "damage, fast",
        "spine2": "the right element four times running", "spine3": "all of it"]
    /// The trials that open the ladder: every class's Third Proving, every duo and every trio.
    public static var raidTrials: [String] { (soloThirty.scenarios + duos.scenarios + trios.scenarios).map { $0.id } }
    /// What still stands between the guild and a raid's fourteen seats, or nil if they are open.
    public static func raidLock(_ s: Scenario, cleared: Set<String>) -> String? {
        guard let i = ladder.firstIndex(of: s.id) else { return nil }
        let left = raidTrials.filter { !cleared.contains($0) }.count
        if left > 0 { return "The ladder opens when the guild has won every Third Proving, duo and trio: \(left) still to win." }
        if i > 0, !cleared.contains(ladder[i - 1]), let before = scenario(ladder[i - 1]) { return "Kill \(before.objectiveName) first." }
        return nil
    }
    /// A raid as a rung of the level-50 ladder: everything in it raised to stand at the cap.
    static func rung(up: Int, _ s: Scenario) -> Scenario {
        var r = Scenario(id: s.id, name: s.name, blurb: s.blurb, levels: 50...50, maxParty: s.maxParty, objective: s.objective,
                         templates: s.templates.mapValues { var m = $0; m.level += up; return m }, floor: s.floor, wall: s.wall, build: s.build)
        r.suits = s.suits
        return r
    }

    /// For the test harness: a raid's last room alone, with the one that must die and nothing else.
    public static func lair(_ s: Scenario) -> Scenario {
        Scenario(id: s.id, name: s.name, blurb: s.blurb, levels: s.levels, maxParty: s.maxParty, objective: s.objective, templates: s.templates,
                 floor: s.floor, wall: s.wall) {
            var b = MapBuilder(40, 30)
            b.room(2, 2, 36, 26)
            b.mob(s.objective, 30, 15, respawn: nil)
            return b.finish(start: Vec2(8.5, 15.5))
        }
    }
}
