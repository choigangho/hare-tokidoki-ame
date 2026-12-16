class_name Secret10
extends Node3D
## 숨은 지하 비밀 공간(tools/secret/make_secret.py → modules/story/data/secret/SM_Secret.glb·secret.json). Town10 이 마감 다음에 붙임.
##   - 걷는 메시 + 충돌(물 낯 Q_water 는 충돌 없음 — 물에 들어가면 바닥까지 걸어 내려감)
##   - 縦坑·바닥 구멍 오르내림(j·k·c·④)은 Ladder10 표에 보탬(발 디딤 홈 — 사다리 모델은 없음)
##   - 땅 밑이라 땅 위에서는 안 보임 → 카메라가 범위(bounds) 밖이면 메시를 숨겨 그리기 아낌. 충돌은 늘 켬.
##   - 땅 밑(범위 안 + 머리 위 30 m 안에 막힘)에 들면 하늘 주변광을 끄고 손전등(SpotLight3D)을 켬. 나오면 되돌림.
##   - 물에 잠긴 방(물 +14.3, 깊이 1.3 m): 헤엄 없이 바닥을 걸음 — 걸음 0.9 m/s 로 느려지고 물 밟는 소리(Sound10 의 water 발소리).

const DIR := U.DATA + "secret/"
const NO_COLLIDE := ["Q_water"]

var mesh_root: Node3D
var lo := Vector3.ZERO          # Godot 좌표 범위(숨김 판단)
var hi := Vector3.ZERO
var marks: Array = []
var water_poly := PackedVector2Array()   # 설계 (x, y)
var water_z := -100.0
var under := false
var _env_saved := {}
var torch: SpotLight3D
var splash: AudioStreamPlayer3D
var _splash_t := 0.0
var _capped := false
var _probe_t := 0.0


func build(mats: Mats10) -> Dictionary:
	var path := DIR + "SM_Secret.glb"
	if not ResourceLoader.exists(path):
		return {"secret": "없음"}
	var ps: PackedScene = load(path)
	mesh_root = ps.instantiate() as Node3D
	mesh_root.name = "SM_Secret"
	add_child(mesh_root)
	mats.dress_tree(mesh_root)
	var shapes := _collide(mats)
	var tab = U.json(DIR + "secret.json")
	var climbs := 0
	if tab is Dictionary:
		var b: Array = tab.get("bounds", [])
		if b.size() == 6:
			lo = Vector3(float(b[0]), float(b[4]), -float(b[3]))          # y1 → −z 가 작은 쪽
			hi = Vector3(float(b[1]), float(b[5]) + 2.0, -float(b[2]))
		marks = tab.get("marks", [])
		var w = tab.get("water", {})
		if w is Dictionary and (w as Dictionary).has("poly"):
			water_z = float(w["z"])
			for q in w["poly"]: water_poly.append(Vector2(float(q[0]), float(q[1])))
		for c in tab.get("climbs", []):
			if not c is Dictionary: continue
			var d: Dictionary = c
			var foot := _g(d["foot"]); var land := _g(d["land"])
			var at2: Array = d["at"]
			var at := Vector3(float(at2[0]), foot.y, -float(at2[1]))
			var dir := Vector3(land.x - at.x, 0.0, land.z - at.z)
			if dir.length() < 0.05: dir = Vector3(0, 0, -1)
			Ladder10.list.append({"id": "secret_" + String(d.get("id", "")), "foot": foot, "land": land, "at": at, "d": dir.normalized()})
			climbs += 1
	process_priority = 100          # 감독(Director10)이 하늘·주변광을 맞춘 뒤에 덮어씀
	torch = SpotLight3D.new()
	torch.name = "Torch"
	torch.light_energy = 3.0
	torch.spot_range = 22.0
	torch.spot_angle = 30.0
	torch.spot_attenuation = 1.1
	torch.shadow_enabled = true
	torch.visible = false
	splash = AudioStreamPlayer3D.new()
	splash.name = "Splash"
	add_child(splash)
	print("[secret] 지하 블록아웃: 충돌 %d 칸, 오르내림 %d, 표지 %d" % [shapes, climbs, marks.size()])
	return {"shapes": shapes, "climbs": climbs, "marks": marks.size()}


