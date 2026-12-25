extends "res://world/districts/east/StreetMid.gd"
## 상점가 동쪽(N269)의 앞면. 북쪽 긴 간판 찻집, 남쪽 널 간판 잡화점과 찻집 어귀, 초록 덧창 문구점.
## 칸과 높이는 N269 H000·H135·H180·H315 사진을 벽면에 투영해 쟀다. 상호는 모두 지어냈다.
const PLANK := "c3bcab"
const ORANGE := "83512a"
const OLIVEWOOD := "75592f"
const BOARD := "d9d8d2"
const LEAFGREEN := "245a3b"
const COCOA := "704c3b"
const SHOPGREEN := "4d8d74"
const PEBBLE := "989182"

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	marks = HareMarks.new(269)
	marks.name = "TeaMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.010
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
	patch("plain",Vector3(x0,y0,z+.012),Vector3(w,0,0),Vector3(0,y1-y0,0),Color("c3c8c4"),.5)
	# 안쪽 미닫이 틀
	for i in 5:
		solid("wood",lerpf(x0+.03,x1-.03,i/4.),(y0+y1)*.5,z+.035,.045,y1-y0,.035,"5b4a39",.004)
	solid("wood",m,y0+(y1-y0)*.52,z+.035,w,.035,.030,"5b4a39",.003)
	pane(m,(y0+y1)*.5,z+.024,w-.06,y1-y0-.06)
	# 아래쪽 비늘살 널. 틈으로 안의 불빛이 조금 샌다.
	for part: Array in [[.10,.17],[.62,.22]]:
		patch("amber",Vector3(x0+w*part[0],y0+.30,z+.060),Vector3(w*part[1],0,0),Vector3(0,.075,0),Color("d9a765"),.3)
	for i in 6:
		solid("wood",m,y0+.05+i*.062,z+.10,w-.04,.050,.012,["6b5a47","756350","62523f"][i%3],.002,Basis(Vector3.RIGHT,.45))
	# 가로대와 세로살
	for y: float in [y0+.03,y0+.42,y1-.30,y1-.20]:
		solid("wood",m,y,z+PROUD-.035,w,.042,.034,"6a5846",.004)
	var count := roundi(w/.118)
	for i in count+1:
		var x := lerpf(x0+.018,x1-.018,float(i)/count)
		var bent := .010*sin(i*1.9)
		solid("wood",x,(y0+y1)*.5,z+PROUD+bent*.4,.034,y1-y0,.030,["7b6953","716049","857259"][i%3],.005,Basis(Vector3.BACK,bent*.35))
	for s: float in [x0,x1]:
		solid("wood",s,(y0+y1)*.5,z+PROUD*.5,.045,y1-y0+.02,PROUD+.03,"66543f",.006)
	solid("wood",m,y0-.025,z+PROUD*.5+.01,w+.10,.050,PROUD+.06,"66543f",.006)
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
		roller(x+.02,wide-.04,.17,2.50,OUT+.01,["bbad8a","b5a682","bcae8b","afa07e"][i],"8a7c66",.014)
		solid("steel",x+wide*.5,2.56,OUT+.06,wide,.10,.12,"8b7f6b",.006)
	for x: float in [4.89,6.55]:
		solid("steel",x,1.32,OUT+.045,.075,2.36,.06,"9a8c74",.006)
	done("TeaShutter_")
	rubble(.18,w-.18,OUT+.16,.16)
	done("TeaStep_")
	place_prop("ac_round",Vector3(7.62,SIGN1+.10,OUT+.24),0.,"d8d0bf",1.28)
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
	var tints := ["b5aa92","9d8a6c","bdb39f","8d7d64","a99c82","7d725f"]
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
	solid("wood",2.90,1.15,OUT+.02,.13,2.32,.10,"6b5f50",.008)
	# 납작한 갈색 테 간판. 안쪽 유리판 앞에 가늘고 납작한 쇠 마름모가 걸려 있다.
	const FACE := OUT+.24
	const X0 := .19
	const X1 := W-.19
	const Y0 := 2.44
	const Y1 := 3.06
	solid("wood",W*.5,3.135,FACE-.10,W+.06,.15,.24,COCOA,.006)
	solid("wood",W*.5,2.365,FACE-.10,W+.06,.15,.24,COCOA,.006)
	for x: float in [.08,W-.08]:
		solid("wood",x,2.75,FACE-.10,.22,.64,.24,COCOA,.006)
	solid("wood",W*.5,3.225,FACE-.07,W+.14,.030,.32,"5a3e31",.005)
	solid("wood",W*.5,2.755,OUT+.06,X1-X0+.04,Y1-Y0+.04,.03,"4a4336",.004)
	patch("plain",Vector3(X0,Y0,FACE-.055),Vector3(X1-X0,0,0),Vector3(0,Y1-Y0,0),Color("6a6454"),.2)
	# 맞은편 거리가 흐리게 비친 유리
	for item: Array in [[.10,.13,"837c6a"],[.27,.07,"5f5d4c"],[.40,.16,"8c8471"],[.62,.10,"5b6350"],[.80,.12,"7f7967"]]:
		patch("plain",Vector3(X0+(X1-X0)*item[0],Y0+.05,FACE-.053),Vector3((X1-X0)*item[1],0,0),Vector3(0,Y1-Y0-.10,0),Color(item[2]),.2)
	const RUN := 1.16
	for turned: bool in [false,true]:
		var s := X0-RUN
		while s<X1:
			# 칸 밖으로 나가는 살은 테에서 자른다.
			var t0 := maxf(0.,(X0-s)/RUN)
			var t1 := minf(1.,(X1-s)/RUN)
			if t1-t0>.03:
				var ya := lerpf(Y0,Y1,t0) if not turned else lerpf(Y1,Y0,t0)
				var yb := lerpf(Y0,Y1,t1) if not turned else lerpf(Y1,Y0,t1)
				var z := FACE-(.020 if turned else .008)
				pipe([Vector3(s+RUN*t0,ya,z),Vector3(s+RUN*t1,yb,z)],.0065,"33271f","steel",6)
			s += .232
	done("MoonSign_")
	# 2층: 뿌린 회벽과 베이지 나무 틀, 흰 새시 창
	var win := [1.10,2.93,3.40,4.30]
	plaster("mortar",[0.,W,3.20,TOP],OUT-.03,"c6bda8",[win],.08)
	patch("plain",Vector3(win[0],win[2],.112),Vector3(win[1]-win[0],0,0),Vector3(0,win[3]-win[2],0),Color("39403f"),.5)
	# 안에 내린 짙은 차광막. 아래 틈에만 바깥이 푸르게 비친다.
	patch("plain",Vector3(win[0]+.04,win[2]+.24,.118),Vector3(win[1]-win[0]-.08,0,0),Vector3(0,win[3]-win[2]-.24,0),Color("3f3b33"),.4)
	patch("plain",Vector3(win[0]+.04,win[2],.117),Vector3(win[1]-win[0]-.08,0,0),Vector3(0,.24,0),Color("70809a"),.4)
	frame((win[0]+win[1])*.5,(win[2]+win[3])*.5,OUT-.012,win[1]-win[0]-.08,win[3]-win[2]-.08,[.25,.5,.75],"d6d5cd","bare",.050)
	solid("bare",(win[0]+win[1])*.5,win[2]-.02,OUT+.03,win[1]-win[0]+.10,.045,.16,"d0cfc6",.006)
	# 창 위의 붉은 돌판 띠
	for i in 5:
		solid("tile",1.10+.366*(i+.5),4.41,OUT-.02,.360,.17,.030,["56392c","5e4033","52372b","5a3d31","55392d"][i],.004)
	for x: float in [.16,.98,2.90]:
		solid("wood",x,5.55 if x>.5 else 4.90,OUT+.005,.15,2.10 if x>.5 else 3.38,.075,"837358",.010)
	solid("wood",1.94,4.58,OUT+.010,1.92,.15,.085,"837358",.010)
	solid("wood",1.94,5.60,OUT+.006,.13,1.95,.070,"7d6d54",.008)
	solid("wood",W*.5,6.50,OUT+.010,W,.16,.10,"7d6d54",.010)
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
	const Z := 4.98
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
	solid("plain",4.31,1.13,.24,.70,2.32,.40,"c4c1b6",.014)
	solid("plain",4.31,.09,.245,.72,.20,.41,"8f8a7e",.010)
	pipe([Vector3(4.80,2.1,.12),Vector3(4.78,1.5,.13),Vector3(4.78,.05,.12)],.020,"77705f")
	done("MouthDoor_")
	# 큰 천막 간판 뒤의 검은 벽. 간판과 전구는 EastGoods.gd가 단다.
	patch("plain",Vector3(A-.02,2.12,.125),Vector3(Z-A+.02,0,0),Vector3(0,TOP-2.12,0),Color("2b2825"),.5)
	solid("wood",(A+Z)*.5,2.14,.20,Z-A,.07,.26,"2c2622",.008)
	done("MouthBack_")
	soil([["drip",4.16,2.1,.44,.4,.9,.4],["drip",4.50,2.1,.44,.3,.8,.4]])
	hem([["foot",3.98,4.64,.0,.452,.35,.8],["foot",A+.1,A+1.15,.0,.10,.3,.6]])

