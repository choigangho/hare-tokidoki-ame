"""본편 집의 뼈대를 이름으로 꺼낸다. 재질은 버리고 면만, 도트 거리 좌표(town_bake.py 와 같음)로 옮긴다.
    python3 tools/world/bake.py ; bash tools/pixel/bones.sh /tmp/dump      2분 반, 6 GB
    python3 tools/pixel/bones.py /tmp/dump B2397 B2391 …      (all 이면 village.json 의 모든 집)
나오는 것: game/pixel/art/bones/이름.bin. Bones.gd 가 읽는다. 이름은 village.json 과 같다."""
import json, struct, sys, zlib
from collections import defaultdict
from pathlib import Path
import numpy as np
from shapely import STRtree, points
from shapely.geometry import Polygon

ROOT = Path(__file__).resolve().parents[2]; OUT = ROOT / "game/pixel/art/bones"
C, D = .9285, .3714; ORIGIN = np.array([278.6, 3.28, -78.0])
# 땅, 풀, 전선, 전철은 집이 아니다
NOT_SHADER = {"Ground.gdshader", "TrackBed.gdshader", "Drain.gdshader", "Quay.gdshader", "Wharf.gdshader", "Petals.gdshader", "Flower.gdshader", "Plumage.gdshader", "CatFur.gdshader", "CatSkin.gdshader", "Cable.gdshader", "Carriage.gdshader", "LineMesh.gdshader", "CarriageGlass.gdshader", "Canopy.gdshader", "Leaf.gdshader", "Sprig.gdshader"}
NOT_HOME = ("Cat", "Bird", "Kite", "Glory", "Grove", "Flower", "Wire", "PowerLine", "Line.", "Shrub", "Pine", "Scrub", "Ferry", "Tug", "Vessel", "Sow", "Forest", "Rain", "Air.gd", "Contact")


def street(p):
    q = p - ORIGIN; return np.stack([q[..., 0] * C - q[..., 2] * D, q[..., 1], q[..., 0] * D + q[..., 2] * C], -1)


