import GameCore
import SwiftUI

struct BattleView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            if let scene = model.scene { SceneView(scene: scene).ignoresSafeArea() }
            if let sim = model.sim {
                HUD(sim: sim, tick: model.battleTick)
            }
            if let sim = model.sim, model.summary == nil {
                if let id = sim.hint, let h = Story.hint[id], model.hints, model.hintClosed != id {
                    FieldNote(hint: h).padding(.top, 86).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                VStack(spacing: 6) { ForEach(model.found.filter { $0.kind == .questItem }.suffix(3)) { FoundBanner(found: $0) } }
                    .padding(.top, 120).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .animation(.easeOut(duration: 0.2), value: model.found.count)
                if let t = model.ticker { SpeechTicker(talk: t).padding(.top, 58).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top) }
                if model.storyOpen { Color.black.opacity(0.45).ignoresSafeArea() }
                if let n = model.note { StoryCard(tall: n.id.hasPrefix("song.") ? 700 : 520) { NoteView(note: n) } }
                else if model.journal {
                    StoryCard(width: 480) {
                        VStack(alignment: .leading) {
                            Text("Journal").font(.title3).bold()
                            JournalView()
                            Button("Close (J)") { model.journal = false }
                        }
                    }
                } else if let t = model.talk { StoryCard { DialogueView(talk: t).id(t.id) } }
            }
            if let s = model.summary {
                SummaryView(s: s)
                // A first death that ended the run: the page about dying stays up over the card.
                if let id = model.sim?.hint, let h = Story.hint[id], case .death = h.when, model.hints, model.hintClosed != id {
                    FieldNote(hint: h).padding(.top, 86).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            else if model.victory, let sim = model.sim { VictoryView(sim: sim) }
        }
    }
}

/// A quest item in hand: gold-edged, in the middle of the screen, gone by itself or at a click.
struct FoundBanner: View {
    @EnvironmentObject var model: AppModel
    let found: Found
    var body: some View {
        Button { model.found.removeAll { $0.id == found.id } } label: {
            HStack(spacing: 10) {
                Image(systemName: "shippingbox.fill").font(.title2).foregroundColor(.yellow)
                VStack(alignment: .leading, spacing: 1) {
                    Text("QUEST ITEM").font(.caption2).bold().foregroundColor(.yellow.opacity(0.8))
                    Text(found.title).font(.headline)
                    Text(found.detail).font(.caption).foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Color(red: 0.16, green: 0.13, blue: 0.05).opacity(0.95))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.yellow.opacity(0.8), lineWidth: 1.5))
            .cornerRadius(8).shadow(color: .yellow.opacity(0.35), radius: 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }
}

/// The objective is dead and nothing is left fighting: leave with what you have, or stay and carry on.
struct VictoryView: View {
    @EnvironmentObject var model: AppModel
    let sim: Simulation
    var body: some View {
        VStack(spacing: 10) {
            Text("Victory").font(.largeTitle).bold().foregroundColor(.yellow)
            Text("\(sim.scenario.objectiveName) is dead.")
            Text("Leave now with your loot, or stay: there may be more to find or do here. Leave zone, in the controls, takes you out later.")
                .font(.callout).foregroundColor(.secondary).multilineTextAlignment(.center).frame(maxWidth: 340)
            Button { model.finishBattle() } label: { Label("Leave for the Guild Hall", systemImage: "house.fill") }
                .buttonStyle(MajorButton(primary: true)).frame(width: 280).keyboardShortcut(.defaultAction)
            Button { model.stayOn() } label: { Label("Stay in \(sim.scenario.name)", systemImage: "figure.walk") }
                .buttonStyle(MajorButton()).frame(width: 280).keyboardShortcut(.cancelAction)
        }
        .padding(26)
        .background(Color.black.opacity(0.88))
        .cornerRadius(12)
    }
}

struct HUD: View {
    @EnvironmentObject var model: AppModel
    let sim: Simulation
    let tick: Int

    var ctrl: Actor? { sim.actor(sim.controlled) }

    // The controls panel can be folded away; where it sits is the pane's business (Panes.swift).
    @AppStorage("controlsCollapsed") var collapsed = false
    @State var arranging = CommandLine.arguments.contains("--arrange")   // the flag is for --hud pictures
    @State var spellsOpen = false
    @State var spellSel: String?
    @State var spellHover: String?
    @State var menuFor: String?

