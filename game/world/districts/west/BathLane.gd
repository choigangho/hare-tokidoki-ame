extends "res://world/buildings/Structure.gd"
## 목욕탕 뒤 비탈길. 앞 굽이에서 굴뚝 뒤까지는 사진이 없는 연결부다.
const PATH := [
	Vector3(171.30,20.78,-112.6),Vector3(171.49,20.75,-111.5),
	Vector3(173.82,20.04,-106.21),Vector3(175.43,19.61,-100.06),
	Vector3(176.04,19.52,-99.62),Vector3(179.84,19.04,-99.98),
	Vector3(181.12,18.94,-100.48),Vector3(180.64,18.76,-104.91),
	Vector3(181.06,18.63,-105.39),Vector3(184.,18.30,-106.34),
	Vector3(190.96,17.48,-108.59)]
const AXIS := Vector3(.95152,0,-.30759)
const OUT := Vector3(.30759,0,.95152)

static func centerline() -> PackedVector3Array:
	var line := PackedVector3Array(PATH)
	line.insert(0,Vector3(171.3,20.74,-113.06))
	line[-1] = PATH[-1]-AXIS*.58
	return line

static func edges_hold(walker: HareWalk) -> bool:
	for edge: Vector2 in [Vector2(.1,-.67),Vector2(3.72,-.47),Vector2(2.65,.5),Vector2(7.26,0.)]:
		var p: Vector3 = PATH[9]+AXIS*edge.x+OUT*edge.y
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] N214 담·전봇대·수레·난간 경계 확인 "+str(p))
			return false
	return true

