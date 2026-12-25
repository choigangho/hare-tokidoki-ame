"""N288 서쪽. H270 P-25의 판독점과 눈높이 가정으로 길 양쪽을 따로 투영."""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parents[2]/'tools/validation'))
import photo_measure as pm

cache = Path.home()/'.cache/onomichi'
photo = cache/'photos/N288_h270_p-25.jpg'
pixels = [[136,630],[216,510],[281,390],[331,296],[346,248],[378,223],[440,190],
          [467,550],[427,440],[403,346],[399,291],[421,242],[459,192]]
def measure():
    rays = pm.rays(pixels, 246)
    return tuple(pm.ground(rays, 1.6, [-slope, 0])+[93.55,29.60,-72.09]
                 for slope in (.10,.16,.20))

if __name__ == '__main__':
    points = pm.cached('f6-west',pm.signature([photo,Path(__file__),Path(pm.__file__)]),
                       measure,cache/'measures')
    print(np.round(points[1],2))
    for x in (92.04,91.36,90.37,89.37):
        widths = []
        for cloud in points:
            def z_at(edge):
                return np.interp(x, edge[::-1,0], edge[::-1,2])
            widths.append(z_at(cloud[:7])-z_at(cloud[7:]))
        print(f'x={x:.2f}m · 기울기 10/16/20%의 Z 단면 폭',np.round(widths,2))
