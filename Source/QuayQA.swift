import Foundation
import simd

extension QA {
    /// Reusable identical sun, tide and camera marks, independent of mesh IDs.
    func fishQuay()throws {
        s.start();g.fresh();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=false
        g.weather = .staged;g.routeEnabled=false;g.showIntro=0;g.crowdClock=300
        g.traffic=[];g.people=[];g.noticeClock=0;g.regionClock=0
        func shot(_ id:String,_ time:Float,_ wet:Float,_ eye:V3,_ centre:V3,_ fov:Float=0.83)throws {
            g.state.hours=time;g.state.wet=wet;g.state.precipitation=0
            g.state.pos=xz(eye)-unit(xz(centre-eye))*5
            g.state.clock=252;g.refresh()
            s.view=Viewpoint(eye:eye,target:centre,fov:fov)
            try autoreleasepool {try snap("quay-"+id)}
        }
        if opt.has("--bank-line") {
            try shot("bank",13.54,0.12,V3(401.2,6.1,982.2),V3(400.6,6.2,969.04))
            try shot("west",12.2,0.24,V3(406.12,6.20,982.5),V3(389,6.65,982),0.96)
            try shot("cross",12.2,0.24,V3(394.01,5.84,969.5),V3(388.88,6.65,983.2),0.92)
            try shot("survey",11.5,0.07,V3(393,25.3,984.9),V3(388.76,6.6,983.2),0.98)
            try shot("mouth",10.1,0.03,V3(389.5,7.6,997.04),V3(389.1,6.7,981.87))
            try shot("top",12.2,0.14,V3(373,12.33,1010),V3(388.6,5,987))
            try shot("drive",12.2,0.14,V3(420,7.33,1007),V3(390,6.1,993))
            return
        }
        try shot("sea",6.62,0.57,V3(482,11,945),V3(428,5.5,991),0.68)
        try shot("steps",9.08,0.08,V3(468.8,5.7,961.6),V3(459.5,3.5,970.3))
        try shot("boat",7.18,0.21,V3(453.7,2.46,959.2),V3(443.8,1.89,965.9))
        try shot("bay",11.35,0.18,V3(472.5,6.8,1001),V3(458.5,5.6,995.5))
        try shot("loft",10.5,0.15,V3(404.8,6.0,1007),V3(400.9,5.85,1009.3))
        try shot("foreshore",8.41,0.47,V3(454,15.4,1039),V3(432,7,995))
        try shot("morning",6.48,0.7,V3(422,6.2,1016.73),V3(429.4,7.16,1004))
        try shot("trusses",9.11,0.34,V3(425.13,3.61+SaleRoom.level,1002.63),V3(414.4,6.03,991.29))
        try shot("ring",8.25,0.07,V3(423.675,6.97,997.71),V3(410.55,6.65,993.56),0.729)
        try shot("rostrum",9.1,0,V3(413.66,6.43,995.81),V3(409.45,6.46,995.24),1.03)
        try shot("dial",8.03,0.13,V3(412.44,7.14,993.61),SaleRoom.dial.p,1.023)
        try shot("cold",10.8,0.14,V3(450.97,6.86,1001.56),V3(440.85,5.43,991.16))
        try shot("door",12.21,0.21,V3(433.4,6.18,1012.15),V3(427.6,6.52,1004.61))
        try shot("harbour",15.1,0.78,V3(427.3,15.88,1316.68),V3(441.3,15.02,1328.8))
        try shot("coach",18.65,0.85,V3(431.01,15.21,1315.1),V3(443.3,15,1326.4))
        try shot("bell",9.74,0.15,V3(445.39,14.8,1325.23),V3(444.58,14.41,1327.26))
        try shot("glamping",18.66,0.18,V3(-232.09,20.9,734.52),V3(-240.55,20.35,768.53))
        try shot("half",10.1,0.03,V3(-233.64,20.06,739.5),V3(-240.89,20.17,759.21))
        try shot("holiday",14.63,0.02,V3(-249,32.56,723.09),V3(-239.12,19.23,756.27),0.86)
        log("PASS • Penryn, Truro & Old Tin Road • 19 pictures")
    }
}
