"""scatter.json(make_scatter.py) 자리에 Fab 식물·바위를 폴리지로 깔기(켜 둔 에디터에서).

    python3 tools/ue/make_scatter.py
    python3 tools/ue/uemcp.py py tools/ue/live/scatter.py
환경변수: SCATTER_ONLY="fern,boulder"(그 종류만), SCATTER_MAX=200(앞에서 N개만, 시험용), SCATTER_CLEAR=1(지우기만)
- 종류(kit)마다 변형 메시(VarA…)별 폴리지 타입 FT_<메시>(/Game/Fab/_Foliage)을 만들고, 다시 돌리면 그 타입 인스턴스를 다 지우고 새로 깜.
- 높이: 위(z_hint+4 m)에서 아래(-6 m)로 선을 쏴 처음 맞은 곳이 땅(SM_Terrain·SM_Paths·SM_Walls)일 때만. 집·건물 지붕에 맞으면 버림.
- 무거운 변형(삼각형 MAX_TRI 초과)은 안 씀. 풀은 컬링 거리 CULL(cm) 밖에서 숨김.
"""
import os, json, math, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EAL = unreal.EditorAssetLibrary
AT = unreal.AssetToolsHelpers.get_asset_tools()
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
KITS = {"fern": "Fern", "grass_clump": "Grass_Clumps", "grass_tundra": "Tundra_Grass", "weeds_curb": "Curbside_Weeds",
        "weeds": "Weeds", "bilberry": "Bilberry", "shrub_dead": "Dead_Shrubs", "ivy": "English_Ivy", "boulder": "Japanese_Mossy_Boulder"}
MAX_TRI = 5000
CULL = {"boulder": 0, "bilberry": 6000, "shrub_dead": 6000}     # 0 = 안 숨김, 나머지 기본 4000
GROUND = ("SM_Terrain", "SM_Paths", "SM_Walls")
FT_DIR = "/Game/Fab/_Foliage"


def variants(folder):
    out = []
    for p in EAL.list_assets("/Game/Fab/" + folder, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh) and "_LOD" not in a.get_name() and "_Ivy" not in a.get_name() \
                and a.get_num_triangles(0) <= MAX_TRI:
            out.append(a)
    return sorted(out, key=lambda m: m.get_name())


def ftype(kit, mesh):
    name = "FT_" + mesh.get_name()
    p = FT_DIR + "/" + name
    ft = EAL.load_asset(p) if EAL.does_asset_exist(p) else AT.create_asset(name, FT_DIR, unreal.FoliageType_InstancedStaticMesh, unreal.FoliageType_InstancedStaticMeshFactory())
    ft.set_editor_property("mesh", mesh)
    c = CULL.get(kit, 4000)
    ft.set_editor_property("cull_distance", unreal.Int32Interval(min=0, max=c))
    ft.set_editor_property("cast_shadow", kit in ("boulder", "bilberry", "shrub_dead"))
    if kit != "boulder":
        ft.set_editor_property("collision_with_world", False)
        bi = ft.get_editor_property("body_instance"); bi.set_editor_property("collision_enabled", unreal.CollisionEnabled.NO_COLLISION)
        ft.set_editor_property("body_instance", bi)
    EAL.save_loaded_asset(ft)
    return ft


def ground_z(x, y, zh):
    a = unreal.Vector(x * 100, -y * 100, (zh + 4) * 100); b = unreal.Vector(x * 100, -y * 100, (zh - 6) * 100)
    hit = unreal.SystemLibrary.line_trace_single(world, a, b, unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    if not hit: return None
    t = hit.to_tuple()
    act = next((v for v in t if isinstance(v, unreal.Actor)), None)
    if act is None or act.get_actor_label() not in GROUND: return None
    return next(v for v in t if isinstance(v, unreal.Vector)).z   # 맞은 곳(선 추적은 location = impact_point)


only = [k for k in os.environ.get("SCATTER_ONLY", "").split(",") if k]
items = json.load(open(os.path.join(ROOT, "ue/Asagiri/Import/scatter.json")))["items"]
if only: items = [r for r in items if r[0] in only]
if os.environ.get("SCATTER_MAX"): items = items[:int(os.environ["SCATTER_MAX"])]

FT = {}
for kit, folder in KITS.items():
    if only and kit not in only: continue
    FT[kit] = [ftype(kit, m) for m in variants(folder)]
    for ft in FT[kit]: unreal.InstancedFoliageActor.remove_all_instances(world, ft)
if os.environ.get("SCATTER_CLEAR"):
    print("[scatter] cleared", list(FT))
else:

    buckets, skipped = {}, 0
    for kit, x, y, zh, yaw, sc, var, why in items:
        fts = FT.get(kit)
        if not fts: continue
        z = ground_z(x, y, zh)
        if z is None: skipped += 1; continue
        ft = fts[var % len(fts)]
        s = sc * (1.0 if kit != "boulder" else 1.0)
        buckets.setdefault(ft.get_name(), (ft, []))[1].append(
            unreal.Transform(unreal.Vector(x * 100, -y * 100, z - (3 if kit == "boulder" else 1)), unreal.Rotator(0, 0, yaw), unreal.Vector(s, s, s)))
    n = 0
    for name, (ft, tr) in buckets.items():
        unreal.InstancedFoliageActor.add_instances(world, ft, tr); n += len(tr)
    print("[scatter] placed", n, "skipped", skipped, "types", len(buckets))
