extends "res://world/buildings/RooftopHome.gd"
## B2332. 전망길 부채꼴 계단 중간에서 갈라지는 아홉 단과 미닫이문 앞.
const ORIGIN := Vector3(141.74,39.75,-155.52)
const RISE := 1.65/9.
const RUN := .27
const START := .90
const EDGE := .735
const END := START+9*RUN
const STONE := "958b7a"
const RAIL := "526463"
var inverse := Transform3D.IDENTITY

func build(boards: Texture2D) -> void:
	timber = boards
	var axis := Vector3(1.45,0,-2.96).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),ORIGIN)
	inverse = transform.affine_inverse()
	landing()
	stairs()
	hood(1.374,2.357,2.59,.862)
	for x: float in [.492,2.225]:
		piece(Vector3(x,1.054,.065),Vector3(.072,2.08,.152),DARK)
	piece(Vector3(1.36,2.076,.069),Vector3(1.88,.096,.158),ASH)
	piece(Vector3(.276,1.754,.082),Vector3(.168,.24,.168),FRAME)
	piece(Vector3(.276,1.754,.17),Vector3(.133,.199,.145),"ebd7b2")
	for i in 3:
		piece(Vector3(.276,1.685+.068*i,.244),Vector3(.154,.012,.013),FRAME)
	finish_parts()
	finish_tubes(tubes)
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 58.
		child.visibility_range_end_margin = 5.

func landing() -> void:
	# 1 m 남짓 어긋난 계단과 실제 문 사이를 돌판으로 잇는다.
	piece(Vector3(.99,-.166,.54),Vector3(2.454,.359,1.08),"665f57")
	# 돌담 너머로 나오는 참 아래는 집 쪽 석축에서 내민 받침 두 개로 지지한다.
	for x: float in [1.377,2.046]:
		span(Vector3(x,-.889,.44),Vector3(x,-.355,1.007),.136,.123,FRAME)
		piece(Vector3(x,-.372,.715),Vector3(.164,.073,.679),FRAME)
	piece(Vector3(1.495,-.06,1.084),Vector3(1.44,.043,.023),STONE)
	for j in 4:
		for i in 6:
			var shade: String = [STONE,"a29889","9a9183"][(j*j+i*2+j*i)%3]
			piece(Vector3(-.032+.408*i,.024,.135+.27*j),Vector3(.403,.022,.264),shade)
	piece(Vector3(1.36,.046,.168),Vector3(1.711,.024,.091),FRAME)
	for i in 2:
		piece(Vector3(1.36,.059,.147+i*.042),Vector3(1.706,.008,.009),"c1b794")
	for i in 3:
		var plant := MeshInstance3D.new()
		plant.mesh = HareBorder.new().build(i!=1,false)
		plant.position = [Vector3(1.137,-.478,1.241),Vector3(1.489,-.55,1.204),Vector3(-.429,-.924,2.321)][i]
		plant.rotation.y = 1.7*i
		add_child(plant)

func stairs() -> void:
	# 1 단째의 코부터 9 단째까지 경사와 양 끝 수직선을 보존한다.
	var pitch := RISE/RUN
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-pitch,1))
	for x: float in [-.17,EDGE]:
		var mid := (START+RUN+END)*.5
		var top := .086-4*RISE
		piece(Vector3(x,top-.36,mid),Vector3(.101,.72,8*RUN),"817a6d",slope)
		piece(Vector3(x,top+.018,mid),Vector3(.12,.036,8*RUN),STONE,slope)
		piece(Vector3(x,-.124,1.089),Vector3(.115,.492,.162),STONE)
	for i in 9:
		var nose := START+(i+1)*RUN
		for j in 3:
			piece(Vector3(.285-.002*i,.004-i*RISE,nose-.019-.018*j),Vector3(.775,.009,.008),"675f52")
	# 1층 문 앞에서 직각으로 돌아가는 녹청색 쇠 손잡이.
	var line := PackedVector3Array([Vector3(2.146,0,.235),Vector3(2.146,0,1.024),Vector3(1.52,0,1.024),
		Vector3(EDGE,0,1.024),Vector3(EDGE,0,START+RUN),Vector3(EDGE,-4*RISE,2.25),
		Vector3(EDGE,-8*RISE+.055,END-.08)])
	var rail := preload("res://world/roads/Handrail.gd").new(.864,.047,.046,.012)
	rail.run(line)
	rail.finish(self,part_material(RAIL))
	for i in line.size():
		if i==4: # 참 모서리에서 경사가 시작되는 지점은 손잡이만 이어진다.
			continue
		var base := line[i]
		var offset := .035 if i<3 else .122
		tube(tubes,base+Vector3.UP*(.864+offset)*.5,.019,.864-offset,RAIL)
		tube(tubes,base+Vector3.UP*(offset+.011),.047,.024,FRAME)
		tube(tubes,base+Vector3.UP*.828,.025,.036,FRAME)

func floor_at(at: Vector2,ground: float) -> float:
	var p := inverse*Vector3(at.x,0,at.y)
	if p.z<.32 or p.z>=END:
		return ground
	if p.x>-.067 and p.x<.63 and p.z>=START:
		return ORIGIN.y-mini(8,floori((p.z-START)/RUN))*RISE
	if p.x>-.067 and p.x<2.032 and p.z<START:
		return ORIGIN.y+.035
	if p.x>=2.032 and p.x<2.255 and p.z<START and ground>38.:
		return -INF
	if p.x>-.245 and p.x<.849 and p.z>=START and p.z<END-.06:
		return -INF
	if p.x>=.63 and p.x<2.255 and p.z>=START and p.z<1.126:
		return -INF
	return ground
