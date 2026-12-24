extends "res://world/districts/east/EastFront.gd"
## 참배길 건널목 건너 큰길 남쪽의 건물 셋과 점자 블록, 선로 건너 석축. N182·N186·N187·N190 사진에서 읽었다.
## 설계 사무소(汐見建築設計室)는 흰 타일을 한 장씩 붙인 3층, 신문 보급소(あさなぎ新聞店)는 골판을 댄 3층에 옥탑이 얹힌 집이다.
## 칸 나눔과 높이는 N182의 수평 사진을 벽면에 펴서 쟀다(눈높이 1.9 m). 상호와 차고 안 살림은 지어냈다.
const OWN := {
	"skin_cream": [3,0.,"p_lithin",2.2],
	"skin_siding": [7,0.],
	"skin_paint": [3,0.,"p_plaster_smooth",2.4],
	"skin_floor": [3,0.,"p_conc_broom",2.4],
	"skin_mortar": [3,0.,"p_mortar_old",2.4],
	"skin_stone": [3,0.,"p_stone_grain",1.1],
	"skin_mud": [3,0.,"p_mortar_spray",1.6],
}
const TILE := "d6d3ca"
const CREAM := "cdc19d"
const SIDING := "d2bf9f"
const BRONZE := "4d463f"
const INNER := "2c2924"
const DEEP := 6.2
const RIB := .225
const LETTER_GREEN := "3f9a4f"

func recipe(skin: String) -> Array:
	return OWN[skin] if OWN.has(skin) else super.recipe(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1820
	office()
	news_block()
	dark_house()
	abacus_side()
	lot_floor()
	touch_tiles()
	bank_wall()
	wall = Transform3D.IDENTITY
	finish_coats()

# 앞벽 좌표에서 옆벽 좌표로 돌린다. west면 오른쪽(+x) 끝의 벽을, 아니면 왼쪽 끝의 벽을 바깥에서 본다.
func turn_side(x: float,deep: float,west: bool) -> Transform3D:
	var keep := wall
	ledges.clear()
	shades.clear()
	if west:
		wall = keep*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(x,0,0))
	else:
		wall = keep*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(x,0,-deep))
	return keep

func turn_back(keep: Transform3D) -> void:
	wall = keep
	ledges.clear()
	shades.clear()

