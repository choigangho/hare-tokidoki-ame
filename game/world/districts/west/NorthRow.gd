extends "res://world/districts/station/CycleYard.gd"
## 역 북쪽 지상 길. X는 선로를 따라 동쪽, Z는 승강장 쪽.
const ORIGIN := Vector3(102.1,3.27,-29.6)
const FRONT := -4.08
const CREAM := "e3ded3"
const SASH := "55504b"
const GLASS := "384850"
const POST := "858781"
const FENCE_Z := 5.14
const SHOPS := ["B2320","B2321","B2322","B2324","B2400","B2401"]
var beds := []
var setback := 0.
var limits := PackedVector2Array()
var first_edge := 0

func part_material(tint: String) -> Material:
	if tint=="glass_shop":
		var pane := StandardMaterial3D.new()
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color = Color(.37,.53,.61,.21)
		pane.roughness = .18
		return pane
	if tint.begins_with("slat_"):
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://shaders/NorthShutter.gdshader")
		enamel.set_shader_parameter("enamel",Color(tint.trim_prefix("slat_")))
		return enamel
	if tint!="washed_render":
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/NorthPlaster.gdshader")
	return mat

func street(edges: PackedVector2Array,landings: Array[Dictionary]) -> void:
	name = "NorthRow"
	position = ORIGIN
	rotation.y = .25
	first_edge = edges.size()
	# 물러난 셔터와 가게 앞의 기존 보행 격자 빈칸을 경사에 따라 잇는다.
	for j in 24:
		var x := -10.9+j
		var at := to_global(Vector3(x,0,FRONT-1.49))
		landings.append({"origin":Vector2(at.x,at.z),"normal":Vector2(basis.z.x,basis.z.z),
				"half":.501,"depth":2.45,"top":ORIGIN.y+.006*x})
	shops()
	rail_edge()
	edges.append_array(limits)
	skyline()
	finish_parts()

func boundary(x: float,z: float,end: float,far: float) -> void:
	for p: Vector3 in [Vector3(x,0,z),Vector3(end,0,far)]:
		var q := to_global(p)
		limits.append(Vector2(q.x,q.z))

func panel(x: float,y: float,w: float,h: float,tint: String,d := 0.,thickness := .05) -> void:
	piece(Vector3(x,y,FRONT+d-setback),Vector3(w,h,thickness),tint)

func window(x: float,y: float,w: float,h: float,n: int,depth := .12) -> void:
	panel(x,y,w+.12,h+.12,SASH,depth)
	for i in n:
		var cx := x-w*.5+w*(i+.5)/n
		panel(cx,y,w/n-.042,h,GLASS if i%3 else "536066",depth+.036,.034)
		panel(cx-w/n*.5,y,.028,h+.03,"b3b4ac",depth+.06)
	panel(x,y-h*.5,w+.16,.056,"a7a59b",depth+.075,.16)

func shutter(x: float,w: float,tint: String) -> void:
	panel(x,1.43,w+.18,2.97,SASH,.12)
	panel(x,1.39,w,2.89,"slat_"+tint,.17)
	panel(x,2.86,w+.19,.23,tint,.25,.31)

func balcony(x: float,w: float,base := 4.75) -> void:
	panel(x,base,w,.059,CREAM,.204,.25)
	for h: float in [base+.16,base+1.03]:
		panel(x,h,w,.047,"9caaa9",.311)
	var count := ceili(w/.125)
	for i in count+1:
		panel(x+w*(float(i)/count-.5),base+.59,.016,.89,"9caaa9",.311)

