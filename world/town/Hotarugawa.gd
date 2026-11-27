class_name Hotarugawa
extends Node3D
## 蛍川 + 五辻 — the irrigation channel along the foot of the terrace scarp, behind the south side of 旧街道,
## and the five-way junction where the 南通り lane meets the old road (DESIGN_WALK §8 step 4).
## The channel is a concrete U-section with a gravel walk on its north bank; it starts at a small intake
## sluice by the western fields and ends at the 樋門 in the 朝霧川 levee. At 五辻 the old road opens on its
## south side: the 学校坂 arm runs south over the channel to the scarp foot (the climb itself is step 6), and a
## diagonal lane drops south-west to the channel walk. A stone slab crosses to a 水神 stone under the woods,
## a notice board at the junction carries the 柳瀬写真館 and 蛍まつり posters, and on summer nights fireflies
## drift over the water between the junction and the 水神.

const WY := TownPlan.WALK_Y
const OFF := 11.5              # channel centre: this far north of the scarp foot
const IN_W := 0.8              # half inner width
const WALL := 0.2
const DEPTH := 1.25            # coping top to channel floor
const WATER := 0.22            # water surface below the coping (a brim-full summer channel: the 2 m terrain grid can't be cut)
const PATH := [-3.2, -1.3]     # walk on the north bank (offsets, - = north)
const X_START := -212.0
const JUNCTION := Vector2(0.0, 240.0)
const ZAKA_X := 0.0            # 学校坂 arm centre line
const ZAKA_HW := 2.0
const SUIJIN_X := -58.0

var B: Kit.Batch
var body: StaticBody3D
var pts: Array = []            # channel centre line (x, z)
var tops: Array[float] = []    # coping height per point
var lights: Array[OmniLight3D] = []
var glows: Array[Node3D] = []
var _flies: MultiMeshInstance3D
var _fly_base: Array[Vector3] = []
var _bridge_s: Array = []      # [s0, s1] spans with no edge fence
var _ints: Array = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "HotarugawaBody")
	_line()
	_channel()
	_walk()
	_zaka_arm()
	_sw_arm()
	_junction_things()
	_suijin()
	_sluices()
	_lamps()
	B.commit(self, "Hotarugawa")
	_fireflies()
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("hotarugawa built in %d ms, channel %.0f m" % [Time.get_ticks_msec() - t0, Streets.length(pts)])

## channel centre line: parallel to the scarp foot, then out east to the levee toe
func _line() -> void:
	var ctrl: Array = []
	var x := X_START
	while x <= 150.0:
		ctrl.append(Vector2(x, Terrain.scarp_z(x) - OFF))
		x += 12.0
	for q: Vector2 in [Vector2(168.0, 287.0), Vector2(186.0, 290.5), Vector2(204.0, 293.0), Vector2(222.0, 295.0)]:
		if Terrain.river_d(q.x, q.y) < 33.0: break
		ctrl.append(q)
	pts = Lanes.dense(ctrl, true, 2.0)
	# trim at the levee toe
	var keep: Array = []
	for p: Vector2 in pts:
		if Terrain.river_d(p.x, p.y) < 33.0: break
		keep.append(p)
	pts = keep
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r := Lanes.rt(Lanes.dirp(pts, i))
		var g := maxf(Terrain.hg(p.x, p.y), maxf(Terrain.hg(p.x + r.x * 1.6, p.y + r.y * 1.6), Terrain.hg(p.x - r.x * 1.6, p.y - r.y * 1.6)))
		tops.append(g + 0.06 + WATER)
	# smooth the coping so it reads as one built thing
	for k in 3:
		var t2 := tops.duplicate()
		for i in range(1, tops.size() - 1):
			t2[i] = maxf(tops[i], (tops[i - 1] + tops[i] + tops[i + 1]) / 3.0)
		tops = t2

func s_at(x: float) -> float:
	var best := INF
	var bs := 0.0
	var s := 0.0
	for i in pts.size():
		if i > 0: s += (pts[i] as Vector2).distance_to(pts[i - 1])
		var d := absf((pts[i] as Vector2).x - x)
		if d < best:
			best = d
			bs = s
	return bs

func top_at(s: float) -> float:
	var acc := 0.0
	for i in range(1, pts.size()):
		var l := (pts[i] as Vector2).distance_to(pts[i - 1])
		if acc + l >= s:
			return lerpf(tops[i - 1], tops[i], (s - acc) / maxf(l, 0.001))
		acc += l
	return tops[tops.size() - 1]

