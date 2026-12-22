/*
 A synthetic alpine sky. Standard full yaw, upper hemisphere only, zenith at top.
 Usage: ./sky width [seed] [quality] > sky.ppm
 */
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <vector>
#include <omp.h>
using namespace std;
using F=float;
constexpr F pi=3.14159265359, rad=pi/180.f;
constexpr int S=64;
F noiseTable[S*S*S+1];
unsigned hashN(unsigned n) {
    n ^= n >> 16; n *= 0x7feb352du; n ^= n >> 15; n *= 0x846ca68bu; n ^= n >> 16;
    return n;
}
F randf(unsigned n) {return float(hashN(n)>>8)*(1.f/16777216.f);}
struct V {
    F x,y,z;
    V(F x=0,F y=0,F z=0):x(x),y(y),z(z){}
    V operator+(V b) const {return V(x+b.x,y+b.y,z+b.z);}
    V operator-(V b) const {return V(x-b.x,y-b.y,z-b.z);}
    V operator*(F b) const {return V(x*b,y*b,z*b);}
    V operator*(V b) const {return V(x*b.x,y*b.y,z*b.z);}
};
F dot(V a,V b) {return a.x*b.x+a.y*b.y+a.z*b.z;}
V dir(F az,F el) {return V(sinf(az)*cosf(el),cosf(az)*cosf(el),sinf(el));}
V sun=dir(34*rad,26*rad);
F sq(F a){return a*a;}
F sat(F a){return max(0.f,min(1.f,a));}
F smooth(F a){return a*a*(3-2*a);}
F smooth(F lo,F hi,F a){return smooth(sat((a-lo)/(hi-lo)));}
F mix(F a,F b,F t){return a+(b-a)*t;}
V mix(V a,V b,F t){return a+(b-a)*t;}
F N(V p){
    int x=int(floorf(p.x)), y=int(floorf(p.y)), z=int(floorf(p.z));
    F u=smooth(p.x-x),v=smooth(p.y-y),w=smooth(p.z-z);
    int ix=x&(S-1),iy=(y&(S-1))*S,iz=(z&(S-1))*S*S;
    int jx=(x+1)&(S-1),jy=((y+1)&(S-1))*S,jz=((z+1)&(S-1))*S*S;
    return mix(mix(mix(noiseTable[ix+iy+iz],noiseTable[jx+iy+iz],u),
                   mix(noiseTable[ix+jy+iz],noiseTable[jx+jy+iz],u),v),
               mix(mix(noiseTable[ix+iy+jz],noiseTable[jx+iy+jz],u),
                   mix(noiseTable[ix+jy+jz],noiseTable[jx+jy+jz],u),v),w);
}
V turn(V v){
    return V(0.82f*v.y+0.573f*v.z, -0.8f*v.x+0.344f*v.y-0.492f*v.z, -0.6f*v.x-0.458f*v.y+0.656f*v.z);
}
F fbm(V p,int k=6,F gain=.54) {
    F a=1,b=0;
    for(int i=0;i<k;i++){b+=N(p)*a;a*=gain;p=turn(p)*2.023f;}
    return b;
}
F clouds(V p,int k){
    // carve a volume from a spatial noise field; cloud base is almost flat
    F z=p.z-1;
    V q=V(p.x,p.y,0.28f*z)+V(5.15,0.98,8.5);
    F f=N(q*1.215f)*.59f+.31f*N(q*2.5f);
    f-=.236f+sq(z-.052f)*2.55f+max(0.f,.028f-z)*9.f;
    if(f<-.48f)return 0;
    V r=turn(p)*4.7f;
    f+=N(r)*.365f;
    if(f<-.32f)return 0;
    F a=.218f;
    for(int i=0;i<k;i++){
        r=turn(r)*2.058f;
        f+=a*N(r);a*=.55f;
    }
    return smooth(0,.185,f);
}
F optical(V p){
    F b=0,d=.011f,step=.027f;
    for(int j=0;j<7;j++){
        if(p.z+d*sun.z>1.8f)break;
        b+=step*clouds(p+sun*d,max(1,3-j/3));
        if(b>.23f)break;
        d+=1.34f*step;step*=1.66f;
    }
    return b;
}
V clear_sky(V d){
    F g=dot(d,sun),u=max(0.f,1-g),height=d.z;
    V sky=V(32,99,171)+V(24,20,13)*(1-height);
    sky=sky+V(80,67,42)*expf(-height*3.45f)+V(118,71,24)*expf(-height*12.5f);
    sky=sky+V(53,41,23)*expf(-4.25f*u)+V(49,29,9)*expf(-31.f*u)+V(84,41,5)*(.0016f/(.0016f+u));
    V p=d*(1.f/(height+.017f));
    V q=V(p.x*.67f+.22f*p.y,p.y*3.2f,6.55f);
    F f=fbm(q*.51f,5);
    q.y+=f*0.68f; q.x+=f*.21f;
    F cirrus=smooth(.15f,1.15f,.31f*f+fbm(q+V(3,11,2),7,.66f)*.47f);
    return mix(sky,V(255,252,244),cirrus*.5f*smooth(.02f,.19f,height));
}
V render(V d,F rand,int quality) {
    V sky=clear_sky(d);
    F g=dot(sun,d);
    if(d.z<.07f)return sky;
    F t0=.964f/d.z,t1=1.75f/d.z;
    F tr=1;
    V color;
    F dt=(.005f+.0017f*t0)/(quality?1.63f:1.0f);
    F glint=expf(-(1-g)*7.f);
    for(F t=t0+dt*rand;t<t1;t+=dt){
        V p=d*t;
        F density=clouds(p,quality?6:4);
        if(density<.0005f)continue;
        F b=optical(p);
        F direct=expf(-16.f*b);
        F multiple=expf(-5.55f*b);
        F up=sat((p.z-1)*2.15f);
        V cloud=V(130,142,169)+V(31,29,28)*up+V(81,66,49)*multiple+V(66,54,39)*direct;
        cloud=cloud+V(89,66,43)*(glint*direct);
        F opacity=1.f-expf(-35.f*density*dt);
        color=color+cloud*(tr*opacity);
        tr*=1-opacity;
        if(tr<.007f)break;
    }
    V res=color+sky*tr;
    return mix(sky,res,expf(-.067f*(t0-.44f)-.011f*sq(t0-.44f))*smooth(.07f,.16f,d.z)*smooth(.999f,.991f,g));
}
int main(int argc,char**argv){
    int width=atoi(argv[1]),height=width/4,seed=argc>2?atoi(argv[2]):317;
    int quality=argc>3?atoi(argv[3]):0;
    for(int i=0;i<S*S*S;i++)noiseTable[i]=randf(i+seed*9654321U)*2-1;
    vector<unsigned char> result(width*height*3);
    #pragma omp parallel for schedule(dynamic,2) num_threads(3)
    for(int j=0;j<height;j++)for(int i=0;i<width;i++){
        F az=(i+.5f-width*.5f)*2*pi/width,el=(height-.5f-j)*2*pi/width;
        V d=dir(az,el);
        if (argc>4) { d=V((float(i)+.5f)/height-2.f,1.82f,1.15f-(float(j)+.5f)/height);d=d*(1.f/sqrtf(dot(d,d))); }
        V c=render(d,randf(i+j*width),quality);
        F add=randf(819651U+i+j*width);
        int k=(j*width+i)*3;
        result[k]=int(min(255.f,max(0.f,c.x+add)));
        result[k+1]=int(min(255.f,max(0.f,c.y+add)));
        result[k+2]=int(min(255.f,max(0.f,c.z+add)));
    }
    printf("P6\n%d %d\n255\n",width,height);
    fwrite(result.data(),1,result.size(),stdout);
}
