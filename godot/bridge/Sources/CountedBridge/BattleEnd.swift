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
        var levels: [String] = []
        for c in sim.resultCharacters() {
            let old = before[c.name] ?? c.level
            guard c.level > old else { continue }
            levels.append("\(c.name) reached level \(c.level)")
            // What the levels brought: said smaller, under the level itself.
            for l in c.learned(since: old) { levels.append("    \(l.headline). \(l.telling)") }
        }
        summary = Summary(outcome: won ? .victory : sim.outcome, scenario: sim.scenario.name,
                          loot: sim.outcome == .defeat ? [] : sim.loot, levels: levels, kills: sim.kills)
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
        let w = 500.0, x = (size.x - w) / 2, inner = w - 52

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
        guard let s = summary else { return }
        // Laid out twice: once to learn how tall the card is, once to draw it.
        let title = s.outcome == .victory ? "Victory" : s.outcome == .defeat ? "Wiped out" : s.outcome == .left ? "Over the zone line" : "You leave \(s.scenario)"
        let under = s.outcome == .left ? "You ran from \(s.scenario), and kept what you were carrying."
            : s.outcome == .defeat ? "A small step back: a little experience, and what you carried stays where it fell. You know more than you did an hour ago." : ""
        var stacks: [(item: Item, count: Int)] = []
        for it in s.loot {
            if let i = stacks.firstIndex(where: { $0.item.name == it.name }) { stacks[i].count += 1 } else { stacks.append((it, 1)) }
        }
        let quit = guild != nil ? "Back to the Guild Hall  (Return)" : "Close the game  (Return)"
        func lay(_ y0: Double, draw: Bool) -> Double {
            var cy = y0 + 26
            func para(_ t: String, _ size: Int, _ c: Color, centred: Bool = true, gap: Double = 6) {
                let ph = Double(f.getMultilineStringSize(text: t, alignment: centred ? .center : .left, width: inner, fontSize: Int32(size)).y)
                if draw { l.drawMultilineString(font: f, pos: V(x + 26, cy + Double(size)), text: t, alignment: centred ? .center : .left, width: inner, fontSize: Int32(size), modulate: c) }
                cy += ph + gap
            }
            if draw { l.text(title, size.x / 2, cy + 26, 28, s.outcome == .defeat ? red : yellow, .center, width: w) }
            cy += 40
            if !under.isEmpty { para(under, 12, dim) }
            for line in s.levels {
                if line.hasPrefix("    ") { para(String(line.dropFirst(4)), 10, grey(1, 0.85), centred: false, gap: 3) } else { para(line, 12, green, gap: 3) }
            }
            para("\(s.kills) monsters slain", 10, dim)
            if !stacks.isEmpty {
                para("What you came away with", 10, dim, gap: 4)
                for st in stacks.prefix(14) {
                    let it = st.item
                    para("\(it.name)\(st.count > 1 ? " x\(st.count)" : ""): \(it.summary)", 12, it.rarity >= 2 ? orange : it.rarity == 1 ? Color(r: 0.45, g: 0.7, b: 1, a: 1) : grey(1), gap: 3)
                }
                if stacks.count > 14 { para("and \(stacks.count - 14) more", 10, dim) }
            }
            for sp in s.afterwords + s.remarks { para("\(sp.name): \u{201C}\(sp.text)\u{201D}", 11, rgb(0xE8DCC0), centred: false, gap: 4) }
            cy += 8
            if draw { cardButton(quit, size.x / 2 - 140, cy, 280, primary: true) { [unowned self] in self.leave() } }
            cy += 32
            if guild == nil, draw { l.text("A test battle: nothing is saved.", size.x / 2, cy + 16, 10, dim, .center, width: w) }
            return cy + (guild == nil ? 30 : 14) - y0
        }
        let h = lay(0, draw: false)
        let y = max(10, (size.y - h) / 2)
        l.box(x, y, w, h, grey(0, 0.88)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
        _ = lay(y, draw: true)
    }

    /// The summary's button: home to the Guild Hall, or with no guild (a test battle) out of the game.
    func leave() {
        stopVoice()
        if let home = onLeave { home() } else { getTree()?.quit() }
    }

    func stayOn() { victory = false; sim.stay() }
}
