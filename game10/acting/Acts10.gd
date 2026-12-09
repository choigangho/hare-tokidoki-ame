class_name Acts10
## 장면표 동작 단계(act·companion·hands·body·door) — AsaActs 옮김.
## 감독이 모르는 단계를 handle_step 에 넘김. 0 = 모름, 1 = 진행 중, 2 = 끝.

static func fig(id: String) -> Figure10:
	var tree := Engine.get_main_loop() as SceneTree
	for n in tree.get_nodes_in_group(id):
		if n is Figure10:
			return n
	return null


static func acting(f: Figure10) -> Acting10:
	return f.acting if f else null


static func player() -> Player10:
	return Player10.shared


static func pace() -> Pace10:
	return Pace10.shared


static func on_chapter(era: int) -> void:
	var p := player()
	if p == null:
		return
	if pace():
		pace().set_era(era)
	if p.hands:
		p.hands.set_sleeve("coat" if era >= 2036 else "shirt")
		p.hands.set_umbrella_color(Color(0.05, 0.05, 0.06))
		p.hands.set_pose("none")
	p.speed_cap = 0.0
	p.set_stop_near(Vector3.ZERO, 0.0)
	if p.sitting:
		p.stand_up()
	var tree := Engine.get_main_loop() as SceneTree
	for n in tree.get_nodes_in_group("figures"):
		if n is Figure10 and n.acting:
			n.acting.stop(0.1)
			n.acting.set_companion({"on": false, "side": 1.0, "dist": 0.45, "face_player": false})


static func on_camera_raise(a: float) -> void:
	var p := player()
	if p:
		p.set_camera_raise(a)
		if p.hands:
			p.hands.set_camera_raise(a)


static func _v3(step: Dictionary, k: String):
	var a = step.get(k)
	if a is Array and a.size() >= 3:
		return U.p(a)        # 장면표 좌표는 언리얼 cm
	return null


## 장면표 한 단계. t = 단계 시작 뒤 지난 초.
static func handle_step(step: Dictionary, t: float, dt: float) -> int:
	var kind := str(step.get("t", ""))
	var first := t <= dt + 0.0001
	match kind:
		"act":
			var a := acting(fig(str(step.get("id", "shiori"))))
			if a == null:
				return 2
			var anim := str(step.get("anim", ""))
			if first:
				if bool(step.get("stop", false)) or anim == "":
					a.stop()
				else:
					a.play(anim)
				if anim == "kiss":     # 한 걸음 다가와 짧게 — 흔들림·소리·암전 없음
					a.set_companion({"on": true, "side": 0.0, "dist": 0.34, "face_player": true})
			if anim == "kiss":
				if t > 1.05:
					var c := a.get_companion()
					c["dist"] = 0.85
					a.set_companion(c)
				return 2 if t > 1.5 else 1
			return 2 if (not bool(step.get("wait", false)) or not a.is_busy()) else 1
		"companion":
			var a := acting(fig(str(step.get("id", "shiori"))))
			if a:
				var side_s := str(step.get("side", "right"))
				var side := -1.0 if side_s == "left" else (0.0 if side_s == "front" else 1.0)
				a.set_companion({
					"on": bool(step.get("on", true)), "side": side,
					"dist": float(step.get("dist", 70.0 if side == 0.0 else 45.0)) / 100.0,
					"face_player": bool(step.get("face_player", false))})
			return 2
		"hands":
			var p := player()
			var h: Hands10 = p.hands if p else null
			if h:
				var act := str(step.get("act", ""))
				if act != "":
					if first:
						h.play_action(act)
					return 2 if (not bool(step.get("wait", false)) or (not first and not h.is_acting())) else 1
				if first:
					var sl := str(step.get("sleeve", ""))
					if sl != "":
						h.set_sleeve(sl)
					h.set_pose(str(step.get("pose", "none")), float(step.get("sec", 0.0)))
			return 2 if (not bool(step.get("wait", false)) or t >= float(step.get("sec", 0.0))) else 1
		"body":
			var p := player()
			var d := str(step.get("do", ""))
			if p and first:
				var at = _v3(step, "at")
				var face = _v3(step, "face")
				match d:
					"sit":
						if at != null:
							p.sit_at(at, face if face != null else at + Vector3(0, 0, -1),
								float(step.get("eye", 78.0)) / 100.0, float(step.get("min", 1.5)))
					"stand": p.stand_up()
					"slip": p.slip()
					"nod": p.nod(float(step.get("deg", 12.0)))
					"cap": p.speed_cap = float(step.get("speed", 0.0)) / 100.0
					"stop_near":
						if at != null:
							p.set_stop_near(at, float(step.get("r", 150.0)) / 100.0, float(step.get("ramp", 600.0)) / 100.0)
					"free":
						p.speed_cap = 0.0
						p.set_stop_near(Vector3.ZERO, 0.0)
					"pace_echo":
						if pace():
							pace().echo(float(step.get("hold", 4.0)), float(step.get("fade", 3.0)))
					"posture": p.auto_posture = bool(step.get("on", true))
					_: push_warning("[asa] 모르는 몸 동작 %s" % d)
			if d == "sit" and bool(step.get("wait", false)):
				return 2 if (p == null or not p.sitting) else 1
			if d == "slip":
				return 2 if t > 1.9 else 1
			return 2
		"door":
			var tag := str(step.get("tag", ""))
			var tree := Engine.get_main_loop() as SceneTree
			for n in tree.get_nodes_in_group("doors"):
				if n is Door10 and (n.tag == tag or n.is_in_group(tag)):
					if step.has("locked"):
						n.set_locked(bool(step["locked"]))
					if step.has("open"):
						n.set_open(bool(step["open"]))
			return 2
	return 0
