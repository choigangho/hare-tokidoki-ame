class_name Player10
extends CharacterBody3D
## 세키네(플레이어), 1인칭. 언리얼 AsaCharacter + AsaBody 이식. 원점 = 발.
## 걷기 2.1 / 달리기 5.2 m/s, 턱 0.48 m(옛 Player.gd 의 다단계 step-up), 막히면 0.3~1.28 m 턱오르기(손 짚고 0.45초).
## 사다리(지름길, Ladder10): 앞에서 벽 쪽으로 걸으면 오름·지붕 끝에서 사다리 쪽으로 걸으면 내려감, 점프 = 손 놓기.
## 몸(AsaBody): 낮은 천장 자동 웅크리기·좁은 틈 옆걸음(반지름 0.19, 화면 6° 기울임)·얕은 웅크림(C/Ctrl −10 cm)·
## 앉기·미끄러짐·꾸벅·속도 제한(틈·장면·걸음 맞추기·카메라 들기·멈출 자리 앞).

static var shared: Player10

const EYE_STAND := 1.56
const RADIUS := 0.24
const HEIGHT := 1.76
const CROUCH_H := 0.84
const NARROW_R := 0.19
const NARROW_GAP := 0.72

var walk_speed := 2.1
var run_speed := 5.2
var step_h := 0.48
var jump_speed := 3.8

var yaw := 0.0
var pitch := 0.0
var roll_extra := 0.0
var lock_move := false        # 둘러보기만(여는 장면·앉기)
var frozen := false           # 암전·카드 중
var auto := false             # 시험용 자동 걷기
var auto_target = null        # Vector3 또는 null
var running := false
var bob := 0.0
var shake := 0.0
var mouse_sens := 0.5
var invert_y := false
var head_bob := 1.0

var head: Node3D
var cam: Camera3D
var hands: Hands10
var shape: CollisionShape3D
var capsule: CapsuleShape3D

# 턱오르기
var mantle_t := -1.0
var mantle_from := Vector3.ZERO
var mantle_to := Vector3.ZERO
var blocked_t := 0.0

# 사다리(Ladder10 자리표): 사다리 앞에서 벽 쪽으로 걸으면 붙어 오름, 지붕 끝에서 사다리 쪽으로 걸으면 내려감. 점프 = 손 놓기
const LADDER_SPEED := 1.1
var lad := {}
var lad_y := 0.0

# 몸(AsaBody)
var auto_posture := true
var crouched := false
var narrow := false
var eye := EYE_STAND
var eye_want := EYE_STAND
var soft := 0.0
var speed_cap := 0.0
var pace_cap := 0.0
var stop_at := Vector3.ZERO
var stop_r := 0.0
var stop_ramp := 6.0
var sitting := false
var sit_seat := Vector3.ZERO
var sit_face := Vector3.ZERO
var sit_eye := 0.78
var sit_t := 0.0
var sit_min := 1.5
var locked_by_me := false
var prev_lock := false
var slip_t := -1.0
var nod_t := -1.0
var nod_deg := 12.0
var roll := 0.0
var raise := 0.0
var raise_in := 0.0
var raise_stamp := -1.0
var cam_cap := 1.1
var _was_floor := true
var _prev_y := 0.0
var _cam_off := 0.0
var _clock := 0.0


func _init() -> void:
	shared = self


func _ready() -> void:
	add_to_group("player")
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.45
	shape = CollisionShape3D.new()
	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	shape.shape = capsule
	shape.position.y = HEIGHT * 0.5
	add_child(shape)
	head = Node3D.new()
	head.position.y = EYE_STAND
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 72.0          # 언리얼 수평 80° ≈ Godot 세로 시야(16:9) 51°… 아래 set_fov 에서 맞춤
	cam.near = 0.05
	cam.far = 1200.0
	head.add_child(cam)
	set_fov(80.0)
	hands = Hands10.new()
	cam.add_child(hands)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## 언리얼 FOV(가로) → Godot(세로, keep_height)