func shops() -> void:
	for item in [[-17.05,8.15,6.35,"e7e2d7"],[-6.51,9.74,10.1,"washed_render"],[1.39,6.01,13.85,"554339"],[8.07,7.36,10.6,"747e8e"]]:
		var x: float = item[0]
		var w: float = item[1]
		var h: float = item[2]
		setback = 1.4 if x>5. else (1.24 if x> -12. else 0.)
		var depth := 6.42 if x< -12. or x> -2. else 4.98
		if x< -12.:
			panel(-18.25,4.76,5.75,3.18,item[3],-3.2,6.42)
			panel(-14.18,4.,2.39,2.03,"544f48",-4.5,3.74)
			panel(-14.18,5.06,2.45,.17,"353637",-4.5,4.28)
			h = 3.23
		panel(x,h*.5-.36,w,h+.72,item[3],.01-depth*.5,depth)
		panel(x,h,w+.12,.16,"534d49",.04,.26)
		boundary(x-w*.5,FRONT+.29-setback,x+w*.5,FRONT+.29-setback)
	setback = 0.
	# 옛 점포가 있던 자리에는 빈 마당과 뒤쪽 창고를 남긴다.
	# 다음 집은 원래 본체(B2401)를 남겨 두고 도로 쪽 얇은 전면만 덧댄다.
	panel(13.85,2.04,4.19,5.08,"a5a39e",-8.62,3.11)
	panel(18.35,3.63,4.78,8.22,"afb4bc",-1.48,1.96)
	for j in 8:
		panel(15.99+j*.67,8.29,.051,1.11,"889198",-.56)
	panel(18.35,8.84,4.76,.06,"869296",-.56)
	setback = .5
	for y in [1.48,4.28,6.62]:
		window(17.22,y,1.33,1.23,2)
		window(19.44,y,1.33,1.23,2)
		panel(18.38,y+.74,4.82,.087,"818791",.12,.37)
		piece(Vector3(15.93,y+.39,-5.77),Vector3(.084,.78,.61),SASH)
		piece(Vector3(15.883,y+.39,-5.77),Vector3(.023,.69,.52),GLASS)
	boundary(15.95,FRONT-.31,20.77,FRONT-.31)
	# 빈터 입구의 포장과 옛 집터 사이를 잇는다.
	piece(Vector3(13.85,.12,-7.53),Vector3(4.2,.237,6.06),"6b6968",Basis(Vector3.RIGHT,.033))
	boundary(11.75,-5.99,15.95,-5.99)
	setback = 1.24
	shutter(-9.52,2.11,"777571")
	for j in 2:
		shutter(-7.29+2.1*j,2.04,"747473")
	panel(-7.32,2.91,6.62,.4,"adaaa1",.33,.32)
	panel(-7.32,3.09,6.62,.084,"86503c",.31,.38)
	for k in 17:
		var r := -11.18+fmod(k*3.672,6.9)
		panel(r,2.81,.034+.096*absf(sin(k)),.043+.086*absf(cos(k*4.)),"906449",.412)
	for i in 2:
		for j in 2:
			var x := -9.26+4.22*j
			if i==1:
				window(x,8.16,1.78,1.55,3)
			else:
				panel(x+.18,4.87,1.76,1.92,"885e45",.24)
				for k in 31:
					panel(x+.18,3.97+.06*k,1.77,.017,"573e32",.27)
	var drains := {}
	tube(drains,Vector3(-11.18,4.94,FRONT-1.09),.052,10.04,"786a5b")
	for j in 8:
		tube(drains,Vector3(-11.18,.21+1.33*j,FRONT-1.09),.069,.059,SASH)
	finish_tubes(drains)
	panel(-6.97,-.038,8.71,.038,"725545",.98,.37)
	panel(-7.68,.075,7.19,.24,"908a80",.32,.64)
	for j in 3:
		panel(-3.32,.09+j*.145,1.27,.145,"a19c92",.69-j*.21,.34)
	boundary(-4.,FRONT-.38,-2.68,FRONT-.38)
	window(-3.17,5.18,.74,.56,2)
	panel(-3.45,1.28,1.02,2.47,"767a77",.18)
	panel(-3.45,1.22,.88,2.21,"929fa4",.22)
	for k in 3:
		panel(-2.79,.98+.34*k,.17,.24,"81796f",.21,.26)
	setback = 1.4
	shutter(8.27,4.1,"757e8c")
	# 문: 스테인리스 틀과 문짝. 셔터와 함께 오른쪽으로 옮김.
	panel(5.64,1.4,.98,2.91,"b6babd",.11)
	panel(5.67,1.26,.86,2.55,"c2c3c4",.15)
	panel(5.67,2.32,.78,.29,GLASS,.18)
	panel(5.67,.67,.44,.08,"656967",.18)
	panel(5.34,1.2,.039,.46,SASH,.2)
	panel(6.16,1.4,.12,2.91,"b6babd",.2)
	# 셔터 오른쪽 스테인리스 기둥. 건물 오른쪽 끝 x=11.75까지.
	panel(11.035,1.4,1.43,2.91,"999da4",.2,.12)
	# 셔터 상자 높이의 띠를 문 위와 기둥 위로 잇는다.
	panel(5.27,2.86,1.71,.23,"969aa2",.25,.31)
	panel(11.083,2.86,1.335,.23,"969aa2",.25,.31)
	window(8.26,5.3,4.05,1.5,4,.21)
	window(8.26,8.79,4.05,1.98,4)
	# 빈터 쪽 옆벽 경계.
	boundary(11.75,FRONT-1.11,11.75,FRONT-7.81)

	for j in 116:
		panel(4.43+.063*j,6.66,.017,7.14,"656978",.078,.033)
	setback = 1.24
	panel(1.39,8.62,6.01,10.48,CREAM,.06)
	for j in 63:
		panel(1.39,3.48+.162*j,6.01,.012,"bfbab1",.095)
	for j in 3:
		window(1.19,6.08+3.*j,3.99,2.01,4)
		if j==0:
			balcony(1.19,4.24)
			panel(1.19,6.08,3.95,1.97,"859698",.177,.02)
			for k in 3:
				panel(.19+k,6.08,.042,1.97,CREAM,.21)
		else:
			panel(1.19,4.97+3.*j,4.4,.09,SASH,.23)
	store(1.32,4.84,true)
	# 꽃집과 옆집 경계의 양면 돌출 간판. 가게 안쪽이 아닌 길 양편에서 읽힌다.
	var blade := Vector3(-1.58,3.78,FRONT-setback+.83)
	piece(blade,Vector3(.19,2.55,.96),"754c39")
	for side: float in [-1.,1.]:
		piece(blade+Vector3.RIGHT*.099*side,Vector3(.018,2.46,.88),"e3e0d7")
		for k in 4:
			letter("青凪花店"[k],blade+Vector3(.116*side,.81-.54*k,0),.42,"394c48",side*PI*.5)
	for dy: float in [-1.,1.]:
		piece(blade+Vector3(0,dy,-.65),Vector3(.09,.085,.52),"623c31")
	setback = 0.
	store(-16.01,5.28,false)
	for j in 72:
		panel(-21.08+j*.079,4.82,.016,2.82,"c4bfb9",.042)
	window(-17.23,4.57,3.32,1.44,1)
	for dx: float in [-1.15,1.15]:
		panel(-17.23+dx,4.57,.052,1.39,SASH,.21)
	panel(-16.93,3.27,7.89,.39,"e1e1dc",.38,.92)
	panel(-18.25,6.28,5.94,.23,"383a3b",.39,1.24)
	# 두 집 사이의 작은 금속 지붕과 받침.
	panel(-12.21,.78,1.06,1.71,"42352e",-.64)
	for side: float in [-.47,.47]:
		panel(-12.21+side,.79,.068,1.73,"735447",.12,.087)
	for y: float in [.46,1.02]:
		panel(-12.21,y,1.02,.068,"927357",-.19,.74)
		for j in 3:
			panel(-12.49+j*.28,y+.112,.135,.15,CREAM,.064,.14)
	for j in 19:
		piece(Vector3(-12.78+.063*j,1.73+.018*(j%2),FRONT+.08),Vector3(.067,.058,1.28),"5c735f" if j%5 else "86644e",Basis(Vector3.RIGHT,.36))
	panel(-11.72,1.03,.21,.27,"bc6c6a",.25,.17)
	panel(-12.12,.29,.23,.77,"washed_render",.42,.23)
	panel(-12.12,.73,.18,.15,"washed_render",.42,.18)
	boundary(-12.68,FRONT+.55,-11.62,FRONT+.55)

