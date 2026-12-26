class_name HareBody extends CharacterBody3D
## 1인칭 주인공의 몸. 벽·천장·물건에 실제로 부딪히고, 자세마다 몸 크기가 달라진다.
## 원점은 발밑이다. 눕거나 미끄러질 때는 지름 46cm 공이 몸통을 대신하고 다리는 뒤따라 끌린다.
enum Act { WALK, AIR, SLIDE, FALL, RISE, HOLD, CLIMB, SQUEEZE }
enum Pose { STAND, CROUCH, LIE }
const TALL := {Pose.STAND:1.7,Pose.CROUCH:1.08,Pose.LIE:.46}
const EYES := {Pose.STAND:1.56,Pose.CROUCH:.93,Pose.LIE:.34}
const PACE := {Pose.STAND:2.05,Pose.CROUCH:1.05,Pose.LIE:.62}
const RUN := 5.1
const GIRTH := .24
const LOW_GIRTH := .23
const THIN := .15
const STEP := .32
const FALLS := 9.81
const JUMP := 2.95
## 바닥마다 서 있을 수 있는 기울기(tan)와 미끄러질 때의 마찰
const GRIP := {"concrete":[1.,.55],"stone":[1.,.55],"moss":[.36,.1],"dirt":[.8,.42],"leaves":[.5,.25],"wood":[.8,.4],"metal":[.7,.3],"plaster":[.9,.5]}
## 밧줄은 가슴 앞에 온다.
const ROPE_AHEAD := .27
const HARD_LANDING := 5.4
const FALL_LANDING := 7.2

var act := Act.WALK
var pose := Pose.STAND
var clock := 0.
var look := Vector2.ZERO
var facing := 0.
var hull: CollisionShape3D
var capsule: CapsuleShape3D
var camera: Camera3D
var sense := HareBodySense.new()
var sound: HareBodySound
var figure: HareBodyFigure

var taps := {}
var wish := Vector3.ZERO
var keys := Vector2.ZERO
var running := false
var sprint := 0.
var ground := "concrete"
var ground_normal := Vector3.UP
var hand_wall := Vector3.INF
var hand_wall_normal := Vector3.ZERO
## 벽에 세게 부딪힌 뒤 두 손으로 벽을 짚고 있는 시간
var brace := 0.
var stride := 0.
var foot_side := 1.
var lag := Vector3.ZERO
var eye_tall := 1.56
var lean := Vector3.ZERO
var tilt := Vector3.ZERO
var peak := 0.
var air := 0.
var pressed_wall := 0.
var bump_rest := 0.
var stagger := 0.
var skid := 0.
var slip_load := 0.
var depth := 0.
var slope_time := 0.
var still := 0.
var joint := 0.
var contact := Vector3.UP
var fell := ""
## 미끄러지다 허공으로 나갔는가. 발이 아니라 엉덩이로 떨어진다.
var seated := false
## 오르다 밀리면 등지고 돌지 않고 배를 댄 채 발부터 내려간다.
var belly := false
var fall_strength := 0.
var hold: HareBodyHold
var reach := 0.
var hold_view := 0.
var climb_from := Vector3.ZERO
var climb_over := Vector3.ZERO
var climb_time := .6
var climb_after := Pose.STAND
## 위에서 사다리로 내려설 때, 자리를 잡은 뒤 붙잡을 사다리
var climb_into: HareBodyHold
var squeeze_way := Vector3.ZERO
var hips := Vector3.ZERO
var feet := Vector3.ZERO
var was_at := Vector3.ZERO
## 그리는 순간의 발 자리. 물리 틱 사이를 이어 준다.
var seen := Vector3.ZERO
var before := Transform3D.IDENTITY
var now := Transform3D.IDENTITY
var notice := ""

func _ready() -> void:
	add_to_group("body")
	capsule = CapsuleShape3D.new()
	hull = CollisionShape3D.new()
	hull.shape = capsule
	add_child(hull)
	resize(GIRTH,TALL[Pose.STAND])
	floor_max_angle = deg_to_rad(50.)
	floor_snap_length = .3
	safe_margin = .008
	# 굴러다니는 물건을 밟았을 때 그 속도를 물려받아 튕겨 나가지 않게 한다.
	platform_floor_layers = 0
	platform_wall_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	camera = Camera3D.new()
	camera.top_level = true
	camera.near = .035
	camera.far = 400.
	camera.fov = 72.
	add_child(camera)
	sound = HareBodySound.new()
	add_child(sound)
	figure = HareBodyFigure.new()
	figure.body = self
	add_child(figure)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func place(at: Vector3,yaw: float) -> void:
	global_position = at
	look = Vector2(yaw,0)
	facing = yaw
	velocity = Vector3.ZERO
	peak = at.y
	hips = at
	feet = at
	was_at = at
	seen = at
	see(0.)
	before = now

# --- 입력. 플레이어가 누르는 것만 여기로 들어온다. ---

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		turn_view(-event.relative*.0022)
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key==KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		taps[key] = .14
	if event is InputEventJoypadButton and event.pressed:
		var keyed: int = {JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_C,JOY_BUTTON_Y:KEY_Z,JOY_BUTTON_X:KEY_E}.get(event.button_index,KEY_NONE)
		taps[keyed] = .14

## 조금 일찍 누른 것도 받아 준다.
func tapped(key: int) -> bool:
	if taps.get(key,0.)>0.:
		taps.erase(key)
		return true
	return false

func turn_view(by: Vector2) -> void:
	look.y = clampf(look.y+by.y,-1.45,1.45)
	look.x = wrapf(look.x+by.x,-PI,PI)
	# 끼거나 매달린 몸에서는 고개가 돌아가는 만큼만 본다.
	var free := PI
	if act==Act.SLIDE or act==Act.FALL:
		free = 1.9
	elif act==Act.HOLD:
		free = 2.1
	if free<PI:
		var off := wrapf(look.x-facing,-PI,PI)
		look.x = wrapf(facing+clampf(off,-free,free),-PI,PI)

func stick(axis: int) -> float:
	var value := Input.get_joy_axis(0,axis)
	return 0. if absf(value)<.16 else value

func read_keys(dt: float) -> void:
	for key: int in taps.keys():
		taps[key] -= dt
	keys = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S)))
	keys += Vector2(stick(JOY_AXIS_LEFT_X),-stick(JOY_AXIS_LEFT_Y))
	keys = keys.limit_length(1.)
	turn_view(Vector2(-stick(JOY_AXIS_RIGHT_X),-stick(JOY_AXIS_RIGHT_Y))*dt*2.6)
	turn_view(Vector2(Input.get_axis("ui_right","ui_left")*1.8,Input.get_axis("ui_down","ui_up"))*dt)
	running = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_STICK)
	wish = Vector3(keys.x,0,-keys.y).rotated(Vector3.UP,look.x)

