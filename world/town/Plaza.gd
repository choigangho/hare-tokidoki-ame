class_name Plaza
extends Node3D
## 朝霧駅前広場 — station-front rotary south of the station (z -29..24).
## Station sidewalk with bus shelter, post box, phone box, vending machines and notice board; a one-way ring road
## around a stadium-shaped island (clock pole, trees, benches, a path straight from the station door to the
## arcade); taxi stand; zebra crossings; the 駅前通り leaves east and west along z 0..8.

const WY := TownPlan.WALK_Y
const RY := TownPlan.ROAD_Y
const BY := TownPlan.PAD_Y - 0.1
const X0 := -46.0
const X1 := 46.0
const ZS := -29.0         # station face
const ZN := -22.0         # station sidewalk kerb
const ZSL := 8.0          # south kerb
const ZSS := 14.0         # south sidewalk back
const IC := Vector3(0, 0, -8.0)   # island centre
const IA := 14.0          # island straight half-length
const IR := 6.5           # island end radius

var B: Kit.Batch
var body: StaticBody3D

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "PlazaBody")
	_ground()
	_island()
	_markings()
	_station_sidewalk()
	_bus_stop()
	_taxi_stand()
	_lamps()
	B.commit(self, "Plaza")
	_cars()
	_trees()
	_markers()
	print("plaza built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float, collide := true) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _kerb(a: Vector3, b: Vector3, top := WY, w := 0.18) -> void:
	# granite kerb strip between a and b (xz), top at `top`
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var l := d.length()
	if l < 0.01: return
	var bs := Basis(Vector3.UP, atan2(-d.z, d.x))
	var c := (a + b) * 0.5
	B.add_box_mat("kerb", Mats.solid_color(Color(0.66, 0.65, 0.62), 0.7), Vector3(c.x, (RY - 0.1 + top) * 0.5, c.z), Vector3(l + 0.02, top - RY + 0.1, w), bs)

func _paint(c: Vector3, size: Vector2, yaw := 0.0, col := Color(0.92, 0.92, 0.88)) -> void:
	B.add_box_mat("paint_%s" % col.to_html(false), Mats.solid_color(col, 0.75), Vector3(c.x, RY + 0.004, c.z), Vector3(size.x, 0.008, size.y), Basis(Vector3.UP, yaw))

func _flat_label(text: String, p: Vector3, yaw: float, size: float, col := Color(0.92, 0.92, 0.88)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = 96
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.position = p
	l.rotation = Vector3(-PI * 0.5, yaw, 0)
	l.rotation_order = EULER_ORDER_YXZ
	l.double_sided = false
	add_child(l)

func _label(text: String, p: Vector3, yaw: float, size := 0.004, col := Color(0.1, 0.1, 0.1), font_size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = font_size
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.position = p
	l.rotation.y = yaw
	l.double_sided = false
	add_child(l)
	return l

func _boxc(key: String, c: Color, mn: Vector3, mx: Vector3, collide := false, rough := 0.6, metal := 0.0) -> void:
	B.add_box_mat(key, Mats.solid_color(c, rough, metal), (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _bench(p: Vector3, yaw: float, w: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := Mats.solid_color(Color(0.5, 0.34, 0.2), 0.6)
	for i in 3:
		B.add_box_mat("bench_wood", seat, p + b * Vector3(0, 0.44, -0.12 + i * 0.13), Vector3(w, 0.04, 0.1), b)
	B.add_box_mat("bench_wood", seat, p + b * Vector3(0, 0.78, -0.27), Vector3(w, 0.14, 0.03), b)
	for sx: float in [-w * 0.4, w * 0.4]:
		B.add_box("metal_dark", p + b * Vector3(sx, 0.22, 0), Vector3(0.05, 0.44, 0.42), b)
		B.add_box("metal_dark", p + b * Vector3(sx, 0.6, -0.27), Vector3(0.05, 0.36, 0.04), b)
	Kit.add_box_collider(body, p + b * Vector3(0, 0.25, -0.05), Vector3(w, 0.5, 0.5), b)

# ------------------------------------------------------------------ ground
func _ground() -> void:
	var asph := M.asphalt()
	var pave := M.paving()
	# carriageway: whole rotary box + the 駅前通り stubs
	_slab(asph, "asphalt", X0, X1, ZN, ZSL, RY)
	# sidewalks (raised), kerbs on their road edges
	_slab(pave, "paving", X0, X1, ZS, ZN, WY)                  # station sidewalk
	_slab(pave, "paving", X0, -40.0, ZN, 0.0, WY)              # west side
	_slab(pave, "paving", 40.0, X1, ZN, 0.0, WY)               # east side
	_slab(pave, "paving", X0, X1, ZSL, ZSS, WY)                # south sidewalk
	_slab(pave, "paving", -10.0, 10.0, ZSS, 24.0, WY)          # forecourt toward the arcade
	_kerb(Vector3(X0, 0, ZN), Vector3(-40, 0, ZN)); _kerb(Vector3(-40, 0, ZN), Vector3(40, 0, ZN)); _kerb(Vector3(40, 0, ZN), Vector3(X1, 0, ZN))
	_kerb(Vector3(-40, 0, ZN), Vector3(-40, 0, 0)); _kerb(Vector3(40, 0, ZN), Vector3(40, 0, 0))
	_kerb(Vector3(X0, 0, 0), Vector3(-40, 0, 0)); _kerb(Vector3(40, 0, 0), Vector3(X1, 0, 0))
	_kerb(Vector3(X0, 0, ZSL), Vector3(X1, 0, ZSL))
	# kerb ramps at the crossings (dropped kerb): paint a lighter strip
	for z: float in [ZN + 0.4, ZSL - 0.4]:
		_boxc("tactile_y", Color(0.85, 0.7, 0.15), Vector3(-2.0, WY, z - 0.3), Vector3(2.0, WY + 0.01, z + 0.3), false, 0.55)
	# paving joints: thin darker lines every 0.6 m on the station sidewalk for scale
	var jm := Mats.solid_color(Color(0.43, 0.42, 0.4), 0.9)
	var z := ZS + 0.6
	while z < ZN - 0.1:
		B.add_box_mat("joint", jm, Vector3(0, WY + 0.002, z), Vector3(X1 - X0, 0.004, 0.02))
		z += 0.6
	# tactile guide line from the station door to the crossing and on to the arcade
	_boxc("tactile", Color(0.85, 0.7, 0.15), Vector3(-0.15, WY, ZS + 0.2), Vector3(0.15, WY + 0.012, ZN - 0.1), false, 0.55)
	_boxc("tactile", Color(0.85, 0.7, 0.15), Vector3(-0.15, WY, ZSL + 0.1), Vector3(0.15, WY + 0.012, 23.5), false, 0.55)

func _island_outline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var segs := 14
	for i in segs + 1:   # east cap: from north (-z) to south (+z)
		var a := -PI * 0.5 + PI * i / segs
		pts.append(IC + Vector3(IA + cos(a) * IR, 0, sin(a) * IR))
	for i in segs + 1:   # west cap
		var a := PI * 0.5 + PI * i / segs
		pts.append(IC + Vector3(-IA + cos(a) * IR, 0, sin(a) * IR))
	return pts

func _island() -> void:
	var pts := _island_outline()
	var n := pts.size()
	var soil_y := WY - 0.04
	var grass := Mats.mat("grass")
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		_kerb(a, b, WY, 0.2)
		B.add_tri_mat("island_grass", grass, IC + Vector3(0, soil_y, 0), a + Vector3(0, soil_y, 0), b + Vector3(0, soil_y, 0), Vector3.UP)
	# collision: centre box + end cylinders
	Kit.add_box_collider(body, IC + Vector3(0, (BY + WY) * 0.5, 0), Vector3(IA * 2.0, WY - BY, IR * 2.0))
	for sx: float in [-IA, IA]:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = IR
		cy.height = WY - BY
		cs.shape = cy
		cs.position = IC + Vector3(sx, (BY + WY) * 0.5, 0)
		body.add_child(cs)
	# path across the island on the station axis, with benches
	_boxc("island_path", Color(0.6, 0.58, 0.55), Vector3(-1.6, BY, IC.z - IR - 0.1), Vector3(1.6, WY + 0.01, IC.z + IR + 0.1), true, 0.85)
	for sz: float in [-3.6, 2.4]:
		_bench(Vector3(-2.3, WY, IC.z + sz), -PI * 0.5, 1.8)
		_bench(Vector3(2.3, WY, IC.z + sz), PI * 0.5, 1.8)
	# clock pole
	var cp := IC + Vector3(-7.0, WY, -1.5)
	B.add_cylinder("steel_painted_green", cp, cp + Vector3(0, 3.6, 0), 0.08, 0.07, 10, true)
	B.add_cylinder("steel_painted_green", cp, cp + Vector3(0, 0.35, 0), 0.16, 0.12, 10, true)
	for face: float in [-1.0, 1.0]:
		var fc := cp + Vector3(0, 3.85, face * 0.09)
		B.add_cylinder("steel_painted_green", cp + Vector3(0, 3.85, 0), fc + Vector3(0, 0, face * 0.02), 0.34, 0.34, 20, true)
		B.add_cylinder_mat("clock_face", Mats.solid_color(Color(0.96, 0.95, 0.9), 0.4), fc + Vector3(0, 0, face * 0.02), fc + Vector3(0, 0, face * 0.03), 0.3, 0.3, 20, true)
		var hz := fc.z + face * 0.035
		# hands at 3:40
		B.add_box("metal_dark", Vector3(cp.x + 0.09, cp.y + 3.85 + 0.03, hz), Vector3(0.18, 0.025, 0.006), Basis(Vector3.BACK, deg_to_rad(-20)))
		B.add_box("metal_dark", Vector3(cp.x - 0.1, cp.y + 3.85 + 0.09, hz), Vector3(0.24, 0.018, 0.006), Basis(Vector3.BACK, deg_to_rad(-60)))
	Kit.add_box_collider(body, cp + Vector3(0, 1.8, 0), Vector3(0.25, 3.6, 0.25))
	# monument stone: 朝霧の里 (town name plate)
	var ms := IC + Vector3(7.5, WY, 1.8)
	_boxc("granite", Color(0.42, 0.42, 0.42), ms + Vector3(-0.9, 0, -0.35), ms + Vector3(0.9, 0.35, 0.35), true, 0.5)
	_boxc("granite", Color(0.32, 0.33, 0.33), ms + Vector3(-0.7, 0.35, -0.2), ms + Vector3(0.7, 1.25, 0.2), true, 0.35)
	_label("朝霧の里", ms + Vector3(0, 0.86, 0.205), 0.0, 0.006, Color(0.85, 0.8, 0.6), 72)
	# clipped azalea mounds around the caps (stacked cylinders read as rounded shrubs)
	var leaf := Mats.mat("leaf_green")
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			var a := PI * 0.5 - PI * (k + 0.5) / 7.0
			var hp := IC + Vector3(sx * (IA + cos(a) * (IR - 0.8)), WY - 0.04, sin(a) * (IR - 0.8))
			var r := 0.55 + 0.08 * ((k * 3) % 4)
			B.add_cylinder_mat("shrub", leaf, hp, hp + Vector3(0, 0.42, 0), r, r * 1.02, 12, true)
			B.add_cylinder_mat("shrub", leaf, hp + Vector3(0, 0.42, 0), hp + Vector3(0, 0.62, 0), r * 1.0, r * 0.7, 12, true)
			B.add_cylinder_mat("shrub", leaf, hp + Vector3(0, 0.62, 0), hp + Vector3(0, 0.7, 0), r * 0.7, r * 0.35, 12, true)
	# flower bed in front of the clock
	for k in 18:
		var fx := cp.x - 2.0 + (k % 6) * 0.7
		var fz := cp.z + 1.2 + (k / 6) * 0.45
		var c: Color = [Color(0.85, 0.25, 0.3), Color(0.95, 0.85, 0.3), Color(0.92, 0.92, 0.95)][k % 3]
		_boxc("flower_%d" % (k % 3), c, Vector3(fx - 0.15, WY, fz - 0.15), Vector3(fx + 0.15, WY + 0.22, fz + 0.15), false, 0.8)

func _markings() -> void:
	var white := Color(0.92, 0.92, 0.88)
	# zebra crossings on the station axis (bars run with traffic, spaced across the walk)
	for span: Array in [[ZN, IC.z - IR], [IC.z + IR, ZSL]]:
		var z0: float = span[0] + 0.35
		var z1: float = span[1] - 0.35
		var z := z0
		while z + 0.45 <= z1:
			_paint(Vector3(0, 0, z + 0.225), Vector2(4.0, 0.45))
			z += 0.9
	# stop lines before the crossings (one-way ring, clockwise for left-hand traffic: north lane eastbound, south lane westbound)
	_paint(Vector3(-3.2, 0, (ZN + IC.z - IR) * 0.5), Vector2(0.3, absf(ZN - (IC.z - IR)) - 0.2))
	_paint(Vector3(3.2, 0, (IC.z + IR + ZSL) * 0.5), Vector2(0.3, absf(ZSL - (IC.z + IR)) - 0.2))
	# edge lines along kerbs
	_paint(Vector3(0, 0, ZN + 0.35), Vector2(80.0, 0.15))
	_paint(Vector3(0, 0, ZSL - 0.35), Vector2(90.0, 0.15))
	# south lane: dashed centre line where the 駅前通り runs through
	var x := X0 + 1.0
	while x < X1 - 3.0:
		if absf(x) > 4.0:
			_paint(Vector3(x + 1.5, 0, 3.6), Vector2(3.0, 0.15))
		x += 6.0
	# bus bay box + stencil
	var bx0 := -36.0; var bx1 := -22.0; var bz := ZN + 2.6
	_paint(Vector3((bx0 + bx1) * 0.5, 0, bz), Vector2(bx1 - bx0, 0.15), 0.0, Color(0.9, 0.75, 0.2))
	_paint(Vector3(bx0, 0, (ZN + bz) * 0.5), Vector2(0.15, bz - ZN), 0.0, Color(0.9, 0.75, 0.2))
	_paint(Vector3(bx1, 0, (ZN + bz) * 0.5), Vector2(0.15, bz - ZN), 0.0, Color(0.9, 0.75, 0.2))
	_flat_label("バス", Vector3(-29.0, RY + 0.012, ZN + 1.3), -PI * 0.5, 0.012, Color(0.9, 0.75, 0.2))
	# taxi bays
	for k in 3:
		var tx := 17.0 + k * 5.6
		_paint(Vector3(tx, 0, ZN + 1.25), Vector2(0.12, 2.5))
	_paint(Vector3(17.0 + 5.6, 0, ZN + 2.5), Vector2(11.2, 0.12))
	_flat_label("タクシー", Vector3(22.6, RY + 0.012, ZN + 1.3), -PI * 0.5, 0.009)
	# arrows for the ring direction
	_flat_label("→", Vector3(-10.0, RY + 0.012, (ZN + IC.z - IR) * 0.5), 0.0, 0.03)
	_flat_label("←", Vector3(10.0, RY + 0.012, (IC.z + IR + ZSL) * 0.5 - 1.5), 0.0, 0.03)

func _station_sidewalk() -> void:
	# post box (round-top style replaced by the kit's square box) + phone box at the west end
	Kit.mailbox(B, Vector3(-34.5, WY, ZS + 1.4), Vector3(0, 0, 1), body)
	var pb := Node3D.new()
	pb.name = "PhoneBox"
	pb.add_to_group("era_2026")
	add_child(pb)
	var pc := Vector3(-37.2, WY, ZS + 1.3)
	var frame := Mats.solid_color(Color(0.2, 0.45, 0.35), 0.4, 0.3)
	var pbB := Kit.Batch.new()
	for cx: float in [-0.45, 0.45]:
		for cz: float in [-0.45, 0.45]:
			pbB.add_box_mat("pb_frame", frame, pc + Vector3(cx, 1.1, cz), Vector3(0.06, 2.2, 0.06))
	pbB.add_box_mat("pb_frame", frame, pc + Vector3(0, 2.25, 0), Vector3(1.02, 0.12, 1.02))
	pbB.add_box_mat("pb_frame", frame, pc + Vector3(0, 0.05, 0), Vector3(0.96, 0.1, 0.96))
	for s: Array in [[Vector3(0, 1.2, -0.45), Vector3(0.9, 1.9, 0.02)], [Vector3(-0.45, 1.2, 0), Vector3(0.02, 1.9, 0.9)], [Vector3(0.45, 1.2, 0), Vector3(0.02, 1.9, 0.9)]]:
		pbB.add_box("glass_clear", pc + s[0], s[1])
	pbB.add_box_mat("pb_phone", Mats.solid_color(Color(0.25, 0.6, 0.35), 0.4), pc + Vector3(0, 1.25, -0.38), Vector3(0.24, 0.34, 0.14))
	pbB.add_box_mat("pb_shelf", Mats.solid_color(Color(0.7, 0.7, 0.7), 0.5), pc + Vector3(0, 0.95, -0.33), Vector3(0.5, 0.03, 0.2))
	pbB.add_box_mat("pb_sign", Mats.emissive(Color(0.95, 0.95, 0.9), 0.6), pc + Vector3(0, 2.15, 0.455), Vector3(0.7, 0.14, 0.01))
	pbB.commit(pb, "PhoneBox")
	var pl := Label3D.new()
	pl.text = "公衆電話"
	pl.font = Kit._sign_font()
	pl.font_size = 64
	pl.pixel_size = 0.0022
	pl.modulate = Color(0.1, 0.3, 0.2)
	pl.outline_size = 0
	pl.position = pc + Vector3(0, 2.15, 0.462)
	pb.add_child(pl)
	var pbody := Kit.make_body(pb, "metal", "PhoneBody")
	Kit.add_box_collider(pbody, pc + Vector3(0, 1.1, 0), Vector3(1.0, 2.2, 1.0))
	# vending machines against the station wall east of the entrance
	for vx: float in [7.2, 8.45]:
		Kit.vending_machine(self, Vector3(vx, WY, ZS + 0.42), Vector3(0, 0, 1))
	_boxc("recycle_bin", Color(0.2, 0.35, 0.6), Vector3(9.3, WY, ZS + 0.15), Vector3(9.75, WY + 0.95, ZS + 0.6), true, 0.4)
	# notice board on the station front (x 22.6..25.8)
	var nb0 := 22.6; var nb1 := 25.8; var nz := ZS + 0.17
	_boxc("board_frame", Color(0.36, 0.25, 0.15), Vector3(nb0, WY + 0.9, nz), Vector3(nb1, WY + 2.3, nz + 0.1), false, 0.6)
	_boxc("board_cork", Color(0.62, 0.48, 0.32), Vector3(nb0 + 0.08, WY + 0.98, nz + 0.1), Vector3(nb1 - 0.08, WY + 2.22, nz + 0.11), false, 0.9)
	_boxc("board_roof", Color(0.36, 0.25, 0.15), Vector3(nb0 - 0.1, WY + 2.3, nz), Vector3(nb1 + 0.1, WY + 2.4, nz + 0.32))
	var posters := [
		["秋祭り\n朝霧神社", Color(0.95, 0.85, 0.75)], ["さがしています\n三毛猫", Color(0.97, 0.97, 0.95)],
		["バス時刻\n改正のお知らせ", Color(0.85, 0.92, 0.97)], ["写真展\n町の四季", Color(0.92, 0.95, 0.88)],
		["献血に\nご協力を", Color(0.98, 0.9, 0.9)]]
	for k in posters.size():
		var px := nb0 + 0.35 + k * 0.62
		var py := WY + 1.25 + (0.35 if k % 2 == 0 else 0.0)
		_boxc("poster_%d" % k, posters[k][1], Vector3(px - 0.24, py, nz + 0.11), Vector3(px + 0.24, py + 0.62, nz + 0.115))
		_label(posters[k][0], Vector3(px, py + 0.42, nz + 0.118), 0.0, 0.0016, Color(0.15, 0.15, 0.18), 64)
	_label("お知らせ", Vector3((nb0 + nb1) * 0.5, WY + 2.33, nz + 0.33), 0.0, 0.003, Color(0.95, 0.92, 0.85))
	# planters along the facade and bollards at the door
	for px: float in [-11.0, -6.5, 12.0, 16.5]:
		Kit.planter(B, Vector3(px, WY, ZS + 0.6), 1.4, 0.5)
		Kit.add_box_collider(body, Vector3(px, WY + 0.3, ZS + 0.6), Vector3(1.4, 0.6, 0.5))
	for bxp: float in [-5.5, -3.0, 3.0, 5.5]:
		B.add_cylinder("steel_painted_green", Vector3(bxp, WY, ZN + 0.6), Vector3(bxp, WY + 0.8, ZN + 0.6), 0.06, 0.06, 8, true)

func _bus_stop() -> void:
	var x0 := -33.0; var x1 := -25.0
	var zb := ZS + 1.0          # back panel
	var zf := ZN - 0.6          # roof front edge
	var top := WY + 2.45
	var frame := "aluminium"
	for px: float in [x0 + 0.2, x1 - 0.2]:
		B.add_box(frame, Vector3(px, (WY + top) * 0.5, zb + 0.1), Vector3(0.1, top - WY, 0.1))
		Kit.add_box_collider(body, Vector3(px, (WY + top) * 0.5, zb + 0.1), Vector3(0.12, top - WY, 0.12))
	# cantilever roof (slight slope back), back glass, end glass
	B.add_box_mat("shelter_roof", Mats.solid_color(Color(0.75, 0.77, 0.78), 0.35, 0.5), Vector3((x0 + x1) * 0.5, top, (zb + zf) * 0.5), Vector3(x1 - x0, 0.1, zf - zb + 0.3), Basis(Vector3.RIGHT, -0.04))
	B.add_box("glass_clear", Vector3((x0 + x1) * 0.5, WY + 1.3, zb), Vector3(x1 - x0 - 0.4, 1.9, 0.02))
	Kit.add_box_collider(body, Vector3((x0 + x1) * 0.5, WY + 1.2, zb), Vector3(x1 - x0, 2.2, 0.08))
	B.add_box("glass_clear", Vector3(x0 + 0.2, WY + 1.3, zb + 1.0), Vector3(0.02, 1.9, 1.8))
	_bench(Vector3((x0 + x1) * 0.5 - 1.5, WY, zb + 0.55), 0.0, 3.2)
	# advertising panel at the east end (lit)
	B.add_box_mat("ad_frame", Mats.solid_color(Color(0.3, 0.3, 0.32), 0.4, 0.5), Vector3(x1 - 0.2, WY + 1.3, zb + 0.9), Vector3(0.12, 1.8, 1.25))
	B.add_box_mat("ad_glow", Mats.emissive(Color(0.95, 0.9, 0.78), 0.9), Vector3(x1 - 0.13, WY + 1.35, zb + 0.9), Vector3(0.01, 1.5, 1.0))
	_label("朝霧の\n秋を撮る", Vector3(x1 - 0.12, WY + 1.5, zb + 0.9), PI * 0.5, 0.003, Color(0.35, 0.2, 0.1))
	# bus stop pole with round sign + timetable
	var sp := Vector3(x1 + 1.2, WY, ZN + 0.55)
	B.add_box("concrete", sp + Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.5))
	B.add_cylinder("plastic_white", sp, sp + Vector3(0, 2.3, 0), 0.04, 0.04, 8, true)
	B.add_cylinder_mat("bus_sign", Mats.solid_color(Color(0.95, 0.95, 0.95), 0.4), sp + Vector3(0, 2.6, -0.02), sp + Vector3(0, 2.6, 0.02), 0.3, 0.3, 20, true)
	B.add_cylinder_mat("bus_ring", Mats.solid_color(Color(0.15, 0.45, 0.25), 0.4), sp + Vector3(0, 2.6, -0.015), sp + Vector3(0, 2.6, 0.015), 0.33, 0.33, 20, true)
	for face: float in [-1.0, 1.0]:
		_label("朝霧駅前\nあさぎりえきまえ", sp + Vector3(0, 2.6, face * 0.025), 0.0 if face > 0 else PI, 0.0019, Color(0.1, 0.25, 0.15))
	_boxc("timetable", Color(0.97, 0.97, 0.95), sp + Vector3(-0.25, 1.1, 0.05), sp + Vector3(0.25, 1.8, 0.07))
	_label("朝霧交通バス\n汐見台・山辺 方面\n 7 │ 05 35\n 8 │ 10 50\n 9 │ 30\n…", sp + Vector3(0, 1.48, 0.072), 0.0, 0.0011, Color(0.1, 0.1, 0.12))
	Kit.add_box_collider(body, sp + Vector3(0, 1.2, 0), Vector3(0.2, 2.4, 0.2))

func _taxi_stand() -> void:
	var sp := Vector3(29.4, WY, ZN + 0.55)
	B.add_cylinder("metal_dark", sp, sp + Vector3(0, 2.5, 0), 0.04, 0.04, 8, true)
	_boxc("taxi_sign", Color(0.12, 0.2, 0.45), sp + Vector3(-0.45, 2.1, -0.03), sp + Vector3(0.45, 2.7, 0.03), false, 0.4)
	for face: float in [-1.0, 1.0]:
		_label("タクシー\nのりば", sp + Vector3(0, 2.4, face * 0.032), 0.0 if face > 0 else PI, 0.0028, Color(0.97, 0.97, 0.95))
	Kit.add_box_collider(body, sp + Vector3(0, 1.25, 0), Vector3(0.15, 2.5, 0.15))
	# waiting line rail
	Kit.railing(B, Vector3(18.0, WY, ZN + 0.5), Vector3(28.6, WY, ZN + 0.5), 0.9, "pipe")

func _lamps() -> void:
	for p: Vector3 in [Vector3(-42.5, WY, ZN + 0.5), Vector3(42.5, WY, ZN + 0.5), Vector3(-30, WY, ZSL + 0.5), Vector3(-12, WY, ZSL + 0.5), Vector3(12, WY, ZSL + 0.5), Vector3(30, WY, ZSL + 0.5)]:
		Kit.street_lamp(self, p, 5.4, Vector3(0, 0, -1) if p.z > 0 else Vector3(0, 0, 1))
	for p: Vector3 in [IC + Vector3(-IA, WY, 0), IC + Vector3(IA, WY, 0)]:
		Kit.street_lamp(self, p, 6.0, Vector3(0, 0, 1))

func _cars() -> void:
	# two taxis queued in the bay facing east (the ring direction), front one at the sign; a kei van parked on the westbound side of the 駅前通り
	Car.spawn(self, body, "sedan", Color(0.95, 0.9, 0.72), Vector3(20.0, RY, ZN + 1.25), 0.0, true)
	Car.spawn(self, body, "sedan", Color(0.95, 0.9, 0.72), Vector3(25.6, RY, ZN + 1.25), 0.0, true)
	Car.spawn(self, body, "kei", Color(0.92, 0.92, 0.9), Vector3(36.0, RY, ZSL - 1.3), PI)

func _trees() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	var spots := [IC + Vector3(-11.5, WY, 0.0), IC + Vector3(11.5, WY, -0.5), IC + Vector3(4.0, WY, -3.5)]
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := 0.55 + 0.08 * i
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(s, s, s)), spots[i]))
		mm.set_instance_custom_data(i, Color(0.3 + 0.2 * i, 0.5, 0.9, 0.4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	for p: Vector3 in spots:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.25
		cy.height = 3.0
		cs.shape = cy
		cs.position = p + Vector3(0, 1.5, 0)
		body.add_child(cs)

func _markers() -> void:
	var defs := [
		["plaza", Vector3(0.0, WY, ZN - 2.0), PI],
		["post_box", Vector3(-34.5, WY, ZS + 2.9), 0.0],
		["board", Vector3(24.2, WY, ZS + 1.6), 0.0],
		["bus_stop_station", Vector3(-29.0, WY, ZN - 1.0), PI],
		["rotary_island", Vector3(0.0, WY, IC.z), PI],
		["arcade_entrance", Vector3(0.0, WY, 18.0), PI],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var ints := [
		["post_box", "우체통", Vector3(-34.5, WY + 1.0, ZS + 1.6)],
		["station_board", "게시판 보기", Vector3(24.2, WY + 1.6, ZS + 0.2)],
		["vending", "자판기", Vector3(7.8, WY + 1.0, ZS + 1.0)],
		["bus_stop", "버스 시간표", Vector3(-23.8, WY + 1.4, ZN + 0.65)],
		["clock_pole", "시계탑", IC + Vector3(-7.0, WY + 1.5, -1.5)],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.name = "I_" + d[0]
		add_child(it)
