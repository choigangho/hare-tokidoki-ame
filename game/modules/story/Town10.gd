class_name Town10
extends Node3D
## v10 마을: tools/godot10/sync.py 가 modules/story/data/ 에 넣은 glb·json 으로 시작할 때 조립.
## 배치는 전부 생성기(tools/plan10·tools/ue/make_*.py)에서 오고, 여기는 읽기만 함(손으로 고친 건 Overrides.tscn 에).
##   - 걷는 메시(땅·길·담·건물·집·신사·실내): 재질 칸마다 충돌 모양 하나(meta "surface" = 칸 이름 → 발소리)
##   - 배경(먼 땅·배경 집·배경 나무·랜드마크·플레이 나무 미리보기): 보이기만, 그림자 안 드리움
##   - Fab 흩뿌리기(scatter.json): 종류·변형마다 MultiMesh 하나
##   - 간판 글씨(signs_plan.json), 문(doors.json), 실내 불빛(interiors_out.json), 장면 소품(props_v10.json)

const MESH := U.DATA + "mesh/"
const WALK := ["SM_Terrain", "SM_Paths", "SM_Walls", "SM_Buildings", "SM_Houses", "SM_Shrine", "SM_Interiors"]
const BACK := ["SM_FarLand", "SM_BgShells", "SM_BgTrees", "SM_Landmarks", "SM_PlayTrees_preview"]
## 걸을 때 안 부딪혀도 되는 칸(얇은 얼룩·선·전선)
const NO_COLLIDE := ["W_stain", "W_weep", "R_line_white", "LM_wire", "BG_river"]

static var shared: Town10
## 어느 마을을 짓나: "v10"(기본) / "v11"(명령줄 --world=v11, tools/plan11 → assets/map/, 실제 동네 바탕 블록아웃)
static var world := "v10"
var mats: Mats10
var report := {}
var progress := 0.0        # 0~1, UI 로딩 막대(PR 32)가 읽음
var _steps_done := 0
var _steps_all := 1


func _init() -> void:
	shared = self


## 한 단계 끝: 진행 값을 올리고 한 프레임 넘김(로딩 막대가 움직이게)
func _tick() -> void:
	_steps_done += 1
	progress = clampf(float(_steps_done) / float(_steps_all), 0.0, 0.99)
	await get_tree().process_frame


func build() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--world=v11": world = "v11"
	if world == "v11":
		await _build_v11()
		return
	var t0 := Time.get_ticks_msec()
	mats = Mats10.new()
	var tris := 0
	progress = 0.0; _steps_done = 0
	_steps_all = (WALK + BACK).size() + 8
	for n: String in WALK + BACK:
		await _tick()
		if n == "SM_PlayTrees_preview" and Trees10.available(): continue     # 진짜 나무(Trees10)가 있으면 덩어리 미리보기는 안 씀
		var path := MESH + n + ".glb"
		if not ResourceLoader.exists(path):
			if n != "SM_Interiors": push_warning("[town10] %s 없음 — tools/godot10/sync.py 먼저" % path)
			continue
		var ps: PackedScene = load(path)
		var root := ps.instantiate() as Node3D
		root.name = n
		add_child(root)
		mats.dress_tree(root)
		var back := n in BACK
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if back:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in mi.mesh.get_surface_count():
				tris += maxi(mi.mesh.surface_get_array_index_len(s), 0) / 3
		if not back: _collide(root, n)
	report["tris"] = tris
	await _tick()
	var fin := Finish10.new()          # 마감 구역(tools/finish): 블록아웃을 지운 자리에 모서리 깎은 돌·데칼·풀
	fin.name = "Finish"
	add_child(fin)
	report["finish"] = fin.build(mats)
	var sec := Secret10.new()          # 숨은 지하 비밀 공간(tools/secret): 메시·충돌·縦坑 오르내림
	sec.name = "Secret"
	add_child(sec)
	report["secret"] = sec.build(mats)
	await get_tree().physics_frame      # 충돌 모양이 공간에 들어간 뒤 땅 찾기
	await get_tree().physics_frame
	_scatter(); await _tick()
	_trees(); await _tick()
	_signs(); await _tick()
	_doors(); await _tick()
	_interiors(); await _tick()
	_props(); await _tick()
	var rl := Rail10.new()            # 朝霧線 선로·건널목·기차(modules/story/rail, tools/rail/make_rail.py)
	rl.name = "Rail"
	add_child(rl)
	var ov := "res://modules/story/Overrides.tscn"
	if ResourceLoader.exists(ov): add_child((load(ov) as PackedScene).instantiate())
	progress = 1.0
	report["ms"] = Time.get_ticks_msec() - t0
	print("[town10] 조립 %d ms, 삼각형 %d, 재질 칸 %d(계획표에 없는 칸 %d), %s" % [report["ms"], tris, mats._cache.size(), mats._fallback, report])


