import Foundation
import simd

/// The old ticket window looks downriver. The front of the building is +Z
/// in the artist's file, south in the world. Inside and outside stream in
/// the same tile set. The audience, the four musicians and the moving parts
/// of the console use this frame too.
enum Platers {
    static let centre=Canting.hall
    static let level:Float=11.45
    static let yaw:Float=pi
    static let job=18, title="Box office"
    static let start="hall",front="hall/bell",arch="hall/arch",cab="hall/cab",out="hall/gate"
    static let turn="hall/turn",bay="hall/bay",seat="hall/seat",door="hall/door",desk="hall/take",window="hall/window"
    static let cabID=9793,truckID=9794,loanID=9795
    static let parked=V2(1001,22804.5)
    static let loan=at(22.21,3.1)
    static let senga=at(4.26,9.92),meet=at(4.53,11.34)
    static let stageZ:Float = -5.46, panel:Float=3.50
    static let mix=at(0,panel+1.12)
    static let deskBox=OBB(at(0,panel),V2(2.31,1.18))
    static let gateLine=at(0,10.28)
    static let tape=OBB(parked,V2(13.8,10.24))
    static let apron=OBB(centre,V2(31.6,19.8))
    static let floor=OBB(centre,V2(29.6,17.0))
    static func at(_ x:Float,_ z:Float)->V2 {centre-V2(x,z)}
    static func local(_ p:V2)->V2 {centre-p}
    static func xyz(_ x:Float,_ y:Float,_ z:Float)->V3 {v3(at(x,z),level+y)}
    static func inside(_ p:V2)->Bool {
        let q=abs(centre-p)
        return q.x < 14.69 && q.y < 8.51
    }
    static func sheltered(_ p:V3)->Bool {
        p.y<level+6.22 && inside(xz(p))
    }
    static func blockedCamera(_ p:V3)->Bool {
        let q=local(xz(p)),h=p.y-level
        if abs(q.x)>15.18 || abs(q.y)>8.91 {return false}
        if h>5.86 || h<0.148 || abs(q.x)>14.15 || q.y < -7.96 {return true}
        if q.y>7.96 && (abs(q.x)>1.87 || h>2.98) {return true}
        if abs(q.x)<7.3 && q.y < -2.62 && (h<1.12 || abs(q.x)>5.79 || q.y < -7.1) {return true}
        return h<1.41 && abs(q.x)<1.29 && abs(q.y-panel)<0.709
    }
    static func rearDoor(_ p:V2,_ yaw:Float)->V2 {
        let f=dir(yaw)
        return p-right(f)*1.58-f*0.815
    }
    static func install(_ c:Catalog) {
        c.gradeFootprint(apron,level-0.066,verge:5.3)
        c.reserve(apron)
        c.reserve(tape)
        func wall(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float=8.32) {
            c.addWall(OBB(at(x,z),V2(w,d)),h,level,4,solid:h>5)
        }
        wall(0,-8.34,29.65,0.48)
        for a:Float in [-1,1] {
            wall(14.684*a,0,0.55,16.64)
            wall(8.45*a,8.324,12.75,0.46)
            wall(7.86*a,-3.38,1.16,0.968,2.74)
            // Either side of the open doorway there is a protective post.
            // Leave room for a pram but keep motor vehicles off the floor.
            wall(1.63*a,9.035,0.23,0.23,1.08)
        }
        wall(0,9.035,0.23,0.23,1.08)
        wall(0,stageZ,14.08,5.18,5.9)
        c.addWall(deskBox,1.17,level,4)
        c.mark(start,.job,title,meet,pi,job)
        func place(_ id:String,_ title:String,_ p:V2,_ angle:Float=0) {
            c.mark(id,.board,title,p,angle,job)
        }
        place(front,"Mrs Rafferty  /  Buzzer",TramWorks.buzzer,pi)
        place(arch,"Rail arch  /  Lift bolt",TramWorks.bolt)
        place(cab,"Tickets  /  Red cab",TramWorks.axle,pi)
        place(out,"Front gate  /  Shunt",TramWorks.at(0,-35),pi)
        place(turn,"Slip road  /  Turntable",TramWorks.at(49,0),pi/2)
        place(bay,"Platers’ Hall  /  Yellow tape",parked,pi)
        place(seat,"Lift the back seat",parked)
        place(door,"Platers’ Hall  /  In the front",at(0.813,10.249),pi)
        place(desk,"Take the desk",mix,pi)
        place(window,"Mrs Rafferty’s window",at(4.86,11),pi)
    }
}

