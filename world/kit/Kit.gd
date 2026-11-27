class_name Kit
extends RefCounted
## Modular Japanese architectural & street furniture kit.
## Coordinates in metres, +Y up, -Z north, +X east.
## Use Kit.Batch to merge static geometry into one MeshInstance3D per material.

static var _cached_sign_font: SystemFont = null

# ------------------------------------------------------------------ local frames
## Everything emitted through a Batch, add_box_collider and the node-making helpers below is transformed by
## `frame` (yaw + offset), so axis-aligned building code can be placed along any street direction.
static var frame := Transform3D.IDENTITY
static var framed := false
static var _fstack: Array[Transform3D] = []

static func push_frame(t: Transform3D) -> void:
	_fstack.append(frame)
	frame = frame * t
	framed = not frame.is_equal_approx(Transform3D.IDENTITY)

static func pop_frame() -> void:
	frame = _fstack.pop_back() if not _fstack.is_empty() else Transform3D.IDENTITY
	framed = not frame.is_equal_approx(Transform3D.IDENTITY)

## Builds a local frame at `origin` whose +X runs along `dir` (horizontal) and +Z points to the right of travel.
static func frame_along(origin: Vector3, dir: Vector3) -> Transform3D:
	var x := Vector3(dir.x, 0, dir.z).normalized()
	var z := x.cross(Vector3.UP).normalized()   # right-hand side of the direction of travel
	return Transform3D(Basis(x, Vector3.UP, z), origin)

## Temporarily drops the frame (for helpers that build in a node's own local space). Returns the frame to apply to that node.
static func suspend_frame() -> Transform3D:
	var f := frame
	_fstack.append(frame)
	frame = Transform3D.IDENTITY
	framed = false
	return f


# ------------------------------------------------------------------ geometry batcher

class Batch extends RefCounted:
	var _tools: Dictionary = {}
	var _mats: Dictionary = {}

	func st_for(mat_name: String) -> SurfaceTool:
		if not _tools.has(mat_name):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[mat_name] = st
			_mats[mat_name] = Mats.mat(mat_name)
		return _tools[mat_name] as SurfaceTool

	func st_for_mat(key: String, mat_res: Material) -> SurfaceTool:
		if not _tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[key] = st
			_mats[key] = mat_res
		return _tools[key] as SurfaceTool

	func add_tri(mat_name: String, a: Vector3, b: Vector3, c: Vector3, desired_n: Vector3 = Vector3.ZERO) -> void:
		if Kit.framed:
			a = Kit.frame * a; b = Kit.frame * b; c = Kit.frame * c; desired_n = Kit.frame.basis * desired_n
		_emit_tri(st_for(mat_name), a, b, c, desired_n)

	func add_tri_mat(key: String, mat_res: Material, a: Vector3, b: Vector3, c: Vector3, desired_n: Vector3 = Vector3.ZERO) -> void:
		if Kit.framed:
			a = Kit.frame * a; b = Kit.frame * b; c = Kit.frame * c; desired_n = Kit.frame.basis * desired_n
		_emit_tri(st_for_mat(key, mat_res), a, b, c, desired_n)

	func add_quad(mat_name: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, desired_n: Vector3 = Vector3.ZERO) -> void:
		if Kit.framed:
			a = Kit.frame * a; b = Kit.frame * b; c = Kit.frame * c; d = Kit.frame * d; desired_n = Kit.frame.basis * desired_n
		_emit_quad(st_for(mat_name), a, b, c, d, desired_n)

	func add_quad_mat(key: String, mat_res: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, desired_n: Vector3 = Vector3.ZERO) -> void:
		if Kit.framed:
			a = Kit.frame * a; b = Kit.frame * b; c = Kit.frame * c; d = Kit.frame * d; desired_n = Kit.frame.basis * desired_n
		_emit_quad(st_for_mat(key, mat_res), a, b, c, d, desired_n)

	func add_box(mat_name: String, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
		if Kit.framed:
			center = Kit.frame * center; basis = Kit.frame.basis * basis
		_emit_box(st_for(mat_name), center, size, basis)

	func add_box_mat(key: String, mat_res: Material, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
		if Kit.framed:
			center = Kit.frame * center; basis = Kit.frame.basis * basis
		_emit_box(st_for_mat(key, mat_res), center, size, basis)

	func add_box_minmax(mat_name: String, mn: Vector3, mx: Vector3) -> void:
		var sz: Vector3 = mx - mn
		if sz.x <= 0.0005 or sz.y <= 0.0005 or sz.z <= 0.0005:
			return
		_emit_box(st_for(mat_name), Kit.frame * ((mn + mx) * 0.5), sz, Kit.frame.basis)

	func add_cylinder(mat_name: String, p0: Vector3, p1: Vector3, r0: float, r1: float = -1.0, sides: int = 10, cap: bool = true) -> void:
		if Kit.framed:
			p0 = Kit.frame * p0; p1 = Kit.frame * p1
		_emit_cylinder(st_for(mat_name), p0, p1, r0, r1 if r1 >= 0.0 else r0, sides, cap)

	func add_cylinder_mat(key: String, mat_res: Material, p0: Vector3, p1: Vector3, r0: float, r1: float = -1.0, sides: int = 10, cap: bool = true) -> void:
		if Kit.framed:
			p0 = Kit.frame * p0; p1 = Kit.frame * p1
		_emit_cylinder(st_for_mat(key, mat_res), p0, p1, r0, r1 if r1 >= 0.0 else r0, sides, cap)

	func add_prism_tri(mat_name: String, p0: Vector3, p1: Vector3, p2: Vector3, extrude: Vector3) -> void:
		if Kit.framed:
			p0 = Kit.frame * p0; p1 = Kit.frame * p1; p2 = Kit.frame * p2; extrude = Kit.frame.basis * extrude
		var st: SurfaceTool = st_for(mat_name)
		var q0: Vector3 = p0 + extrude
		var q1: Vector3 = p1 + extrude
		var q2: Vector3 = p2 + extrude
		var fn: Vector3 = -extrude.normalized()
		var bn: Vector3 = extrude.normalized()
		_emit_tri(st, p0, p1, p2, fn)
		_emit_tri(st, q0, q2, q1, bn)
		var center: Vector3 = (p0 + p1 + p2 + q0 + q1 + q2) / 6.0
		_emit_quad(st, p0, p1, q1, q0, ((p0 + p1 + q1 + q0) * 0.25 - center))
		_emit_quad(st, p1, p2, q2, q1, ((p1 + p2 + q2 + q1) * 0.25 - center))
		_emit_quad(st, p2, p0, q0, q2, ((p2 + p0 + q0 + q2) * 0.25 - center))

	func commit(parent: Node3D, prefix: String = "Mesh", cast_shadow: bool = true) -> Array[MeshInstance3D]:
		var out: Array[MeshInstance3D] = []
		for key_v: Variant in _tools.keys():
			var key: String = str(key_v)
			var st: SurfaceTool = _tools[key] as SurfaceTool
			var mat_res: Material = _mats[key] as Material
			var mesh: ArrayMesh = st.commit()
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			mesh.surface_set_material(0, mat_res)
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [prefix, key]
			mi.mesh = mesh
			if not cast_shadow or key == "glass_clear" or key == "glass_frosted":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(mi)
			out.append(mi)
		return out

	static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, desired_n: Vector3) -> void:
		var v0: Vector3 = a
		var v1: Vector3 = b
		var v2: Vector3 = c
		# Godot 4 uses CW front-face winding: outward normal = (v2 - v0) x (v1 - v0)
		var raw_n: Vector3 = (v2 - v0).cross(v1 - v0)
		if raw_n.length_squared() < 1e-10:
			return
		var n: Vector3 = raw_n.normalized()
		if desired_n.length_squared() > 1e-8 and n.dot(desired_n) < 0.0:
			var tmp: Vector3 = v1
			v1 = v2
			v2 = tmp
			n = -n
		var u_axis: Vector3 = Vector3.RIGHT if absf(n.y) > 0.8 else Vector3.UP.cross(n).normalized()
		var v_axis: Vector3 = n.cross(u_axis).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(v0.dot(u_axis), v0.dot(v_axis)))
		st.add_vertex(v0)
		st.set_normal(n)
		st.set_uv(Vector2(v1.dot(u_axis), v1.dot(v_axis)))
		st.add_vertex(v1)
		st.set_normal(n)
		st.set_uv(Vector2(v2.dot(u_axis), v2.dot(v_axis)))
		st.add_vertex(v2)

	static func _emit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, desired_n: Vector3) -> void:
		var n: Vector3 = desired_n
		if n.length_squared() < 1e-8:
			n = (c - a).cross(b - a)
			if n.length_squared() < 1e-10:
				return
			n = n.normalized()
		_emit_tri(st, a, b, c, n)
		_emit_tri(st, a, c, d, n)

	static func _emit_box(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis) -> void:
		if size.x <= 0.0005 or size.y <= 0.0005 or size.z <= 0.0005:
			return
		var hx: Vector3 = basis.x * (size.x * 0.5)
		var hy: Vector3 = basis.y * (size.y * 0.5)
		var hz: Vector3 = basis.z * (size.z * 0.5)
		var nx: Vector3 = basis.x.normalized()
		var ny: Vector3 = basis.y.normalized()
		var nz: Vector3 = basis.z.normalized()

		var p000: Vector3 = center - hx - hy - hz
		var p100: Vector3 = center + hx - hy - hz
		var p110: Vector3 = center + hx + hy - hz
		var p010: Vector3 = center - hx + hy - hz
		var p001: Vector3 = center - hx - hy + hz
		var p101: Vector3 = center + hx - hy + hz
		var p111: Vector3 = center + hx + hy + hz
		var p011: Vector3 = center - hx + hy + hz

		_emit_quad(st, p001, p011, p111, p101, nz)   # +Z
		_emit_quad(st, p100, p110, p010, p000, -nz)  # -Z
		_emit_quad(st, p101, p111, p110, p100, nx)   # +X
		_emit_quad(st, p000, p010, p011, p001, -nx)  # -X
		_emit_quad(st, p010, p110, p111, p011, ny)   # +Y
		_emit_quad(st, p001, p101, p100, p000, -ny)  # -Y

	static func _emit_cylinder(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, cap: bool) -> void:
		var axis: Vector3 = p1 - p0
		var length: float = axis.length()
		if length < 0.0005 or sides < 3:
			return
		var up: Vector3 = axis / length
		var ref: Vector3 = Vector3.RIGHT if absf(up.y) > 0.9 else Vector3.UP
		var u: Vector3 = up.cross(ref).normalized()
		var v: Vector3 = up.cross(u).normalized()
		for i: int in range(sides):
			var a0: float = TAU * float(i) / float(sides)
			var a1: float = TAU * float(i + 1) / float(sides)
			var d0: Vector3 = u * cos(a0) + v * sin(a0)
			var d1: Vector3 = u * cos(a1) + v * sin(a1)
			var b0: Vector3 = p0 + d0 * r0
			var b1: Vector3 = p0 + d1 * r0
			var t0: Vector3 = p1 + d0 * r1
			var t1: Vector3 = p1 + d1 * r1
			var out_n: Vector3 = (d0 + d1).normalized()
			_emit_quad(st, b0, t0, t1, b1, out_n)
			if cap:
				if r0 > 0.0005:
					_emit_tri(st, p0, b0, b1, -up)
				if r1 > 0.0005:
					_emit_tri(st, p1, t1, t0, up)


# ------------------------------------------------------------------ shared helpers

static func make_body(parent: Node3D, surface: String = "concrete", body_name: String = "Body") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.set_meta("surface", surface)
	parent.add_child(body)
	return body


