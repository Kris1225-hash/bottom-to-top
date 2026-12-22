import Foundation
import simd

enum BiscuitArtTests {
    static func run(_ c:Catalog,_ check:(Bool,String)->Void) {
        let clean=BiscuitBook()
        let scratch=Mesh(3072)
        var top=0,low=0
        var valid=true,lids=true,labels=true
        for site in c.biscuitSites {
            let face=BiscuitDisplay.make(site.location,clean,100)
            scratch.reset()
            scratch.biscuitTin(site,face,lift:0,lod:0)
            let closed=scratch.v.map{$0.pos.y}.max() ?? 0
            labels=labels && scratch.labels.count==2
            for lift:Float in [0,0.20,0.40,0.60,0.80,1] {
                for lod in 0...1 {
                    scratch.reset()
                    scratch.biscuitTin(site,face,lift:lift,lod:lod)
                    valid=valid && scratch.count>150 && scratch.count%3==0 &&
                        scratch.v.allSatisfy{v in
                            v.pos.x.isFinite && v.pos.y.isFinite && v.pos.z.isFinite &&
                            distance_squared(xz(v.pos),site.p)<sq(0.38) &&
                            (site.h-0.02...site.h+0.40).contains(v.pos.y)
                        }
                    if lod==0 {top=max(top,scratch.count/3)}
                    else {low=max(low,scratch.count/3)}
                }
            }
            scratch.reset()
            scratch.biscuitTin(site,face,lift:1,lod:0)
            let raised=scratch.v.map{$0.pos.y}.max() ?? 0
            let print=scratch.labels.first{face.head.contains($0.text)}
            lids=lids && raised>closed+0.17
            labels=labels && print.map {
                dot(xz($0.f),dir(site.yaw))>0.87 && $0.pos.y>site.h+0.15
            }==true
        }
        check(c.biscuitSites.count==2 && valid && top<950 && low<550,
              "The biscuit tins are bounded finite meshes through the lid movement")
        check(lids && labels,"Both lids physically open and the insert faces the reader")
        let near=c.biscuitSites[0]
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/BiscuitArtBooks",isDirectory:true)))
        scratch.reset()
        scratch.drawBiscuitTins(g,Viewpoint(eye:v3(near.stand,near.h+1.54),target:v3(near.p,near.h)))
        check(scratch.count>0,"The ground tin draws within its on-foot view cone")
        scratch.reset()
        let distance=near.p+V2(34,0)
        scratch.drawBiscuitTins(g,Viewpoint(eye:v3(distance,near.h+1.54),target:v3(near.p,near.h)))
        check(scratch.count==0,"The tiny tinned props cull outside their local view")

        let start=DispatchTime.now().uptimeNanoseconds
        let turns=480
        var triangles=0
        let face=BiscuitDisplay.make(.plain,clean,100)
        for i in 0..<turns {
            scratch.reset()
            scratch.biscuitTin(near,face,lift:Float(i%8)*0.14,lod:0)
            triangles+=scratch.count/3
        }
        let elapsed=Double(DispatchTime.now().uptimeNanoseconds-start)/Double(turns)*0.001
        print(String(format:"biscuit art • tested lid poses, up to %d/%d triangles • %.1f µs per local tin (%d emitted)",
                     top,low,elapsed,triangles))
    }
}
