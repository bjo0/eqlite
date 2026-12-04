import Foundation
import GameCore

// Headless harness: runs scenarios with a fully scripted party and reports how it went.
// usage: simcheck [scenarioID|all] [level] [seed] [minutes]

let args = CommandLine.arguments
// NOTICE=<seconds> overrides how long an idle monster takes to react (0 = at once, as it used to be).
if let v = ProcessInfo.processInfo.environment["NOTICE"].flatMap(Double.init) { Simulation.noticeDelay = v }
let which = args.count > 1 ? args[1] : "all"
let levelArg = args.count > 2 ? Int(args[2]) : (args.count > 3 && args[1] == "trials" ? Int(args[3]) : nil)
let seed = args.count > 3 ? UInt64(args[3]) ?? 1 : 1
let minutes = args.count > 4 ? Double(args[4]) ?? 40 : 40
let sizeArg = args.count > 5 ? Int(args[5]) : nil
if args.contains("--nomed") { Simulation.midFightMeditate = false }

func makeParty(level: Int, size: Int) -> [Character] {
    let six: [(String, ClassKind)] = [
        ("Brakka", .warrior), ("Sister Ione", .cleric), ("Vell", .enchanter),
        ("Tam", .monk), ("Oriss", .wizard), ("Fern", .druid),
    ]
    let more: [(String, ClassKind)] = [
        ("Hale", .paladin), ("Grol", .shaman), ("Pip", .rogue), ("Lyre", .bard),
        ("Zeth", .necromancer), ("Wren", .ranger), ("Mord", .shadowKnight), ("Ansa", .magician),
    ]
    var rng = RNG(seed: 99)
    // --party WAR,CLR,DRU: the classes to take, by short name, in place of the stock six.
    var picks = Array((six + more).prefix(size))
    // A level of their own with WAR:12; without one, the level the scenario asks for.
    var own: [Int?] = picks.map { _ in nil }
    if let i = args.firstIndex(of: "--party"), i + 1 < args.count {
        var asked: [(ClassKind, Int?)] = []
        for word in args[i + 1].split(separator: ",") {
            let k = word.split(separator: ":").map(String.init)
            guard let c = ClassKind.allCases.first(where: { $0.info.short.lowercased() == k[0].lowercased() }) else { continue }
            asked.append((c, k.count > 1 ? Int(k[1]) : nil))
        }
        picks = asked.map { c, _ in (c.info.name, c) }
        own = asked.map { $0.1 }
    }
    return picks.enumerated().map { i, p in
        let (n, c) = p
        let level = own[i] ?? level
        var ch = Character(name: n, cls: c, level: level)
        ch.outfit(level: level, rng: &rng)
        ch.autoSpend()
        // Test parties are seasoned: skills at 85% of cap rather than fresh.
        ch.ensureSkills()
        let seasoned = (ch.skillCap * 0.85).rounded()
        ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
        return ch
    }
}

if which == "prizes" {
    // Nothing holds anyone back: a warrior floods straight to the cap. Every duo and trio has a reward for each
    // seat, and every trial a briefing.
    var w = Character(name: "Brakka", cls: .warrior, level: 1)
    _ = w.addXP(100_000_000)
    print("warrior after a flood of xp:", w.level)
    var bad: [String] = []
    for s in World.duos.scenarios + World.trios.scenarios {
        let items = s.seatRewards.compactMap { Loot.items[$0] }
        if items.count != s.seats.count { bad.append("\(s.id): \(items.count) rewards for \(s.seats.count) seats") }
        for (seat, it) in zip(s.seats, items) where Set(seat) != Set(it.classes ?? []) { bad.append("\(s.id): \(it.name) is for \(it.classes ?? []), seat takes \(seat)") }
        for it in items { if let p = it.proc, Abilities.all[p] == nil { bad.append("\(it.name): no proc \(p)") }; if let c = it.click, Abilities.all[c] == nil { bad.append("\(it.name): no click \(c)") } }
        print(s.id.padding(toLength: 9, withPad: " ", startingAt: 0), "\(s.levels.lowerBound)", s.seats.map { $0.map { $0.info.short }.joined(separator: "/") }.joined(separator: " + "), "→", items.map { $0.name }.joined(separator: ", "))
    }
    for s in World.commissions.scenarios where s.id != "watch" && !World.gearChecks.contains(where: { $0.id == s.id }) {
        guard let it = s.reward.flatMap({ Loot.items[$0] }) else { bad.append("\(s.id): no commission piece"); continue }
        print(s.id.padding(toLength: 9, withPad: " ", startingAt: 0), s.seats.map { $0.map { $0.info.short }.joined(separator: "/") }.joined(separator: " + "), "→", it.name, "for", (it.classes ?? []).map { $0.info.short }.joined(separator: " "))
    }
    let silent = World.trials.flatMap { $0.scenarios }.filter { s in !Story.people.contains { $0.id == "scene" && $0.topics.contains { $0.key == s.id } } }
    print(silent.isEmpty ? "every trial has a briefing" : "no briefing: " + silent.map { $0.id }.joined(separator: ", "))
    for b in bad { print("BAD", b) }
    exit(w.level == Character.levelCap && silent.isEmpty && bad.isEmpty ? 0 : 1)
}
// simcheck gearcheck [id]: each fight the commissions' gear is for, at 50, by a six that holds the classes
// it wants: in plain gear, with each one class's pieces alone, and with all of them. It should be lost
// without them and won with them. --hp, --dmg, --mend, --rally try a different boss without rebuilding the game.
if which == "gearcheck" {
    let only = args.count > 2 && Int(args[2]) == nil && !args[2].isEmpty && !args[2].hasPrefix("-") ? args[2] : nil
    let stock: [ClassKind] = [.warrior, .cleric, .enchanter, .monk, .wizard, .druid]
    let names = ["Brakka", "Sister Ione", "Vell", "Tam", "Oriss", "Fern"]
    func num(_ f: String) -> Double? { args.firstIndex(of: f).flatMap { $0 + 1 < args.count ? Double(args[$0 + 1]) : nil } }
    var failed = false
    for check in World.gearChecks where only == nil || only == check.id {
        guard var s = World.scenario(check.id) else { continue }
        if var m = s.templates[s.objective] {
            m.hp = num("--hp") ?? m.hp; m.dmg = num("--dmg") ?? m.dmg; m.mend = num("--mend") ?? m.mend; m.rally = num("--rally") ?? m.rally
            s.templates[s.objective] = m
        }
        // The stock six, with each class the fight wants taking the place of the stock one most like it.
        var six = stock
        let swaps: [ClassKind: ClassKind] = [.paladin: .warrior, .shadowKnight: .warrior, .shaman: .druid, .necromancer: .wizard, .rogue: .wizard, .ranger: .druid,
                                             .magician: .monk, .bard: .enchanter]
        for c in check.classes where !six.contains(c) { if let out = swaps[c], let i = six.firstIndex(of: out) { six[i] = c } }
        func pieces(_ c: ClassKind) -> [String] { World.commissionGear.filter { $0.classes == [c] }.map { $0.id } }
        var kits: [(String, [String])] = [("plain", [])]
        kits += check.classes.map { ($0.info.name + "'s", pieces($0)) }
        kits.append(("all", check.classes.flatMap(pieces)))
        print("\(s.name): " + six.map { $0.info.short }.joined(separator: " "))
        for (n, (label, kit)) in kits.enumerated() {
            var line = "  " + label.padding(toLength: 16, withPad: " ", startingAt: 0)
            var wins = 0
            for sd in UInt64(1)...5 {
                var rng = RNG(seed: 99)
                var party = six.enumerated().map { i, c -> Character in
                    var ch = Character(name: stock[i] == c ? names[i] : c.info.name, cls: c, level: levelArg ?? 50)
                    ch.outfit(level: ch.level, rng: &rng); ch.autoSpend(); ch.ensureSkills()
                    let seasoned = (ch.skillCap * 0.85).rounded()
                    ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
                    return ch
                }
                var r = RNG(seed: 7)
                for id in kit { if let li = Loot.items[id], let i = party.firstIndex(where: { li.classes?.contains($0.cls) ?? false }) { party[i].equip(li.make(level: party[i].level, rng: &r)) } }
                party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0)
                let sim = Simulation(scenario: s, party: party, seed: sd)
                sim.enqueue(.mode(.hold))
                var steps = 0
                while sim.outcome == nil && steps < 24000 { sim.step(0.1); steps += 1 }
                if sim.outcome == .victory { wins += 1 }
                let boss = sim.actors.first { $0.tmpl?.key == s.objective }
                line += String(format: "  %@ %4.1fm %3.0f%%", sim.outcome.map { "\($0)".prefix(3).description } ?? "tim", sim.time / 60, boss.map { $0.alive ? 100 * $0.hp / $0.maxHP : 0 } ?? 0)
            }
            print(line, " wins \(wins)/5")
            if n == kits.count - 1 ? wins < 3 : wins > 2 { failed = true }
        }
    }
    print(failed ? "gearcheck: a fight is won without its gear, or lost with it" : "gearcheck: every fight is lost without its gear and won with it")
    exit(failed ? 1 : 0)
}
if which == "story" { storyCheck(args, party: makeParty(level: 35, size: 1)); exit(0) }
if which == "remarks" { remarkCheck(args) }
if which == "songs" { songCheck(args) }
if which == "zoneline" { zoneLineCheck() }
if which == "groups" { groupCheck() }
if which == "afterwords" { afterwordCheck(args) }

// simcheck ladder [id]: each rung of the raid ladder, the dragon alone against the fourteen at 50, dressed
// three ways: harness gear, with what the trials give, and with that and everything the rungs below drop.
// A rung should be out of reach in the first, hard in the second and there to be won in the third.
if which == "ladder" {
    let only = args.count > 2 && !args[2].isEmpty ? args[2] : nil
    let trialGear = World.raidTrials.compactMap { World.scenario($0) }.flatMap { $0.prizes }
    func drops(_ sid: String) -> [String] {
        guard let s = World.scenario(sid) else { return [] }
        return s.templates.values.filter { $0.named }.flatMap { m in (Loot.tables[m.key] ?? []).flatMap { $0.picks.map { $0.0 } } }
    }
    func dress(_ party: inout [Character], _ kit: [String]) {
        var r = RNG(seed: 7)
        for id in kit {
            guard let li = Loot.items[id] else { continue }
            let it = li.make(level: 50, rng: &r)
            for i in party.indices where it.usable(by: party[i].cls) {
                let old = party[i].gear[it.slot.rawValue]
                if old.map({ it.score(for: party[i].cls) > $0.score(for: party[i].cls) }) ?? true { party[i].equip(it) }
            }
        }
    }
    for (n, sid) in World.ladder.enumerated() where only == nil || only == sid {
        guard let s = World.scenario(sid) else { continue }
        let below = World.ladder.prefix(n).flatMap(drops)
        for (label, kit) in [("harness", [String]()), ("trials", trialGear), ("ladder", trialGear + below)] {
            var wins = 0, left = 0.0, mins = 0.0, dead = 0, health = 0.0
            for sd in 1...4 {
                var party = makeParty(level: 50, size: 14)
                dress(&party, kit)
                // --hp, --dmg, --mend, --weapon, --magic: try a different dragon without rebuilding the game.
                var lair = World.lair(s)
                if var m = lair.templates[s.objective] {
                    func num(_ f: String) -> Double? { args.firstIndex(of: f).flatMap { $0 + 1 < args.count ? Double(args[$0 + 1]) : nil } }
                    m.hp = num("--hp") ?? m.hp; m.dmg = num("--dmg") ?? m.dmg; m.mend = num("--mend") ?? m.mend
                    m.weapon = num("--weapon") ?? m.weapon; m.magic = num("--magic") ?? m.magic
                    lair.templates[s.objective] = m
                }
                let sim = Simulation(scenario: lair, party: party, seed: UInt64(sd))
                let boss = sim.actors.first { $0.tmpl?.key == s.objective }!
                sim.enqueue(.assist(boss.id))
                var steps = 0
                while sim.outcome == nil && steps < 18000 { sim.step(0.1); steps += 1 }
                if boss.alive { left += boss.hp / boss.maxHP } else { wins += 1 }
                mins += sim.time / 60; dead += sim.deaths; health = boss.maxHP
            }
            print(String(format: "ladder: %-8@ %-8@ won %d of 4, %4.1f min, %4.1f deaths a try, dragon (%.0f hp) left with %.0f%% when lost", sid, label, wins, mins / 4, Double(dead) / 4, health, wins == 4 ? 0 : 100 * left / Double(4 - wins)))
        }
    }
    exit(0)
}

// simcheck roost [level]: Vaskyr alone against the group of five the guild has at 28, bells unrung and
// crucibles cold, then with her roar stripped and a tenth off her as the puzzles leave her.
if which == "roost", let s = World.scenario("ember3") {
    for lvl in [levelArg ?? 30, (levelArg ?? 30) + 3] {
        for eased in [false, true] {
            var wins = 0, left = 0.0, mins = 0.0
            for sd in 1...4 {
                var lair = World.lair(s)
                if var m = lair.templates[s.objective] {
                    func num(_ f: String) -> Double? { args.firstIndex(of: f).flatMap { $0 + 1 < args.count ? Double(args[$0 + 1]) : nil } }
                    m.hp = num("--hp") ?? m.hp; m.dmg = num("--dmg") ?? m.dmg
                    lair.templates[s.objective] = m
                }
                let sim = Simulation(scenario: lair, party: makeParty(level: lvl, size: 5), seed: UInt64(sd))
                let boss = sim.actors.first { $0.tmpl?.key == s.objective }!
                if eased { boss.hp *= 0.9; boss.abilities.removeAll { $0 == "dragonfear" } }
                sim.enqueue(.assist(boss.id))
                var steps = 0
                while sim.outcome == nil && steps < 18000 { sim.step(0.1); steps += 1 }
                if boss.alive { left += boss.hp / boss.maxHP } else { wins += 1 }
                mins += sim.time / 60
            }
            print(String(format: "roost: L%d %@ won %d of 4, %4.1f min, left with %.0f%% when lost", lvl, eased ? "eased" : "cold ", wins, mins / 4, wins == 4 ? 0 : 100 * left / Double(4 - wins)))
        }
    }
    exit(0)
}

// simcheck lair [id] [level]: fourteen in harness gear straight at each raid's dragon, with nothing
// in the way. A floor on difficulty: no resist gear from the tables, nothing weakened first.
if which == "lair" {
    let only = args.count > 2 && Int(args[2]) == nil && !args[2].isEmpty ? args[2] : nil
    for s in World.zones.flatMap({ $0.scenarios }) where s.maxParty > 6 && (only == nil || only == s.id) {
        for lvl in [s.levels.upperBound, min(Character.levelCap, s.levels.upperBound + 2)] {
            var wins = 0, left = 0.0, mins = 0.0, dead = 0
            for sd in 1...4 {
                let sim = Simulation(scenario: World.lair(s), party: makeParty(level: lvl, size: 14), seed: UInt64(sd))
                let boss = sim.actors.first { $0.tmpl?.key == s.objective }!
                sim.enqueue(.assist(boss.id))
                var steps = 0
                while sim.outcome == nil && steps < 18000 { sim.step(0.1); steps += 1 }
                if boss.alive { left += boss.hp / boss.maxHP } else { wins += 1 }
                mins += sim.time / 60; dead += sim.deaths
            }
            print(String(format: "lair: %-8@ L%d  won %d of 4, %.1f min, %.1f deaths a try, dragon left with %.0f%% when lost", s.id, lvl, wins, mins / 4, Double(dead) / 4, wins == 4 ? 0 : 100 * left / Double(4 - wins)))
        }
    }
    exit(0)
}

func run(_ s: Scenario) {
    let lvl = levelArg ?? (s.levels.lowerBound + s.levels.upperBound + 1) / 2
    var party = makeParty(level: lvl, size: sizeArg ?? GroupRules.cap(for: s, topLevel: lvl))
    // Small groups have no monk: let whoever leads do the pulling.
    if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
    // --oldheal: the fixed-threshold heal rules used before "@heal", for comparison.
    if args.contains("--oldheal") {
        for i in party.indices {
            guard let k = party[i].rules.firstIndex(where: { $0.action == Special.heal }) else { continue }
            let old = party[i].cls == .cleric
                ? [Rule(.tankHPBelow, 50, "completeheal"), Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 70, "minorheal")]
                : [Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 65, "minorheal")]
            party[i].rules.replaceSubrange(k...k, with: old)
        }
    }
    let sim = Simulation(scenario: s, party: party, seed: seed)
    sim.enqueue(.mode(.hold))
    var steps = 0
    let maxSteps = Int(minutes * 600)
    while sim.outcome == nil && steps < maxSteps {
        sim.step(0.1); steps += 1
        // -t: a line every two minutes, to see where a slow run loses its time.
        if args.contains("-t") && steps % 1200 == 0 {
            let who = sim.characters.map { String(format: "%@ hp%.0f m%.0f%@%@ %@", $0.character!.cls.info.short, $0.hpPct, $0.manaPct, $0.sitting ? " sit" : "", $0.meditating ? " med" : "", "\($0.pull)") }
            print(String(format: "  t=%.0f kills %d engaged %d | ", sim.time, sim.kills, sim.engaged.count) + who.joined(separator: " | "))
            for m in sim.engaged {
                let fx = m.effects.map { "\($0.kind) \($0.ability)" }.joined(separator: ",")
                let hate = m.hate.map { k, v in "\(sim.actor(k)?.name ?? "?")=\(Int(v))" }.joined(separator: ",")
                print(String(format: "      %@ hp%.0f ai %@ at (%.0f,%.0f), %.0f from camp, target %@, goal %@, effects [%@], hate [%@], cast %@", m.name, m.hpPct, "\(m.ai)", m.pos.x, m.pos.y, m.pos.dist(sim.camp), sim.actor(m.target)?.name ?? "-", "\(String(describing: m.moveGoal))", fx, hate, m.cast?.ability.id ?? "-"))
            }
            for c in sim.characters { print(String(format: "      %@ at (%.0f,%.0f) cast %@ target %@ feigned %d goal %@", c.name, c.pos.x, c.pos.y, c.cast?.ability.id ?? "-", sim.actor(c.target)?.name ?? "-", c.feigned ? 1 : 0, "\(String(describing: c.moveGoal))")) }
        }
    }
    let out = sim.outcome.map { "\($0)" } ?? "timeout"
    let lv = sim.characters.map { "\($0.character!.cls.info.short)\($0.level)\($0.alive ? "" : "†")" }.joined(separator: " ")
    print(String(format: "%-8@ L%-2d x\(party.count) %-8@ %5.1f min  kills %3d  deaths %2d  loot %2d  [%@]", s.id, lvl, out, sim.time / 60, sim.kills, sim.deaths, sim.loot.count, lv))
    if !sim.leftBehind.isEmpty { print("         too far below the group for experience: " + sim.leftBehind.sorted().compactMap { sim.actor($0)?.name }.joined(separator: ", ")) }
    if sim.hops > 0 { print("         caster steps out of reach \(sim.hops), into an idle monster's notice range \(sim.hopsIntoAdds)") }
    if args.contains("-h") {
        print(String(format: "      healing %.0f landed of %.0f cast (%.0f%% wasted)", sim.healLanded, sim.healTried, 100 * (1 - sim.healLanded / max(1, sim.healTried))))
    }
    if args.contains("-v") { for l in sim.log.suffix(60) { print("   ", l) } }
}

