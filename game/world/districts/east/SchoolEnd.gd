class_name HareSchoolEnd
extends "res://world/districts/east/ShopKit.gd"
## 통로 위 교사의 동쪽 벽과 남쪽 벽. N102·N111(동쪽), N136·N129(남쪽) 사진에서 읽었다.
## 모르타르 벽에 두 짝 창이 하나씩 떨어져 나고, 남쪽 아래층은 흰 칠을 한 연결 통로다.
## 사진 속 건물보다 남쪽으로 길어 같은 창 간격을 이어 붙였다. 남쪽 위층 창과 옥상 턱은 지어냈다.
const FLOOR := 23.5
const CORNER := Vector3(244.23,23.5,-166.13)
const NORTH := Vector3(-.2803,0,-.9599)
const EAST := Vector3(.961,0,-.2765)
const LONG := 24.6
const WIDE := 11.0
const FRONT := .225
const STOREY := 3.6
const TOP := 14.55
const TAN := "7f796d"
const PALE := "9f9c93"
const WHITE := "c2c0b6"
const ALLOY := "8c8f8d"
const SHADE := "33383a"
const FROST := "a9aaa2"

static func raise(parent: Node3D,village: Node3D) -> void:
	var made := HareSchoolEnd.new()
	made.name = "SchoolEnd"
	parent.add_child(made)
	made.grain = village.surface_texture("Concrete048")
	made.timber = village.surface_texture("Wood098")
	made.skins["mortar"] = aged_skin(made.grain,1.35,1.)
	made.skins["old"] = aged_skin(made.grain,-9.,.6)
	made.east_side()
	made.skins["mortar"] = aged_skin(made.grain,-.1,.7)
	made.south_side()
	made.underside()