# --- 남쪽: 초록 덧창 문구점 ----------------------------------------------------

# 자리는 N269·N265 두 지점의 사진을 같은 벽면에 펴고 어긋난 만큼 깊이를 풀어 쟀다.
func green_shutters() -> void:
	const L := 5.10
	const R := 10.52
	const OUT := .16
	const TOP := 6.6
	const HEAD := 2.38
	const MID := 8.26
	const AX := 8.28
	const AR := .24
	const AY := 4.62
	begin(2527)
	shade(L,R,TOP,1.1,.5)
	shade(L,R,HEAD+.25,.5,.5)
	var door := [5.85,10.42,-.03,HEAD]
	var wins := [[7.0,7.72,3.58,5.0],[8.83,9.57,3.58,5.0]]
	plaster("pebble",[L,R,-.03,2.4],OUT,PEBBLE,[door])
	plaster("pebble",[L,R,2.4,5.95],OUT,PEBBLE,[wins[0],wins[1],[AX-AR,AX+AR,3.66,AY+AR]])
	reveal("mortar",door,OUT,.02,"857d6e")
	patch("plain",Vector3(door[0],-.03,.022),Vector3(door[1]-door[0],0,0),Vector3(0,HEAD+.03,0),Color("26282a"),.5)
	var bay: float = (door[1]-door[0])/3.
	for i in 3:
		roller(door[0]+.03+i*bay,bay-.06,.0,HEAD-.03,.045,["5b5a59","575656","5e5c5b"][i],"5f5d5a",.009)
		if i>0:
			solid("steel",door[0]+i*bay,HEAD*.5,.085,.075,HEAD,.06,"77736d",.006)
	solid("plain",(door[0]+door[1])*.5,.02,.08,door[1]-door[0],.05,.17,"7f7869",.008)
	done("GreenWall_")
	# 창 둘: 속이 어둡고 촘촘한 철망이 비친다. 짝마다 틀이 따로 있어 가운데 살이 겹으로 보인다.
	for win: Array in wins:
		var x: float = (win[0]+win[1])*.5
		var y: float = (win[2]+win[3])*.5
		var hw: float = win[1]-win[0]
		var hh: float = win[3]-win[2]
		reveal("wood",win,OUT,.085,SHOPGREEN)
		patch("plain",Vector3(win[0],win[2],.086),Vector3(hw,0,0),Vector3(0,hh,0),Color("222422"),.5)
		mesh_net(win[0]+.03,win[1]-.03,win[2]+.03,win[3]-.03,.112)
		for s: float in [-.5,.5]:
			solid("wood",x+s*(hw+.055),y,OUT+.018,.070,hh+.14,.060,SHOPGREEN,.006)
			solid("wood",x,y+s*(hh+.055),OUT+.018,hw+.17,.070,.060,SHOPGREEN,.006)
			solid("wood",x+s*.070,y,OUT-.010,.052,hh,.045,"549a80",.005)
			solid("wood",x+s*(hw-.045),y,OUT-.010,.045,hh,.045,"549a80",.005)
			for t: float in [-1.,1.]:
				solid("wood",x+s*hw*.5,y+t*(hh*.5-.025),OUT-.012,hw*.5-.06,.050,.040,"549a80",.005)
		solid("wood",x,win[2]-.10,OUT+.045,hw+.20,.035,.12,"457f69",.007)
		awning(x+(-.04 if x<8. else -.03),5.70,1.08,.45,.74,1.04,OUT)
	# 가운데 아치 창: 위는 부챗살, 아래는 두 칸씩 셋
	patch("plain",Vector3(AX-AR,3.66,.096),Vector3(AR*2.,0,0),Vector3(0,AY+AR-3.66,0),Color("39474a"),.5)
	for s: float in [-1.,1.]:
		solid("wood",AX+s*(AR+.015),(3.66+AY)*.5,OUT+.015,.062,AY-3.66,.070,SHOPGREEN,.008)
	arch(Vector3(AX,AY,OUT-.02),AR-.016,AR+.046,0.,180.,.075,SHOPGREEN,"wood",20)
	arch(Vector3(AX,AY,OUT-.03),.060,.085,0.,180.,.035,SHOPGREEN,"wood",12)
	for a: float in [-45.,0.,45.]:
		var way := Vector3(sin(deg_to_rad(a)),cos(deg_to_rad(a)),0)
		var c := Vector3(AX,AY,OUT-.02)+way*(AR*.5+.035)
		solid("wood",c.x,c.y,c.z,.022,AR-.07,.030,SHOPGREEN,.003,Basis(Vector3.BACK,-deg_to_rad(a)))
	# 아치 위 귀를 자갈 벽으로 메운다.
	for s: float in [-1.,1.]:
		for i in 8:
			var a := PI*.5*i/8.
			var c := PI*.5*(i+1)/8.
			var p := Vector3(AX+s*cos(a)*(AR+.004),AY+sin(a)*(AR+.004),OUT)
			var q := Vector3(AX+s*cos(c)*(AR+.004),AY+sin(c)*(AR+.004),OUT)
			var ring := [p,Vector3(p.x,AY+AR+.006,OUT),Vector3(q.x,AY+AR+.006,OUT),q]
			if s<0.:
				ring.reverse()
			quad("pebble",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(PEBBLE))
	for y: float in [3.68,3.99,4.30,AY]:
		solid("wood",AX,y,OUT-.02,AR*2.,.028,.035,SHOPGREEN,.004)
	solid("wood",AX,(3.66+AY)*.5,OUT-.02,.026,AY-3.66,.035,SHOPGREEN,.004)
	pane(AX,4.20,.110,AR*2.-.03,1.06)
	flower_rail(AX,3.50,OUT)
	done("GreenWindows_")
	gable_band(MID,L+.42,R-.02,OUT)
	# 지붕 밑 널 띠와 붉은 도리
	solid("wood",(L+R)*.5,6.30,OUT+.08,R-L,.50,.20,"7b543e",.012)
	solid("wood",(L+R)*.5,5.93,OUT+.11,R-L+.02,.14,.26,"742c22",.010)
	# 실외기에서 처마로 올라가는 흰 테이프 관. 이음마다 테이프가 겹쳤다.
	pipe([Vector3(R-.38,5.62,OUT+.06),Vector3(R-.38,3.95,OUT+.06),Vector3(R-.36,3.74,OUT+.12),Vector3(R-.30,3.62,OUT+.20)],.036,"cdc8bc","plain")
	for y: float in [5.45,4.75,4.1]:
		clip(R-.38,y,OUT,.036,"8f8a7d")
	for i in 3:
		pipe([Vector3(R-.17+i*.03,6.0,OUT+.03),Vector3(R-.16+i*.03,3.2,OUT+.03),Vector3(R-.17+i*.03,.6+i*.3,OUT+.03)],.010,["2d2b29","615b50","3a3835"][i],"steel",6)
	# 셔터 어깨의 계량기
	solid("steel",L+.60,2.18,OUT+.07,.20,.30,.14,"6f7376",.012)
	patch("plain",Vector3(L+.55,2.16,OUT+.142),Vector3(.10,0,0),Vector3(0,.09,0),Color("aeb6b4"),.5)
	pipe([Vector3(L+.60,2.32,OUT+.05),Vector3(L+.60,3.0,OUT+.03)],.011,"55595b","steel",6)
	done("GreenHood_")
	place_prop("ac_round",Vector3(10.10,3.20,OUT+.18),0.,"e4e1d6")
	for s: float in [-.28,.28]:
		b(10.10+s,3.16,OUT+.22,.04,.05,.46,IRON)
		b(10.10+s,3.02,OUT+.02,.04,.30,.04,IRON)
	close("GreenCooler_")
	soil([["drip",8.2,3.5,OUT,.7,.35,.4],["drip",R-.6,5.7,OUT,.6,1.6,.3],["rust",10.1,3.1,OUT,.7,.35,.5]])
	hem([["foot",L,5.85,.0,OUT,.45,.9],["foot",5.9,10.4,.0,.075,.30,.6]])

