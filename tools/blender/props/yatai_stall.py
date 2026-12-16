"""불꽃 날 노점(屋台, 「やきそば」) — 블렌더에서 다시 깎은 판. make_props.py 의 저폴리 상자 판을 갈음.

    Blender -b --factory-startup --python tools/blender/props/yatai_stall.py           # → game/assets/props/SM_P_yatai_stall.glb
    (블렌더 MCP 로 띄운 블렌더에서는 이 파일을 그대로 execute_code 로 돌려도 됨 — 장면을 비우고 다시 만듦)

- 크기·원점·앞면은 원래 판과 같음: 바닥 가운데 원점, 앞면 = -y, 카운터 1.8×0.9 m, 높이 2.35 m, 배치 반지름 0.9 m.
- 간판 그림(P_yatai_sign)은 make_props.py 가 만든 원래 glb 에서 가져옴(글 = 지어낸 「やきそば」). 먼저 make_props.py, 그다음 이것.
- 결정적(난수 씨앗 고정). 삼각형 약 1만.
"""
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else "/Users/choigangho/Documents/GitHub/hare-tokidoki-ame/tools/blender/props"
ROOT = os.environ.get("HARE_ROOT") or (os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
                                       if "__file__" in globals() else "/Users/choigangho/Documents/GitHub/hare-tokidoki-ame")
GLB = os.path.join(ROOT, "game/assets/props/SM_P_yatai_stall.glb")
R = random.Random(4)
exec(open(os.path.join(HERE, "blib.py")).read())


