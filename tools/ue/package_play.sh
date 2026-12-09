#!/bin/zsh
# 내보낸 맥 게임 만들기(에디터 없이 도는 .app). 저장소 루트에서: tools/ue/package_play.sh
# - 에디터가 켜져 있으면 저장하고 닫음(8 GB 맥: 내보내기 중엔 에디터 못 씀). 처음엔 셰이더를 새로 구워서 오래 걸림(1시간 안팎).
# - 기본(플레이판): 에디터와 같은 가벼운 설정(포워드 렌더링·루멘 끔) 그대로 → 8 GB 맥에서 부드럽게. 결과 ~/Games/Asagiri/Mac
# - PLAY_PROFILE=movie: 내보내는 동안만 Config/DefaultEngine.ini 에 tools/ue/play/engine_play.ini(디퍼드·루멘·반사)를 덮음 → 영상 녹화용.
#   결과 ~/Games/AsagiriMovie/Mac. 끝나면 설정을 원래대로 되돌림.
set -u
R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"; UE="/Users/Shared/Epic Games/UE_5.9"; CFG="$R/ue/Asagiri/Config/DefaultEngine.ini"; PROFILE=${PLAY_PROFILE:-play}; OUT="$HOME/Games/Asagiri"; [ "$PROFILE" = movie ] && OUT="$HOME/Games/AsagiriMovie"
if lsof -i :8000 >/dev/null 2>&1; then
  printf 'import unreal\nunreal.EditorLoadingAndSavingUtils.save_dirty_packages(True, True)\nunreal.SystemLibrary.quit_editor()\n' > /tmp/_asa_quit.py
  python3 tools/ue/uemcp.py py /tmp/_asa_quit.py >/dev/null 2>&1
fi
for i in $(seq 1 60); do pgrep -x UnrealEditor >/dev/null || break; sleep 3; done
cp "$CFG" "$CFG.editor_backup"
trap 'mv -f "$CFG.editor_backup" "$CFG"; echo "설정 되돌림"' EXIT
[ "$PROFILE" = movie ] && python3 - "$CFG" "$R/tools/ue/play/engine_play.ini" <<'P'
import sys, re
cfg, ov = sys.argv[1], sys.argv[2]
lines = open(cfg).read().splitlines(); sec = None; want = {}
for l in open(ov).read().splitlines():
    l = l.strip()
    if not l or l.startswith(";"): continue
    if l.startswith("["): sec = l; want.setdefault(sec, {}); continue
    k, v = l.split("=", 1); want[sec][k] = v
out, sec, done = [], None, set()
for l in lines:
    s = l.strip()
    if s.startswith("["): sec = s
    if sec in want and "=" in s and not s.startswith(";"):
        k = s.split("=", 1)[0].lstrip("+-")
        if k in want[sec]: out.append(f"{k}={want[sec][k]}"); done.add((sec, k)); continue
    out.append(l)
for sec_, kv in want.items():
    rest = [f"{k}={v}" for k, v in kv.items() if (sec_, k) not in done]
    if rest: out += ["", sec_] + rest
open(cfg, "w").write("\n".join(out) + "\n")
P
# 이야기 표는 pak 안으로(내보낸 맥 게임은 샌드박스라 .app 밖 파일을 못 읽음). DefaultGame.ini 의 DirectoriesToAlwaysStageAsUFS=Story
mkdir -p "$R/ue/Asagiri/Content/Story" && cp "$R/ue/Asagiri/Story/story.json" "$R/ue/Asagiri/Content/Story/story.json"
"$UE/Engine/Build/BatchFiles/RunUAT.sh" BuildCookRun -project="$R/ue/Asagiri/Asagiri.uproject" -platform=Mac -clientconfig=Development \
  -build -cook -stage -pak -iostore -archive -archivedirectory="$OUT" -noP4 -utf8output -nocompileeditor -unattended 2>&1 | tee /tmp/_asa_package.log | grep -E "Error|error:|BUILD SUCCESSFUL|AutomationTool exiting" 
# 맥 archive 는 .app 만 옮기고 콘텐츠(Paks)를 빠뜨림 → 단계 폴더(StagedBuilds/Mac: .app + Asagiri/Content/Paks + Engine)를 통째로 옮김
rm -rf "$OUT/Mac" && mkdir -p "$OUT" && cp -R "$R/ue/Asagiri/Saved/StagedBuilds/Mac" "$OUT/Mac"
echo "결과: $OUT/Mac/Asagiri.app  (실행: open $OUT/Mac/Asagiri.app)"
