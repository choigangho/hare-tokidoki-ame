class_name Bunker10
extends RefCounted
## 2036 방공호 시퀀스(대사·글자·표시 없음, 라오어2 농장 문 장면 같은 결). 사용자가 쓴 순서 그대로:
##  1) 철문 안(진짜 방공호 창고 SB:kura)으로 걸어 들어감. 뒤에서 문이 닫힘. 아무 데도 옮겨지지 않음.
##  2) 어둡다. 불·손전등을 켜 보려 하지만 안 켜짐(딸깍).
##  3) 흐느끼는 숨소리가 들리기 시작함. 돌아다녀도 발에 걸리는 것도, 잘 보이는 것도 없음.
##  4) 한참 뒤 불이 켜지면(F·클릭, 안 눌러도 저절로) 소리가 멎음.
##  5) 지지직 하고 불이 꺼지면 소리가 더 가까이서 돌아옴.
##  6) 손전등이 저절로 깜빡이며 켜지고, 벽 쪽으로 웅크린 2026년의 시오리(등)가 보임.
##  7) 다가가면 불이 한 번 나가며 소리가 뚝 끊기고, 다시 켜지면 그녀는 없음(사라짐). 방이 조금 밝아지고 문이 열림.
## 나타남·사라짐: 그녀는 처음 불이 켜졌을 때(4)는 없음 → 손전등 깜빡임(6)에서 처음 나타남 → 끝에서 사라짐.
## 장면표 단계: {"t":"bunker"}  — 감독이 Trial10.handle_step 으로 넘김. 좌표: 설계 m (x, y, z) → Godot (x, z, -y).

const DOOR := Vector3(111.5, 17.4, -146.2)        # 倉庫 철문(남쪽 벽 가운데), 안쪽은 -Z
const FAR := Vector3(112.2, 17.4, -150.4)          # 웅크린 자리(안쪽 끝)
const SOB_START_AFTER := 4.5

static var phase := 0
static var guide_i := -1
static var ph_t := 0.0
static var light: SpotLight3D
static var bulb: OmniLight3D
static var sob: AudioStreamPlayer3D
static var sfx: AudioStreamPlayer
static var door_pivot: Node3D
static var fig: Figure10
static var key_prev := false
static var amb := 0.0
static var sob_vol := 0.0
static var flick_t := 0.0
static var tries := 0
static var log_data := {}
static var shot_dir := ""
static var shot_done := {}
static var _last_phase := -1
static var _streams := {}
static var hidden_lights: Array = []
static var sobbing_t := 0.0


static func _pressed_edge() -> bool:
	var press := Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var edge := press and not key_prev
	key_prev = press
	return edge


static func _inside(pl: Player10) -> bool:
	var p := pl.global_position
	return p.z < DOOR.z - 0.7 and absf(p.x - DOOR.x) < 1.6 and absf(p.y - DOOR.y) < 2.0


