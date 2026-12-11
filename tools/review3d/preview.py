"""관제실 합친 판: main + 열린 작업 묶음(PR) 을 임시로 합쳐 마을을 만들고, PR 마다 바뀐 자리를 계산.

    python3 tools/review3d/preview.py                # 합친 판 → /mnt/project-files/review3d/live
    python3 tools/review3d/preview.py --main-only    # main 만(예전 build.py --gen 과 같음)
    python3 tools/review3d/preview.py --skip 35,30   # 이 PR 은 빼고

하는 일
 1. GitHub 에서 열린 PR 과 바뀐 파일을 읽음. 마을 모양을 바꿀 수 있는 파일(생성기·world·sync)을 건드린 PR = "모양 PR".
 2. main 을 만들고(sync.py --gen --no-fab) 바닥 2 m 칸마다 지문(삼각형 자리·재질 해시)을 뜸.
 3. 모양 PR 하나씩 main 에 합쳐 만들고 지문을 비교 → 그 PR 이 바꾼 칸. 두 PR 이 같은 칸을 바꾸면 "겹침".
 4. 모든 PR 을 번호순으로 합친 판을 만들어 build.py 로 페이지 데이터를 씀(manifest.preview 에 PR·칸·겹침).
    합칠 때 충돌 나면: 양쪽 다 덧붙인 충돌이면 둘 다 넣고(union) "자동 합침", 아니면 그 PR 은 빼고 "못 합침".
 만든 결과는 /tmp/review3d_pv/cache/<main sha>/<pr head sha>.json 에 남겨 다음엔 바뀐 PR 만 다시 만듦.
"""
import argparse, datetime, glob, hashlib, json, os, shutil, struct, subprocess, sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
WORK = "/tmp/review3d_pv"
GH_REPO = "choigangho/hare-tokidoki-ame"
CELL = 2.0
# 이 경로를 건드리면 마을 모양이 바뀔 수 있음
GEOM = ("tools/ue/", "tools/plan10/", "tools/finish/", "tools/secret/", "tools/trees/", "tools/godot10/sync.py",
        "docs/design/v10/world_v10.json", "assets/props", "tools/props")


def say(*a):
    print("[preview]", *a, flush=True)


def run(cmd, cwd=REPO, check=True, quiet=False, **kw):
    if not quiet: say("$", " ".join(cmd))
    return subprocess.run(cmd, cwd=cwd, check=check, text=True,
                          stdout=subprocess.PIPE if quiet else None, stderr=subprocess.PIPE if quiet else None, **kw)


def git(*a, cwd=REPO):
    return subprocess.run(["git", *a], cwd=cwd, capture_output=True, text=True).stdout.strip()


def gh(path):
    out = []
    for page in range(1, 20):
        sep = "&" if "?" in path else "?"
        r = subprocess.run(["gh", "api", "%s%sper_page=100&page=%d" % (path, sep, page)], capture_output=True, text=True)
        if r.returncode: raise SystemExit("gh api 실패: " + r.stderr[-400:])
        d = json.loads(r.stdout)
        out += d
        if len(d) < 100: break
    return out