static func add_box_collider(body: StaticBody3D, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> CollisionShape3D:
	if body == null or size.x <= 0.005 or size.y <= 0.005 or size.z <= 0.005:
		return null
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = frame * Transform3D(basis, center)
	body.add_child(cs)
	return cs


## Converts a facing Vector3 (outward normal) or float yaw (radians) into a right-handed Basis
## where local +Z points outward along `facing`, local +Y is up, local +X is right.
static func facing_basis(facing: Variant) -> Basis:
	if facing is Vector3:
		var fv: Vector3 = facing as Vector3
		var fwd := Vector3(fv.x, 0.0, fv.z)
		if fwd.length_squared() < 1e-6:
			return Basis.IDENTITY
		fwd = fwd.normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()
		return Basis(right, Vector3.UP, fwd)
	if facing is float or facing is int:
		return Basis(Vector3.UP, float(facing))
	return Basis.IDENTITY


static func _sign_font() -> SystemFont:
	if _cached_sign_font == null:
		_cached_sign_font = SystemFont.new()
		_cached_sign_font.font_names = PackedStringArray(["Hiragino Sans", "Yu Gothic", "Noto Sans CJK JP", "Apple SD Gothic Neo"])
		_cached_sign_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _cached_sign_font


# ------------------------------------------------------------------ walls & openings

## Builds a straight wall from `a` to `b` (height above a.y) with rectangular openings.
## `openings` entries: {x0: float, x1: float, y0: float, y1: float} in wall-local metres.
static func wall_with_openings(
	batch: Batch,
	body: StaticBody3D,
	a: Vector3,
	b: Vector3,
	height: float,
	thickness: float,
	mat_name: String,
	openings: Array = []
) -> void:
	var delta := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var wall_len: float = delta.length()
	if wall_len < 0.01 or height < 0.01:
		return
	var dir: Vector3 = delta / wall_len
	var normal: Vector3 = Vector3.UP.cross(dir).normalized()
	var basis := Basis(dir, Vector3.UP, normal)

	var xs: Array[float] = [0.0, wall_len]
	var ys: Array[float] = [0.0, height]
	for op_v: Variant in openings:
		var op: Dictionary = op_v as Dictionary
		var ox0: float = clampf(float(op.get("x0", 0.0)), 0.0, wall_len)
		var ox1: float = clampf(float(op.get("x1", 0.0)), 0.0, wall_len)
		var oy0: float = clampf(float(op.get("y0", 0.0)), 0.0, height)
		var oy1: float = clampf(float(op.get("y1", 0.0)), 0.0, height)
		if ox1 > ox0 + 0.01 and oy1 > oy0 + 0.01:
			xs.append(ox0)
			xs.append(ox1)
			ys.append(oy0)
			ys.append(oy1)

	xs.sort()
	ys.sort()
	var uxs: Array[float] = _dedupe_floats(xs, 0.005)
	var uys: Array[float] = _dedupe_floats(ys, 0.005)

	for j: int in range(uys.size() - 1):
		var y0: float = uys[j]
		var y1: float = uys[j + 1]
		var ch: float = y1 - y0
		if ch < 0.005:
			continue
		var my: float = (y0 + y1) * 0.5
		# Merge adjacent solid cells horizontally along each band to minimize boxes
		var run_start: int = -1
		for i: int in range(uxs.size() - 1):
			var x0: float = uxs[i]
			var x1: float = uxs[i + 1]
			var mx: float = (x0 + x1) * 0.5
			var is_hole: bool = false
			for op_v: Variant in openings:
				var op: Dictionary = op_v as Dictionary
				var ox0: float = float(op.get("x0", 0.0))
				var ox1: float = float(op.get("x1", 0.0))
				var oy0: float = float(op.get("y0", 0.0))
				var oy1: float = float(op.get("y1", 0.0))
				if mx > ox0 and mx < ox1 and my > oy0 and my < oy1:
					is_hole = true
					break
			if not is_hole:
				if run_start < 0:
					run_start = i
			else:
				if run_start >= 0:
					_emit_wall_segment(batch, body, a, dir, basis, uxs[run_start], uxs[i], y0, y1, thickness, mat_name)
					run_start = -1
		if run_start >= 0:
			_emit_wall_segment(batch, body, a, dir, basis, uxs[run_start], uxs[uxs.size() - 1], y0, y1, thickness, mat_name)


static func _emit_wall_segment(
	batch: Batch,
	body: StaticBody3D,
	origin: Vector3,
	dir: Vector3,
	basis: Basis,
	x0: float,
	x1: float,
	y0: float,
	y1: float,
	thickness: float,
	mat_name: String
) -> void:
	var w: float = x1 - x0
	var h: float = y1 - y0
	if w < 0.005 or h < 0.005:
		return
	var center: Vector3 = origin + dir * ((x0 + x1) * 0.5) + Vector3(0.0, (y0 + y1) * 0.5, 0.0)
	var sz := Vector3(w, h, thickness)
	batch.add_box(mat_name, center, sz, basis)
	if body != null:
		add_box_collider(body, center, sz, basis)


static func _dedupe_floats(vals: Array[float], eps: float) -> Array[float]:
	var out: Array[float] = []
	for v: float in vals:
		if out.is_empty() or absf(v - out[out.size() - 1]) > eps:
			out.append(v)
	return out


# ------------------------------------------------------------------ windows & doors

## Aluminium/wooden two-pane sliding sash window.
## `pos` is bottom-center on outer wall face; `facing` points outward.
## `style`: "house", "frosted", "curtain", "blind", "school", "wood", "shop".
static func sash_window(
	batch: Batch,
	pos: Vector3,
	width: float,
	height: float,
	facing: Variant,
	style: String = "house",
	backing: bool = true
) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	var frame_mat: String = "wood_dark" if style == "wood" else "aluminium"
	var fw: float = 0.05
	var fd: float = 0.13

	# Outer frame perimeter
	batch.add_box(frame_mat, xf * Vector3(0.0, height - fw * 0.5, -0.02), Vector3(width, fw, fd), b)
	batch.add_box(frame_mat, xf * Vector3(0.0, fw * 0.5, -0.02), Vector3(width, fw, fd), b)
	batch.add_box(frame_mat, xf * Vector3(-width * 0.5 + fw * 0.5, height * 0.5, -0.02), Vector3(fw, height, fd), b)
	batch.add_box(frame_mat, xf * Vector3(width * 0.5 - fw * 0.5, height * 0.5, -0.02), Vector3(fw, height, fd), b)

	# Projecting exterior sill & rain-drip header flashing
	batch.add_box("aluminium" if style != "wood" else "wood_dark", xf * Vector3(0.0, -0.015, 0.055), Vector3(width + 0.08, 0.04, 0.12), b)
	batch.add_box("metal_dark", xf * Vector3(0.0, height + 0.02, 0.045), Vector3(width + 0.10, 0.035, 0.10), b)

	# Recessed interior dark room backing so windows have genuine depth
	var back_mat: String = "interior_warm" if style == "shop" else "interior_dark"
	if backing: batch.add_box(back_mat, xf * Vector3(0.0, height * 0.5, -0.14), Vector3(width - fw * 1.4, height - fw * 1.4, 0.03), b)

	# Optional curtain or venetian blind behind glass
	if style == "curtain" or style == "house":
		var cw: float = (width - fw * 2.0) * 0.36
		batch.add_box("curtain_cream", xf * Vector3(-width * 0.5 + fw + cw * 0.5, height * 0.5, -0.095), Vector3(cw, height - fw * 2.0, 0.025), b)
		batch.add_box("curtain_cream", xf * Vector3(width * 0.5 - fw - cw * 0.5, height * 0.5, -0.095), Vector3(cw * 0.85, height - fw * 2.0, 0.025), b)
	elif style == "blind":
		var slats: int = maxi(4, int(height * 5.5))
		var top_y: float = height - fw - 0.04
		var blind_h: float = (height - fw * 2.0) * 0.62
		for i: int in range(slats):
			var sy: float = top_y - float(i) * (blind_h / float(slats))
			batch.add_box("curtain_cream", xf * Vector3(0.0, sy, -0.09), Vector3(width - fw * 2.2, 0.024, 0.02), b)

	# Two overlapping sliding sash panes
	var inner_w: float = width - fw * 2.0
	var inner_h: float = height - fw * 2.0
	var pane_w: float = inner_w * 0.5 + 0.025
	var sw: float = 0.032
	var split_frost: bool = (style == "frosted" or style == "house" or style == "apartment")
	var frost_ratio: float = 0.45 if split_frost else 0.0

	for side_idx: int in range(2):
		var sx: float = (-inner_w * 0.25) if side_idx == 0 else (inner_w * 0.25)
		var sz: float = 0.005 if side_idx == 0 else -0.022
		# Sash sub-frame
		batch.add_box(frame_mat, xf * Vector3(sx, height - fw - sw * 0.5, sz), Vector3(pane_w, sw, 0.028), b)
		batch.add_box(frame_mat, xf * Vector3(sx, fw + sw * 0.5, sz), Vector3(pane_w, sw, 0.028), b)
		batch.add_box(frame_mat, xf * Vector3(sx - pane_w * 0.5 + sw * 0.5, height * 0.5, sz), Vector3(sw, inner_h, 0.028), b)
		batch.add_box(frame_mat, xf * Vector3(sx + pane_w * 0.5 - sw * 0.5, height * 0.5, sz), Vector3(sw, inner_h, 0.028), b)
		# Optional horizontal mullion bar
		if split_frost:
			var bar_y: float = fw + inner_h * frost_ratio
			batch.add_box(frame_mat, xf * Vector3(sx, bar_y, sz), Vector3(pane_w - sw, 0.024, 0.024), b)
			var low_h: float = inner_h * frost_ratio - sw
			var hi_h: float = inner_h * (1.0 - frost_ratio) - sw
			if low_h > 0.04:
				batch.add_box("glass_frosted", xf * Vector3(sx, fw + sw + low_h * 0.5, sz), Vector3(pane_w - sw * 1.8, low_h, 0.01), b)
			if hi_h > 0.04:
				batch.add_box("glass_clear", xf * Vector3(sx, bar_y + hi_h * 0.5 + 0.012, sz), Vector3(pane_w - sw * 1.8, hi_h, 0.01), b)
		elif style == "school":
			var mid1: float = fw + inner_h * 0.35
			var mid2: float = fw + inner_h * 0.72
			batch.add_box(frame_mat, xf * Vector3(sx, mid1, sz), Vector3(pane_w - sw, 0.022, 0.022), b)
			batch.add_box(frame_mat, xf * Vector3(sx, mid2, sz), Vector3(pane_w - sw, 0.022, 0.022), b)
			batch.add_box("glass_clear", xf * Vector3(sx, height * 0.5, sz), Vector3(pane_w - sw * 1.8, inner_h - sw * 1.8, 0.01), b)
		elif style == "wood":
			# Traditional wooden lattice mullions (shoji/koushi grid)
			var mid_y: float = fw + inner_h * 0.5
			batch.add_box(frame_mat, xf * Vector3(sx, mid_y, sz), Vector3(pane_w - sw, 0.02, 0.022), b)
			batch.add_box(frame_mat, xf * Vector3(sx, height * 0.5, sz), Vector3(0.02, inner_h - sw, 0.022), b)
			batch.add_box("glass_frosted", xf * Vector3(sx, height * 0.5, sz - 0.008), Vector3(pane_w - sw * 1.8, inner_h - sw * 1.8, 0.01), b)
		else:
			batch.add_box("glass_clear", xf * Vector3(sx, height * 0.5, sz), Vector3(pane_w - sw * 1.8, inner_h - sw * 1.8, 0.01), b)


## Japanese sliding door: "shop", "house", "school", or "shutter".
## `pos` is bottom-center on ground/floor level at outer wall face.
static func sliding_door(
	batch: Batch,
	pos: Vector3,
	width: float,
	height: float,
	facing: Variant,
	style: String = "shop"
) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	var fw: float = 0.06

	if style == "shutter":
		# Overhead rolled shutter housing box
		batch.add_box("shutter_metal", xf * Vector3(0.0, height + 0.14, 0.11), Vector3(width + 0.14, 0.30, 0.24), b)
		batch.add_box("metal_dark", xf * Vector3(0.0, height - 0.01, 0.11), Vector3(width + 0.16, 0.03, 0.25), b)
		# Vertical side guide tracks
		batch.add_box("metal_dark", xf * Vector3(-width * 0.5 + 0.03, height * 0.5, 0.03), Vector3(0.06, height, 0.08), b)
		batch.add_box("metal_dark", xf * Vector3(width * 0.5 - 0.03, height * 0.5, 0.03), Vector3(0.06, height, 0.08), b)
		# Corrugated metal shutter curtain (closed down to 0.04m)
		batch.add_box("shutter_metal", xf * Vector3(0.0, height * 0.5, -0.01), Vector3(width - 0.08, height - 0.04, 0.04), b)
		# Bottom lock rail & handle
		batch.add_box("metal_dark", xf * Vector3(0.0, 0.06, 0.02), Vector3(width - 0.08, 0.08, 0.05), b)
		batch.add_box("aluminium", xf * Vector3(0.0, 0.18, 0.04), Vector3(0.22, 0.04, 0.03), b)
		return

	var frame_mat: String = "wood_dark" if style == "house" else ("steel_painted_green" if style == "school" else "aluminium")
	# Outer jambs, header, threshold track
	batch.add_box(frame_mat, xf * Vector3(0.0, height - fw * 0.5, -0.02), Vector3(width, fw, 0.15), b)
	batch.add_box(frame_mat, xf * Vector3(-width * 0.5 + fw * 0.5, height * 0.5, -0.02), Vector3(fw, height, 0.15), b)
	batch.add_box(frame_mat, xf * Vector3(width * 0.5 - fw * 0.5, height * 0.5, -0.02), Vector3(fw, height, 0.15), b)
	batch.add_box("concrete", xf * Vector3(0.0, 0.03, 0.04), Vector3(width + 0.06, 0.06, 0.22), b)

	# Recessed interior backing
	var bg_mat: String = "interior_warm" if style == "shop" else "interior_dark"
	batch.add_box(bg_mat, xf * Vector3(0.0, height * 0.5, -0.18), Vector3(width - fw * 1.4, height - fw, 0.04), b)

	# Transom above 2.05m if tall
	var door_h: float = minf(height - fw, 2.06)
	var transom_h: float = (height - fw) - door_h
	if transom_h > 0.15:
		batch.add_box(frame_mat, xf * Vector3(0.0, door_h + 0.025, -0.02), Vector3(width - fw * 2.0, 0.05, 0.12), b)
		batch.add_box("glass_clear", xf * Vector3(0.0, door_h + 0.05 + (transom_h - 0.05) * 0.5, -0.02), Vector3(width - fw * 2.0, transom_h - 0.05, 0.014), b)

	# Two sliding leaf panels
	var inner_w: float = width - fw * 2.0
	var leaf_w: float = inner_w * 0.5 + 0.03
	var st_w: float = 0.055
	var kick_h: float = 0.65 if style == "house" else (0.88 if style == "school" else 0.34)
	var glass_mat: String = "glass_frosted" if style == "house" else "glass_clear"

	for idx: int in range(2):
		var lx: float = (-inner_w * 0.25) if idx == 0 else (inner_w * 0.25)
		var lz: float = 0.012 if idx == 0 else -0.024
		# Perimeter leaf rails
		batch.add_box(frame_mat, xf * Vector3(lx, door_h - st_w * 0.5, lz), Vector3(leaf_w, st_w, 0.036), b)
		batch.add_box(frame_mat, xf * Vector3(lx, kick_h * 0.5 + 0.04, lz), Vector3(leaf_w, kick_h, 0.036), b)
		batch.add_box(frame_mat, xf * Vector3(lx - leaf_w * 0.5 + st_w * 0.5, door_h * 0.5, lz), Vector3(st_w, door_h, 0.036), b)
		batch.add_box(frame_mat, xf * Vector3(lx + leaf_w * 0.5 - st_w * 0.5, door_h * 0.5, lz), Vector3(st_w, door_h, 0.036), b)
		# Upper glass panel
		var gh: float = door_h - kick_h - st_w - 0.04
		var gy: float = kick_h + 0.04 + gh * 0.5
		if gh > 0.1:
			batch.add_box(glass_mat, xf * Vector3(lx, gy, lz), Vector3(leaf_w - st_w * 1.8, gh, 0.012), b)
		# Traditional vertical lattice slats (koushi) for Japanese house door
		if style == "house" and gh > 0.1:
			var slats: int = maxi(4, int((leaf_w - st_w * 2.0) / 0.085))
			for s: int in range(1, slats):
				var sx: float = lx - leaf_w * 0.5 + st_w + float(s) * ((leaf_w - st_w * 2.0) / float(slats))
				batch.add_box("wood_dark", xf * Vector3(sx, gy, lz + 0.014), Vector3(0.018, gh, 0.016), b)
		# Vertical push handle
		var hx: float = lx + (leaf_w * 0.34 if idx == 0 else -leaf_w * 0.34)
		batch.add_box("metal_dark", xf * Vector3(hx, 1.05, lz + 0.035), Vector3(0.025, 0.32, 0.04), b)


# ------------------------------------------------------------------ roofs & drainage

## Gable roof with overhang, ridge cap, gable infill walls, fascia, gutters and 1 downpipe.
## `ridge_axis`: "x" (ridge parallel to X) or "z" (ridge parallel to Z).
static func gable_roof(
	batch: Batch,
	x0: float,
	z0: float,
	x1: float,
	z1: float,
	eave_y: float,
	pitch_deg: float,
	overhang: float,
	mat_name: String,
	ridge_axis: String = "x",
	wall_mat: String = "mortar_grey"
) -> void:
	var min_x: float = minf(x0, x1)
	var max_x: float = maxf(x0, x1)
	var min_z: float = minf(z0, z1)
	var max_z: float = maxf(z0, z1)
	var ex0: float = min_x - overhang
	var ex1: float = max_x + overhang
	var ez0: float = min_z - overhang
	var ez1: float = max_z + overhang

	var pitch_rad: float = deg_to_rad(clampf(pitch_deg, 8.0, 55.0))
	var tan_p: float = tan(pitch_rad)
	var slab_t: float = 0.16

	if ridge_axis == "x":
		var zmid: float = (min_z + max_z) * 0.5
		var half_wall: float = (max_z - min_z) * 0.5
		var half_full: float = (ez1 - ez0) * 0.5
		var ridge_y: float = eave_y + half_wall * tan_p
		var outer_y: float = eave_y - overhang * tan_p
		var slope_len: float = sqrt(half_full * half_full + (ridge_y - outer_y) * (ridge_y - outer_y)) + 0.08
		var length_x: float = ex1 - ex0
		var xmid: float = (ex0 + ex1) * 0.5

		# +Z slope (south) and -Z slope (north)
		var b_pos := Basis(Vector3.RIGHT, pitch_rad)
		var b_neg := Basis(Vector3.RIGHT, -pitch_rad)
		var mid_y: float = (ridge_y + outer_y) * 0.5
		var off_n_pos: Vector3 = b_pos.y * (slab_t * 0.5)
		var off_n_neg: Vector3 = b_neg.y * (slab_t * 0.5)
		batch.add_box(mat_name, Vector3(xmid, mid_y, zmid + half_full * 0.5) + off_n_pos, Vector3(length_x, slab_t, slope_len), b_pos)
		batch.add_box(mat_name, Vector3(xmid, mid_y, zmid - half_full * 0.5) + off_n_neg, Vector3(length_x, slab_t, slope_len), b_neg)

		# Ridge cap (munegawara) + end caps (onigawara)
		batch.add_box(mat_name, Vector3(xmid, ridge_y + slab_t * 0.95, zmid), Vector3(length_x + 0.04, 0.20, 0.28), Basis.IDENTITY)
		batch.add_box("metal_dark", Vector3(ex0 - 0.02, ridge_y + slab_t * 1.05, zmid), Vector3(0.08, 0.28, 0.30), Basis.IDENTITY)
		batch.add_box("metal_dark", Vector3(ex1 + 0.02, ridge_y + slab_t * 1.05, zmid), Vector3(0.08, 0.28, 0.30), Basis.IDENTITY)

		# Eave fascia boards
		batch.add_box("wood_dark", Vector3(xmid, outer_y + 0.04, ez1 + 0.01), Vector3(length_x + 0.04, 0.18, 0.04), Basis.IDENTITY)
		batch.add_box("wood_dark", Vector3(xmid, outer_y + 0.04, ez0 - 0.01), Vector3(length_x + 0.04, 0.18, 0.04), Basis.IDENTITY)

		# Gable triangular infill walls at min_x and max_x
		var gable_t: float = 0.22
		batch.add_prism_tri(wall_mat, Vector3(min_x, eave_y, min_z), Vector3(min_x, eave_y, max_z), Vector3(min_x, ridge_y + 0.06, zmid), Vector3(gable_t, 0.0, 0.0))
		batch.add_prism_tri(wall_mat, Vector3(max_x, eave_y, min_z), Vector3(max_x, eave_y, max_z), Vector3(max_x, ridge_y + 0.06, zmid), Vector3(-gable_t, 0.0, 0.0))

		# Gutters along both eaves + one downpipe at (+X, +Z) corner
		gutter(batch, Vector3(ex0, outer_y - 0.02, ez1 + 0.06), Vector3(ex1, outer_y - 0.02, ez1 + 0.06))
		gutter(batch, Vector3(ex0, outer_y - 0.02, ez0 - 0.06), Vector3(ex1, outer_y - 0.02, ez0 - 0.06))
		downpipe(batch, Vector3(max_x - 0.12, outer_y - 0.02, ez1 + 0.06), Vector3(0.0, 0.0, -overhang - 0.04), 0.0)
	else:
		var xmid: float = (min_x + max_x) * 0.5
		var half_wall: float = (max_x - min_x) * 0.5
		var half_full: float = (ex1 - ex0) * 0.5
		var ridge_y: float = eave_y + half_wall * tan_p
		var outer_y: float = eave_y - overhang * tan_p
		var slope_len: float = sqrt(half_full * half_full + (ridge_y - outer_y) * (ridge_y - outer_y)) + 0.08
		var length_z: float = ez1 - ez0
		var zmid: float = (ez0 + ez1) * 0.5

		# +X slope (east) and -X slope (west)
		var b_pos := Basis(Vector3.BACK, -pitch_rad)
		var b_neg := Basis(Vector3.BACK, pitch_rad)
		var mid_y: float = (ridge_y + outer_y) * 0.5
		batch.add_box(mat_name, Vector3(xmid + half_full * 0.5, mid_y, zmid) + b_pos.y * (slab_t * 0.5), Vector3(slope_len, slab_t, length_z), b_pos)
		batch.add_box(mat_name, Vector3(xmid - half_full * 0.5, mid_y, zmid) + b_neg.y * (slab_t * 0.5), Vector3(slope_len, slab_t, length_z), b_neg)

		# Ridge cap + end caps
		batch.add_box(mat_name, Vector3(xmid, ridge_y + slab_t * 0.95, zmid), Vector3(0.28, 0.20, length_z + 0.04), Basis.IDENTITY)
		batch.add_box("metal_dark", Vector3(xmid, ridge_y + slab_t * 1.05, ez0 - 0.02), Vector3(0.30, 0.28, 0.08), Basis.IDENTITY)
		batch.add_box("metal_dark", Vector3(xmid, ridge_y + slab_t * 1.05, ez1 + 0.02), Vector3(0.30, 0.28, 0.08), Basis.IDENTITY)

		# Fascia boards
		batch.add_box("wood_dark", Vector3(ex1 + 0.01, outer_y + 0.04, zmid), Vector3(0.04, 0.18, length_z + 0.04), Basis.IDENTITY)
		batch.add_box("wood_dark", Vector3(ex0 - 0.01, outer_y + 0.04, zmid), Vector3(0.04, 0.18, length_z + 0.04), Basis.IDENTITY)

		# Gable triangular infills at min_z and max_z
		var gable_t: float = 0.22
		batch.add_prism_tri(wall_mat, Vector3(min_x, eave_y, min_z), Vector3(max_x, eave_y, min_z), Vector3(xmid, ridge_y + 0.06, min_z), Vector3(0.0, 0.0, gable_t))
		batch.add_prism_tri(wall_mat, Vector3(min_x, eave_y, max_z), Vector3(max_x, eave_y, max_z), Vector3(xmid, ridge_y + 0.06, max_z), Vector3(0.0, 0.0, -gable_t))

		# Gutters along both eaves + one downpipe
		gutter(batch, Vector3(ex1 + 0.06, outer_y - 0.02, ez0), Vector3(ex1 + 0.06, outer_y - 0.02, ez1))
		gutter(batch, Vector3(ex0 - 0.06, outer_y - 0.02, ez0), Vector3(ex0 - 0.06, outer_y - 0.02, ez1))
		downpipe(batch, Vector3(ex1 + 0.06, outer_y - 0.02, max_z - 0.12), Vector3(-overhang - 0.04, 0.0, 0.0), 0.0)


## Four-sided Japanese hip roof (yosemune) with ridge caps, soffit, fascia, gutters and downpipe.
static func hip_roof(
	batch: Batch,
	x0: float,
	z0: float,
	x1: float,
	z1: float,
	eave_y: float,
	pitch_deg: float,
	overhang: float,
	mat_name: String
) -> void:
	var min_x: float = minf(x0, x1)
	var max_x: float = maxf(x0, x1)
	var min_z: float = minf(z0, z1)
	var max_z: float = maxf(z0, z1)
	var ex0: float = min_x - overhang
	var ex1: float = max_x + overhang
	var ez0: float = min_z - overhang
	var ez1: float = max_z + overhang
	var w: float = ex1 - ex0
	var d: float = ez1 - ez0
	var pitch_rad: float = deg_to_rad(clampf(pitch_deg, 10.0, 50.0))
	var tan_p: float = tan(pitch_rad)
	var ey: float = eave_y - overhang * tan_p

	# Solid eave soffit & fascia base slab
	batch.add_box_minmax("wood_dark", Vector3(ex0, ey - 0.04, ez0), Vector3(ex1, ey + 0.10, ez1))

	var c0 := Vector3(ex0, ey + 0.10, ez0) # NW
	var c1 := Vector3(ex1, ey + 0.10, ez0) # NE
	var c2 := Vector3(ex1, ey + 0.10, ez1) # SE
	var c3 := Vector3(ex0, ey + 0.10, ez1) # SW
	var sin_p: float = sin(pitch_rad)
	var cos_p: float = cos(pitch_rad)

	if w >= d:
		var hs: float = d * 0.5
		var ry: float = ey + 0.10 + hs * tan_p
		var zmid: float = (ez0 + ez1) * 0.5
		var r0 := Vector3(ex0 + hs, ry, zmid)
		var r1 := Vector3(ex1 - hs, ry, zmid)
		batch.add_quad(mat_name, c0, c1, r1, r0, Vector3(0.0, cos_p, -sin_p))
		batch.add_quad(mat_name, c3, r0, r1, c2, Vector3(0.0, cos_p, sin_p))
		batch.add_tri(mat_name, c0, r0, c3, Vector3(-sin_p, cos_p, 0.0))
		batch.add_tri(mat_name, c1, c2, r1, Vector3(sin_p, cos_p, 0.0))
		# Main ridge & 4 hip ridges
		if r0.distance_to(r1) > 0.05:
			batch.add_cylinder(mat_name, r0, r1, 0.12, 0.12, 6, true)
		batch.add_cylinder(mat_name, r0, c0, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r0, c3, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r1, c1, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r1, c2, 0.08, 0.07, 6, true)
	else:
		var hs: float = w * 0.5
		var ry: float = ey + 0.10 + hs * tan_p
		var xmid: float = (ex0 + ex1) * 0.5
		var r0 := Vector3(xmid, ry, ez0 + hs)
		var r1 := Vector3(xmid, ry, ez1 - hs)
		batch.add_quad(mat_name, c0, r0, r1, c3, Vector3(-sin_p, cos_p, 0.0))
		batch.add_quad(mat_name, c1, c2, r1, r0, Vector3(sin_p, cos_p, 0.0))
		batch.add_tri(mat_name, c0, c1, r0, Vector3(0.0, cos_p, -sin_p))
		batch.add_tri(mat_name, c3, r1, c2, Vector3(0.0, cos_p, sin_p))
		if r0.distance_to(r1) > 0.05:
			batch.add_cylinder(mat_name, r0, r1, 0.12, 0.12, 6, true)
		batch.add_cylinder(mat_name, r0, c0, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r0, c1, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r1, c3, 0.08, 0.07, 6, true)
		batch.add_cylinder(mat_name, r1, c2, 0.08, 0.07, 6, true)

	# Perimeter gutters + 1 corner downpipe
	gutter(batch, Vector3(ex0, ey - 0.02, ez1 + 0.06), Vector3(ex1, ey - 0.02, ez1 + 0.06))
	gutter(batch, Vector3(ex0, ey - 0.02, ez0 - 0.06), Vector3(ex1, ey - 0.02, ez0 - 0.06))
	gutter(batch, Vector3(ex1 + 0.06, ey - 0.02, ez0), Vector3(ex1 + 0.06, ey - 0.02, ez1))
	gutter(batch, Vector3(ex0 - 0.06, ey - 0.02, ez0), Vector3(ex0 - 0.06, ey - 0.02, ez1))
	downpipe(batch, Vector3(max_x - 0.12, ey - 0.02, ez1 + 0.06), Vector3(0.0, 0.0, -overhang - 0.04), 0.0)


## Single-slope lean-to (shed) roof sloping down toward `slope_dir` ("+z", "-z", "+x", "-x").
static func lean_to_roof(
	batch: Batch,
	x0: float,
	z0: float,
	x1: float,
	z1: float,
	eave_y: float,
	pitch_deg: float,
	overhang: float,
	mat_name: String,
	slope_dir: String = "-z",
	wall_mat: String = "mortar_grey"
) -> void:
	var min_x: float = minf(x0, x1)
	var max_x: float = maxf(x0, x1)
	var min_z: float = minf(z0, z1)
	var max_z: float = maxf(z0, z1)
	var ex0: float = min_x - overhang
	var ex1: float = max_x + overhang
	var ez0: float = min_z - overhang
	var ez1: float = max_z + overhang
	var pitch_rad: float = deg_to_rad(clampf(pitch_deg, 5.0, 38.0))
	var tan_p: float = tan(pitch_rad)
	var slab_t: float = 0.15

	if slope_dir == "+z" or slope_dir == "-z":
		var span_wall: float = max_z - min_z
		var span_full: float = ez1 - ez0
		var rise_wall: float = span_wall * tan_p
		var rise_full: float = span_full * tan_p
		var slope_len: float = sqrt(span_full * span_full + rise_full * rise_full)
		var low_y: float = eave_y - overhang * tan_p
		var high_y: float = eave_y + rise_wall + overhang * tan_p
		var mid_y: float = (low_y + high_y) * 0.5
		var xmid: float = (ex0 + ex1) * 0.5
		var zmid: float = (ez0 + ez1) * 0.5
		var tilt: float = pitch_rad if slope_dir == "+z" else -pitch_rad
		var b := Basis(Vector3.RIGHT, tilt)
		batch.add_box(mat_name, Vector3(xmid, mid_y, zmid) + b.y * (slab_t * 0.5), Vector3(ex1 - ex0, slab_t, slope_len), b)
		# High-end wall infill & triangular side walls
		var high_z: float = min_z if slope_dir == "+z" else max_z
		var low_z: float = max_z if slope_dir == "+z" else min_z
		var wall_top_high: float = eave_y + rise_wall
		batch.add_box_minmax(wall_mat, Vector3(min_x, eave_y, high_z - (0.0 if slope_dir == "+z" else 0.22)), Vector3(max_x, wall_top_high, high_z + (0.22 if slope_dir == "+z" else 0.0)))
		batch.add_prism_tri(wall_mat, Vector3(min_x, eave_y, low_z), Vector3(min_x, eave_y, high_z), Vector3(min_x, wall_top_high, high_z), Vector3(0.22, 0.0, 0.0))
		batch.add_prism_tri(wall_mat, Vector3(max_x, eave_y, low_z), Vector3(max_x, eave_y, high_z), Vector3(max_x, wall_top_high, high_z), Vector3(-0.22, 0.0, 0.0))
		# Fascia & gutter on low side + downpipe
		var gz: float = (ez1 + 0.06) if slope_dir == "+z" else (ez0 - 0.06)
		var push_in: float = (-overhang - 0.04) if slope_dir == "+z" else (overhang + 0.04)
		batch.add_box("metal_dark", Vector3(xmid, low_y + 0.04, ez1 if slope_dir == "+z" else ez0), Vector3(ex1 - ex0, 0.16, 0.04), Basis.IDENTITY)
		gutter(batch, Vector3(ex0, low_y - 0.02, gz), Vector3(ex1, low_y - 0.02, gz))
		downpipe(batch, Vector3(max_x - 0.12, low_y - 0.02, gz), Vector3(0.0, 0.0, push_in), 0.0)
	else:
		var span_wall: float = max_x - min_x
		var span_full: float = ex1 - ex0
		var rise_wall: float = span_wall * tan_p
		var rise_full: float = span_full * tan_p
		var slope_len: float = sqrt(span_full * span_full + rise_full * rise_full)
		var low_y: float = eave_y - overhang * tan_p
		var high_y: float = eave_y + rise_wall + overhang * tan_p
		var mid_y: float = (low_y + high_y) * 0.5
		var xmid: float = (ex0 + ex1) * 0.5
		var zmid: float = (ez0 + ez1) * 0.5
		var tilt: float = -pitch_rad if slope_dir == "+x" else pitch_rad
		var b := Basis(Vector3.BACK, tilt)
		batch.add_box(mat_name, Vector3(xmid, mid_y, zmid) + b.y * (slab_t * 0.5), Vector3(slope_len, slab_t, ez1 - ez0), b)
		var high_x: float = min_x if slope_dir == "+x" else max_x
		var low_x: float = max_x if slope_dir == "+x" else min_x
		var wall_top_high: float = eave_y + rise_wall
		batch.add_box_minmax(wall_mat, Vector3(high_x - (0.0 if slope_dir == "+x" else 0.22), eave_y, min_z), Vector3(high_x + (0.22 if slope_dir == "+x" else 0.0), wall_top_high, max_z))
		batch.add_prism_tri(wall_mat, Vector3(low_x, eave_y, min_z), Vector3(high_x, eave_y, min_z), Vector3(high_x, wall_top_high, min_z), Vector3(0.0, 0.0, 0.22))
		batch.add_prism_tri(wall_mat, Vector3(low_x, eave_y, max_z), Vector3(high_x, eave_y, max_z), Vector3(high_x, wall_top_high, max_z), Vector3(0.0, 0.0, -0.22))
		var gx: float = (ex1 + 0.06) if slope_dir == "+x" else (ex0 - 0.06)
		var push_in: float = (-overhang - 0.04) if slope_dir == "+x" else (overhang + 0.04)
		gutter(batch, Vector3(gx, low_y - 0.02, ez0), Vector3(gx, low_y - 0.02, ez1))
		downpipe(batch, Vector3(gx, low_y - 0.02, max_z - 0.12), Vector3(push_in, 0.0, 0.0), 0.0)


## Flat commercial/apartment roof with parapet walls, coping trim, roof vent box and downpipe.
static func flat_parapet_roof(
	batch: Batch,
	x0: float,
	z0: float,
	x1: float,
	z1: float,
	roof_y: float,
	parapet_h: float,
	wall_mat: String,
	roof_mat: String = "concrete_old"
) -> void:
	var min_x: float = minf(x0, x1)
	var max_x: float = maxf(x0, x1)
	var min_z: float = minf(z0, z1)
	var max_z: float = maxf(z0, z1)
	var pt: float = 0.22
	# Roof deck slab
	batch.add_box_minmax(roof_mat, Vector3(min_x, roof_y - 0.18, min_z), Vector3(max_x, roof_y, max_z))
	# 4 perimeter parapet walls (front +Z slightly taller kanban-kenchiku fascia)
	var front_h: float = parapet_h + 0.25
	batch.add_box_minmax(wall_mat, Vector3(min_x, roof_y, max_z - pt), Vector3(max_x, roof_y + front_h, max_z))
	batch.add_box_minmax(wall_mat, Vector3(min_x, roof_y, min_z), Vector3(max_x, roof_y + parapet_h, min_z + pt))
	batch.add_box_minmax(wall_mat, Vector3(min_x, roof_y, min_z + pt), Vector3(min_x + pt, roof_y + parapet_h, max_z - pt))
	batch.add_box_minmax(wall_mat, Vector3(max_x - pt, roof_y, min_z + pt), Vector3(max_x, roof_y + parapet_h, max_z - pt))
	# Aluminium coping caps
	batch.add_box_minmax("aluminium", Vector3(min_x - 0.03, roof_y + front_h, max_z - pt - 0.03), Vector3(max_x + 0.03, roof_y + front_h + 0.06, max_z + 0.03))
	batch.add_box_minmax("aluminium", Vector3(min_x - 0.03, roof_y + parapet_h, min_z - 0.03), Vector3(max_x + 0.03, roof_y + parapet_h + 0.06, min_z + pt + 0.03))
	batch.add_box_minmax("aluminium", Vector3(min_x - 0.03, roof_y + parapet_h, min_z), Vector3(min_x + pt + 0.03, roof_y + parapet_h + 0.06, max_z))
	batch.add_box_minmax("aluminium", Vector3(max_x - pt - 0.03, roof_y + parapet_h, min_z), Vector3(max_x + 0.03, roof_y + parapet_h + 0.06, max_z))
	# Small rooftop vent/equipment housing
	var cx: float = (min_x + max_x) * 0.5
	var cz: float = (min_z + max_z) * 0.5
	batch.add_box("concrete", Vector3(cx - 0.6, roof_y + 0.45, cz - 0.4), Vector3(1.1, 0.9, 1.0), Basis.IDENTITY)
	batch.add_box("aluminium", Vector3(cx - 0.6, roof_y + 0.93, cz - 0.4), Vector3(1.2, 0.06, 1.1), Basis.IDENTITY)
	# Corner downpipe
	downpipe(batch, Vector3(max_x + 0.05, roof_y - 0.10, max_z - 0.16), Vector3(-0.02, 0.0, 0.0), 0.0)


static func gutter(batch: Batch, a: Vector3, b: Vector3, mat_name: String = "metal_dark") -> void:
	var delta: Vector3 = b - a
	var length: float = delta.length()
	if length < 0.05:
		return
	var dir: Vector3 = delta / length
	var side: Vector3 = Vector3.UP.cross(dir).normalized()
	var basis := Basis(dir, Vector3.UP, side)
	var mid: Vector3 = (a + b) * 0.5
	# U-shaped trough profile
	batch.add_box(mat_name, mid + Vector3(0.0, -0.04, 0.0), Vector3(length, 0.02, 0.09), basis)
	batch.add_box(mat_name, mid + side * 0.04, Vector3(length, 0.08, 0.018), basis)
	batch.add_box(mat_name, mid - side * 0.04, Vector3(length, 0.08, 0.018), basis)


static func downpipe(batch: Batch, top_pos: Vector3, wall_offset: Vector3, ground_y: float = 0.0, mat_name: String = "metal_dark") -> void:
	# Collector hopper at eave
	batch.add_box(mat_name, top_pos + Vector3(0.0, -0.08, 0.0), Vector3(0.14, 0.14, 0.14), Basis.IDENTITY)
	var elbow_y: float = maxf(top_pos.y - 0.35, ground_y + 0.25)
	var wall_top := Vector3(top_pos.x + wall_offset.x, elbow_y, top_pos.z + wall_offset.z)
	var wall_bot := Vector3(wall_top.x, ground_y + 0.14, wall_top.z)
	# Angled swan-neck to wall
	batch.add_cylinder(mat_name, top_pos + Vector3(0.0, -0.12, 0.0), wall_top, 0.036, 0.036, 8, true)
	# Vertical pipe down wall
	if wall_top.y > wall_bot.y + 0.05:
		batch.add_cylinder(mat_name, wall_bot, wall_top, 0.036, 0.036, 8, true)
		# Periodic pipe mounting clamps
		var y: float = ground_y + 0.9
		while y < wall_top.y - 0.3:
			batch.add_box("aluminium", Vector3(wall_top.x, y, wall_top.z), Vector3(0.10, 0.035, 0.10), Basis.IDENTITY)
			y += 1.45
	# Discharge shoe at bottom
	var out_dir: Vector3 = -wall_offset.normalized() if wall_offset.length_squared() > 0.001 else Vector3.BACK
	batch.add_cylinder(mat_name, wall_bot, wall_bot + out_dir * 0.14 + Vector3(0.0, -0.07, 0.0), 0.036, 0.038, 8, true)


static func gutter_downpipe(batch: Batch, a: Vector3, b: Vector3, wall_offset: Vector3, ground_y: float = 0.0, drop_at_b: bool = true) -> void:
	gutter(batch, a, b)
	downpipe(batch, b if drop_at_b else a, wall_offset, ground_y)


# ------------------------------------------------------------------ stairs & railings

## Straight flight of stairs from bottom-center `from` to top-center `to`.
## Adds solid visual steps + smooth sloped ramp collider on `body` for jitter-free walking.
static func stairs(
	batch: Batch,
	body: StaticBody3D,
	from: Vector3,
	to: Vector3,
	width: float,
	mat_name: String
) -> void:
	var horiz := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var run: float = horiz.length()
	var rise: float = to.y - from.y
	if run < 0.1 or absf(rise) < 0.05:
		return
	var start_p: Vector3 = from if rise >= 0.0 else to
	var end_p: Vector3 = to if rise >= 0.0 else from
	var abs_rise: float = absf(rise)
	var fwd: Vector3 = Vector3(end_p.x - start_p.x, 0.0, end_p.z - start_p.z).normalized()
	var right: Vector3 = Vector3.UP.cross(fwd).normalized()
	var basis := Basis(right, Vector3.UP, fwd)

	var steps: int = maxi(1, int(round(abs_rise / 0.175)))
	var step_h: float = abs_rise / float(steps)
	var step_d: float = run / float(steps)

	for i: int in range(steps):
		var y_top: float = start_p.y + float(i + 1) * step_h
		var h_col: float = float(i + 1) * step_h
		var cz: float = (float(i) + 0.5) * step_d
		var pos: Vector3 = start_p + fwd * cz + Vector3(0.0, h_col * 0.5, 0.0)
		batch.add_box(mat_name, pos, Vector3(width, h_col, step_d + 0.005), basis)
		# Crisp step nosing lip
		var nose_pos: Vector3 = start_p + fwd * (float(i) * step_d - 0.01) + Vector3(0.0, y_top - start_p.y - 0.02, 0.0)
		batch.add_box("concrete_old" if mat_name == "concrete" else mat_name, nose_pos, Vector3(width + 0.02, 0.04, 0.04), basis)

	if body != null:
		# Smooth tilted ramp collider aligned with the step nosing line
		var slope_len: float = sqrt(run * run + abs_rise * abs_rise)
		var slope_angle: float = atan2(abs_rise, run)
		var ramp_basis: Basis = basis * Basis(Vector3.RIGHT, -slope_angle)
		var ramp_thick: float = 0.24
		var mid: Vector3 = (start_p + end_p) * 0.5 - ramp_basis.y * (ramp_thick * 0.5 - step_h * 0.35)
		add_box_collider(body, mid, Vector3(width, ramp_thick, slope_len), ramp_basis)


## Railing from `a` to `b`. Styles: "pipe", "school" / "balcony", "wood".
static func railing(batch: Batch, a: Vector3, b: Vector3, height: float = 1.05, style: String = "pipe") -> void:
	var delta: Vector3 = b - a
	var length: float = delta.length()
	if length < 0.08:
		return
	var dir: Vector3 = delta / length
	var posts: int = maxi(2, int(ceil(length / 1.25)) + 1)

	if style == "wood":
		var h_dir := Vector3(delta.x, 0.0, delta.z).normalized()
		if h_dir.length_squared() < 0.001:
			h_dir = Vector3.FORWARD
		var side: Vector3 = Vector3.UP.cross(h_dir).normalized()
		var rail_b := Basis(side, Vector3.UP, h_dir)
		var slope_rad: float = atan2(delta.y, Vector2(delta.x, delta.z).length())
		var sloped_b: Basis = rail_b * Basis(Vector3.RIGHT, -slope_rad)
		var mid: Vector3 = (a + b) * 0.5
		batch.add_box("wood_dark", mid + Vector3(0.0, height, 0.0), Vector3(0.09, 0.055, length + 0.04), sloped_b)
		batch.add_box("wood_dark", mid + Vector3(0.0, height * 0.52, 0.0), Vector3(0.05, 0.045, length), sloped_b)
		for i: int in range(posts):
			var p: Vector3 = a.lerp(b, float(i) / float(posts - 1))
			batch.add_box("wood_dark", p + Vector3(0.0, height * 0.5, 0.0), Vector3(0.075, height, 0.075), rail_b)
	elif style == "school" or style == "balcony":
		var mat_r: String = "metal_dark" if style == "balcony" else "steel_painted_green"
		# Top & bottom horizontal rails
		batch.add_cylinder(mat_r, a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0), 0.022, 0.022, 8, true)
		batch.add_cylinder(mat_r, a + Vector3(0.0, 0.09, 0.0), b + Vector3(0.0, 0.09, 0.0), 0.016, 0.016, 6, true)
		# Main structural posts
		for i: int in range(posts):
			var p: Vector3 = a.lerp(b, float(i) / float(posts - 1))
			batch.add_cylinder(mat_r, p, p + Vector3(0.0, height, 0.0), 0.020, 0.020, 6, true)
		# Vertical balusters every 0.14m
		var pickets: int = maxi(2, int(floor(length / 0.14)))
		for k: int in range(1, pickets):
			var pk: Vector3 = a.lerp(b, float(k) / float(pickets))
			batch.add_cylinder(mat_r, pk + Vector3(0.0, 0.09, 0.0), pk + Vector3(0.0, height, 0.0), 0.009, 0.009, 5, false)
	else:
		# Classic municipal steel pipe railing
		var mat_p: String = "steel_painted_green"
		batch.add_cylinder(mat_p, a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0), 0.024, 0.024, 8, true)
		batch.add_cylinder(mat_p, a + Vector3(0.0, height * 0.52, 0.0), b + Vector3(0.0, height * 0.52, 0.0), 0.018, 0.018, 8, true)
		for i: int in range(posts):
			var p: Vector3 = a.lerp(b, float(i) / float(posts - 1))
			batch.add_cylinder(mat_p, p, p + Vector3(0.0, height, 0.0), 0.022, 0.022, 8, true)
			batch.add_box("metal_dark", p + Vector3(0.0, 0.015, 0.0), Vector3(0.10, 0.03, 0.10), Basis.IDENTITY)


# ------------------------------------------------------------------ utility poles & wires

## Japanese tapered concrete utility pole with crossarms, insulators, pegs & optional transformer.
static func utility_pole(
	batch: Batch,
	pos: Vector3,
	height: float = 9.5,
	with_transformer: bool = false,
	yaw: float = 0.0,
	body: StaticBody3D = null
) -> void:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, pos)
	# Main tapered concrete shaft
	batch.add_cylinder("concrete_old", pos, pos + Vector3(0.0, height, 0.0), 0.165, 0.105, 10, true)
	# Warning sleeve band around pedestrian eye height
	batch.add_cylinder("metal_dark", pos + Vector3(0.0, 1.05, 0.0), pos + Vector3(0.0, 1.95, 0.0), 0.158, 0.152, 10, false)
	batch.add_cylinder("curtain_cream", pos + Vector3(0.0, 1.35, 0.0), pos + Vector3(0.0, 1.65, 0.0), 0.160, 0.157, 10, false)

	# Upper high-voltage steel crossarms + diagonal braces + ceramic insulators
	var arm_heights: Array[float] = [height - 0.55, height - 1.35]
	for ah: float in arm_heights:
		batch.add_box("metal_dark", xf * Vector3(0.0, ah, 0.0), Vector3(1.65, 0.07, 0.08), b)
		# Diagonal struts
		batch.add_cylinder("metal_dark", xf * Vector3(0.0, ah - 0.45, 0.0), xf * Vector3(-0.52, ah - 0.02, 0.0), 0.016, 0.016, 5, false)
		batch.add_cylinder("metal_dark", xf * Vector3(0.0, ah - 0.45, 0.0), xf * Vector3(0.52, ah - 0.02, 0.0), 0.016, 0.016, 5, false)
		# 3 white ceramic pin insulators per crossarm
		var ins_xs: Array[float] = [-0.72, 0.0, 0.72]
		for ix: float in ins_xs:
			batch.add_cylinder("plaster_white", xf * Vector3(ix, ah + 0.03, 0.0), xf * Vector3(ix, ah + 0.15, 0.0), 0.042, 0.030, 6, true)

	# Lower telecom crossarm + coil box
	var tele_y: float = height - 2.65
	batch.add_box("metal_dark", xf * Vector3(0.0, tele_y, 0.0), Vector3(0.90, 0.055, 0.06), b)
	batch.add_box("metal_dark", xf * Vector3(0.18, tele_y - 0.35, 0.12), Vector3(0.18, 0.32, 0.14), b)

	# Alternating climbing foot pegs above 2.3m
	var peg_y: float = 2.3
	var peg_side: float = 1.0
	while peg_y < height - 2.9:
		batch.add_cylinder("metal_dark", xf * Vector3(0.0, peg_y, 0.0), xf * Vector3(0.24 * peg_side, peg_y, 0.0), 0.012, 0.012, 5, true)
		peg_y += 0.46
		peg_side = -peg_side

	# Optional pole-mounted cylindrical transformer (chujou hen'atsuki)
	if with_transformer:
		var ty: float = height - 2.25
		var tc: Vector3 = xf * Vector3(0.0, ty, 0.36)
		batch.add_box("metal_dark", xf * Vector3(0.0, ty + 0.18, 0.18), Vector3(0.26, 0.06, 0.26), b)
		batch.add_box("metal_dark", xf * Vector3(0.0, ty - 0.18, 0.18), Vector3(0.26, 0.06, 0.26), b)
		batch.add_cylinder("concrete", tc + Vector3(0.0, -0.32, 0.0), tc + Vector3(0.0, 0.32, 0.0), 0.25, 0.25, 10, true)
		batch.add_cylinder("metal_dark", tc + Vector3(0.0, 0.32, 0.0), tc + Vector3(0.0, 0.37, 0.0), 0.265, 0.265, 10, true)
		# Ceramic bushings on transformer lid
		batch.add_cylinder("plaster_white", tc + Vector3(-0.09, 0.36, 0.0), tc + Vector3(-0.09, 0.52, 0.0), 0.032, 0.022, 6, true)
		batch.add_cylinder("plaster_white", tc + Vector3(0.09, 0.36, 0.0), tc + Vector3(0.09, 0.52, 0.0), 0.032, 0.022, 6, true)

	if body != null:
		add_box_collider(body, pos + Vector3(0.0, 1.8, 0.0), Vector3(0.36, 3.6, 0.36), b)


