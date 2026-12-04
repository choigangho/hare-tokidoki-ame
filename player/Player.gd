extends CharacterBody3D
## 1인칭 걷기. 두 가지 모드(Tab 으로 바꿈):
##   walk(걷기, 기본): 실제 게임 감도 — 걷기 4.3·달리기 6.6 m/s, 출발·멈춤 관성, 보폭에 맞춘 머리 흔들림·발소리,
##       계단·턱 오를 때 시점이 부드럽게 따라옴, 내려앉을 때 살짝 꺼짐, 달릴 때 시야 조금 넓어짐, 옆걸음에 아주 조금 기울기.
##   explore(둘러보기): 개발용 — 빠르고(초속 6~12 m) 10 m 턱도 넘음.
## 패드: 왼쪽 막대 걷기, 오른쪽 막대 보기, 왼쪽 막대 누르기(L3) 달리기.

const MODES := {
	# 걷기 4.3 m/s(블록 게임 걷기쯤: 사람 걸음보다 빠르지만 마을을 돌아다니기 답답하지 않게), 달리기 6.6 m/s
	# 턱 오르기 0.48 m + 스페이스 점프/낮은 턱 짚고 오르기 지원
	"walk":    {"walk": 4.3, "run": 6.6, "accel": 14.0, "decel": 16.0, "step": 0.48, "bob": 1.0},
	"explore": {"walk": 6.0, "run": 12.0, "accel": 9.0, "decel": 9.0, "step": 10.0, "bob": 0.4},
}
var mode := "walk"
var walk_speed := 4.3
var run_speed := 6.6
var accel := 14.0
var decel := 16.0
## 턱 오르기 높이(걷기 0.48 m). 검사 봇은 경로마다 step_h 를 지정해 걷는다.
var step_h := 0.48
var bob_k := 1.0

@export var mouse_sens := 0.0022
@export var pad_sens := 2.6          # 오른쪽 막대 끝까지 밀었을 때 초당 회전(rad)
@export var eye_height := 1.58
@export var fov_base := 70.0
@export var fov_run := 78.0
@export var jump_speed := 4.8        # 스페이스 / 패드 A 점프 초속(약 1.15 m 도약)
@export var show_body := true        # 1인칭 몸(내려다볼 때 가슴·팔·다리·신발 + 바닥 그림자)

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
var _coyote := 0.0            # 바닥에서 떨어진 직후 점프 유예(s)
var _jump_buf := 0.0          # 착지 직전 점프 입력 기억(s)
var _mantle_cd := 0.0         # 턱 짚고 오르기 재사용 대기(s)
var _idle_t := 0.0            # 호흡·대기 미세 움직임 시계(s)
var _land_bend := 0.0         # 착지 순간 무릎 굽힘(0..0.14)

