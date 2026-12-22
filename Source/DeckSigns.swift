import Foundation
import simd

extension Mesh {
    /// Meridian's signage is one world-space batch for the landmark tile.
    func deckSigns(_ lod:Int) {
        let saved=t
        defer {t=saved}
        MeridianPaint(mesh:self,lod:lod).draw()
    }
}

private enum MeridianSpec {
    static let ivory=0xf4eee0
    static let tar=0x17303d
    static let yellow=0xe9bb53
    static let levels=[0x54896e,0xd9824e,0x74b1cf]

    // These are face normals, pointing toward the driver, rather than the
    // direction of travel. East and north have the same meaning as in the solver.
    enum Face {
        case north,east,south,west
        var bearing:V2 {
            switch self {
            case .north:return V2(0,1)
            case .east:return V2(1,0)
            case .south:return V2(0,-1)
            case .west:return V2(-1,0)
            }
        }
    }

    enum Turn {
        case ahead,left,right
        var direction:V2 {
            switch self {
            case .ahead:return V2(0,1)
            case .left:return V2(-1,0)
            case .right:return V2(1,0)
            }
        }
    }

    struct Blade {
        let floor:Int
        let point:V2
        let height:Float
        let face:Face
        let words:String
        let turn:Turn
        let width:Float
        let second:String?
        let ceiling:Bool

        init(_ floor:Int,_ x:Float,_ z:Float,_ face:Face,_ words:String,_ turn:Turn,
             width:Float=3.84,second:String?=nil,ceiling:Bool=false,height:Float?=nil) {
            self.floor=floor;point=V2(x,z);self.face=face;self.words=words;self.turn=turn
            self.width=width;self.second=second;self.ceiling=ceiling
            self.height=height ?? (floor==2 ? 0.82:ceiling ? 2.877:2.655)
        }

        var size:V2 {
            V2(width,floor==2 ? 0.61:ceiling ? 0.386:0.414)
        }
        var frame:MeridianFace {
            MeridianFace(point,height:MultiStorey.level(floor)+height,looking:face.bearing)
        }
    }

    // Painted capitals use the same 4-by-8 stroke grid as the street's
    // BUS STOP legend. Tens measure across the lane, units in the direction
    // of reading. These are independently drawn marks for the car park.
    static let stencil:[Character:[[Int]]]=[
        "A":[[0,8,38,47,40],[4,44]],
        "C":[[47,38,18,7,1,10,30,41]],
        "D":[[0,8,28,47,41,20,0]],
        "E":[[48,8,0,40],[4,34]],
        "F":[[0,8,48],[4,34]],
        "G":[[47,38,18,7,1,10,30,41,44,24]],
        "H":[[0,8],[40,48],[4,44]],
        "I":[[8,48],[28,20],[0,40]],
        "N":[[0,8,40,48]],
        "O":[[1,7,18,38,47,41,30,10,1]],
        "P":[[0,8,38,47,45,34,4]],
        "R":[[0,8,38,47,45,34,4],[24,40]],
        "S":[[47,38,18,7,5,14,34,43,41,30,10,1]],
        "T":[[8,48],[28,20]],
        "U":[[8,1,10,30,41,48]],
        "V":[[8,20,48]],
        "W":[[8,0,24,40,48]],
        "X":[[8,40],[0,48]],
        "Y":[[8,24,48],[24,20]],
        "1":[[6,28,20],[10,30]],
        "2":[[7,18,38,47,46,35,12,1,0,40]],
        "3":[[7,18,38,47,45,34,14],[34,43,41,30,10,1]],
        "4":[[27,3,43],[37,30]],
        "5":[[48,8,5,35,44,41,30,10,1]],
        "6":[[47,38,18,7,1,10,30,41,43,34,14,3]],
        "7":[[8,48,20]],
        "8":[[5,7,18,38,47,45,34,14,5],[14,3,1,10,30,41,43,34]]
    ]

    // Ground: approach boards precede the first turn. Paired boards at the
    // ends of each loop address the arrival and departure lanes separately.
    // Blades over each portal occupy opposite halves so the outgoing sign
    // cannot mask the incoming one when seen through the lintel.
    static let blades:[Blade]=[
        Blade(0,16.81,-1.82,.east,"LEVEL 1",.left,width:3.03,ceiling:true),
        Blade(0,1.82,30.44,.north,"LEVEL 1",.right,width:3.03,ceiling:true),
        Blade(0,8.08,-32.766,.north,"UP TO 1",.left),
        Blade(0,23.07,-32.766,.north,"V8 EXIT",.right),
        Blade(0,-32.266,26.20,.east,"UP TO 1",.left),
        Blade(0,-23.06,32.766,.south,"H6 EXIT",.right),
        Blade(0,31.62,1.82,.west,"V8 EXIT",.ahead,width:3.03,ceiling:true),
        Blade(0,-1.82,32.13,.south,"H6 EXIT",.ahead,width:3.03,ceiling:true),

        // Level 1: the north cross-aisle goes to the west UP ramp. The south
        // cross-aisle goes to the east UP ramp. Their inverse paths go down.
        Blade(1,23.05,32.766,.south,"UP TO ROOF",.left,width:4.78),
        Blade(1,-23.05,-32.766,.north,"UP TO ROOF",.left,width:4.78),
        Blade(1,-32.266,29.50,.east,"UP TO ROOF",.left,width:4.78),
        Blade(1,32.266,-29.50,.west,"UP TO ROOF",.left,width:4.78),
        Blade(1,-23.05,32.766,.south,"V8 EXIT",.right),
        Blade(1,23.05,-32.766,.north,"H6 EXIT",.right),
        Blade(1,23.06,7.46,.north,"V8 EXIT",.ahead,second:"DOWN TO G",ceiling:true),
        Blade(1,-23.06,-7.46,.south,"H6 EXIT",.ahead,second:"DOWN TO G",ceiling:true),

        // Roof signals are low-backed. The two short return plaques screw into
        // the outside ends of the ramp rails, clear of their running width.
        Blade(2,23.05,32.766,.south,"V8 EXIT",.left,second:"VIA WEST RAMP"),
        Blade(2,-23.05,-32.766,.north,"H6 EXIT",.left,second:"VIA EAST RAMP"),
        Blade(2,29.46,-0.075,.north,"H6 EXIT",.ahead,width:1.91,second:"DOWN"),
        Blade(2,-29.46,0.075,.south,"V8 EXIT",.ahead,width:1.91,second:"DOWN")
    ]
}

