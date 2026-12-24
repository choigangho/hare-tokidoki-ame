extends "res://world/districts/east/HighStreet.gd"
## 본통 아케이드. 서쪽 입구(N297·N295)부터 N222 동쪽까지. N277·N290 사진에서 길 방향 선의 기울기로 단면을 쟀다.
## 눈높이 1.87 m로 다시 쟀다(PHOTO_METHOD.md 2.3절). X는 길을 따라 동쪽, Z는 남쪽 가게 쪽이고 원점은 N277이다.
const WEST := -27.0
const EAST := 88.0
const PARTS := [WEST,-17.5,-8.,5.,20.,34.,48.,61.,74.5,EAST]
const EAVE := 6.6
const RIM := 8.7
const CROWN := 9.25
# 북쪽 처마, 유리 북쪽 끝, 용마루, 유리 남쪽 끝, 남쪽 처마
const NORTH := -2.95
const GLASS_N := -1.1
const RIDGE := .6
const GLASS_S := 2.2
const SOUTH := 3.6
# 사진의 천장은 그늘진 갈색이고 형광등만 밝다(N297 H045).
const SOFFIT := "7#5a5043"
const FRAME := "3f5c33"
const EDGE_TINT := "707a62"
const CLERESTORY := "35424a"
# 남쪽 기둥 자리(길을 따라). 나머지는 HighStreet.gd와 StreetMouth.gd의 기둥을 잇는다.
const SOUTH_POSTS := [1.4,8.7,13.2,24.4,35.3,44.9,49.2,57.7,70.4,80.2,85.2]
const NORTH_POSTS := [32.0,40.4,50.0,60.7,70.7,76.8,84.6]
var feet := PackedVector3Array()
var straight: Transform3D

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	var x := Vector3(ALONG.x,0,ALONG.y)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(278.6,3.28,-78.0))
	# 한 덩어리에 닿는 조명 수를 줄이고 안 보이는 칸을 그리지 않도록 나눈다.
	straight = wall
	for k in PARTS.size()-1:
		turn_at(PARTS[k])
		section(PARTS[k]-(.0 if k==0 else .06),PARTS[k+1])
	turn_at(WEST)
	west_gable()
	crossing()
	stair_cover()
	lights()
	wall = straight
	east_mouth()
	pendant()
	columns(height)

# 꺾이는 곳 서쪽이면 틀을 북쪽으로 조금 돌린다.
func turn_at(a: float) -> void:
	wall = straight
	if a<BEND-.1:
		wall = straight*Transform3D(Basis.IDENTITY,Vector3(BEND,0,0))*Transform3D(Basis(Vector3.UP,-atan(LEAN)),Vector3.ZERO)*Transform3D(Basis.IDENTITY,Vector3(-BEND,0,0))

func section(west: float,east: float) -> void:
	var mid := (west+east)*.5
	var run := east-west
	slab(mid,run,Vector2(NORTH,EAVE),Vector2(GLASS_N,RIM),SOFFIT)
	slab(mid,run,Vector2(GLASS_S,RIM),Vector2(SOUTH,EAVE),SOFFIT)
	# 위에서 보이는 바깥 지붕판
	slab(mid,run,Vector2(NORTH-.06,EAVE+.07),Vector2(GLASS_N-.02,RIM+.08),"8b908f")
	slab(mid,run,Vector2(GLASS_S+.02,RIM+.08),Vector2(SOUTH+.06,EAVE+.07),"8b908f")
	# 등을 매단 레일과, 처마 밖으로 넓게 붙은 회록색 물받이(N290 H270, N295 H090)
	for k in 2:
		var side := -1. if k==0 else 1.
		var eave := NORTH if k==0 else SOUTH
		var glass := GLASS_N if k==0 else GLASS_S
		b(mid,lerpf(EAVE,RIM,.55)-.045,lerpf(eave,glass,.55)-side*.035,run,.035,.05,"b9b2a4")
		b(mid,EAVE-.10,eave+side*.21,run,.045,.34,"5e675d")
		b(mid,EAVE-.03,eave+side*.38,run,.18,.035,"6b7469")
	for z: float in [NORTH,SOUTH]:
		b(mid,EAVE-.03,z,run,.22,.14,EDGE_TINT)
	for z: float in [GLASS_N,GLASS_S]:
		b(mid,RIM,z,run,.14,.12,FRAME)
	b(mid,CROWN-.03,RIDGE,run,.10,.09,FRAME)
	for z: float in [(GLASS_N+RIDGE)*.5,(GLASS_S+RIDGE)*.5]:
		b(mid,(RIM+CROWN)*.5-.02,z,run,.05,.05,FRAME)
	var ribs := roundi(run/2.)
	for i in ribs+1:
		var at := lerpf(west+.05,east-.05,float(i)/ribs)
		bar(Vector3(at,RIM,GLASS_N),Vector3(at,CROWN-.03,RIDGE),.13,FRAME)
		bar(Vector3(at,CROWN-.03,RIDGE),Vector3(at,RIM,GLASS_S),.13,FRAME)
		if i<ribs:
			at += run/ribs*.5
			bar(Vector3(at,RIM+.02,GLASS_N),Vector3(at,CROWN-.01,RIDGE),.035,"a9b9a0")
			bar(Vector3(at,CROWN-.01,RIDGE),Vector3(at,RIM+.02,GLASS_S),.035,"a9b9a0")
	close("ArcadeRoof%d_" % roundi(west))
	clerestory(west,east)
	panes(mid,run)
	tubes_of_light(west,run)

