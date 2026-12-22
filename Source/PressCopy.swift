// THE WRAPPER. All the copy, and nothing but copy.
// INK.md says when to print each piece and what the hints lead to.
// Heads are typed in capitals. Everything else is sentence case.
// Paragraphs are split with a single \n.

struct Scoop {
    let key:String
    let area:String
    let kicker:String
    let head:String
    let deck:String
    let body:String
}

enum PressCopy {
    static let stories:[Scoop]=[
        jobsSouth,jobsNorth,jobsLast,
        streetTrouble,streetKind,
        localSouth,localNorth,localFar,
        smallAnywhere,smallSouth,smallNorth,smallSale,
        tips
    ].flatMap{$0}
}

// MARK: Jobs 0 to 6

private extension PressCopy {
    static let jobsSouth:[Scoop]=[
        Scoop(
            key:"job/0",
            area:"lizard",
            kicker:"Lost property",
            head:"ONE PAIR OF GLOVES, 41 OWNERS",
            deck:"Van driver sought. He took a stranger home to Wick, charged nothing and went without them.",
            body:"Half the country’s looking at its hands this week. A tape broadcast from the Lizard had a woman on it, ringing from Wick, who said to tell the lad in the van he’d left his good gloves.\nForty-one people have told us they’re theirs. She’s let us know what’s sewn inside the left one, so we’ve been asking. So far we’ve had ‘a hole’, ‘a hand’ and a very long silence from a man in Mullion.\nThe lift was free, all the way to her door. Somebody has since sent a bill for it. They haven’t rung about the gloves."
        ),
        Scoop(
            key:"job/1",
            area:"truro",
            kicker:"Truro crime desk",
            head:"STOLEN: ONE SET OF BOOKS",
            deck:"The firm can’t describe them, won’t describe them and would like them back.",
            body:"A Truro recovery firm has reported a burglary and would rather not say what’s gone.\n‘Accounts,’ said the man at the door. We asked which ones. He said the usual ones. We asked if he could describe them and he said not without somebody present.\nTheir night bookkeeper had given them a fortnight’s notice that evening. He got ten minutes and a cardboard box for his mug.\n‘It was a big box, for a mug,’ said a woman across the lane. ‘I did wonder what was keeping it company.’\nAnyone who’s seen a set of accounts is asked to ring the firm, who’ll want to know what you read."
        ),
        Scoop(
            key:"job/2",
            area:"west",
            kicker:"Club results",
            head:"PHEASANT NINTH ON THE PLAIN",
            deck:"Club’s timing camera was put up for a courier. It’s clocked everything else as well.",
            body:"The courier’s time is official: fastest thing across the plain since the last bus.\nThat leaves the rest of the list, which the club has pinned up in the village hall because it can’t stop looking at it. A horsebox is fourth. The vicar’s twelfth and has asked for a recount. Ninth is a cock pheasant, downhill, with the wind behind him.\n‘He’s never raced before,’ said a marshal.\nThe bird’s since been seen standing next to the gate at about the same time each evening. He may just like the gate, but somebody’s put a little flag out."
        ),
        Scoop(
            key:"job/3",
            area:"mk",
            kicker:"Round the estates",
            head:"OUR HUM IS BACK",
            deck:"Two green cabinets have been mended and nine streets have finally had some sleep.",
            body:"The council has a file on the hum. It’s four inches thick and it’s all complaints. Then a relay failed, the hum stopped, and the council had to start a second file.\n‘You don’t hear it till it’s not there,’ said a woman off H8. ‘Then you hear everything. I heard the fridge. I heard next door’s fridge. I’ve been married twenty-four years and I’d no idea he did that with his teeth.’\nSomebody on foot, with a bag of fuses, put it right and left without a docket. The council would like to thank them and also see some identification."
        ),
        Scoop(
            key:"job/4",
            area:"yorkshire",
            kicker:"River Street, Sheffield",
            head:"KELHAM CRANE MOVES AGAIN",
            deck:"Eight old men were at the fence before it stopped. None of them had rung each other.",
            body:"It ran for about four minutes. There’s a whine as it takes the weight and a clunk where the wheel crosses a joint, and you could hear both of them over the river.\nThey stood along the fence with their hands in their pockets. One had come out in his slippers. He’d driven it for twenty-two years.\n‘Whoever that was, they were snatching it,’ he said. ‘You want to let it come to you.’\nAn orange car left the yard shortly afterwards at some speed. Police have appealed for witnesses. All eight say they were looking at the crane."
        ),
        Scoop(
            key:"job/5",
            area:"cumbria",
            kicker:"After the water",
            head:"WHOSE BABY IS THIS?",
            deck:"The river’s out of the houses. The photographs are drying in the chapel and need claiming.",
            body:"The pumps got their generator and the river’s gone back where it lives. What it got into is on washing lines in the chapel, pegged up by the corners.\nThere are about three hundred. Weddings, mostly, and dogs. A lot of the faces have gone but people know them by the wallpaper.\nMrs Tolson came in for her own and stopped two hours, naming everybody else’s. ‘That’s not a smudge,’ she told one lad. ‘That’s your grandad’s hat.’\nOne’s still up. A baby, laughing, in a zinc bath. Nobody’s claimed it. The chapel’s open till somebody does."
        ),
        Scoop(
            key:"job/6",
            area:"highlands",
            kicker:"Road report",
            head:"NINE CARS STUCK, ALL DELIGHTED",
            deck:"Somebody drove from Blair to the summit at fifty-one. Then the deer came down.",
            body:"The forestry had asked for quiet so the herd could settle. One driver took them at their word and kept under fifty-two all the way up, with everybody else behind.\n‘I was livid till about Dalnacardoch,’ said the second car. ‘Then I saw the hinds. I’ve driven that road since I was eighteen and I’d have told you there weren’t any.’\nThere were thirty or so, close enough to hear them pulling the grass.\nBy the summit people had their windows down and somebody was passing shortbread back along the queue. The ninth car got none and has written to us about it."
        )
    ]
}

// MARK: Jobs 7 to 13

private extension PressCopy {
    static let jobsNorth:[Scoop]=[
        Scoop(
            key:"job/7/confession",
            area:"all",
            kicker:"An apology",
            head:"WE TOOK HIS MONEY TOO",
            deck:"Nel Penrose said it out loud, with her own name first. The Wrapper would like to go second.",
            body:"She went on air from Dunnet Head and said she’d signed the first false slip for Vane Recovery, because he was paying the rent on the mast. She gave her full name and there was no music under it.\nSo here’s ours. Vane took half a page in this paper every week for six years. WE’LL GET YOU HOME, it said, with a smiling lorry. Two readers wrote to us about their bills. We sent them the rate card for small ads.\nWe’ve got both letters here. We’re going round to see them tomorrow, and we’ve rung first.\nIf there are more of you, come in. You won’t be shown a rate card."
        ),
        Scoop(
            key:"job/7/press",
            area:"all",
            kicker:"A recommendation",
            head:"GO AND BUY THE LARNE LATE",
            deck:"Not our usual advice. They’ve got the Vane story and we had one of the invoices in a drawer.",
            body:"It’s all there. The free lifts, the bills that followed them, and a signature that turns up on every one. His picture’s on the fold, so if you squeeze the paper he nods.\nA reader brought us her invoice two winters ago. £310, for a lift she’d had off her own nephew. We said it was a good one and put it in the drawer for a quiet week.\nWe don’t get quiet weeks. We get weeks where nobody opens the drawer.\nShe’s had it back now, with an apology stapled to it. The Larne Late is a pound. The sofa’s on page nine and it’s still available."
        ),
        Scoop(
            key:"job/7/collect",
            area:"all",
            kicker:"From the Wick desk",
            head:"MR VANE’S CHAIR IS READY",
            deck:"Mags asked him to come to Wick in person. The town’s put a chair out for him.",
            body:"It’s in the window of the hall, facing the road. Straight back, no cushion.\nMags said it live on the radio, first name only. For six hundred and forty pounds, she’d like to see him in person. There were twelve people behind her with the same sort of bill.\nThere’s a rota now. Somebody’s there from ten till the last bus, with the papers laid out. Mags does every day but Wednesday, which is bowls.\n‘He’ll get a cup of tea,’ she says. ‘I wouldn’t have anybody come all this way and not get a cup of tea. Then he’ll get the rest of it.’"
        ),
        Scoop(
            key:"job/8",
            area:"belfast",
            kicker:"The other paper",
            head:"OTHER PAPER TURNS UP",
            deck:"The Larne Late’s press jammed and we sent a card. Somebody else took the last bundle up.",
            body:"We’ll be big about this. The Larne Late came out, it came out on time, and people read it. There’s a woman in Larne has hers in a plastic folder.\nWe’d heard their press had jammed and we were very sorry. One of us did a wee dance and he’s been spoken to.\nThen some courier takes the last bundle up the road and carries it in by hand. By lunchtime the whole town was on page three. We’re told it’s invoices. We’re told it’s very good.\nOurs had the tide times in it. Nobody’s been on the phone about the tide times."
        ),
        Scoop(
            key:"job/9",
            area:"orkney",
            kicker:"Clarification",
            head:"THIS IS NOT WENDY",
            deck:"Harbour Radio’s valve is mended and the rest of last week’s warning can now be read out.",
            body:"The warning was that there was a whale near the slip. The valve went in the middle of it. What Kirkwall heard was that there was a Wendy on the slip, forty feet long, and a fair crowd went down with binoculars. One man took flowers.\nThe replacement is older than the van that brought it. It came over the barriers sitting upright, with a belt on.\nThere is a Wendy. She keeps hens on Hoy and she’s five foot one. She’s had fourteen calls asking if she needs to be kept wet.\nThe whale was left in peace and went home when it was ready. Wendy would like the same."
        ),
        Scoop(
            key:"job/10",
            area:"lizard",
            kicker:"Heritage",
            head:"LEAVE THE LIMP ALONE",
            deck:"An engineer’s offered to cure the wheel at Wheal South. He’s been asked very nicely not to.",
            body:"You’ll have heard it on 95.7 by now. Clank, clank, clank, nothing, clank. The man who greased that wheel missed the same tooth every week for years, and it’s limped ever since.\nAn engineer, retired down here, has offered to put it right for nothing. He can’t understand the letters he’s getting.\n‘My husband proposed in that gap,’ wrote one woman. ‘It’s just long enough to say yes.’\nThe greaser’s daughter has asked for the wheel to be left as he left it.\nThe Truro bells are on the same tape, with a chair being pushed back in front of them. That’s staying as well."
        ),
        Scoop(
            key:"job/11",
            area:"mk",
            kicker:"Arts review",
            head:"TROLLEY, WITH ROUNDABOUTS",
            deck:"Fifteen roundabouts, one continuous line and no rubbing out. Our critic went to see it.",
            body:"The lap, as drawn by the car’s own tracker, is a shopping trolley. There are the wheels, there’s the handle, and there’s the place on H6 where the artist goes past twice.\nIt’s a firm line and a little cross. It wobbles once, at a corner where I’m told there was a learner.\nPeople will say it’s only a map of somebody going round in a hurry. I stood in front of it for ten minutes and I could hear the coin in the slot.\nThe driving instructor who watched it all from the bridge was at the opening. She gave it four minors.\nIn the library, by the fire notice."
        ),
        Scoop(
            key:"job/12",
            area:"scilly",
            kicker:"Airfield news",
            head:"FLOWERS TAKE CO-PILOT’S SEAT",
            deck:"Thirty bunches made the wedding, belted in up front, with a good view of the sea.",
            body:"They got there. The hold was full of somebody’s outboard, so they went up front with the belt across. The pilot says they were good company, didn’t touch anything and only leaned on the bends.\n‘You don’t usually hear how they got on,’ said the grower. ‘You cut them, you bunch them, they go over there and that’s the last of it.’\nThis time there’s been a postcard. It’s the bride, from the back, with the whole lot in her arms.\nIt’s up in the packing shed between the tide table and the calendar. He straightened it twice while we were in there."
        ),
        Scoop(
            key:"job/13",
            area:"scilly",
            kicker:"Out on the water",
            head:"MONSTER TURNS OUT TO BE CHAIN",
            deck:"The noise under the tide is a buoy’s mooring. The tea towels had already been printed.",
            body:"It goes about as low as you can hear and it moves with the current. Somebody took the launch out and got three readings, and it’s the chains, dragging and lifting under the buoys. They’ve been at it for years.\nBy then we’d rather gone ahead with a monster. The school had drawn it. The bakery had a bun with eyes. A guest house had put its prices up.\nThe bun’s staying. The baker says people like the eyes.\nJoss, who heard it first, had been hoping for tentacles. Joss is still barred from the launch for putting the football on the harbour frequency. It did go to penalties."
        )
    ]
}

