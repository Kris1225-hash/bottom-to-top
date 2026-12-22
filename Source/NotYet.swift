import Foundation
import simd

/// Looking down a 26 mm drain, across 63 mm of insulation. Keep the back
/// edge of the bore beyond the game's 105 mm near plane. We actually draw
/// both lips, the rubber stopper and the actors on the other side.
enum DrainShot {
    static let bore=V3(-0.405,0.215,0.4845)
    static func eye(_ van:Basis,_ seconds:Float)->Viewpoint {
        let frame=Skipper.tubFrame(van,pull:0)
        let breath:Float=sin(seconds*2.74)
        let eye=frame.at(V3(bore.x+0.00075*breath,bore.y+0.0006*cos(seconds*2.98),0.313))
        let to=frame.at(bore+V3(0.00023,0.00012,0.005))
        return Viewpoint(eye:eye,target:to,fov:0.229,bank:0.018*breath)
    }
    static func plug(_ shell:Basis,_ time:Float)->Basis {
        let take=ease(2.15,2.98,time)
        let ready=ease(2.74,3.64,time)
        let press=ease(3.51,3.85,time)
        let pos=V3(-0.335-0.070*ready,0.145+take*0.070+sin(pi*ready)*0.027,
                   0.5165+take*0.072-0.104*press)
        return shell.moved(pos,0.22*sin(pi*take),0.31*sin(pi*ready),(1-take)*pi/2)
    }
}

extension Mesh {
    func drainScene(_ library:ArtLibrary,_ shell:Basis,_ sec:Float) {
        let old=t
        defer {t=old}
        // The foot comes to rest on the steel runner. Let the wheel pass
        // under the cake before returning her knee to the bumper.
        guard let woman=library["dace",0] else {return}
        let paint=ArtPaint()
        let step=ease(0.47,1.29,sec)
        let centre=DrainShot.bore
        let boot=shell.moved(V3(centre.x-0.009+step*0.40,-0.006+0.056*sin(pi*step),1.076+0.123*step),pi*0.52-0.64*step)
        for key in ["shinR","shoeR"] {
            let part=woman[joint:key]
            drawPart(part,boot.moved(part.pivot),paint)
        }
        let d=boot.moved(V3(0.154,0.222,-0.0086),pi/2)
        t=d
        label("D",V3(0,0.012,0),V2(0.027,0.026),0x313044,0)
        label("K",V3(0,-0.015,0),V2(0.026,0.025),0x313044,0)
        if sec<3.5 {
            let advance=0.83*(sec-1.712)
            let table=shell.moved(V3(centre.x+advance,0.050,2.582),pi-0.085)
            party(library,table,.covered,0)
            t=table
            box(V3(0,-0.018,0),V3(1.07,0.032,0.69),rgb(0x809b9a),.metal)
            for side:Float in [-1,1] {
                box(V3(0.489*side,-0.34,0.248),V3(0.04,0.651,0.04),rgb(0x516361),.metal)
            }
        }
        if sec>1.89,let cut=Skipper.Cab.handCuts[0] {
            let pin=DrainShot.plug(shell,sec)
            let reach=ease(1.89,2.36,sec)
            let pull=pin.moved(V3(0.15*(1-reach),0.057*(1-reach),0.029+0.31*(1-reach)),pi,-0.72,0.43)
            let glove=pull.moved(-cut.thumb-Skipper.Cab.HandCut.cuff)
            drawPart(cut.hand,glove,paint)
        }
    }

    func party(_ library:ArtLibrary,_ root:Basis,_ course:PartyCourse,_ lod:Int) {
        guard let cake=library["party",lod] else {return}
        let old=t
        defer {t=old}
        for piece in cake.parts {
            switch piece.name {
            case "towel":guard course == .covered else {continue}
            case "crumbs":guard course == .last || course == .half else {continue}
            case "back":guard course != .last else {continue}
            case "front":guard course == .whole || course == .covered else {continue}
            default:break
            }
            drawPart(piece,root.moved(piece.pivot),ArtPaint())
        }
        guard lod<2 else {return}
        if course == .covered {
            t=root.moved(V3(-0.0001,0.176,0.1114),-0.081,1.237,0.081)
            label("NOT YET",.zero,V2(0.263,0.063),0x243341,0)
        } else {
            let letters:[Float]=[0.2505,0.1485,0.0475,-0.0475,-0.1485,-0.2505]
            let cocoa=0x642225
            for (i,letter) in "HEDLEY".enumerated() {
                if course == .last && i != 5 || course == .half && i<3 {continue}
                let x=letters[i]
                t=root.moved(V3(x,0.121+0.028*x,0.085),0,pi/2-0.012,0)
                label(String(letter),.zero,V2(0.063,0.073),cocoa,0)
            }
            if course == .whole {
                t=root.moved(V3(0,0.121,0.158),0,pi/2-0.012)
                label("41 YEARS",.zero,V2(0.252,0.031),cocoa,0)
            }
        }
    }

    func penrynTable(_ book:ArtLibrary,_ course:PartyCourse,_ d:Float,_ time:Float) {
        let level=d<7.5 ? 0:d<21 ? 1:2
        let desk=Basis(v3(SaleRoom.cake,SaleRoom.level+0.853),pi)
        party(book,desk,course,level)
        guard d<17 else {return}
        let old=t
        defer {t=old}
        let paint=ArtPaint()
        if let tray=book["fishback",level] {
            drawModel(tray,desk.moved(V3(-0.946,0.002,0.179),-0.32),paint)
        }
        if let tally=book["tallydoor",level],course != .covered {
            drawModel(tally,desk.moved(V3(0.836,0.001,-0.279),-0.33,0.21),paint)
        }
        if let phone=book["bagphone",level],course == .last {
            let cradle=desk.moved(V3(0.819,0.003,0.118),0.34)
            drawModel(phone,cradle,paint)
            t=cradle.moved(V3(0,0.023,-0.028),0,pi/2)
            label("JO",.zero,V2(0.028,0.019),0x263a34,0)
        }
    }
}
