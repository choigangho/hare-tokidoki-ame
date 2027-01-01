"""사람 그림을 보는 방향(가로줄)마다 잘라 art/rows/ 에 둔다. 이 폴더가 있으면 Street.gd 가 지금 보이는 방향만 읽어,
라멘집 둘레에서 6GB 를 쓰던 그래픽 메모리가 크게 준다. 램이 8GB 인 맥에서 켤 때 쓴다. 빼려면 폴더를 지우면 된다.
    python3 tools/pixel/rows.py [동작 이름 …]      이름을 안 적으면 모두"""
import json, sys
from multiprocessing import Pool
from pathlib import Path
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
ART = Path(__file__).resolve().parents[2] / "game/pixel/art"; OUT = ART / "rows"


def cut(job):
    k, c = job; n = 0
    for end in ("", ".norm"):
        f = ART / f"p_{k}{end}.png"
        if not f.exists(): continue
        im = Image.open(f)
        if im.size != (c[0] * c[5], c[1] * c[6]): return f"{k}{end} 빈 그림 {im.size}"
        im = im.convert("RGB" if end else "RGBA")
        for r in range(c[1]): im.crop((0, r * c[6], im.width, (r + 1) * c[6])).save(OUT / f"{k}.{r}{end}.png", compress_level=3); n += 1
    return n


if __name__ == "__main__":
    clips = json.loads((ART / "people.json").read_text())["clips"]; names = sys.argv[1:] or [k for k in clips if (ART / f"p_{k}.png").exists()]; OUT.mkdir(exist_ok=True)
    with Pool(4) as p: got = p.map(cut, [(k, clips[k]) for k in names], 1)
    print(sum(g for g in got if isinstance(g, int)), "줄,", [g for g in got if isinstance(g, str)][:5], sum(isinstance(g, str) for g in got))
