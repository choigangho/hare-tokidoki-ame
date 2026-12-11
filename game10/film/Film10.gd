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
var film := true               # true = 시선·걸음 자동(기본). --free 면 직접 걷기
const EYE_STAND_F := 1.56
var eye_film := -1.0          # >0 이면 눈높이를 이 값으로(쪼그림·일어남)
var eye_cur := 1.56
var film_room := ""            # 비어 있지 않으면 Sound10.room_cur 를 매 프레임 이 값으로(세트는 지도 방 표 밖이라)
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
var fp: SekineFP10               # 1인칭 몸(코트·손·손전등). 손전등을 처음 쥘 때부터 본편 손 대신 보임
var set_: FilmSet10                # 임시 방공호 세트(방공호 건물이 정해질 때까지)
const SET_AT := Vector3(111.0, -300.0, -150.0)
var line_i := 0                # 핵심 대사 후보 번호(Tab 으로 바꿈, 기본 0)


func _ready() -> void:
	process_physics_priority = 50        # 플레이어(0) 다음에 시선을 덮어씀
	process_priority = 100               # Sound10 다음(방 종류를 덮어씀)
	var j = U.json(CFG)
	cfg = j if j is Dictionary else {}
	for a in OS.get_cmdline_user_args():
		if a == "--film": film = true
		elif a == "--free": film = false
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
		waited += _dt()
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
	_hide_ui()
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
	for k: String in set_.markers:          # 안쪽 표식은 세트 것(문은 바깥 = 마을 쪽 표식을 그대로 씀)
		if k in ["door", "door_out"]: mk["set_" + k] = set_.markers[k]
		else: mk[k] = set_.markers[k]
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
	fluo.omni_range = float(cfg.get("fluo_range", 3.3))
	fluo.omni_attenuation = 1.3
	fluo.shadow_enabled = true
	fluo.light_energy = 0.0
	add_child(fluo)
	var shelf: Vector3 = mk.get("shelf", sw)
	fluo.global_position = (mk["fluo"] as Vector3) + Vector3.DOWN * 0.15 if mk.has("fluo") else shelf + Vector3(0, 2.0, 0)      # 선반 쪽 천장 등 하나: 입구 쪽 구석(시오리 자리)은 어둡게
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
## 일시정지(P) 중엔 0 → 기다림·흐름이 멈춤
func _dt() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		t += _dt()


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
	print("[film] 사진 ", nm, " t=", snappedf(clock, 0.1), " 몸=", player.global_position, " 세트=", set_.global_position if set_ else Vector3.ZERO, " 바닥=", player.is_on_floor(), " 시오리까지=", snappedf(U.dist2d(player.global_position, shiori.global_position), 0.01), " fov=", player.cam.fov, " 눈=", player.cam.global_position.y - player.global_position.y)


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
		t += _dt()
	player.auto_target = null
	player.auto = false
	look_follow_path = false


func _hands(pose: String) -> void:
	if player and player.hands: player.hands.set_pose(pose)


func _act(a: String) -> void:
	if player and player.hands: player.hands.play_action(a)


## 1인칭 몸 손 자세: torch / rummage / down
func _fp(pose: String) -> void:
	if not bool(cfg.get("fp_body", true)) or not ResourceLoader.exists(SekineFP10.BODY): return
	if fp == null:
		fp = SekineFP10.new()
		add_child(fp)
		fp.floor_y = player.global_position.y
		fp.setup(player.cam)
		fp.switch_on(false)                 # 빛은 FilmTorch10 것을 씀
	if player.hands: player.hands.visible = false
	match pose:
		"torch": fp.hold_torch()
		"rummage": fp.rummage()
		_: fp.hands_down()


