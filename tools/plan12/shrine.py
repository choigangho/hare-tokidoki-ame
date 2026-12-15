"""윗마당. 두 번째 문의 한가운데를 원점으로 오른쪽 x, 안쪽 d, 해발 h."""
import numpy as np
from entries import solids
from shapely.geometry import Polygon

GATE = np.array([290.0306,222.741])
RIGHT = np.array([.9256,.3785])
RIGHT /= np.linalg.norm(RIGHT)
IN = np.array([-RIGHT[1],RIGHT[0]])
STEPS = [(-.84,-.27,25.65),(-.27,.30,25.79),(.30,1.65,25.93)]
LANTERNS = [(s*x,d) for s in (-1,1) for x,d in [(2.38,-2.4),(2.75,3.0)]]


def point(x,d):
    return GATE+x*RIGHT+d*IN


def court():
    return Polygon([point(x,d) for x,d in [(-10,1.4),(10,1.4),(10,5.08),(-10,5.08)]])


# 양개문·미닫이 중심에서 바깥쪽으로 잰 폭, 각 단의 끝과 높이
PORCHES = {
    'B2085': (4,2.74,[(.67,26.27),(1.02,26.10),(1.37,25.93),(1.72,25.76),(2.07,25.59),(2.42,25.42)]),
    'B2088': (6,3.84,[(.63,25.73),(.98,25.58),(1.33,25.43)]),
}
RACK = (-5.75,3.83)


def paving(z,blocked,x0,y0,scale,world):
    # 12.5 cm 격자에서 문 기둥과 석등은 피하고 계단만 옹벽을 가로지른다.
    row,col = int((212-y0)*scale),int((275-x0)*scale)
    slab = z[row:row+24*scale,col:col+29*scale]
    mask = blocked[row:row+slab.shape[0],col:col+slab.shape[1]]
    y,x = np.indices(slab.shape)
    a,b = (x+col)/scale+x0-GATE[0],(y+row)/scale+y0-GATE[1]
    u,d = a*RIGHT[0]+b*RIGHT[1],a*IN[0]+b*IN[1]
    for start,end,top in STEPS:
        on = (abs(u)<1.16)&(d>=start)&(d<end)
        slab[on] = top
        mask[on] = False
    slab[(abs(u)<1.16)&(d>=1.65)&(d<3.63)] = 25.93
    for px,pd in LANTERNS:
        mask[(abs(u-px)<.48)&(abs(d-pd)<.48)] = True
    mask[(abs(u)<2.05)&(d>=3.63)&(d<5.2)] = True
    mask[(abs(u-RACK[0])<1.53)&(abs(d-RACK[1])<.39)] = True
    for house in world['houses']:
        if house['id'] not in PORCHES:
            continue
        j,width,steps = PORCHES[house['id']]
        a,b = np.array(house['poly'][j:j+2])
        mid = (a+b)/2
        dx,dy = (a-b)/np.linalg.norm(a-b)
        r,c = np.rint((mid[::-1]-[y0,x0])*scale).astype(int)-4*scale
        area = z[r:r+8*scale,c:c+8*scale]
        walls = blocked[r:r+8*scale,c:c+8*scale]
        yy,xx = np.indices(area.shape)
        xx,yy = (xx+c)/scale+x0-mid[0],(yy+r)/scale+y0-mid[1]
        along = xx*dx+yy*dy
        out = xx*dy-yy*dx
        start = .38
        for end,h in steps:
            tread = (out>=start)&(out<end)&(abs(along)<width/2)
            area[tread] = h
            walls[tread] = False
            start = end
        walls[(abs(abs(along)-width/2)<.13)&(out>0)&(out<start)] = True


