"""먼 구역을 대신하는 가벼운 모형(game/world/Far.gd)을 만든다. 마을을 구운 뒤에 돌린다.
python3 tools/far/bake.py 7,-5 5,-4      # 40m 네모의 번호(x/40, z/40). 결과는 game/generated/far/
결과에는 비공개 재질이 섞이므로 커밋하지 않는다.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

ROOT = Path(__file__).resolve().parents[2]
# 1m 의 화소 수와 판의 두께. tests/FarShots.gd 와 같아야 한다.
FINE = 10.
STEP = 2.
SIDES = {'px': (1, 0, 0), 'nx': (-1, 0, 0), 'pz': (0, 0, 1), 'nz': (0, 0, -1), 'py': (0, 1, 0)}
NAMES = list(SIDES)
BACK = np.array([SIDES[n] for n in NAMES], float)
UP = np.array([(0, 0, -1) if n == 'py' else (0, 1, 0) for n in NAMES], float)
RIGHT = np.cross(UP, BACK)
WIDE = 1024


def seen(folder, count):
    """삼각형마다 쉰일곱 쪽에서 보인 화소 수"""
    def one(at):
        ids = 0
        for part in range(7):
            image = np.array(Image.open(folder/f'ids/{at:02d}_{part}.png').convert('RGB'))
            for c in range(3):
                ids = ids | ((image[..., c] > 127).astype(np.int32) << (part*3+c))
        return np.bincount(ids[ids <= count], minlength=count+1)
    with ThreadPoolExecutor(2) as pool:
        return sum(pool.map(one, range(57)))[1:]


def outside(tris, shown):
    """밖에서 보이는 면만 남긴다. 작은 덩이는 통째로, 큰 덩이는 거의 안 보인 면만 버린다."""
    _, at = np.unique(np.round(tris.reshape(-1, 3)/.004).astype(int), axis=0, return_inverse=True)
    at = at.reshape(-1, 3)
    a = np.concatenate([at[:, 0], at[:, 1]])
    b = np.concatenate([at[:, 1], at[:, 2]])
    _, lump = connected_components(coo_matrix((np.ones(len(a)), (a, b)), shape=(at.max()+1,)*2), directed=False)
    mine = lump[at[:, 0]]
    return tris[(shown >= 6) & (np.bincount(mine, weights=shown)[mine] >= 150)]


def split(tri, axis, at):
    """축 방향 깊이 at 에서 자른다."""
    deep = tri@axis-at
    front, rear = [], []
    for i in range(3):
        a, b = tri[i], tri[(i+1) % 3]
        da, db = deep[i], deep[(i+1) % 3]
        (front if da >= 0 else rear).append(a)
        if da*db < 0:
            cut = a+(b-a)*(da/(da-db))
            front.append(cut)
            rear.append(cut)
    return [np.array([p[0], p[i], p[i+1]]) for p in (front, rear) for i in range(1, len(p)-1)]


def pack(folder):
    """삼각형마다 가장 바로 본 판을 골라 쓰는 자리만 그림 한 장에 모은다."""
    room = json.loads((folder/'box.json').read_text())
    size = np.array(room['size'])
    corner = np.array(room['at'])
    middle = corner+size/2
    tris = np.fromfile(folder/'tris.bin', '<f4').reshape(-1, 3, 3).astype(float)
    tris = outside(tris, seen(folder, len(tris)))
    top = np.maximum(BACK@corner, BACK@(corner+size))
    slices = [int(np.ceil(abs(BACK[i]@size)/STEP)) for i in range(5)]
    shots = {}

    def shot(time, side, k):
        key = time, side, k
        if key not in shots:
            shots[key] = np.array(Image.open(folder/f'{time}_{NAMES[side]}_{k:02d}.png').convert('RGBA'))
        return shots[key]

    # 고도의 앞면은 시계 방향이라 법선을 뒤집는다.
    ways = -np.cross(tris[:, 1]-tris[:, 0], tris[:, 2]-tris[:, 0])
    ways /= np.linalg.norm(ways, axis=1)[:, None]
    spots = np.array([[1/3, 1/3, 1/3], [.6, .2, .2], [.2, .6, .2], [.2, .2, .6]])

    def filled(tri, side, k):
        image = shot('day', side, k)
        high, wide = image.shape[:2]
        at = spots@tri-middle
        x = np.clip((at@RIGHT[side]*FINE+wide/2).astype(int), 0, wide-1)
        y = np.clip((high/2-at@UP[side]*FINE).astype(int), 0, high-1)
        return (image[y, x, 3] > 127).mean()

    work = list(zip(tris, ways))
    done = []
    while work:
        tri, way = work.pop()
        facing = BACK@way
        order = [s for s in np.argsort(-facing) if facing[s] > -.2][:3]
        first = order[0]
        deep = top[first]-tri@BACK[first]
        k = int(np.clip((deep.min()+deep.max())/2//STEP, 0, slices[first]-1))
        if deep.min() < k*STEP-.98 or deep.max() > k*STEP+2.98:
            work += [(part, way) for part in split(tri, BACK[first], top[first]-(deep.min()+deep.max())/2)]
            continue
        # 앞의 것에 가려 비어 있으면 다음 쪽에서 찾는다.
        best = 0, first, k
        for side in order:
            deep = top[side]-tri@BACK[side]
            at = int(np.clip(deep.mean()//STEP, 0, slices[side]-1))
            if deep.min() < at*STEP-1 or deep.max() > at*STEP+3:
                continue
            full = filled(tri, side, at)
            if full > best[0]+(0 if side == first else .3):
                best = full, side, at
            if full == 1:
                break
        done.append((tri, way, best[1], best[2]))
    tri = np.array([d[0] for d in done])
    way = np.array([d[1] for d in done])
    side = np.array([d[2] for d in done])
    layer = np.array([d[3] for d in done])
    at = np.zeros((len(done), 3, 2))
    boxes = []
    own = np.zeros(len(done), int)
    for s in range(5):
        if not (side == s).any():
            continue
        high, wide = shot('day', s, 0).shape[:2]
        mine = side == s
        at[mine, :, 0] = (tri[mine]-middle)@RIGHT[s]*FINE+wide/2
        at[mine, :, 1] = high/2-(tri[mine]-middle)@UP[s]*FINE
        for k in range(slices[s]):
            here = np.where(mine & (layer == k))[0]
            if not len(here):
                continue
            used = np.zeros((high+4, wide+4), bool)
            low = np.floor(at[here].min(1)).astype(int)-1
            far = np.ceil(at[here].max(1)).astype(int)+1
            for (x0, y0), (x1, y1) in zip(low, far):
                used[max(y0, 0):y1+1, max(x0, 0):x1+1] = True
            names, _ = nd.label(used)
            start = len(boxes)
            boxes += [(s, k, b[1].start, b[0].start, b[1].stop, b[0].stop) for b in nd.find_objects(names)]
            inside = np.clip((low+far)//2, 0, [wide+3, high+3])
            own[here] = start+names[inside[:, 1], inside[:, 0]]-1
    places = {}
    x = y = row = 0
    for i in sorted(range(len(boxes)), key=lambda i: boxes[i][3]-boxes[i][5]):
        _, _, x0, y0, x1, y1 = boxes[i]
        if x+x1-x0+2 > WIDE:
            x, y, row = 0, y+row, 0
        places[i] = x+1, y+1
        x += x1-x0+2
        row = max(row, y1-y0+2)
    # 압축한 그림을 반으로 줄여도 4의 배수가 되게 한다.
    tall = int(np.ceil((y+row)/8)*8)
    sheets = {}
    for time in ('day', 'night'):
        sheet = np.zeros((tall, WIDE, 4), np.uint8)
        for i, (s, k, x0, y0, x1, y1) in enumerate(boxes):
            piece = shot(time, s, k)[y0:y1, x0:x1]
            px, py = places[i]
            sheet[py:py+piece.shape[0], px:px+piece.shape[1]] = piece
        near = nd.distance_transform_edt(sheet[..., 3] < 128, return_distances=False, return_indices=True)
        sheets[time] = sheet[near[0], near[1], :3]
    Image.fromarray(sheets['day']).save(folder/'day.png')
    # 불을 끄고 찍은 밤에 남은 색은 스스로 빛나는 자리다. 한두 화소짜리 티는 지운다.
    lit = nd.binary_opening((sheets['night'] > 12).any(2))
    Image.fromarray(sheets['night']*lit[..., None].astype(np.uint8)).save(folder/'glow.png')
    shift = np.array([[places[i][0]-boxes[i][2], places[i][1]-boxes[i][3]] for i in range(len(boxes))])
    spot = (at+shift[own][:, None])/[WIDE, tall]
    np.concatenate([tri.reshape(-1, 3), np.repeat(way, 3, 0), spot.reshape(-1, 2)], 1).astype('<f4').tofile(folder/'model.bin')
    print(f"[far] {folder.name} 원래 삼각형 {room['triangles']}, 정점 {room['bytes']/1048576:.1f} MB, 그림 {WIDE}x{tall}", flush=True)


def main():
    cells = [a for a in sys.argv[1:] if ',' in a]
    if not cells:
        raise SystemExit(__doc__)
    godot = os.environ.get('GODOT', 'godot')
    game = [godot, '--path', ROOT/'game', '--audio-driver', 'Dummy']
    screen = ['xvfb-run', '-a'] if shutil.which('xvfb-run') and not os.environ.get('DISPLAY') else []
    with tempfile.TemporaryDirectory() as hold:
        work = Path(os.environ.get('FAR_WORK', hold))
        subprocess.run([*screen, *game, '--script', 'res://tests/FarShots.gd', '--', '--out', work, '--cells', '/'.join(cells)])
        done = [work/c.replace(',', '_') for c in cells if (work/c.replace(',', '_')/'ids/56_6.png').exists()]
        if len(done) < len(cells):
            print('[far] 찍지 못했거나 비어 있는 네모:', len(cells)-len(done))
        for folder in done:
            pack(folder)
        subprocess.run([*game, '--headless', '--script', 'res://tests/FarPress.gd', '--', work], check=True)


if __name__ == '__main__':
    main()
