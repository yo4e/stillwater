// Directional transmittance of the canopy on the y=0 plane, in [-32,32]^2.
// Build in the repository root. No Godot runtime or GPU required.
// g++ -O3 -std=c++17 tools/sunprint.cpp -lz -o /tmp/sunprint
// /tmp/sunprint | convert pgm:- -strip -depth 8 -define png:color-type=0 src/sunprint.png
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <zlib.h>
using namespace std;
constexpr int size_px = 1280, ss = 4, width = size_px * ss;
static unsigned char shade[width][width];
struct Point { float x,z,u,v; };
struct Mask {
    int n;
    vector<unsigned char> data;
    Mask(int size, const char* command): n(size), data(n*n) {
        FILE *f=popen(command,"r");
        if(!f || fread(data.data(),1,data.size(),f)!=data.size() || pclose(f)!=0) exit(1);
    }
    int at(float u, float v) const {
        return data[clamp(int(u*n),0,n-1)+n*clamp(int(v*n),0,n-1)];
    }
};

static void triangle(Point a,Point b,Point c,const Mask* alpha) {
    float bx=b.x-a.x,bz=b.z-a.z,cx=c.x-a.x,cz=c.z-a.z;
    float area=bx*cz-bz*cx;
    if(fabsf(area)<.0001f)return;
    float inv=1/area;
    int x0=max(0,int(min({a.x,b.x,c.x}))),x1=min(width-1,int(max({a.x,b.x,c.x})));
    int z0=max(0,int(min({a.z,b.z,c.z}))),z1=min(width-1,int(max({a.z,b.z,c.z})));
    for(int z=z0;z<=z1;z++)for(int x=x0;x<=x1;x++){
        float dx=x+.5f-a.x,dz=z+.5f-a.z;
        float v=(dx*cz-dz*cx)*inv,w=(dz*bx-dx*bz)*inv,u=1-v-w;
        if(u<0||v<0||w<0)continue;
        if(alpha && alpha->at(u*a.u+v*b.u+w*c.u,u*a.v+v*b.v+w*c.v)<96)continue;
        shade[z][x]=1;
    }
}
template<class T> static vector<T> read_array(gzFile f,int count) {
    vector<T> v(count);
    if(gzread(f,v.data(),count*sizeof(T))!=int(count*sizeof(T)))exit(1);
    return v;
}
int main(){
    Mask pine(512,"convert src/fir.png -alpha extract -depth 8 gray:-");
    Mask leaf(512,"convert src/leaf.png -alpha extract -depth 8 gray:-");
    gzFile file=gzopen("src/valley.data","rb");
    if(!file)return 1;
    read_array<float>(file,241*241);
    // Same mesh format, transforms, UV cutouts and sun vector as in the shaders.
    for(;;) {
        int k=read_array<int>(file,1)[0];
        if(k<0)break;
        auto header=read_array<int>(file,3);
        int n=header[0],indices=header[1],copies=header[2];
        auto xyz=read_array<float>(file,3*n),uv=read_array<float>(file,2*n);
        read_array<float>(file,4*n);
        auto index=read_array<int>(file,indices);
        auto matrices=read_array<float>(file,12*copies);
        if(k<3 || k>5) continue;
        vector<Point> p(n);
        for(int i=0;i<copies;i++){
            float *m=matrices.data()+12*i;
            for(int j=0;j<n;j++){
                float *v=xyz.data()+3*j;
                float y=v[1]*m[5]+m[7];
                float x=v[0]*m[0]+v[2]*m[2]+m[3]-y*.5026f/.43837f;
                float z=v[0]*m[8]+v[2]*m[10]+m[11]+y*.74517f/.43837f;
                p[j]={(x+32)*width/64,(z+32)*width/64,uv[2*j],uv[2*j+1]};
            }
            for(int j=0;j<indices;j+=3)
                triangle(p[index[j]],p[index[j+1]],p[index[j+2]],k==4?&pine:k==5?&leaf:nullptr);
        }
    }
    gzclose(file);
    printf("P5\n%d %d\n255\n",size_px,size_px);
    for(int z=0;z<width;z+=ss)for(int x=0;x<width;x+=ss){
        int blocked=0;
        for(int j=0;j<ss;j++)for(int i=0;i<ss;i++)blocked+=shade[z+j][x+i];
        putchar(255-blocked*255/(ss*ss));
    }
}
