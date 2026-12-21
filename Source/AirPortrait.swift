import Foundation
import simd

// Small, deliberately flat layers keep these portraits legible at radio-widget size.
extension Canvas {
    func airPortrait(_ key:String,_ x:Float,_ y:Float,_ side:Float,_ beat:Float=0) {
        guard side > 0 else { return }
        let k=key.lowercased()
        // paper, jacket, skin, shadow, hair, accent, haircut, prop, expression
        let profiles:[String:(Int,Int,Int,Int,Int,Int,Int,Int,Int)] = [
            "jo":(0xe8a943,0xf2bd2e,0xc68b67,0x8c594b,0x29262b,0xf9eac2,1,1,0),
            "nel":(0x4bb5ad,0x264853,0xb77757,0x794d48,0x202a32,0xe4d486,2,2,1),
            "finn":(0xda8061,0x49666b,0xe7b18d,0xae7463,0x443730,0xf5dba6,3,3,2),
            "kit":(0xd95548,0x253e52,0xca9675,0x956153,0x22252c,0xf1c951,4,4,1),
            "ash":(0xe49c55,0x4a5051,0x9b654c,0x663f3c,0x25282a,0xf0c46b,5,5,2),
            "sol":(0x6caab3,0xcf634b,0xe2ac87,0xa76f5c,0x57473d,0xf4e6c1,3,6,1),
            "iona":(0x8da66e,0x365749,0xd5a37d,0x956755,0x8b4f36,0xe9d697,2,7,0),
            "mae":(0xb784a0,0x593d53,0x97684f,0x68483e,0x28252d,0xf7dea5,4,8,1),
            "rona":(0x69a7af,0x304c5c,0xe2af8d,0xa86e60,0x736254,0xf0ce7d,5,9,2),
            "maz":(0xc77588,0x766452,0x925a49,0x603d38,0x26242b,0xf0d177,2,10,1),
            "joss":(0x779ca5,0x454f57,0xb77e5f,0x805344,0x282c2c,0xeccf97,1,9,0),
            "ray":(0xbb7790,0x403751,0xe1a981,0xa97260,0x493130,0xf4ce79,4,11,1),
            "sal":(0xd0a15b,0x3e5760,0x9c684d,0x70483c,0x292b30,0xf2db9e,3,12,0),
            "mags":(0x91a9a1,0x6f5266,0xe1ae90,0xa97568,0xbdb6a3,0xf7e5bd,5,13,1),
            "bev":(0xd67548,0x34434a,0xc48c6d,0x895c4f,0x383230,0xf4c951,1,14,2)
        ]
        let dark=0x172630
        func p(_ a:Float,_ b:Float)->V2 { V2(x+a*side,y+b*side) }
        func poly(_ points:[V2],_ c:Int) {
            guard points.count >= 3 else { return }
            for i in 1..<(points.count-1) { tri(points[0],points[i],points[i+1],c) }
        }
        func L(_ a:Float,_ b:Float,_ c:Float,_ d:Float,_ w:Float,_ col:Int) { line(p(a,b),p(c,d),w*side,col) }
        func D(_ a:Float,_ b:Float,_ r:Float,_ col:Int) { disc(p(a,b),r*side,col,1,12) }
        guard let q=profiles[k] else {
            box(x,y,side,side,0xd9a45f)
            poly([p(0.12,0.28),p(0.87,0.20),p(0.88,0.76),p(0.13,0.84)],dark)
            poly([p(0.18,0.34),p(0.82,0.27),p(0.82,0.68),p(0.18,0.75)],0xe7dbc0)
            D(0.34,0.51,0.09,dark); D(0.66,0.48,0.09,dark)
            D(0.34,0.51,0.035,0xe7dbc0); D(0.66,0.48,0.035,0xe7dbc0)
            L(0.31,0.68,0.69,0.64,0.025,dark)
            return
        }
        let (paper,jacket,skin,shade,hair,accent,haircut,prop,expression)=q
        box(x,y,side,side,paper)
        poly([p(0,0.71),p(0,0.36),p(1,0.06),p(1,0.39)],accent)
        // graphic registration marks, entirely within the tile
        L(0.06,0.10,0.22,0.10,0.012,dark); L(0.08,0.07,0.08,0.17,0.012,dark)
        L(0.80,0.89,0.94,0.89,0.012,dark)
        // silhouette and shoulders
        poly([p(0.05,1),p(0.10,0.82),p(0.27,0.72),p(0.36,0.69),p(0.35,0.59),p(0.25,0.50),p(0.26,0.29),p(0.34,0.16),p(0.54,0.11),p(0.71,0.18),p(0.77,0.37),p(0.72,0.62),p(0.67,0.70),p(0.84,0.77),p(0.96,1)],dark)
        poly([p(0.07,1),p(0.14,0.83),p(0.35,0.73),p(0.48,0.79),p(0.65,0.72),p(0.84,0.81),p(0.93,1)],jacket)
        poly([p(0.13,1),p(0.18,0.85),p(0.32,0.78),p(0.39,1)],dark)
        poly([p(0.64,0.77),p(0.81,0.83),p(0.89,1),p(0.72,1)],shade)
        // neck and face: asymmetry creates a three-quarter turn
        poly([p(0.38,0.57),p(0.65,0.55),p(0.64,0.73),p(0.52,0.82),p(0.37,0.72)],shade)
        poly([p(0.32,0.30),p(0.41,0.21),p(0.61,0.20),p(0.70,0.30),p(0.69,0.52),p(0.61,0.65),p(0.49,0.69),p(0.36,0.60),p(0.30,0.45)],skin)
        poly([p(0.58,0.22),p(0.70,0.30),p(0.69,0.52),p(0.61,0.65),p(0.52,0.68),p(0.57,0.55),p(0.55,0.39)],shade)
        D(0.30,0.46,0.045,skin)
        // individual hair silhouettes
        switch haircut {
        case 1: poly([p(0.29,0.40),p(0.26,0.27),p(0.34,0.16),p(0.52,0.13),p(0.68,0.20),p(0.72,0.31),p(0.61,0.27),p(0.53,0.23),p(0.38,0.33)],hair)
        case 2: poly([p(0.25,0.59),p(0.24,0.31),p(0.31,0.16),p(0.52,0.11),p(0.69,0.18),p(0.76,0.35),p(0.75,0.65),p(0.67,0.67),p(0.67,0.32),p(0.49,0.23),p(0.33,0.35),p(0.33,0.60)],hair)
        case 3: poly([p(0.29,0.37),p(0.26,0.25),p(0.35,0.15),p(0.53,0.13),p(0.68,0.20),p(0.71,0.31),p(0.59,0.26),p(0.43,0.30),p(0.34,0.28)],hair)
        case 4: poly([p(0.29,0.42),p(0.25,0.27),p(0.32,0.18),p(0.40,0.15),p(0.45,0.11),p(0.54,0.14),p(0.62,0.12),p(0.71,0.22),p(0.72,0.35),p(0.61,0.29),p(0.51,0.24),p(0.41,0.31)],hair)
        default: poly([p(0.28,0.35),p(0.28,0.23),p(0.37,0.15),p(0.54,0.13),p(0.69,0.21),p(0.71,0.31),p(0.62,0.27),p(0.52,0.25),p(0.42,0.29),p(0.34,0.27)],hair)
        }
        // brows, nose and mouth: oversized enough to survive an 80px tile
        L(0.38,0.40,0.46,0.39,0.018,dark); L(0.57,0.38,0.64,0.40,0.018,dark)
        D(0.42,0.43,0.012,dark); D(0.60,0.43,0.012,dark)
        L(0.52,0.44,0.49,0.52,0.012,shade); L(0.49,0.52,0.53,0.53,0.012,shade)
        L(0.45,0.58,0.56,expression == 1 ? 0.565 : expression == 2 ? 0.59 : 0.58,0.016,dark)
        if k == "mags" { L(0.36,0.48,0.41,0.49,0.008,shade); L(0.59,0.49,0.64,0.48,0.008,dark); L(0.43,0.62,0.55,0.62,0.008,shade) }
        // Distinctive kit overlays.
        switch prop {
        case 1: // courier reflective chevrons
            L(0.19,0.86,0.34,0.96,0.035,accent); L(0.72,0.87,0.82,0.96,0.035,accent)
            L(0.35,0.77,0.52,0.92,0.025,dark)
        case 2: // studio headphones and boom mic
            arc(p(0.50,0.36),0.265*side,0.035*side,3.25,6.18,dark,1,steps:12)
            D(0.25,0.40,0.055,dark); D(0.75,0.40,0.055,dark); D(0.25,0.40,0.025,accent)
            L(0.75,0.43,0.70,0.59,0.018,dark); L(0.70,0.59,0.60,0.61,0.018,dark); D(0.59,0.61,0.024,dark)
        case 3: // glasses
            ring(p(0.42,0.43),0.065*side,0.014*side,dark,1,10); ring(p(0.60,0.43),0.065*side,0.014*side,dark,1,10); L(0.48,0.43,0.54,0.43,0.014,dark)
        case 4: // racing helmet stripe
            poly([p(0.27,0.30),p(0.29,0.20),p(0.40,0.10),p(0.62,0.10),p(0.72,0.20),p(0.74,0.29),p(0.62,0.25),p(0.35,0.25)],jacket)
            L(0.46,0.12,0.43,0.25,0.028,accent)
        case 5,7,12,14: // work caps, varied in colour
            poly([p(0.27,0.28),p(0.31,0.16),p(0.47,0.12),p(0.66,0.16),p(0.71,0.27),p(0.77,0.30),p(0.65,0.32),p(0.38,0.27)],jacket)
            L(0.35,0.25,0.68,0.27,0.025,dark)
            if prop == 14 { L(0.17,0.89,0.32,0.80,0.035,accent) }
        case 6: // rescue cross
            box(x+0.72*side,y+0.87*side,0.12*side,0.035*side,accent); box(x+0.762*side,y+0.83*side,0.035*side,0.12*side,accent)
        case 8: // newspaper folded at shoulder
            poly([p(0.08,0.84),p(0.28,0.79),p(0.34,0.97),p(0.10,0.99)],accent)
            L(0.13,0.86,0.25,0.84,0.015,dark); L(0.14,0.90,0.27,0.88,0.01,dark)
        case 9: // harbour knit cap
            poly([p(0.27,0.29),p(0.31,0.17),p(0.42,0.11),p(0.59,0.12),p(0.70,0.21),p(0.72,0.29)],jacket)
            L(0.28,0.28,0.71,0.28,0.035,accent)
        case 10: // flower pin
            D(0.77,0.86,0.035,accent); D(0.73,0.84,0.027,accent); D(0.80,0.82,0.027,accent); D(0.77,0.84,0.014,dark)
        case 11: // cinema star
            D(0.77,0.87,0.055,accent); L(0.74,0.87,0.80,0.87,0.014,dark); L(0.77,0.84,0.77,0.90,0.014,dark)
        case 13: // caller's scarf
            poly([p(0.34,0.72),p(0.50,0.78),p(0.66,0.71),p(0.72,0.78),p(0.53,0.87),p(0.33,0.79)],accent)
            L(0.43,0.79,0.49,0.94,0.04,accent)
        default: break
        }
        _ = beat // static ink: stable and readable during dialogue
    }
}
