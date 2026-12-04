import Foundation
import GameCore
import SwiftGodot

extension Battle {
    static let keys: [(String, String)] = [
        ("T / F8", "target the nearest monster"),
        ("Y / Tab", "cycle through nearby monsters"),
        ("U", "cycle through friends (for heals and buffs)"),
        ("Z", "in a fight: everyone runs for the zone line (again to stand and fight)"),
        ("E", "use the nearest lever, chest, inscription or person (or click it)"),
        ("Click", "target a monster, or drive a party member"),
        ("Shift-click", "target a party member"),
        ("Arrows", "walk (or right-click the ground)"),
        ("A", "auto-attack on / off"),
        ("1-9", "abilities; with none targeted, then click a monster"),
        ("Shift 1-9", "auto-repeat that ability"),
        (",", "sit to recover (monsters go for sitters)"),
        ("D", "duck: breaks your cast, no spells while down"),
        ("X  S", "stand up, stop"),
        ("H  F", "camp here, party follows"),
        ("G", "everyone on my target"),
        ("[ ]  R", "switch character, release to scripts"),
        ("Cmd/Ctrl 1-0", "drive that party member, in party-list order"),
        ("Space  - =", "pause, speed"),
        ("M", "sound on / off"),
        ("Scroll", "zoom"),
    ]

    func line(_ a: Actor) -> String {
        if !a.alive { return "DEAD" }
        if a.feigned { return "feigning death" }
        if a.sitting { return "sitting" }
        if a.ducking { return "ducking" }
        if a.hidden { return a.sneaking ? "hidden, sneaking" : "hidden" }
        if a.sneaking { return "sneaking" }
        if a.melody.count > 1 { return "singing " + a.melody.compactMap { Abilities.all[$0.ability]?.name }.joined(separator: ", ") }
        if let c = a.cast { return "\(sim.isSong(a, c.ability) ? "singing" : "casting") \(c.ability.name)" }
        if sim.recovery(a) != nil { return "recovering" }
        var s = a.effects.filter { [.mez, .stun, .root, .snare, .fear, .slow, .dot].contains($0.kind) }.map { $0.kind.short }
        switch a.pull { case .going: s.append("pulling"); case .returning: s.append("bringing it back"); case .none: break }
        return s.joined(separator: " ")
    }

    static let harmful: Set<StatusKind> = [.mez, .stun, .root, .snare, .fear, .slow, .dot, .vuln, .lull, .charm]

    func span(_ secs: Double) -> String { secs >= 90 ? "\(Int((secs / 60).rounded()))m" : "\(max(0, Int(secs)))s" }

    /// Everything on someone, one entry per spell and named after the spell: what helps first, then what harms.
    func marks(_ t: Actor) -> [Mark] {
        var order: [String] = [], found: [String: Mark] = [:]
        for e in t.effects where e.until > sim.time {
            let name = Abilities.all[e.ability]?.name ?? e.kind.short
            let bad = Battle.harmful.contains(e.kind) && e.src != t.id
            if let m = found[name] { found[name] = Mark(name: name, left: max(m.left, e.until - sim.time), bad: m.bad || bad, kind: m.bad ? m.kind : e.kind) }
            else { order.append(name); found[name] = Mark(name: name, left: e.until - sim.time, bad: bad, kind: e.kind) }
        }
        let all = order.compactMap { found[$0] }
        return all.filter { !$0.bad } + all.filter { $0.bad }
    }

    /// The colour an effect is marked in: green for what helps, and for what harms the colour of its kind.
    func markColor(_ m: Mark) -> Color {
        guard m.bad else { return rgb(0x6FE08A) }
        switch m.kind {
        case .mez: return rgb(0xC79BFF)
        case .stun: return rgb(0xFFE25A)
        case .charm: return rgb(0xFF8AC8)
        case .fear: return rgb(0xB0B8C0)
        case .root: return rgb(0x7BC65A)
        case .snare: return rgb(0xC09A5A)
        case .slow: return rgb(0x6FA8FF)
        case .lull: return rgb(0x9AD0E0)
        default: return rgb(0xFF6A4A)
        }
    }

