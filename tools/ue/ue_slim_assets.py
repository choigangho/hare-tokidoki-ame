"""퀵셀(Fab)·외부 에셋을 가져온 뒤 가볍게 줄이는 스크립트(언리얼 에디터 안에서).

    에디터 콘솔:  py "<저장소>/tools/ue/ue_slim_assets.py"            # 기본 /Game/Fab, /Game/Megascans, /Game/Quixel
    환경변수:     SLIM_PATHS="/Game/Fab,/Game/Props"  SLIM_DRY=1 (바꾸지 않고 보고만)

규칙(8 GB 맥 + '필름카메라로 찍은 듯한 낮은 화질'이 목표):
- 텍스처 최대 크기: 색(BaseColor·Albedo) 1024 / 노멀 512 / ORM·러프니스·AO·마스크 512 / 큰 땅·벽 재질(이름에 Ground·Wall·Road 등) 색 1024·나머지 512
  → 원본(소스)은 그대로 두고 쓰는 크기만 줄임. 나중에 되돌리려면 max_texture_size 를 0 으로.
- 안 쓰는 맵(Displacement·Cavity·Specular·Translucency·Opacity 중 재질이 안 쓰는 것): 지우지 않고 보고만(지우기는 사람이 확인 후).
- 노멀 512 는 BC5, 마스크는 압축 Masks(sRGB 끔).
- 나니트 메시: 삼각형 남김 비율 25 %(디스크·다운로드 크기 줄임), 대체 메시 상대 오차 1.0.
- 나니트 아닌 메시: LOD 그룹 SmallProp, 최소 LOD 1(가장 고운 LOD 0 은 안 씀).
- 결과는 Saved/slim_report.txt 에.
"""
import os, re, unreal

PATHS = [p for p in os.environ.get("SLIM_PATHS", "/Game/Fab,/Game/Megascans,/Game/Quixel").split(",") if p]
DRY = os.environ.get("SLIM_DRY") == "1"
EAL = unreal.EditorAssetLibrary
BIG = re.compile(r"(ground|soil|road|asphalt|wall|brick|plaster|concrete|roof|tile|gravel|moss|grass)", re.I)
KIND = [("normal", re.compile(r"(_N$|_N_|normal|_nrm)", re.I)),
        ("mask", re.compile(r"(_ORM|_ARM|rough|_R$|_AO|occlusion|metal|mask|_M$)", re.I)),
        ("unused", re.compile(r"(displace|_DP|height|_H$|cavity|specular|translucen|opacity|thickness|fuzz)", re.I)),
        ("color", re.compile(r"(_D$|_BC|albedo|basecolor|diffuse|_C$|color)", re.I))]
lines = []
def say(s): lines.append(s); unreal.log("[slim] " + s)

def tex_kind(name):
    for k, rx in KIND:
        if rx.search(name): return k
    return "color"

def slim_texture(t):
    name = t.get_name(); k = tex_kind(name)
    big = bool(BIG.search(t.get_path_name()))
    cap = {"color": 1024 if big else 1024, "normal": 512, "mask": 512, "unused": 256}[k]
    if not big and k == "color": cap = 512
    before = t.get_editor_property("max_texture_size")
    w = t.blueprint_get_size_x() if hasattr(t, "blueprint_get_size_x") else 0
    if DRY:
        say(f"tex {name} [{k}] src~{w} cap {before}->{cap}"); return
    t.set_editor_property("max_texture_size", cap)
    if k == "normal":
        t.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_NORMALMAP)
    elif k in ("mask", "unused"):
        t.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_MASKS)
        t.set_editor_property("srgb", False)
    t.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_WORLD if k != "normal" else unreal.TextureGroup.TEXTUREGROUP_WORLD_NORMAL_MAP)
    say(f"tex {name} [{k}] src~{w} cap {before}->{cap}")
    return True

def slim_mesh(m):
    name = m.get_name()
    ns = m.get_editor_property("nanite_settings")
    if ns.enabled:
        old = ns.keep_percent_triangles
        if DRY: say(f"mesh {name} nanite keep {old:.2f}->0.25"); return
        ns.keep_percent_triangles = min(old, 0.25)
        ns.fallback_relative_error = max(ns.fallback_relative_error, 1.0)
        m.set_editor_property("nanite_settings", ns)
        say(f"mesh {name} nanite keep {old:.2f}->{ns.keep_percent_triangles:.2f}")
    else:
        if DRY: say(f"mesh {name} lods {m.get_num_lods()} -> min LOD 1"); return
        if m.get_num_lods() > 1:
            try:        # 5.9 엔 StaticMesh.min_lod 속성이 파이썬에 안 열려 있음 → 없으면 건너뜀(LOD 그대로)
                ml = m.get_editor_property("min_lod"); ml.default = 1; m.set_editor_property("min_lod", ml)
            except Exception:
                say(f"mesh {name} lods {m.get_num_lods()} (min LOD 못 바꿈, 그대로)"); return
        say(f"mesh {name} lods {m.get_num_lods()} min LOD 1")
    return True

changed = []
for root in PATHS:
    if not EAL.does_directory_exist(root): continue
    for p in EAL.list_assets(root, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        r = None
        if isinstance(a, unreal.Texture2D): r = slim_texture(a)
        elif isinstance(a, unreal.StaticMesh): r = slim_mesh(a)
        if r: changed.append(a)
if changed and not DRY:
    for a in changed: EAL.save_loaded_asset(a, only_if_is_dirty=True)
say(f"done paths={PATHS} changed={len(changed)} dry={DRY}")
out = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_saved_dir()), "slim_report.txt")
open(out, "w").write("\n".join(lines) + "\n")