## Returns insulator attachment points [top_L, top_C, top_R, mid_L, mid_R, tele_L, tele_R].
static func pole_wire_anchors(pos: Vector3, height: float = 9.5, yaw: float = 0.0) -> Array[Vector3]:
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)
	var out: Array[Vector3] = [
		xf * Vector3(-0.72, height - 0.40, 0.0),
		xf * Vector3(0.0, height - 0.40, 0.0),
		xf * Vector3(0.72, height - 0.40, 0.0),
		xf * Vector3(-0.72, height - 1.20, 0.0),
		xf * Vector3(0.72, height - 1.20, 0.0),
		xf * Vector3(-0.36, height - 2.62, 0.0),
		xf * Vector3(0.36, height - 2.62, 0.0),
	]
	return out


## Sagging overhead wire as a standalone thin curved tube MeshInstance3D under `parent`.
static func wire(parent: Node3D, a: Vector3, b: Vector3, sag: float = 0.65, radius: float = 0.014, segments: int = 12) -> MeshInstance3D:
	var wb := Batch.new()
	wire_to_batch(wb, a, b, sag, radius, segments)
	var meshes: Array[MeshInstance3D] = wb.commit(parent, "Wire", false)
	return meshes[0] if not meshes.is_empty() else null


## Adds a sagging overhead wire directly into a Batch (ideal when combining many street wires).
static func wire_to_batch(batch: Batch, a: Vector3, b: Vector3, sag: float = 0.65, radius: float = 0.014, segments: int = 12) -> void:
	var segs: int = maxi(segments, 4)
	var prev: Vector3 = a
	for i: int in range(1, segs + 1):
		var t: float = float(i) / float(segs)
		var pt: Vector3 = a.lerp(b, t)
		pt.y -= 4.0 * t * (1.0 - t) * sag
		batch.add_cylinder("metal_dark", prev, pt, radius, radius, 5, false)
		prev = pt


