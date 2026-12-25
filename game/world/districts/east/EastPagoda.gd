class_name HareEastPagoda extends RefCounted
## 동쪽·북동쪽 확장 뼈대(EastPagoda.glb)를 Districts에 붙인다.
## 집과 땅은 원경 셰이더를, 나머지는 기존 CC0 텍스처를 쓴 단순 재질을 쓴다. contact.bin 범위 밖이라 본편 땅 재질은 쓰지 않는다.

const RANGE := {
	"Soil": 980.0,
	"Pagoda": 1200.0,
	"Roof": 850.0,
	"House": 1200.0,
	"Paving": 680.0,
	"Stair": 680.0,
	"Wall": 680.0,
	"Masonry": 680.0,
	"Ballast": 680.0,
}

const SIMPLE_TEX := {
	"Paving": "Concrete034",
	"Stair": "Concrete048",
	"Wall": "Concrete048",
	"Pagoda": "Plaster001",
}

static func attach(districts: HareDistricts, path: String) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("[town] 동쪽 확장 묶음을 읽지 못함 " + path)
		return false
	var mats: Dictionary = {}
	var names: Array = state.json.meshes
	var meshes := state.get_meshes()
	for i in range(meshes.size()):
		var label: String = names[i].name
		var kind := label.get_slice("_", 0)
		var node := MeshInstance3D.new()
		node.name = "EP_" + label
		node.mesh = (meshes[i] as GLTFMesh).mesh.get_mesh()
		node.material_override = _material(districts, mats, kind)
		node.visibility_range_end = RANGE.get(kind, 680.0)
		node.visibility_range_end_margin = 8.0
		if kind == "House":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		districts.add_child(node)
		districts.cell_count += 1
	return true

static func _material(districts: HareDistricts, cache: Dictionary, kind: String) -> Material:
	if cache.has(kind):
		return cache[kind]
	# 집과 땅은 먼 풍경과 같은 셰이더로 그려 이웃한 원경과 이어지게 한다.
	if kind in ["House", "Soil"]:
		cache[kind] = districts.finish("Coast")
		return cache[kind]
	if kind in ["Masonry", "Roof", "Ballast"]:
		var shared := districts.finish(kind)
		cache[kind] = shared
		return shared
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	if SIMPLE_TEX.has(kind):
		var tex := districts.surface_texture(SIMPLE_TEX[kind])
		if tex:
			mat.albedo_texture = tex
			mat.albedo_color = Color(1.30, 1.30, 1.30)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cache[kind] = mat
	return mat
