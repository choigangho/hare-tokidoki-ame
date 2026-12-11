"""낡은 금속 손전등(상표 없음) → assets/props_v10/SM_Flashlight.glb. 원점 = 손에 쥐는 곳, Godot 에서 빛이 나가는 앞 = -Z, 스위치 = +Y.
노드: Body·Lens(유리)·Bulb·Switch.  Blender -b --factory-startup --python tools/props/flashlight.py"""
import bpy, os, math
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rng = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
# 옆모습(앞뒤 y, 반지름) m — 뒤(-)에서 앞(+)으로
P = [(-.092, .0), (-.092, .0105), (-.090, .0135), (-.086, .0150)]
for i in range(7): y = -.084 + i * .0026; P += [(y, .0156), (y + .0013, .0149)]        # 뒤뚜껑 홈
P += [(-.064, .0158), (-.0632, .0146), (-.0618, .0146), (-.061, .0156)]
for i in range(30): y = -.058 + i * .0030; P += [(y, .0157), (y + .0007, .0160), (y + .0017, .0160), (y + .0024, .0154)]  # 손잡이 골
P += [(.035, .0157), (.048, .0157), (.0486, .0168), (.051, .0168), (.0516, .0158), (.058, .0165), (.068, .0205), (.080, .0255), (.087, .0270), (.0876, .0280), (.0900, .0280), (.0908, .0268)]
for i in range(5): y = .092 + i * .0026; P += [(y, .0284), (y + .0013, .0276)]
P += [(.1052, .0284), (.1066, .0278), (.1068, .0262), (.1040, .0252), (.1040, .0245)]          # 앞 테
REFL = [(.1036, .0246), (.098, .0225), (.090, .0180), (.084, .0120), (.0815, .0060), (.0815, .0)]  # 반사판
def lathe(n, prof, N, v0=0.0, v1=1.0):
    L = np.concatenate([[0], np.cumsum([math.dist(a, b) for a, b in zip(prof, prof[1:])])]); L = v0 + (v1 - v0) * L / L[-1]
    vs = [(r * math.sin(2 * math.pi * k / N), y, r * math.cos(2 * math.pi * k / N)) for y, r in prof for k in range(N)]
    fs = [(j * N + k, j * N + (k + 1) % N, (j + 1) * N + (k + 1) % N, (j + 1) * N + k) for j in range(len(prof) - 1) for k in range(N)]
    me = bpy.data.meshes.new(n); me.from_pydata(vs, [], fs); uv = me.uv_layers.new(name="UV").data; i = 0
    for j in range(len(prof) - 1):
        for k in range(N):
            for u, v in ((k, L[j]), (k + 1, L[j]), (k + 1, L[j + 1]), (k, L[j + 1])): uv[i].uv = (u / N, v); i += 1
    for q in me.polygons: q.use_smooth = True
    o = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(o); me.validate(); return o, L
def finish(o, ang=40):
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(ang))
    except Exception: pass
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    o.select_set(False)
body, L = lathe("Body", P, 48)
# 겉감: 길이(v)마다 튀어나온 정도 → 모서리 칠이 닳아 쇠가 드러남
W = H = 1024; v = np.linspace(0, 1, H); r = np.interp(v, L, [p[1] for p in P]); k = np.ones(61) / 61
edge = np.clip((r - np.convolve(np.pad(r, 30, "edge"), k, "valid")) / .0007, 0, 1)[:, None]
def blur(a, n):
    for ax in (0, 1):
        f = np.ones(n) / n; a = np.apply_along_axis(lambda x: np.convolve(np.concatenate([x[-n:], x, x[:n]]), f, "same")[n:-n], ax, a)
    return (a - a.mean()) / (a.std() + 1e-9)
n1, n2, n3 = blur(rng.random((H, W)), 61), blur(rng.random((H, W)), 13), blur(rng.random((H, W)), 3)
wear = 1 / (1 + np.exp(-4 * (edge * 2.0 + 0.55 * n1 + 0.35 * n2 - 1.25)))
scr = np.zeros((H, W))
for _ in range(170):
    x, y = rng.integers(0, W), rng.integers(0, H); ln = rng.integers(8, 90); a = rng.normal(0.2, 0.7); s = rng.uniform(.3, 1)
    for t in range(ln): scr[int(y + t * math.sin(a)) % H, int(x + t * math.cos(a)) % W] = s
