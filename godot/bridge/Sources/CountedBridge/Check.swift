import Foundation
import GameCore

// Kept apart from the file that imports SwiftGodot, so GameCore's names and Godot's never meet.

/// The first `count` scenarios of `simcheck all`, played the same way (stock party, seed 1, forty
/// minutes at most), one line each in simcheck's own words. If Godot prints these lines and they
/// match simcheck's, the rules run inside the engine exactly as they do outside it.
func coreCheck(count: Int) -> String {
    let stock: [(String, ClassKind)] = [
        ("Brakka", .warrior), ("Sister Ione", .cleric), ("Vell", .enchanter),
        ("Tam", .monk), ("Oriss", .wizard), ("Fern", .druid),
        ("Hale", .paladin), ("Grol", .shaman), ("Pip", .rogue), ("Lyre", .bard),
        ("Zeth", .necromancer), ("Wren", .ranger), ("Mord", .shadowKnight), ("Ansa", .magician),
    ]
    var lines: [String] = []
    for s in World.zones.flatMap({ $0.scenarios }).prefix(count) {
        let lvl = (s.levels.lowerBound + s.levels.upperBound + 1) / 2
        var rng = RNG(seed: 99)
        var party = stock.prefix(GroupRules.cap(for: s, topLevel: lvl)).map { name, cls -> Character in
            var ch = Character(name: name, cls: cls, level: lvl)
            ch.outfit(level: lvl, rng: &rng)
            ch.autoSpend()
            ch.ensureSkills()
            let seasoned = (ch.skillCap * 0.85).rounded()
            ch.skills = (ch.skills ?? [:]).mapValues { _ in seasoned }
            return ch
        }
        if !party.contains(where: { $0.cls == .monk }) { party[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0) }
        let sim = Simulation(scenario: s, party: party, seed: 1)
        sim.enqueue(.mode(.hold))
        var steps = 0
        while sim.outcome == nil && steps < 40 * 600 { sim.step(0.1); steps += 1 }
        let out = sim.outcome.map { "\($0)" } ?? "timeout"
        let lv = sim.characters.map { "\($0.character!.cls.info.short)\($0.level)\($0.alive ? "" : "†")" }.joined(separator: " ")
        lines.append(String(format: "%-8@ L%-2d x\(party.count) %-8@ %5.1f min  kills %3d  deaths %2d  loot %2d  [%@]", s.id, lvl, out, sim.time / 60, sim.kills, sim.deaths, sim.loot.count, lv))
    }
    return lines.joined(separator: "\n")
}
