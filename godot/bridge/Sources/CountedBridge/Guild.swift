import Foundation
import GameCore
import SwiftGodot

typealias Hero = GameCore.Character

/// One save on disk: a guild, its name, and when it was last played. The same file the Mac game
/// writes, so a save can be carried from one to the other.
struct SaveSlot: Codable {
    var id = UUID()
    var name: String
    var saved = Date()
    var data = SaveData()
    /// When this was set aside as a waypoint (a copy kept as it stood). Nil for a save in play.
    var kept: Date?
}

/// What is remembered between sittings that is not part of any one save.
struct Settings: Codable {
    var currentSave: String?
    var lastScenario: String?
    var lastParty: [String]?
    var lastHelpers: [String]?
    /// Where the battle's panes have been dragged to: each one's name, and how far from its own place.
    var panes: [String: [Double]]?
}

/// The guild being played, outside of any screen: its save, the other saves beside it, and what a
/// battle does to it. Nothing here draws.
final class Guild {
    var save = SaveData()
    var slots: [SaveSlot] = []
    var slotID = UUID()
    var settings = Settings()
    let folder: URL
    /// How many saves were copied in from the Mac game the first time this ran.
    var imported = 0
    /// Each adventurer's level on the way into the battle now being fought.
    var before: [UUID: Int] = [:]
    /// The run just finished: whether it touched something grave, and whether it finished a quest.
    var lastGrave = false, lastBeat = false

    var slotName: String { slots.first { $0.id == slotID }?.name ?? "" }
    var topLevel: Int { save.roster.map { $0.level }.max() ?? 1 }
    var quests: QuestLog { save.story ?? QuestLog() }

