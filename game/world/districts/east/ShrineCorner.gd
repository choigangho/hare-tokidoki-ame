extends "res://world/districts/east/HillEnd.gd"
## 신사 북동쪽 모퉁이와 동쪽으로 도는 골목. N036·N035·N034 사진에서 읽었다. 높이와 울타리 폭은 추정이다.
## 북쪽은 윗집을 받치는 석축 위에 판자·골판·발을 이어 세웠고, 남쪽은 붉은 갈색 골판 집과 낮은 텃밭이다.
## 자리는 tools/world/shrine_corner.py와 같다.
const TURN_NORTH := [Vector2(304.80,246.85),Vector2(306.0,247.72),Vector2(306.85,248.0),Vector2(308.35,248.2),Vector2(309.75,248.6),Vector2(311.25,249.0),Vector2(312.65,249.4),Vector2(314.15,249.8),Vector2(315.55,250.2),Vector2(317.05,250.7),Vector2(318.45,251.1),Vector2(319.95,251.5),Vector2(321.35,251.9)]
const TURN_SOUTH := [Vector2(305.88,245.22),Vector2(313.57,247.06),Vector2(314.65,248.0),Vector2(316.05,248.45),Vector2(317.55,248.95),Vector2(318.95,249.4),Vector2(320.45,249.8),Vector2(321.85,250.2)]
const NOOK := Vector2(304.0,246.4)
const NOOK_UP := Vector2(-.42,.9075)
const NOOK_COUNT := 15
const NOOK_RUN := .22
const NOOK_LOW := 23.06
const NOOK_TOP := 25.93
const RED_SHEET := "6#85502f"
const RED_BOARD := "4#74452c"

func build_corner(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 36
	gear = HareStreetProps.new()
	gear.name = "CornerGear"
	add_child(gear)
	turn_paving()
	nook_steps()
	close("CornerPave_")
	turn_wall()
	close("CornerWall_")
	fence_patchwork()
	close("CornerFence_")
	# B2107의 북쪽, 동쪽, 서쪽 오목한 면
	frame(Vector3(313.57,0,-246.99),Vector3(-.974,0,.226))
	red_house_north()
	close("CornerNorth_")
	frame(Vector3(315.12,0,-240.13),Vector3(-.22,0,-.975))
	red_house_east()
	close("CornerEast_")
	frame(Vector3(305.82,0,-245.19),Vector3(.23,0,.973))
	red_house_porch()
	close("CornerPorch_")
	wall = Transform3D.IDENTITY
	kitchen_garden()
	finish_cards("CornerFlowers",60.)
	corner_mirror()
	finish_tubes(tubes,12)
	gear.finish()
	close("CornerSmall_")

func turn_y(x: float) -> float:
	const AT_X := [304.,306.,314.,318.,321.8]
	const AT_Y := [23.05,23.08,23.20,23.42,23.60]
	for i in 4:
		if x<=AT_X[i+1]:
			return lerpf(AT_Y[i],AT_Y[i+1],clampf((x-AT_X[i])/(AT_X[i+1]-AT_X[i]),0.,1.))
	return AT_Y[4]

func along(line: Array,x: float) -> float:
	for i in line.size()-1:
		if x<=line[i+1].x:
			return lerpf(line[i].y,line[i+1].y,clampf((x-line[i].x)/(line[i+1].x-line[i].x),0.,1.))
	return line[-1].y

func turn_paving() -> void:
	var rows := []
	# 모퉁이
	rows.append([[Vector3(302.75,23.08,-244.15),Vector2(0,0)],[Vector3(304.75,23.08,-244.15),Vector2(2.,0)],[Vector3(305.95,23.10,-245.55),Vector2(3.2,1.4)],[Vector3(302.80,23.08,-246.1),Vector2(0,2.)]])
	rows.append([[Vector3(302.80,23.08,-246.1),Vector2(0,2.)],[Vector3(305.95,23.10,-245.55),Vector2(3.2,1.4)],[Vector3(305.95,23.11,-247.55),Vector2(3.2,3.4)],[Vector3(304.7,23.09,-246.85),Vector2(2.,2.7)]])
	var from := 305.95
	while from<321.7:
		var to := minf(from+.9,321.8)
		var y0 := turn_y(from)+.03
		var y1 := turn_y(to)+.03
		var n0 := along(TURN_NORTH,from)-.32
		var n1 := along(TURN_NORTH,to)-.32
		var s0 := along(TURN_SOUTH,from)+.30
		var s1 := along(TURN_SOUTH,to)+.30
		rows.append([[Vector3(from,y0,-s0),Vector2(from,s0)],[Vector3(to,y1,-s1),Vector2(to,s1)],[Vector3(to,y1,-n1),Vector2(to,n1)],[Vector3(from,y0,-n0),Vector2(from,n0)]])
		span(Vector3(from,y0-.13,-s0+.18),Vector3(to,y1-.13,-s1+.18),.42,.24,"s#87837a")
		span(Vector3(from,y0-.15,-n0-.15),Vector3(to,y1-.15,-n1-.15),.40,.24,"s#6f6c62")
		from = to
	for cell: Array in rows:
		for corner: Array in cell:
			corner[1] *= .46
	tile_sheet(rows,"CornerTiles")
	((get_child(-1) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("base",Vector3(.262,.256,.244))
	prism([Vector2(302.4,246.6),Vector2(304.9,247.4),Vector2(306.4,247.6),Vector2(306.4,244.9),Vector2(302.4,243.8)],21.6,22.96,"s#6b6860")
	for i in 5:
		var a := 305.9+i*3.2
		var c := a+3.2
		prism([Vector2(a,along(TURN_NORTH,a)+.1),Vector2(c,along(TURN_NORTH,c)+.1),Vector2(c,along(TURN_SOUTH,c)-.1),Vector2(a,along(TURN_SOUTH,a)-.1)],21.2,turn_y(a)-.10,"s#6b6860")
	gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.3),Vector3(307.3,turn_y(307.3)+.032,-246.9)))
	grate(Vector3(312.2,turn_y(312.2)+.05,-248.3),Vector2(-.27,.96),Vector2(.9,.40))

