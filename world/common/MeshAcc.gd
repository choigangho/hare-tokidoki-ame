class_name MeshAcc
extends RefCounted
## Mesh accumulator: append primitives (boxes, cylinders, extruded profiles, quads) grouped by material,
## then `build()` one MeshInstance3D with one surface per material. UVs are in metres so tiling
## materials/shaders read at real-world scale. Optional `xf` transforms everything appended.

var _st := {}        # Material -> SurfaceTool
var xf := Transform3D.IDENTITY

func _s(mat: Material) -> SurfaceTool:
	var st: SurfaceTool = _st.get(mat)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[mat] = st
	return st

var _pend: Array = []

## Vertices are buffered per triangle; each triangle is wound automatically so its front face
## agrees with the supplied normal (Godot front faces are clockwise).
func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2) -> void:
	_pend.append([xf * p, (xf.basis * n).normalized(), uv])
	if _pend.size() < 3:
		return
	var a: Array = _pend[0]; var b: Array = _pend[1]; var c: Array = _pend[2]
	_pend.clear()
	var cr: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	var navg: Vector3 = a[1] + b[1] + c[1]
	var order := [a, c, b] if cr.dot(navg) > 0.0 else [a, b, c]
	for v in order:
		st.set_normal(v[1]); st.set_uv(v[2]); st.add_vertex(v[0])

## Quad a-b-c-d counter-clockwise when seen from the front. UVs computed from edge lengths.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Material, uv0 := Vector2.ZERO, uv_scale := 1.0) -> void:
	var st := _s(mat)
	var n := (b - a).cross(d - a).normalized()
	var w := (b - a).length() * uv_scale
	var h := (d - a).length() * uv_scale
	var ua := uv0
	var ub := uv0 + Vector2(w, 0)
	var uc := uv0 + Vector2(w, -h)
	var ud := uv0 + Vector2(0, -h)
	for pair in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		_v(st, pair[0], n, pair[1])

## Triangle with explicit (smooth) normals.
func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, mat: Material) -> void:
	var st := _s(mat)
	_v(st, a, na, Vector2(a.x + a.z, a.y)); _v(st, b, nb, Vector2(b.x + b.z, b.y)); _v(st, c, nc, Vector2(c.x + c.z, c.y))

## Quad with explicit UVs and one shared normal for all four corners (foliage cards).
func card(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, mat: Material) -> void:
	var st := _s(mat)
	_v(st, a, n, Vector2(0, 1)); _v(st, b, n, Vector2(1, 1)); _v(st, c, n, Vector2(1, 0))
	_v(st, a, n, Vector2(0, 1)); _v(st, c, n, Vector2(1, 0)); _v(st, d, n, Vector2(0, 0))

## Axis-aligned (in local basis `b`) box centred at `c` with full size `s`.
func box(c: Vector3, s: Vector3, mat: Material, b := Basis.IDENTITY, faces := 63) -> void:
	var h := s * 0.5
	var X := b.x * h.x
	var Y := b.y * h.y
	var Z := b.z * h.z
	# world-ish uv origin so neighbouring boxes do not repeat identically
	var o := Vector2(c.x + c.z, c.y)
	if faces & 1:  quad(c + X - Y + Z, c + X - Y - Z, c + X + Y - Z, c + X + Y + Z, mat, o)   # +x
	if faces & 2:  quad(c - X - Y - Z, c - X - Y + Z, c - X + Y + Z, c - X + Y - Z, mat, o)   # -x
	if faces & 4:  quad(c - X + Y + Z, c + X + Y + Z, c + X + Y - Z, c - X + Y - Z, mat, o)   # +y
	if faces & 8:  quad(c - X - Y - Z, c + X - Y - Z, c + X - Y + Z, c - X - Y + Z, mat, o)   # -y
	if faces & 16: quad(c - X - Y + Z, c + X - Y + Z, c + X + Y + Z, c - X + Y + Z, mat, o)   # +z
	if faces & 32: quad(c + X - Y - Z, c - X - Y - Z, c - X + Y - Z, c + X + Y - Z, mat, o)   # -z

## Box between two points (thin beams, rails, wires). `up` orients the cross-section.
func beam(p0: Vector3, p1: Vector3, w: float, h: float, mat: Material, up := Vector3.UP) -> void:
	var d := p1 - p0
	var L := d.length()
	if L < 0.0001: return
	var f := d / L
	var side := f.cross(up)
	if side.length() < 0.01: side = f.cross(Vector3.RIGHT)
	side = side.normalized()
	var u := side.cross(f).normalized()
	box((p0 + p1) * 0.5, Vector3(w, h, L), mat, Basis(side, u, f))

