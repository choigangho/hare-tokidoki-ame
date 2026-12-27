class_name HareShrine extends Node3D
## 땅속의 신사 마당. 본건물 가운데에 돌 비석이 서 있고, 마당에는 늘 새로 판 구덩이가 있다.
## 원점은 구덩이 가운데의 바닥 높이, 비석은 -Z, 엿보는 뿌리 틈은 +Z 쪽이다. 카메라와 하늘은 넣지 않는다.
## 숨어 보는 장면(story/scenes/shrine)과 맨손으로 파는 장면(Dig)이 함께 쓴다.
## 구덩이의 가로(x), 깊이, 세로(z)
const PIT := Vector3(2.2,1.,1.4)
const STONE := Vector3(0,.45,-3.5)
## 나무 밑동에 웅크려 틈에 댄 눈
const PEEP := Vector3(0,.84,8.35)
## 나무 밑동 속에 서는 자리
const NEST := Vector3(0,0,9.)
## 밑동 왼쪽의 좁은 틈
const CRACK := Vector3(-.8,.9,9.)
## 틈 바깥, 마당으로 나와 서는 자리
const OUT := Vector3(0,0,7.)
const DARK := Color(.06,.05,.05)
## 놀이방 쪽 기는 길과 이어지는 뒤쪽 구멍을 뚫어 둘 것인가. 붙이기 전에 정한다.
var back := false
## 구덩이가 메워진 정도. 0 이면 비었고 1 이면 살짝 봉긋하다.
var fill := 0.:
	set(value):
		fill = clampf(value,0.,1.)
		if mound:
			heap()
var form := HareRough.new()
var mound: MeshInstance3D
## 틈을 가로막은 잔뿌리
var bars: HareRough
var lights: Array[OmniLight3D] = []
var lumps := FastNoiseLite.new()

func _ready() -> void:
	lumps.frequency = .9
	add_child(form)
	hall()
	pit()
	hut()
	yard_goods()
	tree()
	form.pour()
	mound = MeshInstance3D.new()
	mound.material_override = HareRough.coat(HareRough.LOOKS.soil)
	add_child(mound)
	heap()
	for at: Vector3 in [Vector3(-2.6,1.05,1.9),Vector3(2.6,1.05,1.9)]:
		lamp(at,7.5,1.7,Color(1.,.62,.3))
	lamp(Vector3(0,2.2,-4.2),5.5,1.1,Color(1.,.55,.28))
	lamp(Vector3(-4.6,2.35,-.6),9.5,2.6,Color(.86,.93,1.))
	lamp(Vector3(0,3.6,2.),11.,.55,Color(.8,.7,.6))

func lamp(at: Vector3,far: float,power: float,tint: Color) -> void:
	var made := OmniLight3D.new()
	made.position = at
	made.omni_range = far
	made.light_energy = power
	made.light_color = tint
	made.light_specular = 0.
	add_child(made)
	lights.append(made)

func hall() -> void:
	var burrow := HareBurrow.new(form)
	var ground := HareBurrow.flat(0.)
	var look := ["soil","clay","soil"]
	burrow.dig(Vector2(-7.2,-7.2),Vector2(7.2,7.6),ground,4.8,look,.55)
	burrow.dig(Vector2(-5.6,-8.),Vector2(5.6,-7.2),ground,4.2,look,.55)
	# 구덩이 자리는 바닥을 비우고 pit() 이 채운다.
	burrow.dig(Vector2(-1.2,-.8),Vector2(1.2,.8),ground,4.8,["","clay","soil"],0.)
	# 뿌리 틈과 나무 밑동
	burrow.dig(Vector2(-.4,7.6),Vector2(.4,8.4),ground,1.15,["soil","bark","bark"],.0)
	burrow.dig(Vector2(-.8,8.4),Vector2(.8,9.6),ground,2.3,["soil","bark","bark"],.12)
	# 밑동 왼쪽의 좁은 틈. 몸이 작은 사람만 옆으로 빠져 마당 왼쪽 골목으로 돌아 나간다.
	burrow.dig(Vector2(-2.4,8.8),Vector2(-.8,9.2),ground,1.7,["soil","bark","bark"],0.)
	burrow.dig(Vector2(-2.4,8.),Vector2(-2.,8.8),ground,1.7,["soil","bark","bark"],0.)
	for z: float in [8.82,9.18]:
		form.root("bark",PackedVector3Array([Vector3(-.92,-.05,z),Vector3(-.95,.8,z+(9.-z)*.12),Vector3(-.9,1.75,z)]),PackedFloat32Array([.1,.085,.11]))
	if back:
		burrow.pass_through(Vector2(-.4,9.6),Vector2(.4,10.))
	burrow.build()