# ------------------------------------------------------------------ channel
func _channel() -> void:
	var conc := M.concrete()
	var old := Mats.solid_color(Color(0.5, 0.5, 0.46), 0.95)
	var moss := Mats.solid_color(Color(0.26, 0.32, 0.2), 0.95)
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/town/water.gdshader")
	wm.set_shader_parameter("deep", Color(0.08, 0.13, 0.1))
	wm.set_shader_parameter("shallow", Color(0.2, 0.26, 0.18))
	wm.set_shader_parameter("flow", 0.6)
	var zs := s_at(ZAKA_X)
	_bridge_s = [[zs - ZAKA_HW - 0.6, zs + ZAKA_HW + 0.6], [s_at(SUIJIN_X) - 0.9, s_at(SUIJIN_X) + 0.9]]
	var s := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var f := (b - a)
		var len := f.length()
		f /= len
		var r := Vector2(-f.y, f.x)
		var c := (a + b) * 0.5
		var top := (tops[i] + tops[i + 1]) * 0.5
		var bas := Basis(Vector3(f.x, 0, f.y), Vector3.UP, Vector3(r.x, 0, r.y))
		var fl := top - DEPTH
		# floor, walls, coping, water, moss line just above the water
		B.add_box_mat("hk_floor", old, Vector3(c.x, fl - 0.15, c.y), Vector3(len + 0.04, 0.3, (IN_W + WALL) * 2.0), bas)
		Kit.add_box_collider(body, Vector3(c.x, fl - 0.15, c.y), Vector3(len + 0.04, 0.3, (IN_W + WALL) * 2.0), bas)
		for sg: float in [-1.0, 1.0]:
			var wc := c + r * sg * (IN_W + WALL * 0.5)
			B.add_box_mat("hk_wall", conc, Vector3(wc.x, (fl + top) * 0.5, wc.y), Vector3(len + 0.04, top - fl, WALL), bas)
			Kit.add_box_collider(body, Vector3(wc.x, (fl + top) * 0.5, wc.y), Vector3(len + 0.04, top - fl, WALL), bas)
			B.add_box_mat("hk_moss", moss, Vector3(wc.x, top - WATER + 0.1, wc.y) - Vector3(r.x, 0, r.y) * sg * (WALL * 0.5 + 0.004), Vector3(len + 0.04, 0.16, 0.01), bas)
			# keep walkers out of the water except where a bridge crosses
			var open := false
			for bs: Array in _bridge_s:
				if s + len > bs[0] and s < bs[1]: open = true
			if not open:
				Kit.add_box_collider(body, Vector3(wc.x, top + 0.5, wc.y), Vector3(len + 0.04, 1.0, WALL), bas)
		var wy := top - WATER
		var l0 := a + Vector2(-f.y, f.x) * IN_W; var r0 := a - Vector2(-f.y, f.x) * IN_W
		var l1 := b + Vector2(-f.y, f.x) * IN_W; var r1 := b - Vector2(-f.y, f.x) * IN_W
		B.add_quad_mat("hk_water", wm, Vector3(l0.x, wy, l0.y), Vector3(l1.x, wy, l1.y), Vector3(r1.x, wy, r1.y), Vector3(r0.x, wy, r0.y), Vector3.UP)
		s += len

# ------------------------------------------------------------------ north-bank walk
func _walk() -> void:
	var gravel := Mats.solid_color(Color(0.55, 0.52, 0.46), 1.0)
	var edge := Mats.solid_color(Color(0.45, 0.44, 0.41), 0.95)
	# west of the junction and east of it as two pieces so the 学校坂 arm can cross between them
	var zs := s_at(ZAKA_X)
	var total := Streets.length(pts)
	for span: Array in [[2.0, zs - ZAKA_HW - 0.2], [zs + ZAKA_HW + 0.2, total - 6.0]]:
		var piece := _sub(span[0], span[1])
		if piece.size() < 2: continue
		Lanes.ribbon(B, body, piece, PATH[0], PATH[1], 0.04, "hk_gravel", gravel, true)
		Lanes.ribbon(B, null, piece, PATH[1], PATH[1] + 0.25, 0.06, "hk_edge", edge, false)

