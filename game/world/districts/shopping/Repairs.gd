extends "res://world/districts/station/CycleYard.gd"
## 지도 동쪽 끝의 자전거 수리점. coast_lots의 모서리 두 점에서 보도 방향을 잡는다.
const LEFT := Vector3(397.035,4.98,-152.231)
const RIGHT := Vector3(391.304,4.98,-149.926)
const RED := "ac3e2d"
const ENAMEL := "27615e"
const PALE := "eee6cd"
const TIRE := "282a2b"
const GLASS := "41525b"
const SILL := "6e7674"
const BORDER := Rect2(-.02,.05,6.18,2.01)
const APRON := Rect2(6.16,-3.73,5.13,5.79)
const BACK_WALL := Rect2(6.12,-3.85,5.36,1.17)
const PARKED := [Vector3(6.82,.025,-1.52),Vector3(7.57,.025,-1.39),
	Vector3(9.31,.025,-1.56),Vector3(10.02,.025,-1.4)]
var pipes: Dictionary = {}
# 차도 턱 밖으로 내려선 뿌리. 전차선 가까이에는 낮은 가지와 수국만 둔다.
const TREES := [
	["shrub",373.86,4.54,-160.02,.76,.62],["ajisai",375.68,4.56,-160.86,1.22,1.32],
	["shrub",377.5,4.53,-161.69,.87,.12],["shrub",378.24,4.53,-162.47,.89,2.21],
	["ajisai",379.19,4.54,-162.8,1.31,-.85],["ajisai",381.03,4.54,-163.58,1.37,-.37],
	["kaki",381.9,4.53,-164.09,.78,1.76],["shrub",382.78,4.55,-164.56,.83,.57],
	["shrub",385.54,4.56,-165.73,.88,1.49],["ajisai",387.37,4.6,-166.54,1.04,.11],
	["ajisai",388.34,4.62,-166.84,1.28,2.9],["shrub",390.1,4.61,-167.8,.78,-.75],
	["shrub",391.03,4.64,-168.17,.88,2.41],["ajisai",392.4,4.67,-168.77,1.41,-.13],
	["kaki",394.62,4.71,-169.94,.95,.51],["shrub",395.5,4.74,-170.41,.81,2.89],
	["shrub",396.43,4.76,-170.78,.76,.45],["ajisai",398.3,4.82,-171.5,1.46,1.28],
	["shrub",403.67,4.72,-174.19,1.08,2.41],["kaki",407.29,4.92,-175.89,.94,1.07],
	["kaki",413.48,5.29,-179.19,.78,.09],["shrub",417.02,5.52,-181.05,1.04,-1.52],
	["kaki",420.6,5.72,-182.86,1.,2.71],["kaki",427.81,6.12,-186.31,.97,.65],
	["shrub",399.16,4.65,-152.85,.92,-.3],["kusu",401.36,4.14,-152.83,.94,1.15],
	["shrub",402.06,4.23,-153.71,.99,.08],["ajisai",402.6,4.29,-154.94,1.32,1.41],
	["shrub",404.39,4.36,-155.83,1.21,2.52],["shrub",388.98,4.51,-143.85,.78,-.21],
	["shrub",390.31,4.46,-143.36,.9,1.34]]


func floor_at(at: Vector2,ground: float) -> float:
	if not bounds.has_point(at):
		return ground
	var q := local_point(at)
	if APRON.has_point(q) or BORDER.has_point(q):
		return LEFT.y
	return ground

func blocked(at: Vector2) -> bool:
	if not bounds.has_point(at):
		return false
	var q := local_point(at)
	if not APRON.merge(BORDER).grow(.22).has_point(q):
		return false
	if q.distance_squared_to(Vector2(4.54,.52))<.176 or q.distance_squared_to(Vector2(.47,.46))<.194:
		return true
	if BACK_WALL.has_point(q) or (q.x<6.41 and q.y<.49) or (q.x>10.79 and q.y<1.42):
		return true
	for x: float in [6.31,8.5,10.99]:
		if q.distance_squared_to(Vector2(x,-.29))<.1024:
			return true
	for i in range(0,bike_edges.size(),2):
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,bike_edges[i],bike_edges[i+1]))<.38*.38:
			return true
	return false

