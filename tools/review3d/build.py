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
import argparse, datetime, glob, json, os, re, shutil, struct, subprocess, sys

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
SOFT = re.compile(r"^(T_(?!trunk|ground|terrace|norimen|outside)|H_plant|BG_(bamboo|sugi|broad|grass)|S_paper|S_rope|I_curtain|I_noren|I_futon)")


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
             + glob.glob(os.path.join(DATA, "secret/*.glb")) + ["/tmp/review3d_props.glb"]
             if os.path.exists(p) and not os.path.basename(p).startswith(("SM_Far", "SM_Bg", "SM_Interiors", "SM_Landmarks", "SM_Terrain", "SM_Paths"))]
    for f in files:
        try:
            c, mi, names = _glb_tris(f)
        except Exception:
            continue
        lay = os.path.basename(f)[:-4].replace("review3d_props", "SM_Props")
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
    def add(src, lid, label, group, near):
        tris, mats = glb_info(src); mats_all.update(mats)
        pack(src, os.path.join(tmp_out, "glb", lid + ".glb"))
        layers.append({"id": lid, "label": label, "group": group, "near": near, "tris": tris,
                       "bytes": os.path.getsize(os.path.join(tmp_out, "glb", lid + ".glb"))})
    for lid, label, group, near in LAYERS:
        p = os.path.join(DATA, "mesh", lid + ".glb")
        if os.path.exists(p): add(p, lid, label, group, near)
    for p in sorted(glob.glob(os.path.join(DATA, "finish/SM_Finish_*.glb"))):
        lid = os.path.basename(p)[:-4]; z = lid[len("SM_Finish_"):]
        add(p, lid, "마감 " + z, "finish", True)
    for p in sorted(glob.glob(os.path.join(DATA, "secret/*.glb"))):       # 숨은 지하 공간(PR 44)
        add(p, os.path.basename(p)[:-4], "지하 비밀 공간", "interiors", True)
    props = None
    try:
        props = bake_props("/tmp/review3d_props.glb")
        if props: add("/tmp/review3d_props.glb", "SM_Props", "장면 소품", "props", True)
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
