"""언리얼용으로 만들던 결과물을 Godot v10 데이터 폴더(game10/data/, git 제외)로 모음.

    python3 tools/godot10/sync.py              # ue/Asagiri/Import 에 이미 있는 것 복사 + 표·소리·Fab
    python3 tools/godot10/sync.py --gen        # 생성기부터 다시(make_meshes·make_houses·make_scenery·make_scatter·make_pace·make_audio)
    python3 tools/godot10/sync.py --no-fab     # Fab 텍스처 건너뜀(클라우드 등 FabLibrary 없는 곳)
    python3 tools/godot10/sync.py --v11        # v11 마을(tools/plan11, 실제 동네 바탕)만 game10/data/v11/ 에 → godot -- --world=v11

만드는 것(game10/data/):
  mesh/SM_*.glb               지형·길·옹벽·건물·집·신사·실내·배경 (+ height.json 등)
  features.json scenery.json scatter.json splines.json marks.json   생성기 표
  mat_plan.json dress.json fab_kits.json   재질·흩뿌리기 계획(tools/ue 에서)
  fab_index.json fab/<폴더>/...             Fab 메가스캔(gltf + 텍스처, 1K 로 줄임)
  story/story.json story/pace_paths.json   장면표(make_story.py·make_pace.py 가 만듦)
  audio/steps/*.ogg audio/fx/*.wav          소리(make_audio.py)
  doors.json signs/ interiors_out.json props_v10.json   문·간판·실내 불빛·장면 소품(있으면)
  trees/TR_*.glb trees/trees.json          나무 종·변형(tools/trees/make_trees.py)
좌표는 그대로(설계 m·언리얼 cm). 바꾸는 건 Godot 쪽 U.gd.
"""
import argparse, ast, glob, json, math, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
IMP = os.path.join(ROOT, "ue/Asagiri/Import")
DATA = os.path.join(ROOT, "game10/data")
WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")
FAB = os.environ.get("FAB_DIR", os.path.expanduser("~/Library/Application Support/com.epicgames.eglv2/FabLibrary"))
MESHES = ["SM_Terrain", "SM_Paths", "SM_Walls", "SM_Buildings", "SM_Houses", "SM_Shrine", "SM_Interiors",
          "SM_FarLand", "SM_BgShells", "SM_BgTrees", "SM_Landmarks", "SM_PlayTrees_preview"]
TABLES = ["features.json", "scenery.json", "scatter.json", "splines.json", "marks.json", "height.json"]
TEX_MAX = 1024


def say(*a):
    print("[sync]", *a, flush=True)


def run(cmd, env=None):
    say("$", " ".join(os.path.relpath(c, ROOT) if c.startswith(ROOT) else c for c in cmd))
    e = dict(os.environ); e.update(env or {})
    r = subprocess.run(cmd, cwd=ROOT, env=e)
    if r.returncode != 0:
        say("실패:", cmd[1] if len(cmd) > 1 else cmd[0]); return False
    return True


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.exists(dst) and os.path.getmtime(dst) >= os.path.getmtime(src) and os.path.getsize(dst) == os.path.getsize(src):
        return False
    shutil.copy2(src, dst); return True


def gen(out):
    py = sys.executable
    if os.path.exists(os.path.join(ROOT, "tools/ue/interiors_spec.py")):
        run([py, "tools/ue/interiors_spec.py"])          # 실내 표(PR 15) → make_meshes 가 SM_Interiors.glb
    run([py, "tools/ue/make_meshes.py", WJ, out])
    run([py, "tools/ue/make_houses.py", WJ, out])
    run([py, "tools/ue/make_scenery.py", WJ, out])
    run([py, "tools/ue/make_scatter.py", WJ, out])


def meshes(src_dir):
    n = 0; miss = []
    for m in MESHES:
        p = os.path.join(src_dir, m + ".glb")
        if os.path.exists(p): n += copy(p, os.path.join(DATA, "mesh", m + ".glb"))
        else: miss.append(m)
    for t in TABLES:
        p = os.path.join(src_dir, t)
        if os.path.exists(p): copy(p, os.path.join(DATA, t))
    if os.path.exists(os.path.join(src_dir, "height.npy")): copy(os.path.join(src_dir, "height.npy"), os.path.join(DATA, "height.npy"))
    say("메시 %d 바뀜, 없음: %s" % (n, ", ".join(miss) or "-"))


def tables():
    for f in ("mat_plan.json", "fab_kits.json"):
        copy(os.path.join(ROOT, "tools/ue", f), os.path.join(DATA, f))
    src = open(os.path.join(ROOT, "tools/ue/ue_dress.py"), encoding="utf-8").read()
    i = src.index("DRESS = {")
    dress = ast.literal_eval(src[i + 8: src.index("\n}\n", i) + 2])
    json.dump(dress, open(os.path.join(DATA, "dress.json"), "w"), ensure_ascii=False, indent=0)
    # 장면표: 원본 docs/story/scenes_v10.json → game10/data/story/story.json, 같은 길 목록 → pace_paths.json
    run([sys.executable, "tools/ue/make_story.py"])
    run([sys.executable, "tools/ue/make_pace.py"])
    say("표: mat_plan·fab_kits·dress(%d)·story" % len(dress))


