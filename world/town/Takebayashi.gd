class_name Takebayashi
extends Node3D
## 朝霧高校 part 3B — the west edge of the campus (DESIGN_WALK §8 step 6). The 部室長屋, a lean-to row of
## eight club rooms with its back to the hedge; the 西門 wicket beside it; beyond, the 竹林の石段 — a stone
## stair through a bamboo grove down the terrace scarp to 蛍川, where a slab (Hotarugawa.URA_X) crosses to the
## channel walk, which runs on under the 旧館 wing to 旧街道: the students' shortcut. A 祠 under a camphor
## stands at the top of the stair; at its foot the old 防空壕 is cut into the scarp, now the 天文部 / 写真部 store.

const Y0 := School.Y0
const FY := Y0 + 0.08                      # club-row floor
const SX := -122.0                         # stair centre line (on a terrain grid column)
const TOP := Vector2(285.0, 10.1)          # (z, y) head of the upper flight
const LAND := Vector3(275.7, 274.3, 5.675) # landing z0, z1, y
const BOT := Vector2(265.0, 1.25)          # foot of the lower flight
const SW := 1.6
const SH := Vector3(-128.0, 1.45, 269.5)   # 防空壕: portal x, apron y, face z
const ROW := [-116.0, -111.6, 302.0, 342.0]
const GATE_Z := 298.0
const HOKORA := Vector2(-126.0, 291.2)
const CLUBS := ["野球部", "サッカー部", "陸上部", "写真部", "天文部", "軽音楽部", "園芸部", "文芸部"]

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var _lit: Array[OmniLight3D] = []

## stair nosing line height along z
static func stair_y(z: float) -> float:
	if z >= TOP.x: return TOP.y
	if z >= LAND.x: return lerpf(LAND.z, TOP.y, (z - LAND.x) / (TOP.x - LAND.x))
	if z >= LAND.y: return LAND.z
	if z >= BOT.x: return lerpf(BOT.y, LAND.z, (z - BOT.x) / (LAND.y - BOT.x))
	return BOT.y

## the stair cutting through the scarp and the shelter's apron (Terrain.h calls this last)
static func carve(x: float, z: float, y: float) -> float:
	if x < -136.0 or x > -114.0 or z < 259.0 or z > 290.0: return y
	var out := y
	var f := smoothstep(2.4, 5.0, absf(x - SX))
	f = maxf(f, smoothstep(TOP.x + 0.5, TOP.x + 3.0, z))
	f = maxf(f, smoothstep(BOT.x - 0.5, BOT.x - 3.5, z))
	if f < 1.0: out = lerpf(stair_y(z) - 0.08, out, f)
	var d := maxf(absf(x - SH.x) - 2.6, maxf(z - SH.z - 0.6, 264.5 - z))
	var g := smoothstep(0.0, 2.0, d)
	if g < 1.0: out = minf(out, lerpf(SH.y - 0.04, out, g))
	return out

## the grove: Forest leaves this to the bamboo
static func near(x: float, z: float, pad := 0.0) -> bool:
	return x > -140.0 - pad and x < -112.0 + pad and z > 264.0 - pad and z < 302.0 + pad

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 3303
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "TakebayashiBody")
	_row()
	_row_things()
	_hedge_gate()
	_stairs()
	_hokora()
	_shelter()
	_lamps()
	B.commit(self, "Takebayashi")
	var n := _bamboo()
	_camphor()
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("takebayashi built in %d ms, %d culms" % [Time.get_ticks_msec() - t0, n])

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

