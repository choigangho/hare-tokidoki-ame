"""비탈의 ㄱ자 교사와 체육관. 원래 벽마다 남은 유리 띠가 창틀의 기준선이다."""
import numpy as np
import school_pass
import hill_terrace
from entries import solids

UP = np.array([0.,1.,0.])
SASH = (.38,.414,.404)
DARK = (.062,.084,.088)
EDGE = (.47,.424,.335)
CREAM = (.625,.593,.504)
GREEN = (.103,.215,.202)
DOOR = np.array([229.54,0.,-217.22])


LANDING = 23.94
# 띠창을 대지 않는 면의 가운데(동, 남). 체육관 출입구 위층과 마당 쪽 벽은 창이 없고(SchoolPass.gd),
# 교사 동쪽과 남쪽 벽은 SchoolEnd.gd, 체육관 북쪽 벽은 GymNorth.gd가 창을 따로 낸다(N111·N102·N136).
REMADE = np.array([[245.25,-170.27],[245.84,-174.61],[240.81,-177.95],[238.95,-164.58],[257.25,-181.88]])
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
        t = hill_terrace.story(name,p,school_pass.story(name,p,t))
        if name=='H_found':
            # 교사 밑 통로와 북쪽 계단 위에 떠 있던 기초 벽
            p,n,uv,t = school_pass.trim_walls(p,n,uv,t,school_pass.unary_union([school_pass.AREA,school_pass.OLD_BANK]))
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
            middle = quad[:,[0,2]].mean(0)
            if min(np.hypot(*(middle-at)) for at in REMADE)<.8:
                continue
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

    def arch(mid, width, shade):
        # 위층의 두 짝 창. 유리와 테두리가 같은 반원 좌표를 쓰고 유리 무늬는 창 전체에 걸친다.
        radius = width*.5
        spring = top-radius
        uv_scale = [shade,width/6,(top-bottom)/4]
        edge = np.linspace(0,np.pi,9)
        arc = np.column_stack([mid-radius*np.cos(edge),spring+radius*np.sin(edge)])
        for a,b in zip(arc,arc[1:]):
            q = np.array([[a[0],bottom],[b[0],bottom],b,a])
            uv = (q-[mid-radius,bottom])/[width,top-bottom]
            pos = np.column_stack([q,np.full(4,.008)])
            windows.append(np.column_stack([pos@axes+origin,np.tile(axes[2],(4,1)),uv,np.tile(uv_scale,(4,1))]))
            x,y = (a+b)*.5
            box(x,y,.064,np.linalg.norm(b-a)+.024,.082,.123,SASH,np.arctan2(*(b-a)[::-1]))
        for x in [mid-radius,mid+radius]:
            box(x,(bottom+spring)*.5,.064,.082,spring-bottom+.05,.123,SASH)
        box(mid,(bottom+top)*.5,.048,.04,top-bottom,.06,SASH)
        box(mid,spring,.066,width,.055,.096,SASH)
        box(mid,bottom,.066,width+.076,.073,.107,SASH)
        box(mid,bottom-.076,.091,width+.174,.095,.24,EDGE)

    gym = top-bottom<1.75
    base = 19. if gym else 23.6
    first = gym or bottom<25
    height = 27. if gym else 38.
    center = length/2
    rng = np.random.default_rng(int(np.rint(origin@[31,0,-79]+bottom*101)))
    door,_,offset = axes@(DOOR-origin)
    # 체육관 문은 SchoolPass.gd가 앞마당 쪽에 만든다.
    entrance = not gym and abs(offset)<.1 and 0<door<length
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
        w = min(3.78,2*min(door+.45,length+.45-door))
        x = door
        low = LANDING
        box(x,low+1.21,.047,w+.17,2.54,.133,DARK)
        leaves = 4
        leaf = w/leaves
        for j in range(leaves):
            m = x+leaf*(j+.5-leaves/2)
            box(m,low+1.17,.123,leaf-.023,2.34,.059,GREEN)
            glass(m-leaf/2+.055,m+leaf/2-.055,low+.33,low+2.245,.158,.96)
            box(m,low+1.03,.17,leaf-.02,.082,.048,SASH)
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
        usable = x-w/2-.35
    # B2000 안마당을 보는 두 벽만. 바깥 입면과 체육관은 기존 창을 유지한다.
    x,_,z = origin+center*axes[0]
    arched = (abs(bottom-35.2)<.02 and length>12 and
              ((190<x<222 and -209<z<-194 and axes[2,2]>.9) or
               (222<x<228 and -209<z<-189 and axes[2,0]<-.9)))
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
            if arched:
                for side in (-1,1):
                    arch(mid+side*span*.25,span*.36,shade)
                continue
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
    # 반원창 하나를 이루는 유리 조각을 한 칸으로 센다.
    return blocks*2 if arched else len(windows)


