import AppKit
import GameCore
import SpriteKit

/// The ground of a zone, painted once into a single texture: sixteen pixels to a tile, the same
/// grain as the sprites. No image files. What kind of ground and wall a zone gets is read from the
/// two colours its scenario already carries, so a new zone needs nothing more than those.
enum Terrain {
    static let px = 16
    typealias C = SIMD3<Double>

    enum Ground { case grass, marsh, flag, cave, ember }

    static func rgb(_ h: UInt32) -> C { C(Double((h >> 16) & 0xFF), Double((h >> 8) & 0xFF), Double(h & 0xFF)) / 255 }
    static func mix(_ a: C, _ b: C, _ t: Double) -> C { a + (b - a) * t }

    static func ground(_ floor: UInt32) -> Ground {
        let c = rgb(floor), r = c.x, g = c.y, b = c.z
        if g >= r && g > b * 1.2 { return .grass }
        if g > r * 1.15 && b > r * 1.15 { return .marsh }
        if r > g * 1.3 && r > b * 1.3 { return .ember }
        if r > g * 1.1 && g > b * 1.1 { return .cave }
        return .flag
    }
    /// Green walls are the edge of a wood; anything else is rock or masonry.
    static func forest(_ wall: UInt32) -> Bool {
        let c = rgb(wall)
        return c.y > c.x * 1.2 && c.y > c.z * 1.2
    }

    // MARK: Noise

    static func hash(_ x: Int, _ y: Int, _ s: Int = 0) -> Double {
        var h = UInt32(truncatingIfNeeded: x &* 374761393 &+ y &* 668265263 &+ s &* 1274126177)
        h = (h ^ (h >> 13)) &* 1274126177
        h ^= h >> 16
        return Double(h & 0xFFFF) / 65535
    }
    /// Smooth value noise in 0...1.
    static func smooth(_ x: Double, _ y: Double, _ s: Int) -> Double {
        let xi = Int(floor(x)), yi = Int(floor(y))
        var fx = x - Double(xi), fy = y - Double(yi)
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        let a = hash(xi, yi, s), b = hash(xi + 1, yi, s), c = hash(xi, yi + 1, s), d = hash(xi + 1, yi + 1, s)
        return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy
    }
    /// Brightness in a few flat steps, so patches have edges like painted tiles rather than a blur.
    static func step(_ v: Double, _ n: Double = 5) -> Double { (v * n).rounded() / n }

    // MARK: Canvas

    struct Canvas {
        let w: Int, h: Int
        var p: [UInt8]
        init(_ w: Int, _ h: Int) { self.w = w; self.h = h; p = [UInt8](repeating: 255, count: w * h * 4) }
        mutating func set(_ x: Int, _ y: Int, _ c: C, _ a: Double = 1) {
            guard x >= 0, y >= 0, x < w, y < h else { return }
            let i = (y * w + x) * 4
            for k in 0..<3 {
                let old = Double(p[i + k]) / 255
                p[i + k] = UInt8(max(0, min(1, old + (c[k] - old) * a)) * 255)
            }
        }
        mutating func shade(_ x: Int, _ y: Int, _ a: Double) { set(x, y, C(0, 0, 0), a) }
        func image() -> CGImage {
            var copy = p
            return copy.withUnsafeMutableBytes { buf in
                CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
            }
        }
    }

    // MARK: Ground

