"""N288 H135 석축, 판자 울타리와 전주 밑동을 골목 좌표로 환산한다."""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parents[2]/'tools/validation'))
import photo_measure as pm

cache = Path.home()/'.cache/onomichi'
photos = [cache/f'photos/N288_h135_p{p}.jpg' for p in ('+00','-25')]
def measure():
    rays = np.vstack([pm.rays([[125,615],[151,530],[150,467],[147,414],[290,620],[235,532],[211,475],[181,414]],111,0),
                      pm.rays([[165,490],[161,405],[169,330],[161,289],[150,269],
                               [405,625],[319,463],[269,378],[216,311],[185,272]],111)])
    out = []
    for grade in (.06,.1,.14):
        xyz = pm.ground(rays,1.6,[-grade,0])+[93.55,29.6,-72.09]
        axis = np.array([-5.93,1.38])/np.hypot(5.93,1.38)
        out.append((xyz[:,[0,2]]-[101.51,-71.88]) @ np.array([axis,[-axis[1],axis[0]]]).T)
    return tuple(out)

if __name__=='__main__':
    estimates = pm.cached('f6-southeast',pm.signature(photos+[Path(__file__),Path(pm.__file__)]),measure,cache/'measures')
    print(np.round(np.hstack(estimates),2))
