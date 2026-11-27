class_name Kyukaido
extends Node3D
## 旧街道 — the old road that predates the station grid. Enters from the western fields, bends along the
## south edge of 南町 and runs on toward the foot of the school hill. First user of the Streets kit:
## the road, its side drains and every building row follow the bends instead of the x/z grid.

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const HW := 2.4          # asphalt half width
const DR := 0.55         # side drain width
const FRONT := HW + DR + 0.15

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var pts: Array = []
var _lit: Array[OmniLight3D] = []
var _named: Array = []
var _rows: Array = []
var s_lane := 0.0          # arc length where the 南通り lane meets the road
var tower_p := Vector3.ZERO
var dosojin_p := Vector3.ZERO

## point at arc length s, lateral offset o (+ = right / south side)
func at(s: float, o: float, y := WY) -> Vector3:
	var p := Streets.point_at(pts, s)
	var d := Streets.dir_at(pts, s)
	return Vector3(p.x - d.y * o, y, p.y + d.x * o)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 8128
	pts = TownPlan.KYUKAIDO.duplicate()
	s_lane = Streets.station(pts, Vector2(0.0, 240.0))
	tower_p = at(40.0, -8.5, WY - 0.2)
	dosojin_p = at(50.0, -3.75)
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "KyukaidoBody")
	_road()
	_lane_from_minami()
	_rows_both_sides()
	_fields()
	_poles()
	_landmarks()
	B.commit(self, "Kyukaido")
	_markers()
	Game.scene_changed.connect(_on_scene)
	print("kyukaido built in %d ms" % (Time.get_ticks_msec() - t0))

func _light(p: Vector3, rng_m: float, col: Color, energy := 1.2) -> void:
	var ol := OmniLight3D.new()
	ol.position = p
	ol.omni_range = rng_m
	ol.light_color = col
	ol.light_energy = 0.0
	ol.visible = false
	ol.set_meta("e", energy)
	add_child(ol)
	_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = float(l.get_meta("e")) if dark else 0.0

func _label(text: String, p: Vector3, facing: Vector3, size: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.transform = Transform3D(Kit.facing_basis(facing), p)
	add_child(l)
	return l

# ------------------------------------------------------------------ road
func _road() -> void:
	var asph := M.asphalt()
	Streets.strip(B, body, pts, -HW, HW, WY, "kyu_road", asph)
	var drain := Mats.solid_color(Color(0.58, 0.57, 0.54), 0.9)
	Streets.strip(B, body, pts, -HW - DR, -HW, WY + 0.004, "kyu_drain", drain)
	Streets.strip(B, body, pts, HW, HW + DR, WY + 0.004, "kyu_drain", drain)
	var grate := Mats.solid_color(Color(0.16, 0.16, 0.17), 0.5, 0.6)
	for o: float in [-HW - DR * 0.5, HW + DR * 0.5]:
		Streets.dots(B, pts, o, 6.0, Vector3(0.9, 0.006, 0.42), WY + 0.008, "kyu_grate", grate)
	# worn patches of newer asphalt where the road was dug up
	var patch := Mats.solid_color(Color(0.17, 0.17, 0.18), 0.85)
	var total := Streets.length(pts)
	var s := 40.0
	while s < total - 20.0:
		var p := Streets.point_at(pts, s)
		var d := Streets.dir_at(pts, s)
		var ln := rng.randf_range(3.0, 9.0)
		var off := rng.randf_range(-1.0, 1.0)
		var r := Vector2(-d.y, d.x)
		var c := p + r * off
		B.add_box_mat("kyu_patch", patch, Vector3(c.x, WY + 0.003, c.y), Vector3(ln, 0.006, rng.randf_range(0.8, 1.6)), Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y)))
		s += rng.randf_range(35.0, 70.0)

func _lane_from_minami() -> void:
	# the 南通り street continues south as a narrow lane down to the old road
	var asph := M.asphalt()
	var mn := Vector3(-2.0, BY, Minami.ZE1 - 0.2)
	var mx := Vector3(2.0, WY, 238.4)
	B.add_box_mat("kyu_road", asph, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)
	# 道標 (stone signpost) at the lane mouth
	var stone := Mats.solid_color(Color(0.56, 0.55, 0.5), 0.95)
	var sp := Vector3(2.6, WY, 236.6)
	B.add_box_mat("kyu_stone", stone, sp + Vector3(0, 0.6, 0), Vector3(0.26, 1.2, 0.26))
	B.add_box_mat("kyu_stone", stone, sp + Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5))
	Kit.add_box_collider(body, sp + Vector3(0, 0.6, 0), Vector3(0.3, 1.2, 0.3))
	var ink := Color(0.16, 0.15, 0.14)
	_label("右 南町\n左 旧街道", sp + Vector3(-0.135, 0.75, 0), Vector3(-1, 0, 0), 0.0016, ink)
	_label("南へ 学校坂", sp + Vector3(0, 0.75, 0.135), Vector3(0, 0, 1), 0.0016, ink)

