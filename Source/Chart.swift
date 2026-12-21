import Foundation
import simd

extension Canvas {
    // Clip each chart triangle against the zero contour of the same signed
    // distance field used for the physical coastline. No static map imagery.
    func shoreline(_ origin:V2,_ center:V2,_ r:V2,_ f:V2,_ scale:Float,_ extent:V2,_ step:Float,_ small:Bool) {
        if small && center.x > -3500 && center.y>1500 && center.y<19600 {return}
        let cols=Int(ceil(2*extent.x/step)), rows=Int(ceil(2*extent.y/step))
        let corner=origin-extent,dr=r/scale,df=f/scale
        let color=small ? 0x164d62:0x143b51
        func sample(_ v:V2)->Float {
            let d=v-origin
            let p=center+dr*d.x-df*d.y
            return HillLoch.contains(p,34) ? HillLoch.bank(p):inlet(p)
        }
        func wedge(_ a:V2,_ b:V2,_ c:V2,_ x:Float,_ y:Float,_ z:Float) {
            if x>=0 && y>=0 && z>=0 {return}
            if x<0 && y<0 && z<0 {tri(a,b,c,color);return}
            let u,v,w:V2,du,dv,dw:Float
            if (x<0)==(y<0) {u=c;v=a;w=b;du=z;dv=x;dw=y}
            else if (x<0)==(z<0) {u=b;v=c;w=a;du=y;dv=z;dw=x}
            else {u=a;v=b;w=c;du=x;dv=y;dw=z}
            let a1=lerp(u,v,du/(du-dv)),b1=lerp(u,w,du/(du-dw))
            if du<0 {tri(u,a1,b1,color)}
            else {quad(a1,v,w,b1,color)}
            line(a1,b1,small ? 1.15:1.6,0x397883)
        }
        var prior=(0...cols).map{sample(corner+V2(Float($0)*step,0))}
        var next=prior
        for y in 1...rows {
            let start=corner+V2(0,Float(y)*step)
            next[0]=sample(start)
            for x in 1...cols {
                let c=start+V2(Float(x)*step,0)
                next[x]=sample(c)
                let z0=prior[x-1],z1=prior[x],z2=next[x],z3=next[x-1]
                if min(z0,z1,z2,z3)>=0 {continue}
                let a=c-V2(repeating:step),b=c-V2(0,step),d=c-V2(step,0)
                if max(z0,z1,z2,z3)<0 {quad(a,b,c,d,color)}
                else {wedge(a,b,c,z0,z1,z2);wedge(a,c,d,z0,z2,z3)}
            }
            swap(&prior,&next)
        }
    }
}

extension Canvas {
    func ferryLine(_ map:(V2)->V2,_ scale:Float) {
        let path=FirthBank.centreline
        if scale>0.36 {
            for row in FirthBank.plots {
                let b=row.footprint
                let x=b.r*b.half.x,y=right(b.r)*b.half.y
                quad(map(b.p+x+y),map(b.p+x-y),map(b.p-x-y),map(b.p-x+y),0x52675f)
            }
        }
        let width=max(1.3,2*FirthBank.half*scale)
        for i in 1..<path.count {
            let a=map(path[i-1]),b=map(path[i])
            line(a,b,width,0x9cac9d)
            if scale>0.36 {disc(b,width*0.5,0x9cac9d,1,7)}
        }
    }
}
