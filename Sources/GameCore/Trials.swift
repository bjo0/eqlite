import Foundation

// Trials: short scenarios built around what one class, or one pair, can do that nobody else can.
// A solo trial admits one adventurer of its class. A duo admits any two, and names the pair it was built for.
// Nothing in a trial comes back once it is dead: each is a fixed problem, not a place to camp.
//
// Monster keys here are "x.<art>": the part after the dot picks the sprite, and the key as a whole has no
// loot table of its own, so a trial drops ordinary gear of its level.

private func X(_ art: String, _ name: String, _ lv: Int, _ kind: MobKind = .humanoid, f: String = "t", hp: Double = 1, dmg: Double = 1,
               ab: [String] = [], flees: Bool = true, immune: Set<StatusKind> = [], named: Bool = false,
               color: UInt32 = 0x808080, size: Double = 0.38, speed: Double = 4.3) -> MobTemplate {
    M("x." + art, name, lv, kind, f: f, hp: hp, dmg: dmg, ab: ab, flees: flees, immune: immune, named: named, color: color, size: size, speed: speed)
}

/// A trial's ground. Camps stand in a line from the entrance; the last one holds the objective.
/// Outdoors is one open field with room to run; indoors is a string of rooms off a bent corridor.
/// Loners stand apart between the camps (one before each camp, in order).
private func ground(open: Bool, seed: UInt64, camps: [[String]], loners: [String]) -> Layout {
    let n = camps.count
    if open {
        var b = MapBuilder(18 + 12 * n, 30, open: true, seed: seed)
        b.scatter(5 * n)
        for (i, c) in camps.enumerated() {
            let last = i == n - 1
            b.camp(c, Double(15 + 12 * i), last ? 15 : (i % 2 == 0 ? 8 : 22), respawn: nil)
        }
        for (i, l) in loners.enumerated() { b.mob(l, Double(10 + 12 * i), i % 2 == 0 ? 21 : 9, roam: 3, respawn: nil) }
        return b.finish(start: Vec2(3.5, 15.5))
    }
    var b = MapBuilder(18 + 13 * n, 28)
    b.room(2, 10, 7, 8)
    var from = (x: 7, y: 13)
    for (i, c) in camps.enumerated() {
        let last = i == n - 1
        let x = 13 + 13 * i, y = last ? 9 : (i % 2 == 0 ? 3 : 16)
        let size = last ? 10 : 9
        b.room(x, y, size, size)
        let to = (x: x + size / 2, y: y + size / 2)
        b.hall(from.x, from.y, to.x, to.y)
        b.camp(c, Double(to.x), Double(to.y), respawn: nil)
        if i < loners.count { b.mob(loners[i], Double(to.x), Double(from.y), respawn: nil) }
        from = to
    }
    return b.finish(start: Vec2(4.5, 13.5))
}

private func T(_ id: String, _ name: String, _ blurb: String, lv: Int, _ classes: [ClassKind], open: Bool, floor: UInt32, wall: UInt32,
               _ mobs: [MobTemplate], camps: [[String]], loners: [String] = []) -> Scenario {
    let seed = id.unicodeScalars.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1.value) }
    let key: (String) -> String = { "x." + $0 }
    var s = Scenario(id: id, name: name, blurb: blurb, levels: lv...(lv + 2), maxParty: classes.count, objective: key(camps.last![0]),
                     templates: table(mobs), floor: floor, wall: wall) {
        ground(open: open, seed: seed, camps: camps.map { $0.map(key) }, loners: loners.map(key))
    }
    s.classes = classes
    return s
}

private let grass: UInt32 = 0x5C7A3E, wood: UInt32 = 0x2F4A22, stone: UInt32 = 0x5E5A52, dark: UInt32 = 0x24211C
private let crypt: UInt32 = 0x55505E, night: UInt32 = 0x1E1B24, cave: UInt32 = 0x6A4A3A, soot: UInt32 = 0x2A1814

extension World {
    public static let trials: [Zone] = [soloTen, soloTwenty, duos]

    // MARK: Solo, level 10