func nook_at(a: float,s: float) -> Vector2:
	return NOOK+Vector2(.9075,.42)*a+NOOK_UP*s

# 윗길로 오르는 열다섯 단. 왼쪽은 석축과 블록담, 오른쪽은 석축 모서리다.
func nook_steps() -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(.9075,.42))
	var rise := (NOOK_TOP-NOOK_LOW)/NOOK_COUNT
	for k in range(1,NOOK_COUNT+1):
		var y := NOOK_LOW+rise*k
		var long := NOOK_RUN if k<NOOK_COUNT else .50
		var p := nook_at(0.,(k-1)*NOOK_RUN+long*.5)
		piece(Vector3(p.x,y-.45,-p.y),Vector3(1.50,.90,long+.02),["s#8a867b","s#817d72"][k%2],turn)
		piece(Vector3(p.x,y-.016,-p.y),Vector3(1.49,.045,long+.03),"s#99958a",turn)
	# 신사 뒤뜰을 받치는 왼쪽 석축은 골목에서 꺾여 계단을 따라 오른다.
	var bend := [Vector2(302.40,243.1),Vector2(302.62,244.3),Vector2(302.85,245.3),nook_at(-.86,.0),nook_at(-.86,1.7),nook_at(-.86,3.4)]
	var mid := [24.95,24.98,25.02,25.08,26.15,26.75]
	granite(bend,[22.9,22.9,22.9,22.9,23.7,25.3],mid,-1.,.24,4,"NookStones")
	var skin := gen("p_block_stained",2.4,true)
	for side: float in [-1.,1.]:
		strip_sheet(bend.map(func(p: Vector2) -> Vector2: return p+Vector2(-.10-side*.07,-.02)),mid.map(func(y: float) -> float: return y-.04),[26.45,26.42,26.40,26.40,27.0,27.45],side*-1.,0.,skin,"CornerBlocks")
	for i in bend.size()-1:
		span(Vector3(bend[i].x-.10,[26.48,26.45,26.43,26.43,27.02][i],-bend[i].y),Vector3(bend[i+1].x-.10,[26.45,26.43,26.43,27.02,27.47][i],-bend[i+1].y),.24,.09,"s#a9a598")
	prism([bend[0]+Vector2(-.3,0),bend[1]+Vector2(-.3,0),bend[2]+Vector2(-.3,0),bend[3]+Vector2(-.32,.05),bend[5]+Vector2(-.3,-.1),bend[5]+Vector2(-1.1,-.4),Vector2(301.3,245.8),Vector2(301.3,243.1)],21.8,25.75,"s#5f5b45")
	# 오른쪽은 윗집을 받치는 석축. 골목 석축의 첫 모서리로 이어진다.
	var right := [nook_at(.86,3.4),nook_at(.86,1.7),nook_at(.86,.35),Vector2(304.80,246.85)]
	granite(right,[25.3,23.7,22.9,22.9],[26.7,26.1,25.0,24.78],-1.,.08,4,"NookRight","p_stone_ishigaki","ffffff",[null,TURN_NORTH[1]])
	for i in 3:
		span(Vector3(right[i].x,[26.76,26.16,25.06][i],-right[i].y),Vector3(right[i+1].x,[26.16,25.06,24.90][i],-right[i+1].y),.26,.10,"s#a29e92")
	# 담 너머로 늘어진 억새
	for i in 420:
		var root := Vector3(301.95+dice.randf()*.45,25.95,-243.9-dice.randf()*1.6)
		var tall := dice.randf_range(.6,1.5)
		card(root+Vector3(dice.randf_range(-.25,.35),tall*.5,dice.randf_range(-.3,.3)),Vector3(.018,tall,.006),["b9a878","9c9a5c","7f8a48","c9bb90"][i%4],Basis.from_euler(Vector3(dice.randf_range(-.5,.5),dice.randf()*TAU,dice.randf_range(-.5,.5))))
	for k in 9:
		var p := nook_at(-1.02,1.55)
		piece(Vector3(p.x,27.25+k*.16,-p.y),Vector3(.12,.13,3.5),["7a5a3e","8c6a49","6b4d35"][k%3],turn)
	# 손잡이
	var low := nook_at(-.62,.2)
	var high := nook_at(-.62,3.3)
	var a := Vector3(low.x,NOOK_LOW+.19,-low.y)
	var c := Vector3(high.x,NOOK_TOP,-high.y)
	for t: float in [0.,.5,1.]:
		var p := a.lerp(c,t)
		gear.pipe([p,p+Vector3.UP*.88],.021,"8f9291",false)
	gear.pipe([a+Vector3.UP*.88,c+Vector3.UP*.88],.024,"8f9291",false)

