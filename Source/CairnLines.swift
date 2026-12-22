// Demonstrator: every spoken line in the job, what's written on the props, and what goes on screen.
// CAIRN.md says when each one plays.
// "print" is ink: a page, a sign, a dashboard. "ui" is on-screen text. Neither is a voice.
// {miles} is what the demonstrator's clock says now, like 211,306. {time} is the game clock, like 5.47.
// "/a" and "/b" are what follows from Jo's two replies. "ride" means Imogen is still in the car.
// The new voices are comfort, reg and imogen. The police are the usual ones, plus Kite.
// Nobody mentions rain, dark or the time of day, except road/marina/six, which plays at ten past six.

enum CairnLines {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - CORE

        // MARK: Meeting Comfort

        "ring": [
            ("kit", "Jo, a friend of mine needs a driver. She’s on H5. Comfort Zone. Big sign."),
            ("jo", "What does she sell, sofas?"),
            ("kit", "Cars. Comfort’s her name. Don’t buy one."),
        ],
        "near": [
            ("comfort", "You must be Jo. Kit said I’d know you by the parking."),
        ],
        "offer": [
            ("comfort", "Somebody’s about to crush the fastest car in Milton Keynes. It’s an estate."),
        ],
        "offer/a": [
            ("jo", "Whose is it?"),
            ("comfort", "Mine, more or less. If anybody shows you paperwork, less."),
        ],
        "offer/b": [
            ("jo", "Why me?"),
            ("comfort", "Kit says you’re quick, you’re honest and you can’t park. I can use two of those."),
        ],
        "terms": [
            ("comfort", "It’s a Cairn Six. There’s only two left, and they’re both up Car Park 4."),
            ("comfort", "There’s a woman who only wants the real one. The other one goes on a truck."),
            ("jo", "Who says which is real?"),
            ("comfort", "Reg, on the gate. In about six minutes he’s going to point."),
        ],
        "plipper": [
            ("comfort", "This is the plipper. It goes plip. It only opens mine, so that’s how you’ll know."),
            ("jo", "What if he points at yours?"),
            ("comfort", "He won’t."),
        ],

        // MARK: Three mugs

        "mugs": [
            ("comfort", "You’ll want a loaner. This is the key to the quick one. Keep your eye on it."),
        ],
        "mugs/pick": [
            ("comfort", "Go on, then. Which mug?"),
        ],
        "mugs/quick": [
            ("comfort", "Look at that. Good eye. That’s the quickest one I’ve got."),
        ],
        "mugs/brown": [
            ("comfort", "Look at that. Good eye. That one’s got character."),
            ("jo", "It’s brown."),
            ("comfort", "That’s the character."),
        ],
        "mugs/chair": [
            ("comfort", "Look at that. Good eye. That one comes with an armchair."),
            ("jo", "In it?"),
            ("comfort", "On it."),
        ],
        "mugs/lift": [
            ("jo", "There’s a key under every mug."),
            ("comfort", "There always is. People stop looking once they’ve won."),
        ],
        "mugs/skip": [
            ("jo", "I’ve got my own car."),
            ("comfort", "Suit yourself. You’d have won."),
        ],
        "leave": [
            ("comfort", "Mind the man with the boat when you pull out. It’s the car park with the big 4 on it."),
        ],
        "leave/board": [
            ("print", "You are now leaving the Comfort Zone"),
        ],

        // MARK: The drive out

        "out/why": [
            ("jo", "Why won’t he point at yours?"),
            ("comfort", "Reg and I had words."),
            ("jo", "What were they?"),
            ("comfort", "‘Back by six.’"),
        ],
        "advert": [
            ("comfort", "Is your car making a noise? Come to Comfort Zone. I’ll sell you a different noise."),
            ("comfort", "We’re on H5. If you’ve got as far as the M1, you’ve left your Comfort Zone."),
            ("comfort", "Comfort Zone. Sit down before you see the price."),
        ],
        "out/kit": [
            ("jo", "Kit, have you ever seen a Cairn Six?"),
            ("kit", "No. Never. Who’s asking?"),
            ("jo", "Me."),
            ("kit", "Was it blue? Don’t tell me. I’ve never seen one."),
        ],

        // MARK: Car Park 4

        "gate": [
            ("reg", "That’s a pound."),
            ("jo", "The sign says it’s free."),
            ("reg", "That’s the council’s sign."),
        ],
        "gate/foot": [
            ("reg", "You haven’t got a car."),
            ("jo", "Not yet."),
            ("reg", "Still a pound."),
        ],
        "gate/pay": [
            ("reg", "Hang on to that ticket. You can’t get out without it."),
            ("jo", "What if I lose it?"),
            ("reg", "Then you live here."),
        ],
        "gate/dodge": [
            ("reg", "Noted."),
        ],
        "gate/up": [
            ("reg", "I’m wanted on the roof. I’ve put the card up."),
        ],
        "card": [
            ("print", "Back by six"),
        ],
        "book": [
            ("print", "No. 1   C. Addo   41,870 miles   Out 4.10, back by six"),
            ("print", "No. 2   Barbara   Coffee Hall   Told her two"),
            ("print", "No. 3   Mr Iqbal   Bradwell   Told him two"),
            ("print", "No. 4   The twins   Beanhill   Told them two"),
        ],
        "book/before": [
            ("jo", "Two what?"),
        ],
        "book/after": [
            ("jo", "He’s told thirty people the same thing, and written it down every time."),
        ],
        "book/miles": [
            ("jo", "Hers went out with forty-one thousand on it. It can’t have come back with fourteen."),
        ],
        "tin": [
            ("print", "£312. Not mine."),
            ("print", "Still not mine."),
            ("jo", "Whose is it, then?"),
        ],
        "tin/take": [
            ("jo", "Well, he says it’s not his."),
        ],

        // MARK: Which one?

        "plip/both": [
            ("jo", "Plip. That’s opened it."),
            ("comfort", "That’s mine, then."),
            ("jo", "It’s opened the one upstairs as well."),
            ("comfort", "It only opens mine."),
            ("jo", "Then you’ve got two."),
        ],
        "plip/inside": [
            ("jo", "That’s two plips. I only pressed it once."),
        ],
        "plip/look": [
            ("comfort", "Then look at them properly. Everybody who bought one sat in mine first."),
        ],
        "clean/see": [
            ("jo", "Not a mark on it. That’s what the real one would look like."),
        ],
        "clean/seat": [
            ("jo", "There’s a big cushion on the driver’s side. Nobody’s ever sat on the other."),
        ],
        "clean/door": [
            ("jo", "Shuts like a bank."),
        ],
        "clean/miles": [
            ("print", "14,206"),
            ("jo", "Fourteen thousand miles. It’s barely been to Bletchley."),
        ],
        "clean/back": [
            ("jo", "There’s a week’s shopping in the back. The peas are still frozen."),
        ],
        "clean/sticker": [
            ("print", "Split Club. Social member."),
            ("jo", "That’s Kit’s club."),
        ],
        "tired/see": [
            ("jo", "This one’s had a life."),
        ],
        "tired/seat": [
            ("jo", "Both front seats are worn out. There was always somebody along for the ride."),
        ],
        "tired/door": [
            ("jo", "It rattles. The door’s full of pebbles."),
        ],
        "tired/paint": [
            ("print", "DEMONSTRATOR"),
            ("jo", "The letters have gone, but you can still read them."),
        ],
        "tired/miles": [
            ("print", "211,304"),
            ("jo", "Two hundred and eleven thousand. This one’s been out."),
        ],
        "tired/back": [
            ("jo", "Dog hair, a tow bar and a bit of wedding ribbon."),
        ],
        "found": [
            ("jo", "Yours isn’t the clean one. It’s the tatty one."),
            ("comfort", "It’s not tatty."),
            ("jo", "It says ‘Demonstrator’ down the side."),
            ("comfort", "That was me. I drove, they sat next to me, and then they bought one."),
        ],
        "stones": [
            ("jo", "Why’s the door full of pebbles?"),
            ("comfort", "It’s a cairn. Everybody who had a go put a stone in. It was my idea."),
            ("jo", "What’s it like on a roundabout?"),
            ("comfort", "The seaside."),
        ],

