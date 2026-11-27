class_name Shinkan
extends Node3D
## 朝霧高校 part 2b — 新館 and 坂の廊下 (DESIGN_WALK §7.4).
##   新館: the newest block, an L turned 8° off the old grid on a 1.5 m fill south of the forecourt. The long arm
##   runs east, the short arm south; three storeys, closed except the entrance lobby at the west end. An outside
##   非常階段 on the north face climbs to the roof, where the 天体観測ドーム sits over the corner of the L.
##   坂の廊下: a glazed corridor leaving the south end of the 特別教室棟 east leg and climbing 1.5 m in 24 m to
##   the lobby — the two blocks never agreed on a ground level, so the corridor makes up the difference.

const O := Vector2(-22.0, 366.0)     # local origin: north-west corner of the long arm
const ANG := 0.13962634              # 8°
const NY := 12.2                     # ground-floor level
const FH := 3.6
const NR := NY + 3.0 * FH            # roof deck (23.0)
const LONG := 46.0                   # long arm x 0..46, z 0..10
const DEP := 10.0
const SHORT_Z := 32.0                # short arm x 36..46, z 10..32
const LOBBY := 10.0                  # lobby x 0..10
const DOOR_W := [1.8, 5.6]           # lobby west door (local z)
const STAIR := [2.0, 3.4, 6.0, 7.4]  # W landing | flights | E landing (local x)
const LANE_A := [-1.35, -0.1]        # next to the wall (local z)
const LANE_B := [-2.7, -1.45]
const DOME := Vector2(41.0, 5.0)
const DOME_R := 2.95
const CW := 2.6                      # corridor inner width

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var R: Basis
var _wall: Material
var _glass: StandardMaterial3D

static func ex() -> Vector3:
	return Vector3(cos(ANG), 0.0, sin(ANG))

static func ez() -> Vector3:
	return Vector3(-sin(ANG), 0.0, cos(ANG))

## local (x, y, z) → world
static func w(lx: float, y: float, lz: float) -> Vector3:
	return Vector3(O.x, y, O.y) + ex() * lx + ez() * lz

## world (x, z) → local (x, z)
static func loc(x: float, z: float) -> Vector2:
	var d := Vector2(x - O.x, z - O.y)
	return Vector2(d.x * cos(ANG) + d.y * sin(ANG), -d.x * sin(ANG) + d.y * cos(ANG))