# --- 몸 크기와 둘레 살피기 ---

func resize(r: float,tall: float) -> void:
	capsule.radius = r
	capsule.height = maxf(tall,r*2.)
	hull.position.y = capsule.height*.5

func girth() -> float:
	return capsule.radius

func tall() -> float:
	return capsule.height

func middle() -> Vector3:
	return global_position+Vector3.UP*tall()*.5

## 그 자리에 그 크기의 몸이 들어가는가. 바닥에 닿는 3cm는 봐준다.
func fits(at: Vector3,r: float,high: float) -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = r-.012
	probe.height = maxf(high-.03,r*2.-.02)
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = probe
	ask.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*(probe.height*.5+.03))
	ask.exclude = [get_rid()]
	for found in get_world_3d().direct_space_state.intersect_shape(ask,8):
		if not found.collider is RigidBody3D:
			return false
	return true

func ray(from: Vector3,to: Vector3) -> Dictionary:
	var ask := PhysicsRayQueryParameters3D.create(from,to,1,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ask)

## 공을 밀어 볼 때 막히지 않고 가는 비율
func sweep(from: Vector3,by: Vector3,r: float) -> float:
	var ball := SphereShape3D.new()
	ball.radius = r
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform = Transform3D(Basis.IDENTITY,from)
	ask.motion = by
	ask.exclude = [get_rid()]
	return get_world_3d().direct_space_state.cast_motion(ask)[0]

func kind_of(thing: Object) -> String:
	return thing.get_meta("surface","concrete") if thing else "concrete"

func feel_ground() -> bool:
	var hit := ray(global_position+Vector3.UP*.4,global_position+Vector3.DOWN*.42)
	if hit.is_empty():
		return false
	ground_normal = hit.normal
	ground = kind_of(hit.collider)
	return true

## 발밑 기울기(tan)
func steepness() -> float:
	return sqrt(maxf(0.,1.-ground_normal.y*ground_normal.y))/maxf(ground_normal.y,.05)

func feel_water() -> void:
	var was := depth
	depth = 0.
	for pool: Node3D in get_tree().get_nodes_in_group("body_water"):
		var space: AABB = pool.get_meta("pool")
		var p := global_position
		if p.x>space.position.x and p.x<space.end.x and p.z>space.position.z and p.z<space.end.z and p.y>space.position.y-.4 and p.y<space.end.y:
			depth = space.end.y-p.y
	if depth>.12 and was<=.12 and velocity.y< -1.2:
		sound.splash(clampf(-velocity.y/6.,.3,1.2))

func set_pose(next: int) -> bool:
	if next==Pose.LIE and depth>.3:
		notice = "물이 깊어 엎드릴 수 없음"
		return false
	var r := LOW_GIRTH if next==Pose.LIE else GIRTH
	if TALL[next]>tall() and not fits(global_position,r,TALL[next]):
		return false
	if next==Pose.LIE and pose!=Pose.LIE:
		var back := Vector3(sin(look.x),0,cos(look.x))
		facing = look.x
		lay_out(back)
	pose = next
	resize(r,TALL[next])
	return true

# 막힌 데서 일어서려 하면 머리를 찧는다.
func rise_or_bump(next: int) -> void:
	for trial in range(next,pose):
		if set_pose(trial):
			return
	sense.hit(Vector3(0,-.5,0),Vector3(-.5,0,.3),.18)
	sound.thud("concrete",.25)
	notice = "머리 위가 막힘"

# --- 한 틱 ---

func _physics_process(dt: float) -> void:
	before = now
	was_at = global_position
	clock += dt
	bump_rest -= dt
	brace = maxf(0.,brace-dt)
	stagger = maxf(0.,stagger-dt)
	read_keys(dt)
	feel_water()
	var start := global_position
	match act:
		Act.WALK: walk(dt)
		Act.AIR: fly(dt)
		Act.SLIDE: slide(dt)
		Act.FALL: fallen(dt)
		Act.RISE: rise(dt)
		Act.HOLD: hang_on(dt)
		Act.CLIMB: climb(dt)
		Act.SQUEEZE: squeeze(dt)
	if act==Act.WALK and pose==Pose.LIE:
		drag_legs(global_position-start)
	if global_position.y< -40.:
		place(Vector3(-15.2,1.3,0),-PI/2.)
	shove(start,dt)
	sense.tick(dt)
	var effort := clampf(sprint/14.,0.,1.)
	sound.tick(dt,effort)
	see(dt)

func enter(next: int) -> void:
	act = next
	clock = 0.
	still = 0.

# --- 걷기·달리기·웅크리기·기기 ---

