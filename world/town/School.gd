class_name School
extends Node3D
## 朝霧高校 on the river terrace (DESIGN_WALK §7.4, §8 step 6), first part:
##   正門 at the top of 学校坂 → forecourt → 昇降口 in the east leg of the U-shaped 特別教室棟.
##   特別教室棟 (x -88..-30, z 312..352, 3 storeys): closed north bar and west leg; the east leg is walkable —
##   昇降口, corridor along the courtyard, a switchback stair, and on the 3rd floor the 地学室 (photo club)
##   with its 準備室 turned darkroom. The U holds the sunken courtyard that floods after rain.
##   旧館: the older curved block along the scarp edge, joined to the bar by two 渡り廊下 — its floors are 3.4 m,
##   the newer wing's 3.6 m, so the bridges never meet both sides level.
## The 旧館 wing over 旧街道 on pilotis is SchoolWing.gd. Next parts: 新館 + 坂の廊下, gym / pool / playground / ball field.

const Y0 := 10.55           # campus ground (matches the 学校坂 top landing)
const FL := 0.15            # ground-floor slab above the yard
const FH := 3.6             # storey height, 特別教室棟
const OFH := 3.4            # storey height, 旧館
const RY := Y0 + FL + 3.0 * FH          # 特別教室棟 roof deck
const ORY := Y0 + FL + 3.0 * OFH        # 旧館 roof deck
# 特別教室棟 footprint
const BX0 := -88.0
const BX1 := -30.0
const BZ0 := 312.0
const BZ1 := 322.0
const LZ1 := 352.0
const WLX1 := -78.0         # west leg inner face
const ELX0 := -40.0         # east leg inner (courtyard) face
const PART := -37.4         # corridor | rooms partition in the east leg
const STX := -37.0          # stair flights start / end here
const LDX := -34.0          # stair landing edge
const ST_Z := [322.15, 324.4, 324.6, 326.85]
const Z_STAIR := 327.0      # stairwell | rooms
const Z_ROOM_A := 333.0     # 昇降口 / 暗室 | 地学室
const Z_ROOM_B := 346.0     # 地学室 | 標本室
const CY := Y0 - 0.45       # courtyard lawn
const OLD_X := [-112.0, -22.0]
const OLD_D := 9.0
const PASS_X0 := -94.0       # 通用口 passage through the 旧館 ground floor (SchoolWing)
const PASS_X1 := -91.0

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var _wall: Material
var _old: Material

static func fy(i: int) -> float:
	return Y0 + FL + FH * i

static func ofy(i: int) -> float:
	return Y0 + FL + OFH * i

## north edge of the flattened campus: just behind the scarp crest
static func _zn(x: float) -> float:
	return Terrain.scarp_z(x) + 15.0

## campus pad + sunken courtyard (Terrain.h calls this before 学校坂 carves its cutting)
static func pad(x: float, z: float, y: float) -> float:
	if x < -122.0 or x > -8.0 or z < 270.0 or z > 378.0:
		return y
	if x > -79.0 and x < -39.0 and z > 321.0 and z < 356.5:
		return Y0 - 0.6
	var ex := -20.0 if z < 346.0 else -14.0      # keep clear of the 学校坂 cutting's banks
	var dn := minf(minf(z - _zn(x), 372.0 - z), minf(x + 116.0, ex - x))
	var k := clampf((dn + 4.0) / 4.0, 0.0, 1.0)
	return lerpf(y, Y0, k * k * (3.0 - 2.0 * k))

