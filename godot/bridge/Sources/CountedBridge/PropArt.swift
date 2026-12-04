import Foundation
import GameCore

/// The things you can use in a zone, drawn the same way as the sprites: a text grid each, in the
/// palette described in Sprites.swift. The letter c is the part that lights up when the thing is set.
enum PropArt {
    static let lever = [
        "................", "................", ".........cc.....", ".........cc.....", "........b.......", "........b.......",
        ".......b........", ".......b........", "......b.........", "....nmmmmmmn....", "...nmmmmmmmmn...", "...nnnnnnnnnn...",
    ]
    static let stone = [
        "................", ".....mmmmmm.....", "....mmmmmmmn....", "...mmmccmmmmn...", "...mmcmmcmmmn...", "...mmcmmcmmmn...",
        "...mmmccmmmmn...", "...mmmmcmmmmn...", "...mmmccmmmmn...", "...mmcmmmmmmn...", "...mmmmmmmmnn...", "...mmmmmmmmnn...",
        "..nnnnnnnnnnnn..",
    ]
    static let brazier = [
        "................", ".......c........", "......ccc.......", "......cccc......", ".....ccccc......", ".....cccccc.....",
        "....nccccccn....", "....nmmmmmmn....", ".....nmmmmn.....", "......nmmn......", ".......nn.......", "......n..n......",
        ".....n....n.....", "....nn....nn....",
    ]
    static let bell = [
        "................", "...bbbbbbbbbb...", "...b...yy...b...", "...b..yyyy..b...", "...b.yyyyyy.b...", "...b.yyyyyy.b...",
        "...b.yyyyyy.b...", "...byyyyyyyyb...", "...b...cc...b...", "...b........b...", "...b........b...", "...b........b...",
        "..bbb......bbb..",
    ]
    static let banner = [
        "................", "...t............", "...tcccccccc....", "...tcccccccc....", "...tcccyyccc....", "...tccyyyycc....",
        "...tcccyyccc....", "...tcccccccc....", "...tcc.cc.cc....", "...t............", "...t............", "...t............",
        "...t............", "..ttt...........",
    ]
    static let idol = [
        "................", "......mmmm......", ".....mmmmmm.....", ".....mcmmcm.....", ".....mmmmmm.....", "......mnnm......",
        "....mmmmmmmm....", "...mmmmmmmmmm...", "...mm.mmmm.mm...", "...mm.mmmm.mm...", "......mmmm......", ".....mmmmmm.....",
        "....nnnnnnnn....", "...nnnnnnnnnn...",
    ]
    static let candle = [
        "................", "................", "................", ".......c........", "......ccc.......", "......ccc.......",
        ".......k........", "......www.......", "......www.......", "......www.......", "......www.......", "......www.......",
        ".....nmmmn......", "....nnnnnnn.....",
    ]
    static let plate = [
        "................", "................", "................", "..nnnnnnnnnnnn..", "..nmmmmmmmmmmn..", "..nmmmmmmmmmmn..",
        "..nmmmccccmmmn..", "..nmmmccccmmmn..", "..nmmmccccmmmn..", "..nmmmccccmmmn..", "..nmmmmmmmmmmn..", "..nmmmmmmmmmmn..",
        "..nnnnnnnnnnnn..",
    ]
    static let chest = [
        "................", "................", "................", "...bbbbbbbbbb...", "..bttttttttttb..", "..bttttttttttb..",
        "..byyyyyyyyyyb..", "..bbbbbyybbbbb..", "..bttttyyttttb..", "..bttttttttttb..", "..bttttttttttb..", "..bttttttttttb..",
        "..bbbbbbbbbbbb..",
    ]
    static let sign = [
        "................", "................", "..tttttttttttt..", "..tkkkktkkkkkt..", "..tttttttttttt..", "..tkkkkkktkkkt..",
        "..tttttttttttt..", "..tkkktkkkkttt..", "..tttttttttttt..", ".......bb.......", ".......bb.......", ".......bb.......",
        ".......bb.......", "......bbbb......",
    ]
    static let bars = [
        "nnnnnnnnnnnnnnnn", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n",
        "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n", "n..n..n..n..n..n",
        "n..n..n..n..n..n", "n..n..n..n..n..n", "nnnnnnnnnnnnnnnn",
    ]

    private static var cache: [String: Pixels] = [:]

    /// The people met out in the world who are not human, drawn as their own kind in their own colour.
    static let personArt: [String: [String]] = ["oolu": Sprites.frog, "nix": Sprites.goblin]

    static func pixels(_ k: PropKind, lit: Bool, talk: String? = nil) -> (key: String, pixels: Pixels) {
        if k == .person, let id = talk, let art = personArt[id] {
            let key = "person-\(id)"
            if let t = cache[key] { return (key, t) }
            let t = Sprites.image(Sprites.grid(art), color: Story.npc[id]?.color ?? 0x4A8A7A, skin: 0xE8B88A)
            cache[key] = t
            return (key, t)
        }
        let key = "\(k.rawValue)-\(lit)"
        if let t = cache[key] { return (key, t) }
        var g: Sprites.Grid
        var color: UInt32 = lit ? 0xFFB030 : 0x5A544C
        switch k {
        case .lever: g = Sprites.grid(lever)
        case .stone: g = Sprites.grid(stone)
        case .brazier: g = Sprites.grid(brazier)
        case .bell: g = Sprites.grid(bell)
        case .banner: g = Sprites.grid(banner); if !lit { color = 0x7A4A4A }
        case .idol: g = Sprites.grid(idol)
        case .candle: g = Sprites.grid(candle)
        case .plate: g = Sprites.grid(plate)
        case .chest: g = Sprites.grid(chest)
        case .sign: g = Sprites.grid(sign)
        case .person: g = Sprites.grid(Sprites.robe); color = 0x4A8A7A
        case .cage: g = Sprites.grid(Sprites.robe); Sprites.stamp(&g, bars, x: 0, y: 0); color = 0x4A8A7A
        case .door: g = Sprites.grid([])
        }
        let t = Sprites.image(g, color: color, skin: 0xE8B88A)
        cache[key] = t
        return (key, t)
    }
}
