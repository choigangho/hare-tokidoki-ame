class_name HareBounce extends Node
## 상점가에서 벽과 바닥에 튕긴 빛. 미리 셈해 둔 입체 그림(assets/light/arcade.bin)을 읽어 지금 날씨와 시각의 빛깔로 섞는다.
## 하늘, 천창, 형광등, 해가 저마다 튕긴 몫을 따로 구워 두어 날씨와 시각이 바뀌어도 다시 굽지 않는다.
## 굽기는 tools/light/bounce.py 가 한다. 상점가의 지붕이나 벽을 옮기거나 빛깔을 크게 바꾸면 다시 굽는다.
## 크기를 바꾸면 Daylight.gdshaderinc 의 FB_SIZE 도 함께 고친다.
const SIZE := Vector3(138,11.25,22.5)
const CELLS := Vector3i(184,15,30)
# 해의 자리를 구워 둔 시각. 사이는 섞는다.
const SUNS: Array[float] = [9.,11.,13.,15.,16.5,17.5,18.25]
const STORE := "res://assets/light/arcade.bin"
# 하늘, 천창, 형광등, 그리고 시각마다의 해
const GROUPS := 3+7
# 튕긴 빛의 세기. 1이면 셈한 그대로다.
const POWER := 1.
# 안쪽으로 갈수록 천창에 때가 앉아 하늘빛과 볕이 덜 든다. 길을 따라 시작과 끝, 끝에서 남는 몫(ArcadeDeep.gdshaderinc)
const DEEP := Vector3(-6.,38.,.60)
# 천창에 앉은 묵은 때를 지나며 누레진 낮빛. 유리 자체는 희게 보이고, 그 빛을 받은 벽과 천장만 누렇다(N297 H090).
const AGED := Color(1.06,.99,.79)
var town: Node3D
var raw: PackedByteArray
var spans: PackedFloat32Array
var light := ImageTexture3D.new()
var lean := ImageTexture3D.new()
var made := false
var asked: Array[Color] = []
var sheets: Array = []
var job := -1

## 틀의 원점은 서쪽 끝 아래 구석이고 x 가 길을 따라 동쪽이다.
static func frame(target: Node3D) -> Transform3D:
	var arcade: Node3D = target.get_node("Arcade")
	return arcade.straight*Transform3D(Basis.IDENTITY,Vector3(-40.,-2.,-11.25))

## 파일이 없으면 거짓. 그때는 하늘빛 지도(SkyMap.gd)만으로 그늘을 만든다.
func build(target: Node3D,path := STORE) -> bool:
	town = target
	if not FileAccess.file_exists(path) or not town.has_node("Arcade"):
		return false
	var count := CELLS.x*CELLS.y*CELLS.z*GROUPS*6
	var data := FileAccess.get_file_as_bytes(path).decompress(count+GROUPS*4,FileAccess.COMPRESSION_ZSTD)
	if data.size()!=count+GROUPS*4:
		push_error("[light] 튕긴 빛 파일의 크기가 다름 "+path)
		return false
	spans = data.slice(0,GROUPS*4).to_float32_array()
	raw = data.slice(GROUPS*4)
	return true

func _exit_tree() -> void:
	if job>=0:
		WorkerThreadPool.wait_for_group_task_completion(job)
		job = -1

## 하늘(world/weather/Sky.gd)이 섞은 값을 받는다. 눈에 띄게 달라졌을 때만 뒤에서 새로 섞는다.
## 맑은 낮 상점가 어귀(N297)의 그늘은 트인 하늘을 받아 푸르스름하다. 마을에 쓰는 누런 하늘빛을 여기서만 식힌다.
## 하늘빛이 누런 날씨에만 듣는다. 흐리거나 비 오는 날과 밤에는 그대로다.
const SHADE := Color(.78,.96,1.24)
static func open_sky(own: Color) -> Color:
	return own.lerp(own*SHADE,clampf((own.r-own.b)/.06,0.,1.))

func follow(s: Dictionary,lamp: OmniLight3D,finish: HareFinish) -> void:
	if raw.is_empty() or job>=0:
		return
	var next: Array[Color] = [
		open_sky(s.sky).srgb_to_linear()*s.sky_power,
		(s.pane_tint as Color).srgb_to_linear()*AGED*(s.roof*.78),
		lamp.light_color.srgb_to_linear()*lamp.light_energy]
	var sun: Color = (s.sun as Color).srgb_to_linear()*s.power
	# 시각을 정하지 않은 하늘은 그 하늘의 해가 뜬 자리에 가장 가까운 시각을 쓴다.
	var hour: float = town.sky.hour if town.sky.hour>=0. else {4:17.8,8:9.}.get(town.sky.index,13.)
	for i in SUNS.size():
		next.append(sun*(share(i,hour) if s.moon<.5 else 0.))
	var far := 1. if asked.is_empty() else 0.
	for i in asked.size():
		far = maxf(far,maxf(absf(next[i].r-asked[i].r),absf(next[i].b-asked[i].b))/maxf(.05,asked[i].r))
	if far<.02:
		return
	asked = next
	sheets.resize(CELLS.z)
	job = WorkerThreadPool.add_group_task(slice,CELLS.z,-1,false,"튕긴 빛 섞기")
	if town.preview or not made:
		settle(finish)

