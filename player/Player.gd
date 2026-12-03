extends CharacterBody3D
## 1인칭 걷기. 두 가지 모드(Tab 으로 바꿈):
##   walk(걷기, 기본): 실제 게임 감도 — 걷기 4.3·달리기 6.6 m/s, 출발·멈춤 관성, 보폭에 맞춘 머리 흔들림·발소리,
##       계단·턱 오를 때 시점이 부드럽게 따라옴, 내려앉을 때 살짝 꺼짐, 달릴 때 시야 조금 넓어짐, 옆걸음에 아주 조금 기울기.
##   explore(둘러보기): 개발용 — 빠르고(초속 6~12 m) 10 m 턱도 넘음.
## 패드: 왼쪽 막대 걷기, 오른쪽 막대 보기, 왼쪽 막대 누르기(L3) 달리기.

const MODES := {
	# 걷기 4.3 m/s(블록 게임 걷기쯤: 사람 걸음보다 빠르지만 마을을 돌아다니기 답답하지 않게), 달리기 6.6 m/s
	"walk":    {"walk": 4.3, "run": 6.6, "accel": 14.0, "decel": 16.0, "step": 0.36, "bob": 1.0},
	"explore": {"walk": 6.0, "run": 12.0, "accel": 9.0, "decel": 9.0, "step": 10.0, "bob": 0.4},
}
var mode := "walk"
var walk_speed := 4.3
var run_speed := 6.6
var accel := 14.0
var decel := 16.0
## 턱 오르기 높이(걷기 0.36 m). 검사 봇은 경로마다 0.36 으로 바꿔 걷는다.
var step_h := 0.36
var bob_k := 1.0

@export var mouse_sens := 0.0022
@export var pad_sens := 2.6          # 오른쪽 막대 끝까지 밀었을 때 초당 회전(rad)
@export var eye_height := 1.58
@export var fov_base := 70.0
@export var fov_run := 78.0

var enabled := true          # movement
var look_enabled := true     # mouse look
var yaw := 0.0
var pitch := 0.0
var bot_input: Variant = null   # dev harness: Vector2 overrides keyboard input
var bot_run := false

var _phase := 0.0             # 보폭 위상: π 마다 발 한 번
var _floor_flat := true      # 평평한 바닥(계단 경사 아님)
var _stair_k := 0.0          # 계단 디딤 흔들림 세기(들어서면 0→1)
var _stair_dir := 1.0        # 오름 +1 / 내림 −1
var _cam_off := 0.0           # 턱·착지 때 시점이 늦게 따라오는 양(m)
var _prev_y := 0.0
var _was_floor := true
var _fall_v := 0.0
var _roll := 0.0

signal footstep(surface: String, running: bool)

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D

func _ready() -> void:
	Game.player = self
	head.position.y = eye_height
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)                            # 가파른 나무 계단(경사 충돌 약 47°)도 오름
	set_mode(mode)
	_prev_y = global_position.y
	if not InputMap.has_action("toggle_walk"):
		InputMap.add_action("toggle_walk")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_TAB
		InputMap.action_add_event("toggle_walk", ev)
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_BACK
		InputMap.action_add_event("toggle_walk", jb)
	_add_pad()
	footstep.connect(_on_footstep)

## 패드 왼쪽 막대·L3 를 걷기 동작에 붙임(키보드와 함께).
func _add_pad() -> void:
	for a: Array in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
			["move_forward", JOY_AXIS_LEFT_Y, -1.0], ["move_back", JOY_AXIS_LEFT_Y, 1.0]]:
		if not InputMap.has_action(a[0]): continue
		var m := InputEventJoypadMotion.new()
		m.axis = a[1]; m.axis_value = a[2]
		if not InputMap.action_has_event(a[0], m):
			InputMap.action_add_event(a[0], m)
		InputMap.action_set_deadzone(a[0], 0.18)
	if InputMap.has_action("run"):
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_LEFT_STICK
		if not InputMap.action_has_event("run", b): InputMap.action_add_event("run", b)

func set_mode(m: String) -> void:
	if not MODES.has(m): return
	mode = m
	var c: Dictionary = MODES[m]
	walk_speed = c.walk; run_speed = c.run; accel = c.accel; decel = c.decel; step_h = c.step; bob_k = c.bob

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:   # 게임처럼: Esc 는 먼저 마우스를 풀고, 한 번 더 누르면 끝
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			get_tree().quit()
		return
	if e.is_action_pressed("interact") and not UI.is_busy():
		if _focus != null:
			_focus.use()
			_focus_txt = ""
			get_viewport().set_input_as_handled()
			return
		if Usable.held != null and Usable.held.has_method("drop"):   # 든 것을 발 앞에 내려놓음
			Usable.held.call("drop")
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("toggle_walk"):
		set_mode("explore" if mode == "walk" else "walk")
		UI.hint("걷기 모드" if mode == "walk" else "둘러보기 모드(빠르게, 턱 무시)", 2.0)
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and look_enabled:
		yaw -= e.relative.x * mouse_sens
		pitch = clamp(pitch - e.relative.y * mouse_sens, deg_to_rad(-85), deg_to_rad(85))
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not UI.is_busy():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

