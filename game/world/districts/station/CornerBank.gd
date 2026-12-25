extends "res://world/buildings/Shop.gd"
## 역 앞 모퉁이의 돌벽 은행(潮見信金)과 그 옆 5층 건물(N382). 차도 쪽 앞면, 모서리를 깎은 면, 골목 쪽 옆면을 사진대로 짓는다.
## 뒷면과 옥상 안쪽은 사진에 없어 추정이다.
const BASE := 2.65
const LANE_END := Vector2(164.70,28.60)
const CORNER_LANE := Vector2(159.24,13.53)
const CORNER_ROAD := Vector2(156.84,13.65)
const ROAD_END := Vector2(148.99,21.77)
const REAR := Vector2(155.50,29.50)
const ROAD := Vector2(-.695,.719)
const DEEP := Vector2(.719,.695)
const WALL := 15.0
const STONE := "cut_9fa2a6"
const PALE := "smooth_a4a8ad"
const FOOT := "foot_8f9399"
const FRAME := "3a332d"
const PANE := "pane_2f383d"
const CHALK := "chalk_c9c9c2"
const IRON := "6d6f6c"
var grain: Texture2D
var pipes := {}
var home := Transform3D.IDENTITY

func part_material(tint: String) -> Material:
	var kind := tint.get_slice("_",0)
	var paint := tint.get_slice("_",1)
	if kind in ["stone","plain","chalk","smooth","cut","foot"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/AshlarFace.gdshader")
		mat.set_shader_parameter("tint",Color(paint))
		mat.set_shader_parameter("soot",Color("6b655c"))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("block",{"stone":Vector2(1.10,.36),"cut":Vector2(.92,.36),"foot":Vector2(1.10,.42)}.get(kind,Vector2.ZERO))
		mat.set_shader_parameter("grime",{"plain":.60,"smooth":.12,"cut":.10,"foot":.14}.get(kind,.42))
		return mat
	if kind=="pane":
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(paint)
		glass.roughness = .10
		glass.metallic_specular = .7
		return glass
	if kind=="rib":
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color(paint))
		tin.set_shader_parameter("pitch",.17)
		tin.set_shader_parameter("under",false)
		return tin
	return super.part_material(tint)

func build(concrete: Texture2D) -> void:
	grain = concrete
	load_type()
	stand(CORNER_ROAD,ROAD_END)
	road_front()
	stand(CORNER_LANE,CORNER_ROAD)
	cut_corner()
	stand(LANE_END,CORNER_LANE)
	lane_side(LANE_END.distance_to(CORNER_LANE))
	plain_back(ROAD_END,REAR)
	plain_back(REAR,LANE_END)
	roof()
	crown()
	sign_board()
	next_block()
	brown_house()
	forecourt()
	finish_parts()
	finish_tubes(pipes,14)

## 한 면의 좌표. x 는 바깥에서 볼 때 a 에서 b 쪽, z 는 바깥쪽이다.
func stand(a: Vector2,b: Vector2) -> void:
	var way := (b-a).normalized()
	home = Transform3D(Basis(Vector3(way.x,0,way.y),Vector3.UP,Vector3(-way.y,0,way.x)),Vector3(a.x,0,a.y))

func block(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
	piece(home*Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),tint,home.basis)

## 창 구멍을 남기고 벽을 채운다. 구멍은 가로 자리와 해발 높이의 네모다.
func wall(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,holes: Array,tint: String) -> void:
	var cuts := [x0,x1]
	for hole: Rect2 in holes:
		cuts.append_array([clampf(hole.position.x,x0,x1),clampf(hole.end.x,x0,x1)])
	cuts.sort()
	for i in cuts.size()-1:
		var left: float = cuts[i]
		var right: float = cuts[i+1]
		if right-left<.002:
			continue
		var gaps := []
		for hole: Rect2 in holes:
			if hole.position.x<=left+.001 and hole.end.x>=right-.001:
				gaps.append(Vector2(hole.position.y,hole.end.y))
		gaps.sort()
		var low := y0
		for gap: Vector2 in gaps:
			if gap.x>low:
				block(left,right,low,gap.x,z0,z1,tint)
			low = maxf(low,gap.y)
		if low<y1:
			block(left,right,low,y1,z0,z1,tint)

