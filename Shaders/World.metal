#include <metal_stdlib>
#if ENABLE_RT
#include <metal_raytracing>
#endif
using namespace metal;
struct Vtx {
    float3 p;
    short4 normal;
    uchar4 color;
    uint mat;
};
struct Frame {
    float4x4 vp,lightVP;
    float4 eyeTime,lookFov,viewX,viewY,sun,weather,carPos,forward,police,info,wake,lantern,studio;
    float4 lamps[12];
    float4 beamL,beamR,across,rear;
    float4 trafficLamps[12];
    float4 storm; // x is precipitation, independent of water held by the road
    float4 arcade[3]; // sill XYZ, signed half-span across the window
    float4 blades[3];
    float4 responding[2];
    float4 spot,cone;
};
struct Vary {
    float4 position [[position]];
    float3 world;
    half3 normal;
    half3 tint;
    uint mat [[flat]];
    half3 pane;
};
float3 paneAddress(short marker,uchar u) {
    if(marker>=0) return float3(0.);
    const uint code=uint(-int(marker)-1);
    float columns=1.f+float((code>>2)&15);
    float rows=1.f+float((code>>1)&1);
    return float3(float(u)/255.f*columns,float(code&1)*rows,float((code>>6)+1));
}
float3 meadowWind(float3 p,float height,float t) {
    float wave=dot(p.xz,float2(.51,.27))+t*1.65;
    float strength=height*(.033+.023*sin(wave*.43+t*.36));
    p.xz+=strength*float2(sin(wave)+.37,.44*cos(wave*.75));
    return p;
}
vertex Vary world_vertex(const device Vtx *v [[buffer(0)]], constant Frame &fr [[buffer(1)]],uint id [[vertex_id]]){
    Vary out;
    float3 p=v[id].p;
    out.mat=v[id].mat;
    // Reserve one normal marker for the wildlife shutter. It is disjoint
    // from normal occlusion (0..32000) and window addresses (<0).
    out.pane=v[id].normal.w==32767 ? half3(0.h,0.h,-half(v[id].color.w)):half3(paneAddress(v[id].normal.w,v[id].color.w));
    if(out.mat>=33 && out.mat<=38) {
        out.pane=half3(half(v[id].normal.w)/512.h-2.h,half(v[id].color.w)/12.h,0.h);
    }
    if(out.mat==49u) out.pane=half3(half(v[id].normal.w)/32000.h,half(v[id].color.w)/127.5h-1.h,0.h);
    if(out.mat==48u) out.pane.x=half(v[id].color.w)*(1.h/255.h);
    if(out.mat==22) p=meadowWind(p,float(v[id].color.w)/255.,fr.eyeTime.w);
    out.position=fr.vp*float4(p,1);
    out.world=p;
    out.normal=half3(v[id].normal.xyz)*(1.h/32000.h);
    out.tint=half3(v[id].color.rgb)*(1.h/255.h);
    return out;
}
vertex float4 depth_vertex(const device Vtx *v [[buffer(0)]], constant Frame &fr [[buffer(1)]],uint id [[vertex_id]]){
    float3 p=v[id].p;
    if(v[id].mat==22) p=meadowWind(p,float(v[id].color.w)/255.,fr.eyeTime.w);
    return fr.lightVP*float4(p,1.);
}
struct SkyVary {float4 position [[position]]; float2 uv;};
vertex SkyVary sky_vertex(uint id [[vertex_id]]) {
    float2 p=float2(id==1?3.:-1.,id==2?3.:-1.);
    SkyVary s={float4(p,0.,1.),p};
    return s;
}
float hash2(float2 p){
    float3 p3=fract(p.xyx*float3(.1031,.1030,.0973));
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float smoothNoise(float2 p){
    float2 i=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash2(i),hash2(i+float2(1,0)),u.x),mix(hash2(i+float2(0,1)),hash2(i+1.),u.x),u.y);
}
float3 horizon(constant Frame &fr) {
    float3 day=mix(float3(.805,.864,.876),float3(1,.723,.53),fr.weather.x);
    return mix(float3(.121,.181,.264),mix(day,float3(.602,.666,.697),fr.storm.x*.76),fr.sun.w);
}
float3 atmosphere(float3 v,constant Frame &fr) {
    float3 top=mix(float3(.098,.451,.772),float3(.226,.435,.699),fr.weather.x);
    top=mix(top,float3(.365,.449,.539),fr.storm.x*.79);
    top=mix(float3(.027,.046,.097),top,fr.sun.w);
    return mix(horizon(fr),top,pow(saturate(v.y*1.55),.5));
}
float3 finishColor(float3 c) {
    c=mix(c,c*c*(3.0-2.0*min(c,1.)),.12);
    return saturate(c);
}
// A pair of opposing lantern beams. Integrate a narrow, widening shaft
// through coastal mist up to the visible surface. This is an atmospheric
// effect controlled by the lens position, separate from Metal's ray queries.
float3 coastalMist(float3 view,float limit,constant Frame &fr) {
    float3 delta=fr.lantern.xyz-fr.eyeTime.xyz;
    float az=fr.eyeTime.w*.486+(fr.lantern.z>30000.?1.17:0.);
    float3 axis=float3(cos(az),0.,sin(az));
    float parallel=dot(view,axis);
    float denom=max(.0008,1.-parallel*parallel);
    float toLens=dot(delta,view);
    float along=clamp((toLens-parallel*dot(delta,axis))/denom,0.,limit);
    float3 q=along*view-delta;
    float reach=dot(q,axis);
    float radius=.72+abs(reach)*.055;
    float3 offset=(q-axis*reach)/radius;
    float width=dot(offset,offset);
    float mask=smoothstep(0.,min(12.,radius*2.),along);
    float body=exp(-width*1.93)*mask*(1.-smoothstep(22.,310.,abs(reach)));
    float3 miss=delta-view*toLens;
    float glare=exp(-length(miss)*.85)*smoothstep(-.05,1.,toLens)*smoothstep(-1.9,.5,limit-toLens);
    float focus=pow(abs(parallel),28.);
    float strength=body*(.205+.142*fr.storm.x+.15*focus)+glare*(.5+1.6*focus);
    return float3(1.,.789,.423)*strength*fr.lantern.w;
}
// Scattering on the visible segment of a camera ray. Smoothly terminate
// at its nearest surface. Only the separate incident light below traces
// an occlusion ray, never this atmospheric approximation.
float3 kiteMist(float3 view,float limit,constant Frame &fr) {
    float3 v=fr.eyeTime.xyz-fr.spot.xyz;
    float3 axis=fr.cone.xyz;
    float along=dot(v,axis),aim=dot(view,axis),toEye=dot(v,view);
    float side2=max(.0001,1.-aim*aim);
    float travel=clamp((along*aim-toEye)/side2,0.,limit);
    float reach=along+aim*travel;
    float3 side=v+view*travel-axis*reach;
    float width=.15+max(reach,0.)*fr.cone.w;
    float edge=dot(side,side)/(width*width);
    float nearLens=clamp(-toEye,0.,limit);
    float3 rayEnd=v+view*nearLens;
    float bright=exp(-dot(rayEnd,rayEnd)/.46)*smoothstep(.27,.89,-aim);
    float path=smoothstep(0.,min(6.,width),reach)*(1.-smoothstep(65.,202.,reach));
    float scatter=(.082+.092*fr.storm.x)*path*exp(-1.54*edge);
    scatter*=min(2.2,rsqrt(.07+side2))*(1.-smoothstep(180.,400.,travel));
    return float3(.64,.82,1.)*(bright*.67+scatter)*fr.spot.w*(1.-.76*fr.sun.w);
}
float kiteBeam(float3 p,constant Frame &fr) {
    float3 offset=p-fr.spot.xyz;
    float reach=dot(offset,fr.cone.xyz);
    if(reach<.31 || reach>=211.) return 0.;
    float r=.10+fr.cone.w*reach;
    float3 side=offset-fr.cone.xyz*reach;
    float ratio=dot(side,side)/(r*r);
    return fr.spot.w*(1.-smoothstep(.53,1.,ratio))*(1.-smoothstep(140.,211.,reach))
           *(.78+.22*saturate(1.-ratio))/(1.+.000124*reach*reach);
}
fragment half4 sky_fragment(SkyVary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    float3 d=normalize(fr.lookFov.xyz+fr.lookFov.w*(fr.viewX.xyz*in.uv.x*fr.viewX.w+fr.viewY.xyz*in.uv.y));
    float3 c=atmosphere(d,fr);
    float sun=max(dot(d,fr.sun.xyz),0.);
    if(d.y>-.025) {
        float2 p=d.xz/(.075+max(0.,d.y));
        p=p*1.3+fr.eyeTime.xz*.00052+float2(fr.eyeTime.w*.006,0.);
        float mask=.52*smoothNoise(p)+.27*smoothNoise(p*2.21)+.14*smoothNoise(p*4.65)+.07*smoothNoise(p*9.2);
        float clouds=smoothstep(.492-.175*fr.storm.x,.699-.1*fr.storm.x,mask)*smoothstep(-.01,.085,d.y);
        float3 vapor=mix(float3(.165,.211,.302),mix(float3(1.,.977,.898),float3(.628,.695,.756),fr.storm.x),fr.sun.w);
        c=mix(c,vapor*(1.08-.24*clouds),clouds*.86);
        float glint=step(.9988,hash2(floor(d.xz/(d.y+.15)*280.)));
        c+=glint*(1.-fr.sun.w)*smoothstep(.0,.3,d.y)* .62;
    }
    float3 solar=mix(float3(.65,.78,1),float3(1.,.774,.48),fr.sun.w);
    c+=solar*(pow(sun,22.)*.24+pow(sun,275.)*.55+smoothstep(.99956,.99973,sun)*.88)*(1.-fr.storm.x*.72);
    if(fr.lantern.w>0.) c+=coastalMist(d,fr.viewY.w,fr);
    if(fr.spot.w>0.) c+=kiteMist(d,fr.viewY.w,fr);
    return half4(half3(finishColor(c)),1);
}
float mappedShadow(float3 p,float3 n,constant Frame &fr,depth2d<float> sh) {
    float4 clip=fr.lightVP*float4(p+n*.054,1.);
    float2 uv=float2(.5,-.5)*clip.xy+.5;
    float fade=smoothstep(.78,.995,max(abs(clip.x),abs(clip.y)));
    if(fade>=1.0) return 1.;
    constexpr sampler smp(filter::linear,address::clamp_to_edge,compare_func::less_equal);
    float radius=.57/fr.info.x;
    float z=clip.z-.00027;
    float a=sh.sample_compare(smp,uv+float2(-radius,-radius),z);
    float b=sh.sample_compare(smp,uv+float2(radius,-radius),z);
    float c=sh.sample_compare(smp,uv+float2(-radius,radius),z);
    float d=sh.sample_compare(smp,uv+float2(radius,radius),z);
    return mix((a+b+c+d)*.25,1.,fade);
}
// Travelling swells cross the bay obliquely. Their analytical slopes
// carry the long reflection while short, wind-driven ripples fade with
// pixel footprint. The loch is sheltered from the prevailing wind.
float3 ripple(float3 p,constant Frame &fr,thread float &k) {
    float a=fr.eyeTime.w;
    float2 q=float2(dot(p.xz,float2(.865,.502)),dot(p.xz,float2(-.502,.865)));
    float dist=distance(p,fr.eyeTime.xyz);
    float high=1.-smoothstep(32.,174.,dist);
    // Long, slow bends vary crest spacing and keep the two train
    // directions from forming a repeating diamond pattern at distance.
    float band=smoothNoise(q*.049+float2(.007,.021)*a);
    float shape=smoothNoise(q*float2(.133,.19)+float2(-.027,.018)*a);
    q+=float2(band*2.62+shape,shape*3.87+band);
    float along=sin(q.y*1.39+q.x*.27-.96*a+.78*sin(.44*q.x+.46*a));
    float across=sin(q.x*.71-q.y*2.34+1.33*a+.38*sin(.31*q.y))*(.38+.58*shape);
    float roll=cos(q.x*.61+.49*q.y-.86*a);
    float2 wind=q*float2(.91,3.97)+float2(.37,-.76)*a;
    float tiny=(smoothNoise(wind)-.5)*high;
    float small=(smoothNoise(q*float2(.47,1.74)+float2(-.32,.61)*a)-.5);
    k=.654+.108*along+.084*across+.12*roll+.36*small+.24*tiny;
    float2 slope=float2(.041*roll+.025*across+.06*tiny,.063*along-.047*across+.119*small+.083*tiny);
    float intensity=(p.y>20.?.53:.91)*(1.+.59*fr.storm.x)*(1.-.74*smoothstep(37.,341.,dist));
    slope*=.66+.53*band+.28*shape;
    float2 v=float2(.865*slope.x-.502*slope.y,.502*slope.x+.865*slope.y);
    return normalize(float3(v.x*intensity,1.,v.y*intensity));
}
// The bow fronts and propeller wash live on the same reflective water
// surface as the rest of the sea. Their origin moves with Northline.
float foamTrail(float2 position,float wave,constant Frame &fr) {
    float2 motion=fr.wake.zw;
    float speed=length(motion);
    if(speed<.002) return 0.;
    float2 dir=motion/speed;
    float2 q=position-fr.wake.xy;
    float behind=-dot(q,dir);
    float lateral=dot(q,float2(dir.y,-dir.x));
    float side=abs(lateral);
    if(fr.storm.z>.5) {
        // Curved planing wake. The ridges originate just inside the
        // inflated collar and the outboard leaves a narrow central wash.
        if(behind< -3.4 || behind>39. || side>23.) return 0.;
        float aft=max(behind-1.,0.);
        float turn=clamp(fr.storm.y,-.092,.092);
        side=abs(lateral-turn*aft*aft*.375/(1.+aft*.042));
        float boil=smoothNoise(position*1.84+dir*fr.eyeTime.w*2.4);
        float ripple=smoothNoise(float2(side*1.9,behind*.93-fr.eyeTime.w*4.));
        float chop=(boil-.5)*.49+(wave-.57)*.4;
        float ridge=1.24+behind*.292+chop;
        float fade=1.-smoothstep(5.,36.,behind);
        float width=.27+.043*aft;
        float outer=(1.-smoothstep(.021,width,abs(side-ridge)))*smoothstep(-3.3,-1.55,behind);
        float wash=(1.-smoothstep(.04,.78+aft*.093,side+chop))*smoothstep(2.36,3.82,behind);
        float curl=1.-smoothstep(.01,width*1.16,abs(side-ridge+.65+.052*aft));
        return speed*fade*saturate((outer+wash*.92+curl*.41*smoothstep(-1.,2.,behind))*(.25+.64*boil+.74*ripple));
    }
    if(behind< -15. || behind>83. || side>33.) return 0.;
    float time=fr.eyeTime.w;
    float2 along=float2(side,behind);
    float fleck=smoothNoise(position*2.05+dir*time*1.2);
    float boil=smoothNoise(along*float2(.71,.45)-float2(0,time*1.6));
    float chop=(wave-.64)*.9+(boil-.52)*1.15;
    float edge=5.30+behind*.309-min(0.,behind+5.)*-.197+chop;
    float width=1.02+max(0.,behind)*.060;
    float outer=1.-smoothstep(.08,width,abs(side-edge));
    float curl=1.-smoothstep(.15,width*1.9,abs(side-edge+width*1.6));
    float sweep=(outer+.48*curl)*smoothstep(-15.,-10.,behind)*(1.-smoothstep(6.,68.,behind));
    float tray=max(0.,behind-13.);
    float wash=(1.-smoothstep(1.,5.+tray*.116,side+chop));
    wash*=smoothstep(11.,16.,behind)*(1.-smoothstep(23.,83.,behind));
    float foam=(sweep*.98+wash*.88)*(.55+.34*boil+.43*fleck+.29*chop);
    return speed*saturate(smoothstep(.20,1.0,foam)*.76+foam*.16);
}
// No colour history. The reflected radiance comes from the closest
// triangle hit or the sky. Shoals and foam modulate the surface itself.
float3 water(float3 p,float3 d,float dist,float3 mask,float shadow,constant Frame &fr,float4 bounce){
    float k;
    float3 n=ripple(p,fr,k);
    bool loch=p.y>20.;
    float3 reflected=reflect(d,n);
    float fresnel=pow(saturate(1.+dot(d,n)),4.);
    float sun=fr.sun.w;
    float depth=max(0.,(.5-mask.r)*16.);
    float beach=max(mask.g,mask.b);
    float coast=max(1.-smoothstep(.0,7.9,depth),beach*beach);
    float3 deep=loch ? float3(.086,.196,.216):float3(.058,.213,.285);
    float3 shallows=loch ? float3(.282,.354,.295):float3(.079,.412,.416);
    float3 tint=mix(deep,shallows,coast*.8)*(.20+.80*sun);
    tint*=1.02+.31*(k-.67);
    float band=smoothNoise(p.xz*float2(.043,.068)+fr.eyeTime.w*.013);
    tint*=.847+.314*band;
    float3 sky=atmosphere(reflected,fr);
    float3 env=mix(sky*.79,bounce.xyz,bounce.w);
    float gloss=.135+.56*fresnel+.51*bounce.w*(1.-fresnel);
    float3 c=mix(tint,env,gloss);
    float sparkle=pow(saturate(dot(reflected,fr.sun.xyz)),376.);
    c+=float3(1.,.855,.64)*sparkle*1.24*sun*shadow*(1.-.76*fr.storm.x);
    float foam=loch ? 0.:smoothstep(.906,1.078,k)*smoothstep(.55,.77,band)*.19;
    if(depth<7.91 || beach>.017) {
        float t=fr.eyeTime.w;
        float2 x=p.xz;
        float eddy=smoothNoise(x*.64+float2(.38,-.21)*t);
        float2 braid=x*2.31+float2(.22,-.46)*t+eddy*1.1;
        float lace=.6*smoothNoise(braid)+.4*smoothNoise(braid*2.47+.5*t);
        float beachDist=min(depth*2.45,(1.-mask.b)*21.);
        float contact=min(beachDist,(1.-mask.g)*12.);
        float breakZone=contact+1.58*(k-.6)+1.45*(eddy-.5);
        float phase=breakZone*(loch ? 3.9:2.27)+t*2.41+sin(x.x*.27+x.y*.21-.43*t)*1.17;
        float wave=.5+.5*cos(phase);
        float extent=(loch ? 1.34:5.04)*(1.+fr.storm.x*.55);
        float rim=1.-smoothstep(.12,loch ? .48:1.26,breakZone);
        float froth=(1.-smoothstep(.0,extent,breakZone))*smoothstep(.4,1.22,wave+lace*.53);
        float wash=saturate(rim*.58+froth*.98);
        float flecks=smoothstep(.21,.69,lace+eddy*.25+wave*.117);
        foam=max(foam,wash*(.36+.64*flecks)*(loch ? .49:1.));
        foam*=1.-.86*smoothstep(100.,336.,dist);
        c+=float3(.019,.053,.051)*coast*wave*sun;
    }
    // Long rakes of foam in the Pentland Firth. The largest crests
    // stay visible from the high cliff. Reduce the sky contribution only
    // between crests, preserving the sun path and reflected geometry.
    if(p.z>36352. && p.x>0. && dist>97.) {
        float gale=smoothstep(97.,246.,dist)*smoothstep(36352.,36422.,p.z);
        float t=fr.eyeTime.w;
        float swell=.079*p.x+.382*(p.z-36400.)+.65*t+3.7*band;
        float rake=smoothNoise(float2(.071*p.x+.029*t,.175*p.z-.067*t));
        float comb=sin(swell+2.*rake)*.5+.5;
        float low=(.82+.18*comb)*(.83+.39*rake);
        float3 blue=float3(.036,.201,.241)*(.21+.79*sun)*low;
        c=mix(c,blue,gale*.48*(1.-.88*bounce.w)*(1.-sparkle));
        float crest=smoothstep(.86,.985,comb)*smoothstep(.58,.79,rake);
        foam=max(foam,gale*(.22+.15*fr.storm.x)*crest);
    }
    if(any(fr.wake.zw!=float2(0.))) foam=max(foam,foamTrail(p.xz,k,fr));
    float3 white=mix(float3(.832,.927,.93),float3(1.,.887,.773),fr.weather.x*.52);
    c=mix(c,white*(.22+.78*sun),foam);
    return c*(1.-.23*sun*(1.-shadow));
}

