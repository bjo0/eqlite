import Foundation
import GameCore
import SwiftGodot

/// A node that draws whatever it is handed. The battle is a stack of these: each can have its own
/// way of scaling pictures (sharp for sprites, smooth for fog and light) and of blending.
@Godot
class Layer: Node2D {
    var paint: (() -> Void)?
    override func _draw() { paint?() }
}

/// What the screen remembers about one actor between frames: where it is drawn (which trails the
/// rules a little, so movement is smooth), which way it faces, and what it is in the middle of.
final class Seen {
    var pos: Vec2
    var flip = false
    var walked = 0.0, step = 0
    var fall = 0.0                  // 0 standing, 1 lying
    var flash = 0.0, flashRed = false
    var lunge = Vec2.zero, lungeT = -1.0
    var hidden = false
    var frames: [ImageTexture] = []
    init(pos: Vec2) { self.pos = pos }
}

/// One spell's worth of effect on someone, as the frames and the field show it.
struct Mark { let name: String; let ability: String; var kind: StatusKind; var left: Double; var bad: Bool; var casters: [String] = [] }

/// One short-lived mark on the field: a mote, a ring, a slash, a number drifting up.
struct Bit {
    enum Kind { case square(turned: Bool), ring(from: Double, to: Double, squash: Double, fill: Bool), arc(Double), text(String, Int), dash(Double, Double, Double) }
    var kind: Kind
    var p: Vec2
    var move = Vec2.zero
    var size = 3.0
    var color: Color
    var age = 0.0                   // below zero: still waiting to appear
    var life: Double
    var fadeAfter = 0.0             // share of its life before it starts to fade
    var ease = false
    var glow: Color? = nil
    var then: (() -> Void)? = nil
}

/// The battle screen: the zone, everyone in it, and the frames and buttons over the top. It reads
/// the rules directly and changes them only by sending the same commands the Mac game sends.
@Godot
class Battle: Node2D {
    var sim: Simulation!
    let T = 32.0
    var cam = Vec2.zero, zoom = 1 / 0.9
    var size = Vec2(1200, 800)
    var seen: [ActorID: Seen] = [:]
    var bits: [Bit] = []
    var clock = 0.0, acc = 0.0
    var paused = false, speed = 1.0, showKeys = false, muted = false, controlsFolded = false, lineArmed = false
    var armed: String?
    var arrows = Set<Int>()
    var cycled: Set<ActorID> = [], cycledLast: ActorID?, cycledAt = -100.0
    var struckFrom: [ActorID: Vec2] = [:], spellOn: [ActorID: Hue] = [:]
    var tex: [String: ImageTexture] = [:]
    var fogNow: [Float] = [], fogMoving = false, fogTex: ImageTexture?
    var flicker: [String: (strength: Double, scale: Double, next: Double)] = [:]
    var moveMark: (at: Vec2, age: Double)?
    var ticker: (text: String, until: Double)?
    var note: Note?
    var over: Outcome?
    /// Talking, the journal and the field book (see BattleStory.swift), and the voices and music that go with them.
    var talk: Conversation?, journal = false, storyScroll = 0.0
    var plainShown: String?, folded: Conversation?
    /// The panes of this screen can be dragged to where the player wants them (Arrange panes): how far each
    /// has been moved from its own place, where each was drawn this frame, and the one being dragged.
    var arranging = false, paneOff: [String: Vec2] = [:]
    var paneRects: [(name: String, title: String, x: Double, y: Double, w: Double, h: Double)] = []
    var dragPane: (name: String, mouse: Vec2, off: Vec2)?
    var lastRects: [String: (name: String, title: String, x: Double, y: Double, w: Double, h: Double)] = [:], lastOff: [String: Vec2] = [:]
    var storyRect: (x: Double, y: Double, w: Double, h: Double) = (0, 0, 0, 0)
    var hintSpoken: String?, hintClosed: String?
    var voiceQueue: [String] = [], voiceNow: String?, voiceWait = 0.0
    let voicePlayer = AudioStreamPlayer(), musicPlayer = AudioStreamPlayer()
    var musicOn = false, musicSpan: (Double, Double)?
    var assetRoot = "", sceneAtStart = false
    /// The cards that end a battle (see BattleEnd.swift), and each character's level on the way in.
    var victory = false, announcedEnd = false, summary: Summary?
    var before: [String: Int] = [:]
    /// Set by the Guild Hall: the guild this battle is fought for, the battle it made, and the way home.
    var guild: Guild?, given: Simulation?, onLeave: (() -> Void)?
    static var windowSet = false
    var hits: [(x: Double, y: Double, w: Double, h: Double, act: () -> Void)] = []
    var mouse = Vec2.zero
    /// The spell menu and the right-click menu of a bar button (see BattleMenus.swift).
    var spellsSeen: Set<ActorID> = []
    var spellsOpen = false, spellSel: String?, spellHover: String?, spellHoverAt = 0.0, spellScroll = 0, spellsAt = 0.0
    var spellRect: (x: Double, y: Double, w: Double, h: Double) = (0, 0, 0, 0)
    var barMenu: String?
    var partyMenu: ActorID?
    var partyRects: [(x: Double, y: Double, w: Double, h: Double, id: ActorID)] = []
    var spellMouse = Vec2.zero, spellAimAt = -1.0
    var barRects: [(x: Double, y: Double, w: Double, h: Double, id: String)] = []
    /// The effect badge under the mouse, and where to write its name.
    var tip: ([String], Double, Double)?
    var allLit = false
    var shot: (path: String, seconds: Double)?
    var frame = 0
    var press: [Swift.Character] = [], pressed = 0

