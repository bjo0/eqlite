import Foundation

// Trials: short scenarios built around what one class, one pair or one three can do that nobody else can.
// A solo trial admits one adventurer of its class, and winning it gives a piece of class gear found nowhere else.
// A duo or trio has a seat for each adventurer, and each seat takes one class or one of a short list.
// A healer's solo trial supplies a companion to keep alive: lose the companion and the trial is lost.
// Nothing in a trial comes back once it is dead: each is a fixed problem, not a place to camp.
//
// Monster keys here are "x.<art>": the part after the dot picks the sprite, and the key as a whole has no
// loot table of its own, so a trial drops ordinary gear of its level.

private func X(_ art: String, _ name: String, _ lv: Int, _ kind: MobKind = .humanoid, f: String = "t", hp: Double = 1, dmg: Double = 1,
               ab: [String] = [], flees: Bool = true, immune: Set<StatusKind> = [], named: Bool = false,
               summons: Bool = false, color: UInt32 = 0x808080, size: Double = 0.38, speed: Double = 4.3,
               weapon: Double = 1, magic: Double = 1, mend: Double = 0, rally: Double = 0, calls: (String, Int)? = nil) -> MobTemplate {
    var m = M("x." + art, name, lv, kind, f: f, hp: hp, dmg: dmg, ab: ab, flees: flees, immune: immune, named: named, summons: summons, color: color, size: size, speed: speed,
      weapon: weapon, magic: magic, mend: mend, calls: calls.map { ("x." + $0.0, $0.1) })
    m.rally = rally
    return m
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

/// `lv` is the level the monsters were written for; `at`, if given, is where the trial is played, and
/// every monster and companion moves up or down by the difference.
private func T(_ id: String, _ name: String, _ blurb: String, lv: Int, at: Int? = nil, _ classes: [ClassKind], open: Bool, floor: UInt32, wall: UInt32,
               _ mobs: [MobTemplate], camps: [[String]], loners: [String] = [], alts: [[ClassKind]] = [], wards: [Ward] = [],
               party: Int? = nil, requires: String? = nil, bane: Bool = false) -> Scenario {
    let seed = id.unicodeScalars.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1.value) }
    let key: (String) -> String = { "x." + $0 }
    // At the level cap a monster's health has outgrown what an adventurer gains, so an endgame trial's
    // monsters stand four levels under it: on stock scripts the Third Proving then plays as it did at 30.
    let play = at ?? lv, shift = play - lv - (at == World.endgame ? 4 : 0)
    // A fight the commissions' gear is made against marks every monster in it as that enemy's.
    let moved = mobs.map { m -> MobTemplate in var m = m; m.level += shift; if bane { m.bane = id }; return m }
    var s = Scenario(id: id, name: name, blurb: blurb, levels: play...(play + 2), maxParty: party ?? classes.count, objective: key(camps.last![0]),
                     templates: table(moved), floor: floor, wall: wall) {
        ground(open: open, seed: seed, camps: camps.map { $0.map(key) }, loners: loners.map(key))
    }
    s.classes = classes; s.alts = alts; s.wards = wards.map { Ward($0.name, $0.cls, $0.level + shift) }; s.requires = requires
    if classes.count == 1 && World.trialRewards.contains(where: { $0.id == id }) { s.reward = id }
    if World.commissionGear.contains(where: { $0.id == id }) { s.reward = id }
    if classes.count > 1 {
        let mine = World.seatRewards.filter { $0.id.hasPrefix(id + ".") }.map { $0.id }.sorted()
        if mine.count == classes.count { s.seatRewards = mine }
    }
    return s
}

private let grass: UInt32 = 0x5C7A3E, wood: UInt32 = 0x2F4A22, stone: UInt32 = 0x5E5A52, dark: UInt32 = 0x24211C
private let crypt: UInt32 = 0x55505E, night: UInt32 = 0x1E1B24, cave: UInt32 = 0x6A4A3A, soot: UInt32 = 0x2A1814

extension World {
    public static let trials: [Zone] = [soloThree, soloTen, soloTwenty, soloThirty, duos, trios, commissions]

    // MARK: Solo, level 3

