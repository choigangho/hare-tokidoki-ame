extends RefCounted
## B2271 아래, 길 쪽으로 튀어나온 옹벽 위의 작은 꽃밭.
const LEVEL := 33.6
const RIM := [Vector3(63.91,33.66,-85.39),Vector3(62.84,33.76,-85.32),
	Vector3(62.12,33.62,-84.62),Vector3(61.37,LEVEL,-83.987),
	Vector3(60.43,LEVEL,-85.158),Vector3(59.49,LEVEL,-86.329),
	Vector3(58.345,LEVEL,-87.36)]
const BED := Vector3(59.806,LEVEL,-89.29)
const ALONG := Vector3(.653,0,-.7574)
const SIDE := Vector3(.7574,0,.653)
const FRAME := Basis(ALONG,Vector3.UP,SIDE)
const LIP := "9d9586"
const POST := "537374"
const PAINT := "758e89"
const STEP := Rect2(63.33,-87.77,.54,1.24)
const STEP_SLOPE := .079
const STEP_MID := LEVEL+.114

static func step_height(z: float) -> float:
	return STEP_MID-(z-STEP.get_center().y)*STEP_SLOPE

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,LEVEL,at.y)-BED
	return (absf(d.dot(ALONG))<1.22 and absf(d.dot(SIDE))<.816) or preload("res://world/districts/harbor/PortTap.gd").blocked(at)

static func build(hill: Node3D) -> void:
	var tap := preload("res://world/districts/harbor/PortTap.gd").new()
	hill.add_child(tap)
	tap.build(hill.aggregate)
	# 길과 화단의 높이 차가 계속 달라지므로 가운데 디딤판은 길의 절반만 기울인다.
	var slope := Basis(Vector3.RIGHT,atan(STEP_SLOPE))
	var center := Vector3(STEP.get_center().x,STEP_MID,STEP.get_center().y)
	hill.piece(center-slope.y*.187,Vector3(STEP.size.x,.374,STEP.size.y/slope.z.z),"938e80",slope)
	hill.piece(center+Vector3.LEFT*.19,Vector3(.076,.005,STEP.size.y-.09),"nosing",slope)
	var bounds := Rect2(Vector2(RIM[0].x,RIM[0].z),Vector2.ZERO)
	for i in RIM.size():
		var a: Vector3 = RIM[i]
		bounds = bounds.expand(Vector2(a.x,a.z))
		hill.piece(a+Vector3.UP*.129,Vector3(.106,.044,.106),POST)
		hill.piece(a+Vector3.UP*.546,Vector3(.05,.853,.05),POST)
		hill.piece(a+Vector3.UP*.978,Vector3(.068,.028,.068),PAINT)
		if not i:
			continue
		var b: Vector3 = RIM[i-1]
		hill.span(a-Vector3.UP*.062,b-Vector3.UP*.062,.154,.374,LIP)
		for y: float in [.238,.938]:
			hill.span(a+Vector3.UP*y,b+Vector3.UP*y,.042,.04,POST)
		var count := ceili(a.distance_to(b)/.133)
		for j in range(1,count):
			hill.piece(a.lerp(b,float(j)/count)+Vector3.UP*.588,Vector3(.015,.692,.015),PAINT)
	hill.rails.append(PackedVector3Array(RIM))
	hill.limits.append(bounds.grow(.35))
	var pot := Vector3(63.306,LEVEL,-88.06)
	hill.tile_beds.append(["bloom",pot.x,pot.y,pot.z,.93,1.16])
	hill.porch_pots.append(pot)
	# 돌담 위 흙이 솟은 삼각형은 낮은 화단으로 감싼다.
	hill.piece(BED+Vector3.UP*.054,Vector3(1.934,.378,1.09),"554337",FRAME)
	for sign_side: float in [-1.,1.]:
		for i in 4:
			var p := BED+SIDE*.589*sign_side+ALONG*((i-1.5)*.528)
			hill.piece(p+Vector3.UP*.086,Vector3(.523,.414,.098),LIP,FRAME)
		for i in 2:
			var p := BED+ALONG*sign_side*1.011+SIDE*((i-.5)*.54)
			hill.piece(p+Vector3.UP*.086,Vector3(.088,.414,.535),LIP,FRAME)
	for plant: Array in [["lemon",.25,-.21,.71],["ajisai",-.59,.21,.83],
			["sedge",-.19,.36,.82],["sedge",.32,.41,.57],["sedge",.77,-.27,.89],["ajisai",.64,.28,.68],["shrub",-.61,-.29,.42]]:
		var root := BED+ALONG*float(plant[1])+SIDE*float(plant[2])
		hill.tile_beds.append([plant[0],root.x,LEVEL+.223,root.z,plant[3],root.x*4.])
	hill.tile_beds.append_array([["shrub",62.96,33.71,-84.94,.45,1.3],
		["sedge",63.45,33.73,-85.09,.81,.9],["shrub",62.57,33.65,-84.54,.39,2.7]])
