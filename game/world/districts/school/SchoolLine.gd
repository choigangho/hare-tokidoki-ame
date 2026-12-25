extends "res://world/buildings/Shop.gd"
## 학교 서쪽 비탈. 차도 안쪽의 기초와 골목 쪽 인입점은 각각 포장과 외벽에 맞춘다.
const POSTS := [
	Vector3(176.69,25.30,-155.80),Vector3(175.50,27.19,-173.55),
	Vector3(174.10,27.66,-186.10),Vector3(179.84,27.47,-204.15),
	Vector3(195.10,27.27,-219.45)]
const HOMES := [
	Vector3(175.01,30.15,-158.31),Vector3(173.85,31.31,-171.84),
	Vector3(173.56,33.43,-190.52),Vector3(178.31,33.78,-204.70),
	Vector3(192.82,32.52,-219.61)]
# 목욕탕에서 아랫마을로 내려가는 도로 남쪽. 삼거리 진입부는 비운다. 마지막 기둥은 N189 사진처럼 길 건너 돌담 밑이다.
const LOWER_POSTS := [
	Vector3(203.51,17.8,-120.67),Vector3(215.79,14.87,-128.27),
	Vector3(225.30,12.68,-128.58),Vector3(239.0,11.10,-128.75)]
const LOWER_HOMES := [
	Vector3(204.33,20.15,-119.36),Vector3(213.2,20.15,-124.94),
	Vector3(226.12,17.80,-125.12),Vector3(233.67,18.6,-124.9)]
# 항구 삼거리 바다 쪽 가장자리에서 집 세 채의 처마 밑으로 전선을 건넨다.
const PORT_POSTS := [Vector3(60.49,31.45,-81.54),Vector3(49.98,30.35,-93.43),
	Vector3(34.17,29.46,-95.52)]
const PORT_HOMES := [Vector3(62.68,36.17,-88.94),Vector3(49.06,36.38,-96.49),
	Vector3(35.47,35.76,-101.14)]
const STEEL := "586165"
const CORD := "333539"
const PALE := "c7c5b4"
const CONCRETE := "85837c"
const MARKED := LOWER_POSTS[2]
# 큰 계단 발치의 가는 강관 전봇대. 기둥은 StepsProps.gd가 세우고 여기서는 전선만 잇는다.
const STEEL_POST := LOWER_POSTS[3]
const STEEL_PINS := [Vector3(.55,9.08,.157),Vector3(-.20,9.08,.157),Vector3(-.55,9.08,.157)]
var concrete: Texture2D
var rings: Dictionary = {}
var strands := SurfaceTool.new()
var strand_count := 0
var shadows: HareStructure
# 새가 앉을 수 있는 긴 전선: 시작, 끝, 처짐, 굵기
var runs: Array[Array] = []

func part_material(tint: String) -> Material:
	if concrete and tint==CONCRETE:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://shaders/Pole.gdshader")
		surface.set_shader_parameter("grain",concrete)
		return surface
	var mat := super.part_material(tint) as StandardMaterial3D
	if concrete and tint=="85847e":
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.27,1.27,1.27)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*1.45
	return mat



func round_part(at: Vector3,radius: float,length: float,tint: String) -> void:
	if not rings.has(tint):
		rings[tint] = []
	rings[tint].append(Transform3D(Basis.from_scale(Vector3(radius,length,radius)),at))

