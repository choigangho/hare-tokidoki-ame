extends RefCounted
## 학교 위 세 갈래. 자리는 N060·061·062·057 사진 네 벌을 함께 풀어 얻었다(tools/world/lookout_fork.py).
const LAMP := Vector3(161.5,41.04,-205.3)
const POST := Vector3(160.47,41.04,-207.6)
const BOARD := Vector3(158.05,41.55,-206.38)
## 참 북쪽을 두르는 둥근 턱. 돌계단 어귀에서 끝나고, 그다음은 바위 옆선이다. [동서, 남북]
const CURB := [Vector2(162.14,204.75),Vector2(162.13,205.25),Vector2(162.0,205.75),Vector2(161.76,206.2),Vector2(161.4,206.6),Vector2(160.95,206.92),Vector2(160.45,207.17),Vector2(159.95,207.36),Vector2(159.58,207.48)]
const ROCK_SIDE := [Vector2(159.5,207.95),Vector2(159.48,208.4),Vector2(159.46,208.9),Vector2(159.5,209.4),Vector2(159.62,210.6)]

const LOFT := Vector3(157.3,42.44,-200.95)
const LOFT_TURN := -.94
const LOFT_LEAN := .42

static func build(hill: HareHill) -> void:
	hill.wall_boundary(PackedVector3Array([BOARD,Vector3(158.45,41.04,-206.55),Vector3(158.28,41.04,-207.05)]))
	var ring := PackedVector3Array()
	for p: Vector2 in CURB+ROCK_SIDE:
		ring.append(Vector3(p.x,41.2,-p.y))
	hill.wall_boundary(ring)
	var foot := PackedVector3Array()
	for k in 7:
		foot.append(LAMP+Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*.16)
	hill.wall_boundary(foot)
	if DisplayServer.get_name()=="headless":
		return
	var parts := {}
	hill.tube(parts,POST+Vector3.UP*3.6,.118,10.74,"868e94")
	for h: float in [3.8,4.04,5.2,5.6]:
		hill.tube(parts,POST+Vector3.UP*h,.124,.030,"7d8184")
	# N060 동쪽 지붕 너머 학교 쪽으로 내려가는 한 가닥. 양쪽 기둥 끝에서 받아
	# 중간 기둥 없이도 아래 기와의 가장 높은 모서리를 피한다.
	var top := POST+Vector3.UP*8.86
	var end := preload("res://world/districts/school/SchoolLine.gd").POSTS[3]+Vector3.UP*8.83
	hill.tube(parts,top,.13,.064,"575855")
	hill.tube(parts,end,.178,.064,"575855")
	hill.finish_tubes(parts,18)
	hill.span(POST+Vector3.UP*5.0,POST+Vector3(-.30,5.34,.12),.07,.05,"8d8a5c")
	cable(hill,top,end,.25)
	loft(hill)
	stair_gable(hill)

static func net(hill: HareHill,source: PackedVector3Array) -> void:
	hill.wall_boundary(source)
	# 턱과 철망은 LookoutStair.gd net_run이 이 선을 따라 세운다.
	hill.view_net = source

static func cable(hill: HareHill,a: Vector3,b: Vector3,drop: float) -> void:
	var last := a
	for j in range(1,13):
		var t := j/12.
		var point := a.lerp(b,t)-Vector3.UP*(4.*drop*t*(1.-t))
		hill.span(last,point,.021,.021,"373536")
		last = point

# 사진에서 참을 따라 내려온 물길이 꺾여 계단 아래 덮개와 만난다.
static func gutter(hill: HareHill,path: PackedVector3Array) -> void:
	hill.wall_boundary(path)
	if DisplayServer.get_name()=="headless":
		return
	# 턱과 바닥은 LookoutStair.gd drain이 그린다.
	hill.view_drain = path
	# 덮개는 맨 아래 디딤판과 나란히 놓아 챌판을 가로지르지 않는다.
	var frame := Basis(Vector3.UP,-1.155)
	var center := Vector3(159.5,41.070,-205.25)
	hill.piece(center,Vector3(1.6,.009,.205),"353a3b",frame)
	for i in 40:
		hill.piece(center+frame.x*(i-19.5)*.039+Vector3.UP*.007,Vector3(.014,.009,.2),"758184",frame)
	for i: float in [-.098,.098]:
		hill.piece(center+frame.z*i+Vector3.UP*.006,Vector3(1.61,.014,.014),"6e7674",frame)

