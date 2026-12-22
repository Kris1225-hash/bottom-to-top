import Foundation
import simd

// The whole route is open. Nobody gets to know what's in a tape, a ledger
// or the boot of a car the player hasn't actually picked up.
struct AirLine:Codable,Equatable {
    let voice:String
    let words:String
    let radioUnit:Int?
    init(_ key:String,_ words:String,unit:Int?=nil) {voice=key;self.words=words;radioUnit=unit}
    var validUnit:Bool {
        guard let radioUnit else {return true}
        return (0...6).contains(radioUnit) && ["nettle","burdock","dandelion","thistle","kite","thistle","thistle"][radioUnit]==voice
    }
    static let cast=["jo","nel","mags","finn","kit","ash","sol","iona","mae","rona","maz","joss","ray","sal","bev","tape","control","nettle","burdock","dandelion","thistle","kite","win","senga","rafferty","dot","shug","beattie","donnie","comfort","reg","imogen","hedley","dace","halves","jory","nance","treve","martin","loveday"]
    var name:String {
        switch voice {
        case "tape":return "AIR CHECK"
        case "control":return "CONTROL"
        case "rafferty":return "MRS RAFFERTY"
        case "beattie":return "MRS BEATTIE"
        default:return voice.uppercased()
        }
    }
    var seconds:Float {
        let minimum:Float=radioUnit==6 ? 3.76:radioUnit==5 ? 2.86:2.55
        return clamp(Float(words.count)*0.053+1.54,minimum,7.55)
    }
}

// A reply belongs to a particular job attempt. A route preference sets
// the first marker only. Taking a different road still counts.
struct AirReply {
    let jo:String
    let answer:String
    let via:String?
    init(_ words:String,_ answer:String,_ via:String?=nil) {
        jo=words;self.answer=answer;self.via=via
    }
}
struct AirScene {
    let first:AirLine
    let replies:[AirReply]
    init(_ key:String,_ words:String,_ a:AirReply,_ b:AirReply,_ c:AirReply?=nil) {
        first=AirLine(key,words)
        replies=[a,b]+(c.map{[$0]} ?? [])
    }
    func take(_ selection:Int)->AirReply {replies[replies.indices.contains(selection) ? selection:0]}
}

enum Broadcast:Int,Codable,CaseIterable {
    case confession,press,collect
    var title:String {
        switch self {
        case .confession:return "On the record"
        case .press:return "Stop press"
        case .collect:return "Reverse charges"
        }
    }
    var coda:AirLine {
        switch self {
        case .confession:return AirLine("nel","I’m on bins at the station now. Every Friday a different driver gets my chair. You free Friday?")
        case .press:return AirLine("mae","We ran your number plate the width of the page. A man in Bodmin’s just bought you a steering lock.")
        case .collect:return AirLine("mags","The refund’s come. I’ve bought four hundred bus tickets and a hole punch. I’ve always fancied a hole punch.")
        }
    }
}

