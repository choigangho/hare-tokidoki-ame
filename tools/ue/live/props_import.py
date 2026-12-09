"""장면 소품(assets/props_v10/*.glb, make_props.py 가 만듦)을 켜 둔 에디터로 가져와 배치표대로 놓기.

    python3 tools/ue/uemcp.py py tools/ue/live/props_import.py                      # 전부 가져오기 + 배치
    PROPS_ONLY="postbox_round,vending_machine" python3 tools/ue/uemcp.py py tools/ue/live/props_import.py
    PROPS_PLACE=0 …   # 가져오기만(배치 안 함)
    PROPS_ROOM=jigaku PROPS_ROOM_AT="21000,-5800,1580,0" …   # 방 세트(jigaku·junbi·bunker)를 방 원점(언리얼 cm)·방 yaw 기준으로 놓기
                                                              # (이때는 그 방 소품만 가져오고 길가 배치는 안 함)

- /Game/Props/SM_P_<이름>/ 에 메시·재질·그림. 나니트 끔(포워드 렌더링, LOWSPEC.md).
- 배치: assets/props_v10/props_v10.json 의 place. 액터 이름 P_<소품>_<장면>_<n>, 폴더 Props/<장 번호>,
  태그 scene:<id>, prop:<이름> → 게임 쪽에서 장면(2026/2036)에 따라 켜고 끄기. 다시 돌리면 같은 이름 액터를 옮김(새로 안 늘림).
- 좌표는 지도에서 계산한 대략값. 땅 높이는 아래로 선 쏴서 맞춤(PROPS_SNAP=0 이면 안 맞춤, 실내 소품은 안 맞춤).
"""
import os, json, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
DIR = os.path.join(ROOT, "assets/props_v10")
MAN = json.load(open(os.path.join(DIR, "props_v10.json")))
ONLY = [s for s in os.environ.get("PROPS_ONLY", "").split(",") if s]
PLACE = os.environ.get("PROPS_PLACE", "1") != "0"
SNAP = os.environ.get("PROPS_SNAP", "1") != "0"
NOSNAP = {"kiriya_counter", "kiriya_ledger", "door_bell", "padlock_new", "paper_kyugyo", "paper_urimono", "paper_tenant",
          "wedding_frame_easel", "board_window_inner", "board_kaitai", "board_plain", "kakigori_flag", "banner_school", "umbrella_vinyl_closed",
          "denchu", "denchu_trans", "denchu_lamp", "street_wires", "hydrant_lid",
          "pole_guy", "pole_guy_short", "pole_strut", "pole_switch", "pole_telecom"}   # 전봇대는 전선 높이와 맞춰야 해서 길 높이 그대로
EAL = unreal.EditorAssetLibrary
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
ROOM = os.environ.get("PROPS_ROOM", "")
if ROOM:
    ONLY = sorted({i["prop"] for i in MAN["rooms"][ROOM]["items"]})
names = [n for n in MAN["props"] if not ONLY or n in ONLY]

tasks = []
for n in names:
    t = unreal.AssetImportTask(); t.filename = os.path.join(DIR, "SM_P_%s.glb" % n)
    t.destination_path = "/Game/Props/SM_P_" + n; t.automated = True; t.replace_existing = True; t.save = True
    tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)

mesh_of = {}
for n in names:
    for p in EAL.list_assets("/Game/Props/SM_P_" + n, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh):
            ns = a.get_editor_property("nanite_settings"); ns.enabled = False; a.set_editor_property("nanite_settings", ns)
            EAL.save_loaded_asset(a); mesh_of[n] = a; break
    print("prop", n, "ok" if n in mesh_of else "NO MESH")

if ROOM:
    import math
    X0, Y0, Z0, PSI = [float(v) for v in os.environ["PROPS_ROOM_AT"].split(",")]
    c, sn = math.cos(math.radians(PSI)), math.sin(math.radians(PSI))
    acts = {a.get_actor_label(): a for a in eas.get_all_level_actors()}
    count = {}
    for it in MAN["rooms"][ROOM]["items"]:
        n = it["prop"]
        if n not in mesh_of: continue
        k = count.get(n, 0); count[n] = k + 1
        label = "R_%s_%s_%d" % (ROOM, n, k)
        lx, ly = it["x"] * 100.0, -it["y"] * 100.0                       # 방 좌표(m) → 방 안 언리얼 cm
        loc = unreal.Vector(X0 + lx * c - ly * sn, Y0 + lx * sn + ly * c, Z0 + it["z"] * 100.0)
        rot = unreal.Rotator(roll=0.0, pitch=0.0, yaw=PSI - it["yaw"])
        a = acts.get(label)
        if a is None:
            a = eas.spawn_actor_from_object(mesh_of[n], loc, rot); a.set_actor_label(label)
        else:
            a.get_component_by_class(unreal.StaticMeshComponent).set_static_mesh(mesh_of[n]); a.set_actor_location_and_rotation(loc, rot, False, True)
        a.set_folder_path("Props/room_" + ROOM)
        a.tags = [unreal.Name("room:" + ROOM), unreal.Name("prop:" + n)]
        print("room", label, [round(v) for v in (loc.x, loc.y, loc.z)], round(PSI - it["yaw"], 1))
    PLACE = False

if PLACE:
    acts = {a.get_actor_label(): a for a in eas.get_all_level_actors()}
    count = {}
    for pl in MAN["place"]:
        n = pl["prop"]
        if n not in mesh_of: continue
        k = count.get((n, pl["scene"]), 0); count[(n, pl["scene"])] = k + 1
        label = "P_%s_%s_%d" % (n, pl["scene"], k)
        x, y, z = pl["ue_cm"]
        if SNAP and n not in NOSNAP:
            world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
            ign = [acts[label]] if label in acts else []
            hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(x, y, z + 300), unreal.Vector(x, y, z - 600),
                                                         unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, False, ign, unreal.DrawDebugTrace.NONE, True)
            if hit:
                hr = hit.to_tuple()
                if hr[0]: z = hr[4].z            # (blocking, initial_overlap, time, distance, location, ...)
        loc, rot = unreal.Vector(x, y, z), unreal.Rotator(roll=0.0, pitch=0.0, yaw=pl["yaw_ue"])
        a = acts.get(label)
        if a is None:
            a = eas.spawn_actor_from_object(mesh_of[n], loc, rot); a.set_actor_label(label)
        else:
            a.get_component_by_class(unreal.StaticMeshComponent).set_static_mesh(mesh_of[n]); a.set_actor_location_and_rotation(loc, rot, False, True)
        a.set_folder_path("Props/" + pl["scene"].split("_")[0])
        a.tags = [unreal.Name("scene:" + pl["scene"]), unreal.Name("prop:" + n)]
        print("placed", label, [round(v) for v in (x, y, z)], pl["yaw_ue"])
unreal.EditorLevelLibrary.save_current_level()
