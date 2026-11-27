class_name Nishikoji
extends Node3D
## 西小路 + ほたる横丁 — the west back lane and the quiet residential alley.
## The lane runs north-south from the 駅前通り west lane mouth (z 22) to the 県道 (z 131), stepping west at
## z 99..103. ほたる横丁 continues the arcade's west alley (through the service-lane wall gap) out to the lane:
## a coin laundry, a second-hand bookshop, a dagashi shop, houses. Along the lane: a wooden apartment, a tofu
## shop, a barber, a 地蔵堂 in a gap between houses, and the 朝霧西児童公園 (swings, slide, sandbox, toilet, clock).

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const PY := TownPlan.PAD_Y
const AZ0 := 22.0
const JOG0 := 99.0
const JOG1 := 103.0
const AZ1 := 131.0
const AW0 := -50.5     # lane A (north) x span
const AW1 := -46.0
const BW0 := -54.5     # lane B (south) x span
const BW1 := -50.0
const HZ0 := 93.5      # ほたる横丁 z span
const HZ1 := 96.5
const HX1 := -18.66
const JZ := 66.0       # 地蔵堂 gap in the west row, z 66..70
const PK := [-49.6, -32.0, 104.0, 121.5]   # park x0, x1, z0, z1

var B: Kit.Batch
var body: StaticBody3D
var rows: Array[ShopRow] = []
var _lit: Array[OmniLight3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "NishikojiBody")
	_ground()
	_lane_rows()
	_alley()
	_jizo(Vector3(-52.6, WY, JZ + 2.0))
	_park()
	_street_things()
	_yards()
	B.commit(self, "Nishikoji")
	_markers()
	Game.scene_changed.connect(_on_scene)
	print("nishikoji built in %d ms" % (Time.get_ticks_msec() - t0))

func _e(w: float, name: String, kind: String, style := "modern", bg := Color(0.92, 0.9, 0.84), fg := Color(0.15, 0.12, 0.1), vert := "", extra := "", floors := 2, more := {}) -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": style, "bg": bg, "fg": fg, "vert": vert, "extra": extra, "floors": floors}
	d.merge(more, true)
	return d

# ------------------------------------------------------------------ ground
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _ground() -> void:
	var asph := M.asphalt()
	_slab(asph, "lane", AW0, AW1, AZ0, JOG1, WY)
	_slab(asph, "lane", BW0, AW0, JOG0, JOG1, WY)
	_slab(asph, "lane", BW0, BW1, JOG1, AZ1, WY)
	var gm := Mats.solid_color(Color(0.62, 0.61, 0.58), 0.85)
	var grate := Mats.solid_color(Color(0.18, 0.18, 0.19), 0.5, 0.6)
	for g: Array in [[AW0 + 0.2, AZ0, JOG0], [AW1 - 0.2, AZ0, JOG1], [BW0 + 0.2, JOG0, AZ1], [BW1 - 0.2, JOG1, AZ1]]:
		var gx: float = g[0]
		var z0: float = g[1]
		var z1: float = g[2]
		B.add_box_mat("gutter", gm, Vector3(gx, WY + 0.004, (z0 + z1) * 0.5), Vector3(0.36, 0.008, z1 - z0))
		var z := z0 + 2.0
		while z < z1 - 0.6:
			B.add_box_mat("grate", grate, Vector3(gx, WY + 0.009, z), Vector3(0.3, 0.004, 0.6))
			z += 4.0
	_flat_label("止まれ", Vector3((BW0 + BW1) * 0.5, WY + 0.012, AZ1 - 2.2), 0.0, 0.009)
	B.add_box_mat("paint_w", Mats.solid_color(Color(0.92, 0.92, 0.88), 0.75), Vector3((BW0 + BW1) * 0.5, WY + 0.006, AZ1 - 1.0), Vector3(BW1 - BW0 - 0.8, 0.008, 0.3))
	# "スクールゾーン" paint on lane A — the lane is the way to the elementary school
	B.add_box_mat("paint_green", Mats.solid_color(Color(0.35, 0.6, 0.38), 0.8), Vector3(AW1 - 0.75, WY + 0.005, 60.0), Vector3(0.9, 0.008, 24.0))
	_flat_label("通学路", Vector3((AW0 + AW1) * 0.5, WY + 0.012, 44.0), 0.0, 0.008)
	# ほたる横丁: washed concrete paving with a narrow open channel along its south edge
	_slab(Mats.solid_color(Color(0.66, 0.64, 0.6), 0.9), "alley_conc", AW1, HX1, HZ0, HZ1, WY)
	var x := AW1 + 1.0
	var jm := Mats.solid_color(Color(0.5, 0.49, 0.46), 0.95)
	while x < HX1:
		B.add_box_mat("alley_joint", jm, Vector3(x, WY + 0.003, (HZ0 + HZ1) * 0.5), Vector3(0.025, 0.006, HZ1 - HZ0))
		x += 1.8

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