    let ground = Layer(), lights = Layer(), things = Layer(), fog = Layer(), hud = Layer()
    let sounds = Sounds()
    var streams: [String: AudioStreamWAV] = [:]
    var players: [AudioStreamPlayer] = [], gongPlayers: [AudioStreamPlayer] = []
    var nextPlayer = 0, nextGong = 0, gongFree = 0.0
    var lastPlayed: [String: Double] = [:]
    var gongs: [(at: Double, name: String, soft: Bool)] = []

    func pt(_ v: Vec2) -> Vec2 { Vec2(v.x * T, v.y * T) }
    /// From a place on the screen to a place in the zone, in tiles.
    func tile(_ s: Vec2) -> Vec2 { Vec2(((s.x - size.x / 2) / zoom + cam.x) / T, ((s.y - size.y / 2) / zoom + cam.y) / T) }

    // MARK: Starting

    override func _ready() {
        uiFont = ThemeDB.fallbackFont
        var args: [String] = []
        let raw = OS.getCmdlineUserArgs()
        for i in 0..<Int(raw.size()) { args.append(raw[i]) }
        var id = World.zones.first?.scenarios.first?.id ?? ""
        var i = 0
        while i < args.count {
            switch args[i] {
            case "--shot" where i + 2 < args.count: shot = (args[i + 1], Double(args[i + 2]) ?? 10); i += 2
            case "--fog": Simulation.fogOfWar = true
            case "--nofog": Simulation.fogOfWar = false
            case "--lit": allLit = true
            case "--mute": muted = true
            case "--scene": sceneAtStart = true
            case "--press" where i + 1 < args.count: press = Array(args[i + 1]); i += 1
            default: id = args[i]
            }
            i += 1
        }
        let s: Scenario
        for (k, v) in guild?.settings.panes ?? [:] where v.count == 2 { paneOff[k] = Vec2(v[0], v[1]) }
        if let g = given { sim = g; s = g.scenario } else {
            guard let found = World.scenario(id) ?? World.zones.first?.scenarios.first else { GD.print("No scenario \(id)"); return }
            s = found
            let classes: [ClassKind] = s.classes.isEmpty ? [.warrior, .cleric, .wizard, .enchanter] : s.classes
            let party = classes.map { GameCore.Character(name: $0.info.name, cls: $0, level: s.levels.lowerBound + 1) }
            sim = Simulation(scenario: s, party: party, seed: 7)
            for c in party { before[c.name] = c.level }
            if let first = sim.characters.first { sim.enqueue(.control(first.id)) }
        }
        cam = pt(sim.start)

        // A screen with small sharp dots (a Retina display) is drawn at its own scale, not half size.
        let scale = DisplayServer.screenGetScale()
        if scale > 1, !Battle.windowSet, let w = getWindow() {
            Battle.windowSet = true
            w.contentScaleFactor = scale
            w.size = Vector2i(x: Int32(1200 * scale), y: Int32(800 * scale))
            w.moveToCenter()
        }
        let wall = Sprites.rgb(s.wall) * 0.5
        RenderingServer.setDefaultClearColor(Color(r: Float(wall.x), g: Float(wall.y), b: Float(wall.z), a: 1))

        ground.textureFilter = .nearest; things.textureFilter = .nearest
        lights.textureFilter = .linear; fog.textureFilter = .linear; hud.textureFilter = .linear
        let add = CanvasItemMaterial(); add.blendMode = .add
        lights.material = add
        ground.paint = { [unowned self] in self.paintGround() }
        lights.paint = { [unowned self] in self.paintLights() }
        things.paint = { [unowned self] in self.paintThings() }
        fog.paint = { [unowned self] in self.paintFog() }
        hud.paint = { [unowned self] in self.paintHUD() }
        for l in [ground, lights, things, fog, hud] { addChild(node: l) }
        addChild(node: voicePlayer); addChild(node: musicPlayer)
        // The recordings are beside the project folder while it is being worked on.
        assetRoot = ProjectSettings.globalizePath("res://").trimmingCharacters(in: CharacterSet(charactersIn: "/")).split(separator: "/").dropLast().reduce("") { $0 + "/" + $1 } + "/Assets"
        if !muted { startMusic() }
        // What the place is like, as you walk in. Left out of a picture-taking run unless asked for.
        if shot == nil || sceneAtStart { say(to: "scene", sim.scenario.id) }

        for n in 0..<18 {
            let p = AudioStreamPlayer()
            p.volumeLinear = 0.55
            addChild(node: p)
            if n < 12 { players.append(p) } else { gongPlayers.append(p) }
        }
        let doors = Set(sim.props.filter { $0.kind == .door }.flatMap { $0.tiles })
        tex["ground"] = texture(Terrain.image(sim.map, floor: s.floor, wall: s.wall, doors: doors))
        tex["light"] = texture(softDisc(64) { t in let v = max(0, 1 - t); return (255, v * v) })
        tex["vignette"] = texture(softDisc(64) { t in let v = max(0, min(1, (t - 0.62) / 0.8)); return (0, v * v * 150 / 255) })
    }