static func run(dir: Director10, _step: Dictionary, t: float, first: bool, dt: float) -> int:
	var pl := dir.player()
	if first:
		phase = 0; guide_i = -1; ph_t = 0.0; tries = 0; sob_vol = 0.0; flick_t = 0.0; sobbing_t = 0.0
		log_data = {"tried_light": 0, "light_on_by_player": false, "reached_her": false}
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--trial-shot="):
				shot_dir = a.substr(13)
		_build(dir, pl)
	ph_t += dt
	if phase != _last_phase:
		_last_phase = phase
		print("[trial] 방공호 단계 %d" % phase)
	var edge := _pressed_edge()
	match phase:
		0:                                         # 철문 안으로 걸어 들어오는 중
			# 골목 끝 철문(경로 26번) 앞에 서면 입력을 잠그고 땅속 길을 같은 걸음으로 걸어 줌(끊김·순간이동 없음).
			# 땅속 길은 아직 충돌이 막혀 있어 직접 걸음.
			if guide_i < 0 and dir.route_p.size() > 38 and pl.global_position.distance_to(dir.route_p[26]) < 1.6:
				guide_i = 27; pl.lock_move = true
			if guide_i >= 0 and guide_i < 39:
				var wp: Vector3 = dir.route_p[38] if guide_i >= 37 else dir.route_p[guide_i]
				pl.global_position = pl.global_position.move_toward(wp, 1.3 * dt)
				pl.velocity = Vector3.ZERO
				var look := wp - pl.global_position; look.y = 0.0
				if look.length() > 0.2: pl.yaw = lerp_angle(pl.yaw, atan2(-look.x, -look.z), 2.0 * dt)
				if pl.global_position.distance_to(wp) < 0.05:
					guide_i = 38 if guide_i == 36 else guide_i + 1
					if guide_i >= 39: pl.lock_move = false
			elif dir.auto:
				pl.global_position = pl.global_position.move_toward(Vector3(DOOR.x, pl.global_position.y, DOOR.z - 1.6), 1.6 * dt)
			if _inside(pl):
				phase = 1; ph_t = 0.0
				_door_shut()
				_dark(dir)
		1:                                         # 뒤에서 문이 닫히고 암흑. 불이 안 켜짐
			_apply_dark(dir)
			light.light_energy = 0.0
			if edge:
				_dead_click()
			if ph_t > SOB_START_AFTER:
				phase = 2; ph_t = 0.0
		2:                                         # 흐느낌 시작(멀리서 조금씩 커짐). 돌아다녀도 아무것도 없음
			_apply_dark(dir)
			sobbing_t += dt
			sob_vol = lerpf(0.12, 0.8, clampf(sobbing_t / 14.0, 0.0, 1.0))
			if edge:
				if sobbing_t < 14.0:
					_dead_click()
				else:
					log_data["light_on_by_player"] = true
					phase = 3; ph_t = 0.0
			elif sobbing_t > 26.0:
				phase = 3; ph_t = 0.0
		3:                                         # 불이 켜짐: 소리가 뚝 멎음
			_apply_dark(dir)
			if ph_t < 0.25:
				_flicker(dt, 0.6)
			else:
				light.light_energy = 3.0
			sob_vol = move_toward(sob_vol, 0.0, dt * 8.0)
			if ph_t > 2.0:
				phase = 4; ph_t = 0.0
				_play("buzz")
		4:                                         # 지지직 꺼짐: 소리가 더 가까이서 돌아옴
			_apply_dark(dir)
			light.light_energy = 0.0
			sob_vol = lerpf(0.0, 1.15, clampf((ph_t - 0.9) / 1.6, 0.0, 1.0))
			if ph_t > 4.0:
				phase = 5; ph_t = 0.0
				fig.visible = true
				fig.set_process(false)
				_play("buzz")
		5:                                         # 손전등이 저절로 깜빡이며 켜짐: 웅크린 시오리
			_apply_dark(dir)
			sob_vol = 1.15
			_flicker(dt, 0.55)
			if ph_t > 2.2:
				light.light_energy = 3.0
				if shot_dir != "" and not shot_done.has("reveal") and ph_t > 3.0:
					_shot(dir, "reveal")
			if dir.auto:
				pl.global_position = pl.global_position.move_toward(FAR + Vector3(0, 0.05, 2.0), 1.4 * dt)
			if U.dist2d(pl.global_position, FAR) < 2.4 and ph_t > 2.5:
				phase = 6; ph_t = 0.0
				log_data["reached_her"] = true
		6:                                         # 끝: 다가가면 불이 한 번 나가고(소리도 뚝), 다시 켜지면 그녀는 없음. 방이 조금 밝아지고 문이 열림
			if ph_t < 0.7:
				light.light_energy = 0.0
				sob_vol = 0.0
				if ph_t > 0.3: fig.visible = false
			else:
				light.light_energy = 3.0
				var u := ph_t - 0.7
				amb = lerpf(0.0, 0.2, clampf(u / 6.0, 0.0, 1.0))
				bulb.light_energy = lerpf(0.0, 0.9, clampf(u / 6.0, 0.0, 1.0))
				if door_pivot:
					door_pivot.rotation.y = lerpf(0.0, deg_to_rad(-105.0), smoothstep(6.0, 10.0, u))
				if u > 3.0 and shot_dir != "" and not shot_done.has("end"):
					_shot(dir, "end")
			_apply_dark(dir)
			if ph_t > 13.0:
				dir.fade_to = 1.0; dir.fade_spd = 0.6
				phase = 7; ph_t = 0.0
		7:
			if dir.fade_a >= 0.99 or ph_t > 4.0:
				_leave(dir)
				log_data["tried_light"] = tries
				Trial10.log["bunker"] = log_data
				return 2
	if sob:
		sob.volume_db = linear_to_db(maxf(0.0001, sob_vol * 0.8))
	if fig and fig.visible:
		_crouch(fig)
	return 1


