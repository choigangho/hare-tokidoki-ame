extends "res://world/buildings/Shop.gd"
## 창고 뒤 옛길과 해안도로 사이. 남쪽 조선소의 크레인을 향해 길을 비워 둔다.
const PATH := [Vector2(187.53,-4.18),Vector2(187.91,-2.51),Vector2(188.28,-.83),
	Vector2(188.94,.89),Vector2(189.86,2.51),Vector2(190.65,4.11),Vector2(191.34,6.02),
	Vector2(191.65,7.74),Vector2(192.03,9.87),Vector2(192.26,11.95)]
const RACK := [Vector2(186.61,-1.34),Vector2(187.91,2.23),Vector2(189.45,5.95)]
const WOOD := "79563e"
const LINE := "b29e72"
const IRON := "5f6965"
const RED := "d36236"
const SEAT := Vector3(195.45,2.74,20.75)
const FRAME := Basis(Vector3.UP,.23)
const REST := SEAT+FRAME.z*.09+Vector3.UP*1.25
const VIEW := REST+Vector3(8.6,-.6,18.)
# 벤치 옆에서 아침 시장으로. 녹나무 앞에서 얼음 가게 쪽 길이 합류한다.
const MEADOW := [Vector2(193.78,19.6),Vector2(195.5,18.5),Vector2(198,17.65),Vector2(201.22,15.42),
	Vector2(204,15.16),Vector2(208,16.3),Vector2(211.4,16.5),Vector2(214.1,15.91),
	Vector2(217.3,14.83),Vector2(220.5,13.1),Vector2(224,12),Vector2(227.9,11.62),
	Vector2(230.29,11.22),Vector2(232.26,11.27),Vector2(235.6,9.77),Vector2(238.6,8),
	Vector2(242.17,7.21)]
const ICE_PATH := [Vector2(211.04,5.04),Vector2(211.51,7.72),Vector2(211.45,9.1),Vector2(210.77,11.68),
	Vector2(210.73,14.32),Vector2(211.4,16.5)]
const EDGE := [Vector2(189,26),Vector2(208.8,18.98),Vector2(210.65,20.82),Vector2(212.48,21.37),
	Vector2(217.37,19.87),Vector2(222.43,18.01),Vector2(226.1,17.14),Vector2(232.15,15.97),
	Vector2(237.48,15.59),Vector2(240.86,15.6),Vector2(243.27,13.84)]
var pipes := {}

static func by_seat(eye: Vector3) -> bool:
	var p := (eye-SEAT)*FRAME
	return absf(p.x)<1. and absf(p.y-1.56)<.35 and p.z>.41 and p.z<1.28

func rest_stop(walker: HareWalk) -> void:
	for side: float in [-.71,.71]:
		var foot := SEAT+FRAME.x*side
		for z: float in [-.17,.17]:
			tube(pipes,foot+FRAME.z*z+Vector3.UP*.135,.036,.5,IRON)
		piece(foot+Vector3.UP*.384,Vector3(.08,.054,.49),IRON,FRAME)
		span(foot-FRAME.z*.17+Vector3.UP*.36,foot-FRAME.z*.29+Vector3.UP*.87,.052,.048,IRON)
	for i in 5:
		piece(SEAT+FRAME*Vector3(0,.438,(i-2)*.1),Vector3(1.9,.054,.09),WOOD,FRAME)
		walker.pots.append(SEAT+FRAME.x*(i-2)*.4)
	for i in 3:
		piece(SEAT+FRAME*Vector3(0,.603+i*.113,-.19-i*.026),Vector3(1.9,.097,.043),WOOD,FRAME.rotated(FRAME.x,-.23))
	# 바닷가 도로 위 낮은 목책. 앉은 시선 아래로 수평선을 남긴다.
	walker.net_edge = PackedVector2Array(EDGE)
	var previous := Vector3.ZERO
	for k in range(1,EDGE.size()):
		var a: Vector2 = EDGE[k-1]
		var b: Vector2 = EDGE[k]
		var count := ceili(a.distance_to(b)/1.76)
		for i in range(0 if k==1 else 1,count+1):
			var p := a.lerp(b,float(i)/count)
			var base := Vector3(p.x,walker.grid_height(p),p.y)
			tube(pipes,base+Vector3.UP*.239,.055,.89,WOOD)
			if i>0:
				span(previous+Vector3.UP*.563,base+Vector3.UP*.563,.072,.086,WOOD)
			previous = base

