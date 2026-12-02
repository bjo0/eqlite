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
    while sim.outcome == nil && steps < maxSteps { sim.step(0.1); steps += 1 }
    let out = sim.outcome.map { "\($0)" } ?? "timeout"
    let lv = sim.characters.map { "\($0.character!.cls.info.short)\($0.level)\($0.alive ? "" : "†")" }.joined(separator: " ")
    print(String(format: "%-8@ L%-2d x\(party.count) %-8@ %5.1f min  kills %3d  deaths %2d  loot %2d  [%@]", s.id, lvl, out, sim.time / 60, sim.kills, sim.deaths, sim.loot.count, lv))
    if args.contains("-h") {
        print(String(format: "      healing %.0f landed of %.0f cast (%.0f%% wasted)", sim.healLanded, sim.healTried, 100 * (1 - sim.healLanded / max(1, sim.healTried))))
    }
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

// simcheck rank: casting an ability as a lower level should shrink both its effect and its cost.
if which == "rank", let s = World.scenario("tusk1") {
    for lvl in [nil, 12, 5, 1] as [Int?] {
        var rng = RNG(seed: 3)
        var d = Character(name: "Fern", race: .woodElf, cls: .druid, level: 18)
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
        var d = Character(name: "Fern", race: .woodElf, cls: .druid, level: 2)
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

// simcheck auto: an ability set to auto-repeat should keep firing on a fighting target, and not on an idle one.
if which == "auto", let s = World.scenario("tusk1") {
    var rng = RNG(seed: 3)
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 3)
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
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 3)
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
    var d = Character(name: "Fern", race: .woodElf, cls: .druid, level: 3)
    d.outfit(level: 3, rng: &rng); d.autoSpend()
    d.macros = [Macro(name: "Open", trigger: .combatStart, text: "/assist Brakka; /say Incoming!; /cast burst-of-flame; /autoattack")]
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 3)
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
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 6)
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
        var recruit = Character(name: "Recruit", race: .human, cls: .warrior); recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        var mate = Character(name: "Mate", race: .human, cls: .rogue); mate.autoSpend()
        var druid = Character(name: "Veteran", race: .woodElf, cls: .druid, level: 18)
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
        var recruit = Character(name: "Recruit", race: .human, cls: .warrior)
        recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        var party = [recruit]
        var out = Set<UUID>()
        if let r = rules {
            var druid = Character(name: "Veteran", race: .woodElf, cls: .druid, level: 18)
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
        var recruit = Character(name: "Recruit", race: .human, cls: .warrior, level: 8)
        recruit.outfit(level: 8, rng: &rng); recruit.autoSpend()
        recruit.rules.insert(Rule(.partyRested, 0, Special.pull), at: 0)
        let sham = label.hasPrefix("shaman")
        let ench = label.hasPrefix("enchanter")
        var druid = Character(name: "Veteran", race: sham ? .troll : ench ? .highElf : .woodElf, cls: sham ? .shaman : ench ? .enchanter : .druid, level: 18)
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
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 3)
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
            var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 3)
            var z = Character(name: "Zim", race: .gnome, cls: .wizard, level: 3)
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
    var z = Character(name: "Zim", race: .gnome, cls: .wizard, level: 3)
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

// simcheck slots: only eight spells are memorized; skills do not count; setting one aside frees a slot.
if which == "slots" {
    var e = Character(name: "Mira", race: .gnome, cls: .enchanter, level: 30)
    let skills = e.known.count - e.knownSpells.count
    let before = e.memorized
    let extra = e.knownSpells.first { !before.contains($0) } ?? "?"
    e.setMemorized(before[0], false)
    e.setMemorized(extra, true)
    let after = e.memorized
    var m = Character(name: "Bo", race: .human, cls: .monk, level: 30)
    m.autoSpend()
    print("slots: enchanter knows \(e.knownSpells.count) spells and \(skills) skills; memorized \(before.count); loadout \(e.loadout.count)")
    print("slots: swapping \(before[0]) for \(extra): \(after.contains(extra) && !after.contains(before[0]) && after.count == 8)")
    print("slots: monk loadout \(m.loadout.count) of \(m.known.count) known (skills use no slots)")
}

if which == "slotsall" {
    for L in [15, 25, 35] { for cls in ClassKind.allCases {
        let c = Character(name: "x", race: .human, cls: cls, level: L)
        let out = c.knownSpells.filter { !c.memorized.contains($0) }
        if !out.isEmpty { print("L\(L) \(cls.info.short): keeps \(c.memorized) drops \(out)") }
    } }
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
                    var ch = Character(name: ["Brakka", "Ione", "Fern", "Grol"][i], race: i == 0 ? .ogre : .dwarf, cls: c, level: lvl)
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
            var ch = Character(name: n, race: .human, cls: c, level: 12)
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
    var w = Character(name: "Brakka", race: .ogre, cls: .warrior, level: 4)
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
        var ch = Character(name: n, race: .human, cls: c, level: lvl)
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
            var e = Character(name: "Vell", race: .highElf, cls: .enchanter, level: 6)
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
                var c = Character(name: "Zeth", race: .darkElf, cls: cls, level: lvl)
                c.outfit(level: lvl, rng: &rng); c.autoSpend()
                if useOld { c.rules = old }
                c.rules.insert(Rule(.partyRested, 60, Special.pull), at: 0)
                var party = [c]
                if withCleric {
                    var h = Character(name: "Ione", race: .dwarf, cls: .cleric, level: lvl)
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
    let party: [Character] = [("Brakka", Race.ogre, ClassKind.warrior), ("Ione", .dwarf, .cleric), ("Lyre", .halfElf, .bard), ("Oriss", .lorekin, .wizard)].map { n, r, c in
        var ch = Character(name: n, race: r, cls: c, level: lvl)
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
    var ch = Character(name: "Lyre", race: .halfElf, cls: .bard, level: 12)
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