func finish_rounds() -> void:
	for tint: String in rings:
		var pipe := CylinderMesh.new()
		pipe.radial_segments = 14
		pipe.rings = 1
		pipe.height = 1.
		pipe.top_radius = .61 if tint==CONCRETE else 1.
		pipe.bottom_radius = 1.
		pipe.material = part_material(tint)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = pipe
		batch.instance_count = rings[tint].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i,rings[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	rings.clear()

# 통신선의 접속함과 여유선은 실제로 그린 첫 토막의 기울기를 따른다.
func splice(a: Vector3,b: Vector3,coil: bool) -> void:
	var axis := Basis.looking_at(b-a)
	var center := a.lerp(b,.55)
	var housing := center-axis.y*.106
	piece(housing,Vector3(.144,.159,.56),CORD,axis)
	for side: float in [-1.,1.]:
		var end := housing+axis.z*side*.263
		piece(end,Vector3(.16,.175,.037),STEEL,axis)
		piece(end+axis.z*side*.049,Vector3(.095,.105,.083),CORD,axis)
		piece(end+axis.y*.084,Vector3(.057,.105,.042),STEEL,axis)
		cable(end+axis.z*side*.086,center+axis.z*side*.49,.028,.027)
	if not coil:
		return
	# 위쪽은 함 뒤에 묶고, 아래쪽으로 두 바퀴 늘어뜨린다.
	for j in 2:
		var c := housing+axis.x*(.028*j-.014)-axis.y*.203
		var last := c+axis.y*.19
		for k in range(1,21):
			var t := TAU*k/20.
			var at := c+axis.y*(.19*cos(t))+axis.z*(.307*sin(t))
			span(last,at,.021,.021,CORD)
			last = at
	for side: float in [-1.,1.]:
		piece(housing+axis.z*side*.304-axis.y*.203,Vector3(.092,.033,.039),STEEL,axis)

func cable(a: Vector3,b: Vector3,slack: float,width: float,fitting:=0) -> void:
	if a.distance_to(b)>9.:
		runs.append([a,b,slack,width])
	var last := a
	var steps := maxi(5,ceili(a.distance_to(b)/1.45))
	var start := strand_count
	var first := a
	for i in range(steps+1):
		var t := float(i)/steps
		var next := a.lerp(b,t)-Vector3.UP*(4.*slack*t*(1.-t))
		var along := (b-a-Vector3.UP*(4.*slack*(1.-2.*t))).normalized()
		for side: float in [-1.,1.]:
			strands.set_normal(along)
			strands.set_uv(Vector2(side,width))
			strands.set_uv2(Vector2(4.*slack*t*(1.-t),0.))
			strands.add_vertex(next)
		strand_count += 2
		if i==0:
			continue
		var j := start+2*(i-1)
		for index: int in [j,j+1,j+2,j+2,j+1,j+3]:
			strands.add_index(index)
		shadows.span(last,next,width,width,CORD)
		if i==1:
			first = next
		last = next
	if fitting>0:
		splice(a,first,fitting==2)

# 차도 쪽 45 cm 폭의 곡면 표지판. 반사재 네 줄은 판 안에서만 보인다.
func marker(foot: Vector3,frame: Basis) -> void:
	var center := foot+Vector3.UP*.88
	for j in range(16):
		var turn := frame.rotated(Vector3.UP,(j-7.5)*.17)
		piece(center+turn.x*.165,Vector3(.008,.35,.029),CORD,turn)
		if j%4 in [1,2]:
			piece(center+turn.x*.171,Vector3(.005,.306,.0295),"d8ab45",turn)
	for y: float in [.734,1.025]:
		round_part(foot+Vector3.UP*y,.163,.014,STEEL)

func plaque(foot: Vector3,frame: Basis,bend: bool,number: int) -> void:
	var plate := foot+frame.x*(.14 if bend else .157)+Vector3.UP*1.83
	for y: float in [1.75,1.91]:
		round_part(foot+Vector3.UP*y,.141 if bend else .159,.016,STEEL)
	piece(plate,Vector3(.016,.215,.135),"d9d6c9",frame)
	var ink := "34516a" if foot in POSTS else "455b50"
	piece(plate+frame.x*.009+Vector3.UP*.073,Vector3(.005,.051,.132),ink,frame)
	var turn := atan2(frame.x.x,frame.x.z)
	letter("西坂" if foot in POSTS else ("湯町" if foot in LOWER_POSTS else "海岸"),plate+frame.x*.014+Vector3.UP*.073,.033,"eee9da",turn,9.)
	letter("%02d"%number,plate+frame.x*.012-Vector3.UP*.024,.081,"333738",turn,9.)

# 세 갈림길만 보행자 쪽으로 동네와 구획을 표시한다. 지명과 번호는 작품 안에서 정했다.
func address(foot: Vector3,face: Vector3,district: String,block_no: int,rail: bool) -> void:
	var angle := atan2(face.x,face.z)
	var frame := Basis(Vector3.UP,angle)
	var center := foot+face*(.187 if rail else .163)+Vector3.UP*1.29
	for h: float in [1.052,1.528]:
		var radius := (.194-.0071*(h+.6)) if rail else (.166-.0069*(h+.39))
		round_part(foot+Vector3.UP*h,radius+.004,.017,STEEL)
	piece(center,Vector3(.158,.594,.016),STEEL,frame)
	piece(center+face*.009,Vector3(.151,.587,.005),"983c32",frame)
	var front := center+face*.014
	for h: float in [.178,-.146]:
		piece(front+Vector3.UP*h,Vector3(.124,.004,.002),PAPER,frame)
	for h: float in [.273,-.271]:
		piece(front+Vector3.UP*h,Vector3(.009,.009,.005),STEEL,frame)
	letter("朝霧町",front+Vector3.UP*.222,.038,PAPER,angle,13.)
	for i in range(district.length()):
		letter(district[i],front+Vector3.UP*(.016+.097*((district.length()-1)*.5-i)),.084,PAPER,angle,13.)
	letter(str(block_no),front-Vector3.UP*.205,.088,PAPER,angle,13.)

# 처마 옆 강관주. 이음매가 없는 한 몸통을 만들고 발판도 같은 축을 따른다.
const BEND_START := 2.28
const BEND_END := 4.49

static func mast_axis(y: float) -> Vector3:
	return Vector3(.62*smoothstep(BEND_START,BEND_END,y),y,0)

func bent_post(foot: Vector3,frame: Basis) -> Vector3:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var levels := PackedFloat32Array([-.32])
	for i in range(19):
		levels.append(lerpf(BEND_START,BEND_END,i/18.))
	levels.append(8.97)
	const SIDES := 18
	for i in range(levels.size()):
		var h := levels[i]
		var axis := (mast_axis(h+.001)-mast_axis(h-.001)).normalized()
		var across := axis.cross(Vector3.BACK)
		var radius := lerpf(.137,.115,smoothstep(BEND_START,BEND_END,h))
		for j in range(SIDES):
			var angle := TAU*j/SIDES
			var radial := across*cos(angle)+Vector3.BACK*sin(angle)
			mesh.set_normal(radial)
			mesh.add_vertex(mast_axis(h)+radius*radial)
			if i==0:
				continue
			var a := (i-1)*SIDES+j
			var b := (i-1)*SIDES+(j+1)%SIDES
			for index: int in [a,b,b+SIDES,a,b+SIDES,a+SIDES]:
				mesh.add_index(index)
	var pole := MeshInstance3D.new()
	pole.mesh = mesh.commit()
	pole.material_override = part_material("858c8b")
	pole.transform = Transform3D(frame,foot)
	add_child(pole)
	var top := frame*mast_axis(8.97)
	round_part(foot+top,.117,.038,STEEL)
	for h: float in [2.22,4.52,6.94]:
		round_part(foot+frame*mast_axis(h),.144 if h<3. else .124,.046,STEEL)
	footrests(foot,frame,true)
	return top-Vector3.UP*8.97

func footrests(foot: Vector3,frame: Basis,bend: bool) -> void:
	for i in range(14):
		var h := 2.35+.395*i
		var peg := foot+(frame*mast_axis(h) if bend else Vector3.UP*h)
		var side := frame.z*(1. if i%2 else -1.)
		span(peg+side*.097,peg+side*.314,.019,.019,STEEL)
		piece(peg+side*.314,Vector3(.033,.033,.014),STEEL,frame)

# 발밑은 원래 충돌 좌표를 지킨다. 휜 기둥도 등과 전선을 모두 같은 중심에 잇는다.
func mast(foot: Vector3,frame: Basis,number: int) -> Vector3:
	var offset := Vector3.ZERO
	var bend: bool = foot==POSTS[1]
	if bend:
		offset = bent_post(foot,frame)
	else:
		round_part(foot+Vector3.UP*4.29,.166,9.36,CONCRETE)
		footrests(foot,frame,false)
	round_part(foot+Vector3.UP*.005,.19,.128,"85847e")
	if foot==MARKED:
		marker(foot,frame)
	# 일부 기둥 뒷면에만 인입관과 고정쇠를 붙인다.
	if foot in [POSTS[0],POSTS[3],LOWER_POSTS[1]]:
		var base := foot-frame.x*.142+frame.z*.109
		round_part(base+Vector3.UP*2.56,.027,5.32,CORD)
		for y: float in [.39,1.43,2.72,4.19,5.12]:
			round_part(base+Vector3.UP*y,.033,.053,STEEL)
			span(base+Vector3.UP*y,foot+Vector3.UP*y,.018,.036,STEEL)
		cable(base+Vector3.UP*5.22,foot+Vector3.UP*5.49-frame.x*.11,.025,.022)
	var top := foot+offset
	for y: float in [5.49,6.11,7.24,8.31]:
		round_part(top+Vector3.UP*y,.121 if bend else .173-.006*y,.047,STEEL)
	plaque(foot,frame,bend,number)
	if foot==POSTS[2]:
		address(foot,frame.x,"西坂",12,false)
		# 갈림의 흰 안내판은 아래에서 올라올 때 정면으로 읽힌다.
		var board := Basis(Vector3.UP,.31)
		var base := foot+board.z*.19
		round_part(base+Vector3.UP*1.19,.031,2.42,"673e32")
		for h: float in [.47,1.52]:
			round_part(base+Vector3.UP*h,.039,.046,STEEL)
		piece(base+Vector3.UP*.88,Vector3(.121,.286,.058),"372e27",board)
		for side: float in [-1.,1.]:
			piece(base+board.x*.044*side+board.z*.031+Vector3.UP*.88,Vector3(.023,.256,.007),"edb94b",board)
		var center := foot+board.z*.265+Vector3.UP*2.29
		piece(center,Vector3(.367,.666,.084),"c8cecb",board)
		for i in 3:
			letter("坂の上"[i],center+board.z*.048+Vector3.UP*(.146-i*.146),.127,"182327",.31,10.)
			var glyph := get_child(-1) as Label3D
			glyph.outline_modulate = glyph.modulate
			glyph.outline_size = 3
		span(foot+Vector3.UP*3.75,foot+Vector3(-.59,3.97,.1),.043,.043,STEEL)
		var lamp := Basis(Vector3.FORWARD,.48)
		piece(foot+Vector3(-.69,4.02,.1),Vector3(.63,.112,.17),STEEL,lamp)
		piece(foot+Vector3(-.72,3.96,.1),Vector3(.56,.027,.136),"d3d2bd",lamp)
	elif foot==LOWER_POSTS[0]:
		address(foot,frame.x,"湯町",6,false)
	return offset

static func steel_post() -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-PI*.25),STEEL_POST)

