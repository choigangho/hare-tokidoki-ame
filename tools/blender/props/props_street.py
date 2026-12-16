"""길가 소품 셋을 블렌더에서 다시 지음: 자판기·둥근 우체통·커브미러. make_props.py 의 저폴리 판을 갈음.

    Blender -b --factory-startup --python tools/blender/props/props_street.py [-- 이름 ...]   # → game/assets/props/SM_P_<이름>.glb
    (블렌더 MCP 창에서는 execute_code 로 그대로. HARE_ONLY=vending_machine 처럼 골라 돌릴 수 있음)

- 크기·원점(바닥 가운데)·앞면(-y)·배치는 원래와 같음. 원래 glb 의 그림(자판기 진열 그림·우체통 수거 시간표)은 가져다 씀.
- 이름·글은 지어낸 것만(상표·로고 없음).
"""
import bpy, bmesh, math, os, sys, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else "/Users/choigangho/Documents/GitHub/hare-tokidoki-ame/tools/blender/props"
ROOT = os.environ.get("HARE_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
A = os.path.join(ROOT, "game/assets/props")
exec(open(os.path.join(HERE, "blib.py")).read())


def old_image(name, matname):
    """원래 glb 에서 재질 matname(| 로 여럿) 의 그림을 꺼냄(장면엔 안 남김)."""
    path = os.path.join(A, "SM_P_%s.glb" % name)
    if not os.path.exists(path): return None
    before = set(bpy.data.objects); mats_before = set(bpy.data.materials)
    bpy.ops.import_scene.gltf(filepath=path)
    img = None
    for m in bpy.data.materials:
        if m in mats_before or not m.name.startswith(tuple(matname.split("|"))) or not m.node_tree: continue
        for nd in m.node_tree.nodes:
            if nd.type == 'TEX_IMAGE' and nd.image: img = nd.image
    for o in [o for o in bpy.data.objects if o not in before]: bpy.data.objects.remove(o, do_unlink=True)
    for m in [m for m in bpy.data.materials if m not in mats_before]: bpy.data.materials.remove(m)
    if img:
        img.name = matname.split("|")[0] + "_img"; img.pack()
    return img


def arc_panel(m, r0, r1, a0, a1, z0, z1, n=8, bevel=0.0):
    """원통 둘레를 따라 휜 판(각 a0→a1 도, 반지름 r0→r1, 높이 z0→z1). 각 0 = +x, -90 = 앞(-y)."""
    bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
    ring = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        c, s = math.cos(a), math.sin(a)
        ring.append([bm.verts.new((r * c, r * s, z)) for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1))])
    for i in range(n):
        for k in range(4):
            bm.faces.new((ring[i][k], ring[i + 1][k], ring[i + 1][(k + 1) % 4], ring[i][(k + 1) % 4]))
    bm.faces.new(ring[0]); bm.faces.new(list(reversed(ring[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = obj_from_bm(bm, m, bevel=bevel)
    for p in o.data.polygons: p.use_smooth = True
    return o


def uv_rect(o, u0, v0, u1, v1):
    """판 한 장(sheet 1×1)의 UV 를 그림 한 부분으로."""
    for l in o.data.uv_layers[0].data:
        l.uv = (u0 + (u1 - u0) * l.uv.x, v0 + (v1 - v0) * l.uv.y)


# ═════════════════════════ 자판기 ═════════════════════════
def vending_machine():
    disp = old_image("vending_machine", "P_vm_display|P_vm_strip")      # 다시 돌릴 땐 이 판의 P_vm_strip 에서
    W, D, H = 1.0, 0.72, 1.83
    side = mat("P_vm_side", "#3d6aa8", 0.35, 0.1)
    body = mat("P_vm_body", "#ecebe6", 0.35, 0.05)
    dark = mat("P_vm_dark", "#202224", 0.5)
    inner = mat("P_vm_inner", "#f3f3ef", 0.6, emit="#e8ecf0", emit_str=0.6)
    glass = mat("P_vm_glass", "#dfe8ec", 0.05, alpha=0.12)
    chrome = mat("P_chrome", "#c2c5c8", 0.25, 0.9)
    btn = mat("P_vm_btn", "#f2f2ee", 0.3, emit="#ffffff", emit_str=0.4)
    btn_on = mat("P_vm_btn_on", "#ff6a3a", 0.3, emit="#ff4a20", emit_str=1.5)
    led = mat("P_vm_led", "#1a2a18", 0.3, emit="#40ff60", emit_str=1.2)
    flap = mat("P_vm_flap", "#3a3e42", 0.15, alpha=0.75)
    strip = mat("P_vm_strip", "#ffffff", 0.5, image=disp) if disp else mat("P_vm_strip", "#1d4f9a", 0.5)
    header = mat("P_vm_header", "#ffffff", 0.4, emit="#f4f8ff", emit_str=1.0)
    yf = -D / 2                                                                     # 앞면
    # 몸통(옆·뒤 파랑) + 받침 + 발
    box(side, -W / 2, W / 2, yf + 0.21, D / 2, 0.06, H, 0.02, 3)                   # 진열 칸 뒤부터(앞 0.2 m 는 문)
    box(dark, -W / 2 + 0.02, W / 2 - 0.02, yf + 0.04, D / 2 - 0.02, 0.0, 0.07, 0.006)
    for x in (-0.42, 0.42):
        for y in (yf + 0.1, D / 2 - 0.08): tube(dark, (x, y, -0.01), (x, y, 0.02), 0.025, 10)
    # 앞문(흰): 진열창 둘레를 조각으로(창 자리는 비움)
    wx0, wx1, wz0, wz1 = -0.46, 0.30, 0.96, 1.72
    fy0, fy1 = yf, yf + 0.2
    box(body, -W / 2, W / 2, fy0, fy1, 0.06, wz0, 0.01)                            # 아래
    box(body, -W / 2, W / 2, fy0, fy1, wz1, H - 0.08, 0.01)                         # 위
    box(body, -W / 2, wx0, fy0, fy1, wz0, wz1, 0.006)                               # 왼
    box(body, wx1, W / 2, fy0, fy1, wz0, wz1, 0.006)                                # 오른(조작판)
    box(header, -W / 2 + 0.03, W / 2 - 0.03, fy0 - 0.004, fy0 + 0.02, H - 0.075, H - 0.012, 0.006)   # 위 불빛 띠
    box(body, -W / 2, W / 2, fy0, fy1, H - 0.08, H, 0.012)
    # 진열 칸(안쪽 벽·선반 셋·상품 24)
    iy = yf + 0.2
    box(inner, wx0, wx1, iy, iy + 0.01, wz0, wz1, 0.0)
    for x in (wx0, wx1): box(inner, x - 0.005, x + 0.005, fy0 + 0.03, iy, wz0, wz1, 0.0)
    box(inner, wx0, wx1, fy0 + 0.03, iy, wz1 - 0.01, wz1, 0.0)
    rows = [1.475, 1.22, 0.965]                                                     # 선반 윗면
    R = random.Random(11)
    cols = ["#c03a2b", "#2c6fb6", "#2f8f4e", "#e0a020", "#6b4a2b", "#d8d8d8", "#8a2c7a", "#e06030", "#1f2f4f", "#f0e6c8"]
    cmats = [mat("P_vm_drink_%d" % i, c, 0.3, 0.2 if i % 3 == 0 else 0.0) for i, c in enumerate(cols)]
    cap_w = mat("P_vm_cap", "#f4f4f0", 0.4)
    pet = mat("P_vm_pet", "#d8eef2", 0.05, alpha=0.35)
    for r, zs in enumerate(rows):
        box(inner, wx0, wx1, fy0 + 0.035, iy, zs - 0.012, zs, 0.003)
        # 값·온도 띠(원래 진열 그림의 띠 부분: 512×420 에서 위 y0+98~y0+132)
        y0px = 20 + r * 135
        s = sheet(strip, lambda u, v, zs=zs: (wx0 + u * (wx1 - wx0), fy0 + 0.032, zs - 0.05 + v * 0.036), 1, 1, "strip")
        s.modifiers.clear()
        uv_rect(s, 0.0, 1 - (y0px + 132) / 420, 1.0, 1 - (y0px + 98) / 420)
        for k in range(8):
            x = wx0 + 0.048 + k * 0.0945
            cm = cmats[R.randrange(len(cmats))]
            kind = R.random()
            if kind < 0.45:                                                         # 캔 350 ml
                lathe(cm, [(0.0, 0), (0.028, 0), (0.033, 0.008), (0.033, 0.11), (0.027, 0.122), (0.0, 0.122)], at=(x, iy - 0.06, zs), n=14)
            elif kind < 0.8:                                                        # 페트 500 ml
                lathe(pet, [(0.0, 0), (0.032, 0), (0.034, 0.02), (0.034, 0.13), (0.03, 0.16), (0.013, 0.19), (0.013, 0.2), (0.0, 0.2)], at=(x, iy - 0.06, zs), n=14)
                lathe(cm, [(0.0352, 0.05), (0.0352, 0.115)], at=(x, iy - 0.06, zs), n=14, cap0=False, cap1=False)
                lathe(cap_w, [(0.0, 0.2), (0.015, 0.2), (0.015, 0.218), (0.0, 0.218)], at=(x, iy - 0.06, zs), n=10)
            else:                                                                   # 보틀 캔(커피)
                lathe(cm, [(0.0, 0), (0.03, 0), (0.031, 0.1), (0.02, 0.13), (0.016, 0.145), (0.0, 0.145)], at=(x, iy - 0.06, zs), n=14)
                lathe(cap_w, [(0.0, 0.145), (0.017, 0.145), (0.017, 0.158), (0.0, 0.158)], at=(x, iy - 0.06, zs), n=10)
            # 누름 단추(띠 아래, 문 밖)
            box(btn_on if (r == 2 and k == 5) else btn, x - 0.02, x + 0.02, fy0 - 0.008, fy0, zs - 0.075, zs - 0.058, 0.0)
    sg = sheet(glass, lambda u, v: (wx0 + u * (wx1 - wx0), fy0 + 0.004, wz0 + v * (wz1 - wz0)), 1, 1, "glass"); sg.modifiers.clear()
    # 조작판(오른쪽): 돈 넣는 곳·지폐·거스름 레버·LED 창
    cx = (wx1 + W / 2) / 2
    box(dark, cx - 0.06, cx + 0.06, fy0 - 0.012, fy0, 1.5, 1.56, 0.004)
    box(led, cx - 0.05, cx + 0.05, fy0 - 0.014, fy0 - 0.011, 1.51, 1.55, 0.001)
    box(chrome, cx - 0.03, cx + 0.03, fy0 - 0.02, fy0, 1.36, 1.43, 0.006)
    box(dark, cx - 0.004, cx + 0.004, fy0 - 0.022, fy0 - 0.018, 1.37, 1.42, 0.001)  # 동전 구멍
    box(chrome, cx - 0.065, cx + 0.065, fy0 - 0.02, fy0, 1.2, 1.26, 0.006)
    box(dark, cx - 0.05, cx + 0.05, fy0 - 0.022, fy0 - 0.018, 1.225, 1.235, 0.001)  # 지폐 구멍
    box(chrome, cx - 0.02, cx + 0.02, fy0 - 0.03, fy0, 1.08, 1.12, 0.008)            # 거스름 레버
    box(dark, cx - 0.06, cx + 0.06, fy0 - 0.005, fy0 + 0.04, 0.62, 0.72, 0.006)      # 거스름 받이(오목)
    box(chrome, cx - 0.065, cx + 0.065, fy0 - 0.012, fy0, 0.6, 0.62, 0.004)
    # 꺼내는 곳(오목 + 기운 가림판) + 아래 통풍 줄
    box(dark, -0.44, 0.24, fy0 - 0.004, fy0 + 0.16, 0.14, 0.36, 0.01)
    box(chrome, -0.45, 0.25, fy0 - 0.012, fy0, 0.36, 0.38, 0.004)
    box(flap, -0.43, 0.23, fy0 - 0.005, fy0 + 0.0, 0.16, 0.355, 0.004, rot=Matrix.Rotation(math.radians(-12), 3, 'X'), piv=(0, fy0, 0.355))
    for k in range(6):
        box(dark, -0.44, 0.44, fy0 - 0.003, fy0 + 0.002, 0.075 + k * 0.01, 0.079 + k * 0.01, 0.0)
    return join_parts("SM_P_vending_machine")


# ═════════════════════════ 둥근 우체통 ═════════════════════════
def postbox_round():
    plate_img = old_image("postbox_round", "P_post_plate")
    red = mat("P_post_red", "#b8231c", 0.4, 0.05)
    dark = mat("P_post_slot", "#151515", 0.8)
    con = mat("P_concrete", "#9a9893", 0.95)
    iron = mat("P_post_iron", "#2b2b2b", 0.5, 0.4)
    plate = mat("P_post_plate", "#ffffff", 0.5, image=plate_img) if plate_img else mat("P_post_plate", "#f2efe6", 0.5)
    n = 48
    box(con, -0.25, 0.25, -0.25, 0.25, 0.0, 0.08, 0.015, 3)                         # 콘크리트 받침
    lathe(red, [(0.0, 0.08), (0.19, 0.08), (0.205, 0.095), (0.2, 0.12), (0.2, 1.17), (0.205, 1.18),   # 몸통 + 아래 굽
                (0.225, 1.195), (0.228, 1.21), (0.226, 1.235), (0.2, 1.25), (0.17, 1.29), (0.12, 1.33), (0.06, 1.355), (0.0, 1.362)], n=n)
    for z in (0.5, 1.1):                                                            # 둘레 띠
        lathe(red, [(0.2, z), (0.207, z + 0.004), (0.207, z + 0.026), (0.2, z + 0.03)], n=n, cap0=False, cap1=False)
    # 투입구 둘(앞, 둘레를 따라 휨) + 차양
    for a in (-104, -76):
        arc_panel(dark, 0.196, 0.202, a - 11, a + 11, 1.015, 1.042, n=6)
        arc_panel(red, 0.2, 0.238, a - 13, a + 13, 1.045, 1.062, n=8, bevel=0.003)
        arc_panel(red, 0.2, 0.214, a - 13.5, a - 12, 1.0, 1.062, n=1)               # 차양 옆 볼
        arc_panel(red, 0.2, 0.214, a + 12, a + 13.5, 1.0, 1.062, n=1)
    # 아래 꺼내는 문(앞): 둘레 홈 + 열쇠 구멍 + 손잡이
    for z0, z1 in ((0.2, 0.205), (0.465, 0.47)):
        arc_panel(dark, 0.197, 0.2015, -122, -58, z0, z1, n=10)
    for a in (-122.5, -57.5):
        arc_panel(dark, 0.197, 0.2015, a - 0.6, a + 0.6, 0.2, 0.47, n=1)
    arc_panel(iron, 0.2, 0.208, -95, -85, 0.36, 0.4, n=3, bevel=0.002)
    arc_panel(dark, 0.207, 0.209, -91.2, -88.8, 0.37, 0.39, n=1)
    # 수거 시간표 판(조금 휜 흰 판)
    o = arc_panel(plate, 0.2, 0.204, -113, -67, 0.61, 0.83, n=8)
    bm = bmesh.new(); bm.from_mesh(o.data); uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for l in f.loops:
            co = l.vert.co; a = math.degrees(math.atan2(co.y, co.x))
            l[uvl].uv = ((a + 113) / 46, (co.z - 0.61) / 0.22)
    bm.to_mesh(o.data); bm.free()
    return join_parts("SM_P_postbox_round")


# ═════════════════════════ 커브미러 ═════════════════════════
def curve_mirror():
    org = mat("P_mirror_orange", "#e0661c", 0.45)
    face = mat("P_mirror_face", "#dfe6ea", 0.1, 0.8)          # 하늘 반사 없는 곳에서 새까매지지 않게
    blk = mat("P_mirror_black", "#1e1e1e", 0.6)
    st = mat("P_mirror_steel", "#9aa0a4", 0.4, 0.6)
    # 기둥 Ø76 + 꼭대기 마개 + 땅 박힌 곳 테
    lathe(org, [(0.0, -0.3), (0.038, -0.3), (0.038, 2.86), (0.034, 2.875), (0.02, 2.885), (0.0, 2.888)], n=20)
    lathe(blk, [(0.040, 0.0), (0.041, 0.005), (0.041, 0.06), (0.040, 0.065)], n=20, cap0=False, cap1=False)
    # 거울 머리: 기둥에서 앞(-y)으로 팔 둘, 거울 Ø0.8 가 6° 숙임
    cz, cy = 2.55, -0.16
    tilt = Matrix.Rotation(math.radians(90 - 6), 4, 'X')
    head = []
    def H(o):
        head.append(o); return o
    H(lathe(org, [(0.0, -0.075), (0.22, -0.07), (0.36, -0.045), (0.415, -0.02), (0.425, 0.0), (0.425, 0.025)], n=40, cap1=False))  # 뒷덮개(오목한 등)
    H(lathe(org, [(0.39, 0.02), (0.43, 0.02), (0.432, 0.035), (0.39, 0.035)], n=40, cap0=False, cap1=False))                   # 테두리
    H(lathe(face, [(0.0, 0.055), (0.15, 0.052), (0.28, 0.044), (0.37, 0.033), (0.395, 0.028)], n=40, cap0=False))           # 볼록 거울
    H(lathe(blk, [(0.392, 0.026), (0.397, 0.03), (0.397, 0.036)], n=40, cap0=False, cap1=False))                              # 고무 테
    H(arc_panel(org, 0.43, 0.432, 25, 155, 0.035, 0.13, n=12))                                                                 # 위 차양(빗물)
    for o in head:
        o.data.transform(tilt)
        o.data.transform(Matrix.Translation((0, cy, cz)))
    # 받침 팔 + 기둥 고정 띠
    for z in (2.43, 2.67):
        tube(st, (0, -0.03, z), (0, cy + 0.03, z + (cz - z) * 0.1), 0.016, 10)
        lathe(st, [(0.039, z - 0.03), (0.046, z - 0.027), (0.046, z + 0.027), (0.039, z + 0.03)], n=20, cap0=False, cap1=False)
        for x in (-0.05, 0.05): tube(st, (x, 0.04, z), (x, 0.06, z), 0.008, 6)                                               # 볼트
    tube(st, (0, cy + 0.04, 2.43), (0, cy + 0.04, 2.67), 0.02, 10)                                                            # 거울 뒤 세로대
    return join_parts("SM_P_curve_mirror")


BUILDERS = dict(vending_machine=vending_machine, postbox_round=postbox_round, curve_mirror=curve_mirror)


def main():
    only = os.environ.get("HARE_ONLY")
    names = only.split(",") if only else (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(BUILDERS))
    for i, n in enumerate(names):
        for o in list(bpy.data.objects):
            if o.name.startswith("SM_P_" + n): bpy.data.objects.remove(o, do_unlink=True)
        PARTS.clear()
        o = BUILDERS[n]()
        print(n, "tris", sum(len(p.vertices) - 2 for p in o.data.polygons))
        if os.environ.get("HARE_NO_EXPORT") is None:
            export_glb(o, os.path.join(A, "SM_P_%s.glb" % n))
        o.location.x = 2.0 * i


main()
