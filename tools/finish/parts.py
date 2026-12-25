"""색만 칠한 부재에 입히는 재질 네 겹을 만든다. 칠한 쇠, 나무, 시멘트, 회벽 차례로 위에서 아래로 쌓는다.

색을 얹는 그림이 아니라 빛에 반응하는 값이다. 한 겹은 1024 화소이고 이어 붙여도 이음매가 없다.
  r, g  표면의 기울기(법선의 x, y를 z로 나눈 것). 크게 보이도록 표준편차를 STEP 으로 맞춘다
  b     패인 곳의 그늘과 옅은 얼룩. 평균 .5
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


def layer(relief, stain, rough):
    relief = even(relief)
    h = height(relief)
    pit = np.clip(unit(h-blur(h, 24)), -3., 1.2)
    shade = unit(.75*pit+.65*unit(stain))
    out = np.dstack([relief*STEP+.5, shade[..., None]*.13+.5, unit(rough)[..., None]*.15+.5])
    return (np.clip(out, 0, 1)*255+.5).astype(np.uint8)


def metal(scans):
    """뿌린 칠의 귤껍질 같은 잔물결, 얇은 판의 너른 울렁임, 드문 흠"""
    peel = even(slope(noise(70, 190)))
    wave = even(slope(noise(3, 11)))
    nick = even(slope(np.clip(noise(20, 90)-2.5, 0, 1)))
    skin = peel*.55+wave*.85+nick*.45
    if scans:
        skin += even(lean(read(SCANS/"enamel_metal_NormalGL.jpg", "RGB")))*.6
    worn = cc0("Metal064", "Roughness")
    runs = noise(5, 60, (1., .10))
    return layer(skin, runs+.4*noise(3, 20), .8*unit(blur(worn, 90))+.7*runs+.3*noise(30, 160))


def wood(_scans):
    """결은 그림의 가로로 달린다. 무른 데가 먼저 닳아 결이 도드라진다."""
    face = unit(cc0("Wood098", "Color"))
    face = np.maximum(unit(face-blur(face, 3)), -1.5)
    fibre = noise(30, 330, (.04, 1.))
    split = np.clip(noise(12, 90, (.03, 1.))-1.9, 0, 1.2)
    relief = even(slope(fibre))*.8+even(slope(blur(face, 200)))*.5+even(slope(-split))*.7
    return layer(relief, face*.8+fibre*.5-2.5*split, fibre*.6-face*.5+2.*split)


def cement(scans):
    """흙손이 지나간 골, 공기 구멍, 거푸집 자국"""
    skin = even(lean(cc0("Concrete034", "NormalGL", "RGB")))+.45*even(lean(cc0("Concrete048", "NormalGL", "RGB")))
    if scans:
        skin = .55*skin+.8*even(lean(read(SCANS/"worn_cement_NormalGL.jpg", "RGB")))
    hole = np.clip(noise(50, 150)-2.3, 0, 1)
    skin += .5*even(slope(-hole))
    return layer(skin, unit(cc0("Concrete034", "Color"))+.6*noise(2, 9)-4.*hole, cc0("Concrete034", "Roughness")+.10*noise(2, 40))


def plaster(scans):
    """흙손으로 민 너른 물결 위의 고운 모래알"""
    skin = even(lean(cc0("Plaster001", "NormalGL", "RGB")))+.55*even(slope(noise(4, 24, (.6, 1.))))
    if scans:
        skin += .6*even(lean(read(SCANS/"dirty_plaster_NormalGL.jpg", "RGB")))+.4*even(lean(read(SCANS/"concrete_wall_NormalGL.jpg", "RGB")))
    return layer(skin, unit(cc0("Plaster001", "Color"))+.7*noise(1.5, 9), cc0("Plaster001", "Roughness")+.08*noise(2, 50))


if __name__ == "__main__":
    scans = "--scans" in sys.argv
    sheet = np.vstack([make(scans) for make in (metal, wood, cement, plaster)])
    path = SCANS/"finish_parts.webp" if scans else HOME/"textures/gen/finish_parts.webp"
    Image.fromarray(sheet, "RGBA").save(path, quality=90, alpha_quality=90, exact=True, method=5)
    print(path, sheet.shape, path.stat().st_size)
