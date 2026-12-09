"""전봇대 묶음 다듬기 — make_props.py 가 만든 저폴리 glb 를 블렌더에서 받아 고쳐 같은 자리에 다시 씀.

    python3 tools/ue/make_props.py                                              # 먼저(원본 저폴리)
    Blender -b --factory-startup --python tools/props/blender/poles_detail.py   # 그다음(제자리 덮어씀)

고치는 것(모양·크기·원점·재질 이름·간판 그림은 그대로):
- 콘크리트 기둥·노랑검정 보호대: 12각 → 40각, 꼭대기 둥근 덮개, 바닥 테(지면 닿는 곳 살짝 굵게)
- 발판 볼트: 4각 막대 → 8각 + 기둥 쪽 육각 너트 + 끝 꺾임 방지 머리
- 腕金 자리 アームバンド(기둥을 감는 쇠띠 + 볼트 둘), 支線 자리 띠도 둥글게
- 나머지 상자 조각(腕金·번호판·가로등 머리·端子函·변압기 받침·支線 콘크리트 받침): 모서리 깎기(베벨 2단, 각진 곳만)
이미 다듬은 파일(glb extras hare_detail)이면 건너뜀 → 여러 번 돌려도 같음.
"""
import bpy, bmesh, math, os
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else "/Users/choigangho/Documents/GitHub/hare-tokidoki-ame/tools/props/blender"
ROOT = os.environ.get("HARE_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
A = os.path.join(ROOT, "assets/props_v10")
exec(open(os.path.join(HERE, "blib.py")).read())

POLES = ["denchu", "denchu_lamp", "denchu_trans"]
OTHERS = ["pole_telecom", "pole_guy", "pole_guy_short", "pole_switch", "pole_strut"]
STAMP = "hare_detail_v1"


def pole_r(z):
    return 0.19 - 0.007 * z


def load(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(A, "SM_P_%s.glb" % name))
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    for o in new:
        if o.type != 'MESH': bpy.data.objects.remove(o, do_unlink=True)
    o = meshes[0]
    o.parent = None; o.location = (0, 0, 0)
    return o


def used_mat(x):
    """나눈 조각이 실제로 쓰는 재질(슬롯은 원래 것을 다 갖고 있음)."""
    return x.data.materials[x.data.polygons[0].material_index]


def split_by_material(o):
    """재질별로 나눠 {재질 이름: [오브젝트]}."""
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type='MATERIAL')
    out = {}
    for x in bpy.context.selected_objects:
        used = {p.material_index for p in x.data.polygons}
        nm = x.data.materials[list(used)[0]].name if used else "?"
        out.setdefault(nm.split(".")[0], []).append(x)
    return out


def loose_parts(o):
    weld(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type='LOOSE')
    return list(bpy.context.selected_objects)


