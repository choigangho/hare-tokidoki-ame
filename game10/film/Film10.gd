class_name Film10
extends Node3D
## 방공호 단편 영화(게임 밖 브랜치). 마을(Main.tscn)을 띄운 뒤 감독을 멈추고 이 노드가 순서를 진행함.
## 콘티: https://claude.ai/artifact/Y4MjYgB9hcdgsA9CS3VSMP · 숫자 표: game10/film/bunker_film.json
##   플레이판:  godot --path . res://game10/film/Bunker10.tscn
##   영상판:    godot --path . res://game10/film/Bunker10.tscn -- --film
##   녹화:      godot --path . --write-movie /tmp/bunker.avi --fixed-fps 30 res://game10/film/Bunker10.tscn -- --film --quit-end
##   시험:      -- --from=bunker (방공호 문 앞부터) / --from=sob (뒤적이기 끝부터) / --shots=/tmp/film (주요 순간 사진)
## 방공호 표식은 interiors_out.json 의 "bunker"(door·switch·torch_hook·shelf·shiori·box) 가 있으면 그걸, 없으면 표의 bunker_fallback.

const CFG := "res://game10/film/bunker_film.json"

var cfg: Dictionary = {}
var film := false              # true = 시선·걸음 자동(영상)
var from := ""
var quit_end := false
var shots_dir := ""
var main: Node
var director: Director10
var player: Player10
var sound: Sound10
var overlay: FilmOverlay10
var torch: FilmTorch10
var shiori: FilmShiori10
var mk := {}                   # 방공호 표식 이름 → Vector3(Godot)
var clock := 0.0

# 시선(영상판): 목표 yaw·pitch 로 부드럽게
var look_on := false
var look_yaw := 0.0
var look_pitch := 0.0
var look_point = null          # Vector3 이면 그 점을 봄
var look_rate := 3.0
var look_follow_path := false
# 떨림
var tremor := 0.0
var _tn := FastNoiseLite.new()
var _tt := 0.0
var sob_t := -1.0
var sob_env: Array = []
var fluo: OmniLight3D
var box: Node3D
var spot_mark: MeshInstance3D
var rattle: AudioStreamPlayer
var press_scene: AudioStreamPlayer
var set_: FilmSet10                # 임시 방공호 세트(방공호 건물이 정해질 때까지)
const SET_AT := Vector3(111.0, -300.0, -150.0)
var line_i := 0                # 핵심 대사 후보 번호(Tab 으로 바꿈, 기본 0)


func _ready() -> void:
	process_physics_priority = 50        # 플레이어(0) 다음에 시선을 덮어씀
	var j = U.json(CFG)
	cfg = j if j is Dictionary else {}
	for a in OS.get_cmdline_user_args():
		if a == "--film": film = true
		elif a.begins_with("--from="): from = a.substr(7)
		elif a == "--quit-end": quit_end = true
		elif a.begins_with("--shots="): shots_dir = a.substr(8)
	_tn.seed = 3
	_tn.frequency = 1.0
	overlay = FilmOverlay10.new()
	add_child(overlay)
	overlay.fade(1.0, 0.0)
	main = (load("res://game10/Main.tscn") as PackedScene).instantiate()
	add_child(main)
	_start.call_deferred()


func _start() -> void:
	# 마을 다 지을 때까지(감독 begin → 장 시작) 기다림
	var waited := 0.0
	while waited < 240.0:
		var d := main.get("director") as Director10
		if d != null and d.chap >= 0: break
		await get_tree().process_frame
		waited += get_process_delta_time()
	_take_over()
	await _run()


# ------------------------------------------------------------------ 감독에게서 넘겨받기
func _take_over() -> void:
	director = main.get("director") as Director10
	player = main.get("player") as Player10
	sound = main.get_node_or_null("Sound") as Sound10
	var menus := get_tree().get_first_node_in_group("ui_menus")
	if menus and menus.has_method("_hide_title"): menus.call("_hide_title")
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if director:
		director.set_process(false)
		director.fade_a = 0.0; director.fade_to = 0.0
		director.sub_left = 0.0; director.card_left = 0.0; director.objective = ""; director.hint = ""
		director.cur_era = 2036
		var sk: Dictionary = director.skies
		for n in cfg.get("sky", []):
			if sk.has(String(n)):
				director.sky_cur = (sk[String(n)] as Dictionary).duplicate()
				director.sky_from = director.sky_cur; director.sky_to = director.sky_cur; director.sky_t = 1.0
				director.apply_sky(director.sky_cur)
				break
		director.rain = 0.0; director.rain_from = 0.0; director.rain_to = 0.0; director.rain_t = 1.0
		director.ground_wet = 0.0; director.puddle = 0.0
	# 본 게임 화면 글씨·메뉴 숨김(필름 색 층 −1 은 둠)
	for n in main.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl.layer >= 0: cl.visible = false
	for n in get_tree().get_nodes_in_group("figures"):
		(n as Node3D).visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	if Pace10.shared: Pace10.shared.set_era(2036)
	if player:
		player.frozen = false          # Main 이 얼려 둔 것(감독이 풀던 것)
		player.lock_move = false
		player.walk_speed = float(cfg.get("walk_speed", 1.25))
		player.running = false
		if player.hands: player.hands.set_sleeve("coat")
	set_ = FilmSet10.new()
	set_.position = SET_AT            # _ready 에서 표식을 전역으로 적으므로 먼저 자리부터
	add_child(set_)
	_markers()
	for k: String in set_.markers: mk[k] = set_.markers[k]          # 안쪽 표식은 세트 것
	_build_props()