func store(x: float,w: float,blue: bool) -> void:
	if blue:
		shop_front(x,w)
		panel(x,.056,w+.5,.183,"b79676",.81,.41)
		panel(x,3.38,w+1.14,.98,"524641",.38,.34)
		panel(x,3.9,w+1.18,.06,"4a4340",.37,.56)
		for j in 83:
			var tall := absi(j-41)>33
			panel(x+(j-41)*.066,1.98 if tall else 3.38,.021,3.74 if tall else .94,"544b48",.56)
	else:
		# 흰 벽면. 가로 널 줄은 문과 작은 창 사이 좁은 기둥에만 둔다.
		panel(x+.12,1.24,5.84,2.5,"f0f0ec",.03)
		for j in 20:
			panel(x+1.49,.3+j*.11,.34,.01,"c9c9c3",.06)
		# 큰 창, 문, 작은 창을 오른쪽으로 옮기고 작은 창 폭을 3분의 1 줄인다.
		window(x-.47,1.62,1.4,1.61,1)
		window(x+.8,1.31,.86,2.19,1)
		window(x+2.12,1.71,.76,1.06,1)
		# 서가와 반쯤 걷힌 천은 창틀 안쪽에만 둔다.
		for shelf in 2:
			var base_y := 1.03+shelf*.44
			panel(x-.46,base_y,1.31,.045,"785a45",.235,.134)
			for j in 13:
				var bh := .19+.15*absf(cos(j*1.638+shelf))
				panel(x-1.04+j*.094,base_y+.023+bh*.5,.081,bh,
						["77625a","877866","675d4d","465451","785b46"][(shelf+j)%5],.212,.116)
		panel(x-.47,2.28,1.36,.21,"b0a991",.212,.045)
		panel(x-.47,1.63,1.36,1.56,"glass_shop",.314,.013)
		panel(x+.8,.62,.86,.91,"866447",.207)
		panel(x+.8,.98,.9,.2,"8a6a4c",.22)
		panel(x+.49,1.28,.028,.25,"9e9682",.255,.052)
		for j in 3:
			var place := x-1.24+.46*j
			for k in range(2+j):
				panel(place+.024*sin(k*2.7),.873+.048*k,.32,.045,["63737a","a4754b","e6d4ae","966951","af6451"][(j+k)%5],.49,.271)
				panel(place+.024*sin(k*2.7),.873+.048*k,.312,.032,"d8c7a9",.626,.007)
		panel(x-.75,.81,1.7,.078,"876343",.56,.61)
		for dx: float in [-1.52,.02]:
			panel(x+dx,.45,.082,.83,"594639",.79,.082)
		# 작은 창 아래 선반과 작은 검은 판 셋(글 없음).
		for j in 7:
			var book_x := x+1.88+j*.077
			var book_h := .18+.083*absf(sin(j*1.85))
			panel(book_x,1.22+book_h*.5,.069,book_h,["a18459","d4b58e","a0634a","84969c"][j%4],.227,.097)
		panel(x+2.12,1.19,.79,.053,"876343",.218,.18)
		panel(x+2.12,.78,1.36,.06,"9a7550",.33,.36)
		for dx: float in [1.5,2.12,2.74]:
			panel(x+dx,.38,.07,.76,"7b5c40",.33,.34)
		for k in 3:
			panel(x+1.62+.27*k,.9,.22,.17,"2b2d2c",.2,.02)
		# 선반 앞 디딤대: 흰 널 다섯 장과 앞줄 블록 받침.
		for k in 5:
			panel(x+1.46+.31*k,.075,.3,.05,"e4e2dc",.81,.62)
		for k in 4:
			panel(x+1.42+.47*k,-.03,.2,.16,"a3a19b",.98,.22)
		boundary(x+1.3,FRONT+1.14,x+3.34,FRONT+1.14)
		# 화단: 낮은 덤불 여덟 포기만.
		var low := [[-2.4,.2],[-2.,.25],[-1.6,.18],[-.5,.14],[.4,.22],[.85,.3],[1.25,.34],[1.6,.26]]
		for j in low.size():
			var dx: float = low[j][0]
			var size: float = low[j][1]
			plant("shrub" if j%3 else "fern",Vector3(x+dx,3.42,FRONT+.66),size,j*2.4)
		# 지붕 끝 마른 풀의 줄기와 휜 잎.
		var straw := ["a9865a","8a6a47","c4a67c"]
		for k in 93:
			var root := Vector3(x+1.9+.4*(k%3)+.03*sin(k*5.),3.44,FRONT+.62)
			var lean := (floorf(k/3.)-15.)*.038+.15*sin(k*2.3)
			var tall := .48+.62*absf(sin(k*1.9))
			var mid := root+Vector3(sin(lean)*.6,cos(lean)*.6,.2*sin(k*1.3))*tall
			span(root,mid,.009,.009,straw[k%3])
			span(mid,mid+Vector3(sin(lean*2.2)*.5,cos(lean*2.2)*.5,.1)*tall,.005,.005,straw[k%3])
		# 모서리를 타고 내려오는 마른 덩굴 두 줄.
		for v in 2:
			var old := Vector3(x+2.96+.08*v,3.4,FRONT+.93)
			for k in 8:
				var q := Vector3(x+2.96+.08*v+.07*sin(k*2.1+v),3.4-.38*(k+1),FRONT+.93+.03*cos(k*1.7))
				span(old,q,.016,.016,"6f5a48")
				old = q
		# 검은 화분은 벽 모서리 앞으로 옮기고 낮은 마른 가지만 꽂는다.
		var pots := {}
		tube(pots,Vector3(x+3.1,.18,FRONT+.92),.234,.53,"383638")
		finish_tubes(pots)
		for k in 9:
			var base := Vector3(x+3.1+.13*sin(k*2.4),.44,FRONT+.92+.13*cos(k*2.4))
			span(base,base+Vector3(.16*sin(k*1.7),.22+.14*absf(cos(k)),.12*cos(k*2.9)),.014,.014,straw[k%3])
	if blue:
		panel(x,.075,w+.3,.36,"a28973",.36,.94)
		for i in 21:
			panel(x+(i-10)*.25,.173,.242,.14,"ae9077",.842,.022)
		for side: float in [-1.,1.]:
			panel(x+side*2.48,1.98,.51,3.78,"665c58",.32,.46)
		var jars := {}
		for j in 9:
			var px := x+(-1.8+.2*j if j<5 else 1.2+.22*(j-5))
			var rad := .085+.03*absf(sin(j*2.1))
			var spot := Vector3(px,.255+rad,FRONT+.58+.06*(j%3)-setback)
			tube(jars,spot,rad,rad*2.,"e6e3da" if j%4==0 else "a8623f")
			plant("shrub" if j%2 else "fern",spot+Vector3.UP*rad,.24+.06*sin(j*1.9),j*1.1)
		finish_tubes(jars)
		letter("青凪花店",Vector3(x,3.48,FRONT+.61-setback),.23,"f4e9d4")
	else:
		panel(x,-.096,w+.3,.17,"989692",.36,.94)
		plant("shrub",Vector3(x-2.5,.031,FRONT+.61),.7,2.5)
	boundary(x-w*.5,FRONT+.82-setback,x+w*.5,FRONT+.82-setback)
	if blue:
		piece(Vector3(x,2.77,FRONT+.59-setback),Vector3(w+.43,.081,1.18),"7597a1",Basis(Vector3.RIGHT,.21))
		for j in 34:
			panel(x+(j-16.5)*.156,2.57,.159,.19,"6795a6",1.16)
			panel(x+(j-16.5)*.156,2.48,.121,.047,"6893a5",1.16)
	else:
		panel(x+.12,2.97,5.84,1.02,"f0f0ec",.5,.82)
		for j in 6:
			panel(x+.12,2.6+.145*j,5.84,.008,"cdcdc7",.912,.012)
		panel(x+.12,3.5,5.9,.06,"4b4a47",.9,.08)
		letter("潮待文庫",Vector3(x+1.6,2.76,FRONT+.947),.22,"5f635f")
	if blue:
		return
	for i in 3:
		var at := Vector3(x-2.2-.3*i,.1,FRONT+.66)
		piece(at,Vector3(.24,.22,.24),"e9e7e1")
		plant("shrub" if i%2 else "fern",at+Vector3.UP*.11,.16+.05*sin(i*1.7),i*2.4)

