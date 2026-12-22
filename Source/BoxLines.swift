// Box office: every spoken line in the job, and what's written on the props.
// BOX-SCENES.md says when each one plays.
// "print" is a row on a page, not a voice. There are no tokens to fill in.
// "/front" means Jo went in by the gate, and "/back" means the arch.
// "loud" is the ending where Jo reads out 118. "quiet" is the one with the docket.
// The new voices are senga and rafferty. The police are the three from Small change.
// 118 is said "a hundred and eighteen". Senga reads the digits once, in "docket".

enum BoxLines {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - CORE

        // MARK: Meeting Senga

        "ring": [
            ("nel", "Jo, there’s a band in Glasgow going out live tonight. Platers’ Hall, on the Clyde."),
            ("jo", "What do they need?"),
            ("nel", "A box office. I made them say it twice."),
        ],
        "near": [
            ("senga", "Don’t mind the noise. That’s us without a drummer."),
        ],
        "offer": [
            ("senga", "Somebody’s driven off with my box office. It’s a taxi. I see the problem now."),
        ],
        "offer/a": [
            ("jo", "Who’d want a box office?"),
            ("senga", "The promoter. We owe him last week’s door money, so he’s taken the door. Ask me what was in it."),
        ],
        "offer/b": [
            ("jo", "What was in it?"),
            ("senga", "No money. That went last week. A back seat and a raffle nobody’s ever won. Ask me who’s got it."),
        ],
        "terms": [
            ("senga", "Mrs Rafferty, my drummer, sits on the cab’s back seat to play. She’ll not use a stool."),
            ("jo", "And if she doesn’t play?"),
            ("senga", "Then there’s no gig, and we lose the hall. It’s in the lease, in capitals."),
            ("senga", "The cab’s red, with ‘Tickets’ on the roof."),
        ],

        // MARK: The drive out

        "out/what": [
            ("jo", "Go on, then. What was in it?"),
            ("senga", "A back seat and a raffle book. Two years of raffles and nobody’s ever won."),
            ("jo", "What’s the prize?"),
            ("senga", "She’ll not say."),
        ],
        "out/who": [
            ("jo", "Go on, then. Who’s got it?"),
            ("senga", "The promoter. We owe him last week’s door money, so he’s taken the door."),
            ("jo", "Is he allowed?"),
            ("senga", "I’ve read the lease since. He’s allowed nearly everything."),
        ],
        "out/coat": [
            ("jo", "What’s this promoter like?"),
            ("senga", "Struthers? Nobody’s met him. We get letters. And every Friday he sends a big coat round."),
            ("jo", "Is there anybody in it?"),
            ("senga", "A man. He asks folk to show him their tickets. Counting heads, I suppose."),
        ],
        "out/speed": [
            ("jo", "Is she good, Mrs Rafferty?"),
            ("senga", "Best in Glasgow. But since March it’s all the one speed. 118. Even the slow ones."),
            ("jo", "Did you ask her why?"),
            ("senga", "I did. She counted us in."),
        ],
        "out/tin": [
            ("jo", "What happened to last week’s money?"),
            ("senga", "212 folk in, nine pounds a head, and when I opened the tin it was empty."),
            ("jo", "Who was on the window?"),
            ("senga", "Mrs Rafferty. ‘There isn’t any,’ she said. That’s all I’ve had out of her."),
        ],
        "out/nel": [
            ("nel", "Their sound man’s not coming, Jo. He works for the promoter. I’ve said you’ll do it."),
            ("jo", "I’m a courier."),
            ("nel", "It’s only faders. They go up and they go down. You’ve done hills."),
        ],
        "out/rafferty": [
            ("rafferty", "Is that Tide FM? How many of you have they sent?"),
            ("jo", "Just the one."),
            ("rafferty", "Is that right. Well. You’ve got me now."),
        ],

        // MARK: The yard

