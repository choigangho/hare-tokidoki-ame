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
var shown_kind := ""
var idle := 0.
var outside := false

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
		dress(shown)
	process_priority = 10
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
			var color := Color(.78,.77,.73)
			if absf(p.x)>.7:
				color = Color(.79,.6,.48)
			elif p.y>1.7:
				color = Color(.12,.1,.09)
			elif p.y>1.5 and absf(p.x)<.2:
				color = Color(.79,.6,.48)
			elif p.y<.09:
				color = Color(.16,.15,.15)
			elif p.y<.98:
				color = Color(.17,.19,.25)
			tint.append(color)
		parts[Mesh.ARRAY_COLOR] = tint
		var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
		var low := PackedInt32Array()
		var high := PackedInt32Array()
		for i in range(0,order.size(),3):
			var p := points[order[i]]
			var goes := high if p.y>1.16 and absf(p.x)<.19 else low
			goes.append_array([order[i],order[i+1],order[i+2]])
		low.append_array(lid(points,low,high))
		var flags: int = shown.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		for pair: Array in [[low,trunk],[high,top]]:
			if pair[0].is_empty():
				continue
			parts[Mesh.ARRAY_INDEX] = pair[0]
			pair[1].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts,[],{},flags)
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = .85
	# 눈 바로 앞의 살은 그리지 않는다. 자세가 급히 바뀌어도 몸속이 보이지 않는다.
	cloth.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	cloth.distance_fade_min_distance = .2
	cloth.distance_fade_max_distance = .28
	var head := shown.duplicate() as MeshInstance3D
	shown.get_parent().add_child(head)
	shown.mesh = trunk
	head.mesh = top
	head.skeleton = shown.skeleton
	head.skin = shown.skin
	for one: MeshInstance3D in [shown,head]:
		one.material_override = cloth
		one.extra_cull_margin = 2.
	skins.append(shown)
	head_skins.append(head)

# 위쪽을 떼어 낸 자리를 덮는다. 앉아서 내려다볼 때 몸속이 비어 보이지 않는다.
func lid(points: PackedVector3Array,low: PackedInt32Array,high: PackedInt32Array) -> PackedInt32Array:
	var above := {}
	for i in range(0,high.size(),3):
		for k in range(3):
			above[[points[high[i+k]].snappedf(.0001),points[high[i+(k+1)%3]].snappedf(.0001)]] = true
	# 허리, 왼팔, 오른팔 자리를 따로 덮는다.
	var rims := [[],[],[]]
	for i in range(0,low.size(),3):
		for k in range(3):
			var a := low[i+k]
			var b := low[i+(k+1)%3]
			if above.has([points[b].snappedf(.0001),points[a].snappedf(.0001)]):
				var middle := (points[a]+points[b])*.5
				rims[0 if middle.y<1.22 and absf(middle.x)<.19 else (1 if middle.x<0. else 2)].append([a,b])
	var out := PackedInt32Array()
	for rim: Array in rims:
		if rim.is_empty():
			continue
		var back: int = rim[0][0]
		for edge: Array in rim:
			if points[edge[0]].z<points[back].z:
				back = edge[0]
		for edge: Array in rim:
			out.append_array([edge[1],edge[0],back])
	return out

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
	player.play(clip)
	player.seek(fposmod(t,1.)*length,true)

# --- 자세 고르기 ---

func _process(dt: float) -> void:
	idle += dt
	var kind := pick()
	if kind!=shown_kind:
		old_pose = last_pose.duplicate()
		old_hips = last_hips
		fade = 1. if not old_pose.is_empty() else 0.
		shown_kind = kind
	settle(kind)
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
		HareBody.Act.HOLD: return "rope" if body.hold.rope else "ladder"
		HareBody.Act.CLIMB: return "climb"
	return "squeeze"

