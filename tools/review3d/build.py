"""검수 3D 마을 페이지(직접 돌아다니며 검수) 데이터 만들기.

    python3 tools/review3d/build.py                 # game10/data 가 이미 있으면 그걸로
    python3 tools/review3d/build.py --gen           # 생성기부터(sync.py --gen --no-fab, 약 6분)
    python3 tools/review3d/build.py --out DIR       # 기본 /mnt/project-files/review3d/live

만드는 것(OUT/):
  glb/<이름>.glb   game10/data 의 마을 glb 를 압축(텍스처 좌표 뺌, 양자화 + meshopt). 장면 소품은 한 덩어리로 구워 넣음.
  manifest.json   커밋·층 목록·재질 색·구역(마감 다각형·동네)·길·건물·걷기 검사 문제·규칙 점검표
페이지는 프로젝트 공유 폴더(files 기능)에서 이걸 읽어 늘 최신 마을을 띄움. 핀·점검 상태는 페이지 db 에(스레드는 db_query·db_write).
필요: numpy·scipy·matplotlib·shapely·trimesh(생성기), node + tools/review3d/package.json(npm ci).
"""
import argparse, datetime, glob, json, math, os, re, shutil, struct, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(ROOT, "game10/data")
WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")


def say(*a):
    print("[review3d]", *a, flush=True)


def sh(cmd, **kw):
    say("$", " ".join(cmd))
    return subprocess.run(cmd, cwd=ROOT, check=True, **kw)