// A narrow pound with stone walls. In still water the chimney and lamps
// keep their reflected shapes instead of breaking up in coastal surf.
float3 canal(float3 p,float3 d,float3 mask,float shadow,constant Frame &fr,float4 bounce){
    float phase;
    float3 n=normalize(mix(float3(0,1,0),ripple(p,fr,phase),.18));
    float3 reflected=reflect(d,n);
    float fresnel=pow(saturate(1.+dot(d,n)),4.);
    float sun=fr.sun.w;
    float3 sky=atmosphere(reflected,fr);
    float3 env=mix(sky*.73,bounce.xyz,bounce.w);
    float3 peat=mask*(.18+.63*sun)*(.89+.15*smoothNoise(p.xz*.36+fr.eyeTime.w*.04));
    float3 colour=mix(peat,env,.17+.53*fresnel+.52*bounce.w*(1.-fresnel));
    float glint=pow(saturate(dot(reflected,fr.sun.xyz)),512.);
    return colour+float3(.92,.80,.57)*glint*.78*sun*shadow*(1.-.77*fr.storm.x);
}
// Local light from the console strip and two pendants modelled in Blender.
float mixerLamp(float3 v,float3 normal) {
    float l2=max(.025,dot(v,v));
    return (.19+.81*saturate(dot(normal,v)*rsqrt(l2)))/(1.+l2*.54);
}
// A steady enamel face with a gentle fluctuation on the tubing.
float signSupply(float t) {
    return .97+.022*sin(2.84*t)+.008*sin(4.29*t);
}
float3 signEmission(uint m,float3 c,constant Frame &fr) {
    float tube=m==44u ? .914*signSupply(fr.eyeTime.w):.612;
    return c*(tube-.47*fr.sun.w);
}

// Three long display lights under the V6 canopies. The diffuse term
// accounts for the direction of the display case. It lights the stock,
// inside face of each pier and the short walk to the kerb. Glazing and
// reflection rays are separate, as are the shadow rays from lamp posts.
float3 arcadeWash(float3 p,float3 n,float3 c,float3 r,float shine,constant Frame &fr) {
    if(fr.arcade[0].w==0.)return 0;
    float3 result=0;
    for(int i=0;i<3;i++) {
        float4 lamp=fr.arcade[i];
        float3 q=p-lamp.xyz;
        float across=abs(q.z)-abs(lamp.w);
        float front=q.x*sign(lamp.w);
        if(across>5. || front < -1.3 || front>10. || q.y>5.2 || q.y<-.56)continue;
        float3 light=i==0?float3(1.,.682,.398):i==1?float3(.634,.925,.998):float3(1.,.581,.382);
        float3 v=float3(-q.x,2.62-q.y,-sign(q.z)*max(0.,across+.21));
        float d2=max(.031,dot(v,v));
        float3 toSource=v*rsqrt(d2);
        float shade=(.32+.68*saturate(dot(toSource,n)));
        float inside=(1.-smoothstep(-.24,.22,across))*(1.-smoothstep(.13,.7,front));
        float bounce=(1.-smoothstep(2.2,4.,q.y))*(1.-smoothstep(0.,1.6,across));
        float fade=(1.-smoothstep(21.,86.,d2))*smoothstep(-1.3,-.89,front);
        float strength=i==1?.618:.932;
        float power=(.999-.60*fr.sun.w)*strength*fade;
        float specular=shine*pow(saturate(dot(r,toSource)),42.);
        float direct=shade*8./(5.+d2);
        result+=light*power*((direct+.31*inside+.12*bounce)*c+specular*.57);
        float3 bulb=p-fr.blades[i].xyz;
        float range=dot(bulb,bulb);
        if(range<9.) {
            float3 hue=i==0 ? float3(.99,.261,.134):i==1 ? float3(.156,.893,1.):float3(1.,.515,.153);
            float diffuse=saturate(dot(n,-bulb)*rsqrt(.05+range));
            float falloff=(1.-smoothstep(1.,9.,range))/(1.+range*.76);
            result+=hue*c*(.19+diffuse*.61)*signSupply(fr.eyeTime.w)*falloff*(1.-.86*fr.sun.w);
        }
    }
    return result;
}