    static func groundPixel(_ kind: Ground, _ base: C, _ x: Int, _ y: Int) -> C {
        let dx = Double(x), dy = Double(y)
        let big = smooth(dx / 44, dy / 44, 1), mid = smooth(dx / 9, dy / 9, 2)
        let grain = (hash(x, y, 3) - 0.5) * 0.05
        switch kind {
        case .grass:
            var c = base * (0.88 + 0.2 * step(big) + 0.07 * step(mid, 2) + grain)
            // Worn earth where the low rolling noise peaks.
            let d = smooth(dx / 60, dy / 60, 4)
            if d > 0.7 { c = mix(c, mix(base, C(0.5, 0.4, 0.26), 0.7) * (0.95 + grain * 2), min(1, (d - 0.7) * 9)) }
            return c
        case .marsh:
            let wet = smooth(dx / 30, dy / 30, 5)
            let c = base * (0.86 + 0.2 * step(big) + 0.06 * step(mid, 2) + grain)
            if wet > 0.69 {
                let deep = mix(base, C(0.1, 0.2, 0.27), 0.55 + 0.2 * min(1, (wet - 0.69) * 8))
                return hash(x / 2, y, 6) > 0.975 ? mix(deep, C(1, 1, 1), 0.3) : deep
            }
            if wet > 0.66 { return c * 1.18 }      // the pale lip of a pool
            return c
        case .flag:
            let row = y >> 3, sx = (x + (row & 1) * 8) >> 4
            let lx = (x + (row & 1) * 8) & 15, ly = y & 7
            if lx == 0 || ly == 0 { return base * (0.66 + 0.1 * big) }
            var k = 0.86 + 0.24 * step(hash(sx, row, 7), 4) + 0.1 * (big - 0.5) + grain
            if ly == 1 || lx == 1 { k *= 1.07 }
            if ly == 7 || lx == 15 { k *= 0.92 }
            if hash(sx, row, 8) < 0.1 && abs(lx - 3 - ly) == 0 { k *= 0.7 }     // a cracked stone
            return base * k
        case .cave:
            return base * (0.84 + 0.22 * step(big) + 0.1 * step(mid, 3) + grain)
        case .ember:
            let c = base * (0.82 + 0.22 * step(big) + 0.1 * step(mid, 3) + grain)
            // Thin glowing seams where the rock has split over the fire below.
            let v = abs(smooth(dx / 28, dy / 28, 9) - 0.5)
            guard smooth(dx / 70, dy / 70, 17) > 0.56 else { return c }
            if v < 0.01 { return mix(C(1, 0.5, 0.12), C(1, 0.85, 0.4), hash(x, y, 10)) }
            if v < 0.035 { return mix(c, C(0.55, 0.12, 0.04), 0.55 * (1 - v / 0.035)) }
            return c
        }
    }

    /// Small things on the ground of one open tile: tufts, flowers, pebbles, reeds.
    static func decorate(_ cv: inout Canvas, _ kind: Ground, _ base: C, _ tx: Int, _ ty: Int) {
        let ox = tx * px, oy = ty * px
        func at(_ i: Int) -> (Int, Int) { (ox + 2 + Int(hash(tx, ty, 20 + i) * 12), oy + 3 + Int(hash(tx, ty, 40 + i) * 11)) }
        switch kind {
        case .grass, .marsh:
            let n = Int(hash(tx, ty, 11) * (kind == .grass ? 3.4 : 1.8))
            for i in 0..<n {
                let (x, y) = at(i)
                let lightBlade = base * 1.3, dark = base * 0.68
                cv.set(x, y, lightBlade); cv.set(x - 1, y - 1, lightBlade); cv.set(x + 1, y - 2, lightBlade)
                cv.set(x, y + 1, dark); cv.set(x + 1, y - 1, dark)
            }
            if kind == .grass && hash(tx, ty, 12) < 0.07 {
                let (x, y) = at(5)
                let petals: [C] = [C(1, 1, 1), C(1, 0.9, 0.35), C(0.95, 0.6, 0.8)]
                cv.set(x, y, petals[Int(hash(tx, ty, 13) * 2.99)]); cv.set(x, y + 1, base * 0.6)
            }
        case .cave, .ember, .flag:
            guard hash(tx, ty, 11) < (kind == .flag ? 0.12 : 0.45) else { return }
            let (x, y) = at(0)
            cv.set(x, y, base * 1.35); cv.set(x + 1, y, base * 1.2); cv.set(x, y + 1, base * 0.6); cv.set(x + 1, y + 1, base * 0.6)
        }
    }

