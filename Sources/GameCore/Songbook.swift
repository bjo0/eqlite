import Foundation

// Lark's songbook: the words (to-do 66), written against docs/writers-guide.md. Before adding a
// verse, read the guide, and then these:
//
// - Every verse fits one of the three shapes below, so that a new verse goes to an old tune and
//   the tune itself says what kind of news it is.
// - Every song is Lark wanting something, and retells what the guild did with spin. The gap
//   between what happened and what she sings is the joke, and the joke is on her.
// - The punch word is the last rhyme of the stanza, with its partner planted two lines before.
// - Four stanzas at most, and one refrain line worth humming.
// - Nobody in the guild is named: the player can rename them, and a recording cannot follow.
// - One song is straight. It is the only one, so that it lands.
//
// Nothing here is recorded (to-do 68). Until it is, a song is read in the game as a sheet.

/// The fixed pattern of a stanza. A tune is written to a shape, so every verse in that shape fits it.
public struct StanzaShape {
    public let id: String
    /// In words, for whoever writes the next verse.
    public let rule: String
    /// How many syllables each line of the stanza may have, the refrain not counted.
    public let lines: [ClosedRange<Int>]
    public let refrain: ClosedRange<Int>
}

/// One tune for each mood. Described in words, the way `scripts/music.py` describes the theme: a
/// list of styles and a sentence in braces saying what happens.
public struct Tune {
    public enum Mood: String, CaseIterable { case win, disaster, lament }
    public let id: String, name: String
    public let mood: Mood
    public let shape: StanzaShape
    public let styles: [String]
    public let plan: String
}

public struct Song: Identifiable {
    /// What calls it.
    public enum Call {
        case story(Cond)        // the whole song, once the story has got this far
        case trialLost          // one verse each time a trial is lost without a single kill
        case commission         // one verse each time a commission is won for somebody who is not the bard
        case level([Int])       // one verse each time the bard reaches the next of these levels
    }
    public let id: String, title: String
    public let tune: String
    public let call: Call
    /// The event that calls it, and where it is heard, in words.
    public let when: String
    /// What Lark wants out of it.
    public let wants: String
    /// What can be seen while she sings it. Shown above the words.
    public let setting: String
    /// The stanzas, without the refrain.
    public let verses: [[String]]
    public let refrain: String
    /// The last stanza's refrain, when it turns.
    public var turn: String? = nil
    /// Not a joke anywhere in it. There is one.
    public var straight = false
    /// What she says before each stanza and after its refrain, not sung ("" for nothing). A song
    /// with these goes by turns: talk, a verse, the chorus, talk (to-do 104).
    public var before: [String] = []
    public var after: [String] = []
    /// The guild sings the refrain with her. If the last refrain turns, they keep the old words.
    public var joined = false
    /// The song this one sings again with its words changed, if any. It may share that song's
    /// lines, and those of another song that sings the same one again (to-do 105).
    public var again: String? = nil

    /// Whether it gains a verse as the bard gains levels.
    public var grows: Bool { if case .level = call { return true }; return false }
    public func said(before i: Int) -> String { i < before.count ? before[i] : "" }
    public func said(after i: Int) -> String { i < after.count ? after[i] : "" }
    /// What the guild sings over her at this stanza's refrain, when it is not what she sings.
    public func over(_ i: Int) -> String? { joined && refrain(after: i) != refrain ? refrain : nil }

    /// Whether its verses stand alone and are heard one at a time.
    public var loose: Bool { if case .story = call { return false }; return true }
    public var theTune: Tune { Songbook.tune[tune]! }
    public func refrain(after i: Int) -> String { i == verses.count - 1 ? (turn ?? refrain) : refrain }
}

public enum Songbook {
    // MARK: Shapes and tunes

