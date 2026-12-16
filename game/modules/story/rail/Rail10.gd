class_name Rail10
extends Node3D
## 朝霧線(가상, 단선 비전화) — 선로·승강장·건널목 A(범위 밖 서쪽)와 기동차 2량 운행.
## 자료는 tools/rail/make_rail.py 가 modules/story/data/rail/ 에 만듦(rail.json·SM_*.glb·sfx/*.wav).
## 운행: 두 방향 번갈아(2026 약 4분, 2030 뒤 약 8분, 게임 시간 줄임), 역(x 262)에서 25초 섬.
## 장면이 부르면(Director10 fx "train" → call_group("rail10", "story_pass", 초)) 플레이어 가장 가까운 선로로 곧 지나감.

static var shared: Rail10

const DIR := "res://modules/story/data/rail/"
const WARN_M := 120.0          # 건널목 종이 울리기 시작하는 거리(앞머리 → 건널목)
const CLEAR_M := 6.0           # 꼬리가 지나고 이만큼 가면 차단봉 올림
const ACCEL := 0.8             # m/s²
const JOINT_M := 25.0          # 레일 이음매 간격(덜컹 소리)

var pts := PackedVector3Array()      # Godot 좌표
var ss := PackedFloat32Array()       # 누적 길이
var total := 0.0
var car_len := 19.8
var gap := 0.9
var sta_s := 0.0
var dwell := 25.0
var v_line := 13.0
var cross_s := -1.0
var period := 240.0
var timer := 20.0                    # 첫 기차
var next_dir := -1                   # -1 = 서쪽으로(터널에서 나옴)
var trains: Array[Dictionary] = []
var car_scene: PackedScene
var lamp_a: StandardMaterial3D
var lamp_b: StandardMaterial3D
var arms: Array[Node3D] = []
var arm_t := 0.0                     # 0 = 올림, 1 = 내림
var bell: AudioStreamPlayer3D
var bell_on := false
var blink := 0.0
var s_diesel: AudioStream
var s_clack: AudioStream
var s_horn: AudioStream
var s_brake: AudioStream
var ok := false
var pose_cross := false


func _init() -> void:
	shared = self
	add_to_group("rail10")


func _ready() -> void:
	var d = U.json(DIR + "rail.json")
	if not (d is Dictionary):
		push_warning("[rail10] %srail.json 없음 — python3 tools/rail/make_rail.py" % DIR)
		return
	for p: Array in d["pts"]:
		pts.append(Vector3(float(p[0]), float(p[2]), -float(p[1])))
	for v in d["s"]:
		ss.append(float(v))
	total = ss[ss.size() - 1]
	car_len = float(d.get("car_len", 19.8)); gap = float(d.get("gap", 0.9))
	var st: Dictionary = d.get("station", {})
	sta_s = float(st.get("s", total * 0.75)); dwell = float(st.get("dwell", 25.0))
	var sp: Dictionary = d.get("speed", {})
	v_line = float(sp.get("line", 13.0))
	var per: Dictionary = d.get("period", {})
	var era := 2026
	if Director10.shared: era = Director10.shared.cur_era
	period = float(per.get("2036" if era >= 2030 else "2026", 240.0))
	_load_mesh("SM_Rail.glb", self)
	car_scene = load(DIR + "SM_Train_car.glb") as PackedScene
	s_diesel = _loop_wav("train_diesel_loop.wav")
	s_clack = load(DIR + "sfx/train_clack.wav") as AudioStream
	s_horn = load(DIR + "sfx/train_horn.wav") as AudioStream
	s_brake = load(DIR + "sfx/train_brake.wav") as AudioStream
	var cr: Dictionary = d.get("crossing", {})
	if cr.has("s"):
		cross_s = float(cr["s"])
		var arm_ps := load(DIR + "SM_Rail_arm.glb") as PackedScene
		for a: Dictionary in cr.get("arms", []):
			var pv: Array = a["pivot"]; var dv: Array = a["dir"]
			var n := Node3D.new()
			n.position = Vector3(float(pv[0]), float(pv[2]), -float(pv[1]))
			var x := Vector3(float(dv[0]), 0.0, -float(dv[1])).normalized()
			n.basis = Basis(x, Vector3.UP, x.cross(Vector3.UP))
			if arm_ps: n.add_child(arm_ps.instantiate())
			add_child(n); arms.append(n)
		bell = AudioStreamPlayer3D.new()
		var at: Array = cr["at"]
		bell.position = Vector3(float(at[0]), float(at[2]) + 3.0, -float(at[1]))
		bell.stream = _loop_wav("crossing_bell_loop.wav")
		bell.unit_size = 14.0; bell.max_distance = 420.0; bell.volume_db = -4.0
		add_child(bell)
	_set_arms(0.0)
	ok = pts.size() > 2 and car_scene != null
	for a: String in OS.get_cmdline_user_args():      # 사진 찍기용: --rail-pose=앞머리 s(서쪽으로 선 채), 건널목 내림
		if a.begins_with("--rail-pose=") and ok:
			var t := spawn(-1, float(a.get_slice("=", 1)), false, 0.0)
			t["phase"] = "hold"; timer = 1e9; pose_cross = true
	print("[rail10] 선로 %.0f m, 역 s %.0f, 건널목 s %.0f, 간격 %.0f 초" % [total, sta_s, cross_s, period])


