extends "res://world/districts/east/TinRow.gd"
## 자갈 공터 서쪽의 흰 회벽 이층집. N077·N073·N081 사진에서 두 지점의 방향을 맞대어 자리와 폭을 쟀다.
## x는 공터 쪽 앞면의 남쪽 모서리에서 북으로, z는 공터(동) 쪽이다. 1층이 남북으로 더 넓고 그 위 남쪽이 발코니다.
## 서쪽과 북쪽 면, 집 속은 사진에 없어 앞면에 맞춰 지어냈다.
const HOME_AT := Vector3(293.56,0,-189.42)
const HOME_X := Vector3(-.3351,0,-.9422)
const DEEP := 10.0
const WIDE := 7.05
const UP0 := 2.42
const UP1 := 6.45
const MID_X := 4.43
const LOW_TOP := 25.05
const WALL_TOP := 27.80
const TOP_Y := 28.78
const SLOPE := .47
const LIME := "eceef0"
const CREAM_BOARD := "c3bbad"
const TAN_STEEL := "7d7465"
const ROOF_EDGE := "4d4338"

func build_home(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 90
	gear = HareStreetProps.new()
	gear.name = "LotHomeGear"
	add_child(gear)
	frame(HOME_AT,HOME_X)
	home_walls()
	home_roof()
	home_front()
	home_deck()
	home_back()
	close("LotHome_")
	wall = Transform3D.IDENTITY
	home_garden()
	close("LotGarden_")
	finish_tubes(tubes,10)
	gear.finish()

# 구멍을 낸 벽 한 면. holes는 Rect2들이고 면의 정면은 face의 +z다.
func plain_face(face: Transform3D,poly: PackedVector2Array,mat: Material,title: String,holes := []) -> void:
	var xs := [-99.,99.]
	var ys := [-99.,99.]
	for h: Rect2 in holes:
		xs.append_array([h.position.x,h.end.x])
		ys.append_array([h.position.y,h.end.y])
	xs.sort()
	ys.sort()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xs.size()-1:
		for j in ys.size()-1:
			var r := Rect2(xs[i],ys[j],xs[i+1]-xs[i],ys[j+1]-ys[j])
			if r.size.x<.001 or r.size.y<.001 or holes.any(func(h: Rect2) -> bool: return h.has_point(r.get_center())):
				continue
			for part: PackedVector2Array in Geometry2D.intersect_polygons(poly,PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						tool.set_normal(face.basis.z)
						tool.set_uv(Vector2(p.x,-p.y))
						tool.add_vertex(face*Vector3(p.x,p.y,0))
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)

func gable(x: float) -> float:
	return TOP_Y-.05-SLOPE*absf(x-MID_X)

func home_walls() -> void:
	var lime := gen("p_plaster_smooth",1.7,true,LIME)
	lime.normal_scale = .6
	var east := wall
	var west := wall*Transform3D(Basis(Vector3.UP,PI),Vector3(WIDE,0,-DEEP))
	var south := wall*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(0,0,-DEEP))
	var north := wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(WIDE,0,0))
	plain_face(east,box_poly(0,21.0,WIDE,LOW_TOP),lime,"HomeEastLow",[Rect2(1.30,23.0,3.45,1.32),Rect2(4.86,23.0,.66,.92)])
	var peak := PackedVector2Array([Vector2(UP0,LOW_TOP),Vector2(UP1,LOW_TOP),Vector2(UP1,gable(UP1)),Vector2(MID_X,gable(MID_X)),Vector2(UP0,gable(UP0))])
	plain_face(east,peak,lime,"HomeEastHigh",[Rect2(2.93,26.0,1.68,1.18)])
	plain_face(west,box_poly(0,21.0,WIDE,LOW_TOP),lime,"HomeWestLow",[Rect2(1.4,22.9,1.7,1.1)])
	var rear := PackedVector2Array()
	for p in peak:
		rear.append(Vector2(WIDE-p.x,p.y))
	plain_face(west,rear,lime,"HomeWestHigh",[Rect2(2.0,26.0,1.6,1.1)])
	plain_face(south,box_poly(0,21.0,DEEP,LOW_TOP),lime,"HomeSouthLow",[Rect2(1.2,23.0,1.7,1.1),Rect2(5.3,22.4,2.5,1.9)])
	plain_face(north,box_poly(0,21.0,DEEP,LOW_TOP),lime,"HomeNorthLow",[Rect2(2.4,23.2,1.6,.9),Rect2(6.4,23.2,1.0,.8)])
	plain_face(south*Transform3D(Basis.IDENTITY,Vector3(0,0,-UP0)),box_poly(0,LOW_TOP,DEEP,gable(UP0)),lime,"HomeSouthHigh")
	plain_face(north*Transform3D(Basis.IDENTITY,Vector3(0,0,UP1-WIDE)),box_poly(0,LOW_TOP,DEEP,gable(UP1)),lime,"HomeNorthHigh",[Rect2(1.4,26.1,1.6,1.0),Rect2(6.0,26.1,1.6,1.0)])
	# 창 안쪽을 막는 어두운 몸체와 시멘트 기초
	prism([at(.30,-.30),at(WIDE-.30,-.30),at(WIDE-.30,-DEEP+.30),at(.30,-DEEP+.30)],21.0,LOW_TOP-.1,"2a2825")
	prism([at(UP0+.30,-.30),at(UP1-.30,-.30),at(UP1-.30,-DEEP+.30),at(UP0+.30,-DEEP+.30)],LOW_TOP-.1,27.6,"2a2825")
	prism([at(-.04,.04),at(WIDE+.04,.04),at(WIDE+.04,-DEEP-.04),at(-.04,-DEEP-.04)],20.4,21.75,"s#8e8a80")

