"""LN030·031·116. 카메라 가게 앞 골목을 기준으로 육교에서 귤 가게까지 내려가는 돌길."""
import json

import numpy as np
from entries import solids

# B2492의 진열장 왼쪽 끝부터 오른쪽으로 x, 건너편 집 쪽으로 d.
ORIGIN = np.array([261.22, 83.70])
X = np.array([263.73, 79.67])-ORIGIN
X /= np.linalg.norm(X)
D = X[::-1]*[-1,1]
# 시작, 끝, 가게 쪽 경계, 높이. 진열장 아래 두 화분은 같은 단 위에 둔다.
BAYS = [(-.16,.23,.04,3.65),(.23,.61,.04,3.51),(.61,2.68,.04,3.39),
        (2.68,4.77,.04,3.45),(4.77,6.68,-1.48,3.45),(6.68,7.19,-1.48,3.36)]
SIDE = 3.56


def local(east,north):
    x,y = east-ORIGIN[0],north-ORIGIN[1]
    return x*X[0]+y*X[1],x*D[0]+y*D[1]


def lower(name,pos):
    if name not in ('T_ground','T_terrace','R_roji','W_ishizumi','W_kiso','W_kenchi','W_rc'):
        return pos
    x,d = local(pos[:,0],-pos[:,2])
    inside = (x>.06)&(x<7.13)&(d>np.where(x>4.77,-1.44,.04))&(d<3.84)
    # LN030의 끝에서 삼각형으로 남은 경사와 집터를 화단의 끝돌 밑으로 보낸다.
    inside |= (x>6.62)&(x<7.46)&(d>=3.55)&(d<4.94)
    if not inside.any():
        return pos
    p = pos.copy()
    p[inside,1] = np.minimum(p[inside,1],3.22)
    return p


def paving(z,mask,x0,y0,scale):
    row,col = np.indices((14*scale,14*scale))
    row += (75-y0)*scale
    col += (259-x0)*scale
    x,d = local(col/scale+x0,row/scale+y0)
    for a,b,start,h in BAYS:
        path = (x>=a)&(x<b)&(d>=start)&(d<SIDE)
        if mask is not None:
            path &= z[row,col]>0
        z[row[path],col[path]] = h
    if mask is None:
        return
    # 화단과 집터의 좁은 틈에 발이 빠지지 않도록 경계석 안쪽은 비운다.
    bed = (x>.11)&(x<6.98)&(d>SIDE-.14)&(d<4.49)
    bed |= (x>6.6)&(x<7.65)&(d>3.41)&(d<5.01)
    mask[row[bed],col[bed]] = True


def build(groups):
    parts = []
    def box(x,d,top,w,depth,h,color):
        parts.append(([x,top-h/2,-d],[w,h,depth],color,np.eye(3)))
    for a,b,start,h in BAYS:
        mid = (a+b)/2
        edge = SIDE-.29
        box(mid,(start+SIDE)/2,h-.018,b-a,SIDE-start,.58,(.125,.115,.107))
        count = max(1,round((b-a)/.68))
        w = (b-a)/count
        # 큰 돌판과 담장 쪽 덮개 수로. 폴리곤이 맞닿는 자리마다 실제 줄눈을 남긴다.
        for j in range(count):
            x = a+(j+.5)*w
            for k,(lo,hi) in enumerate([(start,1.12),(1.12,2.19),(2.19,edge)]):
                tone = .292+.013*((j*3+k+count)%4)
                box(x,(lo+hi)/2,h,w-.008,hi-lo-.009,.161,(tone,tone*.976,tone*.917))
            box(x,SIDE-.145,h-.004,w-.009,.274,.132,(.225,.233,.222))
            for sign in (-1,1):
                box(x+sign*w*.35,SIDE-.145,h-.002,.027,.084,.008,(.045,.052,.05))
        if a<.62 or a>5:
            box(a+.045,(start+edge)/2,h+.002,.046,edge-start-.06,.006,(.223,.222,.204))
    # 돌담은 집을 따라 낮아지며 끝난다. 골목 바깥으로 돌출된 옛 삼각 면을 함께 감싼다.
    for i in range(14):
        x = .31+i*.481
        depth = min(1.44,1.64-.165*x)
        box(x,SIDE+depth/2,3.692,.481,depth,.72,(.138,.106,.077))
        box(x,SIDE+.077,3.724,.472,.154,.55,(.214,.204,.184))
        box(x,SIDE+.077,3.757,.477,.173,.05,(.343,.331,.302))
        if i in (0,13):
            box(x+(-.16 if i==0 else .16),SIDE+depth/2,3.74,.14,depth,.61,(.28,.26,.224))
    # 마지막 집 모서리의 돌받침. 선홈통 옆까지 마감한다.
    box(7.17,4.29,3.697,.53,1.46,.69,(.215,.2,.17))
    for i in range(3):
        box(7.17,3.795+.48*i,3.749,.544,.472,.086,(.35,.332,.286))
    box(7.605,4.91,3.705,.35,.98,.69,(.27,.25,.218))
    axes = np.array([[X[0],0,-X[1]],[0,1,0],[-D[0],0,D[1]]])
    solids(groups,np.array([ORIGIN[0],0,-ORIGIN[1]]),axes,parts,'Paving')


def garden(path):
    plants = json.loads(path.read_text())
    rng = np.random.default_rng(116)
    for i in range(22):
        x = .46+i*.279
        d = SIDE+.36+rng.uniform(0,max(.02,.69-.11*x))
        p = ORIGIN+x*X+d*D
        kind = 'ajisai' if i in (1,4,5,12,17) else 'sedge'
        plants.append([kind,p[0],3.682,-p[1],rng.uniform(.77,1.13),rng.uniform(0,6.28)])
    path.write_text(json.dumps(plants,separators=(',',':')))
