extends "res://world/districts/west/SlopeHome.gd"
## 비탈길 모퉁이의 크림색 비늘판벽 집(B2351). 길가 석축 위에 서고 돌계단이 남서쪽 박공 앞으로 돌아 오른다(N249 N243 N240 N228).
## 구운 집을 걷어 내고(SlopeHome.strip) 다시 짓는다. 북쪽 뒷면은 사진이 없어 추정이다. 사진의 안내판에는 이웃 이름이 적혀 있어 빈 판만 단다.
const Mason := preload("res://world/districts/hillside/BayLane.gd")
const Bank := preload("res://world/districts/shopping/DyeBend.gd")
const CREAM_BOARD := "smooth_b8b6a8"
const CREAM_EDGE := "a9a490"
const DARK_WALL := "smooth_4a4b4d"
const GREY_IRON := "8c979d"
const EDGE_2 := Vector3(136.95,0,-104.65)
const RUN_2 := Vector3(7.38,0,-2.29)
const START_X := .32
var yard: Transform3D

func local(x: float,z: float) -> Vector2:
	var p := yard*Vector3(x,0,z)
	return Vector2(p.x,p.z)

func build(concrete: Texture2D) -> void:
	grain = concrete
	name = "CornerHome"
	yard = Bank.frame()
	stone_foot()
	first_house()
	yard = Transform3D(Basis(RUN_2.normalized(),Vector3.UP,RUN_2.normalized().cross(Vector3.UP)),EDGE_2)
	second_house()
	finish_parts()
	finish_tubes(pipes,14)

## 길가 석축. 앞선은 옛 석축과 같아 걷는 폭은 그대로다.
func stone_foot() -> void:
	var mason := Mason.new()
	add_child(mason)
	var rows := []
	for p: Array in [[START_X,-1.6,26.6],[START_X,.89,26.6],[3.6,.89,26.0],[7.15,.89,25.3]]:
		var at := local(p[0],p[1])
		rows.append([Vector3(at.x,0,at.y),p[2],28.86])
	var second := Transform3D(Basis(RUN_2.normalized(),Vector3.UP,RUN_2.normalized().cross(Vector3.UP)),EDGE_2)
	for x: float in [2.6,5.2,7.2,8.5]:
		var at := second*Vector3(x,0,.55 if x<6. else (.80 if x<8. else 1.0))
		rows.append([Vector3(at.x,0,at.z),25.0-.3*x,28.86])
	mason.carve(rows,0.,2351,"CornerStones",func(_p: Vector2) -> float: return .8,[],[],true)
	for part: Array in [[local(START_X+.05,.25),local(7.2,.25)],[Vector2((second*Vector3(.1,0,-.02)).x,(second*Vector3(.1,0,-.02)).z),Vector2((second*Vector3(7.5,0,-.02)).x,(second*Vector3(7.5,0,-.02)).z)]]:
		stand(part[0],part[1])
		block(.0,part[0].distance_to(part[1]),24.0,28.84,-.7,.58,"smooth_6b6966")
		block(-.05,part[0].distance_to(part[1])+.05,28.80,28.93,-.7,.62,"smooth_77756f")

## 아래로 갈수록 조금 들리는 비늘판. 옅은 그늘 줄이 판마다 생긴다.
func siding(x0: float,x1: float,y0: float,y1: float) -> void:
	var count := roundi((y1-y0)/.15)
	var tall := (y1-y0)/count
	for i in count:
		piece(home*Vector3((x0+x1)*.5,y0+tall*(i+.5),.012),Vector3(x1-x0,tall+.012,.022),CREAM_BOARD,home.basis*Basis(Vector3.RIGHT,-.10))
	block(x0,x1,y0-.05,y0+.01,-.05,.05,CREAM_EDGE)

func framed(x0: float,x1: float,y0: float,y1: float) -> void:
	for x: float in [x0-.04,x1+.04]:
		block(x-.045,x+.045,y0-.08,y1+.08,-.04,.05,CREAM_BOARD)
	for y: float in [y0-.04,y1+.04]:
		block(x0-.08,x1+.08,y-.045,y+.045,-.04,.05,CREAM_BOARD)
	block(x0,x1,y0,y1,.0,.010,"pane_7f939c")
	var mid := (x0+x1)*.5
	block(x0+.03,x0+(x1-x0)*.36,y0+.03,y1-.03,.010,.014,"b4bdc2")
	block(x1-(x1-x0)*.20,x1-.03,y0+.03,y1-.03,.010,.014,"b4bdc2")
	for x: float in [x0+.02,mid,x1-.02]:
		block(x-.02,x+.02,y0,y1,.0,.035,"c9d0d4")

func railing(x0: float,x1: float,y0: float,y1: float,tint: String) -> void:
	for y: float in [y0,y1]:
		block(x0,x1,y-.015,y+.015,.36,.40,tint)
	for x: float in [x0,x1]:
		for y: float in [y0,y1]:
			block(x-.015,x+.015,y-.015,y+.015,.0,.40,tint)
	var count := roundi((x1-x0)/.11)
	for i in count+1:
		var x := lerpf(x0,x1,float(i)/count)
		block(x-.012,x+.012,y0,y1,.37,.39,tint)
	block(x0,x1,y0-.05,y0-.015,.0,.40,tint)

