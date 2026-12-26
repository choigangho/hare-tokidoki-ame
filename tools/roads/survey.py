"""Local GSI survey. Keep all imagery outside the checkout."""
import json, subprocess, math
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import map_coordinates
from shapely.geometry import LineString, Polygon, box
from shapely import get_parts
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'tools/terrain/data'
EAST=ROOT/'tools/world/data/east_pagoda'
def read(p): return json.loads(p.read_text())
base=read(DATA/'base.json')
gsi=read(DATA/'gsi.json')['road']
l2=read(DATA/'lanes_l2.json')
net=read(DATA/'lane_net.json')['edges']
east=read(EAST/'features.json')
dem=np.load(DATA/'base_dem1.npz')['H']
de=np.load(EAST/'dem.npz')['h']*.01
# No-data cells inside the mountain are encoded as sea level in dem.npz.
# Only fill inland holes, never the harbour.
from scipy.ndimage import distance_transform_edt
inland=(de==0)&(np.indices(de.shape)[0]>340)&(np.indices(de.shape)[1]<340)
nearest=distance_transform_edt(inland,return_distances=False,return_indices=True)
de[inland]=de[tuple(nearest[:,inland])]
# EPSG 6671, GRS80 transverse Mercator series near zone III
def plane(lon,lat):
    f=1/298.257222101
    e=f*(2-f)
    def m(p):
        return ((1-e/4-3*e**2/64-5*e**3/256)*p-(3*e/8+3*e**2/32+45*e**3/1024)*np.sin(2*p)+(15*e**2/256+45*e**3/1024)*np.sin(4*p)-35*e**3/3072*np.sin(6*p))
    p=np.radians(lat)
    c=np.cos(p)
    t=np.tan(p)**2
    b=e/(1-e)*c*c
    a=c*np.radians(lon-132+(-1/6))
    r=6378137*.9999
    n=r/np.sqrt(1-e*np.sin(p)**2)
    return (n*(a+(1-t+b)*a**3/6+(5-18*t+t*t+72*b-58*e/(1-e))*a**5/120)-94351.173,
            r*(m(p)-m(np.radians(36)))+n*np.tan(p)*(a*a/2+(5-t+9*b+4*b*b)*a**4/24+(61-58*t+t*t)*a**6/720)+176436.495)
def tile(x,y,z):
    lon,lat=133.193458,34.405046
    for _ in range(6):
        u,v=plane(lon,lat)
        lon,lat=lon+(x-u)/91950,lat+(y-v)/110950
    return (lon+180)/360*2**z,(1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)*2**(z-1)
def private_dir(cache):
    cache=cache.expanduser().resolve()
    if cache==ROOT or ROOT in cache.parents:
        raise ValueError('항공사진은 저장소 바깥에서만 다룹니다')
    cache.mkdir(parents=True,exist_ok=True)
    return cache

def fetch(cache,layer,z,i,j,ext):
    cache=private_dir(cache)
    path=cache/f'{layer}_{z}_{i}_{j}.{ext}'
    if not path.exists():
        url=f'https://cyberjapandata.gsi.go.jp/xyz/{layer}/{z}/{i}/{j}.{ext}'
        tmp=path.with_suffix('.part')
        subprocess.run(['curl','-fsSL','--max-time','35','--retry','2','-o',str(tmp),url],check=True)
        tmp.replace(path)
    return path
world=read(ROOT/'game/assets/map/world_v11.json')
def load_south(cache):
    """Supply y=-56..-41, just outside the main DEM."""
    global dem
    if dem.shape[0]>381:return
    xx,yy=np.meshgrid(np.arange(-40,381),np.arange(-56,-40))
    x,y=np.array(tile(xx,yy,17))*256
    z=np.full_like(x,np.nan)
    for i in range(int(x.min()//256),int(x.max()//256)+1):
        for j in range(int(y.min()//256),int(y.max()//256)+1):
            path=fetch(cache,'dem1a_png',17,i,j,'png')
            a=np.asarray(Image.open(path).convert('RGB'),dtype=np.int64)
            h=a[:,:,0]*65536+a[:,:,1]*256+a[:,:,2]
            mask=(x//256==i)&(y//256==j)
            v=h[(y[mask]%256).astype(int),(x[mask]%256).astype(int)]
            z[mask]=np.where(v==8388608,np.nan,np.where(v<8388608,v,v-16777216)*.01)
    dem=np.vstack((z,dem))

def terrain(x,y):
    args=dict(order=1,mode='constant',cval=np.nan)
    return np.where((x>=370)&(y>=100),map_coordinates(de,[y-100,x-370],**args),map_coordinates(dem,[y+dem.shape[0]-341,x+40],**args))
def photo(cache,X,Y,S):
    xx,yy=np.meshgrid(X+(np.arange(S)+.5)*100/S,Y+100-(np.arange(S)+.5)*100/S)
    # tile transform is affine to a fraction of a pixel over 100 m
    o=np.array(tile(X,Y,18))
    u,v=(o[:,None,None]+np.subtract(tile(X+100,Y,18),o)[:,None,None]*(xx-X)/100+np.subtract(tile(X,Y+100,18),o)[:,None,None]*(yy-Y)/100)
    i,j=int(u.min()),int(v.min())
    grid=np.vstack([np.hstack([np.asarray(Image.open(fetch(cache,'seamlessphoto',18,x,y,'jpg')).convert('RGB')) for x in range(i,int(u.max())+1)]) for y in range(j,int(v.max())+1)])
    rgb=np.stack([map_coordinates(plane,[(v-j)*256-.5,(u-i)*256-.5],order=1,mode='nearest') for plane in grid.transpose(2,0,1)],axis=2)
    h=terrain(xx,yy)
    dy,dx=np.gradient(h,100/S)
    shade=np.nan_to_num(np.clip(180-105*(dy+dx),50,238),nan=115)
    shade[(h%2)<.12]=85
    return Image.fromarray(rgb),Image.fromarray(shade.astype('uint8')).convert('RGB')
def draw(cache,X,Y,S=600,after=None):
    a,h=photo(cache,X,Y,S)
    b=a.copy()
    c=Image.blend(a,h,.65)
    e=Image.blend(a,h,.38)
    def tr(p):return ((p[0]-X)*S/100,(Y+100-p[1])*S/100)
    def stroke(img,line,col,width=1):
        ImageDraw.Draw(img).line(list(map(tr,line)),col,width,joint='curve')
    for k in ['2201','2221']:
        for l in gsi[k]:
            for im in [b,c,e]:stroke(im,l,'#74ffef',2)
    for p in base['paths']+east['roads']:
        stroke(b,p['pts'],'#ffe365',2)
        stroke(c,p['pts'],'#ffe365',2)
    for p in base['buildings']+east['buildings']:stroke(c,p['poly'],'#606666')
    for p in world['lanes']+world['roads']+east['roads']:
        stroke(c,p['pts'],'#e34063',2)
        stroke(e,p['pts'],'#ed8552',max(1,int(p.get('w',p.get('w_med',p.get('width',1.5)))*S/100)))
    for k in ['2201','2221']:
        for l in gsi[k]:stroke(e,l,'#19ffff',1)
    out=Image.new('RGB',(S*2,S*2))
    for i,im in enumerate([a,b,c,e]):out.paste(im,(i%2*S,i//2*S))
    out.save(cache/f'{X}_{Y}.jpg',quality=94)
if __name__=='__main__':
    import sys
    draw(Path(sys.argv[1]),*map(int,sys.argv[2:]))
