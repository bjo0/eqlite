import Foundation

// What there is to watch while Lark sings (to-do 76). Two things are on the stage: the guild hall,
// where she is singing and the guild is about its evening, and above it a picture of the tale, one
// to a stanza. This file is the script for the pictures and the pace of the singing; the drawing is
// in the app (SongScene.swift).
//
// - A picture shows what she is singing, which is not always what happened: when the verse says
//   the warlord grew a foot, he grows.
// - Nobody in the guild is named, so the guild in a picture is whoever is on the roster: "lark" is
//   the bard, and "g0", "g1" and so on are the others in order.
// - The straight song's pictures hold still. Nothing in them hops.

/// One picture of the tale: a place and the figures in it.
public struct TalePicture {
    public enum Place: String, CaseIterable {
        case hill, rain, hall, road, stockade, ferry, orcHall, town, causeway, shrine, court, cinder, ring, forge
    }
    /// What a figure does over the stanza. Times run from 0, the first word, to 1, the end of the refrain.
    public enum Act {
        case move(to: Double, from: Double, until: Double)
        case grow(to: Double, from: Double, until: Double)
        case hop, sway, shine, backwards
        /// Falls over, gets up, comes into the picture or leaves it, at the time given.
        case lie(Double), rise(Double), appear(Double), vanish(Double)
        /// A thing that can be lit: lit at this time, or lit from the start and put out at this time.
        case light(Double), dark(Double)
    }
    public struct Figure {
        public let art: String
        public let color: UInt32
        /// Where it stands, from 0 at the left edge to 1 at the right. Beyond either is out of sight.
        public let x: Double
        public let size: Double
        public let acts: [Act]
    }
    public let place: Place
    public let figures: [Figure]
}

extension Tune {
    /// How long one sung line takes, by the tempo and metre the tune is described with: two bars a
    /// line. This paces the pictures and the words until there is a recording to follow.
    public var lineSeconds: Double {
        switch id {
        case "road": return 4 * 60.0 / 104      // 6/8 at 104: two beats to the bar
        case "tumble": return 4 * 60.0 / 126    // 2/4 at 126
        default: return 4.0                     // 4/4 at 60, one long breath to the line
        }
    }
    /// The silence before the refrain (the patter song leaves a full bar) and the room after it.
    public var holdSeconds: Double { id == "tumble" ? 2 * 60.0 / 126 : 0 }
    public var restSeconds: Double { id == "lamp" ? 2.5 : lineSeconds }
    /// A beat, for whoever is tapping a foot.
    public var beatSeconds: Double { lineSeconds / 4 }
}

extension Song {
    /// The lines of a stanza as sung, the refrain last.
    public func sung(_ i: Int) -> [String] { verses[i] + [refrain(after: i)] }
    /// How long she takes to say something, at a talking pace; nothing takes no time.
    static func saying(_ s: String) -> Double { s.isEmpty ? 0 : max(2.5, Double(s.count) / 17) + 0.8 }
    /// The talk before a stanza and after its refrain, and the whole of a stanza's turn with both.
    public func talkSeconds(_ i: Int) -> Double { Song.saying(said(before: i)) }
    public func tailSeconds(_ i: Int) -> Double { Song.saying(said(after: i)) }
    public func span(_ i: Int) -> Double { talkSeconds(i) + stanzaSeconds + tailSeconds(i) + theTune.restSeconds }
    /// How long a stanza takes to sing, and how long until the next begins.
    public var stanzaSeconds: Double { Double(verses[0].count + 1) * theTune.lineSeconds + theTune.holdSeconds }
    /// Which line is being sung this many seconds into a stanza, the refrain being the last; nil in a silence.
    public func line(at t: Double) -> Int? {
        let n = verses[0].count, l = theTune.lineSeconds
        if t < 0 { return nil }
        if t < Double(n) * l { return Int(t / l) }
        let r = t - Double(n) * l - theTune.holdSeconds
        return r >= 0 && r < l ? n : nil
    }
    public func picture(_ i: Int) -> TalePicture? { SongPictures.of[id].flatMap { i < $0.count ? $0[i] : nil } }
}

public enum SongPictures {
    typealias F = TalePicture.Figure

    // The colours of the people and creatures of the tale.
    static let orc: UInt32 = 0x6A8A3A, krag: UInt32 = 0x9A4A2A, frog: UInt32 = 0x4A8A7A, goblin: UInt32 = 0xB06A30
    static let grey: UInt32 = 0x8A8A90, red: UInt32 = 0xC03020, bone: UInt32 = 0xD8D8C8, brute: UInt32 = 0x8A7A6A
    static let lad: UInt32 = 0xC89858, ferryman: UInt32 = 0x6A7A9A, sister: UInt32 = 0xE8E0D0, smith: UInt32 = 0x8A5A3A

