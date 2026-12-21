# F6 기존판 비교 실험

본편과 분리한 실험이다. 간이판 직전 커밋 4a64786에서 재현한다. 빌드 산출물은 별도 작업 트리 안에서만 만든다.

```sh
base="$PWD/experiments/f6-legacy"
old="$(mktemp -d)"
git worktree add --detach "$old" 4a64786
git -C "$old" apply "$base/camera.patch"
python3 "$base/compare.py" "$old"
cd "$old"
python3 tools/world/bake.py
godot --headless --path game --import
godot --path game --resolution 640x640 -- --shot --n288
# Linux에서는 /tmp/hare-town-*.png를 다른 이름으로 보관하고 다음 단계를 진행한다.
git apply "$base/stairs.patch"
python3 "$base/compare.py" "$old"
godot --headless --path game --script "$base/check.gd"
godot --path game --resolution 640x640 -- --shot --n288
```

N288의 기존 좌표와 방위 −24°를 두 실험에서 고정하고 촬영 눈높이를 1.60m로 통일했다. 간이판의 지역 좌표계와 달라 세계 좌표는 직접 비교하지 않는다. H315와 H045 모두 아래로 25°, 화각 90°다. 간이판에 기록된 각 계단의 다섯 단 앞선 양끝을 사용한다. 단수가 다르면 높이 순서상 가장 가까운 비율의 단을 대응시킨다. 오차는 모델 좌표를 투영한 거리다. 원본에서 가려진 부분과 렌더의 실제 가림을 이 수치로 평가할 수 없다.

| 계단 | 기존판 평균 | 수정판 평균 | 간이판 평균 |
|---|---:|---:|---:|
| 돌계단 | 19.31px | 3.44px | 3.11px |
| 목조집 | 32.13px | 4.51px | 3.45px |

![왼쪽부터 기존판, 수정판, 간이판](comparison.jpg)

왼쪽부터 기존판, 수정판, 간이판이다. 위는 H315, 아래는 H045. 기존판의 12단·8단을 13단·12단으로 바꿨다. 위쪽 28단의 총 상승량을 조정해 윗길 높이는 유지했다. 원래 도로 접근점 두 곳은 월드 좌표를 고정하고 계단 위 검사점만 계단을 따라 이동한다. 접근점까지 옮기면 옆 경계에 막혔다. 기존 접근선과 양쪽으로 약 9.5cm 떨어진 선에서 목조집 왕복, 돌계단과 위쪽 28단 왕복을 통과했다. H000에서도 두 계단을 확인했다. 돌계단 왼쪽 나무 그늘과 목조집 앞 배관 뒤의 어두운 틈, 계단참 너머 배경은 추가 수정 대상이다. 마을 전체 적용과 검증 완료 판정은 보류한다.

## 화단과 첫 계단참

![위는 틈 수정 전후, 아래는 계단 아래와 참에서 본 접합부](bed.jpg)

폭 조정 뒤 계단 턱의 바깥쪽이 −0.715m, 화단 옹벽의 안쪽이 −0.799m에 남아 둘 사이가 84mm 벌어졌다. 새 옹벽과 흙은 턱에 5mm 물린다. H315 원본에서 첫 세 단 옆에 보이는 받침과 화단 시작 위치를 구분했다. 흙과 식물도 계단과 같은 경사를 쓴다.

수정판 작업 트리에서 다음을 실행한다.

```sh
godot --headless --path game --script "$base/check_seams.gd"
godot --path game --resolution 640x640 -- --shot --n288 --bed
```

화단 구간을 따라 100개 단면에서 경사선 아래 35mm 높이의 양쪽 띠를 2mm 간격으로 검사했다. 빈 표본 0개. 보행 왕복도 통과했다. H315와 H270, 참에서 내려다본 화면과 아래 근접 화면으로 접합을 확인했다. 서쪽의 그늘과 화단 바깥쪽 돌 모양, 참 뒤 녹색 면은 여전히 원본과 다르다.

## N288 서쪽 골목 · RD033 기존판 실험

![왼쪽은 이전 화면, 오른쪽은 수정 후 H270](west.jpg)
![위는 H270 P-25와 H315 P-25, 아래는 굽이 안쪽에서 본 두 방향](walk.jpg)