        // MARK: The roof

        "roof": [
            ("imogen", "Take your time, Mr Odell."),
            ("reg", "It’s a long car. I’ve not got to the end of it."),
        ],
        "roof/two": [
            ("jo", "Reg is up here with a woman. I can go and talk to her, or stay in the doorway."),
            ("comfort", "White coat? Don’t let her thank you for anything."),
            ("jo", "Have you met her?"),
            ("comfort", "I’ve seen the coat."),
        ],

        // MARK: From the doorway: the roll

        "hide": [
            ("imogen", "That was the other one."),
            ("reg", "Was it?"),
            ("imogen", "Shall we go and see?"),
        ],
        "city": [
            ("jo", "Comfort. How many did you say were left?"),
            ("comfort", "Two."),
            ("jo", "Go outside."),
        ],
        "city/boat": [
            ("comfort", "That boat over the road. It’s not a boat."),
            ("jo", "There’s twenty-nine of them."),
            ("comfort", "I’ve been waving at that man for years."),
        ],
        "city/why": [
            ("jo", "Why does it open all of them?"),
            ("comfort", "We only ever bought one alarm. We bought it thirty-one times."),
            ("jo", "And nobody noticed?"),
            ("comfort", "They’ve all been told there’s only one other."),
        ],
        "roll": [
            ("jo", "No engine. No lights. Don’t rattle."),
        ],
        "roll/pass": [
            ("imogen", "So is it this one, or the one upstairs?"),
            ("reg", "I’d want to see the other side."),
            ("imogen", "You’ve seen the other side."),
            ("reg", "Not since I’ve seen this side."),
        ],
        "roll/rattle": [
            ("imogen", "Something’s rattling."),
            ("reg", "That’s my knees."),
        ],
        "roll/brake": [
            ("imogen", "That wall’s gone red."),
            ("reg", "It does that."),
        ],
        "seen": [
            ("imogen", "Excuse me. That’s mine."),
            ("jo", "I know."),
            ("imogen", "Thank you for being honest."),
        ],
        "roll/ticket": [
            ("jo", "One ticket, one car. That’s nearly legal."),
        ],
        "roll/barrier": [
            ("jo", "I could’ve paid a pound and missed that."),
        ],

        // MARK: Into the light: the test drive

        "show": [
            ("imogen", "Are you with the truck?"),
        ],
        "show/a": [
            ("jo", "No. I’ve come for the car."),
            ("imogen", "So have I. It’s nice to meet somebody who’ll just say so."),
        ],
        "show/b": [
            ("jo", "No. Comfort sent me."),
            ("imogen", "She’s been very helpful. I gave her five hundred pounds for directions."),
        ],
        "show/offer": [
            ("jo", "Has anybody shown you what it does?"),
            ("imogen", "I don’t drive. I have eleven cars, and I’ve never heard one running."),
            ("jo", "Then you want a demonstrator."),
            ("imogen", "Are you one?"),
            ("jo", "I am today."),
        ],
        "show/alarm": [
            ("imogen", "May I hear the alarm? I’m told it’s original."),
        ],
        "show/city": [
            ("reg", "There’s nothing to look at over there. It’s only Milton Keynes."),
            ("imogen", "Is something flashing?"),
            ("jo", "Yes."),
            ("imogen", "Good. I like things to work."),
        ],
        "show/plan": [
            ("comfort", "You’ve put her in the car? How are you going to get her out?"),
            ("jo", "The ticket machine’s on the passenger side."),
            ("comfort", "So?"),
            ("jo", "So I can’t park."),
        ],
        "show/in": [
            ("imogen", "There are stones in this door."),
            ("jo", "One for everybody who’s ever sat there."),
            ("imogen", "I haven’t got one."),
        ],
        "show/where": [
            ("imogen", "Where are we going?"),
            ("jo", "The exit."),
            ("imogen", "And after that?"),
            ("jo", "H6."),
            ("imogen", "You’re very clear."),
        ],
        "show/last": [
            ("jo", "What do you want another car for?"),
            ("imogen", "I only keep the last one of anything. If there are two, I tidy up."),
            ("jo", "How many have you tidied up?"),
            ("imogen", "Nine."),
        ],

        // MARK: The ticket machine, H6

        "machine": [
            ("imogen", "You’ll need a ticket. Have mine. I always pay."),
        ],
        "machine/far": [
            ("imogen", "You’ve stopped rather a long way from it."),
            ("jo", "I can’t park. Ask anyone."),
            ("imogen", "I’ll get out, then."),
        ],
        "machine/gone": [
            ("imogen", "Oh, that’s very good."),
        ],
        "machine/report": [
            ("imogen", "I’d like to report a theft. They told me they were doing it. No, I was very impressed."),
        ],
        "machine/near": [
            ("imogen", "I can reach that. Well done. Most people stop miles away."),
            ("jo", "Do they."),
        ],
        "machine/miles": [
            ("imogen", "I think that’s somebody else’s machine."),
        ],

        // MARK: The truck, V8

        "truck": [
            ("bev", "Jo? That’s my truck on the V8 side. I’m meant to crush whichever one they send down."),
            ("jo", "Could you not?"),
            ("bev", "I’m having a sandwich, love. I’ve left the ramps down. I can’t see a thing from here."),
        ],
        "truck/good": [
            ("bev", "I didn’t see that, and it was beautiful."),
        ],
        "truck/bad": [
            ("bev", "That was my cab, love."),
            ("jo", "Sorry."),
            ("bev", "I still didn’t see it."),
        ],
        "truck/ride": [
            ("imogen", "That wasn’t in the brochure."),
        ],

        // MARK: On the road

        "police/pound": [
            ("nettle", "Dandelion, why have you stopped?"),
            ("dandelion", "There’s a man here wants a pound."),
            ("nettle", "Have you got a pound?"),
            ("dandelion", "I’ve got a card."),
        ],
        "police/dodged": [
            ("reg", "Straight through, officers. No charge. It’s blue, and it went that way."),
        ],
        "police/alarms": [
            ("nettle", "I’ve got twenty-nine car alarms, and nobody’ll tell me what sort of car."),
            ("dandelion", "Don’t they know?"),
            ("nettle", "They’ve been told not to say."),
        ],
        "police/cairn": [
            ("burdock", "Nettle, I’m behind a Cairn Six. There’s only two left."),
            ("nettle", "What’s it done?"),
            ("burdock", "Nothing. I’d just like to stay here for a bit."),
        ],
        "police/stolen": [
            ("nettle", "Burdock, that Cairn’s been stolen."),
            ("burdock", "I’d have done the same."),
        ],
        "others/one": [
            ("jo", "One’s just pulled out behind me. It’s in a dressing gown."),
            ("comfort", "The car?"),
            ("jo", "The driver."),
        ],
        "police/two": [
            ("burdock", "That’s the other one. Nettle, I’ve got both of them!"),
            ("nettle", "Deep breaths, Burdock."),
        ],
        "nel": [
            ("nel", "Line one says her car’s flashing, and there’s only two of them left."),
            ("nel", "Line two says the same. So does line three. Line four wants the football scores."),
        ],
        "police/three": [
            ("burdock", "Nettle."),
            ("nettle", "Go ahead."),
            ("burdock", "There’s three."),
        ],
        "kit": [
            ("kit", "Weird one. Nan’s rung from the car park. Her car just winked at her."),
            ("jo", "What sort of car?"),
            ("kit", "I can’t say. There’s only two left."),
        ],
        "police/four": [
            ("nettle", "Which one’s the stolen one?"),
            ("dandelion", "The blue one."),
        ],
        "police/five": [
            ("burdock", "It’s a demonstration."),
            ("nettle", "What are they demonstrating?"),
            ("burdock", "That there’s more than two."),
        ],
        "police/off": [
            ("nettle", "Stand down, all of you. I can’t arrest a colour."),
        ],
        "police/m1": [
            ("burdock", "It’s on the M1. I’m flat out, and it’s getting smaller."),
            ("nettle", "Come home, Burdock."),
        ],

