// Small change: every spoken line in the job, and the pages of the little books.
// Keys follow the scene IDs in SHILLING.md. SCENES.md says when each one plays.
// "print" is a row on a page, not a voice. "{coins}" is the only token.
// "/front" is for while the tannoy's on. "/met" is for when Borrowed time is done.

enum SmallChangeLines {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - CORE

        // MARK: Meeting Win

        "ring": [
            ("win", "Is that Jo? I got your number off a phone box. It said you drive."),
            ("jo", "What else did it say?"),
            ("win", "I’ve got a bank wants robbing. Little Ope, by the cathedral."),
        ],
        "sign": [
            ("win", "That’s my name. It’s not a forecast."),
        ],
        "pitch": [
            ("win", "I want a bank robbed. This one. It’s mine, so it’s hardly a crime. Can you drive?"),
        ],
        "pitch/a": [
            ("jo", "What’s in it?"),
            ("win", "Tuppences, mostly. Proper banks won’t touch them. I’ll mind the door."),
        ],
        "pitch/b": [
            ("jo", "If it’s yours, who’s got the key?"),
            ("win", "Somebody with a grudge and lovely handwriting. I’ll come in with you."),
        ],
        "door/two": [
            ("win", "Front’s on the big switch. Shutter, lights, organ, the lot."),
            ("win", "Side door’s quiet. There’s no electric, so it’s the handle."),
        ],

        // MARK: Getting in

        "door/front": [
            ("win", "My second husband did the wiring. Briefly."),
        ],
        "door/side": [
            ("win", "Mrs Jelbert upstairs can hear a crisp. Three bangs, she’s on the phone."),
        ],
        "door/card": [
            ("win", "I’ve hung next door’s card up. It’s kept people out of there for years."),
        ],
        "door/coat": [
            ("jo", "You’ll have to take that coat off. You sound like a cutlery drawer."),
            ("win", "There’s nothing under it but me."),
        ],
        "bang/one": [
            ("win", "That’s her turning the telly down."),
        ],
        "bang/two": [
            ("win", "That’s her turning it off."),
        ],
        "bang/three": [
            ("win", "That’s her phone voice."),
        ],

        // MARK: The machine

        "push/first": [
            ("win", "Key’s under the boat. Watch the lighthouse. When it lights, let go."),
        ],
        "push/now": [
            ("win", "Now."),
            ("win", "Now."),
            ("win", "You don’t need me."),
        ],
        "push/note": [
            ("jo", "There’s a note on the glass. ‘Win it.’ Is that your name or an order?"),
            ("win", "From that one, both."),
        ],
        "push/one": [
            ("win", "Hear that? You’re losing, but it makes a lovely noise. That’s the trade."),
        ],
        "push/next": [
            ("win", "It always looks like the next one’ll do it. Took me years, that."),
        ],
        "push/mum": [
            ("jo", "Win. It says ‘Mum’ on it."),
            ("win", "Does it? Keep going."),
        ],
        "push/won": [
            ("win", "That’s the first prize anybody’s had off that machine."),
        ],
        "push/mercy": [
            ("win", "Nobody saw that."),
        ],

        // MARK: The phone