## 구멍 안의 창. 유리는 벽보다 물러나고 창살과 돌 창턱이 붙는다. blind 는 위에서 내린 차양의 비율.
func window(hole: Rect2,z: float,across: int,splits: Array,blind := 0.) -> void:
	var x0 := hole.position.x
	var x1 := hole.end.x
	var y0 := hole.position.y
	var y1 := hole.end.y
	block(x0,x1,y0,y1,z-.30,z-.24,PANE)
	if blind>0.:
		block(x0+.05,x1-.05,y1-(y1-y0)*blind,y1-.04,z-.242,z-.232,CHALK)
	for x: float in [x0+.03,x1-.03]:
		block(x-.03,x+.03,y0,y1,z-.26,z-.16,FRAME)
	for y: float in [y0+.03,y1-.03]:
		block(x0,x1,y-.03,y+.03,z-.26,z-.16,FRAME)
	for i in range(1,across):
		var x := lerpf(x0,x1,float(i)/across)
		block(x-.022,x+.022,y0,y1,z-.25,z-.18,FRAME)
	for t: float in splits:
		var y := lerpf(y0,y1,t)
		block(x0,x1,y-.02,y+.02,z-.25,z-.185,FRAME)
	block(x0-.10,x1+.10,y0-.13,y0,z-.26,z+.09,PALE)

const LOW := 9.0
func road_front() -> void:
	var l := CORNER_ROAD.distance_to(ROAD_END)
	# 모퉁이 바로 옆부터 세 칸이 이어지고 칸 사이에 세로 홈을 판 기둥이 선다(N400 H135, N391 H180).
	var bays := []
	var tops := []
	for i in 3:
		bays.append(Rect2(.85+3.45*i,6.7,2.85,5.35))
		for k in 2:
			tops.append(Rect2(.85+3.45*i+.62+.99*k,12.72,.62,1.55))
	var door := Rect2(1.45,BASE,1.55,2.65)
	wall(0.,l,BASE,WALL,-.30,.0,bays+tops+[door],STONE)
	for i in 6:
		window(tops[i],.0,1,[.5],[.35,.0,.2][i%3])
	for i in 3:
		var bay: Rect2 = bays[i]
		var mid := bay.get_center().x
		var high := Rect2(mid-.86,9.30,1.72,2.30)
		var low := Rect2(mid-.86,6.95,1.72,1.45) if i==0 else Rect2(mid-.17,7.45,.34,.46)
		wall(bay.position.x,bay.end.x,bay.position.y,bay.end.y,-.52,-.20,[high,low],STONE)
		window(high,-.20,2,[.68],.22)
		window(low,-.20,2 if i==0 else 1,[],.5 if i==0 else 0.)
		if i>0:
			for x: float in [mid-.90,mid+.86]:
				block(x,x+.04,6.95,8.40,-.22,-.17,PALE)
			block(mid-.90,mid+.90,8.36,8.42,-.22,-.15,PALE)
		block(bay.position.x-.14,bay.end.x+.14,bay.end.y-.02,bay.end.y+.20,-.05,.11,PALE)
	for x: float in [.70,3.70,7.15,10.60]:
		for k in 5:
			block(x+.045+.105*k,x+.105+.105*k,6.9,11.95,-.02,.035,PALE)
		block(x-.02,x+.60,11.95,12.10,-.02,.07,PALE)
	entry(door)
	notice_case(4.75)
	lines(l,true)

## 문 옆 벽에 매단 유리 안내함(N400 H135)
func notice_case(x: float) -> void:
	block(x,x+1.75,3.95,4.95,-.05,.14,"6d6f6c")
	block(x+.07,x+1.68,4.02,4.88,.14,.146,"d8d9c8")
	for i in 3:
		block(x+.16+.50*i,x+.56+.50*i,4.12,4.70,.146,.150,["c9d8b8","e6e2d2","d6cfb4"][i])
	for side: float in [x+.12,x+1.63]:
		block(side-.03,side+.03,3.0,3.95,-.02,.05,"6d6f6c")

## 아케이드 밑의 현금 창구 어귀. 안쪽이 밝고 문 옆에 안내판과 벽등이 있다.
func entry(door: Rect2) -> void:
	var x0 := door.position.x
	var x1 := door.end.x
	block(x0,x1,BASE,door.end.y,-1.35,-1.25,"5b5348")
	block(x0-.05,x0,BASE,door.end.y,-1.3,-.28,PALE)
	block(x1,x1+.05,BASE,door.end.y,-1.3,-.28,PALE)
	block(x0,x1,door.end.y-.08,door.end.y,-1.3,-.28,"d9d3c4")
	for i in 2:
		var x := x0+.12+.68*i
		block(x,x+.63,BASE+.12,BASE+2.30,-1.25,-1.20,FRAME)
		block(x+.06,x+.57,BASE+.20,BASE+2.22,-1.20,-1.19,"pane_6a6c60")
	block(x0,x1,BASE,BASE+.12,-1.3,.10,FOOT)
	block(.42,1.02,4.05,4.52,.0,.03,"dedbd2")
	for j in 4:
		block(.48,.48+.44*(1.-.13*(j%3)),4.13+.09*j,4.15+.09*j,.03,.033,"a8483e" if j==3 else "8a8a86")
	for x: float in [1.22,3.22]:
		block(x-.07,x+.07,4.55,5.05,.0,.14,"4a4540")
		block(x-.055,x+.055,4.60,5.00,.14,.15,"f2dfb0")