extension Run {
    var proof:Bool {done.contains(1) || done.contains(4) || done.contains(8) || done.contains(Vane.job)}
    var liveLine:Bool {story?.consent==true && proof}
    var evidence:String {
        if flipUnlocked==true {return "Finn’s acetate"}
        if done.contains(Vane.job) {return "Bev’s forged signature"}
        if done.contains(1) {return "Finn’s ledgers"}
        if done.contains(4) {return "the duplicate plates"}
        if done.contains(8) {return "Mae’s invoices"}
        return "the Wick bill"
    }
    func pitch(_ id:Int)->AirScene {
        switch id {
        case ComfortZone.job:return demoPitch()
        case SaleRoom.job:return LotSpeech.offer(lotBook != nil)
        case Platers.job:return boxPitch()
        case PennyBank.job:return pennyPitch()
        case Vane.job:
            let close=parked.contains{$0.id==0 && distance_squared(pos,$0.p)<1600}
            let question=story?.ending != nil ?
                "Whole country’s heard about Vane and he’s still at it. There’s a red Midge on his lorry with your plate on." :
                close ? "Is that your Midge? Only there’s another one just gone past on a Vane Recovery lorry. Same plate." :
                "Where’s your Midge? Only it’s just gone past me on the back of a Vane Recovery lorry. Same plate and all."
            return AirScene("bev",question,
                .init("Mine’s where I left it. So whose is that?","That’s what I want to know. Keep well back, find out where he puts it and fetch us whatever paper’s with it."),
                .init("And you just happened to be here, did you?","I was just passing. He knows my face, love. Keep well back and fetch us whatever paper’s with it."))
        case 0:
            return AirScene("nel","Jo, see that red Midge outside the pub? Vane Recovery says you towed a woman home in it last night. From Wick. £640.",
                .init("With what, the bit of string on the parcel shelf?",
                      "I know. The real driver rang our show. Get the master to the slipway. I want that call back.","westTape"),
                .init("I was here. Who did they charge?",
                      "Our lift fund. Take the tape up the cliff. There’s a deck there that still plays both sides.","eastTape"))
        case 1:
            let lead=done.contains(0) ? "I heard the tape. That lift was free." : "Vane billed the lift fund £640 for your Midge. Fancy."
            return AirScene("finn",lead+" I do their books. I’ve just put them in your bag.",
                .init("Some notice would’ve been lovely.",
                      "I gave them a fortnight. They gave me ten minutes and a box for my mug."),
                .init("How many times have I been to Wick?",
                      "Six. On Tuesday. You also worked a wedding in Penzance. How was it?"))
        case 2:
            return AirScene("kit","My timing camera caught your plate in two counties in a minute. Need a real split to show the clock’s good.",
                .init("Set it up on the Marlborough road.",
                      "River gate. Straight run. If you beat my time it’s a faulty camera.","gateA"),
                .init("Let’s have the forest. You still owe me a tyre.",
                      "I owe you half a tyre. You got it back with the top half on.","gateB"))
        case 3:
            let opening=done.contains(1) ? "There’s a page missing from Finn’s books. I’ve got it." : "Vane bought two minutes of adverts on my show. I kept the receipt."
            return AirScene("nel",opening+" Get me back on air in Milton Keynes.",
                .init("West box first. What’s on the paper?",
                      "My signature. I’ll tell you the rest when both needles move.","gridWest"),
                .init("East first. And you can stay on the line.",
                      "Fine. You’ll hear me making a brew and rehearsing an apology.","gridEast"))
        case 4:
            if done.contains(4) {
                return AirScene("ash","Your Kestrel’s back in River Street, freshly painted. They’ve put the keys up there again.",
                    .init("Why do you let them do that?","I get overtime. You get a car. Up you go."),
                    .init("Tell me the crane’s had a service.","It’s had a birthday. Made it a cake."))
            }
            return AirScene("ash","Orange Kestrel in my yard. Vane parked it with the boot open. There’s a set of plates in there for your car.",
                .init("Pass us the keys.","Look up. That yellow chest. Someone’s finally found a use for the crane."),
                .init("You want me to nick the whole car?","It’s evidence. Move the evidence very quickly to a breaker’s in Leeds."))
        case 5:
            return AirScene("sol","First time I rang for a lift a bloke turned up with his bath on the roof. I’m ringing you. We’ve lost the flood pumps.",
                .init("I’ll keep the generator on the A66.",
                      "Right. I’ll send the kids out with torches so you can see the drive.","passRoad"),
                .init("I can cut over the ridge if it’s still there.",
                      "Checked it this morning. Mind the coils. They cost more than the van.","passTrail"))
        case 6:
            return AirScene("iona","One of our mics picked up a lorry, two blasts of a horn and a woman laughing herself sick. Are you Jo?",
                .init("Does this woman live in Wick?",
                      "Aye. She tells me the whole story every time I put a battery in."),
                .init("Could I borrow your camera?",
                      "Yes. Anything with antlers, I’ll pay you for. Anything with plates, keep it."))
        case 7:
            let intro=liveLine ? "Mags is holding. Her rules, her own voice." : proof ? "You’ve got "+evidence+". I’ve got the original bill." : "I’ve got a £640 bill for a free lift and your number plate on it."
            return AirScene("nel",intro+" One working mic at Dunnet. What are we doing with it?",
                .init("You go first, Nel. Tell them what you signed.",
                      "Right. My own name. No music under it. Don’t give me time to wriggle out."),
                .init("Read the warning. Mae gets the originals.",
                      "I’ll leave the names off air. She can work through the lot in print."),
                liveLine ? .init("Patch Mags through. She gets the last word.",
                                 "You know she’s been practising on the speaking clock? It’s cost her a fortune."):nil)
        case 8:
            return AirScene("mae","Every paper in this bundle’s got a Vane invoice on page three. I paid a fella to put a sofa advert on the top.",
                .init("Inland. That sofa going cheap?",
                      "A8 then. If anyone asks, two hundred quid. Buyer collects.","antrim/B"),
                .init("I’ll drop a copy by the coast for you.",
                      "Whitehead first. I owe the shop a favour. We printed their phone number as a winning raffle ticket.","antrim/A"))
        case 9:
            return AirScene("rona","When the valve went I got halfway through a warning about a whale. Kirkwall thinks there’s a Wendy on the slip.",
                .init("I’ll bring it straight past the works.",
                      "Lovely. Sit it upright. It’s got its own little belt.","orkney/A"),
                .init("I’ll check for Wendy by the beach.",
                      "Give her my regards. She owes me a creel and ten yards of line.","orkney/B"))
        case 10:
            return AirScene("nel","I’m sick of the man who sings our postcode. Go get me something that sounds like home.",
                .init("That wheel at Wheal South has a limp.",
                      "My dad used to grease it. Always missed the same tooth.","iron"),
                .init("Truro bells. From underneath this time.",
                      "Stand in the close when they go. You can feel it in your fillings.","bronze"))
        case 11:
            return AirScene("kit","Fifteen roundabouts. Last time I did this lap my driving instructor was on the bus, taking notes.",
                .init("What did she give you?","Six minors and a lift back to the start."),
                .init("Tell her I’m going for your time.","She’s on the bridge. High-vis. Huge flask. Try to wave."))
        case 12:
            return AirScene("maz","Thirty bunches for a wedding. If they miss that flight, I’ve got to go over myself and make small talk.",
                .init("Telegraph then. Get your apron back on.",
                      "Bless you. Two straps round the crate and mind the corners.","scilly/A"),
                .init("Pelistry still doing those orange ones?",
                      "Aye. Bride wanted blush. I’ve told her they’ll calm down on the plane.","scilly/B"))
        case 13:
            return AirScene("joss","I can hear a bass note on the hydrophone. Will you go out and see if it follows you? I’m barred from the launch.",
                .init("I’ll stick to the Inner Channel. Why barred?",
                      "I put the football on the harbour frequency. It went to penalties.",Sounding.eastID),
                .init("I’ll take the western buoy. You take the blame.",
                      "Fair. Three clean readings, then the set on Tresco. Check both bands.",Sounding.westID))
        case 14:
            return AirScene("ray","Courtyard’s full. I’ve shown them the fire exits twice. Could you fetch the second half of the evening?",
                .init("One bell for Whistle and the coast print.",
                      "That’s the one. You can see my mum in the sea if you know where to look.",Redway.short),
                .init("Two bells at Starlight. Let’s run Night post.",
                      "Last tin on the shelf. I’ll leave the lamp on. You’ll have to focus it.",Redway.long))
        default:
            return AirScene("sal","Last bus to Steel End. If they miss that train the whole late shift sleeps at mine. I’ve only got six mugs.",
                .init("Where’s the staff for the signal box?",
                      "In your hand, love. Bit of brass. Keep hold of it till you get up on the platform."),
                .init("Anyone I need to wait for?",
                      "Frank in the grey coat. He does his running from the waist up. Watch the door."))
        }
    }
}