func begin_line() -> void:
	shadows = HareStructure.new()
	add_child(shadows)
	strands.begin(Mesh.PRIMITIVE_TRIANGLES)
	load_type()

func build(posts: Array = POSTS,homes: Array = HOMES) -> void:
	begin_line()
	var previous := PackedVector3Array()
	for i in range(posts.size()):
		var foot: Vector3 = posts[i]
		var ahead: Vector3 = posts[mini(i+1,posts.size()-1)]-posts[maxi(0,i-1)]
		ahead.y = 0
		var frame := Basis.looking_at(ahead)
		if foot in LOWER_POSTS:
			frame = frame.rotated(Vector3.UP,PI)
		var across := frame.x
		# 서쪽 처마 옆 한 곳만 윗부분을 도로 쪽으로 비켜 올린다.
		var port := foot in PORT_POSTS
		if foot==STEEL_POST:
			var steel := steel_post()
			for j in range(5):
				var end: Vector3 = steel*(STEEL_PINS[j] if j<3 else Vector3(-.13,[6.60,6.10][j-3],0))
				cable(previous[j],end,.36+.045*j if j<3 else .55+.16*(j-3),.021 if j<3 else .037,1 if j==4 else 0)
			var eave: Vector3 = homes[i]
			piece(eave,Vector3(.14,.22,.15),STEEL)
			cable(steel*Vector3(-.13,5.42,0),eave,.19,.022)
			continue
		var offset := mast(foot,frame,(53 if port else (17 if foot in POSTS else 32))+i)
		if foot==PORT_POSTS[1]:
			address(foot,frame.x,"海岸",7,false)
		var top := foot+offset
		var arm := top+Vector3.UP*8.35
		piece(arm,Vector3(1.94,.09,.115),STEEL,frame)
		for sign_x: float in [-1,1]:
			span(arm-Vector3.UP*.64,arm+across*.70*sign_x,.045,.045,STEEL)
		var points := PackedVector3Array()
		for x: float in [-.82,.24,.82]:
			var pin := arm+across*x
			round_part(pin+Vector3.UP*.144,.045,.23,STEEL)
			for y: float in [.11,.164,.218]:
				round_part(pin+Vector3.UP*y,.077,.031,PALE)
			points.append(pin+Vector3.UP*.257)
		for y: float in [6.11,5.49]:
			piece(top+Vector3.UP*y+across*.18,Vector3(.41,.073,.082),STEEL,frame)
			points.append(top+Vector3.UP*y+across*.354)
		if not previous.is_empty():
			for j in range(points.size()):
				var sag := (.36+.045*j if j<3 else .55+.16*(j-3))
				var fitting := 0
				if j==4:
					if foot==POSTS[2] or foot==LOWER_POSTS[1]:
						fitting = 2
					elif foot==POSTS[4]:
						fitting = 1
				cable(previous[j],points[j],sag,.021 if j<3 else .037,fitting)
		previous = points
		if (i==1 if port else i%2==0):
			var tank := top+across*.48+Vector3.UP*7.04
			piece(tank-across*.22-Vector3.UP*.43,Vector3(.89,.08,.41),STEEL,frame)
			round_part(tank,.239,.816,"838b87")
			for y: float in [-.37,.31,.41]:
				round_part(tank+Vector3.UP*y,.26,.047,STEEL)
			cable(tank+Vector3.UP*.42,points[2],.28,.029)
			cable(tank-Vector3.UP*.4,points[3],.24,.031)
		else:
			var lamp := top+Vector3.UP*4.6
			span(lamp,lamp+across*.81+Vector3.UP*.21,.054,.054,STEEL)
			piece(lamp+across*.87+Vector3.UP*.205,Vector3(.52,.097,.185),STEEL,frame)
			piece(lamp+across*.87+Vector3.UP*.143,Vector3(.44,.053,.147),PALE,frame)
		if i>=homes.size():
			continue
		var hook: Vector3 = homes[i]
		piece(hook,Vector3(.14,.22,.15),STEEL)
		cable(top+Vector3.UP*5.49-across*.11,hook,.19,.022)
	finish_line()

