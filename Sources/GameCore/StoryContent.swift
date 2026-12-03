import Foundation

// The world: Fordwatch, the drowned city of Orlenne downstream of it, and the bargain under the
// mountain that the city was built on. See docs/world.md for the whole of it in one place.

private typealias T = Topic
private func Q(_ id: String, _ name: String, _ giver: String, _ level: Int, xp: Double, items: [String] = [], _ stages: [QuestStage], closing: String) -> Quest {
    Quest(id: id, name: name, giver: giver, level: level, stages: stages, closing: closing, xp: xp, items: items)
}
private typealias S = QuestStage
private typealias O = Objective
private let yes = "We'll take it."

extension Story {
    // MARK: Quests

    static let coreQuests: [Quest] = [
        Q("first_pull", "One at a Time", "edda", 1, xp: 0.6, items: ["q.buckler"], [
            S("Edda Rourke wants proof I can bring orcs to me singly before she puts the guild's name to anything I do.",
              [O("Orc Pawns slain on the Lower Slope", .kill(["pawn"]), 5, in: "tusk1"), O("Report to Edda Rourke", .talk("edda"))]),
        ], closing: "Five pawns, one at a time. Edda counted them off on her fingers as if she were counting something else."),
        Q("strongbox", "The Scout's Strongbox", "edda", 2, xp: 0.8, [
            S("Scout Rukk keeps a strongbox by his fire, and the grunts camped below him hold the key. Edda wants whatever orders are in it.",
              [O("Find the strongbox key on the grunts and pawns", .collect("boxkey"), 1, in: "tusk1"),
               O("Take the orders from Rukk's strongbox", .collect("orders"), 1, in: "tusk1"), O("Bring the orders to Edda Rourke", .talk("edda"))]),
            S("The orders are in no hand Edda knows, under a seal she does not like. Maren Quill at the archive reads everything.",
              [O("Show the orders to Maren Quill", .talk("maren"))]),
        ], closing: "The orcs are digging up the old boundary stones of Orlenne, and someone is paying them in forge-steel to do it."),
        Q("cairn", "Names on the Hill", "edda", 4, xp: 0.7, items: ["q.boots"], [
            S("There is a cairn on Trainer's Hill that Edda has not seen in twenty years. She wants to know it still stands. She did not say why.",
              [O("Find the cairn on Trainer's Hill and read it", .flag("used.tusk2.cairn"), 1, in: "tusk2"), O("Tell Edda Rourke", .talk("edda"))]),
        ], closing: "Three names, and a line underneath in her own hand. She gave me her boots. She says she has no more running to do."),
        Q("ledger", "A Bad Winter", "tam", 3, xp: 0.8, [
            S("Two winters ago Tam Berrow sold the orcs grain, and they kept count on notched sticks. He wants the sticks before anyone else in Fordwatch learns to read them.",
              [O("Tally sticks taken from the legionnaires", .collect("tally"), 4, in: "tusk2"), O("Decide who should have them", .talk("tam"))]),
        ], closing: "The tally sticks are out of orc hands. What Fordwatch does with a man who fed its enemies to feed itself is Fordwatch's business now."),
        Q("jory", "The Missing Hand", "pell", 4, xp: 0.9, [
            S("Pell's grandson Jory went up to look at the orc drills and did not come down. The Taskmaster keeps a stockade behind his camp.",
              [O("Open the stockade cage on Trainer's Hill", .flag("solved.tusk2.pegs"), 1, in: "tusk2"), O("Speak to Jory", .flag("met.jory"), 1, in: "tusk2")]),
            S("Jory is out and running for the ford. His grandfather will want to hear it from someone who saw him whole.",
              [O("Tell Pell", .talk("pell"))]),
        ], closing: "Jory saw small red-handed folk hauling the old marker stones away on sledges, and paying the orcs in steel."),
        Q("vault", "The Warlord's Pay", "maren", 6, xp: 1.0, [
            S("If Krag is being paid, the pay is somewhere in his hall. Maren wants a piece of it: metal remembers who made it.",
              [O("Open the vault in the Warlord's Hall", .flag("solved.tusk3.banners"), 1, in: "tusk3"),
               O("Take a piece of the warlord's pay", .collect("ingot"), 1, in: "tusk3"), O("Bring it to Maren Quill", .talk("maren"))]),
        ], closing: "The ingot carries a flame coiled in a chain: the mark of the Ember Compact, which has not been struck on anything in three hundred years."),
        Q("warlord", "Break the Hold", "edda", 8, xp: 1.0, [
            S("The stones are gone and Krag has been paid. Edda says a paid orc with nothing left to dig will find other work, and it will be the farms.",
              [O("Slay Warlord Krag", .kill(["krag"]), 1, in: "tusk3"), O("Report to Edda Rourke", .talk("edda"))]),
        ], closing: "Tuskhold is quiet. Edda wrote it in the ledger in one line, as she writes everything."),
        Q("offices", "What the Frogs Keep", "ilse", 8, xp: 1.0, [
            S("Sister Ilse swears the frogfolk in the ruins are singing the tide offices of her own order. The offices were cut into the walls of the Upper Causeways once.",
              [O("Read the Office of Ebb", .flag("used.mire1.ebb"), 1, in: "mire1"), O("Read the Office of Flood", .flag("used.mire1.flood"), 1, in: "mire1"),
               O("Read the Office of Slack", .flag("used.mire1.slack"), 1, in: "mire1")]),
            S("Four tide stones stand in the central hall. Sung in their right order they once opened the cistern behind it.",
              [O("Set the tide stones in order", .flag("solved.mire1.dial"), 1, in: "mire1"), O("Speak to whoever keeps the cistern", .flag("met.oolu"), 1, in: "mire1")]),
            S("A frog mystic called Oolu keeps the cistern, and keeps the offices better than Ilse's order ever did. She should know.",
              [O("Tell Sister Ilse", .talk("ilse"))]),
        ], closing: "The frogfolk hold the water down on the dead. A priest of Ilse's order taught them how, at the end, when there was no one else left to teach."),
        Q("charms", "The Ferryman's Due", "pell", 8, xp: 0.6, items: ["q.charm"], [
            S("Pell hangs reed charms on the ferry rail for the drowned of Orlenne. The frogfolk make the only ones the river respects.",
              [O("Reed charms taken from the Mirefang", .collect("reedcharm"), 5, in: "mire1"), O("Bring them to Pell", .talk("pell"))]),
        ], closing: "Five charms on the rail. Pell says the crossing is quieter. Pell says a great many things."),
        Q("seal", "The Regent's Seal", "maren", 11, xp: 1.0, [
            S("The Regent of Orlenne held court in the great hall, and kept his seal in the petitioners' vault off it. Maren says the floor itself was the lock.",
              [O("Open the petitioners' vault in the Drowned Court", .flag("solved.mire2.plates"), 1, in: "mire2"),
               O("Take the Regent's seal", .collect("seal"), 1, in: "mire2"), O("Bring it to Maren Quill", .talk("maren"))]),
        ], closing: "The seal is the Regent's own. With it was a leaf of the Ember Compact, five clauses long. I have it by heart now."),
        Q("restless", "A Marrane Lives", "maren", 14, xp: 1.2, items: ["q.sealring"], [
            S("Regent Halvard Marrane did not die with his city. Maren has given me the words that open his oratory, and asked me to see what he left there before I see him.",
              [O("Light the vigil in the Regent's oratory", .flag("solved.mire3.candles"), 1, in: "mire3"),
               O("Read what the Regent left", .flag("used.mire3.confession"), 1, in: "mire3")]),
            S("He chose this. The court did not. Maren asks that it be ended.",
              [O("Slay the Ghoul Lord", .kill(["lord"]), 1, in: "mire3")]),
            S("It is done. The ground shook as he fell, and it was not the hall settling.",
              [O("Return to Maren Quill", .talk("maren"))]),
        ], closing: "The last Marrane to reign in Orlenne is dead, and so the Compact is ended, and the thing it bound is waking. Maren knew the clause. She had decided it was a figure of speech."),
        Q("singing", "The Singing", "hesk", 18, xp: 1.0, [
            S("The goblins of Emberdeep hear the wyrm dreaming and call it song. Their witchdoctors knot what they hear into fetishes, and sing the old bargain backwards at a shrine in the tunnels.",
              [O("Song-fetishes taken from the witchdoctors and flamecallers", .collect("fetish"), 4, in: "ember1"),
               O("Silence the shrine of the five idols", .flag("solved.ember1.idols"), 1, in: "ember1"), O("Return to Hesk", .talk("hesk"))]),
        ], closing: "Hesk went through the fetishes one at a time. He kept the last. He knew the knotwork."),
        Q("jailer", "The Jailer's Shift", "hesk", 22, xp: 1.0, [
            S("The giants are not the wyrm's servants. They are its warders, and their forge is the lock: four crucibles drawing off its fire. Half are cold.",
              [O("Read the Forgemaster's shift-slate", .flag("used.ember2.slate"), 1, in: "ember2"),
               O("Bring all four crucibles to heat", .flag("solved.ember2.crucibles"), 1, in: "ember2"), O("Return to Hesk", .talk("hesk"))]),
        ], closing: "The forge draws again. It will not hold the wyrm, but it will take the edge off it. Brann had stood that shift three hundred years with no relief."),
        Q("lastclause", "The Last Clause", "maren", 28, xp: 1.5, items: ["q.bell", "q.mantle"], [
            S("The Compact's last clause lets the debtor call the debt. Three bells hang in the antechamber of the Roost. Rung rightly, the wyrm must answer to its name instead of its nature.",
              [O("Ring the tithe bells in the Wyrm's Roost", .flag("solved.ember3.bells"), 1, in: "ember3")]),
            S("The debt is called. Now it must be collected.", [O("Slay Vaskyr the Ember Wyrm", .kill(["vaskyr"]), 1, in: "ember3")]),
            S("Vaskyr is dead under its own mountain.", [O("Return to Maren Quill", .talk("maren"))]),
        ], closing: "Three hundred years of bargain, and it ended as debts do: someone paid. Maren has put her own name on the archive door."),
    ]

