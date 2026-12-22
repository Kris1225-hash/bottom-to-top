import Foundation
import simd

/// Canting Basin, in the eastern wedge of the west Glasgow loop. All
/// addresses are in the same continuous world as the M73 and the A8.
enum Canting {
    static let centre=V2(930,22756)
    static let half=V2(75,26)
    static let deck:Float=11.38
    static let water:Float=deck-2.40
    static let doocot=V2(0,-29.765)
    static let yard=V2(964,23053)
    static let hall=V2(975,22807.5)
    static func here(_ p:V2,_ margin:Float=0)->Bool {
        let d=abs(p-centre)
        return d.x<366+margin && d.y<649+margin
    }
    static func near(_ p:V2,_ margin:Float=0)->Bool {
        let d=abs(p-centre)
        return d.x<half.x+margin && d.y<half.y+margin
    }
    static func at(_ x:Float,_ z:Float)->V2 {centre+V2(x,z)}
    static func q(_ x:Float,_ y:Float,_ z:Float)->V3 {v3(at(x,z),y+deck)}
}

// Append the dock roads after all the original mainland and island links.
// Save files use the original indices for routes and parked vehicles.
extension Network {
    func shipyardRoads() {
        guard let street=links["west1"]?.first(where:{roads[$0.id].code=="CLYDESIDE"}) else {
            preconditionFailure("Clydeside needs its east-west arterial")
        }
        let cross=head(street)
        node("platN",V2(922,22826))
        node("platS",V2(945,22693))
        branch("west0","platS",.urban,"GOVAN RD",[V2(930,22619),V2(942,22648)],name:"quay-fitting")
        branch("platN",cross,.urban,"GOVAN RD",[V2(920,22871)],name:"quay-ferryRd")
        // Two independently routable ways round the dock, with a straight
        // central approach at each T. Industrial roads keep the lorries off
        // the narrower row of tenements to the west.
        branch("platS","platN",.urban,"CASTLEBANK",
               [V2(896,22693),V2(854,22696),V2(827,22714),V2(812,22744),
                V2(825,22777),V2(852,22799),V2(887,22822)],name:"quay-forgeSt")
        branch("platS","platN",.quay,"GANTRY ST",
               [V2(991,22693),V2(1022,22704),V2(1032,22734),
                V2(1032,22793),V2(1011,22821),V2(973,22827)],name:"quay-canting")
        // North of the boulevard the two wings of the tram depot make
        // a through street and a second, longer loop under the arches.
        node("tramS",V2(900,23017))
        node("tramN",V2(900,23113))
        branch(cross,"tramS",.urban,"FERRY RD",[V2(899,22957)],name:"quay-saw")
        branch("tramS","tramN",.urban,"FERRY RD",[V2(900,23065)],name:"quay-tank")
        branch("tramN","west3",.urban,"FERRY RD",[V2(903,23157),V2(902,23185),V2(885,23212)],name:"quay-kelvin")
        branch("tramS","tramN",.urban,"FOUNDRY ST",
               [V2(953,23005),V2(1000,23005),V2(1032,23016),
                V2(1043,23052),V2(1036,23098),V2(1008,23116),V2(961,23116)],name:"quay-foundry")
        branch("tramS","tramN",.urban,"FINNIE ST",
               [V2(841,23016),V2(793,23019),V2(775,23046),
                V2(795,23082),V2(837,23110)],name:"quay-finnie")
    }
}