    // MARK: Things that stand up

    /// A round shaded blob lit from the upper left, outlined, with a little texture.
    static func blob(_ cv: inout Canvas, cx: Int, cy: Int, rx: Double, ry: Double, light: C, mid: C, dark: C, edge: C, seed: Int) {
        let ix = Int(rx.rounded(.up)), iy = Int(ry.rounded(.up))
        for y in -iy...iy {
            for x in -ix...ix {
                let ux = Double(x) / rx, uy = Double(y) / ry
                let d = ux * ux + uy * uy
                guard d <= 1 else { continue }
                let lit = (ux + uy) * 0.5 + (hash(cx + x, cy + y, seed) - 0.5) * 0.5
                let outer = (Double(abs(x)) + 1) / rx, outerY = (Double(abs(y)) + 1) / ry
                let rim = outer * outer + uy * uy > 1 || ux * ux + outerY * outerY > 1
                cv.set(cx + x, cy + y, rim ? (ux + uy > 0 ? edge : dark) : lit < -0.22 ? light : lit < 0.25 ? mid : dark)
            }
        }
    }

    static func shadow(_ cv: inout Canvas, cx: Int, cy: Int, rx: Int, ry: Int, _ a: Double = 0.28) {
        for y in -ry...ry { for x in -rx...rx where Double(x * x) / Double(rx * rx) + Double(y * y) / Double(max(1, ry * ry)) <= 1 { cv.shade(cx + x, cy + y, a) } }
    }

    static func tree(_ cv: inout Canvas, _ tx: Int, _ ty: Int, marsh: Bool, dim: Double = 1, trunk: Bool = true) {
        let cx = tx * px + 8 + Int(hash(tx, ty, 30) * 5) - 2, by = ty * px + 14 - Int(hash(tx, ty, 31) * 3)
        var midc = mix(C(0.18, 0.47, 0.22), C(0.36, 0.52, 0.16), hash(tx, ty, 32) * 0.45)
        if marsh { midc = mix(midc, C(0.2, 0.33, 0.3), 0.5) }
        midc *= dim
        let light = mix(midc, C(0.75, 0.95, 0.5), 0.3), dark = midc * 0.66, edge = midc * 0.42
        if trunk {
            shadow(&cv, cx: cx, cy: by, rx: 7, ry: 2)
            for y in (by - 5)...by { cv.set(cx - 1, y, C(0.24, 0.15, 0.08)); cv.set(cx, y, C(0.4, 0.27, 0.14)); cv.set(cx + 1, y, C(0.33, 0.21, 0.11)) }
        }
        let s = Int(hash(tx, ty, 33) * 1000)
        blob(&cv, cx: cx + 4, cy: by - 7, rx: 4.6, ry: 4.2, light: light, mid: midc, dark: dark, edge: edge, seed: s)
        blob(&cv, cx: cx - 4, cy: by - 6, rx: 4.6, ry: 4.2, light: light, mid: midc, dark: dark, edge: edge, seed: s + 1)
        blob(&cv, cx: cx, cy: by - 10, rx: 6.4, ry: 5.6, light: light, mid: midc, dark: dark, edge: edge, seed: s + 2)
    }

    static func boulder(_ cv: inout Canvas, _ tx: Int, _ ty: Int, rock: C) {
        let cx = tx * px + 8 + Int(hash(tx, ty, 30) * 3) - 1, cy = ty * px + 8
        shadow(&cv, cx: cx + 1, cy: cy + 5, rx: 7, ry: 2, 0.32)
        blob(&cv, cx: cx, cy: cy, rx: 6.4, ry: 5.2, light: rock * 1.45, mid: rock * 1.1, dark: rock * 0.75, edge: rock * 0.45, seed: 50)
        cv.set(cx + 1, cy - 1, rock * 0.6); cv.set(cx + 2, cy, rock * 0.6); cv.set(cx + 2, cy + 1, rock * 0.6)
    }