func shop_front(x: float,w: float) -> void:
	var gw := w-.39
	# 불투명 유리판은 두지 않는다. 밝은 안벽 앞 얕은 칸에 소품을 넣는다.
	panel(x,1.57,gw,2.63,"343834",.04)
	for side: float in [-1.,1.]:
		panel(x+side*1.25,.62,1.7,.05,"d9d4c8",.2,.26)
	for k in 10:
		var px := x-1.94+.43*k
		if absf(px-x)<.4:
			continue
		panel(px,.75,.2,.2,["b9654a","e9e6dc","7c8f62","d9b25a"][k%4],.2,.18)
		plant("shrub" if k%3 else "fern",Vector3(px,.85,FRONT+.2-setback),.19+.065*absf(sin(k*1.7)),k*1.3)
	for dx: float in [-1.7,-.55,.7,1.8]:
		plant("shrub",Vector3(x+dx,.26,FRONT+.22-setback),.38+.062*sin(dx*3.),dx*2.)
	panel(x,1.38,gw-.08,2.18,"glass_shop",.358,.013)
	for side: float in [-1.,1.]:
		panel(x+side*.092,1.26,.028,.45,"bcbfbb",.466,.037)
		panel(x+side*1.68,1.13,.85,.058,"b59568",.21,.258)
		for j in 4:
			var cx := x+side*(1.37+.205*j)
			panel(cx,1.27,.148,.214,"c49b72" if j%2==0 else CREAM,.22,.137)
			plant("fern",Vector3(cx,1.365,FRONT+.21-setback),.24+.06*sin(j),j*1.3)
	var alu := "dddeda"
	for i in 5:
		panel(x+(gw-.07)*(i/4.-.5),1.39,.1 if i==2 else .07,2.27,alu,.39,.06)
	for y: float in [.29,2.17,2.49]:
		panel(x,y,gw,.07,alu,.39,.06)

