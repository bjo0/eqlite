import GameCore
import SwiftUI

/// One exchange: what you said, what was said back, and what you can ask about next.
struct Conversation {
    /// New for every greeting, so the view starts over (scrolled to the top) even with the same person.
    var id = UUID()
    let npc: String
    var said: String?
    var lines: [Spoken]
    var options: [String]
    var news: [String]
    /// What this reply was meant to tell you, in plain words, if it has been written.
    var gist: String?
}

extension AppModel {
    /// The guild's quest log: the simulation's copy while out in a zone, the saved one in town.
    var quests: QuestLog {
        get { sim?.quests ?? save.story ?? QuestLog() }
        set { if let s = sim { s.quests = newValue } else { save.story = newValue } }
    }

    func say(_ who: String, _ key: String = "hail") {
        var log = quests
        guard let t = Story.reply(who, key, log, level: topLevel) else { return }
        var news = Story.perform(t.deeds, &log)
        // The first words with someone: the narrator says who they are and what they look like.
        // Anyone already met in town by an older save is taken as introduced.
        var intro: [Spoken] = []
        if key == "hail", !log.has("intro." + who) {
            if !log.has("met." + who) || Story.npc[who]?.inTown == nil { intro = Story.introduction(who) }
            log.set("intro." + who)
        }
        if Story.npc[who]?.inTown != nil { log.set("met." + who) }      // no longer a new face in town
        quests = log
        if let s = sim { for n in news { s.log.append(n) } } else { news += payRewards(); persist() }
        // A greeting starts the conversation over, just as speaking to someone else and back would:
        // only a question asked within it carries the lines not yet asked about.
        var options = (talk?.npc == who && key != "hail" ? talk?.options ?? [] : []).filter { $0 != key }
        let fresh = key == "hail" || talk?.npc != who
        for k in Story.keywords(in: t.say) where !options.contains(k) && k != key { options.append(k) }
        talk = Conversation(id: fresh ? UUID() : talk?.id ?? UUID(), npc: who, said: key == "hail" || who == "scene" ? nil : (t.ask ?? "What about \(key)?"),
                            lines: intro + Story.lines(who, t), options: options.filter { Story.reply(who, $0, log, level: topLevel) != nil }, news: news, gist: t.gist)
    }

    /// Hands over what finished quests earned: experience to the group that last went out, equipment to the stash.
    @discardableResult
    func payRewards() -> [String] {
        guard var log = save.story, !(log.unpaid.isEmpty && log.owed.isEmpty) else { return [] }
        var news: [String] = []
        var rng = RNG(seed: UInt64(Date().timeIntervalSince1970))
        func hand(_ id: String, level: Int, from: String) {
            guard let l = Loot.items[id] else { return }
            let it = l.make(level: level, rng: &rng)
            save.stash.append(it)
            news.append("Reward: \(it.name), sent to the stash.")
            announce(Found(title: it.name, detail: from, kind: .reward, item: it))
        }
        for id in log.unpaid {
            guard let q = Story.quest[id] else { continue }
            var who = save.roster.indices.filter { log.lastParty.contains(save.roster[$0].id) }
            if who.isEmpty { who = Array(save.roster.indices) }
            let L = Double(q.level)
            let xp = (q.xp * 15 * L * L * Character.killsPerLevel(q.level)).rounded()
            news.append("\(q.name): \(Int(xp)) experience for \(who.map { save.roster[$0].name }.joined(separator: ", ")).")
            for i in who where save.roster[i].addXP(xp) { news.append("\(save.roster[i].name) reached level \(save.roster[i].level)!") }
            for it in q.items { hand(it, level: q.level, from: q.name) }
        }
        for id in log.owed { hand(id, level: Story.giftLevel[id] ?? 5, from: "") }
        log.unpaid = []; log.owed = []
        save.story = log
        return news
    }

    /// Opens a chapter of the account to be read (and heard), and remembers that it has been.
    func open(chapter n: Note) {
        var log = quests; log.set("read." + n.id); quests = log
        if sim == nil { persist() }
        note = n
    }

    /// The next chapter of the account that has come due and not been read, if any.
    var unreadChapter: Note? {
        let log = quests
        return Story.chapters.first { Story.test($0.when, log, level: topLevel) && !log.has("read." + $0.note.id) }?.note
    }