static func near(x: float, z: float, pad_m := 2.0) -> bool:
	return x > -116.0 - pad_m and x < -14.0 + pad_m and z > _zn(x) - pad_m and z < 372.0 + pad_m

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 7404
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "SchoolBody")
	_wall = Mats.mat("plaster_white")
	_old = Mats.mat("plaster_cream")
	_closed_blocks()
	_east_leg()
	_stairs()
	_genkan()
	_chigaku()
	_darkroom()
	_old_block()
	_bridges()
	_courtyard()
	_forecourt()
	_lighting()
	B.commit(self, "School")
	_markers()
	print("school built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _bx(key: String, m: Material, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box_mat(key, m, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _bn(mat_name: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box(mat_name, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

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

## ribbon of backed (dummy) windows on a solid face from a to b (y = ground), one per bay per storey
func _deco_windows(a: Vector3, b: Vector3, out: Vector3, floors: Array, bay := 3.6, w := 2.5, h := 1.75, sill := 0.9, ledge := false) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var d := (b - a) / L
	var n := maxi(1, int(L / bay))
	var m := (L - n * bay) * 0.5
	for fyv: float in floors:
		for k in n:
			var p := a + d * (m + bay * (k + 0.5)) + out * 0.02
			Kit.sash_window(B, Vector3(p.x, fyv + sill, p.z), w, h, out, "school", true)
		if ledge:
			# 庇: a thin concrete sun shelf above each storey's windows
			var c := (a + b) * 0.5 + out * 0.35
			B.add_box("concrete_old", Vector3(c.x, fyv + sill + h + 0.32, c.z), Vector3(L, 0.12, 0.7), Kit.facing_basis(out))

# ------------------------------------------------------------------ 特別教室棟: closed bar + west leg
func _closed_blocks() -> void:
	var floors := [fy(0), fy(1), fy(2)]
	# north bar and west leg are solid masses with dummy windows (their rooms are locked)
	_bx("sch_wall", _wall, Vector3(BX0, Y0 - 1.0, BZ0), Vector3(BX1, RY, BZ1), true)
	_bx("sch_wall", _wall, Vector3(BX0, Y0 - 1.0, BZ1), Vector3(WLX1, RY, LZ1), true)
	_deco_windows(Vector3(BX1, 0, BZ0), Vector3(BX0, 0, BZ0), Vector3.FORWARD, floors)          # north face (town side)
	_deco_windows(Vector3(WLX1, 0, BZ1), Vector3(ELX0, 0, BZ1), Vector3.BACK, floors, 3.0, 2.2, 1.75, 0.9, true)   # courtyard
	_deco_windows(Vector3(BX0, 0, LZ1), Vector3(BX0, 0, BZ0), Vector3.LEFT, floors)              # west face
	_deco_windows(Vector3(WLX1, 0, LZ1), Vector3(WLX1, 0, BZ1), Vector3.RIGHT, floors, 3.0, 2.2, 1.75, 0.9, true)
	_deco_windows(Vector3(BX0, 0, LZ1), Vector3(WLX1, 0, LZ1), Vector3.BACK, floors, 3.3, 2.0)
	_deco_windows(Vector3(BX1, 0, BZ0), Vector3(BX1, 0, BZ1), Vector3.RIGHT, [fy(0), fy(1)], 3.3, 2.2)
	Kit.flat_parapet_roof(B, BX0, BZ0, BX1, BZ1, RY, 0.9, "plaster_white")
	Kit.flat_parapet_roof(B, BX0, BZ1, WLX1, LZ1, RY, 0.9, "plaster_white")
	# school clock high on the bar's east end, read from the gate
	var cc := Vector3(BX1 + 0.08, fy(2) + 1.9, (BZ0 + BZ1) * 0.5)
	B.add_cylinder_mat("sch_clock_rim", Mats.solid_color(Color(0.15, 0.17, 0.2), 0.5), cc - Vector3(0.05, 0, 0), cc + Vector3(0.12, 0, 0), 0.95, 0.95, 28, true)
	B.add_cylinder_mat("sch_clock_face", Mats.solid_color(Color(0.95, 0.95, 0.92), 0.6), cc + Vector3(0.12, 0, 0), cc + Vector3(0.14, 0, 0), 0.84, 0.84, 28, true)
	var hand := Mats.solid_color(Color(0.08, 0.08, 0.08), 0.5)
	var hb := Basis(Vector3.RIGHT, deg_to_rad(-60.0))
	B.add_box_mat("sch_clock_hand", hand, cc + Vector3(0.16, 0, 0) + hb * Vector3(0, 0.28, 0), Vector3(0.02, 0.56, 0.07), hb)
	var mb := Basis(Vector3.RIGHT, deg_to_rad(-200.0))
	B.add_box_mat("sch_clock_hand", hand, cc + Vector3(0.17, 0, 0) + mb * Vector3(0, 0.36, 0), Vector3(0.02, 0.74, 0.05), mb)
	for k in 12:
		var tb := Basis(Vector3.RIGHT, k * TAU / 12.0)
		B.add_box_mat("sch_clock_hand", hand, cc + Vector3(0.15, 0, 0) + tb * Vector3(0, 0.74, 0), Vector3(0.02, 0.12 if k % 3 == 0 else 0.06, 0.04), tb)

# ------------------------------------------------------------------ 特別教室棟: walkable east leg
func _east_leg() -> void:
	var base := Y0 - 0.6
	var H := RY - base
	var rel := func(i: int) -> float: return fy(i) - base
	# east wall (x -30, faces the forecourt): 昇降口 doors, stair windows, real 地学室 windows on 3F
	var ops := []
	for i in 3:
		ops.append({"x0": 1.2, "x1": 3.8, "y0": rel.call(i) + 1.0, "y1": rel.call(i) + 2.8})
	ops.append({"x0": 5.6, "x1": 10.4, "y0": rel.call(0), "y1": rel.call(0) + 2.4})
	for k in range(2, 6):
		ops.append({"x0": 5.6 + 3.0 * k, "x1": 8.0 + 3.0 * k, "y0": rel.call(2) + 0.9, "y1": rel.call(2) + 2.7})
	Kit.wall_with_openings(B, body, Vector3(BX1, base, BZ1), Vector3(BX1, base, LZ1), H, 0.2, "plaster_white", ops)
	for i in 3:
		Kit.sash_window(B, Vector3(BX1, fy(i) + 1.0, BZ1 + 2.5), 2.6, 1.8, Vector3.RIGHT, "school", false)
		for k in 8:
			var z0 := BZ1 + 5.6 + 3.0 * k
			if i == 0 and k < 2: continue
			var real := i == 2 and k >= 2 and k < 6
			Kit.sash_window(B, Vector3(BX1, fy(i) + 0.9, z0 + 1.2), 2.4, 1.8, Vector3.RIGHT, "school", not real)
	# courtyard wall (x -40): corridor windows on every floor, a door down to the courtyard on 1F
	ops = []
	for i in 3:
		for k in 10:
			if i == 0 and k == 4: continue
			ops.append({"x0": 0.8 + 3.0 * k, "x1": 3.2 + 3.0 * k, "y0": rel.call(i) + 0.9, "y1": rel.call(i) + 2.7})
	ops.append({"x0": 12.8, "x1": 14.4, "y0": rel.call(0), "y1": rel.call(0) + 2.1})
	Kit.wall_with_openings(B, body, Vector3(ELX0, base, LZ1), Vector3(ELX0, base, BZ1), H, 0.2, "plaster_white", ops)
	for i in 3:
		for k in 10:
			if i == 0 and k == 4: continue
			Kit.sash_window(B, Vector3(ELX0, fy(i) + 0.9, LZ1 - 2.0 - 3.0 * k), 2.4, 1.8, Vector3.LEFT, "school", false)
		# 庇 over the courtyard side
		B.add_box("concrete_old", Vector3(ELX0 - 0.35, fy(i) + 3.0, (BZ1 + LZ1) * 0.5), Vector3(0.7, 0.12, LZ1 - BZ1))
	# steps from the corridor door down into the sunken courtyard
	for st in 2:
		_bn("concrete", Vector3(ELX0 - 0.1 - 0.35 * (st + 1), CY - 0.1, LZ1 - 14.6), Vector3(ELX0 - 0.1 - 0.35 * st, fy(0) - 0.2 * (st + 1), LZ1 - 12.6), true)
	# south end wall: corridor window + a backed room window
	ops = []
	ops.append({"x0": 7.5, "x1": 10.0, "y0": rel.call(0), "y1": rel.call(0) + 2.4})   # 坂の廊下 to the 新館 (Shinkan.gd)
	for i in [1, 2]:
		ops.append({"x0": 7.8, "x1": 9.6, "y0": rel.call(i) + 0.9, "y1": rel.call(i) + 2.7})
	Kit.wall_with_openings(B, body, Vector3(BX1, base, LZ1), Vector3(ELX0, base, LZ1), H, 0.2, "plaster_white", ops)
	for i in [1, 2]:
		Kit.sash_window(B, Vector3(-38.7, fy(i) + 0.9, LZ1), 1.8, 1.8, Vector3.BACK, "school", false)
	for i in 3:
		Kit.sash_window(B, Vector3(-33.5, fy(i) + 0.9, LZ1), 3.0, 1.8, Vector3.BACK, "school", true)
	# floor slabs: 1F whole, upper floors leave the stair void open
	var lino := "linoleum_grey"
	_bn(lino, Vector3(ELX0 + 0.1, base, BZ1), Vector3(BX1 - 0.1, fy(0), LZ1 - 0.1), true)
	for i in [1, 2]:
		_bn(lino, Vector3(ELX0 + 0.1, fy(i) - 0.3, BZ1), Vector3(STX, fy(i), Z_STAIR), true)
		_bn(lino, Vector3(ELX0 + 0.1, fy(i) - 0.3, Z_STAIR), Vector3(BX1 - 0.1, fy(i), LZ1 - 0.1), true)
	_bn("plaster_white", Vector3(ELX0 + 0.1, RY - 0.3, BZ1), Vector3(BX1 - 0.1, RY, LZ1 - 0.1), true)
	Kit.flat_parapet_roof(B, ELX0 - 0.1, BZ1, BX1 + 0.1, LZ1 + 0.1, RY, 0.9, "plaster_white")
	# partitions: corridor | rooms (doors per floor), stairwell | rooms, room | room
	var pops := []
	pops.append({"x0": 0.0, "x1": Z_ROOM_A - Z_STAIR, "y0": rel.call(0), "y1": rel.call(0) + 3.0})   # 昇降口 opens onto the corridor
	pops.append({"x0": 2.6, "x1": 3.6, "y0": rel.call(2), "y1": rel.call(2) + 2.05})                 # 暗室
	pops.append({"x0": 6.6, "x1": 7.8, "y0": rel.call(2), "y1": rel.call(2) + 2.05})                 # 地学室 front
	pops.append({"x0": 16.6, "x1": 17.8, "y0": rel.call(2), "y1": rel.call(2) + 2.05})               # 地学室 back
	Kit.wall_with_openings(B, body, Vector3(PART, base, Z_STAIR), Vector3(PART, base, LZ1 - 0.1), H, 0.14, "plaster_white", pops)
	for zz: float in [Z_STAIR, Z_ROOM_A, Z_ROOM_B]:
		_bn("plaster_white", Vector3(PART, base, zz - 0.07), Vector3(BX1 - 0.1, RY - 0.3, zz + 0.07), true)
	# corridor-side doors: steel-framed sliding doors, closed on the floors nobody visits
	for i in 3:
		for zc: float in [Z_ROOM_A + 1.2, Z_ROOM_B - 2.2, Z_ROOM_B + 1.6, LZ1 - 1.4]:
			if i == 2 and zc < Z_ROOM_B: continue
			Kit.sliding_door(B, Vector3(PART - 0.08, fy(i), zc), 1.1, 2.0, Vector3.LEFT, "school")
		# room plates over the doors
	var plates := [[fy(2), 330.1, "地学準備室"], [fy(2), 334.2, "地学室"], [fy(1), 334.2, "音楽室"], [fy(1), 347.6, "図書室"], [fy(0), 334.2, "家庭科室"], [fy(0), 347.6, "美術室"], [fy(2), 347.6, "標本室"]]
	for p: Array in plates:
		var c := Vector3(PART - 0.42, float(p[0]) + 2.45, float(p[1]))
		B.add_box_mat("sch_plate", Mats.solid_color(Color(0.95, 0.95, 0.92), 0.6), c, Vector3(0.6, 0.18, 0.03))
		for fz: float in [-1.0, 1.0]:
			_label(str(p[2]), c + Vector3(0, 0, fz * 0.02), Vector3(0, 0, fz), 0.0016, Color(0.1, 0.1, 0.1))
	# corridor details: fire hydrant box, notice board, skirting
	for i in 3:
		B.add_box_mat("sch_hydrant", Mats.solid_color(Color(0.75, 0.12, 0.1), 0.5), Vector3(PART - 0.12, fy(i) + 1.0, 340.6), Vector3(0.12, 0.8, 0.6))
		B.add_box("wood_light", Vector3(ELX0 + 0.12, fy(i) + 1.6, 333.5), Vector3(0.04, 0.9, 1.8))
		B.add_box("metal_dark", Vector3(ELX0 + 0.1 + 0.03, fy(i) + 0.05, (BZ1 + LZ1) * 0.5), Vector3(0.03, 0.1, LZ1 - BZ1))
	_label("写真部 部員募集\n現像・プリント\n誰でも歓迎", Vector3(ELX0 + 0.15, fy(2) + 1.65, 333.5), Vector3.RIGHT, 0.0022, Color(0.15, 0.15, 0.2))

# ------------------------------------------------------------------ switchback stair (1F → 3F)
func _flight(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var n := int(ceil(absf(y1 - y0) / 0.17))
	var dh := (y1 - y0) / n
	var dx := (x1 - x0) / n
	for k in n:
		var top := y0 + dh * (k + 1)
		var xa := x0 + dx * k
		var xb := x0 + dx * (k + 1)
		_bn("concrete", Vector3(minf(xa, xb), top - absf(dh) - 0.1, z0), Vector3(maxf(xa, xb), top, z1))
		B.add_box_mat("sch_nosing", Mats.solid_color(Color(0.3, 0.32, 0.3), 0.8), Vector3(xa + signf(dx) * 0.03, top - 0.015, (z0 + z1) * 0.5), Vector3(0.06, 0.035, z1 - z0))
	# sloped soffit + walking ramp
	var run := absf(x1 - x0)
	var ang := atan2(y1 - y0, run)
	var dirx := signf(x1 - x0)
	var bas := Basis(Vector3(0, 0, 1), ang * dirx)
	var mid := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var L := sqrt(run * run + (y1 - y0) * (y1 - y0))
	B.add_box("concrete_old", mid - bas.y * 0.32, Vector3(L, 0.16, z1 - z0), bas)
	Kit.add_box_collider(body, mid - bas.y * 0.12, Vector3(L, 0.24, z1 - z0), bas)

func _stairs() -> void:
	for i in 2:
		var ym := fy(i) + FH * 0.5
		_flight(STX, LDX, ST_Z[0], ST_Z[1], fy(i), ym)
		_flight(LDX, STX, ST_Z[2], ST_Z[3], ym, fy(i + 1))
		_bn("concrete", Vector3(LDX, ym - 0.2, BZ1 + 0.1), Vector3(BX1 - 0.1, ym, Z_STAIR - 0.07), true)
		Kit.railing(B, Vector3(LDX, ym, ST_Z[1] + 0.1), Vector3(STX, fy(i + 1), ST_Z[1] + 0.1), 0.9, "pipe")
	# spine wall between the flights and a rail on the top floor over the void
	_bn("plaster_white", Vector3(STX, Y0, ST_Z[1]), Vector3(LDX, RY - 0.3, ST_Z[2]), true)
	Kit.railing(B, Vector3(STX, fy(2), BZ1 + 0.2), Vector3(STX, fy(2), ST_Z[1]), 1.1, "school")
	Kit.add_box_collider(body, Vector3(STX, fy(2) + 0.55, (BZ1 + ST_Z[1]) * 0.5), Vector3(0.1, 1.1, ST_Z[1] - BZ1))
	for i in 3:
		_label("%dF" % (i + 1), Vector3(ELX0 + 0.12, fy(i) + 2.3, 324.0), Vector3.RIGHT, 0.006, Color(0.2, 0.3, 0.55))

# ------------------------------------------------------------------ 昇降口
func _genkan() -> void:
	var y := fy(0)
	# glass doors slid open, steel frames
	var fr := "steel_painted_green"
	for zz: float in [327.6, 329.2, 330.8, 332.4]:
		_bn(fr, Vector3(BX1 - 0.12, y, zz - 0.04), Vector3(BX1 + 0.04, y + 2.4, zz + 0.04), true)
	_bn(fr, Vector3(BX1 - 0.12, y + 2.36, 327.6), Vector3(BX1 + 0.04, y + 2.44, 332.4))
	# canopy and a low step
	_bn("concrete_old", Vector3(BX1, y + 2.9, 326.4), Vector3(BX1 + 3.2, y + 3.12, 333.6))
	_bn("concrete", Vector3(BX1 + 0.1, Y0 - 0.3, 327.2), Vector3(BX1 + 1.4, y - 0.02, 332.8), true)
	_label("昇降口", Vector3(BX1 + 3.21, y + 3.01, 330.0), Vector3.RIGHT, 0.0035, Color(0.2, 0.2, 0.22))
	# shoe lockers: one double-sided row and one against the south wall
	var wood := Mats.solid_color(Color(0.55, 0.42, 0.28), 0.75)
	var slot := Mats.solid_color(Color(0.18, 0.14, 0.1), 0.9)
	for row: Array in [[330.2, 0.72, true], [Z_ROOM_A - 0.42, 0.42, false]]:
		var zc: float = row[0]
		var dz: float = row[1]
		_bx("sch_geta", wood, Vector3(-36.4, y, zc - dz * 0.5), Vector3(-31.4, y + 1.75, zc + dz * 0.5), true)
		for side: float in ([-1.0, 1.0] if row[2] else [-1.0]):
			for c in 8:
				for r in 5:
					var p := Vector3(-36.1 + c * 0.6 + 0.27, y + 0.18 + r * 0.32, zc + side * (dz * 0.5 + 0.005))
					B.add_box_mat("sch_geta_slot", slot, p, Vector3(0.5, 0.24, 0.01))
	# a cleaning-duty mat and an umbrella stand by the doors
	B.add_box_mat("sch_mat", Mats.solid_color(Color(0.2, 0.32, 0.22), 0.95), Vector3(-31.2, y + 0.01, 329.6), Vector3(1.4, 0.02, 3.4))
	B.add_box("metal_dark", Vector3(-30.6, y + 0.3, 332.6), Vector3(0.4, 0.6, 0.5))

# ------------------------------------------------------------------ 地学室 (photo club)
func _chigaku() -> void:
	var y := fy(2)
	var z0 := Z_ROOM_A + 0.07
	var z1 := Z_ROOM_B - 0.07
	var x0 := PART + 0.07
	var x1 := BX1 - 0.1
	_bn("school_floor_wood", Vector3(x0, y - 0.01, z0), Vector3(x1, y + 0.005, z1))
	# blackboard on the front wall, teacher's platform and desk
	_bn("blackboard", Vector3(-36.3, y + 0.85, z0), Vector3(-31.2, y + 2.05, z0 + 0.05))
	_bn("wood_dark", Vector3(-36.4, y + 0.8, z0), Vector3(-31.1, y + 0.85, z0 + 0.12))
	_label("明日 現像当番: 関根\n定着液 交換済", Vector3(-35.6, y + 1.75, z0 + 0.06), Vector3.BACK, 0.0026, Color(0.92, 0.92, 0.86))
	_bn("wood_light", Vector3(-36.8, y, z0), Vector3(-30.6, y + 0.18, z0 + 1.3), true)
	_bn("wood_dark", Vector3(-34.9, y + 0.18, z0 + 0.4), Vector3(-33.7, y + 1.0, z0 + 1.0), true)
	# globe on the teacher's desk
	var gc := Vector3(-34.3, y + 1.3, z0 + 0.7)
	B.add_cylinder("metal_dark", Vector3(gc.x, y + 1.0, gc.z), gc, 0.08, 0.02, 8, true)
	var gl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.material = Mats.solid_color(Color(0.25, 0.45, 0.6), 0.5)
	gl.mesh = sm
	gl.position = gc + Vector3(0, 0.12, 0)
	gl.rotation = Vector3(0, 0.6, deg_to_rad(23.4))
	add_child(gl)
	# six black-topped lab benches with a sink each, four stools apiece
	var top := Mats.solid_color(Color(0.06, 0.06, 0.07), 0.25, 0.0)
	var leg := Mats.solid_color(Color(0.6, 0.6, 0.58), 0.8)
	var stool := Mats.solid_color(Color(0.45, 0.33, 0.2), 0.7)
	for cx: float in [-35.5, -32.5]:
		for cz: float in [337.0, 340.3, 343.6]:
			_bx("sch_bench", leg, Vector3(cx - 0.75, y, cz - 0.55), Vector3(cx + 0.75, y + 0.78, cz + 0.55), true)
			_bx("sch_bench_top", top, Vector3(cx - 0.8, y + 0.78, cz - 0.6), Vector3(cx + 0.8, y + 0.84, cz + 0.6))
			B.add_box("aluminium", Vector3(cx + 0.55, y + 0.83, cz), Vector3(0.36, 0.03, 0.3))
			B.add_cylinder("aluminium", Vector3(cx + 0.72, y + 0.84, cz), Vector3(cx + 0.72, y + 1.12, cz), 0.015, 0.015, 6, false)
			for s: Vector2 in [Vector2(-0.45, -0.85), Vector2(0.45, -0.85), Vector2(-0.45, 0.85), Vector2(0.45, 0.85)]:
				var sp := Vector3(cx + s.x + rng.randf_range(-0.06, 0.06), y, cz + s.y)
				B.add_cylinder_mat("sch_stool", stool, sp + Vector3(0, 0.5, 0), sp + Vector3(0, 0.55, 0), 0.16, 0.16, 10, true)
				B.add_cylinder_mat("sch_bench", leg, sp, sp + Vector3(0, 0.5, 0), 0.03, 0.03, 5, false)
	# specimen cabinets along the back wall: rocks and fossils behind glass
	var cab := Mats.solid_color(Color(0.5, 0.4, 0.28), 0.7)
	_bx("sch_cab", cab, Vector3(x0 + 0.3, y, z1 - 0.5), Vector3(x1 - 0.3, y + 1.9, z1), true)
	for r in 4:
		var sy := y + 0.25 + r * 0.42
		B.add_box_mat("sch_cab", cab, Vector3((x0 + x1) * 0.5, sy, z1 - 0.27), Vector3(x1 - x0 - 0.7, 0.03, 0.42))
		for k in 14:
			var rc := Color.from_hsv(rng.randf_range(0.05, 0.12), rng.randf_range(0.05, 0.35), rng.randf_range(0.35, 0.8))
			var s := rng.randf_range(0.05, 0.11)
			B.add_box_mat("sch_rock_%d" % (k % 4), Mats.solid_color(rc, 0.9), Vector3(x0 + 0.55 + k * 0.48, sy + 0.015 + s * 0.5, z1 - 0.28 + rng.randf_range(-0.08, 0.08)), Vector3(s * 1.4, s, s * 1.1), Basis(Vector3.UP, rng.randf() * PI))
	B.add_box("glass_clear", Vector3((x0 + x1) * 0.5, y + 1.0, z1 - 0.52), Vector3(x1 - x0 - 0.6, 1.8, 0.02))
	# strata model on the window side: layered sediments, one bed tilted by a fault
	var sx := -30.85
	var beds := [Color(0.62, 0.5, 0.36), Color(0.78, 0.7, 0.52), Color(0.45, 0.38, 0.3), Color(0.7, 0.62, 0.45), Color(0.35, 0.33, 0.3)]
	_bx("sch_cab", cab, Vector3(sx - 0.35, y, 335.0), Vector3(sx + 0.3, y + 0.8, 336.6), true)
	for b in beds.size():
		B.add_box_mat("sch_bed_%d" % b, Mats.solid_color(beds[b], 0.95), Vector3(sx, y + 0.86 + b * 0.09, 335.4), Vector3(0.5, 0.09, 0.7))
		B.add_box_mat("sch_bed_%d" % b, Mats.solid_color(beds[b], 0.95), Vector3(sx, y + 0.83 + b * 0.09, 336.15), Vector3(0.5, 0.09, 0.7))
	# the club's desk by the window: camera, loupe, a contact sheet, a can of coffee
	_bx("sch_bench", leg, Vector3(-31.25, y, 343.0), Vector3(-30.3, y + 0.72, 344.6), true)
	_bx("sch_desk_top", Mats.solid_color(Color(0.62, 0.5, 0.34), 0.6), Vector3(-31.3, y + 0.72, 342.95), Vector3(-30.25, y + 0.75, 344.65))
	var cam := Vector3(-30.9, y + 0.75, 343.3)
	B.add_box_mat("sch_cam", Mats.solid_color(Color(0.1, 0.1, 0.1), 0.4, 0.3), cam + Vector3(0, 0.05, 0), Vector3(0.14, 0.09, 0.07))
	B.add_cylinder_mat("sch_cam", Mats.solid_color(Color(0.1, 0.1, 0.1), 0.4, 0.3), cam + Vector3(0, 0.05, 0.03), cam + Vector3(0, 0.05, 0.09), 0.028, 0.028, 10, true)
	B.add_box_mat("sch_print", Mats.solid_color(Color(0.95, 0.95, 0.93), 0.4), Vector3(-30.95, y + 0.755, 344.0), Vector3(0.21, 0.002, 0.27))
	B.add_cylinder_mat("sch_can", Mats.solid_color(Color(0.55, 0.32, 0.18), 0.4, 0.5), Vector3(-30.55, y + 0.75, 344.35), Vector3(-30.55, y + 0.87, 344.35), 0.033, 0.033, 10, true)
	_bx("sch_stool", stool, Vector3(-31.9, y + 0.42, 343.5), Vector3(-31.5, y + 0.46, 344.0))
	# club board on the corridor wall inside: pinned prints
	_bx("sch_cork", Mats.solid_color(Color(0.66, 0.5, 0.32), 0.95), Vector3(PART + 0.07, y + 1.1, 338.0), Vector3(PART + 0.1, y + 2.1, 342.6))
	for k in 11:
		var pz := 338.25 + (k % 6) * 0.72 + rng.randf_range(-0.05, 0.05)
		var py := y + 1.25 + floori(k / 6.0) * 0.42 + rng.randf_range(-0.04, 0.04)
		var g := rng.randf_range(0.25, 0.85)
		B.add_box_mat("sch_pin_%d" % (k % 3), Mats.solid_color(Color(g, g, g * 0.97), 0.5), Vector3(PART + 0.115, py, pz), Vector3(0.005, 0.3, 0.42), Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)))
	_label("写真部", Vector3(PART + 0.12, y + 2.2, 340.3), Vector3.RIGHT, 0.004, Color(0.15, 0.12, 0.1))
	# curtains bunched at each real window
	var cur := Mats.mat("curtain_cream")
	for k in range(2, 6):
		var zc := BZ1 + 5.6 + 3.0 * k
		for e: float in [zc - 0.15, zc + 2.55]:
			B.add_box_mat("sch_curtain", cur, Vector3(BX1 - 0.22, y + 1.6, e), Vector3(0.06, 2.6, 0.32))