    /// Everything a picture may be drawn with. The app has a drawing for each.
    public static let arts: Set<String> = ["orc", "frog", "goblin", "wolf", "dragon", "giant", "skeleton", "person", "youth",
                                           "stone", "bell", "chest", "idol", "lamp", "banner"]

    static func f(_ art: String, _ x: Double, _ color: UInt32, size: Double = 1, _ acts: TalePicture.Act...) -> F {
        F(art: art, color: color, x: x, size: size, acts: acts)
    }
    /// One of the guild, or a thing: it has its own colour.
    static func f(_ art: String, _ x: Double, _ acts: TalePicture.Act...) -> F { F(art: art, color: 0, x: x, size: 1, acts: acts) }
    static func p(_ place: TalePicture.Place, _ figures: F...) -> TalePicture { TalePicture(place: place, figures: figures) }

    /// A picture for every stanza of every song, in the order of the stanzas.
    public static let of: [String: [TalePicture]] = [
        "lamps": [
            // Up the hill at dusk, and there were ten of them, twenty, a number like that.
            p(.hill, f("lark", 0.06, .move(to: 0.30, from: 0, until: 0.6)), f("g0", 0.14, .move(to: 0.38, from: 0, until: 0.6)),
              f("g1", 0.0, .move(to: 0.22, from: 0, until: 0.6)),
              f("orc", 0.72, orc, .appear(0.3)), f("orc", 0.80, orc, .appear(0.5)), f("orc", 0.88, orc, .appear(0.55)),
              f("orc", 0.96, orc, .appear(0.6)), f("orc", 0.64, orc, .appear(0.65))),
            // A walk and a wait and a scuffle in the rain; so she has put in a dragon again.
            p(.rain, f("g1", 0.16, .sway), f("lark", 0.26, .sway), f("g0", 0.36, .sway),
              f("goblin", 0.6, goblin, .hop, .vanish(0.7)), f("dragon", 0.74, red, size: 2.2, .appear(0.72), .sway)),
            // You can hum, you can whistle, or bang on a cup.
            p(.hall, f("lark", 0.24, .sway), f("g0", 0.52, .hop), f("g1", 0.66, .sway), f("g2", 0.8, .hop)),
            // The road does go dark between here and the ford, and they say that we once kept it lit.
            p(.road, f("lamp", 0.1, .light(0.3)), f("lamp", 0.3, .light(0.45)), f("lamp", 0.5, .light(0.6)),
              f("lamp", 0.7, .light(0.75)), f("lamp", 0.9, .light(0.9)),
              f("g0", -0.04, .move(to: 0.56, from: 0.1, until: 1)), f("lark", -0.12, .move(to: 0.46, from: 0.1, until: 1)),
              f("g1", -0.2, .move(to: 0.36, from: 0.1, until: 1))),
        ],
        "lad": [
            // The gate swung; he thanked us once, and took the hill.
            p(.stockade, f("lark", 0.14), f("g0", 0.26), f("g1", 0.36), f("youth", 0.52, lad, .move(to: 1.1, from: 0.55, until: 1))),
            // He ran through both verses, downhill.
            p(.hill, f("lark", 0.18), f("youth", 0.34, lad, .move(to: 1.1, from: 0.25, until: 0.85))),
            // She had drawn a breath. He looked at her the way they do.
            p(.hill, f("lark", 0.3), f("youth", 0.72, lad, .move(to: 1.1, from: 0.8, until: 1))),
            // The ferryman has got him home.
            p(.ferry, f("lark", 0.1), f("person", 0.68, ferryman), f("youth", 0.2, lad, .move(to: 0.6, from: 0, until: 0.6))),
        ],
        "krag": [
            // Eight feet high, with a wolf at his heel.
            p(.orcHall, f("banner", 0.9, krag, .light(0)), f("orc", 0.68, krag, size: 1.3), f("wolf", 0.82, grey)),
            // As near to the front as was wise; nine feet high to her eyes.
            p(.orcHall, f("lark", 0.1), f("g0", 0.3), f("g1", 0.4),
              f("orc", 0.7, krag, size: 1.3, .grow(to: 1.6, from: 0.5, until: 0.9)), f("wolf", 0.86, grey)),
            // Ten at the first blow, eleven the next, and by twelve he was starting to tire.
            p(.orcHall, f("lark", 0.1), f("g0", 0.36, .hop), f("g1", 0.46, .hop),
              f("orc", 0.72, krag, size: 1.6, .grow(to: 2.5, from: 0, until: 0.6), .sway)),
            // Not such a very big orc; but they pay by the foot for a song in this town.
            p(.town, f("lark", 0.22, .sway), f("chest", 0.36, .light(0.6)),
              f("person", 0.56, ferryman, .hop), f("person", 0.7, smith), f("person", 0.84, sister, .hop)),
        ],
        "frogs": [
            // A choir of frogs, and she went with an open mind, and her pride.
            p(.causeway, f("lark", -0.05, .move(to: 0.22, from: 0, until: 0.7)),
              f("frog", 0.5, frog, .sway), f("frog", 0.62, frog, .sway), f("frog", 0.74, frog, .sway), f("frog", 0.86, frog, .sway)),
            // Their tenor comes in like a gate in the wind; she listened three hours.
            p(.causeway, f("lark", 0.22), f("frog", 0.5, frog, .hop), f("frog", 0.62, frog, .sway), f("frog", 0.74, frog, .sway), f("frog", 0.86, frog, .sway)),
            // She gave them a verse of her own, to be kind, and they thanked her.
            p(.causeway, f("lark", 0.26, .hop), f("frog", 0.5, frog), f("frog", 0.62, frog), f("frog", 0.74, frog), f("frog", 0.86, frog)),
            // And she went back on Thursday, that's all.
            p(.causeway, f("lark", -0.05, .move(to: 0.34, from: 0.5, until: 1)),
              f("frog", 0.5, frog, .sway), f("frog", 0.62, frog, .sway), f("frog", 0.74, frog, .sway), f("frog", 0.86, frog, .sway)),
        ],
        "prompt": [
            // Three stones in the Regent's floor, a hall's length from each to the next.
            p(.court, f("stone", 0.25), f("stone", 0.55), f("stone", 0.85), f("g0", 0.04), f("lark", 0.1), f("g1", 0.16)),
            // They proceeded, with knees very high.
            p(.court, f("stone", 0.25, .light(0.25)), f("stone", 0.55, .light(0.58)), f("stone", 0.85, .light(0.9)),
              f("g0", 0.08, .hop, .move(to: 0.92, from: 0, until: 0.95)), f("lark", 0.0, .hop, .move(to: 0.84, from: 0, until: 0.95)),
              f("g1", -0.08, .hop, .move(to: 0.76, from: 0, until: 0.95))),
            // The vault came ajar; whoever was red in the face, it was pride, and whoever lay down, it was prayer.
            p(.court, f("stone", 0.25, .light(0)), f("stone", 0.55, .light(0)), f("stone", 0.85, .light(0)),
              f("chest", 0.94, .light(0.3)), f("lark", 0.4), f("g0", 0.66, .sway), f("g1", 0.52, .lie(0.75))),
            // How the Lamplighters looked when they went through the court of the dead.
            p(.court, f("g0", 0.26), f("lark", 0.36), f("g1", 0.46), f("skeleton", 0.74, bone, .sway), f("skeleton", 0.88, bone, .sway)),
        ],
        "tide": [
            // Fourteen fewer came to sing.
            p(.causeway, f("frog", 0.3, frog), f("frog", 0.4, frog, .vanish(0.6)), f("frog", 0.5, frog), f("frog", 0.6, frog, .vanish(0.7)),
              f("frog", 0.7, frog), f("frog", 0.8, frog, .vanish(0.8)), f("frog", 0.9, frog)),
            // They stand there side by side and hold the river off the dead.
            p(.causeway, f("frog", 0.3, frog), f("frog", 0.42, frog), f("frog", 0.54, frog), f("frog", 0.66, frog), f("frog", 0.78, frog)),
            // A woman swept the shrine-house step, stood the broom aside, and went to give her voice to them.
            p(.shrine, f("person", 0.26, sister, .move(to: 0.7, from: 0.45, until: 1)), f("frog", 0.82, frog), f("frog", 0.92, frog)),
            // She would ask to stand where one is short.
            p(.causeway, f("lark", 0.1), f("frog", 0.38, frog), f("frog", 0.5, frog), f("frog", 0.74, frog), f("frog", 0.86, frog)),
        ],
        "backwards": [
            // Five idols, and the goblins sing to them there.
            p(.cinder, f("goblin", 0.2, goblin, .sway), f("goblin", 0.32, goblin, .sway),
              f("idol", 0.5, .light(0)), f("idol", 0.61, .light(0)), f("idol", 0.72, .light(0)), f("idol", 0.83, .light(0)), f("idol", 0.94, .light(0))),
            // The hero comes home, then sets out; and the fallen get up.
            p(.hill, f("g0", 0.7, .backwards, .move(to: 0.2, from: 0, until: 0.7)), f("orc", 0.84, orc, .rise(0.55))),
            // A verse of her own, from the top, at full sound; and the idols went quiet, though there were others around.
            p(.cinder, f("lark", 0.14, .hop), f("g0", 0.3, .hop), f("g1", 0.4, .hop),
              f("idol", 0.5, .dark(0.45)), f("idol", 0.61, .dark(0.55)), f("idol", 0.72, .dark(0.65)), f("idol", 0.83, .dark(0.75)), f("idol", 0.94, .dark(0.85))),
            // And it's quiet down there.
            p(.cinder, f("lark", 0.3, .sway), f("idol", 0.5), f("idol", 0.61), f("idol", 0.72), f("idol", 0.83), f("idol", 0.94)),
        ],
        "lit": [
            // Fourteen of them, counted twice, and they stood still.
            p(.hill, f("g1", 0.0, .move(to: 0.2, from: 0, until: 0.4)), f("lark", 0.0, .move(to: 0.3, from: 0, until: 0.4)),
              f("g0", 0.0, .move(to: 0.4, from: 0, until: 0.4)), f("g2", 0.0, .move(to: 0.5, from: 0, until: 0.4))),
            // A woman who told it them plain, and a dragon that was there this time.
            p(.hill, f("g1", 0.1), f("lark", 0.2), f("g0", 0.3), f("person", 0.36, sister, .move(to: 0.58, from: 0.1, until: 0.5)),
              f("dragon", 0.8, grey, size: 2.2, .sway)),
            // A lamp at every step, and they are lit.
            p(.road, f("lamp", 0.06, .light(0.1)), f("lamp", 0.2, .light(0.2)), f("lamp", 0.34, .light(0.3)), f("lamp", 0.48, .light(0.4)),
              f("lamp", 0.62, .light(0.5)), f("lamp", 0.76, .light(0.6)), f("lamp", 0.9, .light(0.7)),
              f("g0", -0.04, .move(to: 0.56, from: 0.1, until: 1)), f("lark", -0.12, .move(to: 0.46, from: 0.1, until: 1)),
              f("g1", -0.2, .move(to: 0.36, from: 0.1, until: 1))),
        ],
        "fewer": [
            // And we won. It's a very short word.
            p(.hill, f("g1", 0.14, .hop), f("lark", 0.06), f("g0", 0.3, .hop), f("g2", 0.42, .hop),
              f("dragon", 0.76, grey, size: 2.2, .vanish(0.75))),
            // A blow, and a blow, and a cheer.
            p(.hill, f("lark", 0.1), f("g1", 0.3, .hop), f("g0", 0.44, .hop), f("g2", 0.58, .hop)),
            // The lamp from the door is on a shelf, and she sings the line by herself.
            p(.hall, f("lark", 0.5, .sway), f("lamp", 0.24, .dark(0))),
        ],
        "her": [
            // A sword at the front and a prayer at the back, and the one in the middle with the lute.
            p(.road, f("g1", 0.2), f("lark", 0.46, .hop), f("g0", 0.72)),
            // A wizard sits down, a healer stops for a drink, and the song goes on.
            p(.hill, f("g0", 0.28, .lie(0.2)), f("g1", 0.48, .lie(0.45)), f("lark", 0.72, .hop)),
            // Who's sweet on the smith by the gate, and who is watching.
            p(.town, f("person", 0.8, smith), f("g0", 0.2, .move(to: 0.66, from: 0.1, until: 0.5)), f("lark", 0.08, .appear(0.5))),
            // Tall and at the front, in the songs; then behind everyone, by the way out.
            p(.hill, f("g0", 0.42), f("g1", 0.32), f("orc", 0.86, orc),
              f("lark", 0.62, .grow(to: 1.7, from: 0, until: 0.4), .move(to: 0.1, from: 0.5, until: 0.8))),
            // A room and a chair, when the song stops.
            p(.hall, f("lark", 0.5, .sway), f("lamp", 0.24, .dark(0.38))),
            // She came up the road with a tune; the lamp is lit, and they are at the door.
            p(.road, f("lark", 0.0, .move(to: 0.42, from: 0, until: 0.4)), f("lamp", 0.7, .light(0.5)),
              f("g0", 0.8, .appear(0.55)), f("g1", 0.9, .appear(0.65)), f("g2", 0.6, .appear(0.75))),
        ],
        "considering": [
            // To find out what the brute could do. It showed us.
            p(.ring, f("bell", 0.08, .light(0.05)), f("g0", 0.34, .lie(0.72)), f("g1", 0.44, .lie(0.76)), f("g2", 0.54, .lie(0.8)),
              f("giant", 0.78, brute, size: 1.7, .hop)),
            // A brisk and punctual defeat.
            p(.ring, f("bell", 0.08, .light(0)), f("g0", 0.06, .move(to: 0.5, from: 0, until: 0.3), .lie(0.42)),
              f("g1", 0.0, .move(to: 0.4, from: 0, until: 0.3), .lie(0.46)), f("g2", -0.06, .move(to: 0.3, from: 0, until: 0.3), .lie(0.5)),
              f("giant", 0.78, brute, size: 1.7)),
            // She checked the floor. They left it as it was before.
            p(.ring, f("bell", 0.08), f("lark", 0.2), f("g0", 0.36, .lie(0)), f("g1", 0.48, .lie(0)), f("g2", 0.6, .lie(0)),
              f("giant", 0.76, brute, size: 1.7, .move(to: 1.2, from: 0.3, until: 0.9))),
            // Our side stood firm, the way it should, then lay as firmly as it stood.
            p(.ring, f("bell", 0.08, .light(0)), f("g0", 0.34, .lie(0.75)), f("g1", 0.44, .lie(0.75)), f("g2", 0.54, .lie(0.75)),
              f("giant", 0.78, brute, size: 1.7)),
            // A fight's not lost until it's sung; we won it, in a quiet way.
            p(.ring, f("bell", 0.08), f("lark", 0.18, .hop), f("g0", 0.36, .lie(0)), f("g1", 0.48, .lie(0)), f("g2", 0.6, .lie(0)),
              f("giant", 0.8, brute, size: 1.7, .sway)),
            // We learned it at the source: lying down, and listening.
            p(.ring, f("bell", 0.08), f("g0", 0.3, .lie(0)), f("g1", 0.42, .lie(0)), f("g2", 0.54, .lie(0)),
              f("giant", 0.78, brute, size: 1.7, .hop)),
        ],
        "sang": [
            // The smiths have made a thing of steel; it goes to one who stayed at home.
            p(.forge, f("lark", 0.12), f("person", 0.42, smith, .hop), f("chest", 0.76, .light(0.6))),
            // We fought for it. She kept the beat.
            p(.hill, f("lark", 0.14, .hop), f("g0", 0.46, .hop), f("g1", 0.56, .hop), f("orc", 0.76, orc, .lie(0.65))),
            // A string that's fit to twang. They gave the smith a second shift.
            p(.forge, f("lark", 0.14, .sway), f("person", 0.42, smith, .hop), f("person", 0.6, smith, .appear(0.6), .hop)),
            // They wore it home. It caught the light.
            p(.road, f("lamp", 0.2, .light(0)), f("lamp", 0.5, .light(0)), f("lamp", 0.8, .light(0)),
              f("g0", 0.2, .shine, .move(to: 0.74, from: 0, until: 1)), f("lark", 0.02, .move(to: 0.5, from: 0.1, until: 1))),
        ],
    ]