# 세로 골을 얕게 낸 외벽 판. 창 구멍 안쪽은 칠한 면이다.
func siding(area: Array,z: float,tint: String,holes := [],depth := .0) -> void:
	for c: Array in open_columns(area,holes):
		patch("skin_siding",Vector3(c[0],c[2],z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(tint),.3,RIB)
	if depth>0.:
		for hole: Array in holes:
			reveal("skin_paint",hole,z,z-depth,tint)

# 눕힌 면. 위를 보거나 아래를 본다.
func flat_top(skin: String,x0: float,x1: float,y: float,z0: float,z1: float,tint: String,up := true) -> void:
	if up:
		patch(skin,Vector3(x0,y,z1),Vector3(x1-x0,0,0),Vector3(0,0,z0-z1),Color(tint),.5)
	else:
		patch(skin,Vector3(x0,y,z0),Vector3(x1-x0,0,0),Vector3(0,0,z1-z0),Color(tint),.5)

# --- 설계 사무소 ----------------------------------------------------------

# 큰 타일을 줄눈을 두고 한 장씩 붙인다. 장마다 색과 나온 정도가 조금씩 다르다.
func tiles(x0: float,x1: float,y0: float,y1: float,cols: int,lines: int) -> void:
	patch("mortar",Vector3(x0,y0,-.004),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color("857f72"),.5)
	var w := (x1-x0)/cols
	var h := (y1-y0)/lines
	for i in cols:
		for j in lines:
			var tone := 1.+.055*(dice.randf()-.5)
			var hue := Color(TILE)
			hue = Color(hue.r*tone,hue.g*tone,hue.b*tone*(1.+.02*(dice.randf()-.5)))
			solid("tile",x0+(i+.5)*w,y0+(j+.5)*h,.004+.003*dice.randf(),w-.024,h-.024,.026,hue.to_html(false),.007)

func office() -> void:
	const LIFT := 2.57
	const HIGH := 10.3
	const ROWS := [[2.57,4.53,3],[6.0,8.05,3],[9.55,10.18,1]]
	var w := face({"poly":[[316.8,116.2],[325.8,120.3]]},0,4.30)
	low()
	ledges.clear()
	shades.clear()
	for row: Array in ROWS:
		ledge(0,w,row[1],1.3,.62)
	for row: Array in ROWS:
		tiles(0,w,row[0],row[1],17,row[2])
	ribbon(w,4.53,6.0,true)
	ribbon(w,8.05,9.55,false)
	# 앞으로 조금 내민 지붕 쇠 갓
	solid("steel",w*.5,HIGH-.05,-DEEP*.5+.10,w+.26,.10,DEEP+.42,"8b877c",.012)
	solid("steel",w*.5,HIGH-.13,.17,w+.22,.07,.10,"79756b",.008)
	flat_top("skin_floor",0,w,HIGH+.004,-DEEP,.2,"8a867b")
	# 서쪽 옆벽: 크림색 뿜칠에 모퉁이까지 돌아온 창 띠
	var keep := turn_side(w,DEEP,true)
	for row: Array in ROWS:
		ledge(0,DEEP,row[1],2.2,.60)
	var holes := [[.0,.95,4.53,6.0],[.0,.95,8.05,9.55],[3.6,4.7,7.6,8.6]]
	plaster("skin_cream",[0,DEEP,-.3,HIGH-.1],.0,CREAM,holes,.08)
	for hole: Array in holes:
		var tall: float = hole[3]-hole[2]
		patch("plain",Vector3(hole[0],hole[2],-.075),Vector3(hole[1]-hole[0],0,0),Vector3(0,tall,0),Color("343b3e"),.6)
		frame((hole[0]+hole[1])*.5,(hole[2]+hole[3])*.5,-.03,hole[1]-hole[0]-.07,tall-.07,[.5] if hole[0]>1. else [],BRONZE,"steel",.045,[],hole[0]>1.)
	pipe([Vector3(2.9,HIGH-.2,.07),Vector3(2.9,.32,.07),Vector3(2.9,.10,.20)],.045,"aaa189")
	for y: float in [1.2,3.1,5.0,6.9,8.8]:
		clip(2.9,y,.03,.045,"8f8872")
	turn_back(keep)
	keep = turn_side(0,DEEP,false)
	ledge(0,DEEP,HIGH-.1,3.,.6)
	plaster("skin_cream",[0,DEEP,-.3,HIGH-.1],.0,CREAM)
	turn_back(keep)
	patch("skin_cream",Vector3(w,-.3,-DEEP),Vector3(-w,0,0),Vector3(0,HIGH+.2,0),Color(CREAM),.8)
	garage(w,LIFT)
	garage_odds(w,DEEP,LIFT)
	# 모퉁이 기둥에 붙은 굵은 빗물관
	pipe([Vector3(w+.02,LIFT+.62,.08),Vector3(w+.02,.0,.08)],.060,"bdb8aa","steel",14)
	HareWeatherSound.spout(self,wall*Vector3(w+.02,.1,.15))
	solid("steel",w+.02,LIFT+.66,.07,.20,.16,.18,"b3ae9f",.010)
	for y: float in [.5,1.7]:
		solid("steel",w+.02,y,.05,.17,.03,.15,"8d897d",.003)
	for x: float in [.16,4.35,8.42,8.7,9.1,9.5,9.85,10.3,10.8]:
		feet.append(wall*Vector3(x,0,-.02))
	for i in 17:
		feet.append(wall*Vector3(.2+i*.53,0,-1.5))
	done("TileOffice_")

# 폭 전체를 가로지르는 창 띠. 굵은 청동색 기둥 사이에 두 짝씩 다섯 칸, 왼쪽 끝에 좁은 창 하나.
func ribbon(w: float,low_y: float,high_y: float,signs: bool) -> void:
	var h := high_y-low_y
	var y := (low_y+high_y)*.5
	patch("plain",Vector3(0,low_y,-.16),Vector3(w,0,0),Vector3(0,h,0),Color("30373a"),.8)
	flat_top("steel",0,w,low_y+.02,-.16,.02,"6b655c")
	for edge_y: float in [low_y+.03,high_y-.03]:
		solid("steel",w*.5,edge_y,.012,w+.02,.075,.075,BRONZE,.006)
	solid("steel",w*.5,low_y-.015,.045,w+.03,.022,.10,"6a635a",.004)
	var stops := [.04,.46]
	for i in 5:
		stops.append(.46+(w-.30-.46)*(i+1)/5.)
	stops.append(w-.03)
	for x: float in stops:
		solid("steel",x,y,.012,.085,h-.10,.080,BRONZE,.006)
	for i in stops.size()-1:
		var a: float = stops[i]+.045
		var c: float = stops[i+1]-.045
		if i==0 or i==6:
			frame((a+c)*.5,y,-.035,c-a-.05,h-.19,[],"5e564d","steel",.03,[],false)
			patch("plain",Vector3(a,low_y,-.09),Vector3(c-a,0,0),Vector3(0,h,0),Color("6d7a7c") if i==0 else Color("6f6d66"),.6)
			continue
		frame((a+c)*.5,y,-.035,c-a-.05,h-.19,[.5],"5e564d","steel",.038,[],false)
		if signs:
			posters(i-1,a+.03,c-.03,low_y+.10,high_y-.10)
		elif i<5:
			# 젖빛 천 가리개. 칸마다 내린 길이가 다르다.
			for k in 2:
				var x0 := lerpf(a,c,k*.5)+.03
				var x1 := lerpf(a,c,(k+1)*.5)-.03
				var bottom := low_y+.09+(h*.30 if (i*3+k)%5==0 else 0.)
				patch("cloth",Vector3(x0,bottom,-.075),Vector3(x1-x0,0,0),Vector3(0,high_y-.08-bottom,0),Color("8c9a99").darkened(.06*dice.randf()),.4,dice.randf())
				solid("plain",(x0+x1)*.5,bottom,-.070,x1-x0,.022,.014,"7d8784",.003)
		else:
			patch("plain",Vector3(a,low_y+.08,-.10),Vector3(c-a,0,0),Vector3(0,h*.42,0),Color("4c4f50"),.5)

# 유리 안쪽에 붙인 알림 필름. 큰 글자 두 줄과 작은 안내, 끝 칸은 집 도면 그림이다.
func posters(unit: int,x0: float,x1: float,y0: float,y1: float) -> void:
	const UPPER := "汐見建築設計室"
	const LOWER := "一級建築士"
	var h := y1-y0
	for k in 2:
		var a := lerpf(x0,x1,k*.5)+(.02 if k else .0)
		var c := lerpf(x0,x1,(k+1)*.5)-(.0 if k else .02)
		var m := (a+c)*.5
		var slot := unit*2+k
		patch("plain",Vector3(a,y0,-.078),Vector3(c-a,0,0),Vector3(0,h,0),Color("bfd3c4") if unit<4 else Color("c9d0d2"),.5)
		if slot==0:
			disc(wall*Vector3(m,y0+h*.60,-.072),.27,.006,LETTER_GREEN)
			get_child(-1).basis = wall.basis*Basis(Vector3.RIGHT,PI*.5)
			solid("plain",m,y0+h*.56,-.066,.24,.20,.004,"dfe8dc",.001)
			for side: float in [-1.,1.]:
				solid("plain",m+side*.085,y0+h*.70,-.066,.21,.035,.004,"dfe8dc",.001,Basis(Vector3.BACK,-side*.62))
			block("しおみ設計",m,y0+h*.16,-.064,.085,"3a6a48",3)
		elif slot<8:
			block(UPPER[slot-1],m,y0+h*.72,-.064,.52,LETTER_GREEN,9)
			if slot<=5:
				block(LOWER[slot-1],m,y0+h*.27,-.064,.50,LETTER_GREEN,9)
			else:
				block(["新築・改修","図面・相談"][slot-6],m,y0+h*.36,-.064,.135,"c0533a",4)
				for i in 2:
					block([["住まい・店舗・倉庫","古い家の手直し"],["お見積り無料","土曜も開いています"]][slot-6][i],m,y0+h*(.21-i*.10),-.064,.066,"41525c",2)
		elif k==0:
			# 집 한 채의 겨냥도
			for item: Array in [[.0,.42,.60,.38,"9fb4c2"],[.10,.36,.12,.24,"5e7c91"],[-.14,.46,.16,.14,"e4eaec"]]:
				solid("plain",m+item[0],y0+h*item[1],-.070+.003*absf(item[0]),item[2],item[3],.004,item[4],.001)
			for side: float in [-1.,1.]:
				solid("plain",m+side*.17,y0+h*.66,-.066,.42,.05,.004,"5e7c91",.001,Basis(Vector3.BACK,-side*.46))
		else:
			block("耐震\n診断",m,y0+h*.62,-.064,.27,"4a6f8c",6)
			block("ご予約はお電話で",m,y0+h*.20,-.064,.075,"41525c",2)

func garage(w: float,lift: float) -> void:
	# 안벽과 천장, 물 빠지게 살짝 거친 바닥
	patch("skin_mortar",Vector3(0,-.1,-DEEP+.16),Vector3(w,0,0),Vector3(0,lift+.1,0),Color("1d1a17"),.4)
	flat_top("skin_mortar",0,w,lift-.01,-DEEP,-.12,INNER,false)
	flat_top("skin_floor",0,w,.06,-1.3,.28,"817d73")
	for i in 4:
		flat_top("skin_floor",0,w,.06,-1.3-(DEEP-1.3)*(i+1)/4.,-1.3-(DEEP-1.3)*i/4.,Color("817d73").darkened(.18+.13*i).to_html(false))
	sill(0,w+.30,.0,.58,.88)
	solid("skin_floor",w+.31,-.13,.45,.10,.36,.90,"7d786c",.02)
	for x: float in [1.45,2.9,5.9,7.4]:
		solid("skin_mortar",x,lift-.10,-DEEP*.5-.1,.16,.18,DEEP-.4,"544f47",.01)
	shade(0,w,lift,.8,.35)
	for item: Array in [[.0,.20],[w-.14,w]]:
		var inner: float = item[1] if item[0]<1. else item[0]
		var out := 1. if item[0]<1. else -1.
		patch("skin_mortar",Vector3(inner,-.1,-.1 if out>0. else -DEEP),Vector3(0,0,-DEEP+.1 if out>0. else DEEP-.1),Vector3(0,lift+.1,0),Color("37332d"),.4)
	shades.clear()
	# 앞 기둥. 왼쪽 기둥 모서리에는 붉은 쇠 앵글을 댔다.
	ledge(0,w,lift,1.2,.6)
	for item: Array in [[.15,.32],[4.35,.36]]:
		solid("skin_paint",item[0],lift*.5-.05,-.14,item[1],lift+.1,.32,"b3aea1",.014)
	solid("steel",.325,lift*.5,.025,.035,lift-.02,.05,"a5442f",.004)
	solid("steel",.325,lift-.03,.0,.05,.05,.10,"a5442f",.004)
	solid("skin_paint",w*.5,lift-.06,-.14,w-.02,.10,.28,"a7a295",.01)
	# 가운데 칸막이는 세로 널
	for side: float in [-1.,1.]:
		var x := 4.35+side*.06
		var count := 34
		for i in count:
			var z := -.34-(DEEP-.6)*(i+.5)/count
			solid("wood",x,lift*.5,z,.022,lift-.05,(DEEP-.6)/count-.008,["3a2f28","332822","41352c"][(i*5)%3],.003)
	# 문가: 흰 쇠기둥, 살을 댄 갈색 문, 옆의 흰 벽과 우편함
	solid("steel",8.42,lift*.5,.0,.11,lift,.12,"cbc8be",.008)
	solid("skin_paint",9.56,lift*.5-.02,-.09,.64,lift+.04,.20,"b9b4a6",.01)
	solid("wood",8.86,lift*.5,-.045,.76,lift-.04,.05,"3d2c23",.004)
	for i in 24:
		solid("wood",8.86,.12+i*.100,-.012,.72,.074,.022,["4a3529","432f24","513a2d"][(i*7)%3],.005)
	solid("steel",8.86,lift-.03,.0,.80,.06,.12,"77736a",.004)
	solid("steel",8.86,.045,.02,.80,.05,.16,"8b8a82",.004)
	solid("steel",9.62,1.42,.035,.27,.36,.05,"cfccc2",.008)
	solid("bare",9.62,1.53,.063,.19,.030,.006,"44443f",.001)
	# 처마 밑 작은 문패와 알림등
	solid("plain",8.95,lift+.25,.022,.95,.20,.02,"c4c0b4",.004)
	block("汐見建築設計室",8.95,lift+.25,.036,.115,"4d4a44",3)
	solid("steel",8.86,lift+.05,.06,.16,.05,.14,"4b4c4a",.006)

# 설계 사무소 차고의 살림(추정): 벽 선반과 도면통, 소화기, 타이어, 천장 등과 전선관, 바닥 선
func garage_odds(w: float,deep: float,lift: float) -> void:
	var odds := HareHouseOdds.new(wall)
	var back := -deep+.17
	# 두 칸의 천장 등과 전선관
	for x: float in [2.2,7.0]:
		for z: float in [-1.5,-4.2]:
			odds.box(Vector3(x,lift-.115,z),Vector3(1.25,.05,.16),"494946")
			odds.rod(Vector3(x-.58,lift-.155,z),Vector3(x+.58,lift-.155,z),.018,.018,"52524e",8)
		odds.rod(Vector3(x,lift-.10,-.4),Vector3(x,lift-.10,back),.014,.014,"393834",6)
	# 뒷벽 선반: 상자, 공구함, 세워 둔 도면통
	for item: Array in [[.35,1.05],[4.55,1.15],[8.45,1.20]]:
		for k in 3:
			odds.box(Vector3(item[0]+item[1]*.5,.35+k*.62,back+.21),Vector3(item[1],.03,.40),"303230")
		for x: float in [.02,item[1]-.02]:
			for z: float in [.03,.39]:
				odds.box(Vector3(item[0]+x,.90,back+z),Vector3(.035,1.80,.035),"252726")
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for start: float in [.40,4.60,8.50]:
		for k in 3:
			var x := start
			while x<start+.82:
				var wide := rng.randf_range(.18,.34)
				var high := rng.randf_range(.16,.38)
				var tint: String = ["3b2e1e","382b1b","44423c","1a252d","2e1913","20241b"][rng.randi()%6]
				odds.box(Vector3(x+wide*.5,.37+k*.62+high*.5,back+.20),Vector3(wide,high,.30),tint)
				odds.box(Vector3(x+wide*.5,.37+k*.62+high*.55,back+.353),Vector3(wide*.45,high*.28,.004),"4d4b46")
				x += wide+rng.randf_range(.02,.07)
	for i in 5:
		odds.rod(Vector3(5.85+i*.10,.06,back+.22),Vector3(5.82+i*.11,1.0+.12*(i%3),back+.06),.038,.038,["494741","15191b","444037","2e140f","494741"][i],10)
	# 가운데 벽: 소화기와 표지, 감아 건 호스
	for side: float in [-1.,1.]:
		var x := 4.35+side*.16
		odds.rod(Vector3(x,.12,-1.35),Vector3(x,.52,-1.35),.075,.075,"b5362c",12)
		odds.rod(Vector3(x,.52,-1.35),Vector3(x,.60,-1.35),.055,.022,"b5362c",10)
		odds.box(Vector3(x,.62,-1.33),Vector3(.03,.03,.13),"2f3032")
		odds.box(Vector3(4.35+side*.076,1.35,-1.35),Vector3(.006,.34,.12),"c23b30")
		odds.box(Vector3(4.35+side*.080,1.35,-1.35),Vector3(.006,.28,.03),"efece2")
		# 차가 긁은 자국과 모서리의 노랑 검정 띠
		for k in 6:
			odds.box(Vector3(4.35+side*.176,.30+k*.14,.0),Vector3(.006,.14,.30),("d0a63a" if k%2 else "33322e"))
	# 동쪽 벽: 타이어 넷과 빗자루, 배전함
	for k in 4:
		odds.rod(Vector3(.56,.07+k*.19,-3.05),Vector3(.56,.24+k*.19,-3.05),.30,.30,"2b2c2d",16)
		odds.rod(Vector3(.56,.235+k*.19,-3.05),Vector3(.56,.245+k*.19,-3.05),.17,.17,"77797a",12)
	odds.rod(Vector3(.30,.10,-2.30),Vector3(.23,1.45,-2.36),.013,.013,"b08a5a",6)
	odds.box(Vector3(.31,.12,-2.30),Vector3(.10,.20,.32),"8d7a4a")
	odds.box(Vector3(.25,1.62,-1.30),Vector3(.10,.52,.38),"b9b8ae")
	odds.box(Vector3(.305,1.62,-1.30),Vector3(.006,.46,.32),"c9c8be")
	odds.rod(Vector3(.23,1.88,-1.30),Vector3(.23,lift-.12,-1.30),.014,.014,"a9a59a",6)
	# 바닥의 칸 선, 바퀴 막이, 기름 자국
	for x: float in [.85,3.45,5.35,8.05]:
		odds.box(Vector3(x,.066,-3.3),Vector3(.07,.006,4.2),"c9c7bc")
	for x: float in [2.0,6.6]:
		for s: float in [-.45,.45]:
			odds.box(Vector3(x+s,.11,-5.35),Vector3(.55,.10,.14),"a9a59a")
	# 갈색 문의 손잡이와 문패, 우편함 글자
	odds.rod(Vector3(8.58,1.05,.045),Vector3(8.58,1.05,.09),.016,.016,"c4c2b8",8)
	odds.box(Vector3(8.86,1.62,.018),Vector3(.44,.15,.012),"d9d4c6")
	odds.box(Vector3(9.70,1.68,.040),Vector3(.15,.022,.006),"4a4a46")
	odds.box(Vector3(9.70,1.44,.040),Vector3(.022,.05,.010),"6a6a64")
	odds.done("GarageOdds")
	add_child(odds)
	block("汐見設計",8.86,1.62,.030,.085,"3a3733",3)

# 옛 집 밑돌을 덮는 앞 턱과 보도로 내려가는 짧은 시멘트 비탈
func sill(x0: float,x1: float,z0: float,z1: float,z2: float) -> void:
	solid("skin_floor",(x0+x1)*.5,-.12,(z0+z1)*.5,x1-x0+.02,.36,z1-z0,"7d786c",.012)
	var count := ceili((x1-x0)/.45)
	var low_at := func(x: float) -> Vector3:
		var p := wall*Vector3(x,0,z2)
		var y: float = ground.call(Vector2(p.x,p.z))
		return Vector3(x,(y if is_finite(y) else wall.origin.y-.1)+.012-wall.origin.y,z2+.03*sin(x*2.7))
	for i in count:
		var a := lerpf(x0,x1,float(i)/count)
		var c := lerpf(x0,x1,float(i+1)/count)
		var p: Vector3 = low_at.call(a)
		var q: Vector3 = low_at.call(c)
		quad("skin_floor",[p,q,Vector3(c,.052,z1-.004),Vector3(a,.052,z1-.004)],[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],
			[Vector2(a,.3),Vector2(c,.3),Vector2(c,0),Vector2(a,0)],Color("6d695f"))

# --- 신문 보급소 ----------------------------------------------------------

func news_block() -> void:
	const TOP := 9.5
	const PEAK := 12.15
	const STEP := 5.04
	const BACK := 5.7
	var w := face({"poly":[[326.05,120.3],[333.25,123.65]]},0,4.36)
	low()
	# 위층이 기둥보다 앞으로 조금 나온다.
	wall.origin += wall.basis.z*.24
	ledges.clear()
	shades.clear()
	var holes := [[.26,1.76,3.98,5.46],[1.84,3.34,3.98,5.46],[4.05,5.88,3.70,5.46],[1.82,3.52,6.94,8.58],[4.12,5.98,6.92,8.60],[.70,1.24,7.38,8.06]]
	var upper := [[1.78,3.56,9.64,11.00],[1.84,2.36,11.12,11.70],[2.98,3.50,11.12,11.70]]
	for hole: Array in holes+upper:
		ledge(hole[0]-.05,hole[1]+.05,hole[2]-.05,1.1,.50)
	ledge(STEP,w,TOP,1.8,.50)
	ledge(0,STEP,PEAK,1.8,.50)
	siding([0,w,3.28,TOP],.0,SIDING,holes,.06)
	siding([0,6.45,2.80,3.28],.0,SIDING)
	siding([0,STEP,TOP,PEAK],.0,SIDING,upper,.06)
	# 층마다 두른 이음띠
	for y: float in [6.22,9.50]:
		solid("steel",(w if y<9. else STEP)*.5,y,.006,(w if y<9. else STEP),.035,.018,"b3a182",.004)
	# 창
	for hole: Array in holes+upper:
		var broad: float = hole[1]-hole[0]
		silver_window(hole[0],hole[1],hole[2],hole[3])
	# 3층 큰 창의 꽃 받침 난간
	for z: float in [.10,.34]:
		for y: float in [6.80,7.24]:
			bar(Vector3(4.22,y,z),Vector3(5.92,y,z),.026,"8b8578")
	for i in 15:
		solid("steel",4.26+i*.116,7.02,.34,.016,.44,.016,"8b8578",.003)
	for x: float in [4.22,5.92]:
		for y: float in [6.80,7.24]:
			bar(Vector3(x,y,.0),Vector3(x,y,.34),.026,"8b8578")
	for i in 5:
		bar(Vector3(4.24,6.79,.10+i*.06),Vector3(5.90,6.79,.10+i*.06),.014,"8b8578")
	# 벽등 둘. 비스듬히 내린 상자 갓이다.
	for p: Vector2 in [Vector2(.80,8.30),Vector2(6.70,8.62)]:
		solid("steel",p.x,p.y,.03,.14,.16,.06,"55544f",.006)
		solid("steel",p.x,p.y+.05,.22,.24,.13,.36,"35373a",.012,Basis(Vector3.RIGHT,.22))
		solid("plain",p.x,p.y-.03,.24,.19,.012,.28,"b9b7a6",.003,Basis(Vector3.RIGHT,.22))
	# 갓
	solid("steel",(STEP+w)*.5,TOP+.03,-.10,w-STEP+.06,.07,.30,"857a69",.010)
	solid("steel",STEP*.5,PEAK+.03,-BACK*.5,STEP+.12,.08,BACK+.22,"6f675b",.012)
	# 옥상 바닥과 난간벽 안쪽
	flat_top("skin_floor",STEP,w,TOP-.55,-BACK,-.10,"77736a")
	patch("skin_mortar",Vector3(w,TOP-.55,-.2),Vector3(STEP-w,0,0),Vector3(0,.55,0),Color("8d877a"),.4)
	# 옥탑의 서쪽 옆벽
	var keep := turn_side(STEP,BACK,true)
	ledge(0,BACK,PEAK,2.6,.7)
	siding([0,BACK,TOP-.6,PEAK],.0,SIDING,[[2.2,3.1,10.6,11.5]],.10)
	sash(2.2,3.1,10.6,11.5,-.055,2,"d0ccc0","31393c",.045)
	turn_back(keep)
	# 큰 두 옆벽과 뒷벽
	keep = turn_side(w,BACK,true)
	ledge(0,BACK,TOP,3.,.75)
	siding([0,BACK,-.3,TOP],.0,"d6c4a1")
	solid("steel",BACK*.5,TOP+.03,-.10,BACK,.07,.30,"857a69",.010)
	turn_back(keep)
	keep = turn_side(0,BACK,false)
	ledge(0,BACK,PEAK,3.,.75)
	siding([0,BACK,-.3,PEAK],.0,SIDING,[[1.5,2.6,7.1,8.3],[1.5,2.6,4.1,5.3]],.10)
	for y: float in [4.1,7.1]:
		sash(1.5,2.6,y,y+1.2,-.055,2,"d0ccc0","31393c",.045)
	pipe([Vector3(BACK-.25,PEAK-.1,.06),Vector3(BACK-.25,.1,.06)],.04,"a79a84")
	for i in 6:
		clip(BACK-.25,1.+i*2.,.02,.04,"8c8270")
	turn_back(keep)
	patch("skin_siding",Vector3(w,0,-BACK),Vector3(-w,0,0),Vector3(0,TOP,0),Color(SIDING),.6,RIB)
	patch("skin_siding",Vector3(STEP,TOP,-BACK),Vector3(-STEP,0,0),Vector3(0,PEAK-TOP,0),Color(SIDING),.6,RIB)
	news_ground(w,BACK)
	news_odds(6.40,BACK)
	block_flag(-.02,3.55)
	# 옛 자리(기둥 앞선)대로 길을 막는다.
	for i in 23:
		feet.append(wall*Vector3(w*i/22.,0,-.29))
	done("NewsBlock_")

# 은색 알루미늄 창. 하늘이 비친 유리 뒤로 흰 커튼이 비친다.
func silver_window(x0: float,x1: float,y0: float,y1: float) -> void:
	const SILVER := "d3d6d6"
	var w := x1-x0
	var h := y1-y0
	var pair := w>1.
	patch("plain",Vector3(x0,y0,-.056),Vector3(w,0,0),Vector3(0,h,0),Color("5d7580"),.5)
	if pair:
		for k in 2:
			var a := x0+w*k*.5+.03
			var c := a+w*.5-.06
			var gap_at := dice.randf_range(.0,.22)*w*.5
			curtain(a+(gap_at if k else 0.),c-(0. if k else gap_at),y0+.03,y1-.03,-.046,["a9bac0","9fb2ba","b3bfc0"][dice.randi()%3],.09,.004,dice.randf()*TAU)
	frame(x0+w*.5,y0+h*.5,-.018,w-.05,h-.05,[.5] if pair else [],SILVER,"steel",.050,[.36] if pair else [],false)
	# 벽보다 도드라진 바깥 틀과 창턱
	for side: float in [0.,1.]:
		solid("steel",lerpf(x0,x1,side),y0+h*.5,.010,.055,h+.10,.040,SILVER,.005)
	solid("steel",x0+w*.5,y1+.02,.014,w+.12,.055,.050,SILVER,.005)
	solid("steel",x0+w*.5,y0-.03,.035,w+.14,.045,.110,SILVER,.006)

# 1층: 셔터를 내린 가게, 뚫린 차고, 뒤로 빠지는 통로
func news_ground(w: float,back: float) -> void:
	const BAY := 2.80
	const HALL := 3.28
	flat_top("skin_mortar",0,6.45,BAY,-back,.0,INNER,false)
	flat_top("skin_mortar",6.25,w,HALL,-back,.0,INNER,false)
	flat_top("skin_floor",0,w,.06,-back,.02,"817d73")
	sill(0,w,-.05,.32,.64)
	patch("skin_mortar",Vector3(0,-.1,-back+.06),Vector3(w,0,0),Vector3(0,HALL+.1,0),Color("1d1a17"),.4)
	# 통로 위로 드러난 들보 옆면
	patch("skin_siding",Vector3(6.45,BAY,.0),Vector3(0,0,-back),Vector3(0,HALL-BAY,0),Color(SIDING).darkened(.12),.6,RIB)
	ledge(0,6.45,BAY,1.3,.6)
	for item: Array in [[.13,.26],[3.68,.40],[6.26,.38]]:
		solid("skin_paint",item[0],BAY*.5-.05,-.24,item[1],BAY+.1,.40,"c3b294",.014)
	solid("skin_paint",w-.09,HALL*.5-.05,-.24,.18,HALL+.1,.40,"c3b294",.014)
	# 칸막이벽
	for x: float in [3.68,6.32]:
		for side: float in [-1.,1.]:
			patch("skin_mortar",Vector3(x+side*.07,-.1,-.42 if side>0. else -back),Vector3(0,0,(-back+.42) if side>0. else (back-.42)),Vector3(0,(BAY if x<5. else HALL)+.1,0),Color("433d34"),.4)
	patch("skin_mortar",Vector3(w-.05,-.1,-back),Vector3(0,0,back),Vector3(0,HALL+.1,0),Color("433d34"),.4)
	ledges.clear()
	ledge(.3,3.45,2.42,1.1,.6)
	roller(.30,3.14,.07,2.42,-.14,"a9aca6","77756b",.007,.083,.62)
	solid("steel",1.87,2.57,-.12,3.16,.28,.20,"9f9c90",.010)
	# 셔터 위 간판. 얕은 상자에 테를 둘렀다.
	board_sign(1.74,3.23,.10,3.46,.62,.16,"d5d8d6","6f7374")
	block("あさなぎ新聞店",1.74,3.33,.192,.31,"2f4f86",6)
	block("朝刊・夕刊  配達いたします",1.74,3.05,.192,.105,"4a4f55",3)
	for x: float in [.30,3.18]:
		solid("plain",x,3.24,.186,.17,.34,.012,"2f4f86",.003)
		solid("plain",x,3.24,.194,.09,.20,.006,"d5d8d6",.001)
	for x: float in [.5,2.98]:
		bar(Vector3(x,3.58,.0),Vector3(x,3.52,.10),.03,"6f7374")
	# 통로 안: 가스계량기와 관, 안쪽 쪽문
	for i in 2:
		solid("steel",w-.16,1.35,-1.1-i*.55,.20,.30,.26,"9c9d94",.018)
		solid("plain",w-.265,1.39,-1.1-i*.55,.012,.10,.14,"3c4144",.002)
		pipe([Vector3(w-.14,1.48,-1.03-i*.55),Vector3(w-.14,2.6,-1.03-i*.55),Vector3(w-.14,2.6,-3.6)],.014,"b5ae98")
		pipe([Vector3(w-.14,1.48,-1.17-i*.55),Vector3(w-.14,1.7,-1.17-i*.55),Vector3(w-.14,.08,-1.24-i*.55)],.014,"b5ae98")
	solid("wood",7.1,1.06,-back+.10,.84,2.0,.05,"5a4638",.004)
	solid("bare",7.42,1.02,-back+.15,.03,.12,.05,"a9a79c",.004)

# 모서리에서 옆으로 내민 세로 간판
func block_flag(x: float,y: float) -> void:
	solid("plain",x-.34,y+.85,-.10,.56,1.90,.16,"dadcd8",.012)
	for side: float in [-1.,1.]:
		solid("steel",x-.34,y+.85+side*.95,-.10,.60,.035,.19,"7d8284",.005)
		solid("steel",x-.34+side*.285,y+.85,-.10,.030,1.90,.19,"7d8284",.005)
		solid("steel",x-.03,y+.85+side*.62,-.10,.12,.05,.05,"6c7071",.006)
		block("新聞\n配達",x-.34,y+.85,-.10+side*.090,.36,"2f4f86",6).rotation.y += 0. if side>0. else PI

# 신문 보급소(추정): 셔터의 골과 얼룩, 모집 종이, 신문 뭉치, 비옷과 배달 구역 지도
func news_odds(w: float,deep: float) -> void:
	var odds := HareHouseOdds.new(wall)
	odds.paper(Vector3(1.78,1.42,-.045),Vector2(.34,.48),93,"efe6b8",.52)
	# 오른쪽 벽 앞의 신문 뭉치. 끈으로 열십자를 묶었다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 94
	for item: Array in [[-2.7,4],[-3.35,6],[-4.0,3]]:
		for k in int(item[1]):
			var at := Vector3(w-.42+rng.randf_range(-.02,.02),.15+k*.165,item[0]+rng.randf_range(-.02,.02))
			odds.box(at,Vector3(.40,.15,.54),["d5d0c2","cbc6b7","dedacd"][rng.randi()%3])
			for j in 3:
				odds.box(at+Vector3(-.201,-.045+j*.045,0),Vector3(.003,.006,.53),"9c978a")
			odds.box(at,Vector3(.408,.156,.018),"3f74a8")
			odds.box(at,Vector3(.018,.156,.548),"3f74a8")
	# 벽걸이의 노란 비옷 셋과 헬멧
	var turned := Basis(Vector3.UP,-PI*.5)
	odds.box(Vector3(w-.17,1.86,-1.9),Vector3(.03,.07,1.5),"7a5a38")
	var side_frame := odds.frame
	odds.frame = wall*Transform3D(turned,Vector3(w-.20,0,-1.9))
	for i in 3:
		odds.cloth(Vector3(-.50+i*.48,.92,.02),Vector2(.44,.88),HareShopDisplay.SHIRT,["d9b23c","cfa732","3f5d7a"][i],.06)
	odds.box(Vector3(-1.75,1.55,.02),Vector3(1.0,.74,.02),"8a6a44")
	odds.box(Vector3(-1.75,1.55,.032),Vector3(.90,.64,.004),"e6e3d4")
	for i in 5:
		odds.box(Vector3(-2.12+i*.18,1.55,.036),Vector3(.010,.60,.002),"9aa7a0")
		odds.box(Vector3(-1.75,1.32+i*.115,.036),Vector3(.86,.009,.002),"9aa7a0")
	for i in 9:
		odds.ball(Vector3(-2.10+fposmod(i*.37,.72),1.29+fposmod(i*.23,.52),.042),Vector3(.013,.013,.010),["c2463a","3f74a8","d9b23c"][i%3])
	odds.frame = side_frame
	for x: float in [5.1]:
		odds.box(Vector3(x,2.76,-2.3),Vector3(1.25,.05,.16),"d9d8cf")
		odds.rod(Vector3(x-.58,2.72,-2.3),Vector3(x+.58,2.72,-2.3),.018,.018,"f4f2e6",8)
	odds.done("NewsOdds")
	add_child(odds)
	block("配達員\n募集",1.78,1.56,-.036,.085,"b23a30",4)

# --- 검은 널벽 박공집과 이웃 옆벽 --------------------------------------------

# 옛 집 B2521의 북쪽 날개를 감싼다. 널을 한 장씩 세우고 기와를 얹었다.
func dark_house() -> void:
	const LONG := 5.3
	const EAVE := 4.95
	const PEAK := 6.45
	const BOARD := ["3a312b","332b26","413730","2f2824","46403a"]
	var w := face({"poly":[[310.62,107.62],[314.80,109.50]]},0,3.88)
	low()
	ledges.clear()
	shades.clear()
	ledge(-1.,w+1.,EAVE-.2,1.6,.5)
	var count := 24
	for layer in 2:
		for i in count+layer:
			var x := clampf((i+.5-layer*.5)*w/count,.05,w-.05)
			var top := lerpf(EAVE,PEAK,1.-absf(x-w*.5)/(w*.5))-.02
			solid("wood",x,top*.5-.2,.152-layer*.022+dice.randf()*.004,w/count-(.007 if layer==0 else 0.),top+.4,.024,BOARD[dice.randi()%5] if layer==0 else "1f1b18",.004)
	for x: float in [.02,w-.02]:
		solid("wood",x,EAVE*.5-.2,.16,.12,EAVE+.4,.05,"2c2521",.006)
	for west: bool in [true,false]:
		var keep := turn_side(w+.12 if west else -.12,LONG,west)
		ledge(-1.,LONG+1.,EAVE-.2,1.6,.5)
		for layer in 2:
			for i in 28+layer:
				solid("wood",(i+.5-layer*.5)*LONG/28.,EAVE*.5-.2,.0-layer*.022+dice.randf()*.004,LONG/28.-(.007 if layer==0 else 0.),EAVE+.4,.024,BOARD[dice.randi()%5] if layer==0 else "1f1b18",.004)
		turn_back(keep)
		keep = turn_side(w*.5,LONG,west)
		if west:
			eave(-.62,LONG+.1,EAVE-.30,PEAK+.08,w*.5+.55,.0,"57575a")
		else:
			eave(-.1,LONG+.62,EAVE-.30,PEAK+.08,w*.5+.55,.0,"57575a")
		turn_back(keep)
	# 용마루와 박공 널
	for k in 3:
		solid("bare",w*.5,PEAK+.16+k*.055,-LONG*.5+.26,.30-k*.05,.05,LONG+.76,["4d4d50","57575a","626265"][k],.014)
	solid("bare",w*.5,PEAK+.24,.66,.34,.34,.07,"4d4d50",.05)
	for side: float in [-1.,1.]:
		bar(Vector3(w*.5+side*(w*.5+.50),EAVE-.33,.60),Vector3(w*.5,PEAK+.03,.60),.11,"4a3c32")
	# 두 짝 창과 문, 박공 밑의 환기구
	solid("wood",2.15,3.95,.150,1.36,.96,.05,"2c2521",.004)
	sash(1.55,2.75,3.55,4.35,.215,2,"4d3a2c","31393c",.045)
	solid("steel",2.15,4.52,.27,1.5,.03,.26,"4b4c4a",.006)
	disc(wall*Vector3(w*.5,5.52,.185),.13,.03,"cfccc2")
	get_child(-1).basis = wall.basis*Basis(Vector3.RIGHT,PI*.5)
	solid("wood",.55,1.02,.165,.90,2.08,.05,"2c241f",.006)
	pipe([Vector3(w+.20,EAVE-.42,.42),Vector3(w+.20,EAVE-.8,.24),Vector3(w+.20,.05,.24)],.036,"6d6a63")
	for i in 14:
		feet.append(wall*Vector3(w*i/13.,0,.05))
	board_odds(w)
	done("DarkHouse_")

# 널벽 집 문가(추정): 창가 살림, 살을 댄 문과 손잡이, 문패, 우편함, 갓등
func board_odds(w: float) -> void:
	var odds := HareHouseOdds.new(wall)
	odds.frost(1.61,2.12,3.60,4.30,.188,1,95,"c9b99a")
	odds.frost(2.18,2.69,3.60,4.30,.188,1,96)
	for i in 5:
		odds.box(Vector3(.22+i*.165,1.05,.19),Vector3(.022,1.98,.012),"4a3c33")
	for y: float in [.35,1.05,1.80]:
		odds.box(Vector3(.55,y,.193),Vector3(.82,.045,.014),"4a3c33")
	odds.box(Vector3(.86,1.0,.205),Vector3(.045,.18,.014),"9a978c")
	odds.rod(Vector3(.86,1.04,.21),Vector3(.86,1.04,.25),.012,.012,"b9b7ae",8)
	odds.plate(Vector3(1.16,1.62,.185))
	odds.box(Vector3(1.24,1.18,.23),Vector3(.30,.22,.12),"7d3a30")
	odds.box(Vector3(1.24,1.30,.235),Vector3(.32,.02,.15),"6a3028")
	odds.box(Vector3(1.24,1.22,.292),Vector3(.20,.022,.004),"2c2422")
	odds.rod(Vector3(.55,2.42,.16),Vector3(.55,2.46,.36),.010,.010,"3a3c3d",6)
	odds.rod(Vector3(.55,2.46,.36),Vector3(.55,2.36,.36),.03,.13,"4f6a5c",14)
	odds.ball(Vector3(.55,2.34,.36),Vector3(.045,.055,.045),"f2ead0")
	odds.done("BoardOdds")
	add_child(odds)
	letter("藤\n江",wall*Vector3(1.16,1.62,.198),.068,"33291f",atan2(wall.basis.z.x,wall.basis.z.z),24.)


# 珠算 교실 건물의 동쪽 옆벽. 아래는 짙은 널, 위는 빗물에 얼룩진 시멘트다(N187).
func abacus_side() -> void:
	const LONG := 6.2
	const HIGH := 9.1
	face({"poly":[[304.42,110.46],[307.72,112.02]]},0,4.14)
	low()
	var keep := turn_side(-.03,LONG,false)
	for y: float in [2.83,5.73,HIGH]:
		ledge(-.2,LONG+.2,y,1.9,.85)
	plaster("skin_mortar",[0,LONG,2.6,HIGH],.0,"7b7467")
	for y: float in [5.73,HIGH-.06]:
		solid("skin_mortar",LONG*.5,y,.02,LONG,.14,.06,"6f695d",.01)
	ledges.clear()
	ledge(-.2,LONG+.2,4.6,1.4,.5)
	for i in 41:
		var x := (i+.5)*(LONG-.35)/41.
		var top := 4.62 if x<LONG-1.35 else 3.3
		for layer in 2:
			solid("wood",x+layer*.07,top*.5-.15,.050-layer*.02+dice.randf()*.004,.136,top+.3,.022,["3f332b","372d27","483a30","32291f"][dice.randi()%4] if layer==0 else "1f1b18",.004)
	solid("steel",(LONG-1.35)*.5,4.64,.05,LONG-1.35,.05,.12,"3f3a33",.006)
	solid("steel",LONG-.85,3.32,.05,1.0,.05,.12,"3f3a33",.006)
	pipe([Vector3(LONG-.22,HIGH-.1,.09),Vector3(LONG-.22,.05,.09)],.04,"8b877c")
	for i in 5:
		clip(LONG-.22,.9+i*1.8,.03,.04,"6f6b62")
	turn_back(keep)
	done("AbacusSide_")

# 박공집 앞 주차 칸. 땅의 굴곡을 따라 깐 오래된 시멘트 바닥이다.
func lot_floor() -> void:
	const EDGE := [Vector2(307.85,112.15),Vector2(310.72,107.55),Vector2(314.85,109.45),Vector2(313.05,113.55),Vector2(310.6,113.6)]
	const CELL := .4
	wall = Transform3D.IDENTITY
	ledges.clear()
	var outline := PackedVector2Array(EDGE)
	var at := func(p: Vector2) -> Vector3:
		var y: float = ground.call(Vector2(p.x,-p.y))
		var plan := lerpf(3.86,4.14,clampf((p.y-107.6)/5.6,0.,1.))
		return Vector3(p.x,maxf(plan,y if is_finite(y) else plan)+.028,-p.y)
	for i in 19:
		for j in 17:
			var o := Vector2(307.6+i*CELL,107.4+j*CELL)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(outline,PackedVector2Array([o,o+Vector2(CELL,0),o+Vector2(CELL,CELL),o+Vector2(0,CELL)])):
				if Geometry2D.is_polygon_clockwise(part):
					part.reverse()
				for k in range(1,part.size()-1):
					for q: Vector2 in [part[0],part[k+1],part[k]]:
						dot_at(tool_for("skin_floor"),at.call(q),Vector3.UP,q,Color("6b675e"),.4)
	done("LotFloor_")

# --- 점자 블록 -----------------------------------------------------------

# 네 귀를 바닥에 맞춰 이웃 블록과 이어 붙인다. 닳은 돌기까지 한 장씩 만든다.
func touch_tiles() -> void:
	wall = Transform3D.IDENTITY
	ledges.clear()
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var at := func(t: float,d: float) -> Vector3:
		# 바닥 조각의 턱을 고르게 펴되 바닥 밑으로는 묻히지 않게 한다.
		var sum := 0.
		var own := 0.
		for s: Vector2 in [Vector2.ZERO,Vector2(.3,0),Vector2(-.3,0),Vector2(0,.3),Vector2(0,-.3)]:
			var q := base+u*(t+s.x)+n*(d+s.y)
			var y: float = ground.call(Vector2(q.x,-q.y))
			if not is_finite(y):
				y = own if own>0. else 4.12
			if s==Vector2.ZERO:
				own = y
			sum += y*.2
		var p := base+u*t+n*d
		return Vector3(p.x,maxf(own,sum)+(.034 if t>17.5 and t<23. else .016),-p.y)
	var put_tile := func(t: float,d: float,dots: bool) -> void:
		var c: Array[Vector3] = [at.call(t-.15,d-.15),at.call(t+.15,d-.15),at.call(t+.15,d+.15),at.call(t-.15,d+.15)]
		var spot_on := func(a: float,e: float) -> Vector3: return c[0].lerp(c[1],a).lerp(c[3].lerp(c[2],a),e)
		var tone := Color(["b0924a","a68a48","b89a52","9d834a"][dice.randi()%4])
		var up := (c[1]-c[0]).cross(c[3]-c[0]).normalized()
		var plate := func(a0: float,a1: float,e0: float,e1: float,lift: float,drop: float,hue: Color) -> void:
			var q := [spot_on.call(a0,e0)+up*lift,spot_on.call(a1,e0)+up*lift,spot_on.call(a1,e1)+up*lift,spot_on.call(a0,e1)+up*lift]
			quad("skin_paint",q,[up,up,up,up],[Vector2(a0,e0)*.3,Vector2(a1,e0)*.3,Vector2(a1,e1)*.3,Vector2(a0,e1)*.3],hue,.3)
			for i in 4:
				var a: Vector3 = q[i]
				var b_at: Vector3 = q[(i+1)%4]
				var side := (b_at-a).cross(up).normalized()
				quad("skin_paint",[a-up*drop,b_at-up*drop,b_at,a],[side,side,side,side],[Vector2(0,0),Vector2(.3,0),Vector2(.3,.02),Vector2(0,.02)],hue.darkened(.2),.3)
		plate.call(.012,.988,.012,.988,.0,.05,tone)
		if dots:
			for i in 5:
				for j in 5:
					plate.call(.07+i*.18,.14+.05+i*.18-.03,.07+j*.18,.16+j*.18,.006,.006,tone.lightened(.10))
		else:
			for j in 4:
				plate.call(.06,.94,.10+j*.22,.18+j*.22,.006,.006,tone.lightened(.10))
	# 모퉁이 동쪽의 유도선과 건너기 전의 멈춤 자리
	var t := 6.6
	while t<34.6:
		put_tile.call(t,-6.35,false)
		t += .30
	for i in 5:
		for j in 3:
			put_tile.call(5.15+i*.30,-5.85-j*.30,true)
	# 서쪽 모퉁이
	for i in 4:
		for j in 2:
			put_tile.call(-3.55-i*.30,-6.2-j*.30,true)
	done("TouchTiles_",60.)

# --- 선로 건너 석축 --------------------------------------------------------

# 돌계단 동쪽 비탈을 받치는 마름모 쌓기 석축(N184·N187 북쪽). 가운데 턱에 풀이 걸린 두 단이다.
func bank_wall() -> void:
	var walk := preload("res://world/districts/east/RailWalk.gd")
	var o: Vector2 = walk.ORIGIN
	var u: Vector2 = walk.AXIS
	var n := Vector2(-u.y,u.x)
	const LOW := 4.35
	const SHELF := 6.72
	const TOP := 8.72
	const FIRST := 21.2
	const LAST := 33.4
	ledges.clear()
	shades.clear()
	dice.seed = 184
	# x는 돌계단에서 동쪽으로, y는 높이, z는 큰길 쪽이다.
	var foot := o+u*FIRST+n*18.3
	wall = Transform3D(Basis(Vector3(u.x,0,-u.y),Vector3.UP,Vector3(u.y,0,u.x)),Vector3(foot.x,LOW,-foot.y))
	var long := LAST-FIRST
	var mid := SHELF-LOW
	var high := TOP-LOW
	var keep := wall
	for item: Array in [[.0,mid,.0],[mid,high,-.62]]:
		ledge(-1.,long+1.,item[1],1.1,.72)
		diamonds(0,long,item[0],item[1],item[2],.12)
		solid("skin_floor",long*.5,item[1]+.02,item[2]-(item[1]-item[0])*.12-.14,long+.1,.12,.36,"7f7867",.02)
		ledges.clear()
	flat_top("skin_mud",0,long,mid+.06,-1.6,-.25,"5f573f")
	flat_top("skin_mud",0,long,high+.03,-3.6,-.85,"5f573f")
	# 계단 쪽 옆면
	wall = keep*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(0,0,-3.6))
	ledge(-1.,5.,high,1.4,.8)
	patch("skin_mud",Vector3(0,0,-.03),Vector3(3.6-.28,0,0),Vector3(0,mid,0),Color("6b6352"),.4)
	diamonds(0,2.98-.5,mid,high,.0,.0)
	diamonds(0,3.6-.28,0,mid,.0,.0)
	solid("skin_floor",1.32,high+.02,-.10,2.64,.12,.34,"7f7867",.02)
	ledges.clear()
	wall = keep
	done("BankStones_",190.)
	ledge_grass(keep,long,mid,high)

