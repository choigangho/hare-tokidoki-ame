"""블록아웃 메시(SM_Terrain·Paths·Buildings·Walls)의 재질 칸에 Fab 메가스캔 재질을 입힌다(ue_build.py 다음에).

    ue_all.py 가 ue_build → ue_dress → ue_shots 순서로 부름.
- 먼저 ue_import_fab.py 의 1·2단계(가져오기·줄이기)만 돌려 /Game/Fab 를 최신으로.
- 메시 UV 는 make_meshes.py 가 월드 기준 상자 투영(2 m 한 장)으로 넣음.
- DRESS 표에 없는 칸은 블록아웃 단색 그대로.
"""
import os, unreal

H = os.path.dirname(os.path.abspath(__file__))
if not os.environ.get("DRESS_SKIP_IMPORT"):    # 라이브 수정 때는 Fab 다시 가져오기 생략
    src = open(os.path.join(H, "ue_import_fab.py")).read().split("# ---------------------------------------------------------------- 3.")[0]
    exec(compile(src, "ue_import_fab.py", "exec"), {"__file__": os.path.join(H, "ue_import_fab.py"), "__name__": "__main__"})

EAL = unreal.EditorAssetLibrary
log = lambda *a: unreal.log("[dress] " + " ".join(str(x) for x in a))

