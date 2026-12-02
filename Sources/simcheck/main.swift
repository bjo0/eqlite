import Foundation
import GameCore

// Headless harness: runs scenarios with a fully scripted party and reports how it went.
// usage: simcheck [scenarioID|all] [level] [seed] [minutes]

let args = CommandLine.arguments
let which = args.count > 1 ? args[1] : "all"
let levelArg = args.count > 2 ? Int(args[2]) : nil
let seed = args.count > 3 ? UInt64(args[3]) ?? 1 : 1
let minutes = args.count > 4 ? Double(args[4]) ?? 40 : 40
let sizeArg = args.count > 5 ? Int(args[5]) : nil

func makeParty(level: Int, size: Int) -> [Character] {
    let six: [(String, Race, ClassKind)] = [
        ("Brakka", .ogre, .warrior), ("Sister Ione", .dwarf, .cleric), ("Vell", .highElf, .enchanter),
        ("Tam", .human, .monk), ("Oriss", .lorekin, .wizard), ("Fern", .woodElf, .druid),
    ]
    let more: [(String, Race, ClassKind)] = [
        ("Hale", .human, .paladin), ("Mother Ysa", .human, .cleric), ("Grol", .troll, .shaman),
        ("Pip", .halfling, .rogue), ("Lyre", .halfElf, .bard), ("Zeth", .darkElf, .necromancer),
    ]
    var rng = RNG(seed: 99)
    return (six + more).prefix(size).map { n, r, c in
        var ch = Character(name: n, race: r, cls: c, level: level)
        ch.outfit(level: level, rng: &rng)
        ch.autoSpend()
        // Test parties are seasoned: skills at 85% of cap rather than fresh.
        ch.ensureSkills()
        let seasoned = (ch.skillCap * 0.85).rounded()
        ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
        return ch
    }
}

func run(_ s: Scenario) {
    let lvl = levelArg ?? (s.levels.lowerBound + s.levels.upperBound + 1) / 2
    var party = makeParty(level: lvl, size: sizeArg ?? GroupRules.cap(for: s, topLevel: lvl))
    // Small groups have no monk: let whoever leads do the pulling.
    if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
    let sim = Simulation(scenario: s, party: party, seed: seed)
    sim.enqueue(.mode(.hold))
    var steps = 0
    let maxSteps = Int(minutes * 600)
    while sim.outcome == nil && steps < maxSteps { sim.step(0.1); steps += 1 }
    let out = sim.outcome.map { "\($0)" } ?? "timeout"
    let lv = sim.characters.map { "\($0.character!.cls.info.short)\($0.level)\($0.alive ? "" : "†")" }.joined(separator: " ")
    print(String(format: "%-8@ L%-2d x\(party.count) %-8@ %5.1f min  kills %3d  deaths %2d  loot %2d  [%@]", s.id, lvl, out, sim.time / 60, sim.kills, sim.deaths, sim.loot.count, lv))
    if args.contains("-v") { for l in sim.log.suffix(60) { print("   ", l) } }
}

for z in World.zones {
    for s in z.scenarios where which == "all" || which == s.id { run(s) }
}

if args.contains("-d"), let s = World.scenario(which) {
    let lvl = levelArg ?? (s.levels.lowerBound + s.levels.upperBound + 1) / 2
    let sim = Simulation(scenario: s, party: makeParty(level: lvl, size: s.maxParty), seed: seed)
    sim.enqueue(.mode(.hold))
    for i in 0..<Int(minutes * 600) where sim.outcome == nil {
        sim.step(0.1)
        if i % 300 == 0 {
            print(String(format: "t=%.0f engaged=%d kills=%d", sim.time, sim.engaged.count, sim.kills))
            for a in sim.characters {
                print(String(format: "   %-12@ hp%3.0f mana%3.0f pos(%.1f,%.1f) pull=%@ feign=%d cast=%@ goal=%@", a.name, a.hpPct, a.manaPct, a.pos.x, a.pos.y, "\(a.pull)", a.feigned ? 1 : 0, a.cast?.ability.name ?? "-", "\(String(describing: a.moveGoal))"))
            }
        }
    }
}