        "yard/two": [
            ("rafferty", "There’s a buzzer on the front gate. I could have a word with them."),
            ("rafferty", "Or there’s an arch round the back with a bolt on it, if you’re shy."),
        ],
        "front/buzz": [
            ("rafferty", "Press it and stand back. I’ll do the talking."),
        ],
        "front/row": [
            ("rafferty", "It’s Mrs Rafferty. Don’t ‘madam’ me, son. Put the quiet one on."),
            ("rafferty", "There you are. Now. I’d like my box office back, and I’ve made a list."),
            ("rafferty", "I can keep this up all night. I’m a drummer."),
        ],
        "front/in": [
            ("jo", "They’ve all gone over to listen."),
        ],
        "front/list": [
            ("rafferty", "Item two. That heater’s never worked. That’s not your fault. I just want it noted."),
        ],
        "front/quiet": [
            ("rafferty", "He never says a word, that one. He never hangs up, either."),
        ],
        "back/bolt": [
            ("rafferty", "I’m whispering. Is this whispering?"),
            ("jo", "No."),
        ],
        "back/wall": [
            ("print", "Agnes"),
            ("print", "Dod"),
            ("print", "Priya"),
            ("print", "Big Kev"),
            ("print", "Morag"),
            ("print", "Imran"),
            ("print", "Sandra"),
            ("print", "Hamish"),
            ("print", "The band?"),
        ],
        "back/names": [
            ("jo", "There’s a list up in here. Agnes, Dod, Priya. They’re all crossed out."),
            ("rafferty", "Those are my Friday folk."),
            ("jo", "What does he want with them?"),
            ("rafferty", "Just get the cab, Tide FM."),
        ],
        "cab/found": [
            ("jo", "Found it. It’s stuck behind a blue parcel van."),
            ("rafferty", "Is the back seat in it?"),
            ("jo", "It’s in."),
            ("rafferty", "Don’t lift it."),
        ],
        "cab/in": [
            ("jo", "The meter’s running."),
            ("senga", "Leave it. He can pay it."),
        ],
        "exit/two": [
            ("jo", "I could shove the van, or there’s a turntable."),
            ("senga", "Thirty-three or forty-five?"),
        ],
        "shunt/one": [
            ("rafferty", "What was that?"),
            ("jo", "Parcels."),
        ],
        "shunt/two": [
            ("rafferty", "And that?"),
            ("jo", "Fragile ones."),
        ],
        "table/on": [
            ("jo", "Office. Arch. Wall. Van. Office."),
            ("senga", "You’re on the Subway now. Get off at the alley."),
        ],
        "table/off": [
            ("jo", "It’s narrow down here."),
            ("rafferty", "Breathe in."),
        ],
        "clock": [
            ("senga", "They’re stamping already. Donnie’s gone on to tell his joke. He’s only got the one."),
        ],

        // MARK: The chase

        "police/call": [
            ("nettle", "Stolen taxi, red, one odd wheel. It says ‘Tickets’ on the roof. Do your best."),
        ],
        "police/call/front": [
            ("nettle", "Stolen taxi, ‘Tickets’ on the roof. Two cars, please."),
            ("nettle", "And can somebody see to the woman on the intercom. She’s on item six."),
        ],
        "police/shunt": [
            ("nettle", "It’s been through some parcels. Another car, please, and somebody who can sign for them."),
        ],
        "stolen": [
            ("jo", "Why are they after me? It’s your cab."),
            ("senga", "Aye, and we reported it stolen. We like to do things properly."),
            ("jo", "So tell them you’ve got it back."),
            ("senga", "Mrs Rafferty’s on the phone to them now. She’s ninth in the queue."),
        ],
        "queue/six": [
            ("rafferty", "Sixth."),
        ],
        "queue/still": [
            ("rafferty", "Still sixth. There’s a man on about a tortoise."),
        ],
        "queue/music": [
            ("rafferty", "This hold music drags. I’m helping it along."),
        ],
        "queue/two": [
            ("rafferty", "Second. They’ve found the tortoise."),
        ],
        "queue/signal": [
            ("rafferty", "I’m through! Three toots on the horn, Jo. I’ll hold the phone out."),
            ("nettle", "One at a time, please, Mrs Rafferty. I’m writing them down."),
        ],
        "queue/ring": [
            ("rafferty", "Hear the flat one? That’s ours."),
            ("nettle", "Cancel the stop. It’s back with the owner."),
            ("jo", "Are we getting the fare?"),
        ],
        "clock/half": [
            ("senga", "He’s told the joke."),
        ],
        "clock/low": [
            ("senga", "He’s telling it again, slower."),
        ],
        "clock/last": [
            ("senga", "Somebody’s shouted out the ending."),
        ],
        "lost": [
            ("senga", "She’s through to them. She’s spelling ‘Rafferty’. I think you’re clear."),
        ],
        "docket/card": [
            ("print", "Red cab"),
            ("print", "Don’t sell it."),
            ("print", "Don’t scratch it."),
            ("print", "Find 118."),
            ("print", "G. Struthers"),
        ],
        "docket": [
            ("jo", "There’s a docket on the dash. ‘Don’t sell it. Don’t scratch it. Find 118.’"),
            ("senga", "One-one-eight? That’s directory enquiries."),
            ("jo", "It’s signed G. Struthers. There’s nothing here about money."),
            ("senga", "Then he’s no promoter."),
        ],
        "home/tail": [
            ("senga", "Don’t bring them here. We’re licensed for two hundred and I’ve stopped counting."),
        ],
        "home/near": [
            ("senga", "Past the Dancing Belle. There’s a space marked out. Rab did it in gaffer tape."),
        ],

