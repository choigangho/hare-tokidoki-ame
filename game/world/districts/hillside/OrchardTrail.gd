extends RefCounted
## LN064와 LN047 사이 완만한 등성이. 양 끝의 디딤돌만 기존 보행면을 덮는다.
const LINE := [Vector2(66.18,-159.015),Vector2(66.98,-159.17),Vector2(69.72,-158.65),
	Vector2(71.5,-158.5),Vector2(74.125,-156.5),Vector2(76.75,-155.625),
	Vector2(80.33,-152.57),Vector2(83.75,-149),Vector2(85,-148),Vector2(87.66,-147.83),Vector2(89.42,-147.64)]
var stones: Array[Transform3D] = []
var sizes: Array[Vector3] = []

func join_stairs(hill: Node3D,record: Dictionary,points: Array,west: bool) -> void:
	var first := 40 if west else 20
	var last := 43 if west else 22
	hill.fence(points.slice(0,first+1))
	hill.fence(points.slice(last))
	for i in range(first,last):
		var lip: Array = record.lips[i]
		var next: Array = record.lips[i+1]
		var top: float = float(next[5])-.045 if west else float(lip[5])+.226
		var a := Vector3(lip[3],top,-lip[4])
		var b := Vector3(next[3],top,-next[4])
		var along := a.direction_to(b)
		var out := Vector3.UP.cross(along)
		var axes := Basis(along,Vector3.UP,-out)
		var extent := Vector3(a.distance_to(b)+.012,.61,.391)
		var center := (a+b)*.5+out*.176
		stone(hill,center,extent,axes)
		if west and i<last-1:
			stone(hill,center+out*.365-Vector3.UP*.15,extent,axes)

func stone(hill: Node3D,center: Vector3,extent: Vector3,axes: Basis) -> void:
	hill.piece(center-Vector3.UP*.305,extent,"west_landing",axes)
	stones.append(Transform3D(axes,center))
	sizes.append(extent)

func floor_at(p: Vector2,h: float) -> float:
	var level := -INF
	for i in stones.size():
		var delta := Vector3(p.x,stones[i].origin.y,p.y)-stones[i].origin
		var local := delta*stones[i].basis
		if absf(local.x)<=sizes[i].x*.5+.009 and absf(local.z)<=sizes[i].z*.5+.046:
			level = maxf(level,stones[i].origin.y)
	return level if is_finite(level) else h

# 지붕 쪽 급경사에 닿기 전, 밭 가장자리의 마지막 흙단을 따른다.
const RIM := [[69.,156.,54.93],[70.5,155.375,54.884],[72.,154.75,54.855],
	[73.5,154.,54.91],[75.,153.25,54.903],[75.75,152.875,54.88],[76.5,152.375,54.825],[78.,151.5,54.818],
	[79.5,150.75,54.823],[81.,149.5,54.731],[82.25,148.5,54.883],[83.5,147.625,54.774],
	[84.875,146.875,55.025],[86.25,146.375,55.258],[87.5,146.125,55.385]]
const LEMONS := [
	[68.75,161.25,55.891],[71.25,160.75,55.781],[73.75,159.75,55.591],
	[76.25,158.25,55.587],[78.75,156.75,55.455],[81.25,155.5,55.487],
	[83.5,153.625,55.513],[71.25,156.375,55.125],[75.5,154.125,55.018],[79.125,151.75,54.947]]
var plants: Array = []

static func distance_to_path(p: Vector2) -> float:
	var d := INF
	for i in range(1,LINE.size()):
		d = minf(d,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,LINE[i-1],LINE[i])))
	return sqrt(d)