// MARK: Jobs 14 to 19

private extension PressCopy {
    static let jobsLast:[Scoop]=[
        Scoop(
            key:"job/14",
            area:"mk",
            kicker:"At the pictures",
            head:"RUN THAT BIT AGAIN",
            deck:"The second half got to the courtyard by bicycle. Somebody in row three knew somebody in it.",
            body:"They’re old films with ordinary people in them, so it was going to happen. About a minute in, somebody in row three stood up and said a name.\nThe projectionist stopped it and ran it back. It’s eleven seconds. They come in on the left, look up, and go out again. Everybody in that courtyard sat and watched it nine times, and nobody asked about the rest of the film.\n‘I’d still got the face,’ said row three afterwards. ‘I’d forgotten the walk.’\nThere’s a show most nights. It’s free, and you’ll want a cushion."
        ),
        Scoop(
            key:"job/15",
            area:"yorkshire",
            kicker:"Letters",
            head:"SEATS WERE A DISGRACE",
            deck:"A reader writes about the last bus to Steel End, and wishes it noted that he made the train.",
            body:"I’ve written to you before about seats. These were worse.\nI was last out, as I always am, and I don’t run these days. The driver had the doors open and sat there. Nobody pipped. Nobody looked at a watch. I was a good four minutes getting to it, and when I got on, somebody had kept me the one by the heater. It’s got a spring in it.\nI’ve watched that bus go without me more times than I’ve told my wife.\nThe train was also poor.\nF., Steel End"
        ),
        Scoop(
            key:"job/16",
            area:"mk",
            kicker:"Motoring",
            head:"CRUSHED CAR SEEN ON V4",
            deck:"It’s been a cube for two years, according to the paperwork. The paperwork’s been looked at.",
            body:"The slip said one red Midge, crushed, and it was signed by the owner’s own sister, who runs a salvage yard. They hadn’t spoken since.\nThis week the Midge was seen on the back of a recovery lorry, in one piece, wearing somebody else’s plate. A courier followed it and came back with the slip. It isn’t the sister’s signature. It isn’t even close.\nThe two of them live nine minutes apart. Neighbours say one stood on the other’s step for quite a while with her hand up to knock.\nWe asked what was said when the door opened. ‘Mind your own,’ they told us, both at once."
        ),
        Scoop(
            key:"job/17",
            area:"truro",
            kicker:"Little Ope",
            head:"FLAT SIX TAKES THE CALL",
            deck:"The Penny Bank’s alarm still rings at the old police station. It’s been flats for years.",
            body:"‘I’d a toothbrush in,’ said the man at flat six. ‘The bell’s over my airing cupboard. It’s the size of a dinner plate. I rang the proper police and said there was a robbery at the Penny Bank. They said, how do you know? I said, I’m the police station.’\nBy the time anybody got to Little Ope the strongroom was open and the place was quiet. One neighbour had heard a noise and turned over.\nWin Hocking, who owns it, wasn’t as upset as you’d expect. We asked what had been taken.\n‘Nothing of mine,’ she said, and she asked if they’d shut the door behind them."
        ),
        Scoop(
            key:"job/18",
            area:"glasgow",
            kicker:"Nights out",
            head:"BOX OFFICE GOES, QUEUE DOESN’T",
            deck:"A red cab with a ticket window in it went missing from Platers’ Hall. It’s home now.",
            body:"There’s only one box office in the city with a gearstick. It went missing from Platers’ Hall, turned up in the old tram works, and a courier drove it home with somebody in the mirror the whole road.\nThere were fourteen folk at the empty kerb when it came round the corner. They’d been queuing since it went. ‘We thought it was away for its dinner,’ said the woman at the front.\nThe band went on late. The floor was bouncing by the second number and a man lost his teeth to it. They’ve been handed in.\nWe’ve been asked not to go on about the raffle."
        ),
        Scoop(
            key:"job/19/pitch",
            area:"mk",
            kicker:"Reunions",
            head:"31 OF THE LAST TWO",
            deck:"Every owner was told there was one other. This week they met it, on every roundabout.",
            body:"They came out in their dressing gowns because the alarm had gone, and there it was, the other one. Then there was another other one.\nFor thirty years each of them had kept a Cairn Six under a cover, because the man on the works gate had said it was one of the last two. He’d said it to all of them.\n‘I used to think about whoever had the other one,’ said a man off V7. ‘I used to hope they were all right.’\nHe’s now met twenty-nine of them. There’s going to be a picnic. They’re looking for a field with a good wide gate."
        ),
        Scoop(
            key:"job/19/marina",
            area:"mk",
            kicker:"Letters",
            head:"I SAW THE OTHER ONE",
            deck:"A reader has seen the only other car in the world like theirs, and has a message for it.",
            body:"Please leave my name off. I’ve got one of the last two Cairn Sixes in the world. It’s been under a cover for thirty years and I’ve often wondered who had the other.\nThis week it came past my window, going like the clappers. I went out in my dressing gown and waved. If that was you, yours has faded a bit but she sounded lovely. Mine’s well. I just wanted you to know somebody’s got it.\nThe editor writes: It’s been a heavy postbag. We’ve read them all, we’ve done the sum, and this is the one we’re printing."
        ),
        Scoop(
            key:"job/19/sell",
            area:"mk",
            kicker:"Stolen",
            head:"THEY LEFT THE COVERS",
            deck:"Only one sort of car is going. None of the owners had told the neighbours they’d got one.",
            body:"It’s a drive or two a night. You go out in the morning and the cover’s flat.\nOne man went out with his bucket on Sunday, the same as ever. He washed the drive.\nWe asked a dealer what an old Cairn Six would fetch. Three hundred pounds, he said, if you found somebody who wanted it. We put that to a woman off V7 who’s had hers since she was married. She said that sounded about right for the car.\nThen she asked if we’d seen it. We said we hadn’t, and she gave us a photograph in case."
        ),
        Scoop(
            key:"job/19/keep",
            area:"mk",
            kicker:"Small ads, one morning",
            head:"WANTED: ONE BLUE ESTATE",
            deck:"Three people came to the counter within the hour. We’ve set them next to each other.",
            body:"CAIRN SIX, kingfisher blue. Borrowed and not brought back. You know who you are, and I know you can’t park. Come in for a cup of tea. C., H5\nCAIRN SIX. If you’ve got her, the passenger door wants lifting as you shut it. Let her warm up before you ask her for anything. No need to ring. R., the booth\nCAIRN SIX, the last. I will pay. I don’t need an explanation. I.L.\nAnd this came in the post:\nSEEN. Blue estate, going well. Followed it for a bit. No further action. B."
        ),
        Scoop(
            key:"job/19/wrong",
            area:"mk",
            kicker:"Stolen",
            head:"DILYS IS ON THE BUS",
            deck:"Somebody’s had her car, her cushion and a week’s shopping. She’s started with the shopping.",
            body:"‘There was a nice bit of ham in it,’ said Dilys, ‘and it wants eating by Thursday.’\nThe car’s done 14,206 miles, most of them to the shops. She’d crocheted the cover on the wheel because it’s cold of a morning, and the cushion’s so she can see out.\nShe’s getting the bus for now. There’s a car on a forecourt on H5 that’s just like it, and she’s been to look at it twice.\n‘It must be the other one,’ she told us. ‘Somebody’s looked after it ever so well.’"
        )
    ]
}

// MARK: Seen in the street, the trouble

