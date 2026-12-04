import Foundation

// The group growing (to-do 91): the moment the guild may take one more out is said, and with it
// who should fill the place: somebody already at home, or a recruit, and of which job if the
// guild lacks one. Put together from the roster; nothing here is written tier by tier.

public struct GroupGrowth {
    /// How many may go out together now.
    public let size: Int
    /// "The guild can now take three out together."
    public let headline: String
    /// Who should fill the place: somebody at home by name, or a recruit, and of which job.
    public let advice: String
    /// Nobody is spare: the place stays empty until someone is recruited.
    public let recruit: Bool
    /// The gap in levels and what helpers are for, when whoever fills the place is far below the rest.
    public let helpers: String?
    /// Everything said under the headline, a line each.
    public var lines: [String] { [advice] + (helpers.map { [$0] } ?? []) }
}

extension GroupRules {
    static let counts = ["none", "one", "two", "three", "four", "five", "six"]

    /// Places in the group that nobody on the roster can fill. More than none means: recruit.
    public static func emptyPlaces(roster: [Character]) -> Int {
        guard let top = roster.map({ $0.level }).max() else { return 0 }
        return max(0, min(maxGroup(level: top), ClassKind.allCases.count) - roster.count)
    }

    /// The job the guild has nobody for, the most needed first: someone to take the hits, someone
    /// to heal, then the rest.
    public static func lacking(roster: [Character]) -> ClassGuide.Role? {
        let held = Set(roster.map { $0.cls.guide.role })
        return [.tank, .healer, .melee, .caster, .control].first { !held.contains($0) }
    }

    /// What to say of a job nobody in the guild does.
    public static func want(_ r: ClassGuide.Role) -> String {
        switch r {
        case .tank: return "The guild has no tank yet, to hold the monsters' attention and take the hits."
        case .healer: return "The guild has no healer yet, to keep everyone else standing."
        case .melee: return "The guild has nobody yet who kills things up close."
        case .caster: return "The guild has nobody yet who kills things from a distance with spells."
        case .control: return "The guild has nobody yet for control and support, who decides which fights happen and how fast."
        }
    }

    /// What to tell the player when the guild's highest level went from `old` to `new`, or nil if
    /// the group is no bigger for it. `went` is who was out when it happened: anyone else is at home.
    public static func growth(from old: Int, to new: Int, roster: [Character], went: Set<UUID>) -> GroupGrowth? {
        let was = maxGroup(level: old), size = maxGroup(level: new)
        guard size > was else { return nil }
        let headline = "The group grows: at level \(new) the guild can take \(counts[size]) out together."
        let spare = roster.count - was
        if spare < size - was {
            // Not enough at home for the new places (often nobody at all).
            let some = spare > 0 ? "There are not enough adventurers in the guild to fill it" : "There is nobody at home to fill the new place"
            let job = lacking(roster: roster).map { " " + want($0) } ?? ""
            return GroupGrowth(size: size, headline: headline,
                               advice: "\(some): choose Recruit in the Guild Hall to bring someone new in.\(job)",
                               recruit: true, helpers: newcomerNote(roster: roster, size: size))
        }
        let home = roster.filter { !went.contains($0.id) }.sorted { $0.level > $1.level }.prefix(size - was)
        let names = home.map { "\($0.name) the \($0.cls.info.name.lowercased())" }
        let who = names.isEmpty ? "There is already somebody in the guild who can fill the new place"
            : names.count == 1 ? "\(names[0]) is at home and can come along"
            : "\(names.dropLast().joined(separator: ", ")) and \(names.last!) are at home and can come along"
        // Somebody at home may be too far below the ones who went to learn anything beside them.
        let gaps = home.compactMap { c in
            gapNote(start: "\(c.name) is level \(c.level)", name: c.name, level: c.level,
                    others: Array(roster.filter { $0.id != c.id }.sorted { $0.level > $1.level }.prefix(size - 1)))
        }
        return GroupGrowth(size: size, headline: headline,
                           advice: "\(who): pick them on the adventure screen. Recruit in the Guild Hall is still there for someone new.",
                           recruit: false, helpers: gaps.isEmpty ? nil : gaps.joined(separator: " "))
    }

    // The gap in levels. A place in the group is not the same as a share of its experience: the
    // rule is `Simulation.keepUpLevel`, and a veteran's blows make an easy monster teach nothing
    // (`conMult`). Whoever is told to bring someone in is told this too, from the rule itself.

    /// The lowest level that gains experience in a group with these others.
    public static func keepUp(with others: [Int]) -> Int {
        (1...Character.levelCap).first { $0 >= Simulation.keepUpLevel(others + [$0]) } ?? 1
    }

    /// How far below the highest of the group somebody may be before it needs saying.
    static let gapWorthSaying = 4

    /// What to say of somebody at `level` joining `others`, or nil if they are near enough in
    /// level for nothing to need saying. `start` opens it ("A newcomer starts at level 1").
    public static func gapNote(start: String, name: String, level: Int, others: [Character]) -> String? {
        guard let top = others.map({ $0.level }).max(), top - level >= gapWorthSaying else { return nil }
        let with = others.count <= 2 ? others.map { "\($0.name) (\($0.level))" }.joined(separator: " and ")
            : "the others (levels \(others.map { $0.level }.min() ?? top) to \(top))"
        let them = others.count == 1 ? others[0].name : "the others"
        let helpers = others.count == 1 ? "a helper" : "helpers"
        let need = keepUp(with: others.map { $0.level })
        let theirs = others.count == 1 ? others[0].name + "'s" : "the others'"
        // How a helper is brought, and why: said in full, since this is where helpers are first met.
        let how = "On the adventure screen put \(name) in the group and press \"helper\" beside \(others.count == 1 ? them : "each of the others"). \(others.count == 1 ? "A helper comes" : "Helpers come") along outside the group, to buff, heal and guard, and \(others.count == 1 ? "leaves" : "leave") the blows to \(name): the experience goes to whoever does most of the damage, so it is all \(name == "the newcomer" ? "the newcomer's" : name + "'s"), and the levels come quickly."
        if level < need {
            return "\(start), and gains no experience in a group with \(with): it takes level \(need) to keep up. Bring \(them) as \(helpers) instead, somewhere near level \(level). \(how) From level \(need) \(name) can join the group itself."
        }
        return "\(start). In a group with \(with) \(name) does share the experience, but only where the monsters are \(theirs) size, which is hard on a level \(level); in the early places \(theirs) blows make each kill too easy to teach much. Bring \(them) as \(helpers) there instead. \(how)"
    }

    /// The same for a recruit, who starts at level 1 beside the highest of the guild.
    public static func newcomerNote(roster: [Character], size: Int) -> String {
        gapNote(start: "A newcomer starts at level 1", name: "the newcomer", level: 1,
                others: Array(roster.sorted { $0.level > $1.level }.prefix(max(1, size - 1))))
            ?? "A newcomer starts at level 1."
    }
}