        // MARK: The passenger door

        "park/stop": [
            ("rafferty", "They’ll wait. They can’t start without me."),
        ],
        "park/clean": [
            ("rafferty", "Not a mark on it. You’re wasted on radio."),
        ],
        "park/dents": [
            ("rafferty", "What have you done to my window?"),
            ("jo", "It still opens."),
            ("rafferty", "It never opened on that side."),
        ],
        "park/wreck": [
            ("rafferty", "Where’s the rest of it?"),
        ],
        "door": [
            ("jo", "There you go. One back seat."),
            ("rafferty", "Never mind the seat. Lift it."),
            ("jo", "I thought you played on it."),
            ("rafferty", "I’ve a perfectly good stool."),
        ],
        "door/seat": [
            ("jo", "It’s the raffle book. I thought it’d be the money."),
            ("rafferty", "What money?"),
        ],
        "book/one": [
            ("print", "Last Friday"),
            ("print", "851   Agnes   851   Dod"),
            ("print", "852   Priya   852   Big Kev"),
            ("print", "853   Morag   853   Imran"),
            ("jo", "You’ve given both halves away."),
            ("rafferty", "Folk come to my window on their own and say, ‘Just the one.’"),
            ("rafferty", "So I give them half, and tell them somebody in there’s got the other."),
            ("jo", "So that’s the prize."),
            ("rafferty", "It beats a hamper."),
        ],
        "book/one/back": [
            ("print", "Last Friday"),
            ("print", "851   Agnes   851   Dod"),
            ("print", "852   Priya   852   Big Kev"),
            ("print", "853   Morag   853   Imran"),
            ("jo", "Agnes, Dod, Priya. Both halves are gone."),
            ("rafferty", "Folk come to my window on their own and say, ‘Just the one.’"),
            ("rafferty", "So I give them half, and tell them somebody in there’s got the other."),
            ("jo", "So that’s the prize."),
            ("rafferty", "It beats a hamper."),
        ],
        "book/two": [
            ("print", "Tickets   212"),
            ("print", "Paid   0"),
            ("jo", "212 tickets, and nobody’s paid."),
            ("rafferty", "There weren’t any takings. I told Senga that. She heard ‘stolen’."),
            ("jo", "They can’t all have been on their own."),
            ("rafferty", "They said they were. I’ll not ask folk to prove it."),
        ],
        "book/last": [
            ("print", "March"),
            ("print", "117   Sandra   117   Hamish"),
            ("print", "118   Gordon   118"),
            ("jo", "There’s one half left. 118."),
            ("rafferty", "It was a wet night. He was last in. There was nobody to give it to."),
            ("jo", "So the big coat’s not counting heads."),
            ("rafferty", "I kept meaning to give it to somebody."),
        ],
        "book/last/back": [
            ("print", "March"),
            ("print", "117   Sandra   117   Hamish"),
            ("print", "118   Gordon   118"),
            ("jo", "There’s one half left. 118."),
            ("rafferty", "It was a wet night. He was last in. There was nobody to give it to."),
            ("jo", "That’s what the wall’s for. He’s asked them all."),
            ("rafferty", "I kept meaning to give it to somebody."),
        ],
        "book/called": [
            ("senga", "Rafferty! You’re on!"),
            ("rafferty", "Not a word in there, Tide FM. She’d have me charging them."),
        ],
        "book/gordon": [
            ("jo", "G. Struthers. Gordon."),
        ],

        // MARK: The desk