func plant(kind: String,at: Vector3,size: float,turn: float) -> void:
	var q := to_global(at)
	beds.append([kind,q.x,q.y,q.z,size,turn])

# 지하도 입구와 동쪽 선로 사이의 완만한 굽이.
func verge(x: float) -> float:
	return 3.24-.019*x+1.90*smoothstep(-5.,0.,x)*(1.-smoothstep(7.,13.,x))

func rail_edge() -> void:
	var places := []
	var angles := []
	for j in 71:
		var x := -22.+.478*j+.026*sin(j*4.1)
		# 기존 지하도 계단 진입부를 비운다.
		if x> -11. and x< -6.8 or j in [1,58,65,69]:
			continue
		if absf(x+6.65)<.4 or absf(x+18.09)<.69 or absf(x+5.3)<.47:
			continue
		var z := maxf(2.28,verge(x)-1.05)+.053*sin(j*1.37)
		if absf(x-.5)<.97:
			z -= .39
		var at := Vector3(x,.006*x+.018,z)
		places.append(at)
		angles.append(PI+.116*sin(j*2.7))
		var run := Basis(Vector3.UP,angles[-1])*Vector3.BACK*.9
		boundary(x-run.x,z-run.z,x+run.x,z+run.z)
	bicycles(places,angles,["242632","333634","542e32","223448","616264"])
	var pipes := {}
	for j in 119:
		var x := -22.+j*.29
		if x> -11. and x< -6.8:
			continue
		var base := Vector3(x,.006*x,verge(x)-.12+.07*sin(j*2.3))
		for stem in 6:
			var tip := base+Vector3(.13*cos(j+stem),.17+.23*absf(sin(j*1.9+stem)),.09*sin(stem))
			piece((tip+base)*.5,Vector3(.018,tip.distance_to(base),.009),"a8976a" if stem%3 else "8a7b55",Basis(Quaternion(Vector3.UP,base.direction_to(tip))))
	# 화분: 나무 받침 위 색 화분 넷, 표지판 서쪽의 적갈색 화분 하나.
	piece(Vector3(.5,.1,FENCE_Z-.35),Vector3(1.4,.2,.42),"76664f")
	for i in 4:
		var pot := Vector3(.02+.32*i,.31,FENCE_Z-.35)
		piece(pot,Vector3(.22,.22,.22),["3d6a94","a3463b","4b7a55","b9b4a6"][i])
		plant("shrub" if i%2 else "fern",pot+Vector3.UP*.11,.17+.05*sin(i*1.7),i*2.4)
	piece(Vector3(-5.3,.12,verge(-5.3)-.3),Vector3(.6,.3,.28),"a5644a")
	plant("shrub",Vector3(-5.3,.27,verge(-5.3)-.3),.36,1.1)
	boundary(-.2,FENCE_Z-.56,1.2,FENCE_Z-.56)
	boundary(-5.6,verge(-5.3)-.44,-5.,verge(-5.3)-.44)
	piece(Vector3(-18.09,.61,3.41),Vector3(.74,1.52,.41),"d7d8d6")
	piece(Vector3(-18.09,1.41,3.41),Vector3(.82,.09,.47),CREAM)
	piece(Vector3(-18.09,.69,3.18),Vector3(.04,1.27,.04),SASH)
	boundary(-18.66,3.16,-17.52,3.16)
	# 굽이 바로 앞 작은 안내판은 철망 안쪽으로 붙인다.
	tube(pipes,Vector3(-24.08,3.12,3.78),.106,6.94,"746f69")
	for dx: float in [-.61,.61]:
		tube(pipes,Vector3(-25.22+dx,.94,3.65),.046,2.22,SASH)
	for y in [.86,1.67]:
		piece(Vector3(-25.22,y,3.64),Vector3(1.47,.77,.088),"d3d2cc")
	boundary(-25.93,3.55,-23.98,3.55)
	var poles := [Vector3(-21.,-.16,-2.82),Vector3(4.53,.03,-3.31),
			Vector3(-6.65,-.04,4.27),Vector3(17.,.08,4.14)]
	for i in poles.size():
		var p: Vector3 = poles[i]
		tube(pipes,p+Vector3.UP*4.5,.124,9.44,POST)
		boundary(p.x-.09,p.z,p.x+.09,p.z)
		for h: float in [1.01,2.15,5.76,6.31,8.56]:
			tube(pipes,p+Vector3.UP*h,.134,.052,"45494a")
		piece(p+Vector3.UP*8.4,Vector3(.079,.08,1.64),SASH)
		if i==0 or i==2:
			continue
		for line in 4:
			var old := p
			for k in 13:
				var t := k/12.
				var q := p.lerp(poles[i-1],t)+Vector3(0,8.53-line*.48-3.1*t*(1.-t),line*.36-.56)
				if k>0:
					span(old,q,.021,.021,"26282b")
				old=q
	var board := Vector3(-3.14,1.84,verge(-3.14)-.08)
	for dx: float in [-.25,.25]:
		tube(pipes,Vector3(board.x+dx,1.08,board.z+.03),.028,2.49,"9a5a32")
	piece(board,Vector3(.83,.69,.048),"7a4f36")
	for k in 5:  # 벗겨진 흰 얼룩
		piece(board+Vector3(-.3+.15*k,.25*sin(k*2.1),-.027),Vector3(.1+.05*(k%2),.12+.06*(k%3),.01),"c8bca8")
	var cover := Vector3(-10.5,-.058,-.18)
	piece(cover,Vector3(1.58,.035,1.48),"444854")
	for side: float in [-1.,1.]:
		piece(cover+Vector3(.78*side,.021,0),Vector3(.044,.012,1.5),"a8a599")
		piece(cover+Vector3(0,.021,.73*side),Vector3(1.6,.012,.044),"a8a599")
	finish_tubes(pipes)