## raised fill under the 新館 (Terrain.h calls this after School.pad)
static func pad(x: float, z: float, y: float) -> float:
	if x < -40.0 or x > 40.0 or z < 350.0 or z > 415.0:
		return y
	var l := loc(x, z)
	var dx := maxf(maxf(-0.5 - l.x, l.x - (LONG + 1.0)), 0.0)
	var dz := maxf(maxf(-3.5 - l.y, l.y - (SHORT_Z + 1.5)), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d >= 5.0:
		return y
	var k := 1.0 - smoothstep(0.0, 5.0, d)
	return lerpf(y, NY - 0.4, k)

static func fy(i: int) -> float:
	return NY + FH * i

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 7420
	R = Basis(ex(), Vector3.UP, ez())
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "ShinkanBody")
	_wall = Mats.mat("plaster_white")
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.62, 0.72, 0.76, 0.28)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 0.08
	_glass.metallic_specular = 0.8
	_blocks()
	_lobby()
	_stair()
	_roof()
	_dome()
	_saka()
	_lighting()
	B.commit(self, "Shinkan")
	_dome_mesh()
	_markers()
	print("shinkan built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
## box given by local min / max corners
func _lb(mat_name: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	var c := w((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, (mn.z + mx.z) * 0.5)
	B.add_box(mat_name, c, mx - mn, R)
	if collide:
		Kit.add_box_collider(body, c, mx - mn, R)

func _lbm(key: String, m: Material, mn: Vector3, mx: Vector3, collide := false) -> void:
	var c := w((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, (mn.z + mx.z) * 0.5)
	B.add_box_mat(key, m, c, mx - mn, R)
	if collide:
		Kit.add_box_collider(body, c, mx - mn, R)

func _label(text: String, p: Vector3, facing: Vector3, px: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.transform = Transform3D(Kit.facing_basis(facing), p)
	add_child(l)
	return l

## world outward normal of a local direction
func _out(ox: float, oz: float) -> Vector3:
	return (ex() * ox + ez() * oz).normalized()

## windows along a local face from a to b (local x, z), outward (ox, oz)
func _face(a: Vector2, b: Vector2, ox: float, oz: float, floors: Array, bay := 3.3, wd := 2.4, ht := 1.7) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var n := maxi(1, int(L / bay))
	var m := (L - n * bay) * 0.5
	var out := _out(ox, oz)
	for f: int in floors:
		for k in n:
			var p := a + d * (m + bay * (k + 0.5))
			Kit.sash_window(B, w(p.x, fy(f) + 0.85, p.y) + out * 0.02, wd, ht, out, "school", true)
		var c := (a + b) * 0.5
		B.add_box("concrete_old", w(c.x, fy(f) + 2.88, c.y) + out * 0.32, Vector3(L, 0.12, 0.64), Kit.facing_basis(out))

# ------------------------------------------------------------------ the L
func _blocks() -> void:
	var bot := NY - 1.6
	_lbm("sh_wall", _wall, Vector3(LOBBY, bot, 0), Vector3(LONG, NR, DEP), true)
	_lbm("sh_wall", _wall, Vector3(36.0, bot, DEP), Vector3(LONG, NR, SHORT_Z), true)
	_lbm("sh_wall", _wall, Vector3(0, NY + FH - 0.3, 0), Vector3(LOBBY, NR, DEP), true)
	_lb("concrete", Vector3(0, bot, 0), Vector3(LOBBY, NY - 0.35, DEP), true)
	# plinth band
	for seg: Array in [[Vector2(0, 0), Vector2(LONG, 0)], [Vector2(LONG, 0), Vector2(LONG, SHORT_Z)], [Vector2(36, SHORT_Z), Vector2(LONG, SHORT_Z)],
			[Vector2(36, DEP), Vector2(36, SHORT_Z)], [Vector2(0, DEP), Vector2(36, DEP)], [Vector2(0, 0), Vector2(0, DEP)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var mn := Vector3(minf(a.x, b.x) - 0.04, bot, minf(a.y, b.y) - 0.04)
		var mx := Vector3(maxf(a.x, b.x) + 0.04, NY - 0.1, maxf(a.y, b.y) + 0.04)
		_lb("concrete_old", mn, mx)
	_face(Vector2(LOBBY, 0), Vector2(LONG, 0), 0, -1, [0, 1, 2])
	_face(Vector2(STAIR[3] + 0.4, 0), Vector2(LOBBY, 0), 0, -1, [1, 2], 2.6, 2.0)
	_face(Vector2(LOBBY, DEP), Vector2(36, DEP), 0, 1, [0, 1, 2])
	_face(Vector2(0, DEP), Vector2(LOBBY, DEP), 0, 1, [1, 2], 3.3, 2.4)
	_face(Vector2(LONG, 0), Vector2(LONG, SHORT_Z), 1, 0, [0, 1, 2])
	_face(Vector2(36, DEP), Vector2(36, SHORT_Z), -1, 0, [0, 1, 2])
	_face(Vector2(36, SHORT_Z), Vector2(LONG, SHORT_Z), 0, 1, [0, 1, 2], 3.3, 2.0)
	_face(Vector2(0, 0), Vector2(0, DEP), -1, 0, [1, 2], 3.3, 2.0)
	# name on the long arm, a clock over the lobby
	var nm := w(24.0, fy(2) + 2.6, -0.06)
	_label("新 館", nm, _out(0, -1), 0.01, Color(0.35, 0.35, 0.38), 96)
	var ck := w(LOBBY - 2.0, fy(2) + 1.9, -0.05)
	B.add_cylinder_mat("sh_clock", Mats.solid_color(Color(0.95, 0.95, 0.93), 0.5), ck, ck + _out(0, -1) * 0.08, 0.55, 0.55, 20, true)
	B.add_box("metal_dark", ck + _out(0, -1) * 0.1 + Vector3(0, 0.14, 0), Vector3(0.04, 0.3, 0.02), Kit.facing_basis(_out(0, -1)))
	B.add_box("metal_dark", ck + _out(0, -1) * 0.1 + Vector3(0.1, 0, 0), Vector3(0.24, 0.035, 0.02), Kit.facing_basis(_out(0, -1)))

# ------------------------------------------------------------------ entrance lobby (walkable)
func _lobby() -> void:
	var base := NY - 0.35
	var H := FH + 0.05
	var rel := NY - base
	_lb("linoleum_grey", Vector3(0.1, NY - 0.35, 0.1), Vector3(LOBBY - 0.1, NY, DEP - 0.1), true)
	Kit.wall_with_openings(B, body, w(0, base, DEP), w(0, base, 0), H, 0.2, "plaster_white",
		[{"x0": DEP - DOOR_W[1], "x1": DEP - DOOR_W[0], "y0": rel, "y1": rel + 2.5}])
	Kit.wall_with_openings(B, body, w(0, base, 0), w(LOBBY, base, 0), H, 0.2, "plaster_white",
		[{"x0": 0.3, "x1": 1.8, "y0": rel, "y1": rel + 2.2}, {"x0": 3.0, "x1": 9.0, "y0": rel + 1.2, "y1": rel + 2.6}])
	Kit.wall_with_openings(B, body, w(LOBBY, base, 0), w(LOBBY, base, DEP), H, 0.2, "plaster_white", [])
	Kit.wall_with_openings(B, body, w(LOBBY, base, DEP), w(0, base, DEP), H, 0.2, "plaster_white", [])
	# north windows (real, so the stair outside shows), entrance glass on the south side
	Kit.sash_window(B, w(6.0, NY + 1.2, -0.02), 6.0, 1.4, _out(0, -1), "school", false)
	for k in 3:
		Kit.sash_window(B, w(2.2 + k * 2.8, NY + 0.05, DEP + 0.02), 2.4, 2.5, _out(0, 1), "school", true)
	# trophy case, bench, notice board, a mat at the corridor door
	_lb("wood_dark", Vector3(LOBBY - 0.7, NY, 2.0), Vector3(LOBBY - 0.12, NY + 1.9, 7.0), true)
	_lbm("sh_glass", _glass, Vector3(LOBBY - 0.74, NY + 0.9, 2.05), Vector3(LOBBY - 0.7, NY + 1.85, 6.95))
	var gold := Mats.solid_color(Color(0.8, 0.65, 0.25), 0.35, 0.8)
	for k in 6:
		var z := 2.5 + k * 0.8
		B.add_cylinder_mat("sh_cup", gold, w(LOBBY - 0.4, NY + 1.0, z), w(LOBBY - 0.4, NY + 1.25 + 0.08 * (k % 3), z), 0.07, 0.11, 8, true)
	_label("栄光の記録", w(LOBBY - 0.75, NY + 1.75, 4.5), _out(-1, 0), 0.0024, Color(0.25, 0.2, 0.1))
	_lb("wood_light", Vector3(2.0, NY + 0.42, DEP - 0.62), Vector3(6.0, NY + 0.47, DEP - 0.2), true)
	_lbm("sh_mat", Mats.solid_color(Color(0.22, 0.26, 0.3), 0.95), Vector3(0.15, NY, DOOR_W[0] + 0.3), Vector3(1.4, NY + 0.01, DOOR_W[1] - 0.3))
	_label("新館\n← 特別教室棟（坂の廊下）", w(0.12, NY + 2.7, (DOOR_W[0] + DOOR_W[1]) * 0.5), _out(1, 0), 0.0022, Color(0.2, 0.25, 0.4))

# ------------------------------------------------------------------ 非常階段 to the roof
func _flight_x(xa: float, xb: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var n := int(ceil(absf(y1 - y0) / 0.18))
	var dh := (y1 - y0) / n
	var dx := (xb - xa) / n
	var tread := Mats.solid_color(Color(0.28, 0.3, 0.3), 0.6, 0.5)
	for k in n:
		var top := y0 + dh * (k + 1)
		var a := xa + dx * k
		var b := xa + dx * (k + 1)
		_lbm("sh_tread", tread, Vector3(minf(a, b), top - 0.05, z0), Vector3(maxf(a, b), top, z1))
	var run := absf(xb - xa)
	var ang := atan2(y1 - y0, run)
	var lbas := Basis(Vector3(0, 0, 1), ang * signf(xb - xa))
	var bas := R * lbas
	var mid := w((xa + xb) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var L := sqrt(run * run + (y1 - y0) * (y1 - y0))
	# steel stringers and the walking ramp
	for zz: float in [z0, z1]:
		B.add_box("steel_painted_green", w((xa + xb) * 0.5, (y0 + y1) * 0.5 - 0.15, zz), Vector3(L, 0.25, 0.06), bas)
	Kit.add_box_collider(body, mid - bas.y * 0.1, Vector3(L, 0.2, z1 - z0), bas)

func _stair() -> void:
	var dh := FH * 0.5
	var green := "steel_painted_green"
	# apron along the north face, level with the lobby
	_lb("concrete", Vector3(-0.6, NY - 0.5, -3.4), Vector3(STAIR[3] + 0.6, NY - 0.02, 0.0), true)
	for k in 6:
		var y0 := NY + dh * k
		var y1 := y0 + dh
		if k % 2 == 0:
			_flight_x(STAIR[1], STAIR[2], LANE_B[0], LANE_B[1], y0, y1)
			_lb(green, Vector3(STAIR[2], y1 - 0.12, LANE_B[0]), Vector3(STAIR[3], y1, LANE_A[1]), true)
		else:
			_flight_x(STAIR[2], STAIR[1], LANE_A[0], LANE_A[1], y0, y1)
			_lb(green, Vector3(STAIR[0], y1 - 0.12, LANE_B[0]), Vector3(STAIR[1], y1, LANE_A[1]), true)
			# a steel door onto each floor (the roof has none: it opens through the parapet)
			if k < 5:
				_lb("metal_dark", Vector3(STAIR[0] + 0.2, y1, -0.06), Vector3(STAIR[1] - 0.2, y1 + 2.0, -0.01))
		# outer railing along the flight (lane B side) and the landing it reaches
		var zr: float = LANE_B[0] - 0.05
		if k % 2 == 0:
			Kit.railing(B, w(STAIR[1], y0, zr), w(STAIR[2], y1, zr), 1.0, "pipe")
			Kit.railing(B, w(STAIR[2], y1, zr), w(STAIR[3], y1, zr), 1.0, "pipe")
		else:
			Kit.railing(B, w(STAIR[1], y0, zr), w(STAIR[2], y1, zr), 1.0, "pipe")
			Kit.railing(B, w(STAIR[0], y1, zr), w(STAIR[1], y1, zr), 1.0, "pipe")
	# columns at the outer corners, the spine plate between the lanes, storage under the second flight
	for xx: float in [STAIR[0] + 0.08, STAIR[3] - 0.08]:
		_lb(green, Vector3(xx - 0.07, NY - 0.1, LANE_B[0] - 0.12), Vector3(xx + 0.07, NR + 1.0, LANE_B[0] + 0.02))
	_lb("metal_dark", Vector3(STAIR[1], NY, LANE_B[1]), Vector3(STAIR[2], NR - 0.2, LANE_A[0]), true)
	_lb("metal_dark", Vector3(STAIR[1] + 0.1, NY, LANE_A[0] + 0.05), Vector3(STAIR[2] - 0.2, NY + 1.4, LANE_A[1] - 0.05), true)
	# invisible guards: outer side full height, the east end, and the west end above head height
	Kit.add_box_collider(body, w((STAIR[0] + STAIR[3]) * 0.5, (NY + NR + 1.2) * 0.5, LANE_B[0] - 0.08), Vector3(STAIR[3] - STAIR[0], NR + 1.2 - NY, 0.06), R)
	Kit.add_box_collider(body, w(STAIR[3] + 0.03, (NY + NR + 1.2) * 0.5, (LANE_B[0] + LANE_A[1]) * 0.5), Vector3(0.06, NR + 1.2 - NY, LANE_A[1] - LANE_B[0]), R)
	Kit.add_box_collider(body, w(STAIR[0] - 0.03, (NY + 2.2 + NR + 1.2) * 0.5, (LANE_B[0] + LANE_A[1]) * 0.5), Vector3(0.06, NR + 1.2 - NY - 2.2, LANE_A[1] - LANE_B[0]), R)
	for k in range(1, 4):
		var y := NY + FH * k
		Kit.railing(B, w(STAIR[0], y, LANE_B[0]), w(STAIR[0], y, LANE_A[1]), 1.0, "pipe")
	_lb("plaster_white", Vector3(STAIR[0] - 0.02, NY + 1.1, -0.14), Vector3(STAIR[0] + 0.9, NY + 1.5, -0.1))
	_label("屋上 天体観測ドーム ↑", w(STAIR[0] + 0.44, NY + 1.3, -0.145), _out(0, -1), 0.0015, Color(0.15, 0.2, 0.35))

# ------------------------------------------------------------------ roof
func _roof() -> void:
	var cop := "concrete_old"
	_lb(cop, Vector3(0.1, NR, 0.1), Vector3(LONG - 0.1, NR + 0.02, DEP - 0.1))
	_lb(cop, Vector3(36.1, NR, DEP - 0.1), Vector3(LONG - 0.1, NR + 0.02, SHORT_Z - 0.1))
	var ph := 1.1
	var segs := [
		[Vector3(0, 0, 0), Vector3(STAIR[0], 0, 0.22)], [Vector3(STAIR[1], 0, 0), Vector3(LONG, 0, 0.22)],
		[Vector3(LONG - 0.22, 0, 0), Vector3(LONG, 0, SHORT_Z)], [Vector3(36.0, 0, SHORT_Z - 0.22), Vector3(LONG, 0, SHORT_Z)],
		[Vector3(36.0, 0, DEP), Vector3(36.22, 0, SHORT_Z)], [Vector3(0, 0, DEP - 0.22), Vector3(36.22, 0, DEP)],
		[Vector3(0, 0, 0), Vector3(0.22, 0, DEP)],
	]
	for s: Array in segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		_lbm("sh_wall", _wall, Vector3(a.x, NR, a.z), Vector3(b.x, NR + ph, b.z), true)
		_lb("aluminium", Vector3(a.x - 0.02, NR + ph, a.z - 0.02), Vector3(b.x + 0.02, NR + ph + 0.05, b.z + 0.02))
	# 高架水槽 on a steel frame, a stair penthouse that nobody can open, a TV aerial
	var tx := 20.0
	for lx: float in [tx - 1.4, tx + 1.4]:
		for lz: float in [3.6, 6.4]:
			_lb("steel_painted_green", Vector3(lx - 0.06, NR, lz - 0.06), Vector3(lx + 0.06, NR + 1.6, lz + 0.06))
	_lbm("sh_tank", Mats.solid_color(Color(0.78, 0.8, 0.78), 0.6), Vector3(tx - 1.6, NR + 1.6, 3.4), Vector3(tx + 1.6, NR + 3.4, 6.6), false)
	Kit.add_box_collider(body, w(tx, NR + 1.7, 5.0), Vector3(3.2, 3.4, 3.2), R)
	_lbm("sh_wall", _wall, Vector3(12.0, NR, 6.0), Vector3(15.0, NR + 2.6, DEP - 0.22), true)
	_lb("metal_dark", Vector3(12.6, NR, 5.95), Vector3(13.6, NR + 2.0, 6.0))
	B.add_cylinder("aluminium", w(30.0, NR, 8.5), w(30.0, NR + 3.5, 8.5), 0.03, 0.03, 6, true)
	for k in 3:
		B.add_box("aluminium", w(30.0, NR + 2.6 + k * 0.3, 8.5), Vector3(1.2 - k * 0.25, 0.02, 0.02), R)

# ------------------------------------------------------------------ 天体観測ドーム
func _dome() -> void:
	var c := w(DOME.x, NR, DOME.y)
	B.add_cylinder_mat("sh_drum", _wall, c, c + Vector3(0, 2.2, 0), 2.9, 2.9, 24, true)
	Kit.add_box_collider(body, c + Vector3(0, 1.1, 0), Vector3(5.6, 2.2, 5.6), R)
	B.add_cylinder("aluminium", c + Vector3(0, 2.15, 0), c + Vector3(0, 2.25, 0), 3.02, 3.02, 24, true)
	# door on the side facing the stair, with its plate
	var out := _out(-1, 0)
	var dp := c + out * 2.92
	B.add_box("metal_dark", dp + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.08), Kit.facing_basis(out))
	B.add_box_mat("sh_plate", Mats.solid_color(Color(0.95, 0.95, 0.92), 0.6), dp + out * 0.06 + Vector3(0, 1.55, 0.0) + ez() * 0.9, Vector3(0.7, 0.32, 0.02), Kit.facing_basis(out))
	_label("天体観測室\n使用時は地学科へ", dp + out * 0.075 + Vector3(0, 1.55, 0) + ez() * 0.9, out, 0.0016, Color(0.12, 0.12, 0.15))
	# the shutter slit, closed, running over the crown towards the south
	var slit := Mats.solid_color(Color(0.3, 0.32, 0.34), 0.5, 0.6)
	var ctr := c + Vector3(0, 2.2, 0)
	var dir := ez()
	for k in 10:
		var ph := deg_to_rad(4.0 + k * 9.0)
		var n := (dir * cos(ph) + Vector3.UP * sin(ph)).normalized()
		var bas := Basis(ex(), n, ex().cross(n))
		B.add_box_mat("sh_slit", slit, ctr + n * (DOME_R + 0.015), Vector3(0.75, 0.03, 0.5), bas)

func _dome_mesh() -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = DOME_R
	sm.height = DOME_R * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	mi.mesh = sm
	mi.material_override = Mats.mat("aluminium")
	mi.position = w(DOME.x, NR + 2.2, DOME.y)
	add_child(mi)

# ------------------------------------------------------------------ 坂の廊下
func _saka() -> void:
	var a := Vector3(-38.7, School.fy(0), School.LZ1)
	var b := w(0.0, NY, (DOOR_W[0] + DOOR_W[1]) * 0.5)
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var L := d.length()
	d /= L
	var r := Vector3.UP.cross(d)
	var rise := b.y - a.y
	var ang := atan2(rise, L)
	var bas := Basis(r, Vector3.UP, d) * Basis(Vector3.RIGHT, -ang)
	var cs := cos(ang)
	var P := func(t: float, s: float) -> Vector3: return a + d * t + r * s + Vector3.UP * (rise * t / L)
	# the planes the corridor starts and ends on: the east leg's south wall, the lobby's west wall
	var tcut := func(s: float, p0: Vector3, n: Vector3) -> float:
		return (p0 - a - r * s).dot(n) / d.dot(n)
	var wall_s := Vector3(0, 0, School.LZ1 + 0.12)
	var lob := w(-0.12, 0, 0)
	var mid: Vector3 = P.call(L * 0.5, 0.0)
	_bn_b("linoleum_grey", mid - bas.y * 0.15, Vector3(CW + 0.3, 0.3, L / cs), bas, true)
	var ts := []
	for s: float in [-1.0, 1.0]:
		var off := s * (CW * 0.5 + 0.08)
		var t0: float = tcut.call(off, wall_s, Vector3(0, 0, 1))
		var t1: float = tcut.call(off, lob, -ex())
		ts.append([t0, t1])
		var c: Vector3 = P.call((t0 + t1) * 0.5, off)
		var ln := (t1 - t0) / cs
		_bn_b("plaster_white", c + bas.y * 0.5, Vector3(0.16, 1.0, ln), bas, true)
		B.add_box("aluminium", c + bas.y * 1.02, Vector3(0.22, 0.04, ln), bas)
		B.add_box_mat("sh_glass", _glass, c + bas.y * 1.75, Vector3(0.03, 1.42, ln), bas)
		B.add_box("aluminium", c + bas.y * 2.47, Vector3(0.12, 0.06, ln), bas)
		var t := t0 + 0.8
		while t < t1 - 0.3:
			var q: Vector3 = P.call(t, off)
			B.add_box("aluminium", q + Vector3(0, 1.75, 0), Vector3(0.07, 1.45, 0.07))
			t += 1.7
		# piers under the corridor
		t = t0 + 1.0
		while t < t1 - 0.5:
			var q: Vector3 = P.call(t, s * (CW * 0.5 - 0.05))
			var g := Terrain.hg(q.x, q.z)
			if q.y - 0.3 - g > 0.08:
				B.add_box("concrete_old", Vector3(q.x, (g - 0.2 + q.y - 0.3) * 0.5, q.z), Vector3(0.3, q.y - 0.3 - g + 0.2, 0.3))
			t += 3.4
	var tr0 := maxf(float(ts[0][0]), float(ts[1][0]))
	var tr1 := minf(float(ts[0][1]), float(ts[1][1]))
	var rc: Vector3 = P.call((tr0 + tr1) * 0.5, 0.0)
	B.add_box("concrete", rc + bas.y * 2.62, Vector3(CW + 0.6, 0.16, (tr1 - tr0) / cs), bas)
	B.add_box("concrete_old", rc + bas.y * 2.5, Vector3(CW + 0.7, 0.1, (tr1 - tr0) / cs + 0.1), bas)
	var tube := Mats.emissive(Color(0.95, 0.97, 1.0), 1.4)
	var t2 := tr0 + 2.0
	while t2 < tr1 - 1.0:
		var q: Vector3 = P.call(t2, 0.0)
		B.add_box_mat("sh_tube", tube, q + bas.y * 2.5, Vector3(0.12, 0.05, 1.2), bas)
		t2 += 5.0
	# door sills at both ends
	_bn_b("linoleum_grey", Vector3(-38.7, School.fy(0) - 0.15, School.LZ1 + 0.55), Vector3(2.6, 0.3, 1.1), Basis.IDENTITY, true)
	_lb("linoleum_grey", Vector3(-1.6, NY - 0.3, DOOR_W[0]), Vector3(0.12, NY, DOOR_W[1]), true)
	# the slope is the point: a notice at the bottom
	_label("廊下は走らない", P.call(tr0 + 0.4, -(CW * 0.5 - 0.02)) + Vector3(0, 1.55, 0), r, 0.0022, Color(0.55, 0.1, 0.08))

func _bn_b(mat_name: String, c: Vector3, size: Vector3, bas: Basis, collide := false) -> void:
	B.add_box(mat_name, c, size, bas)
	if collide:
		Kit.add_box_collider(body, c, size, bas)

# ------------------------------------------------------------------ lights, anchors
func _lighting() -> void:
	var tube := Mats.emissive(Color(0.95, 0.97, 1.0), 1.4)
	for p: Vector2 in [Vector2(3.0, 5.0), Vector2(7.0, 5.0)]:
		_lbm("sh_tube", tube, Vector3(p.x - 0.6, NY + FH - 0.36, p.y - 0.07), Vector3(p.x + 0.6, NY + FH - 0.31, p.y + 0.07))
	var ol := OmniLight3D.new()
	ol.position = w(5.0, NY + 2.8, 5.0)
	ol.omni_range = 8.0
	ol.light_energy = 0.8
	ol.light_color = Color(0.95, 0.97, 1.0)
	add_child(ol)
	var ol2 := OmniLight3D.new()
	ol2.position = Vector3(-31.0, 13.0, 361.0)
	ol2.omni_range = 9.0
	ol2.light_energy = 0.6
	ol2.light_color = Color(0.95, 0.97, 1.0)
	add_child(ol2)

func _markers() -> void:
	var yaw := -ANG
	var defs := [
		["saka_rouka", Vector3(-38.7, School.fy(0), School.LZ1 - 1.0), atan2(-0.675, -0.738)],
		["shinkan_lobby", w(2.0, NY, 4.0), yaw - PI * 0.5],
		["shinkan_roof", w(4.0, NR, 2.0), yaw - PI * 0.5],
		["dome", w(DOME.x - 4.0, NR, DOME.y), yaw - PI * 0.5],
	]
	for df: Array in defs:
		var an := Anchor.new()
		an.anchor_name = df[0]
		an.position = df[1]
		an.rotation.y = df[2]
		an.name = "A_" + df[0]
		add_child(an)
	var ints := [
		["dome_door", "천체 돔 문", w(DOME.x - 3.1, NR + 1.2, DOME.y)],
		["roof_tank", "고가 수조", w(20.0, NR + 1.2, 2.6)],
		["trophy_case", "트로피 장식장", w(LOBBY - 0.9, NY + 1.2, 4.5)],
		["saka_notice", "복도에서 뛰지 말 것", Vector3(-33.0, 12.0, 357.5)],
	]
	for it_d: Array in ints:
		var it := Interactable.new()
		it.id = it_d[0]
		it.label = it_d[1]
		it.position = it_d[2]
		it.name = "I_" + it_d[0]
		add_child(it)