## v11 마을(tools/plan11/make_world11.py → tools/godot10/sync.py --v11): 땅·길·옹벽·집·물길 블록아웃만.
## 옛 지도용 마감·비밀 공간·흩뿌리기·나무·간판·문·실내·소품·선로는 좌표가 달라 안 얹음.
func _build_v11() -> void:
	var t0 := Time.get_ticks_msec()
	mats = Mats10.new()
	var dir := U.DATA + "v11/mesh/"
	var names := ["SM_Terrain", "SM_Paths", "SM_Walls", "SM_Houses", "SM_Buildings", "SM_Story"]
	_steps_all = names.size() + 1
	var tris := 0
	for n: String in names:
		await _tick()
		var path := dir + n + ".glb"
		if not ResourceLoader.exists(path):
			push_warning("[town10] %s 없음 — tools/godot10/sync.py --v11 먼저" % path)
			continue
		var root := (load(path) as PackedScene).instantiate() as Node3D
		root.name = n
		add_child(root)
		mats.dress_tree(root)
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null: continue
			for s in mi.mesh.get_surface_count():
				tris += maxi(mi.mesh.surface_get_array_index_len(s), 0) / 3
		_collide(root, n)
	var fin := Finish10.new()          # 구역 마감(tools/plan11/finish11.py): 돌 옹벽·계단 코·손잡이·건널목·전봇대·데칼·풀
	fin.name = "Finish"
	fin.dir = dir + "finish/"
	add_child(fin)
	report["finish"] = fin.build(mats)
	report["props"] = _props_v11(dir + "finish/")
	if FileAccess.file_exists(U.DATA + "v11/trees/trees.json"):        # 조각 나무(finish11 이 고른 자리) — v10 나무 자리는 안 읽음
		var tr := Trees10.new()
		tr.name = "Trees"; tr.dir = U.DATA + "v11/trees/"; tr.extra_only = true
		add_child(tr)
		report["trees"] = tr.build()
	report["world"] = "v11"
	report["tris"] = tris
	progress = 1.0
	report["ms"] = Time.get_ticks_msec() - t0
	print("[town10] v11 조립 %d ms, 삼각형 %d, %s" % [report["ms"], tris, report])


## v11 구역 소품(finish11.py props_<조각>.json): assets/props_v10 glb 를 자리·방향대로. 큰 것(자판기·창고·쓰레기장)은 충돌.
func _props_v11(fdir: String) -> int:
	if not DirAccess.dir_exists_absolute(fdir): return 0
	var k := 0
	for f: String in DirAccess.get_files_at(fdir):
		if not (f.begins_with("props_") and f.ends_with(".json")): continue
		var pj = U.json(fdir + f)
		if not pj is Dictionary: continue
		for p: Dictionary in pj.get("props", []):
			var name := String(p["asset"])
			var file := "res://assets/props/SM_P_%s.glb" % name
			if not ResourceLoader.exists(file): continue
			var ps := load(file) as PackedScene
			if ps == null: continue
			var n := ps.instantiate() as Node3D
			var a: Array = p["at"]
			n.name = "P_%s_%d" % [name, k]
			n.position = Vector3(float(a[0]), float(a[2]), -float(a[1]))      # 설계 m → Godot
			n.rotation.y = float(p.get("yaw", 0.0))
			add_child(n)
			if name in ["vending_machine", "storage_shed", "gomi_station", "curve_mirror", "postbox_round"]: _collide(n, "P_%d" % k)
			k += 1
	return k


