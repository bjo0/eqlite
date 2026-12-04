import Foundation

/// What the recruit screen says about a class: its job in a group, where it shines, why you would
/// pick one, and what it costs you. Each class has one person who stands for it: a default name, a
/// line of character and a voice of their own (cast in Assets/Voice/cast.json under the name in
/// lower case). `pitch` is that person explaining the class in the first person, read aloud on the
/// autoplay tour.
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
    /// Who speaks for the class: the name a recruit is offered (it can be changed), and who they are.
    public let name: String, about: String
    /// Said aloud by them on the tour, and shown as the class's headline.
    public let pitch: String
    /// Short lines: what this class does better than the others.
    public let excels: [String]
    /// Why you might want one, in a few sentences.
    public let why: String
    /// The price of playing one.
    public let careful: String
    /// 1 to 5: alone in the first levels, in a full group, and how forgiving it is to play.
    public let solo: Int, group: Int, ease: Int

    /// The id their voice is cast under.
    public var speaker: String { name.lowercased() }
    /// Their recording of the pitch (see Story.lineID and scripts/voices.py).
    public var pitchLine: Spoken { Spoken(id: Story.lineID(speaker, pitch), speaker: speaker, name: name, text: pitch) }
}

extension ClassKind {
    public var guide: ClassGuide { ClassKind.guides[self]! }

    /// The classes in the order the recruit screen lists them: by role, then as in `allCases`.
    public static var byRole: [(ClassGuide.Role, [ClassKind])] {
        ClassGuide.Role.allCases.map { r in (r, allCases.filter { $0.guide.role == r }) }
    }

    /// The least "Alone, early on" a class may have to be offered as the guild's first adventurer,
    /// who fights by themselves until level 6.
    public static let firstSolo = 4

    /// The classes the recruit screen offers. For the first adventurer, only those that hold up
    /// alone; a role with none left is dropped.
    public static func offered(first: Bool) -> [(ClassGuide.Role, [ClassKind])] {
        guard first else { return byRole }
        return byRole.map { ($0.0, $0.1.filter { $0.guide.solo >= firstSolo }) }.filter { !$0.1.isEmpty }
    }