var _focus: Usable = null
var _focus_txt := ""

## 바라보는 쪽 가까운 쓸 것(문·스위치·꼭지) 하나를 골라 [E] 안내를 띄움.
func _pick_usable() -> void:
	var best: Usable = null
	var bs := INF
	if enabled and not UI.is_busy():
		var cp := cam.global_position
		var fw := -cam.global_transform.basis.z
		for n: Node in get_tree().get_nodes_in_group("usable"):
			var u := n as Usable
			var d := u.focus_pos() - cp
			var l := d.length()
			if l > u.reach or l < 0.01: continue
			var a := fw.angle_to(d / l)
			if a > 0.55: continue
			var sc := a + l * 0.12
			if sc < bs:
				bs = sc
				best = u
	_focus = best
	var txt := ("[E] " + best.label()) if best else ("[E] 내려놓기" if Usable.held != null else "")
	if txt != _focus_txt:
		UI.prompt(txt)
		_focus_txt = txt

func _process(dt: float) -> void:
	_pick_usable()
	if not look_enabled or UI.is_busy(): return
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var l := r.length()
	if l > 0.15:                                   # 막대: 죽은 영역 뒤 곡선(작게 밀면 섬세하게)
		r = r / l * pow((l - 0.15) / 0.85, 1.8)
		yaw -= r.x * pad_sens * dt
		pitch = clamp(pitch - r.y * pad_sens * 0.7 * dt, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(dt: float) -> void:
	rotation.y = yaw
	var input := Vector2.ZERO
	if enabled and not UI.is_busy():
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if bot_input != null: input = bot_input
	var running := (Input.is_action_pressed("run") or bot_run) and input.y < 0.3   # 뒷걸음으로는 안 달림
	var speed := run_speed if running else walk_speed
	var steep := is_on_floor() and get_floor_normal().y < 0.85 and mode == "walk"   # 계단 경사(약 32° 넘음): 조금만 느려짐(달릴 땐 덜)
	if steep: speed *= 0.88 if running else 0.8
	if input.y > 0.3: speed *= 0.8                                                    # 뒷걸음은 조금 느리게
	var wish := (transform.basis * Vector3(input.x, 0, input.y)) * speed
	if input.length() > 1.0: wish /= input.length()
	var hv := Vector2(velocity.x, velocity.z)
	var rate := accel if wish.length() > hv.length() else decel
	var k := 1.0 - exp(-rate * dt)
	if not is_on_floor(): k *= 0.25                                                  # 공중에선 방향 잘 안 바뀜
	velocity.x = lerp(velocity.x, wish.x, k)
	velocity.z = lerp(velocity.z, wish.z, k)
	if not is_on_floor():
		velocity.y -= 9.8 * dt
		_fall_v = min(_fall_v, velocity.y)
	else:
		velocity.y = min(velocity.y, 0.0)
	var y_before := global_position.y
	_step_up(dt)
	move_and_slide()
	var on := is_on_floor()
	if not on and _was_floor and velocity.y <= 0.5 and mode == "walk":   # 내려가다 발이 뜸: 60 cm 안에 디딜 면이 있으면 바로 붙임(날아가지 않게)
		var col := KinematicCollision3D.new()
		if test_move(global_transform, Vector3(0, -0.6, 0), col) and col.get_normal().y > cos(floor_max_angle):
			global_position.y += col.get_travel().y
			velocity.y = 0.0
			apply_floor_snap()
			on = true
	_floor_flat = not on or get_floor_normal().y > 0.95
	# 시점: 턱 오름·계단처럼 갑자기 높이가 바뀌면 눈은 조금 늦게 따라옴
	var dy := global_position.y - _prev_y
	if on and absf(dy) > 0.03 and absf(dy) < 1.0 and mode == "walk" and _floor_flat:   # 경사(계단)에선 높이가 고르게 바뀌니 그대로
		_cam_off -= dy * 0.85
	if on and not _was_floor and _fall_v < -2.5:                                      # 착지: 무릎이 살짝 굽음
		_cam_off -= clampf(-_fall_v * 0.025, 0.0, 0.14) * bob_k
	if on: _fall_v = 0.0
	_was_floor = on
	_prev_y = global_position.y
	_cam_off = lerp(_cam_off, 0.0, 1.0 - exp(-11.0 * dt))
	# 보폭에 맞춘 흔들림 + 발소리(위상 π 마다 한 발)
	var hs := Vector2(velocity.x, velocity.z).length()
	var stride := (1.45 if not running else 1.9) if _floor_flat else (0.9 if not running else 1.2)   # 계단: 평지와 비슷한 박자(초당 3~4발)                                       # 머리 흔들림·발소리 한 번에 가는 거리(m): 빨라진 만큼 늘려 초당 3걸음쯤
	var amp := clampf(hs / maxf(walk_speed, 0.1), 0.0, 1.6)
	if on and hs > 0.15:
		var before := floori(_phase / PI)
		_phase += hs * dt / stride * PI
		if floori(_phase / PI) != before:
			footstep.emit(_surface(), running)
	else:
		_phase = lerp(_phase, round(_phase / PI) * PI, 1.0 - exp(-6.0 * dt))
	var bob_y := -absf(sin(_phase)) * 0.028 * amp * bob_k + 0.014 * amp * bob_k       # 발 디딜 때 낮아짐
	var bob_x := sin(_phase) * 0.012 * amp * bob_k                                     # 좌우로 조금
	# 계단: 발은 경사를 미끄러지듯 가지만 눈은 한 발마다 '디딤'을 느끼게(디딜 때 고개도 아주 조금 끄덕임)
	_stair_k = lerp(_stair_k, 1.0 if (on and not _floor_flat and hs > 0.3) else 0.0, 1.0 - exp(-10.0 * dt))
	if absf(dy) > 0.002: _stair_dir = signf(dy)
	var sp := fposmod(_phase / PI, 1.0)                                                # 한 발 안에서 0..1
	# 오름: 디딘 직후 몸을 확 밀어 올렸다가(눈이 경사보다 앞섬) 다음 발까지 천천히 경사에 다시 맞춰짐
	# 내림: 눈은 경사를 따라 내려가다 디딜 때만 살짝 더 내려앉았다 돌아옴(경사보다 위로는 안 뜸 — 뜨면 깡충 뛰는 느낌)
	var stair_y := 0.08 * (smoothstep(0.0, 0.35, sp) - sp) if _stair_dir > 0 else -0.045 * sin(PI * clampf((sp - 0.55) / 0.45, 0.0, 1.0))
	stair_y *= _stair_k * bob_k
	var nod := _stair_k * bob_k * -0.018 * sin(PI * clampf(sp / 0.3, 0.0, 1.0))
	head.position = Vector3(bob_x, eye_height + bob_y + _cam_off + stair_y, 0.0)
	_roll = lerp(_roll, -input.x * deg_to_rad(0.9) * bob_k, 1.0 - exp(-6.0 * dt))      # 옆걸음 기울기
	head.rotation = Vector3(pitch + nod, 0.0, _roll)
	var fov_t := fov_run if running and hs > walk_speed * 1.3 and mode == "walk" else fov_base
	cam.fov = lerp(cam.fov, fov_t, 1.0 - exp(-5.0 * dt))

## Climb curbs/steps up to step_h: if the horizontal move is blocked, try the same move from step_h
## higher and drop back onto a walkable surface.
func _step_up(dt: float) -> void:
	if not is_on_floor(): return
	var hv := Vector3(velocity.x, 0, velocity.z) * dt
	if hv.length() < 0.0005: return
	var xf := global_transform
	if not test_move(xf, hv): return
	var up := Vector3(0, step_h, 0)
	if test_move(xf, up): return
	var xf2 := xf.translated(up)
	# 앞으로 캡슐 반지름만큼 더 살펴서 디딜 면의 높이를 찾음(느리게 걸을 때 둥근 바닥이 모서리에 걸리지 않게).
	# 찾으면 높이만 올리고, 앞으로 가는 건 move_and_slide 에 맡김.
	var fwd := hv.normalized() * maxf(hv.length(), 0.3)
	if test_move(xf2, fwd): return
	var xf3 := xf2.translated(fwd)
	var col := KinematicCollision3D.new()
	if test_move(xf3, Vector3(0, -step_h - 0.02, 0), col) and col.get_normal().y > 0.7:
		var ny := xf3.origin.y + col.get_travel().y
		if ny - xf.origin.y > 0.02:
			global_position.y = ny + 0.01

func _surface() -> String:
	for i in get_slide_collision_count():                       # 발 밑(위를 보는 면)에 닿은 모양의 바닥 종류
		var c := get_slide_collision(i)
		if c.get_normal().y < 0.7: continue
		var sh = c.get_collider_shape()
		if sh is Node and (sh as Node).has_meta("surface"): return (sh as Node).get_meta("surface")
		if c.get_collider() and c.get_collider().has_meta("surface"): return c.get_collider().get_meta("surface")
	return "concrete"


func _on_footstep(surface: String, running: bool) -> void:
	if bot_input != null: return                                 # 검사 봇이 걸을 땐 조용히
	var n := "step_%s_%d" % [surface if surface in ["wood", "tatami"] else "concrete", randi() % 4]
	# 녹음 발소리(Kenney)는 거의 꽉 찬 크기라 합성 때보다 낮춤. 다다미는 카펫 녹음을 더 낮고 둔하게
	var db: float = (-14.0 if running else -18.0) + {"wood": 1.0, "tatami": -3.0}.get(surface, 0.0)
	Sfx.play(self, n, db, 0.08 if surface != "tatami" else 0.04, null)

func place(pos: Vector3, face_yaw := NAN) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_prev_y = pos.y
	_cam_off = 0.0
	if not is_nan(face_yaw):
		yaw = face_yaw

func look_at_point(p: Vector3) -> void:
	var d := p - cam.global_position
	yaw = atan2(-d.x, -d.z)
	pitch = clamp(atan2(d.y, Vector2(d.x, d.z).length()), deg_to_rad(-80), deg_to_rad(80))
