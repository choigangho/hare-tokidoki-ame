class_name KoukaShita
extends Node3D
## あさぎり高架下 — the strip of small shops built into the viaduct bays east of the station (DESIGN_WALK §7.3 #2).
## One shop per 12 m bay, single storey, tucked between the rigid-frame columns. South row faces the station-front
## side lane, north row faces a gravel back lane toward the river flats. One bay stays open as a lit through-passage
## (通り抜け) — the short cut from 駅前 to the riverbank.

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const X0 := 28.0
const X1 := 158.0
const ZN := -56.0           # back lane north edge
const ZS := -24.0           # side lane south edge
const PASSAGE_BAY := 4      # bay index (from the first full bay) left open
const FACADES := ["mortar_grey", "plaster_cream", "concrete_old", "wood_weathered", "plaster_white", "brick_brown", "mortar_grey"]

var B: Kit.Batch
var body: StaticBody3D
var rows: Array = []
var lamps: Array[OmniLight3D] = []
var passage := Vector2.ZERO

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "KoukaShitaBody")
	_ground()
	_bays()
	B.commit(self, "KoukaShita")
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("koukashita built in %d ms, passage at x %.1f z %.1f" % [Time.get_ticks_msec() - t0, passage.x, passage.y])

func _e(w: float, name: String, kind: String, style := "modern", bg := Color(0.92, 0.9, 0.84), fg := Color(0.15, 0.12, 0.1), vert := "", extra := "", more := {}) -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": style, "bg": bg, "fg": fg, "vert": vert, "extra": extra, "floors": 1}
	d.merge(more, true)
	return d

func _hw(x: float) -> float:
	return RailLine.off(x) + 2.9

func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _ground() -> void:
	var pav := M.paving()
	_slab(pav, "paving", X0, 50.0, -44.0, ZS, WY)              # under the platform end, east of the plaza
	_slab(pav, "paving", 50.0, X1, -44.0, ZS, WY)
	var grav := Mats.solid_color(Color(0.5, 0.48, 0.44), 0.95)
	_slab(grav, "gravel", X0, X1, ZN, -44.0, WY - 0.04)
	# drain channel along the back lane, kerb along the side lane
	B.add_box_mat("drain", M.concrete_dark(), Vector3((X0 + X1) * 0.5, WY - 0.03, ZN + 0.4), Vector3(X1 - X0, 0.02, 0.45))
	B.add_box_mat("kerb", M.concrete(), Vector3((X0 + X1) * 0.5, WY + 0.05, ZS + 0.1), Vector3(X1 - X0, 0.12, 0.2))

