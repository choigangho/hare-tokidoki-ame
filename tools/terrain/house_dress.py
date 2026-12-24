"""v11 일반 집 겉 부품: facade.py 의 부품(창 새시·미닫이, 현관 引き戸/여닫이 + 차양, 화분·우산꽂이, 실외기, 프로판 통)을
실제 집 윤곽(ㄱ자·비스듬한 변 포함)의 바깥 벽마다 붙임. house_roofs.py 가 집마다 부름.
규칙
  - 벽 토막 = 윤곽 변(0.15 m 단순화). 바깥 0.8 m 안에 다른 집이 있으면 맞벽(창·부품 없음).
  - 창: 층마다(1층 바닥 + 2.8 m), 벽 높이 안(처마 밑 0.35 m), 바깥 땅보다 창턱이 0.3 m 넘게 높을 때만(비탈에 묻힌 벽엔 없음).
    큰 창(引き違い 1.65 m)·작은 창(0.75 m, 반쯤 젖빛)·옛 집은 덧문 집·霧除け 차양, 1층 작은 창은 쇠살.
  - 걷는 길 통로(길 면 + 0.3 ~ + 1.95 m) 안으로 튀어나오는 부품(차양·덧문·쇠살·실외기·화분·프로판·발코니)은 안 둠(창은 벽 면 + 6.5 cm 라 둠).
  - 층 띠(水切り), 현관은 pads 의 문 자리, 실외기·프로판은 길 아닌 쪽 벽 밑(땅이 1층 바닥 근처일 때), 발코니는 새 집 2층 긴 벽.
"""
import sys, os, math, random
import storefront
import numpy as np
from shapely.geometry import Polygon, Point, LineString

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "mesh"))
from glb import Mesh
import facade as MH

FLOOR = 2.8
F0 = MH.Frame((0.0, 0.0), (1.0, 0.0), (0.0, 1.0))


class Ctx:
    """마을 공통: 걷는 자리 조각(바닥 모양, 높이 함수) — walk_check.py 와 같은 묶음(골목·찻길·건널목·사잇길·문 계단·층계참·다리),
    땅 gz(x, y), 다른 집 윤곽."""
    def __init__(s, f_walk, gz, house_polys, zones):
        s.f_walk, s.gz, s.hp = f_walk, gz, house_polys
        from shapely.strtree import STRtree
        s.ids = list(house_polys); s.tree = STRtree([house_polys[i] for i in s.ids])
        s.zones = [(g.buffer(-0.08), zf) for g, zf in zones if not g.is_empty]                  # walk_check 는 가장자리 0.1 m 를 뺌 → 0.08 로 조금 넉넉히
        s.zones = [(g, zf) for g, zf in s.zones if not g.is_empty]
        s.ztree = STRtree([g for g, _ in s.zones])

    def blocked(s, poly, z0, z1):
        """poly(바닥 모양) × [z0, z1] 가 걷는 통로(면 + 0.3 ~ + 1.95)와 겹치나."""
        for k in s.ztree.query(poly):
            g, zf = s.zones[int(k)]
            I = poly.intersection(g)
            if I.is_empty or I.area < 1e-5: continue
            pts = [I.representative_point().coords[0]]
            for q in getattr(I, "geoms", [I]):
                if hasattr(q, "exterior"): pts += list(q.exterior.coords)[:-1]
            for (x, y) in pts:
                z = zf(x, y)
                if z is None: continue
                if z0 < z + 2.0 and z1 > z + 0.15: return True                     # 여유 15 cm(길 면 높이 읽기 차)
        return False

    def lane_z(s, poly):
        """poly 와 겹치는 걷는 자리 높이들(없으면 빈 목록)."""
        out = []
        for k in s.ztree.query(poly.buffer(0.15)):
            g, zf = s.zones[int(k)]
            I = poly.buffer(0.15).intersection(g)
            if I.is_empty: continue
            p = I.representative_point(); z = zf(p.x, p.y)
            if z is not None: out.append(float(z))
        return out

    def other_near(s, hid, poly, d=0.0):
        for k in s.tree.query(poly.buffer(d)):
            j = s.ids[int(k)]
            if j != hid and s.hp[j].intersects(poly.buffer(d)): return True
        return False


