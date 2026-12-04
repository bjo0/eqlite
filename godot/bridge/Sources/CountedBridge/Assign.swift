import Foundation
import GameCore
import SwiftGodot

/// Handing out new gear (to-do 98): each piece that has come in since the player last looked is
/// put up by itself, with everyone who can wear it, what it would change for each, who gains
/// most, and what would become of the piece it replaces. The player chooses; the game does not.
extension Game {
    /// The piece waiting to be handed out, if any. Ids of pieces no longer in the stash are dropped.
    var incoming: Item? {
        let ids = guild.save.incoming ?? []
        return ids.lazy.compactMap { id in self.guild.save.stash.first { $0.id == id } }.first
    }
    var incomingCount: Int { (guild.save.incoming ?? []).filter { id in guild.save.stash.contains { $0.id == id } }.count }

    func gain(_ it: Item, for c: Hero) -> Double { it.score(for: c.cls) - (c[it.slot]?.score(for: c.cls) ?? 0) }

    /// Who else in the guild this piece would improve, the one who gains most first.
    func betterFor(_ it: Item, except: UUID) -> [Hero] {
        guild.save.roster.filter { $0.id != except && it.canEquip($0) && gain(it, for: $0) > 0.5 }
            .sorted { gain(it, for: $0) > gain(it, for: $1) }
    }

    /// Everyone whose class can wear it: those who can wear it now first, then by how much they gain.
    func takers(_ it: Item) -> [Hero] {
        guild.save.roster.filter { it.usable(by: $0.cls) }.sorted { a, b in
            let x = it.canEquip(a), y = it.canEquip(b)
            if x != y { return x }
            return gain(it, for: a) > gain(it, for: b)
        }
    }

    func settle(_ id: UInt64) {
        guild.save.incoming = (guild.save.incoming ?? []).filter { $0 != id }
        throwing = false
        if incomingCount == 0 { guild.save.incoming = nil; assigning = false }
        guild.persist()
    }

    /// Gives the piece to someone. What they were wearing goes to the stash, and if it would
    /// improve somebody else it is put up next, so one new piece can be passed down the guild.
    func give(_ it: Item, to c: Hero) {
        guard let i = guild.index(of: c.id), it.canEquip(c) else { return }
        let old = c[it.slot]
        wear(it, i)
        if let o = old, !betterFor(o, except: c.id).isEmpty {
            guild.save.incoming = [o.id] + (guild.save.incoming ?? []).filter { $0 != o.id }
        }
        selected = c.id
        settle(it.id)
    }

    func assignKey(_ code: Key) {
        guard let it = incoming else { assigning = false; return }
        let raw = Int(code.rawValue)
        if code == .escape { assigning = false; throwing = false }
        else if code == .s { settle(it.id) }
        else if (49...57).contains(raw) {
            let who = takers(it).filter { it.canEquip($0) }
            if raw - 49 < who.count { give(it, to: who[raw - 49]) }
        }
    }