        "hall/coat": [
            ("senga", "There’s the big coat, going round them all again. ‘Can I see your ticket?’"),
        ],
        "desk/first": [
            ("senga", "One’s me, two’s Rab, three’s the fiddles and Donnie. Push us up when I say."),
            ("jo", "Where are the drums?"),
            ("senga", "There was a fader. She took it home."),
        ],
        "desk/song": [
            ("senga", "First one’s ‘Just the Wan’. A man’s only in for one drink. The horn doesn’t believe him."),
            ("rafferty", "Is that what it’s about."),
        ],
        "mix/bass/up": [
            ("senga", "Me first."),
        ],
        "mix/lead/up": [
            ("senga", "Now the fiddles."),
        ],
        "mix/guitar/up": [
            ("senga", "Now Rab."),
        ],
        "mix/guitar/down": [
            ("senga", "Rab, sit down."),
        ],
        "mix/guitar/back": [
            ("senga", "Up you get, Rab."),
        ],
        "mix/bass/down": [
            ("senga", "Lose me."),
        ],
        "mix/bass/back": [
            ("senga", "Right. Now."),
        ],
        "mix/pass": [
            ("senga", "Hear that? They’re giving it laldy. They want another one."),
        ],
        "mix/again": [
            ("senga", "We’ll call that the soundcheck. From the top."),
        ],
        "mix/again/two": [
            ("rafferty", "I’ve had a better sound out of that taxi."),
        ],
        "mix/again/three": [
            ("rafferty", "Take your time. None of them paid."),
        ],
        "mix/mercy": [
            ("rafferty", "Watch me, not the desk. When I nod, push."),
        ],
        "encore/brief": [
            ("senga", "At the very end, when I drop my hand, take the lot of us out."),
            ("jo", "What does that leave?"),
            ("senga", "Her. And them."),
        ],
        "encore/out": [
            ("senga", "All of us. Now."),
        ],
        "encore/donnie": [
            ("senga", "That’s the first time that horn’s ever believed him."),
        ],
        "encore/after": [
            ("jo", "They all said they were on their own."),
            ("rafferty", "They were, when they came in."),
        ],

        // MARK: The choice

        "choice": [
            ("senga", "That’s the big coat away. He’s asked the whole hall for their tickets."),
            ("jo", "He never asked the band."),
        ],

        // MARK: Read out 118

        "loud": [
            ("jo", "Before you go. The raffle. 118."),
            ("senga", "118? That’s just the speed she plays at."),
            ("senga", "Oh."),
            ("senga", "The big coat’s got a ticket in the air. He’s greeting."),
            ("jo", "Who’s he greeting?"),
            ("senga", "He’s crying, Jo."),
        ],
        "loud/front": [
            ("rafferty", "Quiet. I’ve got the other one."),
            ("senga", "He says he’s Struthers."),
            ("rafferty", "You stole my taxi."),
            ("senga", "He says he only wanted to see who had it."),
            ("rafferty", "You’re the quiet one. You never hung up."),
            ("senga", "He says he was enjoying it."),
        ],
        "loud/back": [
            ("rafferty", "Quiet. I’ve got the other one."),
            ("senga", "He says he’s Struthers."),
            ("rafferty", "You stole my taxi."),
            ("senga", "He says he’d run out of names."),
            ("rafferty", "You never asked me."),
            ("senga", "He says he was working up to it."),
        ],
        "loud/door": [
            ("senga", "So nobody stole the takings?"),
            ("rafferty", "I said that last week."),
            ("senga", "He’s letting us off the door. He got in for nothing himself."),
        ],
        "ticket/loud": [
            ("rafferty", "I said not a word."),
            ("jo", "It was a number."),
            ("rafferty", "How many?"),
            ("jo", "Just the one."),
            ("rafferty", "957. Somebody’s got the other half, Jo."),
        ],
        "receipt/loud": [
            ("print", "118. Both halves in."),
        ],

        // MARK: Give her the docket

        "quiet/front": [
            ("rafferty", "Eleven letters, and he never once said what the G was."),
            ("rafferty", "That was him on the intercom. He never hung up on me."),
            ("jo", "He’s nearly at the door."),
            ("rafferty", "Let him go. What do we owe him?"),
            ("jo", "Nineteen hundred and eight pounds."),
        ],
        "quiet/back": [
            ("rafferty", "Eleven letters, and he never once said what the G was."),
            ("rafferty", "All those names on his wall. He’s asked everybody but me."),
            ("jo", "He’s nearly at the door."),
            ("rafferty", "Let him go. What do we owe him?"),
            ("jo", "Nineteen hundred and eight pounds."),
        ],
        "quiet/plan": [
            ("rafferty", "He can have ten pounds a week. He’s to come to my window for it."),
            ("jo", "That’ll take him nearly four years."),
            ("rafferty", "Will it?"),
        ],
        "ticket/quiet": [
            ("rafferty", "You never said a word."),
            ("jo", "You told me not to."),
            ("rafferty", "Nobody listens to a drummer. How many?"),
            ("jo", "Just the one."),
            ("rafferty", "957. Somebody’s got the other half, Jo."),
        ],
        "receipt/quiet": [
            ("print", "118. One half still out."),
        ],

        // MARK: When it goes wrong

