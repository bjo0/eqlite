import Foundation
import GameCore

/// `simcheck songs`: checks Lark's songbook (every verse fits the shape of its tune, nobody is
/// named, each mood has one tune and there is one straight song), counts it, and walks a save
/// through the story to see each song come due once and in order. `simcheck songs book` prints the
/// whole book: the shapes, the tunes as they would be described to the music model, and the words.
/// `simcheck songs count` prints each line with the syllables the check counts in it.
func songCheck(_ args: [String]) {
    let songs = Songbook.songs
    if args.count > 2, args[2] == "book" {
        for t in Songbook.tunes {
            print("TUNE \"\(t.name)\" (\(t.mood.rawValue))\n  shape: \(t.shape.rule)\n  styles: \(t.styles.joined(separator: ", "))\n  plan: \(t.plan)\n")
        }
        for s in songs {
            print("== \(s.title) ==  to \"\(s.theTune.name)\"\(s.straight ? "  (the straight one)" : "")")
            print("  called: \(s.when)\n  she wants: \(s.wants)\n  \(s.setting)\n")
            print(Songbook.sheet(s, verses: Array(s.verses.indices)).text.split(separator: "\n", omittingEmptySubsequences: false).map { "    " + $0 }.joined(separator: "\n") + "\n")
        }
        return
    }
    if args.count > 2, args[2] == "count" {
        for s in songs { for l in s.verses.flatMap({ $0 }) + [s.refrain] { print("\(Songbook.syllables(l))  \(l)") } }
        return
    }
    var failures = Songbook.problems()
    let stanzas = songs.reduce(0) { $0 + $1.verses.count }
    let sungLines = songs.reduce(0) { $0 + $1.verses.reduce(0) { $0 + $1.count + 1 } }
    let chars = songs.reduce(0) { n, s in n + Songbook.sheet(s, verses: Array(s.verses.indices)).text.count }
    print("\(songs.count) songs to \(Songbook.tunes.count) tunes: \(songs.filter { !$0.loose }.count) whole songs and \(songs.filter { $0.loose }.count) of loose verses; \(stanzas) stanzas, \(sungLines) sung lines, \(chars) characters")
    for t in Songbook.tunes { print("  \(t.name) (\(t.mood.rawValue)): " + songs.filter { $0.tune == t.id }.map { "\($0.title) [\($0.verses.count)]" }.joined(separator: ", ")) }

    // A save walked through the story: each whole song comes due once, in the order of the book.
    var log = QuestLog(), order: [String] = []
    func drain() { while let s = Songbook.due(log, level: 50) { _ = Songbook.sing(s, &log, level: 50); order.append(s.id); if order.count > 99 { break } } }
    drain()
    // Her own song comes by her levels and not by the story: one verse an evening, in order, and
    // none before its level.
    if let own = songs.first(where: { $0.grows }), case .level(let at) = own.call {
        if order.filter({ $0 == own.id }).count != own.verses.count { failures.append("\(own.title): a bard at 50 was not sung every verse") }
        var l = QuestLog(); l.set("sung.lamps")
        var got: [Int] = []
        for lv in 1...50 { while let d = Songbook.due(l, level: 50, bard: lv), d.id == own.id { got.append(lv); _ = Songbook.sing(d, &l, level: 50, bard: lv) } }
        if got != at { failures.append("\(own.title): verses came at levels \(got), not \(at)") }
        if Songbook.sheet(own, l).paragraphs.count != own.verses.count { failures.append("\(own.title): the sheet does not hold every verse heard") }
    }
    order = order.filter { id in !(Songbook.song[id]?.grows ?? false) }
    for q in ["first_pull", "strongbox", "jory", "cairn", "vault", "warlord", "offices", "charms", "seal", "restless", "voices", "singing", "jailer"] { log.done.append(q); drain() }
    // The first song comes back at the end of chapter XVII, in one of two wordings by the ending.
    var struck = log; struck.done.append("opensky"); struck.set("end4.struck")
    if Songbook.due(struck, level: 50)?.id != "fewer" { failures.append("where the Elder was struck, the song to come was not 'fewer'") }
    else { _ = Songbook.sing(Songbook.song["fewer"]!, &struck, level: 50); if let s = Songbook.due(struck, level: 50) { failures.append("where the Elder was struck, \(s.title) came after the last song") } }
    log.done.append("opensky"); log.set("end4.asked"); drain()
    let whole = songs.filter { !$0.loose && $0.id != "fewer" }.map { $0.id }
    if order != whole { failures.append("the story's songs came as \(order), not \(whole)") }
    // A bard who joins late is owed all of them, and gets them in the same order.
    var late = QuestLog(); late.done = log.done; late.set("end4.asked"); order = []
    while let s = Songbook.due(late, level: 50), order.count < 99 { _ = Songbook.sing(s, &late, level: 50); order.append(s.id) }
    order = order.filter { id in !(Songbook.song[id]?.grows ?? false) }
    if order != whole { failures.append("a bard who joins late sings \(order), not \(whole)") }
    // Loose verses: one waits at a time, each is heard once, and when they are spent nothing comes.
    for s in songs where s.loose && !s.grows {
        var l = QuestLog(), got: [Int] = []
        Songbook.owe(s.call, &l); Songbook.owe(s.call, &l)
        if Songbook.waiting(s, l, level: 1).count != 1 { failures.append("\(s.title): two verses waiting at once") }
        // (The guild's own song is due from the first evening, so it is sung first here too.)
        for _ in 0..<(s.verses.count + 3) {
            Songbook.owe(s.call, &l)
            while let d = Songbook.due(l, level: 1) { if d.id == s.id { got += Songbook.waiting(s, l, level: 1) }; _ = Songbook.sing(d, &l, level: 1) }
        }
        if got != Array(s.verses.indices) { failures.append("\(s.title): verses came as \(got)") }
        if Songbook.sheet(s, l).paragraphs.count != s.verses.count { failures.append("\(s.title): the sheet does not hold every verse heard") }
    }
    print("order of the story's songs: " + whole.compactMap { Songbook.song[$0]?.title }.joined(separator: "; "))
    print(failures.isEmpty ? "songs: all good" : "songs: \(failures.count) PROBLEMS\n  " + failures.joined(separator: "\n  "))
    exit(failures.isEmpty ? 0 : 1)
}
