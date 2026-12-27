class_name HareBodyFigure extends Node3D
## 눈에 보이는 몸. 걷고 뛰는 동작은 있던 동작 모음(UAL, CC0)을 쓰고, 기기·미끄러짐·매달림은 손발을 실제 닿은 자리에 맞춘다.
const MODEL := "res://assets/characters/body/UAL1_Standard.glb"
const SPINE := ["spine_01","spine_02","spine_03"]
const FINGERS := ["index","middle","ring","pinky"]
var body: HareBody
var skeleton: Skeleton3D
var player: AnimationPlayer
var skins: Array[MeshInstance3D] = []
var head_skins: Array[MeshInstance3D] = []
var bone := {}
var rest := {}
var old_pose: Array[Quaternion] = []
var old_hips := Vector3.ZERO
var last_pose: Array[Quaternion] = []
var last_hips := Vector3.ZERO
var fade := 0.
var cloth: Array[ShaderMaterial] = []
var veil := .2
var core := 0.
var shown_kind := ""
var idle := 0.
var outside := false
var feet := HareBodyFeet.new()
## 미끄러지며 벽을 짚은 두 손의 자리. 끌리다 뒤처지면 앞을 새로 짚는다.
var palms: Array[Vector3] = [Vector3.INF,Vector3.INF]
var palm_from: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var palm_swing: Array[float] = [1.,1.]
var palm_normal: Array[Vector3] = [Vector3.UP,Vector3.UP]
var spray: CPUParticles3D
var beat := 0.
var hill := 0.

func _ready() -> void:
	top_level = true
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(ProjectSettings.globalize_path(MODEL),state)!=OK:
		push_error("[body] 몸 모형을 읽지 못함")
		set_process(false)
		return
	var scene := document.generate_scene(state)
	add_child(scene)
	skeleton = scene.find_children("*","Skeleton3D",true,false)[0]
	player = scene.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for i in range(skeleton.get_bone_count()):
		var label := skeleton.get_bone_name(i)
		bone[label] = i
		rest[label] = skeleton.get_bone_global_rest(i)
	for shown: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if body.outfit:
			wear(shown)
			body.dressed = true
			body.outfit.free()
		else:
			dress(shown)
	process_priority = 10
	feet.figure = self
	make_spray()
	show_outside(false)

# 셔츠·바지·신발 빛깔을 처음 자세의 자리로 나누고, 머리와 가슴 위쪽은 따로 떼어 1인칭에서 그림자로만 남긴다.
func dress(shown: MeshInstance3D) -> void:
	var trunk := ArrayMesh.new()
	var top := ArrayMesh.new()
	for s in range(shown.mesh.get_surface_count()):
		var parts := shown.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var tint := PackedColorArray()
		for p in points:
			var color := body.shirt
			if absf(p.x)>.7:
				color = Color(.79,.6,.48)
			elif p.y>1.7:
				color = Color(.12,.1,.09)
			elif p.y>1.5 and absf(p.x)<.085:
				color = Color(.79,.6,.48)
			elif p.y<.09:
				color = Color(.16,.15,.15)
			elif p.y<.98:
				color = body.trousers
			tint.append(color)
		parts[Mesh.ARRAY_COLOR] = tint
		var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
		var low := PackedInt32Array()
		var high := PackedInt32Array()
		for i in range(0,order.size(),3):
			var a := rim(points[order[i]])
			var b := rim(points[order[i+1]])
			var c := rim(points[order[i+2]])
			# 선에 걸친 면은 양쪽에 모두 넣고, 보이는 몸 쪽은 선까지 당겨 끝을 가지런히 한다.
			for pair: Array in [[low,maxf(a,maxf(b,c))>0.],[high,minf(a,minf(b,c))<=0.]]:
				if pair[1]:
					pair[0].append_array([order[i],order[i+1],order[i+2]])
		var flags: int = shown.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if not high.is_empty():
			parts[Mesh.ARRAY_INDEX] = high
			top.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts,[],{},flags)
		if not low.is_empty():
			trunk.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,sew(parts,low),[],{},flags)
	var suit := ShaderMaterial.new()
	suit.shader = preload("Suit.gdshader")
	suit.set_shader_parameter("veil",veil)
	cloth.append(suit)
	var head := shown.duplicate() as MeshInstance3D
	shown.get_parent().add_child(head)
	shown.mesh = trunk
	head.mesh = top
	head.skeleton = shown.skeleton
	head.skin = shown.skin
	for one: MeshInstance3D in [shown,head]:
		one.material_override = suit
		one.extra_cull_margin = 2.
	skins.append(shown)
	head_skins.append(head)

## 뼈가 같은 다른 몸을 입힌다. 옷가지마다 재질이 달라 면을 그대로 나누고, 겉옷만 끝을 메운다.
func wear(shown: MeshInstance3D) -> void:
	var from: MeshInstance3D = body.outfit.body
	var trunk := ArrayMesh.new()
	var top := ArrayMesh.new()
	for s in range(from.mesh.get_surface_count()):
		var label: String = (from.mesh as ArrayMesh).surface_get_name(s)
		var parts := from.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
		var low := PackedInt32Array()
		var high := PackedInt32Array()
		for i in range(0,order.size(),3):
			var a := rim(points[order[i]])
			var b := rim(points[order[i+1]])
			var c := rim(points[order[i+2]])
			# 셔츠는 소매 끝만 남긴다. 겉옷을 잘라 낸 자리로 비치지 않는다.
			var spot := points[order[i]]
			if label in ["shirt","skin","tie"] and absf(spot.x)<.5:
				a = -1.
			# 바지 허리춤은 겉옷 안쪽에 있어, 겉옷을 잘라 메운 자리로 테두리만 비친다.
			if label=="trousers" and spot.y>1.04:
				a = -1.
			var some := maxf(a,maxf(b,c))>0. if label=="jacket" else minf(a,minf(b,c))>0.
			for pair: Array in [[low,some and label!="hair"],[high,minf(a,minf(b,c))<=0. or label=="hair"]]:
				if pair[1]:
					pair[0].append_array([order[i],order[i+1],order[i+2]])
		var flags: int = from.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var mat: ShaderMaterial = from.get_surface_override_material(s)
		mat.set_shader_parameter("veil",veil)
		cloth.append(mat)
		for half: Array in [[trunk,low],[top,high]]:
			if half[1].is_empty():
				continue
			parts[Mesh.ARRAY_INDEX] = half[1]
			var mesh: ArrayMesh = half[0]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,sew(parts,low) if mesh==trunk and label=="jacket" else parts,[],{},flags)
			mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	var head := shown.duplicate() as MeshInstance3D
	shown.get_parent().add_child(head)
	shown.mesh = trunk
	head.mesh = top
	for one: MeshInstance3D in [shown,head]:
		one.skin = from.skin
		one.skeleton = one.get_path_to(skeleton)
		one.extra_cull_margin = 2.
	skins.append(shown)
	head_skins.append(head)