# ------------------------------------------------------------------ 部室長屋
func _row() -> void:
	var x0: float = ROW[0]; var x1: float = ROW[1]; var z0: float = ROW[2]; var z1: float = ROW[3]
	var block := Mats.mat("concrete_old")
	var paint := Mats.solid_color(Color(0.78, 0.76, 0.68), 0.9)
	# slab and the apron under the eave (barely above the yard so nobody trips on it)
	_bx("tb_slab", Mats.mat("concrete"), Vector3(x0 - 0.1, Y0 - 0.3, z0 - 0.1), Vector3(-110.1, FY, z1 + 0.1), true)
	# block walls, painted above a dirty skirting
	_bx("tb_block", block, Vector3(x0, FY, z0), Vector3(x1, FY + 0.5, z1), true)
	_bx("tb_wall", paint, Vector3(x0, FY + 0.5, z0), Vector3(x1, FY + 2.5, z1), true)
	_bx("tb_wall", paint, Vector3(x1 - 0.3, FY + 2.5, z0), Vector3(x1, FY + 2.86, z1))
	_bx("tb_wall", paint, Vector3(x0, FY + 2.5, z0), Vector3(x1 - 0.3, FY + 2.62, z1))
	# lean-to roof falling to the hedge, with corrugation ribs and a gutter at the front eave
	var run := -110.0 - (x0 - 0.35)
	var fall := 0.45
	var ang := atan2(fall, run)
	var rb := Basis(Vector3(0, 0, 1), ang)
	var rc := Vector3((-110.0 + x0 - 0.35) * 0.5, FY + 2.92 - fall * 0.5, (z0 + z1) * 0.5)
	var roof := Mats.mat("sheet_metal_roof")
	B.add_box_mat("tb_roof", roof, rc, Vector3(run / cos(ang), 0.05, z1 - z0 + 0.8), rb)
	var z := z0 - 0.3
	while z < z1 + 0.35:
		B.add_box_mat("tb_rib", roof, Vector3(rc.x, rc.y + 0.04, z), Vector3(run / cos(ang), 0.035, 0.05), rb)
		z += 0.5
	B.add_cylinder("metal_dark", Vector3(-109.95, FY + 2.86, z0 - 0.4), Vector3(-109.95, FY + 2.86, z1 + 0.4), 0.06, -1.0, 6)
	B.add_cylinder("metal_dark", Vector3(-109.95, FY + 2.86, z1 + 0.35), Vector3(-109.95, Y0 + 0.05, z1 + 0.35), 0.035, -1.0, 6)
	# steel posts under the eave
	var zp := z0 + 0.2
	while zp <= z1 - 0.1:
		B.add_cylinder("steel_painted_green", Vector3(-110.3, FY, zp), Vector3(-110.3, FY + 2.88, zp), 0.05, -1.0, 8)
		Kit.add_box_collider(body, Vector3(-110.3, FY + 1.4, zp), Vector3(0.12, 2.8, 0.12))
		zp += 5.0
	# eight doors, each with a frosted window and a name board
	var door_cols := [Color(0.42, 0.5, 0.58), Color(0.55, 0.36, 0.3), Color(0.4, 0.5, 0.4), Color(0.5, 0.48, 0.42)]
	for i in CLUBS.size():
		var c := z0 + 5.0 * i + 2.5
		var dm := Mats.solid_color(door_cols[i % door_cols.size()], 0.7, 0.2)
		_bx("tb_door%d" % (i % 4), dm, Vector3(x1, FY + 0.02, c - 1.45), Vector3(x1 + 0.05, FY + 2.0, c - 0.6))
		B.add_box("metal_dark", Vector3(x1 + 0.07, FY + 1.0, c - 0.7), Vector3(0.04, 0.04, 0.14))
		_bx("tb_frame", Mats.mat("aluminium"), Vector3(x1, FY + 1.05, c + 0.15), Vector3(x1 + 0.04, FY + 1.95, c + 1.75))
		_bx("tb_glass", Mats.mat("glass_frosted"), Vector3(x1 + 0.04, FY + 1.1, c + 0.2), Vector3(x1 + 0.05, FY + 1.9, c + 1.7))
		B.add_box("metal_dark", Vector3(x1 + 0.06, FY + 1.5, c + 0.95), Vector3(0.02, 0.8, 0.03))
		_bx("tb_board", Mats.solid_color(Color(0.95, 0.94, 0.9), 0.8), Vector3(x1, FY + 2.12, c - 1.55), Vector3(x1 + 0.03, FY + 2.42, c - 0.5))
		_label(CLUBS[i], Vector3(x1 + 0.035, FY + 2.27, c - 1.025), Vector3(1, 0, 0), 0.0035, Color(0.12, 0.12, 0.14), 64)
	# the end wall towards the gate carries the building's name
	_bx("tb_board", Mats.solid_color(Color(0.95, 0.94, 0.9), 0.8), Vector3(-114.6, FY + 1.7, z0 - 0.03), Vector3(-112.8, FY + 2.25, z0))
	_label("部 室 棟", Vector3(-113.7, FY + 1.975, z0 - 0.035), Vector3(0, 0, -1), 0.0055, Color(0.1, 0.1, 0.12), 64)
	_bx("tb_vent", Mats.mat("metal_dark"), Vector3(-115.2, FY + 0.6, z0 - 0.03), Vector3(-114.7, FY + 0.9, z0))

