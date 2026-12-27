class_name HareStoryRoad extends HareStoryStage
## 산길과 오래된 터널. 주인공이 밤에 지나가고, 나중에 가족과 리조트에 갈 때 같은 길을 다시 지난다.
## 길은 한 줄 거리 s(m)로 잰다. spot(s, x, y)가 그 자리의 세계 좌표이고 x 는 길 가운데에서 오른쪽, y 는 길바닥에서 위다.
## 차는 왼쪽으로 다닌다(x=-1.45). 터널 왼쪽에 차도보다 네 칸(72cm) 높은 인도가 있고 가운데쯤에 철문이 하나 있다.
const FROM := -330.
const TO := 640.
const MOUTH := Vector2(160,400)
const DOOR := 286.
const PULL := 478.
const LANE := -1.45
const WALK := .72
const WALL := Vector2(-4.75,3.65)
const SPRING := 2.80
const CROWN := 6.10
## [s, 1m 마다 도는 각도(라디안, 왼쪽이 양수)]
const BENDS := [[-330.,.0],[-292.,.0],[-278.,.0125],[-206.,.0125],[-184.,.0],[-60.,.0],[10.,.0],[40.,.011],[95.,.011],[130.,.0],[200.,-.0012],[380.,-.0012],[410.,.0],[500.,.0],[540.,.012],[640.,.012]]
## 차를 세우는 자리: 길 거리와 가운데에서 옆으로 잰 거리. 새벽 산 놀이도 여기서 시작한다.
const PARK := Vector2(472.4,-5.35)
## wild 를 끄면 왼쪽 비탈과 나무를 비우는 구간
const BARE := Vector2(436,502)
## 갓길 뒤 비탈과 나무를 여기서 그릴지. 새벽 산은 끄고 자기 비탈을 끼운다.
var wild := true
## 밤하늘과 공기를 여기서 만들지
var sky := true
var points: PackedVector3Array = []
var turns: PackedFloat32Array = []
var lamps: Array = []
var door := Node3D.new()
var concrete: ShaderMaterial

func _init() -> void:
	var yaw := 0.
	var at := Vector3.ZERO
	for i in int(TO-FROM)+1:
		points.append(at)
		turns.append(yaw)
		yaw += HareStoryActing.curve(BENDS,FROM+i)
		at += Basis(Vector3.UP,yaw)*Vector3(0,rise(FROM+i),-1.)

# 터널로 가면서 완만하게 오르고, 사람을 치는 자리(s=-155 둘레)는 평평하다.
static func rise(s: float) -> float:
	return .018*smoothstep(-105.,-60.,s)+.022*smoothstep(-40.,60.,s)-.030*smoothstep(330.,430.,s)

func place(s: float) -> Transform3D:
	var f := clampf(s-FROM,0.,points.size()-1.001)
	var i := int(f)
	var b := Basis(Vector3.UP,lerpf(turns[i],turns[i+1],f-i))
	var pitch := atan(rise(s))
	return Transform3D(b*Basis(Vector3.RIGHT,pitch),points[i].lerp(points[i+1],f-i))

func spot(s: float,x: float,y := 0.) -> Vector3:
	var i := place(s)
	return i.origin+i.basis.x*x+Vector3.UP*y

## 갓길이 벌어지는 정도. 터널을 나와 왼쪽에 차 세울 자리가 있다.
static func bay(s: float) -> float:
	return smoothstep(PULL-34.,PULL-16.,s)*(1.-smoothstep(PULL+12.,PULL+30.,s))

## 갓길 뒤에 옹벽이 끊기고 산비탈로 곧장 이어지는 정도
static func gate(s: float) -> float:
	return smoothstep(PULL-20.,PULL-16.,s)*(1.-smoothstep(PULL+4.,PULL+8.,s))

func parked() -> Transform3D:
	var here := place(PARK.x)
	here.origin = spot(PARK.x,PARK.y,.02)
	return here

