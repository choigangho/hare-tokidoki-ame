class_name HareStoryFilm extends Node3D
## 조작하지 않는 장면을 트는 틀. 게임 안에서 바로 그리므로 인물, 차, 길을 놀이 장면과 함께 쓰고 대사도 나중에 갈아 끼운다.
## 장면마다 이것을 물려받아 shots, cues, act(때)를 채운다. 끝나거나 건너뛰면 finished 를 알린다.
##     godot --path game res://story/scenes/parking/Parking.tscn                 처음부터 보기(Enter·패드 A 를 길게 누르면 건너뛰기)
##     ... -- --at 31.5 --keep /tmp/a.jpg                                       그 순간 한 장
##     ... -- --frames /tmp/폴더 --from 0 --to 12 --fps 24                       장마다 그림으로(나눠서 함께 돌릴 수 있다)
signal finished
## [시작, 카메라 함수(때, 진행 0~1) -> {eye, to, fov, focus, roll, shake, up}]
var shots: Array = []
var length := 10.
## [때, 소리 파일이나 소리 창고의 이름, 크기 dB, 자리(없으면 화면 전체)]
var cues: Array = []
## 대사. lines.json 의 [{from, to, who, text, voice}]
var lines: Array = []
var now := 0.
var camera := Camera3D.new()
var lens := CameraAttributesPractical.new()
var words := Label.new()
var black := ColorRect.new()
var bars: Array[ColorRect] = []
var skip := 0.
var made := false
var over := false
var hum := HareStoryMurmur.new()
var heard := -1

func _ready() -> void:
	camera.near = .03
	camera.far = 400.
	camera.attributes = lens
	HareStoryRetro.of(self)
	add_child(hum)
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.modulate.a = 0.
	layer.add_child(black)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		layer.add_child(bar)
		bars.append(bar)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(words)
	build_ahead()
	arrange()
	get_viewport().size_changed.connect(arrange)
	made = true
	var orders := OS.get_cmdline_user_args()
	if orders.has("--frames"):
		set_process(false)
		record(orders)
	elif orders.has("--keep"):
		set_process(false)
		keep(orders)

## 이어 할 때는 앞 장면을 보는 동안 다른 스레드에서 불린다(docs/work/STORY.md 의 「기다림 없이 넘기기」).
var staged := false
func build_ahead() -> void:
	if not staged:
		staged = true
		set_stage()

## 장면마다: 무대와 배우를 세우고 shots, cues, lines 를 채운다. global_ 자리, get_tree(), look_at 을 쓰지 않는다.
func set_stage() -> void:
	pass

## 장면마다: 그 순간의 모습으로 맞춘다.
func act(_t: float) -> void:
	pass

func read_lines(path: String) -> void:
	lines = JSON.parse_string(FileAccess.get_file_as_string(path))

func arrange() -> void:
	var s := get_viewport().get_visible_rect().size
	var h := maxf((s.y-s.x/2.2)*.5,0.)
	bars[0].size = Vector2(s.x,h)
	bars[1].size = Vector2(s.x,h)
	bars[1].position = Vector2(0,s.y-h)
	words.size = Vector2(s.x,s.y*.09)
	words.position = Vector2(0,s.y-h-s.y*.115)
	words.add_theme_font_size_override("font_size",maxi(12,roundi(s.y*.040)))
	words.add_theme_color_override("font_color",Color(.94,.93,.90))
	words.add_theme_color_override("font_shadow_color",Color(0,0,0,.85))
	words.add_theme_constant_override("shadow_offset_y",maxi(1,roundi(s.y*.002)))
	words.add_theme_constant_override("shadow_outline_size",maxi(2,roundi(s.y*.008)))