func _label(text: String, p: Vector3, facing: Vector3, size: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = p
	l.basis = Kit.facing_basis(facing)
	add_child(l)
	return l

func _light(p: Vector3, rng: float, col: Color) -> void:
	var ol := OmniLight3D.new()
	ol.position = p
	ol.omni_range = rng
	ol.light_color = col
	ol.light_energy = 0.0
	ol.visible = false
	add_child(ol)
	_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = 1.2 if dark else 0.0

# ------------------------------------------------------------------ buildings along the lane
func _lane_rows() -> void:
	# west side faces east (oz +1), east side faces west (oz -1); "x" arguments are z here
	var wa := ShopRow.new(B, body, self, AW0, 1.0, 8.0, 113, true)
	wa.build(AZ0, JZ, [
		_e(8.0, "大西", "house"),
		_e(12.0, "若葉荘", "office", "machiya", Color("d8ccb0"), Color("4a3a28"), "", "", 2, {"upper": "空室あり", "facade": "wood_weathered"}),
		_e(6.0, "とうふ 山根", "open", "machiya", Color("f2eee2"), Color("1e2e4e"), "とうふ", ""),
		_e(8.0, "長谷川", "house"),
		_e(5.5, "理容 ヒロセ", "glass", "modern", Color("f4f4f0"), Color("23336a"), "", "plants"),
	])
	wa.build(JZ + 4.0, JOG0, [
		_e(8.0, "石田", "house"),
		_e(9.0, "", "lot"),
		_e(8.0, "菊池", "house"),
	])
	var wb := ShopRow.new(B, body, self, BW0, 1.0, 8.0, 127, true)
	wb.build(JOG1, AZ1, [
		_e(6.5, "サイクル 坂井", "open", "modern", Color("e0e4ea"), Color("1a4a2a"), "", "bikes"),
		_e(8.0, "内田", "house"),
		_e(8.0, "古川", "house"),
		_e(5.5, "", "vacant"),
	])
	var ea := ShopRow.new(B, body, self, AW1, -1.0, 8.0, 131, true)
	ea.build(AZ0 + 2.5, HZ0, [
		_e(8.0, "千葉", "house"),
		_e(9.0, "あさぎり歯科", "office", "modern", Color("f2f6f8"), Color("2a6a8a"), "", "", 1, {"facade": "plaster_white"}),
		_e(8.0, "松尾", "house"),
		_e(7.0, "朝霧新聞店", "open", "modern", Color("e8e6de"), Color("2a2a30"), "", "bikes"),
		_e(8.0, "堀", "house"),
		_e(8.5, "", "lot"),
		_e(8.0, "安田", "house"),
	])
	var eb := ShopRow.new(B, body, self, BW1, -1.0, 8.0, 137, true)
	eb.build(PK[3] + 0.5, AZ1, [_e(9.0, "三浦", "house")])
	rows = [wa, wb, ea, eb]

# ------------------------------------------------------------------ ほたる横丁
func _alley() -> void:
	var n := ShopRow.new(B, body, self, HZ0, 1.0, 7.0, 149)     # north side, faces south
	n.build(AW1 + 0.4, HX1 - 0.3, [
		_e(6.0, "コインランドリー ほたる", "glass", "modern", Color("e6f0f6"), Color("1e4a6e"), "", "", 1),
		_e(7.5, "井上", "house"),
		_e(5.0, "古本 しおり堂", "glass", "machiya", Color("d8ccb0"), Color("3a2a18"), "古本", "books", 2),
		_e(8.0, "藤井", "house"),
	])
	var s := ShopRow.new(B, body, self, HZ1, -1.0, 7.0, 151)    # south side, faces north
	s.build(AW1 + 0.4, HX1 - 0.3, [
		_e(8.0, "吉川", "house"),
		_e(5.0, "だがし みやた", "open", "machiya", Color("f4e4b0"), Color("8a2a10"), "だがし", "toys", 1),
		_e(7.5, "坂本", "house"),
		_e(6.5, "加藤", "house"),
	])
	rows.append(n)
	rows.append(s)
	# street-name plate on the arcade-side end, low lamps on brackets
	for px: float in [-24.0, -36.0]:
		var p := Vector3(px, WY, HZ0 + 0.25)
		B.add_cylinder("metal_dark", p, p + Vector3(0, 3.4, 0), 0.05, 0.05, 8, true)
		Kit.add_box_collider(body, p + Vector3(0, 1.7, 0), Vector3(0.12, 3.4, 0.12))
		var lp := p + Vector3(0, 3.3, 0.5)
		B.add_box("metal_dark", p + Vector3(0, 3.45, 0.25), Vector3(0.06, 0.06, 0.5))
		B.add_box_mat("bracket_lamp", Mats.emissive(Color(1.0, 0.9, 0.7), 1.3), lp, Vector3(0.22, 0.28, 0.22))
		_light(lp - Vector3(0, 0.3, 0), 8.0, Color(1.0, 0.85, 0.6))
	var sp := Vector3(HX1 - 0.9, WY, HZ1 - 0.3)
	B.add_cylinder("metal_dark", sp, sp + Vector3(0, 2.4, 0), 0.04, 0.04, 8, true)
	Kit.shop_sign(self, sp + Vector3(0, 2.25, 0.05), Vector3(1, 0, 0), "ほたる横丁", 1.3, 0.3, Color(0.15, 0.3, 0.25), Color(0.95, 0.95, 0.8))
	Kit.vending_machine(self, Vector3(-28.0, WY, HZ0 + 0.45), Vector3(0, 0, 1), true)
	Kit.add_box_collider(body, Vector3(-28.0, WY + 0.9, HZ0 + 0.45), Vector3(1.0, 1.8, 0.8))
	Kit.bicycle(B, Vector3(-41.2, WY, HZ0 + 0.5), 0.0, "aluminium")
	Kit.bicycle(B, Vector3(-40.2, WY, HZ0 + 0.5), 0.0, "steel_painted_green")
	for px: float in [-21.5, -33.0, -44.0]:
		Kit.planter(B, Vector3(px, WY, HZ1 - 0.3), 0.5, 0.3)

# ------------------------------------------------------------------ 地蔵堂
func _jizo(p: Vector3) -> void:
	# a small open-fronted wooden hall in the 4 m gap of the west row, red bibs, offerings, a donation box
	var stone := Mats.solid_color(Color(0.62, 0.6, 0.56), 0.9)
	_slab(stone, "jizo_base", p.x - 1.6, p.x + 1.4, p.z - 1.6, p.z + 1.6, WY + 0.12)
	var by := WY + 0.12
	for c: Vector3 in [Vector3(-1.4, 0, -1.4), Vector3(-1.4, 0, 1.4), Vector3(0.9, 0, -1.4), Vector3(0.9, 0, 1.4)]:
		B.add_box("wood_weathered", Vector3(p.x + c.x, by + 1.2, p.z + c.z), Vector3(0.14, 2.4, 0.14))
		Kit.add_box_collider(body, Vector3(p.x + c.x, by + 1.2, p.z + c.z), Vector3(0.16, 2.4, 0.16))
	B.add_box("wood_weathered", Vector3(p.x - 1.42, by + 1.2, p.z), Vector3(0.08, 2.4, 2.9))
	Kit.add_box_collider(body, Vector3(p.x - 1.42, by + 1.2, p.z), Vector3(0.1, 2.4, 2.9))
	for sz: float in [-1.42, 1.42]:
		B.add_box("wood_weathered", Vector3(p.x - 0.25, by + 1.2, p.z + sz), Vector3(2.3, 2.4, 0.08))
		Kit.add_box_collider(body, Vector3(p.x - 0.25, by + 1.2, p.z + sz), Vector3(2.3, 2.4, 0.1))
	Kit.gable_roof(B, p.x - 1.7, p.z - 1.75, p.x + 1.2, p.z + 1.75, by + 2.4, 28.0, 0.25, "tile_roof_grey", "z", "wood_weathered")
	B.add_box("wood_dark", Vector3(p.x - 0.9, by + 0.35, p.z), Vector3(0.8, 0.7, 2.4))
	var bib := Mats.solid_color(Color(0.8, 0.15, 0.12), 0.8)
	for k in 5:
		var j := Vector3(p.x - 0.9, by + 0.7, p.z - 1.0 + k * 0.5)
		var s := 0.8 + 0.1 * float(k % 2)
		B.add_cylinder("concrete_old", j, j + Vector3(0, 0.38 * s, 0), 0.1 * s, 0.09 * s, 10, true)
		B.add_cylinder("concrete_old", j + Vector3(0, 0.38 * s, 0), j + Vector3(0, 0.52 * s, 0), 0.08 * s, 0.06 * s, 10, true)
		B.add_cylinder_mat("bib", bib, j + Vector3(0, 0.22 * s, 0), j + Vector3(0, 0.37 * s, 0), 0.115 * s, 0.095 * s, 10, false)
	B.add_box("wood_dark", Vector3(p.x + 0.3, by + 0.3, p.z), Vector3(0.45, 0.6, 0.8))     # offertory box
	B.add_box("metal_dark", Vector3(p.x + 0.3, by + 0.605, p.z), Vector3(0.4, 0.01, 0.7))
	B.add_cylinder_mat("candle", Mats.emissive(Color(1.0, 0.7, 0.35), 2.0), Vector3(p.x - 0.6, by + 0.7, p.z + 1.05), Vector3(p.x - 0.6, by + 0.82, p.z + 1.05), 0.02, 0.02, 6, true)
	B.add_cylinder("leaf_green", Vector3(p.x - 0.6, by + 0.7, p.z - 1.1), Vector3(p.x - 0.6, by + 1.0, p.z - 1.1), 0.08, 0.12, 8, true)
	# red lantern under the eave, a plaque
	var lp := Vector3(p.x + 1.05, by + 2.0, p.z)
	B.add_cylinder_mat("jizo_lantern", Mats.emissive(Color(0.95, 0.35, 0.2), 1.0), lp - Vector3(0, 0.2, 0), lp + Vector3(0, 0.15, 0), 0.15, 0.15, 10, true)
	_light(lp - Vector3(0, 0.4, 0), 4.0, Color(1.0, 0.55, 0.35))
	Kit.shop_sign(self, Vector3(p.x + 0.97, by + 2.32, p.z), Vector3(1, 0, 0), "延命地蔵尊", 1.3, 0.24, Color(0.35, 0.25, 0.18), Color(0.95, 0.9, 0.78))

# ------------------------------------------------------------------ 朝霧西児童公園
func _park() -> void:
	var x0: float = PK[0]
	var x1: float = PK[1]
	var z0: float = PK[2]
	var z1: float = PK[3]
	_slab(Mats.solid_color(Color(0.66, 0.58, 0.46), 0.98), "park_dirt", x0, x1, z0, z1, WY - 0.02)
	var top := WY - 0.02
	# low fence with an entrance from the lane and car stops (bollards)
	var gz0 := 111.0
	var gz1 := 114.0
	for seg: Array in [[Vector3(x0 + 0.1, top, z0 + 0.1), Vector3(x0 + 0.1, top, gz0)], [Vector3(x0 + 0.1, top, gz1), Vector3(x0 + 0.1, top, z1 - 0.1)],
			[Vector3(x0 + 0.1, top, z0 + 0.1), Vector3(x1 - 0.1, top, z0 + 0.1)], [Vector3(x0 + 0.1, top, z1 - 0.1), Vector3(x1 - 0.1, top, z1 - 0.1)],
			[Vector3(x1 - 0.1, top, z0 + 0.1), Vector3(x1 - 0.1, top, z1 - 0.1)]]:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		Kit.railing(B, a, b, 0.9, "pipe")
		var c := (a + b) * 0.5 + Vector3(0, 0.45, 0)
		Kit.add_box_collider(body, c, Vector3(maxf(absf(b.x - a.x), 0.1), 0.9, maxf(absf(b.z - a.z), 0.1)))
	for bz: float in [gz0 + 0.6, (gz0 + gz1) * 0.5, gz1 - 0.6]:
		var bp := Vector3(x0 + 0.1, top, bz)
		B.add_cylinder_mat("bollard", Mats.solid_color(Color(0.92, 0.75, 0.15), 0.5), bp, bp + Vector3(0, 0.75, 0), 0.06, 0.06, 8, true)
	# entrance plaque
	B.add_box("concrete_old", Vector3(x0 - 0.05, top + 0.55, gz0 - 0.8), Vector3(0.25, 1.1, 1.2))
	Kit.add_box_collider(body, Vector3(x0 - 0.05, top + 0.55, gz0 - 0.8), Vector3(0.25, 1.1, 1.2))
	_label("朝霧西\n児童公園", Vector3(x0 - 0.18, top + 0.7, gz0 - 0.8), Vector3(-1, 0, 0), 0.0035, Color(0.2, 0.2, 0.22))
	var paint_r := Mats.solid_color(Color(0.8, 0.25, 0.2), 0.45)
	var paint_b := Mats.solid_color(Color(0.25, 0.45, 0.75), 0.45)
	var paint_y := Mats.solid_color(Color(0.95, 0.78, 0.2), 0.45)
	# swings
	var sw := Vector3(-38.0, top, 107.0)
	for dx: float in [-2.0, 2.0]:
		for dz: float in [-0.9, 0.9]:
			B.add_cylinder_mat("swing_frame", paint_b, sw + Vector3(dx * 1.05, 0, dz), sw + Vector3(dx, 2.4, 0), 0.05, 0.05, 8, true)
		Kit.add_box_collider(body, sw + Vector3(dx, 1.2, 0), Vector3(0.25, 2.4, 1.9))
	B.add_cylinder_mat("swing_frame", paint_b, sw + Vector3(-2.1, 2.4, 0), sw + Vector3(2.1, 2.4, 0), 0.06, 0.06, 8, true)
	for sx: float in [-0.9, 0.9]:
		for cz: float in [-0.2, 0.2]:
			B.add_cylinder("metal_dark", sw + Vector3(sx, 2.4, cz), sw + Vector3(sx, 0.48, cz), 0.008, 0.008, 4, false)
		B.add_box_mat("swing_seat", paint_y, sw + Vector3(sx, 0.45, 0), Vector3(0.45, 0.04, 0.5))
	B.add_box("metal_dark", sw + Vector3(0, 0.3, 2.2), Vector3(4.6, 0.05, 0.05))   # safety rail
	B.add_box("metal_dark", sw + Vector3(-2.3, 0.15, 2.2), Vector3(0.05, 0.3, 0.05))
	B.add_box("metal_dark", sw + Vector3(2.3, 0.15, 2.2), Vector3(0.05, 0.3, 0.05))
	# slide (ladder up, slope down towards the lane)
	var sl := Vector3(-36.0, top, 116.5)
	for dz: float in [-0.35, 0.35]:
		B.add_cylinder_mat("slide_frame", paint_r, sl + Vector3(0.6, 0, dz), sl + Vector3(0.0, 1.8, dz), 0.04, 0.04, 8, true)
	for k in 6:
		B.add_cylinder("metal_dark", sl + Vector3(0.55 - k * 0.09, 0.3 * (k + 1), -0.35), sl + Vector3(0.55 - k * 0.09, 0.3 * (k + 1), 0.35), 0.02, 0.02, 6, true)
	B.add_box_mat("slide_deck", paint_r, sl + Vector3(-0.35, 1.8, 0), Vector3(0.8, 0.08, 0.8))
	var slope := Basis(Vector3.BACK, deg_to_rad(33.0))
	B.add_box_mat("slide_bed", Mats.solid_color(Color(0.8, 0.82, 0.84), 0.2, 0.8), sl + Vector3(-2.0, 0.95, 0), Vector3(3.0, 0.05, 0.6), slope)
	for dz: float in [-0.31, 0.31]:
		B.add_box_mat("slide_side", paint_r, sl + Vector3(-2.0, 1.05, dz), Vector3(3.0, 0.2, 0.04), slope)
	Kit.add_box_collider(body, sl + Vector3(-1.2, 0.9, 0), Vector3(3.6, 1.8, 0.9))
	# sandbox
	var sb := Vector3(-43.5, top, 118.0)
	for e: Array in [[Vector3(0, 0, -1.3), Vector3(3.0, 0.3, 0.2)], [Vector3(0, 0, 1.3), Vector3(3.0, 0.3, 0.2)], [Vector3(-1.4, 0, 0), Vector3(0.2, 0.3, 2.4)], [Vector3(1.4, 0, 0), Vector3(0.2, 0.3, 2.4)]]:
		B.add_box("concrete_old", sb + e[0] + Vector3(0, 0.15, 0), e[1])
	B.add_box_mat("sand", Mats.solid_color(Color(0.82, 0.74, 0.58), 1.0), sb + Vector3(0, 0.1, 0), Vector3(2.6, 0.2, 2.4))
	B.add_cylinder_mat("bucket", paint_r, sb + Vector3(0.6, 0.2, 0.3), sb + Vector3(0.6, 0.38, 0.3), 0.08, 0.11, 10, false)
	# benches
	for bp: Vector3 in [Vector3(-46.5, top, 106.0), Vector3(-33.5, top, 110.5)]:
		var face := 1.0 if bp.x < -40.0 else -1.0
		B.add_box("wood_weathered", bp + Vector3(0, 0.42, 0), Vector3(0.45, 0.05, 1.6))
		B.add_box("wood_weathered", bp + Vector3(-face * 0.22, 0.72, 0), Vector3(0.05, 0.3, 1.6))
		for dz: float in [-0.65, 0.65]:
			B.add_box("metal_dark", bp + Vector3(0, 0.2, dz), Vector3(0.45, 0.4, 0.06))
		Kit.add_box_collider(body, bp + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 1.6))
	# clock pole and drinking fountain
	var cp := Vector3(-41.0, top, 112.5)
	B.add_cylinder("plastic_white", cp, cp + Vector3(0, 3.2, 0), 0.06, 0.06, 8, true)
	Kit.add_box_collider(body, cp + Vector3(0, 1.6, 0), Vector3(0.14, 3.2, 0.14))
	B.add_cylinder("plastic_white", cp + Vector3(-0.05, 3.3, 0), cp + Vector3(0.05, 3.3, 0), 0.3, 0.3, 16, true)
	B.add_cylinder_mat("clock_face", Mats.solid_color(Color(0.96, 0.96, 0.92), 0.6), cp + Vector3(-0.07, 3.3, 0), cp + Vector3(-0.06, 3.3, 0), 0.26, 0.26, 16, true)
	B.add_box("metal_dark", cp + Vector3(-0.075, 3.38, 0), Vector3(0.005, 0.16, 0.02))
	B.add_box("metal_dark", cp + Vector3(-0.075, 3.3, 0.08), Vector3(0.005, 0.02, 0.16))
	var fp := Vector3(-46.0, top, 115.5)
	B.add_cylinder("concrete_old", fp, fp + Vector3(0, 0.75, 0), 0.18, 0.2, 10, true)
	B.add_cylinder("metal_dark", fp + Vector3(0, 0.75, 0), fp + Vector3(0, 0.82, 0), 0.24, 0.24, 12, true)
	Kit.add_box_collider(body, fp + Vector3(0, 0.4, 0), Vector3(0.4, 0.8, 0.4))
	# public toilet in the back corner
	var tp := Vector3(-34.2, top, 119.5)
	B.add_box("plaster_white", tp + Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 3.2))
	Kit.add_box_collider(body, tp + Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 3.2))
	B.add_box("metal_dark", tp + Vector3(0, 2.65, 0), Vector3(3.9, 0.12, 3.5))
	for dz: float in [-0.75, 0.75]:
		B.add_box("interior_dark", tp + Vector3(-1.81, 1.0, dz), Vector3(0.02, 2.0, 0.85))
	_label("トイレ", tp + Vector3(-1.82, 2.25, 0), Vector3(-1, 0, 0), 0.003, Color(0.2, 0.25, 0.5))
	# trees: a big zelkova in the middle and cherries along the fence
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	var tps := [Vector3(-44.0, top, 109.5), Vector3(-48.0, top, 120.0), Vector3(-39.5, top, 120.5), Vector3(-33.5, top, 114.5)]
	mm.instance_count = tps.size()
	for i in tps.size():
		var sc := 0.75 if i == 0 else 0.45
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(sc, sc, sc)), tps[i]))
		mm.set_instance_custom_data(i, Color(0.55 + 0.1 * i, 0.3 * i, 0.9, 0.2 * i))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "ParkTrees"
	add_child(mi)
	for t: Vector3 in tps:
		Kit.add_box_collider(body, t + Vector3(0, 1.2, 0), Vector3(0.45, 2.4, 0.45))
	# park lamp
	var pl := Vector3(-41.5, top, 106.5)
	B.add_cylinder("metal_dark", pl, pl + Vector3(0, 3.6, 0), 0.06, 0.05, 8, true)
	B.add_cylinder_mat("park_lamp", Mats.emissive(Color(0.95, 0.97, 1.0), 1.4), pl + Vector3(0, 3.6, 0), pl + Vector3(0, 3.9, 0), 0.16, 0.12, 10, true)
	Kit.add_box_collider(body, pl + Vector3(0, 1.8, 0), Vector3(0.14, 3.6, 0.14))
	_light(pl + Vector3(0, 3.4, 0), 12.0, Color(0.92, 0.96, 1.0))