## 손전등을 오른손에(손 자세 lantern 의 랜턴은 숨기고 손전등을 손목에)
func _torch_to_hand() -> void:
	_fp("torch")
	if fp:
		torch.reparent(fp.torch, false)
		torch.position = Vector3.ZERO
		torch.body.visible = false
		torch.base_rot = Vector3.ZERO
		torch.aim = Vector3.ZERO
		torch.visible = true
		return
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
	# 원본 발소리 묶음이 없는 곳(클라우드)에선 콘크리트 구두 소리(step_bunker)로 대신
	if sound and ((sound.steps as Dictionary).get("concrete", []) as Array).is_empty(): film_room = "bunker"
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
	var dn := _door_node(door)
	var fd: Node3D = null
	if dn == null: fd = _make_door(door, out)          # 마을 쪽에 문이 없으면 단편용 철문+벽을 세움(문 없이 소리만 나지 않게)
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
	if director and bool(cfg.get("rain_at_door", false)):   # 학교 안 계단실이라 기본은 끔(실내에 빗줄기가 보임)
		director.rain_from = 0.0; director.rain_to = 0.22; director.rain_t = 0.0; director.rain_sec = 5.0
	look_at_point(door + Vector3.UP * 1.0, 3.0)
	await _wait(2.0)
	_act("key_turn")
	await _wait(1.8)
	_fx("bunker_door_creak", 0.9, door + Vector3.UP)
	if dn: dn.set_open(true)
	if fd: create_tween().tween_property(fd, "rotation:y", fd.rotation.y + float(fd.get_meta("open_rot", -1.66)), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
			tw += _dt()
	# 문이 뒤에서 닫히며 빗소리 뚝(안은 임시 세트)
	overlay.fade(1.0, 0.25)
	await _wait(0.3)
	if dn: dn.set_open(false)
	_enter_set()
	_fx(String(cfg.get("door_close_fx", "bunker_door_creak")), 0.45)   # 뒤에서 닫히는 철문 한 번(세트 문은 닫힌 채 보임)
	overlay.fade(0.0, 1.2)
	await _wait(0.9)


## 세트 안으로: 해·하늘빛을 끄고 깜깜하게
func _enter_set() -> void:
	var vp := get_viewport()             # 보일러실 안은 좁아서 가벼움: 시오리 눈이 뭉개지지 않게 화질을 올림
	vp.scaling_3d_scale = float(cfg.get("set_scale_3d", 1.0))
	vp.msaa_3d = Viewport.MSAA_4X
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
		film_room = "bunker"


## 단편용 철문(경첩 축 노드 + 문짝). door = 문 면 가운데 바닥, out = 바깥쪽에 선 자리
func _make_door(door: Vector3, out: Vector3) -> Node3D:
	var n := U.flat(out - door).normalized()           # 문 면의 바깥 방향
	var side := Vector3(-n.z, 0, n.x)                    # 문 폭 방향
	var w := 0.9
	var hinge := Node3D.new()
	add_child(hinge)
	hinge.global_position = _ground(door, 0.6) + side * (w * 0.5)
	hinge.look_at(hinge.global_position - n, Vector3.UP)  # -Z = 안쪽
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.3, 0.27)
	m.metallic = 0.55; m.roughness = 0.75
	var pan := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 2.0, 0.05)
	bm.material = m
	pan.mesh = bm
	hinge.add_child(pan)
	pan.global_position = hinge.global_position - side * (w * 0.5) + Vector3.UP * 1.0   # 경첩에서 문 폭 쪽으로
	# 안쪽(-n)으로 열리는 회전 방향
	var arm := -side * (w * 0.5)
	var sgn := 1.0 if arm.rotated(Vector3.UP, deg_to_rad(95.0)).dot(-n) > 0.0 else -1.0
	hinge.set_meta("open_rot", sgn * deg_to_rad(95.0))
	var fr := MeshInstance3D.new()                        # 문틀(위·양옆 띠)
	var fm := BoxMesh.new()
	fm.size = Vector3(w + 0.16, 0.08, 0.12)
	fm.material = m
	fr.mesh = fm
	add_child(fr)
	fr.global_transform = hinge.global_transform
	fr.global_position = hinge.global_position - side * (w * 0.5) + Vector3.UP * 2.04
	# 문 둘레 콘크리트 벽(지도 B1 이 트여 있어 문만 덩그러니 서지 않게): 양옆 1.8 m·문 위 인방
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.5, 0.49, 0.46)
	cm.roughness = 0.95
	var mid := hinge.global_position - side * (w * 0.5)
	for part in [[side * (w * 0.5 + 0.9), Vector3(1.8, 3.0, 0.2), 1.5], [-side * (w * 0.5 + 0.9), Vector3(1.8, 3.0, 0.2), 1.5], [Vector3.ZERO, Vector3(w, 0.92, 0.2), 2.54]]:
		var wm := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = part[1]
		b2.material = cm
		wm.mesh = b2
		add_child(wm)
		wm.global_transform = hinge.global_transform
		wm.global_position = mid + (part[0] as Vector3) + Vector3.UP * float(part[2]) + n * 0.12
	return hinge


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
	# 2-1 스위치: 딸깍 → 형광등 켜짐(#1). 창고 안쪽(선반 쪽)만 밝고 입구 쪽 구석은 어두움
	var sw: Vector3 = mk.get("switch", Vector3.ZERO)
	look_at_point(sw, 3.0)
	await _wait(1.2)
	_act("reach")
	await _wait(0.45)
	if sound: sound.light_switch(sw, true)
	_fluo_on()
	await _wait(1.6)
	# 2-2 고리의 손전등 → 켜고 굴로
	var hook: Vector3 = mk.get("torch_hook", sw)
	_torch_to(hook, hook + Vector3.DOWN)
	torch.set_on(false)
	look_at_point(hook, 3.0)
	await _wait(1.4)
	_act("take")
	await _wait(0.5)
	_torch_to_hand()
	await _wait(0.6)
	if sound: sound.torch(true)
	torch.set_on(true)
	await _shot("04_torch")
	# 2-3 굴 따라 창고로(콘크리트 구두 발소리 + 울림)
	var ins: Array = mk.get("inside", [])
	var pts: Array = []
	for i in range(1, ins.size()): pts.append(_ground(ins[i] as Vector3, 0.6))
	var shelf: Vector3 = mk.get("shelf", Vector3.ZERO)
	pts.append(_ground(shelf, 0.6))
	await _walk(pts, false, 0.35)
	# 2-4 창고는 형광등으로 충분 → 손전등 끄고 주머니에. 압박감이 슬슬 깔리기 시작
	var face: Vector3 = mk.get("shelf_face", shelf + Vector3(0, 1, -1))
	look_at_point(face, 2.5)
	await _wait(0.8)
	if sound: sound.torch(false)
	torch.set_on(false)
	torch.visible = false
	torch.reparent(self, false)
	_hands("none")
	if fp: _fp("down")
	if sound: sound.set_bed(_press(), 1.0, float(cfg.get("pressure_in_sec", 8.0)))
	# 2-5 쪼그려 아래 칸 물자 뒤지기 → 일어나 옆으로 옮겨 또 쪼그림
	var low := face + Vector3.DOWN * 0.6
	await _crouch_rummage(low, float(cfg.get("rummage_a", 4.5)))
	if fp: _fp("down")
	eye_film = EYE_STAND_F
	_fx("stand_up", 0.8, player.global_position)
	await _wait(0.7)
	var side := shelf + Vector3(float(cfg.get("rummage_step", 0.7)), 0, 0)
	await _walk([_ground(side, 0.6)], false, 0.45)
	look_at_point(low + Vector3(0.7, 0, 0), 3.0)
	await _crouch_rummage(low + Vector3(0.7, 0, 0), float(cfg.get("rummage_b", 3.0)))
	await _shot("05_rummage")