    /// Back in town with a chapter of the account not yet read: it is put in front of the player, once.
    /// One that comes due while talking waits for the "Read on" button instead of interrupting.
    func openNewChapter() {
        guard sim == nil, note == nil, talk == nil, let n = unreadChapter else { return }
        open(chapter: n)
    }

    // MARK: Lark's songbook (to-do 66)

    /// The level of the guild's bard (the highest, if there are two): her own song grows with it.
    var bardLevel: Int? { save.roster.filter { $0.cls == .bard }.map { $0.level }.max() }

    /// The song Lark has ready, if there is a bard in the guild and nothing grave has just happened.
    var dueSong: Song? {
        guard !hush, save.roster.contains(where: { $0.cls == .bard }) else { return nil }
        return Songbook.due(quests, level: topLevel, bard: bardLevel)
    }

    /// Lark sings what she has ready: the sheet is put up to read, and the song is kept in the journal.
    func open(song s: Song) {
        var log = quests
        songNew = (s.id, Songbook.waiting(s, log, level: topLevel, bard: bardLevel))
        let sheet = Songbook.sing(s, &log, level: topLevel, bard: bardLevel)
        quests = log
        if sim == nil { persist() }
        note = sheet
        hush = true     // one song an evening: the next waits until the guild has been out again
    }

    /// A song already heard, taken out of the journal: all of it that this save knows.
    func read(song s: Song) { songNew = nil; note = Songbook.sheet(s, quests) }

    /// Home from a zone with a song ready: it is sung, once. Any others wait for the next evening.
    func openNewSong() {
        guard sim == nil, note == nil, talk == nil, let s = dueSong else { return }
        open(song: s)
    }

    func known(_ p: Prop) -> Bool {
        guard let sim = sim, Simulation.fogOfWar, !sim.explored.isEmpty else { return true }
        let x = Int(p.pos.x), y = Int(p.pos.y)
        return (-1...1).contains { dy in (-1...1).contains { dx in
            let xx = x + dx, yy = y + dy
            return xx >= 0 && yy >= 0 && xx < sim.map.w && yy < sim.map.h && sim.explored[yy * sim.map.w + xx]
        } }
    }

    func useNearest() {
        guard let sim = sim, let a = controlled else { return }
        let near = sim.props.filter { !($0.kind == .door && $0.on) && $0.kind != .plate && $0.pos.dist(a.pos) < 6 && known($0) }
            .min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        if let p = near { sim.enqueue(.use(a.id, p.id)) }
    }
}

/// Speech with *stage directions* in italics and the [words you can ask about] picked out.
func storyText(_ s: String) -> Text {
    var out = Text("")
    var rest = Substring(s)
    while let a = rest.firstIndex(where: { $0 == "[" || $0 == "*" }) {
        out = out + Text(String(rest[..<a]))
        let close: Swift.Character = rest[a] == "[" ? "]" : "*"
        let from = rest.index(after: a)
        guard let b = rest[from...].firstIndex(of: close) else { rest = rest[from...]; continue }
        let inner = String(rest[from..<b])
        out = out + (close == "]" ? Text(inner).bold().foregroundColor(.yellow) : Text(inner).italic())
        rest = rest[rest.index(after: b)...]
    }
    return out + Text(String(rest))
}

struct DialogueView: View {
    @EnvironmentObject var model: AppModel
    let talk: Conversation
    var farewell = "Farewell"
    /// The plain words the player asked to see. Held as the text itself, so the next reply starts shut.
    @State var plain: String?

