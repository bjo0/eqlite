import Foundation
import GameCore
import SwiftGodot

var uiFont: Font?

func V(_ x: Double, _ y: Double) -> Vector2 { Vector2(x: Float(x), y: Float(y)) }
func R(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Rect2 { Rect2(x: Float(x), y: Float(y), width: Float(w), height: Float(h)) }
func rgb(_ hex: UInt32, _ a: Double = 1) -> Color {
    Color(r: Float((hex >> 16) & 0xFF) / 255, g: Float((hex >> 8) & 0xFF) / 255, b: Float(hex & 0xFF) / 255, a: Float(a))
}
func grey(_ w: Double, _ a: Double = 1) -> Color { Color(r: Float(w), g: Float(w), b: Float(w), a: Float(a)) }
extension Color {
    func faded(_ a: Double) -> Color { Color(r: red, g: green, b: blue, a: alpha * Float(a)) }
}

let green = rgb(0x34C759), red = rgb(0xFF3B30), yellow = rgb(0xFFD60A), orange = rgb(0xFF9500), cyan = rgb(0x55E0FF)
let blue = rgb(0x3478F6), purple = rgb(0xAF52DE), dim = grey(1, 0.6)

extension CanvasItem {
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color) { drawRect(R(x, y, w, h), color: c) }
    func edge(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color, _ width: Double = 1) {
        drawRect(R(x, y, w, h), color: c, filled: false, width: width)
    }
    /// A dark panel with a thin border, the look of every frame over the battle.
    func plaque(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ border: Color = rgb(0x8A6A3A), _ width: Double = 1) {
        box(x, y, w, h, Color(r: 0.07, g: 0.06, b: 0.05, a: 0.84))
        edge(x, y, w, h, border, width)
    }
    func oval(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, fill: Color? = nil, stroke: Color? = nil, width: Double = 1) {
        let n = rx > 60 ? 64 : 24
        var pts: [Vector2] = []
        for i in 0...n { let a = Double(i) / Double(n) * 2 * .pi; pts.append(V(cx + cos(a) * rx, cy + sin(a) * ry)) }
        if let f = fill { drawColoredPolygon(points: PackedVector2Array(Array(pts.dropLast())), color: f) }
        if let s = stroke { drawPolyline(points: PackedVector2Array(pts), color: s, width: width, antialiased: true) }
    }
    /// Text with its baseline at y. Centred or right-aligned text is placed about x.
    func text(_ s: String, _ x: Double, _ y: Double, _ size: Int, _ c: Color, _ align: HorizontalAlignment = .left, outline: Bool = false, width: Double = 400, clip: Double = -1) {
        guard let f = uiFont, !s.isEmpty else { return }
        let x0 = align == .center ? x - width / 2 : align == .right ? x - width : x
        let w = align == .left ? clip : width
        if outline { drawStringOutline(font: f, pos: V(x0, y), text: s, alignment: align, width: w, fontSize: Int32(size), size: 3, modulate: grey(0, Double(c.alpha) * 0.85)) }
        drawString(font: f, pos: V(x0, y), text: s, alignment: align, width: w, fontSize: Int32(size), modulate: c)
    }
    /// A bar with its amount written over it.
    func bar(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ share: Double, _ c: Color, label: String? = nil) {
        box(x, y, w, h, grey(0, 0.6))
        box(x, y, w * max(0, min(1, share)), h, c)
        if let l = label { text(l, x + w / 2, y + h - 2, Int(h) - 2, grey(1), .center, outline: true, width: w) }
    }
}

extension Battle {
    /// Puts the zone under the layer: from here on, drawing is in zone points, moved and scaled by the camera.
    func world(_ l: Layer, at c: Vec2 = .zero, turn: Double = 0, sx: Double = 1, sy: Double = 1) {
        l.drawSetTransform(position: V((c.x - cam.x) * zoom + size.x / 2, (c.y - cam.y) * zoom + size.y / 2), rotation: turn, scale: V(zoom * sx, zoom * sy))
    }

    func paintGround() {
        world(ground)
        if let t = tex["ground"] { ground.drawTextureRect(texture: t, rect: R(0, 0, Double(sim.map.w) * T, Double(sim.map.h) * T), tile: false) }
    }

    func lit(_ p: Prop) -> Bool { (p.on || allLit) && ![.chest, .sign, .person, .cage].contains(p.kind) }