static func _g(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[2]), -float(a[1]))


func _collide(mats: Mats10) -> int:
	var body := StaticBody3D.new()
	body.name = "SM_Secret_Body"
	add_child(body)
	var n := 0
	for mi: MeshInstance3D in mesh_root.find_children("*", "MeshInstance3D", true, false):
		var xf := mesh_root.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(s)
			var slot := sm.resource_name if sm else ""
			if slot in NO_COLLIDE: continue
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
			n += 1
	return n


func _process(dt: float) -> void:
	if mesh_root == null or lo == hi: return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var p := cam.global_position
	var inside := p.x > lo.x and p.x < hi.x and p.z > lo.z and p.z < hi.z and p.y < hi.y
	mesh_root.visible = inside
	_probe_t -= dt
	if _probe_t <= 0.0:
		_probe_t = 0.25
		var now := inside and _roofed(p)
		if now != under: _set_under(now, cam)
	if under: _keep_dark()
	_water(dt)


## 머리 위 30 m 안에 무언가(땅·바위 천장)가 막고 있으면 땅 밑
func _roofed(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 30, 0))
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _world_env() -> Environment:
	var we := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	return (we[0] as WorldEnvironment).environment if not we.is_empty() else null


func _set_under(v: bool, cam: Camera3D) -> void:
	under = v
	var e := _world_env()
	if v:
		if e != null:
			_env_saved = {"src": e.ambient_light_source, "en": e.ambient_light_energy, "refl": e.reflected_light_source, "fog": e.fog_density}
		if torch.get_parent() != cam:
			if torch.get_parent() != null: torch.get_parent().remove_child(torch)
			cam.add_child(torch)
			torch.position = Vector3(0.18, -0.12, 0.0)
		torch.visible = true
	else:
		if e != null and not _env_saved.is_empty():
			e.ambient_light_source = _env_saved["src"]
			e.ambient_light_energy = _env_saved["en"]
			e.reflected_light_source = _env_saved["refl"]
			e.fog_density = _env_saved["fog"]
		torch.visible = false
	print("[secret] 땅 밑 %s" % ("들어옴 — 주변광 끔, 손전등" if v else "나감 — 되돌림"))


## 감독이 매 프레임 하늘·주변광을 다시 맞추므로 땅 밑에 있는 동안 계속 덮어씀
func _keep_dark() -> void:
	var e := _world_env()
	if e == null: return
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.65)
	e.ambient_light_energy = 0.015
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_density = 0.0


## 물에 잠긴 방: 몸(발)이 물 낯 아래 + 물 다각형 안이면 느리게 + 물 소리
func _water(dt: float) -> void:
	var pl := Player10.shared
	if pl == null or water_poly.is_empty(): return
	var f := pl.global_position
	var wet := f.y < water_z - 0.15 and Geometry2D.is_point_in_polygon(Vector2(f.x, -f.z), water_poly)
	if wet:
		pl.speed_cap = 0.9
		_capped = true
		var sp := Vector2(pl.velocity.x, pl.velocity.z).length()
		_splash_t -= dt
		if sp > 0.25 and _splash_t <= 0.0:
			_splash_t = 0.7
			var snd := Sound10.shared
			var a: Array = snd.steps.get("water", []) if snd != null else []
			if not a.is_empty():
				splash.stream = a[randi() % a.size()]
				splash.global_position = f + Vector3(0, 0.6, 0)
				splash.pitch_scale = randf_range(0.75, 0.9)
				splash.play()
	elif _capped:
		pl.speed_cap = 0.0
		_capped = false