        "left": [
            ("senga", "Don’t leave it there, Jo. Somebody’ll try to buy a ticket."),
        ],
        "fail/wreck": [
            ("senga", "What’s left of it?"),
            ("jo", "The odd wheel."),
        ],
        "fail/wreck/two": [
            ("senga", "That’s two taxis we haven’t got."),
        ],
        "fail/late": [
            ("senga", "The joke’s finished. They’ve gone home, Jo. One at a time."),
        ],
        "fail/late/two": [
            ("senga", "They’ve gone. Donnie’s still talking."),
        ],
        "fail/caught": [
            ("nettle", "We’ve found your taxi, Mrs Rafferty. You’re fourteenth in the queue for it."),
        ],
        "fail/caught/two": [
            ("nettle", "Twice, Mrs Rafferty? Have you thought about a lock?"),
        ],
        "fail/hall": [
            ("senga", "They’ve followed you in. One of them’s asked if there’s a guest list."),
        ],
        "fail/hall/two": [
            ("senga", "They’re back. I’ve put them on the guest list."),
        ],
        "retry/one": [
            ("senga", "Right. From the top."),
        ],
        "retry/two": [
            ("senga", "Donnie says he’s remembered another joke. Be quick."),
        ],
        "retry/three": [
            ("rafferty", "I’ve known drummers give up sooner. Not good ones."),
        ],

        // MARK: - OPTIONAL

        // MARK: Looking round the quay

        "look/space": [
            ("senga", "That’s where it was parked. Rab’s put tape round it, for the detectives."),
        ],
        "look/belle": [
            ("senga", "That’s the Dancing Belle. Rab was only asked to do the name."),
        ],
        "look/loft": [
            ("senga", "That’s my pigeons. Don’t mention Tam. They’ve only just settled."),
        ],
        "offer/wait": [
            ("senga", "Take your time. There’s only a hall full of folk."),
        ],
        "offer/later": [
            ("senga", "I’ll be here. I’ve nothing to sell and nowhere to sell it."),
        ],

        // MARK: On the way out

        "out/mister": [
            ("jo", "Is there a Mr Rafferty?"),
            ("senga", "There was. He lives in Dunoon now. They’re both very happy about it."),
        ],
        "out/far": [
            ("senga", "You’ve run out of Glasgow. Turn round and get some more."),
        ],
        "out/still": [
            ("senga", "Are you parked? I can hear you being parked."),
        ],

        // MARK: In the yard

        "yard/wait": [
            ("rafferty", "Front or back, Tide FM. It’s a yard, not a menu."),
        ],
        "yard/seen": [
            ("rafferty", "They’ve seen you. Come out, and I’ll complain about something."),
        ],
        "front/list/two": [
            ("rafferty", "Item three. Put your supper down, this one’s long."),
        ],
        "front/list/three": [
            ("rafferty", "Item four. The back seat squeaks. I like that. Leave it alone."),
        ],
        "front/list/four": [
            ("rafferty", "You can put me on hold if you like. I’ll only play along."),
        ],
        "back/agnes": [
            ("senga", "Agnes is my cousin. Same name, in reverse."),
        ],
        "back/stop": [
            ("rafferty", "I’ve stopped whispering. It hurt."),
        ],
        "cab/own": [
            ("jo", "What about my own car?"),
            ("senga", "Tam’ll fetch it. He owes me a pigeon."),
        ],
        "seat/early": [
            ("rafferty", "I heard that door. What did I say?"),
        ],
        "shunt/three": [
            ("senga", "Are you still hitting that van?"),
            ("jo", "I’ve left it a card."),
        ],
        "table/again": [
            ("jo", "I’ve missed it."),
            ("senga", "There’ll be another along in a minute."),
        ],

        // MARK: On the road back

        "police/gearbox": [
            ("burdock", "That’s a Harbour Cab. Lovely gearbox. You don’t see many now."),
            ("nettle", "Has it got ‘Tickets’ on the roof?"),
            ("burdock", "They all did, originally."),
        ],
        "police/sale": [
            ("dandelion", "Somebody’s just tried to buy a ticket off it."),
            ("nettle", "While it was moving?"),
            ("dandelion", "It slowed down for them."),
        ],
        "police/wrong": [
            ("burdock", "I’ve stopped the taxi."),
            ("nettle", "Is it red?"),
            ("burdock", "It’s green now. They’ve worked fast."),
        ],
        "police/over": [
            ("nettle", "All cars, the taxi’s not stolen. She’s spelt it out for me."),
        ],
        "drive/flag": [
            ("jo", "Somebody’s put their hand out for me."),
            ("senga", "Tell them we’re sold out."),
        ],
        "drive/fast": [
            ("senga", "That cab’s not done fifty since it was a cab."),
        ],
        "hit/one": [
            ("senga", "Was that us or them?"),
        ],
        "hit/two": [
            ("rafferty", "I heard that, and I’m on another phone."),
        ],
        "hit/sign": [
            ("jo", "The sign’s come off the roof."),
            ("senga", "Good. Now it’s only a stolen taxi."),
        ],
        "home/crane": [
            ("senga", "Aim for the big crane. No, the other big crane."),
        ],

