import simd

/// The camera only. The forecourt, board, rain and wake clock all belong to
/// the opening scene. These shots can also be sampled directly for proof.
enum PipTitle {
    private static let wide:Float=16/9
    private static let printAspect:Float=4/3

    private static func settle(_ start:Float,_ end:Float,_ time:Float)->Float {
        let t=sat((time-start)/(end-start))
        return t*t*t*(10+t*(6*t-15))
    }

    private static func fit(_ fov:Float,_ aspect:Float,_ reference:Float)->Float {
        let a=aspect.isFinite ? clamp(aspect,0.9,2.5):reference
        return 2*atan(tan(fov*0.5)*max(1,reference/a))
    }

    /// Low at the north-facing back of the real board. Move across the
    /// parked Midge's rear light and settle before the first flash.
    static func hold(board:Basis,clock:Float,aspect:Float=16/9)->Viewpoint {
        let time=clock.isFinite ? clock:7.8
        let glide=settle(7.8,15.1,time),rest=settle(15.1,25.75,time)
        let low=sin(pi*glide)
        let eye=V3(-0.35+1.13*glide-0.18*rest,0.446-0.057*low+0.083*glide-0.034*rest,
                   -3.36-0.22*glide+0.082*rest)
        let aim=V3(0.232*glide-0.052*rest,0.932-0.034*glide+0.016*rest,0)
        return Viewpoint(eye:board.at(eye),target:board.at(aim),fov:fit(0.459-0.009*glide+0.006*rest,aspect,wide),
                         bank:-0.008*low+0.002*(glide-rest))
    }

    /// The physical tripod lens stays at exactly the original exposure
    /// position. The 4:3 plates also protect the centre crop of the print
    /// in Loveday's hand. Widescreen uses the spare sides of the same view.
    static func exposure(tripod:Basis,second:Bool,aspect:Float=4/3)->Viewpoint {
        photo(tripod,second:second,aspect:aspect)
    }

    /// Briefly start on the WICK side while the camera is being sighted.
    /// It comes to the same optical axis as the first instant photograph.
    static func front(tripod:Basis,clock:Float,aspect:Float=16/9)->Viewpoint {
        let time=clock.isFinite ? clock:0
        let turn=1-settle(0.12,2.82,time)
        return photo(tripod,second:false,aspect:aspect,turn:turn)
    }

    private static func photo(_ rig:Basis,second:Bool,aspect:Float,turn:Float=0)->Viewpoint {
        let origin=rig.at(V3(0,1.10,0.144))
        let aim=V3((second ? -0.024:-0.038)+0.052*turn,
                   (second ? 0.014:-0.031)-0.026*turn,1)
        let fov=(second ? Float(0.578):0.617)+0.027*turn
        return Viewpoint(eye:origin,target:origin+rig.rotate(aim),fov:fit(fov,aspect,printAspect))
    }
}
