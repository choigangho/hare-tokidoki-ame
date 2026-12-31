#!/bin/bash
# 본편을 창 없이 세워 모양을 통째로 받아 적는다. bash tools/pixel/bones.sh /tmp/dump
# 창 없는 실행은 여러 개 놓은 부재의 자리를 버리므로, 본편 코드의 복사본에서 자리를 따로 적어 두게 고쳐 돌린다. 본편은 건드리지 않는다.
set -e
cd "$(dirname "$0")/../.."; OUT=${1:-/tmp/dump}; T=$(mktemp -d); mkdir -p "$OUT" "$T/game" "$T/tools"
for f in $(ls -A game); do case $f in world) cp -r game/world "$T/game/";; .godot) cp -r game/.godot "$T/game/";; *) ln -s "$PWD/game/$f" "$T/game/$f";; esac; done
cp -r tools/pixel "$T/tools/pixel"
cat > "$T/game/world/Keep.gd" <<'G'
extends RefCounted
static func put(many: MultiMesh,i: int,at: Transform3D) -> void:
	if not many.has_meta("at"): many.set_meta("at",{})
	many.get_meta("at")[i] = at
	many.set_instance_transform(i,at)
G
cd "$T/game"; grep -rl "set_instance_transform(" world --include=*.gd | grep -v Keep.gd | xargs perl -pi -e 's/\b([A-Za-z_][\w.]*(?:\[[^\]]*\])*)\.set_instance_transform\(/preload("res:\/\/world\/Keep.gd").put($1,/g'
cd "$T"; godot --headless --path game --script ../tools/pixel/bones_dump.gd -- "$OUT" 2>&1 | grep "\[bones\]"; rm -rf "$T"
