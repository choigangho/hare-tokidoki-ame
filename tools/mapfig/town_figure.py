import numpy as np, math, random, sys
W,H=680,640
rng=random.Random(7)
block=np.zeros((H,W),bool)   # roads/water/reserved
bld=np.zeros((H,W),bool)     # buildings
YY,XX=np.mgrid[0:H,0:W]
def bez(p0,p1,p2,p3,n=40):
    return [((1-t)**3*p0[0]+3*(1-t)**2*t*p1[0]+3*(1-t)*t*t*p2[0]+t**3*p3[0],(1-t)**3*p0[1]+3*(1-t)**2*t*p1[1]+3*(1-t)*t*t*p2[1]+t**3*p3[1]) for t in np.linspace(0,1,n)]
def chain(start,segs):
    pts=[start]; cur=start
    for s in segs:
        if len(s)==1: pts.append(s[0]); cur=s[0]
        else:
            b=bez(cur,s[0],s[1],s[2]); pts+=b[1:]; cur=s[2]
    return pts
def resample(pts,step=1.0):
    out=[pts[0]]; acc=0
    for a,b in zip(pts,pts[1:]):
        L=math.dist(a,b)
        if L==0: continue
        k=1
        while acc+L>=step*k-1e-9 and False: pass
        n=max(1,int(L/step))
        for i in range(1,n+1):
            t=i/n; out.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
    return out
def stamp_line(mask,pts,w):
    r=w/2
    for a,b in zip(pts,pts[1:]):
        x0=int(max(0,min(a[0],b[0])-r-1)); x1=int(min(W,max(a[0],b[0])+r+2))
        y0=int(max(0,min(a[1],b[1])-r-1)); y1=int(min(H,max(a[1],b[1])+r+2))
        if x1<=x0 or y1<=y0: continue
        X=XX[y0:y1,x0:x1]+0.5; Y=YY[y0:y1,x0:x1]+0.5
        ax,ay=a; bx,by=b; dx,dy=bx-ax,by-ay; L2=dx*dx+dy*dy or 1e-9
        t=np.clip(((X-ax)*dx+(Y-ay)*dy)/L2,0,1)
        d=np.hypot(X-(ax+t*dx),Y-(ay+t*dy))
        mask[y0:y1,x0:x1]|=d<=r
def poly_mask(poly):
    xs=[p[0] for p in poly]; ys=[p[1] for p in poly]
    x0=int(max(0,min(xs))); x1=int(min(W,max(xs)+1)); y0=int(max(0,min(ys))); y1=int(min(H,max(ys)+1))
    if x1<=x0 or y1<=y0: return None
    X=XX[y0:y1,x0:x1]+0.5; Y=YY[y0:y1,x0:x1]+0.5
    inside=np.zeros(X.shape,bool); n=len(poly); j=n-1
    for i in range(n):
        xi,yi=poly[i]; xj,yj=poly[j]
        c=((yi>Y)!=(yj>Y)) & (X<(xj-xi)*(Y-yi)/((yj-yi) or 1e-9)+xi)
        inside^=c; j=i
    return (y0,y1,x0,x1,inside)
def fill_poly(mask,poly):
    r=poly_mask(poly)
    if r: y0,y1,x0,x1,m=r; mask[y0:y1,x0:x1]|=m
def in_poly(p,poly):
    x,y=p; c=False; j=len(poly)-1
    for i in range(len(poly)):
        xi,yi=poly[i]; xj,yj=poly[j]
        if ((yi>y)!=(yj>y)) and x<(xj-xi)*(y-yi)/((yj-yi) or 1e-9)+xi: c=not c
        j=i
    return c