## 재질 칸마다 충돌 모양(ConcavePolygonShape3D) 하나. 몸체는 glb 하나에 하나.
func _collide(root: Node3D, n: String) -> void:
	var body := StaticBody3D.new()
	body.name = n + "_Body"
	add_child(body)
	var shapes := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var xf := root.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform
		for s in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(s)
			var slot := sm.resource_name if sm else ""
			if slot in NO_COLLIDE or slot.begins_with("T_trunk"): continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var faces := PackedVector3Array()
			if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
				faces.resize(idx.size())
				for i in idx.size(): faces[i] = xf * v[idx[i]]
			else:
				faces.resize(v.size())
				for i in v.size(): faces[i] = xf * v[i]
			if faces.size() < 3: continue
			var sh := ConcavePolygonShape3D.new()
			sh.backface_collision = true
			sh.set_faces(faces)
			var cs := CollisionShape3D.new()
			cs.shape = sh
			cs.name = slot if slot != "" else "s%d" % s
			cs.set_meta("surface", mats.slot_of(slot))
			body.add_child(cs)
			shapes += 1
	report[n] = shapes


# ------------------------------------------------------------------ Fab 흩뿌리기
func _scatter() -> void:
	var sj = U.json(U.DATA + "scatter.json")
	var kj = U.json(U.DATA + "fab_kits.json")
	var fab = U.json(U.DATA + "fab_index.json")
	if not (sj is Dictionary and kj is Dictionary and fab is Dictionary):
		report["scatter"] = "없음"
		return
	var kits: Dictionary = kj["kits"]
	var variants := {}         # 종류 → [[mesh, xf], ...]
	for kit: String in kits:
		var spec: Dictionary = kits[kit]
		variants[kit] = _kit_meshes(String(spec.get("folder", "")), fab, int(spec.get("max_tri", 60000)))
	for kit: String in kits:                       # 아직 안 받은 종류 → fallback
		var fb = kits[kit].get("fallback")
		if (variants[kit] as Array).is_empty() and fb is String and variants.has(fb): variants[kit] = variants[fb]
	var buckets := {}          # "kit/변형" → [Transform3D...]
	var skipped := 0
	var space := get_world_3d().direct_space_state
	for row: Array in sj["items"]:
		var kit := String(row[0])
		var vs: Array = variants.get(kit, [])
		if vs.is_empty(): skipped += 1; continue
		var x := float(row[1]); var y := float(row[2]); var zh := float(row[3])
		var at := Vector3(x, zh, -y)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at - Vector3(0, 1.0, 0))
		var h := space.intersect_ray(q)
		if not h.is_empty(): at = h["position"]
		var spec: Dictionary = kits[kit]
		at.y -= float(spec.get("sink", 1)) / 100.0
		var vi := int(row[6]) % vs.size()
		var sc := float(row[5])
		var xf := Transform3D(Basis(Vector3.UP, -deg_to_rad(float(row[4]))).scaled(Vector3(sc, sc, sc)), at)
		var key := "%s/%d" % [kit, vi]
		if not buckets.has(key): buckets[key] = []
		buckets[key].append(xf)
	var n := 0
	for key: String in buckets:
		var kit := key.get_slice("/", 0)
		var spec: Dictionary = kits[kit]
		var v: Array = variants[kit][int(key.get_slice("/", 1))]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = v[0]
		var list: Array = buckets[key]
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i] * v[1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Scatter_" + key.replace("/", "_")
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec.get("shadow", spec.get("type") != "plant") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cull := float(spec.get("cull", 0))
		if cull > 0: mmi.visibility_range_end = cull / 100.0
		add_child(mmi)
		n += list.size()
	report["scatter"] = "%d개(종류 %d, 건너뜀 %d)" % [n, buckets.size(), skipped]


func _kit_meshes(folder: String, fab: Dictionary, max_tri: int) -> Array:
	var out := []
	if folder == "" or not fab.has(folder): return out
	for path: String in fab[folder].get("scenes", []):
		if not ResourceLoader.exists(path): continue
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null: continue
			var tri := 0
			for s in mi.mesh.get_surface_count(): tri += mi.mesh.surface_get_array_index_len(s) / 3
			if tri > max_tri: continue
			var xf := Transform3D.IDENTITY
			var p: Node = mi
			while p != inst and p is Node3D:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			out.append([mi.mesh, xf])
		inst.free()
	return out


# ------------------------------------------------------------------ 나무 줄기 충돌(모양은 SM_PlayTrees_preview)
func _trees() -> void:
	if Trees10.available():           # tools/trees 나무: 종·변형 MultiMesh + 밑동 충돌(굵기 맞춤)
		var tr := Trees10.new()
		tr.name = "Trees"
		add_child(tr)
		report["trees"] = tr.build()
		return
	var body := StaticBody3D.new()
	body.name = "Trunks"
	add_child(body)
	var k := 0
	var add := func(at: Vector3, r: float, h: float) -> void:
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = r; c.height = h
		cs.shape = c
		cs.position = at + Vector3(0, h * 0.5, 0)
		cs.set_meta("surface", "wood")
		body.add_child(cs)
	var f = U.json(U.DATA + "features.json")
	if f is Array:
		for e: Dictionary in f:
			if String(e.get("type", "")) in ["big_tree", "kaki"]:
				add.call(U.p(e["at_cm"]), float(e.get("r_cm", 40)) / 100.0, 3.0); k += 1
	var sc = U.json(U.DATA + "scenery.json")
	if sc is Dictionary:
		for t: Dictionary in sc.get("trees", []):
			if String(t.get("zone", "")) != "play": continue
			var h := float(t.get("h_cm", 600)) / 100.0
			add.call(U.p(t["at_cm"]), clampf(0.12 + h * 0.018, 0.12, 0.6), 3.0); k += 1
	report["trunks"] = k


# ------------------------------------------------------------------ 간판 글씨(make_signs.py)
func _signs() -> void:
	var plan = U.json(U.DATA + "signs/signs_plan.json")
	if not plan is Array: return
	for s: Dictionary in plan:
		var tex := U.DATA + "signs/%s.png" % s["tex"]
		if not ResourceLoader.exists(tex): continue
		var c: Array = s["c"]; var nn: Array = s["n"]
		var nrm := Vector3(float(nn[0]), 0, -float(nn[1]))
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(s["w"]) * 0.98, float(s["h"]) * 0.9)
		mi.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(tex)
		m.roughness = 0.7
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = Vector3(float(c[0]), float(c[2]), -float(c[1])) + nrm * 0.015
		mi.look_at(mi.global_position - nrm, Vector3.UP)