func D(a) -> Vector3:          # 설계 m → Godot
	return Vector3(float(a[0]), float(a[2]), -float(a[1]))


func _markers() -> void:
	var fb: Dictionary = cfg.get("bunker_fallback", {})
	for k: String in fb:
		var v = fb[k]
		if v is Array and v.size() >= 3 and not (v[0] is Array):
			mk[k] = D(v)
		elif v is Array:
			var arr: Array = []
			for q in v: arr.append(D(q))
			mk[k] = arr
	var io = U.json(U.DATA + "interiors_out.json")
	if io is Dictionary and (io as Dictionary).has("bunker"):
		var b: Dictionary = io["bunker"]
		for k: String in b:
			var v = b[k]
			if v is Array and v.size() >= 3 and (v[0] is float or v[0] is int):
				mk[k] = D(v)
			elif v is Dictionary and (v as Dictionary).has("at"):
				mk[k] = D(v["at"])
				if (v as Dictionary).has("face"): mk[k + "_face"] = D(v["face"])
		print("[film] 방공호 표식: interiors_out.json bunker ", b.keys())
	else:
		print("[film] 방공호 표식: 임시(bunker_fallback)")


func _ground(p: Vector3, up := 1.2) -> Vector3:
	return U.ground(get_world_3d(), p, up, 4.0)


func _build_props() -> void:
	torch = FilmTorch10.new()
	add_child(torch)
	torch.visible = false
	# 방공호 형광등(안 켜짐 연출용 빛, 평소 꺼짐) + 방 자동 불빛 끔
	var sw: Vector3 = mk.get("switch", Vector3.ZERO)
	fluo = OmniLight3D.new()
	fluo.light_color = Color(0.85, 0.95, 1.0)
	fluo.omni_range = 7.0
	fluo.light_energy = 0.0
	add_child(fluo)
	var shelf: Vector3 = mk.get("shelf", sw)
	fluo.global_position = (sw + shelf) * 0.5 + Vector3.UP * 0.6
	for n in get_tree().root.find_children("*", "OmniLight3D", true, false):
		var ol := n as OmniLight3D
		if ol == fluo or ol.get_parent() is Hands10 or ol.is_ancestor_of(self): continue
		if ol.global_position.distance_to(shelf) < 14.0 and ol.global_position.y < shelf.y + 4.0:
			ol.visible = false
	# 사진부 상자(시오리 글씨)
	box = Node3D.new()
	add_child(box)
	box.global_position = _ground(mk.get("box", shelf))
	var bm := MeshInstance3D.new()
	var bb := BoxMesh.new(); bb.size = Vector3(0.46, 0.3, 0.34)
	bm.mesh = bb
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.52, 0.42, 0.3); bmat.roughness = 0.95
	bm.material_override = bmat
	bm.position.y = 0.15
	box.add_child(bm)
	var lb := Label3D.new()
	lb.text = "写真部"
	if ResourceLoader.exists("res://game10/ui/fonts/ShipporiMincho-Regular-JIS.ttf"):
		lb.font = load("res://game10/ui/fonts/ShipporiMincho-Regular-JIS.ttf")
	lb.font_size = 64; lb.pixel_size = 0.0012
	lb.modulate = Color(0.08, 0.08, 0.1)
	lb.outline_size = 0
	lb.shaded = true
	lb.position = Vector3(0, 0.301, 0)
	lb.rotation_degrees = Vector3(-90, 0, 0)
	box.add_child(lb)
	var sf: Vector3 = mk.get("shiori_face", shelf)
	var bfl := U.flat(sf - box.global_position)
	if bfl.length() > 0.01: box.rotation.y = atan2(-bfl.x, -bfl.z) + PI
	# 시오리(처음엔 숨김)
	shiori = FilmShiori10.new()
	add_child(shiori)
	shiori.global_position = _ground(mk.get("shiori", shelf))
	var fl := U.flat(sf - shiori.global_position)
	if fl.length() > 0.01: shiori.rotation.y = atan2(-fl.x, -fl.z)
	shiori.visible = false
	shiori.set_wet(bool(cfg.get("wet_hair", true)))
	var e = U.json("res://game10/film/sob_env.json")
	sob_env = e if e is Array else []
	# 사라진 자리 물 자국(마르는 중)
	spot_mark = MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(0.55, 0.42)
	spot_mark.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.05, 0.05, 0.06, 0.55); sm.roughness = 0.08
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spot_mark.material_override = sm
	add_child(spot_mark)
	spot_mark.global_position = shiori.global_position + Vector3.UP * 0.006
	spot_mark.visible = false
	# 손전등 덜그럭(떨림에 볼륨을 묶음)
	rattle = AudioStreamPlayer.new()
	for p: String in ["res://assets/audio/foley/torch_rattle.wav", "res://assets/audio/foley/torch_rattle.ogg"]:
		if ResourceLoader.exists(p):
			rattle.stream = load(p)
			if rattle.stream is AudioStreamWAV:
				var w := rattle.stream as AudioStreamWAV
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_end = int(w.get_length() * w.mix_rate)
			break
	rattle.bus = "SFX"
	rattle.volume_db = -80.0
	add_child(rattle)
	# 귀 막은 압박 장면판(흐느낌에 맞춘 19초, 음높이 흔들기 없이 그대로)
	press_scene = AudioStreamPlayer.new()
	var pp := String(cfg.get("pressure_scene", "res://assets/audio/foley/bunker_pressure_scene.wav"))
	if ResourceLoader.exists(pp): press_scene.stream = load(pp)
	press_scene.bus = "Ambient"
	add_child(press_scene)


