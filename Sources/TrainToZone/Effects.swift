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

    /// Two colours for each kind of spell, and how its trail behaves: embers rise off fire, frost
    /// falls, poison drips, and a spell on the mind winds its way across.
    static func look(_ h: Hue) -> (main: NSColor, pale: NSColor, drift: CGFloat, wind: CGFloat) {
        switch h {
        case .fire: return (nsColor(0xFF7A1E), nsColor(0xFFE27A), 14, 0)
        case .cold: return (nsColor(0x6FC8FF), nsColor(0xE8F8FF), -10, 0)
        case .magic: return (nsColor(0xA070FF), nsColor(0xE2D4FF), 0, 0)
        case .poison: return (nsColor(0x58D83C), nsColor(0xC8FF8A), -16, 0)
        case .disease: return (nsColor(0xB8A03A), nsColor(0x7A8A2E), -6, 0)
        case .mind: return (nsColor(0xFF7AD0), nsColor(0xFFD8F2), 0, 7)
        case .bind: return (nsColor(0x7BC65A), nsColor(0x8A6A3A), -4, 0)
        case .harm: return (nsColor(0xFF9A30), nsColor(0xFFE0B0), 0, 0)
        case .mend: return (nsColor(0x66FF99), nsColor(0xD8FFE0), 10, 0)
        case .aid: return (nsColor(0xFFD86A), nsColor(0xB8ECFF), 6, 4)
        }
    }

    /// A bolt that flies from one to the other, shedding a trail, and bursts where it lands.
    func bolt(from a: CGPoint, to b: CGPoint, hue: Hue) {
        let (color, pale, drift, wind) = BattleScene.look(hue)
        let d = hypot(b.x - a.x, b.y - a.y)
        let time = Double(min(0.3, max(0.1, d / 900)))
        let head = mote(.white, hue == .cold ? 4 : 5, at: a, z: 26)
        let glow = SKSpriteNode(color: color, size: CGSize(width: 10, height: 10))
        glow.alpha = 0.6; glow.zPosition = -1; glow.blendMode = .add
        head.addChild(glow)
        head.zRotation = .pi / 4
        let nx = d > 0 ? -(b.y - a.y) / d : 0, ny = d > 0 ? (b.x - a.x) / d : 0
        let steps = max(3, Int(d / 10))
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let sway = wind * sin(t * .pi * 4)
            let p = CGPoint(x: a.x + (b.x - a.x) * t + nx * sway + CGFloat.random(in: -2...2),
                            y: a.y + (b.y - a.y) * t + ny * sway + CGFloat.random(in: -2...2))
            run(.sequence([.wait(forDuration: time * Double(t)), .run { [weak self] in
                guard let self = self else { return }
                let m = self.mote(i % 3 == 0 ? pale : color, hue == .cold ? 2.5 : 3, at: p, z: 24)
                if hue == .cold || hue == .magic { m.zRotation = .pi / 4 }
                let life = drift == 0 ? 0.25 : 0.45
                m.run(.sequence([.group([.fadeOut(withDuration: life), .scale(to: 0.3, duration: life),
                                         .moveBy(x: CGFloat.random(in: -3...3), y: drift, duration: life)]), .removeFromParent()]))
            }]))
        }
        head.run(.sequence([.move(to: b, duration: time), .run { [weak self] in
            self?.land(at: b, hue: hue)
        }, .removeFromParent()]))
    }

    /// What a spell does where it arrives: fire flares up, frost breaks into shards, a hold closes
    /// in a ring, and the rest burst and ripple in their own colour.
    func land(at b: CGPoint, hue: Hue) {
        let (color, pale, _, _) = BattleScene.look(hue)
        switch hue {
        case .fire:
            burst(at: b, color: color, count: 9, reach: 18)
            for i in 0..<5 {
                let n = mote(i % 2 == 0 ? pale : color, 3, at: CGPoint(x: b.x + CGFloat.random(in: -8...8), y: b.y + CGFloat.random(in: -6...4)))
                n.run(.sequence([.group([.moveBy(x: CGFloat.random(in: -4...4), y: 24, duration: 0.5), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
            }
        case .cold:
            // Thin shards thrown out in a star.
            for i in 0..<6 {
                let ang = CGFloat(i) / 6 * 2 * .pi + 0.3
                let n = SKSpriteNode(color: i % 2 == 0 ? pale : color, size: CGSize(width: 8, height: 2))
                n.position = b; n.zPosition = 25; n.zRotation = ang
                addChild(n)
                let fly = SKAction.moveBy(x: cos(ang) * 16, y: sin(ang) * 16, duration: 0.22)
                fly.timingMode = .easeOut
                n.run(.sequence([fly, .fadeOut(withDuration: 0.2), .removeFromParent()]))
            }
            ripple(at: b, color: pale, radius: 12)
        case .mind, .bind:
            // A ring that closes on the one it holds, instead of opening.
            let r = SKShapeNode(circleOfRadius: 18)
            r.strokeColor = color; r.lineWidth = 2; r.fillColor = .clear; r.zPosition = 24; r.position = b
            if hue == .bind { r.yScale = 0.45; r.position.y -= 8 }
            addChild(r)
            r.run(.sequence([.group([.scale(to: hue == .bind ? 0.5 : 0.3, duration: 0.3), .sequence([.wait(forDuration: 0.15), .fadeOut(withDuration: 0.2)])]), .removeFromParent()]))
            burst(at: b, color: pale, count: 5, reach: 10, size: 2.5)
        case .poison, .disease:
            burst(at: b, color: color, count: 6, reach: 12)
            for i in 0..<4 {
                let n = mote(i % 2 == 0 ? pale : color, 3, at: CGPoint(x: b.x + CGFloat.random(in: -9...9), y: b.y + CGFloat.random(in: -2...8)))
                n.run(.sequence([.wait(forDuration: Double(i) * 0.05), .group([.moveBy(x: 0, y: -18, duration: 0.45), .fadeOut(withDuration: 0.45)]), .removeFromParent()]))
            }
        case .mend:
            ripple(at: b, color: color, radius: 14)
        case .aid:
            ripple(at: b, color: color, radius: 16)
            burst(at: b, color: pale, count: 6, reach: 14, size: 2.5, life: 0.4)
        case .magic, .harm:
            burst(at: b, color: color, count: 7, reach: 16)
            ripple(at: b, color: color, radius: 14)
        }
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