# ------------------------------------------------------------------ frontage
const SHOPS := [
	["酒造 朝霧", "noren", "machiya", "2a2018", "f2e6cc", "地酒", "blue", 12.0],
	["味噌 糀屋", "noren", "machiya", "3a2a1a", "f0e2c4", "味噌", "red", 7.0],
	["畳 松本", "open", "machiya", "e0d8c0", "2a2a20", "畳", "", 6.5],
	["豆腐 ささき", "glass", "machiya", "f0f0e8", "2a3a5a", "とうふ", "", 5.5],
	["表具 青山", "glass", "machiya", "e8e2d0", "2a2018", "表具", "", 6.0],
	["茶 まるや", "noren", "machiya", "2a3a20", "eef0d8", "お茶", "blue", 6.0],
	["米 中島", "open", "machiya", "e8dcc0", "3a2a18", "米", "", 7.0],
]
const NAMES := ["高橋", "森", "佐野", "野口", "原田", "小松", "上田", "安藤", "西村", "北川", "平野", "杉本", "関", "堀"]

func _entries(seg: int, length: float) -> Array:
	var out: Array = []
	var x := 0.0
	var cream := Color(0.9, 0.88, 0.82)
	while x < length - 4.0:
		var r := rng.randf()
		var e: Dictionary
		if r < 0.16 and _named.size() < SHOPS.size():
			var sh: Array = SHOPS[_named.size()]
			_named.append(sh[0])
			e = {"w": sh[7], "name": sh[0], "kind": sh[1], "style": sh[2], "bg": Color(sh[3]), "fg": Color(sh[4]), "vert": sh[5], "extra": sh[6], "floors": 2, "set": rng.randf_range(0.0, 0.4)}
		elif r < 0.36:
			e = {"w": rng.randf_range(5.0, 7.5), "name": "", "kind": "shutter", "style": "machiya", "bg": cream, "fg": cream, "vert": "", "extra": ["", "lease", ""][rng.randi() % 3], "floors": 2, "set": rng.randf_range(0.0, 0.6)}
		elif r < 0.46:
			e = {"w": rng.randf_range(5.0, 9.0), "name": "", "kind": "vacant"}
		elif r < 0.52:
			e = {"w": rng.randf_range(7.0, 11.0), "name": "", "kind": "lot"}
		else:
			e = {"w": rng.randf_range(7.0, 11.5), "name": NAMES[rng.randi() % NAMES.size()], "kind": "house", "set": rng.randf_range(0.0, 2.2)}
		e["gap"] = rng.randf_range(0.0, 1.4) if rng.randf() < 0.45 else 0.0
		out.append(e)
		x += float(e.w) + float(e.gap)
	return out

func _rows_both_sides() -> void:
	var gravel := Mats.mat("gravel")
	var total := Streets.length(pts)
	var fields_end: float = (pts[0] as Vector2).distance_to(pts[1]) + 4.0
	# north side (left of travel): shallow lots against 南町; open at the 南通り lane and two 路地
	var skip_n := [[0.0, fields_end], [s_lane - 3.0, s_lane + 3.0], [s_lane - 52.0, s_lane - 49.5], [s_lane + 64.0, s_lane + 66.0], [total - 6.0, total]]
	_rows += Streets.rows_along(B, body, self, pts, -1.0, FRONT, 8.5, 9100, skip_n, _entries, gravel)
	# south side (right): deeper lots, the brewery and the field gaps
	var skip_s := [[0.0, fields_end - 30.0], [s_lane - 18.0, s_lane + 5.0], [s_lane + 30.0, s_lane + 33.5], [total - 6.0, total], _wing_s()]
	_rows += Streets.rows_along(B, body, self, pts, 1.0, FRONT, 12.0, 9300, skip_s, _entries, gravel)

