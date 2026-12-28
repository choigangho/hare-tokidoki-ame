extends Node3D
## 움직임을 시험하는 마네킹. 앞은 +Z, 왼쪽은 +X.
## 걷기·앉기 같은 것은 있던 동작 모음(UAL, CC0)의 clip 을, 싸움과 스쿠터는 Moves.gd 의 열쇠 자세(key)를 쓴다.
## 두 가지는 fade 로 이어진다. 손발은 자리만 적으면 관절 둘을 풀어 맞춘다.
const MODEL := "res://assets/characters/body/UAL1_Standard.glb"
const SLOTS := {"hip":0,"rot":3,"spine":6,"head":9,"lh":12,"rh":15,"lf":18,"rf":21,"le":24,"re":27,"lk":30,"rk":33,"lt":36,"rt":39,"air":42,"fist":43,"tip":44,"point":47}
const WIDE := 48
const STAND := {"hip":[0,.9,0],"rot":[0,0,0],"spine":[0,0,0],"head":[0,0,0],"lh":[.26,-.5,.08],"rh":[-.26,-.5,.08],"lf":[.11,0,0],"rf":[-.11,0,0],
	"le":[.5,-.4,-1],"re":[-.5,-.4,-1],"lk":[.15,0,1],"rk":[-.15,0,1],"lt":[0,0,0],"rt":[0,0,0],"air":[0],"fist":[.4],"tip":[0,0,0],"point":[0]}   # point: 오른발이 땅이 아니라 정강이를 따라간다(발등을 펴고 찰 때)
## 가드를 내리고 뚜벅뚜벅 걷는 걸음. at 이 1 가면 두 걸음이다. walk(속도)로 부른다
const STROLL := "Stroll"
const CHEST := Vector3(0,1.44,-.03)
static var source: Node3D
static var library := {}
var skeleton: Skeleton3D
var player: AnimationPlayer
var skin: MeshInstance3D
var bone := {}
var rest: Array[Transform3D] = []
var rest_local: Array[Transform3D] = []
var up_of := PackedInt32Array()
var turns: Array[Quaternion] = []       # 지금 자세(뼈마다 제자리 회전)
var hips := Vector3.ZERO
var old: Array[Quaternion] = []
var old_hips := Vector3.ZERO
var pace := .64                         # 한 걸음의 길이(m)
var fade := 0.
var fade_all := .1
var clip := "Idle_Loop"
var at := 0.
var rate := 1.
var loops := true
var keyed := false
var pose := PackedFloat32Array()
## 손을 뻗을 자리(세계 좌표)와 정도. 문 손잡이, 고양이, 그릇.
var reach := {"l":[Vector3.ZERO,0.],"r":[Vector3.ZERO,0.]}
var gaze := Vector3.INF
var look_now := Vector2.ZERO
var lean := Vector3.ZERO
var extra := Vector3.ZERO               # 날아가며 도는 몸
var bulk := 1.
var length := {}

func _init() -> void:
	for i in WIDE: pose.append(0.)
	fill(pose,STAND)

static func fill(into: PackedFloat32Array,said: Dictionary) -> void:
	for word: String in said:
		if SLOTS.has(word):
			var many: Array = said[word] if said[word] is Array else [said[word]]
			for i in many.size(): into[SLOTS[word]+i] = many[i]

