import Foundation

/// Skills improve by being used and are capped by level. A skill at 70% of its cap is "par":
/// above that you get a bonus, below it a penalty. Monsters and pets are always at par.
public enum Skills {
    public static let par = 0.7

    /// Melee abilities that have a skill of their own, named after the ability.
    public static let abilitySkills: Set<String> = [
        "taunt", "kick", "bash", "feign", "flyingkick", "mend", "stunfist", "backstab", "evade", "hide", "sneak", "envenom", "aimedshot", "throw",
    ]
    static let general = ["offense", "defense"]
    static let caster = ["meditate", "channeling"]
    static let schools = ["evocation", "restoration", "alteration", "conjuration", "enchantment", "singing"]

    public static func name(_ id: String) -> String {
        switch id {
        case "offense": return "Offense"
        case "defense": return "Defense"
        case "meditate": return "Meditate"
        case "channeling": return "Channeling"
        case "evocation": return "Evocation"
        case "restoration": return "Restoration"
        case "alteration": return "Alteration"
        case "conjuration": return "Conjuration"
        case "enchantment": return "Enchantment"
        case "singing": return "Singing"
        case "throw": return "Throwing"
        default: return Abilities.all[id]?.name ?? id.capitalized
        }
    }

    public static func help(_ id: String) -> String {
        switch id {
        case "offense": return "Chance to hit in melee. Improves each time you swing."
        case "defense": return "Chance to be missed. Improves each time something swings at you."
        case "meditate": return "Mana regained while sitting. Improves while you sit below full mana."
        case "channeling": return "Chance to keep casting when hit. Improves when you are hit mid-cast."
        case "evocation": return "Direct damage spells fizzle less. Improves with each cast."
        case "restoration": return "Healing spells fizzle less. Improves with each cast."
        case "alteration": return "Buffs, roots, snares and slows fizzle less. Improves with each cast."
        case "conjuration": return "Damage-over-time and summoning spells fizzle less. Improves with each cast."
        case "enchantment": return "Mesmerize, charm, lull, stun and fear fizzle less. Improves with each cast."
        case "singing": return "Songs falter less. Improves with each song."
        case "taunt": return "Chance for Taunt to work."
        case "feign": return "Chance for Feign Death to fool anyone."
        case "mend": return "Amount healed by Mend."
        case "evade": return "Chance for Evade to work."
        case "hide": return "Chance to hide, and to stay unnoticed."
        case "sneak": return "Chance to start sneaking, and how fast you move while you do."
        default: return "Damage of this attack. Improves with use."
        }
    }

    /// Which casting skill a spell uses.
    public static func school(_ ab: Ability, cls: ClassKind?) -> String {
        if cls == .bard { return "singing" }
        var direct = false, heal = false, pet = false, dot = false, mind = false
        for e in ab.effects {
            switch e {
            case .dmg, .dmgVs, .lifetap: direct = true
            case .heal, .healPct, .rez: heal = true
            case .pet: pet = true
            case .charm, .blur: mind = true
            case .status(let k, _, _, _):
                if k == .dot { dot = true }
                if k == .mez || k == .lull || k == .fear || k == .stun { mind = true }
            default: break
            }
        }
        if mind { return "enchantment" }
        if direct { return "evocation" }
        if heal { return "restoration" }
        if pet || dot { return "conjuration" }
        return "alteration"
    }

    /// Every skill this character has reason to have, in display order.
    public static func relevant(_ c: Character) -> [String] {
        let i = c.cls.info
        var out = general
        if i.mpl > 0 { out += caster }
        let known = c.known.compactMap { Abilities.all[$0] }
        let used = Set(known.filter { $0.spell }.map { school($0, cls: c.cls) })
        out += schools.filter { used.contains($0) }
        out += known.filter { !$0.spell && abilitySkills.contains($0.id) }.map { $0.id }
        return out
    }
}

public extension Character {
    var skillCap: Double { Double(level * 5 + 5) }

    /// A skill you have never used starts at par for your current level: no bonus, no penalty.
    func skill(_ id: String) -> Double { skills?[id] ?? (skillCap * Skills.par).rounded(.up) }

    /// Writes starting values for any skill that has become relevant (new character, new ability).
    mutating func ensureSkills() {
        var s = skills ?? [:]
        for id in Skills.relevant(self) where s[id] == nil { s[id] = (skillCap * Skills.par).rounded(.up) }
        skills = s
    }
}

extension Simulation {
    /// Skill as a fraction of its cap. Par (0.7) for anything that is not a player character.
    func ratio(_ a: Actor, _ id: String) -> Double {
        guard let c = a.character else { return Skills.par }
        return min(1, c.skill(id) / c.skillCap)
    }

    /// Signed distance from par, scaled: the standard way a skill modifies a number.
    func skillMod(_ a: Actor, _ id: String, _ scale: Double) -> Double { (ratio(a, id) - Skills.par) * scale }

    /// One use of a skill. The further below cap, the likelier it improves.
    func train(_ a: Actor, _ id: String) {
        guard var c = a.character else { return }
        let cur = c.skill(id), cap = c.skillCap
        guard cur < cap, rng.chance(max(0.05, 0.5 * (1 - cur / cap))) else { return }
        var s = c.skills ?? [:]
        s[id] = cur + 1
        c.skills = s
        a.character = c
        if Int(cur + 1) % 5 == 0 { say("\(c.name) has become better at \(Skills.name(id)) (\(Int(cur + 1))).") }
    }
}
