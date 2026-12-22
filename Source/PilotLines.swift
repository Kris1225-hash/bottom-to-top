// Two pips: every line in the opening, what's written on things, and what goes on screen.
// PILOT-SCENE.md says when each one plays.
//
// "print" is ink: a sign, a list, a label. "ui" is on-screen text. Neither is a voice.
// loveday is the only new voice, so add her to AirLine.cast. There are no tokens to fill in.
// "lady/road" is a list. Pick one line.
//
// Nel's first call isn't in here. It's already in the game (token "intro") and it stays as it is.
// Make it wait for the handover, or it'll play 2.5 seconds in, over the titles.
// It only plays while state.story is nil, so don't send these captions through logCut before it.

enum PilotLines {
    static let scenes: [String: [(String, String)]] = [

        // MARK: - CORE

        // MARK: Before the flash

        // Nobody's touched the controls. She's talking to the dummy.
        "asleep": [
            ("loveday", "Hold it there. Oh, you’re ever so good at this."),
        ],
        "knock": [
            ("jo", "Oh God. Sorry. Sorry."),
            ("loveday", "You’re all right. She’s fibreglass."),
        ],
        "rain": [
            ("jo", "Is it raining?"),
            ("loveday", "Only there."),
        ],
        // Drop the middle line if Jo's already standing on the dry circle.
        "ask": [
            ("loveday", "Stand where she was, would you? Back to the camera."),
            ("loveday", "Quick. Once the sun’s up it looks like Cornwall."),
            ("loveday", "Two pips and it goes."),
        ],

        // MARK: After it. One of these four

        "shot/stood": [
            ("loveday", "Oh, that’s lovely. You could be anybody."),
        ],
        "shot/looked": [
            ("loveday", "You looked. They don’t like it when you look."),
            ("loveday", "Thirty-three years in schools, and I couldn’t get anybody to."),
        ],
        "shot/moved": [
            ("loveday", "You moved. You’ve come out as weather."),
        ],
        "shot/legs": [
            ("loveday", "It’s mostly her legs. I’ll say she was tired."),
        ],

        // MARK: Packing up

        "second": [
            ("loveday", "The second one’s always better. Nobody’s trying."),
        ],
        "what": [
            ("jo", "What’s it for?"),
            ("loveday", "A calendar, they said. You’re February."),
        ],
        "sum": [
            ("jo", "What’s the six hundred and forty?"),
            ("loveday", "It goes on the back. They never say why."),
        ],
        "print": [
            ("loveday", "That one’s yours. Mind your thumbs."),
        ],
        "leave": [
            ("loveday", "That’s my bus."),
        ],
        "board": [
            ("jo", "That’s the radio station’s sign."),
            ("loveday", "They weren’t using the back."),
        ],
        "bus": [
            ("loveday", "Two to Helston, Malcolm."),
        ],

        // MARK: By car

        "car/off": [
            ("loveday", "No, that’s better. It’s been towed."),
        ],
        "car/lady": [
            ("loveday", "Put her belt on!"),
        ],
        "bus/one": [
            ("loveday", "Just the one today, Malcolm."),
        ],

        // MARK: - OPTIONAL

        "ladder": [
            ("loveday", "You’re very kind."),
        ],
        "ladder/alone": [
            ("loveday", "No, no. You watch."),
        ],
        "ladder/bump": [
            ("loveday", "That’s not holding it."),
        ],
        "pips": [
            ("loveday", "That’s somebody home."),
        ],
        "radio": [
            ("jo", "Is that Tide FM?"),
            ("loveday", "I never miss it. Somebody always gets home."),
        ],
        "name": [
            ("jo", "Has she got a name?"),
            ("loveday", "Do you know, nobody’s ever asked."),
        ],
        "crop": [
            ("jo", "You’ve cut the top off."),
            ("loveday", "That’s where I was."),
        ],
        "front": [
            ("loveday", "I only do short places."),
        ],
        "reverse": [
            ("loveday", "Other way, poppet."),
        ],
        "way": [
            ("loveday", "Excuse me, poppet. I’ve got my hands full."),
        ],
        "bus/taken": [
            ("loveday", "You’re not Malcolm."),
        ],

        // MARK: - AFTERWARDS

        // MARK: Nel's got the photo. One of these six, after Dead air

        "nel/photo/stood": [
            ("nel", "Vane’s sent a photo. Your car in Wick, and a very convincing back."),
            ("jo", "Thank you."),
        ],
        "nel/photo/looked": [
            ("nel", "Vane’s sent a photo. You’re looking straight at me, Jo."),
            ("jo", "I was told not to."),
        ],
        "nel/photo/moved": [
            ("nel", "Vane’s sent a photo. There’s a smudge getting into your car."),
            ("jo", "That’s me."),
        ],
        "nel/photo/legs": [
            ("nel", "Vane’s sent a photo. It’s your car in Wick with some legs hanging out."),
            ("jo", "She was tired."),
        ],
        "nel/photo/asleep": [
            ("nel", "Vane’s sent a photo. Is that you, asleep in the front?"),
            ("jo", "That’s my alibi."),
        ],
        "nel/photo/gone": [
            ("nel", "Vane’s sent a photo. There’s no car in it. There’s a woman up a ladder."),
            ("jo", "It’s been towed."),
        ],
        // Straight after, if Jo held the ladder.
        "nel/ladder": [
            ("jo", "I’ve met the woman who took it. She was up a ladder."),
            ("nel", "And you just let her?"),
            ("jo", "I held it."),
        ],

        // MARK: Mags, on the phone

        "mags/photo/coat": [
            ("jo", "Vane’s got a photo of you getting into my car."),
            ("mags", "Has he? What am I wearing?"),
            ("jo", "My coat."),
            ("mags", "Do I suit it?"),
        ],
        "mags/photo/hat": [
            ("jo", "Vane’s got a photo of you getting into my car."),
            ("mags", "Has he? What am I wearing?"),
            ("jo", "A see-through rain hat."),
            ("mags", "I’d sooner get wet. I did get wet."),
        ],
        "mags/photo/shoes": [
            ("jo", "Vane’s got a photo of you in my car. You’re mainly shoes."),
            ("mags", "Are they wet?"),
            ("jo", "Not very."),
            ("mags", "Then it’s not me."),
        ],

        // MARK: The real sign

        "wick/dry": [
            ("jo", "It’s not even raining."),
        ],
        "wick/wet": [
            ("jo", "She got the rain right."),
        ],
        "wick/lady": [
            ("jo", "There you are. That’s you home."),
        ],

        // MARK: If the lady's in the car

        "lady/road": [
            ("jo", "Anything coming, your side?"),
            ("jo", "Are you warm enough?"),
            ("jo", "You don’t say much."),
            ("jo", "I can drop you anywhere along here."),
        ],
        "lady/lift": [
            ("maz", "Is she all right?"),
            ("jo", "She’s fibreglass."),
            ("maz", "She’s got lovely skin."),
        ],
        "lady/mags": [
            ("mags", "Is that meant to be me?"),
            ("jo", "That’s who they billed for."),
            ("mags", "I’ve sat next to worse."),
        ],
        "lady/police": [
            ("control", "Red Midge GT, two people in it. The passenger’s taking it very well."),
        ],

        // MARK: A patch of sun

        "sun": [
            ("loveday", "February! Mind the palm tree."),
            ("jo", "Is it sunny?"),
            ("loveday", "Only there."),
        ],
        "sun/lady": [
            ("loveday", "There she is. Has she been good?"),
            ("jo", "Not a peep."),
        ],
        "sun/bill": [
            ("jo", "It’s not a calendar. They send a bill with it. £640."),
            ("loveday", "They give me twelve."),
        ],
        // In place of sun/bill, once the show's gone out.
        "sun/heard": [
            ("loveday", "I heard you on the radio. I’d no idea."),
            ("loveday", "I’d some idea."),
        ],
        "sun/box": [
            ("loveday", "I’ve kept the second ones. All of them. They’re in a shoebox."),
            ("jo", "How many have you got?"),
            ("loveday", "It’s a boot box."),
        ],
        "sun/lift": [
            ("loveday", "We’ve missed the bus. Is Wick out of your way?"),
            ("jo", "Apparently I’m never away."),
        ],
        // Going past the real sign.
        "sun/wick": [
            ("loveday", "Do you know, I’ve never actually been."),
            ("loveday", "And I’ve no film left."),
        ],
        "sun/nel": [
            ("nel", "I’ve put them all up in the studio. All those towns. One pair of tights."),
        ],
        "sign/back": [
            ("nel", "Our sign’s back, wrong way round. A cyclist’s just rung his wife to say he’s done it."),
        ],

        // MARK: - WORDS ON THINGS

        "read/board/front": [
            ("print", "WICK"),
        ],
        // Under the white paint, very faint.
        "read/board/under": [
            ("print", "OBAN"),
            ("print", "RHYL"),
            ("print", "LARNE"),
        ],
        // The title, and two small lines below it.
        "read/board/back": [
            ("print", "HARD SHOULDER FM"),
            ("print", "MIDNIGHTS ON TIDE FM 97.4"),
            ("print", "THE LIZARD"),
        ],
        // In biro on the back of a yellow glove. The first three are ticked.
        "read/glove": [
            ("print", "WICK"),
            ("print", "RAIN"),
            ("print", "LADY"),
            ("print", "£640"),
            ("print", "MILK"),
        ],
        "read/can": [
            ("print", "GRAVES ONLY"),
        ],
        "read/bus": [
            ("print", "HELSTON"),
        ],
        // Pencil, on the backs of the two photographs.
        "read/back/theirs": [
            ("print", "WICK"),
            ("print", "£640"),
        ],
        "read/back/yours": [
            ("print", "FEBRUARY"),
        ],
        "read/back/ladder": [
            ("print", "FEBRUARY"),
            ("print", "HELD THE LADDER"),
        ],
        "read/envelope": [
            ("print", "FEBRUARY"),
            ("print", "WICK"),
        ],
        // The real one.
        "read/wick": [
            ("print", "WICK"),
        ],
        // She ran out of board.
        "read/sun": [
            ("print", "PENZANC"),
        ],

        // MARK: - ON SCREEN

        "ui/up": [
            ("ui", "Get up"),
        ],
        "ui/ladder": [
            ("ui", "Hold the ladder"),
        ],
        "ui/take": [
            ("ui", "Take the photograph"),
        ],
        "ui/got": [
            ("ui", "Photograph   /   Kept with your postcards"),
        ],
        "ui/hold": [
            ("ui", "Hold the photograph up"),
        ],
        "ui/turn": [
            ("ui", "Turn it over"),
        ],
        "ui/stand": [
            ("ui", "Stand her by the sign"),
        ],
    ]
}
