extends "res://world/nature/Glory.gd"
const TIN := "6e7976"
## B2353. 한쪽은 차도보다 높은 돌담 위, 다른 쪽은 아홉 단을 올라가며 보는 창.
const CORNER := Vector3(113.51,31.05,-81.46)

func plant() -> void:
	var axis := Vector3(6.49,0,-3.99).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	# N284에서 산 쪽으로 올려다보는 붉은 타일과 두 짝 창. 계단 쪽 창은 별도다.
	var front := HareStructure.new()
	add_child(front)
	front.position.y = 1.14
	var tile := preload("res://world/districts/hillside/BayLane.gd").brick_finish("rose_tile")
	var skin := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(7.61,4.86,.09)
	box.material = tile
	skin.mesh = box
	skin.position = Vector3(-3.805,2.45,.16)
	add_child(skin)
	for x: float in [-5.73,-2.23]:
		front.piece(Vector3(x,2.16,.234),Vector3(2.56,1.72,.135),"652f2a")
		for side: float in [-1.,1.]:
			front.piece(Vector3(x+.604*side,2.16,.312),Vector3(1.145,1.55,.043),"bec4c4")
			for j in 12:
				front.piece(Vector3(x+.604*side+(j-5.5)*.09,2.18,.337),Vector3(.034,1.48,.012),"a3a9aa")
		front.piece(Vector3(x,1.31,.33),Vector3(2.67,.083,.36),"5c2a25")
		for y: float in [1.42,1.94]:
			front.piece(Vector3(x,y,.532),Vector3(2.54,.039,.039),"54403b")
		for i in 16:
			front.piece(Vector3(x+(i-7.5)*.162,1.68,.532),Vector3(.018,.55,.018),"54403b")
		for side: float in [-1.,1.]:
			front.piece(Vector3(x+1.24*side,1.94,.39),Vector3(.04,.04,.32),"54403b")
	front.finish_parts()
	stair_window()
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 45.
		item.visibility_range_end_margin = 5.

func stair_window() -> void:
	var wall := HareStructure.new()
	add_child(wall)
	var axis := Vector3(-4.50,0,-5.97).normalized()
	wall.transform = transform.affine_inverse()*Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	# 기존 창문과 미닫이 현관 사이 여백을 남긴다.
	var x := 1.869
	# 기존 어두운 창틀은 남기고 유리 안쪽으로 커튼이 비치게 한다.
	var inset := preload("res://world/buildings/AlleyWindow.gd").new()
	inset.panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	inset.panel(x,1.85,.019,1.644,1.09,.64,0)
	var pane := MeshInstance3D.new()
	pane.mesh = inset.panes.commit()
	pane.material_override = inset.glass
	wall.add_child(pane)
	var roof := Basis(Vector3.RIGHT,.151)
	wall.piece(Vector3(x,2.639,.302),Vector3(2.153,.051,.642),TIN,roof)
	wall.piece(Vector3(x,2.563,.614),Vector3(2.18,.079,.055),FRAME)
	for side: float in [-1.,1.]:
		var pos := x+.938*side
		wall.piece(Vector3(pos,2.437,.043),Vector3(.046,.451,.098),FRAME)
		wall.span(Vector3(pos,2.25,.065),Vector3(pos,2.59,.482),.036,.039,FRAME)
		wall.piece(Vector3(pos,1.47,.114),Vector3(.043,.043,.241),GREEN)
		wall.piece(Vector3(pos,1.311,.22),Vector3(.04,.415,.041),FRAME)
	for y: float in [1.169,1.497]:
		wall.piece(Vector3(x,y,.222),Vector3(1.925,.032,.04),FRAME)
	for i in 16:
		wall.piece(Vector3(x+(i-7.5)*.112,1.332,.22),Vector3(.016,.32,.018),GREEN)
	wall.piece(Vector3(x,1.533,.221),Vector3(1.967,.045,.058),WOOD)
	var bell := preload("res://world/districts/hillside/ReedHouse.gd").new()
	wall.add_child(bell)
	bell.position = Vector3(2.46,2.24,.615)-bell.KNOT
	bell.bell()
	bell.finish_parts()
	bell.finish_tubes(bell.tubes)
	# 2층 물받이 끝의 빗물은 계단 바깥의 흙으로 보낸다.
	var pipes := {}
	wall.tube(pipes,Vector3(.176,2.684,.099),.041,5.49,TIN)
	wall.span(Vector3(.176,5.41,.099),Vector3(.176,5.57,.54),.079,.082,TIN)
	for y: float in [.42,1.99,3.49,5.12]:
		wall.tube(pipes,Vector3(.176,y,.099),.049,.033,FRAME)
		wall.piece(Vector3(.176,y,.033),Vector3(.051,.042,.089),FRAME)
	wall.finish_tubes(pipes,10)
	wall.finish_parts()
