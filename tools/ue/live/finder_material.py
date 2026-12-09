"""SLR 파인더 후처리 재질 M_PP_Finder 만들기(에디터에서 한 번).

    python3 tools/ue/uemcp.py py tools/ue/live/finder_material.py

- /Game/UI/M_PP_Finder: 후처리, 톤 매핑 뒤(BL_SceneColorAfterTonemapping). Custom 노드 본문 = tools/ui/ue_draft/finder_pp.hlsl.
- 매개변수: Split(분할 원 어긋남 px), FinderA(0~1), Seed. 감독이 MID 를 만들어 PPV blendable 에 넣고 매 프레임 UAsaCameraRig 값을 넘김.
- SceneTexture(PostProcessInput0) 노드는 Custom 안 SceneTextureLookup 이 컴파일되게 Dummy 입력에 이어 둠.
"""
import os, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
CODE = open(os.path.join(ROOT, "tools/ui/ue_draft/finder_pp.hlsl"), encoding="utf-8").read()
MEL = unreal.MaterialEditingLibrary
AT = unreal.AssetToolsHelpers.get_asset_tools()
PATH, NAME = "/Game/UI", "M_PP_Finder"
if unreal.EditorAssetLibrary.does_asset_exist(f"{PATH}/{NAME}"):
    unreal.EditorAssetLibrary.delete_asset(f"{PATH}/{NAME}")
m = AT.create_asset(NAME, PATH, unreal.Material, unreal.MaterialFactoryNew())
m.set_editor_property("material_domain", unreal.MaterialDomain.MD_POST_PROCESS)
m.set_editor_property("blendable_location", unreal.BlendableLocation.BL_SCENE_COLOR_AFTER_TONEMAPPING)

cu = MEL.create_material_expression(m, unreal.MaterialExpressionCustom, -400, 0)
cu.set_editor_property("code", CODE)
cu.set_editor_property("output_type", unreal.CustomMaterialOutputType.CMOT_FLOAT3)
cu.set_editor_property("description", "SLR finder")
ins = []
for n in ("UV", "Split", "FinderA", "Seed", "Dummy"):
    ci = unreal.CustomInput(); ci.set_editor_property("input_name", n); ins.append(ci)
cu.set_editor_property("inputs", ins)

sp = MEL.create_material_expression(m, unreal.MaterialExpressionScreenPosition, -800, -200)
MEL.connect_material_expressions(sp, "ViewportUV", cu, "UV")
for i, n in enumerate(("Split", "FinderA", "Seed")):
    e = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -800, -60 + 90 * i)
    e.set_editor_property("parameter_name", n); e.set_editor_property("default_value", 0.0)
    MEL.connect_material_expressions(e, "", cu, n)
st = MEL.create_material_expression(m, unreal.MaterialExpressionSceneTexture, -800, 240)
st.set_editor_property("scene_texture_id", unreal.SceneTextureId.PPI_POST_PROCESS_INPUT0)
MEL.connect_material_expressions(st, "Color", cu, "Dummy")
MEL.connect_material_property(cu, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
MEL.recompile_material(m)
unreal.EditorAssetLibrary.save_asset(f"{PATH}/{NAME}")
print("finder material ok")
