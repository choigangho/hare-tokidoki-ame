extends MeshInstance3D
## N311~N359 차도의 금. 사진에서 보이는 긴 세로 이음, 몇 걸음마다 길을 가로지르는 금, 거기서 갈라진 잔금을 얇은 띠로 놓는다.
const FROM := 79.
const TO := 186.
# N347에서 서쪽을 볼 때 꽃집 앞을 가로지르는 굵은 금과 거기서 위로 갈라진 가지
const TRACED := [
	[Vector2(101.5,-27.4),Vector2(101.2,-27.6),Vector2(101.2,-28.8),Vector2(100.6,-29.7),Vector2(100.3,-30.85),Vector2(101.,-31.6)],
	[Vector2(101.2,-28.8),Vector2(99.9,-28.3),Vector2(99.2,-28.45),Vector2(98.4,-28.),Vector2(95.8,-27.15),Vector2(92.4,-26.2)],
	[Vector2(99.9,-26.5),Vector2(98.8,-26.7),Vector2(99.2,-27.8),Vector2(99.2,-28.45),Vector2(98.4,-30.15)],
	[Vector2(98.4,-28.),Vector2(97.3,-28.9),Vector2(96.7,-29.8)]]
# N366·N369·N370 앞에서 거미줄처럼 이어진 금
const TRACED_WEST := [
	[Vector2(7.1,-22.3),Vector2(9.6,-22.5),Vector2(12.3,-22.1),Vector2(13.7,-21.9),Vector2(14.1,-23.2),Vector2(15.3,-23.15)],
	[Vector2(18.6,-20.1),Vector2(18.8,-20.8),Vector2(19.9,-20.9),Vector2(20.5,-22.),Vector2(19.7,-22.6)],
	[Vector2(19.06,-20.5),Vector2(18.8,-20.8)],
	[Vector2(20.2,-19.3),Vector2(20.0,-20.1),Vector2(19.9,-20.9)],
	[Vector2(20.5,-21.4),Vector2(21.45,-22.4),Vector2(22.6,-22.2),Vector2(23.55,-23.24)],
	[Vector2(21.45,-22.4),Vector2(22.47,-23.4),Vector2(22.6,-24.0)],
	[Vector2(22.6,-22.2),Vector2(23.4,-21.3),Vector2(23.2,-20.2),Vector2(24.3,-19.4)],
	[Vector2(13.7,-21.9),Vector2(13.1,-20.7),Vector2(13.6,-19.6),Vector2(13.0,-18.4)],
	[Vector2(28.5,-21.6),Vector2(29.6,-21.5),Vector2(30.5,-21.56),Vector2(32.2,-21.3)],
	[Vector2(26.1,-23.3),Vector2(26.3,-22.4),Vector2(28.2,-22.55)],
	[Vector2(-.6,-22.2),Vector2(.4,-22.6),Vector2(1.3,-22.5),Vector2(2.7,-22.8)],
	[Vector2(3.2,-18.2),Vector2(4.4,-18.9),Vector2(4.8,-19.9),Vector2(6.2,-20.4)]]
# N338~N311. 다섯 사진을 바닥에 펴서 딴 자리. 흰 메움재로 때운 금과 검게 벌어진 금.
const TRACED_EAST := [118.,168.5]
const PALE := [
	[Vector2(124.1,-35.4),Vector2(126.,-36.),Vector2(127.8,-36.7),Vector2(129.5,-37.4),Vector2(131.2,-37.95),Vector2(133.,-38.4),Vector2(134.,-38.85),Vector2(134.9,-39.2),Vector2(136.,-40.),Vector2(138.,-40.35),Vector2(139.8,-41.),Vector2(141.2,-41.5)],
	[Vector2(130.75,-39.6),Vector2(131.1,-38.8),Vector2(131.2,-37.95),Vector2(131.2,-36.5)],
	[Vector2(126.,-36.),Vector2(126.1,-34.8)],
	[Vector2(129.5,-39.2),Vector2(130.1,-39.5),Vector2(130.75,-39.6),Vector2(130.8,-40.5)],
	[Vector2(133.8,-39.),Vector2(134.3,-39.25),Vector2(134.6,-39.15),Vector2(134.8,-38.1)],
	[Vector2(129.5,-36.9),Vector2(129.9,-37.),Vector2(130.,-36.3)],
	[Vector2(139.4,-42.2),Vector2(139.7,-41.2),Vector2(139.8,-40.1)],
	[Vector2(148.4,-46.4),Vector2(149.8,-47.),Vector2(151.2,-47.7)]]
