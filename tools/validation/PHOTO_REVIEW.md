# 구역 사진 검수

## 기존판으로 옮긴 도구

이 폴더의 구간 검사와 선택 촬영은 클라우드 실험판의 검사 로그와 카메라 구조를 사용한다. 기존판에서 같은 실행 결과를 보장하지 않는다. 기존판 F6 촬영 방법은 [실험 기록](../../experiments/f6-legacy/README.md)을 따른다.

구간 목록이 없는 작업 트리에서는 `python3 tools/validation/coverage.py --index ~/.cache/onomichi/index.csv`로 `docs/world/coverage.csv`를 로컬에 만든다. 원본 사진과 비교 결과는 공개 저장소에 올리지 않는다.

저장소 루트에서 실행한다. 사진과 계산 결과는 사용자 홈의 `~/.cache/onomichi`에만 둔다.
새 환경으로 자동 이전되지 않는다. 아래 예시는 기존 카메라와 원본을 그대로 사용한다.

```sh
python3 tools/validation/zone_review.py resume RD044
python3 tools/validation/zone_review.py cache N216 N236 --verify
python3 tools/validation/zone_review.py summary "$LOG"
python3 tools/validation/zone_review.py pairs "$RENDERS" N216_045 N216_225 --previous "$BEFORE" --out "$NEW"
```

- LOG는 Godot --check 한 번의 전체 출력이다. 실행 종료 코드도 별도로 확인한다. 최대치는 반올림된 offset 행에만 해당한다.
- RENDERS에는 N216_045.png처럼 저장한다. 원본은 같은 폴더에서 먼저 찾고 없으면 photos 캐시를 쓴다. N 지점은 P-25, F6는 N288의 P+00과 P-25를 지원한다.
- BEFORE는 카메라와 원본이 동일한 이전 렌더 폴더다. NEW는 매번 새 폴더를 쓴다. 중간 검수만 변경 영역으로 좁힌다. 최종 검수는 --previous 없이 전체 원본과 최신 렌더를 직접 비교한다.
- cache는 index.csv와 drive.tsv(파일명, 파일 ID, 바이트 수를 탭으로 구분)를 사용한다. --verify는 640×640 JPEG를 디코딩한다.

## 공간 계산

NumPy, SciPy, Pillow, scikit-image가 설치된 환경에서 실행한다.

```sh
python3 tools/validation/drain_grade.py
python3 tools/validation/drain_grade.py --eye 1.7
python3 tools/validation/eaves_grade.py
python3 tools/validation/test_photo_measure.py
```

drain_grade는 폴더를 생략하면 photos를 읽는다. 각 지점의 8방향 특징과 순서가 있는 두 지점의 상대 자세만 analysis에 저장한다. 원본 파일이나 계산 코드가 바뀌면 해당 캐시를 무효화한다. --no-cache는 읽기와 쓰기를 모두 끈다. 동일한 원본에 대한 판독 자체의 오류는 감지하지 못한다.

photo_measure의 rays는 정사각형 사진의 픽셀에서 시선을 구한다. ground는 해당 현장의 눈높이와 경사면이 주어진 경우에만 쓴다. 길 폭은 같은 단면의 양쪽 지면점을 투영해 수평 거리를 잰다. 계단 전체를 한 평면으로 두지 않는다. triangulate는 공통 좌표계의 두 단위 시선과 카메라 변위로 점과 두 광선 간 거리를 구한다. 광선 간 거리가 작아도 실제 정확도가 보장되지는 않는다.

eaves_grade는 N236·N216 수동 판독점으로 매번 계산한다. 사진이 바뀌면 판독점과 근거도 갱신한다. 다른 장소의 치수를 가져오지 않는다.

## 중간 수정의 선택 촬영

프로젝트 루트에서 그래픽 환경을 준비한 후 실행한다. OUT은 존재하는 상위 폴더 아래의 새 절대 경로다.

```sh
godot --path game --audio-driver Dummy --resolution 640x640 --rendering-method mobile \
  --script "$PWD/tools/validation/select_views.gd" -- "$OUT" N216_045 N216_225 N236_090
python3 tools/validation/zone_review.py pairs "$OUT" N216_045 N216_225 N236_090 --out "$OUT/pairs"
```

동쪽·서쪽·벽돌담 측량 시점과 F6 고정 시점(예 F6_045_-25, F6_135_0)을 섞어 쓸 수 있다.
첫 프레임은 그림자 안정화를 위해 건너뛴다. 기존 전체 촬영의 맨 첫 장(예 N289_045)은 그림자가 다를 수 있으니 같은 선택 촬영 방식끼리 비교한다.
정상 종료와 결과 파일을 확인한다. 선택 촬영은 최종 전체 방향 대조나 보행 검사를 대신하지 않는다.

## 검사와 재개 기록

저장소 루트에서 아래처럼 실행한다. 구간 이름은 coverage.csv에 있는 값만 사용한다.

```sh
python3 tools/validation/zone_review.py check RD044 --next "N216 H225 턱과 H045 골목 끝 대조"
python3 tools/validation/zone_review.py pairs "$OUT" N216_225 N216_045 --out "$NEW" --zone RD044
python3 tools/validation/zone_review.py resume RD044
python3 tools/validation/zone_review.py stats RD044
```

- check는 본편 전체의 Godot --headless 검사를 실행한다. 구간 이름은 결과를 보관할 위치다. --next를 생략하면 기존 항목을 유지하고 빈 문자열로 지운다.
- resume은 구간 목록과 최근 실행 기록을 표시한다. --detail로 제작 기록 발췌를 추가한다. main.tscn, project.godot, world 아래 gd·tscn이 바뀌면 이전 검사에 재검사를 표시한다. 외부 에셋과 엔진 버전 변경은 직접 확인한다.
- 로컬 기록은 ~/.cache/onomichi/reviews/구간 아래에 있다. check.log는 최신 전체 로그, check.json과 pairs.json은 최신 요약, metrics.jsonl은 누적 실행 통계다. stats는 최신 요약만 출력한다.
- 시간은 명령 내부의 경과 시간이다. 글자 수는 로그와 요약, 화소 수는 생성한 비교 이미지에 한정한다. 실제 AI 열람량이나 한도 차감량과 다르다. 실행 성공은 구간 검증 완료를 뜻하지 않는다. 원본 대조와 미해결 사항은 기존 제작 기록에 남긴다.
