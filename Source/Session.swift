import Metal
import Foundation
import simd

final class Session {
    let game:Game
    let journeyBank:SaveBank
    let composer:Composer
    let camera=Camera()
    var ui=Panels()
    var held=Set<String>()
    let padPanel=PadPanel()
    var padRouter=PadRouter()
    var pad=PadInput()
    private var seenByPad:GameMode?
    private var padAge:Float=0
    private var vehicleTap:Float=0
    // A second press aimed at the old screen must not spend a fuse,
    // abandon a job, change the radio or start another journey.
    private func acceptPad(_ key:String,_ context:PadContext,_ hardware:PadSample?)->Bool {
        switch ui.page {
        case .confirm,.tickets:return key != "return" || ui.modalTime>=0.34
        case .tapes:return key != "t" || ui.modalTime>=0.34
        case .play:break
        default:return true
        }
        if context == .street && key=="f" {return vehicleTap<=0}
        switch game.mode {
        case .failed,.busted,.wrecked:
            if hardware?.held.contains(.menu)==true {return false}
            return padAge>=0.42
        case .relay:
            if key=="return" && padAge<0.34 && game.relay?.turns==0 {return false}
        default:break
        }
        return true
    }
    var padContext:PadContext {
        switch ui.page {
        case .title,.pause,.tickets,.confirm:return .menu
        case .help:return .help
        case .tapes:return .tapes
        case .photo:return .photo
        case .atlas:return .atlas
        case .album:return .album
        case .play:
            switch game.mode {
            case .street:
                if game.biscuitPage != nil || game.fitting != nil {return .rack}
                if game.reader != nil {return .paper}
                if game.state.demoPage != nil || game.state.atGig {return .turntable}
                if game.state.atBank || game.atLoft {return .harbour}
                return game.state.atOche ? .darts:game.state.atDeck ? .turntable:game.lens==nil ? .street:.survey
            case .shop:return .workshop
            case .relay:return .relay
            case .desk:return .desk
            case .field:return .field
            case .crane:return .crane
            default:return .dialog
            }
        }
    }
    var canPause:Bool {
        guard !padPanel.visible && ui.page == .play else {return false}
        switch game.mode {
        case .street,.desk,.relay,.field,.crane:return true
        default:return false
        }
    }
    func pollPad(_ hardware:PadSample?,_ delta:Double) {
        if let hardware {
            ui.sony=hardware.sony
            if hardware.active {ui.padActive=true}
        } else if ui.padActive {
            ui.padActive=false
            if canPause {
                show(.pause)
                toast("Controller disconnected. Reconnect or use the keyboard.")
            }
        }
        if padPanel.visible {
            padPanel.sample(hardware,Float(clamp(delta,0,0.10)))
            if padPanel.hold>0.92 {
                press("return")
                _=padRouter.decode(hardware,padContext,0)
            }
            return
        }
        let context=padContext,dt=Float(clamp(delta,0,0.1))
        vehicleTap=max(0,vehicleTap-dt)
        if game.mode != seenByPad {padAge=0;seenByPad=game.mode}
        else {padAge+=dt}
        pad=padRouter.decode(hardware,context,dt)
        if !ui.padActive {pad=PadInput();return}
        if let key=pad.press {
            if !acceptPad(key,context,hardware) {pad.press=nil;return}
            let aboard=game.state.motoring
            press(key)
            if key=="f" && aboard != game.state.motoring {vehicleTap=0.34}
            if context != .help && ui.page == .help {ui.padGuide=true}
            if padContext != context {pad=PadInput()}
        }
    }
    var time:Double=0
    var quit:(()->Void)?
    var photoRequested=false
    var jump=false
    var lastDriving=false
    var lastPose:Run?
    var view:Viewpoint
    var cameraLock:Viewpoint?
    var latestSave:Archive?
    var saveQueue=DispatchQueue(label:"Hard Shoulder FM • Road book",qos:.utility)
    var screenshotSave:URL?
    init(_ c:Catalog,_ bank:SaveBank)throws {
        journeyBank=bank
        game=Game(c,bank);composer=try Composer(c)
        ui.latest=bank.latest();ui.hasSave=ui.latest != nil
        ui.supportsRT=composer.renderer.ray != nil
        view=Viewpoint(eye:V3(-12,18,24),target:V3(4,17,-8))
        game.saveRequested={ [weak self] run,checkpoint in
            // Resolve the slot on the simulation thread. A pending day trip
            // write must not follow the player back to the main road book.
            guard let bank=self?.game.saves else {return}
            self?.saveQueue.async { [weak self] in
                do {try bank.save(run,checkpoint,auto:true)}
                catch {
                    let reason=error.localizedDescription
                    DispatchQueue.main.async {[weak self] in self?.toast("Autosave failed • "+reason)}
                }
            }
        }
        game.lastArea=c.world.area(game.state.pos)
    }
    func toast(_ s:String){ui.status=s;ui.statusSeconds=2.75}
    func quality(_ level:Int) {
        if level==3 && !ui.supportsRT {toast("Metal ray tracing unavailable");return}
        ui.quality=level
        let q=ui.preset
        toast("\(q.name)   /   \(q.width) × \(q.height)")
    }
    func show(_ page:Page){
        if page != .play {game.lens?.shutter=false;game.littleLight=nil;game.coastPip=0}
        if page == .title {ui.statusSeconds=0}
        ui.page=page;ui.cursor=0;ui.modalTime=0;held.removeAll();jump=false
    }
    func start(_ archive:Archive?=nil,day:Int?=nil,morning:Bool=false){
        ui.day.playing=day
        game.saves=day.map(dayBank) ?? journeyBank
        if let a=archive {game.restore(a)}
        else if let day {game.dayOut(day)}
        else {game.fresh();if morning {game.beginMorning()}}
        show(.play)
        game.refresh()
        lastDriving=game.state.motoring
        camera.recenter(game);view=camera.update(game,1/60)
        game.step(1/60,Control())
        ui.showHUD=true
    }
    func leave(){
        if ui.page != .title && ui.page != .tickets && !(ui.page == .help && ui.previous == .title) && ui.page != .confirm && game.mode == .street {
            game.store(true)
        }
        saveQueue.sync{}
    }
    func action(_ what:String){
        switch what {
        case "Continue":if let a=ui.latest {start(a)}
        case "New journey":show(.confirm)
        case "Day tickets":
            show(.tickets)
            chooseDay(ui.day.row)
        case "Start journey":start(morning:true)
        case "Resume":show(.play)
        case "Controls":ui.previous=ui.page;show(.help)
        case "Save journey":show(.play);game.store()
        case "Load manual save":show(.play);game.load();camera.recenter(game)
        case "Quality":ui.cycleQuality();quality(ui.quality)
        case "Quit":quit?()
        case "Audio":ui.audio.toggle()
        case "Show HUD":ui.showHUD.toggle()
        case "Frame timings":ui.timing.toggle()
        case "Road atlas":openMap()
        case "Postcards":openAlbum()
        case "Tape box":openTapes()
        case "Return to road":game.recover();camera.recenter(game);show(.play)
        case "Restart job":game.retry();show(.play);camera.recenter(game)
        case "Abandon job":game.abandon();show(.play);camera.recenter(game)
        case "Cancel Bev’s order":game.cancelBlackbird();show(.play)
        case "End lift":game.endLiftEarly();show(.play)
        case "Title screen":
            leave()
            let fromTrip=ui.day.playing != nil
            ui.day.playing=nil;game.saves=journeyBank
            ui.latest=journeyBank.latest();ui.hasSave=ui.latest != nil;game.fresh()
            show(.title)
            if fromTrip {ui.cursor=ui.titleItems.firstIndex(of:"Day tickets") ?? 0}
        default:break
        }
    }
    func openMap(){
        let afloat=game.state.aboard
        ui.atlasGroup=(!afloat && game.goal?.id.hasPrefix("jetty/")==true) ? 1:0
        ui.pan = .zero;ui.zoom=afloat ? (game.state.inSound ? 0.91:0.76):1
        ui.atlasRow=ui.atlasItems(game).firstIndex(where:{$0.id==game.goal?.id}) ?? 0
        if afloat {
            let centre=game.state.inSound ? Scilly.centre+V2(-222,590):V2(272,384)
            ui.pan=centre-ui.atlasItems(game)[ui.atlasRow].p
        }
        if game.state.goal=="@pin",let at=game.state.pin {ui.pan=at-ui.atlasItems(game)[ui.atlasRow].p}
        show(.atlas)
    }
    func atlasSelect(_ index:Int) {
        let items=ui.atlasItems(game)
        guard items.indices.contains(ui.atlasRow),items.indices.contains(index) else {return}
        if game.state.aboard {
            ui.pan+=items[ui.atlasRow].p-items[index].p
        } else {ui.pan = .zero}
        ui.atlasRow=index
    }
    func hover(_ p:V2,_ down:Bool=false){
        guard !padPanel.visible else {return}
        if down {ui.padActive=false}
        if ui.page == .play && game.mode == .street,let fit=game.fitting {
            if down {
                if let i=FittingRack.row(p),i != fit.index {game.fitting?.choose(i)}
                else if let k=FittingRack.button(p) {press(k)}
            }
            return
        }
        if ui.page == .play && game.mode == .street,let page=game.biscuitPage {
            if let i=TinMenu.hit(p,page) {
                if i != game.biscuitVisit?.cursor {game.biscuitVisit?.cursor=i}
                if down {press("return")}
            }
            return
        }
        if ui.page == .play && game.mode == .street && game.reader != nil {
            if down {newsPoint(p)}
            return
        }
        if ui.page == .play && game.mode == .street && game.state.demoPage != nil {
            if down {dealerPoint(p)}
            return
        }
        if ui.page == .play && game.mode == .street && game.state.atGig,let b=game.state.boxOffice {
            if down,let k=DeskZone.key(p,b) {press(k)}
            return
        }
        if ui.page == .play && game.mode == .street && game.state.atBank {
            if game.state.penny?.playing==true {
                if p.x>=374 && p.x<=1227 && p.y>=0 && p.y<=892,let x=PennyBank.mouseAim(p.x,view) {
                    game.change.bank.aim(x)
                    if down {press("e")}
                }
            } else if down,game.state.penny?.page != nil, p.y>697 && p.y<758 {
                if p.x>=585 && p.x<982 {press("e")}
                else if p.x>=982 && p.x<1200 {press("f")}
            }
            return
        }
        if ui.page == .play && game.mode == .shop {if down {workshopPoint(p)};return}
        if ui.page == .tickets {ticketPoint(p,down);return}
        if ui.page == .tapes {if down {tapePoint(p)};return}
        if down,ui.page == .play,game.conversation != nil {conversationPoint(p);return}
        if ui.page == .album {if down {albumPoint(p)};return}
        if ui.page == .play && game.mode == .field {
            if down {game.fieldPoint(p)}
            return
        }
        if ui.page == .play && game.mode == .desk {
            if game.desk?.hover(p)==true {
                if down {game.deskInput("space")}
            } else if down && p.x>1116 && p.x<1393 && p.y>647 && p.y<705 {game.deskInput("return")}
            else if down && p.x>204 && p.x<815 && p.y>673 && p.y<711 {game.deskInput("z")}
            return
        }
        if ui.page == .play && game.mode == .relay {
            let x=Int(floor((p.x-821.5)/129)),y=Int(floor((p.y-221.5)/129))
            if (0..<3).contains(x) && (0..<3).contains(y) {
                game.relay?.selected=y*3+x
                if down {game.relayInput("e")}
            } else if down && p.x>=294 && p.x<=707 && p.y>548 && p.y<622 {game.relayInput("space")}
        } else if ui.page == .title || ui.page == .pause {
            let isTitle=ui.page == .title
            let row=Int(floor((p.y-(isTitle ? DayTicketBook.titleY:233))/(isTitle ? DayTicketBook.titleStep:ui.rowHeight(game))))
            let choices=isTitle ? ui.titleItems:ui.pauseItems(game)
            if p.x>77 && p.x<(isTitle ? 444:590) && choices.indices.contains(row) {
                ui.cursor=row
                if down {action(choices[row])}
            }
        } else if ui.page == .atlas && down {
            if p.x>=1075 && p.x<1568 && p.y>117 && p.y<164 {
                if game.state.aboard {openMap();return}
                ui.atlasGroup=clamp(Int((p.x-1086)/ui.tabWidth(game)),0,ui.atlasGroups(game).count-1)
                ui.atlasRow=0;ui.pan = .zero
            } else if p.x>1070 && p.y>177 && p.y<709 {
                let items=ui.atlasItems(game)
                let start=max(0,min(ui.atlasRow-3,items.count-9))
                let row=start+Int((p.y-179)/59.5)
                if items.indices.contains(row){atlasSelect(row)}
            } else if p.x>=1084 && p.y>728 && p.y<784 && ui.atlasGroup==2 {press("o")}
            else if p.x>=1084 && p.y>800 {press("return")}
        }
    }
    func press(_ key:String) {
        if key != "b" && game.littleLight != nil {game.littleLight=nil;camera.recenter(game)}
        if key=="f8" || padPanel.visible {
            if key=="f8" || key=="escape" || key=="return" {
                game.lens?.shutter=false
                padPanel.visible.toggle()
                padPanel.hold=0;pad=PadInput();padRouter=PadRouter()
                held.removeAll();jump=false
            }
            return
        }
        let g=game
        if key=="pause" && canPause {show(.pause);return}
        if ui.page == .play,g.mode == .street,g.fitting != nil {
            g.fitKey(key)
            held.removeAll();pad=PadInput();jump=false;time=0;lastPose=nil
            if g.fitting==nil {camera.recenter(g)}
            return
        }
        if ui.page == .play,g.mode == .street,g.biscuitPage != nil {
            switch key {
            case "escape","backspace":g.closeBiscuit()
            case "up","left","a","w","[":g.browseBiscuit(-1)
            case "down","right","d","s","]":g.browseBiscuit(1)
            case "return","space","e":g.useBiscuit()
            default:break
            }
            held.removeAll();pad=PadInput();jump=false;time=0;lastPose=nil
            if g.biscuitPage==nil {camera.recenter(g);g.noticeClock=0}
            return
        }
        if ui.page == .play,g.mode == .street,let reader=g.reader {
            var input=key
            if reader.doingGrid {
                if key=="erase" {input="backspace"}
                if key=="return" && ui.padActive {input="write"}
            } else {
                if key=="erase" {input="clip"}
                if key=="[" {input="prev"}
                if key=="]" {input="next"}
            }
            g.paperKey(input);jump=false
            if g.reader==nil {held.removeAll();lastPose=nil;time=0;camera.recenter(g)}
            return
        }
        let forward=key=="return" || key=="e" || key=="space"
        let back=key=="escape"
        let up=key=="up" || key=="w",dn=key=="down" || key=="s"
        if ["1","2","3","4"].contains(key) {
            if ui.page == .play && g.mode == .street && g.state.atGig {g.deskButton(key)}
            else {quality(Int(key)!-1)}
            return
        }
        if key=="i" {ui.timing.toggle();return}
        if key=="v" {ui.audio.toggle();toast(ui.audio ? "Sound on":"Muted");return}
        switch ui.page {
        case .tickets:
            ticketKey(key,up,dn,forward,back)
        case .title,.pause:
            let choices=ui.page == .title ? ui.titleItems:ui.pauseItems(g)
            if up || dn {
                ui.cursor=(ui.cursor+(dn ? 1:-1)+choices.count)%choices.count;g.sound?(.blip)
            } else if forward {action(choices[ui.cursor])}
            else if back && ui.page == .pause {show(.play)}
            else if key=="left" || key=="right" {
                if choices[ui.cursor]=="Audio" {ui.audio=key=="right";g.sound?(.blip)}
                else if choices[ui.cursor]=="Show HUD" {ui.showHUD=key=="right"}
                else if choices[ui.cursor]=="Frame timings" {ui.timing=key=="right"}
                else if choices[ui.cursor]=="Quality" || ui.page == .title {
                    ui.cycleQuality(key=="left" ? -1:1);quality(ui.quality)
                }
            }
            else if key=="m" && ui.page == .pause && g.mode == .street && g.lens==nil {openMap()}
            else if key=="o" && ui.page == .pause && g.mode == .street && g.lens==nil {openAlbum()}
            else if key=="n" && ui.page == .pause && g.mode == .street && g.lens==nil {openTapes()}
        case .tapes:tapePress(key)
        case .album:albumPress(key)
        case .help:
            if key=="tab" {ui.padGuide.toggle()}
            else if back || forward {show(ui.previous);ui.padGuide=false}
        case .confirm:
            if forward {start(morning:true)}
            else if back {show(.title)}
        case .photo:
            if back {g.displayed=nil;show(.play)}
            else if key=="t" {camera.photoHour=((camera.photoHour ?? g.state.hours)+1).truncatingRemainder(dividingBy:24)}
            else if key=="r" {
                let current=camera.photoRain ?? g.state.rain
                camera.photoRain=current<0.24 ? 0.53:current<0.76 ? 1:0
            }
            else if key=="0" {camera.startPhoto(g)}
            else if key=="h" {ui.photoGuide.toggle()}
            else if key=="p" || key=="return" {photoRequested=true}
        case .atlas:
            let items=ui.atlasItems(g)
            if back || key=="m" || key=="tab" {show(.play)}
            else if key=="up" || key=="down" {atlasSelect((ui.atlasRow+(key=="down" ? 1:-1)+items.count)%items.count)}
            else if key=="left" || key=="right" {
                let n=ui.atlasGroups(g).count
                if n==1 {openMap();return}
                ui.atlasGroup=(ui.atlasGroup+(key=="left" ? -1:1)+n)%n
                ui.atlasRow=0;ui.pan = .zero
            }
            else if key=="=" || key=="+" {ui.zoom=min(7,ui.zoom*1.35)}
            else if key=="-" {ui.zoom=max(0.035,ui.zoom/1.35)}
            else if key=="space" {ui.pan=g.state.pos-items[ui.atlasRow].p}
            else if key=="o" && ui.atlasGroup==2 {openAlbum(items[ui.atlasRow].id)}
            else if key=="j" {dropPin(V2(519,455))}
            else if key=="g" && (g.state.job != nil || g.state.aboard) {g.target(nil);show(.play)}
            else if (key=="return" || key=="e") && (items[ui.atlasRow].type != .port || g.world.crossing(items[ui.atlasRow].id) != nil) {
                let id=items[ui.atlasRow].id
                if g.state.aboard {g.chooseChart(id);show(.play);return}
                if ui.atlasGroup==2 && g.state.collected.contains(id) {openAlbum(id);return}
                if g.state.ride != nil {
                    if g.liftGoal?.id==id {show(.play)}
                    else {toast("Finish the lift or end it in Pause")}
                    return
                }
                if g.state.blackbird?.order != nil {
                    if g.blackbirdGoal()?.id==id {show(.play)}
                    else {toast("Finish Bev’s order or cancel it in Pause")}
                    return
                }
                if let j=g.state.job,!j.goals.contains(id) {toast("Choose a current objective or press "+ui.hint("G","R3")+" to cycle");return}
                if ui.atlasGroup==4 {
                    guard g.pin(items[ui.atlasRow].p) else {toast("No road near this herd");return}
                } else {g.target(id)}
                show(.play)
            }
        case .play:
            if g.lens != nil {photographer(key);return}
            if g.state.projecting && g.mode == .street {
                if key=="escape" || key=="pause" {show(.pause)}
                else if key=="f" {g.leaveLamp();camera.recenter(g)}
                else if key=="e" || key=="return" {g.action()}
                else if key=="g" {g.lampChoice()}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                if !g.state.projecting || key=="e" || key=="return" {
                    held.removeAll();pad=PadInput();lastPose=nil;time=0
                }
                jump=false
                return
            }
            if g.state.atGig && g.mode == .street {
                if key=="pause" || back {show(.pause)}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                else {g.deskButton(key)}
                if !g.state.atGig {held.removeAll();pad=PadInput();lastPose=nil;time=0;camera.recenter(g)}
                jump=false;return
            }
            if g.atLoft && g.mode == .street {
                if key=="pause" {show(.pause)}
                else if back || key=="f" {g.leaveLoft()}
                else if forward {g.dooButton()}
                if !g.atLoft {held.removeAll();pad=PadInput();lastPose=nil;time=0;camera.recenter(g)}
                jump=false;return
            }
            if g.state.demoPage != nil && g.mode == .street {
                if key=="pause" {show(.pause)}
                else if back || key=="f" {g.demoBack()}
                else if key=="left" || key=="a" || up {g.demoBrowse(-1)}
                else if key=="right" || key=="d" || dn {g.demoBrowse(1)}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                else if forward {g.action()}
                if g.state.demoPage==nil {held.removeAll();pad=PadInput();lastPose=nil;time=0;camera.recenter(g)}
                jump=false;return
            }
            if g.state.atBank && g.mode == .street {
                if key=="pause" {show(.pause)}
                else if back || key=="f" {
                    if g.state.penny?.stage == .ending {show(.pause)}
                    else {g.stepBackFromBank();camera.recenter(g)}
                } else if key=="b" {g.rapGlass()}
                else if key=="g" {g.turnHandle()}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                else if forward {g.action()}
                if !g.state.atBank {held.removeAll();pad=PadInput();lastPose=nil;time=0;camera.recenter(g)}
                jump=false;return
            }
            if g.state.atOche && g.mode == .street {
                let leg=g.state.darts
                if key=="pause" {show(.pause)}
                else if leg?.restarting==true && (back || key=="f") {g.resetLeg()}
                else if back || key=="f" {g.leaveOche();camera.recenter(g)}
                else if key=="r" {g.resetLeg()}
                else if leg?.phase == .invite && ["left","right","up","down","w","a","s","d"].contains(key) {g.dartChoice()}
                else if forward {g.action()}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                if !g.state.atOche || leg?.phase == .invite || leg?.over==true || leg?.restarting==true || key=="r" {
                    held.removeAll();pad=PadInput();lastPose=nil;time=0
                }
                jump=false
                return
            }
            if g.state.atDeck && g.mode == .street {
                if key=="pause" {show(.pause)}
                else if back || key=="f" {g.leaveDeck();camera.recenter(g)}
                else if ["a","left","up","w"].contains(key) {g.selectGroove(-1)}
                else if ["d","right","down","s"].contains(key) {g.selectGroove(1)}
                else if forward {g.action()}
                else if key=="k" || key=="f5" {g.store()}
                else if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                held.removeAll();jump=false
                return
            }
            if g.state.atScope && g.mode == .street {
                if key=="escape" {show(.pause)}
                if key=="f" {g.toggleVehicle();camera.recenter(g);held.removeAll()}
                if key=="k" || key=="f5" {g.store()}
                if key=="l" || key=="f9" {g.load();camera.recenter(g)}
                if key=="e" || key=="return" {g.action();jump=false}
                return
            }
            if g.mode == .shop {
                g.shopKey(key)
                if g.mode == .street {camera.recenter(g);lastPose=nil;time=0;pad=PadInput()}
                if key != "q" && key != "r" {held.removeAll()}
                jump=false;return
            }
            if g.mode == .crane {
                g.craneInput(key)
                if g.mode != .crane {held.removeAll();pad=PadInput();lastPose=nil;time=0}
                jump=false;return
            }
            if g.mode == .field {g.fieldInput(key);held.removeAll();jump=false;return}
            if g.mode == .relay {g.relayInput(key);held.removeAll();return}
            if g.mode == .desk {g.deskInput(key);held.removeAll();jump=false;return}
            if g.mode != .street {
                if g.mode == .arrived && key=="b" {
                    g.firstPipFromBook()
                    camera.recenter(g)
                } else if case .summary=g.mode,key=="n" {
                    g.action();camera.recenter(g);openTapes(true)
                } else if g.conversation != nil && (up || dn) && !g.routeSheet {
                    g.replyBy(up ? -1:1)
                } else if key=="tab" && g.sceneRoute != nil {
                    g.routeSheet.toggle();g.sound?(.blip)
                } else if back {
                    switch g.mode {
                    case .failed:g.abandon();camera.recenter(g)
                    case .busted,.wrecked,.arrived,.summary,.sailing:g.action();camera.recenter(g)
                    default:g.mode = .street
                    }
                } else if forward {
                    g.action()
                    if g.mode == .street {camera.recenter(g)}
                } else if case .brief(BusShift.job)=g.mode,["a","d","left","right","g"].contains(key) {
                    g.chooseService()
                } else if case .brief(Pressing.contract)=g.mode,["a","d","left","right","g"].contains(key) {
                    g.marketRoute.toggle();g.sound?(.beep)
                } else if case .brief(GridCourse.job)=g.mode,["a","d","left","right","g"].contains(key) {
                    g.startEast.toggle();g.sound?(.beep)
                }
                held.removeAll();return
            }
            switch key {
            case "escape":
                if !g.wakeJo(instant:true) {show(.pause)}
            case "e","return":
                g.action()
                if g.fitting != nil || g.biscuitPage != nil || g.reader != nil || g.mode != .street || g.lens != nil || g.state.atScope || g.state.atDeck || g.state.atOche || g.state.atBank || g.atLoft || g.state.demoPage != nil || g.state.atGig || g.state.projecting {held.removeAll();jump=false;lastPose=nil;time=0}
            case "f":
                let afloat=g.state.aboard,biking=g.state.cycling
                g.toggleVehicle()
                if g.state.aboard != afloat || g.state.cycling != biking {camera.cam=0;camera.recenter(g);lastPose=nil}
            case "c":
                camera.cam=(camera.cam+1)%(g.state.driving ? 4:3)
                if g.state.aboard {
                    camera.recenter(g);g.say(["Stern","High chase","At the helm"][camera.cam],1.25)
                } else if g.state.cycling {
                    camera.recenter(g);g.say(["Behind the rack","High chase","Over the shoulder"][camera.cam],1.25)
                } else if g.state.driving {
                    camera.recenter(g)
                    g.say(["Chase","Wide chase","Bonnet","Right-hand drive"][camera.cam],1.25)
                }
            case "r":g.recover();camera.recenter(g)
            case "k","f5":g.store()
            case "l","f9":g.load();camera.recenter(g)
            case "m","tab":openMap()
            case "o":openAlbum()
            case "n":openTapes()
            case "j":
                g.pocketPaper()
                if g.reader != nil {held.removeAll();jump=false;lastPose=nil;time=0}
            case "g":
                if g.state.aboard || g.state.job != nil || g.state.goal != nil {g.target(nil)}
                else {g.target(g.world.district(g.state.pos)?.localPier ?? "end")}
            case "t":
                g.state.cycleRadioStation()
                g.band.tune(g)
                g.say(g.state.station==SlipwayRadio.dial ? SlipwayRadio.tuneNotice : stations[g.state.station])
                g.sound?(.blip)
            case "p":camera.startPhoto(g);ui.photoGuide=true;show(.photo)
            case "h":ui.showHUD.toggle()
            case "space":jump=true
            case "?","/":ui.previous = .play; show(.help)
            default:break
            }
        }
    }
    func drag(_ x:Float,_ y:Float) {
        guard !padPanel.visible else {return}
        ui.padActive=false
        switch ui.page {
        case .photo:camera.photoYaw-=x*0.008;camera.photoLift=clamp(camera.photoLift+y*0.005,-0.15,1.42)
        case .atlas:ui.pan+=V2(-x,y)/(ui.zoom*0.54)
        case .play:
            if game.fitting != nil || game.biscuitPage != nil || game.reader != nil || game.state.demoPage != nil || game.state.atBank || game.atLoft || game.state.atGig {return}
            if game.mode == .shop {game.workshop.turn(-x*0.008,y*0.006)}
            else if game.lens != nil {game.lens?.aim(V2(x,-y)*0.00178)}
            else {camera.spin(x*0.006,y*0.004,game.state.motoring)}
        default:break
        }
    }
    func scroll(_ amount:Float){
        guard !padPanel.visible else {return}
        ui.padActive=false
        if ui.page == .play,game.biscuitPage != nil || game.fitting != nil {
            if abs(amount)>0.44 {press(amount>0 ? "up":"down")}
            return
        }
        if ui.page == .play,let paper=game.reader {
            if abs(amount)>0.44 && paper.turn<0.14 {press(amount>0 ? "prev":"next")}
        }
        else if ui.page == .tickets {ticketWheel(amount)}
        else if ui.page == .play && game.mode == .shop {game.workshop.zoom=clamp(game.workshop.zoom*exp(-amount*0.042),0.64,1.21)}
        else if ui.page == .play && game.lens != nil {game.lens?.zoom(amount*0.062)}
        else if ui.page == .atlas {ui.zoom=clamp(ui.zoom*exp(amount*0.048),0.035,7)}
        else if ui.page == .photo {camera.photoDist=clamp(camera.photoDist-amount*0.26,2,42)}
    }
    func titleView()->Viewpoint {
        let a=ui.seconds*0.069
        return Viewpoint(eye:V3(0+sin(a)*3.1,18.6+cos(a)*0.64,33+cos(a)*2.5),target:V3(12,16.8,-6),fov:0.84)
    }
    func interpolate(_ elapsed:Double) {
        let g=game
        g.displayed=nil
        if let lastPose,lastPose.car?.id==g.state.car?.id && lastPose.aboard==g.state.aboard && lastPose.cycling==g.state.cycling && distance_squared(lastPose.pos,g.state.pos)<2.89 {
            let ratio=sat(Float(elapsed*60))
            var drawing=g.state
            drawing.pos=lerp(lastPose.pos,g.state.pos,ratio)
            drawing.yaw=lastPose.yaw+angle(g.state.yaw-lastPose.yaw)*ratio
            drawing.stepPhase=mix(lastPose.stepPhase,g.state.stepPhase,ratio)
            if drawing.cycling,let old=lastPose.bike,var bike=drawing.bike {
                bike.wheel=old.wheel+angle(bike.wheel-old.wheel)*ratio
                bike.crank=old.crank+angle(bike.crank-old.crank)*ratio
                bike.lean=mix(old.lean,bike.lean,ratio)
                drawing.steer=mix(lastPose.steer,drawing.steer,ratio)
                drawing.bike=bike
            }
            drawing.lift=mix(lastPose.lift,g.state.lift,ratio)
            drawing.cabJump=drawing.cabJump?.shown(from:lastPose.cabJump,ratio)
            drawing.visitor=drawing.visitor?.shown(from:lastPose.visitor,ratio)
            g.displayed=drawing
        }
    }
    private var hallAudio=HallAudioLink()
    /// A device read is timestamped; a reel read is at the next fixed tick boundary.
    func syncHallClock(_ position:SlipwayPosition?,frameTime:Double?=nil,lag:Double=0) {
        let offset=(frameTime.flatMap{now in position?.boundaryTime.map{now-$0}} ?? 0)-lag
        let sample:(ticket:UInt64,beat:Double)?=position.flatMap{ p in
            p.paused ? nil:(ticket:p.ticket,beat:p.beat)
        }
        hallAudio.update(game,audible:ui.audio,at:sample,offset:offset)
    }
    func update(_ delta:Double,slipway:SlipwayPosition?=nil,frameTime:Double?=nil) {
        if ui.page != .play || padPanel.visible {game.beatSync.clearAudio()}
        if padPanel.visible {return}
        let g=game
        let dt=Float(clamp(delta,0,0.10))
        game.displayed=nil
        ui.seconds+=dt;ui.statusSeconds-=dt;ui.modalTime+=dt
        func axis(_ pos:String,_ neg:String)->Float {(held.contains(pos) ? 1:0)-(held.contains(neg) ? 1:0)}
        let x=axis("d","a"),y=axis("w","s"),h=axis("right","left"),v=axis("up","down")
        switch ui.page {
        case .title,.tickets:
            view=titleView()
        case .play:
            if g.lens != nil {
                let pan=V2(x+h*0.44,v*0.69)+pad.right+pad.left*0.23
                liveLens(dt,pan,y+pad.gas+axis("=","-"))
            }
            else if g.mode == .shop {
                g.workshop.turn((axis("r","q")+pad.right.x)*dt*1.66,pad.right.y*dt*1.27)
                g.noticeClock-=dt;g.workshop.stamp=max(0,g.workshop.stamp-dt)
                view=g.workshop.viewpoint(g.state.car?.model ?? .hatch)
                lastPose=nil;time=0
            }
            else if g.mode == .arrived {
                view=camera.update(g,dt)
                lastPose=nil;time=0
            }
            else if g.mode == .desk {g.tickDesk(dt)}
            else if g.mode == .crane {
                let axis=V2(x,y)+V2(h,v)*0.37+pad.left
                g.tickCrane(dt,axis)
                view=camera.update(g,dt)
                lastPose=nil;time=0
                if g.mode != .crane {held.removeAll();pad=PadInput()}
            }
            else if g.mode == .field {
                g.tickRecorder(dt)
                view=camera.update(g,dt)
                lastPose=nil;time=0
            }
            else if g.mode == .relay {g.tickRelay(dt)}
            else if g.mode == .sailing {
                g.advancePassage(dt)
                if g.passage==nil {lastPose=nil;camera.recenter(g);time=0}
                view=camera.update(g,dt)
            } else if g.mode == .street && g.fitting != nil {
                g.fitting?.tick(dt)
                g.displayed=nil;lastPose=nil;time=0
                view=camera.update(g,dt)
            } else if g.mode == .street && g.biscuitPage != nil {
                // Keep the hands, camera and lid live while Jo reads a note.
                // Do not let foot input dismiss a choice or advance a deadline.
                g.displayed=nil;lastPose=nil;time=0
                g.stepBiscuits(dt)
                view=camera.update(g,dt)
            } else if g.mode == .street && g.reader != nil {
                g.displayed=nil;lastPose=nil;time=0
                g.readPaper(dt)
                if g.reader==nil {held.removeAll();pad=PadInput();jump=false;camera.recenter(g)}
                view=camera.update(g,dt)
            } else if g.mode == .street {
                let driving=g.state.motoring || g.state.sale?.mount==true
                if driving != lastDriving {
                    camera.recenter(g);lastDriving=driving
                }
                if !driving && !g.state.atDeck && !g.state.atScope && !g.state.atOche && !g.state.atBank && !g.atLoft && g.state.demoPage==nil && !g.state.atGig && !g.state.projecting && (h != 0 || v != 0) {camera.spin(h*dt*2.55,-v*dt*0.87,false)}
                if !g.state.atDeck && !g.state.atScope && !g.state.atOche && !g.state.atBank && !g.atLoft && g.state.demoPage==nil && !g.state.atGig && !g.state.projecting && pad.right != .zero {camera.spin(pad.right.x*dt*2.85,-pad.right.y*dt*1.23,driving)}
                camera.back=held.contains("x") || pad.rear
                var input=Control()
                input.gas=clamp(y+(driving ? v+pad.gas:pad.left.y),-1,1)
                input.steer=clamp(x+pad.left.x+(driving ? h:0),-1,1)
                if g.state.atScope || g.state.atOche || g.state.atBank || g.atLoft {
                    input.gas=clamp(y+v+pad.left.y,-1,1)
                    input.steer=clamp(x+h+pad.left.x,-1,1)
                }
                if g.state.projecting {input.gas=clamp(y+v+pad.gas+pad.left.y,-1,1)}
                if g.state.sale?.mount==true {
                    // Both thumb sticks have a job here. Triggers are still forward/reverse.
                    input.gas=clamp(y+pad.gas,-1,1)
                    input.forks=clamp(v+pad.right.y,-1,1)
                }
                input.brake=held.contains("space") || pad.brake
                input.horn = g.state.demoPage==nil && !g.state.atGig && !g.atLoft && !g.state.atBank && (held.contains("b") || pad.horn)
                input.run=held.contains("shift") || pad.run
                input.boost=held.contains("shift") || pad.sprint
                input.camera=camera.yaw
                g.showBand=ui.showHUD
                let usingDeck=g.state.atDeck || g.state.projecting
                time+=Double(dt)
                syncHallClock(slipway,frameTime:frameTime,lag:time)
                while time>=1.0/60 {
                    input.jump=jump;jump=false
                    lastPose=g.state
                    // Interpolation needs the previous transform only. Drop
                    // the lap buffer so append can keep its storage in place.
                    lastPose?.trial=nil
                    g.step(1/60,input);time-=1.0/60
                }
                if usingDeck && !g.state.atDeck && !g.state.projecting {
                    held.removeAll();pad=PadInput();lastPose=nil;camera.recenter(g)
                }
                interpolate(time)
                view=camera.update(g,dt)
            }
        case .atlas:
            ui.pan+=(V2(x,y)+pad.left)*dt*610/ui.zoom
            if pad.right.y != 0 {ui.zoom=clamp(ui.zoom*exp(pad.right.y*dt*2.4),0.035,7)}
        case .photo:
            camera.previewLight(g)
            camera.photoLens=clamp(camera.photoLens+(axis("q","e")+pad.left.x)*dt*0.72,0.24,1.32)
            camera.photoYaw-=dt*(x+h+pad.right.x)*1.83
            camera.photoLift=clamp(camera.photoLift+dt*(v+pad.right.y)*0.68,-0.15,1.37)
            camera.photoDist=clamp(camera.photoDist-(y+pad.left.y)*dt*12,2,48)
            view=camera.orbitView(g)
        default:break
        }
        if let override=cameraLock {view=override}
    }
    func draw(_ cb:MTLCommandBuffer,_ slot:Int,sync:Bool=false,forceWidth:Int?=nil,forceHeight:Int?=nil,test:Float=0)throws {
        let q=ui.preset
        try composer.fit(forceWidth ?? q.width,forceHeight ?? q.height)
        try composer.render(game,view,q,cb,slot,sync:sync,test:test) {canvas in
            if self.padPanel.visible {canvas.livePad(self.padPanel)}
            else if !self.exposing {canvas.draw(self.game,self.view,self.ui)}
        }
    }
}

