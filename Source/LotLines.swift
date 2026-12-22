// Lot 47: every spoken line in the job, what's written on things, and what goes on screen.
// LOT.md says when each one plays.
// "print" is ink: a sign, a page, a label. "ui" is on-screen text. "passer" is anybody on the
// pavement, so show it the way you show CornerLines. None of the three is a voice.
//
// Tokens, all filled in by you:
//   {price}   what Lot 47 went for, like £140
//   {three}   the next three numbers down, in words: Eighty-four. Eighty-three. Eighty-two.
//   {n}       the number Hedley's got to, in words. {up} is one more, {down} is one less.
//   {boat}    where the clock stopped for the boat, in words: Forty
//
// The new voices are hedley, dace, halves, jory, nance, treve and martin.
// "/stolen" is for when nobody paid for the tub. "air/" is for when Jo pulled the bung out.
// Nearly everybody says Dace like the fish. When it's spelled Dah-tseh, somebody's saying it right.
// Keys starting street/ and shout/ are lists. Pick one line.

enum LotLines {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - CORE

        // MARK: The payphone

        "ring": [
            ("nel", "There’s a payphone ringing on the quay at Penryn. It’s been going half an hour."),
            ("nel", "If it’s for you, could you get it? I can hear it behind the tide times."),
        ],
        "offer": [
            ("hedley", "Hello? Do you know anybody in Penryn? Take your time. I’m hoping it’s no."),
        ],
        "offer/a": [
            ("jo", "Not a soul. I’m Jo. Who’s this?"),
            ("hedley", "Perfect. How are you with whiting, Jo?"),
        ],
        "offer/b": [
            ("jo", "This is Jo. Where are you ringing from?"),
            ("hedley", "The office. How are you with whiting, Jo?"),
        ],
        "terms": [
            ("jo", "You sound as if you’re in a bucket."),
            ("hedley", "It’s a small office."),
            ("hedley", "There’s an auction on behind you. I’d like you to buy me Lot 47."),
            ("jo", "Can’t you buy it?"),
            ("hedley", "It’s mine. You can’t bid on your own fish."),
        ],
        "terms/two": [
            ("hedley", "There’s three hundred pounds behind the phone. Whatever you don’t spend, keep."),
        ],
        "terms/coach": [
            ("hedley", "There’s a green van in bay two, and a coach from Truro at five to eight."),
            ("jo", "You’re putting whiting on a coach."),
            ("hedley", "It’s never been anywhere."),
        ],
        "terms/bung": [
            ("hedley", "Keep it the right way up, and don’t let anybody put the bung in."),
            ("jo", "What happens if they do?"),
            ("hedley", "It’s bad for the whiting."),
        ],
        "terms/name": [
            ("hedley", "My number’s on the envelope, Jo. Ring if you need me. I’m in all morning."),
        ],

        // MARK: In by the front

        "door": [
            ("nance", "Buying or looking?"),
            ("jo", "Buying."),
            ("nance", "Hold this. I’ll find the pencil."),
        ],
        "door/held": [
            ("nance", "You’ve still got it."),
            ("jo", "You told me to hold it."),
            ("nance", "That’s how I tell. Buyers hold it. Visitors ask me where to put it."),
            ("nance", "You’re number nine. Don’t lean on your button."),
        ],

        // MARK: In by the back

        "quay/heard": [
            ("nance", "You know what you’re doing on 48?"),
            ("treve", "Hands in my pockets."),
            ("nance", "And nobody tells Dace."),
            ("treve", "Who would I tell? Nobody stands near enough."),
        ],
        "cold/ring": [
            ("hedley", "Hello? Is it done?"),
            ("jo", "I’m in the cold store. There’s nine tubs, and one of them’s ringing."),
            ("hedley", "Is it? That’ll be my phone. I wondered where I’d put it."),
            ("jo", "You’re talking on it."),
            ("hedley", "It’s a very good line."),
        ],

        // MARK: The clock, Lot 47

        "sale/how": [
            ("nance", "It starts at three hundred and gets cheaper. First one to press has to have it."),
            ("jo", "So I just wait."),
            ("nance", "So does everybody. That’s what makes it horrible."),
        ],
        "sale/treve": [
            ("nance", "See him with the gap round him? That’s Treve. He does bait."),
            ("nance", "When his hand goes to the button, you’ve left it too long."),
        ],
        "sale/47": [
            ("jory", "Lot 47. Whiting, off the Sea Thrift. Calling at three hundred, and all prices down."),
        ],
        "sold/top": [
            ("jory", "Three hundred. You know it comes down?"),
            ("jo", "I was keen."),
            ("jory", "On whiting."),
        ],
        "sold/dear": [
            ("jory", "Number nine. {price}. For whiting."),
            ("treve", "What’s in it?"),
            ("nance", "Whiting."),
        ],
        "sold/good": [
            ("jory", "Number nine. {price}. This lot terminates here."),
        ],
        "sold/cheap": [
            ("jory", "Number nine. {price}. That’s less than the tub."),
            ("treve", "I was just about to have that."),
            ("jo", "I saw."),
        ],
        "sold/next": [
            ("jory", "That’s everything till eight o’clock. Then it’s a boat. Then it’s cake."),
            ("nance", "Take your ticket round to the bay and ask for Dace. It’s like the fish."),
        ],

        // MARK: The loading bay

        "bay": [
            ("jo", "Are you Dace?"),
            ("dace", "It’s Dah-tseh. A dace is a fish. Hedley’s the only one who gets it right."),
        ],
        "bay/stolen": [
            ("jo", "Are you Dace?"),
            ("dace", "It’s Dah-tseh. Hedley’s the only one who gets it right. Where’s your ticket?"),
            ("jo", "It came off."),
            ("dace", "They’ve all come off. It’s the steam from that urn."),
        ],
        "bay/gently": [
            ("dace", "You buy it, you lift it. I strap it. That’s Gently. It’s a name and it’s advice."),
        ],
        "bay/which": [
            ("jo", "Which one’s 47?"),
            ("dace", "The blue one."),
            ("jo", "They’re all blue."),
            ("dace", "Then ring Hedley and ask him. I’ll wait. I’m used to it."),
        ],
        "bay/ringing": [
            ("dace", "That’s his phone. He’s dropped it in the fish again."),
            ("jo", "Again?"),
            ("dace", "Every week. Last month I gutted it."),
        ],
        "bay/voicemail": [
            ("hedley", "This is Hedley. I’m on my way."),
            ("dace", "He isn’t. He never is."),
        ],
        "bay/strap": [
            ("dace", "Lid’s on. Strap’s on. It’s dripping."),
            ("jo", "He said to leave the bung out."),
            ("dace", "It’s dripping in my van."),
            ("jo", "He said it’s bad for the whiting."),
            ("dace", "The whiting’s already had its bad news."),
        ],
        "bay/dark": [
            ("hedley", "Ah."),
        ],
        "bay/ride": [
            ("dace", "Where’s it going?"),
            ("jo", "Truro."),
            ("dace", "So am I. It’s my van. Who are you?"),
            ("jo", "Jo."),
            ("dace", "Hedley retires today, Jo. I’ve got to fetch his clock before he’s late for it."),
        ],

        // MARK: The road

        "road/thumb": [
            ("jo", "What are you doing to the dashboard?"),
            ("dace", "Practising. There’s a boat on the clock at eight, and you only get one press."),
            ("dace", "I’ve been doing it on my doorbell."),
            ("jo", "What does your husband say?"),
            ("dace", "He keeps coming down."),
        ],
        "road/bits": [
            ("dace", "A boat comes in sixty-four bits. I’ve bought twenty-seven, out of my wages."),
            ("dace", "Hedley does a pencil mark for each one, inside the tea cupboard."),
            ("jo", "Is that legal?"),
            ("dace", "It’s a good pencil."),
        ],
        "road/plan": [
            ("dace", "That leaves thirty-seven. So I’ve borrowed thirty-seven thousand pounds."),
            ("dace", "If the clock stops at sixty-four, she’s mine."),
            ("jo", "What does Hedley say?"),
            ("dace", "He doesn’t know. It’s a surprise. I’m telling him with the cake."),
        ],
        // Truro, and the clock shop's shut. If they park, the gulls land.
        "road/voss": [
            ("print", "BACK SOON"),
            ("dace", "It’s a clock shop. You’d think he’d say when."),
            ("dace", "Go round again. If we stop, they land."),
        ],

        // MARK: The three calls

        // One and two are in Jo's ear. Dace only hears Jo's half.
        "call/one": [
            ("hedley", "Jo? It’s gone dark."),
            ("jo", "In the office?"),
            ("hedley", "I think somebody’s shut the window. Who’s that with you?"),
            ("jo", "Dace. It’s her van."),
            ("hedley", "Ah. Don’t put her on."),
        ],
        "call/two": [
            ("hedley", "Somebody’s put the bung in, Jo."),
            ("jo", "Is that bad for the whiting?"),
            ("hedley", "It’s not great for the whiting."),
            ("jo", "Shall I stop?"),
            ("hedley", "Is she still there?"),
        ],
        "call/two/on": [
            ("jo", "Yes."),
            ("hedley", "Then don’t stop. I’d have to explain."),
        ],
        "call/three": [
            ("hedley", "{three}"),
            ("jo", "There’s a man counting in my ear."),
            ("dace", "Let me hear."),
        ],
        // Jo puts it on speaker.
        "call/speaker": [
            ("hedley", "{three}"),
            ("dace", "That’s the auction. That isn’t Jory, though."),
            ("hedley", "{n}. {up}. No. {n}. What comes next?"),
            ("dace", "{down}."),
            ("dace", "That’s Hedley."),
        ],
        // The line dies. Jo rings him back, and it rings behind them.
        "call/dead": [
            ("hedley", "This is Hedley. I’m on my way."),
            ("dace", "That’s his phone. It’s in the tub."),
            ("dace", "He was talking on it."),
            ("dace", "Stop the van."),
        ],

        // MARK: The stop