        // MARK: On the road, with Imogen still in it

        "ride/steal": [
            ("imogen", "Are you stealing this?"),
            ("jo", "Yes."),
            ("imogen", "With me in it?"),
            ("jo", "That bit’s gone wrong."),
        ],
        "ride/out": [
            ("jo", "I can let you out anywhere you like."),
            ("imogen", "I’d rather see how it ends."),
        ],
        "ride/police": [
            ("imogen", "There’s a police car behind you."),
            ("jo", "I know."),
            ("imogen", "I only mention it because you’re indicating."),
        ],
        "ride/waving": [
            ("burdock", "There’s a woman in the passenger seat. She’s waving."),
            ("nettle", "For help?"),
            ("burdock", "No. Just waving."),
        ],
        "ride/comfort": [
            ("comfort", "Jo, that boat over the road’s not a boat."),
            ("jo", "I’ve got Imogen in the car."),
            ("imogen", "Hello, Comfort."),
            ("comfort", "Ah."),
            ("imogen", "I gave her five hundred pounds for directions. Didn’t she say?"),
        ],
        "ride/others": [
            ("imogen", "There’s another one. And another. Mr Odell told me two."),
            ("jo", "He tells everybody two."),
            ("imogen", "Then I’ve been lied to."),
            ("jo", "How does it feel?"),
            ("imogen", "New."),
        ],
        "ride/fast": [
            ("imogen", "Oh."),
            ("jo", "What?"),
            ("imogen", "So that’s what they’re for."),
        ],
        "ride/want": [
            ("jo", "Do you still want it, now there’s all these?"),
            ("imogen", "I do, actually. How odd."),
        ],

        // MARK: Three calls

        "call/comfort": [
            ("comfort", "Nobody stole my car, Jo. I took it, the day the works shut."),
            ("comfort", "Two and a half grand. I did eight wage packets, three hundred and twelve pounds each."),
            ("jo", "What did you keep?"),
            ("comfort", "Four pounds. I had chips."),
            ("jo", "Does Reg know?"),
            ("comfort", "Reg thinks it was the bank."),
        ],
        "call/reg": [
            ("reg", "That’s my number one you’ve got. She signed it out. ‘Back by six,’ she said."),
            ("jo", "You told everybody there were only two."),
            ("reg", "The first lady was off to the scrapyard. I said hers was one of two. She took it home."),
            ("reg", "So I kept saying it. Nobody ever scrapped one of the last two."),
            ("jo", "Nobody ever drove one, either."),
            ("reg", "Noted."),
        ],
        "call/imogen": [
            ("imogen", "The police tell me there are twenty-nine alarms. With our two, that’s thirty-one."),
            ("imogen", "I’ll pay you three hundred pounds a car for that button."),
            ("jo", "What do you want with thirty-one?"),
            ("imogen", "I don’t. I want one."),
            ("imogen", "I’ll be at the barrier."),
        ],
        "call/imogen/tip": [
            ("imogen", "It’s a better rate than Comfort had. I gave her five hundred for the pair."),
            ("jo", "You paid Comfort?"),
            ("imogen", "For directions. I’ve got the receipt."),
        ],
        "choice": [
            ("jo", "Two liars I like, and one honest woman I don’t."),
        ],
        "choice/ride": [
            ("imogen", "They’re both lying to you, you know."),
            ("jo", "I know."),
            ("imogen", "I only mention it because you’re smiling."),
        ],

        // MARK: The last word goes to whoever Jo is driving away from

        "plea/comfort": [
            ("comfort", "Tell people there’s thirty-one and they’ll drive them. Tell them two and they’ll dust them."),
            ("comfort", "I’ve sold cars all my life, and I’m the honest one here. Do you know how that feels?"),
            ("jo", "You told me it was yours."),
            ("comfort", "More or less."),
        ],
        "plea/reg": [
            ("reg", "There’s thirty people with something under a cover that makes them feel lucky."),
            ("reg", "She’ll tell them it’s only a car."),
            ("jo", "It is only a car, Reg."),
            ("reg", "You’ve driven it. Is it?"),
        ],
        "plea/kit": [
            ("kit", "Nan’s just been overtaken by the other one. She’s so happy she can’t speak."),
            ("kit", "Whoever did this, I owe them a drink."),
        ],

        // MARK: The pitch

        "pitch/near": [
            ("comfort", "I can hear it from my desk. I can hear the stones."),
        ],
        "pitch/clean": [
            ("comfort", "Every mark on that’s one of mine."),
        ],
        "pitch/dents": [
            ("comfort", "I know every mark on this car. I don’t know that one. Or that one."),
        ],
        "pitch/wreck": [
            ("comfort", "Is that all of it?"),
            ("jo", "The rest’s on H6."),
        ],
        "pitch/seat": [
            ("jo", "You’re on the wrong side."),
            ("comfort", "Two years I drove this. I never once sat here."),
            ("comfort", "Look at all these stones. I only ever heard them."),
            ("comfort", "So this is what they were buying."),
        ],
        "pitch/real": [
            ("comfort", "They’re all real, Jo. I sold every one of them. Sunday, ten o’clock, they’re coming out."),
        ],
        "pitch/a": [
            ("jo", "It was Reg. He told every one of them theirs was one of the last two."),
            ("comfort", "Reg did? Reg can’t order chips without going red."),
            ("jo", "Nobody’s scrapped one since."),
            ("comfort", "And here’s me about to spoil it for him."),
        ],
        "pitch/a/tin": [
            ("jo", "He’s got your three hundred and twelve pounds in a tin."),
            ("comfort", "The daft man. He was meant to spend it."),
        ],
        "pitch/b": [
            ("jo", "You sold her the directions."),
            ("comfort", "Five hundred pounds. I thought she was going to look after them."),
            ("jo", "Did you ask?"),
            ("comfort", "I gave her a receipt. Here, take the money. I don’t want it in the building."),
        ],
        "pitch/boat": [
            ("comfort", "Him with the boat’s been over. If there’s thirty-one, he’d rather have his drive back."),
            ("comfort", "It’s yours for a pound. It’s got to be a pound. I don’t do presents."),
        ],
        "pitch/pound": [
            ("comfort", "Look at that. Good eye."),
        ],
        "receipt/pitch": [
            ("print", "31 left. Everybody out."),
        ],

        // MARK: The Marina

