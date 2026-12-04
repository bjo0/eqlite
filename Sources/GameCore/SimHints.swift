import Foundation

// The Lamplighters' field book. Before the guild goes anywhere, the people of Fordwatch who know
// the place write what they know in its margins, and the right page comes to mind when it matters:
// the first time you see two orcs at one fire, the first time a shaman starts to heal. Each note is
// in its writer's voice, is shown once per guild, and is kept in the journal afterwards.

public struct Hint: Identifiable {
    public enum When {
        case enter                 // walking in
        case camp(Int)             // this many idle monsters in view standing close enough to help each other
        case sees([String])        // one of these kinds of monster in view
        case fleeing               // something you are fighting has turned to run
        case crowd(Int)            // this many monsters on the party at once
        case kills(Int)
        case object                // near something that can be used
        case death                 // someone in the party has died
        case group(Int)            // this many kills, out of combat, with more than one of you along
        case leftBehind            // someone in the group got no experience for being too far below it
        case mending               // you have dealt something its whole health in damage and it is still nearly whole
        case held                  // a monster has hold of one of you: rooted where you stand by something that is on you
        case dry                   // one of you is down to a fifth of their mana with a named monster still up and after them
        case rootBroke             // a direct damage spell has just broken a root on a monster
        case losing                // a fight is going badly: the party is down to a third of its health, or one of several has fallen in it
    }
    public let id: String
    public let who: String         // npc id of the writer
    public let place: String       // scenario id, or the start of one ("tusk"), or "" for anywhere
    public let when: When
    public let has: [String]       // only if someone in the party has one of these abilities
    public let lacks: [String]     // only if nobody has any of these
    public let with: [ClassKind]   // only if one of these classes is along
    public let without: [ClassKind] // only if none of these is
    public let text: String
    init(_ id: String, _ who: String, _ place: String, _ when: When, has: [String] = [], lacks: [String] = [], with: [ClassKind] = [], without: [ClassKind] = [], _ text: String) {
        self.id = id; self.who = who; self.place = place; self.when = when; self.has = has; self.lacks = lacks; self.with = with; self.without = without; self.text = text
    }
}

extension Story {
    public static let hint: [String: Hint] = Dictionary(uniqueKeysWithValues: hints.map { ($0.id, $0) })

