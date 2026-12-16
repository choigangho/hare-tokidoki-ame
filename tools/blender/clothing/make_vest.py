"""시오리 남색 니트 조끼(V넥)를 셔츠 텍스처에 그려 넣음.
입력: VRoid 셔츠 텍스처(tops.png)와 셔츠 면 목록(tops_faces.json: 면마다 꼭짓점 위치·UV·뼈 가중치, 블렌더로 뽑음).
출력: game/modules/story/chars/shiori/tops_vest.png (vrm_post_import.gd 가 시오리 Tops 재질에 끼움)
좌표: 블렌더 glTF(z 위, 앞 = -y, 왼쪽 = +x), 키 158 cm 모델 기준 m.
"""
import json, sys, math, random
from PIL import Image, ImageDraw, ImageFilter

src_png, faces_json, out_png = sys.argv[1:4]
base = Image.open(src_png).convert("RGBA")
W, H = base.size
faces = json.load(open(faces_json))["faces"]

NAVY = (34, 40, 72)           # 도형 인형 vest (0.12, 0.14, 0.26) 쯤
HEM_Z = 0.80                  # 조끼 밑단: 셔츠 밑단(0.845)까지 덮음(흰 셔츠 띠가 안 보이게)
RIB = 0.035                   # 밑단·목둘레·진동 둘레 고무뜨기 폭(m)

def xmax(z):                  # 진동 둘레(팔 구멍): 가슴 아래는 넓게, 어깨로 갈수록 좁아짐
    return 0.165 if z < 1.10 else 0.165 - (z - 1.10) * 0.36

def vhalf(z):                 # 앞 V넥 반폭
    return max(0.0, (z - 1.06) * 0.43)

def inside(x, y, z, w):
    if z < HEM_Z or z > 1.275:
        return 0
    if sum(w.get(k, 0) for k in ("J_Bip_L_UpperArm", "J_Bip_R_UpperArm", "J_Bip_L_LowerArm", "J_Bip_R_LowerArm")) > 0.45:
        return 0
    if w.get("J_Bip_C_Neck", 0) + w.get("J_Bip_C_Head", 0) > 0.3:
        return 0
    ax = abs(x)
    if ax > xmax(z):
        return 0
    if y < 0 and ax < vhalf(z):   # 앞: V넥
        return 0
    if y >= 0 and z > 1.24 and ax < 0.075:   # 뒤: 둥근 목둘레
        return 0
    # 고무뜨기 테두리인지
    edge = (z < HEM_Z + RIB) or (xmax(z) - ax < RIB * 0.8) or (y < 0 and ax - vhalf(z) < RIB * 0.7)
    return 2 if edge else 1

import numpy as np
# 면마다 삼각형으로 쪼개 UV 공간에 래스터: 픽셀마다 3D 위치(무게중심 보간)와 팔·목 가중치 → 경계가 면 모양을 안 따르고 매끈함
pos = np.full((H, W, 3), np.nan, np.float32)
arm = np.zeros((H, W), np.float32)
neck = np.zeros((H, W), np.float32)
ARMS = ("J_Bip_L_UpperArm", "J_Bip_R_UpperArm", "J_Bip_L_LowerArm", "J_Bip_R_LowerArm")
for f in faces:
    for t in range(1, len(f) - 1):
        tri = [f[0], f[t], f[t + 1]]
        P = np.array([[v["uv"][0] * W, (1 - v["uv"][1]) * H] for v in tri])
        X = np.array([v["co"] for v in tri], np.float32)
        A = np.array([sum(v["w"].get(k, 0) for k in ARMS) for v in tri], np.float32)
        N = np.array([v["w"].get("J_Bip_C_Neck", 0) + v["w"].get("J_Bip_C_Head", 0) for v in tri], np.float32)
        x0, y0 = np.floor(P.min(0)).astype(int) - 1
        x1, y1 = np.ceil(P.max(0)).astype(int) + 1
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        (ax, ay), (bx, by), (cx, cy) = P
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        l2 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / den
        l3 = 1 - l1 - l2
        e = -0.02                                   # 이음매 틈 막으려 살짝 밖까지
        ins = (l1 >= e) & (l2 >= e) & (l3 >= e)
        L = np.stack([l1, l2, l3], -1)[ins]
        yy, xx = gy[ins].astype(int), gx[ins].astype(int)
        pos[yy, xx] = L @ X
        arm[yy, xx] = L @ A
        neck[yy, xx] = L @ N
x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
ok = ~np.isnan(z)
ax_ = np.abs(np.nan_to_num(x))
zz = np.nan_to_num(z)
xm = np.where(zz < 1.10, 0.165, 0.165 - (zz - 1.10) * 0.2)     # 진동 둘레: 어깨 쪽 끈이 너무 가늘지 않게
vh = np.maximum(0, (zz - 1.13) * 0.52)                           # V넥: 가슴 가운데(1.13 m)에서 시작
front = np.nan_to_num(y) < 0
body = ok & (zz >= HEM_Z) & (zz <= 1.275) & (arm < 0.45) & (neck < 0.3) & (ax_ <= xm)
body &= ~(front & (ax_ < vh)) & ~(~front & (zz > 1.24) & (ax_ < 0.075))
edge = body & ((zz < 0.845 + RIB) | (xm - ax_ < RIB * 0.8) | (front & (ax_ - vh < RIB * 0.7)))
print("픽셀: 몸판 %d, 테두리 %d" % (int(body.sum()), int(edge.sum())))

img = np.asarray(base).astype(np.float32)
lum = img[..., :3].mean(-1) / 235.0
shade = 0.55 + 0.45 * np.minimum(1.15, lum)
XX = np.arange(W)[None, :].repeat(H, 0)
rnd = np.random.default_rng(7).uniform(-0.03, 0.03, (H, W))
rib_body = 0.93 + 0.07 * np.sin(XX * 1.9) + rnd
rib_edge = 0.82 + 0.18 * ((XX // 3) % 2)
k = shade * np.where(edge, rib_edge, rib_body)
navy = np.array(NAVY, np.float32)
out = img.copy()
out[body, :3] = (k[body, None] * navy[None, :])
out[body, 3] = 255
# 소매 끝 검은 줄(VRoid 셔츠 무늬) → 흰색: 소매에서 어두운 픽셀만
cuff = ok & ~body & (arm >= 0.45) & (lum < 0.55)
out[cuff, :3] = np.array([236, 236, 240], np.float32)
print("소매 줄 픽셀 %d → 흰색" % int(cuff.sum()))
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(out_png)
print("→", out_png)
