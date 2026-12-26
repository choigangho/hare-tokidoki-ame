class_name HareAir extends Node3D
## 비, 옅은 안개, 창 불빛. 2026-12-24 사용자가 그림을 보고 셋 다 켜기로 정했다. 보기만 바꾸므로 걷는 길에는 영향이 없다.
## 견줄 때는 --no-mood 로 모두 끄고, --mood rain,haze 처럼 골라 켠다.
const NAMES := ["rain","haze","lamps"]
static var wanted := asked()
var town: Node3D
var finish: HareFinish
var rain := sheet(28000,14000,0.)
# 처마와 나무 끝에서 떨어지는 물방울. 비가 그친 뒤에도 마를 때까지 남는다.
var drips := sheet(0,0,13.)
var tips: MeshInstance3D
# 젖은 바닥에 비치는 하늘과 집
var pane := MeshInstance3D.new()
var litter := HareLitter.new()
# 처마의 물줄기와 웅덩이를 밟은 자리
var splash := HareSplash.new()
# 골짜기에 깔려 흐르는 안개
var mist := HareMist.new()
## 지금 그려 둔 비의 세기. 0 은 보슬비, 1 은 퍼붓는 비. 값은 날씨(world/weather/Weather.gd)가 정한다.
var pour := .35
var sound := HareWeatherSound.new()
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
	var full := QuadMesh.new()
	full.size = Vector2(2,2)
	pane.mesh = full
	pane.extra_cull_margin = 16384.
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.layers = HareCover.SCREEN
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Mirror.gdshader")
	# 그늘과 안개(Contact)보다 먼저 그려 비친 모습도 함께 흐려진다.
	paint.render_priority = -125
	pane.material_override = paint
	pane.visible = false
	town.camera.add_child(pane)
	town.camera.add_child(mist)
	mist.build(target)
	add_child(splash)
	splash.build(target,paint)
	add_child(sound)
	sound.build(target)
	for mat in finish.coated:
		if mat.shader and mat.shader.code.contains("vec3 paper_door("):
			windows[mat] = true
	HareCurtains.hang(target)

func set_cover(map: Texture2D,area: Vector4) -> void:
	rain.material_override.set_shader_parameter("finish_cover",map)
	rain.material_override.set_shader_parameter("finish_area",area)
	drips.material_override = rain.material_override
	pane.material_override.set_shader_parameter("finish_cover",map)
	pane.material_override.set_shader_parameter("finish_area",area)
	hang_tips()
	litter.set_cover(map,area)
	HarePaneRooms.set_cover(map,area)
	mist.set_cover(map,area)
	splash.set_cover(map,area)
	cover = [map,area]
	sound.set_cover(map.get_image(),area)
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
			sound.falling = rain.visible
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
	HareCurtains.tell("lamp",bright)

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

func _process(_delta: float) -> void:
	drips.visible = "rain" in wanted and (rain.visible or town.weather.wet>.15)
	pane.visible = "rain" in wanted and town.weather.wet>.08
	if tips:
		tips.visible = drips.visible
	if rain.visible and absf(town.weather.pour-pour)>.02:
		set_pour(town.weather.pour)

## 먼 모형을 떼기 전에(Stream.gd) 온 마을의 모형을 읽어야 하는 것을 미리 해 둔다.
func survey() -> void:
	tip_spots = find_tips()
	if "lamps" in wanted and not glow:
		glow = reflections()
		glow.visible = false
	set_weather(weather)

# 물방울이 맺힐 자리. survey 를 부르지 않았으면 필요할 때 찾는다.
var tip_spots: Array[Vector3] = []
func hang_tips() -> void:
	if tips:
		tips.queue_free()
		tips = null
	var spots := tip_spots if tip_spots else find_tips()
	if spots.is_empty():
		return
	spots.shuffle()
	tips = sheet(0,0,0.,spots.slice(0,9000))
	tips.material_override = rain.material_override