# 단면의 두 점(길 가로, 높이)을 잇는 긴 판
func slab(x: float,run: float,from: Vector2,to: Vector2,tint: String) -> void:
	var d := to-from
	var c := (from+to)*.5
	piece(wall*Vector3(x,c.y,c.x),Vector3(run,.06,d.length()),tint,wall.basis*Basis(Vector3.RIGHT,-atan2(d.y,d.x)))

# 처마와 가게 벽 사이로 하늘이 보이는 어두운 살 유리
func clerestory(west: float,east: float) -> void:
	var run := east-west
	for side: float in [-1.,1.]:
		var z := NORTH if side<0 else SOUTH
		var count := roundi(run/.9)
		for i in count+1:
			var at := lerpf(west,east,float(i)/count)
			bar(Vector3(at,EAVE+.05,z),Vector3(at,EAVE+.85,z+side*.36),.035,CLERESTORY)
		for t: float in [.5,1.]:
			b((west+east)*.5,EAVE+.05+.8*t,z+side*.36*t,run,.04,.04,CLERESTORY)
	var before := get_child_count()
	close("ArcadeSash%d_" % roundi(west))
	# 가는 살의 그림자가 가게 벽에 진한 줄로 지지 않게 한다.
	for i in range(before,get_child_count()):
		var mesh := get_child(i) as GeometryInstance3D
		if mesh:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 세로 골판으로 막은 입구 박공과 바깥 간판(N297 서쪽, N272 남동쪽)
func roof_at(z: float) -> float:
	if z<GLASS_N: return remap(z,NORTH,GLASS_N,EAVE,RIM)
	if z<RIDGE: return remap(z,GLASS_N,RIDGE,RIM,CROWN)
	if z<GLASS_S: return remap(z,RIDGE,GLASS_S,CROWN,RIM)
	return remap(z,GLASS_S,SOUTH,RIM,EAVE)

func mouth(at:=WEST,side:=-1.) -> void:
	var count := 40
	var step := (SOUTH-NORTH)/count
	for i in count:
		var z := NORTH+(i+.5)*step
		var top := roof_at(z)+.04
		b(at-side*(.0 if i%2 else .025),(EAVE+top)*.5,z,.04,top-EAVE,step,"b9bcaf" if i%2 else "aeb1a4")
	b(at,EAVE-.03,(NORTH+SOUTH)*.5,.14,.22,SOUTH-NORTH+.14,EDGE_TINT)
	b(at+side*.17,EAVE+.75,RIDGE,.14,1.12,6.3,"e2e1da")
	for y: float in [.17,1.33]:
		b(at+side*.17,EAVE+y,RIDGE,.17,.05,6.36,"8b928f")
	close("ArcadeMouth_")
	bold("汐 見 本 通 り",wall*Vector3(at+side*.25,EAVE+.75,RIDGE),.80,"33403f",facing(side),160.,5)