extension Catalog {
    /// The tiled entrance is a real recess. Divide the ground-floor solid
    /// at the jambs so the sign and bell board sit behind the shop line.
    func closeWalls(_ lot:Lot) {
        guard let kind=lot.frontage else {return}
        let plan=StreetPlan(lot,kind)
        let f=dir(lot.yaw),r=right(f)
        for i in 0..<plan.bays {
            let (offset,scale)=plan.shape(i,0)
            let p=lot.p+r*offset.x
            func section(_ x:Float,_ end:Float,_ front:Float=5.80) {
                let centre=p+r*(0.5*(x+end)*scale.x)+f*(0.5*(front-5.80)*scale.z)
                let box=OBB(centre,V2((end-x)*scale.x,(5.8+front)*scale.z),lot.yaw)
                addWall(box,lot.size.y*1.29,lot.height)
            }
            if kind == .closebar {
                section(-7.80,-7.28);section(-7.28,-6.12,4.68);section(-6.12,5.46)
                // The last door looks diagonally down the street. Partition
                // the space below the bevel, then cap it with a sloped leaf.
                section(5.46,7.80,3.46)
                let across=r*(2.26*scale.x)-f*(2.26*scale.z)
                let outward = -right(unit(across))
                let mid=p+r*(6.59*scale.x)+f*(4.59*scale.z)-outward*0.095
                let leaf=OBB(mid,V2(length(across)+0.024,0.23),yawOf(outward))
                addWall(leaf,lot.size.y*1.29,lot.height)
            } else if kind == .closeshop {
                section(-7.80,-7.15);section(-7.15,-6.05,5.05)
                section(-6.05,-0.68);section(-0.68,0.68,4.68)
                section(0.68,1.43);section(1.43,2.63,5.05);section(2.63,7.80)
            } else {
                section(-7.8,-0.95);section(-0.95,0.95,4.38);section(0.95,7.8)
            }
        }
    }
}

enum ClydesideShop {
    static let pub=["THE RIVETER","THE WEE GEAR","THE LAST LAUNCH","THE DANCING BELLE","THE MILE END","THE BRASS NUT","THE GRAVING DOCK","THE RED DOO","THE TALLY HO","THE ROPE WALK","THE BLUE TICKET","THE STAR BAR","THE SECOND SHIFT","THE WET PAINT"]
    static let owners=["DOUGIE","MACKIE","GEORDIE","IZZIE","HANNAH","ALBA","FINN","QUINN","HUGHIE","MACNAIR","FLEMING","BELL","TOMMY","ISA","SHAH","BRODIE","MCGILL","SANDHU"]
    static let goods=["NEWSAGENT","BAKERS","DRAPERS","LAUNDRY","PIE SHOP","BARBERS","RADIO REPAIRS","CYCLE WORKS","RECORDS","ELECTRICAL","CASH & CARRY","TEA ROOM"]
    static let shopfronts=[
        ["DEEP CUTS","NEAR MINT","RIVER RECORDS","BEAT PRINT","ONE MORE SIDE","OTTER VINYL","SLEEVES","TURNTABLE","MINT CONDITION","TWO SIDES","RIVERSIDE MUSIC","OFF THE HOOK"],
        ["WEST END TV","RADIO REPAIRS","GOOD AS NEW","CANTED SOUND","WEE WIRES","TUNER SERVICE","ELECTRICAL","TAKE A NUMBER","DRY DOCK HI-FI","LEFT BANK TV","LOUDSPEAKER","DIAL TONE"],
        ["FRUIT & VEG","FRESH GREENS","QUINNS MARKET","GOLDEN PEAR","LITTLE ROOTS","FERRY FRUIT","SWEET PEAS","RIVER PRODUCE","THE CORNER SHOP","WHOLE FOOD","RED APPLE","THE TATTIE SHOP"]
    ]
    static func signs(_ lot:Lot,_ kind:Frontage,_ bay:Int)->[String] {
        let n=abs(lot.seed+bay*157)
        if kind == .closehouse {return []}
        if kind == .closebar {return [lot.sign.hasPrefix("THE ") ? lot.sign:pub[n%pub.count]]}
        let first=owners[(n*13)%owners.count]+" "+goods[(n/3+bay*5)%goods.count]
        let stock=shopfronts[n%3]
        return [first,stock[(n*17+n/29)%stock.count]]
    }
}

