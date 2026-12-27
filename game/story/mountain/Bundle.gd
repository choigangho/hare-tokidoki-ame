class_name HareBundle extends Node3D
## 산으로 끌고 가는 몸. 앞 장면의 남자(HareStoryPerson 의 stranger)가 입던 옷 그대로다. 관절마다 실제 물리로 꺾이고 걸리고 구른다.
## 누구의 몸인가. build() 앞에서 바꾼다.
var whose := "stranger"
var who: HareStoryPerson
var skeleton: Skeleton3D
var rest := {}
var bone := {}
var parts := {}
var rests := {}
var drives := {}

func build(at: Transform3D) -> void:
	top_level = true
	who = HareStoryPerson.make(whose)
	who.scale = Vector3.ONE
	add_child(who)
	who.player.queue_free()
	who.die()
	who.bleed(["head","temple","chest"],.6)
	skeleton = who.skeleton
	skeleton.reset_bone_poses()
	for i in range(skeleton.get_bone_count()):
		bone[skeleton.get_bone_name(i)] = i
		rest[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
	for shown: MeshInstance3D in [who.body,who.visage]:
		shown.extra_cull_margin = 3.
	loosen()
	joint_up(at)

func where(label: String) -> Vector3:
	return rest[label].origin

# 힘이 빠진 손가락은 조금 오므라든다.
func loosen() -> void:
	for s: String in ["_l","_r"]:
		for finger: String in ["index","middle","ring","pinky"]:
			for k in range(1,4):
				var i: int = bone["%s_0%d%s"%[finger,k,s]]
				skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i)*Quaternion(Vector3.RIGHT,.32+.06*k))

# --- 관절 ---

func joint_up(at: Transform3D) -> void:
	var hip := where("pelvis")
	var neck := where("neck_01")
	part("hip",at,(hip+Vector3.UP*.02),Vector3.UP,.32,.135,15.)
	part("chest",at,Vector3(0,(where("spine_01").y+neck.y)*.5+.05,0),Vector3.UP,.5,.165,27.)
	part("head",at,where("Head")+Vector3(0,.09,.01),Vector3.UP,.26,.115,6.)
	for s: String in ["_l","_r"]:
		var top := where("thigh"+s)
		var knee := where("calf"+s)
		var ankle := where("foot"+s)
		part("thigh"+s,at,(top+knee)*.5,(top-knee).normalized(),top.distance_to(knee)+.06,.075,8.)
		part("shin"+s,at,(knee+ankle)*.5+Vector3.DOWN*.02,(knee-ankle).normalized(),knee.distance_to(ankle)+.12,.056,5.)
		var foot := CollisionShape3D.new()
		var sole := BoxShape3D.new()
		sole.size = Vector3(.085,.07,.25)
		foot.shape = sole
		foot.transform = (rests["shin"+s] as Transform3D).affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(ankle.x,.045,ankle.z+.05))
		parts["shin"+s].add_child(foot)
		# 팔은 옆으로 뻗은 모양이 가운데다. 누워 끌리면 머리 위로 넘어가고, 몸통을 뚫고 들어오지는 못한다.
		var shoulder := where("upperarm"+s)
		var elbow := where("lowerarm"+s)
		var wrist := where("hand"+s)
		var out := (elbow-shoulder).normalized()
		part("arm"+s,at,(shoulder+elbow)*.5,out,shoulder.distance_to(elbow)+.04,.05,2.6)
		part("fore"+s,at,(elbow+wrist)*.5+out*.05,(wrist-elbow).normalized(),elbow.distance_to(wrist)+.16,.038,2.2)
	# 엉덩관절은 앞으로 굽는 쪽이 넓다. 반쯤 굽힌 자세에서 이어야 그 자세가 움직임의 가운데가 된다.
	fold(at,.75,0.)
	arms(at,0.,0.,0.)
	for s: String in ["_l","_r"]:
		var turned := at*about(where("thigh"+s),-.75)
		cone("hip","thigh"+s,turned,where("thigh"+s),1.05,.25)
		hinge("thigh"+s,"shin"+s,turned,where("calf"+s))
	for s: String in ["_l","_r"]:
		var side := signf(where("upperarm"+s).x)
		var out := (where("lowerarm"+s)-where("upperarm"+s)).normalized()
		var made := ConeTwistJoint3D.new()
		made.swing_span = 1.38
		made.twist_span = .3
		pin(made,"chest","arm"+s,at*Transform3D(swung(out),where("upperarm"+s)))
		var bend := HingeJoint3D.new()
		bend.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
		bend.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-.05)
		bend.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,2.)
		pin(bend,"arm"+s,"fore"+s,at*Transform3D(Basis(Vector3.BACK,Vector3.RIGHT*side,Vector3.UP*side),where("lowerarm"+s)))
		# 가벼운 팔이 몸통에 끌려 파닥이지 않게 한다.
		for label: String in ["arm"+s,"fore"+s]:
			parts[label].angular_damp = 9.
			parts[label].linear_damp = 1.2
	arms(at,1.2,.35)
	cone("hip","chest",at,where("spine_01"),.42,.25)
	cone("chest","head",at,neck,.8,.5)
	for row: Array in [["pelvis","hip"],["spine_01","hip"],["spine_02","chest"],["spine_03","chest"],["neck_01","chest"],["Head","head"],
			["upperarm_l","arm_l"],["lowerarm_l","fore_l"],["hand_l","fore_l"],["upperarm_r","arm_r"],["lowerarm_r","fore_r"],["hand_r","fore_r"],
			["thigh_l","thigh_l"],["calf_l","shin_l"],["foot_l","shin_l"],["thigh_r","thigh_r"],["calf_r","shin_r"],["foot_r","shin_r"]]:
		drives[row[0]] = row[1]