    /// Firelight: a warm pool that never holds still. Each one flickers to its own time.
    func paintLights() {
        world(lights)
        guard let t = tex["light"] else { return }
        for p in sim.props where p.kind != .door && lit(p) {
            let burns = p.kind == .brazier || p.kind == .candle
            let f = flicker[p.id] ?? (1, 1, 0)
            let r = T * (burns ? (p.kind == .brazier ? 3.2 : 2.2) : 1.3) * f.scale
            let at = pt(p.pos)
            lights.drawTextureRect(texture: t, rect: R(at.x - r, at.y - r, r * 2, r * 2), tile: false,
                                   modulate: rgb(burns ? 0xFF9A3A : 0xFFC860, (burns ? 0.5 : 0.3) * f.strength))
        }
    }

    func paintFog() {
        guard Simulation.fogOfWar, let t = fogTex else { return }
        world(fog)
        fog.drawTextureRect(texture: t, rect: R(0, 0, Double(sim.map.w) * T, Double(sim.map.h) * T), tile: false)
    }

    func known(_ p: Prop) -> Bool {
        guard Simulation.fogOfWar, !sim.explored.isEmpty else { return true }
        let x = Int(p.pos.x), y = Int(p.pos.y)
        return (-1...1).contains { dy in (-1...1).contains { dx in
            let xx = x + dx, yy = y + dy
            return xx >= 0 && yy >= 0 && xx < sim.map.w && yy < sim.map.h && sim.explored[yy * sim.map.w + xx]
        } }
    }

    /// The first ranged single-target ability the character knows: Throw Stone for a monk, a nuke for a caster.
    static func rangedOpener(_ a: Actor) -> Ability? {
        a.abilities.lazy.compactMap { Abilities.all[$0] }.first { $0.target == .enemy && $0.range >= 6 }
    }

    func conColor(_ c: Con) -> Color {
        switch c {
        case .green: return Color(r: 0.2, g: 0.85, b: 0.25, a: 1)
        case .lightBlue: return Color(r: 0.45, g: 0.85, b: 1, a: 1)
        case .blue: return Color(r: 0.25, g: 0.4, b: 1, a: 1)
        case .white: return grey(1)
        case .yellow: return Color(r: 1, g: 0.9, b: 0.15, a: 1)
        case .red: return Color(r: 1, g: 0.15, b: 0.1, a: 1)
        }
    }

    func paintThings() {
        let l = things
        world(l)
        let ctrl = sim.actor(sim.controlled)

        // The way out: two white posts and a pale band between them, and the path lost to sight beyond.
        let e = pt(sim.exit), far = Int(Layout.beyond)
        for i in 0..<far {
            l.box(e.x + (Double(i) - Layout.beyond) * T, e.y - T * 1.5, T, T * 3, grey(0, 0.9 - 0.7 * Double(i) / Double(far)))
        }
        l.box(e.x - T * 0.25, e.y - T * 1.5, T * 0.5, T * 3, grey(1, 0.16))
        l.edge(e.x - T * 0.25, e.y - T * 1.5, T * 0.5, T * 3, grey(1, 0.45))
        for y in [-T * 1.2, T * 1.45] {
            l.oval(e.x, e.y + y, T * 0.25, T * 0.1, fill: grey(0, 0.35))
            l.box(e.x - T * 0.11, e.y + y - T * 0.95, T * 0.22, T * 0.95, rgb(0xECE8DC))
            l.edge(e.x - T * 0.11, e.y + y - T * 0.95, T * 0.22, T * 0.95, rgb(0x55524A))
        }
        l.text("Zone line", e.x + T * 0.5, e.y + 3, 8, grey(1, 0.75))

        if sim.mode == .hold {
            let c = pt(sim.camp)
            l.oval(c.x, c.y, 11 * T, 11 * T, fill: grey(1, 0.04), stroke: grey(1, 0.35), width: 1.5)
        }
        if let t = sim.actor(ctrl?.target), t.alive, sim.isEnemyMob(t), t.ai == .idle, sim.inSight(t), let tm = t.tmpl {
            let c = pt(t.pos), r = (t.has(.lull) ? 1.2 : tm.aggro) * T
            l.oval(c.x, c.y, r, r, fill: Color(r: 1, g: 0, b: 0, a: 0.05), stroke: Color(r: 1, g: 0.3, b: 0.2, a: 0.5), width: 1.5)
        }
        // Reach of the driven character's ranged opener, so you can walk up to the edge of it.
        if let c = ctrl, c.alive, !c.feigned, let n = seen[c.id],
           let ab = (armed ?? c.queued?.ability).flatMap({ Abilities.all[$0] }) ?? Battle.rangedOpener(c) {
            let t = sim.actor(c.target)
            let hostile = t.map { $0.alive && sim.hostile(c, $0) } ?? false
            let inRange = hostile && c.pos.dist(t!.pos) <= ab.range && sim.map.sees(c.pos, t!.pos)
            let col = inRange ? Color(r: 0.3, g: 1, b: 0.4, a: 0.9) : grey(1, hostile ? 0.55 : 0.25)
            l.oval(n.pos.x, n.pos.y, ab.range * T, ab.range * T, stroke: col, width: inRange ? 2.5 : 1.5)
            let pending = armed != nil ? "click a monster" : c.queued != nil ? "moving into range" : nil
            let words = pending.map { "\(ab.name): \($0)" } ?? (inRange ? "\(ab.name): in range" : hostile ? "\(ab.name): \(Int((c.pos.dist(t!.pos) - ab.range).rounded(.up))) too far" : "\(ab.name) range")
            l.text(words, n.pos.x, n.pos.y + 62, 10, col, .center, outline: true)
        }
        if let m = moveMark { l.oval(m.at.x, m.at.y, 5, 5, stroke: grey(1, 1 - m.age / 0.5), width: 1.5) }

        for p in sim.props { paintProp(p) }
        let order = sim.actors.sorted { $0.pos.y < $1.pos.y }
        for a in order where !a.alive { paintActor(a, ctrl) }
        for a in order where a.alive { paintActor(a, ctrl) }
        world(l)
        for b in bits where b.age >= 0 { paintBit(b) }
    }

