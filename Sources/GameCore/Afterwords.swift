import Foundation

/// What Edda says after a trial (to-do 70). On a win, the way of acting the trial taught, and then
/// one thing about how it was won; on a loss, one plain line on why, and nothing taken away. All of
/// it is words: no number, total or meter, and none of it is paid in gear. The praise for how a
/// trial was won comes in kinds that cannot be ranked against one another, and never "the fastest".
/// Written against `docs/writers-guide.md`: Edda is dry, says "you", and names no adventurer.
public enum Afterwords {
    /// The fourteen ways of acting, side by side: what each class's trials teach. No two are the
    /// same (`problems()` checks the names), and each of that class's trial lines says its name.
    public static let ways: [ClassKind: (name: String, gist: String)] = [
        .warrior: ("standing fast", "Staying where it hurts, taking one thing at a time, and resting before the next."),
        .cleric: ("looking after someone", "Keeping your eyes on somebody else, and acting before they need it."),
        .paladin: ("holding in reserve", "Keeping the one good thing back for the moment it is for."),
        .ranger: ("keeping your distance", "Giving ground on purpose, and winning from further off."),
        .shadowKnight: ("fighting unfair", "Making a stronger enemy's strength the enemy's problem."),
        .druid: ("using what's there", "Winning with what the place offers: mud, thorns, a bear, an old man."),
        .monk: ("restraint", "Doing nothing, on purpose, until the moment to do something."),
        .bard: ("keeping time", "Holding several things up at once, and dropping none."),
        .rogue: ("choosing the moment", "Waiting for the one opening, and letting the rest go by."),
        .shaman: ("getting ready", "Doing the dull things first, in the right order, before the first blow."),
        .necromancer: ("the long view", "Letting a thing take as long as it takes, and never hurrying it."),
        .wizard: ("doing the sums", "Counting before casting: what they can take, what you can, and the distance between."),
        .magician: ("trusting your second", "Sending somebody else in first, and keeping them standing."),
        .enchanter: ("deciding who fights", "Choosing which of them are in the fight at all."),
    ]

    /// What every trial for more than one teaches, whoever sits in it.
    public static let together = "needing each other"

