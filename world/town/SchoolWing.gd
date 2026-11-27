class_name SchoolWing
extends Node3D
## 朝霧高校 part 2a — the 旧館 north wing that leaps off the scarp edge over 蛍川 and 旧街道 on pilotis
## (DESIGN_WALK §7.3 #6, §7.4). Two closed storeys at the 旧館 floor levels stand on 10 m columns; the old
## road, the channel and its walk pass underneath. On the east side the ground floor is an open 外廊下.
## A concrete stair tower in the south lot of the old road — the 通用口, open to residents by day — climbs to
## the gallery, and a passage cut through the 旧館 ground floor lets out into the yard (주민 통행로).

const X0 := -105.0          # wing body west face
const X1 := -94.0           # body | gallery
const GX1 := -91.6          # gallery outer edge (the 2F above overhangs to here)
const TX0 := -91.6          # stair tower
const TX1 := -86.8
const LW := [-91.4, -89.3]  # tower west lane
const LE := [-89.1, -87.0]  # tower east lane
const LAND := 1.4
const RUN := 2.4
const N_FLIGHTS := 6

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var _old: Material
var _lit: Array[OmniLight3D] = []
var zn := 0.0               # north end of the wing (over the far drain of the old road)
var zs := 0.0               # south end (inside the 旧館)
var tz0 := 0.0              # stair tower north wall
var tz1 := 0.0

static func yt() -> float:
	return School.ofy(0)

static func under() -> float:
	return School.ofy(0) - 0.5

static func roof() -> float:
	return School.ofy(2)

## 旧街道 centre line z at x (the polyline runs west → east)
static func road_z(x: float) -> float:
	var K := TownPlan.KYUKAIDO
	for i in K.size() - 1:
		var a: Vector2 = K[i]
		var b: Vector2 = K[i + 1]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return (K[K.size() - 1] as Vector2).y

static func old_face(x: float) -> float:
	return Terrain.scarp_z(x) + 20.5 - School.OLD_D * 0.5

static func near(x: float, z: float, pad_m := 2.0) -> bool:
	return x > X0 - pad_m and x < TX1 + pad_m and z > road_z(X0) - 3.4 - pad_m and z < old_face(X1) + pad_m

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 7411
	zn = road_z(X0) - 3.2
	zs = old_face(X1) + 1.0
	tz0 = road_z((TX0 + TX1) * 0.5) + 5.2
	tz1 = tz0 + LAND * 2.0 + RUN
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "SchoolWingBody")
	_old = Mats.mat("plaster_cream")
	_apron()
	_pilotis()
	_wing()
	_gallery()
	_tower()
	_passage()
	_things()
	_lighting()
	B.commit(self, "SchoolWing")
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("school wing built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _bn(mat_name: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box(mat_name, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _bo(mn: Vector3, mx: Vector3, collide := true) -> void:
	B.add_box_mat("sw_old", _old, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

## a box between two points (beam), w wide and h deep, top at the points' y
func _beam(a: Vector3, b: Vector3, w: float, h: float) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var L := d.length()
	if L < 0.05:
		return
	d /= L
	var bas := Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d)
	B.add_box("concrete_old", (a + b) * 0.5 - Vector3(0, h * 0.5, 0), Vector3(w, h, L + w), bas)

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

func _windows(a: Vector3, b: Vector3, out: Vector3, floors: Array, bay := 3.4, w := 2.3, h := 1.7, sill := 0.85) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var d := (b - a) / L
	var n := maxi(1, int(L / bay))
	var m := (L - n * bay) * 0.5
	for fyv: float in floors:
		for k in n:
			var p := a + d * (m + bay * (k + 0.5)) + out * 0.02
			Kit.sash_window(B, Vector3(p.x, fyv + sill, p.z), w, h, out, "school", true)
		var c := (a + b) * 0.5 + out * 0.3
		B.add_box("concrete_old", Vector3(c.x, fyv + 2.9, c.z), Vector3(L, 0.12, 0.6), Kit.facing_basis(out))

# ------------------------------------------------------------------ the south lot under the wing
func _apron() -> void:
	# a concrete apron from the road drain to the channel walk, laid square to the road
	var a := Vector2(X0 - 0.5, road_z(X0 - 0.5))
	var b := Vector2(TX1 + 1.5, road_z(TX1 + 1.5))
	var d := (b - a).normalized()
	var r := Vector2(-d.y, d.x)
	var L := a.distance_to(b)
	var o0 := Kyukaido.HW + Kyukaido.DR
	var o1 := 15.5
	var c := (a + b) * 0.5 + r * (o0 + o1) * 0.5
	var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y))
	var top := TownPlan.WALK_Y
	B.add_box_mat("sw_apron", Mats.mat("concrete"), Vector3(c.x, top - 0.2, c.y), Vector3(L, 0.4, o1 - o0), bas)
	Kit.add_box_collider(body, Vector3(c.x, top - 0.2, c.y), Vector3(L, 0.4, o1 - o0), bas)
	# a kerb where the apron meets the gravel behind
	var k := (a + b) * 0.5 + r * o1
	B.add_box("concrete_old", Vector3(k.x, top - 0.1, k.y), Vector3(L, 0.3, 0.25), bas)

