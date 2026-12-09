class_name Trial10
extends RefCounted
## 대사 없는 시험판(2·3장) 전용 단계들. 장면표는 game10/trial/trial.json(tools/godot10/make_trial.py 가 만듦).
## 켜는 법: godot --path . -- --trial[=장면id]   (예: --trial=t2a)
## 감독(Director10)은 모르는 단계를 여기로 넘기고, 매 프레임 update() 를 부름. 화면에 길 표시·점수·느낌표 없음.
## 플레이어가 본 것은 조용히 log 에 쌓임(나중에 일지·노트가 읽음).

const DIR_TRIAL := "res://game10/trial/trial.json"

static var log := {}                 # 키 → 값(예: umbrella_girl → {looked_s, passed})
static var extras: Array = []        # 뛰는 마을 사람들
static var girl_look := 0.0
static var girl_s := 0.0
static var girl_hide := false
static var seed_i := 0
static var shot_dir := ""            # --trial-shot=폴더: 장면 순간마다 사진(클라우드 확인용)
static var shot_t := {}
static var crowd_t := -1.0


static func wanted() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--trial" or a.begins_with("--trial="):
			return true
	return false


## --trial 이면 시험판 장들만 돌림(장면표의 하늘·인물 표는 그대로 씀).
static func load_chapters() -> Array:
	if not wanted():
		return []
	var o = U.json(DIR_TRIAL)
	if not (o is Dictionary):
		push_error("[trial] trial.json 없음 — python3 tools/godot10/make_trial.py")
		return []
	var cs: Array = o.get("chapters", [])
	var first := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trial="):
			first = a.substr(8)
	var from_i := 0
	for i in cs.size():
		if str(cs[i].get("id", "")) == first:
			from_i = i
	print("[trial] 시험판 %d 장면(%s 부터)" % [cs.size(), cs[from_i].get("id", "?") if cs.size() else "-"])
	return cs.slice(from_i)


static func on_chapter(dir: Director10) -> void:
	for e in extras:
		if is_instance_valid(e["fig"]):
			(e["fig"] as Node).queue_free()
	extras.clear()
	girl_look = 0.0
	girl_hide = false
	seed_i = 0
	crowd_t = -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trial-shot="):
			shot_dir = a.substr(13)
			DirAccess.make_dir_recursive_absolute(shot_dir)


# ------------------------------------------------------------------ 단계
## 0 = 모름, 1 = 진행 중, 2 = 끝
static func handle_step(dir: Director10, step: Dictionary, t: float, dt: float) -> int:
	var first := t <= dt + 0.0001
	match str(step.get("t", "")):
		"crowd":
			if first:
				_spawn_crowd(dir, step)
			return 2
		"girl":
			return _girl(dir, step, t, first, dt)
		"trial_report":
			if first:
				DirAccess.make_dir_recursive_absolute("user://")
				var f := FileAccess.open("user://trial_log.json", FileAccess.WRITE)
				if f:
					f.store_string(JSON.stringify(log))
				print("[trial] 기록 %s" % JSON.stringify(log))
			return 2
	return 0


# ------------------------------------------------------------------ 투명 우산 아이(첫 만남)
static func _route_s_of(dir: Director10, p: Vector3) -> float:
	var best := 0
	var bd := 1e18
	for i in dir.route_p.size():
		var d := U.dist2d(dir.route_p[i], p)
		if d < bd:
			bd = d; best = i
	return dir.route_s[best]


