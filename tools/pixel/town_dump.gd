extends SceneTree
## 본편 마을을 창 없이 한 번 세워, 도트 뼈대(town_bake.py)가 쓸 모양과 걷는 높이를 적어 둔다.
##   godot --headless --path game --script ../tools/pixel/town_dump.gd -- 폴더
const Town := preload("res://world/Town.gd")
const X0 := -60.
const Z0 := -400.
const WIDE := 4000      # 12.5 cm 칸
const TALL := 3960

func _initialize() -> void: call_deferred("run")

func tint(mat: Material) -> Array:
	if mat is BaseMaterial3D:
		return [mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b,mat.albedo_color.a]
	if mat is ShaderMaterial:
		for key: String in ["tint","albedo","color","base","paint"]:
			var c = mat.get_shader_parameter(key)
			if c is Color:
				return [c.r,c.g,c.b,c.a]
	return []

func run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var town := Town.new()
	root.add_child(town)
	town.preview = true
	for i in 4:
		await process_frame
	print("[dump] 마을 ",Time.get_ticks_msec())
	var list := []
	var data := FileAccess.open(folder+"/mesh.bin",FileAccess.WRITE)
	var stack: Array[Node] = [root]
	while stack:
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if not (node is MeshInstance3D and node.mesh and node.is_visible_in_tree()) or node.mesh is PlaneMesh:
			continue
		var box: AABB = node.global_transform*node.mesh.get_aabb()
		if maxf(box.size.x,maxf(box.size.y,box.size.z))<.5:
			continue
		var up: Node = node
		while up and not up.get_script():
			up = up.get_parent()
		var home: String = up.get_script().resource_path.get_file() if up else ""
		for s in node.mesh.get_surface_count():
			if node.mesh is ArrayMesh and node.mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:
				continue
			var a: Array = node.mesh.surface_get_arrays(s)
			if a.is_empty() or not a[Mesh.ARRAY_VERTEX]:
				continue
			var v: PackedVector3Array = node.global_transform*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var n: int = 0
			var at := data.get_position()
			data.store_buffer(v.to_byte_array())
			if a[Mesh.ARRAY_INDEX]:
				n = a[Mesh.ARRAY_INDEX].size()
				data.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			var painted: bool = a[Mesh.ARRAY_COLOR]!=null and a[Mesh.ARRAY_COLOR].size()==v.size()
			if painted:
				data.store_buffer((a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
			var mat: Material = node.get_active_material(s)
			list.append([home,str(node.name),at,v.size(),n,painted,tint(mat),mat.shader.resource_path.get_file() if mat is ShaderMaterial and mat.shader else ""])
	data.close()
	FileAccess.open(folder+"/mesh.json",FileAccess.WRITE).store_string(JSON.stringify(list))
	print("[dump] 모양 ",list.size()," ",Time.get_ticks_msec())
	var land := PackedFloat32Array()
	land.resize(WIDE*TALL)
	var walker = town.walker
	for j in TALL:
		var z := Z0+j*.125
		for i in WIDE:
			land[j*WIDE+i] = walker.height_at(Vector2(X0+i*.125,z))
	FileAccess.open(folder+"/walk.f32",FileAccess.WRITE).store_buffer(land.to_byte_array())
	print("[dump] 높이 ",Time.get_ticks_msec())
	OS.kill(OS.get_process_id())
