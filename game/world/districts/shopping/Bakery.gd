extends "res://world/buildings/Shop.gd"
## 육교 건너 삼거리. 기존 줄무늬 차양과 오른쪽 출입문 사이에 진열창을 단다.
const OAK := "855135"
const TRIM := "53382a"
const CREAM := "eddbb4"
const RED := "993f32"
const LAMP := "ffda8b"
var buns: Array[Transform3D] = []

func build(house: Dictionary,walker: HareWalk) -> void:
	var a: Array = house.poly[3]
	var b: Array = house.poly[2]
	position = Vector3(a[0],house.z+.2,-float(a[1]))
	var axis := (Vector3(b[0],position.y,-float(b[1]))-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	box(2.455,1.34,.085,4.65,2.35,.045,"37261f")
	box(2.455,.27,.23,4.65,1.03,.43,"704638")
	for i in range(23):
		box(.255+i*.2,.37,.449,.19,.77,.021,OAK if i%4 else "805033")
	for y: float in [.02,.76,2.44]:
		box(2.455,y,.29,4.71,.095,.44,TRIM)
	for i in range(3):
		var x := .19+(i+.5)*1.51
		case_window(x,i)
	for i in range(4):
		box(.19+i*1.51,1.59,.47,.084,1.77,.085,TRIM)
		box(.19+i*1.51,1.59,.515,.043,1.74,.012,OAK)
	for x: float in [.17,4.72]:
		var p := to_global(Vector3(x,0,.51))
		walker.shop_edges.append(Vector2(p.x,p.z))
	box(2.91,2.62,.974,5.64,.19,.038,RED)
	box(2.91,2.56,.996,5.63,.01,.008,CREAM)
	letter("自 家 製 パ ン",Vector3(2.91,2.64,1),.102,CREAM)
	box(2.88,3.96,.148,4.72,1.12,.095,TRIM)
	box(2.88,3.96,.203,4.61,1.02,.029,CREAM)
	letter("坂 風 パ ン 店",Vector3(2.88,4.04,.23),.48,RED)
	letter("食パン　・　菓子パン",Vector3(2.88,3.63,.23),.133,TRIM)
	for x: float in [1.17,4.58]:
		span(Vector3(x,4.64,0),Vector3(x,4.75,.53),.037,.036,TRIM)
		box(x,4.7,.54,.28,.091,.23,"506660")
		box(x,4.65,.54,.21,.022,.16,LAMP)
	# 모퉁이를 돌아오는 쪽에서도 읽히도록 간판 두 면을 따로 배치한다.
	box(5.56,3.95,.37,.145,1.12,.53,TRIM)
	for sign_side: float in [-1,1]:
		box(5.56+sign_side*.074,3.95,.37,.012,1.035,.51,RED)
		letter("パ\nン",Vector3(5.56+sign_side*.086,3.95,.37),.302,CREAM,sign_side*PI/2)
	letter("営業中",Vector3(5.26,1.07,.112),.083,PAPER)
	box(5.26,1.07,.087,.38,.147,.035,RED)
	var pane := QuadMesh.new()
	pane.size = Vector2(4.53,1.61)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.38,.55,.61,.13)
	glass.roughness = .18
	pane.material = glass
	var window := MeshInstance3D.new()
	window.mesh = pane
	window.position = Vector3(2.455,1.6,.503)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.visibility_range_end = 79.
	add_child(window)
	cooling_window(house,walker,glass)
	finish_parts()
	draw_buns()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 79.

