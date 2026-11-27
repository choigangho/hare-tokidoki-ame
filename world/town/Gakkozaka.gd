class_name Gakkozaka
extends Node3D
## 学校坂 — the climb from 五辻 up the 10 m terrace scarp to the school (DESIGN_WALK §7.4, §8 step 6).
## The road cuts into the scarp (切通し): a ring-stamped concrete carriageway, a stepped footway on the
## west side under a battered stone wall (石垣) with bamboo above, a poured retaining wall with drain
## holes and a green fence on the east. The terrain is carved by `carve()` (called from Terrain.h) so the
## grid follows the road; the walls cover the 2 m grid's sloping transition band.
## Offsets are measured to the right of the climb direction (south), so + is west.

const CTRL := [Vector2(0, 275.2), Vector2(0, 284), Vector2(-2, 297), Vector2(-5, 309), Vector2(-8, 320), Vector2(-10, 330)]
const EASE := 7.0              # vertical-curve length at each end
const O_C := 0.35              # carve corridor centre offset
const CORE := 4.05             # carved flat half-width
const OUTER := 7.6             # back to natural ground
const CW := [-2.4, 2.0]        # carriageway
const GUT := -2.7              # east wall face (gutter between it and the carriageway)
const WALK := [2.0, 3.4]       # stepped footway
const STONE_O := 3.4           # foot of the 石垣
const BATTER := 0.3            # stone face leans back this much per metre of height
const W_OUT := 7.9             # back edge of both walls
const RISE := 0.16             # footway step rise

static var _pts := PackedVector2Array()
static var _cs := PackedFloat32Array()
static var _L := 0.0
static var _y0 := 0.0
static var _y1 := 0.0

var B: Kit.Batch
var body: StaticBody3D
var ys: Array[float] = []
var dirs: Array[Vector2] = []
var _leaves: Array[Transform3D] = []
var _ground := SurfaceTool.new()   # wall-top banks drawn with the terrain shader so they match the slope

# ------------------------------------------------------------------ shared geometry (terrain uses it)
## natural ground plus the other earthworks, without this cut
static func base_h(x: float, z: float) -> float:
	return RailLine.carve(x, z, TownPlan.pad(x, z, Terrain.h_raw(x, z)))

static func _init_line() -> void:
	if _pts.size() > 0: return
	for p: Vector2 in Lanes.dense(CTRL, true, 1.0):
		_pts.append(p)
	_cs.append(0.0)
	for i in range(1, _pts.size()):
		_cs.append(_cs[i - 1] + _pts[i].distance_to(_pts[i - 1]))
	_L = _cs[_cs.size() - 1]
	_y0 = base_h(_pts[0].x, _pts[0].y) + 0.06
	var e := _pts[_pts.size() - 1]
	_y1 = base_h(e.x, e.y) + 0.08

static func length() -> float:
	_init_line()
	return _L

## road surface height at distance s up the slope: straight grade with eased ends
static func road_y(s: float) -> float:
	_init_line()
	s = clampf(s, 0.0, _L)
	var k := 1.0 / (_L - EASE)
	var f: float
	if s < EASE: f = k * s * s / (2.0 * EASE)
	elif s > _L - EASE: f = 1.0 - k * (_L - s) * (_L - s) / (2.0 * EASE)
	else: f = k * (s - EASE * 0.5)
	return lerpf(_y0, _y1, f)

static func grade() -> float:
	_init_line()
	return (_y1 - _y0) / (_L - EASE)

## (s, offset) of the nearest centre-line point; s runs on past both ends
static func project(x: float, z: float) -> Vector2:
	_init_line()
	var q := Vector2(x, z)
	var best := INF
	var out := Vector2.ZERO
	var n := _pts.size()
	for i in n - 1:
		var a := _pts[i]
		var ab := _pts[i + 1] - a
		var l := ab.length()
		var t := (q - a).dot(ab) / (l * l)
		if i > 0: t = maxf(t, 0.0)
		if i < n - 2: t = minf(t, 1.0)
		var p := a + ab * t
		var d2 := q.distance_squared_to(p)
		if d2 < best:
			best = d2
			var dir := ab / l
			out = Vector2(_cs[i] + t * l, (q - p).dot(Vector2(-dir.y, dir.x)))
	return out

