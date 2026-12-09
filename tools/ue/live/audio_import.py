"""make_audio.py 가 정리한 소리(ue/Asagiri/Import/audio)를 /Game/Audio 로 가져오기(켜 둔 에디터).
    python3 tools/ue/make_audio.py && python3 tools/ue/uemcp.py py tools/ue/live/audio_import.py
steps/*.ogg → /Game/Audio/Steps, fx/*.wav → /Game/Audio/Fx. 같은 이름은 덮어씀.
"""
import os, glob, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SRC = os.path.join(ROOT, "ue/Asagiri/Import/audio")
tasks = []
for sub, dst in (("steps", "/Game/Audio/Steps"), ("fx", "/Game/Audio/Fx")):
    for f in sorted(glob.glob(os.path.join(SRC, sub, "*.*"))):
        t = unreal.AssetImportTask(); t.filename = f; t.destination_path = dst
        t.automated = True; t.replace_existing = True; t.save = True; tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
# 압축 품질 65(보통), 웅웅·비는 고리
for p in unreal.EditorAssetLibrary.list_assets("/Game/Audio", recursive=True, include_folder=False):
    a = unreal.EditorAssetLibrary.load_asset(p)
    if isinstance(a, unreal.SoundWave):
        a.set_editor_property("compression_quality", 65)
        if any(k in p for k in ("rain_", "_hum")): a.set_editor_property("looping", True)
        unreal.EditorAssetLibrary.save_loaded_asset(a)
ok = [p for p in unreal.EditorAssetLibrary.list_assets("/Game/Audio", recursive=True, include_folder=False)]
open(unreal.Paths.project_saved_dir() + "audio_import.txt", "w").write("%d of %d\n%s" % (len(ok), len(tasks), "\n".join(ok)))
print("audio", len(ok), "of", len(tasks))
