#!/bin/bash
# 지적 게임 켜기: 새 마을(v11)을 걸으며 이상한 곳에 핀 꽂기.   tools/review/play.sh [-- 다른 인자]
# 이 한 줄이 다 함: 최신 받기 → 마을 자료가 바뀌었을 때만 메시 굽기(sync.py --v11 --fast) → 바뀐 게 있을 때만 가져오기 → 켜기.
#   PLAY_NO_PULL=1 이면 받기 건너뜀(시험할 때).
{   # 통째로 읽고 시작(받기로 이 파일이 바뀌어도 안전)
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
PY=python3; [ -x "$HOME/hare-cache/py11/bin/python3" ] && PY="$HOME/hare-cache/py11/bin/python3"
STAMP=game10/data/v11/.stamp
mkdir -p game10/data/v11

# 1) 최신 받기. 예전 굽기가 고쳐 놓은 자료(tools/plan11/data)는 가지에 있는 게 정답이라 되돌림.
if [ -z "$PLAY_NO_PULL" ]; then
  git checkout -- tools/plan11/data 2>/dev/null
  BR=$(git rev-parse --abbrev-ref HEAD)
  [ "$BR" = "HEAD" ] && BR=claude/project-thread-gbvrla
  if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "[play] 손으로 고친 파일이 있어 받기는 건너뛰어요:"; git status --short --untracked-files=no
  else
    echo "[play] 최신 받는 중($BR)…"
    git pull -q --ff-only origin "$BR" || echo "[play] 받기 실패 — 지금 있는 판으로 켭니다"
  fi
fi

# 2) 마을 자료·생성기가 바뀌었을 때만 메시 굽기(자료는 클라우드가 계산해 가지에 올려 둠 → 메시만, 약 2~3분)
WANT=$(git log -1 --format=%H -- tools/plan11 tools/godot10/sync.py)
HAVE=$(sed -n 1p "$STAMP" 2>/dev/null)
if [ "$WANT" != "$HAVE" ] || [ ! -f game10/data/v11/world_v11.json ]; then
  # 2-a) 클라우드가 구워 구글 드라이브(hare-v11-build 폴더, 7 MB 조각)에 올려 둔 판이 있으면 받기만
  SHORT=$(git rev-parse --short=7 "$WANT")
  DRV=$(ls -d "$HOME"/Library/CloudStorage/GoogleDrive-*/*/hare-v11-build 2>/dev/null | head -1)
  GOT=""
  if [ -n "$DRV" ] && ls "$DRV/v11_$SHORT.zip.part"* >/dev/null 2>&1; then
    echo "[play] 드라이브에서 구운 판($SHORT)을 받아요…"
    TMPZ=$(mktemp -t v11zip); cat "$DRV/v11_$SHORT.zip.part"* > "$TMPZ"
    mkdir -p game10/data/v11/mesh && unzip -oq "$TMPZ" -d game10/data/v11/mesh && cp game10/data/v11/mesh/world_v11.json game10/data/v11/world_v11.json && GOT=1
    rm -f "$TMPZ"
  fi
  # 2-b) 없으면 맥에서 메시만 굽기
  if [ -z "$GOT" ]; then
    echo "[play] 마을이 바뀌어 메시를 구워요(2~3분)…"
    "$PY" tools/godot10/sync.py --v11 --fast || { echo "[play] 굽기 실패"; exit 1; }
  fi
fi

# 3) 코드·메시가 바뀌었을 때만 가져오기(안 하면 옛 모델로 보임)
HEAD_NOW=$(git rev-parse HEAD)
if [ "$WANT" != "$HAVE" ] || [ "$HEAD_NOW" != "$(sed -n 2p "$STAMP" 2>/dev/null)" ] || ! grep -q '"Review10"' .godot/global_script_class_cache.cfg 2>/dev/null; then
  echo "[play] 가져오기(창 없이)…"
  "$GODOT" --headless --path . --import >/dev/null 2>&1
fi
printf '%s\n%s\n' "$WANT" "$HEAD_NOW" > "$STAMP"

exec "$GODOT" --path . res://game10/review/Review.tscn "$@"
}