    var body: some View {
        let who = Story.npc[talk.npc]
        VStack(alignment: .leading, spacing: 10) {
            if let n = who, !n.name.isEmpty {
                HStack(spacing: 8) {
                    Circle().fill(color(n.color)).frame(width: 14, height: 14)
                    Text(n.name).font(.title3).bold()
                    Text(n.title).foregroundColor(.secondary)
                }
            }
            if let said = talk.said { Text("You: \u{201C}\(said)\u{201D}").foregroundColor(.secondary) }
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(talk.lines) { l in
                        if l.speaker == "narrator" {
                            Text(l.text).italic().foregroundColor(Color(white: 0.75))
                        } else {
                            (l.speaker != talk.npc ? Text("\(l.name): ").bold() : Text("")) + storyText(l.text)
                        }
                    }
                    ForEach(talk.news, id: \.self) { n in
                        Label(n, systemImage: "scroll.fill").font(.callout).foregroundColor(.green)
                    }
                }
                .font(.system(size: 15, design: .serif)).lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            if let g = talk.gist, plain == g { PlainWords(text: g) }
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(talk.options.enumerated()), id: \.element) { i, k in
                    Button { model.say(talk.npc, k) } label: {
                        HStack(spacing: 10) {
                            Text("\(i + 1)").monospacedDigit().opacity(0.6)
                            Text(Story.reply(talk.npc, k, model.quests, level: model.topLevel)?.ask ?? "What about \(k)?")
                            Spacer(minLength: 0)
                        }
                    }.buttonStyle(StoryButton(wide: true))
                }
                // With things still to ask, leaving is the quiet button; with none left it is the one to press.
                Button(talk.npc == "scene" ? "Continue" : farewell) { model.talk = nil }
                    .buttonStyle(StoryButton(wide: true, quiet: !talk.options.isEmpty)).keyboardShortcut(.cancelAction)
                HStack(spacing: 8) {
                    if let g = talk.gist { PlainWordsButton(open: plain == g) { plain = plain == g ? nil : g } }
                    if model.sim != nil && Voice.shared.speaking && !model.muted {
                        Button { model.collapseTalk() } label: { Label("Play on while they talk", systemImage: "arrow.up.right.and.arrow.down.left") }
                            .help("Folds the text away to one moving line at the top. The voice carries on.")
                    }
                    VoiceButton(ids: talk.lines.map { $0.id })
                }
                .buttonStyle(StoryButton()).padding(.top, 2)
            }
        }
    }
}

struct NoteView: View {
    @EnvironmentObject var model: AppModel
    let note: Note
    /// A song is watched unless the sheet is asked for.
    @State var reading = false
    @State var plain = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let song = note.id.hasPrefix("song.") ? Songbook.song[String(note.id.dropFirst(5))] : nil
            Text(note.title).font(.title3).bold()
            if let s = song { Text(s.setting).font(.callout).italic().foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true) }
            if let s = song, !reading {
                SongStage(song: s, stanzas: model.verses(of: s), roster: model.save.roster.map { $0.cls }).id(note.text)
            } else { ScrollView { Text(note.text).font(.system(size: 15, design: .serif)).lineSpacing(4).frame(maxWidth: .infinity, alignment: .leading) } }
            if plain, let g = note.gist { PlainWords(text: g) }
            Text(song.map { "From Lark's songbook, to the tune of \"\($0.theTune.name)\". Kept in the journal." }
                 ?? (note.id.hasPrefix("ch.") ? "From the account of the Ember Compact. Kept in the journal." : note.id.hasPrefix("ledger.") ? "Everything is saved. Stopping here is finishing." : "Kept in the journal.")).font(.caption).foregroundColor(.secondary)
            HStack(spacing: 8) {
                Button(note.id.hasPrefix("ledger.") ? "Carry on" : "Close") { model.note = nil }.keyboardShortcut(.cancelAction)
                if song != nil { Button { reading.toggle() } label: { Label(reading ? "Watch her sing it" : "Read the sheet", systemImage: reading ? "play.fill" : "doc.plaintext") } }
                if note.id.hasPrefix("ledger.") { Button { model.stopForTonight() } label: { Label("Stop for tonight", systemImage: "moon.fill") } }
                let ids = Story.lines(note).map { $0.id }
                VoiceButton(ids: ids)
                if note.gist != nil { Spacer(); PlainWordsButton(open: plain) { plain.toggle() } }
            }
            .buttonStyle(StoryButton())
        }
    }
}

/// On a card that is read aloud: stops the voice while it is speaking and leaves the text up, and
/// says it again once it is quiet.
struct VoiceButton: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var voice = Voice.shared
    let ids: [String]
    var body: some View {
        if model.muted { EmptyView() }
        else if voice.talking {
            Button { model.stopVoice() } label: { Label("Stop the voice", systemImage: "speaker.slash") }
                .help("Stops the voice and leaves the text to read. ⌘. does the same anywhere.")
        } else if ids.contains(where: { voice.has($0) }) {
            Button { voice.speak(ids) } label: { Label("Hear it again", systemImage: "speaker.wave.2") }
        }
    }
}

