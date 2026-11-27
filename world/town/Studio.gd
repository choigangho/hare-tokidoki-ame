class_name Studio
extends Node3D
## 柳瀬写真館 — the photo studio on the corner where あさぎり通り meets the 県道.
## Footprint x 4.6..13.6, z 114..130; the front (z 130) faces the road and, across it, the 商店街前 bus stop.
## Ground floor: shop front room (z 124..130: display window, counter + ledger, album table, walls of portraits),
## portrait studio (z 117.5..124: backdrop, softboxes, camera), darkroom (z 114..117.5, door only).
## First floor is the family's flat (closed). In 2036 the front is shuttered with a closing notice.

const WY := TownPlan.WALK_Y
const X0 := 4.6
const X1 := 13.6
const ZB := 114.0
const ZP := 117.5      # darkroom partition
const ZM := 124.0      # front room / studio partition
const ZF := 130.0      # street front
const GF := 3.2        # ground floor storey height
const CEIL := 2.95     # interior ceiling
const H := 6.1         # eaves
const DOOR := [10.1, 11.5]
const WIN := [5.2, 9.6]

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var _lights: Array[Light3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 1979
	B = Kit.Batch.new()
	body = Kit.make_body(self, "wood", "StudioBody")
	_shell()
	_facade()
	_front_room()
	_gallery()
	_portrait_room()
	_garden()
	B.commit(self, "Studio")
	_era_2036()
	_lighting()
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("studio built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _bx(mat: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box(mat, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _bc(c: Color, mn: Vector3, mx: Vector3, rough := 0.6, metal := 0.0, collide := false) -> void:
	B.add_box_mat("st_" + c.to_html(false) + "_%.1f%.1f" % [rough, metal], Mats.solid_color(c, rough, metal), (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, WY + y, z)

func _label(text: String, pos: Vector3, facing: Vector3, size: float, col: Color, fs := 64, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = pos
	l.basis = Kit.facing_basis(facing)
	(parent if parent else self).add_child(l)
	return l

## framed photo: frame box + print face; `n` = outward normal (axis aligned)
func _frame(c: Vector3, n: Vector3, w: float, h: float, tone: Color) -> void:
	var t := 0.035
	var size := Vector3(w, h, t) if absf(n.z) > 0.5 else Vector3(t, h, w)
	B.add_box("wood_dark", c + n * t * 0.5, size)
	var inner := Vector3(w - 0.07, h - 0.07, 0.004) if absf(n.z) > 0.5 else Vector3(0.004, h - 0.07, w - 0.07)
	B.add_box_mat("print_" + tone.to_html(false), Mats.solid_color(tone, 0.5, 0.0), c + n * (t + 0.002), inner)

func _tone() -> Color:
	# sepia, black & white and faded colour prints
	match rng.randi() % 4:
		0: return Color(0.62, 0.52, 0.4).lerp(Color(0.85, 0.78, 0.65), rng.randf())
		1: return Color(0.3, 0.3, 0.3).lerp(Color(0.8, 0.8, 0.78), rng.randf())
		2: return Color(0.55, 0.45, 0.42).lerp(Color(0.7, 0.62, 0.5), rng.randf())
		_: return Color(0.45, 0.5, 0.55).lerp(Color(0.75, 0.68, 0.6), rng.randf())

# ------------------------------------------------------------------ shell
func _shell() -> void:
	var y0 := WY
	# floors: boards in the shop and studio, lino in the darkroom zone
	_bc(Color(0.52, 0.38, 0.26), _v(X0, 0.0, ZM), _v(X1, 0.02, ZF), 0.65)
	_bc(Color(0.45, 0.34, 0.25), _v(X0, 0.0, ZP), _v(X1, 0.02, ZM), 0.7)
	_bx("linoleum_grey", _v(X0, 0.0, ZB), _v(X1, 0.02, ZP))
	# front wall with display window + door, west wall with a street showcase recess, solid east/back walls
	Kit.wall_with_openings(B, body, Vector3(X0, y0, ZF), Vector3(X1, y0, ZF), GF, 0.22, "plaster_cream",
		[{"x0": WIN[0] - X0, "x1": WIN[1] - X0, "y0": 0.55, "y1": 2.4}, {"x0": DOOR[0] - X0, "x1": DOOR[1] - X0, "y0": 0.0, "y1": 2.25},
		 {"x0": 11.9 - X0, "x1": 13.1 - X0, "y0": 1.0, "y1": 2.2}])
	Kit.wall_with_openings(B, body, Vector3(X0, y0, ZB), Vector3(X0, y0, ZF), GF, 0.22, "plaster_cream", [])
	Kit.wall_with_openings(B, body, Vector3(X1, y0, ZF), Vector3(X1, y0, ZB), GF, 0.22, "plaster_cream", [{"x0": 2.0, "x1": 3.2, "y0": 1.2, "y1": 2.2}])
	Kit.wall_with_openings(B, body, Vector3(X1, y0, ZB), Vector3(X0, y0, ZB), GF, 0.22, "plaster_cream", [])
	# interior partitions (wallpaper) — doorway with curtain to the studio, a closed darkroom door
	Kit.wall_with_openings(B, body, Vector3(X0, y0, ZM), Vector3(X1, y0, ZM), CEIL, 0.12, "plaster_white", [{"x0": 1.4, "x1": 2.6, "y0": 0.0, "y1": 2.1}])
	Kit.wall_with_openings(B, body, Vector3(X0, y0, ZP), Vector3(X1, y0, ZP), CEIL, 0.12, "plaster_white", [])
	_bx("wood_dark", _v(11.3, 0.0, ZP + 0.06), _v(12.2, 2.0, ZP + 0.1))
	_bc(Color(0.85, 0.75, 0.6), _v(11.95, 1.0, ZP + 0.1), _v(12.05, 1.06, ZP + 0.13), 0.3, 0.8)
	B.add_box_mat("darkroom_lamp", Mats.emissive(Color(0.9, 0.1, 0.08), 1.5), _v(11.75, 2.25, ZP + 0.12), Vector3(0.36, 0.14, 0.06))
	_label("使用中", _v(11.75, 2.25, ZP + 0.155), Vector3(0, 0, 1), 0.0012, Color(1, 0.9, 0.85))
	# wainscot + skirting in the front room
	for zz: Array in [[X0 + 0.12, ZM + 0.07, X1 - 0.12, ZM + 0.1]]:
		_bc(Color(0.4, 0.28, 0.18), _v(zz[0], 0.02, zz[1]), _v(zz[2], 0.9, zz[3]), 0.6)
	_bc(Color(0.4, 0.28, 0.18), _v(X0 + 0.11, 0.02, ZM), _v(X0 + 0.14, 0.9, ZF - 0.12), 0.6)
	_bc(Color(0.4, 0.28, 0.18), _v(X1 - 0.14, 0.02, ZM), _v(X1 - 0.11, 0.9, ZF - 0.12), 0.6)
	# ceiling + upper storey mass + roof
	_bx("plaster_white", _v(X0, CEIL, ZB), _v(X1, CEIL + 0.06, ZF))
	_bx("plaster_cream", _v(X0, CEIL + 0.06, ZB), _v(X1, H, ZF))
	Kit.gable_roof(B, X0, ZB, X1, ZF, WY + H, 26.0, 0.45, "tile_roof_grey", "z", "plaster_cream")
	for k in 3:
		var wx := X0 + 1.3 + k * 2.8
		Kit.sash_window(B, Vector3(wx + 0.75, WY + GF + 0.75, ZF + 0.005), 1.5, 1.2, Vector3(0, 0, 1), "curtain" if k != 1 else "house", true)
	Kit.sash_window(B, Vector3(X0 - 0.005, WY + GF + 0.75, 120.0), 1.4, 1.1, Vector3(-1, 0, 0), "frosted", true)
	Kit.ac_unit(B, Vector3(X1 + 0.32, WY, 118.0), Vector3(1, 0, 0))
	Kit.meter_box(B, Vector3(X1 + 0.01, WY + 1.5, 121.0), Vector3(1, 0, 0))

func _facade() -> void:
	# timber framing on the front: posts, sill, pent roof over the shop front
	_bx("wood_dark", _v(X0 - 0.02, 0.0, ZF), _v(X0 + 0.14, GF, ZF + 0.14))
	_bx("wood_dark", _v(X1 - 0.14, 0.0, ZF), _v(X1 + 0.02, GF, ZF + 0.14))
	_bx("wood_dark", _v(X0, 2.4, ZF + 0.1), _v(X1, 2.55, ZF + 0.16))
	B.add_box("tile_roof_grey", _v((X0 + X1) * 0.5, GF + 0.12, ZF + 0.5), Vector3(X1 - X0 + 0.5, 0.08, 1.05), Basis(Vector3.RIGHT, 0.3))
	Kit.shop_sign(self, _v((X0 + X1) * 0.5, 2.82, ZF + 0.22), Vector3(0, 0, 1), "柳瀬写真館", 5.2, 0.62, Color(0.93, 0.9, 0.82), Color(0.28, 0.17, 0.1))
	_label("YANASE PHOTO STUDIO  est. 1958", _v((X0 + X1) * 0.5, 2.47, ZF + 0.17), Vector3(0, 0, 1), 0.0016, Color(0.9, 0.82, 0.6))
	# display window: frame, glass, gold lettering
	_bx("wood_dark", _v(WIN[0], 0.5, ZF - 0.05), _v(WIN[1], 0.58, ZF + 0.16))
	_bx("wood_dark", _v(WIN[0], 2.36, ZF - 0.05), _v(WIN[1], 2.42, ZF + 0.14))
	for mx: float in [WIN[0], (WIN[0] + WIN[1]) * 0.5, WIN[1]]:
		_bx("wood_dark", _v(mx - 0.04, 0.58, ZF + 0.02), _v(mx + 0.04, 2.36, ZF + 0.1))
	_bx("glass_clear", _v(WIN[0], 0.58, ZF + 0.05), _v(WIN[1], 2.36, ZF + 0.06))
	Kit.add_box_collider(body, _v((WIN[0] + WIN[1]) * 0.5, 1.47, ZF + 0.05), Vector3(WIN[1] - WIN[0], 1.8, 0.06))
	_label("記念撮影・証明写真\n七五三・成人式・ご家族の写真", _v((WIN[0] + WIN[1]) * 0.5, 2.1, ZF + 0.066), Vector3(0, 0, 1), 0.0019, Color(0.85, 0.7, 0.35))
	# sliding glass door (one leaf open), small east window
	_bx("wood_dark", _v(DOOR[0] - 0.05, 0.0, ZF - 0.05), _v(DOOR[0] + 0.03, 2.25, ZF + 0.12))
	_bx("wood_dark", _v(DOOR[1] - 0.03, 0.0, ZF - 0.05), _v(DOOR[1] + 0.05, 2.25, ZF + 0.12))
	_bx("wood_dark", _v(DOOR[0], 2.2, ZF - 0.05), _v(DOOR[1], 2.28, ZF + 0.12))
	var leaf_x := DOOR[1] - 0.7
	_bx("wood_dark", _v(leaf_x, 0.0, ZF - 0.11), _v(leaf_x + 0.7, 0.08, ZF - 0.07))
	_bx("wood_dark", _v(leaf_x, 2.12, ZF - 0.11), _v(leaf_x + 0.7, 2.2, ZF - 0.07))
	_bx("wood_dark", _v(leaf_x, 0.08, ZF - 0.11), _v(leaf_x + 0.05, 2.12, ZF - 0.07))
	_bx("glass_clear", _v(leaf_x + 0.05, 0.08, ZF - 0.095), _v(leaf_x + 0.7, 2.12, ZF - 0.085))
	_bx("glass_frosted", _v(11.9, 1.0, ZF + 0.0), _v(13.1, 2.2, ZF + 0.01))
	_label("営業中", _v(DOOR[0] + 0.35, 1.5, ZF + 0.13), Vector3(0, 0, 1), 0.0013, Color(0.7, 0.15, 0.1)).name = "OpenSign"
	_bc(Color(0.4, 0.4, 0.38), _v(DOOR[0] - 0.2, 0.0, ZF), _v(DOOR[1] + 0.2, 0.12, ZF + 0.6), 0.8, 0.0, true)
	# vertical corner sign facing the arcade, and the street showcase on the west wall
	var vs := Kit.shop_sign(self, _v(X0 - 0.45, 3.9, ZF - 0.6), Vector3(-1, 0, 0), "写真館", 0.5, 1.5, Color(0.93, 0.9, 0.82), Color(0.28, 0.17, 0.1), true)
	vs.name = "CornerSign"
	var sc0 := 125.4; var sc1 := 128.8
	_bx("wood_dark", _v(X0 - 0.3, 0.9, sc0), _v(X0 - 0.11, 2.3, sc1), true)
	_bc(Color(0.25, 0.2, 0.16), _v(X0 - 0.3, 0.98, sc0 + 0.08), _v(X0 - 0.29, 2.22, sc1 - 0.08), 0.8)
	for k in 6:
		var fz := sc0 + 0.45 + (k % 3) * 1.05
		var fy := 1.25 + (k / 3) * 0.55
		_frame(_v(X0 - 0.29, fy, fz), Vector3(-1, 0, 0), 0.62 if k % 2 == 0 else 0.46, 0.46, _tone())
	_bx("glass_clear", _v(X0 - 0.33, 0.98, sc0 + 0.05), _v(X0 - 0.32, 2.22, sc1 - 0.05))
	B.add_box_mat("showcase_glow", Mats.emissive(Color(1, 0.95, 0.85), 1.0), _v(X0 - 0.22, 2.2, (sc0 + sc1) * 0.5), Vector3(0.06, 0.03, sc1 - sc0 - 0.3))

func _front_room() -> void:
	# display shelf behind the window: stepped velvet with framed portraits on easels
	_bc(Color(0.42, 0.12, 0.12), _v(WIN[0] + 0.05, 0.0, ZF - 0.85), _v(WIN[1] - 0.05, 0.58, ZF - 0.12), 0.9, 0.0, true)
	_bc(Color(0.42, 0.12, 0.12), _v(WIN[0] + 0.05, 0.58, ZF - 0.85), _v(WIN[1] - 0.05, 0.78, ZF - 0.5), 0.9)
	# portraits on easels at both ends, the middle left clear so the shop looks out at the bus stop
	var k := 0
	for fx: float in [5.55, 6.05, 8.75, 9.25]:
		var w := 0.34 + 0.1 * float(k % 2)
		var y := 0.62 if k % 2 == 0 else 0.82
		var z := ZF - 0.3 if k % 2 == 0 else ZF - 0.65
		_frame(_v(fx, y + w * 0.6, z), Vector3(0, 0, 1), w, w * 1.25, _tone())
		_bx("wood_dark", _v(fx - 0.015, y, z - 0.14), _v(fx + 0.015, y + w * 0.9, z - 0.11))
		k += 1
	# counter (L) with the order ledger, and the desk behind it
	var wood := Color(0.42, 0.28, 0.17)
	_bc(wood, _v(10.0, 0.02, 126.2), _v(13.45, 0.95, 126.75), 0.5, 0.0, true)
	_bc(wood, _v(9.95, 0.95, 126.15), _v(13.45, 1.0, 126.8), 0.35)
	_bc(wood, _v(10.0, 0.02, 124.12), _v(10.55, 0.95, 126.2), 0.5, 0.0, true)
	_bc(Color(0.95, 0.93, 0.86), _v(10.82, 1.0, 126.32), _v(11.12, 1.02, 126.68), 0.8)
	_bc(Color(0.95, 0.93, 0.86), _v(11.13, 1.0, 126.32), _v(11.43, 1.02, 126.68), 0.8)
	_bc(Color(0.3, 0.12, 0.1), _v(10.8, 0.995, 126.3), _v(11.45, 1.0, 126.7), 0.7)
	_bc(Color(0.15, 0.15, 0.15), _v(11.5, 1.0, 126.45), _v(11.52, 1.01, 126.6), 0.4)       # pen
	B.add_cylinder_mat("bell", Mats.solid_color(Color(0.75, 0.65, 0.35), 0.3, 0.8), _v(12.6, 1.0, 126.5), _v(12.6, 1.07, 126.5), 0.05, 0.02, 10, true)
	_bc(Color(0.2, 0.2, 0.22), _v(12.9, 1.0, 126.3), _v(13.3, 1.18, 126.6), 0.4)              # register
	_bc(wood, _v(11.8, 0.02, 124.12), _v(13.4, 0.76, 124.75), 0.5, 0.0, true)
	_bc(Color(0.95, 0.94, 0.9), _v(12.1, 0.76, 124.3), _v(12.5, 0.77, 124.6), 0.8)
	_bc(Color(0.9, 0.88, 0.8), _v(12.55, 0.76, 124.35), _v(12.85, 0.78, 124.62), 0.8)
	B.add_cylinder("metal_dark", _v(13.15, 0.76, 124.4), _v(13.15, 1.15, 124.4), 0.012, 0.012, 6, false)
	B.add_cylinder_mat("desk_lamp", Mats.emissive(Color(1, 0.88, 0.65), 0.8), _v(13.15, 1.15, 124.4), _v(13.05, 1.1, 124.45), 0.1, 0.05, 10, true)
	B.add_box("wood_dark", _v(12.6, 0.45, 125.1), Vector3(0.42, 0.04, 0.42))                  # stool behind
	# wall clock on the partition behind the counter
	var cc := _v(12.3, 2.35, ZM + 0.07)
	B.add_box("wood_dark", cc + Vector3(0, -0.15, 0.04), Vector3(0.36, 0.7, 0.08))
	B.add_cylinder_mat("clock_face", Mats.solid_color(Color(0.95, 0.92, 0.82), 0.4), cc + Vector3(0, 0.05, 0.08), cc + Vector3(0, 0.05, 0.09), 0.14, 0.14, 16, true)
	B.add_box("metal_dark", cc + Vector3(0.0, 0.1, 0.095), Vector3(0.012, 0.1, 0.004))
	B.add_box("metal_dark", cc + Vector3(0.04, 0.05, 0.095), Vector3(0.08, 0.012, 0.004))
	B.add_cylinder("aluminium", cc + Vector3(0, -0.28, 0.085), cc + Vector3(0, -0.28, 0.09), 0.06, 0.06, 10, true)
	# album table + two chairs, rug, umbrella stand, plant
	_bc(wood, _v(5.4, 0.7, 126.9), _v(7.1, 0.75, 128.2), 0.4, 0.0)
	for lx: float in [5.5, 7.0]:
		for lz: float in [127.0, 128.1]:
			_bc(wood, _v(lx - 0.03, 0.02, lz - 0.03), _v(lx + 0.03, 0.7, lz + 0.03), 0.5)
	Kit.add_box_collider(body, _v(6.25, 0.38, 127.55), Vector3(1.7, 0.75, 1.3))
	_bc(Color(0.2, 0.25, 0.4), _v(5.7, 0.75, 127.2), _v(6.3, 0.8, 127.65), 0.7)
	_bc(Color(0.45, 0.2, 0.18), _v(6.4, 0.75, 127.4), _v(6.95, 0.78, 127.85), 0.7)
	for cz: float in [126.45, 128.65]:
		var face := -1.0 if cz < 127.5 else 1.0
		_bc(Color(0.45, 0.15, 0.15), _v(5.95, 0.42, cz - 0.22), _v(6.55, 0.5, cz + 0.22), 0.9)
		_bc(wood, _v(5.95, 0.5, cz - face * 0.22 - 0.03), _v(6.55, 1.0, cz - face * 0.22 + 0.03), 0.5)
		for lx: float in [6.0, 6.5]:
			for lz: float in [cz - 0.18, cz + 0.18]:
				_bc(wood, _v(lx - 0.02, 0.02, lz - 0.02), _v(lx + 0.02, 0.42, lz + 0.02), 0.5)
	_bc(Color(0.5, 0.25, 0.2), _v(7.6, 0.021, 126.6), _v(10.0, 0.026, 129.3), 0.95)
	B.add_cylinder_mat("umbrella_stand", Mats.solid_color(Color(0.3, 0.38, 0.45), 0.3, 0.0), _v(9.75, 0.02, 129.55), _v(9.75, 0.5, 129.55), 0.15, 0.15, 12, true)
	B.add_cylinder("metal_dark", _v(9.7, 0.3, 129.5), _v(9.66, 1.0, 129.46), 0.012, 0.012, 5, false)
	B.add_cylinder("wood_dark", _v(9.8, 0.3, 129.6), _v(9.84, 0.92, 129.62), 0.014, 0.014, 5, false)
	B.add_cylinder("terracotta", _v(13.05, 0.02, 129.45), _v(13.05, 0.4, 129.45), 0.2, 0.24, 10, true)
	B.add_cylinder("leaf_green", _v(13.05, 0.4, 129.45), _v(13.05, 1.4, 129.45), 0.35, 0.15, 10, true)
	# curtain over the studio doorway
	Kit.noren(B, _v(X0 + 2.0, 2.05, ZM + 0.07), 1.2, 1.4, Vector3(0, 0, 1), "curtain_cream", 2)

func _gallery() -> void:
	# portraits up the west wall and the partition west of the doorway: weddings, school entrance, 七五三, families
	var placed := 0
	for row in 3:
		var y := 1.15 + row * 0.62
		var z := ZM + 0.35
		while z < ZF - 0.4:
			var w := rng.randf_range(0.32, 0.62)
			var h := rng.randf_range(0.36, 0.5)
			if z + w > ZF - 0.3: break
			_frame(_v(X0 + 0.11, y + h * 0.5 + rng.randf_range(-0.03, 0.03), z + w * 0.5), Vector3(1, 0, 0), w, h, _tone())
			z += w + rng.randf_range(0.1, 0.22)
			placed += 1
	for row in 3:
		var y := 1.15 + row * 0.62
		var x := X0 + 2.95
		while x < 9.8:
			var w := rng.randf_range(0.32, 0.55)
			var h := rng.randf_range(0.36, 0.5)
			_frame(_v(x + w * 0.5, y + h * 0.5, ZM + 0.06), Vector3(0, 0, 1), w, h, _tone())
			x += w + rng.randf_range(0.1, 0.2)
	# a big family portrait over the album table
	_frame(_v(X0 + 0.11, 2.55, 127.4), Vector3(1, 0, 0), 1.1, 0.75, Color(0.3, 0.22, 0.15))

func _portrait_room() -> void:
	var zc := (ZP + ZM) * 0.5
	# backdrop: paper roll on brackets, sheet sweeping onto the floor
	B.add_cylinder("metal_dark", _v(5.4, 2.75, ZP + 0.35), _v(10.8, 2.75, ZP + 0.35), 0.03, 0.03, 8, true)
	B.add_cylinder_mat("backdrop", Mats.solid_color(Color(0.62, 0.64, 0.66), 0.9), _v(5.7, 2.75, ZP + 0.35), _v(10.5, 2.75, ZP + 0.35), 0.09, 0.09, 14, true)
	_bc(Color(0.62, 0.64, 0.66), _v(5.7, 0.02, ZP + 0.42), _v(10.5, 2.72, ZP + 0.44), 0.95)
	_bc(Color(0.62, 0.64, 0.66), _v(5.7, 0.02, ZP + 0.42), _v(10.5, 0.03, ZP + 2.2), 0.95)
	# posing chair + stool
	_bc(Color(0.35, 0.22, 0.14), _v(7.8, 0.02, ZP + 1.1), _v(8.4, 0.46, ZP + 1.6), 0.6, 0.0, true)
	_bc(Color(0.35, 0.22, 0.14), _v(7.8, 0.46, ZP + 1.05), _v(8.4, 1.05, ZP + 1.12), 0.6)
	# softboxes on stands
	for sp: Array in [[Vector3(5.9, 0, zc + 1.2), 0.6], [Vector3(10.4, 0, zc + 1.2), -0.6]]:
		var p: Vector3 = _v(sp[0].x, 0.0, sp[0].z)
		for a in 3:
			var ang := TAU * a / 3.0
			B.add_cylinder("metal_dark", p + Vector3(0, 0.8, 0), p + Vector3(cos(ang) * 0.45, 0.02, sin(ang) * 0.45), 0.012, 0.012, 5, false)
		B.add_cylinder("metal_dark", p + Vector3(0, 0.8, 0), p + Vector3(0, 1.9, 0), 0.016, 0.016, 6, false)
		var bs := Basis(Vector3.UP, sp[1]) * Basis(Vector3.RIGHT, 0.25)
		B.add_box("metal_dark", p + Vector3(0, 2.0, 0), Vector3(0.75, 0.75, 0.45), bs)
		B.add_box_mat("softbox", Mats.emissive(Color(1, 0.98, 0.94), 0.5), p + Vector3(0, 2.0, 0) + bs * Vector3(0, 0, -0.23), Vector3(0.7, 0.7, 0.01), bs)
		Kit.add_box_collider(body, p + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5))
	# camera on a wooden tripod facing the backdrop
	var cp := _v(8.1, 0.0, ZM - 1.3)
	for a in 3:
		var ang := TAU * a / 3.0 + 0.5
		B.add_cylinder("wood_light", cp + Vector3(0, 1.25, 0), cp + Vector3(cos(ang) * 0.42, 0.02, sin(ang) * 0.42), 0.02, 0.016, 6, false)
	B.add_box("wood_light", cp + Vector3(0, 1.3, 0), Vector3(0.3, 0.06, 0.3))
	B.add_box("wood_dark", cp + Vector3(0, 1.48, 0.05), Vector3(0.28, 0.3, 0.2))
	B.add_box("metal_dark", cp + Vector3(0, 1.48, -0.16), Vector3(0.22, 0.24, 0.24))
	B.add_cylinder("metal_dark", cp + Vector3(0, 1.48, -0.28), cp + Vector3(0, 1.48, -0.38), 0.06, 0.06, 12, true)
	B.add_cylinder_mat("lens_glass", Mats.solid_color(Color(0.05, 0.06, 0.08), 0.05, 0.5), cp + Vector3(0, 1.48, -0.38), cp + Vector3(0, 1.48, -0.385), 0.045, 0.045, 12, true)
	Kit.add_box_collider(body, cp + Vector3(0, 0.8, 0), Vector3(0.6, 1.6, 0.6))
	# props shelf on the east wall: hats, a parasol, child-size chair
	_bc(Color(0.4, 0.3, 0.22), _v(X1 - 0.5, 0.02, ZP + 0.4), _v(X1 - 0.12, 1.9, ZP + 2.2), 0.7, 0.0, true)
	for k in 4:
		var c: Color = [Color(0.7, 0.2, 0.25), Color(0.85, 0.8, 0.7), Color(0.2, 0.3, 0.5), Color(0.9, 0.7, 0.3)][k]
		_bc(c, _v(X1 - 0.45, 0.5 + k * 0.42, ZP + 0.6 + (k % 2) * 0.8), _v(X1 - 0.17, 0.72 + k * 0.42, ZP + 1.1 + (k % 2) * 0.8), 0.8)

func _garden() -> void:
	# a narrow garden on the east side with the persimmon tree and a low bamboo fence along the lane
	_bx("dirt", _v(X1 + 0.15, 0.0, 124.6), _v(X1 + 1.9, 0.04, 129.6))
	for k in 12:
		var z := 124.6 + k * 0.45
		B.add_cylinder("wood_light", _v(X1 + 1.95, 0.0, z), _v(X1 + 1.95, 0.9, z), 0.025, 0.025, 6, true)
	B.add_box("wood_light", _v(X1 + 1.95, 0.75, 127.1), Vector3(0.04, 0.04, 5.0))
	B.add_box("wood_light", _v(X1 + 1.95, 0.35, 127.1), Vector3(0.04, 0.04, 5.0))
	Kit.add_box_collider(body, _v(X1 + 1.95, 0.45, 127.1), Vector3(0.1, 0.9, 5.0))
	var tp := _v(X1 + 1.0, 0.0, 127.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(0.42, 0.48, 0.42)), tp))
	mm.set_instance_custom_data(0, Color(0.7, 0.4, 0.95, 0.5))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Persimmon"
	add_child(mi)
	var fruit := Mats.solid_color(Color(0.95, 0.45, 0.08), 0.45)
	for k in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.7, 1.8)
		var fy := rng.randf_range(2.6, 4.4)
		var fp := tp + Vector3(cos(a) * r, fy, sin(a) * r)
		B.add_cylinder_mat("persimmon", fruit, fp, fp + Vector3(0, 0.08, 0), 0.055, 0.045, 8, true)