def git(*a):
    try:
        return subprocess.run(["git", *a], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    except Exception:
        return ""


# ---------------------------------------------------------------- 층(가져올 glb)
# group: 페이지 층 버튼. near: 걷기 충돌에 쓰는 층.
LAYERS = [
    ("SM_Terrain", "땅", "ground", True), ("SM_Paths", "길", "ground", True), ("SM_Walls", "담·옹벽", "walls", True),
    ("SM_Houses", "집", "houses", True), ("SM_Buildings", "특수 건물", "buildings", True),
    ("SM_Interiors", "실내", "interiors", True), ("SM_Shrine", "신사", "buildings", True),
    ("SM_PlayTrees_preview", "나무", "trees", False), ("SM_Landmarks", "랜드마크", "far", False),
    ("SM_FarLand", "먼 땅", "far", False), ("SM_BgShells", "배경 집", "far", False), ("SM_BgTrees", "배경 나무", "far", False),
]


def glb_info(p):
    b = open(p, "rb").read(); L = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + L])
    tris = sum(J["accessors"][pr["indices"]]["count"] // 3 for m in J["meshes"] for pr in m["primitives"] if "indices" in pr)
    mats = sorted({m.get("name", "") for m in J.get("materials", [])})
    return tris, mats


def bake_props(out_glb):
    """장면 소품(props_v10.json) 을 놓인 자리에 구워 한 glb 로(Town10._props 와 같은 변환)."""
    try:
        import numpy as np, trimesh
    except ImportError:
        say("trimesh 없음 → 소품 건너뜀"); return None
    pj = json.load(open(os.path.join(DATA, "props_v10.json")))
    props = pj.get("props", {}); scene = trimesh.Scene(); n = 0; cache = {}; places = []
    for k, p in enumerate(pj.get("place", [])):
        d = props.get(p["prop"], {}); f = os.path.join(ROOT, d.get("file", ""))
        if not d.get("file") or not os.path.exists(f): continue
        if f not in cache:
            cache[f] = trimesh.load(f, force="scene")
        X, Y, Z = p["ue_cm"]; yaw = -float(p.get("yaw_ue", 0)) * 3.141592653589793 / 180
        T = trimesh.transformations.rotation_matrix(yaw, [0, 1, 0]); T[:3, 3] = [X / 100, Z / 100, Y / 100]
        for gname, geom in cache[f].geometry.items():
            g = geom.copy()
            try:
                g.visual = g.visual.to_color()        # 텍스처 버림(페이지는 단색)
            except Exception:
                pass
            node_T = cache[f].graph.get(cache[f].graph.nodes_geometry[0])[0] if cache[f].graph.nodes_geometry else np.eye(4)
            for nd in cache[f].graph.nodes_geometry:
                tr, gn = cache[f].graph[nd]
                if gn == gname: node_T = tr; break
            scene.add_geometry(g, node_name="P_%s_%d_%s" % (p["prop"], k, gname), transform=T @ node_T)
        places.append({"id": "P_%s_%d" % (p["prop"], k), "prop": p["prop"], "scene": p.get("scene", ""),
                       "at": [round(X / 100, 2), round(-Y / 100, 2), round(Z / 100, 2)], "note": p.get("note", "")})
        n += 1
    if not n: return None
    scene.export(out_glb); say("소품 %d개 → %s" % (n, os.path.basename(out_glb)))
    return places


def bake_train(out_glb):
    """기동차 두 량을 역에 선 자리로 구워 한 glb(Rail10._place 와 같은 변환: 앞 차 +x = 진행 방향, 뒤 차는 뒤집음)."""
    import numpy as np, trimesh
    rj = os.path.join(DATA, "rail/rail.json"); cg = os.path.join(DATA, "rail/SM_Train_car.glb")
    if not (os.path.exists(rj) and os.path.exists(cg)): return False
    d = json.load(open(rj))
    P = np.array([[p[0], p[2], -p[1]] for p in d["pts"]], float); S = np.array(d["s"], float)
    at = lambda s: np.array([np.interp(s, S, P[:, i]) for i in range(3)])
    L = float(d.get("car_len", 19.8)); gap = float(d.get("gap", 0.9))
    sta = float(d.get("station", {}).get("s", S[-1] * 0.75)); dr = -1
    head = sta + dr * (L + gap * 0.5)
    car = trimesh.load(cg, force="scene"); scene = trimesh.Scene()
    for k in range(2):
        mid = head - dr * (L * 0.5 + k * (L + gap))
        a, b = at(mid - dr * 7.0), at(mid + dr * 7.0)
        f = b - a; f /= (np.linalg.norm(f) or 1)
        if k == 1: f = -f
        up = np.array([0, 1.0, 0]); side = np.cross(f, up); side /= np.linalg.norm(side); up = np.cross(side, f)
        T = np.eye(4); T[:3, 0] = f; T[:3, 1] = up; T[:3, 2] = np.cross(f, up); T[:3, 3] = (a + b) * 0.5
        for nd in car.graph.nodes_geometry:
            tr, gn = car.graph[nd]
            g = car.geometry[gn].copy()
            try: g.visual = g.visual.to_color()
            except Exception: pass
            scene.add_geometry(g, node_name="car%d_%s" % (k, nd), transform=T @ tr)
    scene.export(out_glb); say("기차 두 량 → 역(s %.0f)" % sta)
    return True


def _ghash(t):
    """Godot String.hash()(djb2, 32비트) — Trees10._hash 와 같은 값."""
    h = 5381
    for ch in t: h = ((h << 5) + h + ord(ch)) & 0xFFFFFFFF
    return h


TREE_IDS = {}


def bake_trees(out_glb):
    """진짜 나무(PR 45, Trees10.build 와 같은 고르기·변환)를 lod1 로 구워 한 glb. 배경(bg_near)은 뺌."""
    import numpy as np, trimesh
    D = os.path.join(DATA, "trees"); tj = os.path.join(D, "trees.json")
    if not os.path.exists(tj): return False
    man = json.load(open(tj)); sp_scene = {}
    for sp, v in man["species"].items():
        f = os.path.join(D, v["file"])
        if os.path.exists(f): sp_scene[sp] = trimesh.load(f, force="scene")
    def pick(kind, tag, tid, h):
        kinds = man["kinds"]; key = kind
        if tag == "chinju" and kind == "kusu": key = "chinju_kusu"
        if key not in kinds: key = "zouki" if kind else "shrub"
        if kind.startswith("sp:") and kind[3:] in man["species"]: c = kind[3:]
        else:
            cands = kinds[key]; c = str(cands[_ghash(tid) % len(cands)])
        if ":" in c: return c.split(":")[0], int(c.split(":")[1])
        vs = man["species"][c]["variants"]; best, bd = 0, 1e9
        for i, vm in enumerate(vs):
            dd = abs(float(vm["H"]) - h) / max(h, 1.0) + float(_ghash(tid + str(i)) % 100) * 0.0025
            if dd < bd: bd, best = dd, i
        return c, best
    lst = []
    sc = json.load(open(os.path.join(DATA, "scenery.json"))) if os.path.exists(os.path.join(DATA, "scenery.json")) else {}
    for t in sc.get("trees", []):
        if t.get("zone") != "play": continue
        X, Y, Z = t["at_cm"]; lst.append((str(t["id"]), str(t["kind"]), str(t.get("tag", "")), (X / 100, Z / 100, Y / 100), float(t.get("h_cm", 600)) / 100))
    fh = {str(e["id"]): float(e["h_cm"]) / 100 for e in sc.get("feature_trees", [])}
    fp = os.path.join(DATA, "features.json")
    for e in (json.load(open(fp)) if os.path.exists(fp) else []):
        ty = str(e.get("type", ""))
        if ty in ("big_tree", "kaki"):
            fid = str(e.get("id", ty)); hh = fh.get(fid, float(e.get("h_cm", 1400 if ty == "big_tree" else 550)) / 100)
            X, Y, Z = e["at_cm"]; lst.append((fid, "old_kusu" if "kusu" in fid.lower() else ty, "feature", (X / 100, Z / 100, Y / 100), hh))
    for e in man.get("extra", []):
        if not e.get("on", True) or e.get("z") is None: continue
        lst.append((str(e["id"]), str(e["kind"]), str(e.get("tag", "extra")), (float(e["x"]), float(e["z"]), -float(e["y"])), float(e["h"])))
    scene = trimesh.Scene(); n = 0
    for tid, kind, tag, at, h in lst:
        try:
            sp, vi = pick(kind, tag, tid, h)
        except Exception:
            continue
        S = sp_scene.get(sp)
        if S is None: continue
        H = float(man["species"][sp]["variants"][vi]["H"])
        s = min(max(h / H, 0.65), 1.45); hs = abs(_ghash(tid)); wide = 0.9 + (hs % 21) / 100; yaw = (hs % 360) * math.pi / 180
        T = trimesh.transformations.rotation_matrix(yaw, [0, 1, 0]) @ np.diag([s * wide, s, s * wide, 1.0])
        T[:3, 3] = [at[0], at[1] - 0.12, at[2]]
        for nd in S.graph.nodes_geometry:
            if nd != "v%d_lod1" % vi and not nd.startswith("v%d_lod1" % vi): continue
            tr, gn = S.graph[nd]; g = S.geometry[gn].copy()
            nm = getattr(getattr(g.visual, "material", None), "name", None) or "TRbark"
            leaf = nm.startswith("TRleaf")
            g.visual = trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(
                name=nm, baseColorFactor=[95, 128, 70, 255] if leaf else [92, 76, 62, 255], doubleSided=True))
            scene.add_geometry(g, node_name="T%d_%s" % (n, nd), transform=T @ tr)
        TREE_IDS["T%d" % n] = "나무 %s (%s)" % (tid, sp)
        n += 1
    if not n: return False
    scene.export(out_glb); say("진짜 나무 %d그루(lod1) → %s" % (n, os.path.basename(out_glb)))
    return True


