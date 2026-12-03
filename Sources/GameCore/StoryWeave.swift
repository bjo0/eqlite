import Foundation

// The weave: what ties the three acts, the Sundered Reach and the people of Fordwatch into one
// story. Everything here is laid over StoryContent.swift, which is left as it was so that its
// recorded lines keep their recordings. docs/world.md has the whole design, spoilers and all.
//
// The shape of it: every debt the guild settles is called somewhere else. Killing Krag looses his
// wolves on the Antler Wood. The lifted stones wake the quarry they were cut from. The Regent's
// death sets his court's likenesses walking in the Mirror Halls, and wakes the wyrm. And the fire
// the Compact kept was never a fire.

private typealias T = Topic
private typealias S = QuestStage
private typealias O = Objective
private func Q(_ id: String, _ name: String, _ giver: String, _ level: Int, xp: Double, items: [String] = [], _ stages: [QuestStage], closing: String) -> Quest {
    Quest(id: id, name: name, giver: giver, level: level, stages: stages, closing: closing, xp: xp, items: items)
}
/// Something said once, when the story has reached a certain point, and never again.
private func news(_ id: String, _ when: Cond, _ say: [String], _ more: [Deed] = []) -> Topic {
    T("hail", .all([when, .not(.flag("said." + id))]), say, [.flag("said." + id)] + more)
}

extension Story {
    /// In the order they are met; the last of the old quests comes after everything that leads to it.
    public static let quests: [Quest] = coreQuests.filter { $0.id != "lastclause" } + weaveQuests.filter { $0.id != "firstfire" }
        + coreQuests.filter { $0.id == "lastclause" } + weaveQuests.filter { $0.id == "firstfire" } + act4Quests
    public static let questItems: [QuestItem] = coreItems + [
        QuestItem(id: "firstfire", name: "the First Fire", blurb: "The size of a wine cask and the weight of a sleeping child. Warm as bread. It turns, slowly, toward whoever is speaking.", from: [], chance: 0),
    ]
    public static let notes: [Note] = coreNotes + weaveNotes + epicNotes
    static let boons: [(String, String, [Act])] = coreBoons + [
        ("end.returned", "ember3", [.depart("vaskyr"), .say("The Roost is empty. The chain lies where it fell, and the rock is already cooler underfoot.")]),
        ("sky.asked", "spine3", [.say("The link on the cave floor is empty. Beyond the arch she is waiting with her wings folded, as she said she would be: to hear what you have learned to carry.")]),
    ]

    /// Flags raised when one of these dies, whoever asked for it and whether or not anyone did.
    static let killFlags: [String: [String]] = [
        "krag": ["slain.krag"], "uggul": ["slain.uggul"], "lord": ["slain.lord"], "skrit": ["slain.skrit"],
        "brann": ["slain.brann"], "greymane": ["slain.greymane"], "vaskyr": ["slain.vaskyr", "debt.settled"], "athravane": ["slain.athravane", "sky.settled"],
    ]
    /// (flag, quest): once the flag is up the quest can no longer be done, and is closed without its reward.
    static let voids: [(String, String)] = [("end.returned", "lastclause")]
    /// The level a gift handed over in talk is made at (5 where not listed).
    public static let giftLevel: [String: Int] = ["q.lamppin": 10, "q.factorchain": 30, "q.hitch": 30, "q.lamp": 30, "q.openlink": 50]
    /// Writers of notes who are nobody you can talk to. Their voices are cast in Assets/Voice/cast.json.
    static let writers: Set<String> = ["orlenne", "krag", "orc", "skrit", "goblin", "regent", "brann", "ysolde"]

    /// Everyone, with what the weave gives them to say laid over what they said already.
    public static let people: [NPC] = (corePeople.map { lay(more, over: $0) } + newPeople).map { lay(act4, over: $0) } + act4People

    private static func lay(_ layer: [String: (front: [Topic], late: [Topic])], over p: NPC) -> NPC {
        guard let x = layer[p.id] else { return p }
        var topics = x.front, late = x.late
        for t in p.topics {
            if case .always = t.when { topics += late.filter { $0.key == t.key }; late.removeAll { $0.key == t.key } }
            topics.append(t)
        }
        return NPC(id: p.id, name: p.name, title: p.title, color: p.color, inTown: p.inTown, look: p.look, voice: p.voice, topics: topics + late)
    }

    // MARK: Quests

    static let weaveQuests: [Quest] = [
        Q("greymane", "What Krag Broke", "sela", 10, xp: 0.9, items: ["q.wardcloak"], [
            S("Krag broke the wolves of the slope to his horn. With Krag dead they have gone up into the Antler Wood behind an old grey brute, and Sela Alder, who wards the wood, says they hunt like something that was taught to.",
              [O("Read the count on the great oak", .flag("used.reach1.blaze"), 1, in: "reach1"), O("Slay Old Greymane", .kill(["greymane"]), 1, in: "reach1"), O("Tell Sela Alder", .talk("sela"))]),
        ], closing: "Greymane was no wolf. He was a fold dog, taken as a pup and raised to an orc's horn, and he was doing the only work he knew. We killed a warlord and the wood paid for it. Sela says that is how it generally goes with the Lamplighters."),
        Q("silver", "The Lamp Silver", "sela", 10, xp: 0.8, [
            S("For twenty winters no orc came below the second boundary stone, and nobody in Fordwatch has asked why. Sela Alder is asking. Krag kept a reckoning where he stood to arm.",
              [O("Read Krag's reckoning in the Warlord's Hall", .flag("used.tusk3.reckoning"), 1, in: "tusk3")]),
            S("Forty silver at every first snow, from 'the lamp woman', for twenty winters. Sela asked to be told first. Edda Rourke is the one it is about.",
              [O("Decide who hears it first", .talk("sela"))]),
        ], closing: "The Hall paid the orcs to stay on their hill, out of what it owed its own dead, and part of that was Sela Alder's. It bought twenty quiet winters. Nobody can tell me what those were worth, and everybody has tried."),
        Q("voices", "Fewer Voices", "ilse", 13, xp: 0.8, [
            S("The Froglord is dead by our hands, and the frogfolk are short of singers at the turn of the tide. Oolu has sent a knotted reed up the river for Sister Ilse. She wants to know what is being asked before she finds she has said yes.",
              [O("Speak with Oolu at the cistern", .flag("oolu.asked"), 1, in: "mire1")]),
            S("Oolu is Froglord now, who never wanted a name. He asks for one voice that knows the Office of Slack whole, every tide, for as long as it has breath.",
              [O("Carry the asking to Sister Ilse", .talk("ilse"))]),
        ], closing: "Ilse has gone down to the water. She took nothing from the shrine but the broom, and then came back and left the broom."),
        Q("sledges", "Where the Sledges Went", "hesk", 17, xp: 0.9, [
            S("The goblins hauled the grant-stones of Orlenne away on sledges, whole. Hesk says nobody pays extra to carry a stone carefully unless they mean to set it down carefully, and that the only place that would want them is the quarry they were cut from.",
              [O("Find where the grant-stones were stacked", .flag("used.reach2.yard"), 1, in: "reach2"), O("Read the quarry face", .flag("used.reach2.face"), 1, in: "reach2"), O("Tell Hesk", .talk("hesk"))]),
            S("The first stone ever squared is still part of the quarry wall, and it says more than the others do. Maren Quill should see the rubbing.",
              [O("Show the rubbing to Maren Quill", .talk("maren"))]),
        ], closing: "The stones were never set to keep anything in. They were set to keep the city out. And the first of them says 'hers'."),
        Q("glass", "The Queen's Glass", "maren", 25, xp: 1.1, [
            S("The Regent's physicians did their work upriver, in halls of mirror. Since the night he fell, the glass there has been walking. Maren wants their bench-book read, and the one mirror that was never hung.",
              [O("Read the physicians' bench", .flag("used.reach3.bench"), 1, in: "reach3"), O("Read the Queen's glass", .flag("used.reach3.mirror"), 1, in: "reach3")]),
            S("Ysolde Marrane wrote on her own mirror with a diamond, and what she wrote changes what the Compact is. Maren has to be told. I do not know how.",
              [O("Tell Maren Quill", .talk("maren"))]),
        ], closing: "The fire the Compact kept was never a fire. It is the wyrm's egg, held warm and unhatched for three hundred years as surety for its mother's sleep. We have been collecting on a ransom."),
        Q("firstfire", "What Was Kept", "pell", 28, xp: 1.5, [
            S("A goblin who signs herself with a knot sent a letter down the river in Pell's boat. She says she will wait at the door of the Roost, and that we have been reading her handwriting for a long time.",
              [O("Meet Nix at the door of the Wyrm's Roost", .flag("met.nix"), 1, in: "ember3")]),
            S("Nix asks that the First Fire be lifted out of the giants' forge and laid on the slack chain in the Roost, and no bell rung. Maren asks that the bells be rung and the debt collected. Each of them is certain. I can do one.",
              [O("Settle the debt under the mountain", .flag("debt.settled"), 1, in: "ember3")]),
            S("It is settled, in the sense that it cannot now be settled any other way. Fordwatch will have to be told, and Fordwatch will have opinions.",
              [O("Say in Fordwatch what was done", .talk("maren"))]),
        ], closing: "I have written down what we did at the end of it, and who asked us to, and who asked us not to. I have not written whether we were right. Maren says that column is always left blank."),
    ]

    // MARK: Things to read

