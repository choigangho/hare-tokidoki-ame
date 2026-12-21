extends Node3D
## F6의 카메라와 이동. 보행면은 각 장면이 직접 제공한다.
const EYE := 1.60
var cam: Camera3D
var foot := Vector2.ZERO
var level := 0.
var yaw := 315.
var pitch := -15.
var reviewing := false

func xyz(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x,h,-p.y)

func floor_at(_p: Vector2, _current: float) -> float:
	return INF

func move_to(p: Vector2) -> bool:
	var h := floor_at(p,level)
	if not is_finite(h):
		return false
	for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if not is_finite(floor_at(p+dir*.135,h)):
			return false
	foot = p
	level = h
	return true

func pose() -> void:
	cam.position = xyz(foot,level+EYE)
	cam.rotation_degrees = Vector3(pitch,13.-yaw,0.)

func _physics_process(dt: float) -> void:
	if reviewing:
		return
	var dir := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)))
	var step := dir.normalized().rotated(deg_to_rad(13.-yaw))*minf(.045,1.44*dt)
	if not step.is_zero_approx() and not move_to(foot+step):
		if is_zero_approx(step.x) or not move_to(foot+Vector2(step.x,0)):
			move_to(foot+Vector2(0,step.y))
	pose()

func _unhandled_input(event: InputEvent) -> void:
	if reviewing:
		return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw += event.relative.x*.12
		pitch = clampf(pitch-event.relative.y*.12,-85.,85.)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.keycode==KEY_R:
			foot = Vector2.ZERO
			level = 0.
			yaw = 315.
			pitch = -15.
