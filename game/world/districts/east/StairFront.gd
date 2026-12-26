extends "res://world/districts/east/StreetMid.gd"
## 육교 계단 발치(N290)를 마주 보는 두 집. 남쪽 음반 가게와 미장 셔터집, 계단 동쪽의 흰 아치집.
## 칸 자리와 높이는 N290 H000·H045·H135·H180 사진에서 벽면에 투영해 쟀다. 상호는 지어냈다.
const WHITE := "c4beae"
const RENDER := "aaa493"
const AGED := "9b9689"
const CAST := "b4ad9c"

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	marks = HareMarks.new(290)
	marks.name = "StairMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.010
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2566":
			var w := face(house,4,3.26)
			record_shop()
			mortar_shop(w)
		elif house.id=="B2495":
			# 흰 타일집과의 사이 44 cm를 앞면으로 메운다. 사진에서는 두 집이 맞닿아 있다(N277 H315).
			arch_house(face(house,0,3.36)+.44)
			corner(face(house,1,3.36))
			tin_side(face(house,2,3.36))
	marks.finish()

# 둥근 못머리 볼트로 물린 난간 기둥처럼 가운데가 배부른 살
func baluster(x: float,y0: float,y1: float,z: float,tint: String) -> void:
	var h := y1-y0
	solid("wood",x,y0+h*.5,z,.030,h,.030,tint,.006)
	solid("wood",x,y0+h*.42,z,.050,h*.34,.050,tint,.018)
	for t: float in [.16,.72]:
		solid("wood",x,y0+h*t,z,.046,.030,.046,tint,.008)

# --- 남쪽: 음반 가게 -----------------------------------------------------

func record_shop() -> void:
	const OUT := .20
	const S := 3.76
	begin(2566)
	ledge(-.02,S,6.25,1.6,.6)
	ledge(-.02,S,2.93,.25,.3)
	shade(-.02,S,6.25,1.0,.45)
	var hole := [.12,3.55,-.03,2.60]
	tiles([-.02,S,-.03,6.25],OUT,WHITE,[hole],Vector2(.94,.80),"gloss",.68)
	for s in 2:
		patch("tile",Vector3(hole[s],-.03,OUT if s==0 else .05),Vector3(0,0,(.05-OUT) if s==0 else (OUT-.05)),Vector3(0,2.63,0),Color(WHITE).darkened(.12),.3)
	patch("tile",Vector3(-.02,-.03,.0),Vector3(0,0,OUT),Vector3(0,6.28,0),Color(WHITE).darkened(.08),.4)
	solid("steel",S*.5,6.26,OUT*.5,S+.06,.05,OUT+.06,"8d8b83",.006)
	# 덧대어 막은 옛 창
	solid("plain",.98,4.83,OUT+.006,.92,1.62,.018,"b9b7ab",.004)
	# 녹 밴 이음매 못
	for x: float in [.54,.98,1.42]:
		for y: float in [4.06,5.60]:
			stud(Vector3(x,y,OUT+.016),.009,Color("7d6a55"))
	# 가게 이름 띠. 앞으로 30 cm 나온 은빛 상자다.
	solid("steel",1.88,2.745,OUT+.13,3.66,.30,.26,"b7b9b4",.012)
	solid("steel",1.88,2.915,OUT+.14,3.70,.035,.30,"8f918b",.006)
	solid("plain",1.88,2.745,OUT+.263,3.60,.235,.006,"c3c4bd",.002)
	cut_letters("音盤・楽譜・ビデオソフト",1.80,2.745,OUT+.268,.175,.018,"2f6455",.03,.018)
	cut_letters("汐音レコード",1.74,3.14,OUT+.012,.30,.030,"2b2825",.05,.030)
	# 앞 글자가 떨어져 나간 작은 글자
	cut_letters("セット",1.60,3.98,OUT+.006,.125,.010,"35312d",.03,.02)
	cut_letters("音楽テープ",1.70,3.82,OUT+.006,.125,.010,"35312d",.03,.02)
	# 오른쪽 위로 나온 작은 상자 등
	solid("plain",3.52,3.72,OUT+.15,.36,.50,.30,"c9c5b6",.014)
	solid("plain",3.52,3.455,OUT+.15,.33,.03,.27,"6b6860",.004)
	done("RecordFront_")
	roller(.18,1.60,.0,2.50,.075,"7b776d","5f605a",.016)
	roller(1.90,1.60,.0,2.50,.075,"7f7b71","5f605a",.018)
	solid("steel",1.84,1.25,.115,.085,2.52,.085,"55585a",.006)
	solid("steel",1.84,2.56,.13,3.40,.10,.16,"77776f",.006)
	solid("plain",1.84,.025,.15,3.44,.05,.20,"8b867a",.008)
	# 벽 왼쪽 끝을 타고 오르는 굵은 전선 다발과 계량기
	for i in 5:
		var x := .03+i*.026
		pipe([Vector3(x,6.2,OUT+.022),Vector3(x+.01*sin(i*2.),4.3,OUT+.026),Vector3(x,2.4+i*.13,OUT+.022)],.008+.003*(i%2),["2d2c2a","5c584e","34322f","77736a","2a2928"][i],"steel",6)
	for y: float in [5.7,4.9,4.1,3.4]:
		solid("steel",.085,y,OUT+.030,.17,.020,.030,"74716a",.003)
	place_prop("meter_square",Vector3(.05,2.05,OUT+.005),0.,"b9beba")
	pipe([Vector3(.05,2.03,OUT+.05),Vector3(.05,1.2,OUT+.03),Vector3(.05,.05,OUT+.03)],.016,"8a8c86")
	# 기둥 가운데의 둥근 딱지
	stud(Vector3(3.655,1.52,OUT+.004),.030,Color("d5d2c6"),"plain")
	done("RecordShutter_")
	soil([["rust",.80,6.05,OUT,.55,.75,.35],["drip",2.6,6.1,OUT,1.4,1.3,.30],["drip",.98,4.0,OUT+.02,.9,.55,.35],["rust",3.45,3.40,OUT,.32,.55,.35],
		["paper",2.92,3.55,OUT,.30,.12,.25],["drip",3.66,1.0,OUT,.18,1.3,.35],["rust",1.84,.40,.16,.12,.6,.6]])
	hem([["foot",3.55,S,.0,OUT,.45,.8],["foot",.16,3.5,.0,.10,.40,.55]])

