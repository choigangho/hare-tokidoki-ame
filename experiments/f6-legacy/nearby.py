"""Legacy N288 preview. Slice the baked world before Godot imports it."""
import argparse
import json
import math
from pathlib import Path
import struct
import subprocess
import tempfile
import time

VIEWS = ('F6_135_0', 'F6_135_-25', 'inside', 'back', 'F6_090_0')
PARTS = ('Land.glb', 'Roads.glb', 'Homes.glb', 'Coast.glb')


def cut(src, dest):
    """Only the flat, single-buffer GLBs emitted by this bake are supported."""
    with src.open('rb') as f:
        tag, version, length, size, kind = struct.unpack('<4sIIII', f.read(20))
        if (tag, version, kind) != (b'glTF', 2, 0x4e4f534a) or length != src.stat().st_size:
            raise ValueError(src)
        data = json.loads(f.read(size))
        binary, chunk = struct.unpack('<I4s', f.read(8))
        start = f.tell()
        if chunk != b'BIN\0' or binary + start != length or len(data['buffers']) != 1:
            raise ValueError(src)
        out = dict(data, meshes=[], nodes=[], accessors=[], bufferViews=[], scene=0)
        buf = bytearray()

        def access(index):
            acc = data['accessors'][index].copy()
            view = data['bufferViews'][acc['bufferView']].copy()
            offset = view.get('byteOffset', 0)
            if offset < 0 or offset + view['byteLength'] > binary or view['buffer'] or 'sparse' in acc:
                raise ValueError(src)
            f.seek(start + offset)
            view['byteOffset'] = len(buf)
            buf.extend(f.read(view['byteLength']))
            buf.extend(bytes(-len(buf) % 4))
            acc['bufferView'] = len(out['bufferViews'])
            out['bufferViews'].append(view)
            out['accessors'].append(acc)
            return len(out['accessors']) - 1

        for node in data['nodes']:
            mesh = data['meshes'][node['mesh']]
            if set(node) - {'mesh', 'name'} or len(mesh['primitives']) != 1:
                raise ValueError(src)
            primitive = mesh['primitives'][0]
            bounds = data['accessors'][primitive['attributes']['POSITION']]
            # Test the closest point of each box, not the cell centre.
            distance = math.hypot(*(max(0, bounds['min'][k] - c, c - bounds['max'][k])
                                    for k, c in [(0, 94), (2, -72)]))
            if src.name == 'Coast.glb':
                # Distant ridges through the canopy on the eastbound alley.
                x, _, z = bounds['min']
                u, height, w = bounds['max']
                if u < 94 or height < 30 or w < -72 + .18 * (x - 94) or z > -72 + .32 * (u - 94):
                    continue
            elif distance > 100:
                continue
            primitive = dict(primitive, indices=access(primitive['indices']),
                             attributes={k: access(i) for k, i in primitive['attributes'].items()})
            out['nodes'].append(dict(node, mesh=len(out['meshes'])))
            out['meshes'].append(dict(mesh, primitives=[primitive]))
        out['scenes'] = [{'nodes': list(range(len(out['nodes'])))}]
        out['buffers'] = [dict(byteLength=len(buf))]
        header = json.dumps(out, separators=(',', ':')).encode()
        header += b' ' * (-len(header) % 4)
        with dest.open('wb') as output:
            output.write(struct.pack('<4sIIII', tag, version, 28 + len(header) + len(buf), len(header), kind))
            output.write(header)
            output.write(struct.pack('<I4s', len(buf), b'BIN\0'))
            output.write(buf)
        return len(out['nodes'])


def shoot(game, out, views, full):
    if out.exists():
        raise FileExistsError(out)
    start = time.monotonic()
    with tempfile.TemporaryDirectory(prefix='f6-') as tmp:
        cmd = ['godot', '--fixed-fps', '60', '--path', str(game), '--audio-driver', 'Dummy',
               '--resolution', '640x640', '--rendering-method', 'mobile', '--', '--shot', '--n288']
        if not full:
            count = sum(cut(game / 'generated' / name, Path(tmp) / name) for name in PARTS)
            print(f'cells={count} prepare={time.monotonic()-start:.3f}s', flush=True)
            cmd.extend(['--f6-cells', tmp])
        cmd.extend(['--select-east', str(out), *views])
        last = None
        log = out.with_suffix('.log')
        with log.open('xb') as stream, subprocess.Popen(cmd, stdout=stream, stderr=stream) as proc:
            try:
                while True:
                    elapsed = time.monotonic() - start
                    if last is None and all(complete(out / (v + '.png')) for v in views):
                        last = elapsed
                        print(f'{out.name} ready={last:.3f}s', flush=True)
                    if proc.poll() is not None:
                        break
                    if elapsed > 240 or (last and elapsed - last > 60):
                        raise TimeoutError(log)
                    time.sleep(.05)
            except BaseException:
                proc.kill()
                raise
        messages = log.read_text()
        if (proc.returncode or last is None or 'ERROR' in messages
                or (not full and '[town] F6 묶음' not in messages)):
            raise RuntimeError(log)
        print(f'{out.name} exit={time.monotonic()-start:.3f}s', flush=True)


def complete(path):
    if not path.exists() or path.stat().st_size < 12:
        return False
    with path.open('rb') as f:
        f.seek(-8, 2)
        return f.read() == b'IEND\xaeB`\x82'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('game', type=Path)
    parser.add_argument('out', type=Path)
    parser.add_argument('--full', action='store_true')
    parser.add_argument('--views', choices=VIEWS, nargs='+', default=VIEWS)
    args = parser.parse_args()
    shoot(args.game.resolve(), args.out.resolve(), args.views, args.full)
