import Foundation
import GameCore

/// simcheck afterwords: what Edda says after a trial (to-do 70). Checks the lines themselves, then
/// plays a few trials on their stock scripts and prints what would be said, and checks that a win
/// gets its lesson once and a loss gets one plain line.
/// simcheck afterwords ways: the fourteen ways of acting, side by side.
/// simcheck afterwords book: every line.
func afterwordCheck(_ args: [String]) {
    if args.contains("ways") {
        for k in ClassKind.allCases { let w = Afterwords.ways[k]!; print("\(k.guide.name) the \(k.rawValue): \(w.name). \(w.gist)") }
        print("Any trial for more than one: \(Afterwords.together).")
        exit(0)
    }
    if args.contains("book") {
        for r in Afterwords.script() { print("\(r.tag)\t\(r.directed)") }
        exit(0)
    }
    var bad = Afterwords.problems()
    print("\(Afterwords.script().count) lines, \(World.trials.flatMap { $0.scenarios }.filter { !$0.classes.isEmpty }.count) trials with a lesson")

    func hero(_ k: ClassKind, _ lv: Int) -> Character {
        var g = RNG(seed: 99)
        var c = Character(name: "T", cls: k, level: lv)
        c.outfit(level: lv, rng: &g); c.autoSpend(); c.ensureSkills()
        return c
    }
    func play(_ id: String, level: Int? = nil, seed: UInt64 = 1, idle: Bool = false) -> (Simulation, Scenario) {
        let s = World.scenario(id)!
        var party = s.classes.map { hero($0, level ?? s.levels.lowerBound) }
        if !idle, !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
        let sim = Simulation(scenario: s, party: party, seed: seed)
        if idle {
            // Walk at the nearest monster and do nothing else: a loss with nothing used.
            let me = sim.characters[0]
            sim.enqueue(.control(me.id)); sim.step(0.1)
            while sim.outcome == nil && sim.time < 600 {
                if let m = sim.actors.filter({ $0.alive && sim.isEnemyMob($0) }).min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }), me.alive { sim.enqueue(.move(me.id, m.pos)) }
                sim.step(0.1)
            }
        } else {
            sim.enqueue(.mode(.hold))
            while sim.outcome == nil && sim.time < 1800 { sim.step(0.1) }
        }
        return (sim, s)
    }
    var heard = Set<String>()
    for id in ["war3", "clr3", "dru3", "wiz10", "enc10", "thorn1"] {
        let (sim, s) = play(id)
        let won = sim.outcome == .victory
        let f = Afterwords.facts(of: sim, won: won, lostBefore: 0, usuallyHome: false)
        let said = Afterwords.said(f, scenario: s, lost: sim.outcome == .defeat, heard: heard)
        print("\(id) \(won ? "won" : sim.outcome == .defeat ? "lost" : "timed out"): briefed \(f.briefed.map { $0.name }), praise \(Afterwords.manners(f).map { $0.rawValue }) used \(sim.used.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: " "))")
        for l in said { print("    \(l.name): \(l.text)") }
        if won {
            if said.first?.id != Afterwords.taught(s).map({ Story.lineID("edda", $0.replacingOccurrences(of: "\\[[^\\]]*\\]\\s*", with: "", options: .regularExpression)) }) { bad.append("\(id): a win did not open with what it taught") }
            heard.formUnion(said.map { $0.id })
            let again = Afterwords.said(f, scenario: s, lost: false, heard: heard)
            if again.contains(where: { $0.id == said[0].id }) { bad.append("\(id): the lesson was said twice") }
        } else if sim.outcome == .defeat, said.count != 1 { bad.append("\(id): a loss did not get one line") }
    }
    // A trial lost by walking in and doing nothing: one line, and it names what was never used or says it was quick.
    for id in ["dru3", "war3"] {
        let (sim, s) = play(id, idle: true)
        let f = Afterwords.facts(of: sim, won: false, lostBefore: 0, usuallyHome: false)
        let said = Afterwords.said(f, scenario: s, lost: sim.outcome == .defeat, heard: [])
        print("\(id) walked in and did nothing: \(Afterwords.reason(f).0.rawValue)")
        for l in said { print("    \(l.name): \(l.text)") }
        if sim.outcome != .defeat || said.count != 1 { bad.append("\(id): doing nothing did not end in one line") }
    }
    // Praise that depends on the save, not the fight.
    var f = Afterwords.Facts(); f.won = true; f.seats = [.monk]; f.lostBefore = 3; f.usuallyHome = true
    if Afterwords.manners(f).first != .persisted { bad.append("trying again is not what is praised first") }
    f.lostBefore = 0
    if Afterwords.manners(f).first != .home { bad.append("the one who stays home is not praised") }
    // A sitting: a story beat closes the ledger once; three outings close it; six ask why; nine say the last thing; then nothing.
    var said = Set<Sitting.Kind>(), order: [String] = []
    for n in 1...12 {
        if let (k, note) = Sitting.due(outings: n, beat: n == 1, said: said, seed: n) {
            said.insert(k); order.append("\(n):\(k.rawValue)")
            if n == 1 || n == 6 { print("    outing \(n), \(note.title): \(note.text)") }
        }
    }
    print("a sitting of twelve: \(order.joined(separator: " "))")
    if order != ["1:beat", "3:enough", "6:why", "9:sunk"] { bad.append("a sitting did not go beat, enough, why, sunk: \(order)") }
    if Sitting.due(outings: 2, beat: false, said: [], seed: 0) != nil { bad.append("the ledger closed after two outings and no story") }
    bad += Sitting.problems()
    print(bad.isEmpty ? "afterwords: all good" : "afterwords: FAILED\n  " + bad.joined(separator: "\n  "))
    exit(bad.isEmpty ? 0 : 1)
}