        // MARK: Back at the hall

        "meter": [
            ("jo", "The meter says sixty-one pounds."),
            ("senga", "Take it off what we owe him."),
        ],
        "door/wait": [
            ("rafferty", "The back door, Tide FM. Where the passengers go."),
        ],
        "hall/twos": [
            ("jo", "They’re all in twos."),
        ],
        "hall/in": [
            ("senga", "Mind your backs. Sound engineer coming through."),
            ("jo", "I’m a courier."),
            ("senga", "Not till we’re finished."),
        ],
        "hall/stubs": [
            ("senga", "They hang on to their tickets, this lot. Dod’s had his laminated."),
        ],
        "desk/stops": [
            ("senga", "There’s bits where we stop dead. That’s not you. That’s the song."),
        ],
        "desk/wait": [
            ("senga", "Any time you like. We’re only the band."),
        ],

        // MARK: While they're playing

        "mix/early": [
            ("senga", "Not yet. Nearly."),
        ],
        "mix/good/one": [
            ("senga", "That’s it."),
        ],
        "mix/good/two": [
            ("senga", "Aye, there."),
        ],
        "mix/good/three": [
            ("rafferty", "That’ll do."),
        ],
        "mix/good/drop": [
            ("senga", "Did you miss me?"),
        ],
        "mix/late/one": [
            ("senga", "We started without you."),
        ],
        "mix/late/two": [
            ("rafferty", "Any week now."),
        ],
        "mix/wrong/one": [
            ("senga", "Not that one. The other one."),
        ],
        "mix/wrong/two": [
            ("senga", "There’s only three of them, Jo."),
        ],

        // MARK: After the encore

        "encore/messy": [
            ("senga", "Nobody noticed that but me, and I’ll be mentioning it."),
        ],
        "choice/wait": [
            ("jo", "He’s doing his buttons up."),
        ],
        "nel/after": [
            ("nel", "That went out clean, Jo. I told them you’d done hills."),
        ],

        // MARK: - EXTRAS

        // MARK: Calls on the road, after reading it out

        "road/loud/slow": [
            ("senga", "She played the slow one slow last night."),
            ("jo", "How was it?"),
            ("senga", "Lovely. None of us knew it had words."),
        ],
        "road/loud/door": [
            ("rafferty", "The whole queue says ‘Just the one’ now, Jo. Even the couples."),
            ("jo", "What do you do about it?"),
            ("rafferty", "I send them to Gordon. He’s on the door."),
        ],
        "road/loud/name": [
            ("senga", "She’s told him her first name."),
            ("jo", "What is it?"),
            ("senga", "He won’t say. He just goes pink."),
        ],
        "road/loud/heater": [
            ("rafferty", "He’s fixed the heater in that cab."),
            ("jo", "Did you ask him to?"),
            ("rafferty", "I shouted it through a gate. Item two."),
        ],
        "road/loud/torch": [
            ("senga", "He’s been round that cab with a torch, looking for scratches."),
            ("jo", "Did he find any?"),
            ("senga", "Only hers. He’s leaving those."),
        ],
        "road/loud/torch/dents": [
            ("senga", "He’s been round that cab with a torch, looking for scratches."),
            ("jo", "Did he find any?"),
            ("senga", "He’s had to send out for a second torch."),
        ],

        // MARK: Calls on the road, after the docket

        "road/quiet/window": [
            ("rafferty", "He came to my window for his ten pounds. I said, ‘How many?’"),
            ("jo", "What did he say?"),
            ("rafferty", "What they all say."),
        ],
        "road/quiet/pennies": [
            ("senga", "She’s paying that man in pennies. One at a time."),
            ("jo", "How long does that take?"),
            ("senga", "Eight and a half minutes, at her usual speed. She took an hour."),
        ],
        "road/quiet/flask": [
            ("senga", "He’s started bringing a flask. It’s got two cups."),
            ("jo", "Has she had one?"),
            ("senga", "She’s washed one."),
        ],
        "road/quiet/told": [
            ("senga", "She’s told me about the takings, Jo. All of it."),
            ("jo", "Were you angry?"),
            ("senga", "I was going to be. Then somebody came in on their own."),
        ],
        "road/quiet/half": [
            ("rafferty", "I’ve put the other half in with his pennies."),
            ("jo", "Has he found it?"),
            ("rafferty", "He’s still counting."),
        ],
        "road/quiet/truro": [
            ("win", "I’ve had a woman on from Glasgow, after ten pounds a week in small change."),
            ("jo", "What did you tell her?"),
            ("win", "I said it takes all day to count. She said, ‘Good.’"),
        ],