bool underGrid(float3 p) {
    return abs(p.x)<14.69 && abs(p.z)<8.51 && p.y<6.22;
}
float3 houseKey(float3 q) {
    // Centre stand lamp, then the two ceiling strips over the floor.
    float3 stage=float3(1.24,5.12,-1.45);
    float3 house=float3(clamp(q.x*.79-1.41,-11.29,11.33),5.32,clamp(q.z*.88+2.06,1.16,6.98));
    float weight=smoothstep(-2.92,-1.55,q.z)+(1.-smoothstep(-2.92,-1.55,q.z))*smoothstep(6.74,7.44,abs(q.x));
    return mix(stage,house,weight);
}
float3 boothLighting(float3 p,float3 n,float3 c,float3 shaded,constant Frame &fr,float keyVisibility) {
    if(fr.studio.w==0.) return shaded;
    float3 r=p-fr.studio.xyz;
    if(fr.studio.w < -5.5) {
        const float3 turn=float3(-1,1,-1);
        float3 q=r*turn,nn=n*turn;
        if(abs(q.x)>14.72 || abs(q.z)>8.54 || q.y<-.088 || q.y>8.37) return shaded;
        float t=fr.eyeTime.w;
        float crowd=saturate(-6.-fr.studio.w);
        float3 amber=float3(1.30,.61,.25),blue=float3(.27,.71,.99),peach=float3(1.30,.59,.52);
        float3 col=float3(.245,.185,.157)+float3(.162,.277,.316)*(.42+.53*fr.sun.w)*(.87+.37*nn.y);
        // Clerestory, paired sconces, and a shaded lamp over the tape machine.
        float ax=abs(q.x),az=abs(q.z);
        float edgeX=14.45-ax,edgeZ=8.23-az;
        float3 lamp=float3(copysign(14.05,q.x),3.35,copysign(az<4.15 ? 2.72:5.45,q.z));
        float3 lamp2=float3(copysign(ax<10.15 ? 7.25:13.05,q.x),3.35,copysign(7.85,q.z));
        col+=amber*(1.84*mixerLamp(lamp-q,nn)+2.1*mixerLamp(lamp2-q,nn));
        col+=blue*(.5+fr.sun.w)*mixerLamp(float3(clamp(q.x,-11.,11.),5.37,copysign(7.95,q.z))-q,nn);
        float wash=mixerLamp(float3(-.37,2.04,3.39)-q,nn);
        col+=float3(.98,.76,.53)*1.1*wash;
        float stage=(1.-smoothstep(5.45,7.32,ax))*(1.-smoothstep(-3.45,1.4,q.z));
        float3 key=houseKey(q)-q;
        float wrap=saturate(.23+.77*dot(nn,normalize(key)));
        float direct=keyVisibility*wrap;
        col*=.78+.22*keyVisibility;
        col+=float3(.308,.231,.162)*direct*(1.-stage);
        float3 foot=float3(clamp(round(q.x),-5.82,5.82),.956,-3.015)-q;
        float3 left=float3(5.59,3.18,-4.02)-q,right=float3(-5.59,3.18,-4.02)-q;
        float3 level=peach*(mixerLamp(left,nn)*1.37)+blue*(mixerLamp(right,nn)*1.4);
        level+=float3(1.36,1.05,.82)*(.16+.56*direct+.47*mixerLamp(foot,nn));
        float edge=saturate(.41-.61*nn.z)*smoothstep(.8,2.6,q.y);
        col+=stage*(level+blue*.64*edge+float3(.124,.098,.069));
        // Rotating mirror facets throw small broken ellipses around the hall.
        // Only the room's lit surfaces get the pattern, including the dancers.
        float3 ray=normalize(q-float3(0,6.15,0)+.0001);
        float a=.41*t;
        float2 st=float2(ray.x*cos(a)-ray.z*sin(a),ray.x*sin(a)+ray.z*cos(a));
        float2 uv=st*(27.+ray.y*8.)+float2(ray.y*11.,.013*t);
        float2 cell=floor(uv);
        float rnd=hash2(cell);
        float2 dotpos=fract(uv)-.5;
        float shine=(.065+.44*crowd)*smoothstep(.36,.98,rnd)*
          (1.-smoothstep(.004,.074,dot(dotpos,dotpos)))*saturate(-dot(ray,nn));
        float3 spill=mix(blue,amber,rnd);
        float occlusion=.73+.27*smoothstep(.02,.47,min(edgeX,edgeZ)+max(0.,q.y)*.68);
        float3 lit=(shaded*.34+c*col+(c+.19)*spill*shine*1.35)*occlusion;
        // The front wash, footlights and side spots overlap on the players.
        // Preserve skin detail before the 8-bit target clips to white.
        float3 high=max(lit-.45,0.);
        return min(lit,.45)+high*.53/(high+.53);
    }
    if(fr.studio.w < -3.5) {
        // Little Ope. The change booth has its own emergency bulb.
        // With the shutter down the cold shop windows light the crank.
        const float2 east=float2(-.9733788,.2292025);
        const float2 front=float2(-.2292025,-.9733788);
        float3 q=float3(dot(r.xz,east),r.y,dot(r.xz,front));
        if(abs(q.x)>3.31 || abs(q.z)>3.04 || q.y<-.04 || q.y>3.15) return shaded;
        float3 nn=float3(dot(n.xz,east),n.y,dot(n.xz,front));
        float on=step(-4.5,fr.studio.w);
        float3 tint=mix(float3(.30,.53,.68),float3(1.40,.89,.40),on);
        float window=mixerLamp(float3(copysign(2.18,q.x),1.68,2.79)-q,nn);
        float shaft=(.12+.70*fr.sun.w)*(.68+.32*nn.z);
        float3 ambient=float3(.46,.72,.90)*(shaft*(.43+.38*smoothstep(-2.7,2.8,q.z))+.71*window);
        float shade=mixerLamp(float3(-1.76,2.41,.73)-q,nn)+mixerLamp(float3(1.72,2.41,.73)-q,nn);
        float booth=mixerLamp(float3(-2.52,2.01,.40)-q,nn);
        float bar=mixerLamp(float3(clamp(q.x,-1.42,1.42),2.35,-1.69)-q,nn);
        float3 lamps=shade*tint*(.23+.67*on)+float3(1.10,.52,.23)*booth+tint*bar*.63;
        if(abs(q.x)<1.61 && q.z < -1.77 && q.y<1.63 && q.y>.65) {
            float strip=mixerLamp(float3(q.x,1.54,-2.06)-q,nn);
            lamps+=float3(1.22,.96,.66)*strip*(.62+.52*on);
        }
        float edges=min(3.27-abs(q.x),2.77-abs(q.z));
        float contact=.72+.28*smoothstep(0.,.35,edges+q.y*.44);
        return (shaded*.49+c*(.132+ambient+lamps))*contact;
    }
    if(fr.studio.w < -2.5) {
        // Local coordinates of the Old Ferry windows, billiard shades
        // and chalk surround. The three pendants stay on during the day.
        const float2 east=float2(-.991011,.1337865);
        const float2 front=float2(-.1337865,-.991011);
        float3 q=float3(dot(r.xz,east),r.y,dot(r.xz,front));
        if(abs(q.x)>6.84 || abs(q.z)>4.04 || q.y<-.027 || q.y>2.99) return shaded;
        float3 norm=float3(dot(n.xz,east),n.y,dot(n.xz,front));
        float warm=mixerLamp(float3(-3.33,2.45,-.16)-q,norm);
        warm+=.91*mixerLamp(float3(-5.441,2.45,2.46)-q,norm);
        warm+=.80*mixerLamp(float3(2.94,2.45,1.76)-q,norm);
        float taps=mixerLamp(float3(clamp(q.x,-5.77,-1.22),2.12,-3.69)-q,norm);
        float oche=mixerLamp(float3(5.89,2.47,-1.45)-q,norm);
        float3 light=float3(1.22,.76,.338)*warm+float3(.92,.58,.28)*taps;
        light+=float3(.876,.729,.533)*oche;
        float sun=fr.sun.w*(1.-.45*fr.storm.x);
        float window=smoothstep(-3.6,3.9,q.z)*(.31+.69*saturate(norm.z+.34));
        float3 indirect=c*(float3(.122,.117,.101)+light+float3(.49,.64,.77)*sun*window);
        float3 lit=shaded*(.58+.21*sun)+indirect;
        // The cups of the pendants and the beams interrupt the direct
        // light on the plaster. Keep the window side cooler than the bar.
        float edges=min(6.76-abs(q.x),3.96-abs(q.z));
        if(q.y>2.87 && norm.y<-.89) {
            float joist=abs(fract(q.x/2.07+.5)-.5);
            lit*=.82+.12*smoothstep(.02,.14,joist);
        }
        if(edges<.067 && abs(norm.y)<.1) {
            float2 paper=float2(q.x+q.z,q.y);
            float tooth=smoothNoise(paper*24.);
            float stroke=smoothNoise(paper*float2(1.8,7.8));
            float below=1.-smoothstep(.89,1.08,q.y);
            float boards=1.-smoothstep(.003,.008,.17*abs(fract(paper.x/.17)-.5));
            float colour=.914+.049*stroke+.04*tooth;
            colour-=.174*below*boards;
            colour*=1.-.196*exp(-7.*min(q.y,3.-q.y));
            lit*=colour;
        }
        if(q.x>6.528 && q.x<6.755 && abs(q.z+1.45)<.792) {
            float2 board=float2(q.z+1.45,q.y-1.73);
            float dy=abs(board.y);
            float dx=abs(board.x);
            if(dy<.435) {
                float grain=smoothNoise(board*float2(32.,194.));
                if(dx<.24 && length(board)<.228 && q.x>6.610) {
                    float bristle=hash2(floor(board*435.));
                    lit*=.932+.152*(bristle-.5);
                } else if(dx>.391 && dx<.734 && dy<.337) {
                    float streak=smoothNoise(board*float2(22.,58.));
                    lit*=.813+.259*streak+.09*(grain-.5);
                } else {
                    lit*=.899+.19*grain;
                }
            }
        }
        if(abs(q.y)<.014 && abs(norm.y)>.86) {
            float row=floor((q.z+3.96)/.22);
            float2 plank=float2(q.x/2.46+.5*row,(q.z+3.96)/.22);
            float2 edge=(.5-abs(fract(plank)-.5))*float2(2.46,.22);
            float joint=1.-smoothstep(.002,.007,min(edge.x,edge.y));
            float grain=smoothNoise(q.xz*float2(2.35,65.)+row*3.34);
            float patch=hash2(floor(plank));
            float underSeat=0.;
            if(q.x<-.93) {
                float stool=min(abs(q.x+5.12),min(abs(q.x+3.63),abs(q.x+2.08)));
                underSeat=1.-smoothstep(.092,.45,length(float2(stool,q.z+.972)));
            }
            float plinth=saturate(min(1.72-abs(abs(q.x)-4.93),q.z-1.931)*4.);
            float nearBar=saturate(min(2.94-abs(q.x+3.55),-1.251-q.z)*4.);
            float shade=max(underSeat,max(plinth,nearBar));
            lit*=.88+.11*patch+.134*grain-.36*joint;
            lit*=1.-.45*shade-.202*(1.-smoothstep(.0,.31,edges));
        }
        float edge=smoothstep(3.72,4.05,q.z)*(1.-smoothstep(.91,1.07,abs(q.x)));
        return mix(lit,shaded,edge*.77);
    }
    if(fr.studio.w < -1.5) {
        if(abs(r.x)>7.63 || abs(r.z)>7.24 || r.y<-.03 || r.y>8.57) return shaded;
        // Positions of the four pendant shades in the oak trusses. Warm
        // work light at the stalls, cool skylight along the centre aisle.
        float3 q=float3(abs(r.x),r.y,abs(r.z));
        float3 toward=float3(3.35,3.53,3.20)-q;
        float3 normal=n*float3(r.x<0.?-1.:1.,1.,r.z<0.?-1.:1.);
        float shop=mixerLamp(toward*.70,normal);
        float sun=fr.sun.w*(1.-.51*fr.storm.x);
        float centre=1.-smoothstep(.55,4.2,q.z);
        float3 fill=mix(float3(.130,.101,.086),float3(.058,.139,.150),sun);
        float3 bounce=c*(fill+float3(.19,.18,.16)*centre*sun+
                  float3(1.42,.849,.282)*shop*(1.-.45*sun));
        float aperture=max(smoothstep(5.,7.55,r.x)*(1.-smoothstep(2.45,3.17,q.z)),
                           smoothstep(5.,7.25,q.z)*(1.-smoothstep(1.26,1.63,q.x)));
        return mix(shaded*.79+bounce,shaded,aperture*.87);
    }
    if(fr.studio.w<0.) {
        if(abs(r.x)>14.97 || abs(r.z)>12.76 || r.y<-.025 || r.y>10.8) return shaded;
        float3 toward=float3(r.x>0. ? 11.5:-11.5,2.45,3.)-r;
        float pulse=.935+.04*sin(fr.eyeTime.w*5.)+.025*sin(fr.eyeTime.w*16.);
        float hot=pulse*(.14+.86*saturate(dot(normalize(toward),n)))/(1.+dot(toward,toward)*.081);
        float3 light=float3(clamp(r.x,-8.,8.),7.65,r.z>0. ? 5.2:-5.4)-r;
        float white=mixerLamp(light*.46,n);
        float open=(1.-smoothstep(-13.,-10.2,r.z))*(1.-smoothstep(3.,5.8,abs(r.x)));
        float3 bounced=c*(float3(.19,.201,.21)+float3(1.3,1.23,1.07)*white+float3(2.1,.54,.088)*hot);
        return mix(shaded*.68+bounced,shaded,open*.83);
    }
    bool south=fr.studio.w>1.1;
    float3 local=south ? float3(r.z/fr.studio.w,r.y,-r.x*.9):float3(-r.x,r.y,-r.z);
    if(abs(local.x)>7.31 || abs(local.z)>4.31 || r.y<.125 || r.y>4.12) return shaded;
    if(length(max(local.xz-float2(5.5,2.5),0.))>1.96) return shaded;
    float3 normal=south ? float3(n.z,n.y,-n.x):float3(-n.x,n.y,-n.z);
    float strip=mixerLamp(float3(clamp(local.x,-3.37,.77),2.52,1.05)-local,normal);
    float amber=mixerLamp(float3(3.8,3.08,.6)-local,normal)+mixerLamp(float3(-1.3,3.08,-2.4)-local,normal);
    return shaded*(.74+.11*(1.-fr.sun.w))+c*(float3(.17,.123,.107)+float3(.84,.734,.58)*strip+float3(1.18,.65,.30)*amber);
}
// Dipped beams follow the sprung chassis. Each lamp has its own horizontal
// fan. The near-side verge gets a slightly higher cutoff on left-hand roads.
float dipped(float3 v,float3 n,float3 f,float3 side,float3 vertical,float spread) {
    float z=dot(f,v);
    if(z<=.12 || z>=54.) return 0.;
    float lateral=dot(side,v);
    float height=dot(vertical,v);
    float inv=1./(z+.45);
    float h=height*inv;
    float x=lateral*inv-spread;
    float top=.025+.067*smoothstep(.015,.29,-x);
    float cap=1.-smoothstep(top-.048,top+.046,h);
    float low=smoothstep(-.53,-.16,h);
    float lobe=(1.-smoothstep(.085,.49,abs(x)))*.60+.40*(1.-smoothstep(.08,.77,abs(x)));
    float reach=(1.-smoothstep(28.,54.,z))/(1.+z*z*.00172);
    float incidence=dot(n,-v)*inv;
    return cap*low*lobe*reach*smoothstep(-.008,.031,incidence);
}
float2 headlamps(float3 p,float3 n,constant Frame &fr) {
    if(fr.beamL.w<=.001) return float2(0.);
    float3 v=p-fr.beamL.xyz;
    if(dot(v,v)>4250.) return float2(0.);
    float3 f=fr.forward.xyz,x=fr.across.xyz,y=cross(f,x);
    // Negative length selects the single bicycle lamp on the moving fork.
    if(fr.forward.w<0.) return float2(fr.beamL.w*dipped(v,n,f,x,y,0.),0.);
    float left=dipped(v,n,f,x,y,-.072);
    float right=dipped(p-fr.beamR.xyz,n,f,x,y,.038);
    return fr.beamL.w*float2(left,right);
}
// Tail lamps and four nearby traffic pools are intentionally unshadowed.
float redPool(float3 p,float3 n,float3 r,float3 centre,float3 along,float shine) {
    float3 v=centre-p;
    float d2=dot(v,v);
    if(d2>52.) return 0.;
    float cone=smoothstep(-.72,.93,dot(v,along));
    float3 toward=v*rsqrt(max(.018,d2));
    float diffuse=saturate(dot(n,toward));
    float ribbon=pow(saturate(dot(toward,r)),26.)*shine;
    return cone*(1.-smoothstep(16.,52.,d2))*(.33*diffuse+.97*ribbon)/(1.+d2*.44);
}
float3 trafficLight(float3 p,float3 n,float3 r,float shine,float3 c,constant Frame &fr) {
    float white=0.,red=0.;
    if(fr.rear.w>0.) {
        float3 side=fr.across.xyz*fr.across.w;
        red=fr.rear.w*(redPool(p,n,r,fr.rear.xyz+side,fr.forward.xyz,shine)+redPool(p,n,r,fr.rear.xyz-side,fr.forward.xyz,shine));
    }
    for(int index=0;index<4;++index) {
        float4 forward=fr.trafficLamps[3*index+2];
        if(forward.w==0.) break;
        float4 front=fr.trafficLamps[3*index],tail=fr.trafficLamps[3*index+1];
        red+=tail.w*redPool(p,n,r,tail.xyz,forward.xyz,shine);
        float3 v=p-front.xyz;
        float z=dot(v,forward.xyz);
        if(front.w<=0. || z<.12 || z>25.) continue;
        float3 crosswise=v-forward.xyz*z;
        float radius=1.+.43*z;
        float spot=1.-smoothstep(.15,1.,dot(crosswise,crosswise)/(radius*radius));
        float cap=1.-smoothstep(.2,.33+z*.079,crosswise.y);
        float3 toward=-v*rsqrt(max(.04,dot(v,v)));
        float diffuse=smoothstep(-.015,.21,dot(n,toward));
        float glint=pow(saturate(dot(r,toward)),31.)*shine;
        white+=front.w*spot*cap*(.30*diffuse+1.18*glint)*(1.-smoothstep(8.,25.,z));
    }
    return float3(1.,.879,.61)*white*(.63+.53*c)+float3(.91,.052,.014)*red;
}
// Expanding concentric ripples on wet paving. The same world-space
// slope perturbs the sky lookup and the actual Metal reflection ray.
float3 wetNormal(float3 p,float3 n,float dist,constant Frame &fr) {
    if(dist>21. || fr.storm.x*fr.weather.y<.02 || n.y<.73) return n;
    float2 grid=p.xz*1.8, tile=floor(grid);
    float seed=hash2(tile);
    float t=fr.eyeTime.w*(1.14+.7*seed)+seed*29.;
    float cycle=floor(t),life=fract(t);
    float2 q=fract(grid)-.5-(float2(hash2(tile+cycle),hash2(tile-cycle+5.))-.5)*.35;
    float d=length(q);
    float wave=(d-life*.315)*24.;
    float ring=wave*exp(-wave*wave*.91)*smoothstep(.02,.19,life)*(1.-smoothstep(.38,1.,life));
    float coverage=smoothstep(.05,.77,fr.storm.x*fr.weather.y)*(1.-smoothstep(5.,21.,dist));
    return normalize(n+float3(q.x,0.,q.y)*(ring*coverage*.108/max(d,.01)));
}

