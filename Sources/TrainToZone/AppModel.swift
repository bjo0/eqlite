import AppKit
import Combine
import GameCore
import SwiftUI

enum Screen { case guild, adventure, battle }

struct BattleSummary {
    let outcome: Outcome?
    let scenario: String
    let loot: [Item]
    let levels: [String]
    let kills: Int
}

final class AppModel: ObservableObject {
    @Published var save = SaveData()
    @Published var screen: Screen = .guild
    @Published var selected: UUID?
    @Published var battleTick = 0
    @Published var paused = false
    @Published var speed = 1.0
    @Published var summary: BattleSummary?
    @Published var muted = UserDefaults.standard.bool(forKey: "muted") {
        didSet { UserDefaults.standard.set(muted, forKey: "muted"); Audio.shared.muted = muted }
    }

    var sim: Simulation?
    var scene: BattleScene?
    private var keyMonitor: Any?
    private var before: [UUID: Int] = [:]

    private var saveURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("TrainToZone")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("save.json")
    }

    init() {
        if let d = try? Data(contentsOf: saveURL), let s = try? JSONDecoder().decode(SaveData.self, from: d) {
            save = s
        } else {
            // A classic starting group so there is something to play immediately.
            let starters: [(String, Race, ClassKind)] = [
                ("Brakka", .ogre, .warrior), ("Ione", .dwarf, .cleric), ("Vell", .highElf, .enchanter),
                ("Tam", .human, .monk), ("Oriss", .lorekin, .wizard), ("Fern", .woodElf, .druid),
            ]
            save.roster = starters.map { n, r, c in
                var ch = Character(name: n, race: r, cls: c)
                ch.autoSpend()
                return ch
            }
        }
        selected = save.roster.first?.id
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self = self, self.screen == .battle, self.summary == nil else { return e }
            return self.handleKey(e) ? nil : e
        }
    }

    func persist() {
        if let d = try? JSONEncoder().encode(save) { try? d.write(to: saveURL) }
    }

    var recruitLevel: Int {
        let top = save.roster.map { $0.level }.sorted(by: >).prefix(6)
        return max(1, top.min() ?? 1)
    }

    func index(of id: UUID?) -> Int? { save.roster.firstIndex { $0.id == id } }

    // MARK: Battle lifecycle

    func startBattle(_ s: Scenario, party: [UUID]) {
        let chars = party.compactMap { id in save.roster.first { $0.id == id } }
        guard !chars.isEmpty else { return }
        before = Dictionary(uniqueKeysWithValues: chars.map { ($0.id, $0.level) })
        let sim = Simulation(scenario: s, party: chars, seed: UInt64(Date().timeIntervalSince1970))
        self.sim = sim
        // Start in control of the first character.
        if let first = sim.characters.first { sim.enqueue(.control(first.id)) }
        scene = BattleScene(model: self, sim: sim)
        paused = false; speed = 1; summary = nil
        Audio.shared.muted = muted
        screen = .battle
    }

    /// Ends the run. Experience is always kept; loot is only kept if you walk out alive.
    func finishBattle() {
        guard let sim = sim else { return }
        let won = sim.outcome == .victory
        let wiped = sim.outcome == .defeat
        var levels: [String] = []
        for var c in sim.resultCharacters() {
            if wiped { c.xp = max(0, c.xp - c.xpToNext * 0.1) }
            if let i = index(of: c.id) {
                let old = before[c.id] ?? c.level
                if c.level > old { levels.append("\(c.name) reached level \(c.level)") }
                save.roster[i].level = c.level
                save.roster[i].xp = c.xp
                save.roster[i].unspent += c.unspent - save.roster[i].unspent
            }
        }
        if !wiped { save.stash.append(contentsOf: sim.loot) }
        if won && !save.cleared.contains(sim.scenario.id) { save.cleared.append(sim.scenario.id) }
        summary = BattleSummary(outcome: sim.outcome, scenario: sim.scenario.name, loot: wiped ? [] : sim.loot, levels: levels, kills: sim.kills)
        persist()
    }

    func leaveBattle() {
        sim = nil; scene = nil; summary = nil
        screen = .guild
    }

    // MARK: Input

    var controlled: Actor? { sim?.actor(sim?.controlled) }

    func cast(_ index: Int) {
        guard let sim = sim, let a = controlled, index < a.abilities.count else { return }
        sim.enqueue(.cast(a.id, a.abilities[index], scene?.hoverActor()?.id))
    }

    func cycleControl(_ dir: Int) {
        guard let sim = sim else { return }
        let chars = sim.characters.filter { $0.alive }
        guard !chars.isEmpty else { return }
        let i = chars.firstIndex { $0.id == sim.controlled } ?? 0
        sim.enqueue(.control(chars[(i + dir + chars.count) % chars.count].id))
    }

    func nextTarget() {
        guard let sim = sim, let a = controlled else { return }
        let foes = sim.actors.filter { $0.alive && sim.hostile(a, $0) && $0.pos.dist(a.pos) < 18 }
            .sorted { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        guard !foes.isEmpty else { return }
        let i = foes.firstIndex { $0.id == a.target }.map { ($0 + 1) % foes.count } ?? 0
        sim.enqueue(.target(a.id, foes[i].id))
    }

    func handleKey(_ e: NSEvent) -> Bool {
        guard let sim = sim else { return false }
        if e.modifierFlags.contains(.command) { return false }
        switch e.keyCode {
        case 49: paused.toggle(); return true                      // space
        case 48: nextTarget(); return true                         // tab
        case 53: if let a = controlled { sim.enqueue(.target(a.id, nil)) }; return true   // esc
        default: break
        }
        guard let ch = e.charactersIgnoringModifiers?.lowercased().first else { return false }
        if let d = ch.wholeNumberValue { cast(d == 0 ? 9 : d - 1); return true }
        switch ch {
        case "f": sim.enqueue(.mode(.follow))
        case "h": sim.enqueue(.mode(.hold))
        case "g": if let a = controlled, let t = a.target { sim.enqueue(.assist(t)) }
        case "s": if let a = controlled { sim.enqueue(.stop(a.id)) }
        case "x": if let a = controlled { sim.enqueue(.stand(a.id)) }
        case "q": cycleControl(-1)
        case "e": cycleControl(1)
        case "a": sim.enqueue(.control(nil))
        case "m": muted.toggle()
        case "=", "+": speed = min(4, speed * 2)
        case "-": speed = max(0.5, speed / 2)
        default: return false
        }
        return true
    }
}
