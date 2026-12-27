class_name HareBallPit extends Node3D
## 볼풀의 공. 몸 둘레의 공만 실제로 굴러다니고 나머지는 멈춰 둔다. 다 움직이게 두면 만 개가 한 덩어리로 함께 깨어난다.
## 공이 쌓인 모습은 미리 쌓아 둔 balls.bin 에서 읽는다. 볼풀 모양을 바꾸면 tools/story/ball_pile.cpp 로 다시 쌓는다.
const R := .048
const FILE := "res://story/resort/balls.bin"
const LEVEL := .56
const WAKE := .62
const REST := .85
const LAYER := 2
const PUSH := 4
const BIN := 16
const HUES := [Color(.78,.07,.07),Color(.95,.68,.04),Color(.07,.24,.66),Color(.06,.47,.20),Color(.93,.36,.55),Color(.94,.42,.07),Color(.88,.88,.84)]
var body: HareBody
var spots := PackedVector3Array()
var rids: Array[RID] = []
var ball: RID
var awake := {}
var turn := 0
var far_set: MultiMesh
var near_set: MultiMesh
## 그림의 몇 번째 자리에 어느 공이 있는지와 그 반대
var far_slots: Array[int] = []
var near_slots: Array[int] = []
var far_seat := {}
var near_seat := {}
var pushers: Array[RID] = []
var push_shapes: Array[RID] = []
var space: RID
var rattle: AudioStreamPlayer3D

func _ready() -> void:
	space = get_world_3d().space
	ball = PhysicsServer3D.sphere_shape_create()
	PhysicsServer3D.shape_set_data(ball,R)
	basin()
	recall()
	for i in range(spots.size()):
		rids.append(make_ball(spots[i]))
	far_set = show_set(7,3)
	near_set = show_set(9,5)
	for i in range(spots.size()):
		draw_ball(i,false)
	for r: float in [.25,.22,.17,.19,.11,.11]:
		var form := PhysicsServer3D.sphere_shape_create()
		PhysicsServer3D.shape_set_data(form,r)
		push_shapes.append(form)
		var pusher := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(pusher,PhysicsServer3D.BODY_MODE_KINEMATIC)
		PhysicsServer3D.body_add_shape(pusher,form)
		PhysicsServer3D.body_set_collision_layer(pusher,PUSH)
		PhysicsServer3D.body_set_collision_mask(pusher,LAYER)
		PhysicsServer3D.body_set_state(pusher,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis.IDENTITY,Vector3(0,-90,0)))
		PhysicsServer3D.body_set_space(pusher,space)
		pushers.append(pusher)
	shade()
	rattle = AudioStreamPlayer3D.new()
	rattle.stream = clatter()
	rattle.volume_db = -60.
	rattle.unit_size = 3.
	add_child(rattle)
	rattle.play()

func _exit_tree() -> void:
	for rid: RID in rids+pushers+push_shapes+[ball]:
		if rid.is_valid():
			PhysicsServer3D.free_rid(rid)

