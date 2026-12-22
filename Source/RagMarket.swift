import Foundation
import simd

struct RagStall {
    enum Region:String {
        case cornwall, milton, yorkshire, glasgow, highland
    }

    struct Parking {
        let p:V2
        let yaw:Float
        let road:Int
        var direction:V2 {dir(yaw)}
        var driverSide:V2 {p+right(direction)*1.63}
    }

    let region:Region
    let town:String
    let origin:V3
    let yaw:Float
    let approach:V2
    let park:Parking
    let paving:[Forecourt]

    var id:String {region.rawValue}
    var front:V2 {dir(yaw)}
    var spot:V2 {at(0,2.64)}
    var spotY:Float {origin.y}
    func at(_ x:Float,_ z:Float)->V2 {xz(origin)+right(front)*x+front*z}
    func local(_ p:V2)->V2 {V2(dot(p-xz(origin),right(front)),dot(p-xz(origin),front))}

    static let platformWidth:Float=5.02
    static let back:Float = -1.88
    static let lip:Float=4.64
    static let mirrorAt=V3(1.44,1.071,-0.23)
    static let mirrorYaw:Float = -0.306
    static let mirrorTilt:Float=0.021
    static let stockAt=V2(-1.31,0.21)
    static let railZ:Float = -0.92
    static let railY:Float=1.846
    static let posts=[V2(-1.97,-1.47),V2(1.97,-1.47),V2(-1.97,1.19),V2(1.97,1.19)]

    struct Obstacle {
        let centre,size:V2
        let height:Float
        var yaw:Float=0
    }

    private static let colliders: [Obstacle] = posts.map{Obstacle(centre:$0,size:V2(0.20,0.20),height:2.24)} + [
        Obstacle(centre:V2(0,-1.57),size:V2(3.74,0.15),height:2.14),
        Obstacle(centre:stockAt,size:V2(1.32,0.73),height:1.081),
        Obstacle(centre:xz(mirrorAt),size:V2(0.83,0.48),height:2.01,yaw:mirrorYaw),
        Obstacle(centre:V2(0,railZ),size:V2(2.84,0.49),height:1.92)
    ]

    // The rail box also accounts for the hanging garments added by the
    // shop. All boxes sit behind the front apron and fitting camera orbit.
    var walls:[(shape:OBB, height:Float)] {
        Self.colliders.map{(OBB(at($0.centre.x,$0.centre.y),$0.size,yaw+$0.yaw),$0.height)}
    }
}

enum RagMarket {
    static let wallType=16

    private struct Pin {
        let region:RagStall.Region
        let town:String
        let p:V2
        let yaw:Float
        let approach:V2
        let park:RagStall.Parking
        init(_ region:RagStall.Region,_ town:String,_ p:V2,_ yaw:Float,_ approach:V2,
             _ road:Int,_ bay:V2,_ travel:Float) {
            self.region=region;self.town=town;self.p=p;self.yaw=yaw;self.approach=approach
            park=RagStall.Parking(p:bay,yaw:travel,road:road)
        }
    }

    // Approaches stop on the existing public footway. Their short branches
    // and bays occupy the verge, alongside the road rather than on it.
    private static let pins=[
        Pin(.cornwall,"Penryn",V2(196.066,1112.365),-2.39900,V2(191.610,1107.510),210,
            V2(199.110,1104.590),2.31339),
        Pin(.milton,"Milton Keynes",V2(5704.000,8606.800),0,V2(5704.000,8613.390),305,
            V2(5711.500,8610.470),-1.57080),
        Pin(.yorkshire,"Sheffield",V2(4585.636,13314.249),-2.58763,V2(4582.169,13308.645),374,
            V2(4590.083,13307.183),2.12476),
        Pin(.glasgow,"Govan",V2(934.479,22857.059),-1.61774,V2(927.897,22856.750),689,
            V2(931.165,22849.395),3.09465),
        Pin(.highland,"Inverness",V2(978.330,31224.396),0.02641,V2(978.504,31230.984),483,
            V2(985.925,31227.867),-1.54439)
    ]

    static func install(in c:Catalog)->[RagStall] {
        let markets=pins.map{make($0,c)}
        for market in markets {
            for w in market.walls {c.addWall(w.shape,w.height,market.spotY,wallType,solid:true)}
            for slab in market.paving {
                c.walkSurface(slab)
                c.reserve(OBB(xz((slab.a+slab.c)*0.5),
                              V2(slab.width,distance(xz(slab.a),xz(slab.b))),yawOf(slab.f)))
                for p in [slab.a,slab.b,slab.c,slab.d] {c.setDetail(xz(p))}
            }
        }
        return markets
    }

