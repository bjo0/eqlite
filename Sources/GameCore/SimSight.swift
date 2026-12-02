import Foundation

/// Fog of war. This is what the player is shown, not what the scripts know: the front end asks for
/// it, the harness never does, and nothing in the simulation's own decisions reads it.
extension Simulation {
    /// Off shows the whole zone from the start, as before.
    public static var fogOfWar = true
    /// How far a party member sees, in metres. Walls cut it short; trees and boulders do not.
    public static var sightRadius = 20.0

    /// Recomputes what the living party members can see between them, and adds it to what has
    /// been explored. Cheap when nobody has changed tile. True if anything changed.
    @discardableResult public func updateSight() -> Bool {
        let n = map.w * map.h
        if explored.count != n { explored = Array(repeating: false, count: n); lit = explored; sightFrom = [:]; sightTiles = [:] }
        var moved = false
        var alive = Set<ActorID>()
        for c in characters where c.alive {
            alive.insert(c.id)
            let cx = Int(c.pos.x), cy = Int(c.pos.y)
            let key = cy * map.w + cx
            if sightFrom[c.id] == key { continue }
            sightFrom[c.id] = key
            sightTiles[c.id] = tilesSeen(fromX: cx, y: cy)
            moved = true
        }
        for id in Array(sightFrom.keys) where !alive.contains(id) { sightFrom[id] = nil; sightTiles[id] = nil; moved = true }
        guard moved else { return false }
        var now = Array(repeating: false, count: n)
        for list in sightTiles.values { for i in list { now[i] = true; explored[i] = true } }
        lit = now
        return true
    }

    /// Open tiles in a straight unblocked line from this tile, plus the walls bordering them.
    func tilesSeen(fromX cx: Int, y cy: Int) -> [Int] {
        let r = Int(Simulation.sightRadius.rounded(.up))
        let from = Vec2(Double(cx) + 0.5, Double(cy) + 0.5)
        var out: [Int] = [], mark = Set<Int>()
        for y in max(0, cy - r)...min(map.h - 1, cy + r) {
            for x in max(0, cx - r)...min(map.w - 1, cx + r) {
                let i = y * map.w + x
                guard map.open[i] || map.low[i] else { continue }
                let to = Vec2(Double(x) + 0.5, Double(y) + 0.5)
                guard from.dist(to) <= Simulation.sightRadius, map.sees(from, to) else { continue }
                if mark.insert(i).inserted { out.append(i) }
                for dy in -1...1 {
                    for dx in -1...1 {
                        let nx = x + dx, ny = y + dy
                        guard nx >= 0, ny >= 0, nx < map.w, ny < map.h else { continue }
                        let j = ny * map.w + nx
                        if !map.open[j] && !map.low[j] && mark.insert(j).inserted { out.append(j) }
                    }
                }
            }
        }
        return out
    }

    /// Can the player see this actor right now? The party always; anything else only on a tile
    /// somebody in the party has in view.
    public func inSight(_ a: Actor) -> Bool {
        guard Simulation.fogOfWar, !lit.isEmpty, a.baseTeam != .party, team(a) != .party else { return true }
        let x = Int(a.pos.x), y = Int(a.pos.y)
        guard x >= 0, y >= 0, x < map.w, y < map.h else { return false }
        return lit[y * map.w + x]
    }
}