    /// Stanzas with no picture, or a picture that cannot be drawn or timed. Empty when all is well.
    public static func problems() -> [String] {
        var bad: [String] = []
        for s in Songbook.songs {
            guard let ps = of[s.id] else { bad.append("\(s.title): no pictures"); continue }
            if ps.count != s.verses.count { bad.append("\(s.title): \(ps.count) pictures for \(s.verses.count) stanzas") }
            for (n, pic) in ps.enumerated() {
                let at = "\(s.title), picture \(n + 1)"
                if pic.figures.isEmpty { bad.append("\(at): nobody in it") }
                for g in pic.figures {
                    let guild = g.art == "lark" || (g.art.hasPrefix("g") && Int(g.art.dropFirst()) != nil)
                    if !guild && !arts.contains(g.art) { bad.append("\(at): nothing is drawn for '\(g.art)'") }
                    for a in g.acts {
                        switch a {
                        case .move(_, let a, let b), .grow(_, let a, let b):
                            if !(0 <= a && a < b && b <= 1) { bad.append("\(at): \(g.art) moves from \(a) until \(b)") }
                        case .lie(let t), .rise(let t), .appear(let t), .vanish(let t), .light(let t), .dark(let t):
                            if !(0...1).contains(t) { bad.append("\(at): \(g.art) at time \(t)") }
                        case .hop:
                            if s.straight { bad.append("\(at): \(g.art) hops, and this is the straight song") }
                        case .sway, .shine, .backwards: break
                        }
                    }
                }
            }
            if s.line(at: s.stanzaSeconds - 0.01) != s.verses[0].count { bad.append("\(s.title): the refrain is not the last thing sung") }
        }
        return bad
    }
}
