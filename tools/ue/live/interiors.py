"""실내 세트(지학실·암실·방공호)를 켜 둔 에디터에 짓기 — 표는 tools/ue/interiors.json.

    python3 tools/ue/uemcp.py py tools/ue/live/interiors.py        (다시 돌리면 SET_* 액터를 지우고 새로 지음)
- 바닥·벽·천장은 엔진 큐브를 2 m 안팎 타일로 깔아 Fab 표면 재질(타일당 한 장)이 늘어나지 않게.
- 창 벽(win): 창 소품(school_window) 자리만 비움. 문(doors): 벽에 구멍.
- 소품: PR 6 장면 소품 표의 rooms(방 기준 배치). PROPS_DIR 로 그 표 폴더를 줄 수 있음(기본 assets/props_v10).
- 불빛: 방마다 그림자 없는 점광 하나(암실은 붉은 안전등).
"""
import os, json, math, glob, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
CFG = json.load(open(os.path.join(ROOT, "tools/ue/interiors.json")))
EAL = unreal.EditorAssetLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools(); MEL = unreal.MaterialEditingLibrary
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
for a in eas.get_all_level_actors():
    if a.get_actor_label().startswith("SET_"): eas.destroy_actor(a)
CUBE = EAL.load_asset("/Engine/BasicShapes/Cube.Cube")

def fab(name):
    f = glob.glob(os.path.join(ROOT, "ue/Asagiri/Content/Fab", name, "*", "Materials", "MI_*.uasset"))
    if not f: return None
    rel = f[0].split("/Content/")[1][:-7]
    return EAL.load_asset("/Game/" + rel)
