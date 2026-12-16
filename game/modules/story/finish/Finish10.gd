class_name Finish10
extends Node3D
## 마감 구역(tools/finish/make_finish.py 결과, modules/story/data/finish/): 모서리 깎은 돌·블록 메시 + 데칼 + 풀 포기.
## Town10.build() 가 걷는 메시 다음에 부름. 블록아웃 쪽 겹치는 삼각형은 make_finish 가 glb 에서 이미 지움.
##   - 메시: 재질 칸 이름 끝 "~v" = 정점 색 씀(Mats10). 충돌은 작은 장식(자갈·실금·구멍) 빼고 재질 칸마다 하나.
##   - 데칼(Forward+·Mobile 만 보임): moss_band 벽 밑 이끼·흙, stain 물빼기 물때, dirt_edge 연석 밖 흙때, moss_wall 이끼 얼룩(이끼 많은 골목).
##   - 담쟁이(ivy): 벽 위에서 늘어지는 알파 카드, 풀과 같은 MultiMesh(항목에 n·w·h).
##   - 풀 포기: 종류마다 MultiMesh 하나(엇갈린 카드 2장, 바람 없음 — 가벼움 우선). 그림자 안 드리움, 25 m 밖 안 그림.

const DIR := U.DATA + "finish/"
const TEX := "res://modules/story/finish/tex/"
const NO_COLLIDE := ["F_pebble", "F_crack", "F_hole", "X_pvc", "X_grass"]
const DECAL_FADE := 22.0
const WEED_RANGE := 25.0

var report := {}
var _decal_tex := {}
var dir := DIR                 # v11 은 U.DATA + "v11/mesh/finish/"(Town10._build_v11 이 바꿈)


func build(mats: Mats10) -> Dictionary:
	if not DirAccess.dir_exists_absolute(dir):
		return {"finish": "없음"}
	var zones := 0
	for f: String in DirAccess.get_files_at(dir):
		if not (f.begins_with("finish_") and f.ends_with(".json")): continue
		var zone := f.trim_prefix("finish_").trim_suffix(".json")
		var tab = U.json(dir + f)
		if not tab is Dictionary: continue
		var glb := dir + "SM_Finish_%s.glb" % zone
		if ResourceLoader.exists(glb):
			var root := (load(glb) as PackedScene).instantiate() as Node3D
			root.name = "Finish_" + zone
			add_child(root)
			mats.dress_tree(root)
			_collide(root, mats)
		_decals(tab.get("decals", []))
		_weeds(tab.get("weeds", []), zone)
		_signs(tab.get("signs", []))
		zones += 1
	report["zones"] = zones
	report["ladders"] = Ladder10.load_table(dir + "ladders.json")    # 지름길 사다리(Player10 이 오르내림)
	return report


func _collide(root: Node3D, mats: Mats10) -> void:
	## glb 는 12 m 칸마다 노드가 나뉨(시야 밖 버리기용) → 충돌은 재질 칸마다 하나로 모음(Jolt 모양 512개 한도)
	var body := StaticBody3D.new()
	body.name = root.name + "_Body"
	add_child(body)
	var by_slot := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 90.0                     # 마감 조각은 가까이서 보는 것 — 먼 데선 블록아웃 그림자 정도로 충분
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var xf := root.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(s)
			var slot := mats.slot_of(sm.resource_name if sm else "")
			if slot in NO_COLLIDE: continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var faces: PackedVector3Array = by_slot.get(slot, PackedVector3Array())
			if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
				for i in (idx as PackedInt32Array).size(): faces.append(xf * v[idx[i]])
			else:
				for i in v.size(): faces.append(xf * v[i])
			by_slot[slot] = faces
	for slot: String in by_slot:
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(by_slot[slot])
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.name = slot
		cs.set_meta("surface", slot)
		body.add_child(cs)


func _tex(k: String) -> Texture2D:
	if not _decal_tex.has(k):
		var p := TEX + k + ".png"
		_decal_tex[k] = load(p) if ResourceLoader.exists(p) else null
	return _decal_tex[k]


## 설계 m → Godot
static func g(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[2]), -float(v[1]))


func _decals(list: Array) -> void:
	var n := 0
	for d: Dictionary in list:
		var k: String = d["k"]
		var tx := _tex(k)
		if tx == null: continue
		var dc := Decal.new()
		dc.texture_albedo = tx
		var sz: Array = d["size"]
		var up := g(d["up"]).normalized()                 # 데칼은 −Y 쪽으로 투영 → Y = 면 법선(바깥)
		var along := g(d["along"]).normalized()
		var side := along.cross(up).normalized()
		along = up.cross(side).normalized()
		# Decal 크기: x = along, y = 투영 깊이, z = side(벽이면 높이)
		dc.size = Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
		dc.transform = Transform3D(Basis(along, up, side), g(d["at"]))
		if k == "moss_wall":
			dc.albedo_mix = 0.92
		elif k == "moss_band" or k == "stain":
			dc.albedo_mix = 0.85
		else:
			dc.albedo_mix = 0.7
		dc.normal_fade = 0.3 if k != "dirt_edge" else 0.0
		dc.upper_fade = 0.15
		dc.lower_fade = 0.25
		dc.distance_fade_enabled = true
		dc.distance_fade_begin = DECAL_FADE
		dc.distance_fade_length = 6.0
		dc.cull_mask = 1
		add_child(dc)
		n += 1
	report["decals"] = report.get("decals", 0) + n