    static let soloTen = Zone(id: "solo10", name: "Solo Trials: the First Proving", blurb: "One adventurer, alone, against a problem their class is the answer to. Level 10.", scenarios: [
        T("war10", "The Drill Yard", "Nobody is going to heal you, so sit between fights. The chanters mend what you break: bash when their hands come up.",
          lv: 10, [.warrior], open: false, floor: stone, wall: dark, [
            X("legion", "Yard Recruit", 7, color: 0x5E8C4A),
            X("oshm", "Yard Chanter", 7, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "Drillmaster Hask", 9, hp: 1.8, dmg: 1.0, flees: false, named: true, color: 0x2E6B2E),
          ], camps: [["legion"], ["legion", "oshm"], ["legion", "legion"], ["boss", "oshm"]]),
        T("clr10", "The Shallow Graves", "The dead here are your level and above, and they are made of straw to you. Root one, banish the other.",
          lv: 10, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Restless Digger", 7, .undead, hp: 0.8, color: 0xD8D8C8),
            X("ghoul", "Grave Ghoul", 8, .undead, hp: 1.1, color: 0x7A9A7A),
            X("boss", "The Sexton", 9, .undead, hp: 2.0, dmg: 1.1, named: true, color: 0x50C050),
          ], camps: [["skel"], ["skel", "skel"], ["ghoul", "skel"], ["boss"]]),
        T("pal10", "Oath at the Barrow", "Whisperers throw fire from the back: a stun stops the spell. The Oathbreaker drinks your blood, and you have one Lay on Hands.",
          lv: 10, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Barrow Guard", 8, .undead, color: 0xD8D8C8),
            X("shade", "Barrow Whisperer", 9, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Oathbreaker", 9, .undead, hp: 2.2, dmg: 1.15, ab: ["mobtap"], named: true, color: 0xB0B0A0),
          ], camps: [["skel"], ["skel", "shade"], ["skel", "skel"], ["boss", "shade"]]),
        T("rng10", "The Long Meadow", "The bears would kill anyone else; they will not look at you. The poachers hit like falling trees and walk like them too. Snare, and keep your distance.",
          lv: 10, [.ranger], open: true, floor: grass, wall: wood, [
            X("bear", "Meadow Bear", 13, .animal, f: "", hp: 1.2, color: 0x8B5A2B, size: 0.44),
            X("brute", "Poacher's Brute", 9, hp: 1.4, dmg: 1.6, color: 0x905030, size: 0.44, speed: 3.4),
            X("boss", "The Poacher King", 10, hp: 2.2, dmg: 1.6, flees: false, named: true, color: 0x704020, speed: 3.5),
          ], camps: [["brute"], ["brute"], ["boss"]], loners: ["bear", "bear", "bear"]),
        T("shd10", "The Dread Road", "They hit harder than you can stand and take. So do not stand: frighten them, and drink them while they run.",
          lv: 10, [.shadowKnight], open: true, floor: 0x5A5A48, wall: wood, [
            X("legion", "Road Deserter", 9, hp: 1.2, dmg: 1.45, color: 0x6A6A5A),
            X("boss", "The Deserters' Captain", 10, hp: 2.2, dmg: 1.4, flees: false, named: true, color: 0x8A3030),
          ], camps: [["legion"], ["legion"], ["boss"]]),
        T("dru10", "Thornwalk", "Wolves everywhere, and none of them your concern. The charcoal burners are slow and strong: hold them where they stand and let the swarm work.",
          lv: 10, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("gwolf", "Thornwalk Wolf", 13, .animal, f: "", color: 0x777777, size: 0.34),
            X("brute", "Charcoal Burner", 8, hp: 1.4, dmg: 1.3, color: 0x504840, size: 0.44, speed: 3.6),
            X("boss", "The Axe-Warden", 9, hp: 2.2, dmg: 1.4, flees: false, named: true, color: 0x303030, speed: 3.6),
          ], camps: [["brute"], ["brute"], ["boss"]], loners: ["gwolf", "gwolf", "gwolf"]),
        T("mnk10", "Three Fires", "Three at every fire and you can fight one. Walk in, fall down, and see who loses interest first.",
          lv: 10, [.monk], open: true, floor: grass, wall: wood, [
            X("pawn", "Fire-Watcher", 6, color: 0x5E8C4A),
            X("legion", "Fire-Keeper", 7, color: 0x4F7D3C),
            X("boss", "Ember-Eye", 10, hp: 2.0, dmg: 1.1, flees: false, named: true, color: 0xB03030),
          ], camps: [["pawn", "pawn", "pawn"], ["legion", "legion", "pawn"], ["boss", "legion", "legion"]]),
        T("brd10", "The Marching Song", "Too strong to stand in front of and too slow to catch you. Sing the march, sing the chant, and never stop walking.",
          lv: 10, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Bog Lumberer", 7, .animal, hp: 1.2, dmg: 1.5, color: 0x6A6040, size: 0.42, speed: 3.2),
            X("boss", "Old Mossback", 8, .animal, hp: 2.2, dmg: 1.5, flees: false, named: true, color: 0x405030, speed: 3.3),
          ], camps: [["crawler"], ["crawler", "crawler"], ["boss"]]),
        T("rog10", "The Quiet Door", "You cannot fight the wardens and you are not asked to. Hide, sneak, and find the Paymaster with his back to you.",
          lv: 10, [.rogue], open: false, floor: stone, wall: dark, [
            X("oguard", "Door Warden", 17, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("boss", "Paymaster Dreg", 8, hp: 1.9, dmg: 0.85, named: true, color: 0xC0A020),
          ], camps: [["oguard", "oguard"], ["oguard", "oguard"], ["boss"]]),
        T("shm10", "The Heavy Hand", "Each blow from a quarry ogre is a third of you. Slowed, it lands half as many. Slow first, then everything else.",
          lv: 10, [.shaman], open: false, floor: stone, wall: dark, [
            X("brute", "Quarry Ogre", 7, hp: 1.2, dmg: 1.6, color: 0x907050, size: 0.46, speed: 3.9),
            X("boss", "Maul", 8, hp: 1.8, dmg: 1.6, flees: false, named: true, color: 0x705030, size: 0.5, speed: 3.9),
          ], camps: [["brute"], ["brute"], ["boss"]]),
        T("nec10", "Bone and Patience", "Your skeleton holds one; fear and darkness mind the other. Nothing here dies quickly, and nothing here needs to.",
          lv: 10, [.necromancer], open: true, floor: 0x505848, wall: wood, [
            X("legion", "Grave Robber", 8, hp: 1.2, color: 0x6A6A5A),
            X("boss", "The Robber Chief", 10, hp: 2.2, dmg: 1.1, flees: false, immune: [.root], named: true, color: 0x8A3030),
          ], camps: [["legion"], ["legion", "legion"], ["boss", "legion"]]),
        T("wiz10", "Standing Stones", "Glass stalkers: two of their blows will kill you, and three of your spells will kill them. They must never arrive.",
          lv: 10, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("wolf", "Glass Stalker", 9, hp: 0.65, dmg: 1.7, flees: false, color: 0xA0D0E0, size: 0.34),
            X("boss", "The Stonebreaker", 10, hp: 1.5, dmg: 2.0, flees: false, named: true, color: 0x6090B0, speed: 3.6),
          ], camps: [["wolf"], ["wolf", "wolf"], ["boss"]]),
        T("mag10", "The Elemental's Share", "Send the elemental in first and let it be hit instead of you. Keep it standing; it is the only armour you own.",
          lv: 10, [.magician], open: false, floor: cave, wall: soot, [
            X("gob", "Tunnel Goblin", 7, f: "gob", color: 0xC07040),
            X("boss", "Foreman Grist", 8, f: "gob", hp: 2.0, dmg: 1.15, flees: false, named: true, color: 0xFFD040),
          ], camps: [["gob"], ["gob", "gob"], ["boss", "gob"]]),
        T("enc10", "Three's a Crowd", "Any one of them alone is a fair fight for your animation. They are never alone. Put two to sleep and do not, under any circumstances, wake them.",
          lv: 10, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("fwar", "Mire Bravo", 6, f: "frog", color: 0x3F8F6A),
            X("boss", "Bravo-Captain Ullo", 8, f: "frog", hp: 1.8, dmg: 1.1, flees: false, named: true, color: 0x30B0D0),
          ], camps: [["fwar", "fwar"], ["fwar", "fwar", "fwar"], ["boss", "fwar", "fwar"]]),
    ])

    // MARK: Solo, level 20

    static let soloTwenty = Zone(id: "solo20", name: "Solo Trials: the Second Proving", blurb: "The same question ten levels on, asked of everything you have learned since. Level 20.", scenarios: [
        T("war20", "Hold the Stair", "A chanter who throws fire as well as mending, and the Stair-Captain hits like a door. Bulwark is for when he does. The chanters still need bashing.",
          lv: 20, [.warrior], open: false, floor: stone, wall: dark, [
            X("oleg", "Stair Veteran", 15, color: 0x4F7D3C),
            X("oshm", "Stair Chanter", 15, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
            X("boss", "The Stair-Captain", 17, hp: 2.2, dmg: 1.3, flees: false, named: true, color: 0xB03030, size: 0.5),
          ], camps: [["oleg"], ["oleg", "oshm"], ["oleg"], ["boss", "oshm"]]),
        T("clr20", "The Ossuary", "They come in twos and threes and one of each will frighten you. Root what you are not banishing. The Bone Abbot heals himself by hurting you.",
          lv: 20, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Ossuary Skeleton", 15, .undead, hp: 0.85, color: 0xD8D8C8),
            X("ghoul", "Ossuary Ghoul", 16, .undead, hp: 1.1, ab: ["mobdot"], color: 0x7A9A7A),
            X("shade", "Ossuary Shade", 16, .undead, hp: 0.7, ab: ["mobfear"], color: 0x9090C0),
            X("boss", "The Bone Abbot", 18, .undead, hp: 2.4, dmg: 1.15, ab: ["mobtap"], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel"], ["skel", "shade"], ["skel", "skel", "ghoul"], ["boss", "skel"]]),
        T("pal20", "The Barrow King", "You can calm the dead now, and root them. Take the barrow apart one grave at a time, and save the Lay on Hands for the King.",
          lv: 20, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Barrow Thane", 15, .undead, color: 0xD8D8C8),
            X("bknight", "Barrow Knight", 16, .undead, hp: 1.15, dmg: 1.1, color: 0xB0B0A0, size: 0.42),
            X("shade", "Barrow Seer", 16, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Barrow King", 18, .undead, hp: 2.4, dmg: 1.25, ab: ["mobtap", "mobnuke"], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["skel", "skel"], ["bknight", "shade"], ["bknight", "skel"], ["boss", "bknight"]]),
        T("rng20", "The High Pasture", "Hill giants cannot be rooted and cannot be outfought. They can be snared, and you have a bow, and the whole pasture to back across.",
          lv: 20, [.ranger], open: true, floor: 0x6A7A4A, wall: 0x3A3A2A, [
            X("bear", "Pasture Bear", 24, .animal, f: "", hp: 1.2, color: 0x8B5A2B, size: 0.44),
            X("giant", "Hill Giant", 17, .giant, hp: 1.7, dmg: 1.6, flees: false, immune: [.root, .charm], color: 0xA08060, size: 0.6, speed: 3.4),
            X("boss", "Old Cragfoot", 19, .giant, hp: 2.4, dmg: 1.6, flees: false, immune: [.root, .charm], named: true, color: 0x807050, size: 0.7, speed: 3.5),
          ], camps: [["giant"], ["giant"], ["boss"]], loners: ["bear", "bear", "bear"]),
        T("shd20", "Fear and Snare", "A frightened man runs; a snared, frightened man walks. The Reeve cannot be frightened at all, and for him you have a skeleton and Harm Touch.",
          lv: 20, [.shadowKnight], open: true, floor: 0x5A5A48, wall: wood, [
            X("legion", "Reeve's Man", 18, hp: 1.2, dmg: 1.4, color: 0x6A6A5A),
            X("boss", "The Black Reeve", 20, hp: 2.3, dmg: 1.3, flees: false, immune: [.fear], named: true, color: 0x8A3030, size: 0.5),
          ], camps: [["legion"], ["legion", "legion"], ["boss", "legion"]]),
        T("dru20", "The Borrowed Bear", "The poachers are too many for you. The bears are too much for the poachers. Borrow one, keep an eye on it, and be somewhere else when it remembers itself.",
          lv: 20, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("bear", "Great Bear", 21, .animal, f: "", hp: 1.5, dmg: 1.3, color: 0x8B5A2B, size: 0.48),
            X("brute", "Poacher", 17, hp: 1.1, color: 0x905030),
            X("witch", "Poachers' Herbwife", 17, hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Snare-Hand Morl", 20, hp: 2.6, dmg: 1.3, flees: false, immune: [.charm], named: true, color: 0x704020, size: 0.5),
          ], camps: [["brute", "brute"], ["brute", "brute", "witch"], ["boss", "brute"]], loners: ["bear", "bear", "bear"]),
        T("mnk20", "Silent Halls", "Four to a room, with casters among them. Split them by lying down, and put your fist in the Hall-Singer's mouth every time he opens it.",
          lv: 20, [.monk], open: false, floor: cave, wall: soot, [
            X("gob", "Hall Goblin", 15, f: "gob", color: 0xC07040),
            X("flame", "Hall Flamecaller", 16, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("brute", "Hall Brute", 17, f: "gob", hp: 1.3, dmg: 1.1, color: 0x905030, size: 0.44),
            X("boss", "The Hall-Singer", 18, f: "gob", hp: 2.0, dmg: 1.0, ab: ["mobheal", "mobnuke"], flees: false, named: true, color: 0xFFD040),
          ], camps: [["gob", "gob", "gob", "gob"], ["gob", "gob", "flame", "brute"], ["boss", "brute", "brute"]]),
        T("brd20", "The Long Chorus", "Four behind you at once is not a disaster, it is an audience. Slow their hands with the dirge, keep marching, and wear all of them down together.",
          lv: 20, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Marsh Lumberer", 15, .animal, hp: 1.2, dmg: 1.5, color: 0x6A6040, size: 0.42, speed: 3.2),
            X("boss", "The Drowned Ox", 17, .animal, hp: 2.4, dmg: 1.6, flees: false, named: true, color: 0x405030, size: 0.56, speed: 3.3),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]]),
        T("rog20", "The Counting House", "Three rooms of wardens who would end you in a breath, and a Steward who checks behind him. Open with the knife, poison the blade, and evade when he turns.",
          lv: 20, [.rogue], open: false, floor: stone, wall: dark, [
            X("oguard", "House Warden", 28, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("boss", "Steward Vane", 18, hp: 1.8, dmg: 0.95, named: true, color: 0xC0A020),
          ], camps: [["oguard", "oguard"], ["oguard", "oguard", "oguard"], ["oguard", "oguard"], ["boss"]]),
        T("shm20", "The Giant's Patience", "A giant, then another, then their mother. Slow them, sicken them, mend yourself over time, and sit out of reach of the stamping.",
          lv: 20, [.shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("giant", "Quarry Giant", 17, .giant, hp: 1.5, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6, speed: 3.8),
            X("boss", "Mother Gravel", 19, .giant, hp: 2.2, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], named: true, color: 0x905040, size: 0.72, speed: 3.8),
          ], camps: [["giant"], ["giant"], ["boss"]]),
        T("nec20", "The Borrowed Dead", "The knights standing alone in the halls will serve whoever asks firmly. The Abbess will not. Ask a knight, and send it to her.",
          lv: 20, [.necromancer], open: false, floor: crypt, wall: night, [
            X("bknight", "Standing Knight", 21, .undead, f: "", hp: 1.5, dmg: 1.3, color: 0xB0B0A0, size: 0.44),
            X("skel", "Cloister Skeleton", 17, .undead, color: 0xD8D8C8),
            X("shade", "Cloister Shade", 17, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Hollow Abbess", 21, .undead, hp: 2.8, dmg: 1.3, ab: ["mobtap"], immune: [.charm, .fear], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel"], ["skel", "skel", "shade"], ["boss", "skel"]], loners: ["bknight", "bknight", "bknight"]),
        T("wiz20", "Four Corners", "Four at a time, and slow. Gather them, snare them, and bring the pillar down on all four at once. The Glass King cannot be rooted. He can be outrun.",
          lv: 20, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("wolf", "Glass Hound", 15, hp: 0.7, dmg: 1.2, flees: false, color: 0xA0D0E0, size: 0.34, speed: 3.3),
            X("boss", "The Glass King", 19, hp: 1.7, dmg: 2.0, flees: false, immune: [.root], named: true, color: 0x6090B0, size: 0.5, speed: 3.5),
          ], camps: [["wolf", "wolf", "wolf", "wolf"], ["wolf", "wolf", "wolf", "wolf"], ["boss"]]),
        T("mag20", "Fire Against Fire", "Each forge hand has a caster behind it. The elemental takes the front; your bolts and blades take the back. Burnout before the Overseer, not after.",
          lv: 20, [.magician], open: false, floor: cave, wall: soot, [
            X("brute", "Forge Hand", 16, f: "gob", hp: 1.1, color: 0x905030, size: 0.44),
            X("flame", "Forge Flamecaller", 16, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("witch", "Forge Witch", 16, f: "gob", hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Overseer Slag", 19, f: "gob", hp: 2.4, dmg: 1.25, flees: false, named: true, color: 0xFFD040, size: 0.5),
          ], camps: [["brute"], ["brute", "flame"], ["brute", "witch"], ["boss", "flame"]]),
        T("enc20", "Their Best Against Them", "A pit champion stands alone before each room, stronger than anything in it. Make him yours. Keep the Ringmaster's friends asleep. Mind the leash.",
          lv: 20, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("cguard", "Pit Champion", 21, f: "", hp: 1.5, dmg: 1.4, flees: false, color: 0x2F5F7F, size: 0.46),
            X("fwar", "Pit Fighter", 16, f: "frog", color: 0x3F8F6A),
            X("mystic", "Pit Mender", 16, f: "frog", hp: 0.8, ab: ["mobheal"], color: 0x8FD0C0),
            X("boss", "The Ringmaster", 21, f: "frog", hp: 2.8, dmg: 1.35, flees: false, immune: [.charm, .mez], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["fwar", "fwar", "fwar"], ["fwar", "fwar", "mystic"], ["boss", "fwar", "fwar"]], loners: ["cguard", "cguard", "cguard"]),
    ])

    // MARK: Duos

    static let duos = Zone(id: "duos", name: "Dynamic Duos", blurb: "Two adventurers and no more. Each was built for a particular pair, but any two may try their luck.", scenarios: [
        T("dread10", "Slow and Dread", "Shadow Knight and Shaman. Ogres that would flatten either of you. Slowed, they are a fight; slowed and frightened, they are a meal.",
          lv: 10, [.shadowKnight, .shaman], open: false, floor: stone, wall: dark, [
            X("brute", "Gate Ogre", 9, hp: 1.4, dmg: 1.7, color: 0x907050, size: 0.46),
            X("boss", "Gorm Twice-Fed", 11, hp: 2.6, dmg: 1.7, flees: false, named: true, color: 0x705030, size: 0.56),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]]),
        T("dread20", "Slower and Dreader", "Shadow Knight and Shaman. Giants, in pairs, who stamp. Malaise, slow, and the knight's own dead to stand beside him.",
          lv: 20, [.shadowKnight, .shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("giant", "Gate Giant", 19, .giant, hp: 1.6, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6),
            X("boss", "Thane Underhill", 21, .giant, hp: 3.0, dmg: 1.7, ab: ["stomp"], flees: false, immune: [.charm, .fear], named: true, color: 0x905040, size: 0.74),
          ], camps: [["giant"], ["giant", "giant"], ["boss", "giant"]]),
        T("leash10", "The Lamp and the Lullaby", "Cleric and Enchanter. Three dead to a room. One of you sends them to sleep; the other sends them on.",
          lv: 10, [.cleric, .enchanter], open: false, floor: crypt, wall: night, [
            X("skel", "Chapel Skeleton", 8, .undead, color: 0xD8D8C8),
            X("ghoul", "Chapel Ghoul", 9, .undead, hp: 1.15, ab: ["mobdot"], color: 0x7A9A7A),
            X("boss", "The Verger", 11, .undead, hp: 2.6, dmg: 1.2, immune: [.mez, .charm], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel", "skel"], ["skel", "ghoul", "ghoul"], ["boss", "skel", "ghoul"]]),
        T("leash20", "The Leash and the Lamp", "Cleric and Enchanter. A bound knight stands outside each room, worth three of what is inside. Charm it. The cleric keeps it alive, and banishes it the moment the leash slips.",
          lv: 20, [.cleric, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Bound Knight", 22, .undead, f: "", hp: 1.7, dmg: 1.5, color: 0xB0B0A0, size: 0.46),
            X("skel", "Crypt Skeleton", 18, .undead, color: 0xD8D8C8),
            X("shade", "Crypt Shade", 19, .undead, hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("giant", "Chained Giant", 21, .giant, hp: 1.8, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6),
            X("boss", "The Giant-King's Shade", 23, .undead, hp: 3.4, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.74),
          ], camps: [["skel", "skel", "skel"], ["giant", "shade", "skel"], ["boss", "skel", "skel"]], loners: ["bknight", "bknight", "bknight"]),
        T("fire10", "Behind the Fire", "Rogue and Magician. The elemental holds its attention. The rogue stands where its attention is not. Everything here has far too many hit points for anyone fighting fair.",
          lv: 10, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Hauler", 9, f: "gob", hp: 1.5, dmg: 1.2, color: 0x905030, size: 0.44),
            X("boss", "Boss Clinker", 11, f: "gob", hp: 3.2, dmg: 1.3, flees: false, named: true, color: 0xFFD040, size: 0.52),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]]),
        T("fire20", "Further Behind the Fire", "Rogue and Magician. Witches mend from the back of every room: that is where a rogue goes first, unseen.",
          lv: 20, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Breaker", 17, f: "gob", hp: 1.6, dmg: 1.2, color: 0x905030, size: 0.44),
            X("witch", "Slag Witch", 17, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("boss", "Clinker's Widow", 20, f: "gob", hp: 3.5, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "brute", "witch"], ["boss", "brute", "witch"]]),
        T("thorn10", "Thorns on the Wall", "Warrior and Druid. Rats: dozens, fast, feeble, and far too many to kill one at a time. So do not. Wear thorns and let them kill themselves on you.",
          lv: 10, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Ditch Rat", 9, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.26, speed: 4.8),
            X("boss", "The Rat-Catcher", 12, hp: 3.0, dmg: 1.25, flees: false, named: true, color: 0x504030, size: 0.5),
          ], camps: [["snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "snake"], ["boss", "snake", "snake", "snake"]]),
        T("thorn20", "More Thorns, Higher Wall", "Warrior and Druid. The rats have grown and brought a piper who mends them. Thorns, regrowth, bulwark, and a bash for the piper.",
          lv: 20, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Cellar Rat", 17, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.28, speed: 4.8),
            X("oshm", "Rat-Piper", 17, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Rat-King", 21, hp: 3.2, dmg: 1.35, flees: false, named: true, color: 0x504030, size: 0.56),
          ], camps: [["snake", "snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "oshm"], ["boss", "snake", "snake", "snake", "oshm"]]),
    ])
}

extension World {
    /// One plain monster in an open field. For the harness: how strong a thing can this class kill alone?
    public static func duel(level: Int, hp: Double = 1, dmg: Double = 1, count: Int = 1) -> Scenario {
        T("duel", "Duel", "", lv: level, [.warrior], open: true, floor: grass, wall: wood,
          [X("boss", "Sparring Partner", level, hp: hp, dmg: dmg, flees: false, color: 0x808080)], camps: [Array(repeating: "boss", count: count)])
    }
}
