import Foundation

// The story layer: who lives in town, what they say, what they ask of the guild, and what the
// guild has done about it. The content is in StoryContent.swift; this file is the machinery.

/// A test against the guild's quest log. Decides which line someone says and what is on offer.
public indirect enum Cond {
    case always
    case level(Int)            // the guild's highest character
    case fresh(String)         // quest never taken
    case active(String)
    case stage(String, Int)    // active, and at this step
    case ready(String)         // active, and everything in the step but the talking is done
    case done(String)
    case flag(String)
    case has(String, Int)      // quest items carried
    case not(Cond)
    case all([Cond])
    case any([Cond])
}

/// What saying something does.
public enum Deed {
    case start(String)
    case advance(String)       // the talk this step of the quest was waiting for has happened
    case flag(String)
    case give(String, Int)     // quest item
    case take(String, Int)
    case loot(String)          // a piece of equipment, by loot-table id, sent to the guild stash
}

/// One thing a person can say. `key` is "hail" for the greeting, otherwise the [bracketed] word
/// in someone's speech that leads to it. The first topic whose condition holds is the one used,
/// so the same word can get different answers as the story moves.
public struct Topic {
    public let key: String
    public let when: Cond
    public let ask: String?        // the player's own line, if it should be more than the word
    public let say: [String]       // paragraphs. "*like this*" is narration; "@id text" is someone else speaking
    public let deeds: [Deed]
    /// What the listener was meant to take away, in plain words: shown when the player asks for it
    /// (to-do 80). Never spoken. Written with `.plain("…")` straight after the topic.
    public var gist: String?
    public init(_ key: String, _ when: Cond = .always, ask: String? = nil, _ say: [String], _ deeds: [Deed] = []) {
        self.key = key; self.when = when; self.ask = ask; self.say = say; self.deeds = deeds
    }
    public func plain(_ gist: String) -> Topic { var t = self; t.gist = gist; return t }
    /// Long enough that it must have its plain words: a line or two said in passing explains itself.
    public var wantsPlain: Bool { say.joined(separator: " ").split(separator: " ").count > 25 }
}

public struct NPC: Identifiable {
    public let id: String, name: String, title: String
    public let color: UInt32
    public let inTown: Cond?       // nil: met only out in the world
    public let look: String        // what you see, in a sentence or two
    public let voice: String       // casting note for recorded or synthesized speech
    public let topics: [Topic]
}

public struct Objective {
    public enum Kind {
        case kill([String])        // monster template keys
        case collect(String)       // quest item id
        case flag(String)          // something done out in the world: an object used, a puzzle solved
        case talk(String)          // npc id
    }
    public let text: String
    public let kind: Kind
    public let count: Int
    public let scenario: String?
    public init(_ text: String, _ kind: Kind, _ count: Int = 1, in scenario: String? = nil) {
        self.text = text; self.kind = kind; self.count = count; self.scenario = scenario
    }
}

public struct QuestStage {
    public let journal: String
    public let goals: [Objective]
    public init(_ journal: String, _ goals: [Objective]) { self.journal = journal; self.goals = goals }
}

public struct Quest: Identifiable {
    public let id: String, name: String, giver: String
    public let level: Int
    public let stages: [QuestStage]
    public let closing: String         // journal entry once it is over
    public let xp: Double              // fraction of a level, for a character of the quest's level
    public let items: [String]         // loot-table ids
}

public struct QuestItem {
    public let id: String, name: String, blurb: String
    public let from: [String]          // monster template keys that carry it
    public let chance: Double
}

/// Something written down that the guild has read: the clues to puzzles are in these.
public struct Note {
    public let id: String, title: String, text: String
    /// Who is heard reading each paragraph (they are parted by a blank line): the narrator for what
    /// the thing looks like, and whoever wrote the words for the words themselves.
    public let by: [String]
    /// What the reader was meant to take away, in plain words (see `Topic.gist`).
    public var gist: String?
    public init(id: String, title: String, text: String, by: [String] = []) { self.id = id; self.title = title; self.text = text; self.by = by }
    public func plain(_ gist: String) -> Note { var n = self; n.gist = gist; return n }
    public var paragraphs: [String] { text.components(separatedBy: "\n\n") }
}

