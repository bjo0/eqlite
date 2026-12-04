import Foundation
import GameCore
import SwiftGodot

/// A small picture for each place gear is worn, in the same dots as the spell pictures.
enum SlotArt {
    static let dots: [String: [String]] = [
        "slot-weapon": ["........###", ".......###.", "......###..", ".....###...", "....###....", "#..###.....", ".####......", "..##.......", ".#.##......", "#...#......", "..........."],
        "slot-offhand": [".#########.", ".#########.", ".####.####.", ".##.....##.", ".####.####.", "..###.###..", "..#######..", "...#####...", "....###....", ".....#.....", "..........."],
        "slot-ranged": ["..##.......", "..#.#......", "..#..#.....", "..#...#....", "..#....#...", "##########.", "..#....#...", "..#...#....", "..#..#.....", "..#.#......", "..##......."],
        "slot-head": ["...#####...", "..#######..", ".#########.", ".#########.", ".#########.", ".###...###.", ".##.....##.", ".##.....##.", ".##.....##.", "...........", "..........."],
        "slot-face": ["...........", ".#########.", ".#########.", ".##..#..##.", ".##..#..##.", ".#########.", "..#######..", "..##...##..", "...#####...", "...........", "..........."],
        "slot-ear": ["....###....", "...#...#...", "...#...#...", "....###....", ".....#.....", "....###....", "...#####...", "...#####...", "....###....", "...........", "..........."],
        "slot-neck": [".#.......#.", ".#.......#.", ".#.......#.", "..#.....#..", "..#.....#..", "...#...#...", "....#.#....", "....###....", "...#####...", "....###....", "..........."],
        "slot-shoulders": ["...........", "...........", "..##...##..", ".####.####.", "#####.#####", "#####.#####", "###.....###", "##.......##", "...........", "...........", "..........."],
        "slot-back": ["...#####...", "..#######..", "..#######..", ".#########.", ".#########.", ".#########.", "###########", "###########", "###########", "##.##.##.##", "..........."],
        "slot-chest": ["##.......##", "####...####", "###########", "###########", ".#########.", ".#########.", ".#########.", ".#########.", ".#########.", ".#########.", "..........."],
        "slot-arms": ["###........", "####.......", ".####......", "..####.....", "...####....", "....####...", ".....####..", "......####.", ".......###.", "........##.", "..........."],
        "slot-wrist": ["...........", "..#######..", ".#.......#.", "#.........#", "###########", "#.........#", "###########", "#.........#", ".#.......#.", "..#######..", "..........."],
        "slot-hands": ["..#.#.#....", "..#.#.#.#..", "..#.#.#.#..", "..#.#.#.#..", "#.#######..", "#.#######..", "#########..", ".########..", "..######...", "..######...", "..######..."],
        "slot-waist": ["...........", "...........", "...........", "###########", "#...###...#", "###.#.#.###", "#...###...#", "###########", "...........", "...........", "..........."],
        "slot-legs": [".#########.", ".#########.", ".#########.", ".####.####.", ".####.####.", ".###...###.", ".###...###.", ".###...###.", ".###...###.", ".###...###.", "..........."],
        "slot-feet": ["..####.....", "..####.....", "..####.....", "..####.....", "..####.....", "..#####....", "..#######..", "..#########", "..#########", "..#########", "..........."],
        "slot-ring": ["....###....", "...#####...", "....###....", "...#...#...", "..#.....#..", "..#.....#..", "..#.....#..", "...#...#...", "....###....", "...........", "..........."],
    ]
}

