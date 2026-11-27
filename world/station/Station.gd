class_name Station
extends Node3D
## 朝霧駅 — elevated station of the fictional 朝霧線.
## Ground floor: concourse under the viaduct with a north–south free passage, ticket office & machines,
## fare chart, staffed gate booth + 4 automatic gates, waiting room with a stove, kiosk, coin lockers,
## toilets. Stairs (with landing) and a lift up to a 100 m island platform with a butterfly roof,
## station-name boards, benches, departure board, vending machine, and a cordoned-off unused end.

const Z := RailLine.Z
const CX0 := -26.0       # concourse box
const CX1 := 26.0
const CZ0 := -51.0       # north face
const CZ1 := -29.0       # south face (rotary side)
const CEIL := 3.7
const GATE_X := 5.0
const STAIR_X0 := 8.0
const STAIR_W := 3.0
const PLAT_X0 := -50.0
const PLAT_X1 := 50.0
const ROOF_X0 := -27.0
const ROOF_X1 := 31.0

var y0 := 0.0             # concourse floor
var B: Kit.Batch
var body: StaticBody3D
var _stair_top_x := 0.0
var _lights_day: Array[Light3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	y0 = Terrain.hg(0.0, Z) + 0.15
	B = Kit.Batch.new()
	body = Kit.make_body(self, "tile", "StationBody")
	_concourse_shell()
	_free_passage()
	_west_rooms()
	_gates_and_paid_area()
	_stairs_and_lift()
	_platform()
	_platform_roof()
	_platform_furniture()
	_exterior()
	B.commit(self, "Station")
	_lights()
	_markers()
	print("station built in %d ms (floor y %.2f)" % [Time.get_ticks_msec() - t0, y0])

# ------------------------------------------------------------------ helpers
func _box(mat: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box_minmax(mat, mn, mx)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _col(mat_key: String, c: Color, rough := 0.6, metal := 0.0) -> String:
	B.st_for_mat(mat_key, Mats.solid_color(c, rough, metal))
	return mat_key

func _boxc(key: String, c: Color, mn: Vector3, mx: Vector3, collide := false, rough := 0.6, metal := 0.0) -> void:
	B.add_box_mat(key, Mats.solid_color(c, rough, metal), (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _label(text: String, pos: Vector3, yaw: float, size := 0.006, col := Color(0.1, 0.1, 0.1), font_size := 64, parent: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = font_size
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = yaw
	l.double_sided = false
	(parent if parent else self).add_child(l)
	return l

func _fixture(p: Vector3, len_x: float, along_z := false) -> void:
	# ceiling fluorescent: housing + emissive tube
	var s := Vector3(0.18, 0.06, len_x) if along_z else Vector3(len_x, 0.06, 0.18)
	B.add_box("plastic_white", p, s)
	var t := Vector3(0.1, 0.03, len_x - 0.1) if along_z else Vector3(len_x - 0.1, 0.03, 0.1)
	B.add_box_mat("fluo", Mats.emissive(Color(0.95, 0.97, 1.0), 2.2), p - Vector3(0, 0.04, 0), t)

# ------------------------------------------------------------------ ground floor
func _concourse_shell() -> void:
	var top := y0 + CEIL
	# floor slab (whole footprint) + ceiling panels (except the stair void)
	_box("linoleum_grey", Vector3(CX0, y0 - 0.3, CZ0), Vector3(CX1, y0, CZ1), true)
	B.add_box_mat("terrazzo", Mats.solid_color(Color(0.66, 0.64, 0.6), 0.8, 0.0), Vector3(0, y0 + 0.005, (CZ0 + CZ1) * 0.5), Vector3(CX1 - CX0 - 0.4, 0.01, CZ1 - CZ0 - 0.4))
	var sv0 := STAIR_X0 + 3.0
	_box("plaster_white", Vector3(CX0, top, CZ0), Vector3(sv0, top + 0.12, CZ1))
	_box("plaster_white", Vector3(sv0, top, CZ0), Vector3(CX1, top + 0.12, Z - STAIR_W * 0.5 - 0.3))
	_box("plaster_white", Vector3(sv0, top, Z + STAIR_W * 0.5 + 0.3), Vector3(CX1, top + 0.12, CZ1))
	# outer walls: tiled lower band, plaster above; south/north with openings
	var wall_h := 5.4
	var south_ops := [
		{"x0": CX1 - 21.0, "x1": CX1 - 31.0 + 10.0, "y0": 0.0, "y1": 0.0},
	]
	south_ops = [
		{"x0": 2.0, "x1": 12.0, "y0": 0.9, "y1": 2.7},     # waiting room windows (x -24..-14)
		{"x0": 14.0, "x1": 20.0, "y0": 0.9, "y1": 2.4},    # kiosk window (x -12..-6)
		{"x0": 21.0, "x1": 31.0, "y0": 0.0, "y1": 3.1},    # main entrance (x -5..5)
		{"x0": 36.0, "x1": 48.0, "y0": 1.0, "y1": 2.8},    # paid area windows (x 10..22)
	]
	Kit.wall_with_openings(B, body, Vector3(CX0, y0, CZ1), Vector3(CX1, y0, CZ1), wall_h, 0.3, "plaster_cream", south_ops)
	var north_ops := [
		{"x0": 21.0, "x1": 31.0, "y0": 0.0, "y1": 3.1},    # north exit
		{"x0": 4.0, "x1": 12.0, "y0": 1.6, "y1": 2.8},
		{"x0": 36.0, "x1": 48.0, "y0": 1.0, "y1": 2.8},
	]
	# north wall runs east->west so its outward normal faces north
	Kit.wall_with_openings(B, body, Vector3(CX0, y0, CZ0), Vector3(CX1, y0, CZ0), wall_h, 0.3, "plaster_cream", north_ops)
	Kit.wall_with_openings(B, body, Vector3(CX0, y0, CZ0), Vector3(CX0, y0, CZ1), wall_h, 0.3, "plaster_cream", [{"x0": 6.0, "x1": 16.0, "y0": 2.0, "y1": 3.0}])
	Kit.wall_with_openings(B, body, Vector3(CX1, y0, CZ0), Vector3(CX1, y0, CZ1), wall_h, 0.3, "plaster_cream", [{"x0": 6.0, "x1": 16.0, "y0": 2.0, "y1": 3.0}])
	# tiled wainscot outside
	for zz: float in [CZ1 + 0.16, CZ0 - 0.16]:
		_boxc("wall_tile", Color(0.55, 0.47, 0.4), Vector3(CX0, y0, zz - 0.02), Vector3(CX1, y0 + 0.9, zz + 0.02), false, 0.5)
	# glazing for windows (sash style) in openings
	for o: Dictionary in south_ops:
		if o.y0 > 0.1:
			var cx: float = CX0 + (o.x0 + o.x1) * 0.5
			var w: float = o.x1 - o.x0
			var n := maxi(1, int(round(w / 1.8)))
			for k in n:
				Kit.sash_window(B, Vector3(cx - w * 0.5 + w / n * (k + 0.5), y0 + o.y0, CZ1 + 0.1), w / n, o.y1 - o.y0, Vector3(0, 0, 1), "school", false)
	for o: Dictionary in north_ops:
		if o.y0 > 0.1:
			var cx: float = CX0 + (o.x0 + o.x1) * 0.5
			var w: float = o.x1 - o.x0
			var n := maxi(1, int(round(w / 1.8)))
			for k in n:
				Kit.sash_window(B, Vector3(cx - w * 0.5 + w / n * (k + 0.5), y0 + o.y0, CZ0 - 0.1), w / n, o.y1 - o.y0, Vector3(0, 0, -1), "frosted", false)
	# interior skirting
	_boxc("skirting", Color(0.2, 0.2, 0.2), Vector3(CX0 + 0.15, y0, CZ1 - 0.2), Vector3(CX1 - 0.15, y0 + 0.12, CZ1 - 0.15))
	# ceiling lights
	for x in range(-22, 24, 4):
		for zz: float in [-47.0, -40.0, -33.0]:
			if x > STAIR_X0 + 5 and absf(zz - Z) < 3.0: continue
			_fixture(Vector3(x, y0 + CEIL - 0.06, zz), 1.2)

func _free_passage() -> void:
	# floor guide (tactile) line through the passage
	B.add_box_mat("tactile", Mats.solid_color(Color(0.85, 0.7, 0.15), 0.55), Vector3(0, y0 + 0.012, (CZ0 + CZ1) * 0.5), Vector3(0.3, 0.012, CZ1 - CZ0 - 0.6))
	# hanging direction signs
	for zz: float in [-46.0, -34.0]:
		_boxc("sign_dark", Color(0.08, 0.1, 0.14), Vector3(-2.2, y0 + 2.75, zz - 0.04), Vector3(2.2, y0 + 3.15, zz + 0.04))
		B.add_cylinder("metal_dark", Vector3(-1.6, y0 + 3.15, zz), Vector3(-1.6, y0 + CEIL, zz), 0.012, 0.012, 5, false)
		B.add_cylinder("metal_dark", Vector3(1.6, y0 + 3.15, zz), Vector3(1.6, y0 + CEIL, zz), 0.012, 0.012, 5, false)
	_label("← きっぷうりば    のりば →", Vector3(0, y0 + 2.95, -33.95), 0.0, 0.0042, Color(0.95, 0.95, 0.9))
	_label("← 南口 ・ 駅前広場", Vector3(0, y0 + 2.95, -34.05), PI, 0.0042, Color(0.95, 0.95, 0.9))
	_label("北口 ・ 朝霧川 →", Vector3(0, y0 + 2.95, -46.05), PI, 0.0042, Color(0.95, 0.95, 0.9))
	_label("← のりば    きっぷうりば →", Vector3(0, y0 + 2.95, -45.95), 0.0, 0.0042, Color(0.95, 0.95, 0.9))
	# community board on the passage wall (west side of passage, facing east)
	_boxc("board_cork", Color(0.55, 0.42, 0.28), Vector3(-5.2, y0 + 1.0, -50.4), Vector3(-5.05, y0 + 2.1, -48.6))
	for k in 5:
		var c: Color = [Color(0.95, 0.93, 0.85), Color(0.85, 0.9, 0.95), Color(0.98, 0.88, 0.8), Color(0.9, 0.95, 0.85), Color(0.97, 0.97, 0.97)][k]
		_boxc("poster_%d" % k, c, Vector3(-5.04, y0 + 1.15 + (k % 2) * 0.45, -50.25 + k * 0.33), Vector3(-5.03, y0 + 1.55 + (k % 2) * 0.45, -50.0 + k * 0.33 + 0.05))

func _west_rooms() -> void:
	var h := CEIL
	# ticket office (駅務室): x CX0..-12, z CZ0..-41
	Kit.wall_with_openings(B, body, Vector3(-12.0, y0, CZ0), Vector3(-12.0, y0, -41.0), h, 0.18, "plaster_white",
		[{"x0": 2.5, "x1": 5.0, "y0": 0.9, "y1": 2.1}])
	Kit.wall_with_openings(B, body, Vector3(CX0, y0, -41.0), Vector3(-12.0, y0, -41.0), h, 0.18, "plaster_white",
		[{"x0": 11.0, "x1": 12.9, "y0": 0.0, "y1": 2.1}])
	# window counter with glass + speaking grille
	_boxc("counter", Color(0.42, 0.33, 0.24), Vector3(-12.45, y0, CZ0 + 2.5), Vector3(-11.6, y0 + 0.95, CZ0 + 5.0), true, 0.55)
	B.add_box("glass_clear", Vector3(-12.0, y0 + 1.5, CZ0 + 3.75), Vector3(0.02, 1.1, 2.5))
	_label("きっぷうりば", Vector3(-11.88, y0 + 2.35, CZ0 + 3.75), PI * 0.5, 0.0045)
	# office interior hints: desks, shelves, a kettle glow
	_boxc("desk", Color(0.5, 0.52, 0.5), Vector3(-17.0, y0, -48.5), Vector3(-14.0, y0 + 0.72, -47.2), true, 0.5, 0.3)
	_boxc("shelf", Color(0.3, 0.32, 0.33), Vector3(-25.6, y0, -50.5), Vector3(-25.2, y0 + 2.0, -44.0), true, 0.5, 0.4)
	# ticket machines (3) along the office's east wall, fare chart above
	for k in 3:
		var zc := -44.6 + k * 1.15
		_boxc("tm_body", Color(0.82, 0.82, 0.8), Vector3(-11.9, y0, zc - 0.48), Vector3(-11.25, y0 + 1.55, zc + 0.48), true, 0.4, 0.2)
		_boxc("tm_screen", Color(0.12, 0.25, 0.35), Vector3(-11.26, y0 + 0.95, zc - 0.3), Vector3(-11.22, y0 + 1.3, zc + 0.3), false, 0.1)
		B.add_box_mat("tm_glow", Mats.emissive(Color(0.45, 0.75, 0.9), 0.8), Vector3(-11.21, y0 + 1.12, zc), Vector3(0.01, 0.3, 0.52))
		_boxc("tm_slot", Color(0.1, 0.1, 0.1), Vector3(-11.26, y0 + 0.7, zc - 0.1), Vector3(-11.22, y0 + 0.75, zc + 0.1))
	# fare chart (運賃表) — fictional stations
	_boxc("fare_bg", Color(0.96, 0.96, 0.94), Vector3(-11.95, y0 + 1.85, -45.4), Vector3(-11.9, y0 + 3.3, -41.3), false, 0.6)
	var fares := "運賃表（大人）\n西ヶ原 ─ 450   山辺 ─ 380   千歳橋 ─ 290\n小松原 ─ 210   【朝霧】   汐見台 ─ 210\n汐見 ─ 290   湊口 ─ 380   終点 港町 ─ 520"
	_label(fares, Vector3(-11.88, y0 + 2.58, -43.35), PI * 0.5, 0.0028, Color(0.1, 0.12, 0.16), 64)
	# waiting room (待合室): glass partition x -24..-14, z -39..-29
	var wz0 := -39.0
	_boxc("wr_frame", Color(0.6, 0.62, 0.62), Vector3(-24.0, y0, wz0 - 0.05), Vector3(-14.0, y0 + 0.5, wz0 + 0.05), true, 0.4, 0.5)
	B.add_box("glass_clear", Vector3(-19.0, y0 + 1.6, wz0), Vector3(10.0, 2.2, 0.02))
	Kit.add_box_collider(body, Vector3(-19.0, y0 + 1.6, wz0), Vector3(10.0, 2.2, 0.06))
	_boxc("wr_head", Color(0.6, 0.62, 0.62), Vector3(-24.0, y0 + 2.7, wz0 - 0.05), Vector3(-14.0, y0 + CEIL, wz0 + 0.05), false, 0.4, 0.5)
	# east glass wall with sliding door gap (z -33.8..-32.2)
	_boxc("wr_frame", Color(0.6, 0.62, 0.62), Vector3(-14.05, y0, wz0), Vector3(-13.95, y0 + 0.5, -33.8), true, 0.4, 0.5)
	B.add_box("glass_clear", Vector3(-14.0, y0 + 1.6, (wz0 - 33.8) * 0.5), Vector3(0.02, 2.2, 33.8 - (-wz0)))
	Kit.add_box_collider(body, Vector3(-14.0, y0 + 1.6, (wz0 - 33.8) * 0.5), Vector3(0.06, 2.2, absf(wz0 + 33.8)))
	_boxc("wr_frame", Color(0.6, 0.62, 0.62), Vector3(-14.05, y0, -32.2), Vector3(-13.95, y0 + 2.7, CZ1 - 0.15), true, 0.4, 0.5)
	_boxc("wr_head", Color(0.6, 0.62, 0.62), Vector3(-14.05, y0 + 2.7, wz0), Vector3(-13.95, y0 + CEIL, CZ1), false)
	_label("待合室", Vector3(-13.9, y0 + 2.95, -36.5), PI * 0.5, 0.004)
	# benches along the walls
	for bz: float in [-37.8, -35.6]:
		_bench(Vector3(-23.1, y0, bz + 1.0), PI * 0.5, 2.0)
	_bench(Vector3(-19.0, y0, -38.3), 0.0, 3.0)
	# kerosene stove in the middle, timetable on the wall
	# round kerosene stove: drum body, grille window, top plate with a kettle
	var sc := Vector3(-19.0, y0, -34.2)
	B.add_cylinder_mat("stove_body", Mats.solid_color(Color(0.62, 0.6, 0.52), 0.45, 0.4), sc, sc + Vector3(0, 0.62, 0), 0.24, 0.24, 18, true)
	B.add_cylinder_mat("stove_glow", Mats.emissive(Color(1.0, 0.42, 0.12), 2.2), sc + Vector3(0, 0.22, 0), sc + Vector3(0, 0.46, 0), 0.245, 0.245, 18, false)
	B.add_cylinder("metal_dark", sc + Vector3(0, 0.62, 0), sc + Vector3(0, 0.66, 0), 0.3, 0.3, 18, true)
	B.add_cylinder_mat("kettle", Mats.solid_color(Color(0.75, 0.75, 0.73), 0.25, 0.85), sc + Vector3(0.05, 0.66, 0), sc + Vector3(0.05, 0.84, 0), 0.12, 0.08, 14, true)
	Kit.add_box_collider(body, sc + Vector3(0, 0.33, 0), Vector3(0.6, 0.66, 0.6))
	var stove_l := OmniLight3D.new()
	stove_l.position = sc + Vector3(0, 0.4, 0)
	stove_l.light_color = Color(1.0, 0.55, 0.25)
	stove_l.omni_range = 2.5
	stove_l.light_energy = 0.6
	add_child(stove_l)
	_boxc("tt_board", Color(0.97, 0.97, 0.95), Vector3(-25.8, y0 + 1.3, -36.5), Vector3(-25.75, y0 + 2.5, -33.5), false, 0.6)
	_label("時刻表\n上り 西ヶ原方面　  下り 汐見方面\n 6 │ 12 48　　　 6 │ 05 41\n 7 │ 18 46　　　 7 │ 15 52\n 8 │ 20　　　　　 8 │ 30\n 9 │ 25　　　　　 9 │ 33\n…", Vector3(-25.73, y0 + 1.9, -35.0), PI * 0.5, 0.0022, Color(0.12, 0.12, 0.15))
	# tourist posters (original): river mist, shrine steps
	_boxc("poster_a", Color(0.55, 0.68, 0.75), Vector3(-25.8, y0 + 1.2, -31.8), Vector3(-25.75, y0 + 2.3, -30.4))
	_label("朝霧の里\n霧の朝に、会いにきて", Vector3(-25.73, y0 + 1.55, -31.1), PI * 0.5, 0.0024, Color(0.98, 0.98, 1.0))
	# kiosk (売店) x -12..-6, z -33..-29: counter facing the passage
	_boxc("kiosk_wall", Color(0.85, 0.82, 0.74), Vector3(-12.0, y0, -33.1), Vector3(-6.0, y0 + CEIL, -32.95), true)
	_boxc("kiosk_wall", Color(0.85, 0.82, 0.74), Vector3(-12.1, y0, -33.0), Vector3(-11.95, y0 + CEIL, CZ1), true)
	_boxc("kiosk_counter", Color(0.55, 0.38, 0.22), Vector3(-6.6, y0, -32.9), Vector3(-6.0, y0 + 1.0, -29.6), true, 0.5)
	_boxc("kiosk_shutter_box", Color(0.6, 0.6, 0.6), Vector3(-6.2, y0 + 2.3, -33.0), Vector3(-5.9, y0 + 2.6, -29.2), false, 0.5, 0.5)
	for k in 4:
		var c: Color = [Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.8), Color(0.95, 0.8, 0.2), Color(0.3, 0.65, 0.35)][k]
		_boxc("goods_%d" % k, c, Vector3(-6.55, y0 + 1.0, -32.6 + k * 0.75), Vector3(-6.1, y0 + 1.12 + (k % 2) * 0.06, -32.1 + k * 0.75))
	_boxc("kiosk_shelf", Color(0.5, 0.36, 0.22), Vector3(-11.9, y0, -32.8), Vector3(-11.4, y0 + 2.0, -29.4), true)
	_label("売店", Vector3(-5.88, y0 + 2.45, -31.0), PI * 0.5, 0.005, Color(0.95, 0.95, 0.95))
	# coin lockers + toilets entrance on the passage west wall (x -5.2..)
	for k in 3:
		_boxc("locker", Color(0.7, 0.72, 0.68), Vector3(-5.6, y0, -40.5 + k * 0.9), Vector3(-5.1, y0 + 1.8, -39.65 + k * 0.9), true, 0.45, 0.4)
		for r in 4:
			_boxc("locker_door", Color(0.64, 0.66, 0.62), Vector3(-5.1, y0 + 0.05 + r * 0.44, -40.45 + k * 0.9), Vector3(-5.08, y0 + 0.45 + r * 0.44, -39.7 + k * 0.9))
	_boxc("wc_wall", Color(0.82, 0.82, 0.8), Vector3(-12.0, y0, -41.0), Vector3(-11.85, y0 + CEIL, -38.9), true)
	_label("お手洗い →", Vector3(-6.2, y0 + 2.5, -41.0 + 0.11), 0.0, 0.0035, Color(0.15, 0.15, 0.15))

func _bench(p: Vector3, yaw: float, w: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := Mats.solid_color(Color(0.55, 0.36, 0.22), 0.55)
	for i in 3:
		B.add_box_mat("bench_wood", seat, p + b * Vector3(0, 0.44, -0.12 + i * 0.13), Vector3(w, 0.04, 0.1), b)
	B.add_box_mat("bench_wood", seat, p + b * Vector3(0, 0.8, -0.28), Vector3(w, 0.12, 0.03), b)
	for sx: float in [-w * 0.42, w * 0.42]:
		B.add_box("metal_dark", p + b * Vector3(sx, 0.22, 0), Vector3(0.05, 0.44, 0.45), b)
		B.add_box("metal_dark", p + b * Vector3(sx, 0.62, -0.28), Vector3(0.05, 0.4, 0.04), b)
	Kit.add_box_collider(body, p + b * Vector3(0, 0.25, -0.05), Vector3(w, 0.5, 0.5), b)

func _gates_and_paid_area() -> void:
	# gate cabinets at x GATE_X, lanes run east-west
	var zs := [-46.0, -44.8, -43.6, -42.4, -41.2]
	for i in zs.size():
		var zc: float = zs[i]
		_boxc("gate_body", Color(0.78, 0.8, 0.82), Vector3(GATE_X, y0, zc - 0.15), Vector3(GATE_X + 1.3, y0 + 1.0, zc + 0.15), true, 0.35, 0.3)
		_boxc("gate_top", Color(0.25, 0.27, 0.3), Vector3(GATE_X, y0 + 1.0, zc - 0.16), Vector3(GATE_X + 1.3, y0 + 1.04, zc + 0.16), false, 0.3)
		B.add_box_mat("gate_ok", Mats.emissive(Color(0.3, 0.9, 0.45), 1.2), Vector3(GATE_X + 0.15, y0 + 1.045, zc), Vector3(0.12, 0.01, 0.12))
		if i < zs.size() - 1:
			# flap doors (open)
			_boxc("gate_flap", Color(0.85, 0.35, 0.2), Vector3(GATE_X + 0.6, y0 + 0.55, zc + 0.15), Vector3(GATE_X + 0.64, y0 + 0.85, zc + 0.3))
	# fences closing the gate line: north to wall, south to the staffed booth
	_boxc("fence", Color(0.72, 0.74, 0.76), Vector3(GATE_X + 0.5, y0, CZ0 + 0.15), Vector3(GATE_X + 0.56, y0 + 1.1, -46.15), true, 0.3, 0.6)
	_boxc("fence", Color(0.72, 0.74, 0.76), Vector3(GATE_X + 0.5, y0, -41.05), Vector3(GATE_X + 0.56, y0 + 1.1, -38.2), true, 0.3, 0.6)
	# staffed booth (有人改札) x 5..7.6, z -38.2..-34.0
	_boxc("booth", Color(0.82, 0.8, 0.72), Vector3(GATE_X, y0, -38.2), Vector3(GATE_X + 2.6, y0 + 1.05, -34.0), true, 0.5)
	B.add_box("glass_clear", Vector3(GATE_X + 1.3, y0 + 1.8, -38.15), Vector3(2.6, 1.5, 0.02))
	B.add_box("glass_clear", Vector3(GATE_X + 0.02, y0 + 1.8, -36.1), Vector3(0.02, 1.5, 4.2))
	_boxc("booth_roof", Color(0.82, 0.8, 0.72), Vector3(GATE_X, y0 + 2.55, -38.2), Vector3(GATE_X + 2.6, y0 + 2.7, -34.0))
	_label("改札口", Vector3(GATE_X - 0.02, y0 + 2.9, -43.6), -PI * 0.5, 0.0045)
	_boxc("fence", Color(0.72, 0.74, 0.76), Vector3(GATE_X + 0.5, y0, -34.0), Vector3(GATE_X + 0.56, y0 + 1.1, CZ1 - 0.15), true, 0.3, 0.6)
	# platform info over the gates
	_boxc("info_dark", Color(0.06, 0.06, 0.07), Vector3(GATE_X - 0.08, y0 + 3.0, -45.5), Vector3(GATE_X - 0.02, y0 + 3.45, -41.6))
	_label("1番線  普通 汐見　　  2番線  普通 西ヶ原", Vector3(GATE_X - 0.1, y0 + 3.22, -43.55), -PI * 0.5, 0.0026, Color(1.0, 0.65, 0.2))
	# paid-area bench & poster
	_bench(Vector3(20.0, y0, -48.6), 0.0, 2.4)

func _stairs_and_lift() -> void:
	var top := RailLine.PLAT_Y
	var rise := top - y0
	var steps := int(round(rise / 0.172))
	var sh := rise / steps
	var n1 := steps / 2
	var n2 := steps - n1
	var run := 0.3
	var x_land0 := STAIR_X0 + n1 * run
	var x_land1 := x_land0 + 1.6
	var x_top := x_land1 + n2 * run
	_stair_top_x = x_top
	var y_land := y0 + n1 * sh
	Kit.stairs(B, body, Vector3(STAIR_X0, y0, Z), Vector3(x_land0, y_land, Z), STAIR_W, "concrete")
	_box("concrete", Vector3(x_land0, y_land - 0.25, Z - STAIR_W * 0.5), Vector3(x_land1, y_land, Z + STAIR_W * 0.5), true)
	Kit.stairs(B, body, Vector3(x_land1, y_land, Z), Vector3(x_top, top, Z), STAIR_W, "concrete")
	# stair side walls (solid below, open above with handrails)
	for sg: float in [-1.0, 1.0]:
		var wz := Z + sg * (STAIR_W * 0.5 + 0.08)
		Kit.railing(B, Vector3(STAIR_X0, y0 + 0.0, wz - sg * 0.1), Vector3(x_land0, y_land, wz - sg * 0.1), 0.85, "pipe")
		Kit.railing(B, Vector3(x_land1, y_land, wz - sg * 0.1), Vector3(x_top, top, wz - sg * 0.1), 0.85, "pipe")
		_box("plaster_white", Vector3(STAIR_X0, y0, wz - 0.08), Vector3(x_top, y0 + 1.1, wz + 0.08), true)
		# side wall of the stair void up to the platform underside
		_box("plaster_white", Vector3(x_land0 - 2.0, y0 + CEIL, wz - 0.08), Vector3(x_top, top - 0.16, wz + 0.08), false)
		Kit.add_box_collider(body, Vector3((STAIR_X0 + x_top) * 0.5, (y0 + top) * 0.5 + 0.6, wz), Vector3(x_top - STAIR_X0, top - y0 + 1.2, 0.16))
	_label("のりば  1・2番線 ↑", Vector3(STAIR_X0 - 0.05, y0 + 2.7, Z), -PI * 0.5, 0.004)
	# lift shaft (glass) next to the stair foot
	var lx0 := 18.0; var lx1 := 20.4; var lz0 := Z + 2.4; var lz1 := Z + 4.6
	_boxc("lift_frame", Color(0.5, 0.52, 0.55), Vector3(lx0, y0, lz0), Vector3(lx1, y0 + 2.3, lz0 + 0.1), true, 0.35, 0.6)
	B.add_box("glass_clear", Vector3((lx0 + lx1) * 0.5, (y0 + top) * 0.5 + 1.2, lz1), Vector3(lx1 - lx0, top - y0 + 2.4, 0.03))
	B.add_box("glass_clear", Vector3(lx1, (y0 + top) * 0.5 + 1.2, (lz0 + lz1) * 0.5), Vector3(0.03, top - y0 + 2.4, lz1 - lz0))
	_boxc("lift_doors", Color(0.7, 0.72, 0.74), Vector3(lx0 - 0.02, y0, lz0 + 0.4), Vector3(lx0 + 0.02, y0 + 2.1, lz1 - 0.4), true, 0.25, 0.85)
	_boxc("lift_cab", Color(0.75, 0.76, 0.78), Vector3(lx0 + 0.1, y0 + 0.05, lz0 + 0.1), Vector3(lx1 - 0.1, y0 + 2.2, lz1 - 0.1), false, 0.3, 0.7)
	Kit.add_box_collider(body, Vector3((lx0 + lx1) * 0.5, (y0 + top) * 0.5, (lz0 + lz1) * 0.5), Vector3(lx1 - lx0, top - y0, lz1 - lz0))

# ------------------------------------------------------------------ platform level
func _platform() -> void:
	var py := RailLine.PLAT_Y
	var deck_bot := RailLine.DECK - 0.75 - 0.6
	var sx0 := RailLine.station_x0()
	var sx1 := RailLine.station_x1()
	var hw := RailLine.PLAT_WALL
	var ew := RailLine.PLAT_EDGE
	var hole_x0 := _stair_top_x - 10.0
	var hole_x1 := _stair_top_x
	var hz0 := Z - STAIR_W * 0.5 - 0.15
	var hz1 := Z + STAIR_W * 0.5 + 0.15
	# deck centre strip where there is no platform
	_box("concrete", Vector3(sx0, deck_bot, Z - hw), Vector3(PLAT_X0, RailLine.DECK - 0.75, Z + hw))
	_box("concrete", Vector3(PLAT_X1, deck_bot, Z - hw), Vector3(sx1, RailLine.DECK - 0.75, Z + hw))
	# platform body (side walls set back under the coping) around the stair hole
	var segs := [
		[Vector3(PLAT_X0, deck_bot, Z - hw), Vector3(hole_x0, py - 0.15, Z + hw)],
		[Vector3(hole_x1, deck_bot, Z - hw), Vector3(PLAT_X1, py - 0.15, Z + hw)],
		[Vector3(hole_x0, deck_bot, Z - hw), Vector3(hole_x1, py - 0.15, hz0)],
		[Vector3(hole_x0, deck_bot, hz1), Vector3(hole_x1, py - 0.15, Z + hw)],
	]
	for s: Array in segs:
		_box("concrete_old", s[0], s[1], true)
	# coping slab + surface
	var csegs := [
		[Vector3(PLAT_X0, py - 0.15, Z - ew), Vector3(hole_x0, py, Z + ew)],
		[Vector3(hole_x1, py - 0.15, Z - ew), Vector3(PLAT_X1, py, Z + ew)],
		[Vector3(hole_x0, py - 0.15, Z - ew), Vector3(hole_x1, py, hz0)],
		[Vector3(hole_x0, py - 0.15, hz1), Vector3(hole_x1, py, Z + ew)],
	]
	for s: Array in csegs:
		B.add_box_mat("plat_surface", Mats.solid_color(Color(0.58, 0.57, 0.54), 0.75), (s[0] + s[1]) * 0.5, s[1] - s[0])
		Kit.add_box_collider(body, (s[0] + s[1]) * 0.5, s[1] - s[0])
	# edge: white line + yellow tactile strip
	for sg: float in [-1.0, 1.0]:
		var ez := Z + sg * ew
		_boxc("edge_white", Color(0.92, 0.92, 0.9), Vector3(PLAT_X0, py, ez - sg * 0.12 - 0.06), Vector3(PLAT_X1, py + 0.006, ez - sg * 0.12 + 0.06), false, 0.6)
		_boxc("tactile", Color(0.88, 0.72, 0.12), Vector3(PLAT_X0, py, ez - sg * 0.95 - 0.15), Vector3(PLAT_X1, py + 0.012, ez - sg * 0.95 + 0.15), false, 0.55)
		# invisible safety wall so the player cannot step onto the tracks
		Kit.add_box_collider(body, Vector3(0, py + 0.8, ez + sg * 0.05), Vector3(PLAT_X1 - PLAT_X0, 1.6, 0.1))
		# drain/refuge shadow under the coping
		_boxc("refuge", Color(0.08, 0.08, 0.08), Vector3(PLAT_X0, py - 0.9, Z + sg * (hw + 0.01) - 0.01), Vector3(PLAT_X1, py - 0.2, Z + sg * (hw + 0.01) + 0.01))
	# platform ends: ramps down + fences
	for ex: float in [PLAT_X0, PLAT_X1]:
		var sg := -1.0 if ex < 0 else 1.0
		Kit.railing(B, Vector3(ex, py, Z - ew + 0.3), Vector3(ex, py, Z + ew - 0.3), 1.1, "pipe")
		Kit.add_box_collider(body, Vector3(ex, py + 0.8, Z), Vector3(0.1, 1.6, ew * 2.0))
	# stair-hole railings (west side + both long sides)
	Kit.railing(B, Vector3(hole_x0, py, hz0), Vector3(hole_x0, py, hz1), 1.1, "pipe")
	Kit.railing(B, Vector3(hole_x0, py, hz0), Vector3(hole_x1 - 0.2, py, hz0), 1.1, "pipe")
	Kit.railing(B, Vector3(hole_x0, py, hz1), Vector3(hole_x1 - 0.2, py, hz1), 1.1, "pipe")
	_box("plaster_white", Vector3(hole_x0, py, hz0 - 0.05), Vector3(hole_x1 - 0.2, py + 0.9, hz0 + 0.05), true)
	_box("plaster_white", Vector3(hole_x0, py, hz1 - 0.05), Vector3(hole_x1 - 0.2, py + 0.9, hz1 + 0.05), true)
	_box("plaster_white", Vector3(hole_x0 - 0.05, py, hz0), Vector3(hole_x0 + 0.05, py + 0.9, hz1), true)
	# the unused east end (built for 4-car trains): roped off, weeds in the joints
	var ux0 := 36.0
	_boxc("rope", Color(0.85, 0.75, 0.2), Vector3(ux0, py + 0.75, Z - ew + 0.4), Vector3(ux0 + 0.03, py + 0.79, Z + ew - 0.4))
	for zz: float in [Z - ew + 0.4, Z + ew - 0.4]:
		B.add_cylinder("metal_dark", Vector3(ux0, py, zz), Vector3(ux0, py + 0.9, zz), 0.03, 0.03, 6, true)
	_label("この先 立入禁止", Vector3(ux0 - 0.03, py + 1.05, Z), -PI * 0.5, 0.0035, Color(0.7, 0.1, 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 60:
		var wx := rng.randf_range(ux0 + 0.5, PLAT_X1 - 0.3)
		var wz := Z + rng.randf_range(-ew + 0.2, ew - 0.2)
		B.add_box("moss", Vector3(wx, py + 0.02, wz), Vector3(rng.randf_range(0.1, 0.35), 0.04, rng.randf_range(0.05, 0.2)))

func _platform_roof() -> void:
	var py := RailLine.PLAT_Y
	var col_xs := [-24.0, -16.0, -8.0, 0.0, 8.0, 28.0]
	var ry_edge := py + 3.65
	var ry_mid := py + 3.35
	var rw := RailLine.PLAT_EDGE + 0.4
	for cx: float in col_xs:
		var bx := cx
		B.add_box("steel_painted_green", Vector3(bx, py + 1.6, Z), Vector3(0.3, 3.2, 0.3))
		Kit.add_box_collider(body, Vector3(bx, py + 1.6, Z), Vector3(0.3, 3.2, 0.3))
		# Y arms
		for sg: float in [-1.0, 1.0]:
			var a := Vector3(bx, py + 3.1, Z)
			var b := Vector3(bx, ry_edge - 0.12, Z + sg * (rw - 0.3))
			var d := b - a
			var mid := (a + b) * 0.5
			var f := d.normalized()
			var side := Vector3.RIGHT
			B.add_box("steel_painted_green", mid, Vector3(0.22, 0.26, d.length()), Basis(side, f.cross(side) * -1.0, f).orthonormalized())
	# roof panels sloping to the centre gutter (butterfly), fascia, gutter
	for sg: float in [-1.0, 1.0]:
		var p0 := Vector3(ROOF_X0, ry_mid, Z)
		var p1 := Vector3(ROOF_X1, ry_mid, Z)
		var p2 := Vector3(ROOF_X1, ry_edge, Z + sg * rw)
		var p3 := Vector3(ROOF_X0, ry_edge, Z + sg * rw)
		B.add_quad("sheet_metal_roof", p0, p1, p2, p3, Vector3(0, 1, 0))
		B.add_quad("plaster_white", p0 - Vector3(0, 0.08, 0), p1 - Vector3(0, 0.08, 0), p2 - Vector3(0, 0.08, 0), p3 - Vector3(0, 0.08, 0), Vector3(0, -1, 0))
		B.add_box("steel_painted_green", Vector3((ROOF_X0 + ROOF_X1) * 0.5, ry_edge - 0.05, Z + sg * rw), Vector3(ROOF_X1 - ROOF_X0, 0.35, 0.06))
		# lights along each edge
		for x in range(int(ROOF_X0) + 2, int(ROOF_X1) - 1, 5):
			_fixture(Vector3(x, ry_edge - 0.35, Z + sg * (rw - 1.0)), 1.2)
	B.add_box("metal_dark", Vector3((ROOF_X0 + ROOF_X1) * 0.5, ry_mid - 0.05, Z), Vector3(ROOF_X1 - ROOF_X0, 0.14, 0.3))
	# stair cover roof east of the main roof is covered (ROOF_X1 > stair top)

func _platform_furniture() -> void:
	var py := RailLine.PLAT_Y
	# station-name boards (駅名標), double sided, at x -32 and 22
	for bx: float in [-32.0, 22.0]:
		for sg: float in [-1.0, 1.0]:
			pass
		B.add_cylinder("metal_dark", Vector3(bx - 1.2, py, Z), Vector3(bx - 1.2, py + 2.4, Z), 0.04, 0.04, 6, true)
		B.add_cylinder("metal_dark", Vector3(bx + 1.2, py, Z), Vector3(bx + 1.2, py + 2.4, Z), 0.04, 0.04, 6, true)
		_boxc("ekimei_bg", Color(0.97, 0.97, 0.96), Vector3(bx - 1.35, py + 1.4, Z - 0.04), Vector3(bx + 1.35, py + 2.35, Z + 0.04), true, 0.5)
		_boxc("ekimei_band", Color(0.08, 0.27, 0.2), Vector3(bx - 1.35, py + 1.55, Z - 0.05), Vector3(bx + 1.35, py + 1.7, Z + 0.05), false, 0.5)
		for face: float in [-1.0, 1.0]:
			var yaw := 0.0 if face > 0 else PI
			var zf := Z + face * 0.051
			_label("あさぎり", Vector3(bx, py + 2.05, zf), yaw, 0.0075, Color(0.08, 0.08, 0.1), 72)
			_label("朝霧　ASAGIRI", Vector3(bx, py + 1.82, zf), yaw, 0.0028, Color(0.15, 0.15, 0.18))
			var left := "にしがはら ←" if face > 0 else "しおみだい →"
			var right := "→ しおみだい" if face > 0 else "← にしがはら"
			_label(left, Vector3(bx - 0.85 * face, py + 1.47, zf + face * 0.002), yaw, 0.0022, Color(0.95, 0.95, 0.95))
			_label(right, Vector3(bx + 0.85 * face, py + 1.47, zf + face * 0.002), yaw, 0.0022, Color(0.95, 0.95, 0.95))
	# benches back to back on the centre line
	for bx: float in [-20.0, -12.0, -4.0, 30.0]:
		_bench(Vector3(bx, py, Z - 0.35), PI, 2.2)
		_bench(Vector3(bx, py, Z + 0.35), 0.0, 2.2)
	# hanging departure board
	_boxc("dep_board", Color(0.05, 0.05, 0.06), Vector3(2.0, py + 2.6, Z - 0.1), Vector3(6.0, py + 3.1, Z + 0.1), false, 0.4)
	for face: float in [-1.0, 1.0]:
		_label("普通  汐見台方面   10:52\n普通  西ヶ原方面   11:07", Vector3(4.0, py + 2.85, Z + face * 0.102), 0.0 if face > 0 else PI, 0.0022, Color(1.0, 0.62, 0.15))
	B.add_cylinder("metal_dark", Vector3(2.3, py + 3.1, Z), Vector3(2.3, py + 3.35, Z), 0.015, 0.015, 5, false)
	B.add_cylinder("metal_dark", Vector3(5.7, py + 3.1, Z), Vector3(5.7, py + 3.35, Z), 0.015, 0.015, 5, false)
	# clock on a column
	B.add_cylinder_mat("clock_face", Mats.solid_color(Color(0.96, 0.96, 0.94), 0.4), Vector3(-8.0, py + 2.75, Z - 0.16), Vector3(-8.0, py + 2.75, Z - 0.22), 0.25, 0.25, 16, true)
	B.add_cylinder_mat("clock_face", Mats.solid_color(Color(0.96, 0.96, 0.94), 0.4), Vector3(-8.0, py + 2.75, Z + 0.16), Vector3(-8.0, py + 2.75, Z + 0.22), 0.25, 0.25, 16, true)
	# vending machine, bins, waiting shelter
	Kit.vending_machine(self, Vector3(-27.5, py, Z + 1.2), Vector3(0, 0, 1))
	for bx: float in [-14.0, 6.0]:
		_boxc("bin", Color(0.35, 0.45, 0.5), Vector3(bx - 0.25, py, Z - 1.6), Vector3(bx + 0.25, py + 0.9, Z - 1.2), true, 0.4, 0.4)
	var sx0 := -42.0; var sx1 := -36.0
	_boxc("shelter_frame", Color(0.6, 0.62, 0.62), Vector3(sx0, py, Z - 1.4), Vector3(sx1, py + 0.4, Z + 1.4), false, 0.4, 0.5)
	for sg: float in [-1.0, 1.0]:
		B.add_box("glass_clear", Vector3((sx0 + sx1) * 0.5, py + 1.4, Z + sg * 1.4), Vector3(sx1 - sx0, 2.0, 0.02))
		Kit.add_box_collider(body, Vector3((sx0 + sx1) * 0.5, py + 1.2, Z + sg * 1.4), Vector3(sx1 - sx0, 2.4, 0.06))
	B.add_box("glass_clear", Vector3(sx0, py + 1.4, Z), Vector3(0.02, 2.0, 2.8))
	Kit.add_box_collider(body, Vector3(sx0, py + 1.2, Z), Vector3(0.06, 2.4, 2.8))
	_boxc("shelter_roof", Color(0.6, 0.62, 0.62), Vector3(sx0 - 0.1, py + 2.4, Z - 1.5), Vector3(sx1 + 0.1, py + 2.5, Z + 1.5), false, 0.4, 0.5)
	_bench(Vector3((sx0 + sx1) * 0.5, py, Z - 1.0), 0.0, 4.0)

func _exterior() -> void:
	# station front (south): sign band, canopy, clock
	var band_y := y0 + 4.2
	_boxc("facade_band", Color(0.9, 0.88, 0.82), Vector3(-9.0, band_y, CZ1 + 0.15), Vector3(9.0, band_y + 1.1, CZ1 + 0.4), false, 0.6)
	_label("朝 霧 駅", Vector3(0, band_y + 0.62, CZ1 + 0.42), 0.0, 0.012, Color(0.1, 0.12, 0.12), 96)
	_label("ASAGIRI STATION", Vector3(0, band_y + 0.2, CZ1 + 0.42), 0.0, 0.004, Color(0.25, 0.27, 0.27))
	_boxc("canopy", Color(0.62, 0.64, 0.64), Vector3(-7.0, y0 + 3.25, CZ1), Vector3(7.0, y0 + 3.45, CZ1 + 3.2), false, 0.4, 0.5)
	for cx: float in [-6.5, 6.5]:
		B.add_cylinder("steel_painted_green", Vector3(cx, y0, CZ1 + 3.0), Vector3(cx, y0 + 3.25, CZ1 + 3.0), 0.08, 0.08, 10, true)
	_boxc("canopy_light", Color(0.95, 0.95, 0.9), Vector3(-5.0, y0 + 3.22, CZ1 + 1.5), Vector3(5.0, y0 + 3.25, CZ1 + 1.7))
	# north exit: smaller sign
	_boxc("facade_band_n", Color(0.9, 0.88, 0.82), Vector3(-5.0, y0 + 3.3, CZ0 - 0.4), Vector3(5.0, y0 + 4.0, CZ0 - 0.15), false, 0.6)
	_label("朝霧駅  北口", Vector3(0, y0 + 3.65, CZ0 - 0.42), PI, 0.006, Color(0.1, 0.12, 0.12))
	_boxc("canopy_n", Color(0.62, 0.64, 0.64), Vector3(-5.5, y0 + 3.1, CZ0 - 2.4), Vector3(5.5, y0 + 3.25, CZ0), false, 0.4, 0.5)
	# bicycle parking under the viaduct east of the station
	for k in 14:
		Kit.bicycle(B, Vector3(30.0 + k * 0.75, y0 - 0.15, CZ1 - 1.4), PI * 0.5 + (0.08 if k % 3 == 0 else 0.0), ["steel_painted_green", "metal_dark", "aluminium"][k % 3])
	_boxc("bike_rack", Color(0.5, 0.52, 0.54), Vector3(29.6, y0 - 0.15, CZ1 - 0.6), Vector3(41.0, y0 + 0.5, CZ1 - 0.55), false, 0.4, 0.6)
	_label("駐輪場", Vector3(35.0, y0 + 1.9, CZ1 - 0.5), 0.0, 0.004)

func _lights() -> void:
	# interior probe: kills the blue sky ambient indoors, gives warm fluorescent fill + local reflections
	var rp := ReflectionProbe.new()
	rp.position = Vector3(0, y0 + CEIL * 0.5, (CZ0 + CZ1) * 0.5)
	rp.size = Vector3(CX1 - CX0 + 0.3, CEIL + 1.0, CZ1 - CZ0 + 0.3)
	rp.blend_distance = 0.25
	rp.interior = true
	rp.box_projection = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.86, 0.84, 0.78)
	rp.ambient_color_energy = 0.55
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)
	var specs := [
		[Vector3(0, y0 + CEIL - 0.4, -40.0), 9.0, 1.2],
		[Vector3(-19.0, y0 + CEIL - 0.4, -34.0), 7.0, 0.9],
		[Vector3(14.0, y0 + CEIL - 0.4, -44.0), 9.0, 1.0],
		[Vector3(-17.0, y0 + CEIL - 0.4, -46.0), 7.0, 0.8],
		[Vector3(-10.0, RailLine.PLAT_Y + 3.0, Z), 14.0, 0.7],
		[Vector3(14.0, RailLine.PLAT_Y + 3.0, Z), 14.0, 0.7],
	]
	for s: Array in specs:
		var l := OmniLight3D.new()
		l.position = s[0]
		l.omni_range = s[1]
		l.light_energy = s[2]
		l.light_color = Color(0.93, 0.96, 1.0)
		l.shadow_enabled = false
		add_child(l)
		_lights_day.append(l)

func _markers() -> void:
	var defs := [
		["station_platform", Vector3(-30.0, RailLine.PLAT_Y, Z), 0.0],
		["station_gate", Vector3(2.0, y0, Z), -PI * 0.5],
		["station_front", Vector3(0.0, y0, CZ1 + 6.0), 0.0],
		["station_waiting", Vector3(-19.0, y0, -36.0), 0.0],
		["station_north", Vector3(0.0, y0, CZ0 - 5.0), PI],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var ints := [
		["timetable", "시간표 보기", Vector3(-25.4, y0 + 1.6, -35.0)],
		["fare_chart", "운임표 보기", Vector3(-11.5, y0 + 1.6, -43.35)],
		["stove", "난로 쬐기", Vector3(-19.0, y0 + 0.8, -33.4)],
		["community_board", "게시판 보기", Vector3(-4.8, y0 + 1.5, -49.5)],
		["ekimei", "역명판 보기", Vector3(-32.0, RailLine.PLAT_Y + 1.6, Z + 0.6)],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.name = "I_" + d[0]
		add_child(it)