def bbox(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return lo, hi


def weld(o):
    """glTF 로 받은 메시는 면마다 정점이 갈라져 있어 베벨이 안 먹음 → 겹친 정점 합침."""
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bm.to_mesh(o.data); bm.free()
    for p in o.data.polygons: p.use_smooth = True


def bevel(o, w=0.005, seg=2, angle=35):
    weld(o)
    b = o.modifiers.new("bevel", 'BEVEL'); b.width = w; b.segments = seg
    b.limit_method = 'ANGLE'; b.angle_limit = math.radians(angle); b.harden_normals = True
    PARTS.append(o)


def keep(o):
    PARTS.append(o)


def do_pole(name):
    o = load(name)
    parts = split_by_material(o)
    old = parts.pop("P_pole_concrete") + parts.pop("P_pole_guard")
    con, guard = used_mat(old[0]), used_mat(old[-1])
    for x in old:                                                                          # 원래 기둥·보호대 지움
        bpy.data.objects.remove(x, do_unlink=True)
    # 기둥: 40각, 바닥 테 + 꼭대기 둥근 덮개
    prof = [(0.0, 0.0), (0.196, 0.0), (0.196, 0.06), (pole_r(0.12), 0.12)]
    for z in (1.0, 3.0, 5.0, 7.0, 9.0):
        prof.append((pole_r(z), z))
    top = 10.0
    prof += [(pole_r(top - 0.02), top - 0.02), (0.112, top + 0.02), (0.09, top + 0.05), (0.05, top + 0.07), (0.0, top + 0.075)]
    lathe(con, prof, n=40)
    # 보호대: 원래와 같은 UV(u = 각/360°, v = 아래 0 → 위 1)
    lathe(guard, [(0.2, 0.15), (0.2 - 0.005 * 0.5, 0.975), (0.195, 1.8)], n=40, cap0=False, cap1=False)
    # 보호대 위·아래 테(검정 고무 테두리)
    blk = bpy.data.materials.get("P_pole_black") or mat("P_pole_black", "#26282a", 0.6)
    for z0 in (0.13, 1.79):
        lathe(blk, [(0.199, z0), (0.206, z0 + 0.004), (0.206, z0 + 0.016), (0.199, z0 + 0.02)], n=40, cap0=False, cap1=False)

    steel = parts.pop("P_pole_steel", [])
    st_mat = used_mat(steel[0]) if steel else mat("P_pole_steel", "#7d8186", 0.5, 0.3)
    for s in steel:
        for lp in loose_parts(s):
            lo, hi = bbox(lp)
            d = hi - lo
            is_bolt = 2.5 < lo.z < 8.7 and d.z < 0.04 and max(d.x, d.y) < 0.25 and min(d.x, d.y) < 0.04
            if is_bolt:
                bpy.data.objects.remove(lp, do_unlink=True)
                z = (lo.z + hi.z) / 2
                side = 1 if (lo.y + hi.y) / 2 > 0 else -1
                r = pole_r(z)
                a = Vector((0, side * r * 0.9, z)); b = Vector((0, side * (r + 0.18), z))
                tube(st_mat, a, b, 0.011, 8)
                tube(st_mat, a + (b - a).normalized() * 0.035, a + (b - a).normalized() * 0.06, 0.02, 6)        # 너트
                tube(st_mat, b - (b - a).normalized() * 0.012, b + (b - a).normalized() * 0.006, 0.018, 8)     # 끝 머리
            else:
                bevel(lp, 0.004 if min(d) > 0.02 else 0.0015)
    # 腕金 アームバンド(9.25~9.45 m) + 볼트 머리 둘
    for zc in (9.35, 9.05):
        r = pole_r(zc)
        lathe(st_mat, [(r + 0.002, zc - 0.05), (r + 0.012, zc - 0.045), (r + 0.012, zc + 0.045), (r + 0.002, zc + 0.05)], n=32, cap0=False, cap1=False)
        for yy in (-1, 1):
            tube(st_mat, (0.0, yy * (r + 0.01), zc), (0.0, yy * (r + 0.045), zc), 0.014, 6)
    for nm, objs in parts.items():
        for x in objs:
            if nm in ("P_insulator", "P_lamp_led", "P_wire_hv", "P_wire_lv"):
                keep(x)
            elif nm.startswith("P_pole_plate"):
                bevel(x, 0.002, 2, 30)
            else:
                bevel(x, 0.006, 2, 35)
    return join_parts("SM_P_" + name)


def do_other(name):
    o = load(name)
    parts = split_by_material(o)
    for nm, objs in parts.items():
        for x in objs:
            lo, hi = bbox(x); d = hi - lo
            if nm in ("P_guy_base", "P_term_box", "P_switch_gray"):
                bevel(x, 0.012 if nm == "P_guy_base" else 0.006, 2, 35)
            elif nm in ("P_pole_steel",) and min(d) > 0.02:
                bevel(x, 0.004, 2, 35)
            else:
                keep(x)
    return join_parts("SM_P_" + name)


def stamped(path):
    try:
        with open(path, "rb") as f: head = f.read(20000)
        return STAMP.encode() in head
    except OSError:
        return False


def main():
    for o in list(bpy.data.objects):
        if o.name.startswith("SM_P_"): bpy.data.objects.remove(o, do_unlink=True)
    PARTS.clear()
    done = []
    for i, n in enumerate(POLES + OTHERS):
        path = os.path.join(A, "SM_P_%s.glb" % n)
        if not os.path.exists(path) or stamped(path):
            print("skip", n); continue
        o = do_pole(n) if n in POLES else do_other(n)
        o["hare_detail"] = STAMP
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        print(n, "tris", tris)
        if os.environ.get("HARE_NO_EXPORT") is None:
            bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
            bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_extras=True)
            print("wrote", path)
        o.location.x = -3.0 * (i + 1)
        done.append(o)
    return done


main()