# 45도로 세운 네모 돌을 맞물려 쌓은 면. 뒤로 lean만큼 눕는다. 가장자리에서는 돌을 잘라 맞춘다.
func diamonds(x0: float,x1: float,y0: float,y1: float,z: float,lean: float) -> void:
	const SIDE := .27
	var half := SIDE*sqrt(.5)
	var place := func(p: Vector2,out: float) -> Vector3: return Vector3(p.x,p.y,z-(p.y-y0)*lean+out)
	patch("skin_mud",place.call(Vector2(x0,y0),0.),Vector3(x1-x0,0,0),Vector3(0,y1-y0,-(y1-y0)*lean),Color("746c57"),.4)
	var tones := ["857c66","7f7761","898069","79715c","827963","6d6653"]
	var box := PackedVector2Array([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)])
	for j in range(-1,ceili((y1-y0)/half)+1):
		for i in range(-1,ceili((x1-x0)/(half*2.))+1):
			var c := Vector2(x0+(i+(.5 if j%2 else 0.))*half*2.,y0+j*half)
			var reach := half-.016
			var ring := PackedVector2Array()
			for k: Vector2 in [Vector2(0,-1),Vector2(1,0),Vector2(0,1),Vector2(-1,0)]:
				ring.append(c+k*reach*dice.randf_range(.90,1.0)+Vector2(dice.randf_range(-.012,.012),dice.randf_range(-.012,.012)))
			var tone := Color(tones[dice.randi()%tones.size()]).darkened(dice.randf()*.07)
			var swell := dice.randf_range(.016,.036)
			var seed := dice.randf()
			var cut := Geometry2D.intersect_polygons(ring,box)
			if cut.is_empty() or cut[0].size()<3:
				continue
			boulder(cut[0],place,swell,tone,seed)