# 1인칭 플레이어 몸 노드(걷기 보폭에 맞춰 팔·다리 흔들림 + 그림자)
var _body: Node3D = null
var _torso: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _leg_l: Node3D = null
var _leg_r: Node3D = null
var _shin_l: Node3D = null
var _shin_r: Node3D = null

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
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
		var jev := InputEventKey.new()
		jev.physical_keycode = KEY_SPACE
		InputMap.action_add_event("jump", jev)
		var jjb := InputEventJoypadButton.new()
		jjb.button_index = JOY_BUTTON_A
		InputMap.action_add_event("jump", jjb)
	_add_pad()
	_build_body()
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
		_coyote = maxf(0.0, _coyote - dt)
	else:
		velocity.y = min(velocity.y, 0.0)
		_coyote = 0.12
	_mantle_cd = maxf(0.0, _mantle_cd - dt)
	# 스페이스 / 패드 A 점프(코요테 타임 + 입력 버퍼): 턱·낮은 담·돌단도 자연스럽게 뛰어넘기!
	if bot_input == null and enabled and not UI.is_busy() and Input.is_action_just_pressed("jump"):
		_jump_buf = 0.12
	else:
		_jump_buf = maxf(0.0, _jump_buf - dt)
	var jumped := false
	if _jump_buf > 0.0 and _coyote > 0.0:
		velocity.y = jump_speed
		_jump_buf = 0.0
		_coyote = 0.0
		jumped = true
		footstep.emit(_surface(), true)
	if not jumped:
		_step_up(dt, wish)
	if not is_on_floor() and _mantle_cd <= 0.0 and bot_input == null:
		_try_mantle(wish)
	move_and_slide()
	var on := is_on_floor()
	if not on and not jumped and _was_floor and velocity.y <= 0.5 and mode == "walk":   # 내려가다 발이 뜸: 60 cm 안에 디딜 면이 있으면 바로 붙임(날아가지 않게)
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
		if dy > 0.14: footstep.emit(_surface(), false)                                 # 높은 턱을 올라설 때 디딤 소리
	if on and not _was_floor and _fall_v < -2.4:                                       # 착지: 무릎이 살짝 굽고 착지음!
		_cam_off -= clampf(-_fall_v * 0.025, 0.0, 0.14) * bob_k
		_land_bend = clampf(-_fall_v * 0.038, 0.0, 0.14)
		footstep.emit(_surface(), true)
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
	_update_body(dt, hs, on, running)

## 다단계 턱 오르기(step-up): 앞이 막히면 낮은 높이부터 step_h 까지, 가까운 거리부터 차례로 살펴
## 좁은 계단·연석·낮은 천장 아래 턱도 부드럽게 올라선다.
func _step_up(dt: float, wish: Vector3) -> void:
	if not is_on_floor(): return
	var move_v := Vector3(velocity.x, 0, velocity.z)
	if move_v.length() < 0.08 and wish.length() > 0.2:
		move_v = wish * 0.5
	var hv := move_v * dt
	if hv.length() < 0.0005: return
	var xf := global_transform
	var dir := hv.normalized()
	var probe_hit := dir * maxf(hv.length(), 0.10)
	if not test_move(xf, probe_hit): return
	var heights: Array[float] = []
	for h in [0.22, 0.36, step_h]:
		if h <= step_h + 0.001 and (heights.is_empty() or h > heights[-1] + 0.02):
			heights.append(h)
	for try_h: float in heights:
		var up := Vector3(0, try_h, 0)
		if test_move(xf, up): continue
		var xf2 := xf.translated(up)
		for dist: float in [maxf(hv.length(), 0.14), 0.28]:
			var fwd: Vector3 = dir * dist
			if test_move(xf2, fwd): continue
			var xf3 := xf2.translated(fwd)
			var col := KinematicCollision3D.new()
			if test_move(xf3, Vector3(0, -try_h - 0.03, 0), col) and col.get_normal().y > 0.68:
				var ny := xf3.origin.y + col.get_travel().y
				if ny - xf.origin.y > 0.02 and ny - xf.origin.y <= step_h + 0.04:
					global_position.y = ny + 0.015
					return

## 낮은 턱 짚고 오르기(mantle): 점프 중 허리 높이 이하(0.45~1.15 m) 턱 앞에 부딪히면 위 발판으로 올려줌.
func _try_mantle(wish: Vector3) -> void:
	if wish.length() < 0.4 or velocity.y < -2.2: return
	var dir := Vector3(wish.x, 0, wish.z).normalized()
	var xf := global_transform
	if not test_move(xf, dir * 0.28): return
	var max_h := 1.15
	if test_move(xf, Vector3(0, max_h, 0)): return
	var xf2 := xf.translated(Vector3(0, max_h, 0))
	var fwd := dir * 0.42
	if test_move(xf2, fwd): return
	var xf3 := xf2.translated(fwd)
	var col := KinematicCollision3D.new()
	if test_move(xf3, Vector3(0, -max_h - 0.05, 0), col) and col.get_normal().y > 0.75:
		var ny := xf3.origin.y + col.get_travel().y
		var lift := ny - xf.origin.y
		if lift > 0.35 and lift <= max_h:
			global_position = Vector3(xf3.origin.x, ny + 0.02, xf3.origin.z)
			velocity.y = 0.0
			_cam_off -= minf(lift * 0.45, 0.35)
			_mantle_cd = 0.28