def doors():
    """tools/godot10/doors_table.py 의 DOORS 를 Godot 자리로(경첩 = 길 가운데에서 왼쪽으로 폭의 반)."""
    src = open(os.path.join(ROOT, "tools/godot10/doors_table.py"), encoding="utf-8").read()
    i = src.index("DOORS = {")
    D = ast.literal_eval(src[i + 8: src.index("\n}\n", i) + 2])
    W = json.load(open(WJ, encoding="utf-8"))
    P = {p["id"]: p["pts"] for p in W["paths"]}
    out = []
    for tag, (pid, k, wdt, hgt, oy, sticky, col) in D.items():
        if pid not in P: say("문 길 없음", tag, pid); continue
        a, b = P[pid][k], P[pid][k + 1]
        X, Y, Z = a[0] * 100, -a[1] * 100, a[2] * 100
        yaw = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))
        r = math.radians(yaw)
        HX, HY = X - (-math.sin(r)) * wdt / 2, Y - math.cos(r) * wdt / 2
        out.append({"tag": tag, "at": [HX / 100, Z / 100, HY / 100], "yaw": math.radians(-(yaw + 90)),
                    "w": wdt / 100, "h": hgt / 100, "open": oy, "sticky": sticky, "color": list(col)})
    json.dump(out, open(os.path.join(DATA, "doors.json"), "w"), indent=1)
    say("문 %d" % len(out))


def extras():
    """다른 가지(PR 6 소품·PR 15 실내·간판)가 ue/Asagiri/Import 에 둔 것이 있으면 가져옴."""
    for f in ("interiors_out.json", "props_v10.json"):
        for p in (os.path.join(IMP, f), os.path.join(ROOT, "assets/props_v10", f), os.path.join(ROOT, "tools/ue", f), os.path.join(ROOT, "docs/design/v10", f)):
            if os.path.exists(p): copy(p, os.path.join(DATA, f)); break
    sp = os.path.join(IMP, "signs_plan.json")
    if os.path.exists(sp):
        copy(sp, os.path.join(DATA, "signs/signs_plan.json"))
        for png in glob.glob(os.path.join(IMP, "signs", "*.png")):
            copy(png, os.path.join(DATA, "signs", os.path.basename(png)))


def audio(regen):
    out = os.path.join(DATA, "audio")
    have = os.path.isdir(os.path.join(out, "steps")) and os.path.exists(os.path.join(out, "fx/rain_light.wav"))
    if regen or not have:
        src = os.path.join(IMP, "audio")
        if not regen and os.path.isdir(os.path.join(src, "steps")):
            shutil.copytree(src, out, dirs_exist_ok=True)
        else:
            run([sys.executable, "tools/ue/make_audio.py"], {"ASA_AUDIO_OUT": out})
    n = len(glob.glob(os.path.join(out, "steps/*.ogg"))); f = len(glob.glob(os.path.join(out, "fx/*.wav")))
    say("소리: 발소리 %d, 효과 %d" % (n, f))


# ---------------------------------------------------------------- Fab
def _shrink(p):
    try:
        from PIL import Image
    except ImportError:
        return
    try:
        im = Image.open(p)
        if max(im.size) <= TEX_MAX: return
        s = TEX_MAX / max(im.size)
        im = im.resize((max(1, round(im.size[0] * s)), max(1, round(im.size[1] * s))), Image.LANCZOS)
        im.save(p)
    except Exception as e:
        say("줄이기 실패", os.path.basename(p), e)


def _scan_size(asset_dir):
    for j in glob.glob(os.path.join(asset_dir, "**", "*.json"), recursive=True):
        try: t = open(j, encoding="utf-8", errors="ignore").read()
        except Exception: continue
        m = re.search(r'"(?:physicalSize|scanArea|physical_size|size)"\s*:\s*"?\s*(\d+(?:\.\d+)?)\s*(?:m)?\s*[xX×]\s*(\d+(?:\.\d+)?)', t)
        if m: return max(float(m.group(1)), float(m.group(2)))
    return 2.0