/// The two walking entrances and two motor exits all have a real width.
/// Collision and brickwork share this list so a new wall or railway pier
/// cannot leave an invisible barrier. Coordinates are metres east and north
/// of the turntable. The blue van sits on a transverse wagon mover.
enum TramWorks {
    static let axle=Canting.yard
    static let deck:Float=14.84
    static let yard=OBB(axle,V2(92,64))
    static let buzzer=at(-17.94,-32.922),bolt=at(21.824,32.88)
    static let van=at(0,-8.52),open:Float=6.42
    static let bellX:Float = -19.2,backX:Float=21
    static let track:Float=4.98
    static let north=OBB(at(backX,31.73),V2(2.98,0.254))
    static let south=OBB(at(bellX,-31.73),V2(2.98,0.254))
    static let side=OBB(at(45.66,0),V2(0.25,4.24))
    static let roll=OBB(at(0,-31.67),V2(5.82,0.253))
    static let disc:Float=4.58
    static func at(_ x:Float,_ z:Float)->V2 {axle+V2(x,z)}
    static func xyz(_ x:Float,_ y:Float,_ z:Float)->V3 {v3(at(x,z),deck+y)}
    static func near(_ p:V2,_ margin:Float=0)->Bool {
        let q=abs(p-axle)
        return q.x<46+margin && q.y<32+margin
    }
    static func ground(_ p:V2,_ edge:Float,_ old:Float)->Float {
        let q=abs(p-axle)
        let m=max(q.x-45.9,q.y-31.89)
        let f=(1-ease(2.68,10.65,m))*ease(1.7,6.12,edge)
        return mix(old,deck-0.055,f)
    }
    enum Kind {case brick,coping,rail,post,office,works,shed,steps,buffer,tower}
    struct Piece {
        let box:OBB,height:Float,kind:Kind
        let angle:Float
        init(_ kind:Kind,_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float,_ angle:Float=0) {
            self.kind=kind;box=OBB(at(x,z),V2(w,d),angle)
            height=h;self.angle=angle
        }
    }
    static let masonry:[Piece]={
        var list=[Piece]()
        func w(_ a:Float,_ b:Float,_ z:Float,_ kind:Kind = .brick,_ h:Float=3.12,_ d:Float=0.51) {
            list.append(Piece(kind,(a+b)/2,z,b-a,d,h,z<0 ? pi:0))
        }
        func end(_ x:Float,_ a:Float,_ b:Float,_ kind:Kind = .brick,_ h:Float=3.12,_ d:Float=0.51) {
            list.append(Piece(kind,x,(a+b)/2,b-a,d,h,x<0 ? -pi/2:pi/2))
        }
        w(-45.95,bellX-1.5,-31.73)
        w(bellX+1.5,-2.91,-31.73)
        w(2.91,45.95,-31.73)
        end(-45.73,-31.48,31.48)
        end(45.73,-31.48,-2.13)
        end(45.73,2.13,31.48)
        w(-45.95,backX-1.5,31.72,.rail,6.48,1.14)
        w(backX+1.5,45.95,31.72,.rail,6.48,1.14)
        for a:Float in [-1,1] {
            list.append(Piece(.post,3.22*a,-31.72,0.62,0.86,4.28))
            list.append(Piece(.post,bellX+1.81*a,-31.72,0.59,0.84,3.81))
            list.append(Piece(.post,backX+1.85*a,31.72,0.69,1.68,6.64))
            list.append(Piece(.post,45.72,a*2.43,0.59,0.88,4.22,pi/2))
        }
        // A foot wicket is narrower than a car. Bollards remain when open.
        for p in [V2(bellX,-31.24),V2(backX,31.06)] {
            list.append(Piece(.buffer,p.x,p.y,0.21,0.21,1.08))
        }
        // There are two routes on foot via the booking office and paint
        // shed, then an old pair of buffers behind the car. Flat, rounded
        // noses on the railings guide the front corners into the wheelways.
        list.append(Piece(.office,-10.84,-22,12.68,9.8,5.28,pi))
        list.append(Piece(.works,-34.2,-11.13,16.2,29.88,8.8,0))
        list.append(Piece(.tower,-39.8,21.2,5.3,5.3,16.92))
        list.append(Piece(.shed,-16.38,18.8,28.8,13.92,7.61,pi))
        list.append(Piece(.works,9.61,20.02,15.3,17.47,8.3,pi))
        list.append(Piece(.shed,34.78,19.02,16.99,17.15,7.62,pi))
        list.append(Piece(.works,24.84,-19,34.91,17.34,8.1))
        list.append(Piece(.steps,22.88,13.83,3.42,1.62,1.61,pi/2))
        // Fences along the slip road stop a car jumping the machinery.
        w(4.24,44.88,2.365,.coping,1.27,0.46)
        w(4.24,44.88,-2.365,.coping,1.27,0.46)
        end(-3.34,-29.02,-5.22,.coping,1.17,0.49)
        end(3.34,-29.02,-10.11,.coping,1.17,0.49)
        end(3.34,-6.91,-5.22,.coping,1.17,0.49)
        w(-4.28,3.68,5.11,.coping,1.28,0.53)
        end(-5.06,-3.95,4.94,.coping,1.32,0.49)
        return list
    }()
    static func install(_ c:Catalog) {
        c.reserve(yard)
        for piece in masonry {
            c.addWall(piece.box,piece.height,deck,4,solid:piece.height>2)
        }
    }
}
