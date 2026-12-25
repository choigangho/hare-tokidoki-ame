extends "res://world/districts/east/CornerBlocks.gd"
## 학교 옹벽 맞은편 골목의 동쪽 집들(N117·N120·N126). 회색 널벽 집, 까치발을 댄 주황 2층집, 골함석 담, 흰 널벽 별채, 널빤지 담.
## x는 옹벽 모퉁이 앞에서 서쪽으로, z는 골목 쪽으로, 높이는 골목 바닥(17.90)에서 잰다. 칸 자리는 N117·N120·N126 사진의 각도로 쟀다.
## 계량기·홈통·문패·등은 AlleyEastGoods.gd가 놓는다. 지붕 뒤쪽과 옥상, 집의 뒷면은 지어냈다.
const AT := Vector3(285.5,17.90,-165.6)
const WAY := Vector3(-.9581,0,.2864)
const GREY_LAP := "858680"
const SOFFIT := "aeb0a9"
const WHITE_COAT := "c3c1b8"
const TAN := "7a695b"
const RUSSET := "684a3d"
const PEACH := "8f6a55"
const TIN_BLUE := "7d8a97"
const MOSS := ["353f24","434d2e","1a1e17","5f695c","3a4527","272d1b","6e776c"]
const GOLD := "8c6a3c"
const ALU := "a9adab"
const PRESSED := ["pebble","pebble_paper","vinyl","glass_frost","glass_wave"]
const Floor := preload("res://world/districts/east/AlleyFloor.gd")
const Line := preload("res://world/districts/east/SchoolFront.gd")

func build_east(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1170
	low()
	home()
	grey_house()
	orange_house()
	tin_fence()
	white_shed()
	plank_fence()
	aprons()
	gym_flank()
	wall = Transform3D.IDENTITY
	lane_floor()
	rock_face()
	finish_coats()

func home() -> void:
	wall = Transform3D(Basis(WAY,Vector3.UP,WAY.cross(Vector3.UP)),AT)
	ledges.clear()
	shades.clear()

# 처마 홈통은 소품 쪽에서 따로 놓는다.
func gutter(_x0: float,_x1: float,_y: float,_z: float) -> void:
	pass

# 넓은 널을 겹쳐 댄 외벽. 이음마다 어두운 틈이 한 줄씩 있다.
func lap(area: Array,z: float,tint: String,holes := [],pitch := .19) -> void:
	const THICK := .016
	const GAP := .015
	var count := maxi(1,roundi((area[3]-area[2])/pitch))
	var high: float = (area[3]-area[2])/count
	for i in count:
		var y0: float = area[2]+i*high
		var hue := Color(tint).darkened(.05*dice.randf())
		var seed := dice.randf()
		for c: Array in open_columns([area[0],area[1],y0,y0+high],holes.map(func(h: Array) -> Array: return [h[0],h[1],clampf(h[2],y0,y0+high),clampf(h[3],y0,y0+high)]).filter(func(h: Array) -> bool: return h[3]-h[2]>.002)):
			var u := Vector3(c[1]-c[0],0,0)
			var low_y: float = c[2]
			if absf(low_y-y0)<.001:
				patch("plain",Vector3(c[0],y0,z),u,Vector3(0,GAP,0),Color("4b4a45"),.6)
				patch("skin_board",Vector3(c[0],y0+GAP,z),u,Vector3(0,0,THICK),hue.darkened(.4),.6)
				low_y += GAP
			var a := lerpf(THICK,.003,(low_y-y0)/high)
			var e := lerpf(THICK,.003,(c[3]-y0)/high)
			patch("skin_board",Vector3(c[0],low_y,z+a),u,Vector3(0,c[3]-low_y,e-a),hue,.35,seed)

func box_wall(x0: float,x1: float,y0: float,y1: float,z0: float,skin: String,tint: String) -> void:
	# 옆면 둘과 뒷면
	patch(skin,Vector3(x0,y0,z0),Vector3(0,0,-z0),Vector3(0,y1-y0,0),Color(tint),.5)
	patch(skin,Vector3(x1,y0,0),Vector3(0,0,z0),Vector3(0,y1-y0,0),Color(tint),.5)
	patch(skin,Vector3(x1,y0,z0),Vector3(x0-x1,0,0),Vector3(0,y1-y0,0),Color(tint),.8)

# --- 회색 널벽 집 ---------------------------------------------------------

func grey_house() -> void:
	const EAVE := 2.45
	const END := 7.95
	const DEEP := -4.6
	const NOOK := 6.36
	shade(-.2,END,EAVE,.75,.62)
	ledge(-.2,NOOK,.96,.95,.45)
	ledge(2.7,4.8,.50,.5,.8)
	var holes := [[.62,1.98,1.12,2.0],[5.24,6.12,.05,2.0]]
	# 위는 널, 아래는 푸른 기가 도는 매끈한 미장
	lap([0.,NOOK-.24,.97,EAVE],.0,GREY_LAP,holes)
	plaster("skin_paint",[0.,NOOK-.24,-.35,.97],.006,"9a9d9e",holes,.0)
	solid("bare",(NOOK-.24)*.5,.975,.014,NOOK-.24,.022,.030,"8b8a83",.004)
	box_wall(0.,END,-3.4,EAVE,DEEP,"skin_paint","8f8c81")
	# 개수대 위의 작은 창과 쇠창살
	reveal("skin_paint",[.62,1.98,1.12,2.0],.0,-.06,"8a877c")
	patch("plain",Vector3(.62,1.12,-.055),Vector3(1.36,0,0),Vector3(0,.88,0),Color("7f837f"),.4)
	frame(1.3,1.56,-.02,1.30,.82,[.5],ALU,"steel",.034)
	for i in 11:
		pipe([Vector3(.60+i*.142,1.06,.095),Vector3(.60+i*.142,2.06,.095)],.0085,"b7b3a6")
	for y: float in [1.14,1.98]:
		solid("steel",1.31,y,.095,1.50,.026,.012,"b7b3a6",.003)
	# 상자처럼 튀어나온 창: 비닐을 댄 유리, 붉은 갈색 옆판, 함석 턱
	const X0 := 2.72
	const X1 := 4.74
	const OUT := .30
	solid("steel",(X0+X1)*.5,1.965,OUT*.5+.02,X1-X0+.16,.03,OUT+.12,"6a665c",.006)
	solid("steel",(X0+X1)*.5,.575,OUT*.5+.035,X1-X0+.12,.026,OUT+.14,"c1c4c2",.006)
	solid("steel",(X0+X1)*.5,.545,OUT+.095,X1-X0+.12,.07,.012,"b4b7b5",.003)
	solid("wood",X1+.018,1.26,OUT*.5+.02,.034,1.38,OUT+.05,"80502f",.005)
	solid("wood",X0-.018,1.26,OUT*.5+.02,.034,1.38,OUT+.05,"80502f",.005)
	patch("plain",Vector3(X0,.60,OUT-.075),Vector3(X1-X0,0,0),Vector3(0,1.35,0),Color("6d7476"),.4)
	frame((X0+X1)*.5,1.27,OUT,X1-X0-.08,1.26,[.47],ALU,"steel",.044,[],false)
	vinyl(X0+.10,X0+.93,.70,1.86,OUT-.03)
	vinyl(X0+1.03,X1-.10,.70,1.86,OUT-.03)
	# 창 위 환기구가 뜯겨 나간 자리
	solid("wood",3.92,2.14,.012,.20,.17,.012,"3a2a20",.003)
	# 알루미늄 문. 위 짝에는 누런 주름 천이 비친다.
	const D0 := 5.24
	const D1 := 6.12
	reveal("skin_paint",[D0,D1,.05,2.0],.0,-.05,"8a877c")
	for x: float in [D0+.028,D1-.028]:
		solid("steel",x,1.02,.012,.056,1.96,.075,"8f9493",.005)
	solid("steel",(D0+D1)*.5,1.975,.012,D1-D0,.056,.075,"8f9493",.005)
	solid("steel",(D0+D1)*.5,.075,.030,D1-D0,.05,.11,"85898a",.005)
	for x: float in [D0+.105,D1-.105]:
		solid("steel",x,1.01,-.010,.095,1.84,.034,ALU,.004)
	for item: Array in [[1.89,.10],[.90,.12],[.16,.12]]:
		solid("steel",(D0+D1)*.5,item[0],-.010,D1-D0-.22,item[1],.034,ALU,.004)
	patch("steel",Vector3(D0+.14,.20,-.012),Vector3(D1-D0-.28,0,0),Vector3(0,.66,0),Color("9da2a2"),.3)
	curtain(D0+.13,D1-.13,.95,1.86,-.030,"b3ae84",.11,.008,.6)
	pane((D0+D1)*.5,1.40,-.010,D1-D0-.29,.90)
	pipe([Vector3(D0+.12,.86,.0),Vector3(D0+.12,.86,.055)],.016,"c6c9c6","steel",12)
	pipe([Vector3(D0+.12,.86,.040),Vector3(D0+.12,.86,.066)],.027,"8d918f","steel",18)
	solid("steel",D0+.12,.79,.010,.05,.11,.006,"b9bcba",.002)
	# 문 옆에 처마에서 매달린 널 칸막이
	lap([NOOK-.24,NOOK,.72,EAVE],.03,GREY_LAP,[],.24)
	patch("skin_paint",Vector3(NOOK,.72,.045),Vector3(0,0,-.95),Vector3(0,EAVE-.72,0),Color("8e8b80"),.4)
	patch("skin_paint",Vector3(NOOK-.24,.72,-.02),Vector3(0,0,.065),Vector3(0,EAVE-.72,0),Color("7b786e"),.4)
	# 움푹한 칸: 안쪽 벽, 동쪽 집과 맞댄 벽, 작은 쇠격자 환기창, 갈색 함
	const BACK := -.95
	shade(NOOK,END,EAVE,2.4,.55)
	lap([NOOK,END,-.1,EAVE],BACK,GREY_LAP,[],.21)
	var keep := wall
	wall = keep*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)*Basis(Vector3.UP,PI),Vector3(END-.30,0,0))
	shade(-1.,1.5,EAVE,2.4,.5)
	lap([-.95,.0,-.1,EAVE],.0,GREY_LAP,[],.21)
	wall = keep
	ledges.clear()
	shades.clear()
	lap([END-.30,8.12,-.1,EAVE],.0,GREY_LAP,[],.21)
	patch("skin_floor",Vector3(NOOK-.3,.075,.02),Vector3(END-NOOK+.45,0,0),Vector3(0,.0,BACK-.02),Color("7d786d"),.3)
	solid("skin_paint",7.18,1.72,BACK+.022,.36,.28,.030,"9a978b",.006)
	patch("plain",Vector3(7.06,1.63,BACK+.040),Vector3(.24,0,0),Vector3(0,.18,0),Color("1f1e1b"),.3)
	for i in 5:
		solid("steel",7.07+i*.055,1.72,BACK+.046,.008,.18,.008,"8f8a78",.002)
	solid("steel",7.18,1.72,BACK+.050,.24,.008,.008,"8f8a78",.002)
	solid("wood",6.60,.52,-.50,.42,1.10,.44,"84512f",.030)
	solid("steel",6.60,1.12,-.50,.34,.10,.36,"2d2c29",.02)
	# 처마를 받치는 푸른 회색 보와 서까래, 비바람에 바랜 처마 밑
	solid("wood",END*.5,EAVE-.10,.60,END+.10,.17,.055,"76837f",.006)
	for i in 14:
		solid("wood",.15+i*.60,EAVE-.03,.38,.050,.060,.86,"5b574d",.005)
	flat_top("skin_paint",-.1,END,EAVE+.005,-.02,.82,"7e7a6e",false)
	bar(Vector3(6.33,1.98,.04),Vector3(6.33,EAVE-.16,.57),.045,"77827e")
	# 은빛 기와를 얹은 낮은 박공지붕
	eave(-.12,END+.02,EAVE+.03,3.72,3.18,-2.35,"6c747b")
	keep = wall
	wall = keep*Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(END,0,-2.35))
	eave(-.02,END+.12,EAVE+.03,3.72,2.6,.0,"6c747b")
	wall = keep
	for k in 3:
		solid("bare",END*.5-.05,3.80+k*.055,-2.35,END+.18,.05,.30-k*.05,["5f666c","6c747b","7a8288"][k],.014)
	for x: float in [.02,END-.02]:
		gable(x,EAVE,3.68,.0,DEEP,"skin_paint","8f8c81",x<1.)