func cut_corner() -> void:
	var l := CORNER_LANE.distance_to(CORNER_ROAD)
	var x := l*.5-.36
	var holes := [Rect2(x,13.00,.72,1.45),Rect2(x-.04,10.00,.80,2.00),Rect2(x-.04,6.75,.80,1.95)]
	var poster := Rect2(1.18,3.86,.92,1.02)
	wall(.0,l,BASE,WALL,-.30,.0,holes+[poster],STONE)
	window(holes[0],.0,1,[.5],.4)
	window(holes[1],.0,1,[.55],.95)
	window(holes[2],.0,1,[.55],.95)
	# 모서리를 감싼 돌 차양. 아래로 갈수록 물러나는 턱이 겹친다(N402 H225).
	for step: Array in [[5.68,5.78,.34],[5.78,5.93,.50],[5.93,6.00,.44]]:
		block(-.10,l+.10,step[0],step[1],-.05,step[2],"smooth_74777a")
	# 야간 금고의 쇠 판
	block(.24,.92,3.92,4.50,-.02,.03,"9a9c9c")
	block(.29,.87,3.97,4.45,.03,.035,"5f625f")
	block(.33,.60,4.05,4.36,.035,.05,"c3c5c3")
	block(.64,.83,4.10,4.24,.035,.05,"e4e2da")
	block(.64,.83,4.29,4.38,.035,.045,"3b3d3e")
	block(.33,.83,4.40,4.44,.035,.04,"b59a4a")
	block(.06,.12,3.86,4.22,-.01,.015,"7d3a2c")
	# 빗물 홈통
	tube(pipes,home*Vector3(1.04,4.40,.09),.045,2.75,"9a958c")
	for y: float in [3.4,5.0]:
		block(.98,1.10,y,y+.04,-.01,.14,"85817a")
	# 유리 안쪽의 알림 그림. 글과 상표는 넣지 않는다.
	block(poster.position.x,poster.end.x,3.86,4.88,-.16,-.15,"7f9a4d")
	block(poster.position.x,poster.end.x,4.60,4.88,-.15,-.146,"b9c98c")
	block(poster.position.x,poster.end.x,3.86,3.97,-.15,-.145,"b23a3c")
	block(poster.position.x+.30,poster.position.x+.58,4.14,4.40,-.15,-.146,"c65a48")
	for e: float in [poster.position.x,poster.end.x]:
		block(e-.02,e+.02,3.84,4.90,-.10,.012,"a9a9a4")
	for y: float in [3.86,4.88]:
		block(poster.position.x,poster.end.x,y-.02,y+.02,-.10,.012,"a9a9a4")
	lines(l,false)

func lane_side(l: float) -> void:
	# 돌벽을 바로 파낸 두 층 높이의 긴 창과 그 위의 한 층 창(N402 H180·H225)
	var holes := []
	for i in 5:
		var mid := l-2.05-3.0*i
		holes.append(Rect2(mid-.62,4.25,1.24,3.60))
		holes.append(Rect2(mid-.62,9.25,1.24,2.35))
		for k in 2:
			holes.append(Rect2(mid-.80+.98*k,12.72,.62,1.55))
	wall(.0,l,BASE,WALL,-.34,.0,holes,STONE)
	for i in 5:
		window(holes[i*4],-.06,2,[.38],[.0,.0,.3][i%3])
		window(holes[i*4+1],-.06,2,[.36],[.0,.35,.2][i%3])
		for k in 2:
			window(holes[i*4+2+k],.0,1,[.5],[0.,.3,.55,.2][(i+k)%4])
	for x: float in [.30,l-.42]:
		tube(pipes,home*Vector3(x,8.8,.10),.055,12.2,"8b8578")
		for y: float in [4.4,8.2,12.0]:
			tube(pipes,home*Vector3(x,y,.10),.068,.07,IRON)
	lines(l,false)

## 밑돌과 층 사이 띠
func lines(l: float,road: bool) -> void:
	if road:
		for span_x: Array in [[-.02,1.45],[3.00,l]]:
			block(span_x[0],span_x[1],BASE-.2,BASE+.85,-.05,.17,FOOT)
	else:
		block(-.02,l+.02,BASE-.2,BASE+.85,-.05,.17,FOOT)
	block(-.03,l+.03,12.28,12.40,-.05,.10,PALE)
	block(-.05,l+.05,12.40,12.50,-.05,.16,PALE)

