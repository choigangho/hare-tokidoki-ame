extends SceneTree
## 먼 구역의 가벼운 모형(world/Far.gd)을 만들 재료를 찍는다. tools/far/bake.py 가 부른다.
## 게임과 같은 렌더러로 찍는다. 간단한 렌더러(gl_compatibility)는 셰이더에 숫자로 적은 색을 다르게 그린다.
## Godot --path game --script res://tests/FarShots.gd -- --out 폴더 --cells 7,-5/5,-4
## 네모마다 다섯 쪽에서 2m 두께의 판으로 색과 밤 불빛을 찍고, 줄인 삼각형과 어디서 보이는지를 적는다.
const Shots := preload("res://tests/Shots.gd")
const BIT := 1<<18
# 1m 의 화소 수와 판의 두께
const FINE := 10.
const STEP := 2.
# 가까이서만 앉는 때와 이음새(Finish.gdshaderinc)가 찍히지 않게 카메라를 이만큼 물린다.
const BACK := 75.
const VIEWS := {"px":Vector3.RIGHT,"nx":Vector3.LEFT,"pz":Vector3.BACK,"nz":Vector3.FORWARD,"py":Vector3.UP}
var out := ""
var town: Node3D

func _initialize() -> void:
	call_deferred("run")

func option(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(flag)+1]

func run() -> void:
	root.disable_3d = true
	town = load("res://world/Town.gd").new()
	town.preview = true
	var cells: Array[Vector2i] = []
	var middles: Array[Vector2] = []
	for text in option("--cells").split("/"):
		var parts := text.split(",")
		cells.append(Vector2i(int(parts[0]),int(parts[1])))
		middles.append((Vector2(cells[-1])+Vector2.ONE*.5)*HareFar.CELL)
	# 네모에서 먼 것은 세우는 대로 비워 램을 아낀다. 큰 물건의 가운데가 네모 귀퉁이에 있어도 남는 거리다.
	Shots.thin_town(town,middles,HareFar.CELL*.75,.0)
	root.add_child(town)
	town.set_physics_process(false)
	town.set_weather("clear")
	town.weather.settle()
	for light: Light3D in town.find_children("*","Light3D",true,false):
		light.shadow_enabled = false
	for probe in town.find_children("*","ReflectionProbe",true,false):
		probe.queue_free()
	root.msaa_3d = Viewport.MSAA_DISABLED
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var found := HareFar.gather(town,cells)
	for cell in cells:
		if found[cell].is_empty():
			continue
		out = option("--out").path_join("%d_%d/" % [cell.x,cell.y])
		DirAccess.make_dir_recursive_absolute(out+"ids")
		var began := Time.get_ticks_msec()
		var room := trace(found[cell])
		await paint(found[cell],room)
		await number()
		print("[far] %s 찍음, 물건 %d개, %.0f초" % [cell,found[cell].size(),(Time.get_ticks_msec()-began)*.001])
	print("[far] 끝")
	OS.kill(OS.get_process_id())

# 물건들의 삼각형을 멀리서 티 나지 않을 만큼 줄여 적는다.
func trace(pieces: Array) -> AABB:
	var full := AABB()
	for i in pieces.size():
		var box: AABB = pieces[i].global_transform*pieces[i].get_aabb()
		full = box if i==0 else full.merge(box)
	var room := full.grow(1.)
	var file := FileAccess.open(out+"tris.bin",FileAccess.WRITE)
	var bytes := {}
	var before := 0
	for node: GeometryInstance3D in pieces:
		var mesh := HareFar.shape_of(node)
		var poses: Array[Transform3D] = [node.global_transform]
		if node is MultiMeshInstance3D:
			var group: MultiMesh = node.multimesh
			poses.clear()
			for i in (group.visible_instance_count if group.visible_instance_count>=0 else group.instance_count):
				poses.append(node.global_transform*group.get_instance_transform(i))
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh and mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays := mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
			bytes[[mesh,s]] = points.size()*20+index.size()*2
			before += index.size()/3*poses.size()
			var shape := lighter(points,index)
			for pose in poses:
				file.store_buffer(lay(shape[0],shape[1],pose,room).to_byte_array())
	file.close()
	var sum := 0
	for key: Array in bytes:
		sum += bytes[key]
	FileAccess.open(out+"box.json",FileAccess.WRITE).store_string(JSON.stringify({"at":[full.position.x,full.position.y,full.position.z],"size":[full.size.x,full.size.y,full.size.z],"bytes":sum,"triangles":before}))
	return full

static func lighter(points: PackedVector3Array,index: PackedInt32Array) -> Array:
	var at := {}
	var weld := PackedVector3Array()
	var kept := PackedInt32Array()
	for i in range(0,index.size()-2,3):
		var three: Array[int] = []
		for k in 3:
			var p := points[index[i+k]].snapped(Vector3.ONE*.004)
			if not at.has(p):
				at[p] = weld.size()
				weld.append(p)
			three.append(at[p])
		if three[0]!=three[1] and three[1]!=three[2] and three[0]!=three[2]:
			kept.append_array(three)
	if kept.size()>90:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var up := PackedVector3Array()
		up.resize(weld.size())
		up.fill(Vector3.UP)
		arrays[Mesh.ARRAY_VERTEX] = weld
		arrays[Mesh.ARRAY_NORMAL] = up
		arrays[Mesh.ARRAY_INDEX] = kept
		var tool := ImporterMesh.new()
		tool.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
		tool.generate_lods(180.,0.,[])
		for i in tool.get_surface_lod_count(0):
			if tool.get_surface_lod_size(0,i)<=.07:
				kept = tool.get_surface_lod_indices(0,i)
	return [weld,kept]