## sub-polyline of the channel line between arc lengths s0..s1, offset to the right by o
func _sub(s0: float, s1: float, o := 0.0) -> Array:
	var out: Array = []
	var s := s0
	while s < s1:
		out.append(_pt(s, o))
		s += 2.0
	out.append(_pt(s1, o))
	return out

func _pt(s: float, o := 0.0) -> Vector2:
	var p := Streets.point_at(pts, s)
	var d := Streets.dir_at(pts, s)
	return p + Vector2(-d.y, d.x) * o

# ------------------------------------------------------------------ 五辻: 学校坂 arm + bridge
func _zaka_arm() -> void:
	var asph := M.asphalt()
	var conc := M.concrete()
	var zs := s_at(ZAKA_X)
	var cp := _pt(zs)
	var top := top_at(zs)
	var z_road := JUNCTION.y + 2.4
	var z_scarp := Terrain.scarp_z(ZAKA_X) + 1.0
	# asphalt from the old road to the bridge, and on past it to the scarp foot
	var north := Lanes.dense([Vector2(ZAKA_X, z_road - 0.6), Vector2(ZAKA_X, cp.y - IN_W - WALL - 0.1)], false, 2.0)
	Lanes.ribbon(B, body, north, -ZAKA_HW, ZAKA_HW, 0.06, "hk_asph", asph, true, top + 0.12, WY - 0.01)
	var south := Lanes.dense([Vector2(ZAKA_X, cp.y + IN_W + WALL + 0.1), Vector2(ZAKA_X, z_scarp)], false, 2.0)
	Lanes.ribbon(B, body, south, -ZAKA_HW, ZAKA_HW, 0.06, "hk_asph", asph, true, NAN, top + 0.12)
	# concrete slab bridge with low parapets
	var span := (IN_W + WALL) * 2.0 + 0.4
	B.add_box_mat("hk_bridge", conc, Vector3(ZAKA_X, top + 0.0, cp.y), Vector3(ZAKA_HW * 2.0 + 0.6, 0.36, span))
	Kit.add_box_collider(body, Vector3(ZAKA_X, top + 0.0, cp.y), Vector3(ZAKA_HW * 2.0 + 0.6, 0.36, span))
	for sx: float in [-1.0, 1.0]:
		var px := ZAKA_X + sx * (ZAKA_HW + 0.15)
		B.add_box_mat("hk_bridge", conc, Vector3(px, top + 0.55, cp.y), Vector3(0.3, 0.75, span + 0.6))
		Kit.add_box_collider(body, Vector3(px, top + 0.55, cp.y), Vector3(0.3, 0.75, span + 0.6))
	_flat_label("ほたるばし", Vector3(ZAKA_X + ZAKA_HW + 0.31, top + 0.6, cp.y), Vector3(1, 0, 0), 0.0016, Color(0.2, 0.2, 0.19))
	# end of the arm at the scarp foot: a turning space, the school sign, a stone with the slope's name
	var ep := Vector3(ZAKA_X, Terrain.hg(ZAKA_X, z_scarp) + 0.1, z_scarp)
	var stone := Mats.solid_color(Color(0.56, 0.55, 0.5), 0.95)
	var sp := ep + Vector3(-ZAKA_HW - 0.8, 0, -1.5)
	B.add_box_mat("hk_stone", stone, sp + Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.3))
	Kit.add_box_collider(body, sp + Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.3))
	_flat_label("学\n校\n坂", sp + Vector3(0, 0.62, -0.16), Vector3(0, 0, -1), 0.0022, Color(0.15, 0.14, 0.13))
	var bp := ep + Vector3(ZAKA_HW + 0.9, 0, -2.0)
	B.add_cylinder("metal_dark", bp, bp + Vector3(0, 2.3, 0), 0.04, 0.04, 6, false)
	B.add_box_mat("hk_board", Mats.solid_color(Color(0.16, 0.3, 0.55), 0.6), bp + Vector3(0, 2.0, 0), Vector3(1.1, 0.45, 0.03))
	_flat_label("朝霧高校 ↑ 400m", bp + Vector3(0, 2.0, -0.02), Vector3(0, 0, -1), 0.0016, Color(0.95, 0.95, 0.92))
	# the bank behind is still woods: a wooden barrier closes the arm until the climb is built (step 6)
	var wood := Mats.solid_color(Color(0.85, 0.82, 0.74), 0.8)
	var stripe := Mats.solid_color(Color(0.75, 0.15, 0.1), 0.8)
	for sx: float in [-1.0, 1.0]:
		B.add_box_mat("hk_bar", wood, ep + Vector3(sx * 1.3, 0.45, 0.4), Vector3(0.12, 0.9, 0.12))
	B.add_box_mat("hk_bar", wood, ep + Vector3(0, 0.8, 0.4), Vector3(3.2, 0.18, 0.08))
	for k in 4:
		B.add_box_mat("hk_stripe", stripe, ep + Vector3(-1.2 + k * 0.8, 0.8, 0.355), Vector3(0.35, 0.18, 0.01))
	Kit.add_box_collider(body, ep + Vector3(0, 0.5, 0.4), Vector3(4.2, 1.0, 0.2))
	_flat_label("工事中\n通行止", ep + Vector3(0, 1.15, 0.33), Vector3(0, 0, -1), 0.0018, Color(0.75, 0.12, 0.08))