# ------------------------------------------------------------------ signs

## Framed Japanese signboard with Label3D (SystemFont) placed right in front of the panel.
## Vertical text splits into one character per line.
static func shop_sign(
	parent: Node3D,
	pos: Vector3,
	facing: Variant,
	text: String,
	w: float,
	h: float,
	bg: Color,
	fg: Color,
	vertical: bool = false
) -> Node3D:
	var root := Node3D.new()
	root.name = "Sign"
	root.transform = suspend_frame() * Transform3D(facing_basis(facing), pos)
	parent.add_child(root)

	var sb := Batch.new()
	var depth: float = 0.08
	var rim: float = 0.032
	# Painted panel body
	sb.add_box_mat("sign_bg_" + bg.to_html(false), Mats.solid_color(bg, 0.55, 0.05), Vector3.ZERO, Vector3(w, h, depth), Basis.IDENTITY)
	# Dark metal outer border rim
	sb.add_box("metal_dark", Vector3(0.0, h * 0.5 + rim * 0.4, 0.005), Vector3(w + rim * 2.0, rim, depth + 0.02), Basis.IDENTITY)
	sb.add_box("metal_dark", Vector3(0.0, -h * 0.5 - rim * 0.4, 0.005), Vector3(w + rim * 2.0, rim, depth + 0.02), Basis.IDENTITY)
	sb.add_box("metal_dark", Vector3(-w * 0.5 - rim * 0.4, 0.0, 0.005), Vector3(rim, h + rim, depth + 0.02), Basis.IDENTITY)
	sb.add_box("metal_dark", Vector3(w * 0.5 + rim * 0.4, 0.0, 0.005), Vector3(rim, h + rim, depth + 0.02), Basis.IDENTITY)
	# Rear wall brackets
	sb.add_box("metal_dark", Vector3(-w * 0.34, 0.0, -depth * 0.5 - 0.04), Vector3(0.05, 0.05, 0.09), Basis.IDENTITY)
	sb.add_box("metal_dark", Vector3(w * 0.34, 0.0, -depth * 0.5 - 0.04), Vector3(0.05, 0.05, 0.09), Basis.IDENTITY)
	sb.commit(root, "SignBoard", true)

	if text.strip_edges() != "":
		var lbl := Label3D.new()
		lbl.name = "SignText"
		lbl.font = _sign_font()
		lbl.modulate = fg
		lbl.outline_size = 0
		lbl.shaded = true
		lbl.double_sided = false
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var char_count: int = maxi(1, text.length())
		if vertical:
			var lines: PackedStringArray = PackedStringArray()
			for i: int in range(text.length()):
				lines.append(text.substr(i, 1))
			lbl.text = "\n".join(lines)
			lbl.line_spacing = -8.0
			var cell: float = minf(w * 0.72, (h * 0.84) / float(char_count))
			lbl.font_size = 96
			lbl.pixel_size = clampf(cell / 108.0, 0.0012, 0.012)
		else:
			lbl.text = text
			var cell_h: float = minf(h * 0.66, (w * 0.86) / float(char_count))
			lbl.font_size = 96
			lbl.pixel_size = clampf(cell_h / 108.0, 0.0014, 0.012)
		lbl.position = Vector3(0.0, 0.0, depth * 0.5 + 0.008)
		root.add_child(lbl)

	pop_frame()
	return root


