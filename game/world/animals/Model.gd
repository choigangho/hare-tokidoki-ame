class_name AnimalModel extends RefCounted
## tools/animals/build.py가 만든 glb를 한 번만 읽어 나눠 쓴다.
static var cache := {}

static func fetch(key: String) -> Node3D:
	if not cache.has(key):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file("res://assets/animals/%s.glb"%key,state)!=OK:
			push_error("동물 모형을 읽지 못함 "+key)
			return null
		var scene := doc.generate_scene(state,20.)
		scene.set_meta("look",(state.json["asset"] as Dictionary).get("extras",{}))
		var pack := PackedScene.new()
		pack.pack(scene)
		scene.free()
		cache[key] = pack
	return cache[key].instantiate()

static func eyes(at: Node,shine: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shine
	mat.roughness = .05
	(at.get_node("Eyes") as MeshInstance3D).material_override = mat