func home_roof() -> void:
	const EAVE := .58
	const VERGE := .72
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := Color(.150,.150,.152)
	var steep := Vector2(1.,SLOPE).normalized()
	var ridge := TOP_Y+.10
	var long := DEEP+2.*VERGE
	var half := (UP1-UP0)*.5+EAVE
	pantiles(tool,wall*Vector3(MID_X,ridge,VERGE),wall.basis*Vector3.FORWARD,wall.basis*Vector3(steep.x,-steep.y,0),long,half/steep.x,8,PackedVector2Array(),ink,.35)
	pantiles(tool,wall*Vector3(MID_X,ridge,-DEEP-VERGE),wall.basis*Vector3.BACK,wall.basis*Vector3(-steep.x,-steep.y,0),long,half/steep.x,8,PackedVector2Array(),ink,.35)
	# 북쪽 1층 위로 내민 작은 기와 처마
	pantiles(tool,wall*Vector3(UP1,25.42,.55),wall.basis*Vector3.FORWARD,wall.basis*Vector3(.94,-.34,0),DEEP+1.1,1.45,8,PackedVector2Array(),ink,.35)
	tiled(tool,"HomeTiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(CREAM_BOARD)
	board.roughness = .85
	for side: float in [-1.,1.]:
		var x1 := MID_X+side*half
		var y1 := ridge-.06-SLOPE*half
		var under := [Vector3(MID_X,ridge-.06,VERGE),Vector3(MID_X,ridge-.06,-DEEP-VERGE),Vector3(x1,y1,-DEEP-VERGE),Vector3(x1,y1,VERGE)]
		sheet([[under,[Vector2(0,0),Vector2(12,0),Vector2(12,3),Vector2(0,3)]]] if side<0. else turned([[under,[Vector2(0,0),Vector2(12,0),Vector2(12,3),Vector2(0,3)]]]),board,"HomeSoffit")
		# 박공 널과 그 위의 짙은 기와 옆면
		for z: float in [VERGE-.02,-DEEP-VERGE+.02]:
			var a := Vector3(MID_X,ridge-.10,z)
			var c := Vector3(x1,y1-.04,z)
			var turn := wall.basis*Basis(Vector3.BACK,-side*atan(SLOPE))
			piece(wall*((a+c)*.5),Vector3(a.distance_to(c)+.02,.13,.035),CREAM_BOARD,turn)
			piece(wall*((a+c)*.5+Vector3.UP*.095),Vector3(a.distance_to(c)+.04,.07,.07),ROOF_EDGE,turn)
		b(x1,y1-.03,-DEEP*.5,.03,.10,long,CREAM_BOARD)
		gutter(Vector3(x1+side*.05,y1-.05,VERGE),Vector3(x1+side*.05,y1-.09,-DEEP-VERGE),.05,"6b5c4a")
		# 드문드문한 처마 서까래와 도리 끝
		for x: float in [MID_X+side*.02,MID_X+side*1.02,MID_X+side*2.0]:
			b(x,ridge-.17-SLOPE*absf(x-MID_X),VERGE*.5-.02,.09,.11,VERGE,CREAM_BOARD)
	b(UP1+.70,25.05,-DEEP*.5,1.40,.03,DEEP+1.0,CREAM_BOARD)
	b(UP1+1.38,24.98,-DEEP*.5,.03,.12,DEEP+1.1,CREAM_BOARD)
	b(UP1+.70,25.05,.55,1.40,.10,.03,CREAM_BOARD)
	# 용마루
	for i in 3:
		b(MID_X,ridge+.035+i*.038,-DEEP*.5,.25-.03*i,.032,long+.02-.02*i,["4b4a49","565452","454443"][i])
	for i in 38:
		var z := lerpf(VERGE-.12,-DEEP-VERGE+.12,i/37.)
		var tint: String = ["4a4847","53514f"][i%2]
		tube(tubes,wall*Vector3(MID_X,ridge+.150,z),.072,.30,tint)
		tubes[tint][-1] = wall*Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.072,.30,.072)),Vector3(MID_X,ridge+.145,z))
	b(MID_X,ridge+.12,VERGE+.02,.20,.26,.07,"454443")

