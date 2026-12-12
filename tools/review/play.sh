#!/bin/bash
# 지적 게임 켜기: 새 마을(v11)을 걸으며 이상한 곳에 핀 꽂기.   tools/review/play.sh [-- 다른 인자]
# 클라우드가 구운 마을(game10/data/v11)은 가지에 커밋돼 있음 → 받기 → (바뀌었으면) 가져오기 → 켜기. 맥에서 굽지 않음.
#   PLAY_NO_PULL=1 이면 받기 건너뜀(시험할 때).
{   # 통째로 읽고 시작(받기로 이 파일이 바뀌어도 안전)
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
BEFORE=$(git rev-parse HEAD)

if [ -z "$PLAY_NO_PULL" ]; then
  # 예전 맥 굽기가 남긴 것(저장소에 없던 v11 결과·고친 자료)은 지우고 받음
  [ -z "$(git ls-files game10/data/v11 | head -1)" ] && rm -rf game10/data/v11
  git checkout -- tools/plan11/data 2>/dev/null
  BR=$(git rev-parse --abbrev-ref HEAD); [ "$BR" = "HEAD" ] && BR=claude/project-thread-gbvrla
  echo "[play] 최신 받는 중($BR)…"
  git pull -q --ff-only origin "$BR" || { echo "[play] 받기 실패:"; git status --short --untracked-files=no; }
fi

# 받은 게 있거나 처음이면 가져오기(안 하면 옛 모델로 보임)
if [ "$BEFORE" != "$(git rev-parse HEAD)" ] || ! grep -q '"Review10"' .godot/global_script_class_cache.cfg 2>/dev/null; then
  echo "[play] 가져오기(창 없이, 처음엔 1~2분)…"
  "$GODOT" --headless --path . --import >/dev/null 2>&1
fi

exec "$GODOT" --path . res://game10/review/Review.tscn "$@"
}