# ------------------------------------------------------------------ street props & appliances

## Japanese outdoor AC compressor unit (shitsugaiki). `pos` is bottom-center.
static func ac_unit(batch: Batch, pos: Vector3, facing: Variant) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	# Two rubber/concrete feet blocks
	batch.add_box("concrete_old", xf * Vector3(-0.26, 0.04, 0.0), Vector3(0.10, 0.08, 0.34), b)
	batch.add_box("concrete_old", xf * Vector3(0.26, 0.04, 0.0), Vector3(0.10, 0.08, 0.34), b)
	# Main weathered off-white enamel casing
	batch.add_box("plastic_white", xf * Vector3(0.0, 0.36, 0.0), Vector3(0.78, 0.56, 0.30), b)
	# Top cap lip
	batch.add_box("plastic_white", xf * Vector3(0.0, 0.645, 0.0), Vector3(0.80, 0.025, 0.32), b)
	# Circular fan grille & dark interior on front-left
	batch.add_cylinder("metal_dark", xf * Vector3(-0.13, 0.36, 0.145), xf * Vector3(-0.13, 0.36, 0.165), 0.20, 0.20, 10, true)
	for s: int in range(-3, 4):
		var gy: float = 0.36 + float(s) * 0.052
		batch.add_box("plastic_white", xf * Vector3(-0.13, gy, 0.17), Vector3(0.36, 0.012, 0.012), b)
	# Insulated white refrigerant hose running back into wall
	batch.add_cylinder("plastic_white", xf * Vector3(0.41, 0.22, -0.02), xf * Vector3(0.41, 0.85, -0.14), 0.028, 0.028, 6, true)