# ------------------------------------------------------------------ 작은 도구
func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()


func _press() -> String:
	return String(cfg.get("pressure_bed", "bunker_pressure"))


## 시선이 닿는 거리: 시오리가 시선 가까이 있으면 그녀까지, 아니면 벽까지(광선)
func _aim_dist() -> float:
	var c := player.cam.global_position
	var e := player.eye_dir()
	if shiori and shiori.visible:
		var h := shiori.global_position + Vector3.UP * 0.6 - c
		if e.dot(h.normalized()) > 0.9: return clampf(h.length(), 0.6, 8.0)
	var q := PhysicsRayQueryParameters3D.create(c, c + e * 8.0)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return 4.0
	return clampf(c.distance_to(hit["position"]), 0.6, 8.0)


func _fx(n: String, vol := 1.0, at = null) -> void:
	if sound: sound.play_fx(n, vol, at)


func _voice(key: String, at = null, vol := 1.0) -> Node:
	var v: Dictionary = cfg.get("voice", {})
	var n := String(v.get(key, key))
	var dir := String(cfg.get("voice_dir", "res://game10/data/audio/voice/film/"))
	var st: AudioStream = null
	for ext: String in [".wav", ".ogg"]:
		if ResourceLoader.exists(dir + n + ext):
			st = load(dir + n + ext); break
	if st == null:
		push_warning("[film] 목소리 없음: " + n)
		return null
	vol *= dB_to(float((cfg.get("voice_db", {}) as Dictionary).get(key, 0.0)))   # 장면 믹스(키마다 dB)
	var node: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = st; p3.bus = "Voice"; p3.unit_size = 4.0; p3.max_distance = 30.0
		p3.volume_db = linear_to_db(vol)
		add_child(p3); p3.global_position = at
		node = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st; p2.bus = "Voice"; p2.volume_db = linear_to_db(vol)
		add_child(p2)
		node = p2
	node.call("play")
	node.connect("finished", node.queue_free)
	return node


func dB_to(db: float) -> float:
	return db_to_linear(db)


func _voice_len(key: String) -> float:
	var v: Dictionary = cfg.get("voice", {})
	var n := String(v.get(key, key))
	var dir := String(cfg.get("voice_dir", ""))
	for ext: String in [".wav", ".ogg"]:
		if ResourceLoader.exists(dir + n + ext):
			return (load(dir + n + ext) as AudioStream).get_length()
	return 1.5


func _bus(n: String, db: float) -> void:
	var i := AudioServer.get_bus_index(n)
	if i >= 0: AudioServer.set_bus_volume_db(i, db)


func _shot(nm: String) -> void:
	if shots_dir == "": return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(nm + ".png"))
	print("[film] 사진 ", nm, " t=", snappedf(clock, 0.1), " 몸=", player.global_position, " 세트=", set_.global_position if set_ else Vector3.ZERO, " 바닥=", player.is_on_floor())