# ------------------------------------------------------------------ 地学準備室 → darkroom
func _darkroom() -> void:
	var y := fy(2)
	var z0 := Z_STAIR + 0.07
	var z1 := Z_ROOM_A - 0.07
	var x1 := BX1 - 0.1
	_bn("linoleum_grey", Vector3(PART + 0.07, y - 0.01, z0), Vector3(x1, y + 0.005, z1))
	# blackout: the windows are covered with black cloth, a double curtain inside the door
	var black := Mats.solid_color(Color(0.03, 0.03, 0.035), 0.95)
	B.add_box_mat("sch_black", black, Vector3(x1 - 0.06, y + 1.8, (z0 + z1) * 0.5), Vector3(0.04, 2.0, z1 - z0 - 0.1))
	for dz: float in [-0.25, 0.25]:
		B.add_box_mat("sch_black", black, Vector3(PART + 0.35, y + 1.05, Z_STAIR + 3.1 + dz), Vector3(0.03, 2.0, 0.5))
	# wet bench under the window: sink, three trays (developer, stop, fixer), a print washer
	var bench := Mats.solid_color(Color(0.3, 0.3, 0.3), 0.7)
	_bx("sch_dr_bench", bench, Vector3(x1 - 0.8, y, z0 + 0.2), Vector3(x1, y + 0.85, z1 - 0.2), true)
	B.add_box("aluminium", Vector3(x1 - 0.4, y + 0.86, (z0 + z1) * 0.5), Vector3(0.66, 0.02, z1 - z0 - 0.6))
	var trays := [Color(0.75, 0.2, 0.15), Color(0.9, 0.9, 0.88), Color(0.3, 0.4, 0.65)]
	for t in 3:
		var tz := z0 + 1.2 + t * 1.25
		B.add_box_mat("sch_tray_%d" % t, Mats.solid_color(trays[t], 0.4), Vector3(x1 - 0.4, y + 0.9, tz), Vector3(0.36, 0.06, 0.46))
		B.add_box_mat("sch_liquid", Mats.solid_color(Color(0.25, 0.2, 0.12), 0.05), Vector3(x1 - 0.4, y + 0.925, tz), Vector3(0.32, 0.01, 0.42))
	B.add_cylinder("aluminium", Vector3(x1 - 0.1, y + 0.86, z1 - 0.5), Vector3(x1 - 0.1, y + 1.25, z1 - 0.5), 0.02, 0.02, 6, false)
	# enlarger on the dry bench against the stairwell wall
	_bx("sch_dr_bench", bench, Vector3(PART + 1.6, y, z0), Vector3(x1 - 1.1, y + 0.85, z0 + 0.7), true)
	var ex := (PART + x1) * 0.5 - 0.4
	B.add_box("wood_light", Vector3(ex, y + 0.87, z0 + 0.35), Vector3(0.5, 0.03, 0.45))
	B.add_cylinder("metal_dark", Vector3(ex, y + 0.87, z0 + 0.12), Vector3(ex, y + 1.85, z0 + 0.12), 0.025, 0.025, 8, true)
	B.add_box("metal_dark", Vector3(ex, y + 1.55, z0 + 0.3), Vector3(0.22, 0.26, 0.3))
	B.add_cylinder("metal_dark", Vector3(ex, y + 1.42, z0 + 0.36), Vector3(ex, y + 1.3, z0 + 0.36), 0.05, 0.045, 10, true)
	# developing tanks and a timer
	for k in 3:
		var tp := Vector3(ex + 0.6 + k * 0.17, y + 0.85, z0 + 0.4)
		B.add_cylinder("plastic_white" if k != 1 else "metal_dark", tp, tp + Vector3(0, 0.16, 0), 0.055, 0.055, 10, true)
	B.add_box("plastic_white", Vector3(ex - 0.55, y + 0.92, z0 + 0.3), Vector3(0.16, 0.12, 0.08))
	# drying line with prints clipped on it
	var la := Vector3(PART + 0.3, y + 2.05, (z0 + z1) * 0.5 + 0.6)
	var lb := Vector3(x1 - 0.95, y + 2.05, (z0 + z1) * 0.5 + 0.6)
	B.add_cylinder("metal_dark", la, lb, 0.004, 0.004, 4, false)
	for k in 7:
		var p := la.lerp(lb, (k + 0.5) / 7.0)
		var g := rng.randf_range(0.3, 0.9)
		B.add_box_mat("sch_pin_%d" % (k % 3), Mats.solid_color(Color(g, g, g), 0.5), p - Vector3(0, 0.16, 0), Vector3(0.24, 0.3, 0.004))
	# the safelight: a small red lamp box
	B.add_box_mat("sch_safe", Mats.emissive(Color(1.0, 0.15, 0.08), 3.0), Vector3(x1 - 0.4, y + 2.4, (z0 + z1) * 0.5), Vector3(0.22, 0.12, 0.14))
	_label("使用中は開けないこと", Vector3(PART - 0.09, y + 2.25, Z_STAIR + 3.1), Vector3.LEFT, 0.0018, Color(0.75, 0.1, 0.08))

