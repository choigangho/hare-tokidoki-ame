extends "res://world/districts/east/StreetMid.gd"
## N269·N265 둘레 본통 가게. 칸 나눔과 높이는 두 지점의 수평 사진 벽 밑선에서 쟀다(눈높이 1.5 m 가정).
## 간판은 크기와 자리를 사진에 맞추고 상호는 모두 지어냈다.
const OAK := "7d5a38"
var feet := PackedVector3Array()

# 가게 앞에 세워 둔 물건의 보행 막힘
func stand(spots: Array) -> void:
	for at: Vector3 in spots:
		feet.append(wall*at)

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	scans = MOUTH_SCANS
	marks = HareMarks.new(265)
	marks.name = "EastMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.010
	add_child(marks)
	for house: Dictionary in world.houses:
		match house.id:
			"B2500":
				# 약국의 글자와 불빛은 높이를 1.25 배로 늘려 적었다.
				tall = 1.25
				lit_row(face(house,0,3.22))
				tall = 1.
			"B2526": board_front(face(house,0,3.20))
			"B2527":
				face(house,4,3.12)
				proud()
				kimono_shop()
			"B2529": black_shop(face(house,8,3.10))
	marks.finish()

# 2층의 옛 벽널이 11 cm 나와 있어 새 앞면을 그 앞에 세운다.
func proud() -> void:
	wall.origin += wall.basis.z*.045

# 세로로 세운 널. 널마다 빛깔이 조금씩 다르고 사이가 벌어져 있다.
func planks(area: Array,z: float,tint: String,holes: Array,pitch: float) -> void:
	for c: Array in open_columns(area,holes):
		patch("wood",Vector3(c[0],c[2],z-.006),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(tint).darkened(.6),.6)
		for k in range(floori(c[0]/pitch),ceili(c[1]/pitch)):
			var a := maxf(c[0],k*pitch)
			var e := minf(c[1],(k+1)*pitch)-.006
			if e-a>.01:
				solid("wood",(a+e)*.5,(c[2]+c[3])*.5,z,e-a,c[3]-c[2],.012,Color(tint).lightened(.10*fposmod(sin(k*12.9)*437.5,1.)).to_html(false),.003)

# 세로로 붙인 갸름한 타일. 줄눈은 밝은 시멘트라 멀리서는 옅은 줄로만 보인다.
func slim_tiles(area: Array,z: float,tint: String,hole: Array) -> void:
	const SIZE := Vector2(.060,.145)
	for c: Array in open_columns(area,[hole]):
		patch("old",Vector3(c[0],c[2],z-.0022),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color("989184"),.4)
		for i in range(floori((c[0]-area[0])/SIZE.x),ceili((c[1]-area[0])/SIZE.x)):
			for j in range(floori((c[2]-area[2])/SIZE.y),ceili((c[3]-area[2])/SIZE.y)):
				var x0 := maxf(c[0],area[0]+i*SIZE.x+.0018)
				var x1 := minf(c[1],area[0]+(i+1)*SIZE.x-.0018)
				var y0 := maxf(c[2],area[2]+j*SIZE.y+.0018)
				var y1 := minf(c[3],area[2]+(j+1)*SIZE.y-.0018)
				if x1-x0>.004 and y1-y0>.004:
					patch("tile",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(tint).darkened(.055*fposmod(sin(i*12.9+j*78.2)*43758.5,1.)),.3)

# 북쪽 약국의 글자와 불 켜진 안. 벽과 창, 차양은 TeaRow.gd가 만든다.
func lit_row(w: float) -> void:
	block("しらなみ薬局",3.45,2.60,.418,.30,"d9552e",6)
	drug_front(w)
	close("Lit_")

