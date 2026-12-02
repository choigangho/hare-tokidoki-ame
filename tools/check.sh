#!/bin/zsh
# One-command verification: import, run a harness spec in its scene, summarise errors.
#   tools/check.sh <scene.tscn> <spec.json> <out_dir>
# Prints script/runtime errors (engine leak noise filtered), the harness report, and the sheet path.
set -u
cd "${0:A:h}/.."
SCENE=$1; SPEC=$2; OUT=$3
mkdir -p "$OUT"
LOG="$OUT/run.log"
godot --headless --path . --import > "$OUT/import.log" 2>&1
IMPORT_ERR=$(grep -E "SCRIPT ERROR|Parse Error|Compile Error" "$OUT/import.log" | head -20)
START=$(date +%s)
if [[ "${CHECK_FG:-0}" == 1 ]]; then   # CHECK_FG=1: 예전처럼 앞에 창을 띄워 실행
  godot --path . --resolution 1280x720 "res://$SCENE" -- --harness="res://$SPEC" --out="$OUT" ${=CHECK_ARGS:-} > "$LOG" 2>&1
  CODE=$?
else
  # 기본: 뒤에서 실행. 창은 최소화·포커스 없음(--bg), 시작 순간 Godot이 앞으로 나오면 원래 앱으로 되돌림.
  APP=$(cd "$(dirname "$(readlink -f "$(command -v godot)")")/../.." && pwd)
  front() { osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>/dev/null; }
  PREV=$(front)
  rm -f "$OUT/report.txt"
  open -n -g -W -a "$APP" --args --path "$PWD" --resolution 1280x720 --log-file "$LOG" "res://$SCENE" -- --harness="res://$SPEC" --out="$OUT" --bg ${=CHECK_ARGS:-} &
  OPID=$!
  if [[ -n "$PREV" && "$PREV" != Godot ]]; then
    for i in {1..60}; do sleep 0.2; [[ "$(front)" == Godot ]] && { osascript -e "tell application \"$PREV\" to activate" >/dev/null 2>&1; break; }; done
  fi
  wait $OPID
  CODE=1; grep -q "fail=0" "$OUT/report.txt" 2>/dev/null && CODE=0
fi
END=$(date +%s)
echo "== build"
grep -E "built in| in [0-9]+ ms|trees in" "$LOG"
echo "== errors"
{ echo "$IMPORT_ERR"; grep -E "SCRIPT ERROR|ERROR:|WARNING:" "$LOG" | grep -vE "leaked|Leaked|PagedAllocator|resources still in use|RID allocations|ObjectDB|instance_notify_deleted|at exit" ; } | grep -v '^$' | sort | uniq -c | head -30
echo "== report ($((END-START))s, exit $CODE)"
cat "$OUT/report.txt" 2>/dev/null || echo "no report (crash?) — tail of log:" && tail -5 "$LOG"
echo "== sheet: $OUT/sheet.png"
exit $CODE