    func paintProp(_ p: Prop) {
        let l = things, at = pt(p.pos)
        if p.kind == .door {
            if p.on { return }
            let xs = p.tiles.map { $0 % sim.map.w }, ys = p.tiles.map { $0 / sim.map.w }
            let w = Double((xs.max() ?? 0) - (xs.min() ?? 0) + 1) * T, h = Double((ys.max() ?? 0) - (ys.min() ?? 0) + 1) * T
            l.box(at.x - w / 2, at.y - h / 2, w, h, rgb(0x6B4A2B))
            l.edge(at.x - w / 2, at.y - h / 2, w, h, rgb(0x2A1A0C), 2)
            // Planks, and a band of iron across them.
            let along = w >= h, long = along ? w : h
            let count = max(2, Int(long / 8))
            for i in 1..<count {
                let o = -long / 2 + Double(i) * long / Double(count)
                if along { l.box(at.x + o - 0.75, at.y - h / 2 + 2, 1.5, h - 4, rgb(0x3E2A16)) } else { l.box(at.x - w / 2 + 2, at.y + o - 0.75, w - 4, 1.5, rgb(0x3E2A16)) }
            }
            if along { l.box(at.x - w / 2 + 1.5, at.y - 1.5, w - 3, 3, rgb(0x8A8E94)) } else { l.box(at.x - 1.5, at.y - h / 2 + 1.5, 3, h - 3, rgb(0x8A8E94)) }
        } else {
            let fade = p.on && p.kind == .chest ? 0.5 : 1
            if p.kind != .plate { l.oval(at.x, at.y + T * 0.36, T * 0.375, T * 0.125, fill: grey(0, 0.3 * fade)) }
            let art = PropArt.pixels(p.kind, lit: lit(p), talk: p.talk)
            let key = "prop-" + art.key
            let t = tex[key] ?? texture(art.pixels)
            tex[key] = t
            let s = T * 1.15
            l.drawTextureRect(texture: t, rect: R(at.x - s / 2, at.y - s / 2, s, s), tile: false, modulate: grey(1, fade))
        }
        l.text(p.name, at.x, at.y + T * 0.5 + 8, 8, grey(1, 0.75), .center, outline: true)
    }