def build(groups):
    rng = np.random.default_rng(2086)
    axes = np.array([[RIGHT[0],0,-RIGHT[1]],[0,1,0],[-IN[0],0,IN[1]]])
    origin = np.array([GATE[0],0,-GATE[1]])
    dark = (.068,.038,.025)
    wood = (.205,.102,.055)
    cedar = (.317,.176,.087)
    shadow = (.027,.022,.019)
    stone = np.array([.36,.345,.31])
    tile = (.061,.075,.088)
    straw = (.54,.362,.155)
    paper = (.81,.764,.642)
    parts = []
    key = np.floor(origin[[0,2]]/48).astype(int)

    def turned(x,d,profile,color,count=12):
        # 석등 지붕, 기둥 받침, 방울의 높이별 반지름
        a = (np.arange(count)+.5)*2*np.pi/count
        circle = np.column_stack([np.cos(a),np.zeros(count),-np.sin(a)])
        rings = np.array([circle*r+[x,h,-d] for h,r in profile])
        q = np.stack([rings[:-1],np.roll(rings[:-1],-1,axis=1),
                      np.roll(rings[1:],-1,axis=1),rings[1:]],axis=2).reshape(-1,4,3)@axes
        n = np.cross(q[:,1]-q[:,0],q[:,3]-q[:,0])
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        p = q.reshape(-1,3)+origin
        v = np.column_stack([p,n.repeat(4,axis=0),p[:,[0,2]]+p[:,1,None]*[0,1],np.tile(color,(len(p),1))])
        idx = np.arange(0,len(p),4)[:,None]+[0,1,2,0,2,3]
        groups[(*key,'Shrine')].append((v.astype('f'),idx.ravel()))

    def box(x,d,h,w,l,t,color,angle=0.):
        c,s = np.cos(angle),np.sin(angle)
        parts.append(([x,h,-d],[w,t,l],color,[[c,s,0],[-s,c,0],[0,0,1]]))

    # 3단 돌계단과 세 줄의 화강석 판
    for a,b,h in STEPS:
        box(0,(a+b)/2,h-.27,2.6,b-a,.54,stone)
    for i in range(4):
        for j in (-1,0,1):
            box(.8*j,1.9+.5*i,25.89,.79,.489,.08,stone*rng.uniform(.86,1.12))
    for i in range(4):
        box(0,3.87+.35*i,25.9+.0875*(i+1),3.8,.36,.175*(i+1),stone*(.84+.045*i))

    # 拝殿 전면 다섯 칸과 처마 아래 공포
    for i in range(-2,3):
        x = i*3
        box(x,5.44,28.48,3,.15,3.79,shadow)
        for j in (-1,1):
            mid = x+j*.688
            box(mid,5.325,27.92,1.349,.085,2.59,dark)
            box(mid,5.276,28.28,1.23,.025,1.62,(.113,.096,.068) if i==0 else (.235,.193,.133))
            for k in range(-5,6):
                box(mid+k*.106,5.246,28.28,.033,.05,1.67,wood)
            for k in range(5):
                box(mid,5.215,27.47+k*.407,1.277,.056,.051,cedar)
            for k in range(7):
                box(mid+(k-3)*.172,5.263,27.08,.164,.05,.64,np.array(wood)*rng.uniform(.76,1.13))
        for k in range(-7,8):
            box(x+.179*k,5.25,29.68,.069,.1,.53,wood)
    for i in range(6):
        x = i*3-7.5
        box(x,5.274,28.6,.276,.36,4,wood)
        box(x,5.26,26.71,.31,.4,.22,tile)
        for j in range(3):
            box(x,5.13-j*.12,30.045+j*.17,.46+j*.32,.59+j*.22,.14,cedar if j==1 else dark)
    for h,t in [(26.64,.12),(29.27,.22),(29.99,.17),(30.49,.2)]:
        box(0,5.14,h,15.42,.33,t,wood)
    for i in range(-26,27):
        box(i*.314,4.825,30.655,.115,1.04,.132,cedar)
    box(0,4.45,30.75,17.12,.21,.25,dark)
    box(0,4.42,30.875,17.23,.27,.074,tile)
    box(0,10,34.06,11.34,.41,.24,tile)
    for s in (-1,1):
        box(s*7.52,10,28.65,.19,9,3.96,(.133,.076,.045))
        for j in range(5):
            box(s*7.62,5.55+2.22*j,28.65,.25,.26,4.06,dark)
        box(s*8.48,10,30.73,.2,11.13,.2,dark)
        for h in (26.73,29.34,30.47):
            box(s*7.63,10,h,.18,9,.16,wood)
    # 중앙의 새끼줄, 접은 종이와 방울 끈
    for i in range(-20,21):
        x = i*.074
        box(x,4.86,29.05+.16*x*x,.09,.138,.118,straw if i%2 else cedar,np.arctan(.32*x))
    for x in (-1.13,-.55,.55,1.13):
        for j in range(4):
            box(x+.036*(j%2),4.846,28.94+.16*x*x-j*.091,.11,.02,.135,paper,(-1)**j*.38)
    box(0,4.81,29.66,.048,.048,1.48,shadow)
    turned(0,4.79,[(28.69,.035),(28.74,.119),(28.79,.148),(28.92,.108),(28.99,.033)],(.39,.236,.067))
    for i in range(21):
        turned(0,4.795,[(28.63-i*.08,.036),(28.67-i*.08,.043),(28.71-i*.08,.036)],paper if i%3 else (.44,.073,.038),8)
    turned(0,4.8,[(26.76,.095),(27.04,.053),(27.1,.069),(27.14,.035)],straw)
    # 문 기둥 받침과 먹빛 지붕, 청동 장식
    for s in (-1,1):
        box(1.8*s,0,25.59,.62,.62,.37,stone)
        turned(1.8*s,0,[(25.75,.255),(25.82,.255),(25.84,.223),(26.12,.223),(26.14,.211)],tile,20)
        box(1.8*s,0,28.98,.57,.56,.13,dark)
    box(0,0,29.52,5.67,.57,.136,tile)
    box(0,0,28.944,.44,.448,.71,dark)
    box(0,-.234,28.944,.352,.04,.606,(.225,.16,.063))
    box(0,-.257,28.944,.292,.025,.55,tile)
    for x,d in LANTERNS:
        base = 25.9 if d>0 else 25.39
        for w,h,t in [(.79,-.12,.5),(.61,.19,.15),(.42,.35,.18),
                      (.51,1.14,.15),(.72,1.25,.1),(.82,1.79,.104)]:
            box(x,d,base+h,w,w,t,stone*rng.uniform(.69,1.04))
        turned(x,d,[(base+h,r) for h,r in [(.41,.2),(.51,.153),(.98,.146),(1.11,.213)]],stone*.76,8)
        turned(x,d,[(base+h,r) for h,r in [(1.84,.578),(1.92,.352),(2.05,.171),(2.08,.171)]],stone*.77,4)
        turned(x,d,[(base+h,r) for h,r in [(2.07,.098),(2.14,.078),(2.21,.116),(2.34,.007)]],stone,8)
        box(x,d,base+1.52,.405,.405,.45,(.486,.399,.251))
        for a in (-.215,.215):
            for b in (-.215,.215):
                box(x+a,d+b,base+1.52,.078,.078,.45,stone*.8)

    # 왼편 기둥 사이로 보이는 소원패 걸이. 줄이 감긴 자리와 나무패의 기울기를 달리한다.
    x,d = RACK
    for sign in (-1,1):
        box(x+sign*1.32,d,25.93,.32,.39,.26,stone)
        box(x+sign*1.32,d,26.89,.128,.128,1.93,wood)
        box(x,d+sign*.185,27.91,3.18,.42,.077,tile)
        box(x,d+sign*.364,27.852,3.12,.05,.082,dark)
    box(x,d,27.98,3.24,.097,.081,tile)
    for row in range(4):
        h = 27.60-.334*row
        box(x,d,h,2.67,.094,.078,wood)
        for k in range(12):
            if rng.random()<.24:
                continue
            u = x+(k-5.5)*.207+rng.uniform(-.014,.014)
            tilt = rng.uniform(-.16,.16)
            z = d-.102-rng.uniform(0,.036)
            tint = np.array([.596,.34,.138])*rng.uniform(.7,1.21)
            box(u,z,h-.17,.173,.021,.118,tint,tilt)
            for sign in (-1,1):
                box(u+sign*.045,z,h-.113,.097,.023,.034,tint,tilt-sign*.34)
                box(u+sign*.012,z,h-.048,.009,.01,.114,(.48,.046,.019),sign*.25)
            box(u,z+.042,h,.014,.104,.014,tile)
            if rng.random()<.6:
                box(u,z-.012,h-.16,.042,.004,.039,(.51,.103,.05),tilt)
    solids(groups,origin,axes,parts)