    public static let hints: [Hint] = [
        // Tuskhold: Edda's hill, Edda's hand.
        Hint("walk", "edda", "tusk1", .enter,
             "Right-click the ground to walk. T picks the nearest thing that wants you dead, A starts you swinging. Pick the one standing alone. There is always one standing alone, if you wait."),
        Hint("sit", "edda", "tusk", .kills(1),
             "Now sit down. Comma. You mend five times faster sitting than standing about looking pleased. But never sit with something awake nearby: they go for whoever is sitting first."),
        Hint("lull", "edda", "", .camp(2), has: ["lull"],
             "Two at one fire come as two. Lull the one you don't want: its world shrinks to arm's length and it won't follow its friend. Then pull the other. Cast it from as far back as you can, in case it doesn't take."),
        Hint("split", "edda", "", .camp(2), lacks: ["lull"],
             "Two at one fire, shoulder to shoulder, come as two, and you've nobody who can lull. Hit one and its friend follows, however far you lead it. So take both on ground you choose: back here, away from everything else, everyone on the weaker one first. A pair standing a few paces apart is another matter. Hit the near one from as far off as you can reach and keep backing away. The friend takes a breath to look up, and if the first is well gone by then, it shrugs and stays."),
        Hint("healer", "edda", "tusk", .sees(["oshm", "oshm2"]),
             "That one in the bone necklace is a shaman, and it will heal everything you do. Kill it first, or stagger it when its hands come up: a bash, a kick, a stun, anything that rattles it breaks the spell."),
        Hint("runner", "edda", "", .fleeing, 
             "They run when they're nearly done, and they run to their friends and bring them back. Snare it, root it, or drop it before it gets there. Don't chase it into a camp. That's how I did it."),
        Hint("crowd", "edda", "", .crowd(4), has: ["mez", "aemez", "root"],
             "Too many. Don't fight four. Put the spares to sleep or root them where they stand, and kill one. Nobody hits a sleeper: the first scratch wakes it. G calls everyone onto your target."),
        Hint("crowd2", "edda", "", .crowd(4), lacks: ["mez", "aemez", "root"],
             "Too many, and nobody here can hold one still. Everyone on the same target, G calls it, and the weakest first: every one that drops is one fewer hitting your healer."),
        Hint("camp", "edda", "tusk3", .enter,
             "Indoors. You can't see round a corner and neither can they, so use it. Find a dead end, press H to camp there, and bring them to you one room at a time. Never fight in a doorway you haven't cleared both sides of."),
        Hint("object", "maren", "", .object,
             "If it has a name over it, it can be used: click it, or press E beside it. And read everything, please. Whatever you read goes in the journal, J, and half of what's locked out there is locked with something somebody wrote down."),
        Hint("death", "edda", "", .death,
             "So that's dying. It isn't the end of anyone: whoever among you can raise the dead can stand them up where they fell, and failing that they wake at home, sore. It sets you back a step, no more: past your fifth level a death takes back a little of what you've learned, and if all of you fall, what you were carrying stays where you dropped it. What you keep is knowing how it went wrong. Nothing teaches like that. I'd know."),
        Hint("zoneline", "edda", "", .losing,
             "This one's lost, so stop trying to win it. The two white posts at the end of the passage you came in by are the zone line. Run for the zone line, Z, and everyone runs. Each of you that passes the posts is out and safe, and keeps what they carried. Whatever was chasing them turns on whoever is still inside. So nobody stays behind to be brave. Staying only counts when it buys somebody else the time to get out. Otherwise it's a thing you were taught to admire, and it costs everything and buys nothing."),
        // The druid's first trial: the narrator who briefed it, the first time a mud-lump has hold of you.
        Hint("mudgrip", "narrator", "dru3", .held, has: ["whirl"],
             "It has you. The mud will not let go while the lump is free to hold on, so walking is no use. Dizzying Blast: stun it, and the moment it lets go, step away."),
        // The same trial, the first time the mana is nearly gone and the Big Lump is not: the two ways out.
        Hint("lowmana", "narrator", "dru3", .dry,
             "The mana is nearly gone and the Big Lump is not. There are two ways on from here. A snared lump is slow, so run well ahead of it and sit down, Comma: sitting, the mana comes back five times faster. Stand before it reaches you, and do it again. Or run for the zone line, Z. Past the white posts nothing is lost, and you can walk back in with all your mana and try again."),
        Hint("rootbreak", "edda", "", .rootBroke,
             "That bolt just set it loose. Roots hold a thing until somebody burns it. Anyone else's direct damage spell breaks a root every time, and your own breaks your own root about one time in three. Blows don't, and slow damage doesn't: poison, a swarm, anything that lingers. So park it and leave it parked, or let whoever rooted it do the burning. And mind what a rooted thing is. It can't run, so it won't try. It fights to the last."),
        Hint("leftbehind", "edda", "", .leftBehind,
             "One of you learned nothing from that, and won't from the next. They're too far under the rest: the others do the work and the lesson goes clean over their head. Two thirds of the group's level is the least that keeps up. Take them somewhere gentler with company their own size. Or bring the strong ones as helpers, outside the group, and let the green one land the blows."),
        // Leading more than one: the controls that are easy to miss.
        Hint("drive", "edda", "", .group(1),
             "There's more than one of you now, and you can only be one at a time. Click a face at the top left and you are that one; the rest get on with what they know. R lets go of everyone, and then they all do."),
        Hint("engage", "edda", "", .group(2),
             "The others pile in the moment you start swinging. If you'd rather choose the moment, find Group attacks in the Controls corner and set it to only on your call. Then nobody moves until you pick a target and press G. F has them follow you again after a camp."),
        Hint("whole", "edda", "", .group(3), with: [.cleric, .druid, .shaman],
             "Look at what just happened. The one in front could stand there because somebody behind was mending them. The one behind had the breath to mend because the blows were landing on somebody else. Neither of them is the hero. It's one job with two people in it."),
        Hint("tactics", "edda", "", .group(4),
             "Right-click a face and you can say how much that one does unasked: everything they know, healing and helping only, or nothing but what you've told them. A healer who only heals has the breath for it when it counts."),
        Hint("auto", "edda", "", .group(6),
             "Right-click a spell on your bar to have it cast itself whenever it's ready, or never unless you press it. The Spells button holds everything that isn't on the bar, and any blessing in there can be kept up on whoever you name."),
        // Orlenne: the ferryman who has carried the bodies, and the priest whose order drowned it.
        Hint("three", "pell", "mire1", .enter, 
             "They come in threes down here, with a mystic in every three. More than one shield can hold. I've carried back plenty who thought otherwise. Whoever among you can still a mind, that's who decides how this goes."),
        Hint("arcanist", "ilse", "mire2", .sees(["arcanist"]),
             "The ones in pale blue are arcanists. They stand off and throw fire, and they are made of paper. Do not walk your whole party across a hall to reach one. Step out of its sight and let it come round the pillar to you."),
        Hint("undead", "ilse", "mire3", .sees(["skel", "ghoul", "shade", "bknight"]),
             "The dead do not tire and they do not run, so you will get no easy ending. But my order's prayers do to them what fire does to straw. A cleric's banishing is worth three swords here. Mind the shades: they put fear in people."),
        Hint("lord", "ilse", "mire3", .sees(["lord"]),
             "He calls back anyone who runs from him. So nobody runs. Stand, and keep the bone knights off your healer. If you lit his vigil he is the weaker for it, poor man."),
        // Emberdeep: the one who grew up in it.
        Hint("wander", "hesk", "ember1", .enter,
             "Long tunnels, and the beetles walk them. Before you pull anything, stand still and count to twenty and see what walks past. The pack you can see was never the problem. It's the brute who strolls in halfway through."),
        Hint("giant", "hesk", "ember2", .sees(["giant", "smelter"]), 
             "When a giant stamps, everyone near it falls over, healer included. So the healer stands well back. And slow it, if you've anyone who can: a slowed giant swings near half as often, and each swing it doesn't take is a week of your life."),
        Hint("wyrm", "maren", "ember3", .enter,
             "Ring the bells before anything else: without them its roar will scatter the lot of you. Its breath falls on everyone at once, so whoever heals must keep the great heals coming, one landing after another. And nobody stands in front of it who is not meant to."),
        // The Sundered Reach: three places the usual group is wrong for. Each writer says who to bring, and where to go if you have not.
        Hint("pack", "pell", "reach1", .enter, without: [.druid, .ranger],
             "You've no druid and no ranger, and this is the wrong wood to be without one. Touch one wolf and the whole pack is on you in the same breath, and there's no singing a beast to sleep or slowing its jaws. Go back and fetch a woodsman, or go and hunt frogs instead."),
        Hint("woodsman", "pell", "reach1", .enter, with: [.druid, .ranger],
             "A beast won't come for a druid or a ranger, not even when its packmate yelps. So your woodsman does the fetching here, and nobody else. One arrow, one wolf, walk it back. Anyone else throws the first stone and you get all four."),
        Hint("packcame", "pell", "reach1", .crowd(3), without: [.druid, .ranger],
             "That's the pack, all of it, and that's how it will come every time. Beasts don't stop to think the way orcs do. Only a druid or a ranger can lift one out of a pack without the rest following. Run for the road if you still can."),
        Hint("stone", "hesk", "reach2", .sees(["shard", "golem", "cutter", "hulk"]),
             "That's quarry stone that got up and walked. A sword takes a chip off it and the chip grows back. Fire, frost, rot, anything out of a spellbook goes in as deep as ever. It's slow on its feet and it can be rooted, so hold it still and burn it down in one go."),
        Hint("nocasters", "hesk", "reach2", .enter, without: [.wizard, .magician, .necromancer, .druid],
             "Who's doing the burning? I count nobody. Wizard, magician, necromancer, druid: you want two of those in here, and I'd take three. Steel won't do it. If they're not grown yet, take them down the Cinder Tunnels with a stronger friend walking beside as a helper."),
        Hint("glass", "maren", "reach3", .sees(["page", "duelist", "chanter", "warden"]),
             "Living glass. Whatever you cast at it slides off: it will not sleep, will not slow, will not be rooted, and a bolt does a fifth of its work. It heals over if you dawdle. What breaks it is plain force and plenty of it: fists, knives, arrows, and a second shield to hold the one you are not hitting."),
        Hint("nomelee", "maren", "reach3", .enter, without: [.monk, .rogue, .ranger],
             "I would not go further as you are. There is no one here who breaks things for a living. A monk, a rogue, a ranger: two of them at least, and a paladin or shadow knight to stand beside your shield. Your enchanter can stay home for once. If they are too green, the Giants' Forge will season them."),
        Hint("mending", "hesk", "", .mending,
             "Look at it. You've hit it for all it's worth and it's still whole. It mends faster than you're hurting it, and it'll do that all day. Either everyone hits it at once with the thing it can't shrug off, or you walk away now. The name under its health tells you which thing that is."),
    ]
}