func about(spot: Vector3,angle: float) -> Transform3D:
	return around(spot,Basis(Vector3.RIGHT,angle))

## 팔을 옆으로 뻗은 자세에서 몸 쪽으로 내리고 팔꿈치를 굽힌 정도(라디안)
func arms(at: Transform3D,down: float,bend: float,ahead := .25) -> void:
	for s: String in ["_l","_r"]:
		var side := signf(where("upperarm"+s).x)
		var lower := at*around(where("upperarm"+s),Basis(Vector3.RIGHT,-ahead)*Basis(Vector3.BACK,-side*down))
		parts["arm"+s].transform = lower*(rests["arm"+s] as Transform3D)
		parts["fore"+s].transform = lower*around(where("lowerarm"+s),Basis(Vector3.UP,-side*bend))*(rests["fore"+s] as Transform3D)

func around(spot: Vector3,turn: Basis) -> Transform3D:
	return Transform3D(turn,spot-turn*spot)

## 누운 자리와 엉덩이, 무릎을 굽힌 정도(라디안). 싣거나 내려놓을 때 한 번 쓴다.
func fold(at: Transform3D,hips: float,knees: float) -> void:
	for label: String in ["hip","chest","head"]:
		parts[label].transform = at*(rests[label] as Transform3D)
	for s: String in ["_l","_r"]:
		var thigh := at*about(where("thigh"+s),-hips)
		parts["thigh"+s].transform = thigh*(rests["thigh"+s] as Transform3D)
		parts["shin"+s].transform = thigh*about(where("calf"+s),knees)*(rests["shin"+s] as Transform3D)

## 움직이지 않게 재워 두거나 깨운다.
func still(on: bool) -> void:
	for label: String in parts:
		parts[label].freeze = on

## 그 물체와 서로 지나치게 하거나 다시 부딪치게 한다.
func pass_by(solid: PhysicsBody3D,on: bool) -> void:
	for label: String in parts:
		if on:
			parts[label].add_collision_exception_with(solid)
		else:
			parts[label].remove_collision_exception_with(solid)

