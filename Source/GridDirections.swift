import Foundation
import simd

/// Public junction decisions for the eastern grid. A board faces back
/// along its approach lane. Turns are from the approaching driver's eye.
enum MiltonParkingGuide {
    enum Turn {
        case straight,left,right
        var screen:V2 {
            switch self {
            case .straight:return V2(0,1)
            case .left:return V2(-1,0)
            case .right:return V2(1,0)
            }
        }
    }

    struct Board {
        let p,travel:V2
        let road,code:String
        let turn:Turn
        var extra:(String,Turn)?
        var dealer=false
        var width:Float {extra==nil ? 2.92:3.25}
        var height:Float {extra==nil ? 0.96:1.12}
        var bottom:Float {2.14}
    }

    static let boards:[Board]=[
        Board(p:V2(5817.47,8839.44),travel:V2(1,0),road:"H5",code:"V8",turn:.right),
        Board(p:V2(5872.96,8645.15),travel:V2(0,-1),road:"V8",code:"H6",turn:.right,
              extra:("V8",.straight)),
        Board(p:V2(5869.44,8607.80),travel:V2(0,-1),road:"V8",code:"V8",turn:.right),
        Board(p:V2(5850.56,8511.10),travel:V2(0,1),road:"V8",code:"V8",turn:.left),
        Board(p:V2(5826.50,8609.28),travel:V2(-1,0),road:"H6",code:"H6",turn:.left),
        Board(p:V2(5771.40,8631.68),travel:V2(1,0),road:"H6",code:"H6",turn:.right),
        Board(p:V2(5830.15,8820.56),travel:V2(-1,0),road:"H5",code:"H5",turn:.right,dealer:true)
    ]

    static let tiles=Dictionary(grouping:boards,by:{Tile($0.p)})
}

extension TileBuilder {
    func miltonParkingDirections() {
        if let boards=MiltonParkingGuide.tiles[tile] {
            let pitch=Float(4 << atlas.terrainLOD(tile,lod))
            for b in boards {
                mesh.miltonDirectionBoard(b,ground:{atlas.groundMesh($0,pitch)},lod:lod)
            }
        }
        if tile==Tile(ComfortZone.centre) {mesh.comfortExitDirection()}
    }
}

extension Mesh {
    private typealias Guide=MiltonParkingGuide

