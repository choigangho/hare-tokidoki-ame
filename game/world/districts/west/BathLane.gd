extends "res://world/buildings/Structure.gd"
## 목욕탕 뒤 비탈길. 굴뚝 옆길은 N216, 앞 굽이에 닿는 길 끝은 추정이다.
const Rear := preload("res://world/districts/west/BathSteps.gd")
const PATH := [
	Vector3(171.30,20.78,-112.6),Vector3(171.49,20.75,-111.5),
	Vector3(173.82,20.04,-106.21),Vector3(175.43,19.61,-100.06),
	Vector3(176.04,19.52,-99.62),Vector3(179.84,19.04,-99.98),
	Vector3(180.6321,18.94,-100.4379),Vector3(179.3861,18.76,-104.26),
	Vector3(181.06,18.63,-105.39),Vector3(184.,18.30,-106.34),
	Vector3(190.96,17.48,-108.59),Vector3(192.04,17.31,-108.94),
	Vector3(193.79,17.04,-109.505),Vector3(195.36,16.79,-110.01),
	Vector3(197.26,16.56,-110.62),Vector3(199.253,16.49,-111.271)]
const TURN := 16.03
const JOIN := 19.29

const AXIS := Vector3(.95152,0,-.30759)
const OUT := Vector3(.30759,0,.95152)

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["6c675f","43433d"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

# N202의 아래 참과 도로의 횡경사를 같은 단면으로 잇는다.
static func exit_height(u: float,v: float) -> float:
	var t := clampf((u-TURN)/(JOIN-TURN),0.,1.)
	return lerpf(16.49,14.842-.359*v,t)

static func centerline() -> PackedVector3Array:
	var line := PackedVector3Array(PATH)
	line.insert(0,Vector3(171.3,20.74,-113.06))
	line.append(PATH[9]+AXIS*JOIN)
	line.append(PATH[9]+AXIS*20.14)
	return line

static func lower_blocked(p: Vector2) -> bool:
	var delta := Vector3(p.x,0.,p.y)-PATH[9]
	var u := delta.dot(AXIS)
	var v := delta.dot(OUT)
	if u>=18.75 and u<19.57 and v>.474 and v<5.127:
		return true
	if u>20.619 and u<22.28 and v>-.789 and v<4.05:
		return true
	if u>=18.69 and u<19.414 and v<-.471 and v> -1.528:
		return true
	return Vector2(u-20.556,v+.29).length_squared()<.308*.308

static func lower_route() -> PackedVector3Array:
	var line := PackedVector3Array()
	for v: float in [-1.91,-.8,0.,.58,1.3,2.6,4.,5.31]:
		line.append(PATH[9]+AXIS*20.032+OUT*v)
	return line

static func rear_route() -> PackedVector3Array:
	var line := PackedVector3Array()
	for p: Vector2 in [Vector2(-3.25,0.),Vector2(-3.51,-.72),Vector2(-7.12,-.72)]:
		line.append(PATH[9]+AXIS*p.x+OUT*p.y+Vector3.UP*Rear.level(p.x))
	return line

static func chimney_route() -> PackedVector3Array:
	var line := PackedVector3Array([PATH[8],PATH[7]])
	for u: float in [-5.9,-7.19,-9.1,Rear.WEST]:
		line.append(PATH[9]+AXIS*u+OUT*Rear.DEPTH+Vector3.UP*Rear.lane_height(u))
	line.append(PATH[2])
	return line

static func edges_hold(walker: HareWalk) -> bool:
	for u: float in [-6.12,-7.19,-8.84]:
		for v: float in [.01,Rear.DEPTH,1.19]:
			var foot: Vector3 = PATH[9]+AXIS*u+OUT*v
			var y := walker.height_at(Vector2(foot.x,foot.z))
			if (v==Rear.DEPTH and not is_equal_approx(y,PATH[9].y+Rear.lane_height(u))) or (v!=Rear.DEPTH and is_finite(y)):
				push_error("[town] N216 굴뚝 옆 발 높이·담 경계 "+str(foot))
				return false
	for i in Rear.COUNT:
		var u := Rear.FOOT-(i+.5)*Rear.RUN
		var foot: Vector3 = PATH[9]+AXIS*u-OUT*.72
		var expected: float = PATH[9].y+Rear.START+Rear.RISE*(i+1)
		if not is_equal_approx(walker.height_at(Vector2(foot.x,foot.z)),expected):
			push_error("[town] N216 돌계단 발 높이 "+str(i+1))
			return false
	for corner: Vector2 in [Vector2(19.24,-1.),Vector2(19.34,1.2),Vector2(20.556,-.29),Vector2(20.94,2.7)]:
		var point: Vector3 = PATH[9]+AXIS*corner.x+OUT*corner.y
		if is_finite(walker.height_at(Vector2(point.x,point.z))):
			push_error("[town] N204 측벽·전봇대 경계 누락 "+str(point))
			return false
	for edge: Vector2 in [Vector2(-2.523,-1.12),Vector2(-5.1,-1.36),Vector2(-5.1,-.05),Vector2(.1,-.67),Vector2(3.72,-.47),Vector2(2.65,.5)]:
		var p: Vector3 = PATH[9]+AXIS*edge.x+OUT*edge.y
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] N214 담·전봇대·수레·난간 경계 확인 "+str(p))
			return false
	# 새로 편 내리막 양쪽에서 석축과 난간을 통과할 수 없어야 한다.
	for i in range(11,15):
		for side: float in [-.68,.69]:
			var at: Vector3 = PATH[i]+OUT*side
			if is_finite(walker.height_at(Vector2(at.x,at.z))):
				push_error("[town] N210 석축·난간 확인 "+str(at))
				return false
	for edge: Vector2 in [Vector2(13.,-.6),Vector2(13.,-1.46),Vector2(11.18,-1.),Vector2(16.23,-.81)]:
		var p: Vector3 = PATH[9]+AXIS*edge.x+OUT*edge.y
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] N208 계단 경계 "+str(p))
			return false
	for j in COUNT:
		var p: Vector3 = PATH[9]+AXIS*(STAIR_FOOT-(j+.5)*RUN)-OUT*.968
		if not is_equal_approx(walker.height_at(Vector2(p.x,p.z)),BASE+(j+1)*RISE):
			push_error("[town] N208 발 높이 "+str(j))
			return false
	for i in 17:
		var u := lerpf(TURN,JOIN,i/16.)
		for v: float in [-.28,0.,.28]:
			var at: Vector3 = PATH[9]+AXIS*u+OUT*v
			var y := walker.height_at(Vector2(at.x,at.z))
			if not is_finite(y) or absf(y-exit_height(u,v))>.07:
				push_error("[town] N200 내리막 접점 "+str(at)+" 발 높이 "+str(y))
				return false
		if u>16.36 and u<18.42:
			for side: float in [-.56,.56]:
				var edge: Vector3 = PATH[9]+AXIS*u+OUT*side
				if is_finite(walker.height_at(Vector2(edge.x,edge.z))):
					push_error("[town] N201 석축·함석집 경계 "+str(edge))
					return false
	return true

static func floor_at(p: Vector2) -> float:
	# 전봇대와 손수레가 양쪽에서 좁히는 부분.
	var delta3 := Vector3(p.x,0.,p.y)-PATH[9]
	var u := delta3.dot(AXIS)
	var v := delta3.dot(OUT)
	if u>=Rear.WEST and u<=Rear.EAST and absf(v-Rear.DEPTH)<=Rear.HALF:
		return PATH[9].y+Rear.lane_height(u)
	if u>=-7.19 and u<=-3.29 and v>=-1.10 and v<=-.355:
		return PATH[9].y+Rear.level(u)
	if u>=11.352 and u<=16.04:
		if u>=15.575 and v>=-.981 and v<=.0:
			return BASE
		if v<=-.795 and v>=-1.207+maxf(0.,u-14.61)*.222:
			return stair_level(u)
	if u>=TURN:
		if u<=JOIN and absf(v)<=.407:
			return exit_height(u,v)
		return -INF
	if Vector2(u-3.72,v+.47).length()<.31 or (u>1.62 and u<3.63 and v>.36):
		return -INF
	var nearest := .44*.44
	var y := -INF
	for i in range(1,PATH.size()):
		var a: Vector3 = PATH[i-1]
		var b: Vector3 = PATH[i]
		var line := Vector2(b.x-a.x,b.z-a.z)
		var delta := p-Vector2(a.x,a.z)
		var t := clampf(delta.dot(line)/line.length_squared(),0.,1.)
		var d := delta.distance_squared_to(t*line)
		if d<nearest:
			nearest = d
			y = lerpf(a.y,b.y,t)
	return y

func build(grain: Texture2D) -> void:
	# 모서리에서 안팎 폭이 다른 포장은 각 꺾임의 공통 단면을 잇는다.
	var stone := preload("res://world/districts/west/LookoutBank.gd").stair_grain(grain)
	var descent := SurfaceTool.new()
	descent.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	var before := Vector3.ZERO
	for i in PATH.size():
		var a: Vector3 = PATH[i]
		var after := before
		if i+1<PATH.size():
			after = (PATH[i+1]-a).cross(Vector3.UP).normalized()
		if i==0:
			before = after
		var miter := (before+after)/(1.+before.dot(after))
		var row: Array[Vector3] = []
		for offset: float in [-.79,-.24,.18,.64,.81]:
			row.append(a+miter*offset)
		if i>0:
			var paving := descent if i>=10 else deck
			for k in 4:
				paving.set_color(Color(["444852","a0a0ad","484956","393b43"][k] if i>=10 else ["49484a","817e79","504e4c","736f67"][k]))
				for pt: Vector3 in [last[k],row[k],last[k+1],row[k],row[k+1],last[k+1]]:
					paving.set_uv(Vector2(pt.x,pt.z)*.62)
					paving.add_vertex(pt)
			for k: int in [0,4]:
				span(last[k]-Vector3.UP*1.72,row[k]-Vector3.UP*1.72,.11,3.46,"6c675f")
			if i==10:
				for level: float in [.31,.63,.95]:
					span(PATH[9]+AXIS*7.23+OUT*.69+Vector3.UP*(level-.81),row[4]+Vector3.UP*level,.046,.046,"c9c6bf")
			if i>10:
				east_segment(last,row,i)
			if i>=3 and i<=6:
				for j in ceili(a.distance_to(PATH[i-1])/1.35):
					var foot := row[4].lerp(last[4],float(j)/ceili(a.distance_to(PATH[i-1])/1.35))
					piece(foot+Vector3.UP*.43,Vector3(.052,.91,.052),"69726e")
				for h: float in [.39,.88]:
					span(last[4]+Vector3.UP*h,row[4]+Vector3.UP*h,.05,.044,"808882")
		last = row
		before = after
	deck.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = deck.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = grain
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.material_override = mat
	add_child(surface)
	descent.generate_normals()
	var pavement := MeshInstance3D.new()
	pavement.mesh = descent.commit()
	var asphalt := StandardMaterial3D.new()
	asphalt.vertex_color_use_as_albedo = true
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	asphalt.roughness = .95
	asphalt.albedo_texture = grain
	for file: String in ["res://assets/fab/DriedAsphalt/T_tkdhffqaw_1K_B.jpg","res://assets/textures/cc0/Asphalt031/Asphalt031_1K-JPG_Color.jpg"]:
		if FileAccess.file_exists(file):
			var picture := HarePictures.file(ProjectSettings.globalize_path(file))
			if picture:
				asphalt.albedo_texture = picture
				break
	pavement.material_override = asphalt
	add_child(pavement)
	finish_parts()
	var front := preload("res://world/buildings/Structure.gd").new()
	add_child(front)
	front.transform = Transform3D(Basis(AXIS,Vector3.UP,OUT),PATH[9])
	Rear.build(front,stone)
	Rear.lane(front,asphalt,stone)
	# 뒤채 동쪽 박공의 보일러실 문
	preload("res://world/rooms/BoilerDoor.gd").fit(front)
	rock_wall(front,stone)
	yard_face(front,stone)
	long_bank(front,stone)
	downhill_roofs(front)
	east_gable(front)
	east_exit(front,stone,asphalt)
	bank_edge(front)
	ring_bank(front,stone)
	garden_steps(front,stone)
	shed(front)
	works(front)
	yard_greens(front)
	front.finish_parts()

