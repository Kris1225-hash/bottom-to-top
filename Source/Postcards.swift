import Foundation
import simd

// Plates keep their original save IDs, including the out-of-sequence
// Milton Keynes plate. The album can be opened in an older journey.
struct CoastCard {
    let id,place,road,clue,note:String
    init(_ id:String,_ place:String,_ road:String,_ clue:String,_ note:String) {
        self.id=id; self.place=place; self.road=road; self.clue=clue; self.note=note
    }
    var photo:String {id.replacingOccurrences(of:"/",with:"-")}
    static let book:[CoastCard]=[
        .init("card0","The Lizard","CORNWALL","Walk past the pub towards the red and white radio mast.",
              "I promised you a call from every stop. The booth ate my last coin, so you’re getting postcards. The light was still on when I left."),
        .init("card1","Kynance turn","A3083","Go north from the Kynance junction. Look along the verge on the east side.",
              "Found a bit of green stone in my shoe. Same colour as the sea by your studio. I’ll give it back to the beach on the way home."),
        .init("card2","Dartmoor","A30","Find the granite tor beside the A30. Check the grass on the north side of the road.",
              "The mist came down halfway through your weather forecast. Heard you say ‘excellent visibility’ just as the bonnet disappeared."),
        .init("card3","Salisbury Plain","A303","Pull in on the stone circle side of the road. The plate is just outside the ring.",
              "Walked round twice and counted a different number each time. I’m going with seventeen. Please don’t make this the phone-in question."),
        .init("card4","Oxford","OXFORDSHIRE","Look across the road from the clock tower, beyond the eastern pavement.",
              "Two clock faces here. I ran round to check if they agreed. They did, until I got there at the exact moment the hand moved."),
        .init("cows","Milton Keynes","BUCKINGHAMSHIRE","Find the painted herd in the park. Check the grass just south of the nearest pair of horns.",
              "I asked one of the locals which exit I wanted. She stared at me, completely still, for a good minute. Lovely paintwork, though."),
        .init("card6","Leicester","M1","Find the fenced verge on the west side. Come from the houses and stay off the carriageway.",
              "A lorry went past carrying another lorry. Felt like a good moment to pull over and eat the sandwiches. The little one was blue."),
        .init("card7","Sheffield","YORKSHIRE","Follow the works road past the brick stacks. Look on the west side before the bend.",
              "The whole street turned copper at half five. I recorded a minute of the shift change for you. Someone whistled in exactly the right key."),
        .init("card8","Bowes","A66","Start at the castle gate and follow the road uphill. Look for the plate on the outside of the bend.",
              "There’s a draught through that gate strong enough to turn the pages of a road atlas. It landed on Orkney. I’ll take the hint."),
        .init("card9","Gretna","A74(M)","Head northwest from the big junction. The plate is on the side towards the Solway road.",
              "Crossed the line halfway through your first song. The signal went for two bars and came back to catch me singing the wrong words."),
        .init("card10","Stirling","CENTRAL SCOTLAND","Head north from the castle junction. Search the strip of grass on the castle side.",
              "You can see the flag before you see the castle. There’s a loose clip knocking against the pole like the needle at the end of a record."),
        .init("card11","Drumochter","A9","Follow the old road back to the A9. Check the verge below the summit receiver.",
              "The car radio found you again at the top. For a minute I could hear your voice on two stations, a second apart. A tiny mountain duet."),
        .init("card12","Lochside","CAIRNGORMS","Walk towards the water from the A9. Look between the road and the near bank.",
              "Switched the engine off and sat there until the water settled. The hills looked twice as tall. Then I dropped the cap off my flask."),
        .init("card13","Black Isle","A9","Cross the cable bridge going north. Look west of the road before the next junction.",
              "Every pair of cables made a neat little shadow across the road. If you drove at the right speed you could use the bridge as a metronome."),
        .init("card14","Mey","A836","Turn west along the north coast. The plate is on the seaward side of the lane to Dunnet.",
              "I can see the last light from here. There’s a patch on the dial where the sea comes through louder than the music. Leave it in the mix."),
        .init("antrim/card0","Belfast","NORTHERN IRELAND","Leave the ferry terminal on foot. Search the grass at the feet of the two yellow cranes.",
              "From the ferry those cranes look like two enormous people leaning over a garden wall for a chat. Mae says they’ve been at it for years."),
        .init("antrim/card1","Carrickfergus","ANTRIM COAST","Go up the coast road to the castle. Look outside the west side of the gate.",
              "The wind took the corner off Mae’s late edition. I found the crossword up against the castle wall. Seven down was ‘harbour’."),
        .init("antrim/card2","Whitehead","ANTRIM COAST","Take the coast road past Carrickfergus. Walk west from the lighthouse door.",
              "A woman here can tell which boat’s coming in by the sound of its engine. She got three in a row while I was buying stamps."),
        .init("orkney/card0","South Ronaldsay","ORKNEY","Head east out of the ferry village. Search just north of the striped lighthouse.",
              "The boat was still rocking when I got off. So was the road, according to my knees. Rona gave me a mug of tea with a lid on it."),
        .init("orkney/card1","Lamb Holm","ORKNEY","Stop between the barriers. The plate faces the little chapel from the west.",
              "The bell above that little door is just a shade flat. I stood outside humming the right note until a passing driver joined in with the horn."),
        .init("orkney/card2","Kirkwall","ORKNEY","Go to the red sandstone towers. Look for the plate on the east side of the church.",
              "The post office was shut, so I slid this under the door. If it gets to you before I do, keep the kettle warm. I’ve a few more miles in me.")
    ]

    var part:Int {id.hasPrefix("orkney/") ? 2:id.hasPrefix("antrim/") ? 1:0}
    func destination(_ game:Game)->Site? {
        guard let index=game.catalog.lookup[id] else {return nil}
        let site=game.catalog.markers[index]
        let w=game.world
        if w.sameLand(game.state.pos,site.p) {return site}
        // Give a real departure for the next leg. There is no driving
        // graph over open water, even between the two ferry districts.
        if let here=w.district(game.state.pos) {return game.catalog.site(here.localPier)}
        if let there=w.district(site.p) {return game.catalog.site(there.port)}
        return nil
    }
}
struct Album {
    enum Leaf {case spread,mine,theirs}
    var printLeaf:Leaf?
    var index=0
    mutating func photograph(_ leaf:Leaf) {
        printLeaf=leaf;back=false;turning=false
    }
    var back=false
    var turning=false
    var card:CoastCard {CoastCard.book[index]}
    mutating func select(_ n:Int) {
        printLeaf=nil
        let count=CoastCard.book.count
        index=(n%count+count)%count
        back=false
        turning=false
    }
    mutating func open(_ g:Game,_ preferred:String?) {
        if preferred==nil,let p=g.state.february,p.printable,!p.seen || g.state.collected.isEmpty {
            photograph(.spread)
            return
        }
        let book=CoastCard.book
        if let id=preferred ?? g.state.collected.last,let at=book.firstIndex(where:{$0.id==id}) {select(at);return}
        let at=book.indices.min{a,b in
            func gap(_ i:Int)->Float {
                guard let k=g.catalog.lookup[book[i].id] else {return .infinity}
                return distance(g.state.pos,g.catalog.markers[k].p)
            }
            return gap(a)<gap(b)
        }
        select(at ?? 0)
    }
}