# ------------------------------------------------------------------ 旧館 along the scarp edge
func _old_line() -> Array:
	var pts := []
	var x := OLD_X[0]
	while x <= OLD_X[1] + 0.01:
		pts.append(Vector2(x, Terrain.scarp_z(x) + 20.5))
		x += 3.0
	return pts

func _old_block() -> void:
	var pts := _old_line()
	var n := pts.size()
	var floors := [ofy(0), ofy(1), ofy(2)]
	var bot := Y0 - 6.0
	var ledge := Mats.mat("concrete_old")
	for i in n - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var r := Vector2(-d.y, d.x)      # south (towards the campus)
		var mid := (a + b) * 0.5
		var L := a.distance_to(b) + 0.04
		var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y))
		var c := Vector3(mid.x, (bot + ORY) * 0.5, mid.y)
		var cut := a.x > PASS_X0 - 0.01 and b.x < PASS_X1 + 0.01
		if cut:
			# the 通用口 passage: solid below the ground floor and above the passage ceiling
			for yy: Array in [[bot, ofy(0)], [ofy(1) - 0.35, ORY]]:
				var cc := Vector3(mid.x, (yy[0] + yy[1]) * 0.5, mid.y)
				B.add_box_mat("sch_old", _old, cc, Vector3(L, yy[1] - yy[0], OLD_D), bas)
				Kit.add_box_collider(body, cc, Vector3(L, yy[1] - yy[0], OLD_D), bas)
		else:
			B.add_box_mat("sch_old", _old, c, Vector3(L, ORY - bot, OLD_D), bas)
			Kit.add_box_collider(body, c, Vector3(L, ORY - bot, OLD_D), bas)
		# parapet and coping
		for side: float in [-1.0, 1.0]:
			var pc := Vector3(mid.x + r.x * side * (OLD_D * 0.5 - 0.1), ORY + 0.4, mid.y + r.y * side * (OLD_D * 0.5 - 0.1))
			B.add_box_mat("sch_old", _old, pc, Vector3(L, 0.8, 0.2), bas)
		B.add_box("concrete_old", Vector3(mid.x, ORY + 0.01, mid.y), Vector3(L, 0.02, OLD_D - 0.3), bas)
		for side: float in [-1.0, 1.0]:
			var out := Vector3(r.x, 0, r.y) * side
			var fp := Vector3(mid.x, 0, mid.y) + out * (OLD_D * 0.5)
			for f in 3:
				var fyv: float = floors[f]
				if not (cut and f == 0):
					Kit.sash_window(B, fp + out * 0.02 + Vector3(0, fyv + 0.85, 0), 2.3, 1.7, out, "school", true)
				B.add_box_mat("sch_ledge", ledge, fp + out * 0.3 + Vector3(0, fyv + 2.9, 0), Vector3(L, 0.12, 0.6), bas)
			# a darker band of exposed concrete at the plinth
			var band := ofy(0) if cut else Y0 + 0.6
			B.add_box("concrete_old", fp + out * 0.03 + Vector3(0, (bot + band) * 0.5, 0), Vector3(L, band - bot, 0.05), bas)
	# gable-end walls with a vertical stair window
	for e in [0, n - 1]:
		var p: Vector2 = pts[e]
		var q: Vector2 = pts[1 if e == 0 else n - 2]
		var out := Vector3(p.x - q.x, 0, p.y - q.y).normalized()
		Kit.sash_window(B, Vector3(p.x, 0, p.y) + out * 0.03 + Vector3(0, ofy(1) - 1.0, 0), 1.2, 5.2, out, "school", true)
	# name in relief on the north face, read from 旧街道
	var m: Vector2 = pts[n >> 1]
	var m2: Vector2 = pts[(n >> 1) + 1]
	var dd := (m2 - m).normalized()
	var nr := Vector3(dd.y, 0, -dd.x)
	_label("朝 霧 高 等 学 校", Vector3(m.x, ORY - 0.6, m.y) + nr * (OLD_D * 0.5 + 0.05), nr, 0.012, Color(0.32, 0.3, 0.27), 96)

