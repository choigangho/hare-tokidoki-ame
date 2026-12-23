extends "res://world/districts/east/StreetMid.gd"
## 상점가 동쪽(N269)의 앞면. 북쪽 긴 간판 찻집, 남쪽 널 간판 잡화점과 찻집 어귀, 초록 덧창 문구점.
## 칸과 높이는 N269 H000·H135·H180·H315 사진을 벽면에 투영해 쟀다. 상호는 모두 지어냈다.
const PLANK := "c3bcab"
const ORANGE := "8d5427"
const OLIVEWOOD := "75592f"
const BOARD := "d9d8d2"
const LEAFGREEN := "245a3b"
const COCOA := "583527"
const SHOPGREEN := "4d8d74"
const PEBBLE := "989182"

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	marks = HareMarks.new(269)
	marks.name = "TeaMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,{})+.010
	add_child(marks)
	for house: Dictionary in world.houses:
		match house.id:
			"B2499": tea_house(face(house,0,3.24))
			"B2500": drug_shell(face(house,0,3.22))
			"B2501":
				face(house,4,3.24)
				moon_shop()
				coffee_mouth()
			"B2527":
				face(house,4,3.12)
				green_shutters()
	marks.finish()

# 위쪽 두 귀를 비스듬히 자른 흰 판. 테가 한 단 들어가 보인다.
func plate(x0: float,x1: float,y0: float,y1: float,z: float,cut: float,tint: String,rim: String) -> void:
	for layer: Array in [[.022,z,rim],[0.,z+.006,tint]]:
		var g: float = layer[0]
		var at: float = layer[1]
		var a := Vector3(x0-g,y0-g,at)
		var c := Vector3(x1+g,y0-g,at)
		var top := y1+g
		var pts := [a,c,Vector3(x1+g,top-cut,at),Vector3(x1+g-cut,top,at),Vector3(x0-g+cut,top,at),Vector3(x0-g,top-cut,at)]
		for part: Array in [[0,1,2,5],[5,2,3,4]]:
			var ring := part.map(func(k: int) -> Vector3: return pts[k])
			quad("plain",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(layer[2]))