static func _girl(dir: Director10, step: Dictionary, t: float, first: bool, dt: float) -> int:
	var f := dir.fig("shiori")
	var pl := dir.player()
	if first:
		var pos := dir.ground(U.p(step.get("at")), 3.0, 8.0)
		f.visible = true
		dir._set_mode("shiori", Director10.Mode.STAND)
		f.global_position = pos
		dir.fig_at["shiori"] = pos
		f.set_umbrella(true)
		var ahead: Vector3 = dir._route_at(_route_s_of(dir, pos) - 3.0)[0]     # 길 앞쪽(가는 쪽)을 바라보고 섬
		var toward: Vector3 = ahead if not U.bool_(step, "face_to_player", false) else pl.global_position
		dir.fig_face["shiori"] = toward
		f.rotation.y = U.yaw_of(U.flat(toward - pos))
		if U.bool_(step, "look_up", true) and f.head:
			f.head.rotation.x = deg_to_rad(38.0)            # 고개를 뒤로 젖혀 하늘을 봄
		girl_s = _route_s_of(dir, pos)
		girl_look = 0.0
		girl_hide = false
		# 걷기 안내는 숨기되(화살표·목표 없음) 시험 자동 걷기가 그녀 너머까지 가도록 목표만 둠
		var beyond: Vector3 = dir._route_at(girl_s + U.num(step, "pass_m", 5.0) + 3.0)[0]
		dir.goto_at = beyond; dir.goto_r = 2.0; dir.goto_on = true; dir.goto_i = -1
		print("[trial] 우산 아이 자리 %s (길 %.0f m 지점)" % [pos, girl_s])
	# 플레이어가 그녀를 봤는지(9 m 안에서 시선이 28° 안) — 표시는 안 하고 기록만
	var eye := pl.eye_pos()
	var to := (f.global_position + Vector3(0, 1.3, 0)) - eye
	if to.length() < 9.0:
		var ang := rad_to_deg(acos(clampf(pl.eye_dir().dot(to.normalized()), -1.0, 1.0)))
		if ang < 28.0:
			girl_look += dt
	var passed := dir.player_s > girl_s + U.num(step, "pass_m", 5.0)
	if passed or t > 150.0:
		log[str(step.get("key", "girl"))] = {"looked_s": snappedf(girl_look, 0.1), "passed": passed, "seen": girl_look >= 1.0}
		girl_hide = true
		print("[trial] 우산 아이: 본 시간 %.1f초 (%s)" % [girl_look, "봄" if girl_look >= 1.0 else "못 봄"])
		return 2
	return 1


# ------------------------------------------------------------------ 마을이 처마로 뜀
static func _crowd_fig(dir: Director10, id: String, i: int) -> Figure10:
	var cols := [Color(0.13, 0.15, 0.3), Color(0.2, 0.22, 0.26), Color(0.32, 0.18, 0.18), Color(0.2, 0.3, 0.24), Color(0.4, 0.36, 0.3)]
	var tops := [Color(0.92, 0.92, 0.9), Color(0.85, 0.88, 0.95), Color(0.9, 0.82, 0.7), Color(0.55, 0.62, 0.7)]
	var hairs := [Color(0.06, 0.05, 0.05), Color(0.12, 0.08, 0.06), Color(0.55, 0.55, 0.53)]
	var f := Figure10.new()
	dir.add_child(f)
	f.build(id, {"h": 150 + (i * 37) % 28, "skirt": cols[i % cols.size()], "top": tops[(i * 3) % tops.size()],
		"vest": cols[(i + 2) % cols.size()], "hair": hairs[(i * 5) % hairs.size()]})
	f.visible = false
	return f


static func _lane_pt(dir: Director10, s: float, lateral: float) -> Vector3:
	var a: Vector3 = dir._route_at(s)[0]
	var b: Vector3 = dir._route_at(s + 1.5)[0]
	var side := Vector3.UP.cross(U.flat(b - a).normalized())
	return a + side * lateral


static func _rnd(lo: float, hi: float) -> float:
	seed_i += 1
	return lo + (hi - lo) * fposmod(sin(seed_i * 12.9898 + 4.1) * 43758.5453, 1.0)     # 같은 입력 → 같은 장면


static func _spawn_crowd(dir: Director10, step: Dictionary) -> void:
	var to_r: Array = step.get("to_s", [7.0, 17.0])
	var ps := dir.player_s
	# 뒤에서 달려와 앞쪽 처마(길가 문)로 사라지는 사람들
	for i in int(step.get("behind", 4)):
		var f := _crowd_fig(dir, "x_run%d" % i, i)
		var side := 1.0 if i % 2 == 0 else -1.0
		var start := _lane_pt(dir, ps - _rnd(13.0, 19.0), side * _rnd(0.2, 0.9))
		var goal := _lane_pt(dir, ps + _rnd(float(to_r[0]) + 17.0, float(to_r[1]) + 21.0), -side * 2.3)
		extras.append({"fig": f, "kind": "run", "from": start, "to": goal, "spd": _rnd(3.7, 4.7), "delay": _rnd(0.0, 3.0) + i * 0.8, "t": 0.0, "pos": start})
	# 앞쪽 문에서 나와 몇 걸음 뛰어 맞은편 문으로 들어가는 사람(빨래·셔터)
	for j in int(step.get("doors", 2)):
		var f2 := _crowd_fig(dir, "x_door%d" % j, j + 7)
		var s0 := ps + _rnd(12.0, 24.0) + j * 9.0
		var side2 := -1.0 if j % 2 == 0 else 1.0
		var a := _lane_pt(dir, s0, side2 * 2.3)
		var b := _lane_pt(dir, s0 - _rnd(3.0, 6.0), -side2 * 2.3)
		extras.append({"fig": f2, "kind": "door", "from": a, "to": b, "spd": _rnd(2.6, 3.4), "delay": _rnd(1.5, 4.5) + j * 1.4, "t": 0.0, "pos": a})
	crowd_t = 0.0
	print("[trial] 마을 사람 %d명 뜀" % extras.size())


