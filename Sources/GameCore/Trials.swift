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
               _ mobs: [MobTemplate], camps: [[String]], loners: [String] = [], alts: [[ClassKind]] = [], wards: [Ward] = []) -> Scenario {
    let seed = id.unicodeScalars.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1.value) }
    let key: (String) -> String = { "x." + $0 }
    var s = Scenario(id: id, name: name, blurb: blurb, levels: lv...(lv + 2), maxParty: classes.count, objective: key(camps.last![0]),
                     templates: table(mobs), floor: floor, wall: wall) {
        ground(open: open, seed: seed, camps: camps.map { $0.map(key) }, loners: loners.map(key))
    }
    s.classes = classes; s.alts = alts; s.wards = wards
    if classes.count == 1 && World.trialRewards.contains(where: { $0.id == id }) { s.reward = id }
    return s
}

private let grass: UInt32 = 0x5C7A3E, wood: UInt32 = 0x2F4A22, stone: UInt32 = 0x5E5A52, dark: UInt32 = 0x24211C
private let crypt: UInt32 = 0x55505E, night: UInt32 = 0x1E1B24, cave: UInt32 = 0x6A4A3A, soot: UInt32 = 0x2A1814

extension World {
    public static let trials: [Zone] = [soloThree, soloTen, soloTwenty, soloThirty, duos, trios]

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
        T("dru3", "The Briar Patch", "Mud-lumps hit like a falling tree and move like one once snared. Snare, burn, step back, and whirl the one that reaches you.",
          lv: 3, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("brute", "Mud-Lump", 2, hp: 0.9, dmg: 1.5, flees: false, color: 0x504840, size: 0.44, speed: 3.2),
            X("boss", "The Big Lump", 3, hp: 1.0, dmg: 1.5, flees: false, named: true, color: 0x303030, speed: 3.2),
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

    static let soloTwenty = Zone(id: "solo20", name: "Solo Trials: the Second Proving", blurb: "The same question ten levels on, asked of everything you have learned since. Level 20.", scenarios: proving(up: 0))

    static let soloThirty = Zone(id: "solo30", name: "Solo Trials: the Third Proving", blurb: "The Second Proving again, with everything in it ten levels stronger and whatever you have learned since to answer it. Level 30.", scenarios: proving(up: 10, mobs: 8, title: thirdProving))

    /// What the level 30 trials are called and what each asks for, by class.
    static let thirdProving: [String: (String, String)] = [
        "war": ("The Long Stair", "The same stair, and nothing new in your hands: only more of you. Bash every chant, sit between landings, and keep Bulwark for the Captain."),
        "clr": ("The Deep Ossuary", "Three at a time now. Complete Heal is slow and total: start it early. Divine Aura buys the breath to root one and banish another."),
        "pal": ("The Barrow Emperor", "You heal properly now and carry the Symbol. Wear it, calm the graves apart, and keep Lay on Hands for the Emperor's last third."),
        "rng": ("The Highest Pasture", "Giants again, faster to anger. Strength and your own attack blessing make the bow bite; snare first, and never stop walking backwards."),
        "shd": ("Fear, Snare, Venom", "Venom on top of blight, a ward against the dead, and feigning death when it all goes wrong. The Reeve still cannot be frightened."),
        "dru": ("The Borrowed Bear, Again", "Borrow a bear and quicken it. Immolate what it holds, regrow yourself, and when it remembers itself be somewhere else: you can leave in a hurry now."),
        "mnk": ("Deeper Halls", "Four to a room and every one of them harder. Nothing new to lean on but your own hands: lie down, split them, mend, and silence the Singer."),
        "brd": ("The Longer Chorus", "The binding chant holds one where it stands and the psalm keeps the rest from hurting much. Keep three songs going and keep walking."),
        "rog": ("The Inner Counting House", "The same knife, a better arm behind it. Hide, sneak, poison the blade, open from behind, and evade the moment the Steward turns."),
        "shm": ("The Giant's Long Patience", "Malaise, then slow, then affliction. Quicken yourself, call the spirit, and eat your own health for mana while the giants swing at air."),
        "nec": ("The Borrowed Legion", "Charm a knight, armour yourself, and blight the Abbess while it holds her. If it turns on you, fall down and let it forget."),
        "wiz": ("Eight Corners", "Gather them, snare them, whirl the one that gets close, and bring the pillar down. Harvest between rooms. The Glass King still cannot be rooted."),
        "mag": ("Fire Against Hotter Fire", "Malaise the casters so everything lands. The elemental takes the front, burnout before the Overseer, and keep it standing."),
        "enc": ("Their Champion, Your Leash", "Charm the champion, rune yourself, and put the whole room to sleep at once when the leash slips. It will slip."),
    ]

    /// `up` raises the trial's level; `mobs` raises the monsters, a little less, since several classes learn nothing new in between.
    static func proving(up: Int, mobs: Int = 0, title: [String: (String, String)] = [:]) -> [Scenario] { [
        T("war\(20 + up)", title["war"]?.0 ?? "Hold the Stair", title["war"]?.1 ?? "A chanter who throws fire as well as mending, and the Stair-Captain hits like a door. Bulwark is for when he does. The chanters still need bashing.",
          lv: 20 + up, [.warrior], open: false, floor: stone, wall: dark, [
            X("oleg", "Stair Veteran", 15 + mobs, color: 0x4F7D3C),
            X("oshm", "Stair Chanter", 15 + mobs, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
            X("boss", "The Stair-Captain", 17 + mobs, hp: 2.2, dmg: 1.3, flees: false, named: true, color: 0xB03030, size: 0.5),
          ], camps: [["oleg"], ["oleg", "oshm"], ["oleg"], ["boss", "oshm"]]),
        T("clr\(20 + up)", title["clr"]?.0 ?? "The Ossuary", title["clr"]?.1 ?? "They come in twos and threes and one of each will frighten you. Root what you are not banishing. The Bone Abbot heals himself by hurting you.",
          lv: 20 + up, [.cleric], open: false, floor: crypt, wall: night, [
            X("skel", "Ossuary Skeleton", 15 + mobs, .undead, hp: 0.85, color: 0xD8D8C8),
            X("ghoul", "Ossuary Ghoul", 16 + mobs, .undead, hp: 1.1, ab: ["mobdot"], color: 0x7A9A7A),
            X("shade", "Ossuary Shade", 16 + mobs, .undead, hp: 0.7, ab: ["mobfear"], color: 0x9090C0),
            X("boss", "The Bone Abbot", 18 + mobs, .undead, hp: 2.4, dmg: 1.15, ab: ["mobtap"], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel"], ["skel", "shade"], ["skel", "skel", "ghoul"], ["boss", "skel"]]),
        T("pal\(20 + up)", title["pal"]?.0 ?? "The Barrow King", title["pal"]?.1 ?? "You can calm the dead now, and root them. Take the barrow apart one grave at a time, and save the Lay on Hands for the King.",
          lv: 20 + up, [.paladin], open: false, floor: crypt, wall: night, [
            X("skel", "Barrow Thane", 15 + mobs, .undead, color: 0xD8D8C8),
            X("bknight", "Barrow Knight", 16 + mobs, .undead, hp: 1.15, dmg: 1.1, color: 0xB0B0A0, size: 0.42),
            X("shade", "Barrow Seer", 16 + mobs, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Barrow King", 18 + mobs, .undead, hp: 2.4, dmg: 1.25, ab: ["mobtap", "mobnuke"], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["skel", "skel"], ["bknight", "shade"], ["bknight", "skel"], ["boss", "bknight"]]),
        T("rng\(20 + up)", title["rng"]?.0 ?? "The High Pasture", title["rng"]?.1 ?? "Hill giants cannot be rooted and cannot be outfought. They can be snared, and you have a bow, and the whole pasture to back across.",
          lv: 20 + up, [.ranger], open: true, floor: 0x6A7A4A, wall: 0x3A3A2A, [
            X("bear", "Pasture Bear", 24 + mobs, .animal, f: "", hp: 1.2, color: 0x8B5A2B, size: 0.44),
            X("giant", "Hill Giant", 17 + mobs, .giant, hp: 1.7, dmg: 1.6, flees: false, immune: [.root, .charm], color: 0xA08060, size: 0.6, speed: 3.4),
            X("boss", "Old Cragfoot", 19 + mobs, .giant, hp: 2.4, dmg: 1.6, flees: false, immune: [.root, .charm], named: true, color: 0x807050, size: 0.7, speed: 3.5),
          ], camps: [["giant"], ["giant"], ["boss"]], loners: ["bear", "bear", "bear"]),
        T("shd\(20 + up)", title["shd"]?.0 ?? "Fear and Snare", title["shd"]?.1 ?? "A frightened man runs; a snared, frightened man walks. The Reeve cannot be frightened at all, and for him you have a skeleton and Harm Touch.",
          lv: 20 + up, [.shadowKnight], open: true, floor: 0x5A5A48, wall: wood, [
            X("legion", "Reeve's Man", 18 + mobs, hp: 1.2, dmg: 1.4, color: 0x6A6A5A),
            X("boss", "The Black Reeve", 20 + mobs, hp: 2.3, dmg: 1.3, flees: false, immune: [.fear], named: true, color: 0x8A3030, size: 0.5),
          ], camps: [["legion"], ["legion", "legion"], ["boss", "legion"]]),
        T("dru\(20 + up)", title["dru"]?.0 ?? "The Borrowed Bear", title["dru"]?.1 ?? "The poachers are too many for you. The bears are too much for the poachers. Borrow one, keep an eye on it, and be somewhere else when it remembers itself.",
          lv: 20 + up, [.druid], open: true, floor: 0x4E7040, wall: wood, [
            X("bear", "Great Bear", 21 + mobs, .animal, f: "", hp: 1.5, dmg: 1.3, color: 0x8B5A2B, size: 0.48),
            X("brute", "Poacher", 17 + mobs, hp: 1.1, color: 0x905030),
            X("witch", "Poachers' Herbwife", 17 + mobs, hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Snare-Hand Morl", 20 + mobs, hp: 2.6, dmg: 1.3, flees: false, immune: [.charm], named: true, color: 0x704020, size: 0.5),
          ], camps: [["brute", "brute"], ["brute", "brute", "witch"], ["boss", "brute"]], loners: ["bear", "bear", "bear"]),
        T("mnk\(20 + up)", title["mnk"]?.0 ?? "Silent Halls", title["mnk"]?.1 ?? "Four to a room, with casters among them. Split them by lying down, and put your fist in the Hall-Singer's mouth every time he opens it.",
          lv: 20 + up, [.monk], open: false, floor: cave, wall: soot, [
            X("gob", "Hall Goblin", 15 + mobs, f: "gob", color: 0xC07040),
            X("flame", "Hall Flamecaller", 16 + mobs, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("brute", "Hall Brute", 17 + mobs, f: "gob", hp: 1.3, dmg: 1.1, color: 0x905030, size: 0.44),
            X("boss", "The Hall-Singer", 18 + mobs, f: "gob", hp: 2.0, dmg: 1.0, ab: ["mobheal", "mobnuke"], flees: false, named: true, color: 0xFFD040),
          ], camps: [["gob", "gob", "gob", "gob"], ["gob", "gob", "flame", "brute"], ["boss", "brute", "brute"]]),
        T("brd\(20 + up)", title["brd"]?.0 ?? "The Long Chorus", title["brd"]?.1 ?? "Four behind you at once is not a disaster, it is an audience. Slow their hands with the dirge, keep marching, and wear all of them down together.",
          lv: 20 + up, [.bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Marsh Lumberer", 15 + mobs, .animal, hp: 1.2, dmg: 1.5, color: 0x6A6040, size: 0.42, speed: 3.2),
            X("boss", "The Drowned Ox", 17 + mobs, .animal, hp: 2.4, dmg: 1.6, flees: false, named: true, color: 0x405030, size: 0.56, speed: 3.3),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]]),
        T("rog\(20 + up)", title["rog"]?.0 ?? "The Counting House", title["rog"]?.1 ?? "Three rooms of wardens who would end you in a breath, and a Steward who checks behind him. Open with the knife, poison the blade, and evade when he turns.",
          lv: 20 + up, [.rogue], open: false, floor: stone, wall: dark, [
            X("oguard", "House Warden", 28 + mobs, hp: 1.3, dmg: 1.1, flees: false, color: 0x2F5F7F),
            X("boss", "Steward Vane", 18 + mobs, hp: 1.8, dmg: 0.95, named: true, color: 0xC0A020),
          ], camps: [["oguard", "oguard"], ["oguard", "oguard", "oguard"], ["oguard", "oguard"], ["boss"]]),
        T("shm\(20 + up)", title["shm"]?.0 ?? "The Giant's Patience", title["shm"]?.1 ?? "A giant, then another, then their mother. Slow them, sicken them, mend yourself over time, and sit out of reach of the stamping.",
          lv: 20 + up, [.shaman], open: false, floor: 0x5A4040, wall: 0x241414, [
            X("giant", "Quarry Giant", 17 + mobs, .giant, hp: 1.5, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6, speed: 3.8),
            X("boss", "Mother Gravel", 19 + mobs, .giant, hp: 2.2, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], named: true, color: 0x905040, size: 0.72, speed: 3.8),
          ], camps: [["giant"], ["giant"], ["boss"]]),
        T("nec\(20 + up)", title["nec"]?.0 ?? "The Borrowed Dead", title["nec"]?.1 ?? "The knights standing alone in the halls will serve whoever asks firmly. The Abbess will not. Ask a knight, and send it to her.",
          lv: 20 + up, [.necromancer], open: false, floor: crypt, wall: night, [
            X("bknight", "Standing Knight", 21 + mobs, .undead, f: "", hp: 1.5, dmg: 1.3, color: 0xB0B0A0, size: 0.44),
            X("skel", "Cloister Skeleton", 17 + mobs, .undead, color: 0xD8D8C8),
            X("shade", "Cloister Shade", 17 + mobs, .undead, hp: 0.75, ab: ["mobnuke"], color: 0x9090C0),
            X("boss", "The Hollow Abbess", 21 + mobs, .undead, hp: 2.8, dmg: 1.3, ab: ["mobtap"], immune: [.charm, .fear], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel"], ["skel", "skel", "shade"], ["boss", "skel"]], loners: ["bknight", "bknight", "bknight"]),
        T("wiz\(20 + up)", title["wiz"]?.0 ?? "Four Corners", title["wiz"]?.1 ?? "Four at a time, and slow. Gather them, snare them, and bring the pillar down on all four at once. The Glass King cannot be rooted. He can be outrun.",
          lv: 20 + up, [.wizard], open: true, floor: 0x60685A, wall: 0x3A3A2A, [
            X("wolf", "Glass Hound", 15 + mobs, hp: 0.7, dmg: 1.2, flees: false, color: 0xA0D0E0, size: 0.34, speed: 3.3),
            X("boss", "The Glass King", 19 + mobs, hp: 1.7, dmg: 2.0, flees: false, immune: [.root], named: true, color: 0x6090B0, size: 0.5, speed: 3.5),
          ], camps: [["wolf", "wolf", "wolf", "wolf"], ["wolf", "wolf", "wolf", "wolf"], ["boss"]]),
        T("mag\(20 + up)", title["mag"]?.0 ?? "Fire Against Fire", title["mag"]?.1 ?? "Each forge hand has a caster behind it. The elemental takes the front; your bolts and blades take the back. Burnout before the Overseer, not after.",
          lv: 20 + up, [.magician], open: false, floor: cave, wall: soot, [
            X("brute", "Forge Hand", 16 + mobs, f: "gob", hp: 1.1, color: 0x905030, size: 0.44),
            X("flame", "Forge Flamecaller", 16 + mobs, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("witch", "Forge Witch", 16 + mobs, f: "gob", hp: 0.8, ab: ["mobheal"], color: 0xA0D060),
            X("boss", "Overseer Slag", 19 + mobs, f: "gob", hp: 2.4, dmg: 1.25, flees: false, named: true, color: 0xFFD040, size: 0.5),
          ], camps: [["brute"], ["brute", "flame"], ["brute", "witch"], ["boss", "flame"]]),
        T("enc\(20 + up)", title["enc"]?.0 ?? "Their Best Against Them", title["enc"]?.1 ?? "A pit champion stands alone before each room, stronger than anything in it. Make him yours. Keep the Ringmaster's friends asleep. Mind the leash.",
          lv: 20 + up, [.enchanter], open: false, floor: 0x4A6A6A, wall: 0x1F2E33, [
            X("cguard", "Pit Champion", 21 + mobs, f: "", hp: 1.5, dmg: 1.4, flees: false, color: 0x2F5F7F, size: 0.46),
            X("fwar", "Pit Fighter", 16 + mobs, f: "frog", color: 0x3F8F6A),
            X("mystic", "Pit Mender", 16 + mobs, f: "frog", hp: 0.8, ab: ["mobheal"], color: 0x8FD0C0),
            X("boss", "The Ringmaster", 21 + mobs, f: "frog", hp: 2.8, dmg: 1.35, flees: false, immune: [.charm, .mez], named: true, color: 0xC0A020, size: 0.52),
          ], camps: [["fwar", "fwar", "fwar"], ["fwar", "fwar", "mystic"], ["boss", "fwar", "fwar"]], loners: ["cguard", "cguard", "cguard"]),
    ] }

    // MARK: Duos

    static let duos = Zone(id: "duos", name: "Dynamic Duos", blurb: "Two adventurers and no more, at 10, 20 and 30. Each has two seats, and each seat takes the class it was built for or one of a few that can do the same job.", scenarios: [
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
        T("leash10", "The Lamp and the Lullaby", "Cleric with Enchanter or Bard. Three dead to a room. One of you sends them to sleep; the other sends them on.",
          lv: 10, [.cleric, .enchanter], open: false, floor: crypt, wall: night, [
            X("skel", "Chapel Skeleton", 8, .undead, color: 0xD8D8C8),
            X("ghoul", "Chapel Ghoul", 9, .undead, hp: 1.15, ab: ["mobdot"], color: 0x7A9A7A),
            X("boss", "The Verger", 11, .undead, hp: 2.6, dmg: 1.2, immune: [.mez, .charm], named: true, color: 0x50C050, size: 0.5),
          ], camps: [["skel", "skel", "skel"], ["skel", "ghoul", "ghoul"], ["boss", "skel", "ghoul"]], alts: [[], [.bard]]),
        T("leash20", "The Leash and the Lamp", "Cleric and Enchanter. A bound knight stands outside each room, worth three of what is inside. Charm it. The cleric keeps it alive, and banishes it the moment the leash slips.",
          lv: 20, [.cleric, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Bound Knight", 22, .undead, f: "", hp: 1.7, dmg: 1.5, color: 0xB0B0A0, size: 0.46),
            X("skel", "Crypt Skeleton", 18, .undead, color: 0xD8D8C8),
            X("shade", "Crypt Shade", 19, .undead, hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("giant", "Chained Giant", 21, .giant, hp: 1.8, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0xB05A3A, size: 0.6),
            X("boss", "The Giant-King's Shade", 23, .undead, hp: 3.4, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.74),
          ], camps: [["skel", "skel", "skel"], ["giant", "shade", "skel"], ["boss", "skel", "skel"]], loners: ["bknight", "bknight", "bknight"], alts: [[], [.bard]]),
        T("fire10", "Behind the Fire", "Rogue with Magician or Necromancer. The pet holds its attention. The rogue stands where its attention is not. Everything here has far too many hit points for anyone fighting fair.",
          lv: 10, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Hauler", 9, f: "gob", hp: 1.5, dmg: 1.2, color: 0x905030, size: 0.44),
            X("boss", "Boss Clinker", 11, f: "gob", hp: 3.2, dmg: 1.3, flees: false, named: true, color: 0xFFD040, size: 0.52),
          ], camps: [["brute"], ["brute", "brute"], ["boss", "brute"]], alts: [[], [.necromancer]]),
        T("fire20", "Further Behind the Fire", "Rogue and Magician. Witches mend from the back of every room: that is where a rogue goes first, unseen.",
          lv: 20, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Slag Breaker", 17, f: "gob", hp: 1.6, dmg: 1.2, color: 0x905030, size: 0.44),
            X("witch", "Slag Witch", 17, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("boss", "Clinker's Widow", 20, f: "gob", hp: 3.5, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "brute", "witch"], ["boss", "brute", "witch"]], alts: [[], [.necromancer]]),
        T("thorn10", "Thorns on the Wall", "A tank and a Druid. Rats: dozens, fast, feeble, and far too many to kill one at a time. So do not. Wear thorns and let them kill themselves on you.",
          lv: 10, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Ditch Rat", 9, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.26, speed: 4.8),
            X("boss", "The Rat-Catcher", 12, hp: 3.0, dmg: 1.25, flees: false, named: true, color: 0x504030, size: 0.5),
          ], camps: [["snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "snake"], ["boss", "snake", "snake", "snake"]], alts: [[.paladin, .shadowKnight], []]),
        T("thorn20", "More Thorns, Higher Wall", "Warrior and Druid. The rats have grown and brought a piper who mends them. Thorns, regrowth, bulwark, and a bash for the piper.",
          lv: 20, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Cellar Rat", 17, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.28, speed: 4.8),
            X("oshm", "Rat-Piper", 17, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Rat-King", 21, hp: 3.2, dmg: 1.35, flees: false, named: true, color: 0x504030, size: 0.56),
          ], camps: [["snake", "snake", "snake", "snake", "snake"], ["snake", "snake", "snake", "snake", "oshm"], ["boss", "snake", "snake", "snake", "oshm"]], alts: [[.paladin, .shadowKnight], []]),
        T("dread30", "Slowest and Dreadest", "Shadow Knight and Shaman. The giants have brought a rime-singer who mends them, and their Jarl fears nothing. Silence the singer first: frighten her off, or kill her while the giants are slowed.",
          lv: 30, [.shadowKnight, .shaman], open: false, floor: 0x4A5560, wall: 0x1A2028, [
            X("giant", "Rime Giant", 28, .giant, hp: 1.6, dmg: 1.6, ab: ["stomp"], flees: false, immune: [.charm], color: 0x8AA8C0, size: 0.6),
            X("oshm", "Rime-Singer", 28, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0xB0D0E0),
            X("boss", "Jarl Hoarfrost", 31, .giant, hp: 3.0, dmg: 1.7, ab: ["stomp"], flees: false, immune: [.charm, .fear], named: true, color: 0x6080A0, size: 0.74),
          ], camps: [["giant"], ["giant", "oshm"], ["boss", "giant", "oshm"]]),
        T("leash30", "Two Leashes, One Lamp", "Cleric and Enchanter. Two bound knights stand outside now, and the rooms hold ghouls whose rot does not wash off. Charm one knight, put the other to sleep, and keep the cures coming.",
          lv: 30, [.cleric, .enchanter], open: false, floor: crypt, wall: night, [
            X("bknight", "Oath-Bound Knight", 32, .undead, f: "", hp: 1.7, dmg: 1.5, color: 0xB0B0A0, size: 0.46),
            X("skel", "Vault Skeleton", 28, .undead, color: 0xD8D8C8),
            X("ghoul", "Vault Ghoul", 29, .undead, hp: 1.15, ab: ["mobdot"], color: 0x7A9A7A),
            X("shade", "Vault Shade", 29, .undead, hp: 0.75, ab: ["mobnuke", "mobfear"], color: 0x9090C0),
            X("boss", "The Oath-Keeper", 33, .undead, hp: 3.4, dmg: 1.5, ab: ["mobtap"], immune: [.mez, .charm, .fear], named: true, color: 0x7070C0, size: 0.74),
          ], camps: [["skel", "ghoul", "ghoul"], ["ghoul", "shade", "skel"], ["boss", "ghoul", "shade"]], loners: ["bknight", "bknight", "bknight", "bknight"], alts: [[], [.bard]]),
        T("fire30", "The Whole Foundry", "Rogue and Magician. Flamecallers stand beside the witches now, and they aim at whoever is hurting them most. The pet takes the breakers; the rogue has two soft targets and must choose the order.",
          lv: 30, [.rogue, .magician], open: false, floor: cave, wall: soot, [
            X("brute", "Foundry Breaker", 26, f: "gob", hp: 1.6, dmg: 1.2, color: 0x905030, size: 0.44),
            X("witch", "Foundry Witch", 27, f: "gob", hp: 0.8, ab: ["mobheal", "mobdot"], color: 0xA0D060),
            X("flame", "Foundry Flamecaller", 27, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "Forgemaster Clinker", 30, f: "gob", hp: 3.5, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "flame", "witch"], ["boss", "brute", "witch", "flame"]], alts: [[], [.necromancer]]),
        T("thorn30", "The Wall Itself", "Warrior and Druid. The rats come with wolves that bite hard enough to matter, and a piper to mend them. Thorns will not kill a wolf: pick those off by hand while the rats break on you.",
          lv: 30, [.warrior, .druid], open: true, floor: 0x5A5A48, wall: wood, [
            X("snake", "Sewer Rat", 26, .animal, hp: 0.55, dmg: 0.65, flees: false, color: 0x705848, size: 0.28, speed: 4.8),
            X("crawler", "Ratter's Wolf", 27, .animal, hp: 1.0, dmg: 1.0, flees: false, color: 0x606068, size: 0.4, speed: 4.4),
            X("oshm", "Rat-Piper", 27, hp: 0.8, ab: ["mobheal"], color: 0x7FB0A0),
            X("boss", "The Rat-Emperor", 31, hp: 3.2, dmg: 1.35, flees: false, named: true, color: 0x504030, size: 0.56),
          ], camps: [["snake", "snake", "snake", "snake", "crawler"], ["snake", "snake", "snake", "snake", "crawler", "oshm"], ["boss", "snake", "snake", "crawler", "oshm"]], alts: [[.paladin, .shadowKnight], []]),
    ])

    // MARK: Trios

    static let trios = Zone(id: "trios", name: "Trios", blurb: "Three adventurers and no more. Each seat takes one class or one of a short list. Level 10, and the same three again at 20.", scenarios: trio(up: 0) + trio(up: 10))

    static func trio(up: Int) -> [Scenario] { [
        T(up == 0 ? "hold10" : "hold20", up == 0 ? "Hold, Mend, Hush" : "Hold Harder", "A tank, a healer, and an Enchanter or Bard. Four to a room and a chanter among them. One of you stands in front, one keeps them standing, one decides how many are awake.",
          lv: 10 + up, [.warrior, .cleric, .enchanter], open: false, floor: stone, wall: dark, [
            X("legion", "Hall Legionnaire", 10 + up, color: 0x5E8C4A),
            X("oshm", "Hall Chanter", 10 + up, hp: 0.8, ab: ["mobheal", "mobnuke"], color: 0x7FB0A0),
            X("boss", "Captain Thrum", 12 + up, hp: 3.2, dmg: 1.4, flees: false, immune: [.mez, .charm, .fear], named: true, color: 0xB03030, size: 0.54),
          ], camps: [["legion", "legion", "legion"], ["legion", "legion", "legion", "oshm"], ["boss", "legion", "legion", "oshm"]],
          alts: [[.paladin, .shadowKnight], [.druid, .shaman], [.bard]]),
        T(up == 0 ? "leash10x3" : "leash20x3", up == 0 ? "Three Leashes" : "Three Shorter Leashes", "Magician, Necromancer, and an Enchanter or Shaman. No armour among you and nobody to heal you. Three pets and three masters who must never be the ones being hit.",
          lv: 10 + up, [.magician, .necromancer, .enchanter], open: false, floor: cave, wall: soot, [
            X("brute", "Pit Hauler", 10 + up, f: "gob", hp: 1.5, dmg: 1.3, color: 0x905030, size: 0.44),
            X("flame", "Pit Flamecaller", 10 + up, f: "gob", hp: 0.75, ab: ["mobnuke"], color: 0xF09030),
            X("boss", "Pit-Boss Cinderjaw", 12 + up, f: "gob", hp: 3.4, dmg: 1.4, flees: false, named: true, color: 0xFFD040, size: 0.54),
          ], camps: [["brute", "brute"], ["brute", "brute", "flame"], ["boss", "brute", "flame"]],
          alts: [[], [], [.shaman]]),
        T(up == 0 ? "walk10" : "walk20", up == 0 ? "The Long Way Round" : "The Longer Way Round", "Ranger or Druid, Wizard, and Bard. Marsh oxen in threes: too strong to stand before and too slow to catch a marching song. One of you snares, one burns, one keeps everyone walking.",
          lv: 10 + up, [.druid, .wizard, .bard], open: true, floor: 0x4A6A5A, wall: 0x1F2E33, [
            X("crawler", "Marsh Ox", 10 + up, .animal, hp: 1.4, dmg: 1.7, flees: false, color: 0x6A6040, size: 0.46, speed: 3.3),
            X("boss", "The Bell-Ox", 12 + up, .animal, hp: 3.0, dmg: 1.8, flees: false, immune: [.root], named: true, color: 0x405030, size: 0.58, speed: 3.4),
          ], camps: [["crawler", "crawler"], ["crawler", "crawler", "crawler"], ["boss", "crawler", "crawler"]],
          alts: [[.ranger], [], []]),
    ] }

    // MARK: Trial rewards

    private static func G(_ id: String, _ name: String, _ slot: Slot, _ cls: ClassKind, ac: Double = 0, hp: Double = 0, mana: Double = 0, haste: Double = 0,
                          _ st: [Stat: Int], w: (WeaponKind, Double, Double)? = nil, caster: Bool = false, focus: Focus? = nil) -> LootItem {
        var it = LootItem(id: id, name: name, from: "trial", slot: slot)
        it.ac = ac; it.hp = hp; it.mana = mana; it.haste = haste; it.classes = [cls]; it.caster = caster; it.rare = true; it.focus = focus
        for (k, v) in st { it.stats[k] = v }
        if let w = w { it.weapon = w.0; it.dmg = w.1; it.delay = w.2 }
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

        G("war30", "Stairholder's Tower Shield", .offhand, .warrior, ac: 24, hp: 80, [.sta: 12, .str: 6]),
        G("clr30", "Deep Abbot's Reliquary", .neck, .cleric, hp: 45, mana: 110, [.wis: 14], focus: .castHaste(0.18)),
        G("pal30", "Barrow Emperor's Greaves", .legs, .paladin, ac: 17, hp: 70, [.sta: 10, .wis: 9]),
        G("rng30", "High-Pasture Quiver Strap", .shoulders, .ranger, ac: 11, hp: 45, haste: 0.20, [.dex: 13, .str: 10]),
        G("shd30", "Reeve's Black Cuirass", .chest, .shadowKnight, ac: 20, hp: 75, [.str: 11, .int: 9]),
        G("dru30", "Old Bear's Claw Torc", .neck, .druid, hp: 45, mana: 105, [.wis: 14]),
        G("mnk30", "Deep-Hall Headband", .head, .monk, ac: 11, hp: 50, haste: 0.22, [.agi: 12, .str: 11]),
        G("brd30", "Long-Chorus Bracers", .wrist, .bard, ac: 10, hp: 50, [.cha: 13, .dex: 10, .sta: 7]),
        G("rog30", "Inner Steward's Stiletto", .weapon, .rogue, [.dex: 12, .agi: 9], w: (.pierce, 10, 22)),
        G("shm30", "Giant-Mother's Jawbone", .offhand, .shaman, hp: 60, mana: 95, [.wis: 14, .sta: 10], caster: true),
        G("nec30", "Legion-Binder's Ring", .ring, .necromancer, hp: 65, mana: 95, [.int: 14]),
        G("wiz30", "Eight-Corner Circlet", .head, .wizard, ac: 5, mana: 130, [.int: 17]),
        G("mag30", "Hotter-Fire Bracelet", .wrist, .magician, hp: 50, mana: 95, [.int: 13, .sta: 9]),
        G("enc30", "Champion's Collar", .neck, .enchanter, hp: 45, mana: 95, [.int: 10, .cha: 14], focus: .buffExtend(0.25)),
    ]
}

extension World {
    /// One plain monster in an open field. For the harness: how strong a thing can this class kill alone?
    public static func duel(level: Int, hp: Double = 1, dmg: Double = 1, count: Int = 1) -> Scenario {
        T("duel", "Duel", "", lv: level, [.warrior], open: true, floor: grass, wall: wood,
          [X("boss", "Sparring Partner", level, hp: hp, dmg: dmg, flees: false, color: 0x808080)], camps: [Array(repeating: "boss", count: count)])
    }
}
