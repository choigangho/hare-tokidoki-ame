extends "res://world/buildings/Structure.gd"
## 음반 가게 아래쪽 두 도로가 겹친다. 지도의 중심선 대신 바깥 포장 끝을 따른다.
const EDGE := [
	Vector3(-19.95,31.77,-125.93),Vector3(-18.39,31.394,-125.7),
	Vector3(-16.54,30.951,-125.12),Vector3(-14.57,30.619,-124.5),
	Vector3(-12.61,30.339,-123.89),Vector3(-10.65,30.12,-123.28),
	Vector3(-9.58,30.04,-122.93),Vector3(-7.79,29.835,-122.11),
	Vector3(-5.96,29.674,-121.27),Vector3(-4.13,29.55,-120.425),
	Vector3(-2.3,29.43,-119.58),Vector3(-.465,29.31,-118.74),
	Vector3(1.365,29.185,-117.9),Vector3(3.49,29.059,-116.92)]
const TREES := [
	# 과수원 끝. 벤치 정면에는 낮은 풀만 두어 건너편 지붕을 가리지 않는다.
	["kaki",-40,30.94,-119,1.12,.27],["kusu",-38,30.75,-113,.94,.61],
	["lemon",-34,30.79,-119,1.29,.17],["lemon",-34,30.34,-113,1.08,-1.16],
	["lemon",-32,30.32,-116,1.25,.97],["lemon",-30,30.71,-119,1.17,1.67],
	["lemon",-30,28.37,-113,1.09,-.51],["lemon",-28,28.62,-116,1.04,-1.28],
	["shrub",-26,29.12,-119,.84,-.8],["shrub",-28,29.82,-119,.64,1.9],
	["meadow",-24,28.8,-119,1.47,2.3],["meadow",-22,29.42,-122,1.24,.19],
	["shrub",-20,28.89,-122,.72,-.3],["ajisai",-24,30.22,-122,1.38,.8],
	["kusu",-6,31.32,-126.76,.79,1.43],["lemon",-10,31.59,-127.6,.8,2.07],
	["shrub",-12,31.31,-127.2,.45,.37],["ajisai",-11,31.23,-126.9,1.32,.2],
	["shrub",-9,30.88,-126.14,.49,-.29],["fern",-8,30.48,-125.68,1.66,.48],
	["ajisai",-7,30.36,-125.22,1.44,2.7],["shrub",-6,30.52,-124.76,.46,-.6],
	["lemon",-3,31.7,-124.38,.89,2.3],["shrub",-4,31.03,-123.84,.57,.86],
	["ajisai",-2,31.14,-122.92,1.32,1.7],["shrub",-1,30.93,-122.46,.42,1.8],
	["kaki",.0,31.65,-123.,.85,1.09],["ajisai",1,31.04,-121.54,1.19,-.31],
	["shrub",2,30.77,-121.08,.55,2.1],["lemon",-14,28.39,-122.8,.77,.2],
	["shrub",-15,29.01,-124.1,.53,.54],["ajisai",-13,29.05,-123.5,1.45,2.],
	["lemon",-9,28.,-121.14,.74,-.46],["shrub",-10,28.79,-122.6,.51,1.34]
]
const PAINT := "cdc9b6"
const FOOT := "75776e"
const IRON := "494844"
var pipes := {}
var stone: Material

func part_material(tint: String) -> Material:
	return stone if tint=="stone" else super.part_material(tint)

func pipe(a: Vector3,b: Vector3,radius: float,tint: String) -> void:
	var up := a.direction_to(b)
	var axis := up.cross(Vector3.BACK).normalized()
	var basis_pipe := Basis(axis*radius,up*(a.distance_to(b)+.004),axis.cross(up)*radius)
	if not pipes.has(tint):
		pipes[tint] = []
	pipes[tint].append(Transform3D(basis_pipe,(a+b)*.5))

func build(masonry: Material,edge: PackedVector2Array) -> void:
	stone = masonry
	for i in range(EDGE.size()):
		var a: Vector3 = EDGE[i]
		edge.append(Vector2(a.x,a.z))
		tube(pipes,a+Vector3.UP*.51,.041,.86,PAINT)
		tube(pipes,a+Vector3.UP*.125,.068,.076,FOOT)
		tube(pipes,a+Vector3.UP*.938,.044,.02,FOOT)
		if i==EDGE.size()-1:
			break
		var b: Vector3 = EDGE[i+1]
		var along := a.direction_to(b)
		var outer := along.cross(Vector3.UP).normalized()
		var mid := (a+b)*.5
		# 바깥 면을 수직으로 내려 경사로 밑의 삼각형 틈을 가린다.
		var level := Vector3(along.x,0,along.z).normalized()
		var axes := Basis(level,Vector3.UP,outer)
		var slope := Basis(along,outer.cross(along),outer)
		var length := a.distance_to(b)
		var count := ceili(length/.48)
		for j in range(count):
			var p := a.lerp(b,(j+.5)/count)
			piece(p-Vector3.UP*1.04,Vector3(length/count+.03,1.98,.196),"stone",axes)
			piece(p-Vector3.UP*.059,Vector3(length/count-.006,.318,.237),"a09888",slope)
		for h: float in [.315,.596,.87]:
			var offset := Vector3.UP*h-outer*.046
			pipe(a+offset,b+offset,.027,PAINT)
			for sign_side: float in [-1.,1.]:
				var join := mid+along*sign_side*(length*.5-.052)+offset
				pipe(join-along*.04,join+along*.04,.033,FOOT)
		if i in [1,4,6,9,12]:
			grate(mid-outer*.272,slope)
	finish_parts()
	finish_tubes(pipes,12)

func grate(center: Vector3,axes: Basis) -> void:
	piece(center,Vector3(.58,.042,.259),IRON,axes)
	for i in range(16):
		piece(center+axes*Vector3((i-7.5)*.036,.026,0),Vector3(.013,.012,.25),FOOT,axes)
	for i in range(3):
		piece(center+axes*Vector3(0,.026,(i-1)*.12),Vector3(.58,.013,.013),FOOT,axes)