# --- 남쪽: 거친 미장 셔터집 -------------------------------------------------

func mortar_shop(w: float) -> void:
	const A := 3.76
	const OUT := .24
	const BACK := .05
	const LIP := 3.98
	begin(2567)
	ledge(A,w,LIP,.55,.6)
	ledge(A,w,5.52,.5,.4)
	shade(A,w,5.52,.9,.7)
	shade(A,w,2.36,.4,.4)
	var gate := [3.98,4.98,-.03,2.34]
	var shut := [5.10,w-.36,-.03,2.36]
	# 아래는 매끈한 시멘트, 위는 자갈을 뿌린 거친 미장
	plaster("coat",[A,w,-.03,2.62],OUT,"aca598",[gate,shut],.0)
	plaster("cast",[A,w,2.62,LIP],OUT+.012,"b3aa97")
	patch("mortar",Vector3(A,2.62,OUT),Vector3(w-A,0,0),Vector3(0,0,.012),Color(RENDER).darkened(.4),.4)
	for x: float in [5.10,6.42]:
		patch("plain",Vector3(x,2.62,OUT+.0135),Vector3(.007,0,0),Vector3(0,LIP-2.62,0),Color("6d685c"),.5)
	for hole: Array in [gate,shut]:
		reveal("coat",hole,OUT,BACK,"aca598")
	patch("old",Vector3(w,-.03,OUT),Vector3(0,0,-OUT),Vector3(0,LIP+.03,0),Color(AGED).darkened(.05),.4)
	solid("plain",(A+w)*.5,LIP+.018,OUT*.5+.02,w-A+.04,.045,OUT+.05,"8f897b",.012)
	# 주황 벽돌이 드러난 기둥 밑동. 한 장씩 쌓는다.
	for side: Array in [[A+.015,.19],[w-.13,.13]]:
		for i in 13:
			var y := .035+i*.073
			var full: float = side[1]
			var cut := full*(.62 if i%2 else .34)
			var hue := Color("8f4a30").lerp(Color("a5603c"),dice.randf())
			solid("mortar",side[0]+cut*.5,y,OUT+.016,cut-.008,.062,.036,hue.to_html(false),.006)
			solid("mortar",side[0]+cut+(full-cut)*.5,y,OUT+.016,full-cut-.008,.062,.036,hue.darkened(.08).to_html(false),.006)
	# 들어간 문간: 알루미늄 살문과 바닥 타일
	patch("plain",Vector3(3.98,-.02,BACK+.004),Vector3(1.0,0,0),Vector3(0,2.36,0),Color("15171a"),.6)
	for x: float in [4.03,4.72]:
		solid("steel",x,1.0,BACK+.030,.060,2.02,.055,"a2a49e",.006)
	for y: float in [.05,2.00]:
		solid("steel",4.375,y,BACK+.030,.75,.070,.055,"a2a49e",.006)
	for i in 20:
		solid("steel",4.375,.13+i*.095,BACK+.028,.64,.020,.030,"a4a7a2",.004,Basis(Vector3.RIGHT,.35))
	solid("steel",4.665,1.0,BACK+.066,.035,.13,.022,"6f716c",.006)
	solid("coat",4.375,2.18,BACK+.02,.80,.30,.03,"87837a",.004)
	solid("coat",4.87,1.15,BACK+.04,.22,2.36,.08,"918d82",.006)
	patch("tile",Vector3(3.98,.018,OUT+.02),Vector3(1.0,0,0),Vector3(0,0,-(OUT-BACK)),Color("b3a893"),.2)
	for i in 9:
		solid("plain",4.03+i*.11,.020,(OUT+BACK)*.5+.01,.006,.004,OUT-BACK,"7b7263",.001)
	done("MortarHouse_")
	roller(shut[0]+.05,shut[1]-shut[0]-.10,.0,2.24,BACK+.03,"d3cfc6","a6a399",.010,.068)
	solid("steel",(shut[0]+shut[1])*.5,2.30,BACK+.07,shut[1]-shut[0]-.02,.10,.12,"b9b5a9",.006)
	# 2층의 움푹한 띠창
	var win := [A+.06,6.60,LIP+.04,4.86]
	patch("old",Vector3(A,LIP,.055),Vector3(w-A,0,0),Vector3(0,1.7,0),Color("8b867a"),.4)
	patch("plain",Vector3(win[0],win[2],.062),Vector3(win[1]-win[0],0,0),Vector3(0,win[3]-win[2],0),Color("2a2b28"),.6)
	curtain(win[0]+.75,win[0]+1.40,win[2]+.02,win[3]-.03,.074,"8c8170")
	curtain(win[1]-.66,win[1]-.05,win[2]+.02,win[3]-.03,.074,"b8bdb2")
	frame((win[0]+win[1])*.5,(win[2]+win[3])*.5,.095,win[1]-win[0]-.10,win[3]-win[2]-.07,[.25,.5,.75],"4d4a42")
	# 창 오른쪽의 큰 타일과 처마까지의 벽
	tiles([win[1]+.06,w,LIP,5.52],.13,WHITE,[],Vector2(.62,.80))
	plaster("old",[A,win[1]+.06,4.92,5.52],.13,"a9a496")
	patch("old",Vector3(A,4.92,.05),Vector3(win[1]+.06-A,0,0),Vector3(0,0,.08),Color("5d594f"),.4)
	# 세 겹으로 휘어 나온 돌림띠. 밑에 넓은 받침이 하나 있다.
	for item: Array in [[5.56,.26,.10],[5.67,.36,.12],[5.80,.42,.13],[5.94,.52,.14],[6.07,.58,.10]]:
		solid("plain",(A+w)*.5+.03,item[0],item[1]*.5,w-A+.06+item[1]*.25,item[2],item[1],CAST if item[0]!=5.80 else "a59e8d",.020)
	solid("plain",5.35,5.40,.19,.46,.20,.20,CAST,.025)
	pipe([Vector3(A+.05,6.1,.50),Vector3(A+.05,5.6,.40),Vector3(A+.05,4.9,.20),Vector3(A+.05,3.1,OUT+.04)],.026,"5b4a3c")
	pipe([Vector3(w-.02,6.02,.60),Vector3(w-.02,5.5,.42),Vector3(w-.02,5.2,.18)],.030,"c4beae")
	# 창 앞 낮은 쇠난간
	for y: float in [LIP+.10,LIP+.24]:
		solid("steel",(win[0]+win[1])*.5,y,OUT-.02,win[1]-win[0],.016,.016,"34322e",.003)
	for i in 17:
		solid("steel",win[0]+i*(win[1]-win[0])/16.,LIP+.13,OUT-.02,.012,.24,.012,"34322e",.002)
	# 왼쪽 기둥의 녹슨 명판
	solid("steel",A+.02,2.86,OUT+.020,.13,.24,.020,"6e5236",.004)
	solid("steel",A+.02,2.86,OUT+.032,.085,.09,.008,"8b7a4c",.003)
	done("MortarTop_")
	for x: float in [4.62,5.72]:
		place_prop("ac_round",Vector3(x,LIP+.02,.26),0.,"e9e6dc")
	close("MortarCooler_")
	soil([["drip",4.5,LIP-.03,OUT+.014,1.0,.7,.16],["drip",7.4,LIP-.03,OUT+.014,.7,.9,.2],["rust",A+.03,2.70,OUT+.014,.16,.5,.6],
		["drip",A+.10,2.0,OUT,.22,1.3,.4],["drip",6.9,5.4,.13,.7,.9,.4]])
	hem([["foot",A,3.98,.0,OUT,.40,.8],["foot",4.98,5.10,.0,OUT,.45,.8],["foot",w-.36,w,.0,OUT,.45,.8],["foot",5.15,w-.4,.0,BACK+.06,.30,.5]])

