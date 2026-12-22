// Slipway 98.5: everything said on the station outside Box office.
// CLYDELINKS.md says when each one plays, and what has to be heard first.
// Nothing above "AFTER BOX OFFICE" mentions the raffle, the tickets or 118.
// New voices: dot, shug, beattie and donnie. The rest are already in the game.
// Two of Donnie's lines stop dead with no full stop. He's being cut off.
// 1031 is said "ten thirty-one", and 118 is "a hundred and eighteen".

enum ClydeLinks {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - THE BOAT STORY
        // In this order, once each.

        "hello": [
            ("dot", "This is Slipway 98.5. I’m Dot. I’m the bit in the middle."),
            ("dot", "I did the announcements at the bus station for twenty-six years. You’ll have ignored me."),
            ("dot", "Now I’ve a radio station, on a boat, with one record."),
            ("dot", "Here it is."),
        ],
        "egg": [
            ("beattie", "You’re coming out of my cooker."),
            ("dot", "Have you tried turning it off?"),
            ("beattie", "It is off. How long’s that song?"),
            ("dot", "Three minutes fifteen."),
            ("beattie", "That’s a soft egg. Leave it on."),
        ],
        "crane": [
            ("dot", "Traffic now, from Shug. He minds the big crane. It’s not moved since 1988."),
            ("shug", "There’s a bus."),
            ("dot", "Is it moving?"),
            ("shug", "It was."),
            ("dot", "And that’s the traffic."),
        ],
        "chips": [
            ("dot", "The record’s three minutes fifteen. I’ve timed it, because I’m starving."),
            ("dot", "The chip shop’s two minutes there and two back. That’s four, before anybody’s said ‘vinegar’."),
            ("dot", "This player stacks them, one on top of the other. I’ve never had anything to stack."),
        ],
        "joke/one": [
            ("dot", "Donnie’s on the line. He’s the horn on the record, and he’s got a joke."),
            ("donnie", "A man gets on the Dunoon boat with a herring on a lead."),
            ("dot", "On a lead."),
            ("donnie", "It’s his guide herring."),
            ("dot", "I’ll stop you there, Donnie. That’s the record."),
        ],
        "line": [
            ("dot", "Line two’s ringing. Slipway, hello?"),
            ("dot", "Hello?"),
            ("dot", "Nobody there. They’ve not hung up, though."),
            ("dot", "That’s all right. You stay on as long as you like."),
        ],
        "ladder": [
            ("dot", "I can see your light from here, Shug."),
            ("shug", "I can see yours. I thought you were a buoy."),
            ("dot", "How long does it take you to get down?"),
            ("shug", "Four minutes."),
            ("dot", "Oh. The record’s only three-fifteen."),
        ],
        "run": [
            ("shug", "That’s the record finished, and Dot’s not back. She went for chips."),
            ("shug", "I can see her. She’s at the gates. She’s going well."),
            ("shug", "She’s stopped. There’s a dog."),
            ("dot", "I’m here. I’m fine. I got as far as the postbox."),
            ("shug", "It was a nice dog, though."),
        ],
        "dress": [
            ("dot", "Lost property. When they shut the office, I took the cupboard with me."),
            ("dot", "One wedding dress, left on the 62. It came in on a Monday, so I never liked to ask."),
            ("beattie", "That’s mine. I got off a stop early and had an egg."),
            ("dot", "Do you want it back, Mrs Beattie?"),
            ("beattie", "No. It was a good egg."),
        ],
        "doors": [
            ("dot", "The last bus was my favourite. I could see folk running for it from the office."),
            ("dot", "So I’d say, ‘We apologise for the delay. There’s a fault with the doors.’"),
            ("dot", "There was never a fault with the doors."),
        ],
        "joke/two": [
            ("dot", "Donnie’s back. If you’ve just joined us, there’s a man with a guide herring."),
            ("donnie", "So they get off at the other end, and it’s not Dunoon."),
            ("dot", "Where is it?"),
            ("donnie", "Campbeltown. So he looks down at the herring and he says"),
            ("dot", "Sorry, Donnie. That’s the record."),
        ],

