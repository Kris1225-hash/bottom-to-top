import Foundation
import simd

// Each row of the four-by-four print is listed left to right. Keep this
// independent of the postcard cache, since the HUD can be composited over it.
extension Canvas {
    static let castIDs=[
        "jo","nel","mags","finn",
        "kit","ash","sol","iona",
        "mae","rona","maz","joss",
        "ray","sal","bev","control"
    ]
    func airPortrait(_ key:String,_ x:Float,_ y:Float,_ side:Float,_ beat:Float=0) {
        guard side>0 else {return}
        if quayPrint(key,x,y,side) {return}
        if key=="win" {winPrint(x,y,side);return}
        if ["senga","rafferty","donnie","dot","shug","beattie"].contains(key) {slipPrint(key,x,y,side);return}
        if Canvas.sixIDs.contains(key) {sixPrint(key,x,y,side);return}
        if bandBadge(key,x,y,side) {return}
        if let cell=Canvas.castIDs.firstIndex(of:key.lowercased()) {
            let start=v.count
            box(x,y,side,side,0xffffff)
            let col=Float(cell%4),row=Float(cell/4)
            // Keep a narrow unprinted margin out of the filter footprint
            // even when the illustration is a 95-point radio thumbnail.
            for i in start..<v.count {
                let p=v[i].pos
                let u=col+0.016+0.968*(p.x-x)/side
                let t=row+0.016+0.968*(p.y-y)/side
                v[i].st=V4(u*0.25,t*0.25,0,2)
            }
            return
        }
        let dark=0x172630
        func p(_ a:Float,_ b:Float)->V2 { V2(x+a*side,y+b*side) }
        func poly(_ points:[V2],_ c:Int) {
            guard points.count >= 3 else { return }
            for i in 1..<(points.count-1) { tri(points[0],points[i],points[i+1],c) }
        }
        func L(_ a:Float,_ b:Float,_ c:Float,_ d:Float,_ w:Float,_ col:Int) { line(p(a,b),p(c,d),w*side,col) }
        func D(_ a:Float,_ b:Float,_ r:Float,_ col:Int) { disc(p(a,b),r*side,col,1,12) }
        box(x,y,side,side,0xd9a45f)
        poly([p(0.12,0.28),p(0.87,0.20),p(0.88,0.76),p(0.13,0.84)],dark)
        poly([p(0.18,0.34),p(0.82,0.27),p(0.82,0.68),p(0.18,0.75)],0xe7dbc0)
        D(0.34,0.51,0.09,dark); D(0.66,0.48,0.09,dark)
        D(0.34,0.51,0.035,0xe7dbc0); D(0.66,0.48,0.035,0xe7dbc0)
        L(0.31,0.68,0.69,0.64,0.025,dark)
    }
}
