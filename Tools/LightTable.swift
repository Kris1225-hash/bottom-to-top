// Native viewer for Tools/Compare.swift output. Read only. No network, writes,
// game dependencies or external images required by the viewer at runtime.
import AppKit
import SwiftUI
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum PlateError: Error { case invalid(String) }
struct Plate: Identifiable, Hashable {
    static let cover=["wet-truro","ferry","night-milton-keynes","a9-bridge"]
    static let names=["Wet Truro","Northline ferry","Milton Keynes at night","A9 · Kessock Bridge"]
    static let cars=["Midge GT","Vesper S","Parcel 83","Marten RX","Harbour Cab","Kestrel ’71","Division 6","Atlas Freight"]
    let slug, group: String
    let url: URL
    var id: String {group+"/"+slug}
    var title: String {
        if group=="streets",let i=Self.cover.firstIndex(of:slug) {return Self.names[i]}
        let bits=slug.split(separator:"-")
        if bits.count==3, bits[0]=="car", let number=Int(bits[1]),Self.cars.indices.contains(number) {
            return Self.cars[number]+" · "+bits[2].capitalized
        }
        return ["dunnet-light":"Dunnet Head","lizard-light":"The Lizard","mk-grid":"Milton Keynes grid",
                "tide-fm":"Tide FM","car-ramp":"Stern ramp","stern":"Vehicle deck","a9-firth":"Across the firth",
                "a9-north":"A9 north","antrim":"Belfast"][slug] ??
            bits.map {["mk","fm","a9","h6","v6","ni"].contains($0) ? $0.uppercased():$0.capitalized}.joined(separator:" ")
    }
    static func read(_ root: URL) throws -> [Plate] {
        var items=[Plate]()
        for group in ["streets","studies"] {
            let dir=root.appendingPathComponent(group)
            let lines=try String(contentsOf:dir.appendingPathComponent("matched.csv"),encoding:.utf8).split(separator:"\n")
            guard lines.first=="name,matched_camera_time_weather_clock,width,height" else {throw PlateError.invalid(group)}
            var seen=Set<String>()
            for line in lines.dropFirst() {
                let fields=line.split(separator:",")
                guard fields.count==4,fields[1]=="true",fields[2]=="1920",fields[3]=="1080" else {throw PlateError.invalid(String(line))}
                let id=String(fields[0])
                guard !id.isEmpty,id.allSatisfy({$0.isLetter || $0.isNumber || "-_".contains($0)}),
                      seen.insert(id).inserted else {throw PlateError.invalid(id)}
                let url=dir.appendingPathComponent(id+".jpg")
                guard FileManager.default.isReadableFile(atPath:url.path) else {throw PlateError.invalid(url.lastPathComponent)}
                items.append(Plate(slug:id,group:group,url:url))
            }
        }
        var leading=[Plate]()
        for slug in Self.cover {
            guard let i=items.firstIndex(where:{$0.group=="streets" && $0.slug==slug}) else {throw PlateError.invalid(slug)}
            leading.append(items.remove(at:i))
        }
        return leading+items
    }
    func matches(_ query:String)->Bool {
        let terms=query.lowercased().split(whereSeparator:{$0.isWhitespace || $0=="-"})
        let full=(title+" "+slug+" "+group).lowercased()
        return terms.allSatisfy{full.contains($0)}
    }
}
struct Pair {
    let before,after:CGImage
    // Compare draws 24px sides, 14px gutter, 130px masthead, 24px foot.
    static func read(_ item:Plate, thumbnail:Bool=false)throws ->Pair {
        guard let src=CGImageSourceCreateWithURL(item.url as CFURL,nil),
              let raw=CGImageSourceCreateImageAtIndex(src,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary),
              raw.width==3902,raw.height==1234,
              let a=raw.cropping(to:CGRect(x:24,y:130,width:1920,height:1080)),
              let b=raw.cropping(to:CGRect(x:1958,y:130,width:1920,height:1080)) else {throw PlateError.invalid(item.id)}
        if thumbnail {
            guard let c=CGContext(data:nil,width:256,height:144,bitsPerComponent:8,bytesPerRow:0,
                space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else {throw PlateError.invalid("preview")}
            c.interpolationQuality = .high
            c.draw(b,in:CGRect(x:0,y:0,width:256,height:144))
            guard let small=c.makeImage() else {throw PlateError.invalid("empty preview")}
            return Pair(before:small,after:small)
        }
        return Pair(before:a,after:b)
    }
}

private let ink=Color(red:0.031,green:0.088,blue:0.104)
private let pearl=Color(red:1,green:0.972,blue:0.908)
private let muted=Color(red:0.66,green:0.738,blue:0.745)
private let gold=Color(red:1,green:0.779,blue:0.302)
private let mint=Color(red:0.494,green:0.932,blue:0.793)

@MainActor final class Desk:ObservableObject {
    let plates:[Plate]
    let small:[CGImage]
    @Published var visible:[Plate]
    @Published var index=0
    @Published var group="All"
    @Published var query=""
    @Published var split:CGFloat=0.5
    @Published var pair:Pair?
    @Published var loading=false
    var current: Plate? { visible.indices.contains(index) ? visible[index]:nil }
    private var pending:Task<Void,Never>?
    init(_ root:URL)throws {
        let list=try Plate.read(root)
        plates=list
        small=try list.prefix(4).map{try Pair.read($0,thumbnail:true).after}
        visible=list
        pair=try Pair.read(list[0])
    }
    func select(_ offset:Int) {
        pending?.cancel()
        index=visible.isEmpty ? 0:((offset % visible.count)+visible.count)%visible.count
        pair=nil
        guard let item=current else {loading=false;return}
        loading=true
        pending=Task {
            guard !Task.isCancelled else {return}
            let decoded=await Task.detached(priority:.userInitiated) {try? Pair.read(item)}.value
            guard !Task.isCancelled,current?.id==item.id else {return}
            pair=decoded
            loading=false
        }
    }
    func filter(_ value:String,_ scope:String) {
        let old=current
        query=value;group=scope
        visible=plates.filter{(scope=="All" || $0.group.caseInsensitiveCompare(scope) == .orderedSame) && $0.matches(value)}
        select(old.flatMap{visible.firstIndex(of:$0)} ?? 0)
    }
    func cover(_ n:Int) {
        query="";group="All";visible=plates;select(n)
    }
    func slide(_ x:CGFloat) {split=min(1,max(0,x))}
}

struct SplitPhoto:View {
    let pair:Pair
    @ObservedObject var desk:Desk
    private func tag(_ text:String,_ tint:Color)->some View {
        Text(text).font(.system(size:11,weight:.heavy,design:.rounded)).tracking(1.55)
            .foregroundStyle(tint).padding(.horizontal,11).padding(.vertical,7)
            .background(ink.opacity(0.92),in:RoundedRectangle(cornerRadius:4))
    }
    var body:some View {
        GeometryReader { geo in
            let w=geo.size.width,h=geo.size.height,x=desk.split*w
            ZStack(alignment:.topLeading) {
                Image(decorative:pair.after,scale:1).resizable().interpolation(.high).frame(width:w,height:h)
                Image(decorative:pair.before,scale:1).resizable().interpolation(.high).frame(width:w,height:h)
                    .mask(alignment:.leading){Rectangle().frame(width:x)}
                if x>124 {tag("BEFORE",gold).padding(16)}
                if w-x>112 {tag("AFTER",mint).padding(16).frame(width:w,alignment:.trailing)}
                if desk.split>0 && desk.split<1 {
                    Rectangle().fill(pearl).frame(width:2,height:h).offset(x:x-1)
                        .shadow(color:.black.opacity(0.65),radius:1.5)
                    Image(systemName:"arrow.left.and.right").font(.system(size:14,weight:.heavy))
                        .foregroundStyle(ink).frame(width:36,height:36).background(pearl,in:Circle())
                        .shadow(color:.black.opacity(0.45),radius:3).position(x:x,y:h*0.5)
                }
            }.contentShape(Rectangle()).clipped()
            .gesture(DragGesture(minimumDistance:0).onChanged{v in desk.slide(v.location.x/max(w,1))})
            .accessibilityElement().accessibilityLabel("Before and after")
            .accessibilityValue("\(Int(desk.split*100)) percent original")
            .accessibilityAdjustableAction {direction in desk.slide(desk.split+(direction == .increment ? 0.05:-0.05))}
        }.aspectRatio(16/9,contentMode:.fit)
    }
}

struct LightTable:View {
    @ObservedObject var desk:Desk
    enum Target {case picture,search}
    @FocusState private var focus:Target?
    func choose(_ n:Int) {focus = .picture;desk.cover(n)}
    func move(_ by:Int) {focus = .picture;desk.select(desk.index+by)}
    @ViewBuilder func control(_ name:String, _ active:Bool, _ action:@escaping () -> Void) -> some View {
        Button(action:action) {
            Text(name).font(.system(size:13,weight:.semibold))
                .padding(.horizontal,12).frame(height:30)
                .foregroundStyle(active ? ink:pearl)
                .background(active ? mint:Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:6))
        }.buttonStyle(.plain)
    }
    func focusCard(_ i:Int)->some View {
        let plate=desk.plates[i]
        let active=desk.current==plate
        return Button {choose(i)} label:{
            HStack(spacing:11) {
                Image(decorative:desk.small[i],scale:1).resizable().interpolation(.high).frame(width:80,height:45)
                    .clipShape(RoundedRectangle(cornerRadius:3))
                VStack(alignment:.leading,spacing:3){
                    Text("0\(i+1)").font(.system(size:11,weight:.bold,design:.monospaced))
                        .foregroundStyle(active ? mint:muted)
                    ViewThatFits(in:.horizontal) {
                        Text(plate.title).fixedSize()
                        Text(i==2 ? "Night in MK":plate.title).lineLimit(1).minimumScaleFactor(0.8)
                    }.font(.system(size:13,weight:.semibold)).foregroundStyle(active ? mint:pearl)
                }
                Spacer(minLength:0)
            }.frame(maxWidth:.infinity)
            .padding(7).background(active ? mint.opacity(0.095):Color.white.opacity(0.035),in:RoundedRectangle(cornerRadius:7))
            .overlay(RoundedRectangle(cornerRadius:7).stroke(active ? mint.opacity(0.85):Color.white.opacity(0.065),lineWidth:1))
            .contentShape(Rectangle())
        }.buttonStyle(.plain).help("Show "+plate.title+" · "+String(i+1))
    }
    func arrow(_ previous:Bool)->some View {
        Button {move(previous ? -1:1)} label:{
            Image(systemName:previous ? "chevron.left":"chevron.right").font(.system(size:14,weight:.bold))
                .frame(width:35,height:30).background(Color.white.opacity(0.085),in:RoundedRectangle(cornerRadius:6))
        }.buttonStyle(.plain).disabled(desk.visible.count<2)
            .accessibilityLabel(previous ? "Previous pair":"Next pair")
    }
    var header:some View {
        HStack(spacing:12) {
            HStack(spacing:3){
                RoundedRectangle(cornerRadius:1).fill(gold).frame(width:8,height:25)
                RoundedRectangle(cornerRadius:1).fill(mint).frame(width:8,height:25)
            }.rotationEffect(.degrees(14))
            Text("HARD SHOULDER FM").font(.custom("AvenirNext-Heavy",size:16)).tracking(1.4)
            Divider().frame(height:18)
            Text("Light table").foregroundStyle(muted).font(.system(size:15,weight:.medium))
            Spacer()
            HStack(spacing:4) {
                ForEach(["All","Streets","Studies"],id:\.self){g in
                    control(g,desk.group==g){focus = .picture;desk.filter(desk.query,g)}
                }
            }
            HStack(spacing:7) {
                Image(systemName:"magnifyingglass").foregroundStyle(muted)
                TextField("Search the collection",text:Binding(get:{desk.query},set:{desk.filter($0,desk.group)}))
                    .textFieldStyle(.plain).focused($focus,equals:.search).onSubmit{focus = .picture}
                if !desk.query.isEmpty {
                    Button {desk.filter("",desk.group);focus = .picture} label:{
                        Image(systemName:"xmark.circle.fill").foregroundStyle(muted)
                    }.buttonStyle(.plain).accessibilityLabel("Clear search")
                }
            }.padding(.horizontal,10).frame(width:216,height:32)
                .background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:6))
                .overlay(RoundedRectangle(cornerRadius:6).stroke(focus == .search ? mint:Color.white.opacity(0.13)))
        }
    }
    var controls:some View {
        HStack(spacing:10){
            arrow(true)
            Text(desk.visible.isEmpty ? "0 / 0":"\(desk.index+1) / \(desk.visible.count)")
                .font(.system(size:13,weight:.semibold,design:.monospaced)).frame(minWidth:78)
            arrow(false)
            Text(desk.current?.title ?? "No results").font(.system(size:18,weight:.semibold))
                .padding(.leading,6).lineLimit(1).minimumScaleFactor(0.8)
            Spacer()
            if let plate=desk.current {
                Button {NSWorkspace.shared.activateFileViewerSelecting([plate.url])} label:{
                    Image(systemName:"folder").font(.system(size:15)).frame(width:28,height:28).foregroundStyle(muted)
                }.buttonStyle(.plain).help("Show original pair in Finder").accessibilityLabel("Show pair in Finder")
            }
            HStack(spacing:4){
                control("Before",desk.split==1){desk.slide(1)}
                control("Split",desk.split>0 && desk.split<1){desk.slide(0.5)}
                control("After",desk.split==0){desk.slide(0)}
            }
        }
    }
    var body:some View {
        VStack(spacing:14){
            header
            ZStack {
                Rectangle().fill(.black.opacity(0.34))
                if let pair=desk.pair {
                    SplitPhoto(pair:pair,desk:desk).simultaneousGesture(TapGesture().onEnded{focus = .picture})
                } else if desk.loading {
                    ProgressView().controlSize(.small)
                } else if let item=desk.current {
                    Text("Could not read "+item.url.lastPathComponent)
                } else {
                    VStack(spacing:15){
                        Text("No matching photographs").font(.title2)
                        control("Show all",true){choose(0)}
                    }
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:4))
            controls
            HStack(spacing:9){ForEach(0..<4,id:\.self){focusCard($0)}}
            HStack(spacing:15){
                Text("Drag across the picture").fontWeight(.medium)
                Text("←  →   Browse").foregroundStyle(muted)
                Text("1 – 4   Favourites").foregroundStyle(muted)
                Text("Space   Switch sides").foregroundStyle(muted)
                Text("⌘F   Search").foregroundStyle(muted)
                Spacer(minLength:10)
                Text("1920 × 1080   /   Metal RT").foregroundStyle(mint)
            }.font(.system(size:12))
        }
        .foregroundStyle(pearl).padding(.horizontal,22).padding(.vertical,17)
        .frame(minWidth:960,minHeight:640)
        .background(ink).preferredColorScheme(.dark)
        .background {Button("Find"){focus = .search}.keyboardShortcut("f",modifiers:.command).opacity(0).accessibilityHidden(true)}
        .focusable().focused($focus,equals:.picture).focusEffectDisabled()
        .onAppear {focus = .picture}
        .onKeyPress(phases:[.down,.repeat]) { key in
            if focus == .search {
                if key.key == .escape {focus = .picture;return .handled}
                return .ignored
            }
            guard key.modifiers.intersection([.control,.command,.option]).isEmpty else {return .ignored}
            switch key.key {
            case .leftArrow:move(-1)
            case .rightArrow:move(1)
            case .space:if key.phase == .down {desk.slide(desk.split>=0.5 ? 0:1)}
            case .escape:desk.slide(0.5)
            default:
                guard let n=Int(key.characters),(1...4).contains(n) else {return .ignored}
                choose(n-1)
            }
            return .handled
        }
    }
}

