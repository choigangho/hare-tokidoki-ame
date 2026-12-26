extends Node3D
## 학교 밑 타일 길의 소품. N154·N136·N129·N116 사진에서 자리를 재고 모양은 tools/mesh/street_tile.py가 만든다.
## 석축에 붙는 것은 그 자리의 돌면을 재어 붙이므로 TilePath.gd와 SchoolPass.gd가 벽을 세운 다음에 부른다.
## 알림판과 종이 안내의 글, 자전거 자리의 앞뒤 순서는 지어낸 것이다.
const Steps := preload("res://world/districts/east/StepsProps.gd")
const WALL_STEP := .187
const LANE: Array = preload("res://world/districts/east/SchoolPass.gd").LANE
const FENCE_TOP := 19.5
# 체육관 쪽 턱 위의 철망(SchoolPass.gd의 EAST_LINE에서 30 cm 안쪽)
const FENCE := [Vector2(242.45,-157.),Vector2(242.22,-160.),Vector2(242.15,-163.),Vector2(242.35,-166.),Vector2(242.75,-167.6),Vector2(243.35,-169.75)]
var level_of: Callable
var gear: HareStreetProps
var marks: HareMarks
var feet: Array[Vector3] = []
var faces := {}

func build(height: Callable) -> void:
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "TileLaneGear"
	add_child(gear)
	marks = HareMarks.new(154)
	marks.name = "TileLaneMarks"
	marks.ground = height
	add_child(marks)
	house_wall()
	wall_pipes()
	weep_holes()
	parked()
	lane_iron()
	fence()
	gym_wall()
	west_tree()
	wires()
	gear.finish()
	marks.finish()
	faces.clear()

func ground(x: float,z: float,fallback: float) -> Vector3:
	var y: float = level_of.call(Vector2(x,z))
	return Vector3(x,y if is_finite(y) else fallback,z)

func house() -> Transform3D:
	return Transform3D(Basis(Steps.HOUSE_S,Vector3.UP,Steps.HOUSE_S.cross(Vector3.UP)),Steps.HOUSE_NW)

# 쌓은 돌은 하나하나 튀어나온 정도가 다르다. 길에서 벽으로 쏜 선이 닿는 자리를 돌려준다.
func stone(label: String,from: Vector3,way: Vector3,fallback: Vector3) -> Vector3:
	if not faces.has(label):
		var found := []
		for node: MeshInstance3D in get_parent().find_children(label+"*","MeshInstance3D",true,false):
			# 촬영에서는 먼 벽의 모양을 비워 둔다(tests/Shots.gd).
			if node.mesh:
				found.append([node.global_transform,node.mesh.generate_triangle_mesh()])
		faces[label] = found
	var best := fallback
	var near := INF
	for item: Array in faces[label]:
		var at: Transform3D = item[0]
		var hit: Dictionary = (item[1] as TriangleMesh).intersect_ray(at.affine_inverse()*from,at.basis.inverse()*way)
		if not hit.is_empty() and from.distance_to(at*(hit.position as Vector3))<near:
			best = at*(hit.position as Vector3)
			near = from.distance_to(best)
	return best

# 갈색 집의 길 쪽 벽: 인입 상자, 검은 통, 홈통, 알림판, 골목등
func house_wall() -> void:
	var front := house()
	var hang := func(key: String,at: Vector3,yaw := 0.) -> void:
		gear.put(key,front*Transform3D(Basis(Vector3.UP,yaw),at))
	hang.call("school_bell_boxes",Vector3(8.02,16.60,.10))
	hang.call("school_wall_drum",Vector3(.02,16.70,.10))
	hang.call("school_downspout",Vector3(4.44,14.36,.10))
	HareWeatherSound.spout(self,front*Vector3(4.44,14.46,.20))
	hang.call("school_cork_board",Vector3(7.12,14.56,.10))
	hang.call("school_tube_lamp",Vector3(11.35,16.72,.15),.35)
	var out := front.basis.z
	marks.put("rust",front*Vector3(4.44,16.05,.10),out,Vector2(.16,.6),.8)
	marks.put("drip",front*Vector3(8.02,16.38,.10),out,Vector2(.6,1.2),.8)