# ------------------------------------------------------------------ 渡り廊下 between 旧館 and 特別教室棟
func _bridges() -> void:
	for bx: float in [-84.0, -36.0]:
		var zs := Terrain.scarp_z(bx) + 20.5 + OLD_D * 0.5
		var w := 3.2
		# ground floor: an open covered walk on thin columns
		_bn("concrete_old", Vector3(bx - w * 0.5, Y0 + 2.7, zs), Vector3(bx + w * 0.5, Y0 + 2.95, BZ0), true)
		var k := zs + 0.6
		while k < BZ0 - 0.3:
			for sx: float in [-1.0, 1.0]:
				_bn("steel_painted_green", Vector3(bx + sx * (w * 0.5 - 0.12) - 0.07, Y0, k - 0.07), Vector3(bx + sx * (w * 0.5 - 0.12) + 0.07, Y0 + 2.7, k + 0.07), true)
			k += 2.8
		_bn("concrete", Vector3(bx - w * 0.5, Y0 - 0.2, zs), Vector3(bx + w * 0.5, Y0 + 0.03, BZ0))
		# upper floors: an enclosed bridge; it leaves the old block at 2F/3F (3.4 m) and lands at 3.6 m storeys
		var yb := ofy(1) - 0.35
		var yt := fy(2) + 3.1
		_bx("sch_wall", _wall, Vector3(bx - w * 0.5, yb, zs), Vector3(bx + w * 0.5, yt, BZ0), true)
		for sx: float in [-1.0, 1.0]:
			var out := Vector3(sx, 0, 0)
			var kz := zs + 1.4
			while kz < BZ0 - 1.0:
				for f in [1, 2]:
					Kit.sash_window(B, Vector3(bx + sx * w * 0.5 + sx * 0.02, ofy(f) + 0.95 + (f - 1) * 0.25, kz + 0.9), 1.9, 1.4, out, "school", true)
				kz += 2.4
		_bn("concrete_old", Vector3(bx - w * 0.5 - 0.1, yt, zs), Vector3(bx + w * 0.5 + 0.1, yt + 0.18, BZ0))

