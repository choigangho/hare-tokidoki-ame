"""비탈의 ㄱ자 교사와 체육관. 원래 벽마다 남은 유리 띠가 창틀의 기준선이다."""
import numpy as np
from entries import solids

UP = np.array([0.,1.,0.])
SASH = (.38,.414,.404)
DARK = (.062,.084,.088)
EDGE = (.47,.424,.335)
CREAM = (.625,.593,.504)
GREEN = (.103,.215,.202)
DOOR = np.array([229.54,0.,-217.22])
GYM = np.array([245.35,0.,-163.05])


LANDING = 23.94
RIGHT = np.array([-8.44,29.75])
RIGHT /= np.linalg.norm(RIGHT)
OUT = RIGHT[::-1]*[1,-1]


def paving(ground,mask,x0,y0,scale):
    # 경사진 아스팔트와 겹치는 현관 앞. 옛 차양과 담 밑동의 틈을 판으로 덮는다.
    row,col = (212-y0)*scale,(225-x0)*scale
    y,x = np.indices((10*scale,10*scale))
    flat = np.stack([(x+col)/scale+x0-DOOR[0],(y+row)/scale+y0+DOOR[2]],axis=-1)
    u,d = flat@RIGHT,flat@OUT
    hit = (abs(u)<2.04)&(d>.34)&(d<1.29)
    ground[row+y[hit],col+x[hit]] = LANDING
    mask[row+y[hit],col+x[hit]] = False
    # 남쪽 끝의 좁은 옆 단
    step = (u>=-2.39)&(u< -2.04)&(d>.34)&(d<1.29)
    ground[row+y[step],col+x[step]] = LANDING-.17
    mask[row+y[step],col+x[step]] = False


def school_band(q):
    center = q.mean(1)
    x,y,z = center.T
    h = np.ptp(q[:,:,1],axis=1)
    return ((x>186)&(x<275)&(z<-158)&(z>-226)&
            ((np.isclose(h,1.9)&(y>24)&(y<38))|(np.isclose(h,1.6)&(y>24.7)&(y<26.5))))


def replace(source):
    for name,rgb,p,n,uv,t in source:
        if name=='B_canopy':
            continue  # 학교 출입문과 직각으로 다시 놓는다.
        if name=='B_glass':
            t = t[~school_band(p[t])]
        if name=='B_school':
            name = 'B_rc'
        if len(t):
            yield name,rgb,p,n,uv,t


def build(groups,source):
    count = 0
    for key,_,p,n,_,t in source:
        if key!='B_glass':
            continue
        for row in t[school_band(p[t])].reshape(-1,6):
            quad = p[row[[0,1,2,5]]].astype(float)
            a,b,c,_ = quad
            right = b-a
            length = np.linalg.norm(right)
            right /= length
            axes = np.stack([right,UP,np.cross(right,UP)])
            origin = a.copy()
            origin[1] = 0
            if not np.allclose(axes[2],n[row[0]],atol=.001):
                raise ValueError("학교 창의 바깥 방향 확인 필요")
            count += front(groups,origin,axes,length,a[1],c[1])
    print('[town12] 교사·체육관 창과 현관 유리',count,'칸')