// simcheck trials [id]: each solo trial and duo, played by the class or pair it was built for on stock tactics.
// Stock tactics do not hide, kite or charm, so a loss here is a floor on difficulty, not a verdict.
func runTrial(_ s: Scenario, seeds: [UInt64]) {
    // --rank N: a commission as it is played after N wins.
    let s = args.firstIndex(of: "--rank").flatMap { i in i + 1 < args.count ? Int(args[i + 1]) : nil }.map { s.ranked($0) } ?? s
    var line = ""
    for sd in seeds {
        var rng = RNG(seed: 99)
        var party = s.classes.map { c -> Character in
            var ch = Character(name: c.info.name, cls: c, level: levelArg ?? s.levels.lowerBound)
            ch.outfit(level: ch.level, rng: &rng); ch.autoSpend(); ch.ensureSkills()
            let seasoned = (ch.skillCap * 0.85).rounded()
            ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
            return ch
        }
        // What a player of these classes would plainly do, and stock tactics leave out.
        for i in party.indices {
            if party[i].cls == .cleric { party[i].rules += [Rule(.always, 0, "wardundead"), Rule(.always, 0, "smite")] }
            if party[i].cls == .enchanter { party[i].rules.insert(Rule(.noPet, 0, "animation"), at: 0) }
        }
        if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
        let sim = Simulation(scenario: s, party: party, seed: sd)
        sim.enqueue(.mode(.hold))
        var steps = 0
        while sim.outcome == nil && steps < Int(minutes * 600) { sim.step(0.1); steps += 1 }
        let total = s.build().spawns.count
        line += String(format: "  %@ %2d/%d %4.1fm", sim.outcome.map { "\($0)".prefix(3).description } ?? "tim", sim.kills, total, sim.time / 60)
        if args.contains("-v") { for l in sim.log.suffix(40) { print("   ", l) } }
    }
    print(s.id.padding(toLength: 9, withPad: " ", startingAt: 0) + line)
}
// simcheck duel <level>: for each class at that level, the share of fights won against one plain monster of each nearby level.
if which == "duel", let lvl = levelArg {
    for c in ClassKind.allCases {
        var line = c.info.short + " "
        for ml in (lvl - 5)...(lvl + 1) {
            var wins = 0
            for sd in 1...6 {
                var rng = RNG(seed: 99)
                var ch = Character(name: c.info.name, cls: c, level: lvl)
                ch.outfit(level: lvl, rng: &rng); ch.autoSpend(); ch.ensureSkills()
                let seasoned = (ch.skillCap * 0.85).rounded()
                ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
                ch.rules.insert(Rule(.partyRested, 60, Special.pull), at: 0)
                let sim = Simulation(scenario: World.duel(level: ml), party: [ch], seed: UInt64(sd))
                sim.enqueue(.mode(.hold))
                var steps = 0
                while sim.outcome == nil && steps < 6000 { sim.step(0.1); steps += 1 }
                if sim.outcome == .victory { wins += 1 }
            }
            line += "  L\(ml):\(wins)"
        }
        print(line)
    }
    exit(0)
}
if which == "trials" {
    let only = args.count > 2 && Int(args[2]) == nil ? args[2] : nil
    for z in World.trials { for s in z.scenarios where only == nil || only == s.id { runTrial(s, seeds: [1, 2, 3]) } }
    exit(0)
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

// simcheck fixes: two small things checked by hand. A first death that ends the fight still raises
// the note about dying (to-do 73), and picking a new target with attack on stops the attack rather
// than sending the adventurer after it (to-do 71).
if which == "fixes" {
    func fresh(_ id: String, _ cls: ClassKind, _ lv: Int) -> (Simulation, Actor) {
        var c = Character(name: "Test", cls: cls, level: lv)
        var g = RNG(seed: 99)
        c.outfit(level: lv, rng: &g); c.autoSpend(); c.ensureSkills(); c.rules = []
        let sim = Simulation(scenario: World.scenario(id)!, party: [c], seed: 1)
        let me = sim.characters[0]
        sim.enqueue(.control(me.id)); sim.step(0.1)
        return (sim, me)
    }
    for (id, cls, lv) in [("tusk1", ClassKind.wizard, 1), ("dru3", ClassKind.druid, 3)] {
        let (sim, me) = fresh(id, cls, lv)
        // Walk at the nearest monster and do nothing else until it is over.
        while sim.outcome == nil && sim.time < 600 {
            if let m = sim.actors.filter({ $0.alive && sim.isEnemyMob($0) }).min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }), me.alive { sim.enqueue(.move(me.id, m.pos)) }
            sim.step(0.1)
        }
        let ok = sim.outcome == .defeat && sim.hint == "death" && sim.quests.has("hint.death")
        print("first death in \(id): outcome \(sim.outcome.map { "\($0)" } ?? "none") at \(Int(sim.time))s, note showing \(sim.hint ?? "none") -> \(ok ? "ok" : "FAILED")")
    }
    let (sim, me) = fresh("tusk1", .warrior, 5)
    let foes = sim.actors.filter { $0.alive && sim.isEnemyMob($0) }.sorted { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }
    let near = foes[0], far = foes[foes.count - 1]
    sim.enqueue(.target(me.id, near.id)); sim.step(0.1)
    sim.enqueue(.autoAttack(me.id)); sim.step(0.1)
    let on = me.autoAttack && me.chase
    sim.enqueue(.target(me.id, near.id)); sim.step(0.1)
    let same = me.autoAttack
    let at = me.pos
    sim.enqueue(.target(me.id, far.id)); sim.step(0.1)
    let off = !me.autoAttack && !me.chase && me.target == far.id
    for _ in 0..<30 { sim.step(0.1) }
    let stayed = me.pos.dist(at) < 0.5
    if args.contains("-v") { print(String(format: "  moved %.2f in 3s; near was %.1f away, far %.1f; in combat %@", me.pos.dist(at), near.pos.dist(at), far.pos.dist(at), "\(sim.partyInCombat)")) }
    sim.enqueue(.autoAttack(me.id)); sim.step(0.1)
    let again = me.autoAttack && me.target == far.id
    let ok = on && same && off && stayed && again
    print("new target with attack on: attack on first \(on), same target keeps it \(same), new target stops it \(off), stood still \(stayed), A starts it again \(again) -> \(ok ? "ok" : "FAILED")")
}

// simcheck briar: the druid's level 3 trial played by hand three ways, over ten seeds each. "kite" is
// what the briefing teaches (Barkskin, Ensnare, burn, step back, the Dizzying Blast on one that
// arrives). "nostun" is the same without the blast: once a lump has hold of it, it can only burn. "walk" never snares: it burns and backs off, which wins only if a lump is slower than a
// druid. "stand" snares and burns and never moves. The trial is right when only "kite" wins.
if which == "briar", let s = World.scenario("dru3") {
    for way in ["kite", "nostun", "walk", "stand"] {
        var wins = 0, low = 0.0, secs = 0.0, told = 0, dry = 0, twice = 0, early = 0
        for sd in 1...10 {
            var d = Character(name: "Fern", cls: .druid, level: 3)
            var gearRng = RNG(seed: 99)
            d.outfit(level: 3, rng: &gearRng); d.autoSpend(); d.ensureSkills()
            d.skills = (d.skills ?? [:]).mapValues { _ in (d.skillCap * 0.85).rounded() }
            d.rules = []
            let sim = Simulation(scenario: s, party: [d], seed: UInt64(sd))
            let me = sim.characters[0]
            sim.enqueue(.control(me.id))
            sim.enqueue(.cast(me.id, "skin", me.id))
            var worst = 100.0, tick = 0, blasted = false
            while sim.outcome == nil && !sim.won && sim.time < 900 {
                let before = sim.quests.has("hint.lowmana")
                sim.step(0.1); tick += 1
                worst = min(worst, me.hpPct)
                // The note about mana: only with the Big Lump after a druid who is under a fifth, and never again once told.
                if !before && sim.quests.has("hint.lowmana") {
                    let boss = sim.actors.contains { $0.alive && $0.named && $0.hate[me.id] != nil }
                    if !boss || me.manaPct >= 21 || sim.hint != "lowmana" { early += 1 }
                }
                guard me.alive, tick % 3 == 0 else { continue }
                if args.contains("-t"), sd == 1, tick % 15 == 0, let n = sim.actors.filter({ sim.isEnemyMob($0) && $0.alive }).min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }) {
                    print(String(format: "  %@ t=%3.0f hp%3.0f mana%3.0f dist %4.1f %@ hp%3.0f snare=%d cast=%@ sit=%d", way, sim.time, me.hpPct, me.manaPct, n.pos.dist(me.pos), n.name, n.hpPct, n.has(.snare) ? 1 : 0, me.cast?.ability.name ?? "-", me.sitting ? 1 : 0))
                }
                let lumps = sim.actors.filter { sim.isEnemyMob($0) && $0.alive }
                guard let near = lumps.min(by: { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }) else { break }
                let onMe = lumps.contains { $0.hate[me.id] != nil }
                let dist = near.pos.dist(me.pos)
                if !onMe {
                    // Between lumps: rest to nearly full, then open on the nearest from as far off as the spell reaches.
                    if me.manaPct < 95 || me.hpPct < 80 { if !me.sitting { sim.enqueue(.sit(me.id)) }; continue }
                    if me.cast == nil { sim.enqueue(.cast(me.id, way == "walk" ? "burn" : "snare", near.id)) }
                    continue
                }
                if me.cast != nil { continue }
                // Step back seven paces: straight away from it if there is room, else round to one side.
                let away = (me.pos - near.pos).norm
                let turns = [0.0, 1.05, -1.05, 1.6, -1.6, 2.2, -2.2].map { t in Vec2(away.x * cos(t) - away.y * sin(t), away.x * sin(t) + away.y * cos(t)) }
                let spots = turns.map { Vec2(me.pos.x + $0.x * 7, me.pos.y + $0.y * 7) }
                let room = spots.first { $0.x > 2.5 && $0.x < 51 && $0.y > 2.5 && $0.y < 27.5 } ?? spots[0]
                let back = Command.move(me.id, room)
                if way != "stand" && (dist < 3.5 || me.has(.root)) {
                    // One has arrived. Held in the mud: the blast, if there is one to give, and failing that burn it
                    // where it stands. Free: step away.
                    if me.has(.root) { sim.enqueue(.cast(me.id, way == "kite" && !blasted ? "whirl" : "burn", near.id)); blasted = !blasted }
                    else { sim.enqueue(back); blasted = false }
                } else if way != "stand" && me.manaPct < 12 {
                    if dist < 7 { sim.enqueue(back) }       // nothing left to cast: keep away from it
                } else if way == "stand" || dist > 6 || me.moveGoal == nil {
                    if me.moveGoal != nil { sim.enqueue(.stop(me.id)) }
                    sim.enqueue(.cast(me.id, way != "walk" && !near.has(.snare) ? "snare" : "burn", near.id))
                }
            }
            if args.contains("-v") && sd == 1 { for l in sim.log where !l.contains("not ready") { print("   ", l) } }
            if sim.outcome == .victory || sim.won { wins += 1 }
            if sim.quests.has("hint.mudgrip") { told += 1 }
            if sim.quests.has("hint.lowmana") { dry += 1 }
            if sim.log.filter({ $0.contains("The mana is nearly gone") }).count > 1 { twice += 1 }
            low += worst; secs += sim.time
        }
        print(String(format: "briar %@: won %d of 10, lowest health %.0f%% on average, %.0fs; told about the mud in %d, about low mana on the Big Lump in %d%@", way.padding(toLength: 6, withPad: " ", startingAt: 0), wins, low / 10, secs / 10, told, dry, twice + early > 0 ? " -> FAILED (\(twice) told twice, \(early) told at the wrong moment)" : ""))
    }
    exit(0)
}

// simcheck feign: the monk's level 30 trial by hand. Throw at the runner beside a warden, lie down when
// the runner arrives, and get up once the warden has lost interest and walked off. The warden should
// forget first (it is further away), and the runner should come back alone.
if which == "feign", let s = World.scenario("mnk30") {
    var alone = 0, ordered = 0, tries = 0
    var tam = Character(name: "Tam", cls: .monk, level: 30)
    var gearRng = RNG(seed: 99)
    tam.outfit(level: 30, rng: &gearRng); tam.autoSpend(); tam.ensureSkills()
    tam.skills = (tam.skills ?? [:]).mapValues { _ in (tam.skillCap * 0.85).rounded() }
    tam.rules = []
    for sd in 1...10 {
        let sim = Simulation(scenario: s, party: [tam], seed: UInt64(sd))
        let monk = sim.characters[0]
        guard let gob = sim.actors.filter({ $0.tmpl?.key == "x.gob" }).min(by: { $0.pos.dist(monk.pos) < $1.pos.dist(monk.pos) }),
              let warden = sim.actors.filter({ $0.tmpl?.key == "x.oguard" }).min(by: { $0.pos.dist(gob.pos) < $1.pos.dist(gob.pos) }) else { continue }
        sim.enqueue(.control(monk.id))
        sim.enqueue(.cast(monk.id, "throw", gob.id))
        for _ in 0..<400 where gob.hate[monk.id] == nil { sim.step(0.1) }
        sim.enqueue(.move(monk.id, sim.start))
        for _ in 0..<300 where gob.pos.dist(monk.pos) > 2.5 { sim.step(0.1) }
        sim.enqueue(.stop(monk.id))
        for i in 0..<200 where !monk.feigned && monk.alive { if i % 20 == 0 { sim.enqueue(.cast(monk.id, "feign", monk.id)) }; sim.step(0.1) }
        guard monk.alive, monk.feigned else { print("feign: seed \(sd): never got down (hp \(Int(monk.hpPct)))"); continue }
        tries += 1
        let down = sim.time
        var wardenLeft: Double?, gobLeft: Double?
        for _ in 0..<400 {
            sim.step(0.1)
            if wardenLeft == nil, warden.hate[monk.id] == nil { wardenLeft = sim.time - down }
            if gobLeft == nil, gob.hate[monk.id] == nil { gobLeft = sim.time - down }
            if wardenLeft != nil && warden.pos.dist(monk.pos) > 9 { break }
            if gobLeft != nil { break }
        }
        if let w = wardenLeft, gobLeft == nil || w < gobLeft! { ordered += 1 }
        sim.enqueue(.stand(monk.id))
        for _ in 0..<40 { sim.step(0.1) }
        let back = sim.actors.filter { sim.isEnemyMob($0) && $0.alive && $0.hate[monk.id] != nil }
        if back.count == 1 && back[0] === gob { alone += 1 }
        print(String(format: "feign: seed %d: warden lost interest after %@, runner %@; on standing: %@", sd,
                     wardenLeft.map { String(format: "%.1fs", $0) } ?? "never", gobLeft.map { String(format: "%.1fs", $0) } ?? "still waiting",
                     back.isEmpty ? "nobody" : back.map { $0.name }.joined(separator: ", ")))
    }
    print("feign: the further one forgot first in \(ordered) of \(tries); the runner came back alone in \(alone) of \(tries)")
    exit(0)
}

// simcheck resist: what each spell is made of at a few levels, which table items resist what, and
// what a monster's fire bolt does to someone dressed out of Emberdeep's tables against someone who is not.
if which == "resist" {
    for (id, cls) in [("shock", ClassKind.wizard), ("frost", .shaman), ("burn", .druid), ("conflag", .wizard), ("plague", .necromancer), ("poison", .shaman)] {
        let names = [1, 10, 20, 30].map { lv -> String in
            let a = Abilities.all[id]!.resolved(level: lv, cls: cls)
            return "\(lv): \(a.name) (\(a.element?.label ?? "none"))"
        }
        print("resist: \(id) " + names.joined(separator: ", "))
    }
    for e in Element.allCases { print("resist: \(Loot.dropElement.values.filter { $0 == e }.count) table items resist \(e.label)") }
    for key in ["giant", "vaskyr", "lord", "fwar", "gob"] {
        if let t = World.zones.flatMap({ $0.scenarios }).compactMap({ $0.templates[key] }).first { print("resist: \(t.name): \(t.traits.joined(separator: "; "))") }
    }
    var rng = RNG(seed: 5)
    var bare = makeParty(level: 30, size: 1)[0]
    var clad = bare
    for it in Loot.items.values.sorted(by: { $0.id < $1.id }) where Loot.dropElement[it.id] == .fire && it.slot != .weapon && it.slot != .ranged {
        let made = it.make(level: 28, rng: &rng)
        if made.usable(by: clad.cls) { clad.equip(made) }
    }
    bare.rules = []; clad.rules = []
    print("resist: dressed from Emberdeep's tables: \(clad.resist(.fire)) fire resist, \(Int(Character.resistShare(clad.resist(.fire)) * 100))% turned aside")
    for (label, c) in [("plain gear", bare), ("Emberdeep gear", clad)] {
        var total = 0.0, casts = 0
        for sd in 1...20 {
            let sim = Simulation(scenario: World.duel(level: 30), party: [c], seed: UInt64(sd))
            let me = sim.characters[0], mob = sim.actors.first { sim.isEnemyMob($0) }!
            let hp0 = me.hp
            for _ in 0..<12 { sim.resolve(mob, Abilities.all["mobnuke"]!, me); casts += 1 }
            total += hp0 - me.hp
        }
        print(String(format: "resist: a level 30 fire bolt on a warrior in %@: %.0f a cast", label, total / Double(casts)))
    }
    exit(0)
}

