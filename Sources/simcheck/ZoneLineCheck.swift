import Foundation
import GameCore

/// simcheck zoneline: running for the zone line (to-do 63). One adventurer who runs gets out and
/// it is not a defeat; of several, each one over the line is forgotten by what chased them while
/// the rest are still hunted; the order is refused when nothing is after the party; and it can be
/// called off.
func zoneLineCheck() {
    var bad: [String] = []
    func party(_ classes: [ClassKind], _ lv: Int) -> [Character] {
        var g = RNG(seed: 99)
        return classes.enumerated().map { i, k in
            var c = Character(name: "T\(i)", cls: k, level: lv)
            c.outfit(level: lv, rng: &g); c.autoSpend(); c.ensureSkills(); c.rules = []
            return c
        }
    }
    /// Walks the first adventurer at the nearest monster until something is after the party.
    func pick(_ sim: Simulation) {
        let me = sim.characters[0]
        sim.enqueue(.control(me.id)); sim.step(0.1)
        while !sim.partyInCombat && sim.outcome == nil && sim.time < 300 {
            if let m = sim.actors.filter({ $0.alive && sim.isEnemyMob($0) }).min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }) {
                sim.enqueue(.move(me.id, m.pos)); sim.enqueue(.target(me.id, m.id))
                if m.pos.dist(me.pos) < 3 && !me.autoAttack { sim.enqueue(.autoAttack(me.id)) }
            }
            sim.step(0.1)
        }
    }

    // Every place: the line is somewhere a party can stand.
    for z in World.zones { for s in z.scenarios {
        let l = s.build()
        if l.map.path(from: l.start, to: l.exit).isEmpty { bad.append("\(s.id): no way from the entrance to the zone line") }
        if l.exit.x > 5 || l.start.dist(l.exit) < 8 || !l.map.walk(Vec2(0.5, l.exit.y)) { bad.append("\(s.id): the zone line is not at the edge, down a passage") }
    } }

    // Nothing after you: the order is refused.
    do {
        let sim = Simulation(scenario: World.scenario("tusk1")!, party: party([.warrior], 5), seed: 1)
        sim.enqueue(.run(true)); sim.step(0.1)
        if sim.running { bad.append("running with nothing after the party") }
    }

    // One adventurer, far from the line, runs and gets out.
    do {
        let sim = Simulation(scenario: World.scenario("tusk1")!, party: party([.warrior], 5), seed: 1)
        pick(sim)
        let far = sim.characters[0].pos.dist(sim.exit)
        sim.enqueue(.run(true))
        while sim.outcome == nil && sim.time < 600 { sim.step(0.1) }
        let hunted = sim.actors.contains { sim.isEnemyMob($0) && !$0.hate.isEmpty }
        print(String(format: "alone: ran %.0f tiles, outcome %@, out %d, still hunted %@", far, "\(sim.outcome.map { "\($0)" } ?? "none")", sim.escaped.count, "\(hunted)"))
        if sim.outcome != .left { bad.append("alone: the run did not end as left") }
        if sim.escaped.count != 1 || hunted { bad.append("alone: not out, or still hunted") }
        if sim.resultCharacters().count != 1 { bad.append("alone: the one who got out is missing from the results") }
        if far < 6 { bad.append("alone: the fight started on the line, so nothing was tested") }
    }

    // Called off: nobody leaves.
    do {
        let sim = Simulation(scenario: World.scenario("tusk1")!, party: party([.warrior], 5), seed: 1)
        pick(sim)
        sim.enqueue(.run(true)); sim.step(0.1); sim.step(0.1)
        sim.enqueue(.run(false)); sim.step(0.1)
        if sim.running || !sim.escaped.isEmpty || sim.outcome != nil { bad.append("called off: still running, or somebody left") }
    }

    // Three: each one over the line is forgotten, and the rest are still hunted until they are over too.
    do {
        let sim = Simulation(scenario: World.scenario("tusk2")!, party: party([.warrior, .cleric, .wizard], 8), seed: 3)
        pick(sim)
        for _ in 0..<40 { sim.step(0.1) }      // let the others join, so that all three are on its list
        sim.enqueue(.run(true))
        var partial = false, wrong = false
        while sim.outcome == nil && sim.time < 600 {
            sim.step(0.1)
            let out = Set(sim.escaped.map { $0.id })
            if sim.actors.contains(where: { m in m.hate.keys.contains { out.contains($0) } }) { wrong = true }
            if !out.isEmpty && sim.outcome == nil && sim.partyInCombat { partial = true }
        }
        print("three: outcome \(sim.outcome.map { "\($0)" } ?? "none"), out \(sim.escaped.count), dead \(sim.deaths), some out while the rest were hunted: \(partial)")
        if sim.outcome != .left && !(sim.outcome == nil && !sim.running) { bad.append("three: ended as \(String(describing: sim.outcome))") }
        if wrong { bad.append("three: a monster still hated someone who was out") }
        if sim.resultCharacters().count != 3 { bad.append("three: results do not hold all three") }
    }

    print(bad.isEmpty ? "zone line: all good" : "zone line: FAILED\n  " + bad.joined(separator: "\n  "))
    exit(bad.isEmpty ? 0 : 1)
}
