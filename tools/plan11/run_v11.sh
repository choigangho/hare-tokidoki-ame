#!/bin/bash
# v11 전체 다시 짓기(결정적). 쓰는 법: tools/plan11/run_v11.sh [glb 내보낼 폴더]
# 층 순서(뒤층은 앞층을 못 바꿈, 모든 조각은 놓기 담당 ledger.py 를 거침 — docs/design/v11/LAYERS_v11.md):
#  1층 땅·물  : 실측 집 윤곽·골목·찻길(houses·lanes·roads) → 골목 면 높이·계단 토막(stairs, 모두 이 면을 씀) → 집 바닥 높이(pads --stage=z) → 물길·굴 입구(channel)
#  2층 길·계단: 문 가는 길·사잇길·이야기 건물 바깥 계단(access, 놓기 담당)
#  (집 단 모양) : 2층 걷는 조각에 비켜 준 집 단 + 옹벽 원료(pads --stage=shape)
#  3층 옹벽   : 옹벽 줄(walls) — 2층 조각 자리는 처음부터 비움
#  검사       : 층 순서로 다시 넣어 보기(audit_layers, 거절 0 이어야) → 의심 목록(suspects) → glb(make_world11, 읽기만)
set -e
cd "$(dirname "$0")"
D=data
python3 houses.py $D/base.json $D/houses.json
python3 lanes.py $D/base.json $D/gsi.json $D/lanes.json
python3 roads.py $D/base.json $D/gsi.json $D/lanes.json
python3 stairs.py $D/base.json $D/lanes.json $D/lane_net.json
python3 pads.py $D/base.json $D/lanes.json $D/pads_z.json - $D/houses.json --stage=z
python3 channel.py $D/base.json $D/lanes.json $D/pads_z.json $D/channel_v11.json
python3 access.py $D $D/pads_z.json $D/access.json $D/lanes_l2.json
python3 pads.py $D/base.json $D/lanes_l2.json $D/pads.json - $D/houses.json --stage=shape --z=$D/pads_z.json --l2=$D/access.json
python3 walls.py $D/pads.json $D/lanes_l2.json $D/walls_v11.json
python3 audit_layers.py $D $D/ledger_audit.json
python3 suspects.py $D/ $D/suspects.json
python3 gaps.py $D                                   # 빈 곳: 문↔골목 이어짐·문 없는 집·상자 밖
python3 chunks.py $D                                 # 조각(열린 조각만 메시로) → data/chunks.json
python3 house_look.py $D                             # 5층 집 겉 속성(항공사진 + 윤곽 → 지붕 모양·색·층수·벽) → data/house_look.json
if [ -n "$1" ]; then
  python3 make_world11.py $D "$1"
  python3 house_roofs.py $D "$1"                     # 5층 집 메시(창·문·차양·홈통 등)로 SM_Houses.glb 덮어씀
  python3 finish11.py $D "$1"                        # 마감 조각(finish=True) 돌 옹벽·계단 코·손잡이·건널목·전봇대·소품 → $1/finish/
fi
exit 0