// simcheck range: a ranged spell ordered from far away should be cast from near its maximum range.
if which == "range", let s = World.scenario("tusk1") {
    var dru = Character(name: "Fern", cls: .druid)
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

// simcheck rank: casting an ability as a lower level should shrink both its effect and its cost.
if which == "rank", let s = World.scenario("tusk1") {
    for lvl in [nil, 12, 5, 1] as [Int?] {
        var rng = RNG(seed: 3)
        var d = Character(name: "Fern", cls: .druid, level: 18)
        d.outfit(level: 18, rng: &rng); d.autoSpend()
        let sim = Simulation(scenario: s, party: [d], seed: seed)
        let a = sim.characters[0]
        sim.enqueue(.control(a.id))
        sim.enqueue(.rank(a.id, "thorns", lvl))
        sim.enqueue(.cast(a.id, "thorns", a.id))
        let before = a.mana
        for _ in 0..<60 { sim.step(0.1) }
        print(String(format: "rank: thorns as %@ -> %.1f damage per hit taken, cost %.0f mana (cast as level %d)",
                     lvl.map { "level \($0)" } ?? "full power", a.mag(.ds), before - a.mana - 0, sim.castLevel(a, Abilities.all["thorns"]!)))
    }
}

// simcheck flee: how far does a wounded monster get in 5 seconds, with and without snare?
if which == "flee", let s = World.scenario("tusk1") {
    for (snared, hpAt) in [(false, 19.0), (false, 8.0), (true, 19.0), (true, 8.0)] {
        var rng = RNG(seed: 3)
        var d = Character(name: "Fern", cls: .druid, level: 2)
        d.outfit(level: 6, rng: &rng); d.autoSpend()
        let sim = Simulation(scenario: s, party: [d], seed: seed)
        let a = sim.characters[0]
        let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
        sim.enqueue(.control(a.id))
        sim.enqueue(.cast(a.id, snared ? "snare" : "burn", m.id))
        for _ in 0..<600 where m.alive && m.ai != .fleeing { sim.step(0.1); if m.ai == .combat && m.hpPct > hpAt + 1 { m.hp = m.effMaxHP * hpAt / 100 } }
        let p0 = m.pos, hp = m.hpPct
        for _ in 0..<10 { sim.step(0.1) }
        print(String(format: "flee: pawn at %.0f%% health, %@: %.1f tiles/s (normal run is 4.3)", hp, snared ? "snared" : "not snared", m.pos.dist(p0)))
    }
}

// simcheck rootflee: what root and snare do to a monster that is losing (to-do 87). A snared pawn
// still turns to flee and does not hit back while it does. A rooted one does not flee however
// little health it has, and one rooted while fleeing turns and fights; with the root gone it runs.
// Somebody else's direct damage spell breaks root every time; the caster's own on their own root
// three times in ten; damage over time does not.
if which == "rootflee", let s = World.scenario("tusk1") {
    var failed = false
    func check(_ what: String, _ ok: Bool) { print("rootflee: \(what): \(ok ? "ok" : "FAILED")"); if !ok { failed = true } }
    func setup(_ sd: UInt64) -> (Simulation, Actor, Actor) {
        var rng = RNG(seed: 3)
        var party: [Character] = []
        for (name, k) in [("Fern", ClassKind.druid), ("Ash", .wizard)] {
            var d = Character(name: name, cls: k, level: 8)
            d.outfit(level: 8, rng: &rng); d.autoSpend(); d.ensureSkills()
            d.skills = (d.skills ?? [:]).mapValues { _ in d.skillCap }
            d.rules = []; d.tactics = .manual
            party.append(d)
        }
        let sim = Simulation(scenario: s, party: party, seed: sd)
        let a = sim.characters[0]
        let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
        sim.enqueue(.control(a.id))
        m.maxHP *= 40; m.hp = m.maxHP          // so that nothing here kills it before it has shown what it does
        return (sim, a, m)
    }
    /// Casts until the effect is on it (a spell can be resisted), keeping the druid alive and in mana.
    func land(_ sim: Simulation, _ a: Actor, _ m: Actor, _ id: String, _ kind: StatusKind) -> Bool {
        for _ in 0..<400 where !m.has(kind) {
            a.hp = a.maxHP; a.mana = a.maxMana
            if a.cast == nil { sim.enqueue(.cast(a.id, id, m.id)) }
            sim.step(0.1)
        }
        return m.has(kind)
    }
    func low(_ m: Actor, _ pct: Double) { m.hp = m.effMaxHP * pct / 100 }

    // Snared, nearly dead: it flees, and does not hit back while it flees.
    do {
        let (sim, a, m) = setup(seed)
        let snared = land(sim, a, m, "snare", .snare)
        low(m, 15)
        for _ in 0..<100 where m.ai != .fleeing { a.hp = a.maxHP; sim.step(0.1) }
        let fled = m.ai == .fleeing
        a.hp = a.maxHP; a.pos = m.pos + Vec2(0.8, 0)      // standing on its heels
        var struck = false
        for _ in 0..<60 where m.ai == .fleeing { let was = a.hp; sim.step(0.1); a.pos = m.pos + Vec2(0.8, 0); if a.hp < was - 0.01 { struck = true } }
        check("a snared pawn at 15% turns to flee", snared && fled)
        check("it does not hit back while it flees, with the druid on its heels", fled && !struck)
    }
    // Rooted, nearly dead: it stands and fights. With the root gone, it runs.
    do {
        let (sim, a, m) = setup(seed)
        let rooted = land(sim, a, m, "root", .root)
        low(m, 10)
        a.pos = m.pos + Vec2(0.8, 0)
        var ran = false, struck = false
        for _ in 0..<80 where m.has(.root) { let was = a.hp; sim.step(0.1); if m.ai == .fleeing { ran = true }; if a.hp < was - 0.01 { struck = true }; a.hp = max(a.hp, a.maxHP * 0.5) }
        check("a rooted pawn at 10% does not flee", rooted && !ran)
        check("it goes on hitting whoever is in reach", struck)
        m.effects.removeAll { $0.kind == .root }
        low(m, 10)
        for _ in 0..<30 where m.ai != .fleeing { a.hp = a.maxHP; sim.step(0.1) }
        check("with the root gone it turns to flee", m.ai == .fleeing)
    }
    // Rooted while fleeing: it turns and fights.
    do {
        let (sim, a, m) = setup(seed)
        _ = land(sim, a, m, "snare", .snare)
        low(m, 15)
        for _ in 0..<100 where m.ai != .fleeing { a.hp = a.maxHP; sim.step(0.1) }
        let fled = m.ai == .fleeing
        let rooted = land(sim, a, m, "root", .root)
        low(m, 15)
        for _ in 0..<10 { a.hp = a.maxHP; sim.step(0.1) }
        check("a fleeing pawn that is rooted turns and fights", fled && rooted && m.has(.root) && m.ai == .combat)
    }
    // Damage over time leaves the root on. Somebody else's direct damage spell breaks it every time;
    // the druid's own, on the druid's own root, about three times in ten.
    var kept = 0, others = 0, otherTries = 0, own = 0, ownTries = 0
    func bolt(_ sim: Simulation, _ c: Actor, _ m: Actor, _ id: String) -> Bool {
        // One direct damage spell that lands. True if the root is gone after it.
        let hp = m.hp
        for _ in 0..<150 where m.hp >= hp - 0.01 {
            for x in sim.characters { x.hp = x.maxHP; x.mana = x.maxMana }
            if c.cast == nil { sim.enqueue(.cast(c.id, id, m.id)) }
            sim.step(0.1)
        }
        return !m.has(.root)
    }
    for sd in 1...10 {
        let (sim, a, m) = setup(UInt64(sd))
        guard land(sim, a, m, "root", .root), land(sim, a, m, "swarm", .dot) else { continue }
        let hp = m.hp
        for _ in 0..<60 { a.hp = a.maxHP; sim.step(0.1) }
        if m.hp < hp && m.has(.root) { kept += 1 }
    }
    for sd in 1...20 {
        let (sim, a, m) = setup(UInt64(sd))
        let ash = sim.characters[1]
        guard land(sim, a, m, "root", .root) else { continue }
        ash.pos = a.pos
        // The druid's own fire on the druid's own root, five times, rooting again whenever it gives.
        for _ in 0..<5 {
            guard land(sim, a, m, "root", .root) else { continue }
            ownTries += 1
            if bolt(sim, a, m, "burn") { own += 1 }
        }
        // The wizard's shock on the druid's root.
        guard land(sim, a, m, "root", .root) else { continue }
        otherTries += 1
        if bolt(sim, ash, m, "shock") { others += 1 }
    }
    // The field book says so, once, the first time it happens.
    do {
        let (sim, a, m) = setup(seed)
        let ash = sim.characters[1]
        _ = land(sim, a, m, "root", .root)
        ash.pos = a.pos
        let before = sim.quests.has("hint.rootbreak")
        _ = bolt(sim, ash, m, "shock")
        for _ in 0..<20 { sim.step(0.1) }
        check("Edda's note on what breaks a root comes up when one is broken, and not before", !before && sim.quests.has("hint.rootbreak"))
    }
    check("damage over time left the root on in \(kept) of 10", kept >= 8)
    check("somebody else's direct damage spell broke the root in \(others) of \(otherTries)", otherTries >= 15 && others == otherTries)
    check("the caster's own broke their own root in \(own) of \(ownTries) (three in ten is meant)", ownTries >= 80 && own >= ownTries * 15 / 100 && own <= ownTries * 45 / 100)
    print(failed ? "rootflee: FAILED" : "rootflee: all good")
    exit(failed ? 1 : 0)
}

// simcheck groupgrows: the group growing is said, with who should fill the place (to-do 91). Every
// level is walked: the growth is told at each level a place opens and at no other; a guild with
// nobody spare is sent to Recruit and told which job it lacks; one with somebody at home is told
// who, by name.
if which == "groupgrows" {
    var failed = false
    func check(_ what: String, _ ok: Bool) { if !ok { failed = true; print("groupgrows: \(what) -> FAILED") } }
    let war = Character(name: "Brakka", cls: .warrior, level: 1), clr = Character(name: "Osric", cls: .cleric, level: 1)
    let wiz = Character(name: "Ilse", cls: .wizard, level: 1)
    var told = 0
    for lv in 2...Character.levelCap {
        let g = GroupRules.growth(from: lv - 1, to: lv, roster: [war], went: [war.id])
        let opens = GroupRules.tiers.contains { $0.level == lv }
        check("level \(lv): told \(g != nil), a place opens \(opens)", (g != nil) == opens)
        if let g = g { told += 1; check("level \(lv): alone, and not sent to Recruit", g.recruit && g.advice.contains("Recruit") && g.advice.contains("healer")) }
    }
    check("a place told at each tier past the first", told == GroupRules.tiers.count - 1)
    let alone = GroupRules.growth(from: 5, to: 6, roster: [war], went: [war.id])
    let home = GroupRules.growth(from: 5, to: 6, roster: [war, clr], went: [war.id])
    let both = GroupRules.growth(from: 10, to: 11, roster: [war, clr], went: [war.id, clr.id])
    let skip = GroupRules.growth(from: 5, to: 12, roster: [war, clr, wiz], went: [war.id])
    check("somebody at home is named, and Recruit is not pressed", home.map { !$0.recruit && $0.advice.contains("Osric") } ?? false)
    check("two in a group of three are sent to Recruit, for a job they lack", both.map { $0.recruit && $0.advice.contains("up close") } ?? false)
    check("two places at once name both at home", skip.map { $0.size == 3 && !$0.recruit && $0.advice.contains("Osric") && $0.advice.contains("Ilse") } ?? false)
    check("empty places are counted", GroupRules.emptyPlaces(roster: [Character(name: "B", cls: .warrior, level: 11), clr]) == 1 && GroupRules.emptyPlaces(roster: [war]) == 0 && GroupRules.emptyPlaces(roster: []) == 0)
    // The gap in levels is told from the rule: a place in the group is not a share of its experience.
    let six = Character(name: "Brakka", cls: .warrior, level: 6), el = Character(name: "Brakka", cls: .warrior, level: 11), el2 = Character(name: "Osric", cls: .cleric, level: 11)
    let pair = GroupRules.growth(from: 5, to: 6, roster: [six], went: [six.id])
    let three = GroupRules.growth(from: 10, to: 11, roster: [el, el2], went: [el.id, el2.id])
    let low = GroupRules.growth(from: 10, to: 11, roster: [el, el2, wiz], went: [el.id, el2.id])
    let near = GroupRules.growth(from: 10, to: 11, roster: [el, el2, Character(name: "Ilse", cls: .wizard, level: 9)], went: [el.id, el2.id])
    check("the rule: a level 1 does not share with one level 6, a level 2 does; beside two of level 11 it takes level 7",
          Simulation.keepUpLevel([1, 6]) == 2 && GroupRules.keepUp(with: [6]) == 2 && Simulation.keepUpLevel([1, 11, 11]) == 7 && GroupRules.keepUp(with: [11, 11]) == 7
          && Simulation.keepUpLevel([5, 6]) <= 5 && Simulation.keepUpLevel([6]) == 0)
    check("a recruit beside one level 6 is told no experience, and how to bring the veteran as a helper",
          pair.map { ($0.helpers ?? "").contains("gains no experience") && ($0.helpers ?? "").contains("press \"helper\" beside Brakka") && ($0.helpers ?? "").contains("level 2") } ?? false)
    check("a recruit beside two of level 11 is told no experience until level 7",
          three.map { ($0.helpers ?? "").contains("gains no experience") && ($0.helpers ?? "").contains("level 7") && ($0.helpers ?? "").contains("helpers") } ?? false)
    check("somebody at home too far below is told so by name", low.map { !$0.recruit && ($0.helpers ?? "").contains("Ilse is level 1, and gains no experience") } ?? false)
    check("somebody at home near enough is told nothing of it", near.map { $0.advice.contains("Ilse") && $0.helpers == nil } ?? false)
    for g in [alone, home, both, skip, pair, three, low, near] { if let g = g { print("groupgrows: \(g.headline) \(g.lines.joined(separator: " | "))") } }
    print(failed ? "groupgrows: FAILED" : "groupgrows: all good")
    exit(failed ? 1 : 0)
}

// simcheck newspells: what a new level brings is told (to-do 88). Every class is walked from level 1
// to the cap a level at a time: every ability must be announced once as new, at the level the class
// learns it; every new lasting buff must say where it went, how to cast it and why; and a druid
// who gains a level in a fight must have the new spell said in the log.
if which == "newspells", let s = World.scenario("tusk1") {
    var failed = false, told = 0, ranks = 0, buffs = 0
    for k in ClassKind.allCases {
        var seen = Set<String>()
        for lv in 2...Character.levelCap {
            let c = Character(name: "X", cls: k, level: lv)
            for l in c.learned(since: lv - 1) {
                if l.fresh {
                    told += 1
                    if !seen.insert(l.id).inserted || c.learnedAt(l.id) != lv { failed = true; print("newspells: \(k) \(l.id) told at \(lv), learned at \(c.learnedAt(l.id)) -> FAILED") }
                    if l.what.isEmpty || l.place.isEmpty { failed = true; print("newspells: \(k) \(l.id) says nothing of what it is or where it went -> FAILED") }
                    if let ab = Abilities.all[l.id], ab.isBuff, !ab.petOnly {
                        buffs += 1
                        if l.how.isEmpty { failed = true; print("newspells: \(k) \(l.id) is a buff and does not say how to cast it -> FAILED") }
                        if l.why.isEmpty { failed = true; print("newspells: \(k) \(l.id) (\(ab.statusKinds.map { $0.rawValue })) is a buff and does not say why -> FAILED") }
                    }
                } else { ranks += 1 }
            }
        }
        let due = Set(k.info.abilities.filter { $0.1 > 1 && $0.1 <= Character.levelCap }.map { $0.0 })
        if seen != due { failed = true; print("newspells: \(k) never told of \(due.subtracting(seen).sorted()) -> FAILED") }
    }
    print("newspells: \(told) new abilities told across the fourteen classes (\(buffs) of them buffs, each with how and why), and \(ranks) stronger ranks")
    let d9 = Character(name: "Fern", cls: .druid, level: 9)
    for l in d9.learned(since: 8) { print("newspells: a druid reaching 9: \(l.headline). \(l.telling)") }
    // In a fight: a level 1 druid a hair short of 2 burns a pawn down, and the log says what level 2 brought.
    var rng = RNG(seed: 3)
    var d = Character(name: "Fern", cls: .druid, level: 1)
    d.outfit(level: 3, rng: &rng); d.autoSpend(); d.xp = d.xpToNext - 1
    let sim = Simulation(scenario: s, party: [d], seed: seed)
    let me = sim.characters[0]
    let pawn = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }!
    sim.enqueue(.control(me.id))
    for _ in 0..<3000 where me.level < 2 && pawn.alive && sim.outcome == nil {
        me.hp = me.maxHP; me.mana = me.maxMana
        if me.cast == nil { sim.enqueue(.cast(me.id, "burn", pawn.id)) }
        sim.step(0.1)
    }
    let said = sim.log.filter { $0.contains("New: ") }
    for l in said { print("newspells: in the fight: \(l)") }
    let due = Character(name: "Fern", cls: .druid, level: 2).learned(since: 1).filter { $0.fresh }.count
    if me.level < 2 || due == 0 || said.count != due { failed = true; print("newspells: the level in the fight was not told -> FAILED") }
    print(failed ? "newspells: FAILED" : "newspells: all good")
    exit(failed ? 1 : 0)
}

