extends CharacterBody3D
## First-person walker: smooth acceleration, head bob, step-up via floor snap, footstep surface detection.

@export var walk_speed := 6.0  # 기본 걷기 속도 (기존 1.55)
@export var run_speed := 12.0   # 달리기 속도 (기존 3.1)
@export var accel := 9.0
@export var mouse_sens := 0.0022
@export var eye_height := 1.58

var enabled := true          # movement
var look_enabled := true     # mouse look
var yaw := 0.0
var pitch := 0.0
var _bob_t := 0.0
var _step_acc := 0.0
var bot_input: Variant = null   # dev harness: Vector2 overrides keyboard input
var bot_run := false

signal footstep(surface: String, running: bool)

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D

func _ready() -> void:
	Game.player = self
	head.position.y = eye_height
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(46)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return

	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and look_enabled:
		yaw -= e.relative.x * mouse_sens
		pitch = clamp(pitch - e.relative.y * mouse_sens, deg_to_rad(-80), deg_to_rad(80))
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not UI.is_busy():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(dt: float) -> void:
	rotation.y = yaw
	head.rotation.x = pitch
	var input := Vector2.ZERO
	if enabled and not UI.is_busy():
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if bot_input != null: input = bot_input
	var running := Input.is_action_pressed("run") or bot_run
	var speed := run_speed if running else walk_speed
	var wish := (transform.basis * Vector3(input.x, 0, input.y)).normalized() * speed
	velocity.x = lerp(velocity.x, wish.x, clamp(accel * dt, 0, 1))
	velocity.z = lerp(velocity.z, wish.z, clamp(accel * dt, 0, 1))
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = min(velocity.y, 0.0)
	_step_up(dt)
	move_and_slide()
	# head bob + footsteps
	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hs > 0.2:
		_bob_t += dt * hs * 3.6
		_step_acc += hs * dt
		var stride := 3.0 if not running else 4.5
		if _step_acc > stride:
			_step_acc = 0.0
			footstep.emit(_surface(), running)
	else:
		_bob_t = lerp(_bob_t, round(_bob_t / PI) * PI, clamp(dt * 4.0, 0, 1))
	head.position.y = eye_height + sin(_bob_t * 2.0) * 0.018 * min(hs, 2.5)

## 턱 오르기 높이. 10 m는 빠른 둘러보기용 설정(실제 게임 값 0.36). 검사 봇은 0.36으로 걷는다.
var step_h := 10.0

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
	var fwd := hv.normalized() * maxf(hv.length(), 0.06)
	if test_move(xf2, fwd): return
	var xf3 := xf2.translated(fwd)
	var col := KinematicCollision3D.new()
	if test_move(xf3, Vector3(0, -step_h - 0.02, 0), col) and col.get_normal().y > 0.7:
		var p := xf3.origin + col.get_travel()
		if p.y - xf.origin.y > 0.02:
			global_position = p

func _surface() -> String:
	var c := get_last_slide_collision()
	if c and c.get_collider() and c.get_collider().has_meta("surface"):
		return c.get_collider().get_meta("surface")
	return "concrete"

func place(pos: Vector3, face_yaw := NAN) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if not is_nan(face_yaw):
		yaw = face_yaw

func look_at_point(p: Vector3) -> void:
	var d := p - cam.global_position
	yaw = atan2(-d.x, -d.z)
	pitch = clamp(atan2(d.y, Vector2(d.x, d.z).length()), deg_to_rad(-80), deg_to_rad(80))