func plain_back(a: Vector2,b: Vector2) -> void:
	stand(a,b)
	var l := a.distance_to(b)
	block(.0,l,BASE,WALL,-.3,.0,STONE)
	block(-.03,l+.03,12.30,12.48,-.05,.12,PALE)
	for i in floori(l/3.):
		for y: float in [6.6,9.6,12.9]:
			var x := 1.2+3.*i
			block(x,x+1.1,y,y+1.4,.0,.02,PANE)
			for side: float in [x,x+.55,x+1.1]:
				block(side-.03,side+.03,y-.03,y+1.43,.0,.05,FRAME)
			block(x-.1,x+1.2,y-.13,y-.03,-.05,.09,PALE)

## 겹겹이 내민 처마 돌림띠. 모서리에서 옆면과 맞닿을 만큼 양 끝을 늘인다.
func crown() -> void:
	var ring := [CORNER_ROAD,ROAD_END,REAR,LANE_END,CORNER_LANE]
	for i in ring.size():
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i+1)%ring.size()]
		var before: Vector2 = ring[(i+ring.size()-1)%ring.size()]
		var after: Vector2 = ring[(i+2)%ring.size()]
		stand(a,b)
		var l := a.distance_to(b)
		var turn_a := tan(absf((a-before).angle_to(b-a))*.5)
		var turn_b := tan(absf((b-a).angle_to(after-b))*.5)
		for step: Array in [[14.72,14.86,.08],[14.98,15.16,.17],[15.16,15.36,.33],[15.36,15.54,.52],[15.54,15.80,.62],[15.80,15.90,.54]]:
			var out: float = step[2]
			block(-out*turn_a,l+out*turn_b,step[0],step[1],-.30,out,PALE)
		block(.0,l,15.90,16.22,-.55,-.25,PALE)

func roof() -> void:
	var ring := [CORNER_ROAD,ROAD_END,REAR,LANE_END,CORNER_LANE]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in ring.size():
		for p: Vector2 in [ring[(i+1)%ring.size()],ring[i],Vector2(156.5,21.5)]:
			tool.add_vertex(Vector3(p.x,15.62,p.y))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8f8a80")
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	add_child(node)
	# 옥상의 콘크리트 탑과 그 위를 두른 흰 가림판
	var at := Vector2(151.8,20.0)
	stand(at,at+ROAD)
	block(.35,4.5,15.6,17.5,-3.0,-.25,"plain_8b867d")
	block(.0,4.8,17.35,17.5,-3.3,.0,"55504a")
	block(.0,4.8,17.5,21.0,-3.3,.0,"rib_d9dcdc")
	block(-.03,4.83,20.95,21.05,-3.33,.03,"b9bcbc")
	for x: float in [.02,4.78]:
		block(x-.05,x+.05,17.4,21.0,-.05,.05,"c4c7c7")
	# 처마 뒤에 세운 깃대 둘
	stand(CORNER_ROAD,ROAD_END)
	for x: float in [1.35,2.45]:
		tube(pipes,home*Vector3(x,18.0,-.75),.032,4.8,"b9bab5")
		tube(pipes,home*Vector3(x,20.45,-.75),.055,.10,"c9b36a")
		block(x-.12,x+.12,15.6,15.9,-.87,-.63,IRON)

## 모퉁이 기둥에 받침 넷으로 매단 세로 간판
func sign_board() -> void:
	stand(CORNER_ROAD,ROAD_END)
	for y: float in [9.6,10.95,12.55,14.0]:
		block(.30,.48,y-.09,y+.09,-.05,.36,"6b5f52")
	block(.10,.68,8.95,14.75,.36,1.36,"e9e7e1")
	block(.08,.70,8.90,8.98,.34,1.38,"a9a9a4")
	block(.08,.70,14.72,14.80,.34,1.38,"a9a9a4")
	for z: float in [.36,1.36]:
		block(.08,.70,8.95,14.75,z-.02,z+.02,"b9b9b4")
	# 모퉁이로 걸어올 때와 멀어질 때 양쪽에서 읽힌다.
	for side: float in [-1.,1.]:
		var x := .39+side*.292
		var face := home.basis*Vector3(side,0,0)
		var turn := atan2(face.x,face.z)
		for i in 4:
			letter(["潮","見","信","金"][i],home*Vector3(x+side*.008,12.35-.93*i,.86),.74,"8c2f55",turn,110.)
		# 물결을 닮은 두 줄 표시
		for j in 2:
			for k in 2:
				var tip := home*Vector3(x+side*.004,13.72+.24*j,.86+(k-.5)*.30)
				piece(tip,Vector3(.008,.13,.36),["7d8488","a8546c"][j],home.basis*Basis(Vector3.RIGHT,.62*(1. if k==0 else -1.)))

