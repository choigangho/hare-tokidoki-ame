class_name Teishaba
extends Node3D
## 県道 朝霧停車場線 — the prefectural "station line" that links the station-front road to 県道 41 (DESIGN_WALK §7.1:
## the one straight road, cutting the old grain on a diagonal). It leaves 駅前通り (extended east to the river levee)
## at a T junction and runs straight south-west to the old 県道, leaving wedge-shaped lots on both sides.
## Two-lane road, sidewalks, utility poles on the east side, lamps on the west, route signs at both ends.

const WY := TownPlan.WALK_Y
const RY := TownPlan.ROAD_Y
const BY := TownPlan.PAD_Y - 0.1
const HALF := 5.0               # carriageway half width
const SW := 2.5                 # sidewalk width
const P0 := Vector2(158.0, 8.0)     # T junction on 駅前通り (south kerb)
const P1 := Vector2(104.0, 128.0)   # into the mouth on the 県道 north side
const E0 := 122.0               # 駅前通り east extension x span (road z 0..8)
const E1 := 174.0
const MOUTH_N := [148.5, 165.0] # gap in the 駅前通り south sidewalk
const MOUTH_S := [94.5, 113.0]  # gap in the 県道 north sidewalk (Kendo.gd / Endo.gd keep it open)
const MIX := {"showa": 2.0, "mortar": 2.0, "shophouse": 2.5, "narrow3": 1.2, "mansion": 0.7, "machiya": 1.0, "bunka": 1.0, "prefab": 1.0, "vacant": 1.2}
const LINE := [P0, P1]
const EAST_EXT := [Vector2(E0, 4.0), Vector2(E1, 4.0)]

var B: Kit.Batch
var body: StaticBody3D
var lots: Array = []
var dirv := Vector2.ZERO

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	dirv = (P1 - P0).normalized()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "asphalt", "TeishabaBody")
	_east_ext()
	_diagonal()
	_signs()
	_poles()
	_lots()
	B.commit(self, "Teishaba")
	_lamps()
	_markers()
	print("teishaba built in %d ms, %.0f m diagonal, %d lots, %d types" % [Time.get_ticks_msec() - t0, P0.distance_to(P1), lots.size(), Parcels.mix_count(lots)])

# ------------------------------------------------------------------ helpers
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _white() -> Material:
	return Mats.solid_color(Color(0.9, 0.9, 0.86), 0.75)

## centre-line point where the diagonal crosses z
func at_z(z: float) -> Vector2:
	return P0 + dirv * ((z - P0.y) / dirv.y)

func _seg(z0: float, z1: float) -> Array:
	return [at_z(z0), at_z(z1)]

