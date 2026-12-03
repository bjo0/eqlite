import AppKit
import GameCore
import SpriteKit
import SwiftUI

func nsColor(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// SKView that forwards the events SpriteKit does not hand to scenes by default.
final class GameSKView: SKView {
    override var acceptsFirstResponder: Bool { true }
    override func rightMouseDown(with e: NSEvent) { (scene as? BattleScene)?.rightDown(e) }
    override func scrollWheel(with e: NSEvent) { (scene as? BattleScene)?.scroll(e) }
}

struct SceneView: NSViewRepresentable {
    let scene: BattleScene
    func makeNSView(context: Context) -> GameSKView {
        let v = GameSKView()
        v.ignoresSiblingOrder = true
        v.presentScene(scene)
        return v
    }
    func updateNSView(_ v: GameSKView, context: Context) {
        if v.scene !== scene { v.presentScene(scene) }
    }
}

final class ActorNode: SKNode {
    let body: SKSpriteNode
    let label = SKLabelNode(fontNamed: "Menlo-Bold")
    let nameLabel = SKLabelNode(fontNamed: "HelveticaNeue-Medium")
    let status = SKLabelNode(fontNamed: "Menlo-Bold")
    let hpBack = SKSpriteNode(color: NSColor(white: 0, alpha: 0.85), size: CGSize(width: 32, height: 6))
    let hpBar = SKSpriteNode(color: .green, size: CGSize(width: 30, height: 4))
    let castBack = SKSpriteNode(color: NSColor(white: 0, alpha: 0.8), size: CGSize(width: 40, height: 7))
    let castBar = SKSpriteNode(color: NSColor(red: 0.35, green: 0.85, blue: 1, alpha: 1), size: CGSize(width: 38, height: 5))
    /// Selection: a ring on the ground round the feet, so it does not cross the sprite.
    let ring = SKShapeNode()
    /// The consider colour of a monster, as a small disc under its feet.
    let con = SKShapeNode()
    /// Small arrowhead on the side a monster is looking, so you can tell where "behind" is.
    let nose = SKShapeNode()
    var reach: CGFloat = 16
    let frames: [SKTexture]
    var step = 0
    var walked = 0.0        // distance covered, in points: the walk steps with the ground, not the clock
    var fallen = false
    let mark: StatusMark

    init(actor a: Actor, tile: CGFloat) {
        let r = CGFloat(a.radius) * tile
        let isMob = a.baseTeam == .enemy
        mark = StatusMark(radius: r * 1.5)
        frames = Sprites.textures(for: a)
        body = SKSpriteNode(texture: frames[0])
        body.size = CGSize(width: r * 3.3, height: r * 3.3)
        body.position = CGPoint(x: 0, y: r * 0.25)
        super.init()
        // A slow breathing bob, out of phase per actor, so a camp does not look like a photograph.
        let bob = SKAction.sequence([.moveBy(x: 0, y: 1.6, duration: 0.55), .moveBy(x: 0, y: -1.6, duration: 0.55)])
        bob.timingMode = .easeInEaseOut
        body.run(.sequence([.wait(forDuration: Double(a.id % 7) * 0.15), .repeatForever(bob)]))

        let shadow = SKShapeNode(ellipseOf: CGSize(width: r * 2, height: r * 0.8))
        shadow.fillColor = NSColor(white: 0, alpha: 0.35); shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -r * 1.2); shadow.zPosition = -2
        addChild(shadow)
        if isMob {
            con.path = CGPath(ellipseIn: CGRect(x: -r * 0.55, y: -r * 0.22, width: r * 1.1, height: r * 0.44), transform: nil)
            con.strokeColor = NSColor(white: 0, alpha: 0.7); con.lineWidth = 1
            con.position = CGPoint(x: 0, y: -r * 1.2); con.zPosition = -1.5; con.isHidden = true
            addChild(con)
        }
        if a.named {
            let halo = SKShapeNode(circleOfRadius: r * 1.5)
            halo.strokeColor = NSColor(red: 1, green: 0.85, blue: 0.2, alpha: 0.9); halo.lineWidth = 2
            halo.fillColor = NSColor(red: 1, green: 0.85, blue: 0.2, alpha: 0.12); halo.zPosition = -1
            addChild(halo)
        }
        addChild(body)
        mark.position = CGPoint(x: 0, y: r * 0.1); mark.zPosition = 2
        addChild(mark)

        ring.path = CGPath(ellipseIn: CGRect(x: -r * 1.5, y: -r * 0.62, width: r * 3, height: r * 1.24), transform: nil)
        ring.position = CGPoint(x: 0, y: -r * 1.1)
        ring.strokeColor = .white; ring.lineWidth = 2; ring.glowWidth = 1; ring.fillColor = NSColor(white: 1, alpha: 0.08); ring.isHidden = true
        ring.zPosition = -1.2
        ring.run(.repeatForever(.sequence([.fadeAlpha(to: 0.55, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))
        addChild(ring)
        let tri = CGMutablePath()
        tri.move(to: CGPoint(x: 5, y: 0)); tri.addLine(to: CGPoint(x: -3, y: 4)); tri.addLine(to: CGPoint(x: -3, y: -4)); tri.closeSubpath()
        nose.path = tri; nose.strokeColor = .clear; nose.fillColor = NSColor(white: 1, alpha: 0.6); nose.zPosition = 1
        nose.isHidden = !isMob
        reach = r * 1.35 + 5
        addChild(nose)

        // Monsters show their level at the corner; party members are identified by name and color.
        label.fontSize = 9
        label.verticalAlignmentMode = .center
        label.fontColor = .white
        label.position = CGPoint(x: r * 1.3, y: -r * 1.1)
        label.text = isMob && a.tmpl != nil ? "\(a.level)" : ""
        addChild(label)

        nameLabel.fontSize = 9; nameLabel.fontColor = a.named ? .yellow : NSColor(white: 1, alpha: 0.85)
        nameLabel.position = CGPoint(x: 0, y: r * 1.95 + 10)
        nameLabel.text = (a.isCharacter || a.named) ? a.name : ""
        addChild(nameLabel)

        status.fontSize = 8; status.fontColor = .cyan
        status.position = CGPoint(x: 0, y: -r * 1.45 - 24)
        addChild(status)

        for b in [hpBack, hpBar, castBack, castBar] { b.anchorPoint = CGPoint(x: 0, y: 0.5); addChild(b) }
        // Health sits clear above the head; the cast bar sits below the feet, well away from it.
        hpBack.position = CGPoint(x: -16, y: r * 1.95 + 5); hpBar.position = CGPoint(x: -15, y: r * 1.95 + 5)
        // A line of light along the top of the bar gives it a rounded look at no cost.
        let shine = SKSpriteNode(color: NSColor(white: 1, alpha: 0.28), size: CGSize(width: 30, height: 1))
        shine.anchorPoint = CGPoint(x: 0, y: 0.5); shine.position = CGPoint(x: 0, y: 1.5); shine.zPosition = 1
        hpBar.addChild(shine)
        castBack.position = CGPoint(x: -20, y: -r * 1.45 - 9); castBar.position = CGPoint(x: -19, y: -r * 1.45 - 9)
        castBar.isHidden = true; castBack.isHidden = true
        zPosition = 10
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class BattleScene: SKScene {
    unowned let model: AppModel
    let sim: Simulation
    let T: CGFloat = 32
    var nodes: [ActorID: ActorNode] = [:]
    let cam = SKCameraNode()
    var last: TimeInterval = 0
    var acc = 0.0, hudAcc = 0.0
    let campMarker = SKShapeNode(circleOfRadius: 11 * 32)
    let aggroRing = SKShapeNode(circleOfRadius: 1)
    let moveMarker = SKShapeNode(circleOfRadius: 5)
    let rangeRing = SKShapeNode(circleOfRadius: 1)
    let rangeLabel = SKLabelNode(fontNamed: "HelveticaNeue-Medium")
    var announcedEnd = false
    let fog = SKSpriteNode()
    var fogNow: [Float] = []
    var fogMoving = false
    var allLit = false
    var propNodes: [String: SKNode] = [:]
    let vignette = SKSpriteNode()
    /// Where the last blow at each actor came from, so the slash can be drawn across the right side.
    var struckFrom: [ActorID: CGPoint] = [:]
    /// The kind of the last spell thrown at each actor, so the numbers and the ripple match the bolt.
    var spellOn: [ActorID: Hue] = [:]

    init(model: AppModel, sim: Simulation) {
        self.model = model; self.sim = sim
        super.init(size: CGSize(width: 1200, height: 800))
        scaleMode = .resizeFill
        backgroundColor = nsColor(sim.scenario.wall).blended(withFraction: 0.5, of: .black) ?? .black
    }
    required init?(coder: NSCoder) { fatalError() }

    func pt(_ v: Vec2) -> CGPoint { CGPoint(x: v.x * T, y: (Double(sim.map.h) - v.y) * T) }
    func vec(_ p: CGPoint) -> Vec2 { Vec2(Double(p.x / T), Double(sim.map.h) - Double(p.y / T)) }

    override func didMove(to view: SKView) {
        guard children.isEmpty else { return }
        addChild(Terrain.sprite(sim, tile: T))
        campMarker.strokeColor = NSColor(white: 1, alpha: 0.35); campMarker.fillColor = NSColor(white: 1, alpha: 0.04)
        campMarker.lineWidth = 1.5; campMarker.zPosition = 2; campMarker.isHidden = true
        addChild(campMarker)
        aggroRing.strokeColor = NSColor(red: 1, green: 0.3, blue: 0.2, alpha: 0.5); aggroRing.fillColor = NSColor(red: 1, green: 0, blue: 0, alpha: 0.05)
        aggroRing.lineWidth = 1 / 40; aggroRing.zPosition = 3; aggroRing.isHidden = true
        addChild(aggroRing)
        rangeRing.fillColor = .clear; rangeRing.zPosition = 3; rangeRing.isHidden = true
        addChild(rangeRing)
        rangeLabel.fontSize = 10; rangeLabel.zPosition = 4; rangeLabel.verticalAlignmentMode = .bottom
        addChild(rangeLabel)
        moveMarker.strokeColor = .white; moveMarker.fillColor = .clear; moveMarker.zPosition = 4; moveMarker.alpha = 0
        addChild(moveMarker)
        fog.size = CGSize(width: CGFloat(sim.map.w) * T, height: CGFloat(sim.map.h) * T)
        fog.anchorPoint = .zero; fog.zPosition = 50; fog.isHidden = true
        addChild(fog)
        addProps()
        addZoneLine()
        camera = cam
        cam.position = pt(sim.start)
        cam.setScale(0.9)
        addChild(cam)
        vignette.texture = BattleScene.vignetteTexture()
        vignette.zPosition = 60
        cam.addChild(vignette)
    }

    /// Clear in the middle, darkening to the corners: draws the eye to the party and frames the zone.
    static func vignetteTexture() -> SKTexture {
        let n = 64
        var px = [UInt8](repeating: 0, count: n * n * 4)
        for y in 0..<n { for x in 0..<n {
            let dx = (Double(x) + 0.5) / Double(n) * 2 - 1, dy = (Double(y) + 0.5) / Double(n) * 2 - 1
            let t = max(0, min(1, (sqrt(dx * dx + dy * dy) - 0.62) / 0.8))
            px[(y * n + x) * 4 + 3] = UInt8(t * t * 150)
        } }
        let img = px.withUnsafeMutableBytes { buf in
            CGContext(data: buf.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
        }
        let tex = SKTexture(cgImage: img)
        tex.filteringMode = .linear
        return tex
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
        var px = [UInt8](repeating: 0, count: n * 4)
        for y in 0..<m.h { for x in 0..<m.w {
            var sum: Float = 0
            for (dx, dy, w) in BattleScene.fogKernel {
                let xx = min(m.w - 1, max(0, x + dx)), yy = min(m.h - 1, max(0, y + dy))
                sum += fogNow[yy * m.w + xx] * w
            }
            px[(y * m.w + x) * 4 + 3] = UInt8(max(0, min(255, sum / 16)))
        } }
        let img: CGImage? = px.withUnsafeMutableBytes { buf in
            CGContext(data: buf.baseAddress, width: m.w, height: m.h, bitsPerComponent: 8, bytesPerRow: m.w * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage()
        }
        guard let cg = img else { return }
        let tex = SKTexture(cgImage: cg)
        tex.filteringMode = .linear
        fog.texture = tex
    }
    static let fogKernel: [(Int, Int, Float)] = [(0, 0, 4), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (-1, -1, 1)]

    /// A soft round pool of light, bright in the middle: laid over the ground near anything burning.
    static let lightTexture: SKTexture = {
        let n = 64
        var px = [UInt8](repeating: 0, count: n * n * 4)
        for y in 0..<n { for x in 0..<n {
            let dx = (Double(x) + 0.5) / Double(n) * 2 - 1, dy = (Double(y) + 0.5) / Double(n) * 2 - 1
            let t = max(0, 1 - sqrt(dx * dx + dy * dy))
            let v = UInt8(t * t * 255)
            let i = (y * n + x) * 4
            px[i] = v; px[i + 1] = v; px[i + 2] = v; px[i + 3] = v
        } }
        let img = px.withUnsafeMutableBytes { buf in
            CGContext(data: buf.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
        }
        let tex = SKTexture(cgImage: img)
        tex.filteringMode = .linear
        return tex
    }()

    /// Firelight: a warm pool that never holds still. Each one flickers to its own time.
    func firelight(radius: CGFloat, color: NSColor, strength: CGFloat) -> SKSpriteNode {
        let l = SKSpriteNode(texture: BattleScene.lightTexture)
        l.size = CGSize(width: radius * 2, height: radius * 2)
        l.color = color; l.colorBlendFactor = 1; l.blendMode = .add; l.alpha = strength
        l.run(.repeatForever(.sequence([.run { [weak l] in
            guard let l = l else { return }
            let to = strength * CGFloat.random(in: 0.72...1.08)
            l.run(.group([.fadeAlpha(to: to, duration: 0.09), .scale(to: CGFloat.random(in: 0.94...1.05), duration: 0.09)]))
        }, .wait(forDuration: 0.11, withRange: 0.08)])))
        return l
    }

    // MARK: Frame

    override func update(_ now: TimeInterval) {
        let dt = last == 0 ? 0 : min(0.1, now - last)
        last = now
        if let r = sim.reading { sim.reading = nil; model.note = Story.note[r] }
        if let t = sim.talkTo { sim.talkTo = nil; model.say(t) }
        if model.ticker != nil && !Voice.shared.speaking { model.ticker = nil }
        // The gap between notes is counted in game time, which at 4x is a quarter as long as the
        // voice needs: while anything is being said, the next note is held back, and for three
        // real seconds after.
        if Voice.shared.speaking { sim.holdHints(for: 3 * max(1, model.speed)) }
        if let id = sim.hint, id != model.hintSpoken, model.hints, model.talk == nil, model.ticker == nil, let h = Story.hint[id] {
            model.hintSpoken = id
            Voice.shared.speak([Story.lineID(h.who, h.text)])
        }
        if !model.paused && model.summary == nil && !model.storyOpen {
            acc += dt * model.speed
            var n = 0
            while acc >= 0.1 && n < 8 { sim.step(0.1); acc -= 0.1; n += 1 }
        } else {
            sim.step(0)   // still apply queued commands while paused
        }
        sync(dt)
        hudAcc += dt
        if hudAcc >= 0.1 {
            hudAcc = 0
            model.battleTick &+= 1
            // A wipe ends the run; a win only offers the way out, and the party may stay on.
            if sim.outcome == nil { announcedEnd = false }
            else if !announcedEnd {
                announcedEnd = true
                if sim.outcome == .victory { model.victory = true } else { model.finishBattle() }
            }
        }
    }

    func sync(_ dt: Double) {
        let ctrl = sim.actor(sim.controlled)
        fog.isHidden = !Simulation.fogOfWar
        if vignette.size != size { vignette.size = size }
        syncProps()
        if Simulation.fogOfWar, sim.updateSight() || fog.texture == nil || fogMoving { redrawFog(dt) }
        var seen = Set<ActorID>()
        for a in sim.actors {
            seen.insert(a.id)
            let n: ActorNode
            if let e = nodes[a.id] { n = e } else {
                n = ActorNode(actor: a, tile: T)
                n.position = pt(a.pos)
                nodes[a.id] = n
                addChild(n)
            }
            n.isHidden = !sim.inSight(a)
            let target = pt(a.pos)
            let k = CGFloat(min(1, dt * 18))
            let dx = target.x - n.position.x, dy = target.y - n.position.y
            if a.alive && abs(dx) > 1.5 { n.body.xScale = dx > 0 ? -abs(n.body.xScale) : abs(n.body.xScale) }
            if abs(dx) + abs(dy) > 4 * T { n.position = target } else { n.position = CGPoint(x: n.position.x + dx * k, y: n.position.y + dy * k) }
            let moved = Double(hypot(dx * k, dy * k))
            if a.alive && moved > 0.25 && abs(dx) + abs(dy) <= 4 * T { n.walked += moved } else { n.walked = 0 }
            let wf = n.walked == 0 ? 0 : [1, 0, 2, 0][Int(n.walked / 7) % 4]
            if wf != n.step { n.step = wf; n.body.texture = n.frames[wf] }
            if !a.alive {
                if !n.fallen {
                    // Topple and fade, rather than blink from standing to lying.
                    n.fallen = true
                    n.zPosition = 5
                    n.body.removeAction(forKey: "lunge")
                    n.body.run(.rotate(toAngle: .pi / 2, duration: 0.22, shortestUnitArc: true))
                    n.run(.fadeAlpha(to: 0.35, duration: 0.5))
                }
                n.hpBar.isHidden = true; n.hpBack.isHidden = true; n.castBar.isHidden = true; n.castBack.isHidden = true; n.ring.isHidden = true; n.nose.isHidden = true; n.con.isHidden = true
                n.status.text = a.isCharacter ? "DEAD" : ""
                n.mark.isHidden = true
                continue
            }
            if n.fallen { n.fallen = false; n.removeAllActions(); n.body.zRotation = 0 }
            n.alpha = a.feigned ? 0.6 : a.hidden ? 0.4 : 1; n.zPosition = 10
            if a.feigned { n.body.zRotation = .pi / 2 } else if n.body.zRotation != 0 { n.body.zRotation = 0 }
            n.hpBar.isHidden = false; n.hpBack.isHidden = false
            n.mark.show(a)
            let f = CGFloat(max(0, min(1, a.hp / max(1, a.effMaxHP))))
            n.hpBar.xScale = f
            let friendly = sim.team(a) == .party
            n.hpBar.color = friendly ? (f > 0.5 ? .green : f > 0.25 ? .yellow : .red) : NSColor(red: 0.9, green: 0.2, blue: 0.2, alpha: 1)
            if let c = a.cast, c.done > c.start {
                n.castBar.isHidden = false; n.castBack.isHidden = false
                n.castBar.color = NSColor(red: 0.35, green: 0.85, blue: 1, alpha: 1)
                n.castBar.xScale = CGFloat(min(1, (sim.time - c.start) / (c.done - c.start)))
            } else if let rec = sim.recovery(a), a.isCharacter {
                // Recovering after a cast: the same bar, amber, draining instead of filling.
                n.castBar.isHidden = false; n.castBack.isHidden = false
                n.castBar.color = NSColor(red: 1, green: 0.62, blue: 0.15, alpha: 1)
                n.castBar.xScale = CGFloat(rec)
            } else { n.castBar.isHidden = true; n.castBack.isHidden = true }
            var tags: [String] = []
            if a.feigned { tags.append("FEIGN") }
            if a.sitting { tags.append("SIT") }
            if a.ducking { tags.append("DUCK") }
            if a.hidden { tags.append("HIDDEN") }
            if a.sneaking { tags.append("SNEAK") }
            if sim.isEnemyMob(a) {
                // Map y runs down the screen, so the arrow's y is flipped. It turns green when the
                // character you are driving could backstab this monster from where they stand.
                let fx = CGFloat(a.facing.x), fy = CGFloat(-a.facing.y)
                n.nose.isHidden = false
                n.nose.position = CGPoint(x: fx * n.reach, y: fy * n.reach)
                n.nose.zRotation = atan2(fy, fx)
                let stab = ctrl.map { $0.alive && $0.abilities.contains("backstab") && $0.target == a.id && sim.canBackstab($0, a) } ?? false
                n.nose.fillColor = stab ? NSColor(red: 0.3, green: 1, blue: 0.4, alpha: 0.95) : NSColor(white: 1, alpha: 0.6)
            } else { n.nose.isHidden = true }
            n.body.yScale = a.sitting ? 0.7 : a.ducking ? 0.8 : 1
            for k in [StatusKind.mez, .stun, .root, .snare, .fear, .charm, .lull, .slow] where a.has(k) { tags.append(k.short) }
            if a.ai == .fleeing { tags.append("FLEE") }
            n.status.text = tags.joined(separator: " ")
            n.body.alpha = a.has(.mez) ? 0.5 : 1
            if a.baseTeam == .enemy, let me = ctrl ?? sim.mainAssist, sim.team(a) == .enemy {
                n.con.isHidden = false
                switch Con(diff: a.level - me.level) {
                case .green: n.con.fillColor = NSColor(red: 0.2, green: 0.85, blue: 0.25, alpha: 1)
                case .lightBlue: n.con.fillColor = NSColor(red: 0.45, green: 0.85, blue: 1, alpha: 1)
                case .blue: n.con.fillColor = NSColor(red: 0.25, green: 0.4, blue: 1, alpha: 1)
                case .white: n.con.fillColor = .white
                case .yellow: n.con.fillColor = NSColor(red: 1, green: 0.9, blue: 0.15, alpha: 1)
                case .red: n.con.fillColor = NSColor(red: 1, green: 0.15, blue: 0.1, alpha: 1)
                }
            } else { n.con.isHidden = true }
            // Selection rings
            if a.id == sim.controlled { n.ring.isHidden = false; n.ring.strokeColor = .white }
            else if a.id == ctrl?.target { n.ring.isHidden = false; n.ring.strokeColor = friendly ? .green : .red }
            else if a === sim.assist { n.ring.isHidden = false; n.ring.strokeColor = .orange }
            else { n.ring.isHidden = true }
        }
        for (id, n) in nodes where !seen.contains(id) { n.removeFromParent(); nodes[id] = nil }

        for f in sim.fx {
            // Nothing floats up out of the dark.
            switch f {
            case .number(let id, _, _), .heal(let id, _), .text(let id, _): if nodes[id]?.isHidden ?? false { continue }
            case .beam(let a, let b, _): if (nodes[a]?.isHidden ?? false) || (nodes[b]?.isHidden ?? false) { continue }
            case .swing(let id, _, _): if nodes[id]?.isHidden ?? false { continue }
            case .sound, .found: break
            }
            show(f)
        }
        sim.fx.removeAll()

        campMarker.isHidden = sim.mode != .hold
        campMarker.position = pt(sim.camp)
        if let t = sim.actor(ctrl?.target), t.alive, sim.isEnemyMob(t), t.ai == .idle, sim.inSight(t), let tm = t.tmpl {
            aggroRing.isHidden = false
            aggroRing.position = pt(t.pos)
            let sc = CGFloat(t.has(.lull) ? 1.2 : tm.aggro) * T
            setRadius(aggroRing, sc)
            aggroRing.lineWidth = 1.5
        } else { aggroRing.isHidden = true }

        // Reach of the driven character's ranged opener, so you can walk up to the edge of it.
        if let c = ctrl, c.alive, !c.feigned, let n = nodes[c.id],
           let ab = (model.armed ?? c.queued?.ability).flatMap({ Abilities.all[$0] }) ?? BattleScene.rangedOpener(c) {
            let sc = CGFloat(ab.range) * T
            let t = sim.actor(c.target)
            let hostileTarget = t.map { $0.alive && sim.hostile(c, $0) } ?? false
            let inRange = hostileTarget && c.pos.dist(t!.pos) <= ab.range && sim.map.sees(c.pos, t!.pos)
            let col: NSColor = inRange ? NSColor(red: 0.3, green: 1, blue: 0.4, alpha: 0.9) : NSColor(white: 1, alpha: hostileTarget ? 0.55 : 0.25)
            rangeRing.isHidden = false
            rangeRing.position = n.position
            setRadius(rangeRing, sc)
            rangeRing.lineWidth = inRange ? 2.5 : 1.5
            rangeRing.strokeColor = col
            rangeLabel.isHidden = false
            rangeLabel.position = CGPoint(x: n.position.x, y: n.position.y - 62)
            rangeLabel.fontColor = col
            let pending = model.armed != nil ? "click a monster" : c.queued != nil ? "moving into range" : nil
            rangeLabel.text = pending.map { "\(ab.name): \($0)" } ?? (inRange ? "\(ab.name): in range" : hostileTarget ? "\(ab.name): \(Int((c.pos.dist(t!.pos) - ab.range).rounded(.up))) too far" : "\(ab.name) range")
        } else { rangeRing.isHidden = true; rangeLabel.isHidden = true }

        let focus = (ctrl ?? sim.mainAssist ?? sim.characters.first)?.pos ?? sim.start
        var fp = pt(focus)
        // Near an edge, keep the view inside the zone instead of showing half a screen of nothing.
        let mapW = CGFloat(sim.map.w) * T, mapH = CGFloat(sim.map.h) * T
        let halfW = size.width * cam.xScale / 2, halfH = size.height * cam.yScale / 2
        // Leave room for the party frames on the left and the ability bar along the bottom, so a
        // character standing in the corner is not hidden underneath them.
        let left = 200 * cam.xScale, bottom = 90 * cam.yScale
        fp.x = mapW + left <= halfW * 2 ? (mapW - left) / 2 : min(max(fp.x, halfW - left), mapW - halfW)
        fp.y = mapH + bottom <= halfH * 2 ? (mapH - bottom) / 2 : min(max(fp.y, halfH - bottom), mapH - halfH)
        let ck = CGFloat(min(1, dt * 4))
        cam.position = CGPoint(x: cam.position.x + (fp.x - cam.position.x) * ck, y: cam.position.y + (fp.y - cam.position.y) * ck)
    }

    func show(_ f: FX) {
        switch f {
        case .number(let id, let amt, let kind):
            guard let n = nodes[id], let a = sim.actor(id) else { return }
            let friendly = a.baseTeam == .party
            let color: NSColor = friendly ? .red : (kind == .spell ? BattleScene.look(spellOn[id] ?? .harm).pale : kind == .dot ? .orange : .white)
            float("\(Int(amt))", at: n.position, color: color, size: amt > 100 ? 15 : 12)
            switch kind {
            case .melee:
                slash(at: n.position, from: struckFrom[id] ?? CGPoint(x: n.position.x - 10, y: n.position.y + 6))
                burst(at: n.position, color: friendly ? nsColor(0xFF5040) : nsColor(0xFFE9A0), count: amt > 100 ? 7 : 4, reach: 14, size: 2.5, life: 0.22)
            case .spell:
                ripple(at: n.position, color: BattleScene.look(spellOn[id] ?? .harm).main, radius: 15)
            case .dot: break
            }
            if kind != .dot {
                // Flash and recoil on a hit.
                n.body.run(.sequence([.colorize(with: friendly ? .red : .white, colorBlendFactor: 0.75, duration: 0.03),
                                      .colorize(withColorBlendFactor: 0, duration: 0.18)]), withKey: "flash")
                n.run(.sequence([.scale(to: 1.12, duration: 0.04), .scale(to: 1, duration: 0.1)]), withKey: "recoil")
            }
            switch kind {
            case .melee: Audio.shared.play(friendly ? "hurt" : "hit")
            case .spell: Audio.shared.play("zap")
            case .dot: break
            }
        case .heal(let id, let amt):
            guard let n = nodes[id] else { return }
            float("+\(Int(amt))", at: n.position, color: .green, size: 12)
            mend(at: n.position)
            Audio.shared.play("heal", gap: 0.15)
        case .text(let id, let s):
            guard let n = nodes[id] else { return }
            let isXP = s.hasSuffix(" xp")
            float(s, at: CGPoint(x: n.position.x, y: n.position.y + (isXP ? 16 : 0)), color: isXP ? NSColor(red: 0.8, green: 0.55, blue: 1, alpha: 1) : .cyan, size: isXP ? 11 : 9)
            switch s {
            case "miss": Audio.shared.play("miss", gap: 0.12)
            case "resist", "immune": Audio.shared.play("resist")
            case "taunted": Audio.shared.play("taunt")
            case "charmed": Audio.shared.play("mez")
            case "CHARM BREAK": Audio.shared.play("charmbreak")
            case "feign death": Audio.shared.play("hurt")
            default: break
            }
        case .sound(let name):
            Audio.shared.play(name, gap: name == "aggro" ? 0.6 : 0.07)
        case .found(let name, let detail):
            // A quest item is not ordinary loot: its own chime, gold sparks over whoever leads, and a banner.
            Audio.shared.play("questitem", gap: 0.3)
            model.announce(Found(title: name, detail: detail, kind: .questItem))
            if let n = (sim.controlled.flatMap { nodes[$0] } ?? sim.characters.first.flatMap { nodes[$0.id] }) {
                burst(at: n.position, color: nsColor(0xFFD24A), count: 12, reach: 26, size: 3, life: 0.5)
                float(name, at: CGPoint(x: n.position.x, y: n.position.y + 22), color: nsColor(0xFFD24A), size: 12)
            }
        case .swing(let a, let b, let ranged):
            // A short lunge at whoever is being hit.
            guard let na = nodes[a], let nb = nodes[b] else { return }
            struckFrom[b] = na.position
            if ranged { shot(from: na.position, to: nb.position) }
            let dx = nb.position.x - na.position.x, dy = nb.position.y - na.position.y, d = max(1, hypot(dx, dy))
            let reach = min(7, d * 0.3)
            let out = SKAction.moveBy(x: dx / d * reach, y: dy / d * reach, duration: 0.05), back = SKAction.moveBy(x: -dx / d * reach, y: -dy / d * reach, duration: 0.12)
            out.timingMode = .easeOut; back.timingMode = .easeIn
            if na.body.action(forKey: "lunge") == nil { na.body.run(.sequence([out, back]), withKey: "lunge") }
        case .beam(let a, let b, let hue):
            guard let na = nodes[a], let nb = nodes[b] else { return }
            spellOn[b] = hue
            bolt(from: CGPoint(x: na.position.x, y: na.position.y + 6), to: nb.position, hue: hue)
        }
    }

    /// A number or a word that pops up off someone and drifts away, edged in black so it reads on any ground.
    func float(_ s: String, at p: CGPoint, color: NSColor, size: CGFloat) {
        let l = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
        l.text = s; l.fontSize = size; l.fontColor = color; l.zPosition = 30
        for (dx, dy) in [(1, -1), (-1, -1), (1, 1), (-1, 1)] as [(CGFloat, CGFloat)] {
            let e = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
            e.text = s; e.fontSize = size; e.fontColor = NSColor(white: 0, alpha: 0.8); e.zPosition = -1
            e.position = CGPoint(x: dx, y: dy)
            l.addChild(e)
        }
        l.position = CGPoint(x: p.x + CGFloat.random(in: -10...10), y: p.y + 18)
        l.setScale(0.6)
        addChild(l)
        let pop = SKAction.sequence([.scale(to: 1.25, duration: 0.07), .scale(to: 1, duration: 0.1)])
        let drift = SKAction.sequence([.moveBy(x: 0, y: 12, duration: 0.35), .group([.moveBy(x: 0, y: 18, duration: 0.6), .fadeOut(withDuration: 0.6)])])
        l.run(.sequence([.group([pop, drift]), .removeFromParent()]))
    }

    /// Scaling a small SKShapeNode up blurs it badly, so rings are rebuilt at their true size instead.
    func setRadius(_ n: SKShapeNode, _ r: CGFloat) {
        if n.name == "\(r)" { return }
        n.name = "\(r)"
        n.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r), transform: nil)
    }

    /// The first ranged single-target ability the character knows: Throw Stone for a monk, a nuke for a caster.
    static func rangedOpener(_ a: Actor) -> Ability? {
        a.abilities.lazy.compactMap { Abilities.all[$0] }.first { $0.target == .enemy && $0.range >= 6 }
    }

    // MARK: Input

    func actorAt(_ p: CGPoint, alive: Bool = true) -> Actor? {
        let v = vec(p)
        return sim.actors.filter { $0.alive == alive && sim.inSight($0) && $0.pos.dist(v) <= $0.radius + 0.35 }
            .min { $0.pos.dist(v) < $1.pos.dist(v) }
    }

    func hoverActor() -> Actor? {
        guard let view = view, let w = view.window else { return nil }
        let p = convertPoint(fromView: view.convert(w.mouseLocationOutsideOfEventStream, from: nil))
        return actorAt(p) ?? actorAt(p, alive: false)
    }

    override func mouseDown(with e: NSEvent) {
        if e.modifierFlags.contains(.control) { rightDown(e); return }
        let p = e.location(in: self)
        guard let a = actorAt(p) else {
            if let pr = propAt(p), let c = sim.actor(sim.controlled) { sim.enqueue(.use(c.id, pr.id)) }
            return
        }
        if let id = model.armed, let c = sim.actor(sim.controlled), c.alive, sim.hostile(c, a) {
            model.armed = nil
            sim.enqueue(.target(c.id, a.id))
            sim.enqueue(.cast(c.id, id, a.id))
            return
        }
        // Shift-click a party member to target them (for heals and buffs) instead of driving them.
        if e.modifierFlags.contains(.shift), let c = sim.actor(sim.controlled) { sim.enqueue(.target(c.id, a.id)); return }
        if a.isCharacter { model.armed = nil; sim.enqueue(.control(a.id)) }
        else if let c = sim.actor(sim.controlled) { sim.enqueue(.target(c.id, a.id)) }
    }

    func rightDown(_ e: NSEvent) {
        guard let c = sim.actor(sim.controlled), c.alive else { return }
        model.armed = nil
        let p = e.location(in: self)
        if let a = actorAt(p), sim.hostile(c, a) {
            sim.enqueue(.target(c.id, a.id))      // targets only: attacking is the Q key
        } else if let pr = propAt(p) {
            sim.enqueue(.use(c.id, pr.id))
        } else {
            sim.enqueue(.move(c.id, vec(p)))
            moveMarker.position = p; moveMarker.alpha = 1
            moveMarker.run(.fadeOut(withDuration: 0.5))
        }
    }

    // MARK: Objects in the zone

    /// The way out: two white posts and a pale band between them, across the far end of the passage the party came in by.
    func addZoneLine() {
        let n = SKNode()
        n.position = pt(sim.exit); n.zPosition = 1.5
        let band = SKShapeNode()
        band.fillColor = NSColor(white: 1, alpha: 0.16); band.strokeColor = NSColor(white: 1, alpha: 0.45); band.lineWidth = 1
        band.path = CGPath(roundedRect: CGRect(x: -T * 0.25, y: -T * 1.5, width: T * 0.5, height: T * 3), cornerWidth: 2, cornerHeight: 2, transform: nil)
        n.addChild(band)
        for y in [-T * 1.45, T * 1.2] {
            let sh = SKShapeNode(ellipseOf: CGSize(width: T * 0.5, height: T * 0.2))
            sh.fillColor = NSColor(white: 0, alpha: 0.35); sh.strokeColor = .clear; sh.position = CGPoint(x: 0, y: y)
            n.addChild(sh)
            let post = SKShapeNode(rect: CGRect(x: -T * 0.11, y: y, width: T * 0.22, height: T * 0.95), cornerRadius: 1.5)
            post.fillColor = nsColor(0xECE8DC); post.strokeColor = nsColor(0x55524A); post.lineWidth = 1
            n.addChild(post)
        }
        // Past the posts the path goes on and is lost to sight before the edge of the map.
        let far = Int(Layout.beyond)
        for i in 0..<far {
            let shade = SKSpriteNode(color: NSColor(white: 0, alpha: 0.9 - 0.7 * CGFloat(i) / CGFloat(far)), size: CGSize(width: T, height: T * 3))
            shade.position = CGPoint(x: (CGFloat(i) + 0.5 - CGFloat(Layout.beyond)) * T, y: 0); shade.zPosition = -0.1
            n.addChild(shade)
        }
        let l = SKLabelNode(fontNamed: "HelveticaNeue-Medium")
        l.text = "Zone line"; l.fontSize = 8; l.fontColor = NSColor(white: 1, alpha: 0.75)
        l.verticalAlignmentMode = .center; l.horizontalAlignmentMode = .left; l.position = CGPoint(x: T * 0.5, y: 0)
        n.addChild(l)
        addChild(n)
    }

    func addProps() {
        for p in sim.props {
            let n = SKNode()
            n.position = pt(p.pos); n.zPosition = 6
            if p.kind == .door {
                let xs = p.tiles.map { $0 % sim.map.w }, ys = p.tiles.map { $0 / sim.map.w }
                let size = CGSize(width: CGFloat((xs.max() ?? 0) - (xs.min() ?? 0) + 1) * T, height: CGFloat((ys.max() ?? 0) - (ys.min() ?? 0) + 1) * T)
                let r = SKShapeNode(rectOf: size, cornerRadius: 3)
                r.fillColor = nsColor(0x6B4A2B); r.strokeColor = nsColor(0x2A1A0C); r.lineWidth = 2
                n.addChild(r)
                // Planks, and a band of iron across them.
                let along = size.width >= size.height
                let count = max(2, Int((along ? size.width : size.height) / 8))
                for i in 1..<count {
                    let at = -(along ? size.width : size.height) / 2 + CGFloat(i) * (along ? size.width : size.height) / CGFloat(count)
                    let l = SKSpriteNode(color: nsColor(0x3E2A16), size: along ? CGSize(width: 1.5, height: size.height - 4) : CGSize(width: size.width - 4, height: 1.5))
                    l.position = along ? CGPoint(x: at, y: 0) : CGPoint(x: 0, y: at)
                    n.addChild(l)
                }
                let band = SKSpriteNode(color: nsColor(0x8A8E94), size: along ? CGSize(width: size.width - 3, height: 3) : CGSize(width: 3, height: size.height - 3))
                n.addChild(band)
            } else {
                // Things that burn throw firelight when set; the rest only shine a little.
                let burns = p.kind == .brazier || p.kind == .candle
                let glow = burns ? firelight(radius: T * (p.kind == .brazier ? 3.2 : 2.2), color: nsColor(0xFF9A3A), strength: 0.5)
                                 : firelight(radius: T * 1.3, color: nsColor(0xFFC860), strength: 0.3)
                glow.name = "glow"; glow.zPosition = -1; glow.isHidden = true
                n.addChild(glow)
                let sh = SKShapeNode(ellipseOf: CGSize(width: T * 0.75, height: T * 0.25))
                sh.fillColor = NSColor(white: 0, alpha: 0.3); sh.strokeColor = .clear; sh.position = CGPoint(x: 0, y: -T * 0.36); sh.zPosition = -0.5
                if p.kind != .plate { n.addChild(sh) }
                let art = SKSpriteNode(texture: PropArt.texture(p.kind, lit: false, talk: p.talk))
                art.size = CGSize(width: T * 1.15, height: T * 1.15); art.name = "art"
                n.addChild(art)
            }
            let l = SKLabelNode(fontNamed: "HelveticaNeue-Medium")
            l.text = p.name; l.fontSize = 8; l.fontColor = NSColor(white: 1, alpha: 0.75)
            l.verticalAlignmentMode = .top; l.position = CGPoint(x: 0, y: -T * 0.5)
            n.addChild(l)
            propNodes[p.id] = n
            addChild(n)
        }
    }

    func syncProps() {
        for p in sim.props {
            guard let n = propNodes[p.id] else { continue }
            if p.kind == .door { n.isHidden = p.on; continue }
            // Things that are part of a puzzle glow while they are set; a chest or sign only dims once used.
            let lit = (p.on || allLit) && ![.chest, .sign, .person, .cage].contains(p.kind)
            (n.childNode(withName: "art") as? SKSpriteNode)?.texture = PropArt.texture(p.kind, lit: lit, talk: p.talk)
            n.childNode(withName: "glow")?.isHidden = !lit
            n.alpha = p.on && p.kind == .chest ? 0.5 : 1
        }
    }

    func propAt(_ p: CGPoint) -> Prop? {
        let v = vec(p)
        return sim.props.filter { !($0.kind == .door && $0.on) && $0.pos.dist(v) <= ($0.kind == .door ? 1.3 : 0.65) && model.known($0) }
            .min { $0.pos.dist(v) < $1.pos.dist(v) }
    }

    /// Developer aid: `TrainToZone --shot <scenario id> out.png [seconds]` lets a stock party fight by
    /// itself for a while, then writes what the battle looks like to a file and exits. No window.
    /// Add `--fog` to keep the fog of war, `--lit` to light every brazier and candle.
    static func writeShot(_ id: String, to path: String, after seconds: Double) {
        guard let s = World.scenario(id) else { print("No scenario \(id)"); return }
        let classes: [ClassKind] = s.classes.isEmpty ? [.warrior, .cleric, .wizard, .enchanter] : s.classes
        let party = classes.map { Character(name: $0.info.name, cls: $0, level: s.levels.lowerBound + 1) }
        let model = AppModel()
        let sim = Simulation(scenario: s, party: party, seed: 7)
        Audio.shared.muted = true
        // `--fog` leaves the dark on; `--lit` sets every object, to look at the firelight.
        Simulation.fogOfWar = CommandLine.arguments.contains("--fog")
        let scene = BattleScene(model: model, sim: sim)
        scene.allLit = CommandLine.arguments.contains("--lit")
        scene.size = CGSize(width: 1200, height: 800)
        let view = SKView(frame: CGRect(x: 0, y: 0, width: 1200, height: 800))
        view.presentScene(scene)
        // The warrior goes for the nearest monster so there is a fight to look at.
        scene.update(0.9)
        if let w = sim.characters.first, let m = sim.actors.filter({ sim.isEnemyMob($0) }).min(by: { $0.pos.dist(w.pos) < $1.pos.dist(w.pos) }) {
            sim.enqueue(.control(w.id)); sim.enqueue(.attack(w.id, m.id))
        }
        var t = 1.0
        while t < 1 + seconds { scene.update(t); t += 0.1 }
        guard let cg = view.texture(from: scene)?.cgImage() else { print("Could not render"); return }
        try? NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    func scroll(_ e: NSEvent) {
        let s = cam.xScale * (1 + e.scrollingDeltaY * -0.01)
        cam.setScale(max(0.4, min(2.5, s)))
    }
}