## 시선: 점을 보게(영상판만)
func look_at_point(p: Vector3, rate := 3.0) -> void:
	look_on = film
	look_point = p
	look_rate = rate
	look_follow_path = false


func look_yp(yaw_rad: float, pitch_deg: float, rate := 3.0) -> void:
	look_on = film
	look_point = null
	look_yaw = yaw_rad
	look_pitch = deg_to_rad(pitch_deg)
	look_rate = rate


## 길 따라 걷기. 영상판 = 자동 걸음 + 가는 쪽을 봄, 플레이판 = 마지막 점 가까이 올 때까지 기다림.
func _walk(pts: Array, run := false, stop_r := 0.7) -> void:
	if pts.is_empty(): return
	var last: Vector3 = pts[pts.size() - 1]
	if not film:
		while U.dist2d(player.global_position, last) > maxf(stop_r, 1.6):
			await get_tree().process_frame
		return
	player.auto = true
	player.running = run
	look_on = true
	look_follow_path = true
	look_point = null
	var i := 0
	var t := 0.0
	while i < pts.size() and t < 90.0:
		var tgt: Vector3 = pts[i]
		player.auto_target = tgt
		var r := stop_r if i == pts.size() - 1 else 0.9
		if U.dist2d(player.global_position, tgt) < r: i += 1
		await get_tree().process_frame
		t += get_process_delta_time()
	player.auto_target = null
	player.auto = false
	look_follow_path = false


func _hands(pose: String) -> void:
	if player and player.hands: player.hands.set_pose(pose)


func _act(a: String) -> void:
	if player and player.hands: player.hands.play_action(a)


## 손전등을 오른손에(손 자세 lantern 의 랜턴은 숨기고 손전등을 손목에)
func _torch_to_hand() -> void:
	var h := player.hands
	h.set_pose("lantern")
	if h.lamp:
		h.lamp.visible = false
		var lb := h.lamp.get_parent() as Node3D
		for c in lb.get_children():
			if c is MeshInstance3D: (c as MeshInstance3D).visible = false
	torch.reparent(h.wrist_r if h.wrist_r else player.cam, false)
	torch.position = Vector3(0.06, -0.02, -0.04)
	torch.rotation = Vector3.ZERO
	torch.base_rot = Vector3.ZERO
	torch.aim = Vector3.ZERO          # _process 가 시선 끝으로 채움
	torch.visible = true


func _torch_to(p: Vector3, aim: Vector3) -> void:
	torch.reparent(self, false)
	torch.global_position = p
	torch.aim = null
	torch.look_at(aim, Vector3.UP)
	torch.base_rot = torch.rotation
	torch.visible = true


# ------------------------------------------------------------------ 순서
func _run() -> void:
	if from == "":
		await _part_key()
		await _part_walk()
	if from in ["inside", "sob"]:
		await get_tree().physics_frame
		await get_tree().physics_frame
	if from == "inside":
		_enter_set()
		overlay.fade(0.0, 1.5)
		await _wait(1.0)
	if from in ["", "bunker"]:
		await _part_door()
	if from in ["", "bunker", "inside"]:
		await _part_dark()
	await _part_sob()
	await _part_vanish()
	await _part_end()


func _part_key() -> void:
	# 1-0 검은 화면 날짜
	overlay.show_title("2036. 3. 9.", true)
	await _wait(3.5)
	overlay.show_title("2036. 3. 9.", false)
	await _wait(1.5)
	# 1-1 학교 앞, 손바닥 위 열쇠 + 소마 문자
	var s: Dictionary = cfg.get("school", {})
	player.place(_ground(D(s.get("at", [200, 30.5, 12]))))
	var lk := D(s.get("look", [200, 26, 12]))
	var dir := U.flat(lk - player.global_position)
	player.yaw = atan2(-dir.x, -dir.z)
	look_yp(player.yaw, -32.0, 8.0)
	_hands("key")
	overlay.fade(0.0, 2.0)
	await _wait(2.5)
	_fx("keys_jingle", 0.6)
	await _wait(1.5)
	var st: Array = cfg.get("soma_text", ["소마", ""])
	overlay.toast(String(st[0]), String(st[1]), 6.0)
	_fx("put_small", 0.25)
	await _shot("01_key")
	await _wait(float(s.get("hold", 11.0)) - 4.0)
	overlay.fade(1.0, 1.2)
	await _wait(1.5)
	_hands("none")


