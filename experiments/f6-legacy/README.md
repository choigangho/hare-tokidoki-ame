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
