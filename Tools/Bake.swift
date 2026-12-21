import Foundation
import Darwin
@main enum Bake {
    static func main()throws{
        if CommandLine.arguments.count==2 && CommandLine.arguments[1]=="--install" {
            do {try install()} catch {
                fputs("Local build installation failed: \(error)\n",stderr)
                exit(1)
            }
            return
        }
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

extension Bake {
    // The prepared and running bundles share a volume. A failed compile
    // or signature check cannot disturb either playable version.
    static func install()throws {
        let fm=FileManager.default
        let stage=URL(fileURLWithPath:CommandLine.arguments[0]).standardizedFileURL.deletingLastPathComponent()
        let root=stage.deletingLastPathComponent()
        guard root.lastPathComponent=="Build",stage.lastPathComponent.hasPrefix("Assembly-") else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        let old=root.appendingPathComponent("Previous",isDirectory:true)
        try fm.createDirectory(at:old,withIntermediateDirectories:true)
        let name="Hard Shoulder FM.app"
        let next=stage.appendingPathComponent(name)
        let live=root.appendingPathComponent(name)
        let previous=old.appendingPathComponent(name)
        func verifyDestination(_ url:URL)throws {
            guard fm.fileExists(atPath:url.path) else {return}
            let keys=try url.resourceValues(forKeys:[.isSymbolicLinkKey])
            guard keys.isSymbolicLink != true,
                  Bundle(url:url)?.bundleIdentifier=="local.coastwire.bottomtotop" else {throw CocoaError(.fileWriteFileExists)}
        }
        func put(_ path:URL)throws {
            if !fm.fileExists(atPath:path.path) {try fm.moveItem(at:next,to:path);return}
            if renamex_np(next.path,path.path,UInt32(RENAME_SWAP)) != 0 {
                throw NSError(domain:NSPOSIXErrorDomain,code:Int(errno))
            }
        }
        try verifyDestination(live);try verifyDestination(previous)
        try put(live)
        if fm.fileExists(atPath:next.path) {try put(previous)}
        // Only this build's private working directory is retired.
        try? fm.removeItem(at:stage)
    }
}
