import Foundation
@main enum Bake {
    static func main()throws{
        let fm=FileManager.default
        let source=URL(fileURLWithPath:"World/Districts")
        let destination=URL(fileURLWithPath:CommandLine.arguments[1])
        try fm.createDirectory(at:destination,withIntermediateDirectories:true)
        let files=try fm.contentsOfDirectory(at:source,includingPropertiesForKeys:nil).filter{$0.pathExtension=="json"}
        let lock=NSLock()
        var failed=false
        DispatchQueue.concurrentPerform(iterations:files.count){idx in
            let file=files[idx]
            do {
                let plan=try DistrictPlan.input(file)
                let encoder=PropertyListEncoder()
                encoder.outputFormat = .binary
                let data=try encoder.encode(plan)
                let resource=destination.appendingPathComponent(file.deletingPathExtension().lastPathComponent+".bttworld")
                try data.write(to:resource,options:.atomic)
                print("Baked \(plan.name) • \(plan.nodes.count) nodes, \(plan.lots.count) landmarks")
            } catch {
                lock.lock();failed=true;print(error);lock.unlock()
            }
        }
        if failed {exit(1)}
    }
}
