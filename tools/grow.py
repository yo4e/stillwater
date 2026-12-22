"""Build a small, reproducible alpine basin. Units in metres. XZ ground plane."""
import struct,random,gzip
from math import *
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter,map_coordinates
from scipy.spatial import ConvexHull
from random import uniform as u
random.seed(8713);np.random.seed(429)
N=241; span=80
def field(n,k):
    a=np.random.randn(k,k)
    return map_coordinates(a,np.mgrid[0:k-1:complex(n),0:k-1:complex(n)],order=3)
def rad(x,z):
    return np.hypot(x*.92,z*1.10)-13.8+1.4*np.sin(x*.33+z*.24)+.56*np.cos(z*.52-x*.4)+.31*np.sin(z*.89+x*.72)
def path(x,z):
    return abs(rad(x,z)-3.05-np.sin(z*.4)*.47)
z,x=np.mgrid[-40:40:complex(N),-40:40:complex(N)]
d=rad(x,z)
rise=field(N,9)*.18+field(N,16)*.12+field(N,39)*.048+field(N,89)*.023+field(N,203)*.009
land=np.where(d>0, .77*(1-np.exp(-d*.54))+.14*d, .31*d-.066*d*d)+rise*(.42+np.clip(d/5,0,2))
land+=np.maximum(0,d-5)**1.3*(.13+field(N,7)*.061)
land-=np.exp(-path(x,z)**2*2)*.11
land*=1.-.62*np.exp(-((x+1.5)/18)**2)*np.clip((-z-8)/10,0,1)
land=np.clip(land,-4.8,17)
def height(x,z):
    a=(x+40)*3;b=(z+40)*3
    i=int(a);j=int(b);a-=i;b-=j
    return (land[j,i]*(1-a)+land[j,i+1]*a)*(1-b)+(land[j+1,i]*(1-a)+land[j+1,i+1]*a)*b
D=1024
Z,X=np.mgrid[-40:40:complex(D),-40:40:complex(D)]
lm=map_coordinates(land,[(Z+40)*3,(X+40)*3],order=1)
depth=np.clip(.5+lm/8,0,1)
trail=np.clip(1.3-1.38*path(X,Z)+field(D,86)*.13+field(D,195)*.09,0,1)
shade=Image.new('L',(D*2,D*2),255); sh=ImageDraw.Draw(shade)
def shadow(x,z,rx,rz,color):
    s=D*2/span;sh.ellipse(((40+x-rx)*s,(40+z-rz)*s,(40+x+rx)*s,(40+z+rz)*s),color)
out=gzip.open('src/valley.data','wb',compresslevel=5)
def put(row,k='f'):out.write(np.array(row,dtype='<'+k).tobytes())
def ints(*arg):put(arg,'i')
put(land)
def grididx(n,m):
    a=np.arange((n-1)*m).reshape(n-1,m)[:,:-1].ravel()
    return (a[:,None]+np.array([0,1,m,1,m+1,m])).ravel()
def mesh(id,P,T,C,I,B=()):
    ints(id,len(P),len(I),len(B))
    put(P);put(T);put(C);put(I,'i')
    if len(B):
        data=[]
        for tx,ty,tz,a,w,h,r in B:
            c=cos(a);s=sin(a)
            data.append([w*c,0,-r*s,tx,0,h,0,ty,w*s,0,r*c,tz])
        put(data)
def grid(id,x,y,z,r,g,b):
    h,w=x.shape
    mesh(id,np.stack([x,y,z],2).reshape(-1,3),np.zeros((x.size,2)),np.stack([r,g,b,x*0+1],2).reshape(-1,4),grididx(h,w))
nz,nx=np.gradient(land,1/3)
k=np.sqrt(1+nx*nx+nz*nz)
grid(0,x,land,z,.5-.5*nx/k,.5+.5/k,.5-.5*nz/k)
# layer two irregular glacial ridges against the sky
for j in range(2):
    w,h=721,43
    t,a=np.mgrid[0:1:complex(h),-pi:pi:complex(w)]
    def f(l,v=5):
        arr=np.random.randn(v,l)
        return map_coordinates(arr,[t*(v-1),(a+pi)/(2*pi)*l],order=3,mode='grid-wrap')
    b=a+f(19)*.029
    crest=(.42+.075*np.cos(b*5)+.072*np.sin(b*12-1) if not j else .21+.054*np.cos(8*b+2))
    crest+=f(19,2)*.024+f(42,2)*.022+f(98,2)*.011+f(236,2)*.005
    R=([430,183][j])*(1+t*.63+f(9)*.049+f(54)*.012)
    e=crest*(1-abs((t-.61)*2.12)**1.04)+.046*f(15)+.024*f(38,7)+.014*f(89,10)+.008*f(221,13)+.004*f(475,26)
    e[-1]=-.2;e[0]=-.25
    for v in (R,e):v[:,-1]=v[:,0]
    e*=.775 if not j else .88
    y=e*R
    if j:y-=4
    grid(1,R*np.sin(a),y,-R*np.cos(a),np.ones_like(e)*j,np.clip(.5+.16*f(58,8),0,1),e.clip(0,1))
