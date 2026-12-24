"""받아 둔 메가스캔(FabLibrary)을 게임이 읽는 모양으로 바꾼다.

    python3 tools/fab/convert.py ~/hare-cache/FabLibrary

결과는 game/assets/fab/scans/ 에 쌓인다. 팹 약관은 원본만 따로 나누는 것을 막으므로 이 폴더는
저장소에 올리지 않는다(.gitignore). 파일이 없으면 HareScans 가 없다고 알리고 구역은 원래 재질을 쓴다.
쓰는 법은 docs/world/SCANS.md. Pillow 와 NumPy 가 필요하다.
"""
from pathlib import Path
import argparse
import json
import re
import struct

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'game/assets/fab/scans'
# 게임에서 부르는 이름: (받은 폴더 이름의 앞부분, 그림 한 장이 덮는 길이 m)
SURFACES = {
    'granite': ('Stone Surface-', .4),
    'leaf_litter': ('Moist Fallen Leaves-', .36),
    'forest_moss': ('Forest Moss-', 2.),
    'forest_floor': ('Mossy Forest Floor-', 3.),
    'concrete_wall': ('Plastered Concrete Wall-', 2.),
    'concrete_floor': ('Concrete Floor-', 2.),
    'cracked_plaster': ('Cracked Wall Plaster-', 2.),
    'cracked_asphalt': ('Cracked Asphalt-', 2.),
    'mud_rocks': ('Brown_Mud_Rocks-', 1.6),
}
PLANTS = {
    'fern_lady': 'Lady Fern-',
    'fern_beech': 'Beech Fern-',
    'fern_old': 'Fern-',
    'ivy': 'English Ivy-',
    'bilberry': 'Bilberry-',
    'elder': 'Elderberry-',
    'curb_weeds': 'Curbside Weeds-',
    'weeds': 'Weeds-',
    'wild_grass': 'Wild Grass-',
    'dead_shrub': 'Dead Shrubs-',
}
ROCKS = {
    'boulder': 'Japanese Mossy Boulder-',
    'rocks': 'Mossy Rocks-',
}
KIND = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def one(folder, *tails):
    for tail in tails:
        found = sorted(folder.rglob('*'+tail))
        if found:
            return found[0]
    raise FileNotFoundError(f'{folder.name}: {tails}')


def flipped(source, target):
    """언리얼용 법선은 초록이 반대다. 고도에서 쓰는 방향으로 뒤집는다."""
    image = np.asarray(Image.open(source).convert('RGB')).copy()
    image[..., 1] = 255-image[..., 1]
    Image.fromarray(image).save(target, quality=95, subsampling=0)


def spread(source, target):
    """잎 둘레의 빈 자리를 가까운 잎 색으로 채워 멀리서 검거나 흰 테가 생기지 않게 한다."""
    from scipy.ndimage import distance_transform_edt
    image = np.asarray(Image.open(source).convert('RGBA')).copy()
    solid = image[..., 3] > 127
    near = distance_transform_edt(~solid, return_distances=False, return_indices=True)
    image[..., :3] = image[near[0], near[1], :3]
    Image.fromarray(image).save(target)


def smooth(place, order):
    """법선이 빠진 모형은 같은 자리의 점을 묶어 다시 구한다."""
    q = place[order.reshape(-1, 3)]
    face = np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0])
    _, same = np.unique(np.round(place, 5), axis=0, return_inverse=True)
    total = np.zeros((same.max()+1, 3))
    for k in range(3):
        np.add.at(total, same.ravel()[order[k::3]], face)
    return total[same.ravel()]


