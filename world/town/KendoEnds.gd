class_name KendoEnds
extends Node3D
## 県道 41 beyond the town: the straight stretch (Kendo.gd, x -120..160) bends away at both ends.
## East: crosses 朝霧川 on 松里橋 (concrete girder bridge, two piers, 親柱 name posts) and swings north-east
## toward 松里. West: drifts south-west across the fields toward 山辺.
## Outside town the road follows the ground: 10 m carriageway, grey shoulders, white edge lines, guard rails.

const RY := TownPlan.ROAD_Y
const HALF := 5.0          # carriageway half width (matches Kendo kerbs 135..145)
const SH := 1.3            # shoulder width
const DECK_Y := 3.45       # bridge road top
const RAMP := 14.0         # 1:14 approach ramps
const STEP := 3.0

const EAST := [
	Vector2(158, 140), Vector2(185, 140), Vector2(232, 139), Vector2(262, 134), Vector2(300, 122),
	Vector2(350, 108), Vector2(400, 98), Vector2(445, 92),
]
const WEST := [
	Vector2(-118, 140), Vector2(-150, 141), Vector2(-190, 147), Vector2(-240, 158), Vector2(-300, 175),
	Vector2(-360, 192), Vector2(-440, 210),
]

var B: Kit.Batch
var body: StaticBody3D
var lots: Array = []
## roadside mix outside town: farmhouses and prefab houses, the odd shop, empty lots between
const MIX := {"noka": 3.0, "prefab": 3.0, "showa": 2.0, "mortar": 2.0, "vacant": 2.0, "shophouse": 1.0, "kura": 0.6, "nagaya": 0.6}

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "asphalt", "KendoEndsBody")
	_road(EAST, true)
	_road(WEST, false)
	B.commit(self, "KendoEnds")
	_markers()
	print("kendo ends built in %d ms, %d lots, %d types" % [Time.get_ticks_msec() - t0, lots.size(), Parcels.mix_count(lots)])

## resample a polyline every STEP metres (Catmull-Rom so the bends are smooth)
func _dense(ctrl: Array) -> Array:
	var out: Array = []
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]; var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]; var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(1, int(p1.distance_to(p2) / STEP))
		for k in n:
			out.append(Terrain._catmull(p0, p1, p2, p3, float(k) / n))
	out.append(ctrl[ctrl.size() - 1])
	return out