func _row_things() -> void:
	var x1: float = ROW[1]; var z0: float = ROW[2]
	var wood := Mats.mat("wood_weathered")
	# 野球部: a bat stand and a drying pole with towels
	var c0 := z0 + 2.5
	_bx("tb_wood", wood, Vector3(-111.2, FY, c0 + 1.9), Vector3(-110.8, FY + 0.5, c0 + 2.3))
	for k in 4:
		var b := Vector3(-111.0 + (k % 2) * 0.1 - 0.05, FY + 0.05, c0 + 2.0 + (k >> 1) * 0.15)
		B.add_cylinder("aluminium" if k % 2 == 0 else "wood_light", b, b + Vector3(0.05 * (k - 1.5), 0.84, 0.06), 0.03, 0.018, 6)
	B.add_cylinder("aluminium", Vector3(-110.6, FY + 1.8, c0 - 2.3), Vector3(-110.6, FY + 1.8, c0 + 1.4), 0.02, -1.0, 6)
	for k in 3:
		var tz := c0 - 1.9 + k * 1.1
		B.add_box("laundry_white", Vector3(-110.6, FY + 1.48, tz), Vector3(0.02, 0.62, 0.42))
	# サッカー部: a stack of marker cones
	var c1 := z0 + 7.5
	for k in 4:
		var cone_m := Mats.solid_color(Color(0.95, 0.45, 0.12), 0.6)
		B.add_cylinder_mat("tb_cone", cone_m, Vector3(-110.9, FY + k * 0.04, c1 + 1.9), Vector3(-110.9, FY + 0.3 + k * 0.04, c1 + 1.9), 0.13, 0.02, 8)
	# 陸上部: hurdles leaning on the wall
	var c2 := z0 + 12.5
	for k in 3:
		var hx := -111.35 + k * 0.12
		var hm := Mats.solid_color(Color(0.92, 0.92, 0.9), 0.6)
		B.add_cylinder_mat("tb_hurdle", hm, Vector3(hx, FY, c2 + 0.2), Vector3(hx - 0.1, FY + 0.9, c2 + 0.2), 0.02, -1.0, 6)
		B.add_cylinder_mat("tb_hurdle", hm, Vector3(hx, FY, c2 + 1.4), Vector3(hx - 0.1, FY + 0.9, c2 + 1.4), 0.02, -1.0, 6)
		_bx("tb_hurdle_bar", Mats.solid_color(Color(0.2, 0.2, 0.22), 0.6), Vector3(hx - 0.12, FY + 0.78, c2 + 0.15), Vector3(hx - 0.08, FY + 0.9, c2 + 1.45))
	# 写真部 / 天文部: posters on the doors
	var c3 := z0 + 17.5
	_bx("tb_poster", Mats.solid_color(Color(0.18, 0.2, 0.26), 0.8), Vector3(x1 + 0.055, FY + 1.05, c3 - 1.35), Vector3(x1 + 0.06, FY + 1.75, c3 - 0.7))
	_label("写真展\n準備中", Vector3(x1 + 0.065, FY + 1.42, c3 - 1.025), Vector3(1, 0, 0), 0.0022, Color(0.95, 0.93, 0.86), 64)
	var c4 := z0 + 22.5
	_bx("tb_poster", Mats.solid_color(Color(0.08, 0.1, 0.2), 0.8), Vector3(x1 + 0.055, FY + 1.0, c4 - 1.4), Vector3(x1 + 0.06, FY + 1.8, c4 - 0.65))
	_label("天体観測会\n屋上・晴れたら", Vector3(x1 + 0.065, FY + 1.42, c4 - 1.025), Vector3(1, 0, 0), 0.0017, Color(0.95, 0.9, 0.6), 64)
	for k in 9:
		B.add_box_mat("tb_star", Mats.emissive(Color(1.0, 0.95, 0.7), 0.6), Vector3(x1 + 0.066, FY + 1.6 + rng.randf() * 0.15, c4 - 1.35 + rng.randf() * 0.6), Vector3(0.004, 0.025, 0.025))
	# 軽音楽部: an old sofa dragged outside, and a road case
	var c5 := z0 + 27.5
	var sofa := Mats.colored_fabric(Color(0.42, 0.4, 0.26))
	_bx("tb_sofa", sofa, Vector3(-111.55, FY, c5 + 0.3), Vector3(-110.75, FY + 0.42, c5 + 2.2), true)
	_bx("tb_sofa", sofa, Vector3(-111.55, FY + 0.42, c5 + 0.3), Vector3(-111.3, FY + 0.85, c5 + 2.2))
	_bx("tb_sofa", sofa, Vector3(-111.55, FY + 0.42, c5 + 0.3), Vector3(-110.75, FY + 0.62, c5 + 0.5))
	_bx("tb_sofa", sofa, Vector3(-111.55, FY + 0.42, c5 + 2.0), Vector3(-110.75, FY + 0.62, c5 + 2.2))
	_bx("tb_case", Mats.solid_color(Color(0.1, 0.1, 0.1), 0.5, 0.2), Vector3(-111.5, FY, c5 + 2.5), Vector3(-110.9, FY + 0.55, c5 + 3.3), true)
	for k in 4:
		B.add_box("aluminium", Vector3(-110.9, FY + 0.04 + (k >> 1) * 0.47, c5 + 2.52 + (k % 2) * 0.76), Vector3(0.03, 0.06, 0.06))
	# 園芸部: planters on the apron and a row of pots along the yard
	var c6 := z0 + 32.5
	var terra := Mats.mat("terracotta")
	var leaf := Mats.mat("leaf_green")
	for k in 6:
		var pz := c6 - 2.2 + k * 0.78
		_bx("tb_pot", terra, Vector3(-110.9, FY, pz), Vector3(-110.5, FY + 0.3, pz + 0.5))
		_bx("tb_leaf", leaf, Vector3(-110.95, FY + 0.3, pz - 0.05), Vector3(-110.45, FY + 0.3 + rng.randf_range(0.15, 0.45), pz + 0.55))
	for k in 5:
		var pz := c6 - 2.0 + k * 1.0
		_bx("tb_pot", terra, Vector3(-109.6, Y0 - 0.02, pz), Vector3(-109.1, Y0 + 0.36, pz + 0.5), true)
		_bx("tb_leaf", Mats.solid_color(Color(0.34, 0.5, 0.22), 0.9), Vector3(-109.65, Y0 + 0.36, pz - 0.05), Vector3(-109.05, Y0 + 0.36 + rng.randf_range(0.2, 0.55), pz + 0.55))
	_bx("tb_wood", wood, Vector3(-111.4, FY, c6 + 2.0), Vector3(-111.0, FY + 0.4, c6 + 2.4))
	B.add_cylinder("steel_painted_green", Vector3(-111.2, FY + 0.4, c6 + 2.2), Vector3(-111.2, FY + 0.7, c6 + 2.2), 0.12, 0.1, 10)
	# 文芸部: a box of the club magazine on a crate
	var c7 := z0 + 37.5
	_bx("tb_wood", wood, Vector3(-111.4, FY, c7 + 0.4), Vector3(-110.8, FY + 0.6, c7 + 1.2), true)
	_bx("tb_board", Mats.solid_color(Color(0.95, 0.94, 0.9), 0.8), Vector3(-111.3, FY + 0.6, c7 + 0.5), Vector3(-110.9, FY + 0.72, c7 + 1.1))
	_label("部誌\nご自由に\nどうぞ", Vector3(-110.79, FY + 0.32, c7 + 0.8), Vector3(1, 0, 0), 0.0016, Color(0.12, 0.12, 0.14), 64)
	# bicycles parked at the south end
	for k in 3:
		Kit.bicycle(B, Vector3(-113.5 + k * 0.8, Y0, ROW[3] + 1.4), PI * 0.5 + rng.randf_range(-0.1, 0.1), ["steel_painted_green", "metal_dark", "aluminium"][k])
	# the club notice board by the gate path
	_bx("tb_post", Mats.mat("metal_dark"), Vector3(-111.0, Y0 - 0.2, 299.6), Vector3(-110.9, Y0 + 1.9, 299.7))
	_bx("tb_post", Mats.mat("metal_dark"), Vector3(-111.0, Y0 - 0.2, 301.3), Vector3(-110.9, Y0 + 1.9, 301.4))
	_bx("tb_cork", Mats.solid_color(Color(0.62, 0.48, 0.32), 0.95), Vector3(-111.04, Y0 + 1.0, 299.5), Vector3(-110.94, Y0 + 1.85, 301.5), true)
	_label("部室の鍵は\n18:00までに\n職員室へ返却", Vector3(-110.93, Y0 + 1.6, 300.0), Vector3(1, 0, 0), 0.0017, Color(0.12, 0.12, 0.14), 64)
	for k in 4:
		var pc := Color(0.95, 0.95, 0.9) if k % 2 == 0 else Color(0.95, 0.85, 0.6)
		B.add_box_mat("tb_paper%d" % (k % 2), Mats.solid_color(pc, 0.9), Vector3(-110.93, Y0 + 1.2 + (k % 2) * 0.05, 300.5 + k * 0.24), Vector3(0.005, 0.3, 0.21))

