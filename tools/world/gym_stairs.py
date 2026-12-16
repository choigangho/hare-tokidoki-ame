"""교사 기초에 막히는 급경사 차도 끝. 오르다가 오른쪽으로 꺾어 체육관에 닿는다."""
import json
import numpy as np
from entries import solids

X,START,END = 241.08,155.5,162.6
BASE,TOP,N = 14.86,19.01,22
RUN,RISE = (END-START)/N,(TOP-BASE)/N
HALF = 1.23


def lower(name,pos):
    if name not in ('R_asphalt','T_ground','W_ishizumi','R_conc_stair'):
        return pos
    x,y = pos[:,0],-pos[:,2]
    # 노면 윗쪽이 층계참을 뚫지 않게 묻는다. 서쪽 돌담과 체육관 터는 유지한다.
    hit = (x>239.4)&(x<243.65)&(y>161.95)&(y<165.15)
    if name=='R_conc_stair':
        hit = (x>242.6)&(x<245.3)&(y>163.)&(y<164.65)
    if not hit.any():
        return pos
    v = pos.copy()
    v[hit,1] = np.minimum(v[hit,1],TOP-.19)
    return v


def paving(z,mask,x0,y0,scale):
    row,col = (154-y0)*scale,(238-x0)*scale
    iy,ix = np.indices((12*scale,9*scale))
    y,x = (iy+row)/scale+y0,(ix+col)/scale+x0
    steps = (y>=START)&(y<END)
    platform = ((y>=END)|((x>242.45)&(y>161.95)))&(y<164.24)
    side = steps & (abs(x-X)<1.61)
    mask[iy[side]+row,ix[side]+col] = True
    back = (y>=164.24)&(y<165.5)&(x>239.52)&(x<244.8)
    mask[iy[back]+row,ix[back]+col] = True
    post = (abs(x-242.25)<.2)&(y<162.94)&(y>162.45)
    walk = (steps&(abs(x-X)<HALF-.115))|(platform&(x>X-HALF+.12)&(x<244.74))
    walk &= ~post
    mask[iy[post]+row,ix[post]+col] = True
    yy,xx = iy[walk]+row,ix[walk]+col
    climb = BASE+RISE*np.clip(np.floor((y[walk]-START)/RUN)+1,1,N)
    z[yy,xx] = np.where(platform[walk],TOP,climb)
    mask[yy,xx] = False


def build(groups):
    concrete = (.362,.336,.295)
    rim = (.447,.424,.387)
    pipe = (.142,.202,.191)
    seam = (.118,.113,.094)
    parts = []

    def box(x,y,h,w,l,t,col,angle=0.):
        c,s = np.cos(angle),np.sin(angle)
        parts.append(([x,h,-y],[w,t,l],col,[[1,0,0],[0,c,s],[0,-s,c]]))

    for i in range(N):
        y = START+i*RUN
        h = BASE+RISE*(i+1)
        box(X,y+RUN/2,h-1,HALF*2,RUN,2.,concrete)
        box(X,y,h-.045,2*HALF,.027,.09,rim)
        for j in range(3):
            box(X,y+.038+.019*j,h+.001,2.15,.008,.003,seam)
    # 층계참과 벽. 상단 길이 교사 밑을 지나므로 창문 아래까지 석축으로 마무리한다.
    box(242.33,163.47,TOP-.99,4.96,1.74,1.98,concrete)
    box(242.33,164.91,20.74,5.24,1.18,4.97,(.276,.267,.232))
    box(242.33,164.86,23.26,5.31,1.26,.119,rim)
    for h in np.arange(19.5,23.1,.55):
        box(242.33,164.311,h,5.23,.022,.019,seam)
    # 층계참의 지붕 달린 게시함. 작은 종이와 압정만 놓고 학교 이름은 비워 둔다.
    box(X,164.23,20.58,2.36,.155,1.19,pipe)
    box(X,164.133,20.58,2.23,.053,1.065,(.064,.118,.104))
    box(X,164.13,21.218,2.52,.397,.084,pipe)
    for i,(dx,h,w,t,col) in enumerate([
            (-.84,.082,.363,.54,(.66,.637,.533)),(-.414,-.033,.384,.608,(.496,.61,.617)),
            (.052,.155,.393,.462,(.743,.681,.454)),(.486,.088,.331,.571,(.664,.642,.604)),
            (.885,-.078,.275,.403,(.568,.654,.629))]):
        box(X+dx,164.098,20.58+h,w,.018,t,col)
        box(X+dx,164.082,20.58+h+.5*t-.027,.019,.023,.019,seam)
        box(X+dx,164.087,20.58+h+.5*t-.082,w*.67,.007,.021,pipe)
        for k in range(3+i%2):
            box(X+dx,164.086,20.58+h+.5*t-.152-k*.036,w*(.71-.11*(k%2)),.007,.006,seam)
    for y in (163.17,163.75):
        box(242.29,y,TOP+.001,4.81,.014,.003,seam)
    for x in np.arange(240.42,244.7,.61):
        box(x,163.46,TOP+.001,.012,1.69,.003,seam)
    # 체육관 앞 발판은 벽에 묻고 남쪽으로 떨어지는 가장자리에는 가로 난간을 잇는다.
    box(244.04,163.09,TOP-1.012,3.42,2.46,2.02,concrete)
    for x in [242.46,243.59,244.72]:
        box(x,161.98,TOP+.505,.059,.059,1.03,pipe)
    for h in [.48,1.]:
        box(243.59,161.98,TOP+h,2.32,.059,.054,pipe)
        box(242.459,162.36,TOP+h,.059,.77,.054,pipe)
        box(242.355,162.74,TOP+h,.26,.054,.054,pipe)
    angle = np.arctan2(RISE,RUN)
    for sign in (-1,1):
        x = X+sign*(HALF-.06)
        for h,t,w,col in [(.047,.148,.154,rim),(.46,.035,.037,pipe),(.922,.058,.062,pipe)]:
            box(x,(START+END)/2,(BASE+TOP)/2+RISE+h,w,np.hypot(TOP-BASE,END-START),t,col,angle)
        for i in [0,5,10,16,21]:
            y = START+i*RUN+.07
            h = BASE+RISE*(i+1)
            box(x,y,h+.5,.056,.056,.94,pipe)
            box(x,y,h+.17,.096,.096,.13,pipe)
        stop = 164.29 if sign<0 else 162.73
        for h,t in [(.46,.035),(.922,.058)]:
            box(x,(END+stop)/2,TOP+RISE+h,t,stop-END+.05,t,pipe)
        box(x,stop,TOP+.55,.058,.058,1.12,pipe)
    center = np.array([X,0.,-START])
    solids(groups,center,np.eye(3),[(p-center,size,color,r) for p,size,color,r in parts],'School')