        "stop/strap": [
            ("jo", "I’ll do the strap."),
            ("dace", "I did it up. I’ll undo it."),
        ],
        "stop/lid": [
            ("hedley", "Dah-tseh."),
            ("dace", "There’s a cake."),
            ("hedley", "I know. I heard them bring it in."),
        ],
        "stop/why": [
            ("dace", "I put the bung in."),
            ("hedley", "You like things tidy."),
            ("jo", "You had a phone. You could have said."),
            ("hedley", "She’d have opened the lid."),
        ],
        "stop/bag": [
            ("dace", "What’s in the bag?"),
            ("hedley", "The boat."),
            ("hedley", "I sold her at five o’clock. In the car park."),
            ("dace", "She’s on the clock at eight."),
        ],
        "stop/twice": [
            ("hedley", "Eight o’clock’s for the harbour. What I owe them. Five o’clock was for me."),
            ("dace", "Which one was for me?"),
        ],
        "stop/borrowed": [
            ("dace", "I’ve borrowed thirty-seven thousand pounds, Hedley."),
            ("hedley", "What for?"),
            ("dace", "For the boat, Hedley."),
            ("hedley", "You never said."),
            ("dace", "It was a surprise."),
        ],
        "stop/door": [
            ("dace", "That’s my door."),
            ("hedley", "I wasn’t going to leave it for him. He’s got a saw."),
            ("dace", "Where’s the money that goes with it?"),
            ("hedley", "It’s in the boat. The gearbox, mostly."),
            ("hedley", "Some weeks I paid you with it."),
        ],
        "stop/share": [
            ("hedley", "There’s ninety-five thousand there. Take your share."),
            ("dace", "I don’t want my share. I want the rest of her."),
        ],
        "stop/right": [
            ("hedley", "I thought it was only him who’d lose out. I thought, she’s always all right."),
            ("dace", "Who told you that?"),
            ("hedley", "You did. I asked you every morning."),
        ],

        // MARK: The quiet

        // Nobody speaks. She tidies up. Then she walks round the side of the van.
        "quiet": [
            ("print", "SEA THRIFT FISH"),
            ("print", "D. KRASTA, SKIPPER"),
        ],

        // MARK: The gate

        "gate/hedley": [
            ("hedley", "There’s still that coach."),
            ("hedley", "Four thousand seven hundred. It goes with the ticket."),
            ("jo", "What about her?"),
            ("hedley", "She’s better off without me. I’ve just proved it."),
        ],
        "gate/hedley/yes": [
            ("dace", "That’s my van."),
        ],
        "gate/halves": [
            ("halves", "Is that whoever’s got the whiting?"),
            ("jo", "Who’s this?"),
            ("halves", "Halves. It’s short for Kelvin."),
            ("halves", "I bought a boat at five o’clock. I’ve just heard she’s for sale at eight."),
        ],
        "gate/halves/two": [
            ("halves", "Four thousand seven hundred for Lot 47, lid on. I don’t want to know what’s in it."),
            ("jo", "What d’you want with whiting?"),
            ("halves", "General maintenance."),
        ],
        "gate/halves/yes": [
            ("dace", "Get in."),
            ("hedley", "In the front?"),
            ("dace", "In the tub."),
            ("hedley", "What about the bung?"),
            ("dace", "It’s in my pocket. I want you to be able to hear me."),
        ],
        "gate/dace": [
            ("dace", "What time is it?"),
            ("jo", "It isn’t eight yet."),
            ("dace", "He’s sold her once this morning. He can do it again."),
            ("dace", "This time I’ll be there."),
        ],
        "gate/dace/yes": [
            ("hedley", "Where do I sit?"),
            ("dace", "On the lid. There’s a strap."),
        ],

        // MARK: What did I go for?

        "went": [
            ("hedley", "I’ve put fish on that clock for forty-one years. What did I go for?"),
        ],
        "went/top": [
            ("jo", "Three hundred."),
            ("hedley", "That’s the top of the clock. Nobody even waited?"),
            ("jo", "I was keen."),
            ("hedley", "I should have gone years ago."),
        ],
        "went/dear": [
            ("jo", "{price}."),
            ("hedley", "For whiting? I must have looked well."),
        ],
        "went/good": [
            ("jo", "{price}."),
            ("hedley", "That’s fair. I’d have paid that."),
        ],
        "went/cheap": [
            ("jo", "{price}."),
            ("hedley", "I’ve paid more than that for a haircut."),
        ],
        "went/stolen": [
            ("jo", "Nothing. I took you out the back."),
            ("hedley", "Nothing?"),
            ("hedley", "Nobody even had a go?"),
        ],

        // MARK: Away

        "away/sign": [
            ("jo", "Did you know about the sign on the side?"),
            ("hedley", "There was an envelope going round. I put in a tenner."),
            ("hedley", "I thought it was for me."),
        ],
        "away/hand": [
            ("jo", "She says you’re the only one who gets her name right."),
            ("hedley", "I wrote it on my hand. I’d kept her waiting an hour. It was the least I could do."),
        ],
        "away/fork": [
            ("hedley", "It’s quicker by the main road."),
            ("hedley", "Only she lives on the other one."),
        ],

        // The main road
        "away/early": [
            ("jo", "You’re early."),
            ("hedley", "Fuck. What do people do?"),
            ("jo", "They wait."),
        ],
        "away/early/two": [
            ("hedley", "You can see the harbour from here."),
            ("jo", "You can’t."),
            ("hedley", "No. You can’t."),
        ],

        // The harbour road
        "away/house": [
            ("hedley", "That’s hers, with the blue door. Stop a minute."),
            ("hedley", "Take her this. I’d go myself, only my legs have gone."),
            ("jo", "They were all right at the gate."),
            ("hedley", "Have you got twelve pence?"),
            ("jo", "What for?"),
            ("hedley", "It goes with the door."),
        ],
        "away/bell": [
            ("martin", "Dah-tseh."),
            ("martin", "Oh. You’re not her. Did it sound right, though? I do it on the way down."),
            ("jo", "It sounded right."),
        ],
        "away/step": [
            ("jo", "This is hers. It’s off a boat."),
            ("martin", "Ah. That’ll be the building society."),
            ("martin", "There’s forty thousand and seventy-eight pounds in here. And twelve pence."),
            ("jo", "The twelve pence is mine."),
        ],
        "away/ringed": [
            ("jo", "She thinks you want a bungalow."),
            ("martin", "I do. I’ve ringed it. Look what it’s got."),
            ("print", "TWO BEDROOMS. QUIET. OWN MOORING."),
            ("martin", "I’ve been waiting for her to tell me. Don’t say I knew."),
        ],
        "away/duck": [
            ("martin", "Is that Hedley in the van?"),
            ("jo", "No."),
            ("martin", "Tell him there’s a cake."),
        ],
        "away/after": [
            ("hedley", "What did they say?"),
            ("jo", "There’s a cake."),
        ],

        // The coach
        "away/coach": [
            ("hedley", "Four thousand seven hundred. Count it."),
            ("hedley", "Will you tell her something from me?"),
            ("jo", "No."),
            ("hedley", "No. Fair enough."),
        ],
        // He's left the whiting on the passenger seat. Jo rings to say so.
        "away/last": [
            ("hedley", "This is Hedley. I’m on my way."),
        ],

        // MARK: Saw

        "saw/hear": [
            ("dace", "Can you hear me, Hedley?"),
            ("hedley", "Yes."),
            ("dace", "Good. When you tell me a lie, I’ll put my thumb over the hole."),
        ],
        "saw/one": [
            ("dace", "Were you going to tell me?"),
            ("hedley", "Of course I was."),
        ],
        "saw/one/thumb": [
            ("hedley", "No. No, I wasn’t."),
        ],
        "saw/two": [
            ("dace", "Were you going to write?"),
            ("hedley", "The minute I got there."),
        ],
        "saw/two/thumb": [
            ("hedley", "I didn’t know where there was."),
        ],
        "saw/three": [
            ("dace", "The first hundred pounds I ever gave you. What did you do with it?"),
            ("hedley", "I bought you those boots."),
            ("dace", "You said they were a present."),
            ("hedley", "They were. It was only the first week. I hadn’t got used to it yet."),
        ],
        // She puts her thumb over the hole. He hasn't lied. She leaves it there.
        "saw/long": [
            ("jo", "Dace."),
            ("jo", "Dah-tseh."),
            ("dace", "I know. I’ve stopped."),
        ],
        // She has her thumb ready, and doesn't use it.
        "saw/sorry": [
            ("hedley", "I’m sorry, Dah-tseh."),
            ("dace", "That one was true."),
        ],
        "saw/pull": [
            ("dace", "Pull over."),
            ("jo", "He’s paying four thousand seven hundred."),
            ("dace", "I know what he’s paying. Pull over."),
        ],
        "saw/pull/yes": [
            ("dace", "Get out of there, Hedley. Sit on the lid."),
            ("hedley", "Where are we going?"),
            ("dace", "You’re going to be on time for something."),
        ],
        "saw/pull/no": [
            ("jo", "It’s only just up here."),
            ("dace", "Then let me out."),
            ("dace", "Here’s the bung. When I did it I was being tidy. What the fuck are you being?"),
        ],

        // Half Board
        "saw/gate": [
            ("halves", "Morning. Welcome to Half Board. Is that the whiting?"),
            ("jo", "It is."),
            ("halves", "Leave him by the hot tubs."),
        ],
        "saw/safe": [
            ("halves", "Your money’s in the key safe. It’s the lot number, twice."),
            ("jo", "This is two thousand three hundred and fifty. That’s half."),
            ("halves", "You’ve seen the gate."),
        ],
        "saw/back": [
            ("dace", "You want the front of my boat. I want the back."),
            ("halves", "Nobody wants the back. It’s all engine."),
            ("dace", "I know what it is. I paid for the gearbox."),
            ("halves", "Then it’s yours. I only take the front because it fits on the lorry."),
        ],
        "saw/lid": [
            ("hedley", "They’re all fronts."),
            ("dace", "This is who you sold her to."),
            ("hedley", "I thought he’d keep her in one piece."),
            ("dace", "No, you didn’t."),
            ("hedley", "No."),
        ],
        "saw/start": [
            ("halves", "Does he know one end of a saw from the other?"),
            ("dace", "He will."),
        ],
        "saw/last": [
            ("jo", "Where to?"),
            ("dace", "Penryn. I’ve got half a boat to fetch."),
        ],
        // If she got out at the road
        "saw/alone": [
            ("halves", "There’s been a woman on the phone. She’s having the back."),
            ("halves", "She says you’re not to touch it."),
        ],