# ------------------------------------------------------------------ columns and beams
func _col_xs() -> Array:
	return [X0 + 0.4, (X0 + X1) * 0.5, X1, GX1 - 0.25]

func _rows() -> Array:
	# each row: Array of Vector3 column tops (x, under, z); the two road rows follow the road edges
	var rows: Array = []
	for side: float in [-1.0, 1.0]:
		var row: Array = []
		for x: float in _col_xs():
			row.append(Vector3(x, under(), road_z(x) + side * 2.72))
		rows.append(row)
	var zc := road_z((X0 + GX1) * 0.5)
	var z := zc + 9.0
	while z < zs - 2.0:
		var x_mid := (X0 + GX1) * 0.5
		var ch := Terrain.scarp_z(x_mid) - Hotarugawa.OFF
		var g := Terrain.hg(x_mid, z)
		if (z < ch - 3.7 or z > ch + 1.6) and g < 8.6:
			var row: Array = []
			for x: float in _col_xs():
				row.append(Vector3(x, under(), z))
			rows.append(row)
		z += 6.5
	return rows

func _pilotis() -> void:
	var rows := _rows()
	for ri in rows.size():
		var row: Array = rows[ri]
		for ci in row.size():
			var t: Vector3 = row[ci]
			# the gallery-edge column stands clear of the stair tower
			if ci == row.size() - 1 and t.z > tz0 - 0.5 and t.z < tz1 + 0.5:
				continue
			var g := minf(Terrain.hg(t.x, t.z), TownPlan.WALK_Y) if ri < 2 else Terrain.hg(t.x, t.z)
			var mn := Vector3(t.x - 0.28, g - 0.6, t.z - 0.28)
			var mx := Vector3(t.x + 0.28, t.y, t.z + 0.28)
			B.add_box("concrete_old", (mn + mx) * 0.5, mx - mn)
			Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)
			B.add_box("concrete", Vector3(t.x, g + 0.08, t.z), Vector3(0.8, 0.3, 0.8))
			# rain streaks down the column's north face
			B.add_box_mat("sw_stain", Mats.solid_color(Color(0.36, 0.36, 0.33), 0.95), Vector3(t.x, (g + t.y) * 0.5 + 1.5, t.z - 0.285), Vector3(0.22, t.y - g - 3.0, 0.01))
			if ci > 0:
				_beam(row[ci - 1], t, 0.4, 0.75)
		if ri > 0:
			var prev: Array = rows[ri - 1]
			for ci in row.size():
				_beam(prev[ci], row[ci], 0.35, 0.6)
	# from the first road row the beams run north to the wing's end
	for t: Vector3 in rows[0]:
		_beam(t, Vector3(t.x, t.y, zn + 0.2), 0.35, 0.6)

