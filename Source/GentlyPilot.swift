import Foundation
import simd

/// Control-only rehearsals for the cold-store shots. It steers the drive
/// axle via the public Gently inputs and never moves a tub or vehicle.
struct GentlyPilot {
    enum Stage:String {
        case firstReverse, approach, hoist, backOut, transfer, level, rollIn, lower
        case wrongBack, wrongTurn, wrongDrop, wrongReturn, pier
        case ready, rejected, failed
    }

    struct Track {
        struct Mark {let p:V2,yaw,s,pace:Float}
        var points:[Mark]
        let backwards:Bool
        var sign:Float {backwards ? -1:1}
        var last:Mark {points.last!}
        var length:Float {last.s}

        init(_ p:V2,_ yaw:Float,backwards:Bool=false) {
            points=[Mark(p:p,yaw:yaw,s:0,pace:1.15)]
            self.backwards=backwards
        }
        mutating func straight(_ metres:Float,_ pace:Float) {
            let from=last,n=max(1,Int(ceil(abs(metres)/0.13)))
            guard metres>0.001 else {return}
            for i in 1...n {
                let d=metres*Float(i)/Float(n)
                points.append(Mark(p:from.p+dir(from.yaw)*(sign*d),yaw:from.yaw,s:from.s+d,pace:pace))
            }
        }
        mutating func around(_ turn:Float,_ radius:Float,_ pace:Float) {
            let from=last,total=abs(turn)*radius,n=max(5,Int(ceil(total/0.085)))
            for i in 1...n {
                let t=Float(i)/Float(n),rot=turn*t
                let middle=rot*0.5,arc=total*t
                let step=arc*(abs(middle)<0.00001 ? 1:sin(middle)/middle)
                let q=from.p+dir(from.yaw+middle)*(sign*step)
                points.append(Mark(p:q,yaw:angle(from.yaw+rot),s:from.s+arc,pace:pace))
            }
        }
        mutating func connect(_ target:V2,_ yaw:Float,_ pace:Float) {
            let a=last,reach=distance(a.p,target)*0.34
            if reach<0.002 {return}
            let b=a.p+dir(a.yaw)*(sign*reach),c=target-dir(yaw)*(sign*reach)
            for i in 1...36 {
                let t=Float(i)/36,r=1-t
                let p=a.p*(r*r*r)+b*(3*r*r*t)+c*(3*r*t*t)+target*(t*t*t)
                let f=unit((b-a.p)*(r*r)+(c-b)*(2*r*t)+(target-c)*(t*t))*sign
                points.append(Mark(p:p,yaw:yawOf(f),s:last.s+distance(last.p,p),pace:pace))
            }
        }
        func at(_ s:Float)->Mark {
            let s=clamp(s,0,length)
            var a=0,b=points.count-1
            while b-a>1 {
                let i=(a+b)/2
                if points[i].s>s {b=i} else {a=i}
            }
            let p=points[a],q=points[b]
            let u=sat((s-p.s)/max(0.00001,q.s-p.s))
            return Mark(p:lerp(p.p,q.p,u),yaw:angle(p.yaw+angle(q.yaw-p.yaw)*u),s:s,pace:min(p.pace,q.pace))
        }
    }

    private struct Cursor {
        let track:Track
        var index=0
        var progress:Float=0
        var finished=false
        var error:Float=0

