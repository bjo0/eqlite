import AppKit
import GameCore
import SpriteKit

/// Pixel-art sprites drawn from the text grids below and tinted per class or monster.
/// No image files: change a grid, rebuild, and the sprite changes.
///
/// Palette: c main color · d darker shade · h lighter shade · s skin · k black · w white
///          e red · m metal · n dark metal · b brown · t tan wood · y gold · g leaf green
///          . transparent
/// Party sprites are assembled from a body, a hat, a weapon (left hand) and an optional shield.
/// Sprites face left; the scene mirrors them when moving right.
enum Sprites {
    static let size = 16

    // MARK: Party bodies

    static let plate = [
        "................",
        "......mmmm......",
        ".....mmmmmm.....",
        ".....mnssnm.....",
        ".....mksskm.....",
        "......ssss......",
        "....hccccccd....",
        "...mhccccccdm...",
        "...mcccyyccdm...",
        "...s.ccccdd.s...",
        "....nccccddn....",
        ".....cc..dd.....",
        ".....cc..dd.....",
        ".....mm..mm.....",
        ".....nn..nn.....",
        "................",
    ]
    static let chain = [
        "................",
        "......cccc......",
        ".....cccccc.....",
        ".....cssssc.....",
        ".....skssks.....",
        "......ssss......",
        "....hccccccd....",
        "...shccccccds...",
        "...s.cbbbbd.s...",
        ".....cccccd.....",
        ".....nn..nn.....",
        ".....nn..nn.....",
        ".....nn..nn.....",
        ".....bb..bb.....",
        ".....bb..bb.....",
        "................",
    ]
    static let leather = [
        "................",
        "......bbbb......",
        ".....bbbbbb.....",
        ".....bssssb.....",
        ".....skssks.....",
        "......ssss......",
        "....sccccccs....",
        "...ss.cccc.ss...",
        "...s..cyyc..s...",
        "......cccc......",
        "......dddd......",
        ".....dd..dd.....",
        ".....dd..dd.....",
        ".....ss..ss.....",
        "................",
        "................",
    ]
    static let robe = [
        "................",
        "......bbbb......",
        ".....bbbbbb.....",
        ".....ssssss.....",
        ".....skssks.....",
        "......ssss......",
        ".....hccccd.....",
        "....hccccccd....",
        "...shccyyccds...",
        "....hccccccd....",
        "....hccccccd....",
        "....hccccccd....",
        "...hccccccccd...",
        "...hccccccccd...",
        "...dddddddddd...",
        "................",
    ]

    // MARK: Hats (rows 0-2, drawn over the head)

    static let pointy = [".......cc.......", "......cccc......", "....cccyyccc...."]
    static let whiteHood = ["................", "......wwww......", ".....wwwwww....."]
    static let darkHood = ["................", ".....dddddd.....", "....dddddddd...."]
    static let leaves = ["................", "....g.bbbb.g....", "....ggbbbbgg...."]
    static let feathers = [".....e..y..e....", ".....e.yy.e.....", ".....bbbbbb....."]
    static let turban = ["................", "......cccc......", ".....cyyyyc....."]
    static let headband = ["................", "......bbbb......", "....eeeeeee....."]
    static let plume = ["........ee......", "......mmee......", ".....mmmmmm....."]

    // MARK: Weapons (4 wide, drawn at column 0, row 2)

    static let sword = ["..m.", "..m.", "..m.", "..m.", "..m.", "..m.", ".yyy", "..b."]
    static let greatsword = ["..m.", ".mm.", ".mm.", ".mm.", ".mm.", ".mm.", ".mm.", "nnnn", "..b.", "..b."]
    static let mace = [".mm.", "mmmm", ".mm.", "..b.", "..b.", "..b.", "..b.", "..b."]
    static let staff = ["..y.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t."]
    static let leafStaff = [".gg.", ".gt.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t.", "..t."]
    static let skullStaff = [".ww.", ".kw.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b."]
    static let totem = [".ee.", "yeey", ".bb.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b.", "..b."]
    static let bow = ["..t.", ".t.w", "t..w", "t..w", "t..w", "t..w", ".t.w", "..t."]
    static let dagger = ["....", "....", "....", "....", "..m.", "..m.", ".bbb", "..b."]
    static let lute = ["....", "..b.", "..b.", "..b.", ".ttt", "tttt", "tktt", ".tt."]
    static let orb = ["....", "....", "....", "....", ".yy.", "ywwy", ".yy."]

