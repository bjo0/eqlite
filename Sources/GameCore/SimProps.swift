import Foundation

// Things in a zone that are not monsters: levers, inscriptions, doors, chests, people to talk to,
// and the puzzles built out of them.

public enum PropKind: String { case lever, stone, brazier, bell, banner, idol, candle, plate, chest, sign, door, cage, person }

/// What using an object, or solving or fumbling a puzzle, does.
public enum Act {
    case open(String)                    // a door, by id
    case spawn(String, Double, Double)   // a monster, by template key, at a tile
    case flag(String)
    case item(String)                    // quest item
    case loot(String)                    // equipment, by loot-table id; once per guild
    case note(String)                    // something to read
    case say(String)
    case weaken(String, Double)          // a monster kind loses this fraction of its health
    case strip(String, String)           // a monster kind loses an ability
    case depart(String)                  // a monster kind leaves, unharmed; if it was the objective, the zone is over
}

public struct Prop {
    public let id: String
    public let kind: PropKind
    public let name: String
    public var pos: Vec2
    public var on = false
    public var tiles: [Int] = []         // a door's tiles: walls until it opens
    public var note: String?
    public var talk: String?             // npc id
    public var needs: Cond?
    public var refusal = ""
    public var acts: [Act] = []
    public var offAt = 0.0
}

public struct Puzzle {
    public enum Kind {
        case order                       // use the objects in the order listed; a wrong one starts over
        case lights([String: [String]])  // each object flips itself and these others; all lit wins
        case together(Double)            // each stays down this long; all down at once wins
        case chain(Double)               // in order, each within this long of the last
    }
    public let id: String, name: String
    public let kind: Kind
    public let props: [String]
    public let start: [String]           // lit at the outset (lights only)
    public let solve: [Act], fail: [Act]
    public var step = 0
    public var solved = false
    public var lastAt = 0.0
}

extension MapBuilder {
    public mutating func prop(_ id: String, _ kind: PropKind, _ name: String, _ x: Int, _ y: Int, note: String? = nil, talk: String? = nil,
                              needs: Cond? = nil, refusal: String = "", acts: [Act] = []) {
        fill(x, y, 1, 1, true)
        var p = Prop(id: id, kind: kind, name: name, pos: Vec2(Double(x) + 0.5, Double(y) + 0.5))
        p.note = note; p.talk = talk; p.needs = needs; p.refusal = refusal; p.acts = acts
        props.append(p)
    }

    /// A door across these tiles. Carve the opening first; it is walled up again until the door opens.
    public mutating func door(_ id: String, _ name: String, _ x: Int, _ y: Int, _ w: Int, _ h: Int, needs: Cond? = nil, refusal: String = "") {
        var p = Prop(id: id, kind: .door, name: name, pos: Vec2(Double(x) + Double(w) / 2, Double(y) + Double(h) / 2))
        for yy in y..<(y + h) { for xx in x..<(x + w) { p.tiles.append(yy * map.w + xx) } }
        p.needs = needs; p.refusal = refusal
        if needs != nil { p.acts = [.open(id)] }
        props.append(p)
    }

    public mutating func puzzle(_ id: String, _ name: String, _ kind: Puzzle.Kind, _ ids: [String], start: [String] = [], solve: [Act], fail: [Act] = []) {
        puzzles.append(Puzzle(id: id, name: name, kind: kind, props: ids, start: start, solve: solve, fail: fail))
    }
}

extension Simulation {
    public func prop(_ id: String) -> Prop? { props.first { $0.id == id } }
    var level: Int { characters.map { $0.level }.max() ?? 1 }

    func tell(_ news: [String]) {
        for n in news { say(n) }
        if news.contains(where: { $0.hasPrefix("Quest complete") || $0.hasPrefix("Journal") }) { fx.append(.sound("ding")) }
    }

    /// Where to stand to use something: the walkable tile nearest it, nearer the user on a tie.
    func standBy(_ p: Prop, from a: Vec2) -> Vec2? {
        var best: Vec2?, score = Double.infinity
        let cx = Int(p.pos.x), cy = Int(p.pos.y)
        for y in (cy - 3)...(cy + 3) { for x in (cx - 3)...(cx + 3) where map.ok(x, y) {
            let c = Vec2(Double(x) + 0.5, Double(y) + 0.5)
            let s = c.dist(p.pos) + c.dist(a) * 0.05
            if s < score && (c.dist(a) < 0.1 || !map.path(from: a, to: c).isEmpty) { score = s; best = c }
        } }
        return best
    }