func _load_mesh(f: String, parent: Node) -> void:
	var ps := load(DIR + f) as PackedScene
	if ps == null: return
	var r := ps.instantiate()
	parent.add_child(r)
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nm := m.resource_name if m else ""
			if m is StandardMaterial3D:
				m.cull_mode = BaseMaterial3D.CULL_DISABLED      # 손으로 쌓은 면(옹벽·터널 입구)이 어느 쪽에서도 보이게
			if nm == "RL_lampA" or nm == "RL_lampB":
				var lm := StandardMaterial3D.new()
				lm.albedo_color = Color(0.35, 0.04, 0.04)
				lm.emission_enabled = true; lm.emission = Color(1.0, 0.12, 0.08); lm.emission_energy_multiplier = 0.0
				mi.set_surface_override_material(i, lm)
				if nm == "RL_lampA": lamp_a = lm
				else: lamp_b = lm
			elif nm == "RL_rail" or nm == "RL_railtop" or nm == "RL_steel":
				var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				sm.metallic = 0.85 if nm == "RL_railtop" else 0.5
				sm.roughness = 0.35 if nm == "RL_railtop" else 0.7
				mi.set_surface_override_material(i, sm)


func _loop_wav(f: String) -> AudioStream:
	var w := load(DIR + "sfx/" + f) as AudioStreamWAV
	if w == null: return null
	w = w.duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * float(w.mix_rate))
	return w


# ------------------------------------------------------------------ 선로 위 자리
func at_s(s: float) -> Vector3:
	s = clampf(s, 0.0, total)
	var lo := 0; var hi := ss.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if ss[mid] <= s: lo = mid
		else: hi = mid
	var f := (s - ss[lo]) / maxf(ss[hi] - ss[lo], 1e-4)
	return pts[lo].lerp(pts[hi], f)


func nearest_s(p: Vector3) -> float:
	var best := 1e9; var bs := 0.0
	for i in pts.size():
		var dd := Vector2(pts[i].x - p.x, pts[i].z - p.z).length_squared()
		if dd < best: best = dd; bs = ss[i]
	return bs


# ------------------------------------------------------------------ 기차
func spawn(dir: int, s_head: float, stop := true, v0 := -1.0) -> Dictionary:
	var t := {"dir": dir, "s": s_head, "v": v_line if v0 < 0.0 else v0, "stop": stop, "phase": "run",
			"wait": 0.0, "joint": 0.0, "horned_x": false, "cars": [], "eng": null}
	var root := Node3D.new()
	root.name = "Train"
	add_child(root)
	t["root"] = root
	for k in 2:
		var c := car_scene.instantiate() as Node3D
		root.add_child(c)
		(t["cars"] as Array).append(c)
		_light_car(c)
	var eng := AudioStreamPlayer3D.new()
	eng.stream = s_diesel; eng.unit_size = 10.0; eng.max_distance = 500.0; eng.volume_db = -2.0
	root.add_child(eng); eng.play()
	t["eng"] = eng
	trains.append(t)
	_place(t)
	return t