func _era_2036() -> void:
	var g := Node3D.new()
	g.name = "Shutters2036"
	add_child(g)
	var sb := Kit.Batch.new()
	for span: Array in [[WIN[0] - 0.1, WIN[1] + 0.1], [DOOR[0] - 0.1, DOOR[1] + 0.1]]:
		sb.add_box("shutter_metal", _v((span[0] + span[1]) * 0.5, 1.2, ZF + 0.2), Vector3(span[1] - span[0], 2.4, 0.04))
		sb.add_box("metal_dark", _v((span[0] + span[1]) * 0.5, 2.48, ZF + 0.25), Vector3(span[1] - span[0], 0.2, 0.18))
	sb.add_box_mat("notice", Mats.solid_color(Color(0.96, 0.95, 0.9), 0.8), _v(7.4, 1.45, ZF + 0.225), Vector3(0.6, 0.82, 0.005))
	sb.commit(g, "Shutter")
	_label("閉店のお知らせ\n\n柳瀬写真館は\n2031年3月31日をもちまして\n営業を終了いたしました。\n長い間のご愛顧\nまことにありがとうございました。\n\n店主", _v(7.4, 1.48, ZF + 0.23), Vector3(0, 0, 1), 0.00075, Color(0.15, 0.15, 0.18), 64, g)
	var gb := Kit.make_body(g, "metal", "ShutterBody")
	Kit.add_box_collider(gb, _v((DOOR[0] + DOOR[1]) * 0.5, 1.2, ZF + 0.2), Vector3(DOOR[1] - DOOR[0] + 0.2, 2.4, 0.1))
	Game.era_tag(g, "2036")

func _lighting() -> void:
	var rp := ReflectionProbe.new()
	rp.position = _v((X0 + X1) * 0.5, CEIL * 0.5, (ZB + ZF) * 0.5)
	rp.size = Vector3(X1 - X0 + 0.3, CEIL + 0.6, ZF - ZB + 0.3)
	rp.blend_distance = 0.25
	rp.interior = true
	rp.box_projection = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.9, 0.82, 0.7)
	rp.ambient_color_energy = 0.45
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)
	var pend := Mats.emissive(Color(1.0, 0.86, 0.62), 2.0)
	for p: Vector3 in [_v(7.0, CEIL, 127.6), _v(11.6, CEIL, 127.6)]:
		B.add_cylinder("metal_dark", p, p - Vector3(0, 0.6, 0), 0.008, 0.008, 4, false)
		var shade := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.24
		cm.height = 0.2
		cm.material = Mats.solid_color(Color(0.85, 0.8, 0.7), 0.5)
		shade.mesh = cm
		shade.position = p - Vector3(0, 0.7, 0)
		add_child(shade)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		sm.material = pend
		bulb.mesh = sm
		bulb.position = p - Vector3(0, 0.8, 0)
		add_child(bulb)
		var ol := OmniLight3D.new()
		ol.position = p - Vector3(0, 0.9, 0)
		ol.omni_range = 5.5
		ol.light_color = Color(1.0, 0.82, 0.6)
		ol.light_energy = 1.0
		ol.shadow_enabled = true
		add_child(ol)
		_lights.append(ol)
	var sl := OmniLight3D.new()
	sl.position = _v(8.1, 2.4, (ZP + ZM) * 0.5)
	sl.omni_range = 5.0
	sl.light_color = Color(1.0, 0.95, 0.88)
	sl.light_energy = 0.6
	add_child(sl)
	_lights.append(sl)

