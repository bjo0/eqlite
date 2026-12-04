import Foundation

/// A place to stop (to-do 72). After a story beat, or a few adventures in one sitting, Edda closes
/// the ledger for the night: stopping there is finishing, not quitting. It is an offer and never a
/// lock; the player may go straight out again. Later in a long sitting she asks, once, why the
/// player is still going, and later still says that what has been put in obliges nobody to stay:
/// the lesson about sunk cost, said plainly and one time. Each is said once in a sitting, and
/// nothing is said after something grave. Written against `docs/writers-guide.md`.
public enum Sitting {
    public enum Kind: String, CaseIterable { case beat, enough, why, sunk }

    /// Adventures in one sitting before Edda closes the ledger, asks why, and says the last thing.
    public static let enoughAt = 3, whyAt = 6, sunkAt = 9

    static let lines: [Kind: [String]] = [
        .beat: [
            "[flat] That's a day's work, and a good one. I'm closing the ledger. Whatever's out there will keep. It's kept this long.",
            "[dry] I'd stop there. Not because you're tired. Because that was the good part, and it's better to stop on the good part.",
        ],
        .enough: [
            "[flat] Three times out and three times back. The ledger's closed for tonight. It'll all be here tomorrow, and so will you.",
            "[dry] Enough for one sitting. Stopping now is finishing. It only looks like quitting from the inside.",
        ],
        .why: [
            "[plain] Still here. Ask yourself whether you're going out again because you want to, or because you were already going. Both are allowed. Only one of them is a reason.",
        ],
        .sunk: [
            "[plain] What you've put in is put in. It doesn't oblige you to anything. If it's stopped being good, stop. The hill won't sulk, and nor will I.",
        ],
    ]

    /// What Edda has to say on coming home, if anything. `outings` is how many adventures this
    /// sitting has seen, this one included; `beat` is whether this one finished a quest; `said`
    /// is what she has already said this sitting; `seed` picks between wordings.
    public static func due(outings: Int, beat: Bool, said: Set<Kind>, seed: Int) -> (Kind, Note)? {
        let kind: Kind
        if outings >= sunkAt, !said.contains(.sunk) { kind = .sunk }
        else if outings >= whyAt, !said.contains(.why) { kind = .why }
        else if outings >= enoughAt, !said.contains(.enough) { kind = .enough }
        else if beat, said.isEmpty { kind = .beat }
        else { return nil }
        let all = lines[kind] ?? []
        guard !all.isEmpty else { return nil }
        let l = spoken(all[abs(seed) % all.count])
        let title = kind == .why || kind == .sunk ? "A word from Edda" : "Edda closes the ledger for tonight"
        return (kind, Note(id: "ledger." + kind.rawValue, title: title, text: l.text, by: ["edda"]))
    }

    static func spoken(_ directed: String) -> Spoken { Afterwords.spoken(directed) }

    /// What Edda says over the sleeping town: there is no more today, and there may be more tomorrow.
    static let nightLines = [
        "[low] The town's asleep, and so is the hill. There is nothing more to do today. Go on. Come back tomorrow, and there may be new work on the board.",
        "[low] The lamps are trimmed and the door is barred. Nothing more will happen tonight, however long you stand there. Tomorrow there may be more. Good night.",
        "[dry] Fordwatch is asleep. I would be too, if you'd let me. There is nothing left in today. Tomorrow, maybe. Good night.",
    ]
    public static func night(seed: Int) -> Spoken { spoken(nightLines[abs(seed) % nightLines.count]) }

    /// The name of the day a moment falls in. A day turns at four in the morning, not at midnight,
    /// so that stopping late in the evening still means waiting for the morning.
    public static func day(_ at: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: at.addingTimeInterval(-4 * 3600))
    }

    /// Every line, as it would be recorded.
    public static func script() -> [(tag: String, directed: String)] {
        Kind.allCases.flatMap { k in (lines[k] ?? []).map { ("sitting/" + k.rawValue, $0) } } + nightLines.map { ("sitting/night", $0) }
    }

    public static func problems() -> [String] {
        var bad: [String] = []
        for k in Kind.allCases where (lines[k] ?? []).isEmpty { bad.append("nothing to say for \(k.rawValue)") }
        for (_, l) in script() {
            let t = spoken(l).text
            if !l.hasPrefix("[") { bad.append("no direction: \(t)") }
            if t.contains("!") { bad.append("an exclamation mark: \(t)") }
            if t.split(separator: " ").count > 36 { bad.append("too long to be said in passing: \(t)") }
        }
        return bad
    }
}
