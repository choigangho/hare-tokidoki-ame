"""동영상 장면(game/story/scenes/*/sound)의 소리를 녹음으로 갈고, 남은 것은 낮은 쿵 소리를 깎는다.
    python3 tools/story/sound/film.py            먼저 make.py 를 돌려 두어야 한다. scenes/*_sound.py 를 다시 돌렸으면 이것도 다시 돌린다.
이름과 길이를 그대로 두어 장면 코드의 때와 크기를 바꾸지 않아도 된다. 두 번 돌려도 결과가 같다(원본은 git 의 BASE 에서 읽는다)."""
import subprocess
import tempfile
from pathlib import Path
import numpy as np
import make
from make import R, bed, even, fade, load, loop, mix, piece, tone

ROOT = Path(__file__).resolve().parents[3]
SCENES = 'game/story/scenes'
BASE = '0a268fa9'


def old(name):
    where, file = name.split('/')
    raw = subprocess.run(['git', '-C', str(ROOT), 'show', f'{BASE}:{SCENES}/{where}/sound/{file}.ogg'], capture_output=True, check=True).stdout
    with tempfile.NamedTemporaryFile(suffix='.ogg') as f:
        f.write(raw); f.flush()
        return load(Path(f.name))


def put(name, x, q=3):
    where, file = name.split('/')
    make.OUT = ROOT / SCENES / where / 'sound'
    make.save(file, x, q)
    make.OUT = HOME


HOME = make.OUT
# 바탕: 이름 → [새 녹음, RMS dB]. 거의 들리지 않게 둔다. 정적이 앞에 나와야 한다.
BEDS = {'home/room': ('bed_room', -36), 'parking/night': ('bed_woods', -20), 'shrine/den': ('bed_deep', -34), 'buried/den': ('bed_deep', -34), 'boss/hall': ('bed_lobby', -24)}
# 한 번 나는 소리: 이름 → [(때, 크기, 창고 소리)…], 가장 큰 자리의 dB
ONES = {
    'parking/cloth': ([(0, 1, 'cloth_3')], -19), 'home/cloth': ([(0, 1, 'cloth_1'), (.62, .8, 'cloth_6'), (1.15, .6, 'cloth_soft_2')], -23),
    'parking/fall': ([(0, 1, 'fall_1'), (.02, .5, 'cloth_4')], -14), 'parking/shove': ([(0, 1, 'cloth_7'), (.05, .7, 'fall_3')], -15),
    'parking/skull': ([(0, 1, 'wood_knock_2')], -17), 'drive/trunk': ([(0, 1, 'knock_trunk')], -15),
    'shrine/pat': ([(0, 1, 'pat')], -17), 'shrine/drop': ([(0, 1, 'fall_0')], -18), 'shrine/shoe': ([(0, 1, 'cloth_soft_0')], -24),
    'shrine/soil0': ([(0, 1, 'soil_fall_0'), (.4, .4, 'crumbs_0')], -17), 'shrine/soil1': ([(0, 1, 'soil_fall_3'), (.4, .4, 'crumbs_2')], -17),
    'shrine/stab0': ([(0, 1, 'dig_in_2'), (.4, .5, 'dig_lift_1')], -18), 'shrine/stab1': ([(0, 1, 'dig_in_5'), (.4, .5, 'dig_lift_3')], -18),
    'strike/breath': ([(0, .6, 'breath_in_2'), (.45, 1, 'breath_out_3')], -21), 'strike/pull': ([(0, 1, 'cloth_9'), (.1, .4, 'cloth_soft_5')], -19)}
# 나머지는 이 아래(Hz)를 깎고, 가장 큰 자리를 이만큼(dB)으로 누른다. 엔진은 부르릉만 남기고 웅 하는 바닥은 뺀다.
TRIM = {'drive/pass': (75, -15), 'drive/cabin': (80, -26), 'drive/left': (80, -16), 'drive/chase': (80, -22), 'drive/dark': (80, -25), 'drive/stop': (70, -17),
        'family/cabin': (80, -21), 'family/hold': (85, -19), 'family/out': (80, -23), 'family/bay': (75, -17), 'home/shut': (95, -20), 'home/door': (80, -19),
        'strike/come': (75, -16), 'strike/doze': (80, -26), 'strike/hit': (75, -11), 'strike/idle': (45, -22), 'strike/idle_in': (45, -24),
        'strike/shovel': (90, -16), 'parking/lid': (95, -14), 'parking/hum': (90, -20), 'parking/latch': (90, -17), 'shrine/off': (90, -18), 'buried/under': (90, -15), 'buried/cry': (120, -18)}


def main():
    for name, (what, loud) in BEDS.items():
        n = len(old(name))
        x = np.tile(piece(what), n // len(piece(what)) + 1)[:n]
        put(name, fade(bed(x, loud), .8, .8))
    for name, (parts, loud) in ONES.items():
        n = len(old(name)) / R
        # 토막이 원래보다 길면 잘리지 않게 끝까지 둔다.
        long = max(n, max(when + len(piece(what)) / R for when, _, what in parts))
        put(name, fade(even(mix(long, *[(when, much, piece(what)) for when, much, what in parts]), loud, 12), .003, .08), 4)
    for name, (low, loud) in TRIM.items():
        x = tone(old(name), low, 0, 3)
        put(name, fade(even(x, loud, 11), .004, .02))
    # 손 씻는 물. 틀고 잠그는 데까지
    n = len(old('home/water'))
    x = np.tile(piece('basin'), 5)[:n]
    put('home/water', fade(even(x, -20, 11), .25, .5))
    drip = np.zeros(len(old('home/drip')))
    for i, when in enumerate((.4, 4.9, 9.1, 14.6, 18.7, 24.2)):
        y = piece(f'drip_{i}'); a = int(when * R); drip[a:a + len(y)] += y[:len(drip) - a]
    put('home/drip', even(drip, -22, 13))
    # 땅속에서 숨죽인 숨. 들키지 않으려고 참다가 짧게 쉰다.
    n = len(old('shrine/breath')); x = np.zeros(n); dice = make.rng(21); when = 1.; k = 0
    while when < n / R - 2:
        for name, gap, much in ((f'breath_in_{k % 5}', dice.uniform(.5, .8), .6), (f'breath_out_{k % 6}', dice.uniform(1.4, 3.4), .8)):
            y = piece(name); a = int(when * R); y = y[:n - a]; x[a:a + len(y)] += y * much; when += gap
        k += 1
        if k % 5 == 0: when += dice.uniform(3., 5.)
    put('shrine/breath', even(x, -21, 12))
    print('ok')


if __name__ == '__main__':
    main()
