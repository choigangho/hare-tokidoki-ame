"""골목에서 가까이 보이는 미닫이·여닫이·가게 옆문을 기존 문틀에 맞춘다."""
from collections import Counter
import numpy as np

CORNERS = np.array([[x,y,z] for z in (-.5,.5) for y in (-.5,.5) for x in (-.5,.5)])
FACES = np.array([[4,5,7,6],[0,4,6,2],[5,1,3,7],[6,7,3,2],[0,1,5,4]])
NORMALS = np.array([[0,0,1],[-1,0,0],[1,0,0],[0,1,0],[0,-1,0]])
COLORS = {}


def entries(groups, pos, normals, triangles):
    count = Counter()
    up = np.array([0.,1.,0.])
    for ids in triangles.reshape(-1,6):
        q = pos[ids]
        width = round(float(np.linalg.norm(q[1]-q[0])),2)
        height = round(float(np.ptp(q[:,1])),2)
        if (width,height) not in ((1.5,1.95),(.9,2.),(.7,2.)):
            continue
        origin = q.mean(0)-up*height/2
        if np.linalg.norm(origin-[113.67,64.8,-181.68])<1:
            continue  # 전망길 층계참의 별도 미닫이
        front = normals[ids[0]]
        axes = np.stack([np.cross(up,front),up,front])
        rng = np.random.default_rng(int(np.rint(origin*100)@[31,103,59])%2**32)
        wood = rng.choice(['593b2b','624635','74523a','473b32','403731','5e4c40'])
        brass = rng.choice(['a79370','a7a39a','796452'])
        glass = rng.choice(['738588','717a77','616d6a','788683'])
        parts = []
        finishes = []

        def box(x,y,z,w,h,d,color):
            if color not in COLORS:
                COLORS[color] = (np.array(list(bytes.fromhex(color)))/255.)**2.2
            parts.append(([x,y,z],[w,h,d],COLORS[color]))
            # 0 세로 나뭇결, 1 가로 나뭇결, 2 유리, 3 금속, 4 손잡이 안쪽
            finishes.append(2 if color==glass else 3 if color==brass else
                            4 if color in ('302e2c','242427','262424') else int(w>h))

        if width==1.5:
            count['미닫이'] += 1
            # 비스듬한 외벽에 묻힌 문은 벽에서 가장 많이 튀어나온 모서리까지 내민다.
            trim = .084 if np.linalg.norm(origin-[122.832,3.6,-41.821])<.1 else .064
            for side in (-1,1):
                x = side*.37
                z = trim+side*.009
                box(x,.975,z,.745,1.95,.023,wood)
                box(x,1.115,z+.014,.644,1.505,.012,glass)
                bars = 4 if origin[0]%1<.4 else 7
                for j in range(bars):
                    box(x-.322+.644*(j+1)/(bars+1),1.115,z+.027,.018,1.52,.017,wood)
                for h in (.71,1.51):
                    box(x,h,z+.031,.66,.029,.018,wood)
                box(x-side*.326,.935,z+.036,.034,.18,.016,brass)
                box(x-side*.326,.935,z+.046,.018,.14,.006,'302e2c')
                for i in range(5):
                    box(x+(i-2)*.129,.181,z+.014,.122,.298,.012,wood)
                box(x,.35,z+.025,.679,.032,.023,wood)
            for x in (-.777,.777):
                box(x,1.,.044,.066,2.,.115,wood)
            box(0,1.99,.044,1.62,.085,.115,wood)
            box(0,.016,.061,1.58,.031,.119,'827969')
        else:
            shop = width==.7
            count['가게' if shop else '여닫이'] += 1
            if shop:
                wood = rng.choice(['374d50','674938','55554a','475458'])
            box(0,1.,.013,width,2.,.016,wood)
            if shop:
                box(0,1.45,.024,.5,.68,.011,'2e3735')
                box(0,1.45,.032,.448,.622,.007,glass)
                for x in (-.11,0,.11):
                    box(x,1.45,.04,.014,.63,.014,wood)
            else:
                for x in np.arange(-.325,.34,.13):
                    box(x,1.02,.022,.007,1.85,.006,'322c25')
                box(.195,1.33,.025,.133,1.032,.011,'352e29')
                box(.195,1.33,.032,.109,1.0,.006,glass)
            x = -width*.5+.085
            box(x,1.025,.041,.052,.44,.045,'353632')
            box(x,1.025,.068,.029,.39,.028,brass)
            box(x,1.31,.039,.045,.052,.021,brass)
            box(x,1.31,.052,.007,.026,.006,'242427')
            box(0,.076,.024,width-.014,.105,.014,'514f49')
            if shop or rng.random()<.62:
                box(.043,.627,.036,.304,.082,.027,brass)
                box(.043,.621,.051,.265,.031,.006,'262424')
                box(.043,.666,.054,.315,.019,.027,brass)
        emit(groups,origin,axes,parts,finishes)
    print('[town12] 현관',dict(count))


