class_name Bunker10
extends RefCounted
## 2036 방공호 시퀀스(대사·글자·표시 없음, 라오어2 농장 문 장면 같은 결).
## 어두운 방에 들어가면 불이 안 켜지고 흐느끼는 숨소리가 들린다. 불을 켜 보면 소리가 멎고, 지지직 꺼지면 소리가 돌아온다.
## 그러다 손전등이 저절로 깜빡이며 켜지고, 벽 쪽으로 웅크린 2026년의 시오리가 보인다(등을 보임, 정면 응시 없음).
## 다가가면 소리가 잦아들고 방이 조금 밝아지며 끝난다. 문은 시퀀스 동안 없음(나갈 수 없음).
## 장면표 단계: {"t":"bunker"}  — 감독이 Trial10.handle_step 으로 넘김.

const BASE := Vector3(-400.0, 100.0, 400.0)       # 지도 밖 멀리(방 하나만 지음)
const W := 3.2
const L := 7.0
const H := 2.3

static var room: Node3D
static var phase := 0
static var ph_t := 0.0
static var light: SpotLight3D
static var bulb: OmniLight3D
static var sob: AudioStreamPlayer3D
static var buzz: AudioStreamPlayer
static var fig: Figure10
static var key_prev := false
static var attempts := 0
static var flick_t := 0.0
static var amb := 0.0
static var sob_vol := 1.0
static var saved_amb := 1.0
static var saved_exp := 1.0
static var log_data := {}
static var shot_dir := ""
static var shot_done := {}
static var _last_phase := -1


static func her_pos() -> Vector3:
	return BASE + Vector3(0.6, 0.0, -L * 0.5 + 0.9)


static func run(dir: Director10, step: Dictionary, t: float, first: bool, dt: float) -> int:
	var pl := dir.player()
	if first:
		phase = 0; ph_t = 0.0; attempts = 0; sob_vol = 1.0; flick_t = 0.0
		log_data = {"tried_light": false, "reached_her": false, "light_tries": 0}
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--trial-shot="):
				shot_dir = a.substr(13)
		dir.fade_to = 1.0; dir.fade_spd = 2.2
	ph_t += dt
	if phase != _last_phase:
		_last_phase = phase
		print("[trial] 방공호 단계 %d" % phase)
	match phase:
		0:                                        # 암전
			if dir.fade_a >= 0.99:
				_enter(dir, pl)
				phase = 1; ph_t = 0.0
		1:                                        # 어둠 + 숨소리. 불을 켜 보려는 시도를 기다림
			amb = 0.0
			_apply_dark(dir)
			var press := Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			var edge := press and not key_prev
			key_prev = press
			if ph_t > 2.5 and dir.fade_a < 0.2 and (edge or ph_t > 16.0):
				log_data["tried_light"] = edge
				phase = 2; ph_t = 0.0; attempts += 1
				_light(0.0, true)
		2:                                        # 불이 켜짐: 소리가 멎음
			_flicker(dt, 0.55)
			sob_vol = move_toward(sob_vol, 0.0, dt * 6.0)
			if ph_t > 1.4:
				phase = 3; ph_t = 0.0
				_buzz()
		3:                                        # 지지직 꺼짐: 소리가 돌아옴(조금 더 가까이)
			light.light_energy = 0.0
			sob_vol = move_toward(sob_vol, 1.25, dt * 0.9) if ph_t > 0.7 else 0.0
			if ph_t > 3.6:
				phase = 4; ph_t = 0.0
				_buzz()
		4:                                        # 손전등이 저절로 깜빡이며 켜짐: 웅크린 시오리
			_flicker(dt, 0.5)
			sob_vol = 1.25
			if ph_t > 2.0:
				light.light_energy = 3.4
			if ph_t > 3.0 and shot_dir != "" and not shot_done.has("reveal"):
				_shot(dir, "reveal")
			if dir.auto:
				pl.global_position = pl.global_position.move_toward(her_pos() + Vector3(0, 0.05, 2.0), 1.3 * dt)    # 시험 자동 걷기
			if U.dist2d(pl.global_position, her_pos()) < 2.4 and ph_t > 2.5:
				phase = 5; ph_t = 0.0
				log_data["reached_her"] = true
		5:                                        # 끝: 소리가 잦아들고 방이 조금 밝아짐
			light.light_energy = 3.4
			sob_vol = lerpf(1.25, 0.0, clampf(ph_t / 5.0, 0.0, 1.0))
			amb = lerpf(0.0, 0.16, clampf(ph_t / 6.0, 0.0, 1.0))
			bulb.light_energy = lerpf(0.0, 0.9, clampf(ph_t / 6.0, 0.0, 1.0))
			_apply_dark(dir)
			if ph_t > 3.5 and shot_dir != "" and not shot_done.has("end"):
				_shot(dir, "end")
			if ph_t > 9.0:
				dir.fade_to = 1.0; dir.fade_spd = 0.6
				phase = 6; ph_t = 0.0
		6:
			if dir.fade_a >= 0.99 or ph_t > 4.0:
				_leave(dir)
				Trial10.log["bunker"] = log_data
				return 2
	if sob:
		sob.volume_db = linear_to_db(maxf(0.0001, sob_vol * 0.8))
	if fig and phase >= 1:
		_crouch(fig)
	return 1


# ------------------------------------------------------------------ 방 짓기
static func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Color, collide := true) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	m.mesh = bm; m.position = pos
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.roughness = 0.95
	m.material_override = mat
	parent.add_child(m)
	if collide:
		var b := StaticBody3D.new(); b.position = pos
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh; b.add_child(cs); parent.add_child(b)


static func _enter(dir: Director10, pl: Player10) -> void:
	room = Node3D.new(); room.name = "BunkerRoom"
	dir.add_child(room); room.global_position = BASE
	var c := Color(0.30, 0.29, 0.28)
	_box(room, Vector3(0, -0.15, 0), Vector3(W + 0.6, 0.3, L + 0.6), Color(0.22, 0.21, 0.2))          # 바닥
	_box(room, Vector3(0, H + 0.15, 0), Vector3(W + 0.6, 0.3, L + 0.6), c)                           # 천장
	_box(room, Vector3(-W * 0.5 - 0.15, H * 0.5, 0), Vector3(0.3, H, L + 0.6), c)
	_box(room, Vector3(W * 0.5 + 0.15, H * 0.5, 0), Vector3(0.3, H, L + 0.6), c)
	_box(room, Vector3(0, H * 0.5, -L * 0.5 - 0.15), Vector3(W + 0.6, H, 0.3), c)
	_box(room, Vector3(0, H * 0.5, L * 0.5 + 0.15), Vector3(W + 0.6, H, 0.3), c)
	# 낡은 물건(발에 걸리지 않는 벽가): 선반·망원경 상자·필름 통 상자
	_box(room, Vector3(-W * 0.5 + 0.25, 0.9, 0.5), Vector3(0.4, 1.8, 2.4), Color(0.25, 0.2, 0.15))
	_box(room, Vector3(-W * 0.5 + 0.35, 0.25, -1.9), Vector3(0.6, 0.5, 0.9), Color(0.28, 0.24, 0.18))
	_box(room, Vector3(W * 0.5 - 0.3, 0.3, 1.6), Vector3(0.5, 0.6, 0.7), Color(0.2, 0.22, 0.2))
	_box(room, Vector3(W * 0.5 - 0.3, 0.2, -0.2), Vector3(0.45, 0.4, 0.5), Color(0.3, 0.26, 0.2), true)
	# 철문(닫힘, 안쪽)
	_box(room, Vector3(0, 1.0, L * 0.5 - 0.04), Vector3(1.0, 2.0, 0.08), Color(0.2, 0.17, 0.14), false)
	# 시오리(웅크림, 등을 보임)
	fig = dir.fig("shiori")
	fig.visible = true
	dir._set_mode("shiori", Director10.Mode.HIDDEN)
	fig.set_process(false)
	fig.set_umbrella(false)
	fig.global_position = her_pos()
	fig.rotation.y = 0.0                                  # -Z(벽) 쪽을 봄 → 플레이어에겐 등
	# 불
	bulb = OmniLight3D.new(); bulb.omni_range = 5.0; bulb.light_energy = 0.0
	bulb.light_color = Color(1.0, 0.82, 0.55)
	bulb.position = Vector3(0, H - 0.2, -0.5); room.add_child(bulb)
	light = SpotLight3D.new(); light.spot_range = 9.0; light.spot_angle = 38.0; light.spot_angle_attenuation = 0.8
	light.light_energy = 0.0; light.light_color = Color(1.0, 0.95, 0.85); light.shadow_enabled = true
	pl.head.add_child(light)
	light.rotation = Vector3.ZERO
	# 소리
	sob = AudioStreamPlayer3D.new(); sob.stream = _make_sob(); sob.unit_size = 3.0; sob.max_distance = 30.0
	sob.volume_db = linear_to_db(0.8); room.add_child(sob); sob.global_position = her_pos() + Vector3(0, 0.7, 0)
	sob.play()
	buzz = AudioStreamPlayer.new(); buzz.stream = _make_buzz(); buzz.volume_db = -6.0; dir.add_child(buzz)
	# 환경: 바깥 해·하늘빛 끔, 비 소리 끔
	saved_amb = dir.env.ambient_light_energy; saved_exp = dir.env.tonemap_exposure
	dir.sun.visible = false
	dir.mute = true
	pl.lock_move = false
	pl.place(BASE + Vector3(0, 0.05, L * 0.5 - 1.0), 0.0)
	pl.yaw = 0.0
	pl.pitch = 0.0
	dir.fade_to = 0.0; dir.fade_spd = 0.7
	dir.goto_on = false; dir.objective = ""
	print("[trial] 방공호 들어옴")


