extends "res://world/districts/harbor/SailRow.gd"
## 국토지리원 윤곽 안에서 경사면과 나무를 피해 몸채를 나눈다. 좌표는 각 건물의 중심이다.

var plaster: Texture2D
var finishes := {}

func part_material(tint: String) -> Material:
	if plaster and finishes.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint).lightened(.13)
		mat.albedo_texture = plaster
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.31
		mat.roughness = .84
		return mat
	return super.part_material(tint)

func hillside() -> void:
	finishes = {STONE:true,"79766d":true}
	# B2193·2194. 윗집은 낮은 부엌채와 마루 높이를 달리한다.
	home(357.62,245.35,22.36,.152,9.1,6.74,5.31,"cec4a9",2)
	home(365.20,246.60,21.91,.152,5.53,5.57,3.08,"816356",0)
	home(366.30,237.78,21.86,.037,8.52,4.96,5.46,"a9aca5",1)
	# B2195 서쪽 녹나무와 레몬나무 옆은 뜰로 남긴다.
	home(363.34,228.39,20.16,.043,7.72,5.46,3.21,"c4b8a5",0,true)
	# B2197·2198. 굽이 안쪽 대지의 긴 변이 골목을 향한다.
	home(381.14,217.54,17.69,-1.44,8.71,5.36,5.34,"bb9c79",2)
	home(383.57,201.18,15.16,-1.46,11.68,8.96,5.77,"dbd6c5",1)
	# B2591·2592 철길 쪽 뒷벽과 골목 면. 현관이 북쪽을 향한다.
	home(368.42,176.52,10.34,PI+.416,7.22,6.39,5.32,"acb6ab",2)
	home(375.05,177.49,10.85,PI+.416,5.24,5.31,3.17,"b69070",0)
	home(384.67,181.04,10.32,PI+.472,9.18,2.28,3.05,"928877",1)
	# 바깥 지도와 맞닿은 세 채. 남쪽 긴 집은 철길보다 한 단 높다.
	home(397.99,187.92,9.18,.439,10.76,3.46,5.17,"af947d",2)
	home(395.82,208.08,13.88,.157,8.35,7.86,5.34,"989d98",0)
	home(402.39,201.00,11.74,-1.14,7.22,3.89,3.18,"c5b78f",1)
	# LN089 연장부. 선로 쪽 두 집의 등은 골목보다 낮고 산 쪽 집은 과수밭 위에 선다.
	home(407.42,192.78,10.18,.436,6.5,4.55,5.16,"d0b896",1)
	home(415.77,196.41,10.34,.42,8.46,5.11,5.35,"a5b3ab",0)
	home(406.62,211.43,15.48,-1.09,14.96,7.72,5.61,"d5c6a6",2)
	var plants := {}
	var green := HareBorder.new().build(false,false)
	var lemon := HareLemon.new().tree(false)
	rail_orchard(plants,green,lemon)
	drying_yard(plants,green)
	for mesh: ArrayMesh in plants:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = plants[mesh].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,plants[mesh][i])
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = batch
		patch.visibility_range_end = 87. if mesh==lemon else 48.
		patch.visibility_range_end_margin = 5.
		add_child(patch)
	# LN083을 마주한 B2184와 B2186, 뒤쪽 B2185의 본채와 별채.
	home(370.58,265.18,28.03,.277,3.26,1.89,2.58,"8c7860",1)
	home(376.98,268.49,28.51,.16,6.43,10.04,5.65,"cec3ac",2)
	home(383.39,278.31,30.94,.25,9.43,8.61,5.51,"b1a797",0)
	home(392.11,280.75,31.09,.25,6.83,8.43,3.23,"9a7a68",1)
	orchard()
	kitchen_orchard()
	glazing()
	finish_parts()
	finish_tubes(pipes)

