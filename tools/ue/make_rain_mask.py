"""비 가림 지도(T_RainOcc) 굽기 — 처마 밑·고가 밑·다리 밑·굴 속을 마른 채로 두기 위한 '위에서 본 가장 높은 면' 높이 지도.

    python3 tools/ue/make_rain_mask.py [glb 폴더] [출력 폴더] [--sheet]
기본: ue/Asagiri/Import/ 의 SM_Houses·SM_Buildings·SM_Paths·SM_Terrain·SM_Walls(굴·포털만) → assets/rain_v10/
결과:
- T_RainOcc.png   16비트 흑백 1024², 한 칸 0.25 m(플레이 범위 둘레 256 m). 값 = 그 칸 위에 있는 가장 높은 면의 높이(z0..z0+zr 을 0..65535).
- rain_occ.json   재질이 쓸 숫자(언리얼 cm): X0·Y0(왼쪽 위 칸 모서리), Size(한 변 cm), Z0·ZRange.
재질(MF_Wet)에서: UV = ((X − X0)/Size, (Y − Y0)/Size), Occ = Z0 + tex × ZRange,
    dry = saturate((Occ − 픽셀Z − 40) / 30)  → 머리 위 40 cm 넘게 뭔가 있으면 마름(지형 칸 안 경사·처마 끝은 쌍선형 보간으로 부드럽게).
make_houses.py·make_meshes.py 로 glb 를 다시 쓴 뒤 다시 돌릴 것(4초 안팎). 결정적.
좌표: glTF (gx, gy, gz) = 설계 (x, z, −y), 언리얼 (X, Y, Z) = (gx, gz, gy)·100 → 이미지 열 = X, 행 = Y(아래로 갈수록 남쪽).
"""
import os, sys, json, struct
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
SRC = args[0] if args else os.path.join(ROOT, "ue/Asagiri/Import")
OUT = args[1] if len(args) > 1 else os.path.join(ROOT, "assets/rain_v10")
os.makedirs(OUT, exist_ok=True)
N, CELL = 1024, 0.25                                     # 1024 칸 × 0.25 m = 256 m
D = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
B = np.array(D["boundary"]); c = (B.min(0) + B.max(0)) / 2
GX0 = c[0] - N * CELL / 2                                # 왼쪽 모서리 x
GZ0 = -c[1] - N * CELL / 2                               # 위 모서리 gz(= −y, 북쪽)


def load(path, keep=lambda n: True):
    b = open(path, "rb").read(); jl = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + jl]); bin_ = b[20 + jl + 8:]
    for pr in J["meshes"][0]["primitives"]:
        name = J["materials"][pr["material"]]["name"]
        if not keep(name): continue
        def acc(i, dt, n):
            a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]
            return np.frombuffer(bin_[v["byteOffset"]:v["byteOffset"] + v["byteLength"]], dt).reshape(-1, n)
        yield name, acc(pr["attributes"]["POSITION"], np.float32, 3), acc(pr["indices"], np.uint32, 3)


TOP = np.full((N, N), -1e9)


