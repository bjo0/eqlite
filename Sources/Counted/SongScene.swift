import AppKit
import GameCore
import SpriteKit

/// What there is to watch while Lark sings (to-do 76): the guild hall below, with the guild about
/// its evening, and above it a picture of the tale, one to a stanza (the script is
/// GameCore/SongPictures.swift). Everything on the stage is worked out from the clock alone, so
/// any moment of any song can be drawn without playing up to it (`Counted --song`).
///
/// The hall changes with the mood of the tune: for a win the lamps are bright and the guild moves
/// about, stepping in time on the refrain; for a disaster the door is open and they come in and
/// slump; for a lament the lamps are low and they sit still. Each song then has what its own note
/// says ("standing very straight", "sitting down, without the lute until the second verse").
final class SongScene: SKScene {
    static let stage = CGSize(width: 524, height: 312)
    static let hallH: CGFloat = 150
    static let frame = CGRect(x: 12, y: 160, width: 500, height: 144)
    static let ground: CGFloat = 30          // how far up the picture its figures stand

    let song: Song
    /// The verses sung, in order.
    let stanzas: [Int]
    /// The rest of the guild, the bard left out.
    let guild: [ClassKind]
    private(set) var clock = 0.0
    var holding = false
    /// Called when the stanza, the line being sung or the end is reached: position, line, done.
    var onChange: ((Int, Int?, Bool) -> Void)?

    private var last: TimeInterval?
    private var told: (Int, Int?, Bool)?
    private let world = SKNode()
    private var mood: Tune.Mood { song.theTune.mood }

    init(song: Song, stanzas: [Int], roster: [ClassKind], scale: CGFloat = 1) {
        self.song = song
        self.stanzas = stanzas.isEmpty ? [0] : stanzas
        let others = roster.filter { $0 != .bard }
        self.guild = others.isEmpty ? [.warrior, .cleric, .wizard] : Array(others.prefix(8))
        super.init(size: CGSize(width: SongScene.stage.width * scale, height: SongScene.stage.height * scale))
        scaleMode = .aspectFit
        backgroundColor = nsColor(0x14110F)
        world.setScale(scale)
        addChild(world)
        buildHall()
        buildFrame()
        render()
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Time

    private var n: Int { song.verses[0].count }
    /// When the turn of the stanza at this place begins: her talk first, if she has any, then the singing.
    private func start(_ p: Int) -> Double { stanzas.prefix(p).reduce(0) { $0 + song.span($1) } }
    private var span: Double { song.span(stanzas[pos]) }
    private var total: Double { start(stanzas.count) - song.theTune.restSeconds }
    var done: Bool { clock >= total }
    var pos: Int { max(0, (0..<stanzas.count).last { clock >= start($0) } ?? 0) }
    /// Seconds into the singing of this stanza: below nothing while she is still talking.
    private var into: Double { clock - start(pos) - song.talkSeconds(stanzas[pos]) }
    /// Seconds into the stanza's whole turn, talk and all.
    private var turn: Double { clock - start(pos) }
    private var frac: Double { max(0, min(1, into / song.stanzaSeconds)) }
    var line: Int? { done ? nil : song.line(at: into) }
    private var inRefrain: Bool { line == n }
    private func refrainStart(_ p: Int) -> Double { start(p) + song.talkSeconds(stanzas[p]) + Double(n) * song.theTune.lineSeconds + song.theTune.holdSeconds }
    private var refrains: Int { (0..<stanzas.count).filter { clock >= refrainStart($0) }.count }
    private var beat: Double { song.theTune.beatSeconds }

    func jump(to p: Int) { clock = start(max(0, min(stanzas.count - 1, p))); render() }
    /// Developer aid: this far through the singing of the stanza at a place.
    func set(stanza p: Int, frac: Double) { set(clock: start(p) + song.talkSeconds(stanzas[p]) + frac * song.stanzaSeconds) }
    func set(clock c: Double) { clock = c; render() }

    override func update(_ now: TimeInterval) {
        let dt = last.map { min(0.1, now - $0) } ?? 0
        last = now
        if !holding { clock += dt }
        render()
    }

    private func render() {
        renderHall()
        renderPicture()
        let now = (pos, line, done)
        if told == nil || told! != now { told = now; onChange?(now.0, now.1, now.2) }
    }

    // MARK: Drawing aids

    struct Pen {
        let ctx: CGContext
        func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: UInt32, _ a: CGFloat = 1) {
            ctx.setFillColor(nsColor(c, a).cgColor); ctx.fill(CGRect(x: x, y: y, width: w, height: h))
        }
        /// Bands of colour from the top of the sky down to the horizon.
        func sky(_ w: Int, from y0: Int, to y1: Int, _ cs: [UInt32]) {
            let h = (y1 - y0) / cs.count
            for (i, c) in cs.enumerated() { let last = i == cs.count - 1; rect(0, last ? y0 : y1 - (i + 1) * h, w, last ? y1 - i * h - y0 : h, c) }
            // The bands meet in a broken line, not a ruled one.
            for i in 1..<cs.count { for x in 0..<w where SongScene.h(x, i) < 0.5 { rect(x, y1 - i * h, 1, 1, cs[i - 1]) } }
        }
        func stars(_ w: Int, from y0: Int, to y1: Int, seed: Int) {
            for i in 0..<40 { rect(Int(SongScene.h(i, seed) * Double(w)), y0 + Int(SongScene.h(i, seed + 1) * Double(y1 - y0)), 1, 1, 0xE8E8F0, SongScene.h(i, seed + 2) * 0.7 + 0.2) }
        }
        /// A rise in the land, highest at cx.
        func rise(_ w: Int, base: Int, cx: Double, wide: Double, high: Double, _ c: UInt32) {
            for x in 0..<w { let d = (Double(x) - cx) / wide; rect(x, base, 1, Int(high * exp(-d * d)) + 1, c) }
        }
        func speckle(_ x0: Int, _ y0: Int, _ w: Int, _ h: Int, _ c: UInt32, every: Double, seed: Int) {
            for x in x0..<(x0 + w) { for y in y0..<(y0 + h) where SongScene.h(x * 31 + y, seed) < every { rect(x, y, 1, 1, c) } }
        }
    }