## arc-length span of the old road under the 旧館 wing (SchoolWing), kept clear of south lots and poles
func _wing_s() -> Array:
	var a := Streets.station(pts, Vector2(SchoolWing.X0 - 2.0, SchoolWing.road_z(SchoolWing.X0 - 2.0)))
	var b := Streets.station(pts, Vector2(SchoolWing.TX1 + 2.5, SchoolWing.road_z(SchoolWing.TX1 + 2.5)))
	return [a, b]

# ------------------------------------------------------------------ fields at the west end
func _fields() -> void:
	var paddy := Mats.solid_color(Color(0.42, 0.5, 0.26), 0.95)
	var stubble := Mats.solid_color(Color(0.62, 0.55, 0.36), 0.95)
	var ridge := Mats.solid_color(Color(0.38, 0.34, 0.26), 0.95)
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	var d := (b - a).normalized()
	var r := Vector2(-d.y, d.x)
	var L := a.distance_to(b)
	var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y))
	for side: float in [-1.0, 1.0]:
		var u := 0.0
		var k := 0
		while u < L - 8.0:
			var w := rng.randf_range(12.0, 18.0)
			if side > 0 and u + w > L - 26.0:
				break
			if side < 0 and u + w > 31.0 and u < 49.0:
				u = 49.0
				continue
			var c := a + d * (u + w * 0.5) + r * side * (FRONT + 9.0)
			B.add_box_mat("kyu_paddy" if k % 2 == 0 else "kyu_stubble", paddy if k % 2 == 0 else stubble, Vector3(c.x, WY - 0.2, c.y), Vector3(w - 0.6, 0.06, 16.0), bas)
			# 畦 ridges around each field
			for e: float in [-1.0, 1.0]:
				var ce := a + d * (u + w * 0.5 + e * (w * 0.5 - 0.15)) + r * side * (FRONT + 9.0)
				B.add_box_mat("kyu_ridge", ridge, Vector3(ce.x, WY - 0.12, ce.y), Vector3(0.35, 0.2, 16.0), bas)
			u += w
			k += 1

# ------------------------------------------------------------------ poles, lamps
func _poles() -> void:
	var total := Streets.length(pts)
	var line := Streets.offset(pts, -(HW + DR + 0.05))
	var prev: Array[Vector3] = []
	var s := 8.0
	var i := 0
	while s < total - 4.0:
		# keep the mouth of the 南通り lane clear
		if absf(s - s_lane) < 3.5: s = s_lane + 3.5
		var ws := _wing_s()
		if s > ws[0] - 1.5 and s < ws[1] + 1.5: s = ws[1] + 1.5
		var p2 := Streets.point_at(line, s)
		var d := Streets.dir_at(line, s)
		var yaw := atan2(d.x, d.y)
		var p := Vector3(p2.x, WY, p2.y)
		Kit.utility_pole(B, p, 8.5, i % 4 == 2, yaw, body)
		var an := Kit.pole_wire_anchors(p, 8.5, yaw)
		if not prev.is_empty():
			for j in an.size():
				Kit.wire_to_batch(B, prev[j], an[j], 0.55, 0.014 if j < 5 else 0.02, 12)
		prev = an
		# bracket lamp toward the road on every other pole
		if i % 2 == 1:
			var r := Vector3(-d.y, 0, d.x)
			var lp := p + Vector3(0, 5.2, 0) + r * 0.9
			B.add_cylinder("metal_dark", p + Vector3(0, 5.3, 0), lp, 0.03, 0.03, 6, true)
			B.add_box_mat("kyu_lamp", Mats.emissive(Color(1.0, 0.93, 0.8), 1.5), lp + Vector3(0, -0.08, 0), Vector3(0.5, 0.08, 0.2), Basis(Vector3.UP, yaw))
			_light(lp + Vector3(0, -0.3, 0), 12.0, Color(1.0, 0.9, 0.75), 1.1)
		s += rng.randf_range(26.0, 34.0)
		i += 1

