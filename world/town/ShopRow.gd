class_name ShopRow
extends RefCounted
## A row of street-front buildings along a straight street. Default: an east-west street, front line at z = fz,
## `oz` = +1 when the row faces south (+z), -1 when it faces north. With `along_z` the street runs north-south:
## the front line is x = fz, `oz` = +1 faces east, and the "x" arguments below are z coordinates.
## Entries: {w, name, kind, style, bg, fg, vert, extra, floors, gap, set}
##   kind: glass / open / noren / izakaya / shutter / office / house / lot / vacant
##   style: modern (flat parapet roof) / machiya (tiled gable, ridge along the street)
## Fronts get a visible shop room (3.2 m) with shelves; the rest of the footprint is a solid collider.

const WY := TownPlan.WALK_Y
const FACADE_MODERN := ["plaster_cream", "mortar_grey", "plaster_white", "brick_brown", "concrete_old", "plaster_cream"]
const FACADE_MACHIYA := ["wood_dark", "plaster_white", "wood_weathered", "plaster_cream"]

var B: Kit.Batch
var body: StaticBody3D
var parent: Node3D
var rng := RandomNumberGenerator.new()
var fz := 0.0
var oz := 1.0
var D := 11.0
var _off := 0.0                 # per-building setback from the front line
var out := Vector3.BACK
var nrm := Vector3.BACK          # world axis across the street
var alv := Vector3.RIGHT         # world axis along the street
var zrow := false
var glows: Array[Node3D] = []   # lanterns etc. (for night toggles)
var spots: Dictionary = {}      # name -> front centre (for anchors / interactables)

func _init(batch: Kit.Batch, b: StaticBody3D, p: Node3D, front_z: float, facing_sign: float, depth := 11.0, seed_val := 7, along_z := false) -> void:
	B = batch
	body = b
	parent = p
	fz = front_z
	oz = facing_sign
	D = depth
	zrow = along_z
	if zrow:
		nrm = Vector3.RIGHT
		alv = Vector3.BACK
	out = nrm * oz
	rng.seed = seed_val

# ------------------------------------------------------------------ frame helpers (u = x, d = depth into the lot)
func P(x: float, y: float, d: float) -> Vector3:
	return alv * x + Vector3(0, WY + y, 0) + nrm * (fz - oz * (d + _off))

## size given as (along, up, across) → world size
func SZ(a: float, y: float, c: float) -> Vector3:
	return Vector3(c, y, a) if zrow else Vector3(a, y, c)

## tilt so the top leans down toward the street
func TILT(a: float) -> Basis:
	return Basis(Vector3.BACK, oz * a) if zrow else Basis(Vector3.RIGHT, -oz * a)

func RIDGE() -> String:
	return "z" if zrow else "x"

func BB(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> Array:
	var a := P(x0, y0, d0)
	var b := P(x1, y1, d1)
	return [Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)), Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))]

func _sorted(bb: Array) -> Array:
	var a: Vector3 = bb[0]
	var b: Vector3 = bb[1]
	return [Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)), Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))]