# ------------------------------------------------------------------ 五辻: diagonal lane down to the channel walk
func _sw_arm() -> void:
	var conc := Mats.solid_color(Color(0.58, 0.57, 0.54), 0.92)
	var a := Vector2(-3.4, JUNCTION.y + 2.6)
	var e := _pt(s_at(-20.0), (PATH[0] + PATH[1]) * 0.5)
	var lane := Lanes.dense([a, a.lerp(e, 0.5) + Vector2(-1.5, 0.5), e], false, 2.0)
	Lanes.ribbon(B, body, lane, -1.2, 1.2, 0.07, "hk_conc", conc, true, NAN, WY - 0.01)
	_sw_end = e

var _sw_end := Vector2.ZERO

func _junction_things() -> void:
	var white := Mats.solid_color(Color(0.92, 0.92, 0.88), 0.75)
	# 止まれ bars where the two south arms meet the old road
	B.add_box_mat("hk_white", white, Vector3(ZAKA_X, WY + 0.075, JUNCTION.y + 4.2), Vector3(ZAKA_HW * 2.0 - 0.4, 0.01, 0.3))
	_flat_label("止まれ", Vector3(ZAKA_X, WY + 0.085, JUNCTION.y + 6.2), Vector3(0, 1, 0), 0.006, Color(0.92, 0.92, 0.88), true)
	# カーブミラー on the corner between the two arms
	var mp := Vector3(-ZAKA_HW - 1.1, WY, JUNCTION.y + 3.4)
	B.add_cylinder_mat("hk_mpole", Mats.solid_color(Color(0.9, 0.5, 0.15), 0.6), mp, mp + Vector3(0, 2.9, 0), 0.05, 0.05, 8, false)
	var mirror_c := mp + Vector3(0, 3.1, 0)
	B.add_cylinder_mat("hk_mrim", Mats.solid_color(Color(0.9, 0.5, 0.15), 0.6), mirror_c, mirror_c + Vector3(0.08, 0, -0.08), 0.42, 0.42, 16, true)
	B.add_cylinder_mat("hk_mglass", Mats.solid_color(Color(0.7, 0.75, 0.8), 0.05, 0.9), mirror_c + Vector3(0.09, 0, -0.09), mirror_c + Vector3(0.1, 0, -0.1), 0.38, 0.38, 16, true)
	Kit.add_box_collider(body, mp + Vector3(0, 1.4, 0), Vector3(0.15, 2.8, 0.15))
	# notice board on the east corner, facing the old road
	var nb := Vector3(ZAKA_X + ZAKA_HW + 1.6, WY, JUNCTION.y + 3.6)
	var wood := Mats.solid_color(Color(0.36, 0.26, 0.18), 0.85)
	for sx: float in [-0.85, 0.85]:
		B.add_box_mat("hk_wood", wood, nb + Vector3(sx, 0.9, 0), Vector3(0.1, 1.8, 0.1))
	B.add_box_mat("hk_wood", wood, nb + Vector3(0, 1.3, 0), Vector3(1.9, 1.0, 0.06))
	Kit.gable_roof(B, nb.x - 1.05, nb.z - 0.25, nb.x + 1.05, nb.z + 0.25, nb.y + 1.85, 25.0, 0.05, "tile_roof_grey", "x", "plaster_white")
	Kit.add_box_collider(body, nb + Vector3(0, 0.9, 0), Vector3(1.9, 1.8, 0.2))
	var paper := Mats.solid_color(Color(0.96, 0.95, 0.9), 0.8)
	var paper2 := Mats.solid_color(Color(0.95, 0.92, 0.72), 0.8)
	B.add_box_mat("hk_paper", paper, nb + Vector3(-0.42, 1.32, -0.035), Vector3(0.8, 0.85, 0.01))
	B.add_box_mat("hk_paper2", paper2, nb + Vector3(0.45, 1.36, -0.035), Vector3(0.75, 0.7, 0.01))
	_flat_label("柳瀬写真館\n\n七五三・入学\n卒業 記念写真\n承ります", nb + Vector3(-0.42, 1.32, -0.045), Vector3(0, 0, -1), 0.00105, Color(0.2, 0.18, 0.16))
	_flat_label("蛍まつり\n\n六月 第二土曜\n蛍川 ほたるばし", nb + Vector3(0.45, 1.36, -0.045), Vector3(0, 0, -1), 0.00105, Color(0.15, 0.25, 0.15))
	# garbage station in the triangle between the two south arms, and a bench on the walk facing the water
	var gp := Vector3(-ZAKA_HW - 1.9, Terrain.hg(-ZAKA_HW - 1.9, JUNCTION.y + 9.0), JUNCTION.y + 9.0)
	var net := Mats.solid_color(Color(0.2, 0.42, 0.3), 0.8, 0.2)
	B.add_box_mat("hk_pad", Mats.solid_color(Color(0.6, 0.6, 0.57), 0.9), gp + Vector3(0, 0.05, 0), Vector3(1.4, 0.1, 2.0))
	for sx: float in [-0.6, 0.6]:
		for sz: float in [-0.9, 0.9]:
			B.add_box_mat("hk_net", net, gp + Vector3(sx, 0.55, sz), Vector3(0.05, 1.0, 0.05))
	B.add_box_mat("hk_net", net, gp + Vector3(0, 1.06, 0), Vector3(1.25, 0.04, 1.85))
	B.add_box_mat("hk_net", Mats.solid_color(Color(0.25, 0.5, 0.35), 0.9), gp + Vector3(-0.6, 0.55, 0), Vector3(0.02, 0.95, 1.8))
	B.add_box_mat("hk_net", Mats.solid_color(Color(0.25, 0.5, 0.35), 0.9), gp + Vector3(0, 0.55, 0.9), Vector3(1.2, 0.95, 0.02))
	Kit.add_box_collider(body, gp + Vector3(0, 0.55, 0), Vector3(1.25, 1.1, 1.85))
	_flat_label("ごみ集積所\n火・金 燃えるごみ", gp + Vector3(0.62, 0.85, 0), Vector3(1, 0, 0), 0.0011, Color(0.95, 0.95, 0.9))
	var bs := s_at(-8.0)
	var bq := _pt(bs, PATH[0] - 0.45)
	var bd := Streets.dir_at(pts, bs)
	var bb := Basis(Vector3(bd.x, 0, bd.y), Vector3.UP, Vector3(-bd.y, 0, bd.x))
	var bpos := Vector3(bq.x, Terrain.hg(bq.x, bq.y), bq.y)
	var bw := Mats.solid_color(Color(0.5, 0.36, 0.22), 0.85)
	B.add_box_mat("hk_bench", bw, bpos + Vector3(0, 0.42, 0), Vector3(1.6, 0.06, 0.4), bb)
	for k: float in [-0.65, 0.65]:
		B.add_box_mat("hk_bench", M.concrete(), bpos + Vector3(bd.x, 0, bd.y) * k + Vector3(0, 0.2, 0), Vector3(0.12, 0.4, 0.36), bb)
	Kit.add_box_collider(body, bpos + Vector3(0, 0.22, 0), Vector3(1.6, 0.44, 0.4), bb)
	_ints.append(["itsutsuji_board", "오거리 게시판", nb + Vector3(0, 1.3, -0.5), "both"])

