# 성능 기준선 측정(`--bench`)

에셋·소품을 넣을 때마다 **같은 13곳**에서 fps·메모리를 자동으로 재서 이전 숫자와 비교하는 도구.
(`game10/Bench10.gd`, 자리표 `game10/bench_spots.json`, 비교 `tools/bench/compare.py`)

## 맥에서 돌리기 (8 GB 맥, 블렌더·언리얼 꺼 둘 것)

```
python3 tools/godot10/sync.py          # 데이터가 최신인지(바뀐 것 없으면 생략)
godot --path . -- --chapter=1 --bench --bench-label=before --bench-out=$HOME/bench
```
에셋을 넣은 뒤 같은 명령에 `--bench-label=after` 로 한 번 더, 그다음:
```
python3 tools/bench/compare.py ~/bench/bench_before.json ~/bench/bench_after.json --warn 10
```
13곳 표로 fps·1%최저·draw·삼각형·메모리·영상메모리 변화(%)가 나오고, 10% 넘게 나빠진 칸엔 ⚠(종료코드 1).

- 시간: 자리마다 준비 3초 + 측정 5초 → 약 2분 안. 끝나면 저절로 꺼짐.
- 옵션: `--bench=다른자리표.json` `--bench-secs=5` `--bench-warm=3` `--bench-shots`(자리마다 사진 저장) `--quality=0..2`.
  fps 상한·수직 동기는 자동으로 끔. 비교할 두 번은 **화질·창 크기·장(`--chapter`)을 같게**(다르면 compare 가 경고).
- 창 모드로 뜨니 다른 큰 앱은 닫고, 첫 자리는 셰이더 컴파일로 느릴 수 있어 준비 시간을 둠.

## 결과
`bench_<라벨>.json`(meta: 렌더러·GPU·해상도·화질·Godot 버전 / spots: 자리별 숫자)와 같은 이름 `.csv`.
숫자: `fps_avg`, `fps_1pct_low`(가장 느린 1% 프레임 평균), `fps_min`, `frame_ms_median/p99`, `draw_calls`, `triangles`, `objects`,
`mem_static_mb`, `video_mem_mb`, `texture_mem_mb`, `buffer_mem_mb`, `nodes`.

## 주의
- 장 이야기가 그 사이에도 진행됨(자막·소품 켜짐). 장마다 소품이 달라 숫자가 다르니 **장을 고정**.
- 자리를 바꾸거나 더하면 옛 기준선과 안 맞음 → 새 이름으로 짓고 기준선을 다시 뜰 것.
- 클라우드(GPU 없음)는 숫자 무의미. `meta.real_gpu=false` 이고 로그에 경고. 형식·실행만 확인 가능:
  `xvfb-run -a godot --path . --rendering-method gl_compatibility -- --chapter=1 --bench --bench-secs=1 --bench-warm=1 --bench-out=/tmp/bench`
