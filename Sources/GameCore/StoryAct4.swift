import Foundation

// Act IV: the story carried from the Wyrm's Roost (level 28) to the Open Sky (level 50). Laid over
// StoryContent.swift and StoryWeave.swift in the same way the weave was laid over the first, so
// that nothing already recorded changes. docs/world.md has the design, and where it goes after.
//
// The shape of it: the dragons of the Wyrmspine are a choir. Each sings one line north, all its
// life: I am here. The guild has been going up the mountains for scales, and every raid has cut a
// voice. At the top the last of them does not want vengeance. She has a count, and it is short,
// and she asks. Ysolde Marrane has been sitting in the open link for three hundred years.

private typealias T = Topic
private typealias S = QuestStage
private typealias O = Objective
private func Q(_ id: String, _ name: String, _ giver: String, _ level: Int, xp: Double, items: [String] = [], _ stages: [QuestStage], closing: String) -> Quest {
    Quest(id: id, name: name, giver: giver, level: level, stages: stages, closing: closing, xp: xp, items: items)
}
private func news(_ id: String, _ when: Cond, _ say: [String], _ more: [Deed] = []) -> Topic {
    T("hail", .all([when, .not(.flag("said." + id))]), say, [.flag("said." + id)] + more)
}

extension Story {
    // MARK: Quests

    static let act4Quests: [Quest] = [
        Q("ashore", "Past the Stone", "pell", 35, xp: 1.0, [
            S("The Pell who carried Ysolde Marrane upriver did not set her down at any landing. He poled on to where the river becomes a stair and put her ashore by a stone he could not read. Frost giants hold that road now.",
              [O("Read the Toll Stone", .flag("used.rime1.stone"), 1, in: "rime1"), O("Slay Jarl Hrothmar", .kill(["hrothmar"]), 1, in: "rime1"), O("Tell Pell", .talk("pell"))]),
            S("The stone says where the Compact ends, and someone has scratched under it since. It was Maren's blood that walked past it.",
              [O("Tell Maren Quill", .talk("maren"))]),
        ], closing: "Ysolde Marrane left the Compact by the front door: past the stone that says where it ends. Above that stone nothing was taken and nothing is owed. I had not known there was any such place."),
        Q("office", "A Part for Many Voices", "ilse", 41, xp: 1.0, [
            S("One of the scaled people of Sallowmere crossed the mountains to hear the frogfolk sing, and left Sister Ilse four painted lines. She says it is not a prayer. She wants the whole of it, as it stands on the wall of their fane, and their hierophant does not receive.",
              [O("Read the Tenders' Litany", .flag("used.sallow1.litany"), 1, in: "sallow1"), O("Slay Hierophant Ushael", .kill(["ushael"]), 1, in: "sallow1"), O("Tell Sister Ilse", .talk("ilse"))]),
        ], closing: "The Tenders of Sallowmere sing one part of something made for many voices, and leave rests for the others. Ilse says an Office with rests in it is a question. I asked who it was put to. She said that was the verse her own order cut."),
        Q("roll", "The Climbers' Book", "edda", 45, xp: 1.1, [
            S("The Hall once stood surety for anyone going over the Wyrmspine. Nine went up this spring and none has been struck from the book. Edda wants their cairn read, and the writing over the door of the hall beyond it.",
              [O("Read the Climbers' Cairn", .flag("used.spine1.cairn"), 1, in: "spine1"), O("Read the Lintel", .flag("used.spine2.lintel"), 1, in: "spine2"), O("Tell Edda Rourke", .talk("edda"))]),
        ], closing: "Edda says the lintel in the Hall of the Brood is a roll, kept by someone who cannot spare a single name on it. She has opened a page at the back of the ledger and left the heading blank. I have never seen her leave a heading blank."),
        Q("opensky", "Called Three Times", "maren", 48, xp: 1.6, items: ["q.openlink"], [
            S("Ysolde Marrane was called three times and was not present. Maren means to answer for her, at the top of the Wyrmspine, and has asked to speak before anyone draws steel.",
              [O("Read the link on the cave floor", .flag("used.spine3.link"), 1, in: "spine3"), O("Speak with the woman in the link", .flag("met.ysolde"), 1, in: "spine3")]),
            S("The Elder does not want vengeance. She has a count, and it is short, and she asks whether the Lamplighters will answer for the names they have struck from it. The arch beyond is open, and we are armed.",
              [O("Answer her, or go through the arch", .flag("sky.settled"), 1, in: "spine3")]),
            S("It is done, in the sense that it cannot now be done the other way. Edda keeps the book.",
              [O("Tell Edda Rourke", .talk("edda"))]),
        ], closing: "I have written down what was asked of us at the top of the world and what we said. I have left room under it. Edda says it is the first entry in her book that is not finished when the ink is dry."),
    ]

    // MARK: The account

