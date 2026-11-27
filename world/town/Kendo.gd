class_name Kendo
extends Node3D
## 旧県道 — the old prefectural road along the south end of あさぎり通り (z 135..145, x -120..160).
## North: the arcade apron (z 124..131), a coin car park and the 柳瀬写真館 corner; sidewalks both sides.
## A signalised zebra crossing on the arcade axis leads to the 商店街前 bus stop on the south sidewalk.
## Utility poles + wires on the south side, street lamps and guard rails on the north.

const WY := TownPlan.WALK_Y
const RY := TownPlan.ROAD_Y
const BY := TownPlan.PAD_Y - 0.1
const XW := -120.0
const XE := 160.0
const ZA := 124.0       # apron start (arcade slab ends here)
const ZN0 := 131.0      # north sidewalk back
const ZK1 := 135.0      # north kerb
const ZK2 := 145.0      # south kerb
const ZS1 := 149.0      # south sidewalk back
const ZC := 140.0       # centre line

var B: Kit.Batch
var body: StaticBody3D

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "KendoBody")
	_ground()
	_markings()
	_crossing()
	_parking()
	_bus_stop()
	_street()
	B.commit(self, "Kendo")
	_lamps()
	_cars()
	_markers()
	print("kendo built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _boxc(key: String, c: Color, mn: Vector3, mx: Vector3, collide := false, rough := 0.6, metal := 0.0) -> void:
	B.add_box_mat(key, Mats.solid_color(c, rough, metal), (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _paint(c: Vector3, size: Vector2, col := Color(0.92, 0.92, 0.88), y := RY) -> void:
	B.add_box_mat("paint_%s" % col.to_html(false), Mats.solid_color(col, 0.75), Vector3(c.x, y + 0.004, c.z), Vector3(size.x, 0.008, size.y))

func _kerb(x0: float, x1: float, z: float) -> void:
	B.add_box_mat("kerb", Mats.solid_color(Color(0.66, 0.65, 0.62), 0.7), Vector3((x0 + x1) * 0.5, (RY - 0.1 + WY) * 0.5, z), Vector3(x1 - x0, WY - RY + 0.1, 0.18))

func _label(text: String, p: Vector3, yaw: float, size := 0.004, col := Color(0.1, 0.1, 0.1), fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.position = p
	l.rotation.y = yaw
	l.double_sided = false
	add_child(l)
	return l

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

# ------------------------------------------------------------------ ground
func _ground() -> void:
	var asph := M.asphalt()
	var pave := M.paving()
	_slab(pave, "paving", -18.5, 18.5, ZA, ZN0, WY)         # arcade apron
	# north sidewalk, open where 停車場線 (Teishaba.gd) comes in from the north
	_slab(pave, "paving", XW, Teishaba.MOUTH_S[0], ZN0, ZK1, WY)
	_slab(pave, "paving", Teishaba.MOUTH_S[1], XE, ZN0, ZK1, WY)
	_slab(asph, "asphalt", Teishaba.MOUTH_S[0], Teishaba.MOUTH_S[1], ZN0 - 10.0, ZK1, RY)
	_slab(asph, "asphalt", XW, XE, ZK1, ZK2, RY)            # carriageway
	_slab(pave, "paving", XW, XE, ZK2, ZS1, WY)             # south sidewalk
	_kerb(XW, Teishaba.MOUTH_S[0], ZK1)
	_kerb(Teishaba.MOUTH_S[1], XE, ZK1)
	_kerb(XW, XE, ZK2)
	# grey paving joints every 0.9 m on the apron so it reads at scale
	var jm := Mats.solid_color(Color(0.44, 0.43, 0.41), 0.9)
	var z := ZA + 0.9
	while z < ZN0:
		B.add_box_mat("joint", jm, Vector3(0, WY + 0.002, z), Vector3(37.0, 0.004, 0.02))
		z += 0.9
	# dropped kerbs + tactile strips at the crossing
	for zz: float in [ZK1 - 0.5, ZK2 + 0.5]:
		_boxc("tactile_y", Color(0.85, 0.7, 0.15), Vector3(-2.0, WY, zz - 0.3), Vector3(2.0, WY + 0.012, zz + 0.3), false, 0.55)
	_boxc("tactile_y", Color(0.85, 0.7, 0.15), Vector3(-0.15, WY, ZA), Vector3(0.15, WY + 0.012, ZK1 - 0.8), false, 0.55)
	# block wall at the back of the south sidewalk (gaps for the lane south and behind the bus stop)
	var gaps := [[-62.0, -58.0], [-3.0, 3.0], [9.0, 20.0], [58.0, 62.0]] + Minamimachi.WALL_GAPS   # sorted west to east
	var x := XW
	var segs: Array = []
	var cur := XW
	for g: Array in gaps:
		segs.append([cur, g[0]])
		cur = g[1]
	segs.append([cur, XE])
	for s: Array in segs:
		var a: float = s[0]
		var b: float = s[1]
		if b - a < 0.5: continue
		B.add_box("concrete_old", Vector3((a + b) * 0.5, WY + 0.6, ZS1 + 0.08), Vector3(b - a, 1.2, 0.15))
		B.add_box("concrete", Vector3((a + b) * 0.5, WY + 1.23, ZS1 + 0.08), Vector3(b - a, 0.06, 0.19))
		Kit.add_box_collider(body, Vector3((a + b) * 0.5, WY + 0.6, ZS1 + 0.08), Vector3(b - a, 1.2, 0.15))
	x = x

func _markings() -> void:
	var white := Color(0.92, 0.92, 0.88)
	# dashed centre line (solid near the crossing), edge lines
	var x := XW + 1.0
	while x < XE - 3.0:
		if absf(x + 1.5) > 12.0:
			_paint(Vector3(x + 1.5, 0, ZC), Vector2(5.0, 0.15), white)
		x += 10.0
	_paint(Vector3(-8.0, 0, ZC), Vector2(9.0, 0.15), white)
	_paint(Vector3(8.0, 0, ZC), Vector2(9.0, 0.15), white)
	_paint(Vector3((XW + XE) * 0.5, 0, ZK1 + 0.4), Vector2(XE - XW - 2.0, 0.15), white)
	_paint(Vector3((XW + XE) * 0.5, 0, ZK2 - 0.4), Vector2(XE - XW - 2.0, 0.15), white)
	# stop lines: eastbound (north lane) stops west of the crossing, westbound east of it
	_paint(Vector3(-4.0, 0, (ZK1 + ZC) * 0.5), Vector2(0.45, ZC - ZK1 - 0.6), white)
	_paint(Vector3(4.0, 0, (ZC + ZK2) * 0.5), Vector2(0.45, ZK2 - ZC - 0.6), white)
	# advance diamond (crossing ahead) in each lane
	for d: Array in [[-22.0, (ZK1 + ZC) * 0.5], [22.0, (ZC + ZK2) * 0.5]]:
		var c := Vector3(d[0], RY + 0.004, d[1])
		B.add_box_mat("paint_" + white.to_html(false), Mats.solid_color(white, 0.75), c, Vector3(2.2, 0.008, 0.15), Basis(Vector3.UP, 0.42))
		B.add_box_mat("paint_" + white.to_html(false), Mats.solid_color(white, 0.75), c, Vector3(2.2, 0.008, 0.15), Basis(Vector3.UP, -0.42))

func _crossing() -> void:
	var z := ZK1 + 0.55
	while z + 0.45 <= ZK2 - 0.5:
		_paint(Vector3(0, 0, z + 0.225), Vector2(4.0, 0.45))
		z += 0.9
	# pedestrian signals on each side, vehicle signal arms over each approach lane
	_ped_signal(Vector3(-2.6, WY, ZK1 - 0.4), 1.0)
	_ped_signal(Vector3(2.6, WY, ZK2 + 0.4), -1.0)
	_ped_signal(Vector3(2.6, WY, ZK1 - 0.4), 1.0, false)
	_ped_signal(Vector3(-2.6, WY, ZK2 + 0.4), -1.0, false)
	_car_signal(Vector3(4.6, WY, ZK1 - 0.4), -1.0)
	_car_signal(Vector3(-4.6, WY, ZK2 + 0.4), 1.0)

func _ped_signal(p: Vector3, face_z: float, button := true) -> void:
	# face_z: +1 = heads face +z (looked at by people across the road to the south)… we want them to face across the road
	B.add_cylinder("steel_painted_green", p, p + Vector3(0, 3.0, 0), 0.07, 0.06, 10, true)
	Kit.add_box_collider(body, p + Vector3(0, 1.5, 0), Vector3(0.18, 3.0, 0.18))
	var hc := p + Vector3(0, 2.55, face_z * 0.2)
	B.add_box("metal_dark", hc, Vector3(0.36, 0.78, 0.22))
	var red := Color(0.25, 0.06, 0.05)
	B.add_box_mat("ped_red_off", Mats.solid_color(red, 0.4), hc + Vector3(0, 0.19, face_z * 0.115), Vector3(0.28, 0.3, 0.01))
	B.add_box_mat("ped_green_on", Mats.emissive(Color(0.2, 0.95, 0.75), 2.2), hc + Vector3(0, -0.19, face_z * 0.115), Vector3(0.28, 0.3, 0.01))
	if button:
		var bc := p + Vector3(0, 1.15, -face_z * 0.12)
		B.add_box("plastic_white", bc, Vector3(0.18, 0.28, 0.1))
		B.add_box_mat("ped_btn", Mats.solid_color(Color(0.9, 0.7, 0.1), 0.4), bc + Vector3(0, -0.04, -face_z * 0.055), Vector3(0.08, 0.06, 0.01))
		_label("おしてください", bc + Vector3(0, 0.08, -face_z * 0.052), 0.0 if face_z < 0 else PI, 0.0006, Color(0.1, 0.1, 0.15))

func _car_signal(p: Vector3, face_x: float) -> void:
	# pole on the kerb, arm out over the lane, horizontal 3-lamp head facing approaching traffic (along face_x)
	var arm_z := -1.0 if p.z > ZC else 1.0        # arm reaches toward the road
	B.add_cylinder("steel_painted_green", p, p + Vector3(0, 5.6, 0), 0.11, 0.09, 10, true)
	Kit.add_box_collider(body, p + Vector3(0, 2.0, 0), Vector3(0.26, 4.0, 0.26))
	var a0 := p + Vector3(0, 5.4, 0)
	var a1 := Vector3(p.x, WY + 5.4, ZC + (ZC - p.z) * -0.15)
	B.add_cylinder("steel_painted_green", a0, a1, 0.06, 0.05, 8, true)
	var hc := Vector3(p.x + face_x * 0.15, WY + 5.15, (a0.z + a1.z) * 0.5 + arm_z * 0.8)
	B.add_box("metal_dark", hc, Vector3(0.24, 0.38, 1.2))
	var lamps := [[-0.38, Color(0.2, 0.3, 0.28), false], [0.0, Color(0.35, 0.3, 0.1), false], [0.38, Color(1.0, 0.15, 0.08), true]]
	for l: Array in lamps:
		var lc := hc + Vector3(face_x * 0.125, 0, float(l[0]) * -face_x)
		if l[2]:
			B.add_cylinder_mat("sig_red_on", Mats.emissive(l[1], 2.5), lc, lc + Vector3(face_x * 0.01, 0, 0), 0.13, 0.13, 14, true)
		else:
			B.add_cylinder_mat("sig_off_" + (l[1] as Color).to_html(false), Mats.solid_color(l[1], 0.3), lc, lc + Vector3(face_x * 0.01, 0, 0), 0.13, 0.13, 14, true)
		B.add_box("metal_dark", lc + Vector3(face_x * 0.08, 0.13, 0), Vector3(0.16, 0.02, 0.3))

func _parking() -> void:
	# 24h coin car park in the gap west of the apron (overlay on the paving)
	var x0 := -15.6; var x1 := -4.9; var z0 := 120.3; var z1 := 130.8
	_boxc("parking_asph", Color(0.2, 0.2, 0.21), Vector3(x0, WY, z0), Vector3(x1, WY + 0.006, z1), false, 0.9)
	for k in 5:
		var bx := x0 + 0.3 + k * 2.5
		_paint(Vector3(bx, 0, z0 + 2.6), Vector2(0.1, 5.0), Color(0.92, 0.92, 0.88), WY + 0.003)
	_paint(Vector3((x0 + x1) * 0.5 - 0.6, 0, z0 + 5.1), Vector2(10.0, 0.1), Color(0.92, 0.92, 0.88), WY + 0.003)
	for k in 4:
		var cx := x0 + 1.55 + k * 2.5
		_flat_label(str(k + 1), Vector3(cx, WY + 0.016, z0 + 4.3), 0.0, 0.006)
		# wheel stop blocks
		_boxc("wheelstop", Color(0.75, 0.74, 0.7), Vector3(cx - 0.7, WY, z0 + 0.6), Vector3(cx - 0.2, WY + 0.1, z0 + 0.75))
		_boxc("wheelstop", Color(0.75, 0.74, 0.7), Vector3(cx + 0.2, WY, z0 + 0.6), Vector3(cx + 0.7, WY + 0.1, z0 + 0.75))
	# pay machine + sign tower at the entrance
	var mp := Vector3(-5.5, WY, 128.6)
	_boxc("paymachine", Color(0.85, 0.85, 0.82), mp + Vector3(-0.3, 0, -0.25), mp + Vector3(0.3, 1.45, 0.25), true, 0.4)
	B.add_box_mat("pay_screen", Mats.emissive(Color(0.5, 0.8, 0.95), 0.7), mp + Vector3(0.301, 1.1, 0), Vector3(0.01, 0.16, 0.24))
	_label("精算機", mp + Vector3(0.31, 1.3, 0), PI * 0.5, 0.0012)
	var sp := Vector3(-15.0, WY, 130.4)
	B.add_cylinder("metal_dark", sp, sp + Vector3(0, 3.6, 0), 0.06, 0.06, 8, true)
	Kit.add_box_collider(body, sp + Vector3(0, 1.8, 0), Vector3(0.16, 3.6, 0.16))
	_boxc("park_sign", Color(0.95, 0.8, 0.1), sp + Vector3(-0.6, 2.4, -0.04), sp + Vector3(0.6, 3.6, 0.04), false, 0.4)
	_boxc("park_p", Color(0.1, 0.25, 0.6), sp + Vector3(-0.45, 2.95, 0.04), sp + Vector3(0.45, 3.5, 0.045), false, 0.4)
	for f: float in [1.0, -1.0]:
		_label("P", sp + Vector3(0, 3.22, f * 0.05), 0.0 if f > 0 else PI, 0.006, Color(1, 1, 1), 96)
		_label("24時間\n30分 200円", sp + Vector3(0, 2.66, f * 0.045), 0.0 if f > 0 else PI, 0.0018, Color(0.1, 0.1, 0.12))
	# low chain fence on the arcade side
	Kit.railing(B, Vector3(x0, WY, z0 - 0.1), Vector3(x1, WY, z0 - 0.1), 0.6, "pipe")

func _bus_stop() -> void:
	# 商店街前 (朝霧山麓バス) — pole sign, small shelter with bench, timetable
	var sp := Vector3(10.8, WY, ZK2 + 0.6)
	B.add_box("concrete", sp + Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.5))
	B.add_cylinder("plastic_white", sp, sp + Vector3(0, 2.3, 0), 0.04, 0.04, 8, true)
	B.add_cylinder_mat("bus_sign", Mats.solid_color(Color(0.95, 0.95, 0.95), 0.4), sp + Vector3(0, 2.6, -0.02), sp + Vector3(0, 2.6, 0.02), 0.3, 0.3, 20, true)
	B.add_cylinder_mat("bus_ring2", Mats.solid_color(Color(0.55, 0.25, 0.15), 0.4), sp + Vector3(0, 2.6, -0.015), sp + Vector3(0, 2.6, 0.015), 0.33, 0.33, 20, true)
	for face: float in [-1.0, 1.0]:
		_label("商店街前\nしょうてんがいまえ", sp + Vector3(0, 2.62, face * 0.025), 0.0 if face > 0 else PI, 0.0019, Color(0.35, 0.15, 0.08))
		_label("朝霧山麓バス", sp + Vector3(0, 2.4, face * 0.025), 0.0 if face > 0 else PI, 0.0013, Color(0.35, 0.15, 0.08))
	_boxc("timetable", Color(0.97, 0.97, 0.95), sp + Vector3(-0.25, 1.1, -0.07), sp + Vector3(0.25, 1.8, -0.05))
	_label("朝霧山麓バス\n松里・山辺 方面\n 7 │ 12 48\n 8 │ 26\n 9 │ 06\n16 │ 18 52\n17 │ 40\n…", sp + Vector3(0, 1.48, -0.072), PI, 0.0011, Color(0.1, 0.1, 0.12))
	Kit.add_box_collider(body, sp + Vector3(0, 1.2, 0), Vector3(0.2, 2.4, 0.2))
	# shelter: two posts, a corrugated roof sloping back, a back panel and a bench
	var x0 := 12.0; var x1 := 17.0
	var zb := ZS1 - 0.35
	var zf := ZK2 + 1.1
	var top := WY + 2.4
	for px: float in [x0 + 0.15, x1 - 0.15]:
		B.add_box("steel_painted_green", Vector3(px, (WY + top) * 0.5, zb), Vector3(0.1, top - WY, 0.1))
		Kit.add_box_collider(body, Vector3(px, (WY + top) * 0.5, zb), Vector3(0.12, top - WY, 0.12))
		B.add_box("steel_painted_green", Vector3(px, top - 0.05, (zb + zf) * 0.5), Vector3(0.08, 0.08, zb - zf))
	B.add_box("sheet_metal_roof", Vector3((x0 + x1) * 0.5, top + 0.05, (zb + zf) * 0.5), Vector3(x1 - x0 + 0.2, 0.05, zb - zf + 0.3), Basis(Vector3.RIGHT, -0.06))
	B.add_box("glass_frosted", Vector3((x0 + x1) * 0.5, WY + 1.4, zb + 0.02), Vector3(x1 - x0 - 0.3, 1.6, 0.02))
	Kit.add_box_collider(body, Vector3((x0 + x1) * 0.5, WY + 1.2, zb), Vector3(x1 - x0, 2.2, 0.08))
	var seat := Mats.solid_color(Color(0.5, 0.34, 0.2), 0.6)
	var bp := Vector3(14.5, WY, zb - 0.45)
	for i in 3:
		B.add_box_mat("bench_wood", seat, bp + Vector3(0, 0.44, -0.12 + i * 0.13), Vector3(2.6, 0.04, 0.1))
	for sx: float in [-1.1, 1.1]:
		B.add_box("metal_dark", bp + Vector3(sx, 0.22, 0), Vector3(0.05, 0.44, 0.42))
	Kit.add_box_collider(body, bp + Vector3(0, 0.25, 0), Vector3(2.6, 0.5, 0.45))
	# a forgotten vinyl umbrella leaning on the bench (2026 only)
	var ug := Node3D.new()
	ug.name = "Umbrella2026"
	add_child(ug)
	var ub := Kit.Batch.new()
	var up := bp + Vector3(1.45, 0.0, 0.1)
	ub.add_cylinder("metal_dark", up, up + Vector3(-0.12, 0.85, 0.05), 0.008, 0.008, 5, false)
	ub.add_cylinder_mat("vinyl", Mats.solid_color(Color(0.9, 0.93, 0.95, 1.0), 0.15, 0.0), up + Vector3(-0.02, 0.15, 0.01), up + Vector3(-0.1, 0.75, 0.04), 0.07, 0.03, 10, true)
	ub.add_cylinder("plastic_white", up + Vector3(-0.12, 0.85, 0.05), up + Vector3(-0.16, 0.95, 0.07), 0.015, 0.015, 6, true)
	ub.commit(ug, "Umbrella")
	Game.era_tag(ug, "2026")
	# vending machine beside the shelter, facing the road
	Kit.vending_machine(self, Vector3(18.3, WY, ZS1 - 0.55), Vector3(0, 0, -1), true)
	Kit.add_box_collider(body, Vector3(18.3, WY + 0.95, ZS1 - 0.55), Vector3(1.0, 1.9, 0.75))

func _street() -> void:
	# utility poles along the south sidewalk, wires between them
	var pole_h := 9.5
	var prev: Array[Vector3] = []
	var x := XW + 5.0
	var k := 0
	while x <= XE - 5.0:
		var p := Vector3(x, WY, ZS1 - 0.35)
		if absf(x - 14.5) < 3.5: p.x += 4.5   # keep clear of the shelter
		Kit.utility_pole(B, p, pole_h, k % 3 == 1, PI * 0.5, body)
		var an := Kit.pole_wire_anchors(p, pole_h, PI * 0.5)
		if not prev.is_empty():
			for i in an.size():
				Kit.wire_to_batch(B, prev[i], an[i], 0.55 if i < 5 else 0.8, 0.014 if i < 5 else 0.02, 12)
		prev = an
		x += 30.0
		k += 1
	# guard rails along the north kerb (gaps: back-lane mouths, car park entrance, crossing, filling station) and the south kerb (gap: crossing, bus stop)
	for span: Array in [[XW + 2.0, -55.0], [-49.5, -16.5], [-3.2, -3.0], [3.0, 47.0], [52.5, 71.5], [Teishaba.MOUTH_S[1] + 0.5, XE - 2.0]]:
		if span[1] - span[0] > 1.0:
			Kit.railing(B, Vector3(span[0], WY, ZK1 - 0.3), Vector3(span[1], WY, ZK1 - 0.3), 0.8, "pipe")
	for span: Array in [[XW + 2.0, -3.0], [3.0, 9.5], [19.5, XE - 2.0]]:
		Kit.railing(B, Vector3(span[0], WY, ZK2 + 0.3), Vector3(span[1], WY, ZK2 + 0.3), 0.8, "pipe")
	# blue direction sign on the south side, facing north (seen from the crossing)
	var dp := Vector3(-14.0, WY, ZK2 + 0.55)
	B.add_cylinder("steel_painted_green", dp, dp + Vector3(0, 4.2, 0), 0.08, 0.07, 8, true)
	Kit.add_box_collider(body, dp + Vector3(0, 2.0, 0), Vector3(0.2, 4.0, 0.2))
	_boxc("dir_sign", Color(0.1, 0.25, 0.55), dp + Vector3(-1.4, 3.0, -0.12), dp + Vector3(1.4, 4.3, -0.08), false, 0.4)
	_label("← 山辺 5km        松里 8km →\n\n↑ 朝霧駅  あさぎり通り", dp + Vector3(0, 3.65, -0.125), PI, 0.0032, Color(0.97, 0.97, 0.97))
	# a route marker for the old prefectural road
	_label("県道 41", dp + Vector3(1.05, 3.1, -0.125), PI, 0.0022, Color(0.97, 0.97, 0.97))
	# post box on the north sidewalk at the arcade apron
	Kit.mailbox(B, Vector3(-3.6, WY, ZN0 + 0.6), Vector3(0, 0, 1), body)

func _lamps() -> void:
	var x := XW + 12.0
	while x < XE - 5.0:
		var lx := 70.0 if (x > 71.0 and x < 93.0) else x
		if absf(lx) > 6.0:
			Kit.street_lamp(self, Vector3(lx, WY, ZK1 - 0.6), 6.0, Vector3(0, 0, 1))
		x += 26.0

func _cars() -> void:
	# a kei car in bay 2 of the coin park, a van waiting at the westbound stop line
	Car.spawn(self, body, "kei", Color(0.7, 0.75, 0.8), Vector3(-15.6 + 1.55 + 2.5, WY, 122.6), -PI * 0.5)
	Car.spawn(self, body, "van", Color(0.92, 0.92, 0.9), Vector3(46.0, RY, (ZC + ZK2) * 0.5), PI)

func _markers() -> void:
	var defs := [
		["bus_stop", Vector3(14.5, WY, ZK2 + 1.4), PI],
		["kendo_crossing_n", Vector3(0.0, WY, ZK1 - 1.2), PI],
		["kendo_crossing_s", Vector3(0.0, WY, ZK2 + 1.2), 0.0],
		["arcade_apron", Vector3(0.0, WY, 127.0), PI],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var ints := [
		["kendo_bus_stop", "버스 시간표", Vector3(10.8, WY + 1.45, ZK2 + 0.45), "both"],
		["kendo_signal", "보행자 신호 버튼", Vector3(-2.6, WY + 1.15, ZK1 - 0.6), "both"],
		["kendo_vending", "자판기", Vector3(18.3, WY + 1.0, ZS1 - 1.0), "both"],
		["kendo_umbrella", "벤치에 기대 놓인 비닐우산", Vector3(15.9, WY + 0.6, ZS1 - 0.75), "2026"],
		["coin_parking", "코인 주차장", Vector3(-5.5, WY + 1.1, 128.0), "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
