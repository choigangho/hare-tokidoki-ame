extends "res://world/buildings/Structure.gd"
## B2248. 능선 계단에서 정면으로 보이는 북쪽 벽과 모퉁이를 돌며 보이는 동쪽 벽.
const STEEL := "4c5a58"
const STEEL_LIGHT := "81908c"
const PIPE := "88796c"
var tubes := {}

func build() -> void:
	var along := Vector3(-8.37,0,1.81).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(23.56,0,-148.31))
	var reed := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(reed)
	reed.set_process(false)
	reed.position = Vector3(0,48.05,.044)
	# 3층 큰 창의 빗물막이 안에서 내린 두 폭. 바깥 덧문보다 앞으로 뺀다.
	reed.shade(6.42,34,21)
	reed.finish_parts()
	reed.finish_tubes(reed.tubes)
	window_box(2.14,46.61)
	small_grille(6.42,47.1)
	small_grille(2.14,49.9)
	# 처마 아래에서 벽으로 꺾어 내린 선홈통.
	tube(tubes,Vector3(.21,46.89,.096),.053,8.32,PIPE)
	tube(tubes,Vector3(.21,51.074,.318),.052,.55,PIPE,0,PI/2)
	tube(tubes,Vector3(.21,51.13,.553),.084,.15,PIPE)
	for i in range(6):
		var h := 43.26+i*1.49
		tube(tubes,Vector3(.21,h,.096),.061,.034,STEEL)
		piece(Vector3(.21,h,.044),Vector3(.026,.035,.10),STEEL)
	finish_parts()
	finish_tubes(tubes)
	var side := preload("res://world/buildings/Structure.gd").new()
	add_child(side)
	var axis := Vector3(-2.59,0,-12.25).normalized()
	side.global_transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(26.15,0,-136.06))
	for x: float in [4.695,7.825]:
		for j in range(7):
			side.piece(Vector3(x+(j-3)*.118,47.4,.136),Vector3(.017,.695,.023),STEEL)
		for h: float in [47.09,47.71]:
			side.piece(Vector3(x,h,.114),Vector3(.887,.024,.041),STEEL_LIGHT)
			for sign_side: float in [-1.,1.]:
				side.piece(Vector3(x+sign_side*.414,h,.052),Vector3(.03,.032,.113),STEEL)
	side.finish_parts()
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 57.
		item.visibility_range_end_margin = 5.

func small_grille(x: float,h: float) -> void:
	for i in range(5):
		piece(Vector3(x+(i-2)*.16,h+.30,.151),Vector3(.022,.712,.024),STEEL)
	for y: float in [h,h+.6]:
		piece(Vector3(x,y,.122),Vector3(.858,.034,.044),STEEL)
		for dx: float in [-.404,.404]:
			piece(Vector3(x+dx,y,.06),Vector3(.03,.035,.133),STEEL)

func window_box(x: float,h: float) -> void:
	piece(Vector3(x,h,.274),Vector3(1.93,.048,.558),STEEL)
	for dx: float in [-.895,.895]:
		span(Vector3(x+dx,h-.39,.0),Vector3(x+dx,h-.038,.499),.034,.046,STEEL)
		piece(Vector3(x+dx,h-.213,.025),Vector3(.067,.438,.054),STEEL)
		piece(Vector3(x+dx,h+.204,.526),Vector3(.033,.424,.034),STEEL)
		piece(Vector3(x+dx,h+.411,.261),Vector3(.036,.035,.547),STEEL_LIGHT)
	for i in range(14):
		piece(Vector3(x-.78+i*.12,h+.217,.529),Vector3(.014,.413,.017),STEEL)
	piece(Vector3(x,h+.411,.529),Vector3(1.86,.034,.039),STEEL_LIGHT)
	var plant := preload("res://world/buildings/Border.gd").new().build(true)
	for i in range(4):
		var pot := MeshInstance3D.new()
		pot.mesh = plant
		add_child(pot)
		pot.position = Vector3(x-.634+i*.394,h+.04,.306)
		pot.rotation.y = i*2.4
		pot.scale = Vector3.ONE*[.86,.66,.79,.94][i]
