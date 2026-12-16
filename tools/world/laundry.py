"""기존 2층 창밖 장대에 접어 넌 수건. 양쪽 자락과 윗단을 한 겹으로 잇는다."""
import numpy as np

PALETTE = np.array([[.88,.85,.76],[.62,.74,.77],[.43,.56,.64],[.78,.56,.48],
                    [.66,.72,.61],[.89,.89,.85],[.83,.74,.54]])**2.2


def laundry(groups, pos, normals, triangles):
    count = 0
    up = np.array([0.,1.,0.])
    for ids in triangles.reshape(-1,6):
        a,b,c = pos[ids[:3]]
        # house_dress의 폭 1.65 m 창에 붙는 장대만 사용한다.
        length = np.linalg.norm(b-a)
        if abs(length-2.25)>.001 or abs(c[1]-a[1]-.03)>.001:
            continue
        normal = normals[ids[0]]
        tangent = (b-a)/length
        center = (a+b)*.5
        seed = int(np.rint(center*100) @ [31,103,59]) % 2**32
        rng = np.random.default_rng(seed)
        # B2248의 능선 쪽에서 보이는 두 장대. 윗창에는 큰 수건을 나란히 넌다.
        upper = np.linalg.norm(center-[15.689,49.7,-141.795])<.02
        east = np.linalg.norm(center-[24.402,46.9,-146.888])<.02
        if rng.random()>.37 and not (upper or east):
            continue
        count += 1
        key = np.floor(center[[0,2]]/48).astype(int)
        pieces = groups[(*key,'Laundry')]
        lengths = rng.uniform(.33,.51,rng.integers(2,4))
        if upper:
            lengths = np.array([.62,.54,.46])
        offset = (length-lengths.sum()-.075*(len(lengths)-1))/2
        for i,width in enumerate(lengths):
            tint = PALETTE[rng.integers(len(PALETTE))]
            stripe = rng.random()<.45
            drop = rng.uniform(.43,.75)
            if upper or east:
                tint = PALETTE[([0,2,4] if upper else [1,5,3])[i]]
                stripe = i!=1
                drop = [.95,.66,.78][i] if upper else drop
            phase = rng.uniform(0,6.28)
            u = np.linspace(0,1,7)
            # 3 cm 장대의 뒷면에서 앞면으로 감싸고 밑단에만 가는 줄을 넣는다.
            back = drop*rng.uniform(.58,.95)
            rows = [(-.04,back),(-.036,.03),(-.036,0),(.006,0),(.006,.03),
                    (.014,drop-.09),(.015,drop-.064),(.016,drop-.05),(.017,drop-.04),(.018,drop)]
            bands = []
            for depth,down in rows:
                sway = (np.sin(u*13+phase)*.016+.035*u)*down/drop
                hem = down*(1+.035*np.cos(u*6+phase))
                bands.append(a+(offset+u[:,None]*width)*tangent+(depth+sway[:,None])*normal+(.036-hem[:,None])*up)
            if not stripe:
                bands = bands[:5]+bands[-1:]
            xyz = np.array(bands).reshape(-1,3)
            # 앞뒤가 만나는 접힌 부분은 고정하고 아래로 내려갈수록 변위를 늘린다.
            # 같은 높이의 두 자락은 같은 바람을 받도록 장대 위 기준점을 함께 기록한다.
            weight = np.maximum(0.,a[1]-xyz[:,1]-.004)**2
            wind = np.column_stack([weight,np.full(len(xyz),center[0]*.83+center[2]*.42)])
            cells = np.arange(len(xyz)).reshape(len(bands),len(u))[:-1,:-1].ravel()
            faces = (cells[:,None]+[0,1,len(u)+1,0,len(u)+1,len(u)]).reshape(-1,3)
            colors = np.tile(tint,(len(faces),1))
            if stripe:
                colors[np.isin(faces[:,0]//len(u),[5,7])] *= .42
            for order in (faces,faces[:,::-1]):
                p = xyz[order]
                n = np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
                n /= np.linalg.norm(n,axis=1,keepdims=True)
                # 자락 내부 정점을 공유하고 접힌 윗단은 따로 음영 처리한다.
                side = np.sign(n @ normal)
                side[np.abs(n[:,1])>.9] = 0
                flat = order.ravel()
                unique, remap = np.unique(flat+(side.repeat(3).astype(int)+1)*len(xyz),return_inverse=True)
                smooth = np.zeros((len(unique),3))
                np.add.at(smooth,remap.ravel(),n.repeat(3,axis=0))
                smooth /= np.maximum(np.linalg.norm(smooth,axis=1,keepdims=True),1.e-6)
                verts = np.column_stack([xyz[flat],smooth[remap.ravel()],
                                         wind[flat],colors.repeat(3,axis=0)])
                pieces.append((verts.astype('f'),np.arange(len(verts))))
            offset += width+.075
    print('[town12] 빨래를 넌 창',count)
