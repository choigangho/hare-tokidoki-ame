class_name HareQuay extends "res://world/buildings/Structure.gd"
## 상점길 끝 물가. +X는 해안도로 방향, +Z는 바다 쪽.
const Landing := preload("res://world/districts/harbor/Landing.gd")
const PierLight := preload("res://world/districts/harbor/PierLight.gd")
const IRON := "405453"
const TOP := "8e9586"
const WHITE := "f2e7cd"
const BLUE := "29606d"
const ORANGE := "db562c"
const RUBBER := "262f32"
var park_paths: Array[PackedVector2Array] = []
var market_paths: Array[PackedVector2Array] = []
var waiting := PackedVector3Array()
var benches: Vector2
var beds: Vector2
var life_ring := TorusMesh.new()
var boat := Node3D.new()
var berth := Vector3.ZERO
var elapsed := 0.
var moorings: Array[MeshInstance3D] = []
var anchors := PackedVector3Array()
var fenders: Array[MeshInstance3D] = []
var cleats := PackedVector3Array()

func build(data: Dictionary,timber: Texture2D = null,cement: Texture2D = null) -> void:
	position = Vector3(data.center[0],data.height,-float(data.center[1]))
	rotation.y = data.angle
	benches = Vector2(data.benches[0],data.benches[1])
	beds = Vector2(data.planters[0],data.planters[1])
	if data.has("stop"):
		var stop := preload("res://world/roads/Stop.gd").new()
		stop.name = "Stop"
		add_child(stop)
		stop.timber = timber
		stop.build(data.stop,cement)
	var half := float(data.half)-.106
	var shore := float(data.end)-.115
	var road := float(data.start)+.115
	barrier(Vector3(-half,0,shore),Vector3(half,0,shore),true)
	for sign_x: float in [-1,1]:
		var start := Vector3(sign_x*half,0,road)
		if data.has("gate") and (sign_x>0. or data.has("west_back")):
			barrier(start,Vector3(sign_x*half,0,data.gate[0]),true)
			barrier(Vector3(sign_x*half,0,data.gate[1]),Vector3(sign_x*half,0,shore),true)
		else:
			barrier(start,Vector3(sign_x*half,0,shore),true)
		barrier(start,Vector3(sign_x*2.6,0,road),false)
	if data.has("west_back"):
		# 해안 건물 윤곽 (248.54, -58.03)의 긴 변과 짧은 변. 현관은 시장을 향한다.
		var house := preload("res://world/districts/harbor/SailRow.gd").new()
		house.name = "MarketHouse"
		house.position = Vector3(-61.956,.025,46.728)
		house.rotation.y = atan2(3.158,-1.77)
		add_child(house)
		house.timber = timber
		house.market_office()
		# 기존 해안도로 난간이 끊기는 곳만 이어 붙인다.
		var rear := PackedVector3Array()
		for p: Array in data.west_back:
			rear.append(Vector3(p[0],.025,p[1]))
		for trail: Array in data.get("park_paths",[]):
			var points := PackedVector2Array()
			for pair: Array in trail:
				points.append(Vector2(pair[0],-pair[1]))
			park_paths.append(points)
		if data.has("market_paths"):
			for trail: Array in data.market_paths:
				var points := PackedVector2Array()
				for pair: Array in trail:
					points.append(Vector2(pair[0],-pair[1]))
				market_paths.append(points)
			# 기존 보행 구역 안쪽까지 흔적을 이어 두 집 사이에서도 바다로 내려가는 길이 읽히게 한다.
			market_paths[1].append_array(PackedVector2Array([Vector2(221.49,-28.79),Vector2(222.26,-30.56),
				Vector2(222.32,-32.45),Vector2(221.94,-34.73),Vector2(221.62,-36.89)]))
			market_crossing(rear)
			var grove := preload("res://world/districts/harbor/MarketWalk.gd").new()
			add_child(grove)
			grove.global_transform = Transform3D.IDENTITY
			grove.build(timber)
		else:
			barrier(rear[4],rear[5],false)
			barrier(rear[5],rear[6],false)
		for i: int in [0,9]:
			barrier(rear[i],rear[i+1],false)
		var corner := Vector3(rear[-1].x,.025,42.89)
		barrier(rear[-1],corner,false)
		barrier(corner,Vector3(-53.,.025,42.89),false)
	if data.has("shelters"):
		for pair: Array in data.shelters:
			var landing := Landing.new()
			landing.name = "EastLanding" if pair[0]>0. else "WestLanding"
			landing.position = Vector3(pair[0],.025,pair[1])
			add_child(landing)
			landing.timber = timber
			landing.build(pair[0]>0.)
			waiting.append_array(landing.transform*landing.seats)
		var back := Vector3(18.,.025,data.back_edge)
		var end := Vector3(data.pier_end,.025,data.back_edge+(data.pier_end-18.)*data.skew)
		barrier(back,end,false)
		if data.has("promenade"):
			var entrance := Vector3(end.x,.025,data.promenade[0])
			var exit_post := Vector3(end.x,.025,data.promenade[1])
			var corner := Vector3(data.promenade[2],.025,entrance.z)
			barrier(end,entrance,false)
			barrier(exit_post,Vector3(end.x,.025,19.89),false)
			barrier(entrance,corner,false)
			barrier(corner,Vector3(corner.x,.025,44.88),false)
			for point: Array in data.lights:
				var tower := PierLight.new()
				tower.name = "WhiteLight" if point[0]>0. else "RedLight"
				tower.position = Vector3(point[0],.025,point[1])
				add_child(tower)
				tower.build(point[0]<0.)
				var sign := get_node("EastLanding" if point[0]>0. else "WestLanding") as Landing
				var plate := tower.position+Vector3(0,1.56,-.958)-sign.position
				sign.letter("朝霧港東灯台" if point[0]>0. else "朝霧港西灯台",plate,.047,WHITE,PI,25.)
		else:
			barrier(end,Vector3(end.x,.025,19.89),false)
	for x: float in data.lamps:
		lamp(Vector3(x,0,data.lamp_depth))
	life_ring.inner_radius = .228
	life_ring.outer_radius = .367
	life_ring.rings = 64
	life_ring.ring_segments = 16
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://shaders/Buoy.gdshader")
	life_ring.material = enamel
	for x: float in [-12.,4.,15.5]:
		ring(Vector3(x,.84,shore-.107))
	for x: float in [-15,-8,-4,0,4,8,12,16]:
		piece(Vector3(x,-1.08,shore+.18),Vector3(.29,2.16,.23),RUBBER)
	finish_parts()
	berth = Vector3(2.4,.25-data.height,shore+2.05)
	add_child(boat)
	boat.position = berth
	skiff()
	for i in range(2):
		var point := Vector3([-3.8,8.15][i],.18,shore+.236)
		anchors.append(point)
		cleats.append(Vector3([-3.62,3.68][i],.79 if i==0 else 1.,-.48))
		piece(point-Vector3.UP*.07,Vector3(.245,.27,.222),IRON)
		piece(point+Vector3.UP*.068,Vector3(.414,.06,.242),RUBBER)
		for j in range(4):
			var rope := MeshInstance3D.new()
			var cord := CylinderMesh.new()
			cord.radial_segments = 6
			cord.rings = 1
			cord.material = part_material("9b8157")
			rope.mesh = cord
			rope.visibility_range_end = 64.
			moorings.append(rope)
			add_child(rope)
	finish_parts()
	planting()
	_process(0.)