        // MARK: Clock

        "clock/ride": [
            ("hedley", "What do I tell them?"),
            ("dace", "Nothing. You stand there and you sell her. Once."),
        ],
        "clock/bag": [
            ("dace", "That bag’s his. You sold him a boat you hadn’t got."),
            ("hedley", "I’d got thirty-seven bits of it."),
            ("dace", "Then you’ve robbed him as well."),
        ],
        "clock/give": [
            ("hedley", "There’s ninety-five thousand pounds in there. I’ve had a think, and it’s yours."),
            ("halves", "What about my boat?"),
            ("dace", "She’s on the clock at eight. You can press like everybody else."),
        ],
        "clock/door": [
            ("nance", "You’re late."),
            ("hedley", "I’m early."),
            ("nance", "Buying or looking?"),
            ("hedley", "Selling."),
            ("nance", "Hold this. I’ll find the pencil."),
        ],
        "clock/number": [
            ("dace", "I haven’t got a number."),
            ("jo", "Have mine."),
        ],
        "clock/start": [
            ("jory", "Lot 48. The Sea Thrift, PQ 64. One owner."),
            ("dace", "And a bit."),
            ("jory", "Calling at three hundred thousand, and all prices down."),
        ],
        "clock/hands": [
            ("dace", "Sixty-four. I press at sixty-four."),
            ("jo", "Look at their hands."),
            ("dace", "I can’t see their hands."),
            ("jo", "No."),
        ],
        "clock/cold": [
            ("jory", "Forty thousand. Thirty. Is this thing on?"),
            ("jory", "Can somebody press something? Just so I know it’s working?"),
            ("nance", "It’s a cold morning, Jory."),
        ],
        "clock/nothing": [
            ("jory", "That’s nothing. It’s gone right down to nothing. It’s never done that."),
            ("treve", "Take the card off."),
            ("jory", "Right. Not thousands, then. Pounds."),
        ],
        "clock/owe": [
            ("hedley", "Nobody wants her."),
            ("dace", "What do you owe Nance?"),
            ("hedley", "Eleven hundred."),
            ("dace", "What do you owe Treve?"),
            ("hedley", "Oh."),
        ],
        "clock/sold": [
            ("jory", "Sixty-four pounds."),
            ("dace", "A pound a bit."),
            ("jory", "Number nine. I’ve got that down as Jo."),
        ],
        // The whole ring looks at Jo.
        "clock/hers": [
            ("jo", "It’s hers."),
            ("jory", "Dace Krasta."),
            ("hedley", "Dah-tseh."),
            ("jory", "Dah-tseh Krasta, skipper. Sold."),
        ],
        "clock/change": [
            ("dace", "I’ve got thirty-seven thousand pounds. The bank opens at half past nine."),
            ("jory", "Have you got anything smaller?"),
            ("jo", "I’ve got the change."),
            ("hedley", "That’s my three hundred."),
            ("dace", "Some weeks I’ll pay you with it."),
        ],
        "clock/change/stolen": [
            ("dace", "I’ve got thirty-seven thousand pounds. The bank opens at half past nine."),
            ("jory", "Have you got anything smaller?"),
            ("jo", "I’ve got three hundred I never spent."),
            ("hedley", "That’s mine."),
            ("dace", "Some weeks I’ll pay you with it."),
        ],
        // Jo paid so much for Hedley that there isn't £64 left.
        "clock/change/dear": [
            ("dace", "I’ve got thirty-seven thousand pounds. The bank opens at half past nine."),
            ("jory", "Have you got anything smaller?"),
            ("jo", "I did have. I spent it on Hedley."),
            ("treve", "Here. I was only going to spend it on whiting."),
        ],
        "clock/martin": [
            ("dace", "What are you doing here?"),
            ("martin", "It’s a cold morning, Dah-tseh."),
            ("dace", "How long have you been able to say that?"),
            ("martin", "I’ve been practising. On the stairs."),
        ],
        "clock/whip": [
            ("nance", "This was for his retirement. He isn’t having one."),
            ("jo", "How much is it?"),
            ("nance", "Eight hundred and sixty pounds and a button."),
        ],
        "clock/cake": [
            ("nance", "Now."),
            ("hedley", "Is any of that for me?"),
            ("dace", "It’s got your name on it."),
        ],

        // MARK: Receipts

        "receipt/away": [
            ("jory", "Lot 48 is cancelled. This is due to an earlier sale."),
        ],
        "receipt/saw": [
            ("halves", "Lot 47, received. One careful owner."),
        ],
        "receipt/clock": [
            ("jory", "Lot 48. One boat, sixty-four pounds. Arrived on time."),
        ],
        "receipt/clock/early": [
            ("jory", "Lot 48. One boat. Arrived early."),
        ],

        // MARK: - OPTIONAL

        // MARK: More at the payphone

        "near": [
            ("passer", "That’s not for us. We’ve all got phones."),
        ],
        "terms/beep": [
            ("jo", "There’s a forklift behind me. I can hear it down your end as well."),
            ("hedley", "They get everywhere."),
        ],
        "terms/van": [
            ("jo", "Whose van is it?"),
            ("hedley", "A friend’s. She lent it me."),
        ],
        "terms/attached": [
            ("jo", "Why d’you want it back?"),
            ("hedley", "I’ve grown attached."),
        ],
        "cut/phone": [
            ("hedley", "We were cut off."),
            ("jo", "I hung up."),
            ("hedley", "That’s what I said."),
        ],
        "cut/phone/two": [
            ("hedley", "It’s me again. I’ve not got a lot on this morning."),
        ],

        // MARK: More at the front door

        "door/pencil": [
            ("jo", "There’s a pencil there, on a string."),
            ("nance", "That’s the book’s."),
        ],
        "door/wait": [
            ("nance", "Won’t be long. It was behind somebody’s ear."),
        ],
        "door/gull": [
            ("nance", "Is there a gull?"),
            ("jo", "There’s a gull."),
            ("nance", "Don’t look at it."),
        ],
        "door/lost": [
            ("nance", "Where’s my ling?"),
            ("jo", "There was a gull."),
            ("nance", "There’s always a gull. Back of the queue."),
            ("jo", "There isn’t a queue."),
            ("nance", "Then you won’t be long."),
        ],
        "door/jacket": [
            ("nance", "Nice coat. Whose boat are you off?"),
            ("jo", "I’m between boats."),
            ("nance", "Then I didn’t see that gull. Go on."),
        ],
        "door/run": [
            ("nance", "You can’t go in yet. I haven’t found the pencil."),
        ],

        // MARK: More on the quay

        "quay/nance": [
            ("nance", "You haven’t seen a pencil?"),
        ],
        "quay/chalk": [
            ("print", "FRONT"),
            ("print", "BACK"),
            ("nance", "That wasn’t there last night. I thought it was kids."),
            ("nance", "But kids would’ve drawn something."),
        ],
        "quay/window": [
            ("ui", "A kettle, two mugs and a cupboard with no door."),
        ],
        "quay/cake": [
            ("print", "NOT YET"),
        ],
        "quay/cake/touch": [
            ("nance", "What does it say?"),
            ("jo", "Not yet."),
            ("nance", "There you are, then."),
        ],
        "quay/paper": [
            ("nance", "Don’t pick at that paper. It’s still wet."),
            ("jo", "What is?"),
            ("nance", "Nothing. The paper."),
        ],
        "quay/list": [
            ("print", "WHAT HEDLEY OWES"),
            ("print", "Ice, £212"),
            ("print", "Nance, £1,100"),
            ("print", "Treve, forty boxes"),
            ("print", "Jory, a birthday present"),
            ("print", "He says Friday"),
        ],

        // MARK: More in the cold store

        "cold/tickets": [
            ("ui", "The tickets have come off. They’re in the gutter, face down."),
        ],
        "cold/look": [
            ("ui", "Whiting. Ice. More whiting."),
        ],
        "cold/draught": [
            ("hedley", "Somebody’s opened a window in here. Could you ask them to shut it?"),
        ],
        // Jo knocks on the right tub.
        "cold/knock": [
            ("hedley", "Come in."),
            ("hedley", "No. Don’t."),
        ],

        // MARK: More at the clock

        "sale/44": [
            ("jory", "Lot 44. Pollack, off the Kind Regards. Calling at three hundred, and all prices down."),
        ],
        "sale/45": [
            ("jory", "Lot 45. One conger, off the Second Thoughts. Stand clear of the conger, please."),
        ],
        "sale/46": [
            ("jory", "Lot 46. Megrim, off the Still Waiting. This lot’s running eight minutes late."),
        ],
        "sale/two": [
            ("jory", "Two hundred. Still available."),
        ],
        "sale/one": [
            ("jory", "One hundred. Buyers are reminded they’ve got buttons."),
        ],
        "sale/low": [
            ("nance", "Treve’s taken his glove off."),
        ],
        "sale/ringing": [
            ("jory", "Can somebody turn that whiting off?"),
        ],
        "sale/lads": [
            ("nance", "Those two at the back aren’t buyers."),
            ("jo", "How d’you know?"),
            ("nance", "They asked me where to put it."),
        ],
        // Works for the conger or the megrim.
        "sale/wrong": [
            ("jory", "Number nine. Congratulations."),
            ("jo", "I was only leaning."),
            ("nance", "I did say. Shall I put it with your coat?"),
        ],
        "sale/wrong/two": [
            ("jory", "Number nine again. You’re building up a lovely collection."),
        ],
        "sale/gone": [
            ("jory", "Lot 47. Has anybody seen Lot 47?"),
            ("jory", "It’s blue. It’s got whiting in it."),
            ("nance", "They’re all blue, Jory."),
        ],
        "sold/ringing": [
            ("jory", "Those two at the back are ringing somebody."),
            ("nance", "I’ve never rung anybody about whiting."),
        ],

        // MARK: More with Gently