func turn_wall() -> void:
	var low := TURN_NORTH.map(func(p: Vector2) -> float: return turn_y(p.x)-.12)
	var top := TURN_NORTH.map(func(p: Vector2) -> float: return turn_y(p.x)+1.72)
	granite(TURN_NORTH,low,top,-1.,.08,3,"CornerStones","p_stone_ishigaki","ffffff",[nook_at(.86,.35),null])
	for i in TURN_NORTH.size()-1:
		var a: Vector2 = TURN_NORTH[i]
		var c: Vector2 = TURN_NORTH[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		# 석축 뒤와 집 앞을 메우는 흙
		if i>0:
			prism([a+n*.03,a+n*1.9,c+n*1.9,c+n*.03],21.8,turn_y(a.x)+1.70,"s#5f5b45")
		span(Vector3(a.x,top[i]+.13,-a.y),Vector3(c.x,top[i+1]+.13,-c.y),.26,.32,["s#a29e92","s#999589"][i%2])
	# 모퉁이와 계단 사이를 채운 돌
	prism([Vector2(304.80,246.9),nook_at(.80,3.3),Vector2(304.9,250.2),Vector2(306.2,248.9),Vector2(306.0,247.72)],21.8,24.80,"s#5f5b45")

# 석축 위에 제각각 이어 붙인 울타리
func fence_patchwork() -> void:
	var sets := [[305.2,307.0,1.75,"board"],[307.0,308.9,1.55,"board"],[308.9,311.9,1.45,"clear"],[311.9,313.9,2.25,"tall"],[313.9,316.0,1.05,"rust"],[316.0,319.0,2.05,"reed"],[319.0,321.3,1.25,"rust"]]
	for item: Array in sets:
		var a := Vector2(item[0],along(TURN_NORTH,item[0])+.05)
		var c := Vector2(item[1],along(TURN_NORTH,item[1])+.05)
		var turn := turn_of(a,c)
		var long := a.distance_to(c)
		var y := (turn_y(a.x)+turn_y(c.x))*.5+2.0
		var tall: float = item[2]
		var m := Vector3((a.x+c.x)*.5,y+tall*.5,-(a.y+c.y)*.5)
		if item[3] in ["board","tall"]:
			var n := int(long/.23)
			for i in n:
				var h := tall+.05*sin(i*2.3)
				piece(m+turn.x*((i+.5)*long/n-long*.5)+Vector3.UP*(h-tall)*.5,Vector3(long/n-.012,h,.025),["5d4c40","675548","554539","6e5c4d"][(i*3)%4],turn)
			piece(m+turn.z*-.03,Vector3(long,.05,.05),"4a3a30",turn)
		elif item[3]=="clear":
			var plate := StandardMaterial3D.new()
			plate.albedo_color = Color(.80,.68,.52,.62)
			plate.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			plate.roughness = .25
			plate.cull_mode = BaseMaterial3D.CULL_DISABLED
			var quad_mesh := QuadMesh.new()
			quad_mesh.size = Vector2(long,tall)
			quad_mesh.material = plate
			var node := MeshInstance3D.new()
			node.name = "CornerClear"
			node.mesh = quad_mesh
			node.transform = Transform3D(turn,m)
			add_child(node)
			for i in int(long/.13):
				piece(m+turn.x*((i+.5)*.13-long*.5)+turn.z*.012,Vector3(.022,tall,.012),"b99b78",turn)
			piece(m-turn.z*.10+Vector3.DOWN*.1,Vector3(long,tall-.2,.03),"6d5038",turn)
		elif item[3]=="rust":
			piece(m,Vector3(long,tall,.03),"r#a7a49b",turn)
		else:
			piece(m+Vector3.DOWN*(tall*.5-.45),Vector3(long,.9,.03),"r#8f8a80",turn)
			var n := int((tall-.9)/.022)
			for i in n:
				piece(m+Vector3.UP*(.9-tall*.5+(i+.5)*.022),Vector3(long,.017,.012),["b79a63","a58952","c4a870"][i%3],turn)
			for i in 6:
				piece(m+turn.x*(i*long/5.-long*.5)+turn.z*.02+Vector3.UP*.12,Vector3(.035,tall+.25,.035),"c0a56c",turn)
		# 녹슨 쇠관 손잡이
		piece(m+turn.z*.12+Vector3.DOWN*(tall*.5-.62),Vector3(long+.02,.045,.045),"6a3626",turn)
		piece(m-turn.x*long*.5+turn.z*.10+Vector3.DOWN*(tall*.5-.30),Vector3(.045,.75,.045),"6a3626",turn)

# x는 북동 모서리에서 서쪽으로
func red_house_north() -> void:
	const L := 7.96
	b(L*.5,25.7,.05,L,5.5,.10,RED_SHEET)
	b(L*.5,25.05,.105,L,.03,.02,"5b2d1e")
	b(L*.5,22.98,.12,L,.5,.16,"s#77746a")
	# 환기창, 작은 창, 배기 갓
	b(2.55,25.75,.13,.42,.26,.05,"8a805c")
	for i in 3:
		b(2.55,25.67+i*.08,.17,.38,.03,.05,"6b6348")
	b(5.0,24.75,.12,.55,.62,.05,"b9b5a4")
	b(5.0,24.75,.15,.45,.52,.02,"7f8b86")
	hang("vent_hood",1.2,26.2,.11,"b9b8b0")
	pipe_at([Vector3(4.35,28.3,.32),Vector3(4.35,25.6,.32),Vector3(4.35,25.35,.14),Vector3(4.35,24.8,.12)],.075,"aab0b0")
	# 모퉁이 쪽 어두운 살창과 붉은 함석을 덮은 턱
	b(6.65,25.0,.12,1.9,1.35,.05,"2c2420")
	for i in 11:
		b(5.78+i*.174,25.0,.17,.045,1.32,.04,"5a3726")
	b(6.65,25.75,.35,2.2,.08,.62,"4a2f22")
	b(6.9,23.6,.34,1.9,1.0,.50,RED_BOARD)
	b(6.9,24.12,.38,2.0,.05,.62,"8a5550")
	pipe_at([Vector3(7.72,28.3,.44),Vector3(7.72,24.15,.44)],.055,"cfcabd")
	hang("meter_dial",3.4,24.6,.11)
	for x: float in [5.9,6.6,7.3,7.8]:
		feet.append(wall*Vector3(x,23.1,.34))

func red_house_east() -> void:
	const L := 7.03
	b(L*.5,25.4,.05,L,6.0,.10,RED_SHEET)
	b(L*.5,22.35,.12,L,.7,.18,"s#a09c90")
	for x: float in [3.1,4.55]:
		b(x,25.0,.12,1.25,1.15,.05,"8f9a96")
		b(x,25.0,.15,1.12,1.02,.02,"55706c")
		for i in 7:
			b(x-.54+i*.18,25.0,.22,.024,1.12,.024,"2f4a45")
	b(3.9,26.05,.16,.30,.22,.14,"c9b48a")
	pipe_at([Vector3(5.6,24.9,.18),Vector3(6.35,24.9,.18),Vector3(6.35,22.4,.18)],.045,"8f8f8c")
	pipe_at([Vector3(6.35,24.3,.18),Vector3(6.75,24.3,.18),Vector3(6.75,22.4,.18)],.04,"9d9c98")
	pipe_at([Vector3(5.2,24.1,.16),Vector3(5.2,23.4,.16),Vector3(6.3,23.3,.16)],.03,"a5a39e")
	hang("hose_coil",5.9,22.1,.35)

func red_house_porch() -> void:
	const L := 3.39
	b(L*.5,25.7,.05,L,5.4,.10,RED_BOARD)
	b(1.75,24.15,.11,1.5,2.05,.05,"2b211b")
	for i in 9:
		b(1.08+i*.168,24.15,.15,.035,2.0,.035,"4d3122")
	b(1.7,25.75,.62,3.5,.06,1.25,"6#5e564b")
	for x: float in [.15,3.25]:
		b(x,24.4,1.15,.09,2.7,.09,"4a2f22")
	b(.55,25.2,.12,.14,.20,.05,"d6a93a")
	# 접히는 쇠살문
	for i in 11:
		var x := .35+i*.29
		bar(Vector3(x,23.1,1.18+.05*(i%2)),Vector3(x,24.15,1.18+.05*(i%2)),.03,"6d5a4e")
		if i<10:
			bar(Vector3(x,23.25,1.2),Vector3(x+.29,24.0,1.2),.022,"7c685b")
	b(1.7,24.18,1.2,3.0,.04,.05,"6d5a4e")
	for x: float in [.4,1.2,2.0,2.8]:
		feet.append(wall*Vector3(x,23.1,1.15))

# 구운 땅이 길 쪽으로 불룩해 텃밭 흙을 그 위에 얹는다. 줄은 x 315.3부터 .9m 마다, 칸은 길가에서 안쪽으로 SOIL_IN(m).
const SOIL_IN := [.2,.4,.6,.8,1.,1.3,1.6,2.,2.5,3.]
const SOIL_HIGH := [[23.47,23.25,23.02,22.79,22.58,22.37,22.28,22.17,22.10,22.08],[23.25,23.13,22.98,22.80,22.62,22.35,22.25,22.15,22.05,22.03],[22.92,22.79,22.65,22.53,22.45,22.33,22.20,22.12,22.06,22.03],[22.76,22.64,22.53,22.41,22.30,22.21,22.17,22.10,22.08,22.06],[22.75,22.57,22.48,22.41,22.34,22.23,22.17,22.13,22.08,22.08],[22.81,22.70,22.56,22.47,22.41,22.31,22.22,22.16,22.09,22.07],[22.85,22.78,22.69,22.60,22.53,22.43,22.34,22.23,22.15,22.07]]

func soil_y(x: float,z: float) -> float:
	var deep := along(TURN_SOUTH,x)-z
	var high := 0.
	var row := clampf((x-315.3)/.9,0.,5.999)
	var part := row-int(row)
	for k in 2:
		var line: Array = SOIL_HIGH[int(row)+k]
		var y: float = line[0]
		for i in SOIL_IN.size()-1:
			if deep>SOIL_IN[i]:
				y = lerpf(line[i],line[i+1],clampf((deep-SOIL_IN[i])/(SOIL_IN[i+1]-SOIL_IN[i]),0.,1.))
		high += y*(part if k else 1.-part)
	# 호미질한 흙이라 바닥이 고르지 않다.
	var lump := .5+.25*sin(x*5.3+z*2.1)+.25*sin(z*6.7-x*3.9)
	var clod := .5+.5*sin(x*23.+sin(z*17.)*1.7)*sin(z*21.+sin(x*13.)*1.9)
	return maxf(high+.03,22.108)+lump*.028+clod*.012

func garden_soil() -> void:
	const ACROSS := 110
	const DOWN := 118
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in DOWN+1:
		for i in ACROSS+1:
			var v := float(j)/DOWN
			var x := lerpf(lerpf(314.75,315.45,v),321.6,float(i)/ACROSS)
			var z := lerpf(along(TURN_SOUTH,x)-.22,241.9,v)
			# 젖은 자리는 짙고 마른 자리는 옅다.
			var damp := .5+.3*sin(x*1.7+sin(z*1.3)*1.4)+.2*sin(z*3.1+x*2.3)
			var tone := lerpf(.62,1.,clampf(damp,0.,1.))*(.88+.12*dice.randf())
			tool.set_color(Color(tone,tone*.985,tone*.96))
			tool.set_uv(Vector2(x,z))
			tool.add_vertex(Vector3(x,soil_y(x,z),-z))
	for j in DOWN:
		for i in ACROSS:
			var k := j*(ACROSS+1)+i
			for n: int in [k,k+1,k+ACROSS+1,k+1,k+ACROSS+2,k+ACROSS+1]:
				tool.add_index(n)
	tool.generate_normals()
	tool.generate_tangents()
	var skin := gen("p_soil_weedy",1.3,true)
	skin.albedo_color = Color(.92,.95,1.)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.6
	if HareScans.ready(["mud"]):
		skin.normal_texture = HareScans.picture("mud","NormalGL")
	var node := MeshInstance3D.new()
	node.name = "GardenSoil"
	node.mesh = tool.commit()
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# 마른 풀잎과 어린 잡초
	for k in 420:
		var x := dice.randf_range(315.5,321.4)
		var z := along(TURN_SOUTH,x)-dice.randf_range(.3,7.4)
		if z<242.:
			continue
		var dry := k%3>0
		card(Vector3(x,soil_y(x,z)+(.006 if dry else .025),-z),Vector3(.012 if dry else .02,.07 if dry else .06,.004),["66793f","9a8a62","7f6f4c"][k%3],Basis.from_euler(Vector3(-PI*.5+dice.randf_range(-.2,.2) if dry else dice.randf_range(-.6,.6),dice.randf()*TAU,0)))

# 골목보다 낮은 텃밭. 말뚝에 줄을 매고 화분과 초록 그물을 두었다.
func kitchen_garden() -> void:
	prism([Vector2(313.7,247.0),Vector2(314.7,247.95),Vector2(321.7,250.05),Vector2(321.7,241.8),Vector2(315.3,241.8)],20.8,22.10,"s#776a50")
	garden_soil()
	var last := Vector3.ZERO
	for i in 9:
		var x := 314.75+i*.85
		var p := Vector3(x,turn_y(x),-along(TURN_SOUTH,x)+.06)
		piece(p+Vector3.UP*.35,Vector3(.055,.9,.055),["8d8272","7c7263"][i%2],Basis(Vector3.UP,i*.4))
		if i>0:
			for h: float in [.42,.70]:
				span(last+Vector3.UP*h,p+Vector3.UP*h,.012,.012,"c9c4b0")
		last = p
		feet.append(p)
	# 길 가장자리를 받치는 낮은 돌
	for i in 7:
		var x0 := 314.7+i*1.0
		var a := Vector3(x0,22.55,-along(TURN_SOUTH,x0)+.12)
		var c := Vector3(x0+1.0,22.6,-along(TURN_SOUTH,x0+1.0)+.12)
		span(a,c,.30,1.35,"rubble")
	# 사진처럼 한 줄로 이어 놓은 상자 화분 넷. 꽃 없이 어린 푸성귀만 자란다.
	var low := Vector3(317.62,22.10,-246.38)
	var high := Vector3(319.88,22.10,-247.00)
	var turn := Basis(Vector3.UP,atan2(-(high.z-low.z),high.x-low.x))
	for i in 4:
		var mid := low.lerp(high,(i+.5)/4.)+turn.z*dice.randf_range(-.03,.03)
		var tone: String = ["8a745c","96805f","b5616b","3f8d80"][i]
		for side: float in [-1.,1.]:
			piece(mid+turn*Vector3(0,.10,side*.105),Vector3(.55,.20,.018),tone,turn)
			piece(mid+turn*Vector3(side*.268,.10,0),Vector3(.018,.20,.20),tone,turn)
			piece(mid+turn*Vector3(0,.195,side*.115),Vector3(.58,.022,.026),tone,turn)
		piece(mid+Vector3(0,.085,0),Vector3(.53,.16,.20),"s#4a3d2e",turn)
		for k in 34:
			var root := mid+turn*Vector3((floorf(k/9.)-1.4)*.15+dice.randf_range(-.03,.03),.19,dice.randf_range(-.05,.05))
			card(root,Vector3(.028,dice.randf_range(.05,.11),.004),["5f8a3c","77a04a","4d7434"][k%3],Basis.from_euler(Vector3(dice.randf_range(-.9,.9),dice.randf()*TAU,0)))
	# N034 사진에 보이는 국화. 막대에 묶은 노란 꽃과 흰 꽃, 밑에 낮게 핀 연분홍과 주황.
	var mums := {}
	# [x, z, 종류, 크기]
	for q: Array in [[319.72,248.50,0,1.06],[319.40,248.50,0,.88],[320.05,248.55,5,1.],[319.86,248.74,5,.82],[319.42,248.15,2,1.],[318.62,247.88,3,1.],[318.25,247.72,3,.80],[317.05,247.32,4,1.],[316.72,247.20,3,.72],[316.10,247.10,1,1.]]:
		if not mums.has(q[2]):
			mums[q[2]] = []
		mums[q[2]].append(Transform3D(Basis(Vector3.UP,q[0]*2.7).scaled(Vector3.ONE*q[3]),Vector3(q[0],soil_y(q[0],q[1])-.02,-q[1])))
	for look: int in mums:
		HareFlowers.stand(self,"garden",mums[look],look,45.,5.,14.)
	# 그물을 걸친 말뚝
	for i in 2:
		for k in 2:
			piece(Vector3(318.6+i*1.7,22.7,-244.6-k*1.1),Vector3(.04,1.2,.04),"9a8b6a")
	for i in 12:
		span(Vector3(318.6+i*.155,23.1-.10*sin(i*.26),-244.6),Vector3(318.6+i*.155,23.1-.10*sin(i*.26+.5),-245.7),.01,.01,"4aa884")
	for i in 8:
		span(Vector3(318.6,23.06,-244.6-i*.157),Vector3(320.3,23.06,-244.6-i*.157),.01,.01,"4aa884")
	gear.put("watering_can",Transform3D(Basis(Vector3.UP,1.1),Vector3(320.55,22.12,-247.15)),"3f8f6a")
	gear.put("bucket",Transform3D(Basis.IDENTITY,Vector3(320.15,22.12,-247.45)),"4a86b4")

# 전봇대(GateLane.gd)에 단 볼록거울과 글 없는 돌기둥, 담에 붙인 붉은 널
func corner_mirror() -> void:
	var at_pole := Vector3(305.20,25.95,-246.78)
	var turn := Basis(Vector3.UP,PI+.35)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("9fb3bd")
	glass.metallic = .9
	glass.roughness = .12
	var dome := SphereMesh.new()
	dome.radius = .33
	dome.height = .22
	dome.is_hemisphere = false
	var node := MeshInstance3D.new()
	node.name = "CornerMirror"
	node.mesh = dome
	node.material_override = glass
	node.transform = Transform3D(turn*Basis(Vector3.RIGHT,PI*.5),at_pole+turn.z*.30)
	add_child(node)
	var rim := TorusMesh.new()
	rim.inner_radius = .32
	rim.outer_radius = .37
	rim.material = part_material("6c7072")
	var ring := MeshInstance3D.new()
	ring.name = "CornerMirrorRim"
	ring.mesh = rim
	ring.transform = Transform3D(turn*Basis(Vector3.RIGHT,PI*.5),at_pole+turn.z*.30)
	add_child(ring)
	for i in 4:
		tube(tubes,Vector3(305.20,23.75+i*.13,-246.78),.19,.13,["d8b13a","26282a"][i%2])
	piece(Vector3(305.68,23.55,-247.05),Vector3(.19,.95,.19),"s#8f8b80",Basis(Vector3.UP,.5))
	piece(Vector3(305.68,24.06,-247.05),Vector3(.12,.07,.12),"s#99958a",Basis(Vector3.UP,.5))
	feet.append(Vector3(305.62,23.1,-247.0))
	piece(Vector3(302.52,26.1,-243.6),Vector3(.03,.55,1.0),"8e3f25",Basis(Vector3.UP,-.08))