func _ready() -> void:
	if not source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		document.append_from_file(ProjectSettings.globalize_path(MODEL) if not OS.has_feature("template") else MODEL,state)
		source = document.generate_scene(state)
	var scene := source.duplicate()
	add_child(scene)
	skeleton = scene.find_children("*","Skeleton3D",true,false)[0]
	player = scene.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skin = scene.find_children("*","MeshInstance3D",true,false)[0]
	for i in skeleton.get_bone_count():
		bone[skeleton.get_bone_name(i)] = i
		rest.append(skeleton.get_bone_global_rest(i))
		rest_local.append(skeleton.get_bone_rest(i))
		up_of.append(skeleton.get_bone_parent(i))
		turns.append(skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
	old = turns.duplicate()
	hips = rest_local[bone.pelvis].origin
	old_hips = hips
	for name in player.get_animation_list(): length[name] = player.get_animation(name).length
	length[STROLL] = 1.

func has_clip(name: String) -> bool: return length.has(name)

## 있던 동작으로 옮긴다.
func use(name: String,blend := .18,speed := 1.,again := false,from := 0.) -> void:
	rate = speed
	if not keyed and clip==name and not again: return
	cut(blend)
	keyed = false
	clip = name
	at = from
	loops = name==STROLL or name.ends_with("_Loop") or name=="Sword_Idle"

## 열쇠 자세로 옮긴다. 자세 값은 부르는 쪽이 pose 에 넣는다.
func hold(blend := .07) -> void:
	cut(blend)
	keyed = true

func cut(blend: float) -> void:
	old = turns.duplicate()
	old_hips = hips
	fade = blend
	fade_all = maxf(blend,.0001)

func walk(speed: float,blend := .2) -> void:
	pace = clampf(lerpf(.64,.8,(speed-1.05)/.5),.5,.86)
	use(STROLL,blend,speed/(pace*2.))

## 등과 고개는 곧게, 어깨는 수평으로 두고 팔은 몸에서 조금 떼어 늘어뜨린 채 거의 흔들지 않는다.
## 두 발은 한 줄 위를 밟는다. 뒤꿈치부터 닿고, 디딘 쪽으로 골반만 살짝 실린다.
func stroll(x: float) -> void:
	fill(pose,STAND)
	var far := pace/.64
	var wave := cos(x*TAU)                 # 1 이면 왼발이 앞, -1 이면 오른발이 앞
	for s in 2:
		var q := fposmod(x+.5*s,1.)
		var side := 1. if s==0 else -1.
		var z: float; var y := 0.; var toe: float
		if q<.6:                           # 디딘 발: 몸이 지나가는 만큼 뒤로
			z = .33*far-pace*2.*q
			toe = lerpf(-.34,0.,smoothstep(0.,.1,q))+.85*smoothstep(.36,.6,q)
		else:
			var e := (q-.6)/.4
			z = lerpf(.33*far-pace*1.2,.33*far,e*e*(3.-2.*e)*.7+e*.3); y = .035*sin(e*PI)
			toe = lerpf(.85,-.34,smoothstep(.05,.8,e))
		y += .14*sin(maxf(toe,0.))+.05*sin(maxf(-toe,0.)); z += .14*(1.-cos(toe))
		fill(pose,{"lf" if s==0 else "rf":[side*.03,y,z],"lt" if s==0 else "rt":[toe,side*.13,0],"lk" if s==0 else "rk":[side*.22,0,1]})
	var load := sin(x*TAU-.25)             # 왼발에 실렸을 때 1
	fill(pose,{"hip":[load*.022,.886-(pace-.64)*.24-.011*far*cos(x*TAU*2.-.3),0.],"rot":[-.01,-wave*.06,-load*.022],"spine":[-.02,wave*.04,load*.014],"head":[.02,wave*.01,0],
		"lh":[.3,-.535,-wave*.045],"rh":[-.3,-.535,wave*.045],"le":[.35,0,-1],"re":[-.35,0,-1],"fist":[.4]})

func over() -> bool: return not keyed and not loops and at>=length[clip]-.02

func tick(delta: float) -> void:
	at += delta*rate
	var full: Array[Transform3D] = []
	if keyed: full = shape()
	elif clip==STROLL: stroll(fposmod(at,1.)); full = shape()
	else:
		var long: float = length[clip]
		var now := fposmod(at,long) if loops else clampf(at,0.,long-.001)
		# 동작에 없는 뼈에 지난 기울기가 쌓이지 않게 처음 자세에서 시작한다
		for i in rest_local.size(): skeleton.set_bone_pose_rotation(i,rest_local[i].basis.get_rotation_quaternion())
		player.play(clip)
		player.seek(now,true)
		for i in turns.size(): turns[i] = skeleton.get_bone_pose_rotation(i)
		hips = skeleton.get_bone_pose_position(bone.pelvis)
	fade = maxf(0.,fade-delta)
	var w := fade/fade_all
	w = w*w*(3.-2.*w)
	if w>0.:
		hips = hips.lerp(old_hips,w)
		for i in turns.size(): turns[i] = turns[i].slerp(old[i],w)
	put()
	if lean!=Vector3.ZERO and not keyed: tilt("spine_01",Basis.from_euler(lean))
	watch(delta)
	for side: String in reach:
		if reach[side][1]>.001: hand_to(side,reach[side][0],reach[side][1])

func put() -> void:
	for i in turns.size(): skeleton.set_bone_pose_rotation(i,turns[i])
	skeleton.set_bone_pose_position(bone.pelvis,hips)

func tilt(name: String,by: Basis) -> void:
	var i: int = bone[name]
	var g := skeleton.get_bone_global_pose(i)
	var p := skeleton.get_bone_global_pose(up_of[i])
	skeleton.set_bone_pose_rotation(i,(p.basis.inverse()*by*g.basis).get_rotation_quaternion())

## 고개를 돌려 본다. 뒤쪽은 보지 않는다.
func watch(delta: float) -> void:
	var want := Vector2.ZERO
	if gaze!=Vector3.INF:
		var to := to_local(gaze)-Vector3(0,1.6,0)
		var yaw := atan2(to.x,to.z)
		if absf(yaw)<1.9: want = Vector2(clampf(yaw,-1.15,1.15),clampf(-atan2(to.y,Vector2(to.x,to.z).length()),-.6,.75))
	look_now = look_now.lerp(want,1.-exp(-delta*7.))
	if look_now.length()>.01 and not keyed:
		tilt("neck_01",Basis.from_euler(Vector3(look_now.y*.4,look_now.x*.45,0)))
		tilt("Head",Basis.from_euler(Vector3(look_now.y*.6,look_now.x*.55,0)))

static func frame(way: Vector3,pole: Vector3) -> Basis:
	var p := (pole-way*pole.dot(way)).normalized()
	return Basis(way.cross(p),way,p)

## 관절 둘짜리 팔다리: 시작 자리에서 끝 자리까지 두 뼈의 방향을 푼다.
func limb(a: int,b: int,c: int,from: Vector3,to: Vector3,pole: Vector3,calm: Vector3) -> Array:
	var one := rest[a].origin.distance_to(rest[b].origin)
	var two := rest[b].origin.distance_to(rest[c].origin)
	var way := to-from
	var far := clampf(way.length(),absf(one-two)+.02,one+two-.003)
	way = way.normalized() if way.length()>.001 else Vector3.DOWN
	var side := (pole-way*pole.dot(way))
	side = side.normalized() if side.length()>.001 else way.cross(Vector3.RIGHT).normalized()
	var c1 := clampf((one*one+far*far-two*two)/(2.*one*far),-1.,1.)
	var knee := from+way*one*c1+side*one*sqrt(1.-c1*c1)
	var end := from+way*far
	var d1 := (knee-from).normalized()
	var d2 := (end-knee).normalized()
	var r1 := (rest[b].origin-rest[a].origin).normalized()
	var r2 := (rest[c].origin-rest[b].origin).normalized()
	var p1 := side-d1*side.dot(d1)
	var p2 := side-d2*side.dot(d2)
	if p1.length()<.02: p1 = -way.cross(way.cross(side))
	if p2.length()<.02: p2 = p1
	return [Transform3D(frame(d1,p1)*frame(r1,calm).inverse()*rest[a].basis,from),Transform3D(frame(d2,p2)*frame(r2,calm).inverse()*rest[b].basis,knee),end]

func v(word: String) -> Vector3:
	var i: int = SLOTS[word]
	return Vector3(pose[i],pose[i+1],pose[i+2])

func shape() -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	g.resize(rest.size())
	for i in rest.size(): g[i] = rest[i]
	var turn := Basis.from_euler(extra)*Basis.from_euler(v("tip"))*Basis.from_euler(v("rot"))
	var bend := v("spine")
	var where := v("hip")
	var p: int = bone.pelvis
	g[p] = Transform3D(turn*rest[p].basis,where)
	var last := p
	var spin := turn
	for k in 3:
		var i: int = bone[["spine_01","spine_02","spine_03"][k]]
		spin = turn*Basis.from_euler(bend*(k+1.)/3.)
		g[i] = Transform3D(spin*rest[i].basis,g[last]*rest_local[i].origin)
		last = i
	var chest := spin
	var heart := g[last]*(rest[last].affine_inverse()*CHEST)
	var nod := v("head")
	var face := Basis.from_euler(nod)
	for k in 2:
		var i: int = bone[["neck_01","Head"][k]]
		var some := chest.slerp(chest*face,.45 if k==0 else 1.)
		g[i] = Transform3D(some*rest[i].basis,g[last]*rest_local[i].origin)
		last = i
	var air := pose[SLOTS.air]
	for s in 2:
		var l := "_l" if s==0 else "_r"
		var mark := "l" if s==0 else "r"
		var q := 1. if s==0 else -1.
		# 팔
		var cl: int = bone["clavicle"+l]
		var hand := v(mark+"h")
		var lift := clampf((hand.y+.05)*.5,-.12,.45)
		var push := clampf(hand.z*.45,-.25,.4)
		g[cl] = Transform3D(chest*Basis.from_euler(Vector3(0,-push*q,lift*q))*rest[cl].basis,g[bone.spine_03]*rest_local[cl].origin)
		var ua: int = bone["upperarm"+l]
		var la: int = bone["lowerarm"+l]
		var ha: int = bone["hand"+l]
		var arm := limb(ua,la,ha,g[cl]*rest_local[ua].origin,heart+chest*hand,chest*v(mark+"e"),Vector3(0,0,-1))
		g[ua] = arm[0]
		g[la] = arm[1]
		g[ha] = Transform3D(arm[1].basis*rest[la].basis.inverse()*rest[ha].basis,arm[2])
		# 다리
		var th: int = bone["thigh"+l]
		var ca: int = bone["calf"+l]
		var fo: int = bone["foot"+l]
		var foot := v(mark+"f")
		var ankle := rest[fo].origin-Vector3(rest[fo].origin.x,0,0)
		var twist := Basis.from_euler(v(mark+"t"))
		var ground := foot+twist*ankle
		var fly := where+turn*(foot-Vector3(0,.0,0))
		var leg := limb(th,ca,fo,g[p]*rest_local[th].origin,ground.lerp(fly,air),(turn*v(mark+"k")),Vector3(0,0,1))
		g[th] = leg[0]
		g[ca] = leg[1]
		var sole := twist*rest[fo].basis
		var hang: Basis = leg[1].basis*rest[ca].basis.inverse()*twist*rest[fo].basis
		g[fo] = Transform3D(Basis(sole.get_rotation_quaternion().slerp(hang.get_rotation_quaternion(),air if s==0 else maxf(air,pose[SLOTS.point]))),leg[2])
		var curl := pose[SLOTS.fist]
		for f in ["index","middle","ring","pinky"]:
			for n in 3:
				var i: int = bone["%s_0%d%s"%[f,n+1,l]]
				turns[i] = (rest_local[i].basis*Basis(Vector3.RIGHT,curl*[1.35,1.7,1.1][n])).get_rotation_quaternion()
	for i in [bone.pelvis,bone.spine_01,bone.spine_02,bone.spine_03,bone.neck_01,bone.Head,bone.clavicle_l,bone.upperarm_l,bone.lowerarm_l,bone.hand_l,bone.clavicle_r,bone.upperarm_r,bone.lowerarm_r,bone.hand_r,bone.thigh_l,bone.calf_l,bone.foot_l,bone.thigh_r,bone.calf_r,bone.foot_r]:
		turns[i] = (g[up_of[i]].basis.inverse()*g[i].basis).get_rotation_quaternion()
	turns[0] = rest_local[0].basis.get_rotation_quaternion()
	hips = g[0].affine_inverse()*where
	return g

func hand_to(side: String,target: Vector3,w: float) -> void:
	var l := "_"+side
	var ua: int = bone["upperarm"+l]
	var la: int = bone["lowerarm"+l]
	var ha: int = bone["hand"+l]
	var from := skeleton.get_bone_global_pose(ua).origin
	var now := skeleton.get_bone_global_pose(ha).origin
	var want := now.lerp(skeleton.to_local(target),w)
	var elbow := skeleton.get_bone_global_pose(la).origin
	var pole := (elbow-(from+now)*.5)+Vector3(.12 if side=="l" else -.12,-.25,-.1)*w
	var arm := limb(ua,la,ha,from,want,pole,Vector3(0,0,-1))
	var up := skeleton.get_bone_global_pose(up_of[ua])
	var a := skeleton.get_bone_pose_rotation(ua)
	var b := skeleton.get_bone_pose_rotation(la)
	skeleton.set_bone_pose_rotation(ua,a.slerp((up.basis.inverse()*arm[0].basis).get_rotation_quaternion(),w))
	skeleton.set_bone_pose_rotation(la,b.slerp((arm[0].basis.inverse()*arm[1].basis).get_rotation_quaternion(),w))

## 세계에서 본 뼈 자리
func spot(name: String) -> Vector3: return skeleton.global_transform*skeleton.get_bone_global_pose(bone[name]).origin
func whole(name: String) -> Transform3D: return skeleton.global_transform*skeleton.get_bone_global_pose(bone[name])

## 뼈에 물건을 단다. at 은 처음 자세(T자)의 좌표라서 몸 기준으로 그대로 적으면 된다.
func wear(name: String,thing: Node3D) -> Node3D:
	var hook := BoneAttachment3D.new()
	hook.bone_name = name
	skeleton.add_child(hook)
	var inner := Node3D.new()
	inner.transform = rest[bone[name]].affine_inverse()
	hook.add_child(inner)
	inner.add_child(thing)
	return thing

## 처음 자세의 자리로 살과 옷 색을 나눈다.
func dress(paint: Callable,material: Material) -> void:
	var made := ArrayMesh.new()
	for s in skin.mesh.get_surface_count():
		var parts := skin.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var tint := PackedColorArray()
		for p in points: tint.append(paint.call(p))
		parts[Mesh.ARRAY_COLOR] = tint
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	skin.mesh = made
	skin.material_override = material