## 쪼그려 앉아 sec 초 동안 뒤적임(상자 끌림·종이 상자 열림)
func _crouch_rummage(at: Vector3, sec: float) -> void:
	_fp("rummage")
	eye_film = float(cfg.get("crouch_eye", 0.92))
	_fx("stand_up", 0.8, player.global_position)
	look_at_point(at, 3.0)
	await _wait(0.6)
	var t := 0.0
	var k := 0
	while t < sec:
		_rummage_once(at, k)
		var w := minf(randf_range(1.1, 1.7), sec - t + 0.05)
		await _wait(w)
		t += w; k += 1


func _rummage_once(at: Vector3, k: int) -> void:
	var acts := ["take", "place", "open_box", "reach"]
	_act(acts[k % acts.size()])
	var names: Array = cfg.get("rummage_fx", ["box_drag", "box_open", "rummage"])
	var n := String(names[k % names.size()])
	if not _has_fx(n): n = "rummage"      # 효과음 판: 0~2 끌림, 3~5 종이 상자 열기, 6~10 만지작
	_fx(n, float(cfg.get("rummage_vol", 1.0)), at)
	look_at_point(at + Vector3(randf_range(-0.4, 0.4), randf_range(-0.15, 0.1), 0), 2.0)


func _has_fx(n: String) -> bool:
	return sound != null and sound.has_method("_wave") and sound.call("_wave", n) != null