# 칸 이름(make_meshes.py 의 재질 이름) → /Game/Fab/<폴더>
DRESS = {
    # 땅·길
    "T_ground": "Grass", "T_outside": "Forest_Moss", "T_terrace": "Concrete_Floor",
    "asphalt": "Asphalt_Road", "asphalt_patch": "Dried_Asphalt", "asphalt_old": "Cracked_Asphalt", "color_asphalt": "Asphalt_Road",
    "conc_plain": "Concrete_Floor", "conc_ring": "Concrete_Floor", "conc_stair": "Stone_Surface", "conc_wet": "Concrete_Floor",
    "conc_stair_wet": "Stone_Surface", "manhole": "Rusty_Metal", "ishidan": "Stone_Surface", "ishidatami": "Mossy_Stone_Walkway", "interlocking": "Concrete_Floor",
    "ishidan_moss": "Mossy_Stone_Walkway", "dirt_trail": "Moist_Fallen_Leaves", "dirt_steps": "Ground_Gravel",
    "roji": "Gravel", "school_bridge": "Concrete_Floor", "roof_sheet": "Corrugated_Metal_Sheet", "steel_deck": "Rusty_Metal",
    # 담·석축
    "W_block_wall": "Concrete_Block_Wall", "W_low_wall": "Concrete_Block_Wall", "W_ishigaki": "Mossy_Stone_Wall",
    "W_itabei": "Wooden_Planks",
    # 특수 건물(블록아웃 상자)
    "B_house": "Plastered_Concrete_Wall", "B_small": "Wood_Planks", "B_special": "Concrete_Wall", "B_school": "Plastered_Concrete_Wall",
    # 집(make_houses.py): 묶음마다 다른 칸 → 칸마다 다른 메가스캔 재질
    "H_wall_siding_a": "Painted_Wooden_Planks", "H_wall_siding_b": "Painted_Planks", "H_wall_siding_c": "Plastered_Concrete_Wall",
    "H_wall_siding_d": "Concrete_Wall", "H_wall_mortar_a": "Cracked_Wall_Plaster", "H_wall_mortar_b": "Stucco_Wall",
    "H_wall_mortar_c": "Stucco", "H_wall_tile": "Tokyo_Wall_Tiles", "H_wall_wood_a": "Wood_Planks", "H_wall_wood_b": "Wooden_Planks",
    "H_wall_wood_c": "Flaked_Wood_Planks", "H_wall_tin": "Corrugated_Metal_Sheet",
    "H_roof_kawara_a": "Roof_Tiles", "H_roof_kawara_b": "Red_Roof_Tiles", "H_roof_slate_a": "Slate_Roof", "H_roof_slate_b": "Slate_Roof_2",
    "H_roof_metal_brown": "Rusty_Corrugated_Metal", "H_roof_metal_blue": "Corrugated_Metal_Sheet", "H_roof_tin": "Rusty_Corrugated_Metal",
    "H_found": "Concrete_Floor", "H_parapet": "Concrete_Wall", "H_door": "Wood_Planks",
    # 조성(TERRAIN_FIT_v10 0-1·0-2·0-4): 법면·옹벽 3종·기초·측구·현관·굴
    "T_norimen": "Concrete_Wall",
    "W_ishizumi": "Mossy_Stone_Wall_2", "W_kenchi": "Stone_Wall", "W_rc": "Concrete_Wall", "W_kiso": "Concrete_Wall",
    "W_steps": "Stone_Surface", "W_porch": "Concrete_Floor", "W_doma": "Concrete_Floor", "W_gatepost": "Concrete_Wall",
    "W_garage": "Concrete_Wall", "W_shutter": "Corrugated_Metal_Sheet", "W_bridge_plank": "Wood_Planks", "W_plant_box": "Concrete_Wall",
    "W_tunnel": "Concrete_Wall", "W_portal": "Concrete_Wall", "W_tunnel_floor": "Concrete_Floor",
    "W_ditch_lid": "Concrete_Floor", "W_ditch_open": "Concrete_Floor", "W_grating": "Rusty_Metal",
    "X_ladder": "Rusty_Metal", "X_ac_step": "Rusty_Metal", "X_wood_rail": "Wood_Planks", "X_ishi_saku": "Stone_Surface",
    # 이유물(reasons.py features): 큰 나무는 언리얼에서 카드 나무로 바꾸고 블록아웃은 숨김(live/features.py)
    "F_stone": "Stone_Surface", "F_hokora": "Wooden_Planks", "F_roof": "Roof_Tiles", "F_rock": "Stone_Surface",
    # 특수 건물 모양표(0-5 SPECIAL_STYLE)
    "B_bath": "Tokyo_Wall_Tiles", "B_rc": "Concrete_Wall", "B_wood": "Wood_Planks", "B_wood_old": "Flaked_Wood_Planks",
    "B_mortar": "Stucco_Wall", "B_station": "Plastered_Concrete_Wall", "B_parapet": "Concrete_Wall", "B_roof": "Roof_Tiles",
    "B_chimney": "Concrete_Wall", "B_kiso": "Concrete_Wall", "B_shutter": "Corrugated_Metal_Sheet",
    # 신사(make_scenery.py SM_Shrine, 걸어 들어가는 곳). 주홍 칠·동판·종이·금줄은 단색 그대로
    "S_gravel": "Gravel", "S_pave": "Stone_Surface", "S_ishigaki": "Mossy_Stone_Wall", "S_stone": "Stone_Surface", "S_stone_dark": "Stone_Wall",
    "S_wood_old": "Flaked_Wood_Planks", "S_wood": "Wood_Planks", "S_kawara": "Roof_Tiles",
    # 먼 땅·배경 집·배경 나무·랜드마크(SM_FarLand·BgShells·BgTrees·Landmarks)는 안개 속이라 블록아웃 단색 그대로(가볍게)
}
# 재질 손보기: 쇠붙이 스캔은 금속도 1 이라 포워드+하늘빛만으로는 새까맣게 보임 → 금속도를 낮춤
TUNE = {k: {"MetallicFactor": 0.2} for k in ("Rusty_Corrugated_Metal", "Corrugated_Metal_Sheet", "Rusty_Metal", "Rusty_Metal_Sheet")}
# 타일 크기(QUIXEL_MODELS_v10 1-3): 메시 UV 는 월드 2 m 한 장 → 스캔 실제 크기(가로×세로 m, Fab 메타 physicalSize/scanArea)에 맞춰 2/크기 배.
# 표에 없는 폴더는 2×2(그대로). glTF 부모의 <텍스처>_OffsetScale = (오프셋 x, y, 배율 x, y).
SCAN = {"Concrete_Wall": (1, 0.5), "Corrugated_Metal_Sheet": (2, 1), "Grass": (0.42, 0.42), "Gravel": (0.83, 0.83),
        "Moist_Fallen_Leaves": (0.36, 0.36), "Mossy_Forest_Floor": (3, 3), "Mossy_Stone_Walkway": (2, 4), "Red_Roof_Tiles": (4, 2),
        "Roof_Tiles": (1, 1), "Rusty_Metal": (1.5, 1.5), "Rusty_Metal_Sheet": (1, 1), "Stone_Surface": (0.4, 0.4),
        "Stucco": (0.42, 0.42), "Stucco_Wall": (0.42, 0.42)}
