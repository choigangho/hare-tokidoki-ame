"""게임용 재질 두 벌(/Game/Asa): M_AsaRain(빗줄기, 반투명 무조명), M_AsaGlow(불꽃, 발광). C++ AAsaDirector 가 이름으로 불러 씀."""
import unreal
AT = unreal.AssetToolsHelpers.get_asset_tools(); MEL = unreal.MaterialEditingLibrary
def make(name, translucent):
    path = "/Game/Asa/" + name
    if unreal.EditorAssetLibrary.does_asset_exist(path): unreal.EditorAssetLibrary.delete_asset(path)
    m = AT.create_asset(name, "/Game/Asa", unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    col = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -400, 0)
    col.set_editor_property("parameter_name", "Color"); col.set_editor_property("default_value", unreal.LinearColor(0.8, 0.85, 0.9, 1))
    MEL.connect_material_property(col, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    if translucent:
        m.set_editor_property("blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
        op = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -400, 200)
        op.set_editor_property("parameter_name", "Opacity"); op.set_editor_property("default_value", 0.35)
        MEL.connect_material_property(op, "", unreal.MaterialProperty.MP_OPACITY)
    m.set_editor_property("used_with_instanced_static_meshes", True)
    MEL.recompile_material(m); unreal.EditorAssetLibrary.save_asset(path)
    print("[mat]", path)
make("M_AsaRain", True); make("M_AsaGlow", False)
