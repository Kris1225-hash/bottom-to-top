// THE WRAPPER, job 20. Three stories, one for each ending, and three for the smalls.
// Uses the Scoop in Press/PressCopy.swift. LOT.md says when to print each one.
// Heads are typed in capitals. Everything else is sentence case.
// Paragraphs are split with a single \n.

enum LotPress {
    static let stories:[Scoop]=lead+smalls

    // MARK: One of these, never two

    private static let lead:[Scoop]=[
        Scoop(
            key:"job/20/clock",
            area:"truro",
            kicker:"Penryn harbour",
            head:"HANDS IN POCKETS",
            deck:"A fishing boat’s been sold for £64. Plenty of people saw it and none of them can explain it.",
            body:"The Sea Thrift went on the clock at eight, at three hundred thousand pounds. The hand came down past a hundred, past fifty and past anybody’s idea of a bargain. Then it reached nothing, and nobody had pressed.\n‘It was a cold morning,’ said the man on the door.\nIt was fourteen degrees. They sent it round again in pounds, and her deckhand, Dace Krasta, stopped it at sixty-four. (It’s Dah-tseh. We’ve been rung.)\nWe asked thirty-one people why they hadn’t bid. All of them mentioned the weather. One was in his dressing gown.\nThere was cake."
        ),
        Scoop(
            key:"job/20/saw",
            area:"truro",
            kicker:"Up the tin road",
            head:"BOAT SOLD TWICE, NOW IN TWO",
            deck:"The Sea Thrift has left Penryn by road. Some of her has stopped behind.",
            body:"She was sold in the car park at five and due to be sold again at eight. By noon she’d been sawn through the middle by her skipper of forty-one years, with her deckhand on the other end.\n‘He pulled and I pulled,’ said Dace Krasta. ‘That’s how it works.’\nThe front’s at Half Board, £240 a night. The back’s on trestles on the quay and has the engine in it.\nWe asked Hedley Pascoe which half he thought was worth more. He looked at the front for some time, then asked us what we’d like for breakfast."
        ),
        Scoop(
            key:"job/20/away",
            area:"truro",
            kicker:"Penryn harbour",
            head:"HIS CAKE’S STILL HERE",
            deck:"Skipper of 41 years has gone without his send-off, his mug or a forwarding address.",
            body:"It’s for sixty, with a pink boat on it in icing. It’s out on the quay under a tea towel that says Not Yet, and nobody wants to be the one who lifts it.\nHedley Pascoe was last seen on the Truro coach in a brown suit. The driver remembers him. He had the windows open as far as Carland.\nThe Sea Thrift’s tied up with two padlocks on. Her deckhand, Dace Krasta, was painting the rail when we called. We asked if she was all right.\n‘Yes,’ she said, and went on painting it. It didn’t need doing."
        )
    ]

    // MARK: Smalls

    private static let smalls:[Scoop]=[
        Scoop(
            key:"small/tub",
            area:"truro",
            kicker:"Wanted back",
            head:"BLUE TUB, PENRYN MARKET",
            deck:"There’s £40 back on it, and no questions.",
            body:"Answers to 47. Grey lid, orange strap, drain hole at the front. It went out of bay two with whiting in it and it’s not come home.\nWe’re not asking what else was in it. We’ve been told, and we’d sooner not have been.\nBring it to the back door. Nance will give you a receipt when he finds a pencil."
        ),
        Scoop(
            key:"small/engraved",
            area:"truro",
            kicker:"Not collected",
            head:"CARRIAGE CLOCK, ENGRAVED",
            deck:"Paid for and going nicely. Voss & Son, Coinage Market, Truro.",
            body:"It’s got a name on it, so I can’t sell it, and it strikes the quarters, so I can’t forget it.\nIt was wanted for eight o’clock one morning. It’s had several since.\nIf the lady with the thumb would look in, or send somebody, I’d be glad. It’s the only thing in the shop that’s always right, and it’s starting to get on my nerves."
        ),
        Scoop(
            key:"small/pockets",
            area:"truro",
            kicker:"Penryn quay",
            head:"TO EVERYBODY WHO HELD OFF",
            deck:"A thank you, and an apology for being quick.",
            body:"I didn’t know. Nobody told me, which I’m told was the idea.\nI’d been practising, and I pressed it when I said I would. So you’ve all been paid what he owed you, and I’ve got a boat and a very long loan.\nNext time, somebody cough.\nD. Krasta, skipper."
        )
    ]
}