    static func h(_ a: Int, _ b: Int) -> Double { let x = sin(Double(a) * 12.9898 + Double(b) * 78.233) * 43758.5453; return x - x.rounded(.down) }

    static func paint(_ w: Int, _ h: Int, _ draw: (Pen) -> Void) -> SKTexture {
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setShouldAntialias(false)
        draw(Pen(ctx: ctx))
        let t = SKTexture(cgImage: ctx.makeImage()!)
        t.filteringMode = .nearest
        return t
    }

    static let glowTexture: SKTexture = {
        let s = 64
        let ctx = CGContext(data: nil, width: s, height: s, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [NSColor(white: 1, alpha: 1).cgColor, NSColor(white: 1, alpha: 0).cgColor] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(g, startCenter: CGPoint(x: s / 2, y: s / 2), startRadius: 0, endCenter: CGPoint(x: s / 2, y: s / 2), endRadius: CGFloat(s / 2), options: [])
        return SKTexture(cgImage: ctx.makeImage()!)
    }()

    private func glow(_ radius: CGFloat, _ color: UInt32) -> SKSpriteNode {
        let g = SKSpriteNode(texture: SongScene.glowTexture)
        g.size = CGSize(width: radius * 2, height: radius * 2)
        g.color = nsColor(color); g.colorBlendFactor = 1; g.blendMode = .add
        return g
    }

    // MARK: Figures

    static let lamppost = [
        "................", "......nnnn......", ".....nccccn.....", ".....nccccn.....", ".....nccccn.....", "......nnnn......",
        ".......bb.......", ".......bb.......", ".......bb.......", ".......bb.......", ".......bb.......", ".......bb.......",
        ".......bb.......", ".......bb.......", "......bbbb......",
    ]
    static let creatures: [String: [String]] = ["orc": Sprites.orc, "frog": Sprites.frog, "goblin": Sprites.goblin, "wolf": Sprites.wolf,
                                                "dragon": Sprites.dragon, "giant": Sprites.giant, "skeleton": Sprites.skeleton,
                                                "person": Sprites.robe, "youth": Sprites.leather]
    static let things: [String: [String]] = ["stone": PropArt.stone, "bell": PropArt.bell, "chest": PropArt.chest, "idol": PropArt.idol,
                                             "banner": PropArt.banner, "lamp": lamppost]
    private static var cache: [String: [SKTexture]] = [:]

    /// The frames of anything a picture can hold: three for what walks, one for a thing.
    func frames(_ art: String, color: UInt32 = 0, lit: Bool = false) -> [SKTexture] {
        var cls: ClassKind?
        if art.hasPrefix("lark") { cls = .bard } else if art.hasPrefix("g"), let i = Int(art.dropFirst()) { cls = guild[i % guild.count] }
        let key = cls.map { "c\($0.rawValue)\(art.hasPrefix("lark") ? art : "")" } ?? "\(art)-\(color)-\(lit)"
        if let t = SongScene.cache[key] { return t }
        let skin: UInt32 = 0xE8B88A
        var out: [SKTexture]
        if let c = cls {
            var g = Sprites.partyGrid(c)
            if art == "lark-nolute" { g = Sprites.grid(Sprites.chain); Sprites.stamp(&g, Sprites.plume, x: 0, y: 0) }
            if art == "lark-heart" { g[7][7] = "s"; g[7][8] = "s" }
            out = (0..<3).map { Sprites.make(Sprites.stride(g, $0), color: c.info.color, skin: skin) }
        } else if let rows = SongScene.things[art] {
            out = [Sprites.make(Sprites.grid(rows), color: lit ? (color != 0 ? color : 0xFFB030) : 0x5A544C, skin: skin)]
        } else {
            let g = Sprites.grid(SongScene.creatures[art] ?? Sprites.orc)
            out = (0..<3).map { Sprites.make(Sprites.stride(g, $0), color: color, skin: skin) }
        }
        SongScene.cache[key] = out
        return out
    }

    private func figure(_ side: CGFloat) -> SKSpriteNode {
        let s = SKSpriteNode(color: .clear, size: CGSize(width: side, height: side))
        s.anchorPoint = CGPoint(x: 0.5, y: 0.1)
        return s
    }

    // MARK: The hall

    private let hall = SKNode()
    private var members: [SKSpriteNode] = []
    private let lark = SKSpriteNode()
    private var notes: [SKLabelNode] = []
    private var lamps: [(flame: SKSpriteNode, glow: SKSpriteNode)] = []
    private var flames: [SKSpriteNode] = []
    private var fireGlow = SKSpriteNode()
    private let dusk = SKSpriteNode(color: .black, size: CGSize(width: SongScene.stage.width, height: SongScene.hallH))
    private let hat = SKSpriteNode(color: nsColor(0xA8824A), size: CGSize(width: 20, height: 7))
    private var coins: [SKSpriteNode] = []
    private let spark = SKSpriteNode(color: nsColor(0xFFF0A0), size: CGSize(width: 5, height: 5))
    static let lampAt: [CGPoint] = [CGPoint(x: 124, y: 106), CGPoint(x: 264, y: 106), CGPoint(x: 380, y: 106), CGPoint(x: 444, y: 106)]
    static let larkAt = CGPoint(x: 158, y: 14), doorX: CGFloat = 484

    private var doorOpen: Bool { mood == .disaster || song.id == "frogs" }

    static func hallTexture(doorOpen: Bool) -> SKTexture {
        paint(262, 75) { p in
            // The wall, in planks, under a beam.
            p.rect(0, 22, 262, 53, 0x3E2C1E)
            for x in stride(from: 0, to: 262, by: 12) { p.rect(x, 22, 1, 53, 0x33241A) }
            p.speckle(0, 22, 262, 53, 0x45321F, every: 0.06, seed: 3)
            p.rect(0, 69, 262, 6, 0x2A1C12); p.rect(0, 68, 262, 1, 0x1E140C)
            // The floor, in boards.
            p.rect(0, 0, 262, 22, 0x6B4A2B)
            for y in [7, 15] { p.rect(0, y, 262, 1, 0x553A20) }
            for i in 0..<24 { p.rect(Int(h(i, 9) * 262), [0, 8, 16][i % 3], 1, 7, 0x553A20) }
            p.speckle(0, 0, 262, 22, 0x76542F, every: 0.05, seed: 5)
            p.rect(0, 21, 262, 2, 0x2A1C12)
            // The hearth.
            p.rect(8, 22, 36, 30, 0x707880); p.speckle(8, 22, 36, 30, 0x5E666E, every: 0.2, seed: 7)
            p.rect(14, 22, 24, 22, 0x1A1210); p.rect(5, 52, 42, 3, 0x8A9098)
            p.rect(17, 22, 18, 3, 0x4A3020); p.rect(20, 25, 12, 2, 0x5A3A24)
            // A window on the night.
            p.rect(94, 42, 24, 22, 0x6B4A2B); p.rect(96, 44, 20, 18, 0x10142A)
            for i in 0..<7 { p.rect(96 + Int(h(i, 11) * 20), 44 + Int(h(i, 12) * 18), 1, 1, 0xE8E8F0) }
            p.rect(105, 44, 2, 18, 0x6B4A2B); p.rect(96, 52, 20, 2, 0x6B4A2B)
            // The guild's banner: a lamp.
            p.rect(150, 38, 16, 28, 0x7A2A2A); p.rect(150, 36, 4, 2, 0x7A2A2A); p.rect(162, 36, 4, 2, 0x7A2A2A); p.rect(148, 66, 20, 1, 0xC89858)
            p.rect(156, 48, 4, 8, 0xFFD84A); p.rect(155, 56, 6, 1, 0xC89858); p.rect(157, 57, 2, 3, 0xC89858); p.rect(157, 46, 2, 2, 0xFFF0A0)
            // The long table, against the wall.
            p.rect(172, 31, 46, 3, 0x8A6A3A); p.rect(172, 30, 46, 1, 0x5A3E24)
            for x in [175, 213] { p.rect(x, 20, 2, 10, 0x5A3E24) }
            p.rect(176, 24, 38, 2, 0x76542F); for x in [179, 209] { p.rect(x, 19, 2, 5, 0x4A3020) }
            for x in [182, 196, 206] { p.rect(x, 34, 3, 3, 0xC8D0D8); p.rect(x, 36, 3, 1, 0xF0F0F0) }
            // The door: shut, or open on the night with the leaf swung back.
            p.rect(230, 22, 24, 38, 0x2A1C12)
            if doorOpen {
                p.rect(232, 22, 20, 36, 0x10142A)
                for i in 0..<6 { p.rect(232 + Int(h(i, 21) * 20), 36 + Int(h(i, 22) * 20), 1, 1, 0xE8E8F0) }
                p.rect(232, 22, 20, 5, 0x1E2A22); p.rect(252, 22, 4, 36, 0x4A3020)
            } else {
                p.rect(232, 22, 20, 36, 0x5A3E24)
                for x in [238, 245] { p.rect(x, 22, 1, 36, 0x4A3020) }
                p.rect(234, 38, 2, 2, 0xC8D0D8)
            }
            // The rug she sings from, and her stool.
            p.rect(58, 4, 46, 11, 0x7A2A3A); p.rect(60, 5, 42, 9, 0x8A3A4A); p.rect(64, 7, 34, 5, 0x7A2A3A)
            for x in stride(from: 58, to: 104, by: 3) { p.rect(x, 3, 1, 1, 0xC89858); p.rect(x, 15, 1, 1, 0xC89858) }
            p.rect(88, 14, 9, 2, 0x8A6A3A); p.rect(89, 8, 1, 6, 0x5A3E24); p.rect(95, 8, 1, 6, 0x5A3E24)
        }
    }

    private func buildHall() {
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: SongScene.stage.width, height: SongScene.hallH))
        mask.anchorPoint = .zero
        crop.maskNode = mask
        crop.addChild(hall)
        world.addChild(crop)

