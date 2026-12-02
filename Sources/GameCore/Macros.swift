import Foundation

/// When a macro fires by itself. Each fires once, on the moment the condition becomes true.
public enum MacroTrigger: String, Codable, CaseIterable, Identifiable {
    case none, combatStart, combatEnd, attacked, lowHealth, lowMana
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .none: return "Only when I press it"
        case .combatStart: return "When combat starts"
        case .combatEnd: return "When combat ends"
        case .attacked: return "When a monster turns on me"
        case .lowHealth: return "When my health drops below 35%"
        case .lowMana: return "When my mana drops below 20%"
        }
    }
}

/// A player-written hotkey: a list of slash commands run in order for the character being driven.
public struct Macro: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var key: String              // one character, or empty for button-only
    public var trigger: MacroTrigger
    public var text: String             // commands separated by new lines or semicolons

    public init(name: String, key: String = "", trigger: MacroTrigger = .none, text: String) {
        self.name = name; self.key = key; self.trigger = trigger; self.text = text
    }

    public var lines: [String] {
        text.split(whereSeparator: { $0 == "\n" || $0 == ";" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    public static let help = """
        /assist [name]           target what the tank (or the named character) is fighting
        /target nearest | attacker | none | <name>
        /attack [on|off]         auto-attack (also /autoattack)
        /cast <ability> [on self | target | tank | <name>]
        /auto <ability> [on|off] auto-repeat an ability
        /scriptoff <ability> [on|off]   the script never casts it by itself
        /backup <ability> [on|off]      the script casts it only when nobody else who has it can
        /tactics full | support | manual | default   how much this character does when not driven
        /reserve <percent> | default    mana kept back from damage spells cast unasked
        /sit   /stand   /stop
        /duck [on|off]           breaks your cast; no spells until you stand
        /pause <seconds>
        /follow   /camp          party follows you / holds camp here
        /say <text>
        Commands run in order, one at a time: a /cast waits for the previous cast and its recovery, and walks into range if it has to. Ability names ignore case, spaces and hyphens.
        """
}

struct MacroRun {
    var lines: [String]
    var i = 0
    var waitUntil = 0.0
    var deadline = 0.0
}

enum MacroResult { case done, wait, fail(String?) }

extension Simulation {
    private func norm(_ s: String) -> String { s.lowercased().filter { $0.isLetter || $0.isNumber } }

    private func findCharacter(_ name: String) -> Actor? {
        let n = norm(name)
        return n.isEmpty ? nil : characters.first { norm($0.name).hasPrefix(n) }
    }

    private func findAnyone(_ name: String, near a: Actor) -> Actor? {
        let n = norm(name)
        if n.isEmpty { return nil }
        return actors.filter { $0.alive && norm($0.name).hasPrefix(n) }.min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
    }

    private func findAbility(_ name: String, for a: Actor) -> Ability? {
        let n = norm(name)
        if n.isEmpty { return nil }
        let known = a.abilities.compactMap { Abilities.all[$0] }
        return known.first { norm($0.name) == n || $0.id == n } ?? known.first { norm($0.name).hasPrefix(n) }
    }

    /// Fires trigger macros for the driven character on the step their condition becomes true.
    func checkTriggers() {
        guard let a = actor(controlled), a.alive, let macros = a.character?.macros, !macros.isEmpty else { trigActor = nil; return }
        let now: [MacroTrigger: Bool] = [
            .combatStart: partyInCombat,
            .combatEnd: !partyInCombat,
            .attacked: engaged.contains { $0.target == a.id && $0.ai == .combat },
            .lowHealth: a.hpPct < 35,
            .lowMana: a.maxMana > 0 && a.manaPct < 20,
        ]
        // Taking control of someone does not fire their triggers retroactively.
        if trigActor != a.id { trigActor = a.id; trigState = now; return }
        var lines: [String] = []
        for m in macros where m.trigger != .none && now[m.trigger] == true && trigState[m.trigger] != true { lines += m.lines }
        trigState = now
        guard !lines.isEmpty else { return }
        // A trigger never cuts off a hotkey you pressed: it queues up behind whatever is running.
        if var run = macroRuns[a.id] { run.lines += lines; macroRuns[a.id] = run } else { macroRuns[a.id] = MacroRun(lines: lines) }
    }

    /// Advances every running macro as far as it can go this step.
    func runMacros() {
        for id in macroRuns.keys.sorted() {
            guard var run = macroRuns[id], let a = actor(id), a.alive, a.id == controlled else { macroRuns[id] = nil; continue }
            var budget = 20
            lines: while run.i < run.lines.count && budget > 0 {
                budget -= 1
                if time < run.waitUntil { break }
                // One thing at a time: let a cast finish, or a walk into range arrive, before the next line.
                if a.cast != nil { break }
                if a.queued != nil {
                    if run.deadline == 0 { run.deadline = time + 12 }
                    if time <= run.deadline { break }
                    a.queued = nil; run.deadline = 0
                }
                let line = run.lines[run.i]
                switch macroLine(a, line, &run) {
                case .done:
                    run.i += 1; run.deadline = 0
                case .wait:
                    if run.deadline == 0 { run.deadline = time + 8 }
                    if time <= run.deadline { break lines }
                    say("\(line): gave up waiting.")
                    run.i += 1; run.deadline = 0
                case .fail(let why):
                    if let w = why { say("\(line): \(w)") }
                    run.i += 1; run.deadline = 0
                }
            }
            macroRuns[id] = run.i < run.lines.count ? run : nil
        }
    }

    func macroLine(_ a: Actor, _ line: String, _ run: inout MacroRun) -> MacroResult {
        var s = line
        if s.hasPrefix("/") { s.removeFirst() }
        let parts = s.split(separator: " ", maxSplits: 1).map(String.init)
        let cmd = parts.first?.lowercased() ?? ""
        let arg = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : ""
        let low = arg.lowercased()

        switch cmd {
        case "assist":
            var t: Actor?
            if arg.isEmpty { t = assist ?? actor(mainAssist?.target) }
            else if let w = findCharacter(arg) { t = actor(w.target) }
            else { return .fail("nobody here is called \(arg).") }
            if let x = t, !(x.alive && hostile(a, x)) { t = nil }
            guard let tt = t ?? assist, tt.alive, hostile(a, tt) else { return .fail("nothing to assist.") }
            apply(.target(a.id, tt.id))
            return .done

        case "target", "tar":
            switch low {
            case "none", "clear", "": apply(.target(a.id, nil))
            case "nearest":
                let foe = actors.filter { $0.alive && hostile(a, $0) && $0.pos.dist(a.pos) < 25 && map.sees(a.pos, $0.pos) }
                    .min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
                guard let f = foe else { return .fail("nothing nearby.") }
                apply(.target(a.id, f.id))
            case "attacker":
                guard let f = engaged.filter({ $0.target == a.id }).min(by: { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }) else { return .fail("nothing is attacking you.") }
                apply(.target(a.id, f.id))
            default:
                guard let f = findAnyone(arg, near: a) else { return .fail("nothing here is called \(arg).") }
                apply(.target(a.id, f.id))
            }
            return .done

        case "attack", "autoattack":
            let want = low != "off"
            if a.autoAttack != want { apply(.autoAttack(a.id)) }
            return .done

        case "sit":
            let want = low != "off"
            if a.sitting != want { apply(.sit(a.id)) }
            return .done

        case "duck":
            let want = low != "off"
            if a.ducking != want { apply(.duck(a.id)) }
            return .done

        case "stand":
            a.sitting = false; a.ducking = false; a.feigned = false
            return .done

        case "stop":
            apply(.stop(a.id))
            return .done

        case "pause":
            run.waitUntil = time + max(0, Double(arg) ?? 1)
            return .done

        case "follow": apply(.mode(.follow)); return .done
        case "camp", "hold": apply(.mode(.hold)); return .done

        case "say":
            say("\(a.name) says, '\(arg)'")
            return .done

        case "tactics":
            if low == "default" || low.isEmpty { apply(.tactics(a.id, nil)); return .done }
            guard let t = Tactics(rawValue: low) else { return .fail("tactics are full, support, manual or default.") }
            apply(.tactics(a.id, t))
            return .done

        case "reserve":
            if low == "default" || low.isEmpty { apply(.reserve(a.id, nil)); return .done }
            guard let n = Int(low.replacingOccurrences(of: "%", with: "")), (0...95).contains(n) else { return .fail("reserve is a percent from 0 to 95, or default.") }
            apply(.reserve(a.id, n))
            return .done

        case "scriptoff":
            var name = arg
            var want: Bool?
            if low.hasSuffix(" on") { want = true; name = String(arg.dropLast(3)) }
            else if low.hasSuffix(" off") { want = false; name = String(arg.dropLast(4)) }
            guard let ab = findAbility(name, for: a) else { return .fail("you do not know that ability.") }
            let cur = a.character?.scriptOff?.contains(ab.id) ?? false
            if (want ?? !cur) != cur { apply(.scriptOff(a.id, ab.id)) }
            return .done

        case "backup":
            var name = arg
            var want: Bool?
            if low.hasSuffix(" on") { want = true; name = String(arg.dropLast(3)) }
            else if low.hasSuffix(" off") { want = false; name = String(arg.dropLast(4)) }
            guard let ab = findAbility(name, for: a) else { return .fail("you do not know that ability.") }
            let cur = a.character?.scriptBackup?.contains(ab.id) ?? false
            if (want ?? !cur) != cur { apply(.scriptBackup(a.id, ab.id)) }
            return .done

        case "auto":
            var name = arg
            var want: Bool?
            if low.hasSuffix(" on") { want = true; name = String(arg.dropLast(3)) }
            else if low.hasSuffix(" off") { want = false; name = String(arg.dropLast(4)) }
            guard let ab = findAbility(name, for: a) else { return .fail("you do not know that ability.") }
            let cur = a.character?.autoUse?.contains(ab.id) ?? false
            if (want ?? !cur) != cur { apply(.autoUse(a.id, ab.id)) }
            return .done

        case "cast", "use", "do":
            var name = arg, who = ""
            if let r = arg.range(of: " on ", options: [.caseInsensitive, .backwards]) {
                name = String(arg[..<r.lowerBound]); who = String(arg[r.upperBound...])
            }
            guard let ab = findAbility(name, for: a) else { return .fail("you do not know that ability.") }
            if time < a.gcdAt { return .wait }
            let cd = cooldownLeft(a, ab)
            if cd > 6 { return .fail("not ready for another \(Int(cd)) seconds.") }
            if cd > 0 { return .wait }
            if a.mana < cost(a, ab) { return .fail("not enough mana.") }
            var tid: ActorID?
            switch norm(who) {
            case "": break
            case "self", "me", "myself": tid = a.id
            case "target": tid = a.target
            case "tank": tid = mainAssist?.id
            default:
                guard let w = findAnyone(who, near: a) else { return .fail("nothing here is called \(who).") }
                tid = w.id
            }
            let before = a.gcdAt
            apply(.cast(a.id, ab.id, tid))
            // Started casting, started walking into range, or went off instantly: all count.
            if a.cast != nil || a.queued != nil || a.gcdAt != before { return .done }
            return .fail(nil)       // apply() has already said why

        default:
            return .fail("unknown command.")
        }
    }
}
