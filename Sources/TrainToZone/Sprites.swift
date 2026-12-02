import AppKit
import GameCore
import SpriteKit

/// Pixel-art sprites drawn from the text grids below and tinted per class or monster.
/// No image files: change a grid, rebuild, and the sprite changes.
///
/// Palette: c main color · d darker shade of it · s skin · k black · w white · e red (eyes)
///          m metal · b brown · y gold · . transparent
/// Sprites face left; the scene mirrors them when moving right.
enum Sprites {
    static let size = 12

    static let fighter = [
        "....mmmm....",
        "...mmmmmm...",
        "...mssssm...",
        "...skssks...",
        "....ssss....",
        ".m..cccc....",
        ".m.cccccc...",
        "mmmsccccdds.",
        ".b..ccccdd..",
        "....dd.dd...",
        "....dd.dd...",
        "....kk.kk...",
    ]
    static let caster = [
        ".....cc.....",
        "....cccc....",
        "..cccccccc..",
        "y..skssks...",
        "b...ssss....",
        "b..cccccc...",
        "bs.ccccccs..",
        "b..cccccc...",
        "b..cccccc...",
        "b.cccccccc..",
        "b.cccccccc..",
        "..dddddddd..",
    ]
    static let light = [
        "............",
        "....cccc....",
        "...cssssc...",
        "...skssks...",
        "....ssss....",
        "...cccccc...",
        "..sccccccs..",
        "..s.cccc.s..",
        "....bbbb....",
        "....dddd....",
        "...dd..dd...",
        "...kk..kk...",
    ]
    static let brute = [
        "............",
        "...cccccc...",
        "..cccccccc..",
        "..cecccecc..",
        "..cwccccwc..",
        "...cccccc...",
        ".ccbbbbbbcc.",
        ".c.bbbbbb.c.",
        ".c.bbbbbb.c.",
        "...bb..bb...",
        "...cc..cc...",
        "..kkk..kkk..",
    ]
    static let beast = [
        "............",
        "............",
        ".c.c........",
        ".cccc......c",
        "cceccccccccc",
        "wccccccccccd",
        ".cccccccccc.",
        "..cccccccc..",
        "..c.c...c.c.",
        "..c.c...c.c.",
        "..k.k...k.k.",
        "............",
    ]
    static let undead = [
        "....cccc....",
        "...cccccc...",
        "...ckcckc...",
        "...cccccc...",
        "....ckkc....",
        ".....cc.....",
        "..cccccccc..",
        "..c.ckkc.c..",
        "..c.cccc.c..",
        "....ckkc....",
        "....c..c....",
        "...cc..cc...",
    ]
    static let dragon = [
        ".....cc.....",
        "....cccc....",
        "....ecce....",
        "d...cccc...d",
        "dd.cccccc.dd",
        "dddccyyccddd",
        "dddccyyccddd",
        "dd.cccccc.dd",
        "d...cccc...d",
        ".....cc.....",
        ".....cc.....",
        "......c.....",
    ]
    static let wisp = [
        "............",
        ".....y......",
        "....yy......",
        "....ycy.....",
        "...yccy.y...",
        "...ycccyy...",
        "..yccwccy...",
        "..ycwwwcy...",
        "..ycwwwcy...",
        "...ycwcy....",
        "....yyy.....",
        "............",
    ]

    private static var cache: [String: SKTexture] = [:]

    static func skin(_ r: Race?) -> UInt32 {
        switch r {
        case .ogre: return 0xB8A070
        case .troll: return 0x6F9A5A
        case .saurian: return 0x5FA070
        case .darkElf: return 0x7080B0
        case .barbarian, .dwarf: return 0xD8A078
        case .lorekin: return 0x8A5A3C
        default: return 0xE8B88A
        }
    }

    static func texture(for a: Actor) -> SKTexture {
        let art: [String]
        let name: String
        var skinTone: UInt32 = 0xE8B88A
        if let c = a.character {
            let i = c.cls.info
            if i.mpl >= 10 { art = caster; name = "caster" }
            else if i.armor <= .leather { art = light; name = "light" }
            else { art = fighter; name = "fighter" }
            skinTone = skin(c.race)
        } else {
            let pet = a.name.contains("skeleton") ? MobKind.undead : a.name.contains("wolf") ? .animal : .humanoid
            switch a.kind ?? pet {
            case .animal: art = beast; name = "beast"
            case .undead: art = undead; name = "undead"
            case .dragon: art = dragon; name = "dragon"
            case .summoned: art = wisp; name = "wisp"
            case .humanoid, .giant: art = brute; name = "brute"
            }
        }
        let key = "\(name)-\(a.color)-\(skinTone)"
        if let t = cache[key] { return t }
        let t = make(art, color: a.color, skin: skinTone)
        cache[key] = t
        return t
    }

    static func make(_ rows: [String], color: UInt32, skin: UInt32) -> SKTexture {
        let n = size + 2      // one pixel of margin for the outline
        let base = nsColor(color)
        let dark = NSColor(srgbRed: base.redComponent * 0.6, green: base.greenComponent * 0.6, blue: base.blueComponent * 0.6, alpha: 1)
        let palette: [Swift.Character: NSColor] = [
            "c": base, "d": dark, "s": nsColor(skin), "k": NSColor(white: 0.08, alpha: 1), "w": .white,
            "e": nsColor(0xE02020), "m": nsColor(0xC0C8D0), "b": nsColor(0x6B4A2B), "y": nsColor(0xFFD84A),
        ]
        var grid = [[Swift.Character]](repeating: [Swift.Character](repeating: ".", count: n), count: n)
        for (y, row) in rows.prefix(size).enumerated() {
            for (x, ch) in row.prefix(size).enumerated() { grid[y + 1][x + 1] = ch }
        }
        let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let outline = NSColor(white: 0, alpha: 0.85).cgColor
        for y in 0..<n {
            for x in 0..<n {
                let rect = CGRect(x: x, y: n - 1 - y, width: 1, height: 1)
                if let col = palette[grid[y][x]] {
                    ctx.setFillColor(col.cgColor); ctx.fill(rect)
                } else {
                    // Empty pixel touching a filled one becomes outline, so sprites read on any floor.
                    let near = [(0, 1), (0, -1), (1, 0), (-1, 0)].contains { dx, dy in
                        let xx = x + dx, yy = y + dy
                        return xx >= 0 && yy >= 0 && xx < n && yy < n && grid[yy][xx] != "."
                    }
                    if near { ctx.setFillColor(outline); ctx.fill(rect) }
                }
            }
        }
        let t = SKTexture(cgImage: ctx.makeImage()!)
        t.filteringMode = .nearest
        return t
    }
}
