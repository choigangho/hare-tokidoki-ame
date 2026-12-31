"""Continuous south pavement under the N247 bridge and across the N207 alley."""
import numpy as np
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join67' not in by:return
    for key in ('join67','road75:1'):
        g.edges.remove(by[key])
        g.omit.append([key,'N207 골목 어귀의 짧은 겹침을 보도와 교차면에 통합'])
    alley=by['road75:0']['rows']
    corner=alley[-1][:3]
    node=by['road75:0']['nodes'][1]
    cross=by['road75:2']
    source='field: GSI 2201 + N207/219/229/247, OSM 1463673882; sidewalk offset and grade estimated'
    def guide(e,points,end,owner):
        pts=np.array(points)
        tangents=np.gradient(pts[:,:2],axis=0)
        normals=tangents[:,::-1]*[-1,1]*.47/np.linalg.norm(tangents,axis=1)[:,None]
        e.update(rows=[section(p[:2]+n,p[:2]-n,p[2]) for p,n in zip(pts,normals)],
                 nodes=[node,end],keep_sections=True,estimated=True,source=source,on_paving=owner)
    guide(cross,[corner,cross['rows'][-1][:3]],cross['nodes'][1],cross['id'])
    west=by['w1463673882-3']
    guide(by['w1463673882-2'],[corner,[295.06,106.86,4.002],[286,101.39,3.89],
          [276,95.25,3.75],[266.8,89.65,3.626],[264.45,88.06,3.59],
          west['rows'][0][:3]],west['nodes'][0],'road71')


def fit(edges):
    by={e['id']:e for e in edges}
    if by.get('w1463673882-2',{}).get('on_paving')!='road71':return
    west,east,south,cross=[by[k] for k in ('road71','road74','road75:0','road75:2')]
    # Keep both adjacent intersection cuts exactly. The railway bends
    # later than the shop fronts. Do not copy one tangent to both sides.
    rows=west['rows'][:2]
    for a,b,z in [
            ((255.72,98.506),(264.40,86.67),3.606),
            ((259.81,101.23),(268.34,89.094),3.664),
            ((275.77,111.85),(283.81,98.611),3.895),
            ((277.24,112.8),(285.24,99.49),3.916),
            ((278.58,113.57),(286.63,100.345),3.936),
            ((280.1,114.47),(288.13,101.27),3.956),
            ((286.86,117.92),(294.74,105.34),4.012)]:
        rows.append(section(a,b,z))
    hub=cross['rows'][-1][:3]
    def cut(e,r):
        e.update(rows=r+[e['rows'][-1]],shared_end=True,source=cross['source'],estimated=True)
        for k in ('rounded_corners','measured_sections','survey_sections'):
            e.pop(k,None)
    cut(west,rows)
    cut(east,[r for r in east['rows'] if r[0]>=299.60])
    cut(south,[r for r in south['rows'] if r[1]<106.5]+[section((296.26,106.27),(299.57,108.14),3.982)])
    south['source']+=' / N263 N273 N279 N265 door, passage behind estimated'
    ring=[]
    for e in (west,south,east):
        lip=e['rows'][-2]
        ring.extend([lip[3:5]+[lip[2]],lip[5:7]+[lip[2]]])
    cross.update(paving=ring,paving_sides=[1,3,5],paving_center=hub)