func make_ball(at: Vector3) -> RID:
	var made := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(made,PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(made,ball)
	PhysicsServer3D.body_set_param(made,PhysicsServer3D.BODY_PARAM_MASS,.03)
	PhysicsServer3D.body_set_param(made,PhysicsServer3D.BODY_PARAM_FRICTION,.25)
	PhysicsServer3D.body_set_param(made,PhysicsServer3D.BODY_PARAM_BOUNCE,.25)
	PhysicsServer3D.body_set_param(made,PhysicsServer3D.BODY_PARAM_LINEAR_DAMP,.5)
	PhysicsServer3D.body_set_param(made,PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP,2.)
	PhysicsServer3D.body_set_collision_layer(made,LAYER)
	PhysicsServer3D.body_set_collision_mask(made,LAYER|PUSH|BIN)
	PhysicsServer3D.body_set_state(made,PhysicsServer3D.BODY_STATE_TRANSFORM,global_transform*Transform3D(Basis.IDENTITY,at))
	PhysicsServer3D.body_set_space(made,space)
	return made

# 공만 부딪히는 두꺼운 그릇. 얇은 면으로는 눌린 공이 새어 나간다.
func basin() -> void:
	var a := HarePlayroom.PIT.position
	var b := HarePlayroom.PIT.end
	var x0 := HarePlayroom.EGG_X-HarePlayroom.EGG_HALF
	var x1 := HarePlayroom.EGG_X+HarePlayroom.EGG_HALF
	var lip := HarePlayroom.EGG_LIP
	bin(Vector3(a.x-1.,-1.,-3.),Vector3(b.x+1.,.03,b.y+3.5))
	bin(Vector3(a.x-1.,0,-.5),Vector3(a.x+.08,3.,b.y))
	bin(Vector3(b.x-.08,0,-.5),Vector3(b.x+1.,3.,b.y))
	bin(Vector3(a.x-1.,0,b.y-.08),Vector3(b.x+1.,HarePlayroom.PIT_WALL,b.y+.08))
	bin(Vector3(a.x-1.,0,-.6),Vector3(x0,3.,.07))
	bin(Vector3(x1,0,-.6),Vector3(b.x+1.,3.,.07))
	bin(Vector3(x0-.1,lip,-.0),Vector3(x1+.1,3.,.07))
	for side: Vector2 in [Vector2(x0-.5,x0),Vector2(x1,x1+.5)]:
		bin(Vector3(side.x,0,-3.),Vector3(side.y,2.5,0))
	var tilt := Transform3D(Basis(Vector3.RIGHT,PI/4.),Vector3(HarePlayroom.EGG_X,0,-.95))
	bin(Vector3(-.6,-.5,-4.),Vector3(.6,0,0),tilt)
	# 앞쪽 바닥은 높고 뒷벽 쪽이 깊다.
	bin(Vector3(a.x,0,1.7),Vector3(b.x,HarePlayroom.SHELF,b.y))
	var fall := atan2(HarePlayroom.SHELF,.8)
	bin(Vector3(-2.5,-.2,-.82),Vector3(2.5,0,0),Transform3D(Basis(Vector3.RIGHT,-fall),Vector3((a.x+b.x)*.5,HarePlayroom.SHELF,1.7)))

func bin(low: Vector3,high: Vector3,at := Transform3D.IDENTITY) -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = BIN
	solid.collision_mask = 0
	var form := BoxShape3D.new()
	form.size = high-low
	var holder := CollisionShape3D.new()
	holder.shape = form
	holder.position = (low+high)*.5
	solid.transform = at
	solid.add_child(holder)
	add_child(solid)

func recall() -> void:
	var raw := FileAccess.get_file_as_bytes(FILE)
	for i in range(raw.size()/6):
		spots.append(Vector3(raw.decode_s16(i*6),raw.decode_s16(i*6+2),raw.decode_s16(i*6+4))*.0004)

# --- 그리기 ---

func show_set(around: int,rings: int) -> MultiMesh:
	var mesh := SphereMesh.new()
	mesh.radius = R
	mesh.height = R*2.
	mesh.radial_segments = around
	mesh.rings = rings
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = spots.size()
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(HarePlayroom.PIT.position.x-2.,-.2,-3.5),Vector3(8.8,2.6,11.))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	# 묻힌 깊이는 세계 높이로 잰다.
	shown.material_override = HareResortKit.paint(Color.WHITE,.05,8,0.)
	(shown.material_override as ShaderMaterial).set_shader_parameter("sunk",global_position.y+LEVEL)
	# 공 9천여 개가 등마다 그림자를 그리면 무겁다. 묻힌 만큼 어두운 것은 셰이더가, 몸에 지는 그늘은 shade() 가 맡는다.
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	return many

func shade() -> void:
	var pit := HarePlayroom.PIT
	var cover := PlaneMesh.new()
	cover.size = pit.size
	var shown := MeshInstance3D.new()
	shown.mesh = cover
	shown.position = Vector3(pit.get_center().x,LEVEL-.08,pit.get_center().y)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shown)

# 그릴 공만 앞에서부터 채워 둔다. 표면에서 한참 묻힌 먼 공은 보이지 않으니 그리지 않는다.
func draw_ball(i: int,near: bool) -> void:
	keep(far_set,far_slots,far_seat,i,not near and spots[i].y>LEVEL-.24)
	keep(near_set,near_slots,near_seat,i,near)

func keep(many: MultiMesh,slots: Array[int],seat: Dictionary,i: int,shown: bool) -> void:
	if shown:
		if not seat.has(i):
			seat[i] = slots.size()
			slots.append(i)
			many.set_instance_color(seat[i],hue_of(i))
			many.visible_instance_count = slots.size()
		many.set_instance_transform(seat[i],Transform3D(Basis.IDENTITY,spots[i]))
	elif seat.has(i):
		var hole: int = seat[i]
		var last: int = slots.pop_back()
		seat.erase(i)
		if last!=i:
			slots[hole] = last
			seat[last] = hole
			many.set_instance_color(hole,hue_of(last))
			many.set_instance_transform(hole,Transform3D(Basis.IDENTITY,spots[last]))
		many.visible_instance_count = slots.size()