# ---------------------------------------------------------------- 지문
def _glb_tris(p):
    """glb 에서 (삼각형 가운데 설계 좌표 x,y,z, 재질 해시) — 원본 생성기 glb(양자화 없음)만."""
    b = open(p, "rb").read()
    L = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + L])
    off = 20 + L; BL = struct.unpack("<I", b[off:off + 4])[0]; BIN = b[off + 8: off + 8 + BL]
    CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def acc(i):
        a = J["accessors"][i]; bv = J["bufferViews"][a["bufferView"]]
        dt = np.dtype(CT[a["componentType"]]); n = NC[a["type"]]
        o = bv.get("byteOffset", 0) + a.get("byteOffset", 0); st = bv.get("byteStride", 0) or dt.itemsize * n
        if st == dt.itemsize * n:
            return np.frombuffer(BIN, dt, a["count"] * n, o).reshape(-1, n) if n > 1 else np.frombuffer(BIN, dt, a["count"], o)
        raw = np.frombuffer(BIN, np.uint8, st * (a["count"] - 1) + dt.itemsize * n, o)
        return np.lib.stride_tricks.as_strided(raw, (a["count"], st), (st, 1))[:, :dt.itemsize * n].copy().view(dt).reshape(-1, n)

    # 노드 변환(대부분 단위 행렬이지만 소품·나무는 아닐 수 있음)
    names = [m.get("name", "") for m in J.get("materials", [])]
    def nmat(nd):
        if "matrix" in nd: return np.array(nd["matrix"], float).reshape(4, 4).T
        M = np.eye(4)
        if "rotation" in nd:
            x, y, z, w = nd["rotation"]
            M[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        if "scale" in nd: M[:3, :3] = M[:3, :3] * np.array(nd["scale"])
        if "translation" in nd: M[:3, 3] = nd["translation"]
        return M
    out_c, out_m = [], []
    nodes = J.get("nodes", [])
    roots = J["scenes"][J.get("scene", 0)]["nodes"] if J.get("scenes") else range(len(nodes))
    stack = [(i, np.eye(4)) for i in roots]
    while stack:
        i, P = stack.pop(); nd = nodes[i]; M = P @ nmat(nd)
        for c in nd.get("children", []): stack.append((c, M))
        if "mesh" not in nd: continue
        for pr in J["meshes"][nd["mesh"]]["primitives"]:
            if pr.get("mode", 4) != 4 or "indices" not in pr: continue
            pos = acc(pr["attributes"]["POSITION"]).astype(np.float64)
            pos = pos @ M[:3, :3].T + M[:3, 3]
            idx = acc(pr["indices"]).astype(np.int64).reshape(-1, 3)
            c = pos[idx].mean(axis=1)
            out_c.append(c); out_m.append(np.full(len(c), pr.get("material", -1), np.int64))
    if not out_c: return np.zeros((0, 3)), np.zeros(0, np.int64), names
    c = np.concatenate(out_c)
    # glb = Godot(x, z, -y) → 설계 (x, y, z)
    return np.stack([c[:, 0], -c[:, 2], c[:, 1]], 1), np.concatenate(out_m), names


def fingerprint(data):
    """game10/data → {층: {"cx,cy": 해시}}"""
    files = sorted(glob.glob(os.path.join(data, "mesh/*.glb")) + glob.glob(os.path.join(data, "finish/SM_Finish_*.glb"))
                   + glob.glob(os.path.join(data, "secret/*.glb")))
    fp = {}
    for p in files:
        name = os.path.basename(p)[:-4]
        if name.startswith(("SM_FarLand", "SM_BgShells", "SM_BgTrees")): continue
        try:
            c, mi, names = _glb_tris(p)
            mh = np.array([int.from_bytes(hashlib.md5(n.encode()).digest()[:4], "little") for n in names] + [0], np.int64)
            m = mh[mi]
        except Exception as e:
            say("지문 실패", name, e); continue
        if not len(c): continue
        q = np.round(c * 50).astype(np.int64)            # 2 cm
        q = q.astype(np.uint64); mu = m.astype(np.uint64)
        with np.errstate(over="ignore"):
            h = (q[:, 0] * np.uint64(73856093)) ^ (q[:, 1] * np.uint64(19349663)) ^ (q[:, 2] * np.uint64(83492791)) ^ (mu * np.uint64(2654435761))
            h = (h * np.uint64(0x9E3779B97F4A7C15)) >> np.uint64(3)
        cx = np.floor(c[:, 0] / CELL).astype(np.int64); cy = np.floor(c[:, 1] / CELL).astype(np.int64)
        key = cx * 100000 + cy
        o = np.argsort(key, kind="stable"); key = key[o]; h = h[o]
        u, st = np.unique(key, return_index=True)
        with np.errstate(over="ignore"):
            s = np.add.reduceat(h, st)                  # 순서 무관 합(넘쳐도 됨)
        d = {}
        for k, v in zip(u.tolist(), s.tolist()):
            cxv = int(np.floor((k + 50000) / 100000)); cyv = k - cxv * 100000
            d["%d,%d" % (cxv, cyv)] = int(v)
        fp[name] = d
    pj = os.path.join(data, "props_v10.json")             # 장면 소품 자리
    if os.path.exists(pj):
        d = {}
        for p in json.load(open(pj)).get("place", []):
            X, Y, Z = p["ue_cm"]; x, y = X / 100, -Y / 100
            k = "%d,%d" % (int(np.floor(x / CELL)), int(np.floor(y / CELL)))
            d[k] = (d.get(k, 0) + hash((p["prop"], round(X), round(Y), round(Z), round(float(p.get("yaw_ue", 0)))))) & ((1 << 62) - 1)
        fp["SM_Props"] = d
    tj = os.path.join(data, "trees/trees.json")            # 나무 자리
    if os.path.exists(tj):
        try:
            T = json.load(open(tj)); d = {}
            for t in T.get("extra", []):
                if "x" not in t: continue
                x, y = float(t["x"]), float(t["y"])
                k = "%d,%d" % (int(np.floor(x / CELL)), int(np.floor(y / CELL)))
                d[k] = (d.get(k, 0) + hash(json.dumps(t, sort_keys=True))) & ((1 << 62) - 1)
            for sp, v in T.get("species", {}).items():   # 종 모양이 바뀌면 그 종 자리 전부… 는 무거워서 종 목록만
                d["species:" + sp] = hash(json.dumps(v, sort_keys=True)) & ((1 << 62) - 1)
            fp["SM_Trees"] = d
        except Exception as e:
            say("나무 지문 실패", e)
    return fp


# 다른 걸 피해 자리를 잡는 층: 그 생성기를 안 건드린 PR 이면 "덩달아 바뀐 칸"(담당 판정에서 뺌)
CASCADE = {"SM_PlayTrees_preview": ("tools/ue/make_scenery.py", "tools/trees/"), "SM_Trees": ("tools/trees/",),
           "SM_Props": ("tools/ue/make_props", "tools/props", "assets/props")}


def diff(a, b):
    """두 지문 → {칸: [바뀐 층들]}"""
    out = {}
    for L in set(a) | set(b):
        A = a.get(L, {}); B = b.get(L, {})
        for k in set(A) | set(B):
            if A.get(k) != B.get(k): out.setdefault(k, []).append(L)
    return out


# ---------------------------------------------------------------- 만들기
import threading
_wt_lock = threading.Lock()


def worktree(name, base, key=None):
    """key 가 같고 생성이 끝난 폴더가 있으면 그대로 씀(죽었다 다시 돌릴 때)."""
    d = os.path.join(WORK, name); mk = os.path.join(d, ".pv_key")
    if key and os.path.exists(mk) and open(mk).read() == key and os.path.exists(os.path.join(d, "game10/data/mesh/SM_Terrain.glb")):
        return d, True
    with _wt_lock:
        d = _worktree(name, base)
    if key: open(mk, "w").write("")
    return d, False


def mark(d, key):
    open(os.path.join(d, ".pv_key"), "w").write(key)


def _worktree(name, base):
    d = os.path.join(WORK, name)
    if os.path.exists(d):
        run(["git", "worktree", "remove", "--force", d], check=False, quiet=True); shutil.rmtree(d, ignore_errors=True)
    run(["git", "worktree", "prune"], quiet=True)
    run(["git", "worktree", "add", "-q", "--detach", d, base], quiet=True)
    git("config", "user.email", "preview@local", cwd=d); git("config", "user.name", "preview", cwd=d)
    return d


def merge(d, ref):
    """합치기. 반환 "ok" | "union"(양쪽 덧붙임 충돌을 둘 다 넣음) | "fail"."""
    r = subprocess.run(["git", "merge", "-q", "--no-edit", ref], cwd=d, capture_output=True, text=True)
    if r.returncode == 0: return "ok"
    bad = [f for f in git("diff", "--name-only", "--diff-filter=U", cwd=d).split("\n") if f]
    if not bad:
        subprocess.run(["git", "merge", "--abort"], cwd=d); return "fail"
    for f in bad:
        try:
            s = [subprocess.run(["git", "show", ":%d:%s" % (i, f)], cwd=d, capture_output=True, check=True).stdout for i in (1, 2, 3)]
        except subprocess.CalledProcessError:
            subprocess.run(["git", "merge", "--abort"], cwd=d); return "fail"
        tmp = [os.path.join(d, ".git_u%d" % i) for i in range(3)]
        for t, x in zip(tmp, s): open(t, "wb").write(x)
        u = subprocess.run(["git", "merge-file", "--union", "-p", tmp[1], tmp[0], tmp[2]], capture_output=True).stdout
        for t in tmp: os.remove(t)
        open(os.path.join(d, f), "wb").write(u)
        if f.endswith(".py"):
            try:
                compile(u, f, "exec")
            except SyntaxError:
                subprocess.run(["git", "merge", "--abort"], cwd=d); return "fail"
        elif f.endswith(".json"):
            try:
                json.loads(u)
            except Exception:
                subprocess.run(["git", "merge", "--abort"], cwd=d); return "fail"
        subprocess.run(["git", "add", "--", f], cwd=d)
    subprocess.run(["git", "commit", "-qm", "preview union " + ref], cwd=d)
    return "union"


def gen(d):
    r = subprocess.run([sys.executable, "tools/godot10/sync.py", "--gen", "--no-fab"], cwd=d, capture_output=True, text=True)
    if not os.path.exists(os.path.join(d, "game10/data/mesh/SM_Terrain.glb")):
        say("생성 실패", d, r.stderr[-600:]); return False
    return True


def cached(key, fn):
    p = os.path.join(WORK, "cache", key + ".json")
    if os.path.exists(p): return json.load(open(p))
    v = fn()
    if v is not None:
        os.makedirs(os.path.dirname(p), exist_ok=True); json.dump(v, open(p, "w"))
    return v


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="/mnt/project-files/review3d/live")
    ap.add_argument("--skip", default="", help="뺄 PR 번호(쉼표)")
    ap.add_argument("--main-only", action="store_true")
    ap.add_argument("--no-walk", action="store_true")
    ap.add_argument("--site")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    skip = {int(x) for x in a.skip.split(",") if x.strip()}
    run(["git", "fetch", "-q", "origin", "main"], quiet=True)
    main_sha = git("rev-parse", "origin/main")
    prs = []
    if not a.main_only:
        for p in gh("repos/%s/pulls?state=open" % GH_REPO):
            if p["number"] in skip or p["base"]["ref"] != "main": continue
            files = [f["filename"] for f in gh("repos/%s/pulls/%d/files" % (GH_REPO, p["number"]))]
            prs.append({"n": p["number"], "title": p["title"], "branch": p["head"]["ref"], "head": p["head"]["sha"],
                        "draft": p.get("draft", False), "updated": p["updated_at"], "url": p["html_url"],
                        "files": files, "geom": any(f.startswith(GEOM) for f in files)})
        prs.sort(key=lambda p: p["n"])
        for p in prs:
            run(["git", "fetch", "-q", "origin", p["branch"]], check=False, quiet=True)
    say("main %s, PR %d개(모양 PR %d)" % (main_sha[:7], len(prs), sum(p["geom"] for p in prs)))

    # 1)·2) main 과 모양 PR 하나씩을 나란히(코어 4개 → 3개씩, 한 번에 약 7분). 결과는 캐시.
    from concurrent.futures import ThreadPoolExecutor

    def fp_main():
        key = main_sha
        d, ok = worktree("main", main_sha, key)
        if not ok:
            if not gen(d): return None
            mark(d, key)
        f = fingerprint(os.path.join(d, "game10/data")); shutil.rmtree(os.path.join(d, "game10/data"), ignore_errors=True)
        return f

    def fp_pr(p):
        key = main_sha + p["head"]
        d, ok = worktree("pr%d" % p["n"], main_sha, key)
        st = "ok"
        if not ok:
            st = merge(d, "origin/" + p["branch"])
            if st == "fail": return {"merge": "fail"}
            if not gen(d): return {"merge": st, "gen": "fail"}
            open(os.path.join(d, ".pv_merge"), "w").write(st); mark(d, key)
        else:
            st = open(os.path.join(d, ".pv_merge")).read() if os.path.exists(os.path.join(d, ".pv_merge")) else "ok"
        f = fingerprint(os.path.join(d, "game10/data")); shutil.rmtree(os.path.join(d, "game10/data"), ignore_errors=True)
        return {"merge": st, "fp": f}

    jobs = {"main": ("%s/main" % main_sha[:12], fp_main)}
    for p in prs:
        if p["geom"]: jobs[p["n"]] = ("%s/pr%d_%s" % (main_sha[:12], p["n"], p["head"][:12]), lambda p=p: fp_pr(p))
    def do_merged():
        key = main_sha + "".join(p["head"] for p in prs)
        d, ok = worktree("merged", main_sha, key)
        if ok:
            st = json.load(open(os.path.join(d, ".pv_merge")))
            for p in prs: p["merge"] = st.get(str(p["n"]), "ok")
            return d
        for p in prs:
            p["merge"] = merge(d, "origin/" + p["branch"]) if not a.main_only else "-"
            say("합침 PR %d → %s" % (p["n"], p["merge"]))
        if not gen(d): return None
        json.dump({str(p["n"]): p["merge"] for p in prs}, open(os.path.join(d, ".pv_merge"), "w")); mark(d, key)
        return d

    with ThreadPoolExecutor(max_workers=a.jobs) as ex:
        fm = ex.submit(do_merged)
        fut = {k: ex.submit(cached, key, fn) for k, (key, fn) in jobs.items()}
        res = {k: f.result() for k, f in fut.items()}
        merged_dir = fm.result()
    FM = res["main"]
    if FM is None: raise SystemExit("main 생성 실패")
    for p in prs:
        if not p["geom"]: p["cells"] = []; p["merge_alone"] = "-"; continue
        r = res[p["n"]] or {}
        p["merge_alone"] = r.get("merge")
        if r.get("fp"):
            dd = diff(FM, r["fp"])
            casc = {L for L, src in CASCADE.items() if not any(f.startswith(src) for f in p["files"])}
            p["cascade"] = {}
            cells = []
            for k, v in dd.items():
                if not k[:1].lstrip("-").isdigit():           # 종 모양(species:…) 같은 자리 없는 지문
                    p.setdefault("other", []).append(k); continue
                own = sorted(set(v) - casc)
                for L in set(v) & casc: p["cascade"][L] = p["cascade"].get(L, 0) + 1
                if own: cells.append([int(k.split(",")[0]), int(k.split(",")[1]), own])
            p["cells"] = sorted(cells)
        else:
            p["cells"] = []
        say("PR %d: %s, 바뀐 칸 %d" % (p["n"], p["merge_alone"], len(p["cells"])))

    # 3) 겹침
    # 쌓인 PR(42 가 39 위에서 시작 = 39 를 품음)끼리 같은 칸은 겹침이 아님
    for p in prs:
        p["contains"] = [q["n"] for q in prs if q is not p and subprocess.run(
            ["git", "merge-base", "--is-ancestor", q["head"], p["head"]], cwd=REPO).returncode == 0]
    stacked = {(p["n"], q) for p in prs for q in p["contains"]}
    owner = {}
    for p in prs:
        for c in p["cells"]: owner.setdefault((c[0], c[1]), []).append(p["n"])
    def real(v):
        v = [n for n in v if not any((m, n) in stacked for m in v)]     # 품긴 PR 은 품은 PR 로 셈
        return v
    overlap = [[k[0], k[1], v] for k, v in owner.items() if len(real(v)) > 1]
    # 같은 파일을 둘 이상이 건드림(칸이 안 겹쳐도 합칠 때 충돌 날 수 있음)
    fown = {}
    for p in prs:
        for f in p["files"]: fown.setdefault(f, []).append(p["n"])
    shared_files = {f: real(v) for f, v in fown.items() if len(real(v)) > 1}

    # 4) 합친 판
    d = merged_dir
    if not d: raise SystemExit("합친 판 생성 실패")
    pv = {"built": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
          "main": main_sha, "cell": CELL,
          "prs": [{k: p[k] for k in ("n", "title", "branch", "head", "draft", "updated", "url", "geom", "merge", "merge_alone", "cells")}
                  | {"cascade": p.get("cascade", {}), "other": p.get("other", []), "contains": p.get("contains", [])}
                  | {"files": p["files"][:60], "nfiles": len(p["files"])} for p in prs],
          "overlap": overlap, "shared_files": shared_files}
    pj = os.path.join(WORK, "preview_info.json"); json.dump(pv, open(pj, "w"), ensure_ascii=False)
    cmd = [sys.executable, os.path.join(HERE, "build.py"), "--root", d, "--out", a.out, "--preview", pj]
    if a.no_walk: cmd.append("--no-walk")
    if a.site: cmd += ["--site", a.site]
    run(cmd)


if __name__ == "__main__":
    main()
