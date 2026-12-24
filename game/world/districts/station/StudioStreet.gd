extends "res://world/buildings/Shop.gd"
## 역 앞 사진관 서쪽. 인쇄소와 다다미 가게 사이의 좁은 길을 열어 둔다.
const WOOD := "75472e"
const DARK := "432c24"
const BLUE := "385168"
const GOLD := "c49a60"
var rounds := {}

func part_material(tint: String) -> Material:
	var skin := HareRowSkin.of(tint)
	if skin:
		return skin
	if tint in [WOOD,DARK]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==GOLD:
		mat.metallic = .43
		mat.roughness = .37
	return mat

func fit(id: String,wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	match id:
		"B2406":
			tea(edges)
		"B2410":
			print_shop()
		"B2411":
			mats()
			var side := HareStructure.new()
			add_child(side)
			var right := Vector3(2.41,0,6.72).normalized()
			side.global_transform = Transform3D(Basis(right,Vector3.UP,right.cross(Vector3.UP)),
					to_global(Vector3.ZERO)-right*Vector2(2.41,6.72).length())
			alley_windows(side)
			side.finish_parts()
			for part in side.get_children():
				if part is GeometryInstance3D:
					part.visibility_range_end = 29.
	finish_parts()
	finish_tubes(rounds,24)
	for node in get_children():
		if node is GeometryInstance3D and not node is Label3D:
			node.visibility_range_end = 65.

# N318의 판벽과 N311에서 보이는 유리 미닫이문. 뒤채 깊이는 기존 대지에서 추정.
func mats() -> void:
	var stone := "panel_stone"
	piece(Vector3(6.68,3.56,-2.61),Vector3(13.36,7.53,3.22),stone)
	piece(Vector3(6.68,5.35,-.48),Vector3(13.36,3.96,1.12),stone)
	piece(Vector3(5.02,3.55,-5.21),Vector3(10.04,7.47,2.08),stone)
	piece(Vector3(6.68,7.38,-2.05),Vector3(13.6,.15,4.68),"514f49")
	piece(Vector3(5.02,7.35,-5.26),Vector3(10.23,.14,2.25),"514f49")
	for j in 6:
		piece(Vector3(6.68,3.44+.66*j,.092),Vector3(13.36,.019,.024),"887c6c")
	# 돌 판은 줄마다 반 장씩 어긋난다.
	for row in 5:
		for j in 12:
			piece(Vector3(.04+j*1.17+.585*(row%2),3.77+.66*row,.091),Vector3(.014,.66,.021),"7d705d")
	piece(Vector3(6.68,6.66,.161),Vector3(13.57,.42,.42),stone)
	piece(Vector3(6.68,6.42,.255),Vector3(13.57,.046,.24),"655a4d")
	for x: float in [2.42,5.43,8.48,11.48]:
		sash(x,4.94,1.95,1.81,3,true)
		for j in 4:
			piece(Vector3(x-.975+.65*j,4.94,.263),Vector3(.042,1.81,.043),DARK)
		piece(Vector3(x,5.93,.248),Vector3(2.22,.12,.48),"706658")
	# 서쪽 현관은 벽 뒤로 약 90cm 물린다.
	for block: Vector2 in [Vector2(0,1.35),Vector2(4.41,13.36)]:
		var x := (block.x+block.y)*.5
		piece(Vector3(x,1.55,-.48),Vector3(block.y-block.x,3.55,1.04),"white_coat")
	# 아랫벽의 세로 널. 폭과 튀어나온 정도가 조금씩 다르다.
	for j in 95:
		var x := .06+.1052*j
		if x>1.33 and x<4.43:
			continue
		piece(Vector3(x,.452+.006*sin(j*3.7),.078+.004*sin(j*5.1)),Vector3(.103,1.03,.05),"skirt_board")
	piece(Vector3(.68,.985,.085),Vector3(1.34,.045,.085),"skirt_board")
	piece(Vector3(7.2,.985,.085),Vector3(5.55,.045,.085),"skirt_board")
	# 두 층 사이의 긴 널 다섯 줄. 이은 자리가 줄마다 다르고, 비바람에 결이 드러났다.
	for row in 6:
		var start := .02
		var j := 0
		while start<9.98:
			var length := minf(3.9+1.2*sin(row*2.9+j*1.7),9.98-start)
			if 9.98-start-length<.5:
				length = 9.98-start
			var lean := Basis(Vector3.RIGHT,-.10+.02*sin(row*4.1+j))*Basis(Vector3.BACK,.0025*sin(row+j*2.3))
			piece(Vector3(start+length*.5,2.655+.141*row+.004*sin(j*2.7+row),.29+.012*sin(row*1.9+j*3.1)),Vector3(length-.006,.152,.032),"eave_board",lean)
			start += length
			j += 1
	piece(Vector3(5.,2.99,.14),Vector3(9.95,.84,.24),"1d1613")
	piece(Vector3(5.,3.46,.17),Vector3(10.03,.035,.35),"eave_board")
	# 널 아래로 삐져나온 삼나무 껍질
	for j in 150:
		piece(Vector3(.05+.0665*j,2.555+.008*sin(j*2.3),.27),Vector3(.062,.028+.014*absf(sin(j*4.7)),.17+.05*absf(sin(j*1.3))),"eave_board",Basis(Vector3.UP,.12*sin(j*3.3)))
	piece(Vector3(5.,2.52,.17),Vector3(10.03,.05,.36),"221a16")
	for x: float in [.79,6.06,8.45]:
		var w := .54 if x<1. else .87
		piece(Vector3(x,1.54,.082),Vector3(w,1.07,.053),"door_board")
		for col in 2:
			for row in 3:
				piece(Vector3(x+(col-.5)*w*.46,1.54+.323*(row-1),.111),Vector3(w*.41,.28,.016),"1d2122")
		piece(Vector3(x,.993,.117),Vector3(w+.074,.075,.19),"door_board")
	for x: float in [1.36,4.39]:
		var turn := 1. if x<2. else -1.
		var axes := Basis(Vector3.UP,-turn*.49)
		piece(Vector3(x+.24*turn,1.29,-.42),Vector3(.074,2.53,1.09),"white_coat",axes)
		piece(Vector3(x+.29*turn,.466,-.42),Vector3(.061,.99,1.09),"skirt_board",axes)
	# 여닫이문 두 짝. 위 두 칸 세 줄은 유리, 아래는 판자이고 손잡이는 비스듬한 막대다.
	for x: float in [1.985,3.775]:
		piece(Vector3(x,1.12,-.90),Vector3(.09,2.27,.17),"door_board")
	piece(Vector3(2.88,2.25,-.90),Vector3(1.88,.09,.17),"door_board")
	for j in 2:
		var x := 2.46+.84*j
		piece(Vector3(x,1.09,-.93),Vector3(.828,2.19,.06),"door_board")
		for dx: float in [-.35,.35]:
			piece(Vector3(x+dx,1.09,-.89),Vector3(.125,2.19,.05),"door_board")
		for y: float in [.13,.86,2.10]:
			piece(Vector3(x,y,-.89),Vector3(.62,.17,.046),"door_board")
		piece(Vector3(x,.49,-.892),Vector3(.44,.42,.03),"door_board")
		for k in 6:
			piece(Vector3(x-.143+.286*(k%2),1.125+.357*floorf(k/2.),-.893),Vector3(.262,.326,.012),"202425")
		piece(Vector3(x,1.48,-.882),Vector3(.034,1.09,.044),"door_board")
		for y: float in [1.303,1.66]:
			piece(Vector3(x,y,-.882),Vector3(.59,.034,.044),"door_board")
		var tip := 1.-2.*j
		piece(Vector3(x+.17*tip,1.10,-.825),Vector3(.026,.46,.026),"b9a88f",Basis(Vector3.BACK,-.72*tip))
	piece(Vector3(2.88,1.09,-.868),Vector3(.022,2.19,.03),"cfc9bb")
	for j in 10:
		for k in 5:
			piece(Vector3(1.52+.301*j,.033,-.87+.245*k),Vector3(.292,.075,.238),"6d4538" if (j+k)%3 else "59382f")
	piece(Vector3(1.77,1.53,-.932),Vector3(.56,.3,.079),DARK)
	letter("小島畳店",Vector3(1.77,1.53,-.88),.117,"ecdfba")
	for j in 4:
		var x := 10.458+.823*j
		piece(Vector3(x,1.59,.104),Vector3(.816,3.21,.14),"756550")
		piece(Vector3(x,1.67,.192),Vector3(.746,1.44,.035),"4f565a")
		piece(Vector3(x,2.81,.187),Vector3(.734,.51,.053),"696e70")
		for k in 8:
			piece(Vector3(x-.317+.09*k,1.36,.221),Vector3(.037,.73+.076*sin(k),.014),"989589")
		piece(Vector3(x,1.84,.238),Vector3(.76,.047,.046),"927b60")
		piece(Vector3(x,2.81,.229),Vector3(.039,.51,.037),"756550")
	for j in 28:
		piece(Vector3(.234+.477*j,.012,.292),Vector3(.463,.048,.47),"7a5f52" if j%4 else "8d8478")
	# 동쪽 벽의 가는 창과 흰 문
	for j in 2:
		piece(Vector3(13.387,4.91,-1.05-.96*j),Vector3(.07,1.78,.89),"52545a")
		piece(Vector3(13.399,1.27,-1.05-.96*j),Vector3(.08,2.39,.93),"d5d2c4")
		for k in 4:
			piece(Vector3(13.448,4.91,-.65-.96*j-.265*k),Vector3(.057,1.79,.048),"694337")
		for y: float in [4.43,5.46]:
			piece(Vector3(13.454,y,-1.05-.96*j),Vector3(.063,.053,.91),"694337")
		piece(Vector3(13.45,1.31,-1.05-.96*j),Vector3(.033,2.36,.084),"9b958a")
	for y: float in [3.32,3.99,4.65,5.31,5.97,6.62]:
		piece(Vector3(13.371,y,-2.09),Vector3(.019,.021,4.2),"877f72")
	piece(Vector3(13.5,5.91,-1.52),Vector3(.46,.11,2.34),"756b5a")

func alley_windows(side: HareStructure) -> void:
	# 골목으로 난 첫 창의 대발. 맞은편 우편함 쪽으로는 돌출되지 않는다.
	var straw := "be9561"
	for i in 33:
		side.piece(Vector3(5.354,2.01-i*.022,.098),Vector3(1.74,.019,.012),straw)
	for x: float in [4.574,4.998,5.71,6.134]:
		side.piece(Vector3(x,1.659,.106),Vector3(.011,.725,.009),DARK)
	for x: float in [4.606,6.101]:
		side.piece(Vector3(x,2.03,.064),Vector3(.038,.043,.133),WOOD)
	side.piece(Vector3(5.354,1.284,.096),Vector3(1.76,.038,.036),WOOD)
	side.piece(Vector3(5.354,2.03,.104),Vector3(1.79,.033,.027),WOOD)
	for y: float in [.814,1.276]:
		side.piece(Vector3(1.785,y,.12),Vector3(1.802,.039,.029),DARK)
		for x: float in [.913,2.649]:
			side.piece(Vector3(x,y,.068),Vector3(.045,.045,.138),DARK)
	for j in 15:
		side.piece(Vector3(.97+j*.116,1.046,.144),Vector3(.025,.561,.025),WOOD)

# N335 정면과 N326의 서북쪽에서 같이 보이는 집. X는 처마를 따라 동쪽, Z는 길 쪽.
func sash(x: float,y: float,w: float,h: float,n: int,grille: bool) -> void:
	piece(Vector3(x,y,.112),Vector3(w+.12,h+.12,.16),"443e38")
	var step := w/n
	for j in n:
		var u := x-w*.5+(j+.5)*step
		piece(Vector3(u,y,.207),Vector3(step-.041,h,.039),"lace")
		piece(Vector3(u,y+h*.357,.24),Vector3(step,.048,.046),"413b36")
		piece(Vector3(u-step*.5,y,.235),Vector3(.045,h,.05),"413b36")
	if grille:
		var low := y-h*.48
		var high := low+(.94 if y<3. else .51)
		for level: float in [low,high]:
			piece(Vector3(x,level,.354),Vector3(w+.14,.038,.041),"433e37")
		var count := ceili(w/(.083 if y<3. else .128))
		for j in range(count+1):
			piece(Vector3(x-w*.5+w*j/count,(low+high)*.5,.35),Vector3(.017,high-low,.022),"463e36")

func shutter(x: float,w: float,tint: String="a09b91") -> void:
	piece(Vector3(x,1.34,.087),Vector3(w+.14,2.73,.142),"4f4841")
	piece(Vector3(x,1.35,.176),Vector3(w,2.6,.03),"slat_"+tint)
	for side: float in [-.5,.5]:
		piece(Vector3(x+side*(w+.05),1.34,.2),Vector3(.055,2.66,.085),"8d8a82")
	piece(Vector3(x,.045,.2),Vector3(w,.07,.06),"77756e")
	piece(Vector3(x,2.68,.225),Vector3(w+.14,.21,.25),"82796c")

func tea(edges: PackedVector2Array) -> void:
	piece(Vector3(6.,2.81,-3.32),Vector3(12.,5.86,6.73),"stucco")
	piece(Vector3(6.,.38,.05),Vector3(12.,.96,.06),"stucco_foot")
	# 서쪽 골판과 양쪽 박공. 지붕 뒤쪽은 처마와 같은 경사로 추정.
	for j in 86:
		var z := -.03-j*.078
		var h := 5.79+1.23*(1.-absf(z+3.35)/3.35)
		piece(Vector3(-.055,h*.5-.07,z),Vector3(.115,h,.082),"char_board")
		piece(Vector3(-.122,h*.5-.07,z),Vector3(.041,h,.017),"1b1817")
		piece(Vector3(11.94,(5.64+h)*.5-.06,z),Vector3(.093,h-5.64,.086),"c2b7a7")
	for side: float in [-1.,1.]:
		var axes := Basis(Vector3.RIGHT,side*.352)
		var mid := Vector3(6.,6.295,-3.35+side*1.99)
		piece(mid,Vector3(12.54,.153,4.25),"484440",axes)
		for j in 63:
			tube(rounds,mid+Vector3(.2*j-6.2,.082,0),.063,4.25,"54514e" if j%4 else "494949",0.,PI*.5+side*.352)
	tube(rounds,Vector3(6.,7.12,-3.35),.143,12.66,"474340",PI*.5)
	piece(Vector3(6.,5.51,.603),Vector3(12.45,.11,.135),"494440")
	for x: float in [.09,11.86]:
		tube(rounds,Vector3(x,2.74,.156),.054,5.62,"7d7669")
	sash(1.93,4.25,1.86,1.65,2,true)
	sash(7.86,4.25,7.25,1.65,8,true)
	piece(Vector3(6.,2.94,.391),Vector3(12.25,.096,.91),"stucco",Basis(Vector3.RIGHT,.173))
	piece(Vector3(6.,2.855,.827),Vector3(12.25,.06,.066),"7c5341")
	shutter(1.63,2.75)
	sash(5.57,1.76,3.77,1.57,4,true)
	piece(Vector3(3.35,2.06,.241),Vector3(.244,.38,.183),"766958")
	piece(Vector3(3.35,2.12,.342),Vector3(.135,.13,.043),"323633")
	# 2점에서 함께 보이는 실외기와 그 앞의 배수로.
	for u: float in [5.38,6.13]:
		piece(Vector3(u,.095,.384),Vector3(.12,.215,.42),"77726d")
	piece(Vector3(5.76,.514,.349),Vector3(1.046,.676,.465),"c7c5be")
	piece(Vector3(5.65,.516,.59),Vector3(.667,.55,.04),"686860")
	for k in 19:
		piece(Vector3(5.355+k*.033,.52,.623),Vector3(.014,.533,.026),"bdbbb1")
	for x: float in [5.21,6.31]:
		var pt := to_global(Vector3(x,0,.625))
		edges.append(Vector2(pt.x,pt.z))
	for i in 12:
		piece(Vector3(.5+i,.013,.89),Vector3(.99,.027,.198),"88837b")
	for x: float in [2.6,6.95,10.21]:
		piece(Vector3(x,.03,.89),Vector3(.55,.02,.21),"4a4944")
		for k in 12:
			piece(Vector3(x-.25+k*.045,.044,.89),Vector3(.019,.012,.19),"787571")
	piece(Vector3(8.48,1.33,.102),Vector3(1.36,2.74,.11),DARK)
	for x: float in [8.18,8.78]:
		piece(Vector3(x,1.22,.182),Vector3(.57,2.23,.06),"4c3a2b")
		piece(Vector3(x,1.51,.221),Vector3(.48,1.24,.035),"20262a")
		for j in 3:
			piece(Vector3(x+.14*(j-1),1.51,.249),Vector3(.022,1.27,.033),DARK)
		for k in 4:
			piece(Vector3(x,1.14+k*.245,.252),Vector3(.49,.028,.03),DARK)
		piece(Vector3(x,.51,.223),Vector3(.464,.54,.037),"3d2e22")
		piece(Vector3(x,.51,.247),Vector3(.39,.46,.023),"4c3a2b")
		piece(Vector3(lerpf(x,8.48,.68),1.18,.29),Vector3(.026,.59,.048),"b29b70")
	# 벽 밑의 시멘트 바닥
	piece(Vector3(6.,.0,.27),Vector3(12.,.23,.54),"apron")
	piece(Vector3(6.,.0,.67),Vector3(12.,.09,.3),"apron")
	piece(Vector3(8.32,.092,.419),Vector3(1.81,.066,.76),"713c2f")
	letter("山みち茶舗",Vector3(8.48,2.5,.18),.16,"dbccad")
	sash(10.78,1.6,1.88,1.56,2,true)
	var pine := preload("res://world/districts/station/PotPine.gd").new()
	add_child(pine)
	pine.position = Vector3(10.36,.2,.50)
	pine.build()
	# 뿌리를 두른 자연석. 크기와 기울기가 제각각이다.
	for j in 8:
		var turn := Basis(Vector3.UP,.5*sin(j*2.1))*Basis(Vector3.RIGHT,.16*sin(j*3.7))
		piece(Vector3(9.98+.135*j,.13+.03*sin(j*1.9),.70+.05*sin(j*2.7)),Vector3(.19,.24+.07*sin(j*1.3),.17),"apron",turn)
	piece(Vector3(10.45,.13,.42),Vector3(1.02,.2,.5),"4c4033")
	piece(Vector3(11.22,.46,.471),Vector3(.62,.77,.48),"cbc9c1")
	for j in 15:
		piece(Vector3(11.22,.21+.037*j,.722),Vector3(.49,.016,.033),"66635e")

## 벽에서 둥글게 내려오는 비닐 차양. 살마다 천이 조금 꺼지고 양 끝이 막혀 있다.
func hood(from: float,to: float) -> void:
	const STEPS := 12
	const TOP := 3.12
	const DROP := .60
	const OUT := .86
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := func(u: float,k: int) -> Vector3:
		var turn := PI*.5*k/STEPS
		var bay := fposmod(u*6.,1.)
		var sag := .018*sin(PI*bay)*sin(2.*turn)
		return Vector3(lerpf(from,to,u),TOP-(DROP-sag)*(1.-cos(turn)),.05+(OUT-sag)*sin(turn))
	for i in 36:
		for k in STEPS:
			var quad := [cloth.call(i/36.,k),cloth.call((i+1)/36.,k),cloth.call(i/36.,k+1),cloth.call((i+1)/36.,k+1)]
			for n: int in [0,1,2,1,3,2]:
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
	for u: float in [0.,1.]:
		for k in STEPS:
			tool.set_smooth_group(-1)
			for p: Vector3 in [Vector3(lerpf(from,to,u),TOP-DROP,.05),cloth.call(u,k),cloth.call(u,k+1)]:
				tool.add_vertex(p)
	# 앞자락
	for i in 36:
		var a: Vector3 = cloth.call(i/36.,STEPS)
		var b: Vector3 = cloth.call((i+1)/36.,STEPS)
		var low := Vector3.DOWN*.13
		tool.set_smooth_group(-1)
		for p: Vector3 in [a,b,a+low,b,b+low,a+low]:
			tool.add_vertex(p)
	tool.index()
	tool.generate_normals()
	var vinyl := StandardMaterial3D.new()
	vinyl.albedo_color = Color("1f7343")
	vinyl.roughness = .42
	vinyl.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = vinyl
	add_child(node)
	for i in 7:
		for k in STEPS:
			span(cloth.call(i/6.,k)+Vector3.UP*.004,cloth.call(i/6.,k+1)+Vector3.UP*.004,.016,.01,"185c36")

func print_shop() -> void:
	piece(Vector3(2.31,4.51,-3.15),Vector3(5.54,9.48,6.39),"ribs")
	piece(Vector3(2.31,9.29,-3.14),Vector3(5.79,.18,6.89),"555459")
	for j in 77:
		piece(Vector3(-.417+j*.071,4.65,.064),Vector3(.018,9.13,.037),"aeb0a6")
	for y: float in [4.38,7.49]:
		sash(2.25,y,4.51,1.58,5,false)
	shutter(1.73,3.91,"7b776f")
	piece(Vector3(2.31,.0,.27),Vector3(5.3,.23,.54),"apron")
	piece(Vector3(4.42,1.23,.127),Vector3(.84,2.55,.136),"474b48")
	piece(Vector3(4.42,1.32,.214),Vector3(.685,1.71,.032),"495555")
	hood(-.40,4.72)
	for j in 3:
		var x := .786+j*1.438
		piece(Vector3(x,4.31,.31),Vector3(.93,.63,.061),"d6d7cf")
		letter(["印刷","製版","青坂堂"][j],Vector3(x,4.36,.349),.188,BLUE)
		piece(Vector3(x,4.128,.35),Vector3(.65,.041,.022),"8f4937")
	piece(Vector3(4.62,6.88,.68),Vector3(.22,1.53,1.34),"e9e8dd")
	for side: float in [-1.,1.]:
		letter("青坂堂",Vector3(4.62+.119*side,6.88,.68),.276,BLUE,side*PI*.5)
	# 인쇄소 동쪽 골목의 회색 계량기와 배선.
	for j in 2:
		var z := -.74-.44*j
		piece(Vector3(5.18,1.73,z),Vector3(.218,.64,.418),"c3c3b8")
		piece(Vector3(5.30,1.84,z),Vector3(.036,.17,.18),"4d5353")
		piece(Vector3(5.112,2.71,z),Vector3(.044,1.46,.045),"767773")
	piece(Vector3(5.104,3.45,-2.23),Vector3(.06,.065,4.48),"696962")