## 은행 너머의 낮은 별채와 5층 건물. 옆벽에 작은 창이 세 줄, 차도 쪽에 난간벽을 두른 발코니가 있다.
func next_block() -> void:
	var front := Vector2(142.2,29.3)
	stand(ROAD_END,front)
	var gap := ROAD_END.distance_to(front)
	block(.1,gap,BASE,6.1,-6.,-.35,"smooth_8f9296")
	block(.1,gap,6.1,6.25,-6.05,-.28,"8f8a80")
	for i in 3:
		window(Rect2(.9+2.9*i,3.35,2.1,1.95),-.10,3,[])
	# 옆벽: a 에서 b 로 갈수록 차도에 가까워진다.
	var side := front+DEEP*11.
	stand(side,front)
	var holes := []
	# 가로로 긴 두 짝 창과 그 앞의 쇠 난간(N399 H225, N400 H180)
	for x: float in [1.9,5.2,8.4]:
		for level in 4:
			holes.append(Rect2(x-.80,6.75+2.72*level,1.60,1.18))
	wall(.0,11.,BASE,17.7,-.3,.0,holes,"smooth_a3a7ab")
	for i in holes.size():
		window(holes[i],.03,2,[],[.0,.4,.25,.6,.1][i*3%5])
		var hole: Rect2 = holes[i]
		for k in 2:
			block(hole.position.x-.04,hole.end.x+.04,hole.position.y+.12+.26*k,hole.position.y+.15+.26*k,.12,.15,"4b4f52")
		for k in 3:
			var x := hole.position.x+.80*k
			block(x-.015,x+.015,hole.position.y-.05,hole.position.y+.41,.0,.15,"4b4f52")
	block(-.05,11.08,17.7,17.86,-.35,.07,"8f918c")
	tube(pipes,home*Vector3(10.2,10.3,.08),.05,14.8,"a9aaa3")
	stand(front,front+ROAD*9.5)
	# 처마 밑은 넓은 셔터를 내린 술집 자리다(N433 H135).
	wall(.0,9.5,BASE,17.7,-.3,.0,[Rect2(.9,BASE,6.6,2.55)],"smooth_9a9ea2")
	block(.9,7.5,BASE,BASE+2.55,-.26,-.18,"rib_a39a80")
	block(.7,7.7,BASE+2.55,BASE+3.0,-.05,.16,"4a3a2c")
	block(8.0,9.2,BASE+.2,BASE+2.3,.0,.05,"3b3a3a")
	for level in 4:
		var y := 6.35+2.72*level
		block(-.02,9.5,y-.16,y,-.05,1.12,"smooth_aaaeb2")
		block(-.02,9.5,y,y+1.02,1.00,1.12,"smooth_a5a9ad")
		for x: float in [-.02,4.7,9.38]:
			block(x,x+.12,y,y+(2.56 if x==4.7 else 1.02),.0,1.10,"smooth_aaaeb2")
		for x: float in [.6,2.7,5.3,7.4]:
			block(x,x+1.75,y+.08,y+2.05,.0,.03,PANE)
			for k in 3:
				block(x+.875*k-.03,x+.875*k+.03,y+.05,y+2.08,.0,.06,"a9aaa6")
	block(-.05,9.6,17.7,17.86,-.35,1.14,"8f918c")
	block(.0,9.5,17.4,17.7,-10.9,-.25,"8f918c")
	stand(front+ROAD*9.5,side+ROAD*9.5)
	block(.0,11.,BASE,17.7,-.3,.0,"smooth_969a9e")