        "marina/near": [
            ("reg", "Slow down for the ducks."),
        ],
        "marina/miles": [
            ("reg", "Miles?"),
            ("jo", "{miles}."),
            ("reg", "It was forty-one thousand when she left. She’s been the long way round."),
        ],
        "marina/in": [
            ("print", "No. 1   In {time}"),
            ("reg", "Late."),
        ],
        "marina/clean": [
            ("reg", "No damage. I’ll have to think how you spell that."),
        ],
        "marina/dents": [
            ("reg", "Noted. Noted. Noted. I’ll want another page."),
        ],
        "marina/real": [
            ("jo", "So which one’s the real one?"),
            ("reg", "They’re all real. I signed them out."),
        ],
        "marina/a": [
            ("jo", "It wasn’t the bank, Reg. She sold it to pay you all."),
            ("reg", "Three hundred and twelve pounds. I never spent it."),
            ("jo", "Why not?"),
            ("reg", "I didn’t know who to thank."),
        ],
        "marina/b": [
            ("jo", "She says sorry it’s late."),
            ("reg", "Did she?"),
            ("jo", "No."),
            ("reg", "No. That’s more like her."),
        ],
        "marina/tin": [
            ("reg", "There was a tin in my booth. It wasn’t mine."),
        ],
        "marina/tin/back": [
            ("jo", "It’s all there. It was Comfort’s. She did the wages, not the bank."),
            ("reg", "You took it before you knew that."),
            ("jo", "Yes."),
            ("reg", "Well. That’s two things come back in one day."),
        ],
        "marina/tin/deny": [
            ("jo", "What tin?"),
            ("reg", "Noted."),
            ("reg", "The bus goes from over the road."),
        ],
        "marina/ear": [
            ("reg", "This takes the same battery as my ear. Say something."),
            ("jo", "Something."),
            ("reg", "That’s better. I’d been guessing."),
        ],
        "marina/callers": [
            ("reg", "I’ve had six of them on the phone, thrilled to bits. They all saw the other one."),
            ("jo", "They saw each other."),
            ("reg", "That’s the one."),
        ],
        "marina/out": [
            ("print", "No. 1   Jo   Out {time}, back by six"),
            ("jo", "Which six?"),
            ("reg", "Whichever you like."),
        ],
        "receipt/marina": [
            ("print", "2 left. One’s yours."),
        ],
        "receipt/marina/deny": [
            ("print", "1 in. None out."),
        ],

        // MARK: Either of those, with Imogen getting out

        "ride/stone": [
            ("imogen", "I’ve found a stone. May I?"),
        ],
        "pitch/ride": [
            ("imogen", "Hello, Comfort. I’d like to learn to do that."),
            ("comfort", "Do what?"),
            ("imogen", "All of it. Except the parking."),
        ],
        "marina/ride": [
            ("imogen", "You told me there were two, Mr Odell."),
            ("reg", "There are two."),
            ("imogen", "I won’t argue. Who could teach me to drive one?"),
            ("reg", "Comfort. There’s only one of her left."),
        ],

        // MARK: Back to the barrier

        "sell/near": [
            ("imogen", "You came back. People don’t, as a rule."),
        ],
        "sell/far": [
            ("imogen", "Closer, please. I’m not getting out for you twice."),
        ],
        "sell/far/roll": [
            ("imogen", "A little closer, please."),
        ],
        "sell/ask": [
            ("imogen", "Thirty-one cars. That’s nine thousand, three hundred pounds. Do count it."),
        ],
        "sell/yes": [
            ("jo", "It’s all there."),
            ("imogen", "It always is. I’ll take the car too. That one’s already mine."),
            ("imogen", "I’d have gone to five hundred each. I thought you’d want to know."),
            ("jo", "I didn’t."),
        ],
        "sell/no": [
            ("jo", "No. I’ve changed my mind."),
            ("imogen", "That’s all right. It’s quite rare."),
        ],
        "sell/walk": [
            ("jo", "Right. Bus."),
        ],
        "receipt/sell": [
            ("print", "1 left."),
        ],
        "sell/kit": [
            ("kit", "Nan’s sold her car. A woman came to the door. Very polite. Paid cash."),
            ("jo", "Is she all right?"),
            ("kit", "She cried, then she counted it. What I don’t get is how anyone knew it was there."),
            ("jo", "No idea."),
        ],

        // MARK: Keeping it

        "keep": [
            ("comfort", "You’ve gone straight past, Jo. That’s my car."),
            ("jo", "More or less."),
        ],
        "keep/reg": [
            ("reg", "I’ve got you down as out. Back by six."),
            ("jo", "Which six?"),
            ("reg", "That’s what I should have asked her."),
        ],
        "receipt/keep": [
            ("print", "1 out. Not back yet."),
        ],
        "keep/late": [
            ("comfort", "You took your time."),
            ("jo", "So did you."),
        ],

        // MARK: The wrong car

        "wrong/door": [
            ("comfort", "Shut the door. Does it rattle?"),
            ("jo", "No."),
            ("comfort", "Then that’s not mine."),
        ],
        "wrong/kit": [
            ("kit", "Jo, somebody’s nicked Nan’s car. I can’t say what it is, but it’s blue."),
            ("jo", "Has it got shopping in the back?"),
            ("kit", "Yes! How did you know?"),
            ("jo", "Give me two minutes."),
        ],
        "wrong/back": [
            ("kit", "It’s turned up. Same space. Nan says somebody’s moved her cushion."),
        ],
        "wrong/reg": [
            ("reg", "That’s Dilys’s. She’ll be out in a minute. Third bay from the stairs."),
        ],
        "wrong/imogen": [
            ("imogen", "That isn’t yours or mine. I’d put it back."),
        ],
        "wrong/pitch": [
            ("comfort", "That’s not mine. It’s very clean, though."),
            ("comfort", "Fifteen hundred pounds, and I’ve never met you."),
        ],
        "wrong/sold": [
            ("jo", "Done."),
            ("comfort", "Take the shopping out. I’m not an animal."),
        ],
        "wrong/no": [
            ("jo", "It’s Kit’s nan’s."),
            ("comfort", "Dilys? I sold her that. Take it back. And put her cushion straight."),
        ],
        "wrong/truck": [
            ("bev", "They’ve given me the tatty one. I’ve told them the crusher’s broken."),
            ("jo", "Is it?"),
            ("bev", "It’s about to be."),
        ],
        "receipt/wrong": [
            ("print", "Sold as seen."),
        ],

        // MARK: When it goes wrong

        "clock/half": [
            ("comfort", "Three minutes, Jo. He can only look at it for so long."),
        ],
        "clock/low": [
            ("comfort", "One minute. He’ll have to take his hands out of his pockets."),
        ],
        "clock/last": [
            ("reg", "Well. If you want me to point."),
        ],
        "fail/point": [
            ("imogen", "Thank you, Mr Odell. You can put your arm down now."),
        ],
        "fail/point/two": [
            ("imogen", "Thank you, Mr Odell. You were quicker that time."),
        ],
        "fail/caught": [
            ("burdock", "Out you get. Mind the door. Not your head, the door."),
        ],
        "fail/caught/two": [
            ("nettle", "What are you charging them with?"),
            ("burdock", "Taking it without me."),
        ],
        "fail/caught/ride": [
            ("imogen", "They were stealing it, officer, and I’d like to say how well they did it."),
        ],
        "fail/wreck": [
            ("comfort", "How bad is it?"),
            ("jo", "There’s only one left."),
        ],
        "fail/wreck/after": [
            ("comfort", "How bad is it?"),
            ("jo", "There’s only thirty left."),
        ],
        "fail/wreck/two": [
            ("comfort", "I’m going to start hiding them from you."),
        ],
        "fail/left": [
            ("comfort", "You’ve left it? It’s not a bus, Jo."),
        ],
        "fail/left/two": [
            ("comfort", "You’ve left it again. It’ll take it personally."),
        ],
        "retry/one": [
            ("comfort", "Go again, Jo. I’ve put the mugs back."),
        ],
        "retry/two": [
            ("comfort", "He can stand there all day, can Reg. He’s like a heron."),
        ],
        "retry/three": [
            ("kit", "She’s just asked if I’ve got any other friends."),
        ],

        // MARK: - OPTIONAL

        // MARK: Looking round the pitch

