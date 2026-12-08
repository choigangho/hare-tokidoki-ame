"""잔가지 메시를 투명 그림 카드로 굽기(켜 둔 에디터에서). 큰 나무를 가볍게 하려고.

    TREE_CARDS="/Game/Fab/_Trees/Yoshino_Cherry" python3 tools/ue/uemcp.py py tools/ue/live/bake_cards.py
- 폴더 안 SM_* 잔가지마다: 마을에서 먼 하늘(카메라 거리 밖)에 잠깐 놓고 옆에서 직교 카메라로 찍음(빛 끄고 = 바탕색만, 알파 = 빈 곳).
  → T_<메시>_Card(그림) + MI_<메시>_Card(마스크·양면 M_FabCard) 를 같은 폴더에.
- 카드 메시는 엔진 기본 판(/Engine/BasicShapes/Plane, 삼각형 2)을 씀. 놓는 쪽(tree_crown)이 판 두 장을 +자로 세움.
- 찍은 정보(그림 한 변 S cm, 가운데 cx·cz)는 cards.json 으로 남김(Content 밖: ue/Asagiri/Saved/cards/).
"""
import os, json, unreal
EAL = unreal.EditorAssetLibrary
MEL = unreal.MaterialEditingLibrary
AT = unreal.AssetToolsHelpers.get_asset_tools()
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
FOLDER = os.environ.get("TREE_CARDS", "/Game/Fab/_Trees/Yoshino_Cherry")
RES = int(os.environ.get("TREE_CARD_RES", "512"))
SPOT = unreal.Vector(-200000, -200000, 300000)       # 마을 밖 하늘
SH = "/Game/Fab/_Shared"