# ------------------------------------------------------------------ hedge and 西門
func _hedge_gate() -> void:
	var hedge := Mats.solid_color(Color(0.2, 0.32, 0.16), 0.95)
	for span: Array in [[285.0, GATE_Z - 1.3], [GATE_Z + 1.3, ROW[2]], [ROW[3], 361.0]]:
		var a: float = span[0]; var b: float = span[1]
		var g := minf(Terrain.hg(-116.7, a), Terrain.hg(-116.7, b))
		_bx("tb_hedge", hedge, Vector3(-117.1, g - 0.2, a), Vector3(-116.3, g + 1.15, b), true)
	# gate posts, an open wicket and the sign
	var g0 := Terrain.hg(-116.7, GATE_Z)
	for sz: float in [-1.0, 1.0]:
		var pz := GATE_Z + sz * 1.15
		_bx("tb_gpost", Mats.mat("concrete_old"), Vector3(-116.9, g0 - 0.2, pz - 0.15), Vector3(-116.5, g0 + 1.5, pz + 0.15), true)
	var leaf_b := Basis(Vector3.UP, deg_to_rad(70.0))
	var hinge := Vector3(-116.7, g0 + 0.1, GATE_Z - 1.0)
	var wc := hinge + leaf_b * Vector3(0, 0.55, 0.9)
	B.add_box_mat("tb_wicket", Mats.mat("wood_weathered"), wc, Vector3(0.05, 1.0, 1.8), leaf_b)
	for k in 5:
		B.add_box_mat("tb_wicket", Mats.mat("wood_weathered"), hinge + leaf_b * Vector3(0.04, 0.55, 0.18 + k * 0.36), Vector3(0.04, 1.1, 0.06), leaf_b)
	_bx("tb_board", Mats.solid_color(Color(0.95, 0.94, 0.9), 0.8), Vector3(-116.5, g0 + 0.85, GATE_Z + 0.9), Vector3(-116.47, g0 + 1.4, GATE_Z + 1.4))
	_label("西門\n竹林通路\n足元注意", Vector3(-116.465, g0 + 1.12, GATE_Z + 1.15), Vector3(1, 0, 0), 0.0013, Color(0.12, 0.12, 0.14), 64)
	# stepping stones out through the gate and north along the top of the scarp
	var stone := Mats.mat("stone_wall")
	var pts := [Vector2(-112.5, GATE_Z), Vector2(SX, GATE_Z), Vector2(SX, TOP.x + 0.6)]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var n := int(a.distance_to(b) / 0.75)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n) + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
			var g := Terrain.hg(p.x, p.y)
			B.add_box_mat("tb_stone", stone, Vector3(p.x, g + 0.01, p.y), Vector3(rng.randf_range(0.5, 0.65), 0.08, rng.randf_range(0.4, 0.5)), Basis(Vector3.UP, rng.randf() * 0.5))
	# 四つ目垣 along the lip of the scarp either side of the stair head
	for span: Array in [[-127.5, SX - 1.1], [SX + 1.1, -117.0]]:
		_yotsume(Vector2(span[0], TOP.x - 0.4), Vector2(span[1], TOP.x - 0.4))