# ------------------------------------------------------------------ poles, mirror, lamps
func _street_things() -> void:
	var prev: Array[Vector3] = []
	var poles := [Vector3(AW0 + 0.35, WY, 32.0), Vector3(AW0 + 0.35, WY, 58.0), Vector3(AW0 + 0.35, WY, 84.0), Vector3(BW0 + 0.35, WY, 108.0), Vector3(BW0 + 0.35, WY, 126.0)]
	for i in poles.size():
		var p: Vector3 = poles[i]
		Kit.utility_pole(B, p, 8.5, i == 1, 0.0, body)
		var an := Kit.pole_wire_anchors(p, 8.5, 0.0)
		if not prev.is_empty():
			for j in an.size():
				Kit.wire_to_batch(B, prev[j], an[j], 0.5 if j < 5 else 0.75, 0.014 if j < 5 else 0.02, 12)
		prev = an
		var lp := p + Vector3(0.9, 4.6, 0)
		B.add_cylinder("metal_dark", p + Vector3(0.15, 4.75, 0), lp + Vector3(0, 0.15, 0), 0.025, 0.025, 6, true)
		B.add_box("metal_dark", lp + Vector3(0, 0.08, 0), Vector3(0.5, 0.08, 0.2))
		B.add_box_mat("pole_lamp", Mats.emissive(Color(0.95, 0.97, 1.0), 1.2), lp, Vector3(0.44, 0.03, 0.15))
		_light(lp - Vector3(0, 0.3, 0), 10.0, Color(0.92, 0.96, 1.0))
	# curve mirror at the step west
	var mp := Vector3(AW1 - 0.3, WY, JOG0 - 0.4)
	var orange := Mats.solid_color(Color(0.95, 0.45, 0.1), 0.45)
	B.add_cylinder_mat("mirror_pole", orange, mp, mp + Vector3(0, 2.8, 0), 0.04, 0.04, 8, true)
	Kit.add_box_collider(body, mp + Vector3(0, 1.4, 0), Vector3(0.12, 2.8, 0.12))
	var mc := mp + Vector3(-0.25, 3.0, 0.1)
	var mb := Basis(Vector3.UP, deg_to_rad(145.0)) * Basis(Vector3.RIGHT, PI * 0.5)
	B.add_cylinder_mat("mirror_rim", orange, mc, mc + mb * Vector3(0, 0.06, 0), 0.42, 0.42, 20, true)
	B.add_cylinder_mat("mirror_glass", Mats.solid_color(Color(0.75, 0.8, 0.85), 0.05, 0.95), mc + mb * Vector3(0, 0.061, 0), mc + mb * Vector3(0, 0.065, 0), 0.38, 0.38, 20, true)
	# "とびだし注意" kid cut-out board by the park
	var kp := Vector3(BW1 - 0.25, WY, PK[2] - 0.8)
	B.add_box("wood_weathered", kp + Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.05))
	B.add_box_mat("tobidashi", Mats.solid_color(Color(0.95, 0.92, 0.85), 0.6), kp + Vector3(0, 0.95, 0), Vector3(0.03, 0.9, 0.5))
	_label("とびだし\n注意", kp + Vector3(0.02, 0.95, 0), Vector3(1, 0, 0), 0.0022, Color(0.8, 0.15, 0.1))
	Kit.bicycle(B, Vector3(AW1 - 0.6, WY, 50.0), PI * 0.5, "aluminium")

