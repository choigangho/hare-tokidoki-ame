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
const STONE := "smooth_89867e"
const PALE := "smooth_98958c"
const FOOT := "stone_7c7b78"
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
	if kind in ["stone","plain","chalk","smooth"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/AshlarFace.gdshader")
		mat.set_shader_parameter("tint",Color(paint))
		mat.set_shader_parameter("soot",Color("6b655c"))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("block",Vector2(1.10,.36) if kind=="stone" else Vector2.ZERO)
		mat.set_shader_parameter("grime",{"plain":.60,"smooth":.18}.get(kind,.42))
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
	var bays := [Rect2(3.45,2.9,2.90,9.15),Rect2(6.95,2.9,2.95,9.15)]
	var tops := [Rect2(2.55,12.72,.62,1.55),Rect2(4.10,12.72,.62,1.55),Rect2(5.10,12.72,.62,1.55),
		Rect2(7.60,12.72,.62,1.55),Rect2(8.60,12.72,.62,1.55),Rect2(10.35,12.72,.55,1.55)]
	var tall := Rect2(.95,6.55,1.42,2.15)
	var door := Rect2(1.05,BASE,1.55,2.65)
	wall(0.,l,BASE,WALL,-.30,.0,bays+tops+[tall,door],STONE)
	for hole: Rect2 in tops:
		window(hole,.0,1,[.5],.35 if hole.position.x<6. else 0.)
	window(tall,.0,3,[.72])
	# 두 층을 묶은 움푹한 칸. 안쪽 벽은 물러나고 둘레에 턱이 돈다.
	for bay: Rect2 in bays:
		var mid := bay.get_center().x
		var high := Rect2(mid-.78,9.30,1.56,2.30)
		var low := Rect2(mid-.78,6.75,1.56,1.35)
		var shop := Rect2(mid-1.05,3.45,2.10,1.95)
		wall(bay.position.x,bay.end.x,BASE,bay.end.y,-.62,-.28,[high,low,shop],PALE)
		window(high,-.28,2,[.68],.22)
		window(low,-.28,2,[],.5)
		window(shop,-.28,3,[])
		for x: float in [bay.position.x-.09,bay.end.x+.09]:
			block(x-.09,x+.09,BASE+.9,bay.end.y,-.05,.07,PALE)
		block(bay.position.x-.24,bay.end.x+.24,bay.end.y-.02,bay.end.y+.20,-.05,.13,PALE)
		block(mid-1.0,mid+1.0,high.end.y+.02,high.end.y+.16,-.30,-.14,PALE)
		block(mid-.70,mid+.70,8.42,8.98,-.30,-.235,PALE)
	# 모퉁이 기둥은 아래쪽이 한 켜 두껍고 귀돌이 도드라진다.
	block(.0,.95,BASE,LOW,-.05,.14,STONE)
	block(-.04,.99,LOW,LOW+.10,-.05,.19,PALE)
	for i in 5:
		block(.0,.72 if i%2==0 else .46,LOW+.42+1.12*i,LOW+.97+1.12*i,-.05,.075,PALE)
	entry(door)
	lines(l,true)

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
	block(.16,.84,4.05,4.72,.14,.18,"4a4540")
	block(.20,.80,4.09,4.68,.18,.186,"e2d6b4")
	for j in 5:
		block(.26,.26+.42*(1.-.13*(j%3)),4.17+.09*j,4.19+.09*j,.186,.189,"8a7a62")
	block(2.92,3.10,4.62,4.95,.0,.16,"4a4540")
	block(2.94,3.08,4.66,4.90,.16,.17,"f2dfb0")

func cut_corner() -> void:
	var l := CORNER_LANE.distance_to(CORNER_ROAD)
	var x := l*.5-.36
	var holes := [Rect2(x,13.00,.72,1.45),Rect2(x-.04,10.00,.80,2.00),Rect2(x-.04,6.55,.80,2.05)]
	wall(.0,l,BASE,WALL,-.30,.0,holes,STONE)
	wall(-.02,l+.10,BASE,LOW,.0,.14,[holes[2]],STONE)
	block(-.06,l+.14,LOW,LOW+.10,-.05,.19,PALE)
	window(holes[0],.0,1,[.5],.4)
	window(holes[1],.0,2,[.25,.5,.75])
	window(holes[2],.14,2,[.6],.3)
	# 유리를 덮은 초록 게시판과 작은 안내판
	block(.55,1.75,3.62,4.72,.14,.20,"4d4a42")
	block(.60,1.70,3.67,4.67,.20,.212,"7f9a4d")
	for i in 3:
		for j in 2:
			block(.68+.34*i,.94+.34*i,3.74+.46*j,4.10+.46*j,.212,.216,["efe9d8","d9e0cf","e7d7a8"][(i+j)%3])
	block(1.98,2.22,4.72,4.96,.14,.17,"e8e6dc")
	lines(l,false)

func lane_side(l: float) -> void:
	var outer := []
	var tops := []
	for i in 5:
		var x := l-3.05*(i+1)
		outer.append(Rect2(x,3.3,1.85,8.75))
		for k in 2:
			tops.append(Rect2(x+.12+.98*k,12.72,.62,1.55))
	wall(.0,l,BASE,WALL,-.30,.0,outer+tops,STONE)
	for i in tops.size():
		window(tops[i],.0,1,[.5],[0.,.3,.55,.2][i%4])
	for i in outer.size():
		var bay: Rect2 = outer[i]
		var mid := bay.get_center().x
		var high := Rect2(mid-.52,8.05,1.04,3.45)
		var low := Rect2(mid-.52,3.85,1.04,3.20)
		wall(bay.position.x,bay.end.x,bay.position.y,bay.end.y,-.58,-.26,[high,low],PALE)
		window(high,-.26,2,[.36,.70],[.0,.35,.2][i%3])
		window(low,-.26,2,[.40,.74],[.5,.0,.3][i%3])
		block(bay.position.x-.14,bay.end.x+.14,bay.end.y-.02,bay.end.y+.16,-.05,.10,PALE)
		block(bay.position.x-.10,bay.end.x+.10,bay.position.y-.14,bay.position.y,-.30,.11,PALE)
	for x: float in [.30,l-.42]:
		tube(pipes,home*Vector3(x,8.8,.10),.055,12.2,"8b8578")
		for y: float in [4.4,8.2,12.0]:
			tube(pipes,home*Vector3(x,y,.10),.068,.07,IRON)
	lines(l,false)
	# 벽 밑을 따라 깎은 낮은 생울타리(N382 H135)
	var hedge := []
	for i in 25:
		var at := home*Vector3(l-1.2-.50*i,BASE,.46)
		hedge.append([at,[[.42,.36+.03*sin(i*2.1),0.,0.],[.30,.62+.04*cos(i*1.7),.10,0.]]])
	var first := get_child_count()
	HareRoundShrub.build(self,hedge,382,"2e3a16","707a34",1.5)
	for i in range(first,get_child_count()):
		((get_child(i) as GeometryInstance3D).material_override as StandardMaterial3D).metallic_specular = .05

## 밑돌과 층 사이 띠
func lines(l: float,road: bool) -> void:
	if road:
		for span_x: Array in [[-.02,1.05],[2.60,3.45],[6.35,6.95],[9.90,l]]:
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
	block(.1,gap,BASE,6.1,-6.,-.35,"chalk_b9b4a8")
	block(.1,gap,6.1,6.25,-6.05,-.28,"8f8a80")
	for i in 3:
		window(Rect2(.9+2.9*i,3.35,2.1,1.95),-.10,3,[])
	# 옆벽: a 에서 b 로 갈수록 차도에 가까워진다.
	var side := front+DEEP*11.
	stand(side,front)
	var holes := []
	for x: float in [2.4,5.5,8.6]:
		for level in 4:
			holes.append(Rect2(x-.52,6.75+2.72*level,1.04,1.18))
	wall(.0,11.,BASE,17.7,-.3,.0,holes,"chalk_c3c4bd")
	for i in holes.size():
		window(holes[i],.03,2,[],[.0,.4,.25,.6,.1][i*3%5])
	block(-.05,11.08,17.7,17.86,-.35,.07,"8f918c")
	tube(pipes,home*Vector3(10.2,10.3,.08),.05,14.8,"a9aaa3")
	stand(front,front+ROAD*9.5)
	block(.0,9.5,BASE,17.7,-.3,.0,"chalk_b9bab3")
	for level in 4:
		var y := 6.35+2.72*level
		block(-.02,9.5,y-.16,y,-.05,1.12,"chalk_c9cac4")
		block(-.02,9.5,y,y+1.02,1.00,1.12,"chalk_d0d1ca")
		for x: float in [-.02,4.7,9.38]:
			block(x,x+.12,y,y+(2.56 if x==4.7 else 1.02),.0,1.10,"chalk_c9cac4")
		for x: float in [.6,2.7,5.3,7.4]:
			block(x,x+1.75,y+.08,y+2.05,.0,.03,PANE)
			for k in 3:
				block(x+.875*k-.03,x+.875*k+.03,y+.05,y+2.08,.0,.06,"a9aaa6")
	block(-.05,9.6,17.7,17.86,-.35,1.14,"8f918c")
	block(.0,9.5,17.4,17.7,-10.9,-.25,"8f918c")
	stand(front+ROAD*9.5,side+ROAD*9.5)
	block(.0,11.,BASE,17.7,-.3,.0,"chalk_b3b4ad")