extension Run {
    func signOff(_ job:ActiveJob,_ reply:Int)->[AirLine] {
        let b=job.bonus
        switch job.id {
        case ComfortZone.job:return demoReceipt(job)
        case SaleRoom.job:return LotSpeech.receipt(job.sale)
        case Platers.job:return boxReceipt(job)
        case PennyBank.job:return pennyReceipt(job)
        case Vane.job:
            if job.tail?.step == .deliver {
                let car=doubleCar?.hp ?? 100
                let first=car<72 ? "Well. It looks crushed now. You keep the slip, love. I’ll see to the plates." :
                    "Two years crushed and hardly a mark on it. You keep the slip, love. I’ll see to the plates."
                return [AirLine("bev",first),AirLine("bev","I’m outside Pam’s. I’ve given her two pips. The net curtain’s just moved."),
                        AirLine("jo","So go and knock."),AirLine("bev","Give us a minute, love.")]
            }
            return [AirLine("bev","That’s not my signature. You can read it. I’ll run a copy round to Pam’s. You hang on to that one."),
                    AirLine("bev","Right. I’ve put it through her door. Hang on. It’s come back out."),AirLine("jo","What’s she put?"),
                    AirLine("bev","‘That’s never your writing, you daft cow.’ And there’s a kiss.")]
        case 0:
            return [AirLine("tape","Hard Shoulder FM, you’re through. Two pips if your lift got you home."),
                    AirLine("mags","There you go. Didn’t cost me a penny. Tell the lad in the van he’s left his good gloves."),
                    AirLine("jo",b>0 ? "Both sides. Same two pips. Why’s Vane got them on an invoice?":"A van. I’d love to know how they got a van in my Midge.")]
        case 1:
            return [AirLine("finn",b>0 ? "Hear the man between tracks? That’s Vane. ‘Every time they pip, put it through as a tow.’":
                                  "The book’s in time order. Every free lift on the radio, a paid recovery on the next line."),
                    AirLine("jo",done.contains(0) ? "£640 for a pair of gloves. We’re in the wrong trade.":"Didn’t have to tow a thing. Just sit by the radio with a pen."),
                    AirLine("finn","Flip to page one. The carbon’s gone but you can still feel where somebody signed.")]
        case 2:
            return [AirLine("kit",b>0 ? "There’s a bit where you leave the ground. I’ve taken it off the mileage.":"Your time checks out. Those other plates are copies."),
                    AirLine("jo","Print me the two photos. Leave in the bit where the other me’s picking my nose.")]
        case 3:
            return [AirLine("nel","I signed Vane’s first claim. He covered the mast rent. One fake tow to keep the lifts on air."),
                    AirLine("jo",reply==1 ? "Put that cup down, Nel. How many after that?":"I can hear you breathing. Go on."),
                    AirLine("nel","He kept my signature. Stamped it on every one. I let him because the rent kept coming.")]
        case 4:
            return [AirLine("ash","Six sets of plates in the spare wheel well. All yours. There’s a little note stuck on the back."),
                    AirLine("jo","‘Please return when finished.’ Oh, that’s nice.")]
        case 5:
            return [AirLine("sol",b>=680 ? "Your shortcut beat the water here. Just.":"Listen to that. That’s two feet of river going back where it belongs."),
                    AirLine("jo","Did the bloke ever get his bath home?"),
                    AirLine("sol","It’s in my garden. I grow spuds in it.")]
        case 6:
            return [AirLine("iona",job.bits&1 != 0 ? "I printed your photo. It’s on the fridge between the vet’s number and an eviction notice for a badger.":"The receiver’s up. Wick’s coming in clear."),
                    AirLine("iona",story?.consent==true ? "Mags wants the first question. She says you can have the second if it’s short.":"Mags has left her number in the red box up in Wick. Ring before you say a word about her on that show.")]
        case 7:
            switch Broadcast(rawValue:reply) ?? .confession {
            case .confession:
                return [AirLine("nel","My name’s Nel Penrose. I signed the first false tow slip for Vane Recovery. I’ve got it here."),
                        AirLine("jo","And I’m Jo. Apparently I drove it. Anyone else got a car with a better social life than them?"),
                        AirLine("finn","Jo? The switchboard’s gone solid red. Where do we start?"),
                        AirLine("nel","Line one. And let them finish.")]
            case .press:
                return [AirLine("jo","If you got home free and the fund got a bill, keep the envelope. Ring the Larne Late. Ask for Mae."),
                        AirLine("mae","Package arrived. Is that a real signature on the first one?"),
                        AirLine("nel","It’s mine. Spell Penrose with one N."),
                        AirLine("mae","Hold page one. Move the bloody sofa.")]
            case .collect:
                return [AirLine("mags","I was five hours at that bus stop. A baker in a van saw my shoes fill up with rain. Took me home for nothing."),
                        AirLine("jo","I’ve got "+evidence+" right here. Vane charged our lift fund £640."),
                        AirLine("mags","Well, Mr Vane. For six hundred and forty pounds I’d like you to come to Wick, in person."),
                        AirLine("mags","I’ve got another twelve people here. We’d all like a lift to the bank.")]
            }
        case 8:
            return [AirLine("mae",b>0 ? "Whitehead sold out before the milk arrived. One of the buyers brought his own invoice.":"First call in Larne. Another recovery in the same car, same minute, other side of the water."),
                    AirLine("jo","Tell me you kept a copy."),AirLine("mae","Jo. I own a printing press.")]
        case 9:
            return [AirLine("rona","Radio check. One, two. Just had a lovely call from a Wendy on Hoy."),
                    AirLine("jo","You’re joking."),AirLine("rona","Absolutely furious.")]
        case 10:
            return [AirLine("nel","That little scrape before the bell. Was that you?"),
                    AirLine("jo","Him up in the tower. Takes his chair with him when he stands up."),
                    AirLine("nel","Leave it in. You’re on 95.7.")]
        case 11:
            return [AirLine("kit",b>=950 ? "I’m going to need a bigger stopwatch. That’s gold.":"All fifteen. You should see the drawing you’ve made on the tracker."),
                    AirLine("jo","I can see it. Looks like a shopping trolley with planning permission.")]
        case 12:
            return [AirLine("maz","Wheels up in a minute. They’ve put my flowers where the co-pilot normally sits."),
                    AirLine("jo","Do they get the little wings?"),AirLine("maz","I’m asking.")]
        case 13:
            return [AirLine("joss","I’ve lined up your three readings. The noise moves with the current. It’s the chains under the buoys."),
                    AirLine("jo","So it is music."),AirLine("joss","In my defence, I was hoping for a monster.")]
        case 14:
            return [AirLine("ray",b>0 ? "There’s a kid here who’s just seen their dad on his old night round. Wants you to run it again.":"There. Woman in the striped costume, waving like mad. That’s Mum."),
                    AirLine("jo","Which button do I press to go round again?"),AirLine("ray","Just come back to the projector. I’ll put the kettle on.")]
        default:
            return [AirLine("sal","Guard’s got the staff. That’s them off. Heard a cheer go up in the last carriage."),
                    AirLine("jo",reply==1 ? "Frank make it?":"All present?"),
                    AirLine("sal","Frank’s already complained about the seats. You did well.")]
        }
    }

