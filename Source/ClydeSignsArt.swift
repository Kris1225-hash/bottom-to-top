import simd

extension Mesh {
    func clydeFingerpost(_ marker:ClydeFingerpost,_ y:Float) {
        let iron=rgb(0x3b4543),enamel=rgb(0xeae0bf),rim=rgb(0x233e3b)
        t=Basis(v3(marker.p,y),marker.yaw)
        defer {t = .identity}
        cylinder(V3(0,marker.top*0.5,0.050),0.069,marker.top+0.025,iron,8,.metal,top:0.049)
        cylinder(V3(0,0.14,0.05),0.112,0.32,iron,8,.metal,top:0.084)
        cylinder(V3(0,marker.top+0.009,0.050),0.088,0.083,iron,8,.metal,top:0.074)
        crown(V3(0,marker.top+0.111,0.050),V3(repeating:0.134),iron,6,.metal)
        for (i,row) in marker.rows.enumerated() {
            let middle=marker.top-0.043-(Float(i)+0.5)*marker.spacing
            box(V3(0,middle,0.045),V3(marker.width,0.453,0.088),rim,.metal)
            box(V3(0,middle,0.096),V3(marker.width-0.086,0.377,0.019),enamel,.sign)
            label(row.arrow.rawValue,V3(-1.438,middle,0.110),V2(0.38,marker.letter),0x233632,highway:true)
            label(row.name,V3(0.200,middle,0.110),V2(2.93,marker.letter),0x233632,highway:true)
            if lod==0 {
                for x:Float in [-1.715,1.715] {
                    box(V3(x,middle,0.112),V3(0.026,0.028,0.009),iron,.metal)
                }
            }
        }
    }
}