static func lay(points: PackedVector3Array,index: PackedInt32Array,pose: Transform3D,room: AABB) -> PackedFloat32Array:
	var line := PackedFloat32Array()
	var world := pose*points
	var order := [0,2,1] if pose.basis.determinant()<0. else [0,1,2]
	for i in range(0,index.size(),3):
		var a := world[index[i]]
		var b := world[index[i+1]]
		var c := world[index[i+2]]
		# 자리가 빈 여러 개 놓기와 바늘 같은 면은 뺀다.
		if not (a.is_finite() and room.has_point(a) and room.has_point(b) and room.has_point(c)) or (b-a).cross(c-a).length()<4e-5:
			continue
		for k: int in order:
			var p := world[index[i+k]]
			line.append_array([p.x,p.y,p.z])
	return line

func save(view: SubViewport,path: String) -> void:
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(path)

func paint(pieces: Array,full: AABB) -> void:
	var old := pieces.map(func(g: GeometryInstance3D) -> int: return g.layers)
	for g: GeometryInstance3D in pieces:
		g.layers = BIT
	var view := SubViewport.new()
	view.world_3d = root.world_3d
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.cull_mask = BIT
	view.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	var middle := full.get_center()
	var dark: Array[Light3D] = []
	for time: String in ["day","night"]:
		town.sky.set_hour(13. if time=="day" else 21.,true)
		view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED if time=="day" else Viewport.DEBUG_DRAW_DISABLED
		if time=="night":
			# 불을 모두 끄고 찍어 스스로 빛나는 자리만 남긴다.
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color.BLACK
			env.ambient_light_energy = 0.
			env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			for light: Light3D in town.find_children("*","Light3D",true,false):
				if light.visible:
					dark.append(light)
					light.visible = false
		await process_frame
		for side: String in VIEWS:
			# 하늘빛이 드는 정도는 게임에서 다시 곱해지므로 빼고 찍는다. 지도가 늦게 끝나 되살아나지 않게 쪽마다 끈다.
			town.fresh_look.finish.set_sky(null,0.)
			var back: Vector3 = VIEWS[side]
			var up := Vector3.FORWARD if back.y>.5 else Vector3.UP
			var right := up.cross(back)
			view.size = Vector2i(ceili(absf(right.dot(full.size))*FINE),ceili(absf(up.dot(full.size))*FINE))
			cam.size = view.size.y/FINE
			var top := maxf(back.dot(full.position),back.dot(full.end))
			var base := middle-back*back.dot(middle)
			cam.global_basis = Basis(right,up,back)
			cam.near = BACK
			cam.far = BACK+STEP+2.
			for k in ceili(absf(back.dot(full.size))/STEP):
				# 판 하나는 앞뒤로 1m 씩 겹친다.
				cam.global_position = base+back*(top-k*STEP+1.+BACK)
				await save(view,out+"%s_%s_%02d.png" % [time,side,k])
	for i in pieces.size():
		pieces[i].layers = old[i]
	for light in dark:
		light.visible = true
	view.queue_free()

# 삼각형마다 번호를 칠해 쉰일곱 쪽에서 찍는다. 색 값으로 적으면 어긋나므로 번호를 켜짐과 꺼짐 세 자리씩 일곱 장에 나눈다.
func number() -> void:
	var raw := FileAccess.get_file_as_bytes(out+"tris.bin").to_float32_array()
	var count := raw.size()/9
	var points := PackedVector3Array()
	var names := PackedVector2Array()
	points.resize(count*3)
	names.resize(count*3)
	for i in count:
		for k in 3:
			points[i*3+k] = Vector3(raw[i*9+k*3],raw[i*9+k*3+1],raw[i*9+k*3+2])
			names[i*3+k] = Vector2((i+1)&1023,(i+1)>>10)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = names
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded,cull_disabled; uniform int bit; varying flat ivec3 c; void vertex(){int id=int(UV.x+.5)|(int(UV.y+.5)<<10); c=ivec3((id>>bit)&1,(id>>(bit+1))&1,(id>>(bit+2))&1);} void fragment(){ALBEDO=vec3(c);}"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1200,1200)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(node)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = mesh.get_aabb().size.length()+2.
	cam.near = .1
	cam.far = 200.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	cam.environment = env
	var at := 0
	for up in [0,14,32,55,89]:
		for w in (1 if up==89 else 14):
			var turn := Basis.from_euler(Vector3(deg_to_rad(-up),TAU*(w+up*.03)/14.,0))
			cam.global_transform = Transform3D(turn,mesh.get_aabb().get_center()+turn.z*90.)
			for bit in 7:
				mat.set_shader_parameter("bit",bit*3)
				if at==0 and bit==0:
					await RenderingServer.frame_post_draw
				await save(view,out+"ids/%02d_%d.png" % [at,bit])
			at += 1
	view.queue_free()
