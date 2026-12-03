import Foundation

// The remarks (to-do 65), written against docs/writers-guide.md. Before adding one, read the guide:
// twenty words at most and usually under twelve, no exclamation marks, nothing the player just
// watched, nobody called by name (the player can rename them), nobody aware of levels or the game,
// and Thea, Bryn, Emmet and Silas are never the joke. Direction comes first, in brackets, and goes
// to Assets/Voice/acting.txt with the line (`simcheck remarks acting` prints the block).

private typealias E = Remark.Event

private func r(_ e: E, _ who: ClassKind, _ line: String, about: ClassKind? = nil, zone: String? = nil, after: String? = nil) -> Remark {
    Remark(event: e, said: [Remark.Said(who: who, directed: line)], about: about, zone: zone, after: after)
}

private func x(_ e: E, _ said: [(ClassKind, String)], about: ClassKind? = nil, zone: String? = nil, key: String? = nil, after: String? = nil) -> Remark {
    Remark(event: e, said: said.map { Remark.Said(who: $0.0, directed: $0.1) }, about: about, zone: zone, key: key, after: after)
}

extension Remarks {
    public static let all: [Remark] = garrick + thea + corvane + wynne + rowan + uthek + sable + fitch + bryn + lark + lucan + aldous + emmet + silas
        + wins + places + exchanges + threads

    // MARK: One voice

    static let garrick: [Remark] = [
        r(.win, .warrior, "[level] Quiet enough, once it stopped."),
        r(.win, .warrior, "[plain] Nothing got past. That's the whole job."),
        r(.win, .warrior, "[dry] On the gate we'd have called that a Tuesday."),
        r(.win, .warrior, "[plain] I can stand there as long as someone keeps me standing. Someone did."),
        r(.narrow, .warrior, "[low] I held the front. Somebody behind held me. Take either away and that's a different day."),
        r(.narrow, .warrior, "[a long breath] I've had closer. I can't think when."),
        r(.wipe, .warrior, "[low, rueful] Eleven years, and I never once lost the gate."),
        r(.win, .warrior, "[gruff] Eleven years on a gate. You don't go looking. You stand where they come."),
        r(.narrow, .warrior, "[gruff] I'd have stayed to the end. Habit. Somebody ask me next time what staying buys."),
        r(.trialLost, .warrior, "[gruff] Good. I'd rather get it wrong here."),
        r(.level, .warrior, "[grudging] The shield's lighter than it was. I don't trust it."),
        r(.level, .warrior, "[plain] Still learning the job. Don't tell the gate."),
        r(.firstZone, .warrior, "[level] New ground. Same rule: it comes through me first."),
        r(.drop, .warrior, "[dry] Lovely. Somebody who can lift a wand will be pleased."),
        r(.home, .warrior, "[level] Someone's at the hall with their feet up. Good. One of us should."),
        r(.fell, .warrior, "[gruff, embarrassed] I went down. A wall's not meant to."),
        r(.stood, .warrior, "[quiet] They fell behind me. That's the wrong way round."),
        r(.flawless, .warrior, "[plain] Everyone walked out. That's a good shift."),
    ]

    static let thea: [Remark] = [
        r(.win, .paladin, "[earnest] I said I would stand in front. I did check that I had."),
        r(.win, .paladin, "[sincere] It is done, and nobody had to break a promise."),
        r(.win, .paladin, "[steady] I thanked it for a fair fight. It was not listening by then."),
        r(.narrow, .paladin, "[quietly] I nearly used the Lay on Hands. I am still not sure whether that was the time."),
        r(.wipe, .paladin, "[low, plain] I stood in front. It was not enough, and I am sorry."),
        r(.wipe, .paladin, "[low, troubled] I was taught a knight does not leave. I begin to ask who taught me, and what it cost them."),
        r(.win, .paladin, "[earnest] I take no joy in it. I stand in front of people who cannot. That is all it is."),
        r(.trialLost, .paladin, "[sincere] The trial asked what I could not do yet. That seems fair of it."),
        r(.level, .paladin, "[earnest] The oath says to grow in strength. I had thought that part was optional."),
        r(.level, .paladin, "[pleased, plain] The armor fits better. I have not changed it, so it must be me."),
        r(.firstZone, .paladin, "[steady] I have not stood here before. I will stand here the same way."),
        r(.drop, .paladin, "[earnest] It is not for me. I will carry it carefully to whoever it is for."),
        r(.home, .paladin, "[sincere] I told those at the hall we would come back. I like it when that is true."),
        r(.fell, .paladin, "[plain, troubled] I fell with the oath unbroken. I checked."),
        r(.stood, .paladin, "[quietly] Someone fell behind me. I will be asking myself about that."),
        r(.flawless, .paladin, "[warm] Nobody fell. I counted twice, to be sure."),
    ]

