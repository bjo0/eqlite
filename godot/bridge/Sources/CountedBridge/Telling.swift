import Foundation
import GameCore
import SwiftGodot

/// Whatever can show a conversation, something to read, and the journal, and play the recorded
/// voices that go with them: a battle, and the game outside one. The words and the quest log are
/// the rules' (Story); what is here only shows and plays them.
protocol Teller: AnyObject {
    /// Whether this save may play on past Edda's closing of the ledger (to-do 95), and what
    /// follows when a note is put down.
    var mayPass: Bool { get }
    func noteClosed(_ n: Note)
    /// Where the cards are drawn.
    var cards: Layer { get }
    var hits: [(x: Double, y: Double, w: Double, h: Double, act: () -> Void)] { get set }
    var mouse: Vec2 { get }
    var size: Vec2 { get }
    var talk: Conversation? { get set }
    var note: Note? { get set }
    var journal: Bool { get set }
    var storyScroll: Double { get set }
    var storyRect: (x: Double, y: Double, w: Double, h: Double) { get set }
    var quests: QuestLog { get set }
    var partyLevel: Int { get }
    /// The heading of a scene with nobody's name on it.
    var placeName: String { get }
    var voiceQueue: [String] { get set }
    var voiceNow: String? { get set }
    var voiceWait: Double { get set }
    var voicePlayer: AudioStreamPlayer { get }
    var muted: Bool { get }
    var assetRoot: String { get }
    /// Called with what came of something said, once the quest log has it. Returns anything more to tell.
    func told(_ news: [String]) -> [String]
    /// Called when the quest log was changed by something other than talking.
    func storyChanged()
    /// More rows for the foot of something being read: the way out of the game under Edda's closing of the ledger.
    func noteRows(_ n: Note) -> [Para]
    /// The plain words the player asked to see: held as the text itself, so the next card starts with them shut.
    var plainShown: String? { get set }
    /// A conversation whose text has been folded away while its voice carries on, and whether that can be done here.
    var folded: Conversation? { get set }
    var canFold: Bool { get }
    /// A way straight to choosing a group for a place a quest names, where there is one: in town, not in a battle.
    func goPlace(_ scenario: String) -> (() -> Void)?
}

extension Teller {
    var storyOpen: Bool { talk != nil || note != nil || journal }