# ------------------------------------------------------------------ the wing
func _wing() -> void:
	var u := under()
	var y1 := School.ofy(1) - 0.35
	var ry := roof()
	_bo(Vector3(X0, u, zn), Vector3(X1, ry, zs))
	_bo(Vector3(X1, y1, zn), Vector3(GX1, ry, zs))
	# slab edge band at the underside
	_bn("concrete_old", Vector3(X0 - 0.05, u - 0.02, zn - 0.05), Vector3(GX1 + 0.05, u + 0.5, zn + 0.3))
	Kit.flat_parapet_roof(B, X0, zn, GX1, zs - 0.6, ry, 0.8, "plaster_cream")
	var f0 := yt()
	var f1 := School.ofy(1)
	_windows(Vector3(X0, 0, zs - 1.5), Vector3(X0, 0, zn + 0.6), Vector3.LEFT, [f0, f1])
	_windows(Vector3(GX1, 0, zn + 0.6), Vector3(GX1, 0, zs - 1.5), Vector3.RIGHT, [f1])
	_windows(Vector3(X1, 0, zn + 1.2), Vector3(X1, 0, zs - 1.5), Vector3.RIGHT, [f0], 4.2, 1.8, 1.5, 0.95)
	_windows(Vector3(X0 + 0.4, 0, zn), Vector3(X1, 0, zn), Vector3.FORWARD, [f0, f1], 3.6)
	_windows(Vector3(X1, 0, zn), Vector3(GX1, 0, zn), Vector3.FORWARD, [f1], 2.4, 1.6)
	# 懸垂幕 hung down the east face, read from the old road
	var bz := zn + 2.6
	_bn("plaster_white", Vector3(GX1 + 0.02, f0 + 0.6, bz - 0.5), Vector3(GX1 + 0.06, ry - 0.4, bz + 0.5))
	_label("祝\n陸\n上\n部\n県\n大\n会\n出\n場", Vector3(GX1 + 0.07, (f0 + 0.6 + ry - 0.4) * 0.5, bz), Vector3.RIGHT, 0.0062, Color(0.62, 0.08, 0.06), 96)

func _gallery() -> void:
	var u := under()
	var f0 := yt()
	var top := School.ofy(1) - 0.35
	_bn("concrete", Vector3(X1, u, zn), Vector3(GX1, f0, zs - 0.4), true)
	# columns carrying the 2F, a railing between them, open towards the tower landing
	var xr := GX1 - 0.12
	for row: Array in _rows():
		var t: Vector3 = row[row.size() - 1]
		if t.z > tz0 - 0.5 and t.z < tz1 + 0.5:
			continue
		_bn("concrete_old", Vector3(t.x - 0.18, f0, t.z - 0.18), Vector3(t.x + 0.18, top, t.z + 0.18), true)
	for seg: Array in [[zn + 0.3, tz0], [tz1, zs - 1.4]]:
		var a := Vector3(xr, f0, float(seg[0]))
		var b := Vector3(xr, f0, float(seg[1]))
		Kit.railing(B, a, b, 1.1, "school")
		Kit.add_box_collider(body, (a + b) * 0.5 + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, b.z - a.z))
	# the north end looks out over the road
	var a2 := Vector3(X1 + 0.1, f0, zn + 0.15)
	var b2 := Vector3(GX1 - 0.05, f0, zn + 0.15)
	Kit.railing(B, a2, b2, 1.1, "school")
	Kit.add_box_collider(body, (a2 + b2) * 0.5 + Vector3(0, 0.55, 0), Vector3(b2.x - a2.x, 1.1, 0.12))
	# 園芸部 planters along the rail
	var z := tz1 + 3.0
	var pot := Mats.solid_color(Color(0.55, 0.32, 0.2), 0.9)
	var leaf := Mats.solid_color(Color(0.3, 0.45, 0.22), 0.95)
	while z < zs - 6.0:
		B.add_box_mat("sw_pot", pot, Vector3(xr - 0.35, f0 + 0.15, z), Vector3(0.4, 0.3, 1.6))
		B.add_box_mat("sw_leaf", leaf, Vector3(xr - 0.35, f0 + 0.42, z), Vector3(0.36, 0.26 + rng.randf() * 0.2, 1.5))
		z += rng.randf_range(4.5, 8.0)
	# ceiling lamps under the 2F
	var tube := Mats.emissive(Color(0.95, 0.97, 1.0), 1.4)
	z = zn + 4.0
	while z < zs - 2.0:
		B.add_box_mat("sw_tube", tube, Vector3((X1 + GX1) * 0.5, top - 0.05, z), Vector3(0.12, 0.05, 1.2))
		z += 7.0

