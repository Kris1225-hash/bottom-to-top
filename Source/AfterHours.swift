import Foundation
import simd

// A back seat drum machine for the last frequency. The three endings
// share a two-note ident but send the bass and keyboard different ways.
struct AfterHours {
    private static let progression:[[Float]]=[
        [110,130.813,98,87.307,110,73.416,87.307,82.407],
        [92.499,73.416,110,82.407,92.499,73.416,82.407,69.296],
        [130.813,98,110,87.307,130.813,164.814,87.307,98]
    ]
    private static let line:[Float]=[3,0,4,0,4.75683,0,3,0,0,4,0,6,5.33936,4,0,0]
    private var beat:Float=0,bass:Float=0,key:Float=0,top:Float=0,note:Float=0
    private var pluck:Float=0,played:Float=0,hiss:Float=0
    @inline(__always) mutating func sample(_ ending:Broadcast,_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        let tempo:Float=ending == .press ? 106:ending == .collect ? 97:89
        beat+=dt*tempo/60
        if beat>=32 {beat-=32}
        let i=Int(beat),bar=i/4
        let t=beat-Float(i),second=t>0.565
        let e=second ? (t-0.565)/0.435:t/0.565
        let step=2*i+(second ? 1:0)
        let root=Self.progression[ending.rawValue][bar]
        let low=root*((step%8==5 || step%16==14) ? 0.749154:0.5)
        bass+=dt*low;key+=dt*root;top+=dt*root*(ending == .collect ? 2.51984:2.37841)
        if bass>=1 {bass-=1}
        if key>=1 {key-=1}
        if top>=1 {top-=1}
        let pitch=Self.line[(step+bar/2*4)%16]
        if pitch>0 && played != Float(step+1) {
            note=root*pitch;pluck=1;played=Float(step+1)
        }
        keyPhase+=dt*note
        if keyPhase>=1 {keyPhase-=1}
        pluck*=1-min(1,dt*5.4)
        let decay=exp(-e*8.8)
        let drum=(step%8==0 || step%8==5 || step%16==11) ? sin(116*e+6.5*(1-decay))*decay*0.104:0
        let rim=step%4==2 ? (noise*0.024+mid*0.14+sin(401*e)*0.018)*decay:0
        hiss+=(noise-hiss)*0.25
        let tick=(noise-hiss)*decay*(second ? 0.03:0.011)
        let sub=sin(tau*bass)*0.072*(1-0.58*decay)
        let bell=(sin(tau*keyPhase)+0.19*sin(tau*keyPhase*2))*pluck*min(1,(1-pluck)*9)*0.062
        let keys=(sin(tau*key)+sin(tau*top))*0.026*min(1,t*15)*exp(-t*2)
        let centre=drum+rim+tick+sub+bell+keys
        let side=(bell*0.31-keys*0.42)*sin(tau*beat*0.125)+tick*0.33
        return V2(centre,side)
    }
    private var keyPhase:Float=0
}

struct RadioLink {
    private var time:Float=1
    private var code=0
    mutating func set(_ next:Int) {
        if code != next && next != 0 {time=0}
        code=next
    }
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float)->Float {
        guard time<0.24 else {return 0}
        time+=dt
        let phase=time>0.101 ? time-0.101:time
        let envelope=min(1,phase*260)*exp(-phase*30)
        let pitch:Float=time>0.101 ? 988:740
        return envelope*(0.032*sin(phase*tau*pitch)+0.013*noise)
    }
}
