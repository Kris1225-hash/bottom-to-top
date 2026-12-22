import Foundation
import simd

extension PipRain {
    // The small glossy film changes slowly compared with a rain streak.
    // Multiple views of the same 10 Hz publication share the clipped mesh.
    final class WetFrame {
        let film:Film
        var geometry=[Int:[Vertex]]()
        init(_ film:Film) {self.film=film}
    }

    /// A small film in yard coordinates. Surface deposition and the
    /// authored take's existing dampness share this deterministic field.
    struct Film {
        static let spacing:Float=0.23
        static let count=39
        static let mid=Float(count-1)*spacing*0.5
        let parked:Basis,circle:V2,radius:Float,priorWet:Float
        let shadow:[V2]
        private var level:[Float]
        private(set) var revision=0
        private var extent=SIMD4<Int>(PipRain.Film.count,PipRain.Film.count,-1,-1)

        init(_ yard:Yard,_ localShadow:[V2]) {
            parked=yard.parked;circle=yard.dryCircle;radius=yard.dryRadius;priorWet=sat(yard.priorWet)
            shadow=Hull.outline(localShadow.map{xz(yard.parked.at(v3($0)))})
            level=Array(repeating:0,count:Self.count*Self.count)
            let prior=sat(yard.priorWet)
            guard prior>0 else {return}
            for z in 0..<Self.count {
                for x in 0..<Self.count {
                    let p=point(x,z)
                    let uv=xz(parked.localPoint(v3(p,parked.p.y)))
                    let slide=V2(uv.x*0.61,(uv.y+0.10)*0.397)
                    let ripple=0.085*sin(uv.y*4.3-uv.x*3.1)+0.055*cos(uv.y*2.2+uv.x*6.9)
                    let pool=1-ease(0.60,1.16,length(slide)+ripple)
                    let dummy=1-ease(0.22,0.58,distance(p,circle))
                    let dark=prior*(0.68*pool+0.44*dummy)
                    if dark>0.005 {write(x,z,min(0.9,dark))}
                }
            }
        }

        private static func cell(_ x:Int,_ z:Int)->Int {z*count+x}
        func point(_ x:Int,_ z:Int)->V2 {
            xz(parked.p)+V2(Float(x)*Self.spacing-Self.mid,Float(z)*Self.spacing-Self.mid)
        }
        func fraction(_ p:V2)->V2 {(p-xz(parked.p)+V2(repeating:Self.mid))/Self.spacing}
        func sample(_ x:Int,_ z:Int)->Float {
            if x<0 || z<0 || x>=Self.count || z>=Self.count {return 0}
            return level[Self.cell(x,z)]
        }
        private mutating func write(_ x:Int,_ z:Int,_ amount:Float) {
            level[Self.cell(x,z)]=amount
            extent.x=min(x,extent.x);extent.y=min(z,extent.y)
            extent.z=max(x,extent.z);extent.w=max(z,extent.w)
        }

        mutating func stain(_ p:V2,runoff:Bool) {
            guard !sheltered(p) else {return}
            let uv=fraction(p),mx=Int(uv.x.rounded()),mz=Int(uv.y.rounded())
            if mx<=0 || mz<=0 || mx>=Self.count-1 || mz>=Self.count-1 {return}
            revision+=1
            let weight:Float=runoff ? 0.024:0.037
            for dz in -1...1 {for dx in -1...1 {
                let x=mx+dx,z=mz+dz
                let drift=uv-V2(Float(x),Float(z))
                let share=exp(-1.95*length_squared(drift))
                let was=sample(x,z)
                let moist=was+weight*share*(1-was)
                if moist>0.003 {write(x,z,moist)}
            }}
        }

        func sheltered(_ p:V2)->Bool {
            if distance_squared(p,circle)<sq(radius) {return true}
            return shadow.count>=3 && shadow.indices.allSatisfy{
                Hull.side(shadow[$0],shadow[($0+1)%shadow.count],p)>=0
            }
        }

        func strength(at p:V2)->Float {
            guard !sheltered(p) else {return 0}
            let uv=fraction(p),x=Int(floor(uv.x)),z=Int(floor(uv.y))
            let a=uv.x-Float(x),b=uv.y-Float(z)
            return mix(mix(sample(x,z),sample(x+1,z),a),mix(sample(x,z+1),sample(x+1,z+1),a),b)
        }

        var patches:SIMD4<Int>? {
            guard extent.x<=extent.z && extent.y<=extent.w else {return nil}
            return SIMD4(max(0,extent.x-1),max(0,extent.y-1),min(Self.count-2,extent.z),min(Self.count-2,extent.w))
        }

        var dryDisc:[V2] {
            // Slightly circumscribed so film triangles cannot leak onto the
            // real round steel platter even at the edge of a chord.
            let n=24,r=radius/cos(pi/Float(n))
            return (0..<n).map{i in
                let d=Float(i)*tau/Float(n)
                return circle+V2(cos(d),sin(d))*r
            }
        }
    }
}