# ------------------------------------------------------------------ the 通用口 stair tower
func _flight_z(x0: float, x1: float, za: float, zb: float, y0: float, y1: float) -> void:
	var n := int(ceil(absf(y1 - y0) / 0.17))
	var dh := (y1 - y0) / n
	var dz := (zb - za) / n
	var nose := Mats.solid_color(Color(0.3, 0.32, 0.3), 0.8)
	for k in n:
		var top := y0 + dh * (k + 1)
		var a := za + dz * k
		var b := za + dz * (k + 1)
		_bn("concrete", Vector3(x0, top - dh - 0.1, minf(a, b)), Vector3(x1, top, maxf(a, b)))
		B.add_box_mat("sw_nosing", nose, Vector3((x0 + x1) * 0.5, top - 0.015, a + signf(dz) * 0.03), Vector3(x1 - x0, 0.035, 0.06))
	var run := absf(zb - za)
	var ang := atan2(y1 - y0, run)
	var bas := Basis(Vector3.RIGHT, -ang * signf(zb - za))
	var mid := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (za + zb) * 0.5)
	var L := sqrt(run * run + (y1 - y0) * (y1 - y0))
	B.add_box("concrete_old", mid - bas.y * 0.32, Vector3(x1 - x0, 0.16, L), bas)
	Kit.add_box_collider(body, mid - bas.y * 0.12, Vector3(x1 - x0, 0.24, L), bas)

