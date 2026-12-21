import Foundation
import simd

// The damage record moves with this particular car. Keep a compact, bounded
// set of corners plus the two door skins. The rest is derived in the renderer.
struct PanelWear:Codable,Hashable {
    var frontL:UInt8=0,frontR:UInt8=0
    var backL:UInt8=0,backR:UInt8=0
    var left:UInt8=0,right:UInt8=0

    mutating func record(_ loss:Float,from source:V2) {
        guard loss.isFinite,loss>0.25,source.x.isFinite,source.y.isFinite else {return}
        let side=clamp(source.x,-1,1)
        let end=clamp(abs(source.y),0,1)
        let crush=ease(0.20,0.80,end)
        let port=sat(0.5-side*0.88),starboard=1-port
        let amount=min(loss,45)
        func added(_ current:UInt8,_ fraction:Float)->UInt8 {
            UInt8(clamp(Int(current)+Int((amount*fraction*4.5).rounded()),0,100))
        }
        if source.y>=0 {
            frontL=added(frontL,crush*(0.28+port*0.86))
            frontR=added(frontR,crush*(0.28+starboard*0.86))
        } else {
            backL=added(backL,crush*(0.28+port*0.86))
            backR=added(backR,crush*(0.28+starboard*0.86))
        }
        if side<0 {left=added(left,1-crush)}
        else {right=added(right,1-crush)}
    }
    var worst:UInt8 {max(frontL,frontR,backL,backR,left,right)}
    var note:String {
        if frontL==worst && frontR==worst {return "Front end"}
        if backL==worst && backR==worst {return "Rear end"}
        let names=["Nearside front","Offside front","Nearside rear","Offside rear","Passenger side","Driver’s side"]
        let strengths=[frontL,frontR,backL,backR,left,right]
        return names[strengths.firstIndex(of:worst) ?? 0]
    }
}
