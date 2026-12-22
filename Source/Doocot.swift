import Foundation
import simd

/// A completed flight counts once. Walking the other side of the water
/// to settle with Tam is separate, so either can survive a mainland save.
struct DooBook:Codable {
    enum Errand:String,Codable {case fetch,returnRing}
    var wins=0,starts=0,matched=0
    var errand:Errand?
    var best:Float?
    var valid:Bool {
        guard (0...10_000_000).contains(starts), (0...starts).contains(wins), (0...wins).contains(matched),
              best.map({$0.isFinite && $0>0 && $0<90}) != false else {return false}
        if errand == .returnRing && (wins<=0 || wins==matched) {return false}
        if errand == .fetch && starts<=wins {return false}
        return true
    }
    static let names=["Bluebell","Coalman","Lemon Drop","The Duchess","Bus Fare","The Professor"]
    var opponent:String {Self.names[wins%Self.names.count]}
}

final class Doocot {
    static let south="canting/senga",north="canting/tam"
    static let mark=Canting.at(0,-31.66)
    static let other=Canting.at(0,31.66)
    static func isLoft(_ id:String)->Bool {id==south || id==north}
    static func register(_ c:Catalog) {
        c.mark(south,.board,"Flying a Doo  /  Senga",mark)
        c.mark(north,.board,"North loft  /  Tam",other,pi)
    }
    var round:Doo?
    var started=false,press=false
    var rival="",award=0
    var lastHour:Int?
    var serial=0,bits=0
    var lead:Float=0,flash:Float=0,linger:Float=0
    var scold=false
    func sound(_ flags:Int) {
        bits=flags
        serial &+= 1
    }
    static func approach(_ p:V2,_ northEnd:Bool)->Bool {
        let d=p-Canting.centre
        let depth=northEnd ? d.y:-d.y
        return abs(d.x)<2.67 && depth>31.19 && depth<34.51
    }
    func close() {
        round=nil;started=false;press=false;lead=0;award=0;flash=0;linger=0;scold=false
    }
}
