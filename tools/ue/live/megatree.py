"""메가플랜트 큰 나무를 가볍게 세우기(켜 둔 에디터에서). cherry_tree.py 를 나무 종류 상관없이 쓰게 일반화한 것.

    TREE_NAME=Ginkgo TREE_AT="180,132" python3 tools/ue/uemcp.py py tools/ue/live/megatree.py
전제: 런처로 'Megaplants: <이름>'을 Asagiri 에 추가 → /Game/Megaplant_Library/Tree_<TREE>/
      (Tree_<TREE>_01/Tree_<TREE>_01_<V> = 줄기 스켈레탈, Instances/ = 가지·잔가지 메시). PVE 플러그인 켬.
하는 일:
 1) Instances 의 가지·잔가지(SK_·SKM_·Dead 빼고)를 /Game/Fab/_Trees/<TREE>/SM_* 로 복제, 나니트 끔.
 2) bake_cards.py 로 잔가지마다 그림 카드(T_*_Card, MI_*_Card) 굽기(이미 있으면 TREE_REBAKE=1 일 때만 다시).
 3) TREE_AT(설계 x,y m; z 는 땅으로 선 쏴서) 에 줄기(변형 TREE_VAR, 기본 A)를 TEST_<TREE> 로 놓고,
    줄기 뼈 끝마다 카드 +자 두 장을 폴리지 인스턴스로(나무마다 FT_Card_<TREE>_* 따로라 다시 돌리면 그 나무만 새로).
잎 부분은 나무 한 그루에 수천 삼각형. 줄기는 스켈레탈 메시 그대로(바람은 아직 없음).
"""
import os, json, random, unreal
EAL = unreal.EditorAssetLibrary
AT = unreal.AssetToolsHelpers.get_asset_tools()
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
TREE = os.environ.get("TREE_NAME", "Yoshino_Cherry")
VAR = os.environ.get("TREE_VAR", "A")
AT_XY = [float(v) for v in os.environ.get("TREE_AT", "168,132.1").split(",")]
# 잎색 맞춤(색 빼기 정도, 곱할 색). 메가플랜트 잎 재질이 PVE 값 없이 찍히면 허옇게 나오는 나무만.
TINT = {"Japanese_Cypress": (1.0, (0.30, 0.42, 0.20)), "Ginkgo": (0.8, (0.55, 0.75, 0.30)),
        "Giant_Bamboo": (0.8, (0.50, 0.68, 0.30)), "Japanese_Medlar": (0.9, (0.35, 0.50, 0.22))}
# 키 맞춤(줄기 배율). 일본 주택가 흔한 크기: 마당 나무 3~5 m, 공원·학교 벚나무 7~9 m, 편백 8~10 m.
# 메가플랜트 원본 키: 벚나무 약 7 m, 편백 약 28 m → 0.32 로 약 9 m. TREE_SCALE 로 덮어씀.
SCALE = {"Japanese_Cypress": 0.32}
SC = float(os.environ.get("TREE_SCALE", SCALE.get(TREE, 1.0)))
PER = int(os.environ.get("TREE_PER", "2"))              # 뼈 끝마다 카드 잔가지 개수
SRC = "/Game/Megaplant_Library/Tree_%s/" % TREE
DST = "/Game/Fab/_Trees/%s/" % TREE
GROUND = ("SM_Terrain", "SM_Paths", "SM_Walls")

# 1) 가지·잔가지 복제 + 나니트 끔
parts = []
for p in sorted(EAL.list_assets(SRC + "Instances", recursive=False, include_folder=False)):
    n = p.split("/")[-1].split(".")[0]
    if n.startswith(("SK_", "SKM_")) or "Dead" in n or "Decoration" in n: continue   # 솔방울 등 장식은 빼고
    if str(EAL.find_asset_data(p).asset_class_path.asset_name) != "StaticMesh": continue
    d = DST + "SM_" + n
    if not EAL.does_asset_exist(d): EAL.duplicate_asset(p, d)
    m = EAL.load_asset(d)
    ns = m.get_editor_property("nanite_settings")
    if ns.enabled:
        ns.enabled = False; m.set_editor_property("nanite_settings", ns); EAL.save_loaded_asset(m)
    parts.append(m)
print("[tree]", TREE, "parts", [m.get_name() for m in parts])

# 2) 카드 굽기
cj_path = os.path.join(ROOT, "ue/Asagiri/Saved/cards", DST.strip("/").replace("/", "_") + ".json")
CJ = json.load(open(cj_path)) if os.path.exists(cj_path) else {}
if os.environ.get("TREE_REBAKE") or any(m.get_name() not in CJ for m in parts):
    os.environ["TREE_CARDS"] = DST[:-1]
    bk = os.path.join(os.path.dirname(os.path.abspath(__file__)), "bake_cards.py")
    exec(compile(open(bk).read(), bk, "exec"), {"__file__": bk, "__name__": "__main__"})
CJ = json.load(open(cj_path))
if TREE in TINT:
    dsat, tint = TINT[TREE]
    MEL = unreal.MaterialEditingLibrary
    for nm, cj in CJ.items():
        mi = EAL.load_asset(cj["mi"])
        MEL.set_material_instance_scalar_parameter_value(mi, "Desat", dsat)
        MEL.set_material_instance_vector_parameter_value(mi, "Tint", unreal.LinearColor(*tint, 1))
        EAL.save_loaded_asset(mi)