## world point at distance s, offset o
static func at(s: float, o := 0.0) -> Vector2:
	_init_line()
	var n := _pts.size()
	var i := 0
	while i < n - 2 and _cs[i + 1] < s: i += 1
	var a := _pts[i]; var b := _pts[i + 1]
	var t := (s - _cs[i]) / (_cs[i + 1] - _cs[i])
	var d := (b - a).normalized()
	return a + (b - a) * t + Vector2(-d.y, d.x) * o

static func dir_at(s: float) -> Vector2:
	_init_line()
	var i := 0
	while i < _pts.size() - 2 and _cs[i + 1] < s: i += 1
	return (_pts[i + 1] - _pts[i]).normalized()

## terrain earthwork: lower (or raise) the ground to the road through the cut
static func carve(x: float, z: float, y: float) -> float:
	if x < -24.0 or x > 14.0 or z < 266.0 or z > 344.0: return y
	var so := project(x, z)
	var fade := smoothstep(CORE, OUTER, absf(so.y - O_C))
	fade = maxf(fade, smoothstep(0.0, -3.0, so.x))
	fade = maxf(fade, smoothstep(_L + 2.0, _L + 8.0, so.x))
	if fade >= 1.0: return y
	return lerpf(road_y(so.x) - 0.12, y, fade)

## true near the cut (keeps woods and lots off it)
static func near(x: float, z: float, pad := 2.0) -> bool:
	if x < -30.0 or x > 20.0 or z < 266.0 or z > 350.0: return false
	var so := project(x, z)
	return so.x > -2.0 and so.x < _L + 6.0 and absf(so.y - O_C) < OUTER + pad

# ------------------------------------------------------------------ build
func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_init_line()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "GakkozakaBody")
	_ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _pts.size():
		ys.append(road_y(_cs[i]))
		dirs.append(Lanes.dirp(Array(_pts), i))
	_road()
	_steps()
	_stone_wall()
	_east_wall()
	_bamboo()
	_things()
	B.commit(self, "Gakkozaka")
	_commit_ground()
	_leaf_clumps()
	var an := Anchor.new()
	an.anchor_name = "gakkozaka"
	var top := at(_L - 3.0)
	an.position = Vector3(top.x, road_y(_L - 3.0), top.y)
	an.name = "A_gakkozaka"
	add_child(an)
	print("gakkozaka built in %d ms: %.0f m, rise %.1f m, grade %d%%" % [Time.get_ticks_msec() - t0, _L, _y1 - _y0, roundi(grade() * 100.0)])

func _P(i: int, o: float, dy := 0.0) -> Vector3:
	var p := _pts[i] + Lanes.rt(dirs[i]) * o
	return Vector3(p.x, ys[i] + dy, p.y)

func _yaw_basis(d: Vector2) -> Basis:
	return Basis(Vector3.UP, atan2(d.x, d.y))

## tilted box collider spanning offsets o0..o1 between samples i and i+1, top at the road surface + dy
func _slab_collider(i: int, o0: float, o1: float, dy := 0.0) -> void:
	var m0 := _P(i, (o0 + o1) * 0.5, dy)
	var m1 := _P(i + 1, (o0 + o1) * 0.5, dy)
	var fx := (m1 - m0).normalized()
	var fz := fx.cross(Vector3.UP).normalized()
	var bas := Basis(fx, fz.cross(fx), fz)
	Kit.add_box_collider(body, (m0 + m1) * 0.5 - bas.y * 0.3, Vector3(m0.distance_to(m1) + 0.25, 0.6, o1 - o0), bas)