# 돌면을 따라 눕힌 관. foot은 길 쪽에서 본 관의 아래 끝, out은 벽이 바라보는 쪽이다.
func wall_pipe(key: String,label: String,foot: Vector3,out: Vector3,tall: float) -> void:
	var start := foot+out*1.1
	var low := stone(label,start+Vector3.UP*.15,-out,foot)
	var high := stone(label,start+Vector3.UP*(tall-.25),-out,foot-out*tall*.08)
	var up := low.direction_to(high)
	# 가장 튀어나온 돌에 관이 파묻히지 않을 만큼만 띄운다.
	var push := 0.
	for i in 25:
		var h := lerpf(.1,tall-.25,i/24.)
		var hit := stone(label,start+Vector3.UP*h,-out,low)
		var line := low+up*((h-.15)/up.y)
		push = maxf(push,(hit-line).dot(out))
	var side := up.cross(out).normalized()
	var turn := Basis(side,up,side.cross(up))
	var at := low-up*(.15/up.y)+out*(push-.035)
	gear.put(key,Transform3D(turn,Vector3(at.x,foot.y,at.z)))
	feet.append(foot+out*.10)

func wall_pipes() -> void:
	var east := Vector3.LEFT
	var west := Vector3.RIGHT
	wall_pipe("school_wall_pipe","TileStoneWest",ground(241.36,-149.1,14.9),west,3.0)
	wall_pipe("school_wall_pipe","PassStoneEast",ground(241.93,-159.3,15.6),east,3.0)
	wall_pipe("school_wall_pipe_low","PassStoneEast",ground(241.85,-163.8,16.2),east,1.7)
	wall_pipe("school_wall_pipe_tall","PassStoneWest",ground(240.3,-159.1,15.5),west,6.9)

# 석축의 물구멍. 관 토막이 돌 사이에서 조금 나오고 밑으로 물때가 흐른다.
func weep_holes() -> void:
	for spot: Array in [["PassStoneEast",-155.6,1.25],["PassStoneEast",-156.9,2.35],["PassStoneEast",-157.6,1.05],["PassStoneEast",-158.7,2.10],["PassStoneEast",-160.9,1.45],["PassStoneEast",-162.7,2.20],["PassStoneEast",-163.6,1.10],["TileStoneWest",-146.4,1.7],["TileStoneWest",-150.6,1.5]]:
		var east: bool = spot[0]=="PassStoneEast"
		var out := Vector3.LEFT if east else Vector3.RIGHT
		var foot := ground(241.3 if spot[0]=="PassStoneEast" else 242.5,spot[1],15.)
		var from := foot+Vector3.UP*(spot[2] as float)
		var hit := stone(spot[0],from,-out,Vector3.INF)
		if not hit.is_finite():
			continue
		gear.put("school_weep",Transform3D(Basis(Vector3.UP,PI*.5*(-1. if east else 1.)),hit+out*.004))
		marks.put("drip",hit+out*.03-Vector3.UP*.03,out,Vector2(.18,.7),.75)

func bike(key: String,x: float,z: float,yaw: float,tint := "ffffff",lean := 0.) -> void:
	var foot := ground(x,z,15.)
	var pitch := Basis(Vector3.RIGHT,atan(WALL_STEP))
	var turn := pitch*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lean)
	gear.put(key,Transform3D(turn,foot+Vector3.UP*.02),tint)
	for d: float in [-.42,.42]:
		var p := foot+turn.x*d
		feet.append(Vector3(p.x,foot.y,p.z))

# 동쪽 석축 밑에 세운 자전거(N129·N136)와 기둥 옆 한 대(N116)
# 자전거 칠은 화면에서 옅어지는 만큼 진하게 준다.
func parked() -> void:
	bike("school_bike_white",241.75,-156.35,1.42)
	bike("bike_city",241.63,-158.25,1.70,"07177a")
	bike("school_bike_blue",241.45,-160.9,1.70)
	bike("bike_city",241.80,-166.35,1.50,"b35e04")

# 길 가운데의 쇠 격자 뚜껑, 어귀 손잡이, 철망에 걸어 둔 공기 펌프
func lane_iron() -> void:
	for p: Vector2 in [Vector2(241.80,-153.1),Vector2(241.25,-158.65),Vector2(241.28,-163.85),Vector2(242.02,-171.2),Vector2(242.75,-174.3)]:
		var mid := ground(p.x,p.y,16.5)
		var rise := (ground(p.x,p.y-.5,mid.y).y-ground(p.x,p.y+.5,mid.y).y)
		# 걷는 바닥은 12.5cm 칸이라 2cm까지 어긋난다. 통로에서는 타일과 같은 높이표를 쓴다.
		for i in LANE.size()-1:
			var a: Vector3 = LANE[i]
			var c: Vector3 = LANE[i+1]
			if p.y<=a.z and p.y>c.z:
				mid.y = lerpf(a.y,c.y,(p.y-a.z)/(c.z-a.z))
				rise = (c.y-a.y)/(a.z-c.z)
		gear.put("school_grate",Transform3D(Basis(Vector3.RIGHT,atan(rise)),mid+Vector3.UP*(.066 if p.y>-155. else .032)))
	var a := ground(240.72,-168.35,17.3)
	var c := ground(240.86,-169.55,18.1)
	gear.put("school_grab_rail",Transform3D(Basis(c-a,Vector3.UP,(c-a).cross(Vector3.UP).normalized()),(a+c)*.5))
	for t: float in [0.,.5,1.]:
		feet.append(a.lerp(c,t))
	var foot := ground(241.4,-164.6,16.4)+Vector3.UP*1.05
	var hit := stone("PassStoneEast",foot,Vector3.RIGHT,Vector3(241.95,foot.y,foot.z))
	gear.put("school_pump",Transform3D(Basis(Vector3.UP,-PI*.5)*Basis(Vector3.RIGHT,-.06),hit+Vector3.RIGHT*.015))