    /// Edda on each solo trial, by scenario id. Direction in brackets, as in `Assets/Voice/acting.txt`.
    static let solo: [String: String] = [
        "war3": "[flat] One at a time, and you sat down between. That's standing fast. It's most of the job and nobody sings about it.",
        "clr3": "[dry] You watched Osk and not yourself, the whole road. That's looking after someone. He won't thank you. They don't.",
        "pal3": "[flat] You kept the one good thing back for the Vigil-Breaker. That's holding in reserve. Most spend it on the first fright.",
        "rng3": "[dry] You gave ground the whole length of the hedge and won. That's keeping your distance. It isn't running if it works.",
        "shd3": "[flat] He was stronger, and you made that his problem. That's fighting unfair. I'd take it over a fair funeral.",
        "dru3": "[dry] Mud, a snare, and room to step back. That's using what's there. The hill does half of it if you let it.",
        "mnk3": "[flat] You lay in the dirt until one of them got bored. That's restraint. Doing nothing, on purpose, at the right moment.",
        "brd3": "[dry] Two songs going, and a sword besides. That's keeping time. Drop one and you're a poor swordsman who hums.",
        "rog3": "[flat] You waited for his back. That's choosing the moment. The gatemen never knew there was one.",
        "shm3": "[dry] Everything on before the first blow. That's getting ready. Dull to watch, and it's why you're standing here.",
        "nec3": "[flat] You let it take as long as it took. That's the long view. A slow win goes in my ledger the same as a quick one.",
        "wiz3": "[dry] Three bites to their two shocks, and you'd counted before you cast. That's doing the sums. Wizards who guess are brief.",
        "mag3": "[flat] You sent it in first and waited until they'd all turned. That's trusting your second. It's harder than fighting.",
        "enc3": "[dry] Two came, and you decided one of them wasn't in the fight. That's deciding who fights. Nobody else here gets to.",

        "war10": "[flat] Nobody to mend you, so you rested, and the chanters got bashed on time. Standing fast, with a clock in it.",
        "clr10": "[dry] Hale in front, three of the dead, and your eyes on his back throughout. Looking after someone, with more than one thing to look at.",
        "pal10": "[flat] One Lay on Hands, and an Oathbreaker drinking you. You still had it when it counted. Holding in reserve, and thirsty.",
        "rng10": "[dry] The poachers never laid a hand on you. That's keeping your distance. The bears kept theirs, which was civil of them.",
        "shd10": "[flat] You couldn't stand and take it, so you didn't stand. Fighting unfair. Frighten them, and drink while they run.",
        "dru10": "[dry] Bram did the swinging and you did everything else. Using what's there. This time what was there was an old man.",
        "mnk10": "[flat] Three at the fire, and you outwaited two. Restraint. Lying still is the hardest thing I ask of any of you.",
        "brd10": "[dry] Two songs, and walking, and never once stopping. Keeping time. They'd have caught a bard who paused to bow.",
        "rog10": "[flat] The wardens are all alive and none the wiser. Choosing the moment, and choosing not to have several others.",
        "shm10": "[dry] Slow first, then the rest, and Dunn walked home. Getting ready. The order matters more than the spells do.",
        "nec10": "[flat] Nothing died quickly and nothing needed to. The long view. You're the only one here who is never in a hurry.",
        "wiz10": "[dry] They never arrived. Doing the sums: two of their blows, three of your spells, and distance to make up the difference.",
        "mag10": "[flat] It took every blow meant for you, and you kept it standing. Trusting your second, and paying what that costs.",
        "enc10": "[dry] Two asleep and never once woken. Deciding who fights. The hard part is leaving them be, I'm told.",

        "war20": "[flat] The Stair-Captain hits like a door, and you'd saved Bulwark for the door. Standing fast, and knowing which blow to stand for.",
        "clr20": "[dry] Alone, so the one you looked after was you. Root one, banish the other. It still counts as looking after someone.",
        "pal20": "[flat] One grave at a time, and the Lay on Hands kept for the King. Holding in reserve, a whole barrow's worth.",
        "rng20": "[dry] A giant, a bow, and a pasture to back across. Keeping your distance. You used all of the pasture, I hear.",
        "shd20": "[flat] The Reeve can't be frightened, so you'd kept the skeleton and the Harm Touch for him. Fighting unfair, to a plan.",
        "dru20": "[dry] You borrowed a bear and were elsewhere when it remembered. Using what's there. Giving it back is part of borrowing.",
        "mnk20": "[flat] Four to a room, split by lying down, and a fist for the Hall-Singer each time he drew breath. Restraint, then none.",
        "brd20": "[dry] Four behind you, and you called it an audience. Keeping time: a dirge, a march, and all four worn down together.",
        "rog20": "[flat] A Steward who checks behind him, and you found your opening anyway, and again when he turned. Choosing the moment, twice.",
        "shm20": "[dry] Slowed, sickened, and you sitting out of reach of the stamping. Getting ready. Three giants and not one surprise.",
        "nec20": "[flat] You asked a dead knight firmly and sent it to the Abbess. The long view: somebody else's dead, on your errand.",
        "wiz20": "[dry] Four gathered, four snared, one pillar. Doing the sums. A spell on four costs what a spell on one does.",
        "mag20": "[flat] It held the front, you burned the back, and Burnout went on before the Overseer. Trusting your second, and on time.",
        "enc20": "[dry] Their champion, fighting for you, and the leash minded. Deciding who fights, and for whom.",

        "war30": "[flat] Four bouts, and a different habit broken in each. Standing fast isn't standing still. You've found that out.",
        "clr30": "[dry] You started the great heal before Anwen needed it. Looking after someone is seeing the blow that hasn't landed yet.",
        "pal30": "[flat] The ward does nothing to the living, so you stunned the chant and cut down the chanter. Holding in reserve, and knowing what for.",
        "rng30": "[dry] Nothing would snare, so you rooted, walked off, and shot. Keeping your distance, when the distance has to be made first.",
        "shd30": "[flat] The dead don't frighten, so you lay down until two lost interest. Fighting unfair. You stole that one from the monk.",
        "dru30": "[dry] A bear was no answer, so it was fire, all of it on the one troll. Using what's there, and knowing what isn't.",
        "mnk30": "[flat] A warden at every fire, and you fought none of them. Restraint. The quick ones came to you, as asked.",
        "brd30": "[dry] Oxen walked off, hounds sung to sleep, and the chant never dropped. Keeping time, with more of it to keep.",
        "rog30": "[flat] You watched a whole round before you moved. Then the mender, then the Bursar. Choosing the moment, in order.",
        "shm30": "[dry] They do what you do, and you did it first. Getting ready: slow the thrall, root one, poison the other past mending.",
        "nec30": "[flat] Nothing dead to borrow and nothing that runs. So skeleton, sleep, dark and rot. The long view, with no short cut in it.",
        "wiz30": "[dry] Each one mends while you catch your breath, so you didn't catch it. Doing the sums, and the sum said don't stop.",
        "mag30": "[flat] Your bolts slid off, so it was the sword and you were its squire. Trusting your second, all the way down.",
        "enc30": "[dry] A whole room asleep in one breath, and one woken at a time. Deciding who fights. Five came. One did.",
    ]