func _fluo_on() -> void:
	for e in [[0.3, 0.5], [0.08, 0.0], [0.1, 0.8], [0.06, 0.1], [0.25, 0.9]]:
		await _wait(float(e[0]))
		_fluo_set(float(e[1]))


## 형광등 세기(0~1): 빛 + 세트의 관 발광
func _fluo_set(e: float) -> void:
	fluo.light_energy = e * float(cfg.get("fluo_energy", 1.4))
	if set_ and set_.has_method("set_fluo"): set_.call("set_fluo", e)


func _part_sob() -> void:
	if from == "sob":
		# 시험: 선반 앞에 쪼그린 채 바로
		_enter_set()
		player.place((mk["shelf"] as Vector3) + Vector3.UP * 0.05)
		var face0: Vector3 = mk.get("shelf_face", Vector3.ZERO)
		var fd := U.flat(face0 - player.global_position)
		player.yaw = atan2(-fd.x, -fd.z)
		look_yaw = player.yaw
		_fluo_set(0.9)
		if sound:
			sound.light_switch(mk["switch"] as Vector3, true)
			sound.set_bed(_press(), 1.0, 0.5)
		eye_film = float(cfg.get("crouch_eye", 0.92))
		overlay.fade(0.0, 0.5)
		await _wait(1.0)
	var sc: Dictionary = cfg.get("sob", {})
	var her := shiori.global_position + Vector3.UP * 0.55
	var low := (mk.get("shelf_face", her) as Vector3) + Vector3.DOWN * 0.6 + Vector3(0.7 if from != "sob" else 0.0, 0, 0)
	# 압박 장면판(19초): 흐느낌이 파일 4초에 오게 먼저 틂(고리 바탕은 끔). 그동안도 뒤적임
	var pre := float(cfg.get("pressure_pre", 4.0))
	if press_scene.stream:
		press_scene.play()
		if sound: sound.set_bed(_press(), 0.0, 0.4)
	var tp := 0.0
	var k := 0
	while tp < pre - 0.05:
		_rummage_once(low, k)
		var w := minf(1.3, pre - tp)
		await _wait(w); tp += w; k += 1
	_fp("rummage")
	shiori.visible = true
	# 2-6 흐느낌 시작(15초, 한 번, 가공 없음). 2초간은 모르고 계속 뒤적임
	_voice("sob", shiori.global_position + Vector3.UP * 0.6)
	sob_t = 0.0
	if sound: sound.drip_t = 2.0
	var turn_at := float(sc.get("turn", 2.0))
	var drop_at := turn_at + float(sc.get("drop_after", 3.0))
	var rise_at := float(sc.get("rise", 6.0))
	var rise_sec := float(sc.get("rise_sec", 3.0))
	var torch_at := float(sc.get("torch", 9.0))
	var walk_at := float(sc.get("walk", 10.0))
	var cut_at := float(sc.get("cut", 14.6))
	var stop_d := float(sc.get("stop_dist", 1.6))
	var crouch_eye := float(cfg.get("crouch_eye", 0.92))
	var t := 0.0
	var next_rm := 0.6
	var turned := false
	var dropped := false
	var lit := false
	var walking := false
	while t < cut_at:
		if not turned:
			if t >= next_rm:
				_rummage_once(low, k); k += 1
				next_rm += randf_range(0.7, 1.0)
			if t >= turn_at:
				# 깨닫고 뒤돌아봄: 구두가 콘크리트에 스윽 + 시선 빠르게 뒤로
				turned = true
				_fx(String(sc.get("turn_fx", "shoe_pivot")), 0.9, player.global_position)
				look_at_point(her, float(sc.get("turn_rate", 10.0)))
				rattle.play()
		else:
			var a := clampf((t - turn_at) / (cut_at - turn_at), 0.0, 1.0)
			tremor = float(cfg.get("tremor_max", 0.7)) * (0.1 + 0.9 * a * a)
			look_at_point(her, 10.0 if t < turn_at + 0.6 else 4.0)
		if not dropped and t >= drop_at:
			# 쥐고 있던 물자가 손에서 떨어짐(고독하게 한 번)
			dropped = true
			if fp: _fp("down")
			_drop_item()
		if t >= rise_at and t - _dt() < rise_at: _fx("stand_up", 0.7, player.global_position)
		if t >= rise_at and t < rise_at + rise_sec + 0.1:
			var q := clampf((t - rise_at) / rise_sec, 0.0, 1.0)
			eye_film = lerpf(crouch_eye, EYE_STAND_F, q * q * (3.0 - 2.0 * q))   # 천천히 일어남
		if not lit and t >= torch_at:
			lit = true
			_torch_to_hand()
			if sound: sound.torch(true)
			torch.set_on(true)
		if not walking and t >= walk_at:
			# 일정 거리까지 천천히 걸어감(흐느낌 끝날 즈음 도착)
			walking = true
			var to := shiori.global_position + U.flat(player.global_position - shiori.global_position).normalized() * stop_d
			var dist := U.dist2d(player.global_position, to)
			player.walk_speed = clampf(dist / maxf(1.0, cut_at - walk_at - 0.8), 0.25, 1.2)
			player.auto = true
			player.auto_target = _ground(to, 0.6)
		await get_tree().process_frame
		t += _dt()
		if t > 11.5 and t - _dt() <= 11.5: await _shot("06_sob_found")
	player.auto = false
	player.auto_target = null
	player.walk_speed = float(cfg.get("walk_speed", 1.25))
	# 2-7 울음 끝. 압박은 최고치 그대로 이어감(장면판이 끊기는 자리부터 고리 바탕을 최고치로)
	sob_t = -1.0
	if sound and float(cfg.get("pressure_hold", 0.0)) > 0.0: sound.set_bed(_press(), float(cfg.get("pressure_hold", 0.0)), 0.03)   # 유지판이 없을 때만 고리로 받침
	look_at_point(her, 3.0)
	await _wait(float(cfg.get("after_sob", 2.0)))
	# 2-8 「……セキネ」 얼굴 묻은 채(압박 속에서)
	_voice("sekine_name", her)
	overlay.say(String(cfg.get("sub", {}).get("sekine_name", "……세키네.")), _voice_len("sekine_name") + 0.4)
	var lead := float(cfg.get("silence_before_line", 0.6))
	await _wait(_voice_len("sekine_name") + maxf(0.0, float(cfg.get("after_sekine_name", 1.2)) - lead))
	# 「なんで無視したの」 조금 앞에서 압박 뚝 → 모든 바탕 0 = 완전한 정적
	_bus("Ambient", -80.0); _bus("SFX", -80.0)
	if sound:
		sound.drip_t = 9999.0
		sound.set_bed(_press(), 0.0, 0.03)
	press_scene.stop()
	rattle.stop()
	torch.flick_left = 0.0
	await _wait(lead)
	# 2-9 「なんで無視したの。」와 동시에 고개를 확 듦. 떨림 뚝.
	_voice("line", her)
	await _wait(float(cfg.get("line_onset", 0.15)))
	shiori.talk_for(_voice_len("line"))
	overlay.say(String(cfg.get("sub", {}).get("line", "왜 무시했어?")), _voice_len("line") + 0.3)
	tremor = 0.0
	var rs := float(cfg.get("raise_sec", 0.9))
	var r := 0.0
	while r < rs:
		r += _dt()
		var kk := clampf(r / rs, 0.0, 1.0)
		shiori.set_raise(1.0 - pow(1.0 - kk, 3.0), player.cam.global_position)
		await get_tree().process_frame
	await _shot("07_raise")
	await _wait(maxf(0.0, _voice_len("line") - rs) + float(cfg.get("before_vanish", 0.5)))


