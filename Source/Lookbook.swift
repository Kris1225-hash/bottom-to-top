import Foundation
import simd

// Fixed in-game plates. Run an old and a new executable with the same options.
// Each picture records the exact camera and weather used for comparison.
extension QA {
    func lookbook() throws {
        let w=g.world
        let wanted=Set(opt.read("--only").split(separator:",").map(String.init))
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray == nil ? 2:3)
        s.start()
        s.photoRequested=true
        s.ui.showHUD=false
        var positions="shot,hour,rain,clock,ex,ey,ez,tx,ty,tz,fov\n"
        func setup(_ hour:Float=15.6,_ rain:Float=0) {
            g.fresh();g.automatic=false;g.routeEnabled=false
            g.tireSpin=0;g.state.hours=hour;g.state.clock=3.21;g.state.wet=rain
        }
        func car(_ m:RoadSample,_ model:Vehicle = .hatch) {
            var car=g.state.parked.removeFirst()
            car.p=m.p;car.yaw=yawOf(m.f);car.model=model;car.color=model.paint
            g.enter(car)
        }
        func shot(_ group:String,_ name:String,_ eye:V3,_ target:V3,_ fov:Float)throws {
            guard wanted.isEmpty || wanted.contains(name) || wanted.contains(group) else {return}
            if name.hasPrefix("brass-") {
                var leg=DartLeg(47)
                leg.start(true)
                leg.aim=DartBed(20,3).point
                if name=="brass-flight" {
                    leg.send(leg.aim);leg.elapsed=DartLeg.airTime*0.486
                } else if name=="brass-wire" {
                    leg.send(.zero);leg.hit()
                } else {
                    for offset:Float in [-0.013,0,0.012] {
                        leg.send(leg.aim+V2(offset,offset*0.146));leg.hit()
                    }
                }
                g.state.darts=leg
            }
            s.view=Viewpoint(eye:eye,target:target,fov:fov)
            let scene=g.state
            positions+="\(name),\(scene.hours),\(scene.wet),\(scene.clock),\(eye.x),\(eye.y),\(eye.z),\(target.x),\(target.y),\(target.z),\(fov)\n"
            try autoreleasepool {try snap(name)}
        }
        func street(_ group:String,_ name:String,_ node:String,_ d:Float,_ hour:Float,_ rain:Float,_ e:V3,_ t:V3,_ fov:Float,_ model:Vehicle = .hatch)throws {
            setup(hour,rain)
            let m=w.place(node,d,-2)
            car(m,model)
            g.step(1/60,Control())
            func pt(_ v:V3)->V3 {w.groundPoint(m.p+right(m.f)*v.x+m.f*v.z,v.y)}
            try shot(group,name,pt(e),pt(t),fov)
        }
        try street("towns","wet-truro","truron",56,16.94,0.94,V3(2.94,1.22,-8),V3(0,1.43,2.4),0.78)
        try street("towns","truro-terraces","truron",18,10.8,0.6,V3(3,2,-9),V3(-8,3.4,15),0.85)
        try street("towns","night-milton-keynes","h6s",-51,22.67,0.22,V3(3.4,2.2,-8.4),V3(-1,2.9,8.5),0.8,.coupe)
        try street("towns","mk-grid","h5s",-21,21.72,0.57,V3(-1.3,14.5,-19),V3(0,1,38),0.88,.taxi)
        try street("towns","midlands","leicester",-88,14.2,0,V3(3,2.9,-7),V3(7.2,3,12),0.92,.van)
        try street("towns","yorkshire","don",-101,16.35,0.1,V3(-2,2,-10),V3(5.2,2.71,16),0.76,.classic)
        try street("towns","scotland","pitlochry",-45,16.3,0.61,V3(2.1,2.33,-8.8),V3(0.4,2,14),0.85,.rally)
        try street("landmarks","a9-bridge","inverness",100,10.53,0.26,V3(1.05,2.1,-8.8),V3(0,6.15,22),0.935,.rally)
        try shot("landmarks","a9-firth",V3(713,21,31305),V3(800,12,31398),0.617)
        for (file,x,z,dx,dz) in [("antrim",Float(-7594),Float(10268),Float(-46),Float(-13)),("orkney",-15342,35800,54,12)] {
            setup(16.21,0.33)
            let p=V2(x,z),f=unit(V2(dx,dz))
            car(RoadSample(p:p+f*8,f:f,s:0),.classic)
            try shot("towns",file,w.groundPoint(p,2.6),w.groundPoint(p+f*19,3.1),0.89)
        }
        for v in Vehicle.allCases {
            setup(15.21)
            let m=w.place("lizard",36,-1.54),base=w.groundPoint(m.p)
            car(m,v)
            g.state.steer = -0.17
            let size=max(v.length*0.228,v.height*0.535)
            let front=base+V3(-3.53,1.66,3.88)*size
            let rear=base+V3(3.82,1.52,-3.93)*size
            for (side,point) in [("front",front),("rear",rear)] {
                try shot("cars","car-\(v.rawValue)-\(side)",point,base+up*v.height*0.48,0.61)
            }
        }
        setup(14.81)
        let home=V2(-3.54,17.3)
        g.state.pos=home;g.state.yaw=0.49
        g.state.parked.removeFirst()
        g.state.velocity=V2(0.3,1.22);g.state.stepPhase=1.9
        try shot("people","courier",w.groundPoint(home+V2(2.13,2.54),1.34),w.groundPoint(home,0.96),0.708)
        try shot("people","rucksack",w.groundPoint(home+V2(-0.41,-3.51),1.14),w.groundPoint(home,0.94),0.68)
        for (idx,k) in [-3,-2,-1,1,2,3].enumerated() {
            let u=Float(k)
            let p=home+V2(u*1.15,0.34*abs(u))
            let actor=Walker(ref:LaneRef(id:0),s:0,p:p,yaw:0.1-u*0.17,phase:Float(idx)*2.06,pace:1.21,timer:10,clothing:idx*7+3,side:1,height:1+0.07*cos(u*3))
            g.people.append(actor)
        }
        try shot("people","characters",w.groundPoint(home+V2(0.3,7.6),1.38),w.groundPoint(home,0.9),0.694)
        func landmark(_ name:String,_ p:V2,_ e:V3,_ h:Float,_ fov:Float) throws {
            setup(16.19)
            g.state.pos=p+V2(0,-7)
            let base=w.groundPoint(p)
            try shot("landmarks",name,base+e,base+up*h,fov)
        }
        // This camera looked across the old grade transition. Keep the
        // pre-art world-space pose after smoothing the town boundary.
        setup(16.19)
        g.state.pos=V2(17,-20)
        try shot("landmarks","lizard-light",V3(0,16.874578,19),V3(17,23.074577,-13),0.864)
        try landmark("dunnet-light",V2(1417,36325),V3(-19,3.4,-32),11.9,0.86)
        try landmark("tide-fm",w.nodes["surf1"]!+V2(0,23),V3(8,3.3,-18),3.2,0.664)
        // Fixed street-level studies also work in the pre-art executable.
        // Keep the camera independent of the lot order, roof bounds and LOD.
        if !wanted.isEmpty {
            func study(_ name:String,_ x:Float,_ z:Float,_ angle:Float,_ range:Float,_ h:Float,
                       _ lateral:Float=3.7,_ raised:Float=2.25,_ fov:Float=0.76,_ hour:Float=14.96) throws {
                guard wanted.contains("studies") || wanted.contains(name) else {return}
                setup(hour)
                let q=V2(x,z),r=Basis(v3(q,grade(z)),angle)
                let eye=r.at(V3(lateral,raised,range))
                g.state.pos=xz(eye)+dir(angle)*4.5
                try shot("studies",name,eye,r.at(V3(0,h,0)),fov)
            }
            // These views are in world space so changes to topography can
            // be measured against exactly the same horizon and road line.
            func vista(_ name:String,_ eye:V3,_ target:V3,_ lens:Float,_ hour:Float=15.1,_ rain:Float=0)throws {
                guard wanted.contains("studies") || wanted.contains(name) else {return}
                setup(hour,rain)
                g.state.pos=xz(eye)+unit(xz(eye-target))*4.5
                try shot("studies",name,eye,target,lens)
            }
            for (index,part) in ["courier","dock","town","mix","satchel"].enumerated() {
                for side in [false,true] {
                    let name=(side ? "profile-":"face-")+part
                    guard wanted.contains("studies") || wanted.contains(name) else {continue}
                    setup(14.92)
                    g.state.parked.removeFirst()
                    g.state.pos=index==0 ? home:home+V2(1,-6)
                    g.state.yaw=0.34
                    if index>0 {
                        g.people=[Walker(ref:LaneRef(id:0),s:0,p:home,yaw:0.34,phase:1.42,pace:0,timer:10,clothing:[0,12,5,10,3][index],side:1,height:1)]
                    }
                    let face=Basis(w.groundPoint(home),0.34)
                    let offset=side ? V3(-1.32,1.579,0.499):V3(0.349,1.657,1.487)
                    try shot("studies",name,face.at(offset),face.at(V3(0,index==0 ? 1.608:1.586,0.032)),0.371)
                }
            }
            try vista("creeler",V3(580.03,5,31506.83),V3(595.42,2.86,31516.15),0.515,14.48)
            try vista("bowline",V3(585.95,6.3,31520.74),V3(591.52,2.72,31517.2),0.812,15.75)
            try vista("potwinch",V3(602.7,5.76,31519.79),V3(597.29,1.86,31515.04),0.783,10.55)
            try vista("lightkeeper",V3(585.89,2.47,31497.88),V3(596.41,3.52,31516.02),0.501,21.66)
            try vista("quayboats",V3(520.84,5.7,31516.84),V3(582.9,3.75,31520.57),0.388,10.68)
            try vista("shorefleet",V3(660.51,5.49,31512.43),V3(622.4,4,31514.23),0.437,16.83)
            try vista("boatdeck",V3(634.04,8.02,31503.29),V3(641.01,2.42,31510.06),0.759,8.05)
            try vista("drift",V3(649.84,1.15,31500.68),V3(641,2.76,31509.95),0.71,18.65)
            try vista("marker",V3(540.28,3.55,31518.83),V3(553.8,2.47,31521.77),0.681,16.48)
            try vista("pots",V3(583.34,5.28,31527.3),V3(581.95,4.22,31524.95),0.642,16.13)
            try vista("fishboxes",V3(594.11,5.89,31525.63),V3(592.44,4.42,31523.38),0.656,15.9)
            try vista("lifering",V3(639.6,5.46,31520.32),V3(638.1,4.82,31517.28),0.693,12.2)
            try vista("drying",V3(577.7,5.11,31529.7),V3(578.71,4.8,31525.42),0.574,15.43)
            try vista("fishshed",V3(589.3,5.48,31524.69),V3(569.37,5.05,31526.5),0.688,17.33)
            try vista("boxeswide",V3(584.63,5.74,31533.38),V3(595.26,5.4,31522.43),0.51,15.15)
            try vista("endbench",V3(622.22,5.63,31522.78),V3(614.96,4.94,31520.41),0.677,14.62)
            try vista("duskfleet",V3(600.74,5.5,31530.19),V3(581.41,5.01,31524.48),0.661,19.31)
            try vista("pavement",V3(549.46,5.46,31530.35),V3(605.3,5,31522.1),0.491,15.17)
            try vista("workfront",V3(653.9,5.44,31513.86),V3(615.32,5,31521.03),0.517,8.6)
            try vista("ferrylobby",V3(608.7,5.549,31529.4),V3(611.47,5.289,31535.09),0.912,15.56)
            try vista("oldferry",V3(611.57,5.459,31526.92),V3(610.34,5.759,31535.2),0.748,21.5)
            try vista("threshold",V3(610.58,5.589,31533.44),V3(611.96,5.419,31538.18),1.083,15.18)
            try vista("frontroom",V3(616.9,5.639,31534.54),V3(610.41,5.259,31539.73),1.017,11.7)
            try vista("quietroom",V3(605.15,5.559,31535.91),V3(612.61,5.209,31538.35),0.912,21.2)
            try vista("barview",V3(607.89,5.479,31540.46),V3(611.85,5.279,31535.93),0.936,16)
            try vista("backwall",V3(617.66,5.489,31537.96),V3(610.95,5.489,31534.45),1.025,19.5)
            try vista("barwindow",V3(608.87,5.719,31538.72),V3(606.63,5.589,31534.45),0.8,14.12)
            try vista("frontsea",V3(610.81,5.399,31535.82),V3(610.01,5.499,31532.02),0.937,14.86)
            try vista("publicbar",V3(612.6,5.649,31536.76),V3(615.28,5.209,31540.54),0.861,15.64)
            try vista("barface",V3(613.6,5.329,31538.46),V3(615.25,5.229,31540.55),0.963,21.47)
            try vista("snug",V3(613.68,5.609,31538.87),V3(615.3,4.939,31534.91),0.749,14.47)
            try vista("greenlamp",V3(612.52,5.849,31536.64),V3(614.75,6.269,31537.79),0.707,21.66)
            try vista("dartcase",V3(607.65,5.469,31538.46),V3(605.18,5.649,31540.61),0.51,17.49)
            try vista("oche",V3(609.28,5.629,31539.98),V3(605.23,5.649,31540.53),0.586,21.51)
            try vista("doubletop",V3(607.59,5.609,31540.26),V3(605.21,5.649,31540.58),0.362,14.52)
            try vista("halfmodel",V3(608.4,5.639,31539.98),V3(608.71,5.719,31542.54),0.624,14.75)
            try vista("oldwheel",V3(609.74,5.279,31540.63),V3(611.03,5.719,31542.21),0.595,15.45)
            try vista("waybill",V3(606.99,5.589,31541.19),V3(606.54,5.719,31542.9),0.837,16.17)
            try vista("tidewall",V3(612,5.499,31537.04),V3(608.36,5.439,31542.07),0.615,14.13)
            try vista("dartshall",V3(611.3,5.429,31536.95),V3(607.05,5.309,31540.61),0.718,19.56)
            try vista("snook",V3(607.72,5.159,31539.34),V3(606.24,4.959,31536.32),0.807,15.66)
            try vista("quaybooth",V3(605.04,5.069,31536.27),V3(607.02,5.049,31536.35),0.894,16.21)
            try vista("highseat",V3(612.55,5.149,31536.86),V3(615.26,4.541,31538.63),0.702,13.3)
            try vista("pubtable",V3(613.77,5.529,31536.77),V3(616.5,4.959,31538.55),0.662,21.7)
            try vista("isla",V3(607.87,5.549,31538.79),V3(610.42,5.249,31541.14),0.61,15.72)
            try vista("sailor",V3(617.22,5.359,31537.38),V3(614.86,5.169,31540.21),0.689,14.44)
            try vista("lastcall",V3(606.14,5.499,31539.46),V3(615.38,5.389,31537.59),0.559,20.48)
            try vista("face-isla",V3(609.03,5.516,31540.77),V3(610.42,5.509,31541.15),0.334,16.32)
            try vista("face-isla-side",V3(610.55,5.415,31539.87),V3(610.35,5.519,31541.1),0.353,11.15)
            try vista("face-barkeep",V3(614.75,5.539,31539.18),V3(615.43,5.569,31540.71),0.339,16.51)
            try vista("face-seat",V3(616.65,5.595,31539.58),V3(615.26,5.42,31538.78),0.337,15.59)
            try vista("brass-tip",V3(605.51,5.899,31540.15),V3(605.21,5.75,31540.58),0.392,17.15)
            try vista("brass-wire",V3(605.59,5.573,31540.34),V3(605.25,5.649,31540.58),0.428,17.15)
            try vista("brass-flight",V3(606.8,5.799,31539.75),V3(606.28,5.7,31540.35),0.352,17.15)
            try vista("brass-case",V3(607.22,5.799,31540.05),V3(605.2,5.658,31540.58),0.536,17.15)
            try vista("kitchen-granite",V3(239.30493,12.423173,1202.3328),V3(241.68018,12.466124,1191.8403),0.8036,13.46,0)
            try vista("backlane-granite",V3(240.62396,16.143173,1212.15),V3(241.68018,13.119067,1191.8403),0.7049,17.21,0.74)
            try vista("lamplit-granite",V3(2689.553,36.209145,3914.841),V3(2691.7854,35.913876,3904.2996),0.8033,21.83,0.16)
            try vista("kitchen-harbour",V3(418.09457,16.87361,1384.3859),V3(404.15942,17.19017,1387.694),0.8034,13.46,0)
            try vista("backlane-harbour",V3(282.769,16.887222,1244.6162),V3(304.9249,14.264942,1229.4467),0.7089,17.21,0.74)
            try vista("lamplit-harbour",V3(2227.562,18.6123,3134.2815),V3(2219.9202,19.028559,3122.1365),0.8033,21.83,0.16)
            try vista("kitchen-inn",V3(-41.496803,14.465764,19.654997),V3(-26.7,14.719764,15.999999),0.8035,13.46,0)
            try vista("backlane-inn",V3(-53.0925,18.185764,27.559998),V3(-26.7,15.427764,15.999999),0.7090,17.21,0.74)
            try vista("lamplit-inn",V3(4900.5806,18.746395,13298.973),V3(4886.578,19.353214,13302.789),0.8030,21.83,0.16)
            try vista("kitchen-brick",V3(5163.3394,20.087223,10966.208),V3(5175.6216,20.448862,10963.675),0.8033,13.46,0)
            try vista("backlane-brick",V3(4490.8887,20.324038,6616.4155),V3(4486.7383,17.591375,6639.6997),0.7077,17.21,0.74)
            try vista("lamplit-brick",V3(4490.9937,16.604038,6627.9346),V3(4486.7383,16.878134,6639.6997),0.8034,21.83,0.16)
            try vista("kitchen-grit",V3(4903.067,21.819778,15632.009),V3(4901.181,20.204237,15619.58),0.7977,13.46,0)
            try vista("backlane-grit",V3(4908.685,23.607677,15642.13),V3(4901.181,20.928556,15619.58),0.7079,17.21,0.74)
            try vista("lamplit-grit",V3(4771.6763,44.926796,16885.209),V3(4759.536,45.144028,16888.396),0.8035,21.83,0.16)
            try vista("kitchen-harl",V3(1598.8472,27.133938,23840.566),V3(1586.3456,27.524075,23841.164),0.8032,13.46,0)
            try vista("backlane-harl",V3(1609.4438,30.85394,23836.035),V3(1586.3456,28.267588,23841.164),0.7081,17.21,0.74)
            try vista("lamplit-harl",V3(1977.5731,35.1596,24567.06),V3(1973.8297,34.615326,24579.041),0.8029,21.83,0.16)
            try vista("kitchen-croft",V3(1390.6016,31.440002,33614.78),V3(1394.1487,30.695803,33624.22),0.7856,13.46,0)
            try vista("backlane-croft",V3(1384.636,35.160004,33608.195),V3(1394.1487,31.143404,33624.22),0.6974,17.21,0.74)
            try vista("lamplit-croft",V3(2022.0754,44.68617,26007.584),V3(2012.2043,43.94197,26005.535),0.7863,21.83,0.16)
            try vista("kitchen-linen",V3(-7280.1,29.805935,10329.313),V3(-7276.3643,30.166292,10341.308),0.8033,13.46,0)
            try vista("backlane-linen",V3(-7287.175,33.52465,10320.163),V3(-7276.3643,30.902372,10341.308),0.7081,17.21,0.74)
            try vista("lamplit-linen",V3(-7372.45,19.65031,11070.51),V3(-7366.785,18.845922,11081.632),0.8021,21.83,0.16)
            try vista("kitchen-island",V3(-15498.348,25.185104,35792.465),V3(-15498.106,24.440903,35782.387),0.7850,13.46,0)
            try vista("backlane-island",V3(-15495.279,28.905104,35800.785),V3(-15498.106,24.888504,35782.387),0.6974,17.21,0.74)
            try vista("lamplit-island",V3(-15510.734,25.384678,35787.39),V3(-15510.51,24.640478,35777.31),0.7877,21.83,0.16)
            try vista("scots",V3(1432.6089,58.175056,29183.477),V3(1437.2288,62.8758,29172.06),0.9676919,16.74)
            try vista("old-pine",V3(1636.5752,51.08197,29441.44),V3(1619.6061,55.469444,29445.615),0.99886906,10.8)
            try vista("larch",V3(1015.0673,116.43815,27823.465),V3(1001.85223,120.18032,27817.703),0.99715704,11.5)
            try vista("loch-larch",V3(1301.1934,71.323975,28633.525),V3(1291.4922,73.86867,28620.717),1.0142211,15.37)
            try vista("birch",V3(1498.8599,57.450806,29230.943),V3(1506.2274,60.253895,29221.404),1.0024527,10.48)
            try vista("silver",V3(956.918,26.400816,30704.367),V3(964.8809,28.621525,30714.727),1.0126652,17.2)
            try vista("rowan",V3(1069.8076,60.530582,29060.684),V3(1062.5593,64.16981,29068.357),0.9774891,16.78)
            try vista("berries",V3(1121.6805,44.858517,30503.307),V3(1114.7428,46.95772,30498.018),1.0009586,10.5)
            try vista("shop-lastcup",V3(5421.943,16.725,8566.443),V3(5416.612,16.655,8567.363),0.818,12.21,0)
            try vista("shutters-lastcup",V3(5422.623,16.565,8569.183),V3(5416.612,16.705,8567.363),0.735,22.65,0.57)
            try vista("inside-lastcup",V3(5418.652,16.935,8564.9461),V3(5416.272,16.48,8565.7861),0.86,20.8,0.21)
            try vista("stock-lastcup",V3(5418.952,16.945,8569.7899),V3(5416.272,16.6425,8568.9399),0.87,14.2,0)
            try vista("shop-secondspin",V3(5421.943,16.725,8580.255),V3(5416.612,16.655,8581.175),0.818,12.21,0)
            try vista("shutters-secondspin",V3(5422.623,16.565,8582.995),V3(5416.612,16.705,8581.175),0.735,22.65,0.57)
            try vista("inside-secondspin",V3(5418.652,16.935,8578.7581),V3(5416.272,16.48,8579.5981),0.86,20.8,0.21)
            try vista("stock-secondspin",V3(5418.952,16.945,8583.6019),V3(5416.272,16.6425,8582.7519),0.87,14.2,0)
            try vista("shop-freehub",V3(5438.4784,16.732,8569.039),V3(5443.706,16.662,8568.119),0.818,12.21,0)
            try vista("shutters-freehub",V3(5437.7984,16.572,8566.299),V3(5443.706,16.712,8568.119),0.735,22.65,0.57)
            try vista("inside-freehub",V3(5441.666,16.942,8570.3942),V3(5444.046,16.487,8569.5542),0.86,20.8,0.21)
            try vista("stock-freehub",V3(5441.366,16.952,8565.8338),V3(5444.046,16.6495,8566.6838),0.87,14.2,0)
            try vista("h6-arcade",V3(5428.75,17.03,8554.1),V3(5415.8,17.36,8573.3),0.842,22.63,0.74)
            try vista("v6-arcade",V3(5438.94,16.87,8576.51),V3(5444.5,17.52,8566.77),0.891,21.18,0.64)
            try vista("midsummer",V3(5427.2,19.8,8597.6),V3(5430.7,17.925,8569.7),0.78,20.21,0.54)
            try vista("arcade-roof",V3(5427.1,20.86,8554.56),V3(5413.5,23.62,8577.6),0.78,21.42,0.33)
            try vista("blade-lastcup",V3(5420.068,17.725,8574.635),V3(5418.428,19.455,8570.275),0.627,22.5,0.58)
            try vista("reverse-lastcup",V3(5420.068,17.725,8565.915),V3(5418.428,19.455,8570.275),0.627,13.9,0)
            try vista("blade-secondspin",V3(5420.068,17.725,8585.535),V3(5418.428,19.455,8581.175),0.627,22.5,0.58)
            try vista("reverse-secondspin",V3(5420.068,17.725,8576.815),V3(5418.428,19.455,8581.175),0.627,13.9,0)
            try vista("blade-freehub",V3(5440.246,17.732,8575.078),V3(5441.886,19.462,8570.718),0.627,22.5,0.58)
            try vista("reverse-freehub",V3(5440.246,17.732,8566.358),V3(5441.886,19.462,8570.718),0.627,13.9,0)
            try vista("avenue-truro",V3(457.5907,14.7923,1308.0122),V3(461.87476,16.5323,1315.5203),0.958,14.52,0)
            try vista("pool-truro",V3(462.6562,14.4023,1307.6476),V3(461.87476,15.5723,1315.5203),0.81,21.48,0.67)
            try vista("grate-truro",V3(460.6878,14.5423,1313.603),V3(461.87476,13.6623,1315.5203),0.744,15.62,0.13)
            try vista("avenue-mk-south",V3(5400.0467,16.8153,7968.9201),V3(5394.297,18.5553,7975.375),0.958,14.52,0)
            try vista("pool-mk-south",V3(5402.0078,16.4253,7973.6048),V3(5394.297,17.5953,7975.375),0.81,21.48,0.67)
            try vista("grate-mk-south",V3(5395.7356,16.5653,7973.6386),V3(5394.297,15.6853,7975.375),0.744,15.62,0.13)
            try vista("avenue-coffee",V3(5427.774,16.6549,8561.235),V3(5419.444,18.3949,8563.545),0.958,14.52,0)
            try vista("pool-coffee",V3(5426.884,16.2649,8566.235),V3(5419.444,17.4349,8563.545),0.81,21.48,0.67)
            try vista("avenue-v6-lime",V3(5432.1514,16.6575,8560.853),V3(5440.4814,18.3975,8558.543),0.958,14.52,0)
            try vista("pool-v6-lime",V3(5433.0414,16.2675,8555.853),V3(5440.4814,17.4375,8558.543),0.81,21.48,0.67)
            try vista("avenue-arcades",V3(5432.4156,16.8037,8579.772),V3(5440.7456,18.5437,8577.462),0.958,14.52,0)
            try vista("pool-arcades",V3(5433.3056,16.4137,8574.772),V3(5440.7456,17.5837,8577.462),0.81,21.48,0.67)
            try vista("grate-arcades",V3(5438.5956,16.5537,8578.142),V3(5440.7456,15.6737,8577.462),0.744,15.62,0.13)
            try vista("avenue-belfast",V3(-7874.7834,33.3901,10083.4004),V3(-7882.7183,35.1301,10086.83),0.958,14.52,0)
            try vista("pool-belfast",V3(-7874.9799,33.0001,10088.4752),V3(-7882.7183,34.1701,10086.83),0.81,21.48,0.67)
            try vista("grate-belfast",V3(-7880.6817,33.1401,10085.8618),V3(-7882.7183,32.2601,10086.83),0.744,15.62,0.13)
            try vista("avenue-leeds",V3(4622.7645,14.8565,15159.9738),V3(4614.125,16.5965,15159.683),0.958,14.52,0)
            try vista("pool-leeds",V3(4620.4179,14.4665,15164.4778),V3(4614.125,15.6365,15159.683),0.81,21.48,0.67)
            try vista("grate-leeds",V3(4616.38,14.6065,15159.6781),V3(4614.125,13.7265,15159.683),0.744,15.62,0.13)
            try vista("yard-herbpair-granite",V3(7.2747,11.5095,1003.9656),V3(6.3812,11.1723,1005.4253),0.74,10,0)
            try vista("yard-wheelie-granite",V3(11.8139,11.8835,1007.0555),V3(9.4339,11.4423,1008.1119),0.74,13.5,0.75)
            try vista("yard-logshed-inn",V3(41.7153,10.5379,1077.2015),V3(42.1954,9.8327,1074.0035),0.74,16.25,0)
            try vista("yard-herbpair-inn",V3(97.7315,9.7009,1105.6043),V3(98.8983,9.3637,1104.3523),0.74,11.8,0)
            try vista("yard-airer-granite",V3(129.2043,10.4145,1064.0165),V3(128.5431,9.7093,1067.182),0.74,10,0)
            try vista("yard-wheelie-inn",V3(262.2048,10.671,1153.0985),V3(260.2338,10.2298,1154.8),0.74,13.5,0)
            try vista("yard-wheelie-harbour",V3(272.7993,11.3816,1216.5611),V3(273.2815,10.9404,1214.0023),0.74,16.25,0.75)
            try vista("yard-herbpair-harbour",V3(308.2771,11.4133,1234.4599),V3(309.4947,11.0761,1233.2573),0.74,11.8,0)
            try vista("yard-airer-harbour",V3(329.4985,11.4616,1176.7759),V3(327.6154,10.7564,1179.405),0.74,10,0)
            try vista("yard-wheelie-brick",V3(3297.0367,40.5933,4436.2469),V3(3294.6123,40.1521,4435.297),0.74,13.5,0)
            try vista("yard-herbpair-brick",V3(3294.7294,40.2368,4445.5802),V3(3293.0925,39.8996,4446.0796),0.74,16.25,0)
            try vista("yard-airer-brick",V3(4101.6811,35.3813,4796.8647),V3(4104.664,34.6761,4795.6157),0.74,11.8,0.75)
            try vista("yard-herbpair-linen",V3(-7843.0607,34.3347,9958.5225),V3(-7842.9375,33.9975,9960.2295),0.74,10,0)
            try vista("yard-airer-linen",V3(-7438.052,35.7612,9975.5722),V3(-7437.3457,35.056,9978.728),0.74,13.5,0)
            try vista("yard-wheelie-linen",V3(-7849.3604,33.1855,9993.5687),V3(-7849.0107,32.7443,9996.149),0.74,16.25,0)
            try vista("yard-logshed-grit",V3(5009.3321,28.455,12913.476),V3(5011.838,27.7498,12915.52),0.74,11.8,0)
            try vista("yard-herbpair-grit",V3(5011.2227,27.8171,12913.1752),V3(5012.934,27.4799,12913.194),0.74,10,0.75)
            try vista("yard-wheelie-grit",V3(4550.8992,32.0461,14316.6772),V3(4553.038,31.6049,14315.192),0.74,13.5,0)
            try vista("yard-airer-grit",V3(4709.5322,15.753,15022.8331),V3(4706.585,15.0478,15021.502),0.74,16.25,0)
            try vista("yard-logshed-harl",V3(1681.228,13.5817,20286.9472),V3(1682.6934,12.8765,20289.83),0.74,11.8,0)
            try vista("yard-herbpair-harl",V3(1684.3132,12.9445,20286.1417),V3(1685.8958,12.6073,20286.793),0.74,10,0)
            try vista("yard-wheelie-harl",V3(2292.9745,13.7044,20341.9037),V3(2294.4775,13.2632,20344.03),0.74,13.5,0.75)
            try vista("yard-airer-harl",V3(2351.8136,13.5336,20268.0162),V3(2354.994,12.8284,20268.602),0.74,16.25,0)
            try vista("yard-wheelie-croft",V3(2166.5851,32.4613,25549.9571),V3(2169.006,32.0201,25550.916),0.74,11.8,0)
            try vista("yard-herbpair-croft",V3(2160.6802,30.3097,25513.5689),V3(2160.6458,29.9725,25515.28),0.74,10,0)
            try vista("yard-logshed-croft",V3(2149.9725,31.9671,25553.1527),V3(2151.6697,31.2619,25550.4),0.74,13.5,0)
            try vista("yard-airer-croft",V3(2227.0295,29.9884,25491.3305),V3(2228.9983,29.2832,25493.896),0.74,16.25,0.75)
            try vista("yard-logshed-island",V3(-14875.9671,13.6998,32020.5352),V3(-14877.353,12.9946,32023.457),0.74,11.8,0)
            try vista("yard-herbpair-island",V3(-14859.2733,12.9261,32023.322),V3(-14859.182,12.5889,32025.031),0.74,10,0)
            try vista("yard-airer-island",V3(-14922.9793,12.3306,32088.1522),V3(-14919.746,11.6254,32088.21),0.74,13.5,0)
            try vista("yard-wheelie-island",V3(-14879.4567,12.0684,32092.687),V3(-14882.002,11.6272,32093.236),0.74,16.25,0)
            try vista("plover-side",V3(5438.82,16.11,8568.21),V3(5441.71,15.68,8568.1),0.63,14.55,0)
            try vista("plover-bell",V3(5440.67,16.46,8569.16),V3(5441.66,16.16,8568.52),0.51,11.62,0)
            try vista("plover-rack",V3(5439.67,16.2,8565.96),V3(5441.69,15.81,8567.9),0.6,14.55,0)
            try vista("plover-fork",V3(5439.88,16.27,8570),V3(5441.65,15.78,8568.28),0.65,17.2,0)
            try vista("plover-alloy",V3(5442.95,15.75,8566.91),V3(5441.76,15.61,8567.93),0.79,15.95,0)
            try vista("plover-freehub",V3(5435.15,16.72,8570.45),V3(5442.2,16.53,8568.78),0.75,22.25,0.84)
            try vista("plover-v6",V3(5435.54,16.36,8557.71),V3(5440.17,16.83,8569.66),0.72,17.23,0)
            try vista("plover-crossroad",V3(5421.54,16.77,8550.02),V3(5442.24,16.45,8568.21),0.38,14.59,0)
            try vista("kessock-west",V3(783,16,31341),V3(611,10,31548),0.62,11.27)
            try vista("bankview",V3(706,58,31445),V3(627,6,31534),0.85,16.05)
            try vista("shore-end",V3(544,6.4,31519.7),V3(614,5.67,31530),0.465,15.52)
            try vista("ferryinn",V3(621.58,6.78,31511.2),V3(612,7.55,31536.4),0.537,15.55)
            try vista("netloft",V3(549.9,7.5,31519.6),V3(538.2,6.26,31548.3),0.439,16.56)
            try vista("firthhome",V3(601.18,6.4,31514.4),V3(591.1,6.6,31539.35),0.502,14.75)
            try vista("oldpier",V3(605,4.95,31497),V3(601,6.6,31538.9),0.725,19.72)
            try vista("oldquay",V3(651.2,6.5,31508.23),V3(596,5.48,31533.6),0.491,17.61)
            try vista("ferrylane",V3(751.14,14.21,31582.56),V3(710.23,12.76,31576.62),0.805,15.23)
            try vista("seaward",V3(692.5,23.42,31555.12),V3(683.6,5.78,31519.38),0.875,15.25)
            try vista("shore-night",V3(571,6.25,31517.15),V3(609.1,7.8,31538),0.548,21.94)
            try vista("kessock-east",V3(689.1,5.17,31482),V3(821,19.86,31397),0.587,18.12)
            try vista("a9-north",V3(778.25,14.16,31518.16),V3(758,16.54,31584),0.849,14.16)
            try vista("rackwax",V3(366.51,16.69,1423.07),V3(365.75,16.65,1419.36),0.715,15.22)
            try vista("racktime",V3(356.64,16.70,1429.01),V3(357.28,16.66,1432.69),0.689,14.96)
            try vista("rackbread",V3(358.46,16.82,1423.11),V3(357.27,16.68,1419.26),0.687,16.62)
            try vista("rackrose",V3(364.92,16.79,1428.91),V3(365.75,16.66,1432.58),0.739,18.43)
            try vista("recordfair",V3(364.65,16.68,1425.12),V3(365.68,16.51,1421.62),0.797,15.21)
            try vista("record-deck",V3(367.46,16.93,1422.52),V3(366.94,16.255,1421.62),0.661,16.15)
            try vista("escapement",V3(358.06,16.78,1426.63),V3(357.35,16.47,1430.38),0.748,15.08)
            try vista("pasties",V3(358.42,16.71,1424.48),V3(357.25,16.51,1421.64),0.946,16.8)
            try vista("posies",V3(364.49,16.68,1427.12),V3(365.67,16.56,1430.38),0.848,14.07)
            try vista("market-day",V3(367.95,17.07,1426.82),V3(359.15,16.74,1424.82),1.197,13.42)
            try vista("traders",V3(362.94,16.94,1428.47),V3(357.48,16.56,1422.49),1.071,16.20)
            try vista("coinage",V3(386.32,16.95,1418.32),V3(368.12,19.59,1426.32),0.728,14.55)
            try vista("marketclock",V3(374.54,19.06,1423.98),V3(369.50,21.23,1426),0.568,10.18)
            try vista("coinage-night",V3(380.56,16.83,1438.77),V3(368.4,19.81,1426.10),0.852,21.12)
            try vista("marketdoor",V3(371.56,16.83,1426.25),V3(357.36,17.21,1426),1.04,17.84)
            try vista("markettruss",V3(367.52,16.84,1422.69),V3(358.85,20.09,1427.87),0.982,15.4)
            try vista("coinage-aisle",V3(367.41,16.72,1426.37),V3(357.44,17.12,1425.75),1.072,14.34)
            try vista("coinage-lane",V3(366.72,16.74,1416.86),V3(359.02,16.8,1417.53),0.902,15.2)
            try vista("coinage-dusk",V3(367.88,16.88,1426),V3(359.74,17.81,1426),1.026,21.2)
            try vista("alleyshop",V3(361.52,16.63,1416.33),V3(361.39,17.09,1428.32),0.962,12.3)
            try vista("wallbasket",V3(372.7,16.83,1402.47),V3(370.52,17.56,1401.13),0.72,14.65)
            try vista("sillblooms",V3(372.97,17.41,1405.93),V3(370.27,18.044,1404.41),0.64,14.65)
            try vista("townpot",V3(372.91,15.73,1399.56),V3(371.56,15.39,1401.25),0.666,14.65)
            try vista("greengrocer",V3(379.64,16.62,1414.73),V3(370.03,16.96,1410.67),0.706,15.85)
            try vista("fruitwindow",V3(373.01,16.19,1412.01),V3(370.11,16.14,1412.51),0.837,14.4)
            try vista("pearsign",V3(371.7,17.11,1404.14),V3(370.77,17.97,1407.47),0.627,16.27)
            try vista("sunblind",V3(375,16.88,1416.88),V3(370.67,17.41,1412.73),0.617,14.68)
            try vista("truro-walk",V3(372.58,16.40,1401.37),V3(372.15,16.36,1423.43),1.026,15.6)
            try vista("evening-shop",V3(376.56,16.59,1407.45),V3(370.17,16.96,1412.77),0.74,20.82)
            try vista("cordyline",V3(-22487.5,9.14,2294.38),V3(-22500,10.56,2304),0.705,15.25)
            try vista("harakeke",V3(-22488.73,7.05,2291.7),V3(-22488,7.34,2294.93),0.655,15.25)
            try vista("agapanthus",V3(-22497.03,7.92,2306),V3(-22498.451,7.89,2309.17),0.719,15.25)
            try vista("receiver",V3(-22492.87,8.83,2325.94),V3(-22494,8.38,2328.77),0.725,14.1)
            try vista("listener",V3(-22081.77,1.12,1644.9),V3(-22079,1.17,1641),0.72,15.6)
            try vista("sound-watch-call",V3(-22191.86,3.98,1178.7),V3(-22187.73,2.89,1181.86),0.72,15.27)
            try vista("watch-house",V3(-22501.75,11.18,2307),V3(-22494,11.85,2325.4),0.686,15.27)
            try vista("watch-hall",V3(-22493.62,8.91,2318.1),V3(-22494,9.96,2327),0.875,15.14)
            try vista("pilot-bow",V3(-22173.45,1.52,1187.53),V3(-22178.23,0.99,1181),0.605,15.3)
            try vista("pilot-motor",V3(-22173.5,2.68,1174.24),V3(-22178.23,0.91,1181),0.657,14.4)
            try vista("slip",V3(-22191.43,3.67,1180.68),V3(-22180.79,1.42,1181),0.73,16.3)
            try vista("light-perch",V3(542,5.2,957),V3(536,3.73,968),0.764,16.48)
            try vista("first-can",V3(551,1.12,921),V3(547,0.89,925),0.683,16.13)
            try vista("fishing-boat",V3(563.1,2.76,954.99),V3(556,0.55,957),0.59,12.95)
            try vista("penryn-steps",V3(528,4.6,981),V3(512.88,2.25,981.87),0.814,15.72)
            try vista("tresco-pier",V3(-22471,7.22,2188),V3(-22496,2.83,2220),0.813,15.21)
            try vista("tresco-walk",V3(-22494.43,3,2212),V3(-22494,5.61,2260),0.734,15.8)
            try vista("hugh-florist",V3(-22095.72,11.36,1077.34),V3(-22102.21,10.53,1088.5),0.579,15.16)
            try vista("air-office",V3(-21238.71,20.24,672.61),V3(-21232.84,19.33,683.48),0.595,14.53)
            try vista("air-cart",V3(-21227.48,19.08,680.43),V3(-21230.12,18.61,682.82),0.553,14.53)
            try vista("flower-orders",V3(-22102.42,10.6,1085.27),V3(-22102.06,10.28,1088.54),0.576,16.07)
            try vista("post-flight",V3(-21251.3,23.67,606.3),V3(-21241.2,22.05,592.28),0.59,14.87)
            try vista("post-tail",V3(-21228.4,23.77,579.4),V3(-21239.1,22.5,592),0.645,15.63)
            try vista("watch-room",V3(-21239,24.82,642.5),V3(-21264,25.95,629),0.576,15.17)
            try vista("airfield",V3(-21448,74,423),V3(-21160,20,583),0.478,14.7)
            try vista("flower-fields",V3(-21630.1,41.17,2004),V3(-21620,40.52,2025),0.493,15.73)
            try vista("glasshouse",V3(-21015.8,30.4,1697.5),V3(-21001,29.1,1707),0.554,15.4)
            try vista("paperwhites",V3(-21007.89,28.85,1706),V3(-21006.51,28.32,1706.64),0.473,15.51)
            try vista("hugh-town",V3(-22281,44,1219),V3(-22052,9,1072),0.562,15.41)
            try vista("the-strand",V3(-22135,12.44,1076),V3(-22068,13.05,1084),0.816,16.31)
            try vista("peninnis",V3(-21745,29.8,466),V3(-21803,28.95,528),0.486,16.4)
            try vista("penryn",V3(569,35.42,1002),V3(456,9,1048),0.695,15.88)
            try vista("stag",V3(1461.95,71.84,26682.02),V3(1461.43,72.09,26678.04),0.724,14.27)
            try vista("stag-profile",V3(1464.27,71.83,26681.58),V3(1461.35,72.03,26677.93),0.656,15.57)
            try vista("hind",V3(1466.07,71.87,26674.89),V3(1465.32,71.83,26678.55),0.507,14.65)
            try vista("grazing",V3(1451.31,71.36,26678.2),V3(1455.10,71.09,26677.7),0.49,16.1)
            try vista("blair-herd",V3(1445.9,71.5,26662.4),V3(1462.5,71.73,26677.1),0.531,15.65)
            try vista("old-a9",V3(1078.6,94.6,27177.3),V3(1048,94.8,27184),0.536,14.56)
            try vista("drum-herd",V3(1451.86,97.02,27246.5),V3(1426.01,96.7,27246.04),0.526,16.54)
            try vista("solway",V3(968,28,20105),V3(1190,13,20280),0.81,16.8)
            try vista("pass-of-drum",V3(1390,grade(27360)+2.7,27360),V3(1200,grade(27360)+36,27575),0.982,13.88)
            try vista("summit-south",V3(1140,grade(27620)+3.2,27620),V3(1450,112,27310),0.79,15.5)
            try vista("loch-road",V3(1020,grade(28220)+3.35,28220),V3(1190,grade(28220)+3.5,28440),0.845,15.83)
            try vista("loch-north",V3(1165,grade(28400)+66,28130),V3(1160,grade(28400)+11,28455),0.92,14.95)
            try vista("loch-east",V3(1370,grade(28280)+3.57,28280),V3(1088,79,28480),0.763,16.55)
            try vista("loch-strand",V3(1092,72,28340),V3(1229,87,28441),0.774,11.45)
            try vista("forest-north",V3(1140,grade(29910)+4.32,29910),V3(1225,grade(29910)+15,30193),0.942,12.95)
            try vista("slochd",V3(1250,grade(30290)+4.42,30290),V3(1060,grade(30290)+21,30536),0.808,16.78)
            try vista("black-isle",V3(773,21,31480),V3(628,38,31836),0.78,14.36)
            try vista("helmsdale",V3(1620,grade(33620)+3.8,33620),V3(1760,36,33776),0.89,16.12)
            try vista("braes",V3(1760,grade(33960)+5.72,33960),V3(1870,22,33992),0.915,12.17)
            try vista("seaarch",V3(-100,5.2,-148),V3(-73,8.3,-89),0.582,15.87)
            try vista("lizard-arch",V3(-32,15,-30),V3(-74,8,-89),0.592,13.94)
            try vista("seastack",V3(1435,42,36403),V3(1494,14,36443),0.573,15.2)
            try vista("north-cliffs",V3(1360,19,36557),V3(1415,33,36343),0.589,15.46)
            try vista("skerry",V3(91,3.1,-118),V3(63,1.9,-98),0.584,15.95)
            try vista("mull",V3(24,18,-234),V3(5,11,-22),0.518,13.1)
            try vista("loch-rocks",V3(1178,68.4,28359),V3(1210,66.9,28331),0.636,15.6)
            try vista("the-head",V3(1572,34,36433),V3(1410,40,36316),0.64,17.16)
            try vista("south-point",V3(142,8,-102),V3(7,10,7),0.834,13.2)
            try study("entry-leeds",4925.874,15368.874,3.66419,34.8,1.34,-10.16,2.69,0.72,16.95)
            try study("river-street",4707,13559,pi,38,3.0,-12.1,11.2,0.793,16.07)
            try study("weighhouse",4681.7,13565,pi,11,3.48,-3.75,3.51,0.63,18.6)
            try study("forklift",4712.2,13564.27,-2.22,2.7,2.94,4.4,3.17,0.759,15.8)
            try study("stillage",4691.4,13564.49,pi/2,3.7,2.65,5.21,3.41,0.59,15.82)
            try study("skip",4723,13564.63,pi,5.62,2.44,2.31,4.15,0.6,17.8)
            try study("pallet",4715.02,13564.94,pi,3.52,2.33,-1.21,3.05,0.6,14.8)
            try study("breakers",4923,15369,1.96,21,2.06,-6.13,5.8,0.68,18.85)
            try study("kelham",4703,13570,pi,33.1,7.9,-4.6,4.9,0.757,17.4)
            try study("melt-shop",4703,13582,pi,11.24,4,2.07,3.46,1.314,18.8)
            try study("gantry",4703,13583.8,pi,12.63,9.12,0,6.65,1.015,13.3)
            try study("hoist",4703,13583.8,pi,3.56,9.00,-1.24,8.2,0.86,15.52)
            try study("magnet",4703,13583.8,pi,3.61,4.92,0.96,4.54,0.726,15.52)
            try study("toolchest",4697.2,13588.15,pi,2.08,2.13,-1.18,2.96,0.79,16.13)
            try study("timingarch",5425.8,8513,pi,16.2,3.1,2.54,2.04,0.711,17.65)
            try study("pennant",5421.6,8523,pi,6.2,1.85,-2.34,1.54,0.75,15.6)
            try study("granite",244.28407,1186.6475,2.676801,19.2,3.74)
            try study("harbour",397.94275,1368.175,-1.583183,18.25,4.23)
            try study("inn",-20.2,16,pi/2,22.4,4.07,-6,2.08,0.741)
            try study("brick",5600.3203,9461.758,1.9475913,18.64,3.96)
            try study("grit",4974.74,15591.45,-0.23723,19.27,4.1)
            try study("harl",1581.5294,23840.217,-1.7651865,19.26,4.16)
            try study("croft",1480.8268,27125.562,1.3446372,17,2.5)
            try study("linen",-7530.0786,10275.919,-2.8815625,21.4,4.14)
            try study("island",-15212.638,35825.37,-0.17868286,16.87,2.96)
            try study("grid",5413.1123,8511.012,pi/2,23,5.69,5.6,2.94,0.81,18.97)
            try study("forge",4703,13580,pi,35.4,5.52,9.52,4.41,0.866)
            try study("southwave",22,50,-pi/2,20.7,4.07,6.2,2.41,0.76,19.66)
            try study("callbox",-8,27,pi,3.91,1.31,-1.32,1.36,0.896)
            try study("tape",-9.9,12,pi,2.65,0.739,1.17,1.48,0.727)
            try study("workshop",-120.58305,808.5614,2.1576598,18.36,2.71,4.5,2.14,0.7)
            try study("relay",5211,8554,-pi/2,3.61,0.86,-1.67,1.75,0.64)
            try study("postcard",-118.223785,615.21533,pi-0.17400676,3.18,0.88,-0.9,1.58,0.646)
            try study("elm",373.25705,1359.3535,1.437044,9,2.73,-0.9,1.96,0.81)
            try study("pine",1249.5415,27529.49,3.4618878,17.8,6.57,6.4,2.27,0.911)
            try study("spruce",4658.0674,17039.996,2.6359522,16.7,6.2,4.63,1.75,0.92)
            try study("bentgrass",9.46,-3.98,-0.28,1.16,-0.04,-0.06,0.36,0.62)
            try study("buttercup",9.93,-3.86,0.09,0.94,-0.012,0.11,0.29,0.61)
            try study("sedge",10.43,-3.90,0.21,1.09,-0.01,0.17,0.38,0.65)
            try study("gorse",10.30,-5.04,0.09,3.43,-0.06,1.72,0.74,0.609)
            try study("heather",1411.54,36313.90,pi+0.26,3.26,0.54,-0.11,1.14,0.546)
            try study("outcrop",1415.27,36314.21,pi+0.43,5.41,0.84,-0.71,1.71,0.595)
            try study("antrim-light",-6861,12004,-0.32,35.4,11.24,11.2,3.52,0.795,17.45)
            try study("orkney-light",-14565,32310,0,32.7,11.85,-14.94,7.49,0.786,17.22)
            try study("oak",399.87265,1506.6809,4.5324454,10.4,3.22,2.2,2.03,0.829)
            try study("south-beacon",17,-13,-0.25,33.9,11.55,-13,4.37,0.84,22.75)
            try study("north-beacon",1417,36325,pi,35.4,12,17.5,4.7,0.86,23.46)
            try study("spire",-42.73001,1031.9631,0.6989794,44.6,12.85,-23.2,2.95,0.791)
            try study("endpost",7.6,4,pi,6.1,1.61,1.26,1.62,0.69,17.2)
            try study("north-post",1392,36321,pi,6.41,1.55,-2.54,1.57,0.69,16.56)
            try study("stone-circle",3858.226,4743.8965,-0.18,31.2,4.2,-13.6,11.3,0.824,17.5)
            try study("lintels",3865.4907,4755.6294,0.55439866,13.6,3.35,-4.57,1.8,0.663)
            try study("tor",1353.6776,2508.3774,0.46442047,18.8,2.12,4.62,3.41,0.665)
            try study("belfry",4604.502,6709.0176,-0.06353786,50,18.2,-18.6,6.7,0.96)
            try study("orkney-tower",-15426,35746,0.7+pi,49.83,15.18,15.83,7.1,0.84)
            try study("stronghold",4201.551,17237.28,-1.0012463,51.8,8.6,-17.6,24.07,0.759)
            try study("antrim-keep",-7241,11069,-1.3,57.8,12.1,23.6,11.83,0.777)
            try study("highland-keep",849.5284,30863.023,-0.38786474,52.6,10.4,-23.7,6.88,0.724)
            try study("grazer",5140,8680,-0.6,3.7,1.16,4.25,1.57,0.509)
            try study("herd",5124,8680,-0.04,23.5,1.84,-7.62,4.34,0.892)
            try study("aerial",-49,-6,0,38.31,14.6,11,3,0.881)
            try study("satellite",289,374,2.4,19.67,8.86,7.57,14.65,0.76)
            try study("turbine",965,1690,0.7,90,54,34,24,0.915)
            try study("crane",833,22739,0,75,29.6,31.5,2.84,0.932)
            try study("stack",-87.99078,739.0432,0.22321902,43.61,13.5,-17.1,3.44,0.863)
            try study("cooling",5174.608,11592.36,0.098255076,91,26,23,19.7,0.822)
            try study("arena",5310,8310,0,132,11.1,37,59.6,0.727,17.1)
            try study("silos",4940,13395,0,43,11.1,9.3,15.6,0.726)
            try study("kirkwall",-15431,35750,0.7+pi,45,15.34,6.9,5.1,0.802)
            try study("dartmoor",1775.8431,2976.52,1.1582029,14.84,2.39,-6.8,3.93,0.75)
            try study("bowes-gate",4201.551,17237.28,-1.0012463,30.1,6.53,6.4,2.01,0.942)
            try study("oxford-clock",4604.502,6709.0176,-0.06353786,20.36,14.26,-4.41,11.63,0.514,15.25)
            try study("kirkwall-clock",-15431,35750,0.7+pi,23.41,12.76,1.25,9.41,0.519,9.75)
            try study("pillar",-9.37,24.64,pi/2,3.17,0.95,-0.7,1.36,0.635)
            try study("bench",-12.25,19.93,pi/2,2.77,0.65,1.81,1.58,0.554)
            try study("bin",-11.15,27.85,pi,2.24,0.69,-0.81,1.14,0.62)
            try study("shelter",280.33582,1197.4697,2.666225,5.6,1.47,2.68,1.84,0.644,16.27)
            try study("barrow",324.04733,1224.1486,2.515318,4.25,1.29,-2.1,1.84,0.646,10.12)
            try study("ewe",146.44757,269.49695,1.90807,3.41,0.76,1.68,1.39,0.492,15.24)
            try study("cropping",4873.4673,14109.879,0.17433,10.78,0.57,6.94,2.14,0.278,16.65)
            try study("fivebar",3909.9978,17731.41,-2.0419314,7.16,1.25,2.83,2.45,0.602,16.86)
            try study("stile",1430.7064,2545.8765,-0.30141875,4.88,0.59,-1.98,1.54,0.56,13.06)
            try study("bale",3514.5122,4559.758,-0.1547,4.86,0.78,4.38,2.68,0.61,16.4)
            try study("cornish-fields",99,328,-0.8,85,1.8,54,32,0.788,14.56)
            try study("pasture",4442,16572,1.37,21.5,16.9,3.6,22.8,0.71,16.73)
            try study("cornwall-gate",-224.99661,697.0541,-0.16616881,7.5,1.01,3.28,2.79,0.64,17.36)
            try study("turnboard",5430,8601.48,pi,8.9,2.1,3.2,1.92,0.51,16.88)
            try study("refuge",5430,8584.64,pi,4.48,0.77,1.3,1.19,0.46,17.3)
            try study("yieldpost",5421.82,8586.3,pi,5.71,1.68,-1.32,1.84,0.68,16.92)
            try study("waypost",33.682133,238.97963,3.556023,3.36,0.58,-1.31,1.22,0.509)
            try study("zebra",381.63644,1379.998,pi-0.011538,17.7,1.33,4.07,3.26,0.68,16.43)
            try study("belisha",376.05,1377.51,pi-0.011538,5.89,1.81,-1.58,1.96,0.72,17.45)
            try study("cathedral",326,1548,pi+0.2,56.2,17.5,33.3,3.05,0.833,15.75)
            try study("wheal",-73.99078,740.0432,0.22321902,21.8,5.98,8.5,2.54,0.721,13.53)
            try study("fieldkit",-72.525,746.499,0.22321902,2.61,0.925,-0.60,1.34,0.819,13.56)
            // Compare the same interaction on the same tick, including
            // the original release in which boarding was instantaneous.
            let hips:[Float]=[0.564,0.415,1.135,0.547,0.618,0.469,0.480,1.699]
            let depth:[Float]=[-0.141,-0.207,0.899,-0.088,0.073,-0.45,-0.062,2.402]
            let latch:[Float]=[-0.327,-0.418,0.523,-0.343,-0.17,-0.79,-0.28,2.025]
            let names=["midge","vesper","parcel","marten","harbour-cab","kestrel","division","atlas"]
            for v in Vehicle.allCases {
                let i=v.rawValue
                let door=names[i]+"-boarding",seat=names[i]+"-driver"
                guard wanted.contains("studies") || wanted.contains(door) || wanted.contains(seat) else {continue}
                setup(15.42)
                let m=w.place("truron",65,-2)
                let base=Basis(v3(m.p,grade(m.p.y)+0.103),yawOf(m.f))
                let truck=v == .truck
                let k:Float=truck || v == .van ? 1.213:1
                let h=hips[i],z=depth[i]
                g.state.parked=[Parked(id:0,p:m.p,yaw:yawOf(m.f),model:v,color:v.paint)]
                g.state.pos=m.p+right(m.f)*(v.width*0.5+0.79)+m.f*(latch[i]-0.08)
                g.state.yaw=yawOf(m.f)-0.48
                g.refresh();g.toggleVehicle()
                if !g.state.driving {throw GameError.message("Boarding study could not start")}
                let tick=truck ? 37:v == .van ? 31:27
                for n in 1...86 {
                    g.step(1/60,Control())
                    if n != tick && n != 86 {continue}
                    g.state.wet=0;g.state.hours=15.42
                    g.people=[];g.traffic=[]
                    if n==tick {
                        try shot("studies",door,base.at(V3(3.33*k,h+1.12,z-2.59*k)),base.at(V3(0.61,h+0.289,z)),0.744)
                    } else {
                        try shot("studies",seat,base.at(V3(2.62,h+1.12,z+3.48)),base.at(V3(0.18,h+0.31,z)),0.536)
                    }
                }
            }
        }
        setup(16.8)
        let start=g.catalog.site("belfast").p
        car(RoadSample(p:start,f:V2(0,1),s:0),.hatch)
        g.action()
        guard let v0=g.passage else {throw GameError.message("Missing Northline crossing")}
        let f=v0.direction,side=right(f)
        g.passage?.elapsed=2.44
        try shot("ship","car-ramp",v3(v0.boat-f*30+side*12.5,7.7),v3(v0.boat-f*6.1,3.3),0.689)
        g.passage?.elapsed=Passage.terminal
        g.advancePassage(v0.plan.duration*0.21)
        let p=g.passage!.boat
        try shot("ship","ferry",v3(p+f*19-side*26,4.26),v3(p,3.24),0.769)
        try shot("ship","stern",v3(p-f*23+side*18.5,11.4),v3(p-f*2.61,3.92),0.784)
        try postcardViews(wanted,setup,shot)
        guard captures>0 else {throw GameError.message("Unknown lookbook selection")}
        try positions.write(to:out.appendingPathComponent("cameras.csv"),atomically:true,encoding:.utf8)
        try saveLog("lookbook.txt")
    }
}