## Cylinder from p0 to p1.
func cyl(p0: Vector3, p1: Vector3, r: float, mat: Material, seg := 10, caps := true, r1 := -1.0) -> void:
	if r1 < 0.0: r1 = r
	var st := _s(mat)
	var d := p1 - p0
	var L := d.length()
	if L < 0.0001: return
	var f := d / L
	var a := f.cross(Vector3.UP)
	if a.length() < 0.01: a = f.cross(Vector3.RIGHT)
	a = a.normalized()
	var bb := f.cross(a).normalized()
	for i in seg:
		var t0 := TAU * i / seg
		var t1 := TAU * (i + 1) / seg
		var n0 := a * cos(t0) + bb * sin(t0)
		var n1 := a * cos(t1) + bb * sin(t1)
		var u0 := float(i) / seg * TAU * r
		var u1 := float(i + 1) / seg * TAU * r
		_v(st, p0 + n0 * r, n0, Vector2(u0, 0)); _v(st, p0 + n1 * r, n1, Vector2(u1, 0)); _v(st, p1 + n1 * r1, n1, Vector2(u1, -L))
		_v(st, p0 + n0 * r, n0, Vector2(u0, 0)); _v(st, p1 + n1 * r1, n1, Vector2(u1, -L)); _v(st, p1 + n0 * r1, n0, Vector2(u0, -L))
		if caps:
			_v(st, p1, f, Vector2.ZERO); _v(st, p1 + n0 * r1, f, Vector2(cos(t0), sin(t0)) * r1); _v(st, p1 + n1 * r1, f, Vector2(cos(t1), sin(t1)) * r1)
			_v(st, p0, -f, Vector2.ZERO); _v(st, p0 + n1 * r, -f, Vector2(cos(t1), sin(t1)) * r); _v(st, p0 + n0 * r, -f, Vector2(cos(t0), sin(t0)) * r)

## Extrude a closed 2D profile (in the local Y/Z plane, counter-clockwise looking down +X) along X from x0 to x1.
func extrude_x(profile: PackedVector2Array, x0: float, x1: float, mat: Material, caps := true, cap_mat: Material = null) -> void:
	var st := _s(mat)
	var n := profile.size()
	var acc := 0.0
	# signed area decides which side is outside
	var area := 0.0
	for i in n:
		var p := profile[i]; var q := profile[(i + 1) % n]
		area += p.x * q.y - q.x * p.y
	var orient := 1.0 if area > 0.0 else -1.0
	for i in n:
		var a := profile[i]
		var b := profile[(i + 1) % n]
		var seg := (b - a).length()
		var e := b - a
		var nrm := Vector3(0, e.y, -e.x).normalized() * orient
		var A0 := Vector3(x0, a.x, a.y); var B0 := Vector3(x0, b.x, b.y)
		var A1 := Vector3(x1, a.x, a.y); var B1 := Vector3(x1, b.x, b.y)
		var u0 := Vector2(x0, -acc); var u1 := Vector2(x1, -acc); var u2 := Vector2(x1, -acc - seg); var u3 := Vector2(x0, -acc - seg)
		_v(st, A0, nrm, u0); _v(st, B1, nrm, u2); _v(st, A1, nrm, u1)
		_v(st, A0, nrm, u0); _v(st, B0, nrm, u3); _v(st, B1, nrm, u2)
		acc += seg
	if caps:
		var cm := cap_mat if cap_mat else mat
		var idx := Geometry2D.triangulate_polygon(profile)
		var cs := _s(cm)
		for k in range(0, idx.size(), 3):
			var p0 := profile[idx[k]]; var p1 := profile[idx[k + 1]]; var p2 := profile[idx[k + 2]]
			_v(cs, Vector3(x1, p0.x, p0.y), Vector3.RIGHT, Vector2(p0.y, -p0.x))
			_v(cs, Vector3(x1, p2.x, p2.y), Vector3.RIGHT, Vector2(p2.y, -p2.x))
			_v(cs, Vector3(x1, p1.x, p1.y), Vector3.RIGHT, Vector2(p1.y, -p1.x))
			_v(cs, Vector3(x0, p0.x, p0.y), Vector3.LEFT, Vector2(-p0.y, -p0.x))
			_v(cs, Vector3(x0, p1.x, p1.y), Vector3.LEFT, Vector2(-p1.y, -p1.x))
			_v(cs, Vector3(x0, p2.x, p2.y), Vector3.LEFT, Vector2(-p2.y, -p2.x))

func is_empty() -> bool:
	return _st.is_empty()

func build(node_name := "Mesh", shadows := true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for mat in _st:
		var st: SurfaceTool = _st[mat]
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = node_name
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