# 생활 공간은 난간 바깥쪽에 둔다. 층이 다른 두 집 사이 빨래터와 낮은 밭.
func drying_yard(plants: Dictionary,green: ArrayMesh) -> void:
	var pose := Transform3D(Basis(Vector3.UP,.39),Vector3(397.12,11.97,-197.64))
	piece(pose*Vector3(0,-2.12,0),Vector3(6.55,4.21,5.37),"79766d",pose.basis)
	for i in 17:
		piece(pose*Vector3(0,-.014,(i-8)*.316),Vector3(6.58,.063,.308),
			"9c9586" if i%4 else "a09b8a",pose.basis)
	# 강관에 걸친 이불. 창가와 같은 천의 굽힘과 바람을 쓴다.
	var line := preload("res://world/districts/school/GymBalcony.gd").new()
	add_child(line)
	line.transform = pose*Transform3D(Basis(Vector3.UP,PI),Vector3(0,.86,.04))
	for side: float in [-1.,1.]:
		var p := Vector3(side*1.76,0,-.865)
		line.piece(p-Vector3.UP*.74,Vector3(.28,.216,.74),"807d76")
		line.piece(p+Vector3.UP*.17,Vector3(.056,1.92,.056),"798887")
		line.piece(p+Vector3.UP*1.03,Vector3(.088,.072,.18),"456463")
	line.piece(Vector3(0,1.044,-.865),Vector3(4.14,.044,.044),"879696")
	line.drape(-.83,1.3,1.37,.079,Color("eee6d7"),Color("617e94"))
	line.drape(.36,.79,1.05,.054,Color("a8c4c1"),Color("46637b"))
	line.drape(1.22,.61,.87,.048,Color("efc5a1"),Color("b8604a"))
	line.finish_parts()
	for child: GeometryInstance3D in line.get_children():
		child.visibility_range_end = 47.
	var blooms := HareBorder.new().build(true,false)
	for i in 2:
		var bed := pose*Vector3(0,-.17-i*.36,3.22+i*1.03)
		piece(bed-Vector3.UP*1.87,Vector3(6.55,3.74,1.05),"706247",pose.basis)
		for j in 11:
			piece(bed+pose.basis*Vector3((j-5)*.594,-.21,.493),Vector3(.584,.62,.193),
				"79766d" if j%3 else "93897b",pose.basis)
		for j in 21:
			plant_at(plants,blooms if (j+3*i)%8<3 else green,
				bed+pose.basis*Vector3((j-10)*.302,-.02,.21*sin(j*2.5)),
				2.37*j,(1.19+.32*sin(j*1.67+i)))
	# 높은 집 기초와 아래 부엌 사이를 받치는 계단식 돌담
	var slope := Transform3D(Basis(Vector3.UP,.48),Vector3(406.92,13.22,-200.62))
	for i in 5:
		var center := slope*Vector3(0,.24*i,-i*.91)
		piece(center-Vector3.UP*3.67,Vector3(5.57,7.34,.927),"79766d",slope.basis)
		piece(center,Vector3(5.59,.076,.95),"706247",slope.basis)
		piece(center+slope.basis.z*.427,Vector3(5.64,.156,.114),"93897b",slope.basis)
		for j in 9:
			plant_at(plants,green if i%2 or j%5<2 else blooms,
				center+slope.basis*Vector3((j-4)*.46,.036,.15*cos(j*3.)),
				i+j*1.66,(1.14+.22*cos(j*2.7)))

func plant_at(plants: Dictionary,mesh: ArrayMesh,p: Vector3,angle: float,factor: float) -> void:
	if not plants.has(mesh):
		plants[mesh] = []
	plants[mesh].append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*factor),p))

func rail_orchard(plants: Dictionary,herbs: ArrayMesh,lemon: ArrayMesh) -> void:
	# 철길 골목 끝 난간과 같은 방향으로 밭고랑을 놓는다.
	var pose := Transform3D(Basis(Vector3.UP,.542),Vector3(409.96,14.37,-198.85))
	for i in 3:
		var x := 1.51+i*2.38
		var y := -.39+i*.24
		var center := pose*Vector3(x,y,-2.82)
		piece(center-Vector3.UP*5.,Vector3(2.39,9.98,7.96),"79766d",pose.basis)
		piece(center,Vector3(2.39,.14,7.96),"706247",pose.basis)
		for j in 3:
			plant_at(plants,lemon,
				pose*Vector3(x+.16*sin(j+i),y+.05,.02-2.45*j),
				i*1.18+j*2.41,(1.02+.17*sin(3.74*i+2.*j)))
		for j in 15:
			plant_at(plants,herbs,
				pose*Vector3(x-.94+.105*sin(j*2.),y+.06,.98-j*.511),
				i+j*2.41,(.68+.38*sin(j*1.67)))
		for j in 13:
			piece(pose*Vector3(x-1.17,y-.024,.858-j*.608),Vector3(.158,.32,.596),
				"93897b" if j%3 else "817967",pose.basis)

