extends SceneTree
## 본편 마을을 창 없이 한 번 세워, 뼈대 꺼내기(bones.py)가 쓸 모양을 통째로 적어 둔다. town_dump.gd 보다 잔 것까지 담고 걷는 높이는 재지 않는다.
##   bash tools/pixel/bones.sh 폴더      (창 없는 실행이 버리는 부재 자리를 살리려고 본편 복사본에서 돌린다)
const Town := preload("res://world/Town.gd")
const SMALL := .10      # 이보다 작은 물건은 버린다
var data: FileAccess
var list := []

func _initialize() -> void: call_deferred("run")

func look(mat: Material) -> Array:
	if mat is BaseMaterial3D:
		var c: Color = mat.albedo_color
		return ["",[c.r,c.g,c.b,c.a],mat.albedo_texture.resource_path.get_file() if mat.albedo_texture else ""]
	if mat is ShaderMaterial and mat.shader:
		var tone := []
		var art := ""
		for u: Dictionary in mat.shader.get_shader_uniform_list():
			var got: Variant = mat.get_shader_parameter(u.name)
			if got is Color and tone.is_empty(): tone = [got.r,got.g,got.b,got.a]
			elif got is Texture2D and art=="" and got.resource_path: art = got.resource_path.get_file()
		return [mat.shader.resource_path.get_file(),tone,art]
	return ["",[],""]

func keep(mesh: Mesh,places: Array,home: String,title: String,skin: Callable) -> void:
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES: continue
		var a: Array = mesh.surface_get_arrays(s)
		if a.is_empty() or not a[Mesh.ARRAY_VERTEX]: continue
		var info := look(skin.call(s))
		for place: Transform3D in places:
			var v: PackedVector3Array = place*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var at := data.get_position()
			data.store_buffer(v.to_byte_array())
			var n := 0
			if a[Mesh.ARRAY_INDEX]:
				n = a[Mesh.ARRAY_INDEX].size()
				data.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			var tints := -1      # 꼭짓점마다 칠한 색(rgba 한 바이트씩)이 있으면 그 자리
			if a[Mesh.ARRAY_CUSTOM0] and info[0]=="ShopSkin.gdshader":      # 상점가 앞면은 칠 색이 여기에 있다
				tints = data.get_position()
				var paint: Variant = a[Mesh.ARRAY_CUSTOM0]
				if paint is PackedFloat32Array:
					var b := PackedByteArray()
					b.resize(v.size()*4)
					for i in b.size(): b[i] = int(clampf(paint[i],0.,1.)*255.)
					paint = b
				data.store_buffer(paint)
			elif a[Mesh.ARRAY_COLOR]:
				tints = data.get_position()
				var c := PackedByteArray()
				c.resize(v.size()*4)
				for i in v.size(): c.encode_u32(i*4,(a[Mesh.ARRAY_COLOR][i] as Color).to_abgr32())
				data.store_buffer(c)
			list.append([home,title,at,v.size(),n]+info+[tints])

func run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var town := Town.new()
	root.add_child(town)
	town.preview = true
	for i in 4: await process_frame
	data = FileAccess.open(folder+"/bones.bin",FileAccess.WRITE)
	var stack: Array[Node] = [root]
	while stack:
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if not (node is GeometryInstance3D) or not node.is_visible_in_tree(): continue
		var up: Node = node
		while up and not up.get_script(): up = up.get_parent()
		var home: String = up.get_script().resource_path.get_file() if up else ""
		if node is MeshInstance3D and node.mesh and not node.mesh is PlaneMesh:
			var box: AABB = node.global_transform*node.mesh.get_aabb()
			if maxf(box.size.x,maxf(box.size.y,box.size.z))>=SMALL: keep(node.mesh,[node.global_transform],home,str(node.name),node.get_active_material)
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh and node.multimesh.transform_format==MultiMesh.TRANSFORM_3D and node.multimesh.instance_count<400:
			var many: MultiMesh = node.multimesh
			var places := []
			for i in many.instance_count: places.append(node.global_transform*(many.get_meta("at",{}).get(i,many.get_instance_transform(i)) as Transform3D))
			keep(many.mesh,places,home,str(node.name),func(s: int) -> Material: return node.material_override if node.material_override else many.mesh.surface_get_material(s))
	data.close()
	FileAccess.open(folder+"/bones.json",FileAccess.WRITE).store_string(JSON.stringify(list))
	print("[bones] 모양 ",list.size()," ",Time.get_ticks_msec())
	OS.kill(OS.get_process_id())