# ------------------------------------------------------------------ 준비(방은 진짜 창고를 씀)
static func _build(dir: Director10, pl: Player10) -> void:
	_streams = {"sob": _make_sob(), "buzz": _make_buzz(), "thud": _make_thud(), "click": _make_click()}
	fig = dir.fig("shiori")
	fig.visible = false
	dir._set_mode("shiori", Director10.Mode.HIDDEN)
	fig.set_umbrella(false)
	fig.global_position = dir.ground(FAR, 1.0, 3.0)
	fig.rotation.y = 0.0                                  # 안쪽 벽(-Z)을 봄 → 플레이어에겐 등
	# 철문(열린 채로 기다림 → 지나가면 닫힘): 돌쩌귀 기준으로 돌려 닫음
	door_pivot = Node3D.new(); door_pivot.name = "BunkerDoorSlab"
	dir.add_child(door_pivot)
	door_pivot.global_position = Vector3(DOOR.x - 0.5, DOOR.y, DOOR.z)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.0, 1.95, 0.1)
	m.mesh = bm; m.position = Vector3(0.5, 0.975, 0.0)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.2, 0.17, 0.14); mat.roughness = 0.9; mat.metallic = 0.2
	m.material_override = mat
	door_pivot.add_child(m)
	var body := StaticBody3D.new(); body.position = m.position
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bm.size; cs.shape = sh
	body.add_child(cs); door_pivot.add_child(body)
	door_pivot.visible = false
	cs.set_deferred("disabled", true)
	door_pivot.set_meta("cs", cs)
	door_pivot.rotation.y = deg_to_rad(-105.0)            # 열린 상태
	# 불
	bulb = OmniLight3D.new(); bulb.omni_range = 5.0; bulb.light_energy = 0.0; bulb.light_color = Color(1.0, 0.82, 0.55)
	bulb.position = Vector3(DOOR.x, DOOR.y + 2.0, DOOR.z - 2.4); dir.add_child(bulb)
	bulb.global_position = Vector3(DOOR.x, DOOR.y + 2.0, DOOR.z - 2.4)
	light = SpotLight3D.new(); light.spot_range = 9.0; light.spot_angle = 38.0; light.spot_angle_attenuation = 0.8
	light.light_energy = 0.0; light.light_color = Color(1.0, 0.95, 0.85); light.shadow_enabled = true
	pl.head.add_child(light)
	light.rotation = Vector3.ZERO
	sob = AudioStreamPlayer3D.new(); sob.stream = _streams["sob"]; sob.unit_size = 3.0; sob.max_distance = 30.0
	sob.volume_db = -80.0
	dir.add_child(sob)
	sob.global_position = FAR + Vector3(0, 0.7, 0)
	sob.play()
	sfx = AudioStreamPlayer.new(); sfx.volume_db = -3.0; dir.add_child(sfx)
	print("[trial] 방공호 준비(진짜 창고 안으로 걸어 들어감)")