    /// A win. Four lines that lilt in threes, then the refrain.
    static let road = StanzaShape(id: "road",
        rule: "Four lines in a lilting triple step (da-da-DUM): four beats, three, four, three. The second and fourth lines rhyme, and the fourth carries the punch. Then the song's refrain line, three or four beats, the same after every stanza.",
        lines: [9...13, 7...10, 9...13, 7...10], refrain: 6...10)
    /// A disaster. Four quick lines in couplets, then the refrain.
    static let tumble = StanzaShape(id: "tumble",
        rule: "Four brisk lines of four beats each in a plain two-step (da-DUM), rhymed in couplets: first with second, third with fourth. The fourth carries the punch. Then the refrain line, three beats, said as much as sung.",
        lines: [7...9, 7...9, 7...9, 7...9], refrain: 5...8)
    /// A lament. Three slow lines, and the refrain is the fourth.
    static let lamp = StanzaShape(id: "lamp",
        rule: "Three slow lines in a plain two-step: four beats, three, four. The refrain is the fourth line of every stanza, three or four beats, and the second line rhymes with it.",
        lines: [7...9, 5...8, 7...9], refrain: 6...8)

    public static let tunes: [Tune] = [
        Tune(id: "road", name: "The Ford Road", mood: .win, shape: road,
             styles: ["folk ballad sung by one young woman", "bright clear untrained voice", "strummed lute", "hand drum on the beat", "tin whistle answering between stanzas",
                      "6/8", "104 BPM", "D major", "a tune you could walk to", "tavern room, close and dry", "no choir", "no orchestra"],
             plan: "{each sung line is two bars; the melody climbs through the first and third lines and comes down on the second and fourth; after every stanza the refrain line rises on the same four-note figure as the main theme and settles on the home note, the lute stopping for its last word}"),
        Tune(id: "tumble", name: "Down the Stair", mood: .disaster, shape: tumble,
             styles: ["comic patter song sung by one young woman", "deadpan", "plucked lute, short dry notes", "tambourine", "2/4", "126 BPM", "G major",
                      "brisk and tidy", "tavern room, close and dry", "no choir", "no orchestra"],
             plan: "{four quick lines, each starting one step lower than the one before, like something going down a staircase; a full bar of silence; then the refrain half spoken on two notes, and one low pluck of the lute after it}"),
        Tune(id: "lamp", name: "The Lamp", mood: .lament, shape: lamp,
             styles: ["slow lament sung by one young woman", "plain and unornamented", "a single lute, one held low note and a few picked ones", "no drum", "4/4", "60 BPM", "D dorian",
                      "still", "a quiet room at night", "no choir", "no orchestra"],
             plan: "{the first stanza unaccompanied; the lute comes in under the second; each line is one long breath; the last line of every stanza falls by steps to the home note and is held; nothing is added for the final stanza}"),
    ]
    public static let tune: [String: Tune] = Dictionary(uniqueKeysWithValues: tunes.map { ($0.id, $0) })

    // MARK: The songs, in the order she writes them