    func menuOpen(_ key: String) -> Binding<Bool> {
        Binding(get: { menuFor == key }, set: { menuFor = $0 ? key : nil })
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Every pane hangs from its own anchor and can be moved and resized (Controls: Arrange panes).
                pane("party", "Party", 0, 0, geo) { partyFrames }
                pane("target", "Target", 0, 0, geo, x: 296) { targetFrame }
                pane("bar", "Abilities", 1, 2, geo) { abilityBar }
                pane("log", "Log", 2, 2, geo) { logView }
                pane("quests", "Quests here", 0, 2, geo) { QuestTracker(sim: sim, tick: tick) }
                Pane("controls", name: "Controls", home: PaneSpot(2, 0), arranging: arranging, bounds: geo.size) { grip in controls(grip) }
                if arranging {
                    VStack(spacing: 6) {
                        Text("Arranging panes").font(.headline)
                        Text("Drag a pane to move it. Drag its yellow corner mark to resize it.").font(.caption).foregroundColor(.secondary)
                        HStack {
                            Button("Put everything back") { for id in HUD.paneIDs { UserDefaults.standard.removeObject(forKey: "pane." + id) } }
                            Button("Done") { arranging = false }.keyboardShortcut(.defaultAction)
                        }
                    }
                    .padding(12).plaque(Color.yellow.opacity(0.7), radius: 8)
                }
            }
        }
        .padding(10)
    }

    /// `Counted --hud <scenario> out.png [--arrange]`: the panes of the battle screen over a
    /// plain ground, with a fight a few seconds old, to look at the layout without playing.
    static func writeShot(_ id: String, to path: String) {
        guard let s = World.scenario(id) else { print("No scenario \(id)"); return }
        let classes: [ClassKind] = s.classes.isEmpty ? [.warrior, .cleric, .wizard, .enchanter] : s.classes
        let party = classes.map { Character(name: $0.info.name, cls: $0, level: s.levels.lowerBound + 1) }
        let model = AppModel()
        let sim = Simulation(scenario: s, party: party, seed: 7)
        model.sim = sim
        Audio.shared.muted = true
        sim.step(0.1)
        if let w = sim.characters.first, let m = sim.actors.filter({ sim.isEnemyMob($0) }).min(by: { $0.pos.dist(w.pos) < $1.pos.dist(w.pos) }) {
            sim.enqueue(.control(w.id)); sim.enqueue(.attack(w.id, m.id))
        }
        for _ in 0..<150 { sim.step(0.1) }
        let size = CGSize(width: 1280, height: 800)
        let host = NSHostingView(rootView: ZStack { Color(red: 0.3, green: 0.4, blue: 0.25); HUD(sim: sim, tick: 1) }
            .frame(width: size.width, height: size.height).environmentObject(model).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        win.contentView = host
        host.layoutSubtreeIfNeeded()
        // Sizes are measured on the first pass and used on the second.
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { print("Could not render"); return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    static let paneIDs = ["party", "target", "bar", "log", "quests", "controls"]

    /// A pane with no handle of its own: it is moved and resized while arranging. One that is
    /// empty just now (no target, no quest here) shows a stand-in then, so it can still be placed.
    func pane<V: View>(_ id: String, _ name: String, _ h: Int, _ v: Int, _ geo: GeometryProxy, x: Double = 0, @ViewBuilder _ content: @escaping () -> V) -> some View {
        var home = PaneSpot(h, v)
        home.x = x
        return Pane(id, name: name, home: home, arranging: arranging, bounds: geo.size) { _ in
            ZStack { content() }.frame(minWidth: arranging ? 150 : nil, minHeight: arranging ? 56 : nil)
        }
    }

    static let keys: [(String, String)] = [
        ("T / F8", "target nearest monster"),
        ("Y / Tab", "cycle through nearby monsters"),
        ("U", "cycle through friends (for heals and buffs)"),
        ("Spells", "the yellow \"Spells\" button left of the numbered bar: every spell and buff, to cast or have kept up"),
        ("Z", "in a fight: everyone runs for the zone line, the white posts at the end of the passage you came in by (again to stand and fight)"),
        ("E", "use the nearest lever, chest, inscription or person (or click it)"),
        ("J", "journal: quests, and everything you have read"),
        ("Click", "target a monster, or drive a party member"),
        ("Shift-click", "target a party member"),
        ("Arrows", "walk (or right-click the ground)"),
        ("A", "auto-attack on / off"),
        ("1–9", "abilities; with none targeted, then click a monster"),
        ("Shift 1–9", "auto-repeat that ability"),
        ("Right-click", "an ability: cast weaker, auto-repeat, never cast by itself"),
        ("Right-click", "a party member: how much they do by themselves"),
        (",", "sit to recover (monsters go for sitters)"),
        ("D", "duck: breaks your cast, no spells while down"),
        ("X  S", "stand up · stop"),
        ("H  F", "camp here · party follows"),
        ("G", "everyone on my target"),
        ("[ ]  R", "switch character · release to scripts"),
        ("⌘1 – ⌘0", "drive that party member, in party-list order"),
        ("Space  − =", "pause · speed"),
        ("Scroll", "zoom"),
    ]

    var partyFrames: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(sim.characters, id: \.id) { a in
                Button { sim.enqueue(.control(a.id)) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Circle().fill(color(a.color)).frame(width: 8, height: 8)
                            Text(a.name).font(.caption).bold().lineLimit(1)
                            Spacer()
                            if !a.grouped { Text("helper").font(.system(size: 8, weight: .bold)).foregroundColor(.green) }
                            if sim.tactics(a) != .full {
                                Text(sim.tactics(a) == .support ? "support" : "manual").font(.system(size: 8, weight: .bold)).foregroundColor(.yellow)
                            }
                            Text("\(a.character?.cls.info.short ?? "") \(a.level)").font(.caption2).foregroundColor(.secondary)
                        }
                        NumBar(value: a.alive ? a.hp : 0, max: a.effMaxHP, color: a.alive ? .green : .gray, height: 11)
                        if a.maxMana > 0 { NumBar(value: a.mana, max: a.maxMana, color: .blue, height: 10) }
                        // Each pet, charmed or summoned, on a bar of its own beneath its owner.
                        ForEach(sim.pets(of: a), id: \.id) { p in
                            HStack(spacing: 3) {
                                Image(systemName: "pawprint.fill").font(.system(size: 7)).foregroundColor(.secondary)
                                Text(p.name).font(.system(size: 8)).foregroundColor(.secondary).lineLimit(1).frame(width: 52, alignment: .leading)
                                NumBar(value: p.hp, max: p.effMaxHP, color: Color(red: 0.55, green: 0.8, blue: 0.3), height: 9)
                            }
                        }
                        if let c = a.character, c.level < Character.levelCap {
                            Bar(value: c.xp / c.xpToNext, color: .purple, height: 3)
                            if a.id == sim.controlled || sim.characters.count <= 6 {
                                Text("\(Int(c.xp)) / \(Int(c.xpToNext)) xp · \(Int(max(0, c.xpToNext - c.xp))) to level \(c.level + 1)")
                                    .font(.system(size: 9)).foregroundColor(Color(red: 0.8, green: 0.6, blue: 1)).lineLimit(1)
                            }
                        }
                        // A cast shows as a bar filling toward the moment it lands; anything else as a word.
                        if a.alive, let c = a.cast, c.done > c.start, !sim.isSong(a, c.ability) {
                            ZStack {
                                Bar(value: (sim.time - c.start) / (c.done - c.start), color: Color(red: 0.3, green: 0.75, blue: 0.95), height: 11)
                                Text(c.ability.name).font(.system(size: 8, weight: .bold)).foregroundColor(.white).shadow(color: .black, radius: 1).lineLimit(1)
                            }
                        } else {
                            Text(line(a)).font(.system(size: 9)).foregroundColor(a.alive ? .cyan : .red).lineLimit(1)
                        }
                        let ms = marks(a)
                        if !ms.isEmpty {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 19), spacing: 2)], alignment: .leading, spacing: 2) {
                                ForEach(ms.prefix(16)) { EffectChip(mark: $0, size: 17) }
                            }
                        }
                    }
                    .padding(5)
                    .frame(width: 180)
                    .plaque(a.id == sim.controlled ? Color.white : Plaque.bronze, lineWidth: a.id == sim.controlled ? 1.5 : 1, radius: 5)
                    // In danger: the whole frame reddens, more the closer to death. Dead: it goes grey.
                    .overlay(RoundedRectangle(cornerRadius: 5).fill(Color.red.opacity(a.alive && a.hp / max(1, a.effMaxHP) < 0.35 ? 0.28 - 0.5 * a.hp / max(1, a.effMaxHP) : 0)).allowsHitTesting(false))
                    .saturation(a.alive ? 1 : 0.15).opacity(a.alive ? 1 : 0.7)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
                .onRightClick { menuFor = "party\(a.id)" }
                .gameMenu(isOpen: menuOpen("party\(a.id)")) { close in
                    MenuPanel(width: 470) {
                        MenuNote("When you are not driving \(a.name):")
                        ForEach(Tactics.allCases) { t in
                            MenuRow(text: "\(t.label): \(t.help)", on: sim.tactics(a) == t) { sim.enqueue(.tactics(a.id, t)); close() }
                        }
                        if a.maxMana > 0 {
                            MenuLine()
                            MenuNote("Mana kept back for heals, crowd control and debuffs. Damage cast unasked waits until mana is above it; a spell's own menu can move it to the other side.")
                            MenuRow(text: "The usual for a \(a.character?.cls.rawValue ?? "caster") (\(sim.usualReserve(a))%)", on: a.character?.reserve == nil) { sim.enqueue(.reserve(a.id, nil)); close() }
                            ForEach([0, 25, 50, 75], id: \.self) { p in
                                MenuRow(text: p == 0 ? "Nothing kept back" : "Keep \(p)%", on: a.character?.reserve == p) { sim.enqueue(.reserve(a.id, p)); close() }
                            }
                        }
                    }
                }
            }
        }
    }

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
        return s.isEmpty ? " " : s.joined(separator: " ")
    }

    var targetFrame: some View {
        Group {
            if let t = sim.actor(ctrl?.target) ?? sim.assist, t.alive {
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        if let c = conOf(t) { ConMeter(con: c, tint: con(t)) }
                        Text(t.name).bold().foregroundColor(con(t))
                        Text("level \(t.level)").font(.caption).foregroundColor(.secondary)
                        if t.ai == .fleeing {
                            Label("FLEEING", systemImage: "figure.run").font(.system(size: 9, weight: .bold)).foregroundColor(.black)
                                .padding(.horizontal, 4).padding(.vertical, 1).background(Capsule().fill(Color.orange)).help("Running for help: it will bring friends back")
                        } else if sim.isEnemyMob(t) && t.ai == .idle {
                            Image(systemName: "eye.slash.fill").font(.system(size: 10)).foregroundColor(.white.opacity(0.6)).help("Unaware of you")
                        }
                    }
                    Bar(value: t.hp / max(1, t.effMaxHP), color: sim.team(t) == .party ? .green : .red, height: 10)
                    // What it is casting, as a bar filling toward the moment it lands: the thing to interrupt.
                    if let c = t.cast, c.done > c.start {
                        ZStack {
                            Bar(value: (sim.time - c.start) / (c.done - c.start), color: .orange, height: 13)
                            Text(c.ability.name).font(.system(size: 9, weight: .bold)).foregroundColor(.white).shadow(color: .black, radius: 1)
                        }
                    }
                    if let c = conOf(t) { Text(c.phrase).font(.caption2).foregroundColor(con(t)) }
                    if let tm = t.tmpl, sim.team(t) != .party { traitTiles(tm) }
                    let ms = marks(t)
                    if !ms.isEmpty {
                        HStack(alignment: .top, spacing: 3) { ForEach(ms.prefix(11)) { EffectChip(mark: $0, size: 22) } }
                    }
                }
                .padding(8).frame(width: 300)
                .plaque(radius: 6)
            } else if let c = ctrl, c.alive {
                // Nothing targeted: say how to get a target, right where the target would be.
                HStack(spacing: 6) {
                    Text("No target").bold()
                    Text("T").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(.yellow)
                    Text("nearest")
                    Text("Y").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(.yellow)
                    Text("cycle")
                    Text("U").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(.yellow)
                    Text("friends")
                    Text("or click a monster").foregroundColor(.secondary)
                }
                .font(.caption)
                .padding(8)
                .plaque(radius: 6)
            }
        }
    }

    /// The consider colour of a monster, against whoever you are driving (else the main assist).
    func con(_ t: Actor) -> Color {
        guard let c = conOf(t) else { return .white }
        switch c {
        case .green: return .green
        case .lightBlue: return Color(red: 0.45, green: 0.85, blue: 1)
        case .blue: return Color(red: 0.35, green: 0.5, blue: 1)
        case .white: return .white
        case .yellow: return .yellow
        case .red: return .red
        }
    }

    func conOf(_ t: Actor) -> Con? {
        guard sim.team(t) == .enemy, let me = ctrl ?? sim.mainAssist else { return nil }
        return Con(diff: t.level - me.level)
    }

    static let harmful: Set<StatusKind> = [.mez, .stun, .root, .snare, .fear, .slow, .dot, .vuln, .lull, .charm]

    func span(_ secs: Double) -> String { secs >= 90 ? "\(Int((secs / 60).rounded()))m" : "\(max(0, Int(secs)))s" }

    /// Everything on a unit, one entry per spell, named after the spell: buffs and afflictions apart.
    func effectList(_ t: Actor) -> (good: [String], bad: [String]) {
        var order: [String] = [], left: [String: Double] = [:], bad: Set<String> = []
        for e in t.effects where e.until > sim.time {
            let name = Abilities.all[e.ability]?.name ?? e.kind.short
            if left[name] == nil { order.append(name) }
            left[name] = max(left[name] ?? 0, e.until - sim.time)
            if HUD.harmful.contains(e.kind) && e.src != t.id { bad.insert(name) }
        }
        let text = { (n: String) in "\(n) \(self.span(left[n] ?? 0))" }
        return (order.filter { !bad.contains($0) }.map(text), order.filter { bad.contains($0) }.map(text))
    }

    func effects(_ t: Actor) -> String {
        let fx = effectList(t)
        var s = fx.good + fx.bad
        if t.ai == .fleeing { s.append("FLEEING") }
        if sim.isEnemyMob(t) && t.ai == .idle { s.append("unaware") }
        return s.isEmpty ? " " : s.joined(separator: "  ")
    }

    func controls(_ grip: PaneGrip) -> some View {
        VStack(alignment: .trailing, spacing: 5) {
            // Title bar: drag it to move the panel, click the arrow to fold it away.
            HStack(spacing: 6) {
                Text("⠿").foregroundColor(.secondary)
                Text(collapsed ? "Controls" : "Controls · drag to move").font(.caption).foregroundColor(.secondary)
                Spacer(minLength: 12)
                if collapsed {
                    Button(model.paused ? "▶" : "❚❚") { model.paused.toggle() }
                    Text(model.speed == 0.5 ? "½×" : "\(Int(model.speed))×").font(.caption).foregroundColor(.secondary)
                }
                if grip.moved {
                    Button("Reset") { grip.reset() }.help("Put the panel back in the corner, at its usual size")
                }
                Button(collapsed ? "▸" : "▾") { collapsed.toggle() }.help(collapsed ? "Show the controls" : "Fold the controls away")
            }
            .contentShape(Rectangle())
            .gesture(grip.move)
            if !collapsed {
            HStack {
                Button(model.paused ? "▶ Resume" : "❚❚ Pause") { model.paused.toggle() }
                Picker("", selection: $model.speed) {
                    Text("½×").tag(0.5); Text("1×").tag(1.0); Text("2×").tag(2.0); Text("4×").tag(4.0)
                }.pickerStyle(.segmented).frame(width: 150)
            }
            HStack {
                Button("Follow (F)") { sim.enqueue(.mode(.follow)) }.foregroundColor(sim.mode == .follow ? .accentColor : .primary)
                Button("Camp here (H)") { sim.enqueue(.mode(.hold)) }.foregroundColor(sim.mode == .hold ? .accentColor : .primary)
                Button(sim.controlled == nil ? "All scripted" : "Release (R)") { sim.enqueue(.control(nil)) }
            }
            HStack(spacing: 4) {
                Text("Group attacks").font(.caption).foregroundColor(.secondary)
                let names: [(EngageRule, String)] = [(.auto, sim.mode == .hold ? "Automatic: what reaches camp" : "Automatic: when I attack"),
                                                     (.withMe, "As soon as I attack"), (.onCall, "Only on my call (G)")]
                GameMenuButton(title: names.first { $0.0 == sim.engageRule }?.1 ?? "") { close in
                    MenuPanel(width: 230) {
                        ForEach(names, id: \.0) { rule, name in
                            MenuRow(text: name, on: sim.engageRule == rule) { model.setEngage(rule); close() }
                        }
                    }
                }
            }
            .help("When the rest of the group joins a fight you start. On your call: target a monster and press G. They still defend themselves if something turns on them.")
            HStack {
                Button(model.showKeys ? "Hide keys (/)" : "Keys (/)") { model.showKeys.toggle() }
                Button(model.muted ? "Sound off (M)" : "Sound on (M)") { model.muted.toggle() }
                Button(model.fog ? "Fog of war on" : "Fog of war off") { model.fog.toggle() }
                    .help("On: you see only what someone in the party can see, and the rest of the zone as you last saw it.")
                if sim.running {
                    Button("Stand and fight (Z)") { sim.enqueue(.run(false)) }.foregroundColor(.orange)
                        .help("Stop running. Whoever is already over the zone line stays out.")
                } else if sim.partyInCombat {
                    Button("Run for the zone line (Z)") { sim.enqueue(.run(true)) }.foregroundColor(.orange)
                        .help("Everyone drops what they are doing and runs down the passage you came in by, to the white posts at its end. Each one who gets there is out and safe, and what was chasing them turns on whoever is still inside.")
                } else {
                    Button(sim.won ? "Leave zone ★" : "Leave zone") { model.finishBattle() }
                        .foregroundColor(sim.won ? .yellow : .primary)
                        .help(sim.won ? "The zone is won. Leave whenever you are ready." : "Walk out with what you have. In a fight this becomes Run for the zone line.")
                }
            }
            HStack {
                Button(model.hints ? "Field book on" : "Field book off") { model.hints.toggle() }
                    .help("Notes from the people of Fordwatch on how to handle what is in front of you. Each appears once; all are kept in the journal.")
                Button("Journal (J)") { model.journal = true }
                Button("Arrange panes") { arranging = true }
                    .help("Move and resize every pane on this screen: party, target, abilities, log, quests and these controls. Where you leave them is remembered.")
            }
            if model.showKeys {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(HUD.keys.enumerated()), id: \.offset) { _, row in
                        let (k, what) = row
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(k).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(.yellow)
                                .frame(width: 92, alignment: .trailing)
                            Text(what).font(.system(size: 10)).foregroundColor(.white.opacity(0.85))
                        }
                    }
                }
            }
            }
            Text(sim.won ? "\(sim.scenario.objectiveName) is dead: leave when ready" : "Objective: slay \(sim.scenario.objectiveName)").font(.caption).foregroundColor(.yellow)
        }
        .padding(8)
        .fixedSize()
        .plaque(radius: 6)
    }

    var abilityBar: some View {
        VStack(spacing: 4) {
            if let a = ctrl, a.alive, let macros = a.character?.macros, !macros.isEmpty {
                HStack(spacing: 4) {
                    ForEach(macros) { m in
                        Button { sim.enqueue(.macro(a.id, m.text)) } label: {
                            HStack(spacing: 4) {
                                if !m.key.isEmpty { Text(m.key.uppercased()).font(.system(size: 9, weight: .bold)).foregroundColor(.yellow) }
                                Text(m.name.isEmpty ? "macro" : m.name).font(.system(size: 10, weight: .semibold)).lineLimit(1)
                                if m.trigger != .none { Text("⚡").font(.system(size: 9)) }
                            }
                            .padding(.horizontal, 8).frame(height: 22)
                            .plaque(Color.yellow.opacity(0.4), radius: 5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(m.lines.joined(separator: "\n") + (m.trigger != .none ? "\n\(m.trigger.label)" : ""))
                    }
                }
            }
            abilityRow
        }
    }

    var abilityRow: some View {
        HStack(spacing: 4) {
            if let a = ctrl, a.alive {
                Button { sim.enqueue(.autoAttack(a.id)) } label: {
                    VStack(spacing: 1) {
                        Text("A").font(.system(size: 9)).foregroundColor(.secondary)
                        Text("Attack").font(.system(size: 10, weight: .semibold))
                        Text(a.autoAttack ? "ON" : "off").font(.system(size: 9, weight: .bold)).foregroundColor(a.autoAttack ? .red : .secondary)
                    }
                    .frame(width: 56, height: 52)
                    .plaque(a.autoAttack ? Color.red : Color.white.opacity(0.3), lineWidth: a.autoAttack ? 2 : 1, radius: 5)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Auto-attack your target, closing to melee range. It only turns on when you press it.")
                spellMenu(a)
                ForEach(Array(a.bar.prefix(10).enumerated()), id: \.offset) { i, id in
                    if let ab = Abilities.all[id] {
                        let cd = sim.cooldownLeft(a, ab)
                        let cost = sim.cost(a, ab)
                        let far = tooFar(a, ab)
                        let shots = id == "shoot" || (id == "aimedshot" && a.rdmg > 0) ? a.ammo : nil
                        let ok = cd <= 0 && a.mana >= cost && !(id == "shoot" && a.ammo <= 0) && (sim.isSong(a, ab) || (sim.recovery(a) == nil && a.cast == nil))
                        let pending = model.armed == id || a.queued?.ability == id
                        let auto = a.character?.autoUse?.contains(id) ?? false
                        let off = a.character?.scriptOff?.contains(id) ?? false
                        let backup = a.character?.scriptBackup?.contains(id) ?? false
                        Button { model.cast(i) } label: {
                            VStack(spacing: 1) {
                                HStack(spacing: 3) {
                                    Text("\((i + 1) % 10)").font(.system(size: 9)).foregroundColor(.secondary)
                                    if auto { Text("AUTO").font(.system(size: 8, weight: .bold)).foregroundColor(.green) }
                                    if off { Text("OFF").font(.system(size: 8, weight: .bold)).foregroundColor(.red) }
                                    if backup { Text("2ND").font(.system(size: 8, weight: .bold)).foregroundColor(.orange) }
                                    if sim.castLevel(a, ab) < a.level {
                                        Text("as L\(sim.castLevel(a, ab))").font(.system(size: 8, weight: .bold)).foregroundColor(.yellow)
                                    }
                                }
                                Text(ab.name).font(.system(size: 10, weight: .semibold)).multilineTextAlignment(.center).lineLimit(2)
                                Text(model.armed == id ? "click target" : a.queued?.ability == id ? "moving…" : cd > 0 ? "\(Int(cd.rounded(.up)))s" : far ? "will run in" : shots.map { $0 > 0 ? "\($0) left" : "none left" } ?? (cost > 0 ? "\(Int(cost))" : " "))
                                    .font(.system(size: 9)).foregroundColor(pending ? .green : cd > 0 ? .orange : far ? .yellow : shots == 0 ? .red : .blue)
                            }
                            .frame(width: 74, height: 52)
                            // Cooling down: a shade over the button that drains away as it comes ready.
                            .overlay(alignment: .bottom) {
                                if cd > 0 && ab.cd > 0 {
                                    Rectangle().fill(Color.black.opacity(0.55)).frame(height: 52 * CGFloat(min(1, cd / ab.cd))).allowsHitTesting(false)
                                }
                            }
                            // Not enough mana: a blue line along the bottom, as long as the share you have.
                            .overlay(alignment: .bottomLeading) {
                                if cost > 0 && a.mana < cost {
                                    Rectangle().fill(Color.blue).frame(width: 74 * CGFloat(max(0, a.mana / cost)), height: 3).allowsHitTesting(false)
                                }
                            }
                            .plaque(pending ? Color.green : cost > 0 && a.mana < cost ? Color.blue.opacity(0.8) : Color.white.opacity(ok ? 0.5 : 0.15), lineWidth: pending ? 2 : 1, radius: 5)
                            .opacity(ok ? 1 : 0.6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(ab.desc + "\nShift+number or right-click: auto-repeat. Right-click: cast as a lower level, or stop the script casting it.")
                        .onRightClick { menuFor = "bar\(id)" }
                        .gameMenu(isOpen: menuOpen("bar\(id)")) { close in
                            MenuPanel(width: 320) {
                                MenuRow(text: "Auto-repeat when ready", on: auto) { sim.enqueue(.autoUse(a.id, id)) }
                                MenuRow(text: "Never cast by itself (only when I press it)", on: off) { sim.enqueue(.scriptOff(a.id, id)) }
                                MenuRow(text: backup ? "Back-up only (\(backupNote(a, ab)))" : "Back-up only: leave it to others who have it", on: backup) { sim.enqueue(.scriptBackup(a.id, id)) }
                                if sim.cost(a, ab) > 0 { MenuRow(text: "Waits for the mana reserve", on: sim.waitsForReserve(a, ab)) { sim.enqueue(.reserveFlip(a.id, id)) } }
                                MenuRow(text: "Move to the spell menu") { sim.enqueue(.bar(a.id, id)); close() }
                                if ab.isBuff {
                                    let plan = a.character?.buffPlan?[id] ?? []
                                    MenuLine()
                                    MenuRow(text: "Keep up on everyone", on: plan.contains("*")) { sim.enqueue(.buffPlan(a.id, id, plan.contains("*") ? nil : ["*"])) }
                                    ForEach(sim.characters, id: \.id) { m in
                                        MenuRow(text: "Keep up on \(m.name)", on: plan.contains(m.name)) {
                                            var p = plan.filter { $0 != "*" }
                                            if let i = p.firstIndex(of: m.name) { p.remove(at: i) } else { p.append(m.name) }
                                            sim.enqueue(.buffPlan(a.id, id, p))
                                        }
                                    }
                                }
                                MenuLine()
                                let full = sim.castLevel(a, ab) >= a.level
                                MenuRow(text: "Full power (level \(a.level))", on: full) { sim.enqueue(.rank(a.id, id, nil)); close() }
                                ForEach(rankChoices(a, id), id: \.self) { l in
                                    MenuRow(text: "Cast as level \(l)", on: sim.castLevel(a, ab) == l) { sim.enqueue(.rank(a.id, id, l)); close() }
                                }
                            }
                        }
                    }
                }
            } else {
                Text(sim.controlled == nil ? "Everyone is following their script. Click a party member to take over." : "Dead. Click another party member.")
                    .font(.caption).padding(8).plaque(radius: 6)
            }
        }
    }

    /// Everything that is not on the numbered bar: lasting buffs, anything moved off the bar by hand,
    /// and whatever does not fit in ten slots. Buffs can be cast on a chosen party member or kept up.
    /// Who a back-up is standing behind right now, in a few words.
    func backupNote(_ a: Actor, _ ab: Ability) -> String {
        sim.dutyHolder(besides: a, ab).map { "\($0.name) has it" } ?? "nobody else can now, so yours"
    }

    @ViewBuilder func spellMenu(_ a: Actor) -> some View {
        // Always there, even with nothing off the bar: then it lists what is on the bar, so every
        // spell and its buff options can be found in one place.
        let off = a.menu + a.bar.dropFirst(10)
        let ids = (off + a.bar.prefix(10)).filter { Abilities.all[$0] != nil }
        if !ids.isEmpty {
            Button { spellsOpen.toggle() } label: {
                VStack(spacing: 1) {
                    Text(spellsOpen ? "Spells ▴" : "Spells ▾").font(.system(size: 11, weight: .bold)).foregroundColor(.yellow)
                    Text("and buffs").font(.system(size: 9)).foregroundColor(.secondary)
                    Text(off.isEmpty ? "all on the bar" : "\(off.count) not on the bar").font(.system(size: 9)).foregroundColor(.blue)
                }
                .frame(width: 92, height: 52)
                .plaque(Color.yellow.opacity(0.8), lineWidth: spellsOpen ? 2 : 1, radius: 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Every spell and buff this character has, those not on the numbered bar first. Point at one to see what you can do with it. Right-click a bar button to move it off the bar.")
            .gameMenu(isOpen: $spellsOpen) { _ in spellPanel(a, ids) }
        }
    }

    /// The open spell menu: the list on the left, and what can be done with the pointed-at spell
    /// on the right. Drawn by the game, so it stays open while the fight redraws underneath it.
    func spellPanel(_ a: Actor, _ ids: [String]) -> some View {
        let sel = spellSel.flatMap { ids.contains($0) ? $0 : nil } ?? ids[0]
        return HStack(alignment: .bottom, spacing: 6) {
            ScrollView {
                VStack(spacing: 1) {
                    ForEach(ids, id: \.self) { id in
                        if let ab = Abilities.all[id] {
                            let cd = sim.cooldownLeft(a, ab)
                            let cost = sim.cost(a, ab)
                            let kept = !(a.character?.buffPlan?[id] ?? []).isEmpty
                            HStack(spacing: 4) {
                                Text(kept ? "✓" : " ").font(.system(size: 10, weight: .bold)).foregroundColor(.green).frame(width: 10)
                                Text(sim.spell(a, ab).name).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                                Spacer(minLength: 6)
                                Text(cd > 0 ? "\(Int(cd.rounded(.up)))s" : cost > 0 ? "\(Int(cost))" : "")
                                    .font(.system(size: 10)).foregroundColor(cd > 0 ? .orange : .blue)
                                Text("▸").font(.system(size: 9)).foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 6).frame(height: 22)
                            .background(id == sel ? Color.yellow.opacity(0.25) : Color.clear)
                            .cornerRadius(3)
                            .contentShape(Rectangle())
                            .onTapGesture { spellSel = id }
                            .onHover { inside in
                                if inside {
                                    spellHover = id
                                    // A short wait, so crossing other rows on the way to the options does not switch spell.
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { if spellHover == id { spellSel = id } }
                                } else if spellHover == id { spellHover = nil }
                            }
                        }
                    }
                }
                .padding(4)
            }
            .frame(width: 220, height: min(CGFloat(ids.count) * 23 + 8, 370))
            .plaque(Color.yellow.opacity(0.7), radius: 6)
            if let ab = Abilities.all[sel] { spellOptions(a, sel, ab) }
        }
    }

    func spellOptions(_ a: Actor, _ id: String, _ ab: Ability) -> some View {
        let plan = a.character?.buffPlan?[id] ?? []
        let group = ab.target == .ally && !ab.petOnly
        return VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(sim.spell(a, ab).name).font(.system(size: 12, weight: .bold)).foregroundColor(.yellow)
                Spacer()
                Text("✕").font(.system(size: 11, weight: .bold)).foregroundColor(.secondary)
                    .frame(width: 20, height: 18).contentShape(Rectangle())
                    .onTapGesture { spellsOpen = false }
            }
            .padding(.horizontal, 6)
            Text(ab.desc).font(.system(size: 10)).foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 6).padding(.bottom, 3)
            if group {
                ForEach(sim.characters.filter { $0.alive }, id: \.id) { m in
                    MenuRow(text: "Cast on \(m.name)") { model.cast(id: id, on: m.id); spellsOpen = false }
                }
            }
            if group || ab.petOnly {
                ForEach(sim.pets(of: a), id: \.id) { p in
                    MenuRow(text: "Cast on \(p.name)") { model.cast(id: id, on: p.id); spellsOpen = false }
                }
            } else {
                MenuRow(text: "Cast") { model.cast(id: id); spellsOpen = false }
            }
            if ab.isBuff {
                MenuLine()
                if group {
                    MenuRow(text: "Keep up on everyone", on: plan.contains("*")) { sim.enqueue(.buffPlan(a.id, id, plan.contains("*") ? nil : ["*"])) }
                    ForEach(sim.characters, id: \.id) { m in
                        MenuRow(text: "Keep up on \(m.name)", on: plan.contains(m.name)) {
                            var p = plan.filter { $0 != "*" }
                            if let i = p.firstIndex(of: m.name) { p.remove(at: i) } else { p.append(m.name) }
                            sim.enqueue(.buffPlan(a.id, id, p))
                        }
                    }
                } else {
                    MenuRow(text: "Keep up", on: !plan.isEmpty) { sim.enqueue(.buffPlan(a.id, id, plan.isEmpty ? ["*"] : nil)) }
                }
            }
            MenuLine()
            let backup = a.character?.scriptBackup?.contains(id) ?? false
            MenuRow(text: backup ? "Back-up only (\(backupNote(a, ab)))" : "Back-up only: leave it to others who have it", on: backup) { sim.enqueue(.scriptBackup(a.id, id)) }
            if sim.cost(a, ab) > 0 { MenuRow(text: "Waits for the mana reserve", on: sim.waitsForReserve(a, ab)) { sim.enqueue(.reserveFlip(a.id, id)) } }
            if !(a.character?.onBar(id) ?? true) { MenuRow(text: "Put on the bar") { sim.enqueue(.bar(a.id, id)) } }
        }
        .padding(.vertical, 6).padding(.horizontal, 4)
        .frame(width: 270)
        .plaque(Color.yellow.opacity(0.7), radius: 6)
    }

    /// Up to eight lower levels to offer, from just below your own down to where you learned it.
    func rankChoices(_ a: Actor, _ id: String) -> [Int] {
        guard let c = a.character else { return [] }
        let lo = c.learnedAt(id), hi = c.level - 1
        guard hi >= lo else { return [] }
        let step = max(1, (hi - lo + 7) / 8)
        var out = Array(stride(from: hi, through: lo, by: -step))
        if out.last != lo { out.append(lo) }
        return out
    }

    /// Enemy-targeted ability whose current target is out of reach.
    func tooFar(_ a: Actor, _ ab: Ability) -> Bool {
        guard ab.target == .enemy || ab.target == .targetAE, let t = sim.actor(a.target), t.alive, sim.hostile(a, t) else { return false }
        return a.pos.dist(t.pos) > ab.range + (ab.spell ? 0 : a.radius + t.radius - 0.7)
    }

    var logView: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(sim.log.suffix(9).enumerated()), id: \.offset) { _, l in
                Text(l).font(.system(size: 10)).foregroundColor(logColor(l)).lineLimit(1)
            }
        }
        .padding(6)
        .frame(width: 330, alignment: .leading)
        .plaque(radius: 6)
    }

    func logColor(_ l: String) -> Color {
        if l.hasPrefix("DING") || l.hasPrefix("Victory") { return .yellow }
        if l.hasPrefix("You find") || l.hasPrefix("You take") || l.hasPrefix("You receive") { return Color(red: 1, green: 0.82, blue: 0.3) }
        if l.hasPrefix("Loot") { return .orange }
        if l.hasPrefix("You gain") || l.hasPrefix("Experience:") { return Color(red: 0.8, green: 0.6, blue: 1) }
        if l.contains("slain") { return Color(red: 1, green: 0.6, blue: 0.6) }
        return .white.opacity(0.85)
    }
}