def rect(c,w,d,ang):
    ca,sa=math.cos(ang),math.sin(ang)
    return [(c[0]+ca*u-sa*v,c[1]+sa*u+ca*v) for u,v in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
B=[]  # (poly, fill, opacity)
def try_place(c,w,d,ang,fill="#888780",op=0.85,margin=1.0,allow=None):
    poly=rect(c,w+2*margin,d+2*margin,ang)
    r=poly_mask(poly)
    if r is None: return False
    y0,y1,x0,x1,m=r
    if c[0]<42 or c[0]>638 or c[1]<42 or c[1]>598: return False
    if (block[y0:y1,x0:x1]&m).any() or (bld[y0:y1,x0:x1]&m).any(): return False
    if allow is not None and not all(in_poly(p,allow) for p in rect(c,w,d,ang)): return False
    fill_poly(bld,rect(c,w,d,ang)); B.append((rect(c,w,d,ang),fill,op)); return True
def force(c,w,d,ang,fill,op=0.85):
    B.append((rect(c,w,d,ang),fill,op)); fill_poly(bld,rect(c,w,d,ang))
def frontage(pts,halfw,sides=(1,-1),wr=(6,12),dr=(8,14),setback=(0.5,2),gap=(0.5,3),jit=3,allow=None,prob=1.0,fill="#888780"):
    P=resample(pts,1.0); n=len(P)
    for side in sides:
        i=rng.randint(0,4)
        while i<n-2:
            w=rng.uniform(*wr); d=rng.uniform(*dr)
            j=min(n-2,i+int(w/2)); a=P[j]; b=P[min(n-1,j+1)]
            tx,ty=b[0]-a[0],b[1]-a[1]; L=math.hypot(tx,ty) or 1; tx/=L; ty/=L
            nx,ny=-ty*side,tx*side
            off=halfw+rng.uniform(*setback)+d/2
            c=(a[0]+nx*off,a[1]+ny*off)
            ang=math.atan2(ty,tx)+math.radians(rng.uniform(-jit,jit))
            if rng.random()<prob and try_place(c,w,d,ang,fill=fill,allow=allow): i+=int(w+rng.uniform(*gap))
            else: i+=2
# ---------------- geometry
river=chain((40,140),[((150,150),(250,215),(380,212)),((500,208),(560,230),(585,300)),((610,380),(580,460),(640,540))])
hotaru=chain((90,152),[((112,260),(92,350),(150,420)),((210,470),(290,462),(322,440)),[(350,392)],[(380,300)],[(404,214)]])
rail=chain((40,330),[((200,280),(450,270),(600,322)),[(650,342)]])
kendo=[(40,455),(640,330)]
kyu=chain((40,440),[((150,470),(250,430),(320,440)),((420,455),(500,425),(640,452))])
axis=[(470,80),(445,180),(420,212),(385,288),(345,396),(320,440),(305,486),(292,518)]
scarp=chain((40,492),[((200,514),(300,478),(400,496)),((500,512),(560,480),(640,488))])
def offset(pts,o):
    out=[]
    for i,p in enumerate(pts):
        a=pts[max(0,i-1)]; b=pts[min(len(pts)-1,i+1)]
        tx,ty=b[0]-a[0],b[1]-a[1]; L=math.hypot(tx,ty) or 1
        out.append((p[0]-ty/L*o,p[1]+tx/L*o))
    return out
bankS=offset(river,-15)   # south bank road (right of travel is south for west->east)
bankN=offset(river,15)
lanes=[]
# reserve
stamp_line(block,river,22); stamp_line(block,hotaru,4); stamp_line(block,kendo,9)
stamp_line(block,kyu,5); stamp_line(block,axis[2:6],7); stamp_line(block,scarp,8)
stamp_line(block,[p for p in bankS if p[0]<560],3)
# rail: reserve but leave under-viaduct strip for explicit shops
stamp_line(block,rail,9)
# label reserves
LAB=[]
def label(x,y,s,cls="ts",anchor="middle",w=None):
    w=w or len(s)*(12 if cls=="ts" else 14)
    x0=x-w/2 if anchor=="middle" else (x if anchor=="start" else x-w)
    fill_poly(block,[(x0-2,y-9),(x0+w+2,y-9),(x0+w+2,y+9),(x0-2,y+9)])
    LAB.append(f'<text class="{cls}" x="{x:.0f}" y="{y:.0f}" text-anchor="{anchor}" dominant-baseline="central">{s}</text>')
# zones
FIELDS=[(40,150),(96,150),(104,300),(122,400),(150,432),(40,445)]
TERR=[(40,500),(640,494),(640,600),(40,600)]
EASTLOW=[(596,300),(640,320),(640,520),(606,470),(598,400)]
# fields: paddy grid
FG=[]
for gx in range(44,150,13):
    for gy in range(156,446,11):
        c=(gx+6+ (gy-156)*0.06,gy+5)
        if in_poly(c,FIELDS) and not block[int(c[1]),int(c[0])]:
            FG.append(rect(c,11,9,math.radians(4)))
for gx in range(600,640,12):
    for gy in range(330,470,11):
        c=(gx+5,gy+5)
        if in_poly(c,EASTLOW) and not block[int(c[1]),int(c[0])]: FG.append(rect(c,10,9,math.radians(-6)))
for poly in [FIELDS,EASTLOW]: fill_poly(block,poly)
# ---------- special overlaps (forced)
SPECIAL=[]
# 1 bridge with shops across river along axis (420,212)
ax_d=(420-445,212-180); L=math.hypot(*ax_d); ang_ax=math.atan2(ax_d[1],ax_d[0])
bridge=[(428,196),(414,226)]
SPECIAL.append(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in rect((421,211),34,8,math.atan2(30,-14)))}" fill="#B4B2A9"/>')
for t in (-11,-3,5,13):
    cx,cy=421+t*(-14/33),211+t*(30/33)
    for s in (-1,1):
        nx,ny=30/33*s,14/33*s
        force((cx+nx*7,cy+ny*7),7,6,math.atan2(30,-14),"#D85A30",0.75)