func planting() -> void:
	# 수국 아래 낮은 잎과 화단 주변에 떨어진 잎은 가까운 거리에서만 그린다.
	var patch := HareBorder.new()
	var rng := patch.rng
	rng.seed = 27883
	var bolts := {}
	for i in 2:
		var center := Vector3(beds[i],.483,9.35)
		for j in 33:
			var angle := rng.randf()*TAU
			var radial := Vector3(cos(angle),0,sin(angle))
			var root := center+radial*rng.randf_range(.38,.86)
			for k in 12:
				var spread := rng.randf()*TAU
				var tint := Color("507343").lerp(Color("95a14d"),rng.randf())
				patch.leaf(root,Vector3(sin(spread),0,cos(spread)),rng.randf_range(.065,.22),
						rng.randf_range(.08,.19),rng.randf_range(.009,.023),tint)
		for j in 57:
			var turn := rng.randf()*TAU
			var offset := Vector3(cos(turn),0,sin(turn))
			var radius := 1.13/maxf(absf(offset.x),absf(offset.z))+pow(rng.randf(),3.)*1.6
			var at := center+offset*radius
			at.y = .003
			var yaw := rng.randf_range(-1.3,1.3)
			var leaf := Color("806339").lerp(Color("b5984d"),rng.randf())
			patch.leaf(at,Vector3(cos(yaw),0,sin(yaw)),.008,rng.randf_range(.053,.096),.019,leaf)
		for side: float in [-1.,1.]:
			for j in 5:
				tube(bolts,Vector3(benches[i]+side*.814,.488,10.68+j*.092),.009,.003,TOP)
			for z: float in [10.64,11.08]:
				tube(bolts,Vector3(benches[i]+side*.814,.096,z),.019,.019,IRON)
	finish_tubes(bolts,8)
	var verge := MeshInstance3D.new()
	verge.mesh = patch.mesh_from_faces()
	verge.visibility_range_end = 32.
	verge.visibility_range_end_margin = 4.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .9
	verge.material_override = mat
	add_child(verge)

