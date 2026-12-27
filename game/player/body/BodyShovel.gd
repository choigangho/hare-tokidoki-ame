class_name HareBodyShovel extends Node3D
## 삽과 삽질. 들기 → 내리꽂기 → 발로 밟기 → 젖히기 → 퍼 올리기 → 옆으로 던지기를 한 번으로 친다.
## 날이 실제 흙 높이에 닿고, 흙 밑에 단단한 것이 있으면 거기서 멈춰 튕긴다.
const LIFT := .36
const HIT := .52
const PUSH := .98
const PRY := 1.34
const UP := 1.68
const TOSS := 1.98
const DONE := 2.3
const BLADE := .29
const LONG := 1.06
const REACH := 3.
## 선 채로 날이 닿는 거리와, 한 발 다가서면 닿는 거리
const NEAR := 1.02
const FAR := 1.6
## 찌르기: 두 번 내리찍는 때와 끝나는 때
const JABS := [.36,.74]
const JABBED := 1.02
## 지금 집을 수 있는지. 장면이 끈다.
var loose := true
const SOIL := "res://assets/textures/cc0/Ground037/Ground037_1K-JPG_Color.jpg"
const SOIL_BUMPS := "res://assets/textures/cc0/Ground037/Ground037_1K-JPG_NormalGL.jpg"
var body: HareBody
var held := false
## 등 뒤 벨트에 끼워 두 손이 빈 상태. 장면이 belted 를 켜면 E 로 끼우고 F 로 뺀다.
var slung := false
var belted := false
## 손에서 벨트로 옮겨 간 정도
var stow := 0.
## 벨트에서 빼는 동안 눌러 둔 한 삽
var eager := false
var came := Transform3D.IDENTITY
var coming := 0.
## 아직 파지 않은 땅을 겨눴을 때 팔 땅을 만들어 주는 것(자리 → HareDigPatch 나 null), 찌를 것이 있는지([patch, 번호, 자리] 나 [])
var opens := Callable()
var jabs := Callable()
var jab := -1
var stuck_at := Transform3D.IDENTITY
var model: Node3D
var lump: Node3D
var patch: HareDigPatch
var target := Vector3.ZERO
var way := Vector3.FORWARD
var side := Vector3.RIGHT
var throw_to := Vector3.ZERO
## 흙을 던지는 쪽. 1 오른쪽, -1 왼쪽
var hand_side := 1.
var stoop := 0.
var beat := 0
var bite := .2
## 한 삽에 들어가는 깊이. 장면이 바꾼다.
var heft := .19
## 단단한 것에 걸린 시각. 걸리지 않았으면 음수
var clang := -1.
var clangs := 0
var recoil := 0.
var flying := -1.
var flight_from := Vector3.ZERO
var load_size := 0.
var again := false
var tip := Vector3.ZERO
var shaft := Vector3.UP
var face := Vector3.FORWARD

func _ready() -> void:
	top_level = true
	process_priority = 5
	model = build()
	add_child(model)
	lump = clod()
	add_child(lump)
	model.visible = false
	lump.visible = false

func leave_at(at: Vector3,lean: Vector3) -> void:
	held = false
	stuck_at = Transform3D(frame(lean,Vector3.BACK),at)
	model.visible = true
	model.global_transform = stuck_at

func frame(along: Vector3,toward: Vector3) -> Basis:
	var y := along.normalized()
	var z := (toward-y*toward.dot(y)).normalized()
	return Basis(y.cross(z),y,z)

# --- 모양. 날 끝이 원점, 자루가 +Y, 흙이 담기는 쪽이 +Z ---

