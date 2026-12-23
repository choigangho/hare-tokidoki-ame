extends "res://world/buildings/Structure.gd"
## 목욕탕 뒤 비탈길. 앞 굽이에서 굴뚝 뒤까지는 사진이 없는 연결부다.
const PATH := [
	Vector3(171.30,20.78,-112.6),Vector3(171.49,20.75,-111.5),
	Vector3(173.82,20.04,-106.21),Vector3(175.43,19.61,-100.06),
	Vector3(176.04,19.52,-99.62),Vector3(179.84,19.04,-99.98),
	Vector3(181.12,18.94,-100.48),Vector3(180.64,18.76,-104.91),
	Vector3(181.06,18.63,-105.39),Vector3(184.,18.30,-106.34),
	Vector3(190.96,17.48,-108.59),Vector3(192.05,17.21,-109.27),
	Vector3(192.65,16.94,-110.44),Vector3(193.68,16.71,-111.11),
	Vector3(196.82,16.53,-111.25),Vector3(199.86,16.46,-111.28)]
const END_CLEARANCE := .26
const AXIS := Vector3(.95152,0,-.30759)
const OUT := Vector3(.30759,0,.95152)

static func centerline() -> PackedVector3Array:
	var line := PackedVector3Array(PATH)
	line.insert(0,Vector3(171.3,20.74,-113.06))
	line[-1] = PATH[-1].move_toward(PATH[-2],.58)
	return line

static func edges_hold(walker: HareWalk) -> bool:
	for edge: Vector2 in [Vector2(.1,-.67),Vector2(3.72,-.47),Vector2(2.65,.5)]:
		var p: Vector3 = PATH[9]+AXIS*edge.x+OUT*edge.y
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] N214 담·전봇대·수레·난간 경계 확인 "+str(p))
			return false
	var end: Vector3 = PATH[-1]
	if is_finite(walker.height_at(Vector2(end.x,end.z))):
		push_error("[town] 목욕탕 동쪽 끝 난간 통과")
		return false
	return true

static func floor_at(p: Vector2) -> float:
	# 전봇대와 손수레가 양쪽에서 좁히는 부분.
	var delta3 := Vector3(p.x,0.,p.y)-PATH[9]
	var u := delta3.dot(AXIS)
	var v := delta3.dot(OUT)
	if p.x>PATH[-1].x-END_CLEARANCE or Vector2(u-3.72,v+.47).length()<.31 or (u>1.62 and u<3.63 and v>.36):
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
			for k in 4:
				deck.set_color(Color(["49484a","817e79","504e4c","736f67"][k]))
				for pt: Vector3 in [last[k],row[k],last[k+1],row[k],row[k+1],last[k+1]]:
					deck.set_uv(Vector2(pt.x,pt.z)*.62)
					deck.add_vertex(pt)
			for k: int in [0,4]:
				span(last[k]-Vector3.UP*1.72,row[k]-Vector3.UP*1.72,.11,3.46,"6c675f")
			if i==10:
				for level: float in [.31,.63,.95]:
					span(PATH[9]+AXIS*7.23+OUT*.69+Vector3.UP*(level-.81),row[4]+Vector3.UP*level,.046,.046,"c9c6bf")
			if i>10:
				east_segment(last,row,i==PATH.size()-1)
			if i>=3 and i<=8:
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
	finish_parts()
	var front := preload("res://world/buildings/Structure.gd").new()
	add_child(front)
	front.transform = Transform3D(Basis(AXIS,Vector3.UP,OUT),PATH[9])
	rock_wall(front,preload("res://world/districts/west/LookoutBank.gd").stair_grain(grain))
	shed(front)
	works(front)
	yard_greens(front)
	front.finish_parts()

# 담과 난간을 같은 포장 단면에 붙여 굽이에서도 서로 벌어지지 않게 한다.
func east_segment(last: Array[Vector3],row: Array[Vector3],end: bool) -> void:
	var a := last[4]
	var b := row[4]
	var count := ceili(a.distance_to(b)/1.46)
	for j in count:
		var at := a.lerp(b,float(j)/count)
		piece(at+Vector3.UP*.44,Vector3(.052,.96,.052),"c5c5bf")
	for level: float in [.31,.62,.93]:
		span(a+Vector3.UP*level,b+Vector3.UP*level,.046,.046,"c9c6bf")
		if end:
			span(row[0]+Vector3.UP*level,b+Vector3.UP*level,.05,.05,"c9c6bf")
	if end:
		for pt: Vector3 in [row[0],b]:
			piece(pt+Vector3.UP*.446,Vector3(.065,.99,.065),"b2b4af")
	var left := last[0]
	var right := row[0]
	var axis := left.direction_to(right)
	var turn := Basis.looking_at(axis)
	var blocks := ceili(left.distance_to(right)/.45)
	var width := left.distance_to(right)/blocks
	span(left+Vector3.UP*.68,right+Vector3.UP*.68,.23,1.73,"56504c")
	for i in blocks:
		var base := left.lerp(right,(i+.5)/blocks)
		for j in 3:
			piece(base+Vector3.UP*(1.55+j*.186),Vector3(.196,.178,width-.009),"73716d" if (i+j)%3 else "7e7b74",turn)
	span(left+Vector3.UP*2.08,right+Vector3.UP*2.08,.26,.08,"8d8981")