func _bays() -> void:
	var x0 := RailLine.span_x0()
	var L := RailLine.span_len()
	var k0 := int(ceil((X0 - x0) / L))
	var south := [
		_e(10.0, "立ち飲み 汽笛", "izakaya", "machiya", Color("2a2018"), Color("f0e2c4"), "酒", "red"),
		_e(10.0, "古書 こだま", "glass", "modern", Color("e6dcc6"), Color("3a2c1e"), "古本", "plants"),
		_e(10.0, "中華そば 鉄路", "noren", "machiya", Color("f2e8d4"), Color("8a2018"), "ラーメン", ""),
		_e(10.0, "さくら輪業", "open", "modern", Color("f4f0e6"), Color("2a4a7a"), "", "bikes"),
		{},   # passage
		_e(10.0, "喫茶 ガード", "glass", "modern", Color("4a3424"), Color("f4e6c8"), "珈琲", "plants"),
		_e(10.0, "模型 ミナト", "glass", "modern", Color("e8ecf0"), Color("1a3a6a"), "", ""),
		_e(10.0, "", "shutter", "modern", Color("b8b4aa"), Color("5a5650"), "", "lease"),
		_e(10.0, "クリーニング 白波", "glass", "modern", Color("eef4f8"), Color("2a5a8a"), "", ""),
		_e(10.0, "", "shutter", "modern", Color("a8a49a"), Color("4a4640"), "", ""),
	]
	var north := [
		_e(10.0, "朝霧線 保線詰所", "office", "modern", Color("eeeee6"), Color("2a3a5a")),
		_e(10.0, "", "shutter", "modern", Color("9a968c"), Color("3a3630"), "", ""),
		_e(10.0, "スナック 灯", "izakaya", "modern", Color("3a1e2a"), Color("f6dce8"), "", "red"),
		_e(10.0, "合鍵・ゴム印", "glass", "modern", Color("f2eed8"), Color("4a3a18"), "", ""),
		{},
		_e(10.0, "駐輪場", "lot"),
		_e(10.0, "", "shutter", "modern", Color("a09c92"), Color("4a4640"), "", ""),
		_e(10.0, "倉庫", "shutter", "modern", Color("8e8a80"), Color("3a3630"), "", ""),
		_e(10.0, "", "lot"),
		_e(10.0, "", "shutter", "modern", Color("aaa69c"), Color("4a4640"), "", ""),
	]
	var i := 0
	var k := k0
	while true:
		var xa := x0 + k * L
		var xb := xa + L
		if xb > X1 or i >= south.size(): break
		var hw := minf(_hw(xa), _hw(xb))
		var cz := RailLine.cz((xa + xb) * 0.5)
		var depth := hw - 1.5
		var bx0 := xa + 0.6
		var bx1 := xb - 0.6
		if i == PASSAGE_BAY:
			passage = Vector2((xa + xb) * 0.5, cz)
			_passage(xa, xb, cz, hw)
		else:
			var es: Dictionary = south[i]
			es["w"] = bx1 - bx0
			if not es.has("facade"): es["facade"] = FACADES[i % FACADES.size()]
			var rs := ShopRow.new(B, body, self, cz + hw - 0.5, 1.0, depth, 300 + i)
			rs.build(bx0, bx1, [es])
			rows.append(rs)
			var en: Dictionary = north[i]
			en["w"] = bx1 - bx0
			if not en.has("facade"): en["facade"] = FACADES[(i + 3) % FACADES.size()]
			var rn := ShopRow.new(B, body, self, cz - hw + 0.5, -1.0, depth, 400 + i)
			rn.build(bx0, bx1, [en])
			rows.append(rn)
			# party wall up to the slab between the two backs, so the bay reads as one infill block
			B.add_box("concrete_old", Vector3((bx0 + bx1) * 0.5, (WY + 6.0) * 0.5, cz), Vector3(bx1 - bx0, 6.0 - WY, 0.3))
			Kit.add_box_collider(body, Vector3((bx0 + bx1) * 0.5, (WY + 6.0) * 0.5, cz), Vector3(bx1 - bx0, 6.0 - WY, 0.3))
		# fluorescent tube on the cross beam over each bent, both faces; every other one really lights the lane
		for sg: float in [-1.0, 1.0]:
			var lp := Vector3(xa, 6.0, cz + sg * (hw - 0.3))
			B.add_box_mat("tube", Mats.emissive(Color(0.9, 0.96, 1.0), 2.2), lp, Vector3(1.2, 0.05, 0.08))
			if k % 2 == 0:
				_lamp(lp + Vector3(0, -0.3, sg * 1.5), 11.0, Color(0.88, 0.95, 1.0), 0.9)
		i += 1
		k += 1