# B2345 현관. 기존 직선 계단은 비탈 차도의 측구를 넘어섰다.
# 현관 앞에서 길과 나란히 돌아 내리고, 아래쪽 참에서 다시 차도를 향한다.
PORCH = (175.00,176.04,159.30,160.38)
FOOT = 162.0
TREAD = .27
RISE = .162


def porch_trim(v,tri):
    x,h,z = v[tri].mean(1).T
    old = (x>174.15)&(x<177.1)&(z< -158.7)&(z> -161.1)&(h>25.42)&(h<27.28)
    return tri[~old]


def porch_steps():
    from thresholds import slab
    def pad(left,right,start,end,top):
        return slab([0,0,0],[0,0,1],left,right,-end,-start,top,top-25.15)
    left,right,start,end = PORCH
    # 기존 집터에 묻히는 부분도 문 폭을 따라 마감한다.
    yield slab([174.28819,27.25,-159.46274],[.84164584,0,-.54002982],-.83,.83,-.036,.96,.012,2.1)
    yield pad(left-.10,right,start,end,27.258)
    for i in range(6):
        yield pad(left,right,end+TREAD*i,end+TREAD*(i+1),27.258-RISE*(i+1))
    yield pad(left,right+.04,FOOT,FOOT+.91,26.124)


def porch_wall(pos,caps):
    """B2345 위쪽 돌담의 꺾인 덮개 끝에서 흙 비탈까지 옆면을 잇는다."""
    q = pos[caps]
    x,h,z = q.mean(1).T
    top = q[(x>173)&(x<175)&(z< -161.5)&(z> -163.6)&(h>27.95)&(h<29.1)]
    # 안쪽 돌벽은 이미 있다. 맞붙은 삼각형의 공통 변도 빼고 열린 바깥 변만 잇는다.
    edges = {}
    for face in top:
        for a,b in zip(face,np.roll(face,-1,axis=0)):
            key = tuple(sorted((tuple(a),tuple(b))))
            if key in edges:
                del edges[key]
            else:
                edges[key] = (a,b)
    sides = []
    for a,b in edges.values():
        if min(a[0],b[0])<173.6 or max(a[0],b[0])<174.17:
            continue
        down = np.array([0.,2.25,0.])
        sides.extend([[b,a,a-down],[b,a-down,b-down]])
    if not sides:
        return
    tri = np.array(sides,dtype='f')
    a,b,c = tri.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    v = tri.reshape(-1,3)
    yield 'W_ishizumi',[.53,.49,.44],v,n.repeat(3,axis=0),v[:,:2],np.arange(len(v)).reshape(-1,3)


def bank_entry(pos, normals, uv, triangles, clip):
    """N148. 돌담 옆 통로와 아래 디딤판에 겹치는 비탈만 계단 축으로 자른다."""
    origin = np.array([177.72, -149.60])
    frame = np.array([[-3., 2.], [2., 3.]]) / np.sqrt(13.)
    local = pos.copy()
    local[:, [0, 2]] = (pos[:, [0, 2]] - origin) @ frame
    cut, normals, uv, triangles = clip(local, normals, uv, triangles, [(.46, 3.72, -.565, .565)])
    # 원래 꼭짓점은 그대로 두어 다른 구역의 정밀도를 유지한다.
    new = cut[len(pos):]
    if len(new):
        new[:, [0, 2]] = new[:, [0, 2]] @ frame + origin
        pos = np.vstack((pos, new))
    return pos, normals, uv, triangles