## 매 프레임(감독이 부름): 뛰는 사람들·우산 아이 숨기기
static func update(dir: Director10, dt: float) -> void:
	var pl := dir.player()
	if pl == null:
		return
	if shot_dir != "":
		_shots(dir, pl, dt)
	for k in range(extras.size() - 1, -1, -1):
		var e: Dictionary = extras[k]
		var f: Figure10 = e["fig"]
		if not is_instance_valid(f):
			extras.remove_at(k)
			continue
		e["t"] += dt
		if e["t"] < e["delay"]:
			continue
		if not f.visible:
			f.visible = true
			f.global_position = dir.ground(e["from"], 3.0, 8.0)
			e["pos"] = f.global_position
			if e["kind"] == "door" and Sound10.shared:
				Sound10.shared.play_fx("door_slide", 0.7, f.global_position)
		var pos: Vector3 = e["pos"]
		var d := U.flat(e["to"] - pos)
		var step_l := minf(d.length(), float(e["spd"]) * dt)
		pos += d.normalized() * step_l
		var np := dir.ground(pos, 3.0, 8.0)
		e["pos"] = pos
		f.place_at(np, step_l / maxf(dt, 0.001), dt)
		f.face_dir(d, dt, 12.0)
		if d.length() < 0.5:
			if Sound10.shared:
				Sound10.shared.play_fx("door_slide" if e["kind"] == "run" else "shutter_roll", 0.8, np)
			f.visible = false
			f.queue_free()
			extras.remove_at(k)
	# 지나온 우산 아이는 멀어지면(22 m) 사라짐 — 돌아봐도 길엔 빗줄기만
	if girl_hide:
		var g := dir.fig("shiori")
		if g.visible and U.dist2d(g.global_position, pl.global_position) > 22.0:
			g.visible = false
			dir._set_mode("shiori", Director10.Mode.HIDDEN)
			girl_hide = false


# ------------------------------------------------------------------ 확인용 사진(--trial-shot)
static func _snap(dir: Director10, name: String) -> void:
	if shot_t.has(name):
		return
	shot_t[name] = true
	var img := dir.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shot_dir, name])
	print("[trial] 사진 %s" % name)


static func _shots(dir: Director10, pl: Player10, dt: float) -> void:
	if dir.fade_a > 0.3:
		return
	if crowd_t >= 0.0:
		crowd_t += dt
		for e in extras:
			if is_instance_valid(e["fig"]) and (e["fig"] as Node3D).visible and crowd_t > 4.0 and U.dist2d(e["fig"].global_position, pl.global_position) < 9.0:
				pl.look_at_point(e["fig"].global_position + Vector3(0, 1.1, 0), 60.0)
				_snap(dir, "a_runner")
				break
		if crowd_t > 8.0: _snap(dir, "b_crowd_8s")
	var g := dir.fig("shiori")
	if g.visible and not girl_hide:
		var d := U.dist2d(g.global_position, pl.global_position)
		if d < 12.0 and not shot_t.has("c_girl_closeup"):
			var back: Vector3 = dir._route_at(girl_s - 5.0)[0]
			dir.teleport(back, g.global_position + Vector3(0, 1.3, 0))
			shot_t["_wait"] = 0.0
		if shot_t.has("_wait") and not shot_t.has("c_girl_closeup"):
			shot_t["_wait"] += dt
			pl.look_at_point(g.global_position + Vector3(0, 1.3, 0), 60.0)
			if shot_t["_wait"] > 0.7: _snap(dir, "c_girl_closeup")
		if d < 3.5: _snap(dir, "d_pass")