def mail(groups, pos, normals, triangles, glass):
    """현관 옆 30×35 cm 패널만 활용한다. 같은 재질인 작은 화분과 배관함은 그대로 둔다."""
    remove = np.zeros(len(triangles),bool)
    centers = glass.mean(1)
    for i,ids in enumerate(triangles.reshape(-1,6)):
        points = pos[ids]
        if abs(np.ptp(points[:,1])-.35)>.001 or abs(np.linalg.norm(points[1]-points[0])-.3)>.001:
            continue
        origin = points.mean(0)
        if np.linalg.norm(origin-[113.67,66.3,-181.68])<2.5:
            continue
        front = normals[ids[0]]
        axes = np.stack([np.cross([0,1,0],front),[0,1,0],front])
        # 창틀까지 6 cm 여유를 둔다. 원래 빈 상자도 창을 가리면 함께 걷어낸다.
        nearby = (glass[np.linalg.norm(centers-origin,axis=1)<3.5]-origin)@axes.T
        limit = np.array([.225,.24,.18])
        if np.any(((nearby.min(1)<limit)&(nearby.max(1)>-limit)).all(1)):
            remove[2*i:2*i+2] = True
            cap = pos[triangles[2*i+2:2*i+4]]
            if len(cap)==2 and np.max(abs(cap[:,:,1]-points[:,1].max()))<.001:
                remove[2*i+2:2*i+4] = True
            continue
        body = ['873f31','556566','74584a','354544','833831'][int(abs(origin[0]*23))%5]
        parts = [((0,0,-.011),(.305,.351,.046),body),
                 ((0,.162,.012),(.327,.036,.061),'413d38'),
                 ((0,.085,.016),(.251,.037,.012),'231e1c'),
                 ((0,.111,.026),(.272,.019,.032),body),
                 ((0,-.056,.016),(.127,.058,.01),'463f36'),
                 ((0,-.056,.023),(.112,.041,.006),'dbceaf'),
                 ((.117,-.123,.022),(.019,.019,.019),'c4b593')]
        emit(groups,origin,axes,[(p,s,(np.array(list(bytes.fromhex(c)))/255.)**2.2) for p,s,c in parts])
    print('[town12] 창 앞 우편함 제외',remove.sum()//4)
    return remove


def pot_rims(groups,chosen,apex,parts):
    # 원래 화분의 윗변을 찾는다. 골목 화분과 문 옆 화분은 잎 원뿔의 여유 폭과 높이가 다르다.
    from scipy.spatial import cKDTree
    rims = np.concatenate([v for key,_,v,_,_,_ in parts if key in ('H_pot','H_meter')])
    tree = cKDTree(rims)
    centers,ids,counts = np.unique(apex[:,[0,2]],axis=0,return_inverse=True,return_counts=True)
    for i,(x,z) in enumerate(centers):
        q = chosen[ids==i]
        cone = q[q[:,:,1]<q[:,:,1].min()+.001]
        for factor,offset in ((1.15,.03),(1.25,.02)):
            y = cone[0,1]-offset
            points = cone.copy()
            points[:,1] = y
            points[:,[0,2]] = [x,z]+(points[:,[0,2]]-[x,z])/factor
            dist,indices = tree.query(points)
            if dist.max()<.001:
                break
        else:
            raise ValueError(f'화분 테두리 불일치 {x} {z}')
        ring = np.unique(rims[indices],axis=0)-[x,y,z]
        if len(ring)!=counts[i] or len(ring) not in (4,8):
            raise ValueError(f'화분 모서리 수 오류 {x} {z}')
        ring = ring[np.argsort(np.arctan2(ring[:,2],ring[:,0]))]
        ring[:,1] = 0.
        radius = np.linalg.norm(ring[0])
        tint = np.array([.36,.137,.069] if len(ring)==8 else [.63,.618,.56])
        profile = [(1.,-.031),(1.065,-.029),(1.065,.013),(.89,.013),(.89,-.003),(0.,-.003)]
        chunks = []
        for j,((r,h),(s,k)) in enumerate(zip(profile,profile[1:])):
            a = ring*r+[x,y+h,z]
            b = ring*s+[x,y+k,z]
            faces = np.stack((a,b,np.roll(b,-1,axis=0),np.roll(a,-1,axis=0)),axis=1)
            xyz = faces[:,[0,1,3] if s==0 else [0,1,3,3,1,2]].reshape(-1,3,3)
            normal = np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
            normal /= np.linalg.norm(normal,axis=1,keepdims=True)
            color = [.057,.035,.021] if s==0 else tint*[.53,.89,1.22,.52][j]
            chunks.append(np.column_stack((xyz.reshape(-1,3),normal.repeat(3,axis=0),
                            np.zeros((xyz.size//3,2)),np.broadcast_to(color,(xyz.size//3,3)))))
        vertices = np.vstack(chunks).astype('f')
        groups[(int(x//48),int(z//48),'Detail')].append((vertices,np.arange(len(vertices))))
        sprout(groups,x,y,z,radius*factor)
    return len(centers)


def leaves(groups, pos, normals, triangles,parts):
    """원뿔의 테두리를 흙으로 내리고 가운데 점에서 잎을 펼친다."""
    q = pos[triangles]
    keep = (normals[triangles[:,0],1]>.1) & (np.ptp(q[:,:,1],axis=1)>.04)
    chosen = q[keep]
    apex = chosen[np.arange(len(chosen)),chosen[:,:,1].argmax(1)]
    pots = pot_rims(groups,chosen,apex,parts)
    # 창가의 24×23×15 cm 상자형 잎은 앞면과 이어지는 네 면을 함께 걷어낸다.
    width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
    starts = np.flatnonzero((abs(width-.24)<.001)&(abs(q[:,2,1]-q[:,0,1]-.15)<.001)&(abs(q[:,1,1]-q[:,0,1])<.001))
    for serial,i in enumerate(starts):
        box = q[i:i+10]
        if len(box)!=10 or abs(np.ptp(box[:,:,1])-.15)>.001:
            raise ValueError('창가 화분 모양 확인 필요')
        keep[i:i+10] = True
        front = normals[triangles[i,0]]
        basis = np.stack([np.cross([0,1,0],front),[0,1,0],front])
        top = box[:2].mean((0,1))-front*.12-[0,.075,0]
        rim = [[0,-.015,0],[.199,.036,.199],[.39,.148,.076]]
        soil = [[0,.003,0],[.168,.008,.168],[.064,.038,.021]]
        emit(groups,top,basis,[rim,soil])
        if serial%3==1:
            # 선반의 앞쪽 접힌 철판과 양쪽 벽 고정쇠
            steel = [.112,.126,.117]
            shelf = [([0,-.189,.154],[1.67,.045,.018],steel)]
            for x in (-.58,.58):
                shelf.extend([([x,-.22,-.008],[.047,.038,.292],steel),
                              ([x,-.265,-.14],[.05,.17,.03],steel)])
            emit(groups,top,basis,shelf)
        radius = .087+.043*abs(np.sin(top[0]*19+top[2]))
        sprout(groups,top[0],top[1]+.011,top[2],radius)
    print('[town12] 현관 화분',pots,'창가 화분',len(starts))
    return keep


def sprout(groups,x,y,z,radius):
    rng = np.random.default_rng(int(abs(x*793+z*372)))
    a = np.arange(18)*2.39996+rng.uniform(0,6)
    axis = np.stack((np.cos(a),np.zeros(len(a)),np.sin(a)),axis=1)
    up = np.array([0,1,0])
    root = np.tile([x,y-.016,z],(len(a),1))
    factor = rng.uniform(.42,1.32,(len(a),1))
    # 화분 가장자리의 긴 잎은 처지고 중심부의 새잎은 선다. 양면을 따로 감아 뒷면도 빛을 받는다.
    middle = root+radius*(axis*factor*.57+up*(2.12-factor))
    tip = root+radius*(axis*factor*1.18+up*(2.98-factor*1.86))
    side = np.cross(axis,up)*radius*rng.uniform(.11,.27,(len(a),1))
    ridge = middle+up*radius*.085
    points = np.stack([root,middle-side,ridge,middle+side,tip],axis=1)
    faces = np.array([[0,1,2],[0,2,3],[1,4,2],[2,4,3]])
    faces = np.vstack((faces,faces[:,::-1]))
    q = points[:,faces]
    normal = np.cross(q[:,:,1]-q[:,:,0],q[:,:,2]-q[:,:,0])
    normal /= np.maximum(1e-8,np.linalg.norm(normal,axis=2,keepdims=True))
    normal = normal*np.sign(normal[:,:,1:2])+.52*up
    n = (normal/np.linalg.norm(normal,axis=2,keepdims=True)).reshape(-1,3).repeat(3,axis=0)
    p = q.reshape(-1,3)
    tint = rng.uniform(.68,1.29,(len(a),1))*rng.choice([[.097,.21,.049],[.057,.16,.066],[.154,.24,.073]])
    color = tint.repeat(faces.size,axis=0)*np.tile(np.array([.19,.68,.94,.72,1.24])[faces.ravel()],len(a))[:,None]
    verts = np.column_stack([p,n,np.zeros((len(p),2)),color])
    groups[(int(x//48),int(z//48),'Detail')].append((verts.astype('f'),np.arange(len(p))))


def emit(groups,origin,axes,parts,finishes=None):
    # 색별로 노드를 늘리지 않고 기존 근경 묶음에 더한다.
    centers,size,tints = map(np.asarray,zip(*parts))
    local = centers[:,None]+size[:,None]*CORNERS
    vertices = local@axes+origin
    p = vertices[:,FACES].reshape(-1,3)
    n = np.tile((NORMALS@axes).repeat(4,axis=0),(len(parts),1))
    uv = np.zeros((len(p),2))
    kind = 'Detail'
    if finishes is not None:
        kind = 'Entry'
        uv = local[:,FACES,:2].reshape(-1,2).copy()
        uv[:,0] += np.repeat(finishes,20)*4.
    v = np.column_stack([p,n,uv,tints.repeat(20,axis=0)])
    idx = np.arange(0,len(p),4)[:,None]+[0,1,2,0,2,3]
    key = np.floor(origin[[0,2]]/48).astype(int)
    groups[(*key,kind)].append((v.astype('f'),idx.ravel()))


def solids(groups,origin,axes,parts,kind='Shrine'):
    key = np.floor(origin[[0,2]]/48).astype(int)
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
    groups[(*key,kind)].append((v.astype('f'),idx.ravel()))


# 골목의 계단 쪽으로 열린 두 현관. 문 기준점, 바깥 방향, 옆 이동, 높이, 발판 깊이, 기초 하단.
HILLSIDE = [
    ([348.72409,22.,-250.05988],[.99997777,0,.00667316],0.,.452,.61,20.75),
    ([168.92937,31.,-188.97044],[.87992013,0,-.47512168],.242,.16,1.18,26.58),
]


def hillside_doors(name,pos,tri):
    if name not in ('H_door','H_frame','H_sash','H_glass_frost','H_sill','H_plate','H_found'):
        return pos
    result = pos.copy()
    for origin,front,side,rise,_,_ in HILLSIDE:
        lateral = np.cross([0,1,0],front)
        near = np.flatnonzero((abs(pos[:,0]-origin[0])<1.2)&(abs(pos[:,2]-origin[2])<1.2))
        if not len(near):
            continue
        faces = tri[np.isin(tri[:,0],near)]
        # 창틀이 문 옆에 걸쳐도 창문 쪽 면은 남긴다. 문 아래 얇은 기초판도 함께 이동.
        local = (pos[faces]-origin)@np.stack([lateral,[0,1,0],front]).T
        x,y,z = local.transpose(2,0,1)
        if name=='H_found':
            hit = (abs(y+.02)<.001)&(abs(x)<1.01)
        else:
            hit = (y>-.01)&(y<2.02)&(abs(x)<.835)
        ids = np.unique(faces[(hit&(abs(z)<.06)).all(1)])
        result[ids] += lateral*side+[0,rise,0]
    return result


def hillside_pads():
    from thresholds import slab
    for index,(origin,front,side,rise,depth,low) in enumerate(HILLSIDE):
        at = origin+np.cross([0,1,0],front)*side
        # B2232 옆문은 열두 번째 단까지 넓히고 윗단 밑도 틈 없이 받친다.
        left = -1.67 if index==1 else -.91
        yield slab(at,front,left,.91,-.12,depth,rise-.032,origin[1]+rise-.032-low)

    # B2117의 비스듬한 기존 계단 안쪽과 기초 사이의 틈을 계단 밑에서 닫는다.
    yield slab([0,0,0],[0,0,1],348.53,349.44,-251.83,-250.80,22.398,1.75)
    yield slab([0,0,0],[0,0,1],348.57,349.45,-249.32,-248.48,22.017,1.42)


def porch_guard():
    # B2232의 돌담 쪽 두 변만 막는다. 발판과 같은 기준으로 난간 기둥과 충돌선을 잡는다.
    from thresholds import axes
    origin,front,side,rise,depth,_ = HILLSIDE[1]
    return [(origin+np.array([side+x,rise-.032,d])@axes(front)).round(5).tolist()
            for x,d in [(-1.61,.082),(-1.61,depth-.09),(-1.52,depth-.09)]]
