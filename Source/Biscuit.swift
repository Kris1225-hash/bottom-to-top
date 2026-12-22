import Foundation
import simd

struct BiscuitOption:Equatable {
    let title:String
    let move:BiscuitMove?
    let enabled:Bool

    init(_ title:String,_ move:BiscuitMove?=nil,enabled:Bool=true) {
        self.title=title;self.move=move;self.enabled=enabled
    }
}

struct BiscuitDisplay {
    let head:String
    let note:String
    let gifts:[BiscuitGift]
    let sterling:Int
    let options:[BiscuitOption]

    static func make(_ site:BiscuitLocation,_ book:BiscuitBook,_ cash:Int)->BiscuitDisplay {
        let p=book.progress
        let shut=BiscuitOption("Close the tin")
        switch site {
        case .plain:
            guard let turn=p.turn else {
                return .init(head:"YOUR TURN",note:"Forty here. It’s for the person who needs it. If that’s you, that’s enough.",
                             gifts:[],sterling:40,options:[.init("Take the £40",.takeForty),
                                    .init("Put in £20 of your own",.addTwenty,enabled:cash>=20),shut])
            }
            if !p.replies {
                if book.westLeft {
                    let note=turn == .took
                        ? "Four tyres cost a fortune. I hope it helped. The bit of green glass crossed on the ferry. It’s got a hole for a cord."
                        : "June got her petrol. She left Ma’s wren pin. Ma wore it on her Sunday coat in Carrickfergus."
                    return .init(head:turn.replyHead,note:note,gifts:[turn.reply],sterling:0,
                                 options:[.init("Keep the "+turn.reply.title,.collectReply),shut])
                }
                let note=turn == .took ? "I took the forty. I’ve put the lid back on.  J."
                                     : "Sixty now. Put the lid on tight, or the damp’ll be in it.  J."
                return .init(head:"YOUR TURN",note:note,gifts:[],sterling:turn == .left ? 60:0,options:[shut])
            }
            if p.posted {
                if !book.postLeft && !p.collectedPost {
                    return .init(head:"STAMP’S ON",note:"For the west wall in Carrickfergus. It’s going the long way round.  J.",
                                 gifts:[.stampedCard],sterling:0,options:[shut])
                }
                return .init(head:"IT GOT ROUND",
                             note:"We’d both been calling it my tin. I sent a luggage tag with both places on. It’ll have to share as well.",
                             gifts:p.collectedPost ? []:[.bridgeTag],sterling:0,
                             options:p.collectedPost ? [shut]:[.init("Keep the two-shores tag",.collectPost),shut])
            }
            var options=[BiscuitOption]()
            if p.pocket.contains(.stampedCard) {options.append(.init("Leave the stamped postcard",.postCard))}
            options.append(shut)
            return .init(head:turn.replyHead,
                         note:"If you find one of our cards on the west wall in Carrickfergus, it can come back here. The stamp’s on for a reason.",
                         gifts:[],sterling:0,options:options)
        case .carrick:
            let handed=p.donations.last
            if !book.gateLeft,let item=handed,p.nextGift != nil {
                return .init(head:"LEFT FOR THE NEXT ONE",note:"Jo left the "+item.title+". Lift the corner of the paper and you’ll see it.",
                             gifts:[item],sterling:0,options:[shut])
            }
            guard let gift=p.nextGift else {
                return .init(head:"SAVE THE LAST ONE",note:"You’ve left a fine set of bits. The last fifteen’s for somebody who hasn’t found the tin yet. Mind that lid.",
                             gifts:[.fifteen],sterling:0,options:[shut])
            }
            let note:String
            if handed==BiscuitGift.seaGlass || handed==BiscuitGift.wrenPin {
                note="You’ve been in the gap. I put a note in there before the rain. I didn’t know if it would come back round."
            } else {
                switch gift {
                case .chinaButton:note="Take one. Leave one. The blue button came off the coat I wore to my first dance."
                case .dogDrawing:note="Ta for the "+(handed?.title ?? "little thing")+". That’s Patch. He’s sitting on the lead to stop us taking him home."
                case .stampedCard:note="For the person eating a sandwich in the gap on the Plain. If you’re over that way, put the card in their tin."
                default:note="Wrapped it this time. My sister says I gave the game away by leaving a cherry mark on her blanket."
                }
            }
            let options=p.swapItems.map{BiscuitOption("Leave your "+$0.title,.swap($0))}+[shut]
            return .init(head:gift == .fifteen ? "FOR YOUR TEA":"TAKE ONE. LEAVE ONE.",
                         note:note,gifts:[gift],sterling:0,options:options)
        }
    }
}