func _part_walk() -> void:
	var pts: Array = []
	for q in cfg.get("intro_path", []): pts.append(_ground(D(q)))
	if pts.is_empty(): return
	player.place(pts[0])
	var d0 := U.flat(pts[1] - pts[0]) if pts.size() > 1 else Vector3.FORWARD
	player.yaw = atan2(-d0.x, -d0.z)
	look_yaw = player.yaw
	overlay.fade(0.0, 2.0)
	if sound: sound.set_bed(_press(), 0.0, 0.1)
	var g: Dictionary = cfg.get("glance", {})
	var gi := int(g.get("at_point", -1))
	if gi > 0 and gi < pts.size():
		await _walk(pts.slice(1, gi + 1))
		if film:
			player.auto = false
			look_at_point(D(g.get("look", [104, 166, 27])), 2.0)
			await _wait(float(g.get("sec", 2.0)))
		await _walk(pts.slice(gi + 1))
	else:
		await _walk(pts.slice(1))
	await _shot("02_walk_end")


func _part_door() -> void:
	var door: Vector3 = mk.get("door", Vector3.ZERO)
	var out: Vector3 = mk.get("door_out", door)
	if from == "bunker":
		player.place(_ground(out + (out - door).normalized() * 1.5))
		var dd := U.flat(door - player.global_position)
		player.yaw = atan2(-dd.x, -dd.z)
		overlay.fade(0.0, 1.0)
	await _walk([_ground(out)], false, 0.5)
	# 1-3 철문 앞. 진동이 들릴 듯 말 듯
	look_at_point(door + Vector3.UP * 1.3, 2.0)
	if sound: sound.set_bed(_press(), float(cfg.get("pressure_door", 0.45)), 6.0)   # 문 앞: 있나 없나
	await _wait(2.5)
	look_at_point(door + Vector3.UP * 1.05 + Vector3(0.45, 0, 0), 1.5)   # 문 옆 스티커 쪽
	await _wait(2.5)
	await _shot("03_door")
	# 1-4 첫 빗방울 → 열쇠 두 번 → 녹슨 문
	if director:
		director.rain_from = 0.0; director.rain_to = 0.22; director.rain_t = 0.0; director.rain_sec = 5.0
	look_at_point(door + Vector3.UP * 1.0, 3.0)
	await _wait(2.0)
	_act("key_turn")
	await _wait(1.8)
	var dn := _door_node(door)
	_fx("bunker_door_creak", 0.9, door + Vector3.UP)
	if dn: dn.set_open(true)
	await _wait(1.6)
	var ins: Array = mk.get("inside", [])
	var pts: Array = []
	for q in ins: pts.append(_ground(q as Vector3, 0.6))
	if film:
		player.auto = true; player.auto_target = door + (door - out).normalized() * 0.8
		look_at_point(door + (door - out).normalized() * 3.0 + Vector3.UP * 1.4, 3.0)
		await _wait(1.6)
		player.auto = false; player.auto_target = null
	else:
		var tw := 0.0
		while U.dist2d(player.global_position, door) > 1.0 and tw < 120.0:
			await get_tree().process_frame
			tw += get_process_delta_time()
	# 문이 뒤에서 닫히며 빗소리 뚝(안은 임시 세트)
	overlay.fade(1.0, 0.25)
	await _wait(0.3)
	if dn: dn.set_open(false)
	_enter_set()
	_fx("bunker_door_creak", 0.55)
	overlay.fade(0.0, 1.2)
	await _wait(0.9)
	_fx("door_stuck", 0.7)


## 세트 안으로: 해·하늘빛을 끄고 깜깜하게
func _enter_set() -> void:
	player.place((mk["start"] as Vector3) + Vector3.UP * 0.05)      # 세트 바닥 = 표식 높이(막 생긴 몸은 광선에 아직 안 잡힐 수 있음)
	var ins: Array = mk.get("inside", [])
	if ins.size() > 1:
		var d := U.flat((ins[1] as Vector3) - player.global_position)
		player.yaw = atan2(-d.x, -d.z)
		look_yaw = player.yaw
	if director:
		director.rain = 0.0; director.rain_to = 0.0; director.rain_t = 1.0
		director.sun.visible = false
		director.env.background_mode = Environment.BG_COLOR
		director.env.background_color = Color.BLACK
		director.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		director.env.ambient_light_color = Color(0.5, 0.55, 0.6)
		director.env.ambient_light_energy = 0.012
		director.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		director.env.fog_enabled = false
	if sound:
		sound.set_bed(_press(), 1.0, 3.0)        # 1단계 압박(귀 막은 듯), 처음부터 깔림
		sound.room_cur = "bunker"


func _door_node(at: Vector3) -> Door10:
	var best: Door10 = null
	var bd := 4.0
	for n in get_tree().get_nodes_in_group("doors"):
		var d := n as Door10
		if d == null: continue
		var dist := d.global_position.distance_to(at)
		if dist < bd: bd = dist; best = d
	return best