static func _door_shut() -> void:
	door_pivot.visible = true
	door_pivot.rotation.y = 0.0
	(door_pivot.get_meta("cs") as CollisionShape3D).set_deferred("disabled", false)
	_play("thud")


static func _dark(dir: Director10) -> void:
	dir.mute = true                                   # 바깥 빗소리 끊김
	for n in dir.get_tree().get_nodes_in_group("set_light"):
		if n is Light3D and (n as Light3D).visible:
			(n as Light3D).visible = false
			hidden_lights.append(n)


static func _apply_dark(dir: Director10) -> void:
	dir.env.ambient_light_energy = amb
	dir.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if amb < 0.05 else Environment.REFLECTION_SOURCE_SKY
	dir.env.fog_enabled = false
	if dir.sun: dir.sun.visible = false


static func _leave(dir: Director10) -> void:
	dir.sun.visible = true
	dir.env.fog_enabled = true
	dir.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	dir.apply_sky(dir.sky_cur)
	dir.mute = false
	for n in hidden_lights:
		if is_instance_valid(n): (n as Light3D).visible = true
	hidden_lights.clear()
	for n in [light, bulb, sob, sfx, door_pivot]:
		if is_instance_valid(n): n.queue_free()
	if fig:
		fig.visible = false; fig.set_process(true)
	fig = null


# ------------------------------------------------------------------ 불·소리·몸짓
static func _flicker(dt: float, density: float) -> void:
	flick_t += dt
	var r := fposmod(sin(flick_t * 41.0) * 93.7 + sin(flick_t * 17.3) * 51.1, 1.0)
	light.light_energy = 3.0 if r > density else 0.15


static func _dead_click() -> void:
	tries += 1
	light.light_energy = 0.0
	_play("click")


static func _play(n: String) -> void:
	if sfx:
		sfx.stream = _streams[n]
		sfx.play()


static func _crouch(f: Figure10) -> void:
	var s := f.scl
	f.body.position = U.b(0, 0, -34.0 * s)
	f.body.rotation = Vector3(deg_to_rad(-38.0), 0, 0)
	U.set_rot(f.leg_l, 105, 0, 0); U.set_rot(f.leg_r, 105, 0, 0)
	U.set_rot(f.arm_l, 70, 0, -10); U.set_rot(f.arm_r, 70, 0, 10)
	var breath := sin(Time.get_ticks_msec() * 0.0125) * (1.6 if phase < 6 else 0.5)
	f.body.rotation.x += deg_to_rad(breath * 0.4)
	if f.head: f.head.rotation.x = deg_to_rad(40.0)


static func _shot(dir: Director10, n: String) -> void:
	shot_done[n] = true
	DirAccess.make_dir_recursive_absolute(shot_dir)
	dir.get_viewport().get_texture().get_image().save_png("%s/bunker_%s.png" % [shot_dir, n])
	print("[trial] 사진 bunker_%s" % n)


