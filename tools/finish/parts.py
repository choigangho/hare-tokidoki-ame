"""색만 칠한 부재에 입히는 재질 네 겹을 만든다. 칠한 쇠, 나무, 시멘트, 회벽 차례로 위에서 아래로 쌓는다.

색을 얹는 그림이 아니라 빛에 반응하는 값이다. 한 겹은 1024 화소이고 이어 붙여도 이음매가 없다.
  r, g  표면의 기울기(법선의 x, y를 z로 나눈 것). 크게 보이도록 표준편차를 STEP 으로 맞춘다
  b     패인 정도. 색에는 곱하지 않고 비침을 줄이는 데만 쓴다. 평균 .5
  a     거칠기의 차이. 평균 .5
기울기와 거칠기는 저장소의 CC0 스캔(assets/textures/cc0)에서 읽는다. 진짜 깊이는 shaders/PartLook.gdshaderinc 가 재질마다 정한다.

  python3 tools/finish/parts.py           저장소에 두는 것(assets/textures/gen/finish_parts.webp)
  python3 tools/finish/parts.py --scans   메가스캔을 받은 컴퓨터에서만 쓰는 것(assets/fab/scans/finish_parts.webp)
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

HOME = Path(__file__).resolve().parents[2]/"game/assets"
SCANS = HOME/"fab/scans"
N = 1024
STEP = .15
FREQ = np.hypot(*np.meshgrid(np.fft.fftfreq(N)*N, np.fft.fftfreq(N)*N))
dice = np.random.default_rng(12)


def unit(a):
    return (a-a.mean())/max(a.std(), 1e-9)


def noise(low, high, stretch=(1., 1.)):
    """한 장에 low~high 번 물결치는 잡음. stretch 가 작은 쪽으로는 길게 늘어난다."""
    fy, fx = np.meshgrid(np.fft.fftfreq(N)*N/stretch[1], np.fft.fftfreq(N)*N/stretch[0], indexing="ij")
    f = np.hypot(fx, fy)
    band = np.exp(-(np.log(np.maximum(f, 1e-6)/np.sqrt(low*high))/np.log(high/low)*2.)**2)/np.maximum(f, 1.)
    band[0, 0] = 0
    return unit(np.fft.ifft2(np.fft.fft2(dice.normal(size=(N, N)))*band).real)


def blur(a, cycles):
    return np.fft.ifft2(np.fft.fft2(a)*np.exp(-(FREQ/cycles)**2)).real


def read(path, mode):
    return np.asarray(Image.open(path).convert(mode).resize((N, N), Image.LANCZOS), float)/255.


def cc0(name, what, mode="L"):
    return read(HOME/f"textures/cc0/{name}/{name}_1K-JPG_{what}.jpg", mode)


def lean(rgb):
    """법선 그림을 기울기 두 장으로"""
    n = rgb*2.-1.
    z = np.maximum(n[..., 2], .25)
    out = np.dstack([n[..., 0]/z, n[..., 1]/z])
    return out-out.mean((0, 1))


def slope(height):
    dx = (np.roll(height, -1, 1)-np.roll(height, 1, 1))*.5
    dy = (np.roll(height, -1, 0)-np.roll(height, 1, 0))*.5
    # 그림의 아래가 v 의 양수라 y 를 뒤집는다.
    return np.dstack([-dx, dy])


def height(s):
    """기울기에서 높이를 되짚는다. 패인 곳의 그늘을 만들 때 쓴다."""
    fy, fx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
    dx, dy = np.fft.fft2(-s[..., 0]), np.fft.fft2(s[..., 1])
    under = (fx**2+fy**2)*2.*np.pi
    under[0, 0] = 1
    return np.fft.ifft2((-1j*fx*dx-1j*fy*dy)/under).real


def even(s):
    return s/max(s.std(), 1e-9)


def layer(relief, rough):
    relief = even(relief)
    h = height(relief)
    pit = np.clip(unit(h-blur(h, 60)), -3., 1.2)
    out = np.dstack([relief*STEP+.5, unit(pit)[..., None]*.13+.5, unit(rough)[..., None]*.15+.5])
    return (np.clip(out, 0, 1)*255+.5).astype(np.uint8)


def fine(s, cycles):
    """기울기에서 넓은 굴곡을 뺀다. 남기면 벽이 진흙을 바른 듯 울퉁불퉁해진다."""
    return even(np.dstack([s[..., i]-blur(s[..., i], cycles) for i in (0, 1)]))


def metal(scans):
    """롤러와 붓으로 칠한 얇은 막. 귤껍질 같은 잔물결과 드문 흠, 손이 닿아 매끈해진 자리"""
    peel = even(slope(noise(110, 330)))
    brush = even(slope(noise(20, 300, (1., .06))))
    chip = np.clip(noise(30, 110)-2.7, 0, .5)
    skin = peel*.75+brush*.45+even(slope(-blur(chip, 250)))*.5
    if scans:
        skin += fine(lean(read(SCANS/"enamel_metal_NormalGL.jpg", "RGB")), 12)*.5
    wipe = noise(2, 14)
    return layer(skin, .8*wipe+.5*noise(8, 90, (1., .12))+.35*unit(blur(cc0("Metal064", "Roughness"), 120))+3.*chip)


def wood(_scans):
    """결은 그림의 가로로 달린다. 무른 데가 먼저 닳아 결이 도드라진다."""
    face = unit(cc0("Wood098", "Color"))
    face = np.maximum(unit(face-blur(face, 3)), -1.5)
    fibre = noise(30, 330, (.04, 1.))
    split = np.clip(noise(12, 90, (.03, 1.))-1.9, 0, 1.2)
    relief = even(slope(fibre))*.8+even(slope(blur(face, 200)))*.5+even(slope(-split))*.7
    return layer(relief, fibre*.6-face*.5+2.*split)


def cement(scans):
    """모래알이 드러난 겉에 흙손 자국과 작은 공기 구멍"""
    sand = even(slope(np.maximum(noise(110, 330), -.6)))
    drag = even(slope(noise(14, 200, (.10, 1.))))
    hole = blur(np.clip(noise(45, 150)-2.35, 0, .8), 260)
    skin = sand*.85+drag*.30+fine(lean(cc0("Concrete034", "NormalGL", "RGB")), 25)*.55+even(slope(-hole))*.75
    if scans:
        skin += fine(lean(read(SCANS/"worn_cement_NormalGL.jpg", "RGB")), 25)*.6
    return layer(skin, .8*noise(3, 30)+.6*noise(60, 400)+5.*hole)


def plaster(scans):
    """뿜어 붙인 회벽. 3~8mm 알갱이가 빽빽하게 서고 사이사이가 패인다."""
    grain = noise(60, 170)
    grain = np.sqrt(np.clip(grain+.9, 0, None))
    skin = even(slope(blur(grain, 380)))+.45*even(slope(noise(200, 480)))
    if scans:
        skin += fine(lean(read(SCANS/"pebbledash_NormalGL.jpg", "RGB")), 25)*.5
    return layer(skin, .7*noise(3, 30)-.6*unit(grain))


if __name__ == "__main__":
    scans = "--scans" in sys.argv
    sheet = np.vstack([make(scans) for make in (metal, wood, cement, plaster)])
    path = SCANS/"finish_parts.webp" if scans else HOME/"textures/gen/finish_parts.webp"
    Image.fromarray(sheet, "RGBA").save(path, quality=90, alpha_quality=90, exact=True, method=5)
    print(path, sheet.shape, path.stat().st_size)