        // MARK: Calls on the road, after either

        "road/both/nel": [
            ("nel", "Somebody in Glasgow’s posted me half a raffle ticket. What have I won?"),
            ("jo", "What number is it?"),
            ("nel", "957."),
            ("jo", "Me, I think."),
            ("nel", "Is there a second prize?"),
        ],
        "road/both/police": [
            ("rafferty", "The police rang back, to see was I happy with the service."),
            ("jo", "What did you say?"),
            ("rafferty", "I said the music drags."),
        ],
        "road/both/donnie": [
            ("senga", "Donnie’s got a second joke."),
            ("jo", "Is it good?"),
            ("senga", "It’s second."),
        ],

        // MARK: On the radio

        "slip/first/loud": [
            ("senga", "This is Slipway 98.5, and that’s us, live from Platers’ Hall."),
            ("senga", "We’ve a winner in the raffle. They’re both pretending it’s nothing."),
        ],
        "slip/first/quiet": [
            ("senga", "This is Slipway 98.5, and that’s us, live from Platers’ Hall."),
            ("senga", "Nobody’s won the raffle. When I said so on the night, the drummer laughed."),
        ],
        "slip/window": [
            ("rafferty", "If you’re on your own on Friday, say so at the window."),
        ],
        "slip/speed": [
            ("senga", "It’s 118 beats a minute, if you want to set your indicators by it."),
        ],
        "slip/fiddles": [
            ("senga", "That’s Isla, Morven and Big Shona on the fiddles. Big Shona’s the wee one."),
        ],
        "slip/horn": [
            ("senga", "That horn’s Donnie. He’s saying ‘aye, right’. He’s like that on the phone as well."),
        ],
        "tide/loud": [
            ("nel", "Police in Glasgow spent the evening chasing a box office. It got away."),
            ("nel", "It’s back at Platers’ Hall, where the raffle’s been won for the first time."),
        ],
        "tide/quiet": [
            ("nel", "Police in Glasgow spent the evening chasing a box office. It got away."),
            ("nel", "It’s back at Platers’ Hall. Asked for a comment, the drummer kept time."),
        ],
        "tide/shunt": [
            ("nel", "A parcel van is helping with inquiries."),
        ],

        // MARK: Going back to the hall

        "window/loud": [
            ("rafferty", "How many?"),
            ("jo", "Just the one."),
            ("rafferty", "You’re on the list. The list’s you."),
        ],
        "window/quiet": [
            ("rafferty", "Don’t lean on the pennies. They’re in the order I want them."),
        ],
        "desk/back/one": [
            ("senga", "Look who it is. Same song. We’ve just the one."),
        ],
        "desk/back/two": [
            ("senga", "It’s how you left it. We’ve not let anybody touch it."),
        ],
        "desk/back/three": [
            ("rafferty", "I’ve put in a fader for the drums. It’s not connected to anything."),
        ],
        "desk/back/good": [
            ("senga", "You’re getting worse at being a courier."),
        ],
        "desk/back/bad": [
            ("senga", "Never mind. The pigeons liked it."),
        ],

        // MARK: The second run, if the first ended with the docket