- 클라우드 원본 캐시의 N288 H270 P0과 P−25, H315 P−25, N287·N294 H270을 대조했다. N288은 같은 카메라를 사용했다. 안쪽 두 장은 보행 중 시야 확인용이며 다른 지점의 원본 카메라를 복원한 화면이 아니다.
- 도구 작업 중인 별도 스레드의 `tools/validation/photo_measure.py`가 있는 환경에서 `python3 experiments/f6-legacy/lane.py`로 N288 H270 P−25에서 판독한 울타리 7점, 석축 6점을 투영한다. 원본과 측정 코드 지문이 같은 경우에만 결과를 재사용한다. 캐시 위치는 `~/.cache/onomichi`다. 이 도구 없이도 모델 수정과 렌더, 보행 검사는 가능하다.
- 눈높이 1.60m, 방위 246°, 서쪽 경사 16% 가정. 경사를 10%, 20%로 바꿔 민감도를 확인했다. 좁은 곳은 담 사이의 Z 방향 단면이며 실제 측량한 직각 폭이 아니다. 가려진 곳은 이웃 사진과 기존 높이에서 추정했다.

| 기존판 X(m) | 16% 가정(m) | 모델 단면(m) |
|---|---:|---:|
| 92.04 | 0.95 | 0.95 |
| 91.36 | 0.78 | 0.80 |
| 90.37 | 0.71 | 0.76 |
| 89.37 | 0.90 | 0.90 |

- 수정한 작업 트리에서 `godot --path game --resolution 640x640 -- --shot --n288 --west-fit`으로 다섯 시점을 찍는다. 앞서 설명한 check.gd가 검사하는 양쪽 경계와 통행선도 새 단면으로 옮겼다. 가장 좁은 곳은 중심에서 양쪽 약 5cm로 왕복선을 줄였다. 플레이어 반경 29cm는 유지했다. 서쪽 삼거리에서 해협 계단까지 세 줄, N288 양쪽 분기와 상부 계단 왕복 통과.
- H270에서 원본보다 판자 윗면이 반듯하고 먼 쪽 골판과 건물이 많이 드러난다. H315에서 참 뒤 녹색 면이 남고 화단 받침 모양도 다르다. 위의 화단 비교와 계단 비교는 이번 골목 수정 전 단계 기록이다.

## N288 남동쪽 골목 H135

[수정 전과 후](southeast.jpg) · [아래 방향, H090, 안쪽과 역방향](southeast-walk.jpg)

- 위 절의 패치를 순서대로 적용한 기존판에서 실행한다. 출력 폴더는 새로 만든다. 본편의 선택 촬영 도구와 장면 구성이 달라 기존판 촬영기에 필요한 시점만 지정하는 옵션을 추가했다.

```sh
out="$(mktemp -d)/east"
godot --path game --resolution 640x640 -- --shot --n288 --select-east "$out" F6_135_0 F6_135_-25 F6_090_0 inside back
godot --headless --path game --script "$base/check.gd"
```

- 기존판 N288 위치 (93.55, 31.20, −72.09), 방위 보정 −24°, 화각 90°를 고정했다. 안쪽과 역방향은 길이 이어지는지 확인하는 보조 시점이다.
- H270과 같은 분석 도구와 원본 캐시가 있으면 저장소 루트에서 `python3 experiments/f6-legacy/southeast.py`로 H135 수평 사진 8점과 아래 방향 10점을 다시 투영할 수 있다. 눈높이 1.6m, 동쪽 내리막 6%, 10%, 14%를 각각 가정했다. 먼 지점은 경사에 따라 추정 위치가 수 미터 달라져 기존 지형의 높이를 유지했다.
- 벽돌담 모서리에서 서쪽으로 2.84, 3.86, 4.94, 5.95m인 단면의 석축과 판자담 기준선 간격은 각각 0.87, 0.87, 0.88, 1.00m다. 표지판과 잎을 제외한 모델 수치다. 담 굽이와 계단 입구는 더 넓다.
- 중심과 양옆 통행선을 좁아진 골목에 맞게 옮겼다. 기존 플레이어 반경을 유지했다. 잎과 표지판은 시각 요소라서 보행 검사가 접촉을 판정하지 않는다.
- 여섯 번째 수정에서 기존판 골목과 계단 세 줄 왕복 통과. H135 수평에서 전주 밑동은 원본 약 (150, 420), 렌더 약 (149, 400)으로 보인다. 사진을 640px 기준으로 읽은 근삿값이다. 먼 굽이가 높고 오른쪽 잎이 균일하다. 아래 방향에서는 표지판이 더 많이 보이고 계단 첫 디딤판은 덜 보인다. 구간 검증 완료는 보류했다.

