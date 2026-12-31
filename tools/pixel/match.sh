#!/bin/bash
# 도트 거리의 모양을 받아 적는다. bash tools/pixel/match.sh /tmp/dump   (본편은 bones.sh 로 먼저 받아 적는다)
# bones.sh 처럼 복사본에서 돌려 여러 개 놓은 부재의 자리를 살린다. 저장소의 파일은 바꾸지 않는다.
set -e
cd "$(dirname "$0")/../.."; OUT=${1:-/tmp/dump}; T=$(mktemp -d); mkdir -p "$OUT" "$T/game/pixel" "$T/tools"
for f in $(ls -A game); do case $f in pixel) ;; .godot) cp -r game/.godot "$T/game/";; *) ln -s "$PWD/game/$f" "$T/game/$f";; esac; done
for f in $(ls -A game/pixel); do case $f in art) ln -s "$PWD/game/pixel/art" "$T/game/pixel/art";; *) cp -r "game/pixel/$f" "$T/game/pixel/";; esac; done
cp -r tools/pixel "$T/tools/pixel"
printf 'extends RefCounted\nstatic func put(many: MultiMesh,i: int,at: Transform3D) -> void:\n\tif not many.has_meta("at"): many.set_meta("at",{})\n\tmany.get_meta("at")[i] = at\n\tmany.set_instance_transform(i,at)\n' > "$T/game/pixel/Keep.gd"
cd "$T/game"; grep -rl "set_instance_transform(" pixel --include=*.gd | grep -v Keep.gd | xargs perl -pi -e 's/\b([A-Za-z_][\w.]*(?:\[[^\]]*\])*)\.set_instance_transform\(/preload("res:\/\/pixel\/Keep.gd").put($1,/g'
cd "$T"; godot --headless --path game --script ../tools/pixel/match_dump.gd -- "$OUT" --no-folk > "$OUT/pixel.log" 2>&1 || true; grep "\[match\]\|SCRIPT ERROR" "$OUT/pixel.log" | sort | uniq -c | head; rm -rf "$T"