        let back = SKSpriteNode(texture: SongScene.hallTexture(doorOpen: doorOpen))
        back.anchorPoint = .zero; back.size = CGSize(width: SongScene.stage.width, height: SongScene.hallH); back.zPosition = 0
        hall.addChild(back)

        for (i, w) in [CGFloat(8), 10, 7].enumerated() {
            let f = SKSpriteNode(color: nsColor([0xFF8A20, 0xFFC040, 0xFF6A10][i]), size: CGSize(width: w, height: 10))
            f.anchorPoint = CGPoint(x: 0.5, y: 0); f.position = CGPoint(x: 38 + CGFloat(i) * 12, y: 50); f.zPosition = 1
            hall.addChild(f); flames.append(f)
        }
        fireGlow = glow(95, 0xFF8A30); fireGlow.position = CGPoint(x: 52, y: 60); fireGlow.zPosition = 510
        hall.addChild(fireGlow)

        for at in SongScene.lampAt {
            let bracket = SKSpriteNode(color: nsColor(0x2A1C12), size: CGSize(width: 10, height: 4))
            bracket.position = CGPoint(x: at.x, y: at.y - 8); bracket.zPosition = 1
            let flame = SKSpriteNode(color: .white, size: CGSize(width: 6, height: 10))
            flame.position = at; flame.zPosition = 2
            let g = glow(58, 0xFFC860); g.position = at; g.zPosition = 510
            hall.addChild(bracket); hall.addChild(flame); hall.addChild(g)
            lamps.append((flame, g))
        }