/// Anywhere outside a zone where a voice is speaking with no card of its own up to stop it from:
/// one small button at the top of the window. It also holds ⌘. for stopping the voice anywhere.
struct StopVoice: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var voice = Voice.shared
    var body: some View {
        VStack {
            if voice.talking, model.screen != .battle, model.talk == nil, model.note == nil {
                Button { model.stopVoice() } label: { Label("Stop the voice", systemImage: "speaker.slash") }
                    .buttonStyle(StoryButton())
                    .background(Color(red: 0.11, green: 0.10, blue: 0.09).opacity(0.93)).cornerRadius(6)
                    .help("⌘. does the same")
                    .padding(.top, 8)
            }
            Spacer(minLength: 0)
        }
        .background(Button("") { model.stopVoice() }.keyboardShortcut(".", modifiers: .command).opacity(0).allowsHitTesting(false))
    }
}

/// The buttons along the foot of a story card: gold on a faint gold plate, big enough to hit.
/// Wide goes across the whole card: the replies in a conversation, and the one that moves on (Continue, Farewell).
struct StoryButton: ButtonStyle {
    static let gold = Color(red: 0.85, green: 0.7, blue: 0.4)
    var wide = false
    /// A wide button drawn as faintly as the small ones: leaving, while there are replies above it.
    var quiet = false
    func makeBody(configuration: Configuration) -> some View {
        let strong = wide && !quiet
        configuration.label
            .font(.system(size: wide ? 14 : 12, weight: .semibold))
            .foregroundColor(StoryButton.gold.opacity(wide && quiet ? 0.75 : 1))
            .padding(.horizontal, 10)
            .frame(maxWidth: wide ? .infinity : nil).frame(height: wide ? 36 : 28)
            .background(StoryButton.gold.opacity(configuration.isPressed ? 0.28 : strong ? 0.16 : 0.08))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(StoryButton.gold.opacity(strong ? 0.55 : 0.35), lineWidth: 1))
            .cornerRadius(6)
            .contentShape(Rectangle())
    }
}

/// The thing to click when a card went over your head (to-do 80).
struct PlainWordsButton: View {
    let open: Bool
    let act: () -> Void
    var body: some View {
        Button(action: act) { Label(open ? "Hide the plain words" : "In plain words", systemImage: "questionmark.circle") }
            .help("What you were meant to take away from this, said simply.")
    }
}

/// What a card was getting at, set apart from the card's own words: no voice, no flourish.
struct PlainWords: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("In plain words", systemImage: "questionmark.circle").font(.system(size: 12, weight: .semibold)).foregroundColor(StoryButton.gold)
            Text(text).font(.system(size: 14)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(StoryButton.gold.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(StoryButton.gold.opacity(0.35), lineWidth: 1))
    }
}

/// A parchment-dark card floating over whatever is behind it.
struct StoryCard<Content: View>: View {
    var width: CGFloat = 560
    /// A song is watched, and wants more room than something read.
    var tall: CGFloat = 520
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(width: width)
            .frame(maxHeight: tall)
            .fixedSize(horizontal: false, vertical: true)
            .background(Color(red: 0.11, green: 0.10, blue: 0.09).opacity(0.97))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 0.85, green: 0.7, blue: 0.4).opacity(0.6)))
            .cornerRadius(10)
            .shadow(radius: 20)
    }
}