/// Board coordinates are the viewer's right and up. The font's up and the
/// direction tested by the label renderer come from the same frame as the arrow.
private struct MeridianFace {
    let p,n,x,y:V3

    init(_ local:V2,height:Float,looking:V2) {
        p=v3(MultiStorey.centre+local,height)
        n=v3(looking)
        y=up
        x=cross(n,y)
    }

    func point(_ q:V2,_ offset:Float)->V3 {p+x*q.x+y*q.y+n*offset}
}

/// Use local x/z for clipping so small paint shapes are not rounded away at
/// the world offset. Ramp transition pieces and the landing holes are explicit.
private struct MeridianSurface {
    struct Piece {
        let lo,hi:V2
        let y:Float
        let gradient:V2

        init(_ slab:MultiStorey.Slab) {
            lo=slab.rect.lo-MultiStorey.centre
            hi=slab.rect.hi-MultiStorey.centre
            y=slab.y
            gradient=slab.gradient
        }

        func height(_ p:V2)->Float {y+dot(p-lo,gradient)}
    }
    static let pieces=Dictionary(grouping:MultiStorey.slabs,by:\.support)
        .mapValues{$0.map(Piece.init)}
    static let lift:Float=0.010

    private static func clip(_ points:[V2],_ axis:Int,_ edge:Float,_ side:Float)->[V2] {
        guard var a=points.last else {return []}
        var next=[V2]()
        var da=(a[axis]-edge)*side
        for b in points {
            let db=(b[axis]-edge)*side
            if (da<0) != (db<0) {next.append(lerp(a,b,da/(da-db)))}
            if db>=0 {next.append(b)}
            a=b;da=db
        }
        return next
    }

    static func polygon(_ mesh:Mesh,_ contour:[V2],on support:MultiStorey.Support,
                        tint:Int,lift extra:Float=0,material:Paint = .mark) {
        guard let first=contour.first,let slabs=pieces[support] else {return}
        var low=first,high=first
        for p in contour.dropFirst() {low=simd_min(low,p);high=simd_max(high,p)}
        for slab in slabs where all(high .>= slab.lo) && all(low .<= slab.hi) {
            var points=contour
            if low.x<slab.lo.x {points=clip(points,0,slab.lo.x,1)}
            if high.x>slab.hi.x {points=clip(points,0,slab.hi.x,-1)}
            if low.y<slab.lo.y {points=clip(points,1,slab.lo.y,1)}
            if high.y>slab.hi.y {points=clip(points,1,slab.hi.y,-1)}
            guard points.count>=3 else {continue}
            func point(_ q:V2)->V3 {
                v3(q+MultiStorey.centre,slab.height(q)+lift+extra)
            }
            let a=point(points[0])
            let normal=unit(V3(-slab.gradient.x,1,-slab.gradient.y))
            for j in 1..<(points.count-1) {
                let b=point(points[j]),c=point(points[j+1])
                let area=cross(b-a,c-a).y
                if area>1e-6 {mesh.tri(a,b,c,rgb(tint),material,normal:normal)}
                if area < -1e-6 {mesh.tri(a,c,b,rgb(tint),material,normal:normal)}
            }
        }
    }
}

private struct MeridianPaint {
    typealias Spec=MeridianSpec
    typealias Support=MultiStorey.Support
    let mesh:Mesh
    let lod:Int

    private func panel(_ face:MeridianFace,_ centre:V2,_ size:V2,_ tint:Int,
                       depth:Float=0,material:Paint = .sign) {
        let r=size*0.5
        let a=face.point(centre-r,depth),b=face.point(centre+V2(-r.x,r.y),depth)
        let c=face.point(centre+r,depth),d=face.point(centre+V2(r.x,-r.y),depth)
        mesh.quad(a,b,c,d,rgb(tint),material,normal:face.n)
    }

    private func board(_ face:MeridianFace,_ size:V2,_ tint:Int=Spec.tar,thickness:Float=0.055) {
        mesh.block(face.p-face.n*thickness*0.5,-face.x*size.x*0.5,face.y*size.y*0.5,
                   face.n*thickness*0.5,rgb(tint),.sign)
    }

    private func text(_ face:MeridianFace,_ content:String,_ p:V2,_ size:V2,
                      _ tint:Int=Spec.ivory,depth:Float=0.017) {
        mesh.t=Basis(p:face.p,x:-face.x,y:face.y,z:face.n)
        mesh.label(content,V3(-p.x,p.y,depth),size,tint,0,highway:true)
    }

