"""먼 나무를 대신할 그림(game/generated/cards). 모형을 Godot 로 여러 쪽에서 찍어(game/tests/Cards.gd) 나무마다 두 장으로 묶는다.

    python3 tools/cards/cards.py [--godot 실행 파일] [--again] [--kinds oak0,oak1]

숲 모형을 먼저 구워 둬야 한다(bake.py). 화면이 없는 곳에서는 xvfb 를 쓰고, 그래픽카드가 없으면 15분쯤 걸린다.
재료가 그대로면 건너뛰고, 다 찍으면 공유 폴더에 올려 다른 곳에서는 bake.py 가 받아 쓴다. --kinds 는 시험용이라 올리지 않는다.
"""
import argparse, json, os, shutil, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/world"))
import shelf

OUT = ROOT / "game/generated/cards"
WAYS, ROWS, FINE = 12, 4, 2
# 화면 값 → 빛의 양
LIGHT = np.array([v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in np.arange(256) / 255], np.float32)


def small(a):
    h, w, c = a.shape
    return a.reshape(h // FINE, FINE, w // FINE, FINE, c).mean((1, 3), dtype=np.float32)


def even(depth, cover):
    """빈 곳의 깊이를 둘레의 깊이로 매끈하게 채운다. 가까운 값을 그대로 늘이면 그 경계에서 가지와 줄기가 울어 보인다."""
    top = bottom = 0.
    for wide, part in ((6, 1.), (20, .02), (60, .0004)):
        blur = lambda a: gaussian_filter(a, wide, mode="nearest", truncate=2.5); top = top + part * blur(depth * cover); bottom = bottom + part * blur(cover)
    return np.where(cover > .3, depth, top / np.maximum(bottom, 1e-9))


def bind(job):
    """칸 48개를 줄여 한 장에 놓는다. 빈 곳은 가까운 색으로 채워 멀리서 가장자리가 검어지지 않게 한다."""
    kind, note, shots, out = job; w, h = note["cell"]; look = np.zeros((h * ROWS, w * WAYS, 4), np.uint8); form = look.copy(); thin = []
    for row in range(ROWS):
        for way in range(WAYS):
            colour, facing, shade = [np.asarray(Image.open(Path(shots) / f"{kind}_{k}_{row}_{way}.png").convert("RGBA")) for k in range(3)]
            hit = colour[..., 3:] > 127; cover = small(hit.astype(np.float32)); keep = np.maximum(cover, 1e-6)
            # 색은 밝기를 그대로 더해 평균 낸다.
            mean = [small(x * hit) / keep for x in (LIGHT[colour[..., :3]], facing[..., :3] / np.float32(255), shade[..., :3] / np.float32(255))]
            near = distance_transform_edt(cover[..., 0] < .02, return_distances=False, return_indices=True)
            c, f, s = [x[near[0], near[1]] for x in mean]; leaf = s[..., 1] > .5; f[..., 2] = even(f[..., 2], cover[..., 0])
            pack = np.where(leaf, .6 + .4 * s[..., 0], .4 * s[..., 0]); at = np.s_[row * h:row * h + h, way * w:way * w + w]
            look[at] = np.rint(np.concatenate([np.where(c > .0031308, 1.055 * np.maximum(c, 1e-6) ** (1 / 2.4) - .055, c * 12.92), cover], -1) * 255); form[at] = np.rint(np.concatenate([f, pack[..., None]], -1) * 255)
            body = leaf & (cover[..., 0] > .5); thin.append((s[..., 2][body].sum(), body.sum()))
    # 방향과 깊이는 윤곽보다 뭉개져도 티가 나지 않아 절반 크기로 둔다.
    half = np.rint(form.reshape(h * ROWS // 2, 2, w * WAYS // 2, 2, 4).mean((1, 3))).astype(np.uint8)
    Image.fromarray(look).save(Path(out) / f"{kind}_look.png"); Image.fromarray(half).save(Path(out) / f"{kind}_form.png")
    note["thin"] = float(sum(a for a, _ in thin) / max(sum(b for _, b in thin), 1) * 2.5)
    return kind, note


def make(godot, kinds=""):
    screen = ["xvfb-run", "-a"] if shutil.which("xvfb-run") and not os.environ.get("DISPLAY") else []
    game = [godot, "--path", str(ROOT / "game"), "--audio-driver", "Dummy"]
    with TemporaryDirectory() as shots:
        subprocess.run([*screen, *game, "--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3", "--script", "res://tests/Cards.gd", "--", "--out", shots, *(["--kinds", kinds] if kinds else [])], check=True)
        notes = json.loads((Path(shots) / "cards.json").read_text())
        OUT.mkdir(parents=True, exist_ok=True)
        with ProcessPoolExecutor(4) as pool:
            done = dict(pool.map(bind, [(kind, note, shots, str(OUT)) for kind, note in notes.items()]))
    book = OUT / "cards.json"; old = json.loads(book.read_text()) if kinds and book.is_file() else {}
    book.write_text(json.dumps({**old, **done}, indent=1))
    subprocess.run([*game, "--headless", "--script", "res://tests/Cards.gd", "--", "--press", str(OUT)], check=True)


def main():
    ask = argparse.ArgumentParser(); ask.add_argument("--godot", default="godot"); ask.add_argument("--kinds", default=""); ask.add_argument("--again", action="store_true"); given = ask.parse_args(); want = shelf.key("cards")
    if not given.kinds and not given.again and shelf.ready("cards", want): return
    shelf.stamp("cards").unlink(missing_ok=True); make(given.godot, given.kinds)
    if given.kinds or shelf.key("cards") != want: return
    shelf.seal("cards", want, sorted(f"cards/{path.name}" for path in OUT.iterdir())); shelf.share("cards", want); shelf.pictures()


if __name__ == "__main__":
    main()