## 5층 건물 다음의 갈색 3층집(N423 H180·H225, N433 H180). 세로 기둥 사이에 좁은 창이 두 짝씩 들고,
## 먼 쪽 모서리는 둥글게 돈다. 뒤쪽 깊이는 추정이다.
func brown_house() -> void:
	const TOP := 13.2
	const DOWN := .6
	const BROWN := "smooth_6d6461"
	const DEEPER := "smooth_5d5653"
	const RIM := "smooth_7d7470"
	const LONG := 11.0
	const ROUND := 1.6
	var a := Vector2(142.2,29.3)+ROAD*10.3
	var b := a+ROAD*LONG
	stand(a,b)
	var holes := []
	for i in 4:
		for y: float in [6.45,9.55]:
			holes.append(Rect2(.75+2.6*i,y,.82,2.05))
			holes.append(Rect2(1.77+2.6*i,y,.82,2.05))
	var shops := [Rect2(.7,2.4,4.2,2.6),Rect2(5.6,2.4,4.4,2.6)]
	wall(.0,LONG,DOWN,TOP,-.34,.0,holes+shops,BROWN)
	for i in holes.size():
		var hole: Rect2 = holes[i]
		window(hole,-.12,1,[.62],[.0,.35,.0,.5,.2][i*2%5])
		block(hole.position.x-.05,hole.end.x+.05,hole.position.y-.09,hole.position.y,-.1,.10,RIM)
	# 창 두 짝마다 세로로 선 기둥과 위아래를 묶는 띠
	for i in 5:
		var x := .37+2.6*i
		block(x-.17,x+.17,5.85,12.05,.0,.13,BROWN)
	for band: Array in [[5.55,5.85,.18],[12.05,12.3,.20],[12.95,13.28,.24]]:
		block(-.05,LONG,band[0],band[1],-.1,band[2],RIM)
	# 1층의 나무 격자문 집과 유리문 가게
	block(.7,4.9,2.4,5.0,-.26,-.20,"3a302a")
	for i in 22:
		block(.78+.19*i,.83+.19*i,2.6,4.4,-.2,-.13,"5a4334")
	block(.7,4.9,4.45,5.0,-.2,-.05,"c9c6bb")
	block(5.6,10.0,2.4,5.0,-.26,-.20,PANE)
	for i in 5:
		block(5.6+1.09*i,5.66+1.09*i,2.4,5.0,-.2,-.10,"6a6d6e")
	block(5.5,10.1,4.55,4.75,-.1,.85,"3f5a72")
	# 둥근 모서리
	var last := b
	var heart := b+DEEP*ROUND
	for i in range(1,7):
		var turn := PI*.5*i/6.
		var next := heart-DEEP*ROUND*cos(turn)+ROAD*ROUND*sin(turn)
		stand(last,next)
		var w := last.distance_to(next)
		block(-.02,w+.02,DOWN,TOP,-.3,.0,BROWN)
		for band: Array in [[5.55,5.85,.18],[12.05,12.3,.20],[12.95,13.28,.24]]:
			block(-.03,w+.03,band[0],band[1],-.1,band[2],RIM)
		last = next
	var far := a+DEEP*10.
	var end := last+DEEP*8.4
	stand(last,end)
	var sides := []
	for i in 3:
		for y: float in [6.45,9.55]:
			sides.append(Rect2(.9+2.6*i,y,1.3,2.05))
	wall(.0,8.4,DOWN,TOP,-.3,.0,sides,BROWN)
	for hole: Rect2 in sides:
		window(hole,-.12,2,[.62])
	stand(end,far)
	block(.0,end.distance_to(far),DOWN,TOP,-.3,.0,DEEPER)
	stand(far,a)
	block(.0,10.,DOWN,TOP,-.3,.0,DEEPER)
	stand(a,b)
	block(.0,LONG+ROUND-.3,TOP-.3,TOP-.1,-9.9,-.2,"6f6a66")

## 은행 모퉁이 앞마당(N402 H180·H225). 골목에서 두 단을 올라 타일 마당에 서고, 전봇대와 나무가 든
## 세모 화단이 보도와 마당을 가른다. x 는 벽 모서리에서 큰길 쪽, z 는 골목 쪽 거리다.
const TERRACE := 2.985
const TIP := 3.3
const STEP_END := 1.25
const STEP_FROM := -.35
const BED_FROM := -1.25
const GRANITE := "smooth_686b6f"

func lane_level(x: float) -> float:
	return 2.722+.0185*x

func spot(x: float,z: float) -> Vector2:
	var at := home*Vector3(x,0.,z)
	return Vector2(at.x,at.z)