func dress_deck(materials: Dictionary) -> void:
	var soil := materials.get("Soil") as ShaderMaterial
	if soil and market_paths.size()==3:
		for i in 3:
			soil.set_shader_parameter("market_walk_%d"%i,market_paths[i])
	var wharf := materials.get("Wharf") as ShaderMaterial
	if wharf and has_node("WhiteLight"):
		var east := get_node("WhiteLight") as PierLight
		var west := get_node("RedLight") as PierLight
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://shaders/PierLight.gdshader")
		for texture: String in ["stone","grit"]:
			enamel.set_shader_parameter(texture,wharf.get_shader_parameter(texture))
		for tower: PierLight in [east,west]:
			tower.ship.material_override = enamel
		wharf.set_shader_parameter("lights",Vector4(east.position.x,east.position.z,west.position.x,west.position.z))
	for kind: String in ["QuayDeck","QuayBench"]:
		var mat := materials.get(kind) as ShaderMaterial
		if mat:
			mat.set_shader_parameter("quay",global_transform.affine_inverse())
			mat.set_shader_parameter("benches",benches)
			mat.set_shader_parameter("beds",beds)

func seat_index(eye: Vector3) -> int:
	if eye.distance_squared_to(global_position)>1900.:
		return -1
	var p := to_local(eye)
	if absf(p.y-1.56)>.16:
		return -1
	for index in waiting.size():
		var d := p-waiting[index]
		if absf(d.x)<1.12 and d.z>.42 and d.z<1.36:
			return index+2
	if p.z<11.27 or p.z>12.06:
		return -1
	for i in 2:
		if absf(p.x-benches[i])<1.1:
			return i
	return -1

func seat_eye(i: int) -> Vector3:
	if i>=2:
		return to_global(waiting[i-2])
	return to_global(Vector3(benches[i],1.29,10.956))

func seat_view(i: int) -> Vector3:
	if i>=2:
		return to_global(waiting[i-2]+Vector3(0,-1.15,24.))
	# 서쪽 자리에서는 빨간 등대, 동쪽에서는 어선과 건너편 섬을 바라본다.
	return to_global(Vector3(-17.6,.31,30.) if i==0 else Vector3(1.5,.05,27.))

func market_crossing(rear: PackedVector3Array) -> void:
	# 시장 쪽 3m를 열어 횡단보도 양쪽에 난간 끝을 맞춘다.
	barrier(rear[4],Vector3(-35.33,.025,15.97),false)
	barrier(Vector3(-38.09,.025,17.46),rear[6],false)
	var axis := Vector3(.533,0,-.846)
	var sea := Vector3(.846,0,.533)
	var frame := global_basis.inverse()*Basis(axis,Vector3.UP,sea)
	var center := to_local(Vector3(250.8,2.345,16.54)+sea*5.94)
	for j in 10:
		var tile := center+frame.x*((j-4.5)*.30)
		piece(tile,Vector3(.295,.022,.295),"c4943c",frame)
		for a in 5:
			for b in 5:
				piece(tile+frame*Vector3(.056*(a-2),.014,.056*(b-2)),Vector3(.027,.009,.027),"e3b053",frame)