func pit() -> void:
	var w := PIT.x*.5
	var d := PIT.z*.5
	var y := -PIT.y
	var ring := func(x: float,z: float) -> Array[Vector3]:
		return [Vector3(-x,0,-z),Vector3(x,0,-z),Vector3(x,0,z),Vector3(-x,0,z)]
	var outer: Array[Vector3] = ring.call(1.2,.8)
	var inner: Array[Vector3] = ring.call(w,d)
	for i in range(4):
		var k := (i+1)%4
		form.quad("soil",outer[i],outer[k],inner[k],inner[i])
		form.quad("clay",inner[i],inner[k],inner[k]+Vector3.UP*y,inner[i]+Vector3.UP*y)
	form.quad("soil",Vector3(-w,y,-d),Vector3(w,y,-d),Vector3(w,y,d),Vector3(-w,y,d))

# 메운 흙. 바닥에서 차오르고 다 차면 봉긋해진다.
func heap() -> void:
	mound.visible = fill>.01
	if not mound.visible:
		return
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(-1)
	var p := func(i: int,k: int) -> Vector3:
		var u := i/10.
		var v := k/7.
		var x := (u-.5)*(PIT.x+.25*fill)
		var z := (v-.5)*(PIT.z+.25*fill)
		var hill := sin(u*PI)*sin(v*PI)
		return Vector3(x,-PIT.y+(PIT.y+.02)*fill+hill*(.12+.16*fill)+lumps.get_noise_2d(x*3.,z*3.)*.1*hill,z)
	for i in range(10):
		for k in range(7):
			var a: Vector3 = p.call(i,k)
			var b: Vector3 = p.call(i+1,k)
			var c: Vector3 = p.call(i+1,k+1)
			var d: Vector3 = p.call(i,k+1)
			for one: Vector3 in [a,b,c,a,c,d]:
				made.add_vertex(one)
	made.generate_normals()
	mound.mesh = made.commit()