// simcheck queue: a player-ordered ability on a far monster should walk into range, then fire.
if which == "queue", let s = World.scenario("tusk1") {
    let sim = Simulation(scenario: s, party: makeParty(level: 2, size: 6), seed: seed)
    let monk = sim.characters.first { $0.character!.cls == .monk }!
    let far = sim.actors.filter { sim.isEnemyMob($0) && $0.pos.dist(monk.pos) > 14 }.min { $0.pos.dist(monk.pos) < $1.pos.dist(monk.pos) }!
    sim.enqueue(.control(monk.id))
    sim.enqueue(.cast(monk.id, "throw", far.id))
    let d0 = monk.pos.dist(far.pos)
    var firedAt: Double?, firedDist = 0.0
    for _ in 0..<300 where firedAt == nil {
        sim.step(0.1)
        if far.hate[monk.id] != nil { firedAt = sim.time; firedDist = monk.pos.dist(far.pos) }
    }
    print(String(format: "queue: target %@ started %.1f away; %@", far.name, d0,
                 firedAt.map { String(format: "thrown at t=%.1fs from %.1f away (range 11), queued now %@", $0, firedDist, monk.queued == nil ? "clear" : "STILL SET") } ?? "NEVER FIRED"))
}

// simcheck pl: does power-leveling work, and does it require the veteran to keep their hands off?
if which == "pl", let s = World.scenario("tusk1") {
    for (label, rules) in [
        ("veteran buffs and heals only", [Rule(.allyHPBelow, 60, "greaterheal"), Rule(.allyMissingBuff, 0, "thorns"),
                                           Rule(.allyMissingBuff, 0, "regrowth"), Rule(.allyMissingBuff, 0, "sow")]),
        ("veteran also nukes", [Rule(.allyHPBelow, 60, "greaterheal"), Rule(.allyMissingBuff, 0, "thorns"), Rule(.always, 0, "burn")]),
        ("recruit alone", nil as [Rule]?),
    ] {
        var rng = RNG(seed: 5)
        var recruit = Character(name: "Recruit", race: .human, cls: .warrior)
        recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        var party = [recruit]
        if let r = rules {
            var druid = Character(name: "Veteran", race: .woodElf, cls: .druid, level: 18)
            druid.outfit(level: 18, rng: &rng); druid.autoSpend(); druid.rules = r
            party.append(druid)
        }
        let sim = Simulation(scenario: s, party: party, seed: seed)
        sim.enqueue(.mode(.hold))
        for _ in 0..<Int(minutes * 600) where sim.outcome == nil { sim.step(0.1) }
        let rec = sim.characters[0]
        print(String(format: "pl: %-30@ %4.1f min  recruit level %2d%@  kills %d", label, sim.time / 60, rec.level, rec.alive ? "" : " (dead)", sim.kills))
    }
}

// simcheck range: a ranged spell ordered from far away should be cast from near its maximum range.
if which == "range", let s = World.scenario("tusk1") {
    var dru = Character(name: "Fern", race: .woodElf, cls: .druid)
    dru.autoSpend()
    let probe = Simulation(scenario: s, party: [dru], seed: seed)
    let targets = probe.actors.filter { probe.isEnemyMob($0) && $0.pos.dist(probe.start) > 13 && $0.pos.dist(probe.start) < 30 }.map { $0.id }
    for tid in targets {
        let sim = Simulation(scenario: s, party: [dru], seed: seed)
        let d = sim.characters[0]
        guard let t = sim.actor(tid) else { continue }
        sim.enqueue(.control(d.id))
        sim.enqueue(.cast(d.id, "burn", tid))
        var at: Double?
        for _ in 0..<400 where at == nil { sim.step(0.1); if d.cast != nil { at = d.pos.dist(t.pos) } }
        print(String(format: "range: %-12@ cast Burst of Flame (range 12) from %@", t.name, at.map { String(format: "%.1f", $0) } ?? "NEVER"))
    }
}
