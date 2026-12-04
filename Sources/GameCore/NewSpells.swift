import Foundation

// What a new level brought (to-do 88): the spell or ability learned, or the stronger rank of one
// already known, with what it does, where it has gone, and for a buff how to use it and why.
// All of it is put together from what the ability already says of itself; nothing here is
// written spell by spell. The adventurer explaining it in their own voice is for later.

public struct Learned: Identifiable {
    public let id: String           // the ability line
    public let name: String         // as it is cast now
    public let fresh: Bool          // a new line, not a stronger rank of an old one
    public let headline: String     // "New: Circle of Bark" / "Stronger: Barkskin II"
    public let what: String         // the ability's own description
    public let place: String        // on the bar, or in the Spells menu
    public let how: String          // for a buff: how to cast it, and how to have it kept up
    public let why: String          // for a buff: what it is good for and who should have it

    /// One line for the log in the middle of a fight.
    public var short: String { [headline + ".", what, place].filter { !$0.isEmpty }.joined(separator: " ") }
    /// Everything, for the card that ends the fight and the adventurer's card in the Guild Hall.
    public var telling: String { [what, place, how, why].filter { !$0.isEmpty }.joined(separator: " ") }
}

extension Character {
    /// What the levels after `old`, up to the level held now, taught.
    public func learned(since old: Int) -> [Learned] {
        guard level > old else { return [] }
        var out: [Learned] = []
        for (id, at) in cls.info.abilities {
            guard let line = Abilities.all[id] else { continue }
            let now = line.resolved(level: level, cls: cls)
            if at > old && at <= level {
                out.append(telling(id, line, now, fresh: true))
            } else if at <= old, line.ranks(for: cls).contains(where: { r in (r.level(cls) ?? 0) > old && (r.level(cls) ?? 0) <= level }) {
                out.append(telling(id, line, now, fresh: false))
            }
        }
        return out
    }

    private func telling(_ id: String, _ line: Ability, _ now: Ability, fresh: Bool) -> Learned {
        let place = !fresh ? "" : onBar(id) ? "It is on the numbered bar."
            : "It is in the Spells menu beside the bar, not on the bar: lasting blessings are kept there."
        var how = "", why = ""
        if fresh && line.isBuff && !line.petOnly {
            switch line.target {
            case .me: how = "It is for you alone: cast it and it is on you."
            case .group: how = "Cast it once and it reaches everyone standing near you, yourself included."
            default: how = "Cast it with nobody picked and it lands on you. To give it to a friend, click their face first, or pick Cast on by name in the Spells menu."
            }
            how += line.isLongBuff
                ? " To have it kept up without asking, choose Keep up under it in the Spells menu, or set auto-buff beside it on this card in the Guild Hall."
                : " It does not last long: right-click it on the bar and choose Auto-repeat to have it cast again whenever it runs out."
            why = Learned.reason(line.statusKinds)
        }
        return Learned(id: id, name: now.name, fresh: fresh,
                       headline: fresh ? "New: \(now.name)" : "Stronger: \(now.name)",
                       what: fresh ? line.desc : "\(line.name) is cast at its next rank from here on" + (now.mana > 0 ? ", for \(Int(now.cost(level: level))) mana." : "."),
                       place: place, how: how, why: why)
    }
}

extension Learned {
    /// Why a buff is worth keeping up, and on whom, from the kind of thing it does.
    static func reason(_ kinds: [StatusKind]) -> String {
        if kinds.contains(.ds) { return "Whatever strikes the one who wears it is hurt for striking, so it belongs on whoever is being hit." }
        if kinds.contains(.hpBuff) || kinds.contains(.acBuff) || kinds.contains(.sta) { return "More health and armor makes every blow cost less: whoever stands in front should have it first, and yourself after." }
        if kinds.contains(.rune) { return "It takes the blows before your health does: put it up before the fight, not during." }
        if kinds.contains(.manaRegen) { return "Mana comes back faster under it, so it belongs on whoever casts, yourself included." }
        if kinds.contains(.regen) { return "Health comes back by itself under it, a little all the time: whoever is being hit gets the most from it." }
        if kinds.contains(.haste) { return "Faster swings: it belongs on whoever does the hitting." }
        if kinds.contains(.str) || kinds.contains(.dex) || kinds.contains(.agi) || kinds.contains(.atk) { return "It makes blows land harder or more surely, or be dodged more often: it belongs on whoever fights hand to hand." }
        if kinds.contains(.speed) { return "Faster feet get you to a fight sooner, and out of one that has gone wrong." }
        if kinds.contains(.castHaste) { return "Spells come quicker under it: it belongs on whoever casts." }
        return ""
    }
}
