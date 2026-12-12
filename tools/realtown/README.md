# realtown — 실제 비탈 동네 참고 3D (게임 마을과 별개)

게임 생성기·게임 데이터는 건드리지 않음. 동네마다 `tools/realtown/<동네>/config.json` 하나.

```
python3 tools/realtown/fetch.py tools/realtown/nagasaki/config.json /tmp/ngs/raw      # 공개 자료 받기
python3 tools/realtown/town_json.py tools/realtown/nagasaki/config.json /tmp/ngs/raw /mnt/project-files/land_plan/compare/
python3 tools/land10/metrics.py town_nagasaki_*.json town_ours_now.json --out 비교.json   # 땅 층 비교
```

설정 json: `name`, `short`(파일 이름), `title`, `bbox_lonlat`[서,남,동,북], `epsg`(평면직각: 나가사키 I계 6669, 오노미치 III계 6671),
`zones` {이름: [x0,x1,y0,y1]} (m, 원점 = 범위 남서 모서리, 북 y+).
결과·뷰어는 `/mnt/project-files/realtown/<동네>/`. 출처는 받은 폴더의 `SOURCES.md`
(국토지리원 DEM 5 m·건물 벡터타일·항공사진, © OpenStreetMap contributors ODbL).

## 3D(오노미치 스레드 도구 재사용, 가지 claude/project-thread-4t73xn 의 tools/realtown/onomichi/)
```
python3 onomichi/fetch_tiles.py /tmp/nag 32.7515 32.7600 129.8735 129.8845
python3 onomichi/build.py /tmp/nag /tmp/nag/out tools/realtown/nagasaki/build_config.json
npx gltfpack -i /tmp/nag/out/onomichi.glb -o web.glb -cc -km -kn && base64 -w0 web.glb > web.glb.txt
```
뷰어 = `nagasaki/viewer.html`(오노미치 뷰어 + 나가사키 시점·제목). 결과 `/mnt/project-files/realtown/nagasaki/`.