# 앞이 트인 작은 본건물. 가운데에 비석이 서 있다.
func hut() -> void:
	var z0 := -5.9
	var z1 := -2.4
	form.box("stone",Vector3(-2.5,0,z0),Vector3(2.5,.3,z1))
	form.box("dark",Vector3(-2.3,.3,z0+.15),Vector3(2.3,.45,z1-.15))
	form.box("stone",Vector3(-.8,0,z1),Vector3(.8,.16,z1+.4))
	for x: float in [-2.1,2.1]:
		for z: float in [z0+.35,z1-.35]:
			form.box("dark",Vector3(x-.09,.45,z-.09),Vector3(x+.09,2.7,z+.09))
		form.box("dark",Vector3(x-.03,.45,z0+.35),Vector3(x+.03,1.3,z1-.35))
	form.box("dark",Vector3(-2.1,.45,z0+.32),Vector3(2.1,2.7,z0+.38))
	form.box("dark",Vector3(-2.3,2.55,z1-.46),Vector3(2.3,2.75,z1-.26))
	# 맞배지붕
	var mid := (z0+z1)*.5
	for s: float in [-1.,1.]:
		var low := Vector3(0,2.62,mid+s*2.45)
		var high := Vector3(0,3.75,mid)
		var way := (high-low).normalized()
		form.slab("tile",Transform3D(Basis(Vector3.RIGHT,way.cross(Vector3.RIGHT)*s,Vector3.RIGHT.cross(way.cross(Vector3.RIGHT)*s)),(low+high)*.5),Vector3(6.,.12,low.distance_to(high)))
	form.box("tile",Vector3(-3.05,3.68,mid-.13),Vector3(3.05,3.9,mid+.13))
	# 비석. 글자는 닳아 읽을 수 없다.
	form.box("stone",STONE+Vector3(-.5,0,-.35),STONE+Vector3(.5,.22,.35))
	form.slab("stone",Transform3D(Basis(Vector3.FORWARD,.03),STONE+Vector3(0,.92,0)),Vector3(.58,1.45,.2))
	form.slab("stone",Transform3D(Basis(Vector3.FORWARD,.79),STONE+Vector3(0,1.6,0)),Vector3(.4,.4,.18))
	# 금줄
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in range(9):
		var u := i/8.
		line.append(Vector3(lerpf(-2.05,2.05,u),2.42-sin(u*PI)*.18,z1-.3))
		thick.append(.05+sin(u*PI)*.045)
	form.root("mat",line,thick,false)
	for i in range(5):
		form.box("white",Vector3(-1.45+i*.7,1.88,z1-.31),Vector3(-1.31+i*.7,2.2,z1-.29),false)

func yard_goods() -> void:
	for x: float in [-2.6,2.6]:
		# 돌등
		form.box("stone",Vector3(x-.25,0,1.65),Vector3(x+.25,.18,2.15))
		form.box("stone",Vector3(x-.09,.18,1.81),Vector3(x+.09,.85,1.99))
		form.box("stone",Vector3(x-.22,.85,1.68),Vector3(x+.22,.95,2.12))
		form.box("stone",Vector3(x-.32,1.22,1.58),Vector3(x+.32,1.36,2.22))
		for a: float in [-.17,.17]:
			form.box("stone",Vector3(x+a-.03,.95,1.73),Vector3(x+a+.03,1.22,1.79))
			form.box("stone",Vector3(x+a-.03,.95,2.01),Vector3(x+a+.03,1.22,2.07))
	# 뿌리 틈 앞을 비켜 선 기둥문
	for x: float in [-1.7,1.7]:
		form.box("red",Vector3(x-.11,0,4.9),Vector3(x+.11,3.,5.12))
	form.box("red",Vector3(-2.3,2.95,4.86),Vector3(2.3,3.17,5.16))
	form.box("red",Vector3(-1.7,2.45,4.95),Vector3(1.7,2.6,5.07))
	# 회사가 가져다 둔 것들: 작업등, 손수레, 안전모, 삽
	form.box("iron",Vector3(-4.63,0,-.63),Vector3(-4.57,2.2,-.57))
	form.box("white",Vector3(-4.8,2.2,-.7),Vector3(-4.4,2.5,-.5))
	form.box("iron",Vector3(4.,.35,-.6),Vector3(5.2,.75,.2))
	form.box("black",Vector3(4.45,0,-.25),Vector3(4.55,.4,-.1))
	form.stick("iron",Vector3(5.1,.6,-.55),Vector3(5.9,.75,-.55),.05,.05)
	form.stick("iron",Vector3(5.1,.6,.15),Vector3(5.9,.75,.15),.05,.05)
	# 파낸 흙더미
	for one: Array in [[Vector3(2.3,0,-.5),.75],[Vector3(2.,0,.45),.6],[Vector3(5.8,0,3.),1.1],[Vector3(-5.9,0,3.6),1.2]]:
		hump(one[0],one[1])
	# 앞서 묻은 자리들. 줄지어 있다.
	for i in range(4):
		hump(Vector3(-5.6,0,-5.4+i*1.5),.62,.35)
		form.box("wood",Vector3(-6.35,0,-5.43+i*1.5),Vector3(-6.29,.55,-5.35+i*1.5))
		card(Vector3(-6.26,.44,-5.39+i*1.5),90.,"")
	# 가장 나중 것은 틈 바로 앞에 있다. 꽂아 둔 사원증의 이름이 보인다.
	hump(Vector3(-1.02,0,5.95),.52,.34)
	form.box("wood",Vector3(-.74,0,6.20),Vector3(-.70,.50,6.24))
	card(Vector3(-.72,.40,6.27),4.,"하라다")

