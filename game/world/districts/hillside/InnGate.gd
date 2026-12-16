extends "res://world/buildings/Shop.gd"
## 옛 여관의 별채와 본관을 잇는 지붕 복도 앞. 문 바깥까지만 걸을 수 있다.
const START := Vector3(97.9,39.95,-101.07)
const END := Vector3(104.49,39.95,-107.88)
const DIST := 8.32
const RAIL := 1.37
const CEDAR := "805e43"
const DEEP := "49342c"
const SLATE := "424c51"
const BRASS := "967452"
const PLANK := "634a3b"
const CAP := "878476"

func part_material(tint: String) -> Material:
	if tint in [CEDAR,DEEP,PLANK] and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D,edge: Array,bank: Array) -> PackedVector3Array:
	timber = wood
	var along := START.direction_to(END)
	var side := along.cross(Vector3.UP)
	transform = Transform3D(Basis(side,Vector3.UP,-along),START+along*DIST)
	load_type()
	door()
	roof()
	notice()
	lamp()
	# 계단 마지막 기둥에 붙여 굽이에서부터 문설주까지 이어 간다.
	var first := to_local(Vector3(edge[0],edge[2],-edge[1]))
	var rim := PackedVector3Array([first,Vector3(RAIL,0,6.28),Vector3(RAIL,0,5.01),
		Vector3(RAIL,0,3.76),Vector3(RAIL,0,2.51),Vector3(RAIL,0,1.26),Vector3(RAIL,0,0)])
	for i in range(1,rim.size()):
		var a := rim[i-1]
		var b := rim[i]
		span(a-Vector3.UP*.342,b-Vector3.UP*.342,.191,.79,CAP)
		for y: float in [.258,.818]:
			span(a+Vector3.UP*y,b+Vector3.UP*y,.039,.045,SLATE)
		span(a+Vector3.UP*.861,b+Vector3.UP*.861,.072,.049,CEDAR)
		if i<rim.size()-1:
			piece(b+Vector3.UP*.43,Vector3(.062,.86,.062),SLATE)
			piece(b+Vector3.UP*.109,Vector3(.104,.111,.104),DEEP)
		for j in 6:
			var p := a.lerp(b,(j+.5)/6.)
			piece(p+Vector3.UP*.538,Vector3(.016,.55,.017),SLATE)
	# 돌턱 너머로 수국과 관목을 섞되 통로 쪽으로 가지가 너무 나오지 않게 한다.
	for i in 12:
		var z := .33+.533*i
		var root := to_global(Vector3(1.844+.056*sin(i*2.1),-.483,z))
		bank.append(["shrub" if i%3 else "ajisai",root.x,root.y,root.z,.42+.14*cos(i*1.38),i*2.3])
	finish_parts()
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 49.
		item.visibility_range_end_margin = 6.
	rim.append(Vector3.ZERO)
	return transform*rim

func door() -> void:
	# 오른쪽 칸은 비탈 위로 길게 내려오는 고정 판벽이다.
	for x: float in [.116,RAIL,2.48]:
		piece(Vector3(x,.797,0),Vector3(.123,2.71,.124),DEEP)
		piece(Vector3(x,-.315,0),Vector3(.164,.851,.165),CAP)
	piece(Vector3(.73,.041,.014),Vector3(1.41,.108,.196),CAP)
	piece(Vector3(1.274,2.063,0),Vector3(2.57,.147,.182),DEEP)
	piece(Vector3(1.26,1.015,-.06),Vector3(2.528,2.04,.059),SLATE)
	for i in 9:
		piece(Vector3(1.485+i*.111,.364,-.012),Vector3(.107,3.33,.059),CEDAR if i%3 else PLANK)
	for h: float in [.16,.698,1.915]:
		piece(Vector3(.74,h,.036),Vector3(1.15,.072,.066),DEEP)
	for i in 12:
		var x := .227+.094*i
		piece(Vector3(x,.429,.01),Vector3(.089,.496,.057),PLANK)
		piece(Vector3(x,1.314,.027),Vector3(.044,1.17,.071),CEDAR)
	for x: float in [.213,1.266]:
		piece(Vector3(x,1.028,.042),Vector3(.073,1.88,.068),DEEP)
	for h: float in [.814,.995]:
		piece(Vector3(1.211,h,.084),Vector3(.034,.033,.064),BRASS)
	piece(Vector3(1.211,.905,.115),Vector3(.021,.196,.021),BRASS)