    /// A small picture for each kind of effect, seven dots square, drawn in the colour of its mark.
    static let icons: [StatusKind: [String]] = [
        .mez:       ["#####..", "...#...", "..#....", ".#####.", "....#..", "...#...", "..#####"],
        .stun:      ["...#...", "...#...", ".#####.", "#######", ".#####.", ".##.##.", "#.....#"],
        .root:      ["...#...", "...#...", "..###..", ".#.#.#.", "#..#..#", "#.#.#.#", "..#.#.."],
        .snare:     [".###...", ".###...", ".###...", ".###...", ".#####.", ".######", "......."],
        .fear:      [".#####.", "#######", "#.###.#", "#######", ".##.##.", ".#####.", ".#.#.#."],
        .lull:      ["..###..", ".###...", "###....", "###....", "###....", ".###..#", "..####."],
        .slow:      ["#######", ".#####.", "..###..", "...#...", "..#.#..", ".#.#.#.", "#######"],
        .haste:     ["#...#..", ".#...#.", "..#...#", "...#...", "..#...#", ".#...#.", "#...#.."],
        .speed:     ["...#...", "....#..", "#######", "....#..", "...#...", "###....", "......."],
        .hpBuff:    [".#...#.", "###.###", "#######", "#######", ".#####.", "..###..", "...#..."],
        .acBuff:    ["#######", "#######", "#######", "#######", ".#####.", "..###..", "...#..."],
        .atk:       [".....##", "....###", "...###.", "#.###..", ".###...", ".##....", "#..#..."],
        .regen:     ["..###..", "..###..", "#######", "#######", "#######", "..###..", "..###.."],
        .manaRegen: ["...#...", "..###..", "..###..", ".#####.", "#######", "#######", ".#####."],
        .ds:        ["#..#..#", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "#..#..#"],
        .dot:       ["...#...", "..##...", "..###..", ".####.#", "#######", "###.###", ".#####."],
        .rune:      ["...#...", "..#.#..", ".#.#.#.", "#.###.#", ".#.#.#.", "..#.#..", "...#..."],
        .vuln:      ["###.###", "###..##", "##..###", "###.###", ".##..#.", "..#.#..", "...#..."],
        .mitigate:  ["#######", "#.....#", "#.###.#", "#.###.#", ".#...#.", "..#.#..", "...#..."],
        .invuln:    ["..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.."],
        .charm:     [".#...#.", "#.#.#.#", "#..#..#", "#.....#", ".#...#.", "..#.#..", "...#..."],
        .castHaste: ["....##.", "...##..", "..##...", ".#####.", "...##..", "..##...", ".##...."],
        .leech:     ["#.....#", "##...##", "##...##", ".#...#.", ".#...#.", "...#...", "..###.."],
    ]
    static let statIcon = ["...#...", "..###..", ".#####.", "#######", "..###..", "..###..", "..###.."]

    /// Draws an effect's picture with its top left corner at x, y, each dot `px` across.
    func icon(_ l: CanvasItem, _ kind: StatusKind, _ x: Double, _ y: Double, _ px: Double, _ c: Color) {
        for (r, row) in (Battle.icons[kind] ?? Battle.statIcon).enumerated() {
            var run = 0
            for (i, ch) in (row + ".").enumerated() {
                if ch == "#" { run += 1 } else if run > 0 { l.box(x + Double(i - run) * px, y + Double(r) * px, Double(run) * px, px, c); run = 0 }
            }
        }
    }

    static let badgesPerRow = 10
    func badgeRows(_ n: Int) -> Double { Double((n + Battle.badgesPerRow - 1) / Battle.badgesPerRow) * 17 }

    /// A row of small badges, one per effect: its picture, bordered in its colour. One about to run out blinks.
    /// The badge under the mouse is remembered, so its name and time left can be written beside the pointer.
    func badges(_ ms: [Mark], _ x: Double, _ y: Double) {
        let l = hud
        for (i, m) in ms.enumerated() {
            let bx = x + Double(i % Battle.badgesPerRow) * 17, by = y + Double(i / Battle.badgesPerRow) * 17
            let c = markColor(m)
            let blink = m.left < 8 && Int(clock * 3) % 2 == 0
            l.box(bx, by, 15, 15, m.bad ? Color(r: 0.3, g: 0.05, b: 0.04, a: 0.9) : Color(r: 0.05, g: 0.2, b: 0.08, a: 0.9))
            l.edge(bx, by, 15, 15, (m.bad ? red : green).faded(blink ? 0.35 : 0.9))
            icon(l, m.kind, bx + 2.25, by + 2.25, 1.5, c.faded(blink ? 0.4 : 1))
            if mouse.x >= bx && mouse.x < bx + 17 && mouse.y >= by && mouse.y < by + 17 { tip = (m, bx, by + 17) }
        }
    }

