"""동쪽 철길 위 계단. 양쪽 끝점을 단면으로 쓰고 난간과 보행면도 여기서 만든다."""
import numpy as np
from shapely import Polygon, union_all, contains_xy
from thresholds import slab

TOP = 13.12
BASE = 7.81
UPPER = np.linspace([[342.76,177.54],[341.97,181.18]],[[345.2,177.95],[345.2,181.53]],8)
A = np.array([346.73,178.76])
B = np.array([349.49,173.47])
C = np.array([352.25,166.56])
D = (C-B)/np.linalg.norm(C-B)
SIDE = np.array([-D[1],D[0]])


def section(center,direction):
    axis = np.array([-direction[1],direction[0]])
    return center+np.outer([-1.16,1.16],axis/np.linalg.norm(axis))


def flights():
    # 첫 굽이 아래에서 두 방향의 평균으로 층계참을 놓는다.
    v = (B-A)/np.linalg.norm(B-A)
    a = np.linspace(section(A,v),section(B-v*.52,v),16)
    b = np.linspace(section(B+D*.52,D),section(C,D),18)
    return a,b


def courses():
    for i in range(7):
        yield UPPER[i],UPPER[i+1],14.29-(14.29-TOP)*i/7
    a,b = flights()
    # 윗길과 북쪽 골목이 만나는 사다리꼴 참.
    yield UPPER[-1],np.array([[348.14,179.495],[348.14,181.53]]),TOP
    for i in range(15):
        yield a[i],a[i+1],TOP-(i+1)*(TOP-BASE)/32
    yield a[-1],b[0],TOP-15*(TOP-BASE)/32
    for i in range(17):
        yield b[i],b[i+1],TOP-(i+16)*(TOP-BASE)/32
    yield C+np.outer([-2.8,2.25],SIDE)-D*.06,C+np.outer([-2.8,2.25],SIDE)+D*2.72,BASE-.012


# B2515의 셔터와 쪽문 앞. 층계참의 양 끝을 복제하지 않고 같은 단면에서 읽는다.
SHOP = np.array([351.93,172.87])
ALONG = np.array([-2.8,8.69])
ALONG /= np.linalg.norm(ALONG)
FRONT = ALONG[::-1]*[-1,1]


def porch():
    upper,lower = flights()
    level = TOP-15*(TOP-BASE)/32
    rim = [lower[2,1],lower[1,1],lower[0,1],upper[-1,1],upper[-2,1],upper[-3,1]]
    for a,b in zip(rim,rim[1:]):
        def section_at(p):
            return np.array([p-FRONT*((p-SHOP)@FRONT+.02),p])
        yield section_at(a),section_at(b),level


def pads():
    for a,b,h in [*courses(),*porch()]:
        # 직사각형 상판을 두 단면 사이로 보간해 안쪽과 바깥쪽 모두 빈틈을 막는다.
        width = np.linalg.norm(a[1]-a[0])
        run = np.linalg.norm((b-a).mean(0))
        part = slab(np.zeros(3),np.array([0.,0.,1.]),0,width,0,run,h,3.1)
        v,n = part[2:4]
        u,t = v[:,0:1]/width,v[:,2:3]/run
        xy = (1-t)*(a[0]+u*(a[1]-a[0]))+t*(b[0]+u*(b[1]-b[0]))
        v[:,[0,2]] = xy*[1,-1]
        p,q,r = v.reshape(-1,3,3).transpose(1,0,2)
        normal = np.cross(q-p,r-p)
        n[:] = np.repeat(normal/np.linalg.norm(normal,axis=1,keepdims=True),3,axis=0)
        yield part


def trim(pos,tri):
    x,h,z = pos[tri].mean(1).T
    return tri[~((x>341.94)&(x<354)&(z<-165.2)&(z>-182.45)&(h<14.31)&(h>4))]


def shape(a,b):
    return Polygon([a[0],a[1],b[1],b[0]])


def zone():
    return union_all([shape(a,b).buffer(.025) for a,b,h in courses()]+[
        Polygon([(346,179.8),(348.6,179.9),(349.12,182.1),(346,182.1)])])


