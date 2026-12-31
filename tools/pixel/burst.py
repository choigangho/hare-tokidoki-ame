"""한 장에만 터진 흰 점을 찾아 앞뒤 장으로 메운다: python3 tools/pixel/burst.py 장폴더 [--fix]"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
d = Path(sys.argv[1]); names = sorted({f.name.rsplit("_", 1)[0] for f in d.glob("*_*.png")})
see = lambda f: np.asarray(Image.open(f).convert("L").resize((60, 34), Image.BOX)).astype(float)
for c in names:
    fs = sorted(d.glob(c + "_*.png")); v = [see(f) for f in fs]
    for i in range(1, len(fs) - 1):
        a, b, k = v[i - 1], v[i + 1], v[i]; hot = (k - np.maximum(a, b) > 70)
        if 6 < hot.sum() < 500 and abs(a - b)[hot].mean() < 25:
            print(fs[i].name, int(hot.sum()))
            if "--fix" in sys.argv: Image.blend(Image.open(fs[i - 1]).convert("RGB"), Image.open(fs[i + 1]).convert("RGB"), .5).save(fs[i])