        "look/banner": [
            ("print", "ONLY 2 LEFT"),
            ("jo", "There’s eleven of them."),
            ("comfort", "There’s two left at that price."),
            ("jo", "What about the other nine?"),
            ("comfort", "Cheaper."),
        ],
        "look/cards": [
            ("print", "Sit down first."),
            ("print", "Drives."),
            ("print", "Ask about the smell."),
            ("print", "One careful owner, then her son."),
        ],
        "look/brochure": [
            ("print", "The Cairn Six"),
            ("print", "The fastest car on the estate"),
            ("print", "Shown with demonstrator"),
            ("jo", "Is that your hand?"),
            ("comfort", "That hand sold thirty cars."),
        ],
        "look/boat": [
            ("jo", "What’s he got under that cover?"),
            ("comfort", "Boat. He never takes it anywhere."),
        ],
        "look/chair": [
            ("comfort", "That’s the closing chair. Nobody’s ever got out of it for less than two grand."),
        ],
        "offer/wait": [
            ("comfort", "Have a think, Jo. Have a sit down. That’s how I get people."),
        ],
        "offer/later": [
            ("comfort", "Don’t leave it too long. I’ve only got the one job left."),
        ],

        // MARK: On the way there

        "out/name": [
            ("jo", "You say my name a lot."),
            ("comfort", "It’s so you feel valued, Jo."),
        ],
        "out/chair": [
            ("jo", "People keep waving at the armchair."),
            ("comfort", "Wave back. That’s advertising."),
        ],
        "out/brown": [
            ("comfort", "How’s the brown one?"),
            ("jo", "Brown."),
        ],
        "out/quick": [
            ("jo", "This one’s quick."),
            ("comfort", "That’s nothing. Wait till you’ve had mine."),
        ],
        "out/roundabouts": [
            ("jo", "How many roundabouts is it?"),
            ("comfort", "Don’t count them. That’s how they get you."),
        ],
        "out/stopped": [
            ("comfort", "Are you parked, or have you just stopped? Kit says it’s hard to tell."),
        ],
        "out/far": [
            ("comfort", "It’s concrete, Jo, and it’s got a 4 on it. You’re nowhere near it."),
        ],
        "out/strip": [
            ("print", "Cairn Six, 1:43"),
            ("print", "Only 2 left"),
            ("jo", "Everything round here’s down to two."),
        ],

        // MARK: At the booth

        "gate/reg": [
            ("reg", "Reg?"),
            ("jo", "Is that a question?"),
            ("reg", "It’s also my name."),
        ],
        "gate/miles": [
            ("reg", "Miles?"),
            ("jo", "What, today?"),
            ("reg", "On the clock. I like to write it down."),
        ],
        "gate/four": [
            ("jo", "Where are car parks one, two and three?"),
            ("reg", "There aren’t any. They thought four sounded established."),
        ],
        "gate/hedge": [
            ("reg", "That roundabout was my dad’s top field. They said they’d keep the hedge."),
            ("jo", "Did they?"),
            ("reg", "They kept a hedge."),
        ],
        "gate/who": [
            ("jo", "Who do you work for, the council?"),
            ("reg", "The council thinks it’s the shopping centre."),
            ("jo", "What does the shopping centre think?"),
            ("reg", "The council."),
        ],
        "gate/chair": [
            ("reg", "Something’s come off your roof."),
            ("jo", "It’s an armchair. It’s Comfort’s."),
            ("reg", "It would be."),
        ],
        "book/dilys": [
            ("print", "No. 17   Dilys   Stantonbury   Told her two"),
            ("print", "Drives it anyway. Thursdays, for the big shop"),
            ("jo", "Good for Dilys."),
        ],

        // MARK: Upstairs

        "plip/play": [
            ("comfort", "Are you playing with that?"),
            ("jo", "No."),
        ],
        "clean/start": [
            ("jo", "This is a bit easy."),
        ],
        "roof/wait": [
            ("reg", "There’s a draught from that doorway."),
        ],
        "roof/wait/two": [
            ("imogen", "You’re back at the bonnet, Mr Odell."),
            ("reg", "It’s where I started."),
        ],
        "show/wall": [
            ("imogen", "Should you be this close to the wall?"),
            ("jo", "No."),
            ("imogen", "Thank you."),
        ],
        "show/slow": [
            ("imogen", "Is it always this slow?"),
            ("jo", "Only indoors."),
        ],
        "machine/again": [
            ("imogen", "Take your time. It’s nice, going backwards."),
        ],

        // MARK: On the road

        "police/look": [
            ("burdock", "It’s a Cairn Six. Give me a minute."),
        ],
        "police/trolleys": [
            ("nettle", "And the supermarket says all its trolleys have stopped."),
            ("burdock", "Stopped doing what?"),
        ],
        "police/dentist": [
            ("dandelion", "There’s a man in pyjamas waving at me."),
            ("nettle", "Is he the one we’re after?"),
            ("dandelion", "I hope not. He’s my dentist."),
        ],
        "police/boot": [
            ("burdock", "I’ve stopped one."),
            ("nettle", "Is it the stolen one?"),
            ("burdock", "No. He’s showing me the boot."),
        ],
        "police/thistle": [
            ("nettle", "Thistle, how many of them can you see?"),
            ("thistle", "(two clicks)"),
            ("nettle", "Two. Thank you. Finally."),
        ],
        "police/kite": [
            ("kite", "I can see four of them."),
            ("nettle", "Which one’s driving like it’s stolen?"),
            ("kite", "All of them."),
        ],
        "others/teeth": [
            ("jo", "There’s a lad behind me brushing his teeth."),
            ("comfort", "Mirror, signal, rinse."),
        ],
        "others/suit": [
            ("jo", "There’s an old boy in a suit and tie. He looks like he’s been sat waiting."),
            ("comfort", "I think he has."),
        ],
        "others/hat": [
            ("jo", "This one’s come out in a wedding hat."),
            ("comfort", "Well, it’s an occasion."),
        ],
        "others/pip": [
            ("jo", "When I pip, they all pip back."),
            ("comfort", "Do it again."),
        ],
        "others/slow": [
            ("comfort", "Don’t lose them, Jo. Some of them are eighty."),
        ],
        "covers": [
            ("jo", "I thought everybody round here had a boat."),
            ("comfort", "So did I."),
        ],
        "seaside": [
            ("jo", "It does sound like the seaside."),
        ],
        "fast": [
            ("jo", "I’ve just overtaken a Vesper in an estate with a tow bar."),
        ],
        "m1": [
            ("comfort", "Is that the M1? You’ve left your Comfort Zone, Jo."),
        ],
        "hit/one": [
            ("comfort", "I felt that, and I’m in an office."),
        ],
        "hit/two": [
            ("comfort", "Is it still an estate?"),
        ],
        "hit/cairn": [
            ("jo", "Sorry! Lovely car."),
        ],
        "loaner": [
            ("comfort", "Where’s my loaner?"),
            ("jo", "Parked."),
            ("comfort", "Kit says you can’t."),
        ],
        "ride/kerb": [
            ("imogen", "Was that the kerb?"),
            ("jo", "Yes."),
            ("imogen", "It felt like two."),
        ],
        "ride/advert": [
            ("imogen", "She’s quite right. It is a different noise."),
        ],
        "ride/barn": [
            ("imogen", "I keep mine in a barn with the heating on."),
            ("jo", "Do they like it?"),
            ("imogen", "I’ve never asked."),
        ],

        // MARK: If Jo's had it painted

        "paint/comfort": [
            ("comfort", "What have you done to my blue?"),
        ],
        "paint/reg": [
            ("reg", "It went out blue."),
        ],
        "paint/imogen": [
            ("imogen", "I’m taking forty pounds off for the paint."),
        ],

        // MARK: At the end