    // One arrow shape for boards and on-grade stencils. Tip and tail extend
    // along direction in the viewer or driver's frame; negative local x is left.
    private func pointer(_ centre:V2,_ direction:V2,_ height:Float,_ width:Float,
                         _ emit:([V2])->Void) {
        let x=right(direction)
        let tail=centre-direction*height*0.5,neck=centre+direction*height*0.005
        let tip=centre+direction*height*0.5,s=x*width*0.186,w=x*width*0.5
        emit([tail-s,neck-s,neck+s,tail+s])
        emit([neck-w,tip,neck+w])
    }

    private func symbol(_ face:MeridianFace,_ centre:V2,_ turn:Spec.Turn,_ size:Float,
                        _ tint:Int=Spec.ivory) {
        pointer(centre,turn.direction,size,size*0.75) { poly in
            let points=poly.map{face.point($0,0.012)}
            if points.count==3 {
                mesh.tri(points[0],points[1],points[2],rgb(tint),.reflectiveInk,normal:face.n)
            } else {
                mesh.quad(points[0],points[1],points[2],points[3],rgb(tint),.reflectiveInk,normal:face.n)
            }
        }
    }

    private func fasteners(_ face:MeridianFace,_ size:V2) {
        guard lod==0 else {return}
        for x:Float in [-1,1] {for y:Float in [-1,1] {
            let p=V2(x*(size.x*0.5-0.047),y*(size.y*0.5-0.045))
            panel(face,p,V2(repeating:0.027),0x837e68,depth:0.006,material:.metal)
        }}
    }

    private func portal(_ kind:MultiStorey.Portal) {
        let east=kind == .east
        // Fixed brackets carry the fascia in front of the pilaster returns.
        let p=east ? V2(32.98,0):V2(0,33.48)
        let facing:Spec.Face=east ? .east:.north
        let datum=MultiStorey.datum
        let code=east ? "V8":"H6"
        let fascia=MeridianFace(p,height:datum+3.654,looking:facing.bearing)
        let size=V2(9.52,0.83)
        board(fascia,size,thickness:0.087)
        panel(fascia,V2(0,-0.353),V2(9.36,0.038),Spec.levels[0],depth:0.004)
        panel(fascia,V2(-4.06,0.018),V2(0.75,0.645),0x3d7997,depth:0.005)
        panel(fascia,V2(4.06,0.018),V2(0.75,0.645),Spec.yellow,depth:0.005)
        text(fascia,"P",V2(-4.06,0.026),V2(0.58,0.528))
        text(fascia,code,V2(4.06,0.028),V2(0.66,0.347),Spec.tar)
        text(fascia,"CAR PARK 4",V2(0,0.080),V2(6.62,0.480))
        text(fascia,"M E R I D I A N",V2(0,-0.233),V2(6.40,0.170))
        fasteners(fascia,size)

        let lintel=east ? V2(32.609,0):V2(0,33.109)
        let bar=MeridianFace(lintel,height:datum+2.785,looking:facing.bearing)
        let limit=V2(8.92,0.168)
        panel(bar,.zero,limit,Spec.tar)
        text(bar,"2.55 m MAX",.zero,V2(2.31,0.148),Spec.yellow)
        text(bar,"IN",V2(-2.30,0),V2(1.13,0.142))
        text(bar,"OUT",V2(2.22,0),V2(1.35,0.142))
        if lod<2 {
            for side:Float in [-1,1] {
                panel(bar,V2(side*3.86,0),V2(1.04,0.166),0x605130,depth:0.003)
                for j in 0..<5 {
                    let x=side*3.86-0.43+Float(j)*0.173
                    let low=V2(x-side*0.06,-0.083),high=V2(x+side*0.06,0.083)
                    mesh.quad(bar.point(low,0.004),bar.point(high,0.004),
                              bar.point(high+V2(0.09,0),0.004),bar.point(low+V2(0.09,0),0.004),
                              rgb(Spec.yellow),.reflectiveInk,normal:bar.n)
                }
            }
        }
    }

    private func blade(_ b:Spec.Blade) {
        let face=b.frame,size=b.size
        if b.ceiling {
            board(face,size)
            // The blades are boxed flat under the ceiling. Both stays are
            // above the sign's bottom, so they cannot tighten headroom.
            if lod==0 {
                for x:Float in [-1,1] {
                    let p=face.point(V2(x*(size.x*0.5-0.20),0.214),-0.027)
                    mesh.block(p,face.x*0.024,up*0.059,face.n*0.019,rgb(0x584f3d),.metal,base:false)
                }
            }
        } else if b.floor==2 && abs(b.point.y)<1 {
            board(face,size,Spec.tar,thickness:0.045)
            if lod==0 {
                let side:Float=b.point.x>0 ? -1:1
                let z=b.point.y+(b.point.x>0 ? -0.12:0.12)
                let end=v3(MultiStorey.at(b.point.x+side*1.08,z),face.p.y-0.12)
                mesh.segment(face.p-face.x*0.34-face.n*0.038-up*0.12,end,
                             0.052,rgb(0x485451),.metal)
            }
        } else if lod==0 {
            board(face,size,Spec.tar,thickness:0.079)
        } else {
            panel(face,.zero,size,Spec.tar)
        }
        panel(face,V2(0,-size.y*0.5+0.024),V2(size.x-0.053,0.043),
              Spec.levels[b.floor],depth:0.006)
        // The two sign types differ by position and by words. A colour blind
        // driver can still distinguish the named exits from the UP signs.
        let arrowSide:Float=b.turn == .right ? 1:-1
        let arrowAt=V2(arrowSide*(size.x*0.5-size.y*(b.floor==2 ? 0.53:0.69)),0.019)
        let width=size.x-size.y*1.45
        symbol(face,arrowAt,b.turn,size.y*(b.floor==2 ? 0.64:0.73),
               b.words.contains("EXIT") ? Spec.ivory:Spec.yellow)
        let centre = -arrowSide*size.y*0.47
        if let secondary=b.second,lod==0 {
            text(face,b.words,V2(centre,size.y*0.13),V2(width,size.y*0.52))
            text(face,secondary,V2(centre,-size.y*0.218),V2(width,size.y*0.226),Spec.levels[b.floor])
        } else {
            text(face,b.words,V2(centre,0.017),V2(width,size.y*0.67))
        }
        fasteners(face,size)
    }

