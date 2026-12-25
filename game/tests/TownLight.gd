extends SceneTree
## 마을 전체의 튕긴 빛을 구울 모형을 꺼낸다(tools/light/town.py 가 부른다). 여러 번 놓은 물건의 자리를 읽어야 하므로 --headless 로 켜지 않는다.
## 모양마다 한 번씩만 적고 놓인 자리를 따로 적는다. 묶음: 종류, 꼭짓점 색이 있는지, 꼭짓점 수, 순서 수, 자리 수, 재질 번호, 그리고 배열들
## 재질의 빛깔은 곁의 .json 에 선 면, 누운 면, 꼭짓점 색 쓰는 법(0 안 씀, 1 그대로, 2 선형으로 바꿔서) 차례로 적는다.
## 종류 0 막는 면, 2 빛이 반쯤 새는 잎과 때 묻은 유리, 3 앞뒤가 다 보이는 막는 면
# 이보다 작은 물건은 빛에 티가 나지 않는다(m).
const SMALL := .45
var out: FileAccess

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
	var town: Node3D = load("res://world/Town.gd").new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	print("[light] 마을을 세움 ",Time.get_ticks_msec()/1000,"초")
	var path := option("--out","/tmp/town_model.bin")
	out = FileAccess.open(path,FileAccess.WRITE)
	# 같은 모양과 재질은 자리만 모은다.
	var piles := {}
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN or not node.is_visible_in_tree() or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or node.get_parent() is Camera3D:
			continue
		var group: MultiMesh = node.multimesh if node is MultiMeshInstance3D else null
		var mesh: Mesh = node.mesh if node is MeshInstance3D else group.mesh if group else null
		if not mesh:
			continue
		var places: Array[Transform3D] = []
		if group:
			var many := group.visible_instance_count if group.visible_instance_count>=0 else group.instance_count
			for i in many:
				places.append(node.global_transform*group.get_instance_transform(i))
		else:
			places.append(node.global_transform)
		var box := mesh.get_aabb()
		places = places.filter(func(p: Transform3D) -> bool: return (p*box).get_longest_axis_size()>=SMALL)
		if places.is_empty():
			continue
		for i in mesh.get_surface_count():
			var mat: Material = node.material_override if node.material_override else (node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i))
			var key := [mesh,i,mat]
			if not piles.has(key):
				piles[key] = [] as Array[Transform3D]
			piles[key].append_array(places)
	var total := 0
	for key: Array in piles:
		total += pour(key[0],key[1],key[2],piles[key])
	out.close()
	print("[light] 모양 ",piles.size(),", 세모 ",total,", ",Time.get_ticks_msec()/1000,"초")
	# 마을을 치운 뒤에 빛깔을 잰다. 함께 두면 램 16GB 를 넘는다.
	piles.clear()
	town.free()
	await tones()
	var suns := []
	for hour: float in HareTownLight.SUNS:
		var at := HareSky.sun_place(hour)
		var ray := HareSky.toward(maxf(at.x,5.),at.y)
		suns.append([ray.x,ray.y,ray.z])
	var note := FileAccess.open(path+".json",FileAccess.WRITE)
	var plain := []
	for mat in mats:
		var t: Array = seen[mat]
		plain.append([t[0].r,t[0].g,t[0].b,t[1].r,t[1].g,t[1].b,0 if not t[2] else 2 if t[3] else 1])
	note.store_string(JSON.stringify({"suns":suns,"triangles":total,"tones":plain}))
	note.close()
	print("[light] 다 됨 ",Time.get_ticks_msec()/1000,"초")
	OS.kill(OS.get_process_id())

func pour(mesh: Mesh,i: int,mat: Material,places: Array[Transform3D]) -> int:
	if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
		return 0
	var sort := 2 if leafy(mat) else 0
	if sort==0 and see_through(mat):
		# 벽에 붙인 자국과 번짐은 빼고, 때 묻은 살 유리는 빛을 반쯤 먹는 것으로 친다.
		if not (mat is BaseMaterial3D and not mat.albedo_texture):
			return 0
		sort = 2
	if sort==0 and twofold(mat):
		sort = 3
	var data := mesh.surface_get_arrays(i)
	var spots: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var paint: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] else PackedColorArray()
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] else PackedInt32Array()
	var use := 0 if paint.is_empty() else 1
	for n: int in [sort,use,spots.size(),order.size(),places.size(),number(mat)]:
		out.store_32(n)
	out.store_buffer(spots.to_byte_array())
	if use:
		out.store_buffer(paint.to_byte_array())
	if order:
		out.store_buffer(order.to_byte_array())
	var where := PackedFloat32Array()
	for p in places:
		where.append_array([p.basis.x.x,p.basis.x.y,p.basis.x.z,p.basis.y.x,p.basis.y.y,p.basis.y.z,p.basis.z.x,p.basis.z.y,p.basis.z.z,p.origin.x,p.origin.y,p.origin.z])
	out.store_buffer(where.to_byte_array())
	return (order.size() if order else spots.size())/3*places.size()

# 재질마다 빛을 뺀 제 빛깔을 작은 판에 그려 잰다. 벽처럼 선 판과 바닥처럼 누운 판을 따로 본다.
var seen := {}
var mats: Array[Material] = []
var numbers := {}

# 값이 같은 재질은 하나로 친다.
func number(mat: Material) -> int:
	var key: Variant = mat
	if mat is ShaderMaterial and mat.shader:
		key = [mat.shader]
		for one: Dictionary in mat.shader.get_shader_uniform_list():
			key.append(mat.get_shader_parameter(one.name))
	elif mat is BaseMaterial3D:
		key = [mat.albedo_color,mat.albedo_texture,mat.vertex_color_use_as_albedo,mat.vertex_color_is_srgb,mat.uv1_scale,mat.uv1_triplanar]
	if not numbers.has(key):
		numbers[key] = mats.size()
		mats.append(mat)
	return numbers[key]