        "pitch/park/far": [
            ("comfort", "Kit was right about the parking."),
        ],
        "pitch/park/good": [
            ("comfort", "I thought you couldn’t park."),
            ("jo", "It comes and goes."),
        ],
        "pitch/chair": [
            ("comfort", "Where’s my armchair?"),
            ("jo", "Reg is sitting in it."),
            ("comfort", "Is he? How does he look?"),
            ("jo", "Comfortable."),
        ],
        "marina/pound": [
            ("reg", "You owe me a pound."),
            ("jo", "Still?"),
            ("reg", "It’s in the book."),
        ],
        "marina/chair": [
            ("jo", "Is that Comfort’s armchair?"),
            ("reg", "It came off your roof."),
        ],
        "marina/point": [
            ("jo", "Were you really going to point at it?"),
            ("reg", "I was going as slowly as I could."),
        ],
        "marina/cover": [
            ("reg", "It’ll want a cover."),
            ("jo", "No, it won’t."),
        ],

        // MARK: - EXTRAS

        // MARK: Calls on the road, after the pitch

        "road/pitch/sunday": [
            ("comfort", "Twenty-two came out on Sunday. The old boy in the suit had to pull over."),
            ("jo", "Engine?"),
            ("comfort", "Eyes."),
        ],
        "road/pitch/sellers": [
            ("comfort", "Three of them want shot of theirs. They don’t like it now there’s others."),
            ("jo", "What are you giving them?"),
            ("comfort", "Sympathy, and eight hundred pounds."),
        ],
        "road/pitch/miles": [
            ("comfort", "Reg came by. He stood at my gate for an hour."),
            ("jo", "What did he say?"),
            ("comfort", "‘Miles?’"),
        ],
        "road/pitch/chair": [
            ("comfort", "Reg has gone off with my closing chair. He says I’ll have it back by six."),
            ("jo", "Which six?"),
            ("comfort", "I never asked."),
        ],
        "road/pitch/seven": [
            ("comfort", "I went to see Reg. There’s just a card in the window. ‘Back by six.’"),
            ("jo", "Was he?"),
            ("comfort", "I waited till seven."),
        ],
        "road/pitch/tin": [
            ("comfort", "Somebody’s robbed Reg’s booth. They took a tin."),
            ("jo", "What was in it?"),
            ("comfort", "You know what was in it, Jo."),
        ],
        "road/pitch/imogen": [
            ("imogen", "I’ve withdrawn my report. It isn’t the car I bought. I bought one of two."),
            ("jo", "What are you collecting now?"),
            ("imogen", "Lighthouses."),
            ("jo", "Leave them alone."),
        ],
        "road/pitch/nan": [
            ("kit", "Nan’s joined the Split Club properly. She wants to race your boat."),
            ("jo", "It’s not a boat."),
            ("kit", "She says it corners like one."),
        ],
        "road/pitch/police": [
            ("burdock", "I’m off on Sunday. There’s a thing with some cars."),
            ("nettle", "What sort of cars?"),
            ("burdock", "I can say now. It’s lovely."),
        ],

        // MARK: Calls on the road, after the Marina

        "road/marina/chips": [
            ("reg", "I took her the tin. She wouldn’t have it back."),
            ("jo", "So what did you do?"),
            ("reg", "We had chips. There’s three hundred and four pounds left."),
        ],
        "road/marina/slowed": [
            ("reg", "She drove past the booth today. Slowed right down."),
            ("jo", "Did she stop?"),
            ("reg", "She read the card."),
        ],
        "road/marina/bill": [
            ("comfort", "I’m sending you a bill for the loaner. Daily rate."),
            ("jo", "I had it ten minutes."),
            ("comfort", "I’ve gone from the day the works shut."),
        ],
        "road/marina/nel": [
            ("nel", "I’ve had six people ring in about a car they say they can’t tell me about."),
            ("jo", "Was it blue?"),
            ("nel", "How does everybody know it’s blue?"),
        ],
        "road/marina/boats": [
            ("imogen", "I’ve knocked at every house with a grey cover. They all told me it was a boat."),
            ("jo", "Did you believe them?"),
            ("imogen", "No. But nobody’s ever lied to me so nicely."),
        ],
        "road/marina/six": [
            ("reg", "It’s ten past six."),
            ("jo", "You said whichever six I like."),
            ("reg", "I know. I just like saying it."),
        ],
        "road/marina/tin": [
            ("reg", "It’s Reg. If that tin turns up, I’m here till six."),
        ],

        // MARK: Calls on the road, after the barrier

        "road/sell/comfort": [
            ("comfort", "Him over the road’s sold his boat. There’s a clean patch where it was."),
            ("jo", "Comfort."),
            ("comfort", "Don’t. I sold her the directions. You only sold her the button."),
        ],
        "road/sell/nel": [
            ("nel", "Milton Keynes has gone quiet. I miss them ringing up not to tell me things."),
        ],
        "road/sell/bev": [
            ("bev", "That Imogen can’t drive, so I’m doing her rounds. I’ve signed for thirty crushed."),
            ("jo", "Thirty."),
            ("bev", "Come and see me when you’re passing, love. Bring a torch."),
        ],
        "yard/sell": [
            ("jo", "They’re all here."),
            ("bev", "I’ll crush a car nobody wants. Every one of these had a blanket on."),
            ("jo", "You could’ve told me."),
            ("bev", "You sold them, love. I thought I’d let you have a think."),
        ],
        "yard/sell/double": [
            ("bev", "I got the blame once for a slip I never signed. So I’ve signed thirty that aren’t true."),
            ("jo", "Does that make it even?"),
            ("bev", "It makes it neat."),
        ],
        "receipt/yard": [
            ("print", "31 left. 30 of them round the back."),
        ],

        // MARK: Calls on the road, if Jo kept it

        "road/keep/stolen": [
            ("comfort", "I’ve reported it stolen."),
            ("jo", "Again?"),
            ("comfort", "It’s true this time."),
        ],
        "road/keep/reg": [
            ("reg", "I’ve left your line open."),
            ("jo", "I might be a while."),
            ("reg", "I’ve had practice."),
        ],
        "road/keep/burdock": [
            ("burdock", "There it is. I’m not stopping it. I’m only saying hello."),
            ("nettle", "It’s stolen, Burdock."),
            ("burdock", "It’s being looked after."),
        ],
        "road/keep/plip": [
            ("nettle", "It’s all those alarms again."),
            ("burdock", "I’ll go."),
            ("nettle", "I know you will."),
        ],

        // MARK: Calls on the road, after selling the wrong one

        "road/wrong/bus": [
            ("kit", "Nan’s back on the bus. She takes the cushion."),
            ("jo", "I’ll keep an eye out."),
            ("kit", "Thanks, Jo. I knew you’d help."),
        ],
        "road/wrong/wipers": [
            ("comfort", "I’ve sold that clean one. Little old lady. Knew exactly where the wipers were."),
            ("jo", "Comfort. That’s Kit’s nan."),
            ("comfort", "I know that now. I let her beat me down to a pound."),
        ],

        // MARK: Calls on the road, if Imogen stayed in the car

        "road/ride/lesson": [
            ("comfort", "I’m teaching Imogen Last to drive. She says thank you to the gears."),
            ("jo", "Is she any good?"),
            ("comfort", "No. She keeps telling me so."),
        ],
        "road/ride/plates": [
            ("burdock", "There’s a priceless car on H5 with L-plates on. It’s doing nine miles an hour."),
            ("nettle", "Which lane?"),
            ("burdock", "Several."),
        ],
        "road/ride/leaf": [
            ("imogen", "I took one out of the barn today. It’s got a leaf on it now."),
            ("jo", "Did you wash it?"),
            ("imogen", "I’ve left the leaf."),
        ],
        "road/ride/shed": [
            ("imogen", "I thought I had the last one of something. There’s a man in Olney with another."),
            ("jo", "What are you going to do?"),
            ("imogen", "I thought we might go for a drive."),
        ],

        // MARK: On the radio