func _road() -> void:
	var ring := ShaderMaterial.new()
	ring.shader = preload("res://world/common/zaka.gdshader")
	var gut := M.concrete_dark()
	var n := _pts.size()
	for i in n - 1:
		B.add_quad_mat("gz_road", ring, _P(i, CW[0]), _P(i + 1, CW[0]), _P(i + 1, CW[1]), _P(i, CW[1]), Vector3.UP)
		# a shallow concrete gutter along the east wall
		B.add_quad_mat("gz_gut", gut, _P(i, GUT, -0.07), _P(i + 1, GUT, -0.07), _P(i + 1, CW[0], -0.07), _P(i, CW[0], -0.07), Vector3.UP)
		B.add_quad_mat("gz_gut", gut, _P(i, CW[0], -0.07), _P(i + 1, CW[0], -0.07), _P(i + 1, CW[0]), _P(i, CW[0]))
		_slab_collider(i, GUT, CW[1])
	# landing at the top: the road runs on level for a few metres onto the terrace
	var e := _pts[n - 1]
	var d := dirs[n - 1]
	var r := Lanes.rt(d)
	var y := ys[n - 1]
	var c := [e + r * GUT, e + r * WALK[1], e + r * WALK[1] + d * 7.0, e + r * GUT + d * 7.0]
	B.add_quad_mat("gz_road", ring, Vector3(c[0].x, y, c[0].y), Vector3(c[3].x, y, c[3].y), Vector3(c[2].x, y, c[2].y), Vector3(c[1].x, y, c[1].y), Vector3.UP)
	var mid: Vector2 = (c[0] + c[2]) * 0.5
	Kit.add_box_collider(body, Vector3(mid.x, y - 0.3, mid.y), Vector3(WALK[1] - GUT, 0.6, 7.0), _yaw_basis(d))
	# painted words on the way up
	_ground_label("通学路", at(6.0, -0.2), ys[6] + 0.012, d_at_i(6), Color(0.9, 0.9, 0.86))
	_ground_label("スピード落とせ", at(_L * 0.55, -0.2), road_y(_L * 0.55) + 0.012, dir_at(_L * 0.55), Color(0.9, 0.9, 0.86))

func d_at_i(i: int) -> Vector2:
	return dirs[i]

## stepped footway: one box per step, the treads follow the road grade
func _steps() -> void:
	var conc := M.concrete()
	var nose := Mats.solid_color(Color(0.78, 0.68, 0.32), 0.7)
	var h := ys[0] + 0.16
	var s_a := 0.0
	var w := WALK[1] - WALK[0]
	var om := (WALK[0] + WALK[1]) * 0.5
	while s_a < _L - 0.05:
		var s_b := _s_where(h + 0.12)
		if s_b <= s_a + 0.25: s_b = minf(s_a + 0.25, _L)
		var sm := (s_a + s_b) * 0.5
		var p := at(sm, om)
		var d := dir_at(sm)
		var bas := _yaw_basis(d)
		var bot := road_y(s_a) - 0.5
		var hh := h - bot
		var ln := s_b - s_a + 0.03
		B.add_box_mat("gz_step", conc, Vector3(p.x, bot + hh * 0.5, p.y), Vector3(w, hh, ln), bas)
		Kit.add_box_collider(body, Vector3(p.x, bot + hh * 0.5, p.y), Vector3(w, hh, ln), bas)
		var f := at(s_a + 0.04, om)
		B.add_box_mat("gz_nose", nose, Vector3(f.x, h + 0.004, f.y), Vector3(w - 0.1, 0.012, 0.06), bas)
		s_a = s_b
		h += RISE
	# handrail on the wall side, in 3 m runs
	var s := 0.5
	while s < _L - 0.5:
		var s2 := minf(s + 3.0, _L - 0.3)
		var a2 := at(s, WALK[1] - 0.2); var b2 := at(s2, WALK[1] - 0.2)
		Kit.railing(B, Vector3(a2.x, road_y(s) + 0.1, a2.y), Vector3(b2.x, road_y(s2) + 0.1, b2.y), 0.85, "pipe")
		s = s2