func barrier(a: Vector3,b: Vector3,water: bool) -> void:
	var steps := ceili(a.distance_to(b)/1.84)
	var up := Vector3.UP
	var high := 1.035 if water else .82
	for i in range(steps+1):
		var foot := a.lerp(b,float(i)/steps)
		piece(foot+up*high*.52,Vector3(.071,high,.071),IRON)
		piece(foot+up*.151,Vector3(.129,.073,.129),TOP)
		if water and i<steps:
			for k in range(1,12):
				var at := a.lerp(b,(i+float(k)/12)/steps)
				piece(at+up*.62,Vector3(.017,.757,.017),IRON)
	for h: float in [.248,high]:
		span(a+up*h,b+up*h,.064,.052,TOP if h==high else IRON)
	if not water:
		span(a+up*.53,b+up*.53,.038,.035,IRON)

func ring(at: Vector3) -> void:
	var float_ring := MeshInstance3D.new()
	float_ring.mesh = life_ring
	float_ring.position = at-Vector3.BACK*.041
	float_ring.rotation.x = PI*.5
	add_child(float_ring)
	for side: float in [-1.,1.]:
		for h: float in [.195,-.592]:
			piece(at+Vector3(side*.237,h,.079),Vector3(.057,.056,.107),IRON)
		piece(at+Vector3(side*.237,-.198,.048),Vector3(.038,.818,.046),IRON)
		piece(at+Vector3(side*.237,-.249,-.027),Vector3(.046,.032,.19),TOP)
		piece(at+Vector3(side*.237,-.211,-.116),Vector3(.046,.091,.025),TOP)
	# 흰 띠마다 고정된 둘레 밧줄 네 고리.
	for j in range(4):
		var last := Vector3.ZERO
		for k in range(13):
			var t := k/12.
			var angle := PI*.5*(j+t+.5)
			var axis := Vector3(cos(angle),sin(angle),0)
			var point := float_ring.position+axis*(.352+.082*sin(PI*t))
			if k:
				span(last,point,.016,.016,"d2c4a6")
			last = point

func lamp(at: Vector3) -> void:
	piece(at+Vector3.UP*.285,Vector3(.24,.59,.24),IRON)
	piece(at+Vector3.UP*2.22,Vector3(.102,4.44,.102),IRON)
	var top := at+Vector3.UP*4.31
	span(top,top+Vector3.BACK*.83,.071,.071,IRON)
	span(top-Vector3.UP*.46,top+Vector3.BACK*.47,.047,.047,IRON)
	top += Vector3.BACK*.797
	piece(top,Vector3(.49,.109,.49),IRON)
	piece(top-Vector3.UP*.15,Vector3(.29,.224,.29),"ffe8b9")
	piece(top-Vector3.UP*.278,Vector3(.332,.043,.332),IRON)

func panel(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: String) -> void:
	mesh.set_color(Color(color).srgb_to_linear())
	mesh.set_normal((b-a).cross(c-a).normalized())
	for pt: Vector3 in [a,c,b,a,d,c]:
		mesh.add_vertex(pt)

