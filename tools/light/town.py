"""마을 길 둘레에서 벽과 바닥에 튕긴 빛을 굽는다. 결과는 game/generated/light/ 의 조각 파일(64 m 한 칸에 하나)이다.
조각마다 바로 저장하고, 멈췄다 다시 켜면 남은 조각만 굽는다. 다 구우면 공유 폴더에 light-지문.tar 로 두어 bake.py 가 받아 쓴다.

python3 tools/light/town.py                       마을 전체
python3 tools/light/town.py --area 296 230 350 270   지도 좌표(동쪽, 북쪽)로 고른 넓이에 걸친 조각만
python3 tools/light/town.py --again               있는 조각도 새로 굽기
python3 tools/light/town.py --rays 48             거칠게 빨리

길이나 집을 크게 바꾼 뒤에만 그 자리를 다시 굽는다. 소품만 놓을 때는 그대로 둔다. 어긋나도 오류는 없고 옛 자리의 빛이 남을 뿐이다.

마을 지도(tools/world/bake.py)가 먼저 있어야 한다. C++ 번역기, numpy, scipy 를 쓴다.
자리, 칸, 해의 시각은 game/world/TownLight.gd 와 짝이다.
"""
import argparse
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt, maximum_filter, minimum_filter

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'world'))
import shelf  # noqa: E402

ROOT = shelf.ROOT

OUT = ROOT / 'game/generated/light'
CORNER = np.array([-64, -16, -400])
GRID = np.array([72, 20, 72])
BRICK, TILE, PLANES = 8, 8, 21
# 길 위로 이만큼까지 굽는다(m)
HIGH = 11
FAR = 60


def thin(p, ids, most, dice):
    """자잘한 세모가 많은 잎과 꽃은 일부만 남기고 그만큼 키운다. 빛을 가리는 넓이는 그대로다."""
    count = len(ids)//3
    if count <= most:
        return p, ids, None
    pick = dice.choice(count, most, replace=False)
    q = p[ids.reshape(-1, 3)[pick]]
    middle = q.mean(1, keepdims=True)
    q = middle+(q-middle)*min((count/most)**.5, 8)
    return q.reshape(-1, 3), np.arange(most*3), ids.reshape(-1, 3)[pick, 0]


def flatten(path, tones, dest, low, high):
    """꺼낸 모형을 세모 목록 파일로 편다. 한 줄에 꼭짓점 셋, 빛깔, 종류. low 와 high 사이의 넓이만 남긴다."""
    data = np.memmap(path, 'u1', 'r')
    dice = np.random.default_rng(1)
    at = 0

    def take(kind, count):
        nonlocal at
        part = np.frombuffer(data[at:at+4*count], kind)
        at += 4*count
        return part
    with open(dest, 'wb') as out:
        while at < len(data):
            sort, use, spots, order, places, mat = map(int, take('<u4', 6))
            wall, flat, how = np.array(tones[mat][:3], 'f4'), np.array(tones[mat][3:6], 'f4'), tones[mat][6]
            p = take('<f4', spots*3).reshape(-1, 3)
            paint = take('<f4', spots*4).reshape(-1, 4)[:, :3] if use else None
            ids = take('<i4', order) if order else np.arange(spots//3*3)
            ids = ids[:len(ids)//3*3]
            where = take('<f4', places*12).reshape(-1, 4, 3)
            if not len(ids):
                continue
            span = np.ptp(p, 0).max()
            some = p[ids[:9000]].reshape(-1, 3, 3)
            small = np.linalg.norm(np.cross(some[:, 1]-some[:, 0], some[:, 2]-some[:, 0]), axis=1).mean()/2 < 4e-4
            first = None
            if sort == 2 or small:
                p, ids, first = thin(p, ids, int(300*max(1, span)**2), dice)
            own = None
            if use and how:
                own = paint[ids[::3] if first is None else first]
                if how == 2:
                    own = np.where(own <= .04045, own/12.92, ((own+.055)/1.055)**2.4)
            for m in where:
                q = (p @ m[:3]+m[3])[ids].reshape(-1, 3, 3)
                if (q[..., 0].max() < low[0] or q[..., 0].min() > high[0] or q[..., 2].max() < low[2] or q[..., 2].min() > high[2]):
                    continue
                rows = np.empty((len(q), 13), '<f4')
                rows[:, :9] = q.reshape(-1, 9)
                n = np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0])
                up = np.abs(n[:, 1]) > .7*np.maximum(np.linalg.norm(n, axis=1), 1e-12)
                c = np.where(up[:, None], flat, wall)
                rows[:, 9:12] = np.clip(c if own is None else c*own, .02, .8)
                rows[:, 12] = sort
                out.write(rows.tobytes())
    return np.memmap(dest, '<f4', 'r').reshape(-1, 13)


