"""v11 집 겉모습 표: 실제 집 윤곽 + 항공사진 → 집마다 지붕 조각·모양·색·층수(data/house_look.json).
왜: 예전엔 윤곽이 ㄱ자·ㄷ자·비스듬해도 '가장 작은 네모' 박공 하나를 덮어 지붕이 벽 밖으로 삐져나가고 빈 모서리 위에 떴음.
어떻게:
  1) 윤곽의 주축(긴 변 방향 mod 90°)으로 돌려 0.4 m 칸으로 찍고, 겹쳐도 되는 가장 큰 네모를 차례로 뽑음(날개마다 하나, 최대 4).
     조각 = 네모 ∩ 윤곽 의 볼록 껍질(비스듬히 잘린 모서리는 그 변을 따라 지붕 면이 생김).
  2) 좁고 작은 곁 조각(폭 3.6 m 안, 집 넓이 35 % 안, 큰 조각에 붙음) = 下屋(덧달아 낸 낮은 칸): 한 층, 외쪽 지붕(큰 조각 반대로 흘림).
  3) 항공사진(1 m 실측 구간 photo_B, 약 0.5 m/화소)에서 조각마다 색·밝기 고름·용마루 방향(두 쪽 밝기 차)을 읽어
     모양(박공 切妻 / 모임 寄棟 / 외쪽 片流れ / 평지붕 陸屋根)과 재질을 정함. 사진이 애매하면 동네 비율대로 섞되 이웃과 같은 조합은 피함.
  4) 층수: 堅ろう(3102) = 평지붕 3층 안팎, 나머지는 넓이·위층 현관·해시로 1~3층.
house_roofs.py 가 이 표로 지붕·벽 메시를 지음(윗면 겹침 = 조각마다 지붕 함수의 위 껍질 → 골·용마루가 정확히 만남).
python3 house_look.py [data 폴더] [사진 확인 그림 폴더]
"""
import sys, os, json, math, hashlib
import numpy as np
from shapely.geometry import Polygon, box, Point
from shapely.ops import unary_union
from shapely import affinity
from skimage.draw import polygon as rpoly
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import story_bld  # noqa: E402

PHOTO = "/mnt/project-files/plan11/base/photo_B.jpg"; PHOTO_BOX = (-40.0, 380.0, -40.0, 340.0)
CELL = 0.4
FLOOR, BASE = 2.8, 0.45

# 지붕 재질(mat_plan.json 칸) 사진 색 대표값 — 사진은 흐리고 밝게 나와서 재질 색이 아니라 '사진에서 보이는 색'으로 견줌
ROOF_LOOK = {
    "H_roof_kawara_a":   ((88, 92, 98), "いぶし 기와(짙은 은회색)"),
    "H_roof_kawara_b":   ((118, 120, 122), "바랜 회색 기와"),
    "H_roof_kawara_red": ((128, 84, 66), "적갈색 釉薬 기와(石州瓦 계열)"),
    "H_roof_slate_a":    ((70, 72, 78), "검은 コロニアル(새 집)"),
    "H_roof_slate_b":    ((100, 90, 82), "갈색 コロニアル"),
    "H_roof_metal_brown": ((112, 88, 74), "갈색 칠한 함석"),
    "H_roof_metal_blue": ((86, 104, 120), "파란 함석"),
    "H_roof_metal_green": ((92, 110, 96), "초록 함석"),
    "H_roof_tin":        ((132, 110, 96), "녹슨 トタン"),
    "H_roof_flat":       ((162, 162, 156), "평지붕 방수(회색)"),
}
PITCHED_MATS = [k for k in ROOF_LOOK if k != "H_roof_flat"]


def rd(D, n): return json.load(open(os.path.join(D, n)))


def main_axis(g):
    """긴 변 길이로 가중한 변 방향(mod 90°) 최빈값."""
    c = np.asarray(g.exterior.coords); v = np.diff(c, axis=0); L = np.hypot(v[:, 0], v[:, 1])
    a = np.degrees(np.arctan2(v[:, 1], v[:, 0])) % 90.0
    best, bs = 0.0, -1
    for t in np.arange(0, 90, 0.5):
        d = np.minimum(np.abs(a - t), 90 - np.abs(a - t))
        s = float(np.sum(L * np.exp(-(d / 4.0) ** 2)))
        if s > bs: best, bs = t, s
    return best


