import Foundation

public enum TargetKind {
    case enemy, ally, me, group, pbae, targetAE, corpse
    public var hostile: Bool { self == .enemy || self == .pbae || self == .targetAE }
}

public enum MobKind: String { case humanoid, animal, undead, giant, dragon, summoned }

/// What a spell is made of. Monsters and gear can resist one more than another.
public enum Element: String, CaseIterable {
    case fire, cold, magic, poison, disease
    public var label: String { rawValue }
}

public enum StatusKind: String, Codable {
    case mez, stun, root, snare, fear, lull, slow, haste, speed, hpBuff, acBuff, atk, regen, manaRegen
    case ds, dot, rune, vuln, mitigate, invuln, charm
    case str, dex, agi, sta, castHaste, leech
    public var short: String {
        switch self {
        case .mez: return "MEZ"
        case .stun: return "STUN"
        case .root: return "ROOT"
        case .snare: return "SNARE"
        case .fear: return "FEAR"
        case .lull: return "LULL"
        case .slow: return "SLOW"
        case .haste: return "HASTE"
        case .speed: return "SPEED"
        case .hpBuff: return "HP+"
        case .acBuff: return "AC+"
        case .atk: return "ATK+"
        case .regen: return "REGEN"
        case .manaRegen: return "MANA+"
        case .ds: return "THORNS"
        case .dot: return "DOT"
        case .rune: return "RUNE"
        case .vuln: return "VULN"
        case .mitigate: return "GUARD"
        case .invuln: return "INVULN"
        case .charm: return "CHARM"
        case .str: return "STR+"
        case .dex: return "DEX+"
        case .agi: return "AGI+"
        case .sta: return "STA+"
        case .castHaste: return "QUICK"
        case .leech: return "LEECH"
        }
    }
}

/// Numeric pairs are (base, per caster level).
public enum Effect {
    case dmg(Double, Double)
    case dmgVs(MobKind, Double, Double)         // bonus damage against one kind of monster
    case shot(Double)                           // ranged weapon x multiplier; a melee swing if you carry none
    case weapon(Double, backstab: Bool)         // weapon swing x multiplier; backstab only multiplies when not being watched
    case heal(Double, Double)
    case healPct(Double)
    case lifetap(Double, Double)
    case status(StatusKind, Double, Double, Double)   // kind, duration, magnitude, magnitude per level
    case taunt, feign, blur, rez, evac
    case charm(Double, MobKind?)
    case pet(String)
    case manaGain(Double, Double)
    case selfDmg(Double, Double)
    case dropHate(Double)
    case hide, sneak
    case pickPocket

    static func st(_ k: StatusKind, _ dur: Double, _ mag: Double = 1, _ pl: Double = 0) -> Effect { .status(k, dur, mag, pl) }
}

/// One real spell in a spell line: what a class casts once it reaches that spell's level.
/// Numeric effect pairs are (base, per caster level), with the level held between `from` and `to`.
public struct Rank {
    public let source: String                   // the EverQuest spell these numbers come from
    public let levels: [ClassKind: Int]         // level at which each class learns it
    public let from: Int, to: Int
    public let mana: Double, cast: Double, cd: Double
    public let effects: [Effect]
    public let maxTarget: Int?                  // highest monster level it works on
    public let pet: Int?                        // level of the pet it summons

    init(_ source: String, _ levels: [ClassKind: Int], _ from: Int, _ to: Int, mana: Double, cast: Double, cd: Double,
         _ effects: [Effect], max: Int?, pet: Int?) {
        self.source = source; self.levels = levels; self.from = from; self.to = to
        self.mana = mana; self.cast = cast; self.cd = cd; self.effects = effects; maxTarget = max; self.pet = pet
    }

    func level(_ cls: ClassKind?) -> Int? { cls.map { levels[$0] } ?? levels.values.min() }
}

public struct Ability {
    public let id: String
    public var name: String
    public var mana: Double, mpl: Double
    public var cast: Double
    public var cd: Double
    public let range: Double
    public let target: TargetKind
    public let radius: Double
    public let spell: Bool
    public var effects: [Effect]
    public let desc: String
    /// A spell line's real spells, weakest first. Empty for skills and monster abilities.
    public var ranks: [Rank] = []
    /// Set on a resolved rank: caster levels its effects scale between, and its limits.
    public var from = 0, to = 1000
    public var maxTarget: Int?
    public var petLevel: Int?
    public var source = ""

    static let numerals = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV"]

