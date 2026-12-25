extends SceneTree
## 실행: Godot --headless --path game --script res://tests/CheckSound.gd
## 바람과 비 소리가 날씨와 듣는 자리에 맞게 커지고 작아지는지 본다.
## --record 폴더 번호 를 붙이면 검사 대신 SCENES의 그 장면을 wav로 적는다(사람이 들어 볼 견본).
class Above extends RefCounted:
	signal struck(at: Vector3,far: float,power: float)

class Stage extends Node3D:
	var preview := false
	var rooms: Stand
	var weather := HareWeather.new()
	var camera := Camera3D.new()
	var sky := Above.new()

class Stand extends RefCounted:
	var place := ""
	func inside() -> bool:
		return place!=""

# 이름, 날씨, 방, 지붕 밑인지, 길이(초), 비의 세기, 날씨가 흐른 때(초)
const SCENES := [
	["1_clear","clear","",false,14.,0.,0.],
	["2_drizzle","drizzle","",false,12.,.12,0.],
	["3_downpour","baiu","",false,14.,.95,0.],
	["4_eaves","baiu","",true,12.,.7,0.],
	["5_gym","typhoon","gym",false,12.,.9,0.],
	["6_typhoon","typhoon","",false,20.,.85,0.],
	["7_after","after","",true,12.,0.,0.],
	["8_storm_behind","typhoon","",false,20.,.45,600.],
	["9_storm_eaves","typhoon","",true,20.,.7,0.],
]
const EAR := Vector3(0,8,0)
const OPEN := {"cover":0.,"eaves":0.,"shade":0.}
const ROOFED := {"cover":1.,"eaves":1.,"shade":0.}
var failed := false
var stage := Stage.new()
var sound := HareWeatherSound.new()

func _initialize() -> void:
	call_deferred("check")

func require(ok: bool,description: String) -> void:
	if not ok:
		push_error("[sound] 실패: "+description)
		failed = true

func check() -> void:
	set_up()
	var args := OS.get_cmdline_user_args()
	var i := args.find("--record")
	if i>=0 and i+2<args.size():
		await record(args[i+1],SCENES[int(args[i+2])])
		quit()
		return
	files()
	levels()
	places()
	await playing()
	if not failed:
		print("[sound] 바람과 비 소리 ",HareWeatherSound.BEDS.size(),"가지 통과")
	quit(1 if failed else 0)

func set_up() -> void:
	stage.rooms = Stand.new()
	root.add_child(stage)
	stage.add_child(stage.camera)
	stage.camera.position = EAR
	stage.camera.current = true
	stage.add_child(stage.weather)
	stage.weather.build(stage)
	stage.weather.start("clear")
	stage.add_child(sound)
	sound.build(stage)

func files() -> void:
	for file: String in HareWeatherSound.BEDS:
		var clip: AudioStream = sound.beds[file].stream
		require(clip!=null and clip.get_length()>10.,"파일을 읽지 못함 "+file)