func box(mat: String, bb: Array, collide := false) -> void:
	bb = _sorted(bb)
	B.add_box(mat, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])
	if collide:
		Kit.add_box_collider(body, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func boxc(c: Color, bb: Array, rough := 0.6, metal := 0.0, collide := false) -> void:
	bb = _sorted(bb)
	B.add_box_mat("c_" + c.to_html(false) + "_%.1f%.1f" % [rough, metal], Mats.solid_color(c, rough, metal), (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])
	if collide:
		Kit.add_box_collider(body, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func glow(c: Color, bb: Array, e := 1.2) -> void:
	B.add_box_mat("g_" + c.to_html(false) + "_%.1f" % e, Mats.emissive(c, e), (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func label(text: String, pos: Vector3, facing: Vector3, size: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.transform = Kit.frame * Transform3D(Kit.facing_basis(facing), pos)
	parent.add_child(l)
	return l

# ------------------------------------------------------------------ row
const FILL_NAMES := ["田中", "山口", "石井", "木下", "藤原", "大野", "村上", "岡田"]

## Lays entries west → east from x0 to x1; once the list runs out the rest is filled with houses.
func build(x0: float, x1: float, entries: Array) -> void:
	var x := x0
	var i := 0
	while x < x1 - 2.5:
		var e: Dictionary
		if i < entries.size():
			e = entries[i]
		else:
			# ran out of listed buildings: fill with ordinary houses (or a garden plot if the gap is small)
			var rest := x1 - x
			e = {"w": minf(8.0, rest), "kind": "house" if rest >= 6.0 else "vacant", "name": FILL_NAMES[(i + int(absf(x))) % FILL_NAMES.size()]}
		var w: float = e.get("w", 6.0)
		if x + w > x1 - 3.0:
			w = x1 - x
		_off = e.get("set", 0.0)
		_building(x, x + w, e, i)
		x += w + float(e.get("gap", 0.0))
		i += 1
	_off = 0.0

func _building(x0: float, x1: float, e: Dictionary, idx: int) -> void:
	var kind: String = e.get("kind", "glass")
	spots[e.get("name", "")] = Kit.frame * P((x0 + x1) * 0.5, 0.0, -0.8)
	match kind:
		"house": _house(x0, x1, e, idx)
		"lot", "vacant": _lot(x0, x1, e, idx)
		_: _shop(x0, x1, e, idx)

func _shop(x0: float, x1: float, e: Dictionary, idx: int) -> void:
	var shop_name: String = e.get("name", "")
	var kind: String = e.get("kind", "glass")
	var style: String = e.get("style", "modern")
	var bg: Color = e.get("bg", Color(0.9, 0.88, 0.8))
	var fg: Color = e.get("fg", Color(0.15, 0.12, 0.1))
	var vert: String = e.get("vert", "")
	var extra: String = e.get("extra", "")
	var floors: int = e.get("floors", 2)
	var w := x1 - x0
	var xc := (x0 + x1) * 0.5
	var machiya := style == "machiya"
	var GF := 2.95
	var H: float = GF + (floors - 1) * 2.9 + (rng.randf_range(0.2, 0.6) if machiya else 0.4)
	var fac: String = (FACADE_MACHIYA[idx % FACADE_MACHIYA.size()] if machiya else FACADE_MODERN[(idx * 7 + 3) % FACADE_MODERN.size()])
	if e.has("facade"): fac = e.facade
	var room := 3.2
	box(fac, BB(x0, x1, GF, H, 0.25, D))
	box(fac, BB(x0, x1, 0.0, GF, room + 0.1, D))
	var fp := BB(x0, x1, 0, H, 0.15, D)
	Kit.add_box_collider(body, (fp[0] + fp[1]) * 0.5, fp[1] - fp[0])
	for xx: float in [x0 + 0.06, x1 - 0.06]:
		box(fac, BB(xx - 0.06, xx + 0.06, 0.0, H + 0.05, -0.08, room + 0.1))
	# side walls show where neighbours are lower / set back
	var r0 := BB(x0, x1, 0, 0, 0.25, D)
	if machiya:
		Kit.gable_roof(B, r0[0].x, r0[0].z, r0[1].x, r0[1].z, WY + H, 24.0, 0.3, "tile_roof_grey" if idx % 3 else "tile_roof_blue", RIDGE(), fac)
	else:
		Kit.flat_parapet_roof(B, r0[0].x, r0[0].z, r0[1].x, r0[1].z, WY + H, 0.7, fac)
		if idx % 4 == 2:   # rooftop water tank / sign frame on some modern blocks
			var tp := P(x0 + w * 0.7, H, D * 0.6)
			B.add_cylinder("plastic_white", tp, tp + Vector3(0, 1.3, 0), 0.6, 0.6, 12, true)
			B.add_box("metal_dark", tp + Vector3(0, -0.1, 0), Vector3(1.5, 0.2, 1.5))
	# upper windows (+ a balcony on some modern ones)
	var nwin := maxi(1, int(w / 2.6))
	for f in floors - 1:
		for k in nwin:
			var wx := x0 + w * (k + 0.5) / nwin
			var st: String = (["curtain", "blind", "house", "frosted"][(idx + k + f) % 4] if not machiya else "wood")
			if kind == "office": st = "blind"
			Kit.sash_window(B, P(wx, GF + 0.9 + f * 2.9, 0.25 - 0.005), minf(1.7, w / nwin - 0.6), 1.25, out, st, true)
		if not machiya and kind != "office" and f == floors - 2 and idx % 3 == 0 and w > 5.0:
			Kit.balcony(B, P(xc, GF + 0.15 + f * 2.9, 0.25), w - 1.2, 0.9, out, "balcony", idx % 2 == 0, idx)
	if kind == "office" and e.has("upper"):
		# window lettering on the first floor (塾, clinic, office)
		label(e.upper, P(xc, GF + 1.5, 0.24), out, 0.0035, Color(0.15, 0.25, 0.55))
	if machiya:
		for k in int(w / 0.12):
			var lx := x0 + 0.2 + k * 0.12
			if lx > x1 - 0.2: break
			box("wood_dark", BB(lx - 0.02, lx + 0.02, GF + 0.55, GF + 0.85, 0.18, 0.24))
		B.add_box("tile_roof_grey", P(xc, GF + 0.18, -0.25), SZ(w - 0.1, 0.08, 0.9), TILT(0.32))
	# sign band, vertical sign
	if kind != "shutter" or shop_name != "":
		Kit.shop_sign(parent, P(xc, GF - 0.12, -0.05), out, shop_name, minf(w - 0.6, 7.0), 0.58, bg, fg)
	else:
		boxc(bg, BB(x0 + 0.3, x1 - 0.3, GF - 0.42, GF + 0.18, 0.1, 0.22), 0.8)
	if vert != "":
		var side := -1.0 if idx % 2 == 0 else 1.0
		var vx := x0 + 0.5 if side < 0 else x1 - 0.5
		var vs := Kit.shop_sign(parent, P(vx, GF + 1.7 + 0.2 * vert.length(), -0.55), alv * side, vert, 0.48, 0.5 + 0.42 * vert.length(), bg, fg, true)
		vs.name = "VSign"
	match kind:
		"shutter": _front_shutter(x0, x1, GF, extra, bg)
		"glass", "office": _front_glass(x0, x1, GF, idx, kind == "office")
		"noren", "izakaya": _front_noren(x0, x1, GF, extra)
		"open": _front_open(x0, x1, GF)
	if kind != "shutter":
		_interior(x0, x1, GF, room, idx, extra, kind == "office")
	if kind == "izakaya":
		_lanterns(x0, x1, GF, shop_name)
	_extras(x0, x1, GF, extra, H)
	# AC units on the side of upper floors
	if floors >= 2 and idx % 2 == 1:
		Kit.ac_unit(B, P(x1 - 0.9, GF + 0.3, 0.25), out)

func _front_shutter(x0: float, x1: float, gf: float, extra: String, _bg: Color) -> void:
	box("shutter_metal", BB(x0 + 0.12, x1 - 0.12, 0.0, gf - 0.45, 0.16, 0.2))
	box("metal_dark", BB(x0 + 0.12, x1 - 0.12, gf - 0.45, gf - 0.15, -0.05, 0.25))
	var xc := (x0 + x1) * 0.5
	if extra == "lease":
		boxc(Color(0.97, 0.97, 0.94), BB(xc - 0.32, xc + 0.32, 1.15, 1.95, 0.145, 0.16))
		label("貸店舗\nテナント募集\n朝霧不動産", P(xc, 1.6, 0.14), out, 0.0016, Color(0.75, 0.12, 0.1))
	elif extra == "closing":
		boxc(Color(0.95, 0.94, 0.9), BB(xc - 0.28, xc + 0.28, 1.2, 1.85, 0.145, 0.16))
		label("閉店の\nお知らせ\n長い間\nありがとう\nございました", P(xc, 1.55, 0.14), out, 0.0012, Color(0.15, 0.15, 0.18))

func _front_glass(x0: float, x1: float, gf: float, idx: int, office: bool) -> void:
	var top := gf - 0.45
	var w := x1 - x0
	box("aluminium", BB(x0 + 0.12, x1 - 0.12, 0.0, 0.35, 0.12, 0.25))
	box("aluminium", BB(x0 + 0.12, x1 - 0.12, top - 0.06, top, 0.12, 0.25))
	var n := maxi(2, int(w / 1.5))
	for k in n + 1:
		var mx := lerpf(x0 + 0.15, x1 - 0.15, float(k) / n)
		box("aluminium", BB(mx - 0.03, mx + 0.03, 0.35, top, 0.14, 0.24))
	box("glass_clear", BB(x0 + 0.15, x1 - 0.15, 0.35, top, 0.18, 0.2))
	if office:
		# blinds half down behind the glass
		boxc(Color(0.85, 0.85, 0.82), BB(x0 + 0.2, x1 - 0.2, 1.3, top - 0.05, 0.3, 0.32), 0.7)
		return
	var dx := (x0 + x1) * 0.5
	boxc(Color(0.97, 0.95, 0.85), BB(dx + 0.15, dx + 0.45, 1.2, 1.4, 0.115, 0.12), 0.5)
	label("営業中", P(dx + 0.3, 1.3, 0.11), out, 0.0009, Color(0.7, 0.15, 0.1))
	if idx % 3 == 1:
		Kit.awning(B, P(dx, gf - 0.5, 0.15), w - 0.5, 0.9, 0.35, out, [Color(0.7, 0.2, 0.18), Color(0.2, 0.35, 0.55), Color(0.3, 0.45, 0.3)][idx % 3])

func _front_noren(x0: float, x1: float, gf: float, cloth: String) -> void:
	var xc := (x0 + x1) * 0.5
	var dw := minf(2.2, x1 - x0 - 1.6)
	for side: float in [-1.0, 1.0]:
		var a := xc + side * dw * 0.5
		var b := x0 + 0.15 if side < 0 else x1 - 0.15
		var lo := minf(a, b); var hi := maxf(a, b)
		box("wood_dark", BB(lo, hi, 0.0, 0.4, 0.12, 0.25))
		var xx := lo + 0.05
		while xx < hi - 0.03:
			box("wood_dark", BB(xx, xx + 0.035, 0.4, gf - 0.45, 0.16, 0.2))
			xx += 0.11
		box("glass_frosted", BB(lo, hi, 0.4, gf - 0.45, 0.22, 0.23))
	box("wood_dark", BB(x0 + 0.12, x1 - 0.12, gf - 0.5, gf - 0.38, 0.1, 0.26))
	var mat: String = {"red": "cloth_noren_red", "blue": "cloth_noren_blue"}.get(cloth, "cloth_noren_blue")
	Kit.noren(B, P(xc, gf - 0.55, 0.0), dw, 1.0, out, mat, 3)

func _front_open(x0: float, x1: float, gf: float) -> void:
	box("metal_dark", BB(x0 + 0.12, x1 - 0.12, gf - 0.45, gf - 0.15, -0.05, 0.25))
	box("wood_weathered", BB(x0 + 0.5, x1 - 0.5, 0.0, 0.55, -0.95, 0.2), true)
	box("wood_weathered", BB(x0 + 0.5, x1 - 0.5, 0.55, 0.85, -0.45, 0.2))

func _interior(x0: float, x1: float, gf: float, room: float, idx: int, extra: String, office: bool) -> void:
	var ceil_y := gf - 0.45
	box("interior_warm", BB(x0 + 0.12, x1 - 0.12, 0.0, ceil_y, room, room + 0.1))
	box("interior_warm", BB(x0 + 0.1, x1 - 0.1, ceil_y, ceil_y + 0.05, 0.2, room + 0.1))
	glow(Color(1.0, 0.95, 0.85) if not office else Color(0.9, 0.95, 1.0), BB(x0 + 0.6, x1 - 0.6, ceil_y - 0.03, ceil_y, 1.0, room - 0.6), 1.6)
	if office:
		# desks with monitors and a counter
		var xx := x0 + 0.8
		while xx < x1 - 1.4:
			boxc(Color(0.75, 0.75, 0.72), BB(xx, xx + 1.2, 0.0, 0.72, 1.6, 2.4), 0.5)
			boxc(Color(0.12, 0.12, 0.14), BB(xx + 0.4, xx + 0.85, 0.72, 1.05, 2.1, 2.15), 0.4)
			xx += 1.7
		boxc(Color(0.6, 0.55, 0.48), BB(x0 + 0.4, x1 - 0.4, 0.0, 1.0, 0.8, 1.1), 0.5)
		return
	var palette: Array = {
		"bikes": [Color(0.2, 0.35, 0.6), Color(0.7, 0.2, 0.2), Color(0.85, 0.85, 0.82), Color(0.25, 0.25, 0.25)],
		"toys": [Color(0.9, 0.3, 0.25), Color(0.25, 0.55, 0.85), Color(0.95, 0.8, 0.2), Color(0.4, 0.7, 0.35)],
		"books": [Color(0.55, 0.2, 0.15), Color(0.2, 0.3, 0.5), Color(0.85, 0.8, 0.65), Color(0.25, 0.4, 0.3)],
		"watch": [Color(0.75, 0.7, 0.55), Color(0.85, 0.85, 0.88), Color(0.3, 0.3, 0.32)],
		"drug": [Color(0.9, 0.9, 0.92), Color(0.3, 0.6, 0.85), Color(0.95, 0.6, 0.6), Color(0.5, 0.75, 0.45)],
	}.get(extra, [Color(0.85, 0.82, 0.75), Color(0.6, 0.55, 0.5), Color(0.4, 0.5, 0.55), Color(0.75, 0.4, 0.3)])
	for lvl in 4:
		var y := 0.35 + lvl * 0.45
		boxc(Color(0.55, 0.42, 0.3), BB(x0 + 0.3, x1 - 0.3, y, y + 0.03, room - 0.45, room), 0.7)
		var xx := x0 + 0.35
		while xx < x1 - 0.5:
			var bw := rng.randf_range(0.14, 0.4)
			var bh := rng.randf_range(0.15, 0.36)
			var c: Color = palette[rng.randi() % palette.size()]
			boxc(c, BB(xx, xx + bw, y + 0.03, y + 0.03 + bh, room - 0.4, room - 0.08), 0.7)
			xx += bw + 0.04
	var cx := x1 - 1.3 if idx % 2 else x0 + 0.4
	boxc(Color(0.45, 0.33, 0.24), BB(cx, cx + 0.9, 0.0, 0.95, 1.6, 2.4), 0.6)

func _lanterns(x0: float, x1: float, gf: float, shop_name: String) -> void:
	# red paper lanterns (akachōchin) either side of the door + a standing nobori flag
	var lm := Mats.emissive(Color(0.95, 0.25, 0.12), 1.6)
	var xc := (x0 + x1) * 0.5
	for side: float in [-1.0, 1.0]:
		var p := P(xc + side * 1.5, gf - 0.95, -0.35)
		B.add_cylinder("metal_dark", p + Vector3(0, 0.42, 0), p + Vector3(0, 0.6, 0), 0.008, 0.008, 4, false)
		B.add_cylinder_mat("lantern", lm, p - Vector3(0, 0.4, 0), p + Vector3(0, 0.4, 0), 0.24, 0.24, 14, true)
		B.add_cylinder("metal_dark", p + Vector3(0, 0.4, 0), p + Vector3(0, 0.44, 0), 0.18, 0.18, 10, true)
		B.add_cylinder("metal_dark", p - Vector3(0, 0.44, 0), p - Vector3(0, 0.4, 0), 0.18, 0.18, 10, true)
		var t := shop_name.split(" ")
		label(t[t.size() - 1].substr(0, 2), p + out * 0.245, out, 0.0042, Color(0.1, 0.05, 0.03))
	var np := P(x0 + 0.5, 0.0, -0.6)
	B.add_cylinder("plastic_white", np, np + Vector3(0, 2.6, 0), 0.02, 0.02, 6, true)
	boxc(Color(0.85, 0.2, 0.15), [np + alv * 0.03 + Vector3(0, 0.9, 0) - out * 0.01, np + alv * 0.48 + Vector3(0, 2.5, 0) + out * 0.01], 0.7)
	label("生\nビ\nー\nル", np + alv * 0.255 + Vector3(0, 1.7, 0) + out * 0.012, out, 0.004, Color(1, 1, 0.95))

func _extras(x0: float, x1: float, gf: float, extra: String, H: float) -> void:
	var xc := (x0 + x1) * 0.5
	match extra:
		"sento":
			# tall brick chimney behind, ゆ curtain
			var cp := P(x1 - 1.6, 0.0, D - 1.6)
			B.add_cylinder("brick_brown", cp, cp + Vector3(0, H + 9.0, 0), 0.75, 0.5, 14, true)
			B.add_cylinder("metal_dark", cp + Vector3(0, H + 8.6, 0), cp + Vector3(0, H + 9.05, 0), 0.54, 0.54, 14, false)
			label("松\nの\n湯", cp + Vector3(0, H + 5.0, 0) + out * 0.62, out, 0.012, Color(0.95, 0.92, 0.85))
		"bikes":
			for k in 4:
				Kit.bicycle(B, P(x0 + 1.0 + k * 0.75, 0.0, -0.6), PI * 0.5 + 0.1 * k + (PI * 0.5 if zrow else 0.0), ["steel_painted_green", "metal_dark", "aluminium"][k % 3])
		"post":
			Kit.mailbox(B, P(x1 - 0.8, 0.0, -0.7), out, body)
		"info":
			# town map board out front
			var mp := P(x0 + 0.9, 0.0, -0.7)
			for s: float in [-0.55, 0.55]:
				B.add_cylinder("metal_dark", mp + alv * s, mp + alv * s + Vector3(0, 2.0, 0), 0.03, 0.03, 6, true)
			boxc(Color(0.25, 0.4, 0.3), [mp - alv * 0.65 + Vector3(0, 0.9, 0) - out * 0.03, mp + alv * 0.65 + Vector3(0, 2.0, 0) + out * 0.03], 0.5)
			boxc(Color(0.9, 0.88, 0.8), [mp - alv * 0.58 + Vector3(0, 0.97, 0) + out * 0.032, mp + alv * 0.58 + Vector3(0, 1.85, 0) + out * 0.036], 0.7)
			label("朝霧町 観光案内図", mp + Vector3(0, 1.93, 0) + out * 0.035, out, 0.0018, Color(1, 1, 1))
			Kit.add_box_collider(body, mp + Vector3(0, 1.0, 0), SZ(1.3, 2.0, 0.2))
		"vending":
			Kit.vending_machine(parent, P(x1 - 0.7, 0.0, -0.45), out, true)
			Kit.add_box_collider(body, P(x1 - 0.7, 0.95, -0.45), SZ(1.0, 1.9, 0.75))
		"plants":
			for k in 3:
				Kit.planter(B, P(x0 + 0.6 + k * 0.7, 0.0, -0.35), 0.5, 0.4)

func _house(x0: float, x1: float, e: Dictionary, idx: int) -> void:
	# detached house set back behind a block wall with a gate, small garden, gable roof
	var set := 2.6
	var w := x1 - x0
	var xc := (x0 + x1) * 0.5
	var fac: String = ["plaster_cream", "wood_weathered", "plaster_white", "mortar_grey"][idx % 4]
	var H := 5.9
	box(fac, BB(x0 + 0.5, x1 - 0.5, 0.0, H, set, D - 0.5), true)
	var r := BB(x0 + 0.5, x1 - 0.5, 0, 0, set, D - 0.5)
	Kit.gable_roof(B, r[0].x, r[0].z, r[1].x, r[1].z, WY + H, 28.0, 0.5, ["tile_roof_grey", "tile_roof_blue", "sheet_metal_roof"][idx % 3], RIDGE(), fac)
	for f in 2:
		for k in maxi(1, int(w / 3.2)):
			var wx := x0 + 0.5 + (w - 1.0) * (k + 0.5) / maxi(1, int(w / 3.2))
			if f == 0 and k == 0: continue
			Kit.sash_window(B, P(wx, 0.9 + f * 2.8, set - 0.005), 1.4, 1.1, out, ["house", "curtain"][(k + f) % 2], true)
	# entrance door + porch
	box("wood_dark", BB(x0 + 0.9, x0 + 1.9, 0.0, 2.1, set - 0.06, set))
	box("concrete", BB(x0 + 0.7, x0 + 2.1, 0.0, 0.15, set - 0.9, set))
	B.add_box("sheet_metal_roof", P(x0 + 1.4, 2.4, set - 0.45), SZ(1.6, 0.05, 1.0), TILT(0.15))
	# block wall + gate gap, garden
	var gate0 := x0 + 0.7; var gate1 := x0 + 2.1
	for seg: Array in [[x0, gate0], [gate1, x1]]:
		box("concrete_old", BB(seg[0], seg[1], 0.0, 1.2, 0.0, 0.15), true)
		box("concrete", BB(seg[0], seg[1], 1.2, 1.26, -0.02, 0.17))
	for seg: Array in [[x0, x0 + 0.15], [x1 - 0.15, x1]]:
		box("concrete_old", BB(seg[0], seg[1], 0.0, 1.2, 0.0, set), true)
	box("dirt", BB(gate1 + 0.1, x1 - 0.2, 0.0, 0.03, 0.2, set - 0.1))
	Kit.planter(B, P(x1 - 1.2, 0.0, 1.1), 0.8, 0.5)
	B.add_cylinder("leaf_green", P(x1 - 1.0, 0.0, 1.6), P(x1 - 1.0, 2.6, 1.6), 0.7, 0.25, 9, true)
	if idx % 2 == 0:
		Kit.bicycle(B, P(x0 + 2.6, 0.0, 1.3), PI * 0.5 if zrow else 0.0, "aluminium")
	Kit.ac_unit(B, P(x1 - 1.0, 0.0, set - 0.4), out)
	# nameplate on the gate post
	boxc(Color(0.9, 0.88, 0.8), BB(gate1 + 0.05, gate1 + 0.35, 0.9, 1.1, -0.01, 0.0), 0.6)
	label(e.get("name", ""), P(gate1 + 0.2, 1.0, -0.012), out, 0.0011, Color(0.1, 0.1, 0.1))

func _lot(x0: float, x1: float, e: Dictionary, idx: int) -> void:
	var xc := (x0 + x1) * 0.5
	if e.kind == "lot":
		boxc(Color(0.22, 0.22, 0.23), BB(x0, x1, 0.0, 0.006, 0.0, D), 0.9)
		var n := int((x1 - x0) / 2.5)
		for k in n + 1:
			var lx := x0 + 0.3 + k * 2.5
			if lx > x1 - 0.2: break
			boxc(Color(0.92, 0.92, 0.88), BB(lx - 0.05, lx + 0.05, 0.006, 0.01, D - 5.0, D - 0.3), 0.75)
		# back fence
		box("concrete_old", BB(x0, x1, 0.0, 1.2, D - 0.15, D), true)
		# a car or two
		if n >= 2:
			var cx := x0 + 0.3 + 2.5 * 0.5 + 2.5 * float(idx % n)
			Car.spawn(parent, body, ["kei", "sedan", "van"][idx % 3], [Color(0.85, 0.85, 0.82), Color(0.45, 0.1, 0.1), Color(0.2, 0.25, 0.35)][idx % 3], P(cx, 0.0, D - 2.8), PI if zrow else PI * 0.5)
		var sp := P(x0 + 0.4, 0.0, 0.3)
		B.add_cylinder("metal_dark", sp, sp + Vector3(0, 2.2, 0), 0.04, 0.04, 6, true)
		boxc(Color(0.97, 0.97, 0.95), [sp - alv * 0.5 + Vector3(0, 1.45, 0) - out * 0.02, sp + alv * 0.5 + Vector3(0, 2.2, 0) + out * 0.02], 0.5)
		label(e.get("name", "月極駐車場") + "\n空きあり\n朝霧不動産", sp + Vector3(0, 1.85, 0) + out * 0.025, out, 0.0017, Color(0.1, 0.2, 0.5))
	else:
		# vacant lot: grass, a rope on stakes, a 売地 sign
		box("grass", BB(x0, x1, -0.05, 0.02, 0.0, D))
		for k in int((x1 - x0) / 1.8) + 1:
			var sx := minf(x0 + 0.2 + k * 1.8, x1 - 0.2)
			box("wood_weathered", BB(sx - 0.03, sx + 0.03, 0.0, 0.7, 0.15, 0.21))
		box("laundry_white", BB(x0 + 0.2, x1 - 0.2, 0.62, 0.64, 0.17, 0.19))
		var sp := P(xc, 0.0, 0.5)
		for s: float in [-0.45, 0.45]:
			box("wood_weathered", BB(xc + s - 0.03, xc + s + 0.03, 0.0, 1.7, 0.47, 0.53))
		boxc(Color(0.97, 0.97, 0.95), BB(xc - 0.6, xc + 0.6, 1.0, 1.75, 0.44, 0.47), 0.5)
		label("売地\n" + e.get("name", "") + "\n朝霧不動産", sp + Vector3(0, 1.38, 0) + out * 0.065, out, 0.0024, Color(0.7, 0.12, 0.1))
		for k in 5:
			var gp := P(rng.randf_range(x0 + 0.5, x1 - 0.5), 0.0, rng.randf_range(1.5, D - 1.0))
			B.add_cylinder("leaf_green", gp, gp + Vector3(0, rng.randf_range(0.3, 0.8), 0), rng.randf_range(0.3, 0.6), 0.1, 7, true)
