class_name HareBundle extends Node3D
## 산으로 끌고 가는 몸. 무릎 위는 방수포로 싸 묶었고 종아리와 발만 나와 있다. 관절마다 실제 물리로 꺾이고 걸리고 구른다.
## 다리는 앞 장면에서 차에 실린 남자(HareStoryPerson 의 stranger)의 바지와 구두 그대로다.
const WHO := "stranger"
const SHEET := Color(.10,.22,.42)
## 끈으로 조인 높이(선 자세 기준)
const TIES := [.67,1.0,1.28,1.52]
## 방수포 아래 끝. 무릎 바로 위다.
const HEM := .57
var skeleton: Skeleton3D
var rest := {}
var bone := {}
var parts := {}
var rests := {}
var strapped: Node3D
var drives := {}

func build(at: Transform3D) -> void:
	top_level = true
	var scene := HareStoryPerson.open(HareStoryPerson.FOLDER+WHO+".glb")
	add_child(scene)
	skeleton = scene.find_children("*","Skeleton3D",true,false)[0]
	for player: AnimationPlayer in scene.find_children("*","AnimationPlayer",true,false):
		player.queue_free()
	skeleton.reset_bone_poses()
	for i in range(skeleton.get_bone_count()):
		bone[skeleton.get_bone_name(i)] = i
		rest[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
	for shown: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		trousers(shown)
	wrap_up()
	joint_up(at)

func where(label: String) -> Vector3:
	return rest[label].origin

# --- 다리만 남긴다 ---

func trousers(shown: MeshInstance3D) -> void:
	if shown.mesh.get_blend_shape_count()>0:
		shown.visible = false
		return
	var look: Dictionary = HareStoryPerson.LOOKS[WHO]
	var tailor := HareStoryPerson.new()
	var whole := tailor.marked(shown.mesh)
	tailor.free()
	var out := ArrayMesh.new()
	var skins: Array[ShaderMaterial] = []
	for s in range(whole.get_surface_count()):
		var part := whole.surface_get_name(s)
		if part not in ["trousers","shoe","sole"]:
			continue
		var made := whole.surface_get_arrays(s)
		var points: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = made[Mesh.ARRAY_INDEX]
		var low := PackedInt32Array()
		for i in range(0,order.size(),3):
			if points[order[i]].y<HEM+.09:
				low.append_array([order[i],order[i+1],order[i+2]])
		if low.is_empty():
			continue
		made[Mesh.ARRAY_INDEX] = low
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,made,[],{},whole.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://story/shared/Person.gdshader")
		var values: Array = look[part]
		var keys := ["kind","tone","rough","thread","relief","worn"]
		for k in range(keys.size()):
			skin.set_shader_parameter(keys[k],values[k])
		skins.append(skin)
	shown.mesh = out
	shown.extra_cull_margin = 3.
	for i in range(skins.size()):
		shown.set_surface_override_material(i,skins[i])

# --- 방수포. 뼈를 따라 휘는 자루다. ---

## 높이마다 옆과 앞뒤 반지름
func girth(y: float) -> Vector2:
	var knots := [[.57,.205,.135],[.67,.20,.135],[.80,.22,.165],[.92,.205,.155],[1.02,.185,.135],[1.14,.215,.15],[1.3,.25,.165],[1.42,.25,.155],[1.5,.19,.135],[1.58,.115,.115],[1.68,.13,.145],[1.8,.12,.135],[1.88,.075,.08],[1.95,.035,.035],[2.04,.085,.07]]
	for i in range(knots.size()-1):
		if y<=knots[i+1][0]:
			var t := smoothstep(knots[i][0],knots[i+1][0],y)
			return Vector2(lerpf(knots[i][1],knots[i+1][1],t),lerpf(knots[i][2],knots[i+1][2],t))
	return Vector2(knots[-1][1],knots[-1][2])

func wrap_up() -> void:
	var folds := FastNoiseLite.new()
	folds.seed = 12
	folds.frequency = 1.
	folds.fractal_octaves = 3
	const AROUND := 44
	const ROWS := 102
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var order := PackedInt32Array()
	for k in range(ROWS+1):
		var y := lerpf(HEM,2.04,k/float(ROWS))
		var size := girth(y)
		var pinch := 0.
		for tie: float in TIES:
			pinch = maxf(pinch,exp(-pow((y-tie)/.03,2.)))
		for i in range(AROUND+1):
			var a := i/float(AROUND)*TAU
			var way := Vector2(cos(a),sin(a))
			# 끈에서 멀어질수록 깊어지는 세로 주름과 비스듬한 구김
			var crease := folds.get_noise_3d(way.x*2.6,y*1.2,way.y*2.6)*.05+absf(folds.get_noise_3d(way.x*4.+y*2.,y*5.,way.y*4.))*-.055+sin(a*17.+folds.get_noise_1d(y*3.)*4.)*.006
			var r := 1.+(crease+.01)/maxf(size.x,.05)*(1.-pinch*.6)-pinch*.13
			points.append(Vector3(way.x*size.x*r,y,way.y*size.y*r))
			uv.append(Vector2(i/float(AROUND)*1.4,y))
			var row := lean(y,way.x)
			for n in range(4):
				bones.append(row[n][0] if n<row.size() else 0)
				weights.append(row[n][1] if n<row.size() else 0.)
	for k in range(ROWS):
		for i in range(AROUND):
			var n := k*(AROUND+1)+i
			order.append_array([n,n+AROUND+1,n+1,n+1,n+AROUND+1,n+AROUND+2])
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_TEX_UV] = uv
	made[Mesh.ARRAY_BONES] = bones
	made[Mesh.ARRAY_WEIGHTS] = weights
	made[Mesh.ARRAY_INDEX] = order
	cover(made,plastic())
	for tie: float in TIES:
		cord(tie)

