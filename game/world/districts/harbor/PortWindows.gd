extends "res://world/buildings/Shop.gd"
## 귤 가게 옆 세 진열창. 골목을 향하는 벽을 따라 기존 차양 아래에 맞춘다.
const OAK := "825b42"
const TRIM := "46352b"
const SEA := "345760"
const RED := "aa543a"
const WHEAT := "d2aa6b"
const GLOW := "ffe0a1"
const COLORS := [SEA,RED,PAPER,WHEAT,"778774"]
var concrete: Texture2D
var rounds: Dictionary = {}
var cases: Array[Vector2] = []

func build(house: Dictionary) -> void:
	var preserves: bool = house.id=="B2566"
	var edge := 3 if preserves else 1
	var a: Array = house.poly[edge+1]
	var b: Array = house.poly[edge]
	position = Vector3(a[0],house.z+.45,-float(a[1]))
	var axis := (Vector3(b[0],position.y,-float(b[1]))-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	if preserves:
		window(8.505,5.07,6)
		marmalade()
	else:
		window(1.88,3.16,4)
		window(5.635,3.16,4)
		workroom()
		totes()
	finish_parts()
	for tint: String in rounds:
		var tube := CylinderMesh.new()
		tube.top_radius = .5
		tube.bottom_radius = .5
		tube.radial_segments = 14
		tube.rings = 1
		tube.material = part_material(tint)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = tube
		batch.instance_count = rounds[tint].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i,rounds[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 51.

func part_material(tint: String) -> Material:
	if timber and tint in [OAK,TRIM]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint=="867d6b" and concrete:
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.5,1.5,1.5)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	if tint==GLOW or tint=="ce6c24" or tint==WHEAT:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.65 if tint==GLOW else .19
	return mat

func box(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	piece(Vector3(x,y,z),Vector3(w,h,d),tint)

func cylinder(at: Vector3,w: float,h: float,tint: String,rotation_x:=0.) -> void:
	if not rounds.has(tint):
		rounds[tint] = []
	rounds[tint].append(Transform3D(Basis(Vector3.RIGHT,rotation_x)*Basis.from_scale(Vector3(w,h,w)),at))

func window(cx: float,w: float,panes: int) -> void:
	cases.append(Vector2(cx,w))
	box(cx,-.48,.104,w,1.01,.207,"867d6b")
	box(cx,.017,.164,w+.045,.067,.328,TRIM)
	box(cx,1.17,.087,w,2.16,.032,TRIM)
	box(cx,.24,.188,w,.48,.238,OAK)
	for i in range(panes*5):
		box(cx+w*((i+.5)/(panes*5)-.5),.258,.31,w/(panes*5)-.008,.377,.017,TRIM)
	for i in range(panes+1):
		if cx<2. and i==2:
			continue
		box(cx+w*(float(i)/panes-.5),1.32,.333,.048,1.833,.039,OAK)
	for y: float in [.46,1.951,2.199]:
		box(cx,y,.22,w+.032,.058,.29,OAK)
	for i in range(panes):
		var x := cx+w*((i+.5)/panes-.5)
		box(x,2.077,.13,w/panes-.06,.204,.05,WHEAT)
		box(x,1.905,.192,w/panes-.16,.022,.055,GLOW)
	for i in range(2):
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(cx+(i-.5)*w*.45,2.11,.62)
		lamp.rotation.x = -1.10
		lamp.spot_angle = 62.
		lamp.spot_range = 2.1
		lamp.light_color = Color("ffe0ac")
		lamp.light_energy = 1.23
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 11.
		lamp.distance_fade_length = 5.
		add_child(lamp)
	var pane := QuadMesh.new()
	pane.size = Vector2(w,1.69)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.31,.51,.54,.12)
	mat.roughness = .23
	pane.material = mat
	var glass := MeshInstance3D.new()
	glass.mesh = pane
	glass.position = Vector3(cx,1.322,.315)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

func marmalade() -> void:
	box(8.505,2.33,.877,5.14,.165,.042,"b76832")
	letter("島のジャム　　と　　果実水",Vector3(8.505,2.332,.905),.116,PAPER)
	for bay in range(6):
		var x := 8.505+(bay-2.5)*.845
		if bay in [0,5]:
			for j in range(27):
				box(x,1.86-j*.043,.226,.788,.039,.023,WHEAT if j%4 else OAK)
			for dx: float in [-.28,.28]:
				box(x,1.298,.243,.012,1.18,.012,TRIM)
			continue
		var juice := bay==2 or bay==4
		for row in range(3):
			var y := .538+.343*row
			box(x,y,.2,.82,.046,.201,OAK)
			for j in range(5):
				if (j+bay*3+row*2)%11==0:
					continue
				var sx := x+(j-2)*.144
				var tint: String = ["ce6c24",WHEAT,RED][(bay+row)%3]
				var h := .192 if juice else .122
				var w := .087 if juice else .116
				cylinder(Vector3(sx,y+.023+h*.5,.213),w,h,tint)
				cylinder(Vector3(sx,y+.025+h*.5,.213),w+.003,.052,PAPER)
				if juice:
					cylinder(Vector3(sx,y+.244,.213),.044,.065,tint)
				cylinder(Vector3(sx,y+(.281 if juice else .15),.213),.051 if juice else .119,.021,TRIM)
				box(sx,y+.025+h*.5,.217+w*.5,.022,.021,.004,RED)
		box(x,1.732,.143,.643,.194,.026,PAPER)
		letter(["甘夏","レモン","いちじく","みかん"][bay-1],Vector3(x,1.732,.162),.112,TRIM)

func workroom() -> void:
	box(1.88,2.796,.122,2.73,.367,.045,SEA)
	letter("帆 布 工 房　　潮 目",Vector3(1.88,2.8,.156),.19,PAPER)
	box(1.88,1.375,.115,1.57,.99,.014,"917655")
	box(1.88,.763,.21,3.11,.088,.222,OAK)
	for i in range(6):
		var h := .64+.09*sin(i*2.2)
		cylinder(Vector3(.43+.116*i,.807+h*.5,.22),.11,h,COLORS[i%5])
		cylinder(Vector3(.43+.116*i,.83+h,.22),.04,.051,OAK)
	for j in range(2):
		for i in range(6):
			box(2.54+j*.42,.831+i*.051,.203,.372,.047,.18,COLORS[(i+2*j)%5])
	# 검은 재봉틀의 바늘과 노루발, 실타래, 오른쪽 손바퀴.
	box(1.85,.841,.218,.662,.064,.167,"262623")
	box(2.033,1.007,.215,.115,.332,.141,"262623")
	box(1.84,1.14,.214,.522,.11,.145,"262623")
	box(1.622,1.077,.213,.112,.208,.127,"262623")
	box(1.61,.924,.238,.012,.104,.012,"bcb297")
	box(1.61,.878,.241,.06,.012,.045,"bcb297")
	box(1.843,1.15,.29,.39,.009,.006,WHEAT)
	cylinder(Vector3(1.96,1.25,.212),.061,.115,RED)
	cylinder(Vector3(2.112,1.123,.218),.179,.096,"262623",PI/2)
	cylinder(Vector3(2.112,1.123,.27),.118,.014,OAK,PI/2)
	for i in range(3):
		box(1.33+.65*i,1.604,.12,.49,.42,.013,PAPER)
		for j in range(4):
			box(1.33+.65*i,1.681-j*.056,.13,.28+.056*sin(i+j),.012,.007,OAK)
	box(1.88,2.324,.872,3.239,.155,.033,SEA)
	letter("修 理　承 り ま す",Vector3(1.88,2.323,.893),.098,PAPER)

func totes() -> void:
	box(5.635,2.796,.122,2.73,.367,.045,SEA)
	letter("鞄　と　小 物",Vector3(5.635,2.8,.156),.187,PAPER)
	box(5.635,1.801,.184,3.11,.035,.036,OAK)
	for i in range(4):
		var x := 5.635+(i-1.5)*.79
		var tint: String = COLORS[i]
		box(x,1.304,.2,.496,.414,.133,PAPER if i!=2 else SEA)
		box(x,1.139,.2,.496,.112,.138,tint)
		for s: int in [-1,1]:
			box(x+s*.118,1.394,.272,.033,.442,.012,tint)
			span(Vector3(x+s*.118,1.615,.272),Vector3(x+s*.05,1.8,.184),.033,.014,tint)
		box(x,1.8,.184,.13,.035,.038,tint)
		box(x,1.371,.273,.111,.054,.009,tint)
		box(x,.536,.208,.773,.044,.209,OAK)
		box(x,.846,.208,.773,.044,.209,OAK)
		for j in range(3):
			box(x+(j-1)*.207,.649,.214,.181,.147,.1,COLORS[(i+j)%5])
			box(x+(j-1)*.207,.714,.268,.173,.009,.008,PAPER)