# 길게 내민 살창: 뿌연 유리, 가로대, 촘촘한 세로살, 짙은 지붕널
func bay_lattice(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	const PROUD := .24
	var m := (x0+x1)*.5
	var w := x1-x0
	patch("plain",Vector3(x0,y0,z+.012),Vector3(w,0,0),Vector3(0,y1-y0,0),Color("85908f"),.5)
	# 안쪽 미닫이 틀
	for i in 5:
		solid("wood",lerpf(x0+.03,x1-.03,i/4.),(y0+y1)*.5,z+.035,.045,y1-y0,.035,"4a372a",.004)
	solid("wood",m,y0+(y1-y0)*.52,z+.035,w,.035,.030,"4a372a",.003)
	pane(m,(y0+y1)*.5,z+.024,w-.06,y1-y0-.06)
	# 아래쪽 비늘살 널
	for i in 6:
		solid("wood",m,y0+.05+i*.062,z+.10,w-.04,.050,.012,["6d4327","75492b","673f26"][i%3],.002,Basis(Vector3.RIGHT,.45))
	# 가로대와 세로살
	for y: float in [y0+.03,y0+.42,y0+(y1-y0)*.55,y1-.30]:
		solid("wood",m,y,z+PROUD-.035,w,.042,.034,"5b3d29",.004)
	var count := roundi(w/.118)
	for i in count+1:
		var x := lerpf(x0+.018,x1-.018,float(i)/count)
		var bent := .010*sin(i*1.9)
		solid("wood",x,(y0+y1)*.5,z+PROUD+bent*.4,.034,y1-y0,.030,["654530","5e402c","6c4a33"][i%3],.005,Basis(Vector3.BACK,bent*.35))
	for s: float in [x0,x1]:
		solid("wood",s,(y0+y1)*.5,z+PROUD*.5,.045,y1-y0+.02,PROUD+.03,"553927",.006)
	solid("wood",m,y0-.025,z+PROUD*.5+.01,w+.10,.050,PROUD+.06,"553927",.006)
	solid("wood",m,y1+.05,z+PROUD*.5+.05,w+.24,.10,PROUD+.20,"33241b",.010)
	solid("wood",m,y1+.12,z+PROUD*.5+.03,w+.18,.045,PROUD+.14,"2b1e17",.008)

# --- 북쪽: 긴 간판 찻집 -----------------------------------------------------

func tea_house(w: float) -> void:
	const OUT := .16
	const TOP := 7.0
	const SIGN0 := 2.60
	const SIGN1 := 3.82
	const DEEP := .30
	begin(2499)
	ledge(0.,w,TOP,1.4,.5)
	ledge(0.,w,SIGN1,.3,.3)
	shade(0.,w,TOP,1.,.4)
	shade(0.,w,SIGN0,.45,.5)
	# 가로 널을 댄 2층
	boards([0.,w,SIGN1-.06,TOP],OUT-.02,PLANK,[],.36,.014,.06,"plain")
	patch("plain",Vector3(0.,SIGN1-.06,0),Vector3(0,0,OUT),Vector3(0,TOP-SIGN1,0),Color(PLANK).darkened(.15),.5)
	bay_lattice(.78,2.72,3.90,6.0,OUT)
	bay_lattice(4.34,7.14,3.90,6.0,OUT)
	# 덧댄 널 두 군데
	for i in 3:
		solid("wood",.33,4.50+i*.205,OUT+.030,.58,.198,.030,["8a6a49","806042","8f6f4c"][i],.005)
		solid("wood",3.60,4.46+i*.255,OUT+.030,1.32,.248,.030,["78674a","6f5f43","7d6b4d"][i],.005)
	solid("steel",.33,4.70,OUT+.055,.030,.17,.025,"2f2b27",.004)
	# 왼쪽 위에서 내려온 빗물받이통과 관
	for item: Array in [[.24,6.55],[.42,6.32]]:
		solid("plain",item[0],item[1],OUT+.13,.21,.20,.20,"bdb49f",.018)
		solid("plain",item[0],item[1]+.115,OUT+.13,.25,.035,.24,"b3aa95",.008)
	pipe([Vector3(.24,6.45,OUT+.10),Vector3(.24,6.05,OUT+.10),Vector3(.10,5.75,OUT+.06),Vector3(.10,SIGN1+.02,OUT+.06)],.036,"b8af9b")
	for i in 3:
		pipe([Vector3(.62+i*.045,6.9,OUT+.03),Vector3(.62+i*.045,5.15,OUT+.03),Vector3(.62+i*.045,SIGN1,OUT+.03)],.012,["a69d8a","8d8676","b0a793"][i],"steel",6)
	done("TeaUpper_")
	# 긴 간판. 왼쪽 두 칸은 새 널이라 붉고 나머지는 바랬다.
	const CUT := 2.74
	for part: Array in [[-.02,CUT,ORANGE],[CUT,w+.02,OLIVEWOOD]]:
		var m: float = (part[0]+part[1])*.5
		var wide: float = part[1]-part[0]
		solid("wood",m,(SIGN0+SIGN1)*.5,OUT+DEEP*.5,wide-.004,SIGN1-SIGN0,DEEP,part[2],.010)
		solid("wood",m,SIGN1+.012,OUT+DEEP*.5+.01,wide,.035,DEEP+.05,part[2],.006)
		solid("wood",m,SIGN0+.012,OUT+DEEP*.5+.01,wide,.045,DEEP+.04,Color(part[2]).darkened(.12).to_html(false),.006)
	const FACE := OUT+DEEP+.003
	var plates := [[.12,.92],[1.07,2.56],[2.92,4.64],[4.81,6.56],[6.74,8.20]]
	for i in 5:
		plate(plates[i][0],plates[i][1],2.73,3.66,FACE,.17,"c9c8c0" if i in [0,4] else BOARD,"4d3b24")
	for i: int in [0,4]:
		for k in 3:
			solid("wood",(plates[i][0]+plates[i][1])*.5,3.30-k*.10,FACE+.012,plates[i][1]-plates[i][0]-.14,.026,.012,"473a2b",.002)
	brush_letters("茶道具と急須",1.13,2.50,3.10,FACE+.006,.22,.030,LEAFGREEN)
	brush_letters("みぎわ園",4.98,6.44,3.08,FACE+.006,.34,.040,LEAFGREEN)
	# 물가 정자 하나를 적은 둥근 표지
	arch(Vector3(3.78,3.19,FACE+.004),.235,.285,0.,360.,.026,"24211e","plain",36)
	cut_letters("汀",3.78,3.19,FACE+.006,.30,.026,"24211e",.0,.03)
	done("TeaSign_")
	# 1층: 붉은 나무 기둥과 셔터 넉 장, 깨진 돌을 박은 문턱
	patch("old",Vector3(0,-.03,OUT-.04),Vector3(w,0,0),Vector3(0,2.68,0),Color("6f6758"),.4)
	for post: Array in [[.09,.18],[2.87,.36],[w-.10,.20]]:
		solid("wood",post[0],1.42,OUT+.14,post[1],2.40,.24,ORANGE,.012)
		solid("steel",post[0],.12,OUT+.14,post[1]+.012,.26,.255,"3b2f25",.008)
	solid("plain",2.87,2.05,OUT+.265,.035,.035,.012,"e2ddcc",.010)
	var bays := [[.20,2.68],[3.07,4.87],[4.91,6.53],[6.57,w-.21]]
	for i in 4:
		var x: float = bays[i][0]
		var wide: float = bays[i][1]-x
		roller(x+.02,wide-.04,.17,2.50,OUT+.01,["b9ae96","b3a78e","bab097","ada289"][i],"8a7c66",.014)
		solid("steel",x+wide*.5,2.56,OUT+.06,wide,.10,.12,"8b7f6b",.006)
	for x: float in [4.89,6.55]:
		solid("steel",x,1.32,OUT+.045,.075,2.36,.06,"9a8c74",.006)
	done("TeaShutter_")
	rubble(.18,w-.18,OUT+.16,.16)
	# 왼쪽 끝의 계량기 셋
	for y: float in [1.42,1.86,2.30]:
		solid("steel",.06,y,OUT+.31,.20,.30,.15,"565a57",.020)
		solid("plain",.06,y+.04,OUT+.388,.12,.10,.008,"99a19c",.003)
	pipe([Vector3(.06,2.45,OUT+.28),Vector3(.06,2.62,OUT+.28)],.018,"3b3936")
	pipe([Vector3(.06,1.27,OUT+.28),Vector3(.06,.03,OUT+.28)],.022,"8c8573")
	done("TeaStep_")
	place_prop("ac_round",Vector3(7.62,SIGN1+.10,OUT+.24),0.,"ddd8ca")
	for s: float in [-.30,.30]:
		b(7.62+s,SIGN1+.05,OUT+.24,.04,.06,.44,IRON)
	close("TeaCooler_")
	soil([["drip",3.6,6.9,OUT,1.2,1.3,.35],["drip",7.8,6.9,OUT,1.0,1.5,.35],["rust",.10,5.0,OUT+.01,.25,1.1,.4],["drip",3.7,4.42,OUT+.01,1.1,.5,.4],["rust",7.6,SIGN1-.02,FACE,.7,.5,.35],
		["rust",4.89,2.2,OUT+.08,.16,1.2,.4],["rust",6.55,2.2,OUT+.08,.16,1.2,.4],["drip",2.87,.75,OUT+.265,.3,.5,.4]])
	hem([["foot",.2,w-.2,.17,OUT+.05,.26,.6]])

# --- 북쪽: 약국. 불 켜진 간판과 열린 문 안은 StreetEast.gd의 drug_front()가 만든다. ----------

func drug_shell(w: float) -> void:
	const OUT := .16
	const TOP := 7.05
	const SHELL := "cbc2ab"
	begin(2500)
	ledge(0.,w,TOP,1.5,.4)
	ledge(1.3,w,3.0,.4,.3)
	shade(0.,w,TOP,1.,.35)
	shade(1.0,w,2.45,.5,.5)
	var door := [2.46,4.12,-.03,2.44]
	var shut := [4.20,w-.22,-.03,2.44]
	var win := [1.20,5.14,4.02,5.36]
	var slim := [5.50,6.26,4.10,5.70]
	plaster("old",[0.,w,-.03,3.0],OUT,SHELL,[door,shut])
	plaster("old",[0.,w,3.0,TOP],OUT,SHELL,[win,slim])
	for side: Array in [[0.,-1.],[w,1.]]:
		patch("old",Vector3(side[0],-.03,0. if side[1]<0. else OUT),Vector3(0,0,OUT if side[1]<0. else -OUT),Vector3(0,TOP+.03,0),Color(SHELL).darkened(.12),.5)
	reveal("old",shut,OUT,.05,SHELL)
	for hole: Array in [win,slim]:
		reveal("old",hole,OUT,.10,SHELL)
	# 문 양옆의 알루미늄 틀
	for x: float in [2.50,4.08]:
		solid("steel",x,1.21,.145,.075,2.42,.10,"a9aca7",.006)
	solid("steel",3.29,2.415,.145,1.66,.075,.10,"a9aca7",.006)
	# 회색 돌을 붙인 아랫단
	for part: Array in [[.0,2.44],[4.13,4.19],[w-.21,w]]:
		var count := maxi(1,roundi((part[1]-part[0])/.30))
		for i in count:
			var wide: float = (part[1]-part[0])/count
			solid("tile",part[0]+wide*(i+.5),.24,OUT+.012,wide-.005,.50,.030,["666a6b","5d6163","6e7172"][i%3],.004)
	done("DrugWall_")
	# 셔터 두 장
	var half: float = (shut[1]-shut[0])*.5
	for i in 2:
		roller(shut[0]+.03+i*half,half-.06,.0,2.32,.075,["b7aa8e","b2a589"][i],"9a927d",.012)
	solid("steel",shut[0]+half,1.18,.12,.065,2.36,.06,"a7a292",.006)
	solid("steel",shut[0]+half,2.38,.13,half*2.,.10,.12,"9a927d",.006)
	# 앞으로 나온 차양 상자. 밑은 회색 철판이고 앞면 등은 네 칸이다.
	var m := w*.5+.45
	solid("plain",m,2.675,.345,w-1.45,.40,.565,"d9dad2",.014)
	solid("steel",m,2.455,.345,w-1.42,.045,.60,"8d908b",.008)
	solid("steel",m,2.885,.345,w-1.42,.035,.60,"a5a8a2",.006)
	for i in 5:
		solid("steel",1.01+i*(w-1.51)/4.-.03,2.675,.632,.030,.40,.012,"8d908b",.003)
	solid("plain",3.45,3.25,.33,2.10,.80,.14,"c8c9c1",.010)
	done("DrugHood_")
	# 2층 네 짝 창. 뿌연 유리 뒤가 밝다.
	patch("plain",Vector3(win[0],win[2],.108),Vector3(win[1]-win[0],0,0),Vector3(0,win[3]-win[2],0),Color("6f7a7a"),.5)
	curtain(win[0]+.05,win[0]+1.0,win[2]+.03,win[3]-.05,.116,"9aa09b",.12,.006)
	curtain(win[1]-1.25,win[1]-.05,win[2]+.03,win[3]-.05,.116,"949a94",.12,.006)
	frame((win[0]+win[1])*.5,(win[2]+win[3])*.5,OUT-.012,win[1]-win[0]-.08,win[3]-win[2]-.08,[.25,.5,.75],"b3b5af","bare",.048)
	patch("plain",Vector3(slim[0],slim[2],.108),Vector3(slim[1]-slim[0],0,0),Vector3(0,slim[3]-slim[2],0),Color("2c3433"),.5)
	frame((slim[0]+slim[1])*.5,(slim[2]+slim[3])*.5,OUT-.012,slim[1]-slim[0]-.08,slim[3]-slim[2]-.08,[],"4c4a45","bare",.045,[.5])
	# 창 밑에 두른 검은 쇠 난간. 안쪽에 촘촘한 철망을 댔다.
	const F := OUT+.20
	for y: float in [3.62,3.98,4.34]:
		solid("steel",3.16,y,F,4.08,.030,.030,"2f2c29",.004)
	for i in 42:
		solid("steel",1.14+i*.0985,3.98,F,.014,.72,.014,"322f2c",.002)
	for i in 28:
		for s: float in [-1.,1.]:
			solid("steel",1.21+i*.1445,3.80,F+.012,.010,.36,.008,"37332f",.001,Basis(Vector3.BACK,s*.38))
	for x: float in [1.14,3.16,5.18]:
		solid("steel",x,3.62,OUT+.10,.030,.030,.20,"2f2c29",.003)
		solid("steel",x,4.34,OUT+.10,.030,.030,.20,"2f2c29",.003)
	# 왼쪽 끝의 세로 살과 마름모 장식
	for i in 3:
		var x := .42+i*.17
		solid("steel",x,4.80,OUT+.10,.085,1.75-.12*absi(i-1),.045,"332e2a",.010)
		for k in 9:
			solid("steel",x,4.10+k*.175,OUT+.128,.048,.048,.012,"57493c",.003,Basis(Vector3.BACK,PI*.25))
	for y: float in [4.15,5.35]:
		solid("steel",.59,y,OUT+.06,.52,.040,.05,"332e2a",.004)
	# 십자 간판을 붙드는 쇠팔
	pipe([Vector3(.98,5.02,OUT),Vector3(.98,5.12,OUT+.55),Vector3(.98,5.30,OUT+1.12),Vector3(.98,5.42,OUT+1.10)],.011,"2b2926","steel",6)
	pipe([Vector3(.98,4.72,OUT),Vector3(.98,5.10,OUT+.62)],.009,"2b2926","steel",6)
	solid("plain",.72,3.62,OUT+.13,.42,.56,.24,"b8ad95",.014)
	pipe([Vector3(.10,TOP-.1,OUT+.07),Vector3(.10,3.0,OUT+.07),Vector3(.10,.05,OUT+.07)],.040,"b9b09b")
	for y: float in [6.2,4.8,3.4,2.0,.7]:
		clip(.10,y,OUT,.040,"8f8876")
	done("DrugUpper_")
	place_prop("ac_round",Vector3(.86,2.42,OUT+.24),0.,"dedacd")
	place_prop("ac_round",Vector3(5.98,3.34,OUT+.26),0.,"e4e1d6")
	for x: float in [.86,5.98]:
		for s: float in [-.30,.30]:
			b(x+s,2.37 if x<1. else 3.29,OUT+.22,.04,.05,.42,IRON)
	close("DrugCooler_")
	soil([["drip",1.8,6.9,OUT,1.4,1.3,.3],["drip",4.4,6.9,OUT,1.6,1.2,.3],["rust",.86,2.32,OUT,.6,.7,.4],["drip",5.98,3.2,OUT,.6,.5,.4],["drip",.30,3.9,OUT,.5,1.1,.35],["rust",shut[0]+half,2.2,.16,.16,1.1,.4]])
	hem([["foot",.0,2.44,.0,OUT+.03,.30,.6],["foot",4.24,w-.25,.0,.10,.30,.5]])

# 모양이 제각각인 돌조각을 촘촘히 박은 낮은 턱
func rubble(x0: float,x1: float,z: float,high: float) -> void:
	solid("old",(x0+x1)*.5,high*.5-.01,z-.09,x1-x0,high,.20,"7e7565",.008)
	var tints := ["c9bfa6","a98d62","d5cfc0","8f7a58","b7a98c","6f6252"]
	var x := x0
	while x<x1-.04:
		var wide := minf(dice.randf_range(.07,.17),x1-x)
		var split := dice.randf_range(.35,.65)
		for k in 2:
			var low := .006 if k==0 else high*split
			var top := high*split if k==0 else high-.008
			solid("plain",x+wide*.5,(low+top)*.5,z+.014,wide-.012,top-low-.010,.022,tints[dice.randi()%6],.007,Basis(Vector3.BACK,dice.randf_range(-.10,.10)))
		solid("plain",x+wide*.5,high-.002,z-.08,wide-.012,.014,.15,tints[dice.randi()%6],.005)
		x += wide

# --- 남쪽: 널 간판 잡화점 ----------------------------------------------------

func moon_shop() -> void:
	const OUT := .16
	const W := 2.98
	const TOP := 6.6
	begin(2511)
	ledge(0.,W,TOP,1.6,.5)
	ledge(0.,W,3.22,.4,.4)
	shade(0.,W,TOP,1.,.4)
	shade(0.,W,2.25,.4,.6)
	# 1층 벽과 셔터 두 장
	plaster("old",[0.,W,-.03,2.32],OUT-.02,"5f5648",[[.10,2.84,-.03,2.24]])
	patch("plain",Vector3(.10,-.03,.050),Vector3(2.74,0,0),Vector3(0,2.27,0),Color("2c2722"),.5)
	roller(.14,1.31,.0,2.18,.075,"6a5f52","4a4238",.012)
	roller(1.53,1.29,.0,2.18,.075,"665b4e","4a4238",.012)
	solid("steel",1.49,1.10,.12,.085,2.24,.07,"5a4f43",.006)
	solid("wood",.05,1.15,OUT+.02,.11,2.32,.10,"4a3527",.008)
	solid("wood",2.90,1.15,OUT+.02,.13,2.32,.10,"4a3527",.008)
	# 널 간판 상자: 두꺼운 테와 빗살, 그 뒤의 거울 같은 판
	solid("wood",W*.5,2.74,OUT+.10,W+.06,.92,.20,COCOA,.010)
	solid("wood",W*.5,3.17,OUT+.19,W+.14,.14,.38,"613b2b",.014)
	solid("wood",W*.5,2.31,OUT+.18,W+.12,.13,.34,"5d3829",.012)
	for x: float in [.05,W-.05]:
		solid("wood",x,2.74,OUT+.18,.15,.74,.30,COCOA,.010)
	patch("tile",Vector3(.13,2.38,OUT+.205),Vector3(W-.26,0,0),Vector3(0,.72,0),Color("8d8064"),.3)
	const X0 := .14
	const X1 := W-.14
	const Y0 := 2.385
	const Y1 := 3.095
	const RUN := .52
	for turned: bool in [false,true]:
		var s := X0-RUN
		while s<X1:
			# 칸 밖으로 나가는 살은 테에서 자른다.
			var t0 := maxf(0.,(X0-s)/RUN)
			var t1 := minf(1.,(X1-s)/RUN)
			if t1-t0>.05:
				var ya := lerpf(Y0,Y1,t0) if not turned else lerpf(Y1,Y0,t0)
				var yb := lerpf(Y0,Y1,t1) if not turned else lerpf(Y1,Y0,t1)
				var a := Vector2(s+RUN*t0,ya)
				var c := Vector2(s+RUN*t1,yb)
				var d := c-a
				solid("wood",(a.x+c.x)*.5,(a.y+c.y)*.5,OUT+(.275 if turned else .288),d.length(),.020,.013,"4b3022",.002,Basis(Vector3.BACK,d.angle()))
			s += .148
	done("MoonSign_")
	# 2층: 뿌린 회벽과 베이지 나무 틀, 흰 새시 창
	var win := [1.10,2.93,3.40,4.30]
	plaster("mortar",[0.,W,3.20,TOP],OUT-.03,"c6bda8",[win],.08)
	patch("plain",Vector3(win[0],win[2],.112),Vector3(win[1]-win[0],0,0),Vector3(0,win[3]-win[2],0),Color("39403f"),.5)
	blinds(win[0]+.06,win[1]-.06,win[3]-.34,win[3]-.03,.120,"8d8d84")
	frame((win[0]+win[1])*.5,(win[2]+win[3])*.5,OUT-.012,win[1]-win[0]-.08,win[3]-win[2]-.08,[.25,.5,.75],"d6d5cd","bare",.050)
	solid("bare",(win[0]+win[1])*.5,win[2]-.02,OUT+.03,win[1]-win[0]+.10,.045,.16,"d0cfc6",.006)
	# 창 위의 붉은 돌판 띠
	for i in 5:
		solid("tile",1.10+.366*(i+.5),4.41,OUT-.02,.360,.17,.030,["5d3a30","66433a","573730","614038","5a3b33"][i],.004)
	for x: float in [.16,.98,2.90]:
		solid("wood",x,5.55 if x>.5 else 4.90,OUT+.005,.15,2.10 if x>.5 else 3.38,.075,"9a8a6c",.010)
	solid("wood",1.94,4.58,OUT+.010,1.92,.15,.085,"9a8a6c",.010)
	solid("wood",1.94,5.60,OUT+.006,.13,1.95,.070,"93836a",.008)
	solid("wood",W*.5,6.50,OUT+.010,W,.16,.10,"93836a",.010)
	# 간판을 걸던 쇠팔 셋
	for y: float in [5.65,4.70,3.72]:
		# 위아래로 길쭉한 고리가 벽에서 비스듬히 내려온다.
		for s: float in [-.055,.055]:
			solid("steel",.80+s,y,OUT+.17,.018,.60,.022,"2b2725",.003,Basis(Vector3.RIGHT,-.42))
		for t: float in [-.29,0.,.29]:
			solid("steel",.80,y+t*.91,OUT+.17-t*.41,.13,.022,.022,"2b2725",.003)
		solid("steel",.80,y+.27,OUT+.03,.11,.09,.045,"2b2725",.004)
	done("MoonUpper_")
	soil([["drip",.55,6.4,OUT-.02,.7,1.6,.4],["drip",1.5,6.4,OUT-.02,.7,1.2,.3],["drip",2.4,6.4,OUT-.02,.8,1.2,.3],["rust",.80,5.5,OUT-.02,.16,.8,.6],["rust",.80,4.5,OUT-.02,.16,.8,.6],
		["drip",W*.5,2.2,.12,2.0,.6,.3]])
	hem([["foot",.0,.1,.0,OUT,.4,.8],["foot",.16,2.8,.0,.10,.35,.6]])

# --- 남쪽: 2층 찻집으로 오르는 어귀 --------------------------------------------

func coffee_mouth() -> void:
	const A := 2.98
	const Z := 5.32
	const OUT := .30
	const TOP := 6.6
	begin(2512)
	shade(A,Z,2.10,.7,.7)
	# 안으로 들어간 문간: 왼쪽 셔터, 오른쪽 계량기와 흰 벽
	patch("old",Vector3(A,-.03,.055),Vector3(Z-A,0,0),Vector3(0,2.30,0),Color("4e473c"),.4)
	roller(A+.10,1.05,.02,2.04,.075,"7d7059","5a5040",.010)
	patch("plain",Vector3(A,.012,OUT+.02),Vector3(Z-A,0,0),Vector3(0,0,-OUT+.03),Color("6b5137"),.3)
	solid("old",A+.04,1.08,OUT*.5+.05,.09,2.22,OUT-.02,"5b5246",.008)
	# 계량기가 붙는 흰 벽기둥(계량기는 EastGoods.gd)
	solid("plain",4.775,1.13,.24,.95,2.32,.40,"c4c1b6",.014)
	solid("plain",4.775,.09,.245,.97,.20,.41,"8f8a7e",.010)
	pipe([Vector3(4.22,2.1,.12),Vector3(4.24,1.5,.13),Vector3(4.24,.05,.12)],.020,"77705f")
	done("MouthDoor_")
	# 큰 천막 간판 뒤의 검은 벽. 간판과 전구는 EastGoods.gd가 단다.
	patch("plain",Vector3(A-.02,2.12,.125),Vector3(Z-A+.02,0,0),Vector3(0,TOP-2.12,0),Color("2b2825"),.5)
	solid("wood",(A+Z)*.5,2.14,.20,Z-A,.07,.26,"2c2622",.008)
	done("MouthBack_")
	soil([["drip",4.6,2.1,.44,.5,.9,.4],["drip",5.05,2.1,.44,.4,.8,.4]])
	hem([["foot",4.31,5.24,.0,.452,.35,.8],["foot",A+.1,A+1.15,.0,.10,.3,.6]])

# --- 남쪽: 초록 덧창 문구점 ----------------------------------------------------

func green_shutters() -> void:
	const L := 5.10
	const R := 10.52
	const OUT := .16
	const TOP := 6.6
	const HEAD := 2.30
	const MID := 7.90
	begin(2527)
	ledge(L,R,5.95,1.6,.55)
	ledge(L,R,3.0,.5,.3)
	shade(L,R,TOP,1.1,.5)
	shade(L,R,HEAD+.1,.4,.6)
	var door := [5.72,10.20,-.03,HEAD]
	var wins := [[6.62,7.42,3.62,4.92],[8.62,9.42,3.62,4.92]]
	const AX := 8.02
	const AR := .19
	plaster("mortar",[L,R,-.03,2.4],OUT,"857d6e",[door])
	plaster("mortar",[L,R,2.4,5.95],OUT,PEBBLE,[wins[0],wins[1],[AX-AR,AX+AR,3.62,4.98]])
	reveal("mortar",door,OUT,.05,"857d6e")
	patch("plain",Vector3(door[0],-.03,.052),Vector3(door[1]-door[0],0,0),Vector3(0,HEAD+.03,0),Color("26282a"),.5)
	var bay: float = (door[1]-door[0])/4.
	for i in 4:
		roller(door[0]+.03+i*bay,bay-.06,.0,2.22,.075,["53575b","4f5357","55595d","505458"][i],"3c3f42",.012)
		if i>0:
			solid("steel",door[0]+i*bay,1.12,.115,.060,2.26,.06,"44484b",.006)
	solid("plain",(door[0]+door[1])*.5,.02,.10,door[1]-door[0],.05,.16,"7f7869",.008)
	done("GreenWall_")
	# 창 둘: 속이 어둡고 촘촘한 철망이 비친다. 틀과 덧창은 바랜 초록이다.
	for win: Array in wins:
		var x: float = (win[0]+win[1])*.5
		var y: float = (win[2]+win[3])*.5
		var hw: float = win[1]-win[0]
		var hh: float = win[3]-win[2]
		patch("plain",Vector3(win[0],win[2],.112),Vector3(hw,0,0),Vector3(0,hh,0),Color("222927"),.5)
		for i in 13:
			solid("steel",win[0]+.05+i*(hw-.10)/12.,y,.120,.007,hh-.08,.006,"46534d",.001)
		for i in 20:
			solid("steel",x,win[2]+.05+i*(hh-.10)/19.,.123,hw-.08,.007,.006,"46534d",.001)
		for s: float in [-.5,.5]:
			solid("wood",x+s*hw,y,OUT+.012,.085,hh+.17,.085,SHOPGREEN,.008)
			solid("wood",x,y+s*hh,OUT+.012,hw+.17,.085,.085,SHOPGREEN,.008)
		solid("wood",x,y,OUT-.02,.075,hh,.05,SHOPGREEN,.006)
		solid("wood",x,win[2]-.075,OUT+.06,hw+.26,.050,.17,"457f69",.008)
		awning(x,5.62,1.10,.66,.62,OUT)
	# 가운데 아치 창과 꽃 받침
	patch("plain",Vector3(AX-AR,3.62,.112),Vector3(AR*2.,0,0),Vector3(0,1.36,0),Color("2f3a38"),.5)
	for s: float in [-1.,1.]:
		solid("wood",AX+s*(AR+.012),4.16,OUT+.012,.060,1.10,.075,SHOPGREEN,.008)
	arch(Vector3(AX,4.70,OUT-.025),AR-.018,AR+.045,0.,180.,.075,SHOPGREEN,"wood",16)
	# 아치 위 귀를 자갈 벽으로 메운다.
	for s: float in [-1.,1.]:
		for i in 8:
			var a := PI*.5*i/8.
			var c := PI*.5*(i+1)/8.
			var p := Vector3(AX+s*cos(a)*(AR+.01),4.70+sin(a)*(AR+.01),OUT)
			var q := Vector3(AX+s*cos(c)*(AR+.01),4.70+sin(c)*(AR+.01),OUT)
			var ring := [p,Vector3(p.x,4.985,OUT),Vector3(q.x,4.985,OUT),q]
			if s>0.:
				ring.reverse()
			ring.reverse()
			quad("mortar",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(PEBBLE))
	for y: float in [3.92,4.28,4.64]:
		solid("wood",AX,y,OUT-.02,AR*2.,.030,.035,SHOPGREEN,.004)
	solid("wood",AX,4.16,OUT-.02,.030,1.10,.035,SHOPGREEN,.004)
	pane(AX,4.20,.125,AR*2.-.03,1.10)
	solid("wood",AX,3.44,OUT+.13,.58,.20,.24,"5a8d78",.012)
	for i in 5:
		solid("wood",AX-.24+i*.12,3.445,OUT+.256,.016,.17,.012,"467a66",.003)
	done("GreenWindows_")
	# 박공처럼 꺾인 차양: 비늘널 넉 단. 앞의 간판은 EastGoods.gd가 단다
	const EDGE := 2.42
	const PEAK := 3.02
	for s: float in [-1.,1.]:
		var end := L+.02 if s<0. else R-.02
		var run := absf(MID-end)
		var angle := atan2(PEAK-EDGE,run)
		var long := Vector2(run,PEAK-EDGE).length()
		for k in 4:
			var out := OUT+.30-k*.055
			var c := Vector3((MID+end)*.5,(EDGE+PEAK)*.5+k*.105,out)
			solid("wood",c.x,c.y,c.z,long+.02,.125,.030,["447c67","4d8d74","56977e","4a8870"][k],.004,Basis(Vector3.BACK,-s*angle)*Basis(Vector3.RIGHT,-.35))
		solid("wood",(MID+end)*.5,(EDGE+PEAK)*.5-.075,OUT+.16,long+.02,.035,.34,"39614f",.006,Basis(Vector3.BACK,-s*angle))
		solid("wood",(MID+end)*.5,(EDGE+PEAK)*.5+.40,OUT+.07,long+.02,.030,.18,"5d9c84",.004,Basis(Vector3.BACK,-s*angle))
	# 지붕 밑 붉은 띠와 물받이
	solid("wood",(L+R)*.5,6.24,OUT+.10,R-L,.56,.24,"7e3a2b",.012)
	solid("wood",(L+R)*.5,5.95,OUT+.13,R-L+.02,.075,.30,"6b3125",.010)
	pipe([Vector3(R-.42,6.0,OUT+.10),Vector3(R-.42,4.6,OUT+.07),Vector3(R-.42,3.1,OUT+.07)],.034,"cbc7bb")
	for y: float in [5.4,4.4,3.4]:
		clip(R-.42,y,OUT,.034,"8f8a7d")
	for i in 3:
		pipe([Vector3(R-.20+i*.03,6.0,OUT+.03),Vector3(R-.19+i*.03,3.2,OUT+.03),Vector3(R-.20+i*.03,.6+i*.3,OUT+.03)],.010,["2d2b29","615b50","3a3835"][i],"steel",6)
	done("GreenHood_")
	place_prop("ac_round",Vector3(R-.92,3.34,OUT+.30),0.,"e4e1d6")
	for s: float in [-.30,.30]:
		b(R-.92+s,3.28,OUT+.24,.04,.06,.46,IRON)
	close("GreenCooler_")
	soil([["drip",5.7,5.8,OUT,1.0,1.8,.4],["drip",8.0,5.8,OUT,.8,.8,.35],["drip",R-.6,5.8,OUT,.8,2.2,.45],["drip",7.0,3.5,OUT,1.0,.5,.4],["drip",9.0,3.5,OUT,1.0,.5,.4],["rust",R-.92,3.2,OUT,.7,.6,.5]])
	hem([["foot",L,5.72,.0,OUT,.45,.9],["foot",10.2,R,.0,OUT,.45,.9],["foot",5.8,10.1,.0,.10,.30,.6]])

# 천을 씌운 차양. 옆 삼각은 새 천이라 밝고 위는 볕에 바랬다.
func awning(x: float,y: float,w: float,out: float,drop: float,z: float) -> void:
	var a := Vector3(x-w*.5,y,z+.02)
	var c := Vector3(x+w*.5,y,z+.02)
	var low := Vector3(0,-drop,out)
	var n := Vector3(0,out,drop).normalized()
	var steps := 8
	for i in steps:
		var t0 := float(i)/steps
		var t1 := float(i+1)/steps
		var p := a.lerp(c,t0)
		var q := a.lerp(c,t1)
		var hue := Color("6a6f45").lerp(Color("7d7550"),.5+.5*sin(i*2.3))
		# 살 사이에서 천이 조금 처진다.
		var sag0 := Vector3(0,-.018*absf(sin(t0*PI*4.)),0)
		var sag1 := Vector3(0,-.018*absf(sin(t1*PI*4.)),0)
		quad("cloth",[p+low+sag0,q+low+sag1,q,p],[n,n,n,n],[Vector2(t0*w,0),Vector2(t1*w,0),Vector2(t1*w,.8),Vector2(t0*w,.8)],hue)
		quad("cloth",[p,q,q+low+sag1,p+low+sag0],[-n,-n,-n,-n],[Vector2(t0*w,.8),Vector2(t1*w,.8),Vector2(t1*w,0),Vector2(t0*w,0)],hue.darkened(.45))
		# 앞에 늘어진 단
		var hem_y := Vector3(0,-.13-.018*(i%2),.0)
		quad("cloth",[p+low+hem_y,q+low+hem_y,q+low+sag1,p+low+sag0],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],[Vector2(t0*w,0),Vector2(t1*w,0),Vector2(t1*w,.13),Vector2(t0*w,.13)],Color("2f8a4e"))
	for s: float in [-1.,1.]:
		var p := a if s<0. else c
		var foot := Vector3(p.x,y-drop-.02,z+.02)
		var tri := [foot,p+low,p,p]
		var back := [p+low,foot,p,p]
		var side := Vector3(s,0,0)
		var uv := [Vector2(0,0),Vector2(out,0),Vector2(0,drop),Vector2(0,drop)]
		var other := [Vector2(out,0),Vector2(0,0),Vector2(0,drop),Vector2(0,drop)]
		quad("cloth",tri if s>0. else back,[side,side,side,side],uv if s>0. else other,Color("2f9152"))
		quad("cloth",back if s>0. else tri,[-side,-side,-side,-side],other if s>0. else uv,Color("2a7a47"))
		solid("steel",p.x,y-drop,z+out*.5,.018,.018,out,"4a5a4c",.003)
	solid("steel",x,y+.01,z+.03,w+.04,.030,.05,"4a5a4c",.004)