# 턱 위의 옅은 초록 철망과 종이 안내, 안쪽의 종려나무
func fence() -> void:
	var nets: Array[Transform3D] = []
	for k in FENCE.size()-1:
		var count := maxi(1,roundi((FENCE[k] as Vector2).distance_to(FENCE[k+1])/1.6))
		for i in count:
			var p := (FENCE[k] as Vector2).lerp(FENCE[k+1],float(i+1)/count)
			var q := (FENCE[k] as Vector2).lerp(FENCE[k+1],float(i)/count)
			var along := Vector3(q.x-p.x,0,q.y-p.y)
			var turn := Basis(along/1.6,Vector3.UP,along.normalized().cross(Vector3.UP))
			gear.put("school_fence",Transform3D(turn,Vector3((p.x+q.x)*.5,FENCE_TOP,(p.y+q.y)*.5)))
			nets.append(Transform3D(Basis(along,Vector3.UP*1.2,turn.z),Vector3((p.x+q.x)*.5,FENCE_TOP+.68,(p.y+q.y)*.5)))
	net(nets)
	# 남쪽 끝 기둥. 칸마다 기둥이 북쪽 끝에 있다.
	gear.put("school_fence_post",Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(FENCE[0].x,FENCE_TOP,FENCE[0].y+.8)))
	gear.put("school_banner",Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(242.18,FENCE_TOP+.12,-161.15)))
	gear.put("school_palm",Transform3D(Basis(Vector3.UP,.7).scaled(Vector3.ONE*1.08),Vector3(245.3,18.95,-156.9)))

# 서쪽 석축 위에서 둥글게 다듬은 상록수(N129)
func west_tree() -> void:
	gear.put("school_round_tree",Transform3D(Basis(Vector3.UP,1.1).scaled(Vector3.ONE*1.12),Vector3(238.3,18.5,-155.1)))

# 철사는 멀리서도 이어져 보이게 셰이더로 친다.
func net(panels: Array[Transform3D]) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	mat.set_shader_parameter("paint",Vector3(.17,.27,.22))
	var sheet := QuadMesh.new()
	sheet.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = sheet
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var node := MultiMeshInstance3D.new()
	node.name = "TileLaneNet"
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 체육관 벽을 가로지르는 전선관과 상자
func gym_wall() -> void:
	var north := Vector3(243.75,0,-168.7)
	var south := Vector3(245.98,0,-160.2)
	var along := north.direction_to(south)
	var out := along.cross(Vector3.UP)
	var turn := Basis(along,Vector3.UP,out)
	for i in 4:
		gear.put("school_conduit",Transform3D(turn,north.lerp(south,(i+.5)/4.)+Vector3.UP*21.35))
	var box := north.lerp(south,.68)+Vector3.UP*21.35
	gear.put("school_switch_boxes",Transform3D(turn,box))
	marks.put("rust",box+along*-.07+out*.01-Vector3.UP*.13,out,Vector2(.28,.8),.8)

# 집 처마와 체육관 모서리에서 석축 위 전봇대로 가는 전선
func wires() -> void:
	var pole := Transform3D(Basis(Vector3.UP,.05),Steps.UPPER_POLE)
	var front := house()
	for i in 5:
		gear.wire(front*Vector3(11.9-.12*i,19.30,.92),pole*Vector3(.22,[6.02,5.66,5.48,5.18,5.02][i],0),.25+.07*i,[.014,.020,.014,.024,.012][i])
	var gym := Vector3(245.9,23.6,-160.1)
	for i in 3:
		gear.wire(gym+Vector3(0,-.22*i,.02),pole*Vector3([-.56,.32,.22][i],[8.74,8.74,6.10][i],[.21,.21,0.][i]),.5+.12*i,.018)
