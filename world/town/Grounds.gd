class_name Grounds
extends Node3D
## 朝霧高校 part 3a — the grounds one level down (DESIGN_WALK §7.4).
##   校庭: a dirt field dug 2.5 m into the terrace south of the campus, a 4-lane track, 朝礼台, iron bars, a long-jump
##   pit. Its north side is a concrete stand of five tiers with two stairs down from the campus.
##   野球場: shares the field to the east — home plate in the south-east corner, backstop, 防球ネット, benches.
##   プール: on the campus edge above the stand, raised on a plinth; out of season, so the water is green and
##   full of leaves, and the gate is locked.
##   体育館: in the crook of the 新館 L, its south wall at the drop to the ball field.
##   裏門: a stair up the south bank — the residents' walk-through (旧街道 → 通用口 → campus → field → 裏門).

const YL := 8.0                         # field level
const R1 := [-114.0, -34.0, 392.0, 458.0]   # 校庭 (x0, x1, z0, z1)
const R2 := [-34.0, 44.0, 412.0, 466.0]     # 野球場
const POOL := [-94.0, -66.0, 368.0, 383.0]  # plinth
const TANK := [-92.5, -67.5, 369.5, 381.5]
const HUT := [-102.0, -95.2, 369.0, 382.0]
const STAND_X := [-105.6, -43.4]
const ST_W := -107.0                    # west stand stair (and the residents' line)
const ST_E := -42.0
const ST_S := -107.0                    # 裏門 stair
const H := Vector2(34.0, 456.0)         # home plate
const TRACK_C := Vector2(-74.0, 425.0)
const TRACK_HL := 16.0
const TRACK_R := 15.0
const LANE := 1.22

var B: Kit.Batch
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var R: Basis                            # 新館 frame (the gym follows it)
var _net: StandardMaterial3D
var _line: StandardMaterial3D
var _lit: Array[OmniLight3D] = []

static func DK() -> float:
	return School.Y0 + 0.6

## outside distance to an axis rect [x0, x1, z0, z1] (0 inside)
static func _rd(x: float, z: float, r: Array) -> float:
	var dx := maxf(maxf(float(r[0]) - x, x - float(r[1])), 0.0)
	var dz := maxf(maxf(float(r[2]) - z, z - float(r[3])), 0.0)
	return sqrt(dx * dx + dz * dz)

static func _bank_w(x: float, z: float) -> float:
	var west := lerpf(6.0, 7.0, smoothstep(388.0, 396.0, z))
	return lerpf(west, 4.5, smoothstep(-40.0, -28.0, x))

## campus-level terrace around the pool, then the dug field and its banks (Terrain.h, after Shinkan.pad)
static func pad(x: float, z: float, y: float) -> float:
	if x < -130.0 or x > 56.0 or z < 356.0 or z > 480.0:
		return y
	var up := y
	var dt := _rd(x, z, [-116.0, -38.0, 362.0, 386.0])
	if dt < 4.0:
		up = lerpf(y, School.Y0, 1.0 - smoothstep(0.0, 4.0, dt))
	var d := minf(_rd(x, z, R1), _rd(x, z, R2))
	if d <= 0.0:
		return YL
	var bw := _bank_w(x, z)
	if d >= bw:
		return up
	var out := lerpf(YL, up, d / bw)
	# keep the bank a little under the three stairs so no grass pokes through the treads
	for s: Array in [[ST_W, 384.0, 394.0], [ST_E, 384.0, 394.0], [ST_S, 456.0, 467.0]]:
		if absf(x - float(s[0])) < 1.8 and z > float(s[1]) and z < float(s[2]):
			out -= 0.4 * minf(d, 1.0)
	return out

static func near(x: float, z: float, pad_m := 2.0) -> bool:
	return x > -122.0 - pad_m and x < 50.0 + pad_m and z > 362.0 - pad_m and z < 474.0 + pad_m

static func gw(lx: float, y: float, lz: float) -> Vector3:
	return Shinkan.w(lx, y, lz)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 7431
	R = Basis(Shinkan.ex(), Vector3.UP, Shinkan.ez())
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "GroundsBody")
	_net = StandardMaterial3D.new()
	_net.albedo_color = Color(0.16, 0.2, 0.17, 0.42)
	_net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_net.cull_mode = BaseMaterial3D.CULL_DISABLED
	_net.roughness = 0.9
	_line = Mats.solid_color(Color(0.93, 0.93, 0.9), 0.9)
	_field()
	_track()
	_stand()
	_field_props()
	_baseball()
	_pool()
	_gym()
	_urakado()
	_lighting()
	B.commit(self, "Grounds")
	_trees()
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("grounds built in %d ms" % (Time.get_ticks_msec() - t0))