func part_material(tint: String) -> Material:
	if tint==WOOD:
		return joinery(tint)
	return super.part_material(tint)

func build(walker: HareWalk,wood: Texture2D,soil: ShaderMaterial) -> void:
	timber = wood
	soil.set_shader_parameter("net_path",PackedVector2Array(PATH))
	soil.set_shader_parameter("meadow",PackedVector2Array(MEADOW))
	soil.set_shader_parameter("ice_path",PackedVector2Array(ICE_PATH))
	var ends := PackedVector3Array()
	for i in RACK.size():
		var at: Vector2 = RACK[i]
		var base := Vector3(at.x,walker.grid_height(at),at.y)
		var h := 1.82 if i!=1 else 2.014
		var top := base+Vector3.UP*h
		ends.append(top)
		tube(pipes,base+Vector3.UP*(h*.5-.06),.061,h+.52,WOOD)
		tube(pipes,base,.136,.394,"918b7e")
		tube(pipes,top+Vector3.UP*.185,.066,.036,IRON)
		for j in 5:
			tube(pipes,top+Vector3.UP*(j-2)*.017,.072,.015,LINE)
		if i>0:
			net(ends[i-1],top,i)
	chandlery()
	gear()
	rest_stop(walker)
	grass(walker)
	finish_parts()
	finish_tubes(pipes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 58.
		node.visibility_range_end_margin = 6.

# 골을 따라 폭이 줄어드는 그물. 윗줄은 기둥에 고정되고 아랫자락만 바람에 흔들린다.
func knot(a: Vector3,b: Vector3,u: float,v: float,index: int) -> Vector3:
	var width := a.distance_to(b)
	var axis := a.direction_to(b)
	var wave := sin(u*TAU*5.+v*.7)+.46*sin(u*TAU*9.-v*.92)
	var drop := (1.38 if index==1 else 1.074)+.075*wave+.092*cos(u*8.+index)
	var p := a.lerp(b,u)+Vector3.DOWN*(.67*u*(1.-u)+v*drop)
	p += axis.cross(Vector3.UP)*(.044*wave+.11*sin(PI*v))*v
	return p+axis*(.5-u)*width*.114*v

func net(a: Vector3,b: Vector3,index: int) -> void:
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dye := Color("2e6366" if index==1 else "55776b")
	# 두 개의 대각선 실을 띠로 엮는다. 매듭 위치는 같은 격자를 사용한다.
	const COLS := 64
	const ROWS := 23
	var side := a.direction_to(b).cross(Vector3.UP)
	for i in range(2,COLS-1):
		var u := float(i)/COLS
		for j in ROWS:
			var v := float(j)/ROWS
			var p := knot(a,b,u,v,index)
			for k: int in [-1,1]:
				if i+k<2 or i+k>COLS-2 or (i+j)%2!=0:
					continue
				var q := knot(a,b,float(i+k)/COLS,float(j+1)/ROWS,index)
				var offset := p.direction_to(q).cross(side).normalized()*.0037
				var color := dye.lightened(.065*(1.+sin(i*.49+j*.24))).srgb_to_linear()
				for n: int in [0,1,2,1,3,2]:
					var t := v if n<2 else float(j+1)/ROWS
					fabric.set_uv(Vector2(.123*t*t,0.))
					fabric.set_color(color)
					fabric.add_vertex((p if n<2 else q)+offset*(1. if n%2 else -1.))
	fabric.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Petals.gdshader")
	fabric.set_material(mat)
	var panel := MeshInstance3D.new()
	panel.mesh = fabric.commit()
	add_child(panel)
	for i in 32:
		var p := knot(a,b,float(i)/32.,0.,index)
		var q := knot(a,b,float(i+1)/32.,0.,index)
		span(p,q,.019,.019,LINE)
		if i%4==2:
			var buoy := MeshInstance3D.new()
			var shell := SphereMesh.new()
			shell.radius = .055
			shell.height = .153
			shell.radial_segments = 10
			shell.rings = 5
			shell.material = part_material(RED if (i+index)%8<5 else PAPER)
			buoy.mesh = shell
			buoy.position = p
			buoy.basis = Basis(Quaternion(Vector3.UP,p.direction_to(q)))
			add_child(buoy)

# B2449의 바다 쪽 창. 맨 윗단 폭이 30cm라 견본은 모두 벽에 건다.
const SHOP := Vector3(195.81,3.05,7.93)
const TURN := .35458
const WALL := Basis(Vector3.UP,TURN)
const SEA := "285459"

func front(x: float,y: float,z: float) -> Vector3:
	return SHOP+WALL*Vector3(x,y,z)

func chandlery() -> void:
	load_type()
	# 접힌 천 끝과 차양 양쪽의 버팀쇠.
	for x: float in [.22,3.98]:
		span(front(x,2.24,.0),front(x,2.47,.88),.029,.029,IRON)
		span(front(x,2.81,.0),front(x,2.47,.88),.033,.033,IRON)
	for i in 12:
		var x := .175+.35*i
		var tint := SEA if i%4!=0 else PAPER
		piece(front(x,2.65,.462),Vector3(.351,.028,.975),tint,WALL*Basis(Vector3.RIGHT,.373))
		piece(front(x,2.39,.909),Vector3(.35,.167,.021),tint,WALL)
	# 양면 돌출 간판은 골목과 시장 양쪽에서 읽힌다.
	for y: float in [2.79,3.42]:
		piece(front(.083,y,.62),Vector3(.05,.052,1.24),IRON,WALL)
	piece(front(.083,3.105,.851),Vector3(.122,.596,.746),SEA,WALL)
	for side: float in [-1.,1.]:
		letter("漁具",front(.083+side*.064,3.16,.851),.249,PAPER,TURN+side*PI*.5,40.)
		piece(front(.083+side*.064,2.946,.851),Vector3(.008,.029,.54),RED,WALL)
	for x: float in [5.,6.24]:
		piece(front(x,2.59,.133),Vector3(.074,.186,.276),WOOD,WALL)
	letter("潮 風 網 店",front(5.62,2.596,.352),.196,PAPER,TURN,39.)
	piece(front(5.62,2.59,.304),Vector3(1.63,.344,.084),WOOD,WALL)
	# 창 아래 판벽과 견본 걸이.
	for i in 26:
		piece(front(.345+i*.14,.802,.106),Vector3(.135,.694,.038),WOOD,WALL)
	for y: float in [.48,1.155,2.104]:
		piece(front(2.096,y,.153),Vector3(3.752,.053,.065),WOOD,WALL)
	for x: float in [.29,1.19,2.09,2.99,3.89]:
		piece(front(x,1.687,.082),Vector3(.04,1.072,.136),WOOD,WALL)
	for i in 4:
		var x := .74+i*.9
		piece(front(x,2.097,.215),Vector3(.034,.035,.161),IRON,WALL)
		if i==2:
			continue
		var cord := TorusMesh.new()
		var radius := .205+.037*i
		cord.inner_radius = radius-.013
		cord.outer_radius = radius+.013
		cord.rings = 36
		cord.ring_segments = 7
		cord.material = part_material([LINE,SEA,LINE,PAPER][i])
		var coils := MultiMesh.new()
		coils.transform_format = MultiMesh.TRANSFORM_3D
		coils.mesh = cord
		coils.instance_count = 8
		for j in 8:
			var scale_y := 1.09+.028*(j%3)
			var center := front(x+.009*sin(j*2.),2.067-radius*scale_y,.202+j*.012)
			var axes := WALL*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(1.+.042*cos(j),1.,scale_y))
			coils.set_instance_transform(j,Transform3D(axes,center))
		var bundle := MultiMeshInstance3D.new()
		bundle.multimesh = coils
		add_child(bundle)
		piece(front(x,2.067,.241),Vector3(.058,.055,.137),RED,WALL)
	# 찌를 꿴 세 줄. 위아래로 줄이 이어져 보이게 한다.
	for i in 3:
		var x := 2.54+(i-1)*.17
		piece(front(x,1.664,.211),Vector3(.009,.881,.009),LINE,WALL)
		for j in 5:
			var at := front(x,1.97-.159*j-.024*i,.211)
			tube(pipes,at,.05,.119,RED if (i+j)%3 else PAPER)
			tube(pipes,at+Vector3.UP*.026,.051,.017,SEA)

