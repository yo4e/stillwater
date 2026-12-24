// Seamless material lookup, linear data. R = glacial gravel and sandy fines,
// G = fractured rock relief, B = caustic web. Bake once; no runtime tessellation.
// g++ -O3 -std=c++17 tools/detail.cpp -o /tmp/detail && /tmp/detail | convert ppm:- -strip PNG24:src/detail.png
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>

using std::min;
using std::max;
static float sat(float x) { return std::clamp(x,0.f,1.f); }
static float smooth(float x) { x=sat(x); return x*x*(3-2*x); }
static float hash(int x,int y,int n,unsigned s) {
    uint32_t v=uint32_t((x%n+n)%n)*1597334677u ^ uint32_t((y%n+n)%n)*3812015801u ^ s;
    v=(v^(v>>16))*0x7feb352du; v=(v^(v>>15))*0x846ca68bu;
    return float(v^(v>>16))*(1.f/4294967296.f);
}
static float noise(float x,float y,int n) {
    x*=n; y*=n;
    int a=floorf(x),b=floorf(y);
    float u=smooth(x-a),v=smooth(y-b);
    auto row=[&](int j){return (1-u)*hash(a,j,n,3)+u*hash(a+1,j,n,3);};
    return (1-v)*row(b)+v*row(b+1)-.5f;
}
struct Cell { float gap,dx,dy,material; };
static Cell cells(float x,float y,int n) {
    x*=n; y*=n;
    float a=10,b=10,dx=0,dy=0,mat=0;
    int i=floorf(x),j=floorf(y);
    for(int t=j-1;t<=j+1;t++)for(int k=i-1;k<=i+1;k++) {
        float u=x-k-.05f-.90f*hash(k,t,n,47), v=y-t-.05f-.90f*hash(k,t,n,394);
        float r=u*u+v*v;
        if(r<a){b=a;a=r;dx=u;dy=v;mat=hash(k,t,n,22);}
        else b=min(b,r);
    }
    return {sqrtf(b)-sqrtf(a),dx,dy,mat};
}
static float gravel(float u,float v,int n,float base,float density) {
    Cell c=cells(u,v,n);
    float r=hypotf(c.dx,c.dy);
    float mound=min(c.gap,.24f+.32f*c.material-r);
    float s=smooth(7*mound);
    float light=(.65f*c.dx-c.dy)*.38f;
    float grain=.33f+light+.37f*c.material;
    float mix=smooth(7*(density-std::abs(c.material-.5f)));
    return base+mix*(s*(grain-base)-.18f*(1-s)*smooth(4*mound+.92f));
}
static float rock(float u,float v){
    float x=u+noise(u,v,6)*.039f+noise(u,v,25)*.010f+noise(u,v,99)*.004f;
    float y=v+noise(v,u,8)*.063f+noise(v,u,27)*.014f+noise(v,u,91)*.004f;
    Cell a=cells(x,y,7), b=cells(x,y,19);
    float h=noise(x,y,6)+.57f*noise(x,y,16)+.31f*noise(x,y,37)+.19f*noise(x,y,87)+.087f*noise(x,y,180);
    return .4f*h+.24f*a.material+.074f*b.material+.082f*smooth(8*a.gap)+.035f*smooth(7*b.gap);
}
int main(){
    constexpr int size=512;
    printf("P6\n%d %d\n255\n",size,size);
    for(int j=0;j<size;j++)for(int i=0;i<size;i++) {
        float u=float(i)/size,v=float(j)/size;
        float grit=hash(i,j,size,31)-.5f;
        float x=u+noise(u,v,61)*.003f, y=v+noise(v,u,41)*.004f;
        float sand=gravel(x,y,91,.5f,.49f);
        sand=gravel(x,y,45,sand,.33f+noise(u,v,6)*.38f);
        sand=gravel(x,y,20,sand,.12f+noise(v,u,5)*.33f);
        sand+=.165f*grit+.067f*noise(u,v,167);
        float g=rock(u,v);
        float relief=.46f+g*.22f+(g-rock(u+.0014f,v-.0022f))*3.f+.142f*grit;
        float s=u+.019f*noise(u,v,13)+.062f*noise(v,u,5);
        float t=v+.019f*noise(v,u,16)+.075f*noise(u,v,6);
        float dist=cells(s,t,9).gap;
        float caustic=expf(-dist*13.f)*(.97f+noise(v,u,12));
        for(float value:{sand,relief,caustic}) putchar(int(255*sat(value)+.5f));
    }
}