# 가장자리는 줄눈에 묻히고 가운데가 부푼 돌 한 장. 안쪽 고리를 두 번 둘러 둥글린다.
func boulder(ring: PackedVector2Array,place: Callable,swell: float,tone: Color,seed: float) -> void:
	if Geometry2D.is_polygon_clockwise(ring):
		ring.reverse()
	var middle := Vector2.ZERO
	for p in ring:
		middle += p/ring.size()
	# 모서리마다 가운데 점을 넣어 깨진 돌처럼 조금씩 어긋나게 한다.
	var line := PackedVector2Array()
	for i in ring.size():
		var a := ring[i]
		var c := ring[(i+1)%ring.size()]
		line.append(a)
		if a.distance_to(c)>.12:
			line.append(a.lerp(c,.5)+(middle-a.lerp(c,.5))*dice.randf_range(-.02,.06))
	var rings := []
	for step: Array in [[1.,.0],[.90,.62],[.62,1.]]:
		var row := []
		for p in line:
			row.append(place.call(middle+(p-middle)*float(step[0]),swell*float(step[1])*(1. if step[1]<.1 else dice.randf_range(.80,1.12))))
		rings.append(row)
	var tool := tool_for("skin_stone")
	var add := func(a: Vector3,b_at: Vector3,c: Vector3) -> void:
		var out := (b_at-a).cross(c-a).normalized()
		for p: Vector3 in [a,c,b_at]:
			dot_at(tool,p,out,Vector2(p.x+seed*3.,p.y),tone,seed)
	var count := line.size()
	for r in 2:
		for i in count:
			var k := (i+1)%count
			add.call(rings[r][i],rings[r][k],rings[r+1][k])
			add.call(rings[r][i],rings[r+1][k],rings[r+1][i])
	var peak := Vector3.ZERO
	for p: Vector3 in rings[2]:
		peak += p/count
	for i in count:
		add.call(rings[2][i],rings[2][(i+1)%count],peak)

