# Humor, songs and the proper read of Nguyen (to-dos 55 and 61)

Research done on 3 December 2026 with web searches and the repository as it stood. Nothing here is
built. Each finding says whether it comes from a primary source, from reporting, or is our own
inference. ElevenLabs had no credits left on the day, so nothing about singing was tried by hand.

## 1. Can Lark sing? What ElevenLabs can and cannot do

**No ElevenLabs API takes a speaking voice and makes it sing.** Lark's voice is the stock voice
"Jessica" (`cast.json`). There are three routes, none of them tested by us.

| Route | What it is | Whose voice | Whose tune | Standing |
|---|---|---|---|---|
| A. Eleven Music with lyrics | `POST /v1/music` with a composition plan (what `scripts/music.py` already does for the theme), lyric lines in each chunk | The model's singer, steered only by a description ("young woman, bright folk voice") | The model's | Documented. The singer will drift between songs |
| B. A, then Voice Changer | Split the vocal from the accompaniment (`/v1/music/stem-separation`), convert the vocal to Lark's voice id (`/v1/speech-to-speech/{voice_id}`), lay it back over the lute | Lark's | The model's | Each step is documented; that the conversion keeps the pitch of a sung line is an inference. **This is the test to run first** |
| C. A sung guide, then Voice Changer | Somebody sings the tune roughly into a microphone; convert that to Lark's voice; add a lute bed | Lark's | Ours | The only route that honours a tune we wrote. Same untested step as B |

Also found:

- **`[sings]` in a spoken line** is listed by ElevenLabs as experimental and inconsistent from voice
  to voice. Good for a hummed bar or a half-sung aside inside speech, not for a song.
- **"Vocals"** (a reusable singing voice for Eleven Music, July 2026) and **finetunes** would keep one
  singer across songs, but both are built from uploaded music, and only in the web app; no field
  for them was found that an ordinary API key can use.
- **Sound Effects** (up to 30 seconds, can loop) makes short lute phrases and stings cheaply.
- **Melody** cannot be given to Eleven Music at all, only described. A seed exists for composition
  plans but exact repeats are not promised. A section of a stored song can be made again.

**Cost** (one pool of credits for everything): music about 900 credits a minute (we measured 14 a
second), Voice Changer 1,000 a minute, sound effects 40 a second, stem separation not published.
Ten songs of 45 seconds by route B, with four takes of the music and two of the voice each, come
to roughly 50,000 to 60,000 credits. A first test of one short song by all three routes is about
2,000 to 3,000.

**Licence.** Paid plans allow Eleven Music in a game whose revenue is under $500,000 a year. Lyrics
must be our own.

**In a fight.** A bard's song here is a 3-second cast repeated for the whole fight. A sung line each
time would grate within a minute. A short lute figure for each song (a march, a lullaby, a dirge),
made once with Sound Effects, is the cheap honest version.

Sources: ElevenLabs documentation for music compose, stem separation, finetunes, voice changer,
text-to-speech best practices and sound effects; the pricing pages; the music terms; the blog
posts introducing Vocals and the ElevenMusic tools (all under elevenlabs.io).

## 2. How the songs and the jokes should be written

### What the people who made them said

- **Bluey** (Joe Brumm, interviews): he does not write jokes; he sets up a funny, absurd situation
  and lets the humor come out of it. One situation is meant to please child and parent together,
  for slightly different reasons. No jokes aimed over the child's head on purpose. Play is the
  serious part of the show, and the grown-up grumbles but keeps playing.
- **The Witcher's songs** (lyricist Jenny Klein; composers Sonya Belousova and Giona Ostinelli): the
  famous song exists to answer a story question, why the witcher puts up with the bard: the bard
  earns his place as a publicist. The composers wrote five to seven versions of each song, from
  medieval to modern, and kept the one that stuck in their heads at once. A modern hook on period
  instruments, not authenticity.
- **Comic songs** (arranger Liz Garnett): start from the one incongruity; build the rhyme scheme
  first; put the punch word on the last rhyme with its partner planted earlier; a song with only
  one joke is the usual failure.
- **Broadside ballads** (reporting): printed as words "to the tune of" something everyone knew. One
  tune carried dozens of texts because the stanza shape matched, and a tune gathered a meaning of
  its own (one was known as the hanging tune).
- **Bastion** (Greg Kasavin): the narrator adds what you cannot see, never says what you can; short;
  no winks at the player; no line twice.
- **Dragon Age** (its writers): decide what each companion thinks of every other one before writing
  a word of banter.
- **Fable II's bard and Skyrim's taverns** (reporting): a song about what you just did delights; the
  same few songs again and again are what players remember with a groan.
- **Tchaikovsky** on comedy (interview): he uses humor most where the material is bleakest, because
  it makes it easier to swallow. His robot valet is funny because rigid logic is played straight.

### Kinds of joke that land at two heights (our inference from the Bluey material)

1. An absurd situation played straight: the child laughs at what happens, the adult at the
   commitment to it.
2. An undignified mishap met with a deadpan reply.
3. The weary grown-up's aside: the child hears a grumble, the parent hears themselves.
4. An innocent surface that an adult completes. Never something a child would have to ask about.
5. The rules of a game followed to their conclusion.
6. The small one outwits the big one. The butt is the pompous, the bard or the grown-up, never the
   child and never the earnest.
7. A joke that turns sincere on its last beat.

### Ten rules for this game

1. Write situations, not gags. Play the absurd straight.
2. Every joke should work at two heights.
3. Laugh at the pompous and at Lark, never at the earnest.
4. Every song is Lark wanting something: fame, coin, forgiveness, the last word.
5. A song retells what the guild just did, with spin. The gap between what happened and what she
   sings is the joke.