func forecourt() -> void:
	var up := (CORNER_LANE-LANE_END).normalized()
	stand(CORNER_LANE,CORNER_LANE+up)
	var tip := spot(TIP,1.)
	var back := Vector2(157.95,11.65)
	# 둥글게 돌아드는 보도와 노란 점 블록
	var rim := [Vector2(155.74,9.98),Vector2(156.40,9.27),Vector2(156.97,8.70),Vector2(157.45,8.36),Vector2(157.95,8.34),Vector2(158.40,8.62),Vector2(158.76,9.15),tip]
	plate(rim+[spot(TIP-.12,.72),spot(STEP_END,.72),Vector2(158.79,11.68),Vector2(156.42,9.39),Vector2(155.80,10.03)],TERRACE,slab_skin("7b7f84",Vector2(.6,.6)))
	plate([Vector2(156.75,9.35),Vector2(157.75,9.15),Vector2(157.90,9.45),Vector2(156.90,9.75)],TERRACE+.012,slab_skin("d0a02c",Vector2(.3,.3),2))
	# 연석과 물받이는 곡선을 따라 끊김 없이 돈다.
	var curve := Curve2D.new()
	for i in rim.size():
		var pull: Vector2 = ((rim[mini(i+1,rim.size()-1)] as Vector2)-rim[maxi(i-1,0)])*.17
		curve.add_point(rim[i],-pull,pull)
	curve.bake_interval = .1
	var line := []
	for i in 25:
		line.append(curve.sample_baked(curve.get_baked_length()*i/24.))
	var ends := [Vector2(-.719,-.695).normalized(),Vector2(home.basis.z.x,home.basis.z.z)]
	band(line,ends,-.02,TERRACE+.004,.15,TERRACE+.002,"smooth_8b8d8f")
	band(line,ends,.15,TERRACE+.002,.17,TERRACE-.21,"smooth_8b8d8f")
	band(line,ends,.17,TERRACE-.19,.56,TERRACE-.235,"smooth_77797a")
	block(TIP-.05,TIP+.02,TERRACE-.30,TERRACE,.80,1.17,"smooth_8b8d8f")
	# 타일 마당과 두 단
	plate([Vector2(156.84,13.65),Vector2(158.79,11.68),spot(STEP_END,.67),spot(STEP_FROM,.67),spot(STEP_FROM,.95),spot(BED_FROM,.95),spot(BED_FROM,-.02),CORNER_LANE],TERRACE+.004,slab_skin("a39f9a",Vector2(.2,.1)))
	block(STEP_FROM,STEP_END,2.5,TERRACE,.50,.67,GRANITE)
	block(STEP_FROM,STEP_END,2.5,TERRACE-.115,.67,1.0,GRANITE)
	# 단 옆의 낮은 돌턱과 쇠 난간
	block(BED_FROM,STEP_FROM,2.4,TERRACE+.06,.70,1.0,GRANITE)
	low_rail(BED_FROM+.08,STEP_FROM-.08,.85,TERRACE+.06,.36)
	# 벽을 따라가는 화단
	var far := -14.6
	for k in 14:
		var a := BED_FROM-(k+1)*.9535
		block(a,a+.945,lane_level(a)-.15,lane_level(a)+.34,.84,1.0,GRANITE)
	block(far,BED_FROM,2.2,lane_level(-7.)+.23,.0,.84,"smooth_5a5650")
	for k in 5:
		low_rail(BED_FROM-2.62*(k+1)+.10,BED_FROM-2.62*k-.10,.92,lane_level(BED_FROM-2.62*k-1.3)+.34,.24)
	var hedge := []
	for i in 30:
		var at := home*Vector3(BED_FROM-.35-.44*i,lane_level(-7.)+.18,.42+.08*sin(i*2.3))
		hedge.append([at,[[.24+.05*sin(i*1.7),.22+.05*cos(i*2.9),0.,0.],[.19,.42+.10*sin(i*3.1),.12*cos(i*1.3),.08],[.17,.34,-.16,-.12+.05*sin(i)]]])
	shrubs(hedge,382,"22301a","4c6032")
	# 세모 화단: 아랫단이 골목을 따라 끝까지 가고 윗단이 흙을 가둔다.
	block(STEP_END,TIP,2.45,TERRACE-.10,.80,1.02,GRANITE)
	var ring := [spot(STEP_END+.02,.80),spot(TIP-.12,.80),back]
	for i in 3:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i+1)%3]
		span(Vector3(a.x,TERRACE+.02,a.y),Vector3(b.x,TERRACE+.02,b.y),.13,.26,GRANITE)
	plate(ring,TERRACE+.10,part_material("smooth_68645a"))
	small_tree(Vector3(159.02,TERRACE+.08,11.72))
	# 골목 가장자리의 콘크리트 물받이와 쇠 덮개
	for k in 19:
		var x := TIP-.05-(k+1)*.96
		var a := home*Vector3(x,lane_level(x)+.012,1.22)
		var b := home*Vector3(x+.945,lane_level(x+.945)+.012,1.22)
		span(a,b,.42,.05,"smooth_7f7c75")
		if k==1:
			var mid := (a+b)*.5+Vector3.UP*.028
			var way := a.direction_to(b)
			var side := way.cross(Vector3.UP).normalized()
			span(mid-way*.36,mid+way*.36,.36,.010,"2f3130")
			for n in 12:
				var bar := mid+way*(-.33+.06*n)+Vector3.UP*.007
				span(bar-side*.17,bar+side*.17,.018,.012,"5b5e5c")
	arcade_end()

func low_rail(x0: float,x1: float,z: float,y: float,tall: float) -> void:
	const STEEL := "6d7174"
	for x: float in [x0,(x0+x1)*.5,x1]:
		tube(pipes,home*Vector3(x,y+tall*.5,z),.020,tall,STEEL)
	for h: float in [tall,tall*.55]:
		span(home*Vector3(x0-.02,y+h,z),home*Vector3(x1+.02,y+h,z),.036,.036,STEEL)

func shrubs(spots: Array,seed: int,low: String,high: String) -> void:
	var first := get_child_count()
	HareRoundShrub.build(self,spots,seed,low,high,1.5)
	for i in range(first,get_child_count()):
		((get_child(i) as GeometryInstance3D).material_override as StandardMaterial3D).metallic_specular = .05