class Dump:
    def __init__(self, folder):
        self.list = json.loads((Path(folder) / "bones.json").read_text()); self.bin = np.memmap(Path(folder) / "bones.bin", np.uint8, "r")

    def tris(self, r):
        at, nv, ni = r[2], r[3], r[4]; v = np.frombuffer(self.bin[at:at + nv * 12].tobytes(), "<f4").reshape(-1, 3).astype(float)
        return v[np.frombuffer(self.bin[at + nv * 12:at + nv * 12 + ni * 4].tobytes(), "<i4").reshape(-1, 3)] if ni else v[:nv // 3 * 3].reshape(-1, 3, 3)


def houses():
    out = {}
    for h in json.loads((ROOT / "game/pixel/village.json").read_text())["houses"]:
        ps = []
        for b in h["blocks"]:
            if "line" in b: ps.append(Polygon(b["line"]).buffer(0))
            else:
                x, z, a, l, w = b["box"]; u, v = np.array([np.cos(a), np.sin(a)]) * l / 2, np.array([-np.sin(a), np.cos(a)]) * w / 2; o = np.array([x, z]); ps.append(Polygon([o - u - v, o + u - v, o + u + v, o - u + v]))
        out[h["id"]] = (ps, h)
    return out


def gather(dump, want, reach=1.3):
    """집마다 [(코드, 이름, 셰이더, 색, 그림, 면들)]. 한 면은 가장 가까운 집 하나에만 붙는다"""
    all_ = houses(); near = [(i, p) for i, (ps, h) in all_.items() for p in ps]; tree = STRtree([p for _, p in near]); out = defaultdict(list)
    box = np.array([np.r_[np.min([p.bounds[:2] for p in all_[i][0]], 0) - 3, np.max([p.bounds[2:] for p in all_[i][0]], 0) + 3] for i in want]); names = np.array([i for i, _ in near])
    for r in dump.list:
        if r[5] in NOT_SHADER or any(k in r[0] or k in r[1] for k in NOT_HOME): continue
        t = street(dump.tris(r)); c = t.mean(1)
        on = np.zeros(len(c), bool) if len(want) < 20 else np.ones(len(c), bool)
        for x0, z0, x1, z1 in (box if len(want) < 20 else ()): on |= (c[:, 0] > x0) & (c[:, 0] < x1) & (c[:, 2] > z0) & (c[:, 2] < z1)
        if not on.any(): continue
        t, c = t[on], c[on]; (a, b), far = tree.query_nearest(points(c[:, 0], c[:, 2]), max_distance=reach, return_distance=True, all_matches=False)
        for i in np.unique(names[b]):
            if i not in want: continue
            m = a[names[b] == i]; h = all_[i][1]; y = c[m, 1]; m = m[(y > h["foot"] - .4) & (y < max(q.get("ridge", q["eave"]) for q in h["blocks"]) + 3.5)]
            if len(m): out[i].append((r[0], r[1], r[5], r[6], r[7], t[m]))
    return out


PANE = {"c6d1cf", "97a6ad", "afc8d0", "35404a", "48515a", "444d55", "6b7476", "545f65", "596a7e"}      # 본편이 유리에 쓰는 색
KINDS = ["wall", "roof", "glass", "door", "stone", "trim"]


def kind(part):
    home, name, sh, tone, art, t = part; hex_ = "".join("%02x" % min(255, round(max(q, 0) * 255)) for q in tone[:3]) if tone else ""
    if sh == "Window.gdshader" or hex_ in PANE: return 2
    if sh == "Roof.gdshader": return 1
    if sh == "Entry.gdshader": return 3
    if sh in ("Blockwork.gdshader", "Masonry.gdshader"): return 4
    return 0 if sh in ("Facade.gdshader", "ShopFront.gdshader") else 5


def lumps(t):
    """꼭짓점을 나눠 가진 면끼리 묶은 번호"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    _, v = np.unique(np.round(t.reshape(-1, 3) * 200).astype(np.int64), axis=0, return_inverse=True); v = v.reshape(-1, 3); n = v.max() + 1
    return connected_components(coo_matrix((np.ones(len(v) * 2), (np.r_[v[:, 0], v[:, 1]], np.r_[v[:, 1], v[:, 2]])), (n, n)), directed=False)[1][v[:, 0]]


def tidy(parts, small=.34):
    """잔 조각을 버린다. 벽돌 한 장, 나사, 화분 잎처럼 긴 변이 small 보다 짧은 덩이. 도트로 새로 그릴 것들이다"""
    out = defaultdict(list)
    for p in parts:
        t = p[5]; g = lumps(t); lo = np.full((g.max() + 1, 3), 1e9); hi = -lo
        for k in range(3): np.minimum.at(lo, g, t[:, k]); np.maximum.at(hi, g, t[:, k])
        t = t[((hi - lo).max(1) >= small)[g]]
        if len(t): out[kind(p)].append(t)
    return {k: np.concatenate(v) for k, v in out.items()}


def openings(t):
    """유리 덩이마다 [가운데 x, y, z, 바깥 방향(라디안), 너비, 높이]"""
    out = []; g = lumps(t)
    for k in np.unique(g):
        q = t[g == k]; n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); a = np.linalg.norm(n, axis=1); n = n[np.argmax(a)]
        if abs(n[1]) > .5 * np.linalg.norm(n): continue
        way = np.arctan2(n[0], n[2]); p = q.reshape(-1, 3); u = p[:, 0] * np.cos(way) - p[:, 2] * np.sin(way); c = (p.min(0) + p.max(0)) / 2
        if np.ptp(u) > .2 and np.ptp(p[:, 1]) > .2: out.append([round(float(x), 3) for x in (*c, way, np.ptp(u), np.ptp(p[:, 1]))])
    return out


def save(name, groups):
    OUT.mkdir(parents=True, exist_ok=True); head, body = {"parts": []}, b""
    for k, t in sorted(groups.items()):
        v, i = np.unique(np.round(t.reshape(-1, 3), 3), axis=0, return_inverse=True); v = v.astype("<f4"); i = i.reshape(-1).astype("<i4"); head["parts"].append([KINDS[k], len(v), len(i)]); body += v.tobytes() + i.tobytes()
    head["panes"] = openings(groups[2]) if 2 in groups else []; h = json.dumps(head).encode(); h += b" " * (-len(h) % 4); raw = struct.pack("<I", len(h)) + h + body
    (OUT / f"{name}.bin").write_bytes(struct.pack("<I", len(raw)) + zlib.compress(raw, 9)); return (OUT / f"{name}.bin").stat().st_size


if __name__ == "__main__":
    want = sys.argv[2:] if sys.argv[2:] != ["all"] else list(houses()); got = gather(Dump(sys.argv[1]), want); total = [0, 0, 0]
    for i in want:
        if i not in got: print(f"{i}: 본편에 모양이 없음"); continue
        g = tidy(got[i]); a, b, c = sum(len(p[5]) for p in got[i]), sum(map(len, g.values())), save(i, g); total = [total[0] + a, total[1] + b, total[2] + c]
        if len(want) < 20: print(f"{i}: 본편 면 {a}, 뼈대 면 {b}, {c / 1024:.0f} KB, 창 {len(openings(g[2])) if 2 in g else 0}")
    print(f"모두 {len(got)}채: 본편 면 {total[0]}, 뼈대 면 {total[1]}, {total[2] / 1048576:.1f} MB")