# 높이와 좌우에 따라 어느 뼈를 얼마나 따라가는가
func lean(y: float,x: float) -> Array:
	if y<.95:
		var hold := smoothstep(.93,.74,y)
		var left := smoothstep(-.7,.7,x*signf(where("thigh_l").x))
		return [[bone.pelvis,1.-hold],[bone.thigh_l,hold*left],[bone.thigh_r,hold*(1.-left)],[0,0.]]
	var chest := smoothstep(where("spine_01").y-.02,where("spine_01").y+.14,y)
	var head := smoothstep(where("neck_01").y-.02,where("Head").y+.05,y)
	return [[bone.pelvis,1.-chest],[bone.spine_03,chest*(1.-head)],[bone.Head,head],[0,0.]]

func cover(made: Array,skin: Material) -> void:
	var tool := SurfaceTool.new()
	var first := ArrayMesh.new()
	first.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,made)
	tool.create_from(first,0)
	tool.generate_normals()
	tool.generate_tangents()
	var shown := MeshInstance3D.new()
	shown.mesh = tool.commit()
	shown.material_override = skin
	shown.extra_cull_margin = 3.
	skeleton.add_child(shown)
	shown.skeleton = NodePath("..")
	shown.skin = skeleton.create_skin_from_rest_transforms()

func plastic() -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = .018
	noise.fractal_octaves = 4
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var height := noise.get_seamless_image(256,256)
	height.bump_map_to_normal_map(5.)
	height.generate_mipmaps()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = SHEET
	skin.normal_enabled = true
	skin.normal_texture = ImageTexture.create_from_image(height)
	skin.normal_scale = .7
	skin.uv1_scale = Vector3(2.,2.,1.)
	skin.roughness = .38
	skin.metallic_specular = .45
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

func cord(y: float) -> void:
	var points := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var order := PackedInt32Array()
	var size := girth(y)*.9
	for i in range(33):
		var a := i/32.*TAU
		var way := Vector3(cos(a),0,sin(a))
		for k in range(7):
			var b := k/6.*TAU
			points.append(Vector3(way.x*size.x,y+sin(a*2.)*.012,way.z*size.y)+(way*cos(b)+Vector3.UP*sin(b))*.0085)
			for one: Array in lean(y,way.x):
				bones.append(one[0])
				weights.append(one[1])
	for i in range(32):
		for k in range(6):
			var n := i*7+k
			order.append_array([n,n+1,n+7,n+1,n+8,n+7])
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_BONES] = bones
	made[Mesh.ARRAY_WEIGHTS] = weights
	made[Mesh.ARRAY_INDEX] = order
	var uv := PackedVector2Array()
	uv.resize(points.size())
	for i in range(points.size()):
		uv[i] = Vector2(i%7,i/7)*.1
	made[Mesh.ARRAY_TEX_UV] = uv
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(.62,.55,.4)
	hemp.roughness = 1.
	hemp.cull_mode = BaseMaterial3D.CULL_DISABLED
	cover(made,hemp)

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
	# 엉덩관절은 앞으로 굽는 쪽이 넓다. 반쯤 굽힌 자세에서 이어야 그 자세가 움직임의 가운데가 된다.
	fold(at,.75,0.)
	for s: String in ["_l","_r"]:
		var turned := at*about(where("thigh"+s),-.75)
		cone("hip","thigh"+s,turned,where("thigh"+s),1.05,.25)
		hinge("thigh"+s,"shin"+s,turned,where("calf"+s))
	cone("hip","chest",at,where("spine_01"),.42,.25)
	cone("chest","head",at,neck,.8,.5)
	for row: Array in [["pelvis","hip"],["spine_01","hip"],["spine_02","chest"],["spine_03","chest"],["neck_01","chest"],["Head","head"],
			["thigh_l","thigh_l"],["calf_l","shin_l"],["foot_l","shin_l"],["thigh_r","thigh_r"],["calf_r","shin_r"],["foot_r","shin_r"]]:
		drives[row[0]] = row[1]

func about(spot: Vector3,angle: float) -> Transform3D:
	var turn := Basis(Vector3.RIGHT,angle)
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
	for label: String in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head","thigh_l","calf_l","foot_l","thigh_r","calf_r","foot_r"]:
		var thing: RigidBody3D = parts[drives[label]]
		var shown := thing.get_global_transform_interpolated() if thing.is_physics_interpolated_and_enabled() else thing.global_transform
		skeleton.set_bone_global_pose(bone[label],into*shown*(rests[drives[label]] as Transform3D).affine_inverse()*rest[label])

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
