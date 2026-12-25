extends SceneTree
## 마을을 켜는 시간을 재고, 지은 모습이 전과 같은지 견줄 목록을 적는다.
## godot --headless --path game --script res://tests/Boot.gd [-- --list 목록.txt] [--slow]
## 목록은 물건마다 한 줄(자리, 보이는 거리, 모형 바이트의 지문)이다. 두 판의 목록을 diff 로 견준다.
var last := 0
var slow := []

func _initialize() -> void:
	begin.call_deferred()

func begin() -> void:
	# 그리기는 재지 않는다. 클라우드에는 그래픽카드가 없어 첫 화면에만 몇 분이 걸린다.
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	# 함수마다 걸린 시간을 재는 도구가 붙을 때까지 기다린다.
	if "--wait" in args:
		await create_timer(2.).timeout
	var town: Node3D = load("res://world/Town.gd").new()
	var read := Time.get_ticks_msec()
	last = read
	town.child_entered_tree.connect(func(node: Node) -> void:
		var now := Time.get_ticks_msec()
		slow.append([now-last,town.get_child_count(),str(node.name),node.get_script().resource_path.get_file() if node.get_script() else ""])
		last = now)
	root.add_child(town)
	var now := Time.get_ticks_msec()
	print("[boot] 코드 읽기 %.1f초, 마을 짓기 %.1f초, 램 %d MB" % [read*.001,(now-read)*.001,OS.get_static_memory_usage()/1048576])
	if "--slow" in args:
		# 다음 물건이 들어올 때까지 걸린 시간이라 앞 물건의 몫이다.
		for i in slow.size()-1:
			slow[i][0] = slow[i+1][0]
		slow[-1][0] = now-last
		slow.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
		for row: Array in slow.slice(0,30):
			print("[boot] %6d ms  %s %s" % [row[0],row[2],row[3]])
	if "--wait" in args:
		await create_timer(100.).timeout
	var i := args.find("--list")
	if i>=0:
		var out := FileAccess.open(args[i+1],FileAccess.WRITE)
		write(town,"",out,{})
		out.close()
	OS.kill(OS.get_process_id())

func write(node: Node,way: String,out: FileAccess,known: Dictionary) -> void:
	if node is Node3D:
		var row := "%s %s %s" % [way,node.get_class(),var_to_bytes(node.transform).hex_encode().md5_text()]
		if node is GeometryInstance3D:
			row += " %s %s %s" % [node.visibility_range_begin,node.visibility_range_end,node.cast_shadow]
		if node is MeshInstance3D:
			row += " "+mark(node.mesh,known)
		elif node is MultiMeshInstance3D and node.multimesh:
			var all: MultiMesh = node.multimesh
			row += " %d %s %s" % [all.instance_count,var_to_bytes(all.buffer).hex_encode().md5_text(),mark(all.mesh,known)]
		out.store_line(row)
	var n := 0
	for child in node.get_children():
		write(child,"%s/%d" % [way,n],out,known)
		n += 1

func mark(mesh: Mesh,known: Dictionary) -> String:
	if not mesh:
		return "-"
	if not known.has(mesh):
		var context := HashingContext.new()
		context.start(HashingContext.HASH_MD5)
		for s in mesh.get_surface_count():
			for part: Variant in mesh.surface_get_arrays(s):
				context.update(var_to_bytes(part))
			var skin := mesh.surface_get_material(s)
			context.update(var_to_bytes([mesh.surface_get_format(s) if mesh is ArrayMesh else 0,skin.get_class() if skin else ""]))
		known[mesh] = context.finish().hex_encode()
	return known[mesh]