    static let corvane: [Remark] = [
        r(.win, .shadowKnight, "[dry] It works. Nobody need say so."),
        r(.win, .shadowKnight, "[low] Chapter nine covers this. Nobody has asked."),
        r(.win, .shadowKnight, "[dark amusement] I still have the Harm Touch. I was saving it."),
        r(.narrow, .shadowKnight, "[flat] I very nearly spent the Harm Touch. Imagine."),
        r(.wipe, .shadowKnight, "[low, rueful] The books do say this happens. In a footnote."),
        r(.trialLost, .shadowKnight, "[dry] A useful failure. I shall write it in the margin."),
        r(.level, .shadowKnight, "[low] A new page turned over. It is a good one."),
        r(.level, .shadowKnight, "[dry] Stronger. The wrong books are thorough, I'll give them that."),
        r(.firstZone, .shadowKnight, "[dry] I've read about this place. The author did not get out either."),
        r(.drop, .shadowKnight, "[flat] Bright, blessed, and no use to me whatever."),
        r(.home, .shadowKnight, "[dry] The hall will be peaceful without me. I'm told it's the skeleton."),
        r(.fell, .shadowKnight, "[flat] I died briefly. I have notes."),
        r(.stood, .shadowKnight, "[low] I held. Someone behind me did not. I mind that more than I let on."),
        r(.flawless, .shadowKnight, "[dry] All of us standing. I'd say something warm if I knew how."),
    ]

    static let wynne: [Remark] = [
        r(.win, .cleric, "[brisk] Everyone home. That's all I ever asked."),
        r(.win, .cleric, "[dry] Ten seconds, I said. I got about six."),
        r(.win, .cleric, "[brisk] Nobody's bleeding on anything. A good day."),
        r(.win, .cleric, "[dry] I had time to pray because something was hitting somebody else. I do notice."),
        r(.narrow, .cleric, "[sharp, then tired] I was out of prayers and down to opinions."),
        r(.wipe, .cleric, "[low, rueful] I couldn't get to everyone. I never can, and I still count."),
        r(.trialLost, .cleric, "[brisk] Lost, and nobody needs mending. My favorite kind."),
        r(.level, .cleric, "[dry] I've a new prayer. I'd rather not need it."),
        r(.level, .cleric, "[brisk] Quicker hands. You'll all find new ways to use them up."),
        r(.firstZone, .cleric, "[brisk] Somewhere new to be hurt in. Watch your feet."),
        r(.drop, .cleric, "[dry] Not for me. I already carry everyone else's."),
        r(.home, .cleric, "[brisk] The ones at the hall can't get hurt. I think of them fondly."),
        r(.fell, .cleric, "[sharp] I went down, and who mends the mender? Nobody. Think about that."),
        r(.stood, .cleric, "[brisk] Up you get. We'll not discuss it."),
        r(.flawless, .cleric, "[suspicious] Nobody died. What did you do."),
    ]

    static let rowan: [Remark] = [
        r(.win, .druid, "[cheerful] I knew where the way out was the whole time. Didn't need it."),
        r(.win, .druid, "[easy] Quieter than the woods now. I'll fix that. I talk."),
        r(.win, .druid, "[friendly] We stayed. I'm as surprised as you are."),
        r(.narrow, .druid, "[a shaky laugh] I'd picked my tree and everything."),
        r(.wipe, .druid, "[rueful, soft] I should have said leave sooner. I was being brave. Never again."),
        r(.trialLost, .druid, "[cheerful] Well. I'd have run from that one, if they let you."),
        r(.level, .druid, "[pleased] The bees came quicker today. They're getting to know me."),
        r(.level, .druid, "[easy] I'm faster now. For staying, obviously."),
        r(.firstZone, .druid, "[cheerful] New place. I've found the way out already, so we can relax."),
        r(.drop, .druid, "[easy] Too heavy for me. I like to travel light, in case."),
        r(.home, .druid, "[fond] I'll tell the others all of it when we're back. Twice, probably."),
        r(.fell, .druid, "[rueful] First time I don't run, and look."),
        r(.stood, .druid, "[quieter] I was still here when they fell. I want that noticed, a little."),
        r(.flawless, .druid, "[cheerful] Nobody down, nobody left. I like us."),
    ]

    static let uthek: [Remark] = [
        r(.win, .shaman, "[slow] My people say: a finished fight needs no advice. ... They give it anyway."),
        r(.win, .shaman, "[deep] It was slow, at the end. That is how you know it was mine."),
        r(.win, .shaman, "[slow] My people say: the last to hurry wins. ... We do not hold many races."),
        r(.narrow, .shaman, "[deep, unhurried] That was hurried. I do not like hurried."),
        r(.wipe, .shaman, "[slow, rueful] My people say: the river also loses, some days. ... It is not much comfort."),
        r(.trialLost, .shaman, "[patient] Good. Now we know how long it takes. Longer."),
        r(.level, .shaman, "[slow] The spirits speak a little clearer. They still interrupt."),
        r(.level, .shaman, "[deep] I am stronger. There was no hurry about it."),
        r(.firstZone, .shaman, "[slow] New ground. I will listen to it first. ... It says go home."),
        r(.drop, .shaman, "[slow] Not mine. My people say: carry only what you can explain."),
        r(.home, .shaman, "[deep] The ones at the hall are resting. My people call that wisdom."),
        r(.fell, .shaman, "[slow] I have now met the spirits in person. They were surprised too."),
        r(.stood, .shaman, "[deep] One of us fell. It was too quick. Nothing good is that quick."),
        r(.flawless, .shaman, "[slow] Nobody fell. My people have no saying for it. It never came up."),
    ]

