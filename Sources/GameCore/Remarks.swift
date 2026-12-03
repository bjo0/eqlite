import Foundation

/// Something one or two of the adventurers say when a run of a zone ends, shown on the card that
/// sums it up (to-do 65). Each is tied to what happened and to who was there, and is heard once in
/// a save: when nothing unheard fits, nobody speaks. The lines are in `RemarkLines.swift`, written
/// against `docs/writers-guide.md`.
public struct Remark: Identifiable {
    /// What can call a line.
    public enum Event: String, CaseIterable {
        case win            // the zone was won, or left alive after a fair hunt (five kills or more)
        case flawless       // won by two or more, and nobody fell
        case narrow         // won with most of the party down or nearly so
        case wipe           // everyone died, outside a trial: one line at most, and a rueful one
        case trialLost      // a trial lost, where nothing was at stake
        case fell           // the speaker died on the way and the party did not
        case stood          // the speaker stayed up and somebody else (`about`, if given) did not
        case level          // `about` gained a level, or the speaker if nobody is named
        case drop           // something dropped that the speaker cannot use, and `about` (if given) can
        case home           // `about` was left in the hall, or anybody if nobody is named
        case firstZone      // the guild's first time in the place
    }

    public struct Said {
        public let who: ClassKind
        /// As it is performed: direction in brackets, as in `Assets/Voice/acting.txt`.
        public let directed: String
        /// As it is shown: the words alone.
        public var text: String {
            directed.replacingOccurrences(of: "\\[[^\\]]*\\]\\s*", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespaces)
        }
        /// The line as its speaker's recording, under the name the player has given them.
        public func spoken(name: String? = nil) -> Spoken {
            let s = who.guide.speaker
            return Spoken(id: Story.lineID(s, text), speaker: s, name: name ?? who.guide.name, text: text)
        }
    }

    public let event: Event
    /// One line is a remark; two or three are an exchange, and everyone in it has to have been there.
    public let said: [Said]
    public var about: ClassKind? = nil
    /// Only in scenarios whose id starts with this.
    public var zone: String? = nil
    /// A name for this remark, so that a later one in the same thread can wait for it (`after`).
    public var key: String? = nil
    /// The key of a remark that has to have been heard first.
    public var after: String? = nil

    /// The id of its first line, which is what a save remembers as heard.
    public var id: String { said[0].spoken().id }
    public var speakers: [ClassKind] { said.map { $0.who } }

    /// How particular it is: an exchange, a named subject and a named place each count, so that the
    /// lines that could be said anywhere are kept for when nothing else fits.
    var weight: Double {
        var w = 1.0
        if said.count > 1 { w += 3 }
        if about != nil { w += 1 }
        if zone != nil { w += 4 }
        if event != .win { w += 1 }
        return w
    }

    /// Whether this could be said after a run that went like `f`.
    public func fits(_ f: RemarkFacts) -> Bool {
        guard speakers.allSatisfy({ f.present.contains($0) }) else { return false }
        if let z = zone, !f.scenario.hasPrefix(z) { return false }
        let me = said[0].who
        let wiped = f.end == .lost && !f.trial
        switch event {
        case .win: return f.end == .won || (f.end == .left && zone == nil && f.kills >= 5)
        case .flawless: return f.end == .won && f.present.count > 1 && f.fell.isEmpty
        case .narrow: return f.end == .won && f.narrow
        case .wipe: return wiped
        case .trialLost: return f.end == .lost && f.trial
        case .fell: return !wiped && f.fell.contains(me)
        case .stood:
            guard !wiped, !f.fell.contains(me) else { return false }
            return about.map { f.fell.contains($0) && f.present.contains($0) } ?? !f.fell.isEmpty
        case .level: return !wiped && f.levelled.contains(about ?? me)
        case .drop:
            guard !wiped else { return false }
            return f.drops.contains { d in !d.usable(by: me) && (about.map { d.usable(by: $0) && f.roster.contains($0) } ?? true) }
        case .home: return !wiped && (about.map { f.home.contains($0) } ?? !f.home.isEmpty)
        case .firstZone: return f.first && f.end != .lost
        }
    }
}

/// What happened on a run, as far as a remark can turn on it.
public struct RemarkFacts {
    public enum End { case won, lost, left }
    public var scenario = ""
    public var trial = false
    public var end = End.left
    /// Who went, who died at least once, who gained a level, and who stayed in the hall.
    public var present: Set<ClassKind> = [], fell: Set<ClassKind> = [], levelled: Set<ClassKind> = [], home: Set<ClassKind> = []
    public var drops: [Item] = []
    public var kills = 0
    public var narrow = false
    public var first = false
    /// A death in the story, a loss that matters, a revelation: nobody says anything.
    public var grave = false
    public var roster: Set<ClassKind> { present.union(home) }
    public init() {}
}

public enum Remarks {
    /// How often a run that has something to say about it gets a remark, and how often a second.
    public static let chance = 0.6, second = 0.25

    /// The story beats after which the first thing said is plain (see the writers' guide, "Where
    /// humor does not go"): reading one of these, or finishing one of these quests, or the Open Sky.
    static let graveFlags: Set<String> = ["used.tusk2.cairn", "used.mire3.confession", "used.ember2.slate", "used.spine1.cairn",
                                          "used.spine2.lintel", "used.spine3.link", "end.kept", "end.given", "end.cold", "end.returned"]
    static let graveQuests: Set<String> = ["cairn", "ledger", "greymane", "restless", "firstfire"]
    static let graveZones: Set<String> = ["spine3"]