extension Canting {
    static let apron=V2(87,36)
    static let berth=V2(71.51,-0.75)
    static let footprint=OBB(centre,apron*2)
    static let pool=OBB(centre,half*2)
    static let lofts=[doocot,-doocot]
    static let rollers=[V2(-56,-28.18),V2(37,28.18),V2(-78,-12.39)]
    static let smallPosts:[V2]={
        var posts=[V2]()
        for s:Float in [-1,1] {
            for x:Float in [-72,-48,-24,-8,8,24,48,72] {posts.append(V2(x,s*27.10))}
            for z:Float in [-20,-7,7,20] {posts.append(V2(s*76.04,z))}
        }
        return posts
    }()
    static let cleats:[V2]=[V2(-38,-26),V2(39,-26),V2(-37,26),V2(56,26),V2(-75,6),V2(75,-16)]
    static let watch:[V2]=[V2(-82,-31),V2(82,-31),V2(-82,31),V2(82,31),V2(-40,-33.8),V2(40,-33.8),V2(-39,33.8),V2(40,33.8)]
    static func inward(_ q:V2)->Float {
        if abs(q.x)>=half.x {return q.x<0 ? pi/2:-pi/2}
        return q.y<0 ? 0:pi
    }
    static func surface(_ p:V2)->Float? {
        if !near(p,12.1) {return nil}
        let d=abs(p-centre)
        guard d.x<=apron.x && d.y<=apron.y else {return nil}
        return d.x<half.x && d.y<half.y ? water:deck
    }
    /// Make a real hole. All grid vertices beneath the vertical quay
    /// masonry lie below the water plane however they are triangulated.
    static func ground(_ p:V2,_ edge:Float,_ old:Float)->Float {
        let delta=abs(p-centre)
        let d=max(delta.x-half.x,delta.y-half.y)
        if d<4 {return water-4.6}
        let outer=max(delta.x-apron.x,delta.y-apron.y)
        let surface=mix(water-4.6,deck-0.033,ease(4,8,d))
        let blend=(1-ease(1.2,9.1,outer))*ease(2.6,6.8,edge)
        return mix(old,surface,blend)
    }
    static func install(_ c:Catalog) {
        c.reserve(footprint)
        c.addWall(pool,2.54,water,4)
        func fixture(_ q:V2,_ size:V2,_ h:Float,_ solid:Bool=false) {
            let b=OBB(centre+q,size,inward(q))
            c.addWall(b,h,deck,4,solid:solid)
        }
        for q in lofts {fixture(q,V2(4.35,2.49),4.21,true)}
        for q in rollers {fixture(q,V2(2.58,1.36),1.56)}
        for q in smallPosts {fixture(q,V2(1.02,0.91),0.77)}
        for q in watch {fixture(q,V2(0.42,0.42),6.3)}
        for q in cleats {fixture(q,V2(0.64,0.37),0.72)}
    }
}