    /// A solo trial with no line of its own (the Third Proving and whatever comes later): the class's way, said plainly.
    static func soloFallback(_ k: ClassKind) -> String {
        "[flat] Won, and the same way you won the first one: \(ways[k]!.name). It only gets asked harder. It never gets asked differently."
    }

    /// Duos and trios, by the start of the scenario id.
    static let shared: [(prefix: String, line: String)] = [
        ("dread", "[flat] Slowed by one of you and frightened by the other. Neither half is a fight. That's needing each other, and it's allowed."),
        ("leash", "[dry] One of you put them to sleep and the other sent them on. Needing each other. Two halves of the one job."),
        ("fire", "[flat] The pet held its eye, and the knife went where its eye wasn't. Needing each other. A fair fight was never on offer."),
        ("thorn", "[dry] One of you wore the thorns and the other grew them. The rats did the rest. That's needing each other."),
        ("hold", "[flat] One held, one mended, one kept the room quiet. Take any of you out and it's a burial. Needing each other, by three."),
        ("pets", "[dry] Three of you, and none of you did the killing. You kept the ones that did at it. Needing each other, at one remove."),
        ("walk", "[flat] One slept it, one rooted it, one burned it, and nobody walked. Needing each other. A quiet byre is the proof."),
        ("watch", "[dry] Six recruits, and you brought back six. You never killed the swarm. You kept them standing through it. That's looking after someone."),
    ]

    /// Commissions, by the number that ends the id: alone for another's sake, two for a third, and the claim itself.
    static let commissions: [String: String] = [
        "1": "[flat] Somebody else's errand, and you ran it alone. They'll wear what you won. That's needing each other, from the other side.",
        "2": "[dry] Two of you, for the sake of a third who wasn't there. Needing each other. Nobody's work in this hall is only their own.",
        "3": "[flat] Your own claim, and you still couldn't make it alone. Good. That's needing each other. Remember who stood beside you.",
    ]

    /// A kind of praise for how a trial was won. None outranks another; when several are true the
    /// rarer is said, and never anything about speed.
    public enum Manner: String, CaseIterable {
        case persisted      // lost at least twice before this win
        case home           // won by someone who is usually left in the hall
        case unbriefed      // won without using anything the briefing named
        case sparing        // every caster finished with half their mana or more
        case warded         // the companion was never below half
        case unhurt         // alone, and never below half
        case nobodyFell     // more than one went, and nobody fell
    }

    static let manners: [Manner: [String]] = [
        .persisted: [
            "[flat] And that was not your first go at it. Good. The ones who get it first time learn less.",
            "[dry] You lost that before, more than once, and came back. That's the part I write down.",
            "[flat] It took a few tries. It was meant to. Practice is the one thing in this hall that isn't for sale.",
        ],
        .home: [
            "[dry] And won by one who's usually left minding the hall. I'll mention it to the others. Often.",
            "[flat] You don't go out much. Today you went out and won. Somebody ought to take that as a hint.",
        ],
        .unbriefed: [
            "[dry] The briefing said one thing and you did another, and it worked. I'll allow it. I'm writing down how.",
            "[flat] Not how it was meant to be done. Done, though. There's more than one right way, and you found a spare.",
        ],
        .sparing: [
            "[flat] And you'd plenty left at the end of it. Half of what you had, unspent. That's judgment.",
            "[dry] You finished with breath in hand. Spending less than you could is a skill. Ask a wizard. Ask twice.",
        ],
        .warded: [
            "[flat] And they were never close to falling. Whoever you look after next should be so lucky.",
            "[dry] Never once in danger, the one you were minding. They'll think it was easy. Let them.",
        ],
        .unhurt: [
            "[flat] And you were never in real trouble in there. Not once below half. That's what clean looks like.",
            "[dry] Hardly a mark on you. I checked. I'll have the bandages put back in the cupboard.",
        ],
        .nobodyFell: [
            "[dry] And nobody fell. Everyone who went in walked out on their own feet. I like a short page.",
            "[flat] All of you up at the end of it. That isn't luck. Luck doesn't do it for everyone at once.",
        ],
    ]

