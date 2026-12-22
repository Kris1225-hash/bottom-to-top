import Foundation
import simd

enum ClydeSignTests {
    static func run(_ catalog:Catalog) {
        var checks=0,failed=0
        func check(_ yes:Bool,_ message:String) {
            checks+=1
            if !yes {failed+=1;print("FAIL "+message)}
        }
        let w=catalog.world,roads=w.roads
        let requested=ClydeFingerpost.choices(w),signs=catalog.clydeSigns
        check(requested.count==11,"all eleven distinct decision approaches have valid named arms")
        check(Set(signs.map{$0.choice.key}).count==signs.count,"unique cue IDs")
        for request in requested {
            guard let s=signs.first(where:{$0.choice.key==request.key}) else {
                check(false,"could not fit "+request.key);continue
            }
            let key=s.choice.key
            let root=roads[s.choice.via.id]
            let junction=w.head(s.choice.via)
            let f=root.sample(root.meters-2,reverse:s.choice.via.reverse).f
            check(Canting.here(s.p,115),key+" stays in West Glasgow")
            check(catalog.clydeSignClearsGround(s),key+" clear of roads, protected grounds, pavements, crossings and furniture")
            check(catalog.clydeSignVisible(s,19) && catalog.clydeSignVisible(s,24),key+" readable from the UK left lane")
            if roads[s.route.id].style.dual {
                check(catalog.clydeSignVisible(s,19,true),key+" readable from the adjacent same-direction lane")
            }
            let chain=catalog.clydeApproach(s.choice)
            check(chain.contains(where:{ref,remaining in
                ref==s.route && abs(remaining+roads[ref.id].meters-s.along-s.advance)<0.025
            }),key+" positioned on same approach before any fork")
            for row in s.rows {
                check(w.tail(row.exit)==junction && row.exit.id != s.choice.via.id,key+" points onto an actual outgoing leg")
                let out=roads[row.exit.id].sample(7.5,reverse:row.exit.reverse).f
                check(row.arrow==ClydeFingerpost.Arrow(f,out),key+" arrow matches actual turn")
            }
            let (cam,h)=s.eye(catalog,20)
            let goal=v3(s.p,s.base.y+(s.bottom+s.top)*0.5)
            let titles=s.rows.map{$0.arrow.rawValue+" "+$0.name+" ["+roads[$0.exit.id].code+"]"}.joined(separator:" | ")
            print("\(key) • \(Int(s.advance)) m • \(titles)")
            print("  base \(s.base) • lane camera \(v3(cam.p,h)) → \(goal)")
        }
        for at in ["basin-south","basin-north"] {
            let rows=signs.first{$0.choice.key==at}?.rows ?? []
            check(rows.contains{$0.name=="PLATERS HALL" && roads[$0.exit.id].code=="GANTRY ST"} &&
                  rows.contains{$0.name=="CANTING BASIN" && roads[$0.exit.id].code=="CASTLEBANK"},
                  at+" separates the east approach to the hall from the west quay")
        }
        for at in ["tram-entry","tram-north"] {
            check(signs.first{$0.choice.key==at}?.rows.contains{
                $0.name=="TRAM WORKS" && roads[$0.exit.id].code=="FOUNDRY ST"
            }==true,at+" routes to the tram yard's Foundry Street approach")
        }
        for i in signs.indices {
            for j in 0..<i {
                check(signs[i].plate.penetration(signs[j].plate)<(-0.20),"signs clear one another")
            }
        }
        print("\(checks-failed) Clyde sign checks • \(failed) failed")
        if failed>0 {exit(1)}
    }
}
