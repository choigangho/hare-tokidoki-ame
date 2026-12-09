"""사진부 필름 카메라 부품(assets/camera_v10/SM_Cam_*.glb, tools/ui/camera/make_camera.py)을 /Game/Camera 로 가져오기.

    python3 tools/ue/uemcp.py py tools/ue/live/camera_import.py

- 부품마다 정적 메시 하나(원점 = 움직이는 축). 나니트 끔(포워드, LOWSPEC.md). 1인칭이라 그림자 안 냄(코드에서 끔).
- 쇠붙이 재질 금속도는 ue_dress.py TUNE 처럼 낮춰야 까맣게 안 보일 수 있음(CAM_chrome 0.85 → 확인 후 0.4~0.6).
"""
import os, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
DIR = os.path.join(ROOT, "assets/camera_v10")
EAL = unreal.EditorAssetLibrary
tasks = []
for f in sorted(os.listdir(DIR)):
    if not f.endswith(".glb"): continue
    n = f[:-4]
    t = unreal.AssetImportTask(); t.filename = os.path.join(DIR, f); t.destination_path = "/Game/Camera"   # 같은 이름 재질(CAM_chrome 등)은 부품끼리 같이 씀
    t.automated = True; t.replace_existing = True; t.save = True; tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
for t in tasks:
    n = os.path.basename(t.filename)[:-4]
    mesh = None
    for p in EAL.list_assets("/Game/Camera", recursive=True, include_folder=False):
        a = EAL.find_asset_data(p)
        if a.asset_class_path.asset_name == "StaticMesh" and str(a.asset_name) == n: mesh = a.get_asset(); break
    if mesh is None: print("camera", n, "NO MESH (가져온 이름 확인)"); continue
    ns = mesh.get_editor_property("nanite_settings"); ns.enabled = False; mesh.set_editor_property("nanite_settings", ns)
    want = "/Game/Camera/%s" % n            # 감독 코드가 찾는 자리: /Game/Camera/SM_Cam_X.SM_Cam_X
    cur = mesh.get_path_name().split(".")[0]
    if cur != want: EAL.rename_asset(cur, want)
    EAL.save_asset(want)
    print("camera", n, "ok")