func roof() -> void:
	# 문 뒤의 기존 연결 복도는 얇은 함석 한 겹이다. 비스듬한 양 끝을 처마판과 기둥으로 받친다.
	var a := Vector3(1.16,3.016,-.43)
	var b := Vector3(2.66,3.016,-.52)
	span(a,b,.066,.105,SLATE)
	for i in 6:
		var end := a.lerp(b,i*.2)
		span(end-Vector3.UP*.036,end-Vector3(.103,.036,2.14),.053,.084,PLANK)
	for x: float in [1.28,2.482]:
		piece(Vector3(x,2.1,-.769),Vector3(.093,1.814,.102),DEEP)
	piece(Vector3(1.889,2.884,-.765),Vector3(1.342,.107,.115),CEDAR)
	for i in 11:
		piece(Vector3(1.348+i*.109,2.35,-.766),Vector3(.044,.995,.04),PLANK)
	var tilt := Basis(Vector3.RIGHT,.245)
	piece(Vector3(1.32,2.232,.041),Vector3(2.678,.071,.886),SLATE,tilt)
	piece(Vector3(1.32,2.096,.468),Vector3(2.685,.08,.058),PLANK)
	for i in 10:
		piece(Vector3(.119+i*.265,2.17,.03),Vector3(.051,.059,.848),CEDAR,tilt)
	for x: float in [.116,RAIL,2.48]:
		span(Vector3(x,1.806,.046),Vector3(x,2.061,.357),.051,.055,DEEP)

func notice() -> void:
	piece(Vector3(.708,1.38,.088),Vector3(.579,.373,.045),DEEP)
	piece(Vector3(.708,1.38,.114),Vector3(.529,.319,.014),"d5c5a1")
	letter("閉館のお知らせ",Vector3(.708,1.478,.124),.055,INK)
	letter("長らくのご愛顧",Vector3(.708,1.401,.124),.033,INK)
	letter("ありがとうございました",Vector3(.708,1.353,.124),.033,INK)
	letter("2019年",Vector3(.879,1.273,.124),.026,INK)
	for side: float in [-1.,1.]:
		for y: float in [1.242,1.515]:
			piece(Vector3(.708+.24*side,y,.124),Vector3(.012,.012,.009),BRASS)
	# 서쪽에서만 읽을 수 있는 세로 나무패.
	piece(Vector3(1.675,1.182,.073),Vector3(.236,1.109,.081),DEEP)
	for i in 4:
		letter("夕凪旅館"[i],Vector3(1.675,1.518-i*.229,.117),.153,"dbcda6")

func lamp() -> void:
	# 불이 꺼진 사각등과 녹슨 걸쇠.
	piece(Vector3(.34,1.954,.334),Vector3(.013,.229,.013),BRASS)
	piece(Vector3(.34,1.709,.334),Vector3(.195,.289,.195),"bfae87")
	for y: float in [1.551,1.86]:
		piece(Vector3(.34,y,.334),Vector3(.247,.041,.247),SLATE)
	for x: float in [.245,.435]:
		for z: float in [.239,.429]:
			piece(Vector3(x,1.709,z),Vector3(.02,.291,.02),PLANK)
	for y: float in [1.607,1.807]:
		piece(Vector3(.34,y,.334),Vector3(.205,.014,.205),PLANK)