        "bay/whiting": [
            ("dace", "You’re the one who bought his whiting."),
            ("jo", "Is that bad?"),
            ("dace", "It’s whiting."),
        ],
        "bay/van": [
            ("jo", "He said to use the green one."),
            ("dace", "That’s mine. I lent it him for the cake."),
            ("jo", "The cake’s here."),
            ("dace", "Then he’s finished with it."),
        ],
        "bay/cake": [
            ("dace", "Mind the cake."),
            ("jo", "Who’s it for?"),
            ("dace", "Hedley. Forty-one years. He says he doesn’t want a fuss."),
        ],
        "bay/price/dear": [
            ("dace", "How much did you pay?"),
            ("jo", "{price}."),
            ("dace", "For whiting. I’m at the wrong end of this business."),
        ],
        "bay/price/cheap": [
            ("dace", "How much did you pay?"),
            ("jo", "{price}."),
            ("dace", "Don’t tell him. He’ll sulk."),
        ],
        "bay/wall": [
            ("dace", "That’s a wall."),
        ],
        "bay/wall/two": [
            ("dace", "That’s also a wall."),
        ],
        "bay/wall/three": [
            ("dace", "That’s the first wall again."),
        ],
        "bay/wrong": [
            ("dace", "That’s somebody’s megrim."),
        ],
        "bay/battery": [
            ("jo", "It’s getting slower."),
            ("dace", "Somebody unplugged it for the tea urn."),
            ("jo", "There’s a sign."),
            ("dace", "I wrote the sign."),
        ],
        "bay/pencil": [
            ("jo", "Nance is looking for a pencil."),
            ("dace", "I know. I’ve got it."),
            ("dace", "He can have it back when I get my charger back."),
        ],
        // The tub takes a knock, or lands hard.
        "bay/ow": [
            ("hedley", "Ow."),
            ("dace", "What was that?"),
            ("jo", "The whiting."),
            ("dace", "It’s very fresh."),
        ],
        "bay/edge": [
            ("dace", "That’s the end of the dock. After that it’s air."),
        ],
        "bay/good": [
            ("dace", "You’ve done this before."),
            ("jo", "I’ve moved a lot of things that weren’t mine."),
        ],
        "bay/flat": [
            ("dace", "That’s the battery."),
            ("jo", "What do we do now?"),
            ("dace", "We push. Mind your back. You’ve only got the one."),
        ],
        "bay/hurry": [
            ("dace", "Why are you running? It’s whiting."),
        ],

        // MARK: The bung, if Jo pulls it out

        "air/pull": [
            ("hedley", "Oh, lovely."),
        ],
        "air/one": [
            ("hedley", "Was that you, with the bung?"),
            ("jo", "It’s in my pocket."),
            ("hedley", "You’re wasted on whiting."),
        ],
        "air/one/after": [
            ("dace", "Who was that?"),
            ("jo", "The customer. He says thank you."),
            ("dace", "Nobody rings up to say thank you."),
        ],
        "air/drip": [
            ("dace", "It’s dripping. I put the bung in."),
            ("jo", "It must have come out."),
            ("dace", "They don’t come out."),
        ],
        // Straight after "He keeps coming down."
        "air/laugh": [
            ("dace", "Who laughed?"),
            ("jo", "It’s an old van."),
            ("dace", "It’s a diesel. It hasn’t got a sense of humour."),
        ],
        // Instead of road/plan. She says it to the back of the van.
        "air/plan": [
            ("dace", "That leaves thirty-seven. So I’ve borrowed thirty-seven thousand pounds."),
            ("jo", "What does Hedley say?"),
            ("dace", "Nothing, so far."),
            ("dace", "It’s a surprise, Hedley."),
            ("hedley", "It is, a bit."),
            ("dace", "Stop the van."),
        ],
        // Instead of stop/lid and stop/why
        "air/lid": [
            ("hedley", "Dah-tseh."),
            ("dace", "You’ve got a fish in your pocket."),
            ("hedley", "I was trying to blend in."),
            ("dace", "There’s a cake, Hedley."),
            ("hedley", "I know. I heard them bring it in."),
        ],
        "air/why": [
            ("hedley", "When did you know?"),
            ("dace", "The doorbell. You laugh through your nose."),
            ("hedley", "You carried on talking."),
            ("dace", "I wanted to see if you’d say something."),
        ],

        // MARK: More on the road

        "road/paper": [
            ("jo", "What’s the brown paper for?"),
            ("dace", "Nance did it last night. He says it keeps the cake cool."),
            ("jo", "The cake’s not in here."),
            ("dace", "I know. He went red."),
        ],
        "road/paper/two": [
            ("jo", "It’s coming off."),
            ("dace", "What’s under it?"),
            ("jo", "I can’t see from here."),
        ],
        "road/gull": [
            ("jo", "There’s a gull on the roof."),
            ("dace", "One’s all right. One’s a pet."),
        ],
        "road/gull/four": [
            ("jo", "There’s four."),
            ("dace", "Don’t brake. They’ll think it’s for them."),
        ],
        "road/gull/many": [
            ("jo", "I can’t see the road."),
            ("dace", "Follow the noise."),
        ],
        "road/gull/tower": [
            ("jo", "How many is that?"),
            ("dace", "It’s stopped being a number."),
        ],
        "road/gull/cab": [
            ("jo", "There’s one in here."),
            ("dace", "Don’t look at it."),
            ("jo", "It’s on my knee."),
            ("dace", "Then it’s decided."),
        ],
        "road/spill": [
            ("jo", "We’re losing some."),
            ("dace", "How many?"),
            ("jo", "I’m driving."),
            ("dace", "I’ll count them on the way back."),
        ],
        "road/bump": [
            ("dace", "What was that?"),
            ("jo", "The whiting."),
            ("dace", "It’s settling."),
        ],
        "road/bump/two": [
            ("dace", "It’s still settling."),
        ],
        "road/half": [
            ("jo", "There’s half a boat following us."),
            ("dace", "Which half?"),
            ("jo", "The front."),
            ("dace", "That’s Half Board. They saw them up and rent them to couples."),
            ("jo", "What happens to the back?"),
            ("dace", "Nobody wants the back. That’s only the half that goes."),
        ],
        "road/half/two": [
            ("jo", "They’re still there."),
            ("dace", "Nobody follows whiting."),
        ],
        "road/half/lost": [
            ("dace", "They’ve gone. You can use the mirrors for driving again."),
        ],
        "road/police": [
            ("dace", "Is that for us?"),
            ("jo", "I expect so."),
            ("dace", "What have we done?"),
            ("jo", "How long have you got?"),
        ],
        "road/fast": [
            ("dace", "It’s a van. It knows it’s a van."),
        ],
        "road/slow": [
            ("dace", "There’s a third gear. It’s paid for."),
        ],
        "road/house": [
            ("dace", "That’s my house. If you see a man on the stairs, wave."),
        ],
        "road/husband": [
            ("jo", "Does your husband say it right? Your name?"),
            ("dace", "He says the fish. We’ve been married six years. I can’t tell him now."),
        ],
        "road/society": [
            ("jo", "Does he know about the boat?"),
            ("dace", "He thinks it’s in the building society. He’s been looking at bungalows."),
        ],
        "road/coach": [
            ("dace", "Who puts whiting on a coach?"),
            ("jo", "It’s never been anywhere."),
        ],
        "call/one/after": [
            ("dace", "Who was that?"),
            ("jo", "The customer. He says it’s gone dark."),
            ("dace", "It’s getting light."),
        ],
        "call/two/after": [
            ("dace", "Is he happy?"),
            ("jo", "He says don’t stop."),
            ("dace", "Good. I haven’t got time."),
        ],

        // MARK: More at the stop

        // If Jo had already rung him in the cold store
        "stop/jo": [
            ("dace", "Did you know he was in there?"),
            ("jo", "I knew it wasn’t a small office."),
        ],
        "stop/tub": [
            ("jo", "Why the tub?"),
            ("hedley", "They were all out there with a cake. I couldn’t walk past it."),
        ],
        "stop/sum": [
            ("dace", "Forty thousand and seventy-eight pounds, twelve and a half pence."),
            ("jo", "What is?"),
            ("dace", "My share."),
        ],
        // Jo pulls over without being told.
        "stop/early": [
            ("dace", "Why have we stopped?"),
            ("jo", "There’s somebody in the tub."),
            ("dace", "There’s whiting in the tub."),
            ("jo", "Listen."),
        ],
        "gate/ringing": [
            ("hedley", "That’ll be for me."),
            ("dace", "Let Jo get it. You’re not in."),
        ],
        "gate/wait": [
            ("dace", "It’s nearly eight."),
            ("hedley", "It’s only nearly."),
        ],
        "gate/skim": [
            ("hedley", "I counted that. Twice. In the dark."),
        ],
        // After the air/ version. She's known he was in there for miles.
        "gate/halves/air": [
            ("dace", "Get in."),
            ("hedley", "In the front?"),
            ("dace", "You’ve only just got out. You know the way."),
        ],

        // MARK: More on the way to the coach

        "away/why": [
            ("jo", "You could have rung for a taxi."),
            ("hedley", "They ask you where to."),
        ],
        "away/clock": [
            ("hedley", "I added it up. Forty-one years. It came to a carriage clock."),
            ("jo", "It might be a nice clock."),
            ("hedley", "I expect it is. I’d have sat there and watched it."),
        ],
        "away/pocket": [
            ("jo", "There’s a whiting in your top pocket."),
            ("hedley", "I was trying to blend in."),
        ],
        "away/where": [
            ("jo", "Where will you go?"),
            ("hedley", "Inland. Somewhere you can’t smell it."),
            ("jo", "You can smell it in here."),
            ("hedley", "That’s me."),
        ],
        "away/mirror": [
            ("hedley", "Is she still there?"),
            ("jo", "She’s picking up the fish we dropped."),
            ("hedley", "She’ll be counting them."),
        ],
        "away/half": [
            ("hedley", "That’s his van. Don’t let him get level. He’ll want to talk."),
        ],
        "away/gull": [
            ("jo", "They won’t leave us alone."),
            ("hedley", "They’ve always liked me. I never had to pay them."),
        ],
        "away/police": [
            ("jo", "Get down."),
            ("hedley", "I’ve only just got up."),
        ],
        // Jo drives him to the Falmouth quay instead.
        "away/ferry": [
            ("jo", "There’s always the ferry."),
            ("hedley", "I owe the ferry."),
        ],
        "away/late": [
            ("hedley", "It’s late."),
            ("jo", "How does that feel?"),
            ("hedley", "It’s very rude."),
        ],
        "away/van": [
            ("jo", "What do I do with her van?"),
            ("hedley", "Keep it. It’s only borrowed."),
        ],

