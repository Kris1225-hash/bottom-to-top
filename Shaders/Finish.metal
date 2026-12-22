#include <metal_stdlib>
using namespace metal;
struct PostVertex {float4 pos [[position]];float2 uv;};
vertex PostVertex displayVS(uint id [[vertex_id]]){
    float2 p=float2(id==1?3.:-1.,id==2?3.:-1.);
    PostVertex q={float4(p,0.,1.),p*float2(.5,-.5)+.5};
    return q;
}
constexpr sampler linearClamp(coord::normalized,filter::linear,address::clamp_to_edge);
fragment half4 copyFS(PostVertex in [[stage_in]],texture2d<half> inColor [[texture(0)]]) {
    return inColor.sample(linearClamp,in.uv);
}
float luma(float3 v){return dot(v,float3(.299,.587,.114));}
float3 filtered(texture2d<half> image,float2 uv,float2 inv) {
    float3 c=float3(image.sample(linearClamp,uv).rgb);
    float tl=luma(float3(image.sample(linearClamp,uv+inv*float2(-1,-1)).rgb));
    float tr=luma(float3(image.sample(linearClamp,uv+inv*float2(1,-1)).rgb));
    float bl=luma(float3(image.sample(linearClamp,uv+inv*float2(-1,1)).rgb));
    float br=luma(float3(image.sample(linearClamp,uv+inv*float2(1,1)).rgb));
    float lo=min(min(tl,tr),min(bl,br)),hi=max(max(tl,tr),max(bl,br));
    float mid=luma(c);lo=min(lo,mid);hi=max(hi,mid);
    if(hi-lo<max(.039,hi*.118))return c;
    float2 edge=float2(-((tl+tr)-(bl+br)),(tl+bl)-(tr+br));
    float reduce=max((tl+tr+bl+br)*.03125,.0078125);
    float scale=1./(min(abs(edge.x),abs(edge.y))+reduce);
    edge=clamp(edge*scale,-6.,6.)*inv;
    float3 a=.5*(float3(image.sample(linearClamp,uv+edge*(-1./6.)).rgb)+float3(image.sample(linearClamp,uv+edge*(1./6.)).rgb));
    float3 b=a*.5+.25*(float3(image.sample(linearClamp,uv-edge*.5).rgb)+float3(image.sample(linearClamp,uv+edge*.5).rgb));
    return mix(c,(luma(b)<lo||luma(b)>hi)?a:b,.86);
}
float h2(float2 p) {return fract(52.982*fract(dot(p,float2(.06711,.005837))));}
float depthAt(depth2d<float> t,float2 uv) {
    constexpr sampler pointClamp(coord::normalized,filter::nearest,address::clamp_to_edge);
    return .105/max(.00001,t.sample(pointClamp,uv));
}
// Depth discontinuity occlusion for contact detail. Neither preset treats this as RT.
float contact(depth2d<float> t,float2 uv,float2 inv,float dist) {
    if(dist>115.||dist<.15) return 1.;
    const float2 axes[6]={float2(1,0),float2(.866,.5),float2(.5,.866),float2(0,1),float2(-.5,.866),float2(-.866,.5)};
    float occ=0.,radius=clamp(1./(inv.y*dist)*.134,2.1,22.);
    for(int i=0;i<6;i++){
        float px=radius*(i%2==0 ? 1.:.49);
        float2 offset=axes[i]*px*inv;
        float a=depthAt(t,uv-offset)-dist,b=depthAt(t,uv+offset)-dist;
        float screen=px*inv.y*dist;
        float sum=atan2(-a,screen)+atan2(-b,screen);
        occ+=saturate(sum*.62-.018)*(1.-smoothstep(.41,1.58,max(abs(a),abs(b))));
    }
    return 1.-occ*.067;
}
// Four linear samples cover a full 4x4 footprint, before downsampling.
// Gate each independently so bright lettering survives subpixel movement.
fragment half4 brightPass(PostVertex in [[stage_in]],texture2d<half> tex [[texture(0)]]) {
    float2 inv=1./float2(tex.get_width(),tex.get_height());
    float3 value=0.;
    for(int y=-1;y<=1;y+=2) for(int x=-1;x<=1;x+=2) {
        float3 rgb=float3(tex.sample(linearClamp,in.uv+inv*float2(x,y)).rgb);
        float peak=max(rgb.x,max(rgb.y,rgb.z));
        value+=rgb*smoothstep(.61,.96,peak)*smoothstep(.18,.68,luma(rgb)+.12*peak);
    }
    return half4(half3(value*.25),1);
}
fragment half4 scatterPass(PostVertex in [[stage_in]],texture2d<half> tex [[texture(0)]]) {
    float2 inv=1./float2(tex.get_width(),tex.get_height());
    half3 c=0;
    for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
        half weight=half((2-abs(x))*(2-abs(y)))/16.h;
        c+=tex.sample(linearClamp,in.uv+float2(x,y)*inv*1.5).rgb*weight;
    }
    return half4(c,1);
}
struct Glass {
    float4 horizontal,vertical,forward,eye,base,up,sweep,lizard;
};
// Both blades move on the same inclined plane as the beads. Invert their
// cosine stroke to find the more recent of the outward and return passes.
float wetAge(float2 q,float hub,constant Glass &g) {
    float2 arm=float2(hub-q.x,q.y);
    float r=length(arm);
    float pos=(atan2(arm.y,arm.x)-g.sweep.x)/g.sweep.y;
    if(pos<0. || pos>1. || r<g.sweep.z || r>g.sweep.w)return 1.;
    float moment=acos(clamp(1.-2.*pos,-1.,1.))*.159154943;
    float phase=g.vertical.w;
    return min(fract(phase-moment),fract(phase+moment));
}
float3 rainGlass(texture2d<half> scene,float2 uv,float3 c,float depth,float2 inv,constant Glass &g,float rain,float clock) {
    float3 ray=g.forward.xyz+(uv.x*2.-1.)*g.horizontal.xyz+(1.-uv.y*2.)*g.vertical.xyz;
    float3 normal=float3(0.,-g.up.z,g.up.y);
    float axial=dot(normal,ray);
    if(axial<.03)return c;
    float t=dot(g.base.xyz-g.eye.xyz,normal)/axial;
    if(t<0. || depth<t+.006)return c;
    float3 p=g.eye.xyz+ray*t;
    float2 q=float2(p.x,dot(p-g.base.xyz,g.up.xyz));
    if(q.y<0. || q.y>.626 || q.x< -1.173+.174*q.y || q.x>.455-.174*q.y)return c;
    float age=min(wetAge(q,g.base.w,g),wetAge(q,g.up.w,g));
    float speed=saturate(g.eye.w/35.);
    float buildup=smoothstep(.008,.56-.23*speed,age);
    // Stray runnels in the unswept corners drain slowly down the glass.
    float2 onGlass=q;
    float unswept=step(.999,age);
    onGlass.y+=clock*.009*unswept;
    float2 tile=onGlass*float2(51.,47.);
    float2 cell=floor(tile);
    float seed=h2(cell+97.);
    float2 center=float2(.24)+.52*float2(h2(cell*2.81+37.),h2(197.-cell.yx*3.27));
    float2 delta=fract(tile)-center;
    float gate=smoothstep(.21,.81,buildup)*(.31+.22*speed)*rain;
    float radius=(.049+.122*h2(cell*3.032+7.36))*smoothstep(seed-.017,seed+.017,gate);
    delta.x+=delta.y*(.06+speed*.12);
    delta.y*=.95-.19*unswept;
    float d=length(delta);
    float arc=1.-smoothstep(.003,.022,age);
    c=mix(c,c*float3(.978,.996,1.)+float3(.011,.022,.028),rain*(.32*buildup+.7*arc));
    if(d<radius && radius>.004) {
        float2 bend=delta/radius;
        float3 sampleColor=float3(scene.sample(linearClamp,uv+inv*(bend*9.+float2(.9,-1.5))).rgb);
        float edge=smoothstep(.54,.88,d/radius);
        float glint=1.-smoothstep(.04,.39,length(bend+float2(.24,.46)));
        float3 refracted=sampleColor*(1.-.43*edge)+float3(.49,.57,.62)*glint;
        refracted+=float3(.11,.15,.18)*smoothstep(.48,.94,bend.y);
        c=mix(c,refracted,(1.-smoothstep(.83,1.,d/radius))*.87);
    }
    return c;
}
// Stray droplets on the tripod lens and on the left pane of the Midge.
// A winding path feeds the tear below. Look up the refracted colour in
// the resolved picture, so it works with both renderers and costs nothing
// on a dry lens. The rain crossing the yard is separate world geometry.
float3 lizardPane(texture2d<half> scene,float2 uv,float3 light,float4 shot) {
    bool door=shot.x>1.5;
    float2 q=(uv-.5)*float2(shot.z,1.);
    for(int pass=0;pass<2;pass++){
        float scale=pass==0 ? (door ? 10.:6.5):24.;
        float2 field=q*scale;
        float seed=h2(float2(floor(field.x),pass+5.));
        float speed=door ? 1.5*seed*seed+.29:.063*seed;
        field.y-=shot.y*speed+seed*14.;
        float2 cell=floor(field);
        float size=h2(cell+float2(67.35,139.4));
        if(size<(door ? .39:.68))continue;
        float2 d=fract(field)-.5;
        float phase=shot.y*(door ? 2.5:.32)+size*137.;
        d.x-=(h2(cell+9.)-.5)*.7+.014*sin(phase+d.y*3.);
        d.y-=(h2(cell+23.)-.5)*.36+.045*sin(phase);
        float radius=.018+.076*pow(size,3.);
        if(door && pass==0 && size>.8 && d.y<0.){
            float thin=1.-smoothstep(.001,.014,abs(d.x));
            light+=float3(.071,.081,.09)*thin*smoothstep(-.4,-.06,d.y);
        }
        float2 inside=d/float2(radius,radius*(door ? 1.67:1.13));
        float r=length(inside);
        if(r>1.15)continue;
        float2 bend=inside*(.8+.3*r);
        float2 pull=float2(bend.x/shot.z,bend.y)*(1.17*radius/scale);
        float3 cloud=float3(scene.sample(linearClamp,uv-pull).rgb);
        float shade=1.-.35*smoothstep(.32,.94,r);
        float spec=pow(max(0.,1.-length(inside-float2(-.3,-.43))*1.3),6.);
        cloud=cloud*shade+float3(.75,.90,1.)*(.87*spec+.19*smoothstep(.46,.94,bend.y));
        light=mix(light,cloud,(1.-smoothstep(.63,1.12,r))*.92);
    }
    return light;
}
fragment half4 gradeFS(PostVertex in [[stage_in]],texture2d<half> scene [[texture(0)]],
                       depth2d<float> depth [[texture(1)]],texture2d<half> hot [[texture(2)]],
                       texture2d<half> mid [[texture(3)]],texture2d<half> wide [[texture(4)]],
                       constant float4 &cfg [[buffer(0)]],constant Glass &glass [[buffer(1)]]) {
    float2 uv=in.uv;
    float2 inv=1./float2(scene.get_width(),scene.get_height());
    float3 c=filtered(scene,uv,inv);
    float d=depthAt(depth,uv);
    c*=contact(depth,uv,inv,d);
    float3 light=0.;
    const float2 dir[4]={float2(1,0),float2(.3,.95),float2(-.8,.59),float2(-.5,-.866)};
    for(int j=0;j<4;j++){
        float3 p=float3(scene.sample(linearClamp,uv+dir[j]*inv*4.3).rgb);
        light+=max(float3(0.),p-.86)*smoothstep(.69,.97,max(p.x,max(p.y,p.z)));
    }
    c+=light*.115;
    if(cfg.w>0.) {
        float3 glow=float3(wide.sample(linearClamp,uv).rgb)*.57;
        glow+=float3(mid.sample(linearClamp,uv).rgb)*.44;
        float2 k=inv*3.2;
        float3 nearGlow=float3(hot.sample(linearClamp,uv+float2(k.x,0.)).rgb+
                         hot.sample(linearClamp,uv-float2(k.x,0.)).rgb+
                         hot.sample(linearClamp,uv+float2(0.,k.y)).rgb+
                         hot.sample(linearClamp,uv-float2(0.,k.y)).rgb)*.061;
        c+=(glow+nearGlow)*cfg.w*saturate(1.-c);
    }
    float2 q=2.*uv-1.;
    float vignette=1.-.094*pow(saturate(dot(q,q)*.61),1.68);
    c*=vignette;
    c=mix(float3(luma(c)),c,1.087);
    c=c*float3(1.025,1.016,1.003)+float3(.006,.009,.013);
    c+=float3(.035,.033,.047)*(1.-smoothstep(.065,.45,luma(c)));
    if(cfg.y>.025) {
        float2 rain=uv*float2(190.,39.);
        rain.x+=rain.y*.26;
        rain.y-=cfg.x*18.;
        float2 cell=floor(rain);
        float streak=smoothstep(.945,1.,h2(cell))*smoothstep(.71,.92,fract(rain.x))*smoothstep(.09,.78,fract(rain.y));
        c+=streak*cfg.y*(glass.horizontal.w>0. ? .105*smoothstep(1.,1.5,d):.27);
        if(glass.horizontal.w>0. && glass.forward.w>.032)c=rainGlass(scene,uv,c,d,inv,glass,cfg.y,cfg.x);
    }
    if(glass.lizard.x>.5)c=lizardPane(scene,uv,c,glass.lizard);
    c+=float3(.31,.036,.015)*cfg.z*pow(saturate(dot(q,q)*.7),1.2);
    return half4(half3(saturate(c)),1);
}
struct Ink {float4 p;float4 color;float4 st;};
struct InkOut {
    float4 p [[position]];
    float4 color;
    float2 uv;
    float2 local;
    float2 clip [[flat]];
};
vertex InkOut inkVS(const device Ink *v [[buffer(0)]],uint i [[vertex_id]]) {
    Ink x=v[i];
    return {float4(x.p.xy*float2(2./1600.,-2./900.)+float2(-1.,1.),0,1),x.color,x.st.xy,x.p.xy,x.st.zw};
}
vertex InkOut signVS(const device Ink *v [[buffer(0)]],constant float4x4 &vp [[buffer(1)]],uint i [[vertex_id]]) {
    Ink x=v[i];
    float4 clip=vp*float4(x.p.xyz,1.);
    clip.z+=.000025;
    return {clip,x.color,x.st.xy,x.p.xy,float2(0.,x.st.w)};
}
fragment half4 inkFS(InkOut in [[stage_in]],texture2d<float> type [[texture(0)]],
                     texture2d<float> print [[texture(1)]],texture2d<float> portraits [[texture(2)]]) {
    float4 c=in.color;
    if(in.clip.x>0. && distance(in.local,float2(158.,742.))>in.clip.x)discard_fragment();
    if(in.clip.y>3.5) {
        // Two instant prints. The physical packet is still wet. The album
        // uses the same negatives, with its own moving paper and glaze.
        constexpr sampler held(coord::normalized,filter::linear,address::clamp_to_edge);
        float3 printInk=print.sample(held,in.uv).rgb;
        float2 local=float2(fract(in.uv.x*2.),in.uv.y)-.5;
        float n=fract(52.982*fract(dot(in.uv,float2(126.345,379.847))));
        float l=dot(printInk,float3(.29,.6,.11));
        printInk=mix(l,printInk,.87)*float3(1.24,1.19,1.16)+float3(.051,.043,.033);
        printInk*=1.05-.34*dot(local,local);
        printInk+=.023*(n-.5);
        return half4(float4(mix(float3(.22,.25,.25),saturate(printInk),c.r),1.));
    }
    if(in.clip.y>2.5) {
        // One ink on warm stock. The 30-degree screen travels with the sheet,
        // the gain is smaller in highlights so its white stays with the page.
        constexpr sampler paper(coord::normalized,filter::linear,address::clamp_to_edge);
        float x=print.sample(paper,in.uv).r;
        float2 wh=in.uv*float2(147.,72.78);
        float2 cell=fract(float2(.866025*wh.x-.5*wh.y,.5*wh.x+.866025*wh.y))-.5;
        float dotSize=1.-smoothstep(.18,.66,length(cell));
        float shade=saturate(x+(0.47-dotSize)*(.16+.38*x*(1.-x)));
        float3 ink=mix(float3(.072,.085,.094),float3(.923,.887,.789),shade);
        return half4(float4(ink,1.)*c);
    }
    if(in.clip.y>1.5) {
        constexpr sampler plate(coord::normalized,filter::linear,mip_filter::linear,address::clamp_to_edge);
        return half4(portraits.sample(plate,in.uv)*c);
    }
    if(in.clip.y>0.5) {
        constexpr sampler photo(coord::normalized,filter::linear,address::clamp_to_edge);
        return half4(print.sample(photo,in.uv)*c);
    }
    if(in.uv.x>=0.) {
        constexpr sampler s(coord::normalized,filter::linear,mip_filter::linear,address::clamp_to_edge);
        c.a*=type.sample(s,in.uv).r;
    }
    return half4(c);
}