    private static func make(_ pin:Pin,_ c:Catalog)->RagStall {
        let f=dir(pin.yaw),r=right(f),p=pin.p
        let half=RagStall.platformWidth*0.5
        func at(_ x:Float,_ z:Float)->V2 {p+r*x+f*z}
        func footing(_ at:V2)->Float {max(c.contactY(at),c.groundMesh(at))}
        let back=RagStall.back,lip=RagStall.lip
        var floor:Float = -.greatestFiniteMagnitude
        for i in 0...10 {for j in 0...14 {
            floor=max(floor,footing(at(mix(-half,half,Float(i)/10),mix(back,lip,Float(j)/14))))
        }}
        floor+=0.035

        func panel(_ p:V2,_ f:V2,_ half:Float,_ length:Float,_ tint:Int,drive:Bool,
                   _ height:(V2,Bool)->Float)->Forecourt {
            let r=right(f)*half,a=p-r,d=p+r,b=a+f*length,e=d+f*length
            return Forecourt(a:v3(a,height(a,true)),b:v3(b,height(b,false)),c:v3(e,height(e,false)),
                            d:v3(d,height(d,true)),f:f,width:half*2,left:length,rightDepth:length,
                            stone:tint,capLeft:true,capRight:true,capEnd:true,service:drive)
        }

        func clearance(_ slab:Forecourt,tied:Bool)->Float {
            var lift:Float=0
            for i in 0...8 {for j in 0...12 {
                if tied && j==0 {continue}
                let u=Float(i)/8,v=Float(j)/12
                let q=xz(lerp(lerp(slab.a,slab.d,u),lerp(slab.b,slab.c,u),v))
                if let plane=slab.height(at:q) {
                    // A soft verge crest or crown of a concrete flag can
                    // sit above the plane implied by its four corners.
                    let gain:Float=tied ? v:1
                    lift=max(lift,(footing(q)+0.023-plane)/gain)
                }
            }}
            return lift
        }
        func raised(_ slab:Forecourt,_ rise:Float,tied:Bool)->Forecourt {
            let tail=up*(tied ? 0:rise),head=up*rise
            return Forecourt(a:slab.a+tail,b:slab.b+head,c:slab.c+head,d:slab.d+tail,
                            f:slab.f,width:slab.width,left:slab.left,rightDepth:slab.rightDepth,
                            stone:slab.stone,capLeft:slab.capLeft,capRight:slab.capRight,
                            capEnd:slab.capEnd,service:slab.service)
        }

        let stone:Int
        switch pin.region {
        case .cornwall:stone=0x96958a
        case .milton:stone=0x989287
        case .yorkshire:stone=0x8e8274
        case .glasgow:stone=0x8b8580
        case .highland:stone=0x958b82
        }
        var paving=[panel(at(0,back),f,half,lip-back,stone,drive:false){_,_ in floor}]
        // Stop just short of the existing paving edge, leaving the kerb,
        // footway and pedestrian traffic path intact.
        let join=dot(pin.approach-p,f)-1.23
        if join>lip {
            let link=panel(at(0,lip),f,1.00,join-lip,stone,drive:false) {q,first in
                first ? floor:footing(q)+0.027
            }
            paving.append(raised(link,clearance(link,tied:true),tied:true))
        }

        let centre=pin.park.p,travel=pin.park.direction
        // Surface the whole slip bay with short panels to follow the
        // street grade. There are no wheel stops or fixed barriers.
        let gravel=0x77756b
        let ends:[Float]=[-3.70,-1.85,0,1.85,3.70]
        let bays=(1..<ends.count).map { i in
            panel(centre+travel*ends[i-1],travel,1.51,ends[i]-ends[i-1],gravel,drive:true) {q,_ in
                footing(q)+0.033
            }
        }
        let rise=bays.map{clearance($0,tied:false)}.max() ?? 0
        paving+=bays.map{raised($0,rise,tied:false)}
        return RagStall(region:pin.region,town:pin.town,origin:v3(p,floor),yaw:pin.yaw,
                        approach:pin.approach,park:pin.park,paving:paving)
    }
}
