"""마을의 새 리그에서 독립 실행용 4초 비행 GLB를 생성한다."""
import argparse
from pathlib import Path
from math import sin, cos, tau
import numpy as np
from glb import GLB, ASSETS, rot

# 원본 이름, 배율, 기준 속력(m/s), 날갯짓 빈도(Hz), 어깨 회전 진폭(도)
params = {'pigeon': ('pigeon', 0.91, 14, 6.2, 49),
          'gull': ('gull', 1.25, 11, 3.25, 34),
          'crow': ('pigeon', 1.12, 10, 3.9, 46),
          'falcon': ('gull', 0.96, 19, 5.2, 39),
          'sparrow': ('sparrow', 0.48, 8, 9.4, 53)}


def smooth(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)


def window(t, a, b, c, d):
    return smooth((t - a) / (b - a)) * smooth((d - t) / (d - c))


def reshape(g, n):
    fal = n == 'falcon'
    for m in g.d['meshes']:
        part = m['name']
        if part == 'Folded':
            continue
        a = m['primitives'][0]['attributes']
        v = g.read(a['POSITION']).copy()
        x, y, z = v.T
        cols = g.read(a['COLOR_0']).copy()
        rgb = cols[:, :3]
        shade = 0.83 + 0.35 * rgb.mean(1)
        if part == 'Eyes':
            if fal:
                rgb[rgb.mean(1) > 0.12] = [0.99, 0.56, 0.03]
            else:
                rgb[:] *= 0.56
        elif fal:
            rgb[:] = [0.052, 0.085, 0.14]
            if part == 'Wings':
                u = np.clip((abs(x) - 0.22) / 0.3, 0, 1)
                z[:] = z * (1.3 - 1.08 * u ** 2) + 0.072 * u ** 2
                rgb[abs(x) > 0.35] = [0.028, 0.04, 0.065]
                rgb[(y < 0.137) & (abs(x) < 0.38)] = [0.28, 0.28, 0.27]
            elif part == 'Tail':
                rgb[np.cos(148 * z) > 0.1] = [0.16, 0.18, 0.2]
                x *= 1.14
            elif part in ['Skin', 'Down']:
                breast = (y < 0.134 - 0.18 * z) & (z > -0.158)
                rgb[breast] = [0.9, 0.72, 0.48]
                rgb[breast & (z > -0.065) & (np.cos(314 * z + 30 * y) > 0.42)] = [0.085, 0.06, 0.04]
                rgb[(z < -0.08) & (y > 0.165)] = [0.016, 0.022, 0.04]
                rgb[(z < -0.101) & (z > -0.13) & (y < 0.184) & (y > 0.137)] = [0.016, 0.022, 0.04]
                bill = np.maximum(0, -z - 0.155)
                rgb[bill > 0] = [1, 0.53, 0.025]
                rgb[bill > 0.024] = [0.038, 0.031, 0.035]
                y -= 0.023 * (bill / 0.041) ** 3
                z += bill * 0.34
            else:
                rgb[:] = [0.9, 0.45, 0.032]
        else:
            rgb[:] = [0.021, 0.026, 0.044]
            if part == 'Wings':
                z[:] = 1.25 * z + 0.012 * (abs(x) / 0.39) ** 2
                x[:] *= 1 + 0.14 * np.clip((abs(x) - 0.17) / 0.21, 0, 1)
                rgb[abs(x) > 0.26] = [0.009, 0.012, 0.022]
            elif part == 'Tail':
                z[:] += 0.14 * np.maximum(z - 0.11, 0)
                x *= 1.36
            elif part in ['Skin', 'Down']:
                y[:] += 0.26 * np.maximum(0.124 - y, 0)
                rgb[y > 0.145] = [0.012, 0.017, 0.025]
                bill = np.maximum(0, -z - 0.14)
                z -= 1.81 * bill
                y -= 0.007 * (bill / 0.032) ** 2
                rgb[bill > 0] = [0.006, 0.008, 0.011]
            else:
                rgb[:] = [0.012, 0.009, 0.009]
        rgb *= shade[:, None]
        a['POSITION'] = g.add(v, 'VEC3', limits=True)
        a['COLOR_0'] = g.add(np.clip(cols, 0, 1), 'VEC4')


# Chronos-Bird-Flight의 위·아래 전환점 사이 시간 비율만 쓴다. flight.md 참조.
peaks = np.array([124, 309, 460, 646, 805, 990, 1145, 1351, 1500, 1706, 1840, 2020, 2169])
beats = (peaks - peaks[0]) * 6 / (peaks[-1] - peaks[0])


