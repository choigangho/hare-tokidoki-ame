"""상점가에서 벽과 바닥에 튕긴 빛을 굽는다. 결과는 game/assets/light/arcade.bin 하나다.

python3 tools/light/bounce.py            굽기(그래픽카드 없이 5분쯤, 메모리 4GB)
python3 tools/light/bounce.py --rays 64  거칠게 빨리

마을 지도(tools/world/bake.py)가 먼저 있어야 한다. C++ 번역기(g++ 나 clang++), numpy, scipy 를 쓴다.
크기와 칸 수, 해의 시각은 game/world/Bounce.gd 에서 읽는다.
"""
import argparse
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'game/assets/light/arcade.bin'


def trace(model, note, rays, bounces, work):
    tool = work / 'bounce'
    maker = shutil.which('g++') or shutil.which('clang++')
    if not maker:
        raise SystemExit('C++ 번역기(g++ 나 clang++)가 필요합니다.')
    subprocess.run([maker, '-O3', '-march=native', '-ffast-math', '-std=c++17', '-pthread', '-o', tool, Path(__file__).with_name('bounce.cpp')], check=True)
    numbers = [*note['size'], *map(int, note['cells']), rays, bounces, len(note['lamps'])]
    for lamp in note['lamps']:
        numbers += lamp
    numbers.append(len(note['suns']))
    for sun in note['suns']:
        numbers += sun
    raw = work / 'raw.bin'
    subprocess.run([tool, model, raw, *map(str, numbers)], check=True)
    x, y, z = map(int, note['cells'])
    return np.fromfile(raw, 'f4').reshape(z, y, x, -1)


def pack(cells):
    # 벽 속의 칸은 가장 가까운 바깥 칸의 빛을 쓴다. 그대로 두면 벽 밑이 까맣게 물든다.
    inside = cells[..., -1] > .25
    near = distance_transform_edt(inside, return_distances=False, return_indices=True)
    light = cells[tuple(near)][..., :-1]
    light = light.reshape(*light.shape[:3], -1, 6)
    print(f'벽 속 {inside.mean():.0%}, 묶음 평균', np.round(light[..., :3].mean((0, 1, 2, 4)), 3))
    # 세기는 제곱근으로 눌러 0~255, 방향은 평균 세기에 대한 몫으로 1~255(128이 0)
    spans = np.maximum(np.quantile(light[..., :3], .9999, axis=(0, 1, 2, 4)), 1e-5).astype('<f4')
    power = np.sqrt(np.clip(light[..., :3]/spans[:, None], 0, 1))*255
    way = light[..., 3:]/np.maximum(light[..., :3].mean(-1, keepdims=True), 1e-6)
    bytes_ = np.concatenate([np.round(power), np.round(np.clip(way, -1, 1)*127)+128], -1).astype('u1')
    return spans.tobytes()+bytes_.tobytes()


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('--godot', default='godot')
    ask.add_argument('--rays', type=int, default=256)
    ask.add_argument('--bounces', type=int, default=5)
    ask.add_argument('--out', type=Path, default=OUT)
    ask.add_argument('--model', type=Path, help='이미 꺼낸 모형을 다시 쓴다')
    given = ask.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        model = given.model or work / 'model.bin'
        game = [given.godot, '--path', ROOT/'game', '--audio-driver', 'Dummy']
        if not model.exists():
            # 다 쓰고 스스로 끄므로 끝난 값은 보지 않고 파일을 본다.
            screen = ['xvfb-run', '-a'] if shutil.which('xvfb-run') and not os.environ.get('DISPLAY') else []
            subprocess.run([*screen, *game, '--rendering-method', 'gl_compatibility', '--script', 'res://tests/LightModel.gd', '--', '--old-look', '--out', model], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        note = Path(f'{model}.json')
        if not note.exists():
            raise SystemExit('상점가 모형을 꺼내지 못했습니다. 마을 지도가 있는지 확인하세요.')
        cells = trace(model, json.loads(note.read_text()), given.rays, given.bounces, work)
        (work/'plain.bin').write_bytes(pack(cells))
        given.out.parent.mkdir(parents=True, exist_ok=True)
        # 게임이 읽는 압축은 엔진으로 만든다.
        subprocess.run([*game, '--headless', '--script', 'res://tests/LightPack.gd', '--', work/'plain.bin', given.out.resolve()], check=True)
    print(f'{given.out} {given.out.stat().st_size/1e6:.1f} MB')


if __name__ == '__main__':
    main()