private extension PressCopy {
    static let streetTrouble:[Scoop]=[
        Scoop(
            key:"street/hotwired",
            area:"all",
            kicker:"Taken without asking",
            head:"KEEP THE CAR, SEND THE LIST",
            deck:"A stolen car’s owner only wants one thing back. It’s in the driver’s door, under the de-icer.",
            body:"The man whose car went this week says you can have it. It pulls to the left and the heater only does ankles.\nWhat he’d like is the shopping list. It says eggs, string, something for Sunday, and then NOT THE CHEAP BIN BAGS, underlined twice.\n‘It’s my wife’s writing,’ he said. ‘I’ve got letters, I’ve got cards. That’s the only one where she’s telling me off.’\nPost it to this paper. You don’t need a stamp. We’ll pay the difference, and we won’t look at the postmark."
        ),
        Scoop(
            key:"street/bus",
            area:"all",
            kicker:"Missing person, found",
            head:"SLEPT THROUGH THE WHOLE THING",
            deck:"Somebody stole a bus. They won’t have known there was a man on the back seat.",
            body:"He’s five foot two and he was lying down, which is how you missed him.\nHe tunes pianos, and he’s caught that bus home every night for twenty-eight years. He’d never once seen the far end of the route. He woke up well past it. There was a view.\nHe had a walk about, he had some chips, and a woman he’d never met showed him her allotment. He rang his sister at nine to say where he was, and she said, where?\n‘Smooth driver,’ he told us. ‘Better than the usual.’\nHe’s asked the bus company if it could be arranged again, for a Wednesday."
        ),
        Scoop(
            key:"street/helicopter",
            area:"all",
            kicker:"Above your house",
            head:"HELICOPTER FINDS TORTOISE",
            deck:"It was up there looking for a car. It never found the car. It found nearly everything else.",
            body:"The searchlight went over about two hundred back gardens. The police say the driver got away. Residents say they’ve no complaints.\nIt turned up an earring, three footballs and Monty, a tortoise, who’s been missing since April and hadn’t got as far as the gate. It also lit up two people in a parked car who’d each told somebody they were at badminton.\nAnd it stopped for a moment on Mr Ellery, sitting on his flat roof in his coat. He’s been going up there most nights since he’s been on his own.\nNobody knew. He’s been asked round to three different houses for his tea."
        ),
        Scoop(
            key:"street/v8",
            area:"mk",
            kicker:"Car Park 4",
            head:"MAN LOOKS UP FROM SANDWICH",
            deck:"A car went up a low-loader’s ramps, over its cab and down onto the verge. He was on the verge.",
            body:"‘I’d had the egg and I was starting on the ham,’ said the man from Parks, who was on the grass by the V8 exit. ‘It went dark. I looked up and I could see somebody’s sump.’\nIt came down a bus length past him and drove off indicating.\nThe maths class at the school off H7 has worked it out. Under 28 miles an hour you don’t clear the cab. Over 36 you don’t want to be in it. ‘In between,’ wrote one pupil, ‘it’s brilliant,’ and got nine out of ten.\nThe council’s put up the only sign it had. It says NO BALL GAMES."
        ),
        Scoop(
            key:"street/barrier",
            area:"mk",
            kicker:"Deaths",
            head:"SUDDENLY, AT CAR PARK 4",
            deck:"The barrier, which went up and down for fourteen years, has done something else.",
            body:"BARRIER, of the H6 exit, after a long life of being leaned on. It went up and it came down, and this week it went forty feet into a flower bed.\nIt never lifted for anybody without a ticket, except the once, and that was a hearse.\nIt leaves a post.\nFamily flowers only, as it’s already got some. There’ll be a few words by the booth at a quarter past six.\nA new one’s been ordered. It’s a different red, and we’d ask people not to remark on it in front of the post."
        ),
        Scoop(
            key:"street/valet",
            area:"mk",
            kicker:"Motoring",
            head:"OUT FOR TWELVE MINUTES",
            deck:"It spent thirty years under a cover. Its first drive out ended at the second roundabout.",
            body:"His daughter had been on at him to get it out and enjoy it. So he did the tyres, put his good jacket on and took it round the block, in the traffic.\n‘I think they asked me nicely,’ he said, ‘but I’d got the window shut. I was keeping the smell in.’\nHe’d like whoever has it to know that second gear wants a moment, and that it’s never been out in the rain. There’s a tin of travel sweets in the glovebox and you’re welcome to one.\nHe walked home. Four people stopped to offer him a lift."
        ),
        Scoop(
            key:"street/cuffs",
            area:"all",
            kicker:"Before the bench",
            head:"£180 AND A STERN LOOK",
            deck:"This week’s cases, in the order they came in. The heating was off.",
            body:"A COURIER, for driving in a manner. £180. Told the bench it was an emergency. Asked what kind, said it wasn’t over yet.\nA MAN, for singing in a library. Asked what he’d been singing, showed them. Warned.\nTWO BROTHERS, for moving a neighbour’s greenhouse six inches. They’ve to move it back, and he’s to say thank you.\nA WOMAN, 88, for riding a mobility scooter through a wedding. Dismissed. The bride spoke up for her.\nThe arresting officer in the first case has asked if he can have the form framed."
        ),
        Scoop(
            key:"street/blackout",
            area:"all",
            kicker:"Street lighting",
            head:"STREET MEETS IN THE DARK",
            deck:"When the lamp post went over, a dozen doors opened. It turned out there were people in them.",
            body:"Nobody was hurt and the driver didn’t stop. Everybody stood about in slippers with torches, and somebody said they supposed they ought to know each other’s names.\nThe man at fourteen is called Desmond. Number nine had thought he was Dennis, and had been writing it in a card every Christmas for seventeen years.\n‘I didn’t like to say,’ said Desmond.\nThen somebody looked up. You don’t get stars with a lamp on. They stood there for an hour.\nThe council can mend it by Monday. There’s a petition to make it Tuesday."
        )
    ]
}

// MARK: Seen in the street, the rest

private extension PressCopy {
    static let streetKind:[Scoop]=[
        Scoop(
            key:"street/rescue",
            area:"all",
            kicker:"By the water",
            head:"SWIMMERS JOINED BY CAR",
            deck:"The cold water group got the driver out. They’d like it known they were going in anyway.",
            body:"They’re used to weed, cold and being looked at. They’d not had a car before.\n‘We did wave,’ said Pauline, who’s seventy-four and goes in with her hat on. ‘We thought they’d seen the water.’\nIt took five of them. Two had an arm each, and Pauline kept saying ‘you’re all right’ until it was true. The driver was sat on the bank, given something hot out of a flask and lent a towel.\nThe car’s staying where it is till somebody finds a longer rope.\nThey’d like the towel back. It’s yellow and it says SHEILA. There isn’t a Sheila in the group. There was."
        ),
        Scoop(
            key:"street/concert",
            area:"all",
            kicker:"Noise",
            head:"BABY SLEEPS THROUGH THE LOT",
            deck:"She’s five months old and she’d never done more than forty minutes. Then the band started.",
            body:"The council had thirty-eight complaints about the volume and one thank-you card.\nIt’s from a couple who live over the road. They’d tried the car, the hairdryer, a recording of the sea and his mother. Then somebody turned the sound up till the windows hummed, and the baby put her arms above her head and went.\nShe did the whole set. She did the encore. When it stopped, she woke up.\nIn between, they’d had toast, sitting down, both at the same time.\nThey’ve written to ask what the band’s doing for the next eighteen months."
        ),
        Scoop(
            key:"street/darts",
            area:"highlands",
            kicker:"From the oche",
            head:"ISLA LOSES. PUB CHECKS BOARD",
            deck:"She’d seen off everybody who’s walked into the Old Ferry since they painted the door.",
            body:"It’s 301, and you finish on a double. The stranger finished on a double. Nobody said anything, and then somebody got up and measured the board.\nThere was £301 in the jar. It had been there so long the bottom ones had stuck together.\n‘Well,’ said Isla, and she went and stood in the kitchen for a minute. When she came back she was perfectly nice about it.\nThere’s £75 in the jar for the next one. She’s been heard after closing, through the wall. Thud, thud, thud. Then somebody walking up to get them."
        ),
        Scoop(
            key:"street/heron",
            area:"all",
            kicker:"Nature notes",
            head:"HERON AND STRANGER STAND STILL",
            deck:"The picture takes sixteen seconds. We tried it in the office and the record’s nine.",
            body:"You’d think the heron was the hard part. He’s been standing in the same eight inches of water since about the spring, and he’s very good at it.\nIt’s you. You want to scratch. You think of something funny. Somewhere about twelve you notice you’ve been holding your breath, and you let it go, and he goes with it.\nWhoever took this one stayed put. You can see every feather.\nTry it now. Put the paper down, look at something, and count sixteen.\nThat’s longer than you’ve looked at anything all week."
        ),
        Scoop(
            key:"street/bicycle",
            area:"highlands",
            kicker:"Cycling",
            head:"HIRE BIKE FAR FROM HOME",
            deck:"It lives in a rack in Milton Keynes. This week it was seen up here, going uphill.",
            body:"The form at the hire shop asks how far you’re going. The box for the answer’s about an inch wide, and somebody’s written ‘up’.\nIt’s a Plover, with a basket and a bell, made for getting to the library. A crofter followed it for two miles on his tractor because he didn’t like to overtake.\n‘They only got off the once,’ he said, ‘and that was to look.’\nThe shop isn’t worried. There’s nothing to pay, and the last one that wandered off came back with a jar of honey in the basket.\nIf you see it, the right-hand brake’s the good one."
        ),
        Scoop(
            key:"street/clean",
            area:"all",
            kicker:"Thank you",
            head:"TRIFLE ARRIVES IN LAYERS",
            deck:"Somebody drove her there with it on her knee. Custard, jelly and sponge, in that order.",
            body:"Her brother had told her for forty years that she’d never get a trifle anywhere in one piece. He’d seen her try. There’s a hill near here that’s still got a cherry on it.\nThis week she needed one for his funeral, and the bus didn’t come, and somebody she’d never met stopped and said hop in.\n‘They took the corners as if they were carrying soup,’ she said. ‘They wouldn’t take any money. Two pips and they’d gone.’\nShe put it on the table by his photograph, in the good glass bowl.\n‘Then I let him have a look at it,’ she said."
        ),
        Scoop(
            key:"street/run",
            area:"wick",
            kicker:"Arrivals",
            head:"THEY’VE DRIVEN THE LOT",
            deck:"Somebody’s come all the way up from Lizard Point. The woman at the last garage can tell.",
            body:"‘They get out and stand there,’ she says. ‘They’ve been holding a wheel since Cornwall and they don’t know what to do with their hands. So I give them a mug.’\nShe’s had a couple in a horsebox, a man with a piano, two nuns, and a lad who’d only gone out to post a letter.\nShe’s never asked one of them why. ‘They’d only tell me,’ she says.\nShe does ask how it was. Mostly they look back down the road for a bit, and then they ask how far it is to the end.\nShe tells them it’s not far. She’s lost eleven mugs that way."
        )
    ]
}

// MARK: Local, the bottom half

