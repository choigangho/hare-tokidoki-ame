extends "res://world/buildings/Shop.gd"
## LN119 첫 단 옆 집과 그 이웃 현관. 보행 경계에 같은 벽 좌표를 쓴다.
const START := Vector3(146.29,22.95,-108.43)
const CEDAR := "674638"
const RAIL := "956847"
const METAL := "676863"
const CAP := "ac9e88"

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
	# 모퉁이 집(B2360)은 west/GreyHome.gd가 짓고 여기서는 옆집 현관만 단다.
	neighbor()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 55.
		child.visibility_range_end_margin = 5.

static func street() -> Transform3D:
	var axis := Vector3(10.18,0,-5.63).normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(148.43,22.95,-103.54))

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
