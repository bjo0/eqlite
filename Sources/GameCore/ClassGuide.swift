import Foundation

/// What the recruit screen says about a class: its job in a group, where it shines, why you would
/// pick one, and what it costs you. `pitch` is read aloud on the autoplay tour.
public struct ClassGuide {
    public enum Role: String, CaseIterable {
        case tank = "Tank", healer = "Healer", melee = "Melee damage", caster = "Spell damage", control = "Control & support"
        public var blurb: String {
            switch self {
            case .tank: return "Holds the monsters' attention and takes the hits."
            case .healer: return "Keeps everyone else standing."
            case .melee: return "Kills things up close."
            case .caster: return "Kills things from a distance, with mana."
            case .control: return "Decides which fights happen, and how fast."
            }
        }
    }

    public let role: Role
    /// Said aloud on the tour, and shown as the class's headline.
    public let pitch: String
    /// Short lines: what this class does better than the others.
    public let excels: [String]
    /// Why you might want one, in a few sentences.
    public let why: String
    /// The price of playing one.
    public let careful: String
    /// 1 to 5: alone in the first levels, in a full group, and how forgiving it is to play.
    public let solo: Int, group: Int, ease: Int

    /// The narrator's recording of the pitch (see Story.lineID and scripts/voices.py).
    public var pitchLine: Spoken { Spoken(id: Story.lineID("narrator", pitch), speaker: "narrator", name: "", text: pitch) }
}

extension ClassKind {
    public var guide: ClassGuide { ClassKind.guides[self]! }

    /// The classes in the order the recruit screen lists them: by role, then as in `allCases`.
    public static var byRole: [(ClassGuide.Role, [ClassKind])] {
        ClassGuide.Role.allCases.map { r in (r, allCases.filter { $0.guide.role == r }) }
    }