# 담과 난간을 같은 포장 단면에 붙여 굽이에서도 서로 벌어지지 않게 한다.
func east_segment(last: Array[Vector3],row: Array[Vector3],segment: int) -> void:
	var a := last[4]
	var b := row[4]
	if segment<=12:
		piece(a+Vector3.UP*.442,Vector3(.048,.947,.048),"c5c5bf")
		for level: float in [.31,.62,.93]:
			span(a+Vector3.UP*level,b+Vector3.UP*level,.043,.043,"c9c6bf")
		if segment==12:
			piece(b+Vector3.UP*.455,Vector3(.058,.972,.058),"d0cfc9")
	else:
		span(a-Vector3.UP*.36,b-Vector3.UP*.36,.17,2.49,"43433d")
		span(a+Vector3.UP*.89,b+Vector3.UP*.89,.2,.062,"555447")
	var left := last[0]
	var right := row[0]
	if segment>=14:
		return
	var crown := 18.35
	var foot := minf(left.y,right.y)-.24
	var h := crown-foot
	var start := Vector3(left.x,foot+h*.5,left.z)
	var finish := Vector3(right.x,foot+h*.5,right.z)
	span(start,finish,.224,h,"383638")
	var top := Vector3(left.x,crown,left.z)
	var end := Vector3(right.x,crown,right.z)
	span(top,end,.259,.096,"202331")
	span(top+Vector3.UP*.568,end+Vector3.UP*.568,.176,1.053,"11131c")
	span(top+Vector3.UP*1.123,end+Vector3.UP*1.123,.219,.065,"26272e")
	span(top+Vector3.UP*1.205,end+Vector3.UP*1.205,.267,.103,"323541")

func rock_wall(f: HareStructure,grain: Texture2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 214
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var edge: Array[Vector3] = []
		for j in 2:
			var x := -3.01+(i+j)*.158
			var top := clampf(.46+(x+3.01)*.677,.46,2.57)
			edge.append(Vector3(x,-.49,-.588))
			edge.append(Vector3(x,top,-.90))
		for k: int in [0,1,2,2,1,3]:
			var pt := edge[k]
			face.set_uv(Vector2(pt.x,pt.y).rotated(.63)*1.64)
			face.set_color(Color(0,clampf(1.-pt.y*.3,0.,1.),0.))
			face.add_vertex(pt)
		var cap := .14 if i<=21 else .31
		var lift := Vector3(0,cap*.5,-.015)
		f.span(edge[1]+lift,edge[3]+lift,.135,cap,"888680")
		if i>=3 and i<=21:
			var foot := edge[1]+Vector3.BACK*.064
			for level: float in [.59,1.03]:
				f.span(foot+Vector3.UP*level,edge[3]+Vector3.UP*level+Vector3.BACK*.064,.045,.044,"d0d5d1")
			if i==3 or i%2==0:
				f.piece(foot+Vector3.UP*.561,Vector3(.026,.95,.027),"d0d5d1")
	var stone := MeshInstance3D.new()
	stone.mesh = face.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RailWall.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("moss_amount",.08)
	mat.set_shader_parameter("rock_dark",Vector3(.049,.048,.054))
	mat.set_shader_parameter("rock_light",Vector3(.104,.103,.117))
	stone.material_override = mat
	f.add_child(stone)
	corner_blocks(f,grain)
	f.span(Vector3(.32,2.63,-.812),Vector3(2.05,2.63,-.812),.076,.075,"b8b8ad")
	f.span(Vector3(.48,-.13,-.568),Vector3(.58,2.71,-.794),.018,.018,"a68c76")
	for i in 14:
		var x := rng.randf_range(-.52,1.92)
		var y := rng.randf_range(.15,2.11)
		for leaf in 28:
			var angle := leaf*2.4+x
			var center := Vector3(x+rng.randf_range(.0,.054)*cos(angle),y+rng.randf_range(0.,.05)*sin(angle),-.591-.105*y+rng.randf_range(0.,.026))
			f.piece(center,Vector3(.008,rng.randf_range(.026,.074),.011),["616c30","4b5229","7e803d"][leaf%3],Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,.44))

func shed(f: HareStructure) -> void:
	f.piece(Vector3(-1.83,-1.65,2.51),Vector3(4.26,7.12,1.19),"514239")
	for edge: Vector2 in [Vector2(-3.96,-2.32),Vector2(-.88,1.24)]:
		var x := (edge.x+edge.y)*.5
		f.piece(Vector3(x,1.023,1.),Vector3(edge.y-edge.x,1.53,.19),"97897a")
		f.piece(Vector3(x,.015,1.),Vector3(edge.y-edge.x,.55,.19),"814837")
	for x: float in [-3.23,-.49,.38,1.17]:
		f.piece(Vector3(x,.998,.901),Vector3(.009,1.43,.009),"645952")
	f.piece(Vector3(.88,1.42,.875),Vector3(.14,.18,.09),"473a35")
	f.piece(Vector3(.88,1.51,.86),Vector3(.19,.04,.15),"342b2a")
	f.piece(Vector3(-1.36,-1.96,1.4),Vector3(5.2,3.9,1.),"6c675f")
	f.piece(Vector3(-1.36,1.796,1.75),Vector3(5.2,.075,1.64),"513d35")
	for x: float in [-3.91,1.19]:
		if x<0.:
			f.piece(Vector3(x,.85,1.45),Vector3(.15,2.14,1.06),"8a786c")
		else:
			for z: float in [1.12,1.84,3.05]:
				f.piece(Vector3(x,.84,z),Vector3(.092,2.19,.09),"4e362c")
			f.piece(Vector3(x,.185,1.48),Vector3(.065,1.02,.72),"c4baba")
			f.piece(Vector3(x,1.54,1.48),Vector3(.065,.51,.72),"b9b1a6")
			f.piece(Vector3(x,.72,1.48),Vector3(.114,.068,.81),"69483c")
			f.piece(Vector3(x+.04,.041,1.462),Vector3(.048,.79,.564),"89644c")
			f.span(Vector3(x,.04,2.02),Vector3(x,1.82,3.03),.085,.074,"8e6348")
			f.piece(Vector3(.71,.515,1.47),Vector3(.45,.53,.42),"244772")
			f.piece(Vector3(.74,-.21,2.55),Vector3(1.08,.28,1.29),"685443")
		for j in 6:
			f.piece(Vector3(x,1.79+j*.133,2.),Vector3(.17,.15,2.49-j*.45),"443633")
	for x: float in [-1.95,-1.47]:
		f.span(Vector3(x,0,1.12),Vector3(x+.27,1.73,1.62),.048,.049,"999691")
	for j in 7:
		f.piece(Vector3(-1.71+j*.039,.08+j*.244,1.14+j*.072),Vector3(.51,.035,.078),"999691")
	f.piece(Vector3(-1.82,.34,1.78),Vector3(.91,.62,.28),"2e475e")
	f.piece(Vector3(-1.24,.13,1.12),Vector3(.36,.26,.33),"a47939")
	# N216 처마에서 이어지는 완만한 물결. 두 면을 겹쳐 마루와 골의 높이를 달리한다.
	for side: float in [-1.,1.]:
		var turn := Basis(Vector3.RIGHT,side*.55)
		for j in 6:
			var z := side*(j+.5)*.243
			var y := 2.54-.62*absf(z)
			f.piece(Vector3(-1.36,y,2.+z),Vector3(5.79,.047,.301),"462734",turn)
			for k in 22:
				var x := -4.123+k*.263
				var tint: String = ["542c3a","552d36","603443"][(k+j*2)%3]
				for wing: float in [-1.,1.]:
					f.piece(Vector3(x+wing*.065,y+.037,2.+z),Vector3(.137,.036,.302),tint,turn*Basis(Vector3.BACK,.134*wing))
				f.piece(Vector3(x,y-.026,2.+z+side*.13),Vector3(.258,.033,.038),"462734",turn)
	for j in 8:
		f.piece(Vector3(-3.94+j*.727,1.647,.536),Vector3(.022,.103,.112),"46312c")
	f.piece(Vector3(-1.36,2.57,2.),Vector3(5.88,.16,.19),"613d34")
	var gutter := {}
	f.tube(gutter,Vector3(-1.36,1.653,.478),.036,5.86,"4a3028",PI*.5)
	f.finish_tubes(gutter)
	f.span(Vector3(1.25,1.64,.478),Vector3(1.25,1.5,.89),.092,.092,"48342e")
	f.piece(Vector3(1.25,.68,.89),Vector3(.085,1.68,.08),"238e83")

func works(f: HareStructure) -> void:
	var tubes := {}
	f.tube(tubes,Vector3(3.72,2.03,-.47),.064,4.97,"848583")
	for y: float in [1.05,1.46,4.43,4.57]:
		f.tube(tubes,Vector3(3.72,y,-.47),.069,.079,"544744")
	f.piece(Vector3(3.58,-.404,-.01),Vector3(.37,.025,.44),"393b3b",Basis(Vector3.BACK,-.112))
	for j in 8:
		f.piece(Vector3(3.43+j*.043,-.376-j*.0049,-.01),Vector3(.027,.012,.415),"75726d")
	f.piece(Vector3(3.689,.99,-.409),Vector3(.088,.55,.023),"873d31")
	for j in 5:
		f.piece(Vector3(3.68,1.16-j*.075,-.395),Vector3(.049,.012,.006),"e9e0d0")
	# 서쪽 전선은 흰 문 앞을 가리지 않게 처마 끝에 짧은 지지대로 받친다.
	f.tube(tubes,Vector3(-3.09,5.28,-1.17),.03,.62,"514644")
	f.span(Vector3(-3.09,5.55,-1.17),Vector3(-3.09,5.55,-1.56),.044,.043,"514644")
	f.tube(tubes,Vector3(7.02,1.63,-.78),.047,4.6,"625c51")
	for y: float in [4.38,4.52]:
		f.span(Vector3(-3.09,y+.65,-1.17),Vector3(3.72,y,-.47),.012,.012,"302d2a")
		f.span(Vector3(3.72,y,-.47),Vector3(7.02,y-.71,-.78),.012,.012,"302d2a")
	timber_home(f,tubes)
	scaffold(f,tubes)
	for x: float in [1.92,3.34]:
		f.piece(Vector3(x,-.33,.81),Vector3(.43,.048,.43),"bd3724")
		for j in 14:
			f.tube(tubes,Vector3(x,-.29+.049*j,.81),.169-.01*j,.052,"eee6d6" if j in [4,5,9,10] else "c53622")
	f.piece(Vector3(2.63,.01,1.19),Vector3(1.14,.12,.67),"749585")
	for z: float in [.85,1.54]:
		f.piece(Vector3(2.63,.14,z),Vector3(1.14,.22,.041),"8ab0a6")
		for x: float in [2.23,3.05]:
			f.tube(tubes,Vector3(x,-.18,z),.16,.066,"2a2725",0.,PI/2.)
	f.piece(Vector3(2.63,.088,1.19),Vector3(1.08,.024,.606),"568978")
	for x: float in [2.07,3.19]:
		f.piece(Vector3(x,.146,1.19),Vector3(.031,.225,.676),"90afa2")
		f.piece(Vector3(x,.259,1.19),Vector3(.037,.033,.685),"c1be9b")
	# 공사장 옆 난간을 다음 굽이 첫 지주까지 잇는다.
	for x: float in [6.23,7.21]:
		f.tube(tubes,Vector3(x,.46-x*.112,.69),.027,1.04,"c9c6bf")
	for y: float in [.31,.63,.95]:
		f.span(Vector3(6.2,y-.694,.69),Vector3(7.23,y-.81,.69),.046,.046,"c9c6bf")
	for z: float in [.85,1.54]:
		f.piece(Vector3(2.63,.259,z),Vector3(1.2,.029,.037),"c1be9b")
		for x: float in [2.1,2.43,2.84,3.17]:
			f.piece(Vector3(x,.162,z-.028),Vector3(.022,.196,.03),"4a796f")
	f.piece(Vector3(3.012,.012,1.237),Vector3(.348,.044,.451),"468b7e")
	for j in 6:
		f.piece(Vector3(3.208,-.151+j*.031,1.26),Vector3(.024,.014,.231),"29565a")
	f.finish_tubes(tubes)

