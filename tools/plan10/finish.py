"""길 마감(바닥 재료)·가장자리(난간·가드레일·석축·담·연석) 계획 + 간섭 검사.

world.py 가 길·집·비공식 길을 다 만든 뒤 부름. 결정적.
결과(world_v10.json 의 "finish"):
  materials{}   : 재료 목록(이름·일본어·블록아웃 메모)
  surfaces[]    : 길마다 구간별 바닥 재료 {path, s0, s1, mat, pts}
  transitions[] : 재료가 바뀌는 곳 {path, at, from, to, where: node|mid|mouth}
  node_mix[]    : 한 이음점에서 만나는 재료들(3종 이상이면 경고)
  edges[]       : 길 양옆 처리 구간 {path, side L/R, cls, type, h, pts} — cls: rail / house / mouth / informal_mouth / retain / curb
  conflicts{}   : rail_clash(다른 난간끼리 맞닿음) · rail_blocks_path · rail_stub(1.2 m 미만 토막) · guardrail_short ·
                  stair_no_rail(손잡이 없는 계단) · transition_in_mouth · corridor_overlap(높이 차 없이 나란히 붙은 길)
  joins[]       : 같은 종류 난간이 이어지는 곳(기둥 하나로 합침)
"""
import math
import numpy as np
from matplotlib.path import Path

MAT = {
    "asphalt":        ("아스팔트 + 흰 가장자리선 + 側溝 뚜껑", "アスファルト舗装"),
    "asphalt_patch":  ("누더기 아스팔트(덧씌운 자국·맨홀)", "継ぎ接ぎアスファルト"),
    "asphalt_old":    ("낡은 아스팔트(개울 쪽 갈라짐)", "古いアスファルト"),
    "color_asphalt":  ("상점가 색 포장(붉은 띠)", "カラー舗装"),
    "conc_ring":      ("비탈 콘크리트(미끄럼 방지 동그라미)", "滑り止めリング付きコンクリート"),
    "conc_plain":     ("민 콘크리트(흙손 자국)", "コンクリート金ごて"),
    "conc_stair":     ("콘크리트 계단(코 쇠붙이)", "コンクリート階段・ノンスリップ"),
    "conc_wet":       ("젖은 콘크리트(물때·이끼)", "湿ったコンクリート"),
    "conc_stair_wet": ("젖은 콘크리트 계단", "湿った階段"),
    "ishidan":        ("화강석 돌계단", "御影石の石段"),
    "ishidan_moss":   ("이끼 낀 자연석 돌계단", "苔むした石段"),
    "ishidatami":     ("돌판 포장", "石畳"),
    "interlocking":   ("블록 포장(暗渠 덮개 광장)", "インターロッキング"),
    "station_tile":   ("역 타일(점자 블록)", "駅タイル・点字ブロック"),
    "steel_deck":     ("줄무늬 철판 다리", "縞鋼板"),
    "steel_ladder":   ("철 사다리·발판", "鉄梯子"),
    "roof_sheet":     ("함석·방수 시트 지붕", "トタン・防水シート"),
    "indoor":         ("건물 안 바닥", "屋内"),
    "dirt_trail":     ("흙 밟힌 길", "踏み分け道"),
    "dirt_steps":     ("흙 계단(枕木·말뚝)", "枕木の土段"),
}
RAIL = {  # 종류 → (이름, 높이)
    "guardrail":   ("흰 가드레일(차도 쪽)", 0.8),
    "bridge_rail": ("다리 鋼製高欄", 1.1),
    "tamagaki":    ("돌 玉垣(참도)", 0.9),
    "fall_fence":  ("계단 転落防止柵", 1.1),
    "handrail":    ("계단 鋼管手すり(한쪽)", 0.85),
    "wall_handrail": ("벽 붙임 손잡이", 0.85),
    "kawa_rail":   ("개울 擬木 난간", 1.1),
    "rail_fence":  ("선로 펜스(철망)", 1.8),
    "culvert_rail": ("暗渠 입구 철책", 1.2),
    "pipe_rail":   ("2단 파이프 난간", 0.9),
    "mesh_fence":  ("네트 펜스", 1.2),
}
SKIP_KIND = ("indoor", "through", "tunnel", "ustair", "station")   # station(역 자유통로 X5) = 역 건물 안 계단·통로(interior_geo) → 길바닥 띠·난간 안 그림(예전엔 홀을 비스듬히 지나는 경사 띠가 계단 위에 깔림)
STEP = 1.0