func tones() -> void:
	for mat in mats:
		seen[mat] = [Color(.24,.225,.2),Color(.24,.225,.2),false,false]
	print("[light] 재질 ",mats.size())
	const SIDE := 16
	const TILE := 12
	var view := SubViewport.new()
	view.size = Vector2i(SIDE*TILE,SIDE*TILE)
	view.own_world_3d = true
	view.use_hdr_2d = true
	view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = SIDE*2.
	eye.far = 60.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment = plain
	view.add_child(eye)
	root.add_child(view)
	eye.current = true
	var middle := Vector3(200.,20.,-130.)
	# 빛깔을 아는 재질 둘로 이 렌더러가 내는 값의 자를 확인한다.
	var known := StandardMaterial3D.new()
	known.albedo_color = Color(.2,.2,.2).linear_to_srgb()
	var literal := ShaderMaterial.new()
	literal.shader = Shader.new()
	literal.shader.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(.2); }"
	mats.append_array([known,literal])
	for mat: Material in [known,literal]:
		seen[mat] = []
	for from in range(0,mats.size(),SIDE*SIDE):
		var part := mats.slice(from,from+SIDE*SIDE)
		var got := {}
		for pose in 3:
			# 0 선 판, 1 누운 판, 2 꼭짓점 색을 반으로 줄인 선 판
			var turn := Basis(Vector3.RIGHT,-PI*.5) if pose==1 else Basis.IDENTITY
			var boards: Array[Node3D] = []
			for i in part.size():
				var board := MeshInstance3D.new()
				board.mesh = square(.5 if pose==2 else 1.)
				board.material_override = clean(part[i])
				board.transform = Transform3D(turn,middle+turn*Vector3((i%SIDE-SIDE*.5+.5)*2.,(SIDE*.5-.5-i/SIDE)*2.,0))
				view.add_child(board)
				boards.append(board)
			eye.transform = Transform3D(turn,middle+turn*Vector3(0,0,20))
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBAF)
			for i in part.size():
				var sum := Color(0,0,0,0)
				for y in TILE-4:
					for x in TILE-4:
						sum += shot.get_pixel(i%SIDE*TILE+x+2,i/SIDE*TILE+y+2)
				got[[pose,i]] = sum*(1./((TILE-4)*(TILE-4)))
			for board in boards:
				board.free()
		for i in part.size():
			var a: Color = got[[0,i]]
			var b: Color = got[[1,i]]
			var c: Color = got[[2,i]]
			var bright := a.r+a.g+a.b
			if bright<.004 and b.r+b.g+b.b<.004:
				continue
			var fall := (c.r+c.g+c.b)/maxf(bright,1e-4)
			# 반으로 줄인 색이 .21쯤으로 떨어지면 셰이더가 선형으로 바꿔 쓰는 것이다.
			# 이 렌더러는 그림과 정한 색을 화면 값 그대로 낸다. 셰이더에 숫자로 적은 색은 이미 선형이다.
			var mat := part[i] as Material
			if mat is BaseMaterial3D or mat is ShaderMaterial and mat.shader.code.contains("source_color"):
				a = a.srgb_to_linear()
				b = b.srgb_to_linear()
			seen[mat] = [a,b,fall<.8,fall<.36 or mat is BaseMaterial3D and mat.vertex_color_is_srgb]
	view.queue_free()
	print("[light] 자(.2 가 나와야 함) ",seen[known][0].r," ",seen[literal][0].r)
	print("[light] 빛깔을 잰 재질 ",seen.size())

# 이 렌더러에서는 화면 값으로 바꿔 내는 셰이더가 있다. 그 갈림을 빼고 다른 재질과 같은 자로 잰다.
var cleaned := {}
func clean(mat: Material) -> Material:
	if not (mat is ShaderMaterial and mat.shader and mat.shader.code.contains("OUTPUT_IS_SRGB")):
		return mat
	if not cleaned.has(mat.shader):
		var plain := Shader.new()
		plain.code = mat.shader.code.replace("OUTPUT_IS_SRGB","false")
		cleaned[mat.shader] = plain
	var out_mat := mat.duplicate() as ShaderMaterial
	out_mat.shader = cleaned[mat.shader]
	return out_mat

func square(shade: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(0,0)]:
		tool.set_uv(Vector2(p.x,1.-p.y)*2.)
		tool.set_uv2(p)
		tool.set_color(Color(shade,shade,shade))
		tool.set_normal(Vector3(0,0,1))
		tool.set_tangent(Plane(1,0,0,1))
		tool.add_vertex(Vector3(p.x*2.-1.,p.y*2.-1.,0))
	return tool.commit()

# 잎처럼 군데군데 뚫린 면
func leafy(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.code.contains("discard") or mat.shader.code.contains("Breeze.gdshaderinc")
	return mat is BaseMaterial3D and mat.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]

# 앞뒤를 다 그리는 면. 어느 쪽에서 보아도 벽 속으로 치지 않는다.
func twofold(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.code.contains("cull_disabled") or mat.shader.code.contains("cull_front")
	return mat is BaseMaterial3D and mat.cull_mode!=BaseMaterial3D.CULL_BACK

func see_through(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.code.contains("ALPHA =") or mat.shader.code.contains("blend_")
	return mat is BaseMaterial3D and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA
