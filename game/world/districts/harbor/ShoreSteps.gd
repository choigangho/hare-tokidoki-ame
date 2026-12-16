extends "res://world/buildings/Shop.gd"
## 해안도로 B2440. 가게 벽을 따라 오르고 배수로 위에서 문 쪽으로 넓어진다.
const BASE := Vector3(207.36,0,3.88)
const ANGLE := atan2(2.53,7.)
const WALL := Basis(Vector3.UP,ANGLE)
const AREA := Rect2(209.,.7,6.,4.5)
const FIRST := 4.31
const RUN := .31
const COUNT := 6
const LAND := FIRST+(COUNT-1)*RUN
const END := 7.48
const EDGE := 1.35
const LOW := 2.54
const RISE := .158
const TOP := LOW+COUNT*RISE
const FOOT := "64645e"
const STONE := "918b82"
const LIP := "bdb4a4"
const METAL := "425c60"
const BRASS := "b28a57"
const CEDAR := "86583c"
const NAVY := "244e66"
const RED := "af4332"
var concrete: Texture2D
var pipes := {}

static func point(x: float,h: float,z: float) -> Vector3:
	return BASE+WALL*Vector3(x,h,z)

static func local(at: Vector2) -> Vector3:
	return (Vector3(at.x,0,at.y)-BASE)*WALL

static func floor_at(at: Vector2) -> float:
	var p := local(at)
	if p.x<FIRST-.72 or p.x>END or p.z<.35 or p.z>EDGE:
		return -INF
	if p.x<FIRST:
		return LOW
	return LOW+RISE*mini(COUNT,1+floori((p.x-FIRST)/RUN))

static func blocked(at: Vector2) -> bool:
	var p := local(at)
	if p.x<FIRST-.72 or p.x>END+.22:
		return false
	if p.z<.56:
		return true
	if p.x>END-.22 and p.z<EDGE+.2:
		return true
	return p.x>=FIRST-.18 and absf(p.z-(EDGE-.065))<.22

func part_material(tint: String) -> Material:
	if tint==CEDAR:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [STONE,LIP,FOOT]:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color = Color(.84,.84,.81) if tint==STONE else Color(1.,.99,.94)
		if tint==FOOT:
			mat.albedo_color = Color(.59,.58,.56)
	return mat

func build(wood: Texture2D,cement: Texture2D) -> void:
	concrete = cement
	timber = wood
	for i in COUNT:
		var a := FIRST+i*RUN
		var b := END if i==COUNT-1 else a+RUN
		var inside := .005 if i==COUNT-1 else .345
		var h := LOW+RISE*(i+1)
		var mid := (a+b)*.5
		var z := (EDGE+inside)*.5
		# 도로 측구가 양쪽 끝에서 그대로 통하도록 40cm 폭을 띄운다.
		const SOFFIT := 2.624
		piece(point(mid,(h+SOFFIT)*.5,z),Vector3(b-a,h-SOFFIT,EDGE-inside),STONE,WALL)
		for ends: Vector2 in [Vector2(inside,.415),Vector2(.815,EDGE)]:
			piece(point(mid,(SOFFIT+2.2)*.5,(ends.x+ends.y)*.5),Vector3(b-a,SOFFIT-2.2,ends.y-ends.x),FOOT,WALL)
		piece(point(a+.031,h-.017,z),Vector3(.078,.036,EDGE-inside+.006),LIP,WALL)
		for j in 2:
			piece(point(a+.088+.021*j,h+.001,z),Vector3(.009,.004,EDGE-inside-.11),METAL,WALL)
	# 참 옆면에 남은 거푸집 이음과 둥근 긴결재 자리.
	piece(point((LAND+END)*.5,TOP-.153,EDGE+.001),Vector3(END-LAND,.009,.003),FOOT,WALL)
	for x: float in [5.36,6.25,7.13]:
		for y: float in [2.804,3.145]:
			if x>LAND or y<3.:
				var axes := WALL*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.018,.004,.018))
				if not pipes.has(FOOT):
					pipes[FOOT] = []
				pipes[FOOT].append(Transform3D(axes,point(x,y,EDGE+.001)))
	# 기존 석축의 윗면과 디딤판 안쪽 이음.
	piece(point((FIRST+LAND)*.5,2.69,.338),Vector3(LAND-FIRST,.735,.066),STONE,WALL)
	var last := Vector3.ZERO
	for x: float in [FIRST+.04,FIRST+RUN*2.5+.04,LAND+.04,END-.07]:
		var y := LOW+RISE*mini(COUNT,1+floori((x-FIRST)/RUN))
		var foot := point(x,y,EDGE-.065)
		var head := point(x,minf(TOP,LOW+RISE*(1.+(x-FIRST-.04)/RUN))+.867,EDGE-.065)
		tube(pipes,foot+Vector3.UP*.023,.065,.054,METAL)
		tube(pipes,(head+foot)*.5,.024,head.y-foot.y,METAL)
		if last!=Vector3.ZERO:
			span(last,head,.049,.049,METAL)
			span(last-Vector3.UP*.414,head-Vector3.UP*.414,.026,.026,METAL)
		last = head
	for y: float in [TOP+.867,TOP+.453]:
		span(point(END-.07,y,.015),point(END-.07,y,EDGE-.065),.041,.043,METAL)
	# 이웃집과의 좁은 틈에는 세로살 쪽문.
	for i in 7:
		piece(point(7.535+i*.058,3.84,.042),Vector3(.048,1.63,.066),CEDAR,WALL)
	for y: float in [3.21,4.51]:
		piece(point(7.705,y,.084),Vector3(.442,.062,.034),CEDAR,WALL)
	ice_house()
	reed_window()
	finish_parts()
	finish_tubes(pipes)
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 60.
		child.visibility_range_end_margin = 6.