# 벽에 6 cm 들어간 막힌 아치. 네모 구멍의 위 귀는 부채꼴로 메운다.
func hollow(ax: float,r0: float,spring: float,low: float,z: float,tint: String) -> void:
	patch("cast",Vector3(ax-r0,low,z-.06),Vector3(r0*2.,0,0),Vector3(0,spring+r0-low,0),Color("a39c8e"),.3)
	for s: float in [-1.,1.]:
		patch("cast",Vector3(ax+s*r0,low,z if s<0. else z-.06),Vector3(0,0,-.06 if s<0. else .06),Vector3(0,spring-low,0),Color("8d8776"),.3)
		for i in 10:
			var a := PI*.5*i/10.
			var c := PI*.5*(i+1)/10.
			var p := Vector3(ax+s*cos(a)*r0,spring+sin(a)*r0,z)
			var q := Vector3(ax+s*cos(c)*r0,spring+sin(c)*r0,z)
			var r := Vector3(q.x,spring+r0,z)
			var t := Vector3(p.x,spring+r0,z)
			var ring := [p,t,r,q] if s<0. else [p,q,r,t]
			# 바깥에서 보아 시계 반대로
			ring.reverse()
			quad("cast",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(tint))
			var n := Vector3(-s*cos((a+c)*.5),-sin((a+c)*.5),0)
			var inner := Vector3(0,0,-.06)
			var side := [p,q,q+inner,p+inner] if s>0. else [q,p,p+inner,q+inner]
			quad("cast",side,[n,n,n,n],[Vector2(0,0),Vector2(.07,0),Vector2(.07,.06),Vector2(0,.06)],Color("8d8776"))