        "advert/pitch": [
            ("comfort", "Comfort Zone. I used to say there were only two left. There’s thirty-one."),
            ("comfort", "I’ve got three out the front. They’re not rare. They’re just very good."),
        ],
        "advert/marina": [
            ("comfort", "Is somebody you know driving round in your old car? Come to Comfort Zone."),
            ("comfort", "I’ve got tissues, and I’ve got a brown one."),
        ],
        "advert/sell": [
            ("comfort", "Comfort Zone’s shut today. Look after what you’ve got."),
        ],
        "advert/keep": [
            ("comfort", "Comfort Zone. Jo, if you’re listening to this in my car, the heater sticks."),
            ("comfort", "Pull it out and push. Everybody else, we’re on H5."),
        ],
        "advert/again": [
            ("comfort", "Ever wanted to steal a car and not get told off? Comfort Zone. Forty pounds a head."),
            ("comfort", "Dressing gowns can be hired. Reg is real."),
        ],
        "tide/pitch": [
            ("nel", "Milton Keynes has found twenty-nine cars it was keeping from itself."),
            ("nel", "They’re out on Sunday at ten. You don’t have to get dressed."),
        ],
        "tide/marina": [
            ("nel", "A very rare car’s been seen in Milton Keynes. By six people, in six places."),
        ],
        "tide/sell": [
            ("nel", "If you had something under a cover and you miss it, ring in. I’ve got time."),
        ],
        "tide/keep": [
            ("nel", "Police are looking for a blue estate. I’m told it sounds like the seaside."),
        ],
        "tide/wrong": [
            ("nel", "Has anybody found a blue estate with a week’s shopping in it? Dilys wants her peas."),
        ],

        // MARK: Going back

        "back/mugs": [
            ("comfort", "Look at that. Good eye."),
            ("jo", "There’s one under all of them."),
            ("comfort", "Keep your voice down. I’ve got a customer."),
        ],
        "back/booth/pitch": [
            ("print", "Back by six"),
            ("jo", "Which six, Reg?"),
        ],
        "back/booth/marina": [
            ("jo", "Do I owe you a pound?"),
            ("reg", "You’ve paid."),
            ("jo", "That was ages ago."),
            ("reg", "It was a very good pound."),
        ],
        "back/booth/sell": [
            ("reg", "Mind the book. The ink’s wet."),
            ("jo", "What are you doing?"),
            ("reg", "Crossing out."),
        ],
        "back/booth/keep": [
            ("reg", "Miles?"),
            ("jo", "I’m not bringing it back, Reg."),
            ("reg", "I only asked for the miles."),
        ],
        "back/boat": [
            ("jo", "‘Long Stay.’ That’s a good name for a boat."),
            ("reg", "It’s off a car park. I had it spare."),
        ],
        "back/strip": [
            ("print", "Cairn Six, 1:43"),
            ("print", "Only 31 left"),
        ],
        "stone/first": [
            ("jo", "One from the bottom."),
        ],
        "stone/middle": [
            ("jo", "One from the middle."),
        ],
        "stone/last": [
            ("jo", "And one from the top."),
        ],

        // MARK: The second run. Comfort's selling tickets

        "again/ring": [
            ("kit", "Comfort’s selling tickets to the robbery. Forty pounds a head."),
            ("jo", "Which robbery?"),
            ("kit", "Yours."),
        ],
        "again/offer": [
            ("comfort", "Forty people want to watch you steal a car. They’ve paid, so be good."),
        ],
        "again/a": [
            ("jo", "Who’s playing Imogen?"),
            ("comfort", "Imogen. She’s bought a ticket as well."),
        ],
        "again/b": [
            ("jo", "Is Reg all right with this?"),
            ("comfort", "He wanted a line. I’ve given him three."),
        ],
        "again/marina/offer": [
            ("comfort", "Forty people have paid to see the last two. You’re stealing one of them."),
        ],
        "again/marina/a": [
            ("jo", "Do they know there’s more than two?"),
            ("comfort", "It’s on the ticket. Very small."),
        ],
        "again/keep/offer": [
            ("comfort", "Put it back where you found it, Jo. I’ve sold forty people a robbery."),
        ],
        "again/wrong/offer": [
            ("comfort", "The other one’s still up there. The tatty one. The one I asked you for."),
        ],
        "again/wrong/a": [
            ("jo", "You still paid me for the other one."),
            ("comfort", "I know. Then I sold it for a pound. I’ve had better weeks."),
        ],
        "again/wrong/b": [
            ("jo", "Does Kit know it was me?"),
            ("comfort", "No. Kit says you’re honest. I didn’t like to spoil it."),
        ],
        "again/plipper": [
            ("comfort", "Don’t press it till they’ve all sat down."),
        ],
        "again/leave": [
            ("comfort", "Try and look as if you’ve never been there before."),
        ],
        "again/gate": [
            ("reg", "Oh no. A stranger."),
            ("jo", "Hello, Reg."),
            ("reg", "You’re not supposed to know me."),
        ],
        "again/roof": [
            ("reg", "I shall point at one of these cars. But which?"),
            ("imogen", "He’s been practising in the booth."),
        ],
        "again/hide": [
            ("imogen", "There’s somebody in the doorway."),
            ("reg", "No there isn’t."),
            ("imogen", "Is that one of your lines?"),
            ("reg", "It is now."),
        ],
        "again/pass": [
            ("imogen", "So is it this one, or the one upstairs?"),
            ("reg", "Line?"),
            ("imogen", "‘I’d want to see the other side.’"),
            ("reg", "I’d want to see the other side."),
        ],
        "again/show": [
            ("imogen", "I’m meant to ask if you’re with the truck. I know you’re not."),
            ("jo", "You could pretend."),
            ("imogen", "I’ve tried. It makes me cough."),
        ],
        "again/city": [
            ("reg", "There’s nothing to look at over there. It’s only Milton Keynes."),
            ("imogen", "It’s lovely, actually."),
        ],
        "again/machine": [
            ("imogen", "This is where I get out and you leave me here."),
            ("jo", "That’s right."),
            ("imogen", "I’ve been looking forward to it."),
        ],
        "again/police": [
            ("burdock", "I’m not on duty. I’ve bought a ticket. Go round again."),
        ],
        "again/police/two": [
            ("nettle", "Is anybody actually on duty?"),
            ("dandelion", "I’m helping Reg. I’m doing the pounds."),
        ],
        "again/others": [
            ("jo", "That dressing gown’s got sequins on."),
            ("comfort", "They’ve started taking it seriously."),
        ],
        "again/call/comfort": [
            ("comfort", "This is where I confess. I’ve cut it down. They were crying on the seats."),
        ],
        "again/call/reg": [
            ("reg", "Nobody ever scrapped one of the last two. They clap at that."),
        ],
        "again/call/imogen": [
            ("imogen", "I’m meant to offer you money now. I don’t want to any more, so I can’t say it."),
        ],
        "again/choice": [
            ("comfort", "My ending or Reg’s, Jo? The ticket says ‘subject to change’."),
            ("reg", "Mine’s got ducks."),
        ],
        "again/pitch": [
            ("comfort", "And that’s what they were buying! Thank you! Mind the step!"),
        ],
        "again/pitch/after": [
            ("comfort", "Somebody asked me how many bits were true."),
            ("jo", "What did you say?"),
            ("comfort", "Two."),
        ],
        "again/marina": [
            ("reg", "Late."),
            ("jo", "They all went ‘aah’."),
            ("reg", "That’s the ducks."),
        ],
        "again/receipt/pitch": [
            ("print", "31 left. 40 seated."),
        ],
        "again/receipt/marina": [
            ("print", "Back by six. Twice nightly."),
        ],

        // MARK: Every run after that