// An inexpensive recessed room behind a pane. Addressing is bound to
// the authored opening, so scaling or rotating a terrace carries the frame,
// light and blind together. These are visual interiors, not traversable rooms.
float3 roomLight(float3 address,float3 n,float3 d,float daylight,bool office,float distance) {
    float2 cell=floor(address.xy);
    float2 uv=fract(address.xy);
    float seed=floor(address.z+.5);
    float id=hash2(float2(seed,seed*.188)+cell);
    float design=hash2(float2(seed*.288+cell.x,cell.y*3.6));
    float lit=office ? 1.-smoothstep(.48,.59,id) : 1.-smoothstep(.38,.46,id);
    float3 warm=mix(float3(.97,.49,.185),float3(1.,.838,.537),design);
    float3 lamp=office && design>.73 ? float3(.53,.836,.968):warm;
    float night=1.-daylight;
    float3 on=lamp*(lit*night+daylight*.046)*(.51+.43*design);
    float3 room=on+float3(.049,.073,.109)*(.14+.36*night+.48*daylight);
    if(distance>83.) return room;
    // Project the transmitted direction onto the three possible room walls.
    float3 tangent=float3(n.z,0.,-n.x);
    float2 angle=float2(dot(d,tangent),d.y)/max(.17,-dot(d,n));
    angle*=office ? float2(.734,.94):float2(.92,.76);
    float2 edge=mix(uv,1.-uv,step(0.,angle))/max(abs(angle),float2(.0001));
    float depth=min(1.,min(edge.x,edge.y));
    float2 interior=clamp(uv+angle*depth,0.,1.);
    float3 tint=room;
    float wall=smoothstep(.012,.045,min(uv.x,1.-uv.x))*smoothstep(.007,.046,min(uv.y,1.-uv.y));
    float v=interior.y,h=interior.x;
    if(edge.x<min(1.,edge.y)) tint*=.45+.22*depth+.12*v;
    else if(edge.y<1.) {
        if(angle.y<0.) tint*=.32+.16*depth;
        else {
            float stripe=(1.-smoothstep(.045,.09,abs(h-.5)))*(1.-smoothstep(.22,.28,abs(depth-.5)));
            tint=tint*(.63+.14*depth)+stripe*lit*night*lamp*.79;
        }
    } else {
        float band=office ? .34:.23;
        tint*=.72+.26*v;
        if(v<band) tint*=.52;
        if(office && v<.52 && v>band && abs(h-(.27+design*.39))<.145) tint*=.29;
        if(!office && v>.42 && v<.79 && abs(h-.57)<.155) tint*=.68;
    }
    if(office) {
        if(design>.45 && uv.y>.38+id*.79) {
            float shade=.68+.26*smoothstep(.08,.36,fract(uv.y*12.));
            tint*=shade;
        }
        float post=1.-smoothstep(.012,.025,min(uv.x,1.-uv.x));
        tint*=1.-.83*post;
    } else {
        float recess=min(uv.x,1.-uv.x);
        if(recess<.074+design*.15) tint*=.36+.17*cos(uv.x*59.);
    }
    return mix(tint*(.25+.75*wall),room,smoothstep(45.,83.,distance));
}

// Line courses up with the local threshold even on steep streets. Keep
// the grain in metre space, blend out mortar before it aliases and only
// evaluate small inclusions at walking distance. The reflected ray uses
// the same batch height and a broader footprint to filter small details.
float3 streetWall(float3 base, uint m, float3 p, float3 n, float floorHeight,
                  float eaves, float dist, float incidence, float wet) {
    float facing=1.-smoothstep(.36,.82,abs(n.y));
    if(facing<.001) return base;
    float2 side=float2(n.z,-n.x)*rsqrt(max(.01,dot(n.xz,n.xz)));
    float u=dot(p.xz,side);
    float h=floorHeight;
    float2 coords=float2(u,h);
    float distanceToEye=dist/max(.24,incidence);
    float reveal=1.-smoothstep(23.,77.,distanceToEye);
    float low=(1.-smoothstep(.02,.92,max(h,0.)));
    float cornice=1.-smoothstep(.01,.65,abs(eaves-h));
    float longwave=smoothNoise(coords*float2(.7,.39));
    float leak=smoothNoise(coords*float2(3.8,.34));
    float rainwater=smoothstep(.41,.88,leak)*(1.-smoothstep(.17,2.35,h));
    float shade=1.-.23*low-.16*cornice;
    float3 tint=base*shade*(.952+.087*longwave);
    tint*=1.-(.035+.087*wet)*rainwater;
    tint*=1.-wet*(.051+.12*low);
    if(reveal>0.) {
        float fine=1.-smoothstep(5.,25.,distanceToEye);
        if(m==33 || m==34) {
            float harl=m==34 ? 1.:0.;
            float salt=smoothNoise(coords*3.71)-.5;
            float texture=smoothNoise(coords*13.13)-.5;
            float dash=(hash2(floor(coords*72.))-.5)*fine;
            float normalVariation=.045*salt+(.063+.057*harl)*texture+(.073+.153*harl)*dash;
            float stain=low*smoothstep(.46,.81,leak+.2*salt);
            tint*=1.+reveal*(normalVariation-.12*stain);
            tint-=float3(.021,.027,.036)*reveal*stain;
        } else {
            bool brick=m==35,granite=m==36,flag=m==38;
            float2 size=brick ? float2(.25,.092):granite ? float2(.47,.238):
                        (flag ? float2(.66,.155):float2(.52,.22));
            float slab=coords.y/size.y;
            float horizontal=coords.x/size.x;
            float irregular=brick ? .0:granite ? .094:flag ? .12:.029;
            float grit=smoothNoise(coords*float2(7.,11.))-.5;
            slab+=grit*irregular;
            float row=floor(slab);
            float lay=hash2(float2(row,.37));
            horizontal=horizontal*(1.+irregular*(lay-.5)*2.)+row*.5+irregular*lay*5.;
            horizontal+=irregular*grit;
            float2 uv=float2(horizontal,slab);
            float2 face=fract(uv);
            float2 edge=(.5-abs(face-.5))*size;
            float haze=distanceToEye*.00061;
            float grout=brick ? .0049:granite ? .0097:flag ? .009:.007;
            float joint=1.-smoothstep(max(0.,grout-haze),grout+haze+.001,min(edge.x,edge.y));
            float lip=smoothstep(.009,.022,face.y*size.y)*(1.-smoothstep(.021,.042,face.y*size.y));
            float shadeAtTop=1.-smoothstep(.01,.027,(1.-face.y)*size.y);
            float mixStone=hash2(floor(uv))-.5;
            float variation=brick ? .208:granite ? .243:flag ? .198:.153;
            float3 faceTint=tint*(1.+mixStone*variation+grit*.083);
            faceTint+=mixStone*(brick ? float3(.071,.027,.004):float3(.028,.018,-.024));
            float3 cement=brick ? base*.57+float3(.213,.189,.153):base*(granite ? .63:.694);
            float contrast=reveal*(1.-smoothstep(brick ? 14.:31.,brick ? 41.:68.,distanceToEye));
            faceTint*=1.+contrast*(.068*lip-.092*shadeAtTop);
            faceTint=mix(faceTint,cement*shade,joint*contrast);
            float quartz=hash2(floor(coords*88.));
            faceTint+=fine*((quartz-.5)*.033+(granite && quartz>.942 ? .089:0.));
            tint=mix(tint,faceTint,reveal);
        }
    }
    return mix(base,tint,facing);
}

// Height here is relative to the firth's tidal datum. Unlike a Blender
// facade the changing ramp and pier faces have no common door threshold.
float3 quayStone(float3 c,float3 p,float3 n,float dist,float incidence,float wet) {
    if(abs(n.y)>.76) return c;
    // The Clyde timber fenders sit in an impounded basin. Age and
    // marine growth follow the local water level, including RT hits.
    if(p.z>22694. && p.z<22820. && abs(p.x-930.)<101.) p.y-=8.98;
    float2 side=normalize(float2(n.z,-n.x));
    float u=dot(side,p.xz);
    float gap=dist/max(.23,incidence);
    float stains=smoothNoise(float2(u*.919,p.y*.51));
    float tide=.81+.35*stains+.082*sin(u*3.42);
    float splash=1.-smoothstep(tide-.19,tide+.38,p.y);
    float band=1.-smoothstep(.045,.21,abs(p.y-tide));
    float3 base=c*(1.-splash*.32)*(1.-.14*wet);
    base=mix(base,float3(.121,.183,.137),splash*(.84-.68*stains));
    base+=float3(.078,.083,.067)*band;
    float3 stone=streetWall(base,36,p*.676,n,p.y*.686+.97,3.57,dist*.69,incidence,.52*wet);
    float reveal=1.-smoothstep(19.,83.,gap);
    float dirt=smoothNoise(float2(u*.35,p.y*.08));
    stone*=1.+.27*(dirt-.46);
    if(reveal>.001) {
        float marks=smoothNoise(float2(u*5.24,p.y*1.78))*.33+stains*.67;
        float rust=smoothstep(.66,.82,marks)*(1.-smoothstep(.55,3.97,abs(p.y-3.76)));
        stone=mix(stone,float3(.36,.177,.077),.54*reveal*rust);
    }
    return stone;
}

float3 roofSlates(float3 c,float3 p,float3 n,float distanceToEye,float wet) {
    float horizontal=dot(n.xz,n.xz);
    if(horizontal<.018 || abs(n.y)<.13) return c;
    float3 u=float3(n.z,0.,-n.x)*rsqrt(horizontal);
    float3 v=cross(n,u);
    if(v.y<0.) v=-v;
    float2 uv=float2(dot(u,p),dot(v,p))*float2(3.6,4.85);
    uv.x+=.5*floor(uv.y);
    float2 pos=fract(uv);
    float close=1.-smoothstep(18.,61.,distanceToEye);
    float gap=(1.-smoothstep(.024,.083,min(pos.x,1.-pos.x)))*.104;
    float lap=(1.-smoothstep(.013,.23,pos.y))*.283;
    float sunlit=smoothstep(.93,1.,pos.y)*.114;
    float value=hash2(floor(uv))-.5;
    float weathering=smoothNoise(uv*.132);
    c*=.938+.119*weathering;
    c*=1.+close*(.201*value+sunlit-gap-lap);
    return c*(1.-wet*.137);
}

// Analytic ambient fill for car park 4. Direct light is accumulated
// separately from the CPU-selected steel fixtures and their RT masks.
bool pitchCeiling(float3 p) {
    float3 q=p-float3(5812.,15.04,8869.4);
    return abs(q.x)<5.32 && abs(q.z)<3.19 && q.y>=-.04 && q.y<2.99;
}
bool meridianCeiling(float3 p) {
    if(p.z>8800.) return pitchCeiling(p);
    if(p.x>5873.97 && p.x<5890.46 && p.z>8551.54 && p.z<8562.08 && p.y<19.409) return true;
    float3 q=p-float3(5803.,15.06,8557.);
    if(abs(q.x)>32.36 || abs(q.z)>32.84 || q.y<-.09 || q.y>=6.61) return false;
    float z=q.x>0. ? q.z+24. : 24.-q.z;
    if(abs(abs(q.x)-23.1)<5.3 && z>=0. && z<=24.) {
        float a=clamp(min(z,24.-z),0.,2.75);
        float rise=(3.35/21.25)*(a*a/5.5+max(min(z,24.-z)-2.75,0.));
        if(q.y>3.35+(z<12. ? rise:3.35-rise)-.16) return false;
    }
    if(q.x< -28.9 && q.x> -31.9 && q.z> -19. && q.z< -8.) return q.y<3.35+(q.z+19.)*.30455;
    return true;
}