# ------------------------------------------------------------------ the courtyard that floods
func _courtyard() -> void:
	var x0 := WLX1
	var x1 := ELX0
	var z0 := BZ1
	var z1 := 356.0
	var lawn := Mats.mat("grass")
	_bx("sch_lawn", lawn, Vector3(x0, CY - 0.4, z0), Vector3(x1, CY, z1), true)
	# stone kerb and two broad steps up to the yard at the open south side
	_bn("concrete_old", Vector3(x0, CY - 0.4, 356.0), Vector3(x1, Y0 - 0.22, 357.2), true)
	_bn("concrete_old", Vector3(x0, CY - 0.4, 357.2), Vector3(x1, Y0, 358.4), true)
	# the low middle holds water after rain: a wide shallow pool with stepping stones across
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.16, 0.2, 0.2)
	water.roughness = 0.04
	water.metallic = 0.2
	var c := Vector2(-59.0, 338.0)
	var seg := 28
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var p0 := c + Vector2(cos(a0) * 9.0, sin(a0) * 4.6)
		var p1 := c + Vector2(cos(a1) * 9.0, sin(a1) * 4.6)
		B.add_tri_mat("sch_pool", water, Vector3(c.x, CY + 0.015, c.y), Vector3(p1.x, CY + 0.015, p1.y), Vector3(p0.x, CY + 0.015, p0.y), Vector3.UP)
		var q0 := c + (p0 - c) * 1.18
		var q1 := c + (p1 - c) * 1.18
		B.add_quad_mat("sch_mud", Mats.mat("dirt"), Vector3(p0.x, CY + 0.008, p0.y), Vector3(q0.x, CY + 0.008, q0.y), Vector3(q1.x, CY + 0.008, q1.y), Vector3(p1.x, CY + 0.008, p1.y), Vector3.UP)
	var stone := Mats.mat("stone_wall")
	for k in 9:
		var p := Vector2(-68.0 + k * 2.1, 338.0 + sin(k * 0.9) * 0.9)
		B.add_cylinder_mat("sch_stone", stone, Vector3(p.x, CY - 0.1, p.y), Vector3(p.x, CY + 0.09, p.y), 0.42 + rng.randf() * 0.08, -1.0, 9, true)
	# a ginkgo ring bench, flowerbeds against the walls
	B.add_cylinder("wood_weathered", Vector3(-48.0, CY, 348.5), Vector3(-48.0, CY + 0.42, 348.5), 1.3, 1.3, 16, true)
	Kit.add_box_collider(body, Vector3(-48.0, CY + 0.21, 348.5), Vector3(2.2, 0.42, 2.2))
	for bed: Array in [[x0 + 0.2, x0 + 1.4, 324.0, 352.0], [x1 - 1.4, x1 - 0.2, 324.0, 335.0]]:
		_bn("brick_brown", Vector3(bed[0], CY, bed[2]), Vector3(bed[1], CY + 0.3, bed[3]), true)
		_bn("dirt", Vector3(bed[0] + 0.1, CY + 0.3, bed[2] + 0.1), Vector3(bed[1] - 0.1, CY + 0.32, bed[3] - 0.1))
	# depth gauge post: someone marks the flood level each rain
	B.add_box("wood_light", Vector3(-51.5, CY + 0.6, 341.5), Vector3(0.08, 1.2, 0.08))
	for k in 5:
		B.add_box_mat("sch_mark", Mats.solid_color(Color(0.75, 0.15, 0.12), 0.6), Vector3(-51.45, CY + 0.08 + k * 0.1, 341.5), Vector3(0.03, 0.012, 0.09))
	_trees([Vector3(-48.0, CY, 348.5), Vector3(-22.5, Y0, 350.0)])