func set_fov(h_deg: float) -> void:
	var asp := 16.0 / 9.0
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(h_deg) * 0.5) / asp))


func eye_pos() -> Vector3:
	return cam.global_position


func eye_dir() -> Vector3:
	return -cam.global_transform.basis.z


func place(p: Vector3, face_yaw := NAN) -> void:
	global_position = p
	velocity = Vector3.ZERO
	_prev_y = p.y
	_cam_off = 0.0
	mantle_t = -1.0
	lad = {}
	if not is_nan(face_yaw): yaw = face_yaw


func look_at_point(p: Vector3, clamp_deg := 80.0) -> void:
	var d := p - (global_position + Vector3(0, EYE_STAND, 0))
	yaw = atan2(-d.x, -d.z)
	pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), deg_to_rad(-clamp_deg), deg_to_rad(clamp_deg))


func _pull_settings() -> Dictionary:
	var st := get_node_or_null("/root/UiSettings")
	if st:
		mouse_sens = st.mouse_sens
		invert_y = st.invert_y
		return {"pad": st.pad_sens, "dz": st.pad_deadzone}
	return {"pad": 0.5, "dz": 0.15}


## A·D 를 직접 셈(2026-12-13): 글 상자(한글 입력기)가 키 뗌을 삼키면 is_physical_key_pressed 가 눌림으로 남아 저절로 옆으로 감 →
## 이벤트로 세고, 멈춤(frozen)이 풀릴 때 비움.
var _ad := {}
var _was_frozen := false


func _input(e: InputEvent) -> void:
	if e is InputEventKey and not e.is_echo():
		var k := (e as InputEventKey).physical_keycode
		if k == KEY_A or k == KEY_D: _ad[k] = e.is_pressed() and not frozen


func _unhandled_input(e: InputEvent) -> void:
	_pull_settings()
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen and not auto:
		var k := 0.0006 + 0.0034 * mouse_sens
		yaw -= e.relative.x * k
		pitch = clampf(pitch - e.relative.y * k * (-1.0 if invert_y else 1.0), deg_to_rad(-85), deg_to_rad(85))


# ------------------------------------------------------------------ 몸(AsaBody) 바깥에서 부르는 것
func sit_at(seat: Vector3, face: Vector3, eye_above := 0.78, min_sec := 1.5) -> void:
	sitting = true; sit_seat = seat; sit_face = face; sit_eye = eye_above; sit_t = 0.0; sit_min = min_sec
	lock_move = true; locked_by_me = true


func stand_up() -> void:
	sitting = false
	if locked_by_me:
		lock_move = false
		locked_by_me = false


func slip() -> void:
	if slip_t < 0.0: prev_lock = lock_move
	slip_t = 0.0


func nod(deg := 12.0) -> void:
	nod_t = 0.0
	nod_deg = deg


func set_stop_near(at: Vector3, r: float, ramp := 6.0) -> void:
	stop_at = at; stop_r = r; stop_ramp = ramp


var film: Node = null


## UI 스레드 FilmCamera(그룹 film_camera)의 view_kick(도: x 숙임, y 돌기, z 기울기)
func _film_kick() -> Vector3:
	if film == null or not is_instance_valid(film):
		film = get_tree().get_first_node_in_group("film_camera")
		if film == null:
			return Vector3.ZERO
	var v: Variant = film.get("view_kick")
	return v if v is Vector3 else Vector3.ZERO


func set_camera_raise(a: float) -> void:
	raise_in = clampf(a, 0.0, 1.0)
	raise_stamp = _clock