    // MARK: The whole map

    /// `doors` are tiles a door stands on: walled in the map until it opens, but floor underneath.
    static func image(_ m: GameMap, floor: UInt32, wall: UInt32, doors: Set<Int> = []) -> CGImage {
        let kind = ground(floor), woods = forest(wall)
        let fc = rgb(floor), wc = rgb(wall)
        var cv = Canvas(m.w * px, m.h * px)
        func isFloor(_ x: Int, _ y: Int) -> Bool {
            guard x >= 0, y >= 0, x < m.w, y < m.h else { return false }
            let i = y * m.w + x
            return m.open[i] || m.low[i] || doors.contains(i)
        }
        // How far each wall tile is from the nearest floor: walls sink into the dark away from the rooms.
        var depth = [Int](repeating: 9, count: m.w * m.h)
        for pass in 0..<3 {
            var next = depth
            for y in 0..<m.h { for x in 0..<m.w where depth[y * m.w + x] == 9 {
                if pass == 0 { if isFloor(x, y) { next[y * m.w + x] = 0 }; continue }
                var near = false
                for dy in -1...1 { for dx in -1...1 where x + dx >= 0 && y + dy >= 0 && x + dx < m.w && y + dy < m.h && depth[(y + dy) * m.w + x + dx] == pass - 1 { near = true } }
                if near { next[y * m.w + x] = pass }
            } }
            depth = next
        }
        /// Depth between tile centres, so the fade into the dark has no steps in it.
        func depthAt(_ x: Int, _ y: Int) -> Double {
            let fx = (Double(x) + 0.5) / Double(px) - 0.5, fy = (Double(y) + 0.5) / Double(px) - 0.5
            let x0 = Int(fx.rounded(.down)), y0 = Int(fy.rounded(.down)), ax = fx - Double(x0), ay = fy - Double(y0)
            func d(_ x: Int, _ y: Int) -> Double { Double(min(3, depth[max(0, min(m.h - 1, y)) * m.w + max(0, min(m.w - 1, x))])) }
            return (d(x0, y0) * (1 - ax) + d(x0 + 1, y0) * ax) * (1 - ay) + (d(x0, y0 + 1) * (1 - ax) + d(x0 + 1, y0 + 1) * ax) * ay
        }
        let void = wc * 0.5         // the scene's background: the map fades into it at the edges
        let top = woods ? wc * 0.75 : wc * 1.25

        for ty in 0..<m.h {
            for tx in 0..<m.w {
                let fl = isFloor(tx, ty), d = depth[ty * m.w + tx]
                for y in (ty * px)..<((ty + 1) * px) {
                    for x in (tx * px)..<((tx + 1) * px) {
                        if fl { cv.set(x, y, groundPixel(kind, fc, x, y)); continue }
                        let n = step(smooth(Double(x) / 7, Double(y) / 7, 14), 3)
                        let c = top * (0.85 + 0.35 * n + (hash(x, y, 15) - 0.5) * 0.08)
                        cv.set(x, y, d >= 3 ? void : mix(c, void, max(0, min(1, (depthAt(x, y) - 1) / 1.6))))
                    }
                }
                if fl && m.open[ty * m.w + tx] { decorate(&cv, kind, fc, tx, ty) }
            }
        }

        // Rock walls: a lit front face where they stand north of floor, a rim on the other sides,
        // and their shadow on the floor around them.
        let face = mix(wc, fc, 0.4) * 1.1, rim = mix(wc, fc, 0.5) * 1.5
        let strength = woods ? 0.5 : 1.0
        for ty in 0..<m.h {
            for tx in 0..<m.w {
                let ox = tx * px, oy = ty * px
                if isFloor(tx, ty) {
                    guard tx > 0, ty > 0, tx < m.w - 1, ty < m.h - 1 else { continue }
                    if !isFloor(tx, ty - 1) { for (i, a) in [0.42, 0.33, 0.24, 0.16, 0.09, 0.04].enumerated() { for x in 0..<px { cv.shade(ox + x, oy + i, a * strength) } } }
                    if !isFloor(tx - 1, ty) { for (i, a) in [0.22, 0.13, 0.06].enumerated() { for y in 0..<px { cv.shade(ox + i, oy + y, a * strength) } } }
                    if !isFloor(tx + 1, ty) { for (i, a) in [0.22, 0.13, 0.06].enumerated() { for y in 0..<px { cv.shade(ox + px - 1 - i, oy + y, a * strength) } } }
                    if !isFloor(tx, ty + 1) { for (i, a) in [0.16, 0.07].enumerated() { for x in 0..<px { cv.shade(ox + x, oy + px - 1 - i, a * strength) } } }
                } else if !woods {
                    if isFloor(tx, ty + 1) {
                        let h = 10
                        for y in (px - h)..<px {
                            for x in 0..<px {
                                let gx = ox + x, r = (y - (px - h))
                                if r == 0 { cv.set(gx, oy + y, rim); continue }
                                let course = (r - 1) / 3, lx = (gx + (course & 1) * 4) & 7
                                let mortar = (r - 1) % 3 == 2 || lx == 0
                                let k = (mortar ? 0.7 : 0.92 + 0.16 * step(hash((gx + (course & 1) * 4) >> 3, ty * 4 + course, 16), 3)) * (1.08 - 0.03 * Double(r))
                                cv.set(gx, oy + y, face * k)
                            }
                        }
                    }
                    if isFloor(tx, ty - 1) { for x in 0..<px { cv.set(ox + x, oy, rim * 0.8); cv.set(ox + x, oy + 1, rim * 0.55) } }
                    if isFloor(tx - 1, ty) { for y in 0..<px { cv.set(ox, oy + y, rim * 0.7) } }
                    if isFloor(tx + 1, ty) { for y in 0..<px { cv.set(ox + px - 1, oy + y, rim * 0.7) } }
                }
            }
        }

        // Trees, boulders and the wood's edge, north to south so nearer ones overlap farther ones.
        let rock = mix(wc, fc, 0.55)
        for ty in 0..<m.h {
            for tx in 0..<m.w {
                let i = ty * m.w + tx
                if m.low[i] && !m.open[i] {
                    if kind == .grass || kind == .marsh { tree(&cv, tx, ty, marsh: kind == .marsh) } else { boulder(&cv, tx, ty, rock: rock) }
                } else if woods && !isFloor(tx, ty) && depth[i] <= 2 {
                    tree(&cv, tx, ty, marsh: kind == .marsh, dim: depth[i] == 1 ? 0.82 : 0.5, trunk: false)
                }
            }
        }
        return cv.image()
    }

    static func sprite(_ sim: Simulation, tile: CGFloat) -> SKSpriteNode {
        let m = sim.map
        let doors = Set(sim.props.filter { $0.kind == .door }.flatMap { $0.tiles })
        let tex = SKTexture(cgImage: image(m, floor: sim.scenario.floor, wall: sim.scenario.wall, doors: doors))
        tex.filteringMode = .nearest
        let s = SKSpriteNode(texture: tex, size: CGSize(width: CGFloat(m.w) * tile, height: CGFloat(m.h) * tile))
        s.anchorPoint = .zero
        s.zPosition = 0
        return s
    }

    /// Developer aid: `TrainToZone --map <scenario id> out.png` writes a zone's ground to a file and exits.
    static func writeMap(_ id: String, to path: String) {
        guard let s = World.scenario(id) else { print("No scenario \(id)"); return }
        let l = s.build()
        let doors = Set(l.props.filter { $0.kind == .door }.flatMap { $0.tiles })
        let rep = NSBitmapImageRep(cgImage: image(l.map, floor: s.floor, wall: s.wall, doors: doors))
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