# 3) 줄기 놓기
def ground_z(x, y):
    a = unreal.Vector(x * 100, -y * 100, 20000); b = unreal.Vector(x * 100, -y * 100, -5000)
    hit = unreal.SystemLibrary.line_trace_single(world, a, b, unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [], unreal.DrawDebugTrace.NONE, True)
    if not hit: return 0.0
    t = hit.to_tuple()
    act = next((v for v in t if isinstance(v, unreal.Actor)), None)
    z = next(v for v in t if isinstance(v, unreal.Vector)).z
    if act is not None and act.get_actor_label() not in GROUND: print("[tree] 땅 아닌 곳에 맞음:", act.get_actor_label())
    return z


# 자리: TREE_SITES='[[x, y, 배율, "이름"], ...]'(여러 그루, live/features.py 가 씀) 또는 TREE_AT 한 그루(TEST_<나무>)
SITES = json.loads(os.environ["TREE_SITES"]) if os.environ.get("TREE_SITES") else [[AT_XY[0], AT_XY[1], SC, "TEST_" + TREE]]
labels = {s_[3] for s_ in SITES}
for a in eas.get_all_level_actors():
    l = a.get_actor_label()
    if l in labels or l.startswith("TREE_" + TREE + "_") or l == "TEST_" + TREE: eas.destroy_actor(a)
sk = EAL.load_asset(SRC + "Tree_%s_01/Tree_%s_01_%s" % (TREE, TREE, VAR))
ACTS = []
for x, y, sc, label in SITES:
    loc = unreal.Vector(x * 100, -y * 100, ground_z(x, y) - 5)
    act = eas.spawn_actor_from_class(unreal.SkeletalMeshActor, loc, unreal.Rotator(0, 0, random.Random(label).uniform(0, 360)))
    act.set_actor_label(label); act.set_folder_path("Trees")
    c = act.skeletal_mesh_component
    c.set_skinned_asset_and_update(sk)
    act.set_actor_scale3d(unreal.Vector(sc, sc, sc))
    ACTS.append((act, sc))

# 4) 뼈 끝마다 카드
rng = random.Random(7)
plane = EAL.load_asset("/Engine/BasicShapes/Plane")
FT = {}
for m in parts:
    nm = m.get_name()
    if nm not in CJ: continue
    fn = "FT_Card_" + nm
    ft = EAL.load_asset(DST + fn) if EAL.does_asset_exist(DST + fn) else AT.create_asset(fn, DST[:-1], unreal.FoliageType_InstancedStaticMesh, unreal.FoliageType_InstancedStaticMeshFactory())
    ft.set_editor_property("mesh", plane)
    ft.set_editor_property("override_materials", [EAL.load_asset(CJ[nm]["mi"])])
    ft.set_editor_property("cast_shadow", True)
    ft.set_editor_property("cull_distance", unreal.Int32Interval(min=0, max=30000))
    ft.set_editor_property("collision_with_world", False)
    bi = ft.get_editor_property("body_instance"); bi.set_editor_property("collision_enabled", unreal.CollisionEnabled.NO_COLLISION); ft.set_editor_property("body_instance", bi)
    EAL.save_loaded_asset(ft)
    unreal.InstancedFoliageActor.remove_all_instances(world, ft)
    FT[nm] = ft
keys = sorted(FT)
B = {}
tips = 0
for act, SC in ACTS:
    c = act.skeletal_mesh_component
    names = [c.get_bone_name(i) for i in range(c.get_num_bones())]
    par = {str(b): c.get_parent_bone(b) for b in names}
    haskid = set(str(p) for p in par.values())
    base = act.get_actor_location()
    # 뼈 끝이 적은 나무(은행·대나무·비파: 뼈가 굵은 가지까지만)는 중간 뼈에도 붙여 잎 덩어리를 채움
    leaf_only = sum(1 for b in par if b not in haskid) >= 250
    for b in par:
        if leaf_only and b in haskid: continue
        if par[b] is None or str(par[b]) == "None": continue
        pos = c.get_socket_location(b); pp = c.get_socket_location(par[b])
        if pos.z - base.z < 200 * min(1.0, SC * 1.5): continue
        d = pos - pp
        if d.length() < 1: continue
        tips += 1
        rot = unreal.MathLibrary.make_rot_from_z(d.normal())
        for k in range(PER):
            nm = rng.choice(keys); cj = CJ[nm]
            jit = unreal.Rotator(rng.uniform(-25, 25), rng.uniform(-25, 25), rng.uniform(0, 360))
            s = rng.uniform(0.9, 1.3) * SC ** 0.6        # 작게 줄인 나무는 카드를 덜 줄여 잎이 듬성해지지 않게
            T = unreal.Transform(pp + d * rng.uniform(0.4, 1.0), unreal.MathLibrary.compose_rotators(jit, rot), unreal.Vector(s, s, s))
            S = cj["S"] / 100.0
            for L in (unreal.Transform(unreal.Vector(cj["cx"], cj["cy"], cj["cz"]), unreal.Rotator(90, 0, 0), unreal.Vector(S, S, 1)),
                      unreal.Transform(unreal.Vector(-cj["cy"], cj["cx"], cj["cz"]), unreal.Rotator(90, 0, 90), unreal.Vector(S, S, 1))):
                B.setdefault(nm, []).append(unreal.MathLibrary.compose_transforms(L, T))
n = 0
for nm, tr in B.items():
    unreal.InstancedFoliageActor.add_instances(world, FT[nm], tr); n += len(tr)
print("[tree]", TREE, VAR, "trees", len(ACTS), "tips", tips, "cards", n, "≈ tris", n * 2, "at", [(s_[0], s_[1], s_[2]) for s_ in SITES])