def front(groups,origin,axes,length,bottom,top):
    parts,windows = [],[]
    def box(x,h,d,w,t,l,tint,angle=0.):
        c,s = np.cos(angle),np.sin(angle)
        parts.append(([x,h,d],[w,t,l],tint,[[c,s,0],[-s,c,0],[0,0,1]]))

    def glass(left,right,low,high,depth,seed):
        q = np.array([[left,low,depth],[right,low,depth],[right,high,depth],[left,high,depth]])
        params = [seed,(right-left)/6,(high-low)/4]
        windows.append(np.column_stack([q@axes+origin,np.tile(axes[2],(4,1)),
                       [[0,0],[1,0],[1,1],[0,1]],np.tile(params,(4,1))]))

    gym = top-bottom<1.75
    base = 19. if gym else 23.6
    first = gym or bottom<25
    height = 27. if gym else 38.
    center = length/2
    rng = np.random.default_rng(int(np.rint(origin@[31,0,-79]+bottom*101)))
    door,_,offset = axes@((GYM if gym else DOOR)-origin)
    entrance = abs(offset)<.1 and 0<door<length
    # 외벽을 따라가는 기둥과 처마에서 기초까지 이어지는 선홈통.
    if first:
        for x in [-.33,length+.33]:
            box(x,(height+base)/2,.041,.35,height-base,.129,CREAM)
        if length>6:
            x = -.29
            box(x,(height+base)/2,.151,.104,height-base,.107,(.252,.261,.24))
            for h in np.arange(base+.32,height,2.1):
                box(x,h,.136,.14,.075,.177,DARK)
        box(center,height-.13,.086,length+1.16,.21,.218,CREAM)
        box(center,base+.26,.015,length+1.16,.53,.066,(.25,.236,.211))
    usable = length
    if entrance and first:
        # 가장 가까운 한 칸은 현관으로 비운다.
        w = 2.05 if gym else min(3.78,2*min(door+.45,length+.45-door))
        x = door
        low = 19.01 if gym else LANDING
        box(x,low+1.21,.047,w+.17,2.54,.133,DARK)
        leaves = 2 if gym else 4
        leaf = w/leaves
        for j in range(leaves):
            m = x+leaf*(j+.5-leaves/2)
            box(m,low+1.17,.123,leaf-.023,2.34,.059,GREEN)
            glass(m-leaf/2+.055,m+leaf/2-.055,low+.33,low+2.245,.158,.96)
            box(m,low+1.03,.17,leaf-.02,.082,.048,SASH)
            if gym:
                box(x+(j-.5)*.23,low+1.02,.199,.035,.38,.07,DARK)
        if not gym:
            box(x,low-.49,.605,4.08,.93,1.31,(.237,.215,.192))
            for i in range(12):
                for j in range(4):
                    box(x+(i-5.5)*.34,low-.023,.118+j*.32,.334,.046,.314,
                        np.array([.392,.345,.276])*rng.uniform(.89,1.06))
            box(x-2.215,low-.59,.605,.35,.84,1.31,EDGE)
            box(x,low+.017,.211,w,.034,.135,SASH)
            # 차양 아래에 가려진 청록색 문틀과 흰 유도선
            for j in range(4):
                m = x+w*((j+.5)/4-.5)
                box(m,low+1.54,.162,w/4-.122,.024,.009,CREAM)
                box(m,low+.16,.162,w/4-.122,.163,.009,(.21,.239,.224))
            for s in (-1,1):
                box(x+s*.108,low+1.05,.215,.031,.405,.042,SASH)
        # 벽에 고정한 차양. 아래쪽 길을 비우고 윗층 창보다 낮게 둔다.
        box(x,low+2.53,.82,w+.67,.185,1.7,CREAM)
        box(x,low+2.634,.84,w+.75,.065,1.75,GREEN)
        box(x,low+2.42,.86,1.14,.065,.16,(.79,.768,.64))
        for sign in (-1,1):
            box(x+sign*(w/2+.15),low+1.22,.086,.171,2.51,.209,EDGE)
        if not gym:
            usable = x-w/2-.35
    if usable>.7:
        blocks = max(1,round(usable/(4.15 if gym else 3.78)))
        span = usable/blocks
        for j in range(blocks):
            mid = (j+.5)*span
            width = span-min(.45,.13*span)
            h = top-bottom
            # 2~5짝의 알루미늄 창과 환기용 윗창. 커튼은 교실 단위로 밝기를 바꾼다.
            pane = max(2,round(width/.876))
            shade = rng.uniform(.89,.999) if gym or rng.random()<.47 else rng.uniform(.02,.84)
            glass(mid-width/2,mid+width/2,bottom,top,.008,shade)
            for i in range(pane+1):
                outer = i in (0,pane)
                box(mid+width*(i/pane-.5),(bottom+top)*.5,.053,
                    .078 if outer else .045,h+.074,.101 if outer else .068,SASH)
            for y in (bottom,top-.408,top):
                box(mid,y,.066,width+.069,.064,.103,SASH)
            box(mid,bottom-.068,.088,width+.222,.093,.245,EDGE)
            box(mid,top+.094,.131,width+.25,.145,.352,CREAM)
            if gym:
                if not entrance or abs(mid-door)>2.22:
                    box(mid,21.79,.052,.258,5.53,.161,CREAM)
            elif not first and length>5:
                box(mid,bottom+.263,.151,width+.062,.045,.046,DARK)
                for side in (-1,1):
                    box(mid+side*width*.49,bottom+.117,.141,.042,.317,.051,DARK)
        if not gym:
            box(center,bottom-.69,.046,length+1.12,.144,.145,EDGE)
    solids(groups,origin,axes,parts,'School')
    if windows:
        verts = np.vstack(windows).astype('f')
        index = np.arange(0,len(verts),4)[:,None]+[0,1,2,0,2,3]
        key = np.floor((origin+center*axes[0])[[0,2]]/48).astype(int)
        groups[(*key,'Window')].append((verts,index.ravel()))
    return len(windows)