def tag_glb(src, dst, name_of=None):
    """물건 이름표를 정점 속성 _OBJ(uint16, 0 = 이름 없음)로 심은 glb 를 dst 에 씀 → (이름 목록 or None).
    이름은 ① glb.py 가 옆에 쓴 <이름>.objs.json(재질별 [삼각형 시작, 이름]) ② name_of(노드 이름) → 이름(trimesh 로 구운 소품·나무·기차).
    pack(join·weld·reorder)을 지나도 정점마다 붙어 다님 → 페이지가 고른 삼각형의 물건을 앎."""
    import numpy as np
    side = os.path.splitext(src)[0] + ".objs.json"
    tags = json.load(open(side)) if os.path.exists(side) else None
    if tags is None and name_of is None: return None
    b = open(src, "rb").read(); L = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + L])
    o = 20 + L; BL = struct.unpack("<I", b[o:o + 4])[0]; BIN = bytearray(b[o + 8:o + 8 + BL])
    names, idx_of = [], {}
    def nid(n):
        if not n: return 0
        if n not in idx_of:
            if len(names) >= 65534: return 0
            names.append(n); idx_of[n] = len(names)
        return idx_of[n]
    CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32}
    def read_idx(ai):
        a = J["accessors"][ai]; v = J["bufferViews"][a["bufferView"]]
        st = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(bytes(BIN[st:st + a["count"] * np.dtype(CT[a["componentType"]]).itemsize]), CT[a["componentType"]])
    mesh_owner = {}
    for nd in J.get("nodes", []):
        if "mesh" in nd: mesh_owner.setdefault(nd["mesh"], nd.get("name", ""))
    done = set(); any_tag = False
    for mi, m in enumerate(J["meshes"]):
        for pr in m["primitives"]:
            if id(pr) in done: continue
            done.add(id(pr))
            nv = J["accessors"][pr["attributes"]["POSITION"]]["count"]
            ids = np.zeros(nv, np.uint16)
            if tags is not None:
                mat = J["materials"][pr["material"]]["name"] if "material" in pr else ""
                runs = tags.get(mat)
                if runs and "indices" in pr:
                    I = read_idx(pr["indices"]).reshape(-1, 3); nt = len(I)
                    per = np.zeros(nt, np.uint16)
                    for k, (t0, n) in enumerate(runs):
                        t1 = runs[k + 1][0] if k + 1 < len(runs) else nt
                        per[t0:t1] = nid(n)
                    for c in range(3): ids[I[:, c]] = per
            elif name_of is not None:
                ids[:] = nid(name_of(mesh_owner.get(mi, "")))
            if ids.any(): any_tag = True
            pad = (-len(BIN)) % 4; BIN.extend(b"\0" * pad)
            J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": ids.nbytes, "target": 34962})
            BIN.extend(ids.tobytes())
            J["accessors"].append({"bufferView": len(J["bufferViews"]) - 1, "componentType": 5123, "count": nv, "type": "SCALAR"})
            pr["attributes"]["_OBJ"] = len(J["accessors"]) - 1
    if not any_tag: return None
    pad = (-len(BIN)) % 4; BIN.extend(b"\0" * pad); J["buffers"][0]["byteLength"] = len(BIN)
    js = json.dumps(J, ensure_ascii=False).encode(); js += b" " * ((-len(js)) % 4)
    with open(dst, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(BIN)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(BIN), 0x004E4942)); f.write(bytes(BIN))
    return names