    private func levels() {
        // The narrow bevels return the stripe on all four faces. The level
        // number can be read from either cross-aisle and from the carriageway.
        for floor in 0...1 {
            let base=MultiStorey.level(floor),color=Spec.levels[floor]
            for x:Float in [-16.2,16.2] {for z:Float in [-13.8,13.8] {
                let position=V2(x,z)
                for f:Spec.Face in [.east,.north,.west,.south] where lod==0 || f.bearing.x != 0 {
                    let face=MeridianFace(position+f.bearing*0.305,height:base+1.77,looking:f.bearing)
                    panel(face,.zero,V2(0.613,0.458),color)
                    panel(face,V2(0,-0.186),V2(0.614,0.027),Spec.tar,depth:0.002)
                    text(face,floor==0 ? "G":"1",V2(0,0.015),V2(0.435,0.306),Spec.tar)
                    if lod==0 {
                        let mark=x<0 ? "W":"E"
                        text(face,mark,V2(0.225,0.156),V2(0.090,0.090),Spec.tar)
                    }
                }
            }}
        }
        let y=MultiStorey.level(2)+0.362
        for f:Spec.Face in [.north,.south,.east,.west] {
            let zFace=f.bearing.x==0
            let centre=f.bearing*(zFace ? -32.776:-32.276)
            let face=MeridianFace(centre,height:y,looking:f.bearing)
            panel(face,.zero,V2(zFace ? 64.47:65.43,0.195),Spec.levels[2])
            if lod==0 {
                panel(face,V2(0,0.116),V2(zFace ? 64.47:65.43,0.025),0xa0c5d0)
            }
        }
    }

    private func plaque(_ face:MeridianFace,_ words:String,_ width:Float,
                        _ turn:Spec.Turn?=nil,second:String?=nil,trim:Int=Spec.levels[0]) {
        let size=V2(width,second==nil ? 0.36:0.58)
        board(face,size,thickness:0.031)
        let centre:Float=turn == .left ? 0.21:turn == .right ? -0.21:0
        text(face,words,V2(centre,second==nil ? 0.023:0.133),
             V2(width-(turn==nil ? 0.22:0.73),second==nil ? 0.244:0.248))
        if let line=second {
            text(face,line,V2(0,-0.163),V2(width-0.24,0.145),trim)
        }
        if let turn {
            let side:Float=turn == .left ? -1:1
            symbol(face,V2(side*(width*0.5-0.25),second==nil ? 0.022:0.133),turn,0.285)
        }
        panel(face,V2(0,-size.y*0.5+0.035),V2(width-0.13,0.026),trim,depth:0.003)
    }