# 그물길 쪽 폭 1m 석축. 바닷가 정면과 약간 다른 실제 벽 방향을 따른다.
const SIDE := Basis(Vector3.UP,-1.2074)
const BASE := Vector3(191.25,3.05,-4.06)
const BLUE := "397b90"

func gear() -> void:
	for x: float in [2.87,5.86]:
		var post := BASE+SIDE*Vector3(x,0,.084)
		piece(post+Vector3.UP*.71,Vector3(.064,1.44,.087),WOOD,SIDE)
		for height: float in [.33,1.32]:
			piece(post+SIDE*Vector3(0,height,-.062),Vector3(.084,.069,.078),IRON,SIDE)
		for y: float in [.48,.82,1.16]:
			piece(post+SIDE*Vector3(0,y,.103),Vector3(.046,.05,.31),IRON,SIDE)
			piece(post+SIDE*Vector3(0,y+.06,.246),Vector3(.046,.158,.035),IRON,SIDE)
	for i in 6:
		var y := .54+.34*floorf(i*.5)
		var z := .19+.082*(i%2)
		var left := 1.62+.24*sin(i*2.5)
		var right := 6.73+.42*cos(i*4.1)
		var tint := LINE if i%3 else WOOD
		span(BASE+SIDE*Vector3(left,y,z),BASE+SIDE*Vector3(right,y,z),.061,.066,tint)
		for j in 11:
			piece(BASE+SIDE*Vector3(left+.09+j*.405,y,z),Vector3(.018,.071,.073),WOOD,SIDE)
	for i in 4:
		var at := BASE+SIDE*Vector3([3.29,4.09,8.14,8.98][i],0,.563)
		var axes := SIDE*Basis(Vector3.UP,.09*sin(1.+i*3.7))
		for j: int in [2,1,4,3][i]:
			var p := at+Vector3.UP*(.237*j)
			var tint := BLUE if i+j!=3 else PAPER
			piece(p+Vector3.UP*.014,Vector3(.684,.034,.448),tint,axes)
			for side: float in [-1.,1.]:
				piece(p+axes*Vector3(0,.08,side*.214),Vector3(.686,.132,.021),tint,axes)
				piece(p+axes*Vector3(0,.217,side*.214),Vector3(.709,.04,.044),tint,axes)
				piece(p+axes*Vector3(side*.334,.117,0),Vector3(.021,.23,.436),tint,axes)
				for rib in 9:
					piece(p+axes*Vector3((rib-4)*.079,.121,side*.224),Vector3(.019,.222,.021),tint,axes)

