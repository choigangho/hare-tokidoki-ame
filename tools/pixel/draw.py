"""도트 그림을 찍는다. 손으로 고친 그림은 game/pixel/hand/ 에 같은 이름으로 두면 그것을 쓴다.
    python3 tools/pixel/draw.py            모두 다시(40초쯤)
    python3 tools/pixel/draw.py tailor     own/tailor.py 한 가게만(몇 초). 한 번은 모두 찍은 뒤에 쓴다.
own/ 에 둔 가게 파일은 저절로 불러온다. draw() 를 두고, 그 가게에만 나오는 사람은 CAST 와 CLIPS 로 적는다."""
import importlib, json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from brush import ART, COLORS, SIZES
import people

OWN = sorted(p.stem for p in (Path(__file__).parent / "own").glob("*.py"))


def note(name, new, only):
    """목록 한 장. 한 가게만 찍을 때는 있던 목록에 더한다."""
    path = ART / f"{name}.json"; old = json.loads(path.read_text()) if only and path.exists() else {}
    path.write_text(json.dumps({**old, **new}))


def main(only):
    mods = [importlib.import_module(f"own.{n}") for n in (only or OWN)]
    clips, cast = ({}, dict(people.CAST)) if only else (dict(people.CLIPS), dict(people.CAST))
    for m in mods:
        for mine, all_ in ((getattr(m, "CLIPS", {}), {**people.CLIPS, **clips}), (getattr(m, "CAST", {}), cast)):
            twice = [k for k in mine if k in all_]; assert not twice, f"{m.__name__}: 이미 있는 이름 {twice}"
        clips.update(getattr(m, "CLIPS", {})); cast.update(getattr(m, "CAST", {}))
    if not only:
        from goods import all_goods; from ramen import all_ramen; from rooms import all_rooms; from shops import all_shops; from uta import all_uta
        [old.unlink() for old in ART.glob("*.png") if old.stem != "village_map"]
        from figure import reach
        reach(); all_shops(); all_goods(); all_rooms(); all_ramen(); all_uta()
    for m in mods: m.draw()
    found = people.all_people(clips, cast) if clips else {}
    if only: found = {**json.loads((ART / "people.json").read_text())["clips"], **found}
    (ART / "people.json").write_text(json.dumps({"cell": [people.W, people.H], "foot": people.FOOT, "ppm": people.PPM, "clips": found}))
    # 공통 방을 쓰는 앞면마다 비워 둔 문간의 자리(m): 왼쪽 끝, 위, 너비, 높이
    holes = {}
    for f in list(ART.glob("[ns]_*.png")) + [ART / "rm_front.png"]:
        if ".glow" in f.name: continue
        a = np.array(Image.open(f).convert("RGBA"))[..., 3] == 0
        if a.any(): ys, xs = np.nonzero(a); holes[f.stem] = [round(float(v) / 96, 4) for v in (xs.min(), ys.min(), xs.max() + 1 - xs.min(), ys.max() + 1 - ys.min())]
    note("holes", holes, only); note("sizes", SIZES, only)
    Image.fromarray(COLORS[None]).save(ART / "palette.png")


def again(names):
    """사람 동작 몇 개만 다시: draw.py people suit_eat …  이름을 안 주면 곱게 찍는 것(figure.FINE) 모두"""
    import figure
    clips, cast = dict(people.CLIPS), dict(people.CAST)
    for n in OWN: m = importlib.import_module(f"own.{n}"); clips.update(getattr(m, "CLIPS", {})); cast.update(getattr(m, "CAST", {}))
    path = ART / "people.json"; new = people.all_people({k: clips[k] for k in names or sorted(figure.FINE & set(clips))}, cast); d = json.loads(path.read_text()); d["clips"].update(new); path.write_text(json.dumps(d))


if __name__ == "__main__": again(sys.argv[2:]) if sys.argv[1:2] == ["people"] else main(sys.argv[1:])