def paving(z,mask,x0,y0,scale):
    iy,ix = np.indices((21*scale,17*scale))
    iy += (162-y0)*scale
    ix += (340-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    for a,b,h in [*courses(),*porch()]:
        inside = contains_xy(shape(a,b).buffer(.002),x,y)
        rows,cols = iy[inside],ix[inside]
        z[rows,cols] = h
        mask[rows,cols] = False
    along = (x-SHOP[0])*ALONG[0]+(y-SHOP[1])*ALONG[1]
    front = (x-SHOP[0])*FRONT[0]+(y-SHOP[1])*FRONT[1]
    inside = (along>0)&(along<2.8)&(front<.14)&(front>-.12)
    inside |= (along>2.08)&(along<2.77)&(front>0)&(front<.78)
    mask[iy[inside],ix[inside]] = True


def info():
    rails,lips = [],[]
    upper,lower = flights()
    for side in [0,1]:
        def foot(edge):
            return edge[side]+(edge[1-side]-edge[side])*.045
        run = [[*foot(e),14.29-i*(14.29-TOP)/7] for i,e in enumerate(UPPER)]
        if side==0:
            run.append([*foot(upper[0]),TOP])
        rails.append(run)
        run = [[*foot(e),TOP-(i+.5)*(TOP-BASE)/32] for i,e in enumerate(upper)]
        run[-1][-1] = TOP-15*(TOP-BASE)/32
        run += [[*foot(e),TOP-min(32,15.5+i)*(TOP-BASE)/32] for i,e in enumerate(lower)]
        run[-1][-1] = BASE
        if side==1:
            # 계단 한가운데 평평한 한 구간만 열고 아래쪽 단에서는 난간을 유지한다.
            guard = [[348.12,181.36,TOP],[348.05,180.39,TOP],[348.03,179.56,TOP]]
            rails.extend([guard+run[:len(upper)],run[len(upper):]])
            # 쪽문 아래쪽 난간은 외벽으로 되돌린다.
            h = TOP-15*(TOP-BASE)/32
            rails.append([[*(SHOP+.147*ALONG+d*FRONT),h] for d in (.145,.84)])
        else:
            rails.append(run)
    for i,(a,b,h) in enumerate(courses()):
        if i in (7,23,41):
            continue
        up = (a-b).mean(0)
        lips.append([*b[0],h,*b[1],h,*(up/np.linalg.norm(up))])
    # 철길을 바라보는 난간은 계단 입구만 비운다.
    rim = [(-1.06,.04),(-2.68,.04),(-2.68,1.3),(-2.68,2.6),(-1.38,2.6),
           (0,2.6),(1.14,2.6),(2.13,2.6),(2.13,1.3),(2.13,.04),(1.06,.04)]
    rails.append([[*(C+SIDE*u+D*d),BASE-.012] for u,d in rim])
    return dict(lane='east_steps',lips=lips,rails=rails)


def grade(name,pos):
    if name not in ('R_roji','T_ground','T_terrace','R_informal'):
        return pos
    x,h,z = pos.T
    local = (x>340)&(x<358)&(z<-161)&(z>-184)
    if not local.any():
        return pos
    v = pos[local].copy()
    xy = v[:,[0,2]]*[1,-1]
    for i,(a,b,top) in enumerate(courses()):
        if i<7:
            continue
        # 흙 격자가 넓어 전망대 외곽 한 칸도 함께 낮춘다.
        margin = .94 if i==41 else (.37 if i==7 else .19)
        if name=='R_roji':
            margin = .02
        inside = contains_xy(shape(a,b).buffer(margin),*xy.T)
        v[inside,1] = np.minimum(v[inside,1],top-.085)
    result = pos.copy()
    result[local] = v
    return result


def garden(path,read):
    import json
    from ground import draw,H,W,X0,Y0,SCALE,VOID
    z = np.full((H,W),VOID,np.float32)
    for name,_,v,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if name=='T_ground':
            draw(z,v,tri,slope=1.35)
    trees = json.loads(path.read_text())
    rng = np.random.default_rng(17048)

    def plant(kind,x,y,scale):
        h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        if 3.5<h<15.:
            trees.append([kind,round(x,3),round(h-.066,3),round(-y,3),
                          round(scale,3),round(rng.uniform(-3,3),3)])

    # 창고 건너 비탈. 중앙의 열차와 바다를 가리지 않게 수관은 서쪽에 모은다.
    plant('kusu',344.6,171.3,.76)
    plant('kaki',346.4,167.8,.73)
    for x,y in [(344.3,175.3),(346.6,173.7),(347.5,170.2),(343,167.1)]:
        plant('lemon',x,y,rng.uniform(.94,1.29))
    for i in range(52):
        y = 166.8+i*.206
        x = (352.25-(y-166.56)*.435)-rng.uniform(1.76,2.55)
        if y<168.6:
            x -= 1.22
        plant('ajisai' if i%11 in [2,5,7] else 'sedge',x,y,rng.uniform(.91,1.48))
    for i in range(58):
        x = 346+i*.318
        y = 158.85+(x-352)*.442+rng.uniform(3.1,4.24)
        plant('shrub' if i%5==0 and (x<348 or x>357) else 'sedge',x,y,rng.uniform(.68,.94))
    for x,y in [(340,143.5),(346,146.7),(361,151.5)]:
        plant('kaki',x,y,.87)
    bank(plant,rng)
    path.write_text(json.dumps(trees,separators=(',',':')))


def bank(plant,rng):
    # 벤치 시선 양 끝만 감싼다. 서쪽 집의 현관 앞과 수로를 보는 중앙은 비운다.
    clear = zone().buffer(.45)
    for kind,x,y,s in [('lemon',355.6,169.7,1.48),('lemon',358.8,170.6,1.2),
                       ('kaki',363.4,170.1,.81),('ajisai',347.5,164.1,1.46),
                       ('shrub',357.9,167.8,1.05),('shrub',361,171,.96),
                       ('shrub',348.6,167.6,.81)]:
        plant(kind,x,y,s)
    # 군락마다 비탈의 등고선 쪽으로 길게 퍼뜨린다.
    for cx,cy,r,count,main in [
        (355.7,169.2,1.35,31,'fern'),(358.1,171.9,1.85,26,'ajisai'),
        (361.6,169.6,1.56,36,'fern'),(358,167.3,1.55,36,'meadow'),
        (355.4,166.2,.98,29,'meadow'),(353.4,169.3,.74,22,'ajisai'),
        (347.6,164.6,1.14,37,'meadow'),(348.8,166.4,1.34,32,'fern'),
        (345.3,166.4,1.13,21,'ajisai'),(345.9,162,.86,18,'sedge'), (348.2,163.3,.77,26,'meadow')]:
        for i in range(count):
            u,v = rng.normal(size=2)*r
            x,y = cx+u,cy+u*.42+v*.48
            if x<345 or y>172.8 or contains_xy(clear,x,y):
                continue
            kind = main if i%3==0 else 'sedge'
            plant(kind,x,y,rng.uniform(.85,1.58))