    static let sable: [Remark] = [
        r(.win, .monk, "[flat] Done."),
        r(.win, .monk, "[even] Fists. They work."),
        r(.win, .monk, "[flat] One at a time. As I said."),
        r(.narrow, .monk, "[flat] Close."),
        r(.wipe, .monk, "[flat, quiet] That time I was not pretending."),
        r(.wipe, .monk, "[flat] Good. Nothing teaches faster. I have been taught a great deal."),
        r(.trialLost, .monk, "[even] Again, then."),
        r(.level, .monk, "[flat] Stronger. A little."),
        r(.level, .monk, "[even] The floor is getting softer. Or I am getting harder."),
        r(.firstZone, .monk, "[flat] New floor. I've lain on worse."),
        r(.drop, .monk, "[flat] No pockets."),
        r(.home, .monk, "[even] Quiet at the hall. I'd know."),
        r(.fell, .monk, "[flat] That one was real. For the record."),
        r(.stood, .monk, "[flat] I lie down on purpose. They should learn."),
        r(.flawless, .monk, "[even] Nobody down. Not even me."),
    ]

    static let fitch: [Remark] = [
        r(.win, .rogue, "[grinning] I counted three ways out. Used none. I'm as shocked as anyone."),
        r(.win, .rogue, "[confiding] I stabbed it in the back. It's the only side I'm any good with."),
        r(.win, .rogue, "[cheerful] All done, and I've only pocketed the one thing. Two things."),
        r(.narrow, .rogue, "[quick, low] I had one foot out the door. The other one's sentimental."),
        r(.wipe, .rogue, "[rueful] Should've legged it. I'm getting loyal. It's a worry."),
        r(.trialLost, .rogue, "[cheerful] Lost fair and square. I knew fair was a mistake."),
        r(.level, .rogue, "[grinning] Quieter feet today. Count your buckles."),
        r(.level, .rogue, "[pleased] I'm getting better at this, which ought to alarm someone."),
        r(.firstZone, .rogue, "[appraising] New place. Nothing nailed down that I can see. Lovely."),
        r(.drop, .rogue, "[wistful] Can't use it. Could sell it. I'm told that's not the idea."),
        r(.home, .rogue, "[grinning] Someone's minding the hall. I've left them nothing worth finding."),
        r(.fell, .rogue, "[rueful] Dead, with my pockets full. That's just waste."),
        r(.stood, .rogue, "[quieter] Somebody dropped and I didn't run. Don't spread that about."),
        r(.flawless, .rogue, "[cheerful] Everybody up, and everything still in their pockets. Mostly."),
    ]

    static let bryn: [Remark] = [
        r(.win, .ranger, "[mild] I moved us a little to the left, back there. It seemed better."),
        r(.win, .ranger, "[modest] I was some use, I think."),
        r(.win, .ranger, "[plain] The tracks said there'd be more. I'm glad they were wrong."),
        r(.narrow, .ranger, "[quiet] I had two arrows left. I didn't like to say."),
        r(.wipe, .ranger, "[low] I saw it going wrong. I should have said so louder."),
        r(.wipe, .ranger, "[mild] Well. We know something now that we didn't this morning. That's worth the walk back."),
        r(.trialLost, .ranger, "[plain] I wasn't good enough at that yet. I will be."),
        r(.level, .ranger, "[modest] The bow draws easier. It might be the weather."),
        r(.level, .ranger, "[mild] A bit better at all of it. Still not the best at any."),
        r(.firstZone, .ranger, "[clear] Different birds here. They went quiet before we did."),
        r(.drop, .ranger, "[mild] Not for me. I know who'd want it, though."),
        r(.home, .ranger, "[plain] I left the hall's kettle full. Someone will be glad of it."),
        r(.fell, .ranger, "[mild, rueful] I was watching the wrong one. I know which, now."),
        r(.stood, .ranger, "[quiet] I saw where they fell. I'll stand there next time."),
        r(.flawless, .ranger, "[modest] Nobody hurt. I don't think that was me, particularly."),
    ]

    static let lark: [Remark] = [
        r(.win, .bard, "[bright] In the song there are twice as many, and I'm taller."),
        r(.win, .bard, "[delighted] That's a verse. I'll leave out the middle bit."),
        r(.win, .bard, "[quick] I'd call that a triumph. I'd call most things a triumph."),
        r(.narrow, .bard, "[breathless, bright] Nearly a tragedy. They pay better, but you can't spend it."),
        r(.wipe, .bard, "[small, rueful] I'm not putting this one in."),
        r(.trialLost, .bard, "[bright] A noble defeat. Give me a day and it'll be a victory."),
        r(.level, .bard, "[pleased] I can hold a note longer now. You'll all be told."),
        r(.level, .bard, "[bright] A fourth song at once. Nobody asked, and yet."),
        r(.firstZone, .bard, "[delighted] New place. Nothing rhymes with it yet. Leave that with me."),
        r(.drop, .bard, "[mock rueful] Can't wear it. Could rhyme it. Barely."),
        r(.home, .bard, "[bright] They'll want to hear it at the hall. I've already improved it."),
        r(.fell, .bard, "[bright, then not] In the song I die beautifully. In the song."),
        r(.stood, .bard, "[quick] Somebody fell. In the song they trip heroically."),
        r(.flawless, .bard, "[bright] Nobody fell, which is poor material, frankly."),
    ]