def side_lane(key,pos):
    """LN059. 차도 옆에서 아래로 꺼진 다섯 단을 펴고 마지막 세 단으로 오른다."""
    x,h,z = pos.T
    if key=='R_conc_plain':
        # 문턱 판 아래로 비탈이 꺼진 세 집. 윗면과 폭은 그대로 둔다.
        out = pos.copy()
        for left,right,south,north,level in [(248.2,249.4,152.8,153.8,15.13),
                (253.3,254.6,154.9,156.,15.98),(263.2,264.5,159.,160.1,17.06)]:
            foot = (x>left)&(x<right)&(-z>south)&(-z<north)&(abs(h-level+.2)<.003)
            out[foot,1] = level-1.6
        return out
    hit = (x>242.98)&(x<247.94)&(-z>152.07)&(-z<154.51)
    if not hit.any():
        return pos
    out = pos.copy()
    if key=='R_roji':
        out[hit&(abs(h-13.73)<.002),1] = 14.58
    elif key=='R_conc_stair':
        # 계단과 길을 굽이의 원래 외곽선에 맞춘다. 몸통은 옹벽 밑으로 묻는다.
        out[hit&(h>13.86)&(h<14.51),1] = 14.60
        out[hit&(abs(h-14.645)<.002),1] = 14.717
        out[hit&(abs(h-14.798)<.002),1] = 14.834
    return out


def lane_pads():
    from thresholds import slab
    # 곡선 차도와 좁아진 골목 입구가 만나는 지점을 한 판으로 받친다.
    yield slab([242.62,0,0],[1,0,0],152.048,153.39,0,2.51,14.625,1.86)
    # 세 문 앞에는 비탈과 만나는 콘크리트 받침을 문틀 안까지 깊게 넣는다.
    for x,y,nx,nz,level,left,right,depth in [
            (248.9,153.036,-.373,-.928,15.141,-.68,.72,.66),
            (254.981,155.425,-.346,-.938,15.99,-.47,1.47,.78),
            (263.314,158.971,-.281,-.96,17.071,-1.31,.83,1.03)]:
        forward = np.array([nx,0,nz])/np.hypot(nx,nz)
        yield slab([x,0,-y],forward,left,right,-.094,depth,level,1.7)


def clear_buried(path):
    # 높이 없는 접지 음영 지도에 새 발판 밑 풀의 얼룩이 찍히지 않도록 한다.
    rows = json.loads(path.read_text())
    def buried(row):
        kind,x,h,z = row[:4]
        return (kind in ('sedge','bloom','ajisai','shrub') and
                242.62<x<245.13 and 152.048<-z<153.39 and h<14.60)
    kept = [row for row in rows if not buried(row)]
    path.write_text(json.dumps(kept,separators=(',',':')))
    print('[town12] 체육관 샛길 발판 아래 묻힌 풀',len(rows)-len(kept),'포기 제거')
