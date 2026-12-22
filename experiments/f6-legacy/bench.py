"""Compare two imported F6 game directories after bench_edit.py --apply."""
import argparse
import statistics
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent


def measure(game, kind, out, name):
    command = ['godot', '--path', str(game)]
    if kind in ('full', 'section'):
        script = 'check.gd' if kind == 'full' else 'section.gd'
        command += ['--headless', '--script', str(HERE / script)]
        if kind == 'section':
            command += ['--', '.95']
    else:
        command += ['--audio-driver', 'Dummy', '--resolution', '640x640',
                    '--rendering-method', 'mobile']
        if kind == 'preview':
            command += ['--script', str(HERE / 'preview.gd'), '--', str(out / (name+'.png'))]
        else:
            command += ['--fixed-fps', '60', '--', '--shot', '--n288',
                        '--select-east', str(out / name), 'F6_135_0', 'F6_135_-25', 'inside']
    start = time.perf_counter()
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
    seconds = time.perf_counter() - start
    (out / (name+'.log')).write_bytes(result.stdout)
    if result.returncode or b'ERROR' in result.stdout:
        raise RuntimeError(name)
    if kind == 'full' and result.stdout.count('왕복 통과'.encode()) < 3:
        raise RuntimeError(name)
    if kind == 'section' and '0.950m'.encode() not in result.stdout:
        raise RuntimeError(name)
    if kind == 'preview' and not (out / (name+'.png')).is_file():
        raise RuntimeError(name)
    if kind == 'shot' and len(list((out / name).glob('*.png'))) != 3:
        raise RuntimeError(name)
    print(name, round(seconds, 3), flush=True)
    return seconds


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ('old', 'new', 'output'):
        parser.add_argument(field, type=Path)
    parser.add_argument('--render', action='store_true')
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir()
    versions = [('old', args.old.resolve()), ('new', args.new.resolve())]
    if versions[0][1] == versions[1][1]:
        parser.error('Provide independent copies')
    samples = {}
    for i in range(3):
        for label, game in versions[::(-1 if i % 2 else 1)]:
            for kind in ('full', 'section'):
                key = label+'-'+kind
                samples.setdefault(key, []).append(measure(game, kind, out, key+str(i)))
    if args.render:
        samples['preview'] = [measure(args.new.resolve(), 'preview', out, 'preview'+str(i))
                              for i in range(3)]
        for label, game in versions:
            measure(game, 'shot', out, label+'-shot')
    print({key: round(statistics.median(times), 3) for key, times in samples.items()})


if __name__ == '__main__':
    main()