func _part_dark() -> void:
	# 2-1 스위치: 딸깍, 딸깍. 형광등 한 번 희미하게 떴다 꺼짐
	var sw: Vector3 = mk.get("switch", Vector3.ZERO)
	look_at_point(sw, 3.0)
	await _wait(1.4)
	_act("reach")
	await _wait(0.45)
	if sound: sound.light_switch(sw, false)
	_fluo_blink()
	await _wait(1.3)
	_act("reach")
	await _wait(0.45)
	if sound: sound.light_switch(sw, false)
	await _wait(1.8)
	# 2-2 고리의 손전등
	var hook: Vector3 = mk.get("torch_hook", sw)
	_torch_to(hook, hook + Vector3.DOWN)
	torch.set_on(false)
	look_at_point(hook, 3.0)
	await _wait(1.6)
	_act("take")
	await _wait(0.5)
	_torch_to_hand()
	await _wait(0.8)
	if sound: sound.torch(true, true)            # 헛딸깍
	await _wait(0.7)
	if sound: sound.torch(true)
	torch.set_on(true)
	await _shot("04_torch")
	# 2-3 굴 따라 창고로
	var ins: Array = mk.get("inside", [])
	var pts: Array = []
	for i in range(1, ins.size()): pts.append(_ground(ins[i] as Vector3, 0.6))
	var shelf: Vector3 = mk.get("shelf", Vector3.ZERO)
	pts.append(_ground(shelf, 0.6))
	await _walk(pts, false, 0.35)
	# 2-4 선반 앞: 손전등을 선반에 세워 두고 두 손으로 뒤적임
	var face: Vector3 = mk.get("shelf_face", shelf + Vector3(0, 1, -1))
	look_at_point(face, 2.5)
	await _wait(1.2)
	_act("place")
	await _wait(0.5)
	var put := player.cam.global_position + (face - player.cam.global_position).normalized() * 0.55 + Vector3.DOWN * 0.35
	_torch_to(put, face + Vector3.UP * 0.2)
	_hands("none")
	var acts := ["take", "place", "open_box", "reach", "take", "place"]
	var t := 0.0
	var k := 0
	var rs := float(cfg.get("rummage_sec", 9.0))
	if from == "sob": rs = 2.0
	while t < rs:
		_act(acts[k % acts.size()])
		_fx("rummage", float(cfg.get("rummage_vol", 1.0)), put)
		var w := randf_range(1.2, 1.9)
		look_at_point(face + Vector3(randf_range(-0.5, 0.5), randf_range(-0.35, 0.1), 0), 1.6)
		await _wait(w)
		t += w; k += 1
	await _shot("05_rummage")


func _fluo_blink() -> void:
	for e in [[0.25, 0.6], [0.06, 0.0], [0.05, 0.9], [0.12, 0.0], [0.4, 0.35], [0.0, 0.0]]:
		await _wait(float(e[0]))
		fluo.light_energy = float(e[1])
	if sound: sound.light_flicker(fluo.global_position)