        "phone/ring": [
            ("win", "Leave it. It’ll be for me."),
        ],
        "phone/hello": [
            ("finn", "Hello. Sorry. Is this a bad time? I’m the one with the grudge."),
            ("win", "That’s my Finn. He’s the quiet one."),
            ("jo", "How many have you got?"),
            ("win", "One."),
            ("finn", "It’s not a grudge. It’s a complaint. I put it in writing."),
            ("finn", "I blocked the sides up. I wanted it hard. I didn’t want it cruel."),
        ],
        "phone/hello/met": [
            ("finn", "Hello. Sorry. Is this a bad time? I’m the one with the grudge."),
            ("jo", "Finn? She’s your mum?"),
            ("finn", "It’s on the birth certificate. I’ve checked."),
            ("win", "He did. He took the day off."),
            ("finn", "It’s not a grudge. It’s a complaint. I put it in writing."),
            ("finn", "I blocked the sides up. I wanted it hard. I didn’t want it cruel."),
        ],
        "phone/hello/front": [
            ("finn", "HELLO. SORRY. IS THIS A BAD TIME? I’M THE ONE WITH THE GRUDGE."),
            ("win", "You’re on the tannoy, Finn."),
            ("finn", "OH. HELLO, EVERYONE."),
            ("win", "That’s my son. He’s the quiet one."),
            ("finn", "IT’S NOT A GRUDGE. IT’S A COMPLAINT. I PUT IT IN WRITING."),
            ("finn", "I BLOCKED THE SIDES UP. I WANTED IT HARD. I DIDN’T WANT IT CRUEL."),
        ],
        "phone/hello/front/met": [
            ("finn", "HELLO. SORRY. IS THIS A BAD TIME? I’M THE ONE WITH THE GRUDGE."),
            ("win", "You’re on the tannoy, Finn."),
            ("finn", "OH. HELLO, EVERYONE."),
            ("jo", "Finn? She’s your mum?"),
            ("finn", "IT’S NOT A GRUDGE. IT’S A COMPLAINT. I PUT IT IN WRITING."),
            ("finn", "I BLOCKED THE SIDES UP. I WANTED IT HARD. I DIDN’T WANT IT CRUEL."),
        ],
        "phone/many": [
            ("finn", "How many goes did it take you, Mum?"),
            ("win", "I got somebody in."),
            ("jo", "It’s Jo. {coins}."),
            ("finn", "{coins}. Thank you, Jo. I’ll put it down."),
        ],
        "phone/many/met": [
            ("finn", "How many goes did it take you, Mum?"),
            ("win", "I got somebody in."),
            ("jo", "{coins}."),
            ("finn", "{coins}. Thank you, Jo. I’ll put it down."),
        ],
        "phone/many/front": [
            ("finn", "HOW MANY GOES DID IT TAKE YOU, MUM?"),
            ("win", "I got somebody in."),
            ("jo", "It’s Jo. {coins}."),
            ("finn", "{coins}. THANK YOU, JO. I’LL PUT IT DOWN."),
        ],
        "phone/many/front/met": [
            ("finn", "HOW MANY GOES DID IT TAKE YOU, MUM?"),
            ("win", "I got somebody in."),
            ("jo", "{coins}."),
            ("finn", "{coins}. THANK YOU, JO. I’LL PUT IT DOWN."),
        ],

        // MARK: The strongroom and the little book

        "strong/empty": [
            ("jo", "Win. It’s empty."),
            ("win", "It can’t be. That’s years of tuppences."),
            ("finn", "They’re in the van. I counted them first."),
            ("win", "You’ve robbed me."),
            ("finn", "I’ve audited you."),
        ],
        "strong/empty/front": [
            ("jo", "Win. It’s empty."),
            ("win", "It can’t be. That’s years of tuppences."),
            ("finn", "THEY’RE IN THE VAN. I COUNTED THEM FIRST."),
            ("win", "You’ve robbed me."),
            ("finn", "I’VE AUDITED YOU."),
        ],
        "strong/book": [
            ("jo", "There’s a little book as well."),
            ("win", "Leave that."),
        ],
        "book/one": [
            ("print", "PENNY BANK"),
            ("print", "Mr Keast"),
            ("print", "Saving for: a boat"),
            ("jo", "‘Penny Bank. Mr Keast. Saving for: a boat.’ It’s in crayon."),
            ("win", "The lollipop man. Saw you across to school. Never saved a penny."),
            ("finn", "He was paying in, Mum. It said BANK over the door. I was six."),
        ],
        "book/one/front": [
            ("print", "PENNY BANK"),
            ("print", "Mr Keast"),
            ("print", "Saving for: a boat"),
            ("jo", "‘Penny Bank. Mr Keast. Saving for: a boat.’ It’s in crayon."),
            ("win", "The lollipop man. Saw you across to school. Never saved a penny."),
            ("finn", "HE WAS PAYING IN, MUM. IT SAID BANK OVER THE DOOR. I WAS SIX."),
        ],
        "book/off": [
            ("win", "Turn that off."),
        ],
        "book/two": [
            ("print", "Fri    £7.00"),
            ("print", "B.F.   40p   minding"),
            ("print", "B.F.   40p   gave back"),
            ("jo", "What’s ‘B.F.’?"),
            ("finn", "Bus fare. He’d give it me to mind. Then he’d come back for it."),
        ],
        "book/last": [
            ("print", "Total   £2,106.18"),
            ("print", "Kept separate."),
            ("jo", "It’s joined-up writing by the end."),
            ("finn", "I’d worked it out by nine. I kept going. Somebody had to."),
            ("win", "That’s my money in that van."),
            ("finn", "It isn’t, Mum. I kept it separate."),
        ],
        "strong/stop": [
            ("win", "He used to lean his lollipop by my door. Great big STOP on it."),
            ("win", "I used to move it. It put people off."),
        ],