def master():
    p = SH + "/M_FabCard"
    if EAL.does_asset_exist(p):
        m = EAL.load_asset(p)
        if "Tint" in [str(n) for n in MEL.get_vector_parameter_names(m)]: return m
        MEL.delete_all_material_expressions(m)        # 예전 판 → 같은 자리에서 다시 짬(MI 연결 유지)
    else:
        m = AT.create_asset("M_FabCard", SH, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property("blend_mode", unreal.BlendMode.BLEND_MASKED)
    m.set_editor_property("two_sided", True)
    m.set_editor_property("opacity_mask_clip_value", 0.35)
    m.set_editor_property("used_with_instanced_static_meshes", True)
    t = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -600, 0)
    t.set_editor_property("parameter_name", "Card"); t.set_editor_property("texture", unreal.load_asset("/Engine/EngineResources/DefaultTexture"))
    inv = MEL.create_material_expression(m, unreal.MaterialExpressionOneMinus, -250, 150)
    MEL.connect_material_expressions(t, "A", inv, "")
    # 메가플랜트 잎 재질은 색을 PVE 값에서 받아서, 따로 찍으면 허옇게(청록) 나오는 나무가 있음
    # → 색 빼기(Desat 0~1) 후 Tint 곱하기로 나무마다 잎색을 맞춤(megatree.py 의 TINT). 기본은 그대로.
    ds = MEL.create_material_expression(m, unreal.MaterialExpressionDesaturation, -400, -80)
    dsa = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -600, -160)
    dsa.set_editor_property("parameter_name", "Desat"); dsa.set_editor_property("default_value", 0.0)
    MEL.connect_material_expressions(t, "RGB", ds, "")
    MEL.connect_material_expressions(dsa, "", ds, "Fraction")
    tn_ = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -400, -220)
    tn_.set_editor_property("parameter_name", "Tint"); tn_.set_editor_property("default_value", unreal.LinearColor(1, 1, 1, 1))
    col = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -250, -80)
    MEL.connect_material_expressions(ds, "", col, "A"); MEL.connect_material_expressions(tn_, "RGB", col, "B")
    MEL.connect_material_property(col, "", unreal.MaterialProperty.MP_BASE_COLOR)
    MEL.connect_material_property(inv, "", unreal.MaterialProperty.MP_OPACITY_MASK)
    # 뒷면이 까맣게 보이지 않게: 빛이 비치는 잎(TwoSidedFoliage) + 바탕색 일부를 비침색으로
    m.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_TWO_SIDED_FOLIAGE)
    ss = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -250, 60)
    ss.set_editor_property("const_b", 0.7)
    MEL.connect_material_expressions(col, "", ss, "A")
    MEL.connect_material_property(ss, "", unreal.MaterialProperty.MP_SUBSURFACE_COLOR)
    r = MEL.create_material_expression(m, unreal.MaterialExpressionConstant, -250, 250); r.set_editor_property("r", 0.85)
    MEL.connect_material_property(r, "", unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.recompile_material(m); EAL.save_loaded_asset(m)
    return m


M = master()
for x in eas.get_all_level_actors():                 # 지난번에 멈춘 찍기 흔적 치우기
    if (x.get_actor_location() - SPOT).length() < 50000: eas.destroy_actor(x)
out = {}
for p in sorted(EAL.list_assets(FOLDER, recursive=False, include_folder=False)):
    mesh = EAL.load_asset(p)
    if not isinstance(mesh, unreal.StaticMesh) or not mesh.get_name().startswith("SM_"): continue
    nm = mesh.get_name()
    b = mesh.get_bounding_box(); lo, hi = b.min, b.max
    cx, cy, cz = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2
    S = max(hi.x - lo.x, hi.z - lo.z) * 1.02
    a = eas.spawn_actor_from_class(unreal.StaticMeshActor, SPOT)
    a.static_mesh_component.set_static_mesh(mesh)
    a.static_mesh_component.set_editor_property("mobility", unreal.ComponentMobility.MOVABLE)
    cam = eas.spawn_actor_from_class(unreal.SceneCapture2D, SPOT + unreal.Vector(cx, cy - 2000, cz), unreal.Rotator(0, 0, 90))
    sc = cam.capture_component2d
    rt = unreal.RenderingLibrary.create_render_target2d(world, RES, RES, unreal.TextureRenderTargetFormat.RTF_RGBA8, unreal.LinearColor(0, 0, 0, 1))
    sc.set_editor_property("texture_target", rt)
    sc.set_editor_property("projection_type", unreal.CameraProjectionMode.ORTHOGRAPHIC)
    sc.set_editor_property("ortho_width", S)
    sc.set_editor_property("capture_source", unreal.SceneCaptureSource.SCS_SCENE_COLOR_HDR)
    sc.set_editor_property("primitive_render_mode", unreal.SceneCapturePrimitiveRenderMode.PRM_USE_SHOW_ONLY_LIST)
    sc.show_only_actor_components(a)
    sc.set_editor_property("capture_every_frame", False)
    sc.set_editor_property("show_flag_settings", [unreal.EngineShowFlagsSetting(show_flag_name="Lighting", enabled=False),
                                                   unreal.EngineShowFlagsSetting(show_flag_name="Fog", enabled=False),
                                                   unreal.EngineShowFlagsSetting(show_flag_name="Atmosphere", enabled=False)])
    sc.capture_scene()
    tn = "T_%s_Card" % nm
    if EAL.does_asset_exist(FOLDER + "/" + tn): EAL.delete_asset(FOLDER + "/" + tn)
    tex = unreal.RenderingLibrary.render_target_create_static_texture2d_editor_only(rt, FOLDER + "/" + tn,
              unreal.TextureCompressionSettings.TC_DEFAULT, unreal.TextureMipGenSettings.TMGS_FROM_TEXTURE_GROUP)
    if tex: EAL.save_loaded_asset(tex)
    mip = FOLDER + "/MI_%s_Card" % nm
    mi = EAL.load_asset(mip) if EAL.does_asset_exist(mip) else AT.create_asset("MI_%s_Card" % nm, FOLDER, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mi.set_editor_property("parent", M)
    if tex: MEL.set_material_instance_texture_parameter_value(mi, "Card", tex)
    EAL.save_loaded_asset(mi)
    eas.destroy_actor(cam); eas.destroy_actor(a)
    out[nm] = {"S": S, "cx": cx, "cy": cy, "cz": cz, "tex": FOLDER + "/" + tn, "mi": mip}
    print("[card]", nm, round(S), "cm", bool(tex))
d = os.path.join(ROOT, "ue/Asagiri/Saved/cards"); os.makedirs(d, exist_ok=True)
json.dump(out, open(os.path.join(d, FOLDER.strip("/").replace("/", "_") + ".json"), "w"), indent=1)