func _label(text: String, p: Vector3, yaw: float, size := 0.004, col := Color(1, 1, 1), fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = p
	l.rotation.y = yaw
	add_child(l)
	return l

# ------------------------------------------------------------------ 駅前通り east extension to the levee
func _east_ext() -> void:
	var asph := M.asphalt()
	var pave := M.paving()
	_slab(asph, "asphalt", E0, E1, 0.0, 8.0, RY)
	_slab(pave, "paving", E0, E1, -3.0, 0.0, WY)
	_slab(pave, "paving", E0, MOUTH_N[0], 8.0, 11.0, WY)
	_slab(pave, "paving", MOUTH_N[1], E1, 8.0, 11.0, WY)
	# junction mouth: asphalt down to where the diagonal's own strip takes over
	_slab(asph, "asphalt", MOUTH_N[0], MOUTH_N[1], 8.0, 14.5, RY)
	var w := _white()
	var x := E0 + 2.0
	while x < E1 - 4.0:
		if x + 3.0 < MOUTH_N[0] - 1.0 or x > MOUTH_N[1] + 1.0:
			B.add_box_mat("white", w, Vector3(x + 1.5, RY + 0.006, 4.0), Vector3(3.0, 0.01, 0.15))
		x += 6.0
	B.add_box_mat("white", w, Vector3((E0 + E1) * 0.5, RY + 0.006, 0.35), Vector3(E1 - E0 - 1.0, 0.01, 0.12))
	# zebra crossing across the junction mouth (on the line of the south sidewalk)
	var zx := MOUTH_N[0] + 1.0
	while zx < MOUTH_N[1] - 1.0:
		B.add_box_mat("white", w, Vector3(zx + 0.225, RY + 0.006, 9.5), Vector3(0.45, 0.01, 2.6))
		zx += 0.9
	# dead end at the levee: guard rail across the road, steps up the bank from the south sidewalk
	Kit.railing(B, Vector3(E1 - 0.3, WY, -3.0), Vector3(E1 - 0.3, WY, 8.0), 0.8, "pipe")
	var top := Terrain.hg(E1 + 7.0, 9.5)
	if top > WY + 0.6:
		Kit.stairs(B, body, Vector3(E1, WY, 9.5), Vector3(E1 + 7.0, top, 9.5), 2.4, "concrete")
	# 行き止まり sign
	var sp := Vector3(E1 - 1.0, WY, -2.0)
	B.add_cylinder("steel_painted_green", sp, sp + Vector3(0, 2.6, 0), 0.04, 0.04, 6, true)
	B.add_box_mat("sign_white", Mats.solid_color(Color(0.95, 0.95, 0.93), 0.6), sp + Vector3(-0.03, 2.3, 0), Vector3(0.02, 0.5, 0.9))
	_label("この先 行き止まり", sp + Vector3(-0.045, 2.3, 0), -PI * 0.5, 0.0018, Color(0.75, 0.1, 0.08))

# ------------------------------------------------------------------ the diagonal
func _diagonal() -> void:
	var asph := M.asphalt()
	var pave := M.paving()
	# asphalt from inside the north mouth to inside the south mouth; slightly below the mouth slabs
	var road := _seg(11.0, 126.0)
	Streets.strip(B, body, road, -HALF, HALF, RY - 0.004, "asphalt", asph)
	var walk := _seg(11.0, 121.0)
	Streets.strip(B, body, walk, -HALF - SW, -HALF, WY, "paving", pave)
	Streets.strip(B, body, walk, HALF, HALF + SW, WY, "paving", pave)
	# corner paving between the sidewalk ends and the 県道 frontage
	_slab(pave, "paving", 92.0, MOUTH_S[0], 121.0, 131.0, WY)
	_slab(pave, "paving", MOUTH_S[1], MOUTH_S[1] + 4.5, 121.0, 131.0, WY)
	# corners where the diagonal's sidewalks meet 駅前通り
	_slab(pave, "paving", MOUTH_N[0] - 4.0, MOUTH_N[0], 11.0, 13.6, WY)
	_slab(pave, "paving", MOUTH_N[1] - 1.2, MOUTH_N[1] + 3.0, 11.0, 13.6, WY)
	# kerb stones along the sidewalk edges
	var kerb := Mats.solid_color(Color(0.66, 0.65, 0.62), 0.7)
	var fx := Vector3(dirv.x, 0, dirv.y)
	var rr := Vector3(-dirv.y, 0, dirv.x)
	var bas := Basis(fx, Vector3.UP, rr)
	var a: Vector2 = walk[0]; var b: Vector2 = walk[1]
	var c := (a + b) * 0.5
	var L := a.distance_to(b)
	for sg: float in [-1.0, 1.0]:
		var p := Vector3(c.x, (RY - 0.1 + WY) * 0.5 + 0.005, c.y) + rr * sg * HALF
		B.add_box_mat("kerb", kerb, p, Vector3(L, WY - RY + 0.1, 0.18), bas)
	# markings: dashed centre, edge lines, stop lines at both junctions
	var w := _white()
	var ra: Vector2 = road[0]; var rb: Vector2 = road[1]
	var RL := ra.distance_to(rb)
	var s := 4.0
	while s < RL - 4.0:
		var q := ra + dirv * (s + 1.5)
		B.add_box_mat("white", w, Vector3(q.x, RY + 0.003, q.y), Vector3(3.0, 0.01, 0.15), bas)
		s += 6.0
	var rc := (ra + rb) * 0.5
	for o: float in [-HALF + 0.3, HALF - 0.3]:
		B.add_box_mat("white", w, Vector3(rc.x, RY + 0.003, rc.y) + rr * o, Vector3(RL - 2.0, 0.01, 0.12), bas)
	# stop lines (traffic keeps left: southbound uses the -rr half, northbound the +rr half)
	var qs := at_z(119.0)
	B.add_box_mat("white", w, Vector3(qs.x, RY + 0.004, qs.y) + rr * (-HALF * 0.5), Vector3(0.45, 0.01, HALF - 0.3), bas)
	var qn := at_z(18.0)
	B.add_box_mat("white", w, Vector3(qn.x, RY + 0.004, qn.y) + rr * (HALF * 0.5), Vector3(0.45, 0.01, HALF - 0.3), bas)
	# 止まれ painted before the south stop line
	var qt := at_z(113.0) + Vector2(-dirv.y, dirv.x) * (-HALF * 0.5)
	var lt := Label3D.new()
	lt.text = "止まれ"
	lt.font = Kit._sign_font()
	lt.font_size = 96
	lt.pixel_size = 0.012
	lt.modulate = Color(0.92, 0.92, 0.88)
	lt.outline_size = 0
	lt.double_sided = false
	# lying flat, readable by drivers heading south-west
	lt.transform = Transform3D(Basis(Vector3.UP, atan2(-dirv.x, -dirv.y)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(qt.x, RY + 0.012, qt.y))
	add_child(lt)

# ------------------------------------------------------------------ route signs
func _signs() -> void:
	var blue := Mats.solid_color(Color(0.1, 0.27, 0.62), 0.5)
	var red := Mats.solid_color(Color(0.8, 0.1, 0.08), 0.5)
	var rr := Vector2(-dirv.y, dirv.x)
	var face := atan2(-dirv.x, -dirv.y)       # sign faces travellers heading south-west (+dirv)
	# 県道 route marker (blue hexagon) + route name plate, on the left of southbound traffic (-rr side)
	for zz: float in [30.0, 104.0]:
		var q := at_z(zz) + rr * (-HALF - SW + 0.5)
		var p := Vector3(q.x, WY, q.y)
		B.add_cylinder("steel_painted_green", p, p + Vector3(0, 3.2, 0), 0.04, 0.04, 6, true)
		var fwd := Vector3(-dirv.x, 0, -dirv.y)
		var hb := Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, PI * 0.5)
		B.add_cylinder_mat("route_hex", blue, p + Vector3(0, 2.75, 0) + fwd * 0.03, p + Vector3(0, 2.75, 0) + fwd * 0.06, 0.38, 0.38, 6, true)
		_label("県道\n288", p + Vector3(0, 2.75, 0) + fwd * 0.065, face, 0.0034)
		B.add_box_mat("route_plate", blue, p + Vector3(0, 2.15, 0) + fwd * 0.05, Vector3(0.8, 0.26, 0.03), Basis(Vector3.UP, face))
		_label("朝霧停車場線", p + Vector3(0, 2.15, 0) + fwd * 0.068, face, 0.0019)
	# 止まれ triangles on the left of each approach
	var stops := [[at_z(116.0) + rr * (-HALF - SW + 0.4), face], [at_z(21.0) + rr * (HALF + SW - 0.4), face + PI]]
	for st: Array in stops:
		var q: Vector2 = st[0]
		var yaw: float = st[1]
		var p := Vector3(q.x, WY, q.y)
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		B.add_cylinder("steel_painted_green", p, p + Vector3(0, 2.5, 0), 0.04, 0.04, 6, true)
		var cb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
		B.add_cylinder_mat("stop_tri", red, p + Vector3(0, 2.2, 0) + fwd * 0.03, p + Vector3(0, 2.2, 0) + fwd * 0.06, 0.42, 0.42, 3, true)
		_label("止まれ", p + Vector3(0, 2.25, 0) + fwd * 0.065, yaw, 0.0022)

# ------------------------------------------------------------------ poles + wires on the +rr (north-west) sidewalk
func _poles() -> void:
	var rr := Vector2(-dirv.y, dirv.x)
	var yaw := atan2(rr.x, rr.y)
	var prev: Array[Vector3] = []
	var z := 22.0
	var k := 0
	while z <= 112.0:
		var q := at_z(z) + rr * (HALF + SW - 0.4)
		var p := Vector3(q.x, WY, q.y)
		Kit.utility_pole(B, p, 9.5, k % 3 == 1, yaw, body)
		var an := Kit.pole_wire_anchors(p, 9.5, yaw)
		if not prev.is_empty():
			for i in an.size():
				Kit.wire_to_batch(B, prev[i], an[i], 0.55 if i < 5 else 0.8, 0.014 if i < 5 else 0.02, 12)
		prev = an
		z += 24.0
		k += 1

func _lamps() -> void:
	var rr := Vector2(-dirv.y, dirv.x)
	var z := 30.0
	while z <= 116.0:
		var q := at_z(z) + rr * (-HALF - SW + 0.5)
		Kit.street_lamp(self, Vector3(q.x, WY, q.y), 5.6, Vector3(rr.x, 0, rr.y))
		z += 28.0
	var x := E0 + 14.0
	while x < E1 - 2.0:
		Kit.street_lamp(self, Vector3(x, WY, -0.5), 5.6, Vector3(0, 0, 1))
		x += 22.0

# ------------------------------------------------------------------ wedge lots on both sides
func _lots() -> void:
	var allow := func(q: Vector2) -> bool:
		if Terrain.river_d(q.x, q.y) < 26.0: return false
		if TownPlan.dist_polyline(LINE, q.x, q.y) < HALF + SW + 0.3: return false
		if TownPlan.dist_polyline(EAST_EXT, q.x, q.y) < 9.8: return false
		for p: Array in TownPlan.PADS:
			if q.x > p[0] - 2.0 and q.x < p[1] + 2.0 and q.y > p[2] - 2.0 and q.y < p[3] + 2.0: return false
		return true
	var front := HALF + SW + 0.6
	var pts := [at_z(11.0), at_z(121.0)]
	for side: float in [1.0, -1.0]:
		lots.append_array(Parcels.line(B, body, self, pts, side, front, 880 + int(side), MIX, [], allow, 1.2, Parcels.shared))
	for side: float in [1.0, -1.0]:
		lots.append_array(Parcels.line(B, body, self, EAST_EXT, side, 4.0 + 3.0 + 0.6, 890 + int(side), MIX, [], allow, 1.2, Parcels.shared))

# ------------------------------------------------------------------ anchors, interactables
func _markers() -> void:
	var a := Anchor.new()
	a.anchor_name = "teishaba_junction"
	a.position = Vector3(P0.x, RY, P0.y + 6.0)
	a.name = "A_teishaba_junction"
	add_child(a)
	var rr := Vector2(-dirv.y, dirv.x)
	var q := at_z(104.0) + rr * (-HALF - SW + 0.5)
	var it := Interactable.new()
	it.id = "teishaba_sign"
	it.label = "県道 표지"
	it.position = Vector3(q.x, WY + 2.2, q.y)
	it.era = "both"
	it.name = "I_teishaba_sign"
	add_child(it)
	var it2 := Interactable.new()
	it2.id = "levee_steps"
	it2.label = "둑 계단"
	it2.position = Vector3(E1 + 1.0, WY + 0.8, 9.5)
	it2.era = "both"
	it2.name = "I_levee_steps"
	add_child(it2)