def pack(src, dst):
    sh(["node", os.path.join(HERE, "pack.mjs"), src, dst], stdout=subprocess.DEVNULL)


def finish_zones():
    zs = []
    for f in sorted(glob.glob(os.path.join(DATA, "finish/finish_*.json"))):
        d = json.load(open(f))
        if not d.get("poly"): continue
        zs.append({"id": d["zone"], "note": d.get("note", ""), "poly": [[round(x, 2), round(y, 2)] for x, y in d["poly"]]})
    return zs


def walk_issues(mesh_dir):
    tmp = "/tmp/review3d_walk"; shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
    for p in glob.glob(os.path.join(mesh_dir, "*.glb")) + glob.glob(os.path.join(DATA, "finish/SM_Finish_*.glb")):
        os.symlink(p, os.path.join(tmp, os.path.basename(p)))
    out = "/tmp/review3d_walk.json"
    subprocess.run([sys.executable, "walk.py", tmp, WJ, "--json", out], cwd=os.path.join(ROOT, "tools/plan10"),
                   stdout=subprocess.DEVNULL)
    try:
        return json.load(open(out))
    except Exception:
        return []


def rules_state(world, mats_all):
    """자동으로 판정할 수 있는 규칙만 판정(나머지는 페이지에서 사람이·스레드가 db 에)."""
    R = json.load(open(os.path.join(HERE, "rules.json")))
    ids = {p["id"] for p in world["paths"]}
    lad = []
    lp = os.path.join(DATA, "finish/ladders.json")
    if os.path.exists(lp): lad = json.load(open(lp))
    fin = open(os.path.join(ROOT, "tools/finish/make_finish.py"), encoding="utf-8").read()
    auto = {}
    bunker = sorted(ids & {"U3a", "U3b", "SB_kura", "SB_cellar"})
    auto["no_bunker"] = {"state": "todo" if bunker else "ok", "why": ("아직 남은 길: " + ", ".join(bunker)) if bunker else "방공호 길 없음",
                         "zones": ["SB", "L17", "L22_S6"] if bunker else []}
    auto["no_ladders"] = {"state": "ok" if not lad else "todo", "why": "사다리 %d개" % len(lad)}
    moss_on = not re.search(r"^NO_MOSS\s*=\s*True", fin, re.M)
    moss_mesh = [m for m in mats_all if m.startswith("F_moss")]
    auto["no_moss"] = {"state": "todo" if (moss_on or moss_mesh) else "ok",
                       "why": "NO_MOSS=%s, 이끼 재질 %d" % (not moss_on, len(moss_mesh))}
    auto["no_arcade"] = {"state": "ok" if not any("arcade" in m.lower() for m in mats_all) else "todo", "why": "아케이드 재질 없음"}
    for r in R["rules"]:
        if r["id"] in auto: r["auto"] = auto[r["id"]]
    return R