func _ceiling(feet: Vector3, max_up: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.16
	q.shape = sp
	q.transform = Transform3D(Basis(), feet + Vector3(0, 0.4, 0))
	q.motion = Vector3(0, max_up - 0.4, 0)
	q.exclude = [get_rid()]
	var r := get_world_3d().direct_space_state.cast_motion(q)
	if r.size() == 2 and r[0] < 1.0: return 0.4 + (max_up - 0.4) * r[0] + 0.16
	return max_up + 1.0


func _gap(at: Vector3, right: Vector3) -> float:
	var s := get_world_3d().direct_space_state
	var w := 0.0
	for sgn in [1.0, -1.0]:
		var q := PhysicsRayQueryParameters3D.create(at, at + right * sgn * 1.2)
		q.exclude = [get_rid()]
		var h := s.intersect_ray(q)
		w += at.distance_to(h["position"]) if not h.is_empty() else 1.2
	return w


func _set_capsule(h: float, r: float) -> void:
	if absf(capsule.height - h) < 0.001 and absf(capsule.radius - r) < 0.001: return
	capsule.radius = r
	capsule.height = h
	shape.position.y = h * 0.5


# ------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if frozen != _was_frozen:
		_was_frozen = frozen
		_ad.clear()
		for a: String in ["move_left", "move_right", "move_forward", "move_back", "run", "jump"]:
			if InputMap.has_action(a): Input.action_release(a)
	_clock += dt
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	# 화살표 좌우 = 돌기(언리얼과 같음)
	if not frozen and not auto:
		if Input.is_physical_key_pressed(KEY_LEFT): yaw += deg_to_rad(90) * dt
		if Input.is_physical_key_pressed(KEY_RIGHT): yaw -= deg_to_rad(90) * dt
		var cfgv := _pull_settings()
		var lv := Input10.look_vector(cfgv.dz)
		var spd := deg_to_rad(70.0 + 220.0 * cfgv.pad)     # 감도 0.5 → 180°/s(예전 140° 보다 약간 빠름), 0 → 70, 1 → 290
		yaw -= lv.x * spd * dt
		pitch = clampf(pitch - lv.y * spd * 0.7 * dt * (-1.0 if invert_y else 1.0), deg_to_rad(-85), deg_to_rad(85))
	var move := Vector3.ZERO
	if not frozen and not lock_move:
		if auto:
			if auto_target is Vector3:
				var d: Vector3 = U.flat(auto_target - global_position)
				if d.length() > 0.4:
					move = d.normalized()
					yaw = U.interp_angle(yaw, U.yaw_of(move), dt, 6.0)
					pitch = U.interp(pitch, deg_to_rad(-4), dt, 2.0)
		else:
			var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_RIGHT): iv.x = 0.0   # 화살표는 돌기만
			if _ad.get(KEY_A, false): iv.x = -1.0
			if _ad.get(KEY_D, false): iv.x = 1.0
			move = fwd * -iv.y + right * iv.x
			if move.length() > 1.0: move = move.normalized()
			running = Input.is_action_pressed("run")
			if Input.is_action_just_pressed("jump") and is_on_floor(): velocity.y = jump_speed
		# 막힘 → 턱오르기
		if mantle_t < 0.0 and move.length() > 0.1 and is_on_floor() and Vector2(velocity.x, velocity.z).length() < 0.4: blocked_t += dt
		else: blocked_t = 0.0
		if blocked_t > 0.25:
			blocked_t = 0.0
			_try_mantle(U.flat(move).normalized())
	if _ladder(dt, move, fwd, right): return
	if mantle_t >= 0.0:
		mantle_t += dt / 0.45
		var a := clampf(mantle_t, 0.0, 1.0)
		var h := smoothstep(0.35, 1.0, a)
		global_position = Vector3(lerpf(mantle_from.x, mantle_to.x, h), lerpf(mantle_from.y, mantle_to.y, smoothstep(0.0, 0.6, a)), lerpf(mantle_from.z, mantle_to.z, h))
		velocity = Vector3.ZERO
		if a >= 1.0: mantle_t = -1.0
		_body(dt, fwd, right)
		_camera(dt)
		return
	var speed := _speed_cap(run_speed if running else walk_speed, fwd)
	var wish := move * speed
	var hv := Vector2(velocity.x, velocity.z)
	var rate := 10.0 if wish.length() > hv.length() else 14.0
	var k := 1.0 - exp(-rate * dt)
	if not is_on_floor(): k *= 0.3
	velocity.x = lerpf(velocity.x, wish.x, k)
	velocity.z = lerpf(velocity.z, wish.z, k)
	if not is_on_floor(): velocity.y -= 9.8 * dt
	else: velocity.y = minf(velocity.y, 0.0) if velocity.y < jump_speed * 0.9 else velocity.y
	_step_up(dt, wish)
	move_and_slide()
	var on := is_on_floor()
	if not on and _was_floor and velocity.y <= 0.5:     # 내려가다 발이 뜸: 60 cm 안이면 붙임
		var col := KinematicCollision3D.new()
		if test_move(global_transform, Vector3(0, -0.6, 0), col) and col.get_normal().y > cos(floor_max_angle):
			global_position.y += col.get_travel().y
			velocity.y = 0.0
			apply_floor_snap()
			on = true
	var dy := global_position.y - _prev_y
	if on and absf(dy) > 0.03 and absf(dy) < 1.0 and get_floor_normal().y > 0.95: _cam_off -= dy * 0.85
	_was_floor = on
	_prev_y = global_position.y
	_body(dt, fwd, right)
	_camera(dt)