## s where the road (plus the kerb rise) reaches height y
func _s_where(y: float) -> float:
	var lo := 0.0; var hi := _L
	if road_y(hi) + 0.16 < y: return _L
	for _k in 28:
		var m := (lo + hi) * 0.5
		if road_y(m) + 0.16 < y: lo = m
		else: hi = m
	return hi

## top of a wall between offsets: highest natural ground there plus a coping
func _wall_top(i: int, o0: float, o1: float, min_h: float) -> float:
	var t := -INF
	for k in 5:
		var o := lerpf(o0, o1, k / 4.0)
		var p := _pts[i] + Lanes.rt(dirs[i]) * o
		t = maxf(t, base_h(p.x, p.y))
	return maxf(t + 0.25, ys[i] + min_h)

func _stone_wall() -> void:
	var stone := Mats.mat("stone_wall")
	var n := _pts.size()
	var tops: Array[float] = []
	for i in n:
		tops.append(_wall_top(i, STONE_O, STONE_O + 2.5, 0.55))
	for i in n - 1:
		var fo0 := STONE_O + BATTER * (tops[i] - ys[i])
		var fo1 := STONE_O + BATTER * (tops[i + 1] - ys[i + 1])
		var b0 := _P(i, STONE_O, -0.3); var b1 := _P(i + 1, STONE_O, -0.3)
		var t0 := _P(i, fo0, tops[i] - ys[i]); var t1 := _P(i + 1, fo1, tops[i + 1] - ys[i + 1])
		var inward := Lanes.rt(dirs[i]) * -1.0
		B.add_quad_mat("gz_stone", stone, b0, b1, t1, t0, Vector3(inward.x, 0.3, inward.y))
		# cut-stone coping, then moss back to the bank
		var c0 := _P(i, fo0 + 0.35, tops[i] - ys[i]); var c1 := _P(i + 1, fo1 + 0.35, tops[i + 1] - ys[i + 1])
		B.add_quad_mat("gz_cope", M.concrete(), t0, t1, c1, c0, Vector3.UP)
		var o0 := _bank_edge(i, W_OUT); var o1 := _bank_edge(i + 1, W_OUT)
		_gquad(c0 - Vector3(0, 0.05, 0), c1 - Vector3(0, 0.05, 0), o1, o0, Vector3.UP)
		var out := Lanes.rt(dirs[i])
		_gquad(o0, o1, o1 - Vector3(0, 1.2, 0), o0 - Vector3(0, 1.2, 0), Vector3(out.x, 0, out.y))
		_wall_collider(i, STONE_O, W_OUT, tops[i])
		if tops[i] - ys[i] > 1.6 and i % 3 == 0 and i + 3 < n:
			var a := _P(i, fo0 + 0.25, tops[i] - ys[i]); var b := _P(i + 3, STONE_O + BATTER * (tops[i + 3] - ys[i + 3]) + 0.25, tops[i + 3] - ys[i + 3])
			Kit.railing(B, a, b, 1.1, "school")
	_end_cap(0, STONE_O, W_OUT, tops[0], stone, -1.0)
	_end_cap(n - 1, STONE_O, W_OUT, tops[n - 1], stone, 1.0)