# ------------------------------------------------------------------ 소리(코드로 합성, 임시)
static func _pcm(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## 2극 공명 필터(목소리 모음 소리 내기): y = x·g + 2r·cosθ·y1 − r²·y2
class Res:
	var a1 := 0.0
	var a2 := 0.0
	var g := 0.0
	var y1 := 0.0
	var y2 := 0.0
	func _init(f: float, bw: float, rate: float) -> void:
		var r := exp(-PI * bw / rate)
		a1 = 2.0 * r * cos(TAU * f / rate)
		a2 = -r * r
		g = 1.0 - r
	func step(x: float) -> float:
		var y := g * x + a1 * y1 + a2 * y2
		y2 = y1; y1 = y
		return y


## 흐느낌: 목이 메는 낮은 "으…" 한 번, 짧게 끊어 "…읍" 한 번, 떨며 들이쉬는 숨. 주기 2~2.6초
static func _make_sob() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 16.0)
	var out := PackedFloat32Array(); out.resize(n)
	var f1 := Res.new(560.0, 110.0, rate); var f2 := Res.new(1250.0, 160.0, rate); var f3 := Res.new(2500.0, 250.0, rate)
	var h1 := Res.new(1700.0, 700.0, rate)
	var ph := 0.0
	var cyc := 0
	var c0 := 0.0
	var clen := 2.2
	for i in n:
		var t := float(i) / rate
		if t >= c0 + clen:
			c0 += clen; cyc += 1
			clen = 2.0 + 0.6 * fposmod(sin(cyc * 7.77) * 43758.5, 1.0)
		var p := t - c0
		var env := 0.0
		var f0 := 0.0
		var breathy := 0.0
		if p < 0.62:                                     # 으…(떨며 내려가는 소리)
			env = pow(sin(PI * p / 0.62), 1.4) * (0.75 + 0.25 * sin(p * 55.0))
			f0 = 250.0 - 55.0 * p / 0.62 + 6.0 * sin(p * 60.0)
			breathy = 0.35
		elif p > 0.78 and p < 1.02:                      # …읍(짧게 끊김)
			var u := (p - 0.78) / 0.24
			env = pow(sin(PI * u), 1.1) * 0.7
			f0 = 215.0 + 18.0 * u
			breathy = 0.2
		var src := 0.0
		if env > 0.0:
			ph += f0 / rate
			ph -= floorf(ph)
			var jitter := 1.0 + 0.04 * (randf() - 0.5)
			src = (2.0 * ph - 1.0) * jitter + 0.5 * pow(maxf(0.0, 1.0 - 4.0 * ph), 2.0)
		var noise := randf() * 2.0 - 1.0
		var voiced := f1.step(src) * 1.0 + f2.step(src) * 0.55 + f3.step(src) * 0.18
		var asp := h1.step(noise) * breathy
		var s := env * (voiced * 2.2 + asp * 1.2)
		if p > 1.55 and p < clen - 0.08:                 # 떨며 들이쉬는 숨
			var u2 := (p - 1.55) / (clen - 1.63)
			s += pow(sin(PI * u2), 1.5) * h1.step(noise) * 1.1 * (0.8 + 0.2 * sin(p * 48.0))
		out[i] = s * 0.5
	return _pcm(out, rate, true)


static func _make_buzz() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.8)
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / rate
		var e := exp(-t * 3.8)
		var gate := 1.0 if fposmod(sin(t * 83.0) * 91.7, 1.0) > 0.35 else 0.2
		out[i] = e * gate * (0.35 * (randf() * 2.0 - 1.0) + 0.3 * sin(TAU * 120.0 * t))
	var click := int(rate * 0.62)
	for k in range(click, mini(n, click + 90)):
		out[k] += 0.6 * (randf() * 2.0 - 1.0) * (1.0 - float(k - click) / 90.0)
	return _pcm(out, rate)


static func _make_thud() -> AudioStreamWAV:                 # 철문 닫히는 쿵 + 걸쇠
	var rate := 22050
	var n := int(rate * 1.4)
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / rate
		out[i] = exp(-t * 6.0) * (0.8 * sin(TAU * 52.0 * t) + 0.35 * (randf() * 2.0 - 1.0) * exp(-t * 25.0))
	for k in range(int(rate * 0.5), int(rate * 0.5) + 160):
		out[k] += 0.5 * (randf() * 2.0 - 1.0) * (1.0 - float(k - int(rate * 0.5)) / 160.0)
	return _pcm(out, rate)


static func _make_click() -> AudioStreamWAV:                # 안 켜지는 손전등 딸깍
	var rate := 22050
	var n := int(rate * 0.12)
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / rate
		out[i] = exp(-t * 60.0) * (randf() * 2.0 - 1.0) * 0.7
	return _pcm(out, rate)