half4 shadeSurface(Vary in,constant Frame &fr,float visibility,float4 bounce,float2 beams,uint occluded,float keyVisibility=1.) {
    const uint m=in.mat;
    float3 p=in.world,c=float3(in.tint),n=float3(in.normal);
    float3 d=p-fr.eyeTime.xyz;
    float dist=max(.001,length(d));
    d/=dist;
    if(dot(n,d)>0.) n=-n;
    float3 l=fr.sun.xyz;
    bool indoor=meridianCeiling(p);
    float daylight=fr.sun.w,dusk=fr.weather.x,wet=indoor ? 0.:fr.weather.y;
    float light=max(0.,dot(n,l));
    float3 reflectionNormal=!indoor && (m==1 || m==28 || m==47) ? wetNormal(p,n,dist,fr) : n;
    float3 r=reflect(d,reflectionNormal);
    float rim=pow(saturate(1.+dot(d,n)),3.);
    float3 glow=0.;
    float shine=0.;
    float3 reflected=mix(atmosphere(r,fr),bounce.rgb,bounce.a);
    float grain=hash2(floor(p.xz*24.0))-.5;
    if(m==1 || m==20){
        float streak=smoothNoise(p.xz*1.4)*.033;
        c=c*(.94+.07*smoothNoise(p.xz*.115))+(grain*.052+streak-.012)*(1.-smoothstep(15.,74.,dist));
        if(m==1) {
            c*=1.-wet*.27;
            c=mix(c,reflected,(.045+rim*.06+wet*(.17+.32*rim))*smoothstep(.08,.57,smoothNoise(p.xz*.23)));
            shine=.06+wet*.67;
        }
    } else if(m==28 && indoor) {
        // Trowelled concrete panels and thin expansion joints.
        float2 uv=p.xz-float2(5803.,8557.);
        float2 panel=uv/float2(4.41,4.335);
        float2 grid=abs(fract(panel+.5)-.5);
        float near=1.-smoothstep(17.,48.,dist);
        float seam=(1.-smoothstep(.0013,.004,min(grid.x,grid.y)))*near;
        float pepper=smoothNoise(uv*2.73)-.5;
        float polish=smoothNoise(uv*.44);
        c*=.978+(pepper*.09+.072*grain)*near-.205*seam+.085*(hash2(floor(panel+.5))-.5);
        c=mix(c,reflected,(.014+.092*rim)*polish);
        shine=.061+.155*polish;
    } else if(m==28) {
        // Staggered, warm granite flags. Thin recessed joints fade before
        // their spacing becomes smaller than a pixel along the street.
        float2 flag=p.xz*float2(1.05,1.82);
        flag.x+=.5*fmod(abs(floor(flag.y)),2.);
        float2 f=abs(fract(flag)-.5);
        float crease=smoothstep(.451,.497,max(f.x,f.y));
        float value=hash2(floor(flag))-.5;
        c*=1.+(.13*value-.235*crease+.058*grain)*(1.-smoothstep(10.,44.,dist));
        c*=1.-.29*wet;
        c=mix(c,reflected,wet*(.05+.22*rim));
        shine=.01+wet*.21;
    } else if(m==47) {
        // Steel Valley's loading courts have broad expansion joints, iron
        // stains and small patches of oil. Their puddles use the same wet
        // normal and Metal intersection path as the adjacent road.
        float2 at=p.xz-float2(4703.,13580.);
        float2 slab=at/float2(3.5,3.12);
        float2 edge=abs(fract(slab)-.5);
        float joints=smoothstep(.492,.499,max(edge.x,edge.y));
        float mottling=smoothNoise(at*.48);
        float rust=smoothstep(.50,.85,mottling)*smoothstep(.34,.77,smoothNoise(at*1.27));
        float film=smoothstep(.46,.77,smoothNoise(.731*at+.83*mottling));
        float detail=1.-smoothstep(24.,77.,dist);
        c*=1.+.128*(hash2(floor(slab))-.5)+(.093*grain-.288*joints)*detail;
        c*=1.+rust*float3(.031,-.209,-.293)-.096*film;
        c*=1.-wet*.29;
        c=mix(c,reflected,wet*(.028+.23*rim)*(.33+.95*film));
        shine=.014+wet*(.11+.22*film);
    } else if(m==39) {
        // Dry encaustic flags in Coinage Market. The small inlaid diamonds
        // and grout soften into the clay colour beyond the entrance.
        float2 at=(p.xz-float2(361.5,1426.))*2.35;
        float2 delta=abs(fract(at)-.5);
        float seams=smoothstep(.462,.5,max(delta.x,delta.y));
        float parity=fract(dot(floor(at),float2(.5)));
        float3 clay=mix(c,float3(.57,.285,.172),parity*1.7);
        float border=min(abs(abs(at.x)-15.),abs(abs(at.y)-14.));
        float2 mid=abs(fract(at+.5)-.5);
        float inlay=1.-smoothstep(.168,.188,mid.x+mid.y);
        float3 design=mix(clay*mix(1.,.65,seams),float3(.12,.245,.234),inlay);
        design=mix(design,float3(.105,.235,.226)*(1.-.2*seams),1.-smoothstep(.44,.47,border));
        design=mix(design,float3(.9,.686,.305),1.-smoothstep(.028,.068,abs(border-.58)));
        c=mix(design,float3(.671,.493,.339),smoothstep(15.,42.,dist));
        c+=.025*grain+.067*(hash2(floor(at))-.5);
        shine=.035;
    } else if(m==2 || m==22) {
        // Oblique bedding in steep exposures. Project in the vertical
        // plane so a narrow cliff does not stretch the grass texture.
        if(m==2 && n.y<.738) {
            float2 plane=abs(n.z)>abs(n.x) ? p.xy:p.zy;
            float slope=1.-smoothstep(.29,.738,max(0.,n.y));
            float wave=smoothNoise(plane*float2(.075,.13));
            float line=plane.y+plane.x*.119+3.15*wave+.27*sin(plane.x*.59);
            float bed=smoothNoise(float2(plane.x*.069,line*.63));
            float joint=abs(fract(line*.365+bed*.13)-.5);
            float fault=(1.-smoothstep(.004,.036,joint))*smoothstep(.27,.69,wave);
            float nick=smoothNoise(plane*float2(.26,1.71));
            float cleft=smoothstep(.71,.85,smoothNoise(plane*float2(.52,.091)));
            float3 wall=mix(float3(.202,.223,.247),float3(.412,.373,.323),wave);
            if(p.z>35000. && p.y<65.) wall=mix(wall,float3(.446,.294,.215),.56);
            float3 stone=mix(c,wall,.68)*(.697+bed*.39+nick*.164-.21*fault-.19*cleft);
            stone*=.65+.35*smoothstep(.13,3.95,p.y+wave);
            c=mix(c,stone,slope);
        }
        float close=1.-smoothstep(20.,82.,dist);
        float2 tuft=p.xz*float2(6.6,11.4);
        c*=.909+.157*smoothNoise(p.xz*1.15);
        if(close>0.) {
            float3 grass=m==22 ? float3(.98,1.,.965) : float3(1.);
            c*=grass*(1.+(.184*(smoothNoise(tuft)-.5)+grain*.026)*close);
            if(dist<12. && m==2) {
                // Two oblique layers break up the square noise at walking height.
                float2 az=float2(.84,.542),ax=float2(-az.y,az.x);
                float2 fibre=float2(dot(az,p.xz),dot(ax,p.xz));
                float frost=smoothNoise(fibre*float2(42.,10.))-.5;
                float fleck=smoothNoise(p.xz*float2(17.,66.))-.5;
                c*=(1.+(.173*frost+.11*fleck)*(1.-smoothstep(2.,12.,dist)));
            }
        }
    } else if(m==29) {
        // Weathered granite in the field has no dressed mortar joints.
        float3 axis=abs(n);
        float2 rock=axis.y>max(axis.x,axis.z) ? p.xz : (axis.z>axis.x ? p.xy:p.zy);
        float veins=.62*smoothNoise(rock*1.75)+.38*smoothNoise(rock*6.4);
        float fleck=hash2(floor(rock*29.));
        float nearRock=1.-smoothstep(5.,30.,dist);
        float moss=smoothstep(.58,.85,smoothNoise(rock*3.4))*saturate(n.y*.61+.26);
        c=mix(c,float3(.519,.534,.25),moss*.54);
        c*=.897+.19*veins+nearRock*((fleck-.5)*.132+step(.93,fleck)*.106);
        c*=1.-.23*wet;
        if(p.y<3.) {
            float height=p.y+.22*sin(p.z*1.38)+.21*sin(p.x*1.91);
            c*=.61+.39*smoothstep(.09,1.32,height);
        }
        shine=.08+.29*wet;
    } else if(m==4 || m==13 || m==27) {
        if(in.pane.z>0.h && m!=27) {
            c=mix(c,reflected,(m==13 ? .28:.205)+rim*.53);
            glow=roomLight(float3(in.pane),n,d,daylight,m==13,dist)*(1.-.46*rim);
        } else if(m==13) {
            float2 wall=float2(abs(n.x)>.5?p.z:p.x,p.y)*float2(.35,.331);
            float2 tiles=fract(wall);
            bool inside=tiles.x>.072 && tiles.x<.948 && tiles.y>.147 && tiles.y<.91;
            float hash=hash2(floor(wall));
            if(inside) {
                c=mix(float3(.098,.19,.237),reflected,.22+.31*rim)*(.76+hash*.31);
                if(hash<.28) glow=float3(1.,.748,.389)*(.82-daylight*.76);
            } else {c*=.97;}
        } else {
            c=mix(c,reflected,.29+rim*.61);
            c+=float3(.091,.113,.141)*smoothstep(-.17,.1,r.y);
            if(m==4) glow=float3(.98,.554,.193)*(1.-daylight)*.68;
        }
        shine=.74;
    } else if(m==5 || m==10 || m==15){
        float metal=m==10 ? .83:m==5 ? .62:.26;
        float band=smoothstep(-.21,.018,r.y)*(1.-smoothstep(.03,.23,r.y));
        c=mix(c,reflected,metal*(.08+rim*.54+band*.14));
        shine=metal;
        glow+=reflected*rim*.133;
    } else if(m==42) {
        // Vertical splits and short copper scales on the trunk. A
        // slanted projection stops the pattern repeating round a limb.
        float close=1.-smoothstep(13.,58.,dist);
        if(close>0.) {
            float2 bark=float2(p.x*.71+p.z*.89,p.y);
            bark.x+=.06*smoothNoise(bark*2.5);
            float crack=smoothNoise(bark*float2(14.,3.9));
            float sub=smoothNoise(bark*float2(28.,8.1));
            float lichen=smoothstep(.60,.85,crack*.66+sub*.34);
            c*=1.+((crack-.58)*.34+(sub-.38)*.18+grain*.087)*close;
            c=mix(c,float3(.545,.573,.417),lichen*.34*close);
        }
        c*=1.-.18*wet;
        shine=.036*wet;
    } else if(m==43) {
        // A clump consists of smaller sprays turning together. Filter
        // the needle pattern before the frequency exceeds a pixel.
        float detail=1.-smoothstep(21.,99.,dist);
        float3 base=c;
        c*=.96+.16*saturate(n.y);
        if(detail>0.) {
            float2 uv=p.xz+p.y*float2(.45,-.79);
            float sunfleck=smoothNoise(uv*1.95)-.47;
            float tips=smoothNoise(uv*6.1+sunfleck)-.51;
            c*=1.+detail*(.21*sunfleck+.18*tips+grain*.06);
        }
        light=.84*light+.13;
        float back=saturate(dot(l,d))*(1.-.83*fr.storm.x);
        float tint=(.078+.064*back+.081*saturate(-n.y))*daylight;
        c+=base*float3(1.04,1.,.67)*tint;
        shine=.064*wet;
    } else if(m==9){
        c*=.92+.12*saturate(n.y)+grain*.037;
        light=light*.81+.13;
    } else if(m==12){
        c=roofSlates(c,p,n,dist/max(.27,abs(dot(d,n))),wet);
        shine=.045+.27*wet;
    } else if(m>=33 && m<=38) {
        c=streetWall(c,m,p,n,float(in.pane.x),float(in.pane.y),dist,abs(dot(n,d)),wet);
    } else if(m==40) {
        c=quayStone(c,p,n,dist,abs(dot(n,d)),wet);
        shine=.023+.25*(1.-smoothstep(.15,1.32,p.y))+.054*wet;
    } else if(m==21 && abs(n.y)<.63){
        float2 a=float2(abs(n.x)>.5?p.z:p.x,p.y)*float2(2.,3.6);
        a.x+=floor(a.y)*.5;
        float2 b=fract(a);
        float mortar=(b.x<.04 || b.y<.072) ? .144:0.;
        c*=.92+.14*hash2(floor(a))-mortar*(1.-smoothstep(14.,47.,dist));
    } else if(m==46) {
        // Microprismatic film returns incident light towards the viewer.
        // The physical lamps still supply their own cone and shadow terms.
        float returnAngle=smoothstep(.12,.88,abs(dot(d,n)));
        glow=c*(.149+.561*(1.-daylight))*returnAngle;
    } else if(m==44 || m==45) {
        glow=signEmission(m,c,fr);
    } else if(m==30) {
        float pulse=smoothstep(-.19,.17,sin(fr.eyeTime.w*5.78));
        glow+=c*(.14+1.62*pulse);
    } else if(m==6 || m==7 || m==14 || m==18 || m==24 || m==25 || m==26) {
        glow=c*(m==6?.84:m==24?1.32:m==7?.66:.44);
    }
    float3 ambient=mix(float3(.285,.347,.483),float3(.699,.755,.814),daylight);
    ambient*=.75+.25*max(n.y,0.);
    ambient*=1.-fr.storm.x*float3(.102,.074,.031);
    ambient+=float3(.071,.048,.028)*(1.-n.y);
    float3 sunlight=mix(float3(1.11,1.026,.882),float3(1.42,.901,.54),dusk);
    float3 shaded=c*(ambient+sunlight*(.16+.46*daylight)*light*visibility*(1.-.58*fr.storm.x));
    float spec=pow(saturate(dot(l,r)),m==1 ? 42.:74.);
    shaded+=sunlight*shine*spec*visibility*(.7-.51*fr.storm.x);
    if(m==41) {
        // Wrap skylight round the cheekbones, pick up a weak warm
        // pavement reflection under the chin. Neither term emits.
        float key=saturate(.5+.5*dot(n,l));
        float fill=.086+.144*key+.108*max(0.,-n.y);
        float3 warm=float3(1.,.849,.736)*fill;
        float3 sky=float3(.069,.081,.097)*max(0.,n.y);
        shaded+=c*(warm+sky+rim*.163)*(.27+.73*daylight);
    }
    if(indoor && p.z>8800.) {
        float3 q=p-float3(5812.,15.04,8869.4);
        float door=1.-smoothstep(.22,4.7,length(q.xz-float2(0.,-3.1)));
        float3 fill=float3(.462,.383,.304)+float3(.123,.151,.173)*daylight;
        shaded=mix(c*fill,shaded,.284+.47*door);
        shaded+=float3(.041,.034,.03)*saturate(-n.y);
    } else if(indoor) {
        float3 q=p-float3(5803.,15.06,8557.);
        float edge=1.-smoothstep(1.3,12.,min(32.5-abs(q.x),33.-abs(q.z)));
        float high=saturate(-n.y);
        float3 fill=float3(.44,.464,.49)+high*float3(.17,.141,.108);
        float tint=.5+.5*sin(q.z*.197);
        fill+=float3(.104,.097,.069)*tint;
        float counter=1.-smoothstep(1.74,4.34,length(q.xz-float2(11.6,28.2)));
        fill+=counter*float3(.612,.421,.22)*(1.-smoothstep(2.48,3.27,q.y));
        shaded=mix(c*fill,shaded,.205+.49*edge);
        shaded+=float3(.028,.029,.032)*high;
    }
    shaded=boothLighting(p,n,c,shaded,fr,keyVisibility);
    if(m==49u) {
        // Independently oriented coin faces. The little stamped numeral,
        // raised rim and milling stay attached through the waterfall.
        float2 st=float2(in.pane.xy);
        float rad=length(st),pixel=clamp(fwidth(rad),.012,.21);
        float ring=smoothstep(.837-pixel,.86+pixel,rad);
        float reeds=smoothstep(.83,.93,rad)*sin(24.*atan2(st.y,st.x+.00001));
        float2 loc=st*float2(-1.,1.);
        float upper=length(loc-float2(.0,-.197))-.226;
        float desc=abs(loc.x+loc.y*.964-.065)*.720;
        float base=length(float2(max(abs(loc.x)-.304,0.),loc.y-.394));
        float ds=min(base,min(max(abs(upper),loc.y+.132),max(desc,abs(loc.y-.114)-.265)));
        float stamp=1.-smoothstep(.043-pixel*.35,.079+pixel*.37,ds);
        float line=smoothstep(.013,.17,abs(st.x+.28*st.y+.32));
        float glint=pow(saturate(.46+.32*st.y-.42*st.x),4.);
        float sheen=(.29+.46*glint+.085*reeds+.165*line);
        shaded=shaded*(.32+.105*line+.19*stamp+.065*reeds);
        shaded+=float3(.94,.68,.37)*((ring*.54+stamp*.22)*sheen+glint*.16);
        shaded+=reflected*(.048+.05*ring);
    }
    if(fr.arcade[0].w!=0.)shaded+=arcadeWash(p,n,c,r,shine,fr);
    shaded+=glow;
    if(m==3) {shaded=water(p,d,dist,c,visibility,fr,bounce);c=float3(.099,.22,.28);}
    if(m==50) {shaded=canal(p,d,c,visibility,fr,bounce);}
    if(m==51) {
        // Silvered wardrobe glass. The dynamic actor and street are in the
        // same nearest-hit query as the windows. Raster gets a tinted panel.
        float3 pewter=mix(shaded,atmosphere(r,fr),.31);
        shaded=mix(pewter,bounce.rgb*float3(.902,.99,1.)+.012,.965*bounce.a);
    }
    if(fr.carPos.w>.5) {
        float2 v=p.xz-fr.carPos.xz,f=fr.forward.xz;
        float2 q=float2(dot(v,float2(f.y,-f.x)),dot(v,f));
        if((m==1 || m==2 || m==17 || m==20 || m==28 || m==47) && abs(p.y-fr.carPos.y)<1.9){
            float ao=1.-smoothstep(.68,1.21,length(q/float2(1.52,fr.forward.w*.664)));
            shaded*=1.-ao*.42;
        }
    }
    if(beams.x+beams.y>0.) {
        float3 bulb=mix(float3(.84,.942,1.),float3(1.,.793,.438),fr.beamR.w);
        float retro=m==46 ? .87:(m==17 || m==19 ? .36:.0);
        float energy=beams.x+beams.y;
        if(indoor) energy*=.74/(1.+.186*energy);
        shaded+=bulb*energy*(.104+.55*c+retro*c*.57);
    }
    if((fr.trafficLamps[2].w>0. || fr.rear.w>0.) && dist<94.) {
        shaded+=trafficLight(p,n,r,shine,c,fr);
    }
    // Streamed fixtures have a warm cone. The ray pipeline checks each
    // relevant bulb from the visible surface with a finite shadow segment.
    if(fr.lamps[0].w>0. && dist<155.) {
        float pool=0.;
        for(int i=0;i<12;i++) {
            const float4 source=fr.lamps[i];
            if(source.w==0.)break;
            float3 delta=source.xyz-p;
            float d2=dot(delta,delta);
            if(d2<345. && delta.y>0.) {
                float3 toLamp=delta*rsqrt(max(.05,d2));
                float spot=smoothstep(.22,.82,toLamp.y);
                if(source.w>=4.) {
                    bool kiosk=source.w>7.;
                    if(kiosk) {
                        if(d2>6.25) continue;
                        float att=(1.-smoothstep(.74,6.25,d2))/(1.1+.36*d2);
                        float visibility=(occluded & (1u<<i)) ? .09:1.;
                        float diffuse=saturate(dot(n,toLamp));
                        float3 lamp=float3(1.,.838,.617);
                        shaded+=lamp*(.088*c+visibility*((.422*c+.071)*diffuse+.308*shine*pow(saturate(dot(toLamp,r)),38.)))*att;
                        continue;
                    }
                    if(delta.y>3.05 || d2>=63.5 || !indoor) continue;
                    float3 tone=source.w>5. ? float3(1.,.637,.336):float3(.811,.937,1.);
                    float att=(1.-smoothstep(19.,63.5,d2))*12.6/(9.83+d2);
                    float diffuse=saturate(dot(n,toLamp));
                    float glint=pow(saturate(dot(toLamp,r)),42.)*shine;
                    float shadow=(occluded & (1u<<i)) ? .106:1.;
                    shaded+=tone*(.148*c+shadow*(c*diffuse*.821+glint*.884+.128*diffuse))*att;
                    continue;
                }
                bool dome=source.w>=2.;
                float att=dome ? (1.-smoothstep(.81,2.89,d2))*(source.w-2.)*spot :
                                 (1.-smoothstep(112.,345.,d2))*source.w*spot;
                float diffuse=max(0.,dot(n,toLamp));
                float specular=pow(saturate(dot(toLamp,r)),36.)*shine;
                float contribution=att*(diffuse*(75./(89.+d2))+specular*.8);
                if(occluded & (1u<<i)) contribution*=mix(.085,1.,smoothstep(70.,91.,dist));
                pool+=contribution;
            }
        }
        shaded+=float3(1.,.692,.385)*pool*(.315+c*.69);
    }
    if(fr.police.w>0. && dist<170.) {
        // A local wash, separate from traced shadows and reflections. Keep
        // the pavement readable under white headlamps in a close pass.
        float blue=0.;
        for(int i=0;i<3;i++) {
            float4 source=i==0 ? fr.police:fr.responding[i-1];
            if(source.w<=0.) break;
            float3 v=source.xyz-p;
            float d2=dot(v,v);
            if(d2<277.) {
                float3 toward=v*rsqrt(max(.03,d2));
                float falloff=(1.-smoothstep(38.,277.,d2))/(1.+d2*.083);
                float flare=pow(saturate(dot(r,toward)),24.)*shine;
                blue+=(.052+.67*saturate(dot(n,toward))+2.16*flare)*falloff*source.w;
            }
        }
        shaded+=float3(.012,.243,1.)*blue*(1.-.52*daylight);
    }
    if(fr.spot.w>0. && !(occluded & 4096u)) {
        float power=kiteBeam(p,fr);
        if(power>0.) {
            float3 toward=normalize(fr.spot.xyz-p);
            float lambert=saturate(dot(n,toward));
            float spec=shine*pow(saturate(dot(r,toward)),38.);
            float response=power*(.057+.89*lambert+.97*spec);
            // Let the warm road lamps and the passing pool coexist. Roll
            // off their sum per channel before it reaches the bloom pass.
            float3 added=float3(.67,.85,1.)*(.15+c*.91)*response*(1.-.5*daylight);
            float3 available=max(float3(.07),1.-shaded);
            shaded+=added*available/(available+.84*added);
        }
    }
    float x=dist/fr.viewY.w;
    // Keep backlit ridges legible through the first layer of valley haze.
    // Return to opaque fog before a whole tile can disappear over the horizon.
    float upper=smoothstep(44.,161.,p.y)*(1.-smoothstep(.61,1.,x));
    float thickness=(x*x*(3.8+fr.storm.x*4.6)+x*(.43+fr.storm.x*.84));
    float fog=1.-exp(-thickness*(1.-upper*.58*(1.-.73*fr.storm.x)));
    shaded=mix(shaded,horizon(fr),saturate(fog));
    if(fr.lantern.w>0.) shaded+=coastalMist(d,dist,fr);
    if(fr.spot.w>0.) shaded+=kiteMist(d,dist,fr);
    // The offscreen alpha channel is unused by the RGB grade. A subject
    // behind a van, tree or hill fails the ordinary depth test. Reflections
    // and shadows never expose the subject ID. The final PNG stays opaque.
    half id=in.pane.z<0.h ? -in.pane.z*(1.h/255.h):1.h;
    return half4(half3(finishColor(shaded)),id);
}
// A recorded competitor is drawn with a fine mint scan across the body.
// It cannot cast shadows, occlude reflection rays or light the tarmac.
fragment half4 ghost_depth(Vary in [[stage_in]]) {
    return half4(0.h);
}
fragment half4 ghost_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    float3 normal=normalize(float3(in.normal));
    float3 view=normalize(fr.eyeTime.xyz-in.world);
    float rim=pow(1.-saturate(abs(dot(view,normal))),2.);
    float stripe=smoothstep(.15,.88,sin(in.world.y*40.-fr.eyeTime.w*5.));
    float gain=.21+.46*dot(float3(in.tint),float3(.2,.7,.1))+.18*normal.y;
    float3 body=mix(float3(.025,.25,.31),float3(.22,.97,.83),saturate(gain));
    float3 color=body+float3(.71,1.,.82)*(.17*stripe+.68*rim);
    float fade=smoothstep(1.2,3.6,distance(in.world.xz,fr.carPos.xz));
    fade*=1.-smoothstep(110.,153.,distance(in.world,fr.eyeTime.xyz));
    return half4(half3(color),half((.43+.28*rim+.13*stripe)*fade));
}
fragment half4 raster_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]],depth2d<float> sh [[texture(0)]]){
    float3 n=float3(in.normal);
    float shade=mappedShadow(in.world,n,fr,sh);
    if(dot(n,in.world-fr.eyeTime.xyz)>0.) n=-n;
    if(fr.studio.w< -5.5 && underGrid(fr.eyeTime.xyz-fr.studio.xyz)) {
        return shadeSurface(in,fr,1.,float4(0.),headlamps(in.world,n,fr),0u,shade);
    }
    return shadeSurface(in,fr,shade,float4(0.),headlamps(in.world,n,fr),0u);
}
// Single sheet, two-sided, with no depth writes or shadow occlusion.
half4 glazing(Vary in,constant Frame &fr,float4 bounce) {
    if(in.mat==48u) return half4(in.tint*half(.30+.70*fr.sun.w),in.pane.x);
    float3 v=in.world-fr.eyeTime.xyz;
    float dist=max(length(v),.0001);
    float3 d=v/dist,n=normalize(float3(in.normal));
    float rim=pow(saturate(1.-abs(dot(d,n))),3.);
    float3 colour=mix(atmosphere(reflect(d,n),fr),bounce.rgb,bounce.a)*float3(in.tint);
    if(in.mat==52u) {
        // Clear, untinted Parcel glass. The real cab remains legible at
        // normal incidence, with a stronger reflection at the rake.
        float3 sky=mix(atmosphere(reflect(d,n),fr),bounce.rgb,bounce.a*.36);
        colour=sky*float3(.83,.91,.92)+float3(.025,.032,.033);
        float opacity=.085+rim*.29+.23*smoothstep(10.,38.,dist);
        return half4(half3(finishColor(colour)),half(opacity));
    }
    if(in.mat==27u) {
        // Tinted automotive glass transmits the actual cabin geometry.
        float3 sky=mix(atmosphere(reflect(d,n),fr),bounce.rgb,bounce.a);
        colour=sky*float3(.62,.72,.78)+float3(.014,.036,.044);
        float opacity=.33+rim*.41+.34*smoothstep(9.,15.,dist);
        return half4(half3(finishColor(colour)),half(opacity));
    }
    float alpha=(.19+rim*.56)*(1.-smoothstep(92.,126.,dist));
    return half4(half3(finishColor(colour)),half(alpha));
}
fragment half4 glass_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    return glazing(in,fr,float4(0.));
}
#if ENABLE_RT
struct MeshRef { device const Vtx *points; };
float3 reflectedHit(const device Vtx *tri, float2 bary, float3 p, float3 direction, constant Frame &fr) {
    const float3 w=float3(1.-bary.x-bary.y,bary.xy);
    const float3 c=(float3(tri[0].color.rgb)*w.x+float3(tri[1].color.rgb)*w.y+float3(tri[2].color.rgb)*w.z)/255.;
    float3 n=float3(tri[0].normal.xyz)/32000.;
    if(dot(n,direction)>0.) n=-n;
    uint material=tri[0].mat;
    float daylight=fr.sun.w;
    float3 ambient=mix(float3(.25,.32,.43),float3(.72,.78,.85),daylight);
    float3 sun=mix(float3(1.13,1.04,.88),float3(1.45,.88,.49),fr.weather.x);
    float3 albedo=material==3 ? float3(.086,.264,.302):c;
    if(material>=33 && material<=38) {
        float height=dot(w,float3(tri[0].normal.w,tri[1].normal.w,tri[2].normal.w))/512.-2.;
        float range=distance(fr.eyeTime.xyz,p)*1.65+9.;
        albedo=streetWall(c,material,p,n,height,float(tri[0].color.w)/12.,range,abs(dot(n,direction)),fr.weather.y);
    }
    if(material==40) {
        float range=distance(fr.eyeTime.xyz,p)*1.65+9.;
        albedo=quayStone(c,p,n,range,abs(dot(n,direction)),fr.weather.y);
    }
    bool hasPane=(material==4 || material==13) && tri[0].normal.w<0;
    float3 paneLight=0;
    if(hasPane) {
        float3 address=paneAddress(tri[0].normal.w,tri[0].color.w)*w.x+
                       paneAddress(tri[1].normal.w,tri[1].color.w)*w.y+
                       paneAddress(tri[2].normal.w,tri[2].color.w)*w.z;
        paneLight=roomLight(address,n,direction,daylight,material==13,84.);
    } else if(material==13) {
        float2 wall=float2(abs(n.x)>.5?p.z:p.x,p.y)*float2(.35,.331);
        float2 tile=fract(wall);
        if(tile.x>.072 && tile.x<.948 && tile.y>.147 && tile.y<.91) {
            albedo=float3(.16,.24,.33);
            if(hash2(floor(wall))<.28) albedo+=float3(1.,.79,.38)*(1.-daylight)*1.8;
        }
    }
    float3 lit=albedo*(ambient*(.78+.22*max(0.,n.y))+sun*(.14+.43*daylight)*max(0.,dot(n,fr.sun.xyz)));
    if(material==6 || material==7 || material==14 || material==18 || (material>=24 && material<=26)) lit+=c*.88;
    if(material==44 || material==45)lit+=signEmission(material,c,fr);
    if(material==46) lit+=c*mix(.653,.119,fr.sun.w);
    if(material==30) lit+=c*(.14+1.62*smoothstep(-.19,.17,sin(fr.eyeTime.w*5.78)));
    if(fr.arcade[0].w!=0.)lit+=arcadeWash(p,n,albedo,reflect(direction,n),0.,fr);
    if(hasPane) lit+=paneLight;
    else if(material==4) lit+=float3(.98,.554,.193)*(1.-daylight)*.68;
    if(material==4 || material==5 || material==10 || material==27) lit=mix(lit,atmosphere(reflect(direction,n),fr),.16);
    return saturate(lit);
}
float4 traceMirror(float3 world,float3 n,float dist,float3 reflected,constant Frame &fr,
                   raytracing::instance_acceleration_structure scene,constant MeshRef *meshes,bool clearSheet) {
    using namespace raytracing;
    intersector<triangle_data,instancing> closest;
    closest.assume_geometry_type(geometry_type::triangle);
    closest.accept_any_intersection(false);
    // The launch pane is a single sheet outside the acceleration structure.
    // It cannot reflect itself. A normal offset here would put the ray inside
    // the console along the bottom edge, skipping the actual dash surface.
    float3 origin=clearSheet ? world:world+n*(.018+.00011*dist);
    auto hit=closest.intersect(ray(origin,reflected,clearSheet ? 0.f:.009f,122.),scene,0xff);
    if(hit.type!=intersection_type::triangle) return float4(0.);
    const device Vtx *triangle=meshes[hit.instance_id].points+3*hit.primitive_id;
    float3 albedo=reflectedHit(triangle,hit.triangle_barycentric_coord,origin+reflected*hit.distance,reflected,fr);
    float weight=(1.-smoothstep(88.,126.,dist))*(1.-smoothstep(79.,122.,hit.distance));
    return float4(albedo,weight);
}
fragment half4 glass_ray_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]],
                                  raytracing::instance_acceleration_structure scene [[buffer(2)]],
                                  constant MeshRef *meshes [[buffer(3)]]) {
    if(in.mat==48u) return glazing(in,fr,float4(0.));
    float3 v=in.world-fr.eyeTime.xyz;
    float dist=max(.0001,length(v));
    float3 n=normalize(float3(in.normal));
    n=dot(v,n)<0.?n:-n;
    float4 bounce=0.;
    if(dist<(in.mat==52u ? 31. : 126.) && (uint(fr.weather.w)&2u)==0u) bounce=traceMirror(in.world,n,dist,reflect(v/dist,n),fr,scene,meshes,in.mat==4u);
    return glazing(in,fr,bounce);
}
fragment half4 ray_fragment(Vary in [[stage_in]], constant Frame &fr [[buffer(1)]],
                            raytracing::instance_acceleration_structure scene [[buffer(2)]],
                            constant MeshRef *meshes [[buffer(3)]]) {
    using namespace raytracing;
    float3 v=in.world-fr.eyeTime.xyz;
    float dist=length(v);
    float visibility=1.;
    float3 n=float3(in.normal);
    n=dot(v,n)<0.?n:-n;
    if(dist<166. && in.mat!=3 && dot(n,fr.sun.xyz)>0. && (uint(fr.weather.w)&1u)==0u) {
        intersector<triangle_data,instancing> query;
        query.assume_geometry_type(geometry_type::triangle);
        query.accept_any_intersection(true);
        float bias=.011+dist*.00011;
        ray beam(in.world+n*bias,fr.sun.xyz,.004,149.);
        auto hit=query.intersect(beam,scene,0xff);
        visibility=hit.type==intersection_type::triangle ? smoothstep(130.,166.,dist):1.;
    }
    // One secondary closest-hit ray on glossy surfaces. No history buffer
    // and no screen-space sampling. A miss falls back to the procedural sky.
    float4 bounce=0.;
    const uint m=in.mat;
    bool glossy=m==3 || m==4 || m==27 || m==5 || m==10 || m==13 || m==15 || m==49 || m==50 || m==51 || ((m==1 || m==28 || m==47) && fr.weather.y>.06);
    if(glossy && dist<126. && (uint(fr.weather.w)&2u)==0u) {
        float3 incident=v/max(dist,.001);
        float3 mirror=n;
        if(m==3 || m==50) {
            float phase;
            float3 perturbed=ripple(in.world,fr,phase);
            mirror=normalize(mix(float3(0,1,0),perturbed,m==50 ? .18:.51));
        }
        if(m==1 || m==28 || m==47) {
            float2 waves=in.world.xz*2.1;
            mirror=normalize((meridianCeiling(in.world) ? n:wetNormal(in.world,n,dist,fr))+(float3(smoothNoise(waves),.5,smoothNoise(waves.yx+9.))-.5)*.033);
        }
        float3 reflected=reflect(incident,mirror);
        if(dot(n,reflected)>.001) {
            bounce=traceMirror(in.world,n,dist,reflected,fr,scene,meshes,false);
        }
    }
    // Separate finite shadow segments for the two emitters allow a post
    // to hide a single lamp. Only fragments inside a beam pay for the ray.
    float2 beams=headlamps(in.world,n,fr);
    if((uint(fr.weather.w)&12u)!=12u && (beams.x>.003 || beams.y>.003)) {
        intersector<triangle_data,instancing> occlusion;
        occlusion.assume_geometry_type(geometry_type::triangle);
        occlusion.accept_any_intersection(true);
        float3 start=in.world+n*.014;
        for(int lamp=0;lamp<2;++lamp) {
            if(beams[lamp]<=.003 || (uint(fr.weather.w)&(4u<<lamp))!=0u) continue;
            float3 target=lamp==0 ? fr.beamL.xyz:fr.beamR.xyz;
            float3 vLamp=target-start;
            float dLamp=length(vLamp);
            ray segment(start,vLamp/dLamp,.004,dLamp-.064);
            if(occlusion.intersect(segment,scene,0xff).type==intersection_type::triangle) beams[lamp]=0.;
        }
    }
    // The raster path and RT path share all the light arithmetic.
    // Only the latter can supply this bit mask of occluded emitters.
    uint mask=0;
    if(fr.lamps[0].w>0. && dist<91. && (uint(fr.weather.w)&16u)==0u) {
        intersector<triangle_data,instancing> street;
        street.assume_geometry_type(geometry_type::triangle);
        street.accept_any_intersection(true);
        float3 origin=in.world+n*(.013+.00009*dist);
        for(int i=0;i<12;i++) {
            const float4 source=fr.lamps[i];
            if(source.w==0.)break;
            float3 delta=source.xyz-origin;
            float d2=dot(delta,delta);
            bool tube=source.w>=4.;
            bool kiosk=source.w>7.;
            if(kiosk && d2>6.25) continue;
            if(tube && !kiosk && (delta.y>3.05 || !meridianCeiling(in.world))) continue;
            if(d2>.09 && d2<(tube ? 63.5:source.w>=2. ? 2.89 : 345.) && delta.y>0. &&
               (tube || delta.y*delta.y>.0484*d2) && dot(delta,n)>.0) {
                float reach=sqrt(d2);
                ray segment(origin,delta/reach,.004,reach-.10);
                if(street.intersect(segment,scene,0xff).type==intersection_type::triangle) mask|=1u<<i;
            }
        }
    }
    if(fr.spot.w>0. && (uint(fr.weather.w)&32u)==0u && kiteBeam(in.world,fr)>0.) {
        intersector<triangle_data,instancing> aerial;
        aerial.assume_geometry_type(geometry_type::triangle);
        aerial.accept_any_intersection(true);
        float3 origin=in.world+n*(.015+.00008*min(dist,180.));
        float3 segment=fr.spot.xyz-origin;
        float reach=length(segment);
        // Stop just short of the moving lens. A return from the last few
        // millimetres of its own bezel would black out the entire road.
        ray toLens(origin,segment/reach,.005,reach-.117);
        if(aerial.intersect(toLens,scene,0xff).type==intersection_type::triangle) mask|=4096u;
    }
    float keyVisibility=1.;
    // The ceiling blocks the sun. Trace directly to the real local key,
    // using the same current-frame acceleration structure as the cars.
    if(fr.studio.w< -5.5 && (uint(fr.weather.w)&64u)==0u && underGrid(in.world-fr.studio.xyz)) {
        const float3 flip=float3(-1,1,-1);
        float3 source=fr.studio.xyz+houseKey((in.world-fr.studio.xyz)*flip)*flip;
        float3 origin=in.world+n*.012;
        float3 vKey=source-origin;
        float span=length(vKey);
        if(span>.15 && dot(vKey,n)>0.) {
            intersector<triangle_data,instancing> hand;
            hand.assume_geometry_type(geometry_type::triangle);
            hand.accept_any_intersection(true);
            ray toLamp(origin,vKey/span,.004,span-.101);
            if(hand.intersect(toLamp,scene,0xff).type==intersection_type::triangle) keyVisibility=0.;
        }
    }
    return shadeSurface(in,fr,visibility,bounce,beams,mask,keyVisibility);
}
#endif