def flat(name, rgb):
    p = "/Game/Asa/MI_Set_" + name
    mi = EAL.load_asset(p) if EAL.does_asset_exist(p) else AT.create_asset("MI_Set_" + name, "/Game/Asa", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mi.set_editor_property("parent", EAL.load_asset("/Engine/BasicShapes/BasicShapeMaterial"))
    MEL.set_material_instance_vector_parameter_value(mi, "Color", unreal.LinearColor(*rgb, 1)); EAL.save_loaded_asset(mi); return mi
MAT = {"dark": flat("dark", (0.025, 0.025, 0.028)), "frame": flat("frame", (0.42, 0.44, 0.43)), "board": flat("board", (0.05, 0.12, 0.08)),
       "ceil": flat("ceil", (0.75, 0.75, 0.72)), "door": flat("door", (0.35, 0.3, 0.25))}
def mat(k): return MAT.get(k) or fab(k) or MAT["ceil"]

N = [0]
def U(x, y, z): return unreal.Vector(x * 100, -y * 100, z * 100)
def box(set_, x0, x1, y0, y1, z0, z1, m, tile=2.0):
    """설계 m 상자 → 큐브 타일(가로세로 tile m 안팎)."""
    nx = max(1, round((x1 - x0) / tile)); ny = max(1, round((y1 - y0) / tile)); nz = max(1, round((z1 - z0) / tile))
    if (x1 - x0) < 0.4: nx = 1
    if (y1 - y0) < 0.4: ny = 1
    if (z1 - z0) < 0.4: nz = 1
    for i in range(nx):
        for j in range(ny):
            for k in range(nz):
                a0, a1 = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx
                b0, b1 = y0 + (y1 - y0) * j / ny, y0 + (y1 - y0) * (j + 1) / ny
                c0, c1 = z0 + (z1 - z0) * k / nz, z0 + (z1 - z0) * (k + 1) / nz
                a = eas.spawn_actor_from_object(CUBE, U((a0 + a1) / 2, (b0 + b1) / 2, (c0 + c1) / 2))
                a.set_actor_scale3d(unreal.Vector(a1 - a0, b1 - b0, c1 - c0))
                c = a.get_component_by_class(unreal.StaticMeshComponent); c.set_material(0, m)
                N[0] += 1; a.set_actor_label("SET_%s_%d" % (set_, N[0])); a.set_folder_path("Sets/" + set_)
                a.tags = [unreal.Name("set:" + set_)]

T = 0.15   # 벽 두께
PDIR = os.environ.get("PROPS_DIR", os.path.join(ROOT, "assets/props_v10"))
PROOMS = json.load(open(os.path.join(PDIR, "props_v10.json"))).get("rooms", {}) if os.path.exists(os.path.join(PDIR, "props_v10.json")) else {}
def L2D(r, x, y):
    """방 좌표(m) → 설계 m."""
    cx, cy, _ = r["center"]; t = math.radians(r["theta"])
    return cx + x * math.cos(t) - y * math.sin(t), cy + x * math.sin(t) + y * math.cos(t)
def lbox(name, r, x0, x1, y0, y1, z0, z1, m, tile=2.0):
    """방 좌표 상자 → 설계 상자(theta 는 90° 배수만)."""
    (ax, ay), (bx, by) = L2D(r, x0, y0), L2D(r, x1, y1)
    box(name, min(ax, bx), max(ax, bx), min(ay, by), max(ay, by), z0, z1, m, tile)

for name, r in CFG["rooms"].items():
    W2, D2, h = r["size"][0] / 2, r["size"][1] / 2, r["size"][2]; z = r["center"][2]
    W, F = mat(r["wall"]), mat(r["floor"])
    lbox(name, r, -W2 - T, W2 + T, -D2 - T, D2 + T, z - 0.2, z, F)                                     # 바닥
    lbox(name, r, -W2 - T, W2 + T, -D2 - T, D2 + T, z + h, z + h + 0.2, MAT["dark"] if r["wall"] == "dark" else MAT["ceil"])
    doors = {}
    for side, c, w in r.get("doors", []): doors.setdefault(side, []).append((c, w))
    win = r.get("win") or {}
    for side in ("x0", "x1", "y0", "y1"):
        along_x = side in ("y0", "y1")
        lo, hi = (-W2 - T, W2 + T) if along_x else (-D2, D2)
        fixed = {"x0": -W2, "x1": W2, "y0": -D2, "y1": D2}[side]
        f0, f1 = (fixed - T, fixed) if side in ("x0", "y0") else (fixed, fixed + T)
        def seg(a, b, za, zb, m=W):
            if b - a < 0.02 or zb - za < 0.02: return
            if along_x: lbox(name, r, a, b, f0, f1, za, zb, m, tile=4.0)
            else: lbox(name, r, f0, f1, a, b, za, zb, m, tile=4.0)
        if win.get("side") == side:                                  # 창 벽: 창(소품 school_window) 자리만 비움
            hw = win["half"]
            seg(lo, -hw, z, z + h); seg(hw, hi, z, z + h)
            seg(-hw, hw, z, z + win["z0"]); seg(-hw, hw, z + win["z1"], z + h)
            continue
        p = lo
        for a, b in sorted((c - w / 2, c + w / 2) for c, w in doors.get(side, [])):
            seg(p, a, z, z + h); seg(a, b, z + 2.05, z + h); p = b
        seg(p, hi, z, z + h)
    lr, lg, lb, li = r["light"]
    cx, cy = L2D(r, 0, 0)
    l = eas.spawn_actor_from_class(unreal.PointLight, U(cx, cy, z + h - 0.3))
    lc = l.get_component_by_class(unreal.PointLightComponent)
    lc.set_editor_property("intensity", li); lc.set_editor_property("light_color", unreal.Color(r=int(lr * 255), g=int(lg * 255), b=int(lb * 255), a=255))
    lc.set_editor_property("attenuation_radius", max(W2, D2) * 200); lc.set_editor_property("cast_shadows", False)
    l.set_actor_label("SET_%s_light" % name); l.set_folder_path("Sets/" + name); l.tags = [unreal.Name("set:" + name)]

# 소품: PR 6 방 배치(rooms[*].items: 방 좌표 x, y, z(m), yaw(앞면, 0 = 방 -y 쪽을 봄))
def prop_mesh(n):
    for p in EAL.list_assets("/Game/Props/SM_P_" + n, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh): return a
cnt = 0
for name, r in CFG["rooms"].items():
    for i, it in enumerate(PROOMS.get(r["props"], {}).get("items", [])):
        n = it["prop"]; mesh = prop_mesh(n)
        if not mesh: print("no prop", n); continue
        x, y = L2D(r, it["x"], it["y"])
        a = eas.spawn_actor_from_object(mesh, U(x, y, r["center"][2] + it["z"]), unreal.Rotator(roll=0.0, pitch=0.0, yaw=-r["theta"] - it["yaw"]))
        a.set_actor_label("SET_%s_p_%s_%d" % (name, n, i)); a.set_folder_path("Sets/" + name)
        tags = ["set:" + name, "prop:" + ("umbrella_c7" if n == "umbrella_vinyl_closed" else n)]   # 투명 우산은 끝 장(2036)만
        a.tags = [unreal.Name(t) for t in tags]; cnt += 1
unreal.EditorLevelLibrary.save_current_level()
print("sets", N[0], "props", cnt)
open(unreal.Paths.project_saved_dir() + "interiors.txt", "w").write("ok %d %d" % (N[0], cnt))