func shell(x0: float,x1: float,front: float,back: float,foot: float,eave: float,ridge: float,tint: String) -> void:
	for ends: Array in [[local(x0,back),local(x0,front)],[local(x1,front),local(x1,back)],[local(x1,back),local(x0,back)]]:
		stand(ends[0],ends[1])
		var l: float = ends[0].distance_to(ends[1])
		block(.0,l,foot,eave,-.2,.0,tint)
		if ends[0]==local(x1,back):
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(home.basis.z)
		for p: Vector3 in [Vector3(0,eave,0),Vector3(l*.5,ridge,0),Vector3(l,eave,0)]:
			tool.add_vertex(home*p)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = part_material(tint)
		add_child(node)
		for side: float in [-1.,1.]:
			span(home*Vector3(l*.5+side*(l*.5+.48),eave-.2,.42),home*Vector3(l*.5,ridge-.02,.42),.045,.17,"4b4c4e")
	stand(local(x0,front),local(x1,front))
	pitched([[local(x0,front),local(x1,front)],[local(x1,back),local(x0,back)]],(front-back)*.5,eave,ridge,"tile_4a4d53","tile_4a4d53","4b4c4e")
	stand(local(x0,front),local(x1,front))

func first_house() -> void:
	const FRONT := .72
	const REAR := -5.6
	const TOP := 32.15
	var l := 7.2-START_X
	shell(START_X,7.2,FRONT,REAR,28.9,TOP,33.75,DARK_WALL)
	block(.0,l,28.9,TOP,-.2,.0,DARK_WALL)
	siding(.0,l,28.98,30.22)
	siding(.0,2.95,30.22,30.46)
	framed(.85,2.70,30.42,31.74)
	block(-.03,.05,28.95,30.46,-.02,.05,CREAM_BOARD)
	# 판 위에 덧댄 짧은 쌍살 세 벌
	for x: float in [.95,1.78,2.60]:
		for u: float in [-.055,.055]:
			block(x+u-.02,x+u+.02,29.58,30.02,.03,.055,CREAM_BOARD)
		block(x-.10,x+.10,29.72,29.75,.03,.05,CREAM_BOARD)
	# 작은 창과 회색 쇠난간
	block(3.95,5.45,30.50,31.55,.0,.02,"pane_5d6a72")
	for x: float in [3.95,4.70,5.45]:
		block(x-.02,x+.02,30.5,31.55,.0,.05,"c9d0d4")
	block(3.93,5.47,31.55,31.59,.0,.05,"c9d0d4")
	railing(3.80,5.60,30.40,30.98,GREY_IRON)
	# 처마에서 담 밑까지 내려오는 어두운 홈통 둘
	for x: float in [3.35,6.5]:
		tube(pipes,home*Vector3(x,29.4,.24),.035,5.2,"4d5b5c")
		span(home*Vector3(x,31.95,.24),home*Vector3(x,32.02,.52),.06,.06,"4d5b5c")
	# 이름을 적지 않은 안내판
	block(1.62,2.12,28.02,28.86,.20,.215,"c9cfd2")
	for y: float in [28.10,28.78]:
		block(1.66,1.70,y,y+.03,.215,.222,"6f7678")
		block(2.04,2.08,y,y+.03,.215,.222,"6f7678")
	# 계단 쪽 박공 밑. 뿌연 창과 가스 계량기, 꺾여 내리는 관
	stand(local(START_X,REAR),local(START_X,FRONT))
	var w := FRONT-REAR
	siding(w-3.4,w,28.98,30.40)
	framed(w-1.75,w-.55,30.36,31.60)
	block(w-.62,w-.34,29.62,29.98,.04,.20,"a4aaac")
	tube(pipes,home*Vector3(w-.48,30.07,.12),.02,.22,"8d979b")
	tube(pipes,home*Vector3(w-.48,29.2,.12),.024,.85,"8d979b")
	span(home*Vector3(w-.48,28.80,.12),home*Vector3(w+.10,28.76,.12),.048,.048,"8d979b")
	tube(pipes,home*Vector3(w+.10,27.9,.12),.024,1.75,"8d979b")
	tube(pipes,home*Vector3(w-.12,31.2,.06),.03,1.9,"c4cbce")

func second_house() -> void:
	const FRONT := .30
	const REAR := -5.0
	const TOP := 31.85
	const X0 := .35
	const X1 := 7.45
	var l := X1-X0
	shell(X0,X1,FRONT,REAR,28.9,TOP,33.2,DARK_WALL)
	block(.0,l,28.9,TOP,-.2,.0,DARK_WALL)
	siding(.0,l,28.98,30.15)
	siding(3.6,l,30.15,TOP-.1)
	framed(4.55,6.05,30.35,31.45)
	block(.95,2.75,30.30,31.50,.0,.02,"pane_5d6a72")
	for x: float in [.95,1.85,2.75]:
		block(x-.02,x+.02,30.3,31.5,.0,.05,"c9d0d4")
	# 크림색 나무 발코니와 받침
	railing(.70,3.0,30.05,30.80,CREAM_EDGE)
	for x: float in [.85,2.85]:
		span(home*Vector3(x,29.55,.03),home*Vector3(x,30.0,.36),.05,.05,CREAM_EDGE)
	tube(pipes,home*Vector3(3.4,29.0,.30),.035,5.6,"9aa2a5")
	tube(pipes,home*Vector3(6.6,28.6,.30),.035,4.8,"7f878a")