    func logColor(_ l: String) -> Color {
        if l.hasPrefix("DING") || l.hasPrefix("Victory") { return yellow }
        if l.hasPrefix("You find") || l.hasPrefix("You take") || l.hasPrefix("You receive") { return Color(r: 1, g: 0.82, b: 0.3, a: 1) }
        if l.hasPrefix("Loot") { return orange }
        if l.hasPrefix("You gain") || l.hasPrefix("Experience:") { return Color(r: 0.8, g: 0.6, b: 1, a: 1) }
        if l.contains("slain") { return Color(r: 1, g: 0.6, b: 0.6, a: 1) }
        return grey(1, 0.85)
    }

    func paintHUD() {
        let l = hud
        hits = []
        tip = nil
        if let v = tex["vignette"] { l.drawTextureRect(texture: v, rect: R(0, 0, size.x, size.y), tile: false) }
        let ctrl = sim.actor(sim.controlled)
        partyFrames(ctrl)
        targetFrame(ctrl)
        abilityBar(ctrl)

        // The last things that happened, oldest at the top.
        let lines = sim.log.suffix(8)
        var y = size.y - 80 - Double(lines.count) * 13
        for s in lines { l.text(s, 12, y + 10, 10, logColor(s), outline: true, clip: min(760, size.x - 24)); y += 13 }

        // Top right: how the game stands, and the way to the list of keys.
        var info: [(String, Color)] = []
        info.append((paused ? "Paused (Space)" : "Speed \(speed == 0.5 ? "1/2" : "\(Int(speed))")x   (- =)", paused ? yellow : grey(1, 0.85)))
        info.append((sim.mode == .hold ? "Camping here (F to follow)" : "Party follows (H to camp)", grey(1, 0.85)))
        if sim.running { info.append(("Running for the zone line (Z to stand)", orange)) }
        info.append((sim.won ? "\(sim.scenario.objectiveName) is dead: leave when ready" : "Objective: slay \(sim.scenario.objectiveName)", yellow))
        info.append((muted ? "Sound off (M)" : "Sound on (M)", dim))
        info.append((showKeys ? "Hide keys (/)" : "Keys (/)", dim))
        let w = 270.0, x = size.x - w - 10
        l.plaque(x, 10, w, Double(info.count) * 15 + 10)
        for (i, row) in info.enumerated() { l.text(row.0, x + 8, 25 + Double(i) * 15, 11, row.1) }
        if showKeys {
            let top = 30 + Double(info.count) * 15
            l.plaque(x - 190, top, w + 190, Double(Battle.keys.count) * 14 + 10)
            for (i, k) in Battle.keys.enumerated() {
                l.text(k.0, x - 190 + 92, top + 17 + Double(i) * 14, 10, yellow, .right, width: 86)
                l.text(k.1, x - 190 + 100, top + 17 + Double(i) * 14, 10, grey(1, 0.85))
            }
        }
        if let (m, tx, ty) = tip {
            let words = "\(m.name)   \(span(m.left)) left"
            let tw = Double(uiFont?.getStringSize(text: words, alignment: .left, width: -1, fontSize: 11).x ?? 120) + 14
            l.plaque(tx, ty, tw, 20, markColor(m))
            l.text(words, tx + 7, ty + 14, 11, grey(1))
        }
        if let t = ticker { l.text(t.text, size.x / 2, 120, 13, rgb(0xFFD24A), .center, outline: true, width: 900) }

        if let n = note, let f = uiFont {
            // Something read: it stops the fight until it is put down.
            let w = 520.0
            let h = Double(f.getMultilineStringSize(text: n.text, alignment: .left, width: w - 40, fontSize: 13).y)
            let x = (size.x - w) / 2, y = max(20, (size.y - h - 90) / 2)
            l.plaque(x, y, w, h + 90, rgb(0xC8A860), 1.5)
            l.text(n.title, x + 20, y + 30, 16, rgb(0xFFD24A))
            l.drawMultilineString(font: f, pos: V(x + 20, y + 58), text: n.text, alignment: .left, width: w - 40, fontSize: 13, modulate: grey(1, 0.9))
            l.text("Esc, Return or a click to put it down", x + w / 2, y + h + 78, 10, dim, .center)
        }
        if let o = over {
            let w = 420.0, x = (size.x - w) / 2, y = size.y / 2 - 60
            l.plaque(x, y, w, 100, o == .defeat ? red : grey(1), 1.5)
            l.text(o == .defeat ? "The party has fallen" : "The party has left the zone", size.x / 2, y + 42, 20, o == .defeat ? red : grey(1), .center)
            l.text("\(sim.kills) slain, \(sim.deaths) deaths, \(sim.loot.count) things found", size.x / 2, y + 72, 12, grey(1, 0.85), .center)
        }
    }