    /// Why a trial was lost, as far as the sim can tell. The first that fits is said.
    public enum Reason: String, CaseIterable {
        case ward           // the companion fell
        case nearly         // the objective was nearly down
        case unused         // something the briefing named was never used
        case crowd          // too many at once
        case dry            // out of mana
        case mended         // the monsters healed what was done to them
        case early          // nothing was killed at all
        case plain          // none of the above
    }

    /// `%@` is the companion, the objective or the ability, where there is one.
    static let reasons: [Reason: String] = [
        .ward: "[plain] %@ fell, and that's the trial. Watch them and not the fight. Start the mending while they still look fine.",
        .nearly: "[plain] %@ was nearly down. There's nothing wrong with the plan. The same again, and it goes your way.",
        .unused: "[plain] The briefing asked for %@, and you never used it. Try it their way once before you try your own.",
        .crowd: "[plain] Too many on you at once. That's the whole of it. Fewer at a time, however you manage it.",
        .dry: "[plain] You ran dry before they did. Sit longer between fights, or spend less on each one.",
        .mended: "[plain] They mended what you broke. Whoever is doing the mending goes first, or gets stopped mid-word.",
        .early: "[plain] That was quick. Nothing's taken off you for it. Read the briefing again. I'll be here.",
        .plain: "[plain] Lost, and nothing's taken off you for it. It's a fixed problem. It'll be the same problem tomorrow.",
    ]

    /// Ranks that end (to-do 72): what Edda says when a commission is won at its top rank for the
    /// first time. Nothing climbs past it, and somebody says so.
    static let enough = "[flat] That's the top of it. There's no rank above this one and I'm not inventing one. Enough. It's allowed to be finished."
    public static func topRank() -> Spoken { spoken(enough) }

    // MARK: What happened

    /// What a trial's afterword can turn on.
    public struct Facts {
        public var scenario = ""
        public var seats: [ClassKind] = []          // who went, in the group
        public var won = false
        public var lostBefore = 0                   // losses at this trial since it was last won
        public var usuallyHome = false
        public var briefed: [(id: String, name: String)] = []   // what the briefing named, that somebody along knows
        public var used: [String: Int] = [:]
        public var manaLeft: Double? = nil          // the least any caster finished with, as a fraction; nil with no caster
        public var lowest = 1.0                     // the least health anybody who went was left with
        public var wardName: String? = nil
        public var wardLowest: Double? = nil
        public var wardFell = false
        public var fell = 0
        public var kills = 0
        public var mostAtOnce = 0
        public var foeHealing = 0.0, foeHealth = 1.0
        public var objective = "", objectiveLeft = 1.0   // the objective's name, and the fraction of its health left
        public init() {}
    }

    /// The abilities a trial's briefing names, in the order it names them: the card's blurb and
    /// what the narrator says walking in.
    public static func briefed(_ scenario: Scenario, for party: [Actor], level: (Actor, Ability) -> Int) -> [(id: String, name: String)] {
        let text = scenario.blurb + " " + (Story.trialScenes.first { $0.key == scenario.id }?.say.joined(separator: " ") ?? "")
        var found: [(Int, String, String)] = []
        var seen = Set<String>()
        for a in party {
            for id in a.abilities where !seen.contains(id) {
                guard let ab = Abilities.all[id] else { continue }
                // As the briefing would say it: the rank's own name, without the numeral the spell book adds.
                let name = (ab.ranks.isEmpty ? ab.name : ab.resolved(level: level(a, ab), cls: a.character?.cls).name)
                    .replacingOccurrences(of: " [IVX]+$", with: "", options: .regularExpression)
                for n in Set([name, ab.name]) where n.count > 3 {
                    if let r = text.range(of: "\\b\(NSRegularExpression.escapedPattern(for: n))\\b", options: .regularExpression) {
                        seen.insert(id); found.append((text.distance(from: text.startIndex, to: r.lowerBound), id, name)); break
                    }
                }
            }
        }
        return found.sorted { $0.0 < $1.0 }.map { ($0.1, $0.2) }
    }

