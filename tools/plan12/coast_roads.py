"""coast_lots와 같은 국토지리원 벡터 타일 캐시에서 서쪽 원경의 도로선을 뽑는다."""
from pathlib import Path
import sys

import mapbox_vector_tile
import numpy as np
from PIL import Image, ImageDraw
from pyproj import Transformer


def roads(cache):
    tr = Transformer.from_crs(4326,6671,always_xy=True)
    xs,ys = tr.transform([133.19,133.209]*2,[34.402]*2+[34.4145]*2)
    ox,oy = min(xs)+280,min(ys)+360
    # 동쪽 -512~0 m, 북쪽 384~0 m. 선을 25cm 간격으로 그려 절반으로 축소한다.
    image = Image.new('L',(2048,1536))
    draw = ImageDraw.Draw(image)
    for path in sorted(cache.glob('bv16-*-*.pbf')):
        i,j = map(int,path.stem.split('-')[1:])
        layer = mapbox_vector_tile.decode(path.read_bytes()).get('road')
        if not layer:
            continue
        for feature in layer['features']:
            code = feature['properties'].get('ftCode')
            if code not in (2201,2221,2223):
                continue
            geom = feature['geometry']
            lines = geom['coordinates']
            for line in [lines] if geom['type']=='LineString' else lines:
                u,v = np.asarray(line).T/layer['extent']
                lon = (i+u)/65536*360-180
                lat = np.degrees(np.arctan(np.sinh(np.pi*(1-(j+1-v)/32768))))
                x,y = tr.transform(lon,lat)
                pts = np.stack([x-ox+512,384-(y-oy)],axis=1)*4
                draw.line(list(map(tuple,pts)),fill=255,width=10 if code==2201 else 6,joint='curve')
    mask = np.asarray(image.resize((1024,768),Image.Resampling.BOX))
    if not mask.any():
        raise ValueError('서쪽 도로 타일 누락')
    np.savez_compressed(Path(__file__).parent/'data/coast_roads.npz',roads=mask)


if __name__=='__main__':
    roads(Path(sys.argv[1]))
