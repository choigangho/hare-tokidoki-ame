extends SceneTree
# 비탈을 걸은 길과 시각을 주면 그동안의 소리를 wav 하나로 뽑는다. 창도 그래픽카드도 쓰지 않는다. 걸은 시간만큼 걸린다(켜는 데 1분쯤 더).
#   godot --headless --path game --script ../tools/pixel/quiet_hear.gd -- --quiet --only=Tea --no-frames --no-folk --hear=받을.wav 길
# 길은 하나만 고른다
#   --way=x,z/x,z/…            그 점들을 이어 초마다 1.2 m 로 걷는다. 점에 초를 더해 x,z,초 로 적으면 그때 그 점을 지난다(같은 점을 두 번 적으면 서 있는다)
#   --cam=파일.json --fps=30   영상에 쓴 카메라: 한 장에 하나씩 [x,y,z,좌우각(라디안)]. y 는 눈높이
#   --path=파일.txt           걷는 영상의 길(tools/pixel/paths). 한 줄이 0.25초(--every=)이고 눈 x,y,z, 보는 점 x,y,z. 발소리는 눈높이의 흔들림에 맞춘다
#   --place=처음초,끝초        --quiet-film 이 걷는 길(Quiet.gd 의 WALK)
# 곁들이는 것: --clock=20 첫 장의 마을 시각(--quiet-film 은 20), --face=도 걷는 쪽 대신 늘 볼 쪽, --gain=8 마지막 크기(dB), --notes 무엇이 언제 났는지 적는다
const LEAD := 2.5      # 앞에서 미리 틀어 두고 버리는 초
const AHEAD := .09     # 소리는 시킨 지 이만큼 뒤에 녹음된다. 그만큼 앞당겨 걷는다
var ways: Array = []      # [초, x, z, 눈높이 또는 NAN, 각 또는 NAN]
var town: Control

func arg(k: String,other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+k+"="): return a.substr(k.length()+3)
	return other

func stop(why: String,bad := 1) -> void:
	print(why)
	quit(bad)

func read_way() -> void:
	if arg("way"):
		var t := 0.
		for s: String in arg("way").split("/",false):
			var k := s.split_floats(",")
			if ways: t += Vector2(k[0]-ways[-1][1],k[1]-ways[-1][2]).length()/1.2
			if k.size()>2: t = k[2]
			ways.append([t,k[0],k[1],NAN,NAN])
	elif arg("path"):
		for line: String in FileAccess.get_file_as_string(arg("path")).split("\n",false):
			var k := line.split_floats(",")
			if k.size()>5: ways.append([ways.size()*float(arg("every",".25")),k[0],k[2],k[1],atan2(k[0]-k[3],k[2]-k[5])])
	elif arg("cam"):
		var rate := float(arg("fps","30"))
		var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(arg("cam")))
		if all is Array:
			for i in all.size(): ways.append([i/rate,all[i][0],all[i][2],all[i][1],all[i][3]])

func at(t: float) -> void:
	if arg("place"):
		town.quiet.place(float(arg("place").split(",")[0])+t)
		return
	var i := 0
	while i<ways.size()-2 and t>ways[i+1][0]: i += 1
	var a: Array = ways[i]
	var b: Array = ways[mini(i+1,ways.size()-1)]
	var u := clampf((t-a[0])/maxf(b[0]-a[0],.0001),0.,1.)
	var p := Vector3(lerpf(a[1],b[1],u),0.,lerpf(a[2],b[2],u))
	if is_nan(a[3]):
		var h: float = town.village.height(p)
		if town.quiet.walk:
			var y: float = town.quiet.walk.height(p)
			if not is_nan(y): h = y
		p.y = h+1.6 if is_finite(h) else town.eye.position.y
	else: p.y = lerpf(a[3],b[3],u)
	town.eye.position = p
	if arg("face"): town.eye.rotation = Vector3(0.,deg_to_rad(float(arg("face"))),0.)
	elif not is_nan(a[4]): town.eye.rotation = Vector3(0.,lerp_angle(a[4],b[4],u),0.)
	elif Vector2(b[1]-a[1],b[2]-a[2]).length()>.01:
		var turn := lerp_angle(town.eye.rotation.y,atan2(a[1]-b[1],a[2]-b[2]),.06)
		town.eye.rotation = Vector3(0.,turn,0.)

func _init() -> void:
	read_way()
	var long := 0.
	if arg("place"): long = float(arg("place").split(",")[1])-float(arg("place").split(",")[0])
	elif ways: long = ways[-1][0]
	if not arg("hear") or long<=0.:
		stop("--hear=받을.wav 와 길(--way, --path, --cam, --place 가운데 하나)이 있어야 한다")
		return
	town = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	if not town.quiet or not town.quiet.sound:
		stop("소리가 켜지지 않았다. --quiet 를 붙였는지 본다")
		return
	town.stop = true      # 그림은 멈추고 시계는 내가 돌린다
	var sound: Node3D = town.quiet.sound
	sound.set_process(false)
	sound.even = arg("path")!=""
	sound.noting = "--notes" in OS.get_cmdline_user_args()
	var tape := AudioEffectCapture.new()
	tape.buffer_length = 4.
	AudioServer.add_bus_effect(0,tape)
	Engine.max_fps = 120
	var first := float(arg("clock","20"))+(float(arg("place").split(",")[0]) if arg("place") else 0.)
	var rate := AudioServer.get_mix_rate()
	var got := PackedVector2Array()
	var need := int((LEAD+long)*rate)
	at(0.)
	for i in 90: at(0.)      # 보는 쪽이 자리 잡게
	while got.size()<need:      # 받은 소리의 길이가 곧 시각이다. 그래서 그림과 어긋나지 않는다
		var n := tape.get_frames_available()
		if n: got.append_array(tape.get_buffer(n))
		var t := got.size()/rate-LEAD+AHEAD
		at(maxf(t,0.))
		if town.quiet.life: town.quiet.life.tick(first+t)
		town.clock = first+t
		sound.tick(first+t)
		await process_frame
	if tape.get_discarded_frames(): print("소리 %d 조각을 놓쳤다. 다시 뽑는다"%tape.get_discarded_frames())
	save(got.slice(int(LEAD*rate),need),int(rate),db_to_linear(float(arg("gain","8"))))
	for k: Array in sound.notes: if k[0]>=first: print("난 소리 %6.2f초 %s %.1fm %+.0fdB"%[k[0]-first,k[1],k[2],k[3]])
	OS.kill(OS.get_process_id())

func save(all: PackedVector2Array,rate: int,gain: float) -> void:
	var out := PackedByteArray()
	out.resize(all.size()*4)
	var top := 0.
	var sum := 0.
	for i in all.size():
		var v := all[i]*gain
		top = maxf(top,maxf(absf(v.x),absf(v.y)))
		sum += v.length_squared()*.5
		out.encode_s16(i*4,clampi(roundi(v.x*32767.),-32768,32767))
		out.encode_s16(i*4+2,clampi(roundi(v.y*32767.),-32768,32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = true
	wav.data = out
	var bad := wav.save_to_wav(arg("hear"))
	print("%s %.2f초 가장 큰 데 %.1fdB 평균 %.1fdB%s"%["저장함" if bad==OK else "저장 못 함",all.size()/float(rate),linear_to_db(maxf(top,.00001)),linear_to_db(maxf(sqrt(sum/maxi(all.size(),1)),.00001))," 넘쳐서 깨졌다. --gain 을 낮춘다" if top>1. else ""])