/// Everything the guild has done in the story. Saved with the game.
public struct QuestLog: Codable {
    public var stage: [String: Int] = [:]
    public var counts: [String: Int] = [:]
    public var done: [String] = []
    public var flags: [String] = []
    public var items: [String: Int] = [:]
    public var notes: [String] = []
    /// Rewards earned and not yet handed over (quests by id, and loose equipment by loot id).
    public var unpaid: [String] = []
    public var owed: [String] = []
    /// The group that last went out: quest experience goes to them.
    public var lastParty: [UUID] = []
    public init() {}

    public func has(_ flag: String) -> Bool { flags.contains(flag) }
    public mutating func set(_ flag: String) { if !flags.contains(flag) { flags.append(flag) } }
}

public struct Spoken: Identifiable {
    public let id: String          // stable for as long as the words are: the name of the voice file
    public let speaker: String     // npc id, or "narrator"
    public let name: String
    public let text: String
}

public enum Story {
    public static let npc: [String: NPC] = Dictionary(uniqueKeysWithValues: people.map { ($0.id, $0) })
    public static let quest: [String: Quest] = Dictionary(uniqueKeysWithValues: quests.map { ($0.id, $0) })
    public static let item: [String: QuestItem] = Dictionary(uniqueKeysWithValues: questItems.map { ($0.id, $0) })
    public static let note: [String: Note] = Dictionary(uniqueKeysWithValues: notes.map { ($0.id, $0) })

    // MARK: Conditions

    public static func test(_ c: Cond, _ log: QuestLog, level: Int) -> Bool {
        switch c {
        case .always: return true
        case .level(let n): return level >= n
        case .fresh(let q): return log.stage[q] == nil && !log.done.contains(q)
        case .active(let q): return log.stage[q] != nil
        case .stage(let q, let n): return log.stage[q] == n
        case .ready(let q):
            guard let s = log.stage[q], let quest = quest[q], s < quest.stages.count else { return false }
            let goals = quest.stages[s].goals
            var talks = false
            for (i, g) in goals.enumerated() {
                if case .talk = g.kind { talks = true; continue }
                if progress(quest, s, i, log) < g.count { return false }
            }
            return talks
        case .done(let q): return log.done.contains(q)
        case .flag(let f): return log.has(f)
        case .has(let i, let n): return (log.items[i] ?? 0) >= n
        case .not(let x): return !test(x, log, level: level)
        case .all(let xs): return xs.allSatisfy { test($0, log, level: level) }
        case .any(let xs): return xs.contains { test($0, log, level: level) }
        }
    }

    // MARK: Progress

    static func slot(_ q: String, _ s: Int, _ i: Int) -> String { "\(q)/\(s)/\(i)" }

    public static func progress(_ q: Quest, _ s: Int, _ i: Int, _ log: QuestLog) -> Int {
        let g = q.stages[s].goals[i]
        switch g.kind {
        case .kill, .talk: return min(g.count, log.counts[slot(q.id, s, i)] ?? 0)
        case .collect(let it): return min(g.count, log.items[it] ?? 0)
        case .flag(let f): return log.has(f) ? g.count : 0
        }
    }

    /// The goals the guild is working on right now, optionally only those that can be done in one place.
    public static func current(_ log: QuestLog, in scenario: String? = nil) -> [(quest: Quest, stage: Int, index: Int, goal: Objective, have: Int)] {
        var out: [(Quest, Int, Int, Objective, Int)] = []
        for q in quests {
            guard let s = log.stage[q.id], s < q.stages.count else { continue }
            for (i, g) in q.stages[s].goals.enumerated() {
                if let want = scenario, g.scenario != want { continue }
                out.append((q, s, i, g, progress(q, s, i, log)))
            }
        }
        return out
    }

    /// Moves every quest on as far as its goals allow. Returns what to tell the player.
    @discardableResult
    public static func settle(_ log: inout QuestLog) -> [String] {
        var news: [String] = []
        var moved = true
        // A quest that what the guild did has made impossible is closed without its reward.
        for (flag, q) in voids where log.has(flag) && log.stage[q] != nil {
            log.stage[q] = nil
            if !log.done.contains(q) { log.done.append(q) }
        }
        while moved {
            moved = false
            for q in quests {
                guard let s = log.stage[q.id] else { continue }
                let goals = q.stages[s].goals
                guard goals.indices.allSatisfy({ progress(q, s, $0, log) >= goals[$0].count }) else { continue }
                // What was gathered for this step is handed over with it.
                for g in goals { if case .collect(let it) = g.kind { log.items[it] = max(0, (log.items[it] ?? 0) - g.count) } }
                moved = true
                if s + 1 < q.stages.count {
                    log.stage[q.id] = s + 1
                    news.append("Journal: \(q.name) — \(q.stages[s + 1].goals.map { $0.text }.joined(separator: "; ")).")
                } else {
                    log.stage[q.id] = nil
                    log.done.append(q.id)
                    log.unpaid.append(q.id)
                    news.append("Quest complete: \(q.name).")
                }
            }
        }
        return news
    }

