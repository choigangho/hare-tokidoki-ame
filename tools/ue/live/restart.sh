#!/bin/zsh
# 에디터 저장·종료 → C++ 빌드 → 다시 켜기(포트 8000 이 다시 열릴 때까지 기다림). 저장소 루트에서.
R=$PWD; UE="/Users/Shared/Epic Games/UE_5.9"
cat > /tmp/_asa_quit.py <<'P'
import unreal
unreal.EditorLoadingAndSavingUtils.save_dirty_packages(True, True)
unreal.SystemLibrary.quit_editor()
P
if lsof -i :8000 >/dev/null 2>&1; then python3 tools/ue/uemcp.py py /tmp/_asa_quit.py >/dev/null 2>&1; fi
for i in $(seq 1 60); do pgrep -x UnrealEditor >/dev/null || break; sleep 3; done
"$UE/Engine/Build/BatchFiles/Mac/Build.sh" AsagiriEditor Mac Development -Project="$R/ue/Asagiri/Asagiri.uproject" -WaitMutex > /tmp/_asa_build.log 2>&1
rc=$?; grep -E " error" /tmp/_asa_build.log | head -20; echo "build exit $rc"
[ $rc -ne 0 ] && exit $rc
open -a "$UE/Engine/Binaries/Mac/UnrealEditor.app" --args "$R/ue/Asagiri/Asagiri.uproject"
for i in $(seq 1 120); do lsof -i :8000 >/dev/null 2>&1 && break; sleep 5; done
echo "editor up"