    public static let songs: [Song] = [
        Song(id: "lamps", title: "Light the Lamps", tune: "road", call: .story(.always),
             when: "The first time the guild comes home with a bard in it. Heard in the hall.",
             wants: "For everyone to hum it. It is the guild's song, and she has decided so by herself.",
             setting: "Sung in the hall on the first evening she had anyone to sing it to. She had the tune before she had the guild.",
             verses: [
                ["We went up the hill with the dusk at our heels,",
                 "and the hill had it coming, I've heard;",
                 "there were ten of them, twenty, a number like that,",
                 "and we stood, or a similar word."],
                ["Now the truth of the thing was a walk and a wait",
                 "and a scuffle or two in the rain;",
                 "but a walk and a wait make a very thin song,",
                 "so I've put in a dragon again."],
                ["It's a very good tune and it's easy to hold,",
                 "and I've left you the last line to sing;",
                 "you can hum, you can whistle, or bang on a cup;",
                 "I am not, as you know, a proud thing."],
                ["But the road does go dark between here and the ford,",
                 "and they say that we once kept it lit;",
                 "so of all I have sung you, and all I will sing,",
                 "there is one line that's true. This is it:"],
             ], refrain: "Light the lamps, we are coming home.",
             before: [
                "Sit down, all of you. I had this tune before I had a guild, and it's been waiting. It's about us. Some of it happened.",
                "Somebody is going to say there wasn't a hill. There was a slope.",
                "Now, this next part concerns you.",
                "Last one. You can stop looking at the door.",
             ],
             after: [
                "I wasn't counting. I was composing.",
                "There's a dragon in most of them. You'll get used to it.",
                "That was me on my own. I noticed.",
                "",
             ]),

        Song(id: "lad", title: "The Lad Who Would Not Stay", tune: "lamp", call: .story(.done("jory")),
             when: "After the ferryman has been told his grandson is out of the stockade. Heard in the hall.",
             wants: "An audience. She had the song ready for the rescue and the rescued ran.",
             setting: "Sung in the hall, very slowly, with one hand on her heart.",
             verses: [
                ["We drew the pegs and swung the gate,",
                 "it did not take us long;",
                 "he thanked us once, and took the hill,"],
                ["I had a verse about his chains,",
                 "and one where he was strong;",
                 "he ran through both of them, downhill,"],
                ["I'd tuned. I'd found the note. I'd drawn",
                 "a breath both deep and long.",
                 "He looked at me the way they do,"],
                ["The ferryman has got him home,",
                 "which is where the young belong;",
                 "I saw the old man's face. All right."],
             ], refrain: "and did not stay for the song.", turn: "He need not stay for the song."),

        Song(id: "krag", title: "The Height of Krag", tune: "road", call: .story(.done("warlord")),
             when: "After Edda has been told the warlord is dead. Heard in the hall.",
             wants: "Coin. She is paid by the telling, and the telling grows.",
             setting: "Sung in the hall, and then at the ferry, and then at the grain store.",
             verses: [
                ["There's a hall on the hill where the warlord sat,",
                 "and I'll tell it as true as I can:",
                 "he was eight feet high, with a wolf at his heel,",
                 "and had never been beaten by man."],
                ["Now I went in the front with a song on my lips,",
                 "or as near to the front as was wise;",
                 "and I tell you that orc, from the place where I stood,",
                 "was a good nine feet high to my eyes."],
                ["He was ten at the first blow, eleven the next,",
                 "and by twelve he was starting to tire;",
                 "it is hard on a warlord to carry such height",
                 "when the singer keeps putting him higher."],
                ["Now in truth he was not such a very big orc,",
                 "and in truth it was not a long fight;",
                 "but they pay by the foot for a song in this town,",
                 "so he's growing a foot every night."],
             ], refrain: "And the hill is a quiet hill now."),

        Song(id: "frogs", title: "A Fair Hearing", tune: "road", call: .story(.done("offices")),
             when: "After Sister Ilse has been told what the frogfolk keep. Heard in the hall.",
             wants: "To be the best singer in the valley. She has just heard a choir.",
             setting: "Sung in the hall on the night she came back from the causeways. She was late back.",
             verses: [
                ["In the drowned end of town there's a choir of frogs,",
                 "and they sing at the turn of the tide;",
                 "and I went, as one singer will go to another,",
                 "with an open mind, and my pride."],
                ["Now their tenor comes in like a gate in the wind,",
                 "and their bass has one note, which is low;",
                 "and there isn't a tune you could carry away,",
                 "and I listened three hours, so I know."],
                ["They've no rhymes to speak of, no heroes, no end,",
                 "they go on like the river all night;",
                 "so I gave them a verse of my own, to be kind,",
                 "and they thanked me. They're very polite."],
                ["I will say for the frogs that they all come in,",
                 "which is more than I get from this hall;",
                 "and I'll say that they're flat, and I'll say it again,",
                 "and I went back on Thursday, that's all."],
             ], refrain: "And the water stayed down while they sang."),

        Song(id: "prompt", title: "We Were Prompt", tune: "road", call: .story(.done("seal")),
             when: "After the Regent's seal has been brought to the archive. Heard in the hall.",
             wants: "The last word on how the guild looked crossing the audience floor.",
             setting: "Sung in the hall, standing very straight.",
             verses: [
                ["There are three stones set in the Regent's floor,",
                 "and a hall's length from each to the next,",
                 "and the three must go down in a count of nine,",
                 "which is all that it says in the text."],
                ["Now a lesser guild would have hitched up its mail",
                 "and gone pelting along like a hen;",
                 "we proceeded. We did it with knees very high,",
                 "and we did it again, and again."],
                ["On the fourth time, the door of the vault came ajar,",
                 "and the seal of the Regent was there;",
                 "and whoever was red in the face, it was pride,",
                 "and whoever lay down, it was prayer."],
                ["So if anyone asks how the Lamplighters looked",
                 "when they went through the court of the dead,",
                 "there is one of us only who's paid to recall,",
                 "and you've heard what the one of us said:"],
             ], refrain: "We did not run. We were prompt."),

        // The straight one. It answers "A Fair Hearing", on the lament's tune, which until now has
        // only been used in fun.
        Song(id: "tide", title: "The Turning of the Tide", tune: "lamp", call: .story(.done("voices")),
             when: "After Sister Ilse has gone down to the water. Heard in the hall, the next time the guild comes home.",
             wants: "To be forgiven, and to be let stand in the choir for one tide. She does not ask for anything else.",
             setting: "Sung in the hall, sitting down, without the lute until the second verse. Nobody was asked to come in on the last line.",
             verses: [
                ["We cut a road through the drowned court,",
                 "and I sang us home with pride.",
                 "There were fourteen fewer came to sing"],
                ["They never sang it to be heard.",
                 "They stand there side by side",
                 "and hold the river off the dead"],
                ["A woman swept the shrine-house step,",
                 "and stood the broom aside,",
                 "and went to give her voice to them"],
                ["I told this hall their choir was flat.",
                 "I'd listened, and I lied.",
                 "I'd ask to stand where one is short"],
             ], refrain: "at the turning of the tide.", straight: true),

        Song(id: "backwards", title: "Sung Backwards", tune: "road", call: .story(.done("singing")),
             when: "After Hesk has been brought the fetishes and the shrine is silent. Heard in the hall.",
             wants: "The credit. The shrine went quiet while she was singing at it, and she would like that to be the reason.",
             setting: "Sung in the hall, the right way round.",
             verses: [
                ["Down the tunnels of cinder the goblins have raised",
                 "five idols, and sing to them there;",
                 "and they sing the song backwards, the end to the start,",
                 "which is hard on a singer, and rare."],
                ["Now a song sung that way has the hero come home,",
                 "then set out, then be asked if he'll go;",
                 "and the fallen get up, and the feast is uneaten,",
                 "and the moral comes first, so you know."],
                ["Well, I stood in their shrine and I gave them a verse",
                 "of my own, from the top, at full sound;",
                 "and the idols went quiet, all five, one by one,",
                 "though I grant there were others around."],
                ["And it's quiet down there, and I'd like it set down,",
                 "as a singer, and just for my part,",
                 "that the way to be rid of a song you don't like",
                 "is a better one, sung from the start."],
             ], refrain: "And the last word was mine, and came first."),

        // The first song, sung again at the end of chapter XVII, once for each ending (to-do 105).
        // Where the Elder was asked, everything she used to make up has come true, the last line
        // changes, and the guild sings the old one over her. Where the Elder was struck, she has
        // the true great battle she wanted and it is short; the last line stays, and she sings it alone.
        Song(id: "lit", title: "The Lamps Are Lit", tune: "road", call: .story(.all([.done("opensky"), .flag("end4.asked")])),
             when: "After the open sky, where the Elder was asked and not fought. Heard in the hall, with the way-lamps lit outside.",
             wants: "To be believed, for once. It all happened, and she finds that harder to sing than a dragon.",
             setting: "Sung in the hall with the door open, and a lamp at every step of the ford road.",
             verses: [
                ["We went up the hill with the dusk at our heels,",
                 "and this time the hill was a hill;",
                 "there were fourteen of us, and I counted them twice,",
                 "and we stood. That's the word. We stood still."],
                ["Now the truth of the thing was a walk and a wait",
                 "and a woman who told it them plain;",
                 "and a walk and a wait made the whole of the song,",
                 "so the dragon's come out again."],
                ["And the road that went dark between here and the ford",
                 "has a lamp every step, and they're lit;",
                 "so of all I have sung you, the line that was true",
                 "wants a word or two changed. This is it:"],
             ], refrain: "Light the lamps, we are coming home.", turn: "The lamps are lit, and we are home.",
             before: [
                "You know this one. I've had to change it. Things kept turning out to be so.",
                "",
                "Last verse. I used to say one line of this was true.",
             ],
             after: [
                "I've never had to count before. It's harder than 'a number like that'.",
                "There was one, this time. It didn't need my help.",
                "",
             ], joined: true, again: "lamps"),

        Song(id: "fewer", title: "Light the Lamps, Once More", tune: "road", call: .story(.all([.done("opensky"), .flag("end4.struck")])),
             when: "After the open sky, where the Elder was struck down. Heard in the hall, with every bell in the valley ringing.",
             wants: "More of it. She has wanted a true great fight to sing all her life, and it turns out to be short.",
             setting: "Sung in the hall while the bells ring. The lamp from over the door is down, on a shelf, cleaned.",
             verses: [
                ["We went up the hill with the dusk at our heels,",
                 "and the hill had it coming, I've heard;",
                 "there were fourteen of us, and I counted them twice,",
                 "and we won. It's a very short word."],
                ["Now the truth of the thing was the sky coming down,",
                 "and a blow, and a blow, and a cheer;",
                 "and I've wanted a true one for all of my life,",
                 "and I've got one. It's short. It ends here."],
                ["But the road does go dark between here and the ford,",
                 "and the lamp from our door's on a shelf;",
                 "so the one line that's true I have left as it was,",
                 "and tonight I will sing it myself:"],
             ], refrain: "Light the lamps, we are coming home.",
             before: [
                "They're ringing every bell in the valley, so I'll be brief. You know this one. I've changed less of it than I meant to.",
                "For years I've put a dragon in. You'll have noticed.",
                "Don't join in on the last line. Not tonight. Just hear it.",
             ],
             after: [
                "Three letters. I've held rests longer than that.",
                "I thought there'd be more of it.",
                "",
             ], again: "lamps"),

        Song(id: "considering", title: "It Went Well, Considering", tune: "tumble", call: .trialLost,
             when: "A trial lost without a single kill: one new verse each time. Heard in the hall as they come back in.",
             wants: "The record. A fight is not lost until it has been sung, and she is the one singing.",
             setting: "A verse for a trial lost. Sung in the hall as they come in, before the door is shut.",
             verses: [
                ["The bell was rung, the thing began,",
                 "and all agreed it was a plan:",
                 "to find out what the brute could do.",
                 "It showed us, and it followed through."],
                ["I've sung of battles three days long;",
                 "they make a slow and heavy song.",
                 "So thank you, friends, for one so neat:",
                 "a brisk and punctual defeat."],
                ["\"It's only practice,\" so they say,",
                 "\"and nothing's lost, whichever way.\"",
                 "And nothing was. I checked the floor.",
                 "We left it as it was before."],
                ["I wasn't there; I had a cold.",
                 "I sing the thing as I was told:",
                 "our side stood firm, the way it should,",
                 "then lay as firmly as it stood."],
                ["And here's the moral, for the young:",
                 "a fight's not lost until it's sung;",
                 "and since I'm singing, hear me say",
                 "we won it, in a quiet way."],
                ["Some day they'll ask us how we grew",
                 "so wise in what a foe can do.",
                 "We'll say we learned it at the source:",
                 "lying down, and listening, of course."],
             ], refrain: "It went well, considering.",
             before: [
                "Don't sit down yet. I've had this ready since before you left. That's foresight, not doubt.",
                "Back already. I'd only just tuned.",
                "Nobody speak. I'm told it doesn't count, and I'd like that set down in a song.",
                "I should say, before I start, that I have this one from witnesses.",
                "Gather the young ones. We haven't any? Then the rest of you, look young.",
                "This is the last one I wrote for these occasions. I didn't think I'd need six.",
             ],
             after: [
                "",
                "I do mean it. The long ones are murder on the voice.",
                "Not a mark on it.",
                "The cold is much better. Nobody asked.",
                "Very quiet. I nearly missed it myself.",
                "Six. I counted, this time.",
             ]),

        Song(id: "sang", title: "Nothing for the One Who Sang", tune: "lamp", call: .commission,
             when: "A commission won, unless the piece is the bard's own: one new verse each time. Heard in the hall while the piece is tried on.",
             wants: "Her share. The piece always goes to somebody else.",
             setting: "A verse for a commission won. Sung in the hall, while the piece is being tried on.",
             verses: [
                ["The smiths have made a thing of steel;",
                 "all night the anvil rang.",
                 "It goes to one who stayed at home,"],
                ["We fought for it. I kept the beat.",
                 "I felt the whole hall hang",
                 "upon my verse. They gave out thanks,"],
                ["I do not ask for plate or blade:",
                 "a string that's fit to twang.",
                 "They gave the smith a second shift,"],
                ["They wore it home. It caught the light.",
                 "I own I felt a pang:",
                 "it suits them. Write that down for me,"],
             ], refrain: "and nothing for the one who sang."),

        // The bard's own song (to-do 104): talk and chorus by turns, a verse for each step of her
        // own levels. The talk starts as boasting and is more honest each time; the last verse
        // changes one word of the chorus, and the guild goes on singing the old one.
        Song(id: "her", title: "Where Would We Be Without Her", tune: "road", call: .level([5, 10, 15, 20, 25, 40]),
             when: "The bard's own levels: one new verse at 5, 10, 15, 20, 25 and 40. Heard in the hall.",
             wants: "A song about her, since nobody has written one. And, under that, to be asked to stay.",
             setting: "A verse of her own song. She stops between the singing to explain it, and the hall has the last line.",
             verses: [
                ["There's a sword at the front and a prayer at the back,",
                 "and a song for the deeds of the two;",
                 "so I looked for the one about me in the book,",
                 "and I've written it. This is your cue:"],
                ["Now a wizard sits down when the magic runs out,",
                 "and a healer must stop for a drink;",
                 "but a song costs me nothing, all day and all night,",
                 "and it's worth every penny, I think."],
                ["I know who has debts and I know who has dreams,",
                 "and who's sweet on the smith by the gate;",
                 "and not one of you's asked me a thing about me.",
                 "I have answers prepared. I can wait."],
                ["In the songs I am tall, and I stand at the front,",
                 "and I fall, and I rise, and I'm grand;",
                 "in the fight I'm behind you and keeping the beat,",
                 "with the door, as a rule, close to hand."],
                ["For a song only lasts for as long as it's sung,",
                 "and then it's a room and a chair;",
                 "so I start on the next one before the last ends,",
                 "and I've never yet looked what is there."],
                ["I arrived at this door with a tune and no room,",
                 "and nobody asked me to stay;",
                 "and nobody's asked me to leave, I have found,",
                 "so I've one word to change. If I may:"],
             ], refrain: "Oh, where would we be without her?", turn: "Oh, where would I be without you?",
             before: [
                "This one is new. I went through the book, and everyone's in it but me. I've put that right. You have one line. It comes at the end, and it's about how grateful you are.",
                "I can hold three at once now. Nobody else here does three of anything.",
                "I know where every one of you is from. I know who writes home and who doesn't. Go on, ask me something about me. No? Then I'll sing.",
                "You'll have noticed that in the songs I'm near the front. I'd like to take this up before somebody else does.",
                "Somebody asked why I hum in my sleep. Nobody asked. I'd have liked it if somebody had. The thing about a song is that it's gone a few breaths after you stop. So you see the difficulty.",
                "Last verse. I've changed one word in your line. You needn't. Sing it the old way if you like. I'd take that kindly.",
             ],
             after: [
                "Good. Again tomorrow, and mean it.",
                "I heard somebody not singing. I know all your voices.",
                "Any question at all. Favourite colour.",
                "It's a good door.",
                "", "",
             ], joined: true),
    ]
    public static let song: [String: Song] = Dictionary(uniqueKeysWithValues: songs.map { ($0.id, $0) })