# 나무마다 아래쪽 잎 끝 몇 곳을 고른다.
func find_tips() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var spots: Array[Vector3] = []
	for node in finish.airy:
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var places: Array[Transform3D] = [node.global_transform]
		var box := node.get_aabb()
		if node is MultiMeshInstance3D and node.multimesh:
			places.clear()
			box = node.multimesh.mesh.get_aabb()
			for i in node.multimesh.instance_count:
				places.append(node.global_transform*node.multimesh.get_instance_transform(i))
		for place in places:
			var wide := place*box
			# 허리 높이 덤불과 언덕을 통째로 덮은 숲은 뺀다.
			if wide.size.y<1.8 or wide.size.x>24. or wide.size.z>24.:
				continue
			for i in clampi(int(wide.size.x*wide.size.z*.8),3,20):
				var way := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*.42
				spots.append(Vector3(wide.get_center().x+way.x*wide.size.x,wide.position.y+wide.size.y*rng.randf_range(.38,.6),wide.get_center().z+way.y*wide.size.z))
	return spots

func leave() -> void:
	for part: String in NAMES:
		show_part(part,false)
	pane.queue_free()
	mist.queue_free()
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
				if mirror(tool,node.global_transform,at,order.slice(i,i+6),(data[Mesh.ARRAY_NORMAL] as PackedVector3Array)[first],bulb(c.r)):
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
	# 화면 없이 돌 때는 셰이더의 기본값을 물을 수 없다.
	var given: Variant = RenderingServer.shader_get_parameter_default(paint.shader.get_rid(),"strength")
	glow_base = given if given!=null else 1.
	set_pour(pour)
	glow_cover()
	print("[air] 바닥에 비친 창 ",count)
	return out

## 방 등의 빛깔. PaneLife.gdshaderinc 의 pane_bulb 와 같다.
func bulb(dice: float) -> Color:
	if not HareInteriors.on:
		return Color(1.,.47,.15).lerp(Color(1.,.60,.27),fposmod(dice*59.17,1.))
	var pick := fposmod(dice*157.3,1.)
	if pick<.42:
		return Color(1.,.50,.19).lerp(Color(1.,.62,.31),fposmod(dice*59.17,1.))
	return Color(.98,.80,.58) if pick<.76 else Color(.80,.90,.93)

func mirror(tool: SurfaceTool,place: Transform3D,at: PackedVector3Array,order: PackedInt32Array,normal: Vector3,light: Color) -> bool:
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
	var tint := light*.30
	for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		tool.set_color(Color(tint,1.))
		tool.set_normal(front)
		tool.set_uv(c)
		tool.set_uv2(Vector2(level,0.))
		tool.set_custom(0,Color(middle.x,middle.y,middle.z))
		tool.add_vertex(Vector3(middle.x,lerpf(near,low,c.y),middle.z)+side*half*(c.x*2.-1.))
	return true

# 네모를 한 메시에 모은다. 자리는 셰이더가 보는 사람 둘레로 옮긴다.
func sheet(streaks: int,splashes: int,eaves: float,spots: Array[Vector3] = []) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var kind := PackedVector2Array()
	# 처마 끝의 물방울은 둘레 eaves 미터 안의 모든 칸을 하나씩 살핀다(칸은 .25m).
	var half := int(eaves*4.)
	var cells := 4*half*half
	for i in streaks+splashes+cells+spots.size():
		var p := Vector3(rng.randf(),rng.randf(),rng.randf())
		# 처마의 칸은 늘 살피고, 줄기와 튀는 물은 세기만큼만 나타난다.
		var turn := rng.randf() if i<streaks+splashes else 0.
		var what := 0 if i<streaks else 1 if i<streaks+splashes else 2 if i<streaks+splashes+cells else 3
		# 멀리까지 고르게 흩으면 눈앞이 텅 빈다. 일부는 눈 둘레의 작은 상자에 모은다(Rainfall.gdshader).
		var tight := 0.
		if what==0:
			tight = .2 if i%28<8 else .1 if i%28<17 else 0.
		elif what==1 and i%14<4:
			tight = .2
		if what==3:
			p = spots[i-streaks-splashes-cells]
		if what==2:
			var n := i-streaks-splashes
			p = Vector3(n%(2*half)-half,0,n/(2*half)-half)
		for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			at.append(p)
			uv.append(c)
			kind.append(Vector2(what+tight,turn))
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