# 2 under-viaduct shops along rail x 250..520
Pr=resample(rail,1.0)
for i in range(0,len(Pr)-8,9):
    a=Pr[i]
    if 250<a[0]<520 and not (372<a[0]<414):
        b=Pr[i+1]; ang=math.atan2(b[1]-a[1],b[0]-a[0])
        B.append((rect((a[0],a[1]),7,6,ang),"#D85A30",0.6))
# 4 houses on stilts over river south edge in kawaramachi
Pv=resample(river,1.0)
for i in range(150,370,14):
    a=Pv[i]; b=Pv[i+1]; ang=math.atan2(b[1]-a[1],b[0]-a[0])
    if 150<a[0]<380 and rng.random()<0.8:
        nx,ny=-(b[1]-a[1]),(b[0]-a[0]); L=math.hypot(nx,ny); nx/=L; ny/=L
        force((a[0]+nx*9.5,a[1]+ny*9.5),rng.uniform(7,10),9,ang+math.radians(rng.uniform(-6,6)),"#888780",0.9)
# station on viaduct
SPECIAL.append(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in rect((392,281),44,11,math.radians(-2)))}" fill="#444441"/>')
# 6 school wing straddling the old road
force((470,444),70,22,math.radians(-3),"#7F77DD",0.55)
# school complex on terrace (tilted wings, courtyards)
for c,w,d,a,f,o in [((300,532),120,16,-6,"#7F77DD",0.8),((256,556),16,40,-6,"#7F77DD",0.8),((338,566),90,14,4,"#7F77DD",0.8),((404,546),18,44,4,"#7F77DD",0.8),((450,500),36,26,-3,"#7F77DD",0.7),((372,520),40,10,-6,"#7F77DD",0.6)]:
    force(c,w,d,math.radians(a),f,o)
SPECIAL.append(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in rect((520,566),110,52,math.radians(3)))}" fill="none" stroke="#534AB7" stroke-width="0.8" stroke-dasharray="4 3"/>')
fill_poly(block,rect((520,566),112,54,math.radians(3)))
SPECIAL.append('<path d="M478,588 L478,538 A50,50 0 0 1 528,588 Z" fill="#639922" fill-opacity="0.3" stroke="#3B6D11" stroke-width="0.6"/><circle cx="486" cy="580" r="10" fill="#BA7517" fill-opacity="0.35"/><rect x="478" y="574" width="14" height="14" fill="none" stroke="#fff" stroke-width="0.8"/><path d="M472,592 L472,582 M472,592 L482,592" stroke="#5F5E5A" stroke-width="1.4"/>')
label(552,566,"야구장","ts",w=40)
fill_poly(block,[(220,506),(470,500),(470,590),(220,590)])
# 7 temple + cemetery on scarp along axis
force((268,494),22,14,math.radians(-8),"#BA7517",0.7)
for gx in range(0,5):
    for gy in range(0,3):
        B.append((rect((316+gx*5,500+gy*5),2.5,2.5,0),"#888780",0.7))
# 8 danchi slabs with ground-floor market
for k in range(3):
    force((96+k*6,520+k*22),70,10,math.radians(-10),"#888780",0.9)
    B.append((rect((96+k*6,520+k*22+6),70,3,math.radians(-10)),"#D85A30",0.8))
# shrine
force((470,74),26,16,math.radians(8),"#BA7517",0.8)
for k in range(3):
    t=0.25+k*0.3; x=470+(445-470)*t; y=80+(180-80)*t
    SPECIAL.append(f'<line x1="{x-6:.0f}" y1="{y:.0f}" x2="{x+6:.0f}" y2="{y:.0f}" stroke="#D85A30" stroke-width="2"/>')