# 역 뒤 저층부와 옥탑. 선로에서 보이는 면 외의 깊이와 뒷면은 추정.
func skyline() -> void:
	# 서쪽 굽이 너머의 흰 부속동. 철망과 선로 사이 빈터 뒤에 둔다.
	var shed := to_local(Vector3(62.,2.89,-12.82))
	var axes_shed := basis.inverse()*Basis(Vector3.UP,.07)
	piece(shed+Vector3.UP*1.6,Vector3(6.4,3.42,2.88),"dfdeda",axes_shed)
	piece(shed+Vector3.UP*3.34,Vector3(6.66,.18,3.11),"b7b9b8",axes_shed)
	for k in 3:
		var opening := shed+axes_shed*Vector3(-2.+k*2.,1.8,-1.47)
		piece(opening,Vector3(1.55,1.06,.08),"8a8d89",axes_shed)
		piece(opening-axes_shed.z*.05,Vector3(1.43,.95,.05),"4e5659",axes_shed)
	for house in [[37.8,35.2,16.4,6,"806d64"],[88.,46.,13.,4,"b7ac9d"],[136.,27.,16.,5,"b1afa5"],[153.,21.,17.6,3,"9c9284"],[176.,2.,23.,5,"995e4f"]]:
		var floors: int = house[3]
		var w: float = house[2]
		var level_h := 4.32 if floors==3 else 3.03
		var h := floors*level_h
		var base := to_local(Vector3(house[0],2.6,house[1]))
		var axes := basis.inverse()
		piece(base+Vector3.UP*h*.5,Vector3(w,h,9.),house[4],axes)
		piece(base+Vector3.UP*h,Vector3(w+.36,.28,9.34),CREAM,axes)
		if floors==5 and house[0]==136.:
			var tower := base-axes.x*5.35-axes.z*3.3
			piece(tower+Vector3.UP*(h*.5+1.96),Vector3(4.31,h+4.12,4.21),"cdcac4",axes)
			piece(tower+Vector3.UP*(h+4.1),Vector3(4.68,.23,4.59),CREAM,axes)
			for j in 6:
				piece(tower+Vector3.UP*(2.36+2.95*j)-axes.z*2.16,Vector3(1.6,1.64,.14),"525b5d",axes)
		if house[0]==37.8:
			# 서쪽 굽이에서 옆면의 발코니까지 보인다.
			for k in floors:
				var floor_at := base+Vector3.UP*(k*3.03+.48)
				piece(floor_at-axes.z*4.94,Vector3(w+.24,.18,1.1),"b7aa98",axes)
				piece(floor_at-axes.z*5.39+Vector3.UP*.57,Vector3(w+.16,.97,.11),"99867b",axes)
				piece(floor_at+axes.x*(w*.5+.24),Vector3(.74,.18,9.61),"b7aa98",axes)
				for j in 3:
					piece(floor_at+axes.x*(w*.5+.018)+axes.z*(j-1)*2.6+Vector3.UP*1.44,Vector3(.06,1.29,1.51),GLASS,axes)
		for level in floors:
			var mid := base+Vector3.UP*(level_h*(level+.58))-axes.z*4.56
			piece(mid-Vector3.UP*.86,Vector3(w+.08,.13,.43),"77685c",axes)
			if floors==3:
				piece(mid+Vector3.UP*1.29,Vector3(w+.5,.29,.49),CREAM,axes)
				for j in 9:
					piece(mid+axes.x*(j-4)*w/8.,Vector3(.25,level_h,.44),"b3a99e",axes)
			for j in 3:
				piece(mid-axes.x*(w*.5+.03)+axes.z*(1.4+2.76*j),Vector3(.097,1.61,1.27),GLASS,axes)
			for j in 8:
				piece(mid+axes.x*(j-3.5)*w/8.,Vector3(w*.087,level_h*.49,.068),GLASS,axes)