    static let guides: [ClassKind: ClassGuide] = [
        .warrior: ClassGuide(
            role: .tank,
            name: "Garrick", about: "Kept a town gate for eleven years. Says the hill is the same work with a worse view.",
            pitch: "I'm the wall. Everything on that hill hits me first, and that's how I like it: more hit points and heavier armor than anyone you'll hire. If something looks at your healer, I taunt it and it looks at me again. Stand behind me and you'll be fine.",
            excels: ["The most hit points and the best armor in the game", "Taunt, bash and Bulwark keep monsters on them", "Simple to play: no mana to manage"],
            why: "Every group needs someone to be hit, and nobody takes it like a warrior. If you like being the one the fight is built around, and want a character whose job is clear from the first swing, this is it. Pair one with a cleric and almost nothing gets through.",
            careful: "No magic at all: no heals, no snares, no escape. A warrior alone grinds slowly and depends on others to stay alive.",
            solo: 2, group: 5, ease: 5),
        .paladin: ClassGuide(
            role: .tank,
            name: "Thea", about: "Sworn young and has never once regretted it aloud. Polishes the armor herself.",
            pitch: "I took an oath to stand in front, and I keep it. Plate armor, and stuns that hold a monster's eyes on me. I carry a few of the cleric's prayers as well, and once in a long while I can Lay on Hands and pull someone back from the edge. I save that for when it matters.",
            excels: ["A tank that heals itself and others", "Stuns and taunt to hold attention", "Lay on Hands: a full heal on a long timer", "Bonus against the undead, and later, resurrection"],
            why: "A paladin is the safest way to start: tough enough to take hits, and able to patch itself up between them. It fills in as a second healer when the cleric is busy, and holds the line when the warrior falls.",
            careful: "Hits softer than a warrior and holds less mana than a real healer. Good at two jobs, the best at neither.",
            solo: 4, group: 4, ease: 4),
        .shadowKnight: ClassGuide(
            role: .tank,
            name: "Corvane", about: "A knight who read the wrong books and found they worked. Does not apologise for it.",
            pitch: "I hold the line the same as any knight. I just learned it from the wrong books. My spells heal me as they hurt you. I can send a monster running in fear, a skeleton walks at my side, and I have Harm Touch: one enormous blow, on a very long timer. Don't ask me to waste it.",
            excels: ["Life taps: damage that heals the knight", "Fear and snare to control a runner", "A skeleton pet, and later feign death", "Harm Touch ends a fight early"],
            why: "If you want to tank but also want to hit back hard, the shadow knight is your knight. It keeps itself alive by draining its enemies, which makes it one of the best at holding out alone, and feign death gives it a way out a warrior never has.",
            careful: "Its healing only comes from hurting something, and its spells cost mana it does not have much of. Fear can send a monster running into more trouble.",
            solo: 4, group: 4, ease: 3),
        .cleric: ClassGuide(
            role: .healer,
            name: "Wynne", about: "Has buried enough adventurers to be brisk about keeping the rest alive.",
            pitch: "I'm the reason everyone walks home. Nobody heals better. A quick mend when it's small, and when it's bad, Complete Restoration: ten seconds of prayer and whoever I'm praying over is whole again. Keep the monsters off me for those ten seconds. That's all I ask.",
            excels: ["The strongest heals in the game, and group heals", "Resurrection brings the fallen back", "Plate armor: hard to kill for a healer", "Stuns, and extra damage against the undead"],
            why: "If you want to be the one everyone depends on, play a cleric. No group of six is complete without one, and a good cleric makes a hard dungeon possible. Plate armor and a shield mean a cleric survives mistakes that would kill other casters.",
            careful: "Slow to kill anything alone. A cleric's job is keeping others alive, so early levels go faster with a fighter beside them.",
            solo: 2, group: 5, ease: 3),
        .druid: ClassGuide(
            role: .healer,
            name: "Rowan", about: "Came down out of the woods for the company. Sees no shame in running away.",
            pitch: "I do a bit of everything, and mostly from a distance. Snares and roots to hold a thing still, a swarm of stinging insects to wear it down, and a decent heal when somebody needs one. And when it's time to leave, I can make us all run faster, or just get us out. No shame in leaving.",
            excels: ["Kites well: snare, then damage while it crawls", "Good heals and regeneration", "Run speed, thorns and skin for the whole group", "Evacuation: everyone out when it goes wrong", "Animals ignore druids, and can be charmed"],
            why: "A druid can do a little of everything and is one of the best at surviving on its own. Snare a monster, back away and let it burn. In a group a druid is a second healer, a buffer, and the escape plan, all at once.",
            careful: "Leather armor and few hit points: if something reaches a druid, it hurts. Kiting takes attention.",
            solo: 4, group: 4, ease: 3),
        .shaman: ClassGuide(
            role: .healer,
            name: "Uthek", about: "Speaks slowly and expects the fight to do the same. Usually it does.",
            pitch: "My people say a slow monster is a small monster. I slow them, and they hit you half as often. That is worth more than any heal, though I have heals too. Poisons for them, the spirits' strength for you. Be patient. The fight comes to us.",
            excels: ["Slow: the single strongest spell against a hard monster", "Heals, regeneration and a stack of buffs", "Cannibalize: trades its own health for mana", "Poisons and damage over time"],
            why: "Fights that look impossible become routine once a shaman slows the monster. Pick one if you like quietly making the whole group stronger. A shaman also solos better than a cleric, with poisons ticking and a slowed monster barely scratching it.",
            careful: "Its heals are good, not great, and the buffs take time to keep up. The real value is easy to overlook until you play without one.",
            solo: 3, group: 5, ease: 3),
        .monk: ClassGuide(
            role: .melee,
            name: "Sable", about: "Owns one robe and no weapons. Very good at lying still.",
            pitch: "No sword. No armor worth the name. Fists, and up close nobody hits harder. And one other thing: I can Feign Death. I drop, the camp loses interest and wanders home, and the one I wanted stays. One at a time. That's how a camp gets split.",
            excels: ["The best melee damage in the game", "Feign Death: the group's puller", "Mend heals the monk with no mana", "Good armor class for leather"],
            why: "A monk is for the player who wants to hit hard and keep the group out of trouble. Pull a camp, feign death, and stand up when only one monster is still coming: that is how a group fights a room one at a time instead of all at once.",
            careful: "Leather armor, so a monk cannot tank for long. Pulling well takes practice, and a bad pull brings the whole room.",
            solo: 3, group: 5, ease: 2),
        .rogue: ClassGuide(
            role: .melee,
            name: "Fitch", about: "Cheerful, husky, and never where you last saw him. Counts the exits first.",
            pitch: "Never fight fair, friend. Put me behind a monster with something sharp, and what I do to its back is frankly rude. Enormous damage. And with Hide and Sneak, I walk past anything, unseen. Just keep it facing somebody else. Ideally somebody in plate.",
            excels: ["Backstab: huge damage from behind", "Evade sheds hatred when a monster turns", "Hide and Sneak: walk past monsters unseen", "Pick pockets, disarm, poisons on the blade"],
            why: "If you want the biggest numbers in a group fight, and like getting the angle right, play a rogue. Stealth also means scouting a dungeon, finding a lost friend's body, or slipping past a fight entirely.",
            careful: "A rogue needs someone else to hold the monster's attention. Alone, from the front, it is just a fighter in chain mail.",
            solo: 2, group: 5, ease: 3),
        .ranger: ClassGuide(
            role: .melee,
            name: "Bryn", about: "Raised in the woods above the ford. Modest about it, and right to be.",
            pitch: "I grew up in the woods, so I do a little of everything out there. A bow, a blade, and a bit of druid magic: a snare, a root, a small heal. The animals leave me alone unless I start it. I'm not the best at any one thing. I'm useful at all of them.",
            excels: ["Strong melee and archery", "Snare and root for runners and kiting", "A small heal and thorns", "Can tank in a pinch", "Animals ignore rangers"],
            why: "The ranger is the generalist fighter. It does good damage close or far, can hold a monster for a while, snares anything that runs, and keeps itself alive alone. A good first character if you are not sure what you want yet.",
            careful: "Chain armor and few spells: a ranger does a lot but masters nothing, and later fights ask for masters.",
            solo: 4, group: 3, ease: 4),
        .bard: ClassGuide(
            role: .control,
            name: "Lark", about: "Has not stopped humming since she arrived. Knows everyone's business already.",
            pitch: "I sing, and it costs me nothing! No mana at all. The trouble is a song fades in seconds, so I'm always weaving three or four at once. Haste, healing, mana, speed, a lullaby to put something to sleep, a snare to slow it. Jack of all trades. You'll miss me when I'm not there.",
            excels: ["Songs with no mana cost", "Haste, regeneration and mana for the whole group", "Run speed for everyone", "Lullabies and snares for control", "Plate armor and a shield"],
            why: "A bard makes every other member of the group better, all the time, for free. Choose one if you like keeping many plates spinning, or if your group is missing a piece: a bard can cover for a lot.",
            careful: "Its own damage is modest, and the songs only work while you keep weaving them. The busiest class to play well.",
            solo: 3, group: 4, ease: 2),
        .enchanter: ClassGuide(
            role: .control,
            name: "Lucan", about: "Courteous, unhurried, and a little too pleased when things go wrong.",
            pitch: "Nobody needs to fight five at once. I mesmerize the extras, and they simply stand there, until somebody hits them. So don't hit them. I can also charm a monster and have it fight for us as my pet. Right up until it stops being my pet. That part is exciting.",
            excels: ["Mesmerize: three monsters becomes one", "Charm: borrow the strongest monster in the room", "Slow, haste and mana regeneration for the group", "Stuns, lull and runes to stay alive"],
            why: "When a room is too big to fight, an enchanter makes it small. No class does more to turn a wipe into a win. Choose one if you like being the brains of the group, and charm makes it surprisingly strong alone.",
            careful: "Cloth armor and the fewest hit points. One missed mesmerize and everything comes for the enchanter.",
            solo: 3, group: 5, ease: 1),
        .wizard: ClassGuide(
            role: .caster,
            name: "Aldous", about: "The best at one thing and aware of it. Blames the plan.",
            pitch: "I do one thing, and I do it better than anyone alive. I make things explode. The largest spells there are, on one monster or on a whole crowd of them. I have a stun, a root, and, for when your plan fails, an evacuation. It is usually your plan.",
            excels: ["The biggest single hits", "Area damage for crowds", "Root and stun to buy time", "Evacuation for the whole group"],
            why: "Play a wizard if you want monsters to simply stop existing. Nothing ends a fight faster, and the area spells clear rooms the rest of the group could not. Evacuation also makes a wizard welcome in any dangerous place.",
            careful: "Runs out of mana fast, and dies even faster if it pulls a monster's attention before the tank has it.",
            solo: 2, group: 4, ease: 3),
        .magician: ClassGuide(
            role: .caster,
            name: "Emmet", about: "Talks to his elemental more than to people. It is the better listener.",
            pitch: "Have you met my elemental? I summon it, it's sturdy, and honestly it does half the work. I do the rest: bolts of fire, a shield that burns whatever hits it, and haste to make the pet faster. Two of us for the price of one!",
            excels: ["An elemental pet that tanks for you", "Steady fire damage", "Damage shields for the tank", "Heals and hastes its pet"],
            why: "The magician is the easiest caster to start alone: the elemental holds the monster while you burn it. In a group the pet adds another body, and a damage shield on the tank makes every hit it takes hurt the attacker.",
            careful: "Cloth armor and few hit points. Lose the pet and a magician is in trouble until it can summon another.",
            solo: 5, group: 3, ease: 5),
        .necromancer: ClassGuide(
            role: .caster,
            name: "Silas", about: "Gentle, patient and perfectly polite. People step back anyway.",
            pitch: "I'm in no hurry. A disease, a poison, a little fire in the blood, all at once, and I take some of its life for myself while we wait. Fear and snares keep it away from me. A skeleton does the fetching. And if it all goes wrong, I simply feign death. Nothing dies quite like I do.",
            excels: ["Damage over time that stacks", "Life taps keep it alive", "A skeleton pet to tank", "Fear and snare to kite anything", "Feign death to escape"],
            why: "Few classes solo like a necromancer: set the skeleton on a monster, stack the rot, and drain back what it costs. In a group it adds steady damage that does not draw attention the way a wizard's does.",
            careful: "Slow to kill and fragile in cloth. A necromancer wins long fights, not short ones.",
            solo: 5, group: 3, ease: 3),
    ]
}