# 큰길에서 보이는 서쪽 입구. 지붕 폭을 다 덮는 완만한 박공에 흰 골판을 대고 글자를 바로 붙인다(N293·N296 H135).
func west_gable() -> void:
	# 사진처럼 낮고 넓게 보이도록 지붕보다 옆으로 내밀고, 뒤로 유리 지붕의 등이 조금 보이게 둔다.
	const SIDE := 7.62
	const PEAK := 9.02
	const COUNT := 64
	var from := NORTH-.95
	var to := SOUTH+1.75
	var step := (to-from)/COUNT
	for i in COUNT:
		var z := from+(i+.5)*step
		var top := lerpf(PEAK,SIDE,(RIDGE-z)/(RIDGE-from) if z<RIDGE else (z-RIDGE)/(to-RIDGE))
		b(WEST-(.10 if i%2 else .12),(EAVE+top)*.5,z,.05,top-EAVE,step,"d3d5d2" if i%2 else "dcdedb")
	for end: float in [from,to]:
		bar(Vector3(WEST-.10,SIDE,end),Vector3(WEST-.10,PEAK,RIDGE),.13,"c3c7c4")
		b(WEST-.10,(EAVE+SIDE)*.5,end,.13,SIDE-EAVE,.08,"c3c7c4")
	b(WEST-.10,EAVE-.04,(from+to)*.5,.20,.20,to-from+.06,"5c7a55")
	# 박공 뒤로 접혀 지붕에 닿는 양옆 막음판
	for end: float in [from,to]:
		b(WEST+.22,EAVE+.54,end,.62,1.08,.05,"b6bab6")
	close("ArcadeMouth_")
	bold("汐見本通り",wall*Vector3(WEST-.17,EAVE+.98,RIDGE+.35),1.12,"262c33",facing(-1.),160.,9)

# 지붕이 끝나는 동쪽 입구. 안에서도 잘린 단면 대신 테두리와 살이 보이게 마감한다.
func east_mouth() -> void:
	mouth(EAST,1.)
	for z: float in [-1.7,RIDGE,2.4]:
		b(EAST-.06,(EAVE+roof_at(z))*.5,z,.06,roof_at(z)-EAVE,.07,FRAME)
	b(EAST-.06,EAVE+.12,(NORTH+SOUTH)*.5,.07,.08,SOUTH-NORTH,FRAME)
	b(EAST-.06,RIM-.05,(GLASS_N+GLASS_S)*.5,.07,.08,GLASS_S-GLASS_N,FRAME)
	# 처마와 양쪽 가게 사이로 드러나던 틈
	for side: float in [-1.,1.]:
		var z := NORTH if side<0 else SOUTH
		b(EAST,EAVE+.42,z+side*.20,.05,.86,.40,CLERESTORY)
	close("ArcadeEastEnd_")

# 멀리서도 읽히도록 같은 색 테두리로 획을 굵게 한다.
func bold(words: String,at: Vector3,metres: float,tint: String,angle: float,limit: float,weight: int) -> void:
	letter(words,at,metres,tint,angle,limit)
	var label := get_child(get_child_count()-1) as Label3D
	label.outline_size = weight
	label.outline_modulate = Color(tint)

# 길을 따라 서쪽(-1)이나 동쪽(1)을 보는 글자의 방향
func facing(side: float) -> float:
	return atan2(wall.basis.x.x*side,wall.basis.x.z*side)

# 육교 앞 네거리 위의 가로 안내판. 가운데에 둥근 시계(N277 서쪽)
func crossing() -> void:
	const X := -10.0
	const Y := 5.95
	for z: float in [-1.35,2.65]:
		b(X,Y,z,.10,.70,2.9,"29334f")
		for side: float in [-1.,1.]:
			b(X,Y+.34*side,z,.12,.03,2.9,"d5d7d2")
	for z: float in [-2.4,-.5,1.8,3.7]:
		b(X,Y+.52,z,.03,.40,.03,GREEN)
	b(X,Y+.72,.65,.06,.06,6.9,GREEN)
	var tubes := {}
	var saved := wall
	var hub := saved*Vector3(X,Y,.65)
	wall = Transform3D.IDENTITY
	tube(tubes,hub,.60,.17,"4d5653",PI/2,0.)
	tube(tubes,hub,.53,.19,"efeee6",PI/2,0.)
	finish_tubes(tubes,28)
	wall = saved
	# tube는 북쪽을 향해 눕는다. 길 방향으로 돌린다.
	for side: float in [-1.,1.]:
		b(X+side*.11,Y+.155,.6,.025,.31,.025,"2c302f")
		bar(Vector3(X+side*.11,Y,.6),Vector3(X+side*.11,Y+.10,.6+side*.20),.03,"2c302f")
	close("ArcadeCrossing_")
	for side: float in [-1.,1.]:
		var x := X+side*.065
		bold("山手小径 入口",wall*Vector3(x,Y,-1.35),.38,"f0efe6",facing(side),70.,9)
		bold("汐見本通り",wall*Vector3(x,Y,2.65),.42,"f0efe6",facing(side),70.,9)