    func paintActor(_ a: Actor, _ ctrl: Actor?) {
        guard let n = seen[a.id], !n.hidden else { return }
        let l = things
        let r = a.radius * T, x = n.pos.x, y = n.pos.y
        let isMob = a.baseTeam == .enemy
        let friendly = sim.team(a) == .party
        let whole = !a.alive ? 1 - 0.65 * n.fall : a.feigned ? 0.6 : a.hidden ? 0.4 : 1
        world(l)
        l.oval(x, y + r * 1.2, r, r * 0.4, fill: grey(0, 0.35 * whole))
        if a.alive {
            if isMob, let me = ctrl ?? sim.mainAssist, sim.team(a) == .enemy {
                l.oval(x, y + r * 1.2, r * 0.55, r * 0.22, fill: conColor(Con(diff: a.level - me.level)), stroke: grey(0, 0.7))
            }
            if a.named { l.oval(x, y, r * 1.5, r * 1.5, fill: Color(r: 1, g: 0.85, b: 0.2, a: 0.12), stroke: Color(r: 1, g: 0.85, b: 0.2, a: 0.9), width: 2) }
            // Selection: a ring on the ground round the feet, so it does not cross the sprite.
            var ring: Color?
            if a.id == sim.controlled { ring = grey(1) }
            else if a.id == ctrl?.target { ring = friendly ? green : red }
            else if a === sim.assist { ring = orange }
            if let c = ring {
                let pulse = 0.775 + 0.225 * cos(clock * 2 * .pi / 1.2)
                l.oval(x, y + r * 1.1, r * 1.5, r * 0.62, fill: grey(1, 0.08), stroke: c.faded(pulse), width: 2)
            }
        }
        // The body: breathing a little, leaning into a blow, toppling when it dies.
        var bx = x, by = y - r * 0.25
        if a.alive { by -= 0.8 - 0.8 * cos(clock * 2 * .pi / 1.1 + Double(a.id % 7) * 0.9) }
        if n.lungeT >= 0, a.alive {
            let k = n.lungeT < 0.05 ? n.lungeT / 0.05 : 1 - (n.lungeT - 0.05) / 0.12
            bx += n.lunge.x * k; by += n.lunge.y * k
        }
        let turn = !a.alive ? -Double.pi / 2 * n.fall : a.feigned ? -Double.pi / 2 : 0
        let recoil = 1 + 0.12 * max(0, (n.flash - 0.07) / 0.14)
        let squat = a.alive ? (a.sitting ? 0.7 : a.ducking ? 0.8 : 1) : 1
        world(l, at: Vec2(bx, by), turn: turn, sx: (n.flip ? -1 : 1) * recoil, sy: squat * recoil)
        let alpha = whole * (a.alive && a.has(.mez) ? 0.5 : 1)
        let f = n.flash / 0.21 * 1.6
        let tint = n.flashRed ? Color(r: Float(1 + f), g: Float(1 - f * 0.4), b: Float(1 - f * 0.4), a: Float(alpha))
                              : Color(r: Float(1 + f), g: Float(1 + f), b: Float(1 + f), a: Float(alpha))
        let s = r * 3.3
        if n.step < n.frames.count { l.drawTextureRect(texture: n.frames[n.step], rect: R(-s / 2, -s / 2, s, s), tile: false, modulate: tint) }
        world(l)
        if !a.alive {
            if a.isCharacter { l.text("DEAD", x, y + r * 1.45 + 24, 8, cyan, .center, outline: true) }
            return
        }
        // Small lights circling someone held by a spell on the mind; a band at the feet for one held by the legs.
        let holds: [(StatusKind, UInt32, Bool)] = [(.mez, 0xC79BFF, true), (.stun, 0xFFE25A, true), (.charm, 0xFF8AC8, true),
                                                   (.fear, 0xB0B8C0, true), (.root, 0x7BC65A, false), (.snare, 0x8A6A3A, false)]
        if let (_, hex, circling) = holds.first(where: { a.has($0.0) }) {
            let mr = r * 1.5
            if circling {
                for i in 0..<3 {
                    let ang = (clock / 1.8 + Double(i) / 3) * 2 * .pi
                    l.box(x + cos(ang) * mr - 1.5, y - r * 0.1 + sin(ang) * mr * 0.45 - 1.5, 3, 3, rgb(hex))
                }
            } else { l.oval(x, y - r * 0.1, mr, mr * 0.4, stroke: rgb(hex, 0.9), width: 2) }
        }
        if sim.isEnemyMob(a) {
            // A small arrowhead on the side a monster is looking, so you can tell where "behind" is. It
            // turns green when the character you are driving could backstab it from where they stand.
            let reach = r * 1.35 + 5, ang = atan2(a.facing.y, a.facing.x)
            let c = Vec2(x + cos(ang) * reach, y + sin(ang) * reach)
            func corner(_ dx: Double, _ dy: Double) -> Vector2 { V(c.x + dx * cos(ang) - dy * sin(ang), c.y + dx * sin(ang) + dy * cos(ang)) }
            let stab = ctrl.map { $0.alive && $0.abilities.contains("backstab") && $0.target == a.id && sim.canBackstab($0, a) } ?? false
            l.drawColoredPolygon(points: PackedVector2Array([corner(5, 0), corner(-3, 4), corner(-3, -4)]),
                                 color: stab ? Color(r: 0.3, g: 1, b: 0.4, a: 0.95) : grey(1, 0.6))
        }
        if isMob && a.tmpl != nil { l.text("\(a.level)", x + r * 1.3, y + r * 1.1 + 3, 9, grey(1), outline: true) }
        // A small picture over the head for each spell on them: green helps, any other colour harms.
        let ms = Array(marks(a).prefix(6))
        if a.isCharacter || a.named { l.text(a.name, x, y - r * 1.95 - 10, 9, a.named ? yellow : grey(1, 0.85), .center, outline: true) }
        // Health sits clear above the head; the cast bar sits below the feet, well away from it.
        let share = max(0, min(1, a.hp / max(1, a.effMaxHP)))
        let hy = y - r * 1.95 - 5
        l.box(x - 16, hy - 3, 32, 6, grey(0, 0.85))
        l.box(x - 15, hy - 2, 30 * share, 4, friendly ? (share > 0.5 ? green : share > 0.25 ? yellow : red) : Color(r: 0.9, g: 0.2, b: 0.2, a: 1))
        l.box(x - 15, hy - 2, 30 * share, 1, grey(1, 0.28))
        let cy = y + r * 1.45 + 9
        if let c = a.cast, c.done > c.start {
            l.box(x - 20, cy - 3.5, 40, 7, grey(0, 0.8))
            l.box(x - 19, cy - 2.5, 38 * min(1, (sim.time - c.start) / (c.done - c.start)), 5, Color(r: 0.35, g: 0.85, b: 1, a: 1))
        } else if let rec = sim.recovery(a), a.isCharacter {
            // Recovering after a cast: the same bar, amber, draining instead of filling.
            l.box(x - 20, cy - 3.5, 40, 7, grey(0, 0.8))
            l.box(x - 19, cy - 2.5, 38 * rec, 5, Color(r: 1, g: 0.62, b: 0.15, a: 1))
        }
        var px = x - Double(ms.count) * 7
        let py = hy - (a.isCharacter || a.named ? 30 : 18)
        for m in ms {
            let look = EffectArt.look(m.ability, m.kind)
            l.box(px, py, 13, 13, grey(0, 0.75))
            l.edge(px, py, 13, 13, m.bad ? Color(r: 1, g: 0.4, b: 0.35, a: 0.7) : Color(r: 0.45, g: 0.85, b: 0.5, a: 0.55))
            l.picture(look.0, px + 1, py + 1, 1, rgb(look.1).faded(m.left < 8 && Int(clock * 3) % 2 == 0 ? 0.3 : 1))
            px += 14
        }
        var tags: [String] = []
        if a.feigned { tags.append("FEIGN") }
        if a.sitting { tags.append("SIT") }
        if a.ducking { tags.append("DUCK") }
        if a.hidden { tags.append("HIDDEN") }
        if a.sneaking { tags.append("SNEAK") }
        if a.ai == .fleeing { tags.append("FLEE") }
        l.text(tags.joined(separator: " "), x, y + r * 1.45 + 24, 8, cyan, .center, outline: true)
    }

