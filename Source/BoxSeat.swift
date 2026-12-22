import Foundation
import simd

/// Harbour Cab coordinates, measured on the close taxi shell.
enum BoxSeat {
    static let hinge=V3(-0.862,0.710,-0.213)
    static let benchHinge=V3(0,0.583,-1.405)
    static let paper=V3(-0.450,0.348,-0.950)
    // The push switch in the jamb closes the circuit at the first click.
    // The point is just under the frosted lens in the left roof rail.
    static let courtesy=V3(-0.448,1.342,-0.781)
    static let opening:Float=0.30
    static let travel:Float=0.70
    static let maximumSwing:Float=1.13
    static let maximumLift:Float=1.26
    // Let the low rear seam follow the start of the wheel arch. At the
    // waist the cut straightens up to the window corner.
    static let aperture:[V4]=[
        V4(-1,0,0,-0.684),V4(0,1,0,-0.308),V4(0,-1,0,1.451),
        V4(0,0,1,1.096),V4(0,0.268,1,0.920),V4(0,0,-1,-0.216)
    ]
    // The loft has a flat painted deck inside the passenger compartment.
    // Remove just its hidden crown, leaving the quarter panels and roof.
    static let falseDeck:[V4]=[
        V4(1,0,0,0.720),V4(-1,0,0,0.720),V4(0,1,0,-0.916),
        V4(0,-1,0,1.112),V4(0,0,1,1.729),V4(0,0,-1,-0.676)
    ]

    struct Skin {
        let body,glass,door,pane:ArtPart
    }

    struct Pose {
        let elapsed:Float
        var lamp:Float {ease(0.04,0.091,elapsed)}
        var door:Float {maximumSwing*ease(0,opening,elapsed)}
        var seat:Float {maximumLift*ease(opening,travel,elapsed)}
    }

    static func pose(_ box:BoxRun?)->Pose? {
        guard let box else {return nil}
        switch box.stage {
        case .pages:
            // The persisted clock is independent of each page's age.
            // Older saves have only the age and the number of page turns.
            let elapsed=box.seatTurn>0 ? box.seatTurn:Float(box.page)*0.322+box.age
            return Pose(elapsed:clamp(elapsed,0,travel))
        case .hall:
            let start=box.seatTurn>0 ? min(travel,box.seatTurn):travel
            return box.age<start ? Pose(elapsed:start-box.age):nil
        default:return nil
        }
    }

    static func doorFrame(_ shell:Basis,_ angle:Float)->Basis {
        shell.moved(hinge,angle).moved(-hinge)
    }

    static func cushionFrame(_ shell:Basis,_ angle:Float)->Basis {
        shell.moved(benchHinge,0,angle).moved(-benchHinge)
    }

    static func view(_ shell:Basis,_ pose:Pose)->Viewpoint {
        let reach=ease(0.27,0.67,pose.elapsed)
        let eye=lerp(V3(-2.125,1.197,-1.222),V3(-1.43,0.889,-0.914),reach)
        let target=lerp(V3(-0.85,0.804,-0.695),V3(-0.420,0.525,-0.949),reach)
        return Viewpoint(eye:shell.at(eye),target:shell.at(target),fov:0.88)
    }
}