        // MARK: The bell and the yard

        "bell": [
            ("finn", "That’s the alarm. Sorry. The yard’s round the block."),
            ("jo", "Does it ring the police?"),
            ("finn", "It rings the old police station. It’s flats now. Number six rings them."),
        ],
        "fine": [
            ("jo", "Can’t you just tell them it’s yours?"),
            ("win", "They fine you for a false alarm. A robbery’s free."),
        ],
        "yard": [
            ("win", "You take it him, Jo. Say it’s from the bank."),
            ("finn", "Or take Mum. There’s only room for one, and the money’s used to waiting."),
        ],
        "yard/van": [
            ("win", "Put my coat in with it. There’s eight pounds twenty-four on that."),
        ],
        "yard/win": [
            ("win", "Do I want my coat?"),
            ("win", "No. He’d hear me coming."),
        ],

        // MARK: The road, with the money

        "van/heavy": [
            ("jo", "It doesn’t want to go."),
            ("finn", "It’s three-quarters of a ton. It won’t want to stop, either."),
        ],
        "van/finn": [
            ("finn", "I can see you. You’re leaning."),
        ],
        "van/police": [
            ("control", "Van leaving Truro with a bank in it. Don’t get in front. It can’t stop."),
        ],
        "van/boat": [
            ("jo", "Why a boat?"),
            ("finn", "I asked what he was saving for, and he looked up."),
            ("jo", "There’s one on the machine."),
        ],
        "van/verge": [
            ("jo", "There’s no pavement."),
            ("win", "He used to walk it. I thought it was for his heart."),
        ],
        "van/wait": [
            ("finn", "Not with them behind you. He’ll think he’s done something."),
        ],

        // MARK: The road, with Win

        "win/finn": [
            ("win", "Was that Finn? Don’t wave."),
            ("finn", "I saw that, Mum."),
        ],
        "win/police": [
            ("control", "Bank robbery, Truro. Two suspects. One of them’s in a cardigan."),
        ],
        "win/boat": [
            ("win", "What did he want with a boat? He can’t swim."),
            ("jo", "There’s one on the machine."),
            ("win", "He never."),
        ],
        "win/verge": [
            ("win", "There’s no pavement."),
            ("win", "He’d have had his white coat on. They’d have seen him."),
        ],
        "win/face": [
            ("win", "I’ve never said sorry to anybody. What do you do with your face?"),
            ("jo", "Not that."),
        ],
        "win/wait": [
            ("win", "Not with them behind us. He’ll think he’s done something."),
        ],

        // MARK: Endings

        "end/money": [
            ("jo", "He’s read it twice. He wants to know who said he wanted a boat."),
            ("finn", "He did. He was being polite."),
            ("jo", "He’s added it up. He says there’s no interest."),
            ("win", "Is my coat still in the van?"),
            ("jo", "It is."),
            ("win", "Tell him to try it on."),
        ],
        "end/win": [
            ("jo", "She’s got as far as the verge. She’s not crossing."),
            ("finn", "Is there something coming?"),
            ("jo", "Nothing. Hang on. He’s come out. He’s brought the lollipop."),
            ("finn", "You have to wait till he says."),
        ],
        "receipt/money": [
            ("finn", "‘Keast. Money, paid. Sorry, outstanding.’"),
        ],
        "receipt/win": [
            ("finn", "‘Keast. Sorry, paid. Money, outstanding.’"),
        ],
        "receipt/both": [
            ("finn", "‘Keast. Account closed.’"),
        ],

        // MARK: - OPTIONAL

        // MARK: More at the machine