// simcheck auto: an ability set to auto-repeat should keep firing on a fighting target, and not on an idle one.
if which == "auto", let s = World.scenario("tusk1") {
    var rng = RNG(seed: 3)
    var w = Character(name: "Brakka", cls: .warrior, level: 3)
    w.outfit(level: 3, rng: &rng); w.autoSpend()
    let sim = Simulation(scenario: s, party: [w], seed: seed)
    let a = sim.characters[0]
    let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    sim.enqueue(.control(a.id)); sim.enqueue(.autoUse(a.id, "taunt")); sim.enqueue(.target(a.id, m.id))
    for _ in 0..<50 { sim.step(0.1) }
    let idleUses = sim.cooldownLeft(a, Abilities.all["taunt"]!) > 0 ? 1 : 0
    sim.enqueue(.autoAttack(a.id))
    var uses = 0, was = 0.0
    for _ in 0..<250 where m.alive {
        sim.step(0.1)
        let cd = sim.cooldownLeft(a, Abilities.all["taunt"]!)
        if cd > was { uses += 1 }
        was = cd
    }
    print("auto: taunts while the target was unaware: \(idleUses); taunts during the fight (6s cooldown): \(uses) in \(String(format: "%.0f", sim.time - 5))s")
}

// simcheck loot: how often is generated gear class-locked, and can anyone always use it?
// simcheck repeats [zone ...]: to-do 102. Each zone is run eight times in a row by a guild that keeps
// everything it finds; counted per run are the pieces that dropped, those the guild already had
// (same name, same level or better), and those that were the same piece twice in the one run. Done
// once with repeats dropping as freely as anything, and once with the rule in force.
if which == "repeats" {
    let asked = args.dropFirst(2).filter { World.scenario($0) != nil }
    let zones = asked.isEmpty ? ["tusk1", "tusk2", "tusk3", "ember1", "ember2", "ember3"] : Array(asked)
    let rule = Simulation.repeatKeep
    print("repeats: per run, over 8 runs in a row; rule keeps \(Int(rule * 100))% of repeats")
    for z in zones {
        guard let s = World.scenario(z) else { continue }
        var line = String(format: "repeats: %-8@", z)
        for keep in [1.0, rule] {
            Simulation.repeatKeep = keep
            var held: [String: Int] = [:]
            var pieces = 0, had = 0, twice = 0, cut = 0, kills = 0
            for n in 0..<8 {
                let lvl = (s.levels.lowerBound + s.levels.upperBound + 1) / 2
                var party = makeParty(level: lvl, size: GroupRules.cap(for: s, topLevel: lvl))
                if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
                let sim = Simulation(scenario: s, party: party, seed: UInt64(100 + n))
                sim.held = held
                sim.enqueue(.mode(.hold))
                var steps = 0
                while sim.outcome == nil && steps < 24000 { sim.step(0.1); steps += 1 }
                var seen: [String: Int] = [:]
                for it in sim.loot {
                    pieces += 1
                    if (held[it.name] ?? 0) >= it.level { had += 1 } else if (seen[it.name] ?? 0) >= it.level { twice += 1 }
                    seen[it.name] = max(seen[it.name] ?? 0, it.level)
                }
                if sim.outcome != .defeat { for it in sim.loot { held[it.name] = max(held[it.name] ?? 0, it.level) } }
                cut += sim.repeatsCut; kills += sim.kills
            }
            line += String(format: "  | keep %3.0f%%: kills %5.1f  pieces %5.1f  already held %4.1f  twice in a run %4.1f  new %4.1f  turned down %4.1f",
                           keep * 100, Double(kills) / 8, Double(pieces) / 8, Double(had) / 8, Double(twice) / 8, Double(pieces - had - twice) / 8, Double(cut) / 8)
        }
        Simulation.repeatKeep = rule
        print(line)
    }
    exit(0)
}

if which == "loot" {
    var rng = RNG(seed: seed)
    for (label, rarity, owner) in [("common", 0, nil), ("magic", 1, nil), ("rare", 2, nil), ("named drop", 2, "Vorg")] as [(String, Int, String?)] {
        let items = (0..<2000).map { _ in Item.generate(level: 12, rarity: rarity, rng: &rng, owner: owner) }
        let locked = items.filter { $0.classes != nil }
        let single = locked.filter { $0.classes!.count == 1 }
        let orphan = items.filter { it in !ClassKind.allCases.contains { it.usable(by: $0) } }
        print(String(format: "loot: %-10@ %3.0f%% class-locked (%2.0f%% to a single class), unusable by anyone: %d", label,
                     100 * Double(locked.count) / 2000, 100 * Double(single.count) / 2000, orphan.count))
    }
    for _ in 0..<6 { let it = Item.generate(level: 12, rarity: 2, rng: &rng); print("   ", it.name, "—", it.summary) }
    // Every monster must have a table, every table entry must name a real item, and every item must drop somewhere.
    var used = Set<String>()
    for z in World.zones { for s in z.scenarios { for (k, t) in s.templates.sorted(by: { $0.value.level < $1.value.level }) where !used.contains("#" + k) {
        used.insert("#" + k)
        guard let rolls = Loot.tables[k] else { print("loot: NO TABLE for", k); continue }
        for r in rolls { for (id, _) in r.picks { if id != Loot.plain && Loot.items[id] == nil { print("loot: UNKNOWN ITEM", id, "on", k) }; used.insert(id) } }
        var n: [String: Int] = [:], plain = 0
        for _ in 0..<2000 { for it in Loot.roll(k, level: t.level, rng: &rng) ?? [] { if it.fixed == true { n[it.name, default: 0] += 1 } else { plain += 1 } } }
        let parts = n.sorted { $0.value > $1.value }.map { String(format: "%@ %.1f", $0.key, Double($0.value) / 20) }
        print(String(format: "loot: %-22@ L%-2d plain %4.1f%%  ", t.name, t.level, Double(plain) / 20) + parts.joined(separator: ", "))
    } } }
    for it in Loot.list where !used.contains(it.id) { print("loot: NEVER DROPS", it.id) }
    for id in ["dirk", "ssoy", "exaxe", "cloak", "sash"] { if let l = Loot.items[id] { let lv = ["dirk": 10, "ssoy": 19, "exaxe": 17, "cloak": 34, "sash": 15][id]!; let it = l.make(level: lv, rng: &rng); print("   ", it.name, "(\(l.from)) —", it.summary) } }
}

// simcheck xp: kills needed per level, solo and in a full group.
if which == "xp" {
    var total = 0.0
    for l in [1, 2, 3, 5, 10, 15, 20, 25, 30, 34] {
        let k = Character.killsPerLevel(l)
        print(String(format: "xp: level %2d -> %2d: %4.1f solo kills, %4.1f each in a group of six", l, l + 1, k, k * 6.0.squareRoot()))
    }
    for l in 1..<Character.levelCap { total += Character.killsPerLevel(l) }
    print(String(format: "xp: level 1 to %d solo: about %.0f even-level kills", Character.levelCap, total))
}

// simcheck target: with nothing targeted, the driven character should target whatever hits them.
if which == "target", let s = World.scenario("tusk1") {
    var w = Character(name: "Brakka", cls: .warrior, level: 3)
    w.autoSpend()
    let sim = Simulation(scenario: s, party: [w], seed: seed)
    let a = sim.characters[0]
    let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    sim.enqueue(.control(a.id)); sim.enqueue(.move(a.id, m.pos))
    var at: Double?
    for _ in 0..<300 where at == nil { sim.step(0.1); if a.target != nil { at = sim.time } }
    print("target: walked up to \(m.name) with no target; " + (at.map { String(format: "auto-targeted %@ at t=%.1fs", sim.actor(a.target)?.name ?? "?", $0) } ?? "NEVER TARGETED"))
}

// simcheck macro: a keyed macro that walks in and casts, and a combat-start trigger.
if which == "macro", let s = World.scenario("tusk1") {
    var rng = RNG(seed: 3)
    var d = Character(name: "Fern", cls: .druid, level: 3)
    d.outfit(level: 3, rng: &rng); d.autoSpend()
    d.macros = [Macro(name: "Open", trigger: .combatStart, text: "/assist Brakka; /say Incoming!; /cast burst-of-flame; /autoattack")]
    var w = Character(name: "Brakka", cls: .warrior, level: 3)
    w.outfit(level: 3, rng: &rng); w.autoSpend()

    // 1. Pressed by hand from far away.
    var sim = Simulation(scenario: s, party: [d], seed: seed)
    var a = sim.characters[0]
    sim.enqueue(.control(a.id))
    sim.enqueue(.macro(a.id, "/target nearest\n/cast Burst of Flame\n/pause 0.5\n/cast minor healing on self\n/sit"))
    var casts: [String] = []
    for _ in 0..<200 { sim.step(0.1); if let c = a.cast, casts.last != c.ability.name { casts.append(c.ability.name) } }
    print("macro: by hand -> target \(sim.actor(a.target)?.name ?? "none"), casts in order: \(casts), sitting at the end: \(a.sitting)")
    if args.contains("-v") { for l in sim.log { print("    log:", l) } }

    // 2. Combat-start trigger: the scripted warrior gets jumped; the driven druid's macro should fire by itself.
    sim = Simulation(scenario: s, party: [w, d], seed: seed)
    a = sim.characters[1]
    sim.enqueue(.control(a.id))
    let pawn = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    sim.enqueue(.move(a.id, pawn.pos + Vec2(-4, 0)))
    casts = []
    var firstCombat: Double?
    for _ in 0..<400 {
        sim.step(0.1)
        if firstCombat == nil && sim.partyInCombat { firstCombat = sim.time }
        if let c = a.cast, casts.last != c.ability.name { casts.append(c.ability.name) }
    }
    print("macro: trigger -> combat began at \(firstCombat.map { String(format: "%.1fs", $0) } ?? "never"), casts: \(casts), auto-attack on: \(a.autoAttack)")
    for l in sim.log where l.contains("says") || l.contains("/") { print("    log:", l) }
}

// simcheck steer: holding a direction should walk that way, slide along walls, and stop on release.
if which == "steer", let s = World.scenario("tusk3") {
    var w = Character(name: "Brakka", cls: .warrior, level: 6)
    w.autoSpend()
    let sim = Simulation(scenario: s, party: [w], seed: seed)
    let a = sim.characters[0]
    sim.enqueue(.control(a.id))
    let p0 = a.pos
    sim.enqueue(.steer(a.id, Vec2(1, -1)))
    for _ in 0..<20 { sim.step(0.1) }
    let p1 = a.pos
    sim.enqueue(.steer(a.id, nil))
    for _ in 0..<10 { sim.step(0.1) }
    print(String(format: "steer: held up-right 2s in a walled room: moved (%.1f, %.1f); after release drifted %.2f", p1.x - p0.x, p1.y - p0.y, a.pos.dist(p1)))
}

// simcheck buffs: a planned buff should go on the named people only, and be kept up.
if which == "buffs", let s = World.scenario("tusk1") {
    func party() -> [Character] {
        var rng = RNG(seed: 5)
        var recruit = Character(name: "Recruit", cls: .warrior); recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        var mate = Character(name: "Mate", cls: .rogue); mate.autoSpend()
        var druid = Character(name: "Veteran", cls: .druid, level: 18)
        druid.outfit(level: 18, rng: &rng); druid.autoSpend()
        druid.rules = [Rule(.allyHPBelow, 60, "greaterheal")]
        druid.buffPlan = ["thorns": ["Recruit"], "sow": ["*"]]
        return [recruit, mate, druid]
    }
    let sim = Simulation(scenario: s, party: party(), seed: seed)
    sim.enqueue(.mode(.hold))
    for _ in 0..<200 { sim.step(0.1) }
    for a in sim.characters {
        print("buffs: \(a.name): thorns \(a.has(.ds) ? "yes" : "no"), run speed \(a.has(.speed) ? "yes" : "no")")
    }
}

// simcheck buffpair: a druid told to keep both Barkskin and Circle of Bark on everyone (to-do 86).
// The two are one job: the group spell when it is the cheaper way for those who need it, the
// single one otherwise, never both for the same people. Against the same druid with the weighing
// off (each instruction followed on its own, as it used to be) it should spend less mana, with
// nobody left uncovered. At 16 the single spell is the stronger, and the group one is not cast at all.
if which == "buffpair", let s = World.scenario("tusk1") {
    var failed = false
    func run(_ label: String, level: Int, size: Int, plan: [String: [String]], rules: [Rule] = [], weigh: Bool, away: Bool = false) -> (mana: Double, casts: [String: Int], bare: Int) {
        var rng = RNG(seed: 5)
        var party: [Character] = []
        var druid = Character(name: "Fern", cls: .druid, level: level)
        druid.outfit(level: level, rng: &rng); druid.autoSpend(); druid.rules = rules; druid.buffPlan = plan
        // Practised, so that no spell fizzles and the mana counted is the mana the choice cost.
        druid.ensureSkills(); druid.skills = (druid.skills ?? [:]).mapValues { _ in druid.skillCap }
        party.append(druid)
        for (i, k) in [ClassKind.warrior, .rogue, .cleric, .wizard, .monk].prefix(size - 1).enumerated() {
            var m = Character(name: "Mate\(i + 1)", cls: k, level: level); m.outfit(level: level, rng: &rng); m.autoSpend(); m.rules = []
            party.append(m)
        }
        Simulation.weighBuffPairs = weigh
        defer { Simulation.weighBuffPairs = true }
        let sim = Simulation(scenario: s, party: party, seed: seed)
        sim.enqueue(.mode(.hold))
        let me = sim.characters[0]
        // One of them off pulling, out of the group spell's reach, for the first minute.
        let home = me.pos
        var spent = 0.0, last = me.mana, casts: [String: Int] = [:], was: String? = nil
        for i in 0..<1200 {
            if away, i < 600, let far = sim.characters.last { far.pos = Vec2(home.x + 24, home.y) }
            sim.step(0.1)
            if me.mana < last { spent += last - me.mana }
            last = me.mana
            let now = me.cast?.ability.id
            if let n = now, n != was { casts[n, default: 0] += 1 }
            was = now
        }
        let bare = sim.characters.filter { !$0.has(.hpBuff) }.count
        print(String(format: "buffpair: %-58@ %3.0f mana, Barkskin x%d, Circle of Bark x%d, without bark: %d", label, spent, casts["skin"] ?? 0, casts["groupskin"] ?? 0, bare))
        return (spent, casts, bare)
    }
    let both = ["skin": ["*"], "groupskin": ["*"]]
    for size in [2, 3, 6] {
        let old = run("level 9, \(size) of them, each instruction on its own", level: 9, size: size, plan: both, weigh: false)
        let new = run("level 9, \(size) of them, weighed", level: 9, size: size, plan: both, weigh: true)
        let wantGroup = size >= 3
        if new.bare > 0 || new.mana > old.mana || (new.casts["groupskin"] ?? 0) != (wantGroup ? 1 : 0) || (new.casts["skin"] ?? 0) != (wantGroup ? 0 : size) { failed = true; print("  -> FAILED") }
    }
    let far = run("level 9, 6 of them, one out of reach for a minute", level: 9, size: 6, plan: both, weigh: true, away: true)
    if far.bare > 0 || (far.casts["groupskin"] ?? 0) != 1 || (far.casts["skin"] ?? 0) != 1 { failed = true; print("  -> FAILED") }
    let named = run("level 9, 6 of them, Barkskin on Mate1 only, Circle on all", level: 9, size: 6, plan: ["skin": ["Mate1"], "groupskin": ["*"]], weigh: true)
    if named.bare > 0 || (named.casts["skin"] ?? 0) != 0 || (named.casts["groupskin"] ?? 0) != 1 { failed = true; print("  -> FAILED") }
    let ruled = run("level 9, 6 of them, Barkskin by rule, Circle by plan", level: 9, size: 6, plan: ["groupskin": ["*"]], rules: [Rule(.allyMissingBuff, 0, "skin")], weigh: true)
    if ruled.bare > 0 || (ruled.casts["skin"] ?? 0) != 0 || (ruled.casts["groupskin"] ?? 0) != 1 { failed = true; print("  -> FAILED") }
    let strong = run("level 16, 6 of them (Barkskin is the stronger there)", level: 16, size: 6, plan: both, weigh: true)
    if strong.bare > 0 || (strong.casts["groupskin"] ?? 0) != 0 || (strong.casts["skin"] ?? 0) != 6 { failed = true; print("  -> FAILED") }
    let only = run("level 9, 6 of them, only Barkskin asked for", level: 9, size: 6, plan: ["skin": ["*"]], weigh: true)
    if only.bare > 0 || (only.casts["groupskin"] ?? 0) != 0 { failed = true; print("  -> FAILED") }
    var fern = Character(name: "Fern", cls: .druid, level: 9); fern.buffPlan = both
    print("buffpair: the planner says, under Barkskin: \(fern.buffPairNote("skin") ?? "nothing")")
    print("buffpair: the planner says, under Circle of Bark: \(fern.buffPairNote("groupskin") ?? "nothing")")
    print(failed ? "buffpair: FAILED" : "buffpair: all good")
    exit(failed ? 1 : 0)
}

// simcheck pl: power-leveling. A level-1 warrior with a level-18 druid helping from outside the group.
if which == "pl", let s = World.scenario("tusk1") {
    let support = [Rule(.allyHPBelow, 60, "greaterheal")]
    for (label, rules, plan, outside) in [
        ("helper: thorns, heals, no damage", support, ["thorns": ["Recruit"], "sow": ["*"]], true),
        ("helper who also nukes", support + [Rule(.always, 0, "burn")], ["thorns": ["Recruit"]], true),
        ("same druid inside the group, nuking", support + [Rule(.always, 0, "burn")], ["thorns": ["Recruit"]], false),
        ("recruit alone", nil, [:], false),
    ] as [(String, [Rule]?, [String: [String]], Bool)] {
        var rng = RNG(seed: 5)
        var recruit = Character(name: "Recruit", cls: .warrior)
        recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        var party = [recruit]
        var out = Set<UUID>()
        if let r = rules {
            var druid = Character(name: "Veteran", cls: .druid, level: 18)
            druid.outfit(level: 18, rng: &rng); druid.autoSpend(); druid.rules = r; druid.buffPlan = plan
            druid.tactics = .full       // this check is about who gets the credit when a helper does fight
            party.append(druid)
            if outside { out.insert(druid.id) }
        }
        let sim = Simulation(scenario: s, party: party, outside: out, seed: seed)
        sim.enqueue(.mode(.hold))
        for _ in 0..<Int(minutes * 600) where sim.outcome == nil { sim.step(0.1) }
        let rec = sim.characters[0]
        print(String(format: "pl: %-36@ %4.1f min, kills %2d: recruit level %d%@", label, sim.time / 60, sim.kills, rec.level, rec.alive ? "" : " (dead)"))
    }
}