    private func ticketsAndStairs() {
        let y=MultiStorey.datum
        // Reg's booth issues the ticket. The H6 machine accepts it on exit.
        let inlet=MeridianFace(V2(6.11,33.206),height:y+1.01,looking:V2(0,1))
        plaque(inlet,"PAY AT BOOTH",2.84,second:"£1  •  DISPLAY TICKET")
        if lod==0 {
            let leaving=MeridianFace(V2(-6.12,32.824),height:y+0.94,looking:V2(0,-1))
            plaque(leaving,"H6 EXIT",2.85,second:"HAVE TICKET READY")
        }

        // Two views of the same booth, one from each way in.
        let h6=MeridianFace(V2(4.84,26.76),height:y+2.84,looking:V2(0,1))
        let v8=MeridianFace(V2(19.58,3.42),height:y+2.84,looking:V2(1,0))
        for (face,turn) in [(h6,Spec.Turn.left),(v8,Spec.Turn.right)] {
            let size=V2(3.09,0.31)
            if lod==0 {
                board(face,size,thickness:0.074)
                panel(face,V2(0,-0.119),V2(2.98,0.027),Spec.levels[0],depth:0.005)
            } else {
                panel(face,.zero,size,Spec.tar)
            }
            let side:Float=turn == .left ? -1:1
            text(face,"£1 TICKETS",V2(-side*0.18,0.021),V2(2.54,0.214))
            symbol(face,V2(side*1.32,0.018),turn,0.222,Spec.yellow)
            if lod==0 {
                for x:Float in [-1.29,1.29] {
                    let p=face.point(V2(x,0.13),-0.041)
                    mesh.segment(p,p+up*0.341,0.029,rgb(0x59605c),.metal)
                }
            }
        }

        // Keep the walker on the yellow return-side strip of each throat.
        let exits:[(V2,V2)]=[(V2(-5.98,33.206),V2(0,1)),(V2(32.706,5.97),V2(1,0))]
        if lod==0 {
            for (p,n) in exits {
                plaque(MeridianFace(p,height:y+1.018,looking:n),"FOOTWAY",2.57,.left)
            }
        }
        for floor in 0...2 {
            let base=MultiStorey.level(floor),walkUp=floor != 2
            let face=MeridianFace(V2(-32.263,walkUp ? -20.85:-7.01),height:base+1.018,looking:V2(1,0))
            panel(face,.zero,V2(2.55,0.356),Spec.tar)
            panel(face,V2(0,-0.142),V2(2.43,0.040),Spec.levels[floor],depth:0.003)
            text(face,"STAIRS",V2(-0.10,0.012),V2(1.55,0.237))
            symbol(face,V2(0.91,0.012),walkUp ? .right:.left,0.241)
            // A small identifier opposite the landing tells a returning
            // pedestrian which opening they have just come through.
            if floor==1 {
                let lower=MeridianFace(V2(-32.263,-7.01),height:base+1.018,looking:V2(1,0))
                panel(lower,.zero,V2(3.08,0.356),Spec.tar)
                symbol(lower,V2(-1.27,0.012),.left,0.241)
                text(lower,"STAIRS DOWN",V2(0.15,0.012),V2(2.47,0.237))
            }
            if lod==0 && floor>0 {
                let land=MeridianFace(V2(-32.266,-10.65),height:base+1.03,looking:V2(1,0))
                panel(land,.zero,V2(1.29,0.34),Spec.levels[floor])
                text(land,floor==2 ? "2  ROOF":"1",.zero,V2(1.17,0.232),Spec.tar)
            }
        }
    }

    private func ground(_ contour:[V2],_ support:Support,_ tint:Int=Spec.ivory,
                        lift:Float=0,material:Paint = .mark) {
        MeridianSurface.polygon(mesh,contour,on:support,tint:tint,lift:lift,material:material)
    }

    private func stroke(_ a:V2,_ b:V2,_ width:Float,_ support:Support,_ tint:Int=Spec.ivory,
                        lift:Float=0,material:Paint = .mark) {
        let v=right(unit(b-a))*width*0.5
        ground([a-v,b-v,b+v,a+v],support,tint,lift:lift,material:material)
    }

    private func dashes(_ a:V2,_ b:V2,_ width:Float,_ support:Support,_ tint:Int,
                        run:Float=1.24,gap:Float=1.08) {
        let delta=b-a,dist=length(delta),f=unit(delta)
        var s:Float=0
        while s+0.098<dist {
            stroke(a+f*s,a+f*min(s+run,dist),width,support,tint)
            s+=run+gap
        }
    }

    private func stencil(_ content:String,_ p:V2,_ bearing:V2,_ size:V2,_ support:Support,
                         _ tint:Int=Spec.ivory) {
        let across=right(bearing)
        let advance=min(size.x/Float(content.count),size.y*0.89)
        let line=min(size.y*0.103,advance*0.175)
        let width=advance*0.73,height=size.y-line
        for (i,ch) in content.enumerated() {
            guard let strokes=Spec.stencil[ch] else {continue}
            let centre=p+across*((Float(i)+0.5-Float(content.count)*0.5)*advance)
            for track in strokes {
                let path=track.map { grid -> V2 in
                    let x=(Float(grid/10)*0.25-0.5)*width
                    let z=(Float(grid%10)*0.125-0.5)*height
                    let base=centre+across*x
                    return base+bearing*z
                }
                for (a,b) in zip(path,path.dropFirst()) {
                    let trim=unit(b-a)*line*0.25
                    stroke(a-trim,b+trim,line,support,tint,lift:0.0011)
                }
            }
        }
    }

    private func arrow(_ p:V2,_ bearing:V2,_ height:Float,_ width:Float,_ support:Support,
                       _ tint:Int=Spec.ivory) {
        pointer(p,bearing,height,width) {ground($0,support,tint,lift:0.0004)}
    }

    private func bendArrow(_ p:V2,_ bearing:V2,_ turn:Spec.Turn,_ support:Support,_ tint:Int=Spec.ivory) {
        let side:Float=turn == .left ? -1:1
        let cross=right(bearing)*side
        let a=p-bearing*1.19,elbow=p+bearing*0.43,tip=elbow+cross*0.92
        stroke(a,elbow,0.231,support,tint)
        arrow(tip-cross*0.50,cross,1.02,0.69,support,tint)
    }

    private func catsEye(_ p:V2,_ dir:V2,_ support:Support) {
        // Low cast-aluminium shoe and two amber retroreflectors. The upper
        // patch sits under 29 mm above the contact plane.
        guard let slab=MeridianSurface.pieces[support]?.first(where:{
            all(p .>= $0.lo) && all(p .<= $0.hi)
        }) else {return}
        let across=right(dir)
        let normal=unit(V3(-slab.gradient.x,1,-slab.gradient.y))
        let tangent=unit(v3(dir,dot(dir,slab.gradient)))
        let frame=cross(normal,tangent)
        let point=v3(MultiStorey.centre+p,slab.height(p)+0.013)
        mesh.block(point,frame*0.091,normal*0.009,tangent*0.059,
                   rgb(0x656159),.metal,base:false)
        for d:Float in [-0.027,0.027] {
            stroke(p+dir*d-across*0.057,p+dir*d+across*0.057,0.018,support,
                   Spec.yellow,lift:0.018,material:.reflectiveInk)
        }
    }

