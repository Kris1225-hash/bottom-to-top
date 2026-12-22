import Foundation
import simd

extension PipRain {
    /// Actual shipped Midge triangles indexed once. The moving door uses
    /// its own frame, and the native cabin catches rain through an open gap.
    struct Hull {
        struct Touch {
            let t:Float
            let point,normal:V3
            let surface:Surface
        }
        let shadow:[V2]
        private let body,leaf:PipRainTree
        init(_ car:ArtModel?,_ models:ArtLibrary?) {
            guard let car else {body=PipRainTree([]);leaf=PipRainTree([]);shadow=[];return}
            let model=car[joint:"body"],skin=BodySkin(.hatch,model)
            let hull=Self.points(skin.body,.identity,.body)
                + Self.points(skin.right,.identity,.body)
                + Self.points(skin.glass,.identity,.glass)
                + Self.points(skin.upperR,.identity,.glass)
            let door=Self.points(skin.left,.identity,.leaf)+Self.points(skin.upperL,.identity,.leaf)
            var interior=[PipRainFace]()
            if let cabin=models?["cabin_road",0] {
                interior+=Self.points(cabin[joint:"body"],Basis(Vehicle.hatch.eye),.body)
            }
            if let seat=models?["seat_road",0] {
                for s:Float in [-1,1] {
                    let h=skin.shape.hip
                    interior+=Self.points(seat[joint:"body"],Basis(V3(s*h.x,h.y,h.z)).scaled(V3(s,1,1)),.body)
                }
            }
            body=PipRainTree(hull+interior)
            leaf=PipRainTree(door)
            // Include tyres and bumpers in the dry shaped footprint but
            // exclude the skinny exterior mirrors from its main outline.
            let full=Self.points(model,Basis(model.pivot),.body)
            let points=full.flatMap{[$0.a,$0.b,$0.c]}.filter{abs($0.x)<0.946}
            shadow=Self.outline(points.map(xz))
        }

        func cast(_ a:V3,_ b:V3,_ from:Car,_ to:Car,_ shape:DoorShape)->Touch? {
            let p=from.shell.localPoint(a),q=to.shell.localPoint(b)
            guard min(p.y,q.y)<1.63 && max(p.y,q.y)>0.16,
                  min(p.z,q.z)<2.09 && max(p.z,q.z) > -2.09,
                  min(p.x,q.x)<1.08 && max(p.x,q.x) > -2.02 else {return nil}
            let first=body.cast(p,q)
            let f=shape.leaf(from.shell,-1,from.door),g=shape.leaf(to.shell,-1,to.door)
            let second=leaf.cast(f.localPoint(a),g.localPoint(b))
            if let hit=second,hit.t<(first?.t ?? 2) {
                return Touch(t:hit.t,point:lerp(a,b,hit.t),normal:unit(lerp(f.rotate(hit.n),g.rotate(hit.n),hit.t)),
                             surface:hit.surface)
            }
            if let hit=first {
                return Touch(t:hit.t,point:lerp(a,b,hit.t),normal:unit(lerp(from.shell.rotate(hit.n),to.shell.rotate(hit.n),hit.t)),
                             surface:hit.surface)
            }
            return nil
        }

        private static func points(_ part:ArtPart,_ frame:Basis,_ surface:Surface)->[PipRainFace] {
            part.pieces.flatMap{batch in batch.faces.map{
                PipRainFace(a:frame.at($0.a),b:frame.at($0.b),c:frame.at($0.c),n:frame.rotate($0.n),surface:surface)
            }}
        }

        /// Monotone hull in +x/+z, with the interior to the left.
        static func outline(_ points:[V2])->[V2] {
            let sorted=points.sorted{$0.x==$1.x ? $0.y<$1.y:$0.x<$1.x}
            var front=[V2](),back=[V2]()
            func append(_ p:V2,_ h:inout [V2]) {
                guard h.last != p else {return}
                while h.count>=2 && side(h[h.count-2],h[h.count-1],p)<=0.00001 {h.removeLast()}
                h.append(p)
            }
            for p in sorted {append(p,&front)}
            for p in sorted.reversed() {append(p,&back)}
            guard front.count>1,back.count>1 else {return front}
            front.removeLast();back.removeLast()
            return front+back
        }
        static func side(_ a:V2,_ b:V2,_ p:V2)->Float {
            let d=b-a,o=p-a
            return d.x*o.y-d.y*o.x
        }
    }
}