    // MARK: What has been heard

    static func sung(_ s: Song, _ i: Int) -> String { "sung.\(s.id).\(i)" }
    static func owed(_ s: Song, _ i: Int) -> String { "due.\(s.id).\(i)" }

    /// The verses of a song this save has heard.
    public static func heard(_ s: Song, _ log: QuestLog) -> [Int] {
        s.loose ? s.verses.indices.filter { log.has(sung(s, $0)) } : (log.has("sung." + s.id) ? Array(s.verses.indices) : [])
    }
    /// The verses that have been called for and not yet sung.
    /// `bard` is the bard's own level, for the song that grows with it; without it the guild's is used.
    public static func waiting(_ s: Song, _ log: QuestLog, level: Int, bard: Int? = nil) -> [Int] {
        switch s.call {
        case .level(let at):
            // One verse an evening, in order, however far ahead of the song she has got.
            guard let i = s.verses.indices.first(where: { !log.has(sung(s, $0)) }), i < at.count, (bard ?? level) >= at[i] else { return [] }
            return [i]
        case .story(let c): return !log.has("sung." + s.id) && Story.test(c, log, level: level) ? Array(s.verses.indices) : []
        default: return s.verses.indices.filter { log.has(owed(s, $0)) && !log.has(sung(s, $0)) }
        }
    }
    /// Every song with something heard, in the order of the book.
    public static func known(_ log: QuestLog) -> [Song] { songs.filter { !heard($0, log).isEmpty } }