    func partyFrames(_ ctrl: Actor?) {
        let l = hud
        let chars = sim.characters
        var y = 10.0
        let x = 10.0, w = 180.0
        for a in chars {
            let pets = sim.pets(of: a)
            let c = a.character
            let xp = c.map { $0.level < GameCore.Character.levelCap } ?? false
            let xpWords = xp && (a.id == sim.controlled || chars.count <= 6)
            let ms = a.alive ? marks(a) : []
            let h = 5 + 15 + 13 + (a.maxMana > 0 ? 12 : 0) + Double(pets.count) * 11 + (xp ? 5 : 0) + (xpWords ? 11 : 0) + 13 + badgeRows(ms.count) + 4
            let mine = a.id == sim.controlled
            l.plaque(x, y, w, h, mine ? grey(1) : rgb(0x8A6A3A), mine ? 1.5 : 1)
            // In danger: the whole frame reddens, more the closer to death.
            let share = a.hp / max(1, a.effMaxHP)
            if a.alive && share < 0.35 { l.box(x, y, w, h, Color(r: 1, g: 0, b: 0, a: Float(0.28 - 0.5 * share))) }
            var cy = y + 5
            l.drawCircle(position: V(x + 10, cy + 7), radius: 4, color: rgb(a.color))
            l.text(a.name, x + 18, cy + 11, 11, a.alive ? grey(1) : dim)
            l.text("\(c?.cls.info.short ?? "") \(a.level)", x + w - 6, cy + 11, 10, dim, .right, width: 80)
            cy += 15
            l.bar(x + 5, cy, w - 10, 11, a.alive ? share : 0, a.alive ? green : rgb(0x8E8E93), label: "\(Int(a.alive ? a.hp : 0)) / \(Int(a.effMaxHP))")
            cy += 13
            if a.maxMana > 0 { l.bar(x + 5, cy, w - 10, 10, a.mana / a.maxMana, blue, label: "\(Int(a.mana)) / \(Int(a.maxMana))"); cy += 12 }
            // Each pet, charmed or summoned, on a bar of its own beneath its owner.
            for p in pets {
                l.text(p.name, x + 8, cy + 8, 8, dim, clip: 56)
                l.bar(x + 66, cy, w - 71, 9, p.hp / max(1, p.effMaxHP), Color(r: 0.55, g: 0.8, b: 0.3, a: 1))
                cy += 11
            }
            if xp, let c = c {
                l.bar(x + 5, cy, w - 10, 3, c.xp / c.xpToNext, purple); cy += 5
                if xpWords { l.text("\(Int(c.xp)) / \(Int(c.xpToNext)) xp, \(Int(max(0, c.xpToNext - c.xp))) to level \(c.level + 1)", x + 5, cy + 9, 9, Color(r: 0.8, g: 0.6, b: 1, a: 1)); cy += 11 }
            }
            // A cast shows as a bar filling toward the moment it lands; anything else as a word.
            if a.alive, let cast = a.cast, cast.done > cast.start, !sim.isSong(a, cast.ability) {
                l.bar(x + 5, cy, w - 10, 11, (sim.time - cast.start) / (cast.done - cast.start), Color(r: 0.3, g: 0.75, b: 0.95, a: 1), label: cast.ability.name)
            } else { l.text(line(a), x + 5, cy + 10, 9, a.alive ? cyan : red) }
            cy += 14
            badges(ms, x + 5, cy)
            let id = a.id
            hits.append((x, y, w, h, { [unowned self] in self.armed = nil; self.sim.enqueue(.control(id)) }))
            y += h + 3
        }
    }

    func conOf(_ t: Actor, _ ctrl: Actor?) -> Con? {
        guard sim.team(t) == .enemy, let me = ctrl ?? sim.mainAssist else { return nil }
        return Con(diff: t.level - me.level)
    }