        // MARK: - ADS
        // Dot reads them out the way they were sent.
        // Play "aerial" before any of these except "ad/chips".

        "ad/cornwall": [
            ("dot", "This one’s from Redruth. ‘Pascoe and Son, roofing. We’ll be round dreckly.’"),
            ("dot", "I read out times for twenty-six years, and that isn’t one."),
        ],
        "ad/midlands": [
            ("dot", "‘Tranter’s of Dudley. Chains and anchors. If you can lift it, it isn’t ours.’"),
            ("dot", "Dudley’s nowhere near the sea. That’s how well they work."),
        ],
        "ad/yorkshire": [
            ("dot", "This one’s from Skipton, and they’ve paid by the word."),
            ("dot", "‘Walls.’"),
            ("shug", "Would that be dry stone?"),
            ("dot", "That’d be extra."),
        ],
        "ad/highlands": [
            ("dot", "‘The Inverbrochan Hotel. Eleven rooms. No television. There’s a hill.’"),
            ("dot", "‘Dinner’s at six. Mountain rescue’s at nine.’"),
        ],
        "ad/orkney": [
            ("dot", "‘Flett’s Hats, of Stromness. Guaranteed to stay on your head.’"),
            ("dot", "‘We’ve a second shop in Norway, for when they don’t.’"),
        ],
        "ad/ulster": [
            ("dot", "‘McWhirter’s of Ballymena. Tractors, balers and wee combine harvesters.’"),
            ("dot", "‘Every one comes with a wee receipt, and a wee bag.’"),
            ("shug", "What size is the bag?"),
        ],
        "ad/scilly": [
            ("dot", "‘For sale on Bryher. One wheelbarrow, one careful owner. You’ll know him.’"),
            ("dot", "‘He’d like to borrow it on Saturday.’"),
        ],
        "ad/firth": [
            ("dot", "‘Dolphin trips from Cromarty. If you don’t see one, the next trip’s free.’"),
            ("dot", "‘Mr Ross has been out forty-one times.’"),
            ("dot", "‘We don’t think he’s looking.’"),
        ],
        "ad/penny": [
            ("win", "The Penny Bank, Truro. You put your money in, and it goes along a bit."),
            ("dot", "And do you get it back?"),
            ("win", "It makes a lovely noise."),
        ],
        "ad/chips": [
            ("dot", "And a local one. ‘The Basin Fryer. Fish suppers, two minutes from the quay.’"),
            ("dot", "‘We can see you, Dot.’"),
            ("dot", "That’s not an advert. That’s cruelty."),
        ],

        // MARK: - ANY TIME
        // Safe before Box office and after it. Most of these wait for something to happen.

        "aerial": [
            ("dot", "We’ve had adverts in from Cornwall and Orkney. We’re not meant to reach Paisley."),
            ("shug", "It’ll be the crane. It’s two hundred feet of iron. It’s one big aerial."),
            ("dot", "Does it do you any harm?"),
            ("shug", "My flask knows all the words."),
        ],
        "plays": [
            ("dot", "About the sixth time, you stop hearing the tune and start hearing the bass."),
            ("shug", "I’m on to the glasses. There’s somebody in there having a great night."),
            ("dot", "Is there?"),
            ("shug", "Every time."),
        ],
        "rain": [
            ("dot", "Is it raining, Shug?"),
            ("shug", "It is up here. It’ll be with you in a second."),
        ],
        "rattle": [
            ("dot", "If your car’s making a noise it wasn’t making this morning, turn us up."),
            ("dot", "That’s most of what we’re for."),
        ],
        "passing": [
            ("shug", "There’s a car going by your boat with us on."),
            ("dot", "How can you tell?"),
            ("shug", "They’re nodding."),
            ("dot", "Give them a wave."),
            ("shug", "I have. They’ve not looked up."),
        ],
        "flask": [
            ("shug", "I’m getting the police through my flask."),
            ("dot", "What do they want?"),
            ("shug", "They’ve lost a car."),
            ("dot", "I’ll look in the cupboard."),
        ],
        "ferry": [
            ("dot", "If you’re just off a boat, the road’ll feel as if it’s moving. Give it ten minutes."),
            ("dot", "If it’s still moving after that, you’re still on the boat."),
        ],
        "night/late": [
            ("dot", "If you’re going home to somebody, they’ll be listening for the car. They’ll say they weren’t."),
            ("dot", "If you’re going home to nobody, there’s no rush. I’m on till morning."),
        ],
        "night/parked": [
            ("dot", "If you’ve pulled up and you’re still sitting there listening, that’s fine."),
            ("dot", "The house’ll keep."),
        ],
        "night/there": [
            ("beattie", "Are you there?"),
            ("dot", "I’m here, Mrs Beattie. Is it too loud?"),
            ("beattie", "No. I only wanted to know you were on."),
        ],
        "night/dawn": [
            ("dot", "It’s getting light. If you’ve not been to your bed, it still counts as yesterday."),
            ("dot", "So if there’s somebody you said you’d ring, you’re not late yet."),
        ],