# 창 안쪽의 마름모 철망
func mesh_net(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	var w := x1-x0
	var h := y1-y0
	for s: float in [-1.,1.]:
		var c := -h*.6
		while c<w+h*.6:
			# x = c + 0.6 t (오른쪽으로 오르는 살). 창 안에 드는 도막만 남긴다.
			var t0 := maxf(0.,-c/.6)
			var t1 := minf(h,(w-c)/.6)
			if t1-t0>.02:
				var p := Vector2(c+.6*t0,t0)
				var q := Vector2(c+.6*t1,t1)
				if s<0.:
					p.x = w-p.x
					q.x = w-q.x
				var m := (p+q)*.5
				solid("steel",x0+m.x,y0+m.y,z+s*.002,.0045,p.distance_to(q),.004,"5d625b",.001,Basis(Vector3.BACK,-atan2(q.x-p.x,q.y-p.y)))
			c += .040

# 반달 모양 꽃 받침: 테 둘, 세로살, 마른 줄기 몇 가닥
func flower_rail(x: float,y: float,z: float) -> void:
	const WIDE := .37
	const DEEP := .24
	var spot := func(t: float,up: float) -> Vector3: return Vector3(x-cos(t)*WIDE,y+up,z+sin(t)*DEEP)
	for up: float in [0.,.10,.20]:
		var line := []
		for i in 15:
			line.append(spot.call(PI*i/14.,up))
		pipe(line,.011 if up!=.10 else .007,"4f8f74","steel",7,.01)
	for i in 13:
		var t := PI*(i+.5)/13.
		solid("steel",spot.call(t,0.).x,y+.10,spot.call(t,0.).z,.012,.20,.007,"4f8f74",.002,Basis(Vector3.UP,PI*.5-t))
	for i in 12:
		var a := PI*i/12.
		var c := PI*(i+1)/12.
		var o := Vector3(x,y,z)
		quad("wood",[o,spot.call(c,0.),spot.call(a,0.),o],[Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN],[Vector2.ZERO,Vector2(c,.2),Vector2(a,.2),Vector2.ZERO],Color("4a6f5e"))
		quad("wood",[o,spot.call(a,0.),spot.call(c,0.),o],[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],[Vector2.ZERO,Vector2(a,.2),Vector2(c,.2),Vector2.ZERO],Color("5b5a48"))
	for i in 16:
		var foot := Vector3(x+dice.randf_range(-.28,.28),y+.02,z+dice.randf_range(.04,.15))
		var lean := Vector3(dice.randf_range(-.16,.16),dice.randf_range(.16,.34),dice.randf_range(-.02,.10))
		pipe([foot,foot+lean*.55+Vector3(0,.03,0),foot+lean],.0035,["6d5f45","7c6c4c","59603f"][i%3],"plain",4,.03)

# 박공처럼 꺾인 납작한 차양 띠. 접은 철판 넉 장이 겹치고 이음마다 녹이 가늘게 비친다. 밑에는 흰 간판을 끼웠다.
func gable_band(mid: float,left: float,right: float,z: float) -> void:
	const PEAK := 2.98
	const HIGH := .41
	for s: float in [-1.,1.]:
		var end := left if s<0. else right
		var low := 2.36 if s<0. else 2.46
		var run := absf(mid-end)
		var angle := atan2(PEAK-low,run)
		var foot := func(t: float,up: float,out: float) -> Vector3: return Vector3(lerpf(mid,end,t),lerpf(PEAK,low,t)+up,z+out)
		for k in 4:
			var y0 := HIGH*k/4.
			var y1 := HIGH*(k+1)/4.
			var out := .19-k*.012
			var hue := Color(["4f8a74","56907b","528c76","5b957f"][k])
			for i in 14:
				var a := i/14.
				var c := (i+1)/14.
				# 벽에서 보아 왼쪽 점이 먼저 오게 한다.
				var l := c if s<0. else a
				var r := a if s<0. else c
				var ring := [foot.call(l,y0+.006,out),foot.call(r,y0+.006,out),foot.call(r,y1,out-.004),foot.call(l,y1,out-.004)]
				quad("steel",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),hue,k*.23)
				var seam := [foot.call(l,y0-.002,out-.010),foot.call(r,y0-.002,out-.010),foot.call(r,y0+.007,out-.001),foot.call(l,y0+.007,out-.001)]
				quad("plain",seam,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color("7d4a3c"))
				# 윗면과 밑면
				var top := [foot.call(l,HIGH,.15),foot.call(r,HIGH,.15),foot.call(r,HIGH+.03,0.),foot.call(l,HIGH+.03,0.)]
				quad("steel",top,[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],top.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z)),Color("66a68c"))
				var under := [foot.call(l,.006,0.),foot.call(r,.006,0.),foot.call(r,.0,.19),foot.call(l,.0,.19)]
				quad("wood",under,[Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN],under.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z)),Color("6a2d24"))
		solid("wood",(mid+end)*.5,(PEAK+low)*.5-.012,z+.165,Vector2(run,PEAK-low).length(),.022,.035,"74332a",.003,Basis(Vector3.BACK,-s*angle))
		var tip: Vector3 = foot.call(1.,HIGH*.5,.092)
		solid("steel",tip.x,tip.y,tip.z,.012,HIGH,.19,"457f69",.003)
	# 간판: 위가 박공을 따라 꺾인 흰 상자
	const A := 7.28
	const B := 9.22
	const LOW := 2.38
	var front := z+.13
	var ya := lerpf(PEAK,2.36,(mid-A)/(mid-left))-.03
	var yb := lerpf(PEAK,2.46,(B-mid)/(right-mid))-.03
	var body := [[A,ya,mid,PEAK-.03],[mid,PEAK-.03,B,yb]]
	for part: Array in body:
		var ring := [Vector3(part[0],LOW,front),Vector3(part[2],LOW,front),Vector3(part[2],part[3],front),Vector3(part[0],part[1],front)]
		quad("plain",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color("cfc6c6"))
	patch("plain",Vector3(A,LOW,z),Vector3(0,0,.13),Vector3(0,ya-LOW,0),Color("aaa5a0"),.3)
	patch("plain",Vector3(B,LOW,front),Vector3(0,0,-.13),Vector3(0,yb-LOW,0),Color("aaa5a0"),.3)
	patch("plain",Vector3(A,LOW,z),Vector3(B-A,0,0),Vector3(0,0,.13),Color("8d8984"),.4)
	solid("steel",(A+B)*.5,LOW+.006,front+.004,B-A,.016,.012,"8d8a86",.003)
	cut_letters("こまどり文具店",(A+B)*.5,2.565,front+.001,.235,.006,"a83336",.0,.016)