## 가슴 위쪽을 뗄 선에서 떨어진 거리. 양수면 남는 쪽이다.
func rim(p: Vector3) -> float:
	return maxf(absf(p.x)-.19,1.16-p.y)

# 떼어 낸 자리(허리와 두 어깨)를 도톰하게 메운다. 내려다볼 때 옷 속이 비어 보이지 않는다.
func sew(parts: Array,low: PackedInt32Array) -> Array:
	var made := parts.duplicate(true)
	var points: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = made[Mesh.ARRAY_NORMAL]
	var count := points.size()
	var pulled := {}
	for i in low:
		var p := points[i]
		if rim(p)>0. or pulled.has(i):
			continue
		pulled[i] = 0 if p.y-1.16<.19-absf(p.x) else (1 if p.x<0. else 2)
		points[i] = Vector3(p.x,1.16,p.z) if pulled[i]==0 else Vector3(signf(p.x)*.19,p.y,p.z)
	# 재질은 처음 자세의 자리(UV)로 가슴을 넓게 지운다. 어깨 덮개까지 지워져 소매가 뚫려 보이지 않게 팔 쪽으로 친다.
	if made[Mesh.ARRAY_TEX_UV]:
		var spots: PackedVector2Array = made[Mesh.ARRAY_TEX_UV]
		for i in low:
			if absf(points[i].x)>=.1899 and absf(points[i].x)<.215 and points[i].y>1.16:
				spots[i] = Vector2(signf(points[i].x)*.215,maxf(spots[i].y,1.25))
		made[Mesh.ARRAY_TEX_UV] = spots
	var edges := {}
	for i in range(0,low.size(),3):
		for k in range(3):
			edges[[points[low[i+k]].snappedf(.0001),points[low[i+(k+1)%3]].snappedf(.0001)]] = true
	var rims := [[],[],[]]
	for i in range(0,low.size(),3):
		for k in range(3):
			var a := low[i+k]
			var b := low[i+(k+1)%3]
			if pulled.has(a) and pulled.has(b) and not edges.has([points[b].snappedf(.0001),points[a].snappedf(.0001)]):
				rims[pulled[a]].append([a,b])
	# 덮개는 점을 새로 만든다. 가장자리는 옷의 결을 반쯤 이어받아 둥글게 보인다.
	var from := PackedInt32Array()
	var order := low.duplicate()
	for part in range(3):
		if rims[part].is_empty():
			continue
		var out: Vector3 = [Vector3.UP,Vector3.RIGHT,Vector3.LEFT][part]
		var middle := Vector3.ZERO
		for edge: Array in rims[part]:
			middle += (points[edge[0]]+points[edge[1]])*.5/rims[part].size()
		var nearest: int = rims[part][0][0]
		for edge: Array in rims[part]:
			if points[edge[0]].distance_to(middle)<points[nearest].distance_to(middle):
				nearest = edge[0]
		var hub := count+from.size()
		from.append(nearest)
		points.append(middle+out*.015)
		normals.append(out)
		for edge: Array in rims[part]:
			order.append_array([count+from.size()+1,count+from.size(),hub])
			for i: int in edge:
				from.append(i)
				points.append(points[i])
				normals.append((normals[i]+out).normalized())
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	for kind in range(Mesh.ARRAY_TANGENT,Mesh.ARRAY_INDEX):
		if made[kind]==null or made[kind].is_empty():
			continue
		var wide: int = made[kind].size()/count
		for i in from:
			made[kind].append_array(made[kind].slice(i*wide,(i+1)*wide))
	made[Mesh.ARRAY_INDEX] = order
	return made

func show_outside(on: bool) -> void:
	outside = on
	for head in head_skins:
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

# --- 뼈 맞추기. 받는 값은 모두 세계 좌표다. ---

func frame(along: Vector3,toward: Vector3) -> Basis:
	var y := along.normalized()
	var x := y.cross(toward).normalized()
	if x.length()<.5:
		x = y.cross(Vector3(.3,.5,.8)).normalized()
	return Basis(x,y,x.cross(y))

func space() -> Transform3D:
	return skeleton.global_transform

func put(label: String,at: Vector3,turned: Basis) -> void:
	skeleton.set_bone_global_pose(bone[label],Transform3D(turned,at))

func where(label: String) -> Vector3:
	return skeleton.get_bone_global_pose(bone[label]).origin

## 몸통. up 은 골반에서 가슴 쪽, front 는 배가 보는 쪽.
func torso(pelvis: Vector3,up: Vector3,front: Vector3,chest_up: Vector3,chest_front: Vector3) -> void:
	var into := space().affine_inverse()
	var a := frame(into.basis*up,into.basis*front)
	var b := frame(into.basis*chest_up,into.basis*chest_front)
	var home := frame(Vector3.UP,Vector3.BACK).inverse()
	put("pelvis",into*pelvis,a*home*rest.pelvis.basis)
	for i in range(3):
		var mixed := Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(),(i+1)/3.))
		put(SPINE[i],where(SPINE[i]),mixed*home*rest[SPINE[i]].basis)

func aim(label: String,along: Vector3,toward: Vector3,rest_toward: Vector3,child: String) -> void:
	var was: Vector3 = (rest[child].origin-rest[label].origin).normalized()
	put(label,where(label),frame(along,toward)*frame(was,rest_toward).inverse()*rest[label].basis)

## 두 마디 팔다리. 닿지 않으면 끝까지 편다.
func limb(first: String,second: String,last: String,goal: Vector3,pole: Vector3,rest_pole: Vector3) -> void:
	var root := where(first)
	var a: float = rest[first].origin.distance_to(rest[second].origin)
	var b: float = rest[second].origin.distance_to(rest[last].origin)
	var line := goal-root
	var far := clampf(line.length(),absf(a-b)+.02,(a+b)*.995)
	line = line.normalized()
	var bend := (pole-line*pole.dot(line)).normalized()
	var along := (a*a-b*b+far*far)/(2.*far)
	var joint := root+line*along+bend*sqrt(maxf(0.,a*a-along*along))
	aim(first,joint-root,bend,rest_pole,second)
	aim(second,root+line*far-joint,bend,rest_pole,last)