# --- 북쪽: 흰 아치집 -------------------------------------------------------

func arch_house(w: float) -> void:
	const OUT := .34
	const BACK := .07
	const HEAD := 2.36
	const SILL := 3.58
	const TOP := 7.05
	begin(2495)
	ledge(0.,w,TOP,1.4,.45)
	ledge(0.,w,SILL,.35,.35)
	shade(0.,w,TOP,.9,.35)
	# 1층: 흰 기둥 둘 사이의 셔터 석 장, 그 위 매끈한 판 띠
	var shut := [.20,w-.14,-.02,HEAD]
	plaster("gloss",[0.,w,-.02,HEAD],OUT,"b7af9f",[shut])
	patch("gloss",Vector3(0,-.02,0),Vector3(0,0,OUT),Vector3(0,SILL+.02,0),Color("b7af9f").darkened(.10),.4)
	for s in 2:
		patch("gloss",Vector3(shut[s],-.02,OUT if s==0 else BACK),Vector3(0,0,(BACK-OUT) if s==0 else (OUT-BACK)),Vector3(0,HEAD+.02,0),Color("a9a192"),.3)
	patch("plain",Vector3(shut[0],HEAD,BACK),Vector3(shut[1]-shut[0],0,0),Vector3(0,0,OUT-BACK),Color("55524a"),.4)
	var panels := 7
	for i in panels:
		var a := w*i/panels
		solid("gloss",a+w/panels*.5,(HEAD+SILL)*.5,OUT+.004,w/panels-.006,SILL-HEAD-.01,.020,"bab2a3",.003)
	patch("plain",Vector3(0,HEAD,OUT-.002),Vector3(w,0,0),Vector3(0,SILL-HEAD,0),Color("6f6a5e"),.6)
	solid("steel",w*.5,SILL+.012,OUT+.005,w+.02,.028,.050,"9b968a",.005)
	# 2층: 뿌린 미장. 왼쪽에 막힌 아치, 오른쪽에 둥근 어깨의 베란다
	const HOLLOWS := [[.80,.42,4.92],[4.42,.23,4.98]]
	const COAT := "b8afa0"
	var niche := [1.62,4.02,SILL+.10,5.02]
	var gaps := [niche]
	for item: Array in HOLLOWS:
		gaps.append([item[0]-item[1],item[0]+item[1],SILL+.02,item[2]+item[1]])
	plaster("cast",[0.,w,SILL,TOP],OUT-.02,COAT,gaps)
	patch("cast",Vector3(0,SILL,0),Vector3(0,0,OUT-.02),Vector3(0,TOP-SILL,0),Color(COAT).darkened(.10),.4)
	for item: Array in HOLLOWS:
		hollow(item[0],item[1],item[2],SILL+.02,OUT-.02,COAT)
	# 베란다 안쪽
	reveal("cast",niche,OUT-.02,BACK,"9d9685")
	patch("plain",Vector3(niche[0],niche[2],BACK+.002),Vector3(niche[1]-niche[0],0,0),Vector3(0,niche[3]-niche[2],0),Color("1f2120"),.6)
	frame(2.82,4.40,BACK+.022,2.20,1.16,[.34,.67],"4a3a2c","wood",.045)
	curtain(1.78,2.28,3.86,4.94,BACK+.010,"9a9484")
	# 둥근 어깨
	for s in 2:
		var x: float = niche[s]
		var dir := 1. if s==0 else -1.
		for i in 6:
			var a := PI*.5*i/6.
			var c := PI*.5*(i+1)/6.
			var o := Vector3(x+dir*.30,niche[3]-.30,OUT-.022)
			var p := o+Vector3(-dir*cos(a),sin(a),0)*.30
			var q := o+Vector3(-dir*cos(c),sin(c),0)*.30
			var k := Vector3(x,niche[3],OUT-.022)
			var ring := [p,q,k,k] if s==0 else [q,p,k,k]
			ring.reverse()
			quad("cast",ring,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(COAT))
	# 앞으로 나온 네모 차양과 밑의 등 두 개
	solid("cast",2.80,5.20,OUT+.20,2.66,.32,.46,"b6af9d",.012)
	for x: float in [2.20,3.36]:
		solid("steel",x,5.015,OUT+.20,.15,.045,.15,"5b5246",.020)
		solid("plain",x,4.985,OUT+.20,.10,.030,.10,"d8d2bd",.012)
	# 난간과 그 밑의 갈색 화분 받침
	solid("wood",2.82,4.24,OUT+.045,2.42,.050,.060,"6b6358",.010)
	solid("wood",2.82,3.76,OUT+.045,2.42,.045,.055,"6b6358",.008)
	for i in 20:
		baluster(1.64+i*.124,3.78,4.22,OUT+.045,"8a8174")
	solid("steel",3.66,4.36,OUT-.06,.70,.44,.02,"6f6a5c",.004)
	solid("wood",2.92,3.60,OUT+.16,1.96,.030,.30,"5a4e44",.006)
	solid("wood",2.92,3.50,OUT+.30,1.96,.17,.035,"65584d",.006,Basis(Vector3.RIGHT,.35))
	for s: float in [-.97,.97]:
		solid("wood",2.92+s,3.52,OUT+.16,.030,.15,.28,"5a4e44",.005)
	# 처마 밑 가는 쇠띠
	solid("steel",w*.5,TOP-.02,OUT*.5,w+.03,.06,OUT+.05,"8a5a45",.006)
	done("ArchHouse_")
	var bay: float = (shut[1]-shut[0])/3.
	for i in 3:
		roller(shut[0]+.03+i*bay,bay-.06,.05,2.30,BACK+.03,["b9ad95","b4a88f","bbb098"][i],"8c8271",.012,.070)
		solid("steel",shut[0]+(i+1)*bay if i<2 else shut[0]+.02,1.16,BACK+.055,.055,2.32,.06,"9a9180",.005)
	solid("plain",(shut[0]+shut[1])*.5,.02,(OUT+BACK)*.5,shut[1]-shut[0],.09,OUT-BACK+.02,"aca28d",.010)
	done("ArchShutter_")
	soil([["rust",shut[0]+bay,1.9,BACK+.09,.20,1.5,.5],["rust",shut[0]+bay*2.,1.7,BACK+.09,.20,1.4,.5],["rust",w*.55,HEAD-.05,BACK+.06,2.4,.5,.3],["drip",.80,5.6,OUT-.02,1.0,1.1,.25],
		["drip",1.2,6.9,OUT-.02,1.2,1.3,.25],["drip",3.3,6.9,OUT-.02,1.4,1.2,.25],["drip",2.7,5.05,OUT+.43,2.4,.30,.35]])
	hem([["foot",0.,.20,.0,OUT,.40,.8],["foot",.24,w-.16,.05,BACK+.06,.35,.6]])

# 계단 쪽으로 비스듬한 좁은 벽. 회칠한 널에 종이를 붙였다 뗀 자국이 겹친다.
func corner(w: float) -> void:
	const OUT := .10
	begin(2494)
	ledge(-.06,w,3.02,.7,.6)
	shade(-.06,w,3.02,.6,.6)
	patch("coat",Vector3(-.08,-.03,OUT-.012),Vector3(w+.13,0,0),Vector3(0,3.08,0),Color("77705f"),.4)
	var at := -.08
	while at<w+.05:
		var wide := minf(.303,w+.05-at)
		solid("coat",at+wide*.5,1.5,OUT-.004,wide-.003,3.06,.020,Color("c3bdb1").darkened(.04*dice.randf()).to_html(false),.003)
		at += .303
	# 비스듬한 처마널과 그 위의 함석
	solid("wood",w*.5,3.16,OUT+.17,w+.34,.13,.045,"93897a",.006,Basis(Vector3.BACK,.10))
	solid("steel",w*.5,3.245,OUT+.10,w+.36,.022,.28,"8b8a83",.004,Basis(Vector3.BACK,.10))
	patch("wood",Vector3(-.12,3.05,OUT),Vector3(w+.26,.15,0),Vector3(0,.02,.18),Color("4d453a"),.4)
	wavy([-.08,w+.05,3.2,6.9],OUT-.03,"a9aca9",.063,.009)
	# 지붕에서 벽 위로 내려온 초록 사다리 기둥. 끝에 노란 마개를 씌웠다.
	for x: float in [.06,.30]:
		pipe([Vector3(x,5.95,OUT+.30),Vector3(x,2.46,OUT+.30)],.034,GREEN)
		pipe([Vector3(x,2.47,OUT+.30),Vector3(x,2.40,OUT+.30)],.042,"c79a2a")
	for i in 11:
		var y := 2.62+i*.31
		pipe([Vector3(.06,y,OUT+.30),Vector3(.30,y+.16*(1. if i%2 else -1.),OUT+.30)],.010,GREEN,"steel",6)
	pipe([Vector3(.06,3.42,OUT+.30),Vector3(w+.05,3.42,OUT+.30)],.036,GREEN)
	pipe([Vector3(.18,3.42,OUT+.30),Vector3(.18,3.42,OUT)],.026,GREEN)
	# 전선
	pipe([Vector3(.02,2.95,OUT+.03),Vector3(.30,2.55,OUT+.03),Vector3(.75,2.32,OUT+.03),Vector3(1.10,2.26,OUT+.03),Vector3(w,2.30,OUT+.03)],.006,"2c2a28","steel",6)
	pipe([Vector3(-.02,3.0,OUT+.04),Vector3(-.02,1.2,OUT+.04),Vector3(-.02,.05,OUT+.04)],.028,"b3aa92")
	for y: float in [2.4,1.3,.4]:
		clip(-.02,y,OUT+.012,.028,"8a8577")
	done("StairCornerWall_")
	soil([["drip",.4,2.95,OUT+.008,.8,.9,.25],["drip",1.1,2.95,OUT+.008,.7,.9,.25],["rust",.25,1.1,OUT+.008,.5,.5,.25],["paper",.60,1.62,OUT+.008,.30,.22,.6],["paper",1.20,1.80,OUT+.008,.24,.26,.6]])
	hem([["foot",-.05,w,.0,OUT+.008,.45,.7]])

