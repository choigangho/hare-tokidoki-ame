# 그늘(AO)·거칠기·금속 맵 세 장을 한 장(ORM: 빨강=그늘, 초록=거칠기, 파랑=금속)으로 합침 → Godot이 점마다 세 번 읽던 걸 한 번만 읽음.
#   python3 tools/style/make_orm.py            # assets/textures/cc0/* 와 gen/* 전부(이미 있으면 건너뜀)
import os, sys, glob, numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures")


def one(color_path, prefix, ext):
    out = prefix + "ORM.jpg"
    if os.path.exists(out) and "--force" not in sys.argv: return False
    size = Image.open(color_path).size
    def ch(suffix, default):
        p = prefix + suffix + ext
        if not os.path.exists(p): return np.full(size[::-1], default, np.uint8)
        return np.asarray(Image.open(p).convert("L").resize(size))
    orm = np.dstack([ch("AmbientOcclusion", 255), ch("Roughness", 230), ch("Metalness", 0)])
    Image.fromarray(orm).save(out, quality=92)
    return True


n = 0
for c in glob.glob(f"{ROOT}/cc0/*/*_Color.jpg"):
    n += one(c, c[:-len("Color.jpg")], ".jpg")
for c in glob.glob(f"{ROOT}/gen/*_Color.png"):
    n += one(c, c[:-len("Color.png")], ".png")
print("ORM 만듦", n)