## 손바닥이 spot 에 닿게 팔을 뻗는다.
func arm(left: bool,spot: Vector3,fingers: Vector3,palm: Vector3,elbow: Vector3,curl: float) -> void:
	var s := "_l" if left else "_r"
	var into := space().affine_inverse()
	var f := (into.basis*fingers).normalized()
	var p := (into.basis*palm).normalized()
	var wrist := into*spot-f*.085-p*.03
	limb("upperarm"+s,"lowerarm"+s,"hand"+s,wrist,into.basis*elbow,Vector3.FORWARD)
	var out := Vector3.RIGHT if left else Vector3.LEFT
	put("hand"+s,where("hand"+s),frame(f,p)*frame(out,Vector3.DOWN).inverse()*rest["hand"+s].basis)
	curl_fingers(s,curl)

func curl_fingers(s: String,curl: float) -> void:
	var out := Vector3.RIGHT if s=="_l" else Vector3.LEFT
	for name_of: String in FINGERS:
		for joint in range(1,4):
			var label := "%s_0%d%s"%[name_of,joint,s]
			var i: int = bone[label]
			var axis: Vector3 = rest[label].basis.inverse()*out.cross(Vector3.DOWN)
			var angle: float = curl*[1.1,1.35,.9][joint-1]
			skeleton.set_bone_pose_rotation(i,skeleton.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(axis.normalized(),angle))
	for joint in range(2,4):
		var label := "thumb_0%d%s"%[joint,s]
		var i: int = bone[label]
		var axis: Vector3 = rest[label].basis.inverse()*Vector3.UP*(1. if s=="_l" else -1.)
		skeleton.set_bone_pose_rotation(i,skeleton.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(axis.normalized(),-curl*.55))

func leg(left: bool,ankle: Vector3,toes: Vector3,sole: Vector3,knee: Vector3) -> void:
	var s := "_l" if left else "_r"
	var into := space().affine_inverse()
	limb("thigh"+s,"calf"+s,"foot"+s,into*ankle,into.basis*knee,Vector3.BACK)
	put("foot"+s,where("foot"+s),frame(into.basis*toes,into.basis*sole)*frame(Vector3.BACK,Vector3.DOWN).inverse()*rest["foot"+s].basis)

func base(clip: String,t: float) -> void:
	var length := player.get_animation(clip).length
	# 동작에 없는 뼈는 지난번에 돌려놓은 채로 남는다. 먼저 처음 자세로 되돌린다.
	skeleton.reset_bone_poses()
	player.play(clip)
	player.seek(fposmod(t,1.)*length,true)

# --- 자세 고르기 ---

func _process(dt: float) -> void:
	idle += dt
	beat = dt
	var kind := pick()
	if kind!=shown_kind:
		old_pose = last_pose.duplicate()
		old_hips = last_hips
		fade = 1. if not old_pose.is_empty() else 0.
		shown_kind = kind
		# 서 있다가 털썩 앉는 순간에는 셔츠가 눈을 스치고 지나간다. 잠깐 넓게 지운다.
		if kind=="slide":
			veil = .5
	settle(kind)
	if kind in ["walk","jog","sprint","crouch","crouch_idle","idle","dig","haul"]:
		feet.place(kind,dt)
		body.shovel.stamp(self)
		body.shovel.carry(self)
	else:
		feet.forget()
	hold_out()
	if kind!="slide":
		palms = [Vector3.INF,Vector3.INF]
	splash_out(kind)
	# 밧줄을 쥐면 소매가 눈앞에 온다. 그때만 가까이까지 그려 팔이 비쳐 보이지 않게 한다.
	var close := .07 if kind in ["rope","settle","slant","slant_off","brim","dig"] else .2
	# 어깨 너머로 돌아볼 때는 어깨가 눈에 닿으므로 다시 넓게 지운다.
	if absf(wrapf(body.look.x-body.facing,-PI,PI))>.8:
		close = .36
	if body.dressed:
		close = minf(close,.11)
	else:
		close = maxf(close,aside)
	if veil!=close:
		veil = close if close>veil else maxf(close,veil-dt*(2. if veil>.2 else .5))
		for one in cloth:
			one.set_shader_parameter("veil",veil)
	var middle := maxf(.8 if kind in ["climb","brim","air"] else .52,aside)
	if core!=middle:
		core = move_toward(core,middle,dt*4.)
		for one in cloth:
			one.set_shader_parameter("core",core)
	fade = maxf(0.,fade-dt/(.3 if kind in ["walk","idle"] else .2))
	if fade>0. and old_pose.size()==skeleton.get_bone_count():
		var w := smoothstep(0.,1.,fade)
		for i in range(old_pose.size()):
			skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i).slerp(old_pose[i],w))
		skeleton.set_bone_pose_position(bone.pelvis,skeleton.get_bone_pose_position(bone.pelvis).lerp(old_hips,w))
	last_pose.clear()
	for i in range(skeleton.get_bone_count()):
		last_pose.append(skeleton.get_bone_pose_rotation(i))
	last_hips = skeleton.get_bone_pose_position(bone.pelvis)

## 장면에서 물건을 만질 때 왼손과 오른손이 닿을 자리. 비우면 쓰지 않는다.
var grasp: Array[Vector3] = []
## 몸을 숙여 손일을 할 때 눈앞을 가리는 제 옷을 이만큼 가까운 데까지 지운다(m). 장면이 정한다.
var aside := 0.
## 발로 차는 동안 오른발이 가 있을 자리. INF 면 쓰지 않는다.
var boot := Vector3.INF

func hold_out() -> void:
	if boot.is_finite() and body.act==HareBody.Act.WALK:
		var front := Vector3(-sin(body.look.x),0,-cos(body.look.x))
		leg(false,boot,Vector3.UP,front,front+Vector3.UP*.4)
	if grasp.size()<2 or body.act!=HareBody.Act.WALK:
		return
	var ahead := Vector3(-sin(body.look.x),0,-cos(body.look.x))
	var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
	for left in [true,false]:
		var s := -1. if left else 1.
		arm(left,grasp[0 if left else 1],(ahead+Vector3.DOWN*.2-side*s*.2).normalized(),(-side*s*.7+Vector3.DOWN*.5).normalized(),side*s+Vector3.DOWN*.6-ahead*.3,.45)