# 비닐을 덧댄 유리
func vinyl(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	patch("vinyl",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color("8d9698"),.3,dice.randf())

# 옆벽 위의 세모. 바깥쪽이 동쪽이면 east다.
func gable(x: float,low_y: float,peak: float,z0: float,z1: float,skin: String,tint: String,east: bool) -> void:
	const N := 14
	var tool := tool_for(skin)
	var n := Vector3.LEFT if east else Vector3.RIGHT
	for i in N:
		var a := lerpf(z0,z1,float(i)/N)
		var c := lerpf(z0,z1,float(i+1)/N)
		var mid := (z0+z1)*.5
		var ya := lerpf(peak,low_y,absf(a-mid)/absf(z0-mid))
		var yc := lerpf(peak,low_y,absf(c-mid)/absf(z0-mid))
		var ring := [Vector3(x,low_y,a),Vector3(x,low_y,c),Vector3(x,yc,c),Vector3(x,low_y,a),Vector3(x,yc,c),Vector3(x,ya,a)]
		if not east:
			ring.reverse()
		for p: Vector3 in ring:
			dot_at(tool,p,n,Vector2(-p.z,p.y),Color(tint),.076 if skin=="skin_siding" else 0.)

# --- 주황 2층집 -----------------------------------------------------------

func orange_house() -> void:
	const X0 := 8.10
	const X1 := 15.05
	const CEIL := 2.52
	const TOP := 5.45
	const DEEP := -7.2
	# 처마 밑 천장. 앞 끝은 검은 물받이 널이다.
	shades.clear()
	flat_top("skin_paint",X0-.02,X1+.05,CEIL-.02,-.4,.74,SOFFIT,false)
	solid("wood",(X0+X1)*.5,CEIL+.05,.735,X1-X0+.08,.14,.030,"2b2724",.005)
	flat_top("steel",X0-.02,X1+.05,CEIL+.12,.0,.76,"6f6a5e")
	# 둥글고 굵은 회갈색 홈통과 토막을 잇는 고리
	pipe([Vector3(X0,CEIL+.045,.805),Vector3(X1+.06,CEIL+.015,.805)],.054,"8f8b82","steel",14)
	for i in 4:
		var x := X0+.9+i*1.75
		pipe([Vector3(x,CEIL+.041-.0043*i*1.75,.805),Vector3(x+.05,CEIL+.041-.0043*i*1.75,.805)],.060,"77736a","steel",14)
	porch(X0,CEIL)
	shop_side(CEIL)
	# 2층 앞벽과 옆벽
	shade(X0,X1,TOP,.7,.5)
	ledge(X0,X1,TOP-.1,2.6,.4)
	var holes := [[9.75,12.35,2.95,4.75],[13.25,14.35,3.45,4.55]]
	plaster("stucco",[X0,X1,CEIL+.12,TOP],.0,TAN,holes,.10)
	window(9.75,12.35,2.95,4.75,-.06,3,"8b9190","6f7a80")
	window(13.25,14.35,3.45,4.55,-.06,2,"8b9190","8d9086")
	balcony()
	# 동쪽은 거친 뿜칠, 서쪽은 군데군데 갈아 낀 붉은 갈색 골판
	var keep := turn_side(X0,-DEEP,false)
	ledge(0,-DEEP,TOP,3.,.55)
	plaster("stucco",[0,-DEEP,-.5,TOP],.0,TAN)
	# 회색 집 지붕과 만나는 자리에 덧댄 파란 함석 물막이. 벽에 붙는 판, 앞으로 꺾인 갓, 아래 접힌 턱
	var cap := -DEEP-1.2
	solid("steel",cap,3.785,.008,1.5,.15,.010,"2f5f7b",.002)
	solid("steel",cap,3.725,.045,1.5,.008,.078,"386b87",.002)
	solid("steel",cap,3.700,.082,1.5,.056,.007,"2b5672",.002)
	for i in range(6):
		solid("steel",cap-.66+i*.264,3.825,.016,.016,.016,.006,"8c9293",.003)
	turn_back(keep)
	keep = turn_side(X1,-DEEP,true)
	ledge(0,-DEEP,TOP,3.2,.5)
	ledge(3.1,4.0,3.75,1.3,.6)
	var out := [[3.15,3.95,3.75,4.55]]
	siding([0,4.02,1.05,TOP],.0,PEACH,out,.06)
	siding([4.02,5.45,1.05,TOP],.004,RUSSET)
	siding([5.45,-DEEP,1.05,TOP],.0,"97806f")
	window(3.15,3.95,3.75,4.55,-.04,2,"b9bcb8","3a4448")
	solid("wood",3.55,4.72,.17,1.10,.035,.36,"5d3f2c",.006)
	for x: float in [3.10,4.0]:
		bar(Vector3(x,4.50,.02),Vector3(x,4.70,.30),.028,"5d3f2c")
	siding([0,-DEEP,-.6,1.05],.012,TIN_BLUE)
	solid("steel",-DEEP*.5,1.06,.02,-DEEP,.05,.03,"66707a",.004)
	turn_back(keep)
	patch("skin_siding",Vector3(X1,-4.,DEEP),Vector3(X0-X1,0,0),Vector3(0,TOP+4.,0),Color("80492f"),.9,.076)
	# 지붕: 낮은 물매의 기와. 용마루는 골목과 나란하다.
	const RISE := 6.95
	eave(X0-.28,X1+.30,TOP+.02,RISE,4.30,-3.6,"4d5358")
	keep = wall
	wall = keep*Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(X1,0,-3.6))
	eave(-.30,X1-X0+.28,TOP+.02,RISE,4.30,.0,"4d5358")
	wall = keep
	for k in 3:
		solid("bare",(X0+X1)*.5,RISE+.07+k*.055,-3.6,X1-X0+.62,.05,.30-k*.05,["41464a","4d5358","5a6065"][k],.014)
	gable(X0-.002,TOP,RISE-.05,.0,DEEP,"stucco",TAN,true)
	gable(X1+.002,TOP,RISE-.05,.0,DEEP,"skin_siding",PEACH,false)
	for x: float in [X0-.27,X1+.29]:
		for side: float in [-1.,1.]:
			bar(Vector3(x,TOP-.06,-3.6+side*4.28),Vector3(x,RISE-.06,-3.6),.10,"5a4030")
	feet.append(wall*Vector3(8.35,0,.2))
	feet.append(wall*Vector3(11.52,0,.2))