/// The card that ends a run (to-do 101): who went, side by side, with what each learned as
/// pictures; then what was killed and carried home; then what was said about it. Anything long
/// (what a spell does, what a piece of gear gives) is read by pointing at it.
extension Battle {
    /// The picture and colour that stand for an ability, whatever kind it is.
    func spellLook(_ id: String) -> (String, UInt32) {
        guard let ab = Abilities.all[id] else { return ("wand", 0xC8A0FF) }
        if let s = EffectArt.spells[id] { return (s.0, s.1 ?? 0xE0D0A0) }
        let kinds = ab.statusKinds
        if let k = EffectArt.rank.first(where: kinds.contains) { return EffectArt.look(id, k) }
        if let e = Abilities.elements[id] { return EffectArt.element(e) }
        if ab.isHeal { return ("sun", 0xFFE28A) }
        return ab.spell ? ("wand", 0xC8A0FF) : ("hammer", 0xD0D0D0)
    }

    /// A long sentence cut into rows for the words beside the pointer.
    func wrap(_ s: String, _ n: Int = 64) -> [String] {
        var rows: [String] = [], row = ""
        for word in s.split(separator: " ") {
            if !row.isEmpty && row.count + word.count + 1 > n { rows.append(row); row = "" }
            row += (row.isEmpty ? "" : " ") + word
        }
        if !row.isEmpty { rows.append(row) }
        return rows
    }

    func face(_ cls: ClassKind) -> ImageTexture? {
        guard let a = (sim.characters + sim.escaped).first(where: { $0.character?.cls == cls }) else { return nil }
        let f = Sprites.frames(for: a), key = "\(f.key)#0"
        if let t = tex[key] { return t }
        guard let px = f.frames.first else { return nil }
        let t = texture(px); tex[key] = t
        return t
    }

