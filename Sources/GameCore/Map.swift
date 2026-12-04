import Foundation

public struct GameMap {
    public let w: Int, h: Int
    public var open: [Bool]          // true = walkable
    public var low: [Bool]           // true = an obstacle you can see and cast over (tree, boulder)

    public init(w: Int, h: Int) {
        self.w = w; self.h = h
        open = Array(repeating: false, count: w * h)
        low = Array(repeating: false, count: w * h)
    }

    public func ok(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h && open[y * w + x] }
    public func walk(_ p: Vec2) -> Bool { p.x >= 0 && p.y >= 0 && ok(Int(p.x), Int(p.y)) }

    /// Straight line free of anything you would bump into: used for skipping pathfinding.
    public func clear(_ a: Vec2, _ b: Vec2) -> Bool {
        let d = a.dist(b)
        let n = Int(d / 0.25) + 1
        for i in 0...n {
            let t = Double(i) / Double(n)
            if !walk(Vec2(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)) { return false }
        }
        return true
    }

    /// Line of sight: only real walls block it. Trees and boulders stop feet, not eyes or spells.
    public func sees(_ a: Vec2, _ b: Vec2) -> Bool {
        let d = a.dist(b)
        let n = Int(d / 0.25) + 1
        for i in 0...n {
            let t = Double(i) / Double(n)
            let x = Int(a.x + (b.x - a.x) * t), y = Int(a.y + (b.y - a.y) * t)
            guard x >= 0, y >= 0, x < w, y < h else { return false }
            if !open[y * w + x] && !low[y * w + x] { return false }
        }
        return true
    }

    private struct Heap {
        var a: [(Float, Int)] = []
        mutating func push(_ f: Float, _ i: Int) {
            a.append((f, i))
            var c = a.count - 1
            while c > 0 {
                let p = (c - 1) / 2
                if a[p].0 <= a[c].0 { break }
                a.swapAt(p, c); c = p
            }
        }
        mutating func pop() -> Int? {
            guard !a.isEmpty else { return nil }
            let top = a[0].1
            let last = a.removeLast()
            if !a.isEmpty {
                a[0] = last
                var p = 0
                while true {
                    let l = 2 * p + 1, r = l + 1
                    var m = p
                    if l < a.count && a[l].0 < a[m].0 { m = l }
                    if r < a.count && a[r].0 < a[m].0 { m = r }
                    if m == p { break }
                    a.swapAt(p, m); p = m
                }
            }
            return top
        }
    }

    /// A* over the tile grid, 8 directions, no cutting corners. Returns tile centers ending in `b`.
    public func path(from a: Vec2, to b: Vec2) -> [Vec2] {
        let sx = Int(a.x), sy = Int(a.y), gx = Int(b.x), gy = Int(b.y)
        guard ok(sx, sy), ok(gx, gy) else { return [] }
        if sx == gx && sy == gy { return [b] }
        let n = w * h
        var g = [Float](repeating: .infinity, count: n)
        var from = [Int32](repeating: -1, count: n)
        var closed = [Bool](repeating: false, count: n)
        var heap = Heap()
        let start = sy * w + sx, goal = gy * w + gx
        g[start] = 0
        heap.push(0, start)
        while let cur = heap.pop() {
            if cur == goal { break }
            if closed[cur] { continue }
            closed[cur] = true
            let cx = cur % w, cy = cur / w
            for dy in -1...1 {
                for dx in -1...1 where dx != 0 || dy != 0 {
                    let nx = cx + dx, ny = cy + dy
                    guard ok(nx, ny) else { continue }
                    if dx != 0 && dy != 0 && !(ok(cx + dx, cy) && ok(cx, cy + dy)) { continue }
                    let ni = ny * w + nx
                    if closed[ni] { continue }
                    let ng = g[cur] + (dx != 0 && dy != 0 ? 1.4142 : 1)
                    if ng < g[ni] {
                        g[ni] = ng
                        from[ni] = Int32(cur)
                        let hx = abs(nx - gx), hy = abs(ny - gy)
                        heap.push(ng + Float(max(hx, hy)) + 0.4142 * Float(min(hx, hy)), ni)
                    }
                }
            }
        }
        guard from[goal] >= 0 else { return [] }
        var out: [Vec2] = [b]
        var c = Int(from[goal])
        while c != start && c >= 0 {
            out.append(Vec2(Double(c % w) + 0.5, Double(c / w) + 0.5))
            c = Int(from[c])
        }
        return out.reversed()
    }
}

public struct SpawnPoint {
    public let key: String
    public let pos: Vec2
    public let roam: Double
    public let respawn: Double?
}

public struct Layout {
    public var map: GameMap
    public var spawns: [SpawnPoint]
    public var start: Vec2
    /// The zone line: the far end of the passage the party came in by, at the edge of the map.
    public var exit: Vec2
    public var props: [Prop] = []
    public var puzzles: [Puzzle] = []
    /// How many tiles of rock every map gains on its entry side, for that passage to run through.
    public static let passage = 10
    /// How far in from the edge the line stands: the path goes on past it and out of the zone.
    public static let beyond = 4.0
}

