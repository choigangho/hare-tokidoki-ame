class_name HareCorner extends "res://world/buildings/Shop.gd"
## 건널목 맞은편. 두 집의 벽선을 기준으로 게시판과 수국 화단을 놓는다.
const Walk := preload("res://player/Walk.gd")
const WOOD := "755140"
const EDGE := "4d4137"
const SEA := "406476"
const RED := "b54f37"
var blooms := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func build(walker: Walk) -> void:
	position = Vector3(188.91,4.06,-72.57)
	rotation.y = -1.246
	load_type()
	board()
	# 멀리서 가는 획이 끊기지 않도록 작은 인쇄물에만 테두리를 더한다.
	for child in get_children():
		if child is Label3D:
			var text := child as Label3D
			text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			text.outline_size = 2
			text.outline_modulate = text.modulate
			text.visibility_range_end = 22.
	for x: float in [-.81,.81]:
		register_edge(walker,x,.046)
	finish_parts()

func register_edge(walker: Walk,x: float,z: float) -> void:
	var point := to_global(Vector3(x,0,z))
	walker.corner_edges.append(Vector2(point.x,point.z))

func board() -> void:
	for x: float in [-.81,.81]:
		piece(Vector3(x,.905,0),Vector3(.087,2.24,.094),WOOD)
		piece(Vector3(x,-.025,0),Vector3(.187,.45,.18),"928e80")
		piece(Vector3(x,.28,0),Vector3(.098,.21,.105),EDGE)
		span(Vector3(x,1.75,0),Vector3(x,1.986,.233),.057,.057,WOOD)
	piece(Vector3(0,1.398,0),Vector3(1.55,1.05,.06),"5a7167")
	for y: float in [.855,1.814,1.975]:
		piece(Vector3(0,y,.021),Vector3(1.74,.05,.096),WOOD)
	piece(Vector3(0,1.9,0),Vector3(1.55,.14,.061),WOOD)
	letter("夕 凪 町　掲 示 板",Vector3(0,1.897,.036),.084,PAPER)
	piece(Vector3(0,2.041,.086),Vector3(1.936,.064,.413),EDGE,Basis(Vector3.RIGHT,.14))
	piece(Vector3(0,2.08,.086),Vector3(1.963,.025,.43),SEA,Basis(Vector3.RIGHT,.14))
	piece(Vector3(0,.86,.084),Vector3(1.79,.023,.148),EDGE)
	for x: float in [-.81,.81]:
		for y: float in [.855,1.814]:
			piece(Vector3(x,y,.073),Vector3(.017,.017,.012),"a19e8b")
	# 여름 저녁 등불 축제. 물 위 등불과 반사광을 작은 판화처럼 겹친다.
	piece(Vector3(-.446,1.35,.035),Vector3(.539,.756,.005),PAPER)
	piece(Vector3(-.446,1.416,.039),Vector3(.5,.58,.002),SEA)
	letter("水辺の灯り",Vector3(-.446,1.617,.044),.078,PAPER)
	letter("八月八日　夕暮れから",Vector3(-.446,1.051,.043),.041,INK)
	for i in range(5):
		var x := -.639+i*.095
		var y := 1.396+.063*sin(i*4.)
		var color := RED if i%2==0 else "fac572"
		piece(Vector3(x,y,.042),Vector3(.065,.091,.002),color)
		for s: int in [-1,1]:
			piece(Vector3(x,y+.046*s,.043),Vector3(.07,.008,.002),INK)
		for j in range(4):
			piece(Vector3(x+.011*sin(j*4.+i),1.246-.031*j,.042),Vector3(.064-j*.011,.013,.002),color)
	for i in range(3):
		var x := -.002+i*.295
		var y := 1.52-.019*i
		piece(Vector3(x,y,.036),Vector3(.258,.383,.004),[PAPER,"e0ba85","c6d3ca"][i])
		letter(["朝の体操","古本市","清掃の日"][i],Vector3(x,y+.115,.041),.05,INK)
		letter(["朝 六時半\n小学校 校庭","日曜日\n港の広場","毎月 第一土曜\n坂の下 集合"][i],Vector3(x,y-.047,.041),.03,INK)
		piece(Vector3(x,y+.059,.041),Vector3(.215,.006,.002),RED)
		piece(Vector3(x,y+.178,.044),Vector3(.019,.019,.008),RED)
	piece(Vector3(.213,1.108,.036),Vector3(.68,.23,.006),PAPER)
	letter("夕 凪　写 真 展",Vector3(.213,1.149,.043),.063,SEA)
	letter("港の昔と今　　公民館 二階",Vector3(.213,1.057,.043),.037,INK)

