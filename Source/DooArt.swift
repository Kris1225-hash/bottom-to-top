import Foundation
import simd

extension Doo.Bird {
    var position:V3 {v3(Canting.centre,Canting.deck)+p}
    var breast:Basis {
        let floor=position+up*(0.112+0.011*feet)
        return Basis(floor,yaw,pitch,bank)
    }
    func shoulder(_ side:Float)->(Basis,Basis) {
        let open=1-fold
        let lift=cos(phase)*amplitude
        let angle=lift*open+fold*0.16
        let root=breast.moved(V3(side*0.035,0.012,0.013),side*fold*1.46,0,side*angle)
        let size:Float=0.106-0.036*fold
        let curl = -max(0,-sin(phase))*0.64*amplitude
        let flex=(0.10+curl)*open-0.17*fold
        let hand=root.moved(V3(side*size,0.003,0),side*(0.23*open+0.136*fold),-0.20*sin(phase)*amplitude*open,side*flex)
        return (root,hand)
    }
}

extension Mesh {
    func loftFlock(_ g:Game,_ cam:Viewpoint) {
        let eye=xz(cam.eye)
        guard Canting.near(eye,77) else {return}
        let old=t
        defer {t=old}
        if let flight=g.loft.round {
            pigeon(flight.first,cam.eye,flight.clock)
            pigeon(flight.second,cam.eye,flight.clock+0.8)
        } else {
            let book=g.state.loftBook ?? DooBook()
            let win=book.errand == .returnRing
            let s=Doo(wins:win ? max(0,book.wins-1):book.wins)
            var our=s.first,their=s.second
            if book.errand == .fetch {our.p=Doo.tam-V3(Doo.berth,0,0);our.yaw=pi}
            if win {their.p=Doo.senga-V3(Doo.berth,0,0);their.yaw=0}
            let clock=g.visible.clock
            our.yaw+=0.117*sin(clock*0.8);their.yaw+=0.22*sin(clock*0.67)
            pigeon(our,cam.eye,clock)
            pigeon(their,cam.eye,clock+1.77)
        }
    }
    /// All pose transforms are in metres. The chest and head are turned
    /// profiles. Shoulder, wrist, flight feathers and tail are articulated
    /// independently. The last two seconds pull the feet under the keel.
    func pigeon(_ bird:Doo.Bird,_ camera:V3,_ time:Float) {
        let gap=distance_squared(bird.position,camera)
        if gap>sq(120) {return}
        let near=gap<sq(5),medium=gap<sq(21)
        let c=bird.plumage.coat
        let rust=bird.plumage == .redChequer
        let night=rgb(0x192328),cere=rgb(0xf2e8d7),gold=rgb(0xffa641)
        let foot=rgb(0xc2695d),chin=rgb(rust ? 0x6a3e49:0x444164)
        let root=bird.breast
        let settled=bird.perched
        let fold=bird.fold,air=1-fold
        let breathe=sin(time*5.1)*0.0028
        // A convex ring pair shares all its tangents, including the two
        // seam vertices. The colour changes at the feather tract.
        func plumage(_ part:Basis,_ size:V3,_ color:V3,_ n:Int) {
            let ring=ringTables[n]
            let bands=n>=11 ? 6:n>=8 ? 4:3
            var low=part.p-part.y*size.y
            var previous:Float=0
            for row in 1...bands {
                let angle=pi*Float(row)/Float(bands)
                let high=part.p-part.y*(cos(angle)*size.y)
                let radius=max(0,sin(angle))
                var last=part.z*size.z
                for i in 1...n {
                    let unit=ring[i]
                    let next=part.x*(unit.x*size.x)+part.z*(unit.y*size.z)
                    let a=low+last*previous,b=low+next*previous
                    let d=high+last*radius,e=high+next*radius
                    let tint=color*(0.892+0.105*Float(row)/Float(bands))
                    if row>1 {tri(a,b,e,tint,.matte)}
                    if row<bands {tri(a,e,d,tint,.matte)}
                    last=next
                }
                low=high;previous=radius
            }
        }
        let measure=near ? 12:medium ? 8:5
        let chest=root.moved(V3(0,0.001+breathe,0.005),0,0.34*fold)
        plumage(chest,V3(0.057,0.062,0.114),c.body,measure)
        let neck=root.moved(V3(0,0.027+fold*0.037,0.075+air*0.019),0,-air*1.08)
        plumage(neck,V3(0.039,0.060,0.043),c.neck,measure)
        let nod=settled ? 0.61*pow(max(0,cos(1.72*time)),12):0
        let turn=settled ? sin(time*2.25)*0.45+0.26*sin(time*1.302):0
        let skull=root.moved(V3(0,0.110-0.062*air-nod*0.049+breathe,0.084+air*0.047+0.039*nod),turn,-nod-0.44*bird.pitch,-bird.bank*0.69)
        if medium {
            plumage(neck.moved(V3(0,-0.021,0.004)),V3(0.042,0.025,0.044),chin*1.21,measure)
        }
        plumage(skull,V3(0.034,0.037,0.041),c.body*0.94,measure)
        if medium {
            t=skull.moved(V3(0,-0.003,0.046),0,-1.706)
            cylinder(.zero,0.0104,0.042,night,9,.matte,top:0.0016)
            plumage(skull.moved(V3(0,0.004,0.035)),V3(0.0105,0.0068,0.013),cere,7)
        }
        for side:Float in [-1,1] {
            if near {
                t=skull.moved(V3(0.032*side,0.0055,0.0126),-0.21*side)
                axle(.zero,0.0082,0.005,rgb(0xcfaa88),12)
                axle(V3(0.00282*side,0,0),0.00632,0.002,gold,11)
                axle(V3(0.004*side,0,0),0.0042,0.002,night,11)
                axle(V3(0.0052*side,0.0013,0.001),0.00126,0.001,cere,6)
            }
            if bird.feet>0.08 && medium {
                let footRoot=Basis(bird.position,bird.yaw)
                let ankle=footRoot.at(V3(0.021*side,0.026,0.005))
                let joint=lerp(root.at(V3(0.022*side,-0.018,-0.085)),ankle,bird.feet)
                segment(root.at(V3(0.024*side,-0.029,-0.013)),joint,0.009,foot)
                let toe=lerp(joint,footRoot.at(V3(0.022*side,0.005,0.009)),bird.feet)
                segment(joint,toe,0.006,foot)
                for x in -1...1 {
                    segment(toe,toe+footRoot.rotate(V3(Float(x)*0.016,-0.002,0.038-0.01*Float(abs(x)))),0.0043,foot)
                }
                segment(toe,toe-footRoot.z*0.026,0.0048,foot)
                if side==1 && bird.feet>0.83 {
                    t=footRoot.moved(V3(0.021,0.017,0.007))
                    cylinder(.zero,0.0064,0.008,rust ? gold:rgb(0x398ea6),7,.paint)
                }
            }
            let (arm,hand)=bird.shoulder(side)
            let lift:Float=cos(bird.phase)*bird.amplitude
            let swept=1-fold*0.56
            if fold>0.01 {
                // The coarse breast has a flatter flank. Sink the inner
                // side of its wing cover into the body at the distant level.
                let overlap:Float=medium ? 0:0.010
                let cover=root.moved(V3((0.047-overlap)*side,0.003,-0.017),0,0.08)
                plumage(cover,V3(0.016*fold+overlap,0.054*fold,0.097*fold),c.wing,measure)
                if near {
                    t=cover
                    for j in 0..<2 {
                        for k in 0..<5 {
                            let x:Float=Float(k)*0.017
                            let rise:Float=sqrt(max(0,1-sq((x-0.036)/0.098)))
                            let z:Float=0.032-x-Float(j)*0.022
                            let y:Float=0.021-Float(j)*0.021-0.12*x
                            let spot=V3((0.0149*rise)*side,y,z)*fold
                            plumage(t.moved(spot),V3(0.0026,0.0056,0.009)*fold,c.marks*1.07,5)
                        }
                    }
                }
            }
            // Primary feathers close like a fan. A short lag in the hand
            // leaves the tips higher than the wrist on the recovery stroke.
            let armSpan:Float=0.106-0.036*fold
            let n=near ? 9:medium ? 7:4
            func edge(_ i:Int)->V3 {
                let u=Float(i)/Float(n)
                let taper:Float=1-0.62*pow(u,2)
                let length:Float=0.185*swept*(0.84+0.21*sin(4.21*u)-0.34*u*u)
                let v:Float=(0.051-0.194*u)*air
                return hand.at(V3(length*side,0.003+0.011*air*lift*taper,v))
            }
            if air>0.018 {
                let width:Float=0.053*air
                let a=arm.at(V3(0,0,width)),b=arm.at(V3(0,-0.007,-width*1.64))
                let d=arm.at(V3(side*armSpan,0.011,width*0.99))
                let e=arm.at(V3(side*armSpan,-0.004,-width*1.82))
                quad(a,b,e,d,c.wing,normal:arm.y)
                for i in 0..<n {
                    let u=Float(i)/Float(n),v=Float(i+1)/Float(n)
                    let head=lerp(d,e,u),into=lerp(d,e,v)
                    let top=edge(i),low=edge(i+1)
                    let end=lerp(top,low,0.935)
                    let shaft=lerp(head,top,0.528),base=lerp(into,low,0.49)
                    quad(head,into,base,shaft,c.wing*(1-Float(i%3)*0.043),normal:hand.y)
                    quad(shaft,base,lerp(end,base,0.075),lerp(top,shaft,0.039),c.marks,normal:hand.y)
                    quad(lerp(top,shaft,0.039),lerp(end,base,0.075),end,top,c.tail,normal:hand.y)
                    if near || medium {
                        let inner=lerp(a,b,u),outer=lerp(a,b,v)
                        let tip=lerp(inner,head,0.79)
                        tri(inner+arm.y*0.002,outer+arm.y*0.002,tip+arm.y*0.004,c.marks*1.36,normal:arm.y)
                    }
                }
            }
        }
        let spread:Float=0.036+air*0.041
        let hinge=root.moved(V3(0,0.014,-0.058),0,-0.112*air+fold*0.092)
        let count=medium ? 8:4
        for index in 0..<count {
            let lo=2*Float(index)/Float(count)-1,hi=2*Float(index+1)/Float(count)-1
            let a=hinge.at(V3(lo*0.024,0,0)),b=hinge.at(V3(hi*0.024,0,0))
            let d=hinge.at(V3(lo*spread,-0.012*lo*lo,-0.147+lo*lo*0.018))
            let e=hinge.at(V3(hi*spread,-0.012*hi*hi,-0.147+hi*hi*0.018))
            let x=lerp(a,d,0.76),y=lerp(b,e,0.76)
            quad(a,b,y,x,c.tail*(index%2==0 ? 0.91:1),normal:hinge.y)
            quad(x,y,e,d,c.marks,normal:hinge.y)
        }
        t = .identity
    }
}