        // MARK: The same man, twice

        "twice/offer": [
            ("halves", "I’m told you’ve got a green van and no whiting."),
            ("jo", "Who’s asking?"),
            ("halves", "Somebody with half a mind to pay you. Which coach?"),
        ],
        "twice/tell": [
            ("jo", "The five to eight. He’s in a brown suit."),
            ("halves", "Smashing. That’s two thousand three hundred and fifty."),
            ("jo", "I’ve already been paid for him once this morning."),
            ("halves", "That didn’t stop him."),
        ],
        "twice/no": [
            ("jo", "What coach?"),
            ("halves", "Fair enough. I’d want somebody to say that for me."),
        ],

        // MARK: More on the tin road

        "saw/rough": [
            ("hedley", "Is this a road?"),
            ("dace", "It used to be."),
        ],
        "saw/rough/two": [
            ("hedley", "There’s a whiting down my shirt."),
            ("dace", "Good."),
        ],
        "saw/kettle": [
            ("dace", "What else on that boat did I pay for?"),
            ("hedley", "The kettle."),
            ("dace", "I knew about the kettle."),
        ],
        "saw/family": [
            ("dace", "When you shook his hand, did you tell him whose boat it was?"),
            ("hedley", "I said it was a family boat."),
        ],
        "saw/police": [
            ("dace", "If they stop us, it’s whiting."),
            ("hedley", "Whiting."),
            ("dace", "Quieter whiting."),
        ],
        "saw/jo": [
            ("jo", "What’ll they do with him?"),
            ("dace", "Give him a job with a start time."),
        ],
        "saw/view": [
            ("jo", "Those are boats."),
            ("dace", "Those are halves of boats."),
            ("jo", "They’ve got fairy lights on."),
            ("dace", "I can see what they’ve got on."),
        ],

        // MARK: More on the way home

        "clock/why": [
            ("hedley", "I added it up. Forty-one years. It came to a carriage clock."),
            ("dace", "You haven’t seen it. It’s a nice clock."),
        ],
        "clock/tenner": [
            ("dace", "Who paid for the sign?"),
            ("hedley", "Everybody. I put in a tenner."),
            ("dace", "You did?"),
            ("hedley", "I thought it was for me."),
        ],
        "clock/forty": [
            ("jo", "You could take the forty thousand and go home."),
            ("dace", "I am going home."),
        ],
        "clock/keep": [
            ("jo", "Aren’t you giving him his money back?"),
            ("dace", "After. If I stop now I’ll think about it."),
        ],
        "clock/keep/after": [
            ("halves", "Is it all there?"),
            ("hedley", "I’ve counted it."),
            ("halves", "That isn’t what I asked."),
        ],
        "clock/short": [
            ("halves", "It’s a thousand pounds light."),
            ("hedley", "That wasn’t me."),
            ("dace", "He’s telling the truth. I know what it sounds like now."),
        ],
        "clock/stall": [
            ("jory", "Lot 48’s being held outside the harbour. We hope to be moving shortly."),
        ],
        "clock/stall/two": [
            ("jory", "While you’re waiting, I’ve got a box of lemons."),
        ],
        "clock/stall/three": [
            ("jory", "Sold. I’ve got another box of lemons."),
        ],

        // MARK: More at the rail

        // Straight after clock/door, if Jo's never been in by the front and hasn't got a number.
        "clock/door/back": [
            ("nance", "And you? Buying or looking?"),
            ("jo", "Buying."),
            ("nance", "You’re number nine, then. Who shall I put?"),
            ("jo", "Jo."),
        ],
        // Halves hasn't had his money back.
        "clock/phone": [
            ("jory", "I’ve got a telephone bidder. He says he’s already bought it."),
            ("halves", "Tell them I’ll go as high as"),
            ("jory", "He’s gone. It’s flat. Somebody’s unplugged the charger."),
            ("nance", "That’ll be the urn."),
        ],
        // He has.
        "clock/phone/given": [
            ("jory", "There’s a man on the telephone. He’s not bidding."),
            ("jory", "He says it’s a cold morning where he is as well."),
        ],
        // Dace's thumb goes down while the card still says THOUSANDS.
        "clock/early": [
            ("jory", "Number nine. {boat} thousand pounds."),
            ("nance", "Did nobody tell you?"),
            ("dace", "Tell me what?"),
            ("nance", "Nothing. Well done."),
        ],
        "clock/early/two": [
            ("treve", "I suppose we’ll all get paid now."),
            ("nance", "I know. I’d been feeling quite noble."),
        ],
        "clock/worth/more": [
            ("hedley", "I went for {price}. She only went for sixty-four."),
            ("dace", "Nobody had looked inside you."),
        ],
        "clock/worth/less": [
            ("hedley", "She went for more than me."),
            ("dace", "She turned up."),
        ],
        "clock/worth/same": [
            ("hedley", "Sixty-four. That’s what I went for."),
            ("dace", "I know. I asked Jo."),
        ],
        "clock/worth/stolen": [
            ("hedley", "I’ll never know what I’d have fetched."),
            ("treve", "Twenty-two. I’d have had you for twenty-two."),
        ],
        "clock/half": [
            ("hedley", "Sixty-four pounds. For a whole boat."),
            ("nance", "It costs more than that to sleep in half of one."),
        ],
        "clock/stand": [
            ("treve", "Come and stand by me."),
            ("hedley", "There’s a gap."),
            ("treve", "There’s always a gap."),
        ],
        "clock/held": [
            ("nance", "You’ve still got it."),
            ("hedley", "You told me to hold it."),
        ],
        "clock/mooring": [
            ("dace", "I haven’t got the bungalow money, Martin."),
            ("martin", "I know. I’ve ringed one with a mooring."),
        ],
        "clock/scrap": [
            ("halves", "If you ever scrap her, I want the front half."),
            ("dace", "If I ever scrap her, you can have Hedley."),
        ],

        // MARK: When it goes wrong

        "fail/treve": [
            ("hedley", "How’s it going, Jo? It feels very smooth."),
            ("jo", "Treve got it."),
            ("hedley", "What does Treve do with whiting?"),
            ("jo", "He minces it."),
            ("hedley", "Does he do it straight away, or does he have his breakfast first?"),
        ],
        "fail/count": [
            ("hedley", "Two. One."),
            ("dace", "That’s the handbrake. Get out."),
        ],
        "fail/split": [
            ("jo", "There’s whiting everywhere."),
            ("hedley", "And me."),
        ],
        "fail/arrest": [
            ("burdock", "What’s in the tub?"),
            ("jo", "Whiting."),
            ("hedley", "That’s right."),
        ],
        "fail/van": [
            ("dace", "That was my van."),
        ],
        // The bag slides out of the back. Then the tub does.
        "fail/open": [
            ("hedley", "Jo? I’ve stopped. You haven’t."),
        ],
        // Gently goes off the end of the dock with the tub on.
        "fail/dock": [
            ("hedley", "Jo? It feels as if we’re at sea."),
            ("jo", "We are."),
        ],
        "fail/coach": [
            ("hedley", "It’s gone without me."),
            ("jo", "It said five to."),
            ("hedley", "I thought that was a guide."),
        ],
        "fail/eight": [
            ("jory", "Lot 48. Sold, to the man on the telephone."),
            ("jory", "He wants to know if anybody’s got a big saw."),
        ],

        // MARK: Second tries

        "retry/door": [
            ("nance", "Hold this one as well."),
        ],
        "retry/door/two": [
            ("nance", "This is my last ling."),
        ],
        "retry/sale": [
            ("jory", "Lot 47. Whiting. Calling at the usual prices."),
        ],
        "retry/sale/two": [
            ("nance", "He takes his glove off first. Watch the glove."),
        ],
        "retry/bay": [
            ("dace", "Gently. It’s painted on the back."),
        ],
        "retry/road": [
            ("hedley", "Take the corners as if there’s somebody in the back."),
        ],
        "retry/count": [
            ("hedley", "Jo? If I start counting, it isn’t a good sign."),
        ],
        "retry/open": [
            ("dace", "Shut the doors this time."),
        ],
        "retry/coach": [
            ("hedley", "Five to eight. I looked it up. That’s when it goes."),
        ],
        "retry/eight": [
            ("dace", "Eight o’clock, Jo. Not his eight o’clock. The real one."),
        ],

        // MARK: Interruptions

        "cut/siren": [
            ("hedley", "Is that a siren?"),
            ("jo", "It’s the radio."),
            ("hedley", "Turn it down, then. It’s putting me off."),
        ],
        "cut/bump": [
            ("hedley", "I’ve just been hit by a flask."),
        ],
        "cut/bump/two": [
            ("hedley", "There it is again."),
        ],
        "cut/bay": [
            ("dace", "Where are you going? You’ve bought it now."),
        ],
        "cut/stop": [
            ("dace", "Don’t walk off. Somebody’s got to hear this."),
        ],
        "cut/rail": [
            ("dace", "Stand where I can see you."),
        ],

        // MARK: Police