## 1인칭 플레이어 몸 생성(아사기리 고교 남색 블레이저 교복·흰 셔츠 깃·진회색 바지·운동화 + 그림자용 머리).
func _build_body() -> void:
	_body = Node3D.new()
	_body.name = "FirstPersonBody"
	_body.position = Vector3(0.0, 0.0, 0.22)   # 카메라보다 22 cm 뒤로 두어 내려다볼 때 가슴·팔·다리·운동화가 자연스럽게 보임
	add_child(_body)

	var m_jacket := StandardMaterial3D.new()
	m_jacket.albedo_color = Color(0.14, 0.17, 0.25)
	m_jacket.roughness = 0.85
	var m_shirt := StandardMaterial3D.new()
	m_shirt.albedo_color = Color(0.92, 0.93, 0.95)
	m_shirt.roughness = 0.78
	var m_pants := StandardMaterial3D.new()
	m_pants.albedo_color = Color(0.18, 0.20, 0.24)
	m_pants.roughness = 0.88
	var m_shoe := StandardMaterial3D.new()
	m_shoe.albedo_color = Color(0.90, 0.90, 0.88)
	m_shoe.roughness = 0.72
	var m_skin := StandardMaterial3D.new()
	m_skin.albedo_color = Color(0.88, 0.74, 0.64)
	m_skin.roughness = 0.75
	var m_tie := StandardMaterial3D.new()
	m_tie.albedo_color = Color(0.45, 0.14, 0.16)
	m_tie.roughness = 0.8
	var m_brass := StandardMaterial3D.new()
	m_brass.albedo_color = Color(0.82, 0.68, 0.30)
	m_brass.metallic = 0.72
	m_brass.roughness = 0.35
	var m_sole := StandardMaterial3D.new()
	m_sole.albedo_color = Color(0.16, 0.17, 0.20)
	m_sole.roughness = 0.9
	var m_sock := StandardMaterial3D.new()
	m_sock.albedo_color = Color(0.93, 0.93, 0.91)
	m_sock.roughness = 0.85

	var add_part := func(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, shadow_only := false) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow_only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)
		return mi

	# 몸통(허리~가슴: 둥근 타원 단면 + 블레이저 라펠·금단추·흰 셔츠·와인색 넥타이)
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.88, 0.02)
	_body.add_child(_torso)

	var b_chest := CapsuleMesh.new(); b_chest.radius = 0.12; b_chest.height = 0.44
	var mi_ch: MeshInstance3D = add_part.call(_torso, b_chest, m_jacket, Vector3(0.0, 0.20, 0.02))
	mi_ch.scale = Vector3(1.32, 1.0, 0.72)
	var b_shirt := BoxMesh.new(); b_shirt.size = Vector3(0.105, 0.18, 0.036)
	add_part.call(_torso, b_shirt, m_shirt, Vector3(0.0, 0.30, -0.072))
	var b_tie := BoxMesh.new(); b_tie.size = Vector3(0.034, 0.24, 0.028)
	add_part.call(_torso, b_tie, m_tie, Vector3(0.0, 0.23, -0.084))
	# 블레이저 라펠(좌·우) + 앞 금단추 2개 + 왼가슴 포켓선
	var b_lapel := BoxMesh.new(); b_lapel.size = Vector3(0.032, 0.20, 0.018)
	var lp_l: MeshInstance3D = add_part.call(_torso, b_lapel, m_jacket, Vector3(-0.056, 0.28, -0.076))
	lp_l.rotation.z = deg_to_rad(13.0)
	var lp_r: MeshInstance3D = add_part.call(_torso, b_lapel, m_jacket, Vector3(0.056, 0.28, -0.076))
	lp_r.rotation.z = deg_to_rad(-13.0)
	var b_btn := CylinderMesh.new(); b_btn.top_radius = 0.0085; b_btn.bottom_radius = 0.0085; b_btn.height = 0.008
	for by: float in [0.14, 0.06]:
		var btn: MeshInstance3D = add_part.call(_torso, b_btn, m_brass, Vector3(0.012, by, -0.085))
		btn.rotation.x = deg_to_rad(90.0)
	var b_pocket := BoxMesh.new(); b_pocket.size = Vector3(0.06, 0.014, 0.01)
	add_part.call(_torso, b_pocket, m_shirt, Vector3(-0.085, 0.235, -0.078))
	var b_hips := CapsuleMesh.new(); b_hips.radius = 0.11; b_hips.height = 0.26
	var mi_hp: MeshInstance3D = add_part.call(_torso, b_hips, m_pants, Vector3(0.0, -0.05, 0.0))
	mi_hp.scale = Vector3(1.28, 1.0, 0.74)

	# 그림자 전용 머리·목(1인칭 시야는 가리지 않으면서 햇빛 그림자는 온전한 사람 형태!)
	var s_head := SphereMesh.new(); s_head.radius = 0.105; s_head.height = 0.23
	add_part.call(_torso, s_head, m_skin, Vector3(0.0, 0.58, -0.04), true)

	# 왼팔 / 오른팔(어깨 폭 ±0.19 m로 1m 좁은 골목에서도 자연스러운 비율 + 흰 셔츠 소맷단)
	var b_uarm := CapsuleMesh.new(); b_uarm.radius = 0.045; b_uarm.height = 0.52
	var b_cuff := CylinderMesh.new(); b_cuff.top_radius = 0.041; b_cuff.bottom_radius = 0.039; b_cuff.height = 0.036
	var b_hand := SphereMesh.new(); b_hand.radius = 0.040; b_hand.height = 0.082
	_arm_l = Node3D.new(); _arm_l.position = Vector3(-0.19, 0.36, 0.0); _torso.add_child(_arm_l)
	add_part.call(_arm_l, b_uarm, m_jacket, Vector3(0.0, -0.23, -0.02))
	add_part.call(_arm_l, b_cuff, m_shirt, Vector3(0.0, -0.47, -0.025))
	add_part.call(_arm_l, b_hand, m_skin, Vector3(0.0, -0.52, -0.03))
	_arm_r = Node3D.new(); _arm_r.position = Vector3(0.19, 0.36, 0.0); _torso.add_child(_arm_r)
	add_part.call(_arm_r, b_uarm, m_jacket, Vector3(0.0, -0.23, -0.02))
	add_part.call(_arm_r, b_cuff, m_shirt, Vector3(0.0, -0.47, -0.025))
	add_part.call(_arm_r, b_hand, m_skin, Vector3(0.0, -0.52, -0.03))

	# 왼다리 / 오른다리(흰 양말·고무 밑창·앞코·신발끈까지 갖춘 학교 운동화)
	var b_thigh := CapsuleMesh.new(); b_thigh.radius = 0.066; b_thigh.height = 0.44
	var b_shin := CapsuleMesh.new(); b_shin.radius = 0.052; b_shin.height = 0.39
	var b_sock := CylinderMesh.new(); b_sock.top_radius = 0.044; b_sock.bottom_radius = 0.042; b_sock.height = 0.055
	var b_shoe := BoxMesh.new(); b_shoe.size = Vector3(0.106, 0.072, 0.245)
	var b_sole := BoxMesh.new(); b_sole.size = Vector3(0.112, 0.022, 0.256)
	var b_toe := SphereMesh.new(); b_toe.radius = 0.052; b_toe.height = 0.066
	var b_stripe := BoxMesh.new(); b_stripe.size = Vector3(0.112, 0.022, 0.13)
	var b_lace := BoxMesh.new(); b_lace.size = Vector3(0.056, 0.008, 0.012)

	var make_leg := func(lx: float) -> Array[Node3D]:
		var leg := Node3D.new(); leg.position = Vector3(lx, 0.84, -0.03); _body.add_child(leg)
		add_part.call(leg, b_thigh, m_pants, Vector3(0.0, -0.20, 0.0))
		var shin := Node3D.new(); shin.position = Vector3(0.0, -0.41, 0.0); leg.add_child(shin)
		add_part.call(shin, b_shin, m_pants, Vector3(0.0, -0.18, 0.0))
		add_part.call(shin, b_sock, m_sock, Vector3(0.0, -0.355, -0.01))
		add_part.call(shin, b_shoe, m_shoe, Vector3(0.0, -0.382, -0.072))
		add_part.call(shin, b_sole, m_sole, Vector3(0.0, -0.418, -0.072))
		var toe_mi: MeshInstance3D = add_part.call(shin, b_toe, m_shoe, Vector3(0.0, -0.388, -0.188))
		toe_mi.scale = Vector3(1.0, 0.9, 0.68)
		add_part.call(shin, b_stripe, m_jacket, Vector3(0.0, -0.382, -0.055))
		for lz: float in [-0.075, -0.105, -0.135]:
			add_part.call(shin, b_lace, m_jacket, Vector3(0.0, -0.344, lz))
		return [leg, shin]

	var ll: Array[Node3D] = make_leg.call(-0.095)
	_leg_l = ll[0]; _shin_l = ll[1]
	var lr: Array[Node3D] = make_leg.call(0.095)
	_leg_r = lr[0]; _shin_r = lr[1]