struct SprayParticle {
    float4 start,velocity,detail;
};
struct SprayVary {
    float4 position [[position]];
    float2 uv;
    float4 tint;
    float2 noise;
};
vertex SprayVary spray_vertex(const device SprayParticle *drops [[buffer(0)]],
                              constant Frame &fr [[buffer(1)]],
                              uint vertexIndex [[vertex_id]], uint instance [[instance_id]]) {
    const float2 quad[6]={float2(-1,-1),float2(1,-1),float2(1,1),
                          float2(-1,-1),float2(1,1),float2(-1,1)};
    SprayParticle drop=drops[instance];
    float t=max(0.,fr.eyeTime.w-drop.start.w);
    float life=saturate(t/drop.velocity.w);
    bool mist=drop.detail.x>0.;
    float3 speed=drop.velocity.xyz;
    float3 centre=drop.start.xyz+speed*t;
    // Airborne mist loses upward momentum and disperses. Heavier drops
    // fall ballistically and clip against the actual surface of the road.
    centre.y-=t*t*(mist ? 1.2:4.905);
    float3 right=fr.viewX.xyz,up=fr.viewY.xyz;
    float2 uv=quad[vertexIndex];
    float3 offset;
    if(mist) {
        float radius=drop.detail.x*(.21+1.17*sqrt(life));
        offset=(right*uv.x+up*uv.y*.86)*radius;
    } else {
        speed.y-=9.81*t;
        float2 drift=float2(dot(speed,right),dot(speed,up));
        float2 along=drift/max(length(drift),.1);
        float2 q=along*uv.y*(length(drift)*.005-drop.detail.x)-float2(-along.y,along.x)*uv.x*drop.detail.x;
        offset=right*q.x+up*q.y;
    }
    float alpha=drop.detail.y*(1.-smoothstep(.10,1.,life))*smoothstep(.43,1.68,distance(centre,fr.eyeTime.xyz));
    float3 colour=mix(float3(.325,.403,.53),float3(.858,.91,.963),fr.sun.w);
    if(!mist) colour+=.12;
    colour+=float3(.41,.052,.021)*drop.detail.w*(1.-smoothstep(.0,.48,life));
    SprayVary out;
    out.position=fr.vp*float4(centre+offset,1);
    out.uv=uv;
    out.tint=float4(colour,alpha);
    out.noise=float2(drop.detail.z*43.+life,mist ? 1.:0.);
    return out;
}
fragment half4 spray_fragment(SprayVary in [[stage_in]]) {
    float m=saturate(1.-dot(in.uv,in.uv));
    if(in.noise.y>.5) m*=m*(.42+1.03*smoothNoise(in.uv*2.37+in.noise.x));
    return half4(half3(in.tint.rgb),half(in.tint.a*m));
}

