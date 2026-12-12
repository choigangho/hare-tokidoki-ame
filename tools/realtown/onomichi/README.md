# 오노미치(尾道) 비탈 동네 참고 모형 — 게임 마을과 별개

1. 받기: `python3 fetch_tiles.py /tmp/ono 34.4020 34.4145 133.1900 133.2090` (남 북 서 동)
   → `/tmp/ono/tiles/{dem,bv,photo}/z_x_y.*`, `/tmp/ono/src/osm.xml`
2. 만들기: `python3 build.py /tmp/ono /tmp/ono/out [config.json]`
   config = `{"origin":[lat,lon], "box":[x0,x1,y0,y1], "epsg":6671}` (나가사키 I계 = 6669). 없으면 오노미치 값.
   → `out/onomichi.glb`(Godot 용, 큼), `H_1m.npy`·`bmask_1m.npy`·`meta.json`·`scene.pkl`
3. 웹용: `npx gltfpack -i out/onomichi.glb -o out/web.glb -cc -km -kn` → `base64 -w0 web.glb > web.glb.txt`
   (artifact 호스트가 .glb 를 못 내 줘서 글자로) + `viewer/index.html` 을 같은 폴더에.
필요: pip `pyproj shapely scipy mapbox-vector-tile pillow numpy`, npm `gltfpack`.

출처: 땅 높이·건물 윤곽·항공사진 = 국토지리원(国土地理院) 타일, 길·계단·철도 = © OpenStreetMap contributors (ODbL).
집 높이·지붕·단(집 자리)·계단 모양·나무는 추정. 히로시마현 1 m 레이저 자료(DoboX)는 해외 접속 차단으로 못 씀.