    func reach(_ p: Prop) -> Double { p.kind == .door ? 2.6 : 1.9 }

    func order(_ a: Actor, toUse id: String) {
        guard a.alive, !incapacitated(a), let p = prop(id) else { return }
        if p.kind == .door && p.on { return }
        if a.pos.dist(p.pos) <= reach(p) { use(id, by: a); return }
        guard let spot = standBy(p, from: a.pos) else { say("You cannot get to \(p.name)."); return }
        if a.feigned { a.feigned = false }
        if castingSpell(a) { interrupt(a) }
        a.useGoal = id; a.moveGoal = .point(spot); a.chase = false; a.path = []; a.queued = nil; a.steer = nil
    }

    /// Called every step: characters arriving at what they were sent to use, plates being stood on, timers running out.
    func tickProps() {
        for a in characters where a.alive {
            guard let id = a.useGoal else { continue }
            guard let p = prop(id) else { a.useGoal = nil; continue }
            if a.pos.dist(p.pos) <= reach(p) { a.useGoal = nil; a.moveGoal = nil; use(id, by: a) }
            else if a.moveGoal == nil { a.useGoal = nil }
        }
        for i in props.indices {
            if props[i].kind == .plate && !props[i].on, let a = characters.first(where: { $0.alive && $0.pos.dist(props[i].pos) < 0.9 }) {
                use(props[i].id, by: a)
            }
            if props[i].on && props[i].offAt > 0 && time >= props[i].offAt {
                props[i].on = false; props[i].offAt = 0
                say("\(props[i].name) rises again.")
            }
        }
        for i in puzzles.indices where !puzzles[i].solved && puzzles[i].step > 0 {
            if case .chain(let secs) = puzzles[i].kind, time - puzzles[i].lastAt > secs {
                say("\(puzzles[i].name): too slow. The sound dies away.")
                reset(i)
            }
        }
    }

    func setOn(_ id: String, _ on: Bool) {
        if let i = props.firstIndex(where: { $0.id == id }) { props[i].on = on; if !on { props[i].offAt = 0 } }
    }

    func reset(_ z: Int) {
        puzzles[z].step = 0
        for id in puzzles[z].props { setOn(id, puzzles[z].start.contains(id)) }
    }

    public func use(_ id: String, by a: Actor) {
        guard let i = props.firstIndex(where: { $0.id == id }) else { return }
        let p = props[i]
        if let c = p.needs, !Story.test(c, quests, level: level), p.kind == .chest, a.character?.cls == .rogue {
            // A rogue needs no key for a strongbox.
            say("\(a.name) picks the lock on \(p.name).")
            fx.append(.text(a.id, "lock picked"))
        } else if let c = p.needs, !Story.test(c, quests, level: level) {
            say(p.refusal.isEmpty ? "\(p.name) will not budge." : p.refusal)
            fx.append(.text(a.id, "locked"))
            return
        }
        if let n = p.note { Story.read(n, &quests); reading = n; fx.append(.sound("loot")) }
        if let t = p.talk { talkTo = t }
        if let z = puzzles.firstIndex(where: { $0.props.contains(id) }) {
            if !puzzles[z].solved { work(z, i, by: a) }
        } else if !p.on || p.kind == .sign || p.kind == .person {
            if p.kind != .door { props[i].on = true }
            run(p.acts, at: p.pos)
        }
        quests.set("used." + id)
        tell(Story.settle(&quests))
    }