private struct PipRainFace {
    let a,b,c,n:V3
    let surface:PipRain.Surface
    var centre:V3 {(a+b+c)/3}
    var bounds:PipRainBounds {PipRainBounds(simd_min(a,simd_min(b,c)),simd_max(a,simd_max(b,c)))}
    func cast(_ p:V3,_ ray:V3,_ far:Float)->Float? {
        let u=b-a,v=c-a,crossing=cross(ray,v),denom=dot(u,crossing)
        if abs(denom)<0.00000003 {return nil}
        let offset=p-a,x=dot(offset,crossing)/denom
        if x<0 || x>1 {return nil}
        let moment=cross(offset,u),y=dot(ray,moment)/denom
        if y<0 || x+y>1 {return nil}
        let t=dot(v,moment)/denom
        return (0...far).contains(t) ? t:nil
    }
}
private struct PipRainBounds {
    let lo,hi:V3
    init(_ lo:V3,_ hi:V3) {self.lo=lo;self.hi=hi}
    static let empty=PipRainBounds(V3(repeating:.infinity),V3(repeating:-.infinity))
    func plus(_ other:PipRainBounds)->PipRainBounds {PipRainBounds(simd_min(lo,other.lo),simd_max(hi,other.hi))}
    func intersects(_ p:V3,_ ray:V3,_ closest:Float)->Bool {
        var low:Float=0,high=closest
        for k in 0..<3 {
            if abs(ray[k])<0.0000001 {
                if p[k]<lo[k]-0.00001 || p[k]>hi[k]+0.00001 {return false}
            } else {
                let a=(lo[k]-p[k]-0.00001)/ray[k],b=(hi[k]-p[k]+0.00001)/ray[k]
                low=max(low,min(a,b));high=min(high,max(a,b))
                if low>high {return false}
            }
        }
        return true
    }
}

private struct PipRainTree {
    struct Node {
        let box:PipRainBounds
        let lo,hi:Int
        var lower:Int = -1
        var higher:Int = -1
    }
    struct Found {
        let t:Float
        let n:V3
        let surface:PipRain.Surface
    }

    let nodes:[Node]
    let faces:[PipRainFace]
    init(_ source:[PipRainFace]) {
        var nodes=[Node](),faces=source
        func build(_ lo:Int,_ hi:Int) {
            let i=nodes.count,box=faces[lo..<hi].reduce(PipRainBounds.empty){$0.plus($1.bounds)}
            nodes.append(Node(box:box,lo:lo,hi:hi))
            if hi-lo<=7 {return}
            let size=box.hi-box.lo
            let axis=size.x>size.y ? (size.x>size.z ? 0:2):(size.y>size.z ? 1:2)
            faces.replaceSubrange(lo..<hi,with:faces[lo..<hi].sorted{$0.centre[axis]<$1.centre[axis]})
            let mid=(lo+hi)/2
            nodes[i].lower=nodes.count
            build(lo,mid)
            nodes[i].higher=nodes.count
            build(mid,hi)
        }
        if !source.isEmpty {build(0,source.count)}
        self.nodes=nodes;self.faces=faces
    }
    func cast(_ a:V3,_ b:V3)->Found? {
        guard !nodes.isEmpty else {return nil}
        let ray=b-a
        var best:Found?
        func descend(_ i:Int) {
            let node=nodes[i]
            guard node.box.intersects(a,ray,best?.t ?? 1) else {return}
            if node.lower>=0 {
                descend(node.lower);descend(node.higher)
            } else {
                for k in node.lo..<node.hi {
                    let f=faces[k]
                    if let t=f.cast(a,ray,best?.t ?? 1) {
                        best=Found(t:t,n:dot(ray,f.n)<0 ? f.n:-f.n,surface:f.surface)
                    }
                }
            }
        }
        descend(0)
        return best
    }
}