# 불 켜진 약국 앞(N265): 비스듬히 잘린 초록 십자 간판, 네 칸 등, 약 선반이 보이는 열린 문. 상품은 추정이다.
func drug_front(w: float) -> void:
	shine(Vector2(2.46,2.33),Vector2(4.44,2.87),.408,"fbf3e2",.55)
	var x0 := .95+.06
	var wide := (w-1.51)/4.
	for i in 4:
		shine(Vector2(x0+i*wide+.03,2.01),Vector2(x0+(i+1)*wide-.03,2.27),.637,"f1f4f2",.75)
	var goods := HareShopDisplay.new(wall)
	# 양 끝의 초록 판. 바깥 변이 비스듬하고 회색 띠가 십자로 나눈다.
	for side: float in [-1.,1.]:
		var near := 3.45+side*1.01
		var far := near+side*1.02
		var top := near+side*.72
		for item: Array in [[.36,"b9bdb6",0.],[.372,"2f9a5a",.05]]:
			var pad: float = item[2]
			var shape := [Vector3(near+side*pad,2.31+pad,item[0]),Vector3(far-side*pad*1.6,2.31+pad,item[0]),Vector3(top-side*pad*.6,2.90-pad,item[0]),Vector3(near+side*pad,2.90-pad,item[0])]
			goods.tool.set_color(Color(item[1]))
			goods.quad(shape,Vector3.BACK)
		goods.box(Vector3(near+side*.44,2.60,.376),Vector3(.84,.10,.006),"c3c7c0")
		goods.box(Vector3(near+side*.40,2.60,.376),Vector3(.12,.52,.006),"c3c7c0")
	# 문 안의 흰 선반과 약 상자
	shine(Vector2(2.58,.10),Vector2(3.58,1.90),.098,"e6efe9",.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = 265
	var tints := ["d8483c","f0efe8","3f7fb8","e8c23c","5aa06a","f3e6d4","c9628a","e8e4da","4a5a8a","e88a3a"]
	for row in 5:
		var y := .34+row*.29
		goods.box(Vector3(3.08,y-.012,.125),Vector3(.98,.018,.05),"f2f3ee")
		var x := 2.62
		while x<3.50:
			var bw := rng.randf_range(.04,.10)
			var bh := rng.randf_range(.09,.21)
			goods.box(Vector3(x+bw*.5,y+bh*.5,.128),Vector3(bw-.006,bh,.035),tints[rng.randi()%tints.size()])
			x += bw+(.0 if rng.randf()<.8 else .05)
	goods.box(Vector3(3.05,1.80,.150),Vector3(.62,.16,.012),"e4e04a")
	goods.box(Vector3(3.05,1.80,.158),Vector3(.50,.05,.004),"c23a34")
	goods.box(Vector3(2.76,.20,.40),Vector3(.32,.20,.28),"2f78b8")
	goods.box(Vector3(2.76,.306,.40),Vector3(.27,.012,.23),"24619a")
	# 오른쪽 유리문 한 짝과 붙인 안내
	goods.box(Vector3(3.86,.99,.105),Vector3(.40,1.78,.012),"5f6d6c")
	for i in 7:
		goods.box(Vector3(3.74+(i%2)*.21,.42+(i/2)*.36,.114),Vector3(.13,.17,.004),tints[(i*3)%10])
	goods.box(Vector3(3.62,.98,.135),Vector3(.05,1.94,.06),"a5a9a5")
	goods.box(Vector3(2.46,1.22,.155),Vector3(.09,.62,.008),"e9ece8")
	goods.box(Vector3(2.46,.70,.155),Vector3(.09,.30,.008),"4f7fb0")
	goods.done("DrugStore")
	stand([Vector3(2.76,0,.40)])
	add_child(goods)

# 북쪽 좁은 집: 큰 크림색 간판, 골이 진 2층 판, 낡은 셔터 두 짝(N265 H000·H045)
func board_front(w: float) -> void:
	const OUT := .16
	const TOP := 7.0
	const SHELL := "b3a68d"
	var shut := [.30,w-.30,-.03,2.52]
	begin(2526)
	ledge(0.,w,TOP,1.4,.5)
	ledge(0.,w,4.26,.3,.35)
	shade(0.,w,TOP,.9,.4)
	shade(0.,w,2.75,.45,.55)
	plaster("old",[0.,w,-.03,2.75],OUT,SHELL,[shut])
	reveal("old",shut,OUT,.04,SHELL)
	# 간판 위: 왼쪽은 세로 골판, 오른쪽 끝은 뿜칠한 벽
	ribbed([.0,w-.62,4.24,TOP],OUT+.010,"cbc3ad",[],.20,.012)
	plaster("spray",[w-.62,w,2.7,TOP],OUT,"b6a98d")
	solid("steel",w-.62,5.62,OUT+.012,.035,2.76,.045,"8f846d",.004)
	for side: Array in [[0.,-1.],[w,1.]]:
		patch("old",Vector3(side[0],-.03,0. if side[1]<0. else OUT),Vector3(0,0,OUT if side[1]<0. else -OUT),Vector3(0,TOP+.03,0),Color(SHELL).darkened(.12),.5)
	solid("tin",w*.5,TOP+.02,OUT*.5,w+.06,.05,OUT+.08,"8d8776",.006)
	done("BoardWall_")
	var half: float = (shut[1]-shut[0])*.5
	for i in 2:
		roller(shut[0]+.04+i*half,half-.08,.0,2.40,.075,["a08f7a","a89681"][i],"8a7d69",.013,.074,.45,.004)
	# 아래쪽을 갈아 끼운 살 몇 줄은 빛깔이 다르다.
	solid("steel",shut[0]+half,1.20,.12,.075,2.40,.065,"9b8f78",.006)
	solid("steel",w*.5,2.47,.12,half*2.,.12,.13,"8a7d69",.006)
	done("BoardShutter_")
	# 앞으로 나온 간판 상자. 앞판은 두 장을 이었고 둘레를 쇠로 접었다.
	const Y0 := 2.72
	const Y1 := 4.22
	const FACE := .40
	solid("steel",w*.5,(Y0+Y1)*.5,(OUT+FACE)*.5-.006,w-.06,Y1-Y0,FACE-OUT-.012,"bdb59b",.010)
	for part: Array in [[.05,w*.5-.002],[w*.5+.002,w-.05]]:
		solid("satin",(part[0]+part[1])*.5,(Y0+Y1)*.5,FACE-.004,part[1]-part[0],Y1-Y0-.04,.014,"ded6b9",.004)
	for y: float in [Y0+.012,Y1-.012]:
		solid("steel",w*.5,y,FACE-.006,w-.04,.028,.036,"a39a7d",.004)
	for x: float in [.035,w-.035]:
		solid("steel",x,(Y0+Y1)*.5,FACE-.006,.028,Y1-Y0,.036,"a39a7d",.004)
	# 푸른 띠 두 도막. 글자 쪽 끝이 둥글다.
	for side: float in [-1.,1.]:
		var from := w*.5+side*(w*.5-.05)
		var to := w*.5+side*.78
		solid("satin",(from+to)*.5,2.98,FACE+.010,absf(to-from),.24,.014,"2f6cb8",.004)
		for k in 6:
			var t := (k+.5)/6.
			solid("satin",to-side*.12*(1.-sqrt(1.-t*t))+side*-.0,2.98+.12*t,FACE+.010,.05,.024,.013,"2f6cb8",.002)
			solid("satin",to-side*.12*(1.-sqrt(1.-t*t))+side*-.0,2.98-.12*t,FACE+.010,.05,.024,.013,"2f6cb8",.002)
	cut_letters("めがねの ひので",w*.5,3.60,FACE+.006,.42,.030,"2f6fc4",.0,.012)
	cut_letters("検眼・修理",w*.5,2.97,FACE+.006,.225,.018,"2f6fc4",.0,.012)
	for x: float in [.12,w*.5-.05,w*.5+.05,w-.12]:
		for y: float in [Y0+.09,Y1-.09]:
			stud(Vector3(x,y,FACE+.004),.010,Color("8f8568"))
	# 간판에서 벽으로 늘어진 전선과 홈통
	pipe([Vector3(w-.10,TOP-.1,OUT+.06),Vector3(w-.10,4.4,OUT+.06),Vector3(w-.10,.05,OUT+.06)],.038,"857a66")
	for y: float in [6.3,5.0,2.1,.6]:
		clip(w-.10,y,OUT,.038,"6f6654")
	pipe([Vector3(.42,TOP,OUT+.03),Vector3(.50,5.6,OUT+.05),Vector3(.34,4.7,OUT+.04),Vector3(.30,4.24,OUT+.12)],.007,"24221f","plain",6)
	done("BoardSign_")
	soil([["drip",.8,6.8,OUT+.012,.9,1.6,.4],["drip",2.0,6.8,OUT+.012,1.1,1.4,.35],["drip",w-.3,6.6,OUT,.5,2.0,.5],["rust",.12,Y0+.1,FACE+.004,.2,.35,.5],["rust",w-.12,Y1-.1,FACE+.004,.16,.6,.45],
		["drip",w*.32,Y1-.03,FACE+.005,1.0,.55,.35],["drip",w*.74,Y1-.03,FACE+.005,.9,.7,.35],["rust",shut[0]+half,2.2,.155,.16,1.2,.5]])
	hem([["foot",.0,.28,.0,OUT,.45,.8],["foot",w-.28,w,.0,OUT,.45,.8],["foot",shut[0]+.05,shut[1]-.05,.0,.10,.45,.8]])
	var odds := HareShopDisplay.new(wall)
	odds.paper(Vector3(1.10,1.50,.112),Vector2(.34,.25),61,"eceae2",.62)
	odds.done("GlassesNotes")
	add_child(odds)
	block("本日休業",1.10,1.55,.120,.068,"8a2f28",2)
	close("Board2_")

# 남쪽 기모노 가게: 세로로 붙인 흰 타일, 굵은 갈색 테 창, 흰 세로살(N265 H135·H180)
func kimono_shop() -> void:
	const L := .30
	const R := 5.06
	const OUT := .14
	const TOP := 7.2
	const BELT := 3.56
	var shut := [1.0,4.84,-.03,2.62]
	var win := [2.13,3.75,3.92,5.28]
	begin(2527)
	ledge(L,R,TOP,1.6,.6)
	ledge(L,R,BELT-.10,.35,.45)
	shade(L,R,TOP,.8,.35)
	shade(L,R,BELT-.08,.25,.5)
	slim_tiles([L,R,-.03,BELT-.06],OUT,"d3cfc5",shut)
	# 셔터 옆면에도 같은 타일을 돌려 붙였다.
	reveal("tile",shut,OUT,.02,"b9b4a8")
	for x: float in [shut[0],shut[1]]:
		solid("steel",x,1.30,OUT-.01,.030,2.66,.05,"a9a598",.004)
	plaster("mortar",[L,R,BELT-.06,TOP],OUT-.02,"b0a58e",[win],.06)
	patch("old",Vector3(L,-.03,0),Vector3(0,0,OUT),Vector3(0,TOP+.03,0),Color("8d8370"),.5)
	patch("old",Vector3(R,-.03,OUT),Vector3(0,0,-OUT),Vector3(0,TOP+.03,0),Color("8d8370"),.5)
	# 왼쪽 옆집과의 틈을 막은 벽
	plaster("old",[-.12,L,-.03,TOP],.06,"6a645a")
	solid("tin",(L+R)*.5,TOP+.02,OUT*.5,R-L+.06,.05,OUT+.08,"6f685a",.006)
	done("KimonoWall_")
	for i in 2:
		roller(shut[0]+.05+i*1.92,1.82,.0,2.50,.060,["b9af9c","b4aa96"][i],"a19985",.008,.070,.40,.002)
	solid("steel",2.92,1.25,.105,.070,2.50,.060,"aba38f",.006)
	solid("steel",2.92,2.56,.105,3.80,.12,.12,"b1a996",.008)
	done("KimonoShutter_")
	# 창. 유리 뒤에 흰 커튼을 쳤다.
	patch("plain",Vector3(win[0],win[2],.030),Vector3(win[1]-win[0],0,0),Vector3(0,win[3]-win[2],0),Color("2e2a24"),.5)
	curtain(win[0]+.03,2.92,win[2]+.02,win[3]-.03,.050,"d8c8a2",.105,.012,.3)
	curtain(2.97,win[1]-.03,win[2]+.02,win[3]-.03,.050,"d3c39c",.105,.012,1.9)
	frame(2.94,4.60,.115,1.56,1.28,[.5],"4a3b30","bare",.044,[],false)
	# 앞으로 나온 굵은 갈색 테. 네 귀에 이음매가 있다.
	const RIM_TINT := "4a3329"
	for side: float in [-1.,1.]:
		solid("wood",2.94+side*.92,4.60,OUT+.07,.20,1.90,.30,RIM_TINT,.008)
		solid("wood",2.94,4.60+side*.85,OUT+.075,2.04,.20,.31,RIM_TINT,.008)
	# 양옆의 흰 세로살. 뒤벽에 그림자가 진다.
	for item: Array in [[1.22,1.36,3.60,5.56],[4.50,1.02,3.60,5.30]]:
		var count := roundi(item[1]/.068)
		for i in count+1:
			solid("steel",item[0]-item[1]*.5+item[1]*i/count,(item[2]+item[3])*.5,OUT+.085,.024,item[3]-item[2],.030,["c9c5b9","bfbaad","c4c0b3"][i%3],.003)
		for y: float in [item[2]+.25,item[3]-.25]:
			solid("steel",item[0],y,OUT+.055,item[1]+.03,.030,.025,"a9a496",.003)
	solid("wood",1.17,BELT,OUT+.10,1.66,.15,.32,RIM_TINT,.008)
	solid("wood",4.45,BELT-.24,OUT+.10,1.22,.15,.32,RIM_TINT,.008)
	solid("wood",3.90,BELT-.02,OUT+.08,.15,.50,.28,RIM_TINT,.008)
	done("KimonoUpper_")
	# 모서리에 내민 상자 간판
	solid("wood",.52,3.92,.66,.46,1.08,.92,"43332b",.014)
	solid("steel",.52,4.47,.66,.50,.035,.96,"2f2722",.006)
	pipe([Vector3(.52,4.50,.95),Vector3(.52,5.05,OUT)],.010,"2b2724","steel",6)
	# 둥근 문장
	arch(Vector3(4.50,4.58,OUT+.118),.235,.285,0.,360.,.040,"6f6a60","steel",32)
	arch(Vector3(4.50,4.58,OUT+.104),.0,.236,0.,360.,.026,"aaa598","steel",32)
	cut_letters("千",4.50,4.58,OUT+.130,.30,.022,"4a4641",.0,.03)
	cut_letters("千波",3.05,3.03,OUT+.012,.40,.024,"2f2b28",.0,.010)
	block("染めと織りのきもの",2.10,3.33,OUT+.012,.13,"2f2b28",2)
	flag("きもの\n千波",.52,3.90,.66,.235,.20,"d5cdb9",2)
	done("KimonoSign_")
	soil([["drip",1.0,TOP-.1,OUT-.02,1.2,1.5,.6],["drip",3.0,TOP-.1,OUT-.02,1.5,1.4,.5],["drip",4.5,TOP-.1,OUT-.02,1.0,1.6,.6],["crack",3.4,6.3,OUT-.02,1.0,.8,.6],
		["drip",.65,BELT-.10,OUT+.001,.5,.8,.4],["drip",4.6,BELT-.32,OUT+.001,.8,.6,.4],["rust",2.92,2.3,.14,.14,1.0,.4]])
	hem([["foot",L,.98,.0,OUT+.001,.40,.8],["foot",4.86,R,.0,OUT+.001,.40,.8],["foot",1.05,4.80,.0,.09,.38,.7]])

# 남쪽 헌책방: 검게 칠한 아래층, 흰 간판, 나무 격자창(N265 H135)
func black_shop(w: float) -> void:
	const OUT := .12
	const TOP := 6.70
	const HEAD := 2.86
	var door := w*.5+.35
	var hole := [door-.50,door+.50,-.03,2.42]
	var win := [w*.5-.95,w*.5+.95,4.58,5.38]
	begin(2529)
	ledge(0.,w,TOP,1.3,.45)
	ledge(win[0],win[1],win[2]-.04,.8,.5)
	shade(0.,w,TOP,.7,.3)
	shade(0.,w,HEAD,.4,.6)
	planks([0.,w,-.03,HEAD],OUT-.012,"37332f",[hole],.152)
	plaster("mortar",[0.,w,HEAD,TOP],OUT,"c6bda9",[win],.07)
	patch("old",Vector3(0,-.03,0),Vector3(0,0,OUT),Vector3(0,TOP+.03,0),Color("958b79"),.5)
	patch("old",Vector3(w,-.03,OUT),Vector3(0,0,-OUT),Vector3(0,TOP+.03,0),Color("958b79"),.5)
	done("BookWall_")
	# 문: 나무 틀에 큰 유리 한 장. 안쪽 책장은 book_carts()가 그린다.
	patch("plain",Vector3(hole[0],-.03,.050),Vector3(1.,0,0),Vector3(0,2.45,0),Color("17130f"),.4)
	for side: float in [-1.,1.]:
		solid("wood",door+side*.515,1.22,OUT+.005,.075,2.50,.10,"4a3a2d",.006)
		solid("wood",door+side*.405,1.18,.140,.085,2.34,.040,"5f4733",.005)
	solid("wood",door,2.45,OUT+.005,1.10,.075,.10,"4a3a2d",.006)
	solid("wood",door,2.30,.140,.90,.10,.040,"5f4733",.005)
	solid("wood",door,.16,.140,.90,.30,.040,"5f4733",.005)
	pane(door,1.28,.152,.73,1.90)
	solid("old",door,-.005,.17,1.12,.05,.26,"77705f",.008)
	done("BookDoor_")
	# 2층의 격자창
	patch("plain",Vector3(win[0],win[2],.050),Vector3(1.9,0,0),Vector3(0,.80,0),Color("2b2f2e"),.5)
	curtain(win[0]+.04,win[0]+.90,win[2]+.02,win[3]-.03,.060,"a59c86",.11,.010,.8)
	for side: float in [-1.,1.]:
		solid("wood",w*.5+side*.955,4.98,OUT+.012,.060,.92,.080,OAK,.006)
		solid("wood",w*.5,4.98+side*.425,OUT+.012,1.97,.060,.080,OAK,.006)
	for i in range(1,6):
		solid("wood",win[0]+1.9*i/6.,4.98,OUT-.005,.036 if i!=3 else .058,.80,.040,OAK,.004)
	solid("wood",w*.5,4.98,OUT-.005,1.90,.034,.036,OAK,.004)
	pane(w*.5,4.98,.095,1.88,.78)
	solid("wood",w*.5,4.52,OUT+.045,2.06,.030,.13,"745233",.005)
	done("BookWindow_")
	# 흰 칠을 한 널 간판. 널 이음매가 비치고 둘레의 칠이 벗겨졌다.
	const FACE := .27
	const Y0 := 2.86
	const Y1 := 4.30
	solid("wood",w*.5,(Y0+Y1)*.5,(OUT+FACE)*.5-.01,w-.06,Y1-Y0,FACE-OUT-.02,"8b8069",.010)
	for i in 4:
		var h := (Y1-Y0-.03)/4.
		solid("wood",w*.5,Y0+.015+(i+.5)*h,FACE-.004,w-.09,h-.0015,.018,["d6d1c3","cfcabb","d9d4c7","d2cdbe"][i],.003)
	for y: float in [Y0,Y1]:
		solid("steel",w*.5,y,FACE-.03,w-.02,.030,.11,"5c564b",.005)
	cut_letters("古書　灯火堂",w*.5,3.70,FACE+.004,minf(.42,(w-.4)/6.2),.018,"3a3029",.0,.012)
	paint("買取いたします",w*.5,3.12,FACE+.012,.19,"8a4636")
	# 간판을 비추는 갓등 둘
	for x: float in [w*.27,w*.73]:
		pipe([Vector3(x,Y1+.10,OUT),Vector3(x,Y1+.30,OUT+.16),Vector3(x,Y1+.24,OUT+.42)],.010,"2b2926","steel",6)
		solid("steel",x,Y1+.20,OUT+.44,.11,.075,.12,"34312d",.020,Basis(Vector3.RIGHT,-.5))
	pipe([Vector3(w-.09,TOP-.1,OUT+.05),Vector3(w-.09,Y1+.05,OUT+.05)],.034,"8f8672")
	done("BookSign_")
	soil([["drip",.6,TOP-.1,OUT,.9,1.2,.4],["drip",w*.5,TOP-.1,OUT,1.2,.9,.3],["drip",w-.5,TOP-.1,OUT,.8,1.4,.4],["drip",win[0]+.1,4.5,OUT,.4,.35,.5],["drip",win[1]-.1,4.5,OUT,.4,.35,.5],
		["drip",w*.3,Y1-.02,FACE+.006,1.0,.6,.4],["drip",w*.8,Y1-.02,FACE+.006,.8,.8,.4],["stain",w*.2,Y0+.2,FACE+.006,.4,.3,.3]])
	hem([["foot",.0,hole[0],.0,OUT-.004,.40,.8],["foot",hole[1],w,.0,OUT-.004,.40,.8]])
	book_carts(w)
	close("Black_")

# 문 양옆에 내놓은 헌책 수레와 벽의 책장. 문은 가리지 않는다.
func book_carts(w: float) -> void:
	var goods := HareShopDisplay.new(wall)
	var door := w*.5+.35
	var left := door-.66
	# 왼쪽 벽에 붙인 네 단 책장
	var mid := (left+.08)*.5
	var wide := left-.10
	for x: float in [mid-wide*.5,mid+wide*.5]:
		goods.box(Vector3(x,.93,.24),Vector3(.03,1.74,.24),"7a5636")
	goods.box(Vector3(mid,.93,.125),Vector3(wide,1.74,.012),"54381f")
	for i in 5:
		goods.box(Vector3(mid,.10+i*.42,.24),Vector3(wide,.026,.25),"8a6440")
		if i<4:
			goods.books(Vector3(mid-wide*.5+.03,.114+i*.42,.245),wide-.06-.10*(i%2),.31,11+i)
	b(mid,.03,.24,wide,.06,.22,"4a3220")
	# 문 오른쪽 백 엔 수레
	var right := door+.66
	var span_x := w-.04-right
	if span_x>.34:
		var c := right+span_x*.5
		HareStreetProps.attach(self,[["book_cart",wall*HareStreetProps.spot(Vector3(c,.0,.31),Vector3(minf(1.,span_x*.94/.70),1.,1.))]])
		stand([Vector3(c,0,.34)])
	# 문에 건 영업 패와 손잡이, 유리 안쪽에 비치는 책장
	for i in 3:
		var y := .42+i*.36
		goods.box(Vector3(door,y,.133),Vector3(.68,.016,.004),"3c2c1e")
		goods.books(Vector3(door-.33,y+.008,.139),.66,.25,51+i,.010)
	goods.box(Vector3(door-.40,1.02,.15),Vector3(.022,.34,.03),"b59a5a")
	goods.paper(Vector3(door,1.52,.152),Vector2(.26,.13),6,"efe6cc",1.2)
	block("営業中",door,1.52,.164,.075,"3a2f28",3)
	goods.done("BookCarts")
	add_child(goods)
	stand([Vector3(mid,0,.22)])
