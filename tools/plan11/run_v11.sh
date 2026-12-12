#!/bin/bash
# v11 전체 다시 짓기(결정적, 약 2분). 쓰는 법: tools/plan11/run_v11.sh [glb 내보낼 폴더]
# 순서: 골목 면 → 찻길·선로 면 → 집 단(1차) → 사잇길(문 못 단 집) → 집 단(사잇길 포함) → 옹벽 줄·골목 계단·물길 → 의심 목록 → 묶음·glb
set -e
cd "$(dirname "$0")"
D=data
python3 houses.py $D/base.json $D/houses.json
python3 lanes.py $D/base.json $D/gsi.json $D/lanes.json
python3 roads.py $D/base.json $D/gsi.json $D/lanes.json
python3 pads.py $D/base.json $D/lanes.json $D/pads.json - $D/houses.json > /dev/null
python3 sidepaths.py $D/base.json $D/lanes.json $D/houses.json $D/pads.json
python3 pads.py $D/base.json $D/lanes.json $D/pads.json - $D/houses.json
python3 walls.py $D/pads.json $D/lanes.json $D/walls_v11.json
python3 stairs.py $D/base.json $D/lanes.json $D/lane_net.json
python3 channel.py $D/base.json $D/lanes.json $D/pads.json $D/channel_v11.json
python3 suspects.py $D/ $D/suspects.json
[ -n "$1" ] && python3 make_world11.py $D "$1"
exit 0