# ───────────────────────── 노점 ─────────────────────────
def build():
    # 간판 그림: 원래 glb 에서
    sign_img = None
    if os.path.exists(GLB):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=GLB)
        new = [o for o in bpy.data.objects if o not in before]
        sm = bpy.data.materials.get("P_yatai_sign")
        if sm and sm.node_tree:
            for nd in sm.node_tree.nodes:
                if nd.type == 'TEX_IMAGE' and nd.image: sign_img = nd.image
        if sign_img: sign_img.pack()
        for o in new: bpy.data.objects.remove(o, do_unlink=True)

    wood = mat("P_yatai_wood", "#9a7a52", 0.75)
    wood_d = mat("P_yatai_wood_dark", "#6e5236", 0.8)
    top = mat("P_yatai_top", "#c0c4c6", 0.4, 0.3)
    pipe = mat("P_steel_post", "#8a918c", 0.45, 0.6)
    clamp = mat("P_pipe_clamp", "#b7bcbd", 0.35, 0.7)
    kohaku = mat("P_kohaku", "#ffffff", 0.9, image=stripe_image("P_kohaku", 256, 8, [[0.78, 0.08, 0.07, 1], [0.97, 0.96, 0.94, 1]], 16))
    tarp = mat("P_yatai_cloth", "#c8302a", 0.85)
    hem = mat("P_yatai_hem", "#f2efe8", 0.85)
    iron = mat("P_iron_plate", "#2a2a2a", 0.45, 0.6)
    burner = mat("P_burner", "#55595c", 0.5, 0.5)
    handle = mat("P_spatula_wood", "#b08a5a", 0.7)
    gas = mat("P_gas_bottle", "#c9ccc8", 0.45, 0.2)
    valve = mat("P_brass", "#b8913a", 0.35, 0.9)
    hose = mat("P_hose", "#2c2f33", 0.6)
    lant = mat("P_lantern_paper", "#ffffff", 0.8, emit="#ffb860", emit_str=1.2,
               image=stripe_image("P_lantern_band", 8, 128, [[0.95, 0.93, 0.88, 1]] * 6 + [[0.78, 0.1, 0.08, 1]] + [[0.95, 0.93, 0.88, 1]] * 6 + [[0.78, 0.1, 0.08, 1]], 14, horizontal=True))
    lant_cap = mat("P_lantern_cap", "#1d1d1d", 0.5)
    pack = mat("P_food_pack", "#e8f0f0", 0.15, alpha=0.45)
    cooler = mat("P_cooler", "#2f6fae", 0.5)
    cooler_lid = mat("P_cooler_lid", "#eeeeea", 0.5)
    signm = mat("P_yatai_sign", "#ffffff", 0.9, image=sign_img) if sign_img else mat("P_yatai_sign", "#f6f3ea", 0.9)

    X, Y = 0.9, 0.45          # 카운터 반 크기
    ZC = 0.9                  # 카운터 높이
    # 카운터: 다리 넷 + 앞·옆·뒤 널 + 윗판(스테인리스 덮개)
    for x in (-X + 0.04, X - 0.04):
        for y in (-Y + 0.04, Y - 0.04): box(wood_d, x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0, ZC - 0.03, 0.003)
    pw = 0.15
    for k in range(int(2 * X / pw)):                                                      # 뒤판 널(손님 반대쪽, 보임)
        x0 = -X + k * pw
        box(wood, x0 + 0.002, x0 + pw - 0.002, Y - 0.02, Y, 0.05, ZC - 0.03, 0.004)
    box(wood_d, -X + 0.04, X - 0.04, -Y + 0.06, Y - 0.06, 0.32, 0.34, 0.003)            # 안쪽 선반
    box(wood, -X - 0.02, X + 0.02, -Y - 0.02, Y + 0.02, ZC - 0.03, ZC, 0.006)            # 윗판
    box(top, -X + 0.02, X - 0.02, -Y + 0.02, Y - 0.02, ZC, ZC + 0.006, 0.002)            # 스테인리스 덮개

    # 紅白幕: 앞 + 양옆을 감쌈, 아래로 갈수록 주름
    def skirt(u, v):
        L = 2 * X + 2 * (2 * Y) + 0.08
        s = u * L
        if s < 2 * Y + 0.04:                  # 왼쪽 옆(뒤 → 앞)
            p = (-X - 0.035, Y - s, 0)
            nrm = Vector((-1, 0, 0))
        elif s < 2 * Y + 0.04 + 2 * X:        # 앞
            p = (-X + (s - 2 * Y - 0.04), -Y - 0.035, 0)
            nrm = Vector((0, -1, 0))
        else:                                 # 오른쪽 옆(앞 → 뒤)
            p = (X + 0.035, -Y + (s - 2 * Y - 0.04 - 2 * X), 0)
            nrm = Vector((1, 0, 0))
        z = ZC - 0.035 - v * (ZC - 0.07)
        fold = 0.012 * math.sin(s * 2 * math.pi / 0.16) * (0.35 + 0.65 * v)
        return Vector(p) + nrm * fold + Vector((0, 0, z))
    sk = sheet(kohaku, skirt, 110, 5, "skirt")
    # 줄무늬 폭을 길이에 맞게(u 를 늘림)
    for l in sk.data.uv_layers[0].data: l.uv.x *= 3.3

    # 파이프 틀: 앞 기둥 2.12 m, 뒤 기둥 2.36 m, 위 가로대 + 이음쇠
    zf, zb = 2.12, 2.36
    corners = [(-X, -Y, zf), (X, -Y, zf), (-X, Y, zb), (X, Y, zb)]
    for x, y, z in corners:
        tube(pipe, (x, y, 0.0), (x, y, z), 0.0175, 12)
        tube(clamp, (x, y, -0.004), (x, y, 0.02), 0.03, 12)                               # 발판
        tube(clamp, (x, y, ZC - 0.05), (x, y, ZC + 0.03), 0.024, 12)                       # 카운터 이음쇠
        tube(clamp, (x, y, z - 0.05), (x, y, z + 0.02), 0.024, 12)
    for a, b in ((0, 1), (2, 3), (0, 2), (1, 3)):
        tube(pipe, corners[a], corners[b], 0.016, 12)
    tube(pipe, (-X, -Y, 1.50), (X, -Y, 1.50), 0.014, 10)                                  # 간판 아래 가로대

    # 차양(빨강 천): 앞뒤로 조금 내밀고 가운데 처짐 + 앞 드림(흰 테)
    def roof(u, v):
        x = -X - 0.12 + u * (2 * X + 0.24)
        y = -Y - 0.14 + v * (2 * Y + 0.24)
        t = (y + Y) / (2 * Y)
        z = zf + (zb - zf) * t + 0.03
        z -= 0.035 * math.sin(math.pi * min(max(t, 0), 1)) * (1 - abs(x) / (X + 0.12)) ** 0.5
        return (x, y, z)
    sheet(tarp, roof, 24, 10, "roof")
    def valance(u, v):
        x = -X - 0.12 + u * (2 * X + 0.24)
        sc = 0.03 * abs(math.sin(u * math.pi * 9))                                        # 물결 끝
        return (x, -Y - 0.14 + 0.004 * math.sin(u * 60), zf + 0.03 - 0.035 - v * (0.2 - sc))
    sheet(tarp, valance, 90, 3, "valance")
    sheet(hem, lambda u, v: (-X - 0.12 + u * (2 * X + 0.24), -Y - 0.146, zf - 0.04 - v * 0.025), 2, 1, "hem")

    # 간판: 나무 테 + 그림판(앞 기둥 사이, 가로대에 묶음)
    box(wood_d, -0.84, 0.84, -Y - 0.045, -Y - 0.025, 1.52, 1.86, 0.006)
    sheet(signm, lambda u, v: (-0.81 + u * 1.62, -Y - 0.049, 1.545 + v * 0.29), 1, 1, "sign")
    for x in (-0.6, 0.6):                                                                 # 묶은 끈
        tube(hem, (x, -Y - 0.035, 1.86), (x, -Y, zf - 0.01), 0.004, 4)

    # 철판(테두리 있는) + 버너 상자 + 뒤집개 둘
    box(burner, -0.66, 0.24, -0.24, 0.3, ZC + 0.006, ZC + 0.09, 0.004)
    box(iron, -0.68, 0.26, -0.26, 0.32, ZC + 0.09, ZC + 0.105, 0.003)
    for x0, x1, y0, y1 in ((-0.68, 0.26, 0.30, 0.32), (-0.68, -0.66, -0.26, 0.32), (0.24, 0.26, -0.26, 0.32)):
        box(iron, x0, x1, y0, y1, ZC + 0.105, ZC + 0.135, 0.003)                          # 뒤·옆 테(앞은 트임)
    for x in (-0.25, -0.05):
        rz = Matrix.Rotation(math.radians(15 if x < -0.1 else -10), 3, 'Z')
        box(iron, x - 0.05, x + 0.05, -0.05, 0.05, ZC + 0.107, ZC + 0.110, 0.001, rot=rz, piv=(x, 0, 0))
        tube(handle, (x, 0.03, ZC + 0.11), (x + 0.02, 0.2, ZC + 0.19), 0.011, 8)
    # 볶음면 더미(갈색 낮은 둔덕)
    lathe(mat("P_yakisoba", "#8a5a2c", 0.7), [(0.0, 0.0), (0.16, 0.002), (0.13, 0.025), (0.07, 0.04), (0.0, 0.045)], at=(-0.32, 0.03, ZC + 0.105), n=18)

    # 투명 도시락 팩 더미(오른쪽)
    for k in range(6):
        box(pack, 0.38, 0.58, -0.3 + 0.004 * (k % 2), -0.16 + 0.004 * (k % 2), ZC + 0.006 + k * 0.032, ZC + 0.034 + k * 0.032, 0.004)

    # 초롱 둘(앞 모서리 위 가로대에 매닮)
    for x in (-X - 0.04, X + 0.04):
        z0 = 1.42
        prof = []
        H, Rm = 0.40, 0.15
        for i in range(29):
            t = i / 28
            r = Rm * math.sin(math.pi * (0.1 + 0.8 * t)) / math.sin(math.pi * 0.5)
            r *= 1.0 + (0.03 if i % 2 else -0.01)                                            # 대살 주름
            prof.append((r, t * H))
        lathe(lant, prof, at=(x, -Y - 0.10, z0), n=24, cap0=True, cap1=True)
        lathe(lant_cap, [(0.0, -0.035), (0.075, -0.035), (0.075, 0.01), (0.06, 0.012)], at=(x, -Y - 0.10, z0), n=20)
        lathe(lant_cap, [(0.06, -0.012), (0.075, -0.01), (0.075, 0.035), (0.0, 0.035)], at=(x, -Y - 0.10, z0 + H), n=20)
        tube(clamp, (x, -Y - 0.10, z0 + H + 0.035), (x, -Y - 0.10, zf + 0.0), 0.003, 4)

    # 가스통(뒤 왼쪽 바닥) + 호스
    gx, gy = -0.55, Y + 0.25
    lathe(gas, [(0.0, 0.0), (0.15, 0.0), (0.155, 0.02), (0.155, 0.52), (0.13, 0.6), (0.07, 0.635), (0.0, 0.64)], at=(gx, gy, 0.0), n=24)
    lathe(gas, [(0.10, 0.60), (0.11, 0.60), (0.11, 0.72), (0.10, 0.72)], at=(gx, gy, 0.0), n=16, cap0=False, cap1=False)
    tube(valve, (gx, gy, 0.635), (gx, gy, 0.69), 0.018, 10)
    pts = [Vector((gx, gy, 0.69)), Vector((gx + 0.04, gy - 0.02, 0.76)), Vector((gx + 0.1, gy - 0.15, 0.62)),
           Vector((gx + 0.18, Y - 0.05, 0.45)), Vector((-0.3, 0.2, 0.8)), Vector((-0.25, 0.25, ZC + 0.04))]
    for a, b in zip(pts, pts[1:]): tube(hose, a, b, 0.009, 8)

    # 아이스박스(뒤 오른쪽 바닥)
    box(cooler, 0.25, 0.75, Y + 0.08, Y + 0.42, 0.0, 0.34, 0.02, 3)
    box(cooler_lid, 0.24, 0.76, Y + 0.07, Y + 0.43, 0.34, 0.4, 0.02, 3)

    o = join_parts("SM_P_yatai_stall")
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return o


def main(export=True):
    for o in list(bpy.data.objects):
        if o.name.startswith("SM_P_yatai_stall") or o.name.startswith(("part", "sheet", "skirt", "roof", "valance", "hem", "sign")):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.scene.cursor.location = (0, 0, 0)
    o = build()
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("yatai tris", tris)
    if export:
        export_glb(o, GLB)
    return o


main(export=os.environ.get("HARE_NO_EXPORT") is None)