func ice_house() -> void:
	load_type()
	# 얼음을 건네는 작은 미닫이창. 문을 연 뒤에도 계단 위는 비워 둔다.
	for x: float in [.31,1.335,2.38,3.415]:
		piece(point(x,4.674,.088),Vector3(.056,2.14,.099),NAVY,WALL)
	for y: float in [3.65,4.21,5.706]:
		piece(point(1.86,y,.108),Vector3(3.16,.064,.08),NAVY,WALL)
	piece(point(1.86,4.162,.221),Vector3(3.28,.061,.424),CEDAR,WALL)
	for x: float in [.53,1.44,2.34,3.2]:
		span(point(x,3.823,.07),point(x,4.131,.357),.034,.043,METAL)
	for i in 3:
		var x := .82+i*1.039
		piece(point(x,3.931,.081),Vector3(1.,.487,.057),NAVY,WALL)
		for j in 5:
			piece(point(x,3.735+j*.093,.133),Vector3(.952,.064,.042),METAL,WALL*Basis(Vector3.RIGHT,-.44))
	for x: float in [1.22,2.49]:
		piece(point(x,4.493,.114),Vector3(.032,.203,.043),BRASS,WALL)
	letter("角 氷",point(.823,4.94,.084),.221,NAVY,ANGLE)
	letter("砕 氷",point(2.903,4.94,.084),.221,NAVY,ANGLE)
	letter("氷",point(1.86,5.02,.091),.571,RED,ANGLE)
	# 2층 아래 가로 간판과 문 옆 손잡이.
	piece(point(5.29,5.664,.154),Vector3(2.35,.371,.312),NAVY,WALL)
	letter("か も め 氷 店",point(5.29,5.672,.316),.223,PAPER,ANGLE)
	for y: float in [4.24,4.56]:
		piece(point(6.324,y,.121),Vector3(.046,.047,.14),BRASS,WALL)
	tube(pipes,point(6.324,4.4,.178),.019,.384,BRASS)
	piece(point(6.77,TOP+.025,.091),Vector3(1.23,.054,.179),METAL,WALL)
	# 가게 양쪽에서 보이는 깃발. 봉에 고정된 윗부분은 글씨와 함께 남는다.
	var center := point(3.63,5.36,.857)
	piece(point(3.63,5.753,.613),Vector3(.033,.038,1.223),METAL,WALL)
	span(point(3.63,5.45,.026),point(3.63,5.75,.445),.022,.022,METAL)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/IceFlag.gdshader")
	var panel := PlaneMesh.new()
	panel.orientation = PlaneMesh.FACE_Z
	panel.size = Vector2(.6,.78)
	panel.subdivide_width = 20
	panel.subdivide_depth = 20
	panel.material = fabric
	var flag := MeshInstance3D.new()
	flag.mesh = panel
	flag.position = center
	flag.basis = WALL*Basis(Vector3.UP,PI*.5)
	add_child(flag)
	for side: float in [-1.,1.]:
		letter("氷",center+Vector3.UP*.101+WALL.x*side*.007,.37,RED,ANGLE+side*PI*.5)