static func aged_skin(from: Texture2D,damp: float,aged: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/SchoolMortar.gdshader")
	mat.set_shader_parameter("grain",from)
	mat.set_shader_parameter("relief",HarePictures.gen("p_mortar_spray","NormalGL"))
	mat.set_shader_parameter("damp",damp)
	mat.set_shader_parameter("aged",aged)
	return mat

# 두 짝 미닫이 위에 고정창이 얹힌 알루미늄 창. 안쪽은 어둡고 천이 반쯤 가린다.
func window(hole: Array,index: int) -> void:
	var x: float = (hole[0]+hole[1])*.5
	var y: float = (hole[2]+hole[3])*.5
	var w: float = hole[1]-hole[0]
	var h: float = hole[3]-hole[2]
	patch("plain",Vector3(hole[0],hole[2],.055),Vector3(w,0,0),Vector3(0,h,0),Color(SHADE),.8)
	var drawn := fposmod(sin(index*4.17)*917.3,1.)
	var z := .118
	var side: float = hole[0]+.05 if index%2 else hole[1]-.05-w*(.22+.45*drawn)
	curtain(side,side+w*(.22+.45*drawn),hole[2]+.05,hole[3]-.05,.075,"b9b29c" if index%3 else "8fa08f",.10,.012,drawn*6.)
	# 바깥 틀, 가운데 살, 위아래를 나누는 두꺼운 살
	for s: float in [-1.,1.]:
		solid("bare",x+s*(w*.5-.022),y,z,.044,h,.07,ALLOY,.004)
		solid("bare",x,y+s*(h*.5-.022),z,w-.088,.044,.07,ALLOY,.004)
	var bar_y: float = hole[2]+h*.47
	solid("bare",x,bar_y,z+.006,w-.088,.062,.075,ALLOY,.004)
	# 아랫짝은 흐린 유리라 안이 비치지 않는다.
	if drawn<.62:
		patch("plain",Vector3(hole[0]+.04,hole[2]+.04,.092),Vector3(w-.08,0,0),Vector3(0,bar_y-hole[2]-.05,0),Color(FROST).darkened(.18*drawn),.8)
	for half: Array in [[hole[2]+.044,bar_y-.031,0.],[bar_y+.031,hole[3]-.044,.012]]:
		var my: float = (half[0]+half[1])*.5
		var mh: float = half[1]-half[0]
		solid("bare",x,my,z+half[2],.052,mh,.045,ALLOY,.003)
		for s: float in [-1.,1.]:
			pane(x+s*w*.25,my,z+.012*s,w*.5-.06,mh)
	# 앞으로 조금 내민 창턱과 그 밑의 물끊기
	solid("mortar",x,hole[2]-.035,FRONT+.012,w+.16,.07,.085,"857a66",.008)

func holes_for(starts: Array,wide: float,floors: Array) -> Array:
	var out := []
	for k: int in floors:
		for x: float in starts:
			out.append([x,x+wide,1.45+STOREY*k,3.02+STOREY*k])
	return out

func drips(holes: Array) -> void:
	for hole: Array in holes:
		ledge(hole[0]-.10,hole[1]+.10,hole[2]-.07,1.5,.72)

func side_panel(x: float,low: float,high: float,tint: String,left: bool) -> void:
	if left:
		patch("mortar",Vector3(x,low,-.02),Vector3(0,0,FRONT+.02),Vector3(0,high-low,0),Color(tint),.4)
	else:
		patch("mortar",Vector3(x,low,FRONT),Vector3(0,0,-FRONT-.02),Vector3(0,high-low,0),Color(tint),.4)

func east_side() -> void:
	wall = Transform3D(Basis(NORTH,Vector3.UP,NORTH.cross(Vector3.UP)),CORNER)
	begin(102)
	const TURN := 15.15
	var south := holes_for([.70,3.12,5.54,7.96,10.38],1.42,[0,1,2,3])
	south.append_array(holes_for([12.70],1.72,[0,1,2,3]))
	var north := holes_for([18.95,21.35],1.60,[0,1,2,3])
	north.append_array(holes_for([15.95],1.42,[1,2,3]))
	north.append([15.95,17.35,.92,1.58])
	drips(south)
	drips(north)
	ledge(0.,LONG,TOP,1.1,.7)
	# 보 위에 붙은 짙은 띠. 비가 닿지 않아 그을린 듯 어둡다.
	shade(-.1,LONG,.55,1.6,.42)
	shade(15.3,18.3,1.66,1.3,.45)
	plaster("mortar",[0.,TURN,-.60,TOP],FRONT,TAN,south,.17)
	plaster("mortar",[TURN,LONG,-.60,TOP],FRONT,PALE,north,.17)
	side_panel(0.,-.60,TOP,TAN,true)
	side_panel(LONG,-.60,TOP,PALE,false)
	for i in south.size():
		window(south[i],i)
	for i in north.size():
		if north[i][3]-north[i][2]>1.:
			window(north[i],i+40)
	# 현관 덮개 밑의 낮은 창
	var low := [15.95,17.35,.92,1.58]
	patch("plain",Vector3(low[0],low[2],.055),Vector3(1.4,0,0),Vector3(0,.66,0),Color(SHADE),.8)
	frame(16.65,1.25,.11,1.32,.60,[.5],ALLOY)
	# 층마다 얕게 파인 줄눈, 옥상의 턱
	for k in range(1,4):
		solid("mortar",LONG*.5,.62+STOREY*k,FRONT,LONG,.03,.012,"766b57",.002)
	solid("mortar",LONG*.5,TOP+.06,FRONT-.06,LONG+.1,.20,.40,"9b927e",.02)
	# 벽 기둥과 두 줄 홈통
	solid("mortar",14.93,(TOP-.5)*.5,FRONT+.10,.42,TOP+.5,.24,PALE,.015)
	for item: Array in [[14.60,"8a90a0",.055],[15.30,"b9b6aa",.045]]:
		pipe([Vector3(item[0],TOP-.2,FRONT+.10),Vector3(item[0],-.2,FRONT+.10)],item[2],item[1],"bare",12)
		for k in 9:
			clip(item[0],.8+k*1.6,FRONT,item[2]+.045,"7b7f84")
	HareWeatherSound.spout(self,wall*Vector3(14.60,.1,FRONT+.2))
	# 작은 환기 구멍
	for x: float in [6.1,8.62,10.95,13.2]:
		solid("steel",x,.42,FRONT+.005,.20,.20,.03,"5d574a",.004)
		solid("plain",x,.42,FRONT+.022,.14,.14,.006,"15140f",.001)
	hood()
	done("SchoolEast",150.)

# 뒷문 위로 내민 콘크리트 덮개. 아랫면에 물이 배어 테두리가 검다.
func hood() -> void:
	const X0 := 15.5
	const X1 := 18.15
	const Y := 1.72
	const OUT := 1.25
	solid("old",(X0+X1)*.5,Y+.09,FRONT+OUT*.5,X1-X0,.18,OUT,"8a806b",.012)
	solid("old",(X0+X1)*.5,Y+.20,FRONT+OUT-.05,X1-X0,.05,.10,"6d6656",.01)
	pipe([Vector3(X0+.3,Y+.10,FRONT+OUT),Vector3(X0+.3,Y+.07,FRONT+OUT+.12)],.02,"77756b","steel",8)
	# 덮개를 받치는 벽 기둥
	solid("mortar",18.34,(TOP-.5)*.5,FRONT+.07,.36,TOP+.5,.16,PALE,.015)

func south_side() -> void:
	wall = Transform3D(Basis(EAST,Vector3.UP,EAST.cross(Vector3.UP)),CORNER-EAST*WIDE)
	begin(136)
	var small := [8.55,9.65,1.22,1.70]
	var up := holes_for([.85,3.05,5.25,7.45,9.05],1.42,[1,2,3])
	drips(up)
	ledge(small[0]-.05,small[1]+.05,small[2]-.03,.9,.6)
	ledge(0.,WIDE,TOP,1.1,.7)
	ledge(0.,WIDE,2.42,.55,.45)
	plaster("mortar",[0.,WIDE,-.60,2.60],FRONT,WHITE,[small],.17)
	plaster("mortar",[0.,WIDE,2.60,TOP],FRONT,TAN,up,.17)
	side_panel(0.,-.60,TOP,TAN,true)
	for i in up.size():
		window(up[i],i+80)
	patch("plain",Vector3(small[0],small[2],.055),Vector3(1.1,0,0),Vector3(0,.48,0),Color("23282a"),.8)
	frame(9.10,1.46,.11,1.02,.42,[.5],ALLOY)
	# 연결 통로의 아래위 바닥판과 그 끝을 따라가는 관
	solid("old",WIDE*.5,.02,FRONT+.13,WIDE,.20,.30,"8d8778",.014)
	solid("old",WIDE*.5,2.52,FRONT+.20,WIDE,.18,.44,"8d8778",.014)
	for item: Array in [[2.76,.10,.045,"b9b3a2"],[2.70,.24,.035,"9f9a8c"]]:
		pipe([Vector3(.1,item[0],FRONT+item[1]),Vector3(WIDE-.1,item[0],FRONT+item[1])],item[2],item[3],"steel",10)
		for k in 7:
			solid("steel",.7+k*1.6,item[0]-.03,FRONT+item[1],.03,.09,.10,"6d6c66",.003)
	solid("mortar",WIDE*.5,TOP+.06,FRONT-.06,WIDE+.1,.20,.40,"9b927e",.02)
	done("SchoolSouth",150.)

# 통로 위 바닥판의 아랫면. 거푸집 널 자국을 따라 나누고, 끝으로 갈수록 물이 배었다.
func underside() -> void:
	var out := NORTH.cross(Vector3.UP)
	wall = Transform3D(Basis(NORTH,Vector3.UP,out),Vector3(CORNER.x,0,CORNER.z))
	begin(116)
	for i in 13:
		for j in 6:
			var tone := Color("4f4a42").darkened(.12*dice.randf())
			patch("old",Vector3(i*.9,22.74,-j*.92),Vector3(0,0,-.915),Vector3(.895,0,0),tone,.5,dice.randf())
	done("SchoolUnder",60.)
