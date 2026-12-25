extends MeshInstance3D
## N311~N359 차도의 금. 사진에서 보이는 긴 세로 이음, 몇 걸음마다 길을 가로지르는 금, 거기서 갈라진 잔금을 얇은 띠로 놓는다.
const FROM := 79.
const TO := 186.
var tool := SurfaceTool.new()
var dice := RandomNumberGenerator.new()
var way := PackedVector3Array()
var run := PackedFloat32Array()
var count := 0
# 선로 쪽 덧포장(x 78 동쪽)의 턱
var shelf := .027
# 금의 굵기와 메움재 색
var bold := 1.
var resin := Color("4d565e")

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
	for i in points.size():
		var before := points[maxi(0,i-1)]
		var after := points[mini(points.size()-1,i+1)]
		var out := (after-before).orthogonal().normalized()
		var end := minf(i,points.size()-1-i)
		# 굵기는 천천히 달라져야 젖은 날 가장자리가 톱니로 보이지 않는다.
		thick = lerpf(thick,.45+.75*dice.randf(),.25)
		var w := wide*bold*thick*clampf(end/3.,.12,1.)
		for side: float in [-.5,.5]:
			var q := points[i]+out*w*side
			tool.set_normal(Vector3.UP)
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
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if from==FROM:
		pale_repair()
	sealed()

func seal(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

## N350·N347. 가로지르는 금 위에 푸르스름한 실란트를 가늘게 부은 자리 몇 군데
func sealed() -> void:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count = 0
	for j in 6:
		var s := run[-1]*(j+.45)/6.*.52
		crack(Vector2(s,-1.9),PI*.5+dice.randf_range(-.45,.45),dice.randf_range(3.,5.4),.042,.0,.22)
	var node := MeshInstance3D.new()
	node.name = "SealedCracks"
	node.mesh = tool.commit()
	node.position.y = .0015
	node.material_override = seal(resin)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## N338~N326. 금을 흰 메움재로 때운 자리. 길을 따라 길게 이어지고 몇 군데서 가로로 뻗는다.
func pale_repair() -> void:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count = 0
	var from := INF
	var to := 0.
	for i in way.size():
		if way[i].x>=120. and way[i].x<=147.:
			from = minf(from,run[i])
			to = maxf(to,run[i])
	var s := from
	while s<to:
		var long := dice.randf_range(2.,4.2)
		crack(Vector2(s,1.12+.16*sin(s*.7)),0.,long,.021,.02,.20)
		for k in 2:
			crack(Vector2(s+dice.randf_range(0.,1.5),dice.randf_range(-1.1,.4)),dice.randf_range(-.4,.5)+(PI*.5 if dice.randf()<.5 else 0.),dice.randf_range(1.2,2.8),.022,.03,.24)
		s += long*dice.randf_range(.9,1.3)
	var node := MeshInstance3D.new()
	node.name = "PaleRepair"
	node.mesh = tool.commit()
	node.position.y = .001
	node.material_override = seal(Color("9d9b94"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