private extension PressCopy {
    static let localSouth:[Scoop]=[
        Scoop(
            key:"local/lizard-bin",
            area:"lizard",
            kicker:"Most southerly news",
            head:"IT’S NOW MRS ROSEWARNE’S BIN",
            deck:"The most southerly litter bin in the country has been moved twelve feet north for the lorry.",
            body:"That makes it the second most southerly. The title goes to a pedal bin in a kitchen on the point, which belongs to Mrs Rosewarne.\nShe’s had nine people knock already, wanting a photograph. ‘I’ve put a nicer bag in,’ she told us. ‘I’m not made of stone.’\nShe’d ask visitors to wipe their feet, and not to use it."
        ),
        Scoop(
            key:"local/lizard-lamps",
            area:"lizard",
            kicker:"From the cove",
            head:"TOO MUCH LIGHT, SAYS BOAT",
            deck:"The cove still puts a lamp in the window when the fleet’s out. The fleet is Arthur.",
            body:"There were thirty-four boats once, and every one had somebody’s lamp to come home to. There’s one now. Nobody’s stopped doing the lamps.\n‘I come round the point and it’s like a hotel,’ Arthur told us. ‘I can’t see the rocks for the welcome.’\nWe asked if he’d thought of saying something. He said he’d sooner hit the rocks."
        ),
        Scoop(
            key:"local/lizard-lathe",
            area:"lizard",
            kicker:"Local trades",
            head:"4,000 LITTLE ONES, ONE BIG ONE",
            deck:"Stone turner makes lighthouses. This week somebody asked if he’d ever been up the one outside.",
            body:"He hadn’t. He can see it from his lathe. He’s turned four thousand of them out of serpentine, four inches high, and he doesn’t like heights.\nThey took him up this week with a hand on each elbow. He kept his eyes shut all the way, opened them at the top and had a good look round.\n‘Bit thick at the bottom,’ he said."
        ),
        Scoop(
            key:"local/truro-choir",
            area:"truro",
            kicker:"Cathedral close",
            head:"VOICE BREAKS ON HIGH NOTE",
            deck:"It happened in front of four hundred people, halfway up the best bit.",
            body:"He went up for it as a treble and came down as somebody’s uncle. There was a pause. Then a bass in the back row, who’d had the same thing happen on the same note, picked up the tune and carried it till the lad had got his breath.\nThey finished it together. He’s been moved to the back, next to him."
        ),
        Scoop(
            key:"local/truro-umbrella",
            area:"truro",
            kicker:"Lost property",
            head:"61 UMBRELLAS, ONE WET CLERK",
            deck:"The man who looks after the city’s lost property walked home in the rain again last night.",
            body:"He isn’t allowed to borrow one. He knows every umbrella in that cupboard, and there’s one with a duck’s head he’s very fond of, but they aren’t his.\nAnything not claimed in three months goes to whoever found it. He found the duck himself. It comes up on Friday.\nThe forecast’s dry for a fortnight. He says he might just carry it."
        ),
        Scoop(
            key:"local/truro-pasty",
            area:"truro",
            kicker:"Market notes",
            head:"THERE’S A D ON HIS PASTY",
            deck:"He turns up at closing and asks if there’s one going spare. There always is.",
            body:"He’s been doing it since his firm shut. He asks what’s left over, as if it’s just occurred to him, and she has a look along the trays and finds one.\nYou put an initial in the corner of a pasty so you know whose is whose. His have had a D in since June.\nHe’s called Derek. Neither of them’s said a word."
        ),
        Scoop(
            key:"local/west-horse",
            area:"west",
            kicker:"Parish council",
            head:"IT’S A HORSE, SAYS PARISH",
            deck:"The chalk figure’s been scrubbed every seven years. A bit of leg goes every time.",
            body:"Forty volunteers went up the hill with brushes and came down pleased. Then they looked back at it from the village.\n‘It’s a sausage dog,’ said a girl from the infants.\nThere was a meeting. The chairman said it was a horse on the letterhead. It went to a vote, and it’s a horse.\nThere’s talk of adding a ball."
        ),
        Scoop(
            key:"local/west-hedge",
            area:"west",
            kicker:"Gardens",
            head:"THAT’S NOT MY NOSE, SAYS WIFE",
            deck:"A Devon man has spent four years cutting the front hedge into her. She’s only just seen it.",
            body:"She always comes in the back way. He’d been doing it on Thursdays, while she was at her sister’s, and the whole village knew.\nShe stood in the lane and looked at herself, nine foot tall, in privet, with a blackbird in her hair.\n‘You’ve got the chin,’ she said. Then she held the ladder while he had another go at the nose."
        ),
        Scoop(
            key:"local/west-eggs",
            area:"west",
            kicker:"At the gate",
            head:"WHO KEEPS BUYING THE EGGS?",
            deck:"Sold out every morning by eight. It’s the man next door, and he’s got nine hens.",
            body:"She sat up to see who it was. He came along at half past seven, put the money in the tin, took six, and stood there a minute in case anybody was about.\nShe’s moved her chair down to the gate. She’s told him it’s for the sun.\nThis week he brought her empty boxes back. Two of them had eggs in."
        ),
        Scoop(
            key:"local/mk-house",
            area:"mk",
            kicker:"Good neighbours",
            head:"WRONG HOUSE, RIGHT TEA",
            deck:"He let himself in, fed the cat and put the kettle on. He lives in the next close.",
            body:"The houses are the same, the doors are the same, and so, it turns out, are the keys. He’d washed up and started on the crossword before the owner came in.\nShe said, hello love. He said, there’s one in the pot.\nIt was the cat that gave it away. He hasn’t got one.\nThey’ve done the crossword every Tuesday since."
        ),
        Scoop(
            key:"local/mk-capsule",
            area:"mk",
            kicker:"City archive",
            head:"TIME CAPSULE DUG UP AGAIN",
            deck:"It’s meant to stay down for a hundred years. That’s three times it’s had a pipe through it.",
            body:"There’s a newspaper in it, a school photo, somebody’s trainers, and a letter to the people of the future, who’ve been Kevin three times now.\nHe always reads it. It asks if there are still trees.\nThis time he wrote back. He put yes, loads, and said which was his favourite, and shut the lid."
        ),
        Scoop(
            key:"local/mk-laces",
            area:"mk",
            kicker:"What’s on",
            head:"MEN TAKEN FROM ESCALATOR",
            deck:"The tea dance at the Centre was eight short. The shoe shop’s on the same landing.",
            body:"‘I’d gone for laces,’ said one. He was walked twice round the floor by a Mrs Baptiste, who’s got a grip, given a slice of cake and sent home.\nHe told his wife there’d been a queue. He’s needed laces every Thursday since.\nLast week he took her along and said, this is where I get my laces. They stayed for the waltz."
        )
    ]
}

// MARK: Local, the top half

private extension PressCopy {
    static let localNorth:[Scoop]=[
        Scoop(
            key:"local/yorkshire-band",
            area:"yorkshire",
            kicker:"Music",
            head:"BAND STOPS FOR EIGHT BARS",
            deck:"Visitors think they’ve gone wrong. They haven’t. That was Harold’s bit.",
            body:"He had the solo for forty-four years. When he died there was talk of a new lad, and then there was talk of something else.\nSo they get to it and they stop. Twenty-three people look at their shoes for eight bars, and then they all come in again.\n‘It’s the one bit they never rush,’ said the conductor."
        ),
        Scoop(
            key:"local/yorkshire-pie",
            area:"yorkshire",
            kicker:"Anniversaries",
            head:"MAN SAYS IT WAS ALL RIGHT",
            deck:"His wife’s asked us to print it. She doesn’t think she’ll hear it again.",
            body:"It was a pie. She’d made it for their ruby wedding, and he ate the lot, put his fork down and said, that was all right, that.\n‘I had to go and stand on the back step,’ she told us.\nWe rang him to check we’d got it down right. He said he wouldn’t have put it that strongly himself."
        ),
        Scoop(
            key:"local/yorkshire-budgie",
            area:"yorkshire",
            kicker:"Library news",
            head:"HE’LL PAY IT IF IT KILLS HIM",
            deck:"Library book, fifty-one years late. They’ve let him off. He won’t have it.",
            body:"It’s about budgerigars and he never finished it. The fine came to £1,326 and the librarian tore it up.\nHe’s taped it back together. He’s paying a pound a week and he wants a receipt. At that rate he’ll be straight when he’s a hundred and one.\n‘Then I’m having it out again,’ he said. ‘I’d got to a good bit.’"
        ),
        Scoop(
            key:"local/cumbria-dry",
            area:"cumbria",
            kicker:"Weather",
            head:"DRY DAY, SEVERAL SAW IT",
            deck:"It was between about ten and a quarter to four. We’ve got photographs.",
            body:"People came out. There was washing on lines. A farmer took his hat off and his own dog barked at him.\nBy two o’clock the sheep were a different colour, and a lad in Shap had caught the sun and was showing people.\nIt clouded over about half past three. ‘That’s better,’ said everybody, and went in."
        ),
        Scoop(
            key:"local/cumbria-fell",
            area:"cumbria",
            kicker:"Up on the tops",
            head:"THEIR FELL IS NOW SHORTER",
            deck:"Everybody who climbs ours puts a stone on top. It’s now four inches higher than theirs.",
            body:"It wasn’t on purpose. You carry one up, you put it down, you have your sandwich. That’s sixty years of sandwiches.\nThe next dale’s taken it badly. There’ve been lights going up their side after dark, and a quarryman’s two ton of slate short.\nWe sent a lad up with a tape measure. He put a stone on while he was there."
        ),
        Scoop(
            key:"local/cumbria-baby",
            area:"cumbria",
            kicker:"After the water",
            head:"BABY CLAIMED. HE’S SIXTY-THREE",
            deck:"The last photograph in the chapel has been taken down and gone home.",
            body:"He’d come in to help take the lines down. He looked at it and said, I know that bath. It’s in his shed. He keeps nails in it.\nHe lives up the hill. The water never got to him. That picture was in somebody’s drawer down here for sixty years, and nobody’s said whose.\nHe’s left his number on the chapel door."
        ),
        Scoop(
            key:"local/glasgow-stair",
            area:"glasgow",
            kicker:"Up our close",
            head:"IT’S STILL HER TURN",
            deck:"The stair card’s on Mrs Devlin’s door and she’s in hospital. The stairs are spotless.",
            body:"Whoever’s got the card does the stairs. Nobody’s taken it down, because that’d be like saying something.\nSo all five flats have been doing her turn, and none of them’s told the rest. That’s five washes a week since March. A plumber went the length of the landing on his back.\nShe’s home on Friday. She’ll be black affronted."
        ),
        Scoop(
            key:"local/glasgow-funeral",
            area:"glasgow",
            kicker:"Deaths and after",
            head:"HE NEVER MET THE MAN",
            deck:"He’d gone in to get out of the rain. By the sausage rolls he was family.",
            body:"He found out who it was from the photograph. Then somebody asked would he like to say a few words, and you can’t refuse with your mouth full.\nSo he said he’d been great company and he’d never once let him down.\n‘That’s him to a T,’ said the widow.\nHe’s going round on Sunday to see to her boiler."
        ),
        Scoop(
            key:"local/glasgow-piano",
            area:"glasgow",
            kicker:"Deliveries",
            head:"PIANO STAYS WHERE IT IS",
            deck:"Four men got it up three flights before anybody looked at the number on the door.",
            body:"It was the wrong close. The old boy who opened the door looked at it, looked at them, lifted the lid and sat down.\nHe played for an hour and a half, and by the end every door on the stair was open.\nThe foreman’s gone to break it to the other people. ‘I’m telling them it fell,’ he said."
        ),
        Scoop(
            key:"local/highlands-passing",
            area:"highlands",
            kicker:"Traffic",
            head:"AFTER YOU, NO, AFTER YOU",
            deck:"Two drivers met on the single-track and both pulled in. That was at ten past nine.",
            body:"They each gave the other a wave and stayed put. By eleven somebody had got a rug out.\nThey turned out to be second cousins, which surprised nobody up here, and there was a fair bit to catch up on.\nA third car came along about half past twelve, saw how it was, and switched its engine off."
        ),
        Scoop(
            key:"local/highlands-stag",
            area:"highlands",
            kicker:"Church notes",
            head:"STAG LEAVES BEFORE COLLECTION",
            deck:"He came in during the second hymn and stood at the back. The minister carried on.",
            body:"There were nine in the pews and he made ten, which is the most since the roof was done. He was wet through, and by all accounts he listened.\nHe went out when the plate came round. ‘He’ll have had nothing smaller,’ said the minister.\nThey’ve left the door open every Sunday since. It’s perishing in there, but nobody’s asked for it to be shut."
        ),
        Scoop(
            key:"local/highlands-bulb",
            area:"highlands",
            kicker:"Lochside",
            head:"IT WAS ONLY THE BULB",
            deck:"Two old friends flash a light across the loch at ten each night. This week one didn’t.",
            body:"On, off. It means I’m fine, are you? They’ve never discussed it.\nWhen no light came, the one on the north side got his boat out. He’s eighty-one and it was blowing.\nThe other one opened the door in his pyjamas and said, what do you want?\nThey changed the bulb, had a dram, and he rowed home.\nTen past one. On, off."
        )
    ]
}