    /// The ranks a class ever gets, in order.
    public func ranks(for cls: ClassKind?) -> [Rank] { ranks.filter { $0.level(cls) != nil } }

    /// The level at which a class first gets this line, if it does.
    public func firstLevel(_ cls: ClassKind) -> Int? { ranks.compactMap { $0.levels[cls] }.min() }

    /// The spell actually cast at a given level: the highest rank the class has by then. Abilities
    /// without ranks come back unchanged.
    public func resolved(level: Int, cls: ClassKind?) -> Ability {
        guard !ranks.isEmpty else { return self }
        let mine = ranks(for: cls)
        guard !mine.isEmpty else { return self }
        let i = mine.lastIndex { ($0.level(cls) ?? 1) <= level } ?? 0
        let r = mine[i]
        var a = self
        a.ranks = []
        if mine.count > 1 { a.name = "\(name) \(Ability.numerals[min(i, Ability.numerals.count - 1)])" }
        a.mana = r.mana; a.mpl = 0; a.cast = r.cast; a.cd = r.cd; a.effects = r.effects
        a.from = r.from; a.to = r.to; a.maxTarget = r.maxTarget; a.petLevel = r.pet; a.source = r.source
        return a
    }

    public var statusKinds: [StatusKind] {
        effects.compactMap { if case .status(let k, _, _, _) = $0 { return k }; return nil }
    }
    public var isLongBuff: Bool {
        effects.contains { if case .status(_, let d, _, _) = $0 { return d >= 60 }; return false }
    }
    public var isBackstab: Bool { effects.contains { if case .weapon(_, true) = $0 { return true }; return false } }
    public var isHeal: Bool {
        effects.contains {
            switch $0 { case .heal, .healPct: return true; default: return false }
        }
    }
    public var isLifetap: Bool { effects.contains { if case .lifetap = $0 { return true }; return false } }
    /// A lasting beneficial effect you would want kept up on people.
    public var isBuff: Bool {
        !target.hostile && target != .corpse && !statusKinds.isEmpty
            && !statusKinds.contains(.invuln) && !statusKinds.contains(.mitigate)
    }
    /// Lasting buffs live in the spell menu unless you put them on the bar; everything else starts on the bar.
    public var barByDefault: Bool { !(isBuff && isLongBuff) }
    /// Buffs in the same stacking group replace each other: only the stronger one holds.
    public var stack: String? { Abilities.stackGroup[id] }
    /// Only lands on a summoned or charmed pet.
    public var petOnly: Bool { id == "petheal" || id == "pethaste" }
    /// The one kind of monster this works on, if all it does is hurt that kind.
    public var onlyVs: MobKind? {
        guard effects.count == 1, case .dmgVs(let k, _, _) = effects[0] else { return nil }
        return k
    }
    /// A single-target spell whose point is lasting damage: what the script's "@dots" rule casts.
    /// Snares that also hurt are left to their own rules.
    public var isDotLine: Bool {
        guard spell, target == .enemy else { return false }
        var dot = false
        for e in effects {
            guard case .status(let k, let d, _, _) = e else { continue }
            if (k == .dot || k == .leech) && d >= 12 { dot = true }
            if [.snare, .mez, .root, .fear, .stun, .charm, .lull].contains(k) { return false }
        }
        return dot
    }
    /// Granted by a piece of gear rather than learned: a click effect or a weapon's proc.
    public var isItem: Bool { id.hasPrefix("i.") }
    /// The element of a hostile spell, if it has one. Skills, blows and beneficial spells have none.
    public var element: Element? { spell ? Abilities.elements[id] : nil }
    public func cost(level: Int) -> Double { (mana + mpl * Double(level)).rounded() }
}

public enum Abilities {
    /// Hostile spells by element. Anything not listed (melee skills, a giant's stomp) is plain force and resisted by nothing.
    public static let elements: [String: Element] = {
        var d: [String: Element] = [:]
        for id in ["burn", "conflag", "lavabolt", "pillar", "firearrow", "immolate", "chant", "mobnuke", "drakefire", "breath"] { d[id] = .fire }
        for id in ["icebolt", "drakefrost", "rimebreath"] { d[id] = .cold }
        for id in ["venomspit", "drakerot", "rotbreath"] { d[id] = .poison }
        for id in ["gravebreath", "stormbreath"] { d[id] = .magic }
        for id in ["frost", "shock"] { d[id] = .cold }
        for id in ["poison", "venom", "swarm"] { d[id] = .poison }
        for id in ["plague", "affliction", "boil", "leech", "blight", "darksnare", "mobdot"] { d[id] = .disease }
        for id in ["smite", "holymight", "word", "wardundead", "storm", "thunderclap", "bladerain", "concuss", "whirl", "choke", "lifetap", "mobtap",
                   "lull", "snare", "root", "fear", "mez", "aemez", "dazzle", "tash", "malaise", "languor", "slow", "blur", "charm", "charmanimal",
                   "charmundead", "lullaby", "largo", "binding", "mobfear", "dragonfear"] { d[id] = .magic }
        return d
    }()
    static let stackGroup = ["fortitude": "skin", "skin": "skin", "groupskin": "skin"]