6. Two or three fixed stanza shapes and one tune for each mood (a win, a disaster, a lament), so a
   new verse fits an old tune and the tune itself becomes the signal.
7. The punch word is the last rhyme; plant its partner early.
8. Four stanzas at most, and one refrain line worth humming.
9. No line twice. Tie each to a particular event, retire it once heard, and prefer silence to a
   repeat.
10. Silence after a death in the story, a loss that matters, or a revelation. Lark's rare straight
    song marks the moments that count.

### Where the game stands

- The fourteen adventurers (Garrick, Thea, Corvane, Wynne, Rowan, Uthek, Sable, Fitch, Bryn, Lark,
  Lucan, Aldous, Emmet, Silas) each speak exactly once, in the class guide. They already have comic
  registers (Aldous blames the plan, Silas dies well, Emmet prefers his elemental). They say
  nothing to each other and nothing about what happens. There is nowhere yet for banter to be heard.
- Lark has one recorded line.
- A fight's result is known in `AppModel` (won, wiped, who levelled, what dropped, the kill count);
  that is the hook for a remark or a verse about it.
- `Voice` plays one line after another and lowers the music while it does. A song is a recording
  like any other to it, but would want the zone music faded out, not just lowered.

## 3. Nguyen, read properly

Read in full: "Value Capture" (2024) and "Games and the Art of Agency" (2019, the paper the book
grew from). Read in his own words: three long interviews. **Still not read:** the book *Games: Agency
as Art* itself, *The Score* (January 2026; known only from interviews about it), "How Twitter
Gamifies Communication", "The Right Way to Play a Game" and "The Seductions of Clarity" (the pages
could not be reached).

### What the first pass got right, and what it got loosely

- **Striving play** is right, with one correction: the striving player tries wholeheartedly to win.
  What differs is why. It is not "not minding whether you win".
- **Value capture** has a precise test with three parts: the values you start with are rich or
  half-formed; the setting offers a simple, explicit version of them; and that version, unmodified,
  comes to dominate how you decide. Looking at a number is not capture. Keeping a measure that you
  chose, watch and can revise is not capture. Choosing it freely does not excuse it.
- **Scores are not the enemy.** In a game the scoring is the designer's main tool: it makes the
  motives the player takes on. The harm is a score fixed to something you cannot put down. He is
  not against measures in general.
- **Difficulty is not the point.** The pleasure is a fit between what you can do and what is asked,
  abilities just barely enough. An easy game can be beautiful in its own way.
- **Agency is the medium, not the message.** A game can be about being hemmed in.
- New to us: **application capture** (you still say you value the people, but day to day the count
  decides). That is Edda exactly, and a better name for her than plain value capture.
- New to us: while playing, the larger purpose has to be out of mind, or the player is watching
  themselves play. Reflection belongs between games.
- New to us: **stupid games**, his name for games that are only fun if you really try to win and
  where failing is the best part (Twister, telephone). Failure is funny only when the trying was
  real.

### What that does to the five proposals in to-do 55

| Proposal | Verdict after the read |
|---|---|
| Name the agency a trial teaches | Keep, and only before or after the fight, in words. Never a meter during it |
| Reward the manner of a win | Keep, but changed. Several kinds of praise that cannot be ranked against each other (nobody fell; done with the fewest spells; won by the one who usually stays home), said in words by somebody in the guild, never a number, never a total, and never paid in gear. "The fastest" was a score and goes |
| Watch the scores that could capture | The commission ranks (stronger gear each rank, without end) are the structure most likely to do it. The player can put the game down, which is his line between a game and a job, so it is not a fault. But give ranks a point at which somebody says "enough", and keep the roll of names as the number that is not a score |
| Make losing worth having | Keep. A loss should be plain to read (one line on why) and cheap to try again. And a trial lost in a ridiculous way is the natural place for a joke |
| An elegant answer for every fight | Keep as a play-test question. "Just barely able" is the tuning target |

### Where 55 and 61 turn out to be one thing

A trial is a stupid game in his sense when losing it costs nothing and the loss is a good story.
The game already makes death free in trials. So the comic verse belongs to the trial lost badly,
and the praise in words belongs to the trial won well, and both are Lark's to give: she is the
guild's publicist and its record of manner, and neither of those is a number.

Sources: [Value Capture](https://doi.org/10.26556/jesp.v27i3.3048);
[Games and the Art of Agency](https://philosophersannual.org/39articles/nguyen-games.pdf);
[APA book spotlight](https://blog.apaonline.org/2023/10/06/recently-published-book-spotlight-games-agency-as-art/);
[Tanner podcast](https://tanner.utah.edu/podcast/scoring-systems-games-value-capture-thi-nguyen-scott-black/);
[99% Invisible, The Score](https://99percentinvisible.org/episode/673-the-score/);
[Brumm on writing for both audiences](https://www.wusf.org/2022-11-29/the-creator-of-bluey-writes-for-both-kids-and-grown-ups);
[how the Witcher song was written](https://gizmodo.com/heres-how-toss-a-coin-to-your-witcher-the-catchiest-so-1842193527);
[its composers](https://awardsfocus.com/?p=3244);
[Garnett on comic songs](https://www.helpingyouharmonise.com/parodies);
[ballad measure](https://ebba.english.ucsb.edu/page/ballad-measure-in-print);
[Kasavin on writing Bastion](https://www.supergiantgames.com/blog/in-depth-writing-bastion);
[Dragon Age party members](https://www.gameinformer.com/b/features/archive/2013/08/23/creating-dragon-age-party-members.aspx);
[Tchaikovsky interview](https://sites.google.com/site/bwgwritersroundtablearchives/interviews/tachaikovsky-adrian).