    /// The next song Lark has ready, if any: the earliest in the book, so that a bard who joins late
    /// catches the guild up one evening at a time, and the straight one never comes before the one
    /// it answers.
    public static func due(_ log: QuestLog, level: Int, bard: Int? = nil) -> Song? { songs.first { !waiting($0, log, level: level, bard: bard).isEmpty } }

    /// Something has happened that a loose verse is for: the next one not yet called for is. Only
    /// one waits at a time, so a bad afternoon of trials is one verse and not six.
    public static func owe(_ call: Song.Call, _ log: inout QuestLog) {
        for s in songs where s.loose && same(s.call, call) {
            guard !s.verses.indices.contains(where: { log.has(owed(s, $0)) && !log.has(sung(s, $0)) }) else { continue }
            if let i = s.verses.indices.first(where: { !log.has(owed(s, $0)) }) { log.set(owed(s, i)) }
        }
    }
    static func same(_ a: Song.Call, _ b: Song.Call) -> Bool {
        switch (a, b) { case (.trialLost, .trialLost), (.commission, .commission): return true; default: return false }
    }

    /// Marks what is waiting as sung, and gives the sheet to read: the new verses of a loose song
    /// last, after the ones already known.
    public static func sing(_ s: Song, _ log: inout QuestLog, level: Int, bard: Int? = nil) -> Note {
        for i in waiting(s, log, level: level, bard: bard) { if s.loose { log.set(sung(s, i)) } }
        if !s.loose { log.set("sung." + s.id) }
        return sheet(s, log)
    }

