"""tools/props/blender 공용 조각(블렌더 안에서 exec). 재질·상자·관·돌림체·천 한 장. 만든 조각은 PARTS 에 쌓임."""
import bpy, bmesh, math
from mathutils import Vector, Matrix

PARTS = []


# ───────────────────────── 재질 ─────────────────────────
def mat(name, color, rough=0.6, metal=0.0, emit=None, emit_str=1.0, image=None, alpha=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bs.outputs[0], out.inputs[0])
    c = [int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    bs.inputs["Base Color"].default_value = (*c, 1)
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Metallic"].default_value = metal
    if image is not None:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = image
        nt.links.new(t.outputs[0], bs.inputs["Base Color"])
    if emit:
        e = [int(emit[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        bs.inputs["Emission Color"].default_value = (*e, 1); bs.inputs["Emission Strength"].default_value = emit_str
    if alpha is not None:
        bs.inputs["Alpha"].default_value = alpha
        m.surface_render_method = 'BLENDED'
    return m


def stripe_image(name, w, h, cols, n, horizontal=False):
    """紅白 줄무늬(세로 n 줄)."""
    im = bpy.data.images.get(name) or bpy.data.images.new(name, w, h)
    px = []
    for y in range(h):
        for x in range(w):
            k = int((y if horizontal else x) * n / (h if horizontal else w)) % len(cols)
            px += cols[k]
    im.pixels = px
    im.pack()
    return im


# ───────────────────────── 조각 ─────────────────────────
def obj_from_bm(bm, m, name="part", bevel=0.0, seg=2, smooth=True):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    if me.uv_layers: me.uv_layers[0].name = "UVMap"                                  # bmesh 기본 이름(Float2) → 합칠 때 다른 조각 UV 와 맞춤
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    if bevel > 0:
        b = o.modifiers.new("bevel", 'BEVEL'); b.width = bevel; b.segments = seg; b.limit_method = 'ANGLE'
        b.harden_normals = True
    PARTS.append(o)
    return o


def box(m, x0, x1, y0, y1, z0, z1, bevel=0.004, seg=2, rot=None, piv=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    S = Matrix.Diagonal(((x1 - x0), (y1 - y0), (z1 - z0), 1))
    bmesh.ops.transform(bm, matrix=S, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), verts=bm.verts)
    if rot is not None:
        bmesh.ops.rotate(bm, cent=Vector(piv), matrix=rot, verts=bm.verts)
    return obj_from_bm(bm, m, bevel=bevel, seg=seg, smooth=False)


def tube(m, a, b, r, n=12, r2=None, caps=True):
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=d.length, calc_uvs=True)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bmesh.ops.rotate(bm, cent=Vector(), matrix=q.to_matrix(), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(a + b) / 2, verts=bm.verts)
    return obj_from_bm(bm, m)


def lathe(m, prof, at=(0, 0, 0), n=24, cap0=True, cap1=True, smooth=True):
    """prof = [(반지름, z)], u = 각, v = 높이 비율."""
    bm = bmesh.new(); uv = bm.loops.layers.uv.new()
    rings = []
    for r, z in prof:
        rings.append([bm.verts.new((at[0] + r * math.cos(2 * math.pi * k / n), at[1] + r * math.sin(2 * math.pi * k / n), at[2] + z)) for k in range(n)])
    z0, z1 = prof[0][1], prof[-1][1]
    for i in range(len(rings) - 1):
        for k in range(n):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]))
            for l, (uu, vv) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))):
                l[uv].uv = (uu / n, (prof[vv][1] - z0) / max(z1 - z0, 1e-6))
    if cap0 and prof[0][0] > 0: bm.faces.new(list(reversed(rings[0])))
    if cap1 and prof[-1][0] > 0: bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, m, smooth=smooth)


def sheet(m, fn, nu, nv, name="sheet", smooth=True):
    """fn(u, v) → (x, y, z), u·v ∈ [0, 1]. 양면(재질 쪽에서)."""
    bm = bmesh.new(); uv = bm.loops.layers.uv.new()
    V = [[bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            f = bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            for l, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                l[uv].uv = (a / nu, b / nv)
    o = obj_from_bm(bm, m, name=name, smooth=smooth)
    s = o.modifiers.new("thick", 'SOLIDIFY'); s.thickness = 0.004; s.offset = 0
    return o




def join_parts(name):
    """PARTS 를 모디파이어 적용해 하나로 합치고 UV 이름을 UVMap 으로(bmesh 기본 이름 Float2 면 그림이 안 붙음)."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in PARTS: o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    if o.data.uv_layers:
        uvl = o.data.uv_layers[0]; uvl.name = "UVMap"; o.data.uv_layers.active = uvl; uvl.active_render = True
    PARTS.clear()
    return o


def export_glb(o, path):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    print("wrote", path)