## Japanese street drink vending machine with emissive display panel & recycling bin.
## `pos` is bottom-center on sidewalk.
static func vending_machine(parent: Node3D, pos: Vector3, facing: Variant, lit: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "VendingMachine"
	root.transform = suspend_frame() * Transform3D(facing_basis(facing), pos)
	parent.add_child(root)

	var vb := Batch.new()
	var w: float = 1.12
	var h: float = 1.84
	var d: float = 0.72
	# Main steel casing + feet
	vb.add_box("metal_dark", Vector3(0.0, 0.03, 0.0), Vector3(w - 0.08, 0.06, d - 0.08), Basis.IDENTITY)
	vb.add_box("plastic_white", Vector3(0.0, h * 0.5 + 0.03, 0.0), Vector3(w, h - 0.06, d), Basis.IDENTITY)
	# Accent top header band & base kick strip (generic original palette, no real brands)
	vb.add_box_mat("vm_accent", Mats.solid_color(Color(0.16, 0.34, 0.52), 0.38, 0.15), Vector3(0.0, h - 0.10, 0.01), Vector3(w + 0.01, 0.16, d + 0.01), Basis.IDENTITY)
	vb.add_box("metal_dark", Vector3(0.0, 0.14, d * 0.5 + 0.005), Vector3(w - 0.04, 0.18, 0.02), Basis.IDENTITY)

	# Upper recessed display bay
	var panel_mat: Material = Mats.emissive(Color(0.95, 0.97, 1.0), 1.45) if lit else Mats.mat("plaster_white")
	vb.add_box_mat("vm_backlit", panel_mat, Vector3(0.0, 1.28, d * 0.5 - 0.02), Vector3(w - 0.14, 0.76, 0.04), Basis.IDENTITY)
	# 3 shelves of colorful drink cans (original colors)
	var can_cols: Array[Color] = [
		Color(0.75, 0.18, 0.16), Color(0.18, 0.44, 0.72), Color(0.22, 0.56, 0.28),
		Color(0.86, 0.66, 0.18), Color(0.88, 0.88, 0.85), Color(0.42, 0.26, 0.16),
		Color(0.20, 0.62, 0.60), Color(0.78, 0.34, 0.18)
	]
	for row: int in range(3):
		var sy: float = 0.98 + float(row) * 0.24
		vb.add_box("metal_dark", Vector3(0.0, sy - 0.01, d * 0.5 + 0.005), Vector3(w - 0.16, 0.02, 0.05), Basis.IDENTITY)
		for col_i: int in range(8):
			var cx: float = -0.42 + float(col_i) * 0.12
			var c_idx: int = (row * 3 + col_i) % can_cols.size()
			var c_col: Color = can_cols[c_idx]
			vb.add_cylinder_mat("can_%d" % c_idx, Mats.solid_color(c_col, 0.28, 0.35), Vector3(cx, sy, d * 0.5 + 0.012), Vector3(cx, sy + 0.12, d * 0.5 + 0.012), 0.028, 0.028, 6, true)
			# Small selection button beneath each can
			var btn_mat: Material = Mats.emissive(Color(0.25, 0.75, 1.0) if row != 2 else Color(1.0, 0.38, 0.22), 1.2) if lit else Mats.mat("metal_dark")
			vb.add_box_mat("vm_btn_%d" % row, btn_mat, Vector3(cx, sy - 0.04, d * 0.5 + 0.022), Vector3(0.055, 0.022, 0.015), Basis.IDENTITY)
	# Glass cover over display bay
	vb.add_box("glass_clear", Vector3(0.0, 1.28, d * 0.5 + 0.045), Vector3(w - 0.12, 0.78, 0.012), Basis.IDENTITY)

	# Coin slot / bill validator panel & dark pickup flap
	vb.add_box("metal_dark", Vector3(0.32, 0.76, d * 0.5 + 0.015), Vector3(0.24, 0.22, 0.03), Basis.IDENTITY)
	vb.add_box("interior_dark", Vector3(-0.08, 0.42, d * 0.5 - 0.01), Vector3(0.68, 0.26, 0.06), Basis.IDENTITY)
	vb.add_box("aluminium", Vector3(-0.08, 0.54, d * 0.5 + 0.015), Vector3(0.70, 0.03, 0.04), Basis.IDENTITY)

	# Companion recycling bin right next to the vending machine
	vb.add_box("steel_painted_green", Vector3(w * 0.5 + 0.24, 0.42, 0.04), Vector3(0.38, 0.84, 0.44), Basis.IDENTITY)
	vb.add_box("plastic_white", Vector3(w * 0.5 + 0.24, 0.86, 0.04), Vector3(0.40, 0.06, 0.46), Basis.IDENTITY)
	vb.add_cylinder("interior_dark", Vector3(w * 0.5 + 0.16, 0.87, 0.08), Vector3(w * 0.5 + 0.16, 0.90, 0.08), 0.055, 0.055, 8, true)
	vb.add_cylinder("interior_dark", Vector3(w * 0.5 + 0.32, 0.87, 0.08), Vector3(w * 0.5 + 0.32, 0.90, 0.08), 0.055, 0.055, 8, true)

	vb.commit(root, "Vending", true)

	var body: StaticBody3D = make_body(root, "metal", "VMBody")
	add_box_collider(body, Vector3(0.18, h * 0.5, 0.0), Vector3(w + 0.46, h, d + 0.06), Basis.IDENTITY)
	pop_frame()
	return root


## Parked Japanese city bicycle (mamachari) with wire basket, rack and kickstand.
static func bicycle(batch: Batch, pos: Vector3, yaw: float = 0.0, frame_mat: String = "steel_painted_green") -> void:
	# Slight 5-degree lean onto kickstand
	var b: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, deg_to_rad(5.0))
	var xf := Transform3D(b, pos)
	var wr: float = 0.33
	var wb: float = 1.06 # wheelbase

	# Front (+Z = +0.53) and rear (-Z = -0.53) wheels
	var wheel_zs: Array[float] = [-wb * 0.5, wb * 0.5]
	for wz: float in wheel_zs:
		var segs: int = 12
		for i: int in range(segs):
			var a0: float = TAU * float(i) / float(segs)
			var a1: float = TAU * float(i + 1) / float(segs)
			var p0: Vector3 = xf * Vector3(0.0, wr + sin(a0) * wr, wz + cos(a0) * wr)
			var p1: Vector3 = xf * Vector3(0.0, wr + sin(a1) * wr, wz + cos(a1) * wr)
			batch.add_cylinder("metal_dark", p0, p1, 0.022, 0.022, 5, false)
			var r0: Vector3 = xf * Vector3(0.0, wr + sin(a0) * (wr - 0.025), wz + cos(a0) * (wr - 0.025))
			var r1: Vector3 = xf * Vector3(0.0, wr + sin(a1) * (wr - 0.025), wz + cos(a1) * (wr - 0.025))
			batch.add_cylinder("aluminium", r0, r1, 0.010, 0.010, 4, false)
		# Hub & crossed spokes
		batch.add_cylinder("aluminium", xf * Vector3(-0.05, wr, wz), xf * Vector3(0.05, wr, wz), 0.022, 0.022, 6, true)
		for sp: int in range(4):
			var ang: float = PI * float(sp) / 4.0
			var sa: Vector3 = xf * Vector3(0.0, wr + sin(ang) * (wr - 0.02), wz + cos(ang) * (wr - 0.02))
			var sb: Vector3 = xf * Vector3(0.0, wr - sin(ang) * (wr - 0.02), wz - cos(ang) * (wr - 0.02))
			batch.add_cylinder("aluminium", sa, sb, 0.005, 0.005, 4, false)

	# Frame points in local bike space (+Z forward)
	var rear_hub: Vector3 = xf * Vector3(0.0, wr, -wb * 0.5)
	var front_hub: Vector3 = xf * Vector3(0.0, wr, wb * 0.5)
	var bb: Vector3 = xf * Vector3(0.0, 0.30, -0.08)
	var seat_top: Vector3 = xf * Vector3(0.0, 0.78, -0.22)
	var head_bot: Vector3 = xf * Vector3(0.0, 0.64, 0.36)
	var head_top: Vector3 = xf * Vector3(0.0, 0.86, 0.30)
	var stem_top: Vector3 = xf * Vector3(0.0, 1.00, 0.25)

	# Step-through mamachari frame tubes
	batch.add_cylinder(frame_mat, bb, seat_top, 0.017, 0.017, 6, true)
	batch.add_cylinder(frame_mat, bb, head_bot, 0.018, 0.018, 6, true)
	batch.add_cylinder(frame_mat, xf * Vector3(0.0, 0.48, -0.14), head_top, 0.015, 0.015, 6, true)
	batch.add_cylinder(frame_mat, head_bot, head_top, 0.020, 0.020, 6, true)
	# Rear stays & front fork
	batch.add_cylinder(frame_mat, rear_hub, bb, 0.012, 0.012, 5, false)
	batch.add_cylinder(frame_mat, rear_hub, xf * Vector3(0.0, 0.72, -0.20), 0.012, 0.012, 5, false)
	batch.add_cylinder(frame_mat, front_hub, head_bot, 0.015, 0.016, 6, false)
	# Stem & swept-back handlebars
	batch.add_cylinder("aluminium", head_top, stem_top, 0.014, 0.014, 6, true)
	batch.add_cylinder("aluminium", stem_top, xf * Vector3(-0.26, 1.02, 0.14), 0.012, 0.012, 6, true)
	batch.add_cylinder("aluminium", stem_top, xf * Vector3(0.26, 1.02, 0.14), 0.012, 0.012, 6, true)
	batch.add_cylinder("metal_dark", xf * Vector3(-0.22, 1.02, 0.16), xf * Vector3(-0.28, 1.02, 0.12), 0.016, 0.016, 6, true)
	batch.add_cylinder("metal_dark", xf * Vector3(0.22, 1.02, 0.16), xf * Vector3(0.28, 1.02, 0.12), 0.016, 0.016, 6, true)
	# Saddle & post
	batch.add_cylinder("aluminium", seat_top, xf * Vector3(0.0, 0.87, -0.24), 0.013, 0.013, 6, true)
	batch.add_box("metal_dark", xf * Vector3(0.0, 0.89, -0.24), Vector3(0.16, 0.06, 0.25), b)
	# Front wire basket (iconic mamachari feature)
	batch.add_box("metal_dark", xf * Vector3(0.0, 0.82, 0.50), Vector3(0.32, 0.02, 0.24), b)
	batch.add_box("metal_dark", xf * Vector3(0.0, 0.94, 0.62), Vector3(0.32, 0.22, 0.018), b)
	batch.add_box("metal_dark", xf * Vector3(0.0, 0.94, 0.38), Vector3(0.32, 0.22, 0.018), b)
	batch.add_box("metal_dark", xf * Vector3(-0.16, 0.94, 0.50), Vector3(0.018, 0.22, 0.24), b)
	batch.add_box("metal_dark", xf * Vector3(0.16, 0.94, 0.50), Vector3(0.018, 0.22, 0.24), b)
	# Rear luggage rack & kickstand
	batch.add_box("aluminium", xf * Vector3(0.0, 0.72, -0.52), Vector3(0.18, 0.02, 0.38), b)
	batch.add_cylinder("metal_dark", rear_hub, xf * Vector3(-0.14, 0.01, -0.62), 0.010, 0.010, 5, true)


## Street planter box with optional layered shrub foliage. `pos` is bottom-center.
static func planter(batch: Batch, pos: Vector3, w: float, d: float, plant: bool = true, pot_mat: String = "terracotta") -> void:
	var h: float = 0.34
	var wall_t: float = 0.045
	# Planter walls + rim lip
	batch.add_box(pot_mat, pos + Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), Basis.IDENTITY)
	batch.add_box(pot_mat, pos + Vector3(0.0, h + 0.02, 0.0), Vector3(w + 0.05, 0.045, d + 0.05), Basis.IDENTITY)
	# Soil bed
	batch.add_box("dirt", pos + Vector3(0.0, h + 0.01, 0.0), Vector3(maxf(w - wall_t * 2.0, 0.08), 0.03, maxf(d - wall_t * 2.0, 0.08)), Basis.IDENTITY)
	if plant:
		var tufts: int = maxi(2, int(round(w / 0.30)))
		for i: int in range(tufts):
			var tx: float = -w * 0.35 + (0.0 if tufts == 1 else float(i) * (w * 0.70 / float(tufts - 1)))
			var th: float = 0.26 + 0.08 * float((i * 7) % 3)
			var base_p: Vector3 = pos + Vector3(tx, h + 0.02, 0.0)
			batch.add_cylinder("wood_dark", base_p, base_p + Vector3(0.0, th * 0.6, 0.0), 0.018, 0.012, 5, false)
			var rot := Basis(Vector3.UP, float(i) * 0.85) * Basis(Vector3.RIGHT, 0.18)
			var leaf_m: String = "leaf_green" if (i % 2 == 0) else "moss"
			batch.add_box(leaf_m, base_p + Vector3(0.0, th * 0.75, 0.0), Vector3(0.26, 0.22, minf(d * 0.85, 0.26)), rot)
			batch.add_box("leaf_green", base_p + Vector3(0.05, th * 1.05, -0.02), Vector3(0.18, 0.16, minf(d * 0.65, 0.18)), Basis(Vector3.UP, float(i) * 1.3 + 0.4))


## Classic Japanese crimson red postbox (yuubin posuto). `pos` is bottom-center.
static func mailbox(batch: Batch, pos: Vector3, facing: Variant, body: StaticBody3D = null) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	# Concrete base pad & dark single pillar leg
	batch.add_box("concrete", xf * Vector3(0.0, 0.04, 0.0), Vector3(0.42, 0.08, 0.42), b)
	batch.add_cylinder("metal_dark", xf * Vector3(0.0, 0.08, 0.0), xf * Vector3(0.0, 0.66, 0.0), 0.075, 0.075, 8, true)
	# Main red enameled box body
	batch.add_box("post_red", xf * Vector3(0.0, 1.00, 0.0), Vector3(0.48, 0.70, 0.44), b)
	# Slightly overhanging weather cap
	batch.add_box("post_red", xf * Vector3(0.0, 1.37, 0.01), Vector3(0.52, 0.06, 0.48), b)
	# Dual mail slots + rain visors on front (+Z)
	batch.add_box("interior_dark", xf * Vector3(-0.11, 1.20, 0.22), Vector3(0.16, 0.05, 0.02), b)
	batch.add_box("interior_dark", xf * Vector3(0.11, 1.20, 0.22), Vector3(0.16, 0.05, 0.02), b)
	batch.add_box("post_red", xf * Vector3(0.0, 1.24, 0.245), Vector3(0.44, 0.03, 0.06), b)
	# White collection timetable plaque
	batch.add_box("plaster_white", xf * Vector3(0.0, 0.90, 0.224), Vector3(0.24, 0.20, 0.012), b)
	if body != null:
		add_box_collider(body, xf * Vector3(0.0, 0.70, 0.0), Vector3(0.52, 1.40, 0.48), b)