    /// A round picture that changes only with distance from its middle (1 at the edge of the square).
    func softDisc(_ n: Int, _ f: (Double) -> (UInt8, Double)) -> Pixels {
        var px = Pixels(n, n)
        for y in 0..<n { for x in 0..<n {
            let dx = (Double(x) + 0.5) / Double(n) * 2 - 1, dy = (Double(y) + 0.5) / Double(n) * 2 - 1
            let (v, a) = f((dx * dx + dy * dy).squareRoot())
            let i = (y * n + x) * 4
            px.p[i] = v; px.p[i + 1] = v; px.p[i + 2] = v; px.p[i + 3] = UInt8(max(0, min(1, a)) * 255)
        } }
        return px
    }

    func image(_ px: Pixels) -> Image? {
        Image.createFromData(width: Int32(px.w), height: Int32(px.h), useMipmaps: false, format: .rgba8, data: PackedByteArray(px.p))
    }
    func texture(_ px: Pixels) -> ImageTexture { ImageTexture.createFromImage(image(px)) ?? ImageTexture() }

    // MARK: Sound

    func stream(_ name: String) -> AudioStreamWAV? {
        if let s = streams[name] { return s }
        guard let clip = sounds.clip(name) else { return nil }
        var bytes = [UInt8](repeating: 0, count: clip.count * 2)
        for (i, f) in clip.enumerated() {
            let v = UInt16(bitPattern: Int16(max(-1, min(1, f)) * 32767))
            bytes[i * 2] = UInt8(v & 0xFF); bytes[i * 2 + 1] = UInt8(v >> 8)
        }
        let s = AudioStreamWAV()
        s.format = .format16Bits; s.mixRate = Int32(sounds.rate); s.stereo = false
        s.data = PackedByteArray(bytes)
        streams[name] = s
        return s
    }

    /// Plays a cue. The same cue will not sound again within `gap` seconds, which keeps twelve
    /// people hitting one dragon from turning into noise. Level-up gongs ring one after another.
    func play(_ name: String, gap: Double = 0.07) {
        guard !muted else { return }
        if name.hasPrefix("levelup-") {
            let at = max(clock, gongFree)
            gongFree = at + 0.5
            gongs.append((at, name, at > clock))
            return
        }
        if clock - (lastPlayed[name] ?? -1) < gap { return }
        lastPlayed[name] = clock
        guard let s = stream(name) else { return }
        let p = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        p.stream = s; p.volumeLinear = 0.55; p.play()
    }