# 골목 쪽 첫 창. 벽이 정면과 직각이 아니므로 실제 모서리에서 옆면 좌표계를 잡는다.
func cooling_window(house: Dictionary,walker: HareWalk,glass: Material) -> void:
	var back: Array = house.poly[1]
	var front: Array = house.poly[2]
	var corner := to_local(Vector3(front[0],position.y,-float(front[1])))
	var side := to_local(Vector3(back[0],position.y,-float(back[1])))-corner
	var along := side.normalized()
	var wall := Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),corner)
	var frame := preload("res://world/buildings/Structure.gd").new()
	frame.transform = wall
	add_child(frame)
	frame.piece(Vector3(1.675,1.65,.075),Vector3(1.69,1.16,.037),TRIM)
	for i in range(11):
		frame.piece(Vector3(.925+i*.15,1.65,.1),Vector3(.146,1.09,.024),"98633e")
	for x: float in [.818,2.532]:
		frame.piece(Vector3(x,1.65,.168),Vector3(.075,1.22,.35),TRIM)
		var edge := frame.to_global(Vector3(x,0,.345))
		walker.shop_edges.append(Vector2(edge.x,edge.z))
	for y: float in [1.065,2.235]:
		frame.piece(Vector3(1.675,y,.189),Vector3(1.83,.092,.39),TRIM)
		frame.piece(Vector3(1.675,y,.383),Vector3(1.84,.034,.018),OAK)
	for x: float in [.877,1.675,2.473]:
		frame.piece(Vector3(x,1.65,.336),Vector3(.036,1.09,.042),OAK)
	frame.piece(Vector3(1.675,1.947,.336),Vector3(1.63,.04,.042),OAK)
	for i in range(9):
		frame.piece(Vector3(1.035+i*.16,2.083,.337),Vector3(.015,.24,.025),OAK)
	piece(wall*Vector3(1.675,2.168,.225),Vector3(1.46,.022,.068),LAMP,wall.basis)
	for row in range(3):
		var y := 1.14+row*.266
		frame.piece(Vector3(1.675,y,.214),Vector3(1.59,.023,.216),"484039")
		frame.piece(Vector3(1.675,y+.018,.311),Vector3(1.59,.027,.015),"93897a")
		for i in range(8):
			if (row==0 and i<3) or (row==2 and i>5):
				continue
			var x := 1.004+.19*i
			var p := wall*Vector3(x,y+.053,.218)
			bun(p.x,p.y,p.z,.084,.059,.083)
			if row==1:
				piece(p+Vector3.UP*.056,Vector3(.073,.009,.026),CREAM,wall.basis)
	var pane := QuadMesh.new()
	pane.size = Vector2(1.61,1.09)
	pane.material = glass
	var window := MeshInstance3D.new()
	window.mesh = pane
	window.position = Vector3(1.675,1.65,.325)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(window)
	# 얕은 철판 차양과 벽에 고정한 삼각 받침.
	var slope := Basis(Vector3.RIGHT,.16)
	frame.piece(Vector3(1.675,2.399,.294),Vector3(2.04,.038,.66),"536960",slope)
	frame.piece(Vector3(1.675,2.325,.62),Vector3(2.05,.07,.037),"40524e")
	for i in range(6):
		frame.piece(Vector3(.7+i*.39,2.424,.294),Vector3(.019,.026,.66),"687c71",slope)
	for x: float in [.826,2.524]:
		frame.span(Vector3(x,2.075,.312),Vector3(x,2.335,.565),.023,.025,TRIM)
	# 지붕 물받이 아래부터 뒷모서리까지 이어지는 덮개와 배수구.
	var pitch := side.length()/23.
	for i in range(23):
		var x := (i+.5)*pitch
		frame.piece(Vector3(x,-.226,.177),Vector3(pitch+.001,.065,.35),"4f5049")
		if i in [0,10,21]:
			for j in range(13):
				frame.piece(Vector3(x+pitch*((j+.5)/13.-.5),-.188,.177),Vector3(.019,.015,.29),"797c75")
			for z: float in [.024,.33]:
				frame.piece(Vector3(x,-.188,z),Vector3(pitch,.016,.029),"797c75")
		else:
			frame.piece(Vector3(x,-.197,.177),Vector3(pitch-.009,.031,.329),"a49e8e" if i%3 else "989589")
			for dx: float in [-.21,.21]:
				frame.piece(Vector3(x+dx,-.181,.177),Vector3(.026,.004,.089),"4f5049")
	frame.finish_parts()
	for child in frame.get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 52.

func box(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	piece(Vector3(x,y,z),Vector3(w,h,d),tint)

func case_window(x: float,index: int) -> void:
	box(x,1.6,.124,1.47,1.61,.021,"68412b")
	for j in range(6):
		box(x+(j-2.5)*.232,2.125,.154,.226,.45,.035,"ce935b" if j%2 else "bc814b")
	if index==1:
		box(x,2.1,.22,1.01,.29,.044,TRIM)
		letter("焼きたて",Vector3(x,2.1,.25),.135,CREAM)
	box(x,1.87,.31,1.49,.066,.39,TRIM)
	box(x,2.33,.345,1.08,.035,.075,LAMP)
	for row in range(3):
		var y := .86+row*.34
		box(x,y,.3,1.49,.04,.37,OAK)
		box(x,y+.028,.3,1.34,.017,.317,CREAM)
		box(x,y+.035,.45,1.35,.058,.025,"cd8743")
		box(x-.42,y,.488,.137,.072,.009,PAPER)
		box(x-.42,y,.494,.086,.015,.004,INK)
		if (index+row)%3==0:
			for j in range(4):
				if (index==0 and j==2) or (index==2 and j>1):
					continue
				var sx := x+(j-1.5)*.295
				box(sx,y+.118,.316,.25,.164,.204,"da9049")
				for n in range(3):
					bun(sx+(n-1)*.076,y+.199,.316,.059,.056,.102)
		else:
			for j in range(6):
				if (index+row*3+j*2)%7==0 or (index==1 and row==1 and j<3):
					continue
				var sx := x+(j-2.5)*.21
				var radius := .056+.008*((index+j)%3)
				bun(sx,y+.036+.71*radius,.346,.097,radius,.093)
				if index==0 and row==2:
					box(sx,y+.036+radius*1.25,.409,.134,.018,.024,CREAM)
				elif index==1 or row==1:
					box(sx,y+.036+radius*1.54,.395,.064,.021,.027,"734127")
	box(x,1.88,.48,1.48,.05,.044,OAK)

func bun(x: float,y: float,z: float,w: float,h: float,d: float) -> void:
	buns.append(Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))

func draw_buns() -> void:
	var loaf := SphereMesh.new()
	loaf.radius = 1.
	loaf.height = 2.
	loaf.radial_segments = 20
	loaf.rings = 10
	var crust := ShaderMaterial.new()
	crust.shader = preload("res://shaders/Crust.gdshader")
	loaf.material = crust
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = loaf
	batch.instance_count = buns.size()
	for i in range(buns.size()):
		batch.set_instance_transform(i,buns[i])
	var rack := MultiMeshInstance3D.new()
	rack.multimesh = batch
	add_child(rack)

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [LAMP,"ce935b","bc814b","da9049"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.6 if tint==LAMP else .38
	return mat