func home(x: float,north: float,level: float,angle: float,w: float,d: float,h: float,paint: String,style: int,collect_rain := false) -> void:
	finishes[paint] = true
	var pose := Transform3D(Basis(Vector3.UP,angle),Vector3(x,level,-north))
	var model := preload("res://world/districts/harbor/SailRow.gd").new()
	model.house(-w*.5,w*.5,d*.5,-d*.5,0,h,paint,style)
	# 철길 쪽에서 기초 아래가 보이지 않도록 돌축대를 원경 지면 아래까지 내린다.
	model.piece(Vector3(0,-4.18,0),Vector3(w+.026,5.78,d+.026),"79766d")
	model.piece(Vector3(0,-.23,-d*.5-.026),Vector3(w+.08,.16,.11),"979287")
	for i in range(maxi(1,floori(w/2.7))):
		var p := Vector3((i-(maxi(1,floori(w/2.7))-1)*.5)*2.5,1.23,-d*.5)
		model.window(p,Vector3.FORWARD,1.33,.89,true)
		if h>4.:
			model.window(p+Vector3.UP*2.12,Vector3.FORWARD,1.72,1.24,false)
	# 철길에서 보이는 뒷지붕 물받이와 수직 홈통
	if x>397. and north<202.:
		var z := -d*.5-.43
		var lip := h-.43*minf(.34,2.55/d)-.067
		model.tube(model.pipes,Vector3(0,lip,z),.072,w+.33,METAL,PI*.5)
		var down := Vector3(-w*.5+.127,lip,z)
		var elbow := Vector3(down.x,lip-.468,-d*.5-.088)
		model.tube(model.pipes,down-Vector3.UP*.057,.093,.153,DARK)
		model.span(down-Vector3.UP*.097,elbow,.089,.088,METAL)
		model.tube(model.pipes,elbow-Vector3.UP*(elbow.y+.25)*.5,.046,elbow.y+.25,METAL)
		for j in 3:
			model.piece(Vector3(elbow.x,elbow.y*(j+.5)/3.,elbow.z+.023),Vector3(.117,.044,.161),DARK)
	if collect_rain:
		rain_barrel(model,w,d,h)
	merge_parts(model.pieces,pieces,pose)
	merge_parts(model.pipes,pipes,pose)
	model.free()

# B2195 부엌채. 밭으로 나온 물통까지 뒤쪽 물받이를 잇는다.
func rain_barrel(model: Node, w: float,d: float,h: float) -> void:
	var spout := Vector3(-w*.5-.055,h-.18,-d*.5-.43)
	model.tube(model.pipes,spout+Vector3.RIGHT*(w*.5+.055),.065,w+.24,METAL,PI*.5)
	var elbow := Vector3(-w*.5-.142,h-.54,-d*.5+.211)
	model.tube(model.pipes,spout-Vector3.UP*.063,.084,.14,METAL)
	model.span(spout-Vector3.UP*.097,elbow,.086,.082,METAL)
	var foot := Vector3(-w*.5-.51,-.19,elbow.z)
	model.piece(foot-Vector3.UP*.46,Vector3(.87,.92,.86),STONE)
	model.piece(foot+Vector3.UP*.022,Vector3(.91,.065,.9),"ada595")
	var lid := foot+Vector3.UP*.91
	model.tube(model.pipes,foot+Vector3.UP*.478,.346,.85,"486460")
	for offset: float in [.107,.275,.713,.883]:
		model.tube(model.pipes,foot+Vector3.UP*offset,.359,.034,"69827c")
	model.tube(model.pipes,lid,.367,.045,"324846")
	model.tube(model.pipes,lid+Vector3.UP*.028,.164,.043,METAL)
	var bend := Vector3(elbow.x,lid.y+.33,elbow.z)
	model.tube(model.pipes,(elbow+bend)*.5,.048,elbow.y-bend.y,METAL)
	model.span(bend,lid,.089,.089,METAL)
	for y: float in [1.27,2.31]:
		model.piece(Vector3(elbow.x+.054,y,elbow.z),Vector3(.236,.04,.113),DARK)
	model.tube(model.pipes,foot+Vector3(-.39,.186,0),.024,.142,"a99258",PI*.5)
	model.tube(model.pipes,foot+Vector3(-.45,.15,0),.021,.09,"a99258")
	model.piece(foot+Vector3(-.416,.23,0),Vector3(.046,.03,.092),RUST)

