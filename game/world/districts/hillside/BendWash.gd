extends "res://world/buildings/Structure.gd"
## LN144 녹나무 석축 아래. 수돗가 바닥은 첫 계단 직전의 포장 끝에 맞춘다.
const POST := "737c77"
const BRASS := "b49a69"
const TUB := "a4a093"
const EDGE := "c9c4b4"
const HOSE := "477471"
const DARK := "494943"
var placements: Array[Transform3D] = []
var pipes := {}
var grit: Texture2D

func part_material(tint: String) -> Material:
	if tint==TUB or tint==EDGE:
		var mortar := ShaderMaterial.new()
		mortar.shader = preload("res://shaders/Avenue.gdshader")
		mortar.set_shader_parameter("paint",Color(tint))
		mortar.set_shader_parameter("grain",grit)
		return mortar
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [BRASS,POST]:
		mat.metallic = .47
		mat.roughness = .37
	return mat

func link(a: Vector3,b: Vector3,r: float,tint: String) -> void:
	if not pipes.has(tint):
		pipes[tint] = []
	var frame := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	pipes[tint].append(Transform3D(frame*Basis.from_scale(Vector3(r,a.distance_to(b)+r*.52,r)),(a+b)*.5))

func build(anchor: Vector3,grain: Texture2D) -> void:
	grit = grain
	position = Vector3(anchor.x+.98,anchor.y,anchor.z-.28)
	# 1단 바깥쪽은 포장 끝이 비스듬히 잘린다. 석축과 옆집 사이까지 받쳐 둔다.
	piece(Vector3(.205,-.593,-.044),Vector3(2.08,1.23,1.04),TUB)
	piece(Vector3(.205,.042,-.044),Vector3(2.088,.067,1.044),EDGE)
	# 옆집 처마 밑, 경사 포장이 끝나는 지점의 열린 단면과 담 사이를 닫는다.
	piece(Vector3(1.14,-.831,.834),Vector3(.77,1.321,2.58),TUB)
	for i in 16:
		var z := -.33+i*.138
		piece(Vector3(1.235,.271,z),Vector3(.052,1.79,.132),"705641")
	for y: float in [.15,.973]:
		piece(Vector3(1.194,y,.704),Vector3(.047,.053,2.21),"524031")
	piece(Vector3(1.234,1.184,.704),Vector3(.144,.048,2.235),POST)
	# 물받이. 벽 쪽은 낮은 턱으로, 앞쪽은 모서리를 밝게 마감한다.
	var foot := Vector3(-.34,.08,.047)
	piece(foot+Vector3.UP*.075,Vector3(.75,.16,.58),TUB)
	piece(foot+Vector3.UP*.156,Vector3(.68,.014,.52),"67685e")
	for s: float in [-1.,1.]:
		piece(foot+Vector3(.35*s,.212,0),Vector3(.052,.216,.58),TUB)
		piece(foot+Vector3(0,.212,.264*s),Vector3(.658,.216,.052),TUB)
		piece(foot+Vector3(.35*s,.317,0),Vector3(.06,.026,.586),EDGE)
		piece(foot+Vector3(0,.317,.264*s),Vector3(.645,.026,.06),EDGE)
	var outlet := foot+Vector3(.192,.167,.068)
	tube(pipes,outlet,.061,.01,POST)
	for k in 6:
		tube(pipes,outlet+Vector3(.035*cos(k*PI/3.),.006,.035*sin(k*PI/3.)),.008,.004,DARK)
	var tap := foot+Vector3(-.105,.874,-.344)
	piece(tap-Vector3.UP*.394,Vector3(.09,.985,.093),POST)
	piece(tap+Vector3.UP*.096,Vector3(.106,.04,.106),DARK)
	for h: float in [-.24,-.608]:
		piece(tap+Vector3.UP*h-Vector3.BACK*.064,Vector3(.125,.036,.198),DARK)
	link(tap,tap+Vector3.BACK*.184,.024,BRASS)
	link(tap+Vector3.BACK*.184,tap+Vector3(0,-.053,.223),.018,BRASS)
	tube(pipes,tap+Vector3(0,-.063,.223),.022,.035,POST)
	tube(pipes,tap+Vector3(0,.034,.102),.018,.074,BRASS)
	link(tap+Vector3(-.069,.08,.102),tap+Vector3(.069,.08,.102),.012,BRASS)
	# 1개의 호스를 소용돌이로 감아 이웃한 고리의 높이가 조금씩 달라진다.
	var hook := Vector3(.21,.807,-.345)
	piece(hook-Vector3.BACK*.063,Vector3(.125,.196,.054),POST)
	piece(hook+Vector3.BACK*.036,Vector3(.096,.046,.202),POST)
	piece(hook+Vector3(0,.025,.129),Vector3(.096,.09,.026),POST)
	var last := hook+Vector3(-.201,-.632,.174)
	for j in 110:
		var t := j*TAU/28.-PI*.5
		var radius := .211-.00037*j
		var at := hook+Vector3(sin(t)*radius,cos(t)*radius-.172-.018*sin(2.*t),.017+.00082*j)
		link(last,at,.012,HOSE)
		last = at
	var end := hook+Vector3(.24,-.57,.156)
	link(last,end,.012,HOSE)
	link(end,end+Vector3.DOWN*.102,.023,POST)
	# 오른쪽 앉은뱅이 화단은 집 기초에 붙여 수관 뒤로 솟은 빈 모서리까지 잇는다.
	piece(Vector3(.846,.21,-.023),Vector3(.68,.296,.836),TUB)
	piece(Vector3(.846,.361,-.023),Vector3(.69,.043,.846),EDGE)
	piece(Vector3(.846,.382,-.023),Vector3(.593,.021,.742),"584931")
	var leaves := preload("res://world/buildings/Border.gd").new().build(false,false)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true,false)
	for j in 6:
		var plant := MeshInstance3D.new()
		plant.mesh = flowers if j in [1,4] else leaves
		plant.position = Vector3(.686+.31*(j%2),.39,-.265+.233*floorf(j*.5))
		plant.rotation.y = j*1.331
		plant.scale = Vector3.ONE*(.68+.19*sin(j*1.83))
		add_child(plant)
	add_to_group("bend_wash")
	for batch: Dictionary in [pieces,pipes]:
		for tint: String in batch:
			placements.append_array(batch[tint])
	finish_parts()
	finish_tubes(pipes,10)
