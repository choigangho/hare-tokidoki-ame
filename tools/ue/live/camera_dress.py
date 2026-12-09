"""사진부 필름 카메라(/Game/Camera)에 퀵셀(Fab) 표면 재질 입히기. camera_import.py 뒤에.

    python3 tools/ue/uemcp.py py tools/ue/live/camera_dress.py

- 칸(CAM_*) → /Game/Fab 폴더 이름에 들어 있는 낱말(앞에서부터 처음 맞는 것). 받을 목록은 docs/ui/UI_v10.md 4-2절.
- 카메라는 15 cm 라 메가스캔(보통 2 m 한 장)을 그대로 쓰면 결이 너무 큼 → Fab 재질을 /Game/Camera/Mats/MI_<칸> 으로 복제해
  타일 배수(TILE)를 올림. 매개변수 이름이 재질마다 달라서 이름에 'tiling'·'scale' 이 들어간 스칼라를 다 바꾸고, 바꾼 이름을 찍어 둠.
- 닳은 칠(CAM_paint_worn·CAM_paint_top)은 모서리 닳음이 모델 모양에 맞춰 구워져 있어 그대로 둠(스캔으로 바꾸면 닳는 자리가 엉뚱해짐).
- 쇠는 금속도가 1 이면 포워드에서 까맣게 보임(AGENTS 5절) → METAL 로 낮춤.
"""
import unreal
EAL = unreal.EditorAssetLibrary; MEL = unreal.MaterialEditingLibrary
# 칸 → (찾을 낱말들, 타일 배수, 금속도 덮기 또는 None)
SLOTS = {
    "CAM_leatherette":  (["Leatherette", "Leather_Grain", "Black_Leather", "Leather"], 18.0, None),
    "CAM_chrome":       (["Polished_Metal", "Chrome", "Stainless_Steel", "Brushed_Metal"], 10.0, 0.6),
    "CAM_chrome_satin": (["Brushed_Metal", "Brushed_Aluminium", "Brushed_Aluminum", "Stainless_Steel"], 10.0, 0.55),
    "CAM_rubber":       (["Rubber", "Black_Plastic", "Plastic"], 14.0, None),
    "CAM_paint":        (["Black_Paint", "Painted_Metal", "Scratched_Paint"], 12.0, 0.2),
    "CAM_cartridge_cap":(["Brushed_Metal", "Stainless_Steel"], 8.0, 0.55),
}
FAB = {}
for p in EAL.list_assets("/Game/Fab", recursive=True, include_folder=False):
    a = EAL.find_asset_data(p)
    if a.asset_class_path.asset_name in ("MaterialInstanceConstant", "Material"):
        FAB.setdefault(p.split("/")[3], p.split(".")[0])
print("[camera_dress] fab folders", len(FAB))

def pick(words):
    for w in words:
        for folder, path in sorted(FAB.items()):
            if w.lower() in folder.lower(): return folder, path
    return None, None

meshes = [EAL.load_asset(p) for p in EAL.list_assets("/Game/Camera", recursive=False, include_folder=False)]
meshes = [m for m in meshes if isinstance(m, unreal.StaticMesh)]
made = {}
for slot, (words, tile, metal) in SLOTS.items():
    folder, src = pick(words)
    if not src: print("[camera_dress]", slot, "없음 — 받을 것:", words[0]); continue
    dst = "/Game/Camera/Mats/MI_" + slot
    if EAL.does_asset_exist(dst): EAL.delete_asset(dst)
    mi = EAL.duplicate_asset(src, dst)
    changed = []
    if isinstance(mi, unreal.MaterialInstanceConstant):
        for n in MEL.get_scalar_parameter_names(mi):
            ln = str(n).lower()
            if "tiling" in ln or ("scale" in ln and "normal" not in ln):
                v = MEL.get_material_instance_scalar_parameter_value(mi, n)
                MEL.set_material_instance_scalar_parameter_value(mi, n, v * tile); changed.append(str(n))
            if metal is not None and "metal" in ln:
                MEL.set_material_instance_scalar_parameter_value(mi, n, metal); changed.append(str(n))
    EAL.save_loaded_asset(mi); made[slot] = mi
    print("[camera_dress]", slot, "<-", folder, "바꾼 값", changed or "없음(타일 매개변수 못 찾음 — 결이 크면 재질에서 직접)")
for m in meshes:
    hit = []
    for i, sl in enumerate(m.get_editor_property("static_materials")):
        k = str(sl.get_editor_property("material_slot_name"))
        if k in made: m.set_material(i, made[k]); hit.append(k)
    if hit: EAL.save_loaded_asset(m); print("[camera_dress]", m.get_name(), hit)