func garden(walker: Walk) -> void:
	position = Vector3(182.78,3.92,-72.25)
	rotation.y = .559
	rng.seed = 144
	blooms.begin(Mesh.PRIMITIVE_TRIANGLES)
	piece(Vector3(0,-.06,0),Vector3(2.715,.48,.646),"574339")
	for i in range(7):
		var x := (i-3)*.394
		piece(Vector3(x,-.033,.34),Vector3(.39,.53,.105),"978979" if i%3 else "a59687")
		piece(Vector3(x,.24,.34),Vector3(.391,.031,.133),"b3a692")
		piece(Vector3(x,-.042,.342),Vector3(.39,.1,.11),"746b62")
		if i==0 or i==6:
			register_edge(walker,x*1.1,.29)
	for side: float in [-1,1]:
		piece(Vector3(side*1.32,-.035,-.02),Vector3(.114,.525,.62),"978979")
	for i in range(17):
		var root := Vector3((i-8)*.147,.17,.12+sin(i*2.7)*.178)
		var top := root+Vector3(rng.randf_range(-.1,.1),rng.randf_range(.36,.87),rng.randf_range(-.08,.13))
		span(root,top,.015,.014,"4c6037")
		for j in range(14):
			var angle := j*2.4+i
			var start := root.lerp(top,.17+j*.058)
			var dir := Vector3(cos(angle),.19,sin(angle))
			var length_m := rng.randf_range(.155,.292)
			var tip := start+dir*length_m-Vector3.UP*.075
			var mid := start+dir*length_m*.5+Vector3.UP*.026
			var wing := dir.cross(Vector3.UP)*length_m*.267
			var green := Color("304729").lerp(Color("659049"),rng.randf_range(.0,.6)*j/13.)
			for s: int in [-1,1]:
				var edge := mid+wing*s-Vector3.UP*.038
				face(start,mid,edge,green)
				face(mid,tip,edge,green.lightened(.041))
		flower(top,rng.randf_range(.083,.141),Color(["6485ca","8976b8","9ca7dc","536ebc"][i%4]))
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	blooms.set_material(mat)
	var flowers := MeshInstance3D.new()
	flowers.mesh = blooms.commit()
	flowers.visibility_range_end = 52.
	add_child(flowers)
	finish_parts()

func flower(top: Vector3,r: float,tint: Color) -> void:
	for i in range(52):
		var h := 1.-i*.027
		var radial := sqrt(1.-h*h)
		var n := Vector3(cos(i*2.4)*radial,h,sin(i*2.4)*radial)
		var center := top+n*r
		var right := n.cross(Vector3.FORWARD).normalized()
		var pink := tint.darkened(rng.randf_range(.0,.19))
		for j in range(4):
			var d := right.rotated(n,j*PI*.5+i)
			var side := d.cross(n)*r*.162
			var edge := center+(d*.25+n*.053)*r
			face(center,edge+side,edge-side,pink)
			face(center,edge-side,center+(d*.16-d.cross(n)*.26-n*.155)*r,pink.darkened(.24))

func face(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	blooms.set_normal(normal)
	blooms.set_color(tint.srgb_to_linear())
	blooms.add_vertex(a)
	blooms.add_vertex(b)
	blooms.add_vertex(c)