    /// A monster died. Counts it for any quest hunting its kind and rolls for anything a quest wants from it.
    public static func killed(_ key: String, in scenario: String, _ log: inout QuestLog, rng: inout RNG) -> [String] {
        var found: [Found] = []
        return killed(key, in: scenario, &log, rng: &rng, found: &found)
    }

    /// Something a quest asks for coming into the guild's hands: what, and how many of how many.
    public struct Found { public let name: String, quest: String, have: Int, need: Int }

    public static func killed(_ key: String, in scenario: String, _ log: inout QuestLog, rng: inout RNG, found: inout [Found]) -> [String] {
        var news: [String] = []
        for f in killFlags[key] ?? [] { log.set(f) }
        for c in current(log) {
            if let where_ = c.goal.scenario, where_ != scenario { continue }
            switch c.goal.kind {
            case .kill(let keys) where keys.contains(key) && c.have < c.goal.count:
                log.counts[slot(c.quest.id, c.stage, c.index)] = c.have + 1
                news.append("\(c.goal.text): \(c.have + 1)/\(c.goal.count)")
            case .collect(let id):
                guard let it = item[id], it.from.contains(key), (log.items[id] ?? 0) < c.goal.count, rng.chance(it.chance) else { continue }
                log.items[id] = (log.items[id] ?? 0) + 1
                news.append("You find \(it.name) (\(log.items[id]!)/\(c.goal.count)).")
                found.append(Found(name: it.name, quest: c.quest.name, have: log.items[id]!, need: c.goal.count))
            default: break
            }
        }
        return news + settle(&log)
    }

    // MARK: Business in town

    /// "?" when this person is waiting to hear how a quest went, "!" when they have work to offer, "" otherwise.
    public static func mark(_ n: NPC, _ log: QuestLog, level: Int) -> String {
        if current(log).contains(where: { c in if case .talk(n.id) = c.goal.kind { return test(.ready(c.quest.id), log, level: level) }; return false }) { return "?" }
        // Someone has work when a line of theirs that starts a quest could be said right now.
        // Not while they are holding it back for work of theirs already in hand (see `held`).
        if n.topics.contains(where: { t in t.deeds.contains { if case .start(let q) = $0 { return test(.fresh(q), log, level: level) }; return false } && test(t.when, log, level: level) && !held(n.id, t, log) }) { return "!" }
        return ""
    }

    /// Who is in town right now. People come to Fordwatch a few at a time, as the guild grows
    /// into the work they have (each one's `inTown`). Nobody leaves: someone you have met, someone
    /// whose work you have taken, and someone a quest sends you to speak to is always there.
    public static func inTown(_ log: QuestLog, level: Int) -> [NPC] {
        let wanted = Set(current(log).compactMap { c -> String? in if case .talk(let n) = c.goal.kind { return n }; return nil })
        return people.filter { n in
            guard let when = n.inTown else { return false }
            if test(when, log, level: level) || log.has("met." + n.id) || wanted.contains(n.id) { return true }
            return quests.contains { $0.giver == n.id && (log.stage[$0.id] != nil || log.done.contains($0.id)) }
        }
    }

    /// In town and not yet spoken to: a new face.
    public static func isNew(_ n: NPC, _ log: QuestLog) -> Bool { n.inTown != nil && !log.has("met." + n.id) }

    /// Everyone in town with something for the guild, and which mark they carry: "?" waiting to
    /// hear how it went, "!" has work, "+" newly arrived and not yet spoken to.
    public static func business(_ log: QuestLog, level: Int) -> [String: String] {
        var out: [String: String] = [:]
        for n in inTown(log, level: level) {
            let m = mark(n, log, level: level)
            if !m.isEmpty { out[n.id] = m } else if isNew(n, log) { out[n.id] = "+" }
        }
        return out
    }

    // MARK: Talking

