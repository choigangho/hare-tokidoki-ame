#!/bin/zsh
# 게임만 따로 켜기(에디터 없이, 높은 화질). 저장소 루트에서: tools/ue/play_game.sh
# 8 GB 맥: 에디터가 켜져 있으면 저장하고 먼저 닫음(둘 다 켜면 메모리 부족).
# 조작: WASD 걷기 · 마우스 보기 · Shift 달리기 · Space 점프 · E 말 걸기 · F/왼클릭 사진 · Tab 노트 · Enter 대사 넘김 · R 막혔을 때
#       F5 가벼움 · F6 보통 · F7 높음(화질) · Esc 나가기
R=$PWD; UE="/Users/Shared/Epic Games/UE_5.9"
if lsof -i :8000 >/dev/null 2>&1; then
  printf 'import unreal\nunreal.EditorLoadingAndSavingUtils.save_dirty_packages(True, True)\nunreal.SystemLibrary.quit_editor()\n' > /tmp/_asa_quit.py
  python3 tools/ue/uemcp.py py /tmp/_asa_quit.py >/dev/null 2>&1
fi
for i in $(seq 1 60); do pgrep -x UnrealEditor >/dev/null || break; sleep 3; done
open -a "$UE/Engine/Binaries/Mac/UnrealEditor.app" --args "$R/ue/Asagiri/Asagiri.uproject" -game -windowed -ResX=1440 -ResY=900 -log