func pick() -> String:
	var speed := Vector2(body.velocity.x,body.velocity.z).length()
	match body.act:
		HareBody.Act.WALK:
			if body.pose==HareBody.Pose.LIE:
				return "lie"
			if body.pose==HareBody.Pose.CROUCH:
				return "crouch" if speed>.12 else "crouch_idle"
			if body.brace>0.:
				return "idle"
			if speed>3.9:
				return "sprint"
			if speed>2.45:
				return "jog"
			return "walk" if speed>.12 else "idle"
		HareBody.Act.AIR: return "air"
		HareBody.Act.SLIDE: return "slide"
		HareBody.Act.FALL: return "fall_"+body.fell
		HareBody.Act.RISE: return "rise"
		HareBody.Act.HOLD: return "rope" if body.hold.rope else ("slant" if body.hold.slant() else "ladder")
		HareBody.Act.CLIMB: return "air" if body.hop else ("slant_off" if body.climb_off else ("brim" if body.brim else "climb"))
		HareBody.Act.SETTLE: return "settle"
		HareBody.Act.DIG: return "dig"
		HareBody.Act.HAUL: return "haul"
	return "squeeze"

func settle(kind: String) -> void:
	var at := body.seen
	var shift := at-body.global_position
	var yaw := body.look.x
	var ahead := Vector3(-sin(yaw),0,-cos(yaw))
	var side := Vector3(cos(yaw),0,-sin(yaw))
	if kind in ["lie","slide","rise","slant","slant_off","brim","ladder","rope","climb","settle","dig","haul"] or kind.begins_with("fall"):
		ahead = Vector3(-sin(body.facing),0,-cos(body.facing))
		side = Vector3(cos(body.facing),0,-sin(body.facing))
	elif kind=="squeeze":
		side = body.squeeze_way
		ahead = Vector3.UP.cross(side)
	var step := (body.stride+(0. if body.foot_side>0. else 1.))*.5
	var eye := body.camera.global_position
	# 눈 바로 아래에서 몸통이 시야를 가리지 않게 조금 물러선다.
	var root := Vector3(eye.x,at.y+minf(0.,body.lag.y+.0),eye.z)-ahead*.13
	if kind in ["lie","slide","slant","slant_off","brim","ladder","rope","climb","squeeze","settle","dig"] or kind.begins_with("fall"):
		root = at
	if kind=="squeeze":
		root -= side*.17+Vector3.UP*.05
	global_transform = Transform3D(Basis(-side,Vector3.UP,-ahead).orthonormalized().rotated(Vector3.UP,0.),root)
	global_basis = Basis(Vector3.UP.cross(ahead),Vector3.UP,ahead)
	match kind:
		"idle":
			base("Idle_Loop",idle/2.5)
			wall_hand(ahead,side,shift)
		"walk":
			base("Walk_Loop",step)
			lean_in(ahead,side)
			wall_hand(ahead,side,shift)
		"jog":
			base("Jog_Fwd_Loop",step)
			lean_in(ahead,side)
		"sprint":
			base("Sprint_Loop",step)
			lean_in(ahead,side)
		"crouch": base("Crouch_Fwd_Loop",step)
		"crouch_idle","rise": base("Crouch_Idle_Loop",idle/2.93)
		"air": base("Jump_Loop",idle/2.5)
		"lie": crawl(at,shift,ahead,side,step)
		"slide":
			if body.belly:
				cling(at,ahead,side)
			else:
				seat(at,ahead,side)
		"fall_front": sprawl(at,ahead,side,true)
		"fall_back": sprawl(at,ahead,side,false)
		"fall_seat": seat(at,ahead,side)
		"fall_drop","fall_slide","fall_":
			base("Crouch_Idle_Loop",0.)
			for left in [true,false]:
				var s := -1. if left else 1.
				arm(left,at+ahead*.42+side*s*.26+Vector3.UP*.02,ahead,Vector3.DOWN,side*s+Vector3.UP*.3,.05)
		"ladder": on_ladder(at,ahead,side)
		"slant": on_slant(at,ahead,side)
		"slant_off": off_slant(at,ahead,side)
		"brim": over_brim(at,ahead,side)
		"rope": on_rope(at,ahead,side,step)
		"settle": step_off(at,ahead,side)
		"dig": body.shovel.pose_figure(self,at,ahead,side)
		"haul": body.haul.pose_figure(self,ahead,side)
		"climb": over(at,ahead,side,shift)
		"squeeze":
			base("Walk_Loop",.12+sin(step*TAU)*.05)
			for left in [true,false]:
				var s := -1. if left else 1.
				arm(left,at+ahead*.2+side*s*.42+Vector3.UP*(1.2+.06*sin(step*TAU+s)),side*s*.3+Vector3.UP,ahead,side*s+Vector3.DOWN,.08)

# 오르막에서는 윗몸을 앞으로 숙이고 내리막에서는 조금 젖힌다.
func lean_in(ahead: Vector3,side: Vector3) -> void:
	var grade := clampf(-body.ground_normal.dot(ahead)/maxf(body.ground_normal.y,.3),-.7,.9)
	hill = lerpf(hill,grade*(.42 if grade>0. else .2),1.-exp(-5.*beat))
	var into := space().affine_inverse().basis
	var turned := Basis((into*side).normalized(),-hill)
	var i: int = bone.spine_01
	var pose := skeleton.get_bone_global_pose(i)
	skeleton.set_bone_global_pose(i,Transform3D(turned*pose.basis,pose.origin))

func wall_hand(ahead: Vector3,side: Vector3,shift: Vector3) -> void:
	if body.hand_wall==Vector3.INF:
		return
	var left := (body.hand_wall-body.global_position).dot(side)<0.
	var n := body.hand_wall_normal
	if body.brace>0.:
		var across := n.cross(Vector3.UP)
		if across.dot(side)<0.:
			across = -across
		for one in [true,false]:
			var s := -1. if one else 1.
			arm(one,body.hand_wall+shift+n*.015+across*s*.21,Vector3.UP+across*-s*.15,-n,across*s+Vector3.DOWN*.8,.06)
		return
	arm(left,body.hand_wall+shift+n*.015,Vector3.UP*.8+ahead*.5,-n,side*(-1. if left else 1.)+Vector3.DOWN*1.4-ahead,.06)