// simcheck tactics: a helper druid on the class default script. How much it does by itself
// should follow the tactics setting, the script-off list and the auto-repeat list.
if which == "tactics", let s = World.scenario("tusk1") {
    for (label, tactics, off, autos) in [
        ("helper, nothing set (support)", nil, [], []),
        ("helper set to full script", .full, [], []),
        ("full script, nukes switched off", .full, ["*hostile"], []),
        ("only what I set, nothing set", .manual, [], []),
        ("only what I set, one nuke on auto", .manual, [], ["*nuke"]),
        ("support, one nuke on auto", .support, [], ["*nuke"]),
        ("support, snare on auto", .support, [], ["snare"]),
        ("shaman helper, slow on auto", .support, [], ["slow"]),
        ("enchanter helper, mesmerize on auto", .support, [], ["mez"]),
    ] as [(String, Tactics?, [String], [String])] {
        var rng = RNG(seed: 5)
        var recruit = Character(name: "Recruit", cls: .warrior, level: 8)
        recruit.outfit(level: 8, rng: &rng); recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        let sham = label.hasPrefix("shaman")
        let ench = label.hasPrefix("enchanter")
        var druid = Character(name: "Veteran", cls: sham ? .shaman : ench ? .enchanter : .druid, level: 18)
        druid.outfit(level: 18, rng: &rng); druid.autoSpend()
        druid.tactics = tactics
        let hostile = druid.loadout.filter { Abilities.all[$0]?.target.hostile ?? false }
        let nuke = druid.rules.map { $0.action }.first { hostile.contains($0) } ?? hostile[0]
        if off == ["*hostile"] { druid.scriptOff = hostile }
        if autos == ["*nuke"] { druid.autoUse = [nuke] } else if !autos.isEmpty { druid.autoUse = autos }
        let sim = Simulation(scenario: s, party: [recruit, druid], outside: [druid.id], seed: seed)
        sim.enqueue(.mode(.hold))
        let d = sim.characters[1]
        var onMobs: [String: Int] = [:], onFriends = 0, swings = 0, onKillTarget = 0
        var last = -1.0
        for _ in 0..<3000 where sim.outcome == nil {
            sim.step(0.1)
            if let c = d.cast, c.start != last {
                last = c.start
                if c.ability.statusKinds.contains(.mez), c.target == sim.assist?.id { onKillTarget += 1 }
                if c.ability.target.hostile { onMobs[c.ability.name, default: 0] += 1 } else { onFriends += 1 }
            }
            if d.autoAttack { swings += 1 }
        }
        let mobs = onMobs.isEmpty ? "none" : onMobs.sorted { $0.key < $1.key }.map { "\($0.key) ×\($0.value)" }.joined(separator: ", ")
        print(String(format: "tactics: %-36@ kills %2d · casts on friends %2d · on monsters: %@ · attacking %ds", label, sim.kills, onFriends, mobs, swings / 10)
            + (ench ? " · mesmerizes on the kill target \(onKillTarget)" : ""))
    }
}

// simcheck sit: a sitting character should stand when something hits them.
if which == "sit", let s = World.scenario("tusk1") {
    var w = Character(name: "Brakka", cls: .warrior, level: 3)
    w.autoSpend()
    let sim = Simulation(scenario: s, party: [w], seed: seed)
    let a = sim.characters[0]
    let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    sim.enqueue(.control(a.id)); sim.enqueue(.move(a.id, m.pos + Vec2(-3, 0)))
    for _ in 0..<60 { sim.step(0.1) }
    sim.enqueue(.sit(a.id)); sim.step(0.1)
    let satDown = a.sitting, hp0 = a.hp
    var stoodAt: Double?
    for _ in 0..<200 where stoodAt == nil { sim.step(0.1); if !a.sitting { stoodAt = sim.time } }
    print("sit: sat down: \(satDown); " + (stoodAt.map { String(format: "stood at t=%.1fs after taking %.0f damage", $0, hp0 - a.hp) } ?? "NEVER STOOD"))
}

// simcheck sitaggro: sitting should tempt monsters, not own them. A bystander who sits beside a
// fight should mostly be left alone; someone who has hurt the monster and then sits should get it.
if which == "sitaggro", let s = World.scenario("tusk1") {
    for hurtFirst in [false, true] {
        var switched = 0, fights = 0
        var notes: [String] = []
        for sd in 1...8 {
            var w = Character(name: "Brakka", cls: .warrior, level: 3)
            var z = Character(name: "Zim", cls: .wizard, level: 3)
            w.autoSpend(); z.autoSpend()
            let sim = Simulation(scenario: s, party: [w, z], seed: UInt64(sd))
            let tank = sim.characters[0], a = sim.characters[1]
            let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
            sim.enqueue(.control(a.id)); sim.enqueue(.move(a.id, m.pos + Vec2(-5, 0)))
            var t0 = 0.0
            for _ in 0..<1200 where m.alive && a.alive {
                sim.step(0.1)
                guard m.ai == .combat else { continue }
                if t0 == 0 { t0 = sim.time }
                guard sim.time - t0 > 3, m.target == tank.id else { continue }
                if hurtFirst, let nuke = a.abilities.compactMap({ Abilities.all[$0] }).first(where: { Skills.school($0, cls: .wizard) == "evocation" }) {
                    sim.enqueue(.cast(a.id, nuke.id, m.id))
                    sim.step(0.1)
                    for _ in 0..<80 where m.alive && (a.cast != nil || a.queued != nil) { sim.step(0.1) }
                }
                guard m.alive, m.target == tank.id else { break }
                sim.enqueue(.stop(a.id)); sim.step(0.1)
                if !a.sitting { sim.enqueue(.sit(a.id)); sim.step(0.1) }
                fights += 1
                notes.append(String(format: "%.0f/%.0f", m.hate[tank.id] ?? 0, m.hate[a.id] ?? 0))
                var got = false
                for _ in 0..<50 where m.alive && !got { sim.step(0.1); if m.target == a.id { got = true } }
                if got { switched += 1 }
                break
            }
        }
        print(String(format: "sitaggro: %-36@ monster turned on the sitter within 5s in %d of %d fights (hate tank/sitter when sitting: %@)",
                     hurtFirst ? "wizard nukes once, then sits:" : "wizard sits without doing anything:", switched, fights, notes.joined(separator: " ")))
    }
}

// simcheck duck: ducking should break a cast, block new spells, and end when you walk.
if which == "duck", let s = World.scenario("tusk1") {
    var z = Character(name: "Zim", cls: .wizard, level: 3)
    z.autoSpend()
    let sim = Simulation(scenario: s, party: [z], seed: seed)
    let a = sim.characters[0]
    let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    let nuke = a.abilities.compactMap { Abilities.all[$0] }.first { Skills.school($0, cls: .wizard) == "evocation" }!
    sim.enqueue(.control(a.id)); sim.enqueue(.cast(a.id, nuke.id, m.id))
    for _ in 0..<300 where a.cast == nil { sim.step(0.1) }
    let wasCasting = a.cast != nil, mana0 = a.mana, hp0 = m.hp
    sim.enqueue(.duck(a.id)); sim.step(0.1)
    let broke = a.cast == nil && a.ducking
    sim.enqueue(.cast(a.id, nuke.id, m.id))
    for _ in 0..<30 { sim.step(0.1) }
    let blocked = a.cast == nil && a.queued == nil && m.hp >= hp0
    sim.enqueue(.duck(a.id)); sim.step(0.1)
    let stood = !a.ducking
    sim.enqueue(.duck(a.id)); sim.step(0.1)
    sim.enqueue(.move(a.id, a.pos + Vec2(-1, 0)))
    for _ in 0..<5 { sim.step(0.1) }
    print("duck: casting \(wasCasting), duck broke the cast: \(broke), mana kept: \(a.mana >= mana0), spell refused while ducking: \(blocked), D again stands: \(stood), walking stands: \(!a.ducking)")
}

// simcheck ladder [class]: the real spell a class casts from each line at levels 1, 10, 20, 30, 35.
if which == "ladder" {
    let want = args.count > 2 ? args[2].lowercased() : "druid"
    for cls in ClassKind.allCases where cls.rawValue.lowercased() == want {
        print("\(cls.info.name): line, level learned, then rank cast at level 1 / 10 / 20 / 30 / 35 (mana, cast seconds)")
        for (id, lv) in cls.info.abilities {
            guard let ab = Abilities.all[id] else { continue }
            let cells = [1, 10, 20, 30, 35].map { L -> String in
                guard L >= lv else { return "-" }
                let r = ab.resolved(level: L, cls: cls)
                return "\(r.source.isEmpty ? r.name : r.source) (\(Int(r.cost(level: L))), \(r.cast))"
            }
            print(String(format: "  %-13@ %2d  ", id, lv) + cells.joined(separator: " | "))
        }
    }
}

// simcheck spells [level]: what every class has at a level, split into the numbered bar and the spell
// menu, with the real spell each line resolves to. Also checks buff stacking, stat buffs and pet-only spells.
if which == "spells" {
    let L = args.count > 2 ? Int(args[2]) ?? 35 : 35
    for cls in ClassKind.allCases {
        let c = Character(name: "x", cls: cls, level: L)
        func names(_ ids: [String]) -> String {
            ids.compactMap { id in Abilities.all[id].map { $0.resolved(level: L, cls: cls) } }.map { $0.source.isEmpty ? $0.name : $0.source }.joined(separator: ", ")
        }
        let bar = c.loadout.filter(c.onBar), menu = c.loadout.filter { !c.onBar($0) }
        print("\(cls.info.short) L\(L): bar \(bar.count), menu \(menu.count)\n  bar:  \(names(bar))\n  menu: \(names(menu))")
        for id in c.cls.info.abilities.map({ $0.0 }) where Abilities.all[id] == nil { print("  UNKNOWN ability \(id)") }
    }
    var rng = RNG(seed: 5)
    var party: [Character] = []
    for (n, cls) in [("Tank", ClassKind.warrior), ("Cler", .cleric), ("Dru", .druid), ("Sham", .shaman), ("Nec", .necromancer)] {
        var c = Character(name: n, cls: cls, level: 30)
        c.autoSpend(); c.outfit(level: 30, rng: &rng); c.rules = []
        party.append(c)
    }
    let sim = Simulation(scenario: World.scenario("tusk1")!, party: party, seed: 3)
    let t = sim.characters[0]
    func cast(_ who: Int, _ id: String, on: Actor) {
        let a = sim.characters[who]
        a.mana = a.maxMana
        sim.enqueue(.cast(a.id, id, on.id))
        for _ in 0..<(18 * 20) { sim.step(0.05) }
    }
    func show(_ what: String) {
        print("  \(what): max hp \(Int(t.effMaxHP)), armor buffs \(Int(t.sum(.acBuff))), str +\(Int(t.mag(.str))), sta +\(Int(t.mag(.sta)))")
    }
    print("stacking on a level 30 warrior:")
    show("bare")
    cast(2, "skin", on: t); show("druid skin")
    cast(1, "fortitude", on: t); show("+ cleric fortitude (same group: stronger holds)")
    cast(2, "skin", on: t); show("+ druid skin again (must not replace it)")
    cast(1, "symbol", on: t); show("+ symbol")
    cast(1, "armor", on: t); show("+ warding")
    cast(3, "strength", on: t); show("+ strength")
    cast(3, "stamina", on: t); show("+ stamina")
    let nec = sim.characters[4]
    cast(4, "skeleton", on: nec)
    let pet = sim.actors.first { $0.owner == nec.id }
    cast(4, "pethaste", on: t)
    print("  pet haste on the warrior: haste \(t.mag(.haste)) (must be 0)")
    if let p = pet { cast(4, "pethaste", on: p); print("  pet haste on the pet: haste \(p.mag(.haste))") } else { print("  NO PET") }
    cast(4, "shielding", on: nec); cast(4, "selfrune", on: nec)
    print("  necromancer shield: hp +\(Int(nec.sum(.hpBuff))), rune \(Int(nec.mag(.rune)))")
}

// simcheck dots: scripted casters put damage over time on the group's target early, after debuffs;
// priests only spend mana on damage while they have plenty (70% for damage over time, 80% for direct).
if which == "dots", let s = World.scenario("ember1") {
    let sim = Simulation(scenario: s, party: makeParty(level: 22, size: 6), seed: seed)
    sim.enqueue(.mode(.hold))
    var lowest: [String: Double] = [:], seen = Set<String>(), onAdd = 0, first: [String: Double] = [:], fightStart = 0.0, was = false
    for _ in 0..<(20 * 600) where sim.outcome == nil {
        sim.step(0.1)
        if sim.partyInCombat && !was { fightStart = sim.time }
        was = sim.partyInCombat
        for a in sim.characters {
            guard let c = a.cast, let cls = a.character?.cls else { continue }
            let key = "\(a.name) \(c.ability.id) \(c.start)"
            guard !seen.contains(key), c.ability.target.hostile else { continue }
            seen.insert(key)
            let line = Abilities.all[c.ability.id]!
            let dmg = line.isDotLine || line.effects.allSatisfy { if case .dmg = $0 { return true }; return false }
            guard dmg else { continue }
            let kind = line.isDotLine ? "dot" : "nuke"
            if [.cleric, .druid, .shaman].contains(cls) { lowest["\(cls.info.short) \(kind)"] = min(lowest["\(cls.info.short) \(kind)"] ?? 100, a.manaPct) }
            if line.isDotLine {
                if c.target != sim.assist?.id { onAdd += 1 }
                first[c.ability.id] = min(first[c.ability.id] ?? 99, sim.time - fightStart)
            }
        }
    }
    print("dots: casts landed \(sim.landed.filter { Abilities.all[$0.key]?.isDotLine ?? false })")
    print("dots: soonest into a fight \(first.mapValues { ($0 * 10).rounded() / 10 })")
    print("dots: lowest priest mana when starting damage \(lowest.mapValues { $0.rounded() }) (floors 70 dot, 80 nuke)")
    print("dots: cast on something other than the group's target: \(onAdd)")
    print("dots: kills \(sim.kills), deaths \(sim.characters.filter { !$0.alive }.count)")
}

// simcheck root [scenario] [level]: a party with no mesmerizer (warrior, cleric, monk, wizard, druid),
// camped, with and without the "@root" rule, over six seeds.
if which == "root" {
    let zone = args.count > 2 ? args[2] : "mire2"
    let lvl = args.count > 3 ? Int(args[3]) ?? 14 : 14
    guard let s = World.scenario(zone) else { fatalError("no scenario") }
    for on in [false, true] {
        var kills = 0, deaths = 0, roots = 0, wipes = 0, hits = 0, who: [String: Int] = [:]
        for sd in 1...6 {
            var party = makeParty(level: lvl, size: 6); party.remove(at: 2)
            if !on { for i in party.indices { party[i].rules.removeAll { $0.action == Special.root || $0.action == "root" } } }
            let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
            sim.enqueue(.mode(.hold))
            for _ in 0..<(20 * 600) where sim.outcome == nil {
                sim.step(0.1)
                // Tenths of a second somebody spent inside a parked monster's reach.
                for m in sim.engaged where m.has(.root) && m !== sim.assist {
                    if sim.characters.contains(where: { $0.alive && $0.pos.dist(m.pos) <= sim.meleeRange(m, $0) }) { hits += 1 }
                    for c in sim.characters where c.alive && c.pos.dist(m.pos) <= sim.meleeRange(m, c) { who[c.character!.cls.info.short, default: 0] += 1 }
                }
            }
            kills += sim.kills; deaths += sim.deaths
            roots += sim.landed["root"] ?? 0
            if sim.characters.allSatisfy({ !$0.alive }) { wipes += 1 }
        }
        print("root: \(zone) level \(lvl), @root \(on ? "on " : "off"): kills \(kills), deaths \(deaths), wipes \(wipes)/6, roots landed \(roots), seconds in a parked monster's reach \(hits / 10) \(who.mapValues { $0 / 10 })")
    }
}

// simcheck backup [scenario] [level]: a warrior, a cleric, a monk and two shamans who both slow and both
// keep the run-speed buff up. Who casts each: nobody marked, the second shaman marked as back-up,
// and the second marked as back-up while the first is set to do nothing by itself.
if which == "backup" {
    let zone = args.count > 2 ? args[2] : "mire2"
    let lvl = args.count > 3 ? Int(args[3]) ?? 16 : 16
    guard let s = World.scenario(zone) else { fatalError("no scenario") }
    for setup in ["nobody marked", "second is back-up", "second is back-up, first on manual"] {
        var by: [String: [String: Int]] = [:]
        var kills = 0, deaths = 0
        for sd in 1...4 {
            var rng = RNG(seed: 99)
            var party = [ClassKind.warrior, .cleric, .shaman, .shaman, .monk].enumerated().map { i, c -> Character in
                var ch = Character(name: ["Brakka", "Ione", "First", "Second", "Tam"][i], cls: c, level: lvl)
                ch.outfit(level: lvl, rng: &rng); ch.autoSpend(); ch.ensureSkills()
                return ch
            }
            if setup != "nobody marked" { party[3].scriptBackup = ["slow", "sow"] }
            if setup.hasSuffix("manual") { party[2].tactics = .manual }
            let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
            sim.enqueue(.mode(.hold))
            var was: [ActorID: String] = [:]
            for _ in 0..<(15 * 600) where sim.outcome == nil {
                sim.step(0.1)
                for c in sim.characters {
                    let now = c.cast?.ability.id ?? ""
                    if now != was[c.id] ?? "", now == "slow" || now == "sow" { by[now, default: [:]][c.name, default: 0] += 1 }
                    was[c.id] = now
                }
            }
            kills += sim.kills; deaths += sim.deaths
        }
        print("backup: \(zone) level \(lvl), \(setup): slow \(by["slow"] ?? [:]), run-speed buff \(by["sow"] ?? [:]), kills \(kills), deaths \(deaths)")
    }
}