/// Tiny level-building DSL: carve rooms and halls out of rock, or start open and drop obstacles.
public struct MapBuilder {
    public var map: GameMap
    public var spawns: [SpawnPoint] = []
    public var props: [Prop] = []
    public var puzzles: [Puzzle] = []
    var rng: RNG

    public init(_ w: Int, _ h: Int, open: Bool = false, seed: UInt64 = 1) {
        map = GameMap(w: w, h: h)
        rng = RNG(seed: seed)
        if open { fill(1, 1, w - 2, h - 2, true) }
    }

    mutating func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ v: Bool) {
        for yy in y..<(y + h) {
            for xx in x..<(x + w) where xx > 0 && yy > 0 && xx < map.w - 1 && yy < map.h - 1 {
                map.open[yy * map.w + xx] = v
                map.low[yy * map.w + xx] = false
            }
        }
    }
    public mutating func room(_ x: Int, _ y: Int, _ w: Int, _ h: Int) { fill(x, y, w, h, true) }
    public mutating func block(_ x: Int, _ y: Int, _ w: Int, _ h: Int) { fill(x, y, w, h, false) }

    /// L-shaped corridor: along y1 from x1 to x2, then along x2 from y1 to y2.
    public mutating func hall(_ x1: Int, _ y1: Int, _ x2: Int, _ y2: Int, w: Int = 2) {
        fill(min(x1, x2), y1, abs(x2 - x1) + w, w, true)
        fill(x2, min(y1, y2), w, abs(y2 - y1) + w, true)
    }

    /// Random single-tile obstacles (trees, boulders).
    public mutating func scatter(_ n: Int) {
        for _ in 0..<n {
            let x = 2 + rng.int(map.w - 4), y = 2 + rng.int(map.h - 4)
            map.open[y * map.w + x] = false
            map.low[y * map.w + x] = true
        }
    }

    public mutating func mob(_ key: String, _ x: Double, _ y: Double, roam: Double = 0, respawn: Double? = 300) {
        fill(Int(x), Int(y), 1, 1, true)
        spawns.append(SpawnPoint(key: key, pos: Vec2(x + 0.5, y + 0.5), roam: roam, respawn: respawn))
    }

    /// A group standing together. Named monsters never respawn.
    public mutating func camp(_ keys: [String], _ x: Double, _ y: Double, respawn: Double? = 300) {
        for (i, k) in keys.enumerated() {
            let a = Double(i) / Double(keys.count) * 2 * Double.pi
            let r = keys.count == 1 ? 0 : 1.3
            mob(k, (x + steadyCos(a) * r).rounded(), (y + steadySin(a) * r).rounded(), respawn: respawn)
        }
    }

    public mutating func finish(start: Vec2) -> Layout {
        fill(Int(start.x) - 1, Int(start.y) - 1, 3, 3, true)
        // The way out. Every map is entered near its west edge, so each grows by a band of rock on
        // that side with a passage through it, three tiles wide, from where the party stands to
        // the zone line at the edge. Everything already placed moves east by the width of the band.
        let n = Layout.passage, old = map
        func east(_ a: Act) -> Act { if case .spawn(let k, let x, let y) = a { return .spawn(k, x + Double(n), y) }; return a }
        map = GameMap(w: old.w + n, h: old.h)
        for y in 0..<old.h { for x in 0..<old.w {
            map.open[y * map.w + x + n] = old.open[y * old.w + x]
            map.low[y * map.w + x + n] = old.low[y * old.w + x]
        } }
        spawns = spawns.map { SpawnPoint(key: $0.key, pos: Vec2($0.pos.x + Double(n), $0.pos.y), roam: $0.roam, respawn: $0.respawn) }
        props = props.map { p in
            var q = p
            q.pos.x += Double(n)
            q.tiles = p.tiles.map { ($0 / old.w) * map.w + $0 % old.w + n }
            q.acts = p.acts.map(east)
            return q
        }
        puzzles = puzzles.map { Puzzle(id: $0.id, name: $0.name, kind: $0.kind, props: $0.props, start: $0.start, solve: $0.solve.map(east), fail: $0.fail.map(east)) }
        let at = Vec2(start.x + Double(n), start.y)
        fill(1, Int(at.y) - 1, Int(at.x), 3, true)
        // The path does not stop at the line: it runs on, off the edge of the map.
        for y in (Int(at.y) - 1)...(Int(at.y) + 1) where y > 0 && y < map.h - 1 { map.open[y * map.w] = true }
        for p in props { for t in p.tiles { map.open[t] = false; map.low[t] = false } }
        return Layout(map: map, spawns: spawns, start: at, exit: Vec2(Layout.beyond, Double(Int(at.y)) + 0.5), props: props, puzzles: puzzles)
    }
}