# 물렁한 것(잎·풀·덩굴·천): 몸이 지나가도 되는 것. 페이지와 같은 기준(app.js SOFT)
SOFT = re.compile(r"^(TRleaf|T_(?!trunk|ground|terrace|norimen|outside)|H_plant|BG_(bamboo|sugi|broad|grass)|S_paper|S_rope|I_curtain|I_noren|I_futon)")


SKIP_HARD = re.compile(r"^(R_|T_ground|T_terrace|T_norimen|T_outside|F_(crack|hole|joint|pebble)|W_stain|W_weep|R_line_white|LM_wire|I_)")


def clashes(world):
    """집 몸통 속에 든 다른 것 → [{kind: soft|hard, bld, mat, layer, n, at}]
    soft = 잎·풀·천이 집 속(바닥 다각형 안, z0+0.2 ~ top).
    hard = 단단한 조각(담·옹벽·다른 집·소품…)이 집 몸통 안쪽(벽에서 0.35 m 안으로, z0+0.3 ~ top-0.3)에 든 곳.
    땅·길·실내·얼룩은 뺌(관통 길·묻힌 기초는 정상)."""
    import numpy as np
    from matplotlib.path import Path
    from shapely.geometry import Polygon
    sys.path.insert(0, HERE)
    from preview import _glb_tris
    blds = []
    for b in world["buildings"]:
        if not b.get("poly") or b.get("z0") is None or b.get("top") is None: continue
        P = Path(b["poly"]); A = np.array(b["poly"])
        try:
            ins = Polygon(b["poly"]).buffer(-0.35)
            Pi = Path(np.array(ins.exterior.coords)) if (not ins.is_empty and ins.geom_type == "Polygon") else None
        except Exception:
            Pi = None
        blds.append((b, P, Pi, A.min(0), A.max(0)))
    hits = {}
    files = [p for p in glob.glob(os.path.join(DATA, "mesh/*.glb")) + glob.glob(os.path.join(DATA, "finish/SM_Finish_*.glb"))
             + glob.glob(os.path.join(DATA, "secret/*.glb")) + ["/tmp/review3d_props.glb", "/tmp/review3d_trees.glb", "/tmp/review3d_train.glb"]
             if os.path.exists(p) and not os.path.basename(p).startswith(("SM_Far", "SM_Bg", "SM_Interiors", "SM_Landmarks", "SM_Terrain", "SM_Paths"))
             and not (os.path.basename(p) == "SM_PlayTrees_preview.glb" and os.path.exists(os.path.join(DATA, "trees/trees.json")))]
    for f in files:
        try:
            c, mi, names = _glb_tris(f)
        except Exception:
            continue
        lay = {"review3d_props": "SM_Props", "review3d_trees": "SM_Trees", "review3d_train": "SM_Train"}.get(os.path.basename(f)[:-4], os.path.basename(f)[:-4])
        soft = np.array([bool(SOFT.match(n)) for n in names] + [False])
        skip = np.array([bool(SKIP_HARD.match(n)) for n in names] + [True])
        for kind, keep in (("soft", soft[mi]), ("hard", ~soft[mi] & ~skip[mi])):
            if not keep.any(): continue
            C = c[keep]; M = mi[keep]
            for b, P, Pi, lo, hi in blds:
                z0, top = b["z0"], b["top"]
                mh = re.match(r"hang(\d+)", str(b.get("role") or ""))
                if mh: z0 = max(z0, float(mh.group(1)))          # 懸造り: 기둥 밑은 몸통 아님(골목 높이부터)
                zlo, zhi = (z0 + 0.2, top) if kind == "soft" else (z0 + 0.3, top - 0.3)
                m = (C[:, 0] > lo[0]) & (C[:, 0] < hi[0]) & (C[:, 1] > lo[1]) & (C[:, 1] < hi[1]) & (C[:, 2] > zlo) & (C[:, 2] < zhi)
                if not m.any(): continue
                idx = np.nonzero(m)[0]
                PP = P if kind == "soft" else Pi
                if PP is None: continue
                idx = idx[PP.contains_points(C[idx, :2])]
                if len(idx) < 3: continue
                for mm in np.unique(M[idx]):
                    j = idx[M[idx] == mm]
                    if len(j) < 3: continue
                    key = (kind, b["id"], names[mm], lay)
                    at = C[j].mean(0)
                    own = lay == ("SM_Houses" if b["id"][:1] in "HP" else "SM_Buildings") or lay == "SM_Shrine" or names[mm] == "W_garage"
                    hits[key] = {"kind": kind, "sure": not (kind == "hard" and own), "bld": b["id"], "mat": names[mm], "layer": lay, "n": int(len(j)),
                                 "at": [round(float(at[0]), 2), round(float(at[1]), 2), round(float(C[j, 2].max()), 2)]}
    out = sorted(hits.values(), key=lambda h: (h["kind"], -h["n"]))
    say("집 속에 든 것: 물렁 %d, 단단 %d(그중 같은 생성기 = 자기 집 조각일 수도 %d)" % (sum(h["kind"] == "soft" for h in out),
        sum(h["kind"] == "hard" for h in out), sum(not h["sure"] for h in out)))
    return out