func garden(hill: Node3D,ground: Callable) -> void:
	var edge: Array = [RIM[0]]
	for i in range(1,RIM.size()):
		var a: Array = RIM[i-1]
		var b: Array = RIM[i]
		if Vector3(a[0],a[1],a[2]).distance_to(Vector3(b[0],b[1],b[2]))>1.65:
			edge.append([(a[0]+b[0])*.5,(a[1]+b[1])*.5,(a[2]+b[2])*.5])
		edge.append(b)
	hill.fence(edge,false,false,true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64047
	for tree: Array in LEMONS:
		plants.append(["lemon",tree[0],tree[2]-.06,-tree[1],rng.randf_range(.86,1.14),rng.randf()*TAU])
		hill.farm_trees.append(Vector2(tree[0],-tree[1]))
	# 길섶에 핀 흰 들꽃과 강아지풀. 지면을 따라 군락 사이를 띄우고 흙길 한가운데는 비운다.
	for i in range(1,LINE.size()):
		var a: Vector2 = LINE[i-1]
		var b: Vector2 = LINE[i]
		var side := a.direction_to(b).orthogonal()
		for j in range(roundi(18.*a.distance_to(b))):
			var at := a.lerp(b,rng.randf())+side*rng.randf_range(.57,2.34)*(-1. if j%2 else 1.)
			if at.x<68.55 or at.x>87.65 or distance_to_path(at)<.54:
				continue
			var h: float = ground.call(at)
			if not is_finite(h) or h<54.75 or h>56.14:
				continue
			var patch := sin(at.x*2.37+at.y*.88)+cos(at.y*3.31)
			if patch<-.64:
				continue
			var species := "meadow" if patch>1.05 else ("foxtail" if j%3==1 else "sedge")
			plants.append([species,at.x,h-.056,at.y,rng.randf_range(.52,1.02),rng.randf()*TAU])

# N185. 계단 오른쪽 돌담 뒤, 낮은 풀 사이로 중간과 위쪽에만 키 큰 관목이 모인다.
func bank(hill: Node3D,plants: Array) -> void:
	var roots := [
		Vector3(85.53,47.59,-126.38),Vector3(85.48,47.82,-126.88),
		Vector3(85.66,48.05,-127.42),Vector3(85.49,48.36,-128.14),
		Vector3(85.54,48.56,-128.65),Vector3(85.25,48.78,-129.38),
		Vector3(85.08,49.01,-130.02),Vector3(85.04,49.23,-130.55)]
	for i in roots.size():
		var root: Vector3 = roots[i]
		var rise := .64 if i in [3,6] else .14
		var fork := root+Vector3(-.08,rise,.11*sin(i))
		hill.span(root-Vector3.UP*.29,fork,.053,.046,"544334")
		for j in 5:
			var angle := 2.4*j+.83*i
			var tip := fork+Vector3(.29*cos(angle),.13*j-.26,.31*sin(angle))
			hill.span(fork,tip,.022,.021,"64533d")
			plants.append(["shrub",tip.x,tip.y,tip.z,.34+.115*cos(i+j),angle])
		for j in 3:
			var p := root+Vector3(-.17-.09*sin(j+i),-.12+.09*cos(i*j),.17*(j-1))
			plants.append(["shrub",p.x,p.y,p.z,.208+.083*sin(i+j),i*.74+j])
	stair_edge(hill,plants)
	hedge(hill,plants)

# N185 골목에서 아랫집 지붕을 가리는 울타리. 난간 바깥 비탈의 뿌리 높이는 추정.
func hedge(hill: Node3D,plants: Array) -> void:
	for i in 6:
		var t := i/5.
		var foot := Vector3(84.78+2.28*t,46.34-.21*t,-123.47+1.42*t)
		var height := 3.81+.34*sin(i*1.64)-.31*t
		var tip := foot+Vector3(.075*cos(i),height,.082*sin(i))
		hill.span(foot-Vector3.UP*1.85,tip,.084,.079,"544334")
		# 낮은 곁가지는 지붕 쪽으로 뻗어 골목 쪽 난간을 비운다.
		for k in 3:
			var limb := foot+Vector3(-.19+.09*sin(i),.66+.55*k,.24)
			hill.span(foot.lerp(tip,.11+.13*k),limb,.024,.021,"544334")
			plants.append(["shrub",limb.x,limb.y-.15,limb.z,.42+.06*cos(i+k),i+k*.87])
		for j in 8:
			var f := j/8.
			var angle := 2.4*j+i*.77
			var twig := foot.lerp(tip,f)
			var end := twig+Vector3(.17*cos(angle),.26,.17*sin(angle))
			hill.span(twig,end,.027,.024,"64533d")
			plants.append(["shrub",end.x,end.y-.21,end.z,.49-.19*f*f+.05*sin(i+j),angle])


# N185와 N191 사이. 사진에 가린 골판 뒤쪽과 전주 높이는 추정.
const POST := Vector3(85.09,47.44,-126.67)
const SCREEN := Rect2(83.177,-128.9,.058,2.47)

func edge_blocked(at: Vector2) -> bool:
	return at.distance_squared_to(Vector2(POST.x,POST.z))<.32*.32 or SCREEN.grow(.145).has_point(at)

func stair_edge(hill: Node3D,plants: Array) -> void:
	var pipes := {}
	hill.tube(pipes,POST+Vector3.UP*3.82,.157,8.48,"858988")
	hill.tube(pipes,POST+Vector3.UP*.02,.202,.62,"706d63")
	for y: float in [.52,1.04,1.59,2.68,6.64,7.63]:
		hill.tube(pipes,POST+Vector3.UP*y,.166,.034,"575a55")
		hill.piece(POST+Vector3(-.163,y,.02),Vector3(.043,.064,.076),"757669")
	hill.tube(pipes,POST+Vector3(.065,3.37,.156),.021,6.83,"585851")
	hill.piece(POST+Vector3(-.145,1.32,.078),Vector3(.012,.361,.103),"cbc6ad",Basis(Vector3.UP,.5))
	hill.piece(POST+Vector3.UP*7.55,Vector3(1.56,.077,.078),"514d46")
	for side: float in [-1.,1.]:
		hill.tube(pipes,POST+Vector3(side*.64,7.68,0),.048,.21,"77796c")
	hill.finish_tubes(pipes,20)
	for i in 3:
		var mid := Vector3(SCREEN.get_center().x,47.25+i*.29,-126.84-.82*i)
		hill.piece(mid+Vector3.UP*.63,Vector3(.033,1.75,.822),"986156" if i!=1 else "88564d")
		for j in 16:
			var rib := mid+Vector3(.018,.63,(j-7.5)*.05125)
			hill.piece(rib,Vector3(.029,1.75,.019),"b67964" if j%5 else "834e43")
			if j%4==0:
				for y: float in [-.41,.49]:
					hill.piece(rib+Vector3(.019,y,0),Vector3(.014,.021,.022),"533931")
		hill.piece(mid+Vector3.UP*1.518,Vector3(.084,.043,.843),"56534d")
		hill.piece(mid+Vector3(0,.6,.398),Vector3(.069,1.84,.04),"764836")
		hill.piece(mid-Vector3.UP*.27,Vector3(.132,.32,.825),"ridge_stone")
		for j in 5:
			var root := mid+Vector3(-.43,-.36,.24*sin(i+j))
			var tip := root+Vector3(.16,1.74+.16*j,.16*cos(j*2.4))
			hill.span(root,tip,.033,.027,"584738")
			plants.append(["shrub",tip.x,tip.y,tip.z,(.28 if i==0 else .51)+.08*cos(i+j),i+j*.92])