        "police/stolen": [
            ("nettle", "Penryn market. Somebody’s stolen a tub of whiting."),
            ("burdock", "Why?"),
            ("nettle", "They didn’t leave a note."),
        ],
        "police/bought": [
            ("nettle", "Green van out of Penryn. The fish is paid for. The driving isn’t."),
        ],
        "police/gulls": [
            ("burdock", "I’ve got a green van. I think. It’s mostly gulls."),
            ("nettle", "Which way is it heading?"),
            ("burdock", "Down."),
        ],
        "police/up": [
            ("burdock", "I’ve lost them."),
            ("dandelion", "Look up."),
        ],
        "police/wiper": [
            ("burdock", "I’ve been hit by a whiting."),
            ("nettle", "Are you hurt?"),
            ("burdock", "It’s on the wiper. It keeps waving."),
        ],
        "police/thistle": [
            ("nettle", "Thistle, what’s keeping you?"),
            ("thistle", "(two clicks)"),
            ("nettle", "Thistle’s got a gull."),
        ],
        "police/strap": [
            ("dandelion", "There’s a man in the back of that van, strapped to a tub."),
            ("burdock", "Is it a proper strap?"),
            ("dandelion", "It’s a very good strap."),
        ],
        "police/lost": [
            ("burdock", "I followed the gulls for two miles. It was a bin lorry."),
            ("nettle", "Did you stop it?"),
            ("burdock", "I’ve told it to be careful."),
        ],

        // MARK: - EXTRAS

        // MARK: Mornings at the market, when Jo isn't on the job

        "day/door": [
            ("nance", "Buying or looking?"),
            ("jo", "Looking."),
            ("nance", "Then don’t lean on anything with a number on it."),
        ],
        "shout/lots": [
            ("jory", "Lot 6. Squid. We apologise for the squid."),
            ("jory", "Lot 11. Spider crab. Some of these are getting off early."),
            ("jory", "Lot 15’s running late. There’ll be three along in a minute."),
            ("jory", "Lot 22. Turbot, first class. Treve, you’re in the wrong carriage."),
            ("jory", "Lot 27. Octopus. Please keep your arms inside the tub."),
            ("jory", "Lot 33. Hake. This lot will divide at Truro."),
        ],
        "day/chef": [
            ("jory", "Number four. Forty kilos of spider crab."),
            ("nance", "That’s the chef from up the hill. He sneezed."),
            ("jo", "What’ll he do with it all?"),
            ("nance", "Soup. Till people stop coming."),
        ],
        "day/arthur": [
            ("nance", "That’s Arthur. He’s the whole fleet from the cove."),
            ("jo", "Did he have a good night?"),
            ("nance", "He landed four. He felt bad, so he’s buying one back."),
        ],
        "day/lobster": [
            ("jory", "Lot 30. One lobster. Him again."),
            ("nance", "We all put in a pound and put him back."),
            ("jo", "How often?"),
            ("nance", "He really likes that pot."),
        ],
        "day/waves": [
            ("jo", "What’s Jory listening to?"),
            ("nance", "The sea."),
            ("jo", "It’s just out there."),
            ("nance", "He says his one hasn’t got gulls on it."),
        ],
        "day/treve": [
            ("treve", "You can stand here. Nobody’ll mind."),
            ("jo", "What’s it like, bait?"),
            ("treve", "There’s company in it. Some of it moves."),
        ],
        "day/urn": [
            ("nance", "There’s tea in a minute. I’ve just got to unplug something."),
        ],
        "day/late": [
            ("dace", "Have you seen Hedley?"),
            ("jo", "What does he look like?"),
            ("dace", "Late."),
        ],
        "day/late/two": [
            ("dace", "If you see Hedley, tell him he’s missed it."),
            ("jo", "Missed what?"),
            ("dace", "Monday."),
        ],
        "day/keast": [
            ("nance", "That’s Mr Keast with the lollipop. He came over on the bus."),
            ("jo", "What’s he here for?"),
            ("nance", "Somebody told him we needed the clock stopping."),
        ],
        "day/clock": [
            ("jory", "Lot 5. Hake, off the Sea Thrift. Dah-tseh Krasta, skipper. On time."),
        ],
        "day/saw": [
            ("jory", "Lot 5. Hake, off the back half of the Sea Thrift."),
        ],
        "day/away": [
            ("jory", "There’s nothing off the Sea Thrift today."),
            ("nance", "He says that every morning. He doesn’t have to."),
        ],

        // MARK: The street

        "street/before": [
            ("passer", "Is there really a cake?"),
            ("passer", "Hedley’s in a suit. I thought somebody had died."),
            ("passer", "He owes me for a winch."),
            ("passer", "Somebody’s drawn all over that boat."),
            ("passer", "That phone’s been going since before it was light."),
            ("passer", "If you find a pencil, Nance wants one."),
        ],
        "street/clock": [
            ("passer", "Sixty-four pounds. I’ve paid more for a parking ticket."),
            ("passer", "I had both hands in my pockets and I still felt sick."),
            ("passer", "She had him scrubbing the deck by nine."),
            ("passer", "It’s Dah-tseh. We’re all doing it now. Jory’s done a sheet."),
            ("passer", "He was on time on Tuesday. People came out to look."),
            ("passer", "I got the Y. It was mostly icing."),
        ],
        "street/saw": [
            ("passer", "I went past that boat twice. It was shorter the second time."),
            ("passer", "They sawed all morning and never said a word to each other."),
            ("passer", "She got the kettle."),
            ("passer", "It goes, you know. It’s like watching a wardrobe."),
            ("passer", "He does breakfasts now. Forty-one years at sea, and he’s frightened of an egg."),
            ("passer", "We only got half the cake."),
        ],
        "street/away": [
            ("passer", "Two padlocks, and neither of them’s hers."),
            ("passer", "Don’t touch the cake."),
            ("passer", "She still paints it, you know."),
            ("passer", "He never even took his mug."),
            ("passer", "I’d saved up what I was going to say to him."),
            ("passer", "That payphone rings and nobody likes to get it."),
        ],
        "street/van": [
            ("passer", "You’re not Krasta."),
            ("passer", "Nice van. Where’s the skipper?"),
            ("passer", "I put two pounds towards that sign."),
            ("passer", "Somebody’s put a thumb in your R."),
            ("passer", "Does she know you’ve still got that?"),
        ],
        "street/gulls": [
            ("passer", "You’ve got gulls."),
            ("passer", "What’ve you got in there, chips?"),
            ("passer", "They were here before you were. They were waiting."),
            ("passer", "My nan had one like that. It moved in."),
        ],
        "street/truro": [
            ("passer", "It smells of low tide, and we haven’t got one."),
            ("passer", "Is that a man in that van, or a very big fish?"),
            ("passer", "The coach was on time. I nearly missed it."),
            ("passer", "There’s a woman up there who rings her own doorbell."),
        ],
        "street/half": [
            ("passer", "We’re in the yellow one. It’s mostly ceiling."),
            ("passer", "I asked for a sea view. It’s a field."),
            ("passer", "The bed’s a triangle. We take turns with the corner."),
            ("passer", "It’s lovely. You do keep looking for the rest of it."),
            ("passer", "Two hundred and forty pounds, and I’ve hit my head on the pointy bit."),
        ],

        // MARK: Other drivers, and the radio on the way

        "shout/road": [
            ("passer", "You’ve got something on your roof!"),
            ("passer", "Your fish is getting out!"),
            ("passer", "There’s a man in your van!"),
            ("passer", "Put your lights on! I can’t see you for birds!"),
        ],
        "road/traffic": [
            ("nel", "There’s a large number of gulls on the road out of Penryn. They seem to be with a van."),
        ],
        "road/traffic/two": [
            ("nel", "Those gulls are still moving. I’ve had a man ring up to say it isn’t weather."),
        ],

        // MARK: Tide FM, afterwards

        "tide/clock": [
            ("nel", "A fishing boat was sold at Penryn this morning for sixty-four pounds."),
            ("nel", "I rang the harbour to ask if that was a mistake. They said it was a cold morning."),
        ],
        "tide/clock/two": [
            ("nel", "The Sea Thrift was first out today. She’s usually last."),
            ("nel", "There’s a man in the bow with a cup of tea. I’m told it isn’t his."),
        ],
        "tide/saw": [
            ("nel", "There’s half a fishing boat going up the tin road on a lorry."),
            ("nel", "If you’re stuck behind it, that’s the middle you’re looking at."),
        ],
        "tide/saw/two": [
            ("nel", "The back half of the Sea Thrift’s had a new front put on. It’s plywood."),
            ("nel", "The harbour says it’s the only boat they’ve got that arrives all at once."),
        ],
        "tide/away": [
            ("nel", "The boat sale’s off at Penryn. Two people say they own her, and they’ve both got a padlock."),
            ("nel", "There’s a cake on the quay as well. If it’s yours, it says Not Yet."),
        ],
        "tide/away/two": [
            ("nel", "That payphone at Penryn’s ringing again. Same time every morning."),
            ("nel", "I don’t think it’s for me. I think I know who it’s for."),
        ],

        // Any ending
        "tide/jory": [
            ("nel", "I’ve asked Jory from the fish market to do the tides, while I find my glasses."),
            ("jory", "High water. Calling at Falmouth, Penryn and Truro, where it terminates."),
        ],

        // MARK: Adverts

        "advert/half": [
            ("halves", "Have you ever dreamed of sleeping in a boat?"),
            ("halves", "Have you ever dreamed of sleeping in the front of one?"),
            ("halves", "Half Board. Up the tin road. Full price."),
        ],
        "advert/half/two": [
            ("halves", "At Half Board you wake up to the sound of the sea. It’s on a little speaker."),
            ("halves", "If you’d like gulls, that’s extra."),
        ],
        "advert/half/saw": [
            ("halves", "New at Half Board, the Sea Thrift. She’s pink, she sleeps two and she’s got history."),
            ("halves", "He’ll bring you your breakfast."),
        ],

        // MARK: At the Half Board entry phone, any time after

        "half/why": [
            ("jo", "Why d’you saw them in half?"),
            ("halves", "They burned my dad’s on that slip. They gave him a cheque and a match."),
            ("halves", "I went back with a saw. I could only get the front on the lorry."),
            ("jo", "Which one’s his?"),
            ("halves", "The green one. That one’s not for rent."),
        ],
        "half/monster": [
            ("jo", "You buy a man’s boat in a car park and cut it up."),
            ("halves", "I’m not a monster. I’ve got decking."),
        ],
        "half/full": [
            ("jo", "Have you got any room?"),
            ("halves", "I’ve got half of one."),
        ],

        // MARK: Going back, after clock