    func paintSummary() {
        guard let s = summary, let f = uiFont else { return }
        let l = hud
        let w = min(840.0, size.x - 40), x = (size.x - w) / 2, inner = w - 52, ix = x + 26
        func over(_ bx: Double, _ by: Double, _ bw: Double, _ bh: Double) -> Bool { mouse.x >= bx && mouse.x < bx + bw && mouse.y >= by && mouse.y < by + bh }
        let title = s.outcome == .victory ? "Victory" : s.outcome == .defeat ? "Wiped out" : s.outcome == .left ? "Over the zone line" : "You leave \(s.scenario)"
        let under = s.outcome == .left ? "You ran from \(s.scenario), and kept what you were carrying."
            : s.outcome == .defeat ? "A small step back: a little experience, and what you carried stays where it fell. You know more than you did an hour ago."
            : s.outcome == .victory ? s.scenario : ""
        var stacks: [(item: Item, count: Int)] = []
        for it in s.loot {
            if let i = stacks.firstIndex(where: { $0.item.name == it.name }) { stacks[i].count += 1 } else { stacks.append((it, 1)) }
        }
        let quit = guild != nil ? "Back to the Guild Hall  (Return)" : "Close the game  (Return)"
        let n = s.party.count
        let cols = max(1, n <= 4 ? n : 3), gap = 10.0
        let bw = min(300, (inner - gap * Double(cols - 1)) / Double(cols))
        let anyFresh = s.party.contains { $0.learned.contains { $0.fresh } }
        let anyMenu = s.party.contains { g in g.learned.contains { $0.fresh && $0.place.contains("Spells menu") } }
        let rare = Color(r: 0.45, g: 0.7, b: 1, a: 1)

        // Laid out twice: once to learn how tall the card is, once to draw it.
        func lay(_ y0: Double, draw: Bool) -> Double {
            var cy = y0 + 22
            func para(_ t: String, _ size: Int, _ c: Color, gap: Double = 6) {
                let ph = Double(f.getMultilineStringSize(text: t, alignment: .center, width: inner, fontSize: Int32(size)).y)
                if draw { l.drawMultilineString(font: f, pos: V(ix, cy + Double(size)), text: t, alignment: .center, width: inner, fontSize: Int32(size), modulate: c) }
                cy += ph + gap
            }
            func heading(_ left: String, _ right: String = "") {
                if draw {
                    l.box(ix, cy + 18, inner, 1, grey(1, 0.18))
                    l.text(left.uppercased(), ix, cy + 13, 10, rgb(0xC8A860))
                    if !right.isEmpty { l.text(right, ix + inner, cy + 13, 10, dim, .right, width: 300) }
                }
                cy += 26
            }
            if draw { l.text(title, size.x / 2, cy + 26, 28, s.outcome == .defeat ? red : yellow, .center, width: w) }
            cy += 38
            if !under.isEmpty { para(under, 12, dim, gap: 10) }

            // Who went: a block each, side by side.
            var i = 0
            while i < n {
                let row = Array(s.party[i..<min(n, i + cols)])
                let most = row.map { $0.learned.count }.max() ?? 0
                let bh = 54 + Double(most) * 30 + (most > 0 ? 6 : 0)
                let rowW = Double(row.count) * bw + Double(row.count - 1) * gap
                for (k, g) in row.enumerated() where draw {
                    let bx = ix + (inner - rowW) / 2 + Double(k) * (bw + gap), by = cy
                    let up = g.level > g.was
                    l.box(bx, by, bw, bh, up ? Color(r: 0.2, g: 0.8, b: 0.35, a: 0.1) : grey(1, 0.05))
                    l.edge(bx, by, bw, bh, up ? Color(r: 0.2, g: 0.8, b: 0.35, a: 0.7) : grey(1, 0.18))
                    if let t = face(g.cls) { l.drawTextureRect(texture: t, rect: R(bx + 6, by + 5, 44, 44), tile: false) }
                    l.text(g.name, bx + 56, by + 21, 13, grey(1), clip: bw - 62)
                    l.text(g.cls.info.name, bx + 56, by + 36, 10, dim, clip: bw - 62)
                    if up {
                        l.text("LEVEL \(g.level)", bx + bw - 8, by + 21, 12, green, .right, width: 120)
                        l.text("was \(g.was)", bx + bw - 8, by + 36, 10, dim, .right, width: 120)
                    } else {
                        l.text("Level \(g.level)", bx + bw - 8, by + 21, 11, dim, .right, width: 120)
                    }
                    for (j, sp) in g.learned.enumerated() {
                        let sy = by + 54 + Double(j) * 30
                        let look = spellLook(sp.id)
                        let hot = over(bx + 4, sy, bw - 8, 29)
                        if hot { l.box(bx + 4, sy - 1, bw - 8, 28, grey(1, 0.1)) }
                        l.box(bx + 8, sy, 26, 26, grey(0, 0.6))
                        l.edge(bx + 8, sy, 26, 26, sp.fresh ? rgb(0xFFD24A) : cyan)
                        l.picture(look.0, bx + 10, sy + 2, 2, rgb(look.1))
                        l.text(sp.name, bx + 42, sy + 11, 11, grey(1), clip: bw - 50)
                        let where_ = !sp.fresh ? "STRONGER" : sp.place.contains("Spells menu") ? "NEW  ·  in the Spells menu" : "NEW  ·  on the bar"
                        l.text(where_, bx + 42, sy + 23, 9, sp.fresh ? rgb(0xFFD24A) : cyan, clip: bw - 50)
                        if hot { tip = ([sp.headline] + wrap(sp.what) + wrap(sp.how) + wrap(sp.why), bx + 8, sy + 30) }
                    }
                }
                cy += bh + gap
                i += cols
            }
            if anyFresh {
                para("Point at a spell to read what it does." + (anyMenu ? " Those in the Spells menu are cast from the Spells button beside the bar." : ""), 10, dim, gap: 4)
            }
            // The other news: a trial passed, a reward paid, a bigger group allowed.
            for line in s.levels {
                if line.hasPrefix("    ") { para(String(line.dropFirst(4)), 10, grey(1, 0.85), gap: 3) } else { para(line, 12, green, gap: 3) }
            }
            cy += 4

            // What was killed and carried home.
            if s.outcome != .defeat || s.kills > 0 {
                heading(stacks.isEmpty ? "The run" : "What you came away with", "\(s.kills) monster\(s.kills == 1 ? "" : "s") slain")
                let lw = (inner - gap) / 2
                for (j, st) in stacks.prefix(12).enumerated() {
                    let it = st.item
                    let bx = ix + Double(j % 2) * (lw + gap), by = cy + Double(j / 2) * 38
                    guard draw else { continue }
                    let c = it.rarity >= 2 ? orange : it.rarity == 1 ? rare : grey(1)
                    let who = s.better[it.id] ?? []
                    let hot = over(bx, by, lw, 36)
                    if hot { l.box(bx, by - 2, lw, 36, grey(1, 0.1)) }
                    l.box(bx + 2, by, 30, 30, grey(0, 0.6)); l.edge(bx + 2, by, 30, 30, c)
                    l.picture("slot-\(it.slot.rawValue)", bx + 6, by + 4, 2, c)
                    l.text(it.name + (st.count > 1 ? "  x\(st.count)" : ""), bx + 40, by + 12, 12, c, clip: lw - 44)
                    if who.isEmpty { l.text(it.slot.label, bx + 40, by + 26, 10, dim, clip: lw - 44) }
                    else { l.text("\u{25B2} \(it.slot.label): better for \(who.joined(separator: ", "))", bx + 40, by + 26, 10, green, clip: lw - 44) }
                    if hot {
                        var rows = [it.name, "\(it.slot.label), level \(it.level)"] + wrap(it.summary)
                        if !who.isEmpty { rows.append("Better than what \(who.joined(separator: ", ")) \(who.count == 1 ? "wears" : "wear") there now.") }
                        tip = (rows, bx + 2, by + 34)
                    }
                }
                let shown = min(12, stacks.count)
                cy += Double((shown + 1) / 2) * 38
                if stacks.count > 12 { para("and \(stacks.count - 12) more", 10, dim) }
                if stacks.isEmpty && s.outcome != .defeat { para("No gear this time.", 11, dim) }
            }

            // What was said about it.
            let said = s.afterwords + s.remarks
            if !said.isEmpty {
                cy += 4
                heading("Afterwards")
                for sp in said {
                    let cls = s.party.first { $0.name == sp.name }?.cls
                    let words = "\u{201C}\(sp.text)\u{201D}"
                    let tw = inner - 48
                    let ph = max(30, Double(f.getMultilineStringSize(text: words, alignment: .left, width: tw, fontSize: 11).y) + 16)
                    if draw {
                        l.box(ix, cy, inner, ph, grey(1, 0.05)); l.box(ix, cy, 2, ph, rgb(0xC8A860))
                        if let c = cls, let t = face(c) { l.drawTextureRect(texture: t, rect: R(ix + 8, cy + 2, 28, 28), tile: false) }
                        else { l.picture("note", ix + 12, cy + 5, 2, rgb(0xC8A860)) }
                        l.text(sp.name, ix + 44, cy + 12, 10, rgb(0xC8A860))
                        l.drawMultilineString(font: f, pos: V(ix + 44, cy + 25), text: words, alignment: .left, width: tw, fontSize: 11, modulate: rgb(0xE8DCC0))
                    }
                    cy += ph + 4
                }
            }
            cy += 10
            if draw { cardButton(quit, size.x / 2 - 140, cy, 280, primary: true) { [unowned self] in self.leave() } }
            cy += 32
            if guild == nil, draw { l.text("A test battle: nothing is saved.", size.x / 2, cy + 16, 10, dim, .center, width: w) }
            return cy + (guild == nil ? 30 : 16) - y0
        }
        let h = lay(0, draw: false)
        let y = max(10, (size.y - h) / 2)
        l.box(x, y, w, h, grey(0, 0.9)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
        _ = lay(y, draw: true)
    }
}