func _speed_cap(base: float, fwd: Vector3) -> float:
	var c := base
	if crouched: c = minf(c, 1.2)
	if narrow: c = minf(c, 0.95)
	if speed_cap > 0.0: c = minf(c, speed_cap)
	if pace_cap > 0.0: c = minf(c, pace_cap)
	if soft > 0.5: c = minf(c, 1.5)
	if raise > 0.01: c = minf(c, lerpf(walk_speed, cam_cap, raise))
	if stop_r > 0.0:
		var to := U.flat(stop_at - global_position)
		if fwd.dot(to.normalized()) > 0.2: c = minf(c, walk_speed * clampf((to.length() - stop_r) / stop_ramp, 0.0, 1.0))
	return c


## 몸: 자동 웅크리기·틈·얕은 웅크림·앉기·미끄러짐(언리얼 AsaBody::TickComponent)
func _body(dt: float, fwd: Vector3, right: Vector3) -> void:
	var feet := global_position
	var vel := U.flat(velocity)
	var mdir := vel.normalized() if vel.length() > 0.2 else fwd
	eye_want = EYE_STAND
	if auto_posture and not sitting and mantle_t < 0.0:
		var ceil := minf(_ceiling(feet, 2.3), _ceiling(feet + mdir * 0.55, 2.3))
		var low := ceil < 1.78
		if low and not crouched: crouched = true
		elif not low and crouched and ceil > 1.9: crouched = false
		if low: eye_want = clampf(ceil - 0.22, 0.7, EYE_STAND)
		var chest := feet + Vector3(0, 1.2, 0)
		var mright := Vector3(-mdir.z, 0, mdir.x)
		var g := minf(_gap(chest, right), _gap(chest + mdir * 0.45, mright))
		if g < NARROW_GAP and not narrow: narrow = true
		elif g > NARROW_GAP + 0.08 and narrow and _gap(chest, right) > NARROW_GAP + 0.08: narrow = false
	_set_capsule(CROUCH_H if crouched else HEIGHT, NARROW_R if narrow else RADIUS)
	var soft_key := false     # 손 웅크리기(C/Ctrl) 뺌(사용자 2026-12-13). 낮은 천장 자동 웅크리기만 남김
	soft = U.approach(soft, 1.0 if soft_key else 0.0, dt, 5.0)
	eye_want -= 0.10 * U.smooth01(soft)
	if sitting:
		sit_t += dt
		eye_want = clampf(sit_seat.y + sit_eye - feet.y, 0.5, 2.0)
		if sit_t < 0.8: yaw = U.interp_angle(yaw, U.yaw_of(sit_face - global_position), dt, 5.0)
		if sit_t > sit_min and (Input.is_action_just_pressed("move_forward") or Input.is_action_just_pressed("move_back") or Input.is_action_just_pressed("interact")): stand_up()
	var jolt := 0.0
	if slip_t >= 0.0:
		slip_t += dt
		var d := slip_t / 0.25 if slip_t < 0.25 else (1.0 if slip_t < 1.25 else clampf(1.0 - (slip_t - 1.25) / 0.6, 0.0, 1.0))
		eye_want = lerpf(eye_want, 0.72, d)
		jolt = (0.45 - slip_t) * 0.06 if slip_t < 0.45 else 0.0
		lock_move = true
		if slip_t >= 1.85:
			slip_t = -1.0
			lock_move = prev_lock or sitting
	var rate := (30.0 if slip_t >= 0.0 and slip_t < 0.3 else 7.0) if eye_want < eye else 3.5
	eye = U.interp(eye, eye_want, dt, rate)
	var rin := raise_in if (raise_stamp >= 0.0 and _clock - raise_stamp < 0.25) else 0.0
	raise = U.approach(raise, rin, dt, 1.0 / 0.18)
	roll = U.interp(roll, deg_to_rad(6) if narrow else 0.0, dt, 4.0)
	if jolt > 0.0: _cam_off += randf_range(-1, 1) * jolt * 0.2