func _part_sob() -> void:
	if from == "sob":
		# 시험: 선반 앞에서 바로
		_enter_set()
		player.place((mk["shelf"] as Vector3) + Vector3.UP * 0.05)
		var face0: Vector3 = mk.get("shelf_face", Vector3.ZERO)
		var fd := U.flat(face0 - player.global_position)
		player.yaw = atan2(-fd.x, -fd.z)
		look_yaw = player.yaw
		var put0 := player.global_position + Vector3.UP * 1.2 + fd.normalized() * 0.55
		_torch_to(put0, face0)
		torch.set_on(true)
		overlay.fade(0.0, 0.5)
		await _wait(1.0)
	var sc: Dictionary = cfg.get("sob", {})
	var her := shiori.global_position + Vector3.UP * 0.75
	# 압박 장면판(19초): 흐느낌이 파일 4초에 오게 먼저 틂. 이 판에 1단계가 들어 있어 고리 바탕은 끔
	var pre := float(cfg.get("pressure_pre", 4.0))
	if press_scene.stream:
		press_scene.play()
		if sound: sound.set_bed(_press(), 0.0, 0.4)
		var face: Vector3 = mk.get("shelf_face", her)
		var tp := 0.0
		while tp < pre - 0.05:          # 그동안은 계속 뒤적임
			_act("take" if int(tp) % 2 == 0 else "place")
			_fx("rummage", float(cfg.get("rummage_vol", 1.0)), torch.global_position)
			look_at_point(face + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.05), 0), 1.6)
			var w := minf(1.3, pre - tp)
			await _wait(w); tp += w
	shiori.visible = true
	# 2-5 흐느낌 시작(15초, 한 번, 가공 없음)
	_voice("sob", shiori.global_position + Vector3.UP * 0.7)
	sob_t = 0.0
	if sound: sound.drip_t = 2.0
	rattle.play()
	var cut_at := float(sc.get("cut", 14.6))   # 울음 그친 순간 = 압박 최고치에서 뚝
	var t := 0.0
	var turned := false
	var grabbed := false
	var stopped := false
	while t < cut_at:
		# 떨림: 5초까진 거의 없고 압박처럼 끝으로 갈수록(크지 않게)
		var a := clampf((t - 4.0) / (cut_at - 4.0), 0.0, 1.0)
		tremor = float(cfg.get("tremor_max", 0.7)) * (0.08 + 0.92 * a * a)
		if not stopped and t >= float(sc.get("stop_hands", 2.0)):
			stopped = true
			_hands("none")
			look_at_point(player.cam.global_position + player.eye_dir() * 3.0 + Vector3.UP * 0.1, 6.0)   # 그대로 굳음
			_voice("breath_shallow", null, 0.8)
		if not grabbed and t >= float(sc.get("grab_torch", 3.0)):
			grabbed = true
			_act("take")
			await _wait(0.45); t += 0.45
			_torch_to_hand()
		if film and not turned and t >= float(sc.get("turn_start", 3.8)):
			turned = true
			look_at_point(her, 1.0 / maxf(0.5, float(sc.get("turn_sec", 1.8))) * 2.2)   # 5~6초에 빛이 그녀에게
		if t > 7.0 and randf() < 0.008 + 0.02 * a: torch.flicker(randf_range(0.05, 0.1 + 0.15 * a))
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 11.0 and t - get_process_delta_time() <= 11.0: await _shot("06_sob_found")
	# 2-6 울음 끝 → 압박이 뚝, 모든 바탕 0 = 완전한 정적(물방울·울림까지)
	sob_t = -1.0
	_bus("Ambient", -80.0); _bus("SFX", -80.0)
	if sound:
		sound.drip_t = 9999.0
		sound.set_bed(_press(), 0.0, 0.03)
	rattle.stop()
	torch.flick_left = 0.0
	await _wait(float(cfg.get("silence_sec", 3.2)))
	if not film:        # 플레이판: 그녀가 화면 안에 들어올 때까지(끝까지 안 돌아보면 정적 속에서 등 뒤를 봐야 함)
		while player.eye_dir().dot((her - player.cam.global_position).normalized()) < 0.8:
			await get_tree().process_frame
		await _wait(0.6)
	# 2-7 「……せきね。」 얼굴 묻은 채
	var nm := _voice("sekine_name", her)
	overlay.say(String(cfg.get("sub", {}).get("sekine_name", "……세키네.")), _voice_len("sekine_name") + 0.4)
	await _wait(_voice_len("sekine_name") + float(cfg.get("after_sekine_name", 0.9)))
	# 2-8 「なんで無視したの。」와 동시에 고개를 확 듦. 떨림 뚝.
	_voice("line", her)
	await _wait(float(cfg.get("line_onset", 0.15)))
	overlay.say(String(cfg.get("sub", {}).get("line", "왜 무시했어?")), _voice_len("line") + 0.6)
	tremor = 0.0
	var rs := float(cfg.get("raise_sec", 0.9))
	var r := 0.0
	while r < rs:
		r += get_process_delta_time()
		var k := clampf(r / rs, 0.0, 1.0)
		shiori.set_raise(1.0 - pow(1.0 - k, 3.0), player.cam.global_position)
		await get_tree().process_frame
	await _shot("07_raise")
	await _wait(maxf(0.0, _voice_len("line") - rs) + float(cfg.get("after_line_e", 0.6)))
	# 2-9 「え……」 그 뒤 정적
	_voice("e")
	overlay.say(String(cfg.get("sub", {}).get("e", "어……")), _voice_len("e"))
	await _wait(_voice_len("e") + float(cfg.get("after_e_shout", 2.6)))
	if nm and is_instance_valid(nm): nm.queue_free()


func _part_vanish() -> void:
	# 2-10 「しおり！」 뛰어감 → 닿기 직전 손전등 꺼짐 → 빈 구석
	_bus("SFX", 0.0)
	_voice("shout")
	overlay.say(String(cfg.get("sub", {}).get("shout", "시오리!")), 1.2)
	await _wait(0.25)
	var her := shiori.global_position
	var to := her + U.flat(player.global_position - her).normalized() * 0.6
	if film:
		player.auto = true
		player.running = true
		player.auto_target = to
		look_at_point(her + Vector3.UP * 0.6, 5.0)
	var t := 0.0
	while U.dist2d(player.global_position, her) > float(cfg.get("vanish_dist", 1.35)) and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		shiori.set_raise(1.0, player.cam.global_position)
	var cut := float(cfg.get("vanish_cut", 0.45))
	torch.cut(cut)
	await _wait(cut * 0.5)
	shiori.visible = false
	spot_mark.visible = bool(cfg.get("wet_spot", true))
	player.auto_target = null
	player.auto = false
	player.running = false
	await _wait(cut * 0.5 + 0.2)
	_voice("breath_run", null, 0.9)
	await _shot("08_gone")