func finish_line() -> void:
	if strand_count>0:
		var wires := MeshInstance3D.new()
		wires.mesh = strands.commit()
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/Cable.gdshader")
		wires.material_override = paint
		wires.extra_cull_margin = .5
		wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wires)
		# 그림자는 화면에서 늘린 폭과 관계없이 원래 굵기로 남긴다.
		shadows.finish_parts()
		for node: MultiMeshInstance3D in shadows.get_children():
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	finish_rounds()
	finish_parts()

# 선로 옆 구형 자료의 전봇대 밑동과 기존 번호판이 향하는 방향.
const WireSpan := preload("res://world/roads/WireSpan.gd")
const TRACK_POSTS := [Vector3(161.2636,3.706584,-48.343306),
	Vector3(181.05374,3.711917,-60.645735),Vector3(194.51634,4.152577,-71.63739)]
const TRACK_FACES := [Vector3(.1607,0,-.08571),Vector3(.15442,0,-.09681),Vector3(.14835,0,-.10559)]

# 도색과 콘크리트 재질은 차단기·연석과 공유한다. 세 기둥 반경 안의 해당 면만 바꾼다.
static func post_face(a: Vector3,b: Vector3,c: Vector3,paint: bool) -> bool:
	if paint and absf(maxf(a.y,maxf(b.y,c.y))-minf(a.y,minf(b.y,c.y))-.15)>.0001:
		return false
	for foot: Vector3 in TRACK_POSTS:
		if absf(a.x-foot.x)>.2 or absf(a.z-foot.z)>.2:
			continue
		for v: Vector3 in [a,b,c]:
			var p := v-foot
			var radius := Vector2(p.x,p.z).length()
			if paint:
				if radius<.185 or radius>.198 or p.y<.149 or p.y>1.801:
					return false
			elif radius>.189 or p.y< -.601 or p.y>10.041:
				return false
		return true
	return false

