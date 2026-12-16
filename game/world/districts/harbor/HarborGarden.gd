extends "res://world/buildings/Structure.gd"
## 헌책방 골목이 해안도로와 만나는 수국밭. 좌표는 바닷길 중심선의 높이를 따른다.
const TREES := [["kusu",277.92,2.12,-26.0,1.06,1.7],["kaki",270.35,2.03,-24.36,.66,2.3]]
const EDGE := [Vector3(275.97,2.10,-21.98),Vector3(275.69,2.11,-22.95),
	Vector3(274.99,2.14,-25.87),Vector3(274.52,2.17,-27.83),Vector3(274.06,2.21,-29.78)]
const TONES := ["8f8877","99917e","817f72","a69e8b"]

const ORIGIN := Vector3(272.534,3.05,-30.589)
const SIDE := Vector3(.98,0,-.2)
const FACE := Vector3(.2,0,.98)
const RISE := .1973
const RUN := .27
const RAIL_A := ORIGIN+SIDE*.109-FACE*.059
const RAIL_B := RAIL_A+Vector3(.98,0,-.2)*.81-Vector3.UP*.592
const RAIL_BACK := RAIL_A-Vector3(.98,0,-.2)*.92

static func blocked(at: Vector2) -> bool:
	if at.x<271.3 or at.x>273.8 or at.y< -31.18 or at.y> -30.1:
		return false
	var first := Vector2(RAIL_BACK.x,RAIL_BACK.z)
	var last := Vector2(RAIL_B.x,RAIL_B.z)
	return Geometry2D.get_closest_point_to_segment(at,first,last).distance_squared_to(at)<.25*.25

var concrete: Texture2D

static func floor_at(at: Vector2,ground: float) -> float:
	var d := at-Vector2(ORIGIN.x,ORIGIN.z)
	if d.length_squared()>2.7:
		return ground
	var along := d.dot(Vector2(SIDE.x,SIDE.z))
	var across := d.dot(Vector2(FACE.x,FACE.z))
	if across<-.9 or across>0. or along<0. or along>4.*RUN:
		return ground
	return ORIGIN.y+.008-minf(3.,floor(along/RUN))*RISE

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if concrete and tint in ["817f72","b3ac9e","686359"]:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.31,1.31,1.31)
	if tint=="f6d599":
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .46
	return mat

func build(stone: Texture2D) -> void:
	concrete = stone
	for side: int in [-1,1]:
		var shift := Vector3(.973,0,-.231)*side*1.48
		var near_end: Vector3 = EDGE[0]+shift
		if side<0:
			near_end += Vector3(.20,-.008,.60)
		else:
			near_end += Vector3(-.055,.002,-.23)
		var prev := near_end
		for i in range(1,EDGE.size()):
			var next: Vector3 = EDGE[i]+shift
			border(prev,next,i)
			prev = next
		if side<0:
			border(prev,Vector3(272.34,2.23,-30.57),5)
		else:
			border(prev,Vector3(274.43,2.306,-34.55),5)
		var turn := Vector3(.866,0,-.5)*side
		border(near_end,near_end+turn*(4.2 if side<0 else 2.4),0)
	porch()
	lane_window()
	finish_parts()

func porch() -> void:
	# B2568 바다 쪽 현관의 기존 네 단. 손잡이가 마지막 단에서 보행로 쪽으로 나오지 않게 한다.
	var side := SIDE
	var face := FACE
	var frame := Basis(side,Vector3.UP,face)
	# 돌담의 삼각 면보다 양쪽 2cm씩 내밀어 밑동을 감싼다.
	for i in range(4):
		var start := -.184 if i==0 else RUN*i
		var end := RUN*(i+1)
		var top := ORIGIN+side*((start+end)*.5)-face*.45
		top.y += .008-RISE*i
		var depth := top.y-1.94
		piece(top-Vector3.UP*(depth+.046)*.5,Vector3(end-start+.004,depth-.046,.94),"817f72",frame)
		piece(top-Vector3.UP*.029,Vector3(end-start+.009,.058,.958),"b3ac9e",frame)
		for inset: float in [.04,.059,.078]:
			piece(top+side*((end-start)*.5-inset)+Vector3.UP*.001,Vector3(.006,.002,.851),"686359",frame)
	doorway(frame)
	var paint := "48635e"
	for point: Vector3 in [RAIL_BACK,RAIL_A,RAIL_B]:
		piece(point+Vector3.UP*.424,Vector3(.043,.855,.043),paint,frame)
		piece(point+Vector3.UP*.017,Vector3(.092,.035,.092),"79766b",frame)
	for h: float in [.42,.854]:
		var lift := Vector3.UP*h
		span(RAIL_BACK+lift,RAIL_A+lift,.045,.045,paint)
		span(RAIL_A+lift,RAIL_B+lift,.045,.045,paint)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for j in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = RAIL_BACK+side*(.19+.33*j)-face*.16
		pot.scale = Vector3.ONE*(.49 if j!=1 else .62)
		pot.rotation.y = j*1.8
		add_child(pot)