struct SummaryView: View {
    @EnvironmentObject var model: AppModel
    let s: BattleSummary

    var body: some View {
        VStack(spacing: 10) {
            Text(s.outcome == .victory ? "Victory" : s.outcome == .defeat ? "Wiped out" : s.outcome == .left ? "Over the zone line" : "You leave \(s.scenario)")
                .font(.largeTitle).bold()
                .foregroundColor(s.outcome == .defeat ? .red : .yellow)
            if s.outcome == .left {
                Text("You ran from \(s.scenario), and kept what you were carrying.").font(.callout).foregroundColor(.secondary)
            }
            if s.outcome == .defeat {
                Text("A small step back: a little experience, and what you carried stays where it fell. You know more than you did an hour ago.").font(.callout).foregroundColor(.secondary)
            }
            // What was said comes first and largest; the counts come after it, smaller (to-do 72).
            if !s.afterwords.isEmpty || !s.remarks.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array((s.afterwords + s.remarks).enumerated()), id: \.offset) { _, l in
                        (Text(l.name + ": ").bold() + Text("\u{201C}" + l.text + "\u{201D}").italic())
                            .font(.body).foregroundColor(.white.opacity(0.95))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: 440, alignment: .leading)
                .padding(.vertical, 4)
            }
            ForEach(s.levels, id: \.self) { l in
                // A line set in is what a level brought: said smaller, and wrapped, under the level itself.
                if l.hasPrefix("    ") {
                    Text(l.dropFirst(4)).font(.caption).foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 440, alignment: .leading)
                } else { Text(l).font(.callout).foregroundColor(.green) }
            }
            Text("\(s.kills) monsters slain").font(.caption).foregroundColor(.secondary)
            if !s.loot.isEmpty {
                Text("Loot sent to the stash").font(.caption).foregroundColor(.secondary)
                ForEach(grouped(s.loot)) { stack in
                    let it = stack.best
                    HStack(spacing: 8) {
                        ItemIcon(item: it, size: 26)
                        Text("\(it.name)\(stack.count > 1 ? " ×\(stack.count)" : "") — \(it.summary)").font(.callout).foregroundColor(rarityColor(it.rarity))
                    }
                }
            }
            Button { model.leaveBattle() } label: { Label("Return to the Guild Hall", systemImage: "house.fill") }
                .buttonStyle(MajorButton(primary: true)).frame(width: 280).keyboardShortcut(.defaultAction)
        }
        .padding(26)
        .background(Color.black.opacity(0.88))
        .cornerRadius(12)
    }
}