// MARK: Local, across the water and everywhere

private extension PressCopy {
    static let localFar:[Scoop]=[
        Scoop(
            key:"local/wick-bin",
            area:"wick",
            kicker:"Refuse",
            head:"BIN HANDED IN, IN NORWAY",
            deck:"It left a back yard in Wick on Thursday night with the wind behind it.",
            body:"A harbour master rang the number on the lid. He said it had come in upright and they’d given it a wash. He wanted to know if it was recycling or general.\nThe council’s asked for it back. There’s no boat that takes bins, so they’ve agreed to put it out on their own quay and wait for an easterly."
        ),
        Scoop(
            key:"local/wick-jumper",
            area:"wick",
            kicker:"Homecoming",
            head:"JUMPER COMES HOME",
            deck:"She’d brought it from Canada in a carrier bag. Three women looked at the cuffs.",
            body:"Every family up here had its own pattern. It was so they’d know whose man it was, if the sea gave him back.\nShe said it was her great-grandad’s and she’d never known where he came from. Second house past the kirk, they told her.\nShe’s there now. There’s a mistake in the left sleeve. It turns out they all make it."
        ),
        Scoop(
            key:"local/wick-tree",
            area:"wick",
            kicker:"The tree",
            head:"THE TREE IS FINE",
            deck:"After last week’s gale a good many readers rang to ask. It’s still there.",
            body:"It’s lost a branch, which leaves it with the other one. Somebody from the council’s been to look, and so have four cars from Castletown.\nIt leans about the same as it did. The bench beside it has gone.\nSchool visits will go ahead as planned. Children are reminded to take turns under it."
        ),
        Scoop(
            key:"local/belfast-chat",
            area:"belfast",
            kicker:"At the bus stop",
            head:"CHAT ENTERS THIRD DAY",
            deck:"Two women at a bus stop agreed it was desperate weather. That was Monday.",
            body:"They’ve done the weather, the price of butter, and a cousin of one who married a cousin of the other and was never right after. They’re on now to people neither of them’s met.\nThe husbands came down on Tuesday with an umbrella to see what was keeping them, and they’ve started.\nThe bus company has moved the stop. It was easier."
        ),
        Scoop(
            key:"local/belfast-sandwiches",
            area:"belfast",
            kicker:"Urgent",
            head:"WAKE WANTED FOR SANDWICHES",
            deck:"There were two hundred left over and the family can’t look at another one. All fresh.",
            body:"Everybody brought a plate and nobody liked to start. There’s egg and onion, ham, and a tray of fifteens with a note on it saying NOT FOR THE PRIEST.\nIf you’ve somebody laid out, or you know of one on the way, ring before six. We can do the chairs as well. We can do his sister, who’ll cry for anybody."
        ),
        Scoop(
            key:"local/belfast-coat",
            area:"belfast",
            kicker:"Round the corner",
            head:"WHOSE COAT? EVERYBODY’S",
            deck:"A man left it in the cafe one wet day. It’s been out more than he has.",
            body:"She started lending it to whoever came in cold, and they’d bring it back when they were passing. It’s been to Donegal twice, a christening, and a job interview, and your man got the job.\nThere’s always something in the pocket for the next one. A mint, or the bus fare.\nIt’s on the hook now, and it’s to rain at three."
        ),
        Scoop(
            key:"local/orkney-wave",
            area:"orkney",
            kicker:"Concern",
            head:"DIDN’T WAVE, FAMILY TOLD",
            deck:"He passed seven cars and a tractor without lifting a finger. People were worried sick.",
            body:"By the time he got home there were four folk in his kitchen and soup on.\nHe’d a bad shoulder, he said, and he’d nodded at every one of them. He’d nodded till he was dizzy.\nIt’s been agreed that a nod will do, but he’s to hang a hanky out of the window so people know to look for it."
        ),
        Scoop(
            key:"local/orkney-kitchen",
            area:"orkney",
            kicker:"Old stones",
            head:"BETTER KITCHEN FOUND UNDER HERS",
            deck:"The pole for the washing line went in two feet and stopped. It was a roof.",
            body:"It’s about five thousand years old. There are two beds, a hearth, and a stone dresser with shelves you could actually reach. ‘They’d thought about it,’ she said.\nThe archaeologists have asked her not to touch anything, and she’s asked them the same.\nShe’s since had her own dresser moved to face the door, like theirs. It’s a lot better."
        ),
        Scoop(
            key:"local/orkney-sports",
            area:"orkney",
            kicker:"School report",
            head:"SCHOOL WINS SCHOOL SPORTS",
            deck:"There’s one pupil this year. She took the sack race, the sprint and the long jump.",
            body:"She was beaten in the tug of war by a gatepost.\nThe whole island came, which is twenty-six and the vet, and they had her run it again because it was over so quickly. She made a speech thanking the other runners.\nShe goes over to the big school after the summer. The teacher’s leaving the sack on its hook."
        ),
        Scoop(
            key:"local/scilly-bicycle",
            area:"scilly",
            kicker:"Crime",
            head:"BICYCLE STOLEN, BACK BY FIVE",
            deck:"It’s the year’s first crime. There’s nowhere to take it.",
            body:"It was seen going past the church, the pub, the airfield, and the church again. The owner had been told by six people before she knew it was gone.\nShe didn’t ring anybody. She put the kettle on, stood at the gate and stopped him on his fourth time round.\n‘The saddle wants raising,’ he told her. He’s nine. She raised it."
        ),
        Scoop(
            key:"local/scilly-choir",
            area:"scilly",
            kicker:"Across the channel",
            head:"ALTOS LATE, BLAME THE SEA",
            deck:"The boat couldn’t run for fog, so the choir practised from both sides of the channel.",
            body:"Tenors on Bryher, everybody else on Tresco. You couldn’t see your own hand, and the conductor swung a lantern and hoped.\nIt takes sound about a second and a half to get over, so each side thought the other was dragging. Somewhere in the second verse they stopped minding.\nA yacht in the middle had switched its engine off. It was still there at breakfast."
        ),
        Scoop(
            key:"local/scilly-onion",
            area:"scilly",
            kicker:"Supplies",
            head:"ONE ONION, SIXTY FOR SUPPER",
            deck:"The supply boat hasn’t got in for nine days. The shop’s been down to its last of everything.",
            body:"It’d have been greedy to buy it, so it sat on the scales and people came in to look.\nIn the end it went into a soup in the hall, with whatever anybody had, which was peaches, limpets and something out of a freezer with no label.\nIt was horrible. Everybody had seconds. The boat got in at six, and nobody was up to meet it."
        ),
        Scoop(
            key:"local/all-clocks",
            area:"all",
            kicker:"Obituary",
            head:"SEVEN CLOCKS, ONE A DAY",
            deck:"He wound a different village’s clock every day of the week. He died on a Sunday.",
            body:"Monday’s stopped on the Monday. Then Tuesday’s. By Wednesday people were standing in the road waiting for it.\nThey went in the order he’d have got to them. Sunday’s was his own village, and people came from the other six and stood about till it finished.\nForty of them have put their names down. They can’t believe he did it all on a bicycle."
        ),
        Scoop(
            key:"local/all-reader",
            area:"all",
            kicker:"About us",
            head:"ONE READER READ IT",
            deck:"We asked what became of last week’s Wrapper. Thank you for being honest.",
            body:"Sixty-one of you had your tea out of it. Nine lit the fire. One copy’s under a budgie in Goole, who’s said to like the letters.\nA bride stuffed it in her shoes to dry them, because it had rained and she’d danced in it anyway.\nAnd a man in Crewe sat down and read it, with his glasses on. We’ve sent him a pen."
        ),
        Scoop(
            key:"local/all-stars",
            area:"all",
            kicker:"Your stars",
            head:"YOUR WEEK, ROUGHLY",
            deck:"By our astrologer, who’s leaving on Friday and doesn’t mind who knows.",
            body:"GOAT. Somebody’s going to ask you to hold something. Hold it.\nFISH. You’ve left the heating on.\nSCALES. You were right. Let it go.\nBULL. There’s money coming. It’s going out again on Thursday.\nTWINS. One of you knows what this is about.\nEVERYBODY ELSE. Ring your mum. If you can’t, ring somebody else’s."
        )
    ]
}

// MARK: Small, printed anywhere

