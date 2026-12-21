import Foundation
import simd

// The Blender wheel joint supplies the axle, sidewall, tread and inboard cover.
// Fit the new casting to the actual bead seat, including the box lorry's wide rear axle.
struct WorkshopWheel {
    let tyre:ArtPart
    let mount:Basis

    init?(_ stock:ArtPart) {
        let side:Float=stock.pivot.x<0 ? -1:1
        var bead=Float.infinity,outer:Float=0
        for batch in stock.pieces where batch.material == .rubber {
            for face in batch.faces {
                for p in [face.a,face.b,face.c] where p.x*side>0 {
                    bead=min(bead,length(V2(p.y,p.z)))
                    outer=max(outer,p.x*side)
                }
            }
        }
        guard bead.isFinite,bead>0,outer>0 else {return nil}
        tyre=ArtPart(name:stock.name,pivot:stock.pivot,pieces:stock.pieces.filter{$0.material != .metal})
        // Turn the opposite wheel through 180 degrees so its winding stays exterior.
        mount=Basis(p:V3(side*outer,0,0),x:V3(side*bead,0,0),y:V3(0,bead,0),z:V3(0,0,side*bead))
    }

    static let fleet:[Vehicle:[String:WorkshopWheel]] = {
        var result=[Vehicle:[String:WorkshopWheel]]()
        for vehicle in Vehicle.allCases {
            guard let model=ArtLibrary.shared?[vehicle.asset,0] else {continue}
            for part in model.parts where ["frontL","frontR","rearL","rearR"].contains(part.name) {
                result[vehicle,default:[:]][part.name]=WorkshopWheel(part)
            }
        }
        return result
    }()

    static func design(_ index:Int)->ArtPart? {
        guard (1...3).contains(index) else {return nil}
        return castings[index-1]
    }

    // Cast in units of bead radius with X pointing out of the wheel.
    // Store the triangles once. Only the axle transforms change in motion.
    private static let castings=(1...3).map { style -> ArtPart in
        var batches=[Int:[ArtFace]]()
        let face=[0xf1e1b9,0xaf794a,0x536372][style-1]
        let web=[0xac9671,0x70472e,0x303943][style-1]
        let lip=[0xdbcfb4,0xd5d8d2,0x75838a][style-1]
        func point(_ r:Float,_ angle:Float,_ x:Float)->V3 {
            V3(x,r*cos(angle),r*sin(angle))
        }
        func tri(_ a:V3,_ b:V3,_ c:V3,_ colour:Int) {
            batches[colour,default:[]].append(ArtFace(a:a,b:b,c:c,n:unit(cross(b-a,c-a))))
        }
        func quad(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ colour:Int) {
            tri(a,b,c,colour);tri(a,c,d,colour)
        }
        // Turn the rolled lip, inside barrel and raised centre cap as lathe profiles.
        func ring(_ r:Float,_ x:Float,_ nextR:Float,_ nextX:Float,_ colour:Int,_ facets:Int=24) {
            for i in 0..<facets {
                let a=tau*Float(i)/Float(facets),b=tau*Float(i+1)/Float(facets)
                let p=point(r,a,x),q=point(r,b,x),s=point(nextR,b,nextX)
                tri(p,q,s,colour)
                if nextR>0 {tri(p,s,point(nextR,a,nextX),colour)}
            }
        }
        let throat:Float=style==2 ? 0.79:0.89
        ring(1.035,-0.023,1.00,0.029,lip)
        ring(1.00,0.029,0.945,0.025,lip)
        ring(0.945,0.025,throat,-0.095,style==2 ? 0xa5a7a1:web)
        ring(throat,-0.095,throat-0.015,-0.25,0x394047)
        ring(throat-0.015,-0.25,0,-0.25,0x252c31)

        // A rib has a crown and two cast returns. Its ends bury into the hub and barrel.
        func spoke(_ r:Float,_ x:Float,_ a:Float,_ w:Float,
                   _ endR:Float,_ endX:Float,_ endA:Float,_ endW:Float) {
            let left=point(r,a-w,x),right=point(r,a+w,x)
            let tipL=point(endR,endA-endW,endX),tipR=point(endR,endA+endW,endX)
            let crown=point(r,a,x+0.016),tipC=point(endR,endA,endX+0.016)
            let wall=V3(0.055,0,0)
            quad(left,tipL,tipC,crown,face)
            quad(crown,tipC,tipR,right,face)
            quad(left-wall,tipL-wall,tipL,left,web)
            quad(right,tipR,tipR-wall,right-wall,web)
            quad(right-wall,tipR-wall,tipL-wall,left-wall,web)
        }
        let count=style==1 ? 11:style==2 ? 5:6
        for i in 0..<count {
            let a=tau*Float(i)/Float(count)
            switch style {
            case 1:
                spoke(0.32,0.005,a,0.218,0.952,-0.037,a+0.255,0.119)
            case 2:
                spoke(0.221,-0.118,a,0.363,0.853,-0.067,a,0.102)
            default:
                // Each fork has one broad foot. Its two ribs meet at the foot,
                // then diverge to separate seats under the graphite rim.
                for sign:Float in [-1,1] {
                    spoke(0.214,-0.081,a+sign*0.141,0.141,0.937,-0.062,a+sign*0.238,0.058)
                }
            }
        }
        let hub:Float=style==1 ? 0.388:0.263
        let nose:Float=style==1 ? 0.046:style==2 ? -0.061:-0.035
        ring(hub,nose-0.093,hub,nose-0.024,web,16)
        ring(hub,nose-0.024,hub-0.036,nose,face,16)
        ring(hub-0.036,nose,0.124,nose,face,16)
        ring(0.124,nose,0.095,nose+0.026,web,16)
        ring(0.095,nose+0.026,0,nose+0.026,style==3 ? 0xff8b34:web,16)
        let pieces=batches.keys.sorted().map { colour in
            ArtBatch(channel:0,material:.metal,color:rgb(colour),faces:batches[colour]!)
        }
        return ArtPart(name:"workshopRim",pivot:.zero,pieces:pieces)
    }
}
