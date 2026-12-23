class_name HareFinish extends RefCounted
## 마을 재질의 공통 마감. 구역 파일이 만든 재질을 그대로 두고, 화면에 나온 뒤 같은 기준을 덧입힌다.
## 색만 있던 면에는 결과 요철을, 셰이더 면에는 무늬를 따라 도는 빛을, 모든 면에는 같은 젖음을 준다.
## 투명하거나 스스로 빛나는 것, 움직이는 것, 잎은 건드리지 않는다.
const SHARED := "res://shaders/Finish.gdshaderinc"
const STEM := "res://assets/textures/cc0/%s/%s_1K-JPG_%s.jpg"
var coated: Array[ShaderMaterial] = []
var swaps: Dictionary = {}
var codes: Dictionary = {}
var pictures: Dictionary = {}
var restore: Array = []

## bounds 안에 걸친 물체만 바꾼다.
func apply(root: Node,bounds: AABB) -> int:
	var count := 0
	for node: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if not (node is MeshInstance3D or node is MultiMeshInstance3D):
			continue
		var box := node.global_transform*node.get_aabb()
		if not bounds.intersects(box):
			continue
		if node.material_override:
			var fresh := coat(node.material_override)
			if fresh:
				restore.append([node,-1,node.material_override])
				node.material_override = fresh
				count += 1
			continue
		if node is MeshInstance3D:
			var shape := (node as MeshInstance3D).mesh
			for i in (shape.get_surface_count() if shape else 0):
				var before: Material = (node as MeshInstance3D).get_active_material(i)
				var fresh := coat(before)
				if fresh:
					restore.append([node,i,(node as MeshInstance3D).get_surface_override_material(i)])
					(node as MeshInstance3D).set_surface_override_material(i,fresh)
					count += 1
		else:
			var group := (node as MultiMeshInstance3D).multimesh
			# 여러 재질을 쓰는 소품은 다른 구역과 메시를 나눠 쓰므로 복사해서 바꾼다.
			if not group or not group.mesh:
				continue
			var shape := group.mesh.duplicate() as Mesh
			var changed := false
			for i in shape.get_surface_count():
				var fresh := coat(shape.surface_get_material(i))
				if fresh:
					shape.surface_set_material(i,fresh)
					changed = true
			if changed:
				restore.append([group,-2,group.mesh])
				group.mesh = shape
				count += 1
	return count

## 비가 오면 1, 마르면 0. 비 갠 직후는 그 사이.
func set_wet(amount: float) -> void:
	for mat in coated:
		mat.set_shader_parameter("finish_wet",amount)

func undo() -> void:
	for item: Array in restore:
		match item[1]:
			-1: item[0].material_override = item[2]
			-2: item[0].mesh = item[2]
			_: item[0].set_surface_override_material(item[1],item[2])
	restore.clear()

func picture(key: String,kind: String) -> Texture2D:
	var path := ProjectSettings.globalize_path(STEM % [key,key,kind])
	if not pictures.has(path):
		var image := Image.load_from_file(path)
		if image:
			image.generate_mipmaps(kind=="NormalGL")
		pictures[path] = ImageTexture.create_from_image(image) if image else null
	return pictures[path]

func coat(before: Material) -> ShaderMaterial:
	if not before:
		return null
	if swaps.has(before):
		return swaps[before]
	var after: ShaderMaterial = null
	if before is ShaderMaterial:
		after = extend(before)
	elif before is StandardMaterial3D:
		after = replace(before)
	swaps[before] = after
	if after:
		after.set_shader_parameter("finish_relief",picture("Concrete034","NormalGL"))
		after.set_shader_parameter("finish_grain",picture("Concrete048","Color"))
		coated.append(after)
	return after

# 구역 셰이더의 fragment 끝에 공통 마감을 이어 붙인다. 원래 무늬 계산은 그대로 쓴다.
func extend(source: ShaderMaterial) -> ShaderMaterial:
	if not source.shader:
		return null
	var code := source.shader.code
	if not codes.has(code):
		codes[code] = joined(code)
	if not codes[code]:
		return null
	var after := source.duplicate() as ShaderMaterial
	after.shader = codes[code]
	return after

func joined(code: String) -> Shader:
	for word: String in ["unshaded","ALPHA","shader_type sky","light()","Breeze.gdshaderinc","blend_"]:
		if code.contains(word):
			return null
	var start := code.find("void fragment")
	if start<0:
		return null
	var depth := 0
	var end := -1
	for i in range(code.find("{",start),code.length()):
		if code[i]=="{":
			depth += 1
		elif code[i]=="}":
			depth -= 1
			if depth==0:
				end = i
				break
	if end<0:
		return null
	var glossy := not code.contains("ROUGHNESS")
	var tail := "\n\tfinish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,%s,SPECULAR);\n" % "ROUGHNESS"
	var text := code.substr(0,end)+("\n\tROUGHNESS = .85;" if glossy else "")+tail+code.substr(end)
	var head := text.find(";",text.find("shader_type"))+1
	text = text.substr(0,head)+"\n#include \"%s\"\n" % SHARED+text.substr(head)
	var shader := Shader.new()
	shader.code = text
	return shader

# 색 하나로 칠한 면은 공통 셰이더로 바꾼다. 유리는 색과 매끈함으로 가려낸다.
func replace(source: StandardMaterial3D) -> ShaderMaterial:
	if source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or source.emission_enabled \
			or source.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED or source.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED:
		return null
	var after := ShaderMaterial.new()
	after.shader = preload("res://shaders/Surface.gdshader") if source.cull_mode!=BaseMaterial3D.CULL_DISABLED else both_sides()
	after.set_shader_parameter("tint",source.albedo_color)
	after.set_shader_parameter("rough",source.roughness)
	after.set_shader_parameter("metal",source.metallic)
	after.set_shader_parameter("shine",source.metallic_specular)
	after.set_shader_parameter("vertex_tint",source.vertex_color_use_as_albedo)
	after.set_shader_parameter("vertex_srgb",source.vertex_color_is_srgb)
	after.set_shader_parameter("uv_scale",source.uv1_scale)
	after.set_shader_parameter("uv_offset",source.uv1_offset)
	if source.albedo_texture:
		after.set_shader_parameter("skin",source.albedo_texture)
		after.set_shader_parameter("mapping",2 if source.uv1_triplanar else 1)
	if source.normal_enabled and source.normal_texture and not source.uv1_triplanar:
		after.set_shader_parameter("dents",source.normal_texture)
		after.set_shader_parameter("dent_depth",source.normal_scale)
	after.set_shader_parameter("glass",is_glass(source))
	return after

static func is_glass(source: StandardMaterial3D) -> bool:
	var c := source.albedo_color
	return not source.albedo_texture and c.to_html(false) in ["5d6462","4a4f55","4a5250"]

var twofold: Shader
func both_sides() -> Shader:
	if not twofold:
		twofold = Shader.new()
		twofold.code = (preload("res://shaders/Surface.gdshader") as Shader).code.replace("shader_type spatial;","shader_type spatial;\nrender_mode cull_disabled;")
	return twofold