        "push/glass": [
            ("jo", "Can’t you just open the glass?"),
            ("win", "Glass key’s on the same ring."),
            ("jo", "Or break it?"),
            ("win", "It’s hand-painted. You’re not."),
        ],
        "push/edge": [
            ("jo", "It’s right on the edge."),
            ("win", "They’re all right on the edge. That’s what the edge is for."),
        ],
        "push/sides": [
            ("jo", "The sides are blocked up."),
            ("win", "I never did that. The sides are where I make my money."),
        ],
        "push/ever": [
            ("jo", "Does anybody ever win?"),
            ("win", "I do."),
        ],
        "push/organ": [
            ("jo", "Does the organ go any quieter?"),
            ("win", "It’s got two settings. It’s on the nice one."),
        ],
        "push/queue": [
            ("win", "There’s a queue outside."),
            ("jo", "What for?"),
            ("win", "Nobody’s asked."),
        ],
        "push/idle": [
            ("win", "Take your time. I’ve done Skegness in February."),
        ],
        "push/miss": [
            ("win", "Wait for the light. You’re not feeding ducks."),
        ],
        "push/back": [
            ("win", "Off you go. It’ll still be here. That’s how it works."),
        ],
        "push/thump": [
            ("win", "Harder. I’ve had toddlers hit it harder than that."),
        ],
        "push/wind": [
            ("win", "I can’t wind and talk."),
        ],

        // MARK: More on the road

        "patrol/card": [
            ("control", "Unit one’s at the front. It says back in ten minutes. He’s waiting."),
        ],
        "van/shift": [
            ("jo", "What was that?"),
            ("finn", "About sixty pounds, changing sides."),
        ],
        "van/spill": [
            ("finn", "That’s four pounds you’ve dropped. I’ll put it in from mine."),
        ],
        "van/lost": [
            ("finn", "He saw me across the road on Thursday. Stopped a bus. I’m forty-one."),
            ("jo", "There’s a zebra there now."),
            ("finn", "He says it doesn’t look both ways."),
        ],
        "win/pier": [
            ("jo", "Why aren’t you driving?"),
            ("win", "I’ve not been allowed since the pier."),
            ("jo", "What happened to the pier?"),
            ("win", "It’s shorter."),
        ],
        "win/coat": [
            ("jo", "You’re very quiet without that coat."),
            ("win", "That’s what it was for."),
        ],
        "win/fast": [
            ("win", "Is that it? I’ve been in quicker ghost trains."),
        ],
        "win/bump": [
            ("jo", "Are you all right?"),
            ("win", "I’ve buried two husbands and a helter-skelter. Drive."),
        ],
        "win/bump/two": [
            ("win", "I’ve had calmer dodgems."),
        ],
        "win/lost": [
            ("win", "He stopped a bus for my Finn on Thursday. Finn’s forty-one."),
            ("jo", "There’s a zebra there now."),
            ("win", "He says it doesn’t look both ways."),
        ],

        // MARK: If other jobs are done

        "door/show": [
            ("win", "I heard your programme. I turned the organ off for it."),
        ],
        "push/bells": [
            ("win", "You put the bells on the radio. I thought I’d got two cathedrals."),
        ],
        "push/crane": [
            ("jo", "I’ve done one of these. It was a crane, in Sheffield."),
            ("win", "That’s just a big grabber. They don’t grab either."),
        ],
        "win/mug": [
            ("win", "Finn came home with his mug in a box. He hasn’t said."),
            ("jo", "Have you asked?"),
            ("win", "No."),
        ],
        "win/nel": [
            ("win", "That Nel said it to the whole country. I’ve only got to tell one man."),
        ],

        // MARK: - EXTRAS

        // MARK: Next time you see her

        "after/money": [
            ("win", "He’s bought a boat. He can’t swim."),
        ],
        "after/win": [
            ("win", "He’s been in. He’s leant it by the door. I’ve not moved it."),
        ],

        // MARK: Second run, if he's had the money

