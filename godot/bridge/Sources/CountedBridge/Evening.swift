import Foundation
import GameCore
import SwiftGodot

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

    /// A place to stop: after a story beat or a few adventures Edda closes the ledger for the
    /// night. An offer, never a lock. If something else already has the card, the hall still
    /// shows that the ledger is closed.
    func closeLedger() {
        guard battle == nil, !sittingGrave else { return }
        guard let (kind, word) = Sitting.due(outings: sittingOutings, beat: sittingBeat, said: sittingSaid, seed: sittingOutings + guild.save.cleared.count) else { return }
        sittingBeat = false
        sittingSaid.insert(kind)
        ledgerClosed = true
        if !storyOpen && !assigning { openNote(word) }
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

    /// Stopping is finishing: everything is saved, and the game closes.
    func stopForTonight() {
        guild.persist()
        getTree()?.quit()
    }

    func noteRows(_ n: Note) -> [Para] {
        n.id.hasPrefix("ledger.") ? [Para(text: "Stop for tonight", act: { [unowned self] in self.stopForTonight() })] : []
    }
}
