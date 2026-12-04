import AppKit
import GameCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        if let i = CommandLine.arguments.firstIndex(of: "--sheet"), i + 1 < CommandLine.arguments.count {
            Sprites.writeSheet(to: CommandLine.arguments[i + 1])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--map"), i + 2 < CommandLine.arguments.count {
            Terrain.writeMap(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--shot"), i + 2 < CommandLine.arguments.count {
            BattleScene.writeShot(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2],
                                  after: i + 3 < CommandLine.arguments.count ? Double(CommandLine.arguments[i + 3]) ?? 20 : 20)
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--gongs"), i + 1 < CommandLine.arguments.count {
            Audio.shared.writeLevelUps(to: CommandLine.arguments[i + 1])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--song"), i + 2 < CommandLine.arguments.count {
            SongScene.writeShot(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2],
                                at: i + 3 < CommandLine.arguments.count ? Double(CommandLine.arguments[i + 3]) ?? 0.85 : 0.85)
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--songcard"), i + 2 < CommandLine.arguments.count {
            SongStage.writeShot(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--hud"), i + 2 < CommandLine.arguments.count {
            HUD.writeShot(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--adventure"), i + 1 < CommandLine.arguments.count {
            AdventureView.writeShot(to: CommandLine.arguments[i + 1])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--recruit"), i + 2 < CommandLine.arguments.count {
            RecruitSheet.writeShot(ClassKind(rawValue: CommandLine.arguments[i + 1]) ?? .warrior, to: CommandLine.arguments[i + 2])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--plain"), i + 2 < CommandLine.arguments.count {
            DialogueView.writeShot(CommandLine.arguments[i + 1], to: CommandLine.arguments[i + 2])
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--saves"), i + 1 < CommandLine.arguments.count {
            SavesView.writeShot(to: CommandLine.arguments[i + 1])
            exit(0)
        }
        // Needed when launched as a bare executable (swift run) rather than from an app bundle.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
}

@main
struct CountedApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var model = AppModel()

    var body: some Scene {
        WindowGroup("Counted") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 1180, minHeight: 760)
                .gameMenus()
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        ZStack {
            switch model.screen {
            case .guild: GuildView()
            case .town: TownView()
            case .adventure: AdventureView()
            case .battle: BattleView()
            case .saves: SavesView()
            }
            StopVoice()
            // An item handed over as a reward stops everything until it has been looked at.
            if let f = model.found.first(where: { $0.kind == .reward }), let it = f.item {
                Color.black.opacity(0.55).ignoresSafeArea()
                RewardCard(found: f, item: it)
            }
        }
    }
}

func color(_ hex: UInt32) -> Color { Color(nsColor(hex)) }

/// The big buttons for the actions that move the game forward. Primary is the gold one.
struct MajorButton: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, primary: primary) }

    private struct Face: View {
        let configuration: Configuration
        let primary: Bool
        @Environment(\.isEnabled) var enabled
        var body: some View {
            configuration.label
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(primary ? Color(red: 0.15, green: 0.1, blue: 0) : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12).padding(.horizontal, 14)
                .background(
                    primary
                        ? AnyShapeStyle(LinearGradient(colors: [Color(red: 1, green: 0.84, blue: 0.35), Color(red: 0.9, green: 0.62, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                        : AnyShapeStyle(Color.white.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(primary ? Color(red: 1, green: 0.9, blue: 0.55) : Color.white.opacity(0.25), lineWidth: 1))
                .cornerRadius(9)
                .shadow(color: .black.opacity(primary ? 0.4 : 0), radius: 4, y: 2)
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .brightness(configuration.isPressed ? -0.08 : 0)
                .opacity(enabled ? 1 : 0.4)
                .contentShape(Rectangle())
        }
    }
}

/// A bar with its raw numbers written across it: "1240 / 1500".
struct NumBar: View {
    let value: Double, max: Double
    let color: Color
    var height: CGFloat = 10
    var body: some View {
        ZStack {
            Bar(value: value / Swift.max(1, max), color: color, height: height)
            Text("\(Int(value.rounded())) / \(Int(max.rounded()))")
                .font(.system(size: Swift.min(9, height - 1), weight: .bold)).monospacedDigit()
                .foregroundColor(.white).shadow(color: .black, radius: 1).lineLimit(1)
        }
    }
}

struct Bar: View {
    let value: Double
    let color: Color
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.black.opacity(0.7))
                // Lit from above: pale along the top edge, darker underneath, like a rounded rod.
                Rectangle().fill(color)
                    .overlay(LinearGradient(stops: [.init(color: .white.opacity(0.38), location: 0), .init(color: .clear, location: 0.45),
                                                    .init(color: .black.opacity(0.35), location: 1)], startPoint: .top, endPoint: .bottom))
                    .frame(width: g.size.width * CGFloat(max(0, min(1, value))))
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 2))
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.black.opacity(0.8), lineWidth: 1))
    }
}