func build() -> Node3D:
	var root := Node3D.new()
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(.3,.29,.28)
	iron.metallic = .7
	iron.roughness = .45
	iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(.5,.36,.22)
	wood.roughness = .7
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(i: int,k: int) -> Vector3:
		var u := i/8.*2.-1.
		var v := k/10.
		var half := .118*(1.-pow(1.-minf(1.,v/.45),2.2)*.72)
		return Vector3(u*half,v*BLADE+u*u*.012*(1.-v),u*u*.026+(1.-v)*(1.-v)*.022)
	for k in range(10):
		for i in range(8):
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				sheet.set_uv(Vector2(i+c.x,k+c.y)/10.)
				sheet.add_vertex(point.call(i+c.x,k+c.y))
	sheet.index()
	sheet.generate_normals()
	piece(root,sheet.commit(),iron,Transform3D.IDENTITY)
	for s in [-1.,1.]:
		rod(root,Vector3(s*.03,BLADE,.018),Vector3(s*.114,BLADE,.026),.007,iron)
	rod(root,Vector3(0,BLADE-.1,-.004),Vector3(0,BLADE+.16,0),.021,iron)
	rod(root,Vector3(0,BLADE+.1,0),Vector3(0,LONG-.1,0),.0165,wood)
	rod(root,Vector3(0,LONG-.12,0),Vector3(-.055,LONG,0),.011,wood)
	rod(root,Vector3(0,LONG-.12,0),Vector3(.055,LONG,0),.011,wood)
	rod(root,Vector3(-.062,LONG,0),Vector3(.062,LONG,0),.015,wood)
	return root

func piece(root: Node3D,mesh: Mesh,skin: Material,at: Transform3D) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = skin
	shown.transform = at
	root.add_child(shown)

func rod(root: Node3D,a: Vector3,b: Vector3,r: float,skin: Material) -> void:
	var pipe := CylinderMesh.new()
	pipe.top_radius = r
	pipe.bottom_radius = r
	pipe.height = a.distance_to(b)
	pipe.radial_segments = 10
	piece(root,pipe,skin,Transform3D(frame(b-a,Vector3(.01,.02,1.)),(a+b)*.5))

static var crumbs := {}

## 반지름 1m 의 울퉁불퉁한 흙덩이. 삽과 천장의 흙에 쓴다.
static func crumble(seed_of: int) -> ArrayMesh:
	if crumbs.has(seed_of):
		return crumbs[seed_of]
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 9
	ball.rings = 5
	var rough := FastNoiseLite.new()
	rough.seed = seed_of
	rough.frequency = .9
	var fine := FastNoiseLite.new()
	fine.seed = seed_of+50
	fine.frequency = 2.6
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in ball.get_faces():
		sheet.add_vertex(p*(.86+rough.get_noise_3dv(p)*.75+fine.get_noise_3dv(p)*.4))
	sheet.generate_normals()
	crumbs[seed_of] = sheet.commit()
	return crumbs[seed_of]

# 삽에 얹힌 흙. 크기가 다른 덩이 여럿을 겹친다.
func clod() -> Node3D:
	var root := Node3D.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(.34,.25,.2)
	earth.albedo_texture = HarePictures.file(ProjectSettings.globalize_path(SOIL),false)
	earth.normal_enabled = true
	earth.normal_texture = HarePictures.file(ProjectSettings.globalize_path(SOIL_BUMPS),true)
	earth.normal_scale = 1.6
	earth.uv1_triplanar = true
	earth.uv1_scale = Vector3.ONE*.25
	earth.roughness = 1.
	for i in range(17):
		var r := dice.randf_range(.018,.055)
		var spot := Vector3(dice.randf_range(-.075,.075),dice.randf_range(-.09,.1),dice.randf_range(0.,.04))
		var turned := Basis.from_euler(Vector3(dice.randf()*6.,dice.randf()*6.,0)).scaled(Vector3(r,r*.75,r))
		piece(root,crumble(i%4),earth,Transform3D(turned,spot))
	return root

# --- 들기와 꽂아 두기 ---

func near() -> bool:
	return loose and not held and not slung and model.visible and body.global_position.distance_to(Geometry3D.get_closest_point_to_segment(body.global_position,stuck_at.origin,stuck_at*Vector3(0,LONG,0)))<1.5

func hand_or_plant() -> bool:
	if near():
		held = true
		body.sound.step("metal",.35)
		body.sense.hit(Vector3(0,-.12,0),Vector3(-.1,0,.1),0.)
		return true
	if held and belted:
		sling()
		return true
	if held:
		var spot := body.global_position+Vector3(-sin(body.look.x),0,-cos(body.look.x))*.65
		var hit := body.ray(spot+Vector3.UP*.8,spot+Vector3.DOWN*.8)
		if hit.is_empty() or not hit.collider.has_meta("dig"):
			body.notice = "흙에만 꽂아 둘 수 있음"
			return false
		leave_at(hit.position+Vector3.DOWN*.16,Vector3(.16,1.,.1))
		body.sound.step("dirt",.6)
		return true
	return false

