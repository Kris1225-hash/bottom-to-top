import Foundation
import simd

extension Site {
    var callBox:Bool {id.hasPrefix("call/")}
}

extension Catalog {
    // Install these last. A new phone must never renumber a parked car,
    // reroll a terrace or land on the escape line out of a forecourt.
    static let phoneStops=[
        ("shop0","Tin Can"),("toll","Truro"),("shop1","Red Soil"),("shop3","Milton Keynes"),
        ("shop4","Pit Lane"),("shop5","Northbound"),("shop6","Penrith"),("shop8","The Bothy"),
        ("shop9","Aviemore"),("broadcast","Wick")
    ]
    func installCallboxes() {
        let lizard=V2(-8,27)
        mark("call/lizard",.board,"Wick line  /  The Lizard",lizard+V2(0,-1.41),0)
        for (id,name) in Self.phoneStops {
            guard let i=lookup[id] else {continue}
            let host=markers[i]
            let road=world.nearest(host.p,extended:true)
            let f=host.type == .garage ? dir(host.yaw):right(road.f)*(road.side<0 ? 1:-1)
            let aim=yawOf(f),across=right(f)
            func room(_ base:V2)->Bool {
                let mat=base+f*1.44
                guard world.nearest(base,extended:true).edge>2.8,
                      world.nearest(mat,extended:true).edge>1,
                      world.edgeDistance(base)>3,world.floorY(mat)>0.21,
                      clearForFoot(base,1.36),clearForFoot(mat,1.09),
                      clearForFoot(base+f*2.13,0.54),
                      abs(contactY(base)-contactY(mat))<0.24,
                      !markers.contains(where:{distance_squared($0.p,mat)<sq($0.radius+0.9)}),
                      !vehicles.contains(where:{$0.box.distanceTo(base)<1.45 || $0.box.distanceTo(mat)<1.48}),
                      length_squared(countryCollision(base,0.91))+length_squared(countryCollision(mat,0.51))<0.00001 else {return false}
                return true
            }
            var spot:V2?
            options:for offset:Float in [7.28,8.52,9.92,11.48,14.26,17.45,20.72,25.21] {
                for gap:Float in [-1.5,-2.9,0.02,-4.3,-5.8,1.13] {
                    for sign:Float in [1,-1] {
                        let p=host.p+across*(offset*sign)+f*gap
                        if room(p) {spot=p;break options}
                    }
                }
            }
            if let p=spot {
                let size=V3(1.15,2.5,1.15)
                let h=contactY(p)
                lot(.phone,p,aim,size,solid:false,ground:h)
                addWall(OBB(p,V2(size.x,size.z),aim),size.y,h,12)
                mark("call/"+id,.board,"Wick line  /  "+name,p+f*1.44,aim+pi)
            }
        }
    }
}

// Local volunteers drive these routes between jobs. The last one is a
// post-broadcast invitation. None of the lifts is needed to finish the drive.
struct Lift {
    let voice:String
    let skin:Int
    let from:Int
    let to:Int
    let ask:String
    let first:String
    let answer:String
    let tell:String
    let goodbye:String
    let limit:Float
    var name:String {voice.capitalized}
    var start:String {"shop"+String(from)}
    var finish:String {"shop"+String(to)}
    var marker:String {"lift/"+voice}
    static let line:[Lift]=[
        Lift(voice:"maz",skin:7,from:0,to:1,
             ask:"Going towards Exeter? The flowers got on the train. I didn’t.",
             first:"I used to put a carnation under the wiper every time somebody gave me a lift.",
             answer:"How could you tell who’d given you one?",
             tell:"There’s a taxi in Penzance with a window box.",
             goodbye:"Look in the glovebox when you get a minute. Mind the pin.",
             limit:16),
        Lift(voice:"kit",skin:9,from:2,to:3,
             ask:"V6 Auto in Milton Keynes, if you’re going that way. I’ve got a test.",
             first:"I do the commentary on my own laps. Saves a fortune.",
             answer:"What do you say when you crash?",
             tell:"We’ll go over to the cricket.",
             goodbye:"Cheers. If anyone asks, I drove. My instructor’s in there.",
             limit:12),
        Lift(voice:"sal",skin:3,from:4,to:5,
             ask:"Northbound, just past Leeds. It’s a long walk in these shoes.",
             first:"Every Friday a man got on my bus at five to midnight. Last stop, then straight back.",
             answer:"Getting his money’s worth?",
             tell:"His wife worked nights. Didn’t like the quiet. We did the crossword.",
             goodbye:"Six across was charity. I’ve just got it.",
             limit:14),
        Lift(voice:"ray",skin:18,from:6,to:7,
             ask:"Taking this reel up to Clyde Side. My lift’s just gone past with the door open.",
             first:"Last time we showed this, the projector stopped with the couple about an inch apart.",
             answer:"Did you get it going again?",
             tell:"Eventually. Half the audience had gone ahead without them.",
             goodbye:"Two seats at the back any time you fancy it, Jo.",
             limit:18),
        Lift(voice:"joss",skin:38,from:8,to:9,
             ask:"Spey Service, by Aviemore. I’m picking up a bit of very expensive string.",
             first:"Someone’s been playing my recordings to babies. They go straight to sleep.",
             answer:"Whales?",
             tell:"The eleven o’clock car ferry going astern. Best seller.",
             goodbye:"You’ve got a lovely tick on that indicator. Can I borrow it?",
             limit:15),
        Lift(voice:"mags",skin:5,from:9,to:10,
             ask:"Last Fuel, just down from Brora. I’ve been looking forward to this.",
             first:"I never did tell you who was driving the van that night.",
             answer:"You said it was a baker.",
             tell:"It was. And that’s as far as he wanted it to go. You did ask.",
             goodbye:"It’s nice to finally meet you. Here, those are your gloves now.",
             limit:10)
    ]
    static func supports(_ model:Vehicle)->Bool {
        switch model {
        case .hatch,.coupe,.rally,.taxi,.classic,.van,.cairn:return true
        default:return false
        }
    }
    static func step(_ model:Vehicle)->V2 {
        let d=DoorShape(model)
        return V2(-d.x-0.52,d.back-0.24)
    }
}

extension Site {
    var liftStop:Bool {id.hasPrefix("lift/")}
    // Relative to every garage front. The service lane and the salvage
    // counter on the other side stay clear for cars and pedestrians.
    var liftKerb:V2 {p-right(dir(yaw))*4.72-dir(yaw)*2.24}
}

extension Catalog {
    func installLifts(){
        for lift in Lift.line {
            let site=site(lift.start)
            mark(lift.marker,.board,"Lift  /  "+lift.name+" to "+self.site(lift.finish).title,site.p,site.yaw)
        }
    }
}