    func ringGongs() {
        while let g = gongs.first, g.at <= clock {
            gongs.removeFirst()
            guard !muted, let s = stream(g.name) else { continue }
            let p = gongPlayers[nextGong]
            nextGong = (nextGong + 1) % gongPlayers.count
            p.stream = s; p.volumeLinear = 0.55 * (g.soft ? 0.75 : 1); p.play()
        }
    }

    // MARK: Each frame

    override func _unhandledInput(event: InputEvent) { if sim != nil { input(event) } }

    override func _process(delta: Double) {
        guard sim != nil else { return }
        let dt = min(0.1, delta)
        clock += dt
        if let vp = getViewport() {
            let r = vp.getVisibleRect().size
            size = Vec2(Double(r.x), Double(r.y))
            let m = vp.getMousePosition()
            mouse = Vec2(Double(m.x), Double(m.y))
        }
        if !press.isEmpty { tryKeys() } else if let s = shot { takeShot(s); return }
        advance(dt)
        for l in [ground, lights, things, fog, hud] { l.queueRedraw() }
    }

    func advance(_ dt: Double, stepping: Bool = true) {
        watchStory(dt)
        if !paused && over == nil && !storyOpen && !victory {
            acc += dt * speed
            var n = 0
            while acc >= 0.1 && n < 8 { sim.step(0.1); acc -= 0.1; n += 1 }
        } else {
            sim.step(0)     // still apply queued commands while paused
        }
        sync(dt)
        ringGongs()
        // A wipe ends the run; a win only offers the way out, and the party may stay on.
        watchEnd()
    }

    func say(_ s: String) { ticker = (s, clock + 5) }

    /// Developer aid: `-- <scenario> --shot out.png <seconds>` lets the stock party fight by
    /// itself for that long, writes what the screen shows to a file and quits.
    func takeShot(_ s: (path: String, seconds: Double)) {
        frame += 1
        if frame == 1 {
            muted = true
            advance(0.1)
            if let w = sim.characters.first, let m = sim.actors.filter({ sim.isEnemyMob($0) }).min(by: { $0.pos.dist(w.pos) < $1.pos.dist(w.pos) }) {
                sim.enqueue(.attack(w.id, m.id))
            }
            var t = 0.0
            while t < s.seconds { advance(0.1); t += 0.1 }
        }
        for l in [ground, lights, things, fog, hud] { l.queueRedraw() }
        if frame == 4 {
            let err = getViewport()?.getTexture()?.getImage()?.savePng(path: s.path)
            GD.print("shot \(s.path): \(String(describing: err))")
            getTree()?.quit()
        }
    }

    /// Developer aid: `--press ta1` plays in real time and presses those keys, one every half second
    /// from the first second, through the same path as the keyboard. With `--shot` it then saves a picture and quits.
    func tryKeys() {
        while pressed < press.count, clock >= 1 + Double(pressed) * 0.5 {
            let ch = press[pressed]
            pressed += 1
            // Two keys only this aid has: ! opens the spell menu, @ the menu of the first bar button.
            if ch == "!" { closeMenus(); spellsOpen = true; continue }
            if ch == "@" { closeMenus(); barMenu = controlled?.bar.first; continue }
            if ch == "~" { journal = true; continue }
            if ch == "&" { arranging = true; paneOff["party"] = Vec2(260, 180); paneOff["bar"] = Vec2(0, -120); continue }
            if ch == "{" { say(to: "edda"); continue }
            if ch == "|" { fold(); continue }
            if ch == "+" { victory = true; continue }       // the card offered after a win
            if ch == "_" { finish(); continue }             // the summary of the run so far
            if ch == "$" {                                  // the summary as after a good run: levels gained, gear found
                for k in before.keys { before[k] = 0 }
                var rng = RNG(seed: 7)
                sim.loot += [Item.make(slot: .chest, level: 3, rarity: 1, armor: .plate, rng: &rng), Item.make(slot: .weapon, level: 3, rarity: 2, rng: &rng),
                             Item.make(slot: .ring, level: 2, rarity: 0, rng: &rng), Item.make(slot: .feet, level: 2, rarity: 0, armor: .cloth, rng: &rng)]
                finish(); continue
            }
            if ch == "^" { leave(); return }                // the summary's button: home, or out
            if ch == "%" { closeMenus(); partyMenu = sim.characters.dropFirst().first?.id; continue }
            guard let code = ch.uppercased().unicodeScalars.first.flatMap({ Key(rawValue: Int64($0.value)) }) else { continue }
            for down in [true, false] {
                let e = InputEventKey()
                e.physicalKeycode = code; e.keycode = code; e.pressed = down
                Input.parseInputEvent(e)
            }
        }
        if let s = shot, clock >= s.seconds {
            let err = getViewport()?.getTexture()?.getImage()?.savePng(path: s.path)
            GD.print("frames a second: \(Engine.getFramesPerSecond()); music \(musicOn && musicPlayer.playing ? "playing" : "silent"); voice \(voiceNow.map { _ in voicePlayer.playing ? "speaking" : "loaded, not playing" } ?? "silent")")
            GD.print("shot \(s.path): \(String(describing: err))")
            getTree()?.quit()
        }
    }