func _east_wall() -> void:
	var conc := M.concrete_dark()
	var pipe := M.paint(Color(0.62, 0.62, 0.6), 0.5)
	var hole := M.dark()
	var n := _pts.size()
	var tops: Array[float] = []
	for i in n:
		tops.append(_wall_top(i, GUT - 2.0, GUT, 0.6))
	for i in n - 1:
		var r := Lanes.rt(dirs[i])
		var b0 := _P(i, GUT, -0.3); var b1 := _P(i + 1, GUT, -0.3)
		var t0 := _P(i, GUT, tops[i] - ys[i]); var t1 := _P(i + 1, GUT, tops[i + 1] - ys[i + 1])
		B.add_quad_mat("gz_ewall", conc, b0, b1, t1, t0, Vector3(r.x, 0, r.y))
		var c0 := _P(i, GUT - 0.3, tops[i] - ys[i]); var c1 := _P(i + 1, GUT - 0.3, tops[i + 1] - ys[i + 1])
		B.add_quad_mat("gz_ewall", conc, t0, t1, c1, c0, Vector3.UP)
		var o0 := _bank_edge(i, -W_OUT); var o1 := _bank_edge(i + 1, -W_OUT)
		_gquad(c0 - Vector3(0, 0.05, 0), c1 - Vector3(0, 0.05, 0), o1, o0, Vector3.UP)
		_gquad(o0, o1, o1 - Vector3(0, 1.2, 0), o0 - Vector3(0, 1.2, 0), Vector3(-r.x, 0, -r.y))
		_wall_collider(i, -W_OUT, GUT, tops[i])
		var hgt := tops[i] - ys[i]
		# 水抜き穴: PVC drain pipes poking out of the wall, two rows where it is tall
		if i % 2 == 1 and hgt > 1.4:
			for row: float in [0.45, 2.1]:
				if hgt < row + 0.8: continue
				var p := _P(i, GUT, row)
				var q := p + Vector3(r.x, 0, r.y) * 0.07
				B.add_cylinder_mat("gz_pipe", pipe, p, q, 0.045, 0.045, 8, false)
				B.add_cylinder_mat("gz_hole", hole, q - Vector3(r.x, 0, r.y) * 0.01, q + Vector3(r.x, 0, r.y) * 0.002, 0.034, 0.034, 8, true)
		# green mesh fence along the top
		if hgt > 1.2 and i % 3 == 0 and i + 3 < n:
			var a := _P(i, GUT - 0.15, hgt); var b := _P(i + 3, GUT - 0.15, tops[i + 3] - ys[i + 3])
			Kit.railing(B, a, b, 1.2, "school")
	_end_cap(0, -W_OUT, GUT, tops[0], conc, -1.0)
	_end_cap(n - 1, -W_OUT, GUT, tops[n - 1], conc, 1.0)

## outer edge of the bank behind a wall: on the natural ground, so the bank slopes from the coping into it
func _bank_edge(i: int, o: float) -> Vector3:
	var p := _pts[i] + Lanes.rt(dirs[i]) * o
	return Vector3(p.x, base_h(p.x, p.y) + 0.03, p.y)

func _wall_collider(i: int, o0: float, o1: float, top: float) -> void:
	var m0 := _P(i, (o0 + o1) * 0.5)
	var m1 := _P(i + 1, (o0 + o1) * 0.5)
	var y0 := minf(ys[i], ys[i + 1]) - 0.4
	var c := (m0 + m1) * 0.5
	Kit.add_box_collider(body, Vector3(c.x, (y0 + top) * 0.5, c.z), Vector3(absf(o1 - o0), top - y0, m0.distance_to(m1) + 0.05), _yaw_basis(dirs[i]))

func _end_cap(i: int, o0: float, o1: float, top: float, mat: Material, sgn: float) -> void:
	var d := dirs[i] * sgn
	B.add_quad_mat("gz_cap_%s" % mat.get_instance_id(), mat, _P(i, o0, -0.3), _P(i, o1, -0.3), _P(i, o1, top - ys[i]), _P(i, o0, top - ys[i]), Vector3(d.x, 0, d.y))