private extension PressCopy {
    static let smallAnywhere:[Scoop]=[
        Scoop(
            key:"small/ladder",
            area:"all",
            kicker:"For sale",
            head:"LADDER, HARDLY FALLEN OFF",
            deck:"Twenty-four foot, as new. Would swap for something lower.",
            body:"It’s a good ladder. There’s nothing wrong with the ladder. I’ve had it looked at, and it turns out it was me.\nBuyer to collect from the flower bed, where it’s lying. I’ll wave from the window. It’s the downstairs window now.\nTime wasters welcome till the plaster comes off."
        ),
        Scoop(
            key:"small/parrot-one",
            area:"all",
            kicker:"For sale",
            head:"GREY PARROT, ONE OWNER",
            deck:"Twenty-two years old, healthy, eats anything. Only says the one thing.",
            body:"He says, ‘Is that you, Alan?’ He says it in my voice, every time the front door goes.\nIt was Alan, for thirty-three years. Now it’s me with the shopping.\nI don’t want any money. I’d just like him to go to somebody with a quiet door. He’s fond of grapes, and he likes the radio on."
        ),
        Scoop(
            key:"small/parrot-two",
            area:"all",
            kicker:"For sale, withdrawn",
            head:"PARROT NOT FOR SALE",
            deck:"Thank you to everybody who rang. I’m sorry to have messed you about.",
            body:"A very nice couple came on Saturday. He was in his box by the door with his grapes. I’d taken his perch out to the car, and when I came back in, he said it.\nI said, no, love, it’s only me.\nAnd he said, ‘Only me.’ He’s never said that before.\nThey were ever so good about it."
        ),
        Scoop(
            key:"small/susan-one",
            area:"all",
            kicker:"Personal",
            head:"SUSAN, IT’S YOUR BIRTHDAY",
            deck:"Forty on Friday. The number’s the same, and so’s the wallpaper, I’m sorry to say.",
            body:"There’s a cake. There’s been one every year, so don’t go thinking I’ve gone to any trouble. Him next door has it by the Sunday, and he’s put on two stone.\nI was wrong about the wedding. I’d sooner say that to you than to a newspaper.\nIf Friday’s no good, come any day. I’m only ever at the shops."
        ),
        Scoop(
            key:"small/susan-two",
            area:"all",
            kicker:"Personal",
            head:"NO CAKE THIS YEAR, KEITH",
            deck:"You’ll have seen the car outside. You’ll have seen it was there till gone midnight.",
            body:"She had two slices and the children had the rest. There are children. One of them’s got my nose, poor thing.\nShe says the wallpaper’s got to go, and she’s coming on Saturday with a steamer.\nI’ll do you a sponge, Keith. I don’t think I ever thanked you. It’s a lot of cake for one man."
        ),
        Scoop(
            key:"small/laughed",
            area:"all",
            kicker:"Personal",
            head:"TO THE WOMAN WHO LAUGHED",
            deck:"Back pew, green coat, St Anne’s, last Tuesday. I’m the son.",
            body:"When the organ went into its demonstration waltz and nobody could find the switch, everybody looked at their shoes. I heard you go. Then I went.\nMy aunts aren’t speaking to me. I’ve told them there were two of us and they don’t believe it.\nHe’d have loved it. I don’t know how you knew him. I’d like to."
        ),
        Scoop(
            key:"small/stephen",
            area:"all",
            kicker:"Personal",
            head:"I KNEW WHERE YOU WERE",
            deck:"To Stephen, who was in the games cupboard from half past two till the caretaker came.",
            body:"They asked us all, and I said I hadn’t seen you. I was nine and I was frightened of Gary. I’ve told myself that for years.\nMy boy’s nine now. He came home on Monday without his coat and wouldn’t say why, and I sat on the stairs and thought about you.\nYou never told on me. I wish you had."
        ),
        Scoop(
            key:"small/corrections",
            area:"all",
            kicker:"Corrections",
            head:"WHAT WE GOT WRONG",
            deck:"Last week’s paper went out with some mistakes in it. These are the ones we’ve found.",
            body:"Mr Bell did not say he was sick of the sight of his wife. He said he was sick at the sight of his knife. He’d cut himself.\nThe recipe for fish pie should have said two bay leaves, and not two bags.\nSaturday’s Bring and Bury at the church hall was a Bring and Buy. We’re sorry, and especially to the gentleman with the cat."
        ),
        Scoop(
            key:"small/hale",
            area:"all",
            kicker:"Corrections",
            head:"MR HALE IS STILL ALIVE",
            deck:"We said he’d died. We said sorry. Now he’s been in with a request.",
            body:"The week we said he was dead he got twenty-three cards, two hams and a visit from a cousin he’d fallen out with over a caravan.\nThe week we said he wasn’t, nobody rang.\nHe’s asked if we could put it back in. We can’t do that, but we’ve told him we’d say he’s not been well.\nMr Hale’s not been well. He’s in most afternoons."
        ),
        Scoop(
            key:"small/bins",
            area:"all",
            kicker:"Service notice",
            head:"BIN DAYS, AND A REQUEST",
            deck:"From the crew on the Thursday round, who’ve asked us to put this as nicely as we can.",
            body:"Green lid this week, brown lid next. If yours is any other colour, you’ve painted it, and we’ve all enjoyed it.\nTo number nine: thank you for the biscuits on the lid. We’ve had three every week for six years.\nThere weren’t any this week or last, and your bin wasn’t full. We’ll be knocking on Thursday. It’s only to say hello."
        ),
        Scoop(
            key:"small/duck",
            area:"all",
            kicker:"Children’s corner",
            head:"SPOT THE DIFFERENCE",
            deck:"Twelve readers found six last week, which is impressive, because it’s the same picture.",
            body:"We’d only the one drawing and it went in twice. It was a duck.\nA boy in Penrith says the second duck’s more worried. A lady in Stirling thinks it knows something.\nWe’ve had another look, and we can’t honestly say they’re wrong. Everybody gets a pencil."
        ),
        Scoop(
            key:"small/crossword-pips",
            area:"all",
            kicker:"Crossword",
            head:"THE CORNER NOBODY FINISHED",
            deck:"The rest of it was round a haddock. 1 Down runs through the first letter of all the others.",
            body:"ACROSS\n1 The best man proposes it and the grill burns it (5)\n4 Played in church, or kindly left to somebody (5)\n5 It says it’s land, and it’s wet all round (6)\n6 Sixty of these in a minute, or a bit more pudding (7)\nDOWN\n1 It says you’re home safe (3,4)"
        ),
        Scoop(
            key:"small/lorry",
            area:"all",
            kicker:"For sale",
            head:"LORRY, SMILING",
            deck:"Recovery wagon, one company owner. Reason for sale: a number of letters.",
            body:"Winch works. There’s a smile painted on the front. We’ve had three coats of white over it and it keeps coming through.\nIt’s done six hundred thousand miles on paper and twelve thousand on the road.\nBuyer must collect. We can’t get anybody to tow it."
        ),
        Scoop(
            key:"small/list",
            area:"all",
            kicker:"Thank you",
            head:"LIST RECEIVED, THANK YOU",
            deck:"It came in a plain envelope with no name on it. He’s got it on the fridge.",
            body:"He’d like whoever sent it to know that he’s bought the good bin bags. He’d been getting the cheap ones since March and they do split.\nHe says the car’s yours, and it’ll want oil.\nHe’d forgotten about the string. He’s trying to think what she wanted it for."
        ),
        Scoop(
            key:"small/towel",
            area:"all",
            kicker:"Thank you",
            head:"TOWEL BACK, IRONED",
            deck:"The cold water group would like to thank whoever left it on the bank.",
            body:"We’ve never had one ironed before. Sheila would’ve had something to say about it.\nShe went in every morning for twenty years, and she told everybody it was fine once you were in. It isn’t.\nIt’s back on her hook. We go in at seven, if you’ve got a costume."
        )
    ]
}

// MARK: Small, Lizard to Milton Keynes

private extension PressCopy {
    static let smallSouth:[Scoop]=[
        Scoop(
            key:"small/key",
            area:"lizard",
            kicker:"Found",
            head:"KEY. WE’VE TRIED EVERY DOOR",
            deck:"Found on the path above Kynance. It’s hanging on the post where you’d have walked past.",
            body:"It’s small, it’s brass, and somebody’s kept it oiled. The school tried it in every door between here and Mullion and it’s not one of ours.\nThere’s a tag on it that says BOTTOM OF THE STAIRS. We’ve mostly got bungalows.\nIf you’ve got stairs, would you have a look? We can’t be the only ones who want to know."
        ),
        Scoop(
            key:"small/friday-chair",
            area:"lizard",
            kicker:"Wanted",
            head:"CHAIR FREE, FRIDAYS",
            deck:"Tide FM wants drivers who got somebody home. You don’t need a voice. You need a story.",
            body:"Come as you are. There’s a heater, a mug, and a button to press if you dry up.\nNel won’t be on. She’s on bins, which was her idea, and she can hear you through the window.\nIf you’ve something to say to her, say it on air. She’d sooner that."
        ),
        Scoop(
            key:"small/bookkeeper",
            area:"truro",
            kicker:"Situations wanted",
            head:"BOOKKEEPER. OWN MUG",
            deck:"Nights preferred. Neat columns, no crossings out. Honest, which is how I come to be free.",
            body:"I can balance anything, if it’s true. I’ve references from everywhere but the last place, who’ve asked for their box back.\nWould suit a small firm with nothing to hide. Would suit a big firm with nothing to hide, but I’ve not come across one.\nF., Truro. Ring after ten at night. I’ll be up."
        ),
        Scoop(
            key:"small/knitters",
            area:"truro",
            kicker:"Wanted",
            head:"CATHEDRAL NEEDS ONE MORE TOWER",
            deck:"Knitters wanted at Grey Area, Little Ope. It’s all plain, apart from the windows.",
            body:"We’d done the nave, the crypt and two towers when Maureen’s hands went.\nShe’s taught five people since, and every one of them pulls it a bit too tight. You can see where each one starts.\nMaureen says that’s how they built the real one, and you can see the joins in that as well, if you look.\nTuesdays. Bring your own needles."
        ),
        Scoop(
            key:"small/milk-one",
            area:"west",
            kicker:"Letters",
            head:"MILK IN FIRST? NOT IN MY HOUSE",
            deck:"A reader in Exeter has seen something and can’t keep quiet about it any longer.",
            body:"I’ve known a certain person for thirty-four years, and I’ve only just found out they put the milk in first. I’d always been in the other room.\nI’m not saying it’s a crime. I’m saying I looked at them and I thought, who are you?\nI’d be glad to hear from other readers it’s happened to.\nP. Treloar, Exeter"
        ),
        Scoop(
            key:"small/milk-two",
            area:"west",
            kicker:"Letters",
            head:"MILK: A REPLY",
            deck:"Another reader in Exeter would like to say something about people who hover.",
            body:"I read last week’s letter about milk with interest. The writer might like to know that some of us have put up with the way they fold a map.\nI’d also point out that if you stand in a doorway and watch somebody make you a cup of tea, you’re the one who wants reporting.\nIt was a perfectly nice cup of tea.\nT. Treloar, Exeter"
        ),
        Scoop(
            key:"small/milk-three",
            area:"west",
            kicker:"Letters",
            head:"COULD SOMEBODY ASK FOR ME",
            deck:"A third letter from Exeter, in two different sorts of handwriting.",
            body:"Would one of your readers please ask T. to pass the marmalade.\nP.\nWould one of your readers tell P. it’s by P.’s elbow.\nT.\nWould they thank T. for me, and say it was a nice cup of tea.\nP.\nThe editor writes: This correspondence is closed. You’re at the same table."
        ),
        Scoop(
            key:"small/lessons",
            area:"mk",
            kicker:"Tuition",
            head:"DRIVING LESSONS, VERY CALM",
            deck:"Twenty-nine years, four cars, one hedge. I bring my own flask.",
            body:"First lesson’s free, because that’s the one where people cry. We start in a car park and work up to the roundabout by the hospital.\nI’ve taught nurses, a bishop, and a pair of twins who took the test as one person and failed.\nI don’t shout. I write it down. If I stop writing, brake."
        ),
        Scoop(
            key:"small/picnic",
            area:"mk",
            kicker:"What’s on",
            head:"PICNIC. ALL 31 OF US",
            deck:"Blue estates only. Everybody else is welcome to look.",
            body:"Meet by the big 4 on Sunday. We’ll go round in a line, slowly, because we can. Bring a rug, a cake and a stone for the pile.\nIf you’ve sold yours, come anyway. Somebody’ll have a seat.\nThe man from the gate’s invited. He’s had thirty letters so far, and every one says it’s one of only two."
        ),
        Scoop(
            key:"small/bucket",
            area:"mk",
            kicker:"For sale",
            head:"BUCKET, SPONGE, GOOD LEATHER",
            deck:"No longer needed. Would suit somebody with a car.",
            body:"Also a tin of wax, nearly full, and a long grey cover with a patch in it where next door’s cat used to sleep.\nThe cat still comes. It sits in the middle of the drive, about where the bonnet was, and looks at me.\nAny offer for the lot.\nOn second thoughts, not the cover."
        )
    ]
}

