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
    /// What it was getting at, said simply, for anyone it went over the head of.
    var gist: String? = nil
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

/// The battle's side of the story: the field book's notes, the quests to do here, and the music.
/// Talking, reading and the journal are shared with the game outside a battle (Telling.swift).
extension Battle: Teller {
    var partyLevel: Int { sim.characters.map { $0.level }.max() ?? 1 }

    var cards: Layer { hud }
    var placeName: String { sim.scenario.name }
    var quests: QuestLog { get { sim.quests } set { sim.quests = newValue } }
    /// What came of talking goes in the battle's own log; rewards wait for the Guild Hall.
    func told(_ news: [String]) -> [String] { for n in news { sim.log.append(n) }; return [] }
    func storyChanged() {}
    func noteRows(_ n: Note) -> [Para] { [] }
    var canFold: Bool { true }
    var mayPass: Bool { true }
    func noteClosed(_ n: Note) {}
    func goPlace(_ scenario: String) -> (() -> Void)? { nil }

    func paintStory() {
        fieldNote()
        if !storyOpen && summary == nil && !victory { paintFolded(62) }
        paintTelling()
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
