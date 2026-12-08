"""큰 나무 시험: 메가플랜트 요시노 벚나무를 포워드·나니트 없이 보이게(켜 둔 에디터에서).

    python3 tools/ue/uemcp.py py tools/ue/live/cherry_tree.py
전제: 런처로 'Megaplants: Yoshino Cherry'를 Asagiri 프로젝트에 추가(/Game/Megaplant_Library, 455 MB),
      Asagiri.uproject 에 ProceduralVegetationEditor 플러그인 켬, 맵에 줄기 TEST_Cherry_A(SkeletalMeshActor,
      Tree_Yoshino_Cherry_01_A) 를 놓아 둠.
왜 이렇게: PVE 의 '일반 메시로 내보내기'는 잎을 전부 한 메시로 합치다 8 GB 맥에서 메모리가 넘쳐 에디터가 두 번 죽음.
      미리 만들어 온 줄기(스켈레탈)는 잘 보이고, 잎은 나니트 어셈블리라 이 프로젝트에선 안 보임.
      → 잔가지·가지 메시를 복제해 나니트 끄고 줄인 뒤(잎 카드가 따로따로라 3천 삼각형 아래로는 안 줄어듦),
        줄기 뼈의 끝(423곳)마다 그 뼈 방향으로 폴리지 인스턴스로 붙임. 진짜 잔가지는 끝마다 2개면 약 230만 삼각형이라 무거움
        → 기본(TREE_MODE=cards)은 bake_cards.py 로 구운 그림 판 2장(+자)을 대신 붙임: 약 2,400 삼각형.
        TREE_MODE=mesh 면 진짜 잔가지를 끝의 TREE_KEEP(기본 0.8) 비율에 1개씩(약 90만).
"""
import os, json, unreal, random
EAL = unreal.EditorAssetLibrary
SMS = unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem)
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
AT = unreal.AssetToolsHelpers.get_asset_tools()
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
DST = "/Game/Fab/_Trees/Yoshino_Cherry/"
CAP = 800
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
FLIP = float(os.environ.get("TREE_FLIP", "90"))                    # 판 세우는 roll(그림이 거꾸로면 -90)
KEEP = float(__import__("os").environ.get("TREE_KEEP", "0.8"))   # 뼈 끝 중 잔가지를 붙일 비율
CARDS = os.environ.get("TREE_MODE", "cards") == "cards"            # cards: 잔가지 대신 구운 그림 판 2장(+자), mesh: 진짜 잔가지
PER = 2 if CARDS else 1                                            # 끝마다 붙일 개수
BR = 0.35                                                         # 그중 가지(크고 삼각형 대비 덮는 부피 큼) 비율
fts = []
for p in sorted(EAL.list_assets(DST, recursive=False, include_folder=False)):
    m = EAL.load_asset(p)
    if not isinstance(m, unreal.StaticMesh) or not m.get_name().startswith("SM_Cherry_"): continue
    t = m.get_num_triangles(0)
    if t > CAP:
        SMS.remove_lods(m)
        o = unreal.StaticMeshReductionOptions(); o.auto_compute_lod_screen_size = True; rs = []
        for pct in (CAP * 0.9 / t, 0.5, 0.3):
            r = unreal.StaticMeshReductionSettings(); r.percent_triangles = pct; r.screen_size = 1.0; rs.append(r)
        o.reduction_settings = rs; SMS.set_lods(m, o)
        EAL.save_loaded_asset(m)
    print(m.get_name(), t, "->", m.get_num_triangles(0))
    name = "FT_" + m.get_name()
    ft = EAL.load_asset(DST + name) if EAL.does_asset_exist(DST + name) else AT.create_asset(name, DST[:-1], unreal.FoliageType_InstancedStaticMesh, unreal.FoliageType_InstancedStaticMeshFactory())
    ft.set_editor_property("mesh", m); ft.set_editor_property("cast_shadow", True)
    ft.set_editor_property("cull_distance", unreal.Int32Interval(min=0, max=20000))
    ft.set_editor_property("collision_with_world", False)
    bi = ft.get_editor_property("body_instance"); bi.set_editor_property("collision_enabled", unreal.CollisionEnabled.NO_COLLISION); ft.set_editor_property("body_instance", bi)
    EAL.save_loaded_asset(ft); fts.append(ft)
    unreal.InstancedFoliageActor.remove_all_instances(world, ft)

