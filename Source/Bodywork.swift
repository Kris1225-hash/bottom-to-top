import Foundation
import simd

// Fit a crumpled shell in local metres once per impact. The cache contains
// only immutable mesh data. The save file needs six small damage values.
// Wheels, cabin furniture, tow physics and collision envelopes stay intact.
struct BodyRepair {
    let vehicle:Vehicle
    let wear:PanelWear
    let model:ArtModel
    let cut:BodySkin?
    let detail:Int
    let marked:Bool
    let pennyLoad:Bool
    let customVan:Bool
    let parcelCab:Bool
    private static let lock=NSLock()
    private static var recent=[BodyRepair]()

    static func asset(_ vehicle:Vehicle,_ stock:ArtModel,_ wear:PanelWear,_ detail:Int,marked:Bool=false,pennyLoad:Bool=false,customVan:Bool=false,parcelCab:Bool=false)->BodyRepair {
        lock.lock()
        defer {lock.unlock()}
        if let found=recent.lastIndex(where:{$0.vehicle==vehicle && $0.wear==wear && $0.detail==detail && $0.marked==marked && $0.pennyLoad==pennyLoad && $0.customVan==customVan && $0.parcelCab==parcelCab}) {
            if found==recent.count-1 {return recent[found]}
            let item=recent.remove(at:found);recent.append(item)
            return item
        }
        let shape=Crease(vehicle,wear,marked && vehicle == .hatch && detail==0)
        let shell=ArtModel(stock,shape)
        let cut=detail==0 || parcelCab ? BodySkin(vehicle,shell[joint:"body"],pennyLoad:pennyLoad,parcelCab:parcelCab):nil
        let item=BodyRepair(vehicle:vehicle,wear:wear,model:shell,cut:cut,detail:detail,marked:marked,pennyLoad:pennyLoad,customVan:customVan,parcelCab:parcelCab)
        if recent.count>=10 {recent.removeFirst()}
        recent.append(item)
        return item
    }
}

