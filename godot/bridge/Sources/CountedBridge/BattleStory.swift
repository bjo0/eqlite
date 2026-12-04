import Foundation
import GameCore
import SwiftGodot

/// One exchange: what you said, what was said back, and what you can ask about next.
struct Conversation {
    let npc: String
    var said: String?
    var lines: [Spoken]
    var options: [String]
    var news: [String]
}

/// One paragraph on a story card, or a row that can be clicked.
struct Para {
    var text: String
    var size = 13
    var color = grey(1, 0.92)
    var gap = 7.0
    var act: (() -> Void)? = nil
    var indent = 0.0
}

/// Talking to people, the journal, the field book's notes, and the recorded voices and music that go
/// with them. The words and the quest log are the rules' (Story); this only shows and plays them.
extension Battle {
    var storyOpen: Bool { talk != nil || note != nil || journal }
    var partyLevel: Int { sim.characters.map { $0.level }.max() ?? 1 }

    /// The words as they are read: no [keyword] brackets and no asterisks.
    func plain(_ s: String) -> String { s.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "").replacingOccurrences(of: "*", with: "") }

    // MARK: Talking

    func say(to who: String, _ key: String = "hail") {
        var log = sim.quests
        guard let t = Story.reply(who, key, log, level: partyLevel) else { return }
        let news = Story.perform(t.deeds, &log)
        // The first words with someone: the narrator says who they are and what they look like.
        var intro: [Spoken] = []
        if key == "hail", !log.has("intro." + who) {
            if !log.has("met." + who) || Story.npc[who]?.inTown == nil { intro = Story.introduction(who) }
            log.set("intro." + who)
        }
        if Story.npc[who]?.inTown != nil { log.set("met." + who) }
        sim.quests = log
        for n in news { sim.log.append(n) }
        // A greeting starts the conversation over; a question asked within it carries the lines not yet asked about.
        var options = (talk?.npc == who && key != "hail" ? talk?.options ?? [] : []).filter { $0 != key }
        for k in Story.keywords(in: t.say) where !options.contains(k) && k != key { options.append(k) }
        talk = Conversation(npc: who, said: key == "hail" || who == "scene" ? nil : (t.ask ?? "What about \(key)?"),
                            lines: intro + Story.lines(who, t), options: options.filter { Story.reply(who, $0, log, level: partyLevel) != nil }, news: news)
        storyScroll = 0
        speak(talk!.lines.map { $0.id })
    }

    func endTalk() { talk = nil; stopVoice() }
    func openNote(_ n: Note) { note = n; storyScroll = 0; speak(Story.lines(n).map { $0.id }) }
    func closeNote() { note = nil; stopVoice() }

    // MARK: Cards

    /// A card in the middle of the screen: a heading, paragraphs that scroll if there are too many, and
    /// rows to click along the bottom. Returns nothing; clicks are left in `hits`.
    func storyCard(title: String, tint: Color = rgb(0xFFD24A), under: String = "", body: [Para], foot: [Para], width w: Double = 600) {
        guard let f = uiFont else { return }
        let l = hud
        hits.append((0, 0, size.x, size.y, {}))          // nothing under the card takes a click
        l.box(0, 0, size.x, size.y, grey(0, 0.4))
        let inner = w - 48
        func tall(_ p: Para) -> Double { Double(f.getMultilineStringSize(text: p.text, alignment: .left, width: inner - p.indent, fontSize: Int32(p.size)).y) + p.gap }
        let footH = foot.reduce(0) { $0 + ($1.act != nil ? 30 : tall($1)) }
        let headH = 46.0 + (under.isEmpty ? 0 : 18)
        let room = size.y - 40 - headH - footH - 34
        let bodyH = body.reduce(0) { $0 + tall($1) }
        let shown = min(bodyH, room)
        let h = headH + shown + 14 + footH + 20
        let x = (size.x - w) / 2, y = max(10, (size.y - h) / 2)
        l.box(x, y, w, h, Color(r: 0.09, g: 0.075, b: 0.055, a: 0.96)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
        l.text(title, x + 24, y + 32, 18, tint, clip: inner)
        if !under.isEmpty { l.text(under, x + 24, y + 52, 11, dim, clip: inner) }
        // The paragraphs: only those that fit whole are drawn, and the wheel moves through the rest.
        storyScroll = max(0, min(storyScroll, bodyH - shown))
        storyRect = (x, y + headH, w, shown)
        var cy = y + headH - storyScroll
        for p in body {
            let ph = tall(p)
            if cy >= y + headH - 1 && cy + ph - p.gap <= y + headH + shown + 1 {
                if p.act != nil && mouse.x >= x + 12 && mouse.x < x + w - 12 && mouse.y >= cy && mouse.y < cy + ph { l.box(x + 12, cy - 2, w - 24, ph - p.gap + 4, yellow.faded(0.16)) }
                l.drawMultilineString(font: f, pos: V(x + 24 + p.indent, cy + Double(p.size)), text: p.text, alignment: .left, width: inner - p.indent, fontSize: Int32(p.size), modulate: p.color)
                if let act = p.act { hits.append((x + 12, cy - 2, w - 24, ph - p.gap + 4, act)) }
            }
            cy += ph
        }
        if bodyH > shown {
            let th = shown * shown / bodyH
            l.box(x + w - 7, y + headH + (shown - th) * storyScroll / (bodyH - shown), 3, th, grey(1, 0.4))
        }
        cy = y + headH + shown + 8
        l.box(x + 16, cy, w - 32, 1, grey(1, 0.15)); cy += 6
        for p in foot {
            guard let act = p.act else {
                l.drawMultilineString(font: f, pos: V(x + 24, cy + Double(p.size)), text: p.text, alignment: .left, width: inner, fontSize: Int32(p.size), modulate: p.color)
                cy += tall(p); continue
            }
            let hot = mouse.x >= x + 16 && mouse.x < x + w - 16 && mouse.y >= cy && mouse.y < cy + 27
            l.box(x + 16, cy, w - 32, 27, grey(1, hot ? 0.2 : 0.09)); l.edge(x + 16, cy, w - 32, 27, grey(1, 0.3))
            l.text(p.text, x + 28, cy + 18, 12, p.color, clip: w - 60)
            hits.append((x + 16, cy, w - 32, 27, act))
            cy += 30
        }
    }

    func paintStory() {
        fieldNote()
        if let t = talk {
            let who = Story.npc[t.npc]
            var body: [Para] = []
            if let said = t.said { body.append(Para(text: "You: \u{201C}\(said)\u{201D}", size: 12, color: dim)) }
            for line in t.lines {
                if line.speaker == "narrator" { body.append(Para(text: plain(line.text), color: grey(0.75))) }
                else { body.append(Para(text: (line.speaker != t.npc ? "\(line.name): " : "") + plain(line.text))) }
            }
            for n in t.news { body.append(Para(text: n, size: 12, color: green)) }
            var foot: [Para] = []
            for (i, k) in t.options.prefix(9).enumerated() {
                let ask = Story.reply(t.npc, k, sim.quests, level: partyLevel)?.ask ?? "What about \(k)?"
                let npc = t.npc
                foot.append(Para(text: "\(i + 1)   \(ask)", act: { [unowned self] in self.say(to: npc, k) }))
            }
            foot.append(Para(text: t.npc == "scene" ? "Continue  (Esc)" : "Farewell  (Esc)", color: t.options.isEmpty ? grey(1) : dim, act: { [unowned self] in self.endTalk() }))
            if voiceBusy { foot.append(Para(text: "Stop the voice", color: dim, act: { [unowned self] in self.stopVoice() })) }
            storyCard(title: who.map { $0.name.isEmpty ? sim.scenario.name : $0.name } ?? sim.scenario.name, tint: who.map { rgb($0.color) } ?? rgb(0xFFD24A),
                      under: who?.title ?? "", body: body, foot: foot)
        } else if let n = note {
            let kept = n.id.hasPrefix("ch.") ? "From the account of the Ember Compact. Kept in the journal." : n.id.hasPrefix("song.") ? "From Lark's songbook. Kept in the journal." : "Kept in the journal."
            var foot = [Para(text: kept, size: 10, color: dim), Para(text: "Close  (Esc)", act: { [unowned self] in self.closeNote() })]
            if voiceBusy { foot.append(Para(text: "Stop the voice", color: dim, act: { [unowned self] in self.stopVoice() })) }
            storyCard(title: n.title, body: n.text.components(separatedBy: "\n\n").map { Para(text: $0, gap: 10) }, foot: foot, width: 560)
        } else if journal { paintJournal() }
    }

    // MARK: Journal

    func paintJournal() {
        let log = sim.quests
        var body: [Para] = []
        func head(_ s: String) { body.append(Para(text: s.uppercased(), size: 10, color: rgb(0xC8A860), gap: 5)) }
        let active = Story.quests.filter { log.stage[$0.id] != nil }
        if active.isEmpty && log.done.isEmpty {
            body.append(Para(text: "Nothing yet. The people of Fordwatch have work for the guild: start with Edda Rourke.", size: 12, color: dim))
        }
        for q in active {
            let s = log.stage[q.id] ?? 0
            guard s < q.stages.count else { continue }
            head("\(q.name), level \(q.level)")
            body.append(Para(text: q.stages[s].journal, size: 12, gap: 4))
            for (i, g) in q.stages[s].goals.enumerated() {
                let have = Story.progress(q, s, i, log), done = have >= g.count
                let place = g.scenario.flatMap { World.scenario($0)?.name }.map { "   (\($0))" } ?? ""
                body.append(Para(text: (done ? "✓  " : "○  ") + g.text + (g.count > 1 ? " (\(have)/\(g.count))" : "") + place, size: 12, color: done ? green : grey(1), gap: 3, indent: 8))
            }
            body[body.count - 1].gap = 12
        }
        let told = Story.chapters.filter { Story.test($0.when, log, level: partyLevel) }
        if !told.isEmpty {
            head("The account")
            for c in told {
                let n = c.note
                body.append(Para(text: n.title + (log.has("read." + n.id) ? "" : "    NEW"), size: 12, gap: 4, act: { [unowned self] in
                    self.sim.quests.set("read." + n.id); self.journal = false; self.openNote(n)
                }, indent: 8))
            }
            body[body.count - 1].gap = 12
        }
        let sung = Songbook.known(log)
        if !sung.isEmpty {
            head("Lark's songbook")
            for s in sung { body.append(Para(text: s.title, size: 12, gap: 4, act: { [unowned self] in self.journal = false; self.openNote(Songbook.sheet(s, self.sim.quests)) }, indent: 8)) }
            body[body.count - 1].gap = 12
        }
        let carried = Story.questItems.filter { (log.items[$0.id] ?? 0) > 0 }
        if !carried.isEmpty {
            head("Carried")
            for it in carried {
                body.append(Para(text: "\(log.items[it.id] ?? 0) x \(it.name)", size: 12, gap: 2, indent: 8))
                body.append(Para(text: it.blurb, size: 10, color: dim, gap: 6, indent: 8))
            }
            body[body.count - 1].gap = 12
        }
        let read = log.notes.compactMap { Story.note[$0] }
        if !read.isEmpty {
            head("Read along the way")
            for n in read { body.append(Para(text: n.title, size: 12, gap: 4, act: { [unowned self] in self.journal = false; self.openNote(n) }, indent: 8)) }
            body[body.count - 1].gap = 12
        }
        let pages = Story.hints.filter { log.has("hint." + $0.id) }
        if !pages.isEmpty {
            head("Field book  (click a page to hear it again)")
            for hnt in pages {
                let line = Story.lineID(hnt.who, hnt.text)
                let by = hnt.who == "narrator" ? "the narrator" : Story.npc[hnt.who]?.name ?? ""
                body.append(Para(text: hnt.text + "   (\(by))", size: 11, gap: 8, act: hasVoice(line) ? { [unowned self] in self.speak([line]) } : nil, indent: 8))
            }
            body[body.count - 1].gap = 12
        }
        let done = Story.quests.filter { log.done.contains($0.id) }
        if !done.isEmpty {
            head("Done")
            for q in done {
                body.append(Para(text: q.name, size: 12, gap: 2, indent: 8))
                body.append(Para(text: q.closing, size: 10, color: dim, gap: 6, indent: 8))
            }
        }
        storyCard(title: "Journal", body: body, foot: [Para(text: "Close  (J or Esc)", act: { [unowned self] in self.journal = false; self.stopVoice() })], width: 620)
    }

    /// What there is to do here for a quest, under the corner panel.
    func questTracker(_ x: Double, _ y: Double, _ w: Double) {
        let all = Story.current(sim.quests)
        let here = Set(all.filter { $0.goal.scenario == sim.scenario.id }.map { $0.quest.id })
        let goals = all.filter { here.contains($0.quest.id) }
        guard !goals.isEmpty else { return }
        let l = hud
        l.plaque(x, y, w, Double(goals.count) * 14 + 24)
        l.text("QUESTS HERE  (J: journal)", x + 8, y + 14, 9, dim)
        for (i, c) in goals.enumerated() {
            let done = c.have >= c.goal.count
            l.text((done ? "✓ " : "○ ") + c.goal.text + (c.goal.count > 1 ? " \(c.have)/\(c.goal.count)" : ""), x + 8, y + 29 + Double(i) * 14, 10, done ? dim : grey(1), clip: w - 14)
        }
    }

    // MARK: Field book

    /// A page of the field book coming to mind: it does not stop the fight, and goes when clicked.
    func fieldNote() {
        guard let id = sim.hint, id != hintClosed, let hnt = Story.hint[id], let f = uiFont, !storyOpen, summary == nil, !victory else { return }
        let l = hud
        let who = Story.npc[hnt.who]
        let w = 470.0, x = (size.x - w) / 2, y = 96.0
        let th = Double(f.getMultilineStringSize(text: hnt.text, alignment: .left, width: w - 20, fontSize: 12).y)
        let h = th + 36
        l.box(x, y, w, h, Color(r: 0.16, g: 0.13, b: 0.09, a: 0.93)); l.edge(x, y, w, h, Color(r: 0.85, g: 0.7, b: 0.4, a: 0.5))
        l.drawCircle(position: V(x + 15, y + 13), radius: 4, color: rgb(who?.color ?? 0xFFFFFF))
        l.text(hnt.who == "narrator" ? "A WORD IN YOUR EAR" : "FIELD BOOK: in \(who?.name ?? "someone")'s hand", x + 26, y + 17, 9, dim)
        l.text("click to put away", x + w - 10, y + 17, 9, dim, .right, width: 160)
        l.drawMultilineString(font: f, pos: V(x + 10, y + 36), text: hnt.text, alignment: .left, width: w - 20, fontSize: 12, modulate: grey(1, 0.92))
        hits.append((x, y, w, h, { [unowned self] in self.hintClosed = id }))
    }

    /// Called each frame: reads a new field book note aloud, holding the next one back while anything is being said.
    func watchStory(_ dt: Double) {
        if let r = sim.reading { sim.reading = nil; if let n = Story.note[r] { openNote(n) } }
        if let t = sim.talkTo { sim.talkTo = nil; say(to: t) }
        if voiceBusy { sim.holdHints(for: 3 * max(1, speed)) }
        if let id = sim.hint, id != hintSpoken, talk == nil, let hnt = Story.hint[id] {
            hintSpoken = id
            speak([Story.lineID(hnt.who, hnt.text)])
        }
        tickVoice(dt)
        tickMusic(dt)
    }

    // MARK: Voice

    /// The recordings sit beside the project while it is being worked on: Assets/Voice and Assets/Music.
    func asset(_ folder: String, _ name: String) -> String? {
        let p = assetRoot + "/" + folder + "/" + name + ".mp3"
        return FileAccess.fileExists(path: p) ? p : nil
    }
    func hasVoice(_ id: String) -> Bool { asset("Voice", id) != nil }
    var voiceBusy: Bool { voiceNow != nil || !voiceQueue.isEmpty }

    /// Says these lines one after another, replacing whatever was being said. A line with no recording is silent.
    func speak(_ ids: [String]) {
        stopVoice()
        guard !muted else { return }
        voiceQueue = ids.compactMap { asset("Voice", $0) }
        voiceWait = 0
    }

    func stopVoice() { voiceQueue = []; voiceNow = nil; voicePlayer.stop() }

    func tickVoice(_ dt: Double) {
        if muted && voiceBusy { stopVoice(); return }
        if voiceNow != nil {
            if voicePlayer.playing { return }
            voiceNow = nil; voiceWait = 0.35        // a short breath between paragraphs
        }
        guard !voiceQueue.isEmpty else { return }
        voiceWait -= dt
        guard voiceWait <= 0 else { return }
        let path = voiceQueue.removeFirst()
        guard let s = AudioStreamMP3.loadFromFile(path: path) else { return }
        voicePlayer.stream = s
        voicePlayer.volumeLinear = 1
        voicePlayer.play()
        voiceNow = path
    }

    // MARK: Music

    /// The zone's own track round and round, or the theme at the stage for the zone's level. Quieter while someone speaks.
    func startMusic() {
        let zone = World.zones.first { $0.scenarios.contains { $0.id == sim.scenario.id } }
        if let z = zone, let p = asset("Music", z.id), let s = AudioStreamMP3.loadFromFile(path: p) {
            s.loop = true
            musicPlayer.stream = s; musicSpan = nil
        } else if let p = asset("Music", "theme"), let s = AudioStreamMP3.loadFromFile(path: p) {
            // One piece in six stages of 70 seconds, calm to epic; keep clear of the seams between them.
            let st = max(0, min(5, sim.scenario.levels.lowerBound / 10))
            musicPlayer.stream = s
            musicSpan = (Double(st) * 70 + (st == 0 ? 0 : 3), Double(st + 1) * 70 - 3)
        } else { return }
        musicPlayer.volumeLinear = 0
        musicPlayer.play(fromPosition: musicSpan?.0 ?? 0)
        musicOn = true
    }

    func tickMusic(_ dt: Double) {
        guard musicOn else { return }
        var want = muted ? 0 : voiceBusy ? 0.12 : 0.32
        if let span = musicSpan {
            // Near the end of its span the theme fades out, goes back to the start and fades in again.
            let at = Double(musicPlayer.getPlaybackPosition())
            if at >= span.1 - 2.5 || !musicPlayer.playing { want = 0 }
            if at >= span.1 || !musicPlayer.playing { musicPlayer.play(fromPosition: span.0) }
        }
        let now = Double(musicPlayer.volumeLinear)
        let step = dt / 2.5 * 0.32
        musicPlayer.volumeLinear = now < want ? min(want, now + step) : max(want, now - step)
    }
}