func window(x0: float,x1: float,y0: float,y1: float,z: float,count: int,tint: String,back: String) -> void:
	sash(x0,x1,y0,y1,z,count,tint,back,.05)

# 까치발: 아래는 검은 벽돌 타일, 위는 흰 미장. 처마 쪽으로 둥글게 벌어진다.
func bracket(x: float,ceiling: float) -> void:
	const W := .30
	const BASE := 1.02
	const N := 16
	var reach := func(y: float) -> float:
		var t := clampf((y-1.35)/(ceiling-.02-1.35),0.,1.)
		return .235+.50*(1.-sqrt(maxf(0.,1.-t*t)))
	solid("mortar",x,BASE*.5-.1,.02,W-.012,BASE+.2,.42,"8d8b84",.004)
	var lines := 13
	for j in lines:
		var y := (j+.5)*BASE/lines
		for i in 3:
			var w := W/2.
			var c := x-W*.5+(i+(.5 if j%2==0 else .0))*w
			var a := maxf(x-W*.5,c-w*.5)+.005
			var e := minf(x+W*.5,c+w*.5)-.005
			if e-a>.02:
				solid("tile",(a+e)*.5,y,.232,e-a,BASE/lines-.011,.014,["191b1f","212429","14161a"][dice.randi()%3],.003)
		for side: float in [-1.,1.]:
			for i in 3:
				var w := .145
				var c := .235-(i+(.5 if j%2==0 else .0))*w
				var a := maxf(-.19,c-w*.5)+.005
				var e := minf(.235,c+w*.5)-.005
				if e-a>.02:
					solid("tile",x+side*(W*.5+.002),y,(a+e)*.5,.014,BASE/lines-.011,e-a,["191b1f","212429","14161a"][dice.randi()%3],.003)
	var hue := Color(WHITE_COAT)
	for k in N:
		var y0 := lerpf(BASE,ceiling,float(k)/N)
		var y1 := lerpf(BASE,ceiling,float(k+1)/N)
		var z0: float = reach.call(y0)
		var z1: float = reach.call(y1)
		patch("stucco",Vector3(x-W*.5,y0,z0),Vector3(W,0,0),Vector3(0,y1-y0,z1-z0),hue.darkened(.05 if z1-z0<.02 else .22*(z1-z0)/(y1-y0)),.3)
		for side: float in [-1.,1.]:
			var p := [Vector3(x+side*W*.5,y0,-.20),Vector3(x+side*W*.5,y0,z0),Vector3(x+side*W*.5,y1,z1),Vector3(x+side*W*.5,y1,-.20)]
			if side>0.:
				p.reverse()
			var n := Vector3(side,0,0)
			quad("stucco",p,[n,n,n,n],p.map(func(v: Vector3) -> Vector2: return Vector2(v.z,v.y)),hue)

# 까치발 둘 사이의 움푹한 현관. 금빛 알루미늄 미닫이 네 짝과 무늬 유리 고창이다.
func porch(x0: float,ceiling: float) -> void:
	const L := 8.50
	const R := 11.37
	const Z := -.34
	bracket(8.35,ceiling)
	bracket(11.52,ceiling)
	shade(L,R,ceiling,1.,.65)
	patch("stucco",Vector3(x0,-.4,Z-.02),Vector3(R+.3-x0,0,0),Vector3(0,ceiling+.4,0),Color(WHITE_COAT).darkened(.1),.4)
	patch("stucco",Vector3(L,-.1,.0),Vector3(0,0,Z),Vector3(0,ceiling+.1,0),Color(WHITE_COAT).darkened(.16),.4)
	patch("stucco",Vector3(R,-.1,Z),Vector3(0,0,-Z),Vector3(0,ceiling+.1,0),Color(WHITE_COAT).darkened(.16),.4)
	solid("skin_floor",(L+R)*.5,.045,-.10,R-L,.11,.52,"8c877c",.012)
	var w := (R-L-.10)/4.
	# 바탕의 어두운 안쪽
	patch("plain",Vector3(L+.05,.10,Z+.02),Vector3(R-L-.10,0,0),Vector3(0,2.24,0),Color("23211d"),.5)
	for x: float in [L+.03,R-.03]:
		solid("steel",x,1.22,Z+.07,.060,2.28,.12,GOLD,.006)
	for item: Array in [[2.33,.06],[1.92,.075],[.115,.05]]:
		solid("steel",(L+R)*.5,item[0],Z+.07,R-L,item[1],.12,GOLD,.006)
	for i in 4:
		var a := L+.05+i*w
		var z := Z+(.085 if i%2 else .055)
		for px: float in [a+.022,a+w-.022]:
			solid("steel",px,1.01,z,.044,1.76,.028,"9b7642",.004)
		for item: Array in [[1.86,.05],[.88,.055],[.17,.075]]:
			solid("steel",a+w*.5,item[0],z,w-.08,item[1],.026,"a98149",.004)
		solid("steel",a+w*.5,.915,z+.016,w-.08,.012,.010,"d8bc84",.002)
		pebble(a+.04,a+w-.04,.91,1.84,z-.006,"8f8674" if i==0 else "4d564c",i==0)
		pebble(a+.04,a+w-.04,.21,.85,z-.006,"857b69" if i==0 else "474f46",i==0)
		if i==3:
			for k in 4:
				solid("steel",a+.10+k*.13,1.36,z+.018,.012,.92,.012,"9b7642",.002)
	for i in 2:
		var a := L+.06+i*(R-L-.12)*.5
		pebble(a+.03,a+(R-L-.12)*.5-.03,1.97,2.29,Z+.06,"5c645c",false)
	solid("steel",(L+R)*.5,2.13,Z+.075,.045,.34,.06,GOLD,.004)

# 올록볼록한 무늬 유리. paper면 안쪽에 바랜 종이를 붙여 얼룩이 비친다.
func pebble(x0: float,x1: float,y0: float,y1: float,z: float,tint: String,paper: bool) -> void:
	patch("pebble_paper" if paper else "pebble",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(tint),.25,dice.randf())

