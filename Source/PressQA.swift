import Foundation
import simd

extension QA {
    /// Fixed views for the regional news racks. Isolate the test save and
    /// turn off wandering traffic so comparisons use the very same weather.
    func paperRoute()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=false
        g.fresh();g.weather = .staged;g.routeEnabled=false;g.showIntro=0;g.crowdClock=300
        g.state.precipitation=0;g.traffic=[];g.people=[];g.noticeClock=0;g.regionClock=0
        let sites=g.catalog.paperPlaces
        let full=opt.has("--all-press")
        guard sites.count==50 else {throw GameError.message("Missing press sites")}
        func shot(_ name:String,_ site:PaperPlace,_ eye:V3,_ centre:V3,_ fov:Float)throws {
            let base=site.pressRoot
            s.view=Viewpoint(eye:base.at(eye),target:base.at(centre),fov:fov)
            try autoreleasepool {try snap(name)}
        }
        for p in sites where full || [102,201,401,501,701,1001,1201].contains(p.id) {
            let late=p.id==401 || p.id==701
            g.state.pos=p.stand+dir(p.yaw)*6
            g.state.clock=2.15+3*(9+Float(p.id%5))-Float(p.id%17)*0.71
            g.state.hours=late ? 20.5:15.33
            g.state.wet=p.id==201 || late ? 0.84:0.14
            g.state.yaw=angle(p.yaw+pi);g.displayed=nil;g.refresh()
            let kiosk=p.kind == .kiosk
            let board=p.board==nil ? Float(0):Float(-0.47)
            let position=kiosk ? V3(1.34,1.48,4.28):V3(0.46,1.06,2.56)
            let aim=V3(board,kiosk ? 1.32:0.704,0.01)
            try shot("press-\(p.id)",p,position,aim,kiosk ? 0.873:0.74)
            if [401,701,201].contains(p.id) {
                try shot("newsagent-\(p.id)",p,V3(0.85,1.62,3.1),V3(-0.1,1.46,0),0.69)
            }
            if p.id==102 {
                try shot("press-box",p,V3(0.35,1.24,1.33),V3(0,0.912,0.11),0.86)
                var reader=PaperReader(source:p.id,issue:PaperFile().issue(p.area,clock:0))
                reader.age=0.424;g.reader=reader
                try shot("press-open",p,V3(0.922,1.126,1.271),V3(0,0.894,0.325),0.93)
                g.reader=nil
            }
        }
        if !opt.has("--streets-only") {try readEdition()}
        log("PASS • The Wrapper • \(sites.count) locations • \(captures) photos")
        try saveLog("press.txt")
    }
}

extension QA {
    func readEdition()throws {
        g.fresh();g.automatic=false;g.crowdClock=8000
        let site=g.catalog.paperPlaces.first{$0.id==102}!
        g.state.pos=site.stand
        g.state.yaw=angle(site.yaw+pi)
        g.state.clock=35;g.state.hours=16.75;g.state.wet=0.354
        g.refresh();s.camera.recenter(g);s.ui.showHUD=true
        func tick(_ n:Int=1) {for _ in 0..<n {s.update(1.0/60.0)}}
        func capture(_ name:String)throws {try autoreleasepool{try snap("wrapper-"+name)}}
        func turn(_ key:String) {s.press(key);tick(25)}
        func button(_ key:PadButton) {
            for i in 0..<5 {s.pollPad(PadSample(kind:"DualSense",held:i<3 ? [key]:[]),1/60);tick()}
        }
        func check(_ b:Bool,_ name:String)throws {
            guard b else {throw GameError.message("The Wrapper • "+name)}
            log("ok  "+name)
        }
        tick(3)
        try check(g.paperPlace?.id==102,"on foot by the Lizard box")
        let time=g.state.clock
        s.press("e");tick(23);try capture("door")
        tick(36);try capture("front")
        try check(g.reader?.issue.area=="lizard" && g.state.clock==time,"pickup holds the world")
        s.press("space");tick(3);try capture("pin")
        try check(g.state.papers?.clippings.count==1,"pin the lead")
        turn("right");tick(125);try capture("wire")
        turn("3");try capture("local")
        turn("4");s.press("down");try capture("smalls")
        turn("5");try capture("letter")
        turn("6");try capture("grid")
        button(.south);try check(g.reader?.doingGrid==true,"start Short Cut with controller")
        button(.r1);button(.south);button(.north)
        let puzzle=g.reader!.selectedPuzzle
        try check(g.state.papers?.crossword(puzzle).filledCount==2,"ribbon and hint")
        tick(141);try capture("ribbon")
        button(.l3);tick(3);try capture("check")
        button(.east);button(.r1);tick(130);try capture("cuttings")
        try check(g.reader?.page==6 && g.reader?.focus==false,"circle leaves the crossword, R1 turns")
        button(.south);try check(g.reader?.readingCutting==true,"read a cutting")
        button(.east);button(.east);tick(32)
        try check(g.reader==nil,"fold away")
        s.ui.padActive=false
        s.press("k");tick(3);s.press("l");tick(3)
        turn("j");try check(g.reader?.issue.area=="lizard","pocket after load")
        turn("6");s.press("return");s.press("n");tick(2)
        try check(g.reader?.doingGrid==true,"keyboard letters stay in the crossword")
        try capture("keyboard")
        g.reader=nil;g.fresh();g.showIntro=0;g.automatic=false
        g.state.clock=211
        var files=PaperFile()
        for edition in Wrapper.editions {_=files.collect(edition.id,g.state)}
        let printShop=g.catalog.paperPlaces.first{$0.id==401}!
        g.state.pos=printShop.stand;g.state.yaw=angle(printShop.yaw+pi)
        g.state.papers=files;g.state.makeNews("v8");g.refresh()
        s.camera.recenter(g);tick(3);s.press("e");tick(57)
        try check(g.reader?.issue.lead=="street/v8","a local incident takes over the headline")
        try capture("v8")
        try check(s.composer.hud.printName=="press-street-v8" && s.composer.hud.unavailable.isEmpty,"loaded live jump plate")
        turn("8");try capture("editions")
        try check(g.reader?.page==7 && g.state.papers?.copies.count==12,"twelve editions on the shelf")
        s.hover(V2(197,424),true);tick(30)
        try check(g.reader?.issue.area=="scilly" && g.reader?.page==0,"mouse opens the Isles of Scilly")
        if opt.has("--print-all") {try everyStory()}
    }
    func everyStory()throws {
        for piece in PressCopy.stories where !piece.key.hasPrefix("small/") {
            var sheet=g.reader!
            sheet.page=0;sheet.turn=0;sheet.toast=0;sheet.age=20
            let other=Wrapper.locals["all"]!.filter{$0.key != piece.key}
            sheet.issue=PaperIssue(area:piece.area=="all" ? "mk":piece.area,lead:piece.key,inside:other[0].key,local:other[1].key,number:22)
            g.reader=sheet
            try autoreleasepool {try snap("proof-"+piece.key.replacingOccurrences(of:"/",with:"-"))}
        }
    }
}