# photo studio at 5-way
SPECIAL.append('<circle cx="326" cy="430" r="5" fill="#D4537E"/>')
force((332,420),10,9,ang_ax,"#D4537E",0.8)
# labels (reserve before infill)
label(150,126,"朝霧川","t"); label(484,62,"朝霧神社","th",anchor="start",w=60)
label(270,250,"河原町","ts"); label(520,402,"南町","ts"); label(290,600-6,"","ts",w=1)
label(88,226,"논","ts"); label(204,468,"旧街道","ts"); label(560,354,"県道","ts")
label(470,314,"朝霧駅","ts",anchor="start",w=40)
label(150,520+70,"아파트 단지","ts",w=60)
# ---------- streets & frontage
# arcade (axis) dense small shops, canal side
frontage(axis[2:6],4.5,wr=(5,9),dr=(10,16),setback=(0,0.6),gap=(0,1),jit=1.5,fill="#888780")
# core rotated grid
ux,uy=-100/math.hypot(100,228),228/math.hypot(100,228); vx,vy=uy,-ux
CORE=[(250,300),(470,290),(445,382),(380,440),(300,452),(250,420)]
for off in (-70,-40,40,72,104):
    pts=[(370+ux*t+vx*off,350+uy*t+vy*off) for t in np.linspace(-130,130,60)]
    seg=[p for p in pts if in_poly(p,CORE)]
    if len(seg)>4: lanes.append(seg)
for t in np.arange(-110,120,34):
    pts=[(370+ux*t+vx*o,350+uy*t+vy*o) for o in np.linspace(-120,140,60)]
    seg=[p for p in pts if in_poly(p,CORE)]
    if len(seg)>4: lanes.append(seg)
# kawaramachi winding alleys
KAWA=[(100,188),(390,222),(400,272),(250,290),(110,316)]
for k in range(9):
    x=rng.uniform(130,380); y=rng.uniform(225,280); ang=rng.choice([0,math.pi])+rng.uniform(-0.5,0.5)
    pts=[(x,y)]
    for s in range(40):
        ang+=rng.uniform(-0.35,0.35)
        if rng.random()<0.08: ang+=rng.choice([-1,1])*math.pi/2
        x+=math.cos(ang)*3; y+=math.sin(ang)*3
        if not in_poly((x,y),KAWA): break
        pts.append((x,y))
    if len(pts)>6: lanes.append(pts)
# minami lanes with cranks
for x0 in (420,470,525,570):
    sx=x0; pts=[]
    ky=np.interp(x0,[p[0] for p in kyu],[p[1] for p in kyu])
    for y in np.linspace(455-(x0-40)*125/600+5, ky-4, 12):
        pts.append((sx,y)); sx+=rng.uniform(-3,3)
        if rng.random()<0.15: sx+=rng.choice([-6,6])
    lanes.append(pts)
lanes.append(chain((400,410),[((460,400),(520,405),(596,388))]))
# terrace lanes + orchard
TL=[chain((560,494),[((566,530),(552,560),(560,598))]),chain((200,500),[((196,540),(206,570),(198,598))]),chain((470,600),[((500,590),(560,592),(640,584))])]
lanes+=TL
ORCH=[]
for gx in range(572,636,7):
    for gy in range(506,590,7):
        ORCH.append((gx+(gy%14)*0.3,gy))
# west res lanes
for y0 in (330,360,392):
    lanes.append(chain((118,y0+8),[((160,y0),(200,y0+6),(250,y0-4))]))
# north bank lane
lanes.append([p for p in bankN if p[0]<380])
# terrace top lane
lanes.append(offset(scarp,-14))
for ln in lanes: stamp_line(block,ln,2.6)
# frontage along main roads
frontage(kyu,2.5,wr=(6,10),dr=(10,18),setback=(0,1),gap=(0,2),jit=2)
frontage([kendo[0],kendo[1]],4.5,wr=(9,16),dr=(9,14),setback=(1,4),gap=(2,8),jit=2)
frontage([p for p in bankS if p[0]<560],1.5,sides=(1,),wr=(7,11),dr=(8,12),setback=(0.5,2),gap=(1,4),jit=6)
frontage(hotaru,2,wr=(6,10),dr=(8,12),setback=(0.5,2),gap=(1,4),jit=5,prob=0.8)
for ln in lanes: frontage(ln,1.3,wr=(5,10),dr=(6,11),setback=(0.3,1.5),gap=(0.5,3),jit=8)
# north bank sparse
frontage([p for p in bankN if p[0]<380],1.5,wr=(8,12),dr=(8,11),setback=(2,6),gap=(6,16),jit=8)
# infill backlots
ZONES=[(CORE,(5,9),(6,10)),(KAWA,(4,8),(4,8)),([(400,405),(600,340),(604,452),(380,452)],(6,10),(6,9)),([(110,318),(250,296),(250,420),(160,438),(120,400)],(6,10),(6,10))]
for poly,wr,dr in ZONES:
    xs=[p[0] for p in poly]; ys=[p[1] for p in poly]
    for _ in range(2500):
        c=(rng.uniform(min(xs),max(xs)),rng.uniform(min(ys),max(ys)))
        if not in_poly(c,poly): continue
        try_place(c,rng.uniform(*wr),rng.uniform(*dr),math.atan2(uy,ux)+rng.choice([0,math.pi/2])+math.radians(rng.uniform(-10,10)),allow=poly)