        "back/clock": [
            ("dace", "Morning, Jo. I’m painting."),
            ("jo", "Same pink?"),
            ("dace", "He bought nineteen tins. We’re pink till I’m sixty."),
        ],
        "back/clock/hedley": [
            ("jo", "What’s she like to work for?"),
            ("hedley", "She’s docked me twenty pounds for being late."),
            ("jo", "How late?"),
            ("hedley", "Four minutes. I ran the last bit."),
        ],
        "back/clock/door": [
            ("jo", "There’s a mark on the other side of that cupboard door."),
            ("hedley", "That one’s mine. That’s Tuesday. I was on time."),
        ],
        "back/clock/door/two": [
            ("jo", "There’s four now."),
            ("hedley", "One of them’s a Wednesday."),
        ],
        "back/clock/door/all": [
            ("dace", "That’s twenty-seven."),
            ("hedley", "What do I get?"),
            ("dace", "A sixty-fourth. Don’t sell it."),
        ],
        "back/clock/friday": [
            ("jo", "What’s the queue for?"),
            ("hedley", "It’s Friday. I get a hundred pounds, and that’s who I owe it to."),
            ("jo", "What does that leave?"),
            ("hedley", "Last week, a fiver. I bought Treve a pasty."),
        ],
        "back/clock/pencil": [
            ("dace", "Here’s your pencil."),
            ("nance", "Where was it?"),
            ("dace", "Behind my ear."),
            ("nance", "I looked there."),
        ],
        "back/clock/martin": [
            ("jo", "Are you crew now?"),
            ("martin", "I’m not allowed to touch anything. It’s marvellous."),
        ],
        "back/clock/gently": [
            ("dace", "Gently’s charged. You can take it round the yard."),
            ("dace", "There’s a list of walls on the door. Don’t add to it."),
        ],
        "back/clock/fish": [
            ("dace", "That one’s for you. It’s hake."),
            ("jo", "Just hake?"),
            ("dace", "I checked."),
        ],

        // MARK: Going back, after saw

        // They're one at each end of a long saw. You hear it before you see it.
        "back/saw": [
            ("jo", "You’ve got a good rhythm."),
            ("dace", "Nine years."),
            ("hedley", "Are we nearly at the cupboard?"),
            ("dace", "The cupboard’s on my side."),
        ],
        "back/saw/dace": [
            ("jo", "It’s got no front."),
            ("dace", "It’s got an engine, a winch and a kettle. What did the front ever do?"),
        ],
        "back/saw/goes": [
            ("jo", "Does it go?"),
            ("dace", "It goes. It’s square, so it takes its time, and people wave."),
        ],
        "back/saw/hedley": [
            ("hedley", "Welcome to Half Board. Breakfast’s eight till half past."),
            ("jo", "Which one do you do?"),
            ("hedley", "The pink one. I know where everything is. I know where everything isn’t."),
        ],
        "back/saw/tubs": [
            ("jo", "They’ve got you on the hot tubs."),
            ("hedley", "I know my way round a tub."),
        ],
        "back/saw/boots": [
            ("hedley", "Has she still got those boots on?"),
            ("jo", "Yes."),
            ("hedley", "Good. Don’t say I asked."),
        ],
        "back/saw/cake": [
            ("nance", "We cut it down the line. She had the back."),
            ("jo", "Where’s the front?"),
            ("nance", "Half Board sent a van."),
        ],
        // If Jo wouldn't pull over
        "back/saw/cold": [
            ("dace", "Nance, tell Jo the forklift’s broken."),
            ("nance", "She says the forklift’s broken."),
            ("jo", "She’s sitting on it."),
            ("nance", "I only do the messages."),
        ],

        // MARK: Going back, after away

        "back/away": [
            ("print", "PROPERTY OF PENRYN HARBOUR"),
            ("print", "PROPERTY OF HALF BOARD"),
            ("jo", "Why are you still painting her?"),
            ("dace", "She doesn’t know she’s been sold."),
        ],
        "back/away/one": [
            ("jo", "There’s only one padlock."),
            ("dace", "I paid the harbour what he owed. That was theirs."),
            ("jo", "What about the other one?"),
            ("dace", "He’s got a saw. I’ve got Gently."),
        ],
        "back/away/van": [
            ("dace", "There’s a gull on my name."),
        ],
        "back/away/van/give": [
            ("jo", "I’ve brought your van back."),
            ("dace", "There’s a scratch on it."),
            ("jo", "There’s a few."),
            ("dace", "I know. I was being polite."),
        ],
        "back/away/cake": [
            ("nance", "It still says Not Yet. Nobody likes to."),
            ("treve", "I’d give you a fiver for it. For bait."),
        ],
        "back/away/cake/now": [
            ("dace", "You can take that towel off now, Nance."),
            ("nance", "It’s gone hard."),
            ("dace", "So have I. Cut it."),
        ],
        "back/away/martin": [
            ("martin", "She told me about the boat. I did my surprised face."),
            ("jo", "How did it go?"),
            ("martin", "She asked if I needed to sit down."),
        ],
        "back/away/martin/fast": [
            ("martin", "She still does the bell, you know. There’s nothing to practise for."),
            ("martin", "I still come down."),
        ],
        // The payphone's ringing again.
        "back/away/phone": [
            ("hedley", "Hello? Is she there?"),
            ("jo", "She’s painting the boat."),
            ("hedley", "Is she all right?"),
        ],
        "back/away/phone/dace": [
            ("jo", "He wants to know if you’re all right."),
            ("dace", "Tell him yes."),
            ("jo", "She says yes."),
            ("hedley", "She always says that."),
        ],
        "back/away/hedley": [
            ("jo", "How’s retirement?"),
            ("hedley", "There’s no tide. You tie her up, and in the morning she’s where you left her."),
            ("hedley", "I don’t know how people stand it."),
        ],
        "back/away/reg": [
            ("reg", "He’s six inches over my line."),
            ("hedley", "I’ll move her tomorrow."),
            ("reg", "He’s been saying tomorrow for a fortnight."),
        ],
        "back/away/reg/pink": [
            ("reg", "That was a perfectly good green."),
            ("hedley", "This was cheaper."),
        ],
        // If Jo told Halves which coach
        "back/twice": [
            ("jo", "I thought you were on the coach."),
            ("hedley", "I got as far as Carland. There was a man holding up a card with my name on."),
            ("hedley", "I thought, that’s nice."),
        ],

        // MARK: Nine tubs with Gently, once Jo's allowed

        "gently/start": [
            ("dace", "Nine tubs, three by three. No walls."),
        ],
        "gently/wall": [
            ("dace", "That’s one. I’ve written it down."),
        ],
        "gently/many": [
            ("dace", "You’re catching Hedley up."),
        ],
        "gently/none": [
            ("dace", "No walls. That’s you and me."),
        ],

        // MARK: His voicemail, afterwards

        "hello/clock": [
            ("hedley", "This is Hedley. I’m already there."),
        ],
        "hello/saw": [
            ("hedley", "Half Board, Hedley speaking. Would you like a front, or a front?"),
        ],
        "hello/away": [
            ("hedley", "This is Hedley. Leave a message. I’ve got nothing but time."),
        ],

        // MARK: The engraved clock nobody collected

        "voss/card": [
            ("print", "PAID. TO COLLECT. KRASTA."),
        ],
        "voss/plate": [
            ("print", "HEDLEY PASCOE"),
            ("print", "41 YEARS"),
            ("print", "ABOUT TIME"),
        ],
        "time/clock": [
            ("hedley", "‘About time.’ Who put that?"),
            ("dace", "Everybody. There was a vote."),
        ],
        "time/saw": [
            ("hedley", "‘About time.’"),
            ("jo", "Shall I take it back?"),
            ("hedley", "No. Put it where I can see it."),
        ],
        "time/away": [
            ("hedley", "It’s stopped."),
            ("jo", "You have to wind it."),
            ("hedley", "What, every day?"),
        ],

        // MARK: Lot 47, every morning after

        "tub": [
            ("jory", "Lot 47. Blue tub, lid on. We’ve stopped looking."),
        ],
        "tub/whiting": [
            ("jo", "It’s whiting."),
            ("dace", "Just whiting?"),
            ("jo", "I’ve had a good feel round."),
        ],
        "tub/boots": [
            ("jo", "It’s boots. They’re all left ones."),
            ("dace", "There’ll be somebody in Falmouth just as cross as you are."),
        ],
        "tub/cake": [
            ("jo", "It’s a wedding cake. There’s only the one little man on it."),
            ("nance", "How’s he look?"),
            ("jo", "Relieved."),
        ],
        "tub/conger": [
            ("jo", "It’s looking at me."),
            ("dace", "Don’t look back. It’ll think you’re buying."),
        ],
        "tub/pencils": [
            ("jo", "It’s full of pencils."),
            ("nance", "Now you tell me."),
        ],
        "tub/gull": [
            ("jo", "It was a gull."),
            ("nance", "That’s him. That’s the one that had my ling."),
        ],
        "tub/tub": [
            ("jo", "There’s another tub in it."),
            ("dace", "What’s in that one?"),
            ("jo", "A smaller one."),
            ("dace", "Stop there."),
        ],
        "tub/warm": [
            ("jo", "It’s warm."),
            ("dace", "That’s one of Half Board’s. Somebody’s left their trunks in it."),
        ],
        "tub/lobster": [
            ("jo", "It’s him."),
            ("nance", "He’s doing it on purpose."),
        ],
        "tub/paint": [
            ("jo", "It’s pink paint."),
            ("dace", "How many tins?"),
            ("jo", "Twelve."),
            ("dace", "Put the lid back on."),
        ],
        // The last three only after clock.
        "tub/hats": [
            ("jo", "It’s bobble hats. They’re all red."),
            ("dace", "That’s Martin. He worries about my ears."),
        ],
        // His message has changed by then.
        "tub/phone": [
            ("hedley", "This is Hedley. I’m already there."),
            ("dace", "He’s dropped it again."),
        ],
        "tub/hedley": [
            ("hedley", "I wanted to see if I’d gone up."),
            ("jory", "Lot 47. Nine pounds. Eight. Seven."),
            ("treve", "Go on, then."),
        ],

        // MARK: Other people hear about it

