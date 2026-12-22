"""LN030·031·116. 카메라 가게 앞 골목을 기준으로 육교에서 귤 가게까지 내려가는 돌길."""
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
    # 낮아지는 계단과 동쪽 집 사이의 막다른 틈으로 발이 들어가지 않게 비운다.
    bed = (x>.11)&(x<6.98)&(d>SIDE-.14)&(d<4.49)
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
    # N290 사진에서 계단은 동쪽 집에 붙는다. 옛 화단 자리는 집 벽까지 같은 높이의 콘크리트로 채운다.
    for i in range(14):
        x = .31+i*.52
        h = next((q[3] for q in BAYS if q[0]<=x<q[1]),BAYS[-1][3])
        depth = 1.98-.137*x
        tone = .262+.011*(i%3)
        box(x,SIDE+depth/2,h-.006,.514,depth,.6,(tone,tone*.985,tone*.94))
    # 마지막 집 모서리의 기초
    box(7.42,4.29,3.42,.5,1.5,.62,(.255,.25,.238))
    axes = np.array([[X[0],0,-X[1]],[0,1,0],[-D[0],0,D[1]]])
    solids(groups,np.array([ORIGIN[0],0,-ORIGIN[1]]),axes,parts,'Paving')
