extends SceneTree
## 가려진 물건을 덜 그려도 화면이 똑같은지 견준다. 창이나 가상 화면이 필요하다.
## --batch 를 붙이면 작은 부재를 묶어 그린 화면(Batch.gd)을 하나씩 그린 화면과 견준다.
## 길(routes.json)을 따라 걸으며 네 방향을 본다. --every 24(걸음 간격), --scatter 60(걸을 수 있는 아무 자리), --part 0/4(나눠 돌리기), --at x,z,방위;…, --out 폴더
const Town := preload("res://world/Town.gd")
# 이보다 많은 화소가 다르면 적는다. 먼 잎 한두 점은 눈에 띄지 않는다.
const ALLOWED := .0004
var town: Town

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func drawn(kind: RenderingServer.ViewportRenderInfo) -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,kind)

func spots() -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = []
	if option("--at","")!="":
		for word in option("--at","").split(";"):
			out.append(word.split_floats(","))
		return out
	var many := int(option("--scatter","0"))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(option("--part",""))
	while out.size()<many:
		var spot := Vector2(dice.randf_range(-50.,440.),dice.randf_range(-390.,90.))
		if is_finite(town.walker.height_at(spot)):
			out.append(PackedFloat64Array([spot.x,spot.y,dice.randf()*360.]))
	if many>0:
		return out
	var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
	var every := int(option("--every","24"))
	for key: String in paths:
		var line: Variant = paths[key]
		if not line is Array or not line[0] is Array or line[0].size()<2:
			continue
		for i in range(0,line.size(),every):
			for turn in 4:
				out.append(PackedFloat64Array([line[i][0],-line[i][1],turn*90.+i*13.]))
	var part := option("--part","0/1").split("/")
	var mine: Array[PackedFloat64Array] = []
	for i in range(int(part[0]),out.size(),int(part[1])):
		mine.append(out[i])
	return mine

func shoot() -> Image:
	for i in 2:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run() -> void:
	town = Town.new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	var flat := ShaderMaterial.new()
	flat.shader = preload("res://shaders/Trace.gdshader")
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN:
			node.hide()
		else:
			node.material_override = flat
	# 흐르는 구름과 안개, 가장자리 다듬기는 두 장이 저마다 달라진다.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	town.camera.environment = plain
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	town.sunlight.shadow_enabled = false
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var batch: HareBatch = town.fresh_look.batch if town.fresh_look and "--batch" in OS.get_cmdline_user_args() else null
	if batch:
		# 묶은 부재는 제 거리보다 조금 더 멀리까지 남는다. 모양만 견주도록 양쪽 다 끝까지 그린다.
		for node: GeometryInstance3D in batch.hidden+batch.get_children():
			node.visibility_range_end = 0.
	var out := option("--out","")
	var failed := 0
	var worst := 0.
	var draws := [0,0]
	var faces := [0,0]
	var all := spots()
	for spot in all:
		var ground: float = town.walker.height_at(Vector2(spot[0],spot[1]))
		if not is_finite(ground):
			continue
		town.camera.position = Vector3(spot[0],ground+1.6,spot[1])
		town.camera.rotation = Vector3(0,-deg_to_rad(spot[2]),0)
		town.camera.fov = 75.
		var shots: Array[Image] = []
		for i in 2:
			if batch:
				batch.switch(i==1)
			root.use_occlusion_culling = i==1 or batch!=null
			shots.append(await shoot())
			draws[i] += drawn(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			faces[i] += drawn(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		if shots[0].get_data()==shots[1].get_data():
			continue
		var bad := 0
		for y in shots[0].get_height():
			for x in shots[0].get_width():
				var gap := shots[0].get_pixel(x,y)-shots[1].get_pixel(x,y)
				if absf(gap.r)+absf(gap.g)+absf(gap.b)>.03:
					bad += 1
		var share := float(bad)/(shots[0].get_width()*shots[0].get_height())
		worst = maxf(worst,share)
		if share>ALLOWED:
			failed += 1
			print("[hidden] %.2f,%.2f,%.0f 화면의 %.3f%% 가 다름" % [spot[0],spot[1],spot[2],share*100.])
			if out!="":
				for i in 2:
					shots[i].save_png(out.path_join("%.0f_%.0f_%.0f_%d.png" % [spot[0],spot[1],spot[2],i]))
	print("[hidden] 시점 %d, 다른 곳 %d, 가장 큰 차이 %.3f%%, 그리기 %d→%d, 삼각형 %d→%d (시점 평균)" % [all.size(),failed,worst*100.,
		draws[0]/all.size(),draws[1]/all.size(),faces[0]/all.size(),faces[1]/all.size()])
	quit(1 if failed else 0)
