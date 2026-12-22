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
        if opt.has("--coach") {
            g.state.job=ActiveJob(id:SaleRoom.job,time:300)
            g.marketCall()
            guard var b=g.state.sale,let stop=g.catalog.harbourStop,let plan=g.boarding else {
                throw GameError.message("No Harbour Parade")
            }
            g.state.parked.removeAll{$0.id==SaleRoom.vanID}
            g.state.parked.append(Parked(id:SaleRoom.vanID,p:stop.van.p,yaw:stop.van.yaw,model:.van,color:0x244c3c))
            b.deal = .away;b.time=143;b.approach=4.3
            g.state.hours=7.39;g.state.wet=0.91;g.state.precipitation=0.63
            func snapStage(_ key:String)throws {
                g.setLot(b);g.refresh()
                s.view=try require(g.saleCamera(back:false,angle:0),"missing coach view")
                try autoreleasepool {try snap("quay-stop-"+key)}
            }
            b.stage = .bell;b.met=true;b.slow=true
            g.state.pos=xz(Basis(stop.martin.world,stop.martin.yaw).at(V3(0.881,0,0.94)))
            g.state.yaw=yawOf(stop.martin.p-g.state.pos)
            for (index,key) in ["bell","step","ringed","duck"].enumerated() {
                b.line="away/"+key;b.age=31+Float(index)*5
                g.state.clock=359+b.age
                try snapStage(key)
            }
            b.stage = .curtain;b.line="away/coach"
            g.state.pos=xz(plan.jo.p);g.state.yaw=yawOf(xz(plan.jo.z))
            let marks:[(String,Float)]=[("count",-1),("bag",0.49),("kerb",4.853),("rail",6.98),("stepup",7.94),
                ("sit",11.51),("street",13.63),("bye",HedleyBoarding.acknowledgment),
                ("fish",19.44),("offer",26)]
            for (key,t) in marks {
                b.age=18+t;b.clock=391+t;g.state.clock=548+t
                b.boarding=t<0 ? nil:t
                try snapStage(key)
            }
            try saveLog("last-coach.txt");return
        }
        if opt.has("--bay-two") {
            g.state.job=ActiveJob(id:SaleRoom.job,time:300)
            g.marketCall()
            guard var b=g.state.sale else {throw GameError.message("No market for blocking")}
            let bay=Skipper.parked
            g.state.pos=xz(bay.at(V3(-1.441,0,-3.79)));g.state.yaw=pi
            let marks:[(String,LotStage,Float)]=[
                ("approach",.strapping,1.62),("push",.strapping,3.97),
                ("wipe",.strapping,5.83),("check",.strapping,7.24),("back",.strapping,8.81),
                ("drop",.strapping,10.59),("dry",.strapping,13.49),("return",.chance,3.33),
                ("dace",.keys,1.35),("branch",.choice,2.26)]
            let old=g.state.pos
            for (n,stage,age) in marks {
                b.stage=stage;b.age=age;b.clock=age+161.01
                g.setLot(b)
                g.state.hours=6.41;g.state.clock=276+age;g.state.pos=old;g.state.wet=0.34
                g.refresh()
                let van=Chassis.frame(g.catalog,Skipper.bay,Skipper.bayYaw,.van,true)
                let cam=stage == .choice ? V3(2.461,2.49,-6.33):V3(-4.478,1.764,-4.37)
                let at=stage == .choice ? V3(0.05,0.96,-3.59):V3(-1.403,1.027,stage == .keys ? 0.58:-3.052)
                s.view=g.saleCamera(back:false,angle:0) ?? Viewpoint(eye:van.at(cam),target:van.at(at),fov:0.846)
                try autoreleasepool {try snap("quay-load-"+n)}
            }
            try saveLog("bay-two.txt");return
        }
        if opt.has("--callers") {
            var p=QuayProof()
            defer {g.quayProof=nil}
            let h=SaleRoom.level
            p.audience=true;p.ring=true;p.time=4.38;p.lot.called=1;p.lot.glove=3.64;p.lot.reach=5.44
            p.remaining=66;p.quality=0;g.quayProof=p
            let check=Basis(v3(SaleRoom.table,h),pi/2)
            try shot("nance",6.16,0.34,check.at(V3(-0.701,1.531,1.072)),check.at(V3(0,1.26,-0.582)),0.75)
            let hood=Basis(v3(SaleRoom.hood,h),pi/2)
            try shot("jory",6.22,0.34,hood.at(V3(0.926,2.216,2.677)),hood.at(V3(0,2.136,0.27)),0.731)
            let challenger=Basis(v3(SaleRoom.seat(8),h),-pi/2)
            for (name,t) in [("treve",Float(3.67)),("undress",4.51),("ticket",5.98)] {
                p.time=t;g.quayProof=p
                try shot(name,6.25,0.34,challenger.at(V3(-0.72,1.393,1.411)),
                         challenger.at(V3(0.08,1.244,0.057)),0.822)
            }
            try saveLog("callers.txt");return
        }
        if opt.has("--table") {
            var p=QuayProof()
            defer {g.quayProof=nil}
            let h=SaleRoom.level
            let table=Basis(v3(SaleRoom.cake,h+0.853),pi)
            p.actors=false;p.quality=0
            for course in PartyCourse.allCases {
                p.course=course;g.quayProof=p
                try shot("tea-"+course.rawValue,7.97,0.21,table.at(V3(0.09,0.827,0.67)),table.at(V3(0.00,0.076,0.018)),0.84)
            }
            p.loaded=true;p.leaves=1;p.driver=false
            for (name,t) in [("boot",Float(0.41)),("cake",1.72),("glove",2.65),("edge",3.16),("gone",3.68)] {
                p.time=t;p.inside=t;g.quayProof=p
                let lens=DrainShot.eye(Skipper.parked,t)
                try shot("bung-"+name,6.24,0.135,lens.eye,lens.target,lens.fov)
            }
            p=QuayProof()
            p.audience=true;p.ring=true;p.time=3.29;p.lot.called=1;p.lot.glove=3.64;p.lot.reach=5.44
            p.remaining=92;g.quayProof=p
            let frame=Basis(v3(SaleRoom.nine,h),-pi/2)
            let marks:[(V3,V3,Float)]=[
                (V3(-0.465,1.41,-0.268),V3(-0.49,1.055,0.81),1.31),
                (V3(-0.465,1.334,-0.112),V3(-0.49,1.19,0.61),1.38),
                (V3(-0.412,1.574,1.77),V3(-0.49,1.287,0.01),0.919),
                (V3(-0.642,2.127,-1.899),V3(-0.65,1.504,0.63),0.891),
                (V3(-0.336,1.821,1.509),V3(-0.51,1.231,0.08),1.042),
                (V3(-0.52,1.257,-0.207),V3(-0.48,1.07,0.73),1.385)
            ]
            for (i,m) in marks.enumerated() {
                try shot("watch-"+String(i),6.11,0,frame.at(m.0),frame.at(m.1),m.2)
            }
            log("PASS • Party service, drain bore and sightlines • "+String(captures)+" pictures")
            try saveLog("party.txt");return
        }
        if opt.has("--thrift") {
            var photo=QuayProof()
            defer {g.quayProof=nil}
            for deal in SeaThrift.State.allCases {
                photo.boat=deal;g.quayProof=photo
                if deal == .sawn {
                    try shot("halved",8.03,0.24,V3(420.29,7.71,969.07),V3(419.07,7.08,976.62),0.938)
                    try shot("sawn",9.14,0.03,V3(418.62,6.52,973.23),V3(420.67,6.45,976.09),0.81)
                } else {
                    try shot(deal.rawValue,7.55,0.12,V3(450.78,3.64,955.39),V3(444.36,1.62,965.86),0.74)
                    if deal == .padlocks {try shot("padlock",9.75,0.2,V3(444.71,1.82,962.25),V3(443.8,1.15,964.12),0.67)}
                }
            }
            photo.boat = .birthday;g.quayProof=photo
            try shot("bows",9.1,0.18,V3(449.69,1.72,961.38),V3(446.83,1.29,964.7),0.721)
            try shot("port",9.68,0.03,V3(448.62,3.20,968.86),V3(445.99,1.72,966.12),0.98)
            try shot("tea",8.35,0.10,V3(441.39,2.03,964.23),V3(441.09,1.98,966.58),0.795)
            try shot("stern",9.77,0,V3(434.6,2.72,961.38),V3(441.98,1.77,965.8),0.773)
            log("PASS • Sea Thrift • 9 pictures")
            return
        }
        if opt.has("--crew") {
            var p=QuayProof()
            p.faces=true;p.time=2.02
            g.quayProof=p
            let h=SaleRoom.level
            defer {g.quayProof=nil}
            try shot("hands",7.46,0.43,V3(423.38,h+1.637,975.59),V3(423.62,h+1.33,978.96),0.68)
            try shot("dace",9.48,0.3,V3(423.08,h+1.615,977.68),V3(422.75,h+1.527,978.96),0.498)
            try shot("hedley",9.48,0.3,V3(424.22,h+1.65,977.83),V3(424.51,h+1.587,978.95),0.512)
            let van=Skipper.parked
            func vanShot(_ id:String,_ from:V3,_ to:V3,_ fov:Float=0.681)throws {
                g.quayProof=p
                try shot(id,7.83,0.48,van.at(from),van.at(to),fov)
            }
            try vanShot("delivery",V3(-5.41,1.78,3.65),V3(0,1.21,-0.19))
            for step in [0,5,11,12] {
                p.papers=step;p.turn=step==5 ? 0.62:0
                try vanShot("kraft-"+String(step),V3(-6.4,2.3,0.4),V3(0,1.26,0))
            }
            p.loaded=true;p.leaves=1;p.pull=1
            try vanShot("deck",V3(-2.15,2.41,-6.48),V3(0,1.17,-1.28))
            try vanShot("bung",V3(0.60,1.29,-4.14),V3(0.405,0.855,-3.1545))
            try vanShot("skipper",V3(-2.13,1.80,-2.15),Skipper.thumbFrame(.identity).p,0.593)
            p.leaves=0;p.pull=0;p.rival=true;p.loaded=false
            try vanShot("halves",V3(-6.4,2.3,0.4),V3(0,1.26,0))
            p.rival=false
            var flock=LotGulls()
            for i in 0..<590 {
                var at=LotGulls.Input(position:van.p,yaw:FishQuay.bayYaw)
                at.fish=i<90 && i%15==0 ? 3:0
                at.windowOpen=true
                _=flock.step(1.0/60,at)
            }
            p.birds=flock
            try vanShot("flock",V3(2.61,2.73,5.87),V3(0,1.71,1))
            p.birds=nil;p.papers=0;p.leaves=1
            p.audience=true;p.ring=true
            p.lot.called=1;p.lot.glove=4;p.lot.reach=5.8
            for (i,time) in [Float(2),5.01,6.18,6.61,7.46].enumerated() {
                p.time=time;p.lot.press=i<3 ? nil:6.51
                p.remaining=max(48,268-36*time)
                g.quayProof=p
                let mark=SaleRoom.seat(9)
                let frame=Basis(v3(mark,h),-pi/2)
                if i==0 {try shot("crowd",8.3,0,V3(417.69,h+2.61,1002.54),V3(420.34,h+1.1,994.28),0.76)}
                if i==1 {try shot("hands-on",8.3,0,frame.at(V3(0.33,1.88,-1.13)),frame.at(V3(-1.04,1.34,0.34)),0.92)}
                if i==4 {try shot("sold",8.3,0,V3(412.73,h+2.16,995.63),SaleRoom.dial.p)}
                try shot("bid-"+String(i),8.3,0,frame.at(V3(-0.31,1.31,1.82)),frame.at(V3(-0.63,1.31,0.03)),0.78)
            }
            p.ring=false;p.audience=false;p.driver=true;p.faces=false
            g.quayProof=p
            try shot("tubs",9.7,0.34,V3(434.2,h+2.55,993.32),V3(444.5,h+0.67,988.5))
            try shot("gently",9.7,0.34,V3(439.58,h+1.56,1003.15),V3(436.12,h+1.04,1000.8),0.757)
            var fork=p.fork
            var drive=GentlyPilot(target:fork.correct,from:fork)
            var met=false,docked=false
            for i in 0..<4800 where !drive.finished {
                let dt:Float=1/60
                let u=drive.control(fork,dt)
                _=fork.step(dt,u)
                p.fork=fork;p.time=Float(i)*dt
                if fork.carried==fork.correct && fork.lift>0.36 && !met {
                    met=true;g.quayProof=p
                    let base=Basis(v3(fork.p,h),fork.yaw)
                    try shot("carry",9.7,0.34,base.at(V3(2.24,1.94,3.94)),base.at(V3(0,1.06,0.86)),0.84)
                }
                if !docked && fork.p.x>455.35 && met {
                    docked=true;g.quayProof=p
                    try shot("load",9.7,0.34,V3(453.87,h+2.07,1000.64),V3(457.06,h+1.26,998.32),0.819)
                }
            }
            guard fork.delivered==fork.correct && met && docked else {throw GameError.message("Unfinished cold store • "+drive.diagnostic)}
            log("PASS • Lot 47 crew • driver delivered tub "+String(fork.correct+1))
            return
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
