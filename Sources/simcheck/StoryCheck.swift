import Foundation
import GameCore

/// `simcheck story`: checks the story content against the world, proves each puzzle can be solved and
/// each object reached, and plays every quest through its dialogue. `simcheck story export <file>`
/// writes every spoken line, with its voice-file id and the speaker's casting note, as tab-separated text.
func storyCheck(_ args: [String], party: [Character]) {
    if args.count > 3, args[2] == "export" {
        // One row per spoken paragraph, in the order it is heard. `scene` groups the lines of one reply,
        // so a voice generator can give each line the ones before and after it as context.
        func clean(_ t: String) -> String { t.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ") }
        var out = "id\tspeaker\tscene\ttext\n", n = 0, seen = Set<String>()
        for p in Story.people { for (ti, t) in p.topics.enumerated() { for l in Story.lines(p.id, t) where seen.insert(l.id).inserted {
            out += "\(l.id)\t\(l.speaker)\t\(p.id)/\(t.key)/\(ti)\t\(clean(l.text))\n"; n += 1
        } } }
        for p in Story.people { for l in Story.introduction(p.id) where seen.insert(l.id).inserted {
            out += "\(l.id)\t\(l.speaker)\tintro/\(p.id)\t\(clean(l.text))\n"; n += 1
        } }
        for h in Story.hints {
            out += "\(Story.lineID(h.who, h.text))\t\(h.who)\thint/\(h.place)/\(h.id)\t\(clean(h.text))\n"; n += 1
        }
        for (who, text) in Story.holdingLines.sorted(by: { $0.key < $1.key }) where !who.isEmpty {
            out += "\(Story.lineID(who, text))\t\(who)\t\(who)/holding\t\(clean(text))\n"; n += 1
        }
        for nt in Story.notes + Story.chapters.map({ $0.note }) { for l in Story.lines(nt) {
            out += "\(l.id)\t\(l.speaker)\tnote/\(nt.id)\t\(clean(l.text))\n"; n += 1
        } }
        for k in ClassKind.allCases { let l = k.guide.pitchLine
            out += "\(l.id)\t\(l.speaker)\tclass/\(k.rawValue)\t\(clean(l.text))\n"; n += 1
        }
        for r in Remarks.all { for s in r.said { let l = s.spoken()
            out += "\(l.id)\t\(l.speaker)\tremark/\(r.event.rawValue)/\(r.id)\t\(clean(l.text))\n"; n += 1
        } }
        for r in Afterwords.script() { let l = Afterwords.spoken(r.directed)
            out += "\(l.id)\t\(l.speaker)\tafterword/\(r.tag)\t\(clean(l.text))\n"; n += 1
        }
        try? out.write(toFile: args[3], atomically: true, encoding: .utf8)
        print("wrote \(n) lines to \(args[3])")
        return
    }
    var failures = Story.problems() + Remarks.problems() + Songbook.problems() + Afterwords.problems() + Sitting.problems()

    // Every object can be walked to, and every puzzle has a way through.
    var open = QuestLog()
    for q in Story.quests { open.stage[q.id] = 0 }
    open.items["boxkey"] = 1
    for z in World.zones { for s in z.scenarios {
        func fresh() -> Simulation { Simulation(scenario: s, party: party, seed: 1, quests: open) }
        let sim = fresh()
        guard let me = sim.characters.first else { continue }
        for (zi, pz) in sim.puzzles.enumerated() {
            switch pz.kind {
            case .order, .chain, .together: for id in pz.props { sim.use(id, by: me) }
            case .lights:
                // Try every set of objects to press; pressing one twice undoes it, so that is all there is.
                var found: [String]?
                for mask in 0..<(1 << pz.props.count) where found == nil {
                    let t = fresh()
                    let press = pz.props.enumerated().filter { mask >> $0.offset & 1 == 1 }.map { $0.element }
                    for id in press { t.use(id, by: t.characters[0]) }
                    if t.puzzles[zi].solved { found = press }
                }
                if let f = found { for id in f { sim.use(id, by: me) }; print("  \(pz.id): press \(f.map { $0.split(separator: ".").last ?? "" }.joined(separator: ", "))") }
            }
            if !sim.puzzles[zi].solved { failures.append("\(pz.id): cannot be solved") }
            if !sim.quests.has("solved." + pz.id) { failures.append("\(pz.id): solving it is not recorded") }
        }
        for p in sim.props where p.kind == .door && !p.on { sim.use(p.id, by: me) }
        for p in sim.props {
            if p.kind == .door { if !p.on { failures.append("\(p.id): never opens") }; continue }
            let spots = (-1...1).flatMap { dy in (-1...1).map { dx in Vec2(p.pos.x + Double(dx), p.pos.y + Double(dy)) } }.filter { sim.map.walk($0) }
            if !spots.contains(where: { !sim.map.path(from: sim.start, to: $0).isEmpty }) { failures.append("\(p.id): cannot be reached") }
        }
        for m in sim.actors where !m.isCharacter && sim.map.path(from: sim.start, to: m.pos).isEmpty { failures.append("\(s.id): \(m.name) at \(Int(m.pos.x)),\(Int(m.pos.y)) is walled in") }
        print("\(s.id): \(sim.props.count) objects, \(sim.puzzles.count) puzzles")
    } }

    // Play each quest: talk to the giver until it starts, do each step's deeds, talk to whoever wants the report.
    var log = QuestLog()
    func converse(_ who: String, taking: String? = nil, until done: () -> Bool) {
        // Hailed again for as long as there is something new to hear: news is said once and then gives way.
        var asked = Set<String>(), queue = ["hail"], hails = 0, last: [String] = []
        while let k = queue.first, !done() {
            queue.removeFirst()
            guard k == "hail" || asked.insert(k).inserted, let t = Story.reply(who, k, log, level: 50) else { continue }
            if k == "hail" { hails += 1; if t.say == last || hails > 8 { continue }; last = t.say; queue.append("hail") }
            // Looking for one quest, no other is taken on the way: a giver holds the next while one is in hand.
            if let want = taking, t.deeds.contains(where: { if case .start(let x) = $0 { return x != want }; return false }) { continue }
            _ = Story.perform(t.deeds, &log)
            queue.append(contentsOf: Story.keywords(in: t.say))
        }
    }
    // One quest at a time from each giver (to-do 85). Before a quest is taken here, with nothing of
    // its giver's in hand, the same conversation is tried with an earlier or later piece of that
    // giver's work under way: it must not start, the giver must not carry the "!" of work on
    // offer, and the line that sends the guild back must be heard. Somebody else's work in hand
    // must not hold it. Then it is taken for real, which proves the rule leaves every quest reachable.
    var heldBack = 0
    for q in Story.quests {
        if let own = Story.quests.first(where: { $0.giver == q.giver && $0.id != q.id && !log.done.contains($0.id) }) ?? Story.quests.first(where: { $0.giver == q.giver && $0.id != q.id }),
           let n = Story.npc[q.giver] {
            let kept = log
            let free = Story.mark(n, log, level: 50) == "!"
            log.stage[own.id] = 0       // in hand, and still counted as done if it was, so that only the rule can be what holds the offer
            // Was it on offer without the rule? Only then is its being held the rule's doing.
            if free && Story.mark(n, log, level: 50) == "!" { failures.append("\(q.id): \(q.giver) shows work on offer while \(own.id) is in hand") }
            var told = false
            var asked = Set<String>(), queue = ["hail"]
            while let k = queue.first {
                queue.removeFirst()
                guard asked.insert(k).inserted, let t = Story.reply(q.giver, k, log, level: 50) else { continue }
                if t.say == [Story.holding(q.giver)] { told = true }
                if t.deeds.contains(where: { if case .start(q.id) = $0 { return true }; return false }) { failures.append("\(q.id): \(q.giver) gives it while \(own.id) is in hand") }
                queue.append(contentsOf: Story.keywords(in: t.say))
            }
            // Where the giver's talk never comes round to the offer at all (they speak of the work in
            // hand), there is nothing to explain; where it does, the line is what is heard.
            if told { heldBack += 1 }
            log = kept
            if let other = Story.quests.first(where: { $0.giver != q.giver && !log.done.contains($0.id) && $0.id != q.id }) {
                log.stage[other.id] = 0
                if free && Story.mark(n, log, level: 50) != "!" { failures.append("\(q.id): \(q.giver) holds it back for \(other.giver)'s \(other.id)") }
                log = kept
            }
        }
        converse(q.giver, taking: q.id) { log.stage[q.id] != nil }
        guard log.stage[q.id] != nil else { failures.append("\(q.id): \(q.giver) never offers it"); continue }
        var guardCount = 0
        while let s = log.stage[q.id], guardCount < 10 {
            guardCount += 1
            for (i, g) in q.stages[s].goals.enumerated() {
                switch g.kind {
                case .kill: log.counts["\(q.id)/\(s)/\(i)"] = g.count
                case .collect(let it): log.items[it] = g.count
                case .flag(let f):
                    if f.hasPrefix("met.") { converse(String(f.dropFirst(4))) { log.has(f) } }
                    else if f == "sky.settled" { converse("ysolde") { log.has(f) } }
                    else { log.set(f) }
                    if f == "debt.settled" { log.set("end.returned") }      // this run gives the First Fire back; the other endings are played below
                    if f == "sky.settled", !log.has("sky.asked") { failures.append("opensky: the Elder cannot be answered") }
                case .talk: break
                }
            }
            for g in q.stages[s].goals { if case .talk(let n) = g.kind { converse(n) { log.stage[q.id] != s } } }
            Story.settle(&log)
        }
        if !log.done.contains(q.id) { failures.append("\(q.id): stuck at step \(log.stage[q.id] ?? -1)") }
    }
    // The other three endings: the wyrm dead, and each of the three who want the First Fire can be told yes.
    for (who, flag) in [("tam", "end.kept"), ("hesk", "end.given"), ("edda", "end.cold")] {
        let kept = log
        log = QuestLog(); log.done = kept.done.filter { $0 != "firstfire" }; log.stage["firstfire"] = 2; log.set("slain.vaskyr"); log.set("debt.settled")
        converse("maren") { false }
        converse(who) { log.done.contains("firstfire") }
        if !log.done.contains("firstfire") || !log.has(flag) { failures.append("firstfire: \(who) cannot be told yes") }
        for p in Story.people where p.inTown != nil { converse(p.id) { false } }      // everyone's last word can be said
        log = kept
    }
    for c in Story.chapters where !Story.test(c.when, log, level: 50) && c.note.id != "ch.fewer" && !c.note.id.hasPrefix("ch.kept") && !c.note.id.hasPrefix("ch.given") && !c.note.id.hasPrefix("ch.cold") {
        failures.append("chapter \(c.note.id): never opened")
    }
    // Giving the First Fire back: it can be lifted from the forge, and laying it on the chain ends the Roost without a fight.
    if let forge = World.scenario("ember2"), let roost = World.scenario("ember3") {
        var q = QuestLog(); q.stage["firstfire"] = 1; q.stage["lastclause"] = 1
        let a = Simulation(scenario: forge, party: party, seed: 1, quests: q)
        a.use("ember2.cradle", by: a.characters[0])
        if (a.quests.items["firstfire"] ?? 0) != 1 { failures.append("ember2.cradle: the First Fire cannot be lifted") }
        let b = Simulation(scenario: roost, party: party, seed: 1, quests: a.quests)
        b.use("ember3.chain", by: b.characters[0])
        for _ in 0..<30 where b.outcome == nil { b.step(0.1) }
        var won = false
        if case .victory? = b.outcome { won = true }
        if !won || !b.quests.has("end.returned") || b.actors.contains(where: { $0.tmpl?.key == "vaskyr" }) { failures.append("ember3.chain: giving it back does not end the Roost") }
        if b.quests.stage["lastclause"] != nil || b.quests.stage["firstfire"] != 2 { failures.append("ember3.chain: the quests did not follow") }
        print("the First Fire lifted and given back: Roost \(won ? "ended without a fight" : "NOT ended")")
    }
    // In a live zone: a character sent to read a stone walks there and reads it, and a hunting party's kills are counted.
    if let s = World.scenario("tusk1") {
        var q = QuestLog(); q.stage["first_pull"] = 0; q.stage["strongbox"] = 0
        let walk = Simulation(scenario: s, party: party, seed: 1, quests: q)
        walk.enqueue(.control(walk.characters[0].id))
        walk.enqueue(.use(walk.characters[0].id, "tusk1.marker"))
        var t = 0.0
        while t < 60 && !walk.quests.has("used.tusk1.marker") { walk.step(0.1); t += 0.1 }
        if walk.reading != "marker" { failures.append("tusk1.marker: sent to read it and did not") } else { print(String(format: "walked to the boundary stone and read it in %.0f s", t)) }
        var two = makeParty(level: 3, size: 2)
        two[0].rules.insert(Rule(.partyRested, 60, Special.pull), at: 0)
        let hunt = Simulation(scenario: s, party: two, seed: 2, quests: q)
        hunt.enqueue(.mode(.hold))      // camp at the entrance and pull to it, as the scenario harness does
        t = 0
        while t < 360 && hunt.outcome == nil { hunt.step(0.1); t += 0.1 }
        let n = hunt.quests.counts["first_pull/0/0"] ?? 0
        print("six minutes hunting: \(hunt.kills) kills, \(n)/5 pawns counted, key \(hunt.quests.items["boxkey"] ?? 0)")
        if n == 0 { failures.append("first_pull: pawns died and none were counted") }
        let pages = hunt.quests.flags.filter { $0.hasPrefix("hint.") }.map { String($0.dropFirst(5)) }
        print("field-book notes that came up: \(pages.joined(separator: ", "))")
        if !pages.contains("walk") || !pages.contains("sit") { failures.append("field book: the opening notes never appeared") }
    }
    let script = Story.script()
    let words = script.reduce(0) { $0 + $1.text.split(separator: " ").count }
    print("one quest at a time from each giver: \(heldBack) of \(Story.quests.count) offers held back with the giver's line said, other work of theirs being in hand")
    print("\(Story.quests.count) quests (\(log.done.count) played through), \(Story.people.count - 1) people, \(Story.notes.count) things to read, \(script.count) spoken lines, \(words) words")
    print(failures.isEmpty ? "story: all good" : "story: \(failures.count) PROBLEMS\n  " + failures.joined(separator: "\n  "))
}