        "again/money": [
            ("win", "He’s had his money. Finn says that’s half of it. The key’s back on the shelf."),
        ],
        "again/money/a": [
            ("jo", "What’s the other half?"),
            ("win", "Me. You get the key. I’ll mind the door and get my face ready."),
        ],
        "again/money/b": [
            ("jo", "Couldn’t you just go and see him?"),
            ("win", "I could. I’d sooner rob a bank. I’ll come in with you."),
        ],
        "again/money/nail": [
            ("win", "He’s sent me a card. ‘Thank you for looking after it.’"),
            ("finn", "You’ll have to go round now, Mum."),
        ],
        "again/money/nail/front": [
            ("win", "He’s sent me a card. ‘Thank you for looking after it.’"),
            ("finn", "YOU’LL HAVE TO GO ROUND NOW, MUM."),
        ],

        // MARK: Second run, if Win's been round

        "again/win": [
            ("win", "I’ve been round. Finn says that’s half of it. The key’s back on the shelf."),
        ],
        "again/win/a": [
            ("jo", "What’s the other half?"),
            ("win", "Three-quarters of a ton, in my yard. Get the key, I’ll mind the door."),
        ],
        "again/win/b": [
            ("jo", "Did he see you across?"),
            ("win", "Both ways. There was nothing coming. I’ll come in with you."),
        ],
        "again/win/nail": [
            ("win", "He wouldn’t take it off me. He said he hadn’t won it."),
            ("finn", "He didn’t win it. He saved it. It’s in the book."),
        ],
        "again/win/nail/front": [
            ("win", "He wouldn’t take it off me. He said he hadn’t won it."),
            ("finn", "HE DIDN’T WIN IT. HE SAVED IT. IT’S IN THE BOOK."),
        ],

        // MARK: Second run, either way

        "again/won": [
            ("win", "That’s two."),
        ],
        "again/phone": [
            ("finn", "Hello. It’s me again. Same complaint, other half."),
            ("finn", "How many this time?"),
            ("jo", "{coins}."),
        ],
        "again/phone/front": [
            ("finn", "HELLO. IT’S ME AGAIN. SAME COMPLAINT, OTHER HALF."),
            ("finn", "HOW MANY THIS TIME?"),
            ("jo", "{coins}."),
        ],
        "again/better": [
            ("finn", "That’s better. I’ll put it down."),
        ],
        "again/better/front": [
            ("finn", "THAT’S BETTER. I’LL PUT IT DOWN."),
        ],
        "again/worse": [
            ("finn", "That’s worse. I’ll put it down anyway."),
        ],
        "again/worse/front": [
            ("finn", "THAT’S WORSE. I’LL PUT IT DOWN ANYWAY."),
        ],
        "again/same": [
            ("finn", "The same. I’ll put it down."),
        ],
        "again/same/front": [
            ("finn", "THE SAME. I’LL PUT IT DOWN."),
        ],
        "bell/again": [
            ("finn", "That’s the alarm. Sorry again."),
        ],
        "bell/again/front": [
            ("finn", "THAT’S THE ALARM. SORRY AGAIN."),
        ],

        // MARK: After that, it's a drill

        "drill": [
            ("win", "It’s a drill. A robbery drill. Finn’s got a clipboard."),
        ],
        "drill/a": [
            ("jo", "What’s in it this time?"),
            ("win", "Sandwiches. Get the key, I’ll mind the door."),
        ],
        "drill/b": [
            ("jo", "Has he moved the key?"),
            ("win", "Same place exactly. He used a ruler. I’ll come in with you."),
        ],
        "drill/won": [
            ("win", "I’m going to have to look at that machine."),
        ],
        "drill/phone": [
            ("finn", "Hello. This is a drill. Please be cross, Mum."),
        ],
        "drill/phone/front": [
            ("finn", "HELLO. THIS IS A DRILL. PLEASE BE CROSS, MUM."),
        ],
        "drill/strong": [
            ("jo", "Four rounds. One’s egg."),
        ],
        "drill/police": [
            ("control", "Number six says he’s not doing this every time."),
        ],
        "drill/van": [
            ("jo", "He’s had the egg."),
            ("finn", "That was mine."),
        ],
        "drill/win": [
            ("win", "He’s got the kettle on. I’m to wait till he says."),
        ],
        "receipt/drill": [
            ("finn", "‘Drill. Sandwiches, four out, one back. Cheese.’"),
        ],

        // MARK: Going back to the machine

        "back/chair": [
            ("win", "House coins. You can’t lose. You can’t win, but you can’t lose."),
            ("win", "I’ve put a chair in. He never sat down, not once."),
        ],
        "back/hundred": [
            ("finn", "That’s two pounds, Jo. Have a sit down."),
        ],