    static let guides: [ClassKind: ClassGuide] = [
        .warrior: ClassGuide(
            role: .tank,
            pitch: "The warrior is the wall the rest of the group stands behind. More hit points and better armor than anyone, and a taunt that drags a monster's eyes back where they belong.",
            excels: ["The most hit points and the best armor in the game", "Taunt, bash and Bulwark keep monsters on them", "Simple to play: no mana to manage"],
            why: "Every group needs someone to be hit, and nobody takes it like a warrior. If you like being the one the fight is built around, and want a character whose job is clear from the first swing, this is it. Pair one with a cleric and almost nothing gets through.",
            careful: "No magic at all: no heals, no snares, no escape. A warrior alone grinds slowly and depends on others to stay alive.",
            solo: 2, group: 5, ease: 5),
        .paladin: ClassGuide(
            role: .tank,
            pitch: "The paladin is a holy knight: a tank who can heal. Plate armor, stuns to hold a monster's attention, a few cleric spells, and Lay on Hands to save a life when it matters.",
            excels: ["A tank that heals itself and others", "Stuns and taunt to hold attention", "Lay on Hands: a full heal on a long timer", "Bonus against the undead, and later, resurrection"],
            why: "A paladin is the safest way to start: tough enough to take hits, and able to patch itself up between them. It fills in as a second healer when the cleric is busy, and holds the line when the warrior falls.",
            careful: "Hits softer than a warrior and holds less mana than a real healer. Good at two jobs, the best at neither.",
            solo: 4, group: 4, ease: 4),
        .shadowKnight: ClassGuide(
            role: .tank,
            pitch: "The shadow knight is a tank with a necromancer's tricks. Life taps that heal as they hurt, fear, a skeleton at its side, and Harm Touch: one enormous blow on a very long timer.",
            excels: ["Life taps: damage that heals the knight", "Fear and snare to control a runner", "A skeleton pet, and later feign death", "Harm Touch ends a fight early"],
            why: "If you want to tank but also want to hit back hard, the shadow knight is your knight. It keeps itself alive by draining its enemies, which makes it one of the best at holding out alone, and feign death gives it a way out a warrior never has.",
            careful: "Its healing only comes from hurting something, and its spells cost mana it does not have much of. Fear can send a monster running into more trouble.",
            solo: 4, group: 4, ease: 3),
        .cleric: ClassGuide(
            role: .healer,
            pitch: "The cleric is the best healer there is. From a quick mend to Complete Restoration, which refills anyone after ten seconds of prayer, a cleric decides whether the group lives.",
            excels: ["The strongest heals in the game, and group heals", "Resurrection brings the fallen back", "Plate armor: hard to kill for a healer", "Stuns, and extra damage against the undead"],
            why: "If you want to be the one everyone depends on, play a cleric. No group of six is complete without one, and a good cleric makes a hard dungeon possible. Plate armor and a shield mean a cleric survives mistakes that would kill other casters.",
            careful: "Slow to kill anything alone. A cleric's job is keeping others alive, so early levels go faster with a fighter beside them.",
            solo: 2, group: 5, ease: 3),
        .druid: ClassGuide(
            role: .healer,
            pitch: "The druid is nature's priest. Snares, roots and burning swarms wear a monster down from a distance, decent heals keep the group going, and run speed and evacuation get everyone home.",
            excels: ["Kites well: snare, then damage while it crawls", "Good heals and regeneration", "Run speed, thorns and skin for the whole group", "Evacuation: everyone out when it goes wrong", "Animals ignore druids, and can be charmed"],
            why: "A druid can do a little of everything and is one of the best at surviving on its own. Snare a monster, back away and let it burn. In a group a druid is a second healer, a buffer, and the escape plan, all at once.",
            careful: "Leather armor and few hit points: if something reaches a druid, it hurts. Kiting takes attention.",
            solo: 4, group: 4, ease: 3),
        .shaman: ClassGuide(
            role: .healer,
            pitch: "The shaman is the tribal priest whose slow is worth more than any heal. A slowed monster hits half as often, and a shaman's poisons, buffs and heals do the rest.",
            excels: ["Slow: the single strongest spell against a hard monster", "Heals, regeneration and a stack of buffs", "Cannibalize: trades its own health for mana", "Poisons and damage over time"],
            why: "Fights that look impossible become routine once a shaman slows the monster. Pick one if you like quietly making the whole group stronger. A shaman also solos better than a cleric, with poisons ticking and a slowed monster barely scratching it.",
            careful: "Its heals are good, not great, and the buffs take time to keep up. The real value is easy to overlook until you play without one.",
            solo: 3, group: 5, ease: 3),
        .monk: ClassGuide(
            role: .melee,
            pitch: "The monk fights with bare fists and hits harder than anyone up close. Feign Death lets a monk drop to the floor and split a camp of monsters, one at a time.",
            excels: ["The best melee damage in the game", "Feign Death: the group's puller", "Mend heals the monk with no mana", "Good armor class for leather"],
            why: "A monk is for the player who wants to hit hard and keep the group out of trouble. Pull a camp, feign death, and stand up when only one monster is still coming: that is how a group fights a room one at a time instead of all at once.",
            careful: "Leather armor, so a monk cannot tank for long. Pulling well takes practice, and a bad pull brings the whole room.",
            solo: 3, group: 5, ease: 2),
        .rogue: ClassGuide(
            role: .melee,
            pitch: "The rogue strikes from behind. A piercing weapon in a monster's back does enormous damage, and Hide with Sneak takes a rogue past anything unseen.",
            excels: ["Backstab: huge damage from behind", "Evade sheds hatred when a monster turns", "Hide and Sneak: walk past monsters unseen", "Pick pockets, disarm, poisons on the blade"],
            why: "If you want the biggest numbers in a group fight, and like getting the angle right, play a rogue. Stealth also means scouting a dungeon, finding a lost friend's body, or slipping past a fight entirely.",
            careful: "A rogue needs someone else to hold the monster's attention. Alone, from the front, it is just a fighter in chain mail.",
            solo: 2, group: 5, ease: 3),
        .ranger: ClassGuide(
            role: .melee,
            pitch: "The ranger is a woodland fighter with a bow, a blade and a little druid magic: snare, root, a small heal. Animals leave rangers alone unless they start it.",
            excels: ["Strong melee and archery", "Snare and root for runners and kiting", "A small heal and thorns", "Can tank in a pinch", "Animals ignore rangers"],
            why: "The ranger is the generalist fighter. It does good damage close or far, can hold a monster for a while, snares anything that runs, and keeps itself alive alone. A good first character if you are not sure what you want yet.",
            careful: "Chain armor and few spells: a ranger does a lot but masters nothing, and later fights ask for masters.",
            solo: 4, group: 3, ease: 4),
        .bard: ClassGuide(
            role: .control,
            pitch: "The bard is a jack of all trades. Songs cost no mana but fade in seconds, so a bard is always weaving several at once: haste, regeneration, mana, speed, lullabies and snares.",
            excels: ["Songs with no mana cost", "Haste, regeneration and mana for the whole group", "Run speed for everyone", "Lullabies and snares for control", "Plate armor and a shield"],
            why: "A bard makes every other member of the group better, all the time, for free. Choose one if you like keeping many plates spinning, or if your group is missing a piece: a bard can cover for a lot.",
            careful: "Its own damage is modest, and the songs only work while you keep weaving them. The busiest class to play well.",
            solo: 3, group: 4, ease: 2),
        .enchanter: ClassGuide(
            role: .control,
            pitch: "The enchanter is crowd control. Mesmerize takes extra monsters out of the fight until someone hits them, and charm makes any monster your pet, until it isn't.",
            excels: ["Mesmerize: three monsters becomes one", "Charm: borrow the strongest monster in the room", "Slow, haste and mana regeneration for the group", "Stuns, lull and runes to stay alive"],
            why: "When a room is too big to fight, an enchanter makes it small. No class does more to turn a wipe into a win. Choose one if you like being the brains of the group, and charm makes it surprisingly strong alone.",
            careful: "Cloth armor and the fewest hit points. One missed mesmerize and everything comes for the enchanter.",
            solo: 3, group: 5, ease: 1),
        .wizard: ClassGuide(
            role: .caster,
            pitch: "The wizard is pure burst damage. The biggest nukes in the game, spells that hit a whole crowd, a stun, root, and evacuation when it all goes wrong.",
            excels: ["The biggest single hits", "Area damage for crowds", "Root and stun to buy time", "Evacuation for the whole group"],
            why: "Play a wizard if you want monsters to simply stop existing. Nothing ends a fight faster, and the area spells clear rooms the rest of the group could not. Evacuation also makes a wizard welcome in any dangerous place.",
            careful: "Runs out of mana fast, and dies even faster if it pulls a monster's attention before the tank has it.",
            solo: 2, group: 4, ease: 3),
        .magician: ClassGuide(
            role: .caster,
            pitch: "The magician summons a sturdy elemental that does half the work. Fire bolts, damage shields and pet haste do the rest.",
            excels: ["An elemental pet that tanks for you", "Steady fire damage", "Damage shields for the tank", "Heals and hastes its pet"],
            why: "The magician is the easiest caster to start alone: the elemental holds the monster while you burn it. In a group the pet adds another body, and a damage shield on the tank makes every hit it takes hurt the attacker.",
            careful: "Cloth armor and few hit points. Lose the pet and a magician is in trouble until it can summon another.",
            solo: 5, group: 3, ease: 5),
        .necromancer: ClassGuide(
            role: .caster,
            pitch: "The necromancer is the master of slow death. Stacked damage over time, drained life, fear, snares, a skeleton servant, and feign death when it all goes wrong.",
            excels: ["Damage over time that stacks", "Life taps keep it alive", "A skeleton pet to tank", "Fear and snare to kite anything", "Feign death to escape"],
            why: "Few classes solo like a necromancer: set the skeleton on a monster, stack the rot, and drain back what it costs. In a group it adds steady damage that does not draw attention the way a wizard's does.",
            careful: "Slow to kill and fragile in cloth. A necromancer wins long fights, not short ones.",
            solo: 5, group: 3, ease: 3),
    ]
}