/// Opening a tin is camera-side state. Its contents and the choice of
/// whose item is inside come from the saved book.
struct BiscuitVisit {
    let location:BiscuitLocation
    var cursor=0
    var lift:Float=0
    var closing=false
}

extension Game {
    var biscuitWindGain:Float {
        guard !state.motoring,state.storey==nil,state.lift<0.72 else {return 1}
        return BiscuitSites.windGain(at:state.pos)
    }

    private var biscuitCanReach:Bool {
        mode == .street && !state.motoring && !state.projecting && !state.atDeck && !state.atOche &&
        state.ride==nil && reader==nil && transfer==nil && state.storey==nil && state.lift<0.30 &&
        state.law.level==0
    }

    var biscuitNearby:BiscuitSite? {
        guard biscuitCanReach else {return nil}
        return catalog.biscuitSites.first {site in
            let d=state.pos-site.p
            return length_squared(d)<sq(1.72) && dot(d,dir(site.yaw)) > -0.22
        }
    }

    var biscuitPage:BiscuitDisplay? {
        guard let visit=biscuitVisit,!visit.closing,biscuitNearby?.location==visit.location else {return nil}
        return BiscuitDisplay.make(visit.location,state.biscuits ?? BiscuitBook(),state.cash)
    }

    var biscuitPrompt:(String,String)? {
        if let visit=biscuitVisit,let page=biscuitPage,page.options.indices.contains(visit.cursor) {
            return ("E",page.options[visit.cursor].title)
        }
        return biscuitNearby.map{_ in ("E","Open the biscuit tin")}
    }

    @discardableResult func useBiscuit()->Bool {
        guard let site=biscuitNearby else {return false}
        if let visit=biscuitVisit,!visit.closing,visit.location==site.location,let page=biscuitPage,
           page.options.indices.contains(visit.cursor) {
            let option=page.options[visit.cursor]
            guard let move=option.move else {closeBiscuit();return true}
            guard option.enabled else {say("There isn’t £20 in your pocket");return true}
            let cash=state.cash.addingReportingOverflow(move.cash)
            var book=state.biscuits ?? BiscuitBook()
            guard !cash.overflow,cash.partialValue>=0,book.commit(move) else {return true}
            state.biscuits=book;state.cash=cash.partialValue
            biscuitVisit?.cursor=0
            sound?(.pickup)
            emit("Biscuit tin • "+option.title)
            if let next=biscuitPage {say(next.head,4.5)}
            store(true)
            return true
        }
        let lift=biscuitVisit.flatMap{$0.location==site.location ? $0.lift:nil} ?? 0
        biscuitVisit=BiscuitVisit(location:site.location,lift:lift)
        if let page=biscuitPage {say(page.head,4.5)}
        sound?(.latch)
        return true
    }

    @discardableResult func browseBiscuit(_ step:Int)->Bool {
        guard let visit=biscuitVisit,let page=biscuitPage else {return false}
        let count=page.options.count
        let next=(visit.cursor+step%count+count)%count
        biscuitVisit?.cursor=next
        say(page.options[next].title,3.5)
        return true
    }

    @discardableResult func closeBiscuit()->Bool {
        guard biscuitVisit?.closing==false else {return false}
        biscuitVisit?.closing=true
        sound?(.latch)
        return true
    }

    func stepBiscuits(_ dt:Float) {
        if var visit=biscuitVisit {
            if biscuitNearby?.location != visit.location {visit.closing=true}
            visit.lift=sat(visit.lift+dt*(visit.closing ? -3.3:2.75))
            biscuitVisit=visit.closing && visit.lift==0 ? nil:visit
        }
        guard var book=state.biscuits else {return}
        let west=distance_squared(state.pos,BiscuitSites.plainTin)>sq(31)
        let gate=distance_squared(state.pos,BiscuitSites.carrickTin)>sq(29)
        book.departed(west:west,gate:gate)
        if book != state.biscuits {state.biscuits=book}
    }
}