    func sync(_ dt: Double) {
        let ctrl = sim.actor(sim.controlled)
        if Simulation.fogOfWar, sim.updateSight() || fogTex == nil || fogMoving { redrawFog(dt) }
        var live = Set<ActorID>()
        for a in sim.actors {
            live.insert(a.id)
            let target = pt(a.pos)
            let n: Seen
            if let e = seen[a.id] { n = e } else {
                n = Seen(pos: target)
                let f = Sprites.frames(for: a)
                n.frames = f.frames.enumerated().map { i, px in
                    let key = "\(f.key)#\(i)"
                    if let t = tex[key] { return t }
                    let t = texture(px); tex[key] = t; return t
                }
                seen[a.id] = n
            }
            n.hidden = !sim.inSight(a)
            let k = min(1, dt * 18)
            let dx = target.x - n.pos.x, dy = target.y - n.pos.y
            if a.alive && abs(dx) > 1.5 { n.flip = dx > 0 }
            let far = abs(dx) + abs(dy) > 4 * T
            if far { n.pos = target } else { n.pos = Vec2(n.pos.x + dx * k, n.pos.y + dy * k) }
            let moved = (dx * k * dx * k + dy * k * dy * k).squareRoot()
            if a.alive && moved > 0.25 && !far { n.walked += moved } else { n.walked = 0 }
            n.step = n.walked == 0 ? 0 : [1, 0, 2, 0][Int(n.walked / 7) % 4]
            n.fall = a.alive ? 0 : min(1, n.fall + dt / 0.22)
            n.flash = max(0, n.flash - dt)
            if n.lungeT >= 0 { n.lungeT += dt; if n.lungeT > 0.17 { n.lungeT = -1 } }
        }
        for id in seen.keys where !live.contains(id) { seen[id] = nil }

        for f in sim.fx {
            // Nothing floats up out of the dark.
            switch f {
            case .number(let id, _, _), .heal(let id, _), .text(let id, _): if seen[id]?.hidden ?? false { continue }
            case .beam(let a, let b, _): if (seen[a]?.hidden ?? false) || (seen[b]?.hidden ?? false) { continue }
            case .swing(let id, _, _): if seen[id]?.hidden ?? false { continue }
            case .sound, .found: break
            }
            show(f)
        }
        sim.fx.removeAll()

        // Marks grow old and go; one that carries a follow-up (a bolt landing) does it as it goes.
        var after: [() -> Void] = []
        for i in bits.indices { bits[i].age += dt; if bits[i].age >= bits[i].life, let t = bits[i].then { after.append(t) } }
        bits.removeAll { $0.age >= $0.life }
        after.forEach { $0() }
        if var m = moveMark { m.age += dt; moveMark = m.age < 0.5 ? m : nil }
        if let t = ticker, t.until < clock { ticker = nil }

        for p in sim.props where p.kind != .door {
            var f = flicker[p.id] ?? (1, 1, 0)
            if clock >= f.next { f = (rnd(0.72, 1.08), rnd(0.94, 1.05), clock + rnd(0.07, 0.15)); flicker[p.id] = f }
        }

        let focus = (ctrl ?? sim.mainAssist ?? sim.characters.first)?.pos ?? sim.start
        var fp = pt(focus)
        // Near an edge, keep the view inside the zone instead of showing half a screen of nothing.
        let mapW = Double(sim.map.w) * T, mapH = Double(sim.map.h) * T
        let halfW = size.x / zoom / 2, halfH = size.y / zoom / 2
        // Leave room for the party frames on the left and the ability bar along the bottom.
        let left = 200 / zoom, bottom = 90 / zoom
        fp.x = mapW + left <= halfW * 2 ? (mapW - left) / 2 : min(max(fp.x, halfW - left), mapW - halfW)
        fp.y = mapH + bottom <= halfH * 2 ? (mapH + bottom) / 2 : min(max(fp.y, halfH), mapH - halfH + bottom)
        let ck = min(1, dt * 4)
        cam = Vec2(cam.x + (fp.x - cam.x) * ck, cam.y + (fp.y - cam.y) * ck)
    }

