"""해의 높이마다 맑은 하늘의 빛깔을 셈해 game/assets/sky/air.png 에 담는다.

지구를 둘러싼 공기, 먼지, 오존이 햇빛을 흩고 삼키는 양을 시선을 따라 더한다. 지구 그림자와 해 반대편의
분홍 띠(비너스 벨트), 해가 진 뒤의 짙은 파랑(오존이 붉은 빛을 삼켜 생긴다)이 식에서 저절로 나온다.
식과 상수는 S. Hillaire, "A Scalable and Production Ready Sky and Atmosphere Rendering Technique"(2020)를 따랐다.

    python3 tools/sky/bake.py

가로는 해에서 돌아간 방위(0~180도), 세로는 올려다본 각(0~90도, 지평선 쪽이 촘촘함)이고 해의 높이마다 한 칸씩
아래로 이어 붙인다. 칸마다 평균 밝기로 나누고 해 둘레를 눌러 제곱근으로 담는다. 해의 높이에 따른 밝기는 게임(Sky.gd)이 정한다.
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/sky/air.png"
# 이 표와 Summer.gdshader 의 AIR_LOW, AIR_HIGH, AIR_ROWS, AIR_RANGE 가 같아야 한다.
SUNS = np.linspace(-18.0, 30.0, 33)
WIDE, HIGH = 64, 48
RANGE = 4.0
EARTH, TOP = 6360.0, 6460.0
# 빛의 세 파장(빨강, 초록, 파랑)이 1km 를 지날 때 흩어지거나 삼켜지는 몫
AIR = np.array([5.802, 13.558, 33.1]) * 1e-3
DUST, DUST_ALL = 3.996e-3 * 1.6, 4.44e-3 * 1.6
# 오존은 600nm 부근을 가장 많이 삼킨다. 화면의 빨강(610nm 안팎)에 맞춰 680nm 로 셈한 논문의 값보다 크게 잡는다.
OZONE = np.array([1.45, 1.85, 0.085]) * 1e-3
GROUND = 0.12


def amounts(height):
    height = np.maximum(height, 0.0)
    return (np.exp(-height / 8.0)[..., None], np.exp(-height / 1.2)[..., None],
            np.maximum(0.0, 1.0 - np.abs(height - 25.0) / 15.0)[..., None])


def loss(height):
    air, dust, ozone = amounts(height)
    return air * AIR + dust * DUST_ALL + ozone * OZONE


def reach(radius, up, ground=True):
    """그 자리에서 up(위를 향한 정도) 쪽으로 땅이나 공기 끝까지의 거리와 땅에 닿는지"""
    top = -radius * up + np.sqrt(np.maximum(0.0, radius**2 * (up**2 - 1) + TOP**2))
    inside = radius**2 * (up**2 - 1) + EARTH**2
    hit = (up < 0) & (inside > 0)
    floor = -radius * up - np.sqrt(np.maximum(0.0, inside))
    return (np.where(hit, floor, top) if ground else top), hit


def sunlight(radius, up, steps=48):
    """햇빛이 그 자리까지 오는 동안 남은 몫. 땅에 가리면 0"""
    far, _ = reach(radius, up)
    out = np.zeros(radius.shape + (3,))
    for i in range(steps):
        t = far * (i + 0.5) / steps
        out += loss(np.sqrt(radius**2 + t**2 + 2 * radius * t * up) - EARTH) * (far / steps)[..., None]
    # 해는 점이 아니어서 그림자의 가장자리가 0.5도쯤 번진다.
    edge = -np.sqrt(np.maximum(0.0, 1 - (EARTH / radius) ** 2))
    seen = np.clip((up - edge) / 0.0093 + 0.5, 0, 1)
    return np.exp(-out) * seen[..., None]


GRID_H = np.linspace(0, 1, 64) ** 2 * (TOP - EARTH - 0.02) + 0.01
GRID_UP = np.linspace(-1, 1, 512)
SHADE = sunlight(EARTH + np.repeat(GRID_H[:, None], 512, 1), np.repeat(GRID_UP[None], 64, 0))


def lookup(table, height, up):
    a = np.sqrt(np.clip((height - 0.01) / (TOP - EARTH - 0.02), 0, 1)) * (table.shape[0] - 1)
    b = (np.clip(up, -1, 1) + 1) / 2 * (table.shape[1] - 1)
    i, j = np.minimum(a.astype(int), table.shape[0] - 2), np.minimum(b.astype(int), table.shape[1] - 2)
    a, b = (a - i)[..., None], (b - j)[..., None]
    return ((table[i, j] * (1 - a) + table[i + 1, j] * a) * (1 - b)
            + (table[i, j + 1] * (1 - a) + table[i + 1, j + 1] * a) * b)


def bounced():
    """두 번 넘게 튄 빛. 높이와 해의 높이에 따라 한 번 셈해 둔다."""
    high = np.linspace(0, 1, 32) ** 2 * (TOP - EARTH - 0.02) + 0.01
    ups = np.linspace(-1, 1, 128)
    radius = EARTH + high[:, None, None]
    sun = ups[None, :, None]
    side = np.sqrt(1 - sun**2)
    n = 64
    k = np.arange(n) + 0.5
    y = 1 - 2 * k / n
    turn = k * np.pi * (1 + 5**0.5)
    x = np.sqrt(1 - y**2) * np.cos(turn)
    y, x = y[None, None], x[None, None]
    far, hit = reach(np.broadcast_to(radius, (32, 128, n)), np.broadcast_to(y, (32, 128, n)))
    through = np.ones((32, 128, n, 3))
    second, again = np.zeros_like(through), np.zeros_like(through)
    steps = 24
    for i in range(steps):
        t = far * (i + 0.5) / steps
        r = np.sqrt(radius**2 + t**2 + 2 * radius * t * y)
        up = (radius * sun + t * (sun * y + side * x)) / r
        air, dust, _ = amounts(r - EARTH)
        scatter = air * AIR + dust * DUST
        part = np.exp(-loss(r - EARTH) * (far / steps)[..., None])
        gain = through * scatter * (far / steps)[..., None]
        second += gain * lookup(SHADE, r - EARTH, up) / (4 * np.pi)
        again += gain
        through = through * part
    r = np.sqrt(radius**2 + far**2 + 2 * radius * far * y)
    up = (radius * sun + far * (sun * y + side * x)) / r
    second += (hit[..., None] * through * GROUND / np.pi) * lookup(SHADE, np.full(r.shape, 0.01), up) * np.maximum(up, 0)[..., None]
    return second.mean(2) / (1 - np.minimum(again.mean(2), 0.98))


def sky(sun_deg, many, steps=96):
    turn = np.radians(np.linspace(0, 180, WIDE))[None]
    look = np.radians(90 * np.linspace(0, 1, HIGH) ** 2)[:, None]
    y, flat = np.sin(look) + 1e-4, np.cos(look)
    s = np.radians(sun_deg)
    sun_y, sun_x = np.sin(s), np.cos(s)
    # 마을은 바다에서 60m 쯤 위다.
    start = EARTH + 0.06
    y = np.broadcast_to(y, (HIGH, WIDE))
    toward = flat * np.cos(turn)
    angle = np.clip(y * sun_y + toward * sun_x, -1, 1)
    far, _ = reach(np.full(y.shape, start), y, ground=False)
    phase_air = 3 / (16 * np.pi) * (1 + angle**2)
    g = 0.76
    phase_dust = 3 / (8 * np.pi) * (1 - g * g) * (1 + angle**2) / ((2 + g * g) * (1 + g * g - 2 * g * angle) ** 1.5)
    out, through = np.zeros((HIGH, WIDE, 3)), np.ones((HIGH, WIDE, 3))
    last = np.zeros_like(far)
    for i in range(steps):
        end = far * ((i + 1) / steps) ** 2
        t, width = (last + end) / 2, end - last
        last = end
        r = np.sqrt(start**2 + t**2 + 2 * start * t * y)
        up = (start * sun_y + t * angle) / r
        air, dust, _ = amounts(r - EARTH)
        light = lookup(SHADE, r - EARTH, up)
        glow = lookup(many, r - EARTH, up)
        source = light * (air * AIR * phase_air[..., None] + dust * DUST * phase_dust[..., None])
        source += glow * (air * AIR + dust * DUST)
        part = np.exp(-loss(r - EARTH) * width[..., None])
        out += through * source * ((1 - part) / np.maximum(loss(r - EARTH), 1e-9))
        through = through * part
    return out


def main():
    many = bounced()
    rows = []
    for sun in SUNS:
        tone = sky(sun, many)
        mean = tone.mean()
        tone /= mean
        # 해 둘레는 다른 곳보다 수십 배 밝다. 빛깔을 지키면서 밝기만 눌러 여덟 비트에 담는다.
        tone /= 1 + 0.45 * (tone @ [0.21, 0.72, 0.07])[..., None]
        rows.append(np.sqrt(np.clip(tone / RANGE, 0, 1)))
        print(f"{sun:6.1f}도  평균 밝기 {mean:.2e}  머리 위 {np.round(tone[-1, 0], 3)}")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.concatenate(rows) * 255 + 0.5).astype(np.uint8)).save(OUT)
    print(OUT, WIDE, HIGH * len(SUNS))


if __name__ == "__main__":
    main()