wear = np.clip(wear + scr * .8, 0, 1); rust = np.clip(0.9 * n1 * 0.6 + 0.5 * n2 - 0.75, 0, 1) * (1 - 0.5 * wear)
paint, steel, rs = np.array([.085, .10, .085]), np.array([.46, .45, .43]), np.array([.20, .085, .035])
c = paint * (1 + .10 * n2[..., None] + .05 * n3[..., None]); c = c * (1 - wear[..., None]) + steel * (1 + .06 * n3[..., None]) * wear[..., None]; c = c * (1 - rust[..., None]) + rs * (1 + .25 * n3[..., None]) * rust[..., None]
rough = np.clip(.50 + .05 * n2 - .14 * wear + .35 * rust, .2, 1); met = np.clip(wear * (1 - rust), 0, 1)
def img(n, a, srgb):
    im = bpy.data.images.new(n, W, H); im.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    a = np.clip(a, 0, 1); a = np.where(a < .0031308, a * 12.92, 1.055 * np.power(np.maximum(a, 1e-6), 1 / 2.4) - .055) if srgb else a
    im.pixels.foreach_set(np.dstack([a, np.ones((H, W))]).astype(np.float32).ravel()); im.pack(); return im
def mat(n, col=(1, 1, 1), ro=.5, me=0., al=1., emi=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = ro; b.inputs["Metallic"].default_value = me; b.inputs["Alpha"].default_value = al
    if emi: b.inputs["Emission Color"].default_value = (*emi, 1); b.inputs["Emission Strength"].default_value = 1.0
    if al < 1:
        try: m.surface_render_method = "BLENDED"
        except Exception: pass
    return m, b
m, b = mat("FL_Metal"); nt = m.node_tree
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img("fl_albedo", c, True); nt.links.new(tx.outputs[0], b.inputs["Base Color"])
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img("fl_orm", np.dstack([np.ones((H, W)), rough, met]), False); sp = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(tx.outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs["Roughness"]); nt.links.new(sp.outputs[2], b.inputs["Metallic"])
body.data.materials.append(m); finish(body, 35)
re, _ = lathe("Reflector", REFL, 40); re.data.materials.append(mat("FL_Reflector", (.75, .74, .70), .16, 1.)[0]); finish(re)
bu, _ = lathe("Bulb", [(.0815, .0045), (.086, .0048), (.089, .0040), (.0915, .0022), (.0922, .0)], 20); bu.data.materials.append(mat("FL_Bulb", (1, .86, .62), .2, 0, 1, (1, .80, .50))[0]); finish(bu)
le, _ = lathe("Lens", [(.1038, .0250), (.1046, .0160), (.1049, .0)], 40); le.data.materials.append(mat("FL_Glass", (.80, .84, .80), .08, 0, .22)[0]); finish(le)
rub = mat("FL_Switch", (.030, .028, .026), .6)[0]
def box(n, loc, s, mt, bev):
    bpy.ops.mesh.primitive_cube_add(location=loc); o = bpy.context.object; o.name = n; o.scale = [x / 2 for x in s]; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    md = o.modifiers.new("b", "BEVEL"); md.width = bev; md.segments = 3; bpy.ops.object.modifier_apply(modifier="b"); o.data.materials.append(mt)
    for q in o.data.polygons: q.use_smooth = True
    return o
pl = box("SwitchPlate", (0, .041, .0155), (.0125, .0230, .0036), m, .0012)
sw = box("Switch", (0, .0385, .0185), (.0078, .0095, .0038), rub, .0011)      # 앞(+y)으로 3 mm 밀면 켜짐
for o in (pl, sw): finish(o)
# 뒤 고리
bpy.ops.mesh.primitive_torus_add(major_radius=.0075, minor_radius=.0011, location=(0, -.097, -.004), rotation=(0, math.pi / 2, 0)); tr = bpy.context.object; tr.name = "Ring"; tr.data.materials.append(m); finish(tr)
root = bpy.data.objects.new("SM_Flashlight", None); bpy.context.collection.objects.link(root)
for o in (body, re, bu, le, pl, sw, tr): o.parent = root
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets/props_v10/SM_Flashlight.glb"), export_format="GLB", export_yup=True, export_animations=False)