    func miltonDirectionBoard(_ board:MiltonParkingGuide.Board,ground:(V2)->Float,lod:Int) {
        let saved=t
        defer {t=saved}
        let facing = -board.travel,p=board.p
        let root=Basis(v3(p,ground(p)),yawOf(facing))
        let deck=board.bottom,half=board.width*0.5,centre=deck+board.height*0.5
        let charcoal=rgb(0x35484b),ink=0x1a3540,cream=0xf6ebd6
        let frame=rgb(0x718080),ivory=rgb(cream),blue=rgb(0x306b91)
        t=root
        func face(_ x:Float,_ y:Float,_ z:Float,_ w:Float,_ h:Float,_ tint:V3,_ material:Paint) {
            let l=x-w*0.5,r=x+w*0.5,b=y-h*0.5,u=y+h*0.5
            quad(t.at(V3(l,b,z)),t.at(V3(r,b,z)),t.at(V3(r,u,z)),t.at(V3(l,u,z)),
                 tint,material,normal:t.z)
        }
        // Galvanised posts with a darker sleeve outside the pavement edge.
        for side:Float in [-1,1] {
            let u=side*(half-0.37)
            let base=ground(xz(root.at(V3(u,0,-0.116))))-root.p.y
            box(V3(u,(base+deck+0.79)*0.5,-0.116),
                V3(0.085,deck+0.79-base,0.086),frame,.metal)
            if lod==0 {
                box(V3(u,base+0.229,-0.116),V3(0.114,0.493,0.111),charcoal,.metal)
                for y in [deck+0.14,deck+board.height-0.125] {
                    box(V3(u,y,-0.084),V3(0.189,0.079,0.124),charcoal,.metal)
                }
            }
        }
        box(V3(0,centre,-0.027),V3(board.width,board.height,0.104),charcoal,.metal)
        face(0,centre,0.036,board.width-0.045,board.height-0.042,ivory,.sign)
        let top=deck+board.height
        let badge=half-0.339
        face(badge,top-0.266,0.045,0.431,0.427,blue,.reflectiveInk)
        if board.dealer {
            let y=top-0.268
            let body:[V2]=[V2(-0.165,-0.061),V2(0.165,-0.061),V2(0.153,0.043),
                           V2(0.084,0.064),V2(0.029,0.122),V2(-0.087,0.122),
                           V2(-0.136,0.051),V2(-0.166,0.037)]
            for i in 1..<(body.count-1) {
                let a=body[0],b=body[i],c=body[i+1]
                tri(t.at(V3(badge+a.x,y+a.y,0.061)),t.at(V3(badge+b.x,y+b.y,0.061)),
                    t.at(V3(badge+c.x,y+c.y,0.061)),ivory,.reflectiveInk,normal:t.z)
            }
            for d:Float in [-0.104,0.104] {
                face(badge+d,y-0.064,0.062,0.071,0.061,ivory,.reflectiveInk)
            }
        } else {
            label("P",V3(badge,top-0.264,0.063),V2(0.37,0.334),cream,0,highway:true)
        }
        let words=board.dealer ? "Comfort Zone":"Meridian"
        let detail=board.dealer ? "USED CARS":"CAR PARK 4"
        let origin:Float=board.extra==nil ? -0.293:-0.292
        label(words,V3(origin,top-0.202,0.058),V2(board.width-0.84,0.284),ink,0,highway:true)
        label(detail,V3(origin,top-0.459,0.058),V2(board.width-0.84,0.174),ink,0,highway:true)
        face(0,top-0.588,0.041,board.width-0.158,0.022,rgb(0xb4aa92),.sign)

        func destination(_ code:String,_ direction:Guide.Turn,_ x:Float) {
            let y=deck+(board.extra==nil ? 0.194:0.263)
            let offset:Float=board.extra==nil ? 0.405:0.23
            face(x+offset,y,0.050,0.606,0.266,rgb(0xe0b760),.sign)
            label(code,V3(x+offset,y,0.071),V2(0.489,0.201),ink,0,highway:true)
            miltonDirectionArrow(V3(x-offset,y,0.069),direction,0.320,rgb(ink))
        }
        if let (code,turn)=board.extra {
            face(0,deck+0.244,0.042,0.021,0.354,rgb(0xb4aa92),.sign)
            destination(board.code,board.turn,0.805)
            destination(code,turn,-0.805)
        } else {
            destination(board.code,board.turn,0)
        }
        if lod==0 {
            for x:Float in [-1,1] {for y:Float in [-1,1] {
                face(x*(half-0.087),centre+y*(board.height*0.5-0.084),0.047,
                     0.026,0.026,frame,.metal)
            }}
        }
    }

    fileprivate func comfortExitDirection() {
        let saved=t
        defer {t=saved}
        // Re-use the reverse face of the existing Comfort Zone entrance beam.
        t=Basis(v3(ComfortZone.centre,ComfortZone.level))
        let p=V3(0,3.585,-14.410)
        box(p,V3(4.73,0.229,0.035),rgb(0x254950),.sign)
        label("H5   /   V8   •   MERIDIAN",p+V3(-0.34,0,0.026),
              V2(3.63,0.167),0xffeaca,0,highway:true)
        miltonDirectionArrow(p+V3(1.87,0,0.033),.left,0.234,rgb(0xf5cb66))
    }

    private func miltonDirectionArrow(_ p:V3,_ turn:Guide.Turn,_ size:Float,_ ink:V3) {
        // The positive x axis of the plate's basis points screen left.
        let f=turn.screen,m=V3(-f.x,f.y,0),n=V3(m.y,-m.x,0)
        let tail=p-m*size*0.47,neck=p-m*size*0.07,tip=p+m*size*0.53
        let w=n*(size*0.38),stem=w*0.35
        quad(t.at(tail+stem),t.at(neck+stem),t.at(neck-stem),t.at(tail-stem),ink,.reflectiveInk,normal:t.z)
        tri(t.at(neck+w),t.at(tip),t.at(neck-w),ink,.reflectiveInk,normal:t.z)
    }
}

