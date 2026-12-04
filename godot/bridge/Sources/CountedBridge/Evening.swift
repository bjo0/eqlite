import Foundation
import GameCore
import SwiftGodot

private func col(_ r: Double, _ g: Double, _ b: Double, _ a: Double) -> Color { Color(r: Float(r), g: Float(g), b: Float(b), a: Float(a)) }

/// What happens in the hall when the guild comes home: Edda's word about a trial the guild can
/// now field, the song Lark has ready, and Edda closing the ledger when it is a good place to stop.
extension Game {
    /// The song Lark has ready, if there is a bard in the guild and nothing grave has just happened.
    var dueSong: Song? {
        guard !hush, guild.save.roster.contains(where: { $0.cls == .bard }) else { return nil }
        return Songbook.due(quests, level: partyLevel)
    }

    /// Lark sings what she has ready: the sheet is put up to read, and the song is kept in the journal.
    func open(song s: Song) {
        var log = quests
        let sheet = Songbook.sing(s, &log, level: partyLevel)
        quests = log
        guild.persist()
        openNote(sheet)
        hush = true     // one song an evening: the next waits until the guild has been out again
    }

    /// Edda's word, once, the first time the guild can field a duo or trio, and when the watch is done.
    func nudgeTrials() {
        guard battle == nil, !storyOpen, !guild.save.roster.isEmpty else { return }
        if guild.save.cleared.contains("watch"), Story.reply("scene", "watchdone", quests, level: partyLevel) != nil { say(to: "scene", "watchdone"); return }
        let levels = Set(guild.readyTrials.filter { !$0.trial.solo }.map { $0.trial.levels.lowerBound })
        for lv in levels.sorted() where Story.reply("scene", "trials\(lv)", quests, level: partyLevel) != nil {
            say(to: "scene", "trials\(lv)")
            return
        }
    }

    /// A place to stop (to-dos 72 and 95): after a story beat or a few adventures Edda closes the
    /// ledger for the night, and when her note is put down the town is asleep until tomorrow. If
    /// something else has the card, her note waits its turn (`ledgerDue`). Only a save made for
    /// play testing may carry on.
    func closeLedger() {
        guard battle == nil, !sittingGrave else { return }
        guard let (kind, word) = Sitting.due(outings: sittingOutings, beat: sittingBeat, said: sittingSaid, seed: sittingOutings + guild.save.cleared.count) else { return }
        sittingBeat = false
        sittingSaid.insert(kind)
        ledgerClosed = true
        ledgerDue = word
        showLedger()
    }

    /// Called every frame: puts Edda's note up as soon as nothing else is being read.
    func showLedger() {
        guard let word = ledgerDue, battle == nil, !storyOpen, !assigning, screen != .night else { return }
        ledgerDue = nil
        if screen != .hall { screen = .hall }
        openNote(word)
    }

    var mayPass: Bool { guild.save.mayPass == true }
    func noteClosed(_ n: Note) { if n.id.hasPrefix("ledger.") && !mayPass { toNight() } }

    /// The town goes to sleep: the day is written in the save, and the night screen is all there is.
    func toNight() {
        if guild.save.asleep != Sitting.day() { guild.save.asleep = Sitting.day(); guild.persist() }
        talk = nil; note = nil; journal = false; popup = nil; assigning = false; ledgerDue = nil
        screen = .night
        nightWord = Sitting.night(seed: guild.save.cleared.count + guild.save.roster.count)
        speak(nightWord.map { [$0.id] } ?? [])
    }

    /// Play testing only: the town wakes and the day goes on.
    func wakeTown() {
        guard mayPass, screen == .night else { return }
        guild.save.asleep = nil; guild.persist()
        stopVoice(); ledgerClosed = false
        screen = .hall
    }