    /// Whether this run touched something no remark should follow.
    public static func grave(scenario: String, before: QuestLog, after: QuestLog) -> Bool {
        if graveZones.contains(scenario) { return true }
        if after.flags.contains(where: { graveFlags.contains($0) && !before.flags.contains($0) }) { return true }
        return after.done.contains { graveQuests.contains($0) && !before.done.contains($0) }
    }

    /// What a remark can turn on, read off a run that has just ended. `won` is the app's sense of it
    /// (the objective dead, even if the party stayed on); `levelled` and `loot` are what the run
    /// gave; `before` is the story as it stood going in.
    public static func facts(of sim: Simulation, won: Bool, roster: [Character], levelled: Set<ClassKind>, loot: [Item],
                             firstVisit: Bool, before: QuestLog) -> RemarkFacts {
        var f = RemarkFacts()
        let went = sim.resultCharacters(), wiped = sim.outcome == .defeat
        f.scenario = sim.scenario.id
        f.trial = !sim.scenario.classes.isEmpty
        f.end = won ? .won : wiped ? .lost : .left
        f.present = Set(went.map { $0.cls })
        f.fell = Set(went.filter { sim.fell.contains($0.id) }.map { $0.cls })
        f.levelled = levelled
        f.home = Set(roster.map { $0.cls }).subtracting(f.present)
        f.drops = wiped ? [] : loot
        f.kills = sim.kills
        f.narrow = won && sim.closeCall
        f.first = firstVisit
        f.grave = grave(scenario: sim.scenario.id, before: before, after: sim.quests)
        return f
    }

    /// What is said after a run: nothing, a remark, or now and then two. `heard` is every remark
    /// this save has already had.
    public static func pick(_ f: RemarkFacts, heard: Set<String>, rng: inout RNG) -> [Remark] {
        guard !f.grave else { return [] }
        var open = all.filter { r in
            !heard.contains(r.id) && r.fits(f) && (r.after.map { k in keyed[k].map { heard.contains($0) } ?? false } ?? true)
        }
        guard !open.isEmpty, rng.chance(chance) else { return [] }
        func draw() -> Remark? {
            let total = open.reduce(0) { $0 + $1.weight }
            guard total > 0 else { return nil }
            var x = rng.unit() * total
            for r in open { x -= r.weight; if x <= 0 { return r } }
            return open.last
        }
        guard let one = draw() else { return [] }
        // A wipe gets one line and no more. Otherwise a second may follow, from someone else and
        // about something else.
        guard one.event != .wipe, rng.chance(second) else { return [one] }
        open.removeAll { $0.event == one.event || !Set($0.speakers).isDisjoint(with: one.speakers) }
        return [one] + (draw().map { [$0] } ?? [])
    }

    /// The id of each remark that has a key.
    static let keyed: [String: String] = Dictionary(all.compactMap { r in r.key.map { ($0, r.id) } }, uniquingKeysWith: { a, _ in a })

    /// Every line, as it would be recorded.
    public static func script() -> [Spoken] { all.flatMap { $0.said.map { $0.spoken() } } }

    /// Lines that point at nothing, repeat one another or break the guide's hard rules. Empty when all is well.
    public static func problems() -> [String] {
        var bad: [String] = [], ids = Set<String>(), lineIDs = Set<String>()
        let names = ClassKind.allCases.map { $0.guide.name.lowercased() }
        for r in all {
            let first = r.said[0].text
            if !ids.insert(r.id).inserted { bad.append("remark twice: \(first)") }
            if r.said.count > 3 { bad.append("an exchange of more than three lines: \(first)") }
            if let a = r.about, r.said[0].who == a, r.event != .level { bad.append("speaker is their own subject: \(first)") }
            if let a = r.after, keyed[a] == nil { bad.append("waits for '\(a)', which is nothing: \(first)") }
            if r.event == .wipe && r.said.count > 1 { bad.append("a wipe gets one line: \(first)") }
            if let z = r.zone, World.scenario(z) == nil, !World.zones.contains(where: { $0.scenarios.contains { $0.id.hasPrefix(z) } }) {
                bad.append("no such place '\(z)': \(first)")
            }
            for s in r.said {
                let t = s.text, low = t.lowercased()
                if !lineIDs.insert(s.spoken().id).inserted { bad.append("line twice: \(t)") }
                if t.isEmpty { bad.append("an empty line for \(s.who.guide.name)") }
                if !s.directed.hasPrefix("[") { bad.append("no direction: \(t)") }
                if t.split(separator: " ").count > 20 { bad.append("more than twenty words: \(t)") }
                if t.contains("!") { bad.append("an exclamation mark: \(t)") }
                // The player can rename anyone, so nobody is called by name aloud.
                let said = low.split(whereSeparator: { !$0.isLetter }).map(String.init)
                for n in names where said.contains(n) { bad.append("says the name \(n): \(t)") }
            }
        }
        for e in Remark.Event.allCases where !all.contains(where: { $0.event == e }) { bad.append("no line for the event \(e.rawValue)") }
        // Alone at the start, a class can only be heard through lines of its own.
        for k in ClassKind.allCases { for e in Remark.Event.allCases where soloEvents.contains(e) {
            if !all.contains(where: { $0.said.count == 1 && $0.said[0].who == k && $0.event == e && $0.zone == nil && $0.after == nil }) {
                bad.append("\(k.guide.name) has no line alone for \(e.rawValue)")
            }
        } }
        return bad
    }

    /// Events an adventurer out alone can meet, so each of the fourteen needs a line of their own for each.
    static let soloEvents: Set<Remark.Event> = [.win, .narrow, .wipe, .trialLost, .level, .firstZone]
}