    static let act4Chapters: [(when: Cond, note: Note)] = [
        (.done("ashore"), Note(id: "ch.stone", title: "XIV. Past the Stone", text: "There is a stone at the head of the river, where the Orl stops being a road and becomes a stair. Orlenne set it there in the year of the Compact, and it is the only honest document the city ever issued. It says that past this point no fire is owed and none is kept, and that what sleeps above sleeps of its own will. Then the men who cut it went home and forged a chain for the sleeper anyway, one link of it, against the day she should see reason.\n\nYsolde Marrane read it on her way by. She had come up the river in a boat full of priests who would not look at her, having that week ended a city, and she had left her son with people who would write him into a margin. She had no likeness. The physicians had taken it some time before, and she had struck the man who did it; but the ferryman watched her lean out over the water the whole way, as one feels for a tooth. She went up the giants' road in court shoes. The ferryman's memory, which is longer than he is, stops at the snow.\n\nThe archivist had always rather hoped that she got away. It was the one soft thing she permitted herself about her family. It had not occurred to her, in eleven years of indexing them, that there are two directions in which a person can leave a bargain, and that Ysolde had never in her life taken the easy one.",
              by: ["narrator", "narrator", "narrator"])
            .plain("At the top of the river is a stone that marks where the old bargain ends. Above it, nothing was stolen and nothing is owed. After the city drowned, the Regent's wife Ysolde walked past that stone and up into the mountains. Her reflection had already been taken by the doctors, so she cannot die. Maren always hoped Ysolde ran away to safety. In fact she went on to do something hard.")),
        (.done("office"), Note(id: "ch.rests", title: "XV. Rests", text: "In the fen beyond the mountains there is a people with scales, and a painted wall, and a row of handprints at the height of a child. Every one of them puts a hand there in its sixth year and is taught the four lines. Seed before root. Root before leaf. They are taught where to breathe. They are taught, with great strictness, where not to sing: four beats here, four there, and you come back in a third higher. No one has ever told a child of that people what the silences are for. No one knows. They are kept as exactly as the words.\n\nBehind the fane is the garden, and the garden is a wyrm, and he breathes what they burn and is the gentler for it. He sings in his sleep. They have arranged that he shall never do otherwise. It is kinder than a chain, and it was devised by kinder people, and one of them walked the whole width of the mountains to stand at the back of a drowned cistern and hear frogs sing a different part of the same thing. It wept, or did what they do. Then it went home to tell its hierophant that the rests had been for someone.\n\nThe Lamplighters reached the hierophant first. They had been asked for the words on a wall, and he was standing in front of it. The priest who sent them heard the rests at once, being of an order that had cut a verse of its own, and she heard too what it meant that nobody would now be burning the censers. The Lamplighters had ended one more quiet arrangement that they had not understood. They were, by this time, very good at it.",
              by: ["narrator", "narrator", "narrator"])
            .plain("Across the mountains a scaled people sing four lines and carefully keep silent gaps in them, without knowing why. They keep a dragon asleep with smoke so he sings his part in his sleep. The gaps are for other voices: it is one part of a much bigger song. You killed their priest to reach the wall, so nobody is burning the smoke now. Once again you ended something you did not understand.")),
        (.done("roll"), Note(id: "ch.count", title: "XVI. The Count", text: "She had been hatched into the count, as all of them were. Before she had a shape to herself she had the line: here, and here, and here, sung north through the roots of the world by every throat there was, and she had added hers before her eyes were open. It was not a duty. A duty is a thing you could decline. It was nearer to having a place in a nest, and knowing by the warmth on each side who was beside you.\n\nThen one of the places went strange. Her sister under the southern mountain did not stop, but her line turned downward, to a single listener, and it said the same thing and meant something else. The Elder did not understand what had been done. Her kind had no word for it, having never needed one. She understood only that there was a gap on one side of her where there had been warmth, and she did what one does in a nest, and spread to cover it. She sang two lines. She had sung two lines for three hundred years. She was very tired, in the way that mountains are.\n\nThe small quick ones had come up, in that time. First one without a face, who sat down in the open iron and said in a voice like a wren's that she was there to be held, and why. It was the first true thing the Elder had been told by anything that made fire with its hands. She had asked whether the small one consented. She asked everything; it was the only way she knew to want something. Later the others came, in sixes and in companies, bright with borrowed strength, and they did not ask. Wherever they had been, a line stopped.\n\nShe did not hate them. She had watched their valley once, kindly, when they kept a road of lights along the river so that she could count them too. The lights had gone out an age ago. She lay on the open sky and held the line for all the ones who had stopped, and under the ice at the top of the world something turned over, a little, and listened harder. The Elder counted what she had left. Then she did the only thing her kind has ever done about anything. She began to think how to ask.",
              by: ["narrator", "narrator", "narrator", "narrator"])
            .plain("This is told from the side of the eldest dragon. All dragons sing one line toward the north, all their lives: I am here. When the dragon under the mountain stopped singing her part, the Elder sang it for her as well, for three hundred years. Then adventurers came to hunt dragons, and each one killed was a voice gone. The Elder does not hate you. Something under the northern ice listens to the song. She decides to ask you for help.")),
        (.all([.done("opensky"), .flag("end4.asked")]), Note(id: "ch.lit", title: "XVII. Lit", text: "They did not fight her. It is the least sung thing the Lamplighters ever did, and there are fourteen people in Fordwatch who will tell you it was the hardest: to stand at the top of the world in the best steel they owned, with the greatest fight of their lives one arch away, and let an archivist go first.\n\nShe told the truth. That was all. A woman in borrowed boots stood in front of her own ancestor, and of something the size of weather, and said what the Lamplighters had done with the child under the mountain: all of it, including the parts she had argued for. Nobody of her name had done as much in three hundred years but one, and that one was sitting in the open link, listening, with a face no eye could keep hold of. What the Elder made of it depended on what there was to tell. But she had not come to judge. She had a count, and it was short, and she asked the strongest things in the valley whether they would answer for the names they had struck. They said yes. They did not know to what. It is the only honest way anyone has ever said it.\n\nThat dusk, for the first time in three hundred years, the way-lamps were lit along the ford road, from the ford to the stone. The guildmistress lit the first. A woodward lit the last and stood by it, looking up. It had been the first article of the Hall for longer than there had been a Hall: that we be counted. Fordwatch had thought itself a toll town, and then a lamp town. It had been a voice. A small flat one, long dropped out, coming back in a third too high.\n\nI have written 'the archivist' again. I mean me; I shall try to stop. I go up to the Toll Stone on market days and am corrected by a woman who cannot die until I find out how to give her back her face. The physicians had that art from the south, where she says all of this was done once before, with glass, and done wrong. So that is where the account goes next. I used to believe that my family's story was a debt. I think now that it was a rest: four beats where somebody was meant to answer.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You did not fight the Elder dragon. Maren told her the whole truth about what you did with the egg. The Elder asked if you would answer for the dragons you have killed, and you said yes without knowing what it will cost. That evening the lamps were lit along the road again. Long ago those lamps were how the dragon counted the people of the valley. The story goes south next, to find a way to give Ysolde her face back.")),
        (.all([.done("opensky"), .flag("end4.struck")]), Note(id: "ch.fewer", title: "XVII. Fewer", text: "They killed her on the open sky, fourteen of them, at the top of everything, and it was the greatest feat of arms that has been or will be, and this time they let it be called that. Fordwatch rang every bell it had. The grain factor wept. Children were named for the ones who struck the last blows.\n\nThe archivist had asked to speak first. She was a long way down the path with her hand on the rock, getting her breath and arranging a sentence, when the sky came down; and when she reached the cave there was only a woman standing by an iron link as long as herself, with a face no eye could keep hold of, already singing. Two lines at once, in a throat that could not wear out. She sent the archivist home. She said one Marrane on that mountain was more than it had asked for.\n\nThe guildmistress wrote them all back in and did not close the book. She had worked out by then what the names over the brood's door were, having kept such a list herself. She knew what her Hall owed on a line struck through, and to whom it was carried, and that there was now no door to carry it to. She had the lamp over the Hall door taken down and cleaned. Nobody had asked her to. She said she wanted to see what it had been for.\n\nI have written 'the archivist' again. I mean me. I had the question ready and I was not there to put it, which is how my family generally manages. One voice is holding the whole count now, and it is a human one, and it is my grandmother many times over, by way of a margin. She told me, before she sent me down, that it was done once before in the south with glass and done wrong, and that what listens under the northern ice is listening harder. So that is where the account goes. We are very strong. I have begun to wish it were the kind of trouble that helped with.",
              by: ["narrator", "narrator", "narrator", "maren"])
            .plain("You killed the Elder dragon. The town cheered. But Maren arrived too late to speak, and now Ysolde alone has to sing the parts of all the dead dragons. Edda understands that the names over the dragons' door were a list of members, like her own book, and that the guild owes something for each one and has nobody left to pay it to. Whatever listens under the northern ice is listening harder. Being strong may not help with that.")),
    ]

