"""도트 상점가의 소리를 CC0 녹음에서 잘라 만든다 → game/pixel/sound/
    python3 tools/pixel/sound.py
발소리, 삐걱임, 바탕 소리는 game/assets/audio/story 에 있는 것을 그대로 쓴다(game/pixel/Ears.gd).
여기서는 거기에 없는 것만 만든다. 자르고 고르는 법은 tools/story/sound/make.py 와 같다. 출처는 game/pixel/sound/CREDITS.md."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'story/sound'))
import make
from make import FOLEY, bed, clean, even, fade, flat, load, loop, many, save, tone

make.OUT = make.ROOT / 'game/pixel/sound'
PIXEL = make.Path('/mnt/project-files/audio/pixel_src')


def cut(number, a, b, low=90):
    return tone(load(FOLEY / f'{number}.ogg', a, b), low, 0)


def book():
    many('page', [cut(397548, 0, .5, 200), cut(346835, .05, .52, 200), cut(119127, .05, .98, 200), cut(136778, .75, 1.75, 200)], .01, .12, 12.)
    many('shut', [cut(256472, .42, .82), cut(256472, 2.5, 2.95), cut(235588, .42, .8), cut(399669, 1.25, 1.75)], .006, .12, 12.)
    many('pull', [cut(688707, .05, .4, 150), cut(688707, 1.42, 1.78, 150), cut(688707, 3.5, 3.92, 150)], .02, .1, 11.)
    many('put', [cut(873911, .55, .95), cut(873911, 1.52, 1.9), cut(873911, 2.42, 2.8)], .004, .12, 12.)
    many('tick', [cut(151778, .094, .2, 1200), cut(151778, .094, .2, 1700)], .002, .05, 12.)


def ramen():
    wok = tone(load(PIXEL / '679946.ogg'), 220, 0)
    boil = tone(load(PIXEL / '238830.ogg'), 80, 0)
    save('bed_wok', loop(bed(flat(wok, .8)[:int(26 * make.R)]), 1.5))
    save('bed_boil', loop(bed(flat(boil, 3.)), 1.5))
    save('bed_diners', loop(bed(flat(tone(load(PIXEL / '394678.ogg', 24, 84), 140, 3600), 2.)), 2.), 3)      # 말소리는 뭉개서 웅성임만 남긴다
    at = lambda n, low, *rows: [tone(load(PIXEL / f'{n}.ogg', a, b), low, 0) for a, b in rows]
    many('sizzle', at(679946, 500, (1., 1.7), (5.2, 5.9), (11.3, 12.), (20.4, 21.1)), .06, .45, 12.)
    many('clank', at(238830, 300, (5., 5.35), (9.9, 10.2), (11.38, 11.7), (12.55, 12.9)), .004, .2, 11.)
    many('slurp', at(204114, 260, (14.1, 14.8), (15.9, 16.8), (18.7, 19.3), (24.1, 25.3)), .06, .14, 11.)
    many('bowl', at(264760, 160, (2.36, 2.85), (12.36, 12.8), (13.6, 14.1), (18.75, 19.3), (51.75, 52.3)), .006, .16, 12.)
    many('flick', [tone(load(make.AUDIO / f'story/step_water_{i}.ogg'), 700, 0)[:int(.35 * make.R)] for i in (0, 2, 5, 8)], .01, .15, 11.)


def slope():
    """비탈의 저녁(QuietSound.gd)"""
    at = lambda n, low, high, a, b: tone(load(PIXEL / f'{n}.mp3', a, b), low, high)
    many('plane', [at(847375, 240, 3800, a, a + .72) for a in (1.43, 5.52, 10.12, 14.02, 19.22)], .03, .12, 10.)      # 대패로 한 번 미는 소리. 널과 마당을 건너 오니 높은 쪽을 눌렀다
    save('pass_0', fade(even(at(872621, 130, 2600, 27., 49.5), -14., 9.), 4., 4.5))      # 건널목의 종, 지나가는 전철(12초에 가장 크다), 차단기가 오르고 조용해진다
    save('bed_static', loop(bed(tone(at(805685, 420, 2200, 59., 67.5), 420, 2200)), 1.))      # 작은 스피커로 듣는 잡음. 방송이 안 섞인 데만
    save('bed_insect', loop(bed(at(365257, 2300, 5200, 2., 58.)), 2.))
    many('furin', [fade(clean(at(501168, 1900, 9000, .37, 4.2), 2.), .004, 1.2)], .004, 1.2, 14.)


if __name__ == '__main__':
    book()
    ramen()
    slope()