## F6 구조 실험과 반복 측정

[측정 기록](BENCH.md) · 기존판의 N288 남동쪽 담과 석축부터 적용한다. 본편과 기존판의 다른 구역에는 적용하지 않는다.

위의 `camera.patch`, `stairs.patch`까지 순서대로 적용하고 베이크와 임포트를 마친 기존판 작업 트리에서 아래 명령을 실행한다. `base`는 이 문서가 있는 폴더의 절대 경로다.

```sh
git apply "$base/section.patch"
godot --headless --path game --script "$base/section.gd" -- .87
godot --path game --resolution 640x640 --rendering-method mobile --script "$base/preview.gd" -- "$(mktemp -d)/plan.png"
godot --headless --path game --script "$base/check.gd"
```

- `game/world/districts/hillside/F6Section.gd`의 ROWS 한 줄은 서쪽 거리, 판자담 위치, 석축 위치, 판자담에서 식물까지의 간격이다. 단위는 m다. 네 번째 값은 기존 수목의 위치를 유지하도록 계산했다. 계단 입구의 석축 끝은 별도 HEEL 값으로 관리한다.
- 형상과 충돌은 이미 한 함수에서 만들고 있었다. 이번에 별도 치수를 쓰던 보행 검사와 남동쪽 관목 뿌리를 연결했다. 충돌 검사 지점이 모델과 함께 잘못 움직일 위험이 있어 국소 검사에서는 3.86m 지점의 기대 폭을 외부에서 독립적으로 준다. 형상 검사에는 판자 기둥, 단면 순서, 석축 재질의 기존 변형 제외 설정도 포함된다.
- 국소 미리보기는 담, 석축, 철책, 전주를 실제 생성 코드로 그린다. 바닥은 경계를 연결한 임시 면이다. 주택, 실제 지면, 식생, 그림자, 보행은 전체 촬영과 왕복 검사에서 확인한다. `preview.gd`는 이미 있는 출력 파일을 덮어쓰지 않는다.
- 전체 사진은 위의 `--select-east` 촬영 방법을 사용한다. 실제 지형의 변화, 계단, 서쪽 길, 수목 전체가 이 단면표를 따르는 것은 아니다.

### 8cm 변경 비교 재현

위 구조 패치까지 적용한 작업 트리에서 실행한다. 임시 복사본 두 개만 수정한다. 측정에 필요한 디스크 공간은 약 1.7GB다.

```sh
trial="$(mktemp -d)"
mkdir "$trial/old" "$trial/new"
cp -a game "$trial/old/"
cp -a game "$trial/new/"
git -C "$trial/old" apply -R "$base/section.patch"
for version in old new; do
    python3 "$base/bench_edit.py" "$trial/$version/game" --apply > "$trial/$version.diff"
done
python3 "$base/bench.py" "$trial/old/game" "$trial/new/game" "$trial/report" --render
```

`--apply`를 빼면 변경 내역만 출력한다. `--render`를 빼면 화면 없는 검사만 실행한다. 수정 전후에 같은 Godot 버전과 렌더러를 사용한다. 각 검사는 새 프로세스에서 실행한다. 토큰 수는 두 diff와 각 로그의 UTF-8 본문을 tiktoken의 `o200k_base`로 개별 인코딩해 계산한다. 게임 실행에는 tiktoken이 필요 없다.

## N288 주변만 불러와 촬영하기

기존판 F6 전용이다. 위의 camera.patch, stairs.patch, section.patch까지 적용한 작업 트리에서 한 번만 `git apply "$base/nearby.patch"`를 실행한다. `base`는 이 문서가 있는 폴더의 절대 경로다. 아래 명령은 그 작업 트리의 루트에서 실행한다.