    /// One pixel per tile, stretched smooth: black where nobody has been, dimmed where nobody is
    /// looking. The darkness is blurred across its neighbours so sight ends in a soft edge, and it
    /// eases toward what is true now, so ground comes out of the dark instead of snapping on.
    func redrawFog(_ dt: Double) {
        let m = sim.map, n = m.w * m.h
        guard sim.lit.count == n else { return }
        let first = fogNow.count != n
        if first { fogNow = [Float](repeating: 255, count: n) }
        let k = Float(first ? 1 : min(1, dt * 6))
        var moving = false
        for i in 0..<n {
            let want: Float = sim.lit[i] ? 0 : sim.explored[i] ? 150 : 255
            let d = want - fogNow[i]
            if abs(d) < 2 { fogNow[i] = want } else { fogNow[i] += d * k; moving = true }
        }
        fogMoving = moving
        var px = Pixels(m.w, m.h)
        let kernel: [(Int, Int, Float)] = [(0, 0, 4), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (-1, -1, 1)]
        for y in 0..<m.h { for x in 0..<m.w {
            var sum: Float = 0
            for (dx, dy, w) in kernel {
                let xx = min(m.w - 1, max(0, x + dx)), yy = min(m.h - 1, max(0, y + dy))
                sum += fogNow[yy * m.w + xx] * w
            }
            px.p[(y * m.w + x) * 4 + 3] = UInt8(max(0, min(255, sum / 16)))
        } }
        if let t = fogTex { t.update(image: image(px)) } else { fogTex = texture(px) }
    }

    // MARK: What a blow, a spell or a heal looks like