static func canopy(p: Vector3,extent: Vector3) -> Vector3:
	# 역 정원 산책로와 줄기는 유지하고 철길 사이로 보이는 수관만 낮춘다.
	if p.x>50. and p.x<66. and p.z> -12. and p.z<16. and p.y<4.6:
		return extent*Vector3(.51,.41,.51)
	if p.x>150. and p.x<168. and p.z> -27. and p.z< -17. and p.y<4.6:
		return extent*Vector3(.52,.42,.52)
	if p.x>87. and p.x<151. and p.z> -8. and p.z<27. and p.y<4.6:
		return extent*Vector3(.38,.30,.38)
	return extent

static func mesh_fence(rail: HareStructure,a: Vector3,b: Vector3) -> bool:
	if a.x<80. or b.x>117. or a.z> -23. or b.z> -23.:
		return false
	rail.piece(a+Vector3.UP*.58,Vector3(.057,1.25,.057),POST)
	for h: float in [.09,1.12]:
		rail.span(a+Vector3.UP*h,b+Vector3.UP*h,.036,.036,POST)
	# 기둥 양쪽에서 잘리는 철사도 원래 대각선의 기울기를 유지한다.
	var length := a.distance_to(b)
	var axis := a.direction_to(b)
	for i in range(-5,ceili(length*10.)):
		var origin := i*.1
		var left := maxf(0.,origin)
		var right := minf(length,origin+.54)
		if right-left<.002:
			continue
		for slope: float in [-1.9,1.9]:
			var start := a+axis*left+Vector3.UP*(.605+slope*(left-origin-.27))
			var end := a+axis*right+Vector3.UP*(.605+slope*(right-origin-.27))
			rail.span(start,end,.007,.007,"777a74")
	return true