    static let coreItems: [QuestItem] = [
        QuestItem(id: "boxkey", name: "an iron strongbox key", blurb: "Greasy, on a thong of wolf gut.", from: ["grunt", "pawn"], chance: 0.35),
        QuestItem(id: "orders", name: "Sealed Orders", blurb: "Bark-paper under a seal of red wax: a flame coiled in a chain.", from: [], chance: 0),
        QuestItem(id: "tally", name: "a notched tally stick", blurb: "One notch a sack. There are a great many notches.", from: ["legion", "cent"], chance: 0.45),
        QuestItem(id: "ingot", name: "a stamped forge-steel ingot", blurb: "Too fine for orc work, and still faintly warm.", from: [], chance: 0),
        QuestItem(id: "reedcharm", name: "a Mirefang reed charm", blurb: "Plaited wet and dried hard. It smells of low tide.", from: ["forager", "fwar", "sentinel"], chance: 0.45),
        QuestItem(id: "seal", name: "the Regent's Seal", blurb: "A river over a flame. The river is on top.", from: [], chance: 0),
        QuestItem(id: "fetish", name: "a song-fetish", blurb: "Knotted cord and cinder. Held to the ear, it very nearly hums.", from: ["witch", "flame"], chance: 0.4),
    ]

    /// Deeds that follow the guild into a zone: (flag, scenario, what it does on the way in).
    static let coreBoons: [(String, String, [Act])] = [
        ("solved.mire3.candles", "mire3", [.weaken("lord", 0.15), .say("The vigil you lit still burns. The Ghoul Lord is the weaker for being remembered.")]),
        ("solved.ember2.crucibles", "ember3", [.weaken("vaskyr", 0.10), .say("Far below, the giants' forge is drawing. Vaskyr's fire runs thinner for it.")]),
    ]

    // MARK: Things to read

    // `by` names who reads each paragraph aloud: the narrator for what the thing looks like, the
    // writer for the words. The writers who are nobody you can talk to: `orlenne` is the old
    // court's own voice (its stones, plaques, liturgy and the Compact), `krag` the warlord, `orc`
    // his taskmaster, `skrit` the goblin king, `goblin` a wyrm-speaker teaching pupils, `regent`
    // the Drowned Regent, `brann` the forgemaster. Their voices are cast in Assets/Voice/cast.json.

