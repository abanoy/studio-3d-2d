#[compute]
#version 450
// Original HAS software triangle path tracer; no hardware ray-query extension.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0,std430) readonly buffer Triangles { vec4 tri[]; };
layout(set=0,binding=1,std430) readonly buffer Nodes { vec4 node[]; };
layout(set=0,binding=2,std430) readonly buffer Materials { vec4 mat[]; };
layout(set=0,binding=3,std430) readonly buffer Lights { vec4 lamp[]; };
layout(set=0,binding=4,std430) readonly buffer Parameters { vec4 p[]; };
layout(set=0,binding=5) uniform sampler2DArray maps;
layout(set=0,binding=6,std430) buffer Accumulation { vec4 accum[]; };
layout(set=0,binding=7,std430) writeonly buffer Pixels { uint pixels[]; };
layout(push_constant,std430) uniform Dispatch { ivec4 tile; ivec4 region; };
const float PI=3.14159265359;
uint rng;
float random01() { rng^=rng<<13; rng^=rng>>17; rng^=rng<<5; return float(rng>>8)* (1.0/16777216.0); }
vec3 linear_rgb(vec3 c) { return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),greaterThan(c,vec3(.04045))); }
vec3 srgb(vec3 c) { return mix(c*12.92,1.055*pow(max(c,vec3(0)),vec3(1.0/2.4))-.055,greaterThan(c,vec3(.0031308))); }
vec4 tex(int layer,vec2 uv,bool repeat_uv) { return textureLod(maps,vec3(repeat_uv?fract(uv):clamp(uv,vec2(0),vec2(1)),float(layer)),0); }
float channel(vec4 c,int index) { return index==4?dot(c.rgb,vec3(1.0/3.0)):c[clamp(index,0,3)]; }
bool bounds_hit(vec3 ro,vec3 inv,vec3 lo,vec3 hi,float closest) {
    vec3 a=(lo-ro)*inv,b=(hi-ro)*inv; vec3 mn=min(a,b),mx=max(a,b);
    return max(max(mn.x,mn.y),max(mn.z,.0001))<=min(min(mx.x,mx.y),min(mx.z,closest));
}
struct Hit { float t; int id; vec2 uv; vec3 bary; };
bool intersect_scene(vec3 ro,vec3 rd,float minimum,float limit,bool shadow_ray,out Hit hit) {
    hit.t=limit; hit.id=-1;
    vec3 inv=1.0/mix(rd,vec3(1e-20),lessThan(abs(rd),vec3(1e-20)));
    int stack[64];int top=0;stack[top++]=0;
    while(top>0) {
        int index=stack[--top]*2;vec4 lo=node[index],hi=node[index+1];
        if(!bounds_hit(ro,inv,lo.xyz-vec3(.00001),hi.xyz+vec3(.00001),hit.t))continue;
        int left=int(lo.w),right=int(hi.w);
        if(left>=0) { stack[top++]=right;stack[top++]=left;continue; }
        int begin=-left-1;
        for(int i=begin;i<begin+right;i++) {
            int offset=i*11;vec3 a=tri[offset].xyz,b=tri[offset+1].xyz,c=tri[offset+2].xyz;
            int shadow_mode=int(tri[offset+1].w);
            if((shadow_ray&&shadow_mode==0)||(!shadow_ray&&shadow_mode==3))continue;
            vec3 e1=b-a,e2=c-a,h=cross(rd,e2);float det=dot(e1,h);
            if(abs(det)<1e-10)continue;
            int m=int(tri[offset].w)*8;vec4 flags=mat[m+4];
            float facing=dot(rd,cross(e2,e1));
            if(!(shadow_ray&&shadow_mode==2)&&((int(flags.z)==0&&facing>=0)||(int(flags.z)==1&&facing<=0)))continue;
            float invdet=1.0/det;vec3 s=ro-a;float u=dot(s,h)*invdet;
            if(u<0||u>1)continue;
            vec3 q=cross(s,e1);float v=dot(rd,q)*invdet;
            if(v<0||u+v>1)continue;
            float t=dot(e2,q)*invdet;if(t<=minimum||t>=hit.t)continue;
            vec3 bary=vec3(1-u-v,u,v);vec4 uv01=tri[offset+6];
            vec2 uv=uv01.xy*bary.x+uv01.zw*bary.y+tri[offset+7].xy*bary.z;
            uv=uv*mat[m+6].xy+mat[m+6].zw;
            vec4 base=mat[m]*tex(int(mat[m+3].x),uv,mat[m+1].w>.5);
            if(flags.w>.5)base.a*=dot(vec3(tri[offset+8].a,tri[offset+9].a,tri[offset+10].a),bary);
            if((int(flags.x)==2&&base.a<flags.y)||(int(flags.x)==1&&random01()>base.a))continue;
            hit.t=t;hit.id=i;hit.uv=uv;hit.bary=bary;
        }
    }
    return hit.id>=0;
}
mat3 frame(vec3 n) {
    vec3 t=normalize(cross(abs(n.z)<.999?vec3(0,0,1):vec3(0,1,0),n));
    return mat3(t,cross(n,t),n);
}
vec3 fresnel(vec3 f0,float cosine) {return f0+(1-f0)*pow(clamp(1-cosine,0,1),5);}
float distribution(float nh,float alpha) { float a2=alpha*alpha;float d=nh*nh*(a2-1)+1;return a2/(PI*d*d); }
float masking(float nv,float alpha) {return 2*nv/(nv+sqrt(alpha*alpha+(1-alpha*alpha)*nv*nv));}
vec3 bsdf(vec3 n,vec3 v,vec3 l,vec3 base,float metallic,float roughness,float specular,out float pdf) {
    float nv=max(dot(n,v),0),nl=max(dot(n,l),0);pdf=0;if(nv<=0||nl<=0)return vec3(0);
    vec3 h=normalize(v+l);float nh=max(dot(n,h),0),vh=max(dot(v,h),1e-6);
    float alpha=max(.02,roughness*roughness);vec3 f0=mix(vec3(.16*specular*specular),base,metallic);
    vec3 f=fresnel(f0,vh);float d=distribution(nh,alpha);
    float probability=clamp(max(max(f0.r,f0.g),f0.b),.25,.9);
    pdf=(1-probability)*nl/PI+probability*d*nh/(4*vh);
    return (1-f)*(1-metallic)*base/PI+f*d*masking(nv,alpha)*masking(nl,alpha)/max(4*nv*nl,1e-6);
}
vec3 sample_direction(vec3 n,vec3 v,vec3 base,float metallic,float roughness,float specular) {
    vec3 f0=mix(vec3(.16*specular*specular),base,metallic);float probability=clamp(max(max(f0.r,f0.g),f0.b),.25,.9);
    float choose=random01(),u=random01(),phi=2*PI*random01();
    if(choose<probability) {
        float alpha=max(.02,roughness*roughness);float cosine=sqrt((1-u)/(1+(alpha*alpha-1)*u));
        vec3 h=frame(n)*vec3(sqrt(max(0,1-cosine*cosine))*vec2(cos(phi),sin(phi)),cosine);
        return reflect(-v,h);
    }
    return frame(n)*vec3(sqrt(u)*vec2(cos(phi),sin(phi)),sqrt(1-u));
}
vec3 trace(vec3 ro,vec3 rd,out float coverage) {
    vec3 throughput=vec3(1),radiance=vec3(0);coverage=1;
    for(int depth=0;depth<=tile.y;depth++) {
        Hit hit;
        float axial=max(dot(rd,p[3].xyz),.0001);
        if(!intersect_scene(ro,rd,depth==0?p[2].w/axial:.0001,depth==0?p[3].w/axial:1e20,false,hit)) {
            radiance+=throughput*p[5].rgb;
            if(depth==0&&p[5].w>.5) {coverage=0;radiance=vec3(0);}
            break;
        }
        int t=hit.id*11,m=int(tri[t].w)*8;bool repeat_uv=mat[m+1].w>.5;
        vec4 albedo=tex(int(mat[m+3].x),hit.uv,repeat_uv);
        vec3 base=mat[m].rgb*linear_rgb(albedo.rgb);
        if(mat[m+4].w>.5)base*=tri[t+8].rgb*hit.bary.x+tri[t+9].rgb*hit.bary.y+tri[t+10].rgb*hit.bary.z;
        vec3 emission=mat[m+1].rgb;vec3 emission_tex=linear_rgb(tex(int(mat[m+3].y),hit.uv,repeat_uv).rgb);
        emission=int(mat[m+5].w)==1?emission*emission_tex:emission+emission_tex*float(int(mat[m+3].y)!=0);
        radiance+=throughput*emission;
        vec3 geometric=normalize(cross(tri[t+2].xyz-tri[t].xyz,tri[t+1].xyz-tri[t].xyz));
        vec3 n=normalize(tri[t+3].xyz*hit.bary.x+tri[t+4].xyz*hit.bary.y+tri[t+5].xyz*hit.bary.z);
        if(dot(geometric,rd)>0)geometric=-geometric;
        if(dot(n,geometric)<0)n=-n;
        if(int(mat[m+5].x)!=0) {
            vec2 d1=tri[t+6].zw-tri[t+6].xy,d2=tri[t+7].xy-tri[t+6].xy;
            float determinant=d1.x*d2.y-d1.y*d2.x;
            if(abs(determinant)>1e-8) {
                vec3 tangent=((tri[t+1].xyz-tri[t].xyz)*d2.y-(tri[t+2].xyz-tri[t].xyz)*d1.y)/determinant;
                tangent=normalize(tangent-n*dot(tangent,n));
                vec3 nm=tex(int(mat[m+5].x),hit.uv,repeat_uv).rgb*2-1;nm.xy*=mat[m+2].w;nm.z=sqrt(max(0,1-dot(nm.xy,nm.xy)));
                vec3 raw_bitangent=((tri[t+2].xyz-tri[t].xyz)*d1.x-(tri[t+1].xyz-tri[t].xyz)*d2.x)/determinant;
                vec3 bitangent=cross(n,tangent)*sign(dot(cross(n,tangent),raw_bitangent));
                n=normalize(mat3(tangent,bitangent,n)*nm);
            }
        }
        if(dot(n,-rd)<=0)n=geometric;
        float roughness=clamp(mat[m+2].y*channel(tex(int(mat[m+3].z),hit.uv,repeat_uv),int(mat[m+5].y)),.02,1);
        float metallic=clamp(mat[m+2].x*channel(tex(int(mat[m+3].w),hit.uv,repeat_uv),int(mat[m+5].z)),0,1);
        float specular=mat[m+2].z;vec3 point=ro+rd*hit.t;vec3 origin=point+geometric*.0002;
        for(int i=0;i<int(p[4].z);i++) {
            int o=i*4;int kind=int(lamp[o].w);vec3 l;float distance=1e20,falloff=1;
            if(kind==0)l=-lamp[o+1].xyz;
            else {
                vec3 delta=lamp[o].xyz-point;distance=length(delta);l=delta/max(distance,.0001);
                float range=lamp[o+3].x;if(distance>=range)continue;
                float fade=max(0,1-pow(distance/range,4));falloff=1000/(4*PI*max(distance*distance,.0001))*fade*fade;
                if(kind==2) {float c=dot(-l,lamp[o+1].xyz);if(c<=lamp[o+1].w)continue;falloff*=pow(clamp((c-lamp[o+1].w)/(1-lamp[o+1].w),0,1),max(lamp[o+3].z,.001));}
            }
            float nl=max(dot(n,l),0);if(nl<=0)continue;Hit shadow;
            if(lamp[o+2].w>.5&&mat[m+7].x<.5&&intersect_scene(origin,l,.0001,distance-.0004,true,shadow))continue;
            float pdf;radiance+=throughput*bsdf(n,-rd,l,base,metallic,roughness,specular,pdf)*nl*lamp[o+2].rgb*falloff;
        }
        if(depth==tile.y)break;
        vec3 next=sample_direction(n,-rd,base,metallic,roughness,specular);float pdf;
        vec3 value=bsdf(n,-rd,next,base,metallic,roughness,specular,pdf);
        if(pdf<1e-8||dot(next,geometric)<=0)break;
        throughput*=value*max(dot(n,next),0)/pdf;
        if(depth>=3) { float survive=clamp(max(max(throughput.r,throughput.g),throughput.b),.05,.95);if(random01()>survive)break;throughput/=survive; }
        ro=origin;rd=next;
    }
    return radiance;
}
void main() {
    ivec2 xy=ivec2(gl_GlobalInvocationID.xy)+tile.zw;ivec2 size=ivec2(p[4].xy);
    if(any(greaterThanEqual(xy,min(size,tile.zw+region.xy))))return;
    int index=xy.y*size.x+xy.x;rng=uint(index)*747796405u+uint(tile.x)*2891336453u+7u;if(rng==0)rng=1;
    vec2 screen=(vec2(xy)+vec2(random01(),random01()))/vec2(size)*2-1;
    vec3 rd=normalize(p[3].xyz+p[1].xyz*screen.x*p[0].w*p[1].w-p[2].xyz*screen.y*p[0].w);
    float coverage;vec3 color=trace(p[0].xyz,rd,coverage);
    vec4 sum=(tile.x==0?vec4(0):accum[index])+vec4(color,coverage);accum[index]=sum;
    vec4 average=sum/float(tile.x+1);
    if(p[5].w>.5&&average.a>0)average.rgb/=average.a;
    vec3 exposed=average.rgb*exp2(p[4].w);
    vec3 mapped=srgb(exposed/(vec3(1)+exposed));
    pixels[index]=packUnorm4x8(vec4(clamp(mapped,0,1),average.a));
}
