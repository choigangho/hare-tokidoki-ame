"""본편 집마다 벽과 지붕의 재료와 색을 뽑아 game/pixel/coats.json 에 적는다. python3 tools/pixel/coats.py
본편의 구운 집(game/generated/Homes.glb, tools/world/bake.py)에서 재료별 넓이를 재어 가장 넓은 것을 그 집의 것으로 본다."""
import json, struct, sys
from collections import Counter, defaultdict
from pathlib import Path
import numpy as np
from shapely import STRtree, points
from shapely.geometry import Polygon
ROOT = Path(__file__).resolve().parents[2]

ROOFS = {"kawara_a": "4a525a", "kawara_b": "62626a", "kawara_red": "7b4a39", "slate_a": "393941", "slate_b": "4a4139", "metal_brown": "624a41", "metal_blue": "395273", "metal_green": "4a624a", "tin": "62626a", "flat": "948b8b"}


def main():
    raw = (ROOT / "game/generated/Homes.glb").read_bytes(); n = struct.unpack("<I", raw[12:16])[0]; g = json.loads(raw[20:20 + n]); blob = raw[28 + n:]
    def acc(i):
        a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]; w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(blob, t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    names = [m.get("name", "") for m in g["materials"]]
    if "-v" in sys.argv: print(Counter(names).most_common(80)); print([nd.get("name") for nd in g["nodes"]][:20], len(g["meshes"]), list(g["meshes"][0]["primitives"][0]["attributes"]))
    old = json.loads((ROOT / "tools/terrain/data/houses.json").read_text())["houses"]; polys = [Polygon(h["poly"]).buffer(.3) for h in old]; ids = [h["id"] for h in old]; tree = STRtree(polys); found = defaultdict(lambda: ([], []))
    for nd in g["nodes"]:
        for p in g["meshes"][nd["mesh"]]["primitives"] if "mesh" in nd else ():
            what = {"Facade": 0, "Roof": 1}.get(names[p["material"]] if "material" in p else "")
            if what is None: continue
            v = acc(p["attributes"]["POSITION"]).astype(float); col = acc(p["attributes"]["COLOR_0"]).astype(float); col = col / (65535 if col.max() > 300 else 255 if col.max() > 1.5 else 1)
            f = acc(p["indices"]).reshape(-1, 3).astype(int) if "indices" in p else np.arange(len(v)).reshape(-1, 3); t = v[f]; c = t.mean(1); s = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2
            a, b = tree.query(points(c[:, 0], -c[:, 2]), predicate="within")
            for i, j in zip(a, b): found[ids[j]][what].append((s[i], *col[f[i]].mean(0)[:3]))
    out = {}; look = json.loads((ROOT / "tools/terrain/data/house_look.json").read_text())["houses"]; look = {h["id"]: h.get("roof_mat") or "" for h in (look if isinstance(look, list) else look.values())}
    for h in json.loads((ROOT / "game/pixel/village.json").read_text())["houses"]:
        if h["id"] not in found:      # 본편에서 덩어리를 나눠 이름이 갈린 집은 지붕 재료 표의 색을 쓴다. 벽은 원래 이름의 집을 따른다
            roof = next((c for k, c in ROOFS.items() if k in look.get(h["id"], "")), ""); wall = out.get(h["id"].split(".")[0], ["", ""])[0]
            if roof: out[h["id"]] = [wall or "cdc6b4", roof]
            continue
        out[h["id"]] = []
        for q in found[h["id"]]:      # 가장 넓은 색. 값은 화면 색(sRGB)
            c = Counter()
            for a, *k in q: k = np.clip(k, 0, 1); k = np.where(k <= .0031308, k * 12.92, 1.055 * k ** (1 / 2.4) - .055); c["%02x%02x%02x" % tuple((k * 31).round().astype(int) * 255 // 31)] += a
            out[h["id"]].append(c.most_common(1)[0][0] if c else "")
    (ROOT / "game/pixel/coats.json").write_text(json.dumps(out)); print(len(out), "채"); [print(n, Counter(v[k] for v in out.values()).most_common(30)) for k, n in enumerate(("벽", "지붕"))]


if __name__ == "__main__": main()
