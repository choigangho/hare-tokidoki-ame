"""Apply the 8 cm trial to a disposable, already patched game copy."""
from pathlib import Path
import difflib
import sys
from time import perf_counter

def trial(game, write=False):
    base = Path(game)
    hill = Path('world/districts/hillside')
    profile = hill / 'F6Section.gd'
    edits = {}
    if (base / profile).exists():
        edits[profile] = ('[3.86,.82,1.69,', '[3.86,.74,1.69,')
    else:
        for path in [hill / 'BayLane.gd', Path('tests/CheckRoute.gd')]:
            edits[path] = ('[3.86,.82,1.69]', '[3.86,.74,1.69]')
        # Keep the plants attached to the moving planks between the fixed neighbours.
        edits[Path('world/districts/harbor/ForkGarden.gd')] = (
            'var trunk := root+out*.29',
            'var shift := .08*clampf(minf((u-2.84)/1.02,(4.94-u)/1.08),0.,1.)\n'
            '\t\troot += out*shift\n\t\tvar trunk := root+out*.29')
    delta = []
    changes = {}
    for path, (a, b) in edits.items():
        src = (base / path).read_text()
        if src.count(a) != 1:
            raise ValueError(path)
        changes[path] = src, src.replace(a, b)
    for path, (src, dst) in changes.items():
        delta.extend(difflib.unified_diff(src.splitlines(True), dst.splitlines(True),
                                          'a/'+str(path), 'b/'+str(path), n=3))
        if write:
            (base / path).write_text(dst)
    return ''.join(delta)

if __name__ == '__main__':
    started = perf_counter()
    patch = trial(sys.argv[1], '--apply' in sys.argv[2:])
    print(f'{(perf_counter()-started)*1000:.3f} ms', file=sys.stderr)
    print(patch,end='')
