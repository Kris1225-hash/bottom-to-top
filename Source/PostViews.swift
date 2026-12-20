import Foundation
import simd

// The album is printed from real frames of the finished world. Never move
// a player's sim, camera or streaming radius to display somebody else's view.
extension QA {
    func postcardViews(_ wanted:Set<String>,_ setup:(Float,Float)->Void,
                       _ shot:(String,String,V3,V3,Float)throws->Void)throws {
        guard wanted.contains("postcards") || wanted.contains(where:{$0.hasPrefix("print-")}) else {return}
        let w=g.world
        func view(_ id:String,_ hour:Float,_ wet:Float,_ e:V3,_ t:V3,_ fov:Float)throws {
            let name="print-"+id.replacingOccurrences(of:"/",with:"-")
            guard wanted.contains("postcards") || wanted.contains(name) else {return}
            setup(hour,wet)
            g.state.pos=xz(e)+unit(xz(e-t))*8
            g.state.yaw=yawOf(unit(xz(t-e)))
            if ["card1","card4","cows","card6","card7","card9","card13","antrim/card0","orkney/card2"].contains(id) {
                // Seed the ordinary first-frame population around this view.
                g.state.clock=0.23
                g.spawnCrowd()
            }
            try shot("postcards",name,e,t,fov)
        }
        func place(_ id:String,_ hour:Float,_ x:Float,_ z:Float,_ eye:V3,_ h:Float,_ fov:Float,
                   _ rain:Float=0,_ shift:V2 = .zero)throws {
            let p=w.groundPoint(V2(x,z))
            try view(id,hour,rain,p+eye,p+v3(shift,h),fov)
        }
        // Northbound, in the same order as the enamel plates.
        try place("card0",7.16,17,-13,V3(-19,6,32),11.3,0.839,0,V2(-7,0))
        try place("card1",10.25,-112,554,V3(2,42,63),4,0.645,0.16,V2(-59,-112))
        try place("card2",7.74,1775.843,2976.52,V3(12.61,4.8,7.11),3.4,0.839,0.49,V2(-0.7,1.8))
        try place("card3",17.59,3858.226,4743.897,V3(-13,5.27,36),3.22,0.723)
        try place("card4",11.05,4604.502,6709.0176,V3(26.2,9.5,64.5),17.66,0.778,0,V2(8.5,0))
        try place("cows",15.44,5132,8687,V3(-5.67,1.36,4.86),1.05,0.495,0,V2(0.5,-0.3))
        try place("card6",17.73,5207.74,11153.76,V3(8.2,3.9,-31),1.75,0.592,0.6,V2(14,35))
        try place("card7",17.4,4734,13585,V3(49,11,-64),24.8,0.818,0,V2(7,0))
        try place("card8",12.41,4201.551,17237.28,V3(-52.7,22,18.1),8.25,0.747,0.11)
        try place("card9",15.41,2420,20250,V3(47,19,-36),3.2,0.758,0,V2(-18,22))
        try place("card10",7.08,1465.046,23734.71,V3(-32,8.54,58),12.3,0.66,0,V2(-7,0))
        try place("card11",9.62,1096.79,27647.5,V3(-13.2,32.4,63),14.9,0.745,0.21,V2(14,0))
        let lake=V3(1165,grade(28400)-6,28400)
        try view("card12",7.11,0,lake+V3(-80,4.2,-80),lake+V3(56,9,88),0.615)
        try view("card13",11.3,0.05,V3(710,21,31303),V3(800,15.85,31398),0.654)
        try place("card14",17.94,1417,36325,V3(-29,10,-42),12.6,0.665,0.07,V2(11,0))
        try place("antrim/card0",8.61,-7266,10254,V3(85,23,36),24.1,0.789,0,V2(-18,1))
        try place("antrim/card1",14.75,-7241,11069,V3(-51,11.8,36),11.9,0.755,0.09)
        try place("antrim/card2",10.45,-6861,12004,V3(-18,5,29),9.7,0.839,0,V2(-7,0))
        try place("orkney/card0",16.77,-14565,32310,V3(-29,13.3,-34),6.8,0.724,0,V2(9,0))
        try place("orkney/card1",14.65,-14913,34232,V3(-26.5,2.42,24),7.28,0.704,0,V2(-1,1))
        try place("orkney/card2",17.22,-15401,35750,V3(15,12,69),16.22,0.791,0,V2(-12,0))
    }
}