func skiff() -> void:
	# 배의 단면을 선미부터 뱃머리까지 이어 옆구리와 안쪽 턱을 함께 만든다.
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for section: Vector3 in [Vector3(-4,.91,.75),Vector3(-2.8,1.13,.71),Vector3(-1,1.21,.68),
			Vector3(1,1.18,.71),Vector3(2.4,.99,.804),Vector3(3.52,.62,.948),Vector3(4.47,.05,1.15)]:
		var x := section.x
		var w := section.y
		var h := section.z
		var row := PackedVector3Array()
		for s: float in [-1.,1.]:
			row.append_array([Vector3(x,-.36,s*w*.63),Vector3(x,.135,s*w*.83),Vector3(x,h-.077,s*w),
				Vector3(x,h,s*w),Vector3(x,h,s*w*.893),Vector3(x,.45,s*w*.814)])
		if last.size():
			for j in [0,6]:
				for i in range(5):
					var k: int = j+i
					panel(shell,last[k],row[k],row[k+1],last[k+1],[BLUE,WHITE,RUBBER,WHITE,"b5c1ae"][i])
			panel(shell,last[5],last[11],row[11],row[5],"758f8d")
		if x==-4. or x>4.:
			panel(shell,row[0],row[6],row[9],row[3],WHITE)
		last = row
	var body := MeshInstance3D.new()
	body.mesh = shell.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.material_override = mat
	boat.add_child(body)
	var cabin := preload("res://world/buildings/Structure.gd").new()
	boat.add_child(cabin)
	cabin.piece(Vector3(.43,.932,0),Vector3(2.12,.98,1.56),WHITE)
	cabin.piece(Vector3(.43,1.797,0),Vector3(1.88,.801,1.456),"29424a")
	for s: float in [-1,1]:
		for x: float in [-.5,.16,.771,1.362]:
			cabin.piece(Vector3(x,1.824,s*.729),Vector3(.064,.835,.058),WHITE)
		cabin.piece(Vector3(.42,1.38,s*.785),Vector3(2.235,.072,.104),BLUE)
		for x: float in [-3.62,3.68]:
			cabin.piece(Vector3(x,.607 if x<0 else .731,s*.48),Vector3(.16,.412 if x<0 else .59,.144),IRON)
	for i in range(4):
		var lid := Vector3(-3.26+.53*i,.62,.103)
		cabin.piece(lid,Vector3(.506,.345,1.36),BLUE)
		cabin.piece(lid+Vector3.UP*.184,Vector3(.524,.045,1.388),"407787")
		for s: float in [-1,1]:
			cabin.piece(lid+Vector3(0,.207,.446*s),Vector3(.163,.009,.047),IRON)
			cabin.piece(lid+Vector3(0,.212,.446*s),Vector3(.118,.012,.021),TOP)
		for j in range(5):
			cabin.piece(lid+Vector3(.086*(j-2),.207,0),Vector3(.018,.008,.699),BLUE)
	cabin.piece(Vector3(.31,2.22,0),Vector3(2.654,.133,1.86),WHITE)
	cabin.piece(Vector3(.32,2.311,0),Vector3(2.686,.059,1.88),BLUE)
	cabin.piece(Vector3(.45,3.44,0),Vector3(.064,2.315,.064),WHITE)
	cabin.piece(Vector3(.45,3.46,0),Vector3(.054,.052,1.24),IRON)
	cabin.piece(Vector3(.45,4.62,0),Vector3(.109,.11,.107),ORANGE)
	cabin.span(Vector3(-.66,2.34,0),Vector3(.44,4.36,0),.018,.018,RUBBER)
	cabin.span(Vector3(1.55,2.34,0),Vector3(.47,3.734,0),.018,.018,RUBBER)
	# 갑판 위 밧줄과 둥근 완충재도 배의 좌표를 따른다.
	equipment(cabin)
	deck(cabin)
	cabin.finish_parts()

func equipment(cabin: HareStructure) -> void:
	var rope_color := "bd9864"
	var last := Vector3.ZERO
	for j in range(161):
		var phase := TAU*j/24.
		var radius := .121+.00147*j
		var p := Vector3(2.31+cos(phase)*radius*1.27,.47,sin(phase)*radius)
		if j>0:
			cabin.span(last,p,.033,.036,rope_color)
		last = p
	cabin.span(last,Vector3(2.68,.469,-.49),.033,.036,rope_color)
	cabin.span(Vector3(2.68,.469,-.49),Vector3(3.32,.471,-.34),.033,.036,rope_color)
	cabin.piece(Vector3(4.265,.78,0),Vector3(.078,.698,.08),IRON)
	var bladder := CapsuleMesh.new()
	bladder.height = .679
	bladder.radius = .151
	bladder.radial_segments = 16
	bladder.rings = 5
	bladder.material = part_material("e39845")
	for anchor: Vector3 in [Vector3(-2.81,.71,-1.13),Vector3(-.9,.68,-1.21),Vector3(1.05,.715,-1.174),Vector3(2.45,.81,-.98)]:
		var ball := MeshInstance3D.new()
		ball.mesh = bladder
		ball.position = anchor+Vector3(0,-.465,-.134)
		ball.rotation.x = -.115
		ball.visibility_range_end = 58.
		boat.add_child(ball)
		fenders.append(ball)
		var stem := ball.position+ball.basis.y*.339
		cabin.piece(stem,Vector3(.069,.088,.074),BLUE,ball.basis)
		cabin.span(stem,anchor+Vector3.UP*.035,.023,.023,rope_color)
		cabin.piece(anchor,Vector3(.089,.089,.099),TOP)
	for s: float in [-1.,1.]:
		cabin.piece(Vector3(1.383,1.794,.357*s),Vector3(.044,.767,.052),WHITE)
		cabin.span(Vector3(1.396,1.463,.36*s),Vector3(1.401,1.914,.618*s),.023,.021,RUBBER)
	cabin.piece(Vector3(1.391,1.792,0),Vector3(.052,.77,.055),WHITE)

