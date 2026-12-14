"""바깥 10 m 표고와 건물 방향을 낮은 해상도의 원경으로 묶는다. 좌표는 v11과 같다."""
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.ndimage import map_coordinates

DATA = Path(__file__).parent/'data'


def coast(build_glb, dest):
    grid = np.load(DATA/'coast.npz')
    x,y = grid['x'],grid['y']
    heights = grid['h'].astype(float)*.1
    rng = np.random.default_rng(332)
    groups = defaultdict(list)

    def mesh(p, triangles, tint, uv=None):
        tri = p[triangles]
        norm = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
        norm /= np.maximum(1.e-8,np.linalg.norm(norm,axis=1)[:,None])
        key = np.floor(tri.mean(1)[:,[0,2]]/420).astype(int)
        code = key[:,0]*100+key[:,1]
        order = np.argsort(code)
        for ids in np.split(order,np.flatnonzero(np.diff(code[order]))+1):
            if not len(ids):
                continue
            pts = tri[ids].reshape(-1,3)
            colors = tint[triangles[ids]].reshape(-1,3)
            coords = np.zeros((len(pts),2)) if uv is None else uv[triangles[ids]].reshape(-1,2)
            verts = np.column_stack((pts,norm[ids].repeat(3,axis=0),coords,colors**2.2))
            groups[(*key[ids[0]],'Coast')].append((verts.astype('f'),np.arange(len(verts))))

    # 원래 DEM 경계에서 연장한 빈 바탕과 겹치지 않도록 이음부를 서서히 낮춘다.
    xx,yy = np.meshgrid(x,y)
    outside = np.maximum.reduce([-40-xx,xx-380,-40-yy,yy-340])
    z = heights.copy()
    z -= 4*np.clip(1-outside/45,0,1)
    z += np.clip((z-12)/23,0,1)*rng.uniform(0,3,z.shape)
    p = np.stack([xx,z,-yy],axis=-1).reshape(-1,3)
    trees = np.clip((heights-6)/18,0,1)[...,None]
    tint = np.array([.57,.539,.46])*(1-trees)+np.array([.225,.352,.265])*trees
    tint += rng.normal(0,.024,heights.shape)[...,None]
    idx = np.arange(z.size).reshape(z.shape)[:-1,:-1].ravel()
    tris = (idx[:,None]+[0,1,len(x)+1,0,len(x)+1,len(x)]).reshape(-1,3)
    valid = (outside.ravel()[tris].max(1)>0)&(z.ravel()[tris].max(1)>0)
    mesh(p,tris[valid],tint.reshape(-1,3))

    lots = np.load(DATA/'coast_lots.npz')['lots']
    x0,y0,ux,uy,width,area = lots.T
    height = map_coordinates(heights,[(y0-y[0])/10,(x0-x[0])/10],order=1)
    origin = np.column_stack([x0,height,-y0])
    u = np.column_stack([ux,np.zeros(len(ux)),-uy])*.46
    v = np.cross(u,[0,1,0])*((width*.46)/np.linalg.norm(u,axis=1))[:,None]
    scale = np.sqrt(np.clip(area/(np.hypot(ux,uy)*width),.38,1))[:,None]
    u *= scale
    v *= scale
    floors = rng.choice([1,2,3],len(lots),p=[.18,.72,.10])
    tall = (area>210)&(height<14)&(rng.random(len(lots))<.43)
    floors[tall] = rng.integers(3,7,tall.sum())
    up = np.array([0,1,0])
    eave = origin+(floors*2.85+.32)[:,None]*up
    ridge = eave+np.where((area<230)&(floors<3),np.minimum(width*.185,2.8),0)[:,None]*up
    corner = np.stack([-u-v,u-v,u+v,-u+v],axis=1)
    verts = np.concatenate([(origin-7*up)[:,None]+corner,eave[:,None]+corner,
                            (ridge-u)[:,None],(ridge+u)[:,None]],axis=1)
    # 모두 밖을 향한 면. 윗면 4개와 박공, 지붕 없는 건물도 같은 구조를 쓴다.
    faces = [[0,4,5],[0,5,1],[1,5,6],[1,6,2],[2,6,7],[2,7,3],[3,7,4],[3,4,0],
             [5,9,6],[7,8,4],[4,8,9],[4,9,5],[8,7,6],[8,6,9]]
    palette = np.array([[.83,.78,.67],[.78,.77,.72],[.58,.53,.49],[.55,.46,.37],[.75,.71,.62]])
    walls = palette[rng.integers(0,len(palette),len(lots))]
    roofs = np.array([[.32,.35,.37],[.41,.43,.44],[.36,.32,.29],[.51,.34,.27]])[rng.integers(0,4,len(lots))]
    roofs[floors>2] = [.67,.65,.60]
    # 정점마다 벽·지붕 구분과 처마에서 내려온 거리를 기록한다.
    uv = np.zeros((len(lots),10,2))
    uv[:,:,1] = eave[:,None,1]-verts[:,:,1]
    for kind,(subset,colors) in enumerate([(faces[:10],walls),(faces[10:],roofs)],1):
        uv[:,:,0] = kind
        indices = (np.arange(len(lots))[:,None,None]*10+subset).reshape(-1,3)
        mesh(verts.reshape(-1,3),indices,colors.repeat(10,axis=0),uv.reshape(-1,2))
    build_glb(dest,groups)


if __name__=='__main__':
    from bake import build_glb,OUT
    coast(build_glb,OUT/'Coast.glb')