func rock_wall(f: HareStructure,grain: Texture2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 214
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var edge: Array[Vector3] = []
		for j in 2:
			var x := -3.39+(i+j)*.17
			var top := clampf(1.84+(x+2.06)*.33,1.16,2.57)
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
		if i<=21:
			var foot := edge[1]+Vector3.BACK*.064
			for level: float in [.59,1.03]:
				f.span(foot+Vector3.UP*level,edge[3]+Vector3.UP*level+Vector3.BACK*.064,.045,.044,"d0d5d1")
			if i%2==0:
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
	var tiles := {}
	for side: float in [-1.,1.]:
		var turn := Basis(Vector3.RIGHT,side*.55)
		for j in 6:
			var z := side*(j+.5)*.243
			var y := 2.54-.62*absf(z)+.021*sin(j*1.8)
			f.piece(Vector3(-1.36,y,2.+z),Vector3(5.79,.047,.301),"573731",turn)
			for k in 31:
				f.piece(Vector3(-4.17+k*.187,y+.038,2.+z),Vector3(.169,.041,.31),["51323d","543439","5d4046"][(k*j+2*j+k*k)%3],turn)
				f.tube(tiles,Vector3(-4.254+k*.187,y+.058,2.+z),.042,.317,"57393b",0.,PI*.5+side*.55)
				f.piece(Vector3(-4.17+k*.187,y-.031,2.+z+side*.132),Vector3(.17,.028,.033),"492d2e",turn)
	f.finish_tubes(tiles,8)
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
	# 두 끝은 옹벽에 고정한 보조 기둥에서 받는다.
	f.tube(tubes,Vector3(-3.1,2.65,-.72),.052,5.19,"514644")
	f.tube(tubes,Vector3(7.02,1.63,-.78),.047,4.6,"625c51")
	for y: float in [4.38,4.52]:
		f.span(Vector3(-3.1,y+.65,-.72),Vector3(3.72,y,-.47),.012,.012,"302d2a")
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
	f.piece(Vector3(3.01,.307,1.24),Vector3(.31,.394,.42),"2c9381")
	# 공사장 옆 난간을 다음 굽이 첫 지주까지 잇는다.
	for x: float in [5.03,6.12,7.21]:
		f.tube(tubes,Vector3(x,.46-x*.112,.69),.027,1.04,"c9c6bf")
	for y: float in [.31,.63,.95]:
		f.span(Vector3(5.,y-.56,.69),Vector3(7.23,y-.81,.69),.046,.046,"c9c6bf")
	for z: float in [.85,1.54]:
		f.piece(Vector3(2.63,.259,z),Vector3(1.2,.029,.037),"c1be9b")
		for x: float in [2.1,2.43,2.84,3.17]:
			f.piece(Vector3(x,.162,z-.028),Vector3(.022,.196,.03),"4a796f")
	f.piece(Vector3(3.012,.536,1.237),Vector3(.348,.044,.451),"468b7e")
	for j in 6:
		f.piece(Vector3(2.846,.238+j*.031,1.26),Vector3(.024,.014,.231),"29565a")
	f.finish_tubes(tubes)

# N213. 배면의 목욕탕 벽 앞에 남은 틈으로 창과 낮은 마당 담을 나눈다.
func timber_home(f: HareStructure,tubes: Dictionary) -> void:
	var wood := "392c28"
	var sash := "99948b"
	f.piece(Vector3(4.17,.49,-.986),Vector3(3.43,2.86,.19),"928880")
	f.piece(Vector3(4.24,2.58,-.92),Vector3(3.27,1.63,.204),"443631")
	for x: float in [2.59,3.53,4.88,5.92]:
		f.piece(Vector3(x,1.55,-.794),Vector3(.072,3.62,.073),wood)
	for x: float in [3.07,4.22,5.42]:
		f.piece(Vector3(x,2.69,-.803),Vector3(.88,1.19,.074),"a88865")
		f.piece(Vector3(x,2.79,-.751),Vector3(.839,.87,.05),"49474a")
		for i in 5:
			f.piece(Vector3(x-.406+i*.203,2.79,-.709),Vector3(.026,.9,.044),wood)
		for y: float in [2.34,2.64,2.94,3.24]:
			f.piece(Vector3(x,y,-.704),Vector3(.856,.028,.046),wood)
	f.piece(Vector3(4.14,2.09,-.678),Vector3(2.12,.09,.207),wood)
	for y: float in [2.16,2.53]:
		f.piece(Vector3(4.14,y,-.592),Vector3(2.12,.045,.049),wood)
	for j in 13:
		f.piece(Vector3(3.12+j*.17,2.34,-.592),Vector3(.034,.42,.037),wood)
	for tier in 2:
		var y := 1.88+tier*1.54
		for j in 3:
			var z := -.765-.146*j
			f.piece(Vector3(4.15,y+.071*j,z),Vector3(3.59,.064,.25),"343234",Basis(Vector3.RIGHT,.33))
			for k in 20:
				f.tube(tubes,Vector3(2.41+.18*k,y+.038+.071*j,z),.031,.244,"484345",0.,PI*.5+.33)
	f.tube(tubes,Vector3(4.15,1.862,-.60),.038,3.61,"793e2b",PI*.5)
	# 1층 알루미늄 문과 커튼, 실외기.
	f.piece(Vector3(3.11,.65,-.863),Vector3(.501,1.565,.057),sash)
	f.piece(Vector3(3.11,.895,-.827),Vector3(.416,.953,.021),"465256")
	f.piece(Vector3(3.11,.15,-.827),Vector3(.416,.37,.021),"736f6b")
	f.piece(Vector3(3.3,.583,-.79),Vector3(.035,.16,.059),wood)
	f.piece(Vector3(3.16,1.712,-.793),Vector3(.115,.095,.094),"dfdac6")
	for x: float in [4.24,5.43]:
		f.piece(Vector3(x,1.021,-.846),Vector3(.974,.85,.06),sash)
		for j in 14:
			f.piece(Vector3(x-.421+j*.064,1.02,-.806),Vector3(.064,.737,.017),"ada99f" if j%3 else "95928c")
		f.piece(Vector3(x,1.02,-.783),Vector3(.029,.768,.027),"706d68")
		f.piece(Vector3(x,1.624,-.744),Vector3(.57,.297,.239),"726653")
		for j in 8:
			f.piece(Vector3(x,1.525+.028*j,-.615),Vector3(.445,.017,.024),"383636")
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
	f.piece(Vector3(3.71,.52,-.714),Vector3(.396,.08,.252),"d6d4c8")
	for j in 6:
		f.piece(Vector3(3.54+.067*j,.738,-.795),Vector3(.034,.415,.049),"d6d4c8")
	f.piece(Vector3(3.71,.943,-.788),Vector3(.396,.057,.052),"d6d4c8")
	for j in 7:
		f.piece(Vector3(2.136+j*.041,1.44,-.916),Vector3(.04,2.61,.041),"302923" if j%2 else "3e332e")
		f.piece(Vector3(2.13+j*.051,1.81,-.763),Vector3(.046,.027,.441),"463a2e",Basis(Vector3.RIGHT,.21))
	for j in 3:
		for k in 4:
			f.piece(Vector3(6.07+.342*k,.746+.198*j,-.649),Vector3(.336,.19,.142),"747470")
	f.piece(Vector3(6.599,1.276,-.649),Vector3(1.398,.088,.195),"84827b")
	for row in 9:
		for j in 10:
			var x := 3.52+j*.399
			f.piece(Vector3(x,-.902+row*.196,-.609),Vector3(.394,.19,.148),"6e6b68" if (j+row)%3 else "76726e")
	f.piece(Vector3(5.31,.804,-.605),Vector3(3.99,.074,.204),"585756")

# N213 남쪽 가림막은 안쪽 골조와 하늘이 비치는 한 겹의 망이다.
func scaffold(f: HareStructure,tubes: Dictionary) -> void:
	var net := SurfaceTool.new()
	net.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(1.28,0,4.23),Vector3(4.69,0,4.23),Vector3(4.69,0,.76)]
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
			if side==0 and j==1:
				continue
			for i in 8:
				var strip := PackedVector3Array()
				for k in 2:
					var t := (i+k)*.125
					var base := post+step*t+inward*(.069+.034*sin(t*9.+j))
					strip.append(base+Vector3.UP*(.215+.052*sin(t*PI)))
					strip.append(base+Vector3.UP*(2.87-.117*sin(t*PI)))
				for index: int in [0,1,2,2,1,3]:
					net.add_vertex(strip[index])
	var cloth := MeshInstance3D.new()
	cloth.mesh = net.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(.71,.72,.78,.61)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.material_override = material
	f.add_child(cloth)
	f.piece(Vector3(2.97,-2.48,2.42),Vector3(3.51,4.28,3.81),"443329")
	var rng := RandomNumberGenerator.new()
	rng.seed = 213
	for j in 115:
		var r := rng.randf_range(.036,.167)
		var pos := Vector3(rng.randf_range(1.36,4.52),-.363,rng.randf_range(1.68,4.04))
		f.piece(pos,Vector3(r,r*.63,r*1.2),["664e40","47382b","352821","867561"][j%4],Basis.from_euler(pos*7.))
	f.piece(Vector3(4.622,.264,.825),Vector3(.093,1.29,.094),"dbb949")
	f.piece(Vector3(4.21,.235,.825),Vector3(.521,1.07,.039),"dddcd2")
	f.piece(Vector3(4.21,.702,.798),Vector3(.53,.112,.027),"397e9b")
	for k in 8:
		f.piece(Vector3(4.17,.555-.082*k,.799),Vector3(.394-.037*(k%3),.023,.02),"676474")
	f.span(Vector3(4.7,2.825,4.23),Vector3(4.71,3.06,.76),.015,.015,"484249")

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
	for i in 16:
		vine.climb(Vector3(5.24+.12*i,-.876,.886),rng.randf_range(.27,1.06),.08,i)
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