# N213. 배면의 목욕탕 벽 앞에 남은 틈으로 창과 낮은 마당 담을 나눈다.
func timber_home(f: HareStructure,tubes: Dictionary) -> void:
	var wood := "392c28"
	var sash := "99948b"
	f.piece(Vector3(4.17,.49,-.986),Vector3(3.43,2.86,.19),"928880")
	f.piece(Vector3(4.24,2.58,-.92),Vector3(3.27,1.63,.204),"443631")
	for x: float in [2.59,3.53,4.837,5.92]:
		f.piece(Vector3(x,1.55,-.794),Vector3(.072,3.62,.073),wood)
	for x: float in [3.07,4.22,5.42]:
		f.piece(Vector3(x,2.69,-.803),Vector3(.88,1.19,.074),"a88865")
		f.piece(Vector3(x,2.79,-.751),Vector3(.839,.87,.05),"49474a")
		for i in 5:
			f.piece(Vector3(x-.406+i*.203,2.79,-.709),Vector3(.026,.9,.044),wood)
		for y: float in [2.34,2.64,2.94,3.24]:
			f.piece(Vector3(x,y,-.704),Vector3(.856,.028,.046),wood)
	# N213 문등 위는 기존 높이, N211 쪽만 낮춘 두 지붕.
	f.piece(Vector3(3.69,2.09,-.678),Vector3(1.22,.09,.207),wood)
	for y: float in [2.16,2.53]:
		f.piece(Vector3(3.69,y,-.592),Vector3(1.22,.045,.049),wood)
	for j in 8:
		f.piece(Vector3(3.12+j*.163,2.34,-.592),Vector3(.034,.42,.037),wood)
	f.piece(Vector3(5.082,1.628,-.809),Vector3(.651,.046,.197),wood)
	f.piece(Vector3(5.082,1.899,-.851),Vector3(.621,.497,.06),"24272b")
	for y: float in [1.665,1.804]:
		f.piece(Vector3(5.082,y,-.73),Vector3(.633,.023,.022),wood)
	for j in 10:
		f.piece(Vector3(4.778+j*.0675,1.735,-.73),Vector3(.019,.15,.02),wood)
	for roof: Vector3 in [Vector3(2.355,1.88,4.3),Vector3(4.3,1.52,5.945),Vector3(2.355,3.42,5.945)]:
		for j in 3:
			var z := -.765-.146*j
			var y := roof.y+.071*j
			f.piece(Vector3((roof.x+roof.z)*.5,y,z),Vector3(roof.z-roof.x,.064,.25),"343234",Basis(Vector3.RIGHT,.33))
			for k in 20:
				var x := 2.41+.18*k
				if x>=roof.x and x<roof.z:
					f.tube(tubes,Vector3(x,y+.038,z),.031,.244,"484345",0.,PI*.5+.33)
	f.tube(tubes,Vector3(3.3225,1.862,-.6),.038,1.955,"793e2b",PI*.5)
	f.tube(tubes,Vector3(5.1275,1.45,-.6),.031,1.655,"793e2b",PI*.5)
	f.tube(tubes,Vector3(4.3,1.657,-.6),.032,.412,"793e2b")
	# 1층 알루미늄 문과 커튼, 실외기.
	f.piece(Vector3(3.11,.65,-.863),Vector3(.501,1.565,.057),sash)
	f.piece(Vector3(3.11,.895,-.827),Vector3(.416,.953,.021),"465256")
	f.piece(Vector3(3.11,.15,-.827),Vector3(.416,.37,.021),"736f6b")
	f.piece(Vector3(3.3,.583,-.79),Vector3(.035,.16,.059),wood)
	f.piece(Vector3(3.16,1.712,-.793),Vector3(.115,.095,.094),"dfdac6")
	# N211에서 마주 보는 동쪽 세대. 처마 밑에 매단 실외기와 미닫이창.
	f.piece(Vector3(4.626,.424,-.858),Vector3(.376,1.51,.061),"888c93")
	f.piece(Vector3(4.626,.931,-.815),Vector3(.301,.334,.023),"182329")
	f.piece(Vector3(4.626,.204,-.816),Vector3(.301,1.06,.021),"626971")
	f.piece(Vector3(4.748,.746,-.79),Vector3(.041,.042,.033),wood)
	f.piece(Vector3(4.455,1.257,-.796),Vector3(.081,.118,.075),"d4d4d1")
	for x: float in [4.396,4.837,5.543]:
		f.piece(Vector3(x,.6635,-.852),Vector3(.047,1.653,.086),wood)
	for i in 2:
		var x := 5.125+i*.756
		f.piece(Vector3(x,.994,-.85),Vector3(.63,.45,.06),"68696b" if i==0 else wood)
		for j in 14:
			f.piece(Vector3(x-.28+j*.043,1.,-.808),Vector3(.043,.395,.017),"939293" if j%3 else "79787a")
		f.piece(Vector3(x,1.,-.786),Vector3(.025,.403,.026),"4b4749")
		for y: float in [.788,1.214]:
			f.piece(Vector3(x,y,-.791),Vector3(.624,.021,.041),sash)
	f.piece(Vector3(5.013,1.349,-.76),Vector3(.225,.161,.161),"5d5048")
	for j in 8:
		f.piece(Vector3(5.013,1.283+.018*j,-.649),Vector3(.20,.012,.024),"28272a")
	for x: float in [4.908,5.127]:
		f.piece(Vector3(x,1.25,-.744),Vector3(.026,.031,.273),wood)
	for j in 4:
		f.piece(Vector3(5.59+.178*j,.994,-.756),Vector3(.02,.486,.03),wood)
	f.piece(Vector3(5.88,.963,-.753),Vector3(.61,.024,.036),wood)
	f.tube(tubes,Vector3(5.636,.329,-.624),.026,2.203,"83412a")
	# 2.1m 지점의 돌담과 대문 사이. 흰 등받이와 갈색 가로살 문.
	for k in 8:
		f.piece(Vector3(2.51,-.29+k*.208,-.783),Vector3(.78,.201,.184),"64625f" if k%3 else "5e5b57")
	f.piece(Vector3(2.51,1.2525,-.791),Vector3(.79,.055,.218),"5b564e")
	for j in 9:
		f.piece(Vector3(2.931,-.213+.095*j,-.608),Vector3(.669,.086,.075),"4a3b34")
	for x: float in [2.603,3.29]:
		f.piece(Vector3(x,.21,-.584),Vector3(.046,1.12,.083),wood)
	f.tube(tubes,Vector3(2.55,1.02,-.551),.019,2.72,"603931")
	f.piece(Vector3(2.55,2.31,-.33),Vector3(.105,.061,.438),"c2c1bc")
	f.piece(Vector3(5.412,.37,-.714),Vector3(.396,.08,.252),"d6d4c8")
	for j in 6:
		f.piece(Vector3(5.242+.067*j,.588,-.795),Vector3(.034,.415,.049),"d6d4c8")
	f.piece(Vector3(5.412,.793,-.788),Vector3(.396,.057,.052),"d6d4c8")
	for j in 7:
		f.piece(Vector3(2.136+j*.041,1.44,-.916),Vector3(.04,2.61,.041),"302923" if j%2 else "3e332e")
		f.piece(Vector3(2.13+j*.051,1.81,-.763),Vector3(.046,.027,.441),"463a2e",Basis(Vector3.RIGHT,.21))
	f.piece(Vector3(6.715,-.006,-.794),Vector3(1.217,2.416,.184),"303138")
	f.piece(Vector3(6.715,.05,-.785),Vector3(1.217,.111,.278),"383b44")
	f.piece(Vector3(6.715,1.173,-.785),Vector3(1.217,.065,.219),"26272e")
	f.piece(Vector3(6.715,1.255,-.785),Vector3(1.217,.103,.267),"323541")
	for row in 8:
		for j in range(2,7):
			var x := 3.52+j*.399
			f.piece(Vector3(x,-.902+row*.196,-.609),Vector3(.394,.19,.148),"323641" if (j+row)%3 else "373941")
	for j in range(2,7):
		f.piece(Vector3(3.52+j*.399,.608,-.605),Vector3(.396,.074,.204),"252635" if j%2 else "292a36")
	for j in 13:
		f.piece(Vector3(3.34+.06*j,.034,-.601+(j%2)*.013),Vector3(.062,.96,.033),"50382e" if j%2 else "342a24")
	f.piece(Vector3(4.211,.747,-.75),Vector3(.19,.32,.159),"423b38")
	f.piece(Vector3(4.211,.813,-.66),Vector3(.139,.04,.026),"1d2126")