def motion(n, t):
    hz = params[n][3]
    phase = tau * (6 * (hz * t // 6) + np.interp(hz * t % 6, beats, np.arange(13) / 2))
    drive = 1
    bank = 0
    pitch = 0
    fold = 0
    rise = 0
    scan = 0
    glide = 7
    tail = 0
    if n == 'gull':
        drive = 1 - window(t, 0.81, 1.25, 3.15, 3.56)
        bank = 16 * sin(1.38 * t)
        rise = 0.26 * sin(1.38 * t)
        scan = -15 * (1 - drive)
        pitch = 3 * cos(1.38 * t)
    elif n == 'crow':
        drive = 1 - 0.78 * window(t, 2.22, 2.49, 2.82, 3.05)
        bank = 6 * sin(2 * t)
        scan = -17 * window(t, 1, 1.5, 1.85, 2.15)
        pitch = 3
        rise = 0.13 * sin(2 * t)
    elif n == 'falcon':
        drive = 1 - window(t, 0.39, 0.75, 3.36, 3.68)
        fold = window(t, 0.91, 1.57, 2.32, 2.91)
        pitch = -53 * window(t, 0.69, 1.68, 2.16, 3.15) + 13 * window(t, 2.82, 3.22, 3.4, 4)
        bank = 19 * sin(2 * t) * (1 - drive)
        tail = -9 * window(t, 2.49, 2.76, 3.03, 3.34)
        glide = 5
        scan = -15 * window(t, 0.1, 0.53, 0.89, 1.52)
    elif n == 'sparrow':
        u = t * 1.53 % 1
        fold = window(u, 0.45, 0.61, 0.86, 1)
        drive = 1 - fold
        rise = -0.081 * cos(tau * (u - 0.12))
        pitch = 8 * sin(tau * (u - 0.12))
        bank = 4 * cos(5 * t)
    else:
        bank = 10 * sin(2.3 * t)
        pitch = 3 * cos(2 * t)
        rise = 0.12 * sin(2 * t)
        drive = 0.92 + 0.08 * cos(3 * t)
    return (phase, drive, bank, pitch, fold, rise, scan, glide, tail)


def build(n, out):
    src, sc, speed, _, amp = params[n]
    g = GLB(ASSETS / ('bird_' + src + '.glb'))
    if n in ['crow', 'falcon']:
        reshape(g, n)
    g.nodes[g.ids['Folded']] = {'name': 'Folded'}
    g.nodes[-1].update(scale=[sc] * 3, name=n + '_rig')
    times = np.arange(385) / 96
    # 급강하 구간에서 몸통 각도에 맞춰 위치를 적분한다.
    path = np.zeros((len(times), 3))
    for i, t in enumerate(times[:-1]):
        _, _, _, pitch, fold, *_ = motion(n, t + 1 / 192)
        a = np.deg2rad(pitch if n == 'falcon' else 0)
        path[i + 1] = path[i] + speed / 96 * (1 + 0.72 * fold if n == 'falcon' else 1) * np.array([0, sin(a), -cos(a)])

    def pose(u):
        t = 4 * u
        q, d, bank, pitch, fold, rise, scan, glide, tail = motion(n, t)
        up = (1 - sin(q)) / 2
        heave = -0.019 * d * cos(q - 0.55)
        # 날개를 내릴 때 몸 뒤가 올라가며 머리는 반대 방향으로 기울인다.
        f = {
            ('root', 'translation'): path[round(t * 96)] / sc + [0, rise + heave, 0],
            ('all', 'translation'): [0, -0.13, 0],
            ('root', 'rotation'): rot(pitch, 0, bank),
            ('body', 'rotation'): rot(1 - 3 * d * sin(q)),
            ('neck', 'rotation'): rot(-25 - 6 * fold),
            ('head', 'rotation'): rot(23 + scan - 0.33 * pitch + 3 * d * sin(q), 5 * sin(3 * t), -0.8 * bank),
            ('tail', 'rotation'): rot(tail + 4 * d * sin(q - 0.93), -0.26 * bank, 0),
        }
        for side, s in [('L', -1),
            ('R', 1)]:
            a = glide * (1 - d) + d * (amp * cos(q) + 6)
            sweep = d * (1 + 6 * up) + fold * (54 if n == 'falcon' else 68)
            wrist = d * (16 * sin(q - 0.38) - 18 * up) - (1 - d) * 11
            hand_sweep = d * (7 + 29 * up ** 2) + 10 * (1 - d) + fold * 14
            f['wing' + side, 'rotation'] = rot(-5 * d * sin(q), -s * sweep, s * a)
            f['hand' + side, 'rotation'] = rot(18 * d * sin(q) - 12 * fold, -s * hand_sweep, s * wrist)
            f['leg' + side, 'rotation'] = rot(-94)
        return f
    g.bake(n + '_flight', pose, 4, 96)
    g.save(out / (n + '.glb'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, required=True, help='생성할 GLB의 저장 폴더')
    parser.add_argument('--species', nargs='+', choices=list(params), default=list(params))
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name in args.species:
        build(name, args.out)
        print(args.out / (name + '.glb'))


if __name__ == '__main__':
    main()