        mutating func control(_ g:Gently)->Gently.Input {
            let front=g.p+g.direction*Gently.axleFront
            let rows=track.points,last=rows.count-1
            var best=Float.infinity,pick=index,at=progress
            for i in max(0,index-12)..<min(last,index+42) {
                let a=rows[i],b=rows[i+1],d=b.p-a.p
                let u=sat(dot(front-a.p,d)/max(0.0000001,length_squared(d)))
                let score=distance_squared(front,lerp(a.p,b.p,u))+0.19*(1-dot(g.direction,dir(a.yaw)))
                if score<best {pick=i;at=mix(a.s,b.s,u);best=score}
            }
            index=pick;progress=max(progress-0.032,at);error=sqrt(best)
            let remain=track.length-progress,spd=abs(g.speed)
            let end=track.last
            let clearance=distance(front,end.p)
            if remain<0.023 && clearance<0.108 && spd<0.082 {
                finished=true
                return Gently.Input(brake:true)
            }
            let look=max(0.265,min(0.79,spd*0.29+0.195))
            let base=track.at(progress)
            let curve0=track.at(progress+max(0.12,spd*0.10)-0.16)
            let curve1=track.at(progress+max(0.12,spd*0.10)+0.19)
            let curvature=angle(curve1.yaw-curve0.yaw)/max(0.18,curve1.s-curve0.s)
            let side=dot(front-base.p,right(dir(base.yaw)))
            let aim=angle(base.yaw-g.yaw+atan2(-side*track.sign,look))
            let wheel=atan(Gently.wheelbase*(curvature+aim/max(0.28,look*0.78))*track.sign)
            let maxSteer=mix(1.11,0.760,ease(1.37,3.35,spd))
            let steer=clamp(wheel/maxSteer,-1,1)
            let target=min(track.at(progress+min(0.14,remain*0.7)).pace,sqrt(4.35*max(0,remain-0.005)))
            let top=(track.backwards ? Float(2.72):3.40) *
                (g.carried==nil ? 1:mix(0.90,0.69,ease(0.25,0.82,g.lift)))
            let throttle=track.sign*min(1,target/top)
            return Gently.Input(throttle:throttle,steering:steer,brake:spd>target+0.15)
        }
    }

    let target:Int
    private(set) var stage:Stage
    private(set) var issue:String?
    private(set) var elapsed:Float=0
    private(set) var stageAge:Float=0
    private var cursor:Cursor?
    private var toPier=false
    var finished:Bool {stage == .ready || stage == .rejected || stage == .failed}
    var diagnostic:String {
        if let cursor {return "\(stage.rawValue) \(rounded(cursor.progress))/\(rounded(cursor.track.length)) e\(rounded(cursor.error))"}
        return stage.rawValue
    }

    private func rounded(_ value:Float)->Float {(value*100).rounded()/100}

    init(target:Int,from g:Gently,toPier:Bool=false) {
        self.target=clamp(target,0,8)
        self.toPier=toPier
        stage=self.target%3==0 ? .firstReverse:.approach
        cursor=Cursor(track:Self.start(self.target,g))
    }

    /// A path to put a rejected tub down on the side of the cold store,
    /// then reverse to a fresh turning position. Nothing is reset.
    init(returnWrong target:Int,from g:Gently) {
        self.target=clamp(target,0,8)
        stage = .wrongBack
        let f=g.p+g.direction*Gently.axleFront
        var path=Track(f,g.yaw,backwards:true)
        path.connect(V2(450.47,Gently.dockZ),pi/2,1.7)
        cursor=Cursor(track:path)
    }

    init(pierFrom g:Gently) {
        target=g.correct;stage = .pier;toPier=true
        let f=g.p+g.direction*Gently.axleFront
        let r:Float=1.26
        var path=Track(f,g.yaw)
        path.straight(450-r-f.x,2.3)
        path.around(pi/2,r,1.08)
        path.straight(path.last.p.y-(Gently.lipZ-0.65),2.45)
        cursor=Cursor(track:path)
    }

    private static func start(_ id:Int,_ g:Gently)->Track {
        let f=g.p+g.direction*Gently.axleFront,tub=Gently.tubPoint(id),r:Float=1.26
        if id%3==0 {
            // Reverse the rear-steerer into the west turning aisle. At the
            // southern end it faces north and can take a clean pickup turn.
            var path=Track(f,g.yaw,backwards:true)
            path.around(-pi/2,r,1.04)
            path.straight(path.last.p.y-(tub.y-r),1.97)
            return path
        }
        var path=Track(f,g.yaw)
        let final=tub.x-Gently.loadReach+Gently.axleFront
        path.straight(final-f.x-2*r-1.03,2.1)
        path.around(pi/2,r,1.12)
        path.straight(path.last.p.y-(tub.y+r),2.23)
        path.around(-pi/2,r,1.08)
        path.straight(final-path.last.p.x,0.79)
        return path
    }

