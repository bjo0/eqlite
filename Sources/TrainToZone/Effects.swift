import AppKit
import GameCore
import SpriteKit

/// What a blow, a spell or a heal looks like. Everything is small square motes, the same grain as
/// the sprites, made and thrown away on the spot.
extension BattleScene {
    func mote(_ c: NSColor, _ s: CGFloat, at p: CGPoint, z: CGFloat = 25) -> SKSpriteNode {
        let n = SKSpriteNode(color: c, size: CGSize(width: s, height: s))
        n.position = p; n.zPosition = z
        addChild(n)
        return n
    }

    /// Motes thrown outward from a point.
    func burst(at p: CGPoint, color: NSColor, count: Int, reach: CGFloat, size: CGFloat = 3, life: Double = 0.3) {
        for i in 0..<count {
            let a = CGFloat(i) / CGFloat(count) * 2 * .pi + CGFloat.random(in: -0.4...0.4)
            let d = reach * CGFloat.random(in: 0.5...1)
            let n = mote(i % 3 == 0 ? .white : color, size, at: p)
            let fly = SKAction.moveBy(x: cos(a) * d, y: sin(a) * d, duration: life)
            fly.timingMode = .easeOut
            n.run(.sequence([.group([fly, .sequence([.wait(forDuration: life * 0.5), .fadeOut(withDuration: life * 0.5)])]), .removeFromParent()]))
        }
    }

    /// A ring that opens and fades: a spell landing.
    func ripple(at p: CGPoint, color: NSColor, radius: CGFloat) {
        let r = SKShapeNode(circleOfRadius: radius)
        r.strokeColor = color; r.lineWidth = 2.5; r.fillColor = color.withAlphaComponent(0.15); r.zPosition = 24
        r.position = p; r.setScale(0.25)
        addChild(r)
        r.run(.sequence([.group([.scale(to: 1, duration: 0.25), .fadeOut(withDuration: 0.28)]), .removeFromParent()]))
    }

    /// A bolt that flies from one to the other, shedding a trail, and bursts where it lands.
    func bolt(from a: CGPoint, to b: CGPoint, color: NSColor) {
        let d = hypot(b.x - a.x, b.y - a.y)
        let time = Double(min(0.3, max(0.1, d / 900)))
        let head = mote(.white, 5, at: a, z: 26)
        let glow = SKSpriteNode(color: color, size: CGSize(width: 9, height: 9))
        glow.alpha = 0.6; glow.zPosition = -1
        head.addChild(glow)
        head.zRotation = .pi / 4
        let steps = max(3, Int(d / 12))
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let p = CGPoint(x: a.x + (b.x - a.x) * t + CGFloat.random(in: -2...2), y: a.y + (b.y - a.y) * t + CGFloat.random(in: -2...2))
            run(.sequence([.wait(forDuration: time * Double(t)), .run { [weak self] in
                guard let self = self else { return }
                let m = self.mote(color, 3, at: p, z: 24)
                m.run(.sequence([.group([.fadeOut(withDuration: 0.25), .scale(to: 0.3, duration: 0.25)]), .removeFromParent()]))
            }]))
        }
        head.run(.sequence([.move(to: b, duration: time), .run { [weak self] in
            self?.burst(at: b, color: color, count: 7, reach: 16)
            self?.ripple(at: b, color: color, radius: 14)
        }, .removeFromParent()]))
    }

    /// An arrow or a thrown stone: a dash that crosses the gap.
    func shot(from a: CGPoint, to b: CGPoint) {
        let n = SKSpriteNode(color: nsColor(0xE8DCC0), size: CGSize(width: 9, height: 2))
        n.position = a; n.zPosition = 26; n.zRotation = atan2(b.y - a.y, b.x - a.x)
        addChild(n)
        n.run(.sequence([.move(to: b, duration: Double(min(0.22, max(0.07, hypot(b.x - a.x, b.y - a.y) / 1100)))), .removeFromParent()]))
    }

    /// A short bright arc across the one struck.
    func slash(at p: CGPoint, from a: CGPoint) {
        let ang = atan2(p.y - a.y, p.x - a.x)
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: 13, startAngle: -0.9, endAngle: 0.9, clockwise: false)
        let s = SKShapeNode(path: path)
        s.strokeColor = .white; s.lineWidth = 3; s.lineCap = .round; s.zPosition = 24
        s.position = CGPoint(x: p.x - cos(ang) * 8, y: p.y - sin(ang) * 8); s.zRotation = ang
        addChild(s)
        s.run(.sequence([.group([.fadeOut(withDuration: 0.16), .scale(to: 1.35, duration: 0.16)]), .removeFromParent()]))
    }

    /// Green motes drifting up off someone healed.
    func mend(at p: CGPoint) {
        for i in 0..<6 {
            let n = mote(i % 2 == 0 ? nsColor(0x7CFF9A) : nsColor(0xD8FFE0), 3, at: CGPoint(x: p.x + CGFloat.random(in: -12...12), y: p.y + CGFloat.random(in: -10...6)))
            n.alpha = 0
            n.run(.sequence([.wait(forDuration: Double(i) * 0.04), .fadeIn(withDuration: 0.05),
                             .group([.moveBy(x: 0, y: 22, duration: 0.6), .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
        }
    }
}

/// Small lights circling someone who is held by a spell: you can read a mesmerized camp without
/// reading the labels.
final class StatusMark: SKNode {
    private var shown: StatusKind?
    private let dots: [SKSpriteNode] = (0..<3).map { _ in SKSpriteNode(color: .white, size: CGSize(width: 3, height: 3)) }
    private let band = SKShapeNode()

    init(radius r: CGFloat) {
        super.init()
        for (i, d) in dots.enumerated() {
            let a = CGFloat(i) / 3 * 2 * .pi
            d.position = CGPoint(x: cos(a) * r, y: sin(a) * r * 0.45)
            addChild(d)
        }
        band.path = CGPath(ellipseIn: CGRect(x: -r, y: -r * 0.4, width: r * 2, height: r * 0.8), transform: nil)
        band.fillColor = .clear; band.lineWidth = 2
        addChild(band)
        isHidden = true
        // The lights run round an ellipse: turning the node would tilt it, so each is walked along the path.
        for (i, d) in dots.enumerated() {
            let p = CGMutablePath()
            p.addEllipse(in: CGRect(x: -r, y: -r * 0.45, width: r * 2, height: r * 0.9))
            let go = SKAction.follow(p, asOffset: false, orientToPath: false, duration: 1.8)
            d.run(.sequence([.wait(forDuration: Double(i) * 0.6), .repeatForever(go)]))
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    static let colors: [(StatusKind, UInt32, Bool)] = [(.mez, 0xC79BFF, true), (.stun, 0xFFE25A, true), (.charm, 0xFF8AC8, true),
                                                      (.fear, 0xB0B8C0, true), (.root, 0x7BC65A, false), (.snare, 0x8A6A3A, false)]

    /// The strongest hold on the actor decides the mark: circling lights for the mind, a band at the feet for the legs.
    func show(_ a: Actor) {
        let k = StatusMark.colors.first { a.has($0.0) }
        if k?.0 == shown { return }
        shown = k?.0
        guard let (_, hex, lights) = k else { isHidden = true; return }
        isHidden = false
        for d in dots { d.isHidden = !lights; d.color = nsColor(hex) }
        band.isHidden = lights
        band.strokeColor = nsColor(hex, 0.9)
    }
}