        // MARK: - AFTER BOX OFFICE
        // Everything from here on needs the job done and the boat story heard.

        // MARK: The second record

        // Turn the music down for real after Dot's first line.
        "caller": [
            ("dot", "You’re on Slipway, caller. Could you turn your radio down?"),
            ("jo", "Sorry. It’s Jo. I left a parcel on your gangplank."),
            ("dot", "Is it chips?"),
            ("jo", "It’s a record. It’s the band, from the night I did the desk."),
        ],
        // The next two plays run back to back, with no talking between them.
        "two": [
            ("dot", "We’ve two records now. They’re the same song, but I can stack them."),
            ("shug", "That’s six and a half minutes. You could get your chips."),
            ("dot", "You could get down your ladder."),
            ("shug", "I could, aye."),
            ("dot", "Anyway. Here’s both of them."),
        ],
        "fork": [
            ("dot", "I got chips. I was back with a minute to spare."),
            ("shug", "How were they?"),
            ("dot", "Lovely. He asked me how many forks."),
            ("shug", "What did you say?"),
            ("dot", "Just the one."),
        ],

        // MARK: If Jo read out 118

        // Leave two seconds of nothing before the last line. That's him talking.
        "loud/line": [
            ("dot", "Line two’s ringing. Hello, you. You stay on as long as you like."),
            ("rafferty", "It’s Mrs Rafferty. He’s here with me. He wants to thank you for the company."),
            ("dot", "Put him on, then."),
            ("rafferty", "That was him."),
        ],
        "loud/ticket": [
            ("dot", "Somebody’s put half a raffle ticket through my porthole. 1031."),
            ("beattie", "And we all know what that means now. Who’s got the other half?"),
            ("dot", "Nobody’s said. You’re very quiet, Shug."),
            ("shug", "There’s a bus."),
        ],
        "loud/who": [
            ("beattie", "I’ve been asking round about your ticket. It’s not the butcher and it’s not the bank."),
            ("dot", "You don’t have to do that, Mrs Beattie."),
            ("beattie", "I’ve tried everybody at ground level. It must be somebody higher up."),
            ("shug", "There’s another bus."),
        ],
        "loud/shug": [
            ("shug", "Dot. That other half."),
            ("dot", "What about it?"),
            ("shug", "A pigeon brought it. It’s been pecked, but you can read the number."),
            ("dot", "Say it, then. There’s only the whole of Glasgow listening."),
            ("shug", "1031."),
        ],

        // MARK: If Jo gave her the docket