    private func giveWay(_ p:V2,_ bearing:V2,_ support:Support) {
        let x=right(bearing)
        for k in -2...2 {
            let centre=p+x*Float(k)*0.67
            for s:Float in [-0.21,0.21] {
                let q=centre+bearing*s
                stroke(q-x*0.235,q+x*0.235,0.125,support)
            }
        }
        if lod==0 {
            let a=p-bearing*2.22-x*0.51,b=p-bearing*2.22+x*0.51,c=p-bearing*3.65
            stroke(a,b,0.124,support);stroke(a,c,0.107,support);stroke(b,c,0.107,support)
        }
    }

    private func aprons() {
        for kind in MultiStorey.Portal.allCases {
            let a=MultiStorey.opening(kind)-MultiStorey.centre
            let b=MultiStorey.roadLip(kind)-MultiStorey.centre
            let f=unit(b-a),r=right(-f),support=Support.apron(kind)
            let edge:Float=3.97
            for side:Float in [-1,1] {
                let x=r*side*edge
                stroke(a+x+f*0.12,b+x-f*0.34,0.115,support,Spec.yellow)
            }
            let middle=r*0.26
            dashes(a+f*0.16+middle,b-f*0.81+middle,0.123,support,Spec.ivory,
                   run:lod==0 ? 1.74:2.42,gap:lod==0 ? 1.21:2.02)
            let inLane = -r*1.83,outLane=r*1.79
            arrow(a+f*5.43+inLane,-f,2.9,0.92,support)
            arrow(a+f*5.59+outLane,f,2.9,0.92,support)
            giveWay(b-f*1.44+outLane,f,support)
            if kind == .north {
                // Front bumper stop line for a passenger alongside the exit slot.
                stroke(V2(-3.48,39.68),V2(-0.64,39.68),0.16,support)
                let wait=V2(-1.96,35.93)
                if lod==0 {stencil("TICKET",wait,V2(0,1),V2(1.99,0.84),support)}
            }
            let foot=r*3.13
            stroke(a+foot+f*0.09,b+foot-f*1.26,0.094,support,Spec.yellow)
            if lod==0 {
                stencil("IN",a+f*8.43+inLane,-f,V2(1.15,0.74),support)
                stencil("OUT",a+f*3.12+outLane,f,V2(1.36,0.70),support)
                for d:Float in [1.56,5.12,8.58,12.26,15.97] {catsEye(a+f*d+middle,f,support)}
            }
        }
    }

    private func ramps() {
        for floor in 0...1 {for side in MultiStorey.RampSide.allCases {
            let east=side == .east
            let sign:Float=east ? 1:-1
            let rising=V2(0,sign),x=right(rising)
            let a=V2(sign*23.1,-24*sign),b=V2(sign*23.1,0)
            let support=Support.ramp(MultiStorey.Flight(side:side,lower:floor))
            let line:Float=4.88
            for hand:Float in [-1,1] {
                let offset=x*hand*line
                stroke(a+offset,b+offset,0.157,support,Spec.yellow)
            }
            dashes(a+rising*0.38,b-rising*0.34,0.125,support,Spec.ivory,
                   run:lod==0 ? 1.44:2.60,gap:lod==0 ? 1.34:2.50)
            for distance:Float in lod==0 ? [5.8,18.7]:[11.8] {
                arrow(a+rising*distance-x*2.48,rising,2.61,0.94,support)
                arrow(b-rising*distance+x*2.48,-rising,2.61,0.94,support)
            }
            if lod==0 {
                // Both legends lie on the centre grade, away from transition
                // seams where a planar text quad would lift off the asphalt.
                stencil(floor==1 ? "ROOF":"UP TO 1",a+rising*8.87-x*2.48,rising,V2(2.9,1.04),support)
                stencil(floor==0 ? "GROUND":"DOWN TO 1",b-rising*8.87+x*2.48,-rising,V2(3.30,1.04),support)
                for d:Float in [3.2,7.26,11.32,15.38,19.44] {catsEye(a+rising*d,rising,support)}
            }
        }}
    }

    private func bay(_ p:V2,_ yaw:Float,_ bounds:V2,_ support:Support,_ name:String,_ tint:Int) {
        let f=dir(yaw),r=right(f)
        // The box stops shy of the column at the back of the last bay.
        let face=p+f*(bounds.y*0.5-0.059),mouth=p-f*bounds.y*0.5
        let wing=r*(bounds.x*0.5-0.028)
        for s:Float in [-1,1] {stroke(mouth+wing*s,face+wing*s,0.107,support,tint)}
        stroke(face-wing,face+wing,0.132,support,tint)
        if lod==0 {
            stroke(mouth+wing,mouth+wing*0.71,0.112,support,Spec.ivory)
            stroke(mouth-wing,mouth-wing*0.71,0.112,support,Spec.ivory)
            stencil(name,mouth+f*0.78,f,V2(1.14,0.437),support,tint)
        }
    }