extension Canting {
    /// Custom plots around the working dock. An address lives in its own
    /// number range even when a row has to step round an existing house.
    /// This keeps a save's vehicle IDs and all original city plots stable.
    static func streets(_ c:Catalog) {
        let w=c.world
        c.reserve(OBB(hall,V2(33,21)))
        c.reserve(OBB(yard,V2(108,79)))
        c.reserve(OBB(at(70,48.3),V2(39,22)))
        var built=[OBB]()
        let existing=c.tiles.values.flatMap{$0}.filter{here($0.p)}.map(\.body)
        var address=540_000
        func vacant(_ body:OBB)->Bool {
            if c.conflictsWithReservation(body,0.32) {return false}
            if c.driveways.contains(where:{$0.intersects(body)}) {return false}
            if built.contains(where:{$0.penetration(body) > -0.014}) {return false}
            if existing.contains(where:{length_squared(body.p-$0.p)<sq(68) && $0.penetration(body) > -0.62}) {return false}
            let x=body.r*body.half.x,z = -right(body.r)*body.half.y
            for a:Float in [-1,0,1] {for b:Float in [-1,0,1] {
                let p=body.p+x*a+z*b
                if w.edgeDistance(p)<3.14 || !c.clearForFoot(p,0.016) {return false}
            }}
            return true
        }
        func row(_ x:Float,_ z:Float,_ yaw:Float,_ names:[String],_ width:Float=15.6,_ depth:Float=11.6) {
            let mid=V2(x,z),across=right(dir(yaw))
            for (i,name) in names.enumerated() {
                let p=mid+across*((Float(i)-Float(names.count-1)*0.5)*(width+0.058))
                let key=address
                address+=1
                let parcel=OBB(p,V2(width,depth),yaw)
                guard vacant(parcel) else {continue}
                let iron=name.hasPrefix("W ")
                let kind:Feature=iron ? .works:(name.isEmpty ? .office:.city)
                let sign=iron ? String(name.dropFirst(2)):name
                c.lot(kind,p,yaw,V3(width,iron ? 8.17:12.65,depth),sign,
                      special:false,seed:key,keepsSkyline:true)
                built.append(parcel)
            }
        }
        let h="",s="SHOP"
        // Ferry Rd and the two sides of Finnie St. The walls share
        // gables, leaving a lane behind the west side of the parade.
        row(883.5,22970,pi/2,["THE DANCING BELLE",s,h,s],15.2)
        row(918.9,22966,-pi/2,[s,h,s],14.52,10.4)
        row(883.4,23064,pi/2,[h,"THE WEE GEAR",s,s,h])
        row(885.1,23162,pi/2,[h,s,h,s])
        row(919.9,23159,-pi/2,[s,h,"THE RIVETER"])
        row(843,23130,pi,[h,h,s,s],15.4)
        row(970,23132.1,pi,[s,h,h,"THE SECOND SHIFT",s])
        row(815.9,22999.5,pi,[s,h,h,s])
        row(841.8,23034.4,0,[h,s,h,"THE RED DOO"],14.3,11.04)
        row(839,23091.4,pi-0.36,[s,h,h],14.82,11.18)
        row(1058.7,23054,-pi/2,["W FINNIE WIRE","W DUNLOP","W RIVETS","W IRONWORKS"],18.7,11.95)
        row(969,22989,0,["W GLASGOW IRON","W THE CUT","W SCREW WORKS"],20.2,12.71)
        // Platers' Hall and the approach from the boulevard. Leave a
        // real cut between the two groups for the cab on its way home.
        row(968,22844.2,pi,[s,h,s,"THE LAST LAUNCH"],15.36)
        row(923,22808.2,pi,["W ROPE STORE","W FITTERS"],20.25,12.25)
        row(870.2,22825.7,2.48,["W DIESEL"],17.94,12.92)
        row(1034,22835.4,3.75,[h,h],15.38)
        row(1049.73,22763,-pi/2,["W CAULK & CO","W WEIGHTS","W GIRDER YARD","W THE SLIP"],17.81,11.73)
        // Workshops face in towards the cranes. Four red stone stairs
        // look over the dock from the outside of the south road.
        row(993,22676.6,0,[s,h,h,"THE PLATE"],15.02)
        row(886,22676.9,0,["THE FERRY MAN",s,h,h],14.85)
        row(980,22710.62,pi,["W COPPERSMITH","W RIVET SHOP","W BLACKSMITH"],18.65,11.76)
        row(889,22710.51,pi,["W LAUNCH CO","W TALLYS","W LINEN WORKS"],18.14,11.68)
        row(962.4,22638.36,-1.45,[h,s,s],15.21)
        row(918.6,22643.71,1.41,[h,s,"THE GRAVING DOCK"],14.62)
        row(1025,22670,-0.73,[h,h])
        row(806,22782,2.32,["W DENNY","W FITTINGS"],17.92,12.61)
        row(814,22708,0.74,["W DRUMS","W BOILERS"],17.3,10.99)
    }
}

extension Canting {
    /// Setts continue around the sheds and the tram works, where the
    /// street grid leaves triangles of land between the partners' closes.
    @inline(__always) static func yardFloor(_ p:V2)->Bool {
        if p.y<22660 || p.y>23128 || p.x<765 || p.x>1070 {return false}
        let q=p-centre
        if q.y<85 {
            if q.y < -78 {return false}
            let end=abs(q.y)
            let east=min(116,132-max(0,end-36)*0.88)
            let west=min(114,135-max(0,end-16)*0.84)
            return q.x<=east && q.x >= -west
        }
        let t=p-yard
        return t.x >= -66 && t.x < 87 && t.y >= -53 && t.y < 61
    }
}