# N213 남쪽 가림막은 안쪽 골조와 하늘이 비치는 한 겹의 망이다.
func scaffold(f: HareStructure,tubes: Dictionary) -> void:
	var net := SurfaceTool.new()
	net.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(1.28,0,3.945),Vector3(6.16,0,3.945),Vector3(6.16,0,.76)]
	for side in 2:
		var start: Vector3 = corners[side]
		var finish: Vector3 = corners[side+1]
		var axis := start.direction_to(finish)
		var inward := axis.cross(Vector3.DOWN)
		var step := (finish-start)/4.
		for j in 5:
			var post := start+step*j
			if j!=4 or side==1:
				f.tube(tubes,post+Vector3.UP*1.171,.022,3.84,"666370")
			for h: float in [.46,1.38,2.41,2.84]:
				f.tube(tubes,post+Vector3.UP*h,.043,.05,"3e4049")
			if j==4:
				if side==1:
					f.tube(tubes,post+Vector3(-.31,.902,0),.018,2.99,"535564")
				continue
			var end := post+step
			for h: float in [.46,1.38,2.41]:
				f.span(post+Vector3.UP*h,end+Vector3.UP*h,.031,.036,"6f6a76")
			f.span(post+Vector3.DOWN*.062,end+Vector3.DOWN*.062,.074,.52,"933f2c")
			f.span(post+Vector3.DOWN*.435,end+Vector3.DOWN*.435,.145,.33,"62574e")
			f.span(post+Vector3.UP*.208,end+Vector3.UP*.208,.084,.03,"462d26")
			for k in 5:
				var rib := post+step*k/5.+inward*.05
				f.piece(rib+Vector3.DOWN*.062,Vector3(.024,.52,.024),"592d28")
			if (j+side)%2==0:
				f.span(post+Vector3.UP*.48,end+Vector3.UP*2.44,.021,.022,"565564")
			if side==1:
				var offset := Vector3(-.31,0,0)
				var edge := post+offset
				f.tube(tubes,edge+Vector3.UP*.902,.018,2.99,"535564")
				for h: float in [.032,.91,1.85]:
					f.span(post+Vector3.UP*h,edge+Vector3.UP*h,.037,.032,"393c49")
					f.span(edge+Vector3.UP*h,end+offset+Vector3.UP*h,.027,.031,"565965")
					f.tube(tubes,edge+Vector3.UP*h,.037,.046,"34343b")
				f.span(post+offset*.5+Vector3.UP*.872,end+offset*.5+Vector3.UP*.872,.292,.048,"54535b")
				f.span(edge+Vector3.UP*.06,end+offset+Vector3.UP*1.854,.018,.023,"373845")
			if side==0 and j==1:
				continue
			for i in 8:
				var strip := PackedVector3Array()
				for k in 2:
					var t := (i+k)*.125
					var base := post+step*t+inward*(.072+.049*sin(t*13.+j))
					if side==1:
						base.x += .174
					else:
						base.z -= .154
					strip.append(base+Vector3.UP*(.215+.052*sin(t*PI)))
					strip.append(base+Vector3.UP*(2.87-.117*sin(t*PI)))
				for index: int in [0,1,2,2,1,3]:
					net.add_vertex(strip[index])
	var cloth := MeshInstance3D.new()
	cloth.mesh = net.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(.59,.595,.63,.74)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.material_override = material
	f.add_child(cloth)
	f.piece(Vector3(3.705,-2.683,2.42),Vector3(4.98,4.28,3.81),"443329")
	var rng := RandomNumberGenerator.new()
	rng.seed = 213
	# 발판과 수레 아래 흙을 남기고 가운데를 파낸다.
	f.piece(Vector3(3.707,-.464,1.053),Vector3(4.946,.248,1.11),"473426")
	var earth := SurfaceTool.new()
	earth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 15:
		for i in 30:
			for corner: int in [0,1,2,1,3,2]:
				var x := 1.282+.1625*(i+corner%2)
				var z := 1.508+.162*(j+(corner>>1))
				var y := pit_height(x,z)
				earth.set_color(Color("39291f").lerp(Color("6e5440"),clampf((y+.56)*4.6,0.,1.)))
				earth.add_vertex(Vector3(x,y,z))
	earth.generate_normals()
	var fill := MeshInstance3D.new()
	fill.mesh = earth.commit()
	var soil := StandardMaterial3D.new()
	soil.vertex_color_use_as_albedo = true
	soil.albedo_color = Color("735e54")
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	fill.material_override = soil
	f.add_child(fill)
	for j in 176:
		var r := rng.randf_range(.036,.167)
		var pos := Vector3(rng.randf_range(1.36,6.03),-.503,rng.randf_range(1.68,3.848))
		pos.y = pit_height(pos.x,pos.z)
		f.piece(pos,Vector3(r,r*.63,r*1.2),["664e40","47382b","352821","867561"][j%4],Basis.from_euler(pos*7.))
	f.piece(Vector3(5.871,-.028,.825),Vector3(.093,.942,.094),"dbb949")
	f.piece(Vector3(5.707,-.228,.825),Vector3(.371,.651,.039),"dddcd2")
	f.piece(Vector3(5.707,.033,.798),Vector3(.378,.101,.027),"397e9b")
	for k in 8:
		f.piece(Vector3(5.689,-.051-.048*k,.799),Vector3(.259-.025*(k%3),.023,.02),"676474")
	f.span(Vector3(6.17,2.825,3.945),Vector3(6.18,3.06,.76),.015,.015,"484249")

func pit_height(x: float,z: float) -> float:
	return -.473+.048*sin(x*5.+z*2.)+.034*cos(z*9.-x*4.)+.026*sin(x*15.+z*13.)+.13*clampf((1.93-z)*2.5,0.,1.)

func yard_greens(f: HareStructure) -> void:
	var vine := preload("res://world/nature/Glory.gd").new()
	f.add_child(vine)
	vine.leaves.rng.seed = 213
	var rng := vine.leaves.rng
	for i in 6:
		vine.climb(Vector3(2.091+i*.044,-.265,-.79),rng.randf_range(.69,1.39),.02,i)
	for i in 126:
		var angle := i*2.4
		var pos := Vector3(2.15+.264*sin(angle),2.27+rng.randf_range(-.284,.467),-.832+.132*cos(angle))
		vine.heart(pos,rng.randf_range(.082,.179),Color("233a25").lerp(Color("526735"),rng.randf()),sin(angle),angle)
	for i in 185:
		var pos := Vector3(6.58+rng.randf_range(0.,1.91),-.6+rng.randf_range(-.32,.432),1.31+rng.randf_range(-.28,.62))
		vine.heart(pos,rng.randf_range(.054,.117),Color("213323").lerp(Color("516430"),rng.randf()),sin(i),i)
	for i in 16:
		vine.climb(Vector3(6.65+.12*i,-.876,1.04),rng.randf_range(.27,1.06),.08,i)
	# 전봇대 너머 판자 뒤에만 가지가 보이도록 담 안에서 뻗는다.
	for j in 5:
		var root := Vector3(3.846+.068*j,.355,-.783)
		var tip := Vector3(3.753+.099*j,1.65+.32*sin(j),-.711)
		f.span(root,tip,.031,.034,"382f24")
		for k in 41:
			var pos := tip+Vector3(.195*sin(k),rng.randf_range(-.34,.18),.102*cos(k))
			vine.heart(pos,rng.randf_range(.067,.154),Color("102213").lerp(Color("364628"),rng.randf()),sin(k),k)
	for j in 17:
		var root := Vector3(6.26+j*.255,-.97,1.13+.106*sin(j))
		var base := root+Vector3(.144*sin(j),.29+.47*absf(sin(j*.42)),.224*cos(j))
		f.span(root,base,.029,.032,"40352a")
		for k in 98:
			var pos := base+Vector3(rng.randf_range(-.264,.264),rng.randf_range(-.295,.267),rng.randf_range(-.224,.227))
			vine.heart(pos,rng.randf_range(.05,.108),Color("152519").lerp(Color("47562c"),rng.randf()),sin(k),k)
	for j in 8:
		var root := Vector3(11.201,1.121,-1.392)
		var elbow := Vector3(11.103,1.887,-1.181)
		var tip := elbow+Vector3(.977*sin(j*2.1),.191+.377*cos(j*1.2),.74*cos(j*2.1))
		if j==0:
			f.span(root,elbow,.129,.116,"352c25")
		f.span(elbow,tip,.062,.073,"302821")
		for k in 93:
			var pos := tip+Vector3(.481*sin(k*1.67),rng.randf_range(-.103,.178),rng.randf_range(-.325,.317))
			vine.heart(pos,rng.randf_range(.065,.142),Color("0f2018").lerp(Color("314129"),rng.randf()),sin(k),k)
	# 담을 타고 군데군데 늘어지는 덩굴과 비계 쪽의 둥근 덤불.
	for j in 56:
		var x := 9.74+.116*j
		var top := -.212-.151*(x-9.74)
		var size := rng.randf_range(.08,.52)
		var root := Vector3(x,top,.862)
		for k in 13:
			var t := k/12.
			var pt := root+Vector3(.049*sin(t*8.+j),.042-size*t*t,-.157*t)
			vine.heart(pt,rng.randf_range(.046,.083),Color("263318").lerp(Color("738046"),rng.randf()),sin(j+k),k)
	for j in 18:
		var x := 8.36+j*.092
		var root := Vector3(x,-.82,1.09)
		var tip := root+Vector3(.13*cos(j),.84+.17*sin(j*.57),.139*sin(j))
		f.span(root,tip,.019,.021,"463721")
		for k in 95:
			var pos := tip+Vector3(.233*sin(k),rng.randf_range(-.416,.194),.226*cos(k))
			vine.heart(pos,rng.randf_range(.033,.076),Color("15261a").lerp(Color("556336"),rng.randf()),sin(k),k)
	vine.finish_vines()
	vine.finish_parts()