    private func parking(_ floor:Int) {
        let support=Support.deck(floor)
        let tint=lod==0 ? 0xe8dbc5:Spec.ivory
        let standard=MultiStorey.baySize
        for s in MultiStorey.sockets where s.kind == .parked && s.pose.support==support {
            let name=String(s.name.split(separator:" ").last ?? "")
            bay(s.pose.p-MultiStorey.centre,s.yaw,standard,support,name,tint)
        }
        guard lod<2 else {return}
        if floor<2 {
            for side:Float in [-1,1] {
                for (index,z) in [Float(4.8),8.5,12.2].enumerated() {
                    // East E4 would overlap the V8 transit turn on the ground.
                    if floor==0 && side>0 && index==0 {continue}
                    let number=index+(floor==0 && side>0 ? 3:4)
                    bay(V2(side*12.8,-side*z),side*pi/2,standard,support,
                        (side>0 ? "E":"W")+String(number),tint)
                }
            }
        } else {
            for side:Float in [-1,1] {for (i,z) in [Float(-15.2),-8.5,-4.8,4.8,8.5].enumerated() {
                bay(V2(side*12.8,side*z),side*pi/2,standard,support,
                    (side>0 ? "E":"W")+String(i+2),tint)
            }}
        }
        // Central bank has its mouths on the east aisle and its closed ends
        // against the west-side footway. It leaves the east portal turn clear.
        let intervals:[Float]=floor == 2 ? [-17.2,-5.35,5.35,17.2] :
            [-17.2,-13.25,-9.3,-5.35,5.35,9.3,13.25,17.2]
        for (i,z) in intervals.enumerated() {
            bay(V2(2.77,z),-pi/2,V2(3.52,5.18),support,"C"+String(i+1),tint)
        }
    }

    private func footStrip(_ a:V2,_ b:V2,_ width:Float,_ support:Support,_ tint:Int,dashed:Bool=false) {
        let edge=right(unit(b-a))*(width*0.5)
        for side:Float in [-1,1] {
            if dashed {dashes(a+edge*side,b+edge*side,0.091,support,tint,run:0.56,gap:0.42)}
            else {stroke(a+edge*side,b+edge*side,0.110,support,tint)}
        }
    }

    private func zebra(_ p:V2,_ direction:V2,_ len:Float,_ width:Float,_ support:Support) {
        let cross=right(direction)
        let count=Int(round(len/0.63))
        guard count>0 else {return}
        for k in 0..<count {
            let d=(Float(k+1)-Float(count+1)*0.5)*len/Float(count)
            let q=p+direction*d
            stroke(q-cross*width*0.5,q+cross*width*0.5,0.317,support,Spec.ivory,lift:0.0009)
        }
    }

    private func footways(_ floor:Int) {
        let support=Support.deck(floor)
        let amber=Spec.yellow
        let centre:Float = -2.35,across:Float = -21.61
        let route=V2(centre,across),landing=V2(centre,23.86)
        let left=V2(floor==2 ? -27.31:-30.43,across)
        footStrip(left,route,1.42,support,amber)
        footStrip(route,landing,1.42,support,amber)
        if floor==0 {
            let north=V2(-3.56,28.47)
            footStrip(landing,north,0.84,support,amber)
            footStrip(north,V2(-3.56,32.96),0.84,support,amber)
            let fork=V2(centre,2.375),turn=V2(16.62,2.375),far=V2(19.09,3.552)
            footStrip(fork,turn,0.84,support,amber)
            footStrip(turn,far,0.84,support,amber)
            footStrip(far,V2(32.46,3.552),0.84,support,amber)
            zebra(V2(7.96,2.375),V2(1,0),4.28,0.71,support)
        }
        if floor>0 {
            // Connect the low and the high landings around the solid east side
            // of the stairwell. The roof only opens at the high landing.
            let high=V2(-27.31,-7.08)
            footStrip(V2(-27.31,across),high,1.43,support,amber)
            footStrip(high,V2(-30.39,-7.08),1.43,support,amber)
            if floor==2 && lod==0 {footStrip(V2(-19.47,-7.08),high,1.28,support,amber,dashed:true)}
            if floor==1 {zebra(V2(-22.95,across),V2(1,0),5.60,1.24,support)}
        }
        if lod==0 {
            stencil("STAIRS",V2(-15.28,across),V2(-1,0),V2(2.26,0.71),support)
            arrow(V2(-17.65,across),V2(-1,0),1.36,0.52,support,Spec.ivory)
            stencil("FOOTWAY",V2(centre,-8.28),V2(0,1),V2(1.28,0.66),support)
            if floor==0 {
                stencil("H6",V2(centre,20.32),V2(0,1),V2(0.84,0.59),support)
                arrow(V2(centre,21.52),V2(0,1),0.91,0.42,support)
                stencil("V8",V2(27.7,3.55),V2(1,0),V2(0.73,0.55),support)
                arrow(V2(28.86,3.55),V2(1,0),0.91,0.42,support)
                for z:Float in [13.55,-3.38] {
                    arrow(V2(centre,z),V2(0,-1),1.30,0.55,support,Spec.yellow)
                }
            }
            if floor==2 {
                stencil("STAIRS",V2(-16.48,-7.06),V2(-1,0),V2(2.10,0.76),support)
                arrow(V2(-18.52,-7.06),V2(-1,0),1.51,0.56,support,Spec.yellow)
            }
        }
    }

    private func noses() {
        for n in 0...1 {
            let support=Support.stair(n)
            for slab in MeridianSurface.pieces[support,default:[]] {
                let z=slab.hi.y-0.061
                stroke(V2(slab.lo.x+0.16,z),V2(slab.hi.x-0.16,z),0.042,
                       support,Spec.yellow,lift:0.0002)
            }
        }
    }