```sh
shots="$(mktemp -d)"
python3 "$base/nearby.py" game "$shots/local"
python3 "$base/nearby.py" game "$shots/full" --full
python3 "$base/compare_nearby.py" "$shots/full" "$shots/local"
```

- H135 두 장만 다시 볼 때는 두 촬영 명령과 비교 명령에 각각 `--views F6_135_0 F6_135_-25`를 붙인다. 항상 새 출력 경로를 쓴다. 비교는 Pillow와 NumPy를 사용한다. `--strict`를 비교 명령에 붙이면 한 픽셀이라도 달라졌을 때 실패로 반환한다.
- 촬영기는 매번 현재 베이크 파일에서 48m 묶음의 실제 경계 상자를 읽는다. XZ (94, −72)에서 100m 안에 걸치는 지형·도로·건물 묶음을 임시 GLB로 복사한다. 원본에는 쓰지 않는다. 동쪽 수관 사이로 보이는 먼 능선은 별도로 포함한다. 카메라와 조명, 재질, 해상도, 그림자 설정은 공통이다.
- 지역 촬영에서는 100m 밖의 수목 배치와 항구 선박·수면, 학교·역 등 별도 생성 단계 일부를 건너뛴다. 언덕과 도로 등 공유 코드 일부는 그대로 실행된다. 기존판 전체가 실시간으로 분할 로딩되는 기능은 아니다. 다른 카메라와 실제 플레이에는 전체 경로를 사용한다.
- `ready`는 임시 파일 생성부터 마지막 PNG 끝까지, `exit`는 Godot 종료까지다. 두 실행을 겹치지 않는다. 로그는 출력 폴더 옆에 생긴다. 저장 후 60초 내에 종료하지 않거나 전체 실행이 240초를 넘으면 해당 자식 프로세스만 중단하고 오류를 보고한다. 저장 여부와 로그를 따로 확인한다.

## N288 공통 장면 준비 줄이기

기존판에 위의 nearby.patch까지 적용한 뒤 `git apply "$base/fast.patch"`를 한 번 실행한다. `--fast`는 F6 촬영에서만 사용한다. 비교 기준은 옵션을 주지 않은 기존 부분 렌더다.

```sh
shots="$(mktemp -d)"
python3 "$base/nearby.py" game "$shots/standard"
python3 "$base/nearby.py" game "$shots/fast" --fast
python3 "$base/compare_nearby.py" "$shots/standard" "$shots/fast"
```

두 모드 모두 같은 433개 묶음과 원경, 카메라, 재질, 조명, 그림자를 사용한다. 빠른 경로에서는 하늘과 조명을 준비한 뒤 역 앞 골목, 철도, 학교 등 별도 생성 코드를 건너뛴다. 언덕은 bay_stairs, port_link, LN011_port, tile_pass를 남긴다. 카메라와 포장 높이에 쓰는 보행 지도는 읽지만, 전체 구역 충돌·상호작용은 준비하지 않는다. 실제 보행과 최종 검수는 원래 경로로 한다.

로그의 [timing]은 Godot 시작 기준 누적 밀리초다. ready까지가 장면 준비이고 warm은 첫 프레임 완료, draw와 save는 시점별 렌더 완료와 PNG 저장 완료다. Python의 ready는 임시 GLB 준비와 모든 사진 저장까지 포함하므로 로그의 ready와 구별한다. --full과 --fast는 동시에 쓸 수 없다.

클라우드 Linux llvmpipe에서만 `--fast --bounded-exit`를 함께 쓸 수 있다. 사진 저장 뒤 Godot이 종료되지 않는 환경을 위한 선택 옵션이다. 요청한 모든 PNG의 끝 표시, GDScript의 저장 성공 개수, llvmpipe 로그와 오류 유무를 확인한다. 저장 뒤 12초가 지나도 남아 있으면 이 도구가 실행한 촬영 프로세스만 강제 종료하고 `forced-stop`을 표시한다. 저장 파일을 사용할 수 있어도 정상 종료를 뜻하지 않는다. 종료 동작을 검사할 때는 이 옵션을 빼고 실행한다.