func _camera(dt: float) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	bob += dt * sp * 3.5 * head_bob
	var amp := clampf(sp / 4.0, 0.0, 1.0) * head_bob * (1.0 - 0.5 * raise)
	_cam_off = U.interp(_cam_off, 0.0, dt, 11.0)
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.01 if shake > 0.0 else Vector3.ZERO
	head.position = Vector3(sin(bob * 0.5) * 0.008 * amp, eye + sin(bob) * 0.016 * amp + _cam_off, 0) + j
	var nodp := 0.0
	if nod_t >= 0.0:
		nod_t += dt
		nodp = -deg_to_rad(nod_deg) * sin(clampf(nod_t / 0.7, 0.0, 1.0) * PI)
		if nod_t > 0.7: nod_t = -1.0
	rotation.y = yaw
	var kick := _film_kick()                  # UI 필름 카메라 손동작 흔들림(도)
	head.rotation = Vector3(pitch + nodp + deg_to_rad(kick.x), deg_to_rad(kick.y), roll + roll_extra + deg_to_rad(kick.z))


## 다단계 턱 오르기(옛 player/Player.gd 그대로)
func _step_up(dt: float, wish: Vector3) -> void:
	if not is_on_floor(): return
	var move_v := Vector3(velocity.x, 0, velocity.z)
	if move_v.length() < 0.08 and wish.length() > 0.2: move_v = wish * 0.5
	var hv := move_v * dt
	if hv.length() < 0.0005: return
	var xf := global_transform
	var dir := hv.normalized()
	if not test_move(xf, dir * maxf(hv.length(), 0.10)): return
	for try_h: float in [0.22, 0.36, step_h]:
		var up := Vector3(0, try_h, 0)
		if test_move(xf, up): continue
		var xf2 := xf.translated(up)
		for dist: float in [maxf(hv.length(), 0.14), 0.28]:
			var f: Vector3 = dir * dist
			if test_move(xf2, f): continue
			var xf3 := xf2.translated(f)
			var col := KinematicCollision3D.new()
			if test_move(xf3, Vector3(0, -try_h - 0.03, 0), col) and col.get_normal().y > 0.68:
				var ny := xf3.origin.y + col.get_travel().y
				if ny - xf.origin.y > 0.02 and ny - xf.origin.y <= step_h + 0.04:
					global_position.y = ny + 0.015
					return


## 사다리 몸 자리: 사다리 면에서 0.3 m 앞, 높이 lad_y(발).
func _lad_pos() -> Vector3:
	var at: Vector3 = lad["at"]
	var d: Vector3 = lad["d"]
	return Vector3(at.x - d.x * 0.3, lad_y, at.z - d.z * 0.3)


