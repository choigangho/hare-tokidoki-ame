extends "res://world/districts/east/SchoolFront.gd"
## 신사 아랫마당. N066·N064·N063·N059·N058·N056·N055·N044 사진에서 읽었다. 높이와 자리는 추정이다.
## 막혀 있던 돌문을 지나 돌단 여섯을 올라 마당에 들고, 긴 판석 길이 社務所와 붉은 도리이로 갈라진다.
## 사진은 절이라 이름과 불교 시설은 옮기지 않았다. 도리이, 拝殿, 社務所, 神輿庫의 자리와 이름은 그대로 둔다.
## a는 돌문 가운데에서 동쪽, b는 안쪽으로 잰다. 바닥 자리는 tools/world/shrine_yard.py와 같다.
const GATE_AT := Vector3(274.55,0,-194.9)
const GATE_AXIS := Vector3(.9375,0,-.3481)
const TREADS := [[-1.75,-1.40,23.55],[-1.40,-1.05,23.70],[-1.05,1.0,23.90],[1.0,5.9,24.08],[5.9,6.26,24.238],[6.26,6.62,24.396],[6.62,6.98,24.554],[6.98,7.34,24.712],[7.34,7.70,24.87],[7.70,8.2,25.03]]
const SLABS := ["s#8d8b84","s#86847d","s#95938b","s#7f7d76"]
const WAYS := [
	[Vector2(271.75,202.5),Vector2(270.5,206.0)],
	[Vector2(270.5,206.0),Vector2(272.3,208.7),Vector2(276.4,210.9),Vector2(282.6,213.6),Vector2(286.9,217.4),Vector2(289.0,220.4)],
	[Vector2(270.5,206.0),Vector2(266.8,208.9),Vector2(263.4,212.7)]]
var rng := RandomNumberGenerator.new()