@main @MainActor final class TableApp:NSObject,NSApplicationDelegate {
    var window:NSWindow?
    var model:Desk?
    static func main() {
        let app=NSApplication.shared
        let delegate=TableApp()
        app.delegate=delegate
        let check=CommandLine.arguments.contains("--check")
        if !check {app.setActivationPolicy(.regular)}
        withExtendedLifetime(delegate){app.run()}
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ app:NSApplication)->Bool {true}
    func applicationDidFinishLaunching(_ note:Notification) {
        let root=Bundle.main.bundleURL.deletingLastPathComponent()
        let checking=CommandLine.arguments.contains("--check")
        do {
            let desk=try Desk(root)
            model=desk
            let host=NSHostingView(rootView:LightTable(desk:desk))
            let size=NSScreen.main?.visibleFrame.size ?? CGSize(width:1440,height:900)
            let w=min(1280,max(960,size.width-64)),h=min(w*(9/16)+230,max(640,size.height-100))
            let win=NSWindow(contentRect:NSRect(x:0,y:0,width:w,height:h),
                             styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
            win.title="Hard Shoulder FM   ·   Light table"
            win.isReleasedWhenClosed=false
            win.appearance=NSAppearance(named:.darkAqua)
            win.backgroundColor=NSColor(srgbRed:0.031,green:0.088,blue:0.104,alpha:1)
            win.contentView=host
            win.contentMinSize=NSSize(width:960,height:640)
            win.center()
            window=win
            if checking {
                try verify(desk,host)
                NSApp.terminate(nil)
                return
            }
            let menu=NSMenu()
            let front=menu.addItem(withTitle:"Light table",action:nil,keyEquivalent:"")
            let main=NSMenu()
            main.addItem(withTitle:"Quit Light table",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
            front.submenu=main
            let edit=NSMenu(title:"Edit")
            for item in [("Cut","cut:","x"),("Copy","copy:","c"),("Paste","paste:","v"),("Select All","selectAll:","a")] {
                edit.addItem(withTitle:item.0,action:Selector(item.1),keyEquivalent:item.2)
            }
            menu.addItem(withTitle:"Edit",action:nil,keyEquivalent:"").submenu=edit
            let windowMenu=NSMenu(title:"Window")
            windowMenu.addItem(withTitle:"Close",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
            windowMenu.addItem(withTitle:"Minimize",action:#selector(NSWindow.performMiniaturize(_:)),keyEquivalent:"m")
            menu.addItem(withTitle:"Window",action:nil,keyEquivalent:"").submenu=windowMenu
            NSApp.mainMenu=menu
            win.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
        } catch {
            if checking {fputs("Light table check failed • \(error)\n",stderr);exit(1)}
            NSApp.activate(ignoringOtherApps:true)
            let a=NSAlert()
            a.messageText="The comparison collection is incomplete."
            a.informativeText="Keep Light table.app next to the original streets and studies folders. \(error)"
            a.runModal()
            NSApp.terminate(nil)
        }
    }

    func verify(_ desk:Desk,_ host:NSView)throws {
        let count=desk.plates.count
        guard count>=4,desk.current?.slug==Plate.cover.first else {throw PlateError.invalid("starting plate")}
        func capture(_ dir:URL,_ file:String,_ size:NSSize)throws {
            host.setFrameSize(size)
            host.layoutSubtreeIfNeeded()
            guard let bitmap=host.bitmapImageRepForCachingDisplay(in:host.bounds) else {throw PlateError.invalid("capture")}
            host.cacheDisplay(in:host.bounds,to:bitmap)
            guard let data=bitmap.representation(using:.jpeg,properties:[.compressionFactor:0.92]) else {throw PlateError.invalid("bitmap")}
            try data.write(to:dir.appendingPathComponent(file+".jpg"))
            print("Rendered \(file) • \(bitmap.pixelsWide) × \(bitmap.pixelsHigh)")
        }
        if let argument=CommandLine.arguments.firstIndex(of:"--proof"),CommandLine.arguments.indices.contains(argument+1) {
            let directory=URL(fileURLWithPath:CommandLine.arguments[argument+1],isDirectory:true)
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            try capture(directory,"main",NSSize(width:1220,height:866))
            desk.slide(0.27)
            try capture(directory,"compact",NSSize(width:960,height:640))
        }
        desk.select(-1)
        guard desk.current==desk.plates.last else {throw PlateError.invalid("backwards wrap")}
        desk.select(desk.index+1)
        guard desk.index==0 else {throw PlateError.invalid("forward wrap")}
        desk.slide(-1)
        guard desk.split==0 else {throw PlateError.invalid("left edge")}
        desk.slide(1.5)
        guard desk.split==1 else {throw PlateError.invalid("right edge")}
        desk.filter("a9 bridge","Streets")
        guard desk.visible.count==1,desk.current?.slug=="a9-bridge" else {throw PlateError.invalid("search")}
        desk.filter("a9 bridge","Studies")
        guard !desk.visible.contains(where:{$0.group != "studies"}) else {throw PlateError.invalid("scope")}
        desk.filter("no-camera-by-this-name","All")
        guard desk.current==nil,desk.pair==nil else {throw PlateError.invalid("empty search")}
        for n in 0..<4 {
            desk.cover(n)
            guard desk.current?.slug==Plate.cover[n],desk.visible.count==count else {throw PlateError.invalid("shortcut")}
        }
        print("PASS • search, group, empty state, four favourites, navigation and clamp")
        for item in CommandLine.arguments.contains("--all") ? desk.plates:Array(desk.plates.prefix(4)) {
            try autoreleasepool {
                let pair=try Pair.read(item)
                guard pair.before.width==1920,pair.before.height==1080,pair.after.width==1920,pair.after.height==1080 else {
                    throw PlateError.invalid(item.id)
                }
            }
        }
        print("PASS • \(count) pairs indexed • \(CommandLine.arguments.contains("--all") ? count:4) decoded and split")
    }
}
