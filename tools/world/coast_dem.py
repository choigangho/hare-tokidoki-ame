"""국토지리원 표고 타일을 v11 좌표의 10 m 격자로 변환. 원경 자료를 갱신할 때만 실행한다."""
from pathlib import Path
import subprocess
import sys
import numpy as np
from PIL import Image
from pyproj import Transformer
from scipy.ndimage import map_coordinates

HERE = Path(__file__).parent
DATA = HERE/'data'/'coast.npz'


def fetch(cache):
    cache.mkdir(exist_ok=True,parents=True)
    # tools/realtown/onomichi/config.json (00b0024), plan11/base.py BOX_B
    tr = Transformer.from_crs(4326,6671,always_xy=True)
    xs,ys = tr.transform([133.19,133.209]*2,[34.402]*2+[34.4145]*2)
    x,y = np.meshgrid(np.arange(-2100,2451,10),np.arange(-2200,1401,10))
    lon,lat = tr.transform(x+min(xs)+280,y+min(ys)+360,direction='INVERSE')
    scale = 256*2**14
    px = (lon+180)/360*scale-.5
    py = (1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)/2*scale-.5
    ix,iy = int(px.min()//256),int(py.min()//256)
    nx,ny = int((px.max()+1)//256)-ix+1,int((py.max()+1)//256)-iy+1
    grid = np.zeros((ny*256,nx*256),'f')
    for j in range(ny):
        for i in range(nx):
            path = cache/f'dem14-{ix+i}-{iy+j}.png'
            if not path.exists():
                url = f'https://cyberjapandata.gsi.go.jp/xyz/dem_png/14/{ix+i}/{iy+j}.png'
                subprocess.run(['curl','-fsS','--retry','2','--max-time','25','-o',path,url],check=True)
            rgb = np.asarray(Image.open(path).convert('RGB'),dtype=int)
            z = rgb @ [65536,256,1]
            z[z==8388608] = -200
            z[z>8388608] -= 16777216
            grid[j*256:j*256+256,i*256:i*256+256] = z*.01
    h = map_coordinates(grid,[py-iy*256,px-ix*256],order=1)
    ref = np.load(HERE.parent/'terrain/data/base_dem.npz')['H'][::10,::10]
    delta = abs(h[216:255,206:249]-ref)
    print('[town12] 10m 표고와 기존 자료 높이 차이 중앙값',np.median(delta),'m')
    if np.median(delta)>3:
        raise ValueError('지도 좌표 확인 필요')
    DATA.parent.mkdir(exist_ok=True)
    np.savez_compressed(DATA,h=np.rint(h*10).astype('<i2'),x=x[0],y=y[:,0])


if __name__=='__main__':
    fetch(Path(sys.argv[1]))