    public static func reply(_ who: String, _ key: String, _ log: QuestLog, level: Int) -> Topic? {
        let k = key.lowercased()
        let fits = (npc[who]?.topics ?? []).filter { $0.key == k && test($0.when, log, level: level) }
        guard let first = fits.first, held(who, first, log) else { return fits.first }
        // A greeting that would lead into the offer gives way to the next greeting; anything else
        // gets the line that sends the guild back to the work in hand.
        if k == "hail" { return fits.first { !held(who, $0, log) } ?? first }
        return Topic(k, .always, ask: first.ask, [holding(who)])
    }

    // MARK: One quest at a time from each giver (to-do 85)

    /// The quests of this person's own that a line is an offer of: the ones it waits to be never taken.
    static func offered(_ who: String, _ c: Cond) -> [String] {
        switch c {
        case .fresh(let q): return quest[q]?.giver == who ? [q] : []
        case .all(let xs): return xs.flatMap { offered(who, $0) }
        default: return []
        }
    }

    /// Work this person gave that the guild is still carrying: taken and not yet handed in.
    public static func inHand(_ who: String, _ log: QuestLog) -> [Quest] {
        quests.filter { $0.giver == who && log.stage[$0.id] != nil }
    }

    /// A giver offers no new work while the guild is carrying an earlier piece of theirs. It is per
    /// giver: Edda holds hers, and Maren may still give hers.
    public static func held(_ who: String, _ t: Topic, _ log: QuestLog) -> Bool {
        !offered(who, t.when).isEmpty && !inHand(who, log).isEmpty
    }

    /// What a giver says in place of the offer, so that its absence is not taken for a fault.
    public static func holding(_ who: String) -> String { holdingLines[who] ?? holdingLines[""]! }

    public static let holdingLines: [String: String] = [
        "edda": "One thing at a time. It goes for work the same as for orcs. Finish what you've had from me, and then ask.",
        "pell": "You've an errand of mine still out. I don't load a second fare till the first is across. Come back when it's done.",
        "maren": "Not yet. You're still carrying the last thing I asked for, and I lose my place with two threads at once. Finish that one first, please.",
        "ilse": "You have work of mine in hand already. See it through. One office at a time is how anything is kept.",
        "hesk": "You've a job of mine half done. Finish it. Under that mountain, half done is how people get buried.",
        "sela": "One thing of mine at a time. Finish what I asked, and then come and ask again.",
        "": "Finish what I've already asked of you first. Then come back.",
    ]

    /// The [bracketed] words in what was just said that the listener can ask about.
    public static func keywords(in paragraphs: [String]) -> [String] {
        var out: [String] = []
        for p in paragraphs {
            var rest = Substring(p)
            while let a = rest.firstIndex(of: "["), let b = rest[a...].firstIndex(of: "]") {
                let k = rest[rest.index(after: a)..<b].lowercased()
                if !out.contains(k) { out.append(k) }
                rest = rest[rest.index(after: b)...]
            }
        }
        return out
    }

    /// A topic's paragraphs as lines with a speaker and an id to hang a voice recording on.
    public static func lines(_ who: String, _ t: Topic) -> [Spoken] {
        t.say.map { p in
            var speaker = who, text = p
            if p.hasPrefix("*") && p.hasSuffix("*") && p.filter({ $0 == "*" }).count == 2 { speaker = "narrator"; text = String(p.dropFirst().dropLast()) }
            else if p.hasPrefix("@"), let sp = p.firstIndex(of: " ") {
                speaker = String(p[p.index(after: p.startIndex)..<sp]); text = String(p[p.index(after: sp)...])
            }
            return Spoken(id: lineID(speaker, text), speaker: speaker, name: npc[speaker]?.name ?? "", text: text)
        }
    }

    /// The narrator's introduction of someone the guild has not spoken to before: who they are, then
    /// what there is to see of them. Said once, ahead of their first words.
    public static func introduction(_ who: String) -> [Spoken] {
        guard let n = npc[who], !n.name.isEmpty else { return [] }
        return ["\(n.name), \(n.title).", n.look].filter { !$0.isEmpty }
            .map { Spoken(id: lineID("narrator", $0), speaker: "narrator", name: "", text: $0) }
    }