    func callBoxPitch()->AirScene {
        let question:String
        if let cut=story?.ending {
            switch cut {
            case .confession:question="Nel’s answering the phones herself. They queue up to give her hell, then they offer her a lift."
            case .press:question="The paper’s arrived. They’ve put that picture of Vane right on the fold. Give it a squeeze. He nods."
            case .collect:question="I did have twelve people with me, by the way. Two were only there to keep out of the wet."
            }
            return AirScene("mags",question,
                .init("You’d make a decent presenter. Come on the next one?",
                      "Aye. First name only, and I finish my own sentences. Haven’t told them I need Wednesdays off for bowls."),
                .init("We’ll leave you off the next one. Found your baker?",
                      "Lovely man. Thirteen years we’ve been married. I’m pulling your leg, Jo."))
        }
        if story?.consent != nil {
            question="Jo, I remember you. About that show at Dunnet. Do you want me on the line or are we keeping this between us?"
        } else if done.contains(3) {
            question="I heard Nel signed it. She got me home once too. I can be grateful and still want the money back."
        } else if proof {
            question="You’ve got "+evidence+"? Good. Now ask who drove me that night. I’ve got his name sewn into a glove."
        } else {
            question="Mags in Wick. They used your plate on my bill. A baker took me home for free. You’re the first person who’s asked."
        }
        return AirScene("mags",question,
            .init("Would you tell it yourself, live from Wick?",
                  "Aye. First name only and I finish my own sentences. Make sure you’ve got proof before we go on."),
            .init("I’ll keep your name and voice off air.",
                  "Thank you. Leave a line open for people who do want to speak. Ring me if you change your mind."))
    }
}