    static let weaveNotes: [Note] = [
        Note(id: "reckoning", title: "Krag's Reckoning", text: "Cut into the back of the warlord's shield-rack, where only he would stand to read it:\n\nMY FATHER GORTH TOOK THE LAMP WOMAN'S SILVER. FORTY PIECES AT EACH FIRST SNOW. FOR IT NO ORC WALKED BELOW THE SECOND STONE. TWENTY WINTERS.\n\nI TOOK IT AFTER HIM. MY FATHER SAID: WHAT PAYS ONCE TO BE LEFT ALONE WILL PAY AGAIN. THE VALLEY IS A FIELD AND THE LAMP WOMAN BRINGS IN ITS HARVEST. SILVER BUYS GRAIN FROM THE FAT MAN WHEN THE RIVER GOES HARD.\n\nNOW THE RED HANDS PAY STEEL, AND STEEL DOES NOT ASK ME TO STAY ON MY HILL. LAMP WOMAN: YOUR DOOR IS OPEN.",
             by: ["narrator", "krag", "krag", "krag"])
            .plain("For twenty winters the orcs stayed on their hill because someone they call the lamp woman paid them forty silver every winter. That is Edda. Krag's father took the money, then Krag did. They learned that the valley will pay to be left alone. Now the red-handed goblins pay better, in steel, so Krag no longer keeps the deal."),
        Note(id: "blaze", title: "The Blazed Oak", text: "An oak three men could not ring with their arms. Blazes climb the trunk, a woodward's count of the wolves in the wood, one cut a year, in two hands: the lower ones broad and sure, the upper ones made by someone who had to reach.\n\nNine. Nine. Eight. Eleven. Nine.\n\nAnd this year's, cut deep, with lines beneath it:\n\nThirty-one, in one night, in file. They lift the latch on a fold with the nose. They leave a snare sprung and the bait gone. The pups watch my mouth when I talk.\n\nThe grey one is no wolf. Look at the ears. He is somebody's dog, and he has been listening to people his whole life.\n\nThey take a stag a day. The wood has not got a stag a day. — S. Alder",
             by: ["narrator", "narrator", "narrator", "sela", "sela", "sela"])
            .plain("Sela counts the wolves in this wood each year. There used to be about nine. This year there are thirty-one, and they act trained: they open gates and take bait from traps. Their leader is not a wolf. He is a dog who grew up around people. There are too many for the wood to feed."),
        Note(id: "stoneyard", title: "The Stacked Stones", text: "The grant-stones of Orlenne, forty and more, laid on timber baulks as carefully as eggs. Not one is chipped. Beside the stack is a slate in the same small neat script as the orders from Rukk's strongbox, with the same trade-tongue line beneath:\n\n\"Stones home: forty-three. Broken: none. A boundary lifted is not a boundary broken. Lay them as they lay, facing as they faced. She will want to see that they were kept.\"\n\nThe ground around the stack is scored in rings, as if the quarry's own rock had got up and walked round it, again and again, without once touching it.",
             by: ["narrator", "goblin", "narrator"])
            .plain("The goblins did not smash the boundary stones. They carried all forty-three here unbroken and stacked them with great care, facing the way they used to. The note says she will want to see they were kept. Whoever the goblins are doing this for is a she."),
        Note(id: "quarryface", title: "The Quarry Face", text: "The oldest cut in the quarry, where the first block came out. One stone was squared here and never lifted: it is still part of the wall. The letters are the same square hand as every boundary stone in the valley, but there are more of them:\n\nHERE ENDS THE GRANT OF ORLENNE. THE CITY SHALL NOT PASS THE STONES. WHAT LIES BEYOND IS HERS, AND WHAT IS KEPT FOR HER SHALL BE KEPT WHOLE.\n\nEvery stone that was set on the boundary carries the first line only. Somebody decided, three hundred years ago, how much of this the valley needed to read.",
             by: ["narrator", "orlenne", "narrator"])
            .plain("The very first boundary stone says more than the others. The city of Orlenne was not allowed past the stones. The land beyond belongs to her, and something is being kept for her. Long ago, someone chose to carve only the first line on all the other stones, so people would not know the rest."),
        Note(id: "courtroll", title: "The Court Roll", text: "A sheet of lead nailed beside the door, each name punched through with an awl, in the order they were called in on the last night:\n\nHALVARD MARRANE, REGENT. HIS CHAMBERLAIN. HIS CHANCELLOR. HIS CAPTAIN OF THE BRIDGE GUARD. FORTY-ONE GENTLEMEN AND LADIES OF THE HALL. THE PHYSICIANS IN ATTENDANCE, SEVEN.\n\nYSOLDE MARRANE, CONSORT: CALLED THREE TIMES. NOT PRESENT. THE REGENT DIRECTS THAT HER GLASS BE BROUGHT IN HER PLACE.\n\nBelow the last name someone has scratched one more line, with a different tool and a great deal less skill. It says that the ferry waited until the tide turned, and that nobody else came.",
             by: ["narrator", "orlenne", "orlenne", "narrator"])
            .plain("This lists everyone the Regent called into the hall on the last night, to be made undead with him. His wife Ysolde was called three times and did not come, so he had her mirror brought instead. Someone added that the ferry waited for others to escape, and nobody else came."),
        Note(id: "knotboard", title: "The King's Knot-Board", text: "A plank hung with knotted cords: the goblin king's own record, one cord a day. The early cords are tidy. Lately they are hardly knots at all, the same loop tied over and over, tighter each time, like a word repeated until it stops meaning anything. A trade-tongue gloss is painted under the oldest, for envoys the King no longer receives:\n\n\"The King hears the Sleeper. The King speaks for the Sleeper. The King will wake the Sleeper, and the Sleeper will love the King.\"\n\nAnd lower down, small, in red ochre, a painted knot: a hitch, drawn the wrong way round. Under it, in a neater hand:\n\n\"He has it wrong, and he cannot hear me any more. If you can read this, it was written for you. So was the rest.\"",
             by: ["narrator", "skrit", "narrator", "nix"])
            .plain("The goblin king keeps his diary in knots. The dragon's song has taken over his mind, and his knots no longer make sense. Below, someone else has painted a backwards knot and a message meant for you: the king has it wrong, and this and the other writing you found were left for you on purpose."),
        Note(id: "roster", title: "The Relief Roster", text: "A bronze plate by the Forgemaster's anvil, ruled in columns: the watch, and who stands it. The first columns hold thirty names in rotation. Each column has fewer. The last hundred are one name.\n\nTHE TITHE FED THE WARDERS. NO TITHE HAS COME UP SINCE THE WATER. WE ATE THE HOUNDS' SHARE. THEN WE ATE LESS.\n\nTHE LITTLE ONES BANK THE FIRES AND THINK THEY ARE FREEING SOMETHING. I RELIGHT THEM. I AM ONE AND THEY ARE MANY.\n\nTHE FIRST FIRE TURNS WHEN IT IS SUNG TO. I DO NOT SING. LATELY I FIND THAT I HUM.",
             by: ["narrator", "brann", "brann", "brann"])
            .plain("Giants used to take turns guarding the forge. No payment of food has come since the city drowned, so they starved or left, and now only Brann is left. The goblins keep putting the fires out and he keeps relighting them. The first fire turns when someone sings to it, which a fire should not do."),
        Note(id: "bench", title: "The Physicians' Bench", text: "A bench of black glass, and on it a book whose leaves are thin mirror. The writing is scratched into the silver from behind, so that it reads true only in reflection:\n\nTHE REGENT ASKS THAT HE SHALL NOT DIE. WE ANSWER THAT A MAN IS HIS LIFE AND HIS LIKENESS, AND THAT WE CAN PART THEM. THE LIKENESS WE KEEP HERE IN GLASS, WHERE NOTHING AGES. THE BODY, HAVING NO LIKENESS TO GROW OLD IN, CANNOT FINISH.\n\nFORTY-NINE LIKENESSES TAKEN IN ONE NIGHT, THE SUBJECTS NOT CONSULTED. ONE TAKEN EARLIER, FROM A SUBJECT WHO STRUCK THE OPERATOR AND LEFT. HER LIKENESS IS COMPLETE. SHE WILL NOT MISS IT WHERE SHE IS GOING.\n\nFOR WHOEVER KEEPS THIS HOUSE AFTER US: THE LIKENESSES ARE QUIET WHILE THE BODIES REIGN. WE HAVE NOT TRIED WHAT THEY DO OTHERWISE.",
             by: ["narrator", "orlenne", "orlenne", "orlenne"])
            .plain("The Regent's doctors found a way to stop people dying. They split a person from their likeness (their reflection) and kept the likeness in a mirror. Without it the body cannot grow old or die. They did this to forty-nine people in one night without asking them. One was done earlier: a woman who hit the doctor and left."),
        Note(id: "queensglass", title: "The Queen's Glass", text: "A tall mirror in a frame of drowned oak, the only thing in these halls that shows you as you are. Someone has written on it with a diamond, in a hand that began steady:\n\nHalvard. You will have this brought to stand in my place, so I am writing where you must look. I have been under the mountain. I made the Forgemaster show me the fire we keep. It is in the first crucible, and it is not a fire. It turned over when I spoke to it.\n\nWe did not chain a wyrm. We took her egg while she slept on it, and set it in coals just warm enough that it would never hatch and never die, and woke her to a bargain. She lies in the chain so that we will go on keeping it warm. That is the whole of the Ember Compact. The tithe is conscience money. She has never touched a grain of it.\n\nI asked you to give it back. You said the forge would go cold, and the river with it, and that you would not be the Marrane who ended Orlenne. So you mean to sit in that chair for ever instead, and call it duty.\n\nI am with child. I have not told you, and now I shall not. Give you an heir and you will stop this, and die like a man, and the bargain will pass to my son and to his, and she will lie in that chain until the mountain wears down. I will not bear a jailer.\n\nI have told the tide-priests what you intend. They have the sluices. I am going upriver on the ferry with whichever of them can still look at me. Keep my likeness. It is the only part of me that ever agreed with you.",
             by: ["narrator", "ysolde", "ysolde", "ysolde", "ysolde", "ysolde"])
            .plain("The Regent's wife Ysolde found out the truth. The fire the bargain keeps is not a fire. It is the dragon's egg, stolen while she slept and kept just warm enough never to hatch. The dragon stays chained so her egg will be kept alive. Ysolde asked her husband to give it back and he refused. She was expecting a baby and hid it from him, so the bargain could not be handed on. Then she told the priests, who flooded the city, and she left by the ferry."),
    ]

    // MARK: The account

