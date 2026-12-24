class_name HareAir extends Node3D
## 비, 옅은 안개, 창 불빛. 2026-12-24 사용자가 그림을 보고 셋 다 켜기로 정했다. 보기만 바꾸므로 걷는 길에는 영향이 없다.
## 견줄 때는 --no-mood 로 모두 끄고, --mood rain,haze 처럼 골라 켠다.
const NAMES := ["rain","haze","lamps"]
static var wanted := asked()
var town: Node3D
var finish: HareFinish
var rain := sheet(20000,16000,13.)
var litter := HareLitter.new()
## 지금 그려 둔 비의 세기. 0 은 보슬비, 1 은 퍼붓는 비. 값은 날씨(world/weather/Weather.gd)가 정한다.
var pour := .35
var voices: Array[AudioStreamPlayer] = []
var roofs: Image
var glow_base := 1.
var glow: MeshInstance3D
# 켜고 끌 때 다시 쓰도록 지금 날씨를 기억한다.
var weather := 0
var windows := {}
var cover := []

static func asked() -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	if "--no-mood" in args:
		return []
	var i := args.find("--mood")
	if i>=0 and i+1<args.size() and not args[i+1].begins_with("--"):
		return args[i+1].split(",")
	return PackedStringArray(NAMES)

func build(target: Node3D,coat: HareFinish) -> void:
	town = target
	finish = coat
	pour = town.weather.pour
	add_child(litter)
	for mat in finish.coated:
		if mat.shader and mat.shader.code.contains("vec3 drapes("):
			windows[mat] = true

func set_cover(map: Texture2D,area: Vector4) -> void:
	rain.material_override.set_shader_parameter("finish_cover",map)
	rain.material_override.set_shader_parameter("finish_area",area)
	litter.set_cover(map,area)
	cover = [map,area]
	roofs = map.get_image()
	if town.contact_material:
		town.contact_material.set_shader_parameter("finish_cover",map)
		town.contact_material.set_shader_parameter("finish_area",area)
	if glow:
		glow_cover()

func set_weather(index: int) -> void:
	weather = index
	for part: String in NAMES:
		show_part(part,part in wanted)

## 하나씩 켜고 끈다. 성능을 잴 때(tests/Cost.gd)도 쓴다. 안개와 창 불빛의 값은 하늘(world/weather/Sky.gd)이 넣는다.
func show_part(part: String,on: bool) -> void:
	match part:
		"rain":
			rain.visible = on and town.weather.raining()
			if town.contact_material:
				town.contact_material.set_shader_parameter("curtain",0.)
				town.contact_material.set_shader_parameter("spray",0.)
			set_pour(pour)
			hush(not rain.visible)
		"haze":
			town.sky.moods.haze = on
			town.sky.apply()
		"lamps":
			town.sky.moods.lamps = on
			if on and town.weather.raining() and not glow:
				glow = reflections()
			if glow:
				glow.visible = on and town.weather.raining()
			town.sky.apply()

func light_windows(bright: float) -> void:
	for mat in windows:
		mat.set_shader_parameter("lamp",bright)

## 비의 세기를 바꾼다. 빗줄기, 먼 비의 장막, 안개, 바닥의 물이 함께 달라진다.
func set_pour(amount: float) -> void:
	pour = clampf(amount,0.,1.)
	rain.material_override.set_shader_parameter("pour",pour)
	var falling := rain.visible
	if glow:
		# 튄 물이 바닥을 덮으면 비친 창도 흐려진다.
		glow.material_override.set_shader_parameter("strength",lerpf(1.,.3,smoothstep(.4,1.,pour))*glow_base)
	if not town.contact_material or not falling:
		return
	town.contact_material.set_shader_parameter("curtain",lerpf(.55,1.75,pour))
	town.contact_material.set_shader_parameter("spray",smoothstep(.3,1.,pour))

## 보슬비, 보통 비, 퍼붓는 비를 차례로 붙박고, 한 번 더 부르면 다시 저절로 바뀌게 둔다.
func next_pour() -> void:
	var sky: HareWeather = town.weather
	var at := [.1,.45,1.].find(sky.pour) if sky.steady_pour else -1
	sky.steady_pour = at<2
	if sky.steady_pour:
		sky.pour = [.1,.45,1.][at+1]
		set_pour(sky.pour)

# 약한 빗소리와 센 빗소리를 세기에 맞춰 섞는다. 지붕 밑에서는 조금 작아진다.
func hush(quiet: bool) -> void:
	if quiet or town.preview:
		for voice in voices:
			voice.stop()
		return
	if voices.is_empty():
		for file: String in ["rain_light","rain_heavy"]:
			var voice := AudioStreamPlayer.new()
			voice.stream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path("res://assets/audio/rain/"+file+".ogg"))
			(voice.stream as AudioStreamOggVorbis).loop = true
			voice.volume_db = -60.
			add_child(voice)
			voices.append(voice)
	for voice in voices:
		if not voice.playing:
			voice.play()

func _process(delta: float) -> void:
	if rain.visible and absf(town.weather.pour-pour)>.02:
		set_pour(town.weather.pour)
	if not rain.visible or town.preview:
		return
	var under := 1. if covered(town.camera.global_position) else 0.
	for i in voices.size():
		var share := pour if i==1 else 1.-.6*pour
		var loud := linear_to_db(maxf(share,.001))-4.-7.*under
		voices[i].volume_db = move_toward(voices[i].volume_db,loud,delta*24.)