frontage(TL[0],1.3,wr=(7,11),dr=(7,10),setback=(1,4),gap=(3,10),jit=8)
frontage(TL[1],1.3,wr=(7,11),dr=(7,10),setback=(1,4),gap=(3,10),jit=8)
# trees: hill forest + bamboo on scarp
TREES=[]
for _ in range(500):
    c=(rng.uniform(360,640),rng.uniform(40,250))
    if in_poly(c,[(360,40),(640,40),(640,250),(600,220),(560,195),(520,185),(470,182),(420,190),(380,170)]) and not bld[int(c[1]),int(c[0])] and math.dist(c,(470,80))>22 and abs(c[0]-(470+(445-470)*(c[1]-80)/100))>6:
        TREES.append(c)
for _ in range(160):
    x=rng.uniform(40,640); c=(x,np.interp(x,[p[0] for p in scarp],[p[1] for p in scarp])+rng.uniform(-4,4))
    if not bld[int(c[1]),int(c[0])] and not (280<x<330): TREES.append(c)
for _ in range(90):
    c=(rng.uniform(470,640),rng.uniform(500,598))
    if not block[int(c[1]),int(c[0])] and not bld[int(c[1]),int(c[0])]: TREES.append(c)
# ---------- emit
o=[]
o.append('<path d="M360,40 L640,40 L640,250 C600,220 580,190 520,185 C470,182 420,190 380,170 Z" fill="#639922" fill-opacity="0.12"/>')
o.append('<path d="M40,494 C200,516 300,480 400,498 C500,514 560,482 640,490 L640,600 L40,600 Z" fill="#639922" fill-opacity="0.08"/>')
for p in FG: o.append(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in p)}" fill="#97C459" fill-opacity="0.28"/>')
def pl(pts,col,w,extra=""): o.append(f'<polyline points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in pts)}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>')
pl(river,"#378ADD",18,'stroke-opacity="0.45"')
pl(hotaru,"#378ADD",2.5,'stroke-opacity="0.9"')
for ln in lanes: pl(ln,"#B4B2A9",1.6,'stroke-opacity="0.7"')
pl(kendo,"#888780",6,'stroke-opacity="0.55"'); pl(kyu,"#BA7517",3)
pl(axis,"#D4537E",1.4,'stroke-dasharray="3 2"')
pl(scarp,"#3B6D11",0.8,'stroke-dasharray="3 3"')
for t in ORCH:
    if not bld[int(t[1]),int(t[0])] and not block[int(t[1]),int(t[0])]: o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="1.8" fill="#639922" fill-opacity="0.5"/>')
for t in TREES: o.append(f'<circle cx="{t[0]:.1f}" cy="{t[1]:.1f}" r="{rng.uniform(2,3.6):.1f}" fill="#639922" fill-opacity="0.45"/>')
for p,f,op in B: o.append(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in p)}" fill="{f}" fill-opacity="{op}"/>')
pl(rail,"#444441",4.5,'stroke-opacity="0.85"'); pl(rail,"#F1EFE8",1,'stroke-dasharray="5 5"')
o+=SPECIAL
o+=LAB
o.append('<line x1="511" y1="618" x2="636" y2="618" stroke="#888780" stroke-width="1.5"/><text class="ts" x="505" y="618" text-anchor="end" dominant-baseline="central">100 m</text>')
svg='<svg width="100%" viewBox="0 0 680 640" role="img"><title>朝霧町 도시 조직 구상</title><desc>필지 단위 건물 배치로 그린 朝霧町 지도. 강 위 집, 가게 얹은 다리, 고가 아래 가게, 상점가 속 수로, 옛길을 걸친 학교 동, 단구 위 단지와 학교</desc>'+"".join(o)+'</svg>'
open(sys.argv[1],'w').write(svg); print(len(B),len(svg))
