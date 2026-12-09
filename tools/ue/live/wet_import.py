"""켜 둔 에디터에서 비 텍스처(assets/rain_v10/*.png)를 /Game/Asa/Rain 으로 가져오고, 날씨 매개변수 컬렉션 MPC_Weather 를 만든다.
    python3 tools/ue/make_rain_tex.py            # (클라우드에서 이미 구워 커밋돼 있음. 바꿀 때만)
    python3 tools/ue/uemcp.py py tools/ue/live/wet_import.py
- 노멀(_N): 노멀 압축·sRGB 끔·그룹 WorldNormalMap(저사양 설정상 512 로 쓰임 → 파문 플립북은 장당 64 px 로 보임, 충분).
- 마스크(_M·PuddleMask): 마스크 압축·sRGB 끔. 빗줄기·튀는 물방울: 기본(알파 사용), 그룹 Effects.
- T_RainOcc(비 가림 높이 지도, 16비트): 압축 Grayscale·밉 없음·스트리밍 안 함. 자리 숫자는 MPC 의 Occ* 로.
- MPC_Weather 스칼라: Rain(0~1, 빗줄기 세기) · Wet(0~1, 바닥 젖음, 비 그친 뒤 천천히 마름) · Puddle(0~1, 웅덩이 차오름) · RippleFps(기본 16).
  AsaDirector 가 매 프레임 Rain/Wet/Puddle 을 써 주면 MF_Wet(docs/design/v10/WET_v10.md) 을 거친 모든 재질이 같이 젖음.
나니트·재질 그래프는 건드리지 않음(MF_Wet 은 문서대로 맥에서 노드로 만듦).
"""
import os, glob, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SRC = os.path.join(ROOT, "assets", "rain_v10"); DST = "/Game/Asa/Rain"
EAL = unreal.EditorAssetLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools()

tasks = []
for f in sorted(glob.glob(os.path.join(SRC, "T_*.png"))):
    t = unreal.AssetImportTask(); t.filename = f; t.destination_path = DST
    t.automated = True; t.replace_existing = True; t.save = False
    tasks.append(t)
AT.import_asset_tasks(tasks)

TC = unreal.TextureCompressionSettings; TG = unreal.TextureGroup
for p in EAL.list_assets(DST, recursive=False, include_folder=False):
    tex = EAL.load_asset(p)
    if not isinstance(tex, unreal.Texture2D): continue
    n = tex.get_name()
    if n.endswith("_N"):
        tex.set_editor_property("compression_settings", TC.TC_NORMALMAP); tex.set_editor_property("srgb", False)
        tex.set_editor_property("lod_group", TG.TEXTUREGROUP_WORLD_NORMAL_MAP)
    elif n == "T_RainOcc":                                  # 16비트 높이 지도: 압축·밉 없이 그대로(G16)
        tex.set_editor_property("compression_settings", TC.TC_GRAYSCALE); tex.set_editor_property("srgb", False)
        tex.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
        tex.set_editor_property("never_stream", True)
    elif n.endswith("_M") or n == "T_PuddleMask":
        tex.set_editor_property("compression_settings", TC.TC_MASKS); tex.set_editor_property("srgb", False)
    else:                                                    # 빗줄기·튀는 물방울(흰색 + 알파)
        tex.set_editor_property("lod_group", TG.TEXTUREGROUP_EFFECTS)
    EAL.save_loaded_asset(tex); print("[wet] texture", n)

MPC = DST + "/MPC_Weather"
if not EAL.does_asset_exist(MPC):
    AT.create_asset("MPC_Weather", DST, unreal.MaterialParameterCollection, unreal.MaterialParameterCollectionFactoryNew())
mpc = EAL.load_asset(MPC)
import json
occ = json.load(open(os.path.join(SRC, "rain_occ.json")))      # 비 가림 지도 자리(make_rain_mask.py 가 씀)
want = {"Rain": 0.0, "Wet": 0.0, "Puddle": 0.0, "RippleFps": 16.0,
        "OccX0": occ["X0"], "OccY0": occ["Y0"], "OccSize": occ["Size"], "OccZ0": occ["Z0"], "OccZRange": occ["ZRange"]}
FORCE = {k for k in want if k.startswith("Occ")}                # 지도를 다시 구우면 값도 바뀜 → 늘 덮어씀
have = {str(s.get_editor_property("parameter_name")): s for s in mpc.get_editor_property("scalar_parameters")}
params = []
for k, v in want.items():
    s = have.get(k) or unreal.CollectionScalarParameter()
    s.set_editor_property("parameter_name", k)
    if k not in have or k in FORCE: s.set_editor_property("default_value", v)
    params.append(s)
params += [s for k, s in have.items() if k not in want]
mpc.set_editor_property("scalar_parameters", params)
EAL.save_loaded_asset(mpc); print("[wet] MPC_Weather", [str(s.get_editor_property("parameter_name")) for s in params])