// simcheck heal [-v]: a tank and healers against one hard-hitting named monster, new healing
// script against the old fixed thresholds, over ten seeds each.
if which == "heal" {
    let setups: [(String, String, Int, [ClassKind])] = [
        ("tusk3", "krag", 10, [.warrior, .cleric]), ("tusk3", "krag", 9, [.warrior, .cleric, .druid]),
        ("tusk3", "krag", 9, [.warrior, .druid]), ("mire3", "lord", 19, [.warrior, .cleric, .shaman]),
        ("ember2", "skrit", 24, [.warrior, .cleric]), ("ember2", "skrit", 23, [.warrior, .cleric, .druid]),
        ("ember2", "skrit", 22, [.warrior, .cleric, .druid, .shaman]), ("ember3", "brann", 30, [.warrior, .cleric, .druid]),
        ("ember3", "brann", 33, [.warrior, .cleric]),
    ]
    for (zone, boss, lvl, classes) in setups {
        guard let s = World.zones.flatMap({ $0.scenarios }).first(where: { sc in
            Simulation(scenario: sc, party: makeParty(level: 1, size: 1), seed: 1).actors.contains { $0.tmpl?.key == boss }
        }) ?? World.scenario(zone) else { continue }
        for old in [true, false] {
            var wins = 0, tankDeaths = 0, onHealer = 0.0, doubled = 0.0, mana = 0.0, tried = 0.0, landed = 0.0, secs = 0.0
            var casts: [String: Int] = [:]
            for sd in 1...10 {
                var rng = RNG(seed: 99)
                var party = classes.enumerated().map { i, c -> Character in
                    var ch = Character(name: ["Brakka", "Ione", "Fern", "Grol"][i], cls: c, level: lvl)
                    ch.outfit(level: lvl, rng: &rng); ch.autoSpend(); ch.ensureSkills()
                    let seasoned = (ch.skillCap * 0.85).rounded()
                    ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
                    return ch
                }
                if old {
                    for i in party.indices {
                        guard let k = party[i].rules.firstIndex(where: { $0.action == Special.heal }) else { continue }
                        let r = party[i].cls == .cleric
                            ? [Rule(.tankHPBelow, 50, "completeheal"), Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 70, "minorheal")]
                            : [Rule(.allyHPBelow, 45, "greaterheal"), Rule(.allyHPBelow, 65, "minorheal")]
                        party[i].rules.replaceSubrange(k...k, with: r)
                    }
                }
                let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
                guard let m = sim.actors.first(where: { $0.tmpl?.key == boss }) else { continue }
                for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
                let tank = sim.characters[0]
                tank.pos = m.pos + Vec2(-2.5, 0)
                // Healers stand back, on open ground in sight of the fight.
                var spots: [Vec2] = []
                for r in [9.0, 8, 7, 6, 5] { for k in 0..<16 {
                    let ang = Double(k) * .pi / 8
                    let p = m.pos + Vec2(cos(ang), sin(ang)) * r
                    if sim.map.walk(p) && sim.map.sees(p, m.pos) && !spots.contains(where: { $0.dist(p) < 1.5 }) { spots.append(p) }
                } }
                for (i, h) in sim.characters.dropFirst().enumerated() { h.pos = i < spots.count ? spots[i] : tank.pos }
                sim.enqueue(.mode(.follow))
                if args.contains("-v") && sd == 1 && !old { print("  start: boss \(m.pos) hp \(Int(m.maxHP)); " + sim.characters.map { "\($0.name) \($0.pos) hp \(Int($0.maxHP)) mana \(Int($0.maxMana)) \($0.abilities)" }.joined(separator: "; ")) }
                var last: [ActorID: String] = [:]
                for _ in 0..<3000 where m.alive && tank.alive {
                    sim.step(0.1)
                    if let t = sim.actor(m.target), t !== tank { onHealer += 0.1 }
                    let direct = sim.characters.dropFirst().compactMap { $0.cast }.filter { $0.ability.isHeal }
                    if Set(direct.map { $0.target }).count < direct.count { doubled += 0.1 }
                    for h in sim.characters.dropFirst() {
                        let now = h.cast?.ability.id ?? ""
                        if now != last[h.id, default: ""], !now.isEmpty { casts[now, default: 0] += 1 }
                        last[h.id] = now
                    }
                }
                if args.contains("-v") && sd == 1 && !old { for l in sim.log.suffix(25) { print("     ", l) } }
                if !m.alive && tank.alive { wins += 1 }
                if !tank.alive { tankDeaths += 1 }
                mana += sim.characters.dropFirst().map { $0.manaPct }.reduce(0, +) / Double(classes.count - 1)
                tried += sim.healTried; landed += sim.healLanded; secs += sim.time
            }
            let mix = casts.sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
            print(String(format: "heal: %-6@ L%-2d %-11@ %@  won %2d/10, tank died %2d, healer mana left %3.0f%%, wasted %2.0f%%, monster off the tank %4.1fs, two heals on one target %4.1fs, fight %3.0fs | %@",
                         boss, lvl, classes.map { $0.info.short }.joined(separator: "+"), old ? "old" : "new", wins, tankDeaths, mana / 10,
                         100 * (1 - landed / max(1, tried)), onHealer / 10, doubled / 10, secs / 10, mix))
        }
    }
}

// simcheck healroles: with a cleric and a druid, the cleric takes the tank and the druid takes
// everyone else; one hurt tank gets one heal, not two.
if which == "healroles", let s = World.scenario("tusk1") {
    for both in [true, false] {
        var rng = RNG(seed: 5)
        let party = [("Brakka", ClassKind.warrior), ("Ione", .cleric), ("Fern", .druid), ("Zim", .wizard)].map { n, c -> Character in
            var ch = Character(name: n, cls: c, level: 12)
            ch.outfit(level: 12, rng: &rng); ch.autoSpend()
            return ch
        }
        let sim = Simulation(scenario: s, party: party, seed: 1)
        for o in sim.actors where sim.isEnemyMob(o) { o.pos = Vec2(-500, -500); o.home = o.pos }
        sim.enqueue(.mode(.hold))
        for _ in 0..<20 { sim.step(0.1) }
        let c = sim.characters
        c[0].hp = c[0].maxHP * 0.5
        if both { c[3].hp = c[3].maxHP * 0.4 }
        var seen: [String] = []
        for _ in 0..<40 {
            sim.step(0.1)
            for h in [c[1], c[2]] { if let k = h.cast, k.ability.isHeal, let t = sim.actor(k.target) {
                let line = "\(h.name) heals \(t.name)"
                if !seen.contains(line) { seen.append(line) }
            } }
        }
        print("healroles: \(both ? "tank at 50% and wizard at 40%" : "only the tank hurt, at 50%"): \(seen.joined(separator: "; "))")
    }
}

// simcheck attackoff: auto-attack should switch off when the target dies.
if which == "attackoff", let s = World.scenario("tusk1") {
    var rng = RNG(seed: 3)
    var w = Character(name: "Brakka", cls: .warrior, level: 4)
    w.outfit(level: 4, rng: &rng); w.autoSpend()
    let sim = Simulation(scenario: s, party: [w], seed: seed)
    let a = sim.characters[0]
    let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
    sim.enqueue(.control(a.id)); sim.enqueue(.target(a.id, m.id)); sim.enqueue(.autoAttack(a.id))
    sim.step(0.1)
    let on = a.autoAttack
    for _ in 0..<600 where m.alive { sim.step(0.1) }
    sim.step(0.1)
    print("attackoff: attack on at start: \(on); target dead: \(!m.alive); attack on afterwards: \(a.autoAttack); target cleared: \(a.target == nil)")
}

// simcheck aggro: who are monsters actually hitting? Compares patient and eager casters and healers.
if which == "aggro", let s = World.scenario("mire1") {
    let eagerWiz = [Rule(.always, 0, "conflag"), Rule(.always, 0, "shock")]
    let eagerClr = [Rule(.allyHPBelow, 97, "greaterheal"), Rule(.allyHPBelow, 99, "minorheal")]
    for (label, wiz, clr) in [
        ("default scripts", nil, nil),
        ("wizard nukes the moment it can", eagerWiz, nil),
        ("cleric tops everyone off constantly", nil, eagerClr),
        ("wizard waits for 60% health", [Rule(.targetHPBelow, 60, "conflag"), Rule(.targetHPBelow, 60, "shock")], nil),
    ] as [(String, [Rule]?, [Rule]?)] {
        var on: [String: Int] = [:], total = 0, deaths: [String: Int] = [:], kills = 0
        var hurt: [String: Double] = [:], grabs: [String: Int] = [:]
        for sd in 1...4 {
            var p = makeParty(level: 12, size: 5)
            if let r = wiz, let i = p.firstIndex(where: { $0.cls == .wizard }) { p[i].rules = r }
            if let r = clr, let i = p.firstIndex(where: { $0.cls == .cleric }) { p[i].rules = r + p[i].rules }
            let sim = Simulation(scenario: s, party: p, seed: UInt64(sd))
            sim.enqueue(.mode(.hold))
            var was: [Int: Bool] = [:], hp: [Int: Double] = [:], tgt: [Int: Int] = [:]
            for _ in 0..<Int(minutes * 600) where sim.outcome == nil {
                sim.step(0.1)
                for m in sim.engaged where m.ai == .combat && m.pos.dist(sim.camp) < 11 {
                    guard let t = sim.actor(m.target), let c = t.character else { continue }
                    on[c.cls.info.short, default: 0] += 1; total += 1
                    if tgt[m.id] != t.id { grabs[c.cls.info.short, default: 0] += 1; tgt[m.id] = t.id }
                }
                for c in sim.characters {
                    if was[c.id] == true && !c.alive { deaths[c.character!.cls.info.short, default: 0] += 1 }
                    was[c.id] = c.alive
                    if let h = hp[c.id], c.hp < h { hurt[c.character!.cls.info.short, default: 0] += h - c.hp }
                    hp[c.id] = c.hp
                }
            }
            kills += sim.kills
        }
        let parts = ["WAR", "MNK", "WIZ", "CLR", "ENC"].map { String(format: "%@ %2.0f%%", $0, 100 * Double(on[$0] ?? 0) / Double(max(1, total))) }
        let d = deaths.isEmpty ? "none" : deaths.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        let k = Double(max(1, kills))
        func per(_ c: String) -> String { String(format: "%@ grabs %.2f/kill, %2.0f dmg/kill", c, Double(grabs[c] ?? 0) / k, (hurt[c] ?? 0) / k) }
        print("aggro: \(label.padding(toLength: 36, withPad: " ", startingAt: 0)) on \(parts.joined(separator: " "))")
        print("       \(per("WIZ")) | \(per("CLR")) | deaths: \(d) | kills \(kills)")
    }
}

// simcheck rogue: backstab position, the scripted rogue getting behind, evade, hide and sneak.
if which == "rogue", let s = World.scenario("tusk1") {
    func mk(_ n: String, _ c: ClassKind, _ lvl: Int, _ rng: inout RNG) -> Character {
        var ch = Character(name: n, cls: c, level: lvl)
        ch.outfit(level: lvl, rng: &rng); ch.autoSpend()
        return ch
    }
    /// A lone rogue and one idle pawn standing `d` away along +x, looking along `look`; everything else removed.
    func stage(_ lvl: Int, d: Double, look: Vec2, seed: UInt64) -> (Simulation, Actor, Actor) {
        var rng = RNG(seed: 4)
        let sim = Simulation(scenario: s, party: [mk("Pip", .rogue, lvl, &rng)], seed: seed)
        let a = sim.characters[0]
        let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }!
        for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
        // Find a straight walkable lane from the rogue.
        var dir = Vec2(1, 0)
        for cand in [Vec2(1, 0), Vec2(0, 1), Vec2(-1, 0), Vec2(0, -1)] {
            if (1...Int(d + 6)).allSatisfy({ sim.map.walk(a.pos + cand * Double($0)) }) { dir = cand; break }
        }
        m.pos = a.pos + dir * d; m.home = m.pos; m.roam = 0
        // `look` is given relative to the lane: (1,0) = looking away from the rogue, (-1,0) = at the rogue.
        m.facing = Vec2(dir.x * look.x - dir.y * look.y, dir.y * look.x + dir.x * look.y)
        sim.enqueue(.control(a.id))
        return (sim, a, m)
    }
    func use(_ sim: Simulation, _ a: Actor, _ id: String, until ok: () -> Bool) {
        for _ in 0..<400 where !ok() { sim.enqueue(.cast(a.id, id, nil)); for _ in 0..<5 { sim.step(0.1) } }
    }

    // 1. Backstab damage from behind against from the front, and without a piercing weapon.
    for (label, back, pierce) in [("from behind", true, true), ("from the front", false, true), ("behind, no piercing weapon", true, false)] {
        var total = 0.0, n = 0
        for sd in 1...20 {
            let (sim, a, m) = stage(12, d: 1.2, look: back ? Vec2(1, 0) : Vec2(-1, 0), seed: UInt64(sd))
            m.maxHP = 5000; m.hp = 5000
            a.pierce = pierce
            sim.step(0.1)
            let hp = m.hp
            sim.enqueue(.cast(a.id, "backstab", m.id)); sim.step(0.1)
            if m.hp < hp { total += hp - m.hp; n += 1 }
        }
        print(String(format: "rogue: backstab %@: %.0f average over %d hits", label, total / Double(max(1, n)), n))
    }

    // 2. A scripted rogue beside a tank: how much of the fight it spends behind the monster.
    do {
        var behindT = 0.0, fightT = 0.0, stabs = 0, tries = 0
        for sd in 1...5 {
            var rng = RNG(seed: 7)
            let party = [mk("Brakka", .warrior, 12, &rng), mk("Pip", .rogue, 12, &rng), mk("Ione", .cleric, 12, &rng)]
            let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
            sim.enqueue(.mode(.follow))
            let r = sim.characters[1]
            let m = sim.actors.filter { $0.tmpl?.key == "pawn" }.min { $0.pos.dist(r.pos) < $1.pos.dist(r.pos) }!
            for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
            m.maxHP = 4000; m.hp = 4000
            sim.enqueue(.assist(m.id))
            for _ in 0..<1200 where m.alive {
                sim.step(0.1)
                if m.ai == .combat && r.alive && r.pos.dist(m.pos) < 3 && m.target != r.id {
                    fightT += 0.1
                    if sim.behind(r, m) { behindT += 0.1 }
                }
            }
            stabs += sim.backstabsBehind; tries += sim.backstabsTried
        }
        print(String(format: "rogue: scripted rogue is behind the monster %.0f%% of the time it is free to be; %d of %d backstabs from behind (%.1f per minute)",
                     100 * behindT / max(1, fightT), stabs, tries, Double(stabs) / max(1, fightT) * 60))
    }

    // 3. Evade.
    do {
        var kept = 0.0, worked = 0
        for sd in 1...40 {
            let (sim, a, m) = stage(12, d: 6, look: Vec2(-1, 0), seed: UInt64(sd))
            sim.step(0.1)
            m.hate[a.id] = 1000; m.ai = .combat
            sim.enqueue(.cast(a.id, "evade", nil)); sim.step(0.1)
            let h = m.hate[a.id] ?? 0
            if h < 990 { worked += 1; kept += h / 1000 }
        }
        print(String(format: "rogue: evade worked %d of 40 times; the monster kept %.0f%% of its hate on average", worked, 100 * kept / Double(max(1, worked))))
    }

    // 4. Walking past an idle monster that is looking straight at you, 2 tiles to the side of it.
    func walkPast(_ label: String, sneak: Bool, hide: Bool, look: Vec2 = Vec2(-1, 0), past: Double = 5) {
        var noticed = 0, hiddenAtEnd = 0, secs = 0.0
        for sd in 1...10 {
            let (sim, a, m) = stage(4, d: 14, look: look, seed: UInt64(sd))
            sim.step(0.1)
            if sneak { use(sim, a, "sneak") { a.sneaking } }
            if hide { use(sim, a, "hide") { a.hidden } }
            let dir = (m.pos - a.pos).norm
            let goal = m.pos + dir * past
            let t0 = sim.time
            sim.enqueue(.move(a.id, goal))
            for _ in 0..<900 where a.pos.dist(goal) > 0.5 && m.ai == .idle { sim.step(0.1); m.facing = Vec2(dir.x * look.x - dir.y * look.y, dir.y * look.x + dir.x * look.y) }
            if m.ai != .idle { noticed += 1 }
            if a.hidden { hiddenAtEnd += 1 }
            secs += sim.time - t0
        }
        print(String(format: "rogue: %@: noticed %d of 10, still hidden %d of 10, %.0f s to cross", label, noticed, hiddenAtEnd, secs / 10))
    }
    walkPast("walking straight through a monster facing you", sneak: false, hide: false)
    walkPast("hidden without sneaking", sneak: false, hide: true)
    walkPast("sneaking only, monster facing you", sneak: true, hide: false)
    walkPast("sneaking only, up to its back", sneak: true, hide: false, look: Vec2(1, 0), past: -1)
    walkPast("not sneaking, up to its back", sneak: false, hide: false, look: Vec2(1, 0), past: -1)
    walkPast("sneaking and hidden", sneak: true, hide: true)
}

// simcheck petmez: a pet must leave a mesmerized monster alone, both when its master targets one
// and when the monster is mesmerized while the pet is already fighting it.
if which == "petmez", let s = World.scenario("tusk1") {
    for fighting in [false, true] {
        var held = 0, tried = 0
        for sd in 1...10 {
            var rng = RNG(seed: 7)
            var e = Character(name: "Vell", cls: .enchanter, level: 6)
            e.outfit(level: 6, rng: &rng); e.autoSpend()
            let sim = Simulation(scenario: s, party: [e], seed: UInt64(sd))
            let a = sim.characters[0]
            sim.enqueue(.control(a.id)); sim.enqueue(.cast(a.id, "animation", nil))
            for _ in 0..<80 { sim.step(0.1) }
            guard sim.actors.contains(where: { $0.alive && $0.owner == a.id }),
                  let m = sim.actors.filter({ $0.alive && sim.isEnemyMob($0) }).min(by: { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }) else { continue }
            if fighting {
                sim.enqueue(.attack(a.id, m.id))
                for _ in 0..<200 where m.hpPct > 85 { sim.step(0.1) }
                if a.autoAttack { sim.enqueue(.autoAttack(a.id)) }
            }
            sim.enqueue(.target(a.id, m.id)); sim.enqueue(.cast(a.id, "mez", m.id))
            var landed = false
            for _ in 0..<150 where !landed { sim.step(0.1); landed = m.has(.mez) }
            guard landed, m.alive else { continue }
            tried += 1
            var ok = true
            for _ in 0..<120 where ok { sim.step(0.1); ok = m.has(.mez) && m.alive }
            if ok { held += 1 }
        }
        print("petmez: \(fighting ? "mesmerized while the pet was fighting it" : "master targets a mesmerized monster  "): stayed mesmerized 12s in \(held) of \(tried) tries")
    }
}

