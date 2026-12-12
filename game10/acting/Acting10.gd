class_name Acting10
extends Node
## 인물 동작(언리얼 AsaActing 이식). 감독이 {"t":"act","id":"shiori","anim":"sit_window"} 로 부름.
## 도형 인형의 팔·다리·몸을 걸음 흔들기 위에 덮어씀(부모 Figure10 의 _process 뒤: process_priority 10).
## 이름은 장면표(scenes_v10.json)의 shiori.anim 과 같음. 숫자는 도형 인형 기준 어림값.
## 자세: L·R = 팔 (pitch 앞으로 들기 +, yaw, roll 오른팔 바깥 +) 도, ll·lr = 다리 pitch, pitch = 몸 숙임(+ 앞), drop cm, umb = 우산 기울기.

enum { MASK_ARMS = 1, MASK_LEGS = 2, MASK_BODY = 4, MASK_ALL = 7 }
enum { PROP_CAM = 1, PROP_NOTE = 2, PROP_PENCIL = 4, PROP_TOWEL = 8, PROP_LANTERN = 16, PROP_FILM = 32, PROP_PHONE = 64, PROP_CARD = 128, PROP_KEY = 256 }

static var TABLE := {}

static func P(l := Vector3.ZERO, r := Vector3.ZERO, props := 0) -> Dictionary:
	return {"L": l, "R": r, "ll": 0.0, "lr": 0.0, "pitch": 0.0, "roll": 0.0, "yaw": 0.0, "drop": 0.0, "fwd": 0.0, "umb": 0.0, "props": props}

static func Bd(x: Dictionary, pitch: float, drop := 0.0, yaw := 0.0) -> Dictionary:
	var y := x.duplicate(); y["pitch"] = pitch; y["drop"] = drop; y["yaw"] = yaw; return y

static func Lg(x: Dictionary, l: float, r: float) -> Dictionary:
	var y := x.duplicate(); y["ll"] = l; y["lr"] = r; return y

static func Um(x: Dictionary, t: float) -> Dictionary:
	var y := x.duplicate(); y["umb"] = t; return y

static func lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}
	for k in a:
		if k == "props": r[k] = a[k] if t < 0.5 else b[k]
		else: r[k] = lerp(a[k], b[k], t)
	return r