static func _apply_dark(dir: Director10) -> void:
	dir.env.ambient_light_energy = amb
	dir.env.ambient_light_color = Color(0.5, 0.5, 0.55)
	dir.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if amb < 0.05 else Environment.REFLECTION_SOURCE_SKY
	dir.env.fog_enabled = false
	if dir.sun: dir.sun.visible = false


static func _leave(dir: Director10) -> void:
	dir.sun.visible = true
	dir.env.fog_enabled = true
	dir.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	dir.apply_sky(dir.sky_cur)
	dir.mute = false
	for n in [light, buzz]:
		if is_instance_valid(n): n.queue_free()
	if is_instance_valid(room): room.queue_free()
	if fig:
		fig.visible = false; fig.set_process(true)
		dir._set_mode("shiori", Director10.Mode.HIDDEN)
	fig = null


# ------------------------------------------------------------------ 불·몸짓
static func _light(e: float, on: bool) -> void:
	flick_t = 0.0
	if light: light.light_energy = e


static func _flicker(dt: float, density: float) -> void:
	flick_t += dt
	var r := fposmod(sin(flick_t * 41.0) * 93.7 + sin(flick_t * 17.3) * 51.1, 1.0)
	light.light_energy = 3.4 if r > density else 0.15


static func _buzz() -> void:
	if buzz: buzz.play()


static func _crouch(f: Figure10) -> void:
	var s := f.scl
	f.body.position = U.b(0, 0, -34.0 * s)
	f.body.rotation = Vector3(deg_to_rad(-38.0), 0, 0)             # 앞으로 숙임(벽 쪽)
	U.set_rot(f.leg_l, 105, 0, 0); U.set_rot(f.leg_r, 105, 0, 0)
	U.set_rot(f.arm_l, 70, 0, -10); U.set_rot(f.arm_r, 70, 0, 10)   # 팔로 무릎을 감쌈
	var breath := sin(Time.get_ticks_msec() * 0.0125) * (1.6 if phase < 5 else 0.5)
	f.body.rotation.x += deg_to_rad(breath * 0.4)
	if f.head: f.head.rotation.x = deg_to_rad(40.0)


static func _shot(dir: Director10, n: String) -> void:
	shot_done[n] = true
	DirAccess.make_dir_recursive_absolute(shot_dir)
	dir.get_viewport().get_texture().get_image().save_png("%s/bunker_%s.png" % [shot_dir, n])
	print("[trial] 사진 bunker_%s" % n)


# ------------------------------------------------------------------ 소리(코드로 만듦, 파일 없음)
static func _pcm(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


## 흐느낌: 목이 메는 낮은 소리 한 번 + 짧게 들이쉬는 숨, 한 주기 1.5~1.9초(주기마다 조금씩 다름)
static func _make_sob() -> AudioStreamWAV:
	var rate := 22050
	var secs := 14.0
	var n := int(rate * secs)
	var out := PackedFloat32Array(); out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var cyc := 0
	var c_start := 0.0
	var c_len := 1.6
	for i in n:
		var t := float(i) / rate
		if t >= c_start + c_len:
			c_start += c_len; cyc += 1
			c_len = 1.45 + 0.4 * fposmod(sin(cyc * 7.77) * 43758.5, 1.0)
		var ph := t - c_start
		var noise := randf() * 2.0 - 1.0
		lp += (noise - lp) * 0.12
		lp2 += (lp - lp2) * 0.2
		var s := 0.0
		if ph < 0.55:                                   # 흐느끼는 소리(떨리는 목소리 + 숨)
			var e := pow(sin(PI * ph / 0.55), 1.6)
			var f := 210.0 - 45.0 * ph + 12.0 * sin(ph * 40.0)
			var v := sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.0 * t) + 0.25 * sin(TAU * f * 3.0 * t)
			s = e * (0.22 * v * (0.7 + 0.3 * sin(ph * 38.0)) + 0.5 * lp2)
		elif ph > c_len - 0.45:                          # 떨리며 들이쉬는 숨
			var u := (ph - (c_len - 0.45)) / 0.45
			s = pow(sin(PI * u), 1.2) * (0.5 * lp + 0.15 * lp2) * 0.9
		out[i] = s * 0.9
	return _fade_loop(_pcm(out, rate), out, rate)


static func _fade_loop(w: AudioStreamWAV, out: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = out.size()
	return w


## 지지직: 전구가 나가는 소리(60 Hz 웅웅 + 잡음 + 마지막 딸깍)
static func _make_buzz() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.7)
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / rate
		var e := exp(-t * 4.5)
		var gate := 1.0 if fposmod(sin(t * 83.0) * 91.7, 1.0) > 0.35 else 0.2
		out[i] = e * gate * (0.35 * (randf() * 2.0 - 1.0) + 0.3 * sin(TAU * 120.0 * t))
	var click := int(rate * 0.55)
	for k in range(click, mini(n, click + 90)):
		out[k] += 0.6 * (randf() * 2.0 - 1.0) * (1.0 - float(k - click) / 90.0)
	return _pcm(out, rate)