extension Simulation {
    /// Turned off in the options for players who would rather find out the hard way.
    public static var hintsOn = true

    func partyHas(_ ids: [String]) -> Bool { characters.contains { c in ids.contains { c.abilities.contains($0) } } }

    /// Once a second: the first note whose moment has come, with a pause between notes so they do not pile up.
    /// A death calls it on the spot with `death` set, for the note about dying alone: the death may
    /// end the fight in the same step, and then the once-a-second check never comes round.
    func checkHints(death: Bool = false) {
        guard Simulation.hintsOn else { return }
        let seen = actors.filter { m in m.alive && isEnemyMob(m) && characters.contains { $0.alive && $0.pos.dist(m.pos) < 22 && map.sees($0.pos, m.pos) } }
        for h in Story.hints where !quests.has("hint." + h.id) && scenario.id.hasPrefix(h.place) {
            // The pause between notes holds back everything but a note about being held, which is no use late.
            // So does the note about dying, which is raised as the death happens.
            if death { guard case .death = h.when else { continue } }
            else if time < hintAt { switch h.when { case .held, .losing, .dry, .rootBroke: break; default: continue } }
            if !h.has.isEmpty && !partyHas(h.has) { continue }
            if !h.lacks.isEmpty && partyHas(h.lacks) { continue }
            let along = Set(characters.compactMap { $0.character?.cls })
            if !h.with.isEmpty && along.isDisjoint(with: h.with) { continue }
            if !along.isDisjoint(with: h.without) { continue }
            let now: Bool
            switch h.when {
            case .enter: now = time > 2
            case .camp(let n):
                now = !partyInCombat && seen.contains { m in
                    m.ai == .idle && seen.filter { $0.ai == .idle && $0.tmpl?.faction == m.tmpl?.faction && m.tmpl?.faction != "" && $0.pos.dist(m.pos) <= (m.tmpl?.assist ?? 5) }.count >= n
                }
            case .sees(let keys): now = seen.contains { keys.contains($0.tmpl?.key ?? "") }
            case .fleeing: now = engaged.contains { $0.ai == .fleeing }
            case .crowd(let n): now = engaged.count >= n
            case .kills(let n): now = kills >= n && !partyInCombat
            case .death: now = deaths > 0
            case .group(let n): now = kills >= n && !partyInCombat && characters.count > 1
            case .leftBehind: now = !leftBehind.isEmpty && !partyInCombat
            case .losing:
                let up = characters.filter { $0.alive }
                now = partyInCombat && !running && !up.isEmpty
                    && (up.reduce(0) { $0 + $1.hp } < 0.34 * up.reduce(0) { $0 + $1.effMaxHP } || (up.count < characters.count && fell.count > 0))
            case .dry:
                let after = engaged.filter { $0.alive && $0.named }
                now = !running && characters.contains { c in c.alive && c.maxMana > 0 && c.manaPct < 20 && after.contains { $0.hate[c.id] != nil } }
            case .rootBroke: now = rootBroken
            case .held: now = characters.contains { c in c.alive && c.effects.contains { e in e.kind == .root && (actor(e.src).map { isEnemyMob($0) && $0.alive } ?? false) } }
            case .mending: now = engaged.contains { ($0.tmpl?.mend ?? 0) > 0 && $0.hurt >= $0.maxHP && $0.hpPct > 60 }
            case .object: now = props.contains { p in p.kind != .door && characters.contains { $0.alive && $0.pos.dist(p.pos) < 7 && map.sees($0.pos, p.pos) } }
            }
            guard now else { continue }
            quests.set("hint." + h.id)
            hint = h.id
            hintAt = time + 25
            say(h.who == "narrator" ? h.text : "Field book, \(Story.npc[h.who]?.name ?? ""): \(h.text)")
            return
        }
    }
}