private struct Crease {
    let front:V2,back:V2,flank:V2
    let width,length,belt:Float
    let marked:Bool
    init(_ v:Vehicle,_ w:PanelWear,_ mark:Bool) {
        marked=mark
        func pair(_ a:UInt8,_ b:UInt8)->V2 {V2(sat(Float(a)*0.01),sat(Float(b)*0.01))}
        front=pair(w.frontL,w.frontR)
        back=pair(w.backL,w.backR)
        flank=pair(w.left,w.right)
        width=v.width*0.5;length=v.length*0.5;belt=min(1.11,DoorShape(v).belt)
    }
    func point(_ p:V3)->V3 {
        let left=p.x<0,side:Float=left ? -1:1,end:Float=p.z>0 ? 1:-1
        let x=abs(p.x)/width,y=p.y/belt,z=abs(p.z)/length
        let plane=p.z>0 ? front:back
        // Keep the plate pedestal planar. Taper towards the windscreen so
        // the glass stays seated and the view from inside stays clear.
        let amount=mix((plane.x+plane.y)*0.5,left ? plane.x:plane.y,ease(0.34,0.86,x))
        let edge=ease(0.55,1,z)
        let h=1-ease(1.02,1.49,y)
        let tip=amount*edge*h
        let fold=amount*ease(0.43,0.74,z)*(1-ease(0.79,0.99,z))*ease(0.65,0.90,y)*h
        let door=(left ? flank.x:flank.y)*ease(0.60,0.96,x)*(1-ease(0.32,0.61,z))*h
        let buckle=(1-ease(0.12,0.46,abs(y-0.77)))*door
        var out=p
        out.z-=end*(0.245*tip+0.067*fold)
        out.y+=0.137*fold-tip*(0.033+0.091*ease(0.49,0.96,y))
        out.x-=side*(0.042*tip*ease(0.47,0.85,x)+0.017*buckle+0.008*door)
        return out
    }
    // Cut the paint at three bumper heights. A pass follows the original
    // face edges, then maps onto the crumpled triangle. Long scrapes cross
    // several panels without painting all of the surrounding triangles.
    private func scrape(_ face:ArtFace,_ bent:ArtFace,_ pivot:V3,_ stress:Float,
                        _ scuffs:inout [ArtFace],_ inner:inout [ArtFace]) {
        let a=face.a+pivot,b=face.b+pivot,c=face.c+pivot
        let mid=(a+b+c)/3
        if marked && mid.x < -0.6 && mid.z < -0.65 && back.x<=0.54 {return}
        let side=abs(face.n.x)>0.63
        let tall=abs(mid.x)>width*0.6
        guard side ? tall:abs(mid.z)>length*0.62 else {return}
        let line=side ? V3(0,0,1):V3(1,0,0)
        let centre:Float=side ? clamp(mid.z/length,-1,1):mid.x/width
        let door=side && abs(centre)<0.55
        let base:Float=side ? (door ? 0:sign(mid.z)*length*0.825):sign(mid.x)*width*0.73
        let reach:Float=door ? 0.731:side ? 0.352:0.382
        let pressure=sat(stress/(door ? 0.022:0.086))
        let n=bent.n
        for (index,coefficient) in [Float(0.54),0.59,0.68,0.727].enumerated() {
            let slope:Float=door ? 0.09:0.052
            let h=coefficient*belt
            let gradient=up-line*(slope+0.007*Float(index))
            let height=h-base*(slope+0.007*Float(index))
            let fa=dot(a,gradient)-height,fb=dot(b,gradient)-height,fc=dot(c,gradient)-height
            if min(fa,fb,fc)>0 || max(fa,fb,fc)<=0 {continue}
            var first:V3?,last:V3?
            func intersect(_ p:V3,_ q:V3,_ x:Float,_ y:Float) {
                if (x>0)==(y>0) {return}
                let edge=lerp(p,q,x/(x-y))
                if first==nil {first=edge} else {last=edge}
            }
            intersect(bent.a,bent.b,fa,fb)
            intersect(bent.b,bent.c,fb,fc)
            intersect(bent.c,bent.a,fc,fa)
            guard var u=first,var v=last else {continue}
            if dot(u,line)>dot(v,line) {swap(&u,&v)}
            let lo=dot(u+pivot,line),hi=dot(v+pivot,line)
            let offset:Float=[-0.103,0.026,0,-0.064][index]
            let extent:Float=[0.42,0.98,0.80,0.53][index]*reach*(0.65+0.35*pressure)
            let lower=max(lo,base+offset-extent),upper=min(hi,base+offset+extent)
            if upper-lower<0.004 {continue}
            let start=lerp(u,v,(lower-lo)/(hi-lo))+n*0.0025
            let end=lerp(u,v,(upper-lo)/(hi-lo))+n*0.0025
            func strip(_ coord:Float)->V3 {
                let fade=1-sat(abs(coord-base-offset)/extent)
                let scale:Float=[0.008,0.017,0.014,0.01][index]
                return unit(up-n*n.y)*scale*pressure*min(1,fade*2.83+0.08)
            }
            let x=strip(lower),y=strip(upper)
            inner.append(ArtFace(a:start,b:end,c:end+y,n:n))
            inner.append(ArtFace(a:end+y,b:start+x,c:start,n:n))
            scuffs.append(ArtFace(a:end,b:start,c:start-x*0.59,n:n))
            scuffs.append(ArtFace(a:start-x*0.59,b:end-y*0.59,c:end,n:n))
        }
    }
    // Bev remembers the old crease in the passenger wing. Cut that little
    // patch in model space so it stays put when the rear crumples again.
    // The interpolation follows the already bent face at the outer seam.
    private func quarterPanel(_ source:ArtFace,_ bent:ArtFace,_ pivot:V3,
                              _ panel:inout [ArtFace],_ chips:inout [ArtFace],_ primer:inout [ArtFace],_ shadow:inout [ArtFace]) {
        func profile(_ p:V3)->Float {
            let u = -(p.z+1.286)/0.216
            let v = (p.y-0.833)/0.093
            // The Wash, a long flat coast and the curved eastern edge.
            let top:Float=0.79-0.24*abs(u+0.07)-0.94*max(0,abs(u)-0.61)
            let base:Float = -0.72+0.14*sin(5*u+0.3)+0.75*max(0,u-0.47)
            let bay:Float = -0.89+0.35*ease(-0.25,0.28,v)
            return min(top-v,v-base,u-bay,0.94-u-v*0.10)
        }
        func push(_ p:V3,_ h:Float)->V3 {
            let lip:Float=0.006*(1-ease(0,0.13,abs(h+0.06)))
            let dip:Float=0.041*ease(-0.05,0.49,h)
            return p+V3(dip-lip,0,0)
        }
        func split(_ a:V3,_ b:V3,_ c:V3,_ u:V3,_ v:V3,_ w:V3) {
            if min(a.z,b.z,c.z) > -1.028 || max(a.z,b.z,c.z) < -1.544 ||
               min(a.y,b.y,c.y)>0.943 || max(a.y,b.y,c.y)<0.725 {
                panel.append(ArtFace(a:u,b:v,c:w,n:bent.n))
                return
            }
            let x=distance_squared(a,b),y=distance_squared(b,c),z=distance_squared(c,a)
            let fine=min(a.z,b.z,c.z) < -1.092 && max(a.z,b.z,c.z) > -1.501 && min(a.y,b.y,c.y)<0.915 && max(a.y,b.y,c.y)>0.755
            let limit:Float=fine ? 0.015:0.026
            if max(x,y,z)>limit*limit {
                if x>=y && x>=z {
                    let d=(a+b)*0.5,e=(u+v)*0.5
                    split(a,d,c,u,e,w);split(d,b,c,e,v,w)
                } else if y>=z {
                    let d=(b+c)*0.5,e=(v+w)*0.5
                    split(b,d,a,v,e,u);split(d,c,a,e,w,u)
                } else {
                    let d=(c+a)*0.5,e=(w+u)*0.5
                    split(c,d,b,w,e,v);split(d,a,b,e,u,v)
                }
                return
            }
            let h=profile(a),j=profile(b),k=profile(c)
            let p=push(u,h),q=push(v,j),r=push(w,k)
            let raw=cross(q-p,r-p)
            guard length_squared(raw)>1e-14 else {return}
            let norm=normalize(raw)
            let f=ArtFace(a:p,b:q,c:r,n:dot(norm,bent.n)<0 ? -norm:norm)
            let height=(h+j+k)/3,mid=(a+b+c)/3
            if height>0 && height<0.095 && (mid.y>0.858 || mid.z < -1.416) {
                chips.append(f)
            } else if height>0.095 && height<0.20 && mid.y>0.858 && mid.z > -1.359 {
                primer.append(f)
            } else if height>0.031 && height<0.45+3*(mid.y-0.84) {
                shadow.append(f)
            } else {panel.append(f)}
        }
        split(source.a+pivot,source.b+pivot,source.c+pivot,bent.a,bent.b,bent.c)
    }