func _on_scene(s: Dictionary) -> void:
	var open: bool = str(s.get("era", "2026")) == "2026"
	for l in _lights:
		l.visible = open

func _markers() -> void:
	var defs := [
		["studio_front", _v(9.5, 0.0, ZF + 2.4), 0.0],
		["studio_in", _v(10.8, 0.0, 128.6), 0.0],
		["studio_counter_front", _v(11.1, 0.0, 127.5), 0.0],
		["studio_behind_counter", _v(12.0, 0.0, 125.4), PI],
		["studio_window_inside", _v(7.0, 0.0, 128.75), PI],
		["studio_portrait", _v(8.1, 0.0, ZM - 2.4), 0.0],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var ints := [
		["studio_ledger", "주문 장부 살펴보기", _v(11.1, 1.0, 126.5), "2026"],
		["studio_desk", "책상 위 서류 보기", _v(12.4, 0.8, 124.5), "2026"],
		["studio_frames", "벽면 사진 살펴보기", _v(X0 + 0.2, 1.6, 127.0), "2026"],
		["studio_window", "쇼윈도 살펴보기", _v(7.4, 1.15, ZF - 0.6), "2026"],
		["studio_showcase", "사진관 쇼케이스", _v(X0 - 0.4, 1.6, 127.1), "both"],
		["studio_camera", "대형 카메라", _v(8.1, 1.4, ZM - 1.3), "2026"],
		["studio_shutter", "닫힌 셔터", _v(7.4, 1.4, ZF + 0.35), "2036"],
		["persimmon", "감나무", _v(X1 + 1.0, 1.5, 128.0), "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