    /// The story so far, as it will one day be written down: a chapter is added to the journal
    /// when its condition first holds. Where two chapters share a place, only one can ever hold.
    public static let chapters: [(when: Cond, note: Note)] = weaveChapters + act4Chapters
    static let weaveChapters: [(when: Cond, note: Note)] = [
        (.done("first_pull"), Note(id: "ch.lamp", title: "I. A Lamp in Daylight", text: "Fordwatch was a toll town with nothing left to charge a toll on. The river brought it barges, and the barges brought it grain, and above it on the hill the orcs of Tuskhold did what orcs do, which for twenty winters had been remarkably little. Nobody in the town remarked on it. A quiet you have not paid for is not a thing people look at closely.\n\nThe Lamplighters kept a hall on the square with a lamp over the door that burned at noon. The guildmistress was a woman called Edda Rourke, who had one hand on a ledger and one rule, and the rule was: one at a time. She had the newcomers prove they could count that far. They could. She wrote them into the book in pencil.\n\nIt is as well to say at the start that they were good people, the ones she wrote down that season. It matters later. They were about to become the strongest thing in the valley, and a great many persons were going to bring them a great many reasons.",
              by: ["narrator", "narrator", "narrator"])
            .plain("The start of the story. Fordwatch is a quiet town, and nobody asks why the orcs have left it alone for twenty years. Edda runs the Lamplighters and has one rule: one at a time. Your adventurers are good people. Remember that, because they are about to become very powerful, and many people will want things from them.")),
        (.done("strongbox"), Note(id: "ch.hands", title: "II. A Small Neat Hand", text: "The first odd thing was that an orc scout had begun to write things down. The second was that the writing in his strongbox was not his. It was small, patient and trained, and beneath every line of goblin script ran a line of trade-tongue, as if the writer had wanted to be quite sure of being understood by someone.\n\nThe archivist read it in a breath. Somebody was paying orcs to lift the old boundary stones of Orlenne out of the ground, whole, and paying more for the ones that arrived unchipped. She found this funny for as long as it took her to look at the seal.\n\nNobody asked, then, why a goblin would trouble to translate. It is the kind of question that only looks like a question afterwards.",
              by: ["narrator", "narrator", "narrator"])
            .plain("The orders in the orc scout's box were written by a trained goblin, with a translation under every line so you could read them. Someone is paying orcs to dig up Orlenne's old boundary stones without breaking them. Nobody yet asks why a goblin would bother to translate. That question matters later.")),
        (.done("cairn"), Note(id: "ch.hill", title: "III. The Hill", text: "Every town has a place it does not go. In Fordwatch it was Trainer's Hill, and more exactly it was the east side of it, past the first big rock, where three names were cut in a cairn with a sword point and a fourth line was cut underneath with something less suited to the work.\n\nEdda Rourke had been a puller once: the one who goes up alone and comes back with a single enemy behind her. One day she came back with the hill. She ran to the only people she trusted, and they stood up.\n\nShe gave the Lamplighters her boots when they told her the cairn still stood. She said she had nowhere left she needed to get away from. This was not true, but she did not know it yet, and neither did they. There was a column at the back of her ledger in a smaller hand.",
              by: ["narrator", "narrator", "narrator"])
            .plain("Edda's job was to lure one enemy at a time. Once she came back with a whole hill of orcs chasing her and ran to her three friends, who died defending her. She says she is done running from it. The last lines hint she has another secret, written in the back of her book.")),
        (.done("warlord"), Note(id: "ch.krag", title: "IV. A Paid Orc", text: "They killed the warlord in his own hall, and all of them walked back, and Edda Rourke closed the ledger for one evening. The town was pleased. The grain factor gave away bread. It was, by any reckoning the town knew how to make, a clean thing cleanly done.\n\nThat night every wolf that Krag had broken to his horn came off the slope together and went north into the Antler Wood.\n\nThis is how it went, for the Lamplighters, from then on. They would settle a thing, and it would be right to settle it, and somewhere out of sight the bill would be presented to somebody else. They were slow to see the pattern. People who are winning usually are.",
              by: ["narrator", "narrator", "narrator"])
            .plain("You killed the orc warlord and the town was glad. But that same night all of his trained wolves moved into the Antler Wood, where they are now someone else's problem. This keeps happening in the story: you fix one thing, and somewhere else another person pays for it.")),
        (.done("greymane"), Note(id: "ch.dog", title: "V. The Dog", text: "He had been born under a cart, in a fold on the lower slope, the white pup of a white mother whose whole work was to lie among sheep and be the reason nothing came. He remembered wool and the smell of milk. He remembered the night the folds burned, and a hand that lifted him by the scruff and was not unkind about it.\n\nAfter that there was the horn. There was a collar of iron, and a voice that said the same sounds every day until the sounds had edges and he could tell one from another: come, and hold, and that one. He was not a wolf, but the wolves of the slope were what there was to guard, so he guarded them. He taught them the sounds. Their pups came out of the den already listening.\n\nWhen the horn stopped he waited a night for it. Then he did what his mother's blood told him to do with a flock when the fold is gone, and led them away from the burning. He found them a wood. He kept them in file. They were so clever, by then, his grey children; they could open anything, and they were eating the wood to the bone, and he did not know how to teach them to stop. Nobody had ever said that sound to him.\n\nHe was very old when the Lamplighters came through the trees. He knew what they were. He put himself between them and the flock, because that was the whole of his work, and he was the reason nothing came.",
              by: ["narrator", "narrator", "narrator", "narrator"])
            .plain("This is told from the side of Greymane, the leader of the wolves. He was a sheepdog puppy stolen by the orcs and trained to guard their wolves. When the orcs were gone he led the wolves somewhere safe, as a sheepdog would. He was not evil. He died protecting his pack from you, because guarding was the only job he knew.")),
        (.done("offices"), Note(id: "ch.frogs", title: "VI. What the Frogs Keep", text: "Orlenne lay downstream with its roofs under green water and its causeways a hand above, and frogfolk lived in it, and Fordwatch had always assumed they had simply moved in, as damp does.\n\nThey had been asked. At the end, when the tide-priests had drowned their own city and could not bear to stay and look at it, the last of them went to a frog and said: this must be sung every tide, for ever, or what is under the water will come up. Will you? And the frog said yes, as one might agree to mind a neighbour's fire, and her children's children were still minding it.\n\nThe Lamplighters learned this from a mystic called Oolu, who counted voices where his lord counted spears. They carried it home to a priest who had thought she was the last of something. Then, because the road to the Regent's seal ran through the Froglord's court, they went back down and began reducing the number of voices.",
              by: ["narrator", "narrator", "narrator"])
            .plain("The frogfolk did not just move into the drowned city. The last priest asked them to sing every tide, forever, to keep the undead under the water, and they agreed. Then, because your road to the Regent's seal went through the frog lord's court, you went back and killed some of the singers.")),
        (.done("silver"), Note(id: "ch.silver", title: "VII. The Lamp Silver", text: "For twenty winters no orc had come below the second stone. The warlord's father had been paid forty silver at each first snow to see that none did, and the warlord after him. The silver came from the Lamplighters' strongbox. It was the dead-share: what the Hall owes the kin of every name with a line through it. Three of those names were on a cairn.\n\nSo the farms had stood, and children had been born in them who never saw an orc, on money owed to an eight-year-old girl in the Antler Wood. And in the winter the river froze, that same silver came down the hill in an orc's fist and bought the town's grain from a factor who hated himself for selling it. It is difficult to find the villain. Several people have looked.\n\nThe guildmistress had bought her valley a peace she could not afford with coin that was not hers, for the best reason there is. Only it was not a peace. On the hill it was rent: a thing the valley paid at each first snow because it was afraid, and would therefore pay again. It held until somebody offered steel, and then the orcs came down knowing to the piece what the valley thought it was worth. The Lamplighters might have taken more warning from this than they did. They were about to be offered a river.",
              by: ["narrator", "narrator", "narrator"])
            .plain("Edda secretly paid the orcs every winter to stay away. She used money the guild owed to the families of its dead members, including a little girl called Sela. It kept the farms safe for twenty years. But paying a bully only teaches him that you pay. When someone offered the orcs more, they attacked. It is hard to say who the villain is.")),
        (.done("restless"), Note(id: "ch.regent", title: "VIII. The River on Top", text: "Halvard Marrane, last Regent of Orlenne, had sat on his throne in the dark for three hundred years because a contract said the wyrm would sleep for as long as a Marrane reigned, and he had no heir, and so he had declined to stop. His court sat with him. They had not been consulted.\n\nHe had scratched a confession into his altar with his signet. It ended: would someone of my blood come and tell me it was enough. The Lamplighters read it, and lit his candles, and then they killed him, which was a mercy and had been asked for. The ground shook as he fell.\n\nThe archivist who sent them was the someone of his blood. She had known the clause for eleven years and had filed it under figures of speech. She said so, afterwards, standing among her fallen lamps. It was the first wholly honest thing she had told them, and it was that their best day's work had just woken a dragon.\n\nThe guildmistress nailed a notice to the Hall door the next morning: no work from the archive but through her, and read twice. The archivist crossed the square in front of everybody and signed under it. Fordwatch had believed her for eleven years without thinking about it, which is the only way anyone is ever believed. That was gone. Being sorry did not bring it back, and she had known it would not when she opened her mouth.",
              by: ["narrator", "narrator", "narrator", "narrator"])
            .plain("The last Regent stayed undead for three hundred years so the bargain would hold, and you ended him out of mercy. But Maren had known this would wake the dragon and did not tell you. She is his relative. Because she lied, the town stopped trusting her, and saying sorry does not fix that.")),
        (.done("sledges"), Note(id: "ch.hers", title: "IX. Hers", text: "The stones had not been broken. That was what the tinker could not get past. Forty-three boundary stones dragged a dozen leagues on sledges and laid down on timber in the quarry they were cut from, facing as they had faced, by people who were paid extra to be gentle.\n\nIn the quarry wall was the first stone ever squared, which had never been lifted, and it carried two lines more than its children did. The city shall not pass the stones. What lies beyond is hers.\n\nThe archivist said it was a mason's error for 'heirs'. She said there was a paper on it. She went very formal, and then she turned the rubbing face up again and looked at it for some time. An archivist can make a document mean a good many things, but she has to be alone with it afterwards.",
              by: ["narrator", "narrator", "narrator"])
            .plain("The goblins carried the boundary stones gently back to the quarry they came from. The first stone there says the land beyond belongs to her. Maren says the word is a spelling mistake, but she knows it is not. She does not want it to be true.")),
        (.done("jailer"), Note(id: "ch.jailer", title: "X. The Jailer", text: "Under Emberdeep the goblins heard something through the rock that sounded like the best song they had ever half remembered, and were sure it was meant for them. Their king had stopped being able to tell its voice from his own. A tinker called Hesk had walked out the day his sister began to hum it in her sleep.\n\nBelow the goblins was a forge, and at the forge was a giant called Brann who had stood one shift for three hundred years because no relief had come. Everyone had taken him for the wyrm's servant. He was its warder. The Lamplighters relit his four crucibles, and the river at Fordwatch rose a hand that week and ran warm, and a grain factor cut a notch in a stick.\n\nThe first crucible had always been different from the others. The slate said to leave it alone. It made a small sound, like a kettle deciding. The Lamplighters noted this, as one notes the weather, and went home.",
              by: ["narrator", "narrator", "narrator"])
            .plain("Goblins hear a beautiful song through the rock and think it is for them. Hesk left home when his sister started humming it. The giant Brann has guarded the forge alone for three hundred years. He is the dragon's jailer, not its servant. You relit his fires and the river at Fordwatch turned warmer. The first crucible is different: it ticks like a kettle. That is a hint for later.")),
        (.done("glass"), Note(id: "ch.glass", title: "XI. The Queen's Glass", text: "The Regent had had a wife. She is on no roll of the court, because on the last night she was called three times and was not present, and he had her mirror carried in to stand where she should have stood.\n\nShe had gone under the mountain and looked into the first crucible. It was not a fire. It was an egg, taken from beneath a sleeping wyrm three centuries before and kept in coals just warm enough that it would neither hatch nor die. The mother lay in the chain so that the keeping would go on. That was the whole of the Ember Compact. Everything else, the tithe and the seal and the five fine clauses, was manners.\n\nYsolde Marrane was carrying the Regent's son. She did not tell him. An heir would have let him die like a man and hand the bargain on, and she would not bear a jailer; so she told the priests instead, and they drowned fifty people to stop one, and she went upriver on the ferry with no reflection in the water. Every hand in this account is dirty. Hers were at least her own.",
              by: ["narrator", "narrator", "narrator"])
            .plain("The big secret. The fire kept by the bargain is a dragon's egg, stolen long ago and kept from hatching. The dragon stays chained so her egg stays alive. The Regent's wife Ysolde found out. She hid that she was having a baby so the bargain could not be passed on, and told the priests, who drowned the city to stop the Regent. Nobody in this story has clean hands.")),
        (.flag("met.nix"), Note(id: "ch.nix", title: "XII. A Letter by Water", text: "The orders in the strongbox, the chit in the pay chest, the instructions on the wall above the idols: one hand had written all of them, and it had written them in trade-tongue so that the Lamplighters could not fail to follow. The goblin king had not held a pen in two years. His wyrm-speaker Nix had held it for him, and she had needed someone who could walk into Orlenne.\n\nShe was the tinker's sister. She had never been lost. She had worked out, alone among her people, what the song was: a mother saying I am here to a child she could hear and could not reach. And she had used the best-meaning people in the valley as a lever to break the bargain, and now sat with her hands open at the door of the Roost to ask them, without tricks, for one thing more.\n\nSo the Lamplighters stood between two women who were each certain. One said: ring the bells, name the debt, collect it, and keep your valley warm. The other said: give back what was taken, and find out what she is. Both had lied to them. Both were sorry, and would do it again, and both had paid for it in the only coin a liar has. The Lamplighters heard each of them out and took neither at her bare word. They went to the tinker, the ferryman and the priest and asked what was so. It took longer. Nobody thought that unfair, the two of them least of all.",
              by: ["narrator", "narrator", "narrator"])
            .plain("All the notes you found were written by one goblin, Nix, who is Hesk's sister. She was never lost to the song. She worked out that the song is the dragon mother calling to her egg, and she tricked you into breaking the bargain. Now you must choose. Maren says ring the bells and kill the dragon. Nix says give the egg back. Both lied to you, so you asked other people what was true before deciding.")),
        (.all([.done("firstfire"), .flag("end.returned")]), Note(id: "ch.paid", title: "XIII. Paid", text: "They carried it down through the dark, warm as bread, turning toward each of them as they spoke. They rang nothing. They laid it on the slack chain and stepped back, and what came out of the dark took it up as a cat takes a kitten, and it hatched in her mouth, and three hundred years of one sentence stopped in the middle.\n\nShe went over Fordwatch at dusk, very high. She did not look down. That was the whole of her vengeance: the valley was not worth a glance. The river began to fall the same week. There is ice at the ford now by the solstice, and the forge is cold, and the giant who kept it lay down beside the first crucible and has not been disturbed.\n\nBelow Orlenne the dead are only dead. The frogfolk sing the turn anyway. Under the mountain the goblins woke with their own thoughts, and some were angry and some were ashamed. It is a poorer valley. Nobody in it is owed anything.\n\nI have written 'the archivist' throughout, as though she were someone else. I mean me. My family built the chain and I sent these people to break it without telling them what it held. They gave it back. I would have found a clause.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You gave the egg back. The dragon took it, it hatched, and she flew away without hurting anyone. Without her heat the river now freezes and the forge is cold, so the valley is poorer. But the dead are at rest, the goblins have their own minds back, and nobody owes anybody anything. At the end, Maren admits she is the one writing this account.")),
        (.all([.done("firstfire"), .flag("end.kept")]), Note(id: "ch.kept", title: "XIII. Kept", text: "They rang the bells in the order the Regent paid, and the wyrm answered to her name, and a handful of them killed her under her own mountain. It was the greatest feat of arms the valley has seen and they have never liked to hear it called that.\n\nThe egg stayed where it was. The forge is lit and the river runs warm, and Fordwatch has more barges than it has moorings. The grain factor sends barley up to the giant. Six of the Hall stand at the forge door in shifts, which they call relief, and the town calls them the garrison, and nobody remembers quite when the Lamplighters began to be asked before anything was decided.\n\nThey had come to help. Then they had been the only ones who could, and then the ones who had, and it is a short walk from there to the head of the table. They are good people still. The Marranes were good people for a hundred years.\n\nBelow Orlenne the dead have not quieted, because a debt with an heir is still a debt. The first crucible ticks. I have written 'the archivist' throughout, as though she were someone else. I mean me, and I have put this account where it will be found on the day that thing hatches, so that whatever it does to us it will at least have been told the truth.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You killed the dragon and kept the egg in the forge. The town is warm and rich, and guild members now guard the forge. But the people who guard the fire are becoming the people who rule the town, just like the old rulers of Orlenne. The dead are still restless, and one day the egg will hatch. Maren admits she is the one writing this.")),
        (.all([.done("firstfire"), .flag("end.given")]), Note(id: "ch.given", title: "XIII. Given", text: "They rang the bells in the order the Regent paid, and the wyrm answered to her name, and a handful of them killed her under her own mountain. Then they stood in a town full of people with good reasons and gave her child to the goblins.\n\nNix has it. It is being raised under the mountain by the people who heard its mother best, and it is being told all of it: who took it, who kept it, who killed her, and who was sorry. The singers have turned to it. The tinker went home for the first time in nine years and was told he had got fat.\n\nNobody knows what this will come to. A dragon raised on the truth by a nation that feels its every mood through the rock is not a small thing to have made. The river still runs, a little cooler. The dead under Orlenne are not quiet, and will not be until the heir of the debt says that it is paid, and it cannot yet speak.\n\nI have written 'the archivist' throughout, as though she were someone else. I mean me. I am going under the mountain in the spring, to be the one of my name it can ask. That seems to me the least a Marrane can do, and it is certainly the most that one has.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You killed the dragon, then gave her egg to the goblins. Nix is raising it and telling it the whole truth. Nobody knows how that will turn out. The dead are still restless until the young dragon can say the debt is paid. Maren, who is writing this, will go under the mountain so it has one of her family to ask.")),
        (.all([.done("firstfire"), .flag("end.cold")]), Note(id: "ch.cold", title: "XIII. Cold", text: "They rang the bells in the order the Regent paid, and the wyrm answered to her name, and a handful of them killed her under her own mountain. Then Edda Rourke wrote one line in the ledger under her own name and nobody else's, and the coals were raked out of the first crucible.\n\nIt took four days to stop ticking. The giant sat by it the whole time. Under the mountain the song ended twice, and the ones who had nothing else in their heads are fed with a spoon now by the ones who had.\n\nThere is no bargain left in the valley. No toll goes up any hill, no fire is kept, no one will ever come out of that mountain with our name in its mouth. The river freezes. The Lamplighters light the way-lamps across the ice, which is the work they were named for. The dead under Orlenne cannot be paid, there being no one left to pay, and the frogfolk have sent for more voices.\n\nI have written 'the archivist' throughout, as though she were someone else. I mean me. I did not choose, this time; I had chosen once already. I do not know if it was right. I know that it is finished, and that I had begun to think nothing my family started ever would be.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You killed the dragon, and then Edda had the egg's fire put out, so the egg died too. She took the blame alone. There are no more bargains and nothing is owed, but the river freezes, and the goblins who lived only for the song are left empty. Maren, who is writing this, does not know if it was right.")),
    ]