static func floor_at(p: Vector2) -> float:
	# 전봇대와 손수레가 양쪽에서 좁히는 부분.
	var delta3 := Vector3(p.x,0.,p.y)-PATH[9]
	var u := delta3.dot(AXIS)
	var v := delta3.dot(OUT)
	if u>6.99 or Vector2(u-3.72,v+.47).length()<.31 or (u>1.62 and u<3.63 and v>.36):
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
				deck.set_color(Color(["797470","bcb4a6","797675","ada499"][k]))
				for pt: Vector3 in [last[k],row[k],last[k+1],row[k],row[k+1],last[k+1]]:
					deck.set_uv(Vector2(pt.x,pt.z)*.62)
					deck.add_vertex(pt)
			for k: int in [0,4]:
				span(last[k]-Vector3.UP*1.72,row[k]-Vector3.UP*1.72,.11,3.46,"6c675f")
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
	front.finish_parts()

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
	f.piece(Vector3(-1.36,-1.65,2.51),Vector3(5.2,7.12,1.19),"514239")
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
		f.piece(Vector3(x,.85,1.45),Vector3(.15,2.14,1.06),"8a786c")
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
	f.piece(Vector3(3.72,.99,-.401),Vector3(.088,.55,.023),"873d31")
	for j in 5:
		f.piece(Vector3(3.72,1.16-j*.075,-.388),Vector3(.049,.012,.006),"e9e0d0")
	# 두 끝은 옹벽에 고정한 보조 기둥에서 받는다.
	f.tube(tubes,Vector3(-3.1,2.65,-.72),.052,5.19,"514644")
	f.tube(tubes,Vector3(7.02,1.63,-.78),.047,4.6,"625c51")
	for y: float in [4.38,4.52]:
		f.span(Vector3(-3.1,y+.65,-.72),Vector3(3.72,y,-.47),.012,.012,"302d2a")
		f.span(Vector3(3.72,y,-.47),Vector3(7.02,y-.71,-.78),.012,.012,"302d2a")
	f.piece(Vector3(4.7,.49,-.865),Vector3(5.22,2.78,.37),"75736d")
	for j in 8:
		f.piece(Vector3(2.32+j*.66,1.27,-.637),Vector3(.64,1.22,.062),"767572")
	f.piece(Vector3(4.16,2.39,-.929),Vector3(3.23,1.64,.46),"352e2b")
	f.piece(Vector3(4.1,1.86,-.82),Vector3(3.86,.09,.57),"3e3735")
	for j in 11:
		f.piece(Vector3(2.76+j*.284,2.54,-.689),Vector3(.237,1.08,.048),"797066" if j%3 else "454445")
	for row in 4:
		var z := -.67-row*.192
		var y := 3.12+row*.071
		f.piece(Vector3(4.11,y,z),Vector3(3.57,.072,.24),"383638",Basis(Vector3.RIGHT,.35))
		for k in 20:
			f.tube(tubes,Vector3(2.414+k*.18,y+.045,z),.032,.23,"454342",0.,PI*.5+.35)
	for j in 26:
		f.piece(Vector3(2.78+j*.114,2.54,-.657),Vector3(.025,1.21,.055),"372d27")
	for y: float in [2.,2.54,3.08]:
		f.piece(Vector3(4.14,y,-.635),Vector3(3.19,.06,.08),"3c312b")
	# 가림막의 대각 버팀대와 낮은 거푸집, 잘게 나뉜 앞쪽 발판.
	f.span(Vector3(4.865,.04,1.02),Vector3(4.865,2.81,3.25),.029,.034,"6a6c71")
	f.span(Vector3(4.865,.04,3.25),Vector3(4.865,2.81,1.02),.029,.034,"6a6c71")
	for i in 8:
		f.piece(Vector3(4.82,-.08,1.15+i*.283),Vector3(.072,.48,.266),"9b5138")
	for j in 4:
		f.piece(Vector3(2.13+.298*j,.09,1.19),Vector3(.279,.027,.59),"a49a86")
	f.piece(Vector3(3.15,-2.53,2.14),Vector3(3.81,4.38,3.18),"826f58")
	for j in 5:
		var x := 1.56+.85*j
		f.tube(tubes,Vector3(x,1.38,3.29),.024,3.79,"777477")
		if j<4:
			f.piece(Vector3(x+.423,1.43,3.33),Vector3(.843,3.09,.015),"b5b5b7")
			f.piece(Vector3(x+.423,.00,3.16),Vector3(.84,.66,.14),"a44f2e")
			f.span(Vector3(x,.32,3.21),Vector3(x+.85,2.78,3.21),.021,.024,"777477")
	for j in 4:
		f.piece(Vector3(3.24,.42+j*.8,3.25),Vector3(3.55,.034,.031),"5b5c60")
		f.piece(Vector3(4.92,.42+j*.8,2.13),Vector3(.034,.034,2.26),"5b5c60")
		f.piece(Vector3(4.95,1.41,1.26+j*.58),Vector3(.018,3.16,.58),"a8a7ab")
		f.tube(tubes,Vector3(4.9,1.38,1.+j*.58),.022,3.79,"777477")
	for x: float in [1.92,3.34]:
		f.piece(Vector3(x,-.33,.81),Vector3(.43,.048,.43),"bd3724")
		for j in 14:
			f.tube(tubes,Vector3(x,-.29+.049*j,.81),.169-.01*j,.052,"eee6d6" if j in [4,5,9,10] else "c53622")
	f.piece(Vector3(2.63,.01,1.19),Vector3(1.14,.12,.67),"749585")
	for z: float in [.85,1.54]:
		f.piece(Vector3(2.63,.14,z),Vector3(1.14,.22,.041),"8ab0a6")
		for x: float in [2.23,3.05]:
			f.tube(tubes,Vector3(x,-.18,z),.16,.066,"2a2725",0.,PI/2.)
	f.piece(Vector3(3.01,.37,1.24),Vector3(.34,.47,.45),"2c9381")
	# 임시 마감은 보행면 끝과 추락 쪽에 맞춘다.
	for x: float in [5.03,6.12,7.21]:
		f.tube(tubes,Vector3(x,.46-x*.112,.69),.027,1.04,"c9c6bf")
	for y: float in [.31,.63,.95]:
		f.span(Vector3(5.,y-.56,.69),Vector3(7.23,y-.81,.69),.046,.046,"c9c6bf")
		f.span(Vector3(7.23,y-.81,.69),Vector3(7.23,y-.81,-.69),.046,.046,"c9c6bf")
	f.finish_tubes(tubes)