# 얇은 지붕을 인 가리개. 밑은 크림빛 널이고 받침이 띄엄띄엄 있다.
func hood(x0: float,x1: float,y: float,out: float) -> void:
	var turn := wall.basis*Basis(Vector3.RIGHT,.13)
	piece(wall*Vector3((x0+x1)*.5,y+.045,out*.5),Vector3(x1-x0,.035,out+.03),ROOF_EDGE,turn)
	piece(wall*Vector3((x0+x1)*.5,y+.005,out*.5),Vector3(x1-x0-.05,.05,out-.02),CREAM_BOARD,turn)
	b((x0+x1)*.5,y-.055*out/.7,out,x1-x0,.075,.028,CREAM_BOARD)
	var count := maxi(2,roundi((x1-x0)/.95))
	for i in count:
		b(lerpf(x0+.28,x1-.28,float(i)/(count-1)),y-.055,out*.5,.055,.07,out-.06,CREAM_BOARD)

func home_front() -> void:
	const BRONZE := "4e4a40"
	deep_window(2.93,26.0,4.61,27.18,BRONZE,"474d45")
	hood(2.72,4.88,27.42,.55)
	b(MID_X-.06,28.02,.0,.34,.30,.05,"5b4030")
	for i in 3:
		b(MID_X-.06,27.93+i*.09,.03,.28,.02,.03,"3a2a20")
	hood(-.15,3.35,25.24,.66)
	hood(1.12,6.15,24.52,.78)
	b(3.62,24.74,.06,.24,.20,.14,"6b4632")
	# 아래층의 긴 창과 앞에 댄 세로 살
	flat_pane(1.30,23.0,4.75,24.32,-.09,"3d423e",.18)
	for x: float in [1.30,4.75]:
		b(x,23.66,.01,.06,1.38,.10,"6c6258")
	for y: float in [23.0,24.32]:
		b(3.02,y,.01,3.50,.06,.10,"6c6258")
	for x: float in [2.16,3.02,3.88]:
		b(x,23.66,-.05,.05,1.30,.04,"58524a")
	for i in 43:
		b(1.36+i*.080,23.62,.075,.026,1.24,.030,["7d7267","73695e","857a6e"][(i*7)%3])
	for y: float in [23.12,24.10]:
		b(3.02,y,.055,3.42,.035,.02,"6c6258")
	deep_window(4.86,23.0,5.52,23.92,"8d887c","5e6963")
	# 벽을 타고 내려오는 홈통
	pipe_at([Vector3(UP0+.10,27.5,.05),Vector3(UP0+.10,25.32,.05)],.030,"d8cfbd")
	pipe_at([Vector3(UP1+.12,27.35,.12),Vector3(UP1-.10,27.0,.05),Vector3(UP1-.10,25.45,.05)],.030,"d8cfbd")
	pipe_at([Vector3(WIDE-.12,24.9,.06),Vector3(WIDE-.12,21.8,.06)],.030,"d8cfbd")
	pipe_at([Vector3(.18,24.95,.06),Vector3(.18,21.8,.06)],.030,"d8cfbd")