# 천을 씌운 차양. 볕에 바랜 윗천은 얼룩덜룩한 갈색이고 옆 삼각만 새 초록 천이다.
# w 너비, out 내민 길이, drop 앞단까지 내려온 높이, side 벽 쪽 옆천의 높이
func awning(x: float,y: float,w: float,out: float,drop: float,side: float,z: float) -> void:
	var steps := 10
	var rows := 4
	var at := func(t: float,v: float) -> Vector3:
		# 살 사이에서 천이 조금 처진다.
		var sag := .016*sin(v*PI)*(.6+.4*sin(t*PI*2.))
		return Vector3(x+(t-.5)*w,y-drop*v-sag,z+.02+out*v-sag)
	var n := Vector3(0,out,drop).normalized()
	for i in steps:
		for j in rows:
			var t0 := float(i)/steps
			var t1 := float(i+1)/steps
			var v0 := float(j)/rows
			var v1 := float(j+1)/rows
			var hue := Color("7d6750").lerp(Color("67644f"),clampf(.5+.5*sin(i*1.7+j*2.9)*sin(i*.6),0.,1.)).darkened(.06*sin(j*2.1))
			var ring := [at.call(t0,v1),at.call(t1,v1),at.call(t1,v0),at.call(t0,v0)]
			var uv := [Vector2(t0*w,v1),Vector2(t1*w,v1),Vector2(t1*w,v0),Vector2(t0*w,v0)]
			quad("cloth",ring,[n,n,n,n],uv,hue)
			var back := ring.duplicate()
			back.reverse()
			uv.reverse()
			quad("cloth",back,[-n,-n,-n,-n],uv,Color("5e5240"))
	for s: float in [0.,1.]:
		var top: Vector3 = at.call(s,0.)
		var tip: Vector3 = at.call(s,1.)
		var foot := Vector3(top.x,y-side,z+.02)
		var way := Vector3(-1. if s==0. else 1.,0,0)
		# 옆에서 보아 시계 반대: 오른쪽 면은 앞단, 벽 아래, 벽 위 차례
		var ring := [tip,foot,top,top] if s==1. else [foot,tip,top,top]
		var flat := func(v: Vector3) -> Vector2: return Vector2(v.z,v.y)
		quad("cloth",ring,[way,way,way,way],ring.map(flat),Color("23913f"))
		var other := [ring[1],ring[0],top,top]
		quad("cloth",other,[-way,-way,-way,-way],other.map(flat),Color("1c7a35"))
		for leg: Array in [[tip,foot],[top,tip]]:
			pipe([leg[0],leg[1]],.007,"8f9a7d","steel",6)
	pipe([at.call(0.,1.),at.call(1.,1.)],.008,"a39a80","steel",6)
	solid("steel",x,y+.01,z+.03,w+.04,.030,.05,"5a5a48",.004)
