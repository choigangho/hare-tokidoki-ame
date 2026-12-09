"""흩뿌리기 자리 검사용 '세로 기둥' 조회: 굽힌 glb(SM_Terrain·Paths·Walls·Houses·Buildings)를 읽어
한 점 (x, y) 위아래로 어떤 면이 몇 m 높이에 있는지 알려 줌. make_scatter.py 가 씀(블렌더·언리얼 없이 numpy 만).

    G = Column("ue/Asagiri/Import")
    G.hits(x, y)          → [(z, 출처, 재질 이름), …] (높은 것부터)
    G.ground(x, y)        → 땅(Terrain·Paths) 맨 위 높이 또는 None
    G.check(x, y, r)      → (땅 높이, 사유) — 사유가 None 이면 놓아도 됨

거르는 사유: 'roof'(집·건물·처마·굴 지붕 밑), 'rail'(난간·펜스 X_* 밑/위), 'wall'(담·옹벽 몸통에 걸침),
           'step'(반지름 안 땅 높이 차 0.3 m 넘음 = 옹벽 끝·계단 모서리), 'void'(땅 없음).
좌표: 설계(x 동, y 북, z 위, m). glTF 는 (x, z, -y).
"""
import os, json, struct
import numpy as np

SRCS = ("SM_Terrain", "SM_Paths", "SM_Walls", "SM_Houses", "SM_Buildings")
GROUND_SRC = (0, 1)                       # Terrain, Paths
CELL = 1.0


def _load(path):
    b = open(path, "rb").read(); jl = struct.unpack("<I", b[12:16])[0]
    J = json.loads(b[20:20 + jl]); bin_ = b[20 + jl + 8:]

    def acc(i, dt, n):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]
        return np.frombuffer(bin_[v["byteOffset"] + a.get("byteOffset", 0):v["byteOffset"] + v["byteLength"]], dt)[:a["count"] * n].reshape(-1, n)
    for m in J["meshes"]:
        for pr in m["primitives"]:
            name = J["materials"][pr["material"]]["name"] if "material" in pr else "?"
            yield name, acc(pr["attributes"]["POSITION"], np.float32, 3), acc(pr["indices"], np.uint32, 3)


class Column:
    def __init__(self, folder):
        T, S, M = [], [], []
        self.mats = []
        for si, n in enumerate(SRCS):
            p = os.path.join(folder, n + ".glb")
            if not os.path.exists(p): continue
            for name, V, I in _load(p):
                V = np.c_[V[:, 0], -V[:, 2], V[:, 1]].astype(np.float64)   # glTF → 설계
                T.append(V[I]); S.append(np.full(len(I), si, np.int8))
                self.mats.append(name); M.append(np.full(len(I), len(self.mats) - 1, np.int32))
        if not T: raise FileNotFoundError(folder)
        self.T = np.concatenate(T); self.S = np.concatenate(S); self.M = np.concatenate(M)
        lo = self.T[..., :2].min(1); hi = self.T[..., :2].max(1)
        self.o = lo.min(0) - 1
        c0 = np.floor((lo - self.o) / CELL).astype(np.int64); c1 = np.floor((hi - self.o) / CELL).astype(np.int64)
        self.nx = int(c1[:, 0].max()) + 2
        span = (c1 - c0).max(1)
        cells, tris = [], []
        for d in range(int(span.max()) + 1):                # 같은 폭(d)끼리 한꺼번에
            k = np.nonzero(span == d)[0] if d < 6 else np.nonzero(span >= 6)[0]
            if not len(k): continue
            if d >= 6:
                for t in k:
                    gx, gy = np.meshgrid(np.arange(c0[t, 0], c1[t, 0] + 1), np.arange(c0[t, 1], c1[t, 1] + 1))
                    cells.append((gy * self.nx + gx).ravel()); tris.append(np.full(gx.size, t))
                break
            for dx in range(d + 1):
                for dy in range(d + 1):
                    gx = c0[k, 0] + dx; gy = c0[k, 1] + dy
                    ok = (gx <= c1[k, 0]) & (gy <= c1[k, 1])
                    cells.append((gy * self.nx + gx)[ok]); tris.append(k[ok])
        cells = np.concatenate(cells); tris = np.concatenate(tris)
        o = np.argsort(cells, kind="stable")
        self.cells, self.tris = cells[o], tris[o]
        self.cache = {}

    def hits(self, x, y):
        key = (round(x, 2), round(y, 2))
        if key in self.cache: return self.cache[key]
        g = int((y - self.o[1]) // CELL) * self.nx + int((x - self.o[0]) // CELL)
        a, b = np.searchsorted(self.cells, [g, g + 1])
        k = self.tris[a:b]; out = []
        if len(k):
            t = self.T[k]
            (ax, ay), (bx, by), (cx, cy) = t[:, 0, :2].T, t[:, 1, :2].T, t[:, 2, :2].T
            den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            nz = np.abs(den) > 1e-12; den = np.where(nz, den, 1)
            w0 = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / den
            w1 = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / den
            w2 = 1 - w0 - w1
            m = nz & (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
            z = w0 * t[:, 0, 2] + w1 * t[:, 1, 2] + w2 * t[:, 2, 2]
            out = sorted(((float(z[i]), SRCS[self.S[k[i]]], self.mats[self.M[k[i]]]) for i in np.nonzero(m)[0]), reverse=True)
        self.cache[key] = out
        return out

    def ground(self, x, y):
        g = [z for z, s, _ in self.hits(x, y) if s in ("SM_Terrain", "SM_Paths")]
        return max(g) if g else None

    def check(self, x, y, r=0.2, step=0.3, clear=0.05, roof_ok=None):
        """(땅 높이, 사유). 가운데 + 반지름 r 둘레 8점을 봄. roof_ok=2.2 → 땅에서 2.2 m 넘게 높은 지붕·처마는 괜찮음(살림살이)."""
        z0 = self.ground(x, y)
        if z0 is None: return None, "void"
        pts = [(x, y)] + [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.arange(8) * np.pi / 4]
        for k, (px, py) in enumerate(pts):
            hs = self.hits(px, py)
            gz = [z for z, s, _ in hs if s in ("SM_Terrain", "SM_Paths")]
            if not gz: return z0, "void"
            g = max(gz)
            if abs(g - z0) > step: return z0, "step"
            for z, s, mat in hs:
                if z <= g + clear: break                  # 땅보다 낮은 건 상관없음(높은 것부터 정렬)
                if s in ("SM_Terrain", "SM_Paths"): continue
                if mat.startswith("X_"): return z0, "rail"
                if s == "SM_Walls" and z < g + 6 and not mat.startswith(("W_tunnel", "W_portal", "W_garage", "W_porch")): return z0, "wall"
                if roof_ok is not None and z > g + roof_ok: continue
                return z0, "roof"
        return z0, None