    /// The night screen (to-do 95). A dark sky over Fordwatch's roofs, one lamp left over the Hall
    /// door, Edda's last word, and one thing to do: close the game. Nothing here leads back in.
    func paintNight() {
        let l = ui
        let w = size.x, h = size.y
        // The sky, darker at the top, and the stars: the same ones every night, a few of them twinkling.
        for i in 0..<24 {
            let t = Double(i) / 23
            l.box(0, h * t * 0.72, w, h * 0.72 / 23 + 1, col(0.02 + 0.05 * t, 0.03 + 0.06 * t, 0.08 + 0.1 * t, 1))
        }
        var rng = RNG(seed: 95)
        for i in 0..<140 {
            let sx = rng.unit() * w, sy = rng.unit() * h * 0.6, big = rng.unit() < 0.15
            let tw = 0.55 + 0.45 * sin(clock * (0.4 + rng.unit()) + Double(i))
            l.box(sx, sy, big ? 2 : 1, big ? 2 : 1, grey(1, (big ? 0.9 : 0.6) * tw))
        }
        // The moon, with a bite out of it.
        let mx = w * 0.78, my = h * 0.16
        l.oval(mx, my, 34, 34, fill: rgb(0xE8E4D0))
        l.oval(mx + 13, my - 7, 30, 30, fill: col(0.035, 0.045, 0.11, 1))
        // The hill behind, then the roofs of the town, dark against it.
        let ground = h * 0.72
        l.oval(w * 0.3, ground + 40, w * 0.55, 150, fill: col(0.035, 0.05, 0.07, 1))
        l.oval(w * 0.85, ground + 60, w * 0.4, 120, fill: col(0.03, 0.045, 0.065, 1))
        let dark = col(0.015, 0.02, 0.03, 1)
        var hx = -20.0, n = 0
        while hx < w {
            let hw = 70 + rng.unit() * 70, hh = 50 + rng.unit() * 60
            l.box(hx, ground - hh, hw, hh + 4, dark)
            // A pitched roof, in steps.
            for k in 0..<6 { let inset = Double(k) * hw / 14; l.box(hx - 6 + inset, ground - hh - Double(k + 1) * 6, hw + 12 - inset * 2, 6, dark) }
            if n % 3 == 1 { l.box(hx + hw * 0.7, ground - hh - 46, 9, 30, dark) }
            hx += hw + 8 + rng.unit() * 26; n += 1
        }
        l.box(0, ground, w, h - ground, dark)
        // The Hall, taller than the rest, and the lamp over its door: the one light left.
        let gx = w / 2 - 90
        l.box(gx, ground - 150, 180, 154, dark)
        for k in 0..<8 { let inset = Double(k) * 11; l.box(gx - 10 + inset, ground - 150 - Double(k + 1) * 7, 200 - inset * 2, 7, dark) }
        l.box(w / 2 - 15, ground - 52, 30, 52, col(0.05, 0.04, 0.03, 1))
        let glow = 0.8 + 0.2 * sin(clock * 2.3) * sin(clock * 0.7)
        for k in 0..<7 { l.oval(w / 2, ground - 70, 70 - Double(k) * 9, 70 - Double(k) * 9, fill: col(1, 0.72, 0.3, 0.035 * glow)) }
        l.oval(w / 2, ground - 70, 5, 6, fill: col(1, 0.85, 0.5, glow))

        // The words.
        let cw = min(620.0, w - 60), cx = (w - cw) / 2
        var y = ground + 18
        l.text("Fordwatch is asleep", w / 2, y + 26, 28, rgb(0xE8DCC0), .center, width: cw); y += 44
        if let s = nightWord {
            y += para(nil, "\u{201C}\(s.text)\u{201D}", cx, y, cw, 13, grey(1, 0.9), align: .center) + 4
            l.text("Edda Rourke", w / 2, y + 12, 10, bronze, .center, width: cw); y += 24
        }
        y += para(nil, "There is no more to play today. Everything is saved, and it will all be here in the morning.", cx, y, cw, 11, dim, align: .center) + 12
        button(nil, "Close the game  (Return)", w / 2 - 140, y, 280, 34, primary: true) { [unowned self] in self.guild.persist(); self.getTree()?.quit() }
        if mayPass {
            let hot = over(nil, w / 2 - 140, y + 42, 280, 20)
            l.text("Wake the town (play testing)", w / 2, y + 56, 10, grey(1, hot ? 0.9 : 0.4), .center, width: 280)
            hit(nil, w / 2 - 140, y + 42, 280, 20) { [unowned self] in self.wakeTown() }
        }
    }

    /// Home from a zone: one thing at a time is put in front of the player, in this order.
    func backFromBattle() {
        sittingOutings += 1
        sittingGrave = guild.lastGrave
        sittingBeat = guild.lastBeat
        hush = guild.lastGrave
        nudgeTrials()
        if !storyOpen && !assigning, let s = dueSong { open(song: s) }
        closeLedger()
    }

    /// Stopping is finishing: everything is saved, and the town goes to sleep.
    func stopForTonight() { toNight() }

    func noteRows(_ n: Note) -> [Para] {
        n.id.hasPrefix("ledger.") && mayPass ? [Para(text: "Stop for tonight", act: { [unowned self] in self.stopForTonight() })] : []
    }
}
