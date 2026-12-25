"""녹나무 껍질. 가지런히 세로로 갈라지며 서로 이어지는 골을 만든다. 이어 붙여도 이음매가 없다.

  python3 tools/finish/bark.py    assets/textures/gen/kusu_bark_Color.png, kusu_bark_NormalGL.png
색은 골 속만 조금 짙고 고르다. 밝고 어두운 것은 요철이 빛을 받아 만든다.
"""
import numpy as np
from PIL import Image
from parts import HOME, blur, noise, unit

TONE = np.array([97, 84, 69])/255.
N = 512
# 골의 깊이. 기울기의 표준편차로 맞춘다.
DEEP = .55

if __name__ == "__main__":
    # 길게 늘인 물결이 0을 지나는 자리가 골이다. 골끼리 갈라졌다 만난다.
    wide = noise(17, 48, (1., .13))+.35*noise(50, 150, (1., .22))
    fine = noise(50, 130, (1., .15))+.5*noise(90, 240, (1., .4))
    crack = noise(20, 60, (.4, 1.))+.5*noise(60, 200)
    furrow = np.minimum(np.abs(wide)/1.1, 1.)**.7
    split = 1.-.45*np.exp(-(np.abs(crack)/.12)**1.5)
    high = blur(furrow*split+.16*unit(fine)*(.4+.6*furrow), 230.)
    high = np.asarray(Image.fromarray(high.astype(np.float32)).resize((N, N), Image.BOX))
    dx = np.roll(high, -1, 1)-np.roll(high, 1, 1)
    dy = np.roll(high, 1, 0)-np.roll(high, -1, 0)
    size = DEEP/dx.std()
    way = np.dstack([-dx*size, -dy*size, np.ones_like(high)])
    way /= np.linalg.norm(way, axis=2, keepdims=True)
    level = np.clip((high-np.percentile(high, 2))/np.ptp(np.percentile(high, [2, 98])), 0, 1)
    shade = .66+.40*level
    color = TONE*(shade/shade.mean())[..., None]
    for name, a in (("Color", color), ("NormalGL", way*.5+.5)):
        Image.fromarray((np.clip(a, 0, 1)*255+.5).astype(np.uint8)).save(HOME/f"textures/gen/kusu_bark_{name}.png")
    print("높이 편차 %.2f, 가로 기울기 %.2f, 세로 기울기 %.2f" % (unit(level).std(), (dx*size).std(), (dy*size).std()))