# 천장에 매단 납작한 고리 장식(N265 동쪽, N233 동쪽)
func pendant() -> void:
	for x: float in [31.4,74.0]:
		hang_ring(x)

func hang_ring(X: float) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = .42
	ring.outer_radius = 1.05
	ring.rings = 40
	ring.ring_segments = 14
	ring.material = part_material("7f8481")
	var node := MeshInstance3D.new()
	node.name = "ArcadePendant"
	node.mesh = ring
	node.transform = Transform3D(Basis.from_scale(Vector3(1,.35,1)),wall*Vector3(X,7.6,RIDGE))
	add_child(node)
	for k in 4:
		var dir := Vector3(cos(k*PI/2),0,sin(k*PI/2))
		var high := roof_at(RIDGE+dir.z*.7)-7.65
		b(X+dir.x*.7,7.6+high*.5,RIDGE+dir.z*.7,.02,high,.02,"7d8783")
	close("ArcadePendant_")

# 육교 계단 앞을 덮는 물결 투명판과 갈색 뼈대(N290 북쪽)
func stair_cover() -> void:
	const A := -14.6
	const Z := -8.7
	const NEAR := Vector2(NORTH-.05,6.2)
	const FAR := Vector2(-7.9,5.55)
	var brown := "352b26"
	var pale := "9b8152"
	var run := Z-A
	# 골이 흐르는 쪽의 굵은 보 셋. 한쪽에 누런 각목이 덧붙어 있다.
	for t: float in [.0,.31,.66,1.]:
		var at := lerpf(A+.05,Z-.05,t)
		bar(Vector3(at,NEAR.y-.06,NEAR.x),Vector3(at,FAR.y-.06,FAR.x),.12,brown)
		if t>0. and t<1.:
			bar(Vector3(at+.10,NEAR.y+.005,NEAR.x),Vector3(at+.10,FAR.y+.005,FAR.x),.06,pale)
	for t: float in [.155,.48,.83]:
		var at := lerpf(A,Z,t)
		bar(Vector3(at,NEAR.y+.01,NEAR.x),Vector3(at,FAR.y+.01,FAR.x),.055,pale)
	for k in 6:
		var p := NEAR.lerp(FAR,k/5.)
		b((A+Z)*.5,p.y-.02,p.x,run,.065,.055,brown)
	# 칸마다 엇갈린 가는 쇠줄
	for pair: Array in [[0.,.31],[.31,.66],[.66,1.]]:
		for turned: bool in [false,true]:
			var a := lerpf(A+.05,Z-.05,pair[1] if turned else pair[0])
			var c := lerpf(A+.05,Z-.05,pair[0] if turned else pair[1])
			var p := NEAR.lerp(FAR,.04)
			var q := NEAR.lerp(FAR,.96)
			bar(Vector3(a,p.y-.10,p.x),Vector3(c,q.y-.10,q.x),.012,"1f1c1a")
	# 낮은 끝의 물받이와 앞끝 함석 띠
	b((A+Z)*.5,FAR.y-.05,FAR.x-.09,run+.1,.10,.11,"5b5148")
	b((A+Z)*.5,NEAR.y+.13,NEAR.x-.02,run,.14,.05,"5a4a3f")
	close("StairCover_")
	var tin := ShaderMaterial.new()
	tin.shader = preload("res://shaders/RibRoof.gdshader")
	tin.set_shader_parameter("size",Vector2(run,NEAR.distance_to(FAR)))
	tin.set_shader_parameter("grain",grain)
	sheet(NEAR+Vector2(0,.06),FAR+Vector2(0,.06),(A+Z)*.5,run,tin,"StairCoverSheet",false)
	sheet(NEAR+Vector2(0,.06),FAR+Vector2(0,.06),(A+Z)*.5,run,tin,"StairCoverSheet",true)

func glass_material(tint: Color,glow: float) -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = tint
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .55
	if glow>0.:
		glass.emission_enabled = true
		glass.emission = Color(.84,.88,.87)
		glass.emission_energy_multiplier = glow
	return glass

