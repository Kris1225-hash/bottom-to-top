import Foundation
import simd

/// Penryn's downhill auction. Dimensions and poses are shared by the
/// walkable shell, the clock, twelve sets of hands, and the mission.
enum SaleRoom {
    static let level=FishQuay.level
    static let openingStock=Gently(correct:4)
    static let entrance=FishQuay.publicDoor
    static let threshold=V2(428.9,1006.36)
    static let bath=V2(428.9,1001.96)
    static let table=V2(426.62,1001.90)
    static let checkIn=V2(427.70,1001.82)
    static let nance=V2(438.75,978.59)
    static let rear=V2(432.90,982.50)
    static let cake=V2(423.68,977.52)
    static let cakeStand=V2(423.75,976.23)
    static let side=V2(431.5,997.82)
    static let yard=V2(449.98,979.05)
    static let charger=V2(436.2,1003.75)
    static let bid=V2(420.82,986.35)
    static let seatSpacing:Float=1.30
    static let podium=V2(409.20,993.50)
    static let hood=V2(409.72,997.92)
    static let speaker=V2(410.56,997.79)
    static let railX:Float=420.44
    static let handsOff=V2(419.04,998.48)
    static let board=V2(425.62,1004.20)
    static let poster=V2(425.62,1003.42)
    static let booth=V2(401.02,1009.24)
    static let front=V2(431.41,1008.5)
    static func seat(_ number:Int)->V2 {bid+V2(0,Float(number-1)*seatSpacing)}
    static func inside(_ p:V2)->Bool {p.x>407.5 && p.x<454.5 && p.y>982.5 && p.y<1004.5}

    struct Panel {
        let box:OBB
        let height:Float
        let end:Bool
        let inside:Bool
        init(_ x0:Float,_ z0:Float,_ x1:Float,_ z1:Float,_ tall:Float=4.94,
             _ width:Float=0.28,_ split:Bool=false) {
            end=x0==x1;inside=split
            box=OBB(V2((x0+x1)*0.5,(z0+z1)*0.5),V2(abs(x1-x0)+width,abs(z1-z0)+width))
            height=tall
        }
    }
    static let panels:[Panel]=[
        Panel(407.50,982.5,407.50,1004.5),                            // stone gable
        Panel(407.50,1004.5,427.25,1004.5), Panel(430.55,1004.5,454.50,1004.5),
        Panel(454.50,982.5,454.50,995.65), Panel(454.50,1000.95,454.50,1004.5),
        Panel(407.50,982.5,431.75,982.5), Panel(434.05,982.5,446.86,982.5),
        Panel(453.14,982.5,454.50,982.5),
        Panel(431.50,982.5,431.50,996.40,4.64,0.16,true),
        Panel(431.50,999.24,431.50,1004.5,4.64,0.16,true)
    ]
    static let furniture:[(OBB,Float)]=[
        // The rail overhangs a recessed kickboard. Toes fit beneath it.
        (OBB(V2(railX-0.104,993.5),V2(0.084,15.73)),1.10),
        (OBB(podium,V2(1.7,3.82)),4.60),
        (OBB(hood,V2(2.55,3.55)),3.45),
        (OBB(table,V2(0.72,2.16)),0.95),
        (OBB(V2(430.87,1001.95),V2(0.44,1.90)),0.47),
        (OBB(cake,V2(2.82,0.86)),0.91),
        (OBB(charger,V2(2.07,0.94)),1.45)
    ]
    static func install(_ c:Catalog) {
        for panel in panels {c.addWall(panel.box,panel.height,level,0,solid:true)}
        for (body,h) in furniture {c.addWall(body,h,level,0,solid:h>1.9)}
    }

    // The public is on the bottom tier with the bidders. Three raised
    // concrete spectators' terraces run along the back of the room.
    static func floor(_ p:V2)->Float {
        guard p.x>421.95 && p.x<425.70 && p.y>985.43 && p.y<1001.52 else {return level}
        let t=min(p.x-421.95,425.70-p.x,p.y-985.43,1001.52-p.y)
        return level+(t<0.47 ? 0.145:t<0.94 ? 0.29:0.435)
    }
}

// All landing positions are metres in the road world. The day ticket,
// payphone, main journey, atlas and in-car GPS use the same sites.
extension SaleRoom {
    static let job=20
    static let jobName="Lot 47"
    static let start="pq64",door="pq-door",slip="pq-slip",rail="pq-nine"
    static let charge="pq-gently",shutter="pq-rear",bus="pq-bus",turn="pq-coast"
    static let blue="pq-blue",stop="pq-coach",camp="pq-saw",post="pq-keys"
    static let nine=seat(9)
    static let vanID=49047
    static let tail=V2(456.2,998.3)
    static let buyer=V2(421.625,nine.y)
    static let step=V2(435.15,1001.85)
    static func jobs(_ c:Catalog) {
        c.mark(start,.job,jobName,FishQuay.phoneStand,pi/2,job)
        func spot(_ id:String,_ name:String,_ p:V2) {c.mark(id,.board,name,p,0,job)}
        spot(door,"Nance   /   Front door",bath)
        spot(slip,"Cold store   /   Quay",nance)
        spot(rail,"Button nine",buyer)
        spot(charge,"Gently   /   Lift truck",step)
        spot(shutter,"Bay two",tail)
        if let h=c.harbourStop {
            spot(bus,"Harbour Parade",h.van.p)
            spot(blue,"The blue door",h.bellPress.p)
            spot(stop,"Truro   /   Coach",h.board.p)
        }
        if let half=c.halfBoard {
            spot(camp,"Half Board   /   Gate",half.vanBay.p)
            spot(post,"Sawn in Two   /   Reception",half.entryphoneUse.p)
        }
        spot(turn,"Penryn   /   The clock",FishQuay.publicApproach)
    }
}
