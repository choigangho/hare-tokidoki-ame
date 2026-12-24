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
# 게임에서 부르는 이름: (받은 폴더 이름의 앞부분, 그림 한 장이 덮는 길이 m[, 'turn'])
# turn 은 가로로 누운 골을 세로로 돌린다. 너비와 높이가 다른 그림은 짧은 쪽을 되풀이해 정사각형으로 맞춘다.
SURFACES = {
    'granite': ('Stone Surface-6bc35f28', .4),
    'leaf_litter': ('Moist Fallen Leaves-1eb8ff02', .36),
    'forest_moss': ('Forest Moss-7c4ebad6', 2.),
    'forest_floor': ('Mossy Forest Floor-73c4ac19', 3.),
    'concrete_wall': ('Plastered Concrete Wall-1f631631', 2.),
    'concrete_floor': ('Concrete Floor-bd8a18e5', 2.),
    'cracked_plaster': ('Cracked Wall Plaster-24afd982', 2.),
    'cracked_asphalt': ('Cracked Asphalt-65481081', 2.),
    'mud_rocks': ('Brown_Mud_Rocks-ph', 1.6),
    'rust_corrugated': ('Rusty Corrugated Metal-8def5dc1', 2.),
    'plain_corrugated': ('Corrugated Metal Sheet-b6afd7e6', 2., 'turn'),
    'rust_spots': ('Rusty Metal Sheet-b60a136e', 1.),
    'rust_metal': ('Rusty Metal-0f3590ca', 1.5),
    'grey_planks': ('Wood Planks-2f3201b4', 2.),
    'grey_knots': ('Wooden Planks-bfb804ec', 2.),
    'cream_siding': ('Painted Wooden Planks-f2da81a8', 2.),
    'block_wall': ('Concrete Block Wall-16e14f07', 2.),
    'cut_stone_wall': ('Stone Wall-c75d016c', 2.),
    'rubble_wall': ('Mossy Stone Wall-53a003dc', 2.),
    'moss_wall': ('Mossy Stone Wall-3521c3c0', 2.),
    'stucco_ochre': ('Stucco-771e9c6e', .42),
    'small_tile': ('Tokyo Wall Tiles-aa2b5025', 2.),
    'dirt_gravel': ('Ground Gravel-5b295907', 2.),
    'dry_rubble': ('Gravel-2e847f8a', .83),
}
# 2K 텍스처 세트로 받은 것. 게임에서 부르는 이름: 받은 폴더 번호(제목 뒤 여덟 자리).
# 그림 한 장이 덮는 길이는 함께 온 json 에서 읽는다.
SETS = {
    # 석축과 바위
    'big_stone_wall': '590fa9e2', 'grey_stone_wall': '77a952e0', 'round_stone_wall': '86a52ddf',
    'ochre_stone_wall': 'd1aa68e6', 'mortar_stone_wall': 'd94a6959', 'pale_mortar_wall': '4e0256ca',
    'dark_stone_wall': '8a4b6b97', 'worn_stone_wall': 'adb04703', 'dark_moss_wall': '1bd20f45',
    'cut_moss_wall': '0547cfa5', 'flag_wall': '84fded27', 'dark_flag_wall': '18f1b2bd',
    'mortar_block_wall': '331a8abc', 'bare_rock': '6896fe23', 'stained_rock': '9ce799bf',
    'step_granite': '67d78d30', 'stacked_stone': 'c2d87937', 'stacked_stone_fine': 'd4ed0c33',
    # 콘크리트와 벽
    'stain_wall': 'a7ca6d77', 'moss_stain_wall': '2f4e3b23', 'moss_concrete': 'd055b503',
    'split_block': 'a0620af3', 'rough_concrete': 'b5d4b134', 'rough_concrete_dark': 'e43e1a39',
    'pitted_concrete': '94c1b328', 'moss_grit': 'ea54b0f8', 'groove_concrete': '3417f172',
    'groove_block': '9535bbd3', 'spray_mortar': '25040688', 'pebbledash': '3d7e438e',
    'pebbledash_dark': 'a44f9d31', 'old_paint_wall': 'ebacf53c', 'patched_plaster': '89616634',
    'peeling_plaster': 'a833ff8e', 'dirty_plaster': '1297b8b6', 'dirty_plaster_dark': 'be697d72',
    'mud_wall': '20f4bc2c', 'mud_plaster': 'cc8718e1', 'long_tile': 'b9541faf', 'brick_tile': '54d7b868',
    # 바닥
    'asphalt': 'eb97ec51', 'coarse_asphalt': 'fa7baa03', 'dark_asphalt': 'bec876f3', 'broken_asphalt': 'e65a564b',
    'aggregate': '6f3416b9', 'worn_cement': 'dc5421ba', 'small_paver': 'b5ce2dd9', 'moss_paver': '77e2d2e8',
    'pale_paver': '8c0b6b69', 'pavement_slab': '2bd0403e', 'pale_slab': '1607354c', 'dark_slab': '5d87f7da',
    'granite_slab': 'd60b7f69', 'setts': 'c156689a', 'small_setts': '3a0eaf65', 'flagstone': 'd2b4544a',
    # 흙과 풀
    'dirt_path': '35fa8381', 'dry_soil': '896380c2', 'yard_grit': '25a62af7', 'yard_sand': 'a5da9b0e',
    'ballast': '39664714', 'bank_grass': '36a26dff', 'lawn': '25b144b3', 'dry_lawn': '7c3a681a',
    # 함석과 쇠
    'red_corrugated': '0bbe7c0a', 'dark_corrugated': '109b6f59', 'blue_corrugated': '048a87bb',
    'slate_corrugated': 'bb589248', 'white_corrugated': '9edfca8b', 'red_cladding': '3dd61f40',
    'seam_cladding': 'bb775767', 'rust_panel': 'e843b1f4', 'rust_streaks': '04d29657', 'rust_patches': '156eb670',
    'rust_paint': '516e3901', 'thick_paint': 'c1918354', 'painted_metal': 'af71bbad', 'enamel_metal': '856e7b43',
    'garage_door': '22b560a0', 'checker_plate': '9f24e5bf',
    # 나무
    'old_siding': '3a70fa10', 'dark_planks': '543e2621', 'charred_planks': '4f0f66bd', 'peeling_planks': '2a624da6',
    'peeling_panel': 'c5d2fc11', 'pale_paint_planks': 'faa42012', 'brown_planks': '58a82720', 'worn_planks': '9b78686e',
    'slate_planks': '046c6e06', 'red_brown_planks': 'ceb5cd0c', 'clean_planks': '4ba98236', 'cedar_planks': 'f33470ee',
    'rotten_wood': '3ced280f',
    # 기와
    'dark_kawara': '43bc2fbe', 'grey_kawara': '60323c66', 'moss_roof': '18fc152c', 'leaf_roof': 'eb6e141e',
    'red_kawara': '41b9ec81',
    # 나무껍질과 천
    'cherry_bark': '0c11136e', 'pine_bark': 'bf305cf4', 'smooth_bark': '7086a6c5', 'spotted_bark': 'bfc32466',
    'furrow_bark': 'ab1b6689', 'tarp_blue': '19dcb902', 'tarp_grey': '5f9638e8', 'tarp_green': 'c7d0f2e1',
    'canvas': '5b36dee7', 'burlap': 'b57f711b',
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
# 이 묶음들만 받은 법선의 초록 방향이 반대다.
UPSIDE_DOWN = {'fern_old', 'blue_corrugated'}
KIND = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def one(folder, *tails):
    for tail in tails:
        found = sorted(folder.rglob('*'+tail))
        if found:
            return found[0]
    raise FileNotFoundError(f'{folder.name}: {tails}')


def square(image, turn=False):
    """turn 이면 왼쪽으로 90도 돌리고, 긴 쪽에 맞춰 짧은 쪽을 되풀이한다."""
    if turn:
        image = np.rot90(image)
    high, wide = image.shape[:2]
    return np.tile(image, (max(1, wide//high), max(1, high//wide), 1))


def dents(source, target, turn=False, flip=False):
    """법선을 옮긴다. 팹에서 받은 gltf 묶음은 이미 고도와 같은 방향(초록이 위쪽)이라 뒤집지 않는다."""
    image = np.array(Image.open(source).convert('RGB'))
    if flip:
        image[..., 1] = 255-image[..., 1]
    if turn:
        # 그림을 돌리면 기울기도 같이 돈다: (x, y) -> (-y, x)
        image = np.dstack([255-image[..., 1], image[..., 0], image[..., 2]])
    Image.fromarray(square(image, turn)).save(target, quality=95, subsampling=0)


def plain(source, target, turn=False):
    image = np.asarray(Image.open(source).convert('RGB'))
    Image.fromarray(square(image, turn)).save(target, quality=95, subsampling=0)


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


def bundle(folder, name, out):
    """2K 텍스처 세트 하나. 색과 법선은 2K 로, 아직 쓰지 않는 ORM 은 1K 로 둔다. 덮는 길이(m)를 돌려준다."""
    def grey(tail, empty):
        found = sorted(folder.rglob('*'+tail))
        if not found:
            return np.full((1024, 1024), empty, 'u1')
        image = Image.fromarray(square(np.asarray(Image.open(found[0]).convert('RGB'))))
        return np.asarray(image.resize((1024, 1024), Image.Resampling.LANCZOS).convert('L'))

    def fit(source, target, flip=False):
        image = np.array(Image.open(source).convert('RGB'))
        if flip:
            image[..., 1] = 255-image[..., 1]
        image = Image.fromarray(square(image))
        if image.width > 2048:
            image = image.resize((2048, 2048), Image.Resampling.LANCZOS)
        image.save(target, quality=86, subsampling=0)

    fit(one(folder, '_BaseColor.jpg', '_Basecolor.jpg'), out/f'{name}_Color.jpg')
    fit(one(folder, '_Normal.jpg'), out/f'{name}_NormalGL.jpg', name in UPSIDE_DOWN)
    Image.fromarray(np.dstack([grey('_AO.jpg', 255), grey('_Roughness.jpg', 204), grey('_Metalness.jpg', 0)])).save(
        out/f'{name}_ORM.jpg', quality=90, subsampling=0)
    note = json.loads(one(folder, '.json').read_text())
    size = next(x['value'] for x in note['meta'] if x['key'] == 'scanArea')
    return max(float(x) for x in re.findall(r'[\d.]+', size))


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('library', type=Path)
    ask.add_argument('--out', type=Path, default=OUT)
    ask.add_argument('--only', nargs='*', help='이 이름만 만들고 나머지는 둔다')
    given = ask.parse_args()
    given.out.mkdir(parents=True, exist_ok=True)
    note = given.out/'scans.json'
    table = json.loads(note.read_text()) if given.only is not None and note.exists() else {}
    missing = []

    def wanted(name):
        return given.only is None or name in given.only

    def folder(head):
        found = sorted(p for p in given.library.expanduser().iterdir() if p.name.startswith(head))
        return found[0] if found else None

    for name, (head, size, *turn) in SURFACES.items():
        if not wanted(name):
            continue
        source = folder(head)
        if not source:
            missing.append(name)
            continue
        turn = bool(turn)
        plain(one(source, '_B.jpg', '_B.png', '_diff_1k.jpg'), given.out/f'{name}_Color.jpg', turn)
        try:
            dents(one(source, '_N.jpg', '_N.png'), given.out/f'{name}_NormalGL.jpg', turn)
        except FileNotFoundError:
            plain(one(source, '_nor_gl_1k.jpg'), given.out/f'{name}_NormalGL.jpg')
        plain(one(source, '_ORM.jpg', '_ORM.png', '_arm_1k.jpg'), given.out/f'{name}_ORM.jpg', turn)
        table[name] = {'size': size, 'from': source.name}
    for name, number in SETS.items():
        if not wanted(name):
            continue
        source = next(given.library.expanduser().glob(f'*-{number}'), None)
        if not source:
            missing.append(name)
            continue
        table[name] = {'size': bundle(source, name, given.out), 'from': source.name}
    for group, plant in ((PLANTS, True), (ROCKS, False)):
        for name, head in group.items():
            if not wanted(name):
                continue
            source = folder(head)
            if not source:
                missing.append(name)
                continue
            if plant:
                spread(one(source, '_B-O.png'), given.out/f'{name}_Color.png')
            else:
                (given.out/f'{name}_Color.jpg').write_bytes(one(source, '_B.jpg').read_bytes())
            dents(one(source, '_N.jpg'), given.out/f'{name}_NormalGL.jpg', flip=name in UPSIDE_DOWN)
            parts = shapes(source, plant)
            write(parts, given.out/f'{name}.glb')
            table[name] = {'shapes': {p[0]: len(p[-1])//3 for p in parts}, 'from': source.name}
    note.write_text(json.dumps(table, ensure_ascii=False, indent=1)+'\n')
    print(f'[scans] {len(table)}가지를 {given.out} 에 만듦')
    if missing:
        print('[scans] 받지 않은 것:', ', '.join(missing))


if __name__ == '__main__':
    main()