class LaneWall(MH.Wall):
    """걷는 자리에 붙은 벽: 통로 높이(면 + 0.3 ~ + 1.95)에 걸치는 부품은 벽에서 6 cm 까지만 내밈(그보다 깊은 판은 자르거나 뺌)."""
    clamp = None                     # (zlo, zhi) 통로 높이
    def panel(s, m, mat, w0, w1, z0, z1, o0, o1, back=False):
        if mat == "H_copper": mat = "H_gutter"                             # 실외기·給湯器 배관은 맨 구리관 말고 아이보리 배관 덮개(配管カバー) — 주황 줄처럼 튀었음
        if s.clamp is not None and z1 > s.clamp[0] and z0 < s.clamp[1] and o1 > 0.06:
            if o0 >= 0.25: return                                          # 깊이 내미는 것(차양·실외기 등)은 통로 높이에서 뺌
            f = lambda o: 0.06 * o / (o + 0.04) if o > 0 else o    # 얕은 겹(창틀·유리·새시)은 순서를 지킨 채 6 cm 안으로 눌러 담음 — 같은 면으로 잘라 붙이면 유리가 검게 깜빡였음
            o0, o1 = f(o0), f(o1)
        if o1 - o0 <= 0.12 and not back and mat in ("H_frame", "H_sill", "H_trim", "H_sash", "H_grille", "H_meter", "H_plate"):   # 창틀·창턱 = 앞면 + 윗면
            MH.quad_out(m, mat, s.at(w0, z0, o1), s.at(w1, z0, o1), s.at(w1, z1, o1), s.at(w0, z1, o1), s.out())
            MH.quad_out(m, mat, s.at(w0, z1, o0), s.at(w1, z1, o0), s.at(w1, z1, o1), s.at(w0, z1, o1), np.array([0, 0, 1.0])); return
        if o1 - o0 <= 0.05 and not back:                                  # 얇은 판(유리·틀·살)은 앞면만(옆·위아래 5 cm 는 안 보임 → 삼각형 1/5)
            MH.quad_out(m, mat, s.at(w0, z0, o1), s.at(w1, z0, o1), s.at(w1, z1, o1), s.at(w0, z1, o1), s.out()); return
        return MH.Wall.panel(s, m, mat, w0, w1, z0, z1, o0, o1, back)


def ring_ccw(g):
    r = np.asarray(g.exterior.coords)
    return r if Polygon(r).exterior.is_ccw else r[::-1]


def fit_entry_window(wall, mesh, detail, slot, center, wc, zs, width, height, stats):
    """문틀과 계량기 앞을 비운다. 덧문·화분까지 닿으면 같은 칸 안에 얕은 창을 다시 짠다."""
    vertices = np.asarray([p for points, _ in detail.parts.values() for p in points])
    u = (vertices[:, :2] - wall["a"]) @ wall["t"]
    if u.max() <= center - 1.3 or u.min() >= center + 1.3:
        for name, (points, indices) in detail.parts.items():
            mesh.grid(name, points, np.asarray(indices).reshape(-1, 3))
        return True
    left, right = slot
    if wc > center:
        left = max(left, center + 1.3)
    else:
        right = min(right, center - 1.3)
    # 양쪽 여유에 창턱 돌출 9 cm를 포함한다. 좁을 때는 한 짝짜리로 바꾼다.
    for size in (width, .75):
        margin = size / 2 + .18
        if right - left >= 2 * margin:
            x = min(max(wc, left + margin), right - margin)
            # 다른 벽과 지붕 소품의 난수 순서에는 영향을 주지 않는다.
            wall["W"].window(mesh, x, zs, size, height, random.Random(0))
            stats["entry_shift"] = stats.get("entry_shift", 0) + 1
            return True
    stats["entry_skip"] = stats.get("entry_skip", 0) + 1
    return False