func paint(kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://story/road/Concrete.gdshader")
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("stone",HarePictures.gen("p_conc_rough","Color"))
	mat.set_shader_parameter("bump",HarePictures.gen("p_conc_rough","NormalGL"))
	return mat

## 단면(왼쪽에서 오른쪽, 길 좌표)을 길 따라 민다. UV 는 단면을 따라간 길이와 s, UV2 는 단면 좌표.
func sweep(profile: Callable,from: float,to: float,step: float,mat: Material,smooth_ := false) -> MeshInstance3D:
	var many := maxi(1,roundi((to-from)/step))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var along := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var wide := 0
	for i in many+1:
		var s := lerpf(from,to,float(i)/many)
		var here := place(s)
		var ring: Array = profile.call(s)
		var run := 0.
		var flat: Array[Vector2] = []
		for k in ring.size()-1:
			var d: Vector2 = (ring[k+1]-ring[k]).normalized()
			flat.append(Vector2(-d.y,d.x))
		wide = 0
		for k in ring.size():
			if k>0:
				run += (ring[k]-ring[k-1]).length()
			var sides: Array[Vector2] = []
			if smooth_ or k==0 or k==ring.size()-1:
				sides.append((flat[maxi(k-1,0)]+flat[mini(k,flat.size()-1)]).normalized())
			else:
				sides.append(flat[k-1])
				sides.append(flat[k])
			for one in sides:
				v.append(here.origin+here.basis.x*ring[k].x+Vector3.UP*ring[k].y)
				n.append((here.basis.x*one.x+Vector3.UP*one.y).normalized())
				var t := here.basis.x*one.y-Vector3.UP*one.x
				along.append_array([t.x,t.y,t.z,1.])
				uv.append(Vector2(run,s))
				uv2.append(ring[k])
				wide += 1
	# 앞면과 법선을 맞춰 두면 뒤에서 볼 때는 엔진이 뒤집어 준다.
	var ahead := (v[0]-v[1]).cross(v[0]-v[wide]).dot(n[0])>=0.
	for i in many:
		var k := 0
		while k<wide-1:
			var a := i*wide+k
			for one: int in ([a,a+wide,a+1,a+1,a+wide,a+wide+1] if ahead else [a,a+1,a+wide,a+1,a+wide+1,a+wide]):
				index.append(one)
			k += 1 if smooth_ else 2
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_TANGENT] = along
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = uv2
	data[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if mat is BaseMaterial3D:
		(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	add_child(node)
	return node

func put(s: float,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var node := box(Vector3.ZERO,size,mat)
	node.transform = Transform3D(Basis(Vector3.UP,turns[int(s-FROM)]),spot(s,at.x,at.y))
	return node

static func arch(x_from: float,x_to: float) -> Array[Vector2]:
	# 천장 둥근 곳. 왼쪽에서 오른쪽으로
	var out: Array[Vector2] = []
	var c := (WALL.x+WALL.y)*.5
	var r := (WALL.y-WALL.x)*.5
	for k in 25:
		var a := PI-PI*k/24.
		var x := c+cos(a)*r
		if x>=x_from-.001 and x<=x_to+.001:
			out.append(Vector2(x,SPRING+sin(a)*(CROWN-SPRING)))
	return out

## 나무에 붙이기 전에 다른 스레드에서 먼저 지어도 된다. 부르지 않으면 붙을 때 짓는다.
var built := false
func _ready() -> void:
	build()

func build() -> void:
	if built:
		return
	built = true
	if sky:
		night(.20)
	concrete = paint(1)
	pavement()
	tunnel()
	iron_door()
	for one: Array in [[MOUTH.x,1.],[MOUTH.y,-1.]]:
		portal(one[0],one[1])
	slopes()
	rail()
	trees()

## 하늘과 공기. 장면에서 컷마다 밝기를 바꿀 때 쓴다.
func air() -> Environment:
	for one in get_children():
		if one is WorldEnvironment:
			return one.environment
	return null

# ---------------------------------------------------------------- 길바닥
func pavement() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://story/road/Asphalt.gdshader")
	mat.set_shader_parameter("stone",HarePictures.gen("p_asphalt_worn","Color"))
	mat.set_shader_parameter("bump",HarePictures.gen("p_asphalt_fine","NormalGL"))
	mat.set_shader_parameter("dry",MOUTH)
	sweep(func(_s: float) -> Array: return [Vector2(-3.3,.0),Vector2(0,.035),Vector2(3.3,.0)],FROM,TO,2.,mat,true)
	# 바깥 길섶: 왼쪽은 콘크리트 도랑, 오른쪽은 풀밭
	for part: Array in [[FROM,MOUTH.x-2.6],[MOUTH.y,TO]]:
		sweep(func(s: float) -> Array:
			var b := bay(s)
			return [Vector2(-3.95,.10*(1.-b)),Vector2(-3.80,.10*(1.-b)),Vector2(-3.78,-.12*(1.-b)),Vector2(-3.42,-.12*(1.-b)),Vector2(-3.40,.0),Vector2(-3.25,.0)],part[0],part[1],2.,concrete)
	var earth := surface("p_soil_weedy",1.6,Color(.50,.50,.44),.95)
	sweep(func(s: float) -> Array: return [Vector2(-3.95-5.25*bay(s),.03),Vector2(-3.9,.012)],PULL-36.,PULL+32.,1.,surface("gravel",1.2,Color(.24,.23,.21),.95))
	for part: Array in [[FROM,MOUTH.x],[MOUTH.y,TO]]:
		sweep(func(s: float) -> Array: return [Vector2(3.25,.0),Vector2(4.6,.03+.05*sin(s*.9)),Vector2(7.,-1.0),Vector2(14.,-6.),Vector2(30.,-17.)],part[0],part[1],2.,earth,true)

# ---------------------------------------------------------------- 터널
func tunnel() -> void:
	var lining := paint(0)
	var a := MOUTH.x
	var b := MOUTH.y
	sweep(func(_s: float) -> Array:
		var ring: Array = arch(WALL.x,WALL.y)
		ring.append(Vector2(WALL.y,.24))
		return ring,a,b,2.,lining,true)
	for part: Array in [[a,DOOR-.55],[DOOR+.55,b]]:
		sweep(func(_s: float) -> Array: return [Vector2(WALL.x,WALK),Vector2(WALL.x,SPRING)],part[0],part[1],2.,lining,true)
	# 인도와 오른쪽 낮은 턱. 인도는 어귀 밖까지 조금 나와 네 칸 계단으로 내려간다.
	sweep(func(_s: float) -> Array: return [Vector2(WALL.x-.02,WALK),Vector2(-3.50,WALK-.015),Vector2(-3.48,WALK+.02),Vector2(-3.30,WALK+.02),Vector2(-3.27,WALK-.01),Vector2(-3.25,-.02)],a-1.4,b+1.4,2.,paint(2))
	sweep(func(_s: float) -> Array: return [Vector2(3.22,-.02),Vector2(3.24,.22),Vector2(3.28,.25),Vector2(WALL.y+.02,.25)],a,b,2.,concrete)
	for end: Array in [[a-1.4,-1.],[b+1.4,1.]]:
		for k in 4:
			var h := WALK-k*.18
			put(end[0]+end[1]*(.15+k*.30),Vector3(-4.02,h*.5-.09*float(k>0),0),Vector3(1.52,h-.18*float(k>0),.31),concrete)
	# 난간
	var steel := surface("p_paint_metal",.6,Color(.46,.47,.45),.5)
	steel.metallic = .3
	var s := a+.4
	while s<b:
		put(s,Vector3(-3.39,WALK+.50,0),Vector3(.05,1.,.05),steel)
		s += 2.
	for y: float in [.98,.55]:
		sweep(func(_s: float) -> Array: return [Vector2(-3.415,WALK+y-.022),Vector2(-3.415,WALK+y+.022),Vector2(-3.365,WALK+y+.022),Vector2(-3.365,WALK+y-.022),Vector2(-3.415,WALK+y-.022)],a+.4,b-.4,2.,steel)
	# 전선관
	var tube := plain(Color(.16,.16,.155),.6,.2)
	for side: Array in [[WALL.x+.10,3.32],[WALL.x+.12,3.44],[WALL.y-.11,3.36]]:
		sweep(func(_s: float) -> Array: return [Vector2(side[0]-.025,side[1]-.03),Vector2(side[0]+.03,side[1]-.03),Vector2(side[0]+.03,side[1]+.03),Vector2(side[0]-.025,side[1]+.03)],a,b,2.,tube)
	# 나트륨등: 양쪽에 번갈아
	var shell := plain(Color(.20,.20,.19),.6,.3)
	var glow := plain(Color(1.,.60,.24),.5,0.,7.)
	var i := 0
	s = a+7.
	while s<b-3.:
		var left := i%2==0
		var x := -3.55 if left else 2.45
		put(s,Vector3(x,5.06,0),Vector3(.26,.16,.95),shell).rotate_object_local(Vector3.BACK,-.7 if left else .7)
		put(s,Vector3(x+(.06 if left else -.06),4.985,0),Vector3(.17,.11,.82),glow).rotate_object_local(Vector3.BACK,-.7 if left else .7)
		var light := lamp(spot(s,x+(.12 if left else -.12),4.90),spot(s,-.2 if left else -1.0,0.),Color(1.,.62,.30),10.,74.,15.,.5,false)
		lamps.append([s,light])
		s += 12.
		i += 1
	# 인도 옆면의 반사판
	var red := plain(Color(1.,.42,.06),.3,0.,.35)
	s = a+5.
	while s<b:
		put(s,Vector3(-3.235,.45,0),Vector3(.02,.09,.06),red)
		s += 10.

func iron_door() -> void:
	# 인도 벽을 파고 들어간 자리의 철문. door 를 돌리면 열린다(경첩은 앞쪽).
	var iron := ShaderMaterial.new()
	iron.shader = preload("res://story/road/Iron.gdshader")
	iron.set_shader_parameter("rust",HarePictures.gen("p_tin_rust","Color"))
	iron.set_shader_parameter("bump",HarePictures.gen("p_paint_metal","NormalGL"))
	var here := Node3D.new()
	add_child(here)
	here.transform = Transform3D(Basis(Vector3.UP,turns[int(DOOR-FROM)]),spot(DOOR,WALL.x,WALK))
	var add := func(at: Vector3,size: Vector3,mat: Material,parent: Node3D) -> MeshInstance3D:
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		node.mesh = mesh
		node.material_override = mat
		node.position = at
		parent.add_child(node)
		return node
	var tall := SPRING-WALK
	for z: float in [-.62,.62]:
		add.call(Vector3(-.16,tall*.5,z),Vector3(.44,tall,.26),concrete,here)
	add.call(Vector3(-.16,tall-.02,0),Vector3(.44,.20,1.4),concrete,here)
	add.call(Vector3(-.10,.01,0),Vector3(.40,.05,1.0),concrete,here)
	add.call(Vector3(-.45,tall*.5,0),Vector3(.05,tall,1.4),plain(Color(.004,.004,.004),1.),here)
	var frame := plain(Color(.10,.105,.10),.6,.3)
	for z: float in [-.475,.475]:
		add.call(Vector3(-.20,.96,z),Vector3(.10,1.92,.05),frame,here)
	add.call(Vector3(-.20,1.93,0),Vector3(.10,.05,1.0),frame,here)
	door.position = Vector3(-.21,.03,-.45)
	door.name = "Door"
	here.add_child(door)
	add.call(Vector3(0,.945,.45),Vector3(.045,1.88,.89),iron,door)
	for y: float in [.35,1.55]:
		add.call(Vector3(.03,y,.03),Vector3(.03,.14,.05),frame,door)
	add.call(Vector3(.055,.98,.79),Vector3(.02,.20,.05),frame,door)
	add.call(Vector3(.085,1.0,.75),Vector3(.022,.022,.14),plain(Color(.42,.41,.38),.35,.8),door)
	# 문 위의 작은 등
	add.call(Vector3(.10,tall+.14,0),Vector3(.16,.09,.30),frame,here)
	add.call(Vector3(.12,tall+.08,0),Vector3(.12,.04,.24),plain(Color(.80,.95,.86),.5,0.,4.),here)
	lamps.append([DOOR,lamp(spot(DOOR,WALL.x+.20,WALK+tall+.02),spot(DOOR,WALL.x+.55,0),Color(.78,.95,.86),3.2,66.,4.5,.5,false)])

func portal(s: float,way: float) -> void:
	# 터널 어귀의 콘크리트 벽. way 1 은 들어가는 쪽
	var mat := paint(3)
	var hole: Array[Vector2] = [Vector2(WALL.x,0.),Vector2(WALL.x,1.5)]
	hole.append_array(arch(WALL.x,WALL.y))
	hole.append_array([Vector2(WALL.y,1.5),Vector2(WALL.y,0.)])
	var edge := Rect2(-15.,-.3,28.,9.0)
	var c := Vector2(-.55,2.4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out: Array[Vector2] = []
	for p in hole:
		var d := (p-c).normalized()
		var k := INF
		if absf(d.x)>.001:
			k = minf(k,((edge.end.x if d.x>0. else edge.position.x)-c.x)/d.x)
		if absf(d.y)>.001:
			k = minf(k,((edge.end.y if d.y>0. else edge.position.y)-c.y)/d.y)
		out.append(c+d*k)
	out[0] = edge.position
	out[-1] = Vector2(edge.end.x,edge.position.y)
	var add := func(p: Vector2,push: float) -> void:
		st.set_uv(p)
		st.set_uv2(p)
		st.add_vertex(spot(s-way*push,p.x,p.y))
	for k in hole.size()-1:
		var many := 5
		for m in many:
			var a := float(m)/many
			var b := float(m+1)/many
			var q := [hole[k].lerp(out[k],a),hole[k+1].lerp(out[k+1],a),hole[k+1].lerp(out[k+1],b),hole[k].lerp(out[k],b)]
			for i: int in [0,1,2,0,2,3]:
				add.call(q[i],.45)
		# 모서리: 벽 위 귀퉁이를 채운다.
		if absf(out[k].x-out[k+1].x)>.01 and absf(out[k].y-out[k+1].y)>.01:
			var corner := Vector2(out[k].x if absf(out[k].x-c.x)>absf(out[k+1].x-c.x) else out[k+1].x,edge.end.y)
			for p: Vector2 in [out[k],corner,out[k+1]]:
				add.call(p,.45)
		# 안쪽 두께
		for one: Array in [[hole[k],.45],[hole[k],0.],[hole[k+1],0.],[hole[k],.45],[hole[k+1],0.],[hole[k+1],.45]]:
			add.call(one[0],one[1])
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	add_child(node)
	put(s-way*.45,Vector3(-1.,8.75,0),Vector3(28.4,.34,.7),concrete)
	put(s-way*.47,Vector3(-.55,7.35,0),Vector3(3.2,.82,.10),surface("p_granite_tread",1.,Color(.40,.40,.38),.6))

# ---------------------------------------------------------------- 산
static func rough(s: float,x: float) -> float:
	return .5*sin(s*.31+x*.7)+.35*sin(s*.83-x*1.3)+.8*sin(s*.09+x*.21)

# 터널 위 산비탈의 높이
static func above(deep: float,x: float) -> float:
	return 8.4+deep*.75+maxf(0.,-x-12.)*.62*maxf(0.,1.-deep/50.)-maxf(0.,x-9.)*.55

func slopes() -> void:
	var earth := surface("p_soil_weedy",2.2,Color(.42,.42,.36),1.)
	var stone := paint(3)
	for part: Array in [[FROM,MOUTH.x],[MOUTH.y,TO]]:
		# 왼쪽 옹벽과 그 위 비탈
		sweep(func(s: float) -> Array:
			var x := -4.95-4.2*bay(s)
			var h := lerpf(2.9,.02,gate(s))
			return [Vector2(x-.62,h),Vector2(x-.42*h/2.9,h),Vector2(x+.0,-.1)],part[0],part[1],2.,stone)
		for piece: Array in ([part] if wild or part[1]<PULL else [[part[0],BARE.x],[BARE.y,part[1]]]):
			sweep(func(s: float) -> Array:
				var x := -5.5-4.2*bay(s)
				var out := []
				for k in range(9,-1,-1):
					var d := k*k*.55
					out.append(Vector2(x-d,lerpf(2.88,.02,gate(s))+d*.85+(rough(s,d)*minf(1.,d*.3))))
				return out,piece[0],piece[1],2.,earth,true)
	for end: Array in [[MOUTH.x,1.],[MOUTH.y,-1.]]:
		var a: float = end[0]
		var b: float = end[0]+end[1]*60.
		sweep(func(s: float) -> Array:
			var deep := absf(s-a)
			var out := []
			for i in 21:
				var x := -46.+i*4.4
				out.append(Vector2(x,above(deep,x)+rough(s,x)*minf(1.,deep*.2)))
			return out,minf(a,b),maxf(a,b),3.,earth,true)
	# 멀리 겹친 산등성이
	var far := plain(Color(.010,.012,.018) if sky else Color(.17,.25,.28),1.)
	for k in 14:
		var a := TAU*k/14.
		var ridge := PrismMesh.new()
		ridge.size = Vector3(260,60.+34.*sin(k*2.7),40)
		var node := MeshInstance3D.new()
		node.mesh = ridge
		node.material_override = far
		add_child(node)
		node.position = spot(300,0)+Vector3(cos(a)*390.,2.,sin(a)*390.)
		node.rotation.y = PI*.5-a

func rail() -> void:
	# 오른쪽 가드레일
	var white := surface("p_paint_metal",.7,Color(.34,.35,.34),.9)
	white.metallic_specular = .15
	var red := plain(Color(1.,.45,.08),.3,0.,.3)
	for part: Array in [[FROM,MOUTH.x-1.],[MOUTH.y+1.,TO]]:
		sweep(func(_s: float) -> Array:
			return [Vector2(3.86,.80),Vector2(3.80,.78),Vector2(3.80,.72),Vector2(3.87,.68),Vector2(3.87,.60),Vector2(3.80,.56),Vector2(3.80,.50),Vector2(3.86,.48)],part[0],part[1],2.,white)
		var s: float = part[0]+1.
		while s<part[1]:
			put(s,Vector3(3.94,.40,0),Vector3(.11,.86,.11),white)
			if int(s)%3==0:
				put(s,Vector3(3.80,.90,0),Vector3(.09,.09,.02),red)
			s += 3.

	# 어귀마다 가로등 하나
	for s: float in [MOUTH.x-9.,MOUTH.y+9.]:
		put(s,Vector3(4.35,3.,0),Vector3(.12,6.4,.12),plain(Color(.25,.26,.26),.5,.5))
		put(s,Vector3(3.6,6.15,0),Vector3(1.6,.07,.07),plain(Color(.25,.26,.26),.5,.5))
		put(s,Vector3(2.85,6.09,0),Vector3(.52,.05,.20),plain(Color(.82,.90,1.),.5,0.,8.))
		lamps.append([s,lamp(spot(s,2.85,6.0),spot(s,1.6,0),Color(.76,.86,1.),12.,68.,16.,.9)])

func trees() -> void:
	# 삼나무 숲. 밤이라 윤곽만 산다.
	var needles := ShaderMaterial.new()
	needles.shader = preload("res://story/road/Cedar.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		for one: Array in [[k,0.],[k,1.],[k+1,1.],[k,0.],[k+1,1.],[k+1,0.]]:
			var a: float = TAU*one[0]/9.
			st.set_color(Color(1,0,0))
			st.set_uv(Vector2(one[0]/9.,one[1]*14.))
			st.set_normal(Vector3(cos(a),0,sin(a)))
			st.add_vertex(Vector3(cos(a)*lerpf(.20,.03,one[1]),one[1]*14.,sin(a)*lerpf(.20,.03,one[1])))
	for k in 210:
		var h := rng.randf()
		var y := lerpf(4.,14.6,pow(h,.85))
		var long := lerpf(2.5,.35,pow((y-4.)/10.6,1.15))*rng.randf_range(.75,1.1)
		var a := rng.randf()*TAU
		var out := Vector3(cos(a),-.30,sin(a)).normalized()
		var side := Vector3(-sin(a),rng.randf_range(-.5,.5),cos(a)).normalized()*long*.42
		var root := Vector3(0,y,0)
		for one: Array in [[0,-1],[1,-1],[1,1],[0,-1],[1,1],[0,1]]:
			st.set_color(Color(0,rng.randf(),0))
			st.set_uv(Vector2(one[0],one[1]*.5+.5))
			st.set_normal((out+Vector3.UP*.5).normalized())
			st.add_vertex(root+out*long*one[0]+side*one[1])
	var mesh := st.commit()
	mesh.surface_set_material(0,needles)
	var spots: Array[Transform3D] = []
	for k in 1250:
		var s := rng.randf_range(FROM,TO)
		var x := 0.
		var y := 0.
		if s>MOUTH.x-1. and s<MOUTH.y+1.:
			var deep := minf(absf(s-MOUTH.x),absf(s-MOUTH.y))
			if deep>50. or deep<4.:
				continue
			x = rng.randf_range(-34.,30.)
			y = above(deep,x)-.2
		elif rng.randf()<.62:
			var d := rng.randf_range(2.,34.)
			x = -5.5-4.2*bay(s)-d
			y = lerpf(2.7,-.1,gate(s))+d*.85
			if not wild and s>BARE.x and s<BARE.y:
				continue
		else:
			x = rng.randf_range(8.,26.)
			y = -1.2-(x-7.)*.72
		var size := rng.randf_range(.75,1.3)
		spots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.9,1.2),size)),spot(s,x,y)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	add_child(node)

## 차가 있는 자리 s 에 맞춰 가까운 등만 그림자를 만들고 먼 등은 끈다.
func tend(s: float,near := 20.,far := 95.) -> void:
	for row: Array in lamps:
		var gap: float = absf(row[0]-s)
		(row[1] as SpotLight3D).visible = gap<far
		(row[1] as SpotLight3D).shadow_enabled = gap<near