func _update_body(dt: float, hs: float, on: bool, running: bool) -> void:
	if _body == null: return
	# 게임 시야(-85°~+85°)에선 항상 표시, 위에서 내려다보는 디버그 항공샷(-89°)에서만 가림
	_body.visible = show_body and pitch > deg_to_rad(-86.0)
	_idle_t += dt
	_land_bend = lerp(_land_bend, 0.0, 1.0 - exp(-12.0 * dt))
	var swing_amp := clampf(hs / maxf(walk_speed, 0.1), 0.0, 1.35) * (0.58 if running else 0.42)
	var s := sin(_phase) * swing_amp
	var air_k := 0.0 if on else 1.0
	if not on:
		s *= 0.25
	var breath := sin(_idle_t * 2.1) * 0.005 * (1.0 - clampf(hs * 0.4, 0.0, 1.0))
	var k_anim := 1.0 - exp(-14.0 * dt)
	var knee_land := _land_bend * 2.2
	_leg_l.rotation.x = lerp(_leg_l.rotation.x, s + air_k * 0.22 + knee_land * 0.45, k_anim)
	_leg_r.rotation.x = lerp(_leg_r.rotation.x, -s + air_k * 0.14 + knee_land * 0.45, k_anim)
	_shin_l.rotation.x = lerp(_shin_l.rotation.x, -maxf(0.0, s) * 0.85 - air_k * 0.42 - knee_land, k_anim)
	_shin_r.rotation.x = lerp(_shin_r.rotation.x, -maxf(0.0, -s) * 0.85 - air_k * 0.30 - knee_land, k_anim)
	_arm_l.rotation.x = lerp(_arm_l.rotation.x, -s * 0.75 + breath * 4.0, k_anim)
	_arm_r.rotation.x = lerp(_arm_r.rotation.x, s * 0.75 - breath * 4.0, k_anim)
	_torso.position.y = 0.90 + breath - absf(sin(_phase)) * 0.025 * swing_amp - _land_bend * 0.75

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
