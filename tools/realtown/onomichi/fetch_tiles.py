# 쓰는 법: python3 fetch_tiles.py 받을폴더 S N W E   (위경도 범위)
# 받는 것: 국토지리원 dem5a(z15)·건물 벡터 타일(z16)·항공사진(z18) + OSM(api.openstreetmap.org)
import math,os,subprocess,sys
OUT=sys.argv[1]; S,N,W,E=map(float,sys.argv[2:6])
os.makedirs(OUT+'/tiles/dem',exist_ok=True); os.makedirs(OUT+'/tiles/photo',exist_ok=True); os.makedirs(OUT+'/tiles/bv',exist_ok=True); os.makedirs(OUT+'/src',exist_ok=True); os.chdir(OUT+'/tiles')
def t(lat,lon,z):
  n=2**z; return (lon+180)/360*n,(1-math.asinh(math.tan(math.radians(lat))))/math.pi/2*n if False else (1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*n
def rng(z):
  x0,y0=t(N,W,z); x1,y1=t(S,E,z); return range(int(x0),int(x1)+1),range(int(y0),int(y1)+1)
jobs=[('dem','dem5a_png',15,'png'),('photo','seamlessphoto',18,'jpg'),('bv','experimental_bvmap',16,'pbf')]
for d,lay,z,ext in jobs:
  xs,ys=rng(z); print(d,z,xs,ys,len(xs)*len(ys))
  for x in xs:
    for y in ys:
      f=f'{d}/{z}_{x}_{y}.{ext}'
      if os.path.exists(f): continue
      subprocess.run(['curl','-s','--max-time','60','-o',f,f'https://cyberjapandata.gsi.go.jp/xyz/{lay}/{z}/{x}/{y}.{ext}'])

subprocess.run(['curl','-s','--max-time','180','-o',OUT+'/src/osm.xml',f'https://api.openstreetmap.org/api/0.6/map?bbox={W},{S},{E},{N}'])
print('끝', OUT)
