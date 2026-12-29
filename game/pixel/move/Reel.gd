extends SceneTree
## 게임 진행과 무관한 동작 시험. 측정 한 행마다 정확히 한 장을 찍는다.
const Nagi = preload("res://pixel/move/Nagi.gd")
const Foe = preload("res://pixel/move/Foe.gd")
const Bike = preload("res://pixel/move/Bike.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var src := args[0] if args.size() else "res://pixel/move/plays/study_30.json"
	var tape: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src))
	if tape.has("size"):
		root.content_scale_size = Vector2i(tape["size"][0], tape["size"][1])
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("adb5bc")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color.WHITE
	world.ambient_light_energy = .84
	cam.environment = world
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-45,-30,0)
	var actors := [Nagi.new(), Foe.new()]
	for actor: Node3D in actors:
		actor.game = stage
		stage.add_child(actor)
		actor.puppet.hold(0.)
	Foe.veil(false)
	var bike: Node3D
	if tape.has("bike"):
		bike = Bike.new()
		stage.add_child(bike)
	var dt := 1./float(tape.fps)
	var start := Time.get_ticks_usec()
	for i in tape.n.size():
		var c: Array = tape.camera[i]
		cam.look_at_from_position(Vector3(c[0],c[1],c[2]), Vector3(c[3],c[4],c[5]))
		cam.fov = c[6]
		if c.size()>7: cam.rotate_object_local(Vector3.BACK, -c[7])
		if bike: bike.put(tape.bike[i])
		for j in 2:
			var actor: Node3D = actors[j]
			var row: Array = tape["n" if j==0 else "f"][i]
			actor.visible = not row.is_empty()
			if not actor.visible: continue
			pose_actor(actor, tape, i, j, dt)
		actors[0].apron.visible = actors[0].visible
		if actors[0].visible:
			if i==0 or i in tape.get("cuts",[]):
				actors[0].apron.now.clear()
				for k in 24: actors[0].apron.tick(.016)
			actors[0].apron.tick(dt)
		await RenderingServer.frame_post_draw
		if args.size()>1:
			var err := root.get_texture().get_image().save_png(args[1].path_join("%04d.png"%i))
			if err!=OK:
				quit(1)
				return
		else:
			while Time.get_ticks_usec()-start < (i+1)*dt*1000000.:
				await process_frame
			continue
		await process_frame
	stage.free()
	Foe.skins.clear()
	var puppet = load("res://pixel/move/Puppet.gd")
	if is_instance_valid(puppet.source): puppet.source.free()
	quit()

# 화면 재생과 관절 추출에서 같은 순서로 자세를 푼다. 숨긴 인물은 호출 전에 건너뛴다.
static func pose_actor(actor: Node3D, tape: Dictionary, i: int, j: int, dt: float) -> void:
	var row: Array = tape["n" if j == 0 else "f"][i]
	actor.position = Vector3(row[0],0.,row[1])
	actor.rotation.y = row[2]
	actor.puppet.pose = PackedFloat32Array(row.slice(3))
	actor.puppet.tick(dt)
	if j == 0 and tape.has("hands") and not tape.hands[i].is_empty():
		pose_hands(actor.puppet, tape.hands[i], tape.get("wrap_thumb", false))
	if j == 0 and tape.has("index") and tape.index[i] > 0.:
		point_up(actor.puppet, tape.index[i])

# 시험 재생에서만 오른손 검지를 편다. 손 전체의 기존 쥐기 값은 유지한다.
static func point_up(puppet: Node3D, amount: float) -> void:
	var sk: Skeleton3D = puppet.skeleton
	var hand: int = puppet.bone.hand_r
	var first: int = puppet.bone.index_01_r
	var tip: int = puppet.bone.index_03_r
	for id in [first, puppet.bone.index_02_r, tip]:
		var rest: Quaternion = sk.get_bone_rest(id).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(id, sk.get_bone_pose_rotation(id).slerp(rest, amount))
	var axis := sk.get_bone_global_pose(tip).origin - sk.get_bone_global_pose(first).origin
	if axis.length_squared() < .000001: return
	var delta := Quaternion.IDENTITY.slerp(Quaternion(axis.normalized(), Vector3.UP), amount)
	var pose := sk.get_bone_global_pose(hand)
	pose.basis = Basis(delta) * pose.basis
	sk.set_bone_global_pose(hand, pose)

# hands의 각 행은 좌우 순서다. 아래팔 안쪽 돌림, 손바닥 쪽 굽힘, 엄지 쪽
# 기울기(도), 엄지부터 새끼까지의 굽힘(0~1)을 IK 다음에 적용한다.
# 매 프레임 기준 자세에서 다시 계산한다. 마디 중심을 옮기는 보정은 하지 않는다.
static func pose_hands(puppet: Node3D, row: Array, wrap_thumb: bool = false) -> void:
	var sk: Skeleton3D = puppet.skeleton
	for side in 2:
		var suffix := "_l" if side == 0 else "_r"
		var mirror := 1.0 if side == 0 else -1.0
		var j := side * 8
		var fore: int = puppet.bone["lowerarm" + suffix]
		var hand: int = puppet.bone["hand" + suffix]
		var axis := sk.get_bone_rest(hand).origin.normalized()
		var twist := Quaternion(axis, mirror * deg_to_rad(row[j]))
		sk.set_bone_pose_rotation(fore, sk.get_bone_pose_rotation(fore) * twist)
		var bend := Quaternion(Vector3.BACK, -mirror * deg_to_rad(row[j + 1]))
		var tilt := Quaternion(Vector3.RIGHT, deg_to_rad(row[j + 2]))
		sk.set_bone_pose_rotation(hand, sk.get_bone_pose_rotation(hand) * bend * tilt)
		for digit in 5:
			var name: String = ["thumb", "index", "middle", "ring", "pinky"][digit]
			var curl := clampf(row[j + 3 + digit], 0.0, 1.0)
			var angles := Vector3(0.42, 0.56, 0.46) if digit == 0 else Vector3(1.31, 1.67, 1.05)
			for joint in 3:
				var id: int = puppet.bone["%s_0%d%s" % [name, joint + 1, suffix]]
				var rest := sk.get_bone_rest(id).basis.get_rotation_quaternion()
				var turn := Quaternion(Vector3.RIGHT, angles[joint] * curl)
				if wrap_thumb and digit == 0:
					# 검지까지 쥔 경우 엄지가 접은 손가락 바깥에 닿게 한다.
					# 나기의 손뼈에 맞춘 회전 벡터(라디안)로, 좌우 Z 방향은 반대다.
					var closed := smoothstep(0.63, 0.94, minf(curl, row[j + 4]))
					var arc: Vector3 = [Vector3(-0.112, 0, -0.083 * mirror),
						Vector3(1.042, 0, 0.290 * mirror), Vector3(0.875, 0, -0.247 * mirror)][joint]
					turn = turn.slerp(Quaternion(arc.normalized(), arc.length()), closed)
				sk.set_bone_pose_rotation(id, rest * turn)