# ------------------------------------------------------------------ helpers
func _bn(mat_name: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box(mat_name, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _bx(key: String, m: Material, mn: Vector3, mx: Vector3, collide := false) -> void:
	B.add_box_mat(key, m, (mn + mx) * 0.5, mx - mn)
	if collide:
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

## gym-frame box from local min / max corners
func _lb(mat_name: String, mn: Vector3, mx: Vector3, collide := false) -> void:
	var c := gw((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, (mn.z + mx.z) * 0.5)
	B.add_box(mat_name, c, mx - mn, R)
	if collide:
		Kit.add_box_collider(body, c, mx - mn, R)

func _lbm(key: String, m: Material, mn: Vector3, mx: Vector3, collide := false) -> void:
	var c := gw((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, (mn.z + mx.z) * 0.5)
	B.add_box_mat(key, m, c, mx - mn, R)
	if collide:
		Kit.add_box_collider(body, c, mx - mn, R)

## flat strip on the ground from a to b (x, z)
func _strip(key: String, m: Material, a: Vector2, b: Vector2, y: float, wd: float, th := 0.012) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01:
		return
	var f := Vector3(d.x, 0, d.y) / L
	var bas := Basis(Vector3.UP.cross(f), Vector3.UP, f)
	B.add_box_mat(key, m, Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5), Vector3(wd, th, L + 0.01), bas)

## vertical panel (net / wall) from a to b, y0..y1
func _panel(key: String, m: Material, a: Vector2, b: Vector2, y0: float, y1: float, th := 0.03, collide := false) -> void:
	var d := b - a
	var L := d.length()
	var f := Vector3(d.x, 0, d.y) / L
	var bas := Basis(Vector3.UP.cross(f), Vector3.UP, f)
	var c := Vector3((a.x + b.x) * 0.5, (y0 + y1) * 0.5, (a.y + b.y) * 0.5)
	B.add_box_mat(key, m, c, Vector3(th, y1 - y0, L), bas)
	if collide:
		Kit.add_box_collider(body, c, Vector3(maxf(th, 0.2), y1 - y0, L), bas)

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

## a run of net on posts along a polyline; ground height from the terrain unless y0 is given
func _net_run(pts: Array, hgt: float, y0 := NAN, post_step := 3.0, wall := 0.0) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		var n := maxi(1, int(ceil(L / post_step)))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			var g0 := y0 if not is_nan(y0) else Terrain.hg(p.x, p.y)
			var g1 := y0 if not is_nan(y0) else Terrain.hg(q.x, q.y)
			var g := minf(g0, g1)
			if wall > 0.0:
				_panel("gr_wall", Mats.mat("concrete_old"), p, q, g - 0.3, g + wall, 0.18, true)
			_panel("gr_net", _net, p, q, g + wall, g + hgt, 0.03, wall <= 0.0)
			B.add_cylinder("metal_dark", Vector3(p.x, g0 - 0.2, p.y), Vector3(p.x, g0 + hgt + 0.05, p.y), 0.045, -1.0, 6)
			B.add_box("metal_dark", Vector3((p.x + q.x) * 0.5, g + hgt, (p.y + q.y) * 0.5), Vector3(0.05, 0.05, 0.05))
		var e: Vector2 = pts[pts.size() - 1]
		if i == pts.size() - 2:
			var ge := y0 if not is_nan(y0) else Terrain.hg(e.x, e.y)
			B.add_cylinder("metal_dark", Vector3(e.x, ge - 0.2, e.y), Vector3(e.x, ge + hgt + 0.05, e.y), 0.045, -1.0, 6)

# ------------------------------------------------------------------ field
func _field() -> void:
	var dirt := Mats.mat("dirt")
	var t := YL + 0.03
	_bx("gr_dirt", dirt, Vector3(-113.0, t - 0.06, 393.0), Vector3(-35.0, t, 457.0))
	_bx("gr_dirt", dirt, Vector3(-35.0, t - 0.06, 413.0), Vector3(-34.0, t, 457.0))
	_bx("gr_dirt", dirt, Vector3(-34.0, t - 0.06, 413.0), Vector3(43.0, t, 465.0))
	# a drainage gutter along the foot of the stand
	_bn("concrete_old", Vector3(-113.0, YL - 0.1, 392.15), Vector3(-35.0, YL + 0.05, 392.55))
	_bx("gr_grate", Mats.mat("metal_dark"), Vector3(-112.8, YL + 0.05, 392.22), Vector3(-35.2, YL + 0.06, 392.48))

func _track() -> void:
	var y := YL + 0.045
	for k in 5:
		var r := TRACK_R + LANE * k
		var pts: Array[Vector2] = []
		pts.append(Vector2(TRACK_C.x - TRACK_HL, TRACK_C.y - r))
		pts.append(Vector2(TRACK_C.x + TRACK_HL, TRACK_C.y - r))
		for i in range(1, 24):
			var a := -PI * 0.5 + PI * i / 24.0
			pts.append(Vector2(TRACK_C.x + TRACK_HL + r * cos(a), TRACK_C.y + r * sin(a)))
		pts.append(Vector2(TRACK_C.x + TRACK_HL, TRACK_C.y + r))
		pts.append(Vector2(TRACK_C.x - TRACK_HL, TRACK_C.y + r))
		for i in range(1, 24):
			var a := PI * 0.5 + PI * i / 24.0
			pts.append(Vector2(TRACK_C.x - TRACK_HL + r * cos(a), TRACK_C.y + r * sin(a)))
		pts.append(pts[0])
		for i in pts.size() - 1:
			_strip("gr_line", _line, pts[i], pts[i + 1], y, 0.06)
	# start / finish on the south straight
	var sx := TRACK_C.x + 6.0
	_strip("gr_line", _line, Vector2(sx, TRACK_C.y + TRACK_R), Vector2(sx, TRACK_C.y + TRACK_R + LANE * 4.0), y, 0.08)
	# small football goals facing each other inside the oval
	for s: float in [-1.0, 1.0]:
		var gx := TRACK_C.x + s * (TRACK_HL - 2.0)
		var back := gx + s * 1.4
		for zz: float in [-3.0, 3.0]:
			B.add_cylinder("plastic_white", Vector3(gx, YL, TRACK_C.y + zz), Vector3(gx, YL + 2.1, TRACK_C.y + zz), 0.06, -1.0, 8)
			B.add_cylinder("metal_dark", Vector3(gx, YL + 2.1, TRACK_C.y + zz), Vector3(back, YL, TRACK_C.y + zz), 0.03, -1.0, 6)
		B.add_cylinder("plastic_white", Vector3(gx, YL + 2.1, TRACK_C.y - 3.0), Vector3(gx, YL + 2.1, TRACK_C.y + 3.0), 0.06, -1.0, 8)
		_panel("gr_net", _net, Vector2(back, TRACK_C.y - 3.0), Vector2(back, TRACK_C.y + 3.0), YL, YL + 1.2)
		var nb := Basis(Vector3.FORWARD, s * atan2(1.4, 2.1))
		B.add_box_mat("gr_net", _net, Vector3((gx + back) * 0.5, YL + 1.05, TRACK_C.y), Vector3(0.03, 2.5, 6.0), nb)
		B.add_box("metal_dark", Vector3(back, YL + 0.02, TRACK_C.y), Vector3(0.06, 0.04, 6.0))

func _stand() -> void:
	var conc := Mats.mat("concrete_old")
	var x0: float = STAND_X[0]; var x1: float = STAND_X[1]
	var segs := [[x0, ST_E - 1.4]]
	for sg: Array in segs:
		for k in 5:
			var top := YL + 0.51 * (k + 1)
			var zf := 392.0 - 1.2 * k
			_bx("gr_stand", conc, Vector3(float(sg[0]), YL - 0.4, zf - 1.2), Vector3(float(sg[1]), top, zf), true)
			# a darker riser edge so the tiers read
			_bx("gr_nose", Mats.solid_color(Color(0.47, 0.47, 0.45), 0.95), Vector3(float(sg[0]), top - 0.04, zf - 0.02), Vector3(float(sg[1]), top + 0.005, zf + 0.01))
	# end walls
	for ex: float in [x0, ST_E - 1.4]:
		_bn("concrete_old", Vector3(ex - 0.2, YL - 0.4, 386.0), Vector3(ex, School.Y0 + 0.1, 392.0), true)
	# the two stairs between campus and field
	for sx: float in [ST_W, ST_E]:
		var a := Vector3(sx, YL, 393.0)
		var b := Vector3(sx, School.Y0, 385.8)
		Kit.stairs(B, body, a, b, 2.0, "concrete")
		for s: float in [-1.0, 1.0]:
			Kit.railing(B, a + Vector3(s * 0.95, 0, 0), b + Vector3(s * 0.95, 0, 0), 0.9, "pipe")
	# 朝礼台 at the foot of the stand, facing the field
	var cx := -74.0
	var p0 := Vector3(cx - 1.4, YL, 393.6); var p1 := Vector3(cx + 1.4, YL + 1.2, 395.6)
	var grn := Mats.mat("steel_painted_green")
	_bx("gr_steel", grn, Vector3(p0.x, p1.y - 0.12, p0.z), Vector3(p1.x, p1.y, p1.z), true)
	for c: Vector2 in [Vector2(p0.x + 0.1, p0.z + 0.1), Vector2(p1.x - 0.1, p0.z + 0.1), Vector2(p0.x + 0.1, p1.z - 0.1), Vector2(p1.x - 0.1, p1.z - 0.1)]:
		_bx("gr_steel", grn, Vector3(c.x - 0.06, YL, c.y - 0.06), Vector3(c.x + 0.06, p1.y - 0.12, c.y + 0.06))
	_bx("gr_steel", grn, Vector3(p0.x + 0.1, YL + 0.5, p1.z - 0.05), Vector3(p1.x - 0.1, YL + 0.56, p1.z))
	_bn("plastic_white", Vector3(p0.x + 0.15, p1.y - 0.11, p1.z - 0.04), Vector3(p1.x - 0.15, p1.y - 0.02, p1.z + 0.01))
	Kit.railing(B, Vector3(p0.x + 0.05, p1.y, p0.z + 0.05), Vector3(p0.x + 0.05, p1.y, p1.z - 0.05), 0.8, "pipe")
	Kit.railing(B, Vector3(p1.x - 0.05, p1.y, p0.z + 0.05), Vector3(p1.x - 0.05, p1.y, p1.z - 0.05), 0.8, "pipe")
	Kit.stairs(B, body, Vector3(cx, YL, 392.75), Vector3(cx, p1.y, 393.6), 1.0, "metal_dark")

func _field_props() -> void:
	var grn := Mats.mat("steel_painted_green")
	# 鉄棒: three heights by the west bank
	var hs := [0.9, 1.2, 1.5]
	for i in 4:
		var z := 400.0 + 1.6 * i
		var ph := float(hs[mini(i, 2)]) if i < 3 else float(hs[2])
		ph = maxf(ph, float(hs[maxi(i - 1, 0)]))
		_bx("gr_steel", grn, Vector3(-111.54, YL, z - 0.04), Vector3(-111.46, YL + ph + 0.05, z + 0.04))
		if i > 0:
			B.add_cylinder("metal_dark", Vector3(-111.5, YL + float(hs[i - 1]), z - 1.6), Vector3(-111.5, YL + float(hs[i - 1]), z), 0.018, -1.0, 6)
	# long-jump runway and sand pit in the north-east corner
	var sand := Mats.solid_color(Color(0.78, 0.71, 0.56), 0.98)
	_bx("gr_sand", sand, Vector3(-41.0, YL - 0.1, 395.0), Vector3(-36.5, YL + 0.05, 398.5))
	_bn("wood_weathered", Vector3(-41.2, YL - 0.1, 394.8), Vector3(-36.3, YL + 0.08, 395.0))
	_bn("wood_weathered", Vector3(-41.2, YL - 0.1, 398.5), Vector3(-36.3, YL + 0.08, 398.7))
	_bn("wood_weathered", Vector3(-41.2, YL - 0.1, 395.0), Vector3(-41.0, YL + 0.08, 398.5))
	_strip("gr_line", _line, Vector2(-62.0, 396.0), Vector2(-42.5, 396.0), YL + 0.045, 0.05)
	_strip("gr_line", _line, Vector2(-62.0, 397.5), Vector2(-42.5, 397.5), YL + 0.045, 0.05)
	_bn("plastic_white", Vector3(-42.5, YL + 0.02, 395.95), Vector3(-42.3, YL + 0.06, 397.55))
	# a line marker cart and a rake left at the stand's foot
	_bn("metal_dark", Vector3(-60.4, YL + 0.12, 393.2), Vector3(-59.8, YL + 0.5, 393.6))
	B.add_cylinder("metal_dark", Vector3(-60.1, YL + 0.12, 393.0), Vector3(-60.1, YL + 0.12, 393.8), 0.12, -1.0, 8)
	B.add_cylinder("metal_dark", Vector3(-60.1, YL + 0.5, 393.6), Vector3(-60.1, YL + 0.95, 394.1), 0.015, -1.0, 6)
	B.add_cylinder("wood_light", Vector3(-58.0, YL + 0.05, 393.0), Vector3(-56.0, YL + 0.2, 393.2), 0.02, -1.0, 6)
	B.add_box("wood_light", Vector3(-56.0, YL + 0.08, 393.2), Vector3(0.08, 0.08, 0.6))
	# a gym bag someone forgot by the bend of the track
	_bx("gr_bag", Mats.colored_fabric(Color(0.16, 0.24, 0.5)), Vector3(-105.75, YL + 0.03, 425.8), Vector3(-105.05, YL + 0.32, 426.2))
	B.add_cylinder("metal_dark", Vector3(-105.6, YL + 0.32, 426.0), Vector3(-105.2, YL + 0.32, 426.0), 0.02, -1.0, 6)
	# a wire basket of balls
	B.add_cylinder_mat("gr_basket", _net, Vector3(-103.0, YL + 0.15, 446.0), Vector3(-103.0, YL + 0.95, 446.0), 0.45, 0.5, 12, false)
	B.add_cylinder("metal_dark", Vector3(-103.0, YL + 0.94, 446.0), Vector3(-103.0, YL + 0.97, 446.0), 0.51, -1.0, 12, false)
	for k in 4:
		B.add_cylinder("metal_dark", Vector3(-103.0 + 0.4 * cos(k * PI * 0.5), YL, 446.0 + 0.4 * sin(k * PI * 0.5)), Vector3(-103.0 + 0.4 * cos(k * PI * 0.5), YL + 0.2, 446.0 + 0.4 * sin(k * PI * 0.5)), 0.03, -1.0, 6)
	for k in 9:
		var a := k * 2.4
		var rr := 0.12 + 0.25 * float(k % 3) / 2.0
		B.add_cylinder("plastic_white", Vector3(-103.0 + rr * cos(a), YL + 0.75 + 0.05 * (k % 2), 446.0 + rr * sin(a)), Vector3(-103.0 + rr * cos(a), YL + 0.95 + 0.05 * (k % 2), 446.0 + rr * sin(a)), 0.11, -1.0, 10)

# ------------------------------------------------------------------ ball field
func _baseball() -> void:
	var y := YL + 0.045
	var black := Mats.solid_color(Color(0.38, 0.31, 0.25), 0.97)
	_bx("gr_infield", black, Vector3(1.0, YL + 0.028, 423.0), Vector3(36.0, YL + 0.036, 458.0))
	# foul lines: first base along -z, third base along -x
	_strip("gr_line", _line, H, Vector2(H.x, 413.5), y, 0.08)
	_strip("gr_line", _line, H, Vector2(-40.0, H.y), y, 0.08)
	var b1 := H + Vector2(0, -27.43)
	var b3 := H + Vector2(-27.43, 0)
	var b2 := H + Vector2(-27.43, -27.43)
	for b: Vector2 in [b1, b2, b3]:
		_bn("plastic_white", Vector3(b.x - 0.19, YL + 0.03, b.y - 0.19), Vector3(b.x + 0.19, YL + 0.11, b.y + 0.19))
	_bn("plastic_white", Vector3(H.x - 0.22, YL + 0.03, H.y - 0.22), Vector3(H.x + 0.22, YL + 0.05, H.y + 0.22))
	# batter's boxes
	for s: float in [-1.0, 1.0]:
		var c := H + Vector2(s, -s) * 0.75
		var q := [c + Vector2(-0.6, -0.6), c + Vector2(0.6, -0.6), c + Vector2(0.6, 0.6), c + Vector2(-0.6, 0.6)]
		var bas := Basis(Vector3.UP, PI * 0.25)
		var cc := Vector3(c.x, y, c.y)
		for e in 4:
			var o := Vector3(0, 0, 0)
			var sz := Vector3(1.8, 0.012, 0.05) if e % 2 == 0 else Vector3(0.05, 0.012, 0.9)
			o = Vector3(0, 0, -0.45 if e == 0 else 0.45) if e % 2 == 0 else Vector3(-0.9 if e == 1 else 0.9, 0, 0)
			B.add_box_mat("gr_line", _line, cc + bas * o, sz, bas)
	# a foul ball nobody went after
	B.add_cylinder("plastic_white", Vector3(-20.0, YL + 0.03, 446.0), Vector3(-20.0, YL + 0.1, 446.0), 0.037, -1.0, 10)
	# mound
	var m := H + Vector2(-13.04, -13.04)
	var md := Mats.solid_color(Color(0.36, 0.29, 0.22), 0.97)
	B.add_cylinder_mat("gr_mound", md, Vector3(m.x, YL, m.y), Vector3(m.x, YL + 0.16, m.y), 2.7, 2.2, 16)
	B.add_box_mat("gr_line", _line, Vector3(m.x, YL + 0.17, m.y), Vector3(0.6, 0.02, 0.15), Basis(Vector3.UP, PI * 0.25))
	# backstop: an arc behind home, concrete wall at the bottom
	var arc: Array = []
	for i in 10:
		var a := deg_to_rad(-20.0 + 130.0 * i / 9.0)
		arc.append(H + Vector2(cos(a), sin(a)) * 8.6)
	_net_run(arc, 9.0, YL, 2.6, 1.2)
	# side nets along both lines
	_net_run([Vector2(42.6, 451.0), Vector2(42.6, 413.0)], 6.0, YL, 4.0)
	_net_run([Vector2(30.6, 464.6), Vector2(-30.0, 464.6)], 6.0, YL, 4.0)
	# benches
	_bench(Vector2(39.6, 436.0), Vector2(-1, 0), 8.0)
	_bench(Vector2(16.0, 461.8), Vector2(0, -1), 8.0)
	# a field roller by the first-base bench
	B.add_cylinder("concrete", Vector3(40.4, YL + 0.36, 443.0), Vector3(41.3, YL + 0.36, 443.0), 0.36, -1.0, 12)
	B.add_cylinder("metal_dark", Vector3(40.4, YL + 0.36, 443.0), Vector3(40.85, YL + 0.95, 444.4), 0.02, -1.0, 6)
	B.add_cylinder("metal_dark", Vector3(41.3, YL + 0.36, 443.0), Vector3(40.85, YL + 0.95, 444.4), 0.02, -1.0, 6)
	B.add_cylinder("metal_dark", Vector3(40.5, YL + 0.95, 444.4), Vector3(41.2, YL + 0.95, 444.4), 0.025, -1.0, 6)
	# a safety net along the drop below the gym
	_net_run([Vector2(-30.0, 407.2), Vector2(46.0, 407.2)], 1.6, NAN, 3.0)

## dugout bench: back wall, roof, bench, facing `f`
func _bench(c: Vector2, f: Vector2, L: float) -> void:
	var r := Vector2(-f.y, f.x)
	var bas := Basis(Vector3(r.x, 0, r.y), Vector3.UP, Vector3(f.x, 0, f.y))
	var P := func(u: float, v: float, yy: float) -> Vector3: return Vector3(c.x + r.x * u + f.x * v, yy, c.y + r.y * u + f.y * v)
	B.add_box("concrete_old", P.call(0.0, -0.9, YL + 1.1), Vector3(L, 2.2, 0.2), bas)
	Kit.add_box_collider(body, P.call(0.0, -0.9, YL + 1.1), Vector3(L, 2.2, 0.2), bas)
	for s: float in [-1.0, 1.0]:
		B.add_box("concrete_old", P.call(s * L * 0.5, -0.4, YL + 1.1), Vector3(0.2, 2.2, 1.2), bas)
		Kit.add_box_collider(body, P.call(s * L * 0.5, -0.4, YL + 1.1), Vector3(0.2, 2.2, 1.2), bas)
	B.add_box("sheet_metal_roof", P.call(0.0, -0.2, YL + 2.28), Vector3(L + 0.4, 0.08, 1.8), bas)
	B.add_box("wood_weathered", P.call(0.0, -0.55, YL + 0.45), Vector3(L - 0.6, 0.06, 0.4), bas)
	for u: float in [-L * 0.35, 0.0, L * 0.35]:
		B.add_box("metal_dark", P.call(u, -0.55, YL + 0.21), Vector3(0.06, 0.42, 0.3), bas)
	# bats and a helmet crate
	B.add_box("wood_dark", P.call(L * 0.3, -0.3, YL + 0.25), Vector3(0.6, 0.5, 0.4), bas)
	for k in 4:
		B.add_cylinder("wood_light", P.call(-L * 0.3 + k * 0.12, -0.72, YL + 0.02), P.call(-L * 0.3 + k * 0.12 + 0.05, -0.78, YL + 0.86), 0.03, 0.02, 6)

# ------------------------------------------------------------------ pool
func _pool() -> void:
	var dk := DK()
	var y0 := School.Y0 - 0.3
	var conc := Mats.mat("concrete")
	var p := POOL; var t := TANK
	# plinth around the tank
	for r: Array in [[p[0], p[1], p[2], t[2]], [p[0], p[1], t[3], p[3]], [p[0], t[0], t[2], t[3]], [t[1], p[1], t[2], t[3]]]:
		_bx("gr_pconc", conc, Vector3(r[0], y0 - 0.8, r[2]), Vector3(r[1], dk, r[3]), true)
	_bx("gr_pconc", conc, Vector3(t[0], y0 - 0.8, t[2]), Vector3(t[1], dk - 1.2, t[3]), true)
	# faded paint inside the tank
	var paint := Mats.solid_color(Color(0.44, 0.6, 0.62), 0.7)
	_bx("gr_paint", paint, Vector3(t[0], dk - 1.21, t[2]), Vector3(t[1], dk - 1.19, t[3]))
	for r: Array in [[t[0], t[1], t[2], t[2] + 0.02], [t[0], t[1], t[3] - 0.02, t[3]], [t[0], t[0] + 0.02, t[2], t[3]], [t[1] - 0.02, t[1], t[2], t[3]]]:
		_bx("gr_paint", paint, Vector3(r[0], dk - 1.2, r[2]), Vector3(r[1], dk - 0.02, r[3]))
	# coping
	var cop := Mats.solid_color(Color(0.86, 0.86, 0.82), 0.8)
	for r: Array in [[t[0] - 0.3, t[1] + 0.3, t[2] - 0.3, t[2]], [t[0] - 0.3, t[1] + 0.3, t[3], t[3] + 0.3], [t[0] - 0.3, t[0], t[2], t[3]], [t[1], t[1] + 0.3, t[2], t[3]]]:
		_bx("gr_cop", cop, Vector3(r[0], dk, r[2]), Vector3(r[1], dk + 0.04, r[3]))
	# out of season: green water, leaves on it
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/town/water.gdshader")
	wm.set_shader_parameter("deep", Color(0.09, 0.17, 0.11))
	wm.set_shader_parameter("shallow", Color(0.22, 0.31, 0.18))
	wm.set_shader_parameter("flow", 0.0)
	B.add_box_mat("gr_water", wm, Vector3((t[0] + t[1]) * 0.5, dk - 0.36, (t[2] + t[3]) * 0.5), Vector3(t[1] - t[0] - 0.04, 0.02, t[3] - t[2] - 0.04))
	var leaf_cols := [Color(0.62, 0.42, 0.14), Color(0.55, 0.3, 0.12), Color(0.72, 0.58, 0.2)]
	for i in 70:
		var lx := rng.randf_range(t[0] + 0.3, t[1] - 0.3)
		var lz := rng.randf_range(t[2] + 0.3, t[3] - 0.3)
		if i % 3 == 0:
			lz = rng.randf_range(t[3] - 1.4, t[3] - 0.2)   # the wind piles them on the south side
		var lm := Mats.solid_color(leaf_cols[i % 3], 0.9)
		B.add_box_mat("gr_leaf%d" % (i % 3), lm, Vector3(lx, dk - 0.345, lz), Vector3(0.14, 0.006, 0.09), Basis(Vector3.UP, rng.randf() * TAU))
	# lane numbers and starting blocks on the west end
	for i in 6:
		var lz := float(t[2]) + 1.0 + 2.0 * i
		_bn("plastic_white", Vector3(t[0] - 1.1, dk, lz - 0.25), Vector3(t[0] - 0.55, dk + 0.42, lz + 0.25), false)
		_bx("gr_blk", Mats.solid_color(Color(0.2, 0.32, 0.55), 0.6), Vector3(t[0] - 1.1, dk + 0.42, lz - 0.25), Vector3(t[0] - 0.5, dk + 0.46, lz + 0.25))
		_label(str(i + 1), Vector3(t[0] - 1.115, dk + 0.22, lz), Vector3(-1, 0, 0), 0.004, Color(0.1, 0.1, 0.12), 48)
	# fence on the deck edge
	var fen: Array = [Vector2(p[0], p[2]), Vector2(p[1], p[2]), Vector2(p[1], p[3]), Vector2(p[0], p[3]), Vector2(p[0], p[2])]
	_net_run(fen, 1.8, dk, 2.5)
	# notice and padlocked gate on the south side, toward the stand
	var gx := -86.0
	_bn("steel_painted_green", Vector3(gx - 0.8, dk, p[3] + 0.02), Vector3(gx + 0.8, dk + 1.7, p[3] + 0.07))
	_bn("metal_dark", Vector3(gx - 0.05, dk + 0.9, p[3] + 0.07), Vector3(gx + 0.05, dk + 1.05, p[3] + 0.12))
	_bn("plastic_white", Vector3(-71.2, dk + 0.5, p[3] + 0.08), Vector3(-68.8, dk + 1.6, p[3] + 0.1))
	_label("プール\n使用期間外\n立入禁止", Vector3(-70.0, dk + 1.05, p[3] + 0.105), Vector3(0, 0, 1), 0.0028, Color(0.6, 0.08, 0.06))
	# steps from the walkway up to the gate
	Kit.stairs(B, body, Vector3(gx, School.Y0, p[3] + 1.8), Vector3(gx, dk, p[3] + 0.05), 1.6, "concrete")
	# 更衣室 at the west end
	var hy0 := School.Y0 - 0.2
	var hy1 := School.Y0 + 3.0
	var hut := HUT
	_bx("gr_hut", Mats.mat("plaster_cream"), Vector3(hut[0], hy0, hut[2]), Vector3(hut[1], hy1, hut[3]), true)
	_bn("concrete_old", Vector3(hut[0] - 0.05, hy0, hut[2] - 0.05), Vector3(hut[1] + 0.05, School.Y0 + 0.5, hut[3] + 0.05))
	Kit.flat_parapet_roof(B, hut[0] - 0.2, hut[2] - 0.2, hut[1] + 0.2, hut[3] + 0.2, hy1 + 0.15, 0.3, "concrete")
	for dz: Array in [[372.0, "男子更衣室"], [379.0, "女子更衣室"]]:
		var z := float(dz[0])
		_bn("steel_painted_green", Vector3(hut[0] - 0.06, School.Y0, z - 0.5), Vector3(hut[0] + 0.02, School.Y0 + 2.0, z + 0.5))
		_bn("metal_dark", Vector3(hut[0] - 0.1, School.Y0 + 0.95, z + 0.3), Vector3(hut[0] - 0.05, School.Y0 + 1.05, z + 0.38))
		_bn("plastic_white", Vector3(hut[0] - 0.08, School.Y0 + 2.15, z - 0.55), Vector3(hut[0] - 0.04, School.Y0 + 2.5, z + 0.55))
		_label(str(dz[1]), Vector3(hut[0] - 0.085, School.Y0 + 2.325, z), Vector3(-1, 0, 0), 0.0024, Color(0.12, 0.12, 0.14))
	# small high windows
	for z: float in [370.5, 374.5, 377.0, 381.0]:
		_bx("gr_glass", Mats.mat("glass_frosted"), Vector3(hut[0] - 0.04, School.Y0 + 2.1, z - 0.45), Vector3(hut[0], School.Y0 + 2.6, z + 0.45))
	# a foot-wash tap trough between hut and pool
	_bn("concrete", Vector3(-102.0, School.Y0, 383.4), Vector3(-98.0, School.Y0 + 0.7, 384.2), true)
	for k in 4:
		B.add_cylinder("aluminium", Vector3(-101.5 + k * 1.0, School.Y0 + 0.7, 383.6), Vector3(-101.5 + k * 1.0, School.Y0 + 0.95, 383.6), 0.02, -1.0, 6)

# ------------------------------------------------------------------ 体育館 (in the 新館 frame)
const GX := [4.0, 34.0]
const GZ := [13.0, 31.0]

func _gym() -> void:
	var ny := Shinkan.NY
	var eh := ny + 7.5
	var x0: float = GX[0]; var x1: float = GX[1]; var z0: float = GZ[0]; var z1: float = GZ[1]
	var wall := Mats.mat("plaster_cream")
	var band := Mats.mat("concrete_old")
	var th := 0.3
	# base slab
	_lb("concrete", Vector3(x0 - 0.3, ny - 0.9, z0 - 0.3), Vector3(x1 + 0.3, ny, z1 + 0.3), true)
	# long walls (north z0, south z1) and the east end, solid
	for zz: float in [z0, z1 - th]:
		_lbm("gr_gwall", wall, Vector3(x0, ny, zz), Vector3(x1, eh, zz + th), true)
		_lbm("gr_gband", band, Vector3(x0 - 0.04, ny, zz - 0.04), Vector3(x1 + 0.04, ny + 1.2, zz + th + 0.04))
	_lbm("gr_gwall", wall, Vector3(x1 - th, ny, z0), Vector3(x1, eh, z1), true)
	_lbm("gr_gband", band, Vector3(x1 - th - 0.04, ny, z0), Vector3(x1 + 0.04, ny + 1.2, z1))
	# west end with the entrance (z 19.5..24.5)
	var d0 := 19.5; var d1 := 24.5
	_lbm("gr_gwall", wall, Vector3(x0, ny, z0), Vector3(x0 + th, eh, d0), true)
	_lbm("gr_gwall", wall, Vector3(x0, ny, d1), Vector3(x0 + th, eh, z1), true)
	_lbm("gr_gwall", wall, Vector3(x0, ny + 3.2, d0), Vector3(x0 + th, eh, d1), true)
	_lbm("gr_gband", band, Vector3(x0 - 0.04, ny, z0), Vector3(x0 + th + 0.04, ny + 1.2, d0))
	_lbm("gr_gband", band, Vector3(x0 - 0.04, ny, d1), Vector3(x0 + th + 0.04, ny + 1.2, z1))
	var door := Mats.mat("steel_painted_green")
	_lbm("gr_gdoor", door, Vector3(x0 + 0.1, ny, d0), Vector3(x0 + 0.2, ny + 3.2, d1), true)
	_lb("metal_dark", Vector3(x0 + 0.06, ny, (d0 + d1) * 0.5 - 0.02), Vector3(x0 + 0.1, ny + 3.2, (d0 + d1) * 0.5 + 0.02))
	for s: float in [-1.0, 1.0]:
		_lb("aluminium", Vector3(x0 + 0.02, ny + 1.0, (d0 + d1) * 0.5 + s * 0.25 - 0.03), Vector3(x0 + 0.1, ny + 1.3, (d0 + d1) * 0.5 + s * 0.25 + 0.03))
	# canopy + steps
	_lb("concrete", Vector3(x0 - 2.2, ny + 3.35, d0 - 1.0), Vector3(x0, ny + 3.55, d1 + 1.0))
	_lb("concrete_old", Vector3(x0 - 1.2, ny - 0.6, d0 - 0.5), Vector3(x0, ny - 0.2, d1 + 0.5), true)
	_lb("concrete_old", Vector3(x0 - 0.6, ny - 0.6, d0 - 0.5), Vector3(x0, ny, d1 + 0.5), true)
	var sign_p := gw(x0 - 0.08, ny + 4.6, (z0 + z1) * 0.5)
	_lbm("gr_gsign", Mats.mat("wood_dark"), Vector3(x0 - 0.06, ny + 4.05, 18.0), Vector3(x0, ny + 5.15, 26.0))
	_label("体 育 館", sign_p, -Shinkan.ex(), 0.009, Color(0.95, 0.93, 0.86))
	# high windows and floor vents on the long walls
	var glass := Mats.solid_color(Color(0.16, 0.2, 0.24), 0.15, 0.3)
	var x := x0 + 2.2
	while x < x1 - 1.5:
		for side: Array in [[z0, -1.0], [z1, 1.0]]:
			var o := float(side[1]) * 0.03
			var zw := float(side[0])
			_lbm("gr_gglass", glass, Vector3(x - 1.2, ny + 4.4, zw + o - 0.03), Vector3(x + 1.2, ny + 6.6, zw + o + 0.03))
			_lb("aluminium", Vector3(x - 1.28, ny + 4.32, zw + o * 1.6 - 0.03), Vector3(x + 1.28, ny + 4.4, zw + o * 1.6 + 0.03))
			_lb("aluminium", Vector3(x - 0.03, ny + 4.4, zw + o * 1.6 - 0.03), Vector3(x + 0.03, ny + 6.6, zw + o * 1.6 + 0.03))
			_lbm("gr_gglass", glass, Vector3(x - 0.9, ny + 0.3, zw + o * 2.2 - 0.03), Vector3(x + 0.9, ny + 0.85, zw + o * 2.2 + 0.03))
		x += 3.5
	# a steel catwalk outside the high windows on the field side, with its ladder
	_lb("metal_dark", Vector3(x0 + 0.5, ny + 4.05, z1), Vector3(x1 - 0.5, ny + 4.13, z1 + 0.8))
	Kit.railing(B, gw(x0 + 0.5, ny + 4.13, z1 + 0.78), gw(x1 - 0.5, ny + 4.13, z1 + 0.78), 1.0, "pipe")
	# barrel roof across the short span
	var span := (z1 - z0) + 0.8
	var s_r := 2.6
	var rr := (span * span / 4.0 + s_r * s_r) / (2.0 * s_r)
	var cz := (z0 + z1) * 0.5
	var cy := eh + s_r - rr
	var al := asin(span * 0.5 / rr)
	var n := 14
	var roof_m := Mats.mat("sheet_metal_roof")
	for i in n:
		var a0 := -al + 2.0 * al * i / n
		var a1 := -al + 2.0 * al * (i + 1) / n
		var am := (a0 + a1) * 0.5
		var c := gw((x0 + x1) * 0.5, cy + rr * cos(am), cz + rr * sin(am))
		var bas := R * Basis(Vector3.RIGHT, am)
		B.add_box_mat("gr_groof", roof_m, c, Vector3(x1 - x0 + 0.8, 0.14, 2.0 * rr * sin((a1 - a0) * 0.5) + 0.04), bas)
		# gable infill under the arc at both ends
		var zz := cz + rr * sin(am)
		var top := cy + rr * cos(am) - 0.1
		if top > eh:
			for gx: float in [x0, x1 - th]:
				var zw := 2.0 * rr * sin((a1 - a0) * 0.5) + 0.02
				_lbm("gr_gwall", wall, Vector3(gx, eh - 0.05, zz - zw * 0.5), Vector3(gx + th, top, zz + zw * 0.5))
	# gutters and downpipes on the long sides
	for zz: float in [z0 - 0.45, z1 + 0.45]:
		_lb("metal_dark", Vector3(x0 - 0.3, eh - 0.15, zz - 0.1), Vector3(x1 + 0.3, eh, zz + 0.1))
		for xx: float in [x0 + 0.5, x1 - 0.5]:
			_lb("metal_dark", Vector3(xx - 0.06, ny, zz - 0.06), Vector3(xx + 0.06, eh, zz + 0.06))

# ------------------------------------------------------------------ 裏門
func _urakado() -> void:
	var zt := 465.2
	var yt := Terrain.h(ST_S, zt + 0.6)
	var a := Vector3(ST_S, YL, 456.8)
	var b := Vector3(ST_S, yt, zt)
	Kit.stairs(B, body, a, b, 2.0, "concrete")
	for s: float in [-1.0, 1.0]:
		Kit.railing(B, a + Vector3(s * 0.95, 0, 0), b + Vector3(s * 0.95, 0, 0), 0.9, "pipe")
	# gate pillars, the gate folded back, a sign for the people who walk through
	for s: float in [-1.0, 1.0]:
		_bn("concrete", Vector3(ST_S + s * 1.45 - 0.2, yt - 0.3, zt + 0.4), Vector3(ST_S + s * 1.45 + 0.2, yt + 1.6, zt + 0.8), true)
	_bn("steel_painted_green", Vector3(ST_S + 1.6, yt, zt + 0.85), Vector3(ST_S + 3.6, yt + 1.3, zt + 0.9))
	_bn("plastic_white", Vector3(ST_S - 1.65, yt + 0.6, zt + 0.82), Vector3(ST_S - 1.25, yt + 1.5, zt + 0.84))
	_bn("wood_dark", Vector3(ST_S - 4.4, yt + 0.3, zt + 0.95), Vector3(ST_S - 2.2, yt + 1.5, zt + 1.0))
	B.add_cylinder("wood_dark", Vector3(ST_S - 4.2, yt - 0.2, zt + 0.98), Vector3(ST_S - 4.2, yt + 0.3, zt + 0.98), 0.05, -1.0, 6)
	B.add_cylinder("wood_dark", Vector3(ST_S - 2.4, yt - 0.2, zt + 0.98), Vector3(ST_S - 2.4, yt + 0.3, zt + 0.98), 0.05, -1.0, 6)
	_label("朝霧高校 裏門\n通り抜けの方は\n自転車を降りてください", Vector3(ST_S - 3.3, yt + 0.9, zt + 1.005), Vector3(0, 0, 1), 0.0026, Color(0.93, 0.9, 0.82))
	_label("朝霧高校", Vector3(ST_S - 1.45, yt + 1.05, zt + 0.845), Vector3(0, 0, 1), 0.0024, Color(0.12, 0.12, 0.14))
	# a worn path on into the orchards
	var dirt := Mats.mat("dirt")
	var z := zt + 0.6
	while z < 476.0:
		var g := Terrain.hg(ST_S, z + 0.5)
		B.add_box_mat("gr_path", dirt, Vector3(ST_S, g + 0.02, z + 0.5), Vector3(1.6, 0.06, 1.02))
		z += 1.0

# ------------------------------------------------------------------ lights, trees, anchors
func _lighting() -> void:
	for p: Vector3 in [Vector3(ST_W + 1.6, School.Y0, 385.0), Vector3(ST_E + 1.6, School.Y0, 385.0), Vector3(ST_S + 1.8, YL, 455.6)]:
		B.add_cylinder("metal_dark", p, p + Vector3(0, 4.6, 0), 0.06, -1.0, 8)
		B.add_box("metal_dark", p + Vector3(-0.35, 4.6, 0), Vector3(0.8, 0.08, 0.14))
		B.add_box_mat("gr_lamp", Mats.emissive(Color(1.0, 0.92, 0.78), 1.6), p + Vector3(-0.65, 4.52, 0), Vector3(0.3, 0.06, 0.12))
		var ol := OmniLight3D.new()
		ol.position = p + Vector3(-0.65, 4.3, 0)
		ol.omni_range = 11.0
		ol.light_color = Color(1.0, 0.9, 0.75)
		ol.light_energy = 1.0
		ol.set_meta("e", 1.0)
		add_child(ol)
		_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = float(l.get_meta("e")) if dark else 0.0

func _trees() -> void:
	var spots: Array[Vector3] = []
	var x := -111.0
	while x < -38.0:
		spots.append(Vector3(x + rng.randf_range(-1.0, 1.0), 0, 467.5 + rng.randf_range(0.0, 1.5)))
		x += 9.5
	var z := 398.0
	while z < 455.0:
		spots.append(Vector3(-123.5 + rng.randf_range(-0.8, 0.8), 0, z))
		z += 11.0
	for i in spots.size():
		spots[i].y = Terrain.h(spots[i].x, spots[i].z)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := 0.8 + rng.randf() * 0.3
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(s, s, s)), spots[i]))
		mm.set_instance_custom_data(i, Color(0.95, 0.42 + rng.randf() * 0.2, 0.9, 0.4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	for p: Vector3 in spots:
		Kit.add_box_collider(body, p + Vector3(0, 1.5, 0), Vector3(0.5, 3.0, 0.5))

func _markers() -> void:
	var defs := [
		["grounds_stand", Vector3(-74.0, School.Y0, 385.4), PI],
		["pool_side", Vector3(-80.0, School.Y0, 385.0), 0.0],
		["gym_front", gw(1.0, Shinkan.NY - 0.4, 22.0), -Shinkan.ANG - PI * 0.5],
		["home_plate", Vector3(H.x - 1.5, YL, H.y - 1.5), atan2(1.0, 1.0)],
		["urakado", Vector3(ST_S, Terrain.h(ST_S, 467.5), 467.5), 0.0],
	]
	for df: Array in defs:
		var an := Anchor.new()
		an.anchor_name = df[0]
		an.position = df[1]
		an.rotation.y = df[2]
		an.name = "A_" + df[0]
		add_child(an)
	var ints := [
		["pool_notice", "수영장 사용 금지 안내", Vector3(-70.0, DK() + 1.05, POOL[3] + 0.4)],
		["chourei_dai", "조회대", Vector3(-74.0, YL + 1.4, 394.6)],
		["gym_door", "체육관 문", gw(GX[0] - 0.4, Shinkan.NY + 1.2, 22.0)],
		["field_roller", "정지 롤러", Vector3(40.85, YL + 0.6, 443.6)],
		["urakado_sign", "裏門 안내판", Vector3(ST_S - 3.3, Terrain.h(ST_S, 466.5) + 0.9, 466.6)],
		["tetsubou", "철봉", Vector3(-111.5, YL + 1.0, 402.4)],
		["wasuremono", "누군가 두고 간 체육복 가방", Vector3(-105.4, YL + 0.3, 426.0)],
		["ball_kago", "공 바구니", Vector3(-103.0, YL + 0.5, 446.0)],
		["soccer_goal", "축구 골대", Vector3(TRACK_C.x + TRACK_HL - 2.0, YL + 1.0, TRACK_C.y)],
		["stray_ball", "굴러온 야구공", Vector3(-20.0, YL + 0.1, 446.0)],
		["mound", "마운드", Vector3(H.x - 13.04, YL + 0.3, H.y - 13.04)],
		["third_base", "3루", Vector3(H.x - 27.43, YL + 0.2, H.y)],
	]
	for it_d: Array in ints:
		var it := Interactable.new()
		it.id = it_d[0]
		it.label = it_d[1]
		it.position = it_d[2]
		it.name = "I_" + it_d[0]
		add_child(it)