    static let lucan: [Remark] = [
        r(.win, .enchanter, "[pleasant] They stood very nicely until asked not to."),
        r(.win, .enchanter, "[smooth] All quite orderly. I confess I'd hoped for one small surprise."),
        r(.win, .enchanter, "[courteous] My thanks to everyone who did not hit the sleeping ones."),
        r(.narrow, .enchanter, "[pleasant] How interesting that was. Let us not do it again."),
        r(.wipe, .enchanter, "[rueful, still polite] I do apologize. I believe that one was mine."),
        r(.trialLost, .enchanter, "[pleasant] Defeated, and so politely arranged. One almost wants to tip."),
        r(.level, .enchanter, "[smooth] They sleep a little deeper now. So should we all."),
        r(.level, .enchanter, "[pleasant] A new trick. I shan't say which. It's more interesting."),
        r(.firstZone, .enchanter, "[courteous] A new place, full of minds I haven't met."),
        r(.drop, .enchanter, "[pleasant] Not mine, alas. It would suit somebody sturdier."),
        r(.home, .enchanter, "[smooth] Those at the hall missed something interesting. I shall be vague about it."),
        r(.fell, .enchanter, "[pleasant] I was dead for a moment. Everyone was very good about it."),
        r(.stood, .enchanter, "[courteous] One of us fell. I had rather hoped it would be one of them."),
        r(.flawless, .enchanter, "[smooth] Nobody down. I find I don't miss the excitement."),
    ]

    static let aldous: [Remark] = [
        r(.win, .wizard, "[grand] A flawless plan. Mine, I assume."),
        r(.win, .wizard, "[precise] It exploded. Things do, around me. You are welcome."),
        r(.win, .wizard, "[grand] I should like it noted who did most of that."),
        r(.narrow, .wizard, "[withering] That was nearly a disaster. I trust someone has learned from it."),
        r(.wipe, .wizard, "[withering] I shall want to see whoever drew the monsters up in a line."),
        r(.trialLost, .wizard, "[grand, stiff] The trial is poorly designed. I shall be writing to someone."),
        r(.level, .wizard, "[grand] I have improved. I had not thought there was room."),
        r(.level, .wizard, "[precise] A larger explosion is now available. Plan accordingly."),
        r(.firstZone, .wizard, "[grand] A new region. It will have heard of me."),
        r(.drop, .wizard, "[dismissive] Ironmongery. Give it to whoever stands in front."),
        r(.home, .wizard, "[grand] Those left at the hall will ask how I did. Tell them."),
        r(.fell, .wizard, "[stiff] I was not dead. I was reconsidering the plan."),
        r(.stood, .wizard, "[withering] Someone fell over. That was not in the plan."),
        r(.flawless, .wizard, "[grand] Nobody fell. I arranged that."),
    ]

    static let emmet: [Remark] = [
        r(.win, .magician, "[earnest] He says he's not tired."),
        r(.win, .magician, "[proud] He did half of that. He says more than half."),
        r(.win, .magician, "[delighted] He's never seen one of those before. He liked it."),
        r(.narrow, .magician, "[fast, shaky] He stood in front of me the whole time. He didn't have to."),
        r(.wipe, .magician, "[small] He went first. He always goes first. I hate that part."),
        r(.trialLost, .magician, "[earnest] We'll get it next time. He's already thinking about it."),
        r(.level, .magician, "[delighted] He's bigger. I think he's bigger. He won't say."),
        r(.level, .magician, "[proud] I learned a new one, and he clapped. Sort of."),
        r(.firstZone, .magician, "[eager] He's never been here. I'm showing him everything."),
        r(.drop, .magician, "[earnest] It's not for me. I asked if he wanted it. He hasn't got hands."),
        r(.home, .magician, "[eager] I'll tell them at the hall what he did. All of it."),
        r(.fell, .magician, "[earnest] I fell over and he just stood by me. That's loyal."),
        r(.stood, .magician, "[earnest] Somebody fell, and he looked really sorry. I could tell."),
        r(.flawless, .magician, "[delighted] Everyone's fine, and he's fine. I checked him first."),
    ]