struct JournalView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let log = model.quests
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                let active = Story.quests.filter { log.stage[$0.id] != nil }
                if active.isEmpty && log.done.isEmpty {
                    Text("Nothing yet. The people of Fordwatch have work for the guild: start with Edda Rourke.").font(.callout).foregroundColor(.secondary)
                }
                ForEach(active) { q in
                    let s = log.stage[q.id] ?? 0
                    Panel(title: "\(q.name) — level \(q.level)") {
                        Text(q.stages[s].journal).font(.callout).fixedSize(horizontal: false, vertical: true)
                        ForEach(Array(q.stages[s].goals.enumerated()), id: \.offset) { i, g in
                            let have = Story.progress(q, s, i, log)
                            HStack(alignment: .firstTextBaseline) {
                                Image(systemName: have >= g.count ? "checkmark.circle.fill" : "circle").foregroundColor(have >= g.count ? .green : .secondary)
                                Text(g.text + (g.count > 1 ? " (\(have)/\(g.count))" : "")).font(.callout)
                                Spacer()
                                if let sc = g.scenario, let w = World.scenario(sc) {
                                    if model.sim == nil && have < g.count {
                                        // In town: straight to choosing a party for the place the quest wants.
                                        Button { model.goTo = sc; model.talk = nil; model.note = nil; model.screen = .adventure } label: {
                                            Text("Go to \(w.name) ▸").font(.caption2).bold()
                                                .padding(.horizontal, 6).padding(.vertical, 2)
                                                .background(Color.yellow.opacity(0.18)).cornerRadius(4).contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain).foregroundColor(.yellow).help("Choose a party and set out for \(w.name)")
                                    } else { Text(w.name).font(.caption2).foregroundColor(.secondary) }
                                }
                            }
                        }
                    }
                }
                let told = Story.chapters.filter { Story.test($0.when, log, level: model.topLevel) }
                if !told.isEmpty {
                    Panel(title: "The account") {
                        ForEach(told, id: \.note.id) { c in
                            Button { model.open(chapter: c.note) } label: {
                                HStack {
                                    Label(c.note.title, systemImage: "book").frame(maxWidth: .infinity, alignment: .leading)
                                    if !log.has("read." + c.note.id) {
                                        Text("NEW").font(.system(size: 9, weight: .bold)).foregroundColor(.black)
                                            .padding(.horizontal, 4).padding(.vertical, 1).background(Capsule().fill(Color.green))
                                    }
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                let sung = Songbook.known(log)
                if !sung.isEmpty {
                    Panel(title: "Lark's songbook") {
                        ForEach(sung) { s in
                            Button { model.read(song: s) } label: { Label(s.title, systemImage: "music.note").frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                let carried = Story.questItems.filter { (log.items[$0.id] ?? 0) > 0 }
                if !carried.isEmpty {
                    Panel(title: "Carried") {
                        ForEach(carried, id: \.id) { it in
                            Text("\(log.items[it.id] ?? 0) × \(it.name)").font(.callout)
                            Text(it.blurb).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                if !log.notes.isEmpty {
                    Panel(title: "Read along the way") {
                        ForEach(log.notes.compactMap { Story.note[$0] }, id: \.id) { n in
                            Button { model.note = n } label: { Label(n.title, systemImage: "doc.text").frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                let pages = Story.hints.filter { log.has("hint." + $0.id) }
                if !pages.isEmpty {
                    Panel(title: "Field book") {
                        ForEach(pages) { h in
                            Text(h.text).font(.caption).fixedSize(horizontal: false, vertical: true)
                            HStack {
                                Spacer()
                                let line = Story.lineID(h.who, h.text)
                                if !model.muted && Voice.shared.has(line) {
                                    Button { Voice.shared.speak([line]) } label: { Image(systemName: "speaker.wave.2").padding(6).contentShape(Rectangle()) }
                                        .buttonStyle(.plain).font(.caption).foregroundColor(Color(red: 0.85, green: 0.7, blue: 0.4)).help("Hear it again")
                                }
                                Text("— \(h.who == "narrator" ? "the narrator" : Story.npc[h.who]?.name ?? "")").font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                let done = Story.quests.filter { log.done.contains($0.id) }
                if !done.isEmpty {
                    Panel(title: "Done") {
                        ForEach(done) { q in
                            Text(q.name).bold().font(.callout)
                            Text(q.closing).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

struct TownView: View {
    @EnvironmentObject var model: AppModel

    func mark(_ n: NPC) -> String { Story.mark(n, model.quests, level: model.topLevel) }

    var body: some View {
        let here = Story.inTown(model.quests, level: model.topLevel)
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Fordwatch").font(.title2).bold()
                Text("The last toll town on the Orl, between the orc hills and the drowned city.").font(.caption).foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(here) { n in
                    Button { model.say(n.id) } label: {
                        HStack {
                            Circle().fill(color(n.color)).frame(width: 10, height: 10)
                            VStack(alignment: .leading) {
                                HStack(spacing: 5) {
                                    Text(n.name).bold()
                                    if Story.isNew(n, model.quests) {
                                        Text("NEW").font(.system(size: 9, weight: .bold)).foregroundColor(.black)
                                            .padding(.horizontal, 4).padding(.vertical, 1).background(Capsule().fill(Color.green))
                                    }
                                }
                                Text(n.title).font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(mark(n)).font(.title3).bold().foregroundColor(.yellow)
                        }
                        .padding(6)
                        .background(model.talk?.npc == n.id ? Color.accentColor.opacity(0.3) : Color.clear)
                        .cornerRadius(5).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
                // The key to the marks beside the names, as the marks themselves with a word each.
                HStack(spacing: 10) {
                    HStack(spacing: 3) { Text("!").font(.callout).bold().foregroundColor(.yellow); Text("work") }
                    HStack(spacing: 3) { Text("?").font(.callout).bold().foregroundColor(.yellow); Text("report") }
                    HStack(spacing: 3) {
                        Text("NEW").font(.system(size: 9, weight: .bold)).foregroundColor(.black)
                            .padding(.horizontal, 4).padding(.vertical, 1).background(Capsule().fill(Color.green))
                        Text("not yet met")
                    }
                }
                .font(.caption2).foregroundColor(.secondary).padding(.top, 2)
                .help("! has work for the guild. ? is waiting to hear how it went. NEW has not been spoken to yet. More people come to Fordwatch as the guild makes its name.")
                Spacer()
                if let n = model.unreadChapter, model.note == nil {
                    Button { model.open(chapter: n) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Label("Read on", systemImage: "book.fill")
                            Text(n.title).font(.caption).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(MajorButton(primary: true))
                    .help("A new chapter of the account is ready to read.")
                }
                Button { model.talk = nil; model.screen = .guild } label: { Label("Guild Hall", systemImage: "chevron.left") }.buttonStyle(MajorButton())
            }
            .padding(14).frame(width: 250).background(Color.black.opacity(0.25))

            VStack(alignment: .leading, spacing: 12) {
                if let t = model.talk, let n = Story.npc[t.npc] {
                    // On a first meeting the narrator's introduction already carries the description.
                    if !t.lines.contains(where: { $0.speaker == "narrator" && $0.text == n.look }) {
                        Text(n.look).font(.callout).italic().foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    DialogueView(talk: t, farewell: "Take your leave").id(t.id)
                } else {
                    Spacer()
                    Text("Who do you want to speak to?").font(.title3).foregroundColor(.secondary).frame(maxWidth: .infinity)
                    Text("Click the yellow words in what people say, or the numbered lines beneath, to ask about them.").font(.callout).foregroundColor(.secondary).frame(maxWidth: .infinity)
                    Spacer()
                }
            }
            .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            VStack(alignment: .leading, spacing: 8) {
                Text("Journal").font(.title3).bold()
                JournalView()
            }
            .padding(14).frame(width: 340).background(Color.black.opacity(0.25))
        }
        .overlay { if let n = model.note { Color.black.opacity(0.5).ignoresSafeArea(); StoryCard(tall: n.id.hasPrefix("song.") ? 700 : 520) { NoteView(note: n) } } }
        .onAppear { model.openNewChapter() }
    }
}

/// What the guild is after in the zone it is standing in, kept in the corner of the battle screen.
struct QuestTracker: View {
    let sim: Simulation
    /// Changes as the fight goes on, so the counts are read again.
    let tick: Int
    var body: some View {
        // Every goal of a step that has something to do here, so "Report to…" shows once the rest is done.
        let all = Story.current(sim.quests)
        let here = Set(all.filter { $0.goal.scenario == sim.scenario.id }.map { $0.quest.id })
        let goals = all.filter { here.contains($0.quest.id) }
        if !goals.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text("QUESTS HERE  (J: journal)").font(.caption2).bold().foregroundColor(.secondary)
                ForEach(Array(goals.enumerated()), id: \.offset) { _, c in
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: c.have >= c.goal.count ? "checkmark.circle.fill" : "circle").font(.caption2)
                            .foregroundColor(c.have >= c.goal.count ? .green : .secondary)
                        Text(c.goal.text + (c.goal.count > 1 ? " \(c.have)/\(c.goal.count)" : "")).font(.caption)
                            .foregroundColor(c.have >= c.goal.count ? .secondary : .white)
                    }
                }
            }
            .padding(7).frame(width: 250, alignment: .leading)
            .plaque(radius: 6)
        }
    }
}

/// A page of the field book coming to mind: it does not stop the fight, and goes when clicked.
struct FieldNote: View {
    @EnvironmentObject var model: AppModel
    let hint: Hint
    var body: some View {
        let who = Story.npc[hint.who]
        let line = Story.lineID(hint.who, hint.text)
        Button { model.hintClosed = hint.id } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "book.closed.fill").foregroundColor(color(who?.color ?? 0xFFFFFF))
                    Text(hint.who == "narrator" ? "A WORD IN YOUR EAR" : "FIELD BOOK — in \(who?.name ?? "someone")'s hand").font(.caption2).bold().foregroundColor(.secondary)
                    Spacer()
                    Text("click to put away").font(.caption2).foregroundColor(.secondary)
                }
                Text(hint.text).font(.system(size: 13, design: .serif)).italic().lineSpacing(2)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .padding(10).frame(width: 470, alignment: .leading)
            .background(Color(red: 0.16, green: 0.13, blue: 0.09).opacity(0.93))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(red: 0.85, green: 0.7, blue: 0.4).opacity(0.5)))
            .cornerRadius(7).contentShape(Rectangle())
        }.buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) {
            if !model.muted && Voice.shared.has(line) {
                Button { Voice.shared.speak([line]) } label: { Image(systemName: "speaker.wave.2").padding(7).contentShape(Rectangle()) }
                    .buttonStyle(.plain).font(.caption).foregroundColor(Color(red: 0.85, green: 0.7, blue: 0.4)).help("Hear it again")
            }
        }
    }
}

/// A conversation folded away: the line being spoken moves right to left along one row, keeping
/// pace with the voice, so the game can be played while it finishes. Click it for the full text.
struct SpeechTicker: View {
    @EnvironmentObject var model: AppModel
    let talk: Conversation
    static let font = NSFont.systemFont(ofSize: 14)
    static let width: CGFloat = 620

    /// The words as they are said: no [keyword] brackets and no *stage directions*.
    static func plain(_ l: Spoken) -> String {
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

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.wave.2.fill").foregroundColor(Color(red: 0.85, green: 0.7, blue: 0.4))
            TimelineView(.animation) { _ in
                let now = Voice.shared.progress
                let text = talk.lines.first { $0.id == now?.id }.map(Self.plain) ?? ""
                let w = (text as NSString).size(withAttributes: [.font: Self.font]).width
                // The word being said sits a third of the way along; the line slides under it.
                Text(text).font(.system(size: 14)).lineLimit(1).fixedSize()
                    .offset(x: Self.width * 0.33 - w * CGFloat(now?.part ?? 0))
                    .frame(width: Self.width, alignment: .leading)
                    .clipped()
            }
            .contentShape(Rectangle())
            .onTapGesture { model.expandTalk() }
            .help("Click for the full text")
            Button { model.ticker = nil; Voice.shared.stop() } label: { Text("✕").bold().padding(.horizontal, 4).contentShape(Rectangle()) }
                .buttonStyle(.plain).foregroundColor(.secondary).help("Stop the voice")
        }
        .padding(.horizontal, 10).frame(height: 30)
        .background(Color(red: 0.11, green: 0.10, blue: 0.09).opacity(0.93))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(red: 0.85, green: 0.7, blue: 0.4).opacity(0.5)))
        .cornerRadius(7)
    }
}

extension DialogueView {
    /// `Counted --plain <person> out.png`: a reply of theirs and a thing to read, each with its
    /// plain words open, to look at without playing. Nothing is said and nothing is saved.
    static func writeShot(_ who: String, to path: String) {
        let model = AppModel()
        guard let t = Story.npc[who]?.topics.first(where: { $0.gist != nil && $0.say.count > 2 }), let n = Story.note["confession"] else { print("Nobody called \(who) with plain words"); return }
        let talk = Conversation(npc: who, said: nil, lines: Story.lines(who, t), options: Story.keywords(in: t.say), news: [], gist: t.gist)
        let size = CGSize(width: 1240, height: 760)
        let host = NSHostingView(rootView: ZStack { Color(white: 0.12); HStack(alignment: .top, spacing: 20) {
            StoryCard(tall: 720) { DialogueView(talk: talk, plain: t.gist) }
            StoryCard(tall: 720) { NoteView(note: n, plain: true) }
        } }.frame(width: size.width, height: size.height).environmentObject(model).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        win.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { print("Could not render"); return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
