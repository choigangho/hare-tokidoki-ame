#!/bin/bash
# 지적 게임 켜기: 새 마을(v11)을 걸으며 이상한 곳에 핀 꽂기.   tools/review/play.sh [-- 다른 인자]
# 처음이거나 마을이 바뀌었으면 먼저: python3 tools/godot10/sync.py --v11 && godot --headless --path . --import
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
[ -f game10/data/v11/world_v11.json ] || { echo "마을 자료가 없어요. 먼저: python3 tools/godot10/sync.py --v11 && $GODOT --headless --path . --import"; exit 1; }
exec "$GODOT" --path . res://game10/review/Review.tscn "$@"