func settle(kind: String) -> void:
	var at := body.seen
	var shift := at-body.global_position
	var yaw := body.look.x
	var ahead := Vector3(-sin(yaw),0,-cos(yaw))
	var side := Vector3(cos(yaw),0,-sin(yaw))
	if kind in ["lie","slide","rise","ladder","rope","climb"] or kind.begins_with("fall"):
		ahead = Vector3(-sin(body.facing),0,-cos(body.facing))
		side = Vector3(cos(body.facing),0,-sin(body.facing))
	elif kind=="squeeze":
		side = body.squeeze_way
		ahead = Vector3.UP.cross(side)
	var step := (body.stride+(0. if body.foot_side>0. else 1.))*.5
	var eye := body.camera.global_position
	# 눈 바로 아래에서 몸통이 시야를 가리지 않게 조금 물러선다.
	var root := Vector3(eye.x,at.y+minf(0.,body.lag.y+.0),eye.z)-ahead*.13
	if kind in ["lie","slide","ladder","rope","climb","squeeze"] or kind.begins_with("fall"):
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
			wall_hand(ahead,side,shift)
		"jog": base("Jog_Fwd_Loop",step)
		"sprint": base("Sprint_Loop",step)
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
		"rope": on_rope(at,ahead,side,step)
		"climb": over(at,ahead,side,shift)
		"squeeze":
			base("Walk_Loop",.12+sin(step*TAU)*.05)
			for left in [true,false]:
				var s := -1. if left else 1.
				arm(left,at+ahead*.2+side*s*.42+Vector3.UP*(1.2+.06*sin(step*TAU+s)),side*s*.3+Vector3.UP,ahead,side*s+Vector3.DOWN,.08)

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
	for left in [true,false]:
		var s := -1. if left else 1.
		var wave := sin(step*TAU+(0. if left else PI))
		var hand := chest+ahead*(.5+wave*.15)+side*s*.16
		hand.y = floor_under(hand,at.y)+.025
		arm(left,hand,ahead+side*-s*.25,Vector3.DOWN,side*s+Vector3.DOWN*.4-ahead*.3,.12)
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
	torso(pelvis-down*.04-Vector3.UP*.03,(up-down*.45).normalized(),front,(up-down*.3).normalized(),front)
	var brake := body.keys.y< -.1
	for left in [true,false]:
		var s := -1. if left else 1.
		var ankle := pelvis+down*(.74 if not brake else .62)+side*s*.1+n*(.02 if left else .05)
		leg(left,ankle,down*.35+n,down,n+side*s*.2)
		# 옆이 막혔으면 벽을, 아니면 뒤쪽 바닥을 짚는다.
		var from := pelvis+up*.35
		var hit := body.ray(from,from+(side*s+down*.35).normalized()*.6)
		if not hit.is_empty():
			arm(left,hit.position+hit.normal*.02,down*.6+Vector3.UP*.5,-hit.normal,side*s*.4+Vector3.DOWN-down,.1)
		else:
			arm(left,pelvis-down*.12+side*s*.36-n*.08,side*s*.5-down*.2,-n,-down+Vector3.UP*.3,.05)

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
		leg(left,at-up*(1.12 if left else .98)+side*s*.15+n*.06,-up,-up*.8-n,side*s-n*.4)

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

func on_rope(at: Vector3,ahead: Vector3,side: Vector3,step: float) -> void:
	base("Idle_Loop",0.)
	var hold := body.hold
	var grip := at+Vector3.UP*1.55+ahead*HareBody.ROPE_AHEAD
	var up := (hold.top()-grip).normalized()
	torso(at+Vector3.UP*.86-ahead*.03,Vector3.UP,ahead,Vector3.UP+ahead*.08,ahead)
	for left in [true,false]:
		var s := -1. if left else 1.
		var wave := .5+.5*sin(step*TAU+(0. if left else PI))
		arm(left,grip+up*(.02+wave*.3)+side*s*.012,ahead+Vector3.UP*.35-side*s*.2,-side*s+ahead*.15,side*s*.6+Vector3.DOWN,1.)
		leg(left,grip-up*(1.22+.12*wave)+side*s*.05-ahead*.06,ahead+Vector3.DOWN*.3,Vector3.DOWN-side*s*.6,ahead+side*s*.6)

func over(at: Vector3,ahead: Vector3,side: Vector3,_shift: Vector3) -> void:
	base("Crouch_Idle_Loop",0.)
	var t := body.clock/body.climb_time
	torso(at+Vector3.UP*lerpf(.8,.42,smoothstep(.3,.8,t))-ahead*.12,Vector3.UP+ahead*.5*t,ahead,Vector3.UP+ahead*.45,ahead)
	if body.climb_into:
		var top := body.climb_into.top()
		torso(at+Vector3.UP*.85-ahead*.05,Vector3.UP,ahead,Vector3.UP+ahead*.25,ahead)
		for left in [true,false]:
			var s := -1. if left else 1.
			arm(left,top+side*s*.2,ahead+Vector3.UP*.3,Vector3.DOWN,side*s-ahead*.4,.8)
			leg(left,at+side*s*.1+ahead*.15+Vector3.UP*.09,ahead,Vector3.DOWN,ahead+side*s*.3)
		return
	var edge := body.climb_over-ahead*.2
	for left in [true,false]:
		var s := -1. if left else 1.
		arm(left,edge+side*s*.22+Vector3.UP*.02,ahead,Vector3.DOWN,side*s+Vector3.UP*.2-ahead*.4,.1)
		leg(left,at-ahead*.2+side*s*.12+Vector3.UP*(.1+(.22 if left else 0.)*sin(minf(t,1.)*PI)),ahead,Vector3.DOWN,ahead+side*s*.3)