# N213 돌담의 끝은 납작한 장대석으로 돌려 쌓였다. 마구리 면까지 같은 결로 잇는다.
func corner_blocks(f: HareStructure,grain: Texture2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21307
	var blocks := SurfaceTool.new()
	blocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := -.47
	while base<2.55:
		var top := minf(2.565,base+rng.randf_range(.234,.387))
		if 2.565-top<.12:
			top = 2.565
		var x := 2.065
		while x>1.03:
			var left := maxf(1.02,x-rng.randf_range(.352,.634))
			if left-1.02<.19:
				left = 1.02
			var tint := Color("555764").lerp(Color("8e8681"),rng.randf())
			var ring := PackedVector3Array()
			for corner: Vector2 in [Vector2(left,base+.013),Vector2(left+.015,base),Vector2(x-.014,base),Vector2(x,base+.013),Vector2(x,top-.014),Vector2(x-.015,top),Vector2(left+.019,top),Vector2(left,top-.016)]:
				ring.append(Vector3(corner.x,corner.y,-.571-.102*corner.y+rng.randf_range(-.024,.014)))
			var center := (ring[0]+ring[4])*.5+Vector3.BACK*.017
			for i in ring.size():
				var a := ring[i]
				var b := ring[(i+1)%ring.size()]
				var outer_a := a.lerp(center,.084)
				var outer_b := b.lerp(center,.084)
				outer_a.z += .023
				outer_b.z += .023
				for pt: Vector3 in [center,outer_b,outer_a,outer_a,outer_b,b,b,a,outer_a]:
					blocks.set_color(tint.darkened(.36 if pt==a or pt==b else .0))
					blocks.set_uv(Vector2(pt.x,pt.y)*.851)
					blocks.add_vertex(pt)
				if i==3 and x>2.:
					for pt: Vector3 in [a,b,Vector3(a.x,a.y,-1.),b,Vector3(b.x,b.y,-1.),Vector3(a.x,a.y,-1.)]:
						blocks.set_color(tint.darkened(.24))
						blocks.set_uv(Vector2(pt.z,pt.y)*.851)
						blocks.add_vertex(pt)
			x = left
		base = top+.003
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color("9ca0ab")
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = blocks.commit()
	node.material_override = mat
	f.add_child(node)


# 담 앞면의 결은 모서리를 지나서도 한 방향으로 이어진다.
func yard_face(f: HareStructure,grain: Texture2D) -> void:
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_normal(Vector3.BACK)
	for row in 8:
		for j in range(2,7):
			var x := 3.52+j*.399
			var y := -.902+row*.196
			var tint := Color("676977").lerp(Color("454650"),.5+.45*sin(j*8.+row*5.))
			for index: int in [0,2,1,1,2,3]:
				var pt := Vector3(x+(.195 if index%2 else -.195),y+(.093 if index>1 else -.093),-.533)
				face.set_color(tint)
				face.set_uv(Vector2(pt.x,pt.y)*.84)
				face.add_vertex(pt)
	var material := StandardMaterial3D.new()
	material.albedo_texture = grain
	material.albedo_color = Color("aebedb")
	material.vertex_color_use_as_albedo = true
	var wall := MeshInstance3D.new()
	wall.mesh = face.commit()
	wall.material_override = material
	f.add_child(wall)

# N210에서는 담 윗선이 수평이고 내리막 쪽으로 갈수록 석축이 드러난다.
func long_bank(f: HareStructure,stone: Texture2D) -> void:
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_normal(Vector3.BACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 210
	for row in 5:
		var x := 6.104
		while x<11.91:
			var end := minf(11.94,x+(.296 if row%2 and x<6.11 else .592))
			var y := .096+row*.205
			var tint := Color("606d8a").lerp(Color("38415a"),rng.randf())
			for j in 20:
				for k: int in [0,2,1,1,2,3]:
					var v := float(j+(k>>1))/20.
					var u := float(k%2)
					var pt := Vector3(lerpf(x+.005,end-.005,u),y+.195*v,-.676+(.003 if (j+(k>>1))%2 else .0))
					face.set_color(tint.darkened(.178 if (j+(k>>1))%2 else .0))
					face.set_uv(Vector2(pt.x,pt.y)*1.28)
					face.add_vertex(pt)
			x = end
	for row in 5:
		var x := 6.104
		while x<11.91:
			var end := minf(11.94,x+rng.randf_range(.342,.561) if row==0 else x+rng.randf_range(.313,.59))
			if 11.94-end<.14:
				end = 11.94
			var y := -.01-.327*row
			var tint := Color("534c48").lerp(Color("a28b78"),rng.randf())
			var ring := PackedVector3Array([Vector3(x+.016,y-.049,-.665),Vector3(x+.061,y-.316,-.659),Vector3(end-.088,y-.323,-.657),Vector3(end-.009,y-.214,-.662),Vector3(end-.025,y-.023,-.661),Vector3(x+.098,y-.004,-.663)])
			if row==0:
				ring = PackedVector3Array([Vector3(x+.005,y-.009,-.647),Vector3(x+.008,y-.305,-.653),Vector3(end-.015,y-.322,-.64),Vector3(end-.009,y-.022,-.649)])
			tint = tint.lerp(Color("9f694b"),rng.randf_range(.02,.52))
			var mid := Vector3((x+end)*.5,y-.151,rng.randf_range(-.638,-.594))
			for k in ring.size():
				for pt: Vector3 in [mid,ring[(k+1)%ring.size()],ring[k]]:
					face.set_color(tint.darkened(.26 if pt!=mid else .0))
					face.set_uv(Vector2(pt.x,pt.y)*1.12)
					face.add_vertex(pt)
			x = end
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = stone
	mat.albedo_color = Color("728bb0")
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = face.commit()
	node.material_override = mat
	f.add_child(node)
	f.piece(Vector3(8.1,-.925,.035),Vector3(.361,.014,.361),"5e5a54",Basis(Vector3.BACK,-.156))
	f.piece(Vector3(8.1,-.916,.035),Vector3(.296,.014,.299),"7c766a",Basis(Vector3.BACK,-.156))


# N210 난간 아래는 사진에서 보이는 파란 기와와 낡은 함석 박공까지만 재현한다.
func downhill_roofs(f: HareStructure) -> void:
	var tubes := {}
	var tiles := preload("res://world/buildings/Structure.gd").new()
	f.add_child(tiles)
	tiles.transform = Transform3D(Basis(Vector3.UP,1.431),Vector3(12.732,-.226,2.931))
	var caps := {}
	var ridge := Vector3.ZERO
	tiles.piece(Vector3(.45,-1.604,0),Vector3(1.7,1.6,7.33),"302b2c")
	for side: float in [-1.,1.]:
		var tilt := -.457*side
		var slope := Basis(Vector3.BACK,tilt)
		var center := ridge+slope*Vector3(.78 if side>0 else -.26,0,0)
		tiles.piece(center,Vector3(1.584 if side>0 else .54,.092,7.74),"182a41",slope)
		for j in (9 if side>0 else 3):
			var course := ridge+slope*Vector3(side*(.088+j*.171),.045,0)
			tiles.piece(course,Vector3(.18,.033,7.74),"21416c" if j%3 else "253e5b",slope)
			for k in 49:
				var pt := course+Vector3(0,.026,-3.816+.159*k)
				tiles.piece(pt+slope*Vector3(.079*side,-.009,.078),Vector3(.018,.018,.134),"142b48",slope)
				tiles.tube(caps,pt,.031,.182,["1c427f","203d67","2a5184"][(j+k*2)%3],PI*.5+tilt)
		for k in (7 if side>0 else 2):
			var pt := ridge+slope*Vector3(side*(.1+k*.2),0,0)
			var drop := .91+pt.y-ridge.y
			tiles.piece(Vector3(pt.x,pt.y-drop*.5,ridge.z),Vector3(.19,drop,7.59),"2e3034")
	for j in 3:
		tiles.piece(ridge+Vector3.UP*(.07+.045*j),Vector3(.202-.028*j,.054,7.81),"203956")
	tiles.tube(caps,ridge+Vector3.UP*.211,.051,7.82,"23344a",0.,PI*.5)
	tiles.finish_tubes(caps)
	tiles.finish_parts()
	# 가림막 너머의 헛간. 뒷집 지붕과 닿는 면은 처마를 짧게 둔다.
	var shed_at := Vector3(8.025,-.32,3.495)
	f.piece(shed_at,Vector3(1.30,1.54,.59),"42322c")
	for i in 32:
		f.piece(shed_at+Vector3(-.631+i*.0407,.006,-.306),Vector3(.039,1.527,.031),["5d4a3e","65574e","545050","68554a","59453a"][i%5])
	f.piece(shed_at+Vector3(-.12,.355,-.342),Vector3(.47,.65,.046),"282626")
	f.piece(shed_at+Vector3(-.12,.73,-.415),Vector3(.49,.05,.28),"5b3028",Basis(Vector3.RIGHT,-.17))
	for side: float in [-1.,1.]:
		var pitch := -.33*side
		f.piece(shed_at+Vector3(side*.4,.896,0),Vector3(.85,.06,.97),"25272a",Basis(Vector3.BACK,pitch))
		for j in 6:
			f.piece(shed_at+Vector3(side*(j+.5)*.1085,.832-.0186*j,0),Vector3(.111,.264-.037*j,.596),"49352d")
	f.tube(tubes,shed_at+Vector3.UP*1.065,.045,1.,"24262a",0.,PI*.5)
	for j in 9:
		var x := 7.281+j*.15
		f.piece(Vector3(x,-.624+.032*sin(j*3.),1.745),Vector3(.157,.068,1.029),"373c42" if j%2 else "2e3237",Basis(Vector3.RIGHT,-.32))
	f.span(Vector3(6.166,1.832,.765),Vector3(7.971,-.633,1.184),.046,.047,"72767b")
	f.span(Vector3(6.166,1.533,2.489),Vector3(7.391,-.09,.721),.043,.043,"74737a")
	f.piece(Vector3(7.361,.07,.724),Vector3(.12,.216,.115),"ceab2f",Basis(Vector3.BACK,.46))
	f.finish_tubes(tubes)


# 목욕탕 뒷담 위의 처마와 가지. 보행면 쪽에는 지주를 두지 않는다.
func bank_edge(f: HareStructure) -> void:
	var tubes := {}
	f.piece(Vector3(8.32,1.531,-.949),Vector3(4.46,.338,.178),"332822")
	f.piece(Vector3(8.32,1.734,-.892),Vector3(4.59,.087,.675),"3c2722",Basis(Vector3.RIGHT,.351))
	for j in 29:
		f.tube(tubes,Vector3(6.093+.159*j,1.78,-.892),.063,.69,"603222" if j%3 else "512c24",0.,1.922)
	f.tube(tubes,Vector3(8.32,1.601,-.562),.044,4.595,"482c26",PI*.5)
	f.piece(Vector3(6.118,.174,-.662),Vector3(.127,1.945,.277),"3f4047")
	f.piece(Vector3(11.892,.625,-.738),Vector3(.34,1.28,.272),"636266")
	for j in 8:
		f.piece(Vector3(11.893,.07+.152*j,-.592),Vector3(.354,.134,.048),"272e40" if j%2 else "333b4a")
	f.tube(tubes,Vector3(10.746,.005,-.614),.014,.123,"878993",0.,PI*.5)
	f.tube(tubes,Vector3(10.746,.005,-.551),.011,.005,"16171e",0.,PI*.5)
	# 사진의 고리 손잡이는 담 끝에서 천천히 꺾인 다음 아래로 길게 기운다.
	for j in 10:
		var a := rail_point(j/10.)
		var b := rail_point((j+1)/10.)
		f.span(a,b,.028,.028,"93a5c6")
		f.span(a-Vector3.UP*.734,b-Vector3.UP*.734,.028,.029,"757c87")
		f.piece(a-Vector3.UP*.37,Vector3(.017,.786,.021),"7d8491")
		for side: float in [-1.,1.]:
			var prev := a.lerp(b,.5)-Vector3.UP*.37
			for k in range(1,23):
				var turn := k*.288
				var r := .146-.0047*k
				var pt := a.lerp(b,.5)+Vector3(side*r*sin(turn),side*1.30*(.146-r*cos(turn))-.37-side*r*sin(turn)*.44,-.003)
				if k==6:
					var post := b if side>0. else a
					f.span(pt,Vector3(post.x,pt.y,post.z),.013,.013,"687992")
				f.span(prev,pt,.013,.013,"8d9db7")
				prev = pt
		for side: float in [-1.,1.]:
			var anchor := a.lerp(b,.5)+Vector3(-.041*side,-.37+.031*side,.0)
			var last := a.lerp(b,.5)-Vector3.UP*.37
			for k in range(1,13):
				var angle := k*.386
				var pt := anchor+Vector3(.05*side*cos(angle),side*.064*sin(angle),.0)
				f.span(last,pt,.011,.011,"8d9db7")
				last = pt
	f.piece(rail_point(1.)-Vector3.UP*.37,Vector3(.042,.776,.042),"797d86")
	# 난간 쪽 전선 지주와 도로를 따라 처지는 전선
	# 아래 길을 침범하지 않도록 계단참의 남쪽 가장자리에 세운다.
	var pole := Vector3(16.34,-.64,.687)
	f.tube(tubes,pole,.047,6.36,"525159")
	for y: float in [1.09,1.34,1.91,2.33]:
		f.tube(tubes,Vector3(pole.x,y,pole.z),.058,.053,"36393c")
	for y: float in [1.09,1.34,1.91]:
		f.piece(Vector3(pole.x,y,pole.z),Vector3(.062,.042,.588),"4d4945")
		for dz: float in [-.217,.217]:
			f.tube(tubes,Vector3(pole.x,y+.05,pole.z+dz),.03,.068,"45414a")
	for height: float in [3.47,3.16]:
		f.piece(Vector3(7.02,height,-.333),Vector3(.046,.045,1.504),"454347")
		f.span(Vector3(7.02,height-.263,-.78),Vector3(7.02,height,.231),.033,.033,"454347")
	for k in 7:
		var end_y := float([2.536,2.536,2.0,2.0,1.43,1.43,1.18][k])
		var a := Vector3(7.02,float([3.67,3.81,3.47,3.47,3.16,3.16,3.16][k]),float([-.78,-.78,-.992,.334,-.992,-.124,.334][k]))
		var b := Vector3(pole.x,end_y,pole.z+(0. if k<2 else -.217 if k in [2,4] else .217))
		for j in 8:
			var t := j/8.
			var u := (j+1)/8.
			var width := .018 if k==1 else .012
			f.span(a.lerp(b,t)-Vector3.UP*.23*sin(t*PI),a.lerp(b,u)-Vector3.UP*.23*sin(u*PI),width,width,"272730")
	f.finish_tubes(tubes)


func rail_point(t: float) -> Vector3:
	return Vector3(12.056+3.254*t,1.274-2.107*t+.018*sin(t*TAU),-.568+.095*t)

func ring_bank(f: HareStructure,stone: Texture2D) -> void:
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 209
	for j in 24:
		var a := rail_point(j/24.)-Vector3.UP*.798
		var b := rail_point((j+1)/24.)-Vector3.UP*.798
		f.span(a,b,.152,.071,"514d4a")
		var low := -2.14
		var top := (a.y+b.y)*.5
		f.piece(Vector3((a.x+b.x)*.5,(top+low)*.5,a.z-.072),Vector3(.139,top-low+.036,.118),"4c4643")
	for row in 7:
		var x := 11.922
		while x<15.30:
			var right := minf(15.31,x+rng.randf_range(.348,.64))
			if 15.31-right<.166:
				right = 15.31
			var a := rail_point(clampf((x-12.056)/3.254,0.,1.))
			var b := rail_point((right-12.056)/3.254)
			a.x = x
			a.y -= .83+row*.36
			b.y -= .83+row*.36
			var tint := Color("5b5354").lerp(Color("918376"),rng.randf())
			var ring := PackedVector3Array([a+Vector3(.015,-.06,0),a+Vector3(.028,-.313,0),a.lerp(b,.45)-Vector3.UP*.352,b+Vector3(-.016,-.345,0),b+Vector3(-.007,-.076,0),b+Vector3(-.06,-.004,0),a+Vector3(.097,-.01,0)])
			var mid := (a+b)*.5+Vector3(0,-.178,.043)
			for k in ring.size():
				for pt: Vector3 in [mid,ring[(k+1)%ring.size()],ring[k]]:
					face.set_color(tint if pt==mid else tint.darkened(.28))
					face.set_uv(Vector2(pt.x,pt.y))
					face.add_vertex(pt)
			x = right
	face.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = stone
	mat.albedo_color = Color("a0a1a4")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bank := MeshInstance3D.new()
	bank.mesh = face.commit()
	bank.material_override = mat
	f.add_child(bank)
	f.piece(Vector3(11.957,-.81,-.786),Vector3(.198,1.734,.209),"4a4642")
	f.piece(Vector3(16.554,-.759,-.866),Vector3(.644,2.83,.367),"4b443f")
	for j in 12:
		var x := 16.21+.058*sin(j*4.)
		f.piece(Vector3(x+.184,.53-.231*j,-.672),Vector3(.359,.222,.058),"443b39" if j%2 else "383438")
		f.piece(Vector3(x+.504,.53-.231*j,-.672),Vector3(.257,.224,.063),"393335" if j%3 else "433b35")
	for j in 3:
		f.piece(Vector3(16.554,.737+.195*j,-.866),Vector3(.64,.188,.36),"59585e")
	f.piece(Vector3(16.554,1.238,-.866),Vector3(.66,.063,.387),"343437")


# N209 너머의 얕은 맞배지붕. 난간과 뒤 집 사이에 보이는 부분만 채운다.
func east_gable(f: HareStructure) -> void:
	var base := Vector3(17.43,-.78,2.383)
	f.piece(base,Vector3(1.468,2.161,1.876),"764636")
	for side: float in [-1.,1.]:
		var axes := Basis(Vector3.RIGHT,.39*side)
		f.piece(base+Vector3(0,1.307,.52*side),Vector3(1.753,.096,1.177),"202636",axes)
		for j in 6:
			f.piece(base+Vector3(0,1.238-j*.032,(.078+.155*j)*side),Vector3(1.47,.386-.061*j,.158),"3e3834")
	f.piece(base+Vector3(0,1.58,0),Vector3(1.831,.081,.119),"1c2433")
	for z: float in [-.864,.467,.882]:
		f.piece(base+Vector3(-.754,.36,z),Vector3(.059,1.52,.049),"322722")
	f.piece(base+Vector3(-.763,.389,-.176),Vector3(.047,1.18,1.151),"423939")
	for j in 21:
		f.piece(base+Vector3(-.792,-.106+j*.05,-.176),Vector3(.022,.044,1.126),"545153" if j%2 else "4f4949")
	f.piece(base+Vector3(-.806,.407,-.166),Vector3(.052,1.12,.036),"2d292a")
	for j in 8:
		f.piece(base+Vector3(-.763,.066+j*.139,.668),Vector3(.031,.133,.329),["69463b","795548","734339","563e37"][j%4])
	for j in 12:
		f.piece(base+Vector3(.33-j*.092,.235,-.946),Vector3(.082,1.728,.03),"49312c" if j%3 else "58382e")
	f.piece(base+Vector3(-.876,1.022,-.145),Vector3(.368,.049,1.384),"742e25",Basis(Vector3.BACK,.298))
	f.piece(base+Vector3(-1.048,.947,-.145),Vector3(.037,.099,1.384),"502021")

const STAIR_TOP := 11.99
const STAIR_FOOT := 15.31
const BASE := 16.49
const RISE := .152
const COUNT := 15
const RUN := (STAIR_FOOT-STAIR_TOP)/(COUNT-1)

static func stair_route() -> PackedVector3Array:
	var line := PackedVector3Array()
	for pt: Vector2 in [Vector2(14.,0.),Vector2(15.819,0.),Vector2(15.819,-.811),Vector2(15.38,-.92),Vector2(14.,-1.01),Vector2(11.57,-1.052)]:
		line.append(PATH[9]+AXIS*pt.x+OUT*pt.y)
	return line

static func stair_level(u: float) -> float:
	return BASE+RISE*clampi(1+floori((STAIR_FOOT-u)/RUN),0,COUNT)

func garden_steps(f: HareStructure,stone: Texture2D) -> void:
	# 아래 참은 옆 골목과 이어지고 꼭대기는 대문 앞에서 멈춘다.
	f.piece(Vector3(15.87,-1.934,-1.045),Vector3(1.124,.248,.659),"484449")
	for j in COUNT:
		var edge := STAIR_FOOT-j*RUN
		var height := BASE-PATH[9].y+(j+1)*RISE
		var depth := RUN if j<COUNT-1 else .986
		var cx := edge-depth*.5
		var h := height+1.96
		# 윗참과 문틀을 물려 골목 쪽 석축과 상단 블록을 드러낸다.
		var inset := .094 if j==COUNT-1 else 0.
		f.piece(Vector3(cx,height-h*.5,-1.043-inset),Vector3(depth+.001,h,.976-inset*2.),"393435" if j%3 else "3f393a")
		f.piece(Vector3(cx+.006,height-.019,-1.043-inset),Vector3(depth+.012,.038,.967-inset*2.),["5a5250","56504d","625b58","544e49"][j%4])
		f.piece(Vector3(edge+.013,height-.032,-1.046-inset),Vector3(.018,.029,.96-inset*2.),"494342",Basis(Vector3.BACK,-.31))
	# 윗참의 목문과 짧은 처마.
	f.piece(Vector3(11.1,1.432,-1.25),Vector3(.14,2.02,1.04),"211a17")
	for k in 15:
		f.piece(Vector3(11.183,1.41,-1.71+.066*k),Vector3(.034,1.89,.063),"382523" if k%3 else "2a1d19")
	f.piece(Vector3(11.255,2.484,-1.17),Vector3(.811,.103,1.51),"241e20",Basis(Vector3.BACK,-.18))
	f.span(Vector3(12.267,1.165,-1.78),Vector3(12.104,2.34,-1.67),.131,.113,"322b28")
	f.span(Vector3(12.104,2.34,-1.67),Vector3(11.66,3.165,-1.69),.101,.088,"322b28")
	f.span(Vector3(12.087,2.294,-1.67),Vector3(12.641,2.86,-1.657),.079,.065,"322b28")
	for i in 146:
		var phase := i*2.4
		var d := sqrt(float(i%73)/73.)
		var pt := Vector3(11.66,3.165,-1.69) if i<73 else Vector3(12.641,2.86,-1.657)
		f.piece(pt+Vector3(.652*d*cos(phase),.165*sin(i*.81)-.186*d,.312*d*sin(phase)),Vector3(.125,.071,.138),["243120","304126","26361e","424e26"][i%4],Basis(Vector3.UP,phase)*Basis(Vector3.RIGHT,.68*sin(phase)))
	f.piece(Vector3(11.628,2.369,-1.17),Vector3(.052,.089,1.5),"372421")
	back_bank(f,stone)
	f.piece(Vector3(12.72,.966,-1.49),Vector3(.302,.127,.037),"15171e")
	f.piece(Vector3(12.72,.962,-1.465),Vector3(.265,.084,.017),"544844")
	f.piece(Vector3(12.72,.958,-1.451),Vector3(.216,.021,.015),"201e22")
	# 계단 틈은 발이 닿지 않는 가장자리만 남긴다.
	for j: int in [1,3,4,7,11,13]:
		var x := STAIR_FOOT-j*RUN-.029
		var z := -1.414+maxf(0.,x-14.61)*.278
		for blade in 9:
			var lean := sin(j*13.+blade*1.7)
			f.piece(Vector3(x+.052*lean,BASE-PATH[9].y+(j+1)*RISE+.018,z+.037*cos(blade)),Vector3(.012,.073,.016),"364126" if blade%2 else "48512c",Basis(Vector3.BACK,lean*.89))
	# 계단 끝 모서리의 돌쌓기는 윗담과 직각으로 꺾인다.
	for row in 10:
		for j in 2:
			var x := 16.214-sin(row*8.+j)*.008
			f.piece(Vector3(x,-1.765+row*.248,-.96+.182*j),Vector3(.045,.236,.175),["49423e","413834","393636"][(j+row)%3])
	for row in 3:
		f.piece(Vector3(16.212,.737+.195*row,-.865),Vector3(.041,.18,.365),"35363c")


func back_bank(f: HareStructure,stone: Texture2D) -> void:
	# 목욕탕 외벽을 따라 계단 아래로 갈수록 조금씩 좁아진다.
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 208
	for part in 2:
		var x0 := 11.02 if part==0 else 14.61
		var x1 := 14.61 if part==0 else 16.35
		var z0 := -1.53
		var z1 := -1.53 if part==0 else -1.046
		var left := Vector3(x0,0,z0)
		var right := Vector3(x1,0,z1)
		f.span(left+Vector3(0,-.733,-.119),right+Vector3(0,-.733,-.119),.218,2.554,"514a42")
		for row in 4:
			var a := left+Vector3(0,.634+row*.188,-.074)
			var b := right+Vector3(0,.634+row*.188,-.074)
			f.span(a,b,.156,.191,"29292d")
			var count := 9 if part==0 else 4
			for j in count+1:
				var start := maxf(0.,(j-.5*(row%2))/count)
				var end := minf(1.,(j+1.-.5*(row%2))/count)
				if end>start:
					f.span(a.lerp(b,start)+Vector3(0,0,.075),a.lerp(b,end-.036/count)+Vector3(0,0,.075),.031,.182,["333740","424750","40434b"][rng.randi_range(0,2)])
		f.span(left+Vector3(0,1.322,-.07),right+Vector3(0,1.322,-.07),.214,.071,"383736")
	# 마름모 돌을 엇갈려 쌓고 줄눈에 모르타르를 보인다.
	for row in 12:
		for col in 10:
			var x := 10.96+.586*col+.293*(row%2)
			var y := .49-row*.282
			if x>16.5 or y<stair_level(x+.36)-18.69:
				continue
			x += rng.randf_range(-.022,.022)
			y += rng.randf_range(-.021,.021)
			var mid := Vector3(x,y,.053+rng.randf_range(0.,.034))
			var rim := PackedVector3Array([Vector3(x-.278,y,.019),Vector3(x-.016,y+.274,.02),Vector3(x+.048,y+.229,.003),Vector3(x+.279,y,.01),Vector3(x+.014,y-.269,.02),Vector3(x-.11,y-.17,.021)])
			var tint := Color("312828").lerp(Color("5b5053"),rng.randf())
			for k in rim.size():
				for pt: Vector3 in [mid,rim[k],rim[(k+1)%rim.size()]]:
					pt.y = minf(.533,pt.y)
					pt.x = clampf(pt.x,11.02,16.35)
					pt.z += -1.53+maxf(0.,pt.x-14.61)*.278
					face.set_color(tint.darkened(.19 if k>2 else 0.))
					face.set_uv(Vector2(pt.x,pt.y)*.87)
					face.add_vertex(pt)
	face.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = stone
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = face.commit()
	node.material_override = mat
	f.add_child(node)

# N200·201. 끝의 횡경사는 도로와 맞추고 입구는 계단참에 수평으로 붙인다.
func east_exit(f: HareStructure,stone: Texture2D,asphalt: Material) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := [-.78,-.491,.259,.53,.804]
	for i in 20:
		for j in 4:
			for k: int in [0,2,1,1,2,3]:
				var u := lerpf(TURN-.012,JOIN,(i+(k>>1))/20.)
				var v: float = cuts[j+k%2]
				mesh.set_color(Color(["464348","46434c","aba59e","494848"][j]))
				mesh.set_uv(Vector2(u,v)*.62)
				mesh.add_vertex(Vector3(u,exit_height(u,v)-18.30,v))
	mesh.generate_normals()
	var paving := MeshInstance3D.new()
	paving.mesh = mesh.commit()
	paving.material_override = asphalt
	f.add_child(paving)
	exit_bank(f,stone)
	red_siding(f)
	var turn := HareStructure.new()
	turn.name = "LowerBathTurn"
	f.add_child(turn)
	lower_turn(turn,stone)
	turn.finish_parts()

func exit_bank(f: HareStructure,stone: Texture2D) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 200
	# 이웃 돌이 꼭짓점을 공유하고 가장자리만 안으로 깎인다.
	f.piece(Vector3(17.76,-2.852,-.896),Vector3(1.998,3.136,.592),"211e21")
	var joints := {}
	for row in range(-4,17):
		for j in range(-1,14):
			if (row+j)%2==0:
				joints[Vector2i(j,row)] = Vector3(16.75+j*.17+rng.randf_range(-.026,.026),-.973-row*.16+rng.randf_range(-.022,.022),-.567)
	for row in range(-3,16):
		for j in 13:
			if (row+j)%2==0:
				continue
			var center := Vector2i(j,row)
			var rim := PackedVector3Array()
			var mid := Vector3.ZERO
			for d: Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
				var pt: Vector3 = joints[center+d]
				pt.x = clampf(pt.x,16.746,18.752)
				pt.y = minf(pt.y,-.612-.181*(pt.x-16.764))
				rim.append(pt)
				mid += pt*.25
			if mid.y>-.6-.181*(mid.x-16.764):
				continue
			var tint := Color("13121b").lerp(Color("37313e"),rng.randf())
			mid.z += rng.randf_range(.018,.038)
			# 깨진 돌 모서리마다 깎인 길이와 깊이가 다르다.
			var face := PackedVector3Array()
			var edge := PackedVector3Array()
			for k in 4:
				var here := rim[k]
				var inset := rng.randf_range(.032,.075)
				var chip := rng.randf_range(.035,.21)
				for next: int in [(k+3)%4,(k+1)%4]:
					var cut := here.lerp(rim[next],chip*rng.randf_range(.46,1.))
					var outer := cut.lerp(mid,inset)
					outer.z = mid.z-rng.randf_range(.001,.014)
					face.append(outer)
					edge.append(here.lerp(rim[next],.008))
			for k in 8:
				var left := edge[k]
				var right := edge[(k+1)%8]
				var a := face[k]
				var b := face[(k+1)%8]
				for pt: Vector3 in [mid,a,b,a,left,right,a,right,b]:
					mesh.set_color(tint.darkened(.56 if pt.z<-.562 else .02*k))
					mesh.set_uv(Vector2(pt.x,pt.y)*.93)
					mesh.add_vertex(pt)
	mesh.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = stone
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bank := MeshInstance3D.new()
	bank.mesh = mesh.commit()
	bank.material_override = mat
	f.add_child(bank)
	# 덮개를 돌 모서리에 걸치고 고정끈 사이로 조금씩 처지게 한다.
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folds := PackedVector2Array([Vector2(-1.16,.08),Vector2(-.783,.079),Vector2(-.581,.02),Vector2(-.48,-.051),Vector2(-.503,-.159),Vector2(-.519,-.215)])
	for j in 126:
		for row in folds.size()-1:
			for k: int in [0,2,1,1,2,3]:
				var t := (j+(k>>1))/126.
				var x := 16.757+t*2.064
				var r := row+k%2
				var wave := .005*sin(t*94.+r*.504)+.003*sin(t*187.)+.002*cos(t*258.+r)
				var y := -.57-.37*t+.018*sin(t*8.)+wave
				var a := folds[r]
				var p := Vector3(x,y+a.y+.009*sin(38.*t)*r/5.,a.x+wave+.012*sin(t*24.)*r/5.+.018*exp(-pow((t-.167)*23.,2.)))
				cloth.set_color(Color("021335").lerp(Color("063576"),.46+.24*cos(t*73.+r)+.13*sin(t*351.-r*1.4)))
				cloth.add_vertex(p)
	cloth.generate_normals()
	var cover := StandardMaterial3D.new()
	cover.vertex_color_use_as_albedo = true
	cover.cull_mode = BaseMaterial3D.CULL_DISABLED
	cover.roughness = .86
	cover.metallic_specular = .16
	var tarp := MeshInstance3D.new()
	tarp.mesh = cloth.commit()
	tarp.material_override = cover
	f.add_child(tarp)
	# 골목 반대편에서도 덮개와 돌담의 마구리가 보인다.
	for row in 10:
		for j in 2:
			var z := -.721-j*.289
			var axes := Basis(Vector3.RIGHT,.05*sin(row+j))
			f.piece(Vector3(18.772,-1.123-row*.247,z),Vector3(.058,.234,.276),["3d3632","443c38","37353a"][(row+j)%3],axes)
	for j in 8:
		f.piece(Vector3(18.811,-1.031+.009*sin(j*1.42),-.527-j*.079),Vector3(.059,.246,.083),"073258",Basis(Vector3.BACK,.012*sin(j)))

	for j in 26:
		var t := (j+.5)/26.
		var x := 16.757+t*2.064
		var y := -.57-.37*t+.018*sin(t*8.)
		f.piece(Vector3(x,y-.441,-.879),Vector3(.084,.889,.558),"474139")
		for blade in 25:
			var lean := rng.randf_range(-.91,.91)
			var h := rng.randf_range(.082,.262)
			f.piece(Vector3(x+.063*sin(blade),y+.041+h*.32,-.875+.194*cos(j*3.+blade)),Vector3(.004,h,.005),["525629","374522","505334","333920"][blade%4],Basis(Vector3.RIGHT,lean)*Basis(Vector3.BACK,sin(blade)*.63))
	for t: float in [.18,.82]:
		var x := 16.757+t*2.064
		var y := -.57-.37*t+.018*sin(t*8.)
		var knot := Vector3(x+.037,y-.022,-.442)
		var anchor := Vector3(x+.012,y+.037,-.561)
		f.span(Vector3(x,y+.064,-.607),anchor,.003,.003,"633729")
		f.span(anchor,knot,.003,.003,"633729")
		f.span(knot,Vector3(x+.074,y-.146,-.433),.003,.003,"633729")
		f.span(Vector3(x+.074,y-.146,-.433),Vector3(x+.227,y-.673,-.552),.003,.003,"623d30")

func red_siding(f: HareStructure) -> void:
	# 골목이 낮아져도 창과 처마는 같은 높이로 이어진다.
	f.piece(Vector3(17.693,-2.978,1.075),Vector3(2.316,3.11,.875),"5f2923")
	f.piece(Vector3(17.693,-.59,1.556),Vector3(2.307,1.863,.547),"514846")
	f.piece(Vector3(17.693,.539,1.5),Vector3(2.503,.126,.948),"272425")
	var sheet := StandardMaterial3D.new()
	var local := "res://assets/fab/RustyCorrugated/T_teckfepq_1k_B.png"
	var fallback := "res://assets/textures/cc0/CorrugatedSteel005/CorrugatedSteel005_1K-JPG_Color.jpg"
	if FileAccess.file_exists(local):
		sheet.albedo_texture = HarePictures.file(ProjectSettings.globalize_path(local))
	if not sheet.albedo_texture:
		sheet.albedo_texture = HarePictures.file(ProjectSettings.globalize_path(fallback))
	sheet.albedo_color = Color("ed7854")
	sheet.roughness = .85
	sheet.uv1_scale = Vector3(1.32,1.26,1.)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.312,2.412)
	plane.material = sheet
	var metal := MeshInstance3D.new()
	metal.mesh = plane
	metal.transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(17.69,-2.647,.629))
	f.add_child(metal)
	for i in 12:
		var x := 16.528+i*.194
		var y := exit_height(x,.545)-18.30
		f.piece(Vector3(x+.097,y+.072,.601),Vector3(.229,.359,.047),"273946",Basis(Vector3.BACK,-.45))
		var height := -1.454-y
		f.piece(Vector3(x,y+height*.5,.615),Vector3(.013,height,.018),"5e241b")
	# 물결 기와. 처마 끝으로 한 줄씩 내려오면서 아래 줄의 윗면을 덮는다.
	var tubes := {}
	var tilt := Basis(Vector3.RIGHT,-.427)
	var eave := Vector3(17.677,-1.273,.953)
	f.piece(eave,Vector3(2.474,.064,.882),"251f21",tilt)
	for row in 6:
		for col in 19:
			var p := eave+tilt*Vector3((col-9)*.128,.044,-.356+row*.142)
			var tint: String = ["363133","302d2e","413a38","2e292b"][(row+col*3)%4]
			f.piece(p,Vector3(.133,.027,.151),tint,Basis(Vector3.RIGHT,-.36))
			f.tube(tubes,p+Vector3(.057,.013,0),.028,.154,tint,0.,PI*.5-.427)
	f.finish_tubes(tubes,8)
	for x: float in [16.603,17.33,17.678,18.799]:
		f.piece(Vector3(x,-.355,1.231),Vector3(.045,1.69,.058),"2a2020")
	for j in 2:
		var x := 16.959 if j==0 else 18.219
		var w := .681 if j==0 else 1.024
		f.piece(Vector3(x,-.572,1.235),Vector3(w,.936,.037),"282327")
		f.piece(Vector3(x,-.573,1.211),Vector3(w-.045,.858,.023),"57575c" if j==0 else "656f7e")
		var frame := "27232a" if j==0 else "a6aaa9"
		for side: float in [-1.,1.]:
			f.piece(Vector3(x+side*w*.481,-.57,1.189),Vector3(.023,.886,.023),frame)
			f.piece(Vector3(x,-.57+.434*side,1.189),Vector3(w,.023,.023),frame)
		f.piece(Vector3(x,-.57,1.189),Vector3(.021,.892,.019),frame)
		if j==0:
			for bar in 3:
				f.piece(Vector3(x,-.793+.22*bar,1.177),Vector3(w,.022,.025),frame)
			for fold in 32:
				f.piece(Vector3(x-.306+fold*.0198,-.562,1.194),Vector3(.014,.813,.009),"797476" if fold%4 else "64616a")
	f.piece(Vector3(18.221,-1.885,.614),Vector3(.824,.447,.059),"211b1a")
	for j in 14:
		f.piece(Vector3(17.841+j*.058,-1.885,.573),Vector3(.024,.459,.051),"3c2c26")
	f.piece(Vector3(17.553,-1.836,.603),Vector3(.193,.195,.09),"53443b")
	for j in 8:
		f.piece(Vector3(17.553,-1.909+j*.021,.551),Vector3(.147,.011,.026),"251e1c")
	f.span(Vector3(17.794,-1.56,.579),Vector3(17.794,-2.398,.579),.025,.027,"6c4737")
	f.span(Vector3(16.601,-2.398,.579),Vector3(17.797,-2.398,.579),.026,.026,"6c4737")
	# 길 아래쪽의 외벽은 처마 속까지 막고 배관을 모서리로 돌린다.
	for j in 10:
		var z := .661+j*.085
		var top := -1.28+(z-.953)*.45
		f.piece(Vector3(18.851,(top-4.07)*.5,z),Vector3(.041,top+4.07,.086),"662c26" if j%3 else "582623")
		f.piece(Vector3(16.539,(top-3.101)*.5,z),Vector3(.041,top+3.101,.086),"5c312a")
	f.piece(Vector3(18.889,-2.92,1.106),Vector3(.038,.871,.642),"301f1c")
	for i in 9:
		f.piece(Vector3(18.918,-2.92,.832+.067*i),Vector3(.034,.865,.032),"51312d")
	f.span(Vector3(18.922,-1.438,.704),Vector3(18.922,-3.397,.704),.051,.053,"472e26")
	for h: float in [-1.59,-2.412,-3.186]:
		f.piece(Vector3(18.899,h,.704),Vector3(.12,.044,.084),"453937")