# 은색 미닫이의 유리. glass_frost는 곱게 간 유리, glass_wave는 굵게 물결친 고창이다.
func glass(skin: String,x0: float,x1: float,y0: float,y1: float,z: float,tint: String) -> void:
	patch(skin,Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(tint),.25,dice.randf())

# 골이 잘고 이음매가 없는 외벽 골판
func siding(area: Array,z: float,tint: String,holes := [],depth := .0) -> void:
	for c: Array in open_columns(area,holes):
		patch("skin_siding",Vector3(c[0],c[2],z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(tint),.3,.076)
	if depth>0.:
		for hole: Array in holes:
			reveal("skin_paint",hole,z,z-depth,tint)

func recipe(skin: String) -> Array:
	if skin=="skin_board":
		return [4,0.]
	if skin=="skin_paint":
		return [4,0.]
	if skin=="stucco":
		return [10,0.,"p_mortar_spray",1.2]
	if skin in PRESSED:
		return super.recipe("plain")
	return super.recipe(skin)

func skin_material(skin: String) -> ShaderMaterial:
	if skin not in PRESSED:
		return super.skin_material(skin)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float paper = 0.;
uniform float crumple = 0.;
// 무늬의 잘기와 볼록한 정도
uniform float pg_grain = 62.;
uniform float pg_swell = 1.;
global uniform float wx_day;
global uniform float wx_lamp;
varying vec4 pg_paint;
void vertex() {
	pg_paint = CUSTOM0;
}
float pg_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float pg_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(pg_dot(c),pg_dot(c+vec2(1.,0.)),f.x),mix(pg_dot(c+vec2(0.,1.)),pg_dot(c+vec2(1.,1.)),f.x),f.y);
}
float pg_bump(vec2 q) {
	return pg_noise(q)*.6+pg_noise(q*2.3+4.)*.4;
}
void fragment() {
	vec2 pg_uv = UV*pg_grain;
	if (crumple>.5) {
		// 구겨진 비닐: 비스듬히 당겨진 주름
		pg_uv = vec2(UV.x*5.+UV.y*3.1,UV.y*2.2-UV.x*1.3)+pg_noise(UV*4.+pg_paint.a*7.)*1.3;
		pg_uv *= 1.7;
	}
	float pg_h = pg_bump(pg_uv);
	vec2 pg_slope = vec2(pg_bump(pg_uv+vec2(.35,0.))-pg_h,pg_bump(pg_uv+vec2(0.,.35))-pg_h);
	float pg_near = 1.-smoothstep(.25,.9,fwidth(pg_uv.x));
	vec3 col = pg_paint.rgb*mix(.72,1.18,pg_noise(UV*vec2(3.1,2.3)+pg_paint.a*9.));
	// 볼록한 알갱이마다 바깥 빛이 맺힌다.
	col *= 1.+pg_swell*pg_near*clamp(pg_slope.x*1.6-pg_slope.y*2.2,-.55,1.2)*(crumple>.5 ? .45 : 1.);
	if (paper>.5) {
		float pg_drip = smoothstep(.18,.0,abs(fract(UV.x*7.)-.5))*step(.55,pg_noise(vec2(floor(UV.x*7.),3.)));
		float pg_tear = smoothstep(.50,.62,pg_noise(UV*vec2(5.,3.)+7.));
		col = mix(col,vec3(.42,.36,.24),pg_drip*.45);
		col = mix(col,vec3(.17,.085,.055),pg_tear*.6);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = vec3(.5+pg_slope.x*.55*pg_near*pg_swell,.5+pg_slope.y*.55*pg_near*pg_swell,1.);
	NORMAL_MAP_DEPTH = .8;
	ROUGHNESS = .22;
	SPECULAR = .5;
	// 밤에는 현관 안의 불빛이 유리와 바랜 종이에 밴다.
	EMISSION = crumple>.5 ? vec3(0.) : col*vec3(1.,.60,.30)*1.7*wx_lamp*(1.-wx_day);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("pg_grain",{"glass_frost":150.,"glass_wave":17.}.get(skin,62.))
	mat.set_shader_parameter("pg_swell",{"glass_frost":.16,"glass_wave":.8}.get(skin,1.))
	mat.set_shader_parameter("paper",1. if skin=="pebble_paper" else 0.)
	mat.set_shader_parameter("crumple",1. if skin=="vinyl" else 0.)
	return mat

# 까치발 서쪽: 검은 타일 허리벽에 쇠격자, 은색 미닫이, 흰 벽의 창과 초록 타일
func shop_side(ceiling: float) -> void:
	const L := 11.67
	const D0 := 12.05
	const D1 := 13.78
	const W0 := 14.02
	const W1 := 14.98
	const END := 15.05
	shades.clear()
	ledges.clear()
	shade(L,END,ceiling,.7,.5)
	ledge(W0-.05,W1+.05,.98,.6,.6)
	var holes := [[D0,D1,.0,2.24],[W0,W1,1.02,1.80]]
	plaster("stucco",[L,END,-.4,ceiling],.0,WHITE_COAT,holes,.09)
	bricks(L,D0-.02,.0,1.06,.012,.088,["191b1f","212429","14161a"])
	# 실외기 앞을 막은 쇠격자
	for i in 6:
		pipe([Vector3(L+.03+i*.062,.10,.060),Vector3(L+.03+i*.062,1.02,.060)],.0045,"9a9c94","steel",6)
	for i in 16:
		pipe([Vector3(L+.02,.10+i*.061,.064),Vector3(L+.35,.10+i*.061,.064)],.0045,"9a9c94","steel",6)
	solid("steel",L+.185,1.03,.06,.37,.025,.025,"a7a99f",.004)
	# 은색 미닫이 두 짝과 물결무늬 고창
	const Z := -.03
	patch("plain",Vector3(D0,.0,Z-.05),Vector3(D1-D0,0,0),Vector3(0,2.24,0),Color("1f2226"),.5)
	for x: float in [D0+.025,D1-.025]:
		solid("steel",x,1.12,Z+.03,.05,2.24,.12,ALU,.005)
	for item: Array in [[2.215,.05],[1.80,.065],[.02,.045]]:
		solid("steel",(D0+D1)*.5,item[0],Z+.03,D1-D0,item[1],.12,ALU,.005)
	glass("glass_wave",D0+.05,D1-.05,1.835,2.19,Z+.01,"4d4741")
	var cut := D0+(D1-D0)*.42
	for leaf_of: Array in [[D0+.05,cut+.02,.0],[cut-.02,D1-.05,.028]]:
		var a: float = leaf_of[0]
		var c: float = leaf_of[1]
		var z: float = Z+leaf_of[2]
		for x: float in [a+.022,c-.022]:
			solid("steel",x,.90,z+.01,.044,1.74,.026,ALU,.004)
		for item: Array in [[1.745,.045],[.62,.055],[.085,.09]]:
			solid("steel",(a+c)*.5,item[0],z+.01,c-a-.08,item[1],.024,ALU,.004)
		glass("glass_frost",a+.04,c-.04,.65,1.73,z+.004,"44454d")
		glass("glass_frost",a+.04,c-.04,.13,.60,z+.004,"3f4146")
	solid("steel",cut+.03,1.02,Z+.052,.020,.16,.012,"6b6e6d",.003)
	solid("skin_floor",(D0+D1)*.5,-.03,.10,D1-D0+.1,.09,.30,"89857a",.012)
	# 창: 자주색 커튼과 레이스, 창턱의 종이 상자
	patch("plain",Vector3(W0,1.02,-.085),Vector3(W1-W0,0,0),Vector3(0,.78,0),Color("27323a"),.4)
	curtain(W0+.03,W0+.60,1.05,1.78,-.066,"7d7a96",.10,.010,.4)
	curtain(W0+.03,W0+.60,1.36,1.78,-.050,"b9bac4",.07,.007,1.7)
	patch("cloth",Vector3(W0+.62,1.04,-.07),Vector3(.32,0,0),Vector3(0,.74,0),Color("41566a"),.3)
	solid("cloth",W0+.24,1.12,-.040,.36,.15,.04,"8d6a42",.004)
	frame((W0+W1)*.5,1.41,-.020,W1-W0-.07,.71,[.64],ALU,"steel",.034)
	solid("tile",(W0-.10+END)*.5,.995,.035,END-W0+.10,.040,.10,"9a9c96",.006)
	bricks(D1+.02,END,.0,.965,.012,.193,MOSS)

# 유약 바른 벽돌 타일. 줄마다 반 장씩 어긋나고 흰 줄눈이 넓다.
func bricks(x0: float,x1: float,y0: float,y1: float,z: float,wide: float,tones: Array) -> void:
	var high := wide*.46
	var rows_of := roundi((y1-y0)/high)
	high = (y1-y0)/rows_of
	patch("mortar",Vector3(x0,y0-.25,z-.004),Vector3(x1-x0,0,0),Vector3(0,y1-y0+.25,0),Color("c9c8c0"),.4)
	for j in rows_of:
		var x := x0-(wide*.5 if j%2 else 0.)
		while x<x1:
			var a := maxf(x,x0)+.005
			var c := minf(x+wide,x1)-.005
			if c-a>.015:
				var tone := Color(tones[dice.randi()%tones.size()]).darkened(.10*dice.randf())
				solid("tile",(a+c)*.5,y0+(j+.5)*high,z+.002+.0015*dice.randf(),c-a,high-.011,.012,tone.to_html(false),.0025)
			x += wide

# 처마 위로 내민 쇠 난간. 초록 칠이 벗겨졌고 위에는 비치는 골판 지붕이 있다. 이불(GymBalcony.gd)이 여기 걸린다.
func balcony() -> void:
	const X0 := 9.25
	const X1 := 12.91
	const Z := .91
	const BASE := 2.64
	for x: float in [X0,11.08,X1]:
		solid("steel",x,BASE-.02,.48,.05,.07,.98,"54685d",.005)
	for i in 9:
		solid("wood",(X0+X1)*.5,BASE+.03,.08+i*.105,X1-X0+.06,.022,.092,["4a4f46","555a50","41463e"][i%3],.004)
	for y: float in [2.80,3.52]:
		pipe([Vector3(X0,y,Z),Vector3(X1,y,Z)],.018,"3f7d63","steel",8)
		for x: float in [X0,X1]:
			pipe([Vector3(x,y,.0),Vector3(x,y,Z)],.018,"3f7d63","steel",8)
	for i in 25:
		pipe([Vector3(X0+i*(X1-X0)/24.,2.80,Z),Vector3(X0+i*(X1-X0)/24.,3.52,Z)],.0075,"4b8a70","steel",6)
	for side: float in [X0,X1]:
		for i in 6:
			pipe([Vector3(side,2.80,.08+i*.15),Vector3(side,3.52,.08+i*.15)],.0075,"4b8a70","steel",6)
		pipe([Vector3(side,2.62,Z),Vector3(side,4.92,Z)],.022,"8a978f","steel",8)
	# 지붕틀과 때 낀 비닐 골판
	for x: float in [X0,11.08,X1]:
		bar(Vector3(x,4.90,Z+.18),Vector3(x,5.18,.0),.035,"7e8a82")
	pipe([Vector3(X0-.1,4.92,Z),Vector3(X1+.1,4.92,Z)],.020,"7e8a82","steel",8)
	var keep := wall
	wall = keep*Transform3D(Basis(Vector3.RIGHT,-atan2(1.12,.28)),Vector3(0,4.93,Z+.20))
	wavy([X0-.18,X1+.18,.0,1.17],.0,"8f9c8d",.063,.011,"plain")
	wall = keep*Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,atan2(1.12,.28)),Vector3(0,4.92,Z+.20))
	wavy([-X1-.18,-X0+.18,.0,1.17],.0,"727d70",.063,.011,"plain")
	wall = keep