const OPEN := [
	[Vector2(118.2,-37.2),Vector2(121.,-38.),Vector2(124.8,-39.3)],
	[Vector2(119.8,-37.8),Vector2(120.2,-36.),Vector2(120.7,-34.4)],
	[Vector2(120.4,-34.6),Vector2(122.2,-34.95),Vector2(124.1,-35.4)],
	[Vector2(131.2,-41.3),Vector2(132.2,-41.7),Vector2(134.6,-42.2)],
	[Vector2(143.,-44.2),Vector2(144.8,-44.8),Vector2(146.4,-45.4),Vector2(148.4,-46.4)],
	[Vector2(147.6,-48.2),Vector2(147.9,-47.2),Vector2(148.4,-46.4)],
	[Vector2(152.3,-49.7),Vector2(152.4,-48.9),Vector2(152.7,-48.1)],
	[Vector2(150.7,-49.1),Vector2(152.3,-49.7),Vector2(154.,-50.7)],
	[Vector2(153.3,-51.8),Vector2(153.5,-51.),Vector2(154.,-50.7)],
	[Vector2(158.6,-53.4),Vector2(159.7,-54.),Vector2(160.5,-53.8),Vector2(161.2,-52.5),Vector2(162.6,-52.9),Vector2(164.,-53.5)],
	[Vector2(160.1,-57.),Vector2(160.5,-56.),Vector2(161.3,-54.4),Vector2(160.5,-53.8)],
	[Vector2(165.2,-56.2),Vector2(165.3,-55.1)],
	[Vector2(162.9,-55.2),Vector2(165.2,-56.2),Vector2(168.,-57.8)]]
var pen := false
var tool := SurfaceTool.new()
var dice := RandomNumberGenerator.new()
var way := PackedVector3Array()
var run := PackedFloat32Array()
var count := 0
# 선로 쪽 덧포장(x 78 동쪽)의 턱
var shelf := .027
# 금의 굵기와 메움재 색
var bold := 1.7
var resin := Color("262b31")

## s 는 길을 따라간 거리, t 는 가운데에서 선로 쪽으로 잰 거리(m)
func spot(s: float,t: float) -> Vector3:
	var i := clampi(run.bsearch(s)-1,0,way.size()-2)
	var k := inverse_lerp(run[i],run[i+1],s)
	var p := way[i].lerp(way[i+1],k)
	var side := Vector3.DOWN.cross((way[i+1]-way[i]).normalized()).normalized()
	# 선로 쪽 덧포장은 20 mm 높다.
	return p+side*t+Vector3.UP*(shelf if t>1.44 else .0105)

func ribbon(points: PackedVector2Array,wide: float) -> void:
	var thick := .8
	# 사진에서 딴 구간에는 어림으로 친 금을 그리지 않는다. 난수는 그대로 써서 다른 구간이 바뀌지 않게 한다.
	var first := spot(points[0].x,points[0].y).x
	var mute := not pen and first>TRACED_EAST[0] and first<TRACED_EAST[1]
	for i in points.size():
		var before := points[maxi(0,i-1)]
		var after := points[mini(points.size()-1,i+1)]
		var out := (after-before).orthogonal().normalized()
		var end := minf(i,points.size()-1-i)
		# 굵기는 천천히 달라져야 젖은 날 가장자리가 톱니로 보이지 않는다.
		thick = lerpf(thick,.45+.75*dice.randf(),.25)
		if mute:
			continue
		var w := 1.7*wide*bold*thick*clampf(end/3.,.12,1.)
		for side: float in [-.5,.5]:
			var q := points[i]+out*w*side
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(q.x,side*2.))
			tool.add_vertex(spot(q.x,q.y))
		if i:
			for n: int in [-2,0,-1,-1,0,1]:
				tool.add_index(count+n)
		count += 2

## 조금씩 방향을 틀며 나아간다. 가끔 잔금을 친다.
func crack(from: Vector2,angle: float,length: float,wide: float,fork := .0,sway := .42) -> void:
	var points := PackedVector2Array([from])
	var at := from
	var heading := angle
	var gone := 0.
	while gone<length and absf(at.y)<5.2:
		var step := dice.randf_range(.05,.13)
		heading = lerpf(heading,angle,.22)+dice.randf_range(-sway,sway)
		at += Vector2.from_angle(heading)*step
		gone += step
		if at.y< -2.15 or at.y>3.7 or at.x<run[0]+.3 or at.x>run[-1]-.3:
			break
		points.append(at)
		if dice.randf()<fork:
			crack(at,heading+(1. if dice.randf()<.5 else -1.)*dice.randf_range(.6,1.3),dice.randf_range(.25,1.3),wide*.6,fork*.35,sway)
	if points.size()>2:
		ribbon(points,wide)