# ------------------------------------------------------------------ 문(언리얼 live/doors.py 와 같은 자리, sync 가 doors.json 으로)
func _doors() -> void:
	var dj = U.json(U.DATA + "doors.json")
	if not dj is Array: return
	for d: Dictionary in dj:
		var door := Door10.new()
		door.tag = String(d["tag"])
		door.width = float(d["w"]); door.height = float(d["h"])
		door.open_deg = float(d["open"]); door.sticky = bool(d["sticky"])
		var c: Array = d["color"]
		door.color = Color(c[0], c[1], c[2])
		door.name = "Door_" + door.tag
		add_child(door)
		var at := Vector3(d["at"][0], d["at"][1], d["at"][2])
		door.global_position = U.ground(get_world_3d(), at, 2.5, 4.0)
		door.rotation.y = float(d["yaw"])


# ------------------------------------------------------------------ 실내 불빛(interiors_out.json, PR 15)
func _interiors() -> void:
	var ij = U.json(U.DATA + "interiors_out.json")
	if not ij is Dictionary: return
	var k := 0
	for r: Dictionary in ij.get("rooms", []):
		var l = r.get("light")
		if not (l is Array and l.size() >= 4): continue
		var rc: Array = r["rect"]
		var z := float(r.get("z", 0))
		var ol := OmniLight3D.new()
		ol.light_color = Color(float(l[0]), float(l[1]), float(l[2]))
		ol.light_energy = clampf(float(l[3]) / 800.0, 0.2, 2.0)
		ol.omni_range = clampf(maxf(absf(rc[2] - rc[0]), absf(rc[3] - rc[1])) * 0.8, 3.0, 9.0)
		ol.shadow_enabled = false
		ol.distance_fade_enabled = true
		ol.distance_fade_begin = 30.0
		ol.distance_fade_length = 8.0
		ol.position = Vector3((rc[0] + rc[2]) * 0.5, z + 2.3, -(rc[1] + rc[3]) * 0.5)
		ol.add_to_group("set_light")
		add_child(ol)
		k += 1
	report["interior_lights"] = k