    func piece(_ part:ArtPart)->ArtPart {
        let silver=rgb(0xa3a099),coal=rgb(0x272d30)
        var groups=[ArtBatch](),scuffs=[ArtFace](),inner=[ArtFace](),shadow=[ArtFace]()
        for group in part.pieces {
            var faces=[ArtFace]()
            faces.reserveCapacity(group.faces.count)
            let painted=group.channel>=1 && group.channel<=3
            for face in group.faces {
                let a=point(face.a+part.pivot)-part.pivot,b=point(face.b+part.pivot)-part.pivot
                let c=point(face.c+part.pivot)-part.pivot
                if a==face.a && b==face.b && c==face.c {faces.append(face);continue}
                let raw=cross(b-a,c-a)
                if length_squared(raw)<1e-14 {continue}
                var n=normalize(raw)
                if dot(n,face.n)<0 {n = -n}
                let bent=ArtFace(a:a,b:b,c:c,n:n)
                if marked && painted && abs(face.n.x)>0.55 && max(face.a.x,face.b.x,face.c.x)+part.pivot.x < -0.76 {
                    quarterPanel(face,bent,part.pivot,&faces,&scuffs,&inner,&shadow)
                } else {faces.append(bent)}
                if painted && abs(n.y)<0.91 {
                    let stress=max(distance(a,face.a),distance(b,face.b),distance(c,face.c))
                    if stress>0.008 {
                        scrape(face,ArtFace(a:a,b:b,c:c,n:n),part.pivot,stress,&scuffs,&inner)
                    }
                }
            }
            groups.append(ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:faces))
        }
        if !shadow.isEmpty {
            groups.append(ArtBatch(channel:2,material:.auto,color:silver,faces:shadow))
        }
        if !scuffs.isEmpty {
            groups.append(ArtBatch(channel:0,material:.metal,color:silver,faces:scuffs))
            groups.append(ArtBatch(channel:0,material:.trim,color:coal,faces:inner))
        }
        return ArtPart(name:part.name,pivot:part.pivot,pieces:groups)
    }
}
private extension ArtModel {
    init(_ stock:ArtModel,_ shape:Crease) {
        parts=stock.parts.map{part in
            if part.name=="body" || part.name=="entryFore" || part.name=="entryAft" {return shape.piece(part)}
            return part
        }
        plates=stock.plates.map{Plate(center:shape.point($0.center),size:$0.size,back:$0.back)}
        triangles=parts.reduce(0){sum,part in sum+part.pieces.reduce(0){$0+$1.faces.count}}
        yards=stock.yards
    }
}
