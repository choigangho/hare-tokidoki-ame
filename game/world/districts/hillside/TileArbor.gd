extends "res://world/nature/Glory.gd"
## B2353. 한쪽은 차도보다 높은 돌담 위, 다른 쪽은 아홉 단을 올라가며 보는 창.
const CORNER := Vector3(113.51,31.05,-81.46)
const RIM := "a87553"
const CLAY := "905a42"
const TIN := "6e7976"

func plant() -> void:
	var axis := Vector3(6.49,0,-3.99).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	leaves.rng.seed = 2353
	# 환기구와 전기 계량기 사이에만 지지대를 세운다.
	for i in 3:
		var x := -4.06+.61*i
		piece(Vector3(x,.122,.313),Vector3(.552,.248,.278),CLAY)
		piece(Vector3(x,.247,.313),Vector3(.592,.051,.329),RIM)
		piece(Vector3(x,.273,.313),Vector3(.544,.01,.282),SOIL)
		for side: float in [-1.,1.]:
			piece(Vector3(x+side*.227,.044,.313),Vector3(.042,.084,.299),RIM)
	var pipes := {}
	for x: float in [-4.23,-3.44,-2.65]:
		var post := Vector3(x,.246,.384)
		var top := Vector3(x,2.93,.18)
		tube(pipes,post.lerp(top,.5),.017,post.distance_to(top),WOOD,0.,atan2(top.z-post.z,top.y-post.y))
		for y: float in [1.26,2.77]:
			var z := .384-(y-.246)*.076
			piece(Vector3(x,y,z*.5),Vector3(.027,.035,z+.026),FRAME)
			tube(pipes,Vector3(x,y,z),.023,.035,FRAME)
	for i in 7:
		var y := .47+i*.38
		tube(pipes,Vector3(-3.44,y,.386-(y-.246)*.076),.011,1.79,WOOD,PI*.5)
	for i in 10:
		var x := -4.22+i*.174
		span(Vector3(x,.27,.372),Vector3(x,2.76,.19),.006,.006,"b4aa8d")
		var tall: float = [1.64,2.37,2.54,1.84,1.22,.94,1.48,2.26,2.42,1.71][i]
		climb(Vector3(x,.269,.377),tall,.074,i+1)
	# 돌담의 빈 턱에는 화분이 밀려나지 않도록 낮은 턱을 둔다.
	for i in 9:
		piece(Vector3(-6.1+i*.497,.036,.556),Vector3(.49,.097,.104),"887f70")
	finish_tubes(pipes,8)
	finish_vines()
	finish_parts()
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