## 사다리 타기. 탔으면 true(이번 틱 이동 끝). 턱오르기 중엔 안 함(지붕 끝 → 사다리로 옮겨 가는 동안).
func _ladder(dt: float, move: Vector3, fwd: Vector3, right: Vector3) -> bool:
	if mantle_t >= 0.0 or Ladder10.list.is_empty(): return false
	var m := U.flat(move)
	if lad.is_empty():
		if m.length() < 0.3 or frozen or lock_move: return false
		var feet := global_position
		var mn := m.normalized()
		for L: Dictionary in Ladder10.list:
			var foot: Vector3 = L["foot"]
			var land: Vector3 = L["land"]
			var d: Vector3 = L["d"]
			if U.dist2d(feet, foot) < 0.7 and absf(feet.y - foot.y) < 0.6 and mn.dot(d) > 0.5:
				lad = L
				lad_y = feet.y
				return false
			if U.dist2d(feet, land) < 0.8 and absf(feet.y - land.y) < 0.6 and mn.dot(d) < -0.5:
				lad = L
				lad_y = land.y - 1.0
				mantle_from = feet; mantle_to = _lad_pos(); mantle_t = 0.0     # 지붕 끝에서 돌아 사다리에 매달림
				return false
		return false
	var foot2: Vector3 = lad["foot"]
	var land2: Vector3 = lad["land"]
	var d2: Vector3 = lad["d"]
	if Input.is_action_just_pressed("jump"):
		lad = {}
		return false
	var dir := 0.0
	if m.length() > 0.2 and absf(m.normalized().dot(d2)) > 0.2: dir = signf(m.dot(d2))
	lad_y = clampf(lad_y + dir * LADDER_SPEED * dt, foot2.y, land2.y)
	velocity = Vector3.ZERO
	global_position = _lad_pos()
	if dir > 0.0 and lad_y >= land2.y - 0.9:            # 손이 지붕 끝에 닿음 → 올라섬
		mantle_from = global_position; mantle_to = land2 + Vector3(0, 0.02, 0); mantle_t = 0.0
		lad = {}
	elif dir < 0.0 and lad_y <= foot2.y + 0.01:          # 땅에 닿음
		lad = {}
	_body(dt, fwd, right)
	_camera(dt)
	return true


## 턱오르기(언리얼 TryMantle): 앞 무릎 높이에 벽, 그 너머 0.3~1.28 m 위에 디딜 곳, 몸이 들어가면.
func _try_mantle(dir: Vector3) -> bool:
	if dir.length() < 0.1: return false
	var s := get_world_3d().direct_space_state
	var feet := global_position
	var r := capsule.radius
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 0.4, 0), feet + Vector3(0, 0.4, 0) + dir * (r + 0.45))
	q.exclude = [get_rid()]
	if s.intersect_ray(q).is_empty(): return false
	var over := feet + dir * (r + 0.65)
	q = PhysicsRayQueryParameters3D.create(over + Vector3(0, 1.4, 0), over + Vector3(0, 0.3, 0))
	q.exclude = [get_rid()]
	var h := s.intersect_ray(q)
	if h.is_empty(): return false
	var rise: float = h["position"].y - feet.y
	if rise < 0.3 or rise > 1.28 or h["normal"].y < 0.7: return false
	var to: Vector3 = h["position"] + Vector3(0, 0.02, 0)
	if test_move(Transform3D(Basis(), feet + Vector3(0, rise + 0.04, 0)), to - (feet + Vector3(0, rise + 0.04, 0))): return false
	mantle_from = feet; mantle_to = to; mantle_t = 0.0
	return true


## 지금 화면 한 장(손·화면 글 숨기고). 끝 장 현상에 씀.
func take_photo(w: int, h: int) -> Image:
	var hud_vis := []
	for n in get_tree().get_nodes_in_group("hide_in_photo"):
		hud_vis.append([n, n.visible])
		n.visible = false
	hands.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	hands.visible = true
	for p in hud_vis: p[0].visible = p[1]
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return img