func part(label: String,at: Transform3D,middle: Vector3,up: Vector3,long: float,r: float,weight: float) -> void:
	var thing := RigidBody3D.new()
	thing.mass = weight
	thing.collision_layer = 2
	thing.collision_mask = 1|32
	thing.set_meta("surface","leaves")
	thing.linear_damp = .15
	thing.angular_damp = 2.2
	thing.continuous_cd = true
	var rub := PhysicsMaterial.new()
	rub.friction = .62
	rub.bounce = 0.
	thing.physics_material_override = rub
	var shape := CapsuleShape3D.new()
	shape.radius = r
	shape.height = maxf(long,r*2.)
	var holder := CollisionShape3D.new()
	holder.shape = shape
	thing.add_child(holder)
	var x := up.cross(Vector3.BACK).normalized()
	var home := Transform3D(Basis(x,up,x.cross(up)),middle)
	rests[label] = home
	thing.transform = at*home
	add_child(thing)
	parts[label] = thing

func cone(a: String,b: String,at: Transform3D,spot: Vector3,swing: float,twist: float) -> void:
	var made := ConeTwistJoint3D.new()
	made.swing_span = swing
	made.twist_span = twist
	pin(made,a,b,at*Transform3D(Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK),spot))

func swung(x: Vector3) -> Basis:
	var z := x.cross(Vector3.UP).normalized()
	return Basis(x,z.cross(x),z)

func hinge(a: String,b: String,at: Transform3D,spot: Vector3) -> void:
	var made := HingeJoint3D.new()
	made.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
	# 무릎은 뒤로만 굽는다.
	made.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-.05)
	made.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,2.2)
	pin(made,a,b,at*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),spot))

func pin(made: Joint3D,a: String,b: String,at: Transform3D) -> void:
	made.transform = at
	add_child(made)
	made.node_a = made.get_path_to(parts[a])
	made.node_b = made.get_path_to(parts[b])

# 좁은 데서 관절끼리 다투어 튀어 나가지 않게 사람 몸이 낼 만한 빠르기로 묶는다.
func _physics_process(_dt: float) -> void:
	for label: String in parts:
		var thing: RigidBody3D = parts[label]
		thing.linear_velocity = thing.linear_velocity.limit_length(5.)
		thing.angular_velocity = thing.angular_velocity.limit_length(9.)

func _process(_dt: float) -> void:
	if parts.is_empty():
		return
	var into := skeleton.global_transform.affine_inverse()
	for label: String in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","lowerarm_l","hand_l","upperarm_r","lowerarm_r","hand_r","thigh_l","calf_l","foot_l","thigh_r","calf_r","foot_r"]:
		var thing: RigidBody3D = parts[drives[label]]
		var shown := thing.get_global_transform_interpolated() if thing.is_physics_interpolated_and_enabled() else thing.global_transform
		var pose: Transform3D = into*shown*(rests[drives[label]] as Transform3D).affine_inverse()*rest[label]
		if label=="Head":
			pose.basis = pose.basis.scaled_local(Vector3.ONE*float(HareStoryPerson.LOOKS[whose].head))
		skeleton.set_bone_global_pose(bone[label],pose)

# --- 끌기(HareBodyHaul)가 부르는 것 ---

## 두 발목
func grips() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: String in ["_l","_r"]:
		out.append(parts["shin"+s].global_transform*((rests["shin"+s] as Transform3D).affine_inverse()*(where("foot"+s)+Vector3.UP*.05)))
	return out

## 쥔 두 손이 가려는 자리로 당긴다. most 는 낼 수 있는 힘(N).
func pull(goals: Array[Vector3],most: float) -> void:
	var now := grips()
	for k in range(2):
		var thing: RigidBody3D = parts["shin_l" if k==0 else "shin_r"]
		thing.sleeping = false
		var by := now[k]-thing.global_position
		var speed := thing.linear_velocity+thing.angular_velocity.cross(by)
		thing.apply_force(((goals[k]-now[k])*1900.-speed*62.).limit_length(most*.5),by)

func speed() -> float:
	return parts.chest.linear_velocity.length()

func middle() -> Vector3:
	return parts.hip.global_position

func spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for label: String in parts:
		out.append(parts[label].global_position)
	return out

func wake() -> void:
	for label: String in parts:
		parts[label].sleeping = false