func _yotsume(a: Vector2, b: Vector2) -> void:
	var bam := Mats.solid_color(Color(0.62, 0.58, 0.4), 0.7)
	var L := a.distance_to(b)
	var n := maxi(1, int(ceil(L / 1.8)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		var g := Terrain.hg(p.x, p.y)
		B.add_cylinder_mat("tb_bam", bam, Vector3(p.x, g - 0.2, p.y), Vector3(p.x, g + 1.0, p.y), 0.035, -1.0, 6)
	var ga := Terrain.hg(a.x, a.y); var gb := Terrain.hg(b.x, b.y)
	for hgt: float in [0.35, 0.65, 0.92]:
		B.add_cylinder_mat("tb_bam", bam, Vector3(a.x, ga + hgt, a.y), Vector3(b.x, gb + hgt, b.y), 0.018, -1.0, 5)
	var c := (a + b) * 0.5
	Kit.add_box_collider(body, Vector3(c.x, (ga + gb) * 0.5 + 0.5, c.y), Vector3(L, 1.0, 0.1))

# ------------------------------------------------------------------ 竹林の石段
func _stairs() -> void:
	Kit.stairs(B, body, Vector3(SX, TOP.y, TOP.x), Vector3(SX, LAND.z, LAND.x), SW, "concrete_old")
	_bn("concrete_old", Vector3(SX - SW * 0.5, TOP.y - 0.6, TOP.x - 0.05), Vector3(SX + SW * 0.5, TOP.y, TOP.x + 1.4), true)
	_bn("concrete_old", Vector3(SX - SW * 0.5, LAND.z - 0.8, LAND.y), Vector3(SX + SW * 0.5, LAND.z, LAND.x), true)
	Kit.stairs(B, body, Vector3(SX, LAND.z, LAND.y), Vector3(SX, BOT.y, BOT.x), SW, "concrete_old")
	# moss creeping in from the edges, and a pipe rail on the downhill-left side
	var moss := Mats.mat("moss")
	for fl: Array in [[TOP.x, LAND.x, TOP.y, LAND.z], [LAND.y, BOT.x, LAND.z, BOT.y]]:
		var za: float = fl[0]; var zb: float = fl[1]; var ya: float = fl[2]; var yb: float = fl[3]
		var ang := atan2(ya - yb, za - zb)
		var len := sqrt((za - zb) * (za - zb) + (ya - yb) * (ya - yb))
		var mb := Basis(Vector3(1, 0, 0), -ang)
		for sx: float in [-1.0, 1.0]:
			B.add_box_mat("tb_moss", moss, Vector3(SX + sx * (SW * 0.5 - 0.1), (ya + yb) * 0.5 + 0.03, (za + zb) * 0.5), Vector3(0.22, 0.03, len), mb)
		Kit.railing(B, Vector3(SX + SW * 0.5 + 0.08, ya, za), Vector3(SX + SW * 0.5 + 0.08, yb, zb), 0.85, "pipe")
		Kit.add_box_collider(body, Vector3(SX + SW * 0.5 + 0.08, (ya + yb) * 0.5 + 0.5, (za + zb) * 0.5), Vector3(0.08, 1.0, len), mb)
	# gravel from the foot to the slab over the channel
	var gravel := Mats.mat("gravel")
	var z := BOT.x - 0.5
	while z > 258.2:
		var g := Terrain.hg(SX, z)
		B.add_box_mat("tb_gravel", gravel, Vector3(SX, g + 0.015, z), Vector3(1.5, 0.05, 1.05))
		z -= 1.0

# ------------------------------------------------------------------ 祠
func _hokora() -> void:
	var g := Terrain.hg(HOKORA.x, HOKORA.y)
	var hx := HOKORA.x; var hz := HOKORA.y
	_bx("tb_gravelpad", Mats.mat("gravel"), Vector3(hx - 1.0, g - 0.1, hz - 1.3), Vector3(hx + 2.0, g + 0.04, hz + 1.3))
	var stone := Mats.solid_color(Color(0.55, 0.54, 0.5), 0.95)
	_bx("tb_hstone", stone, Vector3(hx - 0.55, g, hz - 0.5), Vector3(hx + 0.55, g + 0.5, hz + 0.5), true)
	var wood := Mats.solid_color(Color(0.42, 0.33, 0.24), 0.9)
	_bx("tb_hwood", wood, Vector3(hx - 0.32, g + 0.5, hz - 0.36), Vector3(hx + 0.3, g + 1.18, hz + 0.36), true)
	_bx("tb_hdoor", Mats.solid_color(Color(0.28, 0.21, 0.15), 0.9), Vector3(hx + 0.3, g + 0.56, hz - 0.26), Vector3(hx + 0.33, g + 1.08, hz + 0.26))
	B.add_box("metal_dark", Vector3(hx + 0.335, g + 0.82, hz), Vector3(0.01, 0.5, 0.01))
	# copper roof gone green, ridge along z
	var roof := Mats.solid_color(Color(0.36, 0.5, 0.42), 0.7, 0.3)
	for sx: float in [-1.0, 1.0]:
		var rb := Basis(Vector3(0, 0, 1), -sx * deg_to_rad(28.0))
		B.add_box_mat("tb_hroof", roof, Vector3(hx + sx * 0.26, g + 1.3, hz), Vector3(0.62, 0.04, 1.0), rb)
	B.add_box_mat("tb_hroof", roof, Vector3(hx, g + 1.44, hz), Vector3(0.08, 0.06, 1.04))
	# a little torii at the path, rope and paper, two cups and a pair of sakaki pots
	var red := Mats.solid_color(Color(0.72, 0.22, 0.12), 0.7)
	var tx := hx + 1.6
	var gt := Terrain.hg(tx, hz)
	for sz: float in [-1.0, 1.0]:
		B.add_cylinder_mat("tb_torii", red, Vector3(tx, gt - 0.1, hz + sz * 0.5), Vector3(tx, gt + 1.45, hz + sz * 0.5), 0.05, -1.0, 8)
	B.add_box_mat("tb_torii", red, Vector3(tx, gt + 1.15, hz), Vector3(0.07, 0.07, 1.2))
	B.add_box_mat("tb_torii_k", Mats.solid_color(Color(0.15, 0.13, 0.12), 0.8), Vector3(tx, gt + 1.5, hz), Vector3(0.12, 0.09, 1.5))
	B.add_cylinder_mat("tb_rope", Mats.solid_color(Color(0.85, 0.78, 0.55), 0.9), Vector3(tx, gt + 1.05, hz - 0.45), Vector3(tx, gt + 1.05, hz + 0.45), 0.025, -1.0, 5)
	for k in 3:
		B.add_box_mat("tb_shide", Mats.solid_color(Color(0.96, 0.95, 0.9), 0.8), Vector3(tx, gt + 0.92, hz - 0.25 + k * 0.25), Vector3(0.01, 0.2, 0.05))
	for sz: float in [-1.0, 1.0]:
		var cp := Vector3(hx + 0.45, g + 0.5, hz + sz * 0.3)
		B.add_cylinder_mat("tb_cup", Mats.solid_color(Color(0.93, 0.92, 0.88), 0.4), cp, cp + Vector3(0, 0.06, 0), 0.04, 0.05, 8, true)
		var sp := Vector3(hx + 0.62, g, hz + sz * 0.72)
		B.add_cylinder_mat("tb_vase", stone, sp, sp + Vector3(0, 0.35, 0), 0.1, 0.08, 8, true)
		_bx("tb_sakaki", Mats.mat("leaf_green"), sp + Vector3(-0.12, 0.35, -0.12), sp + Vector3(0.12, 0.62, 0.12))

## a camphor over the 祠 (one broadleaf from the forest kit, a size up)
func _camphor() -> void:
	var p := Vector3(HOKORA.x - 2.6, 0, HOKORA.y + 1.6)
	p.y = Terrain.hg(p.x, p.z)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.25, 1.2, 1.25)), p))
	mm.set_instance_custom_data(0, Color(0.95, 0.5, 0.9, 0.4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	Kit.add_box_collider(body, p + Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))

# ------------------------------------------------------------------ 防空壕
func _shelter() -> void:
	var conc := Mats.mat("concrete_old")
	var x := SH.x; var y := SH.y; var fz := SH.z
	_bx("tb_apron", Mats.mat("concrete"), Vector3(x - 2.4, y - 0.3, 266.6), Vector3(x + 2.4, y + 0.03, fz), true)
	# portal: jambs and lintel running into the slope, a dark bore behind the doors
	_bx("tb_portal", conc, Vector3(x - 1.5, y, fz), Vector3(x - 0.95, y + 2.75, fz + 3.2), true)
	_bx("tb_portal", conc, Vector3(x + 0.95, y, fz), Vector3(x + 1.5, y + 2.75, fz + 3.2), true)
	_bx("tb_portal", conc, Vector3(x - 0.95, y + 2.1, fz), Vector3(x + 0.95, y + 2.75, fz + 3.2), true)
	_bx("tb_bore", Mats.mat("interior_dark"), Vector3(x - 0.95, y, fz + 0.4), Vector3(x + 0.95, y + 2.1, fz + 3.2))
	_bx("tb_moss", Mats.mat("moss"), Vector3(x - 1.55, y + 2.75, fz - 0.05), Vector3(x + 1.55, y + 2.82, fz + 1.2))
	# two plank leaves, battens, a hasp and a padlock
	var planks := Mats.mat("wood_weathered")
	_bx("tb_leafdoor", planks, Vector3(x - 0.95, y + 0.03, fz + 0.3), Vector3(x - 0.01, y + 2.08, fz + 0.36), true)
	_bx("tb_leafdoor", planks, Vector3(x + 0.01, y + 0.03, fz + 0.3), Vector3(x + 0.95, y + 2.08, fz + 0.36), true)
	for sx: float in [-1.0, 1.0]:
		for yy: float in [0.35, 1.7]:
			_bx("tb_batten", planks, Vector3(minf(x + sx * 0.08, x + sx * 0.88), y + yy, fz + 0.26), Vector3(maxf(x + sx * 0.08, x + sx * 0.88), y + yy + 0.1, fz + 0.3))
	_bn("steel_rust", Vector3(x - 0.18, y + 1.12, fz + 0.24), Vector3(x + 0.18, y + 1.18, fz + 0.27))
	_bn("metal_dark", Vector3(x - 0.04, y + 0.98, fz + 0.2), Vector3(x + 0.04, y + 1.1, fz + 0.25))
	# the old plate over the lintel and the club's laminated notice on the door
	_bx("tb_plate", Mats.solid_color(Color(0.4, 0.4, 0.37), 0.9), Vector3(x - 0.6, y + 2.25, fz - 0.04), Vector3(x + 0.6, y + 2.6, fz))
	_label("防空壕跡", Vector3(x, y + 2.425, fz - 0.045), Vector3(0, 0, -1), 0.0032, Color(0.82, 0.8, 0.74), 64)
	_bx("tb_notice", Mats.solid_color(Color(0.97, 0.97, 0.95), 0.4), Vector3(x + 0.18, y + 1.3, fz + 0.255), Vector3(x + 0.8, y + 1.85, fz + 0.26))
	_label("天文部・写真部\n倉庫\n無断で開けないこと\n鍵は職員室", Vector3(x + 0.49, y + 1.575, fz + 0.25), Vector3(0, 0, -1), 0.0011, Color(0.12, 0.12, 0.14), 64)
	# wing walls stepping down the slope either side
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			var x0 := x + sx * (1.5 + k * 0.55)
			var x1 := x + sx * (2.05 + k * 0.55)
			var h := 2.4 - k * 0.65
			_bx("tb_wing", conc, Vector3(minf(x0, x1), y - 0.2, fz + 0.1 - k * 0.1), Vector3(maxf(x0, x1), y + h, fz + 0.35 - k * 0.1), true)
	# a pallet with a tarp over stacked chairs, and a bucket
	_bx("tb_pallet", Mats.mat("wood_light"), Vector3(x + 1.7, y + 0.03, fz - 2.2), Vector3(x + 2.9, y + 0.15, fz - 1.0), true)
	_bx("tb_tarp", Mats.colored_fabric(Color(0.2, 0.36, 0.62)), Vector3(x + 1.75, y + 0.15, fz - 2.15), Vector3(x + 2.85, y + 1.0, fz - 1.05), true)
	B.add_box_mat("tb_tarp", Mats.colored_fabric(Color(0.2, 0.36, 0.62)), Vector3(x + 2.3, y + 0.6, fz - 2.16), Vector3(1.0, 0.9, 0.02), Basis(Vector3(1, 0, 0), 0.08))
	B.add_cylinder("steel_rust", Vector3(x - 1.9, y + 0.03, fz - 1.4), Vector3(x - 1.9, y + 0.33, fz - 1.4), 0.15, 0.13, 10, true)

# ------------------------------------------------------------------ bamboo
func _bamboo() -> int:
	var A := MeshAcc.new()
	var culm_a := Mats.solid_color(Color(0.4, 0.5, 0.26), 0.55)
	var culm_b := Mats.solid_color(Color(0.55, 0.56, 0.32), 0.6)
	var node_m := Mats.solid_color(Color(0.62, 0.6, 0.42), 0.6)
	var leaf_m := StandardMaterial3D.new()
	leaf_m.albedo_texture = Forest.leaf_tex("broad")
	leaf_m.albedo_color = Color(0.72, 0.86, 0.5)
	leaf_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_m.alpha_scissor_threshold = 0.4
	leaf_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_m.roughness = 0.8
	var n := 0
	var x := -139.0
	while x < -113.0:
		var z := 266.0
		while z < 301.5:
			var px := x + rng.randf_range(-0.4, 0.4)
			var pz := z + rng.randf_range(-0.4, 0.4)
			z += 0.9
			if rng.randf() > 0.55: continue
			if not _grove_ok(px, pz): continue
			var g := Terrain.hg(px, pz)
			var hgt := rng.randf_range(7.0, 12.5)
			var r := rng.randf_range(0.04, 0.075)
			var base := Vector3(px, g - 0.2, pz)
			var tip := base + Vector3(rng.randf_range(-0.6, 0.6), hgt, rng.randf_range(-1.4, 0.3))
			A.cyl(base, tip, r, culm_a if rng.randf() < 0.6 else culm_b, 5, false, r * 0.55)
			for k in 3:
				var t := (0.6 + k * 0.9) / hgt
				var q := base.lerp(tip, t)
				A.cyl(q, q + (tip - base).normalized() * 0.03, r * 1.25, node_m, 5, false)
			for k in 6:
				var t := rng.randf_range(0.5, 0.98)
				var c := base.lerp(tip, t)
				var u := rng.randf() * TAU
				var out := Vector3(cos(u), 0, sin(u))
				var side := Vector3(-sin(u), 0, cos(u))
				var w := rng.randf_range(0.7, 1.0)
				var root := c + out * 0.05 + Vector3(0, 0.25, 0)
				var end := c + out * (w * 1.6) - Vector3(0, 0.35, 0)
				A.card(root - side * w * 0.35, root + side * w * 0.35, end + side * w * 0.55, end - side * w * 0.55, (out + Vector3.UP).normalized(), leaf_m)
			n += 1
		x += 0.9
	add_child(A.build("Bamboo"))
	return n

func _grove_ok(x: float, z: float) -> bool:
	if School.near(x, z, 0.6): return false
	if x > -116.8 and z > 283.0: return false
	if absf(x - SX) < 2.0 and z < GATE_Z + 1.6: return false              # the stair and the path along the top
	if z > GATE_Z - 1.6 and z < GATE_Z + 1.6 and x > SX - 2.0: return false  # the path out through the gate
	if Vector2(x, z).distance_to(HOKORA) < 2.8: return false
	if x > HOKORA.x and x < SX and absf(z - HOKORA.y) < 1.6: return false    # keep the 祠 open to the path
	if absf(x - SH.x) < 3.6 and z < SH.z + 2.6: return false                 # the shelter's apron and roof
	if z < 268.0 and absf(x - SX) < 6.0: return false                         # the foot of the stair
	return true

# ------------------------------------------------------------------ lamps, markers
func _lamps() -> void:
	var spots := [[Vector3(-110.6, FY + 2.75, ROW[2] + 15.0), 8.0], [Vector3(SX + 1.5, LAND.z, 275.0), 11.0], [Vector3(SH.x + 1.8, SH.y + 2.3, SH.z - 0.2), 6.0], [Vector3(SX - 1.5, TOP.y, TOP.x + 2.0), 10.0]]
	for i in spots.size():
		var p: Vector3 = spots[i][0]
		if i == 1 or i == 3:
			B.add_cylinder("wood_dark", p + Vector3(0, -0.3, 0), p + Vector3(0, 3.4, 0), 0.08, 0.07, 8)
			B.add_box("wood_dark", p + Vector3(-0.3 if i == 1 else 0.3, 3.3, 0), Vector3(0.6, 0.06, 0.06))
			p += Vector3(-0.55 if i == 1 else 0.55, 3.15, 0)
		B.add_cylinder("metal_dark", p + Vector3(0, 0.12, 0), p, 0.16, 0.05, 10)
		B.add_box_mat("tb_bulb", Mats.emissive(Color(1.0, 0.86, 0.62), 1.4), p - Vector3(0, 0.06, 0), Vector3(0.08, 0.1, 0.08))
		var ol := OmniLight3D.new()
		ol.position = p - Vector3(0, 0.2, 0)
		ol.omni_range = spots[i][1]
		ol.light_color = Color(1.0, 0.86, 0.66)
		ol.light_energy = 0.9 if i != 1 else 1.5
		ol.set_meta("e", ol.light_energy)
		add_child(ol)
		_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = float(l.get_meta("e")) if dark else 0.0

func _markers() -> void:
	var defs := [
		["bushitsu", Vector3(-108.6, Y0, 322.0), -PI * 0.5],
		["take_kaidan", Vector3(SX, TOP.y, TOP.x + 1.2), 0.0],
		["boukugou", Vector3(SH.x, SH.y, 266.0), PI],
	]
	for df: Array in defs:
		var an := Anchor.new()
		an.anchor_name = df[0]
		an.position = df[1]
		an.rotation.y = df[2]
		an.name = "A_" + df[0]
		add_child(an)
	var z0: float = ROW[2]
	var ints := [
		["bushitsu_keiji", "부실동 게시판", Vector3(-110.9, Y0 + 1.4, 300.5)],
		["shashinbu_door", "사진부 부실 문", Vector3(-111.4, FY + 1.3, z0 + 17.5 - 1.0)],
		["tenmonbu_door", "천문부 부실 문", Vector3(-111.4, FY + 1.3, z0 + 22.5 - 1.0)],
		["old_sofa", "밖에 내놓은 낡은 소파", Vector3(-110.9, FY + 0.6, z0 + 28.8)],
		["engei_pots", "원예부 화분", Vector3(-109.3, Y0 + 0.5, z0 + 32.5)],
		["bushi_box", "문예부 부지 상자", Vector3(-110.8, FY + 0.8, z0 + 38.3)],
		["nishimon", "西門 쪽문", Vector3(-116.4, Terrain.hg(-116.7, GATE_Z) + 1.1, GATE_Z + 1.15)],
		["take_hokora", "대숲의 작은 祠", Vector3(HOKORA.x + 0.4, Terrain.hg(HOKORA.x, HOKORA.y) + 0.9, HOKORA.y)],
		["take_landing", "계단참의 낡은 외등", Vector3(SX + 1.0, LAND.z + 1.2, 275.0)],
		["boukugou_door", "방공호 문", Vector3(SH.x, SH.y + 1.3, SH.z + 0.1)],
		["boukugou_tarp", "방수포 덮인 의자 더미", Vector3(SH.x + 2.3, SH.y + 1.0, SH.z - 1.6)],
	]
	for it_d: Array in ints:
		var it := Interactable.new()
		it.id = it_d[0]
		it.label = it_d[1]
		it.position = it_d[2]
		it.name = "I_" + it_d[0]
		add_child(it)