        "know/finn": [
            ("finn", "Twenty-seven sixty-fourths of ninety-five thousand. She did that in her head?"),
            ("jo", "In front of a man in a tub."),
            ("finn", "Does she want a job?"),
        ],
        "know/win": [
            ("win", "The number goes down, and they pay you to stop it?"),
            ("win", "I’ve been doing it the wrong way round."),
        ],
        "know/comfort": [
            ("comfort", "I could sell that van. I’d have to do it upwind."),
        ],
        "know/maz": [
            ("maz", "My flowers aren’t going in that van. They’ll land smelling of Friday."),
        ],
        "know/kit": [
            ("kit", "What’s that smell?"),
            ("jo", "Whiting."),
            ("kit", "Is it staying?"),
        ],
        "know/mae": [
            ("mae", "We’re running your boat on page two. What d’you call half a boat?"),
            ("jo", "Which half?"),
        ],
        "know/burdock": [
            ("burdock", "I know that van. It’s the one with its own weather."),
        ],
        "know/kite": [
            ("kite", "I can’t get any lower. It’s all gulls."),
        ],

        // MARK: Second runs

        "again/offer": [
            ("hedley", "Hello? I’m looking for somebody I’ve never met."),
        ],
        "again/a": [
            ("jo", "Is it a blue office?"),
            ("hedley", "Who told you that?"),
        ],
        "again/b": [
            ("jo", "I’ll leave the bung out."),
            ("hedley", "I haven’t said anything about a bung yet."),
        ],
        "again/terms": [
            ("jo", "Lot 47. Three hundred behind the phone. Bay two. Right way up."),
            ("hedley", "Have you been in this office?"),
            ("jo", "It’s Jo, and you’re in all morning."),
        ],
        "again/door": [
            ("nance", "Hold this. I’ll find the"),
            ("jo", "Dace has got it. It’s behind her ear."),
            ("nance", "I’ve looked there."),
        ],
        "again/bay": [
            ("jo", "Morning. Dah-tseh, isn’t it?"),
            ("dace", "Who told you how to say that?"),
            ("jo", "You did."),
        ],
        "again/strap": [
            ("dace", "It’s dripping."),
            ("jo", "Let it."),
            ("dace", "No."),
        ],
        "again/lid": [
            ("jo", "Morning, Hedley."),
            ("hedley", "Morning. You might have said."),
        ],
        "again/rail": [
            ("dace", "Why are you smiling?"),
            ("jo", "It’s a cold morning."),
        ],

        // MARK: Things to read

        "read/book": [
            ("print", "4.50   K. Trembath   Looking"),
            ("print", "5.05   K. Trembath   Buying"),
            ("print", "5.10   H. Pascoe   Just popping out"),
        ],
        "read/walls": [
            ("print", "WALLS HIT WITH GENTLY"),
            ("print", "Hedley, 14"),
            ("print", "Nance, 1 (was pushed)"),
            ("print", "D.K., 0"),
        ],
        "read/phone": [
            ("print", "NEED A DRIVER? ASK FOR JO"),
            ("print", "HEDLEY OWES ME A WINCH"),
            ("print", "HE SAYS FRIDAY"),
        ],
        "read/loan": [
            ("print", "Amount of loan: £37,000"),
            ("print", "Purpose of loan: a kitchen"),
        ],
        "read/names": [
            ("print", "SAY AFTER ME: DAH-TSEH"),
            ("print", "NOT THE FISH. J."),
        ],

        // MARK: - ON SCREEN

        "ui/offer": [
            ("ui", "Penryn quay"),
            ("ui", "Lot 47"),
            ("ui", "Buy one tub of whiting for a man who can’t bid on his own fish."),
            ("ui", "Keep it the right way up."),
        ],
        "ui/clock": [
            ("ui", "Eight o’clock in"),
        ],

        // MARK: Objectives

        "ui/goal/phone": [
            ("ui", "Answer the payphone"),
        ],
        "ui/goal/in": [
            ("ui", "Get into the market, front or back"),
        ],
        "ui/goal/hold": [
            ("ui", "Hold the fish"),
        ],
        "ui/goal/stop": [
            ("ui", "Stop the clock on Lot 47"),
        ],
        "ui/goal/find": [
            ("ui", "Work out which tub it is"),
        ],
        "ui/goal/load": [
            ("ui", "Load the tub at bay two"),
        ],
        "ui/goal/truro": [
            ("ui", "Get the whiting to the Truro coach"),
        ],
        "ui/goal/listen": [
            ("ui", "He’s counting"),
        ],
        "ui/goal/pull": [
            ("ui", "Stop the van"),
        ],
        "ui/goal/open": [
            ("ui", "Open the back doors"),
        ],
        "ui/goal/gate": [
            ("ui", "Hedley, Dace or the phone"),
        ],
        "ui/goal/coach": [
            ("ui", "Get Hedley to the coach"),
        ],
        "ui/goal/step": [
            ("ui", "Ring the bell"),
        ],
        "ui/goal/half": [
            ("ui", "Take Lot 47 to Half Board"),
        ],
        "ui/goal/home": [
            ("ui", "Get to Penryn before eight"),
        ],
        "ui/goal/rail": [
            ("ui", "Stand at button nine"),
        ],

        // MARK: Hints

        "ui/hint/dear": [
            ("ui", "Whatever you don’t spend is yours"),
        ],
        "ui/hint/number": [
            ("ui", "You’ve still got his number"),
        ],
        "ui/hint/upright": [
            ("ui", "Something in there shifted"),
        ],
        "ui/hint/gulls": [
            ("ui", "Fewer fish, fewer gulls"),
        ],
        "ui/hint/hands": [
            ("ui", "Look at their hands"),
        ],
        "ui/hint/fast": [
            ("ui", "The main road’s quicker"),
        ],
        "ui/hint/slow": [
            ("ui", "The other road goes past her house"),
        ],

        // MARK: Prompts

        "ui/do/phone": [
            ("ui", "Pick up"),
        ],
        "ui/do/fish": [
            ("ui", "Take the fish"),
        ],
        "ui/do/press": [
            ("ui", "Stop the clock"),
        ],
        "ui/do/ring": [
            ("ui", "Ring his number"),
        ],
        "ui/do/knock": [
            ("ui", "Knock"),
        ],
        "ui/do/lift": [
            ("ui", "Get on Gently"),
        ],
        "ui/do/bung": [
            ("ui", "Pull the bung out"),
        ],
        "ui/do/speaker": [
            ("ui", "Let Dace hear"),
        ],
        "ui/do/lid": [
            ("ui", "Lift the lid"),
        ],
        "ui/do/pass": [
            ("ui", "Pass her a fish"),
        ],
        "ui/do/hedley": [
            ("ui", "Take Hedley to the coach"),
        ],
        "ui/do/dace": [
            ("ui", "Take them both home"),
        ],
        "ui/do/halves": [
            ("ui", "Sell him Lot 47"),
        ],
        "ui/do/over": [
            ("ui", "Pull over"),
        ],
        "ui/do/bag": [
            ("ui", "Give him his bag"),
        ],
        "ui/do/skim": [
            ("ui", "Take a bit"),
        ],
        "ui/do/hers": [
            ("ui", "Say whose it is"),
        ],
        "ui/do/tell": [
            ("ui", "Tell him which coach"),
        ],
        "ui/do/give": [
            ("ui", "Give Dace her van back"),
        ],
        "ui/do/handover": [
            ("ui", "Hold the phone out to her"),
        ],
        "ui/do/wind": [
            ("ui", "Wind it"),
        ],

        // MARK: Map markers

        "ui/map/phone": [
            ("ui", "Payphone / Penryn quay"),
        ],
        "ui/map/market": [
            ("ui", "Fish market / Penryn"),
        ],
        "ui/map/coach": [
            ("ui", "The coach / Truro"),
        ],
        "ui/map/house": [
            ("ui", "Dace and Martin / Blue door"),
        ],
        "ui/map/half": [
            ("ui", "Half Board / The tin road"),
        ],
        "ui/map/voss": [
            ("ui", "Voss & Son / One clock to collect"),
        ],
        "ui/map/slack": [
            ("ui", "Slack Water / The Marina"),
        ],

        // MARK: Fail cards, title then line

        "ui/fail/treve": [
            ("ui", "Treve pressed first"),
            ("ui", "He does bait. It’ll be minced by nine."),
        ],
        "ui/fail/count": [
            ("ui", "You didn’t stop"),
            ("ui", "Dace did. He’s in hospital, asking what he went for."),
        ],
        "ui/fail/split": [
            ("ui", "The tub’s split"),
            ("ui", "There’s whiting all over the road, and one of them’s swearing."),
        ],
        "ui/fail/van": [
            ("ui", "That was Dace’s van"),
            ("ui", "It had only just been painted."),
        ],
        "ui/fail/arrest": [
            ("ui", "Pulled over"),
            ("ui", "They’ve questioned the whiting. It wants a solicitor."),
        ],
        "ui/fail/open": [
            ("ui", "You left the back open"),
            ("ui", "The bag went first. Then Hedley."),
        ],
        "ui/fail/coach": [
            ("ui", "The coach has gone"),
            ("ui", "It was on time. He wasn’t."),
        ],
        "ui/fail/eight": [
            ("ui", "It’s gone eight"),
            ("ui", "Sold to a man on the telephone. He’s bringing a saw."),
        ],
        "ui/fail/dear": [
            ("ui", "Too soon"),
            ("ui", "{boat} thousand. She could only go to sixty-four."),
        ],
        "ui/fail/dock": [
            ("ui", "Off the end"),
            ("ui", "Gently’s in the harbour. So is Lot 47. It floats."),
        ],

        // MARK: Results

        "ui/done/away": [
            ("ui", "£4,700 and a van with somebody else’s name on it."),
        ],
        "ui/done/twice": [
            ("ui", "£7,050. Same man, twice, before breakfast."),
        ],
        "ui/done/saw": [
            ("ui", "£2,350. The other half’s an expression."),
        ],
        "ui/done/clock": [
            ("ui", "£860, a button, and the run of the yard."),
        ],
        "ui/done/clock/early": [
            ("ui", "£860 and a button. She got the boat. So did the bank."),
        ],
    ]
}