# 남쪽 발코니와 물결 플라스틱 지붕
func home_deck() -> void:
	const RED := "6e4230"
	const END := -7.6
	b(1.10,LOW_TOP+.10,END*.5,2.95,.20,-END,"c9bda6")
	b(1.10,LOW_TOP+.215,END*.5,2.85,.03,-END-.06,"8c877c")
	# 나무 난간
	var rail := [Vector3(2.36,25.27,-.10),Vector3(-.30,25.27,-.10),Vector3(-.30,25.27,END+.05)]
	for k in 2:
		var a: Vector3 = rail[k]
		var c: Vector3 = rail[k+1]
		for h: float in [.12,.92]:
			bar(a+Vector3.UP*h,c+Vector3.UP*h,.055,RED if k==0 else TAN_STEEL)
		var count := roundi(a.distance_to(c)/.13)
		for i in count+1:
			var p := a.lerp(c,float(i)/count)
			b(p.x,p.y+.52,p.z,.032,.78,.032,RED if k==0 else TAN_STEEL)
	# 붉은 갈색 덧문이 닫힌 방 앞
	for i in 4:
		b(UP0-.03,26.28,-1.45-i*.92,.05,1.92,.90,["6#744331","6#6a3d2c"][i%2])
	b(UP0-.04,27.28,-2.83,.09,.08,3.8,"5d3a29")
	# 기둥과 서까래, 반투명한 골판
	var high := Vector3(UP0-.05,27.62,0)
	var low := Vector3(-1.05,26.42,0)
	for z: float in [-.12,-2.6,-5.1,END+.1]:
		var p := low.lerp(high,.24)
		b(p.x,(25.27+p.y)*.5,z,.065,p.y-25.27,.065,TAN_STEEL)
	for t: float in [.02,.24,.62,.98]:
		var p := low.lerp(high,t)
		b(p.x,p.y-.05,END*.5+.05,.05,.075,-END+.55,TAN_STEEL)
	for i in 10:
		var z := lerpf(.30,END-.18,i/9.)
		bar(low+Vector3(0,.01,z),high+Vector3(0,.01,z),.04,TAN_STEEL)
	var film := StandardMaterial3D.new()
	film.albedo_color = Color(.70,.73,.75,.62)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.roughness = .35
	film.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := high-low
	var up := along.cross(Vector3.FORWARD).normalized()
	if up.y<0.:
		up = -up
	const STEP := .016
	var count := ceili((-END+.55)/STEP)
	for i in count:
		var z0 := .32-i*STEP
		var z1 := z0-STEP
		var q := [low+up*(.045+.009*sin(i*TAU/4.)),high+up*(.045+.009*sin(i*TAU/4.)),high+up*(.045+.009*sin((i+1)*TAU/4.)),low+up*(.045+.009*sin((i+1)*TAU/4.))]
		var z := [z0,z0,z1,z1]
		for k: int in [0,1,2,0,2,3]:
			tool.add_vertex(wall*((q[k] as Vector3)+Vector3(0,0,z[k])))
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "HomeFilm"
	node.mesh = tool.commit()
	node.material_override = film
	node.visibility_range_end = 90.
	add_child(node)

# 사진에 없는 세 면의 창. 앞면과 같은 새시를 달았다.
func home_back() -> void:
	const BRONZE := "4e4a40"
	var front := wall
	wall = front*Transform3D(Basis(Vector3.UP,PI),Vector3(WIDE,0,-DEEP))
	deep_window(1.4,22.9,3.1,24.0,BRONZE,"4d5853")
	deep_window(2.0,26.0,3.6,27.1,BRONZE,"4d5853")
	hood(1.8,3.8,27.32,.5)
	hood(1.2,3.3,24.25,.5)
	wall = front*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(0,0,-DEEP))
	deep_window(1.2,23.0,2.9,24.1,BRONZE,"4d5853")
	deep_window(5.3,22.4,7.8,24.3,BRONZE,"4d5853",4)
	hood(1.0,3.1,24.35,.5)
	wall = front*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(WIDE,0,0))
	deep_window(2.4,23.2,4.0,24.1,BRONZE,"4d5853")
	deep_window(6.4,23.2,7.4,24.0,BRONZE,"4d5853")
	wall = wall*Transform3D(Basis.IDENTITY,Vector3(0,0,UP1-WIDE))
	deep_window(1.4,26.1,3.0,27.1,BRONZE,"4d5853")
	deep_window(6.0,26.1,7.6,27.1,BRONZE,"4d5853")
	wall = front