def make_site(live, site):
    """아티팩트 사본: 아티팩트 서버는 .glb 를 안 받아서 glb 를 base64 글로. 페이지는 공유 폴더(최신)를 먼저 보고 없으면 이걸 씀."""
    import base64
    shutil.rmtree(site, ignore_errors=True); os.makedirs(os.path.join(site, "glb"))
    for f in ("index.html", "app.js"):
        shutil.copyfile(os.path.join(HERE, "page", f), os.path.join(site, f))
    shutil.copyfile(os.path.join(live, "manifest.json"), os.path.join(site, "manifest.json"))
    for g in glob.glob(os.path.join(live, "glb", "*.glb")):
        open(os.path.join(site, "glb", os.path.basename(g)[:-4] + ".txt"), "w").write(base64.b64encode(open(g, "rb").read()).decode())
    say("아티팩트 폴더 → %s" % site)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--gen", action="store_true")
    ap.add_argument("--out", default="/mnt/project-files/review3d/live")
    ap.add_argument("--no-walk", action="store_true")
    ap.add_argument("--root", help="다른 작업 폴더(합친 판 worktree)의 game10/data 를 씀")
    ap.add_argument("--preview", help="preview.py 가 쓴 PR·칸 정보 json → manifest.preview")
    ap.add_argument("--site", help="아티팩트로 올릴 폴더도 만듦(page/ + manifest + glb 를 base64 .txt 로)")
    a = ap.parse_args()
    if a.root:
        global ROOT, DATA, WJ
        ROOT = os.path.abspath(a.root); DATA = os.path.join(ROOT, "game10/data")
        WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")
    if a.gen:
        sh([sys.executable, "tools/godot10/sync.py", "--gen", "--no-fab"])
    if not os.path.exists(os.path.join(DATA, "mesh/SM_Terrain.glb")):
        sys.exit("game10/data 가 없음 → --gen")
    if not os.path.exists(os.path.join(HERE, "node_modules")):
        sh(["npm", "ci", "--prefix", HERE, "--no-audit", "--no-fund"])
    tmp_out = a.out.rstrip("/") + ".tmp"
    shutil.rmtree(tmp_out, ignore_errors=True); os.makedirs(os.path.join(tmp_out, "glb"))
    world = json.load(open(WJ))
    layers = []; mats_all = set()
    def add(src, lid, label, group, near, name_of=None):
        tris, mats = glb_info(src); mats_all.update(mats)
        objs = None
        try:
            objs = tag_glb(src, "/tmp/review3d_tag.glb", name_of)
        except Exception as e:
            say("이름표 실패:", lid, e)
        pack("/tmp/review3d_tag.glb" if objs else src, os.path.join(tmp_out, "glb", lid + ".glb"))
        layers.append({"id": lid, "label": label, "group": group, "near": near, "tris": tris,
                       "bytes": os.path.getsize(os.path.join(tmp_out, "glb", lid + ".glb")), **({"objs": objs} if objs else {})})
    real_trees = os.path.exists(os.path.join(DATA, "trees/trees.json"))
    for lid, label, group, near in LAYERS:
        if lid == "SM_PlayTrees_preview" and real_trees: continue          # 게임도 진짜 나무가 있으면 미리보기 덩어리는 안 씀
        p = os.path.join(DATA, "mesh", lid + ".glb")
        if os.path.exists(p): add(p, lid, label, group, near)
    for p in sorted(glob.glob(os.path.join(DATA, "finish/SM_Finish_*.glb"))):
        lid = os.path.basename(p)[:-4]; z = lid[len("SM_Finish_"):]
        add(p, lid, "마감 " + z, "finish", True)
    try:
        if bake_trees("/tmp/review3d_trees.glb"): add("/tmp/review3d_trees.glb", "SM_Trees", "나무(게임과 같은 진짜 나무)", "trees", False,
                                                          lambda n: TREE_IDS.get(n.split("_")[0]))
    except Exception as e:
        say("나무 굽기 실패:", e)
    rp = os.path.join(DATA, "rail/SM_Rail.glb")                              # 朝霧線 선로·역·건널목(PR 46)
    if os.path.exists(rp): add(rp, "SM_Rail", "선로·역·건널목", "buildings", True)
    try:
        if bake_train("/tmp/review3d_train.glb"): add("/tmp/review3d_train.glb", "SM_Train", "기차(역에 선 두 량)", "props", True,
                                                          lambda n: {"car0": "기차 앞 차", "car1": "기차 뒤 차"}.get(n[:4]))
    except Exception as e:
        say("기차 굽기 실패:", e)
    for p in sorted(glob.glob(os.path.join(DATA, "secret/*.glb"))):       # 숨은 지하 공간(PR 44)
        add(p, os.path.basename(p)[:-4], "지하 비밀 공간", "interiors", True)
    props = None
    try:
        props = bake_props("/tmp/review3d_props.glb")
        if props: add("/tmp/review3d_props.glb", "SM_Props", "장면 소품", "props", True,
                         lambda n: (re.match(r"(P_.+?_\d+)_", n) or [None, None])[1])
    except Exception as e:
        say("소품 굽기 실패:", e)
    mp = json.load(open(os.path.join(ROOT, "tools/ue/mat_plan.json")))
    palette = {k: v["col"] for k, v in mp.get("slots", {}).items() if isinstance(v, dict) and v.get("col")}
    issues = [] if a.no_walk else walk_issues(os.path.join(DATA, "mesh"))
    head = git("rev-parse", "HEAD")
    man = {
        "built": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
        "commit": head, "short": head[:7], "subject": git("log", "-1", "--format=%s"),
        "branch": git("rev-parse", "--abbrev-ref", "HEAD"), "commit_time": git("log", "-1", "--format=%cI"),
        "axes": "glb = Godot(x, z, -y). 표 좌표 = 설계 m (x 동, y, z 위)",
        "layers": layers, "palette": palette,
        "boundary": world["boundary"],
        "zones": finish_zones(),
        "spots": [{"id": k, "name": v["name"], "c": v["c"], "r": v["r"]} for k, v in world["spots"].items()],
        "paths": [{"id": p["id"], "name": p.get("name", ""), "kind": p["kind"], "w": p.get("w"),
                   "pts": [[round(q[0], 2), round(q[1], 2), round(q[2], 2)] for q in p["pts"]]} for p in world["paths"]],
        "buildings": [{"id": b["id"], "name": b.get("name", ""), "poly": b["poly"], "z0": b.get("z0"), "top": b.get("top"),
                       "floors": b.get("floors"), "role": b.get("role"), "play": b.get("play")} for b in world["buildings"] if b.get("play")],
        "walk": issues,
        "props": props or [],
        "rules": rules_state(world, mats_all),
        "clash": clashes(world),
    }
    if a.preview:
        man["preview"] = json.load(open(a.preview))
    json.dump(man, open(os.path.join(tmp_out, "manifest.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    # 바꿔 끼우기(페이지가 반쯤 쓴 폴더를 읽지 않게: glb 먼저, manifest 마지막)
    os.makedirs(a.out, exist_ok=True); os.makedirs(os.path.join(a.out, "glb"), exist_ok=True)
    for f in glob.glob(os.path.join(tmp_out, "glb", "*.glb")):
        shutil.copyfile(f, os.path.join(a.out, "glb", os.path.basename(f)))
    shutil.copyfile(os.path.join(tmp_out, "manifest.json"), os.path.join(a.out, "manifest.json"))
    shutil.rmtree(tmp_out, ignore_errors=True)
    if a.site:
        make_site(a.out, a.site)
    tot = sum(l["bytes"] for l in layers)
    say("끝: 층 %d, %.1f MB, 삼각형 %d, 걷기 문제 %d → %s" % (len(layers), tot / 1e6, sum(l["tris"] for l in layers), len(issues), a.out))


if __name__ == "__main__":
    main()
