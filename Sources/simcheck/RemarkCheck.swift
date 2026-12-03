import Foundation
import GameCore

/// `simcheck remarks`: checks what the adventurers say after a fight (every line has a speaker, a
/// direction and fewer than twenty words, names nobody, and every event has lines), counts them, and
/// plays guilds through to level 20 to see whether they run dry. `simcheck remarks acting` prints the
/// lines as a block for Assets/Voice/acting.txt.
func remarkCheck(_ args: [String]) {
    if args.count > 2, args[2] == "acting" {
        for k in ClassKind.allCases {
            let mine = Remarks.all.flatMap { $0.said }.filter { $0.who == k }
            print("## \(k.guide.speaker)")
            for s in mine { print(s.directed) }
            print("")
        }
        return
    }
    let all = Remarks.all, bad = Remarks.problems()
    let lines = all.flatMap { $0.said }
    let words = lines.reduce(0) { $0 + $1.text.split(separator: " ").count }
    let short = lines.filter { $0.text.split(separator: " ").count < 12 }.count
    print("\(all.count) remarks: \(all.filter { $0.said.count == 1 }.count) from one voice, \(all.filter { $0.said.count > 1 }.count) exchanges; \(lines.count) spoken lines, \(words) words, \(short) lines under twelve words")
    print("by event: " + Remark.Event.allCases.map { e in "\(e.rawValue) \(all.filter { $0.event == e }.count)" }.joined(separator: ", "))
    print("by speaker: " + ClassKind.allCases.map { k in "\(k.guide.name) \(lines.filter { $0.who == k }.count)" }.joined(separator: ", "))

    // A guild played to level 20: one adventurer to level 5, two to 10, three to 16, four after
    // (GroupRules), a new recruit at each step, four runs to a level. Each run is won four times in
    // five, and half the rest are walked out of; one in eight is a trial.
    func play(_ seed: UInt64, verbose: Bool = false, dryAt: inout [Int: Int]) -> (runs: Int, spoke: Int, dry: Int, lines: Int) {
        var rng = RNG(seed: seed)
        var pool = ClassKind.allCases
        var roster: [ClassKind] = []
        func recruit() { roster.append(pool.remove(at: rng.int(pool.count))) }
        recruit()
        var heard = Set<String>(), visited = Set<String>()
        var runs = 0, spoke = 0, dry = 0, said = 0
        let zones: [(String, ClosedRange<Int>)] = [("tusk1", 1...3), ("tusk2", 3...6), ("tusk3", 6...10), ("mire1", 8...12), ("reach1", 10...14),
                                                   ("mire2", 11...15), ("mire3", 14...19), ("reach2", 16...20)]
        for level in 1...20 {
            let size = GroupRules.maxGroup(level: level)
            while roster.count < size + (level > 3 ? 1 : 0) { recruit() }
            for n in 0..<4 {
                runs += 1
                var f = RemarkFacts()
                let party = Array(roster.shuffledBy(&rng).prefix(size))
                let here = zones.filter { $0.1.contains(level) }
                f.scenario = here.isEmpty ? "tusk1" : here[rng.int(here.count)].0
                f.trial = rng.chance(0.125)
                if f.trial { f.scenario = "trial" }
                f.end = rng.chance(0.8) ? .won : rng.chance(0.5) ? .lost : .left
                f.present = Set(party)
                f.home = Set(roster).subtracting(party)
                f.fell = f.end == .lost && !f.trial ? Set(party) : Set(party.filter { _ in rng.chance(0.2) })
                if n == 3 { f.levelled = Set(party) }
                if f.end != .lost, rng.chance(0.6) {
                    var r2 = RNG(seed: rng.next())
                    f.drops = [Item.generate(level: level, rarity: 1, rng: &r2)]
                }
                f.narrow = f.end == .won && rng.chance(0.15)
                f.kills = rng.int(16)
                f.first = !f.trial && visited.insert(f.scenario).inserted
                // Dry: something could have been said about this run, and all of it has been heard.
                let fitting = Remarks.all.filter { $0.fits(f) }
                // A second wipe is met with silence on purpose: each has one rueful line for it.
                let wiped = f.end == .lost && !f.trial
                if !wiped, !fitting.isEmpty, fitting.allSatisfy({ heard.contains($0.id) || $0.after != nil }) { dry += 1; dryAt[size, default: 0] += 1 }
                let got = Remarks.pick(f, heard: heard, rng: &rng)
                for r in got { heard.insert(r.id) }
                if !got.isEmpty { spoke += 1; said += got.count }
                if verbose, let r = got.first { print("   lv \(level) \(f.scenario) \(f.end): " + r.said.map { "\($0.who.guide.name): \($0.text)" }.joined(separator: " / ")) }
            }
        }
        return (runs, spoke, dry, said)
    }
    var dryAt: [Int: Int] = [:]
    var worst = (runs: 0, spoke: Int.max, dry: 0, lines: 0), dryMost = 0, total = 0
    let guilds = 200
    for s in 1...guilds {
        let p = play(UInt64(s), dryAt: &dryAt)
        if p.spoke < worst.spoke { worst = p }
        dryMost = max(dryMost, p.dry); total += p.spoke
    }
    let runs = worst.runs
    print("to level 20, \(guilds) guilds of \(runs) runs each: a remark after \(total / guilds) runs on average, \(worst.spoke) in the quietest guild; at most \(dryMost) runs where everything that fitted had been heard (wipes aside)")
    print("dry runs by party size, all guilds: " + dryAt.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: ", "))
    if args.contains("--show") { var d: [Int: Int] = [:]; _ = play(7, verbose: true, dryAt: &d) }
    // Two real runs, to see the facts come off the simulation: the harness's warrior and cleric
    // hunting the Lower Slope, and a level-1 wizard who walks at the nearest monster and does
    // nothing else.
    var failures = bad
    for (id, classes, level) in [("tusk1", [ClassKind.warrior, .cleric], 4), ("tusk1", [.wizard], 1)] {
        guard let s = World.scenario(id) else { failures.append("no scenario \(id)"); continue }
        let doomed = classes == [.wizard]
        var party = makeParty(level: level, size: classes.count)
        if doomed {
            var c = Character(name: "Aldous", cls: .wizard, level: 1)
            var g = RNG(seed: 99)
            c.outfit(level: 1, rng: &g); c.autoSpend(); c.ensureSkills(); c.rules = []
            party = [c]
        }
        let sim = Simulation(scenario: s, party: party, seed: 3)
        if doomed { sim.enqueue(.control(sim.characters[0].id)) } else { sim.enqueue(.mode(.hold)) }
        var steps = 0
        while sim.outcome == nil && steps < 18000 {
            let me = sim.characters[0]
            if doomed, me.alive, let m = sim.actors.filter({ $0.alive && sim.isEnemyMob($0) }).min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }) { sim.enqueue(.move(me.id, m.pos)) }
            sim.step(0.1); steps += 1
        }
        let f = Remarks.facts(of: sim, won: sim.outcome == .victory, roster: party, levelled: [], loot: sim.loot, firstVisit: true, before: QuestLog())
        var rng = RNG(seed: 1)
        var got: [Remark] = []
        for _ in 0..<20 where got.isEmpty { got = Remarks.pick(f, heard: [], rng: &rng) }
        print("\(s.name), \(classes.map { $0.info.short }.joined(separator: "+")) at \(level): \(f.end), \(f.kills) kills, fell \(f.fell.map { $0.info.short }), narrow \(f.narrow); "
              + (got.first.map { r in r.said.map { "\($0.who.guide.name): \($0.text)" }.joined(separator: " / ") } ?? "nothing said"))
        if doomed, !(f.end == .lost && f.fell == [.wizard] && got.first?.event == .wipe) { failures.append("a lone wipe was not read as one") }
        if got.isEmpty { failures.append("nothing to say after \(s.name)") }
    }
    if dryMost > runs / 20 { failures.append("a guild ran dry: \(dryMost) of \(runs) runs had nothing unheard to say") }
    print(failures.isEmpty ? "remarks: all good" : "remarks: \(failures.count) PROBLEMS\n  " + failures.joined(separator: "\n  "))
    exit(failures.isEmpty ? 0 : 1)
}

extension Array {
    func shuffledBy(_ rng: inout RNG) -> [Element] {
        var a = self
        for i in stride(from: a.count - 1, to: 0, by: -1) { a.swapAt(i, rng.int(i + 1)) }
        return a
    }
}