func sling() -> void:
	if not held and not slung:
		came = model.global_transform
		coming = 1.
		stow = 0.
	held = false
	slung = true
	eager = false
	body.sound.step("leaves",.3)

func draw() -> void:
	eager = true
	slung = false
	held = true
	body.sound.step("leaves",.25)

func asked() -> bool:
	var on := Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not on:
		again = false
	return held and stow<.05 and (on or eager) and not again

# --- 한 삽 ---

func aim() -> bool:
	var ahead := Vector3(-sin(body.look.x),0,-cos(body.look.x))
	var eye := body.now.origin
	var line := -body.now.basis.z
	var hit := body.ray(eye,eye+line*REACH)
	var flat := ahead*.76
	if not hit.is_empty():
		var by: Vector3 = hit.position-body.global_position
		by.y = 0.
		if by.length()>.05:
			flat = by.normalized()*clampf(by.length(),.58,FAR if opens.is_valid() else NEAR)
	var over := body.global_position+flat
	hit = body.ray(over+Vector3.UP*.9,over+Vector3.DOWN*1.3)
	if hit.is_empty() and not opens.is_valid():
		return false
	# 뚫린 구멍 위를 겨눴으면 밑에 닿는 것이 없다. 그 둘레를 판다.
	target = over if hit.is_empty() else hit.position
	if not hit.is_empty() and hit.collider.has_meta("dig"):
		patch = hit.collider.get_meta("dig")
	elif opens.is_valid():
		patch = opens.call(target)
		if patch==null:
			return false
	else:
		return false
	if not patch.inside(target):
		# 가장자리를 겨눴으면 조금 안쪽을 판다.
		var edge := patch.count*HareDigPatch.CELL-.32
		var near := Vector3(clampf(target.x,patch.position.x+.32,patch.position.x+edge),0,clampf(target.z,patch.position.z+.32,patch.position.z+edge))
		if Vector2(near.x-target.x,near.z-target.z).length()>.8 or not patch.inside(near):
			return false
		target = near
	target = patch.lure(target)
	target.y = patch.height(target)
	way = flat.normalized()
	side = Vector3(-way.z,0,way.x)
	return true

func begin() -> bool:
	eager = false
	if body.pose!=HareBody.Pose.STAND or body.depth>.2:
		return false
	jab = -1
	if jabs.is_valid():
		var found: Array = jabs.call()
		if not found.is_empty():
			patch = found[0]
			jab = found[1]
			target = found[2]
			way = (target-body.global_position)*Vector3(1,0,1)
			way = way.normalized() if way.length()>.05 else Vector3(-sin(body.look.x),0,-cos(body.look.x))
			side = Vector3(-way.z,0,way.x)
	if jab<0 and not aim():
		if not opens.is_valid():
			body.notice = "여기는 팔 수 없음"
		again = true
		return false
	body.velocity = Vector3.ZERO
	body.facing = atan2(-way.x,-way.z)
	beat = 0
	clang = -1.
	bite = heft
	load_size = 0.
	if jab>=0:
		body.enter(HareBody.Act.DIG)
		return true
	throw_to = patch.dump_spot(body.global_position,side,way)
	hand_side = signf((throw_to-body.global_position).dot(side))
	if hand_side==0.:
		hand_side = 1.
	body.enter(HareBody.Act.DIG)
	return true