// The rear camera shares this tick's vehicles and lighting. It deliberately
// skips secondary visibility and reflections at its 440 by 116 resolution.
fragment half4 rear_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    return shadeSurface(in,fr,1.,float4(0.),headlamps(in.world,float3(in.normal),fr),0u);
}
fragment half4 cabin_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]],
                               texture2d<half> rear [[texture(0)]],
                               texture2d<half> passenger [[texture(1)]],
                               texture2d<half> driver [[texture(2)]]) {
    float3 p=in.world,tint=float3(in.tint);
    float day=fr.sun.w,rain=fr.storm.x;
    if(in.mat==31u){
        constexpr sampler smoothGlass(coord::normalized,filter::linear,address::clamp_to_edge);
        float2 uv=tint.xy;
        float2 border=abs(uv*2.-1.);
        half3 pixel=tint.z>.75 ? driver.sample(smoothGlass,uv).rgb:
                    tint.z>.25 ? passenger.sample(smoothGlass,uv).rgb:rear.sample(smoothGlass,uv).rgb;
        float3 behind=float3(pixel);
        float edge=1.-.26*smoothstep(.93,1.,max(border.x,border.y));
        return half4(half3((behind*float3(.88,.96,.99)+float3(.012,.018,.025))*edge),1);
    }
    if(in.mat==32u || in.mat==6u || in.mat==18u || in.mat==25u)
        return half4(half3(tint*(.98-.105*day)),1);
    float3 n=normalize(float3(in.normal)),v=normalize(fr.eyeTime.xyz-p);
    if(dot(n,v)<0.)n=-n;
    float3 r=reflect(-v,n);
    float metallic=in.mat==10u?1.:(in.mat==15u?.76:.0);
    float gloss=in.mat==5u?1.:(in.mat==8u?.49:.0);
    float rubber=in.mat==11u?1.:.0;
    float sky=saturate(n.y*.55+.45);
    float sun=max(0.,dot(n,fr.sun.xyz))*day*(1.-.67*rain);
    float3 sheen=mix(float3(.79,.90,1.),float3(1.,.82,.51),fr.weather.x);
    float3 warm=mix(float3(.93,.94,1.),float3(1.22,.91,.73),fr.weather.x);
    float3 ambient=mix(float3(.26,.39,.52),float3(.68,.78,.89),day);
    float cut=smoothstep(-.38,-.13,p.y);
    float3 color=tint*(ambient*(.69+.43*sky)+sun*warm*(.18+.44*cut));
    float edge=pow(1.-saturate(dot(n,v)),3.);
    float3 reflection=atmosphere(r,fr);
    float band=smoothstep(-.03,.02,r.y)*(1.-smoothstep(.07,.22,r.y));
    color=mix(color,reflection*(.94+.28*band),min(.81,.36*metallic+.16*gloss+edge*(.063+.41*gloss+.25*metallic)));
    float spec=pow(saturate(dot(r,fr.sun.xyz)),mix(15.,63.,max(metallic,gloss)));
    color+=spec*sheen*day*(.023+.42*metallic+.41*gloss)*(1.-rain*.72);
    color+=float3(.5,.68,.87)*(.29+day*.71)*(.007+.07*edge+.032*sky)*(1.-.62*rubber);
    float light=1.-smoothstep(.025,.198,length((p-float3(0.,-.223,.615))*float3(.6,1.1,.79)));
    float radio=1.-smoothstep(.025,.148,length((p-float3(-.392,-.26,.58))*float3(.45,1.1,.79)));
    color+=float3(.031,.071,.088)*max(light,radio)*(1.-day);
    // A short wash from a close patrol, attached to the world position.
    if(fr.police.w>0.) {
        float wash=fr.police.w*(1.-smoothstep(3.,32.,distance(fr.police.xyz,fr.carPos.xyz)));
        for(int i=0;i<2;i++) {
            float4 lamp=fr.responding[i];
            wash=max(wash,lamp.w*(1.-smoothstep(3.,32.,distance(lamp.xyz,fr.carPos.xyz))));
        }
        color+=float3(.005,.081,.261)*wash*(.4+.6*sky);
    }
    float grain=hash2(floor((p.xy+p.z*float2(.6,.83))*612.0))-.5;
    color+=grain*(.016-.012*max(metallic,gloss));
    return half4(half3(saturate(color)),1);
}

