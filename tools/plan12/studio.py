"""B2373 사진관의 비스듬한 전면을 따라 간판 벽을 세우고 박공을 실제 윤곽에서 자른다."""
import json
from collections import defaultdict
import numpy as np
from shapely import constrained_delaunay_triangles
from shapely.geometry import Polygon, LineString
from shapely.geometry.polygon import orient
from shapely.ops import split


def studio(path, parts):
    world = json.loads(path.with_name('world_v11.json').read_text())
    house = next(h for h in world['houses'] if h['id']=='B2373')
    base = house['z']+.15+2*3.3
    poly = orient(Polygon(house['poly']))
    lo,bot,hi,top = poly.bounds
    shops = [h for h in world['houses'] if h['id'] in ('B2491','B2492')]
    for name,rgb,v,n,uv,t in parts:
        # 육교 발치의 가게·창고는 회전 사각형으로 덮인 옛 지붕과 박공만 걷는다.
        if name in ('H_roof_tin','H_wall_mortar_a'):
            x,h,y = v[t].mean(1).T
            t = t[~((x>252)&(x<266)&(-y>72)&(-y<85)&(h>5.9))]
        if name in ('H_parapet','H_wall_mortar_a','H_wall_tile','H_roof_metal_brown'):
            p = v[t]
            x,h,y = p.mean(1).T
            old = ((x>lo-1)&(x<hi+1)&(-y>bot-1)&(-y<top+1)&(p[:,:,1].min(1)>base-.22))
            t = t[~old]
        if name=='BG_roof_red':
            # 여관 별채의 우진각 지붕은 외피만 있다. 실제 네 처마 끝 사이를 두께 있는 반자로 닫는다.
            wing = next(h for h in world['houses'] if h['id']=='B2282')
            level = wing['z']+3.6
            corners = np.unique(v[np.isclose(v[:,1],level)],axis=0)
            if len(corners)!=4:
                raise ValueError('여관 별채 처마 꼭짓점 확인 필요')
            center = corners.mean(0)
            ring = corners[np.argsort(np.arctan2(corners[:,2]-center[2],corners[:,0]-center[0]))]
            board = np.vstack([ring,ring-[0,.146,0]])
            faces = [[0,2,1],[0,3,2],[4,5,6],[4,6,7]]
            for i in range(4):
                j = (i+1)%4
                faces.extend([[i,j,j+4],[i,j+4,i+4]])
            tri = board[faces]
            normal = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
            normal /= np.linalg.norm(normal,axis=1)[:,None]
            points = tri.reshape(-1,3).astype('f')
            yield 'Eaves12',[.30,.246,.214],points,normal.repeat(3,axis=0).astype('f'),points[:,::2],np.arange(len(points)).reshape(-1,3)
        if len(t):
            yield name,rgb,v,n,uv,t

    for shop in shops:
        height = shop['z']+.2+(5.4 if shop['id']=='B2492' else 2.4)
        yield from gable(orient(Polygon(shop['poly'])),height,False)
    yield from gable(poly,base,True)


def gable(poly,base,sign):
    # 용마루는 긴 옆벽과 평행하게 두고 전면 양 끝은 벽 모서리에 고정한다.
    points = np.array(poly.exterior.coords)
    # 선로를 마주한 면을 고른다. 서쪽 짧은 벽도 길가에 있지만 출입문은 긴 사선에 있다.
    street = np.array([168.,55.])
    def frontage(pair):
        a,b = pair
        outward = (b-a)[::-1]*[1,-1]
        return outward @ (street-(a+b)*.5)
    a,b = max(zip(points,points[1:]),key=frontage)
    across = (b-a)/np.linalg.norm(b-a)
    out = across[::-1]*[1,-1]
    direction = np.asarray(poly.minimum_rotated_rectangle.exterior.coords)
    axis = max(np.diff(direction,axis=0),key=np.linalg.norm)
    axis /= np.linalg.norm(axis)
    cross = axis[::-1]*[1,-1]
    center = direction[:4].mean(0)
    radius = max(abs((points-center)@cross))
    def height(p):
        return base+.14+.40*(radius-abs((np.array(p)-center)@cross))
    faces = defaultdict(list)
    def quad(key,a,b,c,d):
        faces[key].extend([(a,b,c),(a,c,d)])
    def solid(g,key,low,high):
        ring = list(orient(g).exterior.coords)
        for p,q in zip(ring,ring[1:]):
            quad(key,(*p,low(p)),(*q,low(q)),(*q,high(q)),(*p,high(p)))
        for tri in constrained_delaunay_triangles(g).geoms:
            xy = list(orient(tri).exterior.coords)[:3]
            faces[key].append([(*p,high(p)) for p in xy])
            faces[key].append([(*p,low(p)) for p in reversed(xy)])
    ridge = LineString([center-axis*30,center+axis*30])
    for side in split(poly,ridge).geoms:
        solid(side,'Gable12',lambda p:base-.015,lambda p:height(p)-.06)
    # 전면 간판 뒤에서 지붕을 끝내 판 가운데로 박공 선이 비치지 않게 한다.
    front = LineString([a-30*across,b+30*across])
    if sign:
        roof = max(split(poly.buffer(.08,join_style=2),front).geoms,key=lambda g:g.area)
    else:
        roof = poly.buffer(.225,join_style=2)
    for side in split(roof,ridge).geoms:
        solid(side,'Metal12',lambda p:height(p)-.08,height)
    def fascia(left,right,back,front,low,high,key):
        shape = Polygon([a+across*x+out*y for x,y in [(left,back),(right,back),(right,front),(left,front)]])
        solid(shape,key,lambda p:base+low,lambda p:base+high)
    width = np.linalg.norm(b-a)
    if sign:
        fascia(0,width,-.14,.055,-.17,2.18,'Board12')
        fascia(-.04,width+.04,-.19,.11,2.18,2.26,'Metal12')
        fascia(-.015,width+.015,.05,.105,-.19,-.11,'Metal12')
        for x in np.linspace(.08,width-.08,7):
            fascia(x-.019,x+.019,.05,.078,-.1,2.18,'Rib12')
    colors = dict(Gable12=[.62,.56,.46],Metal12=[.29,.25,.23],Board12=[.68,.57,.43],Rib12=[.53,.43,.33])
    for key,rows in faces.items():
        p = np.asarray(rows,dtype='f')[:,:,[0,2,1]]
        p[:,:,2] *= -1
        normal = np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        length = np.linalg.norm(normal,axis=1)
        ok = length>1e-6
        verts = p[ok].reshape(-1,3)
        normals = (normal[ok]/length[ok,None]).repeat(3,axis=0)
        name = 'H_roof_metal_brown' if key=='Metal12' and not sign else key
        yield name,colors[key],verts,normals,verts[:,[0,2]],np.arange(len(verts)).reshape(-1,3)
