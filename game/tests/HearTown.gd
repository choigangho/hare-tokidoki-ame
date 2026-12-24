extends SceneTree
## 실제 마을에서 자리마다 들리는 소리를 wav로 적는다. 지붕 높이 지도를 찍어야 하므로 그림을 그리는 환경에서 켠다.
## 맥: python3 tools/agent/render.py --script res://tests/HearTown.gd -- --hear 폴더 [--weather baiu --pour 0.7]
## 트인 길, 담 뒤, 처마 앞, 지붕 밑을 마을 길에서 스스로 골라 8초씩 적고, 체육관과 가게 안도 적는다.
const SPOTS := ["open","lee","eaves","roof"]
const LONG := 8.
var town: Node3D
var folder := ""

func _initialize() -> void:
	call_deferred("run")

func let(seconds: float) -> void:
	await create_timer(seconds).timeout

func run() -> void:
	folder = HareWeather.option("--hear")
	if folder=="" or not DirAccess.dir_exists_absolute(folder):
		push_error("[hear] --hear 뒤에 있는 폴더를 적으세요")
		quit(1)
		return
	# 호환 렌더러는 지붕 높이를 다르게 적어 마을이 모두 덮인 것으로 나온다.
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		push_error("[hear] Mobile이나 Forward+ 렌더러로 켜세요")
		quit(1)
		return
	town = load("res://main.tscn").instantiate()
	root.add_child(town)
	if not town.fresh_look:
		town.toggle_look()
	# 모습을 켜면서 날씨가 옛 번호로 돌아갈 수 있어 이름으로 다시 정한다.
	var kind := HareWeather.option("--weather")
	town.set_weather(kind if HareWeather.KINDS.has(kind) else "baiu")
	var sound: HareWeatherSound = town.fresh_look.air.sound
	# 지붕 지도는 따로 그리므로 본 화면은 그리지 않아도 된다.
	root.disable_3d = true
	for i in 600:
		if sound.roofs:
			break
		await process_frame
	if not sound.roofs:
		push_error("[hear] 지붕 높이 지도를 찍지 못했습니다")
		quit(1)
		return
	var taker := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,taker)
	# 풍향이 다 돌아간 뒤의 자리를 고른다.
	town.weather.settle()
	var found := pick(sound)
	for key: String in SPOTS:
		if not found.has(key):
			print("[hear] 맞는 자리 없음 ",key)
			continue
		town.walker.eye = found[key]
		town.walker.foot_y = found[key].y-town.walker.EYE
		town.previous_eye = found[key]
		town.camera.global_position = found[key]
		await take(taker,sound,key)
	for key: String in ["gym","kiriya"]:
		if town.rooms.load_room(key):
			await take(taker,sound,key)
			town.rooms.drop_room()
	quit()

## 마을 길을 따라가며 자리의 성격이 가장 뚜렷한 곳을 고른다.
func pick(sound: HareWeatherSound) -> Dictionary:
	var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
	var best := {}
	var out := {}
	for name: String in paths:
		for p: Variant in paths[name]:
			if not (p is Array and p.size()>=2 and p[0] is float and p[1] is float):
				continue
			var h: float = town.walker.height_at(Vector2(p[0],-p[1]))
			if not is_finite(h):
				continue
			var ear := Vector3(p[0],h+town.walker.EYE,-p[1])
			var at := sound.survey(ear,town.weather.heading)
			var fit := {"open":1.-at.cover-at.eaves-at.shade,"lee":at.shade-at.cover-at.eaves,
				"eaves":at.eaves-2.*at.cover-.3*at.shade,"roof":at.cover-.3*at.shade}
			for key: String in SPOTS:
				if fit[key]>best.get(key,.45):
					best[key] = fit[key]
					out[key] = ear
	return out

func take(taker: AudioEffectRecord,sound: HareWeatherSound,key: String) -> void:
	await let(2.5)
	taker.set_recording_active(true)
	await let(LONG)
	taker.set_recording_active(false)
	taker.get_recording().save_to_wav(folder.path_join(key+".wav"))
	var db := {}
	for file: String in sound.beds:
		db[file] = snappedf(sound.beds[file].volume_db,.1)
	print("[hear] ",key," ",town.camera.global_position.snappedf(.1)," ",sound.place," ",db)
