import AppKit
import GameCore
import SwiftUI

/// One save on disk: a guild, its name, and when it was last played. Each is a file of its own in
/// Application Support/Counted/saves, so they can be copied, backed up or thrown away by hand.
struct SaveSlot: Codable, Identifiable {
    var id = UUID()
    var name: String
    var saved = Date()
    var data = SaveData()
    /// When this was set aside as a waypoint: a copy kept as it stood, to start again from. A
    /// waypoint is never played itself; playing from it opens a fresh copy. Nil for a save in play.
    var kept: Date?

    /// Application Support/Counted. The game was called Train to Zone until December 2026: the
    /// first time it runs under the new name, the old folder is copied across (and left where it
    /// was, as a backup) and the old settings are carried over.
    static let home: URL = {
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("Counted")
        let old = support.appendingPathComponent("TrainToZone")
        if !fm.fileExists(atPath: dir.path), fm.fileExists(atPath: old.path) {
            try? fm.copyItem(at: old, to: dir)
            let d = UserDefaults.standard
            for (k, v) in d.persistentDomain(forName: "local.traintozone") ?? [:] where d.object(forKey: k) == nil { d.set(v, forKey: k) }
        }
        return dir
    }()

    static var folder: URL {
        let dir = home.appendingPathComponent("saves")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var url: URL { SaveSlot.folder.appendingPathComponent(id.uuidString + ".json") }

    func write() {
        if let d = try? JSONEncoder().encode(self) { try? d.write(to: url, options: .atomic) }
    }

    /// Every save, most recently played first. The single save from before there were several is
    /// copied in as the first one; the old file is left where it was.
    static func readAll() -> [SaveSlot] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        var all = files.filter { $0.pathExtension == "json" }.compactMap { u in
            (try? Data(contentsOf: u)).flatMap { try? JSONDecoder().decode(SaveSlot.self, from: $0) }
        }
        if all.isEmpty {
            let old = folder.deletingLastPathComponent().appendingPathComponent("save.json")
            if let d = try? Data(contentsOf: old), let s = try? JSONDecoder().decode(SaveData.self, from: d) {
                var slot = SaveSlot(name: "First guild", data: s)
                if let when = (try? old.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate { slot.saved = when }
                slot.write()
                all = [slot]
            }
        }
        return all.sorted { $0.saved > $1.saved }
    }

    /// Brings a save written by an older version of the game up to date.
    static func upgraded(_ s: SaveData) -> SaveData {
        var save = s
        // Saves from when levels granted stat points: keep what was placed, drop any unplaced excess.
        for i in save.roster.indices {
            save.roster[i].rebase()
            save.roster[i].unspent = max(0, min(save.roster[i].unspent, Character.creationPoints - save.roster[i].placedPoints))
            save.roster[i].autoSpend()      // to-do 81: points nobody placed go where the class wants them
            save.roster[i].upgradeHealScript(); save.roster[i].upgradeTapScript(); save.roster[i].upgradeDotScript(); save.roster[i].upgradeRootScript()
        }
        return save
    }
}

extension AppModel {
    /// Leave the save being played and open another. Nothing is lost: every change is written as it is made.
    func play(_ id: UUID) {
        if slots.first(where: { $0.id == id })?.kept != nil { return }      // a waypoint is only ever copied
        if id != slotID, let s = slots.first(where: { $0.id == id }) {
            Voice.shared.stop()
            slotID = id
            save = SaveSlot.upgraded(s.data)
            selected = save.roster.first?.id
            hintClosed = nil; hintSpoken = nil; goTo = nil; found = []
        }
        UserDefaults.standard.set(slotID.uuidString, forKey: "currentSave")
        talk = nil; note = nil; journal = false
        screen = .guild
        tune()
        say("scene", "intro")       // Edda's greeting, once, to a guild that has not started yet
    }

    /// A name no other save has: the one asked for, or that with a number after it.
    private func free(_ want: String) -> String {
        var name = want, n = 2
        while slots.contains(where: { $0.name == name }) { name = "\(want) \(n)"; n += 1 }
        return name
    }

    @discardableResult
    func newSlot() -> UUID {
        let s = SaveSlot(name: free("New guild"))
        s.write()
        slots.insert(s, at: 0)
        return s.id
    }

    /// A second save holding exactly what this one holds now, listed just under it.
    @discardableResult
    func copySlot(_ id: UUID) -> UUID? {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return nil }
        var s = slots[i]
        s.id = UUID()
        s.name = free(s.name + " copy")
        s.kept = nil
        s.write()
        slots.insert(s, at: i + 1)
        return s.id
    }