## 흙더미마다 꽂아 둔 사원증
func card(at: Vector3,yaw: float,who: String) -> void:
	var one := Node3D.new()
	one.position = at
	one.rotation = Vector3(-.06,deg_to_rad(yaw),.05)
	add_child(one)
	for row: Array in [[Vector3.ZERO,Vector3(.115,.165,.004),Color(.78,.78,.74)],[Vector3(0,.062,.003),Vector3(.115,.040,.003),Color(.12,.34,.30)],[Vector3(-.026,.008,.003),Vector3(.042,.052,.003),Color(.40,.42,.44)]]:
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = row[1]
		node.mesh = mesh
		node.position = row[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = row[2]
		mat.roughness = .5
		node.material_override = mat
		one.add_child(node)
	if who!="":
		var words := Label3D.new()
		words.text = who
		words.font_size = 48
		words.pixel_size = .00072
		words.modulate = Color(.08,.08,.08)
		words.outline_size = 0
		words.shaded = true
		words.position = Vector3(0,-.048,.004)
		one.add_child(words)

func hump(at: Vector3,r: float,tall := .75) -> void:
	for k in range(8):
		for ring in range(2):
			var p := func(a: int,t: int) -> Vector3:
				var turn := (a%8)*TAU/8.
				var far := [r,r*.62,0.][t] as float
				return at+Vector3(cos(turn)*far*(1.+.15*sin(a%8*2.3)),[-.02,r*tall*.6,r*tall][t],sin(turn)*far)
			form.quad("soil",p.call(k,ring),p.call(k+1,ring),p.call(k+1,ring+1),p.call(k,ring+1))

# 담처럼 선 큰 나무의 밑동과 뿌리. 가운데 아래에 한 사람이 들어갈 틈이 있다.
func tree() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	for i in range(15):
		var x := lerpf(-3.4,3.4,i/14.)
		if absf(x)<.42:
			continue
		var line := PackedVector3Array()
		var thick := PackedFloat32Array()
		for k in range(6):
			var u := k/5.
			line.append(Vector3(x*lerpf(.62,1.15,u*u)+dice.randf_range(-.1,.1),lerpf(4.7,-.1,u),7.55-u*u*.55+dice.randf_range(-.05,.05)))
			thick.append(lerpf(.34,.15,u))
		if absf(line[4].x)<.6:
			line[4].x = .62*signf(x)
		if absf(line[5].x)<.6:
			line[5].x = .66*signf(x)
		form.root("bark",line,thick)
	form.root("bark",PackedVector3Array([Vector3(-1.1,1.0,7.5),Vector3(-.4,1.28,7.42),Vector3(.45,1.24,7.45),Vector3(1.1,.9,7.5)]),PackedFloat32Array([.16,.19,.18,.14]))
	bars = HareRough.new()
	add_child(bars)
	for x: float in [-.3,-.13,.14,.31]:
		var bent := dice.randf_range(-.05,.05)
		bars.root("bark",PackedVector3Array([Vector3(x,1.2,7.7),Vector3(x+bent,.62,7.66),Vector3(x-bent*.6,-.02,7.72)]),PackedFloat32Array([.032,.026,.036]))
	bars.pour()

## 잔뿌리를 걷어 낸다. 마당으로 나갈 수 있다.
func clear_way() -> void:
	bars.visible = false
	for hull: CollisionShape3D in bars.find_children("*","CollisionShape3D",true,false):
		hull.set_deferred("disabled",true)
