"""Procedural needle clusters, deciduous leaves, sedges, stone roughness and clouds of noise."""
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
import numpy as np,random,math
from math import sin,cos,pi
from random import uniform as U
random.seed(8129)
np.random.seed(731)
def tile(n,r,c):
    a=np.random.randn(r,c)
    y,x=np.mgrid[:n,:n]
    return map_coordinates(a,(y*r/n,x*c/n),order=3,mode='grid-wrap')
def out(n,v): Image.fromarray(np.clip(v,0,255).astype('uint8')).save('src/'+n+'.png')
N=512
def octs(n,r,c,levels,p=.56):return sum(tile(n,r*2**i,c*2**i)*p**i for i in range(levels))
aa=octs(N,4,4,7,.65)
bb=octs(N,2,24,5,.62)
cc=octs(N,6,6,6,.68)
out('grain',np.dstack([129+37*aa,125+37*bb,126+36*cc]))
def setup(n):
    global im,pen
    im=Image.new('RGBA',(n,n),(0,0,0,0));pen=ImageDraw.Draw(im)
def ink(col,c):return tuple(int(min(255,v*c)) for v in col)+(255,)
def p(a,l):return (cos(a)*l,sin(a)*l)
def add(v,w):return(v[0]+w[0],v[1]+w[1])
def branch(start,length,angle,depth,power=1):
    count=[8,12,18][depth]
    col=(107,88,58) if depth>0 else (86,119,69)
    last=start
    for i in range(count):
        t=i/count; angle+=U(-.068,.068)
        pt=add(last,p(angle,length/count))
        pen.line([last,pt],ink(col,power*(.7+.35*t)),max(1,int((.5+depth**2*1.1)*(1-.74*t))))
        for d in (-1,1):
            a=angle+U(.45,1.25)*d*(1-.32*t)
            if depth:
                if i==0 or random.random()<.092:continue
                newlen=length*(.30 if depth==2 else .40)*(1-.81*t**1.45)*U(.58,1.3)
                branch(pt,newlen,a,depth-1,power*U(.73,1.14)*(.87+t*.27))
            else:
                tip=add(pt,p(a,U(4.3,11.4)))
                c=power*U(.78,1.29)*(.78+.42*t)
                pen.line([pt,tip],ink((116,152,89),c),2)
        last=pt
setup(512)
branch((252,507),482,-1.54,2,1.08)
im.save('src/fir.png')
def leaf(x,y,a,r,col):
    base=(x,y)
    def pt(u,v):return add(add(base,p(a,r*u)),p(a+pi/2,r*v))
    pen.polygon([pt(0,0),pt(.2,.26),pt(.5,.31),pt(1,0),pt(.5,-.31),pt(.15,-.23)],ink(col,.83))
    pen.polygon([pt(0,0),pt(.2,.26),pt(.5,.31),pt(1,0)],ink(col,1.1))
    pen.line([pt(0,0),pt(.85,0)],ink(col,1.4),1)
setup(512)
for k in range(13):
    x,y=U(95,420),U(90,356)
    pen.line([(257,505),(260,351),(x,y)],(97,81,50,255),3)
    z=U(.67,.96)
    for j in range(40):
        a=U(0,pi*2); l=U(12,81)
        b,c=add((x,y),p(a,l))
        pen.line([(x,y),(b,c)],(79,71,43,255),1)
        leaf(b,c,a+U(-.7,.7),U(15,37),ink((132,162,60),z*U(.64,1.32))[:3])
im.save('src/leaf.png')
setup(256)
for k in range(68):
    x=U(65,192); lean=U(-66,66)
    h=U(57,236)*(1-.5*abs(128-x)/64);w=U(1,4.3)
    col=ink((168,180,74),U(.62,1.19))
    pen.polygon([(x-w,256),(x+lean*.28-w*.7,256-h*.65),(x+lean,255-h),(x+lean*.28+w*.6,256-h*.65),(x+w,256)],col)
    if k%12==0:pen.line([(x+lean,255-h),(x+lean*1.1,238-h)],(242,201,100,255),2)
im.save('src/grass.png')
setup(256)
for k in range(14):
    x=U(32,230); y=U(20,172)
    pen.line([(128,256),(x,y)],(113,149,71,255),3)
    for d in (-1,1):leaf((x+128)/2,(y+256)/2,-pi/2+d*1.2,U(25,37),(130,177,64))
    r=U(6,13)
    for i in range(6):leaf(x,y,pi*i/3,r,(248,246,225))
    pen.ellipse((x-r*.28,y-r*.28,x+r*.28,y+r*.28),(251,189,52,255))
im.save('src/flower.png')