func _tower() -> void:
	var yb := TownPlan.WALK_Y
	var ytop := yt()
	var dh := (ytop - yb) / N_FLIGHTS
	var zf0 := tz0 + LAND
	var zf1 := zf0 + RUN
	var tr := ytop + 3.2
	for k in N_FLIGHTS:
		var y0 := yb + dh * k
		var y1 := y0 + dh
		var lane: Array = LE if k % 2 == 0 else LW
		if k % 2 == 0:
			_flight_z(lane[0], lane[1], zf0, zf1, y0, y1)
			_bn("concrete", Vector3(LW[0], y1 - 0.2, zf1), Vector3(LE[1], y1, tz1 - 0.2), true)
		else:
			_flight_z(lane[0], lane[1], zf1, zf0, y0, y1)
			var x0: float = TX0 if k == N_FLIGHTS - 1 else LW[0]
			_bn("concrete", Vector3(x0, y1 - 0.2, tz0 + 0.2), Vector3(LE[1], y1, zf0), true)
	# spine between the lanes; storage under the first upper flight
	_bn("plaster_white", Vector3(LW[1], yb, zf0), Vector3(LE[0], tr - 0.4, zf1), true)
	_bn("metal_dark", Vector3(LW[0], yb, tz0 + 0.2), Vector3(LW[1], yb + 1.8, zf1), true)
	# ground slab and walls
	_bn("concrete", Vector3(TX0, yb - 0.3, tz0), Vector3(TX1, yb, tz1), true)
	_bo(Vector3(TX1 - 0.2, yb, tz0), Vector3(TX1, tr, tz1))
	_bo(Vector3(TX0, yb, tz1 - 0.2), Vector3(TX1, tr, tz1))
	_bo(Vector3(TX0, yb, tz0 + LAND), Vector3(TX0 + 0.2, tr, tz1 - 0.2))
	_bo(Vector3(TX0, yb, tz0), Vector3(TX0 + 0.2, ytop - 0.2, tz0 + LAND))
	# north wall with the 通用口 door in the east lane
	_bo(Vector3(TX0, yb, tz0), Vector3(LE[0], tr, tz0 + 0.2))
	_bo(Vector3(LE[0], yb + 2.4, tz0), Vector3(TX1 - 0.2, tr, tz0 + 0.2))
	_bn("concrete", Vector3(TX0 - 0.1, tr, tz0 - 0.1), Vector3(TX1 + 0.1, tr + 0.25, tz1 + 0.1))
	B.add_box("concrete_old", Vector3((LE[0] + LE[1]) * 0.5, yb + 2.6, tz0 - 0.5), Vector3(2.8, 0.12, 1.0))
	# tall stair windows
	for k in 3:
		var y := yb + dh * (2 * k + 2)
		Kit.sash_window(B, Vector3(TX1 + 0.02, y + 0.9, (zf0 + zf1) * 0.5), 1.6, 1.5, Vector3.RIGHT, "school", true)
		Kit.sash_window(B, Vector3((LE[0] + LE[1]) * 0.5, y - dh + 0.9, tz0 - 0.02), 1.4, 1.4, Vector3.FORWARD, "school", true)
	# signs at the door
	_bn("plaster_white", Vector3(LW[0] + 0.4, yb + 1.2, tz0 - 0.05), Vector3(LW[1] - 0.2, yb + 2.0, tz0 - 0.02))
	_label("朝霧高校 通用口", Vector3((LW[0] + LW[1]) * 0.5 + 0.1, yb + 1.78, tz0 - 0.055), Vector3.FORWARD, 0.0024, Color(0.15, 0.2, 0.35))
	_label("生徒・地域の方 通行可\n7:00 〜 19:00\n自転車は押して通ること", Vector3((LW[0] + LW[1]) * 0.5 + 0.1, yb + 1.45, tz0 - 0.055), Vector3.FORWARD, 0.0016, Color(0.2, 0.2, 0.2))

# ------------------------------------------------------------------ passage through the 旧館 ground floor
func _passage() -> void:
	var f0 := yt()
	var top := School.ofy(1) - 0.35
	var a := Terrain.scarp_z(School.PASS_X0) + 20.5
	var zs0 := a - School.OLD_D * 0.5
	var zs1 := a + School.OLD_D * 0.5
	var cx := (School.PASS_X0 + School.PASS_X1) * 0.5
	B.add_box_mat("sw_tube", Mats.emissive(Color(0.95, 0.97, 1.0), 1.4), Vector3(cx, top - 0.05, (zs0 + zs1) * 0.5), Vector3(0.12, 0.05, 1.2))
	_bn("concrete_old", Vector3(School.PASS_X0 + 0.05, f0 - 0.4, zs1 - 0.02), Vector3(School.PASS_X1 - 0.05, f0, zs1 + 0.6), true)
	_label("通用口", Vector3(cx, top + 0.35, zs0 - 0.06), Vector3.FORWARD, 0.004, Color(0.25, 0.24, 0.22))
	# a cork board on the passage wall
	_bn("wood_dark", Vector3(School.PASS_X1 - 0.12, f0 + 1.0, a - 1.6), Vector3(School.PASS_X1 - 0.05, f0 + 2.0, a + 1.6))
	_bn("plaster_white", Vector3(School.PASS_X1 - 0.14, f0 + 1.3, a - 1.3), Vector3(School.PASS_X1 - 0.12, f0 + 1.75, a - 0.6))
	_bn("plaster_white", Vector3(School.PASS_X1 - 0.14, f0 + 1.15, a + 0.1), Vector3(School.PASS_X1 - 0.12, f0 + 1.8, a + 0.9))