    /// The words as they are read: no [keyword] brackets and no asterisks.
    func plain(_ s: String) -> String { s.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "").replacingOccurrences(of: "*", with: "") }

    // MARK: Talking

    func say(to who: String, _ key: String = "hail") {
        var log = quests
        guard let t = Story.reply(who, key, log, level: partyLevel) else { return }
        var news = Story.perform(t.deeds, &log)
        // The first words with someone: the narrator says who they are and what they look like.
        var intro: [Spoken] = []
        if key == "hail", !log.has("intro." + who) {
            if !log.has("met." + who) || Story.npc[who]?.inTown == nil { intro = Story.introduction(who) }
            log.set("intro." + who)
        }
        if Story.npc[who]?.inTown != nil { log.set("met." + who) }
        quests = log
        news += told(news)
        // A greeting starts the conversation over; a question asked within it carries the lines not yet asked about.
        var options = (talk?.npc == who && key != "hail" ? talk?.options ?? [] : []).filter { $0 != key }
        for k in Story.keywords(in: t.say) where !options.contains(k) && k != key { options.append(k) }
        talk = Conversation(npc: who, said: key == "hail" || who == "scene" ? nil : (t.ask ?? "What about \(key)?"),
                            lines: intro + Story.lines(who, t), options: options.filter { Story.reply(who, $0, log, level: partyLevel) != nil }, news: news, gist: t.gist)
        folded = nil
        storyScroll = 0
        speak(talk!.lines.map { $0.id })
    }

    func endTalk() { talk = nil; stopVoice() }
    func openNote(_ n: Note) { note = n; folded = nil; storyScroll = 0; speak(Story.lines(n).map { $0.id }) }
    func closeNote() { let n = note; note = nil; stopVoice(); if let n = n { noteClosed(n) } }

    // MARK: Cards

    /// A card in the middle of the screen: a heading, paragraphs that scroll if there are too many, and
    /// rows to click along the bottom. Returns nothing; clicks are left in `hits`.
    func storyCard(title: String, tint: Color = rgb(0xFFD24A), under: String = "", body: [Para], foot: [Para], width w: Double = 600) {
        guard let f = uiFont else { return }
        let l = cards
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
        l.box(x, y, w, h, Color(r: 0.09, g: 0.075, b: 0.055, a: 1)); l.edge(x, y, w, h, rgb(0xC8A860), 1.5)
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

    /// The thing to click when a card went over your head, and under it what the card was getting at:
    /// no voice, no flourish.
    func plainRows(_ gist: String?) -> [Para] {
        guard let g = gist else { return [] }
        let open = plainShown == g
        var rows = [Para(text: open ? "Hide the plain words" : "In plain words", color: rgb(0xD9B366), act: { [unowned self] in self.plainShown = open ? nil : g })]
        if open { rows.append(Para(text: g, size: 13, color: grey(1, 0.95), gap: 8)) }
        return rows
    }

    /// Stops the voice while it is speaking and leaves the text up, and says it again once it is quiet.
    func voiceRows(_ ids: [String]) -> [Para] {
        if muted { return [] }
        if voiceBusy { return [Para(text: "Stop the voice", color: dim, act: { [unowned self] in self.stopVoice() })] }
        if ids.contains(where: { hasVoice($0) }) { return [Para(text: "Hear it again", color: dim, act: { [unowned self] in self.speak(ids) })] }
        return []
    }

    /// Folds the text away and gets on with the game; the voice finishes what it was saying.
    func fold() {
        guard let t = talk, voiceBusy else { return }
        talk = nil; folded = t
    }
    func unfold() {
        guard let t = folded else { return }
        folded = nil; talk = t
    }

    /// The line being said and how far through it the voice is, from 0 to 1.
    var voiceProgress: (id: String, part: Double)? {
        guard let now = voiceNow, let s = voicePlayer.stream else { return nil }
        let id = String(now.split(separator: "/").last ?? "").replacingOccurrences(of: ".mp3", with: "")
        let long = s.getLength()
        return (id, long > 0 && voicePlayer.playing ? min(1, Double(voicePlayer.getPlaybackPosition()) / long) : 1)
    }

    /// The words as they are said: no [keyword] brackets and no *stage directions*.
    func spokenWords(_ l: Spoken) -> String {
        // *He laughs.* is a stage direction and is not said; *was* is stress and is.
        var out = ""
        let parts = l.text.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "").components(separatedBy: "*")
        for (i, part) in parts.enumerated() {
            let direction = i % 2 == 1 && part.contains(" ") && (part.first?.isUppercase ?? false)
            if !direction { out += part }
        }
        let text = out.split(separator: " ").joined(separator: " ")
        return l.speaker == "narrator" || l.name.isEmpty ? text : "\(l.name): \(text)"
    }

    /// A conversation folded away: the line being spoken moves along one row, keeping pace with the
    /// voice, so the game can be played while it finishes. Click it for the full text.
    func paintFolded(_ y: Double) {
        guard let t = folded else { return }
        if !voiceBusy { folded = nil; return }
        let l = cards
        let w = 620.0, x = (size.x - w) / 2
        l.box(x, y, w, 30, Color(r: 0.11, g: 0.1, b: 0.09, a: 0.93)); l.edge(x, y, w, 30, Color(r: 0.85, g: 0.7, b: 0.4, a: 0.5))
        l.text("♪", x + 10, y + 20, 13, rgb(0xD9B366))
        if let now = voiceProgress, let line = t.lines.first(where: { $0.id == now.id }) {
            // The word being said sits about a third of the way along; the words before it slide off the left.
            let words = Array(spokenWords(line))
            let at = Int(Double(words.count) * now.part)
            var from = max(0, at - 28)
            // Start on a whole word.
            while from > 0 && from < words.count && words[from - 1] != " " { from += 1 }
            if from >= words.count { from = max(0, at - 28) }
            l.text((from > 0 ? "… " : "") + String(words[from...]), x + 30, y + 20, 13, grey(1, 0.95), clip: w - 70)
        }
        l.text("✕", x + w - 22, y + 20, 12, dim)
        hits.append((x, y, w - 34, 30, { [unowned self] in self.unfold() }))
        hits.append((x + w - 34, y, 34, 30, { [unowned self] in self.stopVoice() }))
    }

    /// Whatever card is up: a conversation, something being read, or the journal.
    func paintTelling(look: Bool = false) {
        if let t = talk {
            let who = Story.npc[t.npc]
            var body: [Para] = []
            // In town, what they look like stays at the head of the card after the first meeting.
            if look, let n = who, !n.look.isEmpty, !t.lines.contains(where: { $0.speaker == "narrator" && $0.text == n.look }) {
                body.append(Para(text: n.look, size: 12, color: dim, gap: 10))
            }
            if let said = t.said { body.append(Para(text: "You: \u{201C}\(said)\u{201D}", size: 12, color: dim)) }
            for line in t.lines {
                if line.speaker == "narrator" { body.append(Para(text: plain(line.text), color: grey(0.75))) }
                else { body.append(Para(text: (line.speaker != t.npc ? "\(line.name): " : "") + plain(line.text))) }
            }
            for n in t.news { body.append(Para(text: n, size: 12, color: green)) }
            var foot: [Para] = []
            for (i, k) in t.options.prefix(9).enumerated() {
                let ask = Story.reply(t.npc, k, quests, level: partyLevel)?.ask ?? "What about \(k)?"
                let npc = t.npc
                foot.append(Para(text: "\(i + 1)   \(ask)", act: { [unowned self] in self.say(to: npc, k) }))
            }
            foot.append(Para(text: t.npc == "scene" ? "Continue  (Esc)" : "Farewell  (Esc)", color: t.options.isEmpty ? grey(1) : dim, act: { [unowned self] in self.endTalk() }))
            foot += plainRows(t.gist)
            if voiceBusy && canFold { foot.append(Para(text: "Play on while they talk", color: dim, act: { [unowned self] in self.fold() })) }
            foot += voiceRows(t.lines.map { $0.id })
            storyCard(title: who.map { $0.name.isEmpty ? placeName : $0.name } ?? placeName, tint: who.map { rgb($0.color) } ?? rgb(0xFFD24A),
                      under: who?.title ?? "", body: body, foot: foot)
        } else if let n = note {
            let song = n.id.hasPrefix("song.") ? Songbook.song[String(n.id.dropFirst(5))] : nil
            let ledger = n.id.hasPrefix("ledger.")
            let kept = song.map { "From Lark's songbook, to the tune of \u{201C}\($0.theTune.name)\u{201D}. Kept in the journal." }
                ?? (n.id.hasPrefix("ch.") ? "From the account of the Ember Compact. Kept in the journal." : ledger ? (mayPass ? "Everything is saved. Stopping here is finishing." : "Everything is saved. That is all for today.") : "Kept in the journal.")
            var foot = [Para(text: kept, size: 10, color: dim), Para(text: ledger ? (mayPass ? "Carry on  (Esc, play testing)" : "Good night  (Esc)") : "Close  (Esc)", act: { [unowned self] in self.closeNote() })]
            foot += noteRows(n)
            foot += plainRows(n.gist)
            foot += voiceRows(Story.lines(n).map { $0.id })
            var body = n.text.components(separatedBy: "\n\n").map { Para(text: $0, gap: 10) }
            if let s = song { body.insert(Para(text: s.setting, size: 12, color: dim, gap: 12), at: 0) }
            storyCard(title: n.title, body: body, foot: foot, width: 560)
        } else if journal { paintJournal() }
    }

    // MARK: Journal

    func paintJournal() {
        storyCard(title: "Journal", body: journalBody(), foot: [Para(text: "Close  (J or Esc)", act: { [unowned self] in self.journal = false; self.stopVoice() })], width: 620)
    }

    /// The journal's paragraphs: quests in hand, the account, songs, what is carried, what has been read, what is done.
    func journalBody() -> [Para] {
        let log = quests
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
                let go = done ? nil : g.scenario.flatMap { sc in World.scenario(sc) != nil ? goPlace(sc) : nil }
                body.append(Para(text: (done ? "✓  " : "○  ") + g.text + (g.count > 1 ? " (\(have)/\(g.count))" : "") + (go == nil ? place : ""), size: 12, color: done ? green : grey(1), gap: 3, indent: 8))
                if let go, let w = g.scenario.flatMap({ World.scenario($0) }) {
                    body.append(Para(text: "Go to \(w.name)  ▸", size: 11, color: rgb(0xFFD24A), gap: 6, act: go, indent: 30))
                }
            }
            body[body.count - 1].gap = 12
        }
        let told = Story.chapters.filter { Story.test($0.when, log, level: partyLevel) }
        if !told.isEmpty {
            head("The account")
            for c in told {
                let n = c.note
                body.append(Para(text: n.title + (log.has("read." + n.id) ? "" : "    NEW"), size: 12, gap: 4, act: { [unowned self] in
                    self.quests.set("read." + n.id); self.storyChanged(); self.journal = false; self.openNote(n)
                }, indent: 8))
            }
            body[body.count - 1].gap = 12
        }
        let sung = Songbook.known(log)
        if !sung.isEmpty {
            head("Lark's songbook")
            for s in sung { body.append(Para(text: s.title, size: 12, gap: 4, act: { [unowned self] in self.journal = false; self.openNote(Songbook.sheet(s, self.quests)) }, indent: 8)) }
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
        return body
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

    func stopVoice() { voiceQueue = []; voiceNow = nil; voicePlayer.stop(); folded = nil }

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
}