    public static let all: [String: Ability] = {
        var d: [String: Ability] = [:]
        for var a in build() {
            // Spell lines take their numbers from the real ladder; the entry below only names the line.
            if let r = ladders[a.id], let first = r.first {
                a.ranks = r
                a.mana = first.mana; a.mpl = 0; a.cast = first.cast; a.cd = first.cd; a.effects = first.effects
            }
            d[a.id] = a
        }
        for a in Loot.effects { d[a.id] = a }
        return d
    }()

    private static func build() -> [Ability] {
        var l: [Ability] = []
        func A(_ id: String, _ name: String, mana: Double = 0, mpl: Double = 0, cast: Double = 0, cd: Double = 0, range: Double = 12,
               tgt: TargetKind = .enemy, radius: Double = 0, spell: Bool = true, _ fx: [Effect], _ desc: String) {
            l.append(Ability(id: id, name: name, mana: mana, mpl: mpl, cast: cast, cd: cd, range: range, target: tgt,
                             radius: radius, spell: spell, effects: fx, desc: desc))
        }
        func st(_ k: StatusKind, _ dur: Double, _ mag: Double = 1, _ pl: Double = 0) -> Effect { .status(k, dur, mag, pl) }

        // --- Melee skills
        A("taunt", "Taunt", cd: 6, range: 2.2, spell: false, [.taunt], "Jump to the top of a monster's hate list. Usually.")
        A("kick", "Kick", cd: 7, range: 2, spell: false, [.dmg(3, 1.2)], "A solid boot.")
        A("throw", "Throw Stone", cd: 4, range: 11, spell: false, [.dmg(1, 0.2)], "Barely hurts. Gets a monster's attention from a distance: the basic pulling tool.")
        A("bash", "Bash", cd: 10, range: 2, spell: false, [.dmg(2, 0.8), st(.stun, 1.5)], "Brief stun that interrupts spellcasting.")
        A("bulwark", "Bulwark", cd: 180, tgt: .me, spell: false, [st(.mitigate, 15, 0.5)], "Take half damage for 15 seconds.")
        A("feign", "Feign Death", cd: 8, tgt: .me, spell: false, [.feign],
          "Drop to the ground. Monsters stop attacking and stand over you. The one furthest away loses interest first and walks home, then the next; the nearest stays longest. Stand up while some still remember you and those come straight back.")
        A("flyingkick", "Flying Kick", cd: 6, range: 2, spell: false, [.dmg(5, 2)], "Heavy kick.")
        A("mend", "Mend", cd: 120, tgt: .me, spell: false, [.healPct(0.3)], "Heal 30% of your own hit points.")
        A("stunfist", "Stunning Fist", cd: 14, range: 2, spell: false, [.dmg(3, 1), st(.stun, 2.5)], "Stun that interrupts spellcasting.")
        A("backstab", "Backstab", cd: 7, range: 2, spell: false, [.weapon(3.2, backstab: true)], "Triple damage with a piercing weapon, but only from behind the monster. From the front it is an ordinary swing.")
        A("evade", "Evade", cd: 10, tgt: .me, spell: false, [.dropHate(0.5)], "Duck out of the fight for a moment: every monster after you loses a third to two thirds of its hate for you. Works less often with a low Hide skill. Shares its timer with Hide.")
        A("hide", "Hide", cd: 10, tgt: .me, spell: false, [.hide], "Vanish from view while nothing is after you: monsters do not notice you. Moving breaks it unless you are sneaking; so does attacking, using an ability or being hurt. In a fight it is an Evade instead.")
        A("sneak", "Sneak", cd: 2, tgt: .me, spell: false, [.sneak], "Move slowly and quietly, on or off. Monsters you come up behind do not notice you, and you can move while hidden.")
        A("pickpocket", "Pick Pockets", cd: 8, range: 2, spell: false, [.pickPocket], "Lift something from a humanoid that is not watching you: come up behind it, sneaking or hidden. Each can be robbed once. Get caught and it turns on you.")
        A("disarm", "Disarm", cd: 20, range: 2, spell: false, [st(.slow, 12, 0.3)], "Knock the weapon out of its grip: it swings about a quarter less often for 12 seconds while it fumbles it back.")
        A("doubt", "Instill Doubt", cd: 30, range: 2, spell: false, [st(.fear, 5)], "A look that says you know something it does not. It backs off in a panic for 5 seconds. It may run into friends.")
        A("envenom", "Envenom", cd: 20, range: 2, spell: false, [st(.dot, 18, 2, 0.6)], "Poisoned strike: damage over 18 seconds.")
        A("aimedshot", "Aimed Shot", cast: 1, cd: 5, range: 13, spell: false, [.shot(1.6)], "A carefully placed arrow. Uses your bow if you carry one.")
        A("shoot", "Shoot", cast: 0.5, range: 13, spell: false, [.shot(1)], "Fire the weapon in your ranged slot. It is ready again after the weapon's delay.")
        A("layhands", "Lay on Hands", cd: 900, range: 3, tgt: .ally, spell: false, [.healPct(1)], "Completely heal one ally. Fifteen minute cooldown.")
        A("harmtouch", "Harm Touch", cd: 900, range: 2.2, spell: false, [.dmg(20, 12)], "One enormous unresistable hit. Fifteen minute cooldown.")

        // --- Heals
        A("minorheal", "Minor Healing", mana: 6, mpl: 1.4, cast: 2, tgt: .ally, [.heal(12, 5)], "Small, fast heal.")
        A("greaterheal", "Greater Healing", mana: 12, mpl: 3.2, cast: 3.2, tgt: .ally, [.heal(25, 11)], "Larger, slower heal.")
        A("completeheal", "Complete Restoration", mana: 400, cast: 10, tgt: .ally, [.healPct(1)],
          "Restores ALL hit points. Ten second cast: start it before the tank needs it. By far the most efficient heal on anyone with a big health bar.")
        A("lingerheal", "Lingering Light", mana: 150, cast: 4, tgt: .ally, [st(.regen, 24, 20)],
          "Heals 20 a second for 24 seconds. Slow, but monsters barely notice it.")
        A("groupheal", "Word of Health", mana: 30, mpl: 6, cast: 4, tgt: .group, [.heal(15, 7)], "Heals the whole party.")
        A("regrowth", "Regrowth", mana: 10, mpl: 2, cast: 3, tgt: .ally, [st(.regen, 120, 1, 0.5)], "Regeneration for two minutes.")

        // --- Priest utility
        A("smite", "Smite", mana: 6, mpl: 2, cast: 2, [.dmg(6, 3.5), .dmgVs(.undead, 6, 3.5)], "Holy damage, doubled against undead.")
        A("fortitude", "Fortitude", mana: 15, mpl: 2, cast: 3, tgt: .ally, [st(.hpBuff, 900, 20, 9), st(.acBuff, 900, 5, 1.5)], "More hit points and armor for 15 minutes.")
        A("lull", "Lull", mana: 10, mpl: 1, cast: 2.2, [st(.lull, 60)],
          "The monster's awareness shrinks to arm's length for a minute, and it will not come to help its friends. Lets you pull its neighbor alone. If resisted, it may notice you.")
        A("holymight", "Holy Might", mana: 10, mpl: 2, cast: 1.5, cd: 12, [.dmg(5, 2), st(.stun, 2.5)], "Damage and a stun that interrupts spellcasting.")
        A("rez", "Resurrection", mana: 50, mpl: 3, cast: 6, range: 30, tgt: .corpse, [.rez], "Return a dead ally to life.")
        A("divineaura", "Divine Aura", cast: 0.5, cd: 300, tgt: .me, [st(.invuln, 10)], "Invulnerable for ten seconds.")

        // --- Control and debuffs
        A("snare", "Ensnare", mana: 6, mpl: 1, cast: 1.5, [st(.snare, 60, 0.6)], "Slows movement by 60%. A snared monster still turns to flee when it is nearly dead, but it crawls, and while it flees it does not hit back.")
        A("root", "Root", mana: 8, mpl: 1.2, cast: 2, [st(.root, 30)], "Holds a monster in place. It still hits anything within reach and, unable to run, fights to the last. Anyone else's direct damage spell breaks the root; your own breaks it three times in ten; damage over time never does.")
        A("fear", "Fear", mana: 10, mpl: 1.5, cast: 2, [st(.fear, 12)], "The monster runs around in a panic. It may bring friends back.")
        A("mez", "Mesmerize", mana: 10, mpl: 1.6, cast: 2.2, [st(.mez, 30)], "The monster stands entranced for 30 seconds or until anything damages it.")
        A("aemez", "Entrancing Wave", mana: 25, mpl: 4, cast: 3, tgt: .targetAE, radius: 4, [st(.mez, 18)], "Mesmerizes every monster near the target.")
        A("dazzle", "Dazzle", mana: 10, mpl: 1.8, cast: 1.2, cd: 10, tgt: .pbae, radius: 5, [st(.stun, 3.5)], "Stuns every monster around you.")
        A("tash", "Unravel", mana: 5, mpl: 0.5, cast: 1.5, [st(.vuln, 120, 0.25)], "Lowers magic resistance by 25%.")
        A("malaise", "Malaise", mana: 10, mpl: 1.5, cast: 2, [st(.vuln, 120, 0.2)], "Lowers magic resistance by 20%.")
        A("languor", "Languor", mana: 15, mpl: 2, cast: 2.5, [st(.slow, 90, 0.3)], "Slows the monster's attacks by 30%.")
        A("slow", "Drowsy Spirit", mana: 15, mpl: 2, cast: 2.5, [st(.slow, 90, 0.4, 0.008)], "Slows the monster's attacks by 40% or more.")
        A("blur", "Memory Blur", mana: 10, mpl: 1.5, cast: 2, [.blur], "The monster may forget everyone it hates and walk home.")
        A("charm", "Charm", mana: 20, mpl: 3, cast: 3, [.charm(180, nil)], "The monster fights for you. It can break at any moment, and it will be angry.")
        A("charmanimal", "Charm Animal", mana: 15, mpl: 2, cast: 2.5, [.charm(180, .animal)], "An animal fights for you. It can break at any moment.")
        A("charmundead", "Dominate Undead", mana: 15, mpl: 2, cast: 2.5, [.charm(180, .undead)], "An undead monster fights for you. It can break at any moment.")

        // --- Buffs
        A("sow", "Wolf's Stride", mana: 20, mpl: 1.5, cast: 4, tgt: .group, [st(.speed, 900, 0.45)], "The party runs 45% faster: faster than nearly any monster.")
        A("thorns", "Thorns", mana: 10, mpl: 1.5, cast: 2.5, tgt: .ally, [st(.ds, 600, 1, 0.5)], "Anything that hits the target takes damage.")
        A("fireshield", "Shield of Flame", mana: 10, mpl: 1.5, cast: 2.5, tgt: .ally, [st(.ds, 600, 1.5, 0.6)], "Anything that hits the target is burned.")
        A("quicken", "Quickness", mana: 20, mpl: 2.5, cast: 3, tgt: .ally, [st(.haste, 600, 0.3)], "Attack 30% faster for ten minutes.")
        A("burnout", "Burnout", mana: 15, mpl: 2, cast: 2.5, tgt: .ally, [st(.haste, 300, 0.35), st(.atk, 300, 0.15)], "Frenzy: faster, harder attacks. Meant for pets.")
        A("clarity", "Clear Mind", mana: 20, mpl: 2.5, cast: 3.5, tgt: .ally, [st(.manaRegen, 900, 0.8, 0.12)], "Mana regenerates much faster for 15 minutes.")
        A("rune", "Rune", mana: 15, mpl: 2.5, cast: 3, tgt: .ally, [st(.rune, 300, 20, 9)], "Absorbs damage until it is used up.")
        A("pact", "Dark Pact", mana: 0, cast: 2, tgt: .me, [st(.manaRegen, 120, 1, 0.2), st(.dot, 120, 0.5, 0.1)], "Trade your own health for mana regeneration.")

        A("skin", "Barkskin", tgt: .ally, [st(.hpBuff, 1620, 11), st(.acBuff, 1620, 2)], "More hit points and armor. Does not stack with Fortitude: the stronger of the two holds.")
        A("groupskin", "Circle of Bark", tgt: .group, [st(.hpBuff, 1620, 19), st(.acBuff, 1620, 3)], "Barkskin for the whole party at once.")
        A("symbol", "Sigil of Life", tgt: .ally, [st(.hpBuff, 1620, 34)], "More hit points. Stacks with Fortitude and Barkskin.")
        A("armor", "Warding", tgt: .ally, [st(.acBuff, 1620, 4)], "More armor. Stacks with Fortitude and Barkskin.")
        A("shielding", "Arcane Shield", tgt: .me, [st(.hpBuff, 3600, 6), st(.acBuff, 3600, 2)], "Your own hit points and armor, for an hour. Stacks with everything else.")
        A("selfrune", "Stoneskin", tgt: .me, [st(.rune, 2160, 27)], "Absorbs damage aimed at you until it is used up.")
        A("strength", "Might", tgt: .ally, [st(.str, 1620, 5)], "More strength: harder melee hits.")
        A("dexterity", "Deftness", tgt: .ally, [st(.dex, 1620, 5)], "More dexterity: fewer misses, more weapon procs, harder bow shots.")
        A("agility", "Cat's Grace", tgt: .ally, [st(.agi, 2160, 12)], "More agility: harder to hit, and a little more armor.")
        A("stamina", "Bear's Vigor", tgt: .ally, [st(.sta, 2160, 11)], "More stamina: more hit points, the more so for classes with many of them.")
        A("coat", "Bramble Coat", tgt: .me, [st(.acBuff, 3600, 3), st(.ds, 3600, 1)], "Your own armor, and a few thorns for anything that hits you.")
        A("selfatk", "Battle Fury", tgt: .me, [st(.atk, 3600, 0.03)], "Your own melee hits land harder for an hour.")
        A("pethaste", "Empower Servant", tgt: .ally, [st(.haste, 3600, 0.11), st(.atk, 3600, 0.07)], "Your pet attacks faster and harder and gains armor. Pets only.")
        A("piety", "Blessing of Focus", tgt: .ally, [st(.castHaste, 2400, 0.1)], "Spells that take three seconds or more to cast are 10% quicker.")
        A("petheal", "Mend Servant", tgt: .ally, [.heal(22, 0)], "Heals a pet. Pets only.")

        // --- Damage
        A("whirl", "Dizzying Blast", [.dmg(9, 0), st(.stun, 1)], "Damage and a one second stun that interrupts spellcasting.")
        A("storm", "Lightning Storm", tgt: .targetAE, radius: 4, [.dmg(20, 0)], "Damages every monster near the target.")
        A("word", "Word of Ruin", tgt: .pbae, radius: 5, [.dmg(24, 0)], "Damages every monster around you.")
        A("blight", "Blight Bolt", [.dmg(15, 0)], "Disease or poison damage.")
        A("firearrow", "Flame Arrow", range: 13, [.dmg(58, 0), st(.dot, 6, 4.8)], "A burning arrow: damage now and for six seconds after.")
        A("wardundead", "Banish Undead", [.dmgVs(.undead, 7, 0)], "Cheap, heavy damage that only works on the undead.")
        A("immolate", "Immolation", [st(.dot, 48, 7), st(.acBuff, 48, -8)], "Fire damage over 48 seconds, and less armor for the monster while it burns.")
        A("affliction", "Affliction", [st(.dot, 84, 4.3)], "Disease damage over time.")
        A("venom", "Venom", [st(.dot, 24, 1.7)], "Poison damage over time.")
        A("leech", "Leeching Curse", [st(.leech, 54, 1.3)], "Damage over 54 seconds that heals you by as much.")
        A("burn", "Burst of Flame", mana: 6, mpl: 2.2, cast: 1.8, [.dmg(8, 5)], "Fire damage.")
        A("frost", "Frost Bite", mana: 6, mpl: 2.2, cast: 1.8, [.dmg(8, 5)], "Cold damage.")
        A("shock", "Shock", mana: 6, mpl: 2.2, cast: 1.6, [.dmg(10, 6)], "Fast lightning damage.")
        A("conflag", "Conflagration", mana: 12, mpl: 3.8, cast: 3.2, [.dmg(18, 10)], "Big fire damage. Big hate.")
        A("lavabolt", "Lava Bolt", mana: 12, mpl: 3.4, cast: 3, [.dmg(15, 8.5)], "Heavy fire damage.")
        A("thunderclap", "Thunderclap", mana: 12, mpl: 3, cast: 2, tgt: .pbae, radius: 5, [.dmg(6, 3.5)], "Damages every monster around you.")
        A("pillar", "Pillar of Flame", mana: 18, mpl: 4.5, cast: 3.5, tgt: .targetAE, radius: 4, [.dmg(9, 5)], "Damages every monster near the target.")
        A("bladerain", "Rain of Blades", mana: 16, mpl: 4, cast: 3.5, tgt: .targetAE, radius: 4, [.dmg(8, 4.5)], "Damages every monster near the target.")
        A("concuss", "Concussive Burst", mana: 8, mpl: 1.5, cast: 1.2, cd: 12, [.dmg(3, 1.5), st(.stun, 3)], "Stun that interrupts spellcasting.")
        A("evac", "Evacuate", mana: 150, cast: 10.5, tgt: .me, [.evac], "Pulls everyone near you out to the zone entrance, and every monster forgets the party. A long cast: start it early.")
        A("harvest", "Harvest", cast: 3, cd: 240, tgt: .me, [.manaGain(40, 6)], "Recover a chunk of mana.")
        A("cannibalize", "Cannibalize", cast: 1.25, cd: 1.5, tgt: .me, [.selfDmg(50, 0), .manaGain(14.4, 0.2)], "Convert your own hit points to mana.")
        A("swarm", "Stinging Swarm", mana: 8, mpl: 2.4, cast: 2, [st(.dot, 24, 1, 0.5)], "Damage over 24 seconds.")
        A("poison", "Envenomed Breath", mana: 8, mpl: 2.4, cast: 2, [st(.dot, 30, 1.2, 0.45)], "Damage over 30 seconds.")
        A("plague", "Plague", mana: 8, mpl: 2, cast: 2, [st(.dot, 30, 1, 0.4)], "Disease damage over 30 seconds.")
        A("boil", "Boil Blood", mana: 10, mpl: 2.8, cast: 2, [st(.dot, 18, 2, 0.8)], "Heavy damage over 18 seconds.")
        A("choke", "Suffocate", mana: 8, mpl: 2, cast: 2, [.dmg(4, 2), st(.dot, 18, 0.8, 0.35)], "Damage now and over 18 seconds.")
        A("darksnare", "Clinging Dark", mana: 8, mpl: 1.2, cast: 1.8, [st(.snare, 40, 0.55), st(.dot, 40, 0.5, 0.12)], "Snare plus slow damage.")
        A("lifetap", "Life Tap", mana: 7, mpl: 2.2, cast: 2, [.lifetap(6, 3.5)], "Damage that heals you.")

        // --- Pets
        A("skeleton", "Raise Dead", mana: 20, mpl: 3, cast: 5, tgt: .me, [.pet("skeleton")], "Summon a skeleton to fight for you.")
        A("elemental", "Summon Elemental", mana: 20, mpl: 3, cast: 5, tgt: .me, [.pet("elemental")], "Summon a sturdy elemental to fight for you.")
        A("animation", "Animation", mana: 12, cast: 1.5, tgt: .me, [.pet("animation")], "Animate a sword and shield to fight for you.")
        A("spirit", "Spirit Companion", mana: 20, mpl: 3, cast: 5, tgt: .me, [.pet("spirit")], "Summon a spirit wolf to fight for you.")

        // --- Bard songs: free, short. Keep several going.
        A("anthem", "Anthem of War", cast: 2.5, tgt: .group, [st(.haste, 16, 0.15), st(.atk, 16, 0.1)], "Party attacks faster and harder for 16 seconds.")
        A("hymn", "Hymn of Mending", cast: 2.5, tgt: .group, [st(.regen, 16, 0.5, 0.25)], "Party regenerates for 16 seconds.")
        A("march", "Marching Tune", cast: 2.5, tgt: .group, [st(.speed, 16, 0.5)], "Party runs 50% faster for 16 seconds.")
        A("chant", "Chant of Embers", cast: 2.5, tgt: .pbae, radius: 5, [st(.dot, 16, 0.6, 0.25)], "Burns every monster around you for 16 seconds.")
        A("lullaby", "Lullaby", cast: 2.5, [st(.mez, 16)], "Mesmerizes one monster for 16 seconds.")
        A("largo", "Largo", cast: 2.5, [st(.snare, 16, 0.5)], "Snares one monster and slows its attacks.")
        A("cantata", "Cantata of Thought", cast: 2.5, tgt: .group, [st(.manaRegen, 16, 0.5, 0.12)], "Party regenerates mana for 16 seconds.")

        A("battle", "Battle Chant", cast: 3, tgt: .group, [st(.acBuff, 12, 1), st(.str, 12, 5), st(.dex, 12, 5)], "Party gains strength, dexterity and a little armor for 12 seconds.")
        A("binding", "Binding Dirge", cast: 3, tgt: .pbae, radius: 5, [st(.slow, 12, 0.15), st(.acBuff, 12, -3)], "Slows the attacks of every monster around you and softens their armor.")
        A("psalm", "Psalm of Embers", cast: 3, tgt: .group, [st(.ds, 12, 5), st(.acBuff, 12, 2)], "Anything that hits a party member is burned; a little armor too.")

        // --- Monster abilities
        A("mobheal", "Mend Wounds", cast: 3, cd: 12, tgt: .ally, [.heal(10, 6)], "")
        A("mobnuke", "Fire Bolt", cast: 2.5, cd: 9, [.dmg(6, 3.2)], "")
        A("mobdot", "Rotting Touch", cast: 2, cd: 20, [st(.dot, 18, 1, 0.3)], "")
        A("mobfear", "Wail of Dread", cast: 2, cd: 22, [st(.fear, 6)], "")
        A("mobtap", "Drain Life", cast: 2, cd: 10, [.lifetap(8, 4)], "")
        A("stomp", "Ground Stomp", cast: 1.5, cd: 14, tgt: .pbae, radius: 4, [.dmg(5, 2.5), st(.stun, 1.5)], "")
        A("drakefire", "Fire Breath", cast: 2, cd: 14, tgt: .pbae, radius: 4.5, [.dmg(6, 3)], "")
        A("breath", "Molten Breath", cast: 2.5, cd: 20, tgt: .pbae, radius: 10, [.dmg(14, 7)], "")
        // The dragons past the Wyrmspine (to-do 20). A wing buffet is plain force, like a stomp.
        A("icebolt", "Ice Shard", cast: 2.5, cd: 9, [.dmg(6, 3.3)], "")
        A("venomspit", "Venom Spit", cast: 2, cd: 11, [.dmg(4, 2), st(.dot, 18, 1, 0.3)], "")
        A("drakefrost", "Frost Breath", cast: 2, cd: 14, tgt: .pbae, radius: 4.5, [.dmg(6, 3)], "")
        A("drakerot", "Rot Breath", cast: 2, cd: 16, tgt: .pbae, radius: 4.5, [.dmg(4, 1.6), st(.dot, 12, 1, 0.25)], "")
        A("rimebreath", "Rime Breath", cast: 2.5, cd: 20, tgt: .pbae, radius: 10, [.dmg(12, 6), st(.slow, 10, 0.3)], "")
        A("rotbreath", "Breath of Rot", cast: 2.5, cd: 22, tgt: .pbae, radius: 10, [.dmg(8, 3.5), st(.dot, 18, 2, 0.4)], "")
        A("gravebreath", "Grave Breath", cast: 2.5, cd: 20, tgt: .pbae, radius: 10, [.lifetap(10, 5.5)], "")
        A("stormbreath", "Storm Breath", cast: 2.5, cd: 20, tgt: .pbae, radius: 10, [.dmg(14, 7.5)], "")
        A("buffet", "Wing Buffet", cast: 1.5, cd: 26, tgt: .pbae, radius: 7, spell: false, [.dmg(5, 2.5), st(.stun, 2.5)], "")
        A("dragonfear", "Dragon Roar", cast: 1.5, cd: 32, tgt: .pbae, radius: 10, [st(.fear, 6)], "")
        // The mud-lumps of the druid's first trial: whoever one reaches is held fast for as long as it is free to keep hold.
        // A stun breaks the hold (see .stun in Sim.swift), which is what the Dizzying Blast is for.
        A("mudgrip", "Sucking Mud", cd: 2, range: 2.2, spell: false, [st(.root, 4)], "")
        // The Choirmaster (Trials.swift): a song that hurts the whole hall.
        A("dirge", "The Lightless Dirge", cast: 2, cd: 12, tgt: .pbae, radius: 14, [.dmg(8, 4)], "")
        return l
    }
}

/// What a spell looks like in flight: its element if it has one, otherwise what it does.
public enum Hue { case fire, cold, magic, poison, disease, mind, bind, harm, mend, aid }

extension Ability {
    public var hue: Hue {
        if target.hostile {
            switch element {
            case .fire?: return .fire
            case .cold?: return .cold
            case .poison?: return .poison
            case .disease?: return .disease
            case .magic?, nil: break
            }
            let kinds = statusKinds
            if kinds.contains(where: { [.mez, .charm, .stun, .fear, .lull].contains($0) }) { return .mind }
            if effects.contains(where: { if case .charm = $0 { return true } else { return false } }) { return .mind }
            if kinds.contains(.root) || kinds.contains(.snare) { return .bind }
            return element == .magic ? .magic : .harm
        }
        let heals = effects.contains { e in
            switch e { case .heal, .healPct, .rez: return true; default: return false }
        }
        return heals ? .mend : .aid
    }
}