# 역 앞 점포 사이의 골목과 겹친 옛 화단과 뒷담만 걷어낸다.
static func old_border(key: String,p: Vector3) -> bool:
	# N326~N311 선로 쪽의 옛 흰 선, 경계석, 갈색 울타리. 사진에는 아스팔트와 풀, 철망뿐이다.
	if p.x>150. and p.x<181. and p.y<4.95 and key in ["F_line_white~v","W_kiso~v","F_hole~v","X_steel~v"]:
		var d := p.z+(51.51+.616*(p.x-166.) if p.x>166. else 43.05+.533*(p.x-150.4))
		if d> -1.05 and d<2.45:
			return true
	if key in ["X_paint~v","F_joint~v","F_hole~v","X_steel~v","W_kiso~v"]:
		if p.x>151. and p.x<152. and p.z< -52.3 and p.z> -53.3:
			return true
	if key=="W_kiso~v":
		return p.x>150.4 and p.x<151.09 and p.z< -61. and p.z> -63.7
	if key=="F_granite~v":
		return p.x>147.7 and p.x<149.3 and p.z< -70.9 and p.z> -72.3
	return key=="F_kerb~v" and p.x>147.5 and p.x<150.85 and p.z< -61.5 and p.z> -69.4

static func track_mesh(src: ArrayMesh,wires: WireSpan) -> ArrayMesh:
	var changed := {}
	for j in range(src.get_surface_count()):
		var key := src.surface_get_material(j).resource_name
		if key in ["X_wire~v","X_cable~v"]:
			wires.collect(src.surface_get_arrays(j))
			changed[j] = []
			continue
		if key not in ["F_line_white~v","X_paint~v","X_conc_pole~v","F_joint~v","F_hole~v","X_steel~v","F_kerb~v","F_granite~v","W_kiso~v"]:
			continue
		var data := src.surface_get_arrays(j)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0,indices.size(),3):
			# N312. 차단기 남쪽 길을 가로지르는 옛 도색 두 면만 제외한다.
			if key=="F_line_white~v":
				var a := vertices[indices[i]]
				var b := vertices[indices[i+1]]
				var c := vertices[indices[i+2]]
				var center := (a+b+c)/3.
				if center.x>193. and center.x<197. and center.z> -55. and center.z< -52. and maxf(a.distance_to(b),b.distance_to(c))>9.:
					continue
			if vertices[indices[i]].x<183. and old_border(key,(vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3.):
				continue
			if key in ["X_paint~v","X_conc_pole~v"] and post_face(vertices[indices[i]],vertices[indices[i+1]],vertices[indices[i+2]],key=="X_paint~v"):
				continue
			keep.append(indices[i])
			keep.append(indices[i+1])
			keep.append(indices[i+2])
		if keep.size()!=indices.size():
			data[Mesh.ARRAY_INDEX] = keep
			changed[j] = data
	if changed.is_empty():
		return src
	var clean := ArrayMesh.new()
	for k in range(src.get_surface_count()):
		if changed.has(k) and (changed[k].is_empty() or changed[k][Mesh.ARRAY_INDEX].is_empty()):
			continue
		clean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,changed[k] if changed.has(k) else src.surface_get_arrays(k))
		clean.surface_set_material(clean.get_surface_count()-1,src.surface_get_material(k))
	return clean