# N204 모서리부터 지붕과 창은 수평으로 두고 석축만 아래 도로를 따라 높아진다.
func lower_turn(f: HareStructure,stone: Texture2D) -> void:
	# 붉은 외벽의 끝에서 함석이 어두운 갈색으로 꺾인다.
	f.piece(Vector3(19.042,-2.642,1.06),Vector3(.392,2.43,.856),"762f26")
	f.piece(Vector3(19.041,-1.414,1.073),Vector3(.476,.108,1.096),"2b2423")
	f.piece(Vector3(18.872,-2.563,.603),Vector3(.806,.028,.034),"974637")
	f.piece(Vector3(19.212,-2.025,.605),Vector3(.033,1.10,.036),"73392c")
	f.piece(Vector3(18.974,-1.916,2.841),Vector3(.648,2.39,4.39),"362825")
	for j in 59:
		f.piece(Vector3(19.311,-1.916,.686+j*.074),Vector3(.028,2.39,.026),"493632" if j%4 else "422e2a")
	for y: float in [-.733,-2.359,-3.069]:
		f.piece(Vector3(19.342,y,2.835),Vector3(.086,.058,4.446),"534443")
	f.piece(Vector3(19.045,-.659,2.84),Vector3(1.118,.106,4.613),"2f2928")
	for j in 3:
		f.piece(Vector3(19.351,-1.724,1.053+j*.476),Vector3(.044,.671,.454),"576368")
	for y: float in [-1.355,-2.085]:
		f.piece(Vector3(19.377,y,1.53),Vector3(.105,.058,1.535),"423631")
	for j in 4:
		f.piece(Vector3(19.379,-1.72,.817+j*.476),Vector3(.047,.71,.034),"443431")
	f.piece(Vector3(18.897,-4.12,2.833),Vector3(.822,2.044,4.387),"514843")
	# 맞은편 집의 회벽과 옆문. 기존 현관 쪽은 막지 않는다.
	f.piece(Vector3(21.527,-2.92,1.639),Vector3(1.139,4.866,4.53),"70727a")
	f.piece(Vector3(21.49,-.463,1.63),Vector3(1.49,.137,4.716),"353439")
	f.piece(Vector3(21.463,-1.765,-.653),Vector3(1.177,.038,.049),"b9b7b5")
	f.piece(Vector3(20.928,-1.765,1.65),Vector3(.048,.038,4.566),"b9b7b5")
	f.piece(Vector3(20.913,-2.563,-.059),Vector3(.103,1.894,.781),"262528")
	for j in 16:
		f.piece(Vector3(20.845,-3.348+j*.105,-.059),Vector3(.044,.032,.698),"38353a")
	f.piece(Vector3(20.807,-2.58,.166),Vector3(.099,.033,.148),"aaa39c")
	f.piece(Vector3(20.91,-1.985,.607),Vector3(.106,.254,.269),"363337")
	for j in 5:
		f.piece(Vector3(20.848,-2.086+j*.048,.607),Vector3(.065,.019,.284),"bcbbba",Basis(Vector3.BACK,.3))
	# 기존 처마는 돌출창 위에 그대로 두고 유리와 닿지 않게 창을 낮춘다.
	f.piece(Vector3(20.913,-3.03,2.834),Vector3(.19,4.59,2.16),"70727a")
	f.piece(Vector3(20.798,-2.941,2.537),Vector3(.087,.65,1.288),"242328")
	for j in 2:
		f.piece(Vector3(20.749,-2.943,2.238+j*.603),Vector3(.026,.578,.557),"596774")
	f.piece(Vector3(20.722,-2.578,2.537),Vector3(.247,.047,1.417),"343435")
	f.piece(Vector3(20.728,-3.288,2.545),Vector3(.171,.047,1.352),"36363b")
	f.piece(Vector3(20.761,-1.765,2.788),Vector3(.044,.038,2.16),"a9a8ab")
	# 돌담을 한 번 접어 길모퉁이까지 돌린다.
	f.piece(Vector3(18.999,-2.17,-.95),Vector3(.562,3.212,.806),"3e3734")
	# 한 돌의 앞면과 돌아간 면이 모서리에서 같은 꼭짓점을 공유한다.
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 203
	var top := -.619
	for row in 10:
		var low := top-rng.randf_range(.287,.377)
		var joint := rng.randf_range(18.928,19.089)
		var corner := Vector3(19.287,0,-.54)
		var split := Vector3(corner.x,0,rng.randf_range(-1.154,-.849))
		var tint := Color("302e34").lerp(Color("514c4b"),rng.randf())
		corner_stone(bank,Vector3(18.744,0,corner.z),Vector3(joint-.012,0,corner.z),top,low,tint.darkened(.2),rng)
		corner_stone(bank,Vector3(joint,0,corner.z),corner,top,low,tint,rng)
		corner_stone(bank,corner,split,top,low,tint,rng)
		corner_stone(bank,split-Vector3.BACK*.011,Vector3(corner.x,0,-1.37),top,low,tint.lightened(.08),rng)
		top = low
	bank.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = stone
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var end_wall := MeshInstance3D.new()
	end_wall.mesh = bank.commit()
	end_wall.material_override = mat
	f.add_child(end_wall)
	f.piece(Vector3(18.992,-.604,-.945),Vector3(.654,.151,.873),"28677c",Basis(Vector3.BACK,.042))
	# 짧은 석축 위의 사선 손잡이는 좁은 길로 벌어지지 않게 붙인다.
	for row in 6:
		for i in 11:
			var z := .842+i*.394+.156*(row%2)
			var y := -3.23-row*.264
			if y> -3.59-.35*z:
				f.piece(Vector3(19.325,y,z),Vector3(.049,.249,.38),["524940","64564a","554f4b"][(i+row*2)%3])
	for i in 4:
		var z := 1.785+i*1.02
		f.piece(Vector3(19.435,-3.041-.356*z,z),Vector3(.036,.86,.039),"292427")
	f.span(Vector3(19.435,-3.217,1.692),Vector3(19.435,-4.39,4.989),.046,.046,"332b2c")
	var tubes := {}
	f.tube(tubes,Vector3(20.556,-.312,-.29),.119,6.16,"646873")
	for h: float in [-3.056,-2.913,-1.591,-.137,1.693,2.492]:
		f.tube(tubes,Vector3(20.556,h,-.29),.128,.048,"383b45")
	f.tube(tubes,Vector3(20.556,-2.984,-.29),.122,.116,"885439")
	f.tube(tubes,Vector3(20.439,-.164,-.336),.013,3.825,"272530")
	f.tube(tubes,Vector3(20.953,-1.995,-.639),.031,2.98,"989897")
	f.finish_tubes(tubes,12)
	f.span(Vector3(20.556,1.693,-.29),Vector3(20.95,-.722,2.83),.015,.015,"24232a")
	f.span(Vector3(20.556,2.492,-.29),Vector3(19.029,-.538,2.004),.013,.013,"29272a")

func corner_stone(mesh: SurfaceTool,a: Vector3,b: Vector3,top: float,low: float,tint: Color,rng: RandomNumberGenerator) -> void:
	var normal := a.direction_to(b).cross(Vector3.UP)
	var mid := a.lerp(b,rng.randf_range(.38,.63))+Vector3.UP*(top+low)*.5+normal*rng.randf_range(.008,.024)
	var rim := [a+Vector3.UP*(top-.006),a+Vector3.UP*(low+.005),
			a.lerp(b,.31)+Vector3.UP*(low+.012)+normal*.016,b+Vector3.UP*(low+.005),
			b+Vector3.UP*(top-.006),a.lerp(b,.64)+Vector3.UP*(top-.015)+normal*.011]
	for k in rim.size():
		for pt: Vector3 in [mid,rim[(k+1)%rim.size()],rim[k]]:
			mesh.set_color(tint if pt==mid else tint.darkened(.28))
			mesh.set_uv(Vector2(pt.x-pt.z,pt.y)*1.31)
			mesh.add_vertex(pt)
