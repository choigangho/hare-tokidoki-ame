extends "res://world/buildings/Shop.gd"
## LN119 첫 단 옆 목조 주택. 창과 화단, 보행 경계에 같은 벽 좌표를 쓴다.
const START := Vector3(146.29,22.95,-108.43)
const CEDAR := "674638"
const RAIL := "956847"
const METAL := "676863"
const CAP := "ac9e88"
const BED := Rect2(4.24,-.04,1.14,.77)

static func wall() -> Transform3D:
	var axis := Vector3(2.14,0,4.89).normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),START)

func part_material(tint: String) -> Material:
	if tint==CEDAR or tint==RAIL:
		return joinery(tint)
	return super.part_material(tint)

func build() -> void:
	transform = wall()
	# 두 짝씩 이어진 미닫이. 오른쪽은 볕을 가리는 발을 내려 둔다.
	for slot in 2:
		var pane := preload("res://world/buildings/AlleyWindow.gd").new()
		add_child(pane.build("B2360",0,1,slot,Vector3(1.68+1.87*slot,4.79,-.041),Vector3.BACK))
	for x: float in [.74,2.615,4.49]:
		piece(Vector3(x,4.8,.074),Vector3(.091,1.584,.154),CEDAR)
		piece(Vector3(x,4.17,.232),Vector3(.071,.078,.464),CEDAR)
		span(Vector3(x,3.89,.02),Vector3(x,4.155,.405),.049,.056,RAIL)
	piece(Vector3(2.615,5.59,.143),Vector3(4.03,.083,.302),CEDAR)
	# 낮은 창살 난간과 처마 끝 풍경.
	for y: float in [4.16,4.64]:
		piece(Vector3(2.615,y,.436),Vector3(3.92,.057,.068),RAIL)
		for x: float in [.74,4.49]:
			piece(Vector3(x,y,.237),Vector3(.054,.054,.39),CEDAR)
	for i in 31:
		piece(Vector3(.74+i*.125,4.4,.436),Vector3(.028,.46,.035),CEDAR)
	var chime := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(chime)
	chime.position = Vector3(.697,5.263,.247)-chime.KNOT
	chime.bell()
	chime.finish_parts()
	chime.finish_tubes(chime.tubes)
	# 기존 계량기에서 잘린 전선관을 기초까지 내리고 상단은 창턱 뒤로 꺾는다.
	piece(Vector3(3.402,1.478,.033),Vector3(.031,1.006,.035),METAL)
	piece(Vector3(3.466,3.969,.031),Vector3(.031,.15,.034),METAL)
	for y: float in [1.28,2.59]:
		piece(Vector3(3.402,y,.033),Vector3(.09,.034,.067),METAL)
	planter()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 55.
		child.visibility_range_end_margin = 5.

func planter() -> void:
	# 도로가 집 기초보다 80 cm 높은 쪽. 아랫길에서도 기초가 이어지도록 땅속까지 내린다.
	var mid := BED.get_center()
	piece(Vector3(mid.x,.425,mid.y),Vector3(BED.size.x,1.15,BED.size.y),"807565")
	piece(Vector3(mid.x,1.005,mid.y),Vector3(BED.size.x-.1,.047,BED.size.y-.1),"504035")
	for x: float in [BED.position.x+.039,BED.end.x-.039]:
		piece(Vector3(x,1.03,mid.y),Vector3(.096,.11,BED.size.y+.022),CAP)
	piece(Vector3(mid.x,1.03,BED.end.y-.037),Vector3(BED.size.x-.17,.11,.096),CAP)
	var grass := HareBorder.new().build(false,false)
	for i in 4:
		var plant := MeshInstance3D.new()
		plant.mesh = HareBorder.new().build(true,false) if i==2 else grass
		plant.position = Vector3(4.45+.246*i,1.024,.31+.081*cos(4.*i))
		plant.rotation.y = 1.87*i
		add_child(plant)