func build(line: PackedVector3Array,from := FROM,to := TO) -> void:
	name = "RoadCracks"
	dice.seed = 350+int(FROM-from)
	for p: Vector3 in line:
		if p.x>=from and p.x<=to:
			run.append(0. if way.is_empty() else run[-1]+way[-1].distance_to(p))
			way.append(p)
	if way.size()<3:
		push_error("[town] 서쪽 큰길 금을 놓을 중심선 없음")
		return
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := run[-1]
	# 포장 폭이 만나는 세로 이음
	var s := .5
	while s<total-1.:
		var piece := dice.randf_range(3.,9.)
		crack(Vector2(s,1.05+.10*sin(s*.31)),.0,piece,.014,.006,.20)
		s += piece*dice.randf_range(1.3,2.4)
	# 길을 가로지르는 금
	s = 1.8
	while s<total-1.:
		var slant := dice.randf_range(-.30,.30)
		crack(Vector2(s,-2.0),PI*.5+slant,dice.randf_range(2.6,6.2),.014,.008,.26)
		s += dice.randf_range(6.,14.)
	# N347 앞처럼 거북등으로 갈라진 자리
	for j in 3:
		var heart := Vector2(total*(j+.5)/3.+dice.randf_range(-2.,2.),dice.randf_range(-.9,1.8))
		for k in 5:
			crack(heart+Vector2(dice.randf_range(-.6,.6),dice.randf_range(-.5,.5)),k*TAU/5.+dice.randf_range(-.4,.4),dice.randf_range(.5,1.5),.013,.05)
	mesh = tool.commit()
	material_override = seal(Color("1b1b1c"))
	position.y += .003
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if from==FROM:
		pale_repair()
	sealed()

func seal(tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RoadSeam.gdshader")
	mat.set_shader_parameter("tint",tint)
	return mat

## N350·N347. 가로지르는 금 위에 푸르스름한 실란트를 가늘게 부은 자리 몇 군데
func sealed() -> void:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count = 0
	for j in 6:
		var s := run[-1]*(j+.45)/6.*.52
		crack(Vector2(s,-1.9),PI*.5+dice.randf_range(-.45,.45),dice.randf_range(3.,5.4),.022,.0,.22)
	if way[0].x<95. and way[-1].x>105.:
		for trail: Array in TRACED:
			traced(trail)
	if way[0].x<10.:
		for trail: Array in TRACED_WEST:
			traced(trail)
	var node := MeshInstance3D.new()
	node.name = "SealedCracks"
	node.mesh = tool.commit()
	node.position.y = .0015
	node.material_override = seal(resin)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## 사진에서 따온 점(세계 x, z)을 잇는다. 점 사이는 잘게 흔든다.
func traced(trail: Array) -> void:
	var points := PackedVector2Array()
	for j in trail.size()-1:
		for k in 8:
			var p: Vector2 = trail[j].lerp(trail[j+1],k/8.)
			points.append(on_way(p)+Vector2(dice.randf_range(-.03,.03),dice.randf_range(-.03,.03)))
	points.append(on_way(trail[-1]))
	pen = true
	ribbon(points,.024)
	pen = false

func on_way(p: Vector2) -> Vector2:
	var best := Vector2(0.,INF)
	var near := INF
	for i in way.size()-1:
		var a := Vector2(way[i].x,way[i].z)
		var b := Vector2(way[i+1].x,way[i+1].z)
		var at := Geometry2D.get_closest_point_to_segment(p,a,b)
		if at.distance_to(p)<near:
			near = at.distance_to(p)
			best = Vector2(lerpf(run[i],run[i+1],a.distance_to(at)/a.distance_to(b)),(b-a).normalized().orthogonal().dot(p-at)*-1.)
	return best

## N338~N326. 금을 흰 메움재로 때운 자리. 길을 따라 길게 이어지고 몇 군데서 가로로 뻗는다.
func pale_repair() -> void:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count = 0
	for trail: Array in PALE:
		traced(trail)
	pale_node("PaleRepair",Color("c4c2ba"))
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count = 0
	for trail: Array in OPEN:
		traced(trail)
	pale_node("OpenCracks",Color("2a2d30"))

func pale_node(title: String,tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.position.y = .001
	node.material_override = seal(tint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