func hue_of(i: int) -> Color:
	var hue: Color = HUES[absi(i*7919+i/13)%HUES.size()]
	return (hue*(.9+.12*sin(i*1.7)))

# --- 몸과 만나기 ---

func _physics_process(dt: float) -> void:
	if not body:
		return
	var here := global_transform.affine_inverse()
	var p := here*body.global_position
	var a := HarePlayroom.PIT.position
	var b := HarePlayroom.PIT.end
	var inside := p.x>a.x-.3 and p.x<b.x+.3 and p.z>-1.2 and p.z<b.y+.3 and p.y<1.6
	var lying := body.tall()<.6
	var head := here*body.camera.global_position
	var parts: Array[Vector3] = []
	if lying:
		var ahead := Vector3(-sin(body.facing),0,-cos(body.facing))
		var side := Vector3(-ahead.z,0,ahead.x)
		var pull := sin(body.stride*PI)*body.foot_side*.16
		parts = [p+Vector3.UP*.24,here*body.hips,here*body.feet,head,p+ahead*(.46+pull)+side*.22+Vector3.UP*.16,p+ahead*(.46-pull)-side*.22+Vector3.UP*.16]
	else:
		parts = [p+Vector3.UP*.25,p+Vector3.UP*.55,p+Vector3.UP*.17,head,p+Vector3.UP*.8,p+Vector3.UP*.8]
	for i in range(pushers.size()):
		PhysicsServer3D.body_set_state(pushers[i],PhysicsServer3D.BODY_STATE_TRANSFORM,global_transform*Transform3D(Basis.IDENTITY,parts[i] if inside else Vector3(0,-90,0)))
	var sunk := clampf((LEVEL-p.y)/LEVEL,0.,1.) if inside and p.z<b.y and p.z> -.3 and p.x>a.x and p.x<b.x else 0.
	body.burden = lerpf(body.burden,sunk,.2)
	var tail := parts[2] if lying else p
	if inside:
		for n in range(spots.size()/6):
			turn = (turn+1)%spots.size()
			if not awake.has(turn) and away(spots[turn],p,tail)<WAKE:
				awake[turn] = 0.
				PhysicsServer3D.body_set_mode(rids[turn],PhysicsServer3D.BODY_MODE_RIGID)
				draw_ball(turn,true)
	var stir := 0.
	for i: int in awake.keys():
		var state := PhysicsServer3D.body_get_direct_state(rids[i])
		var at := here*state.transform.origin
		var speed := state.linear_velocity.length()
		stir += minf(speed,2.)
		if speed>4.:
			state.linear_velocity = state.linear_velocity*(4./speed)
		spots[i] = at
		awake[i] += dt
		if (not inside or away(at,p,tail)>REST) and (speed<.12 or awake[i]>6.):
			PhysicsServer3D.body_set_mode(rids[i],PhysicsServer3D.BODY_MODE_STATIC)
			awake.erase(i)
			draw_ball(i,false)
		else:
			near_set.set_instance_transform(near_seat[i],Transform3D(Basis.IDENTITY,at))
			if inside and awake[i]>5.:
				awake[i] = 0.
	rattle.position = p
	rattle.volume_db = lerpf(rattle.volume_db,linear_to_db(clampf(stir*.006*(1. if inside else .4),.0005,.8)),.18)

## 몸통 줄에서 공까지의 수평 거리
func away(at: Vector3,from: Vector3,to: Vector3) -> float:
	var line := Vector2(to.x-from.x,to.z-from.z)
	var gap := Vector2(at.x-from.x,at.z-from.z)
	var t := clampf(gap.dot(line)/maxf(line.length_squared(),.0001),0.,1.)
	return gap.distance_to(line*t)

# 속이 빈 플라스틱 공이 서로 부딪는 소리를 한 줄로 이어 만든다.
func clatter() -> AudioStreamWAV:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var rate := 22050
	var count := rate*3
	var wave := PackedFloat32Array()
	wave.resize(count)
	for n in range(150):
		var from := dice.randi()%count
		var tone := dice.randf_range(520.,1250.)
		var loud := pow(dice.randf(),2.)*.5+.05
		for i in range(900):
			var t := i/float(rate)
			wave[(from+i)%count] += loud*exp(-t*150.)*(sin(TAU*tone*t)*.7+sin(TAU*tone*2.31*t)*.3+dice.randf_range(-.5,.5)*exp(-t*900.))
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		bytes.encode_s16(i*2,int(clampf(wave[i]*.7,-1.,1.)*32000))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = bytes
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = count
	return sound