extension Session {
    func dropPin(_ screen:V2) {
        guard !padPanel.visible else {return}
        guard ui.page == .atlas, screen.x>0 && screen.x<1040 && screen.y>0 && screen.y<820 else {return}
        if game.state.aboard {toast("Select a channel or a berth from the pilot chart");return}
        if game.state.job != nil {toast("Finish or drop the job before placing a pin");return}
        let items=ui.atlasItems(game)
        guard items.indices.contains(ui.atlasRow) else {return}
        let center=items[ui.atlasRow].p+ui.pan
        let p=center+(screen-V2(519,455))*V2(1,-1)/(ui.zoom*0.54)
        if ui.atlasGroup==4,let ground=SurveyLens.sites.min(by:{distance_squared($0.p,p)<distance_squared($1.p,p)}),
           distance(ground.p,p)*ui.zoom*0.54<16, game.pin(ground.p) {
            show(.play);return
        }
        if let j=game.berthSites.first(where:{distance($0.p,p)*ui.zoom*0.54<13}) {game.target(j.id);show(.play);return}
        if let site=game.catalog.markers.filter({game.streetSite($0) && game.world.sameLand($0.p,game.state.pos)}).min(by:{distance_squared($0.p,p)<distance_squared($1.p,p)}),distance(site.p,p)*ui.zoom*0.54<17 {
            if site.type == .port && game.world.crossing(site.id)==nil {toast("That ferry route is closed");return}
            game.target(site.id)
        } else if !game.pin(p) {toast("Pick a road in the district you are visiting");return}
        show(.play)
    }
}