# 너무 잘게 반복되면 걷는 눈높이에서 격자가 보임 → 한 장 최소 0.8 m(풀·자갈·낙엽·회벽은 조금 크게 보이는 쪽을 고름)
TILE = {k: (2.0 / max(w, 0.8), 2.0 / max(h, 0.8)) for k, (w, h) in SCAN.items()}
MI = {}
for p in EAL.list_assets("/Game/Fab", recursive=True, include_folder=False):
    a = EAL.load_asset(p)
    if isinstance(a, unreal.MaterialInterface): MI[p.split("/")[3]] = a
log("fab materials", sorted(MI))
MEL = unreal.MaterialEditingLibrary
for k, params in TUNE.items():
    if isinstance(MI.get(k), unreal.MaterialInstanceConstant):
        for pn, v in params.items(): MEL.set_material_instance_scalar_parameter_value(MI[k], pn, v)
        EAL.save_loaded_asset(MI[k]); log("tuned", k, params)

for k in MI:
    if not isinstance(MI[k], unreal.MaterialInstanceConstant): continue
    sx, sy = TILE.get(k, (1.0, 1.0))
    for t in ("BaseColor", "Normal", "MetallicRoughness", "Occlusion"):
        MEL.set_material_instance_vector_parameter_value(MI[k], t + "Texture_OffsetScale", unreal.LinearColor(0, 0, sx, sy))
    if k in TILE: EAL.save_loaded_asset(MI[k]); log("tiled", k, round(sx, 2), round(sy, 2))

for m in os.environ.get("DRESS_MESHES", "SM_Terrain,SM_Paths,SM_Buildings,SM_Walls,SM_Houses").split(","):
    mesh = None
    for p in EAL.list_assets("/Game/Blockout/" + m, recursive=True):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh): mesh = a; break
    if not mesh: log("no mesh", m); continue
    slots = mesh.get_editor_property("static_materials")
    done = []
    for i, sl in enumerate(slots):
        key = str(sl.get_editor_property("material_slot_name"))
        fab = DRESS.get(key) or DRESS.get(key[2:] if key.startswith("R_") else "")
        if fab and fab in MI:
            mesh.set_material(i, MI[fab]); done.append(f"{key}->{fab}")
        else:   # 표에서 빠진 칸은 가져올 때 만든 단색 재질로 되돌림
            own = [p for p in EAL.list_assets("/Game/Blockout/" + m, recursive=True, include_folder=False) if p.split(".")[-1] == key]
            if own: mesh.set_material(i, EAL.load_asset(own[0]))
    EAL.save_loaded_asset(mesh)
    log(m, "slots", [str(s.get_editor_property("material_slot_name")) for s in slots], "dressed", done)
# 칠한 쇠(가드레일·파이프 난간 등 X_* 칸): 퀵셀 녹슨 쇠판 위에 칠 → live/paint_metal.py
if "SM_Walls" in os.environ.get("DRESS_MESHES", "SM_Walls"):
    _pm = os.path.join(H, "live", "paint_metal.py")
    exec(compile(open(_pm).read(), "paint_metal.py", "exec"), {"__file__": _pm, "__name__": "__main__"})
# 젖는 바닥(아스팔트·콘크리트부터): live/wet_mats.py — MPC_Weather 가 있어야(live/wet_import.py 먼저)
if unreal.EditorAssetLibrary.does_asset_exist("/Game/Asa/Rain/MPC_Weather"):
    _wm = os.path.join(H, "live", "wet_mats.py")
    exec(compile(_wm and open(_wm).read(), "wet_mats.py", "exec"), {"__file__": _wm, "__name__": "__main__"})
