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
fragment half4 gradeFS(PostVertex in [[stage_in]],texture2d<half> scene [[texture(0)]],
                       depth2d<float> depth [[texture(1)]],texture2d<half> hot [[texture(2)]],
                       texture2d<half> mid [[texture(3)]],texture2d<half> wide [[texture(4)]],
                       constant float4 &cfg [[buffer(0)]]) {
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
        c+=streak*cfg.y*.27;
    }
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
    return {clip,x.color,x.st.xy,x.p.xy,float2(0.)};
}
fragment half4 inkFS(InkOut in [[stage_in]],texture2d<float> type [[texture(0)]],
                     texture2d<float> print [[texture(1)]]) {
    float4 c=in.color;
    if(in.clip.x>0. && distance(in.local,float2(158.,742.))>in.clip.x)discard_fragment();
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