    static let coreNotes: [Note] = [
        Note(id: "marker", title: "A Boundary Stone", text: "Cut deep, in a square old hand:\n\nHERE ENDS THE GRANT OF ORLENNE.\nSTONE MARKED. TITHE WEIGHED. FIRE KEPT.\n\nThe stone has been dug around on three sides. Whoever was digging stopped when they found how far down it goes.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("This is one of the old boundary stones of the drowned city of Orlenne. Someone has been trying to dig it up, and gave up because it goes so deep. Remember the three things it lists, in this order: stone, tithe (a payment), fire."),
        Note(id: "cairn", title: "The Cairn on Trainer's Hill", text: "Three names, cut with a sword point:\n\nBRAN ALDER\nWENNA ALDER\nOSRIC THE TALL\n\nAnd underneath, smaller, in a different hand, cut with something much less suited to the work:\n\nI ran. They held. I led it to them. — E.",
             by: ["narrator", "narrator", "narrator", "edda"])
            .plain("This is a grave marker for three Lamplighters who died here. The last line was added by Edda: she ran from a fight, the enemies followed her to her friends, and her friends died holding them off."),
        Note(id: "drill", title: "The Drill Post", text: "Orc letters burned into the post, with a trade-tongue gloss scratched beside them by some bored prisoner:\n\n\"SHIELD first, the Taskmaster says. Then SPEAR. Then run until you drop, and the HORN says you may stop. Get it wrong and the horn says something else.\"",
             by: ["narrator", "orc"])
            .plain("A clue for the puzzle on this hill. The orcs drill in a set order: shield first, then spear, then the horn last."),
        Note(id: "boast1", title: "Krag's Boast, First Half", text: "Daubed on the wall in something brown:\n\nFIRST I BROKE THE WOLVES OF THE SLOPE, AND THEY RUN WITH ME NOW.\nTHEN THE BEAR-CLAN BENT THE KNEE, AND I TOOK THEIR HILL.",
             by: ["narrator", "krag"])
            .plain("Half of a clue. Krag lists his victories in order: the wolves first, then the bear clan. The other half is written somewhere else."),
        Note(id: "boast2", title: "Krag's Boast, Second Half", text: "The same hand, the same brown:\n\nBEFORE THE LAST, I BURNED THE FIELDS, AND THE SHEAF IS MINE.\nLAST OF ALL THE TOWER FELL. HANG MY BANNERS IN THAT ORDER OR HANG BESIDE THEM.",
             by: ["narrator", "krag"])
            .plain("The other half of the clue. Krag's third victory was burning the fields (the sheaf) and his last was the tower. His banners must be hung in the order he won them: wolves, bears, sheaf, tower."),
        Note(id: "paychit", title: "A Pay-Chit", text: "Scratched on slate, in small neat goblin script with a trade-tongue line beneath:\n\n\"For stones lifted, nine. For stones delivered whole, seven. Paid in steel, weighed and found true. The old bargain is a wall. Take out the first course and the rest will follow. — by the King's hand, Skrit.\"",
             by: ["narrator", "skrit"])
            .plain("A goblin king called Skrit is paying the orcs in steel to dig up the old boundary stones without breaking them. He thinks taking the stones away will undo an old bargain, like pulling the bottom row out of a wall."),
        Note(id: "ebb", title: "The Office of Ebb", text: "Worn letters, recut many times, most recently by a hand with three fingers:\n\nBEGIN AS THE SEA BEGINS: BY LEAVING.",
             by: ["narrator", "orlenne"])
            .plain("The first of three clues for the tide stones. It tells you where to start: with the tide going out (ebb)."),
        Note(id: "flood", title: "The Office of Flood", text: "FLOOD NEVER FOLLOWS EBB WITHOUT THE STILLNESS BETWEEN.\nTHE LOW WATER WAITS. THEN, AND ONLY THEN, THE SEA GIVES BACK WHAT IT TOOK.",
             by: ["orlenne"])
            .plain("The second clue for the tide stones. The tide coming in (flood) never comes straight after the tide going out. The still, low water comes between them."),
        Note(id: "slack", title: "The Office of Slack", text: "THERE ARE TWO STILLNESSES AND THEY ARE NOT THE SAME.\nEND FULL AND UNMOVING. WHAT IS HELD DOWN STAYS DOWN.",
             by: ["orlenne"])
            .plain("The third clue for the tide stones. There are two kinds of still water, low and high. The order must end on the high, full, still water."),
        Note(id: "petition", title: "The Usher's Plaque", text: "Bronze, green with three centuries of damp:\n\nPETITIONERS APPROACH THE REGENT AS THE TIDE APPROACHES THE SHORE:\nALL TOGETHER, OR NOT AT ALL.\n\nBelow it, three worn places in the floor run the length of the hall, a long stride apart from pillar to pillar.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("A clue for the floor in this hall. People came to the Regent all together, never one at a time. The three worn places in the floor need someone standing on each at the same moment."),
        Note(id: "compact", title: "The Ember Compact, a Leaf", text: "Vellum, sealed in wax and none the worse for the water:\n\nBetween the House of Marrane and the Wyrm beneath the Mountain, these five, in this order, each resting on the one before:\n\nFirst, the STONE is marked, that the grant be known.\nSecond, the TITHE is weighed, that the grant be paid for.\nThird, the FIRE is kept, and the smiths of the mountain shall have the keeping.\nFourth, the CHAIN is drawn, and the Wyrm sleeps within it.\nFifth, the BELL may be rung, by which either party calls the debt.\n\nThis to hold for as long as a Marrane reigns in Orlenne.",
             by: ["narrator", "orlenne", "orlenne", "orlenne"])
            .plain("This is the old bargain between the rulers of Orlenne (the Marrane family) and a dragon under the mountain. It has five parts, each resting on the one before: stone, tithe, fire, chain, bell. It only holds while a Marrane rules Orlenne."),
        Note(id: "confession", title: "What the Regent Left", text: "Scratched into the altar top with a signet, the letters growing worse as they go:\n\nI have no heir. When I die the Compact dies and it wakes. So I will not die. The physicians say it can be done and the priests say it must not, and I have listened to the physicians.\n\nI did not ask the court. A Regent does not reign over an empty hall. They will forgive me. They will have a very long time to forgive me.\n\nThe priests are opening the sluices. Good. Let them. Water cannot unseat me.\n\nI paid in grain. Then I paid in gold. Now I pay in my own name, and it is still not the end of the paying.\n\nWould someone come. Would someone of my blood come and tell me it was enough.",
             by: ["narrator", "regent", "regent", "regent", "regent", "regent"])
            .plain("The Regent had no child to rule after him. If he died the bargain would end and the dragon would wake, so he made himself unable to die, and did the same to his court without asking them. The priests flooded the city to trap him. He is lonely and wants someone of his family to tell him he has done enough. He also says what he paid, in order: grain, then gold, then his own name."),
        Note(id: "backwards", title: "The Wyrm-Speakers' Wall", text: "Goblin script in soot, with a careful trade-tongue copy beneath, as if for pupils:\n\n\"The Old Bargain was made forwards, one thing upon another. We sing it BACKWARDS, last thing first, that it may be unmade. Touch the idols as you sing. The King is listening. The Sleeper is listening harder.\"",
             by: ["narrator", "goblin"])
            .plain("A clue for the five idols. The old bargain was made in one order: stone, tithe, fire, chain, bell. The goblins undo it by going through it backwards, last thing first. Touch the idols in that backwards order."),
        Note(id: "slate", title: "The Forgemaster's Shift-Slate", text: "A slab of slate taller than a man, cut with tally marks in rows beyond counting. Across the top, in letters a hand high:\n\nNEVER THE FIRST FIRE. IT TAKES ITS LIGHT FROM THE OTHERS.\nSTOKE ONE AND ITS NEIGHBOUR TURNS. LEARN WHICH.\n\nAnd at the bottom, small, where the tally stops:\n\nNo relief has come. I do not sleep, because it does not. — Brann",
             by: ["narrator", "brann", "narrator", "brann"])
            .plain("A clue for the four crucibles (the big fire pots). Leave the first one alone: it lights from the others. Stoking one fire also flips the one next to it, so you have to work out which to press. The giant Brann has kept this forge alone for three hundred years, with no one to take over."),
        Note(id: "clause", title: "The Fifth Clause", text: "Cast into the bronze of the doorframe:\n\nTHE BELL MAY BE RUNG. LET THE DEBTOR RING WHAT WAS PAID, IN THE ORDER IT WAS PAID, AND NOT LINGER BETWEEN, FOR THE WYRM IS NOT PATIENT.\n\nThree bells hang in the chamber beyond. Each has a device on it: a sheaf, a coin, a crown.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("A clue for the three bells. Ring them in the order the Regent paid: the sheaf (grain), then the coin (gold), then the crown (his name). Do not wait long between them."),
    ]

    // MARK: People

    private static let c1 = Cond.fresh("first_pull")
    private static let c2 = Cond.all([.done("first_pull"), .fresh("strongbox"), .level(2)])
    private static let c3 = Cond.all([.done("strongbox"), .fresh("warlord"), .level(8)])
    private static let cCairn = Cond.all([.done("first_pull"), .fresh("cairn"), .level(4)])
    private static let m1 = Cond.all([.done("strongbox"), .fresh("vault"), .level(6)])
    private static let m2 = Cond.all([.done("vault"), .fresh("seal"), .level(11)])
    private static let m3 = Cond.all([.done("seal"), .fresh("restless"), .level(14)])
    private static let m4 = Cond.all([.done("restless"), .done("jailer"), .done("glass"), .fresh("lastclause"), .level(28), .not(.flag("end.returned"))])
    private static let h1 = Cond.all([.fresh("singing"), .level(18)])
    private static let h2 = Cond.all([.done("singing"), .fresh("jailer"), .level(22)])

    static let corePeople: [NPC] = [
        NPC(id: "edda", name: "Edda Rourke", title: "Guildmistress of the Lamplighters", color: 0xD9A441, inTown: .always,
            look: "Fifty, rangy, a runner gone to sinew. She keeps the guild ledger open on the table and one hand flat on it, like a woman holding a door shut.",
            voice: "Woman, fifties. Low and dry, quick, northern-country vowels. Jokes delivered flat. When she is moved she gets quieter and more exact, never louder.",
            topics: [
                T("hail", .ready("first_pull"), [
                    "*She counts on her fingers as you talk: one, two, three, four, five. She stops at five and looks at the hand.*",
                    "Five. Singly. And all of you walked back. Do you know how many I've sent up that slope who brought me five at once and called it a good day?",
                    "Take this off the wall. It's stopped more than it looks like it has. You're on the ledger now. Ask me about [work] when you want some.",
                ], [.advance("first_pull")])
                    .plain("You did it: five orcs, one at a time, and everyone came home. That is the skill Edda wanted to see. She gives you a shield and puts you on the guild's books. Ask her about work for the next job."),
                T("hail", .all([.stage("strongbox", 0), .ready("strongbox")]), [
                    "*She breaks the seal with her thumbnail, reads the first line, and turns the page the other way up. Then back.*",
                    "Well, it isn't orcish. Orcs write like they're carving a threat into a door. This is small. Somebody patient wrote this.",
                    "And I don't care for that seal. Take it across to [Maren] at the archive. She reads things nobody's had the decency to forget.",
                ], [.advance("strongbox")])
                    .plain("The orders you found were not written by orcs. Someone careful and educated wrote them, and Edda does not like the seal on them. Take the orders to Maren at the archive, who can read them."),
                T("hail", .ready("cairn"), [
                    "*You tell her what is cut in the stone. All of it. She does not stop you at the last line.*",
                    "It's still standing, then. I thought the orcs might have had it down for the stone.",
                    "I was the puller. That's all it is. I went up for one and came back with the hill behind me, and I ran straight to the only people I trusted to save me. And they stood up. That's the part I can't— they stood up.",
                    "*She unlaces her boots under the table, one and then the other, and sets them in front of you.*",
                    "Best boots I ever owned. They've outrun everything but that. You have them. I've nowhere left I need to get away from.",
                ], [.advance("cairn")])
                    .plain("Edda was the one who ran. Her job was to bring back one enemy at a time. One day the whole hill chased her, and she ran to her friends, and they died protecting her. She has felt guilty for twenty years. She gives you her boots because she is done running away from it."),
                T("hail", .ready("warlord"), [
                    "*She writes one line in the ledger, blots it, and closes the book for the first time since you met her.*",
                    "Krag's dead and you're all here. That's the whole of what I want from any day. Sit. Somebody else can light the lamps tonight.",
                ], [.advance("warlord")])
                    .plain("The orc warlord Krag is dead and all of you came back alive. That is all Edda ever wants. She is happy, and closes her book for the night."),
                T("hail", .ready("ledger"), [
                    "You've the look of someone carrying something that isn't theirs. I've been carrying things for twenty years, I know the walk.",
                    "If it's those [tally sticks] half the hill's been whispering about, you can put them on my table or you can keep walking to Tam's. I'll not make you.",
                ])
                    .plain("Edda can tell you are carrying a secret. If it is the tally sticks, you can give them to her or take them to Tam. She will not force you. It is your choice."),
                T("hail", .fresh("first_pull"), [
                    "*She looks you over the way a farmer looks at weather.*",
                    "Lamplighters' Hall. We used to walk the ford road at dusk and light the way-lamps, so travellers could find the crossing. Now we go up the hill and put out what's coming down it. Same job. Worse hours.",
                    "You'll be wanting [work]. Everyone who comes through that door wants work, right up until I explain it.",
                ])
                    .plain("This is the Lamplighters' guild. They used to light lamps on the road for travellers. Now they fight the orcs coming down the hill, which is the same job: keeping people safe. Ask Edda about work to get your first job."),
                T("hail", .always, [
                    "Still alive. Good. I had you down in pencil.",
                    "There's [work] if you want it, and if you only came in to get warm, ask me about [the Lamplighters] and I'll bore you out again.",
                ])
                    .plain("Edda is glad you are still alive. Ask her about work for a job, or about the Lamplighters to hear about the guild."),
                T("work", c1, [
                    "Tuskhold. Orc fort on the hill above the farms. The Lower Slope is all pawns and wolves, and every one of them will come if you let them.",
                    "And know why you're going. Krag burned the lower folds two winters back, and he is looking downhill again. We're not hunters and it isn't sport. We're the ones who stand up when the valley is pushed, and I'd sooner do it on his slope than at somebody's door.",
                    "So don't let them. Bring me five pawns, taken one at a time. Not five in a heap. One, and then you sit down and get your breath, and then one.",
                    "I'm not asking whether you can fight. I'm asking whether you can count to one. Will you [take it]?",
                ])
                    .plain("Your first job: go to the Lower Slope of the orc fort and kill five orc pawns, one at a time. Do not fight a crowd. Pull one, beat it, rest, then pull the next. The guild does this to protect the valley, not for fun. Say you will take it to start."),
                T("work", c2, [
                    "Scout Rukk, top of the Lower Slope. He's got a strongbox by his fire and he's been writing things down, which is new, and I don't like new.",
                    "The key's on one of the grunts or pawns below him. Get the key, get what's in the box, and you needn't touch Rukk at all if you're clever. Will you [take it]?",
                ])
                    .plain("An orc scout called Rukk has a locked box with papers in it. The key is carried by one of the orcs camped below him. Find the key and bring Edda what is in the box. You do not have to fight Rukk."),
                T("work", c3, [
                    "Krag. He's been paid for his digging and there's nothing left to dig, and a paid orc with idle hands looks downhill.",
                    "The Warlord's Hall is rooms and corners. He has a healer and a guard who can't be put to sleep. I want him dead and I want every one of you back. In that order of difficulty. Will you [take it]?",
                ])
                    .plain("Time to kill the warlord Krag, before he attacks the farms. His hall has many rooms. He has a healer with him, and a guard who cannot be put to sleep. Edda wants him dead and all of you home alive."),
                T("work", .always, [
                    "Nothing on the board I'd put your name to today. Go and get a little better, or a little older. Tam, Pell and the Sister have always got something that wants doing.",
                ])
                    .plain("Edda has no job for you right now. Get stronger first. Tam, Pell and Sister Ilse usually have jobs too."),
                T("take it", c1, ask: yes, ["One at a time. If it goes wrong, run for the zone line, and run *away* from your friends, not to them. I'll explain that some other day."], [.start("first_pull")])
                    .plain("You have the job. If a fight goes wrong, run for the exit, and run away from your friends so the enemies do not follow you to them."),
                T("take it", c2, ask: yes, ["Bring me paper, not ears. I've a drawer full of ears."], [.start("strongbox")])
                    .plain("You have the job. Edda wants the papers from the box, not proof that you killed orcs."),
                T("take it", c3, ask: yes, ["Then I'll leave the ledger open."], [.start("warlord")])
                    .plain("You have the job: kill Krag. Edda will keep the book open, waiting to write that you all came back."),
                T("take it", .always, ["Take what? Ask me about work first."]),
                T("maren", .always, [
                    "Maren Quill. Keeps the archive, which is to say what's left of Orlenne's papers that the river didn't want. Clever as a knife and about as restful.",
                    "She came here at nineteen to read for a season. That was eleven years ago. Nobody reads for eleven years. Something in there's got hold of her.",
                ])
                    .plain("Maren keeps the town's archive: the old papers saved from the drowned city. She is very clever. She came for a few months and has stayed eleven years, so something in those papers matters a great deal to her."),
                T("the lamplighters", .always, [
                    "Forty years of names in this ledger. Most of them have a line through. Not all the lines are deaths. Some just went home, got fat. I like those lines.",
                    "I teach one thing. You pull one, you fight one. Everything else you can learn from anybody. Ask me about [the hill] if you want to know why I teach it.",
                ])
                    .plain("Many guild members over forty years have died, and some just went home. Edda teaches one rule above all: pull one enemy and fight one enemy. Ask about the hill to learn why."),
                T("the hill", .done("cairn"), [
                    "You've read it. There's no more to it than what's cut there. Thank you for going. I mean that as much as I've meant anything.",
                    "One thing more, since you've stood there. They stood up because they'd been told all their lives that it's what a Lamplighter does. Nobody had ever told them they could think first. So I'm telling you. Brave is a word somebody handed you. Before you spend a life on it, or a leg, ask what it buys. If running does the same job, run.",
                ])
                    .plain("Edda thanks you for going. Her friends died because they had always been told that a Lamplighter stands and fights. Nobody told them they could stop and think. Her advice: before you risk your life to be brave, ask what it will gain. If running away works just as well, run."),
                T("the hill", cCairn, [
                    "*Her hand goes flat on the ledger.*",
                    "Trainer's Hill. There's a cairn up there, east side, past the first big rock. I've not been up in twenty years and I'm not going now.",
                    "I'd like to know it's standing. That's all. You needn't tell me what it says. I know what it says. Will you [look for it]?",
                ])
                    .plain("There is a pile of stones (a cairn) on Trainer's Hill, a grave marker Edda has not visited in twenty years. She wants to know it is still standing. It hurts her to talk about. Say you will look for it to take the job."),
                T("the hill", .always, ["No. Not yet. You come back when you've a few more levels on you and I've a few more drinks in me."])
                    .plain("Edda is not ready to talk about this. Come back when you are a higher level."),
                T("look for it", cCairn, ask: "We'll find it.", ["*She nods once and goes back to the ledger. She does not turn the page for a long while.*"], [.start("cairn")]),
                T("look for it", .always, ["Another time."]),
                T("tally sticks", .ready("ledger"), ask: "They're Tam Berrow's. He sold the orcs grain.", [
                    "*She turns one of the sticks over in her fingers, counting notches without seeming to.*",
                    "Two winters back. I remember that winter. We ate, here. I never asked how.",
                    "He'll answer for it. To me, not to a mob, and he'll keep his stall. He fed this town with one hand and those animals with the other, and I'm not certain I'd have had the nerve for either. Take this. The guild pays for hard news.",
                ], [.flag("ledger.edda"), .advance("ledger"), .loot("q.hallring")])
                    .plain("You gave the secret to Edda. She will deal with Tam herself, quietly, and he keeps his stall. She understands why he did it: the town was fed that winter. She gives you a ring as thanks for bringing hard news."),
                T("tally sticks", .always, ["I've heard there are some. I've not seen any."]),
            ]),

        NPC(id: "tam", name: "Tam Berrow", title: "Grain Factor", color: 0xB5895A, inTown: .level(3),
            look: "A big soft man with flour to the elbows who gives every child at the stall a heel of bread and then looks round to see who noticed.",
            voice: "Man, forties. Warm, hurried, a little out of breath, West-country burr. Laughs before he's finished the sentence. Under pressure the laugh goes and he speaks very carefully.",
            topics: [
                T("hail", .ready("ledger"), [
                    "*He sees the sticks before he sees you. The colour goes out of him and then, slowly, comes back.*",
                    "All four. Oh, you good— give them here. Give them here, please.",
                    "You'll want to know, and you've a right. It was [that winter]. Or you can just hand them over and I'll say thank you and we'll neither of us ever speak of it. I'd take that, if it's offered. Will you [give them] to me?",
                ])
                    .plain("Tam is frightened and then relieved to see the four sticks. They prove something he is ashamed of. He will explain if you ask about that winter, or you can just give them to him and never speak of it."),
                T("hail", .flag("ledger.tam"), ["*He presses a loaf on you before you can speak.* Take it. No, take it. I sleep now, do you know that? Right through."])
                    .plain("Tam is grateful. Now the secret is gone, he can sleep at night."),
                T("hail", .flag("ledger.edda"), [
                    "*He is weighing flour with enormous care and does not look up at once.*",
                    "She had me in. An hour. She didn't shout, I'd have liked it better if she'd shouted. I'm to supply the Hall at cost till I'm dead. It's fair. It's more than fair.",
                    "I thought I'd hate you for it. Turns out I've just stopped listening for the door.",
                ])
                    .plain("Edda talked to Tam for an hour. His punishment is to sell the guild its food at no profit for the rest of his life. He thinks that is fair. He is not angry with you: he is relieved he no longer has to be afraid of being found out."),
                T("hail", .active("ledger"), ["Any luck on the hill? The legionnaires carry them, and the centurions. Four sticks. Don't— you needn't read them."]),
                T("hail", .always, [
                    "Morning, morning! Bread's yesterday's but so am I. What can I do you for?",
                    "*He glances up the hill road, the way some men touch wood.* You're with the Hall? You'd be going up Trainer's Hill, then, sooner or later. There's a small [favour] I might ask. Small.",
                ])
                    .plain("Tam sells grain and bread. He is nervous about the orc hill. He wants to ask you a small favour."),
                T("favour", .all([.fresh("ledger"), .level(3)]), [
                    "*He wipes his hands for much longer than they need.*",
                    "The orcs on the hill keep count of things on notched sticks. Tally sticks. The legionnaires and centurions carry them. There's four that I'd— that concern a matter of business of mine.",
                    "I'd like them brought to me. Not read out, not shown about. Brought to me. I'll see you right for it. Will you [fetch them]?",
                ])
                    .plain("The orcs keep count on notched sticks. Four of those sticks have something to do with Tam, and he wants them brought to him without anyone reading them. He is hiding something. Say you will fetch them to take the job."),
                T("favour", .fresh("ledger"), ["Oh, it's nothing, it's nothing. You'd need a bit more seasoning for the hill anyway. Have a bun."]),
                T("favour", .always, ["You've done me the only favour I ever needed. One way or the other."]),
                T("fetch them", .all([.fresh("ledger"), .level(3)]), ask: "We'll bring them.", ["Bless you. Four. And— quietly, eh? *The laugh doesn't quite arrive.*"], [.start("ledger")]),
                T("fetch them", .always, ["It's seen to. It's all seen to."]),
                T("that winter", .ready("ledger"), [
                    "River froze. No barges. I'd a store full of grain I'd bought on credit and a town that couldn't pay till spring, and the note came due at midwinter.",
                    "The orcs had silver. I don't know where from. They'd have come down and taken the grain anyway, that's what I told myself, at least this way there's no one killed and the note's paid and the town eats what's left.",
                    "And it was true! That's the worst of it. Every word was true, and I've not had one night since that I didn't lie there hearing those carts go up the hill. Will you [give them] to me?",
                ])
                    .plain("Two winters ago the river froze and no boats could bring food. Tam owed money he could not pay. The orcs had silver, so he sold them grain. That paid his debt and left the town enough to eat, and nobody was hurt. But he fed the town's enemies, and he has felt guilty every night since."),
                T("that winter", .always, ["We don't talk about that winter. Nobody here does. That's how you know everyone remembers it."]),
                T("give them", .ready("ledger"), ask: "They're yours, Tam.", [
                    "*He snaps each stick across his knee and feeds the pieces into the bread oven, and stands watching until there is nothing to watch.*",
                    "There. There. Now I'm only a man who did it, and not a man who can be shown to have. You'd be surprised how much lighter that is.",
                    "This was my father's. He was an honest factor. Somebody honest ought to wear it.",
                ], [.flag("ledger.tam"), .advance("ledger"), .loot("q.tamring")])
                    .plain("You gave the sticks back to Tam and he burned them. Now nobody can prove what he did, though he still knows it himself. He gives you his father's ring as thanks."),
                T("give them", .always, ["Give me what, friend?"]),
            ]),

        NPC(id: "pell", name: "Pell", title: "Ferryman", color: 0x6F8FA8, inTown: .level(4),
            look: "Old as the landing stage and the same colour. He talks to the river between passengers and seems to get answers.",
            voice: "Man, seventies. Slow, creaky, amused, a waterman's drawl. Never hurries a sentence. Dread delivered as gossip.",
            topics: [
                T("hail", .ready("jory"), [
                    "*He hears you out with his eyes on the water. When you finish he breathes, once, like a man setting down a load at the top of a stair.*",
                    "Whole, you say. And running. That's his mother in him, she could run. Sixteen and thinks orcs are a thing you go and look at.",
                    "Red-handed little folk, and sledges. I've carried a few of them over at night, hooded, paid in good steel nails. Never asked. A ferryman doesn't. I'm asking myself now.",
                ], [.advance("jory")])
                    .plain("Pell is deeply relieved his grandson Jory is alive. Jory saw small red-handed people taking the old stones away on sledges. Pell admits he has carried those same people across the river at night and never asked what they were doing. Now he wishes he had."),
                T("hail", .ready("charms"), [
                    "*He takes the charms one at a time and ties each to the rail with a knot you don't recognise.*",
                    "Five. That's five more that'll leave the boat alone. They only want remembering, you know. Same as anyone.",
                    "Here, this one was mine. Kept me dry forty years. You'll be going wetter places than I am.",
                ], [.advance("charms")])
                    .plain("Pell ties the five charms to the ferry rail. He believes they keep the drowned dead of Orlenne quiet, because the dead only want to be remembered. He gives you his own lucky charm."),
                T("hail", .always, [
                    "*He nods at you, then at the river, as if making introductions.*",
                    "Fordwatch ferry. Up the hill for orcs, down the water for [Orlenne], and I'll take you either way and bring back what's left.",
                    "I'm not a man to ask. But if you were going up, or down, there's [errands] an old man can't run.",
                ])
                    .plain("Pell runs the ferry. He can take you up to the orc hill or down the river to the drowned city of Orlenne. Ask about Orlenne to hear its story, or about errands for jobs."),
                T("orlenne", .done("restless"), ["The water dropped a hand's breadth the night you did it. All at once. Three hundred years I'd have said that river had no moods. It's got one now."])
                    .plain("The river dropped suddenly the night you ended the Regent. Something big has changed."),
                T("orlenne", .always, [
                    "The drowned city. Down past the second bend, where the water goes green. Great place once. Paid a dragon to sit quiet, so they say, and grew fat on what the giants forged.",
                    "Then one spring the tide-priests opened every sluice in the lower town with the court still in it. Nobody's ever said why. Priests don't drown a king for nothing. I carried some of those priests upriver, after. Not one of them would look back at it.",
                ])
                    .plain("Orlenne is the drowned city down the river. It was rich. People say it paid a dragon to stay quiet, and got wealthy from what the giants made in their forge. Then one spring the city's own priests flooded it with the ruler and his court still inside. Nobody has said why."),
                T("errands", .all([.fresh("jory"), .level(4)]), [
                    "My daughter's boy. Jory. Went up Trainer's Hill four days gone to watch the orcs drill, because he is sixteen and a fool, and he's not come down.",
                    "They keep a stockade back of the Taskmaster's camp. If he's anywhere he's there. If he's nowhere— then you tell me that, straight, and don't dress it. Will you [look for him]?",
                ])
                    .plain("Pell's grandson Jory, who is sixteen, went up Trainer's Hill to watch the orcs four days ago and has not come back. He is probably locked in the orcs' stockade. Pell wants him found, and wants the truth even if it is bad. Say you will look for him to take the job."),
                T("errands", .all([.fresh("charms"), .level(8)]), [
                    "The frogfolk down in the ruins plait charms out of reed. I hang them on the rail for the drowned. The old ones have rotted and the crossing's got loud.",
                    "Five would do it. The foragers and warriors carry them, upper causeways. Will you [bring some]?",
                ])
                    .plain("The frogfolk in the ruined city weave charms from reeds. Pell hangs them on his ferry for the drowned dead. He needs five new ones. The frog foragers and warriors carry them. Say you will bring some to take the job."),
                T("errands", .always, ["Nothing today. River's quiet. Enjoy it, it isn't a habit."]),
                T("look for him", .all([.fresh("jory"), .level(4)]), ask: "We'll find him.", ["*He pushes off from the stage with rather more force than the current calls for.* Then I'll have the boat this side at dusk. Every dusk."], [.start("jory")])
                    .plain("Pell will wait with the boat every evening until Jory comes home. He is more worried than he lets on."),
                T("look for him", .always, ["He's found. I've got him mending nets till he's forty."]),
                T("bring some", .all([.fresh("charms"), .level(8)]), ask: "Five charms. We'll bring them.", ["Wet ones are best. And don't mock them down there. They hear better underwater than you'd think."], [.start("charms")]),
                T("bring some", .always, ["Rail's full."]),
            ]),

        NPC(id: "ilse", name: "Sister Ilse Varn", title: "Keeper of the Ford Shrine", color: 0x8FC7C0, inTown: .level(7),
            look: "A thin grey woman in a tide-priest's blue gone nearly white with washing. She keeps the shrine swept and does not appear to pray in it.",
            voice: "Woman, sixties. Precise, soft, schoolroom diction, tired. Long pauses she doesn't apologise for. Doubt in every line, tenderness underneath it.",
            topics: [
                T("hail", .ready("offices"), [
                    "*She is very still while you tell her. At the part about the three-fingered hand recutting the letters, she closes her eyes.*",
                    "We lost the Office of Slack. Did you know? My order. We have Ebb and Flood by heart and Slack we mumble through, because the last sister who knew it died before she taught it. I have mumbled it every dawn for forty years.",
                    "And a frog has it whole. And sings it over the dead every tide, with no shrine and no congregation and no one to tell him he's doing it properly.",
                    "I thought I was the last of something. I find I am only the worst at it. You cannot imagine what a relief that is.",
                ], [.advance("offices")])
                    .plain("Sister Ilse's order of priests had forgotten one of its three holy songs, the Office of Slack. She has mumbled through it for forty years. Now she learns a frog has kept the whole song and sings it faithfully. She is not upset. She is relieved that she is not the last one keeping it, only a poor one."),
                T("hail", .done("offices"), ["I have been down to the water's edge at the turn, to listen. They sing. I sing. We are a quarter-tone apart and neither of us will give way. It is the nearest I have come to worship in years."])
                    .plain("Ilse now goes to the water to sing along with the frogfolk. They do not quite sing in tune with each other, but it means more to her than any prayer has in years."),
                T("hail", .always, [
                    "The shrine is open. It is always open. That is rather the difficulty with it.",
                    "You have the look of people who go down to [the ruins]. If you do, there is something I should like to know, and have not the knees to learn for myself.",
                ])
                    .plain("Sister Ilse looks after the shrine. She is too old to go down to the ruins herself and has something she wants to find out there. Ask her about the ruins."),
                T("the ruins", .all([.fresh("offices"), .level(8)]), [
                    "My order kept the tides of Orlenne. Ebb, Flood, and Slack: three offices, sung at the sluices. Then we drowned the city with them, and came away, and have been dwindling politely ever since.",
                    "The frogfolk who live there now sing at the turn of the tide. Travellers say croaking. I have stood on the bank and listened, and it is not croaking. It is the Office of Flood, and they have the cadence right.",
                    "The offices were cut into the walls of the upper causeways. If they are still there, and still kept, then someone is keeping them. I would know who. Will you [go and read them]?",
                ])
                    .plain("Ilse's order of priests looked after the tides in Orlenne with three songs called offices: Ebb, Flood and Slack. Then they used the tides to drown the city. Now the frogfolk who live there sing one of those songs, and sing it correctly. Ilse wants to know who taught them and who is keeping the songs. The words are carved on the walls. Say you will go and read them."),
                T("the ruins", .fresh("offices"), ["Orlenne. We do not say what was done there, in my order. We say 'the closing.' Come back when you are fit to go down, and I may say more."])
                    .plain("Ilse does not want to talk about what her order did to Orlenne. Come back when you are a higher level."),
                T("the ruins", .always, ["The water is held. That is all my order ever asked of anyone."]),
                T("go and read them", .all([.fresh("offices"), .level(8)]), ask: "We'll read them for you.", [
                    "Three inscriptions. And four tide stones in the middle hall, which the offices will tell you how to set. Do not guess at the stones. The water there has had a long time to learn to dislike mistakes.",
                ], [.start("offices")])
                    .plain("There are three carvings to read, and four tide stones in the middle hall. The carvings tell you the order to set the stones. Do not guess: getting it wrong is dangerous."),
                T("go and read them", .always, ["You have read them. Better than I had."]),
            ]),

        NPC(id: "maren", name: "Maren Quill", title: "Archivist of Fordwatch", color: 0xB48FD0, inTown: .any([.level(5), .done("strongbox")]),
            look: "Thirty, ink to the wrist, a river-and-flame signet on a cord round her neck that she tucks away when she sees you looking.",
            voice: "Woman, thirty. Fast, bright, exact, educated river-city accent. Enthusiasm that outruns her caution. When she lies it is by going suddenly formal.",
            topics: [
                T("hail", .stage("strongbox", 1), [
                    "*She has the orders flat under a lens before you have finished saying Edda's name.*",
                    "Goblin court hand. Emberdeep, and good, somebody was trained. It's a work order. 'Lift the grant-stones whole. Nine for each lifted, seven more for each delivered. Paid in steel.'",
                    "Grant-stones. The boundary markers of Orlenne. Nobody's wanted those for three hundred years, they don't mark anything, the city's a pond. Why would—",
                    "*She has stopped looking at the page. She is looking at the seal.* I'll need to look something up. If you want [work] in the meantime, I do have a question that needs legs.",
                ], [.advance("strongbox")])
                    .plain("The orders are written by a trained goblin. They tell the orcs to dig up the old boundary stones of Orlenne and deliver them whole, for pay in steel. Maren cannot think why anyone would want those stones. Then she sees the seal and goes quiet: she knows it. Ask her about work."),
                T("hail", .ready("vault"), [
                    "*She weighs the ingot in her hand, turns it to the window, and laughs once, not happily.*",
                    "A flame inside a chain. That is the mark of the Ember Compact. The treaty between the House of Marrane and the wyrm under the mountain. It was struck on tithe-steel and nothing else, and the dies were lost when the city drowned.",
                    "So either someone has found the dies, or someone under that mountain never lost them. And they are paying to have the first clause dug out of the ground. 'Stone marked.' You unmake a wall from the bottom.",
                    "There's more [work]. I'm sorry. There's going to keep being more.",
                ], [.advance("vault")])
                    .plain("The mark on the steel is the sign of the Ember Compact, the old bargain between the rulers of Orlenne and the dragon under the mountain. Nobody should be able to make that mark any more. So someone under the mountain is paying to have the boundary stones dug up, to undo the first part of the bargain."),
                T("hail", .ready("seal"), [
                    "*She does not touch the seal. She looks at it on the table between you with her hands in her lap.*",
                    "That's his. Halvard Marrane's. River over flame: the river on top, because the city thought it had the better of the bargain.",
                    "And the leaf. Five clauses. 'For as long as a Marrane reigns in Orlenne.' Reigns. Not lives. Whoever drafted that was either very careless or very frightened.",
                    "*She tucks the cord at her neck inside her collar.* I know what's in the lower halls. I've known for some time. Ask me about [work] when you're ready to hear it.",
                ], [.advance("seal")])
                    .plain("This seal belonged to the last ruler of Orlenne, Halvard Marrane. The page with it says the bargain lasts as long as a Marrane reigns, which is not the same as lives. Maren is hiding something: she already knows what is in the lower halls. Ask her about work when you are ready."),
                T("hail", .ready("restless"), [
                    "*She is standing at the archive window. Every lamp on the table has gone over; she has not picked them up.*",
                    "You felt it too, then. Good. I was hoping I'd imagined it.",
                    "My name is Maren Marrane. I found it in a baptismal roll when I was nineteen, a cadet line, a great-aunt who married upriver before the closing. I am the last of his blood. He was asking for me. You read it. 'Would someone of my blood come.'",
                    "And I sent you. I told myself it was mercy, and it was, it *was* mercy. I also read the clause. Eleven years ago. 'For as long as a Marrane reigns.' I decided it was a figure of speech. I am an archivist. I know precisely how much weight a figure of speech will bear, and I leaned on it anyway, because I wanted him to stop.",
                    "So. He's stopped. And the thing the Compact held is waking under Emberdeep, and that is mine, all of it. Take his ring. I can't have it in the room. I'm going to find out how a debt like this gets paid.",
                ], [.advance("restless")])
                    .plain("Maren's real name is Marrane. She is the Regent's last living relative, the one he was asking for. She knew that ending him would end the bargain and might wake the dragon, and she sent you anyway without telling you, because she wanted his suffering to stop. Now the dragon is waking and she says it is her fault. She gives you his ring and goes to find a way to fix it."),
                T("hail", .ready("lastclause"), [
                    "*The archive door has a new brass plate on it. MAREN MARRANE, ARCHIVIST. The screws are not quite straight; she put it up herself.*",
                    "It's dead. I heard the bells from here. I don't know how. Nobody else did.",
                    "I've spent eleven years cataloguing a city my family killed, as if a good enough index would count as an apology. It doesn't. This might begin to. You did the paying. I only found the bill.",
                    "These were in the Regent's strongroom inventory. The clapper of the tithe bell, and the mantle a Marrane wore to ring it. They aren't mine to keep. I think they may be yours.",
                ], [.advance("lastclause")])
                    .plain("The dragon is dead. Maren now uses her true family name openly. She spent years studying the city her family destroyed, hoping that would make up for it. It did not, but this is a start. She gives you the bell clapper and the cloak that go with the bells."),
                T("hail", .done("lastclause"), ["Come in, mind the boxes. I'm writing it all down. The true one this time, with our name in it. Someone will want to forget it eventually, and I intend to make that as difficult as possible."])
                    .plain("Maren is writing down the whole true story, with her own family's part in it, so that nobody can forget it later."),
                T("hail", .done("restless"), ["*She looks as though she has not slept, and as though she has decided not to mind.* Hesk says the giants' forge is the lock on the thing. Go and listen to him. Then come and ask me about [work]."])
                    .plain("Maren is tired but determined. Hesk the tinker says the giants' forge is what holds the dragon. Go and talk to Hesk, then come back and ask Maren about work."),
                T("hail", .always, [
                    "Oh! People. Sorry. Mind the boxes, those are in an order, it's just not an obvious one.",
                    "Maren Quill, I keep the archive. What the river left of Orlenne's papers, mostly: [the drowned city], tithe rolls, a great many complaints about drains. If you're with the Hall, I sometimes have [work].",
                ])
                    .plain("Maren keeps the archive: the old papers of the drowned city of Orlenne. Ask about the drowned city to hear its history, or about work for a job."),
                T("the drowned city", .done("restless"), ["Orlenne. Say it properly: my family's city. I'm practising."])
                    .plain("Maren now admits that Orlenne was her own family's city. She is practising saying it out loud."),
                T("the drowned city", .always, [
                    "Orlenne! Richest city on the river for two hundred years. The House of Marrane held it under a grant from, well, from a dragon, which sounds like a fable and is in fact a contract. I have the abstracts.",
                    "The wyrm slept. Its fire ran the giants' forge under Emberdeep. The forge made steel like nothing since. The city paid a tithe. Everyone prospered, and then in one spring it all went under, with the last Regent and his whole court inside.",
                    "*Suddenly formal.* The circumstances of the closing are not well documented.",
                ])
                    .plain("Orlenne was the richest city on the river. Its rulers, the Marrane family, had a written bargain with a dragon. The dragon slept, its fire powered the giants' forge, and the city paid a yearly payment. Then one spring the whole city was drowned. When Maren says nobody knows why, she turns stiff and formal, which is what she does when she is hiding something."),
                T("work", m1, [
                    "Krag was paid in steel. Steel's the one thing that can't lie about where it's from. I want a piece of it.",
                    "He'll keep it in the hall, somewhere he can gloat. Orc warlords hang banners for their victories and they are extremely particular about the order. I'd look at how he boasts. Will you [take it]?",
                ])
                    .plain("The orcs were paid in steel, and steel can show who made it. Maren wants a piece. Krag keeps it in a vault in his hall. The vault puzzle is about his banners: he hangs them in the order of his victories, so read his boasts to learn the order. Say you will take it."),
                T("work", m2, [
                    "The Regent's seal. He held audience in the great hall, what the frogfolk have made their Drowned Court, and the seal lived in the petitioners' vault beside it.",
                    "The ushers' manual says the vault opened 'to the tread of a full petition.' I think the floor is the lock, and I think it wants more than one foot at a time, or one very quick pair. Will you [take it]?",
                ])
                    .plain("Maren wants the Regent's seal from a vault in the Drowned Court. The floor is the lock. It needs several people standing on it at the same time, or one very fast person. Say you will take it."),
                T("work", m3, [
                    "*She speaks to the table.* Regent Halvard Marrane had no heir, and the Compact holds only while a Marrane reigns. So he arranged not to stop. The court went with him. I don't believe they were asked.",
                    "The tide-priests drowned the lower halls to keep them in. He is still there. He has been there three hundred years, on his throne, reigning over the dead, in the dark. The frogfolk call him the Ghoul Lord.",
                    "His oratory opens to the seal's motto, and I've read it now: say 'the river on top' at the door. See what he left there before you see him. And then end it. Please. Will you [take it]?",
                ])
                    .plain("The last Regent made himself undead so the bargain would not end, and forced his court to join him. The priests drowned the halls to keep them in. He has sat there for three hundred years. Maren wants you to read what he left in his prayer room, then end him out of mercy. The words that open the door are: the river on top."),
                T("work", m4, [
                    "I've found it. Fifth clause. 'The bell may be rung, by which either party calls the debt.' Either party. It was never only the wyrm's to call.",
                    "There are three tithe bells in the antechamber of the Roost. Ring what was paid, in the order it was paid, and quickly. He told us the order himself. It's cut into his altar. A called debt binds the wyrm to its name, and a thing that answers to a name can't make you forget your own.",
                    "It will still take a dozen of you to kill it. But they'll be a dozen who can stand in front of it. Will you [take it]?",
                ])
                    .plain("Maren has found a way to fight the dragon. The bargain says either side may ring the bells to call in the debt. Ring the three bells in the order the Regent paid, quickly. That order is carved on his altar. Then the dragon cannot make you forget who you are, and it can be fought. It will still take about twelve of you."),
                T("work", .all([.done("restless"), .fresh("lastclause")]), ["I'm reading. There's a way to call a debt like this, there has to be, nobody drafts five clauses and leaves no remedy. Help Hesk with the forge. Come back when you're fit to face the thing itself."])
                    .plain("Maren is still searching for a way to deal with the dragon. Meanwhile, help Hesk with the forge and come back when you are stronger."),
                T("work", .always, ["Nothing I can send anyone after yet. I'm reading. It's slower than fighting and people thank you less."]),
                T("take it", m1, ask: yes, ["Bring it warm, if you can. I know that sounds odd."], [.start("vault")]),
                T("take it", m2, ask: yes, ["And if there are papers with it, any papers at all, I want those more than the seal."], [.start("seal")]),
                T("take it", m3, ask: yes, ["*She nods, quickly, several times.* Thank you. Don't tell me what he looks like."], [.start("restless")]),
                T("take it", m4, ask: yes, ["Grain, then gold, then the name. Don't linger between. I'll be listening."], [.start("lastclause")])
                    .plain("The order for the bells: grain, then gold, then the name. Do not wait long between them."),
                T("take it", .always, ["Take what? Ask about work, I've lost my place."]),
            ]),

        NPC(id: "hesk", name: "Hesk", title: "Tinker, late of Emberdeep", color: 0xD0703A, inTown: .any([.level(16), .done("restless")]),
            look: "A goblin in a town coat two sizes large, mending kettles at the edge of the market where he can see every way out. His hands are stained red to the wrist: forge-rust, not blood. He will tell you so before you ask.",
            voice: "Goblin man, middle years. Quick, hoarse, sardonic, clipped consonants, trade-tongue learned from sailors. Humour as armour. Goes flat and slow when he speaks of his sister.",
            topics: [
                T("hail", .ready("singing"), [
                    "*He goes through the fetishes one by one, holding each to his ear and tossing it into the brazier. The fourth he holds a long time.*",
                    "That's a left-hand hitch. Nobody ties a left-hand hitch. Our mother did, and she taught the two of us, and I mend kettles.",
                    "*He puts it in his coat.* So she's a witchdoctor now. Good for her. She always did have the voice.",
                    "You shut the shrine. It'll be quieter in their heads for a while, the ones who can still tell their own thoughts from its. Ask me about [work]. There's a bigger door than that one.",
                ], [.advance("singing")])
                    .plain("One of the charms is tied with a knot only Hesk's mother, Hesk and his sister ever used. So his sister made it, and she is now one of the goblin witchdoctors. Shutting the shrine has made the dragon's song quieter in the goblins' heads for a while. Ask about work for a bigger job."),
                T("hail", .ready("jailer"), [
                    "*He stops hammering.*",
                    "All four? Burning? Ha. Three hundred years the big fellows kept that draw going, and we little clever folk crept in and stole their coal and banked their fires and called it a blow for freedom.",
                    "It won't hold the Sleeper now. The chain's off. But a forge that's drawing takes a tenth of its fire, maybe. A tenth of that is a lot of people not burnt.",
                    "Brann wrote that? 'No relief has come.' Huh. We told stories about him to frighten children. Turns out he was the only one down there doing his job.",
                ], [.advance("jailer")])
                    .plain("All four fires are burning again. Hesk admits the goblins were wrong to put them out. The forge can no longer hold the dragon, but it weakens its fire a little, and that will save lives. The giant Brann, who goblins feared as a monster, was the only one down there doing his duty."),
                T("hail", .always, [
                    "Kettles, pans, hinges. And before you ask: rust. It's rust. Every goblin under the mountain's red to the wrist, it's the water.",
                    "I know what you are. You're the ones the Hall sends. I left Emberdeep because of [the singing], and if you're going down there you'll want to hear about it, and about [work].",
                ])
                    .plain("Hesk is a goblin who mends kettles. His hands are red from rust, not blood. He left his home under the mountain because of something he calls the singing. Ask him about the singing, or about work."),
                T("the singing", .always, [
                    "There's a thing asleep under the mountain. Was asleep. It dreams, and the dreams come up through the rock like heat, and if you're a goblin and you're quiet you can hear them. It sounds like the best song you ever half remember.",
                    "King Skrit says the Sleeper loves us and we must wake it. Skrit says it in his own voice less and less. The witchdoctors don't have their own voices at all, by now.",
                    "My sister started humming it in her sleep. I asked her to come away with me. She looked at me so kindly. Like I was the one who was ill.",
                ])
                    .plain("Something huge sleeps under the mountain and dreams. Goblins can hear its dreams as a beautiful song. The goblin king says the sleeper loves them and must be woken, but the song is taking over his mind and the witchdoctors' minds. Hesk's sister started humming it and would not leave with him, so he left alone."),
                T("work", h1, [
                    "The witchdoctors and flamecallers knot the song into fetishes, so the ones who can't hear it yet can carry it about. Bring me four. I want to know how far gone it's got.",
                    "And there's a shrine in the Cinder Tunnels, five idols, where the wyrm-speakers sing the Old Bargain backwards to unmake it. Do what they do, in the order they do it, and the idols will have nothing left to say. There's writing on the wall for the slow pupils. Will you [take it]?",
                ])
                    .plain("Bring Hesk four song-charms from the goblin witchdoctors and flamecallers, so he can tell how far the song has spread. Also quiet the shrine with five idols: touch them in the same order the goblins do. The order is written on the wall there. Say you will take it."),
                T("work", h2, [
                    "The Giants' Forge. You think the giants serve the wyrm. So did I. They're its jailers. The forge is how the chain was drawn: four crucibles pulling the fire out of it while it slept.",
                    "My people have been putting those fires out for years. Get them all burning again. They're wired queerly: stoke one and another turns. The Forgemaster keeps a slate. Read it before you touch anything. Will you [take it]?",
                ])
                    .plain("The giants are not the dragon's servants. They are its jailers. Their forge pulls the fire out of the dragon to keep it asleep. Goblins have been putting those fires out. Go and relight all four. They are linked, so lighting one changes another. Read the Forgemaster's slate first. Say you will take it."),
                T("work", .always, ["Nothing yet. Go and get harder to kill. Under that mountain it's the only skill that keeps."]),
                T("take it", h1, ask: yes, ["If one of them's tied with a left-hand hitch— no. Never mind. Just bring them."], [.start("singing")])
                    .plain("Hesk nearly asks you to look for his sister's knot on the charms, then stops himself. He misses her."),
                T("take it", h2, ask: yes, ["And if Brann comes for you, he comes. He thinks you're us. I can't say he's wrong to."], [.start("jailer")])
                    .plain("The giant Brann may attack you, because he thinks you are with the goblins who put his fires out."),
                T("take it", .always, ["Take what?"]),
            ]),

        NPC(id: "jory", name: "Jory", title: "Farmhand", color: 0xC8C070, inTown: nil,
            look: "Sixteen, all elbows, with a split lip and the unsteady grin of someone who has been brave for four days and would like to stop.",
            voice: "Boy, sixteen. Voice not long broken. Cheek on top, fright underneath, talks too fast. A waterman's drawl he's trying to lose.",
            topics: [
                T("hail", .flag("met.jory"), ["I'm going, I'm going! Tell Grandad I wasn't scared. Tell him I was a bit scared."]),
                T("hail", .always, [
                    "*He is out of the cage before the door has finished swinging.*",
                    "You're Lamplighters! I knew it'd be Lamplighters. I told them, I said you'd come, they don't speak trade-tongue but I think they got the gist.",
                    "Listen, listen. They're not just drilling. They've got the old marker stones, the big ones with the writing, dozens, and at night these little fellows come with sledges. Red hands, like they've been at the beetroot. And the orcs *load the stones for them* and get paid in steel bars. Orcs! Doing as they're told!",
                    "I'm off down the hill before the horn goes. Tell Grandad I'm— tell him I'm sorry about the boat.",
                ], [.flag("met.jory")])
                    .plain("Jory is free and running home. He saw that the orcs are collecting the old marker stones. At night small red-handed people come with sledges and take the stones away, and they pay the orcs in steel. The orcs are working for someone else."),
            ]),

        NPC(id: "oolu", name: "Oolu the Unsung", title: "Keeper of the Cistern", color: 0x4FC0A0, inTown: nil,
            look: "A frog mystic, old enough that the green has gone to grey at the throat, squatting at the cistern's edge with one three-fingered hand in the water as if taking its pulse.",
            voice: "Frogfolk elder. Deep, wet, unhurried, each short sentence set down like a stone. No contractions. Trade-tongue learned by rote and used with care.",
            topics: [
                T("hail", .flag("met.oolu"), ["You set the stones right. So I do not sing against you. Go quietly. Below us they are listening for feet."]),
                T("hail", .always, [
                    "*The frog does not rise, or reach for a weapon. It looks at the tide stones behind you, then at you.*",
                    "Dry-skins. You sang the stones. Ebb. Low. Flood. High. No dry-skin has sung them since the first-mother's teacher.",
                    "I am Oolu. I am [unsung]: the Froglord sings for war, I will not, so I have no name in the court. I keep [the holding]. Someone must.",
                ], [.flag("met.oolu")])
                    .plain("You set the tide stones in the right order, so this old frog trusts you. His name is Oolu. He refuses to sing for war, so the frog court does not honour him. He looks after something he calls the holding. Ask him about it."),
                T("unsung", .always, [
                    "Uggul says: the dry-skins come, so we fight. He is not wrong that you come.",
                    "But each warrior who dies is one fewer to sing the turn. Uggul counts spears. I count voices. We have enough spears. We do not have enough voices.",
                ])
                    .plain("The frog lord Uggul wants to fight humans. Oolu thinks that is a mistake: every frog who dies in battle is one fewer to sing the tide song, and the singing matters more than the fighting."),
                T("the holding", .always, [
                    "Under us is the old king of this place, who will not finish dying. His people with him. They want up.",
                    "A dry-skin in blue came to the first-mother, when the city was new-drowned. She was the last of hers. She said: I cannot stay, and it must be sung every tide, forever. Will you? The first-mother said yes. So we are here.",
                    "We did not take this city. We were asked to mind it. Tell that to your blue one at the ford. Tell her the Office of Slack is not lost.",
                ])
                    .plain("Under this place is the old king who cannot die, with his court, and they want to get out. When the city was first drowned, the last priest asked the frogfolk to sing the tide song every tide, forever, to keep the dead down. They said yes. The frogs did not steal the city: they were asked to guard it. Tell Sister Ilse that the Office of Slack is not lost."),
            ]),

        // Narration on the way in. Keyed by scenario; each plays once.
        NPC(id: "scene", name: "", title: "", color: 0xFFFFFF, inTown: nil, look: "", voice: "Narrator. Unhurried, close, a little rueful. Never portentous.", topics: [
            // The very start of a new game, in the guild hall, before there is anyone on the roster.
            T("intro", .all([.not(.flag("seen.intro")), .fresh("first_pull")]), [
                "*Fordwatch, the last toll town on the Orl. Across the square a door stands open, with a lamp burning over it in broad daylight.*",
                "@edda You'll be the new one. Edda Rourke. I keep the Lamplighters, such as we are.",
                "@edda Put your name on the roster, then come and find me in the hall, here in Fordwatch. There's work, and I'd sooner explain it to your face.",
            ], [.flag("seen.intro")])
                .plain("You have arrived in the town of Fordwatch. Edda Rourke runs the Lamplighters' guild. Add an adventurer to your roster, then go and talk to her in Fordwatch to get your first job."),
            T("tusk1", .not(.flag("seen.tusk1")), [
                "*The Lower Slope. Sheep used to graze here. You can still see the folds, and what was done to them.*",
                "*Somewhere above, an orc is hitting something metal in a slow, bored rhythm. Nearer, to the north of the track, a squared stone stands in a ring of fresh-turned earth.*",
            ], [.flag("seen.tusk1")])
                .plain("This hillside used to be sheep farms, until the orcs burned them. There is a squared stone to the north of the track that someone has been digging around. It is worth a look."),
            T("tusk2", .all([.active("cairn"), .not(.flag("seen.tusk2"))]), [
                "*Trainer's Hill. The path is the same one Edda Rourke ran down twenty years ago, and you find you are looking at it the way she must have: for the way out.*",
            ], [.flag("seen.tusk2")])
                .plain("This is the hill where Edda ran from the orcs twenty years ago."),
            T("mire1", .not(.flag("seen.mire1")), [
                "*Orlenne. The causeways still stand a hand above the water, and the carving on them is finer than anything in Fordwatch.*",
                "*From deeper in comes a sound you take at first for frogs. It rises, holds, and falls, and you realise it is keeping time with the water against the stone.*",
            ], [.flag("seen.mire1")])
                .plain("This is the drowned city of Orlenne. The sound like frogs is really singing, and it keeps time with the tide."),
            T("mire3", .all([.active("restless"), .not(.flag("seen.mire3"))]), [
                "*The water is gone from these halls, but the walls remember it to shoulder height.*",
                "*Nothing here breathes. Something here is waiting, with the terrible patience of a man who has told himself that the next footstep will be family.*",
            ], [.flag("seen.mire3")])
                .plain("These are the Regent's halls. He is here, undead, waiting and hoping the next person to arrive will be someone from his family."),
            T("ember1", .not(.flag("seen.ember1")), [
                "*The rock is warm underfoot. It should not be. This high in the tunnels it never used to be.*",
                "*And under the goblin chatter, so low you feel it in your back teeth: a single long note, like a finger on the rim of a glass the size of the mountain.*",
            ], [.flag("seen.ember1")])
                .plain("The tunnels are warmer than they should be, and there is a deep humming under everything. Something is stirring under the mountain."),
            T("ember3", .not(.flag("seen.ember3")), [
                "*The Roost. The chain that lay across this floor for three hundred years lies there still, in links as long as a man. It is slack.*",
                "*At the far end of the dark, something very large turns over, and is awake.*",
            ], [.flag("seen.ember3")])
                .plain("This is the dragon's lair. The great chain that held it lies loose on the floor. The dragon is awake."),
        ]),
    ]
}
