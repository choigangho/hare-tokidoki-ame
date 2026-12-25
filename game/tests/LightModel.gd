extends SceneTree
## 상점가의 튕긴 빛을 구울 모형을 꺼낸다(tools/light/bounce.py 가 부른다). 여러 번 놓은 물건의 자리는 화면이 있어야 읽히므로 --headless 로 켜지 않는다.
## 세모마다 꼭짓점 셋, 평균 빛깔, 종류를 적는다. 종류 0 막는 면, 1 천창의 유리, 2 빛이 반쯤 새는 잎과 때 묻은 유리
const Town := preload("res://world/Town.gd")
var plain := {}
var out := StreamPeerBuffer.new()
var count := 0
var lost := 0

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("[light] 창이나 가상 화면이 필요함")
		quit(1)
		return
	root.disable_3d = true
	var town: Node3D = Town.new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	var frame := HareBounce.frame(town)
	var near := AABB(Vector3(-30,-12,-28),HareBounce.SIZE+Vector3(60,34,56))
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN or not node.is_visible_in_tree() or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or node.get_parent() is Camera3D:
			continue
		var inside := frame.affine_inverse()*node.global_transform
		if not near.intersects(inside*node.get_aabb()):
			continue
		if node is MeshInstance3D and node.mesh:
			pour(node.mesh,inside,node,near)
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
			var group: MultiMesh = node.multimesh
			for i in group.instance_count:
				var place := inside*group.get_instance_transform(i)
				if near.intersects(place*group.mesh.get_aabb()):
					pour(group.mesh,place,node,near)
	var file := FileAccess.open(option("--out","/tmp/mouth_model.bin"),FileAccess.WRITE)
	file.store_buffer(out.data_array)
	file.close()
	# 등과 해의 자리도 같은 틀로 적는다.
	var lamps := []
	for lamp: OmniLight3D in town.get_tree().get_nodes_in_group("arcade_lamps"):
		var p := frame.affine_inverse()*lamp.global_position
		lamps.append([p.x,p.y,p.z,lamp.omni_range,lamp.omni_attenuation])
	var suns := []
	for hour: float in HareBounce.SUNS:
		var at := HareSky.sun_place(hour)
		var ray := frame.basis.inverse()*HareSky.toward(maxf(at.x,5.),at.y)
		suns.append([ray.x,ray.y,ray.z])
	var note := FileAccess.open(option("--out","/tmp/mouth_model.bin")+".json",FileAccess.WRITE)
	note.store_string(JSON.stringify({"size":[HareBounce.SIZE.x,HareBounce.SIZE.y,HareBounce.SIZE.z],"cells":[HareBounce.CELLS.x,HareBounce.CELLS.y,HareBounce.CELLS.z],"lamps":lamps,"suns":suns,"triangles":count}))
	note.close()
	print("[light] 세모 ",count,", 자리가 깨져 뺀 것 ",lost)
	OS.kill(OS.get_process_id())

func pour(mesh: Mesh,place: Transform3D,node: GeometryInstance3D,near: AABB) -> void:
	# 10 cm 가 안 되는 물건은 빛에 티가 나지 않는다.
	if (place*mesh.get_aabb()).get_longest_axis_size()<.12:
		return
	for i in mesh.get_surface_count():
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat: Material = node.material_override if node.material_override else (node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i))
		var sort := 1 if mat is ShaderMaterial and mat.shader==preload("res://shaders/SkyPane.gdshader") else 2 if leafy(mat) else 0
		if sort==0 and see_through(mat):
			# 때 묻은 살 유리는 빛을 반쯤 먹는다. 벽에 붙인 자국과 번짐은 뺀다.
			if not (mat is BaseMaterial3D and not mat.albedo_texture):
				continue
			sort = 2
		var tone := colour(mat)
		var data := mesh.surface_get_arrays(i)
		var spots: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var paint: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] else PackedColorArray()
		var use: bool = not paint.is_empty() and (mat is ShaderMaterial or mat is BaseMaterial3D and mat.vertex_color_use_as_albedo)
		var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] else PackedInt32Array()
		var total := order.size() if order else spots.size()
		for t in range(0,total-2,3):
			var a := order[t] if order else t
			var b := order[t+1] if order else t+1
			var c := order[t+2] if order else t+2
			var p := place*spots[a]
			if not near.has_point(p):
				continue
			var q := place*spots[b]
			var r := place*spots[c]
			# 자리가 깨진 세모가 하나라도 섞이면 굽기가 멈춘다.
			if not (p.is_finite() and q.is_finite() and r.is_finite()):
				lost += 1
				continue
			for v: Vector3 in [p,q,r]:
				out.put_float(v.x)
				out.put_float(v.y)
				out.put_float(v.z)
			var c0 := tone
			if use:
				var own := paint[a]
				if mat is ShaderMaterial or mat.vertex_color_is_srgb:
					own = own.srgb_to_linear()
				c0 = own if mat is ShaderMaterial else tone*own
			out.put_float(clampf(c0.r,.02,.8))
			out.put_float(clampf(c0.g,.02,.8))
			out.put_float(clampf(c0.b,.02,.8))
			out.put_float(sort)
			count += 1

# 잎처럼 군데군데 뚫린 면
func leafy(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.code.contains("discard") or mat.shader.code.contains("Breeze.gdshaderinc")
	return mat is BaseMaterial3D and mat.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]

func see_through(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.code.contains("ALPHA =") or mat.shader.code.contains("blend_")
	return mat is BaseMaterial3D and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA

# 선형으로 나타낸 평균 빛깔
func colour(mat: Material) -> Color:
	if plain.has(mat):
		return plain[mat]
	var c := Color(.24,.225,.20)
	if mat is BaseMaterial3D:
		c = mat.albedo_color.srgb_to_linear()
		if mat.albedo_texture:
			var small: Image = mat.albedo_texture.get_image()
			if small:
				small = small.duplicate()
				if small.is_compressed():
					small.decompress()
				small.clear_mipmaps()
				small.resize(1,1,Image.INTERPOLATE_TRILINEAR)
				c *= small.get_pixel(0,0).srgb_to_linear()
	elif mat is ShaderMaterial and mat.shader:
		var name: String = mat.shader.resource_path.get_file().get_basename()
		if name=="StreetSlab":
			c = Color(.20,.185,.16)
		elif name in ["Ground","Avenue"]:
			c = Color(.13,.13,.13)
		else:
			for key: String in ["tint","paint","base","color","wall"]:
				var own: Variant = mat.get_shader_parameter(key)
				if own is Color:
					c = own.srgb_to_linear()
					break
	plain[mat] = c
	return c
