extends SceneTree
# 거리의 모든 네모를 적어 낸다. overlap.py 가 읽어 같은 자리에 겹친 면(번쩍거리는 벽)을 찾는다.
func _init() -> void: go.call_deferred()
func go() -> void:
	var town: Control = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	for i in 3: await process_frame
	var out := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	var names := []
	for node: Node in town.find_children("*","MeshInstance3D",true,false):
		var m := node as MeshInstance3D
		if not m.mesh or m in town.boards or m in town.cast or m in town.walkers: continue
		var host := m as Node
		while host and host.get_parent()!=town.street and host.get_parent(): host = host.get_parent()
		var id := names.size()
		names.append("%s|%s"%[host.name if host else "",m.name])
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			if a.is_empty(): continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			out.store_32(id); out.store_32(ix.size())
			var flat := PackedFloat32Array()
			for i in ix:
				var p := m.global_transform*v[i]
				flat.append_array([p.x,p.y,p.z])
			out.store_buffer(flat.to_byte_array())
	out.close()
	FileAccess.open(OS.get_cmdline_user_args()[0]+".names",FileAccess.WRITE).store_string("\n".join(names))
	OS.kill(OS.get_process_id())