## 떨어지는 물자(비상식 깡통)
func _drop_item() -> void:
	var b := RigidBody3D.new()
	b.mass = 0.6
	var cs := CollisionShape3D.new()
	var bs := CylinderShape3D.new()
	bs.radius = 0.04; bs.height = 0.11
	cs.shape = bs
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.04; bm.bottom_radius = 0.04; bm.height = 0.11
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.6, 0.52)
	m.metallic = 0.6; m.roughness = 0.45
	bm.material = m
	mi.mesh = bm
	b.add_child(mi)
	add_child(b)
	var c := player.cam.global_position
	b.global_position = c + U.flat(player.eye_dir()).normalized() * 0.35 + Vector3.DOWN * 0.45
	b.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2))
	await _wait(0.28)
	_fx(String(cfg.get("drop_fx", "item_drop")), 0.9, b.global_position)


func _part_vanish() -> void:
	# 2-10 눈 깜짝할 새 사라짐 → 빈 구석 → 끝
	overlay.fade(1.0, 0.0)
	shiori.visible = false
	spot_mark.visible = bool(cfg.get("wet_spot", false))
	await _wait(float(cfg.get("vanish_blink", 0.08)))
	overlay.fade(0.0, 0.0)
	await _shot("08_gone")
	await _wait(float(cfg.get("end_hold", 3.0)))
	overlay.fade(1.0, 2.5)
	await _wait(3.0)
	# 검은 화면 위로 빗소리가 천천히(바깥 소리 다시 켬)
	_bus("Ambient", 0.0); _bus("SFX", 0.0)
	if director:
		director.rain_from = 0.0; director.rain_to = float(cfg.get("end_rain", 0.4)); director.rain_t = 0.0; director.rain_sec = 4.0
	var tt := String(cfg.get("title", ""))
	if tt != "":
		overlay.show_title(tt, true)
		await _wait(4.0)
	if quit_end:
		print("[film] 끝 t=", snappedf(clock, 0.1))
		get_tree().quit()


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
## 본 게임 화면 글씨·메뉴·조준점 숨김(필름 색 층 −1 과 이 단편 덮개는 둠). 늦게 생기는 UI 도 있어 0.5초마다
var _hide_t := 0.0
func _hide_ui() -> void:
	if main == null: return
	for n in main.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl.layer >= 0 and cl.visible:
			cl.visible = false
			if OS.get_cmdline_user_args().has("--dump-ui"): print("[film] 숨김 ", cl.get_path())
	for n in get_tree().root.get_children():      # 옛 v9z 자동 로드(UI·Album: 가운데 점 등)
		if n is CanvasLayer and (n as CanvasLayer).visible:
			(n as CanvasLayer).visible = false
	for n in main.get_children():
		if n is Control and (n as Control).visible:
			(n as Control).visible = false
			if OS.get_cmdline_user_args().has("--dump-ui"): print("[film] 숨김 ", n.get_path())