def roofs(source):
    # 원본은 외쪽·안쪽이 섞인 한 겹이다. 법선과 정점 순서를 함께 맞춘다.
    for kind,rgb,p,n,uv,t in source:
        if kind not in ('S_kawara','S_copper'):
            yield kind,rgb,p,n,uv,t
            continue
        q = p[t].copy()
        down = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])[:,1]<0
        q[down] = q[down,::-1]
        up = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        up /= np.linalg.norm(up,axis=1,keepdims=True)
        rows = np.arange(q.size//3).reshape(-1,3)
        normals = up.repeat(3,axis=0)
        base = q.reshape(-1,3)
        tex = np.zeros((len(base),2),'f')
        yield kind,rgb,base+np.array([0,.12,0],'f'),normals,tex,rows
        yield 'S_wood',[.28,.185,.122],base,-normals,tex,rows[:,::-1]


def wings(groups,path,source):
    import json
    from collections import defaultdict
    from shapely.geometry import Polygon
    world = json.loads(path.with_name('world_v11.json').read_text())
    timber = (.163,.078,.039)
    dark = (.066,.036,.024)
    tile = (.058,.067,.082)
    up = np.array([0.,1.,0.])
    parts = []
    # 꼭짓점을 공유하는 두 지붕판의 경계에서만 내림마루를 뽑는다.
    for kind,_,p,n,_,t in source:
        if kind not in ('S_kawara','S_copper'):
            continue
        sides = defaultdict(list)
        for row in t:
            for i in range(3):
                edge = tuple(sorted((tuple(p[row[i]]),tuple(p[row[i-1]]))))
                sides[edge].append(n[row[0]])
        for (a,b),normals in sides.items():
            if len(normals)>1 and abs(normals[0]@normals[1])>.999:
                continue
            a,b = np.asarray(a),np.asarray(b)
            length = np.linalg.norm(b-a)
            along = (b-a)/length
            front = np.cross(along,up)
            front /= np.linalg.norm(front)
            turn = np.array([along,np.cross(front,along),front])
            c = (a+b)*.5
            if len(normals)==1:
                parts.append((c+.012*up,[length+.06,.21,.122],dark,turn))
                parts.append((c+.112*up,[length+.08,.07,.164],tile,turn))
            else:
                parts.append((c+.147*up,[length+.16,.155,.226],tile,turn))
                parts.append((c+.227*up,[length+.21,.076,.139],(.091,.101,.118),turn))
    center = np.array([282.,0.,-218.])
    solids(groups,center,np.eye(3),[(c-center,size,color,r) for c,size,color,r in parts])

    for house in world['houses']:
        if house['id'] not in ('B2085','B2088'):
            continue
        store = house['id']=='B2088'
        ring = Polygon(house['poly']).exterior
        poly = np.asarray(ring.coords)
        if ring.is_ccw:
            poly = poly[::-1]
        floor = 25.75 if store else 26.3
        top = 28.75 if store else 29.5
        for j,(a,b) in enumerate(zip(poly,poly[1:])):
            length = np.linalg.norm(a-b)
            dx,dy = (a-b)/length
            axes = np.array([[dx,0,-dy],up,[dy,0,dx]])
            x,y = (a+b)*.5
            origin = np.array([x,0,-y])
            parts = []

            def box(u,h,z,w,t,l,col):
                parts.append(([u,h,z],[w,t,l],col,np.eye(3)))

            box(0,top-.147,.064,length+.08,.21,.165,dark)
            box(0,floor+.04,.054,length,.12,.112,timber)
            for sign in (-1,1):
                box(sign*(length/2-.065),(floor+top)/2,.064,.13,top-floor,.141,dark)
            if store:
                rng = np.random.default_rng(20880+j)
                count = int(np.ceil(length/.173))
                for k in range(count):
                    u = ((k+.5)/count-.5)*length
                    box(u,floor+1.48,.025,length/count-.008,2.9,.064,
                        np.array(timber)*rng.uniform(.66,1.01))
                for h in [floor+.28,top-.59]:
                    box(0,h,.076,length,.089,.06,dark)
                if j in (5,7):
                    for u in np.linspace(-length/2,length/2,5)[1:-1]:
                        box(u,floor+1.5,.098,.117,3,.112,dark)
                    for u in (-length*.24,length*.24):
                        box(u,27.7,.086,1.36,.73,.054,(.028,.024,.022))
                        for i in range(9):
                            box(u,27.42+.07*i,.136,1.28,.038,.056,timber)
                        for sign in (-1,1):
                            box(u+.67*sign,27.7,.145,.068,.78,.074,dark)
                            box(u,27.7+.36*sign,.145,1.4,.076,.085,dark)
                if j==6:
                    # 흙길에서 보이는 창고의 커다란 양개문
                    box(0,27.07,.109,3.69,2.7,.15,dark)
                    for sign in (-1,1):
                        for i in range(10):
                            box(sign*(.106+.166*i),27.04,.182,.158,2.53,.04,
                                np.array([.268,.14,.067])*rng.uniform(.76,1.12))
                        for h in (26.01,27.05,28.11):
                            box(sign*.86,h,.217,1.69,.107,.052,timber)
                            box(sign*1.435,h,.25,.55,.072,.031,tile)
                        box(sign*.186,27.01,.241,.091,.245,.045,tile)
                        box(sign*1.82,27.08,.185,.153,2.78,.141,dark)
                    box(0,28.49,.18,4.04,.168,.29,timber)
                    box(0,28.69,.32,4.29,.134,.73,tile)
            else:
                # 아래 판벽과 물끊기, 기존 창틀 위쪽을 감싸는 띠
                for k in range(5):
                    box(0,floor+.17+k*.15,.038,length,.139,.056,timber)
                box(0,27.095,.075,length,.065,.133,dark)
                box(0,28.59,.061,length,.13,.127,timber)
                if j==4:
                    # 두 창 사이의 미닫이와 세로살
                    box(0,27.42,.093,2.41,2.25,.137,dark)
                    for sign in (-1,1):
                        u = .558*sign
                        box(u,27.48,.173,1.05,1.88,.051,(.31,.274,.20))
                        for i in range(-5,6):
                            box(u+.09*i,27.48,.207,.029,1.9,.047,timber)
                        for h in [26.64,27.45,28.31]:
                            box(u,h,.234,1.055,.066,.039,dark)
                    box(0,28.671,.318,3.12,.112,.77,tile)
            door,width,steps = PORCHES[house['id']]
            if j==door:
                start = 0.
                for end,h in steps:
                    depth = end-start
                    box(0,(h+25)/2,(start+end)/2,width,h-25,depth,(.318,.298,.249))
                    box(0,h-.054,end+.008,width+.014,.092,.033,(.39,.368,.327))
                    for k in range(3):
                        box(0,h+.001,end-.041-.019*k,width-.12,.003,.006,(.109,.104,.095))
                    start = end
                if not store:
                    # 첫 단과 마지막 단 코를 잇는 경사에 맞춰 양쪽에 손잡이를 단다.
                    d0,h0 = steps[0]
                    d1,h1 = steps[-1]
                    span = np.hypot(d1-d0,h1-h0)
                    c,s = (d1-d0)/span,(h1-h0)/span
                    turn = np.array([[1,0,0],[0,c,-s],[0,s,c]])
                    for side in (-1,1):
                        u = side*(width/2-.091)
                        for d,h in (steps[0],steps[2],steps[-1]):
                            box(u,h+.438,d-.083,.052,.918,.052,tile)
                            box(u,h+.019,d-.083,.118,.044,.113,dark)
                        for offset,thick,col in [(.47,.033,tile),(.87,.067,timber)]:
                            parts.append(([u,(h0+h1)/2+offset,(d0+d1)/2-.083],
                                          [thick,thick,span+.17],col,turn))
            solids(groups,origin,axes,parts)


def garden(path):
    import json
    plants = json.loads(path.read_text())
    rng = np.random.default_rng(2086)

    def plant(kind,u,d,size):
        x,y = point(u,d)
        plants.append([kind,round(x,3),25.88,round(-y,3),round(size,3),round(rng.uniform(-3,3),3)])

    plant('kusu',11.55,28.33,1.08)
    plant('kusu',15.6,29.7,.58)
    plant('kaki',16.1,18.1,.62)
    plant('kaki',7.46,26.7,.86)
    for a,b,n in [((6.35,18),(6.52,28),14),((7,28.1),(9.6,28.1),5),
                  ((9.95,29.85),(18.9,30.15),16),((18.4,29.5),(18.7,23.2),10),
                  ((18.6,18.65),(8.1,17.95),14)]:
        for i,(u,d) in enumerate(np.linspace(a,b,n)):
            size = rng.uniform(.64,1.18) if d>27.8 and u<17 else rng.uniform(.29,.56)
            plant('ajisai' if i%4==1 else 'shrub',u+rng.uniform(-.28,.28),d,size)
            for _ in range(4):
                x,y = rng.uniform(-.83,.83,2)
                plant('fern' if i%3 else 'sedge',u+x,d+y,rng.uniform(.75,1.32))
    path.write_text(json.dumps(plants,separators=(',',':')))


def rear(z,blocked,x0,y0,scale):
    # 동쪽 골목에서만 진입한다. 본전 울타리, 석등과 나무 둘레는 비운다.
    row,col = int((237-y0)*scale),int((282-x0)*scale)
    slab = z[row:row+26*scale,col:col+25*scale]
    mask = blocked[row:row+slab.shape[0],col:col+slab.shape[1]]
    y,x = np.indices(slab.shape)
    a,b = (x+col)/scale+x0-GATE[0],(y+row)/scale+y0-GATE[1]
    u,d = a*RIGHT[0]+b*RIGHT[1],a*IN[0]+b*IN[1]
    inside = (u>7.2)&(u<18.02)&(d>19.25)&(d<27.25)
    inside &= (u-7.46)**2+(d-26.7)**2>1.45**2
    inside &= (u-11.55)**2+(d-28.33)**2>1.7**2
    for px,pd in [(8,22.4),(15.8,26.7)]:
        inside &= (abs(u-px)>.56)|(abs(d-pd)>.56)
    entry = (u>17.5)&(u<21.34)&(abs(d-20.75)<1.05)
    mask[inside|entry] = False
    slab[inside|entry] = 25.9
    slab[(inside|entry)&(u>=8.17)&(u<19.72)&(abs(d-20.75)<.66)] = 25.94
    slab[inside&(abs(u-13.53)<.53)&(d>=21.41)&(d<26.31)] = 25.94
    slab[entry&(u>19.72)] = 25.98
    mask[(u>19.4)&(u<20.22)&~entry&(d>17)&(d<31)] = True