func _part_end() -> void:
	# 2-11 빛이 상자에 멈춤. 쭈그려 앉아 뚜껑에 손
	_bus("Ambient", 0.0)
	if sound:
		sound.drip_t = 3.5
	look_at_point(box.global_position + Vector3.UP * 0.2, 1.2)
	await _wait(2.5)
	player.eye_want = 0.95
	await _wait(1.5)
	_act("open_box")
	_voice("breath_hold", null, 0.8)
	await _shot("09_box")
	await _wait(float(cfg.get("end_hold", 9.0)) - 4.0)
	# 2-12 암전, 검은 화면 위로 빗소리, 제목
	overlay.fade(1.0, 3.0)
	if director:
		director.rain = 0.45; director.rain_to = 0.45; director.rain_t = 1.0
	await _wait(3.5)
	overlay.show_title(String(cfg.get("title", "防空壕")), true)
	await _wait(5.0)
	overlay.show_title("", false)
	await _wait(2.0)
	print("[film] 끝 t=", snappedf(clock, 0.1))
	if quit_end: get_tree().quit()


## Tab = 핵심 대사 후보 바꾸기(사용자가 직접 들어 보고 고름). 다음에 그 대사가 나올 때부터 적용.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).physical_keycode == KEY_TAB:
		var vs: Array = cfg.get("line_variants", [])
		if vs.size() < 2: return
		line_i = (line_i + 1) % vs.size()
		(cfg["voice"] as Dictionary)["line"] = String(vs[line_i])
		var names: Array = cfg.get("line_variant_names", vs)
		overlay.toast("대사 후보", "%s  (%d/%d)  — Tab 으로 바꿈" % [String(names[line_i]), line_i + 1, vs.size()], 2.5)
		print("[film] 대사 후보 → ", vs[line_i])
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ 매 프레임
func _process(dt: float) -> void:
	clock += dt
	if director:
		director._update_weather(dt)
		director._update_rain(dt)
	if sob_t >= 0.0:
		sob_t += dt
		var i := int(sob_t * 20.0)
		var v := float(sob_env[i]) if i < sob_env.size() else 0.0
		shiori.set_sob(clampf(v * 1.2, 0.0, 1.0))
	elif shiori and shiori.crouch:
		shiori.set_sob(0.0)
	torch.shake = tremor
	if torch.aim is Vector3 and player:          # 손에 든 손전등은 보는 것을 비춤(조금 아래 = 가슴께, 얼굴은 반쯤 어둡게)
		torch.aim = player.cam.global_position + player.eye_dir() * _aim_dist() + Vector3.DOWN * float(cfg.get("torch_aim_low", 0.25))
	rattle.volume_db = linear_to_db(maxf(0.0001, tremor * 0.5))


func _physics_process(dt: float) -> void:
	if player == null: return
	_tt += dt
	# 화면 떨림(카메라 자식 위치·회전, 플레이어 코드는 안 건드림)
	var s := tremor
	var amp := 0.35 * s + 0.9 * s * s
	player.cam.rotation_degrees = Vector3(_tn.get_noise_2d(_tt * (2.0 + 9.0 * s), 0.0) * amp, _tn.get_noise_2d(_tt * (2.0 + 9.0 * s), 40.0) * amp, _tn.get_noise_2d(_tt * 3.0, 80.0) * amp * 0.6)
	if player.hands:
		player.hands.position = Vector3(_tn.get_noise_2d(_tt * 17.0, 120.0), _tn.get_noise_2d(_tt * 19.0, 160.0), 0) * 0.006 * s
	if not (film and look_on): return
	var want_yaw := look_yaw
	var want_pitch := look_pitch
	if look_follow_path:
		var v := Vector2(player.velocity.x, player.velocity.z)
		if v.length() > 0.3: want_yaw = atan2(-v.x, -v.y)
		else: want_yaw = player.yaw
		want_pitch = deg_to_rad(-6.0)
		look_yaw = want_yaw
		look_rate = 2.5
	elif look_point is Vector3:
		var d: Vector3 = (look_point as Vector3) - player.cam.global_position
		want_yaw = atan2(-d.x, -d.z)
		want_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.yaw = U.interp_angle(player.yaw, want_yaw, dt, look_rate)
	player.pitch = U.interp(player.pitch, want_pitch, dt, look_rate)
	player.rotation.y = player.yaw
	player.head.rotation.x = player.pitch
