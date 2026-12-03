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
# 창은 항상 뒤에서 띄움(open -g). 시작 순간 Godot이 앞으로 나오면, 끝난 뒤에도 원래 앱으로 되돌림.
# 창은 최소화하지 않고(최소화하면 macOS가 그리기를 멈춰 같은 장면만 찍힘) 다른 창 뒤에 둔 채 포커스만 안 가져감(--bgtop).
# CHECK_FG 는 예전 이름 호환용(지금은 같은 동작).
MODE=--bgtop
APP=$(cd "$(dirname "$(readlink -f "$(command -v godot)")")/../.." && pwd)
front() { osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>/dev/null; }
back() { [[ -n "$PREV" && "$PREV" != Godot ]] && osascript -e "tell application \"$PREV\" to activate" >/dev/null 2>&1; }
PREV=$(front)
rm -f "$OUT/report.txt"
open -n -g -W -a "$APP" --args --path "$PWD" --resolution ${CHECK_RES:-1280x720} --log-file "$LOG" "res://$SCENE" -- --harness="res://$SPEC" --out="$OUT" $MODE ${=CHECK_ARGS:-} &
OPID=$!
for i in {1..60}; do sleep 0.2; [[ "$(front)" == Godot ]] && { back; break; }; done
wait $OPID
[[ "$(front)" == Godot ]] && back
CODE=1; grep -q "fail=0" "$OUT/report.txt" 2>/dev/null && CODE=0
END=$(date +%s)
echo "== build"
grep -E "built in| in [0-9]+ ms|trees in" "$LOG"
echo "== errors"
{ echo "$IMPORT_ERR"; grep -E "SCRIPT ERROR|ERROR:|WARNING:" "$LOG" | grep -vE "leaked|Leaked|PagedAllocator|resources still in use|RID allocations|ObjectDB|instance_notify_deleted|at exit" ; } | grep -v '^$' | sort | uniq -c | head -30
echo "== report ($((END-START))s, exit $CODE)"
cat "$OUT/report.txt" 2>/dev/null || echo "no report (crash?) — tail of log:" && tail -5 "$LOG"
echo "== sheet: $OUT/sheet.png"
exit $CODE