func grass(walker: HareWalk) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2429126
	var roots: Array[Transform3D] = []
	for i in range(1,PATH.size()-1):
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i+1]
		var normal := a.direction_to(b).rotated(PI/2)
		for j in 16:
			var p := a.lerp(b,rng.randf())+normal*rng.randf_range(1.02,2.)*(1. if j%2 else -1.)
			var h := walker.grid_height(p)
			if not is_finite(h) or p.y>9.4 or sin(3.*p.x+p.y*1.7)<-.55:
				continue
			roots.append(Transform3D(Basis(Vector3.UP,j*1.41)*rng.randf_range(.39,1.14),Vector3(p.x,h-.039,p.y)))
	# 목책을 따라 풀이 듬성듬성 길게 남은 자리.
	for k in range(1,EDGE.size()):
		var edge: Vector2 = EDGE[k]-EDGE[k-1]
		var inward := edge.normalized().rotated(-PI/2)
		for i in ceili(1.9*edge.length()):
			var at: Vector2 = EDGE[k-1]+edge*rng.randf()
			if sin(at.x*1.8)+cos(at.y*4.1)<-.41:
				continue
			for j in 8:
				var p := at+edge.normalized()*rng.randf_range(-.44,.44)+inward*rng.randf_range(-.28,.66)
				var h := walker.grid_height(p)
				if is_finite(h):
					roots.append(Transform3D(Basis(Vector3.UP,j*1.7)*rng.randf_range(.54,1.45),Vector3(p.x,h-.045,p.y)))
	# 나무 그늘 사이로 조금씩 남은 풀. 발길이 닿는 가운데는 비운다.
	for i in range(1,MEADOW.size()):
		var a: Vector2 = MEADOW[i-1]
		var b: Vector2 = MEADOW[i]
		var inward := a.direction_to(b).rotated(PI/2)
		for j in 13:
			var at := a.lerp(b,rng.randf())
			if absf(at.x-211.4)<1.4 or sin(1.9*at.x+.32*at.y)<.34:
				continue
			var p := at+inward*rng.randf_range(.88,1.62)*(1. if j%2 else -1.)
			var h := walker.grid_height(p)
			if is_finite(h):
				roots.append(Transform3D(Basis(Vector3.UP,j*2.4)*rng.randf_range(.43,.83),Vector3(p.x,h-.047,p.y)))
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = HareBorder.new().build(false,false)
	group.instance_count = roots.size()
	for i in roots.size():
		group.set_instance_transform(i,roots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = group
	add_child(node)