    /// The name offered for a waypoint taken now: the save's name and how far it has come.
    var waypointName: String {
        save.roster.isEmpty ? "\(slotName), at the start" : "\(slotName), level \(topLevel)"
    }

    /// Sets aside a copy of the save being played, as it stands this moment, without leaving it.
    @discardableResult
    func keepWaypoint(named name: String) -> UUID? {
        persist()
        guard let i = slots.firstIndex(where: { $0.id == slotID }) else { return nil }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var s = slots[i]
        s.id = UUID()
        s.name = free(String((name.isEmpty ? waypointName : name).prefix(40)))
        s.kept = Date()
        s.write()
        slots.insert(s, at: i + 1)
        return s.id
    }

    /// Starts again from a waypoint: a fresh save holding what the waypoint holds, opened for play.
    /// The waypoint stays as it was, to be started from again.
    func playFrom(_ id: UUID) {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return }
        var s = slots[i]
        s.id = UUID()
        s.name = free(String("From \(s.name)".prefix(40)))
        s.kept = nil
        s.saved = Date()
        s.write()
        slots.insert(s, at: 0)
        play(s.id)
    }

    func renameSlot(_ id: UUID, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = slots.firstIndex(where: { $0.id == id }) else { return }
        slots[i].name = String(name.prefix(40))
        slots[i].write()
    }

    /// Moves the save's file to the Trash. If it was the one being played, the next on the list is
    /// opened in its place; if it was the only one, an empty one takes its place.
    func deleteSlot(_ id: UUID) {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return }
        let url = slots[i].url
        if (try? FileManager.default.trashItem(at: url, resultingItemURL: nil)) == nil { try? FileManager.default.removeItem(at: url) }
        slots.remove(at: i)
        if !slots.contains(where: { $0.kept == nil }) { newSlot() }     // waypoints alone are nothing to play
        guard id == slotID else { return }
        let next = slots[i...].first { $0.kept == nil } ?? slots.first { $0.kept == nil }!
        slotID = next.id
        save = SaveSlot.upgraded(next.data)
        selected = save.roster.first?.id
        hintClosed = nil; hintSpoken = nil; goTo = nil; found = []
        UserDefaults.standard.set(slotID.uuidString, forKey: "currentSave")
    }
}

/// The small buttons on a save's card.
struct CardButton: ButtonStyle {
    var danger = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(danger ? Color(red: 1, green: 0.5, blue: 0.45) : .white.opacity(0.9))
            .padding(.horizontal, 10).frame(height: 28)
            .background(Color.white.opacity(configuration.isPressed ? 0.2 : 0.09))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke((danger ? Color.red : Color.white).opacity(0.25), lineWidth: 1))
            .cornerRadius(6)
            .contentShape(Rectangle())
    }
}

/// The list of saves: play one, start one, copy one, name one, throw one away, start again from a waypoint. The game opens on
/// the save played last; the guild hall has a button that leads here.
struct SavesView: View {
    @EnvironmentObject var model: AppModel
    @State private var renaming: UUID?
    @State private var draft = ""
    @State private var deleting: SaveSlot?
    @FocusState private var typing: Bool