        "again/quiet/ring": [
            ("senga", "He’s stolen it again, Jo. He’s started asking the band for their numbers."),
            ("jo", "What did you tell him?"),
            ("senga", "I said I was flattered."),
        ],
        "again/quiet/offer": [
            ("senga", "It’s the taxi again. Same yard. Mrs Rafferty says there’s no rush."),
        ],
        "again/quiet/a": [
            ("jo", "No rush? You’re on tonight."),
            ("senga", "I know. She’s putting lipstick on."),
        ],
        "again/quiet/b": [
            ("jo", "Has she told him yet?"),
            ("senga", "She’s told him he counts nicely."),
        ],
        "again/quiet/out": [
            ("senga", "He left the flask behind last week. She’s filled it."),
        ],
        "again/quiet/front": [
            ("rafferty", "Good evening. I’ve no complaints. I just had the phone in my hand."),
            ("rafferty", "I’ve no idea who I’m speaking to, of course."),
            ("rafferty", "You’ll be sitting in the cold. Have you had your soup?"),
        ],
        "again/quiet/throat": [
            ("rafferty", "He cleared his throat there. I’ll take that."),
        ],
        "again/quiet/wall": [
            ("print", "Isla"),
            ("print", "Morven"),
            ("print", "Big Shona"),
            ("print", "Rab"),
            ("print", "Donnie"),
            ("print", "Senga"),
            ("print", "Mrs Rafferty"),
        ],
        "again/quiet/back": [
            ("jo", "It’s a new list. Isla, Morven, Rab, Donnie. All crossed out."),
            ("rafferty", "Who’s left?"),
            ("jo", "You."),
            ("rafferty", "He’s been very thorough."),
        ],
        "again/quiet/docket": [
            ("jo", "There’s another docket. ‘Find 118. Not Big Shona.’"),
            ("senga", "She’d have told him. She’d have told everybody."),
        ],
        "again/quiet/door": [
            ("rafferty", "Is there anything under the seat?"),
            ("jo", "Just a note. ‘Is it you?’"),
            ("rafferty", "Have you a pen?"),
        ],
        "again/quiet/pen": [
            ("print", "Is it you?"),
            ("print", "Aye, right."),
            ("jo", "‘Aye, right.’ Is that a yes?"),
            ("rafferty", "He’ll know."),
        ],
        "again/quiet/after": [
            ("senga", "He’s been at that window ten minutes. Neither of them’s said a word."),
            ("jo", "Is that good?"),
            ("senga", "It’s going very well."),
        ],
        "again/quiet/receipt": [
            ("print", "118. Both halves in."),
        ],

        // MARK: Every run once they've found each other

        "again/ring": [
            ("senga", "He’s stolen it again."),
            ("jo", "I thought they were happy."),
            ("senga", "They are. It’s their anniversary."),
        ],
        "again/offer": [
            ("senga", "Same taxi, same yard. She’s had her hair done for the intercom."),
        ],
        "again/a": [
            ("jo", "Couldn’t he just ring her?"),
            ("senga", "He did. She told him to go and steal something."),
        ],
        "again/b": [
            ("jo", "Do the police know about this?"),
            ("senga", "They know. They’ve asked for tickets."),
        ],
        "again/out": [
            ("senga", "He rang ahead, so we’d know when to be shocked."),
        ],
        "again/front": [
            ("rafferty", "It’s me. Item one. Did you have your soup?"),
            ("rafferty", "Item two. I’ve nothing for item two. How are you?"),
            ("rafferty", "The rest of you can stop listening."),
        ],
        "again/wall": [
            ("print", "Milk"),
            ("print", "Heater"),
            ("print", "Strings for Rab"),
            ("print", "Ask her about Largs"),
        ],
        "again/back": [
            ("jo", "There’s a new list up. ‘Milk. Heater. Ask her about Largs.’"),
            ("rafferty", "What about Largs?"),
            ("jo", "It doesn’t say."),
        ],
        "again/found": [
            ("jo", "Found it. It’s behind the same van."),
            ("rafferty", "He’s not got much imagination. It’s restful."),
        ],
        "again/clock": [
            ("senga", "They’re in. Donnie’s telling the joke. They asked for it."),
        ],
        "again/police": [
            ("nettle", "Stolen taxi. Yes, that one. Yes, again."),
        ],
        "again/stolen": [
            ("jo", "Please say you didn’t report it."),
            ("senga", "She did. She’s grown fond of the hold music."),
        ],
        "again/docket": [
            ("jo", "The docket says, ‘Don’t scratch it. There’s soup in the front. G.’"),
            ("senga", "Is there any left?"),
            ("jo", "Some of it’s still in the flask."),
        ],
        "again/door": [
            ("rafferty", "What’s he left under the seat?"),
            ("jo", "Train tickets. Largs and back."),
            ("rafferty", "How many?"),
            ("jo", "Two."),
        ],
        "again/after": [
            ("senga", "Look at them. Four hundred folk dancing and they’re doing a crossword."),
        ],
        "again/receipt": [
            ("print", "118. Both halves in Largs."),
        ],
        "again/more/ring": [
            ("senga", "Guess."),
            ("jo", "The taxi."),
            ("senga", "He’s left the keys in it for you."),
        ],
        "again/more/door": [
            ("jo", "It’s a stick of rock. It says ‘Largs’ all the way through."),
            ("rafferty", "So does he."),
        ],
    ]
}
