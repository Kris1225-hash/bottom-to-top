import Foundation
import simd

// A quote is ephemeral. Even an autosave taken with the shop open reads
// Run, which contains only paid work and the real, stationary road pose.
struct Workshop {
    enum Row:Int,CaseIterable {
        case service,paint,wheels,tune
        var heading:String {["Repairs","Body colour","Wheels","Sport intake"][rawValue]}
    }
    static let rims=["Factory","Ivory turbine","Deep bronze","Graphite split"]
    static let paintNames=["Pillar box","Custard","Sea fret","Chalk blue","Night ferry","Lido","Bottle green",
                           "Tarmac","Rhubarb","Heather","Flare","Cornflower","Clotted cream"]
    static let wheelPrice=125
    static let paintPrice=40
    static let tunePrice=350
    var row=Row.service
    var title="TIN CAN"
    var colour=0
    var wheel=0
    var camera=0
    var orbit:Float=0
    var pitch:Float=0
    var zoom:Float=1
    var stamp:Float=0
    var changed=false
    // A model's original paint may be exclusive. Keep that colour available
    // for the rest of this visit, including after a successful respray.
    var arrival=0
    var factoryColour:Int?=nil
    var chips:[Int] {
        var choices=paints
        if !choices.contains(arrival) {choices.append(arrival)}
        if let factoryColour,!choices.contains(factoryColour) {choices.append(factoryColour)}
        return choices
    }
    var chipName:String {
        if Self.paintNames.indices.contains(colour) {return Self.paintNames[colour]}
        return paint==factoryColour ? "Kingfisher":"Original"
    }
    var paint:Int {chips[colour]}
    var wheelName:String {Self.rims[wheel]}
    mutating func choose(_ next:Row,_ car:Parked) {
        row=next
        colour=chips.firstIndex(of:car.color) ?? 0
        wheel=car.rimID
    }
    mutating func step(_ direction:Int) {
        switch row {
        case .paint:colour=(colour+chips.count+direction)%chips.count
        case .wheels:wheel=(wheel+Self.rims.count+direction)%Self.rims.count
        default:break
        }
    }
    mutating func changeCamera(_ delta:Int) {
        camera=(camera+delta+4)%4
        orbit=0;pitch=0;zoom=1
    }
    mutating func turn(_ dx:Float,_ dy:Float) {
        orbit=angle(orbit+dx);pitch=clamp(pitch+dy,-0.82,1.9)
    }
    func preview(_ car:Parked)->Parked {
        var copy=car
        if row == .paint {copy.color=paint}
        if row == .wheels {copy.rim=wheel==0 ? nil:wheel}
        return copy
    }
    func price(_ line:Row,_ state:Run)->Int {
        switch line {
        case .service:return state.integrity>=99.99 ? 0:state.repairPrice
        case .paint:return Self.paintPrice
        case .wheels:return row == .wheels && wheel==0 ? 0:Self.wheelPrice
        case .tune:return state.tuning>0 ? 0:Self.tunePrice
        }
    }
}
extension Parked {
    var rimID:Int {guard let rim,Workshop.rims.indices.contains(rim) else {return 0};return rim}
}
extension Game {
    func openWorkshop(_ site:Site) {
        guard let car=state.car else {return}
        state.speed=0;state.velocity = .zero;state.steer=0;state.slide=0
        workshop=Workshop(title:site.title,arrival:car.color,
                          factoryColour:car.model == .cairn ? CairnSix.factoryColour:nil)
        workshop.choose(.service,car)
        mode = .shop
        noticeClock=0;flash=0;camShake=0;sound?(.couple)
    }
    func leaveWorkshop() {
        guard mode == .shop else {return}
        mode = .street;displayed=nil
        if workshop.changed {store(true)}
        else {noticeClock=0}
        workshop=Workshop()
    }
    func shopKey(_ key:String) {
        guard mode == .shop,let car=state.car else {return}
        switch key {
        case "up","w","down","s":
            let n=Workshop.Row.allCases.count
            let next=(workshop.row.rawValue+n+(key=="up" || key=="w" ? -1:1))%n
            workshop.choose(Workshop.Row.allCases[next],car)
            noticeClock=0;sound?(.blip)
        case "left","a","right","d":
            let d=key=="left" || key=="a" ? -1:1
            if workshop.row == .paint || workshop.row == .wheels {workshop.step(d)}
            else {workshop.changeCamera(d)}
            noticeClock=0;sound?(.blip)
        case "c","backcam":workshop.changeCamera(key=="c" ? 1:-1);sound?(.blip)
        case "y":spray()
        case "u":tune()
        case "return","e","space":buyWork()
        case "escape":leaveWorkshop()
        default:break
        }
    }
    func buyWork() {
        guard mode == .shop,let car=state.car else {return}
        switch workshop.row {
        case .service:repair()
        case .tune:tune()
        case .paint:buyPaint()
        case .wheels:
            guard car.rimID != workshop.wheel else {say("Already fitted");return}
            let price=workshop.price(.wheels,state)
            guard state.cash>=price else {say("Need £\(price) for the set");sound?(.wrong);return}
            state.cash-=price
            state.car?.rim=workshop.wheel==0 ? nil:workshop.wheel
            receipt(workshop.wheelName,price)
        }
    }
    func receipt(_ item:String,_ cost:Int) {
        workshop.changed=true
        workshop.stamp=0.46
        say(item+(cost>0 ? "   /   −£\(cost)":"   /   Fitted"),2.8)
        sound?(.scan);emit("Workshop • "+item+" £\(cost)")
        store(true)
    }
    func repair() {
        guard mode == .shop,state.car != nil else {return}
        if state.integrity>=99.99 {leaveWorkshop();return}
        let cost=state.repairPrice,covered=state.freeService
        guard state.cash>=cost else {say("Need £\(cost) for repairs");sound?(.wrong);return}
        if covered {state.lifts?.redeemed+=1}
        let previous=state.integrity
        state.ride?.repaired(previous)
        state.cash-=cost;state.car?.hp=100;state.car?.wear=nil
        workshop.changed=true;leaveWorkshop()
        say(covered ? "Two pips   /   Repair covered":"Back to full health  /  −£\(cost)")
        sound?(.scan)
    }
    // Keep the original quick-paint key, including the one-press cycle.
    func spray() {
        guard mode == .shop,let car=state.car else {return}
        workshop.colour=((paints.firstIndex(of:car.color) ?? 0)+1)%paints.count
        buyPaint()
    }
    func buyPaint() {
        guard mode == .shop,let car=state.car else {return}
        let price=Workshop.paintPrice
        guard car.color != workshop.paint else {say("Already painted");return}
        guard state.cash>=price else {say("Need £\(price) for paint");sound?(.wrong);return}
        state.cash-=price;state.car?.color=workshop.paint
        receipt(workshop.chipName,price)
    }
    func tune() {
        guard mode == .shop,let c=state.car else {return}
        let price=Workshop.tunePrice
        guard !state.tuned.contains(c.id) else {say("Already tuned");return}
        guard state.cash>=price else {say("Need £\(price) for the intake");sound?(.wrong);return}
        state.cash-=price;state.tuned.append(c.id)
        receipt("Sport intake fitted",price)
    }
}