# ------------------------------------------------------------------ bamboo above the stone wall
func _bamboo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var culm := Mats.solid_color(Color(0.42, 0.52, 0.26), 0.55)
	var old := Mats.solid_color(Color(0.58, 0.56, 0.34), 0.7)
	var s := 1.0
	while s < _L - 2.0:
		s += rng.randf_range(0.7, 1.3)
		for side: float in [1.0, -1.0]:
			# the east bank keeps bamboo only on the scarp face near the bottom
			if side < 0.0 and s > 22.0: continue
			var o := side * rng.randf_range(W_OUT + 0.6, W_OUT + 9.0)
			var base := at(s, o)
			var gy := Terrain.hg(base.x, base.y) - 0.05
			for _k in rng.randi_range(1, 3):
				var bp := base + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
				var hgt := rng.randf_range(7.0, 11.0)
				# lean in over the cut
				var lean := Lanes.rt(dir_at(s)) * -side * rng.randf_range(0.6, 1.8)
				var top := Vector3(bp.x + lean.x, gy + hgt, bp.y + lean.y)
				var bot := Vector3(bp.x, gy, bp.y)
				var r := rng.randf_range(0.035, 0.055)
				B.add_cylinder_mat("gz_culm", culm if rng.randf() < 0.8 else old, bot, top, r, r * 0.6, 6, false)
				for f: float in [0.5, 0.62, 0.72, 0.82, 0.9, 0.98]:
					var lp := bot.lerp(top, f)
					var sc := rng.randf_range(1.4, 2.3) * (1.2 - f * 0.4)
					var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
					_leaves.append(Transform3D(bas * Basis.from_scale(Vector3(sc, sc * 0.6, sc)), lp + Vector3(0, -sc * 0.12, 0)))