act = [a for a in eas.get_all_level_actors() if a.get_actor_label() == "TEST_Cherry_A"][0]
c = act.skeletal_mesh_component
names = [c.get_bone_name(i) for i in range(c.get_num_bones())]
par = {str(b): c.get_parent_bone(b) for b in names}
haskid = set(str(p) for p in par.values())
base = act.get_actor_location()
rng = random.Random(7)
tw = [f for f in fts if "Twig" in f.get_name()]; br = [f for f in fts if "Branch" in f.get_name()]
B = {}
n = 0
for b in par:
    if b in haskid: continue
    pos = c.get_socket_location(b); pp = c.get_socket_location(par[b])
    if pos.z - base.z < 250: continue                 # 줄기 밑동 쪽 끝은 건너뜀
    d = pos - pp
    if d.length() < 1: continue
    rot = unreal.MathLibrary.make_rot_from_z(d.normal())
    rot = unreal.Rotator(rot.roll, rot.pitch, rot.yaw)
    if rng.random() > KEEP: continue
    for k in range(PER):
        f = rng.choice(br if rng.random() < BR else tw)
        jit = unreal.Rotator(rng.uniform(-25, 25), rng.uniform(-25, 25), rng.uniform(0, 360))
        r = unreal.MathLibrary.compose_rotators(jit, rot)
        s = rng.uniform(0.9, 1.3)
        B.setdefault(f.get_name(), (f, []))[1].append(unreal.Transform(pp + d * rng.uniform(0.4, 1.0), r, unreal.Vector(s, s, s)))
        n += 1
if CARDS:
    # 잔가지 하나 = 엔진 기본 판(100x100, 법선 +Z) 두 장. 판을 세워(roll 90: 판 Y → 잔가지 Z) 찍은 그림 크기 S 로 키우고
    # 그림 가운데(cx,cz)에 둠. 두 번째 장은 잔가지 Z 축으로 90도 돌림. 결과 = 판 local → 잔가지 transform.
    CJ = json.load(open(os.path.join(ROOT, "ue/Asagiri/Saved/cards", DST.strip("/").replace("/", "_") + ".json")))
    plane = EAL.load_asset("/Engine/BasicShapes/Plane")
    CB = {}
    for name, (f, tr) in B.items():
        mn = f.get_editor_property("mesh").get_name(); cj = CJ[mn]
        cft_name = "FT_Card_" + mn
        cft = EAL.load_asset(DST + cft_name) if EAL.does_asset_exist(DST + cft_name) else AT.create_asset(cft_name, DST[:-1], unreal.FoliageType_InstancedStaticMesh, unreal.FoliageType_InstancedStaticMeshFactory())
        cft.set_editor_property("mesh", plane)
        cft.set_editor_property("override_materials", [EAL.load_asset(cj["mi"])])
        cft.set_editor_property("cast_shadow", True)
        cft.set_editor_property("cull_distance", unreal.Int32Interval(min=0, max=30000))
        cft.set_editor_property("collision_with_world", False)
        bi = cft.get_editor_property("body_instance"); bi.set_editor_property("collision_enabled", unreal.CollisionEnabled.NO_COLLISION); cft.set_editor_property("body_instance", bi)
        EAL.save_loaded_asset(cft)
        unreal.InstancedFoliageActor.remove_all_instances(world, f)
        unreal.InstancedFoliageActor.remove_all_instances(world, cft)
        S = cj["S"] / 100.0
        locs = [unreal.Transform(unreal.Vector(cj["cx"], cj["cy"], cj["cz"]), unreal.Rotator(FLIP, 0, 0), unreal.Vector(S, S, 1)),
                unreal.Transform(unreal.Vector(-cj["cy"], cj["cx"], cj["cz"]), unreal.Rotator(FLIP, 0, 90), unreal.Vector(S, S, 1))]
        CB[cft_name] = (cft, [unreal.MathLibrary.compose_transforms(L, t) for t in tr for L in locs])
    for name, (f, tr) in CB.items(): unreal.InstancedFoliageActor.add_instances(world, f, tr)
    print("crown cards", sum(len(v[1]) for v in CB.values()), "planes =", 2 * sum(len(v[1]) for v in CB.values()), "tris")
else:
    for name, (f, tr) in B.items(): unreal.InstancedFoliageActor.add_instances(world, f, tr)
    print("crown instances", n)
