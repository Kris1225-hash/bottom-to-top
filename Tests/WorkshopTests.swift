import Foundation
import simd

extension Jobs {
    static func workshopTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent("hsfm-work-"+UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:dir)}
        let bank=SaveBank(dir),g=Game(c,bank)
        let shop=c.site("shop0")
        let stock=Parked(id:0,p:shop.p,yaw:shop.yaw,model:.hatch,color:0xea391f,hp:67)
        func park(_ cash:Int=600) {
            g.fresh();g.automatic=false;g.routeEnabled=false
            g.state.parked.removeAll{$0.id==stock.id};g.enter(stock)
            g.state.cash=cash;g.refresh()
        }
        func keys(_ list:String...) {for k in list {g.shopKey(k)}}
        check(Workshop.paintNames.count==paints.count && Set(paints).count==paints.count,"each workshop paint has a unique chip")
        let bytes=try JSONEncoder().encode(stock)
        let old=try JSONDecoder().decode(Parked.self,from:bytes)
        check(!String(decoding:bytes,as:UTF8.self).contains("rim") && old.rimID==0,"pre-workshop car records use factory rims")
        var corrupt=stock;corrupt.rim=4591
        check(corrupt.rimID==0,"unrecognised equipment in a saved car renders stock")
        park();g.state.law.level=1;g.action()
        check(g.mode == .street && g.state.cash==600,"no workshop escape during a pursuit")
        park();g.state.speed=5;g.action()
        check(g.mode == .street,"a fast car cannot enter the bay")
        park();g.state.speed=1;g.action()
        check(g.mode == .shop && g.state.speed==0 && g.state.pos==shop.p,"secure the vehicle on its original driveway")
        keys("down","right","right","c")
        check(g.workshop.preview(stock).color==paints[1] && g.state.car?.color==stock.color &&
              g.workshop.camera==1 && g.state.cash==600,"a paint preview cannot alter the car or wallet")
        keys("down","left","escape")
        check(g.state.car?.rimID==0 && g.state.cash==600 && g.state.car?.color==stock.color,"leaving cancels every quote")
        g.action();keys("down","left","down","right")
        let quote=g.workshop.preview(stock)
        check(quote.rimID==1 && quote.color==stock.color,"switching rows discards the previous preview")
        g.automatic=true;keys("e","e","right")
        let paid=try bank.load(auto:true)
        check(paid.run.car?.rimID==1 && paid.run.cash==475 && paid.run.car?.color==stock.color &&
              g.workshop.preview(stock).rimID==2,"autosave holds only paid wheels, even with another set in view")
        keys("right","right","return")
        check(g.state.car?.rim==nil && g.state.cash==475,"refitting the factory set costs nothing")
        keys("right","right","return","up","right","space","e")
        check(g.state.cash==310 && g.state.car?.rimID==2 && g.state.car?.color==paints[0],"wheels and paint stack with no duplicate bill")
        keys("left","return")
        check(g.state.cash==270 && g.state.car?.color==stock.color,"original colour remains available during the visit")
        keys("u","down","down","e")
        check(g.state.tuned.isEmpty && g.state.cash==270,"intake shortcuts obey the same insufficient funds check")
        keys("escape");g.store();g.load()
        check(g.state.car?.rimID==2 && g.state.car?.color==stock.color && g.state.cash==270,"work on a named car survives a manual save")
        g.toggleVehicle()
        check(g.state.parked.first{$0.id==stock.id}?.rimID==2,"parking retains the purchased wheels")
        g.transfer=nil;g.toggleVehicle()
        check(g.state.car?.id==stock.id && g.state.car?.rimID==2,"re-entering retains the purchased wheels")
        park(39);g.action();keys("down","right","e","y","down","right","e","up","up","space")
        check(g.mode == .shop && g.state.cash==39 && g.state.car?.rimID==0 && g.state.car?.hp==67 &&
              g.state.car?.color==stock.color,"failed purchases leave vehicle condition and money untouched")
        park();g.state.car?.hp=100
        let direction=g.state.direction
        g.impact(18,"Quarter",from:direction*0.74-right(direction)*0.67)
        let hit=g.state.car?.wear
        check((hit?.frontL ?? 0)>(hit?.frontR ?? 0) && hit?.backL==0 && hit?.backR==0,
              "left quarter impact leaves the rear clear at any heading")
        g.impact(18,"Repeated frame",from:-direction)
        check(g.state.car?.wear==hit && g.state.contacts==1,"impact cooldown also protects the shell")
        g.damageClock=0;g.impact(11,"Door",from:right(direction))
        check((g.state.car?.wear?.right ?? 0)>0 && g.state.car?.wear?.left==hit?.left,"offside scrape stays on the driver's door")
        let state=g.state.car?.wear
        g.store();g.load()
        check(state==g.state.car?.wear,"car damage survives a save and reload")
        g.action();keys("y","u")
        check(g.state.car?.wear==state && g.state.integrity==71,"a tune and a new colour cannot remove dents")
        keys("e")
        check(g.state.car?.wear==nil && g.state.integrity==100 && g.state.cash==167,"repair restores all panels for the quoted price")
        var wear=PanelWear()
        for _ in 0..<12 {wear.record(43,from:V2(0,-1))}
        check(wear.backL==100 && wear.backR==100 && wear.frontL==0 && wear.frontR==0,"repeated reversing cannot overflow the two rear damage values")
        park(10);g.state.car?.hp=100;g.state.lifts=LiftBook(home:[0],clean:[0]);g.action();keys("e")
        check(g.state.cash==10 && g.state.lifts?.credits==1 && g.mode == .street,"an undamaged car keeps both cash and repair voucher")
        park();g.action();keys("up","e","e","down","e")
        check(g.mode == .street && g.state.tuning==1 && g.state.cash==201 && g.state.car?.hp==100,"wrapped selection and once-only intake then repair")
    }
}