func _trees(spots: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := 0.75 + 0.12 * i
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3(s, s, s)), spots[i]))
		mm.set_instance_custom_data(i, Color(0.9, 0.5, 0.9, 0.4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	for p: Vector3 in spots:
		Kit.add_box_collider(body, p + Vector3(0, 1.5, 0), Vector3(0.5, 3.0, 0.5))

# ------------------------------------------------------------------ 正門 and the forecourt
func _forecourt() -> void:
	# paving from the gate to the 昇降口, laid on the rendered terrain
	var pave := Mats.mat("concrete")
	var rects := [[-29.8, -19.0, 326.0, 342.0], [-19.0, -9.0, 337.4, 342.0]]
	for rc: Array in rects:
		var x := float(rc[0])
		while x < float(rc[1]) - 0.01:
			var x2 := minf(x + 1.0, float(rc[1]))
			var z := float(rc[2])
			while z < float(rc[3]) - 0.01:
				var z2 := minf(z + 1.0, float(rc[3]))
				var q := [Vector3(x, 0, z), Vector3(x2, 0, z), Vector3(x2, 0, z2), Vector3(x, 0, z2)]
				for v in 4:
					q[v].y = Terrain.hg(q[v].x, q[v].z) + 0.03
				B.add_quad_mat("sch_pave", pave, q[0], q[3], q[2], q[1], Vector3.UP)
				z = z2
			x = x2
	# gate pillars where the 学校坂 landing ends
	var e := Gakkozaka.at(Gakkozaka.length(), 0.0)
	var d := Gakkozaka.dir_at(Gakkozaka.length())
	var r := Lanes.rt(d)
	var g := e + d * 7.4
	var gy := Terrain.hg(g.x, g.y)
	var face := Vector3(-d.x, 0, -d.y)
	var gb := Kit.facing_basis(face)
	for o: float in [-3.2, 3.9]:
		var p := g + r * o
		var c := Vector3(p.x, gy + 0.95, p.y)
		B.add_box_mat("sch_gate", Mats.mat("concrete"), c, Vector3(0.7, 2.1, 0.7), gb)
		B.add_box("concrete_old", c + Vector3(0, 1.1, 0), Vector3(0.82, 0.12, 0.82), gb)
		Kit.add_box_collider(body, c, Vector3(0.7, 2.1, 0.7), gb)
	var pl := g + r * 3.9
	var plate_c := Vector3(pl.x, gy + 1.2, pl.y) + face * 0.37
	B.add_box_mat("sch_gate_plate", Mats.solid_color(Color(0.55, 0.5, 0.42), 0.45, 0.4), plate_c, Vector3(0.36, 1.3, 0.03), gb)
	_label("朝\n霧\n高\n等\n学\n校", plate_c + face * 0.02, face, 0.0034, Color(0.15, 0.13, 0.1))
	# the rolling gate, pushed back along the fence
	var rg := g + r * 4.4 + d * 0.3
	for k in 6:
		var p := rg + r * (k * 0.5)
		B.add_box("steel_painted_green", Vector3(p.x, gy + 0.6, p.y), Vector3(0.05, 1.2, 0.05))
	var ra := g + r * 4.4 + d * 0.3
	var rb := g + r * 7.0 + d * 0.3
	Kit.railing(B, Vector3(ra.x, gy, ra.y), Vector3(rb.x, gy, rb.y), 1.2, "school")
	# a flagpole and a bicycle rack by the forecourt
	B.add_cylinder("aluminium", Vector3(-21.0, Y0, 344.5), Vector3(-21.0, Y0 + 11.0, 344.5), 0.07, 0.04, 8, true)
	Kit.add_box_collider(body, Vector3(-21.0, Y0 + 1.0, 344.5), Vector3(0.18, 2.0, 0.18))
	for k in 6:
		Kit.bicycle(B, Vector3(-27.5, Y0, 336.0 + k * 0.75), PI * 0.5 + rng.randf_range(-0.08, 0.08), ["steel_painted_green", "metal_dark", "aluminium"][k % 3])
	_bn("concrete_old", Vector3(-28.4, Y0 + 2.2, 335.2), Vector3(-26.2, Y0 + 2.3, 340.4))
	for zz: float in [335.4, 340.2]:
		_bn("metal_dark", Vector3(-28.3, Y0, zz - 0.04), Vector3(-28.22, Y0 + 2.2, zz + 0.04), true)

# ------------------------------------------------------------------ lights, anchors
func _lighting() -> void:
	var rp := ReflectionProbe.new()
	rp.position = Vector3((ELX0 + BX1) * 0.5, (Y0 + RY) * 0.5, (BZ1 + LZ1) * 0.5)
	rp.size = Vector3(BX1 - ELX0 + 0.4, RY - Y0 + 0.4, LZ1 - BZ1 + 0.4)
	rp.interior = true
	rp.box_projection = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.86, 0.88, 0.9)
	rp.ambient_color_energy = 0.55
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)
	var tube := Mats.emissive(Color(0.95, 0.97, 1.0), 1.6)
	var lights := [
		[Vector3(-38.7, fy(0), 330.0), 6.0, Color(0.95, 0.97, 1.0), 0.7],
		[Vector3(-38.7, fy(2), 330.0), 6.0, Color(0.95, 0.97, 1.0), 0.6],
		[Vector3(-38.7, fy(2), 344.0), 6.0, Color(0.95, 0.97, 1.0), 0.6],
		[Vector3(-33.8, fy(2), 337.0), 6.5, Color(1.0, 0.98, 0.94), 0.8],
		[Vector3(-33.8, fy(2), 343.0), 6.5, Color(1.0, 0.98, 0.94), 0.8],
		[Vector3(-35.0, fy(1), 324.5), 5.5, Color(0.95, 0.97, 1.0), 0.6],
		[Vector3(-34.0, fy(0), 330.2), 5.5, Color(0.95, 0.97, 1.0), 0.7],
	]
	for l: Array in lights:
		var p: Vector3 = l[0]
		var ceil_y := p.y + FH - 0.3
		B.add_box_mat("sch_tube", tube, Vector3(p.x, ceil_y - 0.04, p.z), Vector3(0.14, 0.05, 1.25))
		var ol := OmniLight3D.new()
		ol.position = Vector3(p.x, ceil_y - 0.35, p.z)
		ol.omni_range = l[1]
		ol.light_color = l[2]
		ol.light_energy = l[3]
		add_child(ol)
	var safe := OmniLight3D.new()
	safe.position = Vector3(BX1 - 0.6, fy(2) + 2.2, (Z_STAIR + Z_ROOM_A) * 0.5)
	safe.omni_range = 4.0
	safe.light_color = Color(1.0, 0.18, 0.08)
	safe.light_energy = 1.2
	add_child(safe)