func _flat_label(text: String, p: Vector3, facing: Vector3, px: float, col: Color, on_ground := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	if on_ground:
		l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI), p)
	else:
		l.transform = Transform3D(Kit.facing_basis(facing), p)
	add_child(l)

# ------------------------------------------------------------------ 水神 across a stone slab
func _suijin() -> void:
	var stone := Mats.solid_color(Color(0.55, 0.54, 0.5), 0.95)
	var s := s_at(SUIJIN_X)
	var top := top_at(s)
	var p := _pt(s)
	var d := Streets.dir_at(pts, s)
	var r := Vector2(-d.y, d.x)
	var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y))
	# slab bridge
	var slab := (IN_W + WALL) * 2.0 + 0.8
	B.add_box_mat("hk_stone", stone, Vector3(p.x, top + 0.07, p.y), Vector3(1.3, 0.14, slab), bas)
	Kit.add_box_collider(body, Vector3(p.x, top + 0.07, p.y), Vector3(1.3, 0.14, slab), bas)
	# a half-height stone step at each end
	for sg: float in [-1.0, 1.0]:
		var sq := p + r * sg * (slab * 0.5 + 0.25)
		var sgnd := Terrain.hg(sq.x, sq.y)
		var sh := maxf(0.1, (top + 0.14 - sgnd) * 0.5)
		B.add_box_mat("hk_stone", stone, Vector3(sq.x, sgnd + sh * 0.5 - 0.05, sq.y), Vector3(1.1, sh + 0.1, 0.5), bas)
		Kit.add_box_collider(body, Vector3(sq.x, sgnd + sh * 0.5 - 0.05, sq.y), Vector3(1.1, sh + 0.1, 0.5), bas)
	# the stone on the south bank, a small gravel pad, a 注連縄 rope and two sake cups
	var q := p + r * 2.9
	var g := Terrain.hg(q.x, q.y)
	B.add_box_mat("hk_gravel", Mats.solid_color(Color(0.62, 0.6, 0.55), 1.0), Vector3(q.x, g + 0.03, q.y), Vector3(2.6, 0.1, 2.2), bas)
	Kit.add_box_collider(body, Vector3(q.x, g - 0.2, q.y), Vector3(2.6, 0.56, 2.2), bas)
	var sp := Vector3(q.x, g, q.y) + Vector3(r.x, 0, r.y) * 0.5
	B.add_box_mat("hk_stone", stone, sp + Vector3(0, 0.2, 0), Vector3(0.9, 0.4, 0.7), bas)
	B.add_box_mat("hk_stone", stone, sp + Vector3(0, 0.85, 0), Vector3(0.55, 0.9, 0.28), bas)
	Kit.add_box_collider(body, sp + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.7), bas)
	B.add_box_mat("hk_rope", Mats.solid_color(Color(0.85, 0.78, 0.55), 0.9), sp + Vector3(0, 1.05, 0), Vector3(0.6, 0.06, 0.32), bas)
	for k in 3:
		B.add_box_mat("hk_paper", Mats.solid_color(Color(0.96, 0.95, 0.9), 0.8), sp + Vector3(0, 0.9, 0) + Vector3(d.x, 0, d.y) * (-0.18 + k * 0.18) - Vector3(r.x, 0, r.y) * 0.165, Vector3(0.05, 0.22, 0.01), bas)
	_flat_label("水神", sp + Vector3(0, 0.95, 0) - Vector3(r.x, 0, r.y) * 0.15, Vector3(-r.x, 0, -r.y), 0.0016, Color(0.18, 0.17, 0.16))
	for k in 2:
		var cp := sp + Vector3(d.x, 0, d.y) * (-0.2 + k * 0.4) - Vector3(r.x, 0, r.y) * 0.4
		B.add_cylinder_mat("hk_cup", Mats.solid_color(Color(0.93, 0.92, 0.88), 0.4), cp + Vector3(0, 0.4, 0), cp + Vector3(0, 0.46, 0), 0.05, 0.06, 8, true)
	_ints.append(["hotaru_suijin", "물가의 水神", sp + Vector3(0, 1.0, 0) - Vector3(r.x, 0, r.y) * 0.8, "both"])