def school_gable(mesh, wall, center, floor):
    """N148 주차장 쪽 네 짝 창과 삼각 벽의 세로 통풍구."""
    def panel(mat, left, right, low, high, depth):
        wall.panel(mesh, mat, center+left, center+right, floor+low, floor+high, 0., depth)

    panel("H_glass", -1.44, 1.44, .87, 2.05, .035)
    for x in (-1.44, -.72, 0., .72, 1.44):
        panel("H_gutter", x-.028, x+.028, .84, 2.08, .075)
    for h in (.84, 2.02):
        panel("H_gutter", -1.48, 1.48, h, h+.06, .08)
    panel("H_sill", -1.53, 1.53, .79, .84, .13)
    for x in (-1.73, 1.73):
        panel("H_frame", x-.045, x+.045, 2.18, 2.38, .32)
    panel("H_frame", -1.99, 1.99, 2.36, 2.46, .43)
    panel("H_roof_kawara_blue", -2., 2., 2.46, 2.54, .46)
    panel("H_frame", -.16, .16, 3.65, 4.55, .035)
    for i in range(8):
        low = 3.68 + .11*i
        panel("H_grille", -.16, .16, low, low+.026, .068)


def dress(M, ctx, hid, g, zf, z, nfl_of, top_of, door, old, flat, rng, stats, *, dye_lane=False):
    """g = 집 윤곽, zf = 1층 바닥, top_of(p) = 그 자리 벽 윗단(처마), door = pads 문."""
    r = ring_ccw(g.simplify(0.15, preserve_topology=True))
    walls = []
    for a, b in zip(r[:-1], r[1:]):
        L = float(np.linalg.norm(b - a))
        if L < 1.2: continue
        t = (b - a) / L; n = np.array([t[1], -t[0]])                    # 반시계 둘레 → 바깥 = 오른쪽
        # 윗길의 옛 녹청 간판이 기와를 뚫지 않도록 Dye.gd가 맡은 긴 벽만 제외한다.
        if dye_lane and L > 11 and n[0] < -0.5 and n[1] > 0.5:
            continue
        W = LaneWall(F0, a, t, L, n)
        mids = [a + t * L * f for f in (0.2, 0.5, 0.8)]
        top = min(top_of(p) for p in mids)
        strip = Polygon([a + t * 0.3, b - t * 0.3, b - t * 0.3 + n * 0.35, a + t * 0.3 + n * 0.35])   # 맞벽 = 35 cm 안에 다른 집(모서리 30 cm 빼고)
        party = ctx.other_near(hid, strip, 0.0)
        outs = [m_ + n * 0.7 for m_ in mids]
        gw = [ctx.f_walk(float(p[0]), float(p[1])) for p in outs]
        lane = any(v is not None for v in gw)
        gout = max([v for v in gw if v is not None] + [float(ctx.gz(p[0], p[1])) for p in outs])
        lz = ctx.lane_z(Polygon([a, b, b + n * 0.3, a + n * 0.3]))
        if lz: W.clamp = (min(lz) - 0.5, max(lz) + 2.0); lane = True
        if lane: party = False                                              # 골목에 면한 벽은 맞벽이어도 비우지 않음(골목에서 보임)
        walls.append(dict(a=a, b=b, t=t, n=n, L=L, W=W, top=top, party=party, lane=lane, gout=gout))
    # 현관 벽
    dw, dwc, dz = None, None, None
    if door:
        p = np.asarray(door["at"], float); dz = float(door.get("z", z))
        best = 1e9
        for w in walls:
            s_ = float(np.clip((p - w["a"]) @ w["t"], 0.7, w["L"] - 0.7)); q = w["a"] + w["t"] * s_
            d = float(np.linalg.norm(q - p))
            if d < best: best, dw, dwc = d, w, s_
        if best > 1.5: dw = None
    # 가게 앞면: 찻길에서 2 m 안에 길이 절반 넘게 닿는 가장 긴 벽(3 m 넘음, 맞벽 아님) — 집 셋 중 둘쯤
    shop = None
    road = getattr(ctx, "road", None)
    if road is not None and not road.is_empty and rng.random() < 0.9 and not (door or {}).get("residential"):
        best = 0.0
        for w in walls:
            if w["party"] or w["L"] < 3.0: continue
            strip_ = Polygon([w["a"], w["b"], w["b"] + w["n"] * 3.5, w["a"] + w["n"] * 3.5])
            f_ = strip_.intersection(road).area / max(strip_.area, 1e-6)
            if f_ > 0.2 and w["L"] * f_ > best: best, shop = w["L"] * f_, w
        if shop is None and rng.random() < 0.5:                            # 골목 가게(路地 구멍가게·찻집): 찻길 없으면 걷는 길이 3 m 안에 보이는 가장 긴 벽
            cl = [w for w in walls if not w["party"] and w["L"] >= 3.0 and ctx.lane_z(Polygon([w["a"], w["b"], w["b"] + w["n"] * 3.0, w["a"] + w["n"] * 3.0]))]
            if cl: shop = max(cl, key=lambda w: w["L"])
        if shop is not None and shop["top"] < zf + 2.7: shop = None                 # 차양 높이가 안 나오는 낮은 벽은 뺌(단층도 가게 됨)
    shop_floor = (door or {}).get("shop_floor", zf)  # 비탈 위 길에서 바로 들어가는 층
    if shop is not None:
        shop["shop"] = storefront.pick(rng, old)
        if dw is shop: dw = None                                            # 가게 앞면이 곧 입구
        if hasattr(ctx, "shops"): ctx.shops.append(dict(id=hid, kind=shop["shop"], a=[float(v) for v in shop["a"][:2]], b=[float(v) for v in shop["b"][:2]], z=float(shop_floor)))   # finish11 이 가게 앞에 화분·소품을 안 두게
        stats["shop_" + shop["shop"]] = stats.get("shop_" + shop["shop"], 0) + 1
    # 모서리에서 물린 실제 문 중심을 위층 창 배치에도 사용한다.
    if dw is not None:
        old_d = old and dw["L"] > 2.3
        half = (0.81 if old_d else 0.51) + 0.55
        door_center = float(np.clip(dwc, half, dw["L"] - half)) if dw["L"] > 2 * half else dw["L"] / 2
    # 발코니: 새 집 2층 이상, 맞벽 아닌 가장 긴 벽(현관 벽 피함)
    if not old and not flat and rng.random() < 0.55:
        cb = sorted([w for w in walls if not w["party"] and not w.get("shop") and w is not dw and w["L"] > 3.0 and w["top"] > zf + FLOOR + 2.2], key=lambda w: -w["L"])
        if cb:
            w = cb[0]; W = w["W"]; bw = min(3.6, w["L"] - 0.8); wc = w["L"] / 2; zb = zf + FLOOR
            fp = Polygon([W.at(wc - bw / 2, 0, 0)[:2], W.at(wc + bw / 2, 0, 0)[:2], W.at(wc + bw / 2, 0, 1.0)[:2], W.at(wc - bw / 2, 0, 1.0)[:2]])
            if not ctx.blocked(fp, zb - 0.3, zb + 1.2) and not ctx.other_near(hid, fp, 0.3):
                W.panel(M, "H_found", wc - bw / 2, wc + bw / 2, zb - 0.15, zb, 0.0, 0.9, back=False)       # 바닥 판
                fr = rng.random() < 0.6
                W.panel(M, "H_glass_frost" if fr else "H_rail", wc - bw / 2, wc + bw / 2, zb + 0.15, zb + 1.0, 0.85, 0.88)
                W.panel(M, "H_rail", wc - bw / 2, wc + bw / 2, zb + 1.0, zb + 1.05, 0.83, 0.9)
                for e in (wc - bw / 2, wc + bw / 2 - 0.03):
                    W.panel(M, "H_rail", e, e + 0.03, zb, zb + 1.05, 0.0, 0.9)
                    W.panel(M, "H_glass_frost" if fr else "H_rail", e, e + 0.02, zb + 0.15, zb + 1.0, 0.0, 0.85)
                if not fr:
                    for x in np.arange(wc - bw / 2 + 0.12, wc + bw / 2 - 0.1, 0.12):
                        W.panel(M, "H_rail_bar", x - 0.01, x + 0.01, zb + 0.05, zb + 1.0, 0.84, 0.86)
                W.window(M, wc, zb + 0.05, min(1.8, bw - 0.4), 1.9, rng)                                    # 掃き出し窓
                # 빨래 장대
                W.panel(M, "H_pole", wc - bw / 2 + 0.1, wc + bw / 2 - 0.1, zb + 1.7, zb + 1.73, 0.55, 0.58)
                stats["balcony"] += 1; w["balc"] = (wc, bw)
    # 부품
    for w in walls:
        W, L, top = w["W"], w["L"], w["top"]
        # 층 띠
        for k in range(1, 4):
            zl = zf + k * FLOOR
            # N060 윗문은 아래층보다 좁아 아래층 폭의 띠를 두르면 모서리 밖으로 튀어나온다.
            if hid == "B1967" and zl > 39.:
                continue
            if zl < top - 0.4 and not flat:
                # 비탈 위 현관의 젖빛 유리와 문짝을 가로지르지 않도록 층 띠를 끊는다.
                spans = [(0., L)]
                if w is dw and dz-.03 < zl < dz+2.11:
                    spans = [(0., door_center-.92), (door_center+.92, L)]
                for left, right in spans:
                    if right-left > .02:
                        W.panel(M, "H_trim", left, right, zl - 0.03, zl + 0.03, 0.0, 0.035)
        if w["party"]: continue
        if not flat: W.panel(M, "H_trim", 0.0, L, zf - 0.03, zf + 0.01, 0.0, 0.035)   # 土台水切り(기초와 벽 사이 쇠 띠)
        if hid == "B2375" and np.linalg.norm((w["a"]+w["b"])/2 - [176.24, 139.73]) < .25:
            school_gable(M, W, L/2, zf)
            stats["win"] += 1
            w["school_gable"] = True
            continue
        # N295 빵집 앞면은 게임의 BreadFront.gd가 통째로 짓는다. 차양·셔터·디딤단을 겹쳐 두지 않는다.
        # N098 왼쪽 두 집은 SchoolTerrace.gd가 긴 돌 옹벽과 그 위의 벽으로 덮는다.
        if w.get("shop") and hid in ("B2558", "B1996", "B1997"):
            continue
        if w.get("shop"):
            storefront.build(w["shop"], W, M, L, shop_floor, top, rng)
            # 가게 앞 디딤단(踏み段): 가게 바닥이 앞 길보다 높으면 문·셔터가 허공에 뜸(사용자 핀 "문 2개는 너무 높음") → 앞면 따라 콘크리트 단
            fr_ = Polygon([W.at(0.2, 0, 0)[:2], W.at(L - 0.2, 0, 0)[:2], W.at(L - 0.2, 0, 1.0)[:2], W.at(0.2, 0, 1.0)[:2]])
            zg_ = ctx.lane_z(fr_)
            if zg_ and not (door or {}).get("separate_steps"):
                g0 = min(zg_); dz_ = shop_floor - g0
                if 0.1 < dz_ < 1.3:
                    n_ = max(1, int(round(dz_ / 0.19)))
                    for k in range(n_):
                        W.panel(M, "H_found", 0.05, L - 0.05, g0 - 0.25, shop_floor - k * dz_ / n_, 0.0, 0.3 * (k + 1))
                    stats["shop_step"] = stats.get("shop_step", 0) + 1
            continue
        for k in range(4):
            z0 = zf + k * FLOOR
            if z0 + 1.0 > top - 0.35: break
            n_win = int((L - 0.9) // 2.6)
            if n_win < 1 and L >= 1.4: n_win = 1
            if n_win < 1: continue
            for i in range(n_win):
                wc = (i + 0.5) * L / n_win
                if k == 0 and dw is w and abs(wc - dwc) < 1.4: continue
                if k == 1 and w.get("balc") and abs(wc - w["balc"][0]) < w["balc"][1] / 2 + 1.0: continue
                big = rng.random() < (0.62 if L > 3.0 else 0.3)
                ww, hh, sill = (1.65, 1.1, 0.85) if big else (0.75, 0.6, 1.25)
                if ww > L - 0.5: ww, hh, sill = 0.75, 0.6, 1.25
                if wc - ww / 2 < 0.3 or wc + ww / 2 > L - 0.3: continue
                zs = z0 + sill
                if zs + hh > top - 0.3 or zs < w["gout"] + 0.3: continue
                out_poly = Polygon([W.at(wc - ww / 2 - 0.4, 0, 0)[:2], W.at(wc + ww / 2 + 0.4, 0, 0)[:2], W.at(wc + ww / 2 + 0.4, 0, 0.4)[:2], W.at(wc - ww / 2 - 0.4, 0, 0.4)[:2]])
                free = not ctx.blocked(out_poly, zs - 0.1, zs + hh + 0.3)
                # 생략한 창도 같은 난수 순서로 계산해 다른 벽의 가게와 생활 소품을 보존한다.
                overlap = k > 0 and dw is w and zs < dz + 2.35 and zs + hh > dz - .15 and abs(wc-door_center) < ww/2 + 1.05
                entry = k == 0 and dw is w and zs < dz + 2.35 and zs + hh > dz - .15
                target = Mesh() if overlap or entry else M
                W.window(target, wc, zs, ww, hh, rng, shutter=free and big and rng.random() < (0.6 if old else 0.4), hood=free and rng.random() < (0.45 if old else 0.2),
                         grille=free and k == 0 and not big and rng.random() < 0.75)
                stats["win"] += int(not overlap)
                if free and k >= 1 and big and rng.random() < 0.35:              # 2층 큰 창 밑 물건 말리는 팔(物干し金物) + 장대
                    for e in (wc - ww / 2 - 0.1, wc + ww / 2 + 0.1):
                        W.panel(target, "H_frame", e - 0.015, e + 0.015, zs - 0.12, zs - 0.08, 0.0, 0.55)
                        W.panel(target, "H_frame", e - 0.015, e + 0.015, zs - 0.12, zs + 0.25, 0.53, 0.56)
                    W.panel(target, "H_pole", wc - ww / 2 - 0.3, wc + ww / 2 + 0.3, zs + 0.2, zs + 0.23, 0.5, 0.53); stats["hoshi"] = stats.get("hoshi", 0) + int(not overlap)
                if free and k == 0 and big and not w["lane"] and rng.random() < 0.2:   # 1층 창 밑 화분 받침(花台) + 화분 셋
                    W.panel(target, "H_frame", wc - ww / 2, wc + ww / 2, zs - 0.3, zs - 0.27, 0.0, 0.3)
                    for j in range(3):
                        u_ = wc - ww / 2 + ww * (j + 0.5) / 3
                        W.panel(target, "H_pot", u_ - 0.09, u_ + 0.09, zs - 0.27, zs - 0.1, 0.06, 0.24)
                        W.panel(target, "H_plant", u_ - 0.12, u_ + 0.12, zs - 0.1, zs + 0.05, 0.04, 0.27)
                if entry:
                    slot = (i * L / n_win, (i + 1) * L / n_win)
                    if not fit_entry_window(w, M, target, slot, door_center, wc, zs, ww, hh, stats):
                        stats["win"] -= 1
    # 옆벽 살림 흔적(골목에서 보이는 벽): 환기 후드·가스관+계량기·전선관·給湯器·골목 화분 줄
    for w in walls:
        if w["party"] or w["L"] < 1.6 or w.get("shop") or w.get("school_gable"): continue
        W, L, top = w["W"], w["L"], w["top"]
        busy = [(dwc - 1.3, dwc + 1.3)] if (w is dw and dwc is not None) else []
        if w.get("balc"): busy.append((w["balc"][0] - w["balc"][1] / 2 - 0.3, w["balc"][0] + w["balc"][1] / 2 + 0.3))
        def free_u(u, half):
            return 0.25 + half < u < L - 0.25 - half and all(not (a_ - half < u < b_ + half) for a_, b_ in busy)
        g0 = w["gout"]
        if rng.random() < 0.65 and top > zf + 2.6:                         # 환기 후드(換気フード): 부엌·욕실, 2.1~2.4 m
            u = L * rng.uniform(0.2, 0.8); zh = zf + rng.uniform(2.1, 2.4)
            if free_u(u, 0.2):
                W.panel(M, "H_frame", u - 0.13, u + 0.13, zh, zh + 0.22, 0.0, 0.14)
                W.panel(M, "H_fan", u - 0.1, u + 0.1, zh - 0.02, zh, 0.02, 0.12)
                busy.append((u - 0.2, u + 0.2)); stats["vent"] = stats.get("vent", 0) + 1
        if rng.random() < 0.5 and top > zf + 1.6:                          # 가스관 + 계량기(땅에서 올라옴)
            u = L * rng.uniform(0.1, 0.9)
            zm = max(g0, zf) + 1.1
            # 학교 위 B1970과 제본소 B2232는 뒷비탈이 처마보다 높다. 관까지 벽에 붙는 곳만 설치한다.
            if free_u(u, 0.25) and (hid not in ("B1970", "B2232") or zm + .8 <= top):
                W.panel(M, "H_gutter", u - 0.015, u + 0.015, g0 - 0.05, zm, 0.02, 0.05)
                W.panel(M, "H_meter", u - 0.12, u + 0.12, zm, zm + 0.28, 0.0, 0.1)
                W.panel(M, "H_frame", u - 0.12, u + 0.12, zm + 0.28, zm + 0.31, 0.0, 0.12)
                W.panel(M, "H_gutter", u + 0.05, u + 0.075, zm + 0.31, zm + 0.8, 0.02, 0.045)
                busy.append((u - 0.25, u + 0.25)); stats["gas"] = stats.get("gas", 0) + 1
        if rng.random() < 0.45:                                            # 전선관(처마 → 2 m): 벽 끝 가까이
            u = rng.choice([0.35, L - 0.35])
            if free_u(u, 0.05):
                W.panel(M, "H_gutter", u - 0.015, u + 0.015, zf + 2.0, top - 0.2, 0.0, 0.03)
        if not w["lane"] and rng.random() < 0.5 and zf - 1.0 < g0 < zf + 0.3:      # 給湯器(골목 아닌 쪽)
            u = L * rng.uniform(0.25, 0.75)
            if free_u(u, 0.35):
                W.panel(M, "H_ac", u - 0.24, u + 0.24, g0 + 0.7, g0 + 1.35, 0.02, 0.25)
                W.panel(M, "H_grille", u - 0.08, u + 0.08, g0 + 1.15, g0 + 1.25, 0.25, 0.27)
                W.panel(M, "H_copper", u - 0.12, u - 0.09, g0, g0 + 0.7, 0.04, 0.07)
                W.panel(M, "H_copper", u + 0.09, u + 0.12, g0, g0 + 0.7, 0.04, 0.07)
                busy.append((u - 0.35, u + 0.35)); stats["heater"] = stats.get("heater", 0) + 1
        if w["lane"] and rng.random() < 0.4:                               # 골목 화분 줄(路地園芸): 벽 밑, 25 cm 안
            u0 = L * rng.uniform(0.15, 0.5)
            pg = W.at(u0, 0, 0.3)[:2]; gz_ = ctx.f_walk(float(pg[0]), float(pg[1]))
            if gz_ is not None and abs(gz_ - g0) < 0.4:
                u = u0
                for k in range(rng.randint(3, 6)):
                    r = rng.uniform(0.08, 0.12)
                    if not free_u(u, r): break
                    pgk = W.at(u, 0, r + 0.03)[:2]; zk = ctx.f_walk(float(pgk[0]), float(pgk[1]))
                    if zk is None or abs(zk - gz_) > 0.12: break
                    hh = rng.uniform(0.14, 0.26); o = r + 0.03
                    sq = rng.random() < 0.3; nn = 4 if sq else 8
                    for j in range(nn):
                        a0 = 2 * math.pi * j / nn + (math.pi / 4 if sq else 0); a1 = a0 + 2 * math.pi / nn
                        pp = lambda a, rr, zz: W.at(u + math.cos(a) * rr, zz, o + math.sin(a) * rr)
                        cm = (math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2))
                        MH.quad_out(M, "H_meter" if sq else "H_pot", pp(a0, r * 0.8, zk), pp(a1, r * 0.8, zk), pp(a1, r, zk + hh), pp(a0, r, zk + hh),
                                    np.array([cm[0] * W.t[0] + cm[1] * W.n[0], cm[0] * W.t[1] + cm[1] * W.n[1], 0.0]))
                        MH.tri_out(M, "H_plant", pp(a0, r * 1.25, zk + hh + 0.02), pp(a1, r * 1.25, zk + hh + 0.02), W.at(u, zk + hh + rng.uniform(0.1, 0.3), o), np.array([0, 0, 1.0]))
                    u += 2 * r + rng.uniform(0.03, 0.12); stats["lanepot"] = stats.get("lanepot", 0) + 1
    # 현관
    if dw is not None:
        W = dw["W"]
        lz = ctx.lane_z(Polygon([W.at(dwc - 1.4, 0, 0)[:2], W.at(dwc + 1.4, 0, 0)[:2], W.at(dwc + 1.4, 0, 1.2)[:2], W.at(dwc - 1.4, 0, 1.2)[:2]]))
        if lz: W.clamp = (min(W.clamp[0] if W.clamp else 1e9, min(lz) - 0.5), max(W.clamp[1] if W.clamp else -1e9, max(lz) + 2.0))
        fp = Polygon([W.at(dwc - 1.2, 0, 0)[:2], W.at(dwc + 1.2, 0, 0)[:2], W.at(dwc + 1.2, 0, 1.0)[:2], W.at(dwc - 1.2, 0, 1.0)[:2]])
        canopy = (dz + 2.4 < dw["top"] - 0.4) and not ctx.blocked(fp, dz + 1.8, dz + 2.5)
        if 1.0 < dw["L"]:
            dwc = door_center
            W.door(M, dwc, dz, w=0.9, h=2.0, canopy=canopy, old=old_d, rng=rng); stats["door"] += 1
            # 문 옆 계량기 상자 + 문패
            side = 1 if dwc + 1.3 < dw["L"] - 0.2 else -1
            W.panel(M, "H_meter", dwc + side * 1.05 - 0.15, dwc + side * 1.05 + 0.15, dz + 1.3, dz + 1.65, 0.0, 0.12)
            W.panel(M, "H_plate", dwc + side * 0.75 - 0.08, dwc + side * 0.75 + 0.08, dz + 1.5, dz + 1.75, 0.0, 0.02)
            pots = Polygon([W.at(dwc - 2.2, 0, 0)[:2], W.at(dwc + 2.2, 0, 0)[:2], W.at(dwc + 2.2, 0, 0.6)[:2], W.at(dwc - 2.2, 0, 0.6)[:2]])
            gd = ctx.f_walk(*W.at(dwc, 0, 0.6)[:2]) or float(ctx.gz(*W.at(dwc, 0, 0.6)[:2]))
            if abs(gd - dz) < 0.3 and not ctx.blocked(pots, gd, gd + 0.9):
                W.stoop(M, dwc, gd, 1.5 if old else 0.9, rng); stats["stoop"] += 1
    # 실외기·프로판: 길 아닌 쪽, 맞벽 아님, 바깥 땅이 1층 바닥 근처
    cand = [w for w in walls if not w["party"] and not w["lane"] and w is not dw and w["L"] > 1.6 and zf - 1.0 < w["gout"] < zf + 0.3]
    rng.shuffle(cand)
    if cand:
        w = cand[0]; W = w["W"]; wc = w["L"] * rng.uniform(0.3, 0.7)
        fp = Polygon([W.at(wc - 0.7, 0, 0)[:2], W.at(wc + 0.7, 0, 0)[:2], W.at(wc + 0.7, 0, 0.5)[:2], W.at(wc - 0.7, 0, 0.5)[:2]])
        if not ctx.blocked(fp, w["gout"], w["gout"] + 0.9):
            W.ac_unit(M, wc, w["gout"], rng, sleeve_z=zf + 2.2); stats["ac"] += 1
    if old and len(cand) > 1 and rng.random() < 0.55:
        w = cand[1]; W = w["W"]; wc = min(max(0.5, w["L"] * 0.15), w["L"] - 0.5)
        fp = Polygon([W.at(wc - 0.5, 0, 0)[:2], W.at(wc + 0.5, 0, 0)[:2], W.at(wc + 0.5, 0, 0.5)[:2], W.at(wc - 0.5, 0, 0.5)[:2]])
        if not ctx.blocked(fp, w["gout"], w["gout"] + 1.5):
            W.lpg(M, wc, w["gout"], rng); stats["lpg"] += 1