func _tuft_mesh(k: String) -> Mesh:
	var tx := _tex("tuft_" + k)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_color = Color(0.92, 0.95, 0.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if k == "ivy":
		# 담쟁이(입체): 잎 판 3겹(벽에서 2·6·11 cm), 겹마다 그림을 옮겨 붙이고 세로 4칸으로 나눠 가운데·아래를 불룩하게
		# (벽에서 떨어져 늘어진 덩굴 느낌). 폭 1 × 높이 1, 위 끝이 원점, +Z 를 봄 — 놓을 때 벽 법선에 맞춰 늘림
		m.albedo_color = Color(1, 1, 1)
		m.roughness = 0.75
		for layer in 3:
			var zo := 0.02 + 0.045 * layer
			var ushift := 0.37 * layer
			var shrink := 1.0 - 0.18 * layer                      # 바깥 겹은 조금 짧고 좁게
			var rows := 4
			for r in rows:
				var y0 := -float(r) / rows * shrink
				var y1 := -float(r + 1) / rows * shrink
				var b0 := zo + 0.05 * sin(PI * float(r) / rows)
				var b1 := zo + 0.05 * sin(PI * float(r + 1) / rows)
				var xw := 0.5 * shrink
				var qv := [Vector3(-xw, y1, b1), Vector3(xw, y1, b1), Vector3(xw, y0, b0), Vector3(-xw, y0, b0)]
				var v0 := float(r) / rows * shrink
				var v1 := float(r + 1) / rows * shrink
				var uvv := [Vector2(ushift, v1), Vector2(ushift + shrink, v1), Vector2(ushift + shrink, v0), Vector2(ushift, v0)]
				st.set_normal(Vector3.BACK)
				for i: int in [0, 1, 2, 0, 2, 3]:
					st.set_uv(uvv[i]); st.add_vertex(qv[i])
		st.set_material(m)
		return st.commit()
	var hgt := 0.32 if k == "grass" else (0.38 if k == "fern" else 0.07)
	var wdt := 0.34 if k != "moss" else 0.3
	var cards := 2 if k != "moss" else 2
	for c in cards:
		var a := PI * c / cards
		var dx := Vector3(cos(a), 0, sin(a)) * wdt * 0.5
		var up := Vector3(0, hgt, 0)
		if k == "moss": up = Vector3(0, hgt, 0) + Vector3(sin(a), 0, -cos(a)) * 0.12
		var base := Vector3(0, -0.02, 0)
		var q := [base - dx, base + dx, base + dx + up, base - dx + up]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		st.set_normal(Vector3.UP)
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i]); st.add_vertex(q[i])
	st.set_material(m)
	return st.commit()


func _weeds(list: Array, zone: String) -> void:
	var by := {}
	for w: Dictionary in list:
		var k: String = w["k"]
		if not by.has(k): by[k] = []
		by[k].append(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone)
	for k: String in by:
		if _tex("tuft_" + k) == null: continue
		var arr: Array = by[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tuft_mesh(k)
		mm.instance_count = arr.size()
		for i in arr.size():
			var w: Dictionary = arr[i]
			var s := float(w["s"]) * rng.randf_range(0.8, 1.2)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
			if w.has("n"):                                   # 벽에 붙는 카드(담쟁이): Z = 벽 법선, 폭 w·높이 h
				var zn := g(w["n"]).normalized()
				var xn := Vector3.UP.cross(zn).normalized()
				var yn := Vector3.UP
				if w.has("u"): yn = g(w["u"]).normalized()          # 벽 기울기 따라 눕힘(아래로 갈수록 앞으로)
				b = Basis(xn * float(w.get("w", 1.0)), yn * float(w.get("h", 1.0)), zn)
			mm.set_instance_transform(i, Transform3D(b, g(w["at"])))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Weeds_%s_%s" % [zone, k]
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = WEED_RANGE if k != "ivy" else 60.0
		add_child(mi)
		report["weeds"] = report.get("weeds", 0) + arr.size()


## 간판·노면 글씨(finish11_more signs): Label3D. at = 설계 m(x, y, z), n = 글씨 앞 방향(설계), flat = 땅에 눕힘(up = 글씨 위쪽).
func _signs(list: Array) -> void:
	var fonts := {"mincho": "res://assets/fonts/ShipporiMincho-Regular-JIS.ttf", "": "res://assets/fonts/PretendardJP-Medium.otf"}
	var n := 0
	for e: Dictionary in list:
		var lb := Label3D.new()
		lb.text = String(e.get("text", ""))
		var fk := String(e.get("font", ""))
		var fp: String = fonts.get(fk, fonts[""])
		if ResourceLoader.exists(fp): lb.font = load(fp)
		lb.font_size = int(e.get("size", 120))
		lb.pixel_size = float(e.get("px", 0.002))
		lb.modulate = Color(String(e.get("col", "#202020")))
		lb.outline_size = int(e.get("outline", 0))
		lb.shaded = true
		lb.double_sided = false
		lb.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		lb.line_spacing = -float(lb.font_size) * 0.15
		var a: Array = e["at"]
		var nv: Array = e.get("n", [0, 1, 0])
		var pos := Vector3(float(a[0]), float(a[2]), -float(a[1]))
		var fwd := Vector3(float(nv[0]), float(nv[2]), -float(nv[1])).normalized()     # 글씨 앞(보는 사람 쪽)
		add_child(lb)
		if bool(e.get("flat", false)):
			var up: Array = e.get("up", [0, 1, 0])
			var u := Vector3(float(up[0]), 0.0, -float(up[1])).normalized()
			lb.global_transform = Transform3D(Basis(u.cross(Vector3.UP).normalized(), u, Vector3.UP), pos)     # 눕힘: 글씨 위 = u, 앞 = 하늘
		else:
			var right := Vector3.UP.cross(fwd).normalized()
			lb.global_transform = Transform3D(Basis(right, Vector3.UP, fwd), pos)
		n += 1
	report["signs"] = report.get("signs", 0) + n