// simcheck tap: lifetap on the old fixed thresholds against "@tap" (cast it when the health is needed).
if which == "tap", let s = World.scenario("tusk1") {
    let oldSK = [Rule(.lostAggro, 0, "taunt"), Rule(.enemyCasting, 0, "bash"), Rule(.selfHPBelow, 60, "lifetap"),
                 Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "plague"), Rule(.noPet, 0, "skeleton")]
    let oldNec = [Rule(.noPet, 0, "skeleton"), Rule(.selfHPBelow, 50, "lifetap"), Rule(.enemyFleeing, 0, "darksnare"),
                  Rule(.targetLacksEffect, 0, "darksnare"), Rule(.targetLacksEffect, 0, "boil"), Rule(.targetLacksEffect, 0, "plague"),
                  Rule(.selfManaAbove, 50, "lifetap")]
    let lvl = levelArg ?? 8
    for (label, cls, old, withCleric) in [
        ("shadow knight alone", ClassKind.shadowKnight, oldSK, false), ("shadow knight + cleric", .shadowKnight, oldSK, true),
        ("necromancer alone", .necromancer, oldNec, false), ("necromancer + cleric", .necromancer, oldNec, true),
    ] {
        for useOld in [true, false] {
            var kills = 0, deaths = 0, taps = 0, wins = 0
            var tapHeal = 0.0, tapWaste = 0.0
            for sd in 1...20 {
                var rng = RNG(seed: 11)
                var c = Character(name: "Zeth", cls: cls, level: lvl)
                c.outfit(level: lvl, rng: &rng); c.autoSpend()
                if useOld { c.rules = old }
                c.rules.insert(Rule(.partyRested, 60, Special.pull), at: 0)
                var party = [c]
                if withCleric {
                    var h = Character(name: "Ione", cls: .cleric, level: lvl)
                    h.outfit(level: lvl, rng: &rng); h.autoSpend(); party.append(h)
                }
                let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
                sim.enqueue(.mode(.hold))
                let a = sim.characters[0]
                var last = -1.0, pending: Double?
                for _ in 0..<Int(minutes * 600) where sim.outcome == nil {
                    let before = a.hp
                    sim.step(0.1)
                    if let p = pending, a.cast == nil {
                        // The tap just landed (or was broken): what it restored against what it could have.
                        tapHeal += p; tapWaste += max(0, p - max(0, a.effMaxHP - before)); pending = nil
                    }
                    if let k = a.cast, k.start != last {
                        last = k.start
                        if k.ability.isLifetap && sim.partyInCombat && a.hp < a.effMaxHP - 1 {
                            taps += 1
                            let ab = sim.spell(a, k.ability)
                            let L = Double(min(max(sim.castLevel(a, k.ability), ab.from), ab.to))
                            var amt = 0.0
                            for e in ab.effects { if case .lifetap(let b, let pl) = e { amt += b + pl * L } }
                            pending = amt
                        }
                    }
                }
                kills += sim.kills; deaths += sim.deaths
                if case .some(.victory) = sim.outcome { wins += 1 }
            }
            print(String(format: "tap: %-24@ %-12@ kills %3d · deaths %2d · wins %2d/20 · taps %3d · %2.0f%% of tap healing wasted",
                         label, useOld ? "fixed rule" : "as needed", kills, deaths, wins, taps, tapHeal > 0 ? tapWaste / tapHeal * 100 : 0))
        }
    }
}

// Bard: does it keep three songs up on the tank, and does it keep swinging while it sings?
if which == "bard", let s = World.scenario(args.count > 5 ? args[5] : "mire1") {
    let lvl = levelArg ?? 24
    var rng = RNG(seed: 99)
    let party: [Character] = [("Brakka", ClassKind.warrior), ("Ione", .cleric), ("Lyre", .bard), ("Oriss", .wizard)].map { n, c in
        var ch = Character(name: n, cls: c, level: lvl)
        ch.outfit(level: lvl, rng: &rng); ch.autoSpend(); ch.ensureSkills()
        let cap = (ch.skillCap * 0.85).rounded()
        ch.skills = (ch.skills ?? [:]).mapValues { _ in cap }
        if c == .warrior { ch.rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
        return ch
    }
    let sim = Simulation(scenario: s, party: party, seed: seed)
    sim.enqueue(.mode(.hold))
    let tank = sim.characters[0], bard = sim.characters[2]
    var fight = 0, up: [String: Int] = [:], singing = 0, inReach = 0, held = 0
    var steps = 0, lastStart = -1.0, starts: [String: Int] = [:], near = 0
    while sim.outcome == nil && steps < Int(minutes * 600) {
        sim.step(0.1); steps += 1
        // Only while the tank is in earshot: nothing can be kept up on someone off pulling.
        guard sim.partyInCombat, bard.alive, tank.alive, tank.pos.dist(bard.pos) <= 18 else { continue }
        fight += 1
        for id in ["anthem", "hymn", "cantata"] where tank.effects.contains(where: { $0.ability == id }) { up[id, default: 0] += 1 }
        if bard.cast != nil { singing += 1 }
        if let c = bard.cast, c.start != lastStart { lastStart = c.start; starts[c.ability.id, default: 0] += 1 }
        if tank.pos.dist(bard.pos) <= 18 { near += 1 }
        if !bard.melody.isEmpty { held += 1 }
        if bard.autoAttack, let t = sim.actor(bard.target), t.alive, bard.pos.dist(t.pos) <= 2.6 { inReach += 1 }
    }
    func pct(_ n: Int) -> String { String(format: "%.0f%%", 100 * Double(n) / Double(max(1, fight))) }
    print("bard L\(lvl) \(s.id): \(sim.kills) kills, \(sim.deaths) deaths, \(fight / 10)s of fighting")
    print("  on the tank: anthem \(pct(up["anthem"] ?? 0)), hymn \(pct(up["hymn"] ?? 0)), cantata \(pct(up["cantata"] ?? 0))")
    print("  bard starting a song \(pct(singing)) of the time, holding one \(pct(held)), in melee reach with attack on \(pct(inReach))")
    print("  songs started: \(starts.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")); tank within earshot \(pct(near))")
}

// A bard you drive: one song loops by itself, a second one chains in, and walking does not stop it.
if which == "melody", let s = World.scenario("tusk1") {
    var ch = Character(name: "Lyre", cls: .bard, level: 12)
    var rng = RNG(seed: 99)
    ch.outfit(level: 12, rng: &rng); ch.autoSpend(); ch.ensureSkills()
    ch.skills = (ch.skills ?? [:]).mapValues { _ in (ch.skillCap * 0.85).rounded() }
    let sim = Simulation(scenario: s, party: [ch], seed: seed)
    let b = sim.characters[0]
    sim.enqueue(.control(b.id))
    var last = -1.0, log: [String] = []
    func run(_ secs: Double) {
        for _ in 0..<Int(secs * 10) {
            sim.step(0.1)
            if let c = b.cast, c.start != last { last = c.start; log.append(String(format: "%.1f %@", sim.time, c.ability.id)) }
        }
    }
    let from = b.pos
    sim.enqueue(.cast(b.id, "chant", nil)); run(1)
    sim.enqueue(.steer(b.id, Vec2(0, 1))); run(8)
    print("one song, walking: moved \(String(format: "%.1f", b.pos.dist(from))), starts: \(log.joined(separator: " | "))")
    log = []
    sim.enqueue(.steer(b.id, nil)); sim.enqueue(.cast(b.id, "hymn", nil)); run(1)
    sim.enqueue(.cast(b.id, "anthem", nil)); run(18)
    print("three chained: \(log.joined(separator: " | "))")
    log = []
    sim.enqueue(.cast(b.id, "hymn", nil)); run(10)
    print("hymn dropped: \(log.joined(separator: " | "))")
    log = []
    sim.enqueue(.stop(b.id)); run(5)
    print("after stop: \(log.isEmpty ? "silent" : log.joined(separator: " | "))")
}

// simcheck riposte: melee who are not tanking get behind the monster, and only the tank is riposted.
if which == "riposte", let s = World.scenario("ember1") {
    func mk(_ n: String, _ c: ClassKind, _ lvl: Int, _ rng: inout RNG) -> Character {
        var ch = Character(name: n, cls: c, level: lvl)
        ch.outfit(level: lvl, rng: &rng); ch.autoSpend()
        return ch
    }
    let names = ["warrior", "monk", "ranger", "rogue", "cleric"]
    var behindT = [Double](repeating: 0, count: 5), fightT = [Double](repeating: 0, count: 5), rips = [Int](repeating: 0, count: 5)
    var petRips = 0
    for sd in 1...8 {
        var rng = RNG(seed: 7)
        let party = [mk("Brakka", .warrior, 20, &rng), mk("Mo", .monk, 20, &rng), mk("Ran", .ranger, 20, &rng),
                     mk("Pip", .rogue, 20, &rng), mk("Ione", .cleric, 20, &rng)]
        let sim = Simulation(scenario: s, party: party, seed: UInt64(sd))
        sim.enqueue(.mode(.follow))
        let cs = sim.characters
        let m = sim.actors.filter { $0.tmpl?.key == "gob" }.min { $0.pos.dist(cs[0].pos) < $1.pos.dist(cs[0].pos) }!
        for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
        m.maxHP = 20000; m.hp = 20000
        sim.enqueue(.assist(m.id))
        for _ in 0..<1200 where m.alive {
            sim.step(0.1)
            for (i, c) in cs.enumerated() where m.ai == .combat && c.alive && c.pos.dist(m.pos) < 3.5 && m.target != c.id {
                fightT[i] += 0.1
                if sim.behind(c, m) { behindT[i] += 0.1 }
            }
        }
        for (i, c) in cs.enumerated() { rips[i] += sim.riposted[c.id] ?? 0 }
        petRips += sim.riposted.filter { k, _ in !cs.contains { $0.id == k } }.values.reduce(0, +)
    }
    for i in 0..<4 {
        print(String(format: "riposte: %@ behind %.0f%% of the time it is not tanking (%.0f s), riposted %d times",
                     names[i], 100 * behindT[i] / max(0.1, fightT[i]), fightT[i], rips[i]))
    }
    print("riposte: others riposted \(petRips) times")
}

// simcheck recast [level]: how often a buff, debuff or song is cast on top of one still running.
// Three ways of casting: the class scripts, a buff plan for everything, and everything on auto-repeat.
if which == "recast" {
    let lvl = levelArg ?? 30
    for setup in ["script", "plan", "auto"] {
        var clipped: [String: (Int, Double, Double)] = [:], landed: [String: Int] = [:]
        for (sid, half) in [("tusk3", 0), ("mire1", 1), ("ember1", 0), ("ember1", 1)] {
            guard let s = World.scenario(sid) else { continue }
            let all = makeParty(level: lvl, size: 14)
            var party = Array(half == 0 ? all.prefix(6) : all.suffix(6))
            if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
            for i in party.indices {
                let own = party[i].loadout.compactMap { Abilities.all[$0] }.filter { !$0.statusKinds.isEmpty }
                if setup == "plan" {
                    party[i].buffPlan = Dictionary(uniqueKeysWithValues: own.filter { !$0.target.hostile }.map { ($0.id, ["*"]) })
                }
                if setup == "auto" { party[i].autoUse = own.map { $0.id } }
            }
            let sim = Simulation(scenario: s, party: party, seed: seed)
            sim.enqueue(.mode(.hold))
            var n = 0
            while sim.outcome == nil && n < 9000 { sim.step(0.1); n += 1 }
            for (k, v) in sim.clipped { let c = clipped[k] ?? (0, 0, 0); clipped[k] = (c.0 + v.0, max(c.1, v.1), c.2 + v.2) }
            for (k, v) in sim.landed { landed[k, default: 0] += v }
        }
        print("recast (\(setup)): ability, landed, on top of a running one, average share of its time thrown away, most seconds thrown away")
        for k in landed.keys.sorted() {
            let c = clipped[k] ?? (0, 0, 0)
            print(String(format: "  %-14@ %5d %5d  %3.0f%%  %6.1f s", k, landed[k]!, c.0, c.0 > 0 ? 100 * c.2 / Double(c.0) : 0, c.1))
        }
    }
}

// simcheck engage: you attack a monster; does the rest of the group pile in? For each setting,
// following and camped, driving the tank and driving the rogue: how many of the other three are
// fight it in the first 25 seconds, and in the 12 seconds after calling it with G.
if which == "engage", let s = World.scenario("ember1") {
    func mk(_ n: String, _ c: ClassKind, _ rng: inout RNG) -> Character {
        var ch = Character(name: n, cls: c, level: 20)
        ch.outfit(level: 20, rng: &rng); ch.autoSpend()
        return ch
    }
    for rule in EngageRule.allCases {
        for mode in [GroupMode.follow, .hold] {
            for drive in [0, 2] {
                var rng = RNG(seed: 7)
                let party = [mk("Brakka", .warrior, &rng), mk("Mo", .monk, &rng), mk("Pip", .rogue, &rng), mk("Zap", .wizard, &rng)]
                let sim = Simulation(scenario: s, party: party, seed: seed)
                let cs = sim.characters, me = cs[drive]
                let m = sim.actors.filter { $0.tmpl?.key == "gob" }.min { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }!
                for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
                m.maxHP = 50000; m.hp = 50000
                sim.enqueue(.control(me.id)); sim.enqueue(.mode(mode)); sim.enqueue(.engage(rule))
                for _ in 0..<10 { sim.step(0.1) }
                sim.enqueue(.attack(me.id, m.id))
                func fighting() -> Set<Int> {
                    Set(cs.filter { c in c !== me && c.alive && (c.autoAttack && c.target == m.id && c.pos.dist(m.pos) < 4 || c.cast?.target == m.id) }.map { $0.id })
                }
                var seen = Set<Int>()
                for _ in 0..<250 { sim.step(0.1); seen.formUnion(fighting()) }
                let before = seen.count; seen = []
                let onMe = m.target == me.id
                sim.enqueue(.assist(m.id))
                for _ in 0..<120 { sim.step(0.1); seen.formUnion(fighting()) }
                let most = seen.count
                print("engage: \(rule.rawValue), \(mode == .follow ? "following" : "camped"), driving the \(drive == 0 ? "tank" : "rogue"): \(before) of 3 joined (monster on \(onMe ? "me" : "someone else")); after G: \(most) of 3")
            }
        }
    }
}

// simcheck meditate: scripted casters sit mid-fight when under half mana and nothing wants them.
// With and without: kills, deaths, share of fighting time casters spend seated, how often a seated
// caster became a monster's target, and average caster mana during fights.
if which == "meditate" {
    for on in [false, true] {
        Simulation.midFightMeditate = on
        var kills = 0, deaths = 0, seated = 0, fightT = 0, caught = 0, manaSum = 0.0
        for sid in ["mire1", "mire3", "ember1", "ember2"] {
            guard let s = World.scenario(sid) else { continue }
            for sd in 1...3 {
                let lvl = (s.levels.lowerBound + s.levels.upperBound + 1) / 2
                let sim = Simulation(scenario: s, party: makeParty(level: lvl, size: GroupRules.cap(for: s, topLevel: lvl)), seed: UInt64(sd))
                sim.enqueue(.mode(.hold))
                let casters = sim.characters.filter { $0.stance == .ranged && $0.maxMana > 0 }
                var was = Set<Int>()
                var n = 0
                while sim.outcome == nil && n < 12000 {
                    sim.step(0.1); n += 1
                    guard sim.partyInCombat else { was = []; continue }
                    for c in casters where c.alive {
                        fightT += 1; manaSum += c.manaPct
                        if c.sitting { seated += 1 }
                        let hunted = sim.engaged.contains { $0.target == c.id }
                        if hunted && was.contains(c.id) { caught += 1 }
                        if c.sitting && !hunted { was.insert(c.id) } else { was.remove(c.id) }
                    }
                }
                kills += sim.kills; deaths += sim.deaths
                if args.contains("-v") { print("    \(on ? "on " : "off") \(sid) seed \(sd): kills \(sim.kills), deaths \(sim.deaths)") }
            }
        }
        print(String(format: "meditate %@: kills %d, deaths %d, casters seated %.0f%% of fighting time, seated caster became a target %d times, average caster mana in fights %.0f%%",
                     on ? "on" : "off", kills, deaths, 100 * Double(seated) / Double(max(1, fightT)), caught, manaSum / Double(max(1, fightT))))
    }
}