def _resample(pts, step):
    out = [(0.0, tuple(pts[0]))]; s = 0.0
    for a, b in zip(pts, pts[1:]):
        L = math.dist(a[:2], b[:2])
        if L < 1e-6: continue
        n = max(1, int(L / step))
        for k in range(1, n + 1):
            t = k / n; s_ = s + L * t
            out.append((s_, tuple(a[m] + (b[m] - a[m]) * t for m in range(3))))
        s += L
    return out

def run(Wm, Z):
    PATHS = Wm.PATHS
    ground = Wm.ground
    def ground_q(x, y):
        g = ground(x, y); h = 2.4 if math.sin(x / 11.0 + y / 7.0) > 0.55 else 1.5
        return round(g / h) * h
    bpolys = [(b["id"], Path(b["poly"]), b) for b in Wm.BUILD]
    walk = [P for P in PATHS if P["kind"] not in SKIP_KIND and P["src"] != "SCH"]
    # 옆 길 판정용 선분 목록
    segs = []
    for P in walk:
        hw = P["w"] / 2
        for a, b in zip(P["pts"], P["pts"][1:]):
            segs.append((P["id"], a, b, hw, (min(a[0], b[0]) - hw - 2, max(a[0], b[0]) + hw + 2, min(a[1], b[1]) - hw - 2, max(a[1], b[1]) + hw + 2)))
    def near_path(q, z, own, pad=0.2, dzmax=1.2):
        best = None
        for pid, a, b, hw, bb in segs:
            if pid == own or not (bb[0] <= q[0] <= bb[1] and bb[2] <= q[1] <= bb[3]): continue
            vx, vy = b[0] - a[0], b[1] - a[1]; L2 = vx * vx + vy * vy or 1e-9
            t = max(0, min(1, ((q[0] - a[0]) * vx + (q[1] - a[1]) * vy) / L2))
            d = math.hypot(a[0] + vx * t - q[0], a[1] + vy * t - q[1])
            zz = a[2] + (b[2] - a[2]) * t
            if d < hw + pad and abs(zz - z) < dzmax and (best is None or d < best[1]): best = (pid, d)
        return best
    NODES = {**Wm.NODES_ALL}
    for P in PATHS:
        if P["src"] == "INF": NODES[P["a"]] = P["pts"][0]; NODES[P["b"]] = P["pts"][-1]
    NXY = [(k, v[:2]) for k, v in NODES.items()]
    def near_node(q, r=1.6):
        return any(math.dist(q, v) < r for _, v in NXY)
    inf_ends = [(P["id"], P["pts"][0][:2]) for P in PATHS if P["src"] == "INF"] + [(P["id"], P["pts"][-1][:2]) for P in PATHS if P["src"] == "INF" and P.get("purpose") != "hideout"]

    # ---------------- 1. 바닥 재료
    def mat_for(P, g, p):
        i, k, src = P["id"], P["kind"], P["src"]
        if src == "INF": return "dirt_steps" if (P.get("purpose") == "roji" or g > 0.2) else "dirt_trail"
        if k == "roof": return "roof_sheet"
        if k == "shortcut":
            h = P.get("how") or ""
            return "steel_ladder" if "ladder" in h else "roof_sheet" if "roof" in h else "dirt_trail"
        if k == "bridge": return "steel_deck"
        if k == "station": return "station_tile"
        if k in ("sando", "sando_ruin"): return "ishidan"
        if k == "plaza": return "interlocking"
        if k == "shop": return "color_asphalt"
        if k == "road": return "asphalt"
        if k == "stair":
            if i == "TAKE": return "ishidan_moss"
            if i == "URA": return "dirt_steps"
            if i == "GAKKO": return "ishidan" if g > 0.15 else "conc_ring"
            return "conc_stair"
        if src == "CN": return "conc_ring" if g > 0.08 else "conc_plain"
        if g > 0.08: return "conc_ring"
        if i == "LC": return "asphalt_old"
        if i == "L26" and abs(p[0] - Z.TORII[0]) < 9: return "ishidatami"
        if i in ("L6", "L5"): return "conc_plain"
        return "asphalt_patch"
    surfaces, transitions, node_mats = [], [], {}
    conf = dict(rail_clash=[], rail_blocks_path=[], rail_stub=[], guardrail_short=[], stair_no_rail=[], transition_in_mouth=[], corridor_overlap=[])
    for P in walk:
        sm = _resample(P["pts"], STEP)
        if len(sm) < 2: continue
        lab = []
        for k_, (s, p) in enumerate(sm):
            a = sm[max(0, k_ - 1)][1]; b = sm[min(len(sm) - 1, k_ + 1)][1]
            h = math.dist(a[:2], b[:2]) or 1e-6; g = abs(b[2] - a[2]) / h
            lab.append(mat_for(P, g, p))
        # 2.5 m 미만 토막은 앞 재료에 붙임(깜빡이는 마감 방지)
        runs = []
        for k_, m in enumerate(lab):
            if runs and runs[-1][0] == m: runs[-1][2] = k_
            else: runs.append([m, k_, k_])
        merged = []
        for r in runs:
            if merged and (sm[r[2]][0] - sm[r[1]][0] < 2.5): merged[-1][2] = r[2]
            elif merged and merged[-1][0] == r[0]: merged[-1][2] = r[2]
            else: merged.append(r)
        for r in merged:
            surfaces.append(dict(path=P["id"], mat=r[0], s0=round(sm[r[1]][0], 1), s1=round(sm[r[2]][0], 1), pts=[[round(v, 2) for v in sm[k_][1]] for k_ in range(r[1], r[2] + 1, max(1, (r[2] - r[1]) // 8 or 1))] + [[round(v, 2) for v in sm[r[2]][1]]]))
        for r0, r1 in zip(merged, merged[1:]):
            p = sm[r1[1]][1]
            where = "node" if near_node(p[:2]) else ("mouth" if near_path(p[:2], p[2], P["id"]) else "mid")
            t = dict(path=P["id"], at=[round(v, 2) for v in p], frm=r0[0], to=r1[0], where=where)
            transitions.append(t)
            if where == "mouth": conf["transition_in_mouth"].append(t)
        for end in (P["pts"][0], P["pts"][-1]):
            nk = min(NXY, key=lambda kv: math.dist(kv[1], end[:2]))
            if math.dist(nk[1], end[:2]) < 2.0: node_mats.setdefault(nk[0], set()).add(lab[0] if end is P["pts"][0] else lab[-1])
    node_mix = [dict(node=n, mats=sorted(ms), warn=len(ms) >= 3) for n, ms in node_mats.items() if len(ms) >= 2]

    # ---------------- 2. 가장자리(난간 등)
    edges = []; stair_paths = set()
    for P in walk:
        if P["src"] == "INF": continue   # 비공식 길은 난간 없음(위험 표시는 따로)
        k, i = P["kind"], P["id"]
        sm = _resample(P["pts"], STEP)
        if len(sm) < 3: continue
        L_tot = sm[-1][0]; hw = P["w"] / 2
        is_stair = k in ("stair", "sando") or (P["src"] in ("CN", "XP") and k in ("stair", "lane") and abs(P["pts"][-1][2] - P["pts"][0][2]) / max(1, L_tot) > 0.12)
        if is_stair: stair_paths.add(i)
        for side, sname in ((+1, "L"), (-1, "R")):
            cls_list = []
            for k_, (s, p) in enumerate(sm):
                a = sm[max(0, k_ - 1)][1]; b = sm[min(len(sm) - 1, k_ + 1)][1]
                dx, dy = b[0] - a[0], b[1] - a[1]; n = math.hypot(dx, dy) or 1e-6
                nx, ny = -dy / n * side, dx / n * side
                qe = (p[0] + nx * (hw + 0.25), p[1] + ny * (hw + 0.25)); qo = (p[0] + nx * (hw + 1.5), p[1] + ny * (hw + 1.5))
                if s < 0.6 or s > L_tot - 0.6: cls_list.append(("end", None, qe, p)); continue
                np_ = near_path(p[:2], p[2], i, pad=-0.05)
                if np_ is not None: cls_list.append(("landing", np_[0], qe, p)); continue   # 이 점이 다른 길 위(계단참·교차점) → 난간 없음
                np_ = near_path(qe, p[2], i)
                if np_ is not None: cls_list.append(("mouth", np_[0], qe, p)); continue
                if any(math.dist(qe, e) < 1.2 for _, e in inf_ends):
                    cls_list.append(("informal_mouth", next(pid for pid, e in inf_ends if math.dist(qe, e) < 1.2), qe, p)); continue
                hb = next((bid for bid, pth, B in bpolys if pth.contains_point(qo) and B["top"] > p[2] + 1.0 and B["z0"] < p[2] + 2.0), None)
                if hb: cls_list.append(("house", hb, qe, p)); continue
                drop = p[2] - (ground_q(*qo) if k not in ("bridge",) else ground(*qo))
                if k == "bridge": drop = max(drop, 3.0)
                rise = ground(*qo) - p[2]
                if drop >= 0.9:
                    if k == "road" or (i == "K" and abs(qo[1] - Wm.yc(qo[0])) < 4): t = "guardrail"
                    elif k == "bridge": t = "bridge_rail"
                    elif k in ("sando",): t = "tamagaki"
                    elif abs(qo[1] - Wm.RAIL_Y(qo[0])) < 4.5: t = "rail_fence"
                    elif abs(qo[1] - Wm.yc(qo[0])) < 4.0: t = "culvert_rail" if k == "plaza" else "kawa_rail"
                    elif is_stair: t = "fall_fence"
                    else: t = "pipe_rail" if drop < 2.0 else "mesh_fence"
                    cls_list.append(("rail", t, qe, p))
                elif rise >= 0.6: cls_list.append(("retain", "ishigaki" if rise < 3 else "yoheki", qe, p))
                else: cls_list.append(("curb", "kerb", qe, p))
            # 구간으로 묶기
            runs = []
            for c, t, qe, p in cls_list:
                key = (c, t if c in ("rail", "retain") else None)
                if runs and runs[-1]["key"] == key: runs[-1]["pts"].append((qe, p)); runs[-1]["refs"].add(t)
                else: runs.append(dict(key=key, pts=[(qe, p)], refs={t}))
            for r in runs:
                c, t = r["key"]
                if c in ("end", "landing"): continue
                pts = [[round(q[0], 2), round(q[1], 2), round(p[2], 2)] for q, p in r["pts"]]
                L = sum(math.dist(a[:2], b[:2]) for a, b in zip(pts, pts[1:]))
                e = dict(path=i, side=sname, cls=c, type=t if c in ("rail", "retain") else (sorted(x for x in r["refs"] if x)[:3] or None), len=round(L, 1), pts=pts)
                if c == "rail": e["h"] = RAIL[t][1]
                edges.append(e)
        # 계단 손잡이: 양쪽 다 난간이 없으면 한쪽 벽 붙임 손잡이
        if is_stair and not any(e["path"] == i and e["cls"] == "rail" for e in edges):
            side_e = [e for e in edges if e["path"] == i and e["cls"] in ("house", "retain", "curb")]
            if side_e:
                best = max(side_e, key=lambda e: e["len"])
                edges.append(dict(path=i, side=best["side"], cls="rail", type="wall_handrail" if best["cls"] in ("house", "retain") else "handrail",
                                  len=best["len"], pts=best["pts"], h=0.85, note="계단은 한쪽에 손잡이 필수"))
            else:
                pts = [[round(v, 2) for v in p] for _, p in sm if not near_path(p[:2], p[2], i, pad=0.3)]   # 다른 길 위(계단참)는 빼고
                if len(pts) >= 2: edges.append(dict(path=i, side="R", cls="rail", type="handrail", len=round(L_tot, 1), pts=pts, h=0.85, note="양옆이 다 열린 짧은 계단 → 가운데·한쪽 손잡이"))

    # ---------------- 3. 간섭 검사
    # 3a. 토막 난간(1.2 m 미만): 같은 쪽 같은 종류 난간과 2 m 안이면 이어 붙이고, 아니면 화분·블록 담(0.9 m)으로 바꿈
    resolved = []
    by = {}
    for e in edges: by.setdefault((e["path"], e["side"]), []).append(e)
    for key, lst in by.items():
        for k_, e in enumerate(lst):
            if e["cls"] != "rail" or e["len"] >= 1.2 or e.get("note"): continue
            prev_ = next((x for x in lst[:k_][::-1] if x["cls"] == "rail" and x["type"] == e["type"]), None)
            if prev_ and math.dist(prev_["pts"][-1][:2], e["pts"][0][:2]) < 2.0:
                prev_["pts"] += e["pts"]; prev_["len"] = round(prev_["len"] + e["len"] + math.dist(prev_["pts"][-1][:2], e["pts"][0][:2]), 1)
                e["cls"] = "_merged"; resolved.append(dict(path=e["path"], side=e["side"], at=e["pts"][0], fix="앞 난간에 이어 붙임"))
            else:
                e["cls"] = "block"; e["type"] = "plant_box"; e["h"] = 0.9; e["note"] = "토막 난간 대신 화분·블록 담"
                resolved.append(dict(path=e["path"], side=e["side"], at=e["pts"][0], fix="화분·블록 담(0.9 m)으로"))
    edges[:] = [e for e in edges if e["cls"] != "_merged"]
    rails = [e for e in edges if e["cls"] == "rail"]
    joins = []
    for e in rails:
        if e["len"] < 1.2: conf["rail_stub"].append(dict(path=e["path"], side=e["side"], type=e["type"], at=e["pts"][0], len=e["len"]))
        if e["type"] == "guardrail" and e["len"] < 4.0: conf["guardrail_short"].append(dict(path=e["path"], at=e["pts"][0], len=e["len"]))
        for q in e["pts"]:
            np_ = near_path(q[:2], q[2], e["path"], pad=-0.1, dzmax=1.5)
            if np_: conf["rail_blocks_path"].append(dict(rail=f'{e["path"]}:{e["side"]}', blocks=np_[0], at=q)); break
    seen = set()
    for a in rails:
        for end in (a["pts"][0], a["pts"][-1]):
            for b in rails:
                if b["path"] == a["path"]: continue
                d = min(math.dist(end[:2], q[:2]) for q in b["pts"])
                if d < 0.9 and abs(end[2] - min(b["pts"], key=lambda q: math.dist(end[:2], q[:2]))[2]) < 1.5:
                    key = tuple(sorted((f'{a["path"]}:{a["side"]}', f'{b["path"]}:{b["side"]}')))
                    if key in seen: continue
                    seen.add(key)
                    rec = dict(a=key[0], b=key[1], at=end, types=sorted({a["type"], b["type"]}))
                    if a["type"] == b["type"]: joins.append(rec)
                    else:
                        ha, hb_ = RAIL[a["type"]][1], RAIL[b["type"]][1]
                        rec["fix"] = ("높이 같음 → 끝 기둥 하나로" if abs(ha - hb_) < 0.1 else f"높이 {min(ha, hb_)}↔{max(ha, hb_)} m → 낮은 쪽 끝을 0.3 m 띄우고 끝기둥")
                        conf["rail_clash"].append(rec)
    # 路地 담·板塀이 다른 길을 막는지(자기 路地 제외)
    conf["wall_blocks_path"] = []
    for fz in Z.ROJI_FENCES:
        for p, q in zip(fz["pts"], fz["pts"][1:]):
            n = max(1, int(math.dist(p[:2], q[:2]) / 0.3))
            for t in range(n + 1):
                x = (p[0] + (q[0] - p[0]) * t / n, p[1] + (q[1] - p[1]) * t / n)
                np_ = near_path(x, p[2], fz["roji"], pad=0.0, dzmax=2.0)
                if np_ and not np_[0].startswith(("INF", "HID")):
                    conf["wall_blocks_path"].append(dict(wall=f'{fz["roji"]}:{fz["end"]}', blocks=np_[0], at=[round(x[0], 2), round(x[1], 2), p[2]])); break
            else: continue
            break
    # 나란히 붙은 길(높이 차 2.4 m 미만, 이음점·끝 3 m 밖)
    samp = []
    for P in walk:
        for s, p in _resample(P["pts"], 1.5):
            samp.append((P["id"], P["w"] / 2, p, P["pts"][0], P["pts"][-1]))
    grid = {}
    for k_, (pid, hw, p, e0, e1) in enumerate(samp): grid.setdefault((int(p[0] // 4), int(p[1] // 4)), []).append(k_)
    seen = set()
    for k_, (pid, hw, p, e0, e1) in enumerate(samp):
        gxk, gyk = int(p[0] // 4), int(p[1] // 4)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for m in grid.get((gxk + dx, gyk + dy), ()):
                    qid, qhw, q, f0, f1 = samp[m]
                    if qid <= pid or (pid, qid) in seen: continue
                    if pid[:3] in ("INF", "HID", "ROJ") and qid[:3] in ("INF", "HID", "ROJ"): continue
                    d = math.dist(p[:2], q[:2])
                    if d < hw + qhw + 0.3 and abs(p[2] - q[2]) < 2.4:
                        ex = max(3.0, hw + qhw + 0.6)
                        if min(math.dist(p[:2], x[:2]) for x in (e0, e1, f0, f1)) < ex or near_node(p[:2], ex): continue
                        seen.add((pid, qid)); conf["corridor_overlap"].append(dict(a=pid, b=qid, at=[round(v, 2) for v in p], gap=round(d - hw - qhw, 2), dz=round(abs(p[2] - q[2]), 2)))
    # ---------------- 4. 집 사이 틈(0.7 m 이상) 하나하나의 운명 — '보이는데 못 들어가는 틈' 금지
    #   roji: 꺾인 숨은 산길 / informal: 비공식 길 입구 / nook: 3 m 안 작은 보상(고양이·화분·자전거·우체통) / gate: 입구 0.3 m 안 쪽문·철책(읽히는 막힘)
    NOOK = ["고양이 밥그릇·졸고 있는 고양이", "녹슨 자전거", "화분 계단·물뿌리개", "빨간 우체통", "옛 공중전화 박스", "빨랫줄·대야", "풍경 달린 쪽창"]
    gaps = []; rk = 0
    lots = [b for b in Wm.BUILD if b["src"] == "LOT" and b.get("access") in Z.LN and b["play"]]
    groups = {}
    for b in lots:
        lane = b["access"]; c = (sum(p[0] for p in b["poly"]) / 4, sum(p[1] for p in b["poly"]) / 4)
        side = 1 if c[1] > Z.lane_y(lane, c[0]) else -1
        groups.setdefault((lane, side), []).append((c[0], b))
    roji_m = [(P["id"], P["pts"][0][:2]) for P in PATHS if P.get("purpose") == "roji"] + [(P["id"], P["pts"][-1][:2]) for P in PATHS if P.get("purpose") == "roji"]
    for (lane, side), lst in sorted(groups.items()):
        lst.sort(key=lambda t: t[0])
        for (xa, A), (xb, B) in zip(lst, lst[1:]):
            d = min(math.dist(p, q) for p in A["poly"] for q in B["poly"])
            if not (0.7 <= d <= 3.0): continue
            pa = min(A["poly"], key=lambda p: (abs(p[1] - Z.lane_y(lane, p[0])), -p[0])); pb = min(B["poly"], key=lambda p: (abs(p[1] - Z.lane_y(lane, p[0])), p[0]))
            m = ((pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2)
            if near_path(m, Z.LN[lane].get("z", 2.0), lane, pad=0.6, dzmax=3.0) and not any(math.dist(m, e) < 2.0 for _, e in roji_m + inf_ends): continue   # 이미 계단·길이 들어가는 틈
            r_ = next((pid for pid, e in roji_m if math.dist(m, e) < 2.2), None)
            f_ = next((pid for pid, e in inf_ends if math.dist(m, e) < 2.2), None)
            if r_: st, what = "roji", r_
            elif f_: st, what = "informal", f_
            elif d >= 1.0: st, what = "nook", NOOK[rk % len(NOOK)]; rk += 1
            else: st, what = "gate", "입구 0.3 m 안 판자 쪽문(빗장)·'私道' 표찰"
            gaps.append(dict(lane=lane, side=side, at=[round(m[0], 1), round(m[1], 1)], width=round(d, 2), status=st, what=what, between=[A["id"], B["id"]]))
    for P in PATHS:
        if P.get("purpose") == "roji":
            for end, lane in ((P["pts"][0], P["on_a"][0]), (P["pts"][-1], P["on_b"][0])):
                if not any(g["status"] == "roji" and math.dist(g["at"], end[:2]) < 2.5 for g in gaps):
                    gaps.append(dict(lane=lane, side=1 if end is P["pts"][0] else -1, at=[round(end[0], 1), round(end[1], 1)], width=1.6, status="roji", what=P["id"], between=None))
    from collections import Counter
    stats = dict(gaps=dict(Counter(g["status"] for g in gaps)),surface_len={m: round(sum(s["s1"] - s["s0"] for s in surfaces if s["mat"] == m)) for m in MAT},
                 rail_len={t: round(sum(e["len"] for e in rails if e["type"] == t)) for t in RAIL},
                 edge_cls=dict(Counter(e["cls"] for e in edges)), transitions=dict(Counter(t["where"] for t in transitions)),
                 node_mix_warn=sum(1 for n in node_mix if n["warn"]), conflicts={k: len(v) for k, v in conf.items()}, joins=len(joins), stub_resolved=len(resolved))
    return dict(materials={k: dict(name=v[0], ja=v[1]) for k, v in MAT.items()}, rail_types={k: dict(name=v[0], h=v[1]) for k, v in RAIL.items()},
                surfaces=surfaces, transitions=transitions, node_mix=node_mix, edges=edges, joins=joins, gaps=gaps, stub_resolved=resolved, conflicts=conf, stats=stats)