# ------------------------------------------------------------------ 장면 소품(props_v10.json, PR 6). 그룹 prop:<이름>·scene:<장면>
func _props() -> void:
	var pj = U.json(U.DATA + "props_v10.json")
	if not pj is Dictionary: return
	var props: Dictionary = pj.get("props", {})
	var k := 0
	var all_scenes := {}                        # 이름 → 배치된 장면들(소품 보이는 구간 계산용)
	for p: Dictionary in pj.get("place", []):
		var l: Array = all_scenes.get(String(p["prop"]), [])
		if not l.has(String(p.get("scene", ""))): l.append(String(p.get("scene", "")))
		all_scenes[String(p["prop"])] = l
	for p: Dictionary in pj.get("place", []):
		var name := String(p["prop"])
		var file := "res://" + String(props.get(name, {}).get("file", ""))
		if not ResourceLoader.exists(file): continue
		var n := (load(file) as PackedScene).instantiate() as Node3D
		n.name = "P_%s_%d" % [name, k]
		n.position = U.p(p["ue_cm"])
		n.rotation.y = -deg_to_rad(float(p.get("yaw_ue", 0)))
		n.add_to_group("prop:" + name)
		n.add_to_group("scene:" + String(p.get("scene", "")))
		n.add_to_group("scene_prop")               # 장면 소품 켜고 끄기(Director10._sync_props)
		n.set_meta("prop_name", name)
		n.set_meta("prop_def", props.get(name, {}))
		n.set_meta("place_scenes", all_scenes[name])
		add_child(n)
		k += 1
	report["props"] = k
	report["room_props"] = _room_props(pj, props)


# 방 세트(props_v10.json rooms: 지학실·준비실 암실·방공호 창고) — 2026-12-11 검수: 배치표 place 만 놓고 rooms 는 안 놓아서 지학실이 비어 있었음.
# 방 좌표(m): 원점 = 방 바닥 가운데, +y = 창(방공호는 안쪽 끝) 벽, yaw = 앞면 방향(0 = −y). 옛 언리얼 props_import.py 와 같은 셈:
# 방 안 언리얼 cm (x·100, −y·100) 을 방 yaw ψ 만큼 돌려 원점에 더함, 소품 yaw_ue = ψ − yaw.
# 원점(설계 m)·ψ = interiors_out.json 방 사각형에 맞춤(지학실은 창 벽 y 62.8 에 맞춰 9.6 m 깊이 방 안 7.5 m 세트를 창 쪽으로).
const ROOM_AT := {
	"jigaku": [208.55, 59.05, 15.8, 0.0],
	"junbi": [201.55, 56.4, 15.8, -90.0],
}


func _room_props(pj: Dictionary, props: Dictionary) -> int:
	var rooms: Dictionary = pj.get("rooms", {})
	var k := 0
	for rk: String in rooms:
		if not ROOM_AT.has(rk): continue
		var at: Array = ROOM_AT[rk]
		var psi := float(at[3])
		var c := cos(deg_to_rad(psi))
		var s := sin(deg_to_rad(psi))
		var x0 := float(at[0]) * 100.0
		var y0 := -float(at[1]) * 100.0
		var z0 := float(at[2]) * 100.0
		var r: Dictionary = rooms[rk]
		for it: Dictionary in r.get("items", []):
			var name := String(it["prop"])
			var file := "res://" + String(props.get(name, {}).get("file", ""))
			if not ResourceLoader.exists(file): continue
			var lx := float(it["x"]) * 100.0
			var ly := -float(it["y"]) * 100.0
			var ue := [x0 + lx * c - ly * s, y0 + lx * s + ly * c, z0 + float(it["z"]) * 100.0]
			var n := (load(file) as PackedScene).instantiate() as Node3D
			n.name = "R_%s_%s_%d" % [rk, name, k]
			n.position = U.p(ue)
			n.rotation.y = -deg_to_rad(psi - float(it.get("yaw", 0.0)))
			n.add_to_group("prop:" + name)
			n.add_to_group("room:" + rk)
			add_child(n)
			k += 1
	return k