    /// The song as a sheet: the verses heard so far, each with its refrain.
    public static func sheet(_ s: Song, _ log: QuestLog) -> Note { sheet(s, verses: heard(s, log)) }
    public static func sheet(_ s: Song, verses: [Int]) -> Note {
        let inside = s.theTune.shape.id == "lamp"
        let text = verses.map { i -> String in
            var lines = s.verses[i] + [(inside ? "" : "    ") + s.refrain(after: i)]
            if let all = s.over(i) { lines.append("    (The guild, over her) " + all) }
            if !s.said(before: i).isEmpty { lines.insert("(Spoken) " + s.said(before: i), at: 0) }
            if !s.said(after: i).isEmpty { lines.append("(Spoken) " + s.said(after: i)) }
            return lines.joined(separator: "\n")
        }
        return Note(id: "song." + s.id, title: s.title, text: text.joined(separator: "\n\n"), by: text.map { _ in ClassKind.bard.guide.speaker })
    }

    // MARK: Checks

    /// A rough count of the syllables in a line: runs of vowels, less a silent last e.
    public static func syllables(_ line: String) -> Int {
        line.lowercased().split(whereSeparator: { !$0.isLetter && $0 != "'" }).reduce(0) { n, w in
            var w = String(w).replacingOccurrences(of: "'", with: "")
            for (a, b) in [("ue", "u"), ("ia", "i a"), ("io", "i o"), ("iet", "i et"), ("ying", "y ing"), ("eing", "e ing"), ("uing", "u ing")] { w = w.replacingOccurrences(of: a, with: b) }
            var count = 0
            for part in w.split(separator: " ") {
                var p = String(part)
                if p.count > 2, p.hasSuffix("e"), !p.hasSuffix("le"), !"aeiouy".contains(p[p.index(p.endIndex, offsetBy: -2)]) { p.removeLast() }
                if p.count > 3, p.hasSuffix("ed"), !p.hasSuffix("ted"), !p.hasSuffix("ded") { p.removeLast(2) }
                if p.count > 3, p.hasSuffix("es"), !"sxz".contains(p[p.index(p.endIndex, offsetBy: -3)]), !p.hasSuffix("ches"), !p.hasSuffix("shes"), !p.hasSuffix("ges"), !p.hasSuffix("ces") { p.removeLast(2); p += "s" }
                var runs = 0, inRun = false
                for ch in p { let v = "aeiouy".contains(ch); if v && !inRun { runs += 1 }; inRun = v }
                count += max(1, runs)
            }
            return n + count
        }
    }