func _process(dt: float) -> void:
	clock += dt
	if sound and film_room != "": sound.room_cur = film_room
	if director:
		director._update_weather(dt)
		director._update_rain(dt)
	if sob_t >= 0.0:
		sob_t += dt
		var i := int(sob_t * 20.0)
		var v := float(sob_env[i]) if i < sob_env.size() else 0.0
		shiori.set_sob(clampf(v * 1.2, 0.0, 1.0))
	elif shiori:
		shiori.set_sob(0.0)
	if torch: torch.shake = tremor
	_hide_t -= dt
	if _hide_t <= 0.0:
		_hide_t = 0.5
		_hide_ui()
	if fp and player:
		fp.floor_y = player.global_position.y
		fp.walk(Vector2(player.velocity.x, player.velocity.z).length())
		fp.sway = Vector3(_tn.get_noise_2d(_tt * 17.0, 120.0), _tn.get_noise_2d(_tt * 19.0, 160.0), 0.0) * 0.004 * tremor
	if torch and torch.aim is Vector3 and player:          # 손에 든 손전등은 보는 것을 비춤(조금 아래 = 가슴께, 얼굴은 반쯤 어둡게)
		torch.aim = player.cam.global_position + player.eye_dir() * _aim_dist() + Vector3.DOWN * float(cfg.get("torch_aim_low", 0.25))
	if rattle: rattle.volume_db = linear_to_db(maxf(0.0001, tremor * 0.5))


func _physics_process(dt: float) -> void:
	if player == null: return
	_tt += dt
	# 화면 떨림(카메라 자식 위치·회전, 플레이어 코드는 안 건드림)
	var s := tremor
	var amp := 0.35 * s + 0.9 * s * s
	player.cam.rotation_degrees = Vector3(_tn.get_noise_2d(_tt * (2.0 + 9.0 * s), 0.0) * amp, _tn.get_noise_2d(_tt * (2.0 + 9.0 * s), 40.0) * amp, _tn.get_noise_2d(_tt * 3.0, 80.0) * amp * 0.6)
	if player.hands:
		player.hands.position = Vector3(_tn.get_noise_2d(_tt * 17.0, 120.0), _tn.get_noise_2d(_tt * 19.0, 160.0), 0) * 0.006 * s
	if eye_film > 0.0:
		eye_cur = U.interp(eye_cur, eye_film, dt, 4.0)
		player.head.position.y += eye_cur - player.eye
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