// MARK: Small, Yorkshire and up

private extension PressCopy {
    static let smallNorth:[Scoop]=[
        Scoop(
            key:"small/mugs",
            area:"yorkshire",
            kicker:"Wanted",
            head:"MUGS WANTED. ANY MUGS",
            deck:"I’ve got six. There were seventeen round mine on Friday and one of them had his in a jug.",
            body:"They all made the last train. They came round the next day to say so, and they stopped till four.\nI don’t mind a chip. I don’t mind what it says on them. One lad had WORLD’S BEST NAN and he looked very well with it.\nLeave them at River Street, by the clock. Frank’s bringing his own. He’s particular.\nSal"
        ),
        Scoop(
            key:"small/nothing",
            area:"yorkshire",
            kicker:"What’s on",
            head:"NOTHING ON, THURSDAYS",
            deck:"Church hall, seven till nine. No talk, no slides, no raffle. Chairs provided.",
            body:"People come in and sit down and nothing happens. There’s a heater. It’s been going six weeks and we’ve had to get more chairs.\nOne man thought it was a talk on canals. He stayed for the lot, and he said it was the best one he’d been to.\nAt nine somebody says, right, and we all go home."
        ),
        Scoop(
            key:"small/water",
            area:"cumbria",
            kicker:"Service notice",
            head:"WATER OFF. TRY OUTSIDE",
            deck:"The main will be shut from nine till four on Wednesday while they find where it’s going.",
            body:"Fill a kettle the night before. If you forget, put a bucket out. It’s forecast.\nThe men will be in the lane by the chapel, and they’ll want tea. We know. They’ve heard that one.\nIf there’s a well under your kitchen, now’s the time to mention it. Nobody’s cross."
        ),
        Scoop(
            key:"small/half-ticket",
            area:"glasgow",
            kicker:"Personal",
            head:"HALF A TICKET, NO. 764",
            deck:"If you’ve got the other half, I’m the one by the pillar pretending to read the poster.",
            body:"I’ve been going to Platers’ Hall for two years and I thought they were just bad at raffles. Now that it’s out, I’ve found mine down the lining of my coat, and I can’t stop looking at it.\nI’m tall. I can’t dance. I always make too much soup.\nI’ll be there on Saturday whether you come or not. I always have been."
        ),
        Scoop(
            key:"small/half-found",
            area:"glasgow",
            kicker:"Found",
            head:"FOUND: HALF OF SOMETHING",
            deck:"It’s torn down the middle and it says 640 on it. Is it worth anything?",
            body:"Somebody gave it me at Platers’ Hall when I said I’d come on my own. I thought it was for my coat.\nI asked about it on the door and they said to hang on to it. I said, what for? They said, are you coming next week?\nI suppose I am."
        ),
        Scoop(
            key:"small/teeth",
            area:"glasgow",
            kicker:"Found",
            head:"TEETH. COME AND GET THEM",
            deck:"Top set, found under the front row at Platers’ Hall. They’re in a glass behind the bar.",
            body:"Three men have been in and tried them. None of them fitted, and one hadn’t lost any, he only wanted to see.\nIf they’re yours, you were down the front in a green shirt having the time of your life. You’ll be the one who’s not been able to tell anybody."
        ),
        Scoop(
            key:"small/dominoes",
            area:"highlands",
            kicker:"Wanted",
            head:"DOMINOES PARTNER WANTED",
            deck:"Tuesdays, back room, The Stag. No beginners. All right, beginners.",
            body:"The last one went in February, owing me nine pounds. He cheated. He used to look at the ceiling when he’d got the double six.\nI’d pay nine pounds a week to see him do it.\nI’ve got the set, and the table’s mine by custom. Bring your own drink, and don’t sit on the left."
        ),
        Scoop(
            key:"small/croft",
            area:"highlands",
            kicker:"Property",
            head:"SLEEPS FOUR WHO GET ON",
            deck:"Croft house, one room, two windows, fourteen miles from a pint of milk.",
            body:"The roof’s sound. The sound’s mostly wind. There’s a burn by the door for water, and another comes through it in March. You can see the weather an hour before you get it.\nIt was my aunt’s. She lived there to ninety-four and never once said she was lonely.\nWe found out from the neighbour that she’d named the hens after us."
        ),
        Scoop(
            key:"small/crossword-ferry",
            area:"highlands",
            kicker:"Crossword",
            head:"ANOTHER CORNER, STILL WARM",
            deck:"Sent in by a reader who’d got as far as the chips. 1 Down runs through all the others.",
            body:"ACROSS\n1 It makes the cook cry, and it isn’t even sad (5)\n4 Three small arrows, or a way to take in a skirt (5)\n5 It always has the last word, and it’s always yours (4)\n6 You pay a pound and go home without the ham (6)\nDOWN\n1 It gave up crossing years ago, but it’s still serving (3,5)"
        ),
        Scoop(
            key:"small/gloves",
            area:"wick",
            kicker:"Personal",
            head:"THEY’RE MY GLOVES. KEEP THEM",
            deck:"To the lady I ran up to Wick. This is the forty-second one, and it’s really me.",
            body:"There’s a name in the left one. It’s my dad’s. He had them before me, and he’d have had words if I’d let you sit there with cold hands.\nI’ve got another pair. I go past your road with the bread most nights, about quarter to four. I don’t pip, it’s the middle of the night.\nI just slow down a bit."
        ),
        Scoop(
            key:"small/tickets",
            area:"wick",
            kicker:"Free to take",
            head:"FREE BUS TICKETS, PUNCHED",
            deck:"Four hundred of them, in the red box by the stop. If you’re stuck, take one.",
            body:"I was five hours at that stop once. Nobody ought to be.\nI’ve punched some of them already. I know that’s not how it works, but I’d waited a long time for that hole punch and I got carried away. The driver says he’ll take them.\nIf there’s no bus, there’s a number on the wall. It’s mine. Not Wednesdays.\nMags"
        ),
        Scoop(
            key:"small/crossword-light",
            area:"wick",
            kicker:"Crossword",
            head:"ONE MORE BEFORE IT’S COLD",
            deck:"There’s vinegar on 5 Across but you can still make it out. 1 Down runs through the lot.",
            body:"ACROSS\n1 Proof that somebody else is asleep (5)\n4 Drop it when you’ve decided to stay (6)\n5 Twenty-six of these, and none for you this morning (7)\n6 It’s fine in a salad and no good in a shipping lane (7)\n7 A bed that doesn’t want you in it (7)\nDOWN\n1 The big one’s for ships. This is for you (5,5)"
        ),
        Scoop(
            key:"small/sofa",
            area:"belfast",
            kicker:"For sale",
            head:"SOFA. YES, THAT SOFA",
            deck:"As seen in the Larne Late, on top of something more important.",
            body:"Two hundred pounds, three seats, and very comfortable, which nobody’s asked. They ring up and say, is that the sofa, and then they want to know was I in on it.\nI was not. A woman gave me a tenner and told me to say nothing.\nIt’s a good sofa. My mother got over both her hips on it."
        ),
        Scoop(
            key:"small/sailings",
            area:"orkney",
            kicker:"Service notice",
            head:"THE NINE O’CLOCK MIGHT",
            deck:"Sailings for the week, as far as anybody can tell from the window.",
            body:"MONDAY. No.\nTUESDAY. Yes, but you’ll not enjoy it.\nWEDNESDAY. Freight, livestock and a bride. Passengers who can sing are welcome.\nTHURSDAY. The seven will go at nine and the nine will go at seven, and it’s best not to ask.\nFRIDAY. Flat calm. Engine’s off.\nBring a coat. Wave at the houses. They like it."
        ),
        Scoop(
            key:"small/boat",
            area:"scilly",
            kicker:"For sale",
            head:"BOAT, WITH WATER FEATURE",
            deck:"Fourteen foot, clinker built. Mostly floats. Would suit somebody with quick hands.",
            body:"She’s on the mooring now and you can see most of her. Comes with oars and a saucepan.\nMy grandad built her so he could go and see my gran, who was on the next island. He said she never leaked on the way over, only on the way back, when he wasn’t rowing so hard.\nForty pounds. Free to anybody who’s courting."
        )
    ]
}

// MARK: For sale, so every edition has somebody trying to sell something