func build_yard(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	rng.seed = 66
	var mason := preload("res://world/districts/east/GymLane.gd").new()
	mason.name = "YardMason"
	add_child(mason)
	mason.grain = grain
	mason.timber = timber
	mason.rubble = rubble
	frame(GATE_AT,GATE_AXIS)
	steps_up()
	side_walls(mason)
	close("YardGate_")
	wall = Transform3D.IDENTITY
	for way: Array in WAYS:
		slab_way(way)
	slab_way([Vector2(276.1,190.9),Vector2(275.15,193.1)])
	front_lamp()
	notice_board()
	close("YardStone_")
	garden_pines([[Vector3(278.6,22.9,-192.8),1.0],[Vector3(263.4,25.0,-198.9),1.35],[Vector3(255.8,25.0,-204.9),1.1],[Vector3(276.7,25.05,-206.4),1.25]])
	feet.append_array([Vector3(263.4,25.,-198.9),Vector3(255.8,25.,-204.9),Vector3(276.7,25.05,-206.4)])
	finish_tubes(tubes,12)
	close("YardSmall_")

func steps_up() -> void:
	for item: Array in TREADS:
		var b0: float = item[0]
		var b1: float = item[1]
		var y: float = item[2]
		var deep := b1-b0
		var wide := 6.02 if b1<1.1 else 5.6
		# 넓은 바닥은 판석을 여러 줄로 나눈다.
		var rows := maxi(1,roundi(deep/.75))
		for r in rows:
			var x := -wide*.5
			while x<wide*.5-.05:
				var long := minf(rng.randf_range(.9,1.5),wide*.5-x)
				b(x+long*.5,y-.30,-(b0+(r+.5)*deep/rows),long-.015,.60,deep/rows-.012,SLABS[rng.randi()%4])
				x += long
	# 계단 끝의 갓돌과 쇠살 물길
	b(0,25.04,-8.12,5.6,.05,.22,"4a4d4e")
	for side: float in [-1.,1.]:
		bar(Vector3(side*2.25,24.0,-5.6),Vector3(side*2.25,24.95,-5.6),.05,"4b3d34")
		bar(Vector3(side*2.25,24.95,-5.6),Vector3(side*2.25,25.92,-7.9),.045,"4b3d34")
		bar(Vector3(side*2.25,25.0,-7.9),Vector3(side*2.25,25.92,-7.9),.05,"4b3d34")
		for t: float in [5.6,6.7,7.9]:
			feet.append(wall*Vector3(side*2.4,24.4,-t))
		# 돌문 안쪽에 세운 낮은 나무 살
		for i in 7:
			b(side*1.40,24.38,.55-i*.17,.05,.92,.10,"4a3a2f")
		for y: float in [24.10,24.72]:
			b(side*1.40,y,.04,.06,.07,1.25,"3f3128")

func side_walls(mason: Node3D) -> void:
	var line := func(points: Array) -> Array: return points.map(func(p: Vector2) -> Vector2: return at(p.x,-p.y))
	# 안마당 양옆의 낮은 석축. 서쪽은 숲 바닥, 동쪽은 神輿庫 앞을 받친다.
	var west: Array = line.call([Vector2(-2.95,1.15),Vector2(-2.95,3.6),Vector2(-2.95,6.0),Vector2(-2.95,8.3)])
	mason.stones(west,func(_p: Vector2) -> float: return 24.0,func(_p: Vector2) -> float: return 25.12,1.,.05,"s#8a867b")
	var east: Array = line.call([Vector2(2.95,8.3),Vector2(2.95,6.0),Vector2(2.95,3.6),Vector2(2.95,1.15)])
	mason.stones(east,func(_p: Vector2) -> float: return 24.0,func(_p: Vector2) -> float: return 24.86,1.,.05,"s#8a867b")
	# 돌문 동쪽으로 이어지는 흙벽 담
	var front: Array = line.call([Vector2(2.05,.15),Vector2(4.4,.25),Vector2(6.9,.35),Vector2(9.4,.45)])
	mason.plaster_wall(front,func(_p: Vector2) -> float: return 23.4,func(p: Vector2) -> float: return lerpf(24.55,24.95,clampf((p.x-276.5)/7.,0.,1.)),1.)
	# 서쪽은 체육관 북쪽 길의 담 끝과 돌문 사이를 막는다.
	mason.plaster_wall([Vector2(270.95,194.32),Vector2(272.55,194.22)],func(_p: Vector2) -> float: return 23.2,func(_p: Vector2) -> float: return 25.72,1.)
	mason.close("YardWall_")
	mason.wall = Transform3D.IDENTITY
	for points: Array in [west,east,front]:
		for i in points.size()-1:
			for k in 7:
				var p: Vector2 = (points[i] as Vector2).lerp(points[i+1],k/7.)
				feet.append(Vector3(p.x,24.,-p.y))

# 바닥을 못 읽는 자리는 바로 앞 자리의 높이를 쓴다.
var last_y := 25.05
func ground_y(p: Vector2) -> float:
	var y := road_at(p)
	if not is_nan(y):
		last_y = y
	return last_y

# 긴 판석을 세 줄로 이어 간 길
func slab_way(points: Array,sink := 0.) -> void:
	for k in points.size()-1:
		var from: Vector2 = points[k]
		var to: Vector2 = points[k+1]
		var u := (to-from).normalized()
		var n := Vector2(-u.y,u.x)
		var long := from.distance_to(to)
		for row in 3:
			var s := -.25 if k>0 else 0.
			while s<long:
				var size := minf(rng.randf_range(.85,1.45),long+.2-s)
				if size<.15:
					break
				var a := from+u*s+n*((row-1)*.43)
				var c := from+u*(s+size-.02)+n*((row-1)*.43)
				var p := Vector3(a.x,ground_y(a)-.022-sink,-a.y)
				var q := Vector3(c.x,ground_y(c)-.022-sink,-c.y)
				span(p,q,.415,.11,SLABS[rng.randi()%4])
				s += size

# 가지마다 납작한 잎 뭉치를 단 정원 소나무. 줄기는 두 번 휘고 뭉치는 작은 덩어리 여럿으로 나눈다.
func garden_pines(trees: Array) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 7
	var lumps: Array[Transform3D] = []
	for tree: Array in trees:
		var foot: Vector3 = tree[0]
		var size: float = tree[1]
		var bend := rng.randf()*TAU
		var spine := [foot-Vector3.UP*.3]
		for k in 5:
			var side := Vector3(cos(bend+k*2.4),0,sin(bend+k*2.4))*.24
			spine.append(foot+(Vector3.UP*(.75+k*.78)+side)*size)
		pine_trunk(spine,.155*size,.045*size)
		for k in 13:
			var t := .34+k*.054
			var level: float = t*(spine.size()-1)
			var i := mini(int(level),spine.size()-2)
			var root: Vector3 = (spine[i] as Vector3).lerp(spine[i+1],level-i)
			var angle := bend+k*2.4
			var reach := lerpf(1.45,.35,smoothstep(.3,1.,t))*size*rng.randf_range(.85,1.1)
			if k==12:
				reach = .05
			var tip := root+Vector3(cos(angle)*reach,.16*size,sin(angle)*reach)
			span(root,tip,.055*size,.055*size,"54463a")
			for m in 4:
				var off := Vector3(cos(m*1.9+k),0,sin(m*1.9+k))*(.30*size if m else 0.)
				var r := rng.randf_range(.27,.38)*size
				var center := tip+off+Vector3.UP*rng.randf_range(-.03,.06)*size
				lumps.append(Transform3D(Basis.from_scale(Vector3(r,r*.42,r)*.86),center))
				for q in 120:
					var a := rng.randf()*TAU
					var h := sqrt(rng.randf())
					var up := sqrt(maxf(0.,1.-h*h))*(1. if rng.randf()<.8 else -.7)
					var lean := Basis(Vector3(rng.randf_range(-1,1),.2,rng.randf_range(-1,1)).normalized(),rng.randf_range(-.9,.9))
					card(center+Vector3(cos(a)*h*r,up*r*.42,sin(a)*h*r),Vector3(.016,rng.randf_range(.10,.19),.030)*size,["3d5c2e","4a6e36","34532a","5a7c40"][q%4],lean)
	var core := MultiMesh.new()
	core.transform_format = MultiMesh.TRANSFORM_3D
	core.mesh = ball
	core.instance_count = lumps.size()
	for i in lumps.size():
		core.set_instance_transform(i,lumps[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2c4622")
	mat.roughness = 1.
	var node := MultiMeshInstance3D.new()
	node.name = "GardenPines"
	finish_cards("PineNeedles",80.)
	node.multimesh = core
	node.material_override = mat
	add_child(node)

# 마디 없이 휘어 오르는 소나무 줄기. 밑동은 조금 벌어진다.
func pine_trunk(spine: Array,low: float,high: float) -> void:
	const SIDES := 12
	const PARTS := 6
	var line := PackedVector3Array()
	for k in spine.size()-1:
		for i in PARTS:
			line.append((spine[k] as Vector3).cubic_interpolate(spine[k+1],spine[maxi(k-1,0)],spine[mini(k+2,spine.size()-1)],float(i)/PARTS))
	line.append(spine[-1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var t := float(i)/(line.size()-1)
		var way := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
		var side := way.cross(Vector3.BACK).normalized()
		var up := side.cross(way)
		var r := lerpf(low,high,t)*(1.+.45*pow(maxf(0.,1.-t*5.),2.))
		for j in SIDES+1:
			var angle := TAU*j/SIDES
			var knot := 1.+.10*sin(angle*3.+i*1.3)+.09*sin(angle*5.-i*2.1)
			tool.set_uv(Vector2(float(j)/SIDES,t*4.))
			tool.add_vertex(line[i]+(side*cos(angle)+up*sin(angle))*r*knot)
	for i in line.size()-1:
		for j in SIDES:
			var a := i*(SIDES+1)+j
			for q: int in [a,a+1,a+SIDES+2,a,a+SIDES+2,a+SIDES+1]:
				tool.add_index(q)
	tool.generate_normals()
	tool.set_material(part_material("s#46392f"))
	var node := MeshInstance3D.new()
	node.name = "PineTrunk"
	node.mesh = tool.commit()
	node.visibility_range_end = 140.
	add_child(node)

# 접시 갓을 씌운 가로등과 글 없는 돌기둥
func front_lamp() -> void:
	var foot := Vector3(277.55,23.0,-194.35)
	tube(tubes,foot+Vector3.UP*2.3,.055,4.6,"2f3234")
	tube(tubes,foot+Vector3.UP*.5,.09,1.0,"2f3234")
	span(foot+Vector3.UP*4.5,foot+Vector3(-.45,4.72,.12),.045,.045,"2f3234")
	tube(tubes,foot+Vector3(-.50,4.66,.13),.34,.07,"b58f45")
	tube(tubes,foot+Vector3(-.50,4.72,.13),.20,.10,"8d6d35")
	tube(tubes,foot+Vector3(-.50,4.57,.13),.09,.14,"efe6c8")
	feet.append(foot)
	var post := Vector3(277.0,23.0,-193.0)
	piece(post+Vector3.UP*.95,Vector3(.24,1.9,.24),"s#8f8c84",Basis(Vector3.UP,.36))
	piece(post+Vector3.UP*1.93,Vector3(.17,.08,.17),"s#97948b",Basis(Vector3.UP,.36))
	feet.append(post)

# 지붕을 얹은 나무 알림판. 종이는 색만 있고 글은 읽을 수 없다.
func notice_board() -> void:
	var p := Vector2(275.0,204.6)
	var foot := Vector3(p.x,ground_y(p),-p.y)
	var turn := Basis(Vector3.UP,-.95)
	for x: float in [-.85,.85]:
		piece(foot+turn*Vector3(x,1.05,0),Vector3(.10,2.1,.10),"3f2f25",turn)
		feet.append(foot+turn*Vector3(x,0,0))
	piece(foot+turn*Vector3(0,1.35,0),Vector3(1.62,1.05,.06),"4d3a2c",turn)
	piece(foot+turn*Vector3(0,1.35,.035),Vector3(1.5,.93,.01),"23302c",turn)
	for i in 5:
		piece(foot+turn*Vector3(-.58+i*.29,1.36+.10*sin(i*2.),.045),Vector3(.23,.32+.05*(i%2),.006),["e4e0d2","b9cad6","e2d3a6","cfd8cc","e6dcd0"][i],turn)
	for side: float in [-1.,1.]:
		piece(foot+turn*Vector3(0,2.16,side*.16),Vector3(2.05,.05,.40),TILE,turn*Basis(Vector3.RIGHT,side*.40))
	piece(foot+turn*Vector3(0,2.25,0),Vector3(2.1,.08,.10),"33373a",turn)
