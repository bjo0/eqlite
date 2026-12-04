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
                               advice: "\(some): choose Recruit in the Guild Hall to bring someone new in.\(job) A newcomer starts at level 1, so somebody goes back to the early places with them at first.",
                               recruit: true)
        }
        let home = roster.filter { !went.contains($0.id) }.sorted { $0.level > $1.level }.prefix(size - was)
        let names = home.map { "\($0.name) the \($0.cls.info.name.lowercased())" }
        let who = names.isEmpty ? "There is already somebody in the guild who can fill the new place"
            : names.count == 1 ? "\(names[0]) is at home and can come along"
            : "\(names.dropLast().joined(separator: ", ")) and \(names.last!) are at home and can come along"
        return GroupGrowth(size: size, headline: headline,
                           advice: "\(who): pick them on the adventure screen. Recruit in the Guild Hall is still there for someone new.",
                           recruit: false)
    }
}