func crawl(at: Vector3,shift: Vector3,ahead: Vector3,side: Vector3,step: float) -> void:
	base("Idle_Loop",0.)
	var chest := at+Vector3.UP*.2
	var hips := body.hips+shift
	var feet := body.feet+shift
	var spine := (chest-hips).normalized()
	var look_way := Vector3(-sin(body.look.x),0,-cos(body.look.x))
	torso(chest-spine*.62-Vector3.UP*.07,spine,Vector3.DOWN,(spine+Vector3.UP*.32).normalized(),Vector3.DOWN)
	var tail := (hips-feet)
	var way := Vector3(tail.x,0,tail.z).normalized() if Vector2(tail.x,tail.z).length()>.1 else ahead
	# 비탈진 통에서는 바닥을 따라 팔을 뻗는다. 낮은 천장 위에서 재지 않게 막힌 데까지만 올라가 바닥을 찾는다.
	var reach_way := (ahead-body.ground_normal*ahead.dot(body.ground_normal)).normalized() if body.ground_normal.y>.5 else ahead
	for left in [true,false]:
		var s := -1. if left else 1.
		var wave := sin(step*TAU+(0. if left else PI))
		var hand := chest+reach_way*(.5+wave*.15)+side*s*.16
		var block := body.ray(chest,hand)
		if not block.is_empty():
			hand = chest+(block.position-chest)*.9
		var roof := body.ray(hand,hand+Vector3.UP*.3)
		var top: Vector3 = hand+Vector3.UP*.3 if roof.is_empty() else roof.position+Vector3.DOWN*.02
		var under := body.ray(top,hand+Vector3.DOWN*.5)
		var n: Vector3 = under.normal if not under.is_empty() else Vector3.UP
		hand.y = (under.position.y if not under.is_empty() else at.y)+.025+maxf(0.,cos(step*TAU+(0. if left else PI)))*.05
		arm(left,hand,ahead+side*-s*.25,-n,side*s+Vector3.DOWN*.4-ahead*.3,.12)
		var ankle := feet-way*.02+side*s*.12+way*maxf(0.,-wave)*.24
		ankle.y = floor_under(ankle,feet.y-.1)+.07
		leg(left,ankle,-way+Vector3.DOWN*.3,-way*.2+Vector3.UP,side*s+Vector3.DOWN*.5)
	turn_head(look_way)

func turn_head(_way: Vector3) -> void:
	pass

func floor_under(p: Vector3,other: float) -> float:
	var hit := body.ray(p+Vector3.UP*.3,p+Vector3.DOWN*.5)
	return hit.position.y if not hit.is_empty() else other