## leaf sprays: two crossed alpha-cut cards per spray, drooping out from the culm
func _leaf_clumps() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var a := k * PI * 0.5
		var u := Vector3(cos(a), 0, sin(a)) * 0.5
		var n := Vector3(-sin(a), 0, cos(a))
		var v := [[-u + Vector3(0, -0.5, 0), Vector2(0, 1)], [u + Vector3(0, -0.5, 0), Vector2(1, 1)], [u + Vector3(0, 0.5, 0), Vector2(1, 0)], [-u + Vector3(0, 0.5, 0), Vector2(0, 0)]]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(v[idx][1])
			st.add_vertex(v[idx][0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = _leaves.size()
	for k in _leaves.size():
		mm.set_instance_transform(k, _leaves[k])
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Forest.leaf_tex("broad")
	mat.albedo_color = Color(0.5, 0.66, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	mat.backlight_enabled = true
	mat.backlight = Color(0.25, 0.32, 0.12)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.name = "BambooLeaves"
	add_child(mi)

## a quad in the terrain-shaded bank mesh (vertex colour: slope, forest cover as the terrain shader expects)
func _gquad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, want: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var v0: Vector3 = tri[0]; var v1: Vector3 = tri[1]; var v2: Vector3 = tri[2]
		var nrm := (v2 - v0).cross(v1 - v0).normalized()
		if nrm.dot(want) < 0.0:
			var t := v1; v1 = v2; v2 = t
			nrm = -nrm
		for v: Vector3 in [v0, v1, v2]:
			_ground.set_normal(nrm)
			_ground.set_uv(Vector2(v.x, v.z))
			_ground.set_color(Color(clampf((1.0 - nrm.y) * 3.2, 0.0, 1.0), 0.0, 0.0))
			_ground.add_vertex(v)

func _commit_ground() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ground.commit()
	for c in get_parent().get_children():
		if c is Terrain: mi.material_override = (c as Terrain).mat
	mi.name = "GakkozakaBanks"
	add_child(mi)

# ------------------------------------------------------------------ lamps, signs, top landing
func _things() -> void:
	for s: float in [12.0, 34.0, _L - 2.0]:
		var p := at(s, GUT + 0.15)
		var r := Lanes.rt(dir_at(s))
		Kit.street_lamp(self, Vector3(p.x, road_y(s) - 0.07, p.y), 4.6, Vector3(r.x, 0, r.y))
	# steep-grade warning at the foot, on the east side, facing down the slope
	var wp := at(2.0, GUT + 0.2)
	var wy := road_y(2.0)
	var d0 := dir_at(2.0)
	B.add_cylinder("metal_dark", Vector3(wp.x, wy, wp.y), Vector3(wp.x, wy + 2.5, wp.y), 0.035, 0.035, 6, false)
	var face := Vector3(-d0.x, 0, -d0.y)
	var sign_c := Vector3(wp.x, wy + 2.15, wp.y) + face * 0.04
	var fb := Basis(Vector3.UP, atan2(face.x, face.z))
	var diamond := fb * Basis(Vector3.BACK, PI * 0.25)
	B.add_box_mat("gz_warn", Mats.solid_color(Color(0.95, 0.78, 0.12), 0.5), sign_c, Vector3(0.5, 0.5, 0.02), diamond)
	B.add_box_mat("gz_warn_rim", M.black(), sign_c - face * 0.006, Vector3(0.56, 0.56, 0.015), diamond)
	_label("%d%%" % roundi(grade() * 100.0), sign_c + face * 0.015 + Vector3(0, -0.04, 0), face, 0.0042, Color(0.08, 0.08, 0.08))
	_label("上り急勾配", sign_c + face * 0.015 + Vector3(0, -0.5, 0), face, 0.0016, Color(0.1, 0.1, 0.1))
	B.add_box_mat("gz_plate", Mats.solid_color(Color(0.95, 0.95, 0.93), 0.5), sign_c + Vector3(0, -0.5, 0) - face * 0.002, Vector3(0.6, 0.18, 0.015), fb)
	# curve mirror and a vending machine on the top landing
	var n := _pts.size()
	var e := _pts[n - 1]
	var d := dirs[n - 1]
	var r := Lanes.rt(d)
	var y := ys[n - 1]
	var mp2 := e + r * (GUT + 0.3) + d * 5.5
	var mp := Vector3(mp2.x, y, mp2.y)
	var orange := Mats.solid_color(Color(0.9, 0.5, 0.15), 0.6)
	B.add_cylinder_mat("gz_mpole", orange, mp, mp + Vector3(0, 2.9, 0), 0.05, 0.05, 8, false)
	var look := Vector3(-d.x + r.x * 0.5, 0, -d.y + r.y * 0.5).normalized()
	var mc := mp + Vector3(0, 3.1, 0)
	B.add_cylinder_mat("gz_mrim", orange, mc, mc + look * 0.1, 0.42, 0.42, 16, true)
	B.add_cylinder_mat("gz_mglass", Mats.solid_color(Color(0.7, 0.75, 0.8), 0.05, 0.9), mc + look * 0.1, mc + look * 0.12, 0.38, 0.38, 16, true)
	Kit.add_box_collider(body, mp + Vector3(0, 1.4, 0), Vector3(0.15, 2.8, 0.15))
	var vp := e + r * (WALK[1] - 0.5) + d * 3.2
	Kit.vending_machine(self, Vector3(vp.x, y, vp.y), Vector3(-r.x, 0, -r.y), true)

func _label(text: String, p: Vector3, facing: Vector3, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.transform = Transform3D(Kit.facing_basis(facing), p)
	add_child(l)

## words painted on the road, read by someone walking up the slope
func _ground_label(text: String, p: Vector2, y: float, d: Vector2, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = 64
	l.pixel_size = 0.012
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	# lie flat, the text's top pointing up the slope
	var up := Vector3(d.x, 0, d.y)
	var right := up.cross(Vector3.UP).normalized()
	l.transform = Transform3D(Basis(right, up, Vector3.UP), Vector3(p.x, y, p.y))
	add_child(l)
