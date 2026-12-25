"""기존판 작업 트리의 계단 양끝을 간이판과 같은 N288 기준점에 투영한다."""
import ast
import re
import sys
from pathlib import Path

import numpy as np

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / 'tools/validation'))
from n288 import frame

source = (root / 'game/world/f6/F6.gd').read_text()
district = Path(sys.argv[1]) / 'game/world/districts/harbor'


def compare(name, heading, file, origin, along, across, offset):
    text = (district / file).read_text()

    def vec(key):
        xyz = re.search(r'const ' + key + r' := Vector3\((.*?)\)', text)[1]
        return np.array(ast.literal_eval(xyz))

    count = int(re.search(r'const COUNT := (\d+)', text)[1]) if 'const COUNT' in text else 8
    rise = float(re.search(r'const RISE := ([.0-9]+)/', text)[1]) / count
    run = float(re.search(r'const RUN := ([.0-9]+)', text)[1])
    width = float(re.search(r'Vector3\(([.0-9]+),(?:1.92|.96),RUN', text)[1])
    targets = ast.literal_eval(re.search(r'reprojection\("' + name + r'",\d+,(.*)\)', source)[1])
    errors = []
    for index, *pixels in targets:
        # 8단/12단 등 서로 다른 단수는 전체 단수 대비 같은 비율로 가장 가까운 단을 선택.
        step = round(index * (count - 1) / targets[-1][0])
        for side in range(2):
            point = vec(origin) + vec(along)*step*run + vec(across)*(offset + width*(side-.5))
            point[1] += (step+1)*rise
            ray = frame(heading-24, -25) @ (point - [93.55, 31.20, -72.09])
            predicted = 320 + 320*ray[:2]/ray[2]
            errors.append(np.linalg.norm(predicted - pixels[2*side:2*side+2]))
    print(f'{name} {len(errors)}점 평균 {np.mean(errors):.2f}px 최대 {max(errors):.2f}px')


compare('stone', 315, 'GardenSteps.gd', 'FOOT', 'UPHILL', 'RIGHT', 0)
compare('wood', 45, 'PortSteps.gd', 'BASE', 'AXIS', 'OUT', .083)