func build_shop(stone: Texture2D) -> void:
	position = LEFT
	var axis := LEFT.direction_to(RIGHT)
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	bounds = Rect2(383.,-156.,16.,14.)
	concrete = stone
	rental = true
	load_type()
	for floor_box: Rect2 in [BORDER,APRON]:
		var c := floor_box.get_center()
		piece(Vector3(c.x,-.438,c.y),Vector3(floor_box.size.x,.876,floor_box.size.y),"938e80")
	# 큰길에서 보는 입면과 옆 골목에 노출되는 서쪽 벽
	piece(Vector3(3.09,1.124,.051),Vector3(6.22,3.39,.112),ENAMEL)
	piece(Vector3(3.09,1.226,.12),Vector3(5.96,2.343,.047),GLASS)
	for x: float in [.095,1.08,2.065,3.05,4.035,5.02,6.07]:
		piece(Vector3(x,1.254,.167),Vector3(.057,2.412,.064),RIM)
	for y: float in [.108,.587,2.041,2.421]:
		piece(Vector3(3.086,y,.166),Vector3(6.02,.062,.069),RIM)
	piece(Vector3(5.507,.325,.178),Vector3(.93,.448,.045),ENAMEL)
	piece(Vector3(5.842,1.098,.25),Vector3(.046,.42,.071),PALE)
	piece(Vector3(5.505,1.595,.188),Vector3(.514,.231,.028),PAPER)
	letter("営業中",Vector3(5.505,1.597,.205),.127,RED)
	piece(Vector3(3.09,2.985,.12),Vector3(6.433,.94,.196),PALE)
	for h: float in [2.552,3.412]:
		piece(Vector3(3.09,h,.23),Vector3(6.44,.057,.056),RED)
	letter("坂 道 自 転 車 店",Vector3(3.09,2.982,.227),.468,ENAMEL)
	piece(Vector3(3.1,2.504,.788),Vector3(6.449,.09,1.608),RED,Basis(Vector3.RIGHT,.166))
	piece(Vector3(3.1,2.284,1.552),Vector3(6.435,.201,.054),RED)
	letter("修 理　・　空 気 入 れ　・　貸 自 転 車",Vector3(3.1,2.282,1.584),.125,PALE)
	for x: float in [.09,3.05,6.12]:
		span(Vector3(x,1.984,.136),Vector3(x,2.321,1.507),.032,.031,SILL)
	# 위층은 가게 폭에 맞춘 두 짝 창, 왼쪽에 덧문을 모은다.
	piece(Vector3(3.09,4.259,.048),Vector3(6.214,1.746,.109),PAPER)
	for x: float in [1.57,4.59]:
		piece(Vector3(x,4.154,.107),Vector3(2.273,1.275,.053),GLASS)
		for dx: float in [-1.113,0.,1.113]:
			piece(Vector3(x+dx,4.157,.154),Vector3(.053,1.285,.065),SILL)
		for y: float in [3.526,4.051,4.792]:
			piece(Vector3(x,y,.157),Vector3(2.306,.048,.064),SILL)
		for j in range(12):
			piece(Vector3(x-.756,3.616+j*.099,.208),Vector3(.703,.087,.063),IRON)
		piece(Vector3(x,4.836,.333),Vector3(2.55,.062,.606),SILL,Basis(Vector3.RIGHT,.125))
	for x: float in [.13,6.035]:
		tube(pipes,Vector3(x,2.501,.252),.051,5.163,SILL)
	piece(Vector3(3.09,5.131,.25),Vector3(6.57,.123,.579),SILL)
	piece(Vector3(6.155,1.17,-1.907),Vector3(.132,3.23,3.94),ENAMEL)
	for j in range(22):
		piece(Vector3(6.23,1.284,-.087-.178*j),Vector3(.031,2.57,.043),IRON)
	air_stand()
	rack()
	bicycles(PARKED,[.076,-.115,.08,-.032])
	for i in range(4):
		wheel(Vector3(.74+1.184*i,1.409,.265),i)
	finish_tubes(pipes)
	finish_parts()
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 128.