    static let silas: [Remark] = [
        r(.win, .necromancer, "[gently] It was very brave, at the end. I told it so."),
        r(.win, .necromancer, "[soft] No hurry. There never was. And there it is."),
        r(.win, .necromancer, "[mildly] It will make a lovely skeleton. I only mention it."),
        r(.narrow, .necromancer, "[gently] I very nearly met it properly. Another time."),
        r(.wipe, .necromancer, "[soft, rueful] I'm so sorry. I'm usually the only one."),
        r(.trialLost, .necromancer, "[mildly] Never mind. Nothing here stays dead. It's rather wasteful."),
        r(.level, .necromancer, "[gently pleased] I'm told I look less well. It means I'm improving."),
        r(.level, .necromancer, "[soft] The skeleton stands a little straighter. One notices these things."),
        r(.firstZone, .necromancer, "[gently] What a lot of old bones under here. I do feel welcome."),
        r(.drop, .necromancer, "[mildly] Not for me, thank you. It's rather cheerful."),
        r(.home, .necromancer, "[soft] It was kind of you to bring me. I'd have understood."),
        r(.fell, .necromancer, "[pleased, soft] I died for real. Do you know, it's quite different."),
        r(.stood, .necromancer, "[gently] I'll sit with whoever fell until they're up. I'm good company for it."),
        r(.flawless, .necromancer, "[soft] Everyone alive. How nice. I'll put the kettle on instead."),
    ]

    // A plain win is what happens most, so each of them has more to say about one.
    static let wins: [Remark] = [
        r(.win, .warrior, "[dry] I'll take that over a market day."),
        r(.win, .warrior, "[level] My feet hurt. That's how I know it went well."),
        r(.win, .warrior, "[plain] No report to write. Best part of the job."),
        r(.win, .paladin, "[earnest] I kept my word and my footing. In that order."),
        r(.win, .paladin, "[sincere] It fought honestly. I will say so if anyone asks."),
        r(.win, .paladin, "[plain] I was told to hold. Nobody has told me to stop."),
        r(.win, .shadowKnight, "[dry] Unblessed, and it worked anyway. Awkward for everyone."),
        r(.win, .shadowKnight, "[low] There is a diagram of that somewhere. Mine was neater."),
        r(.win, .shadowKnight, "[flat] I enjoyed that. Don't look at me."),
        r(.win, .cleric, "[brisk] All accounted for. I do like a round number."),
        r(.win, .cleric, "[dry] Nobody thanked me. Good. It means nobody needed to."),
        r(.win, .cleric, "[weary] I'd sit down, but someone would take it as a sign."),
        r(.win, .druid, "[cheerful] Didn't even look at the door. Well. Once."),
        r(.win, .druid, "[easy] The wood would have handled that slower. And wetter."),
        r(.win, .druid, "[friendly] I'll tell someone about that, as soon as I've stopped to breathe."),
        r(.win, .shaman, "[slow] My people say: the patient hunter eats last. ... It is not one of our better sayings."),
        r(.win, .shaman, "[deep] It hit half as often. Then not at all. That is the order I like."),
        r(.win, .shaman, "[slow] The spirits watched. ... They have notes. They always have notes."),
        r(.win, .monk, "[flat] Fine."),
        r(.win, .monk, "[even] It hit the floor. I know that floor."),
        r(.win, .monk, "[flat] Quiet now. Better."),
        r(.win, .rogue, "[grinning] Never fight fair. I didn't, and look how well it went."),
        r(.win, .rogue, "[confiding] It never saw me. Nobody does. It's almost hurtful."),
        r(.win, .rogue, "[cheerful] I've checked its pockets. Monsters carry very little. Shocking, really."),
        r(.win, .ranger, "[mild] It favored its left side. I only noticed toward the end."),
        r(.win, .ranger, "[plain] The wind was behind us. That helped more than I did."),
        r(.win, .ranger, "[modest] One of the arrows was good. I'll go and find it."),
        r(.win, .bard, "[bright] I'm calling that one The Ballad of Whatever That Was."),
        r(.win, .bard, "[quick] It died in the second verse. Most do. I pace myself."),
        r(.win, .bard, "[delighted] Somebody remember that for me. Exactly as I'll tell it."),
        r(.win, .enchanter, "[pleasant] It had a very tidy mind. I was sorry to leave it."),
        r(.win, .enchanter, "[smooth] Nothing woke that wasn't meant to. One is almost disappointed."),
        r(.win, .enchanter, "[courteous] A pleasure. Not for them, I grant."),
        r(.win, .wizard, "[grand] Adequate. I refer to everyone else."),
        r(.win, .wizard, "[precise] Note the scorch marks. That is what correct looks like."),
        r(.win, .wizard, "[grand] I held back, naturally. One has to leave them a building."),
        r(.win, .magician, "[proud] He wasn't scared at all. I was, a bit. He doesn't mind."),
        r(.win, .magician, "[earnest] He wants to do another one. I said we'd ask."),
        r(.win, .magician, "[delighted] I told him well done. You can too. He likes it."),
        r(.win, .necromancer, "[gently] There. All quiet. I do love it when they settle."),
        r(.win, .necromancer, "[soft] I asked it to wait a moment, and it did. Forever, as it turned out."),
        r(.win, .necromancer, "[mildly] I've thanked the skeleton. He never says, but I think he's pleased."),
    ]

    // MARK: Places