func _light_car(c: Node) -> void:
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nm := m.resource_name if m else ""
			if nm in ["TR_head", "TR_tail", "TR_sign"]:
				var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				sm.emission_enabled = true
				sm.emission = sm.albedo_color
				sm.emission_energy_multiplier = 1.6 if nm == "TR_head" else (0.8 if nm == "TR_tail" else 0.6)
				mi.set_surface_override_material(i, sm)
			elif nm == "TR_glass":
				var g := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				g.metallic = 0.6; g.roughness = 0.08
				mi.set_surface_override_material(i, g)
			elif nm == "TR_body" or nm == "TR_door" or nm == "TR_band":
				var b := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				b.roughness = 0.45
				mi.set_surface_override_material(i, b)


## 앞머리 s 에서 뒤로 차 두 량을 놓음(대차 두 점을 이은 방향으로 기울기·곡선 따름)
func _place(t: Dictionary) -> void:
	var dir: int = t["dir"]; var s: float = t["s"]
	var cars: Array = t["cars"]
	for k in cars.size():
		var mid := s - dir * (car_len * 0.5 + k * (car_len + gap))
		var a := at_s(mid - dir * 7.0); var b := at_s(mid + dir * 7.0)
		var fwd := (b - a).normalized()
		if fwd.length() < 0.5: fwd = Vector3.RIGHT
		if k == 1: fwd = -fwd                       # 뒤 차는 운전대가 뒤를 봄
		var up := Vector3.UP
		var side := fwd.cross(up).normalized()
		up = side.cross(fwd).normalized()
		var c := cars[k] as Node3D
		c.global_transform = Transform3D(Basis(fwd, up, fwd.cross(up)), (a + b) * 0.5)
	var eng := t["eng"] as AudioStreamPlayer3D
	eng.global_position = at_s(s - dir * car_len * 0.5) + Vector3.UP * 1.0


func _tail(t: Dictionary) -> float:
	return float(t["s"]) - int(t["dir"]) * (car_len * 2.0 + gap)


func _process(dt: float) -> void:
	if not ok: return
	timer -= dt
	if timer <= 0.0 and trains.is_empty():
		timer = period
		if next_dir < 0: spawn(-1, total, true)
		else: spawn(1, 0.0, true)
		next_dir = -next_dir
	var gone: Array[Dictionary] = []
	for t: Dictionary in trains:
		_step(t, dt)
		var tail := _tail(t)
		if (int(t["dir"]) < 0 and tail < -2.0) or (int(t["dir"]) > 0 and tail > total + 2.0):
			gone.append(t)
	for t in gone:
		(t["root"] as Node).queue_free(); trains.erase(t)
	_crossing(dt)


