import Foundation
import Metal
import simd

struct Quality {
    let name:String
    let width:Int
    let height:Int
    let shadows:Int
    let near:Float
    let middle:Float
    let far:Float
    let ray:Bool
    static let all=[
        Quality(name:"Cruise",width:1280,height:720,shadows:1536,near:180,middle:364,far:693,ray:false),
        Quality(name:"Touring",width:1920,height:1080,shadows:2048,near:230,middle:486,far:980,ray:false),
        Quality(name:"Grand tour",width:2560,height:1440,shadows:3072,near:279,middle:570,far:1180,ray:false),
        Quality(name:"Metal RT",width:1920,height:1080,shadows:2048,near:250,middle:520,far:1024,ray:true)
    ]
}
final class Batch {
    let buffer:MTLBuffer
    let count:Int
    let labels:[Label3D]
    let lamps:[V3]
    var blas:MTLAccelerationStructure?
    init?(_ d:MTLDevice,_ m:Mesh) {
        guard m.count>0,let b=d.makeBuffer(bytes:m.v,length:m.count*MemoryLayout<Vertex>.stride,options:.storageModeShared) else {return nil}
        count=m.count;buffer=b;labels=m.labels;lamps=m.lamps
    }
    init(_ b:MTLBuffer,_ n:Int,_ l:[Label3D]){
        buffer=b;count=n;labels=l;lamps=[]
    }
    func geometry()->MTLPrimitiveAccelerationStructureDescriptor {
        let triangles=MTLAccelerationStructureTriangleGeometryDescriptor()
        triangles.vertexBuffer=buffer
        triangles.vertexFormat = .float3
        triangles.vertexStride=MemoryLayout<Vertex>.stride
        triangles.triangleCount=count/3
        triangles.opaque=true
        let spec=MTLPrimitiveAccelerationStructureDescriptor()
        spec.geometryDescriptors=[triangles]
        return spec
    }
}
struct StreamKey:Hashable {
    var tile:Tile
    var level:Int
}
struct StreamItem {
    let key:StreamKey
    let batch:Batch
    let ms:Double
}
final class WorldStream {
    let atlas:Catalog
    let device:MTLDevice
    let pool=OperationQueue()
    private var ready=[StreamItem]()
    private var waiting=Set<StreamKey>()
    private var live=[Tile:StreamItem]()
    private let lock=NSLock()
    private var needed=[Tile:Int]()
    private var last:Tile?
    private var radius:Float=0
    var generated=0, buildsMs:Double=0
    var uploads=0, seenFrames=0, missingCentre=0
    var peakBytes=0
    var inflight:Int {waiting.count}
    var active:Int {live.count}
    init(_ a:Catalog,_ d:MTLDevice){
        atlas=a;device=d
        pool.name="BTT terrain and prop streaming"
        pool.maxConcurrentOperationCount=max(3,min(10,ProcessInfo.processInfo.activeProcessorCount-3))
        pool.qualityOfService = .userInitiated
    }
    func schedule(_ p:V2,_ q:Quality,_ sync:Bool=false){
        let snap=Tile(p,32)
        let jump = last.map {abs(snap.x-$0.x)>10 || abs(snap.z-$0.z)>10} ?? true
        if snap != last || q.far != radius {
            let center=Tile(p)
            let spread=Int(ceil((q.far+140)/Tile.side))
            var targets=[Tile:Int]()
            var work=[(Float,StreamKey)]()
            for j in -spread...spread {for i in -spread...spread {
                let tile=center.offset(i,j)
                let d=distance(tile.mid,p)
                if d>q.far+113 {continue}
                var level=d<q.near ? 0:d<q.middle ? 1:2
                if let item=live[tile] {
                    if item.key.level==0 && d<q.near+42 {level=0}
                    if item.key.level==1 && level==2 && d<q.middle+48 {level=1}
                }
                targets[tile]=level
                let key=StreamKey(tile:tile,level:level)
                if live[tile]?.key != key && !waiting.contains(key) {work.append((d,key))}
            }}
            needed=targets
            live=live.filter{targets[$0.key] != nil}
            last=snap;radius=q.far
            for (_,key) in work.sorted(by:{$0.0<$1.0}) {
                waiting.insert(key)
                pool.addOperation { [weak self] in
                    guard let self else{return}
                    autoreleasepool {
                        let start=ProcessInfo.processInfo.systemUptime
                        let builder=TileBuilder(self.atlas,key.tile,key.level)
                        let mesh=builder.build()
                        if let batch=Batch(self.device,mesh) {
                            let ms=(ProcessInfo.processInfo.systemUptime-start)*1000
                            self.lock.lock();self.ready.append(StreamItem(key:key,batch:batch,ms:ms));self.lock.unlock()
                        }
                    }
                }
            }
        }
        if sync || jump {pool.waitUntilAllOperationsAreFinished()}
        lock.lock()
        let list=ready;ready.removeAll(keepingCapacity:true)
        lock.unlock()
        uploads=list.count
        var bytes=0
        for s in list {
            let key=s.key
            waiting.remove(key);generated+=1;buildsMs+=s.ms
            if let requested=needed[key.tile],requested==key.level || live[key.tile]==nil {live[key.tile]=s}
        }
        if uploads>0 {
            for tile in live.values {bytes+=tile.batch.buffer.length}
            peakBytes=max(peakBytes,bytes)
        }
        seenFrames+=1
        if live[Tile(p)]==nil {missingCentre+=1}
    }
    func batches(_ cam:Viewpoint,_ q:Quality)->(world:[Batch],casters:[Batch]){
        var visible=[(Float,Batch)](),casters=[Batch]()
        let origin=xz(cam.eye),f=unit(xz(cam.forward))
        for (tile,item) in live {
            let vector=tile.mid-origin,dist=length(vector)
            let facing=dot(f,vector)
            if dist<q.far+70 && (facing>0.56*dist-125 || dist<122 || cam.forward.y < -0.66) {
                visible.append((dist,item.batch))
            }
            if dist<(q.ray ? 238:188) {casters.append(item.batch)}
            if !q.ray {item.batch.blas=nil}
        }
        visible.sort{$0.0<$1.0}
        return (visible.map{$0.1},casters)
    }
}
struct ShadowSet {
    let scene:MTLAccelerationStructure
    let resources:[MTLAccelerationStructure]
    let primitives:Int
    let buffers:[MTLBuffer]
}
final class RTBuilder {
    let d:MTLDevice
    init(_ device:MTLDevice){d=device}
    private func build(_ spec:MTLAccelerationStructureDescriptor,_ encoder:MTLAccelerationStructureCommandEncoder) throws ->MTLAccelerationStructure {
        let sizes=d.accelerationStructureSizes(descriptor:spec)
        let dest=try require(d.makeAccelerationStructure(size:sizes.accelerationStructureSize),"no Metal acceleration storage")
        let scratch=try require(d.makeBuffer(length:max(256,sizes.buildScratchBufferSize),options:.storageModePrivate),"no Metal scratch")
        encoder.build(accelerationStructure:dest,descriptor:spec,scratchBuffer:scratch,scratchBufferOffset:0)
        return dest
    }
    func encode(_ cb:MTLCommandBuffer,_ staticTiles:[Batch],_ moving:Batch?)throws->ShadowSet {
        var all=[MTLAccelerationStructure](),count=0,buffers=[MTLBuffer]()
        let encoder=try require(cb.makeAccelerationStructureCommandEncoder(),"no RT encoder")
        encoder.label="Metal RT • tile BLAS + moving triangles"
        for b in staticTiles {
            if b.blas==nil {b.blas=try build(b.geometry(),encoder)}
            if let scene=b.blas {all.append(scene);count+=b.count/3;buffers.append(b.buffer)}
        }
        if let m=moving {
            let spec=m.geometry();spec.usage = .preferFastBuild
            all.append(try build(spec,encoder));count+=m.count/3;buffers.append(m.buffer)
        }
        encoder.endEncoding()
        var descriptors=[MTLAccelerationStructureInstanceDescriptor]()
        var transform=MTLPackedFloat4x3()
        transform.columns=(MTLPackedFloat3Make(1,0,0),MTLPackedFloat3Make(0,1,0),MTLPackedFloat3Make(0,0,1),MTLPackedFloat3Make(0,0,0))
        for i in all.indices {
            var item=MTLAccelerationStructureInstanceDescriptor()
            item.transformationMatrix=transform
            item.options = .opaque;item.mask=255;item.accelerationStructureIndex=UInt32(i)
            descriptors.append(item)
        }
        let tlas=MTLInstanceAccelerationStructureDescriptor()
        tlas.instanceCount=all.count
        tlas.instancedAccelerationStructures=all
        tlas.usage = .preferFastBuild
        let bytes=descriptors.count*MemoryLayout<MTLAccelerationStructureInstanceDescriptor>.stride
        tlas.instanceDescriptorBuffer=try require(d.makeBuffer(bytes:descriptors,length:bytes,options:.storageModeShared),"no Metal instances")
        let top=try require(cb.makeAccelerationStructureCommandEncoder(),"no scene encoder")
        top.label="Metal RT • local scene TLAS"
        let asTop=try build(tlas,top)
        top.endEncoding()
        return ShadowSet(scene:asTop,resources:all,primitives:count,buffers:buffers)
    }
}
