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
    "T_ground": "Grass", "T_outside": "Grass", "T_terrace": "Concrete_Floor",
    "asphalt": "Asphalt_Road", "asphalt_patch": "Asphalt_Road", "asphalt_old": "Asphalt_Road", "color_asphalt": "Asphalt_Road",
    "conc_plain": "Concrete_Floor", "conc_ring": "Concrete_Floor", "conc_stair": "Concrete_Floor", "conc_wet": "Concrete_Floor",
    "conc_stair_wet": "Concrete_Floor", "ishidan": "Concrete_Floor", "ishidatami": "Concrete_Floor", "interlocking": "Concrete_Floor",
    "ishidan_moss": "Japanese_Mossy_Stone_Wall",
    "W_block_wall": "Concrete_Block_Wall", "W_low_wall": "Concrete_Block_Wall", "W_ishigaki": "Japanese_Mossy_Stone_Wall",
    "W_itabei": "Wood_Planks", "roji": "Concrete_Floor", "school_bridge": "Concrete_Floor",
    "H_wall_mortar": "Cracked_Wall_Plaster", "H_wall_wood": "Wood_Planks", "H_found": "Concrete_Floor", "H_parapet": "Concrete_Floor",
    "B_house": "Cracked_Wall_Plaster", "B_small": "Wood_Planks", "B_special": "Cracked_Wall_Plaster", "B_school": "Cracked_Wall_Plaster",
}
MI = {}
for p in EAL.list_assets("/Game/Fab", recursive=True, include_folder=False):
    a = EAL.load_asset(p)
    if isinstance(a, unreal.MaterialInterface): MI[p.split("/")[3]] = a
log("fab materials", sorted(MI))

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
    EAL.save_loaded_asset(mesh)
    log(m, "slots", [str(s.get_editor_property("material_slot_name")) for s in slots], "dressed", done)