func _step(t: Dictionary, dt: float) -> void:
	var dir: int = t["dir"]
	var v: float = t["v"]
	var stop_head := sta_s + dir * (car_len + gap * 0.5)          # 2량 가운데가 역 가운데에
	var to_stop: float = (stop_head - float(t["s"])) * dir
	match String(t["phase"]):
		"run":
			var target := v_line
			if bool(t["stop"]) and to_stop > 0.0:
				target = minf(v_line, sqrt(maxf(2.0 * ACCEL * to_stop, 0.0)) + 0.3)
				if to_stop < 22.0 and v > 4.0 and not t.get("braked", false):
					t["braked"] = true; _sfx(s_brake, at_s(float(t["s"])), -6.0)
				if to_stop < 0.3:
					t["phase"] = "dwell"; t["wait"] = dwell; v = 0.0
			v = move_toward(v, target, ACCEL * 1.5 * dt)
		"dwell":
			v = 0.0
			t["wait"] = float(t["wait"]) - dt
			if float(t["wait"]) <= 0.0:
				t["phase"] = "go"; t["stop"] = false
				_sfx(s_horn, at_s(float(t["s"])), -8.0)
		"hold":
			v = 0.0
		"go":
			v = move_toward(v, v_line, ACCEL * dt)
	t["v"] = v
	var ds := v * dt
	t["s"] = float(t["s"]) + dir * ds
	# 이음매 덜컹 + 엔진 소리 높낮이(속도·힘)
	t["joint"] = float(t["joint"]) + ds
	if float(t["joint"]) >= JOINT_M:
		t["joint"] = 0.0
		_sfx(s_clack, at_s(float(t["s"]) - dir * car_len), -4.0, clampf(v / v_line, 0.7, 1.15))
	var eng := t["eng"] as AudioStreamPlayer3D
	eng.pitch_scale = lerpf(0.78, 1.12, clampf(v / v_line, 0.0, 1.0)) + (0.08 if String(t["phase"]) == "go" else 0.0)
	# 건널목 앞 기적(서쪽으로 갈 때 한 번)
	if cross_s >= 0.0 and not bool(t["horned_x"]):
		var dx := (cross_s - float(t["s"])) * dir
		if dx > 0.0 and dx < 70.0:
			t["horned_x"] = true; _sfx(s_horn, at_s(float(t["s"])), -2.0)
	_place(t)


func _sfx(st: AudioStream, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if st == null: return
	var p := AudioStreamPlayer3D.new()
	p.stream = st; p.volume_db = db; p.pitch_scale = pitch
	p.unit_size = 12.0; p.max_distance = 450.0
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


# ------------------------------------------------------------------ 건널목
func _crossing(dt: float) -> void:
	if cross_s < 0.0: return
	var want := false
	for t: Dictionary in trains:
		var dir: int = t["dir"]
		var ahead := (cross_s - float(t["s"])) * dir          # 앞머리 → 건널목(양수 = 아직 안 옴)
		var behind := (cross_s - _tail(t)) * dir              # 꼬리 → 건널목(음수 = 다 지남)
		if ahead < WARN_M and behind > -CLEAR_M:
			if not (String(t["phase"]) == "dwell" and ahead > 40.0): want = true
	if pose_cross: want = true
	if want != bell_on:
		bell_on = want
		if bell:
			if want: bell.play()
			else: bell.stop()
	blink += dt
	var on_a := bell_on and fmod(blink, 0.84) < 0.42
	if lamp_a: lamp_a.emission_energy_multiplier = 3.5 if on_a else 0.0
	if lamp_b: lamp_b.emission_energy_multiplier = 3.5 if (bell_on and not on_a) else 0.0
	# 종 울리고 약 3초 뒤 6초에 걸쳐 내림, 다 지나면 4초에 올림
	arm_t = 1.0 if pose_cross else move_toward(arm_t, 1.0 if bell_on else 0.0, dt / (6.0 if bell_on else 4.0))
	_set_arms(arm_t)


func _set_arms(k: float) -> void:
	var ang := deg_to_rad(82.0) * (1.0 - smoothstep(0.0, 1.0, k))
	for n in arms:
		if n.get_child_count() > 0:
			(n.get_child(0) as Node3D).rotation = Vector3(0, 0, ang)


# ------------------------------------------------------------------ 장면(Director10 fx "train")
## sec 동안 머리 위로 지나가게: 플레이어에 가장 가까운 선로 점을 약 1초 뒤 앞머리가 지나도록 서쪽 기차를 띄움.
func story_pass(sec := 4.0) -> void:
	if not ok: return
	var who: Node3D = Player10.shared if Player10.shared else null
	var sp := nearest_s(who.global_position) if who else sta_s
	for t: Dictionary in trains:
		(t["root"] as Node).queue_free()
	trains.clear()
	var lead := v_line * 1.0
	spawn(-1, minf(sp + lead, total), false, v_line)
	timer = maxf(timer, sec + 60.0)
