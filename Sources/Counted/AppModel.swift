import AppKit
import Combine
import GameCore
import SwiftUI

enum Screen { case guild, town, adventure, battle, saves }

struct BattleSummary {
    let outcome: Outcome?
    let scenario: String
    let loot: [Item]
    let levels: [String]
    let kills: Int
    /// What one or two of those who went have to say about it, each under the name the player gave them.
    var remarks: [Spoken] = []
    /// After a trial, or a commission won at its top rank: what Edda says it taught, how it was won, or why it was lost.
    var afterwords: [Spoken] = []
}

/// Something worth stopping the eye for: a quest item picked up, or a reward handed over.
struct Found: Identifiable {
    enum Kind { case questItem, reward }
    let id = UUID()
    let title: String, detail: String
    let kind: Kind
    var item: Item? = nil
}

final class AppModel: ObservableObject {
    @Published var save = SaveData()
    @Published var screen: Screen = .guild
    @Published var selected: UUID?
    @Published var battleTick = 0
    @Published var paused = false
    @Published var speed = 1.0
    @Published var summary: BattleSummary?
    /// Banners waiting to be seen, oldest first. A quest item's goes by itself after a few seconds.
    @Published var found: [Found] = []

    func announce(_ f: Found) {
        found.append(f)
        guard f.kind == .questItem else { Audio.shared.play("ding"); return }
        let id = f.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.found.removeAll { $0.id == id } }
    }

    /// The zone's objective is dead and the fight is over: the choice to leave or stay is up.
    @Published var victory = false
    /// Ability waiting for the player to click a monster to use it on.
    @Published var armed: String?
    /// Someone being spoken to, something being read, and the journal: each pauses a battle while it is up.
    @Published var talk: Conversation? {
        didSet {
            if quietTalk { return }
            ticker = nil
            // Only a conversation closing stops the voice: clearing one that was never open (as a
            // wipe or a new zone does) leaves a field-book note being read to finish.
            if let t = talk { Voice.shared.speak(t.lines.map { $0.id }) } else if oldValue != nil { Voice.shared.stop() }
        }
    }
    /// Set while the text of a conversation is folded away or brought back, so the voice is left alone.
    private var quietTalk = false
    /// A conversation whose text has been folded away while its voice carries on: shown as one moving line.
    @Published var ticker: Conversation?
    /// A zone picked from a quest in town: the adventure screen opens on it.
    var goTo: String?
    /// The party to set out with when goTo is a trial the guild was nudged toward.
    var goParty: [UUID]?

    /// Fold the text away and get on with the game; the voice finishes what it was saying.
    func collapseTalk() {
        guard let t = talk, sim != nil, Voice.shared.speaking else { return }
        quietTalk = true; talk = nil; ticker = t; quietTalk = false
    }

    /// Stops whoever is speaking and leaves what is on the screen where it is.
    func stopVoice() {
        ticker = nil
        Voice.shared.stop()
    }

    func expandTalk() {
        guard let t = ticker else { return }
        quietTalk = true; ticker = nil; talk = t; quietTalk = false
    }
    /// The last field-book note read aloud.
    var hintSpoken: String?
    /// Something being read. It is read aloud as it opens, each paragraph in its writer's voice, and
    /// putting it away stops the reading.
    @Published var note: Note? {
        didSet {
            if let n = note { ticker = nil; Voice.shared.speak(Story.lines(n).map { $0.id }) }
            else if oldValue != nil { Voice.shared.stop() }
        }
    }
    @Published var journal = false
    /// The run just ended touched something grave, or she has sung once already this evening: Lark has
    /// no song ready until the guild has been out again.
    var hush = false
    /// The verses Lark is singing for the first time just now, and of which song. From the journal
    /// a song is heard as far as it is known.
    var songNew: (id: String, verses: [Int])?
    func verses(of s: Song) -> [Int] {
        if let n = songNew, n.id == s.id, !n.verses.isEmpty { return n.verses }
        return Songbook.heard(s, quests)
    }
    /// This sitting: adventures finished, whether the last one finished a quest, what Edda has
    /// said about stopping, and whether she has closed the ledger (see `closeLedger`).
    var sittingOutings = 0, sittingBeat = false, sittingGrave = false
    var sittingSaid: Set<Sitting.Kind> = []
    @Published var ledgerClosed = false
    /// The field-book note the player has dismissed, so it does not come back.
    @Published var hintClosed: String?
    var storyOpen: Bool { talk != nil || note != nil || journal }
    @Published var showKeys = !UserDefaults.standard.bool(forKey: "hideKeys") {
        didSet { UserDefaults.standard.set(!showKeys, forKey: "hideKeys") }
    }
    @Published var fog = !UserDefaults.standard.bool(forKey: "noFog") {
        didSet { UserDefaults.standard.set(!fog, forKey: "noFog"); Simulation.fogOfWar = fog }
    }
    @Published var hints = !UserDefaults.standard.bool(forKey: "noHints") {
        didSet { UserDefaults.standard.set(!hints, forKey: "noHints"); Simulation.hintsOn = hints }
    }
    @Published var muted = UserDefaults.standard.bool(forKey: "muted") {
        didSet { UserDefaults.standard.set(muted, forKey: "muted"); Audio.shared.muted = muted; Voice.shared.muted = muted; Music.shared.muted = muted }
    }

    var sim: Simulation?
    var scene: BattleScene?
    private var keyMonitor: Any?
    private var before: [UUID: Int] = [:]

    /// Every save on disk, most recently played first. The one being played is `slotID`; its
    /// roster and story live in `save`, and its entry here is brought up to date on every write.
    @Published var slots: [SaveSlot] = []
    @Published var slotID = UUID()
    var slotName: String { slots.first { $0.id == slotID }?.name ?? "" }

    init() {
        slots = SaveSlot.readAll()
        if slots.isEmpty { let s = SaveSlot(name: "First guild"); s.write(); slots = [s] }
        let last = UserDefaults.standard.string(forKey: "currentSave")
        if !slots.contains(where: { $0.kept == nil }) { let s = SaveSlot(name: "New guild"); s.write(); slots.insert(s, at: 0) }
        let cur = slots.first { $0.id.uuidString == last && $0.kept == nil } ?? slots.first { $0.kept == nil }!
        slotID = cur.id
        save = SaveSlot.upgraded(cur.data)
        selected = save.roster.first?.id
        Voice.shared.muted = muted
        Music.shared.muted = muted
        tune()
        // The game opens straight into the save played last; the list of saves is a button away in the hall.
        say("scene", "intro")
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
            guard let self = self, self.screen == .battle, self.summary == nil, !self.victory else { return e }
            if e.type == .keyUp {
                if self.arrows.remove(e.keyCode) != nil { self.sendSteer(); return nil }
                return e
            }
            return self.handleKey(e) ? nil : e
        }
    }

    func persist() {
        guard let i = slots.firstIndex(where: { $0.id == slotID }) else { return }
        slots[i].data = save
        slots[i].saved = Date()
        slots[i].write()
    }

    /// A commission: repeatable, harder each time it is won, for another, stronger copy of its piece.
    func isCommission(_ s: Scenario) -> Bool { World.commissionGear.contains { $0.id == s.id } }
    /// The rank a commission is played at next: how many times it has been won, up to `World.topRank`.
    func rank(_ s: Scenario) -> Int { min(World.topRank, save.ranks?[s.id] ?? 0) }
    /// Adventurers at the level cap. Each one makes everyone else learn faster.
    var capped: Int { save.roster.filter { $0.level >= Character.levelCap }.count }
    /// Experience multiplier: 1 until someone reaches the cap, then a seventh more for each adventurer
    /// there, up to double at seven.
    var xpBoost: Double { 1 + Double(min(7, capped)) / 7 }

    /// Whether the guild has won what this scenario asks to have been won first.
    func unlocked(_ s: Scenario) -> Bool { s.requires.map { save.cleared.contains($0) } ?? true }

    var topLevel: Int { save.roster.map { $0.level }.max() ?? 1 }

    /// A party that can sit in every seat of this trial now: each at the trial's level (for a duo or trio,
    /// up to six past its lowest, since two classes seldom rise together), and at least one who has not
    /// won it. Those who have not won it go first, then the highest.
    func readyParty(_ s: Scenario) -> [Character]? {
        guard unlocked(s) else { return nil }
        let fits = s.solo ? s.levels : s.levels.lowerBound...(s.levels.lowerBound + 6)
        let pool = save.roster.filter { fits.contains($0.level) }
            .sorted { a, b in
                let k = { (c: Character) in ((c.passed ?? []).contains(s.id) ? 1 : 0, -c.level) }
                return k(a) < k(b)
            }
        func fill(_ i: Int, _ took: [Character]) -> [Character]? {
            if i == s.seats.count { return took.contains { !($0.passed ?? []).contains(s.id) } ? took : nil }
            for c in pool where s.seats[i].contains(c.cls) && !took.contains(where: { $0.id == c.id }) {
                if let p = fill(i + 1, took + [c]) { return p }
            }
            return nil
        }
        return fill(0, [])
    }

    /// Trials the guild could take on right now, with who would go: duos and trios first, then solos.
    var readyTrials: [(trial: Scenario, party: [Character])] {
        let all = World.trials.flatMap { $0.scenarios }.compactMap { s in readyParty(s).map { (trial: s, party: $0) } }
        return all.filter { !$0.trial.solo } + all.filter { $0.trial.solo }
    }

    /// Edda's word, once, the first time the guild can field a duo or trio (all at the top, 48).
    func nudgeTrials() {
        guard sim == nil, talk == nil, note == nil else { return }
        if save.cleared.contains("watch"), Story.reply("scene", "watchdone", quests, level: topLevel) != nil { say("scene", "watchdone"); return }
        let levels = Set(readyTrials.filter { !$0.trial.solo }.map { $0.trial.levels.lowerBound })
        for lv in levels.sorted() where Story.reply("scene", "trials\(lv)", quests, level: topLevel) != nil {
            say("scene", "trials\(lv)")
            return
        }
    }
    /// What still stands between the guild and this raid's fourteen seats, if anything.
    func raidLock(_ s: Scenario) -> String? { World.raidLock(s, cleared: Set(save.cleared)) }
    func partyCap(_ s: Scenario) -> Int { GroupRules.cap(for: s, topLevel: topLevel, raidOpen: raidLock(s) == nil) }

    func index(of id: UUID?) -> Int? { save.roster.firstIndex { $0.id == id } }

    // MARK: Battle lifecycle

    /// When the group joins a fight you start. Kept between adventures.
    func setEngage(_ r: EngageRule) {
        UserDefaults.standard.set(r.rawValue, forKey: "engageRule")
        sim?.enqueue(.engage(r))
        objectWillChange.send()
    }

    func startBattle(_ s: Scenario, party: [UUID], helpers: [UUID] = []) {
        let helpers = s.noHelpers ? [] : helpers
        let s = isCommission(s) ? s.ranked(rank(s)) : s
        let chars = (party + helpers).compactMap { id in save.roster.first { $0.id == id } }
        guard !chars.isEmpty else { return }
        // Remembered so the adventure screen opens on the same place and group next time.
        let d = UserDefaults.standard
        d.set(s.id, forKey: "lastScenario")
        d.set(party.map { $0.uuidString }, forKey: "lastParty")
        d.set(helpers.map { $0.uuidString }, forKey: "lastHelpers")
        before = Dictionary(uniqueKeysWithValues: chars.map { ($0.id, $0.level) })
        hush = false
        let sim = Simulation(scenario: s, party: chars, outside: Set(helpers), seed: UInt64(Date().timeIntervalSince1970), quests: save.story ?? QuestLog())
        for it in save.stash + save.roster.flatMap({ $0.gear.values }) { sim.held[it.name] = max(sim.held[it.name] ?? 0, it.level) }
        sim.xpBoost = xpBoost
        self.sim = sim
        // Start in control of the first character.
        if let first = sim.characters.first { sim.enqueue(.control(first.id)) }
        if let r = UserDefaults.standard.string(forKey: "engageRule").flatMap(EngageRule.init(rawValue:)) { sim.enqueue(.engage(r)) }
        scene = BattleScene(model: self, sim: sim)
        paused = false; speed = 1; summary = nil; victory = false; found = []; armed = nil; arrows = []
        Audio.shared.muted = muted
        Simulation.fogOfWar = fog
        Simulation.hintsOn = hints
        screen = .battle
        tune()
        talk = nil; note = nil; journal = false
        say("scene", s.id)      // what the place is like, the first time you walk in
    }

    /// Ends the run. Experience is kept, less what each death cost on the spot; loot is only kept if you walk out alive.
    func finishBattle() {
        guard let sim = sim else { return }
        let won = sim.outcome == .victory || (sim.won && sim.outcome != .defeat)
        victory = false
        let wiped = sim.outcome == .defeat
        let topBefore = topLevel
        var levels: [String] = []
        var levelled = Set<ClassKind>()
        for c in sim.resultCharacters() {
            if let i = index(of: c.id) {
                let old = before[c.id] ?? c.level
                if c.level > old {
                    levels.append("\(c.name) reached level \(c.level)"); levelled.insert(c.cls)
                    // What the levels brought: told here in full, and marked on the adventurer's card until it has been read there.
                    let got = c.learned(since: old)
                    for l in got { levels.append("    \(l.headline). \(l.telling)") }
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
        }
        // Winning a trial marks each who went as having passed it.
        if won && !sim.scenario.classes.isEmpty {
            for c in sim.resultCharacters() {
                guard let i = index(of: c.id) else { continue }
                var p = save.roster[i].passed ?? []
                if !p.contains(sim.scenario.id) { p.append(sim.scenario.id) }
                save.roster[i].passed = p
                if save.roster[i].addXP(0) { levels.append("\(c.name) passed the trial and reached level \(save.roster[i].level)") }
            }
        }
        // A trial's gear is given once to each adventurer: not again while they wear it or it sits in the stash.
        // A commission's piece is given every time, a stronger copy at each rank, and the next time is harder.
        var loot = sim.loot
        let ids = Set(sim.resultCharacters().map { $0.id })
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
        if !wiped { save.stash.append(contentsOf: loot) }
        // What was done for a quest stays done, even on a wipe: only the loot is lost.
        let storyBefore = save.story ?? QuestLog()
        var story = sim.quests
        story.lastParty = (sim.characters + sim.escaped).filter { $0.grouped }.compactMap { $0.character?.id }
        save.story = story
        talk = nil; note = nil; journal = false
        levels += payRewards()
        // The group growing is said on the card, with who should fill the new place (to-do 91).
        if let g = GroupRules.growth(from: topBefore, to: topLevel, roster: save.roster, went: Set(sim.resultCharacters().map { $0.id })) {
            levels.append(g.headline); levels += g.lines.map { "    " + $0 }
        }
        let cleared = save.cleared.contains(sim.scenario.id)
        if won && !save.cleared.contains(sim.scenario.id) { save.cleared.append(sim.scenario.id) }
        summary = BattleSummary(outcome: won ? .victory : sim.outcome, scenario: sim.scenario.name, loot: wiped ? [] : loot, levels: levels, kills: sim.kills)
        // What one or two of them say about it. None is said twice in a save.
        let went = sim.resultCharacters()
        let firstVisit = !(save.visited ?? []).contains(sim.scenario.id) && !cleared
        let facts = Remarks.facts(of: sim, won: won, roster: save.roster, levelled: levelled, loot: loot, firstVisit: firstVisit, before: storyBefore)
        var rng = RNG(seed: UInt64(Date().timeIntervalSince1970))
        let said = Remarks.pick(facts, heard: Set(save.remarks ?? []), rng: &rng)
        save.remarks = (save.remarks ?? []) + said.map { $0.id }
        if facts.first { save.visited = (save.visited ?? []) + [sim.scenario.id] }
        summary?.remarks = said.flatMap { r in r.said.map { s in s.spoken(name: went.first { $0.cls == s.who }?.name) } }
        // After a trial, Edda first: what it taught and how it was won, or why it was lost (to-do 70).
        let sid = sim.scenario.id, isTrial = !sim.scenario.classes.isEmpty
        var words: [Spoken] = []
        if isTrial, !facts.grave {
            let counts = save.outings ?? [:], most = counts.values.max() ?? 0
            let home = save.roster.count >= 3 && most >= 6 && went.allSatisfy { (counts[$0.id.uuidString] ?? 0) * 3 <= most }
            let af = Afterwords.facts(of: sim, won: won, lostBefore: save.tries?[sid] ?? 0, usuallyHome: home)
            words = Afterwords.said(af, scenario: sim.scenario, lost: wiped, heard: Set(save.remarks ?? []))
            // Ranks end, and somebody says so (to-do 72).
            if toppedOut { words.append(Afterwords.topRank()) }
            save.remarks = (save.remarks ?? []) + words.map { $0.id }
            summary?.afterwords = words
        }
        // The sitting: how many times out, and whether this one finished a piece of the story.
        sittingOutings += 1
        sittingGrave = facts.grave
        sittingBeat = !facts.grave && (save.story?.done.count ?? 0) > storyBefore.done.count
        if isTrial {
            var t = save.tries ?? [:]
            if won { t[sid] = nil } else if wiped { t[sid, default: 0] += 1 }
            save.tries = t
        } else {
            var o = save.outings ?? [:]
            for c in went { o[c.id.uuidString, default: 0] += 1 }
            save.outings = o
        }
        let aloud = words.map { $0.id } + (summary?.remarks.map { $0.id } ?? [])
        if !aloud.isEmpty { Voice.shared.speak(aloud) }
        // What Lark will sing about it, once home (to-do 66). After something grave she keeps quiet.
        hush = facts.grave
        if save.roster.contains(where: { $0.cls == .bard }), var log = save.story {
            if facts.trial, facts.end == .lost, sim.kills == 0 { Songbook.owe(.trialLost, &log) }
            if won, isCommission(sim.scenario), !sim.scenario.id.hasPrefix("cbrd") { Songbook.owe(.commission, &log) }
            save.story = log
        }
        persist()
    }

    /// Turns down the way out after a win: the zone goes on, and Leave zone is there when wanted.
    func stayOn() {
        victory = false
        sim?.stay()
    }

    /// A place to stop (to-do 72): after a story beat or a few adventures Edda closes the ledger for
    /// the night, and later in a long sitting asks why the player is still going. An offer, never a
    /// lock. If something else already has the card, the hall still shows that the ledger is closed.
    func closeLedger() {
        guard sim == nil, !sittingGrave else { return }
        guard let (kind, word) = Sitting.due(outings: sittingOutings, beat: sittingBeat, said: sittingSaid, seed: sittingOutings + save.cleared.count) else { return }
        sittingBeat = false
        sittingSaid.insert(kind)
        ledgerClosed = true
        if note == nil, talk == nil { note = word }
    }

    /// Stopping is finishing: everything is saved, and the game closes.
    func stopForTonight() {
        persist()
        NSApp.terminate(nil)
    }

    func leaveBattle() {
        victory = false
        sim = nil; scene = nil; summary = nil; talk = nil; note = nil; journal = false
        Voice.shared.stop()     // what was being said in the zone stays there
        screen = .guild
        nudgeTrials()
        openNewSong()
        closeLedger()
        tune()
    }

    /// The music for where we are: a zone's own track inside it, and otherwise the theme at the
    /// stage the guild has earned (a trial plays the stage for its own level).
    func tune() {
        if let s = sim?.scenario {
            if let z = World.zones.first(where: { $0.scenarios.contains { $0.id == s.id } }), Music.shared.has(z.id) { Music.shared.zone(z.id) }
            else { Music.shared.theme(level: s.levels.lowerBound) }
        } else {
            Music.shared.theme(level: save.roster.map { $0.level }.max() ?? 1)
        }
    }

    // MARK: Input

    var controlled: Actor? { sim?.actor(sim?.controlled) }

    /// Arrow keys currently held down (by key code: 123 left, 124 right, 125 down, 126 up).
    private var arrows = Set<UInt16>()

    private func sendSteer() {
        guard let sim = sim, let a = controlled else { return }
        var d = Vec2.zero
        if arrows.contains(123) { d.x -= 1 }
        if arrows.contains(124) { d.x += 1 }
        if arrows.contains(126) { d.y -= 1 }      // up the screen
        if arrows.contains(125) { d.y += 1 }
        sim.enqueue(.steer(a.id, d.length > 0 ? d : nil))
    }

    func cast(_ index: Int) {
        guard let a = controlled, index < a.bar.count else { return }
        cast(id: a.bar[index])
    }

    /// Cast by ability id: from the bar, or from the spell menu (where there is no cursor to aim with).
    func cast(id: String, on explicit: ActorID? = nil) {
        guard let sim = sim, let a = controlled, let ab = Abilities.all[id] else { return }
        if let t = explicit { armed = nil; sim.enqueue(.cast(a.id, id, t)); return }
        if ab.target == .enemy || ab.target == .targetAE {
            // Monster under the cursor, else the current target, else wait for a click.
            let pick = [scene?.hoverActor(), sim.actor(a.target)].compactMap { $0 }.first { $0.alive && sim.hostile(a, $0) }
            if let t = pick { armed = nil; sim.enqueue(.cast(a.id, id, t.id)) } else { armed = (armed == id ? nil : id) }
            return
        }
        armed = nil
        sim.enqueue(.cast(a.id, id, scene?.hoverActor()?.id))
    }

    func cycleControl(_ dir: Int) {
        guard let sim = sim else { return }
        let chars = sim.characters.filter { $0.alive }
        guard !chars.isEmpty else { return }
        let i = chars.firstIndex { $0.id == sim.controlled } ?? 0
        sim.enqueue(.control(chars[(i + dir + chars.count) % chars.count].id))
    }

    /// Always the closest living monster in sight, unlike Tab, which steps outward through them.
    func targetNearest() {
        guard let sim = sim, let a = controlled else { return }
        let foe = sim.actors.filter { $0.alive && sim.hostile(a, $0) && $0.pos.dist(a.pos) < 25 && sim.map.sees(a.pos, $0.pos) }
            .min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        if let f = foe { sim.enqueue(.target(a.id, f.id)) }
    }

    /// Steps through living party members and pets, for aiming heals and buffs from the keyboard.
    func nextFriendly() {
        guard let sim = sim, let a = controlled else { return }
        let friends = sim.actors.filter { $0.alive && !sim.hostile(a, $0) }
        guard !friends.isEmpty else { return }
        let i = friends.firstIndex { $0.id == a.target }.map { ($0 + 1) % friends.count } ?? 0
        sim.enqueue(.target(a.id, friends[i].id))
    }

    /// Monsters already stepped through in the current run of Y presses, and the last one picked.
    private var cycled: Set<ActorID> = []
    private var cycledLast: ActorID?
    private var cycledAt = Date.distantPast

    /// Steps through the monsters in the fight, or with no fight on through nearby ones, closest first. A fresh run of presses (after a pause, or after
    /// the target changed some other way) starts from the closest monster that is not already the
    /// target, and each press then takes the closest one not yet visited, so monsters moving about
    /// cannot make it skip one or bounce between two.
    func nextTarget() {
        guard let sim = sim, let a = controlled else { return }
        // While anything is fighting the party, Y steps only through those and never out of the
        // fight. With nothing fighting, it steps through whatever is near.
        let fighting = sim.engaged.filter { $0.alive && sim.hostile(a, $0) && sim.inSight($0) }
        let foes = sim.partyInCombat ? fighting : sim.actors.filter { $0.alive && sim.hostile(a, $0) && $0.pos.dist(a.pos) < 18 && sim.inSight($0) }
        guard !foes.isEmpty else { return }
        let now = Date()
        if a.target != cycledLast || now.timeIntervalSince(cycledAt) > 4 { cycled = [] }
        if let t = a.target { cycled.insert(t) }
        var left = foes.filter { !cycled.contains($0.id) }
        if left.isEmpty {
            cycled = a.target.map { [$0] } ?? []
            left = foes.filter { !cycled.contains($0.id) }
            if left.isEmpty { left = foes }
        }
        // Monsters in sight come before ones behind a wall, then by distance.
        func rank(_ m: Actor) -> Double { m.pos.dist(a.pos) + (sim.map.sees(a.pos, m.pos) ? 0 : 100) }
        guard let pick = left.min(by: { rank($0) < rank($1) }) else { return }
        cycled.insert(pick.id)
        cycledLast = pick.id
        cycledAt = now
        sim.enqueue(.target(a.id, pick.id))
    }

    func handleKey(_ e: NSEvent) -> Bool {
        guard let sim = sim else { return false }
        if e.modifierFlags.contains(.command) {
            // Command+number drives that party member, in the order of the party list (0 is the tenth).
            guard e.type == .keyDown, !storyOpen,
                  let slot = [18, 19, 20, 21, 23, 22, 26, 28, 25, 29].firstIndex(of: Int(e.keyCode)) else { return false }
            let chars = sim.characters
            if slot < chars.count, chars[slot].alive, !e.isARepeat { sim.enqueue(.control(chars[slot].id)) }
            return true
        }
        // Reading or talking: Esc or Return closes, numbers pick a line, nothing reaches the battle.
        if storyOpen {
            let close = e.keyCode == 53 || e.keyCode == 36 || e.keyCode == 49
            if note != nil { if close { note = nil } }
            else if journal { if close || e.charactersIgnoringModifiers?.lowercased() == "j" { journal = false } }
            else if let t = talk {
                if let n = e.charactersIgnoringModifiers.flatMap({ Int($0) }), n >= 1, n <= t.options.count { say(t.npc, t.options[n - 1]) }
                else if e.keyCode == 53 || (close && t.options.isEmpty) { talk = nil }
            }
            return true
        }
        if (123...126).contains(e.keyCode) {
            // Held arrows walk the character; ignore the keyboard's auto-repeat so a cast is not re-interrupted.
            if !e.isARepeat { arrows.insert(e.keyCode); sendSteer() }
            return true
        }
        switch e.keyCode {
        case 49: paused.toggle(); return true                      // space
        case 48: nextTarget(); return true                         // tab
        case 100: targetNearest(); return true                     // F8, as in EverQuest
        case 53:                                                   // esc: cancel a pending ability first, else drop target
            if armed != nil { armed = nil } else if let a = controlled { sim.enqueue(.target(a.id, nil)) }
            return true
        default: break
        }
        // The player's own hotkeys win over the built-in ones, which is also how you rebind a key.
        if let a = controlled, let typed = e.charactersIgnoringModifiers?.lowercased(), !typed.isEmpty,
           let m = a.character?.macros?.first(where: { !$0.key.isEmpty && $0.key.lowercased() == typed }) {
            sim.enqueue(.macro(a.id, m.text))
            return true
        }
        // Number row by key position, so Shift+number still reads as that number.
        if let slot = [18, 19, 20, 21, 23, 22, 26, 28, 25, 29].firstIndex(of: Int(e.keyCode)) {
            if e.modifierFlags.contains(.shift) {
                if let a = controlled, slot < a.bar.count { sim.enqueue(.autoUse(a.id, a.bar[slot])) }
            } else { cast(slot) }
            return true
        }
        guard let ch = e.charactersIgnoringModifiers?.lowercased().first else { return false }
        switch ch {
        case "f": sim.enqueue(.mode(.follow))
        case "h": sim.enqueue(.mode(.hold))
        case "z": sim.enqueue(.run(!sim.running))
        case "g": if let a = controlled, let t = a.target { sim.enqueue(.assist(t)) }
        case "s": if let a = controlled { sim.enqueue(.stop(a.id)) }
        case "x": if let a = controlled { sim.enqueue(.stand(a.id)) }
        case ",": if let a = controlled { sim.enqueue(.sit(a.id)) }
        case "d": if let a = controlled { sim.enqueue(.duck(a.id)) }
        case "[": cycleControl(-1)
        case "]": cycleControl(1)
        case "a": if let a = controlled { sim.enqueue(.autoAttack(a.id)) }
        case "t": targetNearest()
        case "y": nextTarget()
        case "u": nextFriendly()
        case "e": useNearest()
        case "j": journal = true
        case "r": sim.enqueue(.control(nil))
        case "m": muted.toggle()
        case "/", "?": showKeys.toggle()
        case "=", "+": speed = min(4, speed * 2)
        case "-": speed = max(0.5, speed / 2)
        default: return false
        }
        return true
    }
}
