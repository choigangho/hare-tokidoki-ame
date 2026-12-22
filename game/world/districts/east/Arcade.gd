extends "res://world/districts/east/HighStreet.gd"
## 본통 아케이드 시험 구간(N277 앞뒤 약 24 m). N277·N290 사진에서 길 방향 선의 기울기로 단면을 쟀다.
## 눈높이 1.5 m 가정. X는 길을 따라 동쪽, Z는 남쪽 가게 쪽이고 원점은 N277이다.
const WEST := -8.7
const EAST := 15.4
const EAVE := 5.3
const RIM := 7.0
const CROWN := 7.45
# 북쪽 처마, 유리 북쪽 끝, 용마루, 유리 남쪽 끝, 남쪽 처마
const NORTH := -2.3
const GLASS_N := -.85
const RIDGE := .5
const GLASS_S := 1.85
const SOUTH := 3.3
const SOFFIT := "d0bf9f"
const FRAME := "7fae52"
const EDGE_TINT := "a7b58c"
const CLERESTORY := "35424a"
# 남쪽 기둥 자리(길을 따라). 북쪽 셋은 HighStreet.gd의 기둥을 잇는다.
const SOUTH_POSTS := [1.4,8.7,13.2]
var feet := PackedVector3Array()

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	var x := Vector3(ALONG.x,0,ALONG.y)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(278.6,3.28,-78.0))
	var mid := (WEST+EAST)*.5
	var run := EAST-WEST
	slab(mid,run,Vector2(NORTH,EAVE),Vector2(GLASS_N,RIM),SOFFIT)
	slab(mid,run,Vector2(GLASS_S,RIM),Vector2(SOUTH,EAVE),SOFFIT)
	# 위에서 보이는 바깥 지붕판
	slab(mid,run+.1,Vector2(NORTH-.06,EAVE+.07),Vector2(GLASS_N-.02,RIM+.08),"8b908f")
	slab(mid,run+.1,Vector2(GLASS_S+.02,RIM+.08),Vector2(SOUTH+.06,EAVE+.07),"8b908f")
	# 골판 천장의 얕은 줄
	for k in range(1,9):
		var t := k/9.
		b(mid,lerpf(EAVE,RIM,t)-.045,lerpf(NORTH,GLASS_N,t)+.03,run,.012,.02,"bdb196")
		b(mid,lerpf(EAVE,RIM,t)-.045,lerpf(SOUTH,GLASS_S,t)-.03,run,.012,.02,"bdb196")
	for z: float in [NORTH,SOUTH]:
		b(mid,EAVE-.03,z,run,.22,.14,EDGE_TINT)
	for z: float in [GLASS_N,GLASS_S]:
		b(mid,RIM,z,run,.14,.12,FRAME)
	b(mid,CROWN-.03,RIDGE,run,.10,.09,FRAME)
	for z: float in [(GLASS_N+RIDGE)*.5,(GLASS_S+RIDGE)*.5]:
		b(mid,(RIM+CROWN)*.5-.02,z,run,.05,.05,FRAME)
	var ribs := roundi(run/2.)
	for i in ribs+1:
		var at := lerpf(WEST+.05,EAST-.05,float(i)/ribs)
		bar(Vector3(at,RIM,GLASS_N),Vector3(at,CROWN-.03,RIDGE),.10,FRAME)
		bar(Vector3(at,CROWN-.03,RIDGE),Vector3(at,RIM,GLASS_S),.10,FRAME)
		if i<ribs:
			at += run/ribs*.5
			bar(Vector3(at,RIM+.02,GLASS_N),Vector3(at,CROWN-.01,RIDGE),.035,"a9b9a0")
			bar(Vector3(at,CROWN-.01,RIDGE),Vector3(at,RIM+.02,GLASS_S),.035,"a9b9a0")
	clerestory(run)
	close("ArcadeRoof_")
	panes(mid,run)
	tubes_of_light(run)
	columns(height)

