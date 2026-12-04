import Combine
import GameCore
import SwiftUI

/// Choosing a class for a new adventurer. The list on the left is grouped by role; the page on the
/// right explains the class: its job, where it excels, why you might want one and what it costs.
/// Each class has one person who speaks for it: with autoplay on they explain themselves aloud as you
/// open their page, and theirs is the name offered for the recruit. It never moves on by itself.
struct RecruitSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var voice = Voice.shared
    @Binding var open: Bool
    @State var name = ClassKind.warrior.guide.name
    @State var cls: ClassKind = .warrior
    /// Read each class's pitch aloud when it is opened. Remembered between visits.
    @AppStorage("recruitAutoplay.v2") var autoplay = true
    /// How far through their pitch the speaker is, while it is being read.
    @State var heard: Double?

    private let tick = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private var order: [ClassKind] { ClassKind.offered(first: model.save.roster.isEmpty).flatMap { $0.1 } }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            HStack(alignment: .top, spacing: 0) {
                classList.frame(width: 240).background(Color.black.opacity(0.2))
                Divider()
                ClassPage(cls: cls, progress: heard).id(cls)
            }
            Divider()
            footer
        }
        .frame(width: 960, height: 680)
        .onReceive(tick) { _ in heard = Voice.shared.progress.flatMap { $0.id == cls.guide.pitchLine.id ? $0.part : nil } }
        .onAppear { if autoplay { say() } }
        .onChange(of: cls) { [cls] k in
            // The name follows the class until the player has typed one of their own.
            if trimmed.isEmpty || trimmed == cls.guide.name { name = k.guide.name }
            if autoplay { say() } else { Voice.shared.stop() }
        }
        .onAppear { if !order.contains(cls), let k = order.first { cls = k }; if trimmed.isEmpty || ClassKind.allCases.contains(where: { $0.guide.name == trimmed }) { name = cls.guide.name } }
        .onChange(of: autoplay) { on in if on { say() } else { Voice.shared.stop() } }
        .onDisappear { Voice.shared.stop() }
    }

    // MARK: Parts

    var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.save.roster.isEmpty ? "Choose your first adventurer" : "Recruit an adventurer").font(.title2).bold()
                Text("Fourteen classes, five jobs. Every class can reach the end; what differs is how it gets there.")
                    .font(.callout).foregroundColor(.secondary)
            }
            Spacer()
            HStack(spacing: 8) {
                Button { go(-1) } label: { Image(systemName: "chevron.left") }.help("Previous class")
                Button { go(1) } label: { Image(systemName: "chevron.right") }.help("Next class")
                Button { if voice.talking { Voice.shared.stop() } else { say() } } label: { Image(systemName: voice.talking ? "speaker.slash.fill" : "speaker.wave.2.fill") }
                    .help(voice.talking ? "Stop the voice" : "Hear \(cls.guide.name) explain the \(cls.info.name.lowercased())")
                    .disabled(!Voice.shared.has(cls.guide.pitchLine.id))
                Toggle(isOn: $autoplay) { Label("Autoplay", systemImage: autoplay ? "play.circle.fill" : "play.circle") }
                    .toggleStyle(.switch)
                    .help("Have each class's adventurer explain themselves as you open their page.")
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
    }

    var classList: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(ClassKind.offered(first: model.save.roster.isEmpty), id: \.0) { role, kinds in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(role.rawValue.uppercased()).font(.caption2).bold().foregroundColor(.secondary)
                                .padding(.leading, 6).help(role.blurb)
                            ForEach(kinds) { k in row(k).id(k) }
                        }
                    }
                }
                .padding(10)
            }
            .onChange(of: cls) { k in withAnimation { scroll.scrollTo(k) } }
        }
    }

    func row(_ k: ClassKind) -> some View {
        Button { cls = k } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 3).fill(color(k.info.color)).frame(width: 6, height: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(k.info.name).bold()
                    Text("\(k.info.armor.label) · \(k.info.mpl > 0 ? "caster" : "no mana")").font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                if model.save.roster.contains(where: { $0.cls == k }) {
                    Image(systemName: "person.fill.checkmark").font(.caption).foregroundColor(.secondary)
                        .help("Already in your guild")
                }
            }
            .padding(.vertical, 4).padding(.horizontal, 6)
            .background(cls == k ? color(k.info.color).opacity(0.28) : Color.clear)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(cls == k ? color(k.info.color).opacity(0.7) : .clear))
            .cornerRadius(6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    var footer: some View {
        HStack(spacing: 12) {
            TextField("Name your \(cls.info.name.lowercased())", text: $name).textFieldStyle(.roundedBorder).frame(width: 200)
                .help("\(cls.guide.name) is the name they come with. Type another if you like.")
            Text(held ? "You already have a \(cls.info.name.lowercased()). The guild takes one of each class." :
                 model.save.roster.isEmpty ? "Starts at level 1, alone. A second companion joins at level 6." :
                 "Joins at level 1. Take a veteran along as a helper to buff and heal them while they catch up.")
                .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Cancel") { open = false }.keyboardShortcut(.cancelAction)
            Button("Recruit \(cls.info.name)") { recruit() }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty || held)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
    }

    // MARK: Narration

    func go(_ d: Int) {
        let i = order.firstIndex(of: cls) ?? 0
        cls = order[(i + d + order.count) % order.count]
    }

    func say() { Voice.shared.speak([cls.guide.pitchLine.id]) }

    /// A picture of the recruit screen showing one class, for looking at it without opening the game.
    static func writeShot(_ k: ClassKind, to path: String) {
        let model = AppModel()
        let size = CGSize(width: 960, height: 680)
        let host = NSHostingView(rootView: RecruitSheet(open: .constant(true), cls: k)
            .environmentObject(model).preferredColorScheme(.dark).background(Color(white: 0.14)))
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

    /// One of each class in a guild (to-do 57).
    var held: Bool { model.save.roster.contains { $0.cls == cls } }
    var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    func recruit() {
        Voice.shared.stop()
        guard !held else { return }
        let c = Character(name: trimmed, cls: cls)
        model.save.roster.append(c)
        model.selected = c.id
        model.persist()
        open = false
    }
}

/// One class explained.
struct ClassPage: View {
    let cls: ClassKind
    /// How far the speaker is through this class's pitch, while it is being read.
    let progress: Double?

    var info: ClassInfo { cls.info }
    var guide: ClassGuide { cls.guide }
    var tint: Color { color(info.color) }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { g in
                Rectangle().fill(tint).frame(width: g.size.width * (progress ?? 0))
            }.frame(height: 3).background(Color.white.opacity(progress == nil ? 0 : 0.06))
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    title
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(guide.name).font(.headline).foregroundColor(tint)
                            Text(guide.about).font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Text("\u{201C}\(guide.pitch)\u{201D}").font(.title3).italic().fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, 12)
                    .overlay(alignment: .leading) { Rectangle().fill(tint.opacity(0.7)).frame(width: 3) }
                    HStack(alignment: .top, spacing: 20) {
                        VStack(alignment: .leading, spacing: 14) {
                            section("Where they excel") {
                                VStack(alignment: .leading, spacing: 5) {
                                    ForEach(guide.excels, id: \.self) { e in
                                        Label { Text(e) } icon: { Image(systemName: "checkmark.circle.fill").foregroundColor(tint) }
                                    }
                                }
                            }
                            section("Why play one") { Text(guide.why).fixedSize(horizontal: false, vertical: true) }
                            section("The catch") {
                                Label { Text(guide.careful).fixedSize(horizontal: false, vertical: true) }
                                    icon: { Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange) }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(alignment: .leading, spacing: 14) {
                            section("At a glance") { ratings }
                            section("Kit") { kit }
                        }
                        .frame(width: 250)
                    }
                    section("Abilities by level") { abilities }
                }
                .padding(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [tint.opacity(0.12), .clear], startPoint: .top, endPoint: .center))
    }

    var title: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(info.name).font(.system(size: 30, weight: .bold)).foregroundColor(tint)
            Text(info.short).font(.caption).bold().foregroundColor(.secondary)
            Spacer()
            Text(guide.role.rawValue).font(.callout).bold()
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Capsule().fill(tint.opacity(0.25)))
                .help(guide.role.blurb)
        }
    }

    func section<C: View>(_ head: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(head.uppercased()).font(.caption).bold().foregroundColor(.secondary)
            content()
        }
    }

    var ratings: some View {
        VStack(alignment: .leading, spacing: 6) {
            pips("Alone, early on", guide.solo, "How well it fights by itself in the first levels, before companions join.")
            pips("In a full group", guide.group, "How much a group of six wants one.")
            pips("Easy to play", guide.ease, "How forgiving it is: five is simple, one asks for close attention.")
        }
    }

    func pips(_ label: String, _ n: Int, _ help: String) -> some View {
        HStack {
            Text(label).font(.callout)
            Spacer()
            HStack(spacing: 3) {
                ForEach(0..<5, id: \.self) { i in
                    Circle().fill(i < n ? tint : Color.white.opacity(0.15)).frame(width: 9, height: 9)
                }
            }
        }
        .help(help)
    }

    var kit: some View {
        VStack(alignment: .leading, spacing: 4) {
            fact("Armor", info.armor.label + (info.shield ? " and shield" : ""))
            fact("Hit points", rate(info.hpl, ClassKind.allCases.map { $0.info.hpl }))
            fact("Mana", info.mpl > 0 ? "\(rate(info.mpl, ClassKind.allCases.map { $0.info.mpl })), \(info.castStat?.label ?? "")" : "None")
            fact("Fights", info.stance == .melee ? "Up close" : "From range")
            fact("Weapons", info.weapons.map { $0.rawValue.capitalized }.joined(separator: ", "))
            HStack(spacing: 8) {
                ForEach(Stat.allCases) { s in
                    VStack(spacing: 0) {
                        Text("\(cls.start[s])").font(.caption).bold().monospacedDigit()
                        Text(s.label).font(.system(size: 9)).foregroundColor(.secondary)
                    }
                }
            }
            .padding(.top, 4)
            .help("Starting stats")
        }
    }

    func fact(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).foregroundColor(.secondary).frame(width: 78, alignment: .leading)
            Text(v).fixedSize(horizontal: false, vertical: true)
        }
        .font(.callout)
    }

    /// Where a number sits among every class's: highest, high, average, low or lowest.
    func rate(_ v: Double, _ all: [Double]) -> String {
        let xs = all.filter { $0 > 0 }
        guard let lo = xs.min(), let hi = xs.max(), hi > lo else { return "Average" }
        if v >= hi { return "Highest" }
        if v <= lo { return "Lowest" }
        let f = (v - lo) / (hi - lo)
        return f > 0.6 ? "High" : f > 0.3 ? "Average" : "Low"
    }

    var abilities: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 4) {
            ForEach(info.abilities, id: \.0) { id, lv in
                if let ab = Abilities.all[id] {
                    HStack(spacing: 6) {
                        Text("\(lv)").font(.caption).bold().monospacedDigit().foregroundColor(.secondary).frame(width: 20, alignment: .trailing)
                        Text(ab.resolved(level: lv, cls: cls).name).font(.callout).lineLimit(1)
                    }
                    .help(ab.desc)
                }
            }
        }
    }
}
