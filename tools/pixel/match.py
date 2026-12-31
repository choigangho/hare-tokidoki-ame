"""재질을 뺀 본편과 도트 거리를 같은 자리에 겹쳐 얼마나 맞는지 잰다.
    bash tools/pixel/bones.sh /tmp/dump ; bash tools/pixel/match.sh /tmp/dump      본편 2분 반(6 GB), 도트 16초
    python3 tools/pixel/match.py /tmp/dump /tmp/ov      1분쯤. 숫자는 화면에, 그림은 eye.png 와 map.png
사람이 설 수 있는 자리에서 사방으로 빛줄을 쏘아 맞은 본편 면마다, 방향이 비슷한 가장 가까운 도트 면까지의 거리를 적는다.
풀, 나무, 전선, 동물, 비는 뺀다. 줄지은 벽은 옆으로 3 m 밀어도 꽤 맞으므로 집은 숫자만 믿지 말고 그림과 함께 본다."""
import sys, re, json, ctypes, subprocess
from collections import Counter
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/"tools/pixel"))
from bones import street
DUMP, OUT = sys.argv[1:3]
Path(OUT).mkdir(exist_ok=True, parents=True)
subprocess.run(["g++","-O3","-march=native","-shared","-fPIC","-pthread","-o",OUT+"/match.so",str(ROOT/"tools/pixel/match.cpp")],check=True)
X0,X1,Z0,Z1=-95,75,-50,60
PLANT={"Petals.gdshader","Flower.gdshader","BrushLeaf.gdshader","Canopy.gdshader","Leaf.gdshader","Sprig.gdshader","GroveLeaf.gdshader","GroveBark.gdshader","Plumage.gdshader","CatFur.gdshader","CatSkin.gdshader","Bird.gdshader","BirdDown.gdshader","Carriage.gdshader","CarriageGlass.gdshader","Coast.gdshader","Goldfish.gdshader","Cable.gdshader"}
NO=("Cat","Bird","Kite","Glory","Grove","Flower","Wire","PowerLine","Shrub","Pine","Scrub","Ferry","Tug","Vessel","Sow","Forest","Rain","Air.gd","Contact","BankPlants","Local.gd")
def read(js,bn,move,drop):
    L=json.load(open(js));b=np.memmap(bn,np.uint8,'r');out=[];own=[];
    for i,r in enumerate(L):
        if drop(r):continue
        at,nv,ni=r[2],r[3],r[4]
        v=np.frombuffer(b[at:at+nv*12].tobytes(),'<f4').reshape(-1,3).astype(float)
        if move:v=street(v)
        if v[:,0].max()<X0 or v[:,0].min()>X1 or v[:,2].max()<Z0 or v[:,2].min()>Z1:continue
        t=v[np.frombuffer(b[at+nv*12:at+nv*12+ni*4].tobytes(),'<i4').reshape(-1,3)] if ni else v[:nv//3*3].reshape(-1,3,3)
        lo,hi=t.min(1),t.max(1);m=(hi[:,0]>X0)&(lo[:,0]<X1)&(hi[:,2]>Z0)&(lo[:,2]<Z1)
        if m.any():out.append(t[m].astype(np.float32));own.append(np.full(m.sum(),i,np.int32))
    return L,np.concatenate(out),np.concatenate(own)

def pull():
    L,t,o=read(DUMP+'/bones.json',DUMP+'/bones.bin',True,lambda r:r[5] in PLANT or any(k in r[0] or k in r[1] for k in NO))
    np.savez(OUT+'/real.npz',t=t,o=o);json.dump(L,open(OUT+'/real.json','w'));print(t.shape)
    def d2(r):
        h,n,s=r[0],r[1],r[5]
        return s in('tree.gdshader','leaf.gdshader','thread.gdshader','bubble.gdshader') or 'far' in n
    L,t,o=read(DUMP+'/pixel.json',DUMP+'/pixel.bin',False,d2)
    np.savez(OUT+'/pix.npz',t=t,o=o);json.dump(L,open(OUT+'/pix.json','w'));print(t.shape)

lib=ctypes.CDLL(OUT+'/match.so');lib.build.restype=ctypes.c_void_p
P=np.ctypeslib.ndpointer
F=P(np.float32,flags='C');I=P(np.int32,flags='C')
lib.build.argtypes=[F,ctypes.c_int];lib.shoot.argtypes=[ctypes.c_void_p,F,F,ctypes.c_int,ctypes.c_float,F,I];lib.near_.argtypes=[ctypes.c_void_p,F,F,ctypes.c_int,ctypes.c_float,ctypes.c_float,F,I]
flat=lambda a:np.ascontiguousarray(a,np.float32)
class M:
    def __init__(s,name):
        z=np.load(f'{OUT}/{name}.npz');s.t=z['t'];s.o=z['o'];s.L=json.load(open(f'{OUT}/{name}.json'));s.h=lib.build(flat(s.t),len(s.t))
        n=np.cross(s.t[:,1]-s.t[:,0],s.t[:,2]-s.t[:,0]);s.n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    def shoot(s,o,d,far=400.):
        o,d=flat(o),flat(d);r=np.empty(len(o),np.float32);i=np.empty(len(o),np.int32);lib.shoot(s.h,o,d,len(o),far,r,i);return r,i
    def near(s,p,n,far=3.,same=0.):
        p,n=flat(p),flat(n);r=np.empty(len(p),np.float32);i=np.empty(len(p),np.int32);lib.near_(s.h,p,n,len(p),far,same,r,i);return r,i
def cam(eye,at,fov,w,h):
    f=np.array(at,float)-eye;f/=np.linalg.norm(f);r=np.cross(f,[0,1,0]);r/=np.linalg.norm(r);u=np.cross(r,f);k=np.tan(np.radians(fov/2))
    x=((np.arange(w)+.5)/w*2-1)*k*w/h;y=(1-(np.arange(h)+.5)/h*2)*k;X,Y=np.meshgrid(x,y);d=f+X[...,None]*r+Y[...,None]*u;d/=np.linalg.norm(d,axis=-1,keepdims=True);d=d.reshape(-1,3);return np.tile(np.array(eye,float),(len(d),1)),d
def down(x0,x1,z0,z1,step,y):
    X,Z=np.meshgrid(np.arange(x0+step/2,x1,step),np.arange(z0+step/2,z1,step));o=np.stack([X.ravel(),np.full(X.size,float(y)),Z.ravel()],1);return o,np.tile([0.,-1.,0.],(len(o),1)),X.shape
def clay(m,d,i,back=(150,170,190)):
    out=np.tile(np.array(back,float),(len(i),1));k=i>=0;out[k]=(70+170*np.abs(m.n[i[k]]@np.array([.35,.75,.55]))/1.0)[:,None].clip(0,255);return out

pull()
a=M("real");b=M("pix")
def ground(m,x,z,y=2.6):
    o=np.stack([x,np.full(len(x),y),z],1);w,i=m.shoot(o,np.tile([0,-1.,0],(len(x),1)),12);return y-w
line=np.array(json.load(open(str(ROOT)+'/game/pixel/train_line.json')))
rail=lambda x:np.interp(x,line[:,0],line[:,2])
def grid(x0,x1,z0,z1,s):
    X,Z=np.meshgrid(np.arange(x0,x1+.01,s),np.arange(z0,z1+.01,s));return X.ravel(),Z.ravel()
def ok(x,z,y=2.6):
    ga,gb=ground(a,x,z,y),ground(b,x,z,y);k=(np.abs(ga-gb)<.8)&(ga>-3)
    r=np.linspace(0,2*np.pi,24,False)
    for m,g in((a,ga),(b,gb)):
        o=np.repeat(np.stack([x,gb+1.55,z],1),24,0);d=np.tile(np.stack([np.cos(r),0*r,np.sin(r)],1),(len(x),1));w,_=m.shoot(o,d,60);w=w.reshape(-1,24);k&=(w.min(1)>.45)&(np.median(w,1)>1.2)
    return np.stack([x,gb+1.55,z],1)[k]
x,z=grid(-29,56,-2,2,2);m_=ok(x,z)
x,z=grid(-85,56,-36,8,3);k=(z>rail(x)+3.5)&((x<-31)|(z<-13.5));o_=ok(x[k],z[k])
x,z=grid(-20,48,5,18,1);k=((x>-19)&(x<-14.5))|((x>31)&(x<45)&(z<16))|((x>24)&(x<27.5));y_=ok(x[k],z[k])
zones={'시장 안':(m_,16),'어귀와 큰길':(o_,35),'뒷골목과 마당':(y_,14)}
rng=np.random.default_rng(1)
def look(m,eyes,far,n=9000):
    d=rng.normal(size=(len(eyes)*n,3));d/=np.linalg.norm(d,axis=1,keepdims=True);o=np.repeat(eyes,n,0);w,i=m.shoot(o,d,far);k=i>=0;p=o[k]+d[k]*w[k,None];i=i[k]
    _,u=np.unique(np.floor(p/.1).astype(np.int64),axis=0,return_index=True);return p[u],i[u]
out={}
for name,(eyes,far) in zones.items():
    print(name,len(eyes))
    for tag,m in(('real',a),('pix',b)):
        n=9000 if len(eyes)<150 else 5000
        p,i=look(m,eyes,far,n);out[name+tag+'p']=p;out[name+tag+'i']=i;out[name+'eyes']=eyes
np.savez(OUT+'/pts.npz',**out)

G={"Ground.gdshader","StreetSlab.gdshader","Avenue.gdshader","WalkSlab.gdshader","WalkTar.gdshader","PlazaTile.gdshader","SurfaceMark.gdshader","RoadPatch.gdshader","CrossingRamp.gdshader","WornLetters.gdshader","Drain.gdshader","GroveFloor.gdshader"}
SKIP={"TubeHalo.gdshader","GoldfishFin.gdshader","LineMesh.gdshader","Laundry.gdshader"}
GOODS={"StreetProps.gd","HouseOdds.gd","Shop.gd","Kiriya.gd","ShopDisplay.gd","StopMark.gd","BridgeGoods.gd","PoleGear.gd","StationRoad.gd","KeiVan.gd","LaneSouth.gd","WestRoad.gd","EastStreet.gd","HighStreet.gd","Town.gd","StreetMouth.gd","EastSouth.gd","StreetEast.gd","PlazaFront.gd","Avenue.gd","EastAvenue.gd","AvenueShops.gd"}
def kind(r,ny):
    h,n,s=r[0],r[1],r[5]
    if s in SKIP:return ''
    if h in("Tracks.gd","Trackside.gd","Crossing.gd","TrackGarden.gd") and s!="WallTile.gdshader" and h!="TrackGarden.gd" or s=="TrackBed.gdshader":return '철길'
    if h=="Arcade.gd":return '집' if s=="ShopFront.gdshader" else '아케이드 지붕과 기둥'
    if s in G:return '땅과 길' if ny>.75 else '담·계단·난간'
    if s in("Masonry.gdshader","RailWall.gdshader","Blockwork.gdshader","BridgeFinish.gdshader","StairTile.gdshader","AlleyWall.gdshader","WallTile.gdshader") or h in("Bridge.gd","RailBank.gd","RailAbut.gd","RailWalk.gd","RailGarden.gd","TrackGarden.gd","SeaWalk.gd","LaneShore.gd"):return '담·계단·난간'
    if h in GOODS and s=='' :return '소품'
    if h=='Districts.gd' and s=='':return '소품'
    return '집'
KP=lambda r:(lambda k,h:'땅과 길' if h[:5]=='@land' or k in('floor','ar_pave','al_pave','al_earth','al_step') else '아케이드 지붕과 기둥' if k[:3] in('ar_','tk_') else '집')(r[1].split('|')[-1],r[0])

def tell():
    z=np.load(OUT+'/pts.npz');res={}
    for zone in('시장 안','어귀와 큰길','뒷골목과 마당'):
        p,i=z[zone+'realp'],z[zone+'reali'];n=a.n[i];names=np.array([kind(a.L[o],1) if abs(ny)>.75 else kind(a.L[o],0) for o,ny in zip(a.o[i],n[:,1])])
        d=np.empty(len(p),np.float32);j=np.empty(len(p),np.int32);g=names=='소품'
        for m,s in((g,0.),(~g,.7)):
            if m.any():d[m],j[m]=b.near(p[m],n[m],1.5,s)
        res[zone]=(p,names,d,i)
        print('==',zone,len(p))
        for k in['땅과 길','철길','집','담·계단·난간','소품','아케이드 지붕과 기둥']:
            m=names==k
            if m.sum()>50:print(f'{k:12s} {m.sum():7d}  20cm {np.mean(d[m]<.2)*100:4.0f}  50cm {np.mean(d[m]<.5)*100:4.0f}  멀리 {np.mean((d[m]>=.5)&(d[m]<1.5))*100:4.0f}  없음 {np.mean(d[m]>=1.5)*100:4.0f}  가운데값 {np.median(d[m]):.2f}')
        q,i2=z[zone+'pixp'],z[zone+'pixi'];e,_=a.near(q,b.n[i2],1.5,.5);print('도트에만',np.mean(e>=1.5)*100,'20cm',np.mean(e<.2)*100)
        np.savez(OUT+f'/res_{zone[:2]}.npz',p=p,names=names,d=d,i=i,q=q,e=e,i2=i2)
        # 어긋난 곳
        bad=(d>=.5)&(names!='아케이드 지붕과 기둥')&(names!='');cell=Counter()
        for x,zz,o,k in zip(np.floor(p[bad,0]/6)*6,np.floor(p[bad,2]/6)*6,a.o[i[bad]],names[bad]):cell[(int(x),int(zz),k,a.L[o][0])]+=1
        for c,v in cell.most_common(28):print('  ',c,v,end='')
        print()

font=lambda s:ImageFont.truetype(subprocess.run("fc-list :lang=ko file | head -1 | cut -d: -f1",shell=True,capture_output=True,text=True).stdout.strip(),s)
GR,YE,RE,BL,PU=np.array([[70,175,95],[240,200,60],[225,70,60],[60,120,230],[170,80,210]],float)
names=[kind(r,1) for r in a.L];small=np.array([k=='소품' for k in names])
skip=np.array([r[5] in SKIP for r in a.L])
def paint(o,d,s):
    w,i=a.shoot(o,d);v,j=b.shoot(o,d);ca=clay(a,d,i);cb=clay(b,d,j);col=np.tile(np.array([235,238,242.]),(len(o),1))
    k=i>=0;p=(o+d*w[:,None])[k];n=a.n[i[k]];g=small[a.o[i[k]]];q=np.empty(k.sum(),np.float32)
    for m,sm in((g,0.),(~g,.7)):
        if m.any():q[m]=b.near(p[m],n[m],1.5,sm)[0]
    c=np.where((q<.2)[:,None],GR,np.where((q<.5)[:,None],YE,np.where((q<1.5)[:,None],RE,BL)));col[k]=c*(.45+.55*ca[k][:,:1]/240)
    k=(j>=0)&((v<w-.2)|(i<0));p=(o+d*v[:,None])[k];e=a.near(p,b.n[j[k]],1.5,.5)[0];ix=np.flatnonzero(k)[e>=1.5];col[ix]=PU*(.45+.55*cb[ix][:,:1]/240)
    return[x.reshape(*s,3).clip(0,255).astype(np.uint8) for x in(ca,cb,col)]

def show():
    W,H=640,360;views=[('시장 입구',(-41,1.7,-3.5),(-20,2.9,0),64),('시장 안',(4,1.6,.6),(35,2.6,0),64),('바깥 큰길',(-66,2.,-13),(-20,3.2,-17),66)]
    big=Image.new('RGB',(W*3+40,(H+44)*3+90),'white');D=ImageDraw.Draw(big)
    for r,(t,e,at,f) in enumerate(views):
        o,d=cam(np.array(e,float),at,f,W*2,H*2)
        for c,(im,u) in enumerate(zip(paint(o,d,(H*2,W*2)),('본편','지금 도트','겹친 것'))):
            y=r*(H+44);big.paste(Image.fromarray(im).resize((W,H),Image.LANCZOS),(c*(W+20),y+40));D.text((c*(W+20)+4,y+8),f'{t} · {u}',font=font(22),fill='black')
    def key(D,y):
        x=6
        for c,t in((GR,'20cm 안'),(YE,'50cm 안'),(RE,'50cm 넘음'),(BL,'본편에만 있음'),(PU,'도트에만 있음')):
            D.rectangle([x,y,x+30,y+24],fill=tuple(int(q) for q in c));D.text((x+38,y-2),t,font=font(22),fill='black');x+=230
    key(D,(H+44)*3+30);big.save(OUT+'/eye.png')
    o,d,s=down(-92,62,-46,30,.1,45);im=Image.fromarray(paint(o,d,s)[2]);m=Image.new('RGB',(im.width,im.height+60),'white');m.paste(im);D=ImageDraw.Draw(m)
    for t,x,z,c in(('1',-78,4,'black'),('2',-3,-16,'black'),('3',37,11,'black'),('4',-18.5,14,'black'),('5',-26.5,-7.6,'black'),('가',-26.7,7,'white'),('나',26.3,5,'white'),('다',-1,0,'white')):
        q=((x+92)*10,(z+46)*10);D.ellipse([q[0]-20,q[1]-20,q[0]+20,q[1]+20],fill=c,outline='white' if c=='black' else 'black',width=3);D.text(q,t,font=font(24),fill='white' if c=='black' else 'black',anchor='mm')
    key(D,im.height+16);m.save(OUT+'/map.png');print(m.size)

tell()
show()