// A projected print is painted on the actual fabric, with the scene's
// reversed depth test and perspective. A read-only depth state keeps
// the separate colour passes in registration. Seating, visitors, the
// projector itself and anything passing in front still occlude the film.
struct PrintPoint {float2 p; float4 color;};
struct PrintVary {float4 position [[position]];float2 uv;half4 ink;};
vertex PrintVary picture_vertex(uint i [[vertex_id]],device const PrintPoint* v [[buffer(0)]],
                               constant Frame &fr [[buffer(1)]],constant float4 &centre [[buffer(2)]]) {
    PrintVary out;
    out.uv=v[i].p/float2(960.,540.);
    float3 pos=centre.xyz+float3((.5-out.uv.x)*6.36,(.5-out.uv.y)*3.57,0.);
    out.position=fr.vp*float4(pos,1.);
    out.ink=half4(v[i].color);
    return out;
}
fragment half4 picture_fragment(PrintVary in [[stage_in]], constant Frame &fr [[buffer(1)]],
                               constant float4 &setting [[buffer(5)]]) {
    float2 d=in.uv-.5;
    if(any(abs(d)>.5))discard_fragment();
    float2 uv=in.uv*float2(960,540);
    float sample=setting.w;
    float coarse=fract(52.982*fract(dot(floor(uv)+float2(sample*1.113,sample),float2(.06711056,.00583715))));
    float dust=smoothstep(.986,.998,coarse)*.014;
    float vignette=1.036-.404*dot(d,d);
    float warm=(.977+.018*sin(sample*7.9))*vignette;
    float3 tint=float3(in.ink.rgb)*float3(1.,.987,.946)*warm;
    tint+=(coarse-.5)*.062+dust+.010+fr.sun.w*.023;
    return half4(half3(tint),in.ink.a);
}


// Independent service bay pipelines. Keep the indoor light loop and its
// ray query state out of every highway fragment, including mirror hits.
// Each bay has two rows of diffusers above the vehicle. Reflection rays
// use the same opaque bay and car meshes as the primary pass. The analytic
// strip highlight also gives the raster presets a legible paint finish.
float3 bayLamp(uint i) {
    return float3((i&1u) ? 2.8:-2.8,5.79,(i&2u) ? 2.5:-2.5);
}
float3 bayStrips(float3 p,float3 r,float width) {
    float2 at=abs(p.xz+(5.845-p.y)*r.xz/max(.005,r.y));
    float2 gap=max(abs(at-float2(2.8,2.5))-float2(.116,1.72),0.);
    float falloff=1./(1.+dot(gap,gap)*width);
    return float3(1.,.975,.87)*smoothstep(.04,.22,r.y)*falloff;
}
float3 bayDiffusion(float3 p,float3 n,float3 c,uint m,uint mask) {
    float3 ambient=float3(.293,.355,.397)+max(n.y,0.)*float3(.158,.162,.162);
    if(m==25u || m==18u || m==6u) return min(float3(1.),c*1.43+.13);
    for(uint i=0;i<4;i++) {
        float3 v=bayLamp(i)-p;
        float sq=max(dot(v,v),.01);
        float lambert=saturate(dot(n,v)*rsqrt(sq)*.83+.17);
        float3 tone=(i&1u) ? float3(1.,.91,.74):float3(.79,.91,1.);
        ambient+=tone*(12.6*lambert/(sq+17.))*((mask&(1u<<i)) ? .08:1.);
    }
    // Bounce off the lower wall and a cool grazing accent at the doors.
    ambient+=float3(.021,.065,.06)*saturate(2.2-p.y);
    float wall=smoothstep(5.1,9.86,max(abs(p.x),abs(p.z)));
    ambient*=1.-.15*wall;
    if(m!=47u) ambient*=.76+.24*smoothstep(0.,.49,p.y);
    return c*ambient;
}
half4 baySurface(Vary in,constant Frame &fr,float4 bounce,uint mask) {
    float3 p=in.world,c=float3(in.tint),d=normalize(p-fr.eyeTime.xyz);
    float3 n=normalize(float3(in.normal));
    if(dot(n,d)>0.) n=-n;
    float3 reflected=reflect(d,n);
    float fresnel=pow(saturate(1.+dot(d,n)),3.);
    uint m=in.mat;
    float3 surface=bayDiffusion(p,n,c,m,mask);
    float3 fallback=mix(float3(.097,.175,.208),float3(.69,.74,.71),smoothstep(-.28,.64,reflected.y));
    float3 mirror=mix(fallback,bounce.rgb,bounce.a);
    if(m==47u) {
        float2 uv=p.xz;
        float grit=hash2(floor(uv*172.))-.5;
        float cloud=smoothNoise(uv*1.38);
        float2 joint=abs(fract((uv+.57)*.44)-.5);
        float seam=smoothstep(.496,.499,max(joint.x,joint.y));
        // Broad contact term under the sill even on raster presets.
        float2 edge=abs(p.xz)-fr.studio.xz*float2(.384,.428);
        float shade=smoothstep(-.21,.49,max(edge.x,edge.y));
        float3 ceramic=surface*(.88+grit*.055+cloud*.104-seam*.143);
        float wet=.66+cloud*.34;
        surface=mix(ceramic,mirror,wet*(.061+fresnel*.155+bounce.a*(.14+.16*fresnel)));
        surface+=bayStrips(p,reflected,7.6)*.183;
        surface*=.38+.62*shade;
    } else if(m==5u || m==10u || m==15u || m==27u || m==4u) {
        bool alloy=m==10u;
        float gloss=m==15u ? .19:(alloy ? .73:1.);
        float amount=gloss*((alloy ? .21:.116)+fresnel*.45);
        surface=mix(surface,mirror,amount);
        surface+=bayStrips(p,reflected,alloy ? 34.:65.)*gloss*.62;
        // A broad edge on each flank picks up the open service door.
        float edge=pow(saturate(dot(reflected,normalize(float3(.82,.38,.49)))),9.);
        surface+=float3(.97,.75,.51)*edge*gloss*.21;
        surface+=float3(.68,.83,.95)*fresnel*.095;
    } else if(m==11u) {
        surface+=float3(.055,.059,.060)*fresnel;
    }
    return half4(half3(finishColor(surface)),1.h);
}
fragment half4 bay_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    return baySurface(in,fr,float4(0.),0u);
}
half4 bayGlass(Vary in,constant Frame &fr,float4 bounce) {
    float3 d=normalize(in.world-fr.eyeTime.xyz);
    float3 n=normalize(float3(in.normal));
    float rim=pow(saturate(1.-abs(dot(d,n))),3.);
    float3 r=reflect(d,n);
    float3 colour=mix(float3(.146,.225,.235),bounce.rgb,bounce.a);
    colour=colour*float3(.66,.82,.9)+bayStrips(in.world,r,71.)*.96;
    return half4(half3(finishColor(colour)),half(.46+.34*rim));
}
fragment half4 bay_glass_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]]) {
    return bayGlass(in,fr,float4(0.));
}
#if ENABLE_RT
float4 bayReflection(float3 p,float3 n,float3 direction,raytracing::instance_acceleration_structure scene,
                     constant MeshRef *meshes) {
    using namespace raytracing;
    intersector<triangle_data,instancing> closest;
    closest.assume_geometry_type(geometry_type::triangle);
    closest.accept_any_intersection(false);
    float3 origin=p+n*.008;
    auto hit=closest.intersect(ray(origin,direction,.004f,31.),scene,0xff);
    if(hit.type!=intersection_type::triangle) return float4(0.);
    const device Vtx *tri=meshes[hit.instance_id].points+3*hit.primitive_id;
    float2 b=hit.triangle_barycentric_coord;
    float3 color=(float3(tri[0].color.rgb)*(1.-b.x-b.y)+float3(tri[1].color.rgb)*b.x+float3(tri[2].color.rgb)*b.y)/255.;
    float3 normal=float3(tri[0].normal.xyz)/32000.;
    if(dot(normal,direction)>0.) normal=-normal;
    return float4(saturate(bayDiffusion(origin+direction*hit.distance,normal,color,tri->mat,0u)),1.);
}
fragment half4 bay_glass_ray_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]],
                                       raytracing::instance_acceleration_structure scene [[buffer(2)]],
                                       constant MeshRef *meshes [[buffer(3)]]) {
    float3 d=normalize(in.world-fr.eyeTime.xyz);
    float3 n=normalize(float3(in.normal));
    if(dot(d,n)>0.) n=-n;
    float4 bounce=0.;
    if((uint(fr.weather.w)&2u)==0u) bounce=bayReflection(in.world,n,reflect(d,n),scene,meshes);
    return bayGlass(in,fr,bounce);
}
fragment half4 bay_ray_fragment(Vary in [[stage_in]],constant Frame &fr [[buffer(1)]],
                               raytracing::instance_acceleration_structure scene [[buffer(2)]],
                               constant MeshRef *meshes [[buffer(3)]]) {
    using namespace raytracing;
    float3 v=in.world-fr.eyeTime.xyz;
    float dist=length(v);
    float3 n=normalize(float3(in.normal));
    n=dot(v,n)<0.?n:-n;
    uint mask=0;
    if((uint(fr.weather.w)&1u)==0u) {
        intersector<triangle_data,instancing> block;
        block.assume_geometry_type(geometry_type::triangle);
        block.accept_any_intersection(true);
        for(uint i=0;i<4;i++) {
            float3 vLamp=bayLamp(i)-in.world;
            float reach=length(vLamp);
            if(reach>.18 && dot(n,vLamp)>0.) {
                ray segment(in.world+n*.006,vLamp/reach,.003,reach-.055);
                if(block.intersect(segment,scene,0xff).type==intersection_type::triangle) mask|=1u<<i;
            }
        }
    }
    uint surface=in.mat;
    bool polished=surface==47u || surface==5u || surface==10u || surface==15u || surface==27u || surface==4u;
    float4 reflected=0.;
    if(polished && (uint(fr.weather.w)&2u)==0u) {
        float3 mirror=n;
        if(surface==47u) {
            float2 ripple=in.world.xz*5.69;
            mirror=normalize(n+float3(smoothNoise(ripple)-.5,0.,smoothNoise(ripple.yx+5.4)-.5)*.013);
        }
        reflected=bayReflection(in.world,n,reflect(v/max(.001,dist),mirror),scene,meshes);
    }
    return baySurface(in,fr,reflected,mask);
}
#endif