    private func floorRoutes(_ floor:Int) {
        let deck=Support.deck(floor)
        switch floor {
        case 0:
            bendArrow(V2(19.42,-1.83),V2(-1,0),.left,deck,Spec.yellow)
            bendArrow(V2(1.78,29.07),V2(0,-1),.right,deck,Spec.yellow)
            bendArrow(V2(8.16,-21.60),V2(0,-1),.left,deck,Spec.yellow)
            bendArrow(V2(-17.14,26.12),V2(-1,0),.left,deck,Spec.yellow)
            bendArrow(V2(22.56,-25.62),V2(0,-1),.right,deck)
            bendArrow(V2(-22.51,26.91),V2(0,1),.right,deck)
            arrow(V2(29.18,1.82),V2(1,0),2.6,0.91,deck)
            arrow(V2(-1.84,29.59),V2(0,1),2.6,0.91,deck)
            if lod==0 {
                stencil("V8",V2(26.46,1.82),V2(1,0),V2(1.37,0.82),deck)
                stencil("H6",V2(-1.84,26.82),V2(0,1),V2(1.37,0.82),deck)
            }
        case 1:
            // Opposite ends of the loop make the same relative left turn up.
            for s:Float in [-1,1] {
                bendArrow(V2(s*23.05,s*22.89),V2(0,s),.left,deck,Spec.yellow)
                bendArrow(V2(-s*17.85,s*29.40),V2(-s,0),.left,deck,Spec.yellow)
                bendArrow(V2(s*23.04,-s*26.99),V2(0,-s),.right,deck)
                arrow(V2(s*24.48,s*4.42),V2(0,-s),2.76,0.97,deck)
                if lod==0 {
                    stencil("ROOF",V2(-s*11.58,s*28.81),V2(-s,0),V2(2.11,0.87),deck,Spec.yellow)
                    stencil(s>0 ? "V8 EXIT":"H6 EXIT",V2(s*24.48,s*7.12),V2(0,-s),V2(2.40,0.81),deck)
                }
            }
        default:
            for s:Float in [-1,1] {
                bendArrow(V2(s*22.15,s*5.73),V2(0,s),.left,deck,Spec.yellow)
                arrow(V2(s*24.73,s*3.80),V2(0,-s),2.67,0.98,deck)
                if lod==0 {
                    stencil(s>0 ? "H6 EXIT":"V8 EXIT",V2(s*24.73,s*6.51),V2(0,-s),V2(2.38,0.88),deck)
                    stencil("ROOF",V2(s*20.03,s*8.20),V2(0,s),V2(2.12,0.90),deck,Spec.levels[2])
                }
            }
        }
        // Narrow shoulder lines at the fast cross-aisles are separated from
        // the bay mouths and never run across a crossing or a ramp opening.
        for side:Float in [-1,1] {
            let z=side*31.43
            if floor==0 && side>0 {
                stroke(V2(-17.77,z),V2(-5.40,z),0.107,deck,Spec.yellow)
                stroke(V2(5.40,z),V2(9.32,z),0.107,deck,Spec.yellow)
            } else {
                stroke(V2(-17.77,z),V2(17.77,z),0.107,deck,Spec.yellow)
            }
        }
    }

    private func hazards() {
        for n in 0...2 {
            let support=Support.deck(n)
            // A few diagonal hatches catch headlamps at the west stair.
            // They are on the approaches, not painted across the open void.
            for i in 0..<6 {
                let x = -31.54+Float(i)*0.48
                let z:Float=n==2 ? -6.00:-19.44
                stroke(V2(x,z),V2(x+0.212,z+0.281),0.110,support,Spec.yellow)
            }
            for s:Float in [-1,1] {
                let f=V2(0,s)
                let z:Float=n==2 ? -s*25.07:-s*23.53
                let centre=V2(s*23.1,z)
                for side:Float in [-1,1] {
                    let edge=centre+right(f)*side*4.61
                    for j in 0..<4 {
                        let p=edge-f*Float(j)*0.43
                        stroke(p,p+right(f)*side*0.26-f*0.27,0.110,support,Spec.yellow)
                    }
                }
            }
        }
        for kind in MultiStorey.Portal.allCases {
            let p=MultiStorey.opening(kind)-MultiStorey.centre
            let out=unit(MultiStorey.roadLip(kind)-MultiStorey.opening(kind)),cross=right(out)
            for side:Float in [-1,1] {for i in 0..<5 {
                let x=side*(4.19-Float(i)*0.12)
                let a=p+cross*x+out*0.32
                stroke(a,a+out*0.29-cross*side*0.09,0.084,.apron(kind),Spec.yellow)
            }}
        }
    }

    func draw() {
        portal(.east);portal(.north)
        if lod>=2 {
            parking(2)
            let deck=Support.deck(2)
            stencil("ROOF",V2(0,1.7),V2(0,-1),V2(4.4,1.28),deck,Spec.levels[2])
            for s:Float in [-1,1] {
                arrow(V2(s*24.73,s*3.80),V2(0,-s),2.67,0.98,deck)
            }
            return
        }
        for b in Spec.blades {blade(b)}
        levels();ticketsAndStairs()
        aprons();ramps();noses()
        for floor in 0...2 {
            parking(floor);footways(floor);floorRoutes(floor)
        }
        if lod==0 {hazards()}
    }
}