    static let when: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; f.doesRelativeDateFormatting = true
        return f
    }()

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text("Counted").font(.largeTitle).bold()
                Text("Saves").font(.title3).foregroundColor(.secondary)
            }
            .padding(.top, 26)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(model.slots) { s in card(s) }
                    Button { begin(model.newSlot()) } label: {
                        Label("New save", systemImage: "plus")
                            .font(.system(size: 14, weight: .bold)).foregroundColor(.white.opacity(0.85))
                            .frame(maxWidth: .infinity).frame(height: 46)
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("An empty guild, beside the ones you have.")
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            .frame(maxWidth: 760)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.25))
        .confirmationDialog("Delete \u{201C}\(deleting?.name ?? "")\u{201D}?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            presenting: deleting) { s in
            Button("Move to Trash", role: .destructive) { model.deleteSlot(s.id) }
        } message: { s in
            Text(SavesView.summary(s) + ". Its file goes to the Trash, so it can be put back from there.")
        }
    }

    func begin(_ id: UUID) {
        renaming = id
        draft = model.slots.first { $0.id == id }?.name ?? ""
        typing = true
    }

    func commit() {
        if let id = renaming { model.renameSlot(id, to: draft) }
        renaming = nil
    }

    static func summary(_ s: SaveSlot) -> String {
        let r = s.data.roster
        guard !r.isEmpty else { return "No adventurers yet" }
        let top = r.map { $0.level }.max() ?? 1
        var parts = ["\(r.count) adventurer\(r.count == 1 ? "" : "s")", "highest level \(top)"]
        let n = s.data.cleared.count
        if n > 0 { parts.append("\(n) camp\(n == 1 ? "" : "s") cleared") }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder func card(_ s: SaveSlot) -> some View {
        let current = s.id == model.slotID
        let waypoint = s.kept != nil
        // The copy in the list is as it was last written; the one being played is ahead of it only in memory.
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    if renaming == s.id {
                        TextField("Name", text: $draft)
                            .textFieldStyle(.plain).font(.title3.bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.black.opacity(0.4)).cornerRadius(4)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.yellow.opacity(0.7), lineWidth: 1))
                            .frame(maxWidth: 300)
                            .focused($typing)
                            .onSubmit(commit)
                            .onExitCommand { renaming = nil }
                    } else {
                        Text(s.name).font(.title3).bold().lineLimit(1).layoutPriority(1)
                    }
                    if waypoint {
                        Text("WAYPOINT").font(.system(size: 9, weight: .bold)).kerning(0.5).foregroundColor(.black)
                            .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(Color(red: 0.55, green: 0.8, blue: 1)))
                            .fixedSize()
                            .help("A copy kept as it stood. Playing from it opens a fresh save and leaves this one as it is.")
                    }
                    if current {
                        Text("LAST PLAYED").font(.system(size: 9, weight: .bold)).kerning(0.5).foregroundColor(.black)
                            .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(Color(red: 1, green: 0.84, blue: 0.35)))
                            .fixedSize()
                    }
                }
                Text(SavesView.summary(s)).font(.callout).foregroundColor(.white.opacity(0.8)).lineLimit(1).fixedSize()
                if !s.data.roster.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(s.data.roster.sorted { $0.level > $1.level }.prefix(8)) { c in
                            HStack(spacing: 3) {
                                Circle().fill(color(c.cls.info.color)).frame(width: 8, height: 8)
                                Text("\(c.level)").font(.caption.monospacedDigit()).foregroundColor(.white.opacity(0.75))
                            }
                            .help("\(c.name), level \(c.level) \(c.cls.info.name.lowercased())")
                        }
                        if s.data.roster.count > 8 { Text("+\(s.data.roster.count - 8)").font(.caption).foregroundColor(.secondary) }
                    }
                }
                Text((waypoint ? "Kept " : "") + SavesView.when.string(from: s.kept ?? s.saved)).font(.caption).foregroundColor(.secondary)
            }
            .layoutPriority(1)      // the name and its line take the room they need before the spacer does
            Spacer(minLength: 8)
            if renaming == s.id {
                Button("Done", action: commit).buttonStyle(CardButton())
            } else {
                Button { begin(s.id) } label: { Label("Rename", systemImage: "pencil") }.buttonStyle(CardButton()).fixedSize()
                if !waypoint {
                    Button { if let id = model.copySlot(s.id) { begin(id) } } label: { Label("Copy", systemImage: "plus.square.on.square") }
                        .buttonStyle(CardButton()).fixedSize().help("A second save holding exactly what this one holds now.")
                }
                Button { deleting = s } label: { Label("Delete", systemImage: "trash") }.buttonStyle(CardButton(danger: true)).fixedSize()
                if waypoint {
                    Button { model.playFrom(s.id) } label: { Label("Play from here", systemImage: "arrow.uturn.backward") }
                        .buttonStyle(MajorButton()).frame(width: 180)
                        .help("Opens a fresh save holding what this waypoint holds. The waypoint stays, to start from again.")
                } else {
                    Button { model.play(s.id) } label: { Label("Play", systemImage: "play.fill") }
                        .buttonStyle(MajorButton(primary: current)).frame(width: 110)
                        .keyboardShortcut(current ? .defaultAction : nil)
                }
            }
        }
        .padding(14)
        .plaque(current ? Color(red: 1, green: 0.84, blue: 0.35).opacity(0.8) : waypoint ? Color(red: 0.55, green: 0.8, blue: 1).opacity(0.4) : Plaque.bronze.opacity(0.45), radius: 8, fill: waypoint ? 0.35 : 0.55)
    }

    /// A picture of this screen as it stands, for looking at it without opening the game.
    static func writeShot(to path: String) {
        let model = AppModel()
        let size = CGSize(width: 1180, height: 760)
        let host = NSHostingView(rootView: ZStack { Color(white: 0.12); SavesView() }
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
}
