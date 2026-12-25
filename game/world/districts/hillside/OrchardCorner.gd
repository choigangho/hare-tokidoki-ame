extends "res://world/buildings/Shop.gd"
## LN119 첫 단 옆 목조 주택. 창과 화단, 보행 경계에 같은 벽 좌표를 쓴다.
const START := Vector3(146.29,22.95,-108.43)
const CEDAR := "674638"
const RAIL := "956847"
const METAL := "676863"
const CAP := "ac9e88"
const BED := Rect2(4.24,-.04,1.14,.77)

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted_wood":["646872"],
	"cement":["898073","807565"],
	"old_wood":["69594e","736357","5a524e","786859"],
	"plaster":["bab8b0"],
	"stone":["ac9e88"],
	"pane":["353943"]}

static func wall() -> Transform3D:
	var axis := Vector3(2.14,0,4.89).normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),START)

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint==CEDAR or tint==RAIL:
		return joinery(tint)
	return super.part_material(tint)

func build() -> void:
	transform = wall()
	# N228·231에서 보이는 계단 옆 회색 판벽과 기단. 긴 벽 쪽 현관은 그대로 둔다.
	side_wall()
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
	var front := HareStructure.new()
	add_child(front)
	front.transform = transform.affine_inverse()*street()
	doorway(front)
	flower_shelf(front)
	shade(front)
	front.finish_parts()
	neighbor()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 55.
		child.visibility_range_end_margin = 5.

func side_wall() -> void:
	piece(Vector3(2.68,.69,.044),Vector3(5.36,1.87,.115),"898073")
	for j in 5:
		var x := 0.
		for i in 13:
			var width := minf(5.36-x,.51+.18*sin(5.5*i+1.87*j))
			if width<.012:
				break
			var tint: String = ["69594e","736357","5a524e","786859"][(i*3+j*7)%4]
			piece(Vector3(x+width*.5,.022+j*.35,.118),Vector3(width-.01,.342,.079),tint,Basis(Vector3.FORWARD,.033*cos(i*5.+j)))
			x += width
	piece(Vector3(2.68,1.63,.139),Vector3(5.39,.091,.137),"79756d")
	for i in 14:
		piece(Vector3(2.68,1.78+i*.162,.095),Vector3(5.36,.168,.067),"646872",Basis(Vector3.RIGHT,.104))
	for x: float in [.042,5.318]:
		piece(Vector3(x,2.79,.143),Vector3(.078,2.29,.072),"87878a")
	piece(Vector3(3.89,2.68,.157),Vector3(1.23,.94,.079),"bab8b0")
	for x: float in [3.606,4.174]:
		piece(Vector3(x,2.68,.204),Vector3(.552,.842,.034),"353943")
	piece(Vector3(3.89,2.186,.224),Vector3(1.31,.05,.231),METAL)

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

# B2360 판화 공방을 마주 보는 긴 벽. 문턱과 창 아래 석축 윗면이 같은 높이다.
const SHELF := Rect2(3.54,.061,2.046,.441)
const POTS := [Vector3(8.67,0,.352),Vector3(9.106,0,.416)]

static func street() -> Transform3D:
	var axis := Vector3(10.18,0,-5.63).normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(148.43,22.95,-103.54))

func doorway(front: HareStructure) -> void:
	front.piece(Vector3(1.36,-.034,.413),Vector3(1.956,.098,.779),"77756e")
	for i in 10:
		for j in 4:
			front.piece(Vector3(.482+i*.195,.017,.124+j*.192),Vector3(.19,.018,.187),CAP if (i+3*j)%7 else "a19784")
	# 판금 차양과 삼각 받침. 우편함 위는 손을 넣을 자리를 남긴다.
	front.piece(Vector3(1.36,2.352,.454),Vector3(2.15,.069,.961),METAL,Basis(Vector3.RIGHT,.15))
	front.piece(Vector3(1.36,2.272,.92),Vector3(2.18,.086,.054),"424745")
	for x: float in [.484,2.249]:
		front.piece(Vector3(x,2.281,.409),Vector3(.061,.066,.839),CEDAR,Basis(Vector3.RIGHT,.15))
		front.span(Vector3(x,1.932,.02),Vector3(x,2.235,.642),.056,.059,RAIL)
	for i in 6:
		front.piece(Vector3(.377+i*.39,2.398,.45),Vector3(.021,.027,.937),METAL,Basis(Vector3.RIGHT,.15))
	# 玄関灯(현관등). 젖빛 덮개를 감싸는 두 개의 쇠띠.
	front.piece(Vector3(1.36,2.15,.062),Vector3(.433,.167,.133),"454341")
	front.piece(Vector3(1.36,2.15,.144),Vector3(.394,.128,.099),"eddaba")
	for x: float in [1.206,1.514]:
		front.piece(Vector3(x,2.15,.198),Vector3(.019,.144,.012),METAL)