## 줄기가 굽은 작은 나무. 다듬은 잎 덩이가 층층이 얹힌다.
func small_tree(foot: Vector3) -> void:
	const BARK := "5a4c40"
	var way := [Vector3(0,0,0),Vector3(.10,.28,.02),Vector3(.02,.55,.06),Vector3(-.08,.80,.02),Vector3(-.02,1.08,-.03)]
	for i in 4:
		span(foot+way[i],foot+way[i+1],.085-.012*i,.085-.012*i,BARK)
	for arm: Vector3 in [Vector3(.36,.98,.10),Vector3(-.40,1.02,-.06),Vector3(.10,1.10,-.34),Vector3(-.10,1.05,.34)]:
		span(foot+way[2 if arm.x>0. else 3],foot+arm,.035,.035,BARK)
	# 작은 잎 덩이를 넓고 납작하게 흩는다.
	var crown := []
	for i in 17:
		var far := .68*sqrt((i+.5)/17.)
		var turn := i*2.4
		crown.append([.15+.035*sin(i*1.9),1.30-.42*far*far+.09*sin(i*2.7),far*cos(turn),far*.8*sin(turn)])
	shrubs([[foot,crown]],402,"1f2c1c","45592f")

## 곡선을 따라 두 거리 사이를 잇는 띠. ends 는 양 끝에서 바깥을 보는 방향이다.
func band(line: Array,ends: Array,near: float,near_y: float,far: float,far_y: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var out: Vector2
		if i==0 or i==line.size()-1:
			out = ends[0 if i==0 else 1]
		else:
			var way: Vector2 = ((line[i+1] as Vector2)-line[i-1]).normalized()
			out = Vector2(way.y,-way.x)
		var a: Vector2 = line[i]+out*near
		var b: Vector2 = line[i]+out*far
		var p := Vector3(a.x,near_y,a.y)
		var q := Vector3(b.x,far_y,b.y)
		var up := Vector3(out.x*(near_y-far_y),far-near,out.y*(near_y-far_y)).normalized()
		tool.set_normal(up)
		tool.add_vertex(p)
		tool.set_normal(up)
		tool.add_vertex(q)
	for i in line.size()-1:
		for n: int in [0,1,2,1,3,2]:
			tool.add_index(i*2+n)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material(tint)
	add_child(node)

## 처마가 모퉁이에서 비스듬히 끝난다. 끝 기둥에서 벽 쪽으로 분홍 앞판이 돌아간다.
func arcade_end() -> void:
	const EDGE := preload("res://world/districts/station/StationEdge.gd")
	var p := EDGE.ARCADE
	var q: Vector3 = EDGE.LANE_POST
	var r := EDGE.ARCADE-EDGE.ALONG.cross(Vector3.UP)*2.59
	var flat := [Vector2(p.x,p.z),Vector2(q.x,q.z),Vector2(r.x,r.z)]
	plate(flat,6.02,part_material("rib_93868c"),true)
	plate(flat,6.10,part_material("smooth_b7aa9f"))
	var a := Vector3(q.x,0,q.z)
	var b := Vector3(r.x,0,r.z)
	span(a+Vector3.UP*6.23,b+Vector3.UP*6.23,.10,.80,"rib_d3cbd4")
	for h: float in [5.82,6.65]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.16,.07,"b7aa9f")

func slab_skin(tint: String,size: Vector2,bumps := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/WalkSlab.gdshader")
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("slab",size)
	mat.set_shader_parameter("bumps",bumps)
	mat.set_shader_parameter("grime",grain)
	return mat

## 여러 모꼴의 평평한 바닥. under 면 아래에서 보인다. 무늬는 큰길 방향에 맞춘다.
func plate(ring: Array,y: float,mat: Material,under := false) -> void:
	var points := PackedVector2Array(ring)
	var order := Geometry2D.triangulate_polygon(points)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.DOWN if under else Vector3.UP)
	tool.set_tangent(Plane(ROAD.x,0,ROAD.y,1.))
	for p: Vector2 in points:
		tool.set_uv(Vector2((p-CORNER_ROAD).dot(ROAD),(p-CORNER_ROAD).dot(DEEP)))
		tool.add_vertex(Vector3(p.x,y,p.y))
	for i in range(0,order.size(),3):
		var a := order[i]
		var b := order[i+1]
		var c := order[i+2]
		var turn := (points[b]-points[a]).cross(points[c]-points[a])
		if (turn>0.)==under:
			tool.add_index(a); tool.add_index(c); tool.add_index(b)
		else:
			tool.add_index(a); tool.add_index(b); tool.add_index(c)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
