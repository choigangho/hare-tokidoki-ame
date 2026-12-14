"""윗마당. 두 번째 문의 한가운데를 원점으로 오른쪽 x, 안쪽 d, 해발 h."""
import numpy as np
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


def paving(z,blocked,x0,y0,scale):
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


def build(groups):
    from entries import CORNERS, FACES, NORMALS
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

    # 독립 기둥과 얇은 부재 뒷면도 담아 마당에서 뒤돌아볼 때와 그림자에 쓴다.
    centers,size,tints,turn = map(np.asarray,zip(*parts))
    face = np.vstack([FACES,[1,0,2,3]])
    normal = np.vstack([NORMALS,[0,0,-1]])
    vertices = (centers[:,None]+(size[:,None]*CORNERS)@turn)@axes+origin
    p = vertices[:,face].reshape(-1,3)
    n = (normal@turn@axes).reshape(-1,3).repeat(4,axis=0)
    local = (p-origin)@axes.T
    uv = np.column_stack([local[:,0]+local[:,2],local[:,1]])
    top = abs(n[:,1])>.9
    uv[top] = local[top][:,[0,2]]
    v = np.column_stack([p,n,uv,tints.repeat(24,axis=0)])
    idx = np.arange(0,len(p),4)[:,None]+[0,1,2,0,2,3]
    groups[(*key,'Shrine')].append((v.astype('f'),idx.ravel()))