    /// Songs that break their shape or the guide's hard rules. Empty when all is well.
    public static func problems() -> [String] {
        var bad: [String] = [], ids = Set<String>(), lines = Set<String>()
        let names = ClassKind.allCases.map { $0.guide.name.lowercased() }
        for m in Tune.Mood.allCases where tunes.filter({ $0.mood == m }).count != 1 { bad.append("the mood \(m.rawValue) wants exactly one tune") }
        for t in tunes where !songs.contains(where: { $0.tune == t.id }) { bad.append("no song to the tune \(t.name)") }
        if songs.filter({ $0.straight }).count != 1 { bad.append("there is one straight song, no more and no fewer") }
        for s in songs {
            if !ids.insert(s.id).inserted { bad.append("song twice: \(s.id)") }
            guard let t = tune[s.tune] else { bad.append("\(s.title): no such tune as \(s.tune)"); continue }
            if s.wants.isEmpty || s.when.isEmpty || s.setting.isEmpty { bad.append("\(s.title): wants, when and setting are all needed") }
            if s.verses.isEmpty { bad.append("\(s.title): no verses") }
            if !s.loose && s.verses.count > 4 { bad.append("\(s.title): more than four stanzas") }
            if case .level(let at) = s.call {
                if at.count != s.verses.count { bad.append("\(s.title): \(at.count) levels for \(s.verses.count) verses") }
                if at != at.sorted() || Set(at).count != at.count || (at.last ?? 0) > Character.levelCap { bad.append("\(s.title): the levels must climb and stop by \(Character.levelCap)") }
            }
            for talk in [s.before, s.after] where !talk.isEmpty && talk.count != s.verses.count { bad.append("\(s.title): \(talk.count) asides for \(s.verses.count) verses") }
            if s.loose && !s.grows && s.turn != nil { bad.append("\(s.title): loose verses cannot turn the refrain") }
            if case .story(let c) = s.call { for q in quests(in: c) where Story.quest[q] == nil { bad.append("\(s.title): waits on '\(q)', which is no quest") } }
            if let a = s.again, song[a]?.tune != s.tune || song[a]?.again != nil { bad.append("\(s.title): sings '\(a)' again, which must be a song of its own to the same tune") }
            if s.straight && t.mood != .lament { bad.append("\(s.title): the straight song goes to the lament") }
            for r in [s.refrain] + (s.turn.map { [$0] } ?? []) where !t.shape.refrain.contains(syllables(r)) {
                bad.append("\(s.title): the refrain has \(syllables(r)) syllables, and \(t.name) takes \(t.shape.refrain): \(r)")
            }
            for (n, v) in s.verses.enumerated() {
                if v.count != t.shape.lines.count { bad.append("\(s.title), stanza \(n + 1): \(v.count) lines, and \(t.name) takes \(t.shape.lines.count)"); continue }
                for (line, want) in zip(v, t.shape.lines) {
                    let k = syllables(line)
                    if !want.contains(k) { bad.append("\(s.title), stanza \(n + 1): \(k) syllables where \(t.name) takes \(want): \(line)") }
                    if !lines.insert(line.lowercased()).inserted && s.again == nil { bad.append("line twice: \(line)") }
                }
            }
            for line in s.verses.flatMap({ $0 }) + [s.refrain, s.turn ?? ""] + s.before + s.after {
                if line.contains("!") { bad.append("\(s.title): an exclamation mark: \(line)") }
                let said = line.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
                for n in names where said.contains(n) { bad.append("\(s.title): says the name \(n): \(line)") }
            }
        }
        for c in [Song.Call.trialLost, .commission] where !songs.contains(where: { same($0.call, c) }) { bad.append("nothing is sung for \(c)") }
        return bad + SongPictures.problems()
    }

    static func quests(in c: Cond) -> [String] {
        switch c {
        case .done(let q), .active(let q), .fresh(let q), .ready(let q), .stage(let q, _): return [q]
        case .not(let x): return quests(in: x)
        case .all(let xs), .any(let xs): return xs.flatMap { quests(in: $0) }
        default: return []
        }
    }
}