    /// Read off a trial that has just ended.
    public static func facts(of sim: Simulation, won: Bool, lostBefore: Int, usuallyHome: Bool) -> Facts {
        var f = Facts()
        let wards = sim.wardIDs
        let went = (sim.characters + sim.escaped).filter { !wards.contains($0.id) }
        f.scenario = sim.scenario.id
        f.seats = went.compactMap { $0.character?.cls }
        f.won = won; f.lostBefore = lostBefore; f.usuallyHome = usuallyHome
        f.briefed = briefed(sim.scenario, for: went) { sim.castLevel($0, $1) }
        f.used = sim.used
        let casters = went.filter { $0.maxMana > 0 }
        f.manaLeft = casters.map { $0.mana / $0.maxMana }.min()
        f.lowest = went.map { sim.lowest[$0.id] ?? 1 }.min() ?? 1
        if let w = wards.first {
            f.wardName = sim.scenario.wards.first?.name
            f.wardLowest = wards.map { sim.lowest[$0] ?? 1 }.min()
            f.wardFell = wards.contains { !(sim.actor($0)?.alive ?? true) }
            _ = w
        }
        f.fell = went.filter { !$0.alive || ($0.character.map { sim.fell.contains($0.id) } ?? false) }.count
        f.kills = sim.kills
        f.mostAtOnce = sim.mostAtOnce
        f.foeHealing = sim.foeHealing
        let boss = sim.actors.first { $0.tmpl?.key == sim.scenario.objective }
        f.objective = sim.scenario.objectiveName
        f.objectiveLeft = boss.map { $0.alive ? $0.hp / max(1, $0.maxHP) : 0 } ?? (won ? 0 : 1)
        f.foeHealth = max(1, boss?.maxHP ?? 1)
        return f
    }

    // MARK: What is said

    /// The line for what a trial taught, or nil for something that is not a trial.
    public static func taught(_ scenario: Scenario) -> String? {
        guard !scenario.classes.isEmpty else { return nil }
        let id = scenario.id
        if let l = solo[id] { return l }
        if let l = shared.first(where: { id.hasPrefix($0.prefix) })?.line { return l }
        if isCommission(id), let l = commissions[String(id.suffix(1))] { return l }
        if scenario.solo { return soloFallback(scenario.classes[0]) }
        return nil
    }

    /// "cwar1": c, a class, and which of its three.
    static func isCommission(_ id: String) -> Bool { id.hasPrefix("c") && id.count == 5 && id.dropLast().allSatisfy { $0.isLetter } && (id.last?.isNumber ?? false) }

    /// Every kind of praise that is true of a win, rarest first.
    public static func manners(_ f: Facts) -> [Manner] {
        guard f.won else { return [] }
        var m: [Manner] = []
        if f.lostBefore >= 2 { m.append(.persisted) }
        if f.usuallyHome { m.append(.home) }
        if !f.briefed.isEmpty && f.briefed.allSatisfy({ (f.used[$0.id] ?? 0) == 0 }) { m.append(.unbriefed) }
        if let left = f.manaLeft, left >= 0.5, f.kills > 0 { m.append(.sparing) }
        if let w = f.wardLowest, !f.wardFell, w >= 0.5 { m.append(.warded) }
        if f.seats.count == 1, f.wardName == nil, f.lowest >= 0.5 { m.append(.unhurt) }
        if f.seats.count > 1, f.fell == 0 { m.append(.nobodyFell) }
        return m
    }

    /// Why a trial was lost.
    public static func reason(_ f: Facts) -> (Reason, String?) {
        if f.wardFell, let w = f.wardName { return (.ward, w) }
        if f.kills == 0 && f.objectiveLeft > 0.75 {
            if let b = f.briefed.first, f.briefed.allSatisfy({ (f.used[$0.id] ?? 0) == 0 }) { return (.unused, b.name) }
            return (.early, nil)
        }
        if f.objectiveLeft > 0 && f.objectiveLeft <= 0.25 { return (.nearly, f.objective) }
        // Only when nothing the briefing named was tried: one thing left out may not have been wanted.
        if let b = f.briefed.first, f.briefed.allSatisfy({ (f.used[$0.id] ?? 0) == 0 }) { return (.unused, b.name) }
        if f.mostAtOnce >= f.seats.count + 2 { return (.crowd, nil) }
        if let left = f.manaLeft, left < 0.1 { return (.dry, nil) }
        if f.foeHealing >= 0.3 * f.foeHealth { return (.mended, nil) }
        return (.plain, nil)
    }