def max_rect_hist(mask, gain):
    """mask(채워진 칸) 안의 네모 중 gain(아직 안 덮인 칸=1, 덮인 칸=작은 음수) 합이 가장 큰 것. 반환 (r0, r1, c0, c1, 합).
    위·아래 경계마다 '모든 줄이 채워진 열'의 연속 구간을 통째로 잡음(구간 일부만 잡는 경우는 다음 바퀴가 채움)."""
    R, C = mask.shape; best = (0, 0, 0, 0, 0.0)
    G = np.vstack([np.zeros((1, C)), np.cumsum(gain, axis=0)])
    for r0 in range(R):
        ok = np.ones(C, bool)
        for r1 in range(r0, R):
            ok &= mask[r1]
            if not ok.any(): break
            col = np.where(ok, G[r1 + 1] - G[r0], 0.0)
            e = np.diff(np.concatenate([[0], ok.astype(np.int8), [0]]))
            st, en = np.where(e == 1)[0], np.where(e == -1)[0]
            cs = np.concatenate([[0.0], np.cumsum(col)])
            sums = cs[en] - cs[st]; k = int(np.argmax(sums))
            if sums[k] > best[4]: best = (r0, r1 + 1, int(st[k]), int(en[k]), float(sums[k]))
    return best


def decompose(g, ang):
    """윤곽 g → 조각 목록(설계 좌표 다각형) + 각 조각 축 정보."""
    c0 = g.centroid
    gr = affinity.rotate(g, -ang, origin=c0, use_radians=False)
    x0, y0, x1, y1 = gr.bounds
    nx, ny = int(math.ceil((x1 - x0) / CELL)) + 1, int(math.ceil((y1 - y0) / CELL)) + 1
    ring = np.asarray(gr.exterior.coords)
    rr, cc = rpoly((ring[:, 1] - y0) / CELL, (ring[:, 0] - x0) / CELL, (ny, nx))
    mask = np.zeros((ny, nx), bool); mask[rr, cc] = True
    for h in gr.interiors:
        hr = np.asarray(h.coords); rr, cc = rpoly((hr[:, 1] - y0) / CELL, (hr[:, 0] - x0) / CELL, (ny, nx)); mask[rr, cc] = False
    total = mask.sum(); covered = np.zeros_like(mask); rects = []
    minc = int(2.2 / CELL)
    for _ in range(4):
        gain = np.where(covered, -0.02, 1.0) * mask
        r0, r1, c0_, c1, s = max_rect_hist(mask, gain)
        if s * CELL * CELL < (7.0 if rects else 0.0) or (r1 - r0) < minc or (c1 - c0_) < minc:
            if rects: break
        rects.append((r0, r1, c0_, c1)); covered[r0:r1, c0_:c1] |= mask[r0:r1, c0_:c1]
        if (mask & ~covered).sum() < 0.09 * total: break
    # 날개만 남김: 큰 네모(몸채) 밖으로 2.5 m 넘게, 8 m² 넘게 뻗은 네모만 날개(ㄱ·T·ㄷ자). 아니면 버리고 자투리(한 층 덧칸)가 덮음
    if rects:
        m0 = rects[0]; keep = [m0]
        for (r0, r1, c0_, c1) in rects[1:]:
            ext_r = max(m0[0] - r0, r1 - m0[1], 0); ext_c = max(m0[2] - c0_, c1 - m0[3], 0)                # 한쪽으로 뻗은 길이(양쪽 조금씩 = 날개 아님)
            outside = (r1 - r0) * (c1 - c0_) - max(0, min(r1, m0[1]) - max(r0, m0[0])) * max(0, min(c1, m0[3]) - max(c0_, m0[2]))
            if max(ext_r, ext_c) * CELL >= 2.5 and outside * CELL * CELL >= 8.0: keep.append((r0, r1, c0_, c1))
        rects = keep
    pieces = []
    for (r0, r1, c0_, c1) in rects:
        rb = box(x0 + c0_ * CELL, y0 + r0 * CELL, x0 + c1 * CELL, y0 + r1 * CELL)
        pr = rb.buffer(0.3, join_style=2).intersection(gr)                 # 칸 맞춤 오차를 윤곽 끝까지 붙임
        if pr.is_empty: continue
        pc = pr.convex_hull.intersection(rb.buffer(0.3, join_style=2))
        pieces.append(affinity.rotate(pc, ang, origin=c0, use_radians=False))
    # 합치기: 두 조각의 볼록 껍질이 둘의 합집합을 거의 그대로 덮으면(빈 데 12 % 안) 한 조각 = 한 지붕(나란한 띠가 M자 지붕 여럿이 되지 않게)
    merged = True
    while merged and len(pieces) > 1:
        merged = False; best = None
        for i in range(len(pieces)):
            for j in range(i + 1, len(pieces)):
                U = unary_union([pieces[i], pieces[j]]); Hh = U.convex_hull
                waste = (Hh.area - U.area) / max(Hh.area, 1e-6); out_g = Hh.difference(g.buffer(0.3)).area / max(Hh.area, 1e-6)
                if waste < 0.12 and out_g < 0.06 and (best is None or waste < best[0]): best = (waste, i, j, Hh)
        if best:
            _, i, j, Hh = best; pieces = [p for k, p in enumerate(pieces) if k not in (i, j)] + [Hh]; merged = True
    left = g.difference(unary_union(pieces).buffer(0.02)) if pieces else g
    return pieces, left, float(1.0 - (mask & ~covered).sum() / max(total, 1))


