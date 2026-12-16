extends "res://world/buildings/Structure.gd"
## B2116 미닫이 문턱 기준. 오르막이 +X, 골목이 +Z.
const AT := Vector3(347.66736,21.15,-242.27307)
const FRONT := Vector3(.98487312,0,-.17327696)
const ALONG := Vector3(-.17327696,0,-.98487312)
const BROWN := "654433"
const CORD := "51443a"
const IRON := "415252"
const KNOT := Vector3(-.965,1.856,.742)
var tubes := {}
var paper: Node3D
var elapsed := 0.

func build() -> void:
	transform = Transform3D(Basis(ALONG,Vector3.UP,FRONT),AT)
	shade(-6.788,34,26)
	shade(-3.773,18,21)
	# 1층 들창 밑 통풍구와 목재 덧살.
	for x: float in [-6.788,-3.773]:
		piece(Vector3(x,.206,.012),Vector3(.504,.152,.064),CORD)
		for j in range(11):
			piece(Vector3(x-.226+.045*j,.206,.05),Vector3(.013,.15,.021),IRON)
		for j in range(12):
			piece(Vector3(x-.77+.14*j,1.548,.113),Vector3(.025,.509,.029),BROWN)
		for h: float in [1.31,1.797]:
			piece(Vector3(x,h,.111),Vector3(1.69,.04,.054),BROWN)
	# 길에서 비켜선 창 아래 낮은 꽃 받침과 물조리개.
	piece(Vector3(-4.09,.24,.267),Vector3(2.49,.061,.363),BROWN)
	for x: float in [-5.17,-3.99,-3.01]:
		for z: float in [.142,.389]:
			piece(Vector3(x,.107,z),Vector3(.047,.253,.049),CORD)
	var flower := preload("res://world/buildings/Border.gd").new().build(true)
	for i in range(4):
		var pot := MeshInstance3D.new()
		pot.mesh = flower
		pot.position = Vector3(-5.06+i*.427,.279,.263)
		pot.rotation.y = 1.61*i
		pot.scale = Vector3.ONE*[.62,.88,.79,.58][i]
		pot.visibility_range_end = 36.
		add_child(pot)
	var can := Vector3(-3.258,.371,.25)
	tube(tubes,can,.122,.2,"557f77")
	tube(tubes,can+Vector3.UP*.1,.094,.009,IRON)
	var spout := Vector3(.201,.184,0)
	var tilt := -atan2(spout.x,spout.y)
	var tip := can+Vector3(.281,.124,0)
	tube(tubes,tip-spout*.5,.021,spout.length(),"557f77",tilt)
	tube(tubes,tip,.048,.047,IRON,tilt)
	tube(tubes,tip+spout.normalized()*.024,.042,.005,"bcaa74",tilt)
	tube(tubes,can-Vector3.UP*.085,.126,.019,IRON)
	for side: float in [-1.,1.]:
		span(can+Vector3(.11*side,.035,0),can+Vector3(.067*side,.211,0),.017,.019,IRON)
	piece(can+Vector3.UP*.211,Vector3(.146,.021,.025),IRON)
	bell()
	finish_parts()
	finish_tubes(tubes)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 44.

func shade(center: float,left: int,right: int) -> void:
	# 갈대발을 두 폭으로 나눠 각각 다른 높이까지 걷는다.
	piece(Vector3(center,2.592,.17),Vector3(1.87,.046,.056),BROWN)
	for side: float in [-1.,1.]:
		var x := center+side*.441
		piece(Vector3(center+side*.79,2.59,.075),Vector3(.045,.05,.214),IRON)
		var rows := left if side<0 else right
		var drop := rows*.026
		for i in range(rows):
			piece(Vector3(x,2.56-i*.026,.191),Vector3(.871,.022,.017),["b89762","ba975f","a88251"][(i*7+rows)%3])
		tube(tubes,Vector3(x,2.546-drop,.213),.047,.885,"ad8652",PI/2)
		for j in range(4):
			var u := x+(j-1.5)*.245
			piece(Vector3(u,2.56-drop*.5,.202),Vector3(.009,drop+.05,.009),CORD)
			tube(tubes,Vector3(u,2.546-drop,.213),.049,.012,CORD,PI/2)

func bell() -> void:
	# 처마 밑 작은 청동 풍경. 매듭은 고정하고 종이만 움직인다.
	piece(KNOT+Vector3.UP*.161,Vector3(.005,.301,.005),CORD)
	for i in range(6):
		tube(tubes,KNOT+Vector3.UP*(.069+.015*i),sqrt(1.-pow(i/6.,2))*.069,.017,IRON)
	tube(tubes,KNOT+Vector3.UP*.06,.075,.01,"81947f")
	tube(tubes,KNOT+Vector3.UP*.032,.014,.016,BROWN)
	paper = Node3D.new()
	add_child(paper)
	paper.position = KNOT
	var strip := preload("res://world/buildings/Structure.gd").new()
	paper.add_child(strip)
	strip.piece(Vector3(0,-.104,0),Vector3(.058,.208,.002),"eee7c8")
	for i in range(3):
		strip.piece(Vector3(0,-.186+.009*i,0),Vector3(.058,.004,.003),"456779")
	strip.piece(Vector3(0,-.057,0),Vector3(.026,.026,.004),"b5543e",Basis(Vector3.BACK,PI/4))
	strip.finish_parts()

func _process(delta: float) -> void:
	elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if not paper or not camera or camera.global_position.distance_squared_to(global_position)>36.*36.:
		return
	var breeze := .53+.31*sin(elapsed*.87)+.13*sin(elapsed*2.1)
	paper.rotation = Vector3(.27*sin(elapsed*6.1)*breeze,.58*sin(elapsed*2.73),breeze*(.48+.35*sin(elapsed*5.1)))