func build_track_posts() -> void:
	load_type()
	# 옛 인입선 끝과 새 점포 외벽 사이에 인입관과 고정쇠를 잇는다.
	var tip := Vector3(156.65,12.10,-55.88)
	var inward := Vector3(-.522,0,-.853)
	round_part(tip+Vector3.DOWN*1.24,.032,2.72,STEEL)
	round_part(tip+Vector3.UP*.12,.046,.05,CORD)
	round_part(tip,.058,.058,PALE)
	for drop: float in [.69,1.91,2.48]:
		var joint := tip+Vector3.DOWN*drop
		round_part(joint,.043,.046,CORD)
		span(joint,joint+inward*.55,.038,.046,STEEL)
	for i in range(TRACK_POSTS.size()):
		var foot: Vector3 = TRACK_POSTS[i]
		var face: Vector3 = TRACK_FACES[i].normalized()
		var angle := atan2(face.x,face.z)
		# 예전 원통 여덟 토막의 틈을 없앤다. 케이블과 발판 위치는 그대로 유지한다.
		round_part(foot+Vector3.UP*4.7,.194,10.6,CONCRETE)
		round_part(foot+Vector3.UP*10.018,.104,.04,"85847e")
		for h: float in [1.99,2.21,2.42]:
			round_part(foot+Vector3.UP*h,.194-.007*h,.017,STEEL)
		if i==1:
			address(foot,Vector3(face.z,0,-face.x),"浜町",3,true)
		var center := foot+face*.191
		letter("浜町",center+Vector3.UP*2.16,.045,"34516a",angle,10.)
		letter("%02d"%(8+i),center+Vector3.UP*2.05,.084,"333738",angle,10.)
		letter("通信",center+Vector3.UP*2.42,.048,"455b50",angle,9.)
	finish_rounds()
	finish_parts()