func stroke(dt: float) -> void:
	body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	# 조금 먼 데를 겨눴으면 삽을 내리기 전에 한 발 다가선다.
	var gap := Vector2(target.x-body.global_position.x,target.z-body.global_position.z).length()-NEAR-.03
	body.velocity = way*(clampf(gap*9.,0.,1.7) if gap>0. and beat==0 else 0.)+Vector3(0,-1.5,0)
	body.move_and_slide()
	recoil = move_toward(recoil,0.,dt*4.)
	var t := body.clock
	if jab>=0:
		if beat<JABS.size() and t>=JABS[beat]:
			beat += 1
			recoil = .7
			body.sound.play_made("board",.8,.8+.1*beat)
			body.sense.hit(Vector3(0,-.45,-.2),Vector3(-.3,0,.12),.16)
			patch.call("poke",jab)
			var next: Array = jabs.call()
			if next.is_empty() or next[1]!=jab:
				beat = JABS.size()
		if t>=JABBED:
			body.stride = 0.
			body.enter(HareBody.Act.WALK)
		return
	if beat==0 and t>=HIT:
		beat = 1
		var room := patch.cover(target)
		if room<.035:
			strike(t)
		else:
			body.sound.step("dirt",.75)
			body.sound.play_made("cut",.5,1.)
			body.sense.hit(Vector3(0,-.5,-.25),Vector3(-.35,0,.12),.12)
	# 밟는 동안 날이 들어가다 단단한 것에 닿는다.
	if beat==1 and clang<0. and t>=HIT+.2:
		var deep := bite*smoothstep(HIT+.2,PUSH,t)+.03
		if deep>patch.cover(target):
			strike(t)
	if beat==1 and t>=HIT+.24 and clang<0.:
		beat = 2
		body.sound.step("dirt",.5)
		body.sound.play_made("cut",.6,.8)
		body.sense.hit(Vector3(0,-.7,0),Vector3(-.2,0,-.2),.06)
	if beat in [1,2] and t>=PUSH:
		beat = 3
		load_size = patch.scoop(target,way,bite,clang>=0.)
		body.sound.play_made("tear",.55,1. if clang<0. else 1.3)
		body.sense.hit(Vector3(0,.25,.3),Vector3(.3,0,.1),.05)
	if beat==3 and t>=TOSS-.1:
		beat = 4
		if load_size>.0004:
			flying = 0.
			flight_from = lump.global_position
		body.sound.play_made("tear",.4,1.5)
		body.sense.hit(Vector3(.25,.1,0),Vector3(0,-.25,-.2),0.)
	if t<DONE:
		return
	# 처음 걸렸을 때는 손을 멈춘다. 다시 눌러야 이어 판다.
	if clang>=0. and clangs==1:
		again = true
		clangs += 1
	body.stride = 0.
	body.enter(HareBody.Act.WALK)

func strike(t: float) -> void:
	clang = t
	clangs += 1
	recoil = 1.
	body.sound.play_made(patch.knock_sound(target),.95,1.)
	body.sense.hit(Vector3(0,.9,.5),Vector3(1.1,0,.6),.42)

func _physics_process(dt: float) -> void:
	if flying<0.:
		return
	flying += dt
	var t := flying/.46
	lump.global_position = flight_from.lerp(throw_to,t)+Vector3.UP*(sin(minf(t,1.)*PI)*.32)
	lump.rotate_object_local(Vector3(1,.3,0).normalized(),dt*5.)
	if t>=1.:
		flying = -1.
		lump.visible = false
		patch.heap(throw_to,load_size)
		body.sound.step("dirt",.55)
		body.sound.play_made("tear",.35,.7)

func eye() -> float:
	return 1.56-stoop*.34

func twist() -> Vector3:
	var t := body.clock
	if jab>=0:
		return Vector3(-.05*stoop,0,0)
	var turn := smoothstep(PRY,TOSS,t)*(1.-smoothstep(TOSS,DONE,t))
	# 파는 동안 눈은 날 끝을 본다. 발밑을 똑바로 내려다보고 있었으면 고개를 조금 든다.
	var raised := maxf(0.,-1.08-body.look.y)
	return Vector3(raised-.16*stoop*(1. if raised==0. else .3),-turn*.32*hand_side,-turn*.06*hand_side)

## 등에 찬 삽은 제 눈에 안 보인다. 눈앞의 옷을 지운 틈으로 비치지 않게 그림자만 남긴다.
func unseen(on: bool) -> void:
	var way := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for one: GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false)+([model] if model is GeometryInstance3D else []):
		one.cast_shadow = way

## 벨트에 끼운 자리. 날의 어깨가 벨트에 걸리고 자루는 엉덩이 뒤로 비스듬히 내려간다.
func belt() -> Transform3D:
	var figure := body.figure
	var space := figure.space()
	var hips := space*figure.where("pelvis")
	var spine := (space*figure.where("spine_03")-hips).normalized()
	var back := Vector3(sin(body.facing),0,cos(body.facing))
	back = (back-spine*back.dot(spine)).normalized()
	var across := spine.cross(back)
	return Transform3D(frame(-spine-across*.42,back),hips+spine*.40+back*.165+across*.1)