coll=[]
class Shape:
    def __init__(self):
        self.p=[];self.uv=[];self.cl=[];self.i=[]
    def pt(self,pt,uv,c):
        self.p.append(pt);self.uv.append(uv);self.cl.append(c)
    def face(self,p,q,r,s):
        self.i.extend((p,q,r,q,s,r))
    def stem(self,base,tip,w,r,n,white=0):
        j=len(self.p);a,b,c=base;dx,dy,dz=np.subtract(tip,base)
        v=np.array([dx,dy,dz]);v=v/np.linalg.norm(v)
        right=np.cross(v,[0,0,1])
        right/=np.linalg.norm(right)
        up=np.cross(v,right)
        for i in range(n+1):
            t=i/n*2*pi
            normal=cos(t)*right+sin(t)*up
            for p,s,l in [(base,w,0),(tip,r,1)]:
                self.pt(p+normal*s,[i/n,l],(*(.5+normal*.5),white))
            if i:
                self.face(j,j+2,j+1,j+3);j+=2
    def card(self,base,tip,side,tone):
        j=len(self.p)
        a=np.array(base);b=np.array(tip);side=np.array(side)
        for p,f in [(a,0),(b,1)]:
            self.pt(p-side,[0,1-f],tone);self.pt(p+side,[1,1-f],tone)
        self.face(j,j+1,j+2,j+3)
    def submit(self,id,ins):mesh(id,self.p,self.uv,self.cl,self.i,ins)
trees=[[] for _ in range(9)]
centers=[]
def grow(x,z,h,kind,thick=1.0):
    y=height(x,z)
    w=h*u(.78,1.16)*thick
    trees[kind].append((x,y-.09,z,u(0,2*pi),w,h,w))
    centers.append((x,z))
    if hypot(x,z)<31:coll.append([x,z,max(.19,w*.016)+.18])
    if hypot(x,z)<34:
        shadow(x,z,w*.066,w*.068,63)
        for i in range(105):
            f=u(.24,1);l=(1-.7*f)*w*u(.01,.237)
            a=u(0,6.283);xx=x+cos(a)*l-.78*h*f;zz=z+sin(a)*l+1.26*h*f
            s=u(.025,.106)*h*(1.45-f)
            shadow(xx,zz,s,s*1.2,random.choice([24,26,38,57,68]))
        sh.line([((x+40)*25.6,(z+40)*25.6),((x+40-h*.52)*25.6,(z+40+h*.84)*25.6)],36,max(2,int(w*.42)))
for v in [(-4.45,14.65,11.3,5),(-6.7,16,12.2,0),(5.2,15.6,12.4,2),(7.7,14.8,8.1,6),(-9.5,12.3,10,3),(4,20.1,11,7),(-10,-11,8,4),(13,8,9,6)]:
    if height(*v[:2])>-.1:grow(*v)
for i in range(2700):
    x,z=u(-37,37),u(-37,37);d=rad(x,z)
    if d<.58 or d>22 or (path(x,z)<1.07 and d<6) or (z>10 and abs(x)<4.9 and z<19.9):continue
    if z<-8 and abs(x)<7 and d<7 and u(0,1)<.89: continue
    if any((a-x)**2+(b-z)**2<(2.17 if d>7 else 2.7)**2 for a,b in centers):continue
    h=u(5.2,13.9) if d>3.6 else u(2.8,8.6)
    if z<-6:h*=.36+.56*min(abs(x)/18,1)
    grow(x,z,h,8 if d>13 else (random.randint(5,7) if u(0,1)<.23 else random.randint(0,4)))