def walked():
    """길 둘레에서 구울 조각. 이웃 조각까지 넉넉히 잡는다."""
    raw = (ROOT/'game/generated/walk.bin').read_bytes()
    x0, y0, w, h, scale = struct.unpack('<iiIII', raw[4:24])
    high = np.frombuffer(zlib.decompress(raw[24:]), '<i2').reshape(h, w)
    row, col = np.nonzero(high > -32768)
    y = high[row, col]/100
    bx = ((col/scale+x0-CORNER[0])//BRICK).astype(int)
    bz = ((-(row/scale+y0)-CORNER[2])//BRICK).astype(int)
    low, top = np.full((GRID[2], GRID[0]), 1e9), np.full((GRID[2], GRID[0]), -1e9)
    np.minimum.at(low, (bz, bx), y)
    np.maximum.at(top, (bz, bx), y)
    low, top = minimum_filter(low, 3), maximum_filter(top, 3)
    keep = np.zeros(GRID[::-1], bool)
    for z, x in zip(*np.nonzero(low < 1e8)):
        a, b = int((low[z, x]-1.5-CORNER[1])//BRICK), int((top[z, x]+HIGH-CORNER[1])//BRICK)
        keep[z, max(a, 0):b+1, x] = True
    return keep


def octa(way):
    way = way/np.maximum(np.abs(way).sum(-1, keepdims=True), 1e-9)
    x, y, z = np.moveaxis(way, -1, 0)
    under = y < 0
    x, z = (np.where(under, (1-np.abs(z))*np.where(x < 0, -1, 1), x), np.where(under, (1-np.abs(x))*np.where(z < 0, -1, 1), z))
    a, b = (np.clip(np.round((v+1)*7.5), 0, 15) for v in (x, z))
    return a+b*16


def pack(cells, bricks, keep):
    """칸마다 21바이트. TownLight.gd 의 셰이더와 짝"""
    n = len(bricks)
    grid = -np.ones(GRID[::-1], int)
    grid[bricks[:, 2], bricks[:, 1], bricks[:, 0]] = np.arange(n)
    lo, hi = bricks.min(0), bricks.max(0)+1
    size = (hi-lo)[::-1]*BRICK
    # 벽 속과 바닥 밑의 칸은 가장 가까운 바깥 칸의 빛을 쓴다.
    whole = np.zeros((*size, cells.shape[-1]), 'f4')
    known = np.zeros(size, bool)
    for i, b in enumerate(bricks-lo):
        s = tuple(slice(k*BRICK, k*BRICK+BRICK) for k in b[::-1])
        whole[s] = cells[i]
        known[s] = True
    good = known & (whole[..., -1] <= .25) & (whole[..., :3].sum(-1) > .02)
    near = distance_transform_edt(~good, return_distances=False, return_indices=True)
    whole = whole[tuple(near)]
    # 구운 자리의 바깥 끝 4 m 는 하늘빛 지도로 서서히 넘어간다.
    a, b = np.maximum(lo-1, 0), np.minimum(hi+1, GRID)
    wide = keep[a[2]:b[2], a[1]:b[1], a[0]:b[0]].repeat(BRICK, 0).repeat(BRICK, 1).repeat(BRICK, 2)
    trust = np.clip(distance_transform_edt(wide)/4, 0, 1)
    off = ((lo-a)*BRICK)[::-1]
    trust = trust[off[0]:off[0]+size[0], off[1]:off[1]+size[1], off[2]:off[2]+size[2]]
    light = whole[..., :-1].reshape(*size, -1, 6)
    power, way = light[..., :3], light[..., 3:]
    mean = power.mean(-1)
    out = np.empty((*size, PLANES), 'f4')
    sky = power[..., 0, :]
    out[..., 0] = np.sqrt(np.clip(mean[..., 0]/1.2, 0, 1))*255
    out[..., 1:3] = sky[..., :2]/np.maximum(sky.sum(-1, keepdims=True), 1e-6)*255
    out[..., 3:6] = np.clip(way[..., 0, :]/np.maximum(mean[..., 0, None], 1e-6), -1, 1)*127+128
    out[..., 6] = trust*255
    suns = power[..., 3:, :]
    warm = suns.sum(-2)+1e-5*np.array([.4, .33, .27])
    out[..., 7:9] = warm[..., :2]/warm.sum(-1, keepdims=True)*255
    out[..., 9:15] = np.sqrt(np.clip(mean[..., 3:]/.6, 0, 1))*255
    out[..., 15:21] = octa(way[..., 3:, :])
    # 눈에 띄지 않는 잔 차이를 깎아 파일을 절반으로 줄인다.
    for part, step in ((slice(0, 3), 4), (slice(3, 6), 16), (slice(7, 9), 4), (slice(9, 15), 6)):
        out[..., part] = np.round(out[..., part]/step)*step
    out[..., 15:21][out[..., 9:15] < 24] = 119
    out = np.round(np.clip(out, 0, 255)).astype('u1')
    body = np.empty((n, PLANES, BRICK**3), 'u1')
    for i, b in enumerate(bricks-lo):
        s = tuple(slice(k*BRICK, k*BRICK+BRICK) for k in b[::-1])
        body[i] = out[s].reshape(-1, PLANES).T
    return body


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('--godot', default='godot')
    ask.add_argument('--rays', type=int, default=128)
    ask.add_argument('--bounces', type=int, default=4)
    ask.add_argument('--area', type=float, nargs=4, metavar=('서', '남', '동', '북'))
    ask.add_argument('--again', action='store_true')
    ask.add_argument('--model', type=Path, help='꺼낸 모형을 둘 자리. 이미 있으면 다시 쓴다')
    given = ask.parse_args()
    maker = shutil.which('g++') or shutil.which('clang++')
    if not maker:
        raise SystemExit('C++ 번역기(g++ 나 clang++)가 필요합니다.')
    keep = walked()
    spots = np.argwhere(keep)[:, ::-1]
    tiles = {}
    for b in spots:
        tiles.setdefault((b[0]//TILE, b[2]//TILE), []).append(b)
    whole = list(tiles)
    if given.area:
        w, s, e, n = given.area
        side = BRICK*TILE
        tiles = {t: v for t, v in tiles.items() if t[0]*side+CORNER[0] < e and (t[0]+1)*side+CORNER[0] > w and t[1]*side+CORNER[2] < -s and (t[1]+1)*side+CORNER[2] > -n}
    if not given.again:
        tiles = {t: v for t, v in tiles.items() if given.area or not (OUT/f'{t[0]}_{t[1]}.bin').exists()}
    if not tiles:
        print('구울 조각이 없음')
        return
    print(f'조각 묶음 {len(tiles)}개, 칸 {sum(map(len, tiles.values()))*BRICK**3/1e6:.2f}백만')
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        model = given.model or work/'model.bin'
        game = [given.godot, '--path', ROOT/'game', '--audio-driver', 'Dummy']
        note = Path(f'{model}.json')
        if not note.exists():
            screen = ['xvfb-run', '-a'] if shutil.which('xvfb-run') and not os.environ.get('DISPLAY') else []
            subprocess.run([*screen, *game, '--rendering-method', 'gl_compatibility', '--script', 'res://tests/TownLight.gd', '--', '--old-look', '--out', model], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not note.exists():
            raise SystemExit('마을 모형을 꺼내지 못했습니다. 마을 지도가 있는지 확인하세요.')
        note = json.loads(note.read_text())
        suns = note['suns']
        every = np.concatenate(list(map(np.array, tiles.values())))
        mesh = flatten(model, note['tones'], work/'mesh.bin', CORNER+every.min(0)*BRICK-FAR, CORNER+(every.max(0)+1)*BRICK+FAR)
        low, high = mesh[:, [0, 3, 6]].min(1), mesh[:, [0, 3, 6]].max(1)
        near, far = mesh[:, [2, 5, 8]].min(1), mesh[:, [2, 5, 8]].max(1)
        print(f'세모 {len(mesh)/1e6:.1f}백만')
        tool = work/'bounce'
        subprocess.run([maker, '-O3', '-march=native', '-ffast-math', '-std=c++17', '-pthread', '-o', tool, Path(__file__).with_name('bounce.cpp')], check=True)
        OUT.mkdir(parents=True, exist_ok=True)
        sky = [v for sun in suns for v in sun]
        for (tx, tz), bricks in sorted(tiles.items()):
            bricks = np.array(bricks)
            a = CORNER+bricks.min(0)*BRICK-FAR
            b = CORNER+(bricks.max(0)+1)*BRICK+FAR
            pick = (high > a[0]) & (low < b[0]) & (far > a[2]) & (near < b[2])
            mesh[pick].tofile(work/'part.bin')
            z, y, x = np.mgrid[0:BRICK, 0:BRICK, 0:BRICK]
            cell = np.stack([x, y, z], -1).reshape(-1, 3)
            points = (CORNER+bricks[:, None]*BRICK+cell+.5).astype('<f4')
            points.tofile(work/'spots.bin')
            numbers = [1, 1, 1, 1, 1, 1, given.rays, given.bounces, 0, len(suns), *sky, 1]
            subprocess.run([tool, work/'part.bin', work/'raw.bin', *map(str, numbers), work/'spots.bin'], check=True, stderr=subprocess.DEVNULL)
            cells = np.fromfile(work/'raw.bin', '<f4').reshape(len(bricks), BRICK, BRICK, BRICK, -1)
            body = pack(cells, bricks, keep)
            plain = bricks.astype('<u2').tobytes()+body.tobytes()
            (work/'plain.bin').write_bytes(plain)
            # 게임이 읽는 압축은 엔진으로 만든다.
            subprocess.run([*game, '--headless', '--script', 'res://tests/LightPack.gd', '--', work/'plain.bin', work/'tight.bin'], check=True, stdout=subprocess.DEVNULL)
            dest = OUT/f'{tx}_{tz}.bin'
            part = dest.with_suffix('.part')
            part.write_bytes(struct.pack('<I', len(bricks))+(work/'tight.bin').read_bytes())
            part.replace(dest)
            print(f'{dest.name} 조각 {len(bricks)}, 세모 {pick.sum()/1e6:.1f}백만, {dest.stat().st_size/1e6:.2f} MB', flush=True)
    # 마을이 다 모였을 때만 나눠 쓴다.
    if all((OUT/f'{x}_{z}.bin').exists() for x, z in whole):
        shelf.lend_light()


if __name__ == '__main__':
    main()
