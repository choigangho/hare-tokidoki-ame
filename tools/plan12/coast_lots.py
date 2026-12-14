"""지도 바깥 건물은 국토지리원 건물 윤곽의 최소 회전 사각형으로 줄여 보관한다."""
import sys
import subprocess
from pathlib import Path
import numpy as np
import mapbox_vector_tile
from pyproj import Transformer
from shapely.geometry import Polygon
from shapely.ops import unary_union

def lots(cache):
    cache.mkdir(exist_ok=True, parents=True)
    tr = Transformer.from_crs(4326,6671,always_xy=True)
    xs,ys = tr.transform([133.19,133.209]*2,[34.402]*2+[34.4145]*2)
    ox,oy = min(xs)+280,min(ys)+360
    lon,lat = tr.transform(np.array([-850,1160])+ox,np.array([-1250,380])+oy,direction='INVERSE')
    x0,x1 = ((lon+180)/360*65536).astype(int)
    y1,y0 = ((1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)*32768).astype(int)
    outlines,edges = [],[]
    for j in range(y0,y1+1):
        for i in range(x0,x1+1):
            path = cache/f'bv16-{i}-{j}.pbf'
            if not path.exists():
                url = f'https://cyberjapandata.gsi.go.jp/xyz/experimental_bvmap/16/{i}/{j}.pbf'
                subprocess.run(['curl','-fsS','--retry','2','--max-time','25','-o',path,url],check=True)
            data = mapbox_vector_tile.decode(path.read_bytes()).get('building')
            if not data:
                continue
            for f in data['features']:
                g = f['geometry']
                if g['type'] not in ('Polygon','MultiPolygon'):
                    continue
                for part in [g['coordinates']] if g['type']=='Polygon' else g['coordinates']:
                    ring = np.asarray(part[0])/data['extent']
                    u,v = ring.T
                    lon = (i+u)/65536*360-180
                    lat = np.degrees(np.arctan(np.sinh(np.pi*(1-(j+1-v)/32768))))
                    x,y = tr.transform(lon,lat)
                    p = Polygon(np.c_[x-ox,y-oy]).buffer(0)
                    if p.is_empty:
                        continue
                    if ring.min()<=0 or ring.max()>=1:
                        edges.append(p)
                    else:
                        outlines.append(p)
    if edges:
        joined = unary_union(edges)
        outlines.extend(getattr(joined,'geoms',[joined]))
    rows = []
    for p in outlines:
        if p.area<24:
            continue
        left,bottom,right,top = p.bounds
        if left<380 and right>-40 and bottom<340 and top>-40:
            continue
        corners = np.array(p.minimum_rotated_rectangle.exterior.coords)[:4]
        center = corners.mean(0)
        if np.linalg.norm(center-[160,30])>1330:
            continue
        u,v = corners[1]-corners[0],corners[2]-corners[1]
        if np.linalg.norm(u)<np.linalg.norm(v):
            u,v = v,u
        rows.append(np.r_[center,u,np.linalg.norm(v),p.area])
    print('[town12] 바깥 건물',len(rows))
    np.savez_compressed(Path(__file__).parent/'data/coast_lots.npz',lots=np.array(rows,dtype='f'))

if __name__=='__main__':
    lots(Path(sys.argv[1]))