    // MARK: People

    private static let gWolves = Cond.all([.fresh("greymane"), .level(10)])
    private static let gSilver = Cond.all([.done("greymane"), .fresh("silver")])
    private static let gVoices = Cond.all([.done("offices"), .fresh("voices"), .any([.flag("slain.uggul"), .level(13)])])
    private static let gSledges = Cond.all([.fresh("sledges"), .level(16)])
    private static let gGlass = Cond.all([.done("restless"), .fresh("glass"), .level(24)])
    private static let gLetter = Cond.all([.done("glass"), .fresh("firstfire"), .level(26)])
    /// The wyrm is dead and the egg is still in the forge: Fordwatch is arguing over it.
    private static let deciding = Cond.all([.stage("firstfire", 2), .flag("slain.vaskyr"), .not(.flag("end.returned"))])
    private static let over = Cond.done("firstfire")
    private static func ended(_ how: String) -> Cond { .all([over, .flag("end." + how)]) }
    private static let endedOwed = Cond.all([over, .any([.flag("end.kept"), .flag("end.given")])])

    /// What the weave adds to people who were already there. `front` is heard before anything they
    /// said before; `late` only when nothing more pressing is waiting.
    static let more: [String: (front: [Topic], late: [Topic])] = [
        "edda": (front: [
            T("hail", .stage("silver", 1), [
                "*Her hand is flat on the ledger before you have said a word.*",
                "You've been back in Krag's hall, and Wenna's girl has stood in my square for a month not coming in. I can add. Say [what you read].",
            ])
                .plain("Edda has guessed that you found out her secret in Krag's hall. She wants you to say out loud what you read."),
            T("what you read", .stage("silver", 1), ask: "Forty silver at first snow. Twenty winters. From the lamp woman.", [
                "Yes.",
                "*She opens the ledger at the back. There is a column there in a smaller hand than the rest.*",
                "Gorth came down to the second stone the winter after the cairn. He'd lost orcs that day too. He said: forty, and we stay up. I had forty. It was Bran's and Wenna's and Osric's dead-share: the third of a year's take that the Hall owes the kin of its dead, sat in the strongbox waiting for me to have the face to carry it to their doors. I never had the face. So I gave it to him instead, and nobody died that year. And then it was the next year.",
                "I told myself I was buying a peace. I was teaching a hill that this valley pays. Gorth never thought of it as a bargain. It was his rent. Krag grew up counting on it, and the day somebody offered him more he wrote that my door was open. That's what paying a bully gets you. Not quiet. A bully with a regular income, who knows where it comes from.",
                "Twenty winters. I can show you every farm that's standing. I can't show you what I'd say to Sela Alder. I've tried it in this chair every night since she was eight.",
                "You were asked to tell her first. I'm asking you to [let me tell her]. Not to spare me. So she hears it from the one who did it. But it's yours to carry now, and I'll not make you.",
            ])
                .plain("Edda admits it. After her friends died she owed money to their families and was too ashamed to take it to them. She gave it to the orcs instead, every year, so they would stay away. She thought she was buying peace. Really she taught the orcs that the valley pays, so when someone offered more they attacked. Sela asked to be told first. Edda asks you to let her tell Sela herself. It is your choice."),
            T("let me tell her", .stage("silver", 1), ask: "Tell her yourself. Today.", [
                "*She stands. You realise you have never seen her leave the table.*",
                "I'll go out to the wood now, before I find a reason. Here. It's the lamp, off my own collar. If I don't come back from the Antler Wood, somebody ought to have it who knows what it cost.",
            ], [.flag("silver.kept"), .advance("silver"), .loot("q.lamppin")])
                .plain("You let Edda tell Sela herself. She goes to the wood straight away, before she loses her nerve. She gives you her own lamp pin."),
            T("hail", deciding, [
                "*The ledger is shut. Her hand is not on it.*",
                "I've had Tam in here with his river-stick, and the tinker with his sister's letter, and Maren telling me she won't tell me anything. So I'll say mine and then it's yours.",
                "I know what it is to pay a thing on a hill to keep quiet. It looks like it works. All the while he is learning that you pay, and what he has learned he will sell to whoever bids higher. That's all a bargain like that ever is: an auction you haven't lost yet.",
                "Keep that fire and Fordwatch is Orlenne with better bread, and you lot are its Marranes. Don't look at me like that. Half the town already asks the Hall before it sneezes. Give it to the goblins and it's their Orlenne. Either way there's a dragon in a hundred years with our name in its mouth.",
                "Rake the coals out. It's a hard thing and I'll put my name to it, not yours. No more lines in my book because of something somebody kept. Will you [let it go cold]?",
            ])
                .plain("Edda gives her view on the dragon's egg. Keeping it means the guild ends up ruling the town, like the old rulers of Orlenne. Giving it to the goblins just moves the same problem to them. She wants the fire put out so there are no more bargains. That means the egg dies. She will take the blame herself. Saying yes here is one of the endings."),
            T("let it go cold", deciding, ask: "No more bargains. Let it go cold.", [
                "*She opens the ledger, writes, blots, and turns the book round so you can read it. One line: The First Fire. Put out by order of E. Rourke. No other name.*",
                "That's so it's findable. When somebody comes asking who did it, and they will, in my time or after, the book says me.",
                "Ice on the ford this winter, then. We'll light the way-lamps across it. First time in forty years the Hall will have done what it's called. Take this. It hung over the door.",
            ], [.flag("end.cold"), .advance("firstfire"), .loot("q.lamp")])
                .plain("You chose Edda's ending. The fire is put out and the egg dies. Edda writes that she alone ordered it, so anyone who asks later will blame her and not you. The river will freeze this winter. She gives you the lamp from over the guild door."),
            news("edda.returned", ended("returned"), [
                "It went over at dusk, and I counted you all back in before I looked up. Old habit.",
                "Nobody's name got a line through it under that mountain. Not ours and not hers. I didn't know that was a thing a day could be.",
                "*She looks at the lamp over the door, burning in daylight.* It'll be a hard winter. We've had those. I had you down in pencil, you know. I've gone over it in ink.",
            ])
                .plain("The dragon flew away and nobody died, not on your side and not on hers. Edda did not know a day could end that well. Winter will be hard, but she now trusts you fully: she has written your names in ink."),
            news("edda.kept", ended("kept"), [
                "Tam wants six of the Hall at the forge door, in shifts, for ever. Relief for the giant. I've said yes.",
                "*Her hand is flat on the ledger again.* I'd like it noted that I said yes with my eyes open. I know what a toll looks like. I know what it looks like when everyone's grateful, too. That's the part to watch.",
            ])
                .plain("Guild members will now guard the forge forever. Edda agreed, but she is uneasy. She knows what it looks like when a town starts paying and thanking its guards, and warns that this is the thing to watch."),
            news("edda.given", ended("given"), [
                "The tinker's sister sent a goblin up to ask for a lamp. One of ours, for the forge door. So the little one would see a light kept, she said.",
                "I gave it. I don't know what I think. I notice I gave it.",
            ])
                .plain("The goblins asked for one of the guild's lamps to hang by the forge, so the young dragon sees a light being kept. Edda gave it. She is not sure how she feels."),
            news("edda.maren", .all([.done("restless"), .fresh("ashore")]), [
                "*There is a sheet nailed to the Hall door. The nail has been driven by somebody angry.*",
                "Read it on your way out. Anything the archive asks of you comes past me first and is read twice. She knew what that clause said, and she sent you under the drowned city not knowing. I don't care that it was mercy. You weren't told.",
                "She came across the square and asked to sign under it. I let her. It's the one right thing she's done this week and it doesn't buy the rest back. Nobody here will take her bare word again, and she'll be an old woman before that mends, if it does.",
                "That's what a lie costs, and I'd have you know the size of it. It isn't the one thing you lied about. It's everything you say afterwards.",
            ])
                .plain("Edda is angry with Maren. Maren knew that ending the Regent would wake the dragon and sent you without telling you. Now any job from Maren must go through Edda first. Maren accepted that. The lesson: a lie does not only cost you that one thing. People stop believing everything you say afterwards."),
            news("edda.sela", .all([.flag("met.sela"), .fresh("silver")]), [
                "Wenna's girl is in the square. *Her hand has gone flat on the ledger.* She has her mother's way of standing.",
                "Don't bring her in. She won't come, and I'd not know what to do with my face if she did.",
            ])
                .plain("Sela, the daughter of one of Edda's dead friends, is standing outside. Edda cannot face her."),
        ], late: [
            T("what you read", .always, ["Nothing I've not read myself."]),
            T("let me tell her", .always, ["It's told. Whatever else, it's told."]),
            T("let it go cold", .always, ["There's nothing burning that I know of."]),
        ]),

        "tam": (front: [
            news("tam.archive", .all([.done("strongbox"), .fresh("restless"), .level(5)]), [
                "*He is cutting a loaf in two, and wrapping half.*",
                "That's for the archive. She forgets to eat. I've seen her answer the door with the pen still in her mouth. Wet days she has every child in Fordwatch in there, reading out three-hundred-year-old complaints about drains, in voices. Mine come home doing the Regent's Master of Sewers.",
                "Eleven years she's been here and she still thinks nobody's noticed her. Best thing to come up this river since I've had the stall. Don't tell her I said. She'd index it.",
            ])
                .plain("Tam is fond of Maren. She forgets to eat, so he sends her bread, and the town's children love visiting her archive. This shows how much the town likes and trusts her at this point."),
            news("tam.youngest", over, [
                "My youngest walked across the square on her own yesterday. Six years old. Straight up the archive step, where not a grown soul in this town has set foot since the notice.",
                "She says: are you still sorry? And the lass says, yes. And mine says: are you going to do it again? And the lass thinks about it, properly, the way she does, and says no. And mine says, all right then, and goes in under the table to find the drains.",
                "*The laugh comes, and is a bit wet.* I've been waiting on a wiser head than mine to say when. Turned out to be hers. I took the bread over myself this morning. Handed it in at the door.",
            ])
                .plain("Tam's six-year-old asked Maren if she was still sorry and if she would do it again. Maren said yes, and no. The child accepted that and went in to play. That showed Tam it was time to start forgiving Maren, so he took her bread himself."),
            T("hail", deciding, [
                "*He has shut the stall. You have never seen it shut. There is a notched stick on the counter, cut from end to end.*",
                "River-stick. I've cut the height of the water every week since that winter. Do you know when it rose? When you lit those crucibles for the tinker. To the day. The forge is warm, the spring's warm, the Orl runs.",
                "So the beast's dead, and there's a fire in that forge that'll keep this river open till my grandchildren are fat. And I hear there's talk of putting it out. Or giving it to goblins.",
                "I know what it is. Maren told me; she tells everyone everything now. I've four children. I watched them go thin once. Don't ask me to weigh an egg against that, because I already have.",
                "You've saved this town three times that I can count. Folk would follow the Hall anywhere; they'd as soon you ran the place. Say we [keep it], and Fordwatch will see you right for ever.",
            ])
                .plain("Tam gives his view on the dragon's egg. The heat from the forge keeps the river from freezing, so boats can bring food. He has seen his children go hungry and wants the fire kept. He says the town would follow the guild anywhere. Saying yes here is one of the endings."),
            T("keep it", deciding, ask: "Keep the forge lit. Fordwatch will have the fire.", [
                "*He breathes out, and the laugh comes back a little late, like a man who was not sure it would.*",
                "Then nobody here starves. Write that in your book, whatever else goes in. I'll send barley up to the big fellow at the forge, first cart. Three hundred years without his wages! I can't abide a bad payer.",
                "And it'll want watching. I know. Somebody will always have to watch it. Well. We were a toll town; now we're a lamp town. Here. The first factor of the new grant ought to give the first gift.",
            ], [.flag("end.kept"), .advance("firstfire"), .loot("q.factorchain")])
                .plain("You chose Tam's ending. The egg stays in the forge, the river stays warm and nobody in town will starve. But someone will always have to guard it, and that will be the guild. He gives you a chain of office."),
            news("tam.river", .all([.done("jailer"), .fresh("firstfire")]), [
                "*He has a notched stick on the counter and covers it with his hand out of habit, then laughs at himself.*",
                "Not that sort. This one's the river. I cut the height of it every week, have done since that winter. Look: low, low, low, and then here it jumps a hand. That's the week you were under the mountain for the tinker. And the water's warmer. Ask Pell.",
                "That winter the Orl froze. First time in three hundred years, the old folk said, and I took it for weather. I'm starting to think somebody put a fire out.",
            ])
                .plain("Tam measures the river every week. It rose and got warmer in the exact week you relit the forge fires. He now thinks the winter the river froze happened because someone put a fire out under the mountain. The forge is what keeps the river warm."),
            news("tam.silver", .done("silver"), [
                "*He has heard. All of Fordwatch has heard; it is that kind of town.*",
                "It was her silver. The orcs' silver, that winter, that I took for the grain. The Hall's own, gone up the hill as toll and come down again in an orc's fist. I've turned it over all night.",
                "So the town ate on the dead-share of three Lamplighters, by way of an orc and a grain factor, and there's not one of us in it who meant harm. I've been looking for one. It'd be a comfort.",
            ])
                .plain("The silver the orcs paid Tam for grain was the same silver Edda had paid the orcs. So the town was fed that winter with money owed to the families of dead Lamplighters. Nobody in the chain meant any harm, and Tam cannot find a villain."),
            news("tam.returned", ended("returned"), [
                "River's falling. I've cut it on the stick. *He turns the stick over and over.*",
                "My grandfather sold off this stall through ice winters, before whatever she did to the spring. They ate turnip. There's a way of clamping turnip in straw that I was taught as a boy and thought was a thing you did to be told about it. Keeps till May. Better than the barge grain, if I'm honest, and I've decided to be.",
                "I'd have kept it, you know. I'd have kept the egg and slept like a child. That's why it's as well nobody asked me.",
            ])
                .plain("The river is falling now the dragon has gone. Tam is getting ready for hard winters the old way, storing turnips. He admits he would have kept the egg, so it is good the choice was not his."),
            news("tam.kept", ended("kept"), [
                "Barges as far as you can see! *He is shouting over the noise of his own good fortune.* And the giant sent the barley sacks back mended. Mended! I think that's thanks.",
                "Go and look in at the forge some time. It turned over when my youngest sang to it. *The laugh does not quite arrive.* I've told her not to.",
            ])
                .plain("The town is rich and busy. But the egg in the forge moved when Tam's little girl sang to it, and that frightens him. It is alive and listening."),
            news("tam.given", ended("given"), [
                "Goblins. With my river.",
                "*He weighs flour with enormous care.* They sent a kettle. Mended one of mine that I never asked them to, and left it on the stall with a nail for the trouble. I don't know what to do with people who pay like that.",
            ])
                .plain("Tam is unhappy that goblins now control what keeps his river warm. But they mended his kettle and paid him for it, and he does not know what to make of people who are that fair."),
            news("tam.cold", ended("cold"), [
                "*The stall is open. There is less on it.*",
                "Ice at the ford by solstice, Pell says. I've bought sledges. A factor factors. You'll not hear me say you were wrong. You'll not hear me say much, for a while.",
            ])
                .plain("The river will freeze, so Tam has bought sledges to carry goods over the ice. He does not say you were wrong, but he is sad."),
        ], late: [
            T("keep it", .always, ["Keep what? I've kept everything I ever meant to, and one or two things I didn't."]),
        ]),

        "pell": (front: [
            T("hail", gLetter, [
                "*He takes a fold of oilcloth out of his hat, and out of that a letter on bark-paper, and holds it at arm's length.*",
                "Came over three nights back, hooded, same as always. Paid her nail. Then she says, in better trade-tongue than mine: for the ones from the Hall, when they know what is in the first crucible. How she'd know when you knew, I didn't ask. I'm done with not asking, mind. I just hadn't started yet.",
                "@nix To the Lamplighters. You have my handwriting already: Rukk's orders, the chit in the pay chest, the wall above the idols. Skrit could not have written them. Skrit has not held a pen in two years. I wrote them, in your tongue, and left them where you would look.",
                "@nix I needed the bargain unmade and I had no one who could walk into Orlenne. You could. I am sorry for the use I made of you, and I would do it again. Now there is one thing left, and it cannot be done by a trick, so I am asking.",
                "@nix Do not ring the bells. Come to the door of the Roost. I will be the one with her hands open.",
                "Signed with a knot. Drawn, like. A hitch, the wrong way round. *He folds it very small.* Forty years I've taken their nails. Will you [go and hear her]?",
            ])
                .plain("A goblin woman gave Pell a letter for you. She says she wrote all the notes you found: the orders, the pay slip, the writing on the wall. She left them so you would break the old bargain for her. She is sorry she used you, and would do it again. Now she asks you not to ring the bells, and to meet her at the door of the dragon's lair. Say you will go and hear her to take the job."),
            T("go and hear her", gLetter, ask: "We'll hear what she has to say.", [
                "Then hear all of it, and hear the archive lass too, and don't let either of them tell you it's simple. I've carried both sorts over. The ones who are sure sit in the bow.",
            ], [.start("firstfire")])
                .plain("Pell's advice: listen to all of what the goblin says, and all of what Maren says, and do not believe either of them when they say the answer is simple."),
            news("pell.maren", .all([.done("restless"), .fresh("ashore")]), [
                "The archive lass came down to the stage and told me her right name. Nobody'd asked her. She's going door to door with it.",
                "Forty years I've carried liars over and never minded one. I minded her. She'd sat in my boat and had my grandson's name off me for her index, and all the while her own was a different one.",
                "I'll still take her across. But I count the fare now, and she holds it out to be counted before I've put my hand up. *He nods at the water.* Trust goes out of a boat by the bucket and comes back in by the drop. I've bailed enough to know. She'll be at it a good while, a drop at a time, and some of us will be slow to hold the cup out. It does fill, mind. I've seen it fill. You just can't pour.",
            ])
                .plain("Maren is telling everyone her real name. Pell is hurt that she lied to him for years. He will still carry her, but he does not trust her as he did. Trust is lost fast and comes back very slowly, a little at a time. It does come back, but you cannot hurry it."),
            news("pell.roll", .flag("used.mire3.roll"), [
                "*He is quiet for a while after you tell him what is scratched under the court roll.*",
                "The ferry waited till the tide turned. Aye. It did. Whoever has the pole is Pell, d'you see, and gets what the last one knew along with the leak in the bow. I'd have told you I carried those priests myself. I'd not have been lying, exactly.",
                "There was a woman with them, not in blue. She kept to the stern. And the Pell that was marked a thing and handed it down, and I'll hand it to Jory if he ever leaves off wanting to be a hero: she leaned out over the water the whole way up, looking for her face in it. And it wasn't there.",
            ])
                .plain("Every ferryman is called Pell and inherits the memories of the one before. The Pell of long ago carried the priests away after they drowned the city. A woman was with them who looked for her reflection in the water all the way, and did not have one."),
            news("pell.returned", ended("returned"), [
                "Ice by solstice. I've the pole and no water to put it in. *He seems, of all things, amused.*",
                "There was a Pell before the river ran warm. He kept a sledge. It's in the remembering: how you wax the runners, where the ice sings before it gives. I'd thought that was the useless end of what I was handed. Jory's learning it. He says it's faster. Everything's faster at sixteen.",
                "And the drowned are quiet. First time. I've taken the charms off the rail. They looked like begging, and there's nobody left down there to beg.",
            ])
                .plain("The river will freeze, so Pell will use a sledge, as ferrymen did long ago. Jory is learning it. The drowned dead are quiet for the first time, so he has taken the charms down."),
            news("pell.owed", endedOwed, [
                "River's high and warm, and I'm carrying folk who don't look at the water.",
                "The drowned haven't quieted. I've hung every charm you brought me. They know something's still owed. So do I, and I only work here.",
            ])
                .plain("The river is high and warm, but the drowned dead are still restless. They can tell that something is still owed."),
            news("pell.cold", ended("cold"), [
                "She's freezing slow, from the edges in. I've a sledge. It's in the remembering, how you wax the runners.",
                "The drowned are loud. They know there's nobody left to be paid, I think. I talk to them, same as I did the river. *He nods at the ice as if making introductions.*",
            ])
                .plain("The river is freezing. The drowned dead are louder than ever, because now there is nobody left who could settle the debt."),
        ], late: [
            T("go and hear her", .always, ["She's said her piece, and so have I."]),
        ]),

        "ilse": (front: [
            T("hail", .ready("voices"), [
                "*She listens with the knotted reed in her hands, turning it.*",
                "It is not worship, it is work. Well. I have been trying to worship for forty years and making a poor job of it. I have never once been bad at work.",
                "A verse that says: I do not know that this is heard. And they sing it loudest. *She is silent for a long time, and does not apologise.* My order cut that verse. I am sure of it. I can feel the place where it was, like a pulled tooth.",
                "I shall go down at the next slack. I am afraid of the stairs, and I shall go down them. The shrine will be open. It is always open. I find I no longer mind.",
            ], [.advance("voices")])
                .plain("Ilse will go and sing with the frogfolk. Oolu said it is not worship, it is work, and that suits her. The frogs kept a verse that admits the singer does not know if anyone hears. Ilse thinks her own order cut that verse out. She is afraid of the stairs down, and will go anyway."),
            T("hail", gVoices, [
                "*There is a reed on the shrine step, plaited wet and dried hard, with three knots in it.*",
                "Pell brought it up with the morning boat. A frog put it in his hand without a word. Three knots: I believe it is my name, or as near as their mouths come to it.",
                "The Froglord is dead. I gather the Hall saw to that. Oolu told you he counted voices and the other one counted spears. Well, the spears are gone, and I do not suppose the voices were spared on the way.",
                "I think I am being asked for. Will you [go down and ask him] what is wanted? I should like to know before I find I have already said yes.",
            ])
                .plain("The frog lord is dead, killed by your guild, and the frogs have lost singers. A frog sent Ilse a knotted reed, which she thinks is her name. She believes they are asking for her. She wants you to go and ask Oolu what he needs. Say you will go down and ask him."),
            T("go down and ask him", gVoices, ask: "We'll ask Oolu what he needs.", [
                "Thank you. Tell him the blue one is listening. Tell him she is afraid of the stairs.",
            ], [.start("voices")]),
            news("ilse.ysolde", .all([.done("glass"), .fresh("firstfire")]), [
                "Ysolde Marrane. She is in the rolls of my order as 'the informant'. No name. I learned the closing as a thing the priests decided, in conscience, alone.",
                "So it was a wife. She told us what he meant to do, and we opened the sluices on fifty people to stop one, and she went upriver in our boat.",
                "*A long pause.* I do not think I am entitled to an opinion of her. I notice I have several.",
                "My order wrote her down as the informant. The valley, when it hears, will write her down as a murderess or a saint, whichever is quicker. One word is less work than not knowing. A whole person is a great deal to hold in the mind, so most of us set her down and keep the word. I am trying to keep her whole. I do not recommend it for comfort. I recommend it because it is true.",
            ])
                .plain("Ilse was taught that the priests decided alone to drown the city. In truth the Regent's wife Ysolde told them what he planned. People will want to call Ysolde simply a murderer or simply a saint, because one word is easier. Ilse is trying to remember that she was a whole person who was both. That is harder, but it is true."),
            news("ilse.maren", .all([.done("glass"), .flag("said.ilse.ysolde"), .fresh("ashore")]), [
                "The archivist comes to the shrine now, at dusk, when it is empty. It is always open. That is rather the difficulty with it.",
                "She sits at the back. When others come in, they sit at the front, and the benches between stay bare. Nobody has said a word to her. It is the quietest cruelty I know, and I am not sure it is cruelty. They were lied to. They are being careful.",
                "*A long pause.* I moved my chair one bench nearer on Sunday. One. I shall see how that sits before I move it again. I believe that is how it is done.",
            ])
                .plain("Maren now comes to the shrine when it is empty. The townspeople sit far away from her. They are not being cruel. They were lied to and are being careful. Ilse moved her chair one bench closer. Trust comes back in small steps."),
            news("ilse.returned", ended("returned"), [
                "The court is still. I went down to the lowest stair at the turn, and there was nothing under the water but water.",
                "Oolu sang Slack anyway, and so did I. He says a thing kept three hundred years is a habit, and a habit may be kept for gladness as well as for need. We are still a quarter-tone apart.",
            ])
                .plain("The undead under the water are gone. Ilse and Oolu still sing the tide song anyway, because now they can sing it for gladness and not for need."),
            news("ilse.owed", endedOwed, [
                "They have not quieted, below. Oolu says a debt with an heir is still a debt. So we sing.",
                "I had hoped. No. I had not hoped. I had begun to think of hoping. It is further than I had got in years.",
            ])
                .plain("The undead below are still restless, because the debt still has someone to inherit it. So the singing has to go on. Ilse had almost started to hope."),
            news("ilse.cold", ended("cold"), [
                "Nothing is owed to anyone now, and so nothing can be paid, and they know it, below. Oolu has asked for more voices.",
                "I have written to what is left of my order. I told them: it is not worship, it is work, and it is for ever. Two have answered. Two!",
            ])
                .plain("With the egg dead, the debt can never be paid, and the undead know it. More singers are needed. Ilse wrote to what is left of her order and two priests have answered, which delights her."),
        ], late: [
            T("go down and ask him", .always, ["He has been asked, and so have I."]),
        ]),

        "maren": (front: [
            T("hail", .stage("sledges", 1), [
                "*She reads the rubbing once and turns it face down.*",
                "What lies beyond is hers. A mason's error. The old square hand drops its strokes; you get HERS for HEIRS all the time. There is a paper on it.",
                "*Suddenly formal.* The Marrane abstracts are unambiguous that the party of the second part is a wyrm, and a wyrm is an it.",
                "*She turns it face up again.* And what is kept for her shall be kept whole. Kept for her. You don't keep a thing for your prisoner. I'm going to put this in a drawer, and I'd be grateful if you would ask me about it again when I've stopped wanting it to be an error.",
            ], [.advance("sledges")])
                .plain("The rubbing says the land beyond the stones is hers. Maren says the word is a carving mistake for heirs, and goes stiff and formal, which is what she does when she is not being honest. Then she admits she only wants it to be a mistake. She is not ready to face what it means."),
            T("hail", .ready("glass"), [
                "*You tell her what is cut on the glass. She writes none of it down. It is the first time you have seen her hear something without reaching for a pen.*",
                "With child. A son. A cadet line, a great-aunt who married upriver: that is what the roll says. She wrote the roll, or had it written. She hid him in the margin of her own family.",
                "So I am not the last of his blood by some accident of cousins. I am what she kept from him. If he had known there was an heir he would have died in his bed, and the Compact would have come down to me like a spoon.",
                "And the fire is an egg. *She laughs once, the way she did over the ingot.* Three hundred years of tithe-rolls. I have indexed every sack. I never asked what a wyrm wants with barley.",
                "I need to think, and I am going to do it badly. Before you go, there is [something else] you should hear.",
            ], [.advance("glass"), .flag("know.firstfire")])
                .plain("Maren learns she is descended from the baby Ysolde hid. If the Regent had known he had a child, he would have died normally and the bargain would have passed down the family to Maren. And the fire in the bargain is really a dragon's egg. She is shaken. Ask her about something else before you go."),
            news("maren.cost", .all([.done("restless"), .fresh("ashore")]), [
                "*There is bread on the archive step, gone hard. Tam still sends it. He has the boy leave it outside now.*",
                "They cross the square rather than pass my door. Edda has put up a notice, and I have signed it. I should like to tell you it is unjust.",
                "It isn't. I have read for eleven years what becomes of people who were lied to for their own good. I'd have nailed it up myself. I was believed, and I spent the whole of it in one afternoon, on you, and it does not come back for being sorry. Check what I tell you. I mean that. I shall think better of you for it.",
            ])
                .plain("The town avoids Maren since she lied to you. She does not think that is unfair. She used up all the trust people had in her at once, and being sorry does not bring it back. She tells you to check what she says from now on."),
            news("maren.alone", .all([.done("glass"), .fresh("firstfire")]), [
                "*The archive is very tidy. It is the tidiness of a room nobody comes into.*",
                "You're the first through that door this month. I had forty a week, once. Questions about drains, mostly. They take them to Sister Ilse now, who doesn't know, and says so, and they would rather that.",
                "Nobody is unkind. Tam nods. Pell takes my fare. Edda reads what I send across and sends it back initialled. It turns out a town can be perfectly civil to you and leave you no one to eat supper with.",
                "I did that, not they. Pell says it goes out by the bucket and comes back by the drop. So: drops. I copied the dead-share roll fair for Sela Alder and left it at the oak, and she sent back one line, correcting a date. *She has the line pinned over the table.* That is one. I am keeping count, which you will say is like me.",
            ])
                .plain("Nobody visits Maren any more. People are polite, but she is alone. She knows it is her own doing. She is trying to win trust back with small honest acts, one at a time, such as copying out a record for Sela."),
            news("maren.drops", over, [
                "*There is a child's slate on the long table, and somebody small has been at the tithe rolls. Nothing is in its order. She has not put it back.*",
                "Tam's youngest came in. She asked me two questions and I answered them, and she believed me. Just like that! I had forgotten what it is like to say a thing and have it simply land.",
                "Then Tam brought the bread to the door himself. He didn't come in. He will, or he won't. I find I can wait. I told everyone everything this winter, door to door, and not one of them thanked me, and that was right. You don't get it back by asking for it. You get it back by being the same on a Tuesday as you said you'd be on the Monday, for a very long time.",
            ])
                .plain("A child believed Maren, and then Tam brought bread to her door himself. Trust is slowly coming back. What she has learned: you do not get trust back by asking for it. You get it by keeping your word, every day, for a very long time."),
            T("something else", .done("glass"), ask: "What else?", [
                "I sent you to end him and it woke her. Then I found the fifth clause and I was so pleased with myself. Ring the bells, name the debt, kill it. A remedy. I do love a remedy.",
                "It still is one. Listen, because I am going to argue for it and I want you to know I've seen the other side. She has been awake in the dark for three hundred years, listening to her child not hatch. I would not come out of that kind. Would you? Would you wager Fordwatch on it?",
                "Ysolde wagered a city on her conscience, and the city lost. I'm her blood too, it turns out. I should like one of us to count the living first.",
            ])
                .plain("Maren argues for ringing the bells and killing the dragon. She understands the dragon has suffered for three hundred years. But for that very reason she may come out angry, and Maren will not risk the lives of everyone in Fordwatch on a guess. She wants someone to think of the living first."),
            T("hail", .all([.stage("firstfire", 2), .flag("end.returned")]), [
                "*She meets you at the archive door. Behind her every window is open, in this cold.*",
                "It went over the town at dusk. Very high. Tam's children waved at it. I don't think it saw Fordwatch at all. I think we are, to it, the place where the bad thing happened, and it will not look down here again for a thousand years.",
                "The river's dropping. Pell says a foot by midwinter and ice by the solstice. That's the price, and it's the right size. For once somebody of my name has paid a bill in the coin it was made out in.",
                "I have Ysolde's glass and Halvard's altar side by side in the book. She was right, and she drowned a city. He was wrong, and he was trying to keep one fed. I've stopped trying to like either of them best.",
                "Thank you. For giving it back. I couldn't have. I'd have found a clause.",
            ], [.advance("firstfire"), .take("firstfire", 1)])
                .plain("You gave the egg back. The dragon flew over the town and did not even look at it. The river will fall and freeze. Maren says that is the fair price. She thanks you: she admits she could not have given it back herself, and would have looked for an excuse."),
            T("hail", .all([deciding, .not(.active("lastclause"))]), [
                "It's not finished. I know it isn't. The First Fire is still in the forge, and there are three people in this town who each want something different done with it, and I am not one of them. I chose last time.",
                "[Tam] wants it kept: the forge lit, the river warm, Fordwatch the new Orlenne. [Hesk] wants it given to his sister's people, to raise under the mountain. [Edda] wants the coals raked out and the whole bargain let go cold.",
                "Hear them. Then say yes to whichever of them you mean to. I'll write down what you did.",
            ])
                .plain("The dragon is dead but the egg is still in the forge. Three people each want something different. Tam wants it kept. Hesk wants it given to the goblins. Edda wants the fire put out. Go and hear each of them, then say yes to the one you agree with. Maren is staying out of it. You can ask her what she thinks of each."),
            T("tam", deciding, ask: "What do you make of Tam's way?", [
                "He isn't wrong about the winters. That's what is so wearing about Tam: he is never actually wrong. Keep the fire and nobody here goes hungry again.",
                "And one day it hatches, in a forge, owing us for its mother. And long before that, the people who guard it are the people who rule here. That would be you. Halvard wasn't wrong about the winters either.",
            ])
                .plain("Maren on Tam's plan. Keeping the egg means nobody goes hungry. But one day it will hatch, and before then whoever guards it will end up ruling the town. That would be you. The old Regent had good reasons too."),
            T("hesk", deciding, ask: "And Hesk's?", [
                "Nix would raise it on the truth. I believe that. I also believe that a goblin court which feels a dragon's every mood through the rock is not a small thing to hand a dragon to.",
                "But it would have a people. That's more than we ever offered its mother.",
            ])
                .plain("Maren on Hesk's plan. Nix would bring the young dragon up honestly. A whole goblin kingdom with a dragon is a risky thing to create. But the dragon would have a people of its own."),
            T("edda", deciding, ask: "And Edda's?", [
                "She'll say no more bargains, and rake it out. It is the only choice with no debt left in it. It is also killing the child of the creature we killed.",
                "Edda can carry that. I've watched her carry worse. I don't know that you should have to.",
            ])
                .plain("Maren on Edda's plan. Putting the fire out is the only choice that leaves no debt behind. But it means killing the child of the dragon you already killed. Edda is willing to carry that, and Maren is not sure you should have to."),
            news("maren.nix", .all([.flag("met.nix"), .stage("firstfire", 1)]), [
                "*She has all of it laid out on the table: the bark-paper orders, the chit, your rubbings, side by side.*",
                "Same hand. I had them in the same box for a year. I catalogued the ink. I'm not angry that she used us. I'm angry that it worked on me. Somebody leaves a trail of documents and I follow it like a goose.",
                "I still say ring them. But I'll tell you what I can't get round. Either party calls the debt. I've been reading that as: we may collect. It reads just as well as: we may pay. I haven't a third reading. Whichever you do, I'll write it down as it was.",
            ])
                .plain("Maren sees that Nix wrote all the papers and led her along. She still thinks you should ring the bells. But she admits the words of the bargain can also mean the debt may be paid back, not only collected. She will record truthfully whatever you choose."),
            T("work", gGlass, [
                "It isn't the wyrm, not yet. It's upriver. The Regent's physicians kept a house of mirrors above the second weir, and since the night he fell the glass in it has been walking. Pages, duellists, a queen.",
                "I've the bench inventory. They weren't making ornaments. They were keeping something for the court, and the court's keeper is dead, and that's us again, isn't it. Spells slide off glass. Take steel and fists.",
                "There is a bench-book, and one mirror listed as 'the Consort's, not hung'. Read both. Don't break that one. Will you [take it]?",
            ])
                .plain("Up the river is a house of mirrors where the Regent's doctors worked. Since he died, figures made of glass have been walking there. Spells do not work well on them, so bring weapons. Read the doctors' book and the mirror that belonged to the Regent's wife, and do not break that mirror. Say you will take it."),
            T("take it", gGlass, ask: "We'll take it.", ["Her name was Ysolde. She's the only one of them who isn't on the court roll. I've always rather hoped she got away."], [.start("glass")])
                .plain("The Regent's wife was called Ysolde. She is the only one not on the list of his court. Maren hopes she escaped."),
        ], late: [
            T("something else", .always, ["Nothing else. Not yet."]),
            T("tam", .always, ["A kind man with a ledger of his own. Most people here have one."]),
            T("hesk", .always, ["The tinker? He knows more about what's under that mountain than my whole archive. He'd rather he didn't."]),
            T("edda", .always, ["She keeps the Hall. She'd say the Hall keeps her."]),
        ]),

        "hesk": (front: [
            T("hail", .all([.stage("sledges", 0), .ready("sledges")]), [
                "*You tell him what the slate by the stones says. He makes you say the last line twice.*",
                "She will want to see that they were kept. She. Skrit says the Sleeper. The speakers say it, or the Song. I never in my life heard a goblin call that thing she.",
                "And laid as they lay, facing as they faced. That's not unmaking a wall. That's somebody moving a fence and keeping the posts in order, in case they're asked.",
                "Take your rubbing of the old face to the archive. I mend kettles. But I'll say this: whoever's hand that is, they're not mad. And I was told everyone down there with a pen had gone mad.",
            ], [.advance("sledges")])
                .plain("The note by the stones calls the dragon she. No goblin Hesk ever knew called it that. And the stones were stacked carefully in order, not destroyed. Whoever wrote those notes is thinking clearly, not mad from the song as he had believed. Take the rubbing to Maren."),
            T("hail", deciding, [
                "*He is not mending anything. The kettle in his lap has been the same kettle for an hour.*",
                "The singing stopped. I felt it go, like a tooth. I thought: good. Then I thought of every head under that mountain that had nothing else in it. They'll be sat in the dark now with their mouths open, waiting for the next line.",
                "Nix sent word. She's herself. She was herself the whole time, and I stood here telling strangers she was lost. She says the child still calls, small, like a kettle just starting, and the singers turn to it. It's the only thing they will turn to.",
                "Give it to her. Not to me; I mend pans. She'll raise it knowing what was done, both halves. You killed its mother. Let it not be kept by the ones who did. Will you [give it to Nix]?",
            ])
                .plain("Hesk gives his view on the egg. Now the dragon is dead, the goblins who lived for the song have nothing left in their heads. His sister Nix was herself all along. The egg still calls, and the lost goblins respond to it. He wants it given to Nix to raise, knowing the whole truth. Saying yes here is one of the endings."),
            T("give it to nix", deciding, ask: "It goes to Nix and her people.", [
                "*He nods a good many times, quickly, and then turns away and is busy with the kettle.*",
                "I'll take the word down myself. First time I'll have gone home in nine years. She'll say I've got fat. I'll say she got me used. We'll neither of us be wrong.",
                "This is the fetish. The one with her knot. It never hummed, did you know? I held it to my ear every night. It was only ever a letter saying where she was, and it took me a year to read a knot. You have it.",
            ], [.flag("end.given"), .advance("firstfire"), .loot("q.hitch")])
                .plain("You chose Hesk's ending. The egg goes to Nix and the goblins. Hesk will go home for the first time in nine years to tell her. He gives you the knotted charm. It was never magic, only his sister's way of telling him where she was."),
            news("hesk.sister", .all([.done("singing"), .not(.flag("met.nix"))]), [
                "*He has the knotted fetish out of his coat again, and puts it away when he sees you.*",
                "She taught me my letters, did I say? Scratched them in forge-rust on the kettle I was meant to be mending. Our mother clouted the pair of us and kept the kettle.",
                "She'd carry the small ones' coal up the long stair and tell the overseer she'd dropped her own. Every child in the under-forge followed her about like ducks. She laughed with her whole face. *Flat and slow.* You'd have liked her. Everybody did.",
            ])
                .plain("Hesk remembers his sister with love. She taught him to read, helped the smaller children and was liked by everyone. He believes the song has taken her."),
            news("hesk.nix", .all([.flag("met.nix"), .stage("firstfire", 1)]), [
                "You've seen her, then. Sat there with her hands open.",
                "Nine years I mourned her at this stall, out loud, to anyone who'd stop. She let me. She needed a brother who'd say lost and mean it, so that you'd believe it when you heard. I was a line in her letter.",
                "I'll carry her word down the mountain if you ask me. I'll not take her word. *Flat and slow.* Those were the same thing once. She's the one who made them two, and she can be the one who waits to see if they mend.",
            ])
                .plain("Hesk is hurt. His sister let him grieve for her for nine years, because his grief made her trick more believable. He will carry her messages, but he no longer trusts what she says. She broke that trust and will have to wait to see if it mends."),
            news("hesk.board", .flag("used.ember1.board"), [
                "*You describe the red-ochre hand under the King's cords. He has stopped moving.*",
                "A hitch the wrong way round. In paint. Who paints a knot? Somebody who wants it read by people who can't feel one.",
                "It was written for you. *Flat and slow.* She was always the clever one. I had it that the song took her. I never once thought she might have took the song.",
            ])
                .plain("The painted knot is his sister's sign, made so that people who cannot read knots would understand it. Hesk realises the song did not take her. She may have been using the song for her own plan."),
            news("hesk.roster", .all([.flag("used.ember2.roster"), .fresh("firstfire")]), [
                "Lately I find that I hum. The Forgemaster! *He laughs, and stops.*",
                "We used to dare each other to creep up and hear the first crucible tick. It ticks, you know. Like a kettle that's thinking about it. I never asked what's in a fire that ticks. Nobody under that mountain asks anything. It's how you get old there.",
            ])
                .plain("Even the giant Brann has started humming the song. As children, Hesk and his friends heard the first crucible ticking and never asked what was inside. Fires do not tick."),
            news("hesk.returned", ended("returned"), [
                "Nix came up to the market. In daylight, hood down, because nobody under the mountain will sell her so much as a rivet. Bought a pan off me and told me it was badly riveted. I took her nail. I didn't look up.",
                "Half the mountain's woken up angry and the other half's woken up ashamed, and both halves know who held the King's pen. They leave her bowl in the passage and go. She hears the rest through a wall, same as she heard everything. She says the forges are cold and the old ones are showing the young how to draw a bloom with bellows and charcoal, the way it was done before there was a dragon to do it for us. Slower. She says the steel's better. She would.",
                "*He turns the kettle over.* I'll look up next time. Maybe. It took her nine years to spend what I thought of her, and I'm not a quick man either.",
            ])
                .plain("The other goblins blame Nix for tricking them and will not go near her. She came up to Hesk's stall and he could not look at her. He may be ready to next time. Forgiving her will take him a long while."),
            news("hesk.kept", ended("kept"), [
                "They've set Lamplighters at the forge door. Your Hall, guarding the egg from my people.",
                "Nix says the singers sit outside the wall and hum to it through the stone. *Flat and slow.* She says it hums back.",
            ])
                .plain("The guild now guards the egg against Hesk's own people. The goblins sit outside the wall and hum to it, and it hums back."),
            news("hesk.given", ended("given"), [
                "She let me hold it. Weighs like a child asleep. It turned to me, and then it turned away again, which Nix says is manners.",
                "I'm to make it a kettle. For when it's hatched. I said, what does a dragon want with a kettle, and she said, what did you? I've no answer. I'm making the kettle.",
                "Nobody else comes. They leave what the little one needs at the door and don't stay to be thanked. A mountain full of her own people, and I'm the only one who sits down. I sit a bit longer each time. That's all I've got to give her yet.",
            ])
                .plain("Hesk held the egg. His sister is alone with it, because the other goblins still avoid her. He is the only one who sits with her, a little longer each visit. That is how he is slowly forgiving her."),
            news("hesk.cold", ended("cold"), [
                "It went quiet twice. Once for her and once for the little one.",
                "Nix says the singers don't speak now. They eat if you put the spoon in their hands. *He sets the kettle down very carefully.* I'll mend your pans. Don't ask me for else.",
            ])
                .plain("The song stopped twice: once when the dragon died and once when the egg died. The goblins who lived for it are now empty and silent. Hesk is grieving and does not want to talk."),
        ], late: [
            T("work", gSledges, [
                "Here's one that isn't under the mountain. Your ferryman's boy saw my people hauling the old marker stones off on sledges. Whole. Seven extra a stone for whole.",
                "Nobody pays to carry a stone carefully unless they mean to put it down carefully. I know one place that would be: the Slag Quarry, north road, where Orlenne cut them. And I hear the quarry has got up and started walking since the stones came home.",
                "Stone doesn't mind a blade and it can't be slowed. Bring fire. Find where they stacked them, and look at the old face while you're there. Will you [take it]?",
            ])
                .plain("The goblins took the boundary stones away whole, so they must mean to set them down somewhere carefully. Hesk thinks that place is the Slag Quarry they were cut from, and that the rock there has come alive. Stone creatures shrug off blades and cannot be slowed, so bring fire. Find the stones, and look at the oldest wall of the quarry. Say you will take it."),
            T("take it", gSledges, ask: "We'll take it.", ["And if there's a slate with the stack, read me the hand. Skrit's lot write like spiders. Somebody trained wrote those orders of yours."], [.start("sledges")])
                .plain("If there is writing with the stones, tell Hesk what the handwriting is like. The orders you found were too neat to be the goblin king's."),
            T("give it to nix", .always, ["Give her what? She's got everything she wants off me, which was never much."]),
        ]),

        "oolu": (front: [
            T("hail", .stage("voices", 0), [
                "*He has a spear across his knees. He holds it the way you would hold someone else's child.*",
                "Dry-skins. You killed Uggul. He was a fool, and my sister's son. Now the court sings me: Oolu Froglord. I did not want a name. I have one, because of you.",
                "Forty voices held the turn. You have left me twenty-six. The water is lower each season. It holds the dead less well, and I have fewer to sing it down. Soon I must choose: guard the stairs, or sing. Uggul would be pleased. He always said it would come to spears.",
                "Ask your blue one for her voice. One who knows Slack whole, every tide. Tell her it is not worship. It is work. She may [bring her doubt]. We have room.",
            ], [.flag("oolu.asked")])
                .plain("You killed the frog lord, so Oolu has to lead now, which he never wanted. Fighting your guild cost him fourteen singers. With fewer voices the water holds the dead less well. He asks for Sister Ilse to come and sing with them. It is work, not worship, and she is welcome even if she has doubts."),
            T("bring her doubt", .active("voices"), ask: "She doubts that anything hears it.", [
                "The first-mother's teacher doubted. It is in the song: a verse where she says, I do not know that this is heard. We sing that verse loudest.",
                "Your people fight well. I have seen. But you came here knowing nothing of water, and the water was the whole of it. Tell your blue one.",
            ])
                .plain("The song itself has a verse about not knowing whether anyone hears it, so doubt is welcome. Oolu also points out that you came here knowing how to fight, and knowing nothing about what the singing was for."),
        ], late: [
            T("bring her doubt", .always, ["It is brought. It sings with us. It is a good low voice."]),
        ]),

        "scene": (front: [], late: [
            T("reach1", .all([.active("greymane"), .not(.flag("seen.reach1"))]), [
                "*The Antler Wood. It is very quiet, in the way of a room where people have just stopped talking about you.*",
                "*Between the trunks grey shapes keep pace with you, evenly spaced, like a line at drill. The one at the head of them is too broad in the skull for a wolf, and he is watching your mouths.*",
            ], [.flag("seen.reach1")])
                .plain("The wolves here move like trained soldiers. Their leader is not really a wolf, and he watches your mouths the way a dog does when it is listening for orders."),
            T("reach2", .not(.flag("seen.reach2")), [
                "*The Slag Quarry. Orlenne was cut out of this hillside block by block, and the hillside has not forgotten the shape of anything that was taken.*",
                "*Something shifts in the spoil heaps with a sound like a millstone clearing its throat.*",
            ], [.flag("seen.reach2")])
                .plain("The city of Orlenne was cut from this quarry. Now the rock itself is moving."),
            T("reach3", .not(.flag("seen.reach3")), [
                "*The Mirror Halls. Every wall returns you a little late, as if the glass had to remember how.*",
                "*Far down the gallery a figure in court dress is making a bow to no one, over and over, and has been for some time.*",
            ], [.flag("seen.reach3")])
                .plain("The mirrors here show you a moment late. A figure in old court clothes keeps bowing to nobody."),
            T("mire2", .not(.flag("seen.mire2")), [
                "*The Drowned Court. The frogfolk hold audience where the Regent did.*",
                "*They are not guarding a throne. Every spear in the hall is pointed at the stairs going down.*",
            ], [.flag("seen.mire2")])
                .plain("The frogfolk are not guarding a throne here. Their spears point at the stairs going down. They are keeping something below from coming up."),
            T("ember2", .not(.flag("seen.ember2")), [
                "*The Giants' Forge. Four crucibles the size of houses, and heat coming off only some of them.*",
                "*Under the roar there is a small regular sound from somewhere near the first: like a kettle deciding.*",
            ], [.flag("seen.ember2")])
                .plain("Four giant fire pots, and only some are lit. The first one makes a small ticking sound. Remember that."),
        ] + trialScenes),
    ]