func levels() -> void:
	var calm := HareWeatherSound.mix(1.,1.,0.,0.,0.,OPEN)
	var breeze := HareWeatherSound.mix(3.,3.,0.,0.,0.,OPEN)
	var gale := HareWeatherSound.mix(14.,9.,1.,1.,1.,OPEN)
	for key: String in ["gale","leaves"]:
		require(calm[key]+6.<breeze[key] and breeze[key]+6.<gale[key],"바람이 세져도 커지지 않음 "+key)
	require(breeze.whistle<=HareWeatherSound.SILENT and gale.whistle>-30.,"틈바람은 센 바람에서만 들려야 함")
	require(breeze.rain_light<=HareWeatherSound.SILENT and breeze.rain_heavy<=HareWeatherSound.SILENT,"맑은 날 빗소리")
	var last := -99.
	for pour: float in [.05,.2,.4,.6,.8,1.]:
		var db := HareWeatherSound.mix(2.,2.,pour,1.,1.,OPEN)
		# 두 빗소리를 더한 크기. rain_light 파일이 6dB 작다.
		var both := linear_to_db(sqrt(db_to_linear(2.*(db.rain_light-6.))+db_to_linear(2.*db.rain_heavy)))
		require(both>last,"비가 세져도 커지지 않음 %.2f"%pour)
		last = both
	# 같은 비라도 태풍은 장마와 뚜렷이 달라야 한다.
	var rainy := HareWeatherSound.mix(2.4,2.4,.7,1.,1.,ROOFED)
	var surge := HareWeatherSound.mix(13.,9.,.7,1.,1.,ROOFED)
	var lull := HareWeatherSound.mix(4.,9.,.7,1.,1.,ROOFED)
	require(rainy.rumble<=HareWeatherSound.SILENT and surge.rumble>-12.,"돌풍의 낮은 울림")
	require(surge.roof>rainy.roof+6. and surge.roof>lull.roof+4.,"태풍의 지붕 소리")
	require(surge.gale>lull.gale+18. and surge.whistle>lull.whistle+20.,"밀려왔다 빠지는 폭")
	var open := HareWeatherSound.mix(3.,3.,.6,1.,1.,OPEN)
	var under := HareWeatherSound.mix(3.,3.,.6,1.,1.,ROOFED)
	require(under.rain_heavy<open.rain_heavy-3. and under.roof>open.roof+10.,"지붕 밑 빗소리")
	# 지붕의 재질마다 제 소리만 난다. 옆 지붕은 작게 들린다.
	for i in 3:
		var skin := [0.,0.,0.]
		skin[i] = 1.
		var roofed := HareWeatherSound.mix(2.,2.,.6,1.,1.,ROOFED.merged({"over":skin}))
		var beside := HareWeatherSound.mix(2.,2.,.6,1.,1.,OPEN.merged({"by":skin}))
		for j in 3:
			var name: String = HareWeatherSound.DRUMS[j]
			require(roofed[name]>-20. if i==j else roofed[name]<=HareWeatherSound.SILENT,"지붕의 재질 "+name)
			require(i!=j or (beside[name]>-32. and beside[name]<roofed[name]-6.),"옆 지붕의 소리 "+name)
	var shaded := HareWeatherSound.mix(2.,2.,.6,1.,1.,OPEN.merged({"leaf":1.}))
	require(open.canopy<=HareWeatherSound.SILENT and shaded.canopy>-10. and shaded.rain_heavy<open.rain_heavy-3.,"나무 밑의 빗소리")
	var dripping := HareWeatherSound.mix(2.,2.,0.,0.,.62,ROOFED)
	var dry := HareWeatherSound.mix(2.,2.,0.,0.,0.,ROOFED)
	require(dripping.drops>-20. and dry.drops<=HareWeatherSound.SILENT,"비 갠 뒤 처마 물방울")
	for key: String in HareWeatherSound.ROOMS:
		var room := HareWeatherSound.mix(3.,3.,.6,1.,1.,OPEN,HareWeatherSound.ROOMS[key])
		require(room.rain_heavy<open.rain_heavy-10. and room.gale<open.gale-10. and maxf(room.roof,maxf(room.tile,room.tin))>-50.,"실내가 막히지 않음 "+key)
	for key: String in HareRooms.PLACES:
		require(HareWeatherSound.ROOMS.has(key) and HareWeatherSound.ECHOES.has(key),"방의 소리 값 누락 "+key)

## 처마 밑, 담 뒤, 트인 자리를 지붕 높이 지도에서 알아보는지
func places() -> void:
	# 64m를 12.5cm 칸으로. 서쪽에 높이 12m 지붕, 북쪽 6m 앞에 높이 14m 담
	var map := Image.create(512,512,false,Image.FORMAT_RH)
	map.fill(Color(16.+6.4,0,0))
	map.fill_rect(Rect2i(176,240,72,32),Color(16.+12.,0,0))
	map.fill_rect(Rect2i(150,200,212,8),Color(16.+14.,0,0))
	sound.set_cover(map,Vector4(-32,-32,1./64.,0))
	var under := sound.survey(Vector3(-5,8,0),Vector2(1,0))
	var edge := sound.survey(Vector3(.6,8,0),Vector2(1,0))
	var open := sound.survey(Vector3(20,8,20),Vector2(1,0))
	require(under.cover>.9 and under.shade<.1,"지붕 밑을 모름 "+str(under))
	require(edge.cover<.1 and edge.eaves>.2,"처마 앞을 모름 "+str(edge))
	require(open.cover==0. and open.eaves==0. and open.shade==0.,"트인 자리를 모름 "+str(open))
	var lee := sound.survey(Vector3(1.6,8,0),Vector2(0,1))
	var bare := sound.survey(Vector3(1.6,8,0),Vector2(0,-1))
	require(lee.shade>.5 and bare.shade<.1,"담 뒤의 바람 "+str(lee)+str(bare))
	# 재질: 서쪽 지붕은 기와, 북쪽 담은 양철
	var skins := Image.create(256,256,false,Image.FORMAT_RGH)
	skins.fill(Color(0,4,0))
	skins.fill_rect(Rect2i(88,120,36,16),Color(0,2,0))
	skins.fill_rect(Rect2i(75,100,106,4),Color(0,3,0))
	sound.skins = skins
	var clay := sound.survey(Vector3(-5,8,0),Vector2(1,0))
	var metal := sound.survey(Vector3(1.6,8,-4),Vector2(1,0))
	require(clay.over[1]>.9 and clay.over[2]==0.,"기와 지붕을 모름 "+str(clay))
	require(metal.by[2]>.05 and metal.over[2]==0.,"옆의 양철을 모름 "+str(metal))
	sound.skins = null
	sound.crowns = PackedVector4Array([Vector4(20,4,20,6)])
	require(sound.survey(Vector3(21,8,20),Vector2(1,0)).leaf>.9 and sound.survey(Vector3(20,8,27),Vector2(1,0)).leaf==0.,"나무 밑을 모름")
	sound.crowns.clear()
	# 울림: 트인 곳은 없고, 양쪽 담 사이는 짧게, 넓은 지붕 밑은 길게
	map.fill_rect(Rect2i(300,300,24,150),Color(16.+12.,0,0))
	map.fill_rect(Rect2i(348,300,24,150),Color(16.+12.,0,0))
	map.fill_rect(Rect2i(20,320,110,110),Color(16.+12.,0,0))
	var alley := sound.survey(Vector3(10,8,14),Vector2(1,0))
	var arcade := sound.survey(Vector3(-22.6,8,14.8),Vector2(1,0))
	var dry := HareWeatherSound.echo(open)
	var short := HareWeatherSound.echo(alley)
	var long := HareWeatherSound.echo(arcade)
	require(dry[2]<.01 and short[2]>.05 and long[2]>short[2]+.05 and long[0]>short[0]+.2,"자리의 울림 "+str([dry,short,long,alley,arcade]))
	require(HareWeatherSound.echo(edge)[2]<short[2],"처마 하나는 골목만큼 울리지 않아야 함 "+str(edge))
	require(HareWeatherSound.echo(open,"gym")[2]>long[2],"체육관의 울림")
	sound.set_cover(null,Vector4.ZERO)