        "quiet/line": [
            ("dot", "Line two spoke. He said, ‘Has anybody got 118?’"),
            ("shug", "What did you tell him?"),
            ("dot", "I said that was the airport bus, and they took it off in 1994."),
            ("shug", "And what did he say?"),
            ("dot", "He said he’d wait."),
        ],
        "quiet/pressure": [
            ("beattie", "I’m ringing about the man who’s after 118. That’s my blood pressure."),
            ("dot", "Is it?"),
            ("beattie", "The top one. He can have it."),
        ],
        "quiet/drums": [
            ("rafferty", "I’ve a message for the man on line two."),
            ("dot", "Go on, Mrs Rafferty."),
            ("rafferty", "Tell him to listen to the drums."),
            ("dot", "Is that it?"),
            ("rafferty", "It’s three minutes fifteen of it."),
        ],
        "quiet/ticket": [
            ("dot", "Somebody’s put half a raffle ticket through my porthole. 1031. There’s no note."),
            ("shug", "I got one of those. A pigeon brought it."),
            ("dot", "What number’s yours?"),
            ("shug", "1031."),
            ("dot", "That’ll be a misprint."),
        ],
        // Only after "again/quiet/pen" in Box office.
        "quiet/found": [
            ("dot", "Line two’s hung up. He’s never hung up."),
            ("shug", "Did he say why?"),
            ("dot", "He said his bus came."),
        ],

        // MARK: Ten thirty-one, after either

        "ten": [
            ("dot", "1031’s not a number, it’s a time. It was the last bus to Greenock."),
            ("shug", "Did you ever get it?"),
            ("dot", "I was always the one reading it out."),
            ("shug", "I could be down for that. Ten thirty-one, on the dot."),
            ("dot", "Don’t you start."),
        ],
        // 22:31 by the game's clock.
        "held": [
            ("dot", "It’s ten thirty-one, and Shug’s only halfway down. I can see him hurrying."),
            ("dot", "We apologise for the delay to the ten thirty-one. There’s a fault with the doors."),
            ("dot", "Take your time, Shug."),
        ],
        // Shug's in the room with her now, not on the phone.
        "stack": [
            ("shug", "Hello, Dot."),
            ("dot", "Hello, Shug. You’re shorter than I thought."),
            ("shug", "I’m usually two hundred feet up."),
            ("dot", "That’s both records on. Nobody touch anything."),
            ("shug", "I know a short cut."),
        ],
        "gone": [
            ("beattie", "Dot? It’s gone straight on to the other one. Are you not there?"),
            ("beattie", "Good."),
            ("beattie", "That’s my egg hard, mind."),
        ],
        // Both records have run out. Leave five seconds of nothing first.
        "herring": [
            ("donnie", "Hello? Is it just me? Right. So the guide herring’s taken him to Campbeltown."),
            ("donnie", "And the man says, ‘You told me you knew the way.’ And the herring says"),
            ("dot", "You told me you knew the way!"),
            ("shug", "I’ve only ever seen it from above."),
            ("donnie", "That’s nearly what the herring says."),
        ],
        "forks": [
            ("beattie", "Did you get your chips?"),
            ("dot", "We did. He asked us how many forks."),
            ("beattie", "And what did you say?"),
            ("shug", "Two."),
        ],
        "voice": [
            ("dot", "The night we got lost, we ended up at the bus station. It’s a machine now, but it’s my voice."),
            ("shug", "It said there was a fault with the doors."),
            ("dot", "There was nothing wrong with the doors. There was a boy running for it."),
            ("dot", "The driver’s got a button."),
        ],

        // MARK: From then on

        "after/under": [
            ("beattie", "Underneath! He’s only ever seen it from underneath!"),
            ("dot", "Who has, Mrs Beattie?"),
            ("beattie", "The herring. I’ve just got it."),
        ],
        "after/traffic": [
            ("dot", "And now the traffic, from Shug, who’s on the boat."),
            ("shug", "I can’t see any of it from here."),
            ("dot", "What can you see?"),
            ("shug", "The kettle."),
        ],
        "after/wave": [
            ("beattie", "The big crane moved this morning. I dropped an egg."),
            ("dot", "It’s not moved since 1988. What were you doing, Shug?"),
            ("shug", "Waving. You’d never have seen my hand."),
        ],
        "after/dress": [
            ("beattie", "That wedding dress, Dot. Is it still in your cupboard?"),
            ("dot", "It is. Do you want it back after all?"),
            ("beattie", "No. I’m only saying it’s there."),
        ],
    ]
}