# ------------------------------------------------------------------ landmarks
func _landmarks() -> void:
	# 火の見櫓: steel lattice fire-watch tower at the edge of the fields (visible from the lanes)
	var steel := Mats.solid_color(Color(0.42, 0.2, 0.16), 0.7, 0.4)
	var base := tower_p
	var H := 14.0
	var corners := [Vector3(-1.6, 0, -1.6), Vector3(1.6, 0, -1.6), Vector3(1.6, 0, 1.6), Vector3(-1.6, 0, 1.6)]
	var top_s := 0.45
	for c: Vector3 in corners:
		B.add_cylinder_mat("kyu_tower", steel, base + c, base + c * top_s + Vector3(0, H, 0), 0.06, 0.05, 6, true)
		Kit.add_box_collider(body, base + c * 0.9 + Vector3(0, 1.5, 0), Vector3(0.2, 3.0, 0.2))
	var lv := 0.0
	while lv < H - 1.0:
		var t0 := lv / H
		var t1 := minf((lv + 2.8) / H, 1.0)
		for k in 4:
			var c0: Vector3 = corners[k]
			var c1: Vector3 = corners[(k + 1) % 4]
			var s0 := lerpf(1.0, top_s, t0)
			var s1 := lerpf(1.0, top_s, t1)
			B.add_cylinder_mat("kyu_tower", steel, base + c0 * s0 + Vector3(0, lv, 0), base + c1 * s1 + Vector3(0, lv + 2.8, 0), 0.025, 0.025, 5, false)
			B.add_cylinder_mat("kyu_tower", steel, base + c0 * s1 + Vector3(0, lv + 2.8, 0), base + c1 * s1 + Vector3(0, lv + 2.8, 0), 0.03, 0.03, 5, false)
		lv += 2.8
	var top := base + Vector3(0, H, 0)
	B.add_box_mat("kyu_tower", steel, top + Vector3(0, 0.05, 0), Vector3(2.2, 0.1, 2.2))
	for k in 4:
		var c0: Vector3 = corners[k] * 0.69
		var c1: Vector3 = corners[(k + 1) % 4] * 0.69
		B.add_cylinder_mat("kyu_tower", steel, top + c0 + Vector3(0, 1.0, 0), top + c1 + Vector3(0, 1.0, 0), 0.025, 0.025, 5, false)
		B.add_cylinder_mat("kyu_tower", steel, top + c0, top + c0 + Vector3(0, 2.4, 0), 0.03, 0.03, 5, false)
	B.add_cylinder_mat("kyu_tower", steel, top + Vector3(0, 2.4, 0), top + Vector3(0, 3.6, 0), 0.9, 0.0, 8, true)
	B.add_cylinder("metal_dark", top + Vector3(0, 1.9, 0), top + Vector3(0, 1.4, 0), 0.16, 0.24, 10, true)
	B.add_cylinder_mat("kyu_tower", steel, top + Vector3(0, 3.6, 0), top + Vector3(0, 4.6, 0), 0.03, 0.03, 5, false)
	# 道祖神: weathered roadside stone pair under a small roof, outside the bend near the fields
	var stone := Mats.solid_color(Color(0.5, 0.5, 0.45), 0.95)
	var moss := Mats.solid_color(Color(0.35, 0.42, 0.25), 0.95)
	var dp := dosojin_p
	B.add_box_mat("kyu_stone", stone, dp + Vector3(0, 0.1, 0), Vector3(1.4, 0.2, 0.9))
	for k: float in [-0.3, 0.3]:
		B.add_box_mat("kyu_stone", stone, dp + Vector3(k, 0.55, 0), Vector3(0.42, 0.7, 0.24), Basis(Vector3.UP, 0.4))
		B.add_box_mat("kyu_moss", moss, dp + Vector3(k, 0.92, 0), Vector3(0.44, 0.06, 0.26), Basis(Vector3.UP, 0.4))
	Kit.add_box_collider(body, dp + Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 0.9))
	B.add_box_mat("kyu_red", Mats.solid_color(Color(0.7, 0.15, 0.12), 0.9), dp + Vector3(0, 0.62, 0.13), Vector3(0.9, 0.06, 0.02))

func _markers() -> void:
	var defs := [
		["kyukaido_west", Vector3(-150.0, WY, 225.0), -PI * 0.5],
		["kyukaido_junction", Vector3(0.0, WY, 239.5), -PI * 0.5],
		["kyukaido_east", Vector3(120.0, WY, 256.0), PI * 0.5],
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
		["dohyo", "道標", Vector3(2.6, WY, 236.6) + up],
		["dosojin", "道祖神", dosojin_p + up],
		["fire_tower", "火の見櫓", at(40.0, -5.0) + up],
	]
	for r in _rows:
		if r.spots.has("酒造 朝霧"):
			ints.append(["brewery", "酒造 朝霧", r.spots["酒造 朝霧"] + up])
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = "both"
		it.name = "I_" + d[0]
		add_child(it)