    /// What Edda says about a trial that has just ended: one or two lines on a win, one on a loss,
    /// none for a run that was left or was no trial. `heard` is every line this save has had; what a
    /// trial taught is said once, and the praise is varied while there is a variant unheard.
    public static func said(_ f: Facts, scenario: Scenario, lost: Bool, heard: Set<String>) -> [Spoken] {
        guard !scenario.classes.isEmpty else { return [] }
        var out: [Spoken] = []
        if f.won {
            if let t = taught(scenario).map(spoken), !heard.contains(t.id) { out.append(t) }
            if let kind = manners(f).first, let lines = manners[kind]?.map(spoken) {
                let n = scenario.id.unicodeScalars.reduce(0) { $0 + Int($1.value) }
                out.append(lines.first { !heard.contains($0.id) } ?? lines[n % lines.count])
            }
        } else if lost {
            let (r, word) = reason(f)
            out.append(spoken((reasons[r] ?? "").replacingOccurrences(of: "%@", with: word ?? "")))
        }
        return out
    }

    public static func spoken(_ directed: String) -> Spoken {
        let text = directed.replacingOccurrences(of: "\\[[^\\]]*\\]\\s*", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return Spoken(id: Story.lineID("edda", text), speaker: "edda", name: Story.npc["edda"]?.name ?? "Edda", text: text)
    }

    /// Every line as it would be recorded, with what it is for. A loss that names something is
    /// left out: its words depend on the trial.
    public static func script() -> [(tag: String, directed: String)] {
        var rows: [(String, String)] = []
        for (id, l) in solo.sorted(by: { $0.key < $1.key }) { rows.append(("taught/" + id, l)) }
        for s in shared { rows.append(("taught/" + s.prefix, s.line)) }
        for (n, l) in commissions.sorted(by: { $0.key < $1.key }) { rows.append(("taught/commission\(n)", l)) }
        for k in ClassKind.allCases { rows.append(("taught/later/\(k.rawValue)", soloFallback(k))) }
        for m in Manner.allCases { for l in manners[m] ?? [] { rows.append(("won/" + m.rawValue, l)) } }
        for r in Reason.allCases { if let l = reasons[r], !l.contains("%@") { rows.append(("lost/" + r.rawValue, l)) } }
        rows.append(("won/toprank", enough))
        rows += Sitting.script()
        return rows
    }

    /// Lines missing, repeated or against the guide's hard rules. Empty when all is well.
    public static func problems() -> [String] {
        var bad: [String] = []
        let names = Set(ways.values.map { $0.name })
        if ways.count != ClassKind.allCases.count || names.count != ways.count { bad.append("the fourteen ways are not fourteen different ones") }
        let people = ClassKind.allCases.map { $0.guide.name.lowercased() }
        var seen = Set<String>()
        for z in World.trials { for s in z.scenarios where !s.classes.isEmpty {
            guard let l = taught(s) else { bad.append("\(s.id): nothing is said about what it taught"); continue }
            let commission = isCommission(s.id)
            let way = s.id == "watch" ? ways[.cleric]!.name : s.solo && !commission ? ways[s.classes[0]]!.name : together
            if !l.lowercased().contains(way) { bad.append("\(s.id): does not name '\(way)'") }
        } }
        for id in solo.keys where World.scenario(id) == nil { bad.append("a line for '\(id)', which is no trial") }
        for (tag, l) in script() {
            let t = spoken(l).text
            if !l.hasPrefix("[") { bad.append("no direction: \(t)") }
            if t.contains("!") { bad.append("an exclamation mark: \(t)") }
            if !tag.hasPrefix("sitting/"), t.split(separator: " ").count > 28 { bad.append("more than twenty-eight words (\(tag)): \(t)") }
            if !seen.insert(t).inserted { bad.append("line twice: \(t)") }
            let words = t.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
            for n in people where words.contains(n) { bad.append("says the name \(n): \(t)") }
            for w in ["fastest", "quickest", "record"] where words.contains(w) { bad.append("ranks by speed: \(t)") }
        }
        for m in Manner.allCases where (manners[m] ?? []).isEmpty { bad.append("no praise for \(m.rawValue)") }
        for r in Reason.allCases where reasons[r] == nil { bad.append("no line for losing by \(r.rawValue)") }
        return bad
    }
}