class Photo:
    def __init__(s):
        s.im = np.asarray(Image.open(PHOTO).convert("RGB")).astype(np.float32); s.H, s.W = s.im.shape[:2]
        x0, x1, y0, y1 = PHOTO_BOX; s.sx = s.W / (x1 - x0); s.sy = s.H / (y1 - y0); s.x0, s.y1 = x0, y1

    def mask(s, poly):
        r = np.asarray(poly.exterior.coords)
        rr, cc = rpoly((s.y1 - r[:, 1]) * s.sy, (r[:, 0] - s.x0) * s.sx, (s.H, s.W)); return rr, cc

    def stats(s, poly):
        if poly.is_empty or poly.area < 1.0: return None
        rr, cc = s.mask(poly)
        if len(rr) < 4: return None
        px = s.im[rr, cc]; return px


def classify(P, piece, u, ft):
    """사진에서 조각 특징: 중앙 색, 고름(표준편차), 긴 축/짧은 축으로 나눈 두 쪽 밝기 차, 끝 삼각 대 옆면 차."""
    inner = piece.buffer(-0.7)
    if inner.is_empty or inner.area < 2.0: inner = piece.buffer(-0.3)
    px = P.stats(inner) if not inner.is_empty else None
    if px is None or len(px) < 6: return None
    med = np.median(px, axis=0); lum = px.mean(axis=1); sd = float(np.std(lum))
    c = np.asarray(inner.centroid.coords[0]); v = np.array([-u[1], u[0]])
    big = 200.0
    def half(n):                                                       # n 쪽 반(경계선 = 가운데를 지나는 n 의 수직선)
        t = np.array([-n[1], n[0]])
        q = Polygon([c - t * big, c + t * big, c + t * big + n * big, c - t * big + n * big])
        return P.stats(inner.intersection(q))
    a, b = half(v), half(-v); dl = abs(float(a.mean() - b.mean())) if a is not None and b is not None else 0.0
    a, b = half(u), half(-u); ds = abs(float(a.mean() - b.mean())) if a is not None and b is not None else 0.0
    return dict(rgb=[float(x) for x in med], sd=sd, d_long=dl, d_short=ds, n=int(len(px)))


def nearest_mat(rgb, allowed):
    best, bd = allowed[0], 1e9
    r = np.asarray(rgb, float)
    for k in allowed:
        t = np.asarray(ROOF_LOOK[k][0], float)
        # 밝기보다 색조(채도 방향)를 더 봄: 사진은 전체가 밝고 흐림
        d = np.sum(((r - r.mean()) - (t - t.mean())) ** 2) * 2.0 + (r.mean() - t.mean()) ** 2 * 0.5
        if d < bd: best, bd = k, d
    return best


