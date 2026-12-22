// Overheard on street corners. The eight places have two lines to an exchange,
// one each for two people passing. The shared reactions have one line each.
// "Is it far?" is in all eight places on purpose. Only the answer changes.

enum CornerLines {
    static let scenes: [String:[[String]]] = [

        "cornwall": [
            ["Is it far?", "Not if you’re good at reversing."],
            ["What time’s the tide?", "Depends where you’ve parked."],
            ["Is that gull with you?", "Only since the bakery."],
            ["Has it got a sea view?", "If you stand up in the bath."],
            ["How’s the surfing?", "I’m mostly under it."],
            ["You’ve caught the sun.", "I was only putting the bins out."],
        ],

        "midlands": [
            ["Is it far?", "Nine roundabouts."],
            ["They’re digging up the car park.", "Who is it this time?"],
            ["He called a cob a bap.", "In front of the children?"],
            ["Is that Robin Hood?", "Not till he’s had his tea."],
            ["How was the canal holiday?", "We were overtaken by a pushchair."],
            ["I didn’t know you gardened.", "I don’t. They’re Dad’s beans."],
        ],

        "yorkshire": [
            ["Is it far?", "Not far. Up."],
            ["Is it down this ginnel?", "That’s a snicket. Where are you from?"],
            ["Dad said he was proud of me.", "Has he seen a doctor?"],
            ["What’s that creaking?", "That’ll be the rhubarb."],
            ["Her lad’s moved to Lancashire.", "Is he eating?"],
            ["Was that bus early or late?", "It came. I didn’t like to ask."],
        ],

        "highlands": [
            ["Is it far?", "Have you got sandwiches?"],
            ["How are the midges?", "They were asking for you."],
            ["There’s a stag in the car park.", "Has he paid?"],
            ["Thanks for pulling in back there.", "I’d broken down."],
            ["Did you see the northern lights?", "I was in bed with my back to them."],
            ["Is the road open?", "The sheep are using it."],
        ],

        "orkney": [
            ["Is it far?", "Which way’s the wind?"],
            ["Did you get that shed up?", "We hit another tomb."],
            ["Have you seen a trampoline?", "It went past at breakfast."],
            ["We’ve planted a tree.", "Does it know where it is?"],
            ["Is the boat going?", "Up and down."],
            ["Who was that?", "No idea. We’ve always waved."],
        ],

        "ulster": [
            ["Is it far?", "It’s no distance. Get a taxi."],
            ["You’re looking well.", "Why, what did you hear?"],
            ["I only called in for a minute.", "How many sandwiches?"],
            ["Is it a funeral you’re going to?", "Worse. Her cousin’s wedding."],
            ["Where’s the chemist?", "You know where the baker’s used to be?"],
            ["Are you away?", "I’ve been leaving for an hour."],
        ],

        "scilly": [
            ["Is it far?", "It’s an island."],
            ["It’s heaving today.", "I counted eleven."],
            ["Who’s that?", "Give me ten minutes."],
            ["I’ve missed the boat.", "He saw you. He’ll come back."],
            ["Who do I pay for the flowers?", "The bucket."],
            ["How did you get across?", "I walked. I’ll need a boat back."],
        ],

        "firth": [
            ["Is it far?", "Can you swim?"],
            ["Any dolphins?", "Two. One was a log."],
            ["How was the bridge?", "I set off with a hat."],
            ["The ferry stopped years ago.", "I thought it was late."],
            ["What are you looking at?", "Nothing. It’s been great."],
            ["That seal’s looking at you.", "We’ve had words."],
        ],

        // Jo runs past.
        "sprint": [
            ["Somebody’s left the oven on."],
            ["Should I be running as well?"],
            ["Is it the bus or the police?"],
            ["I had knees like that once."],
            ["Nobody runs for a good reason."],
            ["Ooh. I felt the breeze off that."],
            ["Is there a sale on?"],
            ["My cousin ran like that. Once."],
            ["That’s me tired now."],
            ["They never run back, do they?"],
        ],

        // Jo walks into them.
        "bump": [
            ["Sorry. I was standing there."],
            ["Sorry. No, hang on. That was you."],
            ["That was my good arm."],
            ["There were eggs in there."],
            ["If you’re robbing me, I’ve only got mints."],
            ["That’s the first hug I’ve had in weeks."],
            ["All this pavement, and you chose me."],
            ["I’ve been this wide for years."],
            ["Hello to you as well."],
            ["You’re solid, aren’t you?"],
        ],

        // Jo's car comes too close.
        "car": [
            ["Shall I breathe in?"],
            ["I saw my whole life then. It was mostly queuing."],
            ["I’ve only just had this hip done."],
            ["Did you pass your test or just attend it?"],
            ["There’s a pedal for that."],
            ["My shopping’s had a fright."],
            ["I could tell you what’s on your radio."],
            ["You’ve missed the road."],
            ["That’s not parking. That’s landing."],
            ["That’s taken the crease out of my trousers."],
        ],

        // Jo sounds the horn.
        "horn": [
            ["Yes? Hello? What?"],
            ["Is that for me or for everyone?"],
            ["That’s gone right through me."],
            ["My mother used to call us in like that."],
            ["Do we know them? Wave anyway."],
            ["B flat. Lovely."],
            ["I was going. I just wasn’t going fast."],
            ["Once would’ve done."],
            ["If that’s the ice cream van, it’s changed."],
            ["I’ve only got the two legs."],
        ],

        // Jo stops for them, or does them a good turn.
        "kindness": [
            ["Oh. You stopped. I wasn’t ready."],
            ["I was looking forward to being cross."],
            ["Hang on, I’ll do the little run."],
            ["Now I’ve got to be nice to somebody."],
            ["If I had a biscuit, it’d be yours."],
            ["I’d have done the same. I wouldn’t, but still."],
            ["I thought they’d stopped making you."],
            ["I’m telling my sister about you."],
            ["You’ll go far, you will."],
            ["That’s the nicest thing since breakfast."],
        ],
    ]
}