# --- 골함석 담과 헛간 ------------------------------------------------------

# 골함석 여러 장을 이어 세운 담과 쪽문 틈, 그 뒤로 솟은 푸른 박공 헛간
func tin_fence() -> void:
	const Z := -.80
	const X0 := 15.10
	const X1 := 19.42
	ledge(X0,X1,1.75,1.5,.4)
	var x := 16.22
	var tone := 0
	while x<X1-.02:
		var c := minf(x+.92,X1)
		wavy([x,c+.03,-.12,1.78+.012*sin(x*5.)],Z+.006*(tone%2),["5b6163","616769","565c5f"][tone%3],.063,.009)
		for y: float in [.35,1.05,1.62]:
			for k in 4:
				stud(Vector3(x+.08+k*.24,y,Z+.018),.006,Color("5a4a40"),"tin")
		x += .92
		tone += 1
	wavy([X0,15.82,-.12,1.80],Z-.02,"585e60",.063,.009)
	# 녹슨 쪽문 틀과 그 사이로 보이는 푸른 물결판
	for item: Array in [[15.90,1.62],[16.18,1.70]]:
		solid("wood",item[0],item[1]*.5-.1,Z-.01,.060,item[1]+.1,.055,"4a3629",.006)
	solid("wood",16.04,1.56,Z-.01,.34,.05,.05,"4a3629",.006)
	bar(Vector3(15.92,1.30,Z+.02),Vector3(16.12,1.54,Z+.02),.03,"4a3629")
	wavy([15.86,16.24,-.12,1.45],Z-.55,"3f6fa0",.063,.009)
	# 헛간 앞면은 박공. 골판을 지붕 물매에 맞춰 잘랐다.
	const SHED := -1.55
	const PEAK := 17.75
	var i := 0
	var at := X0
	while at<X1+.35:
		var high := 3.30-.36*absf(at+.126-PEAK)
		wavy([at,at+.252,.0,high],SHED,["747a7e","7a8083","6f7579"][i%3],.063,.009)
		at += .252
		i += 1
	for side: float in [-1.,1.]:
		var far := X0-.02 if side<0. else X1+.40
		var low_y := 3.30-.36*absf(far-PEAK)
		bar(Vector3(PEAK,3.36,SHED+.05),Vector3(far,low_y+.05,SHED+.05),.07,"66737d")
	roof_sheet(X0-.02,PEAK,SHED+.12,-6.4,3.30-.36*(PEAK-X0),3.34,"6c7277")
	roof_sheet(PEAK,X1+.40,SHED+.12,-6.4,3.34,3.30-.36*(X1+.40-PEAK),"74797d")
	solid("steel",PEAK,3.40,(SHED-6.3)*.5,.20,.05,4.8,"66737d",.01)

# 옆으로 기운 함석지붕 한 면
func roof_sheet(x0: float,x1: float,z0: float,z1: float,y0: float,y1: float,tint: String) -> void:
	patch("tin",Vector3(x0,y0,z0),Vector3(x1-x0,y1-y0,0),Vector3(0,0,z1-z0),Color(tint),.5)

# --- 흰 널벽 별채 ----------------------------------------------------------