    static let shield = ["mmmm", "mccm", "mycm", "mccm", ".mm."]

    // MARK: Monsters

    static let orc = [
        "................",
        ".....cccccc.....",
        "....cccccccc....",
        "....ckkcckkc....",
        "....ceccccec..m.",
        "....cwccccwd.mmm",
        ".....cddddc..mmm",
        "...nnbbbbbbnn.b.",
        "..cc.bbbbbb.ccb.",
        "..cc.bbybbb.ccb.",
        "..c..bbbbbb...b.",
        ".....bb..bb.....",
        ".....cc..cc.....",
        ".....cc..cc.....",
        "....kkk..kkk....",
        "................",
    ]
    static let frog = [
        "................",
        "....ww....ww....",
        "...wkkw..wkkw...",
        "...cccccccccc...",
        "..cccccccccccc..",
        "..cddddddddddc..",
        "...cccccccccc...",
        "....chhhhhhc....",
        "..cccchhhhcccc..",
        "..c..chhhhc..c..",
        "..c..chhhhc..c..",
        ".....cc..cc.....",
        "....ccc..ccc....",
        "...cccc..cccc...",
        "................",
        "................",
    ]
    static let goblin = [
        "................",
        "................",
        "................",
        ".cc...cccc...cc.",
        ".ccc.cccccc.ccc.",
        "..cccceccecccc..",
        ".....cccccc.....",
        "......cwwc......",
        ".....bbbbbb.....",
        "....cbbbbbbc....",
        "....c.bbbb.c....",
        "......b..b......",
        "......c..c......",
        ".....kk..kk.....",
        "................",
        "................",
    ]
    static let wolf = [
        "................",
        "................",
        "................",
        "................",
        "..c.c...........",
        "..ccc.........c.",
        ".ccccc.......cc.",
        "cceccccccccccc..",
        "wcccchhhhhhccc..",
        ".cccccccccccc...",
        "...ccdccccdcc...",
        "...cc.d...cc.d..",
        "...cc.d...cc.d..",
        "...kk.k...kk.k..",
        "................",
        "................",
    ]
    static let bear = [
        "................",
        "................",
        "................",
        "..cc..cc........",
        "..cccccc........",
        ".ccccccccccccc..",
        ".ckcccccccccccc.",
        "kcccccccccccccc.",
        ".ccccccccccccccc",
        "..cccccccccccccc",
        "..ccccccccccccc.",
        "..ccc.dd..ccc.dd",
        "..ccc.dd..ccc.dd",
        "..kkk.kk..kkk.kk",
        "................",
        "................",
    ]
    static let snake = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "...cc...........",
        "..ckcc..........",
        "e.cccc....ccc...",
        ".e..ccc..cchcc..",
        "....chcccch..cc.",
        ".....cccc.....cc",
        "...............c",
        "................",
        "................",
        "................",
    ]
    static let beetle = [
        "................",
        "................",
        "................",
        "...k........k...",
        "....k......k....",
        ".....kkkkkk.....",
        "....kccddcck....",
        ".kkkchccdccckkk.",
        "....chccdccc....",
        ".kkkchccdccckkk.",
        "....chccdccc....",
        ".kkkkccddcckkkk.",
        ".....kkkkkk.....",
        "................",
        "................",
        "................",
    ]
    static let leech = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".....cccccc.....",
        "...cchhcccccc...",
        "..cchccccccccc..",
        ".eccccccccccccc.",
        ".ecccccccccccdd.",
        "..ddddddddddd...",
        "................",
        "................",
        "................",
    ]
    static let skeleton = [
        "................",
        "......cccc......",
        ".....cccccc.....",
        ".....ckcckc.....",
        ".....cccccc.....",
        "......ckkc......",
        ".......cc.......",
        "....cccccccc....",
        "...c.ckcckc.c...",
        "...c.cccccc.c...",
        "...c..ckkc..c...",
        "......cccc......",
        ".....cc..cc.....",
        ".....c....c.....",
        "....cc....cc....",
        "................",
    ]
    static let ghoul = [
        "................",
        "................",
        "......cccc......",
        ".....cccccc.....",
        ".....ceccec.....",
        ".....cckkcc.....",
        "....dccccccd....",
        "...ccdccccdcc...",
        "..cc.dccccd.cc..",
        "..c..dccccd..c..",
        ".www.dccccd.www.",
        ".....cc..cc.....",
        ".....cc..cc.....",
        "....ccc..ccc....",
        "................",
        "................",
    ]
    static let shade = [
        "................",
        "................",
        "......cccc......",
        ".....cccccc.....",
        "....cckcckcc....",
        "....cckcckcc....",
        "....cccccccc....",
        "...cccckkcccc...",
        "...cccccccccc...",
        "..cccccccccccc..",
        "..cccccccccccc..",
        "..ccdccccccdcc..",
        "..cd.dcccd.dcc..",
        "..d...dcd...dc..",
        ".......d......d.",
        "................",
    ]
    static let giant = [
        ".....bbbbbb.....",
        "....bbbbbbbb....",
        "....bssssssb....",
        "....ssksskss....",
        "....sbbbbbbs....",
        ".....bbbbbb.....",
        "..cccccbbccccc..",
        ".cccccccccccccc.",
        ".ss.cccccccc.ss.",
        ".ss.ccyyyycc.ss.",
        ".ss.cccccccc.ss.",
        "....dddddddd....",
        "....ddd..ddd....",
        "....ddd..ddd....",
        "...bbbb..bbbb...",
        "................",
    ]
    static let dragon = [
        ".......cc.......",
        "......cccc......",
        "......ecce......",
        "......cccc......",
        "d......cc......d",
        "dd...cccccc...dd",
        "ddd.cccyyccc.ddd",
        "ddddccyyyyccdddd",
        "ddddccyyyyccdddd",
        "ddd.cccyyccc.ddd",
        "dd...cccccc...dd",
        "d.....cccc.....d",
        ".......cc.......",
        ".......cc.......",
        "........cc......",
        ".........c......",
    ]
    static let wisp = [
        "................",
        ".......y........",
        "......yy........",
        "......yyy.......",
        ".....yycy..y....",
        ".....yccyy.y....",
        "....yycccyyy....",
        "....ycccccyy....",
        "...yyccwcccy....",
        "...ycccwwccy....",
        "...yccwwwccy....",
        "...yycwwwcyy....",
        "....yycwcyy.....",
        ".....yyyyy......",
        "................",
        "................",
    ]

    /// Which drawing each monster template uses. Anything not listed falls back on its kind.
    static let monsterArt: [String: [String]] = {
        var d: [String: [String]] = [:]
        for k in ["pawn", "grunt", "rukk", "legion", "cent", "oshm", "vorg", "ocent", "oleg", "oshm2", "oguard", "krag", "wguard", "zealot"] { d[k] = orc }
        for k in ["forager", "fwar", "mystic", "sentinel", "oorb", "knight", "arcanist", "elder", "cguard", "uggul"] { d[k] = frog }
        for k in ["gob", "flame", "witch", "brute", "skrit"] { d[k] = goblin }
        for k in ["wolf", "gwolf", "hound"] { d[k] = wolf }
        for k in ["skel", "bknight"] { d[k] = skeleton }
        for k in ["ghoul", "lord"] { d[k] = ghoul }
        for k in ["giant", "smelter", "brann"] { d[k] = giant }
        for k in ["drake", "vaskyr"] { d[k] = dragon }
        for k in ["thrall", "rguard", "acolyte", "bguard", "bpriest"] { d[k] = orc }
        for k in ["swarder", "shexer", "sfang", "ushael", "tender"] { d[k] = frog }
        for k in ["rwolf"] { d[k] = wolf }
        for k in ["risen"] { d[k] = skeleton }
        for k in ["bloat"] { d[k] = ghoul }
        for k in ["fgiant", "rimecaller", "hrothmar", "icegolem", "keeper"] { d[k] = giant }
        for k in ["rdrake", "ysmere", "mdrake", "morkaleth", "bdrake", "sevrane", "cindrel", "hoarfel", "vennath", "orrowyn", "skywarder", "wyrmling", "athravane"] { d[k] = dragon }
        d["mammoth"] = bear; d["croc"] = beetle; d["gspider"] = beetle; d["weaver"] = beetle; d["wraith"] = shade; d["lich"] = shade
        d["bear"] = bear; d["snake"] = snake; d["beetle"] = beetle; d["crawler"] = beetle
        d["leech"] = leech; d["shade"] = shade; d["sprite"] = wisp
        return d
    }()

    // MARK: Assembly

    typealias Grid = [[Swift.Character]]

    static func grid(_ rows: [String]) -> Grid {
        var g = Grid(repeating: [Swift.Character](repeating: ".", count: size), count: size)
        for (y, row) in rows.prefix(size).enumerated() {
            for (x, ch) in row.prefix(size).enumerated() { g[y][x] = ch }
        }
        return g
    }

    static func stamp(_ g: inout Grid, _ rows: [String], x: Int, y: Int) {
        for (dy, row) in rows.enumerated() {
            for (dx, ch) in row.enumerated() where ch != "." {
                let xx = x + dx, yy = y + dy
                if xx >= 0 && yy >= 0 && xx < size && yy < size { g[yy][xx] = ch }
            }
        }
    }

    static func partyGrid(_ c: ClassKind) -> Grid {
        let body: [String], hat: [String]?, weapon: [String]?, hasShield: Bool
        switch c {
        case .warrior: (body, hat, weapon, hasShield) = (plate, nil, sword, true)
        case .paladin: (body, hat, weapon, hasShield) = (plate, plume, mace, true)
        case .shadowKnight: (body, hat, weapon, hasShield) = (plate, nil, greatsword, false)
        case .cleric: (body, hat, weapon, hasShield) = (robe, whiteHood, mace, true)
        case .bard: (body, hat, weapon, hasShield) = (chain, plume, lute, false)
        case .ranger: (body, hat, weapon, hasShield) = (chain, nil, bow, false)
        case .rogue: (body, hat, weapon, hasShield) = (chain, darkHood, dagger, false)
        case .monk: (body, hat, weapon, hasShield) = (leather, headband, nil, false)
        case .druid: (body, hat, weapon, hasShield) = (robe, leaves, leafStaff, false)
        case .shaman: (body, hat, weapon, hasShield) = (robe, feathers, totem, false)
        case .necromancer: (body, hat, weapon, hasShield) = (robe, darkHood, skullStaff, false)
        case .wizard: (body, hat, weapon, hasShield) = (robe, pointy, staff, false)
        case .magician: (body, hat, weapon, hasShield) = (robe, turban, orb, false)
        case .enchanter: (body, hat, weapon, hasShield) = (robe, pointy, orb, false)
        }
        var g = grid(body)
        if let h = hat { stamp(&g, h, x: 0, y: 0) }
        if let w = weapon { stamp(&g, w, x: 0, y: 2) }
        if hasShield { stamp(&g, shield, x: 12, y: 6) }
        return g
    }

    private static var cache: [String: [SKTexture]] = [:]

    /// Three frames: standing, and a step with each foot.
    static func textures(for a: Actor) -> [SKTexture] {
        let skinTone: UInt32 = 0xE8B88A
        let key: String
        let build: () -> Grid
        if let c = a.character {
            key = "class-\(c.cls.rawValue)"
            build = { partyGrid(c.cls) }
        } else if let t = a.tmpl {
            // Trial monsters are keyed "x.<art>": they borrow a sprite without borrowing a loot table.
            let art = monsterArt[t.key] ?? monsterArt[String(t.key.split(separator: ".").last ?? "")] ?? fallback(t.kind)
            // Monster casters carry a staff so you can pick out the healer at a glance.
            let casts = t.kind == .humanoid && !t.abilities.isEmpty && !t.named
            key = "mob-\(t.key)-\(a.color)-\(casts)"
            build = {
                var g = grid(art)
                if casts { stamp(&g, staff, x: 0, y: 2) }
                return g
            }
        } else {
            let art = a.name.contains("skeleton") ? skeleton : a.name.contains("wolf") ? wolf : giant
            key = "pet-\(a.name.hashValue)-\(a.color)"
            build = { grid(art) }
        }
        if let t = cache[key] { return t }
        let g = build()
        let t = (0..<3).map { make(stride(g, $0), color: a.color, skin: skinTone) }
        cache[key] = t
        return t
    }

    /// A step, worked out from the standing sprite: the feet on one side lift a pixel. On two legs
    /// that is a walk, on four a trot, and on a robe the hem swings.
    static func stride(_ g: Grid, _ frame: Int) -> Grid {
        guard frame > 0 else { return g }
        var out = g
        let cols = frame == 1 ? 0..<(size / 2) : (size / 2)..<size
        // Leave whatever is held at the side (a staff, a shield) where it is: only lift the middle.
        for x in cols where x >= 4 && x < 12 {
            for y in 11..<size { out[y][x] = y + 1 < size ? g[y + 1][x] : "." }
        }
        return out
    }

    static func fallback(_ k: MobKind) -> [String] {
        switch k {
        case .animal: return wolf
        case .undead: return skeleton
        case .dragon: return dragon
        case .summoned: return wisp
        case .giant: return giant
        case .humanoid: return orc
        }
    }

    static func make(_ g: Grid, color: UInt32, skin: UInt32) -> SKTexture {
        let t = SKTexture(cgImage: image(g, color: color, skin: skin))
        t.filteringMode = .nearest
        return t
    }

    /// Doubles a grid, rounding its stair-steps as it goes: where two neighbours of a pixel agree
    /// across a corner, that corner of the pixel takes their colour (the Scale2x rule). A 16 by 16
    /// drawing comes out 32 by 32 with slanted edges and curves it did not have, and nothing needs redrawing.
    static func smooth(_ g: Grid) -> Grid {
        let h = g.count, w = g.first?.count ?? 0
        func at(_ x: Int, _ y: Int) -> Swift.Character { x >= 0 && y >= 0 && x < w && y < h ? g[y][x] : "." }
        var out = Grid(repeating: [Swift.Character](repeating: ".", count: w * 2), count: h * 2)
        for y in 0..<h { for x in 0..<w {
            let p = g[y][x], a = at(x, y - 1), b = at(x + 1, y), c = at(x - 1, y), d = at(x, y + 1)
            // Eyes and other single dark pixels stay square: rounding them away loses the face.
            let keep = p == "k" || p == "w"
            out[y * 2][x * 2] = !keep && c == a && c != d && a != b ? a : p
            out[y * 2][x * 2 + 1] = !keep && a == b && a != c && b != d ? b : p
            out[y * 2 + 1][x * 2] = !keep && d == c && d != b && c != a ? c : p
            out[y * 2 + 1][x * 2 + 1] = !keep && b == d && b != a && d != c ? d : p
        } }
        return out
    }

    static func image(_ small: Grid, color: UInt32, skin: UInt32) -> CGImage {
        let g = smooth(small)
        let side = g.count, m = 2      // two pixels of margin for the outline
        let n = side + m * 2
        let base = nsColor(color)
        func shade(_ f: CGFloat) -> NSColor {
            f < 1 ? NSColor(srgbRed: base.redComponent * f, green: base.greenComponent * f, blue: base.blueComponent * f, alpha: 1)
                  : (base.blended(withFraction: f - 1, of: .white) ?? base)
        }
        let palette: [Swift.Character: NSColor] = [
            "c": base, "d": shade(0.6), "h": shade(1.35), "s": nsColor(skin), "k": NSColor(white: 0.08, alpha: 1), "w": .white,
            "e": nsColor(0xE02020), "m": nsColor(0xC8D0D8), "n": nsColor(0x707880), "b": nsColor(0x6B4A2B),
            "t": nsColor(0xC89858), "y": nsColor(0xFFD84A), "g": nsColor(0x4FA040),
        ]
        var pad = [[Swift.Character]](repeating: [Swift.Character](repeating: ".", count: n), count: n)
        for y in 0..<side { for x in 0..<side { pad[y + m][x + m] = g[y][x] } }
        let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        func filled(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < n && y < n && pad[y][x] != "." }
        // The outline takes the sprite's own colour, darkened, so it sits in the scene instead of on it.
        let outline = NSColor(srgbRed: base.redComponent * 0.18, green: base.greenComponent * 0.18, blue: base.blueComponent * 0.18, alpha: 0.95).cgColor
        let soft = NSColor(srgbRed: base.redComponent * 0.18, green: base.greenComponent * 0.18, blue: base.blueComponent * 0.18, alpha: 0.45).cgColor
        for y in 0..<n {
            for x in 0..<n {
                let rect = CGRect(x: x, y: n - 1 - y, width: 1, height: 1)
                let ch = pad[y][x]
                if var col = palette[ch] {
                    // Light falls from the upper left: edges facing it are lifted, edges facing away
                    // sink, and the second pixel in from either edge is turned half as far, which
                    // rounds the form. Lower down everything is a little darker.
                    if ch != "k" && ch != "w" && ch != "e" {
                        if !filled(x, y - 1) || !filled(x - 1, y) { col = col.blended(withFraction: 0.26, of: .white) ?? col }
                        else if !filled(x, y + 1) || !filled(x + 1, y) { col = col.blended(withFraction: 0.32, of: .black) ?? col }
                        else if !filled(x, y - 2) || !filled(x - 2, y) { col = col.blended(withFraction: 0.11, of: .white) ?? col }
                        else if !filled(x, y + 2) || !filled(x + 2, y) { col = col.blended(withFraction: 0.15, of: .black) ?? col }
                        let low = CGFloat(y - m) / CGFloat(side)
                        col = col.blended(withFraction: max(0, low - 0.35) * 0.22, of: .black) ?? col
                    }
                    ctx.setFillColor(col.cgColor); ctx.fill(rect)
                } else if filled(x, y + 1) || filled(x, y - 1) || filled(x + 1, y) || filled(x - 1, y) {
                    ctx.setFillColor(outline); ctx.fill(rect)
                } else if filled(x + 1, y + 1) || filled(x - 1, y - 1) || filled(x + 1, y - 1) || filled(x - 1, y + 1)
                            || filled(x, y + 2) || filled(x, y - 2) || filled(x + 2, y) || filled(x - 2, y) {
                    // A fainter second ring softens the outline's own stair-steps.
                    ctx.setFillColor(soft); ctx.fill(rect)
                }
            }
        }
        return ctx.makeImage()!
    }

    /// Developer aid: `TrainToZone --sheet out.png` writes every sprite to one image and exits.
    static func writeSheet(to path: String) {
        var cells: [(String, CGImage)] = []
        for c in ClassKind.allCases { cells.append((c.info.short, image(partyGrid(c), color: c.info.color, skin: 0xE8B88A))) }
        for k in [PropKind.lever, .stone, .brazier, .bell, .banner, .idol, .candle, .plate, .chest, .sign, .cage, .person] {
            for lit in [false, true] { if let cg = PropArt.texture(k, lit: lit).cgImage() as CGImage? { cells.append(("\(k.rawValue)\(lit ? " on" : "")", cg)) } }
        }
        for id in PropArt.personArt.keys.sorted() {
            if let cg = PropArt.texture(.person, lit: false, talk: id).cgImage() as CGImage? { cells.append((id, cg)) }
        }
        for (name, it) in ItemArt.samples { cells.append((name, ItemArt.image(it))) }
        var seen = Set<String>()
        for z in World.zones { for s in z.scenarios { for t in s.templates.values.sorted(by: { $0.level < $1.level }) where seen.insert(t.key).inserted {
            var g = grid(monsterArt[t.key] ?? fallback(t.kind))
            if t.kind == .humanoid && !t.abilities.isEmpty && !t.named { stamp(&g, staff, x: 0, y: 2) }
            cells.append((t.key, image(g, color: t.color, skin: 0xE8B88A)))
        } } }
        let cols = 10, cell = 96, rows = (cells.count + cols - 1) / cols
        let ctx = CGContext(data: nil, width: cols * cell, height: rows * cell, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(nsColor(0x5C7A3E).cgColor); ctx.fill(CGRect(x: 0, y: 0, width: cols * cell, height: rows * cell))
        ctx.interpolationQuality = .none
        for (i, c) in cells.enumerated() {
            let x = (i % cols) * cell, y = (rows - 1 - i / cols) * cell
            ctx.draw(c.1, in: CGRect(x: x + 12, y: y + 18, width: 72, height: 72))
            let str = NSAttributedString(string: c.0, attributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.white])
            let line = CTLineCreateWithAttributedString(str)
            ctx.textPosition = CGPoint(x: x + 6, y: y + 5)
            CTLineDraw(line, ctx)
        }
        let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
