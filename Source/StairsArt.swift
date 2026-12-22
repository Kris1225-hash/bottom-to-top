import simd

extension TileBuilder {
    func stairPaving(_ nodes:[TerrainPoint],_ steps:Int) {
        guard let flags=atlas.stairFlagstones[tile] else {return}
        let floor=ForestFloor(nodes,tile,steps)
        let colours=[0x9e9787,0x98948a,0xa7a08e,0x9b958b]
        for court in flags {
            let colour=rgb(colours[abs(court.seed)%colours.count])
            // Clip to the actual terrain triangles at this tile LOD. The
            // edge beds replace sections of flagstone, leaving a clear
            // line straight through the middle to the stair.
            func strip(_ p:V2,_ half:Float,_ depth:Float,_ ink:V3,_ material:Paint = .paving) {
                YardStrip(p:p,f:court.f,half:half,depth:depth,color:ink).draw(floor,mesh,0.031,material)
            }
            if !court.planted {
                strip(court.p,court.half,court.depth,colour)
                continue
            }
            let wing=StairFlagstones.plantedWidth
            let near=StairFlagstones.plantedStart,far=court.plantedEnd
            strip(court.p,court.half-wing,court.depth,colour)
            for side:Float in [-1,1] {
                let p=court.p+right(court.f)*side*(court.half-wing*0.5)
                strip(p,wing*0.5,near,colour)
                strip(p+court.f*near,wing*0.5,far-near,rgb(0x5c5042),.gravel)
                strip(p+court.f*far,wing*0.5,court.depth-far,colour)
                for i in 0..<3 {
                    let whereAt=p+court.f*mix(near,far,(Float(i)+0.5)/3)
                    guard Tile(whereAt)==tile else {continue}
                    let root=v3(whereAt,floor.height(whereAt)+0.035)
                    mesh.heath("heather",root,yawOf(court.f)+Float(i)*1.44,0.27,
                               0.29+Float(abs(court.seed+i*7)%5)*0.095,lod)
                }
            }
        }
    }
}