static func _table() -> void:
	if not TABLE.is_empty(): return
	var D := Vector3.ZERO
	var FaceR := Vector3(105, 0, -28); var FaceL := Vector3(105, 0, 28)
	var ChestR := Vector3(55, 0, -30); var ChestL := Vector3(50, 0, 30)
	var LapR := Vector3(35, 0, -12); var LapL := Vector3(35, 0, 12)
	var ReachR := Vector3(85, 0, 0)
	var Z := P()
	var sit_step := func(props := 0, l := LapL, r := LapR) -> Dictionary: return Lg(Bd(P(l, r, props), 8.0, -40.0), 80.0, 75.0)
	var K := func(t: float, p: Dictionary) -> Array: return [t, p]
	var O := func(ch: int, amp: float, hz: float, t0 := 0.0, t1 := 1e9) -> Array: return [ch, amp, hz, t0, t1]
	var add := func(n: String, keys: Array, mask := MASK_ARMS, loop := false, osc := [], umb := 0, nxt := "") -> void:
		TABLE[n] = {"keys": keys, "mask": mask, "loop": loop, "osc": osc, "umb": umb, "next": nxt}
	var SS: Dictionary = sit_step.call()
	# 여는 장면
	add.call("wipe_hands", [K.call(0, P(Vector3(38, 0, 25), Vector3(38, 0, -25), PROP_TOWEL)), K.call(2.4, P(Vector3(38, 0, 25), Vector3(38, 0, -25), PROP_TOWEL))], MASK_ARMS, false, [O.call(1, 8, 2.2), O.call(2, 6, 2.2)])
	add.call("chin_point", [K.call(0, Bd(Z, 0)), K.call(0.35, Bd(Z, -9)), K.call(0.7, Bd(Z, 4)), K.call(1.2, Bd(Z, 0))], MASK_BODY)
	# 2장
	add.call("sit_window", [K.call(0, Lg(Bd(P(LapL, LapR, PROP_CAM), 4.0, 6.0), 85.0, 22.0))], MASK_ALL, true)
	add.call("shoot_then_write", [K.call(0, P(D, D, PROP_CAM)), K.call(0.5, P(FaceL, FaceR, PROP_CAM)), K.call(1.3, P(FaceL, FaceR, PROP_CAM)), K.call(1.7, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K.call(3.4, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K.call(3.8, Z)], MASK_ARMS, false, [O.call(1, 4, 6.0, 1.8, 3.3)])
	add.call("walk_slow_head_down", [K.call(0, Bd(Z, 9.0))], MASK_BODY, true)
	var sleep := Lg(Bd(P(Vector3(70, 0, 20), Vector3(70, 0, -20)), 62.0, -34.0), 88.0, 88.0)
	add.call("desk_sleep_then_up", [K.call(0, sleep)], MASK_ALL, true)
	add.call("stand_up", [K.call(0, sleep), K.call(0.35, Bd(Z, 4.0)), K.call(0.6, Z)], MASK_ALL)
	var duck := Bd(P(Vector3(20, 0, 0), Vector3(20, 0, 0)), 32.0, -16.0)
	add.call("duck", [K.call(0, Z), K.call(0.35, duck), K.call(1.9, duck), K.call(2.3, Z)], MASK_ARMS | MASK_BODY)
	add.call("palm_wall_pass", [K.call(0, Z), K.call(0.35, P(D, Vector3(25, 0, 70))), K.call(0.9, P(D, Vector3(25, 0, 70))), K.call(1.3, Z)])
	add.call("look_up_lower_camera", [K.call(0, P(FaceL, FaceR, PROP_CAM)), K.call(1.0, P(FaceL, FaceR, PROP_CAM)), K.call(1.4, Bd(P(D, D, PROP_CAM), -14.0)), K.call(2.6, Bd(P(D, D, PROP_CAM), -14.0)), K.call(3.0, P(D, D, PROP_CAM))], MASK_ARMS | MASK_BODY)
	add.call("turn_stop", [K.call(0, Z), K.call(0.4, P(D, Vector3(12, 0, -4))), K.call(1.6, P(D, Vector3(12, 0, -4)))], MASK_ARMS | MASK_BODY)
	add.call("raise_hand", [K.call(0, Z), K.call(0.3, P(D, Vector3(150, 0, 10))), K.call(0.9, P(D, Vector3(150, 0, 10))), K.call(1.2, Z)])
	# 3장
	add.call("run", [K.call(0, Bd(Z, 10.0))], MASK_BODY, true)
	var sd := Bd(P(FaceL, FaceR, PROP_CAM), 24.0)
	add.call("shoot_down", [K.call(0, Z), K.call(0.5, sd), K.call(2.0, sd), K.call(2.4, Z)], MASK_ARMS | MASK_BODY)
	add.call("umbrella_open_run", [K.call(0, Z), K.call(0.5, P(D, Vector3(55, 0, -8)))], MASK_ARMS, true, [], 1)
	var sb := Bd(P(FaceL, FaceR, PROP_CAM), -6.0, 0.0, 180.0)
	add.call("shoot_back", [K.call(0, Z), K.call(0.45, sb), K.call(1.8, sb), K.call(2.3, Z)], MASK_ARMS | MASK_BODY)
	add.call("wave", [K.call(0, Z), K.call(0.3, P(D, Vector3(150, 0, 12))), K.call(1.6, P(D, Vector3(150, 0, 12))), K.call(1.9, Z)], MASK_ARMS, false, [O.call(0, 18, 2.4, 0.3, 1.6)])
	add.call("duck_enter", [K.call(0, Z), K.call(0.5, Bd(P(Vector3(25, 0, 0), Vector3(25, 0, 0)), 42.0, -26.0))], MASK_ARMS | MASK_BODY, true)
	var pu := Bd(P(D, Vector3(172, 0, 6)), -6.0)
	add.call("point_up", [K.call(0, Z), K.call(0.4, pu), K.call(2.6, pu), K.call(3.0, Z)], MASK_ARMS | MASK_BODY)
	add.call("grab_wrist_pull", [K.call(0, Z), K.call(0.25, P(Vector3(-38, 0, 10), D))], MASK_ARMS, true)
	add.call("door_push", [K.call(0, Z), K.call(0.25, P(D, ReachR)), K.call(0.7, P(D, ReachR)), K.call(1.0, Z)])
	var fu := Bd(P(Vector3(10, 0, -16), Vector3(10, 0, 16)), -20.0)
	add.call("face_up_rain", [K.call(0, Z), K.call(0.5, fu), K.call(3.2, fu), K.call(3.7, Z)], MASK_ARMS | MASK_BODY)
	add.call("squeeze", [K.call(0, Z), K.call(0.4, Bd(P(Vector3(10, 0, 6), Vector3(10, 0, -6)), 4.0, 0.0, 80.0))], MASK_ARMS | MASK_BODY, true)
	add.call("lantern_off_on", [K.call(0, Z), K.call(0.3, P(D, Vector3(48, 0, -10), PROP_LANTERN))], MASK_ARMS, true)
	add.call("nod", [K.call(0, Z), K.call(0.18, Bd(Z, 12.0)), K.call(0.45, Z)], MASK_BODY)
	add.call("turn_shoot_school_kick", [K.call(0, Z), K.call(0.5, P(FaceL, FaceR, PROP_CAM)), K.call(1.6, P(FaceL, FaceR, PROP_CAM)), K.call(2.0, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K.call(3.4, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K.call(3.7, P(D, D, PROP_NOTE)), K.call(3.85, Lg(P(D, D, PROP_NOTE), 0.0, 42.0)), K.call(4.1, P(D, D, PROP_NOTE)), K.call(4.5, Z)], MASK_ALL, false, [O.call(1, 4, 6.0, 2.1, 3.3)])
	add.call("sit_side_by_side", [K.call(0, Z), K.call(0.8, SS)], MASK_ALL, true)
	# 4장
	add.call("umbrella_spin", [K.call(0, P(D, Vector3(55, 0, -8)))], MASK_ARMS, true, [O.call(4, 300, 0.0), O.call(5, 5, 0.9)], 2)
	add.call("stop_still", [K.call(0, Z), K.call(0.3, P(D, Vector3(55, 0, -8)))], MASK_ARMS | MASK_BODY, true, [], 2)
	var sg := Bd(P(FaceL, FaceR, PROP_CAM), 0.0, 0.0, -20.0)
	add.call("shoot_glass", [K.call(0, Z), K.call(0.5, sg), K.call(2.0, sg), K.call(2.4, Z)], MASK_ARMS | MASK_BODY)
	add.call("sit_steps", [K.call(0, Z), K.call(0.8, SS)], MASK_ALL, true)
	var wc: Dictionary = sit_step.call(PROP_CARD | PROP_PENCIL, ChestL, ChestR)
	add.call("write_card", [K.call(0, SS), K.call(0.4, wc), K.call(3.6, wc), K.call(4.0, sit_step.call(0, LapL, Vector3(70, 0, -10))), K.call(4.6, SS)], MASK_ALL, false, [O.call(1, 4, 6.0, 0.5, 3.5)], 0, "sit_steps")
	var sc := Bd(sit_step.call(PROP_CAM, Vector3(70, 0, 28), Vector3(70, 0, -28)), 22.0, -40.0)
	add.call("shoot_down_crowd", [K.call(0, SS), K.call(0.5, sc), K.call(3.0, sc), K.call(3.5, SS)], MASK_ALL, false, [], 0, "sit_steps")
	add.call("palm_glass_then_hold_two_fingers", [K.call(0, Z), K.call(0.4, P(D, ReachR)), K.call(2.2, P(D, ReachR)), K.call(2.6, Z), K.call(3.6, Z), K.call(4.0, P(Vector3(12, 0, 22), D))], MASK_ARMS, false, [], 0, "hold_fingers")
	add.call("hold_fingers", [K.call(0, P(Vector3(12, 0, 22), D))], MASK_ARMS, true)
	add.call("let_go_walk", [K.call(0, P(Vector3(12, 0, 22), D)), K.call(0.3, Z)])
	# 5장
	var share := Um(P(D, Vector3(55, 0, -24)), -14.0)
	var tap := Um(P(Vector3(60, 0, -10), Vector3(55, 0, -24)), -14.0)
	add.call("share_umbrella", [K.call(0, share)], MASK_ARMS, true, [], 2)
	add.call("tap_mailbox", [K.call(0, share), K.call(0.3, tap), K.call(1.0, tap), K.call(1.3, share)], MASK_ARMS, false, [O.call(2, 7, 4.0, 0.4, 0.9)], 2, "share_umbrella")
	add.call("catch", [K.call(0, Z), K.call(0.25, P(D, Vector3(120, 0, -10))), K.call(0.45, P(D, Vector3(120, 0, -10), PROP_FILM)), K.call(0.9, P(D, Vector3(40, 0, -20), PROP_FILM)), K.call(1.3, Z)])
	add.call("palm_wall_talk", [K.call(0, Z), K.call(0.5, Bd(P(D, Vector3(80, 0, 8)), 4.0))], MASK_ARMS | MASK_BODY, true, [O.call(3, 1.2, 0.7)])
	var lg := P(Vector3(28, 0, 20), Vector3(28, 0, -20))
	add.call("laugh", [K.call(0, Z), K.call(0.3, lg), K.call(3.2, lg), K.call(3.6, Z)], MASK_ARMS | MASK_BODY, false, [O.call(3, 3.5, 3.6, 0.2, 3.3)])
	var ph := P(Vector3(75, 0, 30), D, PROP_PHONE)
	add.call("phone_look", [K.call(0, Z), K.call(0.35, ph), K.call(1.6, ph), K.call(2.0, Z)])
	var lu := Um(Bd(P(D, Vector3(55, 0, -8)), -12.0), -30.0)
	add.call("look_up_rail_kiss", [K.call(0, Um(Z, -14.0)), K.call(0.5, lu), K.call(1.6, lu), K.call(2.1, Um(Bd(P(Vector3(70, 0, -40), Vector3(55, 0, -8)), -6.0), -14.0)), K.call(2.6, Um(P(D, Vector3(55, 0, -8)), -14.0))], MASK_ARMS | MASK_BODY, true, [], 2)
	add.call("kiss", [K.call(0, Z), K.call(0.45, Bd(Z, -5.0)), K.call(1.05, Bd(Z, -5.0)), K.call(1.4, Z)], MASK_BODY)
	add.call("walk_away_bridge", [K.call(0, Um(P(D, Vector3(55, 0, -8)), 24.0))], MASK_ARMS, true, [], 2)
	add.call("umbrella_close", [K.call(0, P(D, Vector3(55, 0, -8))), K.call(0.6, P(D, Vector3(30, 0, -8))), K.call(1.25, P(D, Vector3(30, 0, -8))), K.call(1.5, Z)], MASK_ARMS, false, [O.call(1, 9, 5.0, 0.65, 1.2)], -1)
	# 1장(2036): 소마·다카노
	var gv := P(D, Vector3(70, 0, -6), PROP_KEY)
	add.call("give", [K.call(0, Z), K.call(0.4, gv), K.call(2.2, gv), K.call(2.4, P(D, Vector3(70, 0, -6))), K.call(2.8, Z)])
	add.call("idle", [K.call(0, Z)], MASK_ARMS, true)
	# 찍은 뒤 필름 감기: 오른팔 Roll 한 번 까딱(0.33초)
	for pr in [["shoot_then_write", 1.0], ["look_up_lower_camera", 0.6], ["shoot_down", 1.6], ["shoot_back", 1.4], ["turn_shoot_school_kick", 1.2], ["shoot_glass", 1.6], ["shoot_down_crowd", 2.5]]:
		TABLE[pr[0]]["osc"].append(O.call(0, -7, 3.0, pr[1], pr[1] + 0.33))


static func length_of(d: Dictionary) -> float:
	var k: Array = d["keys"]
	return float(k[-1][0]) if not k.is_empty() else 0.0


var fig: Figure10
var cur := ""
var t := 0.0
var w := 0.0
var w_target := 0.0
var w_speed := 4.0
var comp := {"on": false, "side": 1.0, "dist": 0.45, "face_player": false}
var comp_blend := 0.0
var comp_yaw := 0.0
var comp_pos := Vector3.ZERO
var comp_init := false
var umb_spin := 0.0
var umb_open := 1.0
var idle_t := 0.0
var idle_w := 0.0
var idle_phase := randf() * TAU
var prop_mesh := {}
var lantern: OmniLight3D


func _ready() -> void:
	_table()
	process_priority = 10
	fig = get_parent() as Figure10
	_build_props()


func _build_props() -> void:
	var S := fig.scl
	var hr := Vector3(3, -2, -50); var hl := Vector3(3, 2, -50)
	var mk := func(id: int, hand: Node3D, kind: String, loc: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
		var m := U.part(hand, kind, loc * S, size * S, c, rot)
		m.visible = false
		m.add_to_group("prop")                                           # Skin10 이 진짜 몸을 입혀도 소품은 남김
		prop_mesh[id] = m
		return m
	mk.call(PROP_CAM, fig.arm_r, "Cube", hr + Vector3(2, -7, 0), Vector3(6, 13, 8), Color(0.05, 0.05, 0.05))
	mk.call(PROP_NOTE, fig.arm_l, "Cube", hl + Vector3(4, 3, 0), Vector3(11, 15, 1.2), Color(0.55, 0.42, 0.3))
	mk.call(PROP_PENCIL, fig.arm_r, "Cylinder", hr + Vector3(2, 0, -2), Vector3(0.8, 0.8, 8), Color(0.7, 0.6, 0.2), Vector3(0, 0, 70))
	mk.call(PROP_TOWEL, fig.arm_l, "Cube", hl + Vector3(2, 6, -3), Vector3(3, 14, 18), Color(0.88, 0.88, 0.84))
	var lan: MeshInstance3D = mk.call(PROP_LANTERN, fig.arm_r, "Cylinder", hr + Vector3(0, 0, -12), Vector3(8, 8, 14), Color(0.85, 0.7, 0.35))
	mk.call(PROP_FILM, fig.arm_r, "Cylinder", hr + Vector3(2, 0, -1), Vector3(3.2, 3.2, 4.5), Color(0.15, 0.15, 0.15))
	mk.call(PROP_PHONE, fig.arm_l, "Cube", hl + Vector3(3, 2, 0), Vector3(1, 7, 14), Color(0.08, 0.08, 0.1))
	mk.call(PROP_CARD, fig.arm_l, "Cube", hl + Vector3(4, 3, 0), Vector3(9, 6, 0.4), Color(0.95, 0.93, 0.85))
	mk.call(PROP_KEY, fig.arm_r, "Cube", hr + Vector3(4, 0, 0), Vector3(5, 1.5, 0.6), Color(0.85, 0.7, 0.1))
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.72, 0.42); lantern.light_energy = 1.2; lantern.omni_range = 6.5; lantern.shadow_enabled = false
	lantern.visible = false
	fig.arm_r.add_child(lantern)
	lantern.position = lan.position


func play(anim: String) -> bool:
	_table()
	if not TABLE.has(anim):
		push_warning("[asa] 모르는 동작 " + anim)
		return false
	var d: Dictionary = TABLE[anim]
	cur = anim; t = 0.0; w_target = 1.0; w_speed = 4.0
	match int(d["umb"]):
		1: fig.set_umbrella(true); umb_open = 0.15
		2, -1: fig.set_umbrella(true); umb_open = 1.0
	print("[asa] 동작 %s %s" % [fig.id, anim])
	return true


func stop(blend := 0.35) -> void:
	w_target = 0.0
	w_speed = 1.0 / maxf(0.05, blend)


func is_busy() -> bool:
	if not TABLE.has(cur): return false
	var d: Dictionary = TABLE[cur]
	return not d["loop"] and w_target > 0.0 and t < length_of(d)


func set_companion(c: Dictionary) -> void:
	comp = {"on": bool(c.get("on", false)), "side": float(c.get("side", 1.0)), "dist": float(c.get("dist", 0.45)), "face_player": bool(c.get("face_player", false))}
	if not comp["on"]: comp_blend = 0.0


func get_companion() -> Dictionary:
	return comp.duplicate()


func _process(dt: float) -> void:
	if fig == null or not fig.visible: return
	_companion(dt)
	var d: Dictionary = TABLE.get(cur, {})
	w = U.approach(w, w_target if not d.is_empty() else 0.0, dt, w_speed)
	if not d.is_empty():
		t += dt
		if not d["loop"] and t >= length_of(d):
			if String(d["next"]) != "":
				var keep := w
				play(String(d["next"]))
				w = keep
				d = TABLE[cur]
			else:
				if int(d["umb"]) == -1: fig.set_umbrella(false)
				w_target = 0.0; w_speed = 3.0
	var pose := P()
	if not d.is_empty():
		var keys: Array = d["keys"]
		var tc := minf(t, length_of(d))
		var i := 0
		while i + 1 < keys.size() and float(keys[i + 1][0]) <= tc: i += 1
		if i + 1 < keys.size():
			var a := float(keys[i][0]); var b := float(keys[i + 1][0])
			pose = lerp_pose(keys[i][1], keys[i + 1][1], U.smooth01((tc - a) / maxf(0.01, b - a)))
		else:
			pose = (keys[i][1] as Dictionary).duplicate()
		for o: Array in d["osc"]:
			if t < o[3] or t > o[4]: continue
			var v: float = o[1] * sin((t - o[3]) * o[2] * TAU) if o[2] > 0.0 else 0.0
			match int(o[0]):
				0: pose["R"].z += v
				1: pose["R"].x += v
				2: pose["L"].x += v
				3: pose["pitch"] += v
				4: umb_spin += o[1] * dt
				5: pose["umb"] += v
				6: pose["L"].z += v
				7: pose["lr"] += v
	var mask: int = d.get("mask", MASK_ALL)
	var wt := U.smooth01(w)
	if wt > 0.001:
		if mask & MASK_ARMS:
			_blend(fig.arm_l, pose["L"], wt)
			_blend(fig.arm_r, pose["R"], wt)
		if mask & MASK_LEGS:
			_blend(fig.leg_l, Vector3(pose["ll"], 0, 0), wt)
			_blend(fig.leg_r, Vector3(pose["lr"], 0, 0), wt)
		if mask & MASK_BODY:
			fig.body.position = fig.body.position.lerp(U.b(pose["fwd"], 0, pose["drop"] * fig.scl), wt)
			var want := Vector3(-deg_to_rad(pose["pitch"]), -deg_to_rad(pose["yaw"]), deg_to_rad(pose["roll"]))
			fig.body.rotation = fig.body.rotation.lerp(want, wt)
	# 서 있고 동작이 없으면: 7초 주기로 무게 옮기기 + 숨
	idle_t = idle_t + dt if (wt < 0.05 and fig.cur_speed < 0.12) else 0.0
	idle_w = U.approach(idle_w, 1.0 if idle_t > 0.6 else 0.0, dt, 1.5)
	if idle_w > 0.0:
		var sh := sin(idle_t * TAU / 7.0 + idle_phase)
		fig.body.rotation.z += deg_to_rad(1.6 * sh * idle_w)
		fig.body.rotation.x -= deg_to_rad(sin(idle_t * 1.6) * 0.5 * idle_w)
		fig.body.position += U.b(0, 1.8 * sh * idle_w * fig.scl, 0)
		U.set_rot(fig.leg_l, maxf(0.0, -sh) * 6.0 * idle_w, 0, 0)
		U.set_rot(fig.leg_r, maxf(0.0, sh) * 6.0 * idle_w, 0, 0)
	if fig.umbrella:
		var want_o := 0.15 if (not d.is_empty() and int(d["umb"]) == -1 and t > length_of(d) * 0.3) else 1.0
		umb_open = U.interp(umb_open, want_o, dt, 6.0)
		fig.umbrella_root.scale = Vector3(umb_open, 1.0, umb_open)
		fig.umbrella_root.rotation = U.rot_ue(0, umb_spin, pose["umb"] * wt)
	var show: int = pose["props"] if wt > 0.5 else 0
	for id: int in prop_mesh: prop_mesh[id].visible = (show & id) != 0
	lantern.visible = (show & PROP_LANTERN) != 0
	fig.chest_cam.visible = fig.id == "shiori" and (show & PROP_CAM) == 0     # 목에 건 사진기는 시오리만
	if not d.is_empty() and w_target <= 0.0 and w <= 0.001: cur = ""


func _blend(n: Node3D, ue_rot: Vector3, wt: float) -> void:
	n.rotation = n.rotation.lerp(U.rot_ue(ue_rot.x, ue_rot.y, ue_rot.z), wt)


## 플레이어 옆에 붙어 걷기(우산 같이 쓰기·손가락 잡기·손목 끌기·입맞춤)
func _companion(dt: float) -> void:
	comp_blend = U.approach(comp_blend, 1.0 if comp["on"] else 0.0, dt, 2.0)
	if comp_blend <= 0.0:
		comp_init = false
		return
	var pl := Player10.shared
	if pl == null: return
	var feet := pl.global_position
	var fw := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw))
	var rt := Vector3(cos(pl.yaw), 0, -sin(pl.yaw))
	var want: Vector3 = feet + rt * comp["side"] * comp["dist"] + fw * 0.08 if comp["side"] != 0.0 else feet + fw * comp["dist"]
	want = U.ground(fig.get_world_3d(), want, 1.2, 3.0, [pl.get_rid()])
	if not comp_init:
		comp_pos = fig.global_position; comp_yaw = fig.rotation.y; comp_init = true
	var old := comp_pos
	comp_pos = U.interp_v(comp_pos, want, dt, 7.0)
	var p := fig.global_position.lerp(comp_pos, comp_blend)
	fig.place_at(p, U.dist2d(old, comp_pos) / maxf(dt, 1e-3), dt)
	var yw: float = U.yaw_of(feet - p) if comp["face_player"] else pl.yaw
	comp_yaw = comp_yaw + clampf(U.angle_diff(yw, comp_yaw), -TAU * dt, TAU * dt)
	fig.rotation.y = lerp_angle(fig.rotation.y, comp_yaw, comp_blend)
