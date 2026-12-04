import Foundation
import GameCore
import SwiftGodot

extension Battle {
    static let keys: [(String, String)] = [
        ("T / F8", "target the nearest monster"),
        ("Y / Tab", "cycle through nearby monsters"),
        ("U", "cycle through friends (for heals and buffs)"),
        ("Z", "in a fight: everyone runs for the zone line (again to stand and fight)"),
        ("Zone line", "out of a fight: walk onto it to leave with what you have"),
        ("E", "use the nearest lever, chest, inscription or person (or click it)"),
        ("Click", "target a monster, or drive a party member"),
        ("Shift-click", "target a party member"),
        ("Arrows", "walk (or right-click the ground)"),
        ("A", "auto-attack on / off"),
        ("1-9", "abilities; with none targeted, then click a monster"),
        ("Right-click", "a bar button: auto-repeat, keep up, cast as a lower level"),
        ("Right-click", "a party frame: how much of their script runs, mana kept back"),
        ("Shift 1-9", "auto-repeat that ability"),
        (",", "sit to recover (monsters go for sitters)"),
        ("D", "duck: breaks your cast, no spells while down"),
        ("X  S", "stand up, stop"),
        ("H  F", "camp here, party follows"),
        ("G", "everyone on my target"),
        ("[ ]  R", "switch character, release to scripts"),
        ("Cmd/Ctrl 1-0", "drive that party member, in party-list order"),
        ("Space  - =", "pause, speed"),
        ("J", "journal: quests, and everything you have read"),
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

    /// Everything on someone, one mark per spell: what helps first, then what harms.
    func marks(_ t: Actor) -> [Mark] {
        var order: [String] = [], by: [String: Mark] = [:]
        for e in t.effects where e.until > sim.time {
            let name = Abilities.all[e.ability]?.name ?? e.kind.short
            let bad = Battle.harmful.contains(e.kind) && e.src != t.id
            let left = e.until - sim.time
            let caster = e.src == t.id ? "\(t.name) (self)" : sim.actor(e.src)?.name
            if var m = by[name] {
                m.left = max(m.left, left); m.bad = m.bad || bad
                if let c = caster, !m.casters.contains(c) { m.casters.append(c) }
                if (EffectArt.rank.firstIndex(of: e.kind) ?? 99) < (EffectArt.rank.firstIndex(of: m.kind) ?? 99) { m.kind = e.kind }
                by[name] = m
            } else {
                order.append(name)
                by[name] = Mark(name: name, ability: e.ability, kind: e.kind, left: left, bad: bad, casters: caster.map { [$0] } ?? [])
            }
        }
        let all = order.compactMap { by[$0] }
        return all.filter { !$0.bad } + all.filter { $0.bad }
    }

    /// How tall `n` tiles stand when laid `per` to a row, each dot `px` across, with the time left under each.
    func tileRows(_ n: Int, per: Int, px: Double) -> Double { n == 0 ? 0 : Double((n + per - 1) / per) * (11 * px + 4 + 12) }

    /// A row of tiles, one per spell: its picture on a dark tile edged green if it helps and red if it
    /// harms, with the time left beneath, orange in its last ten seconds. The tile under the mouse is
    /// remembered, so its name, what it does and who cast it can be written beside the pointer.
    func tiles(_ ms: [Mark], _ x: Double, _ y: Double, per: Int, px: Double) {
        let l = hud
        let side = 11 * px + 4, pitch = side + 3
        for (i, m) in ms.enumerated() {
            let bx = x + Double(i % per) * pitch, by = y + Double(i / per) * (side + 12)
            let look = EffectArt.look(m.ability, m.kind)
            l.box(bx, by, side, side, grey(0, 0.6))
            l.edge(bx, by, side, side, m.bad ? Color(r: 1, g: 0.4, b: 0.35, a: 0.85) : Color(r: 0.45, g: 0.85, b: 0.5, a: 0.7))
            l.picture(look.0, bx + 2, by + 2, px, rgb(look.1))
            l.text(span(m.left), bx + side / 2, by + side + 9, 8, m.left < 10 ? orange : grey(1, 0.8), .center, width: pitch + 6)
            if mouse.x >= bx && mouse.x < bx + pitch && mouse.y >= by && mouse.y < by + side + 12 {
                // The spell's name and time left, then what it does in the words of its own description, then who cast it.
                var rows = ["\(m.name)   \(span(m.left)) left"]
                if let d = Abilities.all[m.ability]?.desc, !d.isEmpty { rows.append(d) }
                if let last = m.casters.last { rows.append("Cast by " + (m.casters.count == 1 ? last : m.casters.dropLast().joined(separator: ", ") + " and " + last)) }
                tip = (rows, bx, by + side + 13)
            }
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
        paneRects = []
        dragging()
        if let v = tex["vignette"] { l.drawTextureRect(texture: v, rect: R(0, 0, size.x, size.y), tile: false) }
        let ctrl = sim.actor(sim.controlled)
        partyFrames(ctrl)
        targetFrame(ctrl)
        abilityBar(ctrl)

        // The last things that happened, oldest at the top. A long line (a field book note) wraps; none is cut short.
        if let f = uiFont {
            let lw = min(760, size.x - 24)
            let lines = sim.log.suffix(8).map { ($0, Double(f.getMultilineStringSize(text: $0, alignment: .left, width: lw, fontSize: 10).y)) }
            let o = off("log")
            let tall = lines.reduce(0) { $0 + $1.1 }
            var y = size.y - 80 - tall + o.y
            pane("log", "What happened", 12 + o.x, y, lw, max(tall, 30))
            for (words, lh) in lines {
                l.drawMultilineStringOutline(font: f, pos: V(12 + o.x, y + 10), text: words, alignment: .left, width: lw, fontSize: 10, size: 3, modulate: grey(0, 0.85))
                l.drawMultilineString(font: f, pos: V(12 + o.x, y + 10), text: words, alignment: .left, width: lw, fontSize: 10, modulate: logColor(words))
                y += lh
            }
        }

        // Top right: the controls, every one a button, and the way to the list of keys.
        let o = off("info")
        let w = 316.0, x = size.x - w - 10 + o.x, top = 10 + o.y
        let ih = controls(x, top, w)
        if showKeys {
            let kt = top + ih + 6
            l.plaque(x - 144, kt, w + 144, Double(Battle.keys.count) * 14 + 10)
            for (i, k) in Battle.keys.enumerated() {
                l.text(k.0, x - 144 + 92, kt + 17 + Double(i) * 14, 10, yellow, .right, width: 86)
                l.text(k.1, x - 144 + 100, kt + 17 + Double(i) * 14, 10, grey(1, 0.85))
            }
        }
        atZoneLine()
        paintMenus(ctrl)
        paintTip()
        if let t = ticker { l.text(t.text, size.x / 2, 120, 13, rgb(0xFFD24A), .center, outline: true, width: 900) }

        questTracker(x, top + ih + 6, w)
        paintArranging()
        paintStory()
        paintEnd()
        paintTip()
    }

    /// The words beside the pointer, if anything under it set some this frame. Drawn once.
    func paintTip() {
        let l = hud
        if let (rows, tx, ty) = tip {
            let tw = rows.map { Double(uiFont?.getStringSize(text: $0, alignment: .left, width: -1, fontSize: 11).x ?? 120) }.max()! + 14
            let px = max(4, min(tx, size.x - tw - 4)), th = Double(rows.count) * 15 + 6
            let ty = max(4, min(ty, size.y - th - 4))
            l.plaque(px, ty, tw, th, grey(1, 0.5))
            l.box(px + 1, ty + 1, tw - 2, th - 2, rgb(0x0C0C0C))
            for (i, r) in rows.enumerated() { l.text(r, px + 7, ty + 14 + Double(i) * 15, 11, i == 0 ? grey(1) : dim, clip: tw - 8) }
        }
        tip = nil
    }

    /// One button of the controls: lit when it is the thing in force, brighter under the mouse.
    func control(_ words: String, _ x: Double, _ y: Double, _ w: Double, lit: Bool = false, tint: Color? = nil, tip words2: [String] = [], _ act: @escaping () -> Void) {
        let l = hud, h = 22.0
        let hot = mouse.x >= x && mouse.x < x + w && mouse.y >= y && mouse.y < y + h
        l.box(x, y, w, h, lit ? rgb(0x3478F6, hot ? 0.75 : 0.55) : grey(1, hot ? 0.22 : 0.11))
        l.edge(x, y, w, h, grey(1, lit ? 0.5 : 0.22))
        l.text(words, x + w / 2, y + 15, 11, tint ?? grey(1, 0.95), .center, width: w - 4, clip: w - 4)
        hits.append((x, y, w, h, act))
        if hot, !words2.isEmpty { tip = (words2, x, y + h + 4) }
    }

    /// The controls pane, as in the Mac game: pause and speed, follow and camp, when the group
    /// attacks, the switches, and the way out of the zone. Returns how tall it came out.
    func controls(_ x: Double, _ top: Double, _ w: Double) -> Double {
        let l = hud, pad = 8.0, gap = 4.0, inner = w - pad * 2
        let aim = sim.won ? "\(sim.scenario.objectiveName) is dead: leave when ready" : "Objective: slay \(sim.scenario.objectiveName)"
        let rows = controlsFolded ? 0.0 : 6.0
        let h = 26 + rows * 26 + 22
        l.plaque(x, top, w, h)
        l.box(x + 1, top + 1, w - 2, h - 2, grey(0, 0.35))
        pane("info", "Controls", x, top, w, h)
        hits.append((x, top, w, h, {}))                 // a click on the pane is not a click on the ground under it
        l.text("CONTROLS", x + pad, top + 17, 10, dim)
        if paused { l.text("PAUSED", x + 84, top + 17, 10, yellow) }
        control(controlsFolded ? "▸" : "▾", x + w - pad - 24, top + 4, 24, tip: [controlsFolded ? "Show the controls" : "Fold the controls away"]) { [unowned self] in self.controlsFolded.toggle() }
        var y = top + 30
        if !controlsFolded {
            func row(_ cells: [(String, Bool, Color?, [String], () -> Void)]) {
                let cw = (inner - gap * Double(cells.count - 1)) / Double(cells.count)
                for (i, c) in cells.enumerated() { control(c.0, x + pad + Double(i) * (cw + gap), y, cw, lit: c.1, tint: c.2, tip: c.3, c.4) }
                y += 26
            }
            // Pause, and how fast the game runs.
            let pw = 96.0
            control(paused ? "▶ Resume" : "❚❚ Pause (Space)", x + pad, y, pw, lit: paused, tip: ["Space", "Stops the game where it is, or lets it run again"]) { [unowned self] in self.paused.toggle() }
            let speeds: [(String, Double)] = [("½×", 0.5), ("1×", 1), ("2×", 2), ("4×", 4)]
            let sw = (inner - pw - gap * 4) / 4
            for (i, s) in speeds.enumerated() {
                control(s.0, x + pad + pw + gap + Double(i) * (sw + gap), y, sw, lit: speed == s.1, tip: ["- slower, = faster", "How fast the game runs"]) { [unowned self] in self.speed = s.1 }
            }
            y += 26
            row([("Follow (F)", sim.mode == .follow, nil, ["F", "The party walks with whoever you play"], { [unowned self] in self.sim.enqueue(.mode(.follow)) }),
                 ("Camp here (H)", sim.mode == .hold, nil, ["H", "The party stays here; you go and bring monsters back"], { [unowned self] in self.sim.enqueue(.mode(.hold)) }),
                 (sim.controlled == nil ? "All scripted" : "Release (R)", false, nil, ["R", "Hands whoever you play back to their script"], { [unowned self] in self.sim.enqueue(.control(nil)) })])
            // When the rest of the group joins a fight: a click moves to the next of the three.
            let rules: [(EngageRule, String)] = [(.auto, sim.mode == .hold ? "automatic: what reaches camp" : "automatic: when I attack"),
                                                 (.withMe, "as soon as I attack"), (.onCall, "only on my call (G)")]
            let ri = rules.firstIndex { $0.0 == sim.engageRule } ?? 0
            control("Group attacks \(rules[ri].1)  ▸", x + pad, y, inner, tip: ["Click for the next rule; G calls the group onto your target", "When the rest of the group joins a fight you start", "They still defend themselves if something turns on them"]) { [unowned self] in self.sim.enqueue(.engage(rules[(ri + 1) % rules.count].0)) }
            y += 26
            row([(showKeys ? "Hide keys (/)" : "Keys (/)", showKeys, nil, ["/", "The list of every key"], { [unowned self] in self.showKeys.toggle() }),
                 (muted ? "Sound off (M)" : "Sound on (M)", false, nil, ["M", "Voices and music on or off"], { [unowned self] in self.muted.toggle() }),
                 (Simulation.fogOfWar ? "Fog of war on" : "Fog of war off", false, nil, ["No key", "On: you see only what someone in the party can see"], { [unowned self] in Simulation.fogOfWar.toggle(); self.fogTex = nil })])
            row([(Simulation.hintsOn ? "Field book on" : "Field book off", false, nil, ["No key", "Notes from the people of Fordwatch on what is in front of you"], { Simulation.hintsOn.toggle() }),
                 ("Journal (J)", false, nil, ["J", "Quests, and everything you have read"], { [unowned self] in self.closeMenus(); self.journal = true; self.storyScroll = 0 }),
                 ("Arrange panes", arranging, nil, ["No key", "Drag every pane to where you want it; it is remembered"], { [unowned self] in self.closeMenus(); self.arranging = true })])
            // The way out: walked out of when nothing is after the party, run for when something is.
            if sim.running {
                row([("Stand and fight (Z)", false, orange, ["Z", "Stop running. Whoever is over the zone line stays out"], { [unowned self] in self.sim.enqueue(.run(false)) })])
            } else if sim.partyInCombat {
                row([("Run for the zone line (Z)", false, orange, ["Z", "Everyone runs for the white posts; each who gets there is out and safe"], { [unowned self] in self.sim.enqueue(.run(true)) })])
            } else {
                row([(sim.won ? "Leave zone ★" : "Leave zone", false, sim.won ? yellow : nil, ["Or walk onto the zone line", sim.won ? "The zone is won. Leave whenever you are ready" : "Walk out with what you have"], { [unowned self] in self.leaveZone() })])
            }
        }
        l.text(aim, x + pad, y + 12, 11, yellow, clip: inner)
        return h
    }

    /// Whether the party may simply walk out: the run is still going, no card is up and nothing is after them.
    var mayLeave: Bool { sim.outcome == nil && summary == nil && !victory && !sim.partyInCombat && !sim.running }

    /// Walks out with what the party has. In a fight the way out is the run for the zone line.
    func leaveZone() {
        guard mayLeave else { return }
        closeMenus()
        finish()
    }

    /// Whoever is being played is standing on the zone line with nothing after them.
    var onZoneLine: Bool {
        guard mayLeave, let a = controlled, a.alive else { return false }
        return a.pos.dist(sim.exit) <= Simulation.lineReach
    }

    /// Out of a fight, walking onto the zone line leaves the zone at once (Barry, 4 December 2026).
    /// It only counts once whoever is played has been away from the line, so a party that starts
    /// beside it is not sent straight home.
    func atZoneLine() {
        guard let a = controlled, a.alive else { return }
        if a.pos.dist(sim.exit) > Simulation.lineReach * 2.5 { lineArmed = true }
        if lineArmed, onZoneLine, !storyOpen { lineArmed = false; leaveZone() }
    }

    func partyFrames(_ ctrl: Actor?) {
        let l = hud
        let chars = sim.characters
        let o = off("party")
        var y = 10.0 + o.y
        let x = 10.0 + o.x, w = 180.0
        partyRects = []
        for a in chars {
            let pets = sim.pets(of: a)
            let c = a.character
            let xp = c.map { $0.level < GameCore.Character.levelCap } ?? false
            let xpWords = xp && (a.id == sim.controlled || chars.count <= 6)
            let ms = a.alive ? marks(a) : []
            let h = 5 + 15 + 13 + (a.maxMana > 0 ? 12 : 0) + Double(pets.count) * 11 + (xp ? 5 : 0) + (xpWords ? 11 : 0) + 13 + tileRows(ms.count, per: 7, px: 1.5) + 4
            let mine = a.id == sim.controlled
            l.plaque(x, y, w, h, mine ? grey(1) : rgb(0x8A6A3A), mine ? 1.5 : 1)
            // In danger: the whole frame reddens, more the closer to death.
            let share = a.hp / max(1, a.effMaxHP)
            if a.alive && share < 0.35 { l.box(x, y, w, h, Color(r: 1, g: 0, b: 0, a: Float(0.28 - 0.5 * share))) }
            var cy = y + 5
            l.drawCircle(position: V(x + 10, cy + 7), radius: 4, color: rgb(a.color))
            l.text(a.name, x + 18, cy + 11, 11, a.alive ? grey(1) : dim, clip: 84)
            // How much of the script runs when nobody is driving them, when it is not all of it.
            let tag = (a.grouped ? "" : "helper ") + (sim.tactics(a) == .full ? "" : sim.tactics(a) == .support ? "support" : "manual")
            l.text(tag, x + w - 46, cy + 10, 8, a.grouped ? yellow : green, .right, width: 90)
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
            tiles(ms, x + 5, cy, per: 7, px: 1.5)
            let id = a.id
            hits.append((x, y, w, h, { [unowned self] in self.armed = nil; self.sim.enqueue(.control(id)) }))
            partyRects.append((x, y, w, h, id))
            y += h + 3
        }
        pane("party", "Party", x, 10 + o.y, w, y - 10 - o.y)
    }

    func conOf(_ t: Actor, _ ctrl: Actor?) -> Con? {
        guard sim.team(t) == .enemy, let me = ctrl ?? sim.mainAssist else { return nil }
        return Con(diff: t.level - me.level)
    }

    /// What a monster is, as groups of tiles under a word each: what marks it barely, what it is weak to,
    /// what cannot be done to it, and whether it mends. A red bar across a tile means "this does not work here".
    func traits(_ tm: MobTemplate) -> [(label: String, tiles: [(pic: String, tint: UInt32, struck: Bool, says: String)])] {
        var out: [(label: String, tiles: [(pic: String, tint: UInt32, struck: Bool, says: String)])] = []
        var resists: [(pic: String, tint: UInt32, struck: Bool, says: String)] = []
        if tm.weapon < 0.75 { resists.append(("hammer", 0xC8D0D8, true, "Weapons barely mark it")) }
        if tm.magic < 0.75 { resists.append(("wand", 0xC0A0FF, true, "Spells slide off it")) }
        for e in Element.allCases where (tm.resist[e] ?? 0) >= 0.2 { let k = EffectArt.element(e); resists.append((k.0, k.1, true, "Shrugs off \(e.label)")) }
        if !resists.isEmpty { out.append(("RESISTS", resists)) }
        let weak = Element.allCases.filter { (tm.resist[$0] ?? 0) < 0 }.map { e -> (pic: String, tint: UInt32, struck: Bool, says: String) in
            let k = EffectArt.element(e); return (k.0, k.1, false, "Weak to \(e.label)")
        }
        if !weak.isEmpty { out.append(("WEAK TO", weak)) }
        let names: [(StatusKind, String)] = [(.mez, "mesmerized"), (.slow, "slowed"), (.root, "rooted"), (.snare, "snared"), (.stun, "stunned"), (.fear, "frightened"), (.charm, "charmed")]
        let immune = names.filter { tm.immune.contains($0.0) }.map { (pic: $0.0.rawValue, tint: EffectArt.tint($0.0), struck: true, says: "Cannot be \($0.1)") }
        if !immune.isEmpty { out.append(("CANNOT BE", immune)) }
        if tm.mend > 0 { out.append(("MENDS", [("regen", 0x66E088, false, "Closes its own wounds: hurt it faster than it mends")])) }
        return out
    }

    func targetFrame(_ ctrl: Actor?) {
        let l = hud
        let o = off("target")
        if let t = sim.actor(ctrl?.target) ?? sim.assist, t.alive {
            let con = conOf(t, ctrl), tint = con.map { conColor($0) } ?? grey(1)
            let casting = t.cast.map { $0.done > $0.start } ?? false
            let ms = marks(t)
            let groups = sim.team(t) != .party ? (t.tmpl.map { traits($0) } ?? []) : []
            let w = 300.0
            let x = (size.x - w) / 2 + o.x, h: Double = 8 + 16 + 12 + (casting ? 15 : 0) + (con != nil ? 13 : 0) + (groups.isEmpty ? 0 : 24) + (ms.isEmpty ? 0 : tileRows(ms.count, per: 9, px: 2) + 2) + 6
            l.plaque(x, 10 + o.y, w, h)
            pane("target", "Target", x, 10 + o.y, w, h)
            var y = 18.0 + o.y
            let name = "\(t.name)   level \(t.level)"
            l.text(name, x + w / 2, y + 12, 13, tint, .center, width: w - 70)
            if let c = con {
                // How hard it is against whoever you are driving, as six steps filled to its consider colour.
                let n = Con.allCases.firstIndex(of: c)! + 1
                for i in 0..<6 { let bh = 4 + Double(i) * 1.6; l.box(x + 9 + Double(i) * 7, y + 13 - bh, 5, bh, i < n ? tint : grey(1, 0.14)) }
                if mouse.x >= x + 6 && mouse.x < x + 54 && mouse.y >= y - 2 && mouse.y < y + 16 { tip = ([c.phrase], x + 6, y + 18) }
            }
            if t.ai == .fleeing || (sim.isEnemyMob(t) && t.ai == .idle) {
                let flee = t.ai == .fleeing
                l.picture(flee ? "run" : "eye", x + w - 22, y + 2, 1, flee ? orange : grey(1, 0.6))
                if !flee { l.drawLine(from: V(x + w - 23, y + 13), to: V(x + w - 10, y + 2), color: grey(1, 0.6), width: 1.5) }
                if mouse.x >= x + w - 26 && mouse.x < x + w - 6 && mouse.y >= y - 2 && mouse.y < y + 16 {
                    tip = ([flee ? "Running for help: it will bring friends back" : "Unaware of you"], x + w - 180, y + 18)
                }
            }
            y += 16
            l.bar(x + 8, y, w - 16, 10, t.hp / max(1, t.effMaxHP), sim.team(t) == .party ? green : red)
            y += 12
            // What it is casting, as a bar filling toward the moment it lands: the thing to interrupt.
            if let c = t.cast, casting { l.bar(x + 8, y + 1, w - 16, 13, (sim.time - c.start) / (c.done - c.start), orange, label: c.ability.name); y += 15 }
            if let c = con { l.text(c.phrase, x + w / 2, y + 10, 10, tint, .center, width: w - 12); y += 13 }
            if !groups.isEmpty, let f = uiFont {
                let lw = groups.map { Double(f.getStringSize(text: $0.label, alignment: .left, width: -1, fontSize: 8).x) + 4 }
                let total = zip(groups, lw).reduce(0) { $0 + $1.1 + Double($1.0.tiles.count) * 22 } + Double(groups.count - 1) * 8
                var tx = x + (w - total) / 2
                for (g, labelW) in zip(groups, lw) {
                    l.text(g.label, tx, y + 16, 8, grey(1, 0.55)); tx += labelW
                    for tl in g.tiles {
                        l.box(tx, y + 3, 20, 20, grey(0, 0.6))
                        l.edge(tx, y + 3, 20, 20, g.label == "WEAK TO" ? yellow.faded(0.9) : g.label == "MENDS" ? green.faded(0.8) : grey(1, 0.25))
                        l.picture(tl.pic, tx + 1.75, y + 4.75, 1.5, rgb(tl.tint).faded(tl.struck ? 0.75 : 1))
                        if tl.struck { l.drawLine(from: V(tx + 1, y + 22), to: V(tx + 19, y + 4), color: Color(r: 1, g: 0.3, b: 0.25, a: 1), width: 2) }
                        if mouse.x >= tx && mouse.x < tx + 22 && mouse.y >= y + 3 && mouse.y < y + 24 { tip = ([tl.says], tx, y + 26) }
                        tx += 22
                    }
                    tx += 8
                }
                y += 24
            }
            // What is on it, one tile each; the mouse over a tile says what it is.
            let per = min(ms.count, 9)
            tiles(ms, x + (w - Double(per) * 29 + 3) / 2, y + 3, per: 9, px: 2)
        } else if let c = ctrl, c.alive {
            // Nothing targeted: say how to get a target, right where the target would be.
            let w = 380.0, x = (size.x - w) / 2 + o.x
            l.plaque(x, 10 + o.y, w, 26)
            pane("target", "Target", x, 10 + o.y, w, 26)
            l.text("No target:  T nearest,  Y cycle,  U friends,  or click a monster", x + w / 2, 27 + o.y, 11, grey(1, 0.85), .center, width: w)
        }
    }

    func abilityBar(_ ctrl: Actor?) {
        barRects = []
        guard let a = ctrl, a.alive else { return }
        let l = hud
        let ids = Array(a.bar.prefix(10))
        let total = 60 + 96 + Double(ids.count) * 78
        let o = off("bar")
        var x = max(200, (size.x - total) / 2) + o.x
        let y = size.y - 62 + o.y
        pane("bar", "Abilities", x, y, total - 4, 52)
        l.plaque(x, y, 56, 52, a.autoAttack ? red : grey(1, 0.3), a.autoAttack ? 2 : 1)
        l.text("A", x + 28, y + 12, 9, dim, .center, width: 56)
        l.text("Attack", x + 28, y + 28, 10, grey(1), .center, width: 56)
        l.text(a.autoAttack ? "ON" : "off", x + 28, y + 43, 9, a.autoAttack ? red : dim, .center, width: 56)
        let me = a.id
        hits.append((x, y, 56, 52, { [unowned self] in self.sim.enqueue(.autoAttack(me)) }))
        x += 60
        spellButton(a, x, y)
        x += 96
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
            if a.character?.scriptBackup?.contains(id) ?? false { top += " 2ND" }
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
            barRects.append((x, y, 74, 52, id))
            x += 78
        }
    }

    // MARK: Moving the panes

    /// How far this pane has been dragged from its own place, kept so that none of it leaves the window.
    func off(_ name: String) -> Vec2 {
        guard var o = paneOff[name] else { return .zero }
        if let r = paneRects.first(where: { $0.name == name }) ?? lastRects[name] {
            // r is where it was drawn with the offset it had then: work back to its own place, and hold it in.
            let hx = r.x - (lastOff[name]?.x ?? 0), hy = r.y - (lastOff[name]?.y ?? 0)
            o.x = max(-hx, min(o.x, size.x - hx - r.w)); o.y = max(-hy, min(o.y, size.y - hy - r.h))
        }
        lastOff[name] = o
        return o
    }

    /// Notes where a pane was drawn, so it can be picked up while arranging.
    func pane(_ name: String, _ title: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        paneRects.append((name, title, x, y, w, h))
        lastRects[name] = (name, title, x, y, w, h)
    }

    /// While a pane is held: it follows the mouse until the button comes up, and then where it was left is kept.
    func dragging() {
        guard let d = dragPane else { return }
        if Input.isMouseButtonPressed(button: .left) {
            paneOff[d.name] = Vec2(d.off.x + mouse.x - d.mouse.x, d.off.y + mouse.y - d.mouse.y)
        } else { dragPane = nil; keepPanes() }
    }

    func keepPanes() {
        guard let g = guild else { return }
        g.settings.panes = paneOff.isEmpty ? nil : paneOff.mapValues { [$0.x, $0.y] }
        g.keepSettings()
    }

    /// Arranging: every pane is a handle to drag, and nothing else on the screen takes a click.
    func paintArranging() {
        guard arranging else { return }
        let l = hud
        hits.append((0, 0, size.x, size.y, {}))
        for r in paneRects {
            let w = max(r.w, 150), h = max(r.h, 44)
            l.box(r.x, r.y, w, h, yellow.faded(0.16)); l.edge(r.x, r.y, w, h, yellow, 1.5)
            let moved = paneOff[r.name] != nil
            l.box(r.x + w / 2 - 62, r.y + h / 2 - 17, 124, moved ? 48 : 34, grey(0, 0.75))
            l.text(r.title, r.x + w / 2, r.y + h / 2 - 3, 11, grey(1), .center, width: 120)
            l.text("drag to move", r.x + w / 2, r.y + h / 2 + 11, 9, dim, .center, width: 120)
            let name = r.name
            hits.append((r.x, r.y, w, h, { [unowned self] in self.dragPane = (name, self.mouse, self.paneOff[name] ?? .zero) }))
            if moved {
                l.text("put back", r.x + w / 2, r.y + h / 2 + 25, 9, yellow, .center, width: 120)
                hits.append((r.x + w / 2 - 40, r.y + h / 2 + 14, 80, 15, { [unowned self] in self.paneOff[name] = nil; self.keepPanes() }))
            }
        }
        let bw = 300.0, bx = (size.x - bw) / 2, by = size.y / 2 - 20
        l.plaque(bx, by, bw, 40)
        l.text("Arranging panes: drag any of them", bx + 12, by + 25, 11, grey(1))
        let hot = mouse.x >= bx + bw - 70 && mouse.x < bx + bw - 8 && mouse.y >= by + 8 && mouse.y < by + 32
        l.box(bx + bw - 70, by + 8, 62, 24, Color(r: 0.62, g: 0.45, b: 0.12, a: hot ? 1 : 0.88)); l.text("Done", bx + bw - 39, by + 25, 11, grey(1), .center, width: 62)
        hits.append((bx + bw - 70, by + 8, 62, 24, { [unowned self] in self.arranging = false }))
    }
}
