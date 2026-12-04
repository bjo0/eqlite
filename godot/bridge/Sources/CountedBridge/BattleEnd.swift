import Foundation
import GameCore
import SwiftGodot

/// What the run came to, for the card shown when it ends.
struct Summary {
    let outcome: Outcome?
    let scenario: String
    let loot: [Item]
    let levels: [String]
    let kills: Int
    /// What one or two of those who went say about it, and after a trial what Edda says it taught.
    var remarks: [Spoken] = []
    var afterwords: [Spoken] = []
    /// Everyone who went, with the level they came home at and what any new levels taught. `levels`
    /// holds only the other news: a trial passed, a reward paid, a bigger group allowed.
    var party: [Gain] = []
    /// For each piece of loot (by item id), who of those who went it would be better for than what they wear.
    var better: [UInt64: [String]] = [:]

    static func better(_ loot: [Item], for went: [GameCore.Character]) -> [UInt64: [String]] {
        var out: [UInt64: [String]] = [:]
        for it in loot {
            let names = went.filter { c in it.canEquip(c) && (c[it.slot].map { it.better(than: $0, for: c) } ?? true) }.map { $0.name }
            if !names.isEmpty { out[it.id] = names }
        }
        return out
    }
}

/// One who went on the run, for the summary card.
struct Gain {
    let name: String
    let cls: ClassKind
    let level: Int
    let was: Int
    let learned: [Learned]
}

/// The two cards that end a battle: the offer to leave once the objective is dead, and the summary
/// of the run. There is no Guild Hall in this version yet, so the summary's button closes the game.
extension Battle {
    /// Called each frame: a wipe or a run for the zone line ends the run; a win only offers the way out.
    func watchEnd() {
        guard summary == nil else { return }
        if sim.outcome == nil { announcedEnd = false; return }
        guard !announcedEnd else { return }
        announcedEnd = true
        closeMenus()
        if sim.outcome == .victory { victory = true } else { finish() }
    }

    /// Ends the run and works out what it came to. Loot is only kept if you walk out alive.
    func finish() {
        if let g = guild {
            victory = false
            let s = g.finish(sim)
            summary = s
            over = sim.outcome ?? .victory
            speak((s.afterwords + s.remarks).map { $0.id })
            return
        }
        let won = sim.outcome == .victory || (sim.won && sim.outcome != .defeat)
        victory = false
        let went = sim.resultCharacters()
        var sum = Summary(outcome: won ? .victory : sim.outcome, scenario: sim.scenario.name,
                          loot: sim.outcome == .defeat ? [] : sim.loot, levels: [], kills: sim.kills)
        sum.party = went.map { c in
            let old = before[c.name] ?? c.level
            return Gain(name: c.name, cls: c.cls, level: c.level, was: old, learned: c.learned(since: old))
        }
        sum.better = Summary.better(sum.loot, for: went)
        summary = sum
        over = sim.outcome ?? .victory
    }

    /// A wide button on a card. The first one on a card is the one Return presses.
    func cardButton(_ words: String, _ x: Double, _ y: Double, _ w: Double, primary: Bool, _ act: @escaping () -> Void) {
        let l = hud
        let hot = mouse.x >= x && mouse.x < x + w && mouse.y >= y && mouse.y < y + 32
        l.box(x, y, w, 32, primary ? Color(r: 0.55, g: 0.4, b: 0.12, a: hot ? 1 : 0.85) : grey(1, hot ? 0.2 : 0.1))
        l.edge(x, y, w, 32, primary ? rgb(0xFFD24A) : grey(1, 0.4))
        l.text(words, x + w / 2, y + 21, 13, grey(1), .center, width: w)
        hits.append((x, y, w, 32, act))
    }

    func paintEnd() {
        guard victory || summary != nil, let f = uiFont else { return }
        let l = hud
        // Nothing under the card takes a click.
        hits.append((0, 0, size.x, size.y, {}))
        l.box(0, 0, size.x, size.y, grey(0, 0.35))
        let w = 500.0, x = (size.x - w) / 2

        if victory {
            let words = "Leave now with your loot, or stay: there may be more to find or do here. Run for the zone line (Z) takes you out later."
            let wh = Double(f.getMultilineStringSize(text: words, alignment: .center, width: 340, fontSize: 12).y)
            let h = 26 + 36 + 22 + wh + 14 + 32 + 8 + 32 + 26
            let y = (size.y - h) / 2
            l.box(x, y, w, h, grey(0, 0.88)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
            var cy = y + 26
            l.text("Victory", size.x / 2, cy + 26, 28, yellow, .center, width: w); cy += 36
            l.text("\(sim.scenario.objectiveName) is dead.", size.x / 2, cy + 14, 13, grey(1), .center, width: w); cy += 22
            l.drawMultilineString(font: f, pos: V(size.x / 2 - 170, cy + 12), text: words, alignment: .center, width: 340, fontSize: 12, modulate: dim); cy += wh + 14
            cardButton("Leave  (Return)", size.x / 2 - 140, cy, 280, primary: true) { [unowned self] in self.finish() }; cy += 40
            cardButton("Stay in \(sim.scenario.name)  (Esc)", size.x / 2 - 140, cy, 280, primary: false) { [unowned self] in self.stayOn() }
            return
        }
        paintSummary()
    }

    /// The summary's button: home to the Guild Hall, or with no guild (a test battle) out of the game.
    func leave() {
        stopVoice()
        if let home = onLeave { home() } else { getTree()?.quit() }
    }

    func stayOn() { victory = false; sim.stay() }
}
