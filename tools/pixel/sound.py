"""도트 상점가의 소리를 CC0 녹음에서 잘라 만든다 → game/pixel/sound/
    python3 tools/pixel/sound.py
발소리, 삐걱임, 바탕 소리는 game/assets/audio/story 에 있는 것을 그대로 쓴다(game/pixel/Ears.gd).
여기서는 거기에 없는 것만 만든다. 자르고 고르는 법은 tools/story/sound/make.py 와 같다. 출처는 game/pixel/sound/CREDITS.md."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'story/sound'))
import make
from make import FOLEY, load, many, tone

make.OUT = make.ROOT / 'game/pixel/sound'


def cut(number, a, b, low=90):
    return tone(load(FOLEY / f'{number}.ogg', a, b), low, 0)


def book():
    many('page', [cut(397548, 0, .5, 200), cut(346835, .05, .52, 200), cut(119127, .05, .98, 200), cut(136778, .75, 1.75, 200)], .01, .12, 12.)
    many('shut', [cut(256472, .42, .82), cut(256472, 2.5, 2.95), cut(235588, .42, .8), cut(399669, 1.25, 1.75)], .006, .12, 12.)
    many('pull', [cut(688707, .05, .4, 150), cut(688707, 1.42, 1.78, 150), cut(688707, 3.5, 3.92, 150)], .02, .1, 11.)
    many('put', [cut(873911, .55, .95), cut(873911, 1.52, 1.9), cut(873911, 2.42, 2.8)], .004, .12, 12.)
    many('tick', [cut(151778, .094, .2, 1200), cut(151778, .094, .2, 1700)], .002, .05, 12.)


if __name__ == '__main__':
    book()
