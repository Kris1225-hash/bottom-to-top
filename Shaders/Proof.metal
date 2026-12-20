#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;
using namespace raytracing;

// Both primary visibility and the optional sun visibility use Metal triangle intersections.
kernel void trace(texture2d<float,access::write> out [[texture(0)]],
    primitive_acceleration_structure scene [[buffer(0)]],
    const device float3 *positions [[buffer(1)]],const device float3 *albedo [[buffer(2)]],
    constant uint &shadows [[buffer(3)]], uint2 tid [[thread_position_in_grid]]) {
    uint2 res(out.get_width(),out.get_height());
    if (any(tid>=res)) return;
    float2 uv=(float2(tid)+0.5-0.5*float2(res))/float(res.y);
    float3 eye=float3(10,6.4,-15), f=normalize(float3(0,2,0)-eye);
    float3 r=normalize(cross(float3(0,1,0),f)), up=cross(f,r);
    ray view(eye,normalize(f*1.35+r*uv.x-up*uv.y),0.01,300.);
    intersector<triangle_data> query;
    query.assume_geometry_type(geometry_type::triangle);
    auto primary=query.intersect(view,scene);
    float3 c = mix(float3(1,.73,.49),float3(.30,.59,.88),saturate(view.direction.y*3.+.15));
    if(primary.type==intersection_type::triangle) {
        uint i=primary.primitive_id;
        float3 pos=eye+primary.distance*view.direction;
        float3 n=normalize(cross(positions[3*i+1]-positions[3*i],positions[3*i+2]-positions[3*i]));
        n *= sign(-dot(n,view.direction));
        float3 sun=normalize(float3(-.96,.68,-.2));
        ray light(pos+n*.002,sun,.002,60.);
        query.accept_any_intersection(true);
        bool blocked = shadows && query.intersect(light,scene).type==intersection_type::triangle;
        c=albedo[i]*(.43+.13*n.y+(blocked?0.:.78*saturate(dot(sun,n))));
        c=mix(c,float3(1,.70,.43),smoothstep(26.,100.,primary.distance));
    }
    out.write(float4(pow(saturate(c),float3(.65)),1),tid);
}