# ------------------------------------------------------------------ back yards
func _yards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	var spots: Array[Vector3] = []
	for zone: Array in [[-37.0, -20.0, 25.0, 85.5], [-31.0, -20.0, 104.5, 123.0], [-62.0, -59.0, 24.0, 130.0]]:
		var n: int = int((zone[1] - zone[0]) * (zone[3] - zone[2]) / 50.0)
		for i in n:
			spots.append(Vector3(rng.randf_range(zone[0], zone[1]), PY, rng.randf_range(zone[2], zone[3])))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = spots.size()
	for i in spots.size():
		var sc := rng.randf_range(0.35, 0.6)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.2), sc)), spots[i]))
		mm.set_instance_custom_data(i, Color(rng.randf_range(0.3, 0.8), rng.randf(), rng.randf_range(0.6, 1.0), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Yards"
	add_child(mi)
	var soil := Mats.solid_color(Color(0.32, 0.24, 0.17), 0.95)
	for g: Array in [[-28.0, 40.0], [-24.0, 72.0]]:
		B.add_box_mat("soil", soil, Vector3(g[0], PY + 0.02, g[1]), Vector3(5.0, 0.06, 3.0))
		for r in 4:
			B.add_box("leaf_green", Vector3(g[0] - 1.8 + r * 1.2, PY + 0.15, g[1]), Vector3(0.35, 0.22, 2.6))

func _markers() -> void:
	var defs := [
		["nishi_north", Vector3(-48.2, WY, 26.0), PI],
		["hotaru_alley", Vector3(-30.0, WY, 95.0), PI * 0.5],
		["jizo_front", Vector3(-48.0, WY, JZ + 2.0), PI * 0.5],
		["park_entrance", Vector3(-48.0, WY, 112.5), -PI * 0.5],
		["nishi_south", Vector3(-52.2, WY, 127.0), PI],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var up := Vector3(0, 1.3, 0)
	var ints := [
		["jizo_do", "延命地蔵尊", Vector3(-51.3, WY + 1.0, JZ + 2.0), "both"],
		["park_swing", "그네", Vector3(-38.0, WY + 0.8, 108.6), "both"],
		["park_clock", "공원 시계", Vector3(-41.0, WY + 1.4, 113.0), "both"],
		["park_bench", "벤치", Vector3(-46.0, WY + 0.6, 106.0), "both"],
		["laundromat", "コインランドリー", rows[4].spots.get("コインランドリー ほたる", Vector3(-42, WY, 92.7)) + up, "both"],
		["dagashi", "だがし みやた", rows[5].spots.get("だがし みやた", Vector3(-34, WY, 97.3)) + up, "both"],
		["tofu_yamane", "とうふ 山根", rows[0].spots.get("とうふ 山根", Vector3(-49.7, WY, 45)) + up, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