# N062·061에서 기와 사이로 보이는 좁은 윗방. 낮은 쪽 처마는 비탈을 향한다.
static func loft(hill: HareHill) -> void:
	var center: Vector3 = LOFT
	var turn := Basis(Vector3.UP,LOFT_TURN)
	var slope := turn*Basis(Vector3.RIGHT,-LOFT_LEAN)
	var wood := ["1f1d1d","272423","2c2826","1b1a1a","232121"]
	hill.piece(center+Vector3.DOWN*1.56,Vector3(1.75,2.30,1.36),"382f2c",turn)
	for i in 17:
		var offset := turn*Vector3((i-8)*.103,-1.57,-.695)
		hill.piece(center+offset,Vector3(.102,2.29,.042),wood[(i*7)%5],turn)
	for side: float in [-1.,1.]:
		for j in 7:
			var z := (j-3.)*.200
			var height := 2.66+z*.44
			hill.piece(center+turn*Vector3(.885*side,height*.5-2.8,z),Vector3(.044,height,.20),wood[j%5],turn)
		hill.piece(center+turn*Vector3(.89*side,-1.58,-.74),Vector3(.068,2.26,.067),"786454",turn)
	hill.piece(center,Vector3(2.05,.062,1.86),"602a26",slope)
	hill.piece(center+slope*Vector3(0,-.048,-.91),Vector3(2.0,.068,.05),"533b31",slope)

	# 빗물받이에서 꺾여 널벽을 타고 내려오는 관과 비탈 쪽 짧은 덧지붕.
	var elbow := center+turn*Vector3(-.77,-.62,-.79)
	hill.span(center+slope*Vector3(-.95,-.06,-.91),elbow,.047,.047,"979b94")
	hill.piece(elbow+Vector3.DOWN*.96,Vector3(.052,1.926,.052),"959b97")
	for h: float in [.13,1.18]:
		hill.piece(elbow+Vector3.DOWN*h,Vector3(.071,.04,.14),"493e36",turn)
	hill.piece(center+turn*Vector3(0,-2.28,-.732),Vector3(1.77,.59,.054),"855953",turn)
	var lean := turn*Basis(Vector3.BACK,.21)
	hill.piece(center+turn*Vector3(-1.45,-.75,.23),Vector3(1.12,.055,1.6),"554b43",lean)
	for z: float in [-.36,.88]:
		hill.span(center+turn*Vector3(-.91,-1.46,z),center+turn*Vector3(-1.83,-.88,z),.062,.063,"483b32")

# B1970. 계단과 맞닿은 쪽은 기존 처마 안에 박공을 넣고 아래층 창에만 차양을 단다.
static func gable_wall() -> Transform3D:
	var along := Vector3(5.63,0,8.54).normalized()
	return Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(160.26,39.84,-202.23))

static func gable_face() -> Transform3D:
	return gable_wall().translated_local(Vector3(2.58,1.165,-.44))

static func stair_gable(hill: HareHill) -> void:
	var wall := gable_wall()
	var frame := wall.basis
	var face := gable_face()
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiles := preload("res://world/districts/west/LookoutBend.gd").tiles()
	tiles.albedo_color = Color("adbac7")
	roof.set_material(tiles)
	for side: float in [-1.,1.]:
		var last := Vector3.ZERO
		for k in range(1,9):
			var t := k/8.
			var tip := Vector3(side*2.16*t,-1.29*t+.18*t*t,0)
			for v: Vector3 in [last,tip,tip+Vector3.BACK*3.1,last,tip+Vector3.BACK*3.1,last+Vector3.BACK*3.1]:
				roof.set_normal(frame*Vector3(side*(.60-.167*absf(v.x)/2.16),1,0).normalized())
				roof.set_uv(Vector2(v.z*.68,absf(v.x)*.78))
				roof.add_vertex(face*v)
			hill.span(face*last,face*tip,.14,.13,"37383c")
			hill.span(face*(last+Vector3.DOWN*.116),face*(tip+Vector3.DOWN*.116),.095,.107,"715848")
			var soffit := Vector3(-side*.12,-.20,.21)
			hill.span(face*(last+soffit),face*(tip+soffit),.36,.365,"453833")
			last = tip
		hill.span(face*last,face*(last+Vector3.BACK*.89),.094,.098,"393934")
	roof.generate_tangents()
	var cover := MeshInstance3D.new()
	cover.mesh = roof.commit()
	hill.add_child(cover)
	for i in 11:
		var drop := .135+i*.123
		hill.piece(face*Vector3(0,-drop,.22),Vector3(minf(3.86,(drop-.1)*3.12),.127,.10),"4b4038" if i%2 else "534639",frame)
	for i in 3:
		hill.piece(face*Vector3(0,.025+.068*i,1.53),Vector3(.24-.044*i,.08,3.24),"3e4144",frame)
	hill.piece(face*Vector3(0,.056,-.084),Vector3(.255,.28,.07),"33353a",frame)
	var lean := frame*Basis(Vector3.RIGHT,-.46)
	for i in range(-1,4):
		var x := 5.27+i*.71
		hill.piece(wall*Vector3(x,-.728,-.466),Vector3(.708,.043,1.08),"843d36" if i%3 else "7a3531",lean)
		hill.piece(wall*Vector3(x,-.765,-.466),Vector3(.712,.024,1.09),"2f2825",lean)
		hill.piece(wall*Vector3(x-.35,-.702,-.466),Vector3(.022,.029,1.085),"652f28",lean)
		if i==-1 or i==3:
			hill.span(wall*Vector3(x,-.32,0),wall*Vector3(x,-.903,-.88),.025,.025,"493b36")
