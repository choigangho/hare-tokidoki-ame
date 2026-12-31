#!/usr/bin/env bash
# shot.sh 이름.png 카메라 크기 [더할 옵션]
cd "$(dirname "$0")"; export VK_ICD_FILENAMES=${VK_ICD_FILENAMES-/usr/share/vulkan/icd.d/lvp_icd.json}
xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-method forward_plus -- --shot "$1" --cam "$2" --size "$3" "${@:4}" 2>&1 | grep -E "붓질|ERROR|error|at:" | head -20