func _process(_dt: float) -> void:
	if not held and not slung:
		return
	model.visible = true
	stow = move_toward(stow,1. if slung else 0.,_dt/.65)
	coming = move_toward(coming,0.,_dt/.45)
	unseen(slung and stow>.85 and not body.figure.outside)
	if slung and stow>=1.:
		stoop = move_toward(stoop,0.,_dt*3.)
		model.global_transform = belt()
		return
	var at := body.seen
	var ahead := Vector3(-sin(body.look.x),0,-cos(body.look.x))
	var right := Vector3(cos(body.look.x),0,-sin(body.look.x))
	if body.act!=HareBody.Act.DIG:
		stoop = move_toward(stoop,0.,_dt*3.)
		if body.act in [HareBody.Act.WALK,HareBody.Act.AIR] and body.pose!=HareBody.Pose.LIE:
			# 오른손으로 가운데를 쥐고 몸 옆에 비스듬히 든다.
			var bob := sin(body.stride*PI)*.015
			var low := 1. if body.pose==HareBody.Pose.STAND else .6
			tip = at+right*.36+ahead*.52+Vector3.UP*(.52*low+bob)
			shaft = (-ahead*.86+Vector3.UP*.36+right*.02).normalized()
			face = Vector3.UP
		else:
			var back := Vector3(sin(body.facing),0,cos(body.facing))
			tip = at+back*.24+Vector3.UP*(1.35 if body.pose!=HareBody.Pose.LIE else .5)
			shaft = (Vector3.DOWN+back*.1) if body.pose!=HareBody.Pose.LIE else back
			face = -back+Vector3.UP*.2
			model.visible = body.pose!=HareBody.Pose.LIE
		var now := Transform3D(frame(shaft,face),tip)
		if coming>0.:
			now = now.interpolate_with(came,smoothstep(0.,1.,coming))
		if stow>0.:
			# 오른쪽 허리를 돌아 등 뒤로 간다.
			var w := smoothstep(0.,1.,stow)
			now = now.interpolate_with(belt(),w)
			now.origin += right*sin(w*PI)*.38
			tip = now.origin
			shaft = now.basis.y
		model.global_transform = now
		return
	var t := body.clock
	var up := Vector3.UP
	var rest_tip := at+right*.36+ahead*.52+up*.52
	var rest_dir := (-ahead*.86+up*.36+right*.02).normalized()
	var into := bite
	if clang>=0.:
		into = maxf(0.,patch.cover_was)
	if jab>=0:
		var from := (at+way*.24+up*1.06-target).normalized()
		var low := target-from*.02
		var parts := [[0.,rest_tip,rest_dir,up],[JABS[0]-.12,target+from*.3,from,way],[JABS[0],low,from,way],[JABS[0]+.06,low,from,way],[JABS[1]-.13,target+from*.24,from,way],[JABS[1],low,from,way],[JABS[1]+.06,low,from,way],[JABBED,rest_tip,rest_dir,up]]
		for i in range(parts.size()-1):
			if t>=parts[i][0] and (t<parts[i+1][0] or i==parts.size()-2):
				var w := smoothstep(0.,1.,clampf((t-parts[i][0])/(parts[i+1][0]-parts[i][0]),0.,1.))
				tip = parts[i][1].lerp(parts[i+1][1],w)
				shaft = (parts[i][2] as Vector3).normalized().slerp((parts[i+1][2] as Vector3).normalized(),w)
				face = (parts[i][3] as Vector3).normalized().slerp((parts[i+1][3] as Vector3).normalized(),w)
				break
		stoop = .55*smoothstep(0.,.25,t)*(1.-smoothstep(JABS[1]+.06,JABBED,t))
		model.global_transform = Transform3D(frame(shaft,face),tip)
		if flying<0.:
			lump.visible = false
		return
	var keys := [
		[0.,rest_tip,rest_dir,up],
		[LIFT,target-way*.1+up*.36+side*.03,(up-way*.3+side*.1),way],
		[HIT,target-up*.025,(up-way*.24+side*.06),way],
		[HIT+.2,target-up*.035,(up-way*.24+side*.04),way],
		[PUSH,target-up*(into+.02)+way*.03,(up-way*.2+side*.03),way],
		[PRY,target-up*(into*.45)+way*.07,(up*.62-way*.8+side*.04),way+up*.6],
		[UP,target-way*.12+up*.42+side*.1,(up*.36-way*.93+side*.02),up+way*.2],
		[TOSS,at+way*.55+side*hand_side*.6+up*.66,(up*.25-side*hand_side*.62-way*.6),up+side*hand_side*.5],
		[DONE,rest_tip,rest_dir,up],
	]
	for i in range(keys.size()-1):
		if t>=keys[i][0] and (t<keys[i+1][0] or i==keys.size()-2):
			var w := smoothstep(0.,1.,clampf((t-keys[i][0])/(keys[i+1][0]-keys[i][0]),0.,1.))
			if i==1:
				w = w*w
			tip = keys[i][1].lerp(keys[i+1][1],w)
			shaft = (keys[i][2] as Vector3).normalized().slerp((keys[i+1][2] as Vector3).normalized(),w)
			face = (keys[i][3] as Vector3).normalized().slerp((keys[i+1][3] as Vector3).normalized(),w)
			break
	if recoil>0.:
		tip += up*.075*sin(recoil*PI)
		shaft = (shaft+side*sin(recoil*34.)*.05*recoil).normalized()
	stoop = smoothstep(LIFT,PUSH,t)*(1.-smoothstep(PRY,TOSS,t)*.75)*(1.-smoothstep(TOSS,DONE,t))
	model.global_transform = Transform3D(frame(shaft,face),tip)
	if flying<0.:
		lump.visible = t>PUSH+.06 and t<TOSS and load_size>.0004
		var grown := clampf(pow(load_size/.009,.34),.35,1.05)*smoothstep(PUSH,PRY,t)
		lump.global_transform = Transform3D(frame(shaft,face).scaled(Vector3.ONE*maxf(grown,.01)),tip+shaft.normalized()*.15+frame(shaft,face).z*.03)