func deck(cabin: HareStructure) -> void:
	# 선실 위 손잡이와 환기구, 양옆 미닫이창.
	var alloy := "b3bcb1"
	for s: float in [-1,1]:
		for x: float in [-.832,.31,1.452]:
			cabin.piece(Vector3(x,2.431,.789*s),Vector3(.035,.201,.035),alloy)
		cabin.piece(Vector3(.31,2.531,.789*s),Vector3(2.317,.034,.035),alloy)
		cabin.piece(Vector3(.45,3.535,.525*s),Vector3(.13,.114,.133),WHITE)
		cabin.piece(Vector3(.45,3.632,.525*s),Vector3(.111,.091,.111),"d76441" if s<0 else "468783")
		cabin.piece(Vector3(.15,.928,.791*s),Vector3(1.386,.61,.037),BLUE)
		cabin.piece(Vector3(.15,.928,.815*s),Vector3(1.319,.548,.024),"b4c9bf")
		cabin.piece(Vector3(-.211,1.049,.845*s),Vector3(.176,.035,.037),IRON)
		for j in range(6):
			cabin.piece(Vector3(.492,.79+.054*j,.833*s),Vector3(.329,.023,.027),IRON)
		for x: float in [-.54,1.396]:
			cabin.piece(Vector3(x,1.449,.861*s),Vector3(.027,.853,.028),alloy)
			for y: float in [1.051,1.856]:
				cabin.piece(Vector3(x,y,.79*s),Vector3(.027,.031,.147),alloy)
		var last := Vector3.ZERO
		for foot: Vector3 in [Vector3(1.67,.765,.996),Vector3(2.42,.796,.953),Vector3(3.49,.945,.586),Vector3(4.285,1.112,0)]:
			foot.z *= s
			var high := foot+Vector3.UP*.551
			if foot.z!=0 or s>0:
				cabin.piece(foot+Vector3.UP*.27,Vector3(.031,.58,.031),alloy)
			if last!=Vector3.ZERO:
				cabin.span(last,high,.031,.031,alloy)
				cabin.span(last-Vector3.UP*.267,high-Vector3.UP*.267,.022,.022,alloy)
			last = high
	for j in range(2):
		var base := Vector3(-.279+j*1.31,2.376,.341)
		cabin.piece(base,Vector3(.493,.092,.406),IRON)
		cabin.piece(base+Vector3.UP*.057,Vector3(.539,.046,.437),WHITE)
		for k in range(6):
			cabin.piece(base+Vector3((k-2.5)*.069,.084,0),Vector3(.032,.018,.323),TOP)
	cabin.piece(Vector3(.45,2.427,0),Vector3(.207,.191,.221),IRON)
	cabin.piece(Vector3(-.615,2.437,-.445),Vector3(.109,.215,.117),WHITE)
	cabin.span(Vector3(-.615,2.51,-.445),Vector3(-.84,3.686,-.445),.019,.019,RUBBER)
	var fabric := QuadMesh.new()
	fabric.size = Vector2(1.04,.51)
	fabric.subdivide_width = 31
	fabric.subdivide_depth = 7
	var print_mat := ShaderMaterial.new()
	print_mat.shader = preload("res://shaders/Pennant.gdshader")
	fabric.material = print_mat
	var flag := MeshInstance3D.new()
	flag.name = "Pennant"
	flag.mesh = fabric
	flag.position = Vector3(.485+fabric.size.x*.5,4.219,0)
	flag.extra_cull_margin = .44
	boat.add_child(flag)
	for y: float in [3.974,4.464]:
		cabin.piece(Vector3(.457,y,0),Vector3(.117,.036,.091),IRON)

func _process(delta: float) -> void:
	elapsed += delta
	boat.position.y = berth.y+.047*sin(elapsed*1.48)+.019*sin(elapsed*2.3)
	boat.rotation = Vector3(.023*sin(elapsed*1.81),0,.009*sin(elapsed*1.04))
	for i in range(2):
		var last := anchors[i]
		for j in range(4):
			var t := (j+1)*.25
			var end := anchors[i].lerp(boat.transform*cleats[i],t)-Vector3.UP*.68*t*(1.-t)
			var axis := last.direction_to(end)
			var right := axis.cross(Vector3.UP).normalized()
			moorings[i*4+j].transform = Transform3D(Basis(right*.015,axis*last.distance_to(end)*.5,
				right.cross(axis)*.015),(last+end)*.5)
			last = end