func covered(p: Vector3) -> bool:
	if not roofs or cover.is_empty():
		return false
	var area: Vector4 = cover[1]
	var at := Vector2i(((Vector2(p.x,p.z)-Vector2(area.x,area.y))*area.z*roofs.get_width()).floor())
	return Rect2i(Vector2i.ZERO,roofs.get_size()).has_point(at) and roofs.get_pixelv(at).r-16.>p.y+.3

func leave() -> void:
	for part: String in NAMES:
		show_part(part,false)
	light_windows(0.)
	town.sky.moods = {"haze":true,"lamps":true}
	queue_free()

func glow_cover() -> void:
	if cover:
		glow.material_override.set_shader_parameter("finish_cover",cover[0])
		glow.material_override.set_shader_parameter("finish_area",cover[1])

# 불 켜진 창을 바닥 밑으로 뒤집어 놓는다. 불이 켜지는 조건과 빛깔은 Window.gdshader 와 같아야 한다.
func reflections() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0,SurfaceTool.CUSTOM_RGB_FLOAT)
	var count := 0
	for node: MeshInstance3D in town.find_children("*","MeshInstance3D",true,false):
		if not node.mesh:
			continue
		for s in node.mesh.get_surface_count():
			if not windows.has(node.get_active_material(s)):
				continue
			var data := node.mesh.surface_get_arrays(s)
			var at: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var dye: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] else PackedColorArray()
			var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] else PackedInt32Array(range(at.size()))
			if dye.is_empty():
				continue
			for i in range(0,order.size()-5,6):
				var first := order[i]
				var c := dye[first]
				if uv[first].x>1.5 and uv[first].x<7.5 or c.g*6.<=.42 or fposmod(c.r*97.31,1.)>=.36:
					continue
				if mirror(tool,node.global_transform,at,order.slice(i,i+6),(data[Mesh.ARRAY_NORMAL] as PackedVector3Array)[first],fposmod(c.r*59.17,1.)):
					count += 1
	var out := MeshInstance3D.new()
	out.mesh = tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/WetGlow.gdshader")
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.layers = HareCover.SCREEN
	add_child(out)
	glow = out
	glow_base = paint.get_shader_parameter("strength") if paint.get_shader_parameter("strength")!=null else RenderingServer.shader_get_parameter_default(paint.shader.get_rid(),"strength")
	set_pour(pour)
	glow_cover()
	print("[air] 바닥에 비친 창 ",count)
	return out

func mirror(tool: SurfaceTool,place: Transform3D,at: PackedVector3Array,order: PackedInt32Array,normal: Vector3,open: float) -> bool:
	var front := (place.basis*normal).normalized()
	if absf(front.y)>.3:
		return false
	var side := Vector3.UP.cross(front).normalized()
	var box := AABB()
	for i in 6:
		var p := place*at[order[i]]
		var flat := Vector3(p.dot(side),p.y,p.dot(front))
		box = AABB(flat,Vector3.ZERO) if i==0 else box.expand(flat)
	var middle := side*box.get_center().x+front*box.get_center().z+Vector3.UP*box.get_center().y
	var level := -INF
	for far: float in [1.5,2.5]:
		var q := middle+front*far
		level = town.walker.height_at(Vector2(q.x,q.z))
		if is_finite(level):
			break
	# 길에 바로 닿지 않는 창과 축대 위 창은 비치지 않는다.
	if not is_finite(level) or box.position.y-level>4.2 or box.end.y<level:
		return false
	var half := box.size.x*.62
	var near := 2.*level-maxf(box.position.y,level)
	var low := 2.*level-box.end.y-1.3
	var tint := Color(1.,lerpf(.47,.60,open),lerpf(.15,.27,open))*.30
	for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		tool.set_color(Color(tint,1.))
		tool.set_normal(front)
		tool.set_uv(c)
		tool.set_uv2(Vector2(level,0.))
		tool.set_custom(0,Color(middle.x,middle.y,middle.z))
		tool.add_vertex(Vector3(middle.x,lerpf(near,low,c.y),middle.z)+side*half*(c.x*2.-1.))
	return true

# 네모를 한 메시에 모은다. 자리는 셰이더가 보는 사람 둘레로 옮긴다.
func sheet(streaks: int,splashes: int,eaves: float) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var kind := PackedVector2Array()
	# 처마 끝의 물방울은 둘레 eaves 미터 안의 모든 칸을 하나씩 살핀다(칸은 .25m).
	var half := int(eaves*4.)
	for i in streaks+splashes+4*half*half:
		var p := Vector3(rng.randf(),rng.randf(),rng.randf())
		# 처마의 칸은 늘 살피고, 줄기와 튀는 물은 세기만큼만 나타난다.
		var turn := rng.randf() if i<streaks+splashes else 0.
		var what := 0 if i<streaks else 1 if i<streaks+splashes else 2
		if what==2:
			var n := i-streaks-splashes
			p = Vector3(n%(2*half)-half,0,n/(2*half)-half)
		for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			at.append(p)
			uv.append(c)
			kind.append(Vector2(what,turn))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = kind
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.custom_aabb = AABB(Vector3(-2000,-500,-2000),Vector3(4000,1000,4000))
	var node := MeshInstance3D.new()
	node.mesh = shape
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Rainfall.gdshader")
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visible = false
	# 반사 상자와 지붕 지도에는 찍히지 않는다.
	node.layers = HareCover.SCREEN
	add_child(node)
	return node