# ------------------------------------------------------------------ intake and 樋門
func _sluices() -> void:
	var conc := M.concrete()
	var steel := Mats.solid_color(Color(0.3, 0.42, 0.5), 0.6, 0.4)
	var wheel := Mats.solid_color(Color(0.6, 0.15, 0.1), 0.6, 0.3)
	var names := ["取水口", "蛍川樋門"]
	for k in 2:
		var s := 1.0 if k == 0 else Streets.length(pts) - 1.0
		var p := _pt(s)
		var d := Streets.dir_at(pts, s)
		var r := Vector2(-d.y, d.x)
		var top := top_at(s)
		var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(r.x, 0, r.y))
		var big := k == 1
		var w := 3.6 if big else 2.4
		var h := 3.2 if big else 1.6
		# headwall across the channel end, gate frame and screw-lift wheel on top
		var hp := p + d * (0.6 if big else -0.6)
		B.add_box_mat("hk_gate", conc, Vector3(hp.x, top - DEPTH + h * 0.5, hp.y), Vector3(1.0, h, w), bas)
		Kit.add_box_collider(body, Vector3(hp.x, top - DEPTH + h * 0.5, hp.y), Vector3(1.0, h, w), bas)
		var gtop := top - DEPTH + h
		for sg: float in [-1.0, 1.0]:
			var fp := p + r * sg * (IN_W + 0.05)
			B.add_box_mat("hk_steel", steel, Vector3(fp.x, gtop + 0.6, fp.y), Vector3(0.12, 1.2, 0.12), bas)
		B.add_box_mat("hk_steel", steel, Vector3(p.x, gtop + 1.25, p.y), Vector3(0.2, 0.14, IN_W * 2.0 + 0.4), bas)
		B.add_box_mat("hk_steel", steel, Vector3(p.x, top - WATER + 0.4, p.y), Vector3(0.08, 0.9, IN_W * 2.0), bas)
		var wc := Vector3(p.x, gtop + 1.6, p.y)
		B.add_cylinder_mat("hk_wheel", wheel, wc - Vector3(d.x, 0, d.y) * 0.03, wc + Vector3(d.x, 0, d.y) * 0.03, 0.4, 0.4, 14, true)
		B.add_cylinder_mat("hk_steel", steel, Vector3(p.x, gtop + 1.25, p.y), wc, 0.04, 0.04, 6, false)
		_flat_label(names[k], Vector3(hp.x, top - DEPTH + h - 0.35, hp.y) - Vector3(d.x, 0, d.y) * (0.52 if big else -0.52) * (1.0 if big else -1.0), Vector3(-d.x, 0, -d.y) if big else Vector3(d.x, 0, d.y), 0.002, Color(0.2, 0.2, 0.19))
		if big:
			_ints.append(["hotaru_himon", "蛍川 樋門", Vector3(p.x, top + 0.8, p.y) - Vector3(d.x, 0, d.y) * 2.0 - Vector3(r.x, 0, r.y) * 2.2, "both"])

