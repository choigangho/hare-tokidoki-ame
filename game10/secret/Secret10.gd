class_name Secret10
extends Node3D
## 숨은 지하 비밀 공간(tools/secret/make_secret.py → game10/data/secret/SM_Secret.glb·secret.json). Town10 이 마감 다음에 붙임.
##   - 걷는 메시 + 충돌(물 낯 Q_water 는 충돌 없음 — 물에 들어가면 바닥까지 걸어 내려감)
##   - 縦坑·바닥 구멍 오르내림(j·k·c·④)은 Ladder10 표에 보탬(발 디딤 홈 — 사다리 모델은 없음)
##   - 땅 밑이라 땅 위에서는 안 보임 → 카메라가 범위(bounds) 밖이면 메시를 숨겨 그리기 아낌. 충돌은 늘 켬.

const DIR := U.DATA + "secret/"
const NO_COLLIDE := ["Q_water"]

var mesh_root: Node3D
var lo := Vector3.ZERO          # Godot 좌표 범위(숨김 판단)
var hi := Vector3.ZERO
var marks: Array = []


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


func _process(_dt: float) -> void:
	if mesh_root == null or lo == hi: return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var p := cam.global_position
	mesh_root.visible = p.x > lo.x and p.x < hi.x and p.z > lo.z and p.z < hi.z and p.y < hi.y
