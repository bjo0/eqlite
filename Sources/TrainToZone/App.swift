import AppKit
import GameCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        // Needed when launched as a bare executable (swift run) rather than from an app bundle.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
}

@main
struct TrainToZoneApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var model = AppModel()

    var body: some Scene {
        WindowGroup("Train to Zone") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 1180, minHeight: 760)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        switch model.screen {
        case .guild: GuildView()
        case .adventure: AdventureView()
        case .battle: BattleView()
        }
    }
}

func color(_ hex: UInt32) -> Color { Color(nsColor(hex)) }

struct Bar: View {
    let value: Double
    let color: Color
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.black.opacity(0.6))
                Rectangle().fill(color).frame(width: g.size.width * CGFloat(max(0, min(1, value))))
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 2))
    }
}

struct Panel<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.caption).bold().foregroundColor(.secondary)
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: Adventure selection

struct AdventureView: View {
    @EnvironmentObject var model: AppModel
    @State var scenarioID: String = World.zones[0].scenarios[0].id
    @State var party: [UUID] = []

    var scenario: Scenario { World.scenario(scenarioID) ?? World.zones[0].scenarios[0] }
    var cap: Int { model.partyCap(scenario) }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(World.zones) { z in
                        Panel(title: z.name) {
                            Text(z.blurb).font(.callout).foregroundColor(.secondary)
                            ForEach(z.scenarios) { s in
                                Button { scenarioID = s.id; party = Array(party.prefix(model.partyCap(s))) } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(s.name).bold()
                                            Text(s.blurb).font(.caption).foregroundColor(.secondary).multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing) {
                                            Text("Lv \(s.levels.lowerBound)–\(s.levels.upperBound)").font(.caption).monospacedDigit()
                                            Text(s.maxParty > 6 ? "raid of \(s.maxParty)" : "up to \(model.partyCap(s))").font(.caption2).foregroundColor(.secondary)
                                            if model.save.cleared.contains(s.id) { Text("cleared").font(.caption2).foregroundColor(.green) }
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
                Panel(title: "Party for \(scenario.name) — \(party.count)/\(cap)") {
                    Text(capLine).font(.caption).foregroundColor(.yellow).fixedSize(horizontal: false, vertical: true)
                    Text("Order matters: the first tank listed leads. Click to add or remove.").font(.caption).foregroundColor(.secondary)
                    ForEach(model.save.roster) { c in
                        let n = party.firstIndex(of: c.id)
                        Button {
                            if let i = n { party.remove(at: i) } else if party.count < cap { party.append(c.id) }
                        } label: {
                            HStack {
                                Text(n.map { "\($0 + 1)" } ?? " ").frame(width: 18).monospacedDigit()
                                Circle().fill(color(c.cls.info.color)).frame(width: 10, height: 10)
                                Text(c.name)
                                Spacer()
                                Text("\(c.level) \(c.cls.info.name)").foregroundColor(.secondary)
                            }
                            .padding(.vertical, 3).padding(.horizontal, 6)
                            .background(n != nil ? Color.accentColor.opacity(0.25) : Color.clear)
                            .cornerRadius(4)
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }
                HStack {
                    Button("Back") { model.screen = .guild }
                    Spacer()
                    Button("Enter \(scenario.name)") { model.startBattle(scenario, party: party) }
                        .keyboardShortcut(.defaultAction)
                        .disabled(party.isEmpty)
                }
                Spacer()
            }
            .frame(width: 380)
            .padding(14)
        }
        .onAppear { if party.isEmpty { party = Array(model.save.roster.sorted { $0.level > $1.level }.prefix(cap).map { $0.id }) } }
    }

    var capLine: String {
        let top = model.topLevel
        if scenario.maxParty > 6 && cap == scenario.maxParty { return "Raid: up to \(cap) adventurers." }
        let next = GroupRules.nextTier(after: top).map { " The next slot opens at level \($0.level)." } ?? ""
        return "Your highest character is level \(top), so you can take \(cap == 1 ? "one adventurer" : "up to \(cap)").\(next)"
    }
}