# ------------------------------------------------------------------ lamps, fireflies
func _lamps() -> void:
	for x: float in [-110.0, -45.0, 45.0, 110.0]:
		var s := s_at(x)
		var q := _pt(s, PATH[0] - 0.35)
		var d := Streets.dir_at(pts, s)
		Kit.street_lamp(self, Vector3(q.x, Terrain.hg(q.x, q.y) + 0.05, q.y), 4.0, Vector3(-d.y, 0, d.x))

func _fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 610
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 6
	sm.rings = 3
	mm.mesh = sm
	var n := 60
	mm.instance_count = n
	var s0 := s_at(SUIJIN_X - 6.0)
	var s1 := s_at(12.0)
	for i in n:
		var s := rng.randf_range(s0, s1)
		var p := _pt(s, rng.randf_range(-2.6, 1.8))
		var y := top_at(s) + rng.randf_range(-0.3, 1.6)
		_fly_base.append(Vector3(p.x, y, p.y))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _fly_base[i]))
	_flies = MultiMeshInstance3D.new()
	_flies.multimesh = mm
	_flies.material_override = Mats.emissive(Color(0.75, 1.0, 0.35), 8.0)
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flies)
	glows.append(_flies)

func _process(_dt: float) -> void:
	if _flies == null or not _flies.visible: return
	var t := Time.get_ticks_msec() * 0.001
	var mm := _flies.multimesh
	for i in _fly_base.size():
		var ph := float(i) * 1.7
		var o := Vector3(sin(t * 0.4 + ph) * 0.6, sin(t * 0.7 + ph * 1.3) * 0.25, cos(t * 0.33 + ph) * 0.5)
		var blink := 0.2 + 0.8 * maxf(0.0, sin(t * 1.3 + ph * 2.1))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * blink), _fly_base[i] + o))

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var night: bool = h < 5.0 or h > 19.0
	for g: Node3D in glows: g.visible = night
	for l: OmniLight3D in lights: l.visible = night

# ------------------------------------------------------------------ markers
func _markers() -> void:
	var an := Anchor.new()
	an.anchor_name = "itsutsuji"
	an.position = Vector3(JUNCTION.x, WY, JUNCTION.y + 1.0)
	an.name = "A_itsutsuji"
	add_child(an)
	for d: Array in _ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
