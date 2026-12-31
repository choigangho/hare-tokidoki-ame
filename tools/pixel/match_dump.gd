extends SceneTree
## 도트 거리를 창 없이 한 번 세워 모양을 통째로 적어 둔다. bones_dump.gd 의 도트 쪽 짝이고, 본편과 겹쳐 재는 match.py 가 읽는다.
##   bash tools/pixel/match.sh 폴더
var data: FileAccess
var list := []

func keep(mesh: Mesh,places: Array,home: String,title: String,skin: Callable) -> void:
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES: continue
		var a: Array = mesh.surface_get_arrays(s)
		if a.is_empty() or not a[Mesh.ARRAY_VERTEX]: continue
		var mat: Material = skin.call(s)
		var sh := ""
		var art := ""
		if mat is ShaderMaterial and mat.shader:
			sh = mat.shader.resource_path.get_file()
			art = str(mat.get_meta("title","")) if mat.has_meta("title") else ""
		for place: Transform3D in places:
			var v: PackedVector3Array = place*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var at := data.get_position()
			data.store_buffer(v.to_byte_array())
			var n := 0
			if a[Mesh.ARRAY_INDEX]:
				n = a[Mesh.ARRAY_INDEX].size()
				data.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			list.append([home,title,at,v.size(),n,sh,art])

func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var town = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	await process_frame
	data = FileAccess.open(folder+"/pixel.bin",FileAccess.WRITE)
	var shops := {}
	for s: Node3D in town.shops: shops[s] = s.trade if "trade" in s and s.trade else s.get_script().resource_path.get_file()
	var skins := {}
	for k: Variant in town.skins: skins[town.skins[k]] = str(k)
	var stack: Array = [[root,"",true]]
	while stack:
		var one: Array = stack.pop_back()
		var node: Node = one[0]
		var home: String = one[1]
		var seen: bool = one[2]
		if shops.has(node):
			home = "shop:"+shops[node]
			seen = true
		elif node is Node3D and not node.visible: seen = false
		if home=="" and node.get_parent()==town.street: home = "@"+str(node.name)
		for k: Node in node.get_children(): stack.append([k,home,seen])
		if not seen: continue
		var skin := func(s: int) -> Material: return node.get_active_material(s) if node is MeshInstance3D else node.material_override if node.material_override else node.multimesh.mesh.surface_get_material(s)
		var title := str(node.name)
		if node is MeshInstance3D and node.mesh:
			var m: Material = skin.call(0) if node.mesh.get_surface_count() else null
			keep(node.mesh,[node.global_transform],home,title+"|"+skins.get(m,""),skin)
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh and node.multimesh.instance_count<2000:
			var places := []
			var many: MultiMesh = node.multimesh
			for i in many.instance_count: places.append(node.global_transform*(many.get_meta("at",{}).get(i,many.get_instance_transform(i)) as Transform3D))
			keep(many.mesh,places,home,title+"|many",skin)
	data.close()
	FileAccess.open(folder+"/pixel.json",FileAccess.WRITE).store_string(JSON.stringify(list))
	print("[match] 모양 ",list.size()," ",Time.get_ticks_msec())
	OS.kill(OS.get_process_id())
