#!/bin/bash
# 새 게임을 두 번 눌러 켠다(맥). 처음 놓는 법은 docs/work/STORY.md.
# 놀이용으로 따로 둔 폴더(.play-here 가 있는 곳)에서만 최신 main 을 받는다. 작업하던 폴더는 건드리지 않는다.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)" || exit 1
cd "$here" || exit 1
bin=""
for one in "$HOME/Downloads/Godot.app" "/Applications/Godot.app" "$HOME/Applications/Godot.app"; do
	[ -x "$one/Contents/MacOS/Godot" ] && bin="$one/Contents/MacOS/Godot" && break
done
if [ -z "$bin" ]; then
	echo "고도(Godot.app)를 찾지 못했습니다. 내려받기 폴더나 응용 프로그램 폴더에 있어야 합니다."
	exit 1
fi
if [ -f .play-here ]; then
	echo "새로 고친 것이 있는지 봅니다…"
	# 불러오기가 바꿔 놓는 .import 파일만 되돌린다.
	if git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 fetch -q origin main; then
		git checkout -q -- game && git checkout -q --detach origin/main || echo "새로 받지 못해 지난 판으로 켭니다."
	else
		echo "인터넷이 안 되어 지난 판으로 켭니다."
	fi
fi
now="$(git rev-parse HEAD)"
if [ "$(cat game/.godot/played 2>/dev/null)" != "$now" ]; then
	echo "준비하는 중입니다. 처음에는 몇 분 걸리고 다음부터는 바로 켜집니다."
	"$bin" --headless --path game --import >/tmp/hare_import.log 2>&1 && echo "$now" > game/.godot/played
fi
exec "$bin" --path game --fullscreen res://story/flow/Story.tscn "$@"