func reed_window() -> void:
	# B2441은 이웃 점포보다 조금 더 바다 쪽을 향한다.
	var sill := Transform3D(Basis(Vector3.UP,atan2(1.39,4.18)),Vector3(214.73,3.05,.98))
	var reeds := preload("res://world/districts/hillside/ReedHouse.gd").new()
	reeds.transform = sill
	add_child(reeds)
	reeds.set_process(false)
	reeds.shade(1.256,54,48)
	reeds.shade(3.15,20,22)
	reeds.finish_parts()
	reeds.finish_tubes(reeds.tubes)
	# 반쯤 올린 발 앞에서 나팔꽃이 처마로 오른다.
	var bed := HareGlory.new()
	bed.transform = sill
	add_child(bed)
	bed.leaves.rng.seed = 2441
	bed.shelf(3.15,.486,1.889)
	for x: float in [2.701,3.605]:
		bed.piece(Vector3(x,.622,.251),Vector3(.823,.222,.337),"975338")
		bed.piece(Vector3(x,.722,.251),Vector3(.86,.057,.371),"c07c51")
		bed.piece(Vector3(x,.755,.251),Vector3(.781,.014,.305),bed.SOIL)
	for x: float in [2.39,3.91]:
		bed.piece(Vector3(x,2.59,.213),Vector3(.036,.045,.446),bed.FRAME)
	bed.piece(Vector3(3.15,2.59,.401),Vector3(1.652,.037,.036),bed.FRAME)
	for i in 8:
		var x := 2.396+.215*i
		bed.span(Vector3(x,.744,.356),Vector3(x,2.59,.401),.008,.008,"b0a482")
		bed.climb(Vector3(x,.756,.356),1.24+.49*cos(.93*i),-.024,i)
	bed.finish_vines()
	bed.finish_parts()

# 차도 바깥은 보행 격자가 끝난다. 실제 지표에서 길 옆과 그보다 2m 안쪽을 잰 높이.
const NEAR_BANK := [2.78,2.78,2.73,2.68,2.66,2.60,2.54,2.50,2.44,2.34,2.32,2.29,2.27]
const FAR_BANK := [2.83,2.83,2.83,2.78,2.72,2.68,2.63,2.56,2.53,2.42,2.37,2.34,2.32]

func bank() -> Array:
	var plants := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2440
	# 감나무 쪽에서 높아지되 층계참 정면의 수로는 비운다.
	for i in 168:
		var t := (i+rng.randf())/14.
		var x := 200.+2.*t
		var density := sin(x*1.5)+.63*cos(x*2.6)+.51*sin(x*3.7)
		if density<-.32 or (x>210. and x<213.):
			continue
		var k := floori(t)
		var a := lerpf(NEAR_BANK[k],NEAR_BANK[k+1],t-k)
		var b := lerpf(FAR_BANK[k],FAR_BANK[k+1],t-k)
		for j in 2:
			var f := rng.randf_range(.01,.93)
			var z := 11.6-(x-200.)*.368+f*2.
			var size_m := rng.randf_range(.46,.89)+f*.13
			var kind: String = ["meadow","foxtail","sedge"][i%3]
			if j==1 and f>.64 and density>.5 and i%2==0:
				kind = "ajisai"
				size_m *= .83
			plants.append([kind,x,lerpf(a,b,f)-.054,z,size_m,rng.randf()*TAU])
	return plants