    /// FNV-1a over speaker and words: the recording for a line stays matched to it until the line is rewritten.
    public static func lineID(_ speaker: String, _ text: String) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for b in (speaker + "|" + text).utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return speaker + "-" + String(h, radix: 16)
    }

    /// Carries out what a line does. Returns what to tell the player.
    public static func perform(_ deeds: [Deed], _ log: inout QuestLog) -> [String] {
        var news: [String] = []
        for d in deeds {
            switch d {
            case .start(let q):
                guard log.stage[q] == nil, !log.done.contains(q), let quest = quest[q] else { continue }
                log.stage[q] = 0
                news.append("New quest: \(quest.name).")
            case .advance(let q):
                guard let s = log.stage[q], let quest = quest[q] else { continue }
                for (i, g) in quest.stages[s].goals.enumerated() { if case .talk = g.kind { log.counts[slot(q, s, i)] = g.count } }
            case .flag(let f): log.set(f)
            case .give(let i, let n):
                log.items[i] = (log.items[i] ?? 0) + n
                if let it = item[i] { news.append("You receive \(it.name).") }
            case .take(let i, let n): log.items[i] = max(0, (log.items[i] ?? 0) - n)
            case .loot(let id): log.owed.append(id)
            }
        }
        return news + settle(&log)
    }

    public static func read(_ id: String, _ log: inout QuestLog) {
        if !log.notes.contains(id) { log.notes.append(id) }
    }

    /// A thing to read, as lines to be read aloud: one a paragraph, each in its writer's voice.
    public static func lines(_ n: Note) -> [Spoken] {
        n.paragraphs.enumerated().map { i, p in
            let who = i < n.by.count ? n.by[i] : "narrator"
            return Spoken(id: lineID(who, p), speaker: who, name: "", text: p)
        }
    }

    /// Every spoken line in the game: the script to hand to a voice actor or a speech model.
    public static func script() -> [Spoken] {
        var seen = Set<String>(), out: [Spoken] = []
        for p in people { for t in p.topics { for l in lines(p.id, t) where seen.insert(l.id).inserted { out.append(l) } } }
        for h in hints { out.append(Spoken(id: lineID(h.who, h.text), speaker: h.who, name: npc[h.who]?.name ?? "", text: h.text)) }
        for (who, text) in holdingLines.sorted(by: { $0.key < $1.key }) where !who.isEmpty { out.append(Spoken(id: lineID(who, text), speaker: who, name: npc[who]?.name ?? "", text: text)) }
        for n in notes { out += lines(n) }
        for c in chapters { out += lines(c.note) }
        for k in ClassKind.allCases { out.append(k.guide.pitchLine) }
        return out
    }

    /// Finds content that points at something that is not there. Empty when all is well.
    public static func problems() -> [String] {
        var bad: [String] = []
        for n in notes + chapters.map({ $0.note }) where n.by.count != n.paragraphs.count { bad.append("note \(n.id): \(n.paragraphs.count) paragraphs, \(n.by.count) voices") }
        for n in notes + chapters.map({ $0.note }) where n.gist == nil { bad.append("note \(n.id): no plain words") }
        for p in people where p.id != "scene" { for t in p.topics where t.gist == nil && t.wantsPlain { bad.append("\(p.id)/\(t.key): no plain words for \"\(t.say[0].prefix(40))\"") } }
        for g in people.flatMap({ $0.topics.compactMap { $0.gist } }) + (notes + chapters.map { $0.note }).compactMap({ $0.gist }) {
            if g.contains("[") || g.contains("*") { bad.append("plain words with markup: \(g.prefix(40))") }
            if g.split(separator: " ").count > 90 { bad.append("plain words too long: \(g.prefix(40))") }
        }
        for n in notes + chapters.map({ $0.note }) { for who in n.by where who != "narrator" && npc[who] == nil && !writers.contains(who) { bad.append("note \(n.id): unknown writer \(who)") } }
        for (_, q) in voids where quest[q] == nil { bad.append("void: no quest \(q)") }
        let mobs = Set(World.zones.flatMap { $0.scenarios.flatMap { $0.templates.keys } })
        var worldFlags = Set(killFlags.values.flatMap { $0 }), propTalk = Set<String>()
        for z in World.zones { for s in z.scenarios {
            let l = s.build()
            for p in l.props {
                worldFlags.insert("used." + p.id)
                if let n = p.note, note[n] == nil { bad.append("\(p.id): no note \(n)") }
                for a in p.acts { if case .flag(let f) = a { worldFlags.insert(f) } }
                if let t = p.talk { propTalk.insert(t); if npc[t] == nil { bad.append("\(p.id): nobody called \(t)") } }
                for a in p.acts { if case .item(let i) = a, item[i] == nil { bad.append("\(p.id): no quest item \(i)") }
                                  if case .loot(let i) = a, Loot.items[i] == nil { bad.append("\(p.id): no loot \(i)") }
                                  if case .spawn(let k, _, _) = a, s.templates[k] == nil { bad.append("\(p.id): no monster \(k)") } }
            }
            for z in l.puzzles {
                worldFlags.insert("solved." + z.id)
                for id in z.props where !l.props.contains(where: { $0.id == id }) { bad.append("\(z.id): no object \(id)") }
                for a in z.solve + z.fail { if case .flag(let f) = a { worldFlags.insert(f) } }
                for a in z.solve + z.fail { if case .open(let d) = a, !l.props.contains(where: { $0.id == d }) { bad.append("\(z.id): no door \(d)") }
                                            if case .loot(let i) = a, Loot.items[i] == nil { bad.append("\(z.id): no loot \(i)") }
                                            if case .item(let i) = a, item[i] == nil { bad.append("\(z.id): no quest item \(i)") }
                                            if case .note(let n) = a, note[n] == nil { bad.append("\(z.id): no note \(n)") }
                                            if case .spawn(let k, _, _) = a, s.templates[k] == nil { bad.append("\(z.id): no monster \(k)") } }
            }
        } }
        var talkFlags = Set<String>()
        for p in people { for t in p.topics { for d in t.deeds { if case .flag(let f) = d { talkFlags.insert(f) } } } }
        for q in quests {
            if npc[q.giver] == nil { bad.append("\(q.id): no giver \(q.giver)") }
            for i in q.items where Loot.items[i] == nil { bad.append("\(q.id): no reward \(i)") }
            var started = false
            for p in people { for t in p.topics { for d in t.deeds { if case .start(q.id) = d { started = true } } } }
            if !started { bad.append("\(q.id): nobody offers it") }
            for s in q.stages { for g in s.goals {
                if let sc = g.scenario, World.scenario(sc) == nil { bad.append("\(q.id): no place \(sc)") }
                switch g.kind {
                case .kill(let keys): for k in keys where !mobs.contains(k) { bad.append("\(q.id): no monster \(k)") }
                case .collect(let i): if item[i] == nil { bad.append("\(q.id): no quest item \(i)") }
                case .flag(let f): if !worldFlags.contains(f) && !talkFlags.contains(f) { bad.append("\(q.id): nothing sets \(f)") }
                case .talk(let n):
                    if npc[n] == nil { bad.append("\(q.id): nobody called \(n)") }
                    let hears = npc[n]?.topics.contains { t in t.deeds.contains { if case .advance(q.id) = $0 { return true }; return false } } ?? false
                    if !hears { bad.append("\(q.id): \(n) never takes the report") }
                }
            } }
        }
        for h in hints {
            if npc[h.who] == nil && h.who != "narrator" { bad.append("hint \(h.id): nobody called \(h.who)") }
            for a in h.has + h.lacks where Abilities.all[a] == nil { bad.append("hint \(h.id): no ability \(a)") }
            if case .sees(let keys) = h.when { for k in keys where !mobs.contains(k) { bad.append("hint \(h.id): no monster \(k)") } }
            if !(World.zones + World.trials).contains(where: { $0.scenarios.contains { $0.id.hasPrefix(h.place) } }) { bad.append("hint \(h.id): no place \(h.place)") }
        }
        for it in questItems { for k in it.from where !mobs.contains(k) { bad.append("\(it.id): no monster \(k)") } }
        for p in people {
            if p.id != "scene" && !p.topics.contains(where: { $0.key == "hail" }) { bad.append("\(p.id): no greeting") }
            if p.inTown == nil && !propTalk.contains(p.id) && p.id != "scene" { bad.append("\(p.id): cannot be met anywhere") }
            for t in p.topics {
                for k in keywords(in: t.say) where !p.topics.contains(where: { $0.key == k }) { bad.append("\(p.id): [\(k)] leads nowhere") }
                for l in lines(p.id, t) where l.speaker != "narrator" && npc[l.speaker] == nil { bad.append("\(p.id): unknown speaker \(l.speaker)") }
            }
        }
        return bad
    }
}