## Japanese street lamp with real OmniLight3D (shadow off, range 9m) toggled on at night via Game.scene_changed.
static func street_lamp(parent: Node3D, pos: Vector3, height: float = 5.4, facing: Variant = Vector3.BACK) -> Node3D:
	var root := Node3D.new()
	root.name = "StreetLamp"
	root.transform = suspend_frame() * Transform3D(facing_basis(facing), pos)
	parent.add_child(root)

	var lb := Batch.new()
	# Cast base collar & tapered steel post
	lb.add_cylinder("metal_dark", Vector3.ZERO, Vector3(0.0, 0.42, 0.0), 0.11, 0.085, 8, true)
	lb.add_cylinder("steel_painted_green", Vector3(0.0, 0.40, 0.0), Vector3(0.0, height, 0.0), 0.072, 0.048, 8, true)
	# Angled gooseneck arm toward road (+Z)
	var arm_mid := Vector3(0.0, height + 0.22, 0.42)
	var arm_end := Vector3(0.0, height + 0.16, 0.90)
	lb.add_cylinder("steel_painted_green", Vector3(0.0, height - 0.04, 0.0), arm_mid, 0.038, 0.032, 8, true)
	lb.add_cylinder("steel_painted_green", arm_mid, arm_end, 0.032, 0.028, 8, true)
	# Fixture hood shade
	lb.add_cylinder("metal_dark", arm_end + Vector3(0.0, 0.05, 0.0), arm_end + Vector3(0.0, -0.06, 0.0), 0.11, 0.24, 10, true)
	lb.commit(root, "LampPost", true)

	# Separate bulb mesh so it switches between frosted glass (day) and glowing emissive (night)
	var bulb_b := Batch.new()
	bulb_b.add_cylinder("glass_frosted", arm_end + Vector3(0.0, -0.05, 0.0), arm_end + Vector3(0.0, -0.18, 0.0), 0.11, 0.08, 8, true)
	var bulb_meshes: Array[MeshInstance3D] = bulb_b.commit(root, "LampBulb", false)
	var bulb_mi: MeshInstance3D = bulb_meshes[0] if not bulb_meshes.is_empty() else null

	var omni := OmniLight3D.new()
	omni.name = "LampLight"
	omni.position = arm_end + Vector3(0.0, -0.26, 0.0)
	omni.light_color = Color(1.0, 0.85, 0.60)
	omni.light_energy = 1.65
	omni.omni_range = 9.0
	omni.omni_attenuation = 1.6
	omni.shadow_enabled = false
	root.add_child(omni)

	var on_scene := func(s: Dictionary) -> void:
		if not is_instance_valid(omni):
			return
		var h: float = float(s.get("hour", 15.0))
		var is_night: bool = (h < 6.2 or h >= 17.5)
		omni.visible = is_night
		if bulb_mi != null and is_instance_valid(bulb_mi):
			if is_night:
				bulb_mi.material_override = Mats.emissive(Color(1.0, 0.88, 0.64), 2.8)
			else:
				bulb_mi.material_override = Mats.mat("glass_frosted")

	Game.scene_changed.connect(on_scene)
	root.tree_exiting.connect(func() -> void:
		if Game.scene_changed.is_connected(on_scene):
			Game.scene_changed.disconnect(on_scene)
	)
	on_scene.call(Game.state)

	var body: StaticBody3D = make_body(root, "metal", "LampBody")
	add_box_collider(body, Vector3(0.0, 1.5, 0.0), Vector3(0.24, 3.0, 0.24), Basis.IDENTITY)
	pop_frame()
	return root


# ------------------------------------------------------------------ building facade details

## Sloped canvas shop awning with front valance flap and side support arms.
static func awning(
	batch: Batch,
	pos: Vector3,
	width: float,
	depth: float,
	drop: float,
	facing: Variant,
	color: Color
) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	var slope_len: float = sqrt(depth * depth + drop * drop)
	var ang: float = atan2(drop, depth)
	var sloped_b: Basis = b * Basis(Vector3.RIGHT, ang)
	var fabric_mat: Material = Mats.colored_fabric(color)
	var key: String = "awning_" + color.to_html(false)

	# Sloped canopy
	batch.add_box_mat(key, fabric_mat, xf * Vector3(0.0, -drop * 0.5, depth * 0.5), Vector3(width, 0.045, slope_len), sloped_b)
	# Front vertical hanging valance flap
	batch.add_box_mat(key, fabric_mat, xf * Vector3(0.0, -drop - 0.11, depth), Vector3(width, 0.22, 0.025), b)
	# Side support arms
	batch.add_cylinder("metal_dark", xf * Vector3(-width * 0.46, -drop - 0.25, 0.02), xf * Vector3(-width * 0.46, -drop, depth - 0.04), 0.016, 0.016, 6, true)
	batch.add_cylinder("metal_dark", xf * Vector3(width * 0.46, -drop - 0.25, 0.02), xf * Vector3(width * 0.46, -drop, depth - 0.04), 0.016, 0.016, 6, true)
	batch.add_box("metal_dark", xf * Vector3(0.0, 0.01, 0.03), Vector3(width + 0.04, 0.06, 0.06), b)


## Traditional split doorway cloth noren curtain hanging on a wooden rod.
static func noren(
	batch: Batch,
	pos: Vector3,
	width: float,
	height: float,
	facing: Variant,
	cloth_mat: String = "cloth_noren_blue",
	panels: int = 4
) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	# Horizontal wooden hanging pole + wall brackets
	batch.add_cylinder("wood_light", xf * Vector3(-width * 0.56, 0.0, 0.08), xf * Vector3(width * 0.56, 0.0, 0.08), 0.018, 0.018, 6, true)
	batch.add_box("metal_dark", xf * Vector3(-width * 0.52, 0.0, 0.04), Vector3(0.025, 0.04, 0.09), b)
	batch.add_box("metal_dark", xf * Vector3(width * 0.52, 0.0, 0.04), Vector3(0.025, 0.04, 0.09), b)
	# Individual cloth flaps with narrow slits
	var count: int = maxi(2, panels)
	var gap: float = 0.035
	var pw: float = (width - gap * float(count - 1)) / float(count)
	for i: int in range(count):
		var px: float = -width * 0.5 + pw * 0.5 + float(i) * (pw + gap)
		var gentle_sway := Basis(Vector3.RIGHT, deg_to_rad(-3.0 - float(i % 2) * 2.5))
		batch.add_box(cloth_mat, xf * Vector3(px, -height * 0.5, 0.08), Vector3(pw, height, 0.014), b * gentle_sway)


## Cantilevered upper-floor balcony with concrete slab, railing, and optional laundry pole + clothes.
static func balcony(
	batch: Batch,
	pos: Vector3,
	width: float,
	depth: float,
	facing: Variant,
	rail_style: String = "balcony",
	with_laundry: bool = false,
	seed_val: int = 1
) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	var slab_t: float = 0.16
	# Cantilevered floor slab + side brackets
	batch.add_box("concrete", xf * Vector3(0.0, -slab_t * 0.5, depth * 0.5), Vector3(width, slab_t, depth), b)
	batch.add_box("concrete_old", xf * Vector3(0.0, 0.05, depth - 0.05), Vector3(width, 0.10, 0.10), b)
	# Perimeter railing (front + both sides)
	var p_fl: Vector3 = xf * Vector3(-width * 0.5 + 0.05, 0.02, depth - 0.05)
	var p_fr: Vector3 = xf * Vector3(width * 0.5 - 0.05, 0.02, depth - 0.05)
	var p_bl: Vector3 = xf * Vector3(-width * 0.5 + 0.05, 0.02, 0.06)
	var p_br: Vector3 = xf * Vector3(width * 0.5 - 0.05, 0.02, 0.06)
	railing(batch, p_fl, p_fr, 1.05, rail_style)
	railing(batch, p_bl, p_fl, 1.05, rail_style)
	railing(batch, p_br, p_fr, 1.05, rail_style)

	if with_laundry:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		var pole_y: float = 1.68
		var pole_z: float = depth * 0.58
		batch.add_cylinder("aluminium", xf * Vector3(-width * 0.44, pole_y, pole_z), xf * Vector3(width * 0.44, pole_y, pole_z), 0.016, 0.016, 6, true)
		batch.add_cylinder("metal_dark", xf * Vector3(-width * 0.42, 0.85, depth - 0.06), xf * Vector3(-width * 0.42, pole_y, pole_z), 0.012, 0.012, 5, false)
		batch.add_cylinder("metal_dark", xf * Vector3(width * 0.42, 0.85, depth - 0.06), xf * Vector3(width * 0.42, pole_y, pole_z), 0.012, 0.012, 5, false)
		var items: int = clampi(int(width / 0.65), 2, 5)
		for k: int in range(items):
			var lx: float = -width * 0.34 + (0.0 if items == 1 else float(k) * (width * 0.68 / float(items - 1)))
			var gh: float = rng.randf_range(0.45, 0.72)
			var gw: float = rng.randf_range(0.30, 0.42)
			var cmat: String = "laundry_white" if (k % 2 == 0) else "laundry_blue"
			var sway: float = rng.randf_range(-0.10, 0.10)
			batch.add_box(cmat, xf * Vector3(lx, pole_y - gh * 0.5 - 0.05, pole_z), Vector3(gw, gh, 0.025), b * Basis(Vector3.RIGHT, sway))


## Window-mounted exterior flower box with greenery.
static func flower_box(batch: Batch, pos: Vector3, width: float, facing: Variant) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	batch.add_box("wood_dark", xf * Vector3(0.0, 0.08, 0.14), Vector3(width, 0.18, 0.22), b)
	batch.add_box("metal_dark", xf * Vector3(-width * 0.38, -0.02, 0.12), Vector3(0.03, 0.08, 0.22), b)
	batch.add_box("metal_dark", xf * Vector3(width * 0.38, -0.02, 0.12), Vector3(0.03, 0.08, 0.22), b)
	var tufts: int = maxi(2, int(round(width / 0.28)))
	for i: int in range(tufts):
		var tx: float = -width * 0.36 + (0.0 if tufts == 1 else float(i) * (width * 0.72 / float(tufts - 1)))
		batch.add_box("leaf_green" if i % 2 == 0 else "moss", xf * Vector3(tx, 0.23, 0.14), Vector3(0.22, 0.16, 0.18), b * Basis(Vector3.UP, float(i) * 0.7))


## Exterior Japanese electric/gas utility meter box with vertical conduit.
static func meter_box(batch: Batch, pos: Vector3, facing: Variant) -> void:
	var b: Basis = facing_basis(facing)
	var xf := Transform3D(b, pos)
	batch.add_box("plastic_white", xf * Vector3(0.0, 0.0, 0.07), Vector3(0.26, 0.34, 0.14), b)
	batch.add_box("glass_clear", xf * Vector3(0.0, 0.04, 0.145), Vector3(0.14, 0.10, 0.01), b)
	batch.add_cylinder("metal_dark", xf * Vector3(0.0, 0.17, 0.04), xf * Vector3(0.0, 1.35, 0.04), 0.016, 0.016, 5, false)
	batch.add_cylinder("metal_dark", xf * Vector3(0.0, -0.17, 0.04), xf * Vector3(0.0, -1.0, 0.04), 0.016, 0.016, 5, false)
