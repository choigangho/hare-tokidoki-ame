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
godot --path . --resolution 1280x720 "res://$SCENE" -- --harness="res://$SPEC" --out="$OUT" > "$LOG" 2>&1
CODE=$?
END=$(date +%s)
echo "== build"
grep -E "built in| in [0-9]+ ms|trees in" "$LOG"
echo "== errors"
{ echo "$IMPORT_ERR"; grep -E "SCRIPT ERROR|ERROR:|WARNING:" "$LOG" | grep -vE "leaked|Leaked|PagedAllocator|resources still in use|RID allocations|ObjectDB|instance_notify_deleted|at exit" ; } | grep -v '^$' | sort | uniq -c | head -30
echo "== report ($((END-START))s, exit $CODE)"
cat "$OUT/report.txt" 2>/dev/null || echo "no report (crash?) — tail of log:" && tail -5 "$LOG"
echo "== sheet: $OUT/sheet.png"
exit $CODE