private extension PressCopy {
    static let smallSale:[Scoop]=[
        Scoop(
            key:"small/lighthouses",
            area:"lizard",
            kicker:"For sale",
            head:"LIGHTHOUSES, NEW SHAPE",
            deck:"Serpentine, four inches high. I’ve gone slimmer at the bottom and I wish I hadn’t.",
            body:"I’d done four thousand of them the old way. Then I was taken up the real one and I thought, I can improve on that.\nThey fall over. I’ve made sixty and they all fall over. I can see now why theirs is the way it is.\nA pound each. They make a very good lighthouse if you’ve somewhere to lean them."
        ),
        Scoop(
            key:"small/ruff",
            area:"truro",
            kicker:"For sale",
            head:"RUFF, OUTGROWN IN ONE HYMN",
            deck:"One white ruff, one small cassock. He went in wearing them and came out needing a razor.",
            body:"The cassock’s been let down three times and there’s nothing left to let. There’s a toffee in the pocket that’s been through the wash.\nI was going to put the shoes in as well, but I’ve kept them. I don’t know what for. They’re only shoes.\nHe sang the whole way home to try it out. It was like having his grandad in the back."
        ),
        Scoop(
            key:"small/cider",
            area:"west",
            kicker:"For sale",
            head:"CIDER PRESS. WORKS TOO WELL",
            deck:"Oak, takes two to turn it. We were only going to do a few bottles for Christmas.",
            body:"We’ve since joined the morris men, painted the landing and bought a goat. Neither of us remembers the goat. There’s a receipt for him in my husband’s writing and all it says is ‘yes’.\nSeventy pounds, and the goat comes with it.\nIf it’s you we promised the piano to, could you let us know."
        ),
        Scoop(
            key:"small/satnav",
            area:"mk",
            kicker:"For sale",
            head:"SATNAV. SHE’S LOST HER NERVE",
            deck:"Two years old and never any trouble till we moved here from the Fens.",
            body:"She was lovely on a straight road. Now she says ‘at the roundabout’ and stops, and you can tell she’s looking at it.\nLast week she said ‘where possible’ and left it there.\nTen pounds to somebody with a long drive and nothing at the end of it. She likes to be told she was right."
        ),
        Scoop(
            // The word count is real: four in the head and thirty-six in the middle paragraph.
            key:"small/bike",
            area:"yorkshire",
            kicker:"For sale",
            head:"BIKE. TWO WHEELS. GOES",
            deck:"That was the whole advert. It’s one price up to forty words, so he’s back to use the rest.",
            body:"I’ve paid for forty and I’ve had four. I’m not leaving thirty-six on the counter.\nIt’s green. It’s twenty pounds, no offers. It was our Raymond’s and he went all over on it, Sundays, and he never told anybody where. When I tipped the saddlebag out it was full of sand.\nThat’s forty."
        ),
        Scoop(
            key:"small/tent",
            area:"cumbria",
            kicker:"For sale",
            head:"TENT. USED FOR HALF A NIGHT",
            deck:"Pitched once, beside Derwentwater. Then it was further along Derwentwater.",
            body:"Sleeps two. We were getting on very well till about ten past one.\nIt’s got all its pegs, apart from the ones that mattered. We’ve had it over the banisters since and it still smells of geese.\nForty pounds. We got married in September, and we did it indoors."
        ),
        Scoop(
            key:"small/drums",
            area:"glasgow",
            kicker:"For sale",
            head:"DRUMS. THEY’RE NOT MINE",
            deck:"Full kit, very loud. The owner’s through the wall, and he’s not been told about this advert.",
            body:"He’s a lovely man. He carries my messages up. He did my mother’s ceiling. I’ve nothing against him till about ten at night.\nIf you came on a Thursday he’d be out at his rehearsal, and you could have them down the stair in two trips.\nI’ve just realised he’ll have them with him. I’ve not been sleeping."
        ),
        Scoop(
            key:"small/chimes",
            area:"wick",
            kicker:"For sale",
            head:"WIND CHIMES. TAKE THEM",
            deck:"Bought on holiday in Devon, where they tinkled. They’ve not tinkled here.",
            body:"It’s like a cutlery drawer going down a stair. The dog’s moved in with my sister.\nI’ve tied them up with wool and they still do it. I put them in the shed, and now the shed does it.\nTwo pounds. Or I’ll give you two pounds. You’d have to be inland, and I’d want to know how far."
        ),
        Scoop(
            key:"small/table",
            area:"belfast",
            kicker:"Free to a good home",
            head:"TABLE. SEATS FOURTEEN, LOUDLY",
            deck:"Good oak, with a hymn book under one leg. They’ve all got tables of their own now.",
            body:"There’s the two of us at it now, and he has to ring me for the salt.\nThey all cut their names underneath. They think I don’t know. I’ve been under there with a torch.\nIt’s free to anybody who’ll fill it. I’ll know if you don’t, because I’ll be round."
        ),
        Scoop(
            key:"small/wellington",
            area:"orkney",
            kicker:"For sale",
            head:"ONE WELLINGTON, LEFT",
            deck:"Size nine, good tread. The right one’s in the sand off Sanday with the tide over it.",
            body:"It went in to the knee, and I’d to choose between the boot and the ferry.\nI see there’s a man on Westray advertising a right one, size nine, and I’d say much the same happened to him.\nI’ll buy his or he can buy mine. Or he can come over for his tea and we’ll take turns."
        )
    ]
}

// MARK: Hints. One for each edition, then three that print anywhere

private extension PressCopy {
    static let tips:[Scoop]=[
        Scoop(
            key:"tip/pips",
            area:"lizard",
            kicker:"Lift wanted",
            head:"I’LL BE BY THE PUMPS",
            deck:"Tin Can to Red Soil, any day. I won’t have my thumb out. My hands are full of flowers.",
            body:"Don’t hoot. Everybody hoots. Pull up, stop dead, and give me two little pips, and I’ll know it’s somebody decent.\nThere’s a few of us do this. You’ll see somebody stood at a garage with a bag and no car. They’ve not broken down.\nTake the bends as if I’m carrying something, because I am.\nM."
        ),
        Scoop(
            key:"tip/drawer",
            area:"truro",
            kicker:"Letters",
            head:"I WON MRS JELBERT",
            deck:"There’s a penny machine in Little Ope that doesn’t pay out money. It pays out people.",
            body:"There’s a tag on the shelf with a name on it. Don’t chase it. Wait for the little lighthouse to light up, and let go then.\nWhen mine dropped, Win opened a drawer in the change booth and took out a little red book in a child’s writing. It was what Mrs Jelbert had been saving up for.\nI’ve been back three times. It’s a big drawer."
        ),
        Scoop(
            key:"tip/ring",
            area:"west",
            kicker:"Letters",
            head:"THERE’S NO WIND IN THE GAP",
            deck:"A reader’s found the one warm place on the plain, and somebody’s been leaving things in it.",
            body:"Go round the stones with your hand out. Keep going till the wind stops. It’s only the one gap, and it’s about as wide as a door.\nWe used to have our sandwiches there. I went back last week and there was a tin in the grass, with £40 in it and a note saying YOUR TURN.\nI’ve made it sixty. I’m not saying which gap."
        ),
        Scoop(
            key:"tip/covers",
            area:"mk",
            kicker:"Letters",
            head:"EIGHT BOATS IN MILTON KEYNES",
            deck:"A younger reader’s been counting, and would like somebody to explain.",
            body:"There’s a long grey cover on a drive opposite the car place on H5. I asked what was under it and they said a boat.\nThen I found another one. I’ve been out on my bike and I’ve found eight, all the same length.\nI knocked at every house. They all went pink and said a boat.\nWe are ninety miles from the sea.\nAsha, 10"
        ),
        Scoop(
            key:"tip/cat",
            area:"yorkshire",
            kicker:"Lost",
            head:"CAT, ADMIRING THE VIEW",
            deck:"Ginger, one ear and a half. Goes off about teatime and comes back looking thoughtful.",
            body:"He’s not lost so much as out. He goes down the jennel by the big brick stacks and sits there till the sun’s gone.\nIf you see him, don’t shout. I shouted for two years. Then I went and sat down next to him to see what he was looking at.\nTake something to sit on. Take a stamp."
        ),
        Scoop(
            key:"tip/spuds",
            area:"cumbria",
            kicker:"Help yourself",
            head:"SPUDS. THEY’RE IN THE BATH",
            deck:"Behind the rescue hut at Eden. Bring a bag. Leave the taps alone.",
            body:"A man turned up once with a bath on his roof and never went home with it, so I’ve had it in earlies since. There’s more than I can eat.\nTake a bag to the chippy and they’ll see you right.\nDig down at the plug end. That’s where the good ones are, and there’s something under them for whoever bothers.\nSol"
        ),
        Scoop(
            key:"tip/dial",
            area:"glasgow",
            kicker:"Late night",
            head:"THE TEN THIRTY-ONE",
            deck:"It isn’t on any timetable. You’ll want a radio, and you’ll want to be sitting down.",
            body:"Park somewhere you can see the river. Turn to 98.5. They’ve two records and they’re both the same one, so you’ll know when you’ve found it.\nThen wait for half past ten, and wait one minute more.\nI used to get the last bus, and there was a woman on the announcements who’d hold it if she saw you running. I thought she’d retired."
        ),
        Scoop(
            key:"tip/oche",
            area:"highlands",
            kicker:"Advice",
            head:"LEAVE YOURSELF THIRTY-TWO",
            deck:"From a man who’s lost to Isla at the Old Ferry on a hundred and sixty evenings.",
            body:"Everybody goes for the big ones and gets stuck on something daft. Get down to thirty-two. Double sixteen finishes it. If you only hit the sixteen, you want double eight. Only hit the eight, and you want double four. It goes on being kind like that.\nDon’t watch her face. There’s nothing on it.\nThere’s a jar by the till, and most of it’s mine."
        ),
        Scoop(
            key:"tip/light",
            area:"wick",
            kicker:"Dunnet Head",
            head:"THERE ARE TWO LIGHTS",
            deck:"Everybody photographs the big one. Go back after dark and look lower down.",
            body:"The other one’s a bare bulb on a post, and it’s always on. There’s a board with it that asks for something you’ve been doing the whole road up.\nDo it, and then don’t drive off. Keep still and watch the bulb.\nI’m not telling you what it does. My wife’s seen it a hundred times and she still takes hold of my arm."
        ),
        Scoop(
            key:"tip/tin",
            area:"belfast",
            kicker:"Found, sort of",
            head:"WHO’S LEAVING THE FIFTEENS?",
            deck:"There’s a tin on the wall by the castle gate at Carrickfergus. West side. It’s never empty.",
            body:"You take one and you leave something. That’s all anybody knows. There’s been buttons in it, a wee drawing of a dog, and a postcard with the stamp on already.\nMy sister sat up all night to see who it was, with a blanket round her.\nIn the morning there was a fifteen on her knee."
        ),
        Scoop(
            key:"tip/seal",
            area:"orkney",
            kicker:"Nature notes",
            head:"SEAL PREFERS BRASS",
            deck:"He comes up by the slip at Kirkwall if you leave the car door open and the radio on.",
            body:"Engine off. He can’t stand an engine. He’ll come up about twenty yards out and look the other way, as if he’d only been passing.\nHe stays for anything with a tune. He goes under for the adverts, and he’s right.\nMy brother sang to him once. That was the end of that for a fortnight."
        ),
        Scoop(
            key:"tip/band-two",
            area:"scilly",
            kicker:"Over on Tresco",
            head:"BAND TWO, AFTER DARK",
            deck:"The old set in the watch house still works. Go over one night and keep very still.",
            body:"Band one’s the harbour, and now and then the football. Band two’s meant to be nothing.\nTurn it slowly. About two-thirds along there’s a kitchen, and it isn’t one of ours. You can hear a tap, and a clock, and somebody singing while they wash up.\nThen they put the light out and say goodnight. Nobody ever answers, so I do."
        ),
        Scoop(
            key:"tip/box",
            area:"all",
            kicker:"Telephones",
            head:"ELEVEN BOXES, ONE NUMBER",
            deck:"It’s written by the coin slot in red phone boxes from the Lizard to Wick. It isn’t rude.",
            body:"Our reporter rang it from Penrith with a pocketful of change. A woman answered before it had rung twice, and asked was he dry, had he eaten, and who was he really ringing for.\nHe said he was from the paper. She said that wasn’t what she’d asked.\nHe was on for forty minutes and he won’t say what about. He’s since rung his dad."
        ),
        Scoop(
            key:"tip/bird",
            area:"all",
            kicker:"Wanted",
            head:"CARS, OFF THE LIST",
            deck:"There’s a small black bird over the door at certain garages. Look up next time.",
            body:"I buy by the list, and the list changes. If it says taxi, I don’t want a very nice van.\nI pay on the day, and I pay by the state it’s in. I’ve never asked anybody where they got it, because I was brought up properly.\nMind the paint, love.\nB."
        ),
        Scoop(
            key:"tip/stones",
            area:"mk",
            kicker:"Letters",
            head:"YOUR DOOR SHOULD RATTLE",
            deck:"Advice for anybody who’s come by a Cairn Six and thinks there’s something wrong with it.",
            body:"It’s the pebbles. When you bought one, you put a stone in the passenger door, and nobody at the works ever told you to.\nThe proper way’s three. One from the bottom of the country, one from about the middle, and one from the top.\nThen shut the door and have a listen. That’s where you’ve been.\nA fitter, retired"
        )
    ]
}
