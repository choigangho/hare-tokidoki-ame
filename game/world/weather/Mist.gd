class_name HareMist extends MeshInstance3D
## 비가 그친 뒤와 새벽, 아침에 골짜기를 따라 흐르는 안개. 짙기는 하늘(Sky.gd)의 vale 이 정하고, 바람이 세지면 흩어진다.
## 맑은 낮에는 아예 그리지 않는다. 넓게 뿌연 공기는 Contact.gdshader 의 haze 가 맡는다.
# 땅의 우묵한 정도를 셈하는 칸의 수. 한 칸은 4m 다.
const CELLS := 128
# 둘레 땅을 고르는 반지름(칸)
const ROUND := 7
# 평평한 땅도 이만큼은 우묵한 것으로 친다(m).
const LIFT := .8
var town: Node3D
var paint := ShaderMaterial.new()
var slide := 0.

func _init() -> void:
	var full := QuadMesh.new()
	full.size = Vector2(2,2)
	mesh = full
	extra_cull_margin = 16384.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	layers = HareCover.SCREEN
	visible = false
	paint.shader = preload("res://shaders/Mist.gdshader")
	# 그늘과 비의 장막(Contact) 바로 다음
	paint.render_priority = -119
	material_override = paint

func build(target: Node3D) -> void:
	town = target
	var field := FastNoiseLite.new()
	field.seed = 311
	field.frequency = .022
	field.fractal_octaves = 3
	var image := field.get_seamless_image(128,128)
	image.generate_mipmaps()
	paint.set_shader_parameter("grain",ImageTexture.create_from_image(image))

func set_cover(map: Texture2D,area: Vector4) -> void:
	paint.set_shader_parameter("finish_cover",map)
	paint.set_shader_parameter("finish_area",area)
	paint.set_shader_parameter("vale",ImageTexture.create_from_image(tops(map.get_image())))

## 지붕 높이 지도에서 땅의 높이(r)와, 둘레의 평균보다 얼마나 우묵한지(g)를 얻는다.
static func tops(cover: Image) -> Image:
	var wide := cover.get_width()/CELLS
	var ground := PackedFloat32Array()
	ground.resize(CELLS*CELLS)
	for y in CELLS:
		for x in CELLS:
			var low := INF
			for i in 16:
				low = minf(low,cover.get_pixel(x*wide+(i%4)*wide/4,y*wide+(i>>2)*wide/4).r)
			ground[y*CELLS+x] = maxf(0.,low-16.)
	# 집이 한 칸을 다 덮으면 지붕이 땅으로 읽힌다. 이웃 가운데 낮은 쪽으로 깎았다가 다시 넓혀 비탈은 그대로 둔다.
	var land := round_off(round_off(ground,true),false)
	var broad := land.duplicate()
	for turn in 2:
		broad = spread(spread(broad,1,CELLS),CELLS,1)
	var out := Image.create_empty(CELLS,CELLS,false,Image.FORMAT_RGF)
	for y in CELLS:
		for x in CELLS:
			var i := y*CELLS+x
			out.set_pixel(x,y,Color(land[i],broad[i]-land[i]+LIFT,0))
	out.convert(Image.FORMAT_RGH)
	return out

# 이웃 아홉 칸 가운데 가장 낮은(또는 높은) 값
static func round_off(from: PackedFloat32Array,down: bool) -> PackedFloat32Array:
	var to := from.duplicate()
	for y in CELLS:
		for x in CELLS:
			var best := from[y*CELLS+x]
			for b in range(maxi(y-1,0),mini(y+2,CELLS)):
				for a in range(maxi(x-1,0),mini(x+2,CELLS)):
					var near := from[b*CELLS+a]
					best = minf(best,near) if down else maxf(best,near)
			to[y*CELLS+x] = best
	return to

# 한 방향으로 고른다. along 은 이웃 칸까지의 걸음, across 는 다음 줄까지의 걸음
static func spread(from: PackedFloat32Array,along: int,across: int) -> PackedFloat32Array:
	var to := from.duplicate()
	for line in CELLS:
		var sum := 0.
		for i in range(-ROUND,ROUND):
			sum += from[line*across+clampi(i,0,CELLS-1)*along]
		for i in CELLS:
			sum += from[line*across+mini(i+ROUND,CELLS-1)*along]
			to[line*across+i*along] = sum/(2*ROUND+1)
			sum -= from[line*across+maxi(i-ROUND,0)*along]
	return to

func _process(delta: float) -> void:
	var s: Dictionary = town.sky.state
	var weather: HareWeather = town.weather
	var dense: float = s.get("vale",0.)*(1.-smoothstep(3.,6.5,weather.wind)) if town.sky.moods.haze else 0.
	visible = dense>.01
	if not visible:
		return
	# 찬 공기는 비탈을 초속 50cm 안팎으로 흘러내린다.
	slide += delta*.42
	paint.set_shader_parameter("slide",slide)
	paint.set_shader_parameter("strength",dense)
	paint.set_shader_parameter("tint",s.haze_tint)
	paint.set_shader_parameter("sun_ray",HareSky.toward(s.up,s.way))
	paint.set_shader_parameter("sun_glow",.5*s.get("beams",0.)*(1.-s.overcast))