    mutating func control(_ g:Gently,_ dt:Float)->Gently.Input {
        if finished {return Gently.Input(brake:true)}
        if stage == .pier && g.phase != .working {
            change(.ready);return Gently.Input(brake:true)
        }
        elapsed+=dt;stageAge+=dt
        if stageAge>37 || g.phase != .working {
            issue="\(stage.rawValue) timed out at \(g.p) heading \(g.yaw)"
            stage = .failed
            return Gently.Input(brake:true)
        }
        switch stage {
        case .firstReverse:
            if let input=travel(g) {return input}
            let f=front(g),target=Gently.tubPoint(target)
            var path=Track(f,g.yaw)
            path.around(pi/2,max(0.87,target.y-f.y),1.03)
            path.straight(target.x-Gently.loadReach+Gently.axleFront-path.last.p.x,0.79)
            change(.approach,path)
        case .approach:
            if let input=travel(g) {return input}
            change(.hoist)
        case .hoist:
            if g.carried==target && g.lift>0.30 {
                let f=front(g),r:Float=1.31
                var path=Track(f,g.yaw,backwards:true)
                path.straight(1.10,0.95)
                path.around(pi/2,r,1.03)
                path.straight(Gently.dockZ+r-path.last.p.y,2.10)
                change(.backOut,path)
            } else {
                return Gently.Input(lift:0.92,brake:true)
            }
        case .backOut:
            if let input=travel(g) {return input}
            let f=front(g)
            var path=Track(f,g.yaw)
            let turn=angle(pi/2-g.yaw)
            let radius=(f.y-Gently.dockZ)/max(0.6,1-sin(g.yaw))
            path.around(turn,max(0.86,radius),1.04)
            path.straight((toPier ? 448.74:452.54)-path.last.p.x,2.30)
            change(.transfer,path)
        case .transfer:
            if let input=travel(g) {return input}
            if toPier {
                let f=front(g)
                var path=Track(f,g.yaw)
                let turn=angle(pi-g.yaw)
                let r=(450-f.x)/max(0.6,1+cos(g.yaw))
                path.around(turn,max(0.86,r),1.02)
                path.straight(path.last.p.y-(Gently.lipZ-0.65),2.35)
                change(.pier,path)
            } else {change(.level)}
        case .level:
            if g.lift<0.774 {return Gently.Input(lift:0.81,brake:true)}
            let f=front(g)
            var path=Track(f,g.yaw)
            path.connect(V2(456.145+Gently.axleFront,Gently.dockZ),pi/2,0.87)
            change(.rollIn,path)
        case .rollIn:
            if let input=travel(g) {return input}
            change(.lower)
        case .lower:
            if g.parcelLoaded {change(.ready)}
            else if g.guidance()?.advice == .reverse && g.carried==target {change(.rejected)}
            else {return Gently.Input(lift:-0.71,brake:true)}
        case .wrongBack:
            if let input=travel(g) {return input}
            let f=front(g)
            var path=Track(f,g.yaw)
            path.around(pi/2,1.24,1.02)
            path.straight(path.last.p.y-995.13,0.99)
            change(.wrongTurn,path)
        case .wrongTurn:
            if let input=travel(g) {return input}
            change(.wrongDrop)
        case .wrongDrop:
            if g.carried != nil {return Gently.Input(lift:-0.94,brake:true)}
            let f=front(g),r:Float=1.25
            var path=Track(f,g.yaw,backwards:true)
            path.straight(Gently.dockZ-r-f.y,1.04)
            path.around(-pi/2,r,1.01)
            path.straight(path.last.p.x-(435.20+Gently.axleFront),1.95)
            change(.wrongReturn,path)
        case .wrongReturn:
            if let input=travel(g) {return input}
            change(.ready)
        case .pier:
            if let input=travel(g) {return input}
            issue="the dock lip did not tip the truck";change(.failed)
        case .ready,.rejected,.failed:break
        }
        return Gently.Input(brake:true)
    }

    private func front(_ g:Gently)->V2 {g.p+g.direction*Gently.axleFront}
    private mutating func travel(_ g:Gently)->Gently.Input? {
        guard var c=cursor else {return nil}
        let result=c.control(g)
        cursor=c
        return c.finished ? nil:result
    }
    private mutating func change(_ new:Stage,_ line:Track?=nil) {
        stage=new;stageAge=0
        cursor=line.map{Cursor(track:$0)}
    }
}