    // MARK: People

    private static let told = Cond.done("firstfire")
    private static let gAshore = Cond.all([told, .fresh("ashore"), .level(35)])
    private static let gOffice = Cond.all([.done("ashore"), .fresh("office"), .level(41)])
    private static let gRoll = Cond.all([.done("office"), .fresh("roll"), .level(45)])
    private static let gSky = Cond.all([.done("roll"), .fresh("opensky"), .level(48)])
    private static let asked = Cond.all([.done("opensky"), .flag("end4.asked")])
    private static let struck = Cond.all([.done("opensky"), .flag("end4.struck")])

    /// What Act IV adds to people who were already there, laid over the weave as the weave was laid over the first.
    static let act4: [String: (front: [Topic], late: [Topic])] = [
        "edda": (front: [
            news("edda.pencil", .done("ashore"), [
                "*The Hall door is bare. There are four nail holes in it, and somebody has rubbed tallow into them.*",
                "I took the notice down this morning. I've not burned it. It's pasted in the back of the book, because it happened, and I don't keep a book that says otherwise.",
                "She went door to door with the truth and took what came. Then she did small right things for a year and never once asked me how long. That's how you know. The ones who ask how long are still thinking about themselves.",
                "*She turns the ledger round. A new line, in pencil: M. Marrane, archivist to the Hall.* Pencil, mind. Same as you were. She's at my table tonight, and Tam's sent a loaf that's far too big. People get things wrong. Some get them badly wrong. It isn't the end of anybody, if they'll do the walking back.",
            ])
                .plain("Edda has forgiven Maren. Maren told everyone the truth, took the blame, and then did small good things for a year without asking when she would be forgiven. Edda has written her into the guild book. The lesson: people can get things badly wrong and still come back from it, if they do the work of making it right."),
            T("hail", .all([.stage("opensky", 2), .flag("sky.asked")]), [
                "*You give her all of it: the link, the woman in it, the choir, the count, the asking. She does not write. When you come to the lamps she takes her hand off the ledger.*",
                "Ford to stone, at dusk. *She opens the book from the front, at the sheet gone brown.* First article. The lamps to be lit, that we be counted. I told you once that nobody living knew what the counting was. I had it for a clerk's word. The toll, counting heads.",
                "It was never the toll. Something up there was counting us, kindly, by our lights, since before Orlenne had a wall. And when the city got itself a dragon on a chain it stopped lighting them, because who wants to be counted by a thing you own? And the Hall kept one over the door, lit at noon, for three hundred years, with no notion why. Like a dog waiting at a gate.",
                "So. The dead-share. A third of the take for a year, to the kin of every name with a line through it, and the name's not struck till it's carried. You said yes to that on a mountain, for dragons. *She very nearly smiles.* I carried one late for twenty years. I'm not having this Hall carry another.",
                "*She heads the blank page. You cannot see what she writes.* We light them tonight. All of them, ford to stone. Then south, your faceless woman says, and then north. I'll count you out and I'll count you back.",
            ], [.advance("opensky"), .flag("end4.asked")])
                .plain("You told Edda everything. She now understands the guild's first rule: light the lamps so that we are counted. Long ago a dragon counted the valley's people, kindly, by their lamps. The city stopped lighting them once it had a dragon in chains. You promised the Elder dragon the guild would pay what it owes for the dragons it killed, as it does for its own dead. Edda means to keep that promise. The lamps will be lit tonight."),
            T("hail", .all([.stage("opensky", 2), .not(.flag("sky.asked"))]), [
                "*You tell her the Elder is dead. The square outside already knows; somebody is ringing something.*",
                "And all of you back. *She writes the line, blots it, and does not close the book.* That's the whole of what I want from any day. I've said that to you before and meant it more.",
                "Maren came down an hour ahead of you and wouldn't come in. She said there's a woman up there standing by a chain, singing two parts, who told her to go home. She said the lintel was a roll, same as I thought, and that we've closed it.",
                "*Her hand is flat on the ledger.* I know what the Hall owes on a line, and I know what it is to have nobody left to carry it to. I'd hoped to get through the rest of my life without learning that at a bigger size. Go and eat. They'll want to cheer you, and you earned it, and that's the worst of it.",
            ], [.advance("opensky"), .flag("end4.struck")])
                .plain("You killed the Elder dragon and all came home. The town is celebrating. Edda is troubled. The names over the dragons' door were a list of members, and you have ended it. The guild owes a debt for each one, with nobody left to pay it to. She says you earned the cheering, and that is the sad part."),
            T("hail", .ready("roll"), [
                "*She hears the cairn out, and writes nine lines in the thin book, and blots each one. Then you give her the lintel, and she stops writing.*",
                "Say them again. Who is warm. Who is patient. Who is hungry. Who remembers.",
                "That's not a boast over a door. That's a roll. Names, and what each one's for. I keep one. You don't write down what a body's for unless you'd have to cover for them if they dropped.",
                "And the dead one on the Aerie, who doesn't know it and won't stop. I know her too. That's Brann at his forge, and the Regent in his chair. That's somebody who can't be spared from a watch because no relief ever came. Somebody up that mountain is short-handed, and has been for a very long time.",
                "*Her hand goes flat on the ledger.* And the Hall goes up there for scales. I've a column for it. I was proud of the column. If it's a roll, somebody keeps it, and we have been putting lines through it. I know what the Hall owes on a line. I'd like to know who to.",
            ], [.advance("roll")])
                .plain("Edda realises the names over the dragons' door are not a boast. They are a list of members and what each one does, like her own book. Someone up the mountain is short of helpers and has been for a long time. The guild has been killing dragons for their scales. If the dragons are members of something, the guild owes a debt for each, and she wants to know who to."),
            T("hail", gRoll, [
                "*There is a second book on the table, thin, with a string round it. You have not seen it before.*",
                "Climbers' book. The Hall used to stand surety for folk going over the Wyrmspine: write them in at the ford, strike them when they came back down. Nine went up in the spring after the mountain went quiet, to see whether the old dead one on the Bone Aerie was dead yet. None's been struck.",
                "They'll have left a cairn. That sort always does; it's the last sensible thing they do. And past the Aerie there's a hall with writing over the door, that Maren wants and can't climb to.",
                "I want to know whose names to put a line through. Will you [go up for the count]?",
            ])
                .plain("Nine climbers went up the Wyrmspine mountains in spring and none has come back. Edda wants you to find the pile of stones they will have left and read it, and to read the writing over the door of the hall further up. Say you will go up for the count."),
            T("go up for the count", gRoll, ask: "We'll go up.", ["Count yourselves first. Then again at the top. It's the second count people skip."], [.start("roll")]),
            news("edda.articles", .done("cairn"), [
                "*She turns the ledger round. Pasted inside the front board is a sheet gone brown, in a hand much older than hers.*",
                "The articles. You've signed under them, so you'd best hear them once. First: the lamps to be lit at dusk, ford to stone, that we be counted. Nobody's lit a way-lamp in forty years, and nobody living knows what the counting was. We kept the one over the door.",
                "Second's the one I taught you: one at a time. Third is the dead-share. When a Lamplighter doesn't come back, a third of the Hall's take for a year goes to their kin, and the Hall carries it to their door itself. The name isn't struck from the book until it's been carried.",
                "*She turns the book back.* There are three names in here not struck. Don't ask me today.",
            ])
                .plain("The guild has three old rules. One: light the road lamps at dusk so that we are counted. Nobody remembers what that means. Two: fight one at a time. Three: when a member dies, the guild owes their family a share of its earnings, and must carry it to their door. Edda admits three such debts have never been paid. She does not want to talk about it yet."),
        ], late: [
            T("go up for the count", .always, ["It's counted. I've the book."]),
        ]),

        "pell": (front: [
            T("hail", .all([.stage("ashore", 0), .ready("ashore")]), [
                "*You give him the stone's words, and then the knife's. He has you say the knife's again.*",
                "No fire owed and none kept. What sleeps above sleeps of its own will. So that's where she went: out of the bargain. Off the edge of the paper.",
                "And small and neat, the scratching, you say, and in trade-tongue. I've carried that hand over the river forty years and taken its nails. She gets about, the tinker's sister. Or she heard it through the rock and paid somebody to climb.",
                "They all heard her. I'll tell you what I don't like. I've the remembering of every Pell there's been, and I never once wondered who we had the trick of it from. It isn't a thing people do. Take it to the archive lass. It's her blood went up that road.",
            ], [.advance("ashore")])
                .plain("The stone marks where the old bargain ends: past it, nothing is owed. So that is where Ysolde went, out of the bargain. The newer scratching under it is in Nix's handwriting. Pell is also uneasy that he never wondered how ferrymen came to pass their memories down. Take the news to Maren."),
            T("hail", gAshore, [
                "*He is looking upriver, which is not the way his work lies.*",
                "There's a piece of the remembering I never had cause to take out. The Pell that carried the woman with no face in the water: he didn't put her off at any landing. She had him pole on past the last weir, to where the river's a stair, and set her down by a stone. Square letters. He couldn't read, and I can't read it for him now.",
                "Then she walked up the giants' road in court shoes. He watched till the snow took her. That's the end of what I was handed, and it's sat in me forty years like a stone in a boot.",
                "It's the frost giants' road now, and a jarl called Hrothmar holds it, who'd not let a ferryman by. You've been letting yourselves by things all year. Will you [read the stone] for me?",
            ])
                .plain("The ferryman of long ago took the woman with no reflection up past the last landing and left her by a stone he could not read. She walked on up the giants' road. Frost giants hold that road now, led by a jarl called Hrothmar. Pell wants you to go and read the stone. Say you will read the stone."),
            T("read the stone", gAshore, ask: "We'll read it.", ["Read what's under it and all. Folk who cut stones say what they were told to. It's whoever comes after with a knife that says what happened."], [.start("ashore")])
                .plain("Read the newer scratching under the stone's main words too. The official words say what the carvers were told to say. What someone adds later tells you what really happened."),
            news("pell.lamps", asked, [
                "Lamps on the ford road. I stood in the boat and watched them go up, one after another, and I knew the order they'd be lit in before they were. That's remembering, that is, and not mine.",
                "There was a Pell who was paid to carry the first lamp oil over. Paid by what, I can't get at. But it's from then we have the trick of handing it down. *He looks at the mountains.* I think it was wages.",
            ])
                .plain("Pell watched the lamps being lit and somehow knew the order. That is a memory from an earlier ferryman. He thinks a ferryman long ago was paid to bring the first lamp oil, and that the gift of passing memories down was the payment. He suspects it came from the dragons."),
        ], late: [
            T("read the stone", .always, ["It's read. I'd as soon it hadn't needed to be."]),
        ]),

        "ilse": (front: [
            T("hail", .ready("office"), [
                "*She reads it under her breath, beating time on the shrine step, and stops in the same place twice.*",
                "Here. And here. Do you hear it? No, why would you. There are rests. Four beats where nobody sings, and then they come back in a third higher, as you would if someone had just answered you.",
                "This is one part. It was written for a great many voices, and they have kept theirs perfectly for longer than they can remember, and forgotten that there were others. They stand in a fane and leave silences for a choir that is not there.",
                "And he who is the garden breathes what they burn, and is the gentler for it. They keep a wyrm drowsy with smoke so that he will go on doing his part in his sleep. *A long pause.* It is kinder than a chain. I notice that is all I can find to say for it.",
                "You killed the hierophant. I asked for a wall, and I did not ask what stood in front of it. Nobody is burning the censers now. I am in no position to be shocked; I learned Slack from an order that drowned a city. But somebody should write down who sings his part when he wakes.",
            ], [.advance("office")])
                .plain("The scaled people's song has silent gaps in it. It is one part of a song written for many voices, and they have forgotten the other parts existed. They also keep a dragon asleep with smoke so he sings his part while he sleeps. You killed their high priest to get the words, so nobody is burning the smoke now, and the dragon will wake. Ilse is troubled by that."),
            T("hail", gOffice, [
                "*She is hoarse. She has been singing in a cistern, at the turn of every tide, with frogs.*",
                "Oolu had a guest at Slack. One of the scaled people from the fen beyond the mountains, come a very long way to stand at the back and listen. It left before the close. Oolu says it wept, or did what they do.",
                "It left this. *A strip of bark, painted in green.* Four lines, each resting on the one before. Seed before root, root before leaf. That is not a prayer. A prayer asks. That is an order of service.",
                "They keep a fane in Sallowmere and a garden behind it, and their hierophant does not receive. I should like the whole of what they say, as it stands on their wall. Will you [bring me the litany]?",
            ])
                .plain("One of the scaled people from beyond the mountains came to hear the frogs sing, and left four painted lines behind. Ilse can tell they are part of a ritual, not a prayer. She wants the full words from the wall of their temple in Sallowmere. Say you will bring her the litany."),
            T("bring me the litany", gOffice, ask: "We'll bring it.", ["Mind the handprints, if there are handprints. With us it was a row of little blue cups. One was mine."], [.start("office")]),
        ], late: [
            T("bring me the litany", .always, ["I have it by heart. I find I leave the rests."]),
        ]),

        "maren": (front: [
            news("maren.back", .done("ashore"), [
                "*There are children under the long table again. One of them is doing the Master of Sewers.*",
                "I have been asked to supper at the Hall. Edda said it exactly as if she were reading out a fine. I've been four nights. Pell didn't count my fare on Thursday. He looked rather cross with himself, and then he didn't count it on Friday either.",
                "I'm in the ledger. In pencil! *She is laughing, and it is the first time you have heard it since the lamps went over.* I asked her when it goes to ink and she said, when I stop asking.",
                "I kept count of the drops, you know. Every one. And at some point I lost the count, and didn't go back for it. I think that may be what full is.",
            ])
                .plain("The town has taken Maren back. Edda invites her to supper, Pell has stopped counting her fare, and she is in the guild book. She used to count every small sign of trust returning. At some point she stopped needing to count, and that is how she knows it is mended."),
            T("hail", .stage("ashore", 1), [
                "*She has the rubbing of the Toll Stone flat under both hands before you have finished speaking.*",
                "Sleeps of its own will. That is a term of art. Orlenne put it on a boundary: we attest that what is past this stone has agreed to nothing. Somebody was honest for the length of one sentence, three hundred years ago, and then went back down and forged a link for her anyway.",
                "And Ysolde read it on her way past. She would have. She read everything, and then she did the thing nobody else in my family has managed. She went and asked.",
                "*Formally.* There is no evidence she reached the top. *She hears herself, and stops.* No. I'm not going to do that any more. There's no evidence because nobody went to look, and nobody went to look because the one who should have was indexing barley.",
                "They all heard her, and she has stopped. Whatever is up there has had a season to think about that. I want to know what a dragon does when it is owed and nobody has rung a bell.",
            ], [.advance("ashore")])
                .plain("The stone says that what sleeps beyond it has agreed to nothing. So the people of Orlenne knew the dragons had never agreed to the bargain, and chained one anyway. Ysolde read it and went up to do what nobody else in the family did: ask. Maren catches herself hiding behind formal words and stops. The dragon under the mountain has gone silent, and Maren wants to know what the other dragons will do."),
            T("hail", gSky, [
                "*She is wearing boots. You have never looked at Maren Quill's feet before, and now you understand that she has only ever owned shoes.*",
                "Halvard had her called three times on the last night, and she was not present, and he had her glass carried in instead. I have read that line a hundred times as a piece of his cruelty. It is also simply a summons that was never answered. It is still open. She was a Marrane, and so am I.",
                "There's a line in the physicians' bench-book that I indexed and did not read. The body, having no likeness to grow old in, cannot finish. They took her likeness before she left. *Very evenly.* I have always rather hoped she got away. I had not asked myself what from.",
                "I am going up to the Open Sky, behind you, because whatever is at the top has been owed an answer by my family since before that roll was punched, and you are the only people I know who can get an archivist up a mountain. I won't ask you not to fight. I'm asking you to let me [answer first].",
            ])
                .plain("Maren wants to climb to the top of the mountains with you. Ysolde was called three times and never answered, and Maren means to answer for the family. She has also worked out that the doctors took Ysolde's reflection, so Ysolde cannot die and may still be up there. Maren is not asking you not to fight. She asks to speak first. Say she may answer first."),
            T("answer first", gSky, ask: "You'll have your answer first.", ["Thank you. If I go formal up there, tread on my foot. She's hearing it straight from one of us or not at all."], [.start("opensky")]),
            news("maren.sky", asked, [
                "She came down as far as the Toll Stone and not a step past it. She says she left the Compact at that stone and will not walk back in. I go up on market days. She corrects my catalogue.",
                "She can't finish, you know. Not without the likeness, and the likeness is in a mirror upriver with her handwriting on it, and neither of us knows how the two are put back. The physicians had the art from somewhere south, over the water. Glass, she said. Done once before, and done wrong.",
                "I asked her whether it was enough. Halvard's question. I'd had it saved up for eleven years and I gave it to the wrong ancestor. She said: ask me when I've a face to answer with.",
            ])
                .plain("Ysolde came down as far as the stone and will go no further. She cannot die until she gets her reflection back. It is in the mirror, and nobody knows how to rejoin them. The skill came from somewhere to the south, where it was tried once before and went wrong. That is where the story goes next."),
            news("maren.struck", struck, [
                "I didn't answer first. *She is very formal, and then is not.* I'm not blaming you. I was a long way behind you on the path, and I'd stopped to get my breath, and by the time I had a sentence ready the sky had come down.",
                "She's still up there. She sent me home. She said one Marrane on that mountain was already one more than it had asked for.",
            ])
                .plain("Maren did not get to speak first. She was too far behind, and the fight was over when she arrived. Ysolde is still up there and sent her home."),
        ], late: [
            T("answer first", .always, ["It's answered. Not by me, or not only."]),
        ]),

        "hesk": (front: [
            news("hesk.lookedup", .done("ashore"), [
                "I looked up. *He says it to the kettle.* Took me long enough.",
                "She's done the work nobody under that mountain wanted, every day since, and asked nothing for it. Same as when she was small and said she'd dropped her own coal. A year of that. Then one of the young ones sat down by her bowl. Then two. Last month the old ones sent to ask if she'd read them a thing, her being the one with letters. She came up to tell me and didn't know what to do with her hands.",
                "So I gave her the kettle to hold. She mends beside me on market days now. Badly. Folk here stare; let them, they'll get used to it. I did. She's my sister. She did a wrong thing, a big one, and she's still my sister, and it turns out both of those can be true on the same day.",
            ])
                .plain("Hesk has forgiven his sister Nix. She spent a year doing thankless work for her people and asking for nothing, and slowly they came back to her. She did a very wrong thing, and she is still his sister. Both are true at once."),
            news("hesk.sleeper", .done("opensky"), [
                "A choir of them, is it, up the mountain. All saying it north. *The kettle in his lap has stopped.*",
                "Skrit said the Sleeper. King's word, old word; my grandmother's grandmother had it. Nix never did. Nix said she. I took it they were the one thing. We're not a people who keep two words where one will do. You carry nails by the weight.",
                "So what's the old word for?",
            ])
                .plain("The goblin king's old word was the Sleeper, but Nix always said she for the dragon. Hesk had assumed they were the same thing. Now he wonders whether the Sleeper is something else entirely. That is a hint about what lies under the northern ice."),
        ], late: []),

        "tam": (front: [
            news("tam.lamps", asked, [
                "Lamp oil! Forty lamps, ford to stone, every dusk, and who's the Hall's factor? *The laugh arrives on time, for once.*",
                "My youngest asked who they're for. I said: so we're counted. She said, by who? I've four children and that's the first time one of them has frightened me.",
            ])
                .plain("Tam is happily selling oil for the road lamps. His daughter asked who is counting us by them. That question frightens him."),
        ], late: []),

        "sela": (front: [
            news("sela.lamps", asked, [
                "You told a dragon the Hall would pay its dead-share. *She almost laughs.* I waited twenty years for mine.",
                "I'll light the stone end. It's by my wood. Don't thank me. I want to see whether anything looks down.",
            ])
                .plain("You promised a dragon that the guild would pay what it owes for the dead. Sela waited twenty years for her own share. She will light the lamp nearest her wood, to see whether anything looks down."),
            news("sela.struck", struck, [
                "They're ringing bells for you in the square, and the mountain's quiet, I hear.",
                "I know what a wood sounds like when the last of something has gone out of it. It isn't peace. It's only fewer.",
            ])
                .plain("The town is celebrating the dragon's death. Sela knows the quiet that comes when the last of something is gone. It is not peace. There is only less in the world."),
        ], late: []),
    ]