    static let newPeople: [NPC] = [
        NPC(id: "sela", name: "Sela Alder", title: "Woodward of the Antler Wood", color: 0x6FA060, inTown: .all([.done("warlord"), .level(9)]),
            look: "Twenty-eight, weathered, with an unstrung bow across her back that is too long for her and was plainly made for someone else. She stands in the square where she can see the Hall door, and does not go in.",
            voice: "Woman, late twenties. Quiet, level, unhurried: the voice of someone who has spent her life not startling game. Country vowels. Anger kept cold and exact; warmth, when it comes, comes sideways and is quickly put away.",
            topics: [
                T("hail", .ready("greymane"), [
                    "*She turns the iron collar over. The inside is worn bright.*",
                    "Grown into the neck. He'd had it on since he was a pup. I knew those ears. He's a fold dog, the big white sort they kept on the lower slope before Krag burned the folds. Raised among sheep to be the reason nothing comes.",
                    "So an orc took a guardian and talked at him every day of his life, and he learned it, and he taught the wolves. He wasn't leading them at my wood. He was leading his flock away from a fire. I've buried him by the oak. Don't tell me that's soft.",
                    "My mother's cloak. Woodward's green. She wasn't wearing it on the hill, or I'd not have it. Ask me about [the wolves] if you want to know what's left. And there's [something I want], and it isn't wolves.",
                ], [.advance("greymane")])
                    .plain("Greymane was a sheepdog stolen as a puppy and trained by the orcs. He taught the wolves what he had learned. He was not attacking Sela's wood: he was leading his pack to safety. Sela is sad about him and has buried him. She gives you her mother's cloak. Ask about the wolves, or about something she wants."),
                T("hail", .stage("silver", 1), [
                    "You've read it. I can see you have; you've the look my uncle had, coming back from the Hall.",
                    "[Tell me]. Or go and tell her, and I'll know that too.",
                ])
                    .plain("Sela can see you have read what Krag wrote. Tell her now, or go and tell Edda first. She will know which you chose."),
                news("sela.returned", ended("returned"), [
                    "I saw it go over. The whole wood went still, every beast in it, the way they do for a hawk. Then it was gone and they went back to eating.",
                    "You had it in your hands, a thing that would have made you lords of this valley, and you put it down. I've known the Hall my whole life by what it kept. I'll have to learn it again.",
                ])
                    .plain("You could have ruled the valley with that egg, and you gave it up. Sela has always judged the guild by what it kept for itself. Now she has to think again about you."),
                news("sela.kept", ended("kept"), [
                    "So the Hall keeps a fire now, and a river, and a town that asks its leave. I've seen what the Hall does with a thing it's keeping for everyone's good.",
                    "I'll ward my wood. You'll know where the boundary is. I've blazed it.",
                ])
                    .plain("The guild now holds the fire, the river and the town. Sela has seen what the guild does when it keeps something for everyone's good, and she does not trust it. She will guard her own wood."),
                news("sela.given", ended("given"), [
                    "You gave it to the ones who'd been listening. That's what I'd do with a pup: put it with whoever knows its voice.",
                    "Doesn't mean it won't bite. But it'll know why.",
                ])
                    .plain("Sela approves. You gave the young dragon to the ones who had been listening to it, as you would give a puppy to someone who knows its voice. It may still be dangerous, but it will know the truth."),
                news("sela.cold", ended("cold"), [
                    "She put her own name to it. Edda. Alone in the book.",
                    "I've spent twenty years wanting her to own a thing out loud. I'd not have picked that one.",
                ])
                    .plain("Edda took the blame for putting the fire out, alone and in writing. Sela waited twenty years for Edda to own up to something out loud. She did not expect it to be this."),
                T("hail", .flag("silver.told"), [
                    "She read it out in the square. All of it, her own name first, forty silver, twenty times over. Then she put the pen down in front of me.",
                    "I keep the dead-share now. I've not forgiven her. I've taken the book off her for that page, which is a different thing, and she knows which. Ask about [the wolves], if you came for the wood.",
                ])
                    .plain("Edda confessed in front of the whole town. Sela now looks after the money owed to the families of the dead. She has not forgiven Edda, but she has taken that job away from her."),
                T("hail", .flag("silver.kept"), [
                    "You went to her first. *Flatly.* She came out to the wood herself, after. Stood at the oak and said all of it, and held out a purse. Eight hundred.",
                    "I told her to leave it on the cairn. I've not been up to see whether she did. I'm not ready to owe you thanks. Ask about [the wolves], if you came for the wood.",
                ])
                    .plain("You told Edda before Sela. Edda then came to the wood, confessed and offered Sela the money. Sela told her to leave it on the grave. She is not ready to thank you."),
                T("hail", .done("greymane"), [
                    "Lamplighter. The wood's quieter. Ask about [the wolves] if you want the count, or [the stag], if you're hungry and can stand to be taught something.",
                    "And there's still [something I want] from you, if you've not forgotten.",
                ])
                    .plain("The wood is calmer now. Ask about the wolves to hear how many are left, about the stag for a cooking lesson, or about something she wants for a job."),
                T("hail", .always, [
                    "*She does not come into the Hall. She waits for you to cross the square to her.*",
                    "Sela Alder. I ward the Antler Wood, north of the slope. You'll be the ones who killed the warlord. Everyone's very pleased. I've come about [the wolves].",
                    "You're wondering about the name. Yes. Them. I was eight. I don't go in that Hall and I don't take [the Hall's work], but you're not her, so I'll talk to you.",
                ])
                    .plain("Sela guards the Antler Wood. Her mother was one of the three who died on the hill, the names on the cairn, so she will not enter Edda's guild hall. She has come about wolves."),
                T("the wolves", gWolves, [
                    "Krag ran wolves. Broke them to the horn and fed them from his hand. The night he died every one of them came off the slope into my wood behind an old grey brute. Thirty-one in a night, and they hunt in file.",
                    "They can't be put to sleep and you'll not outrun them. The farms north of the slope have lost every lamb; the latch was lifted, not broken. They've had hunting parties out and the wolves walked round them. They leave me be, and anyone else who moves like the wood is theirs.",
                    "There's a count cut on the great oak, if you want to know what you did. Kill the grey one and the rest may remember they're wolves. Will you [see to it]?",
                ])
                    .plain("When Krag died, his thirty-one trained wolves moved into Sela's wood behind an old grey leader. They are clever enough to open gates. They cannot be put to sleep and you cannot outrun them. Kill the grey leader and the rest may go back to being wild. There is a count carved on the big oak to read. Say you will see to it."),
                T("the wolves", .fresh("greymane"), ["When you've a few more seasons on you. They'd pull you down in the first clearing, and then I'd have to cut your names on something."])
                    .plain("You are not strong enough for the wolves yet. Come back at a higher level."),
                T("the wolves", .active("greymane"), ["The grey one keeps to the east end, past the bears. Read the oak on your way. I want somebody else to have seen that count."])
                    .plain("The grey leader stays at the east end of the wood, past the bears. Read the count on the big oak on your way."),
                T("the wolves", .always, [
                    "Nine, this morning. There were thirty-one. I didn't kill the rest and nor did you. They ate the wood bare by midwinter, every stag, every hare, and then there was nothing, and being clever doesn't fill a belly.",
                    "The nine that lived are the ones that worked out how to go hungry and wait. They watch my mouth when I talk. Their pups will be worse. Or better. I've stopped being sure which word I mean.",
                    "One sits at the edge of my fire most nights, like a dog that's forgotten whose. I let it.",
                ])
                    .plain("Only nine wolves are left. Nobody killed the rest. There were too many, they ate everything in the wood, and then they starved. The nine survivors are the clever, patient ones."),
                T("see to it", gWolves, ask: "We'll see to it.", ["Bring a druid or a ranger, if the Hall has one. If it hasn't, bring someone who can stand being bitten."], [.start("greymane")]),
                T("see to it", .always, ["It's seen to. For now. Wolves are never seen to for good."]),
                T("the stag", .done("greymane"), [
                    "I watched your lot take a stag, first day in. One spell. Very fine. Then I watched you burn the outside and leave the inside raw and eat it anyway, because you were too proud to ask.",
                    "You hang it four days. You take the backstrap off whole, and you cook it in a clay pit under bracken with whatever's in the hedge, and you leave it alone. My uncle fed six of us a winter on what your Hall would walk past.",
                    "You've a great deal of power, you people, and it runs out. Mana, steel, the town's patience. What I know doesn't run out. Come by the oak and I'll show you the pit.",
                ])
                    .plain("Sela teaches you to cook venison properly. Her point: your guild has great power, but magic and weapons run out. Knowing how to do things yourself does not."),
                T("the stag", .always, ["Kill the grey one first. Then we'll talk about your cooking."]),
                T("the hall's work", .always, [
                    "I was owed a dead-share. Every Lamplighter's kin is. It's in the articles: a third of the Hall's take for a year. My uncle went down for it twice. There was always a reason. He stopped going.",
                    "I'd like to know the reason.",
                ])
                    .plain("When a Lamplighter dies, the guild owes the family a share of its earnings, called the dead-share. Sela's family never got theirs, and she wants to know why."),
                T("something i want", gSilver, [
                    "Twenty winters no orc came below the second stone. Not one raid. You'll have been told that's the Lamplighters, and their one-at-a-time.",
                    "I've watched that hill my whole life. Orcs don't stay up a hill because six people are careful. Something held them, and it stopped holding the year the red-handed folk came with steel.",
                    "Krag kept accounts. They all do; they cut them where they stand to arm. Read his. Then tell me before you tell her. Will you [read it]?",
                ])
                    .plain("No orcs raided the valley for twenty years. Sela does not believe that was because the guild was careful. Something else held them back, and it stopped when the goblins came. Krag kept accounts in his hall. Read them, and tell Sela before you tell Edda. Say you will read it."),
                T("something i want", .always, ["You've done it. Whatever I think of how."]),
                T("read it", gSilver, ask: "We'll read it.", ["Me first. That's all I'm asking. She's had twenty years of being first to know."], [.start("silver")]),
                T("read it", .always, ["It's read."]),
                T("tell me", .stage("silver", 1), ask: "Edda paid the orcs. Forty silver a winter, out of the dead-share.", [
                    "*She does not move at all. It is the stillness of someone who has spent her life not startling game.*",
                    "Forty a winter. Twenty winters. And my share in it, and Osric's mother's, and every name with a line through. She bought the farms a quiet with what she owed the dead.",
                    "I've been angry at her for the wrong thing. I thought she got them killed and never paid. She got them killed and paid everybody but us.",
                    "*She unslings the bow and looks at it.* I'm going to walk into that Hall. Come back later and see whether I walked out.",
                ], [.flag("silver.told"), .advance("silver")])
                    .plain("You told Sela first. Edda paid the orcs with the money owed to the families of the dead, Sela's included. Sela thought Edda had simply never paid. Really she paid everyone except them. Sela is going into the guild hall to face her."),
                T("tell me", .always, ["It's told. I've nothing to add to it."]),
            ]),

        NPC(id: "nix", name: "Nix", title: "Wyrm-speaker of Emberdeep", color: 0xC0503A, inTown: nil,
            look: "A goblin woman sitting against the wall with her hood back and her red hands open in her lap. She has Hesk's jaw and none of his hurry.",
            voice: "Goblin woman, middle years. Low, warm, unhurried, nothing like her brother's quickness. Her trade-tongue is better than his and she knows it. Never raises her voice. States terrible things plainly, as a courtesy.",
            topics: [
                T("hail", .flag("end.returned"), [
                    "*She is standing, for once, with her face turned up toward a roof she cannot see through.*",
                    "It hatched in her mouth. Did you see? She carried it out like a cat. I am the only one of my people who is glad today. Give them a year.",
                    "They know now whose hand wrote the King's orders, and who let them sing nine years to a thing that was not singing to them. Nobody sits by me. They set my bowl down at the turn of the passage and go. I counted that in before I began. It is heavier than the count.",
                ])
                    .plain("You gave the egg back and it hatched. Nix is glad. But her own people now know she tricked them, and nobody will sit near her. She expected that price. It is still harder than she thought."),
                T("hail", .all([.flag("slain.vaskyr"), .not(.flag("met.nix"))]), [
                    "*She is sitting where the letter said she would be. Her hands are open. She does not look up.*",
                    "It stopped. In the middle. Do you know, I had never heard the mountain quiet. I thought I would like it.",
                    "You rang them and you collected. I asked you not to, and you had other askers. I am not going to tell you what you are. There is still the child. Go and decide that, and decide it better.",
                ], [.flag("met.nix")])
                    .plain("You rang the bells and killed the dragon, though Nix had asked you not to. She does not judge you. The egg is still there. Go and decide what happens to it, and choose more carefully this time."),
                T("hail", .flag("slain.vaskyr"), [
                    "The child is in the forge. It turns toward every voice, looking for the right one. Go to Fordwatch and decide.",
                ]),
                T("hail", .flag("met.nix"), [
                    "The first crucible. Lift it out. It will let you; it has been waiting to be lifted for longer than your town has stood. Then the slack chain, in the hall of bells. And ring nothing.",
                    "Or ask me again [what she wants], or [what happens after]. I have time. It is the one thing down here there has always been enough of.",
                ])
                    .plain("What Nix asks: lift the egg from the first crucible in the forge, carry it to the hall of bells, lay it on the loose chain, and ring no bells."),
                T("hail", .always, [
                    "*She does not get up.*",
                    "You came. Sit, if you like; they do not patrol this far back. I am Nix. You have met my brother, and he has told you I am lost. He is a kind man, and he was not listening.",
                    "It is not a song. It never was. It is what a mother says to a child she can hear and cannot reach: I am here, I am here, I am here. Three hundred years of it, through rock. My people hear it and think it is for them. Who would not want it to be?",
                    "Ask me [what she wants]. Ask me [what happens after]. I will not lie to you. I have done enough of that in writing.",
                ], [.flag("met.nix")])
                    .plain("This is Nix, Hesk's sister. She was never lost. The song the goblins hear is not for them. It is a mother dragon calling to her child: I am here, over and over, for three hundred years. Ask what she wants and what happens after. She promises to tell the truth."),
                T("what she wants", .always, ask: "What does she want?", [
                    "Her child. That is all of it. She does not want the tithe. She does not want Orlenne. I have listened for nine years and she has never once thought about your valley. That may comfort you or it may not.",
                    "It is in the giants' forge, in the first crucible, kept warm enough to live and never warm enough to hatch. Take it out. Carry it down to the hall of bells and lay it on the slack chain, where she can smell it.",
                    "No bells. A rung bell tells her the debtor is calling, and she will answer as a creditor.",
                ])
                    .plain("The dragon only wants her egg back. She does not care about the valley or its payments. Take the egg from the first crucible in the giants' forge and lay it on the chain in the hall of bells. Do not ring the bells: that would tell her you have come to fight."),
                T("what happens after", .always, ask: "And if we give it back? What happens after?", [
                    "I do not know.",
                    "I think she takes it and goes. A thing that has said one sentence for three hundred years is not planning a war. But she will take her fire with her. Your river is warm because she lies under its spring. My people's forges, the giants' work, your town's ford: all of that is her, leaking. It will be a colder valley.",
                    "Or she burns everything between here and the sea. Your archivist will have said so. Your archivist's family built the chain, so she knows what would be fair.",
                    "That is the choice, honestly put. Ring, and kill a mother who was robbed, and keep warm. Or give back what was taken, and find out what she is. I have made mine. I made it for you as well, for a long time, and I have stopped.",
                ])
                    .plain("Nix does not know what the dragon will do. She will probably take the egg and leave. But her heat is what keeps the river and the forges warm, so the valley will get colder. Or she might burn everything in anger. The choice: ring the bells, kill a mother who was robbed, and stay warm. Or give the egg back and find out."),
            ]),
    ]
}