def raster(G, I):
    """삼각형마다 덮는 칸의 중심에서 높이(gy)를 구해 칸별 최댓값. 작은 삼각형은 꼭짓점 최댓값을 그 칸에."""
    T = G[I].astype(np.float64)                          # (n,3,3)
    u = (T[..., 0] - GX0) / CELL; v = (T[..., 2] - GZ0) / CELL; h = T[..., 1]
    umin = np.floor(u.min(1)).astype(int); umax = np.floor(u.max(1)).astype(int)
    vmin = np.floor(v.min(1)).astype(int); vmax = np.floor(v.max(1)).astype(int)
    ok = (umax >= 0) & (vmax >= 0) & (umin < N) & (vmin < N)
    small = ok & (umax - umin <= 1) & (vmax - vmin <= 1)
    for k in np.nonzero(small)[0]:                       # 꼭짓점이 든 칸들에 최댓값
        for j in range(3):
            a, b_ = int(np.floor(u[k, j])), int(np.floor(v[k, j]))
            if 0 <= a < N and 0 <= b_ < N and TOP[b_, a] < h[k].max(): TOP[b_, a] = h[k].max()
    for k in np.nonzero(ok & ~small)[0]:
        a0, a1 = max(umin[k], 0), min(umax[k], N - 1); b0, b1 = max(vmin[k], 0), min(vmax[k], N - 1)
        X, Y = np.meshgrid(np.arange(a0, a1 + 1) + 0.5, np.arange(b0, b1 + 1) + 0.5)
        (ax, bx, cx), (ay, by, cy) = u[k], v[k]
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-12: continue
        w0 = ((by - cy) * (X - cx) + (cx - bx) * (Y - cy)) / den; w1 = ((cy - ay) * (X - cx) + (ax - cx) * (Y - cy)) / den; w2 = 1 - w0 - w1
        m = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not m.any(): continue
        z = w0 * h[k, 0] + w1 * h[k, 1] + w2 * h[k, 2]
        sub = TOP[b0:b1 + 1, a0:a1 + 1]
        np.maximum(sub, np.where(m, z, -1e9), out=sub)


WALL_KEEP = ("W_tunnel", "W_portal", "W_garage", "W_porch")   # 굴·포털·차고 지붕·포치 지붕(담·난간은 빼기: 담 위 선이 길을 마르게 함)
THIN = ("H_pole", "H_rail", "H_meter", "H_ac", "H_lamp", "H_plate", "B_pipe", "B_sign", "B_clock", "B_ac", "R_steel_ladder")  # 가는 것: 밑 땅에 마른 줄이 생김
keep_ = lambda n: not n.startswith(THIN)
SRCS = [("SM_Terrain", keep_), ("SM_Paths", keep_), ("SM_Buildings", keep_),
        ("SM_Houses", keep_), ("SM_Walls", lambda n: n.startswith(WALL_KEEP))]
for f, keep in SRCS:
    p = os.path.join(SRC, f + ".glb")
    if not os.path.exists(p): print("없음", p); continue
    nt = 0
    for name, G, I in load(p, keep): raster(G, I); nt += len(I)
    print(f, "tris", nt)

empty = TOP < -1e8
z0 = float(np.floor(TOP[~empty].min())) - 1.0; zr = float(np.ceil(TOP[~empty].max() - z0)) + 1.0
TOP[empty] = z0
img = np.round((TOP - z0) / zr * 65535).astype(np.uint16)
Image.fromarray(img).save(os.path.join(OUT, "T_RainOcc.png"))
meta = dict(note="UE cm. UV = ((X - X0) / Size, (Y - Y0) / Size). Occ = Z0 + tex * ZRange. 행 = +Y(남).",
            X0=round(GX0 * 100, 1), Y0=round(GZ0 * 100, 1), Size=N * CELL * 100, Z0=round(z0 * 100, 1), ZRange=round(zr * 100, 1),
            cell_cm=CELL * 100, px=N)
json.dump(meta, open(os.path.join(OUT, "rain_occ.json"), "w"), indent=1)
print("wrote T_RainOcc.png", meta)

if "--sheet" in sys.argv:                                 # 확인: 지형 높이(빈 하늘 칸이 없는지)와 '지형보다 40 cm 넘게 높은 가림' 칸
    terr = np.full((N, N), -1e9); TOP_ = TOP.copy(); TOP[:] = -1e9
    for name, G, I in load(os.path.join(SRC, "SM_Terrain.glb")): raster(G, I)
    terr = TOP.copy(); TOP[:] = TOP_
    cover = ((TOP_ - terr) > 0.4) & (terr > -1e8)
    rgb = np.stack([(TOP_ - z0) / zr] * 3, -1); rgb[cover] = rgb[cover] * 0.4 + np.array([0.9, 0.35, 0.1]) * 0.6
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save("/tmp/rain_occ_sheet.png"); print("sheet /tmp/rain_occ_sheet.png", "가림 칸", int(cover.sum()))