    func paintBit(_ b: Bit) {
        let l = things
        let t = max(0, min(1, b.age / b.life))
        let e = b.ease ? 1 - (1 - t) * (1 - t) : t
        let p = Vec2(b.p.x + b.move.x * e, b.p.y + b.move.y * e)
        let a = b.fadeAfter >= 1 ? 1 : t < b.fadeAfter ? 1 : 1 - (t - b.fadeAfter) / (1 - b.fadeAfter)
        let c = b.color.faded(a)
        switch b.kind {
        case .square(let turned):
            if turned || b.glow != nil {
                world(l, at: p, turn: turned ? .pi / 4 : 0)
                if let g = b.glow { l.box(-5, -5, 10, 10, g.faded(0.6)) }
                l.box(-b.size / 2, -b.size / 2, b.size, b.size, c)
                world(l)
            } else { l.box(p.x - b.size / 2, p.y - b.size / 2, b.size, b.size, c) }
        case .ring(let from, let to, let squash, let fill):
            let r = from + (to - from) * t
            l.oval(p.x, p.y, r, r * squash, fill: fill ? c.faded(0.15) : nil, stroke: c, width: b.size)
        case .arc(let ang):
            l.drawArc(center: V(p.x, p.y), radius: 13 * (1 + 0.35 * t), startAngle: ang - 0.9, endAngle: ang + 0.9, pointCount: 12, color: c, width: 3, antialiased: true)
        case .text(let s, let size):
            l.text(s, p.x, p.y, size, c, .center, outline: true)
        case .dash(let len, let ang, let thick):
            let dx = cos(ang) * len / 2, dy = sin(ang) * len / 2
            l.drawLine(from: V(p.x - dx, p.y - dy), to: V(p.x + dx, p.y + dy), color: c, width: thick)
        }
    }
}
