extends Node
## 아무 키나 마구 눌러 몸이 벽에 끼거나 뚫리거나 갇히는지 본다.
## 실행: Godot --headless --path game --fixed-fps 60 res://world/trial/BodyYard.tscn -- --check [--seed 1] [--minutes 4]
const KEYS := [KEY_W,KEY_W,KEY_W,KEY_A,KEY_D,KEY_S,KEY_SHIFT,KEY_SPACE,KEY_C,KEY_Z,KEY_E]
## 시작 자리. 실제 놀이에서는 걸어서만 가지만 검사는 여러 곳에서 시작한다.
const STARTS := [Vector3(-15.2,1.3,0),Vector3(-4,.05,0),Vector3(3.5,.05,0),Vector3(9,-9.5,19),Vector3(1,-8.65,18),Vector3(-3.5,-8.65,18),
		Vector3(-3.5,-8.65,13),Vector3(-8,-5.95,12),Vector3(-12,-5.95,11),Vector3(-12,-2.35,8)]
const ROOM := AABB(Vector3(-20.5,-9.75,-2),Vector3(35.5,15,27))
var yard: Node
var dice := RandomNumberGenerator.new()
var down := {}
var tick := 0
var goal := 0
var wedged := 0
var blind := 0
var rest_time := 0
var anchor := Vector3.ZERO
var moves: Array[int] = []
var last_act := -1
var seen_acts := {}
var problems := 0
var recent: Array[String] = []

func option(label: String,other: float) -> float:
	var words := OS.get_cmdline_user_args()
	var i := words.find(label)
	return float(words[i+1]) if i>=0 else other

func _ready() -> void:
	process_physics_priority = -100
	dice.seed = int(option("--seed",1.))
	goal = int(option("--minutes",4.)*3600.)

func press(key: int,on: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = on
	Input.parse_input_event(event)
	if on:
		down[key] = true
	else:
		down.erase(key)
	recent.append("%s%s"%["+" if on else "-",OS.get_keycode_string(key)])
	if recent.size()>14:
		recent.pop_front()

func complain(what: String) -> void:
	problems += 1
	var b: HareBody = yard.body
	print("[body] 문제 %s · %.1f초 상태%d 자세%d (%.2f, %.2f, %.2f) 시선 %.0f° 눌린 키 %s"%[what,tick/60.,b.act,b.pose,b.global_position.x,b.global_position.y,b.global_position.z,rad_to_deg(b.look.x)," ".join(recent)])
	restart()

func restart() -> void:
	var b: HareBody = yard.body
	for key: int in down.keys():
		press(key,false)
	if b.hold:
		b.let_go(Vector3.ZERO)
	b.enter(HareBody.Act.WALK)
	b.stand_as_fits(HareBody.Pose.LIE)
	b.place(STARTS[dice.randi()%STARTS.size()],dice.randf()*TAU)
	b.stand_as_fits(HareBody.Pose.STAND)
	wedged = 0
	blind = 0
	rest_time = 0
	moves.clear()

func _physics_process(_dt: float) -> void:
	tick += 1
	var b: HareBody = yard.body
	if tick==2 or tick%1500==0:
		restart()
		return
	watch(b)
	if tick>=goal:
		var names := []
		for act: int in seen_acts:
			names.append("%s %d초"%[HareBody.Act.keys()[act],seen_acts[act]/60])
		print("[body] %d분 마구 누르기 끝, 문제 %d개 · %s"%[goal/3600,problems,", ".join(names)])
		get_tree().quit(1 if problems>0 else 0)
		return
	if dice.randf()<.07:
		var key: int = KEYS[dice.randi()%KEYS.size()]
		press(key,not down.has(key))
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(sin(tick*.013+dice.randf())*9.+dice.randf_range(-30,30),dice.randf_range(-12,12))
	Input.parse_input_event(event)

func watch(b: HareBody) -> void:
	seen_acts[b.act] = seen_acts.get(b.act,0)+1
	var p := b.global_position
	if not ROOM.has_point(p) or not p.is_finite():
		complain("바깥으로 빠짐")
		return
	if b.velocity.length()>16.:
		complain("너무 빠름 %.1f"%b.velocity.length())
		return
	wedged = 0 if b.act==HareBody.Act.CLIMB or b.fits(p,minf(b.girth(),.2)*.7,b.tall()*.9) else wedged+1
	if wedged>12:
		complain("몸이 벽 속에 있음")
		return
	var ball := SphereShape3D.new()
	ball.radius = .03
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform = Transform3D(Basis.IDENTITY,b.now.origin)
	ask.exclude = [b.get_rid()]
	var touched := false
	for found in b.get_world_3d().direct_space_state.intersect_shape(ask,4):
		touched = touched or not found.collider is RigidBody3D
	blind = blind+1 if touched else 0
	if blind>2:
		complain("눈이 벽에 닿음")
		return
	if b.act!=last_act:
		last_act = b.act
		moves.append(tick)
		while moves[0]<tick-120:
			moves.pop_front()
		if moves.size()>9:
			complain("상태가 떨림")
			return
	# 앞으로 가는 키를 누르는데도 오래 같은 자리면 갇힌 것이다. 벽을 보고 있을 수 있어 넉넉히 잡는다.
	if p.distance_to(anchor)>.4:
		anchor = p
		rest_time = 0
	rest_time += 1
	if rest_time>1100:
		complain("18초 넘게 제자리")