    func rnd(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b) }

    func burst(at p: Vec2, color: Color, count: Int, reach: Double, size: Double = 3, life: Double = 0.3) {
        for i in 0..<count {
            let a = Double(i) / Double(count) * 2 * .pi + rnd(-0.4, 0.4), d = reach * rnd(0.5, 1)
            bits.append(Bit(kind: .square(turned: false), p: p, move: Vec2(cos(a) * d, sin(a) * d), size: size,
                            color: i % 3 == 0 ? grey(1) : color, life: life, fadeAfter: 0.5, ease: true))
        }
    }

    func ripple(at p: Vec2, color: Color, radius: Double) {
        bits.append(Bit(kind: .ring(from: radius * 0.25, to: radius, squash: 1, fill: true), p: p, size: 2.5, color: color, life: 0.28))
    }

    /// Two colours for each kind of spell, and how its trail behaves: embers rise off fire, frost
    /// falls, poison drips, and a spell on the mind winds its way across.
    static func look(_ h: Hue) -> (main: Color, pale: Color, drift: Double, wind: Double) {
        switch h {
        case .fire: return (rgb(0xFF7A1E), rgb(0xFFE27A), 14, 0)
        case .cold: return (rgb(0x6FC8FF), rgb(0xE8F8FF), -10, 0)
        case .magic: return (rgb(0xA070FF), rgb(0xE2D4FF), 0, 0)
        case .poison: return (rgb(0x58D83C), rgb(0xC8FF8A), -16, 0)
        case .disease: return (rgb(0xB8A03A), rgb(0x7A8A2E), -6, 0)
        case .mind: return (rgb(0xFF7AD0), rgb(0xFFD8F2), 0, 7)
        case .bind: return (rgb(0x7BC65A), rgb(0x8A6A3A), -4, 0)
        case .harm: return (rgb(0xFF9A30), rgb(0xFFE0B0), 0, 0)
        case .mend: return (rgb(0x66FF99), rgb(0xD8FFE0), 10, 0)
        case .aid: return (rgb(0xFFD86A), rgb(0xB8ECFF), 6, 4)
        }
    }

    /// A bolt that flies from one to the other, shedding a trail, and bursts where it lands.
    func bolt(from a: Vec2, to b: Vec2, hue: Hue) {
        let (color, pale, drift, wind) = Battle.look(hue)
        let d = a.dist(b)
        let time = min(0.3, max(0.1, d / 900))
        let nx = d > 0 ? -(b.y - a.y) / d : 0, ny = d > 0 ? (b.x - a.x) / d : 0
        let steps = max(3, Int(d / 10))
        for i in 1..<steps {
            let t = Double(i) / Double(steps)
            let sway = wind * sin(t * .pi * 4)
            let p = Vec2(a.x + (b.x - a.x) * t + nx * sway + rnd(-2, 2), a.y + (b.y - a.y) * t + ny * sway + rnd(-2, 2))
            bits.append(Bit(kind: .square(turned: hue == .cold || hue == .magic), p: p, move: Vec2(rnd(-3, 3), -drift),
                            size: hue == .cold ? 2.5 : 3, color: i % 3 == 0 ? pale : color, age: -time * t, life: drift == 0 ? 0.25 : 0.45))
        }
        bits.append(Bit(kind: .square(turned: true), p: a, move: Vec2(b.x - a.x, b.y - a.y), size: hue == .cold ? 4 : 5, color: grey(1),
                        life: time, fadeAfter: 1, glow: color, then: { [unowned self] in self.land(at: b, hue: hue) }))
    }

    /// What a spell does where it arrives: fire flares up, frost breaks into shards, a hold closes
    /// in a ring, and the rest burst and ripple in their own colour.
    func land(at b: Vec2, hue: Hue) {
        let (color, pale, _, _) = Battle.look(hue)
        switch hue {
        case .fire:
            burst(at: b, color: color, count: 9, reach: 18)
            for i in 0..<5 {
                bits.append(Bit(kind: .square(turned: false), p: Vec2(b.x + rnd(-8, 8), b.y + rnd(-4, 6)), move: Vec2(rnd(-4, 4), -24),
                                color: i % 2 == 0 ? pale : color, life: 0.5))
            }
        case .cold:
            for i in 0..<6 {
                let ang = Double(i) / 6 * 2 * .pi + 0.3
                bits.append(Bit(kind: .dash(8, ang, 2), p: b, move: Vec2(cos(ang) * 16, sin(ang) * 16), color: i % 2 == 0 ? pale : color,
                                life: 0.42, fadeAfter: 0.5, ease: true))
            }
            ripple(at: b, color: pale, radius: 12)
        case .mind, .bind:
            // A ring that closes on the one it holds, instead of opening.
            let at = hue == .bind ? Vec2(b.x, b.y + 8) : b
            bits.append(Bit(kind: .ring(from: 18, to: hue == .bind ? 9 : 5.4, squash: hue == .bind ? 0.45 : 1, fill: false), p: at, size: 2,
                            color: color, life: 0.35, fadeAfter: 0.45))
            burst(at: b, color: pale, count: 5, reach: 10, size: 2.5)
        case .poison, .disease:
            burst(at: b, color: color, count: 6, reach: 12)
            for i in 0..<4 {
                bits.append(Bit(kind: .square(turned: false), p: Vec2(b.x + rnd(-9, 9), b.y + rnd(-8, 2)), move: Vec2(0, 18),
                                color: i % 2 == 0 ? pale : color, age: -Double(i) * 0.05, life: 0.45))
            }
        case .mend: ripple(at: b, color: color, radius: 14)
        case .aid:
            ripple(at: b, color: color, radius: 16)
            burst(at: b, color: pale, count: 6, reach: 14, size: 2.5, life: 0.4)
        case .magic, .harm:
            burst(at: b, color: color, count: 7, reach: 16)
            ripple(at: b, color: color, radius: 14)
        }
    }

    /// A number or a word that pops up off someone and drifts away.
    func float(_ s: String, at p: Vec2, color: Color, size: Int) {
        bits.append(Bit(kind: .text(s, size), p: Vec2(p.x + rnd(-10, 10), p.y - 18), move: Vec2(0, -30), color: color, life: 0.95, fadeAfter: 0.37))
    }

    func show(_ f: FX) {
        switch f {
        case .number(let id, let amt, let kind):
            guard let n = seen[id], let a = sim.actor(id) else { return }
            let friendly = a.baseTeam == .party
            let color = friendly ? rgb(0xFF3B30) : (kind == .spell ? Battle.look(spellOn[id] ?? .harm).pale : kind == .dot ? rgb(0xFF9500) : grey(1))
            float("\(Int(amt))", at: n.pos, color: color, size: amt > 100 ? 15 : 12)
            switch kind {
            case .melee:
                let from = struckFrom[id] ?? Vec2(n.pos.x - 10, n.pos.y - 6)
                let ang = atan2(n.pos.y - from.y, n.pos.x - from.x)
                bits.append(Bit(kind: .arc(ang), p: Vec2(n.pos.x - cos(ang) * 8, n.pos.y - sin(ang) * 8), color: grey(1), life: 0.16))
                burst(at: n.pos, color: friendly ? rgb(0xFF5040) : rgb(0xFFE9A0), count: amt > 100 ? 7 : 4, reach: 14, size: 2.5, life: 0.22)
                play(friendly ? "hurt" : "hit")
            case .spell:
                ripple(at: n.pos, color: Battle.look(spellOn[id] ?? .harm).main, radius: 15)
                play("zap")
            case .dot: break
            }
            if kind != .dot { n.flash = 0.21; n.flashRed = friendly }
        case .heal(let id, let amt):
            guard let n = seen[id] else { return }
            float("+\(Int(amt))", at: n.pos, color: rgb(0x34C759), size: 12)
            for i in 0..<6 {
                bits.append(Bit(kind: .square(turned: false), p: Vec2(n.pos.x + rnd(-12, 12), n.pos.y + rnd(-6, 10)), move: Vec2(0, -22),
                                color: i % 2 == 0 ? rgb(0x7CFF9A) : rgb(0xD8FFE0), age: -Double(i) * 0.04, life: 0.6))
            }
            play("heal", gap: 0.15)
        case .text(let id, let s):
            guard let n = seen[id] else { return }
            let isXP = s.hasSuffix(" xp")
            float(s, at: Vec2(n.pos.x, n.pos.y - (isXP ? 16 : 0)), color: isXP ? Color(r: 0.8, g: 0.55, b: 1, a: 1) : rgb(0x55E0FF), size: isXP ? 11 : 9)
            switch s {
            case "miss": play("miss", gap: 0.12)
            case "resist", "immune": play("resist")
            case "taunted": play("taunt")
            case "charmed": play("mez")
            case "CHARM BREAK": play("charmbreak")
            case "feign death": play("hurt")
            default: break
            }
        case .sound(let name):
            play(name, gap: name == "aggro" ? 0.6 : 0.07)
        case .found(let name, let detail):
            play("questitem", gap: 0.3)
            say("\(name): \(detail)")
            if let n = (sim.controlled.flatMap { seen[$0] } ?? sim.characters.first.flatMap { seen[$0.id] }) {
                burst(at: n.pos, color: rgb(0xFFD24A), count: 12, reach: 26, size: 3, life: 0.5)
                float(name, at: Vec2(n.pos.x, n.pos.y - 22), color: rgb(0xFFD24A), size: 12)
            }
        case .swing(let a, let b, let ranged):
            // A short lunge at whoever is being hit.
            guard let na = seen[a], let nb = seen[b] else { return }
            struckFrom[b] = na.pos
            let dx = nb.pos.x - na.pos.x, dy = nb.pos.y - na.pos.y, d = max(1, na.pos.dist(nb.pos))
            if ranged {
                bits.append(Bit(kind: .dash(9, atan2(dy, dx), 2), p: na.pos, move: Vec2(dx, dy), color: rgb(0xE8DCC0),
                                life: min(0.22, max(0.07, d / 1100)), fadeAfter: 1))
            }
            let reach = min(7, d * 0.3)
            if na.lungeT < 0 { na.lunge = Vec2(dx / d * reach, dy / d * reach); na.lungeT = 0 }
        case .beam(let a, let b, let hue):
            guard let na = seen[a], let nb = seen[b] else { return }
            spellOn[b] = hue
            bolt(from: Vec2(na.pos.x, na.pos.y - 6), to: nb.pos, hue: hue)
        }
    }
}