    // Nothing for Trainer's Hill (tusk2), the Halls of the Restless (mire3) or the Open Sky: see
    // "Where humor does not go".
    static let places: [Remark] = [
        r(.firstZone, .warrior, "[level] Orcs keep a poor gate. I could give them notes.", zone: "tusk1"),
        r(.firstZone, .rogue, "[appraising] Orcs lock everything. It's flattering, really.", zone: "tusk1"),
        r(.firstZone, .monk, "[flat] One at a time. They don't know that game.", zone: "tusk1"),
        r(.win, .wizard, "[approving] His banners were hung correctly. A pity about the rest of him.", zone: "tusk3"),
        r(.win, .bard, "[bright] A warlord. Two syllables, and it rhymes with nothing. He did it on purpose.", zone: "tusk3"),
        r(.firstZone, .druid, "[cheerful] Wet to the knee already. Hard to run in. I've checked.", zone: "mire1"),
        r(.firstZone, .necromancer, "[gently] A whole city under the water. They must be so glad of visitors.", zone: "mire1"),
        r(.firstZone, .paladin, "[earnest] I bowed to the frog on the throne. It seemed the correct thing.", zone: "mire2"),
        r(.win, .bard, "[bright] A court of frogs. They kept time better than most audiences.", zone: "mire2"),
        r(.firstZone, .ranger, "[clear] These wolves are thin. Something took the deer before they could.", zone: "reach1"),
        r(.firstZone, .shaman, "[slow] An old wood. It does not hurry either. We will get on.", zone: "reach1"),
        r(.firstZone, .magician, "[eager] It's all fire down here. He thinks it's lovely. He says it's like home.", zone: "ember1"),
    ]

    // MARK: Two voices