func seat(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Idle_Loop",0.)
	var n := body.contact
	var down := (ahead-n*ahead.dot(n)).normalized()
	var pelvis := at+Vector3.UP*.13
	var eye := body.camera.global_position
	var up := (eye-down*.05-Vector3.UP*.06-pelvis).normalized()
	var front := (down+Vector3.UP*.6).normalized()
	torso(pelvis-down*.04-Vector3.UP*.03,(up-down*.45-side*body.sway.x*.35).normalized(),front,(up-down*.3+side*body.sway.x*.3).normalized(),front)
	var across := n.cross(down).normalized()
	for left in [true,false]:
		var s := -1. if left else 1.
		var jolt := body.kick.x if left else body.kick.y
		var far := lerpf(.72,.8,body.recline)-body.heels*.16-absf(jolt)*.9
		var ankle := pelvis+down*far+side*s*(.1+body.heels*.05)+n*((.02 if left else .05)+jolt)
		var sole := down
		# 쏠리는 쪽 발은 옆벽을 디뎌 버틴다.
		var pushed := clampf(body.sway.x*s*2.6-.18,0.,1.)
		if pushed>0.:
			var wall := body.ray(pelvis+down*far*.9+n*.12,pelvis+down*far*.9+n*.12+side*s*.45)
			if not wall.is_empty():
				ankle = ankle.lerp(wall.position+wall.normal*.09+down*.02,pushed)
				sole = down.slerp((-wall.normal*.7+down).normalized(),pushed)
		if body.heels>.1:
			sole = sole.slerp((down*.5-n).normalized(),body.heels*.7)
		leg(left,ankle,down*(.35+body.recline*.3)+n,sole,n+side*s*(.2+body.heels*.3))
		drag_palm(left,pelvis,up,down,side*s,n,across)

# 손은 짚은 자리에 붙어 끌리다가 몸보다 뒤처지면 떨어져 앞쪽을 다시 짚는다.
func drag_palm(left: bool,pelvis: Vector3,up: Vector3,down: Vector3,out: Vector3,n: Vector3,_across: Vector3) -> void:
	var k := 0 if left else 1
	var from := pelvis+up*.36
	var swing: float = palm_swing[k]
	if palms[k]!=Vector3.INF:
		palms[k] += body.velocity*beat*(1. if swing<1. else .8)
		palm_from[k] += body.velocity*beat
	var lost := palms[k]==Vector3.INF or (palms[k]-pelvis).dot(down)<-.16 or palms[k].distance_to(from)>.85
	if lost and (swing>=1. or palms[k]==Vector3.INF):
		var hit := body.ray(from,from+(out+down*(.75 if left else .55)).normalized()*.75)
		if hit.is_empty() or hit.normal.dot(n)>.8:
			# 옆이 트였으면 엉덩이 옆 바닥을 짚고 끈다.
			var low := pelvis+out*.4+down*(.12 if left else 0.)
			hit = body.ray(low+n*.35,low-n*.35)
		palm_from[k] = palms[k] if palms[k]!=Vector3.INF else pelvis+out*.3+up*.3
		if hit.is_empty():
			palms[k] = pelvis+out*.42+up*.25
			palm_normal[k] = out
		else:
			palms[k] = hit.position+hit.normal*.02
			palm_normal[k] = hit.normal
		swing = 0.
	swing = minf(1.,swing+beat/.2)
	palm_swing[k] = swing
	var t := smoothstep(0.,1.,swing)
	var spot: Vector3 = palm_from[k].lerp(palms[k],t)+(palm_normal[k]*.09+up*.05)*sin(t*PI)
	# 벽 너머로 새지 않게 닿는 면을 다시 찾는다.
	var again := body.ray(from,spot+(spot-from).normalized()*.06)
	if not again.is_empty():
		spot = again.position+again.normal*.02
	arm(left,spot,down*.6+Vector3.UP*.5,-palm_normal[k],out*.4+Vector3.DOWN-down,.1)

# 배를 비탈에 대고 손으로 긁으며 내려간다.
func cling(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Idle_Loop",0.)
	var n := body.contact
	var up := (ahead-n*ahead.dot(n)).normalized()
	torso(at+n*.16-up*.42,up,-n,(up+n*.25).normalized(),-n)
	for left in [true,false]:
		var s := -1. if left else 1.
		var claw := .06*sin(body.clock*9.+s)
		arm(left,at+up*(.58+claw)+side*s*.24-n*.02,up,-n,side*s+n*.2-up*.3,.35)
		var ankle := at-up*(1.12 if left else .98)+side*s*.15+n*.06
		ankle.y = maxf(ankle.y,floor_under(ankle+n*.2,ankle.y)+.06)
		leg(left,ankle,-up,-up*.8-n,side*s+n*.15)

func sprawl(at: Vector3,ahead: Vector3,side: Vector3,front: bool) -> void:
	base("Idle_Loop",0.)
	var down := smoothstep(0.,.26,body.clock)
	var along := ahead if front else -ahead
	var belly := Vector3.DOWN if front else Vector3.UP
	var up := Vector3.UP.lerp(along,down).normalized()
	var face := ahead.lerp(belly,down).normalized()
	var pelvis := at+Vector3.UP*lerpf(.8,.16,down)-along*.3*down
	torso(pelvis,up,face,(up+Vector3.UP*.18).normalized(),face)
	for left in [true,false]:
		var s := -1. if left else 1.
		if front:
			arm(left,at+ahead*.72+side*s*.24+Vector3.UP*.02,ahead+side*s*.3,Vector3.DOWN,side*s+Vector3.UP*.2,.05)
			leg(left,pelvis-ahead*(.72 if left else .55)+side*s*.14-Vector3.UP*.05*down,-ahead,Vector3.UP-ahead*.3,Vector3.DOWN+side*s*.4)
		else:
			arm(left,at-ahead*.15+side*s*.5+Vector3.UP*.03,side*s+ahead*.3,Vector3.DOWN,-ahead+Vector3.UP*.2,.1)
			leg(left,pelvis+ahead*(.7 if left else .52)+side*s*.14,Vector3.UP+ahead*.4,ahead,Vector3.UP)

# 손과 발이 한 단씩 번갈아 옮겨 간다.
func on_ladder(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Idle_Loop",0.)
	var hold := body.hold
	torso(at+Vector3.UP*.9-ahead*.03,Vector3.UP-ahead*.05,ahead,Vector3.UP+ahead*.04,ahead)
	for left in [true,false]:
		var s := -1. if left else 1.
		for hand in [true,false]:
			var u := body.reach/(HareBodyHold.RUNG*2.)+(.5 if left==hand else 0.)
			var k := floorf(u)
			var rung := roundf((k+smoothstep(.45,1.,u-k))*200.)/100.-(1. if left==hand else 0.)
			var y := rung*HareBodyHold.RUNG
			var spot := hold.foot()+Vector3.UP*(y+(HareBodyHold.RUNG*5. if hand else 0.))
			var lift := sin(clampf((u-k-.45)/.55,0.,1.)*PI)*.07
			if hand:
				arm(left,spot+side*s*.15+hold.out()*(.01+lift),Vector3.UP*.75+ahead*.65,ahead-Vector3.UP*.5,side*s*.7+Vector3.DOWN,.85)
			else:
				leg(left,spot+side*s*.1+hold.out()*(.1+lift)+Vector3.UP*.09,ahead,Vector3.DOWN,ahead+side*s*.5)

# 비탈에 박힌 손잡이. 왼손과 오른발, 오른손과 왼발이 번갈아 한 단씩 간다.
func on_slant(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Idle_Loop",0.)
	var hold := body.hold
	var up := hold.way
	var n := hold.off()
	var pull := sin(body.stride*PI)
	var pelvis := at+Vector3.UP*HareBody.LOW_GIRTH-up*.1+n*.02+side*body.foot_side*pull*.04
	torso(pelvis,up+n*.04,-n,up+n*.16,ahead-n*.5)
	var low := body.reach-HareBody.SLANT_LEG
	for left in [true,false]:
		var s := -1. if left else 1.
		for hand in [true,false]:
			var u := low/(HareBodyHold.RUNG*2.)+(.5 if left==hand else 0.)
			var k := floorf(u)
			var part := clampf((u-k-.4)/.6,0.,1.)
			var rung := (k+smoothstep(0.,1.,part))*2.-(1. if left==hand else 0.)
			var lift := sin(part*PI)
			if hand:
				slant_hand(hold,left,(rung+5.)*HareBodyHold.RUNG,lift*.09,side,ahead)
			else:
				slant_foot(hold,left,rung*HareBodyHold.RUNG,lift,side,ahead)

func slant_hand(hold: HareBodyHold,left: bool,along: float,lift: float,side: Vector3,ahead: Vector3) -> void:
	var s := -1. if left else 1.
	var up := hold.way
	var n := hold.off()
	var over := smoothstep(hold.length-.12,hold.length+.02,along)
	var spot := hold.at(along)+n*(HareBodyHold.PROUD+.01+lift)
	if over>0.:
		# 마지막 손잡이 위로는 윗바닥 모서리를 짚는다.
		spot = spot.lerp(hold.top()+ahead*(.1+maxf(0.,along-hold.length)*.6)+Vector3.UP*(.02+lift),over)
	arm(left,spot+side*s*.12,(up+n*.25).lerp(ahead,over),(-n-up*.25).lerp(Vector3.DOWN,over),side*s*.8-up*.8+n*.1,.95*(1.-over)+.1*over)

func slant_foot(hold: HareBodyHold,left: bool,along: float,lift: float,side: Vector3,_ahead: Vector3) -> void:
	var s := -1. if left else 1.
	var up := hold.way
	var n := hold.off()
	# 발 앞쪽이 손잡이를 딛고, 내려갈 때는 발끝을 뻗어 다음 단을 찾는다.
	var feel := lift if body.keys.y<0. else 0.
	var ankle := hold.at(along)+n*(HareBodyHold.PROUD+.1+lift*.07)-up*(.02+feel*.03)+side*s*.11
	# 맨 아래에서는 바닥을 딛는다.
	ankle.y = maxf(ankle.y,hold.foot().y+.1)
	var toes := (-n*.75+up*.65-up*feel*.8).normalized()
	leg(left,ankle,toes,-up*.75-n*.65,side*s*.55+up*.7+n*.1)

# 맨 위 모서리. 두 손으로 윗바닥을 짚고 한쪽 무릎씩 올린다. 내려설 때는 거꾸로 한 발씩 비탈로 뻗는다.
func over_brim(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Crouch_Idle_Loop",0.)
	var hold := body.brim
	var w := body.brim_part()
	var up := hold.way
	var n := hold.off()
	var flat := smoothstep(.25,.9,w)
	var pelvis := at+Vector3.UP*lerpf(HareBody.LOW_GIRTH,.5,flat)-up*.1*(1.-flat)-ahead*.16*flat
	torso(pelvis,(up+n*.04).lerp(ahead+Vector3.UP*.8,flat),(-n).lerp(ahead*.6+Vector3.DOWN,flat),(up+n*.16).lerp(ahead+Vector3.UP*.95,flat),(ahead-n*.5).lerp(ahead,flat))
	var level := body.climb_from if body.climb_into else body.climb_over
	for left in [true,false]:
		var s := -1. if left else 1.
		var first := s==body.foot_side
		# 손은 모서리를 짚은 채 버티다가 끝에 가서 뗀다.
		var reach := smoothstep(0.,.22,w) if first else smoothstep(.12,.34,w)
		var from := hold.at(hold.length-(.1 if first else .4))+n*HareBodyHold.PROUD+side*s*.12
		var plant := hold.top()+ahead*(.3 if first else .2)+side*s*.25+Vector3.UP*.02
		var free := smoothstep(.8,1.,w)
		var rest_hand := pelvis+ahead*.3+side*s*.24+Vector3.UP*.02
		var spot := from.lerp(plant,reach).lerp(rest_hand,free)+Vector3.UP*sin(reach*PI)*.06
		arm(left,spot,(up+n*.25).lerp(ahead+side*s*.25,reach),(-n).lerp(Vector3.DOWN,reach),side*s*.9-ahead*.5+Vector3.UP*.1,lerpf(.9,.08,reach))
		var go := smoothstep(.3,.62,w) if first else smoothstep(.58,.92,w)
		var rung := hold.at(hold.length-HareBody.SLANT_HIGH-HareBody.SLANT_LEG+(.28 if first else .0)+minf(w,.5)*.7)+n*.17+side*s*.11
		var floor_spot := level+side*s*.13+ahead*(.1 if first else -.1)+Vector3.UP*.09
		var ankle := rung.lerp(floor_spot,go)+(Vector3.UP*.16+n*.1)*sin(go*PI)
		leg(left,ankle,(up*.65-n*.75).lerp(ahead,go),(-up*.75-n*.65).lerp(Vector3.DOWN,go),(side*s*.5+up*.7).lerp(ahead+side*s*.35,go))

# 손잡이를 놓기 전에 발부터 바닥에 내려 한 발씩 물러난다.
func off_slant(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Crouch_Idle_Loop",0.)
	var hold := body.climb_into
	if not hold:
		return
	var t := clampf(body.clock/body.climb_time,0.,1.)
	var up := hold.way
	var n := hold.off()
	var pelvis := at+Vector3.UP*lerpf(HareBody.LOW_GIRTH,.52,t)-(up*.1)*(1.-t)-ahead*.12*t
	torso(pelvis,(up+n*.04).lerp(Vector3.UP+ahead*.75,t),(-n).lerp(ahead,t),(up+n*.16).lerp(Vector3.UP+ahead*.55,t),ahead-n*.4*(1.-t))
	for left in [true,false]:
		var s := -1. if left else 1.
		var first := s==body.foot_side
		var go := smoothstep(0.,.5,t) if first else smoothstep(.45,.95,t)
		var from := hold.at(.12)+n*.16+side*s*.11
		var spot := body.climb_over+side*s*.13+ahead*(-.12 if first else .06)+Vector3.UP*.09
		leg(left,from.lerp(spot,go)+Vector3.UP*sin(go*PI)*.05,ahead,Vector3.DOWN,ahead+side*s*.4)
		slant_hand(hold,left,HareBodyHold.RUNG*(4. if first else 3.),0.,side,ahead)

func on_rope(at: Vector3,ahead: Vector3,side: Vector3,step: float) -> void:
	base("Idle_Loop",0.)
	var hold := body.hold
	var grip := at+Vector3.UP*1.55+ahead*HareBody.ROPE_AHEAD
	var up := (hold.top()-grip).normalized()
	torso(at+Vector3.UP*.86-ahead*.03,Vector3.UP,ahead,Vector3.UP+ahead*.08,ahead)
	for left in [true,false]:
		var s := -1. if left else 1.
		var wave := .5+.5*sin(step*TAU+(0. if left else PI))
		arm(left,grip+up*(.02+wave*.3)+side*s*.012,ahead+Vector3.UP*.35-side*s*.2,-side*s+ahead*.15,side*s*.3+Vector3.DOWN-ahead*.25,1.)
		leg(left,grip-up*(1.22+.12*wave)+side*s*.05-ahead*.06,ahead+Vector3.DOWN*.3,Vector3.DOWN-side*s*.6,ahead+side*s*.6)

# 밧줄을 쥔 채 한 발로 땅을 더듬어 딛고, 체중을 옮긴 뒤 남은 발을 내린다.
func step_off(at: Vector3,ahead: Vector3,side: Vector3) -> void:
	base("Idle_Loop",0.)
	var t := body.clock
	var beats: Array = HareBody.SETTLE
	var grip := at+Vector3.UP*1.55+ahead*HareBody.ROPE_AHEAD
	var up := (body.hold.top()-grip).normalized() if body.hold else Vector3.UP
	var first := body.foot_side
	var bear := smoothstep(beats[1],beats[2],t)
	var even := smoothstep(beats[2],beats[3],t)
	var hips := at+Vector3.UP*lerpf(.86,.9,even)-ahead*.03+side*first*.075*bear*(1.-even)
	torso(hips,Vector3.UP-side*first*.04*bear*(1.-even),ahead,Vector3.UP+ahead*lerpf(.16,.04,bear),ahead)
	for left in [true,false]:
		var s := -1. if left else 1.
		var on_rope_at := grip-up*(1.24 if s==first else 1.3)+side*s*.05-ahead*.06
		var spot := body.settle_floor+side*s*(.12 if s==first else .13)+ahead*(.06 if s==first else -.08)
		var under := body.ray(spot+Vector3.UP*.3,spot+Vector3.DOWN*.3)
		if not under.is_empty():
			spot = under.position
		var ankle: Vector3
		var tip: float
		if s==first:
			# 발끝이 바닥 위를 앞뒤로 두 번 훑다가 뒤꿈치까지 내린다.
			var down := smoothstep(0.,.3,t)
			var feel := (1.-smoothstep(beats[0]-.12,beats[0],t))*smoothstep(.2,.35,t)
			var over_it := spot+Vector3.UP*(.17+absf(sin(t*13.))*.035*feel)+(ahead*sin(t*11.)*.07+side*cos(t*8.)*.03)*feel
			var flat := smoothstep(beats[0],beats[1],t)
			ankle = on_rope_at.lerp(over_it,down).lerp(spot+Vector3.UP*.09,flat)
			tip = down*(1.-flat)
		else:
			var down := smoothstep(beats[2]-.1,beats[3]-.08,t)
			var flat := smoothstep(beats[3]-.12,beats[3],t)
			ankle = on_rope_at.lerp(spot+Vector3.UP*.15,down).lerp(spot+Vector3.UP*.09,flat)
			tip = down*(1.-flat)
		var toes := (ahead+Vector3.DOWN*tip*1.1).normalized()
		leg(left,ankle,toes,(Vector3.DOWN-ahead*tip*.9).normalized(),ahead+side*s*.3)
		var free := smoothstep(beats[3]+(.05 if left else .16),beats[4]+.1,t)
		var hand := (grip+up*(.05 if left else .3)+side*s*.012).lerp(at+Vector3.UP*.95+side*s*.32+ahead*.12,free)
		arm(left,hand,(ahead+Vector3.UP*.35-side*s*.2).lerp(Vector3.DOWN+ahead*.3,free),(-side*s+ahead*.15).normalized(),side*s*.6+Vector3.DOWN-ahead*free,1.-free*.7)

func over(at: Vector3,ahead: Vector3,side: Vector3,_shift: Vector3) -> void:
	base("Crouch_Idle_Loop",0.)
	var t := body.clock/body.climb_time
	# 웅크린 채 오르기 시작하면 눈이 낮다. 골반을 그만큼 낮추고 뒤로 빼야 눈이 제 가슴속에 들어가지 않는다.
	var eye := body.now.origin.y-at.y
	torso(at+Vector3.UP*maxf(.16,minf(lerpf(.8,.42,smoothstep(.3,.8,t)),eye-.68))-ahead*lerpf(.32,.12,smoothstep(.7,1.4,eye)),Vector3.UP+ahead*.5*t,ahead,Vector3.UP+ahead*.45,ahead)
	if body.climb_into:
		var top := body.climb_into.top()
		torso(at+Vector3.UP*.85-ahead*.05,Vector3.UP,ahead,Vector3.UP+ahead*.25,ahead)
		for left in [true,false]:
			var s := -1. if left else 1.
			arm(left,top+side*s*.2,ahead+Vector3.UP*.3,Vector3.DOWN,side*s-ahead*.4,.8)
			leg(left,at+side*s*.1+ahead*.15+Vector3.UP*.09,ahead,Vector3.DOWN,ahead+side*s*.3)
		return
	var edge := body.climb_over-ahead*.2
	if body.climb_over.y<body.climb_from.y-.3:
		edge = Vector3(body.climb_over.x,maxf(body.climb_from.y,at.y+.35),body.climb_over.z)-ahead*.34
	for left in [true,false]:
		var s := -1. if left else 1.
		# 올라서는 끝에는 손이 몸 옆으로 벌어지고 팔꿈치가 뒤로 빠진다. 앞에 두면 소매가 눈을 가린다.
		var late := smoothstep(.3,.65,t) if body.climb_over.y>body.climb_from.y else 0.
		# 짚을 데가 눈보다 높으면 팔을 어깨너비보다 벌려 든다. 좁게 들면 소매가 눈앞을 가로지른다.
		var high := smoothstep(-.1,.25,edge.y-body.now.origin.y)
		arm(left,edge+side*s*maxf(lerpf(.22,.4,late),.5*high)-ahead*.12*late+Vector3.UP*.02,ahead,Vector3.DOWN,side*s*(1.+high)+Vector3.UP*lerpf(.2,-.3,late)-ahead*lerpf(.4,1.6,late),.1)
		leg(left,at-ahead*.2+side*s*.12+Vector3.UP*(.1+(.22 if left else 0.)*sin(minf(t,1.)*PI)),ahead,Vector3.DOWN,ahead+side*s*.3)

# --- 미끄러질 때 튀는 물방울과 낙엽 ---

func make_spray() -> void:
	spray = CPUParticles3D.new()
	spray.top_level = true
	spray.amount = 46
	spray.lifetime = .55
	spray.emitting = false
	spray.direction = Vector3.UP
	spray.spread = 38.
	spray.gravity = Vector3.DOWN*9.8
	spray.scale_amount_min = .4
	spray.scale_amount_max = 1.3
	var bit := BoxMesh.new()
	bit.size = Vector3(.016,.016,.016)
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = .6
	bit.material = skin
	spray.mesh = bit
	add_child(spray)

func splash_out(kind: String) -> void:
	var speed := body.velocity.length()
	spray.emitting = kind=="slide" and speed>2.2 and body.air<.1
	if not spray.emitting:
		return
	var down := body.velocity/speed
	spray.global_position = body.seen+down*lerpf(.75,.6,body.heels)+Vector3.UP*.04
	spray.direction = (Vector3.UP*.8+down*.5).normalized()
	spray.initial_velocity_min = speed*.35
	spray.initial_velocity_max = speed*(.75+body.heels*.4)
	spray.color = {"moss":Color(.5,.58,.5),"leaves":Color(.5,.32,.14),"dirt":Color(.36,.27,.18)}.get(body.ground,Color(.5,.49,.46))
	var leaf := body.ground=="leaves"
	(spray.mesh as BoxMesh).size = Vector3(.05,.004,.035) if leaf else Vector3.ONE*.007