def main():
    D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "data")
    R = rd(D, "pads.json"); P = Photo()
    out = []; rng_counts = {}
    houses = [h for h in R["houses"] if h["id"] not in story_bld.SITE_OF]
    for h in houses:
        g = Polygon(h["poly"]).buffer(0)
        if g.geom_type != "Polygon": g = max(g.geoms, key=lambda q: q.area)
        if g.area < 3: continue
        g = g.simplify(0.15, preserve_topology=True)
        hid = h["id"]; hsh = int(hashlib.md5(hid.split(".")[0].encode()).hexdigest()[:8], 16)
        ang = main_axis(g); pieces, left, cov = decompose(g, ang)
        rc = str(h.get("ft")) == "3102"
        # 층수
        A = g.area
        floors = 3 if rc and A > 60 else (2 if rc else (2 if A > 38 else 1))
        if not rc and A > 70 and hsh % 6 == 0: floors = 3
        if not rc and 22 < A <= 38 and hsh % 4 == 0: floors = 2
        d = h.get("door")
        if d and d.get("kind") == "위층 현관": floors = max(floors, int(math.ceil((d["z"] + 2.4 - (h["z"] + BASE)) / FLOOR)))
        # 조각마다
        P_ = []
        biggest = max(pieces, key=lambda q: q.area) if pieces else g
        for i, pc in enumerate(pieces):
            mrr = np.asarray(pc.minimum_rotated_rectangle.exterior.coords)[:4]
            e0, e1 = mrr[1] - mrr[0], mrr[2] - mrr[1]
            if np.linalg.norm(e0) < np.linalg.norm(e1): e0, e1 = e1, e0
            u = e0 / max(np.linalg.norm(e0), 1e-9); Lw, Ww = float(np.linalg.norm(e0)), float(np.linalg.norm(e1))
            f = classify(P, pc, u, h.get("ft"))
            annex = (pc is not biggest and Ww < 4.2 and pc.area < 0.35 * A and pc.buffer(0.3).intersects(biggest))
            P_.append(dict(poly=[[round(x, 3), round(y, 3)] for x, y in pc.exterior.coords[:-1]], u=[round(float(u[0]), 4), round(float(u[1]), 4)],
                           L=round(Lw, 2), W=round(Ww, 2), annex=bool(annex), photo=f))
        # 집 전체 모양: 평지붕이냐
        fs = [p["photo"] for p in P_ if p["photo"]]
        rgb = np.mean([q["rgb"] for q in fs], axis=0) if fs else np.array([110, 110, 110.0])
        sat = float(np.max(rgb) - np.min(rgb)); lum = float(rgb.mean()); sd = float(np.mean([q["sd"] for q in fs])) if fs else 20.0
        dl = float(np.mean([q["d_long"] for q in fs])) if fs else 0.0; ds = float(np.mean([q["d_short"] for q in fs])) if fs else 0.0
        r_, g_, b_ = (float(x) for x in rgb)
        flat_photo = lum > 125 and sat < 15                                    # 밝고 무채색 = 콘크리트 옥상(방수층)
        flat = rc or (flat_photo and A > 30)
        # 모양: 0.5 m/화소 사진으론 용마루·寄棟 끝 삼각이 안정되게 안 읽힘(두 쪽 밝기 차가 이웃 그림자에 묻힘 — 2026-12-12 대조해 봄)
        #  → 윤곽 비율로 확률: 정사각에 가까운 큰 단독 = 寄棟 많음, 길쭉한 집·長屋 = 切妻 많음, 아주 작은 칸 = 片流れ
        sq = max(p["W"] / max(p["L"], 1e-6) for p in P_) if P_ else 0.5
        k2 = (hsh >> 3) % 100
        if flat: shape = "flat"
        elif A < 18: shape = "shed"
        else:
            p_hip = 60 if (sq > 0.75 and A > 45) else (12 if sq < 0.5 else 35)
            if len(P_) >= 3: p_hip = 25                                          # 날개 많은 집은 切妻 날개가 만나는 꼴이 흔함
            shape = "hip" if k2 < p_hip else "gable"
        ridge_short = False
        # 재질: 사진 0.5 m/화소라 기와·슬레이트 결은 안 보임 → 색조로 갈래, 같은 갈래 안은 해시(동네 비율: 옛 비탈 동네 = 기와가 많음)
        k = (hsh >> 11) % 100
        if flat: mat = "H_roof_flat"; why = "평지붕"
        elif A < 18: mat = ["H_roof_tin", "H_roof_metal_brown", "H_roof_tin", "H_roof_metal_blue", "H_roof_metal_green"][k % 5]; why = "작은 칸 = 함석"
        elif g_ > r_ + 4 and g_ > b_ + 8: mat = "H_roof_kawara_a" if k < 60 else ("H_roof_kawara_b" if k < 80 else "H_roof_slate_a"); why = "나무 그늘(색 못 읽음)"
        elif b_ > r_ + 5: mat = "H_roof_metal_blue"; why = "푸른색"
        elif r_ - g_ > 12 and r_ - b_ > 18: mat = "H_roof_kawara_red" if k < 70 else "H_roof_metal_brown"; why = "붉은 갈색"
        elif r_ - b_ > 14: mat = ["H_roof_metal_brown", "H_roof_slate_b", "H_roof_tin"][k % 3] if lum > 70 else "H_roof_slate_b"; why = "갈색"
        elif lum < 70: mat = "H_roof_kawara_a" if k < 72 else "H_roof_slate_a"; why = "짙은 회색"
        elif lum < 100: mat = "H_roof_kawara_a" if k < 45 else ("H_roof_kawara_b" if k < 85 else "H_roof_slate_a"); why = "회색"
        else: mat = "H_roof_kawara_b" if k < 55 else ("H_roof_tin" if k < 80 else "H_roof_metal_green"); why = "밝은 회색"
        rng_counts[mat] = rng_counts.get(mat, 0) + 1
        for p in P_:
            p["shape"] = ("shed" if p["annex"] and not flat else shape)
            p["ridge_short"] = bool(ridge_short and not p["annex"])
            p["floors"] = 1 if p["annex"] and not flat else floors
        out.append(dict(why=why, id=hid, ft=h.get("ft"), area=round(A, 1), axis=round(ang, 1), cover=round(cov, 3), floors=floors, shape=shape, roof_mat=mat,
                        photo_rgb=[round(float(x)) for x in rgb], photo_sd=round(sd, 1), d_long=round(dl, 1), d_short=round(ds, 1),
                        pieces=P_, left=round(float(left.area), 2)))
    # 이웃과 같은 조합 피하기: 붙은 집(3 m 안)끼리 (모양, 재질) 같고 사진 근거가 약하면 재질을 가까운 다른 것으로
    idx = {o["id"]: o for o in out}
    polys = {o["id"]: unary_union([Polygon(p["poly"]) for p in o["pieces"]]) for o in out if o["pieces"]}
    ids = list(polys)
    for i, a in enumerate(ids):
        oa = idx[a]
        if oa["shape"] == "flat": continue
        same = 0
        for b in ids[:i]:
            ob = idx[b]
            if ob["roof_mat"] == oa["roof_mat"] and ob["shape"] == oa["shape"] and polys[a].distance(polys[b]) < 3.0: same += 1
        if same >= 2 and oa["shape"] in ("hip", "gable") and not oa.get("ridge_short"):
            oa["shape"] = "gable" if oa["shape"] == "hip" else "hip"
            for p in oa["pieces"]:
                if not p["annex"]: p["shape"] = oa["shape"]
            oa["swapped"] = True; continue
        if same >= 2:
            r = np.asarray(oa["photo_rgb"], float)
            alts = sorted([k for k in PITCHED_MATS if k != oa["roof_mat"]],
                          key=lambda k: float(np.sum((r - np.asarray(ROOF_LOOK[k][0])) ** 2)))
            oa["roof_mat"] = alts[0]; oa["swapped"] = True
    json.dump(dict(note="집 겉모습 표(house_look.py): 조각·모양·재질·층수. 사진 = photo_B(국토지리원 seamlessphoto)", roof_look={k: v[1] for k, v in ROOF_LOOK.items()},
                   houses=out), open(os.path.join(D, "house_look.json"), "w"), ensure_ascii=False)
    from collections import Counter
    print("[house_look] 집", len(out), "모양", Counter(o["shape"] for o in out), "재질", Counter(o["roof_mat"] for o in out))
    print("[house_look] 층", Counter(o["floors"] for o in out), "조각 수", Counter(len(o["pieces"]) for o in out),
          "덮임<0.9", sum(o["cover"] < 0.9 for o in out))


if __name__ == "__main__":
    main()