    func targetFrame(_ ctrl: Actor?) {
        let l = hud
        if let t = sim.actor(ctrl?.target) ?? sim.assist, t.alive {
            let con = conOf(t, ctrl), tint = con.map { conColor($0) } ?? grey(1)
            let casting = t.cast.map { $0.done > $0.start } ?? false
            let ms = marks(t)
            let w = 300.0
            let x = (size.x - w) / 2, h: Double = 8 + 16 + 12 + (casting ? 15 : 0) + (con != nil ? 13 : 0) + (ms.isEmpty ? 0 : badgeRows(ms.count) + 2) + 6
            l.plaque(x, 10, w, h)
            var y = 18.0
            var name = "\(t.name)   level \(t.level)"
            if t.ai == .fleeing { name += "   FLEEING" } else if sim.isEnemyMob(t) && t.ai == .idle { name += "   (unaware)" }
            l.text(name, size.x / 2, y + 12, 13, tint, .center, width: w - 12)
            y += 16
            l.bar(x + 8, y, w - 16, 10, t.hp / max(1, t.effMaxHP), sim.team(t) == .party ? green : red)
            y += 12
            // What it is casting, as a bar filling toward the moment it lands: the thing to interrupt.
            if let c = t.cast, casting { l.bar(x + 8, y + 1, w - 16, 13, (sim.time - c.start) / (c.done - c.start), orange, label: c.ability.name); y += 15 }
            if let c = con { l.text(c.phrase, size.x / 2, y + 10, 10, tint, .center, width: w - 12); y += 13 }
            // What is on it, one badge each; the mouse over a badge gives its name and time left.
            let per = min(ms.count, Battle.badgesPerRow)
            badges(ms, x + (w - Double(per) * 17 + 2) / 2, y + 2)
        } else if let c = ctrl, c.alive {
            // Nothing targeted: say how to get a target, right where the target would be.
            let w = 380.0, x = (size.x - w) / 2
            l.plaque(x, 10, w, 26)
            l.text("No target:  T nearest,  Y cycle,  U friends,  or click a monster", size.x / 2, 27, 11, grey(1, 0.85), .center, width: w)
        }
    }

    func abilityBar(_ ctrl: Actor?) {
        guard let a = ctrl, a.alive else { return }
        let l = hud
        let ids = Array(a.bar.prefix(10))
        let total = 60 + Double(ids.count) * 78
        var x = max(200, (size.x - total) / 2)
        let y = size.y - 62
        l.plaque(x, y, 56, 52, a.autoAttack ? red : grey(1, 0.3), a.autoAttack ? 2 : 1)
        l.text("A", x + 28, y + 12, 9, dim, .center, width: 56)
        l.text("Attack", x + 28, y + 28, 10, grey(1), .center, width: 56)
        l.text(a.autoAttack ? "ON" : "off", x + 28, y + 43, 9, a.autoAttack ? red : dim, .center, width: 56)
        let me = a.id
        hits.append((x, y, 56, 52, { [unowned self] in self.sim.enqueue(.autoAttack(me)) }))
        x += 60
        for (i, id) in ids.enumerated() {
            guard let ab = Abilities.all[id] else { continue }
            let cd = sim.cooldownLeft(a, ab), cost = sim.cost(a, ab)
            let shots = id == "shoot" || (id == "aimedshot" && a.rdmg > 0) ? a.ammo : nil
            let ok = cd <= 0 && a.mana >= cost && !(id == "shoot" && a.ammo <= 0) && (sim.isSong(a, ab) || (sim.recovery(a) == nil && a.cast == nil))
            let pending = armed == id || a.queued?.ability == id
            let short = cost > 0 && a.mana < cost
            let fade = ok ? 1 : 0.6
            l.plaque(x, y, 74, 52, pending ? green : short ? blue.faded(0.8) : grey(1, ok ? 0.5 : 0.15), pending ? 2 : 1)
            var top = "\((i + 1) % 10)"
            if a.character?.autoUse?.contains(id) ?? false { top += " AUTO" }
            if a.character?.scriptOff?.contains(id) ?? false { top += " OFF" }
            if sim.castLevel(a, ab) < a.level { top += " as L\(sim.castLevel(a, ab))" }
            l.text(top, x + 37, y + 12, 9, dim.faded(fade), .center, width: 72)
            l.text(ab.name, x + 37, y + 28, 10, grey(1, fade), .center, width: 72)
            let under = armed == id ? "click target" : a.queued?.ability == id ? "moving..." : cd > 0 ? "\(Int(cd.rounded(.up)))s"
                : shots.map { $0 > 0 ? "\($0) left" : "none left" } ?? (cost > 0 ? "\(Int(cost))" : "")
            l.text(under, x + 37, y + 43, 9, (pending ? green : cd > 0 ? orange : shots == 0 ? red : rgb(0x6FA8FF)).faded(fade), .center, width: 72)
            // Cooling down: a shade over the button that drains away as it comes ready.
            if cd > 0 && ab.cd > 0 { let s = 52 * min(1, cd / ab.cd); l.box(x, y + 52 - s, 74, s, grey(0, 0.55)) }
            // Not enough mana: a blue line along the bottom, as long as the share you have.
            if short { l.box(x, y + 49, 74 * max(0, a.mana / cost), 3, blue) }
            hits.append((x, y, 74, 52, { [unowned self] in self.cast(i) }))
            x += 78
        }
    }
}