extension Mesh {
    /// Removable yellow loading tape deployed with the carrier. Land the
    /// paint on the real ground/apron seam, below the skid toe.
    func miltonCarrierAlignment() {
        let origin=CabJump.centre.x+CabJump.toe
        let seam=MultiStorey.opening(.east).x
        let texture=rgb(0xeecc65)
        guard let apron=MultiStorey.slabs.first(where:{$0.support == .apron(.east)}) else {return}
        func point(_ x:Float,_ cross:Float,_ ramp:Bool)->V3 {
            let p=V2(x,CabJump.centre.y+cross)
            return v3(p,(ramp ? apron.top(p):MultiStorey.datum)+0.014)
        }
        for i in 0..<5 {
            let x=origin-3.12-Float(i)*2.42
            let a=x-0.62,b=x+0.62
            // Short chevrons centre the driver on the deployed skids.
            for sign:Float in [-1,1] {
                for (lo,hi) in [(a,min(b,seam)),(max(a,seam),b)] where hi-lo>0.005 {
                    let onApron=lo>=seam
                    func stroke(_ k:Float,_ edge:Float)->V3 {
                        point(k,sign*(0.27+(x+0.62-k)*0.53)+edge,onApron)
                    }
                    quad(stroke(lo,0.055),stroke(hi,0.055),stroke(hi,-0.055),stroke(lo,-0.055),
                         texture,.mark,normal:up)
                }
            }
        }
    }
}

/// Only the verge mesh is cut. The aprons already own their floor height,
/// foot contact and collision up to the carriageway.
enum MiltonDrivewayArt {
    struct Mouth {
        let code:String
        let lip:V2
        let half,lipY:Float
    }

    static let mouths=[
        Mouth(code:"H5",lip:ComfortZone.point(0,-23.8),half:4.30,lipY:15.16),
        Mouth(code:"H6",lip:MultiStorey.roadLip(.north),half:4.50,lipY:15.1022),
        Mouth(code:"V8",lip:MultiStorey.roadLip(.east),half:4.50,lipY:15.104)
    ]

    static func walk(_ mesh:Mesh,network:Network,road:Road,a:RoadSample,b:RoadSample,
                     side:Float,lift:Float,foot:V3,kerb:V3)->Bool {
        let delta=b.p-a.p,span=length(delta)
        guard span>0.002 else {return false}
        let along=delta/span
        let edge=road.style.width*0.5*side
        let toward=right(along)*side
        let blend:Float=1.18
        guard let mouth=mouths.first(where:{ m in
            guard m.code==road.code else {return false}
            let from=a.p-m.lip,to=b.p-m.lip
            let l=dot(from,along),r=dot(to,along)
            return dot(m.lip-a.p,toward)>1 && abs(dot(m.lip-a.p,toward)-abs(edge))<0.17 &&
                l<m.half+blend && r>(-m.half-blend)
        }) else {return false}

        let start=dot(a.p-mouth.lip,along),end=start+span,d=mouth.half
        let breaks=[-d-blend,-d,d,d+blend].filter{$0>start && $0<end}
        let nodes=[start]+breaks+[end]
        for (lo,hi) in zip(nodes,nodes.dropFirst()) where hi-lo>0.001 {
            let u=sat((lo-start)/span),v=sat((hi-start)/span)
            let x=lerp(a.p,b.p,u),y=lerp(a.p,b.p,v)
            let f=right(unit(lerp(a.f,b.f,u))),g=right(unit(lerp(a.f,b.f,v)))
            let h0=ease(d,d+blend,abs(lo)),h1=ease(d,d+blend,abs(hi))
            let p=network.asphalt(x+f*edge,lift),q=network.asphalt(y+g*edge,lift)
            if abs((lo+hi)*0.5)<d {
                // The original apron owns the flags. Fill its small seam
                // to the existing asphalt with a thin sloping lip patch.
                let end=edge-side*0.34,a=network.asphalt(x+f*end,lift+0.003)
                let b=network.asphalt(y+g*end,lift+0.003)
                let c=v3(xz(q),mouth.lipY),d=v3(xz(p),mouth.lipY)
                mesh.quad(a,b,c,d,rgb(0x575350),.road,normal:up)
                continue
            }
            func strip(_ end:Float,_ rise:Float,_ tint:V3,_ material:Paint) {
                let e=network.asphalt(x+f*end,lift+rise*h0)
                let r=network.asphalt(y+g*end,lift+rise*h1)
                mesh.quad(p+up*(rise*h0),q+up*(rise*h1),r,e,tint,material,normal:up)
            }
            strip(edge+side*2.62,0.072,foot,.paving)
            strip(edge+side*0.21,0.102,kerb,.stone)
            mesh.quad(p-up*0.076,q-up*0.076,q+up*(0.102*h1),p+up*(0.102*h0),kerb,.stone)
        }
        return true
    }
}