    /// Opens the saves in `path` (a test's own folder), or in the game's own folder. The first
    /// time, with no saves of its own, it copies in whatever the Mac game has and leaves those
    /// where they are: from then on the two are played apart.
    init(path: String?) {
        let fm = FileManager.default
        if let p = path { folder = URL(fileURLWithPath: p) } else {
            folder = URL(fileURLWithPath: OS.getUserDataDir()).appendingPathComponent("saves")
        }
        let fresh = !fm.fileExists(atPath: folder.path)
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        if fresh, path == nil, let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let old = support.appendingPathComponent("Counted").appendingPathComponent("saves")
            for u in (try? fm.contentsOfDirectory(at: old, includingPropertiesForKeys: nil)) ?? [] where u.pathExtension == "json" {
                if (try? fm.copyItem(at: u, to: folder.appendingPathComponent(u.lastPathComponent))) != nil { imported += 1 }
            }
        }
        if let d = try? Data(contentsOf: folder.appendingPathComponent("settings.txt")), let s = try? JSONDecoder().decode(Settings.self, from: d) { settings = s }
        slots = readAll()
        if !slots.contains(where: { $0.kept == nil }) {
            let s = SaveSlot(name: slots.isEmpty ? "First guild" : "New guild")
            write(s); slots.insert(s, at: 0)
        }
        let cur = slots.first { $0.id.uuidString == settings.currentSave && $0.kept == nil } ?? slots.first { $0.kept == nil }!
        slotID = cur.id
        save = Guild.upgraded(cur.data)
    }

    func url(_ s: SaveSlot) -> URL { folder.appendingPathComponent(s.id.uuidString + ".json") }
    func write(_ s: SaveSlot) { if let d = try? JSONEncoder().encode(s) { try? d.write(to: url(s), options: .atomic) } }

    func readAll() -> [SaveSlot] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .compactMap { u in (try? Data(contentsOf: u)).flatMap { try? JSONDecoder().decode(SaveSlot.self, from: $0) } }
            .sorted { $0.saved > $1.saved }
    }

    /// Brings a save written by an older version of the game up to date.
    static func upgraded(_ s: SaveData) -> SaveData {
        var save = s
        for i in save.roster.indices {
            save.roster[i].rebase()
            save.roster[i].unspent = max(0, min(save.roster[i].unspent, Hero.creationPoints - save.roster[i].placedPoints))
            save.roster[i].autoSpend()
            save.roster[i].upgradeHealScript(); save.roster[i].upgradeTapScript(); save.roster[i].upgradeDotScript(); save.roster[i].upgradeRootScript()
        }
        return save
    }

    func persist() {
        guard let i = slots.firstIndex(where: { $0.id == slotID }) else { return }
        slots[i].data = save
        slots[i].saved = Date()
        write(slots[i])
        keepSettings()
    }

    func keepSettings() {
        settings.currentSave = slotID.uuidString
        if let d = try? JSONEncoder().encode(settings) { try? d.write(to: folder.appendingPathComponent("settings.txt"), options: .atomic) }
    }

    // MARK: Saves and waypoints

    /// Leaves the save being played and opens another. Nothing is lost: every change is written as it is made.
    func play(_ id: UUID) {
        guard let s = slots.first(where: { $0.id == id }), s.kept == nil else { return }     // a waypoint is only ever copied
        if id != slotID {
            slotID = id
            save = Guild.upgraded(s.data)
        }
        keepSettings()
    }

    /// A name no other save has: the one asked for, or that with a number after it.
    func free(_ want: String) -> String {
        var name = want, n = 2
        while slots.contains(where: { $0.name == name }) { name = "\(want) \(n)"; n += 1 }
        return name
    }

    @discardableResult
    func newSlot(mayPass: Bool = false) -> UUID {
        var s = SaveSlot(name: free("New guild"))
        if mayPass { s.data.mayPass = true }
        write(s)
        slots.insert(s, at: 0)
        return s.id
    }

    /// A second save holding exactly what this one holds now, listed just under it.
    @discardableResult
    func copySlot(_ id: UUID) -> UUID? {
        if id == slotID { persist() }
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return nil }
        var s = slots[i]
        s.id = UUID(); s.name = free(s.name + " copy"); s.kept = nil
        write(s)
        slots.insert(s, at: i + 1)
        return s.id
    }

    /// The name offered for a waypoint taken now: the save's name and how far it has come.
    var waypointName: String { save.roster.isEmpty ? "\(slotName), at the start" : "\(slotName), level \(topLevel)" }

    /// Sets aside a copy of the save being played, as it stands this moment, without leaving it.
    @discardableResult
    func keepWaypoint() -> UUID? {
        let name = waypointName
        persist()
        guard let i = slots.firstIndex(where: { $0.id == slotID }) else { return nil }
        var s = slots[i]
        s.id = UUID(); s.name = free(String(name.prefix(40))); s.kept = Date()
        write(s)
        slots.insert(s, at: i + 1)
        return s.id
    }

    /// Starts again from a waypoint: a fresh save holding what the waypoint holds, opened for play.
    /// The waypoint stays as it was, to be started from again.
    func playFrom(_ id: UUID) {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return }
        var s = slots[i]
        s.id = UUID(); s.name = free(String("From \(s.name)".prefix(40))); s.kept = nil; s.saved = Date()
        write(s)
        slots.insert(s, at: 0)
        play(s.id)
    }

    func renameSlot(_ id: UUID, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = slots.firstIndex(where: { $0.id == id }) else { return }
        slots[i].name = String(name.prefix(40))
        write(slots[i])
    }

    /// Throws a save away (to the Trash where there is one). If it was the one being played, the
    /// next on the list is opened in its place; if it was the only one, an empty one takes its place.
    func deleteSlot(_ id: UUID) {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return }
        let u = url(slots[i])
        #if os(macOS)
        if (try? FileManager.default.trashItem(at: u, resultingItemURL: nil)) == nil { try? FileManager.default.removeItem(at: u) }
        #else
        try? FileManager.default.removeItem(at: u)
        #endif
        slots.remove(at: i)
        if !slots.contains(where: { $0.kept == nil }) { _ = newSlot() }     // waypoints alone are nothing to play
        guard id == slotID else { return }
        let next = slots[min(i, slots.count - 1)...].first { $0.kept == nil } ?? slots.first { $0.kept == nil }!
        slotID = next.id
        save = Guild.upgraded(next.data)
        keepSettings()
    }

    // MARK: Who may go where

    func index(of id: UUID?) -> Int? { save.roster.firstIndex { $0.id == id } }
    func hero(_ id: UUID) -> Hero? { save.roster.first { $0.id == id } }
    func isCommission(_ s: Scenario) -> Bool { World.commissionGear.contains { $0.id == s.id } }
    func rank(_ s: Scenario) -> Int { min(World.topRank, save.ranks?[s.id] ?? 0) }
    var capped: Int { save.roster.filter { $0.level >= Hero.levelCap }.count }
    var xpBoost: Double { 1 + Double(min(7, capped)) / 7 }
    func unlocked(_ s: Scenario) -> Bool { s.requires.map { save.cleared.contains($0) } ?? true }
    func raidLock(_ s: Scenario) -> String? { World.raidLock(s, cleared: Set(save.cleared)) }
    func partyCap(_ s: Scenario) -> Int { GroupRules.cap(for: s, topLevel: topLevel, raidOpen: raidLock(s) == nil) }

    /// A party that can sit in every seat of this trial now, those who have not won it first.
    func readyParty(_ s: Scenario) -> [Hero]? {
        guard unlocked(s) else { return nil }
        let fits = s.solo ? s.levels : s.levels.lowerBound...(s.levels.lowerBound + 6)
        let pool = save.roster.filter { fits.contains($0.level) }
            .sorted { a, b in
                let k = { (c: Hero) in ((c.passed ?? []).contains(s.id) ? 1 : 0, -c.level) }
                return k(a) < k(b)
            }
        func fill(_ i: Int, _ took: [Hero]) -> [Hero]? {
            if i == s.seats.count { return took.contains { !($0.passed ?? []).contains(s.id) } ? took : nil }
            for c in pool where s.seats[i].contains(c.cls) && !took.contains(where: { $0.id == c.id }) {
                if let p = fill(i + 1, took + [c]) { return p }
            }
            return nil
        }
        return fill(0, [])
    }

    /// Trials the guild could take on right now, with who would go: duos and trios first, then solos.
    var readyTrials: [(trial: Scenario, party: [Hero])] {
        let all = World.trials.flatMap { $0.scenarios }.compactMap { s in readyParty(s).map { (trial: s, party: $0) } }
        return all.filter { !$0.trial.solo } + all.filter { $0.trial.solo }
    }

    // MARK: A battle, in and out

    func startBattle(_ s: Scenario, party: [UUID], helpers: [UUID]) -> Simulation? {
        let helpers = s.noHelpers ? [] : helpers
        let s = isCommission(s) ? s.ranked(rank(s)) : s
        let chars = (party + helpers).compactMap { hero($0) }
        guard !chars.isEmpty else { return nil }
        settings.lastScenario = s.id
        settings.lastParty = party.map { $0.uuidString }
        settings.lastHelpers = helpers.map { $0.uuidString }
        keepSettings()
        before = Dictionary(uniqueKeysWithValues: chars.map { ($0.id, $0.level) })
        let sim = Simulation(scenario: s, party: chars, outside: Set(helpers), seed: UInt64(Date().timeIntervalSince1970), quests: save.story ?? QuestLog())
        for it in save.stash + save.roster.flatMap({ $0.gear.values }) { sim.held[it.name] = max(sim.held[it.name] ?? 0, it.level) }
        sim.xpBoost = xpBoost
        if let first = sim.characters.first { sim.enqueue(.control(first.id)) }
        return sim
    }

    /// Hands over what finished quests earned: experience to the group that last went out, equipment to the stash.
    func payRewards() -> [String] {
        guard var log = save.story, !(log.unpaid.isEmpty && log.owed.isEmpty) else { return [] }
        var news: [String] = []
        var rng = RNG(seed: UInt64(Date().timeIntervalSince1970))
        func hand(_ id: String, level: Int) {
            guard let l = Loot.items[id] else { return }
            let it = l.make(level: level, rng: &rng)
            save.stash.append(it)
            save.incoming = (save.incoming ?? []) + [it.id]
            news.append("Reward: \(it.name) (\(it.summary)), sent to the stash.")
        }
        for id in log.unpaid {
            guard let q = Story.quest[id] else { continue }
            var who = save.roster.indices.filter { log.lastParty.contains(save.roster[$0].id) }
            if who.isEmpty { who = Array(save.roster.indices) }
            let L = Double(q.level)
            let xp = (q.xp * 15 * L * L * Hero.killsPerLevel(q.level)).rounded()
            news.append("\(q.name): \(Int(xp)) experience for \(who.map { save.roster[$0].name }.joined(separator: ", ")).")
            for i in who where save.roster[i].addXP(xp) { news.append("\(save.roster[i].name) reached level \(save.roster[i].level)!") }
            for it in q.items { hand(it, level: q.level) }
        }
        for id in log.owed { hand(id, level: Story.giftLevel[id] ?? 5) }
        log.unpaid = []; log.owed = []
        save.story = log
        return news
    }

    /// Ends the run and writes it into the save. Experience is kept, less what each death cost on
    /// the spot; loot is only kept if you walk out alive; what was done for a quest stays done.
    func finish(_ sim: Simulation) -> Summary {
        let won = sim.outcome == .victory || (sim.won && sim.outcome != .defeat)
        let wiped = sim.outcome == .defeat
        let topBefore = topLevel
        var levels: [String] = []
        var levelled = Set<ClassKind>()
        let went = sim.resultCharacters()
        for c in went {
            guard let i = index(of: c.id) else { continue }
            let old = before[c.id] ?? c.level
            if c.level > old {
                levelled.insert(c.cls)
                let got = c.learned(since: old)
                let fresh = got.filter { $0.fresh }.map { $0.id }
                if !fresh.isEmpty { save.roster[i].unread = (save.roster[i].unread ?? []).filter { !fresh.contains($0) } + fresh }
            }
            save.roster[i].level = c.level
            save.roster[i].xp = c.xp
            save.roster[i].skills = c.skills
            save.roster[i].ranks = c.ranks
            save.roster[i].autoUse = c.autoUse
            save.roster[i].buffPlan = c.buffPlan
            save.roster[i].tactics = c.tactics
            save.roster[i].scriptOff = c.scriptOff
            save.roster[i].scriptBackup = c.scriptBackup
        }
        // Winning a trial marks each who went as having passed it.
        if won && !sim.scenario.classes.isEmpty {
            for c in went {
                guard let i = index(of: c.id) else { continue }
                var p = save.roster[i].passed ?? []
                if !p.contains(sim.scenario.id) { p.append(sim.scenario.id) }
                save.roster[i].passed = p
                if save.roster[i].addXP(0) { levels.append("\(c.name) passed the trial and reached level \(save.roster[i].level)") }
            }
        }
        // A trial's gear is given once to each adventurer; a commission's piece every time, stronger at each rank.
        var loot = sim.loot
        let ids = Set(went.map { $0.id })
        var toppedOut = false
        if won && isCommission(sim.scenario) {
            var r = save.ranks ?? [:]
            let was = r[sim.scenario.id] ?? 0
            r[sim.scenario.id] = min(World.topRank, was + 1)
            toppedOut = was < World.topRank && r[sim.scenario.id] == World.topRank
            save.ranks = r
        }
        for id in sim.scenario.prizes where !isCommission(sim.scenario) {
            guard let prize = Loot.items[id]?.name else { continue }
            let has = save.stash.contains { $0.name == prize } || save.roster.contains { ids.contains($0.id) && $0.gear.values.contains { $0.name == prize } }
            if has { loot.removeAll { $0.name == prize } }
        }
        // What came home is new: each piece is put in front of the player to be handed out (to-do 98).
        if !wiped { save.stash.append(contentsOf: loot); save.incoming = (save.incoming ?? []) + loot.map { $0.id } }
        let storyBefore = save.story ?? QuestLog()
        var story = sim.quests
        story.lastParty = (sim.characters + sim.escaped).filter { $0.grouped }.compactMap { $0.character?.id }
        save.story = story
        levels += payRewards()
        if let g = GroupRules.growth(from: topBefore, to: topLevel, roster: save.roster, went: ids) {
            levels.append(g.headline); levels += g.lines.map { "    " + $0 }
        }
        let cleared = save.cleared.contains(sim.scenario.id)
        if won && !cleared { save.cleared.append(sim.scenario.id) }
        var summary = Summary(outcome: won ? .victory : sim.outcome, scenario: sim.scenario.name, loot: wiped ? [] : loot, levels: levels, kills: sim.kills)
        // Each who went, as they are now: the level they hold and what the new levels taught.
        let home = went.map { c in index(of: c.id).map { save.roster[$0] } ?? c }
        summary.party = home.map { c in
            let old = before[c.id] ?? c.level
            return Gain(name: c.name, cls: c.cls, level: c.level, was: old, learned: c.learned(since: old))
        }
        summary.better = Summary.better(summary.loot, for: home)
        // What one or two of them say about it. None is said twice in a save.
        let firstVisit = !(save.visited ?? []).contains(sim.scenario.id) && !cleared
        let facts = Remarks.facts(of: sim, won: won, roster: save.roster, levelled: levelled, loot: loot, firstVisit: firstVisit, before: storyBefore)
        var rng = RNG(seed: UInt64(Date().timeIntervalSince1970))
        let said = Remarks.pick(facts, heard: Set(save.remarks ?? []), rng: &rng)
        save.remarks = (save.remarks ?? []) + said.map { $0.id }
        if facts.first { save.visited = (save.visited ?? []) + [sim.scenario.id] }
        summary.remarks = said.flatMap { r in r.said.map { s in s.spoken(name: went.first { $0.cls == s.who }?.name) } }
        // After a trial, Edda first: what it taught and how it was won, or why it was lost.
        let sid = sim.scenario.id, isTrial = !sim.scenario.classes.isEmpty
        if isTrial, !facts.grave {
            let counts = save.outings ?? [:], most = counts.values.max() ?? 0
            let home = save.roster.count >= 3 && most >= 6 && went.allSatisfy { (counts[$0.id.uuidString] ?? 0) * 3 <= most }
            let af = Afterwords.facts(of: sim, won: won, lostBefore: save.tries?[sid] ?? 0, usuallyHome: home)
            var words = Afterwords.said(af, scenario: sim.scenario, lost: wiped, heard: Set(save.remarks ?? []))
            if toppedOut { words.append(Afterwords.topRank()) }
            save.remarks = (save.remarks ?? []) + words.map { $0.id }
            summary.afterwords = words
        }
        if isTrial {
            var t = save.tries ?? [:]
            if won { t[sid] = nil } else if wiped { t[sid, default: 0] += 1 }
            save.tries = t
        } else {
            var o = save.outings ?? [:]
            for c in went { o[c.id.uuidString, default: 0] += 1 }
            save.outings = o
        }
        // What Lark will sing about it, once home. (The singing itself is not in this version yet.)
        lastGrave = facts.grave
        lastBeat = !facts.grave && (save.story?.done.count ?? 0) > storyBefore.done.count
        if save.roster.contains(where: { $0.cls == .bard }), var log = save.story {
            if facts.trial, facts.end == .lost, sim.kills == 0 { Songbook.owe(.trialLost, &log) }
            if won, isCommission(sim.scenario), !sim.scenario.id.hasPrefix("cbrd") { Songbook.owe(.commission, &log) }
            save.story = log
        }
        persist()
        return summary
    }
}