## open bay: concrete floor, white-tiled walls, tube lights, a notice board and a bench
func _passage(xa: float, xb: float, cz: float, hw: float) -> void:
	var px0 := xa + 1.2; var px1 := xb - 1.2
	for wx: float in [px0, px1]:
		B.add_box_mat("tile_wall", Mats.solid_color(Color(0.86, 0.86, 0.82), 0.4), Vector3(wx, (WY + 3.2) * 0.5, cz), Vector3(0.25, 3.2 - WY, (hw - 0.8) * 2.0))
		Kit.add_box_collider(body, Vector3(wx, 2.0, cz), Vector3(0.25, 3.0, (hw - 0.8) * 2.0))
		B.add_box("concrete_old", Vector3(wx, (3.2 + 6.0) * 0.5, cz), Vector3(0.35, 2.8, (hw - 0.8) * 2.0))
	B.add_box("concrete_old", Vector3((px0 + px1) * 0.5, 3.25, cz), Vector3(px1 - px0, 0.15, (hw - 0.8) * 2.0))   # dropped ceiling
	_lamp(Vector3((px0 + px1) * 0.5, 2.9, cz), 9.0, Color(0.9, 0.96, 1.0), 1.4)
	for z in range(-2, 3):
		B.add_box_mat("tube", Mats.emissive(Color(0.92, 0.97, 1.0), 2.6), Vector3((px0 + px1) * 0.5, 3.15, cz + z * 2.4), Vector3(1.4, 0.05, 0.1))
	# notice board on the west wall, bench on the east
	var nb := Vector3(px0 + 0.16, 1.5, cz - 1.5)
	B.add_box("wood_dark", nb, Vector3(0.05, 1.0, 1.6))
	B.add_box_mat("notice", Mats.solid_color(Color(0.78, 0.66, 0.46), 0.9), nb + Vector3(0.03, 0, 0), Vector3(0.02, 0.9, 1.5))
	for k in 4:
		B.add_box("plastic_white", nb + Vector3(0.05, 0.15 - (k % 2) * 0.35, -0.5 + k * 0.33), Vector3(0.01, 0.28, 0.22))
	B.add_box("wood_light", Vector3(px1 - 0.45, 0.45 + WY, cz + 1.0), Vector3(0.45, 0.06, 1.8))
	for dz: float in [-0.75, 0.75]:
		B.add_box("metal_dark", Vector3(px1 - 0.45, 0.22 + WY, cz + 1.0 + dz), Vector3(0.4, 0.44, 0.05))
	Kit.add_box_collider(body, Vector3(px1 - 0.45, 0.25 + WY, cz + 1.0), Vector3(0.5, 0.5, 1.9))
	# name board over both mouths
	for sg: float in [-1.0, 1.0]:
		var sp := Vector3((xa + xb) * 0.5, 4.0, cz + sg * (hw - 0.6))
		B.add_box_mat("sign_bg", Mats.solid_color(Color(0.16, 0.24, 0.34), 0.6), sp, Vector3(5.0, 0.7, 0.1))
		var l := Label3D.new()
		l.text = "あさぎり高架下  通り抜け"
		l.font = Kit._sign_font(); l.font_size = 72; l.pixel_size = 0.0042
		l.modulate = Color(0.96, 0.95, 0.9); l.outline_size = 0
		l.position = sp + Vector3(0, 0, sg * 0.06)
		l.rotation.y = 0.0 if sg > 0 else PI
		add_child(l)

func _lamp(p: Vector3, r: float, c: Color, e: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = r
	l.light_color = c
	l.light_energy = e
	l.shadow_enabled = false
	add_child(l)
	lamps.append(l)

func _markers() -> void:
	var a := Anchor.new()
	a.anchor_name = "koukashita_passage"
	a.position = Vector3(passage.x, WY, passage.y)
	a.name = "A_koukashita_passage"
	add_child(a)
	var ints := [
		["koukashita_notice", "통로 게시판", Vector3(passage.x - 4.6, WY + 1.5, passage.y - 1.5), "both"],
		["koukashita_bench", "통로 벤치", Vector3(passage.x + 4.5, WY + 0.6, passage.y + 1.0), "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var night: bool = h < 6.5 or h > 17.0
	for r: ShopRow in rows:
		for g: Node3D in r.glows:
			g.visible = night
	for l: OmniLight3D in lamps:
		l.visible = night
