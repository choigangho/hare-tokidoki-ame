"""Compare original PNG pixels from two N288 captures without scaling or alignment."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from nearby import VIEWS


def compare(full, nearby, views):
    changed = 0
    for key in views:
        pair = []
        for folder in (full, nearby):
            with Image.open(folder / (key + '.png')) as image:
                if image.size != (640, 640) or image.mode not in ('RGB', 'RGBA'):
                    raise ValueError(image.filename)
                pair.append(np.array(image.convert('RGBA'), dtype=np.int16))
        error = np.abs(pair[0] - pair[1])
        pixels = int(np.any(error, axis=2).sum())
        changed += pixels
        print(f'{key}  changed={pixels}  max={error.max()}  RGB_MAE={error[:, :, :3].mean():.6f}')
    print(f'{changed} / {len(views)*640*640}')
    return changed


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('full', type=Path)
    parser.add_argument('nearby', type=Path)
    parser.add_argument('--views', nargs='+', choices=VIEWS, default=VIEWS)
    parser.add_argument('--strict', action='store_true', help='Return nonzero for any changed pixel')
    args = parser.parse_args()
    count = compare(args.full, args.nearby, args.views)
    if args.strict and count:
        raise SystemExit(1)