    static let act4People: [NPC] = [
        NPC(id: "ysolde", name: "Ysolde Marrane", title: "Consort of Orlenne, not present", color: 0xB8C4E0, inTown: nil,
            look: "A woman sitting in the gap of a chain-link as long as she is, her back against one end of it and her feet against the other. Court dress three centuries out of fashion, mended with sinew. The eye slides off her face; afterwards you could not say what it looked like.",
            voice: "Woman who sounds forty and has been speaking for three hundred years, mostly not to people. Low, exact, courtly, with the long vowels of a dead court. Entirely without hurry or self-pity. Dry. When she is moved she becomes more precise, not less.",
            topics: [
                T("hail", .all([.flag("slain.athravane"), .not(.flag("sky.asked"))]), [
                    "*She is standing. The link lies behind her, and the hall beyond is very quiet, and she is listening to that.*",
                    "You've done it. I heard her part stop. I have heard a great many stop.",
                    "I sang beside her for three hundred years. I know her line as well as my own; I shall have to. Go down. There is nothing more up here that you can kill, unless you count me, and that has been tried by experts.",
                ], [.flag("met.ysolde")])
                    .plain("You killed the Elder dragon before talking to anyone. Ysolde heard her song stop. Ysolde will now have to sing the Elder's part as well as her own. She tells you to go back down."),
                T("hail", .flag("sky.asked"), [
                    "She has gone up into the north wind. She will be back on this rock at the turn of every season, to hear what you have learned to carry, and she will not be gentle about it. It is how they teach their young. Nobody dies of it who doesn't insist.",
                    "Take the girl down. She keeps looking at where my face should be, and it's making her formal.",
                ])
                    .plain("The Elder dragon has flown north. She will come back each season to check what you are doing to keep your promise, and she will be strict about it. Take Maren home."),
                T("hail", .flag("met.ysolde"), [
                    "You came back up. Ask me about [the link], or [the child], or [what she asks]. I have nothing but time. The physicians saw to that.",
                ])
                    .plain("Ysolde cannot die, so she has all the time in the world. Ask her about the link, the child, or what the dragon asks."),
                T("hail", .always, [
                    "*She does not get up. Behind you on the path there is the sound of an archivist arriving at the top of a mountain, and stopping.*",
                    "@maren Called three times. Not present. *It comes out very formal. Then, in her own voice:* I'm sorry. I had a sentence ready. I'm Maren. I think I'm yours.",
                    "You have Halvard's hands. Poor girl. Sit down, all of you. She knows you are here and she is in no hurry; she has never been in a hurry in her life. I am Ysolde Marrane. I am what closes [the link].",
                    "Before any of you touches steel, one of my name is going to tell her the truth about [the child]. It will be the second time that has happened. I did the first.",
                ], [.flag("met.ysolde")])
                    .plain("This is Ysolde, the Regent's wife, alive after three hundred years. Maren arrives and tells her they are family. Before anyone fights, Ysolde wants Maren to tell the dragon the truth about the egg. Ask about the link, the child and what she asks."),
                T("the link", .always, ask: "What closes the link?", [
                    "My husband's grandfather had it forged for her, and carried up, and left open against the day she agreed. He believed she was holding out for terms. They cannot be taken from, you see. It isn't that they forbid it. They have no word for it. Nobody had ever taken a thing from a dragon without asking, in all the time there had been dragons, until a Marrane lifted an egg from under a sleeper. They still don't understand what we did. They only know that it was done.",
                    "So I came up and gave her the one thing my family understood. A hostage. One of ours for one of theirs, and I told her why, which was the part that was new. I sat down in the gap. She asked whether I consented. It was the first time in my life that anyone had.",
                    "And then there was the singing to do. Vaskyr had turned her voice down the mountain, to the child, and her part was going unsung. The Elder took it, with her own. Sevrane on the Aerie died forty years in and would not stop, because who else was there? I learned what I could. You would be surprised what a throat can do when it cannot wear out.",
                ])
                    .plain("Dragons had never had anything taken from them without being asked, so they did not understand what the Marranes did when they stole the egg. Ysolde came up here and offered herself as a hostage: one of her family for the one they took. The dragon asked whether she agreed, and nobody had ever asked Ysolde that before. Since then she has helped the Elder sing the parts of dragons who went silent."),
                T("the child", .flag("end.returned"), ask: "Tell her, Maren.", [
                    "@maren It's free. They carried it down themselves and laid it on the chain, and rang nothing. I argued for the bells. I want that heard too. I was wrong, and they did it anyway.",
                    "*For a time Ysolde says nothing. Something very large shifts in the hall beyond, like weather making up its mind.*",
                    "She knows. She has known since the dusk it happened. Vaskyr came over the spine with it in her mouth, and there has been a new voice in the north ever since, very small, and flat. She wanted to hear whether you would say it straight. And I wanted to hear it said at all.",
                    "Three hundred years I have sat here as surety for a thing I could not do myself. I had thought that when it was done I should feel discharged. I find I only feel that I may stop counting. Now hear [what she asks].",
                ])
                    .plain("Maren tells the truth: you gave the egg back, even though Maren had argued for the bells. The dragon already knew. She wanted to hear whether you would say it honestly. Ysolde can finally stop waiting. Now ask what the dragon asks."),
                T("the child", .flag("end.kept"), ask: "Tell her, Maren.", [
                    "@maren No. *You can hear her deciding not to be formal.* The mother's dead. We rang the bells and a handful of them killed her. The child is in the forge where it always was, kept warm, and my town is rich on it. Six of these people stand at the door in shifts.",
                    "*Ysolde closes her eyes. It is the only thing about her face you will remember.*",
                    "So there are Marranes in Orlenne again, with better bread. I drowned a city to stop that. You'll forgive me. I am told it is a fault in me that I mind.",
                    "She heard Vaskyr stop. She did not know why until now. She is not angry. I want you to understand how much worse that is. She is doing a sum. There is a voice in your crucible that has not yet said its first word. Hear [what she asks].",
                ])
                    .plain("Maren tells the truth: you killed the mother, and the egg is still kept in the forge, making the town rich. Ysolde is bitter, because she drowned a city to stop exactly that. The Elder is not angry. She is working out what it means, which is worse. Now ask what she asks."),
                T("the child", .flag("end.given"), ask: "Tell her, Maren.", [
                    "@maren The mother's dead. We rang the bells and they killed her; I told them to. The child we gave to the goblins, who had heard her through the rock all their lives. It's being told everything. I am to go under the mountain myself, to be the one of our name it can ask.",
                    "*Ysolde looks at her for some time.*",
                    "You killed the mother and then asked the child's leave to be forgiven. That is a Marrane all over. It is also the best one I have heard of.",
                    "She heard Vaskyr stop. She has listened since for the little one, and hears it turning toward small rough voices, through rock. She says it will be asked, then. She says that is more than was done for any of them. Hear [what she asks].",
                ])
                    .plain("Maren tells the truth: you killed the mother and gave the egg to the goblins to raise, and it is being told everything. Ysolde thinks that is the best a Marrane has done. The Elder says the young one will at least be asked what it wants, which is more than was ever done for the dragons. Now ask what she asks."),
                T("the child", .flag("end.cold"), ask: "Tell her, Maren.", [
                    "@maren Dead. Both. They killed the mother, and then the coals were raked out of the first crucible so that nothing would ever be owed again. One woman put her name to it alone. It took four days.",
                    "*Nothing moves in the hall beyond. It goes on not moving for a long time.*",
                    "She says: two. That is all. She says it the way your guildmistress would, I think, from what I have heard through the stone of your guildmistress.",
                    "I am not going to tell you it was wrong. I sat my husband in the dark for three hundred years on a principle. But you thought it was the last line in the book, and it was two lines in hers. Hear [what she asks].",
                ])
                    .plain("Maren tells the truth: the mother and the egg are both dead. The Elder says only one word: two. Two more gone from her count. You thought it was the end of the matter, but to the dragons it was two more lost. Now ask what she asks."),
                T("the child", .always, ["One of my name will tell her. Not before they know it themselves. And then there is [what she asks]."]),
                T("what she asks", .always, ask: "What does she ask?", [
                    "It isn't vengeance. Put that out of your heads; it is a thing people do. What you call the brood is a choir. Each of them sings one line, north, all its life: I am here. Something under the ice at the top of the world is listening for all of them, and while it can hear them all, it sleeps. I was never told what it is. I was told what it is to them, and the word was the one Vaskyr used to the egg.",
                    "The Hall goes up these mountains for scales. The rime wyrm. The dreamer in the garden. The four in the hall below, who were holding more parts between them than I could number. She does not call it murder. She calls it a count, and the count is short, and she is old, and I am one woman with a borrowed line.",
                    "So she asks. She can do nothing else; it is the whole of their law. Will the Lamplighters [answer for them]? For every name you have put a line through. I don't know what it will cost you. South, first, I think. It was done once before, down there, with glass, and done wrong. Then north.",
                    "Or you may go through that arch in arms. She will meet you. She has no word for that either, but she has watched us long enough to have learned the thing itself.",
                ])
                    .plain("The dragons are a choir. Each sings one line north all its life: I am here. Something under the ice at the top of the world listens, and it stays asleep only while it can hear them all. Your guild has been killing dragons, so the choir is short. The Elder is not after revenge. She asks: will the Lamplighters answer for the ones they killed? Say yes, or go through the arch and fight her."),
                T("answer for them", .all([.flag("met.ysolde"), .not(.flag("slain.athravane")), .not(.flag("sky.asked"))]), ask: "The Hall will answer for them.", [
                    "*She gets up out of the link. It takes her a long time. Behind her the whole sky seems to lean down into the cave mouth and look at you, once, and withdraw.*",
                    "She consents. So do you. I have sat three hundred years in the place where that was missing.",
                    "She says one thing more, and I can make nothing of it, so I shall give it you as it came. She says your road used to be lit. From the ford to the stone, at dusk. She says that is how she used to count you. I never saw a lamp on that road in my life.",
                    "@maren *Quietly.* Edda will know. Come down with us. Please. There's a glass in my archive with your handwriting on it, and I've nobody to check my reading against.",
                ], [.flag("sky.asked"), .flag("sky.settled")])
                    .plain("You said yes, so there is no fight. The Elder accepts. She adds that your road used to be lit with lamps at dusk, and that was how she counted you. Ysolde does not understand that, but Edda will. Maren asks Ysolde to come down the mountain with you."),
                T("answer for them", .always, ["It is answered, one way or the other."]),
            ]),
    ]
}