func _road(ctrl: Array, east: bool) -> void:
	var pts := _dense(ctrl)
	var n := pts.size()
	# arc length + bridge range (river centre within 20 m)
	var s: Array[float] = [0.0]
	for i in range(1, n): s.append(s[i - 1] + (pts[i] as Vector2).distance_to(pts[i - 1]))
	var sb0 := INF; var sb1 := -INF
	for i in n:
		if Terrain.river_d(pts[i].x, pts[i].y) < 21.0:
			sb0 = minf(sb0, s[i]); sb1 = maxf(sb1, s[i])
	# road top per sample: ground (highest point across the width) or the bridge profile
	var ys: Array[float] = []
	for i in n:
		var p: Vector2 = pts[i]
		var d: Vector2 = Streets.dir_at(pts, s[i])
		var r := Vector2(-d.y, d.x)
		var g := -INF
		for o: float in [-HALF - SH, 0.0, HALF + SH]:
			var q := p + r * o
			g = maxf(g, Terrain.hg(q.x, q.y))
		var y := g + 0.17
		if i == 0: y = RY
		if sb0 < INF:
			var out := maxf(sb0 - s[i], s[i] - sb1)
			var prof := DECK_Y - maxf(out, 0.0) / RAMP
			if prof > y: y = prof
		ys.append(y)
	# blend the first 12 m into the town road level
	for i in n:
		if s[i] < 12.0: ys[i] = lerpf(RY, ys[i], s[i] / 12.0)
	var L := Streets.offset(pts, -HALF); var R := Streets.offset(pts, HALF)
	var LS := Streets.offset(pts, -HALF - SH); var RS := Streets.offset(pts, HALF + SH)
	var asph := M.asphalt()
	var shoulder := Mats.solid_color(Color(0.47, 0.46, 0.43), 0.95)
	var white := Mats.solid_color(Color(0.9, 0.9, 0.86), 0.75)
	for i in n - 1:
		var y0: float = ys[i]; var y1: float = ys[i + 1]
		var on_bridge := s[i] >= sb0 - 1.0 and s[i + 1] <= sb1 + 1.0
		var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
		B.add_quad_mat("asphalt", asph, v.call(L[i], y0), v.call(L[i + 1], y1), v.call(R[i + 1], y1), v.call(R[i], y0), Vector3.UP)
		B.add_quad_mat("shoulder", shoulder, v.call(LS[i], y0 - 0.02), v.call(LS[i + 1], y1 - 0.02), v.call(L[i + 1], y1 - 0.02), v.call(L[i], y0 - 0.02), Vector3.UP)
		B.add_quad_mat("shoulder", shoulder, v.call(R[i], y0 - 0.02), v.call(R[i + 1], y1 - 0.02), v.call(RS[i + 1], y1 - 0.02), v.call(RS[i], y0 - 0.02), Vector3.UP)
		# skirts down into the ground (or the deck edge on the bridge)
		var drop := 1.1 if on_bridge else 1.6
		for e: Array in [[LS, -1.0], [RS, 1.0]]:
			var E: Array = e[0]
			B.add_quad_mat("shoulder", shoulder, v.call(E[i], y0 - 0.02), v.call(E[i + 1], y1 - 0.02), v.call(E[i + 1], y1 - drop), v.call(E[i], y0 - drop))
		# collision: one slab per segment
		var a3: Vector3 = v.call(pts[i], y0); var b3: Vector3 = v.call(pts[i + 1], y1)
		var fx := (b3 - a3).normalized()
		var fz := fx.cross(Vector3.UP).normalized()
		var bas := Basis(fx, fz.cross(fx), fz)
		Kit.add_box_collider(body, (a3 + b3) * 0.5 - bas.y * 0.3, Vector3(a3.distance_to(b3) + 0.6, 0.6, (HALF + SH) * 2.0), bas)
		# markings: edge lines + centre line (solid on the bridge, dashed elsewhere)
		var mid := (a3 + b3) * 0.5
		var len := a3.distance_to(b3)
		for o: float in [-HALF + 0.3, HALF - 0.3]:
			B.add_box_mat("white", white, mid + fz * o + bas.y * 0.006, Vector3(len, 0.01, 0.15), bas)
		if on_bridge or i % 3 == 0:
			B.add_box_mat("white", white, mid + bas.y * 0.006, Vector3(len if on_bridge else len * 1.6, 0.01, 0.15), bas)
		# guard rails off the bridge, parapets on it
		if on_bridge:
			for sg: float in [-1.0, 1.0]:
				var c := mid + fz * sg * (HALF + SH - 0.15)
				B.add_box("concrete", c + bas.y * 0.45, Vector3(len + 0.02, 0.9, 0.3), bas)
				B.add_box("concrete_old", c + bas.y * 0.95, Vector3(len + 0.02, 0.1, 0.36), bas)
				Kit.add_box_collider(body, c + bas.y * 0.5, Vector3(len, 1.0, 0.3), bas)
				# girder fascia under the deck edge
				B.add_box("concrete_old", c - bas.y * 0.75 + fz * sg * 0.05, Vector3(len + 0.02, 1.3, 0.26), bas)
		elif i % 2 == 0 and s[i] > 14.0:
			for sg: float in [-1.0, 1.0]:
				var j := mini(i + 2, n - 1)
				var pa: Vector3 = v.call(pts[i] + (R[i] - pts[i]).normalized() * sg * (HALF + SH - 0.35), y0)
				var pb: Vector3 = v.call(pts[j] + (R[j] - pts[j]).normalized() * sg * (HALF + SH - 0.35), ys[j])
				Kit.railing(B, pa, pb, 0.8, "pipe")
	if sb0 < INF:
		_bridge(pts, s, ys, sb0, sb1)
	_houses(pts, east, sb0, sb1)
	# a few lamps
	var k := 30.0
	while k < s[n - 1] - 10.0:
		var p := Streets.point_at(pts, k)
		var d := Streets.dir_at(pts, k)
		var r := Vector2(-d.y, d.x)
		var side := -1.0 if east else 1.0
		var q := p + r * side * (HALF + SH - 0.5)
		var i := 0
		while i < n - 1 and s[i + 1] < k: i += 1
		Kit.street_lamp(self, Vector3(q.x, ys[i], q.y), 6.0, Vector3(-r.x * side, 0, -r.y * side))
		k += 60.0