    func paintAssign() {
        guard assigning, let it = incoming else { return }
        drawOn = card
        defer { drawOn = nil }
        let l = card
        hits.append((0, 0, size.x, size.y, {}))          // nothing under the card takes a click
        l.box(0, 0, size.x, size.y, grey(0, 0.6))
        let w = 720.0, x = (size.x - w) / 2, inner = w - 48
        let all = takers(it)
        let able = all.filter { it.canEquip($0) }
        // Those it would improve, and never fewer than four of whoever can wear it; the rest are counted.
        let shown = Array(all.prefix(max(4, all.filter { gain(it, for: $0) > 0.5 }.count)).prefix(8))
        let best = able.first.flatMap { gain(it, for: $0) > 0.5 ? $0.id : nil }

        func lay(_ y0: Double, draw: Bool) -> Double {
            var cy = y0 + 20
            if draw {
                l.text("NEW GEAR", x + 24, cy + 10, 10, bronze)
                let n = incomingCount
                l.text(n == 1 ? "the last piece" : "\(n) pieces to hand out", x + w - 24, cy + 10, 10, dim, .right, width: 200)
            }
            cy += 20
            if draw { l.text(it.name, x + 24, cy + 20, 20, rarity(it.rarity)) }
            cy += 28
            if draw { l.text("\(it.slot.label) · level \(it.level)" + (it.requiredLevel > 1 ? " · worn from level \(it.requiredLevel)" : ""), x + 24, cy + 11, 11, dim) }
            cy += 17
            cy += para(nil, it.summary, x + 24, cy, inner, 12, grey(1, 0.9), draw: draw) + 12
            if all.isEmpty {
                cy += para(nil, "Nobody in the guild can wear this." + ((it.classes ?? []).isEmpty ? "" : " It is for: " + (it.classes ?? []).map { $0.info.name }.joined(separator: ", ") + "."), x + 24, cy, inner, 12, orange, draw: draw) + 10
            }
            for c in shown {
                let can = it.canEquip(c), g = gain(it, for: c)
                let old = c[it.slot]
                let key = able.firstIndex { $0.id == c.id }.flatMap { $0 < 9 ? $0 + 1 : nil }
                // What becomes of the piece they would take off.
                var after = "", afterTint = dim
                if let o = old, can {
                    let next = betterFor(o, except: c.id)
                    if let n = next.first {
                        after = "Their \(o.name) would then be better for \(next.prefix(3).map { $0.name }.joined(separator: ", ")) (\(change(o, from: n[o.slot])) for \(n.name))."
                        afterTint = yellow.faded(0.85)
                    } else { after = "Their \(o.name) would be no better for anyone else." }
                }
                let afterH = after.isEmpty ? 0 : para(nil, after, x + 62, 0, inner - 38 - 120, 10, dim, draw: false) + 3
                let h = 44 + afterH + 8
                if draw {
                    let hot = can && over(nil, x + 16, cy, w - 32, h - 4)
                    l.box(x + 16, cy, w - 32, h - 4, c.id == best ? green.faded(hot ? 0.2 : 0.11) : grey(1, hot ? 0.12 : 0.05))
                    if c.id == best { l.edge(x + 16, cy, w - 32, h - 4, green.faded(0.5)) }
                    if let k = key { l.text("\(k)", x + 28, cy + 19, 12, dim) }
                    l.oval(x + 50, cy + 14, 5, 5, fill: rgb(c.cls.info.color, can ? 1 : 0.4))
                    l.text(c.name, x + 62, cy + 19, 13, grey(1, can ? 1 : 0.5))
                    let nameW = Double(uiFont?.getStringSize(text: c.name, fontSize: 13).x ?? 60)
                    l.text("\(c.level) \(c.cls.info.name)", x + 70 + nameW, cy + 19, 10, dim)
                    if c.id == best { l.text("BIGGEST UPGRADE", x + 190 + nameW, cy + 18, 9, green) }
                    let words = !can ? "needs level \(it.requiredLevel)" : change(it, from: old)
                    l.text(words, x + w - 124, cy + 19, 11, !can ? orange : g > 0.5 ? green : g < -0.5 ? red.faded(0.9) : dim, .right, width: 300)
                    l.text(old.map { "wears \($0.name): \($0.summary)" } ?? "nothing in that slot", x + 62, cy + 35, 10, dim, clip: inner - 38 - 120)
                    if !after.isEmpty { para(nil, after, x + 62, cy + 41, inner - 38 - 120, 10, afterTint) }
                    if can { button(nil, "Give", x + w - 112, cy + 8, 84, 26, primary: c.id == best, size: 12) { [unowned self] in self.give(it, to: c) } }
                }
                cy += h
            }
            if all.count > shown.count {
                if draw { l.text("and \(all.count - shown.count) more who could wear it and would gain nothing", x + 24, cy + 12, 10, dim) }
                cy += 20
            }
            cy += 8
            if draw {
                button(nil, "Keep in the stash  (S)", x + 24, cy, 200, 30, size: 12) { [unowned self] in self.settle(it.id) }
                button(nil, throwing ? "Really throw it away?" : "Throw away", x + 232, cy, 170, 30, size: 12) { [unowned self] in
                    if self.throwing { self.guild.save.stash.removeAll { $0.id == it.id }; self.settle(it.id) } else { self.throwing = true }
                }
                button(nil, "Later  (Esc)", x + w - 24 - 130, cy, 130, 30, size: 12) { [unowned self] in self.assigning = false; self.throwing = false }
            }
            return cy + 30 + 20 - y0
        }
        let h = lay(0, draw: false)
        let y = max(10, (size.y - h) / 2)
        l.box(x, y, w, h, Color(r: 0.09, g: 0.075, b: 0.055, a: 0.98)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
        _ = lay(y, draw: true)
    }
}