    // Written from the two cells where a pair meets in the guide's table. Nobody is named: they
    // call one another by trade.
    static let exchanges: [Remark] = [
        // Barry's marks on the list (to-do 72): standing up for ourselves, a loss as a step back that
        // teaches, nobody being one word, and bravery that asks what it buys.
        x(.win, [(.rogue, "[idle] Was that a bad one, d'you reckon?"),
                 (.shaman, "[slow] It was in our way, and we were in its way. ... Bad is a short word.")]),
        x(.fell, [(.warrior, "[low] That set us back."), (.cleric, "[dry] A step. And we know why, which we didn't this morning.")]),
        x(.narrow, [(.druid, "[soft] I nearly said run."), (.warrior, "[gruff] Say it. I'd sooner be called off than buried brave.")]),
        // Parts of a whole (to-do 72): the one in front and the one behind owe each other, said both ways.
        x(.win, [(.cleric, "[brisk] You took the lot again."), (.warrior, "[plain] You put it back again."),
                 (.cleric, "[dry] Then we're square. We're always square.")]),
        x(.narrow, [(.warrior, "[a breath] I'd have gone down twice."),
                    (.cleric, "[sharp] Three times. And I'd have gone down once, which is all it takes."),
                    (.warrior, "[level] Not while I'm in front.")]),
        x(.fell, [(.cleric, "[sharp, then plain] Something got round you."), (.warrior, "[low] It did. That one's mine."),
                  (.cleric, "[grudging] And the forty before it weren't. I know.")]),
        x(.win, [(.druid, "[cheerful] I only had to mend one of us. You do make it simple."),
                 (.warrior, "[dry] I get hit so you can count to one.")]),
        x(.win, [(.paladin, "[earnest] I could not have stood without your mending."),
                 (.shaman, "[slow] I could not have mended without your standing. ... It is one job. Two people.")]),
        x(.win, [(.shadowKnight, "[dry] You kept me alive, sister. The books advise against owing."),
                 (.cleric, "[brisk] Then don't owe. Stand in front tomorrow. That's the whole of the bill.")]),
        x(.win, [(.rogue, "[grinning] I counted four ways out of there. [quieter] Didn't need one. You're good at that."),
                 (.warrior, "[dry] Thanks. I'll still count my buckles.")]),
        x(.flawless, [(.cleric, "[brisk] A short list today."), (.warrior, "[plain] I stood where I was put."),
                      (.cleric, "[under her breath] Yes. You did.")]),
        x(.win, [(.paladin, "[earnest] You stole nothing today, thief. I am proud of you."),
                 (.rogue, "[fondly] Nothing you'd miss, sister.")]),
        x(.stood, [(.cleric, "[brisk] You're mended, lad. [grudging] And your friend's fine too. I looked."),
                   (.magician, "[delighted] She looked.")], about: .magician),
        x(.fell, [(.necromancer, "[apologetic] I'm so sorry, sister. That one I didn't mean."),
                  (.cleric, "[sharp] The others you did. I've a list.")]),
        x(.win, [(.druid, "[cheerful] I like you, you know. I've decided."),
                 (.necromancer, "[soft, after a pause] In front of people. Thank you.")], key: "silas.liked"),
        x(.win, [(.enchanter, "[courteous] Tea on Thursday, as usual?"),
                 (.necromancer, "[gently] I'll bring the good cups. Nobody has died in them.")], key: "silas.tea"),
        x(.narrow, [(.paladin, "[earnest] I prayed for you again today."),
                    (.necromancer, "[soft] I know. I've kept the last one.")]),
        x(.win, [(.cleric, "[sharp] If you're going to lie there, lie where I can see you."),
                 (.monk, "[flat] You stepped on my hand."), (.cleric, "[brisk] I did.")]),
        x(.win, [(.paladin, "[earnest] I said the words over you again. I am sorry."),
                 (.monk, "[flat] It's a nice prayer.")]),
        x(.win, [(.bard, "[bright] The song about you has a ninth verse now."),
                 (.monk, "[flat] I know. I was lying there for all of it.")]),
        x(.win, [(.rogue, "[puzzled] Where do you keep things?"), (.monk, "[flat] I don't.")]),
        x(.win, [(.shaman, "[slow] Good waiting, today."), (.monk, "[flat] Yes."), (.shaman, "[content] ... Good.")]),
        x(.win, [(.bard, "[bright] A fifth song about you. This one has the gate in."),
                 (.warrior, "[level] Which way does it open?"), (.bard, "[quick] ... Majestically.")]),
        x(.win, [(.shadowKnight, "[dry] I've a book you might borrow, sister."),
                 (.paladin, "[earnest] I still have the last one. I am guarding it.")]),
        x(.win, [(.shaman, "[slow] My people say: the oak does not apologize."),
                 (.paladin, "[earnest] May I write that down?"),
                 (.shaman, "[slow] ... I would rather you did not check it.")]),
        x(.win, [(.druid, "[cheerful] In my wood we say: never run from a small bear."),
                 (.shaman, "[slow] And from a large one?"), (.druid, "[easy] Oh, we run from those.")]),
        x(.win, [(.bard, "[bright] In the new verse you defeat it alone, wizard."),
                 (.wizard, "[grand] At last, some accuracy.")]),
        x(.win, [(.bard, "[bright] Your saying about the patient hunter is in my chorus now."),
                 (.shaman, "[slow] ... I made that one up."), (.bard, "[delighted] Even better.")]),
        x(.win, [(.bard, "[sly] You were humming my hymn, sister."),
                 (.cleric, "[sharp] I was clearing my throat.")]),
        x(.narrow, [(.druid, "[confiding] Don't put this in a song, but I nearly ran."),
                    (.bard, "[bright] Too late. It scans.")]),
        x(.win, [(.enchanter, "[pleasant] Thank you for waking them, wizard. So bracing."),
                 (.wizard, "[grand] You are welcome.")]),
        x(.win, [(.rogue, "[casual] Cards, later?"),
                 (.enchanter, "[pleasant] Of course. Bring your own this time. I know mine.")]),
        x(.win, [(.enchanter, "[courteous] Your animals dislike me, ranger."),
                 (.ranger, "[plain] They do. I go by it."), (.enchanter, "[pleasant] Very sound.")]),
        x(.win, [(.enchanter, "[wistful] Yours never turns on you, does he?"),
                 (.magician, "[earnest] Why would he?"), (.enchanter, "[pleasant] Why indeed.")]),
        x(.win, [(.shadowKnight, "[dry] Mine doesn't talk either, lad."),
                 (.magician, "[earnest] Oh, he talks. You have to wait.")]),
        x(.win, [(.druid, "[curious] What does he eat, your big fellow?"),
                 (.magician, "[earnest] He says rocks. I think he's joking.")]),
        x(.win, [(.druid, "[warm] Thank you for getting us out that time, wizard. That was kind."),
                 (.wizard, "[appalled] It was a rebuke.")]),
        x(.stood, [(.druid, "[careful] I stayed, sister. The whole time."),
                   (.paladin, "[warm] I saw. I am glad of you.")]),
        x(.win, [(.rogue, "[grinning] Saw you eyeing the door, druid."), (.druid, "[cheerful] Saw you holding it.")]),
        x(.win, [(.wizard, "[grand] An adequate obstacle, warrior. Correctly placed."),
                 (.warrior, "[level] I've stood in front of louder.")]),
        x(.win, [(.ranger, "[mild] Left boot, thief."), (.rogue, "[after a pause] ... I'll put it back.")]),
        x(.win, [(.ranger, "[plain] The deer didn't mind you today. I watched."),
                 (.necromancer, "[very quietly] ... Thank you.")]),
        x(.flawless, [(.warrior, "[gruff] There's a place on the gate, ranger, if this falls through."),
                      (.ranger, "[modest] I'd only be some use.")]),
        x(.win, [(.paladin, "[sincere] You said you were the greatest alive. I have told people."),
                 (.wizard, "[uneasy] ... What do you want?")]),
        x(.narrow, [(.cleric, "[sharp] Ten seconds, wizard. You gave me four."),
                    (.wizard, "[grand] I was busy being effective.")]),
        x(.win, [(.enchanter, "[pleasant] My apologies in advance, sister."), (.cleric, "[sharp] In advance of what?"),
                 (.enchanter, "[smooth] One never knows. That's the charm of it.")]),
        x(.win, [(.bard, "[bright] What rhymes with Harm Touch?"), (.shadowKnight, "[flat] Nothing. We have discussed this.")]),
        x(.win, [(.necromancer, "[warm] It's nice to have a colleague along."),
                 (.shadowKnight, "[stiff] We agreed you wouldn't use that word.")]),
        x(.win, [(.magician, "[delighted] He caught you at his pocket again. He thinks it's a game."),
                 (.rogue, "[baffled] He hasn't got pockets. That's what makes it practice.")]),
        x(.win, [(.paladin, "[earnest] And how is he today?"),
                 (.magician, "[beaming] She asked. He's very well. He says thank you.")], key: "elemental.thea"),
        x(.win, [(.shaman, "[slow] He is an old spirit. Let him rest sometimes."),
                 (.magician, "[earnest] Sundays. I promise.")]),
        x(.win, [(.bard, "[bright] I gave him a verse, you know."), (.magician, "[thick] I know all of it.")]),
        x(.stood, [(.cleric, "[brisk] Still in the room, druid. Well done."), (.druid, "[meekly] Yes, sister.")]),
        x(.win, [(.warrior, "[gruff] You can sit down now, paladin."), (.paladin, "[earnest] Thank you. I am fine standing.")]),
        x(.win, [(.necromancer, "[gently] You'd stand between me and a crowd, I think."),
                 (.warrior, "[after a pause, plain] I would.")]),
        x(.win, [(.wizard, "[withering] Asleep again, I see."), (.monk, "[flat] You woke the rest.")]),
        x(.win, [(.wizard, "[dismissive] A dabbler with a sword."), (.shadowKnight, "[dry] All thunder. No footnotes.")]),
        x(.win, [(.paladin, "[gently] Might you pray a little less briskly, sister?"), (.cleric, "[brisk] No.")]),
        x(.win, [(.magician, "[eager] He likes you, gatekeeper. He says you stand properly."),
                 (.warrior, "[level, to the elemental] Sir.")], key: "elemental.garrick"),
        x(.win, [(.necromancer, "[soft] We nodded, earlier. I counted it."), (.shaman, "[slow] ... So did I.")], key: "silas.nod"),
    ]