func _markers() -> void:
	var e := Gakkozaka.at(Gakkozaka.length(), 0.0)
	var d := Gakkozaka.dir_at(Gakkozaka.length())
	var g := e + d * 8.6
	var defs := [
		["gate", Vector3(g.x, Y0, g.y), atan2(-d.x, -d.y) + PI],
		["gate_outside", Vector3(e.x + d.x * 3.0, Y0, e.y + d.y * 3.0), atan2(-d.x, -d.y) + PI],
		["genkan", Vector3(-31.0, fy(0), 329.0), -PI * 0.5],
		["corridor_3f", Vector3(-38.7, fy(2), 330.0), PI],
		["club_door", Vector3(-38.6, fy(2), 334.2), -PI * 0.5],
		["club_window", Vector3(-30.9, fy(2), 340.8), -PI * 0.5],
		["club_desk", Vector3(-31.0, fy(2), 342.2), PI],
		["darkroom", Vector3(-34.5, fy(2), 330.2), -PI * 0.5],
		["nakaniwa", Vector3(-59.0, CY, 353.0), 0.0],
	]
	for df: Array in defs:
		var a := Anchor.new()
		a.anchor_name = df[0]
		a.position = df[1]
		a.rotation.y = df[2]
		a.name = "A_" + df[0]
		add_child(a)
	var ints := [
		["chigaku_specimens", "표본장 살펴보기", Vector3(-34.0, fy(2) + 1.2, Z_ROOM_B - 0.8)],
		["chigaku_strata", "지층 모형", Vector3(-30.9, fy(2) + 1.0, 335.8)],
		["club_board", "사진부 게시판", Vector3(-37.0, fy(2) + 1.6, 340.3)],
		["club_desk", "창가 책상", Vector3(-31.0, fy(2) + 0.9, 343.8)],
		["darkroom_enlarger", "확대기", Vector3(-34.4, fy(2) + 1.2, 327.6)],
		["darkroom_trays", "현상 트레이", Vector3(-30.6, fy(2) + 1.0, 330.0)],
		["flood_gauge", "물높이 말뚝", Vector3(-51.5, CY + 0.8, 341.5)],
	]
	for it_d: Array in ints:
		var it := Interactable.new()
		it.id = it_d[0]
		it.label = it_d[1]
		it.position = it_d[2]
		it.name = "I_" + it_d[0]
		add_child(it)