func white_shed() -> void:
	const X0 := 19.50
	const X1 := 23.28
	const EAVE := 2.05
	const Z := -.18
	const WHITE := "a3a39c"
	var keep := wall
	wall = keep*Transform3D(Basis.IDENTITY,Vector3(0,0,Z))
	shade(X0,X1,EAVE,.5,.6)
	ledge(X0,X1,.62,.7,.5)
	var holes := [[19.72,20.44,1.30,1.86],[20.62,21.42,.05,1.84],[22.22,22.94,1.36,1.92]]
	lap([X0,X1,-.25,EAVE],.0,WHITE,holes,.200)
	# 창: 어두운 유리 앞에 굵은 나무 살이 창틀 아래까지 내려온다.
	for hole: Array in [holes[0],holes[2]]:
		reveal("skin_paint",hole,.0,-.06,"8b8a82")
		patch("plain",Vector3(hole[0],hole[2],-.055),Vector3(hole[1]-hole[0],0,0),Vector3(0,hole[3]-hole[2],0),Color("33312c"),.4)
		frame((hole[0]+hole[1])*.5,(hole[2]+hole[3])*.5,-.025,hole[1]-hole[0]-.06,hole[3]-hole[2]-.06,[.5],"3f3329","wood",.030,[],false)
		for y: float in [hole[2]+.03,hole[3]+.02]:
			solid("wood",(hole[0]+hole[1])*.5,y,.060,hole[1]-hole[0]+.20,.045,.040,"5c4028",.005)
		var bars := 8
		for i in bars:
			solid("wood",lerpf(hole[0]+.02,hole[1]-.02,i/float(bars-1)),(hole[2]+hole[3])*.5-.03,.092,.026,hole[3]-hole[2]+.22,.026,["54391f","4a3220","5e4429"][i%3],.004)
	# 붉은 철문: 놋쇠 손잡이와 편지 구멍, 아래쪽 환기 살, 꽃 모양 렌즈
	reveal("steel",holes[1],.0,-.045,"3d2a24")
	for x: float in [20.62,21.42]:
		solid("steel",x,.94,.012,.045,1.86,.06,"4a2a22",.005)
	solid("steel",21.02,1.855,.012,.845,.045,.06,"4a2a22",.005)
	patch("steel",Vector3(20.64,.05,-.012),Vector3(.76,0,0),Vector3(0,1.78,0),Color("5a1816"),.25)
	for i in 6:
		solid("steel",21.05,.20+i*.032,-.004,.42,.018,.016,"3b1614",.003,Basis(Vector3.RIGHT,.5))
	solid("steel",21.10,.80,-.002,.25,.075,.016,"a5854a",.004)
	solid("steel",21.10,.805,.008,.19,.026,.006,"6f5528",.002)
	pipe([Vector3(20.76,.86,-.01),Vector3(20.76,.86,.050)],.014,"c9ccc8","steel",12)
	pipe([Vector3(20.76,.86,.036),Vector3(20.76,.86,.062)],.027,"8d918f","steel",18)
	pipe([Vector3(21.02,1.40,-.012),Vector3(21.02,1.40,.004)],.036,"6d6a62","steel",16)
	pipe([Vector3(21.02,1.40,-.012),Vector3(21.02,1.40,.008)],.014,"2c2926","steel",12)
	solid("skin_floor",21.02,.0,.09,.96,.10,.22,"86827a",.01)
	# 모서리 기둥
	for x: float in [X0-.02,X1+.03]:
		solid("wood",x,EAVE*.5-.1,.01,.10,EAVE+.2,.09,"3b2a20",.006)
	wall = keep
	ledges.clear()
	shades.clear()
	box_wall(X0,X1,-4.4,EAVE,-4.5,"skin_paint","8f8e86")
	keep = turn_side(X0,4.5,false)
	lap([0.,4.5-.16,-.25,EAVE],.0,WHITE,[],.200)
	turn_back(keep)
	# 처마 밑과 골함석 지붕. 동쪽 끝은 비스듬히 접힌 우진각이다.
	flat_top("wood",X0-.3,X1+.32,EAVE-.005,-.2,.36,"4a3a2d",false)
	solid("wood",(X0+X1)*.5,EAVE+.016,.345,X1-X0+.62,.117,.030,"3a2b22",.005)
	for i in 9:
		solid("wood",X0-.2+i*.53,EAVE-.03,.08,.045,.05,.52,"3f3026",.005)
	tin_slope(X0-.32,X1+.32,.38,-2.25,EAVE+.05,3.42,1.55)
	keep = wall
	wall = keep*Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(0,0,-4.5))
	tin_slope(-X1-.32,-X0+.32,.38,-2.25,EAVE+.05,3.42,.0)
	wall = keep
	# 동쪽 비탈면
	var a := Vector3(X0-.32,EAVE+.05,.38)
	var c := Vector3(X0+1.23,3.42,-2.25)
	var e := Vector3(X0-.32,EAVE+.05,-4.88)
	var n := (a-e).cross(c-e).normalized()
	for p: Vector3 in [e,c,a]:
		dot_at(tool_for("tin"),p,n if n.y>0. else -n,Vector2(p.z,p.x),Color("505356"),0.)
	solid("bare",(X0+1.23+X1+.32)*.5,3.455,-2.25,X1-X0-.91,.05,.26,"4a443f",.012)
	solid("bare",(X0+1.23+X1+.32)*.5,3.485,-2.25,X1-X0-.91,.05,.12,"554e48",.018)
	gable(X1+.004,EAVE,3.36,-.0,-4.5,"skin_siding","77766e",false)
	# 서쪽 박공 밖으로 나온 처마의 밑면, 박공널, 도리 끝
	var under := Color("5a4636")
	patch("wood",Vector3(X1,3.385,-2.25),Vector3(.32,0,0),Vector3(0,-1.37,2.63),under,.4)
	patch("wood",Vector3(X1,2.015,-4.88),Vector3(.32,0,0),Vector3(0,1.37,2.63),under,.4)
	for side: float in [1.,-1.]:
		solid("wood",X1+.315,2.715,-2.25+side*1.315,.024,.105,2.98,"4a3428",.004,Basis(Vector3.RIGHT,side*.4803))
		for t: float in [.30,.68]:
			solid("wood",X1+.14,lerpf(3.385,2.015,t)-.045,-2.25+side*2.63*t,.34,.075,.065,"4f3a2b",.005)
	solid("wood",X1+.14,3.315,-2.25,.34,.09,.075,"4f3a2b",.005)

# 물매를 따라 골이 내려오는 함석. hip이 있으면 왼쪽 끝이 비스듬히 잘린다.
func tin_slope(x0: float,x1: float,front_z: float,back_z: float,low_y: float,high_y: float,hip: float) -> void:
	const PITCH := .058
	const PART := 6
	var n := Vector3(0,front_z-back_z,high_y-low_y).normalized()
	var strips := roundi((x1-x0)/PITCH)*PART
	var tool := tool_for("tin")
	var long := Vector2(front_z-back_z,high_y-low_y).length()
	for i in strips:
		var xs := [lerpf(x0,x1,float(i)/strips),lerpf(x0,x1,float(i+1)/strips)]
		var hs := []
		var ns := []
		for k in 2:
			var t := float((i+k)%PART)/PART*TAU
			hs.append(sin(t)*.010)
			ns.append((n+Vector3(-cos(t)*.75,0,0)).normalized())
		var sheet := floori((xs[0]-x0)/.76)
		var tone := Color(["4a4d50","44474a","505355","404346"][sheet%4])
		if fposmod(xs[0]-x0,.76)<PITCH*.34:
			tone = tone.darkened(.35)
		for j in 5:
			var ts := [j/5.,(j+1)/5.]
			var p := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var x: float = xs[q[0]]
				var cap := 1. if hip<=0. else clampf((x-x0)/hip,0.,1.)
				var t: float = minf(ts[q[1]],cap)
				p.append(Vector3(x,lerpf(low_y,high_y,t),lerpf(front_z,back_z,t))+n*float(hs[q[0]]))
			if (p[0] as Vector3).distance_to(p[3])<.001 and (p[1] as Vector3).distance_to(p[2])<.001:
				continue
			quad("tin",p,[ns[0],ns[1],ns[1],ns[0]],[Vector2(xs[0],ts[0]*long),Vector2(xs[1],ts[0]*long),Vector2(xs[1],ts[1]*long),Vector2(xs[0],ts[1]*long)],tone.darkened(.06*j if j<2 else .06))

# --- 널빤지 담 ------------------------------------------------------------

# 시멘트 받침 위에 세운 붉은 갈색 널. 서쪽 끝에서 안으로 꺾여 자전거 자리와 갈린다.
func plank_fence() -> void:
	const X0 := 23.36
	const X1 := 25.42
	const BASE := .72
	const TOP := 1.86
	ledge(X0,X1,BASE,.7,.7)
	block_of_mortar(X0,X1,-.35,BASE,-.16,.02)
	var tones := ["6d4427","774c2c","643d23","7e5331","5b3820"]
	var count := 19
	for i in count:
		var x := X0+(i+.5)*(X1-X0)/count
		solid("wood",x,(BASE+TOP)*.5+.006*sin(i*3.7),-.030+.004*(i%2),(X1-X0)/count-.005,TOP-BASE,.018,tones[dice.randi()%5],.003)
	patch("wood",Vector3(X1,BASE,-.045),Vector3(X0-X1,0,0),Vector3(0,TOP-BASE,0),Color("3f2a1b"),.5)
	for y: float in [BASE+.10,TOP-.12]:
		solid("wood",(X0+X1)*.5,y,-.065,X1-X0,.055,.035,"4d3321",.004)
	solid("wood",(X0+X1)*.5,TOP+.015,-.03,X1-X0+.05,.030,.075,"5a3c26",.005)
	var keep := turn_side(X1,1.7,true)
	block_of_mortar(-.02,1.7,-.45,BASE,-.14,.0)
	for i in 16:
		solid("wood",(i+.5)*1.7/16.,(BASE+TOP)*.5,-.02+.004*(i%2),1.7/16.-.005,TOP-BASE,.018,tones[dice.randi()%5],.003)
	solid("wood",.85,TOP+.015,-.02,1.75,.030,.075,"5a3c26",.005)
	turn_back(keep)