# 담과 집 사이의 좁은 마당. 북쪽은 신사 비탈을 받친 낮은 석축이 막는다.
func home_garden() -> void:
	const LEVEL := 22.52
	const BACK := [Vector2(280.6,195.2),Vector2(284.6,196.4),Vector2(288.2,197.7),Vector2(290.2,198.8),Vector2(291.95,200.7)]
	var inner := func(x: float,z: float) -> Vector2:
		var p := Transform3D(Basis(HOME_X,Vector3.UP,HOME_X.cross(Vector3.UP)),HOME_AT)*Vector3(x,0,z)
		return Vector2(p.x,-p.z)
	var ring := PackedVector2Array(HOME_EDGE)
	for i in range(BACK.size()-2,-1,-1):
		ring.append(BACK[i])
	for p: Vector2 in [Vector2(WIDE-.1,-DEEP-1.2),Vector2(WIDE-.1,-.1),Vector2(-.02,-.1)]:
		ring.append(inner.call(p.x,p.y))
	var blotch := FastNoiseLite.new()
	blotch.seed = 9
	blotch.frequency = .8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CELL := .5
	for ix in 34:
		for iy in 28:
			var from := Vector2(279.5+ix*CELL,187.5+iy*CELL)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ring,PackedVector2Array([from,from+Vector2(CELL,0),from+Vector2(CELL,CELL),from+Vector2(0,CELL)])):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						var v := .56+.16*blotch.get_noise_2d(p.x,p.y)
						tool.set_color(Color(v,v*.96,v*.86))
						tool.set_uv(p)
						tool.add_vertex(Vector3(p.x,LEVEL+.05*blotch.get_noise_2d(p.x*2.,p.y*2.),-p.y))
	tool.generate_normals()
	tool.generate_tangents()
	var soil := gen("p_soil_weedy",1.6,true)
	soil.vertex_color_use_as_albedo = true
	soil.vertex_color_is_srgb = true
	var node := MeshInstance3D.new()
	node.name = "LotGarden"
	node.mesh = tool.commit()
	node.material_override = soil
	add_child(node)
	# 집 남쪽 벽과 골목 석축 위 화단 사이의 빈 땅
	prism([Vector2(284.85,183.84),Vector2(294.95,188.44),Vector2(294.09,189.97),Vector2(283.71,186.34)],20.8,21.39,"s#6b6455")
	prism([Vector2(280.2,192.9),Vector2(281.9,193.5),Vector2(284.3,186.0),Vector2(282.6,185.4)],20.8,21.39,"s#6b6455")
	prism([Vector2(279.8,192.8),Vector2(280.9,193.0),Vector2(281.0,194.6),Vector2(279.8,194.4)],20.8,21.37,"s#6b6455")
	prism([Vector2(283.0,184.9),Vector2(284.9,183.8),Vector2(284.9,186.0),Vector2(283.0,186.0)],20.8,21.37,"s#6b6455")
	# 남쪽 끝을 막은 턱. 골목 석축 위 땅이 한 단 낮다.
	var a: Vector2 = inner.call(-.02,.05)
	var c := (HOME_EDGE[0] as Vector2)+Vector2(-.12,.06)
	span(Vector3(a.x,LEVEL-.50,-a.y),Vector3(c.x,LEVEL-.50,-c.y),.14,1.12,"s#85827a")
	var face := CarvedWall.new(BACK,BACK.map(func(_p: Vector2) -> float: return LEVEL-.2),[24.0,24.1,24.2,24.35,24.75],-1.,.16,377,.15)
	face.tones = ["8f8675","827a6b","9a917f","766f62"]
	face.mortar = .5
	face.mud = Color(.40,.38,.33)
	face.fill(.50,[],.010,.04)
	face.backing()
	face_up(face,"LotGardenWall")
	scan_over(get_child(-1),"step_granite",1.5,1.2)
	for i in BACK.size()-1:
		var tops := [24.0,24.1,24.2,24.35,24.75]
		span(Vector3(BACK[i].x,tops[i]+.02,-BACK[i].y),Vector3(BACK[i+1].x,tops[i+1]+.02,-BACK[i+1].y),.34,.08,"s#8f8b80")
	# 담 너머로 넘어온 누런 연두 떨기와 집 앞의 잔잎 떨기(N077·N081)
	var pale: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	var luck := RandomNumberGenerator.new()
	luck.seed = 21
	for item: Array in [[294.72,188.62,1.25],[294.35,189.0,1.0],[294.05,188.3,1.1],[293.3,187.7,.95],[292.5,187.4,1.05],[294.55,189.65,.8]]:
		pale.append(Transform3D(Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3(1.,.9,1.)*float(item[2])),Vector3(item[0],LEVEL-.10,-float(item[1]))))
	for item: Array in [[292.95,193.9,.55],[292.55,195.1,.7],[291.75,197.6,.9],[291.6,199.1,1.05],[290.6,198.0,.8]]:
		dark.append(Transform3D(Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3.ONE*float(item[2])),Vector3(item[0],LEVEL-.06,-float(item[1]))))
	HareBrush.scatter(self,"round",pale)
	HareBrush.scatter(self,"evergreen",dark)
