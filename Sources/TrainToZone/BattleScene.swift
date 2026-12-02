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
    let body: SKShapeNode
    let label = SKLabelNode(fontNamed: "Menlo-Bold")
    let nameLabel = SKLabelNode(fontNamed: "HelveticaNeue-Medium")
    let status = SKLabelNode(fontNamed: "Menlo-Bold")
    let hpBack = SKSpriteNode(color: NSColor(white: 0, alpha: 0.7), size: CGSize(width: 30, height: 4))
    let hpBar = SKSpriteNode(color: .green, size: CGSize(width: 30, height: 4))
    let castBar = SKSpriteNode(color: .cyan, size: CGSize(width: 30, height: 3))
    let ring = SKShapeNode(circleOfRadius: 16)

    init(actor a: Actor, tile: CGFloat) {
        let r = CGFloat(a.radius) * tile
        let isMob = a.baseTeam == .enemy
        if !isMob {
            body = SKShapeNode(circleOfRadius: r)
        } else {
            let p = CGMutablePath()
            switch a.kind ?? .humanoid {
            case .animal:
                p.move(to: CGPoint(x: 0, y: r * 1.2)); p.addLine(to: CGPoint(x: r * 1.1, y: -r * 0.8)); p.addLine(to: CGPoint(x: -r * 1.1, y: -r * 0.8))
            case .undead, .summoned:
                p.move(to: CGPoint(x: 0, y: r * 1.25)); p.addLine(to: CGPoint(x: r * 1.05, y: 0)); p.addLine(to: CGPoint(x: 0, y: -r * 1.25)); p.addLine(to: CGPoint(x: -r * 1.05, y: 0))
            case .dragon:
                for i in 0..<6 {
                    let a = CGFloat(i) / 6 * 2 * .pi
                    let pt = CGPoint(x: cos(a) * r * 1.1, y: sin(a) * r * 1.1)
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            default:
                p.addRect(CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
            }
            p.closeSubpath()
            body = SKShapeNode(path: p)
        }
        super.init()
        body.fillColor = nsColor(a.color)
        body.strokeColor = a.named ? .yellow : NSColor(white: 0, alpha: 0.8)
        body.lineWidth = a.named ? 2.5 : 1.5
        addChild(body)

        ring.strokeColor = .white; ring.lineWidth = 2; ring.fillColor = .clear; ring.isHidden = true
        ring.setScale(max(1, r / 12))
        addChild(ring)

        label.fontSize = isMob ? 10 : 9
        label.verticalAlignmentMode = .center
        label.fontColor = isMob ? .white : .black
        label.text = a.character?.cls.info.short ?? (a.tmpl != nil ? "\(a.level)" : "pet")
        addChild(label)

        nameLabel.fontSize = 9; nameLabel.fontColor = a.named ? .yellow : NSColor(white: 1, alpha: 0.85)
        nameLabel.position = CGPoint(x: 0, y: r + 10)
        nameLabel.text = (a.isCharacter || a.named) ? a.name : ""
        addChild(nameLabel)

        status.fontSize = 8; status.fontColor = .cyan
        status.position = CGPoint(x: 0, y: -r - 12)
        addChild(status)

        for b in [hpBack, hpBar, castBar] { b.anchorPoint = CGPoint(x: 0, y: 0.5); addChild(b) }
        hpBack.position = CGPoint(x: -15, y: r + 5); hpBar.position = hpBack.position
        castBar.position = CGPoint(x: -15, y: r + 1); castBar.isHidden = true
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
    var announcedEnd = false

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
        addChild(mapSprite())
        campMarker.strokeColor = NSColor(white: 1, alpha: 0.35); campMarker.fillColor = NSColor(white: 1, alpha: 0.04)
        campMarker.lineWidth = 1.5; campMarker.zPosition = 2; campMarker.isHidden = true
        addChild(campMarker)
        aggroRing.strokeColor = NSColor(red: 1, green: 0.3, blue: 0.2, alpha: 0.5); aggroRing.fillColor = NSColor(red: 1, green: 0, blue: 0, alpha: 0.05)
        aggroRing.lineWidth = 1 / 40; aggroRing.zPosition = 3; aggroRing.isHidden = true
        addChild(aggroRing)
        moveMarker.strokeColor = .white; moveMarker.fillColor = .clear; moveMarker.zPosition = 4; moveMarker.alpha = 0
        addChild(moveMarker)
        camera = cam
        cam.position = pt(sim.start)
        cam.setScale(0.9)
        addChild(cam)
    }

    func mapSprite() -> SKSpriteNode {
        let m = sim.map, px = 16
        let ctx = CGContext(data: nil, width: m.w * px, height: m.h * px, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let floor = nsColor(sim.scenario.floor), wall = nsColor(sim.scenario.wall)
        var rng = RNG(seed: 7)
        for y in 0..<m.h {
            for x in 0..<m.w {
                let open = m.ok(x, y)
                let shade = CGFloat(rng.range(-0.035, 0.035))
                let base = open ? floor : wall
                let c = NSColor(srgbRed: max(0, base.redComponent + shade), green: max(0, base.greenComponent + shade), blue: max(0, base.blueComponent + shade), alpha: 1)
                ctx.setFillColor(c.cgColor)
                let r = CGRect(x: x * px, y: (m.h - 1 - y) * px, width: px, height: px)
                ctx.fill(r)
                if !open && m.ok(x, y + 1) {
                    ctx.setFillColor(NSColor(white: 0, alpha: 0.35).cgColor)
                    ctx.fill(CGRect(x: x * px, y: (m.h - 1 - y) * px, width: px, height: 4))
                }
            }
        }
        let tex = SKTexture(cgImage: ctx.makeImage()!)
        tex.filteringMode = .nearest
        let s = SKSpriteNode(texture: tex, size: CGSize(width: CGFloat(m.w) * T, height: CGFloat(m.h) * T))
        s.anchorPoint = .zero
        s.zPosition = 0
        return s
    }

    // MARK: Frame

    override func update(_ now: TimeInterval) {
        let dt = last == 0 ? 0 : min(0.1, now - last)
        last = now
        if !model.paused && model.summary == nil {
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
            if sim.outcome != nil && !announcedEnd { announcedEnd = true; model.finishBattle() }
        }
    }

    func sync(_ dt: Double) {
        let ctrl = sim.actor(sim.controlled)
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
            let target = pt(a.pos)
            let k = CGFloat(min(1, dt * 18))
            let dx = target.x - n.position.x, dy = target.y - n.position.y
            if abs(dx) + abs(dy) > 4 * T { n.position = target } else { n.position = CGPoint(x: n.position.x + dx * k, y: n.position.y + dy * k) }
            if !a.alive {
                n.alpha = 0.3; n.zPosition = 5; n.zRotation = .pi / 2
                n.hpBar.isHidden = true; n.hpBack.isHidden = true; n.castBar.isHidden = true; n.ring.isHidden = true
                n.status.text = a.isCharacter ? "DEAD" : ""
                continue
            }
            n.alpha = a.feigned ? 0.55 : 1; n.zPosition = 10; n.zRotation = a.feigned ? .pi / 2 : 0
            n.hpBar.isHidden = false; n.hpBack.isHidden = false
            let f = CGFloat(max(0, min(1, a.hp / max(1, a.effMaxHP))))
            n.hpBar.xScale = f
            let friendly = sim.team(a) == .party
            n.hpBar.color = friendly ? (f > 0.5 ? .green : f > 0.25 ? .yellow : .red) : NSColor(red: 0.9, green: 0.2, blue: 0.2, alpha: 1)
            if let c = a.cast, c.done > c.start {
                n.castBar.isHidden = false
                n.castBar.xScale = CGFloat(min(1, (sim.time - c.start) / (c.done - c.start)))
            } else { n.castBar.isHidden = true }
            var tags: [String] = []
            if a.feigned { tags.append("FEIGN") }
            for k in [StatusKind.mez, .stun, .root, .snare, .fear, .charm, .lull, .slow] where a.has(k) { tags.append(k.short) }
            if a.ai == .fleeing { tags.append("FLEE") }
            n.status.text = tags.joined(separator: " ")
            n.body.alpha = a.has(.mez) ? 0.5 : 1
            // Selection rings
            if a.id == sim.controlled { n.ring.isHidden = false; n.ring.strokeColor = .white }
            else if a.id == ctrl?.target { n.ring.isHidden = false; n.ring.strokeColor = .red }
            else if a === sim.assist { n.ring.isHidden = false; n.ring.strokeColor = .orange }
            else { n.ring.isHidden = true }
        }
        for (id, n) in nodes where !seen.contains(id) { n.removeFromParent(); nodes[id] = nil }

        for f in sim.fx { show(f) }
        sim.fx.removeAll()

        campMarker.isHidden = sim.mode != .hold
        campMarker.position = pt(sim.camp)
        if let t = sim.actor(ctrl?.target), t.alive, sim.isEnemyMob(t), t.ai == .idle, let tm = t.tmpl {
            aggroRing.isHidden = false
            aggroRing.position = pt(t.pos)
            let sc = CGFloat(t.has(.lull) ? 1.2 : tm.aggro) * T
            aggroRing.setScale(sc)
            aggroRing.lineWidth = 1.5 / sc
        } else { aggroRing.isHidden = true }

        let focus = (ctrl ?? sim.mainAssist ?? sim.characters.first)?.pos ?? sim.start
        let fp = pt(focus)
        let ck = CGFloat(min(1, dt * 4))
        cam.position = CGPoint(x: cam.position.x + (fp.x - cam.position.x) * ck, y: cam.position.y + (fp.y - cam.position.y) * ck)
    }

    func show(_ f: FX) {
        switch f {
        case .number(let id, let amt, let kind):
            guard let n = nodes[id], let a = sim.actor(id) else { return }
            let friendly = a.baseTeam == .party
            let color: NSColor = friendly ? .red : (kind == .spell ? .yellow : kind == .dot ? .orange : .white)
            float("\(Int(amt))", at: n.position, color: color, size: amt > 100 ? 15 : 12)
        case .heal(let id, let amt):
            guard let n = nodes[id] else { return }
            float("+\(Int(amt))", at: n.position, color: .green, size: 12)
        case .text(let id, let s):
            guard let n = nodes[id] else { return }
            float(s, at: n.position, color: .cyan, size: 9)
        case .beam(let a, let b, let hostile):
            guard let na = nodes[a], let nb = nodes[b] else { return }
            let p = CGMutablePath(); p.move(to: na.position); p.addLine(to: nb.position)
            let l = SKShapeNode(path: p)
            l.strokeColor = hostile ? NSColor(red: 1, green: 0.6, blue: 0.2, alpha: 0.9) : NSColor(red: 0.4, green: 1, blue: 0.6, alpha: 0.9)
            l.lineWidth = 2; l.zPosition = 20
            addChild(l)
            l.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
        }
    }

    func float(_ s: String, at p: CGPoint, color: NSColor, size: CGFloat) {
        let l = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
        l.text = s; l.fontSize = size; l.fontColor = color; l.zPosition = 30
        l.position = CGPoint(x: p.x + CGFloat.random(in: -10...10), y: p.y + 18)
        addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: 28, duration: 0.9), .fadeOut(withDuration: 0.9)]), .removeFromParent()]))
    }

    // MARK: Input

    func actorAt(_ p: CGPoint, alive: Bool = true) -> Actor? {
        let v = vec(p)
        return sim.actors.filter { $0.alive == alive && $0.pos.dist(v) <= $0.radius + 0.35 }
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
        guard let a = actorAt(p) else { return }
        if a.isCharacter { sim.enqueue(.control(a.id)) }
        else if let c = sim.actor(sim.controlled) { sim.enqueue(.target(c.id, a.id)) }
    }

    func rightDown(_ e: NSEvent) {
        guard let c = sim.actor(sim.controlled), c.alive else { return }
        let p = e.location(in: self)
        if let a = actorAt(p), sim.hostile(c, a) {
            sim.enqueue(.attack(c.id, a.id))
        } else {
            sim.enqueue(.move(c.id, vec(p)))
            moveMarker.position = p; moveMarker.alpha = 1
            moveMarker.run(.fadeOut(withDuration: 0.5))
        }
    }

    func scroll(_ e: NSEvent) {
        let s = cam.xScale * (1 + e.scrollingDeltaY * -0.01)
        cam.setScale(max(0.4, min(2.5, s)))
    }
}