# ------------------------------------------------------------------ bits in the lot
func _things() -> void:
	var yb := TownPlan.WALK_Y
	for k in 5:
		Kit.bicycle(B, Vector3(-101.5 + k * 0.75, yb, tz0 + 2.0), rng.randf_range(-0.1, 0.1), ["steel_painted_green", "metal_dark", "aluminium"][k % 3])
	# a bench out of the rain
	_bn("wood_dark", Vector3(-99.0, yb + 0.42, tz1 + 1.0), Vector3(-96.0, yb + 0.47, tz1 + 1.4), true)
	for xx: float in [-98.8, -96.2]:
		_bn("metal_dark", Vector3(xx - 0.04, yb, tz1 + 1.05), Vector3(xx + 0.04, yb + 0.42, tz1 + 1.35))

func _lighting() -> void:
	var tube := Mats.emissive(Color(0.95, 0.97, 1.0), 1.4)
	for p: Vector3 in [Vector3(-99.0, 0, road_z(-99.0) + 1.0), Vector3(-99.0, 0, tz0 + 2.5), Vector3(-93.0, 0, tz1 + 3.0)]:
		B.add_box_mat("sw_tube", tube, Vector3(p.x, under() - 0.05, p.z), Vector3(1.2, 0.05, 0.12))
		_light(Vector3(p.x, under() - 0.6, p.z), 13.0, Color(0.95, 0.97, 1.0), 1.2)
	for k in 3:
		_light(Vector3((LE[0] + LW[1]) * 0.5, TownPlan.WALK_Y + (yt() - TownPlan.WALK_Y) * (k + 0.6) / 3.0, (tz0 + tz1) * 0.5), 5.0, Color(0.95, 0.97, 1.0), 0.6, false)
	_light(Vector3((X1 + GX1) * 0.5, School.ofy(1) - 0.9, (tz1 + zs) * 0.5), 9.0, Color(0.95, 0.97, 1.0), 0.5, false)

func _light(p: Vector3, rng_m: float, col: Color, energy: float, night_only := true) -> void:
	var ol := OmniLight3D.new()
	ol.position = p
	ol.omni_range = rng_m
	ol.light_color = col
	ol.light_energy = energy
	ol.set_meta("e", energy)
	add_child(ol)
	if night_only:
		_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = float(l.get_meta("e")) if dark else 0.0

func _markers() -> void:
	var defs := [
		["tsuyoguchi", Vector3((LE[0] + LE[1]) * 0.5, TownPlan.WALK_Y, tz0 - 1.5), PI],
		["gallery_north", Vector3((X1 + GX1) * 0.5, yt(), zn + 1.5), 0.0],
	]
	for df: Array in defs:
		var a := Anchor.new()
		a.anchor_name = df[0]
		a.position = df[1]
		a.rotation.y = df[2]
		a.name = "A_" + df[0]
		add_child(a)
	var ints := [
		["tsuyoguchi_sign", "통용구 안내판", Vector3((LW[0] + LW[1]) * 0.5, TownPlan.WALK_Y + 1.5, tz0 - 0.3)],
		["gallery_planters", "원예부 화분", Vector3(GX1 - 0.5, yt() + 0.6, (tz1 + zs) * 0.5)],
		["passage_board", "구관 통로 게시판", Vector3(School.PASS_X1 - 0.3, yt() + 1.5, Terrain.scarp_z(School.PASS_X0) + 20.5)],
	]
	for it_d: Array in ints:
		var it := Interactable.new()
		it.id = it_d[0]
		it.label = it_d[1]
		it.position = it_d[2]
		it.name = "I_" + it_d[0]
		add_child(it)