        for i in guild.indices {
            let m = figure(54); m.texture = frames("g\(i)")[0]
            hall.addChild(m); members.append(m)
        }
        lark.size = CGSize(width: 54, height: 54); lark.anchorPoint = CGPoint(x: 0.5, y: 0.1)
        hall.addChild(lark)
        for _ in 0..<3 {
            let l = SKLabelNode(text: "♪"); l.fontSize = 13; l.fontColor = nsColor(0xFFD84A); l.zPosition = 400
            hall.addChild(l); notes.append(l)
        }
        hat.position = CGPoint(x: 222, y: 8); hat.zPosition = 100 - 9; hat.isHidden = song.id != "krag"
        hall.addChild(hat)
        for _ in 0..<stanzas.count {
            let c = SKSpriteNode(color: nsColor(0xFFD84A), size: CGSize(width: 4, height: 4)); c.zPosition = 300
            hall.addChild(c); coins.append(c)
        }
        spark.zRotation = .pi / 4; spark.zPosition = 401; spark.isHidden = true
        hall.addChild(spark)
        dusk.anchorPoint = .zero; dusk.zPosition = 500
        hall.addChild(dusk)
    }

    /// Where a member of the guild belongs when nothing is moving them.
    private func home(_ i: Int) -> CGPoint {
        let k = guild.count
        if song.id == "prompt" { return CGPoint(x: 232 + CGFloat(i) * min(34, 230 / CGFloat(max(1, k - 1))), y: 16) }
        let x = 226 + (k == 1 ? 80 : CGFloat(i) * 236 / CGFloat(k - 1))
        return CGPoint(x: x, y: [22, 8, 28, 12, 20, 6, 26, 14][i % 8])
    }

    private func renderHall() {
        let straight = song.straight, tune = song.theTune
        // The lamps: all of them for a win or a disaster, one for a lament; and the guild's own
        // song lights one more at each refrain.
        let lit = song.id == "lamps" ? min(4, 1 + refrains) : mood == .lament ? 1 : 4
        for (i, l) in lamps.enumerated() {
            let on = i < lit
            l.flame.color = nsColor(on ? 0xFFD84A : 0x4A443C)
            l.glow.alpha = on ? 0.26 + 0.03 * sin(clock * 7 + Double(i)) : 0
        }
        dusk.alpha = 0.44 - 0.11 * CGFloat(lit)
        for (i, f) in flames.enumerated() {
            f.size.height = 12 + 5 * sin(clock * (9 + Double(i) * 2.3) + Double(i)) + 2 * sin(clock * 23 + Double(i) * 4)
        }
        fireGlow.alpha = 0.34 + 0.05 * sin(clock * 9) + 0.03 * sin(clock * 23)

        // Lark.
        var at = SongScene.larkAt
        var larkArt = "lark", walking = false
        switch song.id {
        case "tide":
            at = CGPoint(x: 182, y: 11)                                        // sitting down
            if stanzas[pos] == 0 && !done { larkArt = "lark-nolute" }          // no lute until the second verse
        case "lad": larkArt = "lark-heart"                                     // one hand on her heart
        case "frogs":                                                          // she was late back
            let x = SongScene.doorX - CGFloat(clock) * 80
            if x > at.x { at.x = x; walking = true }
        default: break
        }
        let playing = !done && larkArt != "lark-nolute"
        lark.zRotation = 0
        if !done && !straight && song.id != "prompt" {
            if mood == .lament { lark.zRotation = 0.04 * sin(clock * .pi / (beat * 4)) }
            else { at.y += 1.6 * abs(sin(clock * .pi / beat)) }
        }
        lark.texture = frames(larkArt)[walking ? 1 + Int(clock * 6) % 2 : 0]
        lark.position = at; lark.zPosition = 100 - at.y
        lark.xScale = walking ? 1 : -1                                         // she faces the room
        for (j, l) in notes.enumerated() {
            let life = 2.2, age = (clock + Double(j) * 0.73).truncatingRemainder(dividingBy: life)
            l.position = CGPoint(x: at.x + 14 + CGFloat(sin(age * 3 + Double(j))) * 5 + CGFloat(age) * 6, y: at.y + 38 + CGFloat(age) * 16)
            l.alpha = playing && !walking ? CGFloat(1 - age / life) * 0.9 : 0
        }

        // The guild.
        spark.isHidden = true
        for (i, m) in members.enumerated() {
            var p = home(i), turn: CGFloat = 0, face: CGFloat = 1, step = false, shown = true
            switch (song.id, mood) {
            case ("prompt", _):
                // At attention; and on the refrain, knees very high.
                if inRefrain { p.y += 7 * max(0, sin(clock * .pi / beat + Double(i % 2) * .pi / 2)) }
            case ("sang", _):
                // The piece is being tried on: one of them turns about in it, and the rest look on.
                if i == 0 {
                    p = CGPoint(x: 330, y: 16); face = Int(clock / 0.9) % 2 == 0 ? 1 : -1
                    spark.isHidden = false; spark.position = CGPoint(x: p.x + 9 * face, y: p.y + 30); spark.alpha = 0.4 + 0.6 * abs(sin(clock * 5))
                } else { face = p.x < 330 ? -1 : 1 }
            case (_, .win):
                // About their evening: from one place to another, then a while there.
                let every = 7.0, c = clock + Double(i) * 1.7 + 20
                let k = Int(c / every), t = c - Double(k) * every
                func spot(_ k: Int) -> CGFloat { max(206, min(500, p.x + CGFloat(SongScene.h(i * 17 + 3, k) - 0.5) * 110)) }
                let a = spot(k - 1), b = spot(k), go = min(1, t / 2.4)
                p.x = a + (b - a) * CGFloat(go)
                if go < 1 && abs(b - a) > 2 { step = true; face = b > a ? -1 : 1 }
                if inRefrain { p.y += 6 * abs(sin(clock * .pi / beat)); if !step { face = 1 } }
            case (_, .disaster):
                // In at the door, one after another, and down.
                let start = 0.4 + Double(i) * 0.8, far = Double(SongScene.doorX - p.x), t = clock - start, walk = far / 85
                shown = t > 0
                if t < walk { p.x = SongScene.doorX - CGFloat(max(0, t)) * 85; step = true }
                else {
                    let down = CGFloat(min(1, (t - walk) / 0.35))
                    if i % 3 == 2 { turn = down * .pi / 2; p.y += 16 * down } else { turn = down * (i % 2 == 0 ? 0.22 : -0.22); p.y -= 3 * down }
                }
            default:
                // Sitting, and listening. For the straight song nobody stirs at all.
                p.y -= 2
                if !straight { turn = 0.03 * sin(clock * 0.8 + Double(i) * 1.3) }
            }
            m.isHidden = !shown
            m.texture = frames("g\(i)")[step ? 1 + Int(clock * 6 + Double(i)) % 2 : 0]
            m.position = p; m.zRotation = turn; m.xScale = face; m.zPosition = 100 - p.y
        }

        // "They pay by the foot": a coin in the hat at every refrain.
        for (k, c) in coins.enumerated() {
            guard song.id == "krag" else { c.isHidden = true; continue }
            let t = clock - refrainStart(k) - 0.3
            c.isHidden = t < 0
            let from = CGPoint(x: members[k % members.count].position.x, y: members[k % members.count].position.y + 30)
            let to = CGPoint(x: hat.position.x - 6 + CGFloat(k) * 4, y: hat.position.y + 5)
            let g = CGFloat(max(0, min(1, t / 0.7)))
            c.position = CGPoint(x: from.x + (to.x - from.x) * g, y: from.y + (to.y - from.y) * g + 26 * sin(g * .pi))
        }
    }

    // MARK: The picture of the tale

    private let picture = SKNode()
    private var shown: Int?
    private struct Part { let f: TalePicture.Figure; let node: SKSpriteNode; let glow: SKSpriteNode?; let spark: SKSpriteNode? }
    private var parts: [Part] = []
    private var rain: [SKSpriteNode] = []

    private func buildFrame() {
        let r = SongScene.frame
        let edge = SKShapeNode(rect: r.insetBy(dx: -3, dy: -3), cornerRadius: 4)
        edge.fillColor = nsColor(0x0A0A0C); edge.strokeColor = nsColor(0xD9B366, 0.7); edge.lineWidth = 1.5; edge.zPosition = 900
        world.addChild(edge)
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: r.size)
        mask.anchorPoint = .zero; mask.position = r.origin
        crop.maskNode = mask; crop.zPosition = 901
        picture.position = r.origin
        crop.addChild(picture)
        world.addChild(crop)
    }

    private func lights(_ f: TalePicture.Figure) -> Bool {
        f.acts.contains { if case .light = $0 { return true }; if case .dark = $0 { return true }; return false }
    }

    private func buildPicture(_ pic: TalePicture) {
        picture.removeAllChildren(); parts = []; rain = []
        let back = SKSpriteNode(texture: SongScene.backdrop(pic.place))
        back.anchorPoint = .zero; back.size = SongScene.frame.size
        picture.addChild(back)
        if pic.place == .rain {
            for _ in 0..<46 {
                let d = SKSpriteNode(color: nsColor(0xA8B8C8, 0.55), size: CGSize(width: 1.5, height: 9)); d.zRotation = -0.2; d.zPosition = 50
                picture.addChild(d); rain.append(d)
            }
        }
        for (i, f) in pic.figures.enumerated() {
            let node = figure(36); node.zPosition = 10 + CGFloat(i) * 0.01
            var g: SKSpriteNode?, s: SKSpriteNode?
            if lights(f) { g = glow(30, f.color != 0 ? f.color : 0xFFB030); g!.zPosition = 60; picture.addChild(g!) }
            if f.acts.contains(where: { if case .shine = $0 { return true }; return false }) {
                s = SKSpriteNode(color: nsColor(0xFFF0A0), size: CGSize(width: 4, height: 4)); s!.zRotation = .pi / 4; s!.zPosition = 61; picture.addChild(s!)
            }
            picture.addChild(node)
            parts.append(Part(f: f, node: node, glow: g, spark: s))
        }
    }

    private func renderPicture() {
        guard let pic = song.picture(stanzas[pos]) else { picture.isHidden = true; return }
        if shown != pos { shown = pos; buildPicture(pic) }
        // Each picture comes up out of the dark and, unless it is the last, goes back into it.
        let gone = pos < stanzas.count - 1 ? max(0, (turn - (span - 0.5)) / 0.5) : 0
        picture.alpha = CGFloat(min(1, turn / 0.5) * (1 - min(1, gone)))
        let p = frac, w = Double(SongScene.frame.width)
        func ramp(_ t: Double, _ over: Double) -> Double { max(0, min(1, (p - t) / over)) }

        for (i, d) in rain.enumerated() {
            let t = (clock * 1.6 + SongScene.h(i, 31)).truncatingRemainder(dividingBy: 1)
            d.position = CGPoint(x: SongScene.h(i, 30) * (w + 40) - 20 + t * 26, y: Double(SongScene.frame.height) * (1 - t) + 6)
        }
        for part in parts {
            let f = part.f
            var x = f.x, size = f.size, alpha = 1.0, turn = 0.0, lift = 0.0, lit = false
            var moving = false, dir = f.x < 0.5 ? 1.0 : -1.0, back = false, down = 0.0
            for a in f.acts {
                switch a {
                case .move(let to, let a, let b):
                    let k: Double = max(0, min(1, (p - a) / (b - a)))
                    x = f.x + (to - f.x) * k
                    if k > 0 && k < 1 { moving = true }
                    if k > 0 { dir = to > f.x ? 1 : -1 }
                case .grow(let to, let a, let b):
                    let k: Double = max(0, min(1, (p - a) / (b - a)))
                    size = f.size + (to - f.size) * k
                case .hop: lift += 5 * abs(sin(clock * .pi / beat))
                case .sway: turn += 0.09 * sin(clock * .pi / (beat * 2))
                case .backwards: back = true
                case .shine: break
                case .lie(let t): down = max(down, t <= 0 ? 1 : ramp(t, 0.05))
                case .rise(let t): down = max(down, 1 - ramp(t, 0.08))
                case .appear(let t): alpha *= ramp(t, 0.06)
                case .vanish(let t): alpha *= 1 - ramp(t, song.straight ? 0.18 : 0.06)
                case .light(let t): lit = t <= 0 || p >= t
                case .dark(let t): lit = p < t
                }
            }
            if down > 0 { turn = down * .pi / 2 * (dir > 0 ? -1 : 1); lift = 5 * down }
            let fr = frames(f.art, color: f.color, lit: lit)
            part.node.texture = fr[moving && fr.count > 1 ? 1 + Int(clock * 6) % 2 : 0]
            let side = 36 * CGFloat(size)
            part.node.size = CGSize(width: side, height: side)
            part.node.position = CGPoint(x: x * w, y: Double(SongScene.ground) - 4 + lift)
            part.node.zRotation = CGFloat(turn)
            // Drawn facing left; turned to face the middle, or the way they are going.
            part.node.xScale = (back ? -dir : dir) > 0 ? -1 : 1
            part.node.alpha = CGFloat(alpha)
            part.glow?.position = CGPoint(x: x * w, y: Double(SongScene.ground) + 20 * size)
            part.glow?.alpha = lit ? CGFloat(0.5 + 0.06 * sin(clock * 8 + x * 9)) : 0
            part.spark?.position = CGPoint(x: x * w + 7, y: Double(SongScene.ground) + 22 + lift)
            part.spark?.alpha = CGFloat(0.3 + 0.7 * abs(sin(clock * 5)))
        }
    }

    // MARK: The places of the tale

    private static var places: [TalePicture.Place: SKTexture] = [:]

    static func backdrop(_ place: TalePicture.Place) -> SKTexture {
        if let t = places[place] { return t }
        let W = 250, H = 72, G = 15      // the ground is the bottom fifteen rows
        let t = paint(W, H) { p in
            func ground(_ c: UInt32, _ fleck: UInt32, top: UInt32? = nil) {
                p.rect(0, 0, W, G, c); p.speckle(0, 0, W, G, fleck, every: 0.08, seed: place.rawValue.count)
                if let t = top { p.rect(0, G - 1, W, 1, t) }
            }
            switch place {
            case .hill:
                p.sky(W, from: G, to: H, [0x2A2A4A, 0x4A3A5A, 0x8A4A4A, 0xD88A4A])
                p.rise(W, base: G, cx: 175, wide: 70, high: 34, 0x3A2A3A); p.rise(W, base: G, cx: 40, wide: 50, high: 14, 0x4A3440)
                p.rect(168, G + 34, 14, 6, 0x2A1E2A); p.rect(172, G + 40, 6, 4, 0x2A1E2A)
                ground(0x4A5A30, 0x3E4C28, top: 0x5C7A3E)
            case .rain:
                p.sky(W, from: G, to: H, [0x2E343C, 0x3A4048, 0x4A5058, 0x5A6068])
                p.rise(W, base: G, cx: 175, wide: 70, high: 30, 0x30343A); p.rise(W, base: G, cx: 40, wide: 50, high: 12, 0x3A3E44)
                ground(0x3A4A34, 0x2E3C2A, top: 0x4A5C40)
                for i in 0..<5 { p.rect(20 + i * 48, 3 + (i % 2) * 5, 14, 2, 0x5A6A78) }
            case .hall:
                p.rect(0, G, W, H - G, 0x4A3424)
                for x in stride(from: 0, to: W, by: 12) { p.rect(x, G, 1, H - G, 0x3A281C) }
                p.rect(0, H - 5, W, 5, 0x2A1C12)
                p.rect(8, G, 30, 26, 0x707880); p.rect(13, G, 20, 18, 0x1A1210); p.rect(17, G, 12, 9, 0xFF8A20); p.rect(20, G, 6, 12, 0xFFC040)
                for x in [80, 150, 220] { p.rect(x, 48, 4, 2, 0x2A1C12); p.rect(x + 1, 50, 2, 5, 0xFFD84A) }
                p.rect(120, 22, 60, 3, 0x8A6A3A); p.rect(124, G, 2, 7, 0x5A3E24); p.rect(174, G, 2, 7, 0x5A3E24)
                for x in [132, 150, 166] { p.rect(x, 25, 3, 3, 0xC8D0D8) }
                ground(0x6B4A2B, 0x5A3E24, top: 0x2A1C12)
            case .road:
                p.sky(W, from: G, to: H, [0x0C1024, 0x10142A, 0x161C36, 0x1A2040]); p.stars(W, from: G + 12, to: H, seed: 4)
                p.rise(W, base: G, cx: 60, wide: 80, high: 16, 0x141828); p.rise(W, base: G, cx: 210, wide: 60, high: 10, 0x121626)
                ground(0x2E2A22, 0x26221C, top: 0x3A3428)
                p.rect(0, 5, W, 5, 0x3E382C); p.speckle(0, 5, W, 5, 0x4A4234, every: 0.15, seed: 6)
            case .stockade:
                p.sky(W, from: G, to: H, [0x2A2A4A, 0x4A3A5A, 0x8A4A4A, 0xD88A4A])
                for i in 0..<24 {
                    let x = 100 + i * 6, tall = 30 + (i % 3) * 3
                    if x >= 118 && x < 136 { continue }                       // the gate stands open
                    p.rect(x, G, 5, tall, i % 2 == 0 ? 0x5A3E24 : 0x4E3620); p.rect(x + 1, G + tall, 3, 2, 0x5A3E24); p.rect(x + 2, G + tall + 2, 1, 1, 0x5A3E24)
                }
                p.rect(100, G + 18, 144, 2, 0x3A281C); p.rect(136, G, 3, 30, 0x3A281C); p.rect(139, G + 2, 10, 26, 0x4A3020)
                ground(0x5A4A30, 0x4A3C26, top: 0x6A5A3A)
            case .ferry:
                p.sky(W, from: G, to: H, [0x3A4A6A, 0x6A6A8A, 0xA88A80, 0xD8A870])
                p.rise(W, base: G + 8, cx: 90, wide: 90, high: 12, 0x4A5A5A)
                p.rect(0, G, W, 9, 0x3A5A7A); for i in 0..<14 { p.rect(Int(h(i, 41) * 240), G + 1 + i % 7, 6, 1, 0x6A8AA8) }
                p.rect(186, G, 44, 22, 0x6B4A2B); p.rect(182, G + 22, 52, 3, 0x4A3020); p.rect(188, G + 25, 40, 3, 0x4A3020); p.rect(196, G + 28, 24, 2, 0x4A3020)
                p.rect(202, G, 9, 14, 0x2A1C12); p.rect(216, G + 9, 6, 6, 0xFFD84A)
                p.rect(150, G, 2, 16, 0x4A3020); p.rect(96, G + 2, 40, 3, 0x5A3E24); p.rect(100, G + 5, 32, 1, 0x4A3020)
                ground(0x4A5A30, 0x3E4C28, top: 0x5C7A3E)
            case .orcHall:
                p.rect(0, G, W, H - G, 0x3A3A40)
                for y in stride(from: G, to: H, by: 8) { p.rect(0, y, W, 1, 0x2E2E34); for x in stride(from: (y / 8 % 2) * 10, to: W, by: 20) { p.rect(x, y, 1, 8, 0x2E2E34) } }
                for x in [24, 214] { p.rect(x, G, 12, H - G, 0x50505A); p.rect(x - 2, H - 6, 16, 6, 0x5E5E68); p.rect(x - 2, G, 16, 3, 0x5E5E68) }
                p.rect(158, G, 28, 12, 0x2A2020); p.rect(162, G + 12, 20, 22, 0x2A2020); p.rect(160, G + 34, 4, 4, 0x2A2020); p.rect(180, G + 34, 4, 4, 0x2A2020)
                for x in [60, 120] { p.rect(x, 44, 3, 6, 0x4A3020); p.rect(x, 50, 3, 4, 0xFF8A20); p.rect(x + 1, 54, 1, 2, 0xFFC040) }
                ground(0x4A4448, 0x3E383C, top: 0x2A2A30)
            case .town:
                p.sky(W, from: G, to: H, [0x4A6A9A, 0x7A8AAA, 0xC0A088, 0xE0B070])
                for (i, x) in [20, 96, 176].enumerated() {
                    let wide = 50 + i * 6, tall = 22 + (i % 2) * 8
                    p.rect(x, G, wide, tall, [0xB8A888, 0xA89070, 0xC0B090][i]); p.rect(x - 3, G + tall, wide + 6, 3, 0x7A3A2A); p.rect(x + 2, G + tall + 3, wide - 4, 3, 0x7A3A2A); p.rect(x + 8, G + tall + 6, wide - 16, 3, 0x7A3A2A)
                    p.rect(x + 6, G, 8, 13, 0x5A3E24); p.rect(x + 22, G + 9, 7, 7, 0xFFD84A); p.rect(x + 36, G + 9, 7, 7, 0x4A5A7A)
                }
                ground(0x8A7A5A, 0x7A6A4C, top: 0x9A8A6A)
            case .causeway, .shrine:
                p.sky(W, from: G, to: H, [0x0E1A2A, 0x122434, 0x183040, 0x1E3A4A]); p.stars(W, from: G + 14, to: H, seed: 8)
                p.rect(196, 54, 9, 9, 0xE8E8D0); p.rect(198, 52, 5, 13, 0xE8E8D0); p.rect(194, 56, 13, 5, 0xE8E8D0)
                // The drowned end of town: what still stands, standing in water.
                for (i, x) in [18, 70, 132, 232].enumerated() { let tall = 14 + (i * 7) % 16; p.rect(x, G, 10, tall, 0x22323A); p.rect(x + 2, G + tall, 6, 3, 0x22323A); p.rect(x + 3, G + 5, 3, 5, 0x0E1A2A) }
                p.rect(84, G + 16, 50, 3, 0x22323A)
                p.rect(0, G, W, 5, 0x1A3A4A); for i in 0..<16 { p.rect(Int(h(i, 51) * 240), G + i % 5, 7, 1, 0x3A6A7A) }
                p.rect(0, 0, W, G, 0x16323E); for i in 0..<12 { p.rect(Int(h(i, 53) * 240), i % 8, 8, 1, 0x2A5462) }
                p.rect(0, 8, W, 7, 0x4A5A52); p.speckle(0, 8, W, 7, 0x3E4C46, every: 0.12, seed: 9); p.rect(0, 14, W, 1, 0x62746A)
                for x in stride(from: 0, to: W, by: 22) { p.rect(x, 8, 1, 6, 0x34423C) }
                if place == .shrine {
                    p.rect(12, G, 78, 4, 0x9A9488); p.rect(16, G + 4, 70, 3, 0xAAA498)
                    p.rect(22, G + 7, 58, 30, 0xC8C0B0); p.rect(18, G + 37, 66, 4, 0x5A4A6A); p.rect(26, G + 41, 50, 4, 0x5A4A6A); p.rect(36, G + 45, 30, 3, 0x5A4A6A)
                    p.rect(44, G + 7, 14, 22, 0x2A2030); p.rect(48, G + 7, 6, 12, 0xFFD84A, 0.7)
                    p.rect(84, G + 4, 1, 22, 0xC89858); p.rect(82, G + 4, 5, 4, 0xB8A050)   // the broom, stood aside
                }
            case .court:
                p.rect(0, G, W, H - G, 0x22222E)
                for x in stride(from: 10, to: W, by: 48) { p.rect(x, G, 9, H - G, 0x4A4A5A); p.rect(x + 7, G, 2, H - G, 0x3A3A48); p.rect(x - 2, H - 5, 13, 5, 0x5A5A6A); p.rect(x - 2, G, 13, 3, 0x5A5A6A) }
                for x in stride(from: 34, to: W, by: 48) { p.rect(x, G + 10, 10, 26, 0x16161E); p.rect(x + 2, G + 36, 6, 3, 0x16161E) }
                p.rect(0, 0, W, G, 0x5A5A66); for y in [5, 10] { p.rect(0, y, W, 1, 0x48485A) }
                for i in 0..<30 { p.rect(i * 9 + (i % 2) * 4, (i % 3) * 5, 1, 5, 0x48485A) }
                p.rect(0, G - 1, W, 1, 0x34343E)
            case .cinder:
                p.rect(0, G, W, H - G, 0x2A1410)
                p.sky(W, from: G, to: G + 24, [0x2A1410, 0x3A1810, 0x4A1C10, 0x5A2410])
                p.speckle(0, G, W, H - G, 0x1E0E0C, every: 0.12, seed: 13)
                for i in 0..<18 { let x = Int(h(i, 61) * 244); p.rect(x, H - 4 - Int(h(i, 62) * 10), 4, 14, 0x1A0C0A); p.rect(x + 1, H - 8 - Int(h(i, 62) * 10), 2, 4, 0x1A0C0A) }
                for i in 0..<26 { p.rect(Int(h(i, 63) * 248), G + Int(h(i, 64) * 40), 1, 1, i % 3 == 0 ? 0xFFC040 : 0xFF6A10) }
                ground(0x3A2A24, 0x2E201C, top: 0x5A3020)
            case .ring:
                p.sky(W, from: G, to: H, [0x5A7AAA, 0x7A96BC, 0x9AB0CC, 0xB8C8D8])
                p.rise(W, base: G, cx: 125, wide: 160, high: 9, 0x6A8A5A)
                for x in stride(from: 4, to: W, by: 18) { p.rect(x, G, 3, 12, 0x6B4A2B) }
                p.rect(0, G + 8, W, 2, 0x8A6A3A); p.rect(0, G + 3, W, 2, 0x8A6A3A)
                ground(0xC8A868, 0xB89858, top: 0xD8B878)
            case .forge:
                p.rect(0, G, W, H - G, 0x2A2220); p.speckle(0, G, W, H - G, 0x221A18, every: 0.1, seed: 15)
                for x in stride(from: 0, to: W, by: 16) { p.rect(x, G, 1, H - G, 0x221A18) }
                p.rect(190, G, 52, 34, 0x606068); p.speckle(190, G, 52, 34, 0x505058, every: 0.2, seed: 16)
                p.rect(200, G + 4, 32, 18, 0x1A1210); p.rect(204, G + 4, 24, 8, 0xFF6A10); p.rect(208, G + 4, 16, 12, 0xFF8A20); p.rect(213, G + 6, 6, 12, 0xFFC040)
                p.rect(206, G + 34, 20, H - G - 34, 0x505058)
                // The anvil.
                p.rect(120, G, 12, 5, 0x3A3A40); p.rect(123, G + 5, 6, 4, 0x505058); p.rect(116, G + 9, 22, 5, 0x707880); p.rect(112, G + 11, 5, 2, 0x707880); p.rect(116, G + 13, 22, 1, 0x9AA0A8)
                for x in [30, 46, 62] { p.rect(x, 44, 1, 12, 0x8A9098); p.rect(x - 1, 42, 3, 3, 0x707880) }
                ground(0x3A3230, 0x2E2826, top: 0x4A403C)
            }
        }
        places[place] = t
        return t
    }

    // MARK: Looking at it without the game

    /// Developer aid: `Counted --song <song id> out.png [0-1]` writes every stanza of a song, each
    /// at that point through it (0.85 unless given), to one picture and exits. No window.
    static func writeShot(_ id: String, to path: String, at frac: Double) {
        guard let s = Songbook.song[id] else { print("No song \(id). There are: \(Songbook.songs.map { $0.id }.joined(separator: ", "))"); return }
        let roster: [ClassKind] = [.warrior, .cleric, .wizard, .rogue, .druid, .monk, .bard]
        let k: CGFloat = 2, cols = 2, rows = (s.verses.count + cols - 1) / cols
        let cell = CGSize(width: stage.width * k, height: stage.height * k)
        let ctx = CGContext(data: nil, width: Int(cell.width) * cols, height: Int(cell.height) * rows, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        for i in s.verses.indices {
            let scene = SongScene(song: s, stanzas: Array(s.verses.indices), roster: roster, scale: k)
            let view = SKView(frame: CGRect(origin: .zero, size: cell))
            view.presentScene(scene)
            scene.set(stanza: i, frac: frac)
            guard let cg = view.texture(from: scene)?.cgImage() else { print("Could not render"); return }
            ctx.draw(cg, in: CGRect(x: CGFloat(i % cols) * cell.width, y: CGFloat(rows - 1 - i / cols) * cell.height, width: cell.width, height: cell.height))
        }
        try? NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