func block_of_mortar(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float) -> void:
	solid("skin_mortar",(x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5,x1-x0,y1-y0,z1-z0-.01,"5f5e54",.012)
	patch("skin_mortar",Vector3(x0+.012,y0,z1),Vector3(x1-x0-.024,0,0),Vector3(0,y1-y0-.012,0),Color("77766a"),.3)

# --- 바닥 ----------------------------------------------------------------

func lane_y(x: float) -> float:
	const PINS := [[0.,17.81],[1.,17.89],[2.,17.935],[4.,17.985],[5.5,17.955],[8.,17.95],[10.,17.945],[12.,17.99],[13.,17.985],[15.,17.935],[17.,17.90],[27.,17.76],[28.4,17.72]]
	for i in PINS.size()-1:
		if x<=PINS[i+1][0]:
			return lerpf(PINS[i][1],PINS[i+1][1],clampf((x-PINS[i][0])/(PINS[i+1][0]-PINS[i][0]),0.,1.))
	return PINS[-1][1]

# 집 앞의 시멘트 띠. 장마다 색과 높이가 조금씩 다르고, 골함석 담 밑은 흙과 자갈이 드러났다.
func aprons() -> void:
	const EDGE := .62
	var x := .0
	while x<28.4:
		var c := minf(x+dice.randf_range(1.1,2.1),28.4)
		for stop: float in [8.1,15.1,19.5,23.3,26.3]:
			if x<stop-.05 and c>stop-.45:
				c = stop
		var back := -.02
		if x>=8. and x<15.:
			back = -.02
		elif x>=15. and x<19.4:
			back = -.42
		elif x>=19.4 and x<23.2:
			back = -.20
		var lift := .016+.012*dice.randf()
		var ya := lane_y(x)-17.90+lift
		var yc := lane_y(c)-17.90+lift
		var hue := Color(["8b867b","827d72","938e84","7c776d"][dice.randi()%4])
		var n := Vector3.UP
		var far := EDGE+dice.randf_range(-.03,.03)
		patch("skin_floor",Vector3(x+.006,ya,far),Vector3(c-x-.012,yc-ya,0),Vector3(0,.010,back-far),hue,.3,dice.randf())
		patch("skin_floor",Vector3(x+.006,ya-.09,far+.004),Vector3(c-x-.012,yc-ya,0),Vector3(0,.09,-.004),hue.darkened(.35),.3)
		x = c
	# 담 밑의 흙
	patch("skin_mud",Vector3(15.05,-.02,-.40),Vector3(4.4,-.02,0),Vector3(0,.03,-1.2),Color("6b5a42"),.3)
	for i in 70:
		var p := Vector3(dice.randf_range(15.1,19.4),.0,-dice.randf_range(.36,.78))
		var r := dice.randf_range(.010,.032)
		solid("skin_stone",p.x,lane_y(p.x)-17.90+.008,p.z,r*2.2,r,r*1.7,["7d776b","8d877a","6a655b"][i%3],r*.3,Basis(Vector3.UP,dice.randf()*TAU))
	# 쇠 배수 뚜껑과 네모 점검구
	for item: Array in [[20.95,.30,.155],[22.15,.34,.115]]:
		var y := lane_y(item[0])-17.90+.030
		pipe([Vector3(item[0],y-.02,item[1]),Vector3(item[0],y+.006,item[1])],item[2]+.022,"5f5c55","steel",26)
		pipe([Vector3(item[0],y-.02,item[1]),Vector3(item[0],y+.012,item[1])],item[2],"45423d","steel",26)
		for k in 5:
			solid("steel",item[0],y+.014,item[1]-item[2]*.7+k*item[2]*.35,item[2]*(1.2 if k%4==0 else 1.75),.005,.012,"5a564f",.002)
	for item: Array in [[14.55,.30,.30],[19.02,.22,.26]]:
		var y := lane_y(item[0])-17.90+.028
		solid("steel",item[0],y,item[1],item[2],.016,item[2]*.8,"4b4842",.004)
		solid("skin_floor",item[0],y-.004,item[1],item[2]+.08,.016,item[2]*.8+.08,"6f6b61",.004)

# 옹벽 선. SchoolFront.gd의 WALL_LINE을 골목 좌표로 바꿔 쓴다.
func wall_z(x: float) -> float:
	var out := WAY.cross(Vector3.UP)
	var best := 2.7
	for k in range(9,15):
		var pair := []
		for q: Vector2 in [Line.WALL_LINE[k],Line.WALL_LINE[k+1]]:
			var d := Vector3(q.x-AT.x,0,-q.y-AT.z)
			pair.append(Vector2(d.dot(WAY),d.dot(out)))
		if x<=pair[0].x and x>=pair[1].x:
			best = lerpf(pair[0].y,pair[1].y,(pair[0].x-x)/(pair[0].x-pair[1].x))
	return best

# 집 앞 띠에서 옹벽까지 한 장으로 덮는 낡은 바닥. 걷는 높이와 같다.
func lane_floor() -> void:
	const FROM := .9
	const TO := 28.3
	const COLS := 7
	var out := WAY.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili((TO-FROM)/.25)
	var ring := func(i: int) -> Array:
		var x := lerpf(FROM,TO,float(i)/count)
		var far := wall_z(x)-.14
		var row := []
		for j in COLS+1:
			var z := lerpf(.52,far,float(j)/COLS)
			# 바퀴와 발에 눌린 자리의 얕은 굴곡
			var y := lane_y(x)+.010+.005*sin(x*1.7+z*3.)*sin(z*2.1+x*.6)
			var p := AT+WAY*x+out*z
			row.append([Vector3(p.x,y,p.z),Vector2(x,far-z+.16),far-.52+.16])
		return row
	for i in count:
		var a: Array = ring.call(i)
		var c: Array = ring.call(i+1)
		for j in COLS:
			for v: Array in [a[j],c[j+1],a[j+1],a[j],c[j],c[j+1]]:
				st.set_uv(v[1])
				st.set_uv2(Vector2(v[2],0))
				st.add_vertex(v[0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "AlleyEastFloor"
	node.mesh = st.commit()
	node.material_override = lane_skin()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 80.
	add_child(node)

func lane_skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
float al_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float al_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(al_dot(c),al_dot(c+vec2(1.,0.)),f.x),mix(al_dot(c+vec2(0.,1.)),al_dot(c+vec2(1.,1.)),f.x),f.y);
}
float al_cloud(vec2 q) {
	return al_noise(q)*.5+al_noise(q*2.13+7.1)*.3+al_noise(q*4.7+3.3)*.2;
}
void fragment() {
	float al_broad = al_cloud(UV*vec2(.55,1.1)+4.);
	float al_patch = al_cloud(UV*5.+3.);
	float al_sand = texture(grit,UV/.26).r/.29;
	float al_coarse = texture(grit,UV.yx/.71).r/.29;
	vec3 col = mix(vec3(.062,.061,.058),vec3(.112,.109,.101),al_broad)*mix(.86,1.12,al_patch)*mix(1.,al_sand*al_coarse,.52);
	// 사람이 밟는 가운데는 닳아 밝고 매끈하다.
	float al_mid = 1.-smoothstep(.25,.95,abs(UV.y-UV2.x*.5));
	col *= 1.+.20*al_mid;
	// 덧바른 자리. 테두리가 조금 어둡다.
	float al_skin = al_cloud(UV*vec2(.42,.8)+19.);
	float al_mend = smoothstep(.60,.63,al_skin);
	col = mix(col,vec3(.052,.052,.051)*mix(1.,al_sand,.35),al_mend*.55);
	col *= 1.-.16*(1.-smoothstep(.0,.012,abs(al_skin-.61)));
	// 실금
	float al_vein = abs(al_noise(UV*vec2(1.3,1.7)+vec2(al_patch*.35))-.5);
	col *= mix(.72,1.,smoothstep(.0,.005+fwidth(al_vein),al_vein+.02*smoothstep(.35,.65,al_broad)));
	// 옹벽 밑과 집 앞 띠 옆에 모인 흙과 이끼
	float al_edge = max(1.-smoothstep(.0,.30,UV.y-.16+(al_patch-.5)*.24),(1.-smoothstep(.0,.16,UV2.x-UV.y+(al_patch-.5)*.16))*.7);
	col = mix(col,mix(vec3(.050,.045,.035),vec3(.046,.058,.024),smoothstep(.45,.7,al_broad))*mix(1.,al_sand,.5),al_edge*.8);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = texture(relief,UV/.26).rgb;
	NORMAL_MAP_DEPTH = mix(.95,.55,al_mid);
	ROUGHNESS = mix(.96,.86,al_mid);
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	return mat

# 콘크리트 턱 밑의 거친 돌면. 모르타르를 두껍게 채워 돌 사이가 뭉개졌고, 깨진 돌 모서리만 튀어나온다.
func rock_face() -> void:
	const STEP := .042
	const TOP := 19.045
	var line := []
	for k in range(10,16):
		var p: Vector2 = Line.WALL_LINE[k]
		line.append(Vector3(p.x,0,-p.y))
	var spots := []
	var along := 0.
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i+1]
		var n := ceili(a.distance_to(c)/STEP)
		var turn := func(j: int) -> Vector3:
			var u: Vector3 = (line[j+1]-line[j]).normalized()
			return Vector3(-u.z,0,u.x)
		var here: Vector3 = turn.call(i)
		var before: Vector3 = turn.call(maxi(0,i-1))
		var after: Vector3 = turn.call(mini(line.size()-2,i+1))
		for k in n+(1 if i==line.size()-2 else 0):
			var t := float(k)/n
			var face := (here+(before*maxf(0.,.5-t*3.))+(after*maxf(0.,(t-1.)*3.+.5))).normalized()
			spots.append([a.lerp(c,t),face,along+a.distance_to(c)*t])
		along += a.distance_to(c)
	var lines := 28
	var noise := FastNoiseLite.new()
	noise.seed = 126
	noise.frequency = 1.
	noise.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings := []
	for spot: Array in spots:
		var p: Vector3 = spot[0]
		var d := Vector3(p.x-AT.x,0,p.z-AT.z)
		var foot := lane_y(d.dot(WAY))-.10
		var ring := []
		for j in lines+1:
			var y := lerpf(foot,TOP,float(j)/lines)
			var cell := stone_at(Vector2(spot[2],y))
			var fine := noise.get_noise_2d(spot[2]*9.,y*9.)
			var broad := noise.get_noise_2d(spot[2]*1.6+50.,y*1.6)
			# 틈은 모르타르가 채우되 자리마다 두께가 다르다.
			var fill := smoothstep(.030,.110,cell[1]+broad*.09-.008)*.86
			var push: float = .150+.045*(TOP-y)/(TOP-foot)+(.012+cell[0]*.040+cell[2]*.085)*fill+fine*(.010+.020*fill)+noise.get_noise_2d(spot[2]*23.,y*23.+9.)*.014*(.4+fill)
			if j==lines:
				push = .20
			ring.append([Vector3(p.x,y,p.z)+(spot[1] as Vector3)*push,Vector2(spot[2],y),Color(cell[3],fill,clampf((y-foot)/(TOP-foot),0.,1.))])
		rings.append(ring)
	for i in rings.size()-1:
		for j in lines:
			for v: Array in [rings[i][j],rings[i][j+1],rings[i+1][j+1],rings[i][j],rings[i+1][j+1],rings[i+1][j]]:
				st.set_color(v[2])
				st.set_uv(v[1])
				st.add_vertex(v[0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "AlleyRockFace"
	node.mesh = st.commit()
	node.material_override = rock_skin()
	add_child(node)

# 가장 가까운 돌: [튀어나온 정도, 가장자리까지의 거리, 면의 기울기, 빛깔]
func stone_at(p: Vector2) -> Array:
	const SIZE := Vector2(.40,.31)
	var q := p/SIZE
	var c := q.floor()
	var one := 9.
	var two := 9.
	var hit := Vector2.ZERO
	var from := Vector2.ZERO
	for i in range(-1,2):
		for j in range(-1,2):
			var g := c+Vector2(i,j)
			var r := Vector2(pick(g,1.),pick(g,2.))
			var o := (g+Vector2(.5,.5)+(r-Vector2(.5,.5))*.78-q)*SIZE
			var far := o.length()
			if far<one:
				two = one
				one = far
				hit = g
				from = o
			elif far<two:
				two = far
	var lean := Vector2(pick(hit,3.)-.5,pick(hit,4.)-.5)
	return [pick(hit,5.),two-one,from.dot(lean)*4.,pick(hit,6.)]

func pick(g: Vector2,k: float) -> float:
	return fposmod(sin(g.x*127.1+g.y*311.7+k*74.7)*43758.5453,1.)

func rock_skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
float rk_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float rk_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(rk_dot(c),rk_dot(c+vec2(1.,0.)),f.x),mix(rk_dot(c+vec2(0.,1.)),rk_dot(c+vec2(1.,1.)),f.x),f.y);
}
float rk_cloud(vec2 q) {
	return rk_noise(q)*.5+rk_noise(q*2.13+7.1)*.3+rk_noise(q*4.7+3.3)*.2;
}
void fragment() {
	float rk_broad = rk_cloud(UV*vec2(.8,1.3));
	float rk_patch = rk_cloud(UV*8.+5.);
	float rk_sand = texture(grit,UV/.42).r/.29;
	float rk_fine = texture(grit,UV.yx/.17).r/.29;
	vec3 rk_stone = mix(vec3(.040,.039,.036),vec3(.086,.083,.077),COLOR.r)*mix(.70,1.25,rk_patch);
	vec3 rk_paste = mix(vec3(.050,.052,.050),vec3(.086,.087,.083),rk_broad)*mix(.82,1.10,rk_patch);
	vec3 col = mix(rk_paste,rk_stone,smoothstep(.30,.85,COLOR.g+(rk_patch-.5)*.8)*.88)*mix(1.,rk_sand*rk_fine,.50);
	// 턱에서 내려온 물때와 발치의 이끼
	float rk_run = rk_cloud(vec2(UV.x*3.1,UV.y*.35)+9.);
	col = mix(col,vec3(.030,.030,.026)*mix(1.,rk_sand,.4),smoothstep(.45,.75,rk_run)*(.35+.45*COLOR.b));
	float rk_foot = (1.-smoothstep(.04,.34,COLOR.b+(rk_patch-.5)*.25));
	col = mix(col,mix(vec3(.045,.040,.030),vec3(.040,.054,.020),smoothstep(.42,.66,rk_broad))*mix(1.,rk_sand,.5),rk_foot*.75);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = texture(relief,UV/.42).rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = .95;
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	return mat

# --- 학교 건물 끝 -----------------------------------------------------------

# 회랑이 끝난 동쪽의 체육관 남쪽 벽: 아래는 미장, 위는 흰 골판. 회랑 바닥을 받치는 기운 기둥이 앞에 선다.
func gym_flank() -> void:
	const X0 := 26.45
	const X1 := 29.35
	const HIGH := 9.7
	wall = Transform3D(Basis(Vector3(.9651,0,-.2619),Vector3.UP,Vector3(.9651,0,-.2619).cross(Vector3.UP)),Vector3(246.3,18.86,-159.5))
	ledges.clear()
	shades.clear()
	ledge(X0,X1,HIGH,4.,.5)
	ledge(X0,X1,3.4,1.6,.6)
	siding([X0,X1,3.4,HIGH],.30,"c9c5b4")
	plaster("skin_mortar",[X0,X1,-.2,3.4],.28,"b3a88f")
	solid("skin_mortar",(X0+X1)*.5,3.42,.34,X1-X0,.10,.14,"a29980",.01)
	patch("skin_mortar",Vector3(X0,-.2,.0),Vector3(0,0,.29),Vector3(0,HIGH+.2,0),Color("a89d84"),.5)
	var foot := Vector3(X0-.12,.0,.62)
	var top := Vector3(X0-.12,3.55,1.55)
	bar(foot,top,.24,"b9ae95")
	pipe([Vector3(X1-.22,HIGH-.1,.36),Vector3(X1-.22,.0,.36)],.045,"b5ae9c")
	home()