func let(seconds: float) -> void:
	await create_timer(seconds).timeout

## 실제로 켜서 맑음, 태풍, 실내, 갬으로 이어 간다.
func playing() -> void:
	sound.roots = PackedVector3Array([EAR+Vector3(9,-4,0),EAR+Vector3(80,-4,0)])
	sound.asked = true
	stage.sky.struck.connect(sound.struck)
	sound.feet = PackedVector3Array([EAR+Vector3(3,-1,0),EAR+Vector3(40,-1,0)])
	sound.beds_of_water = PackedVector3Array([EAR+Vector3(-2,-1.4,0),EAR+Vector3(-30,-1,0)])
	await let(1.)
	require(sound.brooks.all(func(t: Node) -> bool: return not t.playing),"마른 도랑에서 물소리가 남")
	require(sound.beds.gale.playing and not sound.beds.rain_heavy.playing,"맑은 날의 바람")
	require(sound.trees.filter(func(t: Node) -> bool: return t.playing).size()==1,"가까운 나무 한 그루만 울어야 함")
	stage.weather.steady_pour = true
	stage.weather.pour = .9
	stage.weather.start("typhoon")
	sound.falling = true
	await let(5.)
	var open: float = sound.beds.rain_heavy.volume_db
	require(sound.beds.rain_heavy.playing and open>-14.,"퍼붓는 빗소리")
	require(sound.drains.filter(func(t: Node) -> bool: return t.playing).size()==1,"가까운 홈통 하나에서만 물이 쏟아져야 함")
	require(sound.brooks.filter(func(t: Node) -> bool: return t.playing).size()==1,"가까운 도랑에서만 물소리가 나야 함")
	# 1km 밖의 번개는 3초쯤 뒤에 들린다.
	stage.sky.struck.emit(EAR+Vector3(1000,400,0),1000.,1.)
	await let(2.)
	require(not sound.claps[0].playing and sound.coming.size()==1,"천둥이 번개와 함께 울림")
	await let(1.5)
	require(sound.claps[0].playing and sound.coming.is_empty(),"천둥이 울리지 않음")
	require(HareWeatherSound.roar(1000.,1.)>HareWeatherSound.roar(5000.,1.)+10.,"먼 천둥의 크기")
	stage.rooms.place = "gym"
	await let(2.)
	require(sound.ring[2]>.25 and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Place"),0),"체육관에서 울리지 않음")
	require(sound.cutoff<700. and sound.beds.rain_heavy.volume_db<open-10.,"방 안에서 막히는 소리")
	stage.rooms.place = ""
	sound.falling = false
	stage.weather.start("after")
	await let(5.)
	require(not sound.beds.rain_heavy.playing and sound.cutoff>20000.,"비가 그치고 밖으로 나온 뒤")
	require(sound.ring[2]<.01,"트인 곳에서 울림이 남음")

func record(folder: String,scene: Array) -> void:
	var taker := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,taker)
	var sky := stage.weather
	sky.started = false
	sky.start(scene[1])
	sky.since = scene[6]
	sky.settle()
	sky.steady_pour = true
	sky.pour = scene[5]
	sound.falling = sky.raining()
	sound.rain = 1. if sound.falling else 0.
	stage.rooms.place = scene[2]
	sound.roots = PackedVector3Array([EAR+Vector3(9,-4,-6),EAR+Vector3(-22,-4,-12)])
	sound.asked = true
	var map := Image.create(64,64,false,Image.FORMAT_RH)
	map.fill(Color(16.+(12. if scene[3] else 6.4),0,0))
	sound.set_cover(map,Vector4(-32,-32,1./64.,0))
	await let(2.5)
	taker.set_recording_active(true)
	await let(scene[4])
	taker.set_recording_active(false)
	taker.get_recording().save_to_wav(folder.path_join(scene[0]+".wav"))
