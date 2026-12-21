import Foundation
import simd

// On foot, a live camera lets the player submit one stag and one hind
// record per clearing. The two marks per clearing belong to the road book.
struct SurveyLens {
    let ground:Int
    var yaw:Float
    var pitch:Float
    var fov:Float=0.428
    var shutter=false
    var feedback=""
    var feedbackTime:Float=0
    var success=false
    var cooldown:Float=0
    static let names=["Blair Atholl","Old road","Garry pass","Drumochter","West shore",
                      "Loch Road","Strathspey","Slochd","North braes"]
    // Atlas entries are hints for the nearest road. They must not become
    // interaction targets in the middle of a herd or overrule a job.
    static let sites:[Site]=DeerGround.all.enumerated().map { i,h in
        Site(id:"survey/\(i)",type:.board,title:names[i],p:h.origin,yaw:0,story:-1)
    }
    static let opportunities=DeerGround.all.reduce(0){$0+($1.tracks.contains(where:{$0.stag}) ? 2:1)}
    static func mark(_ ground:Int,_ stag:Bool)->Int {1 << (ground*2+(stag ? 1:0))}
    static func unrecorded(_ i:Int,_ records:Int)->(stag:Bool,hind:Bool) {
        let stag=records&mark(i,true)==0 && DeerGround.all[i].tracks.contains(where:{$0.stag})
        return (stag,records&mark(i,false)==0)
    }
    static func eye(_ g:Game)->V3 {v3(g.state.pos,g.catalog.contactY(g.state.pos)+1.57)}
    init(_ g:Game,_ i:Int) {
        ground=i
        let field=g.herds[i]
        let p=field.animals.reduce(V2.zero){$0+$1.position}/Float(field.animals.count)
        let f=v3(p,g.catalog.groundMesh(p)+0.92)-Self.eye(g)
        yaw=yawOf(xz(f));pitch=atan2(f.y,length(xz(f)))
    }
    mutating func aim(_ delta:V2) {
        if !success && length_squared(delta)>0.00002 {feedbackTime=0}
        yaw=angle(yaw+delta.x*fov)
        pitch=clamp(pitch+delta.y*fov,-1.19,1.19)
    }
    mutating func zoom(_ delta:Float) {
        if !success && abs(delta)>0.001 {feedbackTime=0}
        fov=clamp(fov*exp(-delta),0.050,0.805)
    }
    mutating func tick(_ dt:Float) {
        feedbackTime=max(0,feedbackTime-dt)
        cooldown=max(0,cooldown-dt)
    }
    mutating func result(_ message:String,_ good:Bool=false) {
        shutter=false;feedback=message;feedbackTime=3.1;success=good;cooldown=0.59
    }
}
extension Game {
    var nearbyHerd:Int? {
        let p=state.pos
        guard p.y>26450 && p.y<34450 && p.x>0 && state.law.level==0 && state.trial==nil else {return nil}
        return herds.indices.first{distance_squared(p,herds[$0].origin)<sq(70)}
    }
    var approachingHerd:Int? {
        let p=state.pos
        guard state.driving && state.law.level==0 && state.trial==nil &&
              p.y>26450 && p.y<34470 && p.x>0 else {return nil}
        return herds.indices.first { i in
            let delta=herds[i].origin-p
            if length_squared(delta)>sq(141) || dot(delta,state.direction) < -13 {return false}
            let needs=SurveyLens.unrecorded(i,state.sightings ?? 0)
            return needs.stag || needs.hind || state.job?.id==6 && state.job?.bits==0
        }
    }
    func openLens(_ i:Int) {
        guard !state.driving && mode == .street && nearbyHerd==i else {return}
        guard world.edgeDistance(state.pos)>0.55 && state.lift<0.01 else {say("Move onto the verge to photograph the herd");return}
        lens=SurveyLens(self,i)
        state.velocity = .zero
        sound?(.blip)
    }
    func fileRecord(_ i:Int,_ stag:Bool)->String {
        let bit=SurveyLens.mark(i,stag)
        let first=(state.sightings ?? 0)&bit == 0
        let subject=stag ? "Stag":"Hind"
        let fee=first ? (stag ? 175:110):0
        state.sightings=(state.sightings ?? 0)|bit
        state.cash+=fee
        let working=state.job?.id==6 && state.job?.stage==1 && state.job?.bits==0
        if working {state.job?.bits=1}
        emit("Survey • \(SurveyLens.names[i]) \(subject) • £\(fee)")
        sound?(first ? .pickup:.scan)
        if first || working {store(true)}
        return subject+" saved"+(first ? "   +£\(fee)":"   /   Already logged")+(working ? "   •   £250 on delivery":"")
    }
}