func merge_parts(source: Dictionary,target: Dictionary,pose: Transform3D) -> void:
	for tint: String in source:
		if not target.has(tint):
			target[tint] = []
		for part: Transform3D in source[tint]:
			target[tint].append(pose*part)

# 비탈 배수 방향을 따라 밭을 세 단으로 나누고 좁은 흙길을 두 군데 남긴다.
func orchard() -> void:
	for i in range(3):
		var a := Vector3(366.94-i*.53,13.75+i*.18,-193.13-i*4.72)
		var b := a+Vector3(8.98,.50,-1.23)
		for j in range(17):
			if (j in [4,5] and i!=1) or (j in [12,13] and i==1):
				continue
			var p := a.lerp(b,j/17.)
			var q := a.lerp(b,(j+1)/17.)
			span(p-Vector3.UP*.39,q-Vector3.UP*.39,.32,1.03,["787369","817967","757267"][j%3])
			span(p+Vector3.UP*.14,q+Vector3.UP*.14,.36,.076,"a09b8a")
	# 낡은 농기구 창고 자리 B2590
	var c := Vector3(372.61,13.76,-188.61)
	var frame := Basis(Vector3.UP,-.039)
	piece(c+Vector3.UP*.85,Vector3(2.31,2.29,1.51),"797b70",frame)
	for i in range(23):
		piece(c+frame*Vector3(-1.1+i*.1,1.,.759),Vector3(.026,1.94,.022),"909181",frame)
	piece(c+Vector3.UP*2.04,Vector3(2.66,.104,1.94),"554f48",frame*Basis(Vector3.RIGHT,.11))
	for i in range(2):
		var p := c+frame*Vector3(i*.61-.31,.89,.791+i*.046)
		piece(p,Vector3(.62,1.78,.061),"5f6158",frame)
		piece(p+frame*Vector3(0,.48,.04),Vector3(.52,.52,.038),"9eaca1",frame)
		piece(p+frame*Vector3((1-2*i)*.24,-.07,.062),Vector3(.027,.21,.032),"292c2a",frame)

# B2195 뒤뜰의 등고선에 쌓은 낮은 돌단. 두 줄은 돌 사이가 엇갈린다.
func kitchen_orchard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2195
	for ends: Vector2 in [Vector2(353.27,356.98),Vector2(357.84,362.6)]:
		var tilt := .031 if ends.x<357. else -.04
		var band := Basis(Vector3.UP,tilt)
		var center := (ends.x+ends.y)*.5
		piece(Vector3(center,19.88,-233.02-(center-357.4)*tilt),Vector3(ends.y-ends.x-.06,.94,.39),"79766d",band)
		for row in range(2):
			var x := ends.x
			while x<ends.y-.001:
				var w := rng.randf_range(.38,.68)
				if x==ends.x and row==1:
					w = .28
				if x+w>ends.y-.25:
					w = ends.y-x
				var mid := x+w*.5
				var z := -233.02-(mid-357.4)*tilt
				var h := 20.426-row*.268+.018*(mid-357.4)
				piece(Vector3(mid,h,z+row*.064),Vector3(w-.009,.261,rng.randf_range(.44,.56)),
					["857e71","79766d","93897b","807d76"][rng.randi_range(0,3)],band)
				x += w
	# 양쪽 담 사이에 들어가는 밭 디딤돌은 흙 속까지 묻는다.
	for i in range(5):
		piece(Vector3(357.41,19.548+.173*i,-232.02-.369*i),Vector3(.87,.668,.41),
			"79766d" if i%2 else "999383")

# 창틀 안쪽의 유리만 한 메시로 묶어 집마다 커튼의 길이와 비치는 하늘을 달리한다.
func glazing() -> void:
	var panes := SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for tint: String in [GLASS,FROST]:
		for frame: Transform3D in pieces[tint]:
			var axes := frame.basis
			var seed := ((index*43)%97+.5)/97.
			var kind := 4 if tint==FROST else (2 if index%9==0 else 0)
			for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
				panes.set_color(Color(seed,axes.x.length()/6.,axes.y.length()/4.))
				panes.set_normal(axes.z.normalized())
				panes.set_uv(uv+Vector2(kind,0))
				panes.add_vertex(frame*Vector3(uv.x-.5,uv.y-.5,.5))
			index += 1
		pieces.erase(tint)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/Window.gdshader")
	panes.set_material(glass)
	var windows := MeshInstance3D.new()
	windows.mesh = panes.commit()
	add_child(windows)