func walk(dt: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	if tapped(KEY_E) and grab():
		return
	if tapped(KEY_SPACE):
		if pose!=Pose.STAND:
			rise_or_bump(Pose.STAND)
		elif mantle(2.):
			return
		elif depth<.5:
			velocity.y = JUMP
			sense.hit(Vector3(0,-.25,0),Vector3(-.15,0,0),0.)
			sound.step(ground,.5)
			leave_ground()
			return
	var speed := Vector2(velocity.x,velocity.z).length()
	if tapped(KEY_C):
		if speed>3.6 and pose==Pose.STAND:
			begin_slide(true)
			return
		if pose==Pose.CROUCH:
			rise_or_bump(Pose.STAND)
		else:
			set_pose(Pose.CROUCH)
	if tapped(KEY_Z):
		if pose==Pose.LIE:
			rise_or_bump(Pose.CROUCH)
		else:
			set_pose(Pose.LIE)
	var solid := feel_ground()
	var grip: Array = GRIP.get(ground,GRIP.concrete)
	var steep := steepness()
	# 발이 버티지 못하는 기울기면 미끄러진다. 계단 모서리에서 잠깐 나온 값은 거른다.
	slope_time = slope_time+dt if solid and steep>float(grip[0]) and depth<.3 else 0.
	if slope_time>(.05 if speed>2.6 else .16):
		fell = "seat"
		sense.hit(Vector3(0,-.9,.3),Vector3(.9,0,foot_side*.5),.3)
		begin_slide(false)
		return
	var dash := running and pose==Pose.STAND and keys.y>.1 and depth<.45 and stagger<=0.
	sprint = clampf(sprint+dt if dash and speed>2.6 else sprint-dt*1.6,0.,14.)
	var top: float = PACE[pose]
	if dash:
		top = lerpf(RUN,4.3,smoothstep(8.,14.,sprint))
	top *= lerpf(1.,.72,maxf(0.,-keys.y))
	if not dash:
		top *= lerpf(1.,.86,absf(keys.x))
	top /= 1.+depth*1.15
	if stagger>0.:
		top *= .25
	# 오르막은 느리고 내리막은 조금 빠르다. 계단은 실제로 올라간 높이로 잰다.
	var flat_way := Vector3(velocity.x,0,velocity.z)
	if solid and speed>.2:
		var grade := -ground_normal.dot(flat_way/speed)/maxf(ground_normal.y,.3)
		top *= clampf(1.-grade*(.9 if grade>0. else .35),.45,1.14)
	var goal := wish*top
	var flat := Vector3(velocity.x,0,velocity.z)
	var gain := 9.
	if dash:
		gain = lerpf(8.,2.6,clampf(speed/RUN,0.,1.))
	elif speed>2.6:
		gain = 6.5
	if ground=="moss" and pose!=Pose.LIE:
		gain *= .42
	if dash and speed>2.6 and goal.length()>.1:
		# 달리는 몸은 바로 꺾이지 않는다. 옆으로 트는 힘은 앞으로 내는 힘보다 세다.
		var ahead := flat/speed
		var side := goal-ahead*goal.dot(ahead)
		flat += side.limit_length(11.*dt*(.4 if ground=="moss" else 1.))
		flat += ahead*clampf(goal.dot(ahead)-speed,-7.*dt,gain*dt)
	else:
		flat = flat.move_toward(goal,gain*dt)
	flat *= exp(-1.9*depth*dt*clampf(flat.length()-1.,0.,2.))
	watch_slip(flat,goal,dt)
	if act!=Act.WALK:
		return
	velocity = Vector3(flat.x,-1.5,flat.z)
	if pose!=Pose.LIE:
		step_up(flat*dt)
	var held := velocity
	var at := global_position
	move_and_slide()
	lag.y -= global_position.y-at.y
	meet_walls(held,dt)
	if act!=Act.WALK:
		return
	var moved := Vector2(global_position.x-at.x,global_position.z-at.z).length()
	if not is_on_floor() and not feel_ground():
		leave_ground()
		return
	peak = global_position.y
	stepping(moved,speed,dt)
	touch_wall(speed)

# 이끼 위에서 뛰다 급히 꺾거나 멈추면 발이 빠진다.
func watch_slip(flat: Vector3,goal: Vector3,dt: float) -> void:
	var speed := flat.length()
	var asked := (goal-flat).length()
	if ground=="moss" and pose==Pose.STAND and speed>3. and asked>2.2 and depth<.2:
		slip_load += dt*asked
	else:
		slip_load = maxf(0.,slip_load-dt*2.)
	if slip_load>.75:
		slip_load = 0.
		fall_down("back",speed)

func step_up(by: Vector3) -> void:
	if by.length()<.002:
		return
	var way := by.normalized()
	var reach_by := way*maxf(by.length(),.09)
	if not test_move(global_transform,reach_by):
		return
	var rise_hit := KinematicCollision3D.new()
	var lift := STEP
	if test_move(global_transform,Vector3.UP*STEP,rise_hit):
		lift = rise_hit.get_travel().y
	var raised := global_transform.translated(Vector3.UP*lift)
	if lift<.03 or test_move(raised,reach_by):
		return
	var down := KinematicCollision3D.new()
	var over := raised.translated(reach_by)
	if not test_move(over,Vector3.DOWN*(lift+.02),down):
		return
	var land := over.origin+down.get_travel()
	var gain := land.y-global_position.y
	# 둥근 발끝이 모서리에 걸친 것도 그 앞 윗면이 평평하면 단으로 본다.
	var tread := ray(land+way*(girth()+.03)+Vector3.UP*.3,land+way*(girth()+.03)+Vector3.DOWN*.2)
	if gain<.015 or gain>STEP or tread.is_empty() or tread.normal.y<.75 or tread.position.y-global_position.y>STEP:
		return
	lag -= land-global_position
	global_position = land

func stepping(moved: float,speed: float,dt: float) -> void:
	var length := .7
	if pose==Pose.LIE:
		length = .42
	elif pose==Pose.CROUCH:
		length = .5
	else:
		length = lerpf(.68,1.28,clampf((speed-1.2)/3.6,0.,1.))
	stride += moved/length
	if stride<1.:
		if speed<.15:
			stride = move_toward(stride,.35,dt)
		return
	stride -= 1.
	foot_side = -foot_side
	var hard := clampf(speed/RUN,0.,1.)
	var kind := "water" if depth>.03 else ground
	if pose==Pose.LIE:
		sound.scrape_goal = .16
		sound.step(kind,.12)
		sense.hit(Vector3(foot_side*.08,-.05,0),Vector3(0,0,foot_side*.12),0.)
		return
	sound.step(kind,lerpf(.22,.95,hard)*(.6 if pose==Pose.CROUCH else 1.))
	sense.hit(Vector3(0,-lerpf(.05,.42,hard),0),Vector3(-lerpf(.02,.16,hard),0,foot_side*lerpf(.03,.14,hard)),0.)

# 벽에 닿은 세기만큼 몸이 밀린다. 무릎 높이 턱에 뛰어들면 걸려 넘어진다.
func meet_walls(held: Vector3,dt: float) -> void:
	var lost := 0.
	var normal := Vector3.ZERO
	var kind := "concrete"
	for i in range(get_slide_collision_count()):
		var touch := get_slide_collision(i)
		var n := touch.get_normal()
		if touch.get_collider() is RigidBody3D:
			continue
		if n.y< -.5 and held.y>0.:
			continue
		if absf(n.y)<.6:
			var into := -Vector3(held.x,0,held.z).dot(Vector3(n.x,0,n.z).normalized())
			if into>lost:
				lost = into
				normal = Vector3(n.x,0,n.z).normalized()
				kind = kind_of(touch.get_collider())
	var asked := wish.length()>.3
	var progress := Vector2(get_real_velocity().x,get_real_velocity().z).length()
	if asked and progress<.45:
		pressed_wall += dt
		if pressed_wall>.1 and pose!=Pose.LIE and find_gap():
			return
	else:
		pressed_wall = 0.
	if lost<1.7 or bump_rest>0.:
		return
	bump_rest = .45
	var low := ray(global_position+Vector3.UP*.18,global_position+Vector3.UP*.18-normal*.6)
	var chest := ray(global_position+Vector3.UP*.75,global_position+Vector3.UP*.75-normal*.6)
	if lost>3. and not low.is_empty() and chest.is_empty() and pose==Pose.STAND:
		trip_over(normal,lost)
		return
	knock(normal,lost,kind)
	if lost>3.4:
		stagger = .5
		var palm := ray(global_position+Vector3.UP*1.28,global_position+Vector3.UP*1.28-normal*.7)
		if not palm.is_empty():
			brace = .75
			hand_wall = palm.position
			hand_wall_normal = palm.normal
		velocity.x = normal.x*.8
		velocity.z = normal.z*.8

# 발은 걸리고 윗몸은 턱을 넘어간다.
func trip_over(normal: Vector3,force: float) -> void:
	var edge := ray(global_position-normal*.4+Vector3.UP*.75,global_position-normal*.4+Vector3.DOWN*.1)
	var high: float = edge.position.y-global_position.y+.02 if not edge.is_empty() else 0.
	fall_down("front",force)
	if high>0. and fits(global_position+Vector3.UP*high,LOW_GIRTH,LOW_GIRTH*2.):
		global_position.y += high
		lag.y -= high
	velocity = -normal*force*.55

## 바깥에서 받은 충격. normal 은 부딪힌 면이 미는 쪽.
func knock(normal: Vector3,force: float,kind: String) -> void:
	var local := normal.rotated(Vector3.UP,-look.x)
	var s := clampf(force/6.,0.,1.3)
	sense.hit(local*s*2.4+Vector3.DOWN*s*.5,Vector3(local.z*s*1.8,-local.x*s*.8,-local.x*s*2.6),s*.62)
	sound.thud(kind,.2+s*.8)

# 천천히 걸으며 벽 옆을 지나면 손을 짚을 자리를 찾아 둔다.
func touch_wall(speed: float) -> void:
	if brace>0.:
		return
	hand_wall = Vector3.INF
	if pose!=Pose.STAND or speed<.3 or speed>2.6:
		return
	for side in [1.,-1.]:
		var from := global_position+Vector3.UP*1.18
		var way := Vector3(side*.8,0,-.6).rotated(Vector3.UP,look.x)
		var hit := ray(from,from+way*.62)
		if not hit.is_empty() and absf(hit.normal.y)<.3:
			hand_wall = hit.position
			hand_wall_normal = hit.normal
			return

func shove(start: Vector3,dt: float) -> void:
	for i in range(get_slide_collision_count()):
		var touch := get_slide_collision(i)
		var thing := touch.get_collider() as RigidBody3D
		if not thing or touch.get_normal().y>.6:
			continue
		var push := (global_position-start)/maxf(dt,.001)
		push = push.limit_length(5.)
		var force := maxf(.6,push.length())
		thing.apply_impulse(-touch.get_normal()*force*minf(thing.mass,4.)*.45,touch.get_position()-thing.global_position)
		if force>2. and bump_rest<=0.:
			bump_rest = .3
			sense.hit(Vector3(0,-.1,.2),Vector3(-.2,0,0),.1)
			sound.thud(kind_of(thing),.4)

# --- 엎드린 몸의 다리. 가슴이 가는 대로 끌리고, 뒤로 물러나면 밀린다. ---

func lay_out(back: Vector3) -> void:
	var from := global_position+Vector3.UP*LOW_GIRTH
	hips = from+back*.5*sweep(from,back*.5,.14)
	feet = hips+back*.8*sweep(hips,back*.8,.1)

func drag_legs(by: Vector3) -> void:
	var chest := global_position+Vector3.UP*LOW_GIRTH
	if by.length()>1.:
		lay_out(Vector3(sin(look.x),0,cos(look.x)))
		return
	hips = follow(hips,chest,.42,.5,.14)
	feet = follow(feet,hips,.45,.8,.1)
	var line := chest-hips
	if Vector2(line.x,line.z).length()>.08:
		facing = atan2(-line.x,-line.z)

func follow(tail: Vector3,head: Vector3,near: float,far: float,r: float) -> Vector3:
	var gap := tail-head
	var goal := head+gap.normalized()*clampf(gap.length(),near,far)
	var move := goal-tail
	for i in range(2):
		if move.length()<.0005:
			break
		var part := sweep(tail,move,r)
		tail += move*part
		if part>=1.:
			break
		move = Vector3(move.x*.5,move.y+.02,move.z*.5)
	var under := ray(tail+Vector3.UP*.15,tail+Vector3.DOWN*.5)
	if not under.is_empty():
		tail.y = lerpf(tail.y,under.position.y+r,.35)
	return tail

# --- 공중과 착지 ---

func leave_ground() -> void:
	seated = false
	enter(Act.AIR)
	air = 0.
	peak = global_position.y
	hand_wall = Vector3.INF

func fly(dt: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	air += dt
	peak = maxf(peak,global_position.y)
	velocity.y -= FALLS*dt
	velocity.x = move_toward(velocity.x,velocity.x+wish.x,1.6*dt)
	velocity.z = move_toward(velocity.z,velocity.z+wish.z,1.6*dt)
	if tapped(KEY_E) and grab():
		return
	if tapped(KEY_SPACE) and mantle(1.75):
		return
	var held := velocity
	move_and_slide()
	if is_on_ceiling() and held.y>.5:
		knock(Vector3.DOWN,held.y*.8,"concrete")
	if is_on_floor():
		land(held)
		return
	# 가파른 면에 닿으면 그대로 타고 내려간다.
	for i in range(get_slide_collision_count()):
		var n := get_slide_collision(i).get_normal()
		if n.y>.3 and n.y<.64:
			begin_slide(false)
			return
	meet_walls(held,dt)

func land(held: Vector3) -> void:
	feel_ground()
	feel_water()
	var down := -held.y*maxf(.35,1.-depth*.9)
	var flat := Vector2(held.x,held.z).length()
	enter(Act.WALK)
	stride = 0.
	if depth>.1:
		sound.splash(clampf(down/5.,.3,1.2))
	var grip: Array = GRIP.get(ground,GRIP.concrete)
	var steep := steepness()
	if steep>float(grip[0]):
		sense.hit(Vector3(0,-down*.3,0),Vector3(-down*.1,0,0),clampf(down/9.,0.,.6))
		velocity = held.slide(ground_normal)
		begin_slide(false)
		return
	if seated and (flat>1.5 or down>3.):
		seated = false
		fall_down("seat",maxf(down,flat))
		return
	if down>=FALL_LANDING:
		fall_down("front" if flat>2. else "drop",down)
		return
	sound.step("water" if depth>.03 else ground,clampf(down/4.,.35,1.2))
	sense.hit(Vector3(0,-down*.42,0),Vector3(-down*.17,0,foot_side*down*.05),clampf((down-3.)/7.,0.,.6))
	if down>=HARD_LANDING:
		sound.thud(ground,.6)
		stagger = .45
		velocity.x *= .3
		velocity.z *= .3
		if pose==Pose.STAND:
			set_pose(Pose.CROUCH)

# --- 미끄러지기. 엉덩이를 대고 다리를 앞으로 뻗는다. ---

func begin_slide(chosen: bool) -> void:
	var was := global_position
	resize(LOW_GIRTH,LOW_GIRTH*2.)
	pose = Pose.LIE
	hand_wall = Vector3.INF
	if chosen:
		fell = "slide"
	if Vector2(velocity.x,velocity.z).length()>.4:
		facing = atan2(-velocity.x,-velocity.z)
	else:
		var down := Vector3(ground_normal.x,0,ground_normal.z)
		if down.length()>.05:
			facing = atan2(-down.x,-down.z)
	var down_way := Vector3(ground_normal.x,0,ground_normal.z)
	belly = not chosen and down_way.length()>.15 and down_way.normalized().dot(Vector3(-sin(look.x),0,-cos(look.x)))< -.25
	if belly:
		facing = atan2(down_way.x,down_way.z)
	velocity = velocity.slide(ground_normal)
	global_position = was+Vector3.UP*.01
	contact = ground_normal
	air = 0.
	joint = 0.
	enter(Act.SLIDE)

func slide(dt: float) -> void:
	var rub: Array = GRIP.get(ground,GRIP.concrete)
	var drag := float(rub[1])
	if keys.y< -.1:
		drag += .28
	glide(dt,drag,2.4)
	var speed := velocity.length()
	if tapped(KEY_E) and grab():
		return
	if air>.22:
		peak = global_position.y
		seated = true
		enter(Act.AIR)
		# 공중에서는 몸이 펴질 자리만큼만 편다.
		stand_as_fits(Pose.CROUCH)
		return
	if tapped(KEY_SPACE) and speed<4.5 and mantle(1.1):
		return
	still = still+dt if speed<.55 or depth>.35 else 0.
	if still<.22:
		return
	# 나무 따위에 걸려 멈췄어도 비탈이 가파르면 일어서지 못한다. 앉은 채 손으로 밀어 비켜난다.
	if feel_ground() and steepness()>float(GRIP.get(ground,GRIP.concrete)[0]) and depth<.35:
		if speed<.9:
			velocity += (wish-contact*wish.dot(contact))*8.*dt
		return
	enter(Act.RISE)

## 미끄러짐과 넘어짐이 함께 쓰는 물리. 닿은 면을 따라 흐르고, 닿은 만큼 마찰을 받는다.
func glide(dt: float,drag: float,steer: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.
	velocity += Vector3.DOWN*FALLS*dt
	var across := Vector3(cos(facing),0,-sin(facing))
	var side := wish.dot(across)
	if air<.1:
		velocity += across*side*steer*dt
	if depth>.05:
		velocity *= exp(-2.6*dt*minf(1.,depth*2.))
	var held := velocity
	var at := global_position
	move_and_slide()
	yield_velocity()
	var touched := false
	var hardest := 0.
	var knocked := Vector3.ZERO
	var kind := ground
	for i in range(get_slide_collision_count()):
		var touch := get_slide_collision(i)
		if touch.get_collider() is RigidBody3D:
			continue
		var n := touch.get_normal()
		if n.y>.25:
			touched = true
			contact = contact.slerp(n,1.-exp(-14.*dt)) if contact.dot(n)>-.9 else n
			ground = kind_of(touch.get_collider())
		var into := -held.dot(n)-(FALLS*dt*2. if n.y>.25 else 0.)
		if into>hardest:
			hardest = into
			knocked = n
			kind = kind_of(touch.get_collider())
	var speed := velocity.length()
	if touched:
		if air>.16:
			land_on_seat(hardest,kind)
			hardest = 0.
		air = 0.
		velocity = velocity.move_toward(Vector3.ZERO,drag*FALLS*maxf(contact.y,.3)*dt)
		velocity -= velocity*speed*.1*dt
	else:
		air += dt
	if hardest>1.15 and bump_rest<=0.:
		bump_rest = .2
		knock(Vector3(knocked.x,knocked.y*.4,knocked.z),hardest,kind)
	var flat := Vector2(velocity.x,velocity.z)
	if flat.length()>.7:
		var along := velocity if belly and act==Act.SLIDE else -velocity
		var turn := lerp_angle(facing,atan2(along.x,along.z),1.-exp(-9.*dt))
		var by := wrapf(turn-facing,-PI,PI)
		facing = turn
		look.x = wrapf(look.x+by,-PI,PI)
	# 배수로 이음매를 넘을 때마다 등에 덜컥 닿는다.
	if touched:
		joint += (global_position-at).length()
		if joint>.62 and ground in ["concrete","moss"]:
			joint = 0.
			var s := clampf(speed/7.,0.,1.)
			sense.hit(Vector3(0,s*.34,0),Vector3(s*.12,0,sin(clock*7.)*s*.16),0.)
			if s>.25:
				sound.step(ground,s*.22)
		sense.tremble(clampf(speed/7.,0.,1.)*(.42 if ground!="moss" else .3))
	sound.scrape_goal = clampf(speed/6.,0.,.9) if touched and speed>.3 else 0.

# 떠다니는 방식의 이동은 부딪혀도 속도를 그대로 둔다. 닿은 면으로 파고드는 몫을 직접 뺀다.
func yield_velocity() -> void:
	for i in range(get_slide_collision_count()):
		var touch := get_slide_collision(i)
		var n := touch.get_normal()
		var into := velocity.dot(n)
		if into<0.:
			var thing := touch.get_collider() as RigidBody3D
			velocity -= n*into*(1. if not thing else thing.mass/(thing.mass+60.))

func land_on_seat(hard: float,kind: String) -> void:
	var s := clampf(hard/7.,0.,1.)
	sense.hit(Vector3(0,-s*2.2,0),Vector3(-s*1.4,0,s*.5),s*.7)
	sound.thud(kind,.3+s*.7)
	if depth>.1:
		sound.splash(s+.3)

func stand_as_fits(best: int) -> void:
	for trial in range(best,Pose.LIE+1):
		if trial==Pose.LIE:
			resize(LOW_GIRTH,TALL[trial])
			pose = trial
			return
		if fits(global_position,GIRTH,TALL[trial]):
			resize(GIRTH,TALL[trial])
			pose = trial
			return

# --- 넘어지기 ---

## how: front 앞으로 걸려 넘어짐, back 뒤로 미끄러짐, drop 높은 데서 떨어져 주저앉음
func fall_down(how: String,force: float) -> void:
	fell = how
	fall_strength = clampf(force/8.,.35,1.2)
	facing = look.x
	hand_wall = Vector3.INF
	resize(LOW_GIRTH,LOW_GIRTH*2.)
	pose = Pose.LIE
	velocity.y = minf(velocity.y,0.)
	contact = ground_normal
	air = 0.
	enter(Act.FALL)
	var s := fall_strength
	match how:
		"front": sense.hit(Vector3(0,-.6,-1.*s),Vector3(-1.6*s,0,foot_side*1.1),.2)
		"back": sense.hit(Vector3(0,-.4,.8),Vector3(2.2*s,0,foot_side*1.2),.2)
		"drop","seat": sense.hit(Vector3(0,-2.6*s,0),Vector3(-1.8*s,0,foot_side*.9),.75*s)
	sound.step(ground,.8)
	skid = .24 if how in ["front","back"] else 0.

func fallen(dt: float) -> void:
	var rub: Array = GRIP.get(ground,GRIP.concrete)
	glide(dt,float(rub[1])*1.05+.08,.6)
	# 바닥을 짚는 순간은 넘어지기 시작하고 조금 뒤에 온다.
	if skid>0.:
		skid -= dt
		if skid<=0.:
			sound.thud(ground,.55+fall_strength*.5)
			sense.hit(Vector3(0,-1.7*fall_strength,0),Vector3(1. if fell=="front" else -1.,0,-foot_side*.8)*fall_strength,.55*fall_strength)
			if depth>.05:
				sound.splash(.8)
	if air>.35:
		enter(Act.AIR)
		stand_as_fits(Pose.CROUCH)
		return
	still = still+dt if velocity.length()<.5 else 0.
	var wait := .3+fall_strength*.5
	if clock>.55 and still>wait*(.45 if keys.length()>.2 else 1.6):
		enter(Act.RISE)

# 바닥을 짚고 무릎을 세워 일어난다. 위가 막혔으면 그 높이까지만.
func rise(dt: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	sound.scrape_goal = 0.
	velocity.x = move_toward(velocity.x,0.,4.*dt)
	velocity.z = move_toward(velocity.z,0.,4.*dt)
	velocity.y -= FALLS*dt
	move_and_slide()
	if clock<.28:
		return
	var crouched := fits(global_position,GIRTH,TALL[Pose.CROUCH])
	if not crouched:
		lay_out(Vector3(sin(facing),0,cos(facing)))
		pose = Pose.LIE
		resize(LOW_GIRTH,TALL[Pose.LIE])
		enter(Act.WALK)
		return
	if clock<.62:
		pose = Pose.CROUCH
		resize(GIRTH,TALL[Pose.CROUCH])
		return
	if fits(global_position,GIRTH,TALL[Pose.STAND]):
		pose = Pose.STAND
		resize(GIRTH,TALL[Pose.STAND])
	fell = ""
	enter(Act.WALK)

# --- 사다리와 밧줄 ---

func near_hold() -> HareBodyHold:
	var best: HareBodyHold
	var least := 1.15
	for thing: HareBodyHold in get_tree().get_nodes_in_group("body_hold"):
		var s := clampf(global_position.y+1.-thing.foot().y,0.,thing.length)
		var spot := thing.at(s)
		if thing.rope and thing.nodes.size()>0:
			spot = thing.nodes[clampi(int((1.-s/thing.length)*HareBodyHold.LINKS),0,HareBodyHold.LINKS)]
		var gap := Vector2(spot.x-global_position.x,spot.z-global_position.z).length()
		var high := global_position.y-thing.top().y
		if gap<least and high<1.6 and global_position.y>thing.foot().y-1.7:
			least = gap
			best = thing
	return best

func grab() -> bool:
	var found := near_hold()
	if not found:
		return false
	var from_top := global_position.y>found.top().y-.5 and act==Act.WALK and not found.rope
	if from_top:
		return step_down_to(found)
	hold = found
	velocity = Vector3.ZERO if not found.rope else velocity
	pose = Pose.STAND
	hand_wall = Vector3.INF
	resize(GIRTH*.92,1.6)
	reach = clampf(global_position.y-found.foot().y,0.,found.length-1.3)
	if found.rope:
		found.gripped = clampf(found.top().y-(global_position.y+1.55),.4,found.length-.2)
	var out := found.out()
	facing = atan2(out.x,out.z)
	hold_view = .35
	stride = 0.
	sound.step("metal" if not found.rope else "leaves",.5)
	sense.hit(Vector3(0,-.2,-.3),Vector3(-.2,0,.1),.1)
	enter(Act.HOLD)
	return true

# 위에서는 돌아서서 뒷걸음으로 구멍 위로 나간 뒤 첫 단까지 몸을 내린다.
func step_down_to(found: HareBodyHold) -> bool:
	reach = found.length-1.25
	var spot := found.at(reach)+found.out()*.37
	if not fits(spot,GIRTH*.92,1.6):
		return false
	climb_from = global_position
	climb_over = spot
	climb_time = 1.15
	climb_into = found
	hold = null
	var out := found.out()
	facing = atan2(out.x,out.z)
	pose = Pose.STAND
	velocity = Vector3.ZERO
	hand_wall = Vector3.INF
	stride = 0.
	sound.step("metal",.4)
	enter(Act.CLIMB)
	return true

func let_go(push: Vector3) -> void:
	if hold and hold.rope:
		hold.gripped = -1.
	hold = null
	stand_as_fits(Pose.STAND)
	velocity += push
	leave_ground()

func hang_on(dt: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	hold_view = maxf(0.,hold_view-dt)
	# 막 붙잡았을 때만 고개를 손 쪽으로 돌린다.
	if hold_view>0.:
		look.x = lerp_angle(look.x,facing,1.-exp(-9.*dt))
	if tapped(KEY_SPACE):
		if hold.rope and mantle(1.9):
			return
		var away := Vector3(-sin(look.x),0,-cos(look.x))
		var push := away*1.9+Vector3.UP*1.3
		if not hold.rope and away.dot(hold.out())<0.:
			push = hold.out()*1.6+Vector3.UP*.4
		sound.step("wood",.4)
		let_go(push)
		return
	if tapped(KEY_C) or tapped(KEY_E):
		let_go(Vector3.ZERO)
		return
	# 손을 바꿔 잡을 때마다 한 번씩 힘이 들어간다.
	var beat := .35+.95*absf(sin(stride*PI))
	if hold.rope:
		on_rope(dt,beat)
	else:
		on_ladder(dt,beat)

func hand_over(moved: float,gap: float) -> void:
	stride += absf(moved)/gap
	if stride>=1.:
		stride -= 1.
		foot_side = -foot_side
		sound.step("metal" if not hold.rope else "leaves",.3)
		sense.hit(Vector3(foot_side*.12,-.12,0),Vector3(-.08,0,foot_side*.16),0.)

func on_ladder(dt: float,beat: float) -> void:
	var by := keys.y*.82*beat*dt
	var goal := hold.at(reach)+hold.out()*.37
	var move := goal-global_position
	if move.length()>.02:
		# 붙잡으러 가는 동안은 천천히 끌린다.
		var hit := move_and_collide(move.limit_length(2.6*dt))
		if hit and clock>1.2:
			let_go(Vector3.ZERO)
			return
		if move.length()>.12:
			return
	if absf(by)<.0001:
		return
	var hit := move_and_collide(Vector3.UP*by)
	if hit and by>0. and hit.get_normal().y< -.5:
		if absf(keys.y)>.5 and bump_rest<=0.:
			bump_rest = .8
			knock(Vector3.DOWN,1.4,"metal")
		return
	reach += by
	hand_over(by,HareBodyHold.RUNG)
	if by<0. and reach<=.03:
		let_go(Vector3.ZERO)
		return
	if reach>hold.length-.95 and by>0.:
		if hold.landing!=Vector3.INF and climb_to(hold.landing,1.05):
			return
		reach = hold.length-.95
	reach = clampf(reach,0.,hold.length)

# 쥔 자리까지가 진자다. A·D 로 흔들고 W·S 로 오르내린다.
func on_rope(dt: float,beat: float) -> void:
	var by := keys.y*.72*beat*dt
	hold.gripped = clampf(hold.gripped-by,.3,hold.length-.1)
	hand_over(by,.42)
	var peg := hold.top()
	var hang_at := Vector3.UP*1.55+Vector3(-sin(facing),0,-cos(facing))*ROPE_AHEAD
	var grip := global_position+hang_at
	velocity.y -= FALLS*dt
	velocity += Vector3(keys.x,0,0).rotated(Vector3.UP,look.x)*2.1*dt
	velocity *= exp(-.55*dt)
	var next := grip+velocity*dt
	var gap := next-peg
	if gap.length()>hold.gripped:
		var fixed := peg+gap.normalized()*hold.gripped
		velocity = (fixed-grip)/dt
	velocity = velocity.limit_length(6.)
	var want := velocity
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var n := get_slide_collision(i).get_normal()
		if n.y>.7 and keys.y<0.:
			let_go(Vector3.ZERO)
			return
		var into := -want.dot(n)
		if into>1.2 and bump_rest<=0.:
			bump_rest = .4
			knock(n,into,"stone")
	yield_velocity()
	hold.hang(global_position+hang_at,dt)
	if keys.y>0. and hold.landing!=Vector3.INF and global_position.y+1.35>hold.landing.y and climb_to(hold.landing,1.1):
		return

# --- 짚고 넘어가기 ---

## 앞에 손이 닿는 턱이 있으면 짚고 올라선다. high 는 발에서 턱까지의 한도.
func mantle(high: float) -> bool:
	var way := Vector3(-sin(look.x),0,-cos(look.x))
	var space := get_world_3d().direct_space_state
	for far in [.36,.5,.68]:
		var over: Vector3 = global_position+way*(girth()+far)
		var hit := ray(over+Vector3.UP*(high+.25),over+Vector3.UP*.33)
		if hit.is_empty() or hit.normal.y<.75 or hit.collider is RigidBody3D:
			continue
		var gain: float = hit.position.y-global_position.y
		if gain>high or gain<.33:
			continue
		# 턱보다 위로 손을 뻗을 틈이 있어야 한다.
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(middle()+Vector3.UP*maxf(0.,gain-tall()*.5+.2),over+Vector3.UP*(gain+.2),1,[get_rid()])).is_empty():
			continue
		if climb_to(hit.position,.42+gain*.36):
			return true
	return false

func climb_to(spot: Vector3,seconds: float) -> bool:
	var after := -1
	for trial in [Pose.STAND,Pose.CROUCH,Pose.LIE]:
		if fits(spot,LOW_GIRTH if trial==Pose.LIE else GIRTH,TALL[trial]):
			after = trial
			break
	if after<0:
		return false
	if hold and hold.rope:
		hold.gripped = -1.
	hold = null
	climb_into = null
	climb_from = global_position
	climb_over = spot+Vector3.UP*.01
	climb_time = seconds
	climb_after = after
	facing = atan2(climb_from.x-spot.x,climb_from.z-spot.z)
	hand_wall = Vector3.INF
	velocity = Vector3.ZERO
	stride = 0.
	sound.scrape_goal = 0.
	sound.step("concrete",.45)
	enter(Act.CLIMB)
	return true

func climb(dt: float) -> void:
	var t := clampf(clock/climb_time,0.,1.)
	if climb_into:
		look.x = lerp_angle(look.x,facing,1.-exp(-7.*dt))
		look.y = lerpf(look.y,-.35,1.-exp(-4.*dt))
		resize(LOW_GIRTH,TALL[Pose.LIE])
		var away := smoothstep(0.,.6,t)
		var low := smoothstep(.42,1.,t)
		global_position = Vector3(lerpf(climb_from.x,climb_over.x,away),lerpf(climb_from.y,climb_over.y,low),lerpf(climb_from.z,climb_over.z,away))
		if t>=1.:
			hold = climb_into
			climb_into = null
			resize(GIRTH*.92,1.6)
			hold_view = 0.
			enter(Act.HOLD)
		return
	# 팔로 끌어올린 뒤에 앞으로 넘어간다. 낮은 자세로 넘어가 머리를 찧지 않는다.
	var up := smoothstep(0.,.68,t)
	var on := smoothstep(.48,1.,t)
	resize(LOW_GIRTH,TALL[Pose.LIE])
	global_position = Vector3(lerpf(climb_from.x,climb_over.x,on),lerpf(climb_from.y,climb_over.y,up),lerpf(climb_from.z,climb_over.z,on))
	if t>=1.:
		pose = climb_after
		resize(LOW_GIRTH if pose==Pose.LIE else GIRTH,TALL[pose])
		if pose==Pose.LIE:
			lay_out(Vector3(sin(facing),0,cos(facing)))
		peak = global_position.y
		sound.step(ground,.4)
		sense.hit(Vector3(0,-.4,0),Vector3(-.2,0,.1),0.)
		enter(Act.WALK)

# --- 벽 사이에 몸을 옆으로 끼워 지나기 ---

func find_gap() -> bool:
	var way := wish.normalized()
	var probe := middle()+way*.42
	var side := way.cross(Vector3.UP)
	# 살짝 비껴 선 것은 가운데로 끌어 준다.
	for shift: float in [0.,.07,-.07,.14,-.14]:
		var spot: Vector3 = global_position+side*shift
		if not fits(spot+way*.42,THIN,tall()) or not fits(spot,THIN,tall()):
			continue
		var a := ray(probe+side*shift,probe+side*(shift+.34))
		var b := ray(probe+side*shift,probe+side*(shift-.34))
		# 마주 보는 두 벽 사이라야 틈이다. 방구석은 아니다.
		if a.is_empty() or b.is_empty() or a.normal.dot(b.normal)> -.5:
			continue
		squeeze_way = way
		resize(THIN,tall())
		pressed_wall = 0.
		sense.hit(Vector3(0,0,.15),Vector3(0,0,.25),.08)
		sound.thud("plaster",.2)
		enter(Act.SQUEEZE)
		return true
	return false

func squeeze(dt: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var goal := wish*.52*(.55+.45*absf(sin(stride*PI)))
	# 벽에서 고르게 떨어지도록 조금씩 가운데로 옮긴다.
	var side := squeeze_way.cross(Vector3.UP).normalized()
	var a := ray(middle(),middle()+side*.4)
	var b := ray(middle(),middle()-side*.4)
	if not a.is_empty() and not b.is_empty():
		var off := (middle().distance_to(a.position)-middle().distance_to(b.position))*.5
		goal += side*clampf(off*4.,-.2,.2)
	elif not a.is_empty() or not b.is_empty():
		# 한쪽만 벽이면 다 나온 것이다. 어깨를 펼 만큼 벽에서 떨어진다.
		goal += side*(-.25 if b.is_empty() else .25)
	velocity = Vector3(move_toward(velocity.x,goal.x,3.*dt),-1.5,move_toward(velocity.z,goal.z,3.*dt))
	var at := global_position
	move_and_slide()
	var moved := Vector2(global_position.x-at.x,global_position.z-at.z).length()
	stride += moved/.3
	sound.scrape_goal = clampf(moved/dt,0.,.6)*.3
	if stride>=1.:
		stride -= 1.
		foot_side = -foot_side
		sound.step("plaster",.14)
		sense.hit(Vector3(0,-.04,.05),Vector3(0,0,foot_side*.12),.03)
	if not feel_ground() and not is_on_floor():
		stand_as_fits(pose)
		leave_ground()
		return
	# 막 들어서는 자리는 아직 넓다. 가려는 앞까지 넓어야 몸을 바로 편다.
	var wide := fits(global_position,GIRTH,tall()) and (wish.length()<.2 or fits(global_position+wish.normalized()*.32,GIRTH,tall()))
	still = still+dt if wide else 0.
	if still>.06:
		resize(GIRTH,tall())
		sound.scrape_goal = 0.
		enter(Act.WALK)

# --- 눈 ---

func see(dt: float) -> void:
	var goal := float(EYES[pose])
	var rest := Vector3.ZERO
	var lean_to := Vector3.ZERO
	var quick := 9.
	var ahead := Vector3(-sin(facing),0,-cos(facing))
	match act:
		Act.WALK:
			var flat := Vector3(velocity.x,0,velocity.z)
			var local := flat.rotated(Vector3.UP,-look.x)
			var hard := clampf(flat.length()/RUN,0.,1.)
			if pose==Pose.LIE:
				lean_to = Vector3(sin(look.x),0,cos(look.x))*-.16
			# 걸음마다 오르내리고, 옆으로 가거나 뛰며 돌 때 몸이 기운다.
			var bounce := sin(stride*PI)
			rest = Vector3(foot_side*bounce*lerpf(.012,.03,hard),bounce*lerpf(.016,.05,hard)*minf(1.,flat.length()),0) if flat.length()>.2 else Vector3.ZERO
			lean_to.y += rest.y
			lean_to += Vector3(rest.x,0,0).rotated(Vector3.UP,look.x)
			rest = Vector3(-hard*hard*.035,0,-local.x*.008)
			quick = 7. if pose==Pose.STAND else 9.
		Act.AIR:
			rest = Vector3(clampf(velocity.y*.006,-.06,.02),0,0)
		Act.SLIDE:
			goal = .62
			lean_to = -ahead*.3
			quick = 12.
			var bank := contact.dot(Vector3(cos(facing),0,-sin(facing)))
			rest = Vector3(-.1,0,-bank*.5)
			if belly:
				goal = .4
				lean_to = ahead*.22
				rest = Vector3(.12,0,bank*.3)
		Act.FALL:
			quick = 13.
			match fell:
				"front":
					goal = .32
					lean_to = ahead*.38
					rest = Vector3(-.42,0,foot_side*.34)
				"back":
					goal = .3
					lean_to = -ahead*.4
					rest = Vector3(.62,0,-foot_side*.2)
				_:
					goal = .42
					rest = Vector3(-.35,0,foot_side*.16)
		Act.RISE:
			goal = lerpf(.45,.93,smoothstep(.1,.6,clock))
			quick = 6.
			rest = Vector3(-.3,0,foot_side*.09)*(1.-smoothstep(.2,.7,clock))
		Act.HOLD:
			goal = 1.5
			rest = Vector3(0,0,foot_side*sin(stride*PI)*.03)
		Act.CLIMB:
			var t := clock/climb_time
			goal = lerpf(1.3,.62,smoothstep(.2,.7,t))
			if climb_into:
				goal = 1.4
			quick = 14.
			rest = Vector3(-.22*sin(clampf(t,0.,1.)*PI),0,foot_side*.07*sin(clampf(t,0.,1.)*PI))
		Act.SQUEEZE:
			rest = Vector3(0,0,foot_side*.035)
	var soft := 1.-exp(-quick*dt) if dt>0. else 1.
	# 물속에 주저앉아도 고개는 물 위로 든다.
	goal = maxf(goal,depth+.16) if act!=Act.AIR else goal
	eye_tall = lerpf(eye_tall,goal,soft)
	lean = lean.lerp(lean_to,1.-exp(-minf(quick,9.)*dt) if dt>0. else 1.)
	tilt = tilt.lerp(rest,1.-exp(-8.*dt) if dt>0. else 1.)
	lag *= exp(-13.*dt)
	lag = lag.clamp(Vector3.ONE*-.35,Vector3.ONE*.35)
	var turned := Basis.from_euler(Vector3(look.y,look.x,0))
	var shaken := sense.angles()+tilt
	var pitch := clampf(look.y+shaken.x,-1.53,1.53)
	var aim := Basis.from_euler(Vector3(pitch,look.x+shaken.y,shaken.z))
	var goal_eye := global_position+Vector3.UP*eye_tall+lag+lean+turned*sense.offset()
	# 눈이 벽이나 천장을 뚫지 않게 몸통에서 눈까지 공을 밀어 본다.
	var from := global_position+Vector3.UP*clampf(eye_tall-.2,girth(),maxf(girth(),tall()-girth()))
	var reach_to := goal_eye-from
	var part := sweep(from,reach_to,.085)
	now = Transform3D(aim,from+reach_to*part)

func _process(_dt: float) -> void:
	var t := clampf(Engine.get_physics_interpolation_fraction(),0.,1.)
	var shown := Transform3D(before.basis.slerp(now.basis,t),before.origin.lerp(now.origin,t))
	camera.global_transform = shown
	seen = was_at.lerp(global_position,t)
	var rush := clampf((velocity.length()-3.)/5.,0.,1.) if act in [Act.SLIDE,Act.WALK] else 0.
	camera.fov = lerpf(camera.fov,72.+rush*5.,.08)