def read(gltf):
    scene = json.loads(gltf.read_text())
    blobs = [(gltf.parent/b['uri']).read_bytes() for b in scene['buffers']]

    def values(index):
        a = scene['accessors'][index]
        view = scene['bufferViews'][a['bufferView']]
        kind, wide = np.dtype(KIND[a['componentType']]), WIDE[a['type']]
        start = view.get('byteOffset', 0)+a.get('byteOffset', 0)
        step = view.get('byteStride', kind.itemsize*wide)
        raw = np.ndarray((a['count'], wide), kind, blobs[view['buffer']], start, (step, kind.itemsize))
        return raw.copy()

    for node in scene['nodes']:
        if 'mesh' not in node:
            continue
        x, y, z, w = node.get('rotation', (0, 0, 0, 1))
        turn = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                         [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                         [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
        for part in scene['meshes'][node['mesh']]['primitives']:
            at = part['attributes']
            name = scene['materials'][part['material']]['name'] if 'material' in part else ''
            place = values(at['POSITION'])*np.array(node.get('scale', (1, 1, 1)))@turn.T
            order = values(part['indices']).ravel().astype('<u4')
            facing = values(at['NORMAL'])@turn.T if 'NORMAL' in at else smooth(place, order)
            yield (node['name'], name, place.astype('<f4'), facing.astype('<f4'),
                   values(at['TEXCOORD_0']).astype('<f4'), order)


def write(parts, target):
    """이름 붙은 메시만 담은 glb. 그림은 옆 파일로 두고 여러 모형이 나눠 쓴다."""
    blob = bytearray()
    scene = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [],
             'accessors': [], 'bufferViews': [], 'buffers': []}

    def keep(data, kind, width, goal):
        scene['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': data.nbytes, 'target': goal})
        blob.extend(data.tobytes())
        entry = {'bufferView': len(scene['bufferViews'])-1, 'componentType': kind, 'count': len(data), 'type': width}
        if width == 'VEC3':
            entry |= {'min': data.min(0).tolist(), 'max': data.max(0).tolist()}
        scene['accessors'].append(entry)
        return len(scene['accessors'])-1

    for name, place, facing, uv, order in parts:
        facing = facing/np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-6)
        at = {'POSITION': keep(place, 5126, 'VEC3', 34962), 'NORMAL': keep(facing.astype('<f4'), 5126, 'VEC3', 34962),
              'TEXCOORD_0': keep(uv, 5126, 'VEC2', 34962)}
        scene['meshes'].append({'name': name, 'primitives': [{'attributes': at, 'indices': keep(order, 5125, 'SCALAR', 34963)}]})
        scene['nodes'].append({'name': name, 'mesh': len(scene['meshes'])-1})
        scene['scenes'][0]['nodes'].append(len(scene['nodes'])-1)
    scene['buffers'].append({'byteLength': len(blob)})
    head = json.dumps(scene, separators=(',', ':')).encode()
    head += b' '*(-len(head) % 4)
    blob.extend(b'\0'*(-len(blob) % 4))
    target.write_bytes(struct.pack('<4sII', b'glTF', 2, 28+len(head)+len(blob))
                       + struct.pack('<I4s', len(head), b'JSON')+head+struct.pack('<I4s', len(blob), b'BIN\0')+blob)


def shapes(folder, plant):
    """VarA_0, VarA_1 처럼 모양_단계 이름으로 고른다. 멀리서 쓰던 납작한 그림판 단계는 뺀다."""
    seen = {}
    for title, skin, place, facing, uv, order in read(one(folder, '_tier_3.gltf')):
        if 'Billboard' in skin or len(order) < 30:
            continue
        label, _, step = title.partition('_LOD')
        if '.' in title:
            continue
        kind = label.rsplit('_', 1)[-1] if plant else 'Rock'
        seen.setdefault(kind, []).append((int(re.match(r'\d*', step)[0] or 0), place, facing, uv, order))
    parts = []
    for kind, steps in sorted(seen.items()):
        for k, (_, *data) in enumerate(sorted(steps, key=lambda s: s[0])[:3]):
            parts.append((f'{kind}_{k}', *data))
    return parts


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('library', type=Path)
    ask.add_argument('--out', type=Path, default=OUT)
    given = ask.parse_args()
    given.out.mkdir(parents=True, exist_ok=True)
    table, missing = {}, []

    def folder(head):
        found = sorted(p for p in given.library.expanduser().iterdir() if p.name.startswith(head))
        return found[0] if found else None

    for name, (head, size) in SURFACES.items():
        source = folder(head)
        if not source:
            missing.append(name)
            continue
        Image.open(one(source, '_B.jpg', '_diff_1k.jpg')).convert('RGB').save(given.out/f'{name}_Color.jpg', quality=95, subsampling=0)
        try:
            flipped(one(source, '_N.jpg'), given.out/f'{name}_NormalGL.jpg')
        except FileNotFoundError:
            (given.out/f'{name}_NormalGL.jpg').write_bytes(one(source, '_nor_gl_1k.jpg').read_bytes())
        (given.out/f'{name}_ORM.jpg').write_bytes(one(source, '_ORM.jpg', '_arm_1k.jpg').read_bytes())
        table[name] = {'size': size, 'from': source.name}
    for group, plant in ((PLANTS, True), (ROCKS, False)):
        for name, head in group.items():
            source = folder(head)
            if not source:
                missing.append(name)
                continue
            if plant:
                spread(one(source, '_B-O.png'), given.out/f'{name}_Color.png')
            else:
                (given.out/f'{name}_Color.jpg').write_bytes(one(source, '_B.jpg').read_bytes())
            flipped(one(source, '_N.jpg'), given.out/f'{name}_NormalGL.jpg')
            parts = shapes(source, plant)
            write(parts, given.out/f'{name}.glb')
            table[name] = {'shapes': {p[0]: len(p[-1])//3 for p in parts}, 'from': source.name}
    (given.out/'scans.json').write_text(json.dumps(table, ensure_ascii=False, indent=1)+'\n')
    print(f'[scans] {len(table)}가지를 {given.out} 에 만듦')
    if missing:
        print('[scans] 받지 않은 것:', ', '.join(missing))


if __name__ == '__main__':
    main()