        "again/more/ring": [
            ("kit", "She’s had a hen party, two vicars and the man who does the roundabout signs."),
        ],
        "again/more/offer": [
            ("comfort", "Same again, Jo. Somebody’s come from Swindon. They say theirs is better."),
        ],
        "again/more/gate": [
            ("reg", "Oh no. A stranger. Again."),
        ],
        "again/more/roof": [
            ("reg", "I shall now point."),
            ("imogen", "He asked for a bigger part."),
        ],
        "again/more/machine": [
            ("imogen", "I drove myself here."),
            ("jo", "Did you? Where’s the car?"),
            ("imogen", "Rather a long way from the kerb."),
        ],
        "again/more/police": [
            ("burdock", "I’ve brought my mum."),
        ],

        // MARK: The second run, if Jo sold them

        "again/sold/ring": [
            ("bev", "I’m taking them home, love. Kit’s nan got hers back first."),
            ("bev", "Only that Imogen’s spotted it."),
            ("jo", "Where?"),
            ("bev", "Where do you think?"),
        ],
        "again/sold/offer": [
            ("comfort", "Same car park, same two cars, same woman. This time you bring it back."),
        ],
        "again/sold/a": [
            ("jo", "I’ve still got her money."),
            ("comfort", "Good. You can get the petrol."),
        ],
        "again/sold/b": [
            ("jo", "Does Reg know it was me?"),
            ("comfort", "He’s got it written down."),
        ],
        "again/sold/plipper": [
            ("comfort", "Bev got this back for you. She told that woman it was crushed."),
        ],
        "again/sold/gate": [
            ("reg", "You."),
            ("jo", "I’ve come to put it right."),
            ("reg", "That’s a pound."),
        ],
        "again/sold/roof": [
            ("imogen", "I’ve got a receipt for crushing the one downstairs. It’s got shopping in it."),
            ("reg", "They’re very well made."),
        ],
        "again/sold/show": [
            ("imogen", "You sold me a button."),
            ("jo", "I did."),
            ("imogen", "Have you come to sell me something else?"),
            ("jo", "No. I’ve come for the car."),
        ],
        "again/sold/city": [
            ("jo", "Only two of them went off."),
            ("comfort", "I told you there were two."),
            ("jo", "It wasn’t true then."),
        ],
        "again/sold/police": [
            ("burdock", "I’m behind that Cairn again. It’s the only one out."),
            ("nettle", "Good. Then you’ll know which one to stop."),
            ("burdock", "I liked it when I didn’t."),
        ],
        "again/sold/call": [
            ("imogen", "I won’t make you an offer this time. You might take it."),
        ],
        "again/sold/pitch": [
            ("comfort", "You brought it back."),
            ("jo", "I said I would."),
            ("comfort", "So did I, once."),
        ],
        "again/sold/marina": [
            ("reg", "I’ll have to uncross you."),
        ],
        "again/sold/receipt": [
            ("print", "31 left. One brought back."),
        ],

        // MARK: - ON SCREEN

        "ui/offer": [
            ("ui", "H5, Milton Keynes"),
            ("ui", "Demonstrator"),
            ("ui", "Two blue Cairns in Car Park 4. One is Comfort’s."),
            ("ui", "Bring it out before Reg has to point."),
            ("ui", "Comfort Addo / Comfort Zone"),
            ("ui", "HS 20"),
        ],
        "ui/clock": [
            ("ui", "Reg points in"),
        ],

        // MARK: Objectives

        "ui/goal/pitch": [
            ("ui", "See Comfort at the pitch on H5"),
        ],
        "ui/goal/mugs": [
            ("ui", "Follow the quick key"),
        ],
        "ui/goal/drive": [
            ("ui", "Get to Car Park 4"),
        ],
        "ui/goal/find": [
            ("ui", "Find Comfort’s Cairn"),
        ],
        "ui/goal/roof": [
            ("ui", "Talk to them or stay in the doorway"),
        ],
        "ui/goal/open": [
            ("ui", "Open the car while they’re downstairs"),
        ],
        "ui/goal/roll": [
            ("ui", "Roll it down without a sound"),
        ],
        "ui/goal/show": [
            ("ui", "Open the door for Imogen"),
        ],
        "ui/goal/ramps": [
            ("ui", "Take Imogen down to the exit"),
        ],
        "ui/goal/machine": [
            ("ui", "Park badly at the ticket machine"),
        ],
        "ui/goal/ticket": [
            ("ui", "Use your ticket at the machine"),
        ],
        "ui/goal/out": [
            ("ui", "Get out by H6 or V8"),
        ],
        "ui/goal/chase": [
            ("ui", "Lose them. You’re not the only blue one"),
        ],
        "ui/goal/choice": [
            ("ui", "H5, the Marina or the barrier"),
        ],
        "ui/goal/choice/ride": [
            ("ui", "H5 or the Marina"),
        ],
        "ui/goal/wrong": [
            ("ui", "Put Nan’s car back, or don’t"),
        ],

        // MARK: Hints

        "ui/hint/roll": [
            ("ui", "Handbrake is dark. Brake lights aren’t."),
        ],
        "ui/gap": [
            ("ui", "Gap"),
        ],
        "ui/gap/near": [
            ("ui", "She can reach that"),
        ],
        "ui/gap/far": [
            ("ui", "She’ll have to get out"),
        ],
        "ui/gap/miles": [
            ("ui", "Be serious"),
        ],

        // MARK: Prompts

        "ui/do/mug": [
            ("ui", "Lift this mug"),
        ],
        "ui/do/pay": [
            ("ui", "Pay £1"),
        ],
        "ui/do/book": [
            ("ui", "Read the book"),
        ],
        "ui/do/tin": [
            ("ui", "Take the tin"),
        ],
        "ui/do/plip": [
            ("ui", "Press the plipper"),
        ],
        "ui/do/look": [
            ("ui", "Look inside"),
        ],
        "ui/do/door": [
            ("ui", "Open the door"),
        ],
        "ui/do/miles": [
            ("ui", "Check the miles"),
        ],
        "ui/do/talk": [
            ("ui", "Talk to them"),
        ],
        "ui/do/seat": [
            ("ui", "Open the door for her"),
        ],
        "ui/do/roll": [
            ("ui", "Let the handbrake off"),
        ],
        "ui/do/boat": [
            ("ui", "Pay £1 for the boat"),
        ],
        "ui/do/sell": [
            ("ui", "Hand over the plipper"),
        ],
        "ui/do/stone": [
            ("ui", "Put a stone in the door"),
        ],

        // MARK: Map markers

        "ui/map/pitch": [
            ("ui", "Comfort / H5"),
        ],
        "ui/map/marina": [
            ("ui", "Reg / The Marina"),
        ],
        "ui/map/barrier": [
            ("ui", "Imogen / The barrier"),
        ],

        // MARK: Fail cards, title then line

        "ui/fail/point": [
            ("ui", "He pointed"),
            ("ui", "It wasn’t at Comfort’s."),
        ],
        "ui/fail/caught": [
            ("ui", "Asked to stop"),
            ("ui", "Burdock’s driving it back himself. Slowly."),
        ],
        "ui/fail/wreck": [
            ("ui", "One fewer"),
            ("ui", "There’s no putting that back in a car park."),
        ],
        "ui/fail/left": [
            ("ui", "Left it running"),
            ("ui", "You walked away from the fastest car in town."),
        ],

        // MARK: Finish cards

        "ui/done/pitch": [
            ("ui", "The boat’s yours. It was never a boat."),
        ],
        "ui/done/marina": [
            ("ui", "The demonstrator’s yours. Back by six."),
        ],
        "ui/done/marina/deny": [
            ("ui", "Reg has his car back. You haven’t got one."),
        ],
        "ui/done/sell": [
            ("ui", "£9,300. You counted it."),
        ],
        "ui/done/keep": [
            ("ui", "No fee. No receipt. One car."),
        ],
        "ui/done/wrong": [
            ("ui", "£1,500, and a week’s shopping."),
        ],
    ]
}