print('trees',list(map(len,trees)))
for kind,ins in enumerate(trees):
    trunk=Shape();leaves=Shape()
    if kind<5 or kind==8:
        base=u(.10,.28) if kind else .39
        trunk.stem((0,-.04,0),(0,1,0),.016,.001,9)
        n=123 if kind!=8 else 58
        for i in range(n):
            f=i/n;y=base+(1-base)*f;a=i*2.394+u(-.25,.25)
            l=(1-f)**.61*u(.146,.237)+.009
            tip=u(-.66,.096)+f*.58
            side=l*u(.45,.70)
            tone=u(.67,1.06)
            v=(cos(a)*l,l*tip,sin(a)*l)
            if i%3==0 and i<95 and kind!=8:trunk.stem((0,y,0),(v[0]*.77,y+v[1]*.7,v[2]*.77),.003,.0005,4)
            for side_y in ([u(-.7,.7),u(.82,1.1)] if i%4==1 else [u(-.85,.85)]):
                leaves.card((0,y,0),(v[0],y+v[1],v[2]),(-sin(a)*side,side*side_y,cos(a)*side),(tone,.4+f*.47,.5+.5*cos(a+.97),1))
        leaves.submit(4,ins)
    else:
        trunk.stem((0,-.06,0),(0,.91,0),.014,.002,9,1)
        for j in range(22):
            a=j*2.4;y=.22+j*.027
            l=u(.07,.23)*(1-.62*j/22)
            b=(cos(a)*l,y+u(.12,.28),sin(a)*l)
            trunk.stem((0,y,0),b,.004,.001,4,1)
            for i in range(6):
                t=u(0,6.28);wi=u(.064,.115)
                end=(b[0]+cos(t)*wi,b[1]+u(-.125,.17),b[2]+sin(t)*wi)
                leaves.card(b,end,(-sin(t)*wi,u(-.066,.066),cos(t)*wi),(u(.6,1),b[1]*.7+.24,.5+.5*cos(t+.97),1))
        leaves.submit(5,ins)
    trunk.submit(3,ins)
rock=[[] for _ in range(7)]
for i in range(5100):
    a=u(-pi,pi);l=u(9,28);x,z=sin(a)*l,cos(a)*l
    d=rad(x,z)
    if d>1.2 and random.random()>.25:continue
    w=.032+random.random()**4*(.52 if d<1.1 else .25)
    if i<160:w*=2.8
    if d>1.5 and path(x,z)<.94:w*=.22
    h=w*u(.38,1.02);r=w*u(.6,1.4)
    y=height(x,z)-.17*h
    if y< -2:continue
    rock[i%7].append((x,y,z,u(0,6.28),w,h,r))
    if w>.56 and y>-.18:coll.append([x,z,w*.85])
    if w>.12:shadow(x-w*.22,z+w*.33,w*1.16,w*1.23,73)
for ins in rock:
    m=Shape()
    v=np.random.randn(29,3);v=v/np.linalg.norm(v,axis=1)[:,None]
    v=np.sign(v)*abs(v)**.78*np.random.uniform(.86,1.11,v.shape)
    for f in ConvexHull(v).simplices:
        j=len(m.p)
        for p in v[f]:m.pt(p,[0,0],(*(.5+p/2.3),1))
        m.i.extend([j,j+1,j+2])
    m.submit(2,ins)
areas=np.random.randn(42,2)
for j in range(7):
    ins=[];m=Shape()
    for k in range(3):
        a=pi*k/3.
        m.card((0,-.15,0),(u(-.19,.19),u(.9,1.1),u(-.15,.15)),(cos(a)*.76,0,sin(a)*.76),(u(.72,1),1,u(.2,.9),1))
    for i in range(5900):
        x,z=u(-28,28),u(-28,28);d=rad(x,z)
        y=height(x,z)
        if d>12 or y<-.27 or path(x,z)<u(.34,.89):continue
        q=sin(x*1.37+z*.77)+sin(z*1.54)+.6*cos(x*2.84-z*2.12)
        h=u(.10,.39)*(1+.27*q)
        if j==6 and (q<.98 or y<.21):continue
        if y<.2:
            if q<.8:continue
            h=u(.53,1.06)
        w=u(.52,1)*max(h,.28)
        ins.append((x,y-.02,z,u(0,6.28),w,h,w))
    m.submit(7 if j==6 else 6,ins)
ints(-1,len(coll));put(coll)
out.close()
av=np.asarray(shade).astype(float)
av=gaussian_filter(av,2.1)[::2,::2]
Image.fromarray(np.clip(np.stack([depth*255,trail*255,av],2),0,255).astype('uint8')).save('src/shore.png')
for x,z in [(0,14),(0,13),(0,12),(0,15),(0,16),(0,17),(-9,16),(5,-14)]:
    print('position',x,z,height(x,z),rad(x,z),path(x,z))