    // MARK: Threads

    // Runs that pay off over a play-through ("Threads worth pulling" in the guide). A later line
    // waits for the one before it.
    static let threads: [Remark] = [
        // Wynne's count.
        x(.stood, [(.cleric, "[brisk] That's nine, thief. I'm keeping count."),
                   (.rogue, "[grinning] One more and I've a matching set.")], about: .rogue, key: "count.nine"),
        x(.stood, [(.cleric, "[flat] Ten."), (.rogue, "[quiet, delighted] Double figures."),
                   (.cleric, "[brisk] Don't make it eleven.")], about: .rogue, after: "count.nine"),
        // Uthek's charm.
        x(.win, [(.shaman, "[slow, mild] You have something of mine, small one."),
                 (.rogue, "[uneasy] I know. Why haven't you done anything?"), (.shaman, "[patient] ... I am doing it.")], key: "charm.kept"),
        x(.win, [(.rogue, "[cracking] Here. Take it back. I haven't slept."),
                 (.shaman, "[slow] ... It was only a stone.")], after: "charm.kept"),
        // Corvane wants to be asked.
        x(.win, [(.druid, "[friendly] Go on, then. What was in the books?"), (.shadowKnight, "[dry] You asked that yesterday."),
                 (.druid, "[cheerful] I like hearing you be asked.")], key: "books.rowan"),
        x(.win, [(.warrior, "[gruff] These books of yours. What's in them?"),
                 (.shadowKnight, "[after a pause, careful] ... How long have you got?"),
                 (.warrior, "[plain] It's a long walk back.")], key: "books.garrick"),
        // Nothing rhymes with modest.
        x(.win, [(.bard, "[frowning] Modest. Oddest. Goddess. ... No."), (.ranger, "[mild] You could just not."),
                 (.bard, "[bright] Unthinkable.")], key: "modest.one"),
        x(.win, [(.bard, "[slowly] I've changed the word. You're quiet now. Quiet rhymes."),
                 (.ranger, "[relieved] Thank you.")], after: "modest.one"),
        // The elemental's standing: Aldous is last.
        x(.win, [(.magician, "[hopeful] Did you see what he did, master wizard?"), (.wizard, "[stiff] It was ... sturdy."),
                 (.magician, "[delighted] He heard that.")], after: "elemental.garrick"),
        // Silas is invited.
        x(.flawless, [(.warrior, "[gruff] There's a seat by the fire at the hall. Nobody's using it."),
                      (.necromancer, "[very quietly] I'd like that.")], after: "silas.tea"),
        // Aldous's plan: once, late, it is his, it works, and Bryn leaves it alone.
        x(.win, [(.wizard, "[grand] A flawless plan."), (.ranger, "[mild] It was. I changed two things.")], key: "plan.changed"),
        x(.flawless, [(.wizard, "[grand, then unsure] That one was my plan."), (.ranger, "[plain] It was. I didn't touch it."),
                      (.wizard, "[small] ... Oh.")], after: "plan.changed"),
    ]
}