func _bridge(pts: Array, s: Array[float], ys: Array[float], sb0: float, sb1: float) -> void:
	var conc := M.concrete()
	var bed := Terrain.RIVER_Y - 1.4
	# piers at 1/3 and 2/3 of the span, round-nosed, under the deck
	for f: float in [1.0 / 3.0, 2.0 / 3.0]:
		var sp := lerpf(sb0, sb1, f)
		var p := Streets.point_at(pts, sp)
		var d := Streets.dir_at(pts, sp)
		var fx := Vector3(d.x, 0, d.y)
		var bas := Basis(fx, Vector3.UP, fx.cross(Vector3.UP))
		var top := DECK_Y - 1.55
		B.add_box_mat("pier", conc, Vector3(p.x, (bed + top) * 0.5, p.y), Vector3(1.4, top - bed, (HALF + SH) * 2.0 - 2.0), bas)
		for sg: float in [-1.0, 1.0]:
			var e := Vector3(p.x, 0, p.y) + bas.z * sg * (HALF + SH - 1.0)
			B.add_cylinder_mat("pier", conc, Vector3(e.x, bed, e.z), Vector3(e.x, top, e.z), 0.7, -1.0, 12, false)
		B.add_box_mat("pier", conc, Vector3(p.x, top + 0.3, p.y), Vector3(1.8, 0.6, (HALF + SH) * 2.0 + 0.4), bas)
	# deck slab underside
	var i0 := 0
	while s[i0] < sb0 - 1.0: i0 += 1
	var i1 := s.size() - 1
	while s[i1] > sb1 + 1.0: i1 -= 1
	for i in range(i0, i1):
		var a := Vector3(pts[i].x, ys[i], pts[i].y); var b := Vector3(pts[i + 1].x, ys[i + 1], pts[i + 1].y)
		var fx := (b - a).normalized()
		var fz := fx.cross(Vector3.UP).normalized()
		var bas := Basis(fx, fz.cross(fx), fz)
		B.add_box_mat("deck", conc, (a + b) * 0.5 - bas.y * 0.75, Vector3(a.distance_to(b) + 0.02, 1.2, (HALF + SH) * 2.0 - 0.6), bas)
	# 親柱: name posts at the four corners
	var names := [["松里橋", "まつさとばし"], ["朝霧川", "昭和四十八年三月竣功"]]
	var k := 0
	for sp: float in [sb0 - 1.5, sb1 + 1.5]:
		var p := Streets.point_at(pts, sp)
		var d := Streets.dir_at(pts, sp)
		var r := Vector2(-d.y, d.x)
		var j := 0
		while j < s.size() - 1 and s[j + 1] < sp: j += 1
		for sg: float in [-1.0, 1.0]:
			var q := p + r * sg * (HALF + SH + 0.3)
			var base := Vector3(q.x, ys[j], q.y)
			B.add_box("concrete_old", base + Vector3(0, 0.7, 0), Vector3(0.7, 1.4, 0.7))
			B.add_box("concrete", base + Vector3(0, 1.45, 0), Vector3(0.82, 0.12, 0.82))
			Kit.add_box_collider(body, base + Vector3(0, 0.7, 0), Vector3(0.7, 1.4, 0.7))
			var txt: String = names[k % 2][0 if sg < 0 else 1]
			var l := Label3D.new()
			l.text = txt
			l.font = Kit._sign_font()
			l.font_size = 64
			l.pixel_size = 0.0028 if txt.length() < 6 else 0.0018
			l.modulate = Color(0.16, 0.15, 0.13)
			l.outline_size = 0
			l.double_sided = false
			# face back along the road, toward people arriving at the bridge
			var out := -1.0 if sp < sb0 else 1.0
			l.position = base + Vector3(d.x * out * 0.36, 0.9, d.y * out * 0.36)
			l.rotation.y = atan2(d.x * out, d.y * out)
			add_child(l)
		k += 1

func _markers() -> void:
	var p := Streets.point_at(_dense(EAST), 50.0)
	var a := Anchor.new()
	a.anchor_name = "matsusato_bridge"
	a.position = Vector3(p.x, DECK_Y, p.y)
	a.name = "A_matsusato_bridge"
	add_child(a)
	var it := Interactable.new()
	it.id = "matsusato_bridge"
	it.label = "다리 이름판"
	it.position = Vector3(p.x, DECK_Y + 1.0, p.y + HALF + SH)
	it.era = "both"
	it.name = "I_matsusato_bridge"
	add_child(it)

## lots on both sides of the road, kept off the river, rail, scarp woods, town pads and 旧街道
func _houses(pts: Array, east: bool, sb0: float, sb1: float) -> void:
	var skip: Array = [[0.0, 22.0]]
	if sb0 < INF: skip.append([sb0 - 14.0, sb1 + 14.0])
	var allow := func(q: Vector2) -> bool:
		if absf(q.x) > 455.0: return false
		if Terrain.river_d(q.x, q.y) < 24.0: return false
		if absf(q.y - RailLine.cz(q.x)) < 22.0: return false
		if q.y > Terrain.scarp_z(q.x) - 4.0: return false
		if Forest.density(q.x, q.y) > 0.05: return false
		if TownPlan.dist_polyline(TownPlan.KYUKAIDO, q.x, q.y) < 30.0: return false
		for p: Array in TownPlan.PADS:
			if q.x > p[0] - 4.0 and q.x < p[1] + 4.0 and q.y > p[2] - 4.0 and q.y < p[3] + 4.0: return false
		return true
	var front := HALF + SH + 1.2
	var seed := 410 if east else 520
	for side: float in [1.0, -1.0]:
		lots.append_array(Parcels.line(B, body, self, pts, side, front, seed + int(side), MIX, skip, allow))