# 두 점 사이 판 하나. under면 아래에서만, 아니면 위에서만 보인다.
func sheet(from: Vector2,to: Vector2,x: float,run: float,material: Material,title: String,under: bool) -> void:
	var d := to-from
	var c := (from+to)*.5
	var plane := PlaneMesh.new()
	plane.size = Vector2(run,d.length())
	plane.material = material
	var turn := Basis(Vector3.RIGHT,-atan2(d.y,d.x))
	if (turn.y.y>0)==under:
		turn = turn*Basis(Vector3.RIGHT,PI)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = plane
	node.transform = Transform3D(wall.basis*turn,wall*Vector3(x,c.y,c.x))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if under:
		return
	# 뿌연 유리는 직사광을 흩뜨린다. 반투명 재질은 그림자를 만들지 않으므로 그림자만 내는 판을 둔다.
	var shade := PlaneMesh.new()
	shade.size = plane.size
	var solid := StandardMaterial3D.new()
	solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material = solid
	var veil := MeshInstance3D.new()
	veil.name = title+"Shade"
	veil.mesh = shade
	veil.transform = node.transform
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(veil)

func panes(x: float,run: float) -> void:
	var inside := HareLook.pane(grain)
	var outside := glass_material(Color(.60,.65,.64,.86),0.)
	for pair: Array in [[Vector2(GLASS_N,RIM+.03),Vector2(RIDGE,CROWN+.02)],[Vector2(RIDGE,CROWN+.02),Vector2(GLASS_S,RIM+.03)]]:
		sheet(pair[0],pair[1],x,run,inside,"ArcadeGlass",true)
		sheet(pair[0],pair[1],x,run,outside,"ArcadeGlassTop",false)

# 경사 천장 가운데 두 줄. 등은 1.2 m 길이로 끊어 단다.
func tubes_of_light(west: float,run: float) -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("8a7a60")
	glow.emission_enabled = true
	glow.emission = Color("ffbe68")
	# 화면에서 하얗게 타지 않고 전구 빛깔이 남는 밝기
	glow.emission_energy_multiplier = 2.3
	var rod := BoxMesh.new()
	rod.size = Vector3(1.26,.034,.040)
	rod.material = glow
	var rods := MultiMesh.new()
	rods.transform_format = MultiMesh.TRANSFORM_3D
	rods.mesh = rod
	var count := roundi(run/2.)
	rods.instance_count = count*2
	for i in count:
		var at := west+(i+.5)*run/count
		for k in 2:
			var z := lerpf(NORTH,GLASS_N,.55)+.06 if k==0 else lerpf(SOUTH,GLASS_S,.55)-.06
			rods.set_instance_transform(i*2+k,wall*Transform3D(Basis(Vector3.RIGHT,-.865 if k==0 else .865),Vector3(at,lerpf(EAVE,RIM,.55)-.07,z)))
	var node := MultiMeshInstance3D.new()
	node.name = "ArcadeTubes"
	node.multimesh = rods
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func lights() -> void:
	const COUNT := 13
	for i in COUNT:
		var lamp := OmniLight3D.new()
		var at := lerpf(WEST,EAST,(i+.5)/COUNT)
		turn_at(at)
		lamp.position = wall*Vector3(at,EAVE+.1,RIDGE)
		lamp.light_color = Color("ffe3bd")
		# 천창으로 드는 낮빛은 하늘빛 지도(SkyMap.gd)가 맡는다. 여기서는 형광등 몫만 비춘다.
		lamp.light_energy = 1.
		lamp.omni_attenuation = .7
		lamp.omni_range = 11.
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45.
		lamp.distance_fade_length = 15.
		add_child(lamp)

func columns(height: Callable) -> void:
	var saved := wall
	var tubes := {}
	var spots := []
	for s: float in SOUTH_POSTS:
		# 찻집 어귀의 기둥은 흰 벽기둥보다 길 쪽에 선다(N269 H180).
		spots.append(Vector3(s,0,SOUTH-(.52 if is_equal_approx(s,8.7) else 0.)))
	for s: float in NORTH_POSTS:
		spots.append(Vector3(s,0,NORTH-.05))
	for spot: Vector3 in spots:
		var p := saved*spot
		var y := level(Vector2(p.x,p.z),height,{})
		if not is_finite(y):
			push_error("[town] 아케이드 기둥 자리의 바닥 높이 없음 "+str(p))
			continue
		p.y = y
		feet.append(p)
		column(tubes,p,saved.origin.y+maxf(EAVE,roof_at(spot.z)-.04)-y,saved.basis.z*(-1. if spot.z>0 else 1.))
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	close("ArcadePosts_")
	wall = saved
