#!/bin/zsh
# 에디터를 L_Blockout 으로 켜서 75초 둔 뒤 닫으며, 언리얼 관련 프로세스 실제 메모리(top MEM, 압축 포함) 최고·마지막 값을 잰다.
#   tools/ue/measure_mem.sh <이름표>
ROOT=${0:A:h:h:h}
UE="/Users/Shared/Epic Games/UE_5.9/Engine/Binaries/Mac/UnrealEditor.app/Contents/MacOS/UnrealEditor"
LOG=${TMPDIR:-/tmp}/ue_mem_$1.log
UE_IDLE_SEC=${UE_IDLE_SEC:-75} "$UE" "$ROOT/ue/Asagiri/Asagiri.uproject" -ExecCmds="py $ROOT/tools/ue/idle_quit.py" -nosplash -stdout > $LOG 2>&1 &
pid=$!; peak=0; last=0; t0=$SECONDS
while kill -0 $pid 2>/dev/null; do
  # top MEM = 실제 사용량(압축된 메모리 포함). 단위 K/M/G 를 KB 로
  kb=$(top -l 1 -stats command,mem 2>/dev/null | grep -E "^(UnrealEditor|ShaderCompileW|zenserver)" | awk '{v=$NF; u=substr(v,length(v)); n=v+0; if(u=="G")n*=1048576; else if(u=="M")n*=1024; s+=n} END{print int(s)}')
  (( kb > peak )) && peak=$kb; (( kb > 0 )) && last=$kb
  sleep 3
done
echo "$1 peak_MB=$((peak/1024)) last_MB=$((last/1024)) secs=$((SECONDS-t0)) free_pages_now=$(vm_stat | awk '/Pages free/{print $3}')"