func doorway(frame: Basis) -> void:
	# 현관 위에 겹친 기존 창 오른쪽을 널벽으로 막고 왼쪽 창만 남긴다.
	var wall := ORIGIN-FACE*.92
	var timber := "674637"
	var trim := "48372e"
	for i in range(17):
		var at := wall+SIDE*(-3.045+.145*i)+FACE*.113
		piece(at+Vector3.UP*2.33,Vector3(.141,.554,.068),timber,frame)
		if i<3 or i>=14:
			piece(at+Vector3.UP*1.024,Vector3(.141,2.048,.068),timber,frame)
	for x: float in [-3.126,-2.675,-1.071,-.658]:
		piece(wall+SIDE*x+Vector3.UP*1.303+FACE*.16,Vector3(.064,2.61,.062),trim,frame)
	for y: float in [2.048,2.616]:
		piece(wall-SIDE*1.894+Vector3.UP*y+FACE*.158,Vector3(2.54,.082,.08),trim,frame)
	var awning := wall-SIDE*1.89+Vector3.UP*2.36+FACE*.558
	var slope := frame*Basis(Vector3.RIGHT,.145)
	piece(awning,Vector3(2.66,.073,.952),"415954",slope)
	piece(awning+slope*Vector3(0,-.052,.462),Vector3(2.68,.095,.046),"56736e",slope)
	for x: float in [-3.,-.785]:
		var foot := wall+SIDE*x+Vector3.UP*1.955+FACE*.13
		span(foot,foot+FACE*.695+Vector3.UP*.31,.047,.055,trim)
		piece(foot+Vector3.UP*.327+FACE*.425,Vector3(.071,.081,.85),timber,slope)
	var lamp := wall-SIDE*.858+Vector3.UP*1.607+FACE*.238
	piece(lamp,Vector3(.147,.295,.142),"f6d599",frame)
	for y: float in [-.153,.153]:
		piece(lamp+Vector3.UP*y,Vector3(.179,.044,.208),trim,frame)
	for x: float in [-.073,.073]:
		piece(lamp+SIDE*x+FACE*.072,Vector3(.013,.302,.014),trim,frame)

func lane_window() -> void:
	# 골목에 면한 창. 처마 쪽을 고정하고 아래쪽은 유리에서 살짝 떼어 둔다.
	var axis := Vector3(1.68,0,7.59).normalized()
	var out := Vector3.UP.cross(axis)
	var frame := Basis(-axis,Vector3.UP,out)
	var corner := Vector3(271.86,5.57,-31.39)
	var head := corner-axis*1.945+out*.134
	var cord := "53463c"
	for dx: float in [-.75,.75]:
		piece(head+axis*dx-out*.058,Vector3(.038,.046,.166),cord,frame)
	piece(head,Vector3(1.897,.043,.04),cord,frame)
	for j in range(2):
		var anchor := head+axis*(j-.5)*.914
		var count := 30 if j==0 else 37
		var drop := out*.0026-Vector3.UP*.021
		var bottom := anchor+drop*count
		for k in range(count):
			piece(anchor+drop*(k+.74),Vector3(.894,.018,.015),["ba935e","ad814d","c3a470"][(j+k)%3],frame)
		piece(bottom,Vector3(.909,.051,.061),"9a7346",frame)
		for dx: float in [-.395,-.135,.135,.395]:
			var shift := axis*dx+out*.012
			span(anchor+shift,bottom+shift,.008,.009,cord)
	# 1층 창받침에서 화단까지 수국 색을 잇는다.
	var shelf := corner-axis*1.945-Vector3.UP*1.31+out*.156
	piece(shelf,Vector3(1.87,.039,.296),"665446",frame)
	for dx: float in [-.69,.69]:
		var base := shelf+axis*dx
		span(base-out*.157-Vector3.UP*.32,base+out*.104-Vector3.UP*.021,.033,.031,cord)
		piece(base-out*.033-Vector3.UP*.042,Vector3(.043,.05,.323),cord,frame)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for j in range(4):
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = shelf+axis*[-.72,-.421,.235,.65][j]+Vector3.UP*.032
		pot.scale = Vector3.ONE*[.52,.41,.52,.48][j]
		pot.rotation.y = j*1.64
		pot.visibility_range_end = 42.
		add_child(pot)

func border(a: Vector3,b: Vector3,seed_index: int) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.54))
	span(a-Vector3.UP*.09,b-Vector3.UP*.09,.145,.35,"645e53")
	for j in range(count):
		var p := a.lerp(b,float(j)/count)
		var q := a.lerp(b,float(j+1)/count)
		var axis := (q-p).normalized()
		var lift := Vector3.UP*(.042+.004*sin(j+seed_index))
		span(p+axis*.007+lift,q-axis*.007+lift,.168,.207,TONES[(j+seed_index)%4])
		span(p+axis*.009+lift,q-axis*.009+lift,.154,.222,TONES[(j+seed_index)%4])