# 턱과 꼭대기에 걸쳐 늘어진 마른 풀
func ledge_grass(at: Transform3D,long: float,mid: float,high: float) -> void:
	var plants := preload("res://world/nature/Understory.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 187
	for item: Array in [[plants.new().dry_weed(),240,1.15],[plants.new().foxtail(),110,1.0]]:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = item[0]
		batch.instance_count = item[1]
		for i in batch.instance_count:
			var upper := i%5<3
			var p := Vector3(rng.randf()*long,(high if upper else mid)+.02,-1.25-rng.randf()*.9 if upper else -.42-rng.randf()*.22)
			var size: float = item[2]*rng.randf_range(.45,1.0)*(1. if upper else .62)
			batch.set_instance_transform(i,at*Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),p))
		var node := MultiMeshInstance3D.new()
		node.name = "BankGrass"
		node.multimesh = batch
		node.visibility_range_end = 90.
		add_child(node)
	# 위에서 넘쳐 늘어진 덩굴. 돌담의 반 넘게 가린다. 자리는 [가운데 x, 폭, 길이]다.
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	ivy.name = "BankIvy"
	add_child(ivy)
	ivy.leaves.rng.seed = 1873
	for item: Array in [[high,-.86,[[.7,1.7,.9],[2.6,2.5,1.7],[5.0,2.6,1.2],[7.4,2.6,1.9],[9.6,2.2,1.3],[11.4,1.8,1.7]]],[mid,-.02,[[1.2,2.4,1.3],[3.9,2.2,.9],[6.1,2.8,1.8],[8.6,1.9,1.0],[10.7,2.8,1.6]]]]:
		for patch_at: Array in item[2]:
			var count := ceili(float(patch_at[1])/.075)
			for i in count:
				var t := (i+.5)/count
				var x := clampf(float(patch_at[0])+(t-.5)*float(patch_at[1]),.05,long-.05)
				var drop: float = patch_at[2]*(.30+.70*sin(PI*t))*ivy.leaves.rng.randf_range(.45,1.2)
				# 벽이 뒤로 누운 만큼 뿌리를 앞에 둔다.
				ivy.tendril(ivy,at*Vector3(x,float(item[0])+.03,float(item[1])+.02),drop,ivy.leaves.rng.randf()*TAU,true,at.basis*Basis(Vector3.RIGHT,-.12))
	ivy.finish_bank()
	# 꼭대기의 덤불
	var bush := MultiMesh.new()
	bush.transform_format = MultiMesh.TRANSFORM_3D
	bush.mesh = preload("res://world/buildings/Border.gd").new().build(false,false)
	bush.instance_count = 26
	for i in bush.instance_count:
		var p := Vector3((i+.5)*long/26.+rng.randf_range(-.2,.2),high-.04,-1.15-rng.randf()*.35)
		bush.set_instance_transform(i,at*Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.75,1.35)),p))
	var hedge := MultiMeshInstance3D.new()
	hedge.name = "BankBush"
	hedge.multimesh = bush
	hedge.visibility_range_end = 110.
	add_child(hedge)