# --- 삽질하는 몸 ---

func pose_figure(figure: HareBodyFigure,at: Vector3,ahead: Vector3,right: Vector3) -> void:
	figure.base("Idle_Loop",0.)
	var up := Vector3.UP
	var t := body.clock
	var turn := smoothstep(PRY,TOSS,t)*(1.-smoothstep(TOSS,DONE,t))*hand_side if jab<0 else 0.
	var bend := (up+ahead*(.12+stoop*.62)+right*turn*.12).normalized()
	var front := ahead.rotated(up,-turn*.5)
	figure.torso(at+up*(.9-stoop*.1)-ahead*(.12+stoop*.12),bend,front,(bend+ahead*.12).normalized(),front.rotated(up,-turn*.25))
	hands(figure,ahead,right)

func hands(figure: HareBodyFigure,ahead: Vector3,right: Vector3) -> void:
	var dir := shaft.normalized()
	var top := tip+dir*(LONG-.005)
	var mid := tip+dir*.56
	# 오른손은 손잡이, 왼손은 자루 가운데.
	figure.arm(true,mid+right*.035,(right-ahead*.1).normalized(),-frame(shaft,face).z,-right+Vector3.DOWN*.6,.95)
	figure.arm(false,top-right*.03,(-right+ahead*.2).normalized(),(-dir+ahead*.2).normalized(),right+Vector3.DOWN*.2-ahead*.3,.95)

## 삽날을 밟는 오른발. 발 맞추기가 끝난 뒤에 덮어쓴다.
func stamp(figure: HareBodyFigure) -> void:
	var t := body.clock
	if body.act!=HareBody.Act.DIG or jab>=0 or t<HIT or t>PRY+.1:
		return
	if clang>=0. and clang<HIT+.15:
		return
	var on := smoothstep(HIT,HIT+.2,t)*(1.-smoothstep(PUSH+.02,PRY,t))
	var ahead := way
	var goal := tip+shaft.normalized()*(BLADE+.09)+side*.055-ahead*.05
	var was := figure.space()*figure.where("foot_r")
	var ankle := was.lerp(goal,on)+Vector3.UP*.1*sin(on*PI)
	figure.leg(false,ankle,(ahead+Vector3.DOWN*.15*on).normalized(),Vector3.DOWN,ahead+side*.35)

## 걸을 때 삽을 쥔 오른손
func carry(figure: HareBodyFigure) -> void:
	if not held and (not slung or stow>.75) or not model.visible or body.act!=HareBody.Act.WALK or body.pose==HareBody.Pose.LIE:
		return
	var right := Vector3(cos(body.look.x),0,-sin(body.look.x))
	var spot := tip+shaft.normalized()*.5
	figure.arm(false,spot,(-right*.5-Vector3.UP).normalized(),-right,right*.6-Vector3(-sin(body.look.x),0,-cos(body.look.x)),.95)