        // MARK: The drawer

        "drawer/jelbert": [
            ("print", "Mrs Jelbert"),
            ("print", "Saving for: somewhere quieter"),
            ("print", "£41.20"),
            ("win", "She took the flat upstairs."),
        ],
        "drawer/voss": [
            ("print", "Mr Voss"),
            ("print", "Saving for: a son"),
            ("print", "£12.00"),
            ("win", "He’d already had the sign done."),
        ],
        "drawer/gutter": [
            ("print", "Residents’ Association"),
            ("print", "Saving for: a gutter"),
            ("print", "£96.04"),
            ("finn", "It was the gutter money."),
            ("win", "I gave them a bucket."),
        ],
        "drawer/penrose": [
            ("print", "Mr Penrose"),
            ("print", "Saving for: a longer arm"),
            ("print", "90p"),
            ("finn", "He said there was a tooth he couldn’t reach."),
        ],
        "drawer/nel": [
            ("print", "Nel Penrose"),
            ("print", "Saving for: a wireless"),
            ("print", "14p"),
            ("win", "Seven goes, then she asked for it back. I gave it her."),
            ("finn", "She’s the only one who ever asked."),
        ],
        "drawer/finn": [
            ("print", "Finn"),
            ("print", "Saving for: a go"),
            ("print", "0p"),
            ("jo", "You never had a go?"),
            ("finn", "Mum wouldn’t let me."),
            ("win", "I know what it does."),
        ],

        // MARK: After Dunnet

        "dunnet/win": [
            ("win", "You drove all that way to write your name in a book? Finn was thrilled."),
        ],
        "dunnet/tag": [
            ("jo", "This one’s got my name on it."),
            ("win", "Does it? Keep going."),
        ],
        "dunnet/book": [
            ("print", "PENNY BANK"),
            ("print", "Jo"),
            ("print", "Saving for:"),
            ("jo", "‘Penny Bank. Jo.’ It’s in crayon."),
            ("finn", "I kept the crayons."),
        ],
        "dunnet/page": [
            ("print", "First go     {coins}"),
            ("print", "Miles        all of them"),
            ("jo", "‘Miles. All of them.’"),
            ("finn", "I rounded down."),
        ],
        "dunnet/page/lifts": [
            ("print", "First go     {coins}"),
            ("print", "Miles        all of them"),
            ("print", "L.H.         yes"),
            ("jo", "What’s ‘L.H.’?"),
            ("finn", "Lifts home. I’ve put them under paid in."),
        ],
        "dunnet/blank": [
            ("jo", "You’ve left ‘Saving for’ blank."),
            ("finn", "You have to say."),
        ],
        "dunnet/boat": [
            ("jo", "A boat."),
        ],

        // MARK: In Borrowed time, if this came first

        "borrowed/mum": [
            ("finn", "Mum says you can drive."),
        ],
        "borrowed/eaten": [
            ("finn", "Mum wants to know if you’ve eaten. I’ve told her you’re being chased."),
        ],

        // MARK: On the radio

        "breakers/axle": [
            ("bev", "I’ve had a van in. The back axle’s gone. What was in it, a church?"),
            ("finn", "Two thousand, one hundred and six pounds, eighteen."),
            ("bev", "In what?"),
        ],
        "tide/money": [
            ("nel", "A bank in Truro’s been robbed of three-quarters of a ton of tuppences."),
            ("nel", "Police are looking for anyone paying for things very slowly."),
        ],
        "tide/win": [
            ("nel", "A bank in Truro’s been robbed. Nothing was taken except the owner."),
            ("nel", "She’s back now. She says it did her good."),
        ],

        // MARK: On the police channel

        "police/call": [
            ("nettle", "Alarm at the old Penny Bank."),
            ("burdock", "What did they get?"),
            ("nettle", "Nobody’s ever got anything."),
        ],
        "police/again": [
            ("nettle", "Number six says he’s not doing this every time."),
        ],
        "police/quiet": [
            ("dandelion", "My nan used to go in there."),
            ("burdock", "Did she ever win?"),
            ("dandelion", "She said she did."),
        ],
    ]
}