def fab():
    if not os.path.isdir(FAB):
        say("FabLibrary 없음(%s) — Fab 건너뜀, 단색 재질로 돎" % FAB); return
    idx = {}; used = {}
    for g in sorted(glob.glob(os.path.join(FAB, "*", "*", "*.gltf"))):
        adir = os.path.dirname(os.path.dirname(g))
        base = re.sub(r"[^A-Za-z0-9]+", "_", os.path.basename(adir).rsplit("-", 1)[0]).strip("_")
        if adir in used: name = used[adir]
        else:
            name = base; k = 2
            while name in idx: name = "%s_%d" % (base, k); k += 1
            used[adir] = name
        sdir = os.path.dirname(g)
        ddir = os.path.join(DATA, "fab", name, os.path.basename(sdir))
        for f in glob.glob(os.path.join(sdir, "**", "*"), recursive=True):   # 텍스처는 Textures/ 밑에 있음
            rel = os.path.relpath(f, sdir)
            if os.path.isfile(f) and copy(f, os.path.join(ddir, rel)) and f.lower().endswith((".png", ".jpg", ".jpeg")):
                _shrink(os.path.join(ddir, rel))
        e = idx.setdefault(name, {"size_m": _scan_size(adir), "scenes": []})
        res = "res://" + os.path.relpath(os.path.join(ddir, os.path.basename(g)), ROOT)
        e["scenes"].append(res)
        try:
            gj = json.load(open(g, encoding="utf-8"))
            imgs = [im.get("uri", "") for im in gj.get("images", [])]
            tex = [t.get("source") for t in gj.get("textures", [])]
            for m in gj.get("materials", [])[:1]:
                pbr = m.get("pbrMetallicRoughness", {})
                for key, ref in (("B", pbr.get("baseColorTexture")), ("N", m.get("normalTexture")), ("ORM", pbr.get("metallicRoughnessTexture"))):
                    if ref and key not in e:
                        e[key] = "res://" + os.path.relpath(os.path.join(ddir, imgs[tex[ref["index"]]]), ROOT)
        except Exception as ex:
            say("gltf 읽기 실패", name, ex)
    json.dump(idx, open(os.path.join(DATA, "fab_index.json"), "w"), indent=1)
    say("Fab %d 폴더" % len(idx))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--gen", action="store_true", help="생성기부터 다시")
    ap.add_argument("--no-fab", action="store_true")
    ap.add_argument("--audio", action="store_true", help="소리 다시 만들기")
    ap.add_argument("--v11", action="store_true", help="v11 마을만(tools/plan11/run_v11.sh → data/v11/)")
    ap.add_argument("--fast", action="store_true", help="v11: 자료(tools/plan11/data, 가지에 커밋됨)는 그대로 두고 메시만(make_world11 + house_roofs, 약 3분)")
    a = ap.parse_args()
    if a.v11:
        out = os.path.join(DATA, "v11", "mesh"); os.makedirs(out, exist_ok=True)
        if a.fast:
            run([sys.executable, "tools/plan11/make_world11.py", "tools/plan11/data", out])
            run([sys.executable, "tools/plan11/house_roofs.py", "tools/plan11/data", out])
            run([sys.executable, "tools/plan11/finish11.py", "tools/plan11/data", out])
        else:
            run(["bash", "tools/plan11/run_v11.sh", out])
        copy(os.path.join(out, "world_v11.json"), os.path.join(DATA, "v11", "world_v11.json"))
        tables()
        say("v11 끝 → game10/data/v11/ (실행: godot --path . -- --world=v11)")
        return
    os.makedirs(DATA, exist_ok=True)
    src = IMP
    if a.gen:
        os.makedirs(IMP, exist_ok=True); gen(IMP)      # 언리얼과 같은 자리에 만들고 복사
    meshes(src)
    if a.gen or not os.path.exists(os.path.join(DATA, "rail", "rail.json")):   # 朝霧線 선로·기차·건널목(tools/rail)
        run([sys.executable, "tools/rail/make_rail.py", WJ, os.path.join(DATA, "rail")])
    tables()
    doors()
    extras()
    audio(a.audio)
    if not a.no_fab: fab()
    # 마감 구역(tools/finish): 블록아웃을 지우고 모서리 깎은 돌·데칼·풀 표를 data/finish/ 에
    run([sys.executable, "tools/finish/make_finish.py"])
    # 나무(tools/trees): 종·변형 glb + trees.json. 생성기가 바뀌었을 때만(약 1분)
    tj = os.path.join(DATA, "trees/trees.json")
    src_t = [os.path.join(ROOT, "tools/trees", f) for f in ("make_trees.py", "tex.py", "extra.json")]
    if a.gen or not os.path.exists(tj) or max(os.path.getmtime(f) for f in src_t if os.path.exists(f)) > os.path.getmtime(tj):
        run([sys.executable, "tools/trees/make_trees.py", os.path.join(DATA, "trees")])
    # 숨은 지하 비밀 공간(tools/secret): 땅 높이만 읽고 data/secret/ 에 따로
    run([sys.executable, "tools/secret/make_secret.py"])
    say("끝 → %s" % os.path.relpath(DATA, ROOT))


if __name__ == "__main__":
    main()