struct Panel<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.caption).bold().kerning(1).foregroundColor(Plaque.bronze)
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .plaque(Plaque.bronze.opacity(0.45), radius: 8, fill: 0.55)
    }
}

// MARK: Adventure selection

struct AdventureView: View {
    @EnvironmentObject var model: AppModel
    @State var scenarioID: String = World.zones[0].scenarios[0].id
    @State var party: [UUID] = []
    @State var helpers: [UUID] = []

    var scenario: Scenario { World.scenario(scenarioID) ?? World.zones[0].scenarios[0] }
    var cap: Int { model.partyCap(scenario) }
    var isTrial: Bool { !scenario.classes.isEmpty }
    /// No helpers outside the group: a trial, or an endgame fight that takes the group alone.
    var groupOnly: Bool { isTrial || scenario.noHelpers }

    /// Solo trials are listed only for classes you have someone to send.
    func listed(_ z: Zone) -> [Scenario] {
        z.scenarios.filter { s in (!s.solo || model.save.roster.contains { $0.cls == s.classes[0] }) && model.unlocked(s) }
    }
    func allowed(_ c: Character, in s: Scenario) -> Bool { s.classes.isEmpty || s.seats.contains { $0.contains(c.cls) } }
    /// Each seat and who may take it: "Cleric + Enchanter/Bard".
    func who(_ s: Scenario) -> String { s.seats.map { $0.map { $0.info.name }.joined(separator: "/") }.joined(separator: " + ") }
    func classes(_ ids: [UUID]) -> [ClassKind] { ids.compactMap { id in model.save.roster.first { $0.id == id }?.cls } }
    /// The gear a trial gives, as it would be handed over: a solo trial's one piece, or a duo's piece for each seat.
    func prizes(_ s: Scenario) -> [Item] {
        var r = RNG(seed: 1)
        return s.prizes.compactMap { Loot.items[$0]?.make(level: s.levels.lowerBound, rng: &r) }
    }
    /// Keep whoever may go; a solo trial with nobody chosen takes your highest of its class.
    func fit(_ s: Scenario) {
        party = Array(party.filter { id in model.save.roster.first { $0.id == id }.map { allowed($0, in: s) } ?? false }.prefix(model.partyCap(s)))
        if !s.classes.isEmpty || s.noHelpers { helpers = [] }
        while !s.admits(classes(party)) { party.removeLast() }
        if s.solo && party.isEmpty, let c = model.save.roster.filter({ $0.cls == s.classes[0] }).max(by: { $0.level < $1.level }) { party = [c.id] }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(World.zones + World.trials) { z in
                        Panel(title: z.name) {
                            Text(z.blurb).font(.callout).foregroundColor(.secondary)
                            if let s = z.scenarios.first(where: { !model.unlocked($0) }), let need = s.requires.flatMap({ World.scenario($0) }) {
                                Text("\(z.scenarios.filter { !model.unlocked($0) }.count) more open once the guild has won \(need.name).")
                                    .font(.caption2).foregroundColor(.orange)
                            } else if listed(z).count < z.scenarios.count {
                                Text(listed(z).isEmpty ? "A trial for every class. Recruit someone and theirs appears here." : "\(z.scenarios.count - listed(z).count) more, for classes you have not recruited.")
                                    .font(.caption2).foregroundColor(.secondary)
                            }
                            ForEach(listed(z)) { s in
                                Button {
                                    scenarioID = s.id
                                    // A trial the guild is ready for, chosen with nobody fit to go: take who would.
                                    if !s.classes.isEmpty, !s.admits(classes(party)) || party.count < s.seats.count, let r = model.readyParty(s) { party = r.map { $0.id } }
                                    fit(s)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(s.name).bold()
                                            Text(s.blurb).font(.caption).foregroundColor(.secondary).multilineTextAlignment(.leading)
                                            if !s.suits.isEmpty {
                                                Text("Bring: " + s.suits.map { $0.info.name }.joined(separator: ", ")).font(.caption2).foregroundColor(.green)
                                            }
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing) {
                                            Text("Lv \(s.levels.lowerBound)–\(s.levels.upperBound)").font(.caption).monospacedDigit()
                                            Text(s.solo ? "\(who(s)) alone" : !s.classes.isEmpty ? (s.classes.count == 2 ? "two only" : "three only") : s.maxParty > 6 ? "raid of \(s.maxParty)" : "up to \(model.partyCap(s))").font(.caption2).foregroundColor(.secondary)
                                            if s.classes.count > 1 { Text(who(s)).font(.caption2).foregroundColor(.orange) }
                                            if model.isCommission(s) && model.rank(s) > 0 { Text("rank \(model.rank(s) + 1)" + (model.rank(s) >= World.topRank ? " (top)" : "")).font(.caption2).bold().foregroundColor(.purple) }
                                            else if model.save.cleared.contains(s.id) { Text("cleared").font(.caption2).foregroundColor(.green) }
                                            if s.noHelpers { Text("no helpers").font(.caption2).foregroundColor(.orange) }
                                            if !s.classes.isEmpty, let r = model.readyParty(s) {
                                                Text("ready: " + r.map { $0.name }.joined(separator: " + ")).font(.caption2).bold().foregroundColor(.yellow)
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(scenarioID == s.id ? Color.accentColor.opacity(0.3) : Color.white.opacity(0.04))
                                    .cornerRadius(6)
                                    .contentShape(Rectangle())
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }.padding(14)
            }
            VStack(alignment: .leading, spacing: 10) {
                // The guild hall's "Trial ready" button, for whoever came here another way.
                ForEach(model.readyTrials.filter { $0.trial.id != scenarioID }.prefix(3), id: \.trial.id) { r in
                    Button {
                        scenarioID = r.trial.id; party = r.party.map { $0.id }; fit(r.trial)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(r.trial.solo ? "Trial ready" : r.trial.seats.count == 2 ? "Duo ready" : "Trio ready", systemImage: "star.fill")
                            Text(r.trial.name + ": " + r.party.map { $0.name }.joined(separator: " + ")).font(.caption).bold().lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(MajorButton(primary: true))
                    .help("Choose \(r.trial.name) and the adventurers for it. Trials are short, teach what a full group never will, and each must be won before rising past its top level.")
                }
                Panel(title: "Party for \(scenario.name) — \(party.count)/\(cap)") {
                    if levelCapped { capFigures } else {
                        Text(capLine).font(.caption).foregroundColor(.yellow).fixedSize(horizontal: false, vertical: true)
                    }
                    let won = prizes(scenario)
                    ForEach(Array(won.enumerated()), id: \.offset) { i, it in
                        HStack(alignment: .top, spacing: 6) {
                            ItemIcon(item: it, size: 26)
                            Text(won.count == 1 && World.commissionGear.contains(where: { $0.name == it.name })
                                 ? "Reward: \(it.name) (\(it.summary)), for the guild's \((it.classes ?? []).map { $0.info.name }.joined(separator: " or ")). Found nowhere else. Won \(model.rank(scenario)) time\(model.rank(scenario) == 1 ? "" : "s") so far: each win makes the next harder and its piece stronger" + (model.rank(scenario) > 0 ? ", this one \(model.rank(scenario) * 10)% stronger." : ".")
                                 : won.count == 1 ? "Reward: \(it.name) (\(it.summary)). Found nowhere else, and given once to each adventurer."
                                 : "\(scenario.seats[i].map { $0.info.short }.joined(separator: "/")) seat: \(it.name) (\(it.summary))." + (i == won.count - 1 ? " Found nowhere else." : ""))
                                .font(.caption).foregroundColor(.green).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text(cap == 1 ? "Click a character to take them instead." : "Click to add or remove. When the party is full, clicking someone new swaps out the last one added. The first tank listed leads.").font(.caption).foregroundColor(.secondary)
                    ForEach(model.save.roster) { c in
                        let n = party.firstIndex(of: c.id)
                        let helping = helpers.contains(c.id)
                        HStack(spacing: 4) {
                        Button {
                            guard allowed(c, in: scenario) else { return }
                            helpers.removeAll { $0 == c.id }
                            if let i = n { party.remove(at: i) } else {
                                // Full already: the newcomer takes the last place rather than the click doing nothing.
                                if party.count >= cap && !party.isEmpty { party.removeLast() }
                                // A trial has a seat for each: whoever is in the newcomer's seat makes way.
                                while !scenario.admits(classes(party) + [c.cls]) && !party.isEmpty { party.removeLast() }
                                // One of each class: a second of a class (a guild from before the rule) takes the first one's place.
                                party.removeAll { id in model.save.roster.first { $0.id == id }?.cls == c.cls }
                                party.append(c.id)
                            }
                        } label: {
                            HStack {
                                Text(n.map { "\($0 + 1)" } ?? " ").frame(width: 18).monospacedDigit()
                                Circle().fill(color(c.cls.info.color)).frame(width: 10, height: 10)
                                Text(c.name)
                                Spacer()
                                Text("\(c.level) \(c.cls.info.name)").foregroundColor(.secondary)
                            }
                            .padding(.vertical, 3).padding(.horizontal, 6)
                            .background(n != nil ? Color.accentColor.opacity(0.25) : helping ? Color.green.opacity(0.18) : Color.clear)
                            .cornerRadius(4)
                            .contentShape(Rectangle())
                            .opacity(allowed(c, in: scenario) ? 1 : 0.35)
                        }.buttonStyle(.plain)
                        if !groupOnly { Button(helping ? "helper ✓" : "helper") {
                            if helping { helpers.removeAll { $0 == c.id } } else if helpers.count < 6 {
                                party.removeAll { $0 == c.id }
                                helpers.append(c.id)
                            }
                        }
                        .buttonStyle(.borderless).font(.caption)
                        .foregroundColor(helping ? .green : .secondary)
                        .frame(width: 62, alignment: .trailing) }
                        }
                    }
                    if let w = keepUpWarning { Text(w).font(.caption).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true) }
                    // One press does what the warning advises: the ones who keep up walk beside as helpers.
                    if !groupOnly, !tooLow.isEmpty, tooLow.count < party.count {
                        let strong = party.filter { !tooLow.contains($0) }
                        let names = strong.compactMap { id in model.save.roster.first { $0.id == id }?.name }
                        Button(names.count == 1 ? "Make \(names[0]) a helper" : "Make the others helpers") {
                            party.removeAll { strong.contains($0) }
                            helpers = Array((helpers + strong).prefix(6))
                        }
                        .font(.caption)
                        .help("They come along outside the group, to buff, heal and guard. The kills, and the experience, go to whoever is left in the group.")
                    }
                    if scenario.noHelpers { Text("The group alone: nobody may come along as a helper outside it.").font(.caption).foregroundColor(.orange) }
                    if !groupOnly { Text("Helpers come along outside the group, for power-leveling. Experience for each kill goes to whoever did most of the direct damage: your group, or a helper. Thorns count for nobody. So helpers should buff and heal (thorns, regeneration, run speed) and let the group land the blows: one hit from the recruit is enough.")
                        .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true) }
                }
                HStack {
                    Button { model.screen = .guild } label: { Label("Guild Hall", systemImage: "chevron.left") }
                        .buttonStyle(MajorButton())
                        .frame(width: 130)
                    Button { model.startBattle(scenario, party: party, helpers: helpers) } label: { Label("Enter \(scenario.name)", systemImage: "figure.walk") }
                        .buttonStyle(MajorButton(primary: true))
                        .keyboardShortcut(.defaultAction)
                        .disabled(party.isEmpty)
                }
                Spacer()
            }
            .frame(width: 380)
            .padding(14)
        }
        .onAppear {
            let dest = model.goTo.flatMap { World.scenario($0) }?.id
            model.goTo = nil
            if let s = dest, let p = model.goParty { scenarioID = s; party = p; model.goParty = nil; fit(scenario); return }
            model.goParty = nil
            guard party.isEmpty else { if let s = dest { scenarioID = s; fit(scenario) }; return }
            // Pick up the place and group from the last adventure, leaving out anyone no longer on the roster.
            let d = UserDefaults.standard
            func ids(_ key: String) -> [UUID] {
                (d.stringArray(forKey: key) ?? []).compactMap { UUID(uuidString: $0) }.filter { model.index(of: $0) != nil }
            }
            let lastParty = ids("lastParty")
            if !lastParty.isEmpty {
                if let s = dest ?? d.string(forKey: "lastScenario"), World.scenario(s) != nil { scenarioID = s }
                party = Array(lastParty.prefix(cap))
                helpers = ids("lastHelpers").filter { !party.contains($0) }
                fit(scenario)
                return
            }
            // Otherwise start with whoever you were looking at in the guild hall, then the highest levels.
            var order = model.save.roster.sorted { $0.level > $1.level }.map { $0.id }
            if let sel = model.selected, let i = order.firstIndex(of: sel) { order.insert(order.remove(at: i), at: 0) }
            if let s = dest { scenarioID = s }
            party = Array(order.prefix(cap))
        }
    }

    /// Who in the chosen group is too far below it to gain experience.
    var tooLow: [UUID] {
        let chosen = party.compactMap { id in model.save.roster.first { $0.id == id } }
        let need = Simulation.keepUpLevel(chosen.map { $0.level })
        return isTrial ? [] : chosen.filter { $0.level < need && $0.level < Character.levelCap }.map { $0.id }
    }

    /// Who in the chosen group is too far below it to gain experience, and where they would do better.
    var keepUpWarning: String? {
        let chosen = party.compactMap { id in model.save.roster.first { $0.id == id } }
        let need = Simulation.keepUpLevel(chosen.map { $0.level })
        let low = chosen.filter { $0.level < need && $0.level < Character.levelCap }
        guard !isTrial, !low.isEmpty else { return nil }
        let names = low.map { "\($0.name) (\($0.level))" }.joined(separator: ", ")
        let lowest = low.map { $0.level }.min() ?? 1
        let place = World.zones.flatMap { $0.scenarios }.last { $0.levels.lowerBound <= lowest }
        let go = place.map { $0.id == scenario.id ? "" : " \($0.name) (\($0.levels.lowerBound)–\($0.levels.upperBound)) is nearer their size." } ?? ""
        return "\(names) will gain no experience in this group: it takes level \(need) to keep up (two thirds of the group's middle level).\(go) Or make the higher ones helpers, and they will."
    }

    /// A picture of the choose-a-place screen for the last save played, for looking at it without opening the game.
    static func writeShot(to path: String) {
        let model = AppModel()
        let size = CGSize(width: 1180, height: 760)
        let host = NSHostingView(rootView: ZStack { Color(white: 0.12); AdventureView() }
            .frame(width: size.width, height: size.height).environmentObject(model).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        win.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { print("Could not render"); return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    /// Whether the party's size is set by the highest level reached, not by the place itself.
    var levelCapped: Bool { !scenario.solo && !isTrial && !(scenario.maxParty > 6 && cap == scenario.maxParty) }

    /// The party you may take as filled figures, and the level at which one more place opens here.
    var capFigures: some View {
        let next = GroupRules.nextTier(after: model.topLevel).flatMap { $0.size <= scenario.maxParty ? $0 : nil }
        return HStack(spacing: 2) {
            ForEach(0..<min(6, scenario.maxParty), id: \.self) { i in
                Image(systemName: i < cap ? "person.fill" : "person")
                    .foregroundColor(i < cap ? .white : i == cap && next != nil ? .yellow.opacity(0.8) : .secondary.opacity(0.5))
            }
            Text("up to \(cap)").foregroundColor(.white.opacity(0.85)).padding(.leading, 6)
            Spacer()
            if let n = next { Text("+1 at level \(n.level)").foregroundColor(.yellow.opacity(0.8)) }
        }
        .font(.callout)
        .help(capLine)
    }

    var capLine: String {
        let top = model.topLevel
        if scenario.solo {
            let ward = scenario.wards.first.map { " \($0.name) comes with you and must live." } ?? ""
            return "A solo trial: one \(who(scenario)), nobody else, no helpers.\(ward) Nothing in it comes back once it is dead."
        }
        if isTrial { return "A \(scenario.classes.count == 2 ? "duo: two" : "trio: three") adventurers and no helpers. One seat each: \(who(scenario))." }
        if scenario.maxParty > 6 && cap == scenario.maxParty { return "Raid: up to \(cap) adventurers, one of each class. This one asks for \(World.rungAsks[scenario.id] ?? "everything")." }
        if scenario.maxParty > 6 {
            let why = model.raidLock(scenario) ?? "The raid is fought at level \(scenario.levels.lowerBound)."
            return "A raid for \(scenario.maxParty). \(why) Until then you can walk in with your group and read what is at the door; the dragon is not for a group."
        }
        let next = GroupRules.nextTier(after: top).map { " The next slot opens at level \($0.level)." } ?? ""
        return "Your highest character is level \(top), so you can take \(cap == 1 ? "one adventurer" : "up to \(cap)").\(next)"
    }
}

/// The one frame every panel wears: dark warm slate lit from above, a bronze edge, a hairline of
/// black outside it and a soft shadow, so panels sit on the zone instead of floating as grey boxes.
struct Plaque: ViewModifier {
    static let bronze = Color(red: 0.62, green: 0.5, blue: 0.3)
    var edge: Color = Plaque.bronze.opacity(0.7)
    var lineWidth: CGFloat = 1
    var radius: CGFloat = 6
    var fill = 0.86
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return content
            .background(
                ZStack {
                    shape.fill(LinearGradient(colors: [Color(red: 0.15, green: 0.13, blue: 0.11), Color(red: 0.06, green: 0.05, blue: 0.05)],
                                              startPoint: .top, endPoint: .bottom)).opacity(fill)
                    shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.12), .clear], startPoint: .top, endPoint: .center), lineWidth: 1).padding(1)
                })
            .overlay(shape.stroke(edge, lineWidth: lineWidth))
            .overlay(shape.stroke(Color.black.opacity(0.7), lineWidth: 1).padding(-lineWidth))
            .clipShape(RoundedRectangle(cornerRadius: radius + 1))
            .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
    }
}
extension View {
    func plaque(_ edge: Color = Plaque.bronze.opacity(0.7), lineWidth: CGFloat = 1, radius: CGFloat = 6, fill: Double = 0.86) -> some View {
        modifier(Plaque(edge: edge, lineWidth: lineWidth, radius: radius, fill: fill))
    }
}
