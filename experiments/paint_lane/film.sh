#!/usr/bin/env bash
# film.sh 폴더 장수 : 걷는 영상 장면을 둘로 나눠 찍음
cd "$(dirname "$0")"; mkdir -p "$1"; export VK_ICD_FILENAMES=${VK_ICD_FILENAMES-/usr/share/vulkan/icd.d/lvp_icd.json}; h=$(($2/2))
one() { xvfb-run -a -s "-screen 0 1280x720x24" godot --path . -- --walk "$1" --count "$2" --from "$3" --to "$4" --size 1280x720 --brush 2 2>&1 | grep -E "SCRIPT|SHADER|붓질"; }
one "$1" "$2" 0 $h & one "$1" "$2" $h "$2" & wait