# 단면의 두 점(길 가로, 높이)을 잇는 긴 판
func slab(x: float,run: float,from: Vector2,to: Vector2,tint: String) -> void:
	var d := to-from
	var c := (from+to)*.5
	piece(wall*Vector3(x,c.y,c.x),Vector3(run,.06,d.length()),tint,wall.basis*Basis(Vector3.RIGHT,-atan2(d.y,d.x)))

# 처마와 가게 벽 사이로 하늘이 보이는 어두운 살 유리
func clerestory(run: float) -> void:
	for side: float in [-1.,1.]:
		var z := NORTH if side<0 else SOUTH
		var count := roundi(run/.9)
		for i in count+1:
			var at := lerpf(WEST,EAST,float(i)/count)
			bar(Vector3(at,EAVE+.05,z),Vector3(at,EAVE+.85,z+side*.36),.035,CLERESTORY)
		for t: float in [.5,1.]:
			b((WEST+EAST)*.5,EAVE+.05+.8*t,z+side*.36*t,run,.04,.04,CLERESTORY)

func panes(x: float,run: float) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.93,.95,.94,.80)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = .55
	glass.emission_enabled = true
	glass.emission = Color(.84,.88,.87)
	glass.emission_energy_multiplier = .42
	for pair: Array in [[Vector2(GLASS_N,RIM+.03),Vector2(RIDGE,CROWN+.02)],[Vector2(RIDGE,CROWN+.02),Vector2(GLASS_S,RIM+.03)]]:
		var d: Vector2 = pair[1]-pair[0]
		var c: Vector2 = (pair[0]+pair[1])*.5
		var plane := PlaneMesh.new()
		plane.size = Vector2(run,d.length())
		plane.material = glass
		var node := MeshInstance3D.new()
		node.name = "ArcadeGlass"
		node.mesh = plane
		node.transform = Transform3D(wall.basis*Basis(Vector3.RIGHT,-atan2(d.y,d.x)),wall*Vector3(x,c.y,c.x))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# 경사 천장 가운데 두 줄. 등은 1.2 m 길이로 끊어 단다.
func tubes_of_light(run: float) -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("fff3d8")
	glow.emission_enabled = true
	glow.emission = Color("ffe9bf")
	glow.emission_energy_multiplier = 2.6
	var rod := BoxMesh.new()
	rod.size = Vector3(1.3,.06,.10)
	rod.material = glow
	var rods := MultiMesh.new()
	rods.transform_format = MultiMesh.TRANSFORM_3D
	rods.mesh = rod
	var count := roundi(run/2.)
	rods.instance_count = count*2
	for i in count:
		var at := WEST+(i+.5)*run/count
		for k in 2:
			var z := lerpf(NORTH,GLASS_N,.55)+.06 if k==0 else lerpf(SOUTH,GLASS_S,.55)-.06
			rods.set_instance_transform(i*2+k,wall*Transform3D(Basis(Vector3.RIGHT,-.865 if k==0 else .865),Vector3(at,lerpf(EAVE,RIM,.55)-.07,z)))
	var node := MultiMeshInstance3D.new()
	node.name = "ArcadeTubes"
	node.multimesh = rods
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	for i in 4:
		var lamp := OmniLight3D.new()
		lamp.position = wall*Vector3(WEST+(i+.5)*run/4.,5.6,RIDGE)
		lamp.light_color = Color("ffdcae")
		lamp.light_energy = 2.2
		lamp.omni_range = 9.
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45.
		lamp.distance_fade_length = 15.
		add_child(lamp)

func columns(height: Callable) -> void:
	var saved := wall
	var tubes := {}
	for s: float in SOUTH_POSTS:
		var p := saved*Vector3(s,0,SOUTH-.1)
		var y: float = height.call(Vector2(p.x,p.z))
		if not is_finite(y):
			push_error("[town] 아케이드 기둥 자리의 바닥 높이 없음 "+str(p))
			continue
		p.y = y
		feet.append(p)
		column(tubes,p,saved.origin.y+EAVE-y,-saved.basis.z)
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	close("ArcadePosts_")
	wall = saved