extension Session {
    func workshopPoint(_ p:V2) {
        let w=game.workshop
        if p.x>1109 && p.x<1571 {
            if p.y>=183 && p.y<447,let car=game.state.car {
                let index=Int((p.y-183)/66)
                guard let row=Workshop.Row(rawValue:index) else {return}
                game.workshop.choose(row,car);game.noticeClock=0;game.sound?(.blip)
            } else if p.y>=696 && p.y<765 {press("return")}
            else if p.y>=790 && p.y<831 && p.x>1430 {press("escape")}
            else if p.x>=1124 && p.x<1554 && p.y>=546 && p.y<608 {
                let phase=(p.x-1124)/430
                if w.row == .paint {game.workshop.colour=min(w.chips.count-1,Int(phase*Float(w.chips.count)))}
                else if w.row == .wheels {game.workshop.wheel=Int((p.x-1124)/109)}
                game.noticeClock=0
            } else if p.y>486 && p.y<536 && p.x>1460 {press(p.x<1517 ? "left":"right")}
        } else if p.y>820 && p.x<220 {press("c")}
    }
}

extension Session {
    func dealerPoint(_ p:V2) {
        guard let d=game.state.demo,let page=d.page,
            let choice=DealerForm.button(p,cups:page == .cups) else {return}
        if page == .cups {
            if d.mugs.finished {press("e");return}
            guard d.mugs.ready,d.mugs.chosen==nil else {return}
            if choice != d.mugs.cursor {game.demoBrowse((d.mugs.cursor+1)%3==choice ? 1:-1)}
        } else if d.cursor != choice {game.demoBrowse(1)}
        press("e")
    }
}
