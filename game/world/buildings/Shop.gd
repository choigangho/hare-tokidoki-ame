extends "res://world/buildings/Structure.gd"
## 사진관과 중고 카메라 가게가 함께 쓰는 글씨와 진열 소품.
const PAPER := "e6dec2"
const INK := "413735"
var typeface := FontFile.new()

var timber: Texture2D

func joinery(tint: String) -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Joinery.gdshader")
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("timber",timber)
	return mat

func load_type() -> void:
	var path := ProjectSettings.globalize_path("res://assets/fonts/ShipporiMincho-Regular-JIS.ttf").simplify_path()
	if typeface.load_dynamic_font(path)!=OK:
		push_error("[town] 간판 글꼴을 읽지 못함")

func letter(words: String,at: Vector3,metres: float,tint: String,angle:=0.0,limit:=85.) -> void:
	# 글꼴을 부르지 않고 글자를 쓰면 리눅스 검사에서 오류가 난다. 비어 있으면 여기서 부른다.
	if typeface.data.is_empty():
		load_type()
	var label := Label3D.new()
	label.font = typeface
	label.font_size = 100
	label.pixel_size = metres/100
	label.text = words
	label.position = at
	label.rotation.y = angle
	label.outline_size = 0
	label.modulate = Color(tint)
	label.double_sided = false
	label.shaded = true
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end = limit
	add_child(label)

func prop(key: String,at: Vector3,factor: float,turn:=Basis.IDENTITY,finishes: Dictionary = {}) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var file := ProjectSettings.globalize_path("res://assets/props/SM_P_%s.glb" % key).simplify_path()
	if doc.append_from_file(file,state)!=OK:
		push_error("[town] 진열 소품 읽기 실패 "+key)
		return
	var item := doc.generate_scene(state) as Node3D
	if key=="wedding_frame_easel":
		for child in item.find_children("*","MeshInstance3D",true,false):
			fix_easel(child as MeshInstance3D)
		if item is MeshInstance3D:
			fix_easel(item as MeshInstance3D)
	if not finishes.is_empty():
		var meshes := item.find_children("*","MeshInstance3D",true,false)
		if item is MeshInstance3D:
			meshes.append(item)
		for child: MeshInstance3D in meshes:
			for i in child.mesh.get_surface_count():
				var original := child.mesh.surface_get_material(i)
				if original and finishes.has(original.resource_name):
					child.set_surface_override_material(i,finishes[original.resource_name])
	item.position = at
	item.basis = turn.scaled(Vector3.ONE*factor)
	add_child(item)

func fix_easel(node: MeshInstance3D) -> void:
	# 사진판이 12도 뒤로 기울어 있어 다리 윗부분을 그 뒤에 고정한다.
	var original := node.mesh
	var fixed := ArrayMesh.new()
	for i in range(original.get_surface_count()):
		var data := original.surface_get_arrays(i)
		var mat := original.surface_get_material(i)
		if mat.resource_name=="P_easel_wood":
			var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			for j in range(pts.size()):
				pts[j].z -= maxf(0,pts[j].y-0.03)*0.22
			data[Mesh.ARRAY_VERTEX] = pts
		fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		fixed.surface_set_material(i,mat)
	node.mesh = fixed