func show_at(t: float) -> void:
	act(t)
	var i := 0
	for k in shots.size():
		if shots[k][0]<=t:
			i = k
	var from: float = shots[i][0]
	var to: float = shots[i+1][0] if i+1<shots.size() else length
	var view: Dictionary = shots[i][1].call(t,(t-from)/(to-from))
	var eye: Vector3 = view.eye
	var goal: Vector3 = view.to
	# 손으로 든 카메라의 느린 흔들림
	var much: float = view.get("shake",.5)
	var drift := Vector3(sin(t*1.31)+.5*sin(t*2.7+1.),sin(t*1.07+2.)+.5*sin(t*2.3),0)*.0045*much
	var gap := eye.distance_to(goal)
	# 누워서 보는 눈은 정수리 쪽(up)이 위다.
	camera.look_at_from_position(eye+drift*.6,goal+camera.basis*drift*gap*.6,view.get("up",Vector3.UP))
	camera.rotate_object_local(Vector3.BACK,deg_to_rad(view.get("roll",0.)+sin(t*.8)*.12*much))
	camera.fov = view.get("fov",40.)
	var focus: float = view.get("focus",gap)
	var blur: float = view.get("blur",.05)
	lens.dof_blur_amount = blur
	lens.dof_blur_far_enabled = blur>0.
	lens.dof_blur_far_distance = focus*1.12+.15
	lens.dof_blur_far_transition = focus*1.6+.4
	lens.dof_blur_near_enabled = blur>0. and focus>.8
	lens.dof_blur_near_distance = focus*.72
	lens.dof_blur_near_transition = focus*.45
	black.modulate.a = view.get("dark",0.)
	words.text = ""
	for one: Dictionary in lines:
		if t>=one.from and t<one.to:
			words.text = one.text

func speaking(who: String,t: float) -> float:
	for one: Dictionary in lines:
		if one.who==who and t>=one.from and t<one.to-.25:
			return clampf(.10+.17*sin(t*17.)*sin(t*7.3+1.)+.08*sin(t*29.),0.,.32)
	return 0.

func play(row: Array) -> void:
	# 옛 발소리 파일을 적은 것은 새 녹음으로 낸다.
	var path := str(row[1])
	var stream: AudioStream
	var db := float(row[2])
	if path.contains("sfx/step_"):
		var foot := "step_mat" if path.contains("tatami") else "step_wood" if path.contains("wood") else "step_concrete"
		stream = HareStoryBank.pick(foot)
		db += HareStoryBank.gain(foot)+3.
	elif not path.begins_with("res://"):
		# 소리 창고의 이름만 적은 것(docs/work/STORY_SOUND.md)
		stream = HareStoryBank.pick(path)
		db += HareStoryBank.gain(path)
	else:
		stream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
	if not stream:
		return
	var voice: Node
	if row.size()>3:
		voice = AudioStreamPlayer3D.new()
		voice.position = row[3]
		voice.unit_size = 6.
	else:
		voice = AudioStreamPlayer.new()
	voice.set("stream",stream)
	voice.set("volume_db",db)
	add_child(voice)
	voice.connect("finished",voice.queue_free)
	voice.call("play")

func _process(delta: float) -> void:
	if over:
		return
	var before := now
	now = minf(now+delta,length)
	for row: Array in cues:
		if row[0]>=before and row[0]<now or before==0. and row[0]==0.:
			play(row)
	mumble()
	show_at(now)
	skip = skip+delta if Input.is_key_pressed(KEY_ENTER) or Input.is_joy_button_pressed(0,JOY_BUTTON_A) else 0.
	if now>=length or skip>.8:
		over = true
		done()
		if get_tree().current_scene==self:
			get_tree().quit()

## 끝났음을 알린다. 갈리는 장면은 여기서 finished 에 말을 붙인다.
func done() -> void:
	finished.emit()

## 대사가 바뀌는 순간 말하는 사람의 웅얼거림을 튼다.
func mumble() -> void:
	for i in lines.size():
		var one: Dictionary = lines[i]
		if now>=one.from and now<one.to and heard!=i:
			heard = i
			if one.get("who","")!="":
				hum.talk(one.text,one.who,minf((one.to-one.from)*.8,one.text.length()*.075))

func order(orders: PackedStringArray,key: String,none: String) -> String:
	var i := orders.find(key)
	return orders[i+1] if i>=0 else none

func settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

func keep(orders: PackedStringArray) -> void:
	# 여러 순간은 쉼표로 적는다. 파일 이름 뒤에 때가 붙는다.
	var file := order(orders,"--keep","/tmp/film.jpg")
	for at in order(orders,"--at","0").split(","):
		show_at(float(at))
		await settle(5)
		get_viewport().get_texture().get_image().save_jpg(file.get_basename()+"_"+at+".jpg",.92)
	get_tree().quit()

func record(orders: PackedStringArray) -> void:
	var folder := order(orders,"--frames","/tmp/film")
	var fps := float(order(orders,"--fps","24"))
	var from := roundi(float(order(orders,"--from","0"))*fps)
	var to := roundi(float(order(orders,"--to",str(length)))*fps)
	DirAccess.make_dir_recursive_absolute(folder)
	show_at(from/fps)
	await settle(6)
	for i in range(from,to):
		show_at(i/fps)
		await settle(1)
		get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [folder,i],.93)
	get_tree().quit()