func _process(_delta: float) -> void:
	if job>=0 and WorkerThreadPool.is_group_task_completed(job):
		settle(town.fresh_look.finish)

static func share(i: int,hour: float) -> float:
	var at := clampf(hour,SUNS[0],SUNS[-1])
	if i>0 and at<=SUNS[i]:
		return maxf(0.,inverse_lerp(SUNS[i-1],SUNS[i],at))
	return maxf(0.,1.-inverse_lerp(SUNS[i],SUNS[i+1],at)) if i<SUNS.size()-1 else 1.

# 길을 가로지르는 한 켜를 섞는다. 여러 켜를 한꺼번에 돌린다.
func slice(z: int) -> void:
	var use: Array[int] = []
	var gains: Array[PackedFloat32Array] = []
	for i in GROUPS:
		var w := asked[i]
		if maxf(w.r,w.b)<.001:
			continue
		use.append(i)
		var gain := PackedFloat32Array()
		gain.resize(768)
		for v in 256:
			var lit := v*v/65025.*spans[i]
			gain[v] = lit*w.r
			gain[256+v] = lit*w.g
			gain[512+v] = lit*w.b
		gains.append(gain)
	var dim := PackedFloat32Array()
	# 가게 뒤와 빈터는 제 하늘을 그대로 받는다.
	var street := 1.-smoothstep(5.,7.,absf((z+.5)*SIZE.z/CELLS.z-11.25))
	for x in CELLS.x:
		dim.append(lerpf(1.,DEEP.z,street*smoothstep(DEEP.x,DEEP.y,(x+.5)*SIZE.x/CELLS.x-40.)))
	var one := PackedFloat32Array()
	var two := PackedFloat32Array()
	one.resize(CELLS.x*CELLS.y*4)
	two.resize(CELLS.x*CELLS.y*4)
	var side := minf(z+.5,CELLS.z-z-.5)*SIZE.z/CELLS.z/2.5
	for y in CELLS.y:
		var high := minf(side,(CELLS.y-y-.5)*SIZE.y/CELLS.y)
		for x in CELLS.x:
			var from := ((z*CELLS.y+y)*CELLS.x+x)*GROUPS*6
			var r := 0.
			var g := 0.
			var b := 0.
			var way := Vector3.ZERO
			for n in use.size():
				var k := from+use[n]*6
				var gain := gains[n]
				# 형광등(2)의 빛은 안쪽에서도 그대로다.
				var part := 1. if use[n]==2 else dim[x]
				var r1 := gain[raw[k]]*part
				var g1 := gain[256+raw[k+1]]*part
				var b1 := gain[512+raw[k+2]]*part
				r += r1
				g += g1
				b += b1
				way += Vector3(raw[k+3]-128,raw[k+4]-128,raw[k+5]-128)*(r1+g1+b1)
			var at := (y*CELLS.x+x)*4
			one[at] = r
			one[at+1] = g
			one[at+2] = b
			# 둘레로 갈수록 하늘빛 지도에 자리를 내준다.
			one[at+3] = smoothstep(0.,1.,minf(high,minf(x+.5,CELLS.x-x-.5)*SIZE.x/CELLS.x/3.))
			way /= maxf(1e-5,(r+g+b)*127.)
			two[at] = way.x
			two[at+1] = way.y
			two[at+2] = way.z
	var pair := [Image.create_from_data(CELLS.x,CELLS.y,false,Image.FORMAT_RGBAF,one.to_byte_array()),
		Image.create_from_data(CELLS.x,CELLS.y,false,Image.FORMAT_RGBAF,two.to_byte_array())]
	pair[0].convert(Image.FORMAT_RGBAH)
	pair[1].convert(Image.FORMAT_RGBAH)
	sheets[z] = pair

func settle(finish: HareFinish) -> void:
	WorkerThreadPool.wait_for_group_task_completion(job)
	job = -1
	var a: Array[Image] = []
	var b: Array[Image] = []
	for pair: Array in sheets:
		a.append(pair[0])
		b.append(pair[1])
	if made:
		light.update(a)
		lean.update(b)
		return
	light.create(Image.FORMAT_RGBAH,CELLS.x,CELLS.y,CELLS.z,false,a)
	lean.create(Image.FORMAT_RGBAH,CELLS.x,CELLS.y,CELLS.z,false,b)
	made = true
	var turn := Projection(frame(town).affine_inverse())
	for mat: ShaderMaterial in finish.coated:
		mat.set_shader_parameter("fb_light",light)
		mat.set_shader_parameter("fb_lean",lean)
		mat.set_shader_parameter("fb_frame",turn)
		mat.set_shader_parameter("fb_on",POWER)