# 계단과 나란한 긴 옆벽: 푸르스름하게 바랜 골함석과 계량기
func tin_side(w: float) -> void:
	const OUT := .07
	begin(2493)
	ledge(0.,w,3.02,.5,.6)
	shade(0.,w,3.02,.7,.6)
	ribbed([0.,w+.05,-.03,3.05],OUT,"bcc6ca")
	# 골목 지붕(Arcade.gd) 밑의 윗벽은 세로 골판이고, 그 아래로 삭은 함석 눈썹지붕이 나온다(N297 H045, N290 H000).
	var from := w-4.3
	solid("wood",from*.5,3.10,OUT+.16,from,.10,.045,"8d8475",.006)
	solid("steel",from*.5,3.17,OUT+.09,from,.022,.26,"8b8a83",.004)
	wavy([from,w+.06,3.30,5.45],OUT+.12,"a3a8a4",.076,.011)
	solid("steel",from,4.37,OUT+.06,.05,2.15,.15,"77776f",.004)
	var lean := Basis(Vector3.RIGHT,.42)
	var at := from
	while at<w+.02:
		var wide := minf(.62,w+.06-at)
		var worn: Color = [Color("3b3530"),Color("48403a"),Color("35322f"),Color("54483d")][dice.randi()%4]
		solid("tin",at+wide*.5,3.27-.02*dice.randf(),OUT+.40,wide+.03,.022,.74,worn.to_html(false),.004,lean)
		for k in 7:
			solid("steel",at+(k+.5)*wide/7.,3.285,OUT+.40,.022,.022,.73,worn.lightened(.06).to_html(false),.006,lean)
		at += .62
	for i in 6:
		solid("wood",lerpf(from+.05,w,i/5.),3.20,OUT+.38,.045,.055,.70,"3b3129",.004,lean)
	solid("wood",(from+w)*.5,3.09,OUT+.70,w-from+.06,.06,.05,"3b3129",.004)
	patch("plain",Vector3(from,2.98,OUT+.012),Vector3(w-from,0,0),Vector3(0,.34,0),Color("2c2823"),.4)
	pipe([Vector3(.3,3.04,OUT+.24),Vector3(w-.35,2.98,OUT+.24),Vector3(w-.35,2.70,OUT+.05),Vector3(w-.35,.05,OUT+.05)],.034,"a9a493")
	# 굴뚝처럼 나온 계량기 둘과 빨간 소화기 함
	for item: Array in [[w-.95,1.72,.30,.40],[w-1.60,1.86,.24,.34]]:
		place_prop("meter_square",Vector3(item[0],item[1]-item[2]*.6,OUT+.005),0.,"7f8a86",item[2]/.21)
		pipe([Vector3(item[0],item[1]+.18,OUT+.06),Vector3(item[0],2.9,OUT+.04)],.012,"3a3935")
		pipe([Vector3(item[0]-.05,item[1]-.18,OUT+.06),Vector3(item[0]-.05,.9,OUT+.04),Vector3(item[0]-.20,.6,OUT+.04)],.012,"77756c")
	done("StairTin_")
	soil([["rust",w-.95,1.45,OUT+.004,.4,.8,.5],["drip",w-2.4,2.9,OUT+.004,1.2,1.4,.4],["drip",w-4.2,2.9,OUT+.004,1.4,1.4,.4]])
	hem([["foot",.1,w,.0,OUT+.004,.5,.7]])