    func work(_ z: Int, _ i: Int, by a: Actor) {
        let id = props[i].id
        let pz = puzzles[z]
        fx.append(.sound("click"))
        switch pz.kind {
        case .order, .chain:
            if props[i].on { return }
            if pz.props[pz.step] == id {
                props[i].on = true
                puzzles[z].step += 1; puzzles[z].lastAt = time
                fx.append(.text(a.id, "\(puzzles[z].step)/\(pz.props.count)"))
                if puzzles[z].step == pz.props.count { solved(z) }
            } else {
                say("\(pz.name): that was not right. Everything falls back as it was.")
                reset(z)
                run(pz.fail, at: props[i].pos)
            }
        case .lights(let wires):
            for t in [id] + (wires[id] ?? []) { if let p = prop(t) { setOn(t, !p.on) } }
            if pz.props.allSatisfy({ prop($0)?.on ?? false }) { solved(z) }
        case .together(let secs):
            props[i].on = true; props[i].offAt = time + secs
            let down = pz.props.filter { prop($0)?.on ?? false }.count
            fx.append(.text(a.id, "\(down)/\(pz.props.count)"))
            if down == pz.props.count { solved(z) }
        }
    }

    func solved(_ z: Int) {
        puzzles[z].solved = true
        for id in puzzles[z].props { if let i = props.firstIndex(where: { $0.id == id }) { props[i].on = true; props[i].offAt = 0 } }
        say("\(puzzles[z].name): solved.")
        fx.append(.sound("ding"))
        quests.set("solved." + puzzles[z].id)
        run(puzzles[z].solve, at: prop(puzzles[z].props.last ?? "")?.pos ?? start)
    }

    func run(_ acts: [Act], at pos: Vec2) {
        for act in acts {
            switch act {
            case .open(let d):
                guard let i = props.firstIndex(where: { $0.id == d }), !props[i].on else { continue }
                props[i].on = true
                for t in props[i].tiles { map.open[t] = true }
                sightFrom = [:]
                say("\(props[i].name) grinds open.")
                fx.append(.sound("door"))
            case .spawn(let key, let x, let y):
                guard scenario.templates[key] != nil else { continue }
                // A tree or a wall may be where the map asked for it: take the nearest floor instead.
                var at = Vec2(x + 0.5, y + 0.5)
                if !map.walk(at) {
                    let near = (-3...3).flatMap { dy in (-3...3).map { dx in Vec2(at.x + Double(dx), at.y + Double(dy)) } }.filter { map.walk($0) }
                    guard let best = near.min(by: { $0.dist(at) < $1.dist(at) }) else { continue }
                    at = best
                }
                spawns.append(SpawnState(point: SpawnPoint(key: key, pos: at, roam: 0, respawn: nil), respawnAt: nil))
                spawnMob(spawns.count - 1)
            case .flag(let f): quests.set(f)
            case .item(let i):
                guard let it = Story.item[i], (quests.items[i] ?? 0) == 0 else { continue }
                quests.items[i] = 1
                say("You take \(it.name).")
                let quest = Story.current(quests).first { c in if case .collect(i) = c.goal.kind { return true }; return false }?.quest.name
                fx.append(.found(it.name, quest.map { "for \($0)" } ?? it.blurb))
            case .loot(let id):
                guard let it = Loot.items[id], !quests.has("looted." + id) else { continue }
                quests.set("looted." + id)
                let made = it.make(level: scenario.levels.upperBound, rng: &rng)
                loot.append(made); say("Loot: \(made.name)"); fx.append(.sound("loot"))
            case .note(let n): Story.read(n, &quests); reading = n
            case .say(let s): say(s)
            case .weaken(let key, let f):
                for m in actors where m.alive && m.tmpl?.key == key {
                    m.maxHP = (m.maxHP * (1 - f)).rounded(); m.hp = min(m.hp, m.maxHP)
                }
            case .strip(let key, let ab):
                for m in actors where m.tmpl?.key == key { m.abilities.removeAll { $0 == ab } }
            case .depart(let key):
                let gone = Set(actors.filter { $0.tmpl?.key == key }.map { $0.id })
                guard !gone.isEmpty else { continue }
                for a in actors { a.hate = a.hate.filter { !gone.contains($0.key) } }
                remove(gone)
                if key == scenario.objective { objectiveGone = true }
            }
        }
    }

    /// What earlier deeds have earned the guild in this place, applied as the zone is entered.
    func boons() {
        for (flag, scen, acts) in Story.boons where scen == scenario.id && quests.has(flag) { run(acts, at: start) }
    }
}