    static let soloThree = Zone(id: "solo3", name: "Solo Trials: First Steps", blurb: "One adventurer, alone, with the handful of things their class knows by now. Level 3.", scenarios: [
        T("war3", "The Practice Ring", "Nothing clever. One at a time, a kick whenever it is ready, and sit down between bouts. The third bout is two at once.",
          lv: 3, [.warrior], open: false, floor: stone, wall: dark, [
            X("pawn", "Ring Novice", 2, color: 0x5E8C4A),
            X("legion", "Ring Bruiser", 3, color: 0x4F7D3C),
            X("boss", "Sergeant Pell", 4, hp: 1.5, flees: false, named: true, color: 0x2E6B2E),
          ], camps: [["pawn"], ["legion"], ["legion", "pawn"], ["boss"]]),
        T("clr3", "The Pilgrim's Road", "Pilgrim Osk does the fighting and you keep him on his feet. Heal before he needs it, not after, and Strike when he does not. If Osk falls, the trial is lost.",
          lv: 3, [.cleric], open: true, floor: 0x5A5A48, wall: wood, [
            X("skel", "Roadside Bones", 2, .undead, color: 0xD8D8C8),
            X("ghoul", "Ditch Ghoul", 3, .undead, hp: 1.1, color: 0x7A9A7A),
            X("boss", "The Toll-Taker", 4, .undead, hp: 1.8, dmg: 1.1, named: true, color: 0x50C050),
          ], camps: [["skel"], ["skel", "skel"], ["ghoul", "skel"], ["boss", "skel"]], wards: [Ward("Pilgrim Osk", .warrior, 2)]),
        T("pal3", "First Vigil", "The dead burn under your ward, and nothing else you know hits as hard. The Vigil-Breaker drinks what he takes from you: keep Lay on Hands for him.",
          lv: 3, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Chapel Bones", 3, .undead, color: 0xD8D8C8),
            X("boss", "The Vigil-Breaker", 4, .undead, hp: 1.6, dmg: 1.1, ab: ["mobtap"], named: true, color: 0xB0B0A0),
          ], camps: [["skel"], ["skel", "skel"], ["boss"]]),
        T("rng3", "The Hedge Line", "Hedge trolls: slow, and far too strong to trade blows with. Shoot as they come, set the swarm on them, and give ground.",
          lv: 3, [.ranger], open: true, floor: grass, wall: wood, [
            X("brute", "Hedge Troll", 3, hp: 1.2, dmg: 1.6, color: 0x905030, size: 0.44, speed: 3.0),
            X("boss", "Old Bramblejaw", 4, hp: 1.7, dmg: 1.6, flees: false, named: true, color: 0x704020, speed: 3.1),
          ], camps: [["brute"], ["brute"], ["boss"]]),
        T("shd3", "A Small Cruelty", "The footpads are a fair fight. Their chief is not, and was never meant to be: blight him, and when he is winning, touch him.",
          lv: 3, [.shadowKnight], open: true, floor: 0x5A5A48, wall: wood, [
            X("legion", "Footpad", 3, color: 0x6A6A5A),
            X("boss", "Chief Marrow", 4, hp: 1.8, dmg: 1.2, flees: false, named: true, color: 0x8A3030),
          ], camps: [["legion"], ["legion"], ["boss"]]),
        T("dru3", "The Briar Patch", "Mud-lumps hit like a falling tree and move like one once snared. Snare, burn, step back. One that reaches you holds you in the mud until it is stunned: the Dizzying Blast, then step away.",
          lv: 3, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("brute", "Mud-Lump", 2, hp: 0.9, dmg: 2.3, ab: ["mudgrip"], flees: false, color: 0x504840, size: 0.44, speed: 3.2),
            X("boss", "The Big Lump", 3, hp: 1.1, dmg: 2.3, ab: ["mudgrip"], flees: false, named: true, color: 0x303030, speed: 3.2),
          ], camps: [["brute"], ["brute"], ["boss"]]),
        T("mnk3", "Play Dead", "Two at every fire and you want one. Walk in, fall down, and get up when one of them has gone home.",
          lv: 3, [.monk], open: true, floor: grass, wall: wood, [
            X("pawn", "Fire-Sitter", 2, color: 0x5E8C4A),
            X("boss", "Cinder", 4, hp: 1.6, flees: false, named: true, color: 0xB03030),
          ], camps: [["pawn", "pawn"], ["pawn", "pawn"], ["boss", "pawn", "pawn"]]),
        T("brd3", "First Verse", "Two songs and a sword. The anthem and the chant each last a few breaths: keep both going and you are worth two of yourself.",
          lv: 3, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Reed Crawler", 2, .animal, flees: false, color: 0x6A6040, size: 0.4),
            X("boss", "The Old Snapper", 3, .animal, hp: 1.6, dmg: 1.1, flees: false, named: true, color: 0x405030),
          ], camps: [["crawler"], ["crawler", "crawler"], ["boss"]]),
        T("rog3", "The Sleeping Porter", "You learned to hide today. The gatemen would kill you in two blows and do not need to see you. The Porter has his back to the door.",
          lv: 3, [.rogue], open: false, floor: stone, wall: dark, [
            X("oguard", "Gateman", 10, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("boss", "Porter Lubb", 3, hp: 1.7, dmg: 0.85, named: true, color: 0xC0A020),
          ], camps: [["oguard"], ["oguard", "oguard"], ["boss"]]),
        T("shm3", "Spirit and Sinew", "Everything you know makes you a little harder to kill. Wear all of it before the first blow, frost them as they come, and mend yourself in the gaps.",
          lv: 3, [.shaman], open: false, floor: stone, wall: dark, [
            X("brute", "Quarry Whelp", 1, hp: 1.3, dmg: 1.2, flees: false, color: 0x907050, size: 0.42),
            X("boss", "Knuckle", 3, hp: 1.0, dmg: 1.2, flees: false, named: true, color: 0x705030, size: 0.48),
          ], camps: [["brute"], ["brute"], ["boss"]]),
        T("nec3", "Thin Blood", "They hit softly and take a very long time to fall. So rot them, drink from them, and let the fight pay for itself.",
          lv: 3, [.necromancer], open: true, floor: 0x505848, wall: wood, [
            X("legion", "Bog Wader", 2, hp: 1.2, dmg: 0.6, flees: false, color: 0x6A6A5A, speed: 3.8),
            X("boss", "The Long Wader", 3, hp: 1.5, dmg: 0.7, flees: false, named: true, color: 0x8A3030, speed: 3.8),
          ], camps: [["legion"], ["legion"], ["boss"]]),
        T("wiz3", "Glass Jaw", "Glass pups: three of their bites will finish you and two of your shocks will finish them. Start casting from as far away as you can see.",
          lv: 3, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("wolf", "Glass Pup", 2, hp: 0.6, dmg: 1.5, flees: false, color: 0xA0D0E0, size: 0.3, speed: 3.2),
            X("boss", "The Glass Mother", 3, hp: 0.75, dmg: 1.6, flees: false, named: true, color: 0x6090B0, speed: 3.2),
          ], camps: [["wolf"], ["wolf"], ["boss"]]),
        T("mag3", "The Lent Hand", "Send the elemental first and wait until they are all looking at it. Then burn them from behind it.",
          lv: 3, [.magician], open: false, floor: cave, wall: soot, [
            X("gob", "Scrap Goblin", 2, f: "gob", flees: false, color: 0xC07040),
            X("boss", "Under-Foreman Nib", 3, f: "gob", hp: 1.5, dmg: 1.1, flees: false, named: true, color: 0xFFD040),
          ], camps: [["gob"], ["gob"], ["boss", "gob"]]),
        T("enc3", "One Too Many", "Always two, and your animation can hold one. Put the other to sleep, choke the one that is awake, and leave the sleeper alone.",
          lv: 3, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("fwar", "Mire Tadpole", 1, f: "frog", flees: false, color: 0x3F8F6A),
            X("boss", "Bully Gulp", 3, f: "frog", hp: 1.3, dmg: 1.0, flees: false, named: true, color: 0x30B0D0),
          ], camps: [["fwar", "fwar"], ["fwar", "fwar"], ["boss", "fwar"]]),
    ])

    // MARK: Solo, level 10

    static let soloTen = Zone(id: "solo10", name: "Solo Trials: the First Proving", blurb: "One adventurer, alone, against a problem their class is the answer to. Level 10.", scenarios: [
        T("war10", "The Drill Yard", "Nobody is going to heal you, so sit between fights. The chanters mend what you break: bash when their hands come up.",
          lv: 10, [.warrior], open: false, floor: stone, wall: dark, [
            X("legion", "Yard Recruit", 7, color: 0x5E8C4A),
            X("oshm", "Yard Chanter", 7, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "Drillmaster Hask", 9, hp: 1.8, dmg: 1.0, flees: false, named: true, color: 0x2E6B2E),
          ], camps: [["legion"], ["legion", "oshm"], ["legion", "legion"], ["boss", "oshm"]]),
        T("clr10", "The Shallow Graves", "Brother Hale holds one of the dead and you hold him up. Root the second, banish the third, and watch for the whisperers who burn him from the back. If Hale falls, the trial is lost.",
          lv: 10, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Restless Digger", 8, .undead, color: 0xD8D8C8),
            X("ghoul", "Grave Ghoul", 9, .undead, hp: 1.1, ab: ["mobdot"], color: 0x7A9A7A),
            X("shade", "Grave Whisperer", 9, .undead, hp: 0.7, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Sexton", 10, .undead, hp: 2.2, dmg: 1.1, named: true, color: 0x50C050),
          ], camps: [["skel"], ["skel", "skel"], ["ghoul", "skel", "shade"], ["boss", "shade"]], wards: [Ward("Brother Hale", .warrior, 9)]),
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
        T("dru10", "Thornwalk", "Old Bram swings at anything and blocks nothing. Put thorns and bark on him, hold the second burner in roots, snare what runs, and mend him between swings. The wolves are not your concern. If Bram falls, the trial is lost.",
          lv: 10, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("gwolf", "Thornwalk Wolf", 13, .animal, f: "", color: 0x777777, size: 0.34),
            X("brute", "Charcoal Burner", 9, hp: 1.4, dmg: 1.3, color: 0x504840, size: 0.44, speed: 3.6),
            X("boss", "The Axe-Warden", 11, hp: 2.4, dmg: 1.4, flees: false, named: true, color: 0x303030, speed: 3.6),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]], loners: ["gwolf", "gwolf", "gwolf"], wards: [Ward("Old Bram", .warrior, 9)]),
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
        T("shm10", "The Heavy Hand", "Each blow from a quarry ogre is a third of Quarryman Dunn. Slowed, it lands half as many. Slow first, then strength and skin on Dunn, then mend what still gets through. If Dunn falls, the trial is lost.",
          lv: 10, [.shaman], open: false, floor: stone, wall: dark, [
            X("brute", "Quarry Ogre", 9, hp: 1.3, dmg: 1.7, color: 0x907050, size: 0.46, speed: 3.9),
            X("boss", "Maul", 10, hp: 2.0, dmg: 1.7, flees: false, named: true, color: 0x705030, size: 0.5, speed: 3.9),
          ], camps: [["brute"], ["brute"], ["brute", "brute"], ["boss"]], wards: [Ward("Quarryman Dunn", .warrior, 9)]),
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

    static let soloTwenty = Zone(id: "solo20", name: "Solo Trials: the Second Proving", blurb: "The same question ten levels on, asked of everything you have learned since. Level 20.", scenarios: twenty)

    static let twenty: [Scenario] = [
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
    ]

    // MARK: The Third Proving

    /// Where the Third Proving, the duos and the trios are played: at the top, with everything each
    /// class will ever learn in hand, for gear that carries a guild into the endgame. They were written
    /// for lower levels and moved up (see T). Nothing holds anyone back on the way.
    public static let endgame = 48

    static let soloThirty = Zone(id: "solo30", name: "Solo Trials: the Third Proving", blurb: "Each class's own question, asked at the top with everything it will ever learn: level 48 to 50.", scenarios: [
        T("war30", "The Champion's Round", "Four bouts, four habits to break. The berserker must fall before you do: Bulwark early. Two chanters mend each other: bash one, then the other. The third man closes his own wounds, so never stop swinging. And the Champion drags back anyone who walks off to rest.",
          lv: 30, at: endgame, [.warrior], open: false, floor: stone, wall: dark, [
            X("legion", "Round Berserker", 23, hp: 0.75, dmg: 1.8, flees: false, color: 0xB05030),
            X("oshm", "Round Chanter", 23, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("oleg", "Round Mender", 24, hp: 1.1, flees: false, color: 0x4F9D6C, mend: 0.3),
            X("boss", "The Standing Champion", 25, hp: 2.2, dmg: 1.3, flees: false, named: true, summons: true, color: 0xB03030, size: 0.5),
          ], camps: [["legion"], ["oshm", "oshm"], ["oleg"], ["boss", "oshm"]]),
        T("clr30", "The Last Vigil", "Ser Anwen holds the line, and each blow from a Vigil-Breaker is a quarter of her. Complete Heal is slow and total: start it before she needs it. The shades throw fire and fear from the back: banish them first. If Anwen falls, the trial is lost.",
          lv: 30, at: endgame, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Vigil Bones", 23, .undead, hp: 0.85, color: 0xD8D8C8),
            X("bknight", "Vigil-Breaker", 25, .undead, hp: 1.2, dmg: 1.7, color: 0xB0B0A0, size: 0.44),
            X("shade", "Vigil Shade", 24, .undead, hp: 0.7, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("boss", "The Unshriven", 27, .undead, hp: 2.6, dmg: 1.5, ab: ["mobtap"], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel"], ["bknight", "shade"], ["bknight", "skel", "skel"], ["boss", "shade"]], wards: [Ward("Ser Anwen", .warrior, 28)]),
        T("pal30", "The Unhallowed Well", "The dead here have the living behind them. Your ward does nothing to a cultist, and a cultist's chant puts a thrall back on its feet: stun the chant, then cut down the one chanting. The Well-Keeper mends himself too. Keep a stun for him and Lay on Hands for yourself.",
          lv: 30, at: endgame, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Well Thrall", 23, .undead, color: 0xD8D8C8),
            X("bknight", "Drowned Knight", 24, .undead, hp: 1.15, dmg: 1.1, color: 0xB0B0A0, size: 0.42),
            X("witch", "Well Cultist", 24, hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("boss", "The Well-Keeper", 26, hp: 2.4, dmg: 1.2, ab: ["mobheal", "mobtap"], flees: false, named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["skel", "witch"], ["bknight", "witch"], ["bknight", "skel", "witch"], ["boss", "bknight"]]),
        T("rng30", "The Wind Pasture", "Nothing here can be snared, and all of it outruns you. But it can be rooted. Root, walk out of reach, shoot until the roots give, and root again. The menders stand still at the back: shoot them first.",
          lv: 30, at: endgame, [.ranger], open: true, floor: 0x6A7A4A, wall: 0x3A3A2A, [
            X("legion", "Plains Runner", 25, hp: 1.2, dmg: 1.7, flees: false, immune: [.snare], color: 0xC0A060, speed: 5.6),
            X("witch", "Runners' Mender", 24, hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Swift Hroth", 27, hp: 2.2, dmg: 1.7, flees: false, immune: [.snare], named: true, color: 0x807050, size: 0.5, speed: 5.4),
          ], camps: [["legion"], ["legion", "witch"], ["boss", "witch"]]),
        T("shd30", "The Sunken Chapel", "The dead do not frighten, so the old trick is no use. Three to a room is two too many: lie down, let the far ones lose interest, and stand up to the one at your feet. Ward them and drink them. The Gravecaller is alive and frightens very well, but he mends himself: bash the chant.",
          lv: 30, at: endgame, [.shadowKnight], open: false, floor: crypt, wall: night, [
            X("skel", "Chapel Dead", 25, .undead, dmg: 1.2, immune: [.fear], color: 0xD8D8C8),
            X("ghoul", "Chapel Rotter", 25, .undead, hp: 1.1, ab: ["mobdot"], immune: [.fear], color: 0x7A9A7A),
            X("boss", "The Gravecaller", 27, hp: 2.3, dmg: 1.2, ab: ["mobheal", "mobnuke"], flees: false, named: true, color: 0x8A3030, size: 0.5),
          ], camps: [["skel", "skel"], ["skel", "skel", "ghoul"], ["boss", "skel", "skel"]]),
        T("dru30", "What Grows Back", "Moss trolls close their own wounds, and claws barely mark them, so a borrowed bear is no answer here. Fire is. Snare one, root its friend, and lay every burning thing you know on the same troll at once: it must lose blood faster than it grows it. You can leave in a hurry if it goes wrong.",
          lv: 30, at: endgame, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("bear", "Marsh Bear", 29, .animal, f: "", hp: 1.5, dmg: 1.3, color: 0x8B5A2B, size: 0.48),
            X("brute", "Moss Troll", 24, hp: 1.2, dmg: 1.5, flees: false, immune: [.charm], color: 0x507040, size: 0.46, speed: 3.3, weapon: 0.3, mend: 0.3),
            X("witch", "Bog Witch", 24, hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Old Regrowth", 27, hp: 2.2, dmg: 1.5, flees: false, immune: [.charm], named: true, color: 0x304820, size: 0.56, speed: 3.4, weapon: 0.3, mend: 0.35),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "witch"]], loners: ["bear", "bear", "bear"]),
        T("mnk30", "The Slow Wardens", "A warden at every fire, slow and far beyond you, and nothing you were sent for stands apart from one. Throw from as far off as you can and let the quick ones outrun their warden to you. Lie down. The furthest loses interest first: get up when the warden has gone home and the one at your feet has not.",
          lv: 30, at: endgame, [.monk], open: true, floor: 0x6A5A4A, wall: soot, [
            X("oguard", "Fire Warden", 33, hp: 1.5, dmg: 1.6, flees: false, color: 0x2F5F7F, size: 0.48, speed: 3.3),
            X("gob", "Fire Runner", 23, f: "t", color: 0xC07040, speed: 4.9),
            X("boss", "The Quick Singer", 26, hp: 2.0, dmg: 1.0, ab: ["mobheal", "mobnuke"], flees: false, named: true, color: 0xFFD040, speed: 4.9),
          ], camps: [["gob", "oguard"], ["gob", "gob", "oguard"], ["boss", "oguard", "oguard"]]),
        T("brd30", "The Drover's Hounds", "The oxen are slow enough to walk away from, as before. The hounds are not: no march outpaces them. So a hound sleeps to the lullaby, or stands bound by the chant, while the oxen follow you round the field. Kill the hounds one at a time, face to face, behind the psalm.",
          lv: 30, at: endgame, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Drove Ox", 23, .animal, hp: 1.2, dmg: 1.5, flees: false, color: 0x6A6040, size: 0.44, speed: 3.2),
            X("wolf", "Ox-Hound", 23, .animal, hp: 0.8, dmg: 1.2, flees: false, immune: [.snare], color: 0x808088, size: 0.34, speed: 5.6),
            X("boss", "The Drover", 25, hp: 2.2, dmg: 1.5, flees: false, named: true, color: 0x405030, size: 0.5, speed: 3.3),
          ], camps: [["crawler", "wolf"], ["crawler", "crawler", "wolf"], ["boss", "wolf", "wolf"]]),
        T("rog30", "The Changing of the Guard", "Out of doors this time, and the wardens walk. Watch a round before you move. The Bursar keeps a mender at his shoulder and closes his own cuts besides: knife the mender first, then open on him from behind, and evade to get behind him again before he heals over.",
          lv: 30, at: endgame, [.rogue], open: true, floor: 0x5A5A48, wall: dark, [
            X("oguard", "Walking Warden", 36, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("witch", "Bursar's Mender", 24, hp: 0.7, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Bursar Quill", 26, hp: 1.8, dmg: 0.95, named: true, color: 0xC0A020, mend: 0.25),
          ], camps: [["oguard", "oguard"], ["oguard", "witch"], ["boss", "witch"]], loners: ["oguard", "oguard", "oguard"]),
        T("shm30", "The Rival Circle", "Their witch-doctors do what you do: mend the thrall and rot you. Slow the thrall and give it to your spirit. Root one witch-doctor, poison the other past what she can mend, and feed on yourself for the mana, because this is a long night.",
          lv: 30, at: endgame, [.shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("brute", "Circle Thrall", 24, hp: 1.4, dmg: 1.6, flees: false, color: 0x907050, size: 0.46, speed: 3.8),
            X("oshm", "Circle Witch-Doctor", 24, hp: 0.9, ab: ["mobheal", "mobdot"], color: 0x7FB0A0),
            X("boss", "Grandmother Ash", 27, hp: 2.2, dmg: 1.0, ab: ["mobheal", "mobnuke", "mobdot"], flees: false, named: true, color: 0x905040, size: 0.5),
          ], camps: [["brute", "oshm"], ["brute", "oshm", "oshm"], ["boss", "brute", "oshm"]]),
        T("nec30", "The Unafraid", "Zealots: nothing dead to borrow, and nothing here that will run from you. So the skeleton holds one, sleep holds another, and darkness and rot do the rest. The Inquisitor cannot be stilled or frightened. When he turns to you, die convincingly.",
          lv: 30, at: endgame, [.necromancer], open: false, floor: stone, wall: night, [
            X("legion", "Zealot", 24, hp: 1.1, flees: false, immune: [.fear, .charm], color: 0xC0C0D0),
            X("witch", "Zealot Chaplain", 24, hp: 0.8, ab: ["mobheal"], flees: false, immune: [.fear, .charm], color: 0xE0E0A0),
            X("boss", "The Inquisitor", 28, hp: 2.6, dmg: 1.3, ab: ["mobnuke"], flees: false, immune: [.fear, .charm, .mez], named: true, color: 0xD0D0E0, size: 0.5),
          ], camps: [["legion", "legion"], ["legion", "legion", "witch"], ["boss", "witch"]]),
        T("wiz30", "The Tide", "One at a time, each of them enormous, and each closing its wounds while you catch your breath. So you may not catch it. Root, burn without pause, harvest the moment it is ready, and start the next spell before the roots give. The Herald cannot be rooted. It can be snared, and you can whirl it.",
          lv: 30, at: endgame, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("giant", "Tide Giant", 25, .giant, hp: 1.3, dmg: 2.0, flees: false, immune: [.charm], color: 0x6090B0, size: 0.6, speed: 3.4, mend: 0.25),
            X("boss", "The Tide's Herald", 27, .giant, hp: 1.8, dmg: 2.2, flees: false, immune: [.root, .charm], named: true, color: 0x4070A0, size: 0.7, speed: 3.5, mend: 0.3),
          ], camps: [["giant"], ["giant"], ["boss"]]),
        T("mag30", "The Kiln-Born", "Your bolts slide off the kiln-born, and only the elemental's fists leave a mark. So it is the sword now and you are its squire: burnout, mend it, and keep it standing. The kiln-witches at the back are flesh. Those are yours.",
          lv: 30, at: endgame, [.magician], open: false, floor: cave, wall: soot, [
            X("brute", "Kiln-Born", 24, f: "gob", hp: 1.1, flees: false, color: 0xD06030, size: 0.44, magic: 0.25),
            X("witch", "Kiln-Witch", 24, f: "gob", hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0xA0D060),
            X("boss", "The Kiln-Heart", 27, f: "gob", hp: 2.2, dmg: 1.25, flees: false, named: true, color: 0xFF7020, size: 0.52, magic: 0.25),
          ], camps: [["brute"], ["brute", "witch"], ["brute", "brute", "witch"], ["boss", "witch"]]),
        T("enc30", "The Sleeping Room", "Nobody here will be led: no champion to borrow. Five to a room. Put the whole room to sleep in one breath, wake one, and let your animation and the choke have it. The Dream-Warden will not sleep, and four of his will, for as long as you keep count. Wear the rune.",
          lv: 30, at: endgame, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("fwar", "Dream-Bound", 23, f: "frog", hp: 0.8, immune: [.charm], color: 0x3F8F6A),
            X("mystic", "Dream-Mender", 24, f: "frog", hp: 0.7, ab: ["mobheal"], immune: [.charm], color: 0x8FD0C0),
            X("boss", "The Dream-Warden", 27, f: "frog", hp: 2.2, dmg: 1.2, ab: ["mobnuke"], flees: false, immune: [.charm, .mez], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["fwar", "fwar", "fwar", "fwar"], ["fwar", "fwar", "fwar", "fwar", "mystic"], ["boss", "fwar", "fwar", "fwar", "fwar"]]),
    ])

    // MARK: Duos

    public static let duos = Zone(id: "duos", name: "Dynamic Duos", blurb: "Two adventurers and no more, at the top: 48 to 50, three to each pair and each harder than the last. In every pair at least one seat for a class a full group leaves at home: a knight, a ranger, a druid, a bard, a pet-caster. Each seat wins gear of its own, made for the endgame and found nowhere else.", scenarios: [
        T("dread1", "Slow and Dread", "Shadow Knight and Shaman. Ogres that would flatten either of you. Slowed, they are a fight; slowed and frightened, they are a meal.",
          lv: 10, at: endgame, [.shadowKnight, .shaman], open: false, floor: stone, wall: dark, [
            X("brute", "Gate Ogre", 9, hp: 1.4, dmg: 1.7, color: 0x907050, size: 0.46),
            X("boss", "Gorm Twice-Fed", 11, hp: 2.6, dmg: 1.7, flees: false, named: true, color: 0x705030, size: 0.56),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]]),
        T("dread2", "Slower and Dreader", "Shadow Knight and Shaman. Giants, in pairs, who stamp. Malaise, slow, and the knight's own dead to stand beside him.",
          lv: 20, at: endgame, [.shadowKnight, .shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("giant", "Gate Giant", 19, .giant, hp: 1.6, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6),
            X("boss", "Thane Underhill", 21, .giant, hp: 3.0, dmg: 1.7, ab: ["stomp"], flees: false, immune: [.charm, .fear], named: true, color: 0x905040, size: 0.74),
          ], camps: [["giant"], ["giant", "giant"], ["boss", "giant"]]),
        T("leash1", "The Lamp and the Lullaby", "Paladin or Cleric, with Enchanter or Bard. Three dead to a room. One of you sends them to sleep; the other sends them on.",
          lv: 10, at: endgame, [.paladin, .enchanter], open: false, floor: crypt, wall: night, [
            X("skel", "Chapel Skeleton", 8, .undead, color: 0xD8D8C8),
            X("ghoul", "Chapel Ghoul", 9, .undead, hp: 1.15, ab: ["mobdot"], color: 0x7A9A7A),
            X("boss", "The Verger", 11, .undead, hp: 2.6, dmg: 1.2, immune: [.mez, .charm], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel", "skel"], ["skel", "ghoul", "ghoul"], ["boss", "skel", "ghoul"]], alts: [[.cleric], [.bard]]),
        T("leash2", "The Leash and the Lamp", "Paladin and Enchanter. A bound knight stands outside each room, worth three of what is inside. Charm it. The paladin keeps it alive, and puts it down the moment the leash slips.",
          lv: 20, at: endgame, [.paladin, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Bound Knight", 22, .undead, f: "", hp: 1.7, dmg: 1.5, color: 0xB0B0A0, size: 0.46),
            X("skel", "Crypt Skeleton", 18, .undead, color: 0xD8D8C8),
            X("shade", "Crypt Shade", 19, .undead, hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("giant", "Chained Giant", 21, .giant, hp: 1.8, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6),
            X("boss", "The Giant-King's Shade", 23, .undead, hp: 3.4, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.74),
          ], camps: [["skel", "skel", "skel"], ["giant", "shade", "skel"], ["boss", "skel", "skel"]], loners: ["bknight", "bknight", "bknight"], alts: [[.cleric], [.bard]]),
        T("fire1", "Behind the Fire", "Rogue with Magician or Necromancer. The pet holds its attention. The rogue stands where its attention is not. Everything here has far too many hit points for anyone fighting fair.",
          lv: 10, at: endgame, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Hauler", 9, f: "gob", hp: 1.5, dmg: 1.2, color: 0x905030, size: 0.44),
            X("boss", "Boss Clinker", 11, f: "gob", hp: 3.2, dmg: 1.3, flees: false, named: true, color: 0xFFD040, size: 0.52),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]], alts: [[], [.necromancer]]),
        T("fire2", "Further Behind the Fire", "Rogue and Magician. Witches mend from the back of every room: that is where a rogue goes first, unseen.",
          lv: 20, at: endgame, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Breaker", 17, f: "gob", hp: 1.6, dmg: 1.2, color: 0x905030, size: 0.44),
            X("witch", "Slag Witch", 17, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("boss", "Clinker's Widow", 20, f: "gob", hp: 3.5, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "brute", "witch"], ["boss", "brute", "witch"]], alts: [[], [.necromancer]]),
        T("thorn1", "Thorns on the Wall", "A tank and a Druid or Ranger. Rats: dozens, fast, feeble, and far too many to kill one at a time. So do not. Wear thorns and let them kill themselves on you.",
          lv: 10, at: endgame, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Ditch Rat", 9, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.26, speed: 4.8),
            X("boss", "The Rat-Catcher", 12, hp: 3.0, dmg: 1.25, flees: false, named: true, color: 0x504030, size: 0.5),
          ], camps: [["snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "snake"], ["boss", "snake", "snake", "snake"]], alts: [[.paladin, .shadowKnight], [.ranger]]),
        T("thorn2", "More Thorns, Higher Wall", "Warrior and Druid. The rats have grown and brought a piper who mends them. Thorns, regrowth, bulwark, and a bash for the piper.",
          lv: 20, at: endgame, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Cellar Rat", 17, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.28, speed: 4.8),
            X("oshm", "Rat-Piper", 17, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Rat-King", 21, hp: 3.2, dmg: 1.35, flees: false, named: true, color: 0x504030, size: 0.56),
          ], camps: [["snake", "snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "oshm"], ["boss", "snake", "snake", "snake", "oshm"]], alts: [[.paladin, .shadowKnight], [.ranger]]),
        T("dread3", "Slowest and Dreadest", "Shadow Knight and Shaman. The giants have brought a rime-singer who mends them, and their Jarl fears nothing. Silence the singer first: frighten her off, or kill her while the giants are slowed.",
          lv: 30, at: endgame, [.shadowKnight, .shaman], open: false, floor: 0x4A5560, wall: 0x1A2028, [
            X("giant", "Rime Giant", 28, .giant, hp: 1.6, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0x8AA8C0, size: 0.6),
            X("oshm", "Rime-Singer", 28, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0xB0D0E0),
            X("boss", "Jarl Hoarfrost", 31, .giant, hp: 3.0, dmg: 1.7, ab: ["stomp"], flees: false, immune: [.charm, .fear], named: true, color: 0x6080A0, size: 0.74),
          ], camps: [["giant"], ["giant", "oshm"], ["boss", "giant", "oshm"]]),
        T("leash3", "Two Leashes, One Lamp", "Paladin and Enchanter. Two bound knights stand outside now, and the rooms hold ghouls whose rot does not wash off. Charm one knight, put the other to sleep, and keep the cures coming.",
          lv: 30, at: endgame, [.paladin, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Oath-Bound Knight", 32, .undead, f: "", hp: 1.7, dmg: 1.5, color: 0xB0B0A0, size: 0.46),
            X("skel", "Vault Skeleton", 28, .undead, color: 0xD8D8C8),
            X("ghoul", "Vault Ghoul", 29, .undead, hp: 1.15, ab: ["mobdot"], color: 0x7A9A7A),
            X("shade", "Vault Shade", 29, .undead, hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("boss", "The Oath-Keeper", 33, .undead, hp: 3.4, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.74),
          ], camps: [["skel", "ghoul", "ghoul"], ["ghoul", "shade", "skel"], ["boss", "ghoul", "shade"]], loners: ["bknight", "bknight", "bknight", "bknight"], alts: [[.cleric], [.bard]]),
        T("fire3", "The Whole Foundry", "Rogue and Magician. Flamecallers stand beside the witches now, and they aim at whoever is hurting them most. The pet takes the breakers; the rogue has two soft targets and must choose the order.",
          lv: 30, at: endgame, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Foundry Breaker", 26, f: "gob", hp: 1.6, dmg: 1.2, color: 0x905030, size: 0.44),
            X("witch", "Foundry Witch", 27, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("flame", "Foundry Flamecaller", 27, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "Forgemaster Clinker", 30, f: "gob", hp: 3.5, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "flame", "witch"], ["boss", "brute", "witch", "flame"]], alts: [[], [.necromancer]]),
        T("thorn3", "The Wall Itself", "Warrior and Druid. The rats come with wolves that bite hard enough to matter, and a piper to mend them. Thorns will not kill a wolf: pick those off by hand while the rats break on you.",
          lv: 30, at: endgame, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Sewer Rat", 26, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.28, speed: 4.8),
            X("crawler", "Ratter's Wolf", 27, .animal, hp: 0.9, dmg: 0.85, flees: false, color: 0x606068, size: 0.4, speed: 4.4),
            X("oshm", "Rat-Piper", 27, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Rat-Emperor", 31, hp: 3.2, dmg: 1.35, flees: false, named: true, color: 0x504030, size: 0.56),
          ], camps: [["snake", "snake", "snake", "snake", "crawler"], ["snake", "snake", "snake", "snake", "crawler", "oshm"], ["boss", "snake", "snake", "crawler", "oshm"]], alts: [[.paladin, .shadowKnight], [.ranger]]),
    ])

    // MARK: Trios

    public static let trios = Zone(id: "trios", name: "Trios", blurb: "Three adventurers and no more, at the top: 48 to 50, two to each three. Each seat takes one class or one of a short list, and wins gear of its own, made for the endgame and found nowhere else.", scenarios: trio(up: 0) + trioTwenty)

    static func trio(up: Int) -> [Scenario] { [
        T(up == 0 ? "hold1" : "hold2", up == 0 ? "Hold, Mend, Hush" : "Hold Harder", "A tank, a healer, and an Enchanter or Bard. Four to a room and a chanter among them. One of you stands in front, one keeps them standing, one decides how many are awake.",
          lv: 10 + up, at: endgame, [.warrior, .cleric, .enchanter], open: false, floor: stone, wall: dark, [
            X("legion", "Hall Legionnaire", 10 + up, color: 0x5E8C4A),
            X("oshm", "Hall Chanter", 10 + up, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
            X("boss", "Captain Thrum", 12 + up, hp: 3.2, dmg: 1.4, flees: false, immune: [.mez, .charm, .fear], named: true, color: 0xB03030, size: 0.54),
          ], camps: [["legion", "legion", "legion"], ["legion", "legion", "legion", "oshm"], ["boss", "legion", "legion", "oshm"]],
          alts: [[.paladin, .shadowKnight], [.druid, .shaman], [.bard]]),
        T(up == 0 ? "pets1" : "pets2", up == 0 ? "Three Leashes" : "Three Shorter Leashes", "Magician, Necromancer, and an Enchanter or Shaman. No armour among you and nobody to heal you. Three pets and three masters who must never be the ones being hit.",
          lv: 10 + up, at: endgame, [.magician, .necromancer, .enchanter], open: false, floor: cave, wall: soot, [
            X("brute", "Pit Hauler", 10 + up, f: "gob", hp: 1.5, dmg: 1.3, color: 0x905030, size: 0.44),
            X("flame", "Pit Flamecaller", 10 + up, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "Pit-Boss Cinderjaw", 12 + up, f: "gob", hp: 3.4, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "brute", "flame"], ["boss", "brute", "flame"]],
          alts: [[], [], [.shaman]]),
        T(up == 0 ? "walk1" : "walk2", up == 0 ? "The Long Way Round" : "The Longer Way Round", "Ranger or Druid, Wizard, and Bard. Marsh oxen in threes: too strong to stand before and too slow to catch a marching song. One of you snares, one burns, one keeps everyone walking.",
          lv: 10 + up, at: endgame, [.druid, .wizard, .bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Marsh Ox", 10 + up, .animal, hp: 1.4, dmg: 1.7, flees: false, color: 0x6A6040, size: 0.46, speed: 3.3),
            X("boss", "The Bell-Ox", 12 + up, .animal, hp: 3.0, dmg: 1.8, flees: false, immune: [.root], named: true, color: 0x405030, size: 0.58, speed: 3.4),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]],
          alts: [[.ranger], [], []]),
    ] }

    /// The level 20 trios: the same seats as at 10, each with a problem the first one did not have.
    static let trioTwenty: [Scenario] = [
        T("hold2", "The Stamping Hall", "A tank, a healer, and an Enchanter or Bard. A giant in every room, and it will not sleep. When it stamps, everyone near it falls over, so only the tank stands near. Sleep the legionnaires, slow whichever giant is swinging, and root the second where it stands.",
          lv: 20, at: endgame, [.warrior, .cleric, .enchanter], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("legion", "Hall Legionnaire", 20, color: 0x5E8C4A),
            X("oshm", "Hall Chanter", 20, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
            X("giant", "Hall Giant", 20, .giant, hp: 1.5, dmg: 1.5, ab: ["stomp"], flees: false, immune: [.mez, .charm], color: 0xB05A3A, size: 0.6),
            X("boss", "Thrum's Giant", 22, .giant, hp: 3.0, dmg: 1.5, ab: ["stomp"], flees: false, immune: [.mez, .charm, .fear], named: true, color: 0x905040, size: 0.74),
          ], camps: [["giant", "legion", "legion"], ["giant", "legion", "legion", "oshm"], ["boss", "giant", "legion", "oshm"]],
          alts: [[.paladin, .shadowKnight], [.druid, .shaman], [.bard]]),
        T("pets2", "Three Leashes, No Fire", "Magician, Necromancer, and an Enchanter or Shaman. Slag-skins shrug off spells, so the pets do the killing and the three of you keep them at it: mend them, quicken them, burn them out. The flamecallers and the witch behind are flesh, and they aim at masters.",
          lv: 20, at: endgame, [.magician, .necromancer, .enchanter], open: false, floor: cave, wall: soot, [
            X("brute", "Slag-Skin Hauler", 20, f: "gob", hp: 1.4, dmg: 1.3, flees: false, color: 0x705040, size: 0.44, magic: 0.3),
            X("flame", "Pit Flamecaller", 20, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("witch", "Pit Witch", 20, f: "gob", hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "The Slag-Father", 22, f: "gob", hp: 3.0, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.56, magic: 0.3, mend: 0.25),
          ], camps: [["brute", "brute"], ["brute", "flame", "witch"], ["boss", "brute", "flame"]],
          alts: [[], [], [.shaman]]),
        T("walk2", "The Byre", "Ranger or Druid, Wizard, and Bard. The same oxen, indoors, with nowhere to walk them and no snare that takes. So nobody walks. One sleeps to the lullaby, one stands in roots, and the third is burned where it stands. The druid might ask an ox to stand in front. The Byre-Bull will not sleep, but roots hold him.",
          lv: 20, at: endgame, [.druid, .wizard, .bard], open: false, floor: 0x5A5040, wall: 0x2A2418, [
            X("crawler", "Stalled Ox", 20, .animal, hp: 1.3, dmg: 1.7, flees: false, immune: [.snare], color: 0x6A6040, size: 0.46, speed: 4.4),
            X("boss", "The Byre-Bull", 22, .animal, hp: 2.8, dmg: 1.8, flees: false, immune: [.mez, .snare, .charm], named: true, color: 0x405030, size: 0.58, speed: 4.4),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]],
          alts: [[.ranger], [], []]),
    ]

    // MARK: Trial rewards

    private static func G(_ id: String, _ name: String, _ slot: Slot, _ cls: ClassKind, ac: Double = 0, hp: Double = 0, mana: Double = 0, haste: Double = 0,
                          _ st: [Stat: Int], w: (WeaponKind, Double, Double)? = nil, caster: Bool = false, focus: Focus? = nil) -> LootItem {
        var it = LootItem(id: id, name: name, from: "trial", slot: slot)
        // The Third Proving's gear was written for 30 and is won at 48: everything grows to match.
        let k = id.hasSuffix("30") ? 1.3 : 1.0, f = id.hasSuffix("30") ? 1.2 : 1.0
        it.ac = (ac * k).rounded(); it.hp = (hp * k).rounded(); it.mana = (mana * k).rounded(); it.haste = haste * (id.hasSuffix("30") ? 1.2 : 1)
        it.classes = [cls]; it.caster = caster; it.rare = true
        switch focus {
        case .castHaste(let v): it.focus = .castHaste((v * f * 100).rounded() / 100)
        case .buffHaste(let v): it.focus = .buffHaste((v * f * 100).rounded() / 100)
        case .buffExtend(let v): it.focus = .buffExtend((v * f * 100).rounded() / 100)
        case nil: break
        }
        for (s, v) in st { it.stats[s] = Int((Double(v) * k).rounded()) }
        if let w = w { it.weapon = w.0; it.dmg = (w.1 * (id.hasSuffix("30") ? 1.15 : 1)).rounded(); it.delay = w.2 }
        return it
    }

    /// The class gear solo trials give, one piece each, keyed by the trial's id. Nothing drops these.
    static let trialRewards: [LootItem] = [
        G("war3", "Ring-Yard Bracer", .wrist, .warrior, ac: 3, hp: 10, [.sta: 2]),
        G("clr3", "Pilgrim's Token", .neck, .cleric, hp: 5, mana: 15, [.wis: 3]),
        G("pal3", "Vigil Band", .ring, .paladin, ac: 2, hp: 8, [.sta: 2, .wis: 2]),
        G("rng3", "Hedge-Cutter's Wristguard", .wrist, .ranger, ac: 2, hp: 5, [.dex: 3, .str: 2]),
        G("shd3", "Cruel Little Ring", .ring, .shadowKnight, ac: 2, hp: 8, [.str: 2, .int: 2]),
        G("dru3", "Briar Charm", .neck, .druid, hp: 5, mana: 15, [.wis: 3]),
        G("mnk3", "Wraps of the Still Breath", .hands, .monk, ac: 2, hp: 5, [.agi: 3, .str: 2]),
        G("brd3", "First-Verse Cord", .waist, .bard, ac: 2, hp: 6, [.cha: 3, .dex: 2]),
        G("rog3", "Porter's Needle", .weapon, .rogue, [.dex: 2], w: (.pierce, 3, 19)),
        G("shm3", "Bone-Rattle Charm", .neck, .shaman, hp: 5, mana: 15, [.wis: 3, .sta: 1]),
        G("nec3", "Thin-Blood Phial", .waist, .necromancer, hp: 6, mana: 15, [.int: 3]),
        G("wiz3", "Glass Shard Earring", .ear, .wizard, mana: 18, [.int: 3]),
        G("mag3", "Binder's Loop", .ring, .magician, hp: 5, mana: 15, [.int: 3]),
        G("enc3", "Sleeper's Thread", .wrist, .enchanter, mana: 15, [.int: 2, .cha: 3]),

        G("war10", "Drillmaster's Pauldrons", .shoulders, .warrior, ac: 8, hp: 30, [.sta: 5, .str: 3]),
        G("clr10", "Sexton's Lantern", .offhand, .cleric, hp: 15, mana: 40, [.wis: 6], caster: true, focus: .castHaste(0.10)),
        G("pal10", "Oathkeeper's Gauntlets", .hands, .paladin, ac: 7, hp: 25, [.sta: 4, .wis: 4]),
        G("rng10", "Meadow-Warden's Bracer", .wrist, .ranger, ac: 5, hp: 15, haste: 0.08, [.dex: 6, .str: 4]),
        G("shd10", "Deserter's Black Gorget", .neck, .shadowKnight, ac: 5, hp: 30, [.str: 5, .int: 3]),
        G("dru10", "Thornwalker's Circlet", .head, .druid, ac: 4, hp: 15, mana: 40, [.wis: 6]),
        G("mnk10", "Ember-Eye's Sash", .waist, .monk, ac: 5, hp: 20, haste: 0.10, [.agi: 5, .str: 5]),
        G("brd10", "Marcher's Boots", .feet, .bard, ac: 5, hp: 20, [.cha: 5, .dex: 4, .sta: 3]),
        G("rog10", "Paymaster's Letter-Opener", .weapon, .rogue, [.dex: 5, .agi: 3], w: (.pierce, 4, 22)),
        G("shm10", "Maul's Tooth", .neck, .shaman, hp: 20, mana: 35, [.wis: 6, .sta: 4]),
        G("nec10", "Robber Chief's Grave-Ring", .ring, .necromancer, hp: 25, mana: 35, [.int: 6]),
        G("wiz10", "Stonebreaker's Focus", .offhand, .wizard, mana: 50, [.int: 7], caster: true),
        G("mag10", "Foreman's Binding Chain", .waist, .magician, hp: 20, mana: 35, [.int: 5, .sta: 4]),
        G("enc10", "Ullo's Hypnotic Coin", .neck, .enchanter, hp: 15, mana: 35, [.int: 4, .cha: 6], focus: .buffExtend(0.15)),

        G("war20", "Stair-Captain's Breastplate", .chest, .warrior, ac: 16, hp: 55, [.sta: 8, .str: 5]),
        G("clr20", "Bone Abbot's Censer", .offhand, .cleric, hp: 30, mana: 75, [.wis: 10], caster: true, focus: .castHaste(0.15)),
        G("pal20", "Barrow King's Vambraces", .arms, .paladin, ac: 12, hp: 45, [.sta: 7, .wis: 6]),
        G("rng20", "Cragfoot's Sinew Bracer", .wrist, .ranger, ac: 8, hp: 30, haste: 0.14, [.dex: 9, .str: 7]),
        G("shd20", "Black Reeve's Helm", .head, .shadowKnight, ac: 11, hp: 50, [.str: 8, .int: 6]),
        G("dru20", "Bear-Friend's Mantle", .shoulders, .druid, ac: 7, hp: 30, mana: 70, [.wis: 10]),
        G("mnk20", "Hall-Singer's Silence", .hands, .monk, ac: 8, hp: 35, haste: 0.16, [.agi: 8, .str: 8]),
        G("brd20", "Chorus-Leader's Gorget", .neck, .bard, ac: 7, hp: 35, [.cha: 9, .dex: 7, .sta: 5]),
        G("rog20", "Steward's Tally-Knife", .weapon, .rogue, [.dex: 8, .agi: 6], w: (.pierce, 7, 22)),
        G("shm20", "Giant-Mother's Knucklebone", .waist, .shaman, hp: 40, mana: 65, [.wis: 10, .sta: 7]),
        G("nec20", "Abbess's Bone Rosary", .neck, .necromancer, hp: 45, mana: 65, [.int: 10]),
        G("wiz20", "Glass King's Prism", .offhand, .wizard, mana: 90, [.int: 12], caster: true),
        G("mag20", "Overseer's Brand", .ring, .magician, hp: 35, mana: 65, [.int: 9, .sta: 6]),
        G("enc20", "Ringmaster's Leash", .waist, .enchanter, hp: 30, mana: 65, [.int: 7, .cha: 10], focus: .buffExtend(0.20)),

        G("war30", "Standing Champion's Tower Shield", .offhand, .warrior, ac: 24, hp: 80, [.sta: 12, .str: 6]),
        G("clr30", "Vigil-Keeper's Reliquary", .neck, .cleric, hp: 45, mana: 110, [.wis: 14], focus: .castHaste(0.18)),
        G("pal30", "Well-Keeper's Greaves", .legs, .paladin, ac: 17, hp: 70, [.sta: 10, .wis: 9]),
        G("rng30", "Wind-Pasture Quiver Strap", .shoulders, .ranger, ac: 11, hp: 45, haste: 0.20, [.dex: 13, .str: 10]),
        G("shd30", "Gravecaller's Black Cuirass", .chest, .shadowKnight, ac: 20, hp: 75, [.str: 11, .int: 9]),
        G("dru30", "Regrowth-Bark Torc", .neck, .druid, hp: 45, mana: 105, [.wis: 14]),
        G("mnk30", "Slow Warden's Headband", .head, .monk, ac: 11, hp: 50, haste: 0.22, [.agi: 12, .str: 11]),
        G("brd30", "Drover's Bracers", .wrist, .bard, ac: 10, hp: 50, [.cha: 13, .dex: 10, .sta: 7]),
        G("rog30", "Bursar's Stiletto", .weapon, .rogue, [.dex: 12, .agi: 9], w: (.pierce, 10, 22)),
        G("shm30", "Grandmother Ash's Jawbone", .offhand, .shaman, hp: 60, mana: 95, [.wis: 14, .sta: 10], caster: true),
        G("nec30", "Inquisitor's Ring", .ring, .necromancer, hp: 65, mana: 95, [.int: 14]),
        G("wiz30", "Tide-Herald's Circlet", .head, .wizard, ac: 5, mana: 130, [.int: 17]),
        G("mag30", "Kiln-Heart Bracelet", .wrist, .magician, hp: 50, mana: 95, [.int: 13, .sta: 9]),
        G("enc30", "Dream-Warden's Collar", .neck, .enchanter, hp: 45, mana: 95, [.int: 10, .cha: 14], focus: .buffExtend(0.25)),
    ]
}

extension World {
    private static func D(_ id: String, _ name: String, _ slot: Slot, _ cls: String, ac: Double = 0, hp: Double = 0, mana: Double = 0, haste: Double = 0,
                          _ st: [Stat: Int], w: (WeaponKind, Double, Double)? = nil, caster: Bool = false, proc: String? = nil, click: String? = nil,
                          bow: (Double, Double)? = nil, focus: Focus? = nil) -> LootItem {
        Loot.I(id, name, "trial", slot, ac: ac, hp: hp, mana: mana, haste: haste, st, cls: cls, w: w, caster: caster, rare: true,
               proc: proc, click: click, bow: bow, focus: focus)
    }

    /// All the duos are won at the top now, so the first two of each pair, written for 25 and 35,
    /// grow toward the third: a little short of it, so the hardest still gives the best.
    private static func up(_ it: LootItem) -> LootItem {
        let tier = it.id.split(separator: ".")[0].last.flatMap { Int(String($0)) } ?? 3
        let k: Double = tier == 1 ? 1.4 : tier == 2 ? 1.15 : 1, f: Double = tier == 1 ? 1.2 : tier == 2 ? 1.1 : 1
        var it = it
        it.ac = (it.ac * k).rounded(); it.hp = (it.hp * k).rounded(); it.mana = (it.mana * k).rounded(); it.haste *= k
        for s in Stat.allCases where it.stats[s] > 0 { it.stats[s] = Int((Double(it.stats[s]) * k).rounded()) }
        if it.weapon != nil { it.dmg = (it.dmg * (1 + (k - 1) / 3)).rounded() }
        switch it.focus {
        case .castHaste(let v): it.focus = .castHaste((v * f * 100).rounded() / 100)
        case .buffHaste(let v): it.focus = .buffHaste((v * f * 100).rounded() / 100)
        case .buffExtend(let v): it.focus = .buffExtend((v * f * 100).rounded() / 100)
        case nil: break
        }
        return it
    }

    /// The duos' and trios' gear: one piece for each seat, for the classes that seat takes, keyed
    /// "<trial>.<seat>". Made for the endgame, near what the last raids drop, and each with something to
    /// cast, a spell on the blade, or a bonus to spellcasting, because these are what bring the knights,
    /// the ranger, the bard and the pet-casters out of the guild hall.
    static let seatRewards: [LootItem] = duoGear.map(up) + trioGear

    static let trioGear: [LootItem] = [
        D("hold1.1", "Standard-Bearer's Bracers", .wrist, "WAR PAL SHD", ac: 14, hp: 90, haste: 0.12, [.sta: 12, .str: 10]),
        D("hold1.2", "Chanter-Breaker's Beads", .neck, "CLR DRU SHM", hp: 90, mana: 150, [.wis: 17, .sta: 8], focus: .castHaste(0.25)),
        D("hold1.3", "Hush-Weaver's Gloves", .hands, "ENC BRD", ac: 8, hp: 80, mana: 120, [.cha: 16, .int: 10], focus: .buffHaste(0.30)),
        D("hold2.1", "Giant-Stopper's Greaves", .legs, "WAR PAL SHD", ac: 30, hp: 120, [.sta: 15, .str: 10]),
        D("hold2.2", "Stamping-Hall Censer", .offhand, "CLR DRU SHM", hp: 100, mana: 170, [.wis: 18, .sta: 10], caster: true, click: "lamplight"),
        D("hold2.3", "Giant's Lullaby Harp", .offhand, "ENC BRD", hp: 90, mana: 160, [.cha: 20, .int: 12], caster: true, focus: .buffExtend(0.35)),

        D("pets1.1", "Cinderjaw's Kiln Gloves", .hands, "MAG", ac: 8, hp: 90, mana: 140, [.int: 16, .sta: 10], focus: .buffExtend(0.30)),
        D("pets1.2", "Pit-Boss's Bone Collar", .neck, "NEC", hp: 95, mana: 150, [.int: 17, .sta: 8], focus: .castHaste(0.25)),
        D("pets1.3", "Flamecaller's Sash", .waist, "ENC SHM", hp: 85, mana: 140, [.cha: 10, .int: 10, .wis: 10], focus: .buffHaste(0.30)),
        D("pets2.1", "Slag-Father's Binding Rod", .weapon, "MAG", hp: 100, mana: 120, [.int: 18], w: (.staff, 24, 44), proc: "slagburn"),
        D("pets2.2", "Witch-Bone Bracelet", .wrist, "NEC", hp: 100, mana: 170, [.int: 19, .sta: 10], click: "thaneward"),
        D("pets2.3", "Pit-Witch's Charm", .ear, "ENC SHM", hp: 90, mana: 160, [.int: 12, .wis: 12, .cha: 10], focus: .castHaste(0.30)),

        D("walk1.1", "Bell-Ox Hide Boots", .feet, "DRU RNG", ac: 14, hp: 90, mana: 100, [.dex: 12, .wis: 12], focus: .buffExtend(0.30)),
        D("walk1.2", "Marsh-Burner's Ring", .ring, "WIZ", hp: 85, mana: 160, [.int: 18], focus: .castHaste(0.25)),
        D("walk1.3", "Bell-Ringer's Buckler", .offhand, "BRD", ac: 18, hp: 90, [.cha: 16, .dex: 10]),
        D("walk2.1", "Byre-Keeper's Mantle", .shoulders, "DRU RNG", ac: 16, hp: 110, mana: 120, [.wis: 15, .dex: 12], click: "briarguard"),
        D("walk2.2", "Byre-Fire Staff", .weapon, "WIZ", hp: 80, mana: 150, [.int: 20], w: (.staff, 24, 44), proc: "forgeheart"),
        D("walk2.3", "The Byre-Bull's Bell", .neck, "BRD", hp: 110, haste: 0.10, [.cha: 22, .dex: 12, .sta: 10]),
    ]

    static let duoGear: [LootItem] = [
        D("dread1.1", "Gorm's Butchering Blade", .weapon, "SHD", hp: 40, [.str: 8, .sta: 6], w: (.great, 24, 46), proc: "gormhunger"),
        D("dread1.2", "Twice-Fed Fetish", .offhand, "SHM", hp: 50, mana: 85, [.wis: 11, .sta: 6], caster: true, focus: .buffExtend(0.20)),
        D("dread2.1", "Thane Underhill's Mantle", .shoulders, "SHD", ac: 16, hp: 85, [.str: 10, .sta: 10, .int: 8], click: "thaneward"),
        D("dread2.2", "Stamp-Stopper Fetters", .wrist, "SHM", ac: 6, hp: 70, mana: 110, [.wis: 14, .sta: 9], focus: .buffHaste(0.30)),
        D("dread3.1", "Hoarfrost, the Jarl's Axe", .weapon, "SHD", hp: 90, [.str: 14, .sta: 12], w: (.great, 28, 44), proc: "jarlrime"),
        D("dread3.2", "Rime-Singer's Torc", .neck, "SHM", hp: 100, mana: 160, [.wis: 18, .sta: 12], focus: .castHaste(0.25)),

        D("leash1.1", "Verger's Lamp-Chain", .neck, "PAL CLR", ac: 6, hp: 55, mana: 65, [.wis: 10, .sta: 7], focus: .castHaste(0.15)),
        D("leash1.2", "Lullaby Ribbon", .waist, "ENC BRD", ac: 4, hp: 45, mana: 75, [.cha: 12, .int: 8], focus: .buffExtend(0.20)),
        D("leash2.1", "Leash-Holder's Gauntlets", .hands, "PAL CLR", ac: 14, hp: 80, mana: 60, [.wis: 13, .sta: 10], click: "lamplight"),
        D("leash2.2", "Giant-King's Chain", .wrist, "ENC BRD", ac: 6, hp: 65, mana: 110, [.cha: 16, .int: 10], focus: .buffExtend(0.30)),
        D("leash3.1", "Oath-Keeper's Mace", .weapon, "PAL CLR", hp: 90, mana: 70, [.wis: 14, .sta: 12], w: (.blunt, 12, 28), proc: "oathfire"),
        D("leash3.2", "Oath-Bound Circlet", .head, "ENC BRD", ac: 9, hp: 95, mana: 160, [.cha: 20, .int: 14], focus: .castHaste(0.25)),

        D("fire1.1", "Clinker's Gutting Knife", .weapon, "ROG", hp: 35, [.dex: 8, .agi: 6], w: (.pierce, 9, 22), proc: "slagburn"),
        D("fire1.2", "Slag-Hauler's Binding", .wrist, "MAG NEC", ac: 4, hp: 55, mana: 85, [.int: 11, .sta: 7], focus: .castHaste(0.15)),
        D("fire2.1", "Widow's Soot-Black Cloak", .back, "ROG", ac: 12, hp: 75, haste: 0.12, [.dex: 12, .agi: 10]),
        D("fire2.2", "Widow's Ember Earring", .ear, "MAG NEC", hp: 65, mana: 120, [.int: 15, .sta: 8], focus: .buffExtend(0.30)),
        D("fire3.1", "Forgemaster's Last Word", .weapon, "ROG", hp: 80, [.dex: 16, .agi: 12], w: (.pierce, 11, 21), proc: "forgeheart"),
        D("fire3.2", "Kiln-Master's Robe", .chest, "MAG NEC", ac: 12, hp: 115, mana: 185, [.int: 20, .sta: 12], focus: .castHaste(0.25)),

        D("thorn1.1", "Rat-Catcher's Spiked Shield", .offhand, "WAR PAL SHD", ac: 20, hp: 70, [.sta: 10, .str: 6]),
        D("thorn1.2", "Thornweave Leggings", .legs, "DRU RNG", ac: 10, hp: 60, mana: 70, [.wis: 10, .dex: 8], focus: .buffExtend(0.20)),
        D("thorn2.1", "Rat-King's Crown", .head, "WAR PAL SHD", ac: 18, hp: 95, [.sta: 12, .str: 10, .agi: 8]),
        D("thorn2.2", "Piper's Briar Cloak", .back, "DRU RNG", ac: 10, hp: 75, mana: 95, [.wis: 13, .dex: 10], click: "briarguard"),
        D("thorn3.1", "Rat-Emperor's Warplate", .chest, "WAR PAL SHD", ac: 32, hp: 135, [.sta: 16, .str: 12]),
        D("thorn3.2", "Wall-Warden's Maul", .weapon, "DRU RNG", hp: 90, mana: 120, [.wis: 14, .dex: 12], w: (.blunt, 12, 30), proc: "thornlash"),
    ]

    /// One plain monster in an open field. For the harness: how strong a thing can this class kill alone?
    public static func duel(level: Int, hp: Double = 1, dmg: Double = 1, count: Int = 1) -> Scenario {
        T("duel", "Duel", "", lv: level, [.warrior], open: true, floor: grass, wall: wood,
          [X("boss", "Sparring Partner", level, hp: hp, dmg: dmg, flees: false, color: 0x808080)], camps: [Array(repeating: "boss", count: count)])
    }
}

// MARK: Commissions

// Top-end gear for one class, won by others. Each class's chain is three: a solo by one class that
// can do the job, an oddball duo of two more, and the claim, where the class itself comes along with
// one of them. Every piece is locked to the class it is for, not to who won it. The Long Watch comes
// first and opens the rest: a druid keeping a crowd of recruits alive, which is also how a guild
// power-levels. The Sleepless King is the reason for the gear: a fight at the top that ordinary gear
// does not survive.

extension World {
    public static let commissions = Zone(id: "commissions", name: "Commissions", blurb: "Gear for one class, won by others, at the top. Each class's chain is three: a solo, an oddball duo, and the claim, where the class itself comes along. The Long Watch opens them; the Sleepless King and four fights like him are what the gear is for.", scenarios: [
        T("watch", "The Long Watch", "A Druid, and six recruits who are nowhere near ready. A burrow-swarm comes up out of the field, far too many to kill. So do not: thorns and skin on every recruit, Regrowth on whoever is bitten, and let the swarm die on them. If one recruit falls, the watch is lost.",
          lv: 48, [.druid], open: true, floor: grass, wall: wood, [
            X("snake", "Burrow-Gnawer", 24, .animal, hp: 0.4, dmg: 0.8, flees: false, color: 0x806040, size: 0.26, speed: 4.8),
            X("crawler", "Burrow-Brute", 26, .animal, hp: 0.9, dmg: 1.0, flees: false, color: 0x604030, size: 0.4),
            X("boss", "The Burrow-Mother", 28, .animal, hp: 3.0, dmg: 1.1, flees: false, immune: [.root, .snare, .charm], named: true, color: 0x503020, size: 0.6),
          ], camps: [["snake", "snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "snake", "crawler"],
                     ["snake", "snake", "snake", "snake", "snake", "snake", "crawler"], ["boss", "snake", "snake", "snake", "crawler"]],
          wards: [Ward("Recruit Tam", .warrior, 14), Ward("Recruit Bel", .rogue, 14), Ward("Recruit Oss", .monk, 14),
                  Ward("Recruit Wenna", .paladin, 14), Ward("Recruit Pip", .ranger, 14), Ward("Recruit Corra", .shadowKnight, 14)]),

        // The warrior's chain: a shadow knight, a ranger and a paladin win it; the warrior claims the last.
        T("cwar1", "The Hollow Legion", "A Shadow Knight alone, for a warrior's sake. The dead here will not frighten and do not tire, and from the third room on they come in pairs. Drink from them to stay standing, and when two are too many, lie down and let one wander home. The Legate's vambraces are a warrior's.",
          lv: 48, [.shadowKnight], open: false, floor: crypt, wall: night, [
            X("legion", "Hollow Legionary", 44, .undead, hp: 1.1, color: 0x7A7A6A),
            X("shade", "Hollow Signifer", 44, .undead, hp: 0.7, ab: ["mobtap"], color: 0x9090C0),
            X("boss", "The Legate Who Stayed", 48, .undead, hp: 3.2, dmg: 1.4, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0xA0A090, size: 0.56),
          ], camps: [["legion"], ["legion", "shade"], ["legion", "legion"], ["boss", "shade"]], requires: "watch"),
        T("cwar2", "Thornmoor", "Ranger and Paladin, for a warrior's sake. Moor trolls close their wounds as fast as most things bleed, so they must be held and hurt without a pause: the paladin holds, the ranger roots the second troll and shoots the first. Old Thornhide's girdle is a warrior's.",
          lv: 48, [.ranger, .paladin], open: true, floor: 0x4E6040, wall: wood, [
            X("brute", "Moor Troll", 44, hp: 1.4, dmg: 1.2, flees: false, color: 0x507040, size: 0.48, mend: 0.3),
            X("wolf", "Moor Wolf", 43, .animal, hp: 0.8, dmg: 0.9, color: 0x606068, speed: 4.6),
            X("boss", "Old Thornhide", 48, hp: 3.4, dmg: 1.4, flees: false, immune: [.charm, .fear], named: true, color: 0x405030, size: 0.6, mend: 0.4),
          ], camps: [["brute", "wolf"], ["brute", "wolf", "wolf"], ["boss", "brute", "wolf"]], requires: "watch"),
        T("cwar3", "The Unbroken Line", "A Warrior and a Shadow Knight: the warrior's own claim. Giants hit harder than anything you have stood before, and the line must not move. The warrior holds the giant; the knight takes the thralls, drinks from them, and frightens off whatever the warrior cannot hold. Kollr's shield is the prize.",
          lv: 48, [.warrior, .shadowKnight], open: false, floor: stone, wall: dark, [
            X("giant", "Line-Breaker Giant", 45, .giant, hp: 1.6, dmg: 1.5, ab: ["stomp"], flees: false, immune: [.charm], color: 0x8A8070, size: 0.6),
            X("legion", "Giant's Thrall", 44, hp: 0.9, color: 0x5E8C4A),
            X("boss", "Kollr the Unbroken", 49, .giant, hp: 4.0, dmg: 1.8, ab: ["stomp"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x6A6050, size: 0.78),
          ], camps: [["giant"], ["giant", "legion"], ["boss", "legion", "legion"]], requires: "watch"),

        // The enchanter's chain: a magician, a necromancer and a wizard win it; the enchanter claims the last.
        T("cenc1", "The Mirror Court", "A Magician alone, for an enchanter's sake. Bolts glance off the courtiers, so the elemental does the killing and you keep it whole: burnout, mend it, and call another the moment it falls. The Regent's earring is an enchanter's.",
          lv: 48, [.magician], open: false, floor: 0x5A6070, wall: 0x202838, [
            X("legion", "Mirror Courtier", 44, hp: 0.85, color: 0xB0C0D0, magic: 0.5),
            X("witch", "Mirror Lady", 44, hp: 0.7, ab: ["mobheal"], color: 0xC0D0E0, magic: 0.5),
            X("boss", "The Glass Regent", 48, hp: 3.0, dmg: 1.3, flees: false, immune: [.charm, .fear], named: true, color: 0xE0F0FF, size: 0.54, magic: 0.3),
          ], camps: [["legion"], ["legion", "witch"], ["legion"], ["boss", "witch"]], requires: "watch"),
        T("cenc2", "Sleep and Fire", "Necromancer and Wizard, for an enchanter's sake. Three to a room and nobody to stand in front. The necromancer puts one to sleep, sends another running, and lets the skeleton hold the last while the wizard burns them down one at a time. The Prophet's shroud is an enchanter's.",
          lv: 48, [.necromancer, .wizard], open: false, floor: cave, wall: soot, [
            X("fwar", "Ember Cultist", 44, hp: 0.9, dmg: 1.1, color: 0xA04030),
            X("flame", "Ember Caller", 44, hp: 0.7, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "The Ash Prophet", 48, hp: 3.0, dmg: 1.3, ab: ["mobnuke"], flees: false, immune: [.mez, .charm], named: true, color: 0xD06020, size: 0.54),
          ], camps: [["fwar", "flame"], ["fwar", "fwar", "flame"], ["boss", "fwar", "flame"]], requires: "watch"),
        T("cenc3", "The Waking Hall", "An Enchanter and a Magician: the enchanter's own claim. Four to a room. The enchanter keeps three asleep and the elemental kills the fourth; the magician keeps the elemental fed and whole. The Lady's crown is the prize.",
          lv: 48, [.enchanter, .magician], open: false, floor: 0x4A4060, wall: 0x1E1830, [
            X("legion", "Hall Sleeper", 45, color: 0x8070A0),
            X("oshm", "Hall Dreamer", 45, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0xA090C0),
            X("boss", "The Lady of the Waking Hall", 49, hp: 3.4, dmg: 1.4, ab: ["mobnuke"], flees: false, immune: [.charm, .mez, .fear], named: true, color: 0xC0A0E0, size: 0.56),
          ], camps: [["legion", "legion", "oshm"], ["legion", "legion", "legion", "oshm"], ["boss", "legion", "oshm"]], requires: "watch"),

        // The cleric's chain: a paladin, a druid and a necromancer win it; the cleric claims the last.
        T("cclr1", "The Thirsting Crypt", "A Paladin alone, for a cleric's sake. Everything in this crypt drinks what it takes from you, so a slow fight is a lost one. Ward them, stun the drinking, and keep Lay on Hands for the Prior. His censer is a cleric's.",
          lv: 48, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Thirsting Bones", 43, .undead, hp: 0.9, color: 0xD8D8C8),
            X("ghoul", "Crypt Drinker", 44, .undead, hp: 0.9, ab: ["mobtap"], color: 0x7A9A7A),
            X("boss", "The Parched Prior", 47, .undead, hp: 2.8, dmg: 1.2, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x50C050, size: 0.54),
          ], camps: [["skel"], ["ghoul"], ["skel", "ghoul"], ["boss"]], requires: "watch"),
        T("cclr2", "The Unlit Road", "Druid and Necromancer, for a cleric's sake. Zealots on an open road, and neither of you can stand in front of one. The skeleton holds the first, roots hold the second, and nothing here will be led or frightened. The Road-Warden's mantle is a cleric's.",
          lv: 48, [.druid, .necromancer], open: true, floor: 0x5A5A48, wall: wood, [
            X("legion", "Road Zealot", 44, hp: 1.0, flees: false, immune: [.fear, .charm], color: 0xC0C0D0),
            X("witch", "Road Chaplain", 44, hp: 0.7, ab: ["mobheal"], flees: false, immune: [.fear, .charm], color: 0xE0E0A0),
            X("boss", "The Road-Warden", 48, hp: 3.0, dmg: 1.3, flees: false, immune: [.fear, .charm, .mez], named: true, color: 0xD0D0E0, size: 0.54),
          ], camps: [["legion"], ["legion", "legion"], ["legion", "witch"], ["boss", "witch"]], requires: "watch"),
        T("cclr3", "The Heavy Bell", "A Cleric and a Paladin: the cleric's own claim. One ringer to a room, and each blow is a fifth of the paladin. The paladin holds and never lets go; the cleric starts the great heal before it is needed, and banishes the shades that throw fire from the back. The Bell-Warden's mace is the prize.",
          lv: 48, [.cleric, .paladin], open: false, floor: crypt, wall: night, [
            X("bknight", "Bell-Ringer", 45, .undead, hp: 1.4, dmg: 1.6, color: 0xB0B0A0, size: 0.46),
            X("shade", "Belfry Shade", 44, .undead, hp: 0.7, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Bell-Warden", 49, .undead, hp: 3.6, dmg: 1.7, immune: [.mez, .charm, .fear], named: true, color: 0xC0A020, size: 0.6),
          ], camps: [["bknight"], ["bknight", "shade"], ["boss", "shade"]], requires: "watch"),

        // The shaman's chain: a necromancer, a ranger and a rogue win it; the shaman claims the last.
        T("cshm1", "The Patient Fen", "A Necromancer alone, for a shaman's sake. Fen-lurkers are slow, enormous, and a blade barely marks them, so the skeleton is only a wall. Rot is what kills them: lay every sickness you know, keep out of reach, and wait. The Old Lurker's fetish is a shaman's.",
          lv: 48, [.necromancer], open: true, floor: 0x505848, wall: wood, [
            X("crawler", "Fen-Lurker", 44, .animal, hp: 1.5, dmg: 1.3, flees: false, color: 0x506048, size: 0.46, speed: 3.1, weapon: 0.35),
            X("boss", "The Old Lurker", 48, .animal, hp: 3.0, dmg: 1.4, flees: false, immune: [.charm, .fear], named: true, color: 0x304030, size: 0.6, speed: 3.2, weapon: 0.35),
          ], camps: [["crawler"], ["crawler"], ["crawler", "crawler"], ["boss"]], requires: "watch"),
        T("cshm2", "The Herb-Garden", "Ranger and Rogue, for a shaman's sake. A brute at the gate of every bed and herbwives mending behind him. The ranger roots the brute where he stands; the rogue goes round to the herbwives first. The Gardener's kilt is a shaman's.",
          lv: 48, [.ranger, .rogue], open: true, floor: 0x4E7040, wall: wood, [
            X("brute", "Garden Brute", 44, hp: 1.3, dmg: 1.2, flees: false, color: 0x905030, size: 0.46, speed: 3.6),
            X("witch", "Herbwife", 43, hp: 0.7, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "The Gardener", 48, hp: 3.0, dmg: 1.3, flees: false, immune: [.charm, .fear], named: true, color: 0x507030, size: 0.56),
          ], camps: [["brute", "witch"], ["brute", "witch", "witch"], ["boss", "witch"]], requires: "watch"),
        T("cshm3", "The Long Winter", "A Shaman and a Necromancer: the shaman's own claim. Winter giants, one to a room, and unslowed each would finish either of you in a breath. Slow first, always. The skeleton and the spirit stand in front; rot and poison do the killing. The Winter-Mother's mask is the prize.",
          lv: 48, [.shaman, .necromancer], open: false, floor: 0x4A5560, wall: 0x1A2028, [
            X("giant", "Winter Giant", 45, .giant, hp: 1.5, dmg: 1.7, flees: false, immune: [.charm], color: 0x8AA8C0, size: 0.6, speed: 3.8),
            X("boss", "The Winter-Mother", 49, .giant, hp: 3.4, dmg: 1.8, ab: ["stomp"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x6080A0, size: 0.76, speed: 3.8),
          ], camps: [["giant"], ["giant"], ["boss"]], requires: "watch"),

        // The bard's chain: a ranger, a rogue and a wizard win it; the bard claims the last.
        T("cbrd1", "Hare-Country", "A Ranger alone, for a bard's sake. Nothing on this plain can be snared and all of it outruns you, but it can be rooted. Root, walk off, shoot until the roots give, and root again. Fleet Annic's bracers are a bard's.",
          lv: 48, [.ranger], open: true, floor: 0x6A7A4A, wall: 0x3A3A2A, [
            X("legion", "Plain-Courser", 44, hp: 1.1, dmg: 1.5, flees: false, immune: [.snare], color: 0xC0A060, speed: 5.6),
            X("boss", "Fleet Annic", 47, hp: 2.6, dmg: 1.5, flees: false, immune: [.snare, .charm, .fear], named: true, color: 0x807050, size: 0.5, speed: 5.4),
          ], camps: [["legion"], ["legion"], ["legion"], ["boss"]], requires: "watch"),
        T("cbrd2", "The Silent Gallery", "Rogue and Wizard, for a bard's sake. Each room has one doorman and a row of casters behind him. The wizard roots the doorman and burns him where he stands; the rogue is already among the casters. The Curator's cloak is a bard's.",
          lv: 48, [.rogue, .wizard], open: false, floor: 0x5A6070, wall: 0x202838, [
            X("oguard", "Gallery Doorman", 44, hp: 1.3, dmg: 1.2, flees: false, color: 0x2F5F7F, size: 0.44, speed: 3.6),
            X("flame", "Gallery Reciter", 43, hp: 0.65, ab: ["mobnuke"], color: 0xF09030),
            X("witch", "Gallery Restorer", 43, hp: 0.65, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "The Curator", 48, hp: 2.8, dmg: 1.2, ab: ["mobnuke"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xE0C080, size: 0.54),
          ], camps: [["oguard", "flame"], ["oguard", "flame", "witch"], ["boss", "witch"]], requires: "watch"),
        T("cbrd3", "The Long March", "A Bard and a Ranger: the bard's own claim. Drove-oxen, far too strong to stand before and too slow to catch a marching song. The bard keeps both of you walking and slows their hooves with the dirge; the ranger snares and shoots. The Drove-Mother's horn is the prize.",
          lv: 48, [.bard, .ranger], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Drove-Ox", 44, .animal, hp: 1.3, dmg: 1.6, flees: false, color: 0x6A6040, size: 0.46, speed: 3.2),
            X("boss", "The Drove-Mother", 48, .animal, hp: 3.0, dmg: 1.7, flees: false, immune: [.root, .charm, .fear], named: true, color: 0x405030, size: 0.6, speed: 3.3),
          ], camps: [["crawler"], ["crawler", "crawler"], ["boss", "crawler"]], requires: "watch"),

        // The monk's chain: a rogue, a shadow knight and a paladin win it; the monk claims the last.
        T("cmnk1", "The Night Bursary", "A Rogue alone, for a monk's sake. Wardens who would end you in a breath, and you are not asked to fight one. The Under-Bursar closes his own cuts: open on him from behind, poison the blade, and evade to get behind him again. His wraps are a monk's.",
          lv: 48, [.rogue], open: false, floor: stone, wall: dark, [
            X("oguard", "Night Warden", 56, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("witch", "Bursary Clerk", 43, hp: 0.65, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Under-Bursar Tally", 46, hp: 1.9, dmg: 0.95, named: true, color: 0xC0A020, mend: 0.2),
          ], camps: [["oguard", "oguard"], ["oguard", "witch"], ["oguard", "oguard"], ["boss", "witch"]], requires: "watch"),
        T("cmnk2", "Two Oaths", "Shadow Knight and Paladin, for a monk's sake. The dead in this chapel have living keepers who put them back on their feet. The paladin's ward burns the dead; the knight frightens and drinks the living. Between you, a stun for every chant. The Abbot's sash is a monk's.",
          lv: 48, [.shadowKnight, .paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Oath-Dead", 44, .undead, color: 0xD8D8C8),
            X("witch", "Oath-Keeper", 44, hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("bknight", "Sworn Knight", 45, .undead, hp: 1.2, dmg: 1.2, color: 0xB0B0A0, size: 0.44),
            X("boss", "The Twice-Sworn Abbot", 48, hp: 3.4, dmg: 1.3, ab: ["mobheal", "mobtap"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xC0A020, size: 0.56),
          ], camps: [["skel", "witch"], ["bknight", "skel", "witch"], ["boss", "bknight"]], requires: "watch"),
        T("cmnk3", "The Crowded Fire", "A Monk and a Rogue: the monk's own claim. Four at every fire, and the two of you can manage two. The monk walks in, falls down, and gets up when half of them have gone home; the rogue is behind whatever is left. Master Coal's headband is the prize.",
          lv: 48, [.monk, .rogue], open: true, floor: 0x6A5A4A, wall: soot, [
            X("pawn", "Fire-Brother", 43, hp: 0.9, color: 0x5E8C4A),
            X("legion", "Fire-Elder", 44, hp: 1.1, dmg: 1.1, color: 0x4F7D3C),
            X("boss", "Master Coal", 48, hp: 3.0, dmg: 1.3, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xB03030, size: 0.52),
          ], camps: [["pawn", "pawn", "pawn"], ["pawn", "pawn", "legion", "legion"], ["boss", "legion", "pawn"]], requires: "watch"),

        // The paladin's chain: a cleric, a warrior and a bard win it; the paladin claims the last.
        T("cpal1", "The Knight's Wake", "A Cleric alone, for a paladin's sake. Ser Dunmar keeps the wake and you keep Ser Dunmar. The mourners hit hard and the shades burn him from the back: banish the shades, root what he is not fighting, and start the great heal early. If Dunmar falls, the trial is lost. The Chief Mourner's helm is a paladin's.",
          lv: 48, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Wake-Bones", 43, .undead, hp: 0.85, color: 0xD8D8C8),
            X("bknight", "Grim Mourner", 44, .undead, hp: 1.1, dmg: 1.5, color: 0xB0B0A0, size: 0.44),
            X("shade", "Wake Shade", 44, .undead, hp: 0.7, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Chief Mourner", 47, .undead, hp: 2.6, dmg: 1.4, ab: ["mobtap"], named: true, color: 0x50C050, size: 0.52),
          ], camps: [["skel", "skel"], ["bknight", "shade"], ["bknight", "skel"], ["boss", "shade"]], wards: [Ward("Ser Dunmar", .paladin, 48)], requires: "watch"),
        T("cpal2", "No Chaplain", "Warrior and Bard, for a paladin's sake. A long barracks and nobody to heal you. The bard's hymn is all the mending there is, so every fight must be short and every rest taken. The warrior holds; the bard slows their hands, and lulls the one that would make it three. The Provost's breastplate is a paladin's.",
          lv: 48, [.warrior, .bard], open: false, floor: stone, wall: dark, [
            X("legion", "Barracks Regular", 44, hp: 0.95, color: 0x5E8C4A),
            X("oleg", "Barracks Veteran", 45, hp: 1.1, dmg: 1.15, color: 0x4F7D3C),
            X("boss", "Provost Harl", 48, hp: 3.0, dmg: 1.4, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xB03030, size: 0.54),
          ], camps: [["legion"], ["legion", "legion"], ["oleg", "legion"], ["boss", "legion"]], requires: "watch"),
        T("cpal3", "The Twice-Raised", "A Paladin and a Cleric: the paladin's own claim. A thrall cut down here gets up again while a raiser still chants. The paladin stuns the chant and holds the thralls; the cleric banishes what stays down and keeps the paladin standing. The Raiser-King's blade is the prize.",
          lv: 48, [.paladin, .cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Raised Thrall", 44, .undead, color: 0xD8D8C8),
            X("witch", "Raiser", 44, hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("boss", "The Raiser-King", 49, hp: 3.4, dmg: 1.4, ab: ["mobheal", "mobtap"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x80C060, size: 0.56, calls: ("skel", 1)),
          ], camps: [["skel", "witch"], ["skel", "skel", "witch"], ["boss", "skel"]], requires: "watch"),

        // The shadow knight's chain: a warrior, a shaman and an enchanter win it; the knight claims the last.
        T("cshd1", "The Duelling Ground", "A Warrior alone, for a shadow knight's sake. One duellist at a time, and each closes his own wounds whenever your arm rests. So it may not rest: every kick, every bash, no pause. Sit between bouts; nobody will heal you. The Master of Arms' greaves are a knight's.",
          lv: 48, [.warrior], open: false, floor: stone, wall: dark, [
            X("oleg", "Ground Duellist", 43, hp: 1.0, flees: false, color: 0x4F9D6C, mend: 0.25),
            X("legion", "Duellist's Second", 43, hp: 0.8, dmg: 1.3, flees: false, color: 0xB05030),
            X("boss", "The Master of Arms", 46, hp: 2.4, dmg: 1.3, flees: false, named: true, summons: true, color: 0xB03030, size: 0.52, mend: 0.25),
          ], camps: [["oleg"], ["legion"], ["oleg"], ["boss"]], requires: "watch"),
        T("cshd2", "The Borrowed Champion", "Shaman and Enchanter, for a shadow knight's sake. A champion stands alone before each room, worth three of what is inside. The enchanter makes him hers; the shaman slows whatever he fights, mends him, and watches the leash. The Pit-Lord will not be led. The Pit-Lord's gorget is a knight's.",
          lv: 48, [.shaman, .enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("cguard", "Lone Champion", 46, f: "", hp: 1.6, dmg: 1.4, flees: false, color: 0x2F5F7F, size: 0.46),
            X("fwar", "Pit Hand", 44, f: "frog", color: 0x3F8F6A),
            X("mystic", "Pit Mender", 44, f: "frog", hp: 0.75, ab: ["mobheal"], color: 0x8FD0C0),
            X("boss", "The Pit-Lord", 48, f: "frog", hp: 3.2, dmg: 1.4, flees: false, immune: [.charm, .mez, .fear], named: true, color: 0xC0A020, size: 0.56),
          ], camps: [["fwar", "fwar"], ["fwar", "fwar", "mystic"], ["boss", "fwar", "mystic"]], loners: ["cguard", "cguard", "cguard"], requires: "watch"),
        T("cshd3", "Two Shields", "A Shadow Knight and a Warrior: the knight's own claim. Two giants to a room and a tank for each. The warrior holds his and does not look round; the knight holds the other by drinking from it. Kill the warrior's first. Hrodd's blade is the prize.",
          lv: 48, [.shadowKnight, .warrior], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("giant", "Gate-Twin", 45, .giant, hp: 1.3, dmg: 1.4, flees: false, immune: [.charm, .fear], color: 0xB05A3A, size: 0.6),
            X("boss", "Hrodd Two-Shields", 49, .giant, hp: 3.6, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x905040, size: 0.76),
          ], camps: [["giant"], ["giant", "giant"], ["boss", "giant"]], requires: "watch"),

        // The ranger's chain: a druid, a bard and a monk win it; the ranger claims the last.
        T("crng1", "The Lent Stag", "A Druid alone, for a ranger's sake. The trappers are too many for you and the great stags are too much for the trappers. Borrow a stag, burn whatever it holds, and be somewhere else when it remembers itself. The Trapper-Queen's quiver-strap is a ranger's.",
          lv: 48, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("bear", "Great Stag", 46, .animal, f: "", hp: 1.5, dmg: 1.3, color: 0x8B6A3B, size: 0.48),
            X("brute", "Trapper", 44, hp: 1.0, color: 0x905030),
            X("witch", "Trappers' Herbwife", 43, hp: 0.7, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "The Trapper-Queen", 48, hp: 2.8, dmg: 1.3, flees: false, immune: [.charm, .fear], named: true, color: 0x704020, size: 0.52),
          ], camps: [["brute"], ["brute", "brute"], ["brute", "witch"], ["boss", "brute"]], loners: ["bear", "bear", "bear", "bear"], requires: "watch"),
        T("crng2", "One at a Time", "Bard and Monk, for a ranger's sake. Five to a camp and the pair of you are good for two. The monk brings them and lies down until most have gone home; the bard sings whatever came anyway to sleep. The Camp-Master's cloak is a ranger's.",
          lv: 48, [.bard, .monk], open: true, floor: grass, wall: wood, [
            X("pawn", "Camp Follower", 43, hp: 0.9, color: 0x5E8C4A),
            X("legion", "Camp Sergeant", 44, hp: 1.1, dmg: 1.1, color: 0x4F7D3C),
            X("boss", "The Camp-Master", 48, hp: 3.0, dmg: 1.3, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x2E6B2E, size: 0.52),
          ], camps: [["pawn", "pawn", "pawn", "pawn"], ["pawn", "pawn", "pawn", "legion", "legion"], ["boss", "legion", "pawn", "pawn"]], requires: "watch"),
        T("crng3", "The Far Hedge", "A Ranger and a Druid: the ranger's own claim. Hedge-giants cross an open field toward you, and one blow from any of them is most of either of you. They must never arrive. Snare, root, burn, shoot, and give ground; between you there is always one more root. Old Bramble-Crown's bow is the prize.",
          lv: 48, [.ranger, .druid], open: true, floor: grass, wall: wood, [
            X("giant", "Hedge-Giant", 45, .giant, hp: 1.3, dmg: 2.0, flees: false, immune: [.charm], color: 0x708050, size: 0.6, speed: 3.3),
            X("boss", "Old Bramble-Crown", 49, .giant, hp: 3.0, dmg: 2.2, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x506030, size: 0.76, speed: 3.4),
          ], camps: [["giant"], ["giant", "giant"], ["boss", "giant"]], requires: "watch"),

        // The druid's chain: a shaman, a cleric and a magician win it; the druid claims the last.
        T("cdru1", "The Other Circle", "A Shaman alone, for a druid's sake. Their hedge-witches do what you do: mend the thrall and rot you. Slow the thrall and give it to your spirit, root one witch, poison the other past what she can mend, and feed on yourself for the mana. Grandmother Rue's sickle is a druid's.",
          lv: 48, [.shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("brute", "Circle Thrall", 44, hp: 1.3, dmg: 1.4, flees: false, color: 0x907050, size: 0.46, speed: 3.8),
            X("oshm", "Hedge-Witch", 43, hp: 0.8, ab: ["mobheal", "mobdot"], color: 0x7FB0A0),
            X("boss", "Grandmother Rue", 47, hp: 2.4, dmg: 1.0, ab: ["mobheal", "mobnuke", "mobdot"], flees: false, named: true, color: 0x905040, size: 0.5),
          ], camps: [["brute"], ["brute", "oshm"], ["brute", "oshm"], ["boss", "brute"]], requires: "watch"),
        T("cdru2", "The Tended Flame", "Cleric and Magician, for a druid's sake. Nobody here wears armour but the elemental. It stands in front, the cleric keeps it standing as if it were a knight, and the magician burns what it holds. If it falls, root everything and call another. The Kiln-Abbot's sandals are a druid's.",
          lv: 48, [.cleric, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Kiln-Brother", 44, f: "gob", hp: 1.1, dmg: 1.2, color: 0x905030, size: 0.44),
            X("flame", "Kiln-Cantor", 44, f: "gob", hp: 0.7, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "The Kiln-Abbot", 48, f: "gob", hp: 3.0, dmg: 1.4, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute"], ["brute", "flame"], ["brute", "brute"], ["boss", "flame"]], requires: "watch"),
        T("cdru3", "The Second Watch", "A Druid and a Shaman: the druid's own claim. The swarm again, and no recruits: the two of you stand in it yourselves. Thorns and skin on both, and the spirit in thorns too. The burrow-bulls are the danger: slow them, and let the gnawers die on you. The Burrow-Queen's crown is the prize.",
          lv: 48, [.druid, .shaman], open: true, floor: grass, wall: wood, [
            X("snake", "Deep Gnawer", 42, .animal, hp: 0.4, dmg: 0.55, flees: false, color: 0x806040, size: 0.26, speed: 4.8),
            X("crawler", "Burrow-Bull", 44, .animal, hp: 1.1, dmg: 1.3, flees: false, color: 0x604030, size: 0.44),
            X("boss", "The Burrow-Queen", 48, .animal, hp: 3.0, dmg: 1.3, flees: false, immune: [.root, .snare, .charm, .fear], named: true, color: 0x503020, size: 0.62),
          ], camps: [["snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "crawler"], ["boss", "snake", "snake", "snake", "crawler"]], requires: "watch"),

        // The necromancer's chain: an enchanter, a shadow knight and a cleric win it; the necromancer claims the last.
        T("cnec1", "The Dormitory", "An Enchanter alone, for a necromancer's sake. Five novices to a room and none will be led. Put the whole room to sleep in one breath, wake one, and let your animation and the choke have it. The Dormitory-Mother does not sleep; her novices do, for as long as you keep count. Her ring is a necromancer's.",
          lv: 48, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("fwar", "Novice", 42, f: "frog", hp: 0.75, immune: [.charm], color: 0x3F8F6A),
            X("mystic", "Novice-Mender", 43, f: "frog", hp: 0.65, ab: ["mobheal"], immune: [.charm], color: 0x8FD0C0),
            X("boss", "The Dormitory-Mother", 46, f: "frog", hp: 2.0, dmg: 1.1, ab: ["mobnuke"], flees: false, immune: [.charm, .mez], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["fwar", "fwar", "fwar"], ["fwar", "fwar", "fwar", "mystic"], ["boss", "fwar", "fwar", "fwar"]], requires: "watch"),
        T("cnec2", "The Hard Dead", "Shadow Knight and Cleric, for a necromancer's sake. The wardens of this vault hit harder dead than they did alive. The knight holds, wards them and drinks; the cleric keeps him standing and banishes the shades, whose fear would send him running into the next room. The Vault-Warden's robe is a necromancer's.",
          lv: 48, [.shadowKnight, .cleric], open: false, floor: crypt, wall: night, [
            X("bknight", "Vault Warden", 45, .undead, hp: 1.2, dmg: 1.5, color: 0xB0B0A0, size: 0.44),
            X("shade", "Vault Wailer", 44, .undead, hp: 0.7, ab: ["mobfear", "mobnuke"], color: 0x9090C0),
            X("boss", "The Vault-Warden", 49, .undead, hp: 3.4, dmg: 1.6, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.6),
          ], camps: [["bknight"], ["bknight", "shade"], ["bknight", "bknight"], ["boss", "shade"]], requires: "watch"),
        T("cnec3", "Two Leashes", "A Necromancer and an Enchanter: the necromancer's own claim. Before each room stands a dead knight and a living champion, each worth three of what is inside. One of you asks the dead, the other the living. Send them in together, and mind both leashes: either one, loose, is the end of you. The Leash-Mistress's skull is the prize.",
          lv: 48, [.necromancer, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Standing Dead", 46, .undead, f: "", hp: 1.6, dmg: 1.4, color: 0xB0B0A0, size: 0.46),
            X("cguard", "Standing Champion", 46, f: "", hp: 1.6, dmg: 1.4, flees: false, color: 0x2F5F7F, size: 0.46),
            X("skel", "Leashed Bones", 44, .undead, color: 0xD8D8C8),
            X("shade", "Leashed Shade", 44, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Leash-Mistress", 49, .undead, hp: 3.6, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x50C050, size: 0.58),
          ], camps: [["skel", "skel", "skel"], ["skel", "skel", "shade"], ["boss", "skel", "shade"]], loners: ["bknight", "cguard", "bknight"], requires: "watch"),

        // The magician's chain: a wizard, a shaman and an enchanter win it; the magician claims the last.
        T("cmag1", "The Breakwater", "A Wizard alone, for a magician's sake. One sea-giant at a time, each enormous, each closing its wounds while you catch your breath. So you may not catch it. Root, burn without pause, harvest the moment it is ready, and cast again before the roots give. The Breaker's rod is a magician's.",
          lv: 48, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("giant", "Sea-Giant", 44, .giant, hp: 1.2, dmg: 1.8, flees: false, immune: [.charm], color: 0x6090B0, size: 0.6, speed: 3.4, mend: 0.2),
            X("boss", "The Breaker", 47, .giant, hp: 1.8, dmg: 2.0, flees: false, immune: [.charm, .fear], named: true, color: 0x4070A0, size: 0.72, speed: 3.5, mend: 0.25),
          ], camps: [["giant"], ["giant"], ["boss"]], requires: "watch"),
        T("cmag2", "The Proofed Hall", "Shaman and Enchanter, for a magician's sake. Spells slide off the haulers here, so neither of you will kill one. The animation and the spirit will: quicken them, strengthen them, slow what they fight and mend them while they work. The clerks behind are flesh. Sleep those. The Proof-Master's bracelet is a magician's.",
          lv: 48, [.shaman, .enchanter], open: false, floor: cave, wall: soot, [
            X("brute", "Proofed Hauler", 44, f: "gob", hp: 1.1, dmg: 1.2, flees: false, color: 0x705040, size: 0.44, magic: 0.3),
            X("witch", "Hall Clerk", 43, f: "gob", hp: 0.7, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "The Proof-Master", 48, f: "gob", hp: 2.8, dmg: 1.3, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xFFD040, size: 0.54, magic: 0.3),
          ], camps: [["brute"], ["brute", "witch"], ["brute", "brute"], ["boss", "witch"]], requires: "watch"),
        T("cmag3", "The Smokehouse", "A Magician and a Wizard: the magician's own claim. Smoke-things, and a fist goes through them, so the elemental is only a wall. All the killing is fire and all of it is yours. The magician keeps the wall standing; the wizard burns, and stops before the smoke turns round. The Smoke-Father's robe is the prize.",
          lv: 48, [.magician, .wizard], open: false, floor: 0x505058, wall: 0x202024, [
            X("shade", "Smoke-Thing", 44, hp: 1.0, dmg: 1.2, flees: false, immune: [.charm], color: 0x8890A0, weapon: 0.25),
            X("flame", "Smoke-Caller", 44, hp: 0.7, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "The Smoke-Father", 49, hp: 3.0, dmg: 1.4, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x606878, size: 0.6, weapon: 0.25),
          ], camps: [["shade"], ["shade", "flame"], ["shade", "shade"], ["boss", "flame"]], requires: "watch"),

        // The wizard's chain: a bard, a magician and a cleric win it; the wizard claims the last.
        T("cwiz1", "Four Behind", "A Bard alone, for a wizard's sake. Bog-oxen, four at a time, far too strong to stand before and too slow to catch a marching song. Slow their hooves with the dirge, keep the chant on all four, and never stop walking. The Lead-Ox's bell is a wizard's.",
          lv: 48, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Bog-Ox", 43, .animal, hp: 1.0, dmg: 1.5, flees: false, color: 0x6A6040, size: 0.44, speed: 3.2),
            X("boss", "The Lead-Ox", 46, .animal, hp: 2.4, dmg: 1.6, flees: false, named: true, color: 0x405030, size: 0.58, speed: 3.3),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]], requires: "watch"),
        T("cwiz2", "The Aimed Fire", "Magician and Cleric, for a wizard's sake. Flamecallers who aim at whoever hurts them most, and rotters whose touch does not wash off. The elemental takes the front and the blame; the cleric cures the rot and mends whoever the fire finds. The Fire-Marshal's sash is a wizard's.",
          lv: 48, [.magician, .cleric], open: false, floor: cave, wall: soot, [
            X("ghoul", "Ash-Rotter", 44, .undead, hp: 1.1, ab: ["mobdot"], color: 0x7A9A7A),
            X("flame", "Aimed Flamecaller", 44, hp: 0.7, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "The Fire-Marshal", 48, hp: 3.0, dmg: 1.3, ab: ["mobnuke"], flees: false, immune: [.charm, .fear, .mez], named: true, color: 0xD06020, size: 0.54),
          ], camps: [["ghoul"], ["ghoul", "flame"], ["ghoul", "flame", "flame"], ["boss", "flame"]], requires: "watch"),
        T("cwiz3", "The Pillar", "A Wizard and a Bard: the wizard's own claim. Glass hounds in fours, slow and brittle. The bard gathers them and walks them round; when all four are in one place the wizard brings the pillar down on them together. The Glass Emperor cannot be rooted. He can be outwalked. His staff is the prize.",
          lv: 48, [.wizard, .bard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("wolf", "Glass Hound", 43, hp: 0.6, dmg: 1.2, flees: false, color: 0xA0D0E0, size: 0.34, speed: 3.3),
            X("boss", "The Glass Emperor", 48, hp: 2.4, dmg: 1.9, flees: false, immune: [.root, .charm, .fear, .mez], named: true, color: 0x6090B0, size: 0.56, speed: 3.5),
          ], camps: [["wolf", "wolf", "wolf", "wolf"], ["wolf", "wolf", "wolf", "wolf"], ["boss", "wolf", "wolf"]], requires: "watch"),

        // The rogue's chain: a monk, a warrior and a bard win it; the rogue claims the last.
        T("crog1", "The Banked Fires", "A Monk alone, for a rogue's sake. A warden at every fire, slow and far beyond you, and the runners you were sent for never stand apart from one. Throw from far off, let the runners outpace their warden, and lie down. Get up when the warden has gone home. The Night-Singer's mask is a rogue's.",
          lv: 48, [.monk], open: true, floor: 0x6A5A4A, wall: soot, [
            X("oguard", "Banked Warden", 56, hp: 1.5, dmg: 1.6, flees: false, color: 0x2F5F7F, size: 0.48, speed: 3.3),
            X("gob", "Ember Runner", 43, color: 0xC07040, speed: 4.9),
            X("boss", "The Night-Singer", 46, hp: 2.0, dmg: 1.0, ab: ["mobheal", "mobnuke"], flees: false, named: true, color: 0xFFD040, speed: 4.9),
          ], camps: [["gob", "oguard"], ["gob", "gob", "oguard"], ["boss", "gob", "oguard"]], requires: "watch"),
        T("crog2", "The Watchful Lord", "Warrior and Bard, for a rogue's sake. A lord with far more blood in him than two of you can spill quickly, and chanters who put it back. The warrior holds him and bashes the chant; the bard lulls the second chanter and slows the lord's hand. He drags back anyone who walks off to rest. His dirk is a rogue's.",
          lv: 48, [.warrior, .bard], open: false, floor: stone, wall: dark, [
            X("legion", "Lord's Man", 44, hp: 0.95, color: 0x6A6A5A),
            X("oshm", "Lord's Chanter", 43, hp: 0.75, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Watchful Lord", 48, hp: 3.8, dmg: 1.3, flees: false, immune: [.charm, .fear, .mez], named: true, summons: true, color: 0x8A3030, size: 0.54),
          ], camps: [["legion"], ["legion", "oshm"], ["boss", "oshm", "oshm"]], requires: "watch"),
        T("crog3", "Front and Back", "A Rogue and a Monk: the rogue's own claim. Slab-backs: thick as a wall from the front and no quicker. The monk stands in front and is the only thing they look at; the rogue stands behind and does the killing. If one turns round, evade, and let the monk take it back. The Slab-King's cloak is the prize.",
          lv: 48, [.rogue, .monk], open: false, floor: stone, wall: dark, [
            X("brute", "Slab-Back", 44, hp: 1.6, dmg: 1.0, flees: false, color: 0x807870, size: 0.48, speed: 3.6),
            X("boss", "The Slab-King", 49, hp: 3.8, dmg: 1.2, flees: false, immune: [.charm, .fear, .mez], named: true, color: 0x605850, size: 0.62, speed: 3.6),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]], requires: "watch"),

        // What the gear is for: the Sleepless King for the warrior's and the enchanter's, and four more
        // fights that each want three classes' pieces, so every class's gear is wanted somewhere.
        T("sleepless", "The Sleepless King", "Six of you, at the top, and no trick to it. The King hits harder than any tank has been asked to stand, and calls two of his guard each time he is hurt. A warrior in the commissions' gear will stand long enough; an enchanter in hers will keep the guard asleep. Come dressed for it.",
          lv: 48, [], open: false, floor: 0x3A3448, wall: 0x14101C, [
            X("legion", "Sleepless Guard", 49, hp: 1.2, dmg: 1.3, color: 0x606080),
            X("boss", "The Sleepless King", 54, hp: 10.0, dmg: 3.8, flees: false, immune: [.mez, .charm, .fear, .root, .stun], named: true, color: 0x8060C0, size: 0.8, calls: ("legion", 2)),
          ], camps: [["legion", "legion"], ["boss", "legion", "legion"]], party: 6, requires: "watch"),
        T("choir", "The Lightless Choir", "Six of you, at the top. The Choirmaster sings, and the song hurts everyone in the hall at once, again and again. Under half his health he mends himself while he sings, faster than six in plain gear can hurt him. The cleric's, the paladin's and the druid's commissions were made against him. Come dressed for it.",
          lv: 48, [], open: false, floor: 0x2A2838, wall: 0x0E0C16, [
            X("shade", "Chorister", 49, .undead, hp: 1.0, dmg: 1.1, color: 0x7070A0),
            X("boss", "The Choirmaster", 54, hp: 9.0, dmg: 2.2, ab: ["dirge"], flees: false, immune: [.mez, .charm, .fear, .root, .stun], named: true, color: 0x9080D0, size: 0.8, rally: 3.5),
          ], camps: [["shade", "shade"], ["boss", "shade", "shade"]], party: 6, requires: "watch", bane: true),
        T("tithe", "The Tithe-Taker", "Six of you, at the top. The Tithe-Taker takes a tithe of blood from whoever stands in front. Under half his health he closes his wounds faster than six in plain gear can open them. The shadow knight's, the necromancer's and the shaman's commissions were made against him. Come dressed for it.",
          lv: 48, [], open: false, floor: 0x403030, wall: 0x180E0E, [
            X("legion", "Tithe-Collector", 49, hp: 1.1, dmg: 1.2, color: 0x806060),
            X("boss", "The Tithe-Taker", 54, hp: 8.0, dmg: 2.6, ab: ["mobtap"], flees: false, immune: [.mez, .charm, .fear, .root, .stun], named: true, color: 0xA04040, size: 0.8, rally: 5),
          ], camps: [["legion", "legion"], ["boss", "legion"]], party: 6, requires: "watch", bane: true),
        T("colossus", "The Glass Colossus", "Six of you, at the top. Spells slide off the Colossus like rain off a window. Under half its health the cracks close faster than plain steel can make them. Only edges, fists and arrows mark it, and the monk's, the rogue's and the ranger's commissions were made against it. Come dressed for it.",
          lv: 48, [], open: false, floor: 0x506070, wall: 0x182028, [
            X("legion", "Glass Attendant", 49, hp: 1.1, dmg: 1.2, color: 0xA0C0D0, magic: 0.3),
            X("boss", "The Glass Colossus", 54, .giant, hp: 8.0, dmg: 2.4, flees: false, immune: [.mez, .charm, .fear, .root, .stun, .snare], named: true, color: 0xC0E0F0, size: 0.84, magic: 0.1, rally: 7),
          ], camps: [["legion", "legion"], ["boss", "legion"]], party: 6, requires: "watch", bane: true),
        T("smoke", "The Smoke That Walks", "Six of you, at the top. A blade goes through the Smoke and comes out clean. Fire does not. Under half its health it gathers itself again faster than plain fire can burn it. The wizard's, the magician's and the bard's commissions were made against it, and the bard's horn quickens every spell. Come dressed for it.",
          lv: 48, [], open: false, floor: 0x383840, wall: 0x101014, [
            X("shade", "Wisp of the Smoke", 49, hp: 1.0, dmg: 1.1, color: 0x8890A0, weapon: 0.3),
            X("boss", "The Smoke That Walks", 54, hp: 8.0, dmg: 2.4, flees: false, immune: [.mez, .charm, .fear, .root, .stun, .snare], named: true, color: 0x505868, size: 0.84, weapon: 0.1, rally: 2),
          ], camps: [["shade", "shade"], ["boss", "shade"]], party: 6, requires: "watch", bane: true),
    ])

    /// Endgame fights a guild must take on with the group alone: no helpers outside it.
    public static let noHelpers: Set<String> = ["sleepless", "choir", "tithe", "colossus", "smoke", "spine2", "spine3"]
    /// A commission can be won again and again, each time harder, each time for a stronger copy of its
    /// piece; this is the last rank it climbs to.
    public static let topRank = 5

    /// The fights the commissions' gear is for, and the three classes whose pieces each one wants.
    public static let gearChecks: [(id: String, classes: [ClassKind])] = [
        ("sleepless", [.warrior, .enchanter]), ("choir", [.cleric, .paladin, .druid]), ("tithe", [.shadowKnight, .necromancer, .shaman]),
        ("colossus", [.monk, .rogue, .ranger]), ("smoke", [.wizard, .magician, .bard]),
    ]

    /// The commissions' gear, keyed by the scenario that gives it. Each piece is for one class only.
    /// Every piece but the warrior's and the enchanter's is also made against the fight that wants it:
    /// a third more damage dealt there and a tenth less taken, for each piece worn.
    public static let commissionGear: [LootItem] = commissionPieces.map { it in
        guard let check = gearChecks.first(where: { $0.id != "sleepless" && $0.classes.contains { c in it.classes == [c] } }) else { return it }
        var it = it
        it.bane = Bane(tag: check.id, deal: 0.3, take: 0.1)
        return it
    }
    private static let commissionPieces: [LootItem] = [
        D("cwar1", "Legate's Iron Vambraces", .arms, "WAR", ac: 26, hp: 140, [.sta: 18, .str: 12]),
        D("cwar2", "Thornmoor Warden's Girdle", .waist, "WAR", ac: 16, hp: 120, haste: 0.15, [.sta: 14, .agi: 12]),
        D("cwar3", "The Unbroken Bulwark", .offhand, "WAR", ac: 40, hp: 180, [.sta: 22, .str: 8], click: "unbroken"),
        D("cenc1", "Mirror-Court Earring", .ear, "ENC", hp: 100, mana: 200, [.cha: 20, .int: 12], focus: .castHaste(0.30)),
        D("cenc2", "Shroud of Still Minds", .chest, "ENC", ac: 18, hp: 130, mana: 240, [.cha: 24, .int: 16], focus: .buffExtend(0.40)),
        D("cenc3", "Crown of the Sleeping World", .head, "ENC", ac: 14, hp: 120, mana: 220, [.cha: 28, .int: 12], click: "stillmind", focus: .buffHaste(0.35)),

        D("cclr1", "Parched Prior's Censer", .offhand, "CLR", hp: 100, mana: 220, [.wis: 22, .sta: 10], caster: true, focus: .castHaste(0.30)),
        D("cclr2", "Road-Warden's Mantle", .shoulders, "CLR", ac: 18, hp: 130, mana: 200, [.wis: 20, .sta: 12], focus: .buffExtend(0.40)),
        D("cclr3", "The Bell-Warden's Mace", .weapon, "CLR", hp: 120, mana: 220, [.wis: 26, .sta: 12], w: (.blunt, 14, 28), click: "tolling", focus: .buffHaste(0.35)),
        D("cshm1", "Old Lurker's Fetish", .offhand, "SHM", hp: 100, mana: 210, [.wis: 22, .sta: 10], caster: true, focus: .castHaste(0.30)),
        D("cshm2", "Gardener's Kilt", .legs, "SHM", ac: 20, hp: 140, mana: 200, [.wis: 20, .sta: 14], focus: .buffExtend(0.40)),
        D("cshm3", "Mask of the Long Winter", .face, "SHM", ac: 10, hp: 120, mana: 220, [.wis: 26, .sta: 12], click: "longwinter"),
        D("cbrd1", "Fleet Annic's Bracers", .wrist, "BRD", ac: 14, hp: 120, haste: 0.15, [.dex: 16, .cha: 14]),
        D("cbrd2", "Curator's Cloak", .back, "BRD", ac: 14, hp: 130, mana: 120, [.cha: 22, .sta: 12]),
        D("cbrd3", "The Drove-Mother's Horn", .neck, "BRD", hp: 140, mana: 100, [.cha: 28, .dex: 12], click: "drovehorn"),
        D("cmnk1", "Under-Bursar's Wraps", .weapon, "MNK", hp: 100, [.str: 14, .dex: 16], w: (.fist, 11, 22), proc: "tallystrike"),
        D("cmnk2", "Twice-Sworn Sash", .waist, "MNK", ac: 14, hp: 150, haste: 0.15, [.sta: 18, .agi: 14]),
        D("cmnk3", "Master Coal's Headband", .head, "MNK", ac: 16, hp: 150, [.str: 18, .agi: 16], click: "coalfist"),
        D("cpal1", "Chief Mourner's Helm", .head, "PAL", ac: 24, hp: 150, mana: 80, [.sta: 18, .wis: 12]),
        D("cpal2", "Provost's Breastplate", .chest, "PAL", ac: 38, hp: 190, mana: 80, [.sta: 22, .str: 10]),
        D("cpal3", "The Raiser-King's Blade", .weapon, "PAL", hp: 120, mana: 80, [.str: 14, .sta: 14, .wis: 10], w: (.blade, 14, 26), proc: "raiserbane", click: "kingsrest"),
        D("cshd1", "Master of Arms' Greaves", .legs, "SHD", ac: 28, hp: 160, [.sta: 20, .str: 12]),
        D("cshd2", "Pit-Lord's Gorget", .neck, "SHD", ac: 12, hp: 140, mana: 90, [.sta: 16, .int: 14]),
        D("cshd3", "Hrodd's Edge", .weapon, "SHD", hp: 120, [.str: 18, .sta: 14], w: (.great, 30, 42), proc: "hroddthirst", click: "twoshields"),
        D("crng1", "Trapper-Queen's Quiver-Strap", .shoulders, "RNG", ac: 16, hp: 120, mana: 80, haste: 0.15, [.dex: 20, .str: 10]),
        D("crng2", "Camp-Master's Cloak", .back, "RNG", ac: 14, hp: 130, mana: 90, [.dex: 16, .agi: 14, .sta: 10]),
        D("crng3", "Old Bramble-Crown's Bow", .ranged, "RNG", hp: 100, [.dex: 22, .str: 12], click: "bramblecrown", bow: (24, 40)),
        D("cdru1", "Grandmother Rue's Sickle", .weapon, "DRU", hp: 100, mana: 200, [.wis: 22, .sta: 10], w: (.blade, 10, 28), focus: .castHaste(0.30)),
        D("cdru2", "Kiln-Abbot's Sandals", .feet, "DRU", ac: 12, hp: 120, mana: 190, [.wis: 20, .sta: 12], focus: .buffExtend(0.40)),
        D("cdru3", "Crown of the Second Watch", .head, "DRU", ac: 14, hp: 130, mana: 220, [.wis: 26, .sta: 12], click: "secondwatch"),
        D("cnec1", "Dormitory-Mother's Ring", .ring, "NEC", hp: 110, mana: 200, [.int: 22, .sta: 10], focus: .castHaste(0.30)),
        D("cnec2", "Vault-Warden's Robe", .chest, "NEC", ac: 16, hp: 140, mana: 240, [.int: 24, .sta: 14], focus: .buffExtend(0.40)),
        D("cnec3", "The Leash-Mistress's Skull", .offhand, "NEC", hp: 120, mana: 220, [.int: 26, .sta: 12], caster: true, click: "leashrot"),
        D("cmag1", "The Breaker's Rod", .weapon, "MAG", hp: 110, mana: 200, [.int: 22, .sta: 10], w: (.staff, 26, 44), proc: "breakerfire"),
        D("cmag2", "Proof-Master's Bracelet", .wrist, "MAG", ac: 8, hp: 110, mana: 190, [.int: 20, .sta: 12], focus: .castHaste(0.30)),
        D("cmag3", "Robe of the Smoke-Father", .chest, "MAG", ac: 16, hp: 140, mana: 240, [.int: 26, .sta: 14], click: "smokefire"),
        D("cwiz1", "The Lead-Ox's Bell", .neck, "WIZ", hp: 110, mana: 210, [.int: 22, .sta: 10], focus: .castHaste(0.30)),
        D("cwiz2", "Fire-Marshal's Sash", .waist, "WIZ", ac: 8, hp: 120, mana: 220, [.int: 24, .sta: 12]),
        D("cwiz3", "The Glass Emperor's Staff", .weapon, "WIZ", hp: 110, mana: 240, [.int: 28, .sta: 10], w: (.staff, 26, 44), click: "glassfall"),
        D("crog1", "Night-Singer's Mask", .face, "ROG", ac: 10, hp: 120, haste: 0.15, [.dex: 18, .agi: 14]),
        D("crog2", "The Watchful Lord's Dirk", .weapon, "ROG", hp: 100, [.dex: 18, .agi: 14], w: (.pierce, 12, 21), proc: "watchfulbite"),
        D("crog3", "Slab-King's Cloak", .back, "ROG", ac: 16, hp: 150, [.dex: 20, .agi: 16, .sta: 12], click: "slabshadow"),
    ]
}
