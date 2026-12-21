import Foundation
import simd

extension Jobs {
    static func weatherTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let truro=V2(382,1320),sun=V2(0,5500)
        let step:Float=1/60
        var s=Run(c)
        let weather=Weather.fronts
        check(Weather.rainfall(at:s.pos,time:0)==0,"Lizard opens in the clear")
        check(Weather.rainfall(at:truro,time:129)>0.91,"First Cornish shower reaches the city")
        var bounded=true
        for p in c.world.nodes.values {
            for t in stride(from:0,through:2400,by:13) {
                let u=Weather.rainfall(at:p,time:Float(t))
                if !(0...1).contains(u) {bounded=false}
            }
        }
        check(bounded,"Rainfall remains bounded over the road graph, ferry districts and 40 minutes")
        s.pos=truro
        s.clock=123
        s.hours=14
        func roll(_ number:Int,_ state:inout Run){
            for _ in 0..<number {
                state.clock+=step
                weather.advance(&state,step)
            }
        }
        roll(120,&s)
        check(s.rain>0.65 && s.wet>0.12 && s.wet<s.rain,"Tarmac darkens after rain starts")
        roll(1100,&s)
        check(s.wet>0.94 && s.wet<=s.rain,"Water reaches storm saturation")
        s.pos=sun
        roll(300,&s)
        check(s.rain<0.047 && s.wet>0.65,"Wet road outlasts the shower")
        let encode=JSONEncoder(),decode=JSONDecoder()
        var copy=try decode.decode(Run.self,from:encode.encode(s))
        check(copy.precipitation==s.precipitation && copy.wet==s.wet && copy.clock==s.clock,
              "A mid-shower road book preserves weather independently of grip")
        var legacy=s
        legacy.precipitation=nil
        let old=try decode.decode(Run.self,from:encode.encode(legacy))
        check(old.wet==s.wet && old.rain==old.wet,"Older saves begin from their recorded wetness")
        var night=s
        night.hours=22.5
        roll(800,&s);roll(800,&night);roll(800,&copy)
        check(s.wet<night.wet && s.rain==night.rain && s.wet==copy.wet,"Sun dries the road sooner and resuming preserves timing")
        roll(9000,&s)
        check(s.rain==0 && s.wet==0,"Complete dry-down after clear weather")
        var reference=Run(c)
        reference.pos=truro;reference.clock=128;reference.wet=0.7
        Weather.staged.advance(&reference,step)
        check(reference.wet==mix(0.7,0,step*0.22) && reference.rain==reference.wet,"Reference camera keeps the old weather for matched comparisons")
    }
}