func wheel(center: Vector3,index: int) -> void:
	for i in range(32):
		var a := Vector3(cos(TAU*i/32.),sin(TAU*i/32.),0.)
		var b := Vector3(cos(TAU*(i+1)/32.),sin(TAU*(i+1)/32.),0.)
		span(center+a*.343,center+b*.343,.048,.046,TIRE)
		span(center+a*.311,center+b*.311,.027,.021,RIM)
		if index%2==0 and i%2==0:
			piece(center+a*.156,Vector3(.312,.007,.009),PALE,Basis(Vector3.BACK,TAU*i/32.))
	if index%2==0:
		tube(pipes,center,.052,.082,SILL,0,PI*.5)
	piece(center+Vector3(0,.463,0),Vector3(.026,.273,.03),RIM)
	piece(center+Vector3(.221,-.301,.044),Vector3(.219,.117,.026),PAPER)
	letter("6,800円" if index%2==0 else "2,400円",center+Vector3(.221,-.301,.059),.047,INK,0,13.)

func rack() -> void:
	piece(Vector3(8.74,.92,-3.513),Vector3(5.26,1.93,.148),IRON)
	for h: float in [.32,1.43]:
		piece(Vector3(8.74,h,-3.413),Vector3(5.23,.088,.074),RIM)
	for x: float in [6.31,8.5,10.99]:
		for z: float in [-3.39,-.29]:
			piece(Vector3(x,1.087,z),Vector3(.081,2.24,.083),IRON)
		span(Vector3(x,2.05,-3.74),Vector3(x,2.352,.129),.074,.084,IRON)
		span(Vector3(x,1.663,-.29),Vector3(x,2.258,-1.063),.061,.061,IRON)
	for j in range(42):
		piece(Vector3(6.157+j*.125,2.259,-1.807),Vector3(.128,.038 if j%2 else .071,3.935),RIM,Basis(Vector3.RIGHT,-.078))
	piece(Vector3(8.746,2.322,.148),Vector3(5.343,.19,.085),SILL)
	piece(Vector3(8.517,1.773,-.2),Vector3(.38,.68,.058),ENAMEL)
	letter("貸\n自\n転\n車",Vector3(8.517,1.771,-.164),.118,PALE)

func air_stand() -> void:
	# 무료 공기 주입기와 손잡이에서 발판으로 늘어진 고무 호스
	var at := Vector3(4.54,0,.52)
	piece(at+Vector3.UP*.031,Vector3(.41,.062,.254),TIRE)
	tube(pipes,at+Vector3.UP*.455,.062,.85,RED)
	tube(pipes,at+Vector3.UP*.904,.028,.21,RIM)
	tube(pipes,at+Vector3.UP, .033,.471,TIRE,PI*.5)
	tube(pipes,at+Vector3(0,.741,.043),.092,.111,TIRE,0.,PI*.5)
	tube(pipes,at+Vector3(0,.741,.102),.075,.023,PALE,0.,PI*.5)
	span(at+Vector3(0,.741,.118),at+Vector3(-.03,.789,.118),.006,.009,RED)
	var last := at
	for i in range(23):
		var t := i/22.
		var p := at+Vector3(.39*sin(t*PI)+.097*t,.145+.89*sin(t*PI*.57),.082*t)
		if i>0:
			span(last,p,.022,.022,TIRE)
		last = p
	piece(Vector3(4.537,.796,.179),Vector3(.798,.282,.026),PALE)
	letter("空気入れ 無料",Vector3(4.537,.802,.198),.098,RED,0,16.)
	piece(Vector3(5.499,1.201,.188),Vector3(.533,.32,.032),ENAMEL)
	letter("9:00 – 18:00",Vector3(5.499,1.268,.211),.069,PALE,0,15.)
	letter("水曜 定休",Vector3(5.499,1.14,.211),.071,PALE,0,15.)
	var plant := MeshInstance3D.new()
	plant.mesh = preload("res://world/buildings/Border.gd").new().build(true)
	plant.position = Vector3(.47,0,.46)
	plant.scale = Vector3.ONE*1.15
	add_child(plant)
	# 앞마당 끝의 바퀴 받침과 뒤쪽 보관 번호.
	for j in range(PARKED.size()):
		var p: Vector3 = PARKED[j]
		var plate := Vector3(p.x,1.268,-3.423)
		piece(plate,Vector3(.278,.182,.038),PALE)
		letter("0%d"%(j+1),plate+Vector3.BACK*.024,.116,ENAMEL,0,21.)
		for s: float in [-1.,1.]:
			piece(p+Vector3(.067*s,.031,-.556),Vector3(.033,.088,.57),SILL)