func flower_shelf(front: HareStructure) -> void:
	var mid := SHELF.get_center()
	for i in 4:
		front.piece(Vector3(mid.x,.374,mid.y+(i-1.5)*.111),Vector3(SHELF.size.x,.039,.103),RAIL)
	for x: float in [SHELF.position.x+.109,SHELF.end.x-.109]:
		front.piece(Vector3(x,.327,mid.y),Vector3(.058,.061,SHELF.size.y),CEDAR)
		for z: float in [.116,.444]:
			front.piece(Vector3(x,.14,z),Vector3(.055,.323,.055),CEDAR)
	front.piece(Vector3(mid.x,.159,.412),Vector3(SHELF.size.x-.186,.06,.041),CEDAR)
	var bloom := HareBorder.new().build(true)
	var grass := HareBorder.new().build(false,false)
	for i in 7:
		var at: Vector3 = Vector3(3.795+i*.383,.394,.277+.033*sin(i*4.)) if i<5 else POTS[i-5]
		var plant := MeshInstance3D.new()
		plant.position = at
		plant.rotation.y = 1.81*i
		plant.scale = Vector3.ONE*(.76+.205*sin(i*2.9))
		if i in [1,3,6]:
			plant.mesh = grass
			front.piece(at+Vector3.UP*.094,Vector3(.241,.207,.245),"90664e")
			front.piece(at+Vector3.UP*.2,Vector3(.211,.011,.218),"453b34")
			plant.position.y += .193
		else:
			plant.mesh = bloom
		front.add_child(plant)

func shade(front: HareStructure) -> void:
	# 簾(대나무발)는 유리에서 약간 떨어뜨리고 아래쪽을 말아 올린다.
	var pipes := {}
	for x: float in [6.55,8.]:
		front.piece(Vector3(x,2.527,.203),Vector3(.036,.044,.412),METAL)
	front.piece(Vector3(7.275,2.496,.378),Vector3(1.875,.055,.057),CEDAR)
	for j in 49:
		front.piece(Vector3(7.275,2.457-j*.018,.377+j*.0012),Vector3(1.792,.016,.012),"bc965e" if j%4 else "ae8654")
	for i in 6:
		var x := 6.444+i*.332
		front.piece(Vector3(x,2.027,.417),Vector3(.012,.91,.014),"5b4938",Basis(Vector3.RIGHT,-.067))
		tube(pipes,Vector3(x,1.582,.438),.062,.019,"5b4938",PI/2)
	tube(pipes,Vector3(7.275,1.582,.438),.059,1.809,"ad834d",PI/2)
	front.finish_tubes(pipes)

# B2363. 지도에서 계단 중심이 모서리와 11 cm밖에 떨어져 있지 않아
# 층계참이 오른쪽으로 이어지고 문 한 짝이 그 위에 열린다.
static func next_wall() -> Transform3D:
	var axis := Vector3(5.89,0,-3.).normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(158.61,22.95,-109.17))

func neighbor() -> void:
	var house := HareStructure.new()
	add_child(house)
	house.transform = transform.affine_inverse()*next_wall()
	house.piece(Vector3(.948,-.061,.432),Vector3(1.869,.147,.897),"838079")
	for i in 6:
		house.piece(Vector3(.169+i*.311,.019,.433),Vector3(.307,.021,.881),"a8a49a")
	const DARK := "48352b"
	house.piece(Vector3(.79,1.141,.061),Vector3(1.314,2.245,.134),DARK)
	house.piece(Vector3(.79,.05,.14),Vector3(1.361,.056,.173),METAL)
	# 고정 유리 옆의 외여닫이와 작은 우편 투입구.
	house.piece(Vector3(.621,1.091,.142),Vector3(.868,2.012,.042),CEDAR)
	house.piece(Vector3(1.248,1.096,.14),Vector3(.229,1.98,.04),"9fa79c")
	house.piece(Vector3(.617,1.472,.172),Vector3(.684,1.096,.021),"738586")
	for j in 7:
		house.piece(Vector3(.325+j*.097,1.47,.197),Vector3(.031,1.14,.045),RAIL)
	for j in 9:
		house.piece(Vector3(1.248,.222+j*.21,.17),Vector3(.265,.033,.035),DARK)
	for j in 6:
		house.piece(Vector3(.285+j*.133,.482,.168),Vector3(.127,.72,.024),RAIL)
	house.piece(Vector3(.597,.727,.19),Vector3(.334,.083,.04),METAL)
	house.piece(Vector3(.597,.719,.214),Vector3(.278,.026,.015),"292926")
	for h: float in [.94,1.197]:
		house.piece(Vector3(.969,h,.217),Vector3(.034,.034,.122),"beaa7a")
	house.piece(Vector3(.969,1.07,.269),Vector3(.034,.301,.034),"beaa7a")
	house.piece(Vector3(.79,2.33,.378),Vector3(1.565,.089,.812),DARK,Basis(Vector3.RIGHT,.126))
	house.piece(Vector3(.79,2.376,.378),Vector3(1.619,.033,.842),METAL,Basis(Vector3.RIGHT,.126))
	for x: float in [.204,1.38]:
		house.span(Vector3(x,2.059,.032),Vector3(x,2.276,.591),.051,.057,RAIL)
	# 원본 벽에 그려진 살창 전체를 덮는 덧틀에 젖빛 창을 끼운다.
	house.piece(Vector3(5.162,1.993,.057),Vector3(1.774,1.015,.066),DARK)
	for i in 2:
		var pane := preload("res://world/buildings/AlleyWindow.gd").new()
		var at := Vector3(2.884,1.635,.007) if i==0 else Vector3(5.162,1.733,.045)
		var window := pane.build("B2363",0,0,i,at,Vector3.BACK)
		if i==1:
			window.scale = Vector3(1.41,1.36,1.)
		house.add_child(window)
	house.finish_parts()
