import Foundation
import simd

/// A second-hand pitch on the H5. The apron slopes down from the footway
/// to the sales office, with a continuous walking surface at the threshold.
enum ComfortZone {
    static let job=19
    static let dial=10
    static let title="Demonstrator"
    static let start="zonedesk"
    static let centre=V2(5812,8859),level:Float=15.04
    static let pitch=OBB(centre,V2(40,30))
    static let apron=OBB(centre+V2(0,-19.4),V2(8.6,8.8))
    static let office=OBB(centre+V2(0,10.4),V2(10.8,6.5),pi)
    static let desk=OBB(office.p-V2(0,1.08),V2(2.7,0.95),pi)
    static let host=office.p+V2(0.16,0.19)
    static let meet=office.p-V2(0,2.36)
    static let startFeet=office.p-V2(0,6.44)
    static let delivery=centre+V2(-8.53,2.35)
    static let chair=office.p+V2(3.64,1.85)
    static let loanIDs=[9870,9871,9872]
    static let showroom=9860
    static let chairCar=9872
    static let ticket=MultiStorey.at(-3.99,37.12)
    static let book=MultiStorey.at(8.83,27.69)
    static let roofDoor=MultiStorey.at(-30.4,-7.36)
    static let reveal=MultiStorey.at(13.86,17.43)
    static let handover=V2(6066.16,8717.87)

    @inline(__always) static func near(_ p:V2,_ reach:Float=0)->Bool {
        abs(p.y-8854.6)<20+reach && abs(p.x-5812)<20.5+reach
    }
    static func point(_ x:Float,_ z:Float)->V2 {centre+V2(x,z)}
    static func inside(_ p:V2)->Bool {near(p) && office.distanceTo(p)<0.001}
    static func sheltered(_ eye:V3)->Bool {inside(xz(eye)) && eye.y<level+3.06}
    static func blockedCamera(_ p:V3)->Bool {
        guard near(xz(p)) else {return false}
        let q=xz(p)-office.p,h=p.y-level
        guard abs(q.x)<5.57 && abs(q.y)<3.49 else {return false}
        if h>2.69 && h<3.45 {return true}
        if abs(q.x)>5.05 || q.y>2.84 {return h<3.31}
        return q.y < -2.80 && (abs(q.x)>1.093 || h>2.19) && h<3.92
    }
    static func surface(_ p:V2)->Float? {
        guard near(p,0.15) else {return nil}
        if pitch.distanceTo(p)<0.001 {return level}
        if apron.distanceTo(p)<0.001 {return mix(level,15.16,sat((8844-p.y)/8.8))}
        return nil
    }
    static func ground(_ p:V2,_ natural:Float)->Float {
        let d=min(pitch.distanceTo(p),apron.distanceTo(p))
        return mix(level-0.133,natural,ease(0.6,3.14,d))
    }
    static func replaces(_ p:V2,_ kind:Feature)->Bool {
        kind == .city && distance_squared(p,V2(5802.308,8850.354))<0.09
    }

    // Fourteen independent cars. Traffic and previous saves keep all
    // their seeded IDs, even the bus at the end of the original list.
    static let fleet:[Parked]={
        var cars=[Parked]()
        for i in 0..<11 {
            let s:Float=i<6 ? -1:1
            let p=point(s*16.404,-10.94+4.11*Float(i%6))
            cars.append(Parked(id:9880+i,p:p,yaw:angle(-s*(pi/2+0.194)),model:.hatch,color:0xbac9c6))
        }
        cars.append(Parked(id:loanIDs[0],p:point(-8.53,-5.27),yaw:pi,model:.rally,color:0xf4efe2))
        cars.append(Parked(id:loanIDs[1],p:point(8.53,-5.27),yaw:pi,model:.classic,color:0x804b39))
        cars.append(Parked(id:loanIDs[2],p:point(8.53,2.35),yaw:pi,model:.hatch,color:0x20aba4))
        return cars
    }()

    static func install(_ c:Catalog) {
        c.reserve(pitch);c.reserve(apron)
        func wall(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float,_ solid:Bool=false) {
            c.addWall(OBB(point(x,z),V2(w,d)),h,level,4,solid:solid)
        }
        wall(0,13.535,10.8,0.23,3.47,true)
        for sign:Float in [-1,1] {
            wall(sign*5.303,10.4,0.203,6.51,3.32,true)
            wall(sign*3.375,7.221,4.05,0.185,3.32,true)
            wall(sign*4.581,-14.52,0.217,0.217,4.41)
            wall(sign*19.764,0,0.238,29.62,0.96)
            wall(sign*12.15,-14.814,15.37,0.214,0.66)
        }
        wall(0,14.746,39.68,0.228,1.619)
        // Invisible to feet, present for vehicles wider than the doorway.
        c.addWall(OBB(point(0,7.207),V2(2.73,0.211)),2.42,level,3)
        c.addWall(desk,0.82,level,4)
        c.addWall(OBB(chair,V2(0.914,0.91)),1.093,level,4)
        c.landmarks.append(Landmark(name:"Comfort Zone",p:office.p,level:2))
    }
}

extension ComfortZone {
    typealias Car=CairnSix.Demonstrator
    static let mid="mk-middle",top="mk-roof",stage="mk-book",north="mk-gate",east="mk-lorry"
    static let coast="mk-marina",home="mk-pitch",offer="mk-collector",lost="mk-cairn"
    static let borrow="mk-loaner",approach="mk-meridian"
    static let quick=loanIDs[0],estate=loanIDs[1]
    static let collector=MultiStorey.at(8,52)
    static let readyCars:[Parked]={
        MultiStorey.showroomBays.enumerated().map { i,name in
            let slot=MultiStorey.sockets.first{$0.name==name}!
            return Parked(id:i==0 ? Car.floor.rawValue:Car.rooftop.rawValue,
                          p:slot.pose.p,yaw:slot.yaw,model:.cairn,color:i==0 ? 0x20608a:CairnSix.factoryColour,
                          storey:slot.pose.support)
        }
    }()
    static func jobSites(_ c:Catalog) {
        c.mark(start,.job,title,meet,pi,job)
        func board(_ key:String,_ words:String,_ p:V2,_ yaw:Float=0) {
            c.mark(key,.board,words,p,yaw,job)
        }
        board(borrow,"Comfort’s loan car",fleet[11].p,pi)
        board(approach,"Meridian   /   Car Park 4",MultiStorey.at(1.9,39.8),pi)
        board(stage,"Reg’s booth   /   Ground",book,pi/2)
        board(mid,"Blue Cairn   /   Level 1",readyCars[0].p)
        board(top,"Blue Cairn   /   Roof",readyCars[1].p)
        board(north,"H6   /   Ticket barrier",ticket)
        board(east,"V8   /   Recovery truck",MultiStorey.at(43.35,0),pi/2)
        board(home,"Comfort   /   Showroom",delivery,pi)
        board(coast,"Reg   /   Marina Basin",handover,LongStay.yaw)
        board(offer,"Imogen   /   Bid",collector)
        board(lost,"Back to the car",readyCars[1].p)
    }
    static func atDesk(_ p:V2)->Bool {
        inside(p) && p.y<desk.p.y-0.51 && distance_squared(meet,p)<sq(1.39)
    }
}