// simcheck gear: weapon procs, the ranged slot, click effects, spell focus and plain gear.
if which == "gear", let s = World.scenario("ember1") {
    var rng = RNG(seed: seed)
    func dummy(_ c: Character, undead: Bool = false) -> (Simulation, Actor, Actor) {
        let sim = Simulation(scenario: s, party: [c], seed: seed)
        let me = sim.characters[0]
        let m = sim.actors.filter { $0.tmpl?.key == "gob" }.min { $0.pos.dist(me.pos) < $1.pos.dist(me.pos) }!
        for o in sim.actors where sim.isEnemyMob(o) && o !== m { o.pos = Vec2(-500, -500); o.home = o.pos }
        m.maxHP = 500000; m.hp = 500000; m.wdmg = 1
        sim.enqueue(.control(me.id))
        return (sim, me, m)
    }
    for l in Loot.list where l.proc != nil {
        var out: [String] = []
        for withProc in [false, true] {
            var c = Character(name: "T", cls: l.classes?.first ?? .warrior, level: 32)
            c.outfit(level: 32, rng: &rng); c.autoSpend()
            var it = l.make(level: 32, rng: &rng)
            if !withProc { it.fixed = nil }      // same weapon, but no longer tied to its table entry
            c.equip(it)
            let (sim, me, m) = dummy(c)
            sim.enqueue(.attack(me.id, m.id))
            for _ in 0..<3000 { sim.step(0.1) }
            out.append(String(format: "%6.0f dmg", 500000 - m.hp))
            if withProc { out.append("\(sim.procs.values.reduce(0, +)) procs in 5 min") }
        }
        let it = l.make(level: 32, rng: &rng)
        print("gear: \(l.name) — \(it.summary)\n      without / with: " + out.joined(separator: ", "))
    }
    // Ranged slot: one shot from range, then one from up close.
    var w = Character(name: "W", cls: .warrior, level: 12)
    w.outfit(level: 12, rng: &rng); w.autoSpend()
    w.equip(Loot.items["longbow"]!.make(level: 12, rng: &rng))
    print("gear: \(w[.ranged]!.name) — \(w[.ranged]!.summary); abilities gained: \(w.itemAbilities)")
    do {
        let (sim, me, m) = dummy(w)
        m.pos = me.pos + Vec2(9, 0); m.home = m.pos
        for _ in 0..<5 { sim.step(0.1) }
        let d0 = me.pos.dist(m.pos)
        sim.enqueue(.cast(me.id, "shoot", m.id))
        for _ in 0..<12 { sim.step(0.1) }
        let far = 500000 - m.hp, cd = sim.cooldownLeft(me, Abilities.all["shoot"]!)
        m.pos = me.pos + Vec2(1, 0)
        for _ in 0..<60 { sim.step(0.1) }
        let before = 500000 - m.hp
        me.autoAttack = false
        sim.enqueue(.cast(me.id, "shoot", m.id))
        for _ in 0..<12 { sim.step(0.1) }
        print(String(format: "gear: shot from %.0f away did %.0f, ready again in %.1fs; from melee range did %.0f", d0, far, cd, (500000 - m.hp) - before))
        // The quiver: one arrow went; with the last one gone, Shoot is no longer ready.
        let left = me.ammo
        m.pos = me.pos + Vec2(9, 0); me.ammo = 1; me.cooldowns["shoot"] = 0
        sim.enqueue(.cast(me.id, "shoot", m.id))
        for _ in 0..<12 { sim.step(0.1) }
        me.cooldowns["shoot"] = 0
        print("gear: quiver \(Simulation.quiver), \(left) left after one shot; after the last arrow \(me.ammo) left and Shoot is \(sim.ready(me, Abilities.all["shoot"]!) ? "STILL READY" : "not ready")")
    }
    // Click effect and focus.
    var t = Character(name: "K", cls: .warrior, level: 34)
    t.outfit(level: 34, rng: &rng); t.equip(Loot.items["bulwark"]!.make(level: 34, rng: &rng))
    do {
        let (sim, me, _) = dummy(t)
        sim.enqueue(.cast(me.id, "i.ward", me.id))
        for _ in 0..<5 { sim.step(0.1) }
        print("gear: \(t[.offhand]!.name) click → rune of \(Int(me.mag(.rune))), cooldown \(Int(sim.cooldownLeft(me, Abilities.all["i.ward"]!)))s")
    }
    for withRobe in [false, true] {
        var z = Character(name: "Z", cls: .wizard, level: 30)
        z.outfit(level: 30, rng: &rng)
        if withRobe { z.equip(Loot.items["robes"]!.make(level: 30, rng: &rng)) }
        let (sim, me, m) = dummy(z)
        m.pos = me.pos + Vec2(6, 0); m.home = m.pos
        let slow = me.abilities.compactMap { Abilities.all[$0] }.filter { $0.target == .enemy }.max { sim.spell(me, $0).cast < sim.spell(me, $1).cast }!
        sim.enqueue(.cast(me.id, slow.id, m.id))
        for _ in 0..<3 { sim.step(0.1) }
        if let c = me.cast { print(String(format: "gear: wizard %@ casts %@ in %.2fs", withRobe ? "in Gleaming Robes" : "without focus", c.ability.name, c.done - c.start)) }
    }
    // Plain gear by tier, and that every piece has someone who can wear it.
    for lv in [5, 15, 28] {
        let items = (0..<3000).map { _ in Loot.plainItem(level: lv, rng: &rng) }
        let orphans = items.filter { it in !ClassKind.allCases.contains { it.usable(by: $0) } }.count
        let kinds = Dictionary(grouping: items, by: { $0.slot == .weapon ? "weapon" : $0.slot == .ranged ? "bow" : $0.slot == .offhand ? "offhand" : "armor" }).mapValues { $0.count / 30 }
        print("gear: plain at level \(lv): \(kinds.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)%" }.joined(separator: ", ")), \(Set(items.map { $0.name }).count) different, unusable by anyone: \(orphans)")
        for it in items.prefix(5) { print("      \(it.name) — \(it.summary)") }
        let old = Item.make(slot: .weapon, level: lv, rarity: 0, weapon: .blade, rng: &rng)
        let ws = items.filter { $0.weapon == .blade }
        print(String(format: "      blades average %.1f damage a second; the old generator's: %.1f", ws.reduce(0) { $0 + $1.dmg / $1.delay } / Double(max(1, ws.count)), old.dmg / old.delay))
    }
    let dup = Dictionary(grouping: Loot.list, by: { $0.name }).filter { $0.value.count > 1 }.keys
    if !dup.isEmpty { print("gear: DUPLICATE NAMES", dup) }
}
// simcheck reserve: a scripted caster holds damage spells back while its mana is under the reserve.
if which == "reserve" {
    func run(_ cls: ClassKind, mana: Double, reserve: Int?, flipAll: Bool = false) -> (lesser: Int, other: Int) {
        var rng = RNG(seed: 7)
        var party: [Character] = []
        for (n, c) in [("Cast", cls), ("War", ClassKind.warrior)] {
            var ch = Character(name: n, cls: c, level: 20)
            ch.outfit(level: 20, rng: &rng); ch.autoSpend(); ch.ensureSkills(); party.append(ch)
        }
        party[0].reserve = reserve
        let sim = Simulation(scenario: World.duel(level: 20, hp: 60), party: party, seed: 3)
        let me = sim.characters[0], war = sim.characters[1]
        let dmg = Set(me.abilities.filter { Abilities.all[$0].map { sim.waitsForReserve(me, $0) } ?? false })
        if flipAll { for id in dmg { sim.enqueue(.reserveFlip(me.id, id)) } }
        sim.enqueue(.control(war.id))
        let mob = sim.actors.first { $0.alive && $0.baseTeam == .enemy }!
        sim.enqueue(.target(war.id, mob.id)); sim.step(0.1); sim.enqueue(.autoAttack(war.id))
        var lesser = 0, other = 0, last = -1.0
        for _ in 0..<900 {
            me.mana = me.maxMana * mana / 100; war.hp = war.maxHP
            sim.step(0.1)
            if let c = me.cast, c.start != last {
                last = c.start
                if dmg.contains(where: { sim.spell(me, Abilities.all[$0]!).id == c.ability.id }) { lesser += 1 } else { other += 1 }
            }
        }
        return (lesser, other)
    }
    var bad = 0
    for cls in [ClassKind.enchanter, .druid] {
        let held = run(cls, mana: 40, reserve: nil), free = run(cls, mana: 40, reserve: 0)
        let low = run(cls, mana: 40, reserve: 25), high = run(cls, mana: 40, reserve: 75), flipped = run(cls, mana: 40, reserve: 75, flipAll: true)
        let ok = held.lesser == 0 && free.lesser > 0 && low.lesser > 0 && high.lesser == 0 && flipped.lesser > 0
        if !ok { bad += 1 }
        print("\(cls) at 40% mana, damage casts / other casts in 90s: usual \(held), none kept \(free), keep 25% \(low), keep 75% \(high), keep 75% with damage let through \(flipped): \(ok ? "ok" : "FAIL")")
    }
    exit(bad == 0 ? 0 : 1)
}

// simcheck petattack: a pet goes for what its owner starts swinging at, before that monster has noticed anyone, under every engage rule.
if which == "petattack" {
    for hold in [false, true] { for rule in EngageRule.allCases {
        var rng = RNG(seed: 99)
        var ch = Character(name: "Ench", cls: .enchanter, level: 10)
        ch.outfit(level: 10, rng: &rng); ch.autoSpend(); ch.ensureSkills()
        let sim = Simulation(scenario: World.duel(level: 7), party: [ch], seed: 1)
        let me = sim.characters[0]
        sim.enqueue(.control(me.id)); sim.enqueue(.cast(me.id, "animation", nil))
        if hold { sim.enqueue(.mode(.hold)) }
        sim.enqueue(.engage(rule))
        for _ in 0..<150 { sim.step(0.1) }
        let mob = sim.actors.first { $0.alive && $0.baseTeam == .enemy }!
        let pet = sim.pets(of: me).first
        sim.enqueue(.target(me.id, mob.id)); sim.step(0.1); sim.enqueue(.autoAttack(me.id))
        var sent = false
        for _ in 0..<600 where mob.ai == .idle && !sent { sim.step(0.1); sent = pet?.target == mob.id }
        print("\(hold ? "camp" : "follow") \(rule): \(sent ? "ok" : "FAIL: the pet waited for the monster to come")")
    } }
    exit(0)
}

// simcheck split: two at one fire (two tiles apart) come as two. A stone on either, from near or
// far, standing or backing away, brings both; only with the other one lulled does the one hit come
// alone. With the same pair stood four tiles apart, a stone on the near one from as far off as it
// reaches, backing away, leaves the friend behind; from close up, or on the far one, both come.
if which == "split", let s = World.scenario("tusk1") {
    func pull(_ what: String, range: Double, far: Bool, back: Bool, lull: Bool = false, apart: Bool = false, alone want: Bool = false) {
        var alone = 0
        let tries = 10
        for sd in 1...tries {
            var rng = RNG(seed: 2)
            var ch = Character(name: "Puller", cls: .warrior, level: 3)
            ch.outfit(level: 3, rng: &rng); ch.autoSpend(); ch.ensureSkills()
            let sim = Simulation(scenario: s, party: [ch], seed: UInt64(sd))
            let me = sim.characters[0]
            sim.enqueue(.control(me.id)); sim.step(0.1)
            let camp = sim.actors.filter { $0.alive && $0.baseTeam == .enemy && $0.pos.dist(Vec2(38.5 + Double(Layout.passage), 20.5)) < 3 }
            guard camp.count == 2 else { print("split: no camp of two at 38,20"); exit(1) }
            // Stand on the line through both, on the side of the one to be hit (or the other side, to hit the far one).
            let a = camp.min { $0.pos.x < $1.pos.x }!, b = camp.max { $0.pos.x < $1.pos.x }!   // the map ends just east of the camp
            let dir = (a.pos - b.pos).norm
            if apart { a.pos = b.pos + dir * 4; a.home = a.pos }
            let hit = far ? b : a, other = far ? a : b
            me.pos = hit.pos + dir * range
            if lull { other.effects.append(Status(kind: .lull, mag: 1, until: sim.time + 60, src: me.id, ability: "lull")) }
            sim.enqueue(.cast(me.id, "throw", hit.id))
            var t = 0.0
            while t < 12 {
                sim.step(0.1); t += 0.1
                if sd == 1 && CommandLine.arguments.contains("-v") && t < 3 { print(String(format: "  %.1f a %@ %.1f from b; b %@ helpAt; me-a %.1f", t, "\(hit.ai)", hit.pos.dist(other.pos), "\(other.ai)", hit.pos.dist(me.pos))) }
                if back && hit.ai == .combat { sim.enqueue(.move(me.id, me.pos + (me.pos - hit.pos).norm * 3)) }
                if hit.ai == .combat && hit.pos.dist(me.pos) < 2 && t > 6 { break }
            }
            if sd == 1 && CommandLine.arguments.contains("-v") { print("  a \(hit.name) \(hit.ai) at \(hit.pos) b \(other.name) \(other.ai) at \(other.pos) me \(me.pos) alive \(me.alive) t \(t)") }
            if hit.ai == .combat && other.ai == .idle { alone += 1 }
        }
        print("split: \(what): the one hit came alone in \(alone) of \(tries)\(alone == (want ? tries : 0) ? "" : "   FAIL")")
    }
    pull("near one, from 10.5, backing away", range: 10.5, far: false, back: true)
    pull("near one, from 10.5, standing still", range: 10.5, far: false, back: false)
    pull("near one, from 4, standing still", range: 4, far: false, back: false)
    pull("far one, from 10.5, backing away", range: 10.5, far: true, back: true)
    pull("near one, from 10.5, backing away, the other lulled", range: 10.5, far: false, back: true, lull: true, alone: true)
    pull("near one, from 4, standing still, the other lulled", range: 4, far: false, back: false, lull: true, alone: true)
    pull("four apart: near one, from 10.5, backing away", range: 10.5, far: false, back: true, apart: true, alone: true)
    pull("four apart: near one, from 4, standing still", range: 4, far: false, back: false, apart: true)
    pull("four apart: far one, from 10.5, backing away", range: 10.5, far: true, back: true, apart: true)
    exit(0)
}

// simcheck pets: every caster with a pet spell calls its pet unasked, driven or scripted, and again
// when it dies; "never cast by itself" stops it.
if which == "pets", let s = World.scenario("tusk1") {
    let spells: [(ClassKind, String)] = [(.enchanter, "animation"), (.magician, "elemental"), (.necromancer, "skeleton"), (.shadowKnight, "skeleton"), (.shaman, "spirit")]
    for (cls, spell) in spells {
        var line = "\(cls)".padding(toLength: 13, withPad: " ", startingAt: 0)
        for (what, driven, off) in [("scripted", false, false), ("driven", true, false), ("switched off", false, true)] {
            var rng = RNG(seed: 3)
            var ch = Character(name: "Pet", cls: cls, level: 35)
            ch.outfit(level: 35, rng: &rng); ch.autoSpend(); ch.ensureSkills()
            if off { ch.scriptOff = [spell] }
            let sim = Simulation(scenario: s, party: [ch], seed: 4)
            let me = sim.characters[0]
            sim.enqueue(.control(driven ? me.id : nil)); sim.enqueue(.mode(.hold))
            func pet() -> Actor? { sim.actors.first { $0.alive && $0.owner == me.id } }
            for _ in 0..<300 where pet() == nil { sim.step(0.1) }
            let first = pet() != nil
            // Kill it: a second one should follow.
            if let p = pet() { p.hp = 0; p.alive = false; p.diedAt = sim.time }
            for _ in 0..<600 where pet() == nil { sim.step(0.1) }
            line += "  \(what): \(first ? "called" : "none"), \(pet() != nil ? "called again" : "not again")"
        }
        print(line)
    }
    exit(0)
}

// simcheck mezwake: with only a mesmerized monster left, scripted members leave it alone until the
// warrior has taunted it. Also: a death above level 5 costs experience.
if which == "mezwake" {
    var good = 0, tried = 0
    for sd in 1...10 {
        var rng = RNG(seed: 5)
        var party: [Character] = []
        for (n, c) in [("Ench", ClassKind.enchanter), ("War", .warrior), ("Rog", .rogue), ("Mnk", .monk)] {
            var ch = Character(name: n, cls: c, level: 12)
            ch.outfit(level: 12, rng: &rng); ch.autoSpend(); ch.ensureSkills(); party.append(ch)
        }
        let sim = Simulation(scenario: World.duel(level: 12, hp: 6), party: party, seed: UInt64(sd))
        let me = sim.characters[0], war = sim.characters[1]
        sim.enqueue(.control(me.id))
        let mob = sim.actors.first { $0.alive && $0.baseTeam == .enemy }!
        sim.enqueue(.cast(me.id, "mez", mob.id))
        var landed = false
        for _ in 0..<300 where !landed { sim.step(0.1); landed = mob.has(.mez) }
        guard landed else { continue }
        tried += 1
        let hp = mob.hp
        // With a player driving, nobody wakes it by themselves: it sleeps until it is called.
        var waited = true
        for _ in 0..<150 { sim.step(0.1); waited = waited && mob.has(.mez) }
        guard waited, mob.has(.mez) else { continue }
        sim.enqueue(.assist(mob.id))
        // The taunt has to go out while the monster is still mesmerized: nobody hits it before then.
        var taunted = false
        for _ in 0..<300 where mob.has(.mez) {
            sim.step(0.1)
            if mob.has(.mez) && sim.cooldownLeft(war, Abilities.all["taunt"]!) > 0 { taunted = true }
        }
        if !mob.has(.mez) && taunted && mob.hp < hp { good += 1 }
    }
    print("mezwake: the monster was left asleep for 15 seconds, then when called the warrior taunted it and woke it, in \(good) of \(tried) tries")
    var c = Character(name: "Solo", cls: .wizard, level: 8)
    c.xp = (c.xpToNext * 0.5).rounded()
    let before = c.xp
    let sim = Simulation(scenario: World.duel(level: 30), party: [c], seed: 1)
    let a = sim.characters[0], mob = sim.actors.first { $0.alive && $0.baseTeam == .enemy }!
    sim.enqueue(.control(a.id)); sim.enqueue(.attack(a.id, mob.id))
    for _ in 0..<1200 where a.alive { sim.step(0.1) }
    print("death: level 8 died=\(!a.alive), experience \(Int(before)) -> \(Int(a.character?.xp ?? -1)) (5% of \(Int(c.xpToNext)) is \(Int((c.xpToNext * 0.05).rounded())))")
    exit(0)
}

// simcheck dotticks: does damage over time on a monster actually take health off it? What every
// lasting spell on every monster asked for, second by second, against what landed. Thorns are
// stripped so only ticks count. The two should be close (resists and weaknesses aside); before the
// leftover part of a point was carried over, a spell under half a point a second landed nothing.
if which == "dotticks" {
    for (id, level) in [("tusk1", 1), ("tusk1", 3), ("tusk1", 6), ("ember1", 22)] {
        guard let s = World.scenario(id) else { continue }
        let sim = Simulation(scenario: s, party: makeParty(level: level, size: 6), seed: seed)
        var asked = 0.0, got = 0.0, weakest = 99.0
        for _ in 0..<(20 * 600) where sim.outcome == nil {
            for c in sim.characters { c.effects.removeAll { $0.kind == .ds } }
            var on = Set<ActorID>()
            for m in sim.actors where m.alive && !m.isCharacter && m.baseTeam == .enemy {
                for e in m.effects where e.kind == .dot || e.kind == .leech { asked += e.mag * 0.1; weakest = min(weakest, e.mag); on.insert(m.id) }
            }
            sim.fx.removeAll()
            sim.step(0.1)
            for f in sim.fx { if case .number(let who, let amt, .dot) = f, on.contains(who) { got += amt } }
        }
        print("dotticks: \(id) at level \(level): asked \(Int(asked)), landed \(Int(got)), weakest \(asked > 0 ? String(format: "%.2f", weakest) : "none") a second, kills \(sim.kills)")
    }
}
