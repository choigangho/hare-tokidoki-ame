extends "res://world/districts/east/HighStreet.gd"
## N277 둘레 본통 가게. 남쪽은 흰 판벽집·청록 셔터집·좁은 가게, 북쪽은 흰 세로살집이다.
## 칸 나눔과 높이는 N277 수평 사진의 벽 밑선에서 쟀다(눈높이 1.5 m 가정). 간판 상호는 모두 지어냈다.
const BOARDS := "2#b7b1a2"
const TIMBER := "5b3423"
const FASCIA := "b98d5c"
const FRAME := "b0834f"
const TEAL := "0#2c4d58"
const OLIVE := "2#87836f"
const MAUVE := "2#8b7f82"
const LATTICE := "a3402f"

func build(world: Dictionary,village: Node3D,_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	tall = 1.25
	for house: Dictionary in world.houses:
		if house.id=="B2501":
			# 이 구간의 길 높이는 3.25~3.29 m다.
			face(house,4,3.24)
			board_shop()
			relief_shop()
			narrow_shop()
		elif house.id=="B2498":
			screen_shop(face(house,0,3.36))

# 흰 가로 판벽, 갈색 세 칸 창과 반원 박공, 나무 간판, 유리문
func board_shop() -> void:
	const L := 11.75
	const R := 15.88
	const C := 13.55
	var w := R-L
	var m := (L+R)*.5
	b(m,4.30,.05,w,2.90,.10,BOARDS)
	for i in 25:
		b(m,2.98+i*.108,.103,w,.012,.012,"8d877a")
	b(m,1.02,.03,w,2.30,.06,"2#8f8d86")
	b(m,2.47,.13,w,.76,.16,FASCIA)
	b(m,2.88,.15,w+.02,.06,.20,"2b2522")
	b(m,2.07,.14,w,.05,.18,"8a6440")
	# 유리문 네 짝과 안쪽 벽
	b(13.95,1.02,.050,2.75,2.05,.03,"59615f")
	eatery()
	for x: float in [12.58,13.10,13.62,14.72,15.32]:
		b(x,1.02,.115,.075,2.05,.07,FRAME)
	b(13.95,2.02,.115,2.8,.08,.07,FRAME)
	b(13.95,.06,.115,2.8,.12,.07,FRAME)
	b(15.02,.42,.10,.5,.66,.04,"a8733f")
	b(14.62,1.05,.17,.03,.5,.03,IRON)
	# 왼쪽 끝 회색 세로살 문
	b(12.12,1.02,.07,.62,2.02,.04,"3c4142")
	for i in 7:
		b(11.88+i*.082,1.02,.11,.035,2.0,.05,"8b9292")
	# 창
	b(C,3.72,.13,.98,1.62,.14,TIMBER)
	for side: float in [-1.,1.]:
		b(C+side*.84,3.46,.12,.72,1.10,.12,TIMBER)
		b(C+side*.84,3.46,.19,.52,.88,.03,PANE)
		for k in 2:
			b(C+side*.84-.09+k*.18,3.46,.215,.025,.88,.02,TIMBER)
		b(C+side*.84,3.70,.215,.52,.025,.02,TIMBER)
	b(C,3.70,.21,.78,1.38,.03,PANE)
	for y: float in [3.45,3.90,4.15]:
		b(C,y,.235,.78,.035,.02,TIMBER)
	b(C,2.93,.18,2.5,.09,.22,TIMBER)
	# 창 위 처마와 반원 살창
	b(C,4.60,.24,1.86,.10,.36,TIMBER)
	b(C,4.52,.20,1.60,.08,.26,"4a2a1d")
	for i in 9:
		var y := .035+i*.07
		var half := sqrt(maxf(0.,.66*.66-y*y))
		b(C,4.65+y,.13,half*2.,.066,.10,TIMBER)
		if i%2==0 and half>.12:
			b(C,4.65+y,.19,half*2.-.12,.03,.03,"8a6a4c")
	# 판벽 위 굽은 장식 나무
	for side: float in [-1.,1.]:
		var last := Vector3(C+side*.86,4.95,.13)
		for i in range(1,7):
			var a := i/6.*PI*.5
			var p := Vector3(C+side*(.86+.95*sin(a)),4.95+.62*(1.-cos(a)),.13)
			bar(last,p,.075,TIMBER)
			last = p
		b(C+side*1.81,5.38,.13,.09,.66,.08,TIMBER)
	b(m,5.68,.13,w,.10,.10,TIMBER)
	# 옆으로 내민 빈 간판
	b(11.92,3.62,.52,.14,1.22,.62,"d9d5cb")
	b(11.92,3.62,.52,.15,1.02,.46,"a8443a")
	raised("お好み焼　ともしび",m,2.46,.222,.36,"f3efe4")
	flag("鉄\n板\n焼",11.92,3.62,.52,.075,.29,"f1ece0",5)
	close("Board_")

# 유리문 안으로 보이는 밝은 가게(N277 H135). 벽 앞 몇 cm 안에서 원근을 그려 넣었고 상품은 추정이다.
func eatery() -> void:
	shine(Vector2(12.62,.12),Vector2(15.32,1.98),.068,"f4ecdd",.42)
	var goods := HareShopDisplay.new(wall)
	# 안으로 좁아지는 바닥, 왼쪽 조리대, 오른쪽 긴 탁자
	for item: Array in [["8f8d86",[Vector2(12.62,.12),Vector2(15.32,.12),Vector2(14.55,.84),Vector2(13.55,.84)],.077],
			["d9d3c4",[Vector2(13.55,.84),Vector2(14.55,.84),Vector2(14.55,1.66),Vector2(13.55,1.66)],.077],
			["9a6b3f",[Vector2(12.62,.12),Vector2(13.02,.12),Vector2(13.60,.84),Vector2(13.60,1.04),Vector2(12.62,.90)],.080],
			["c99a60",[Vector2(12.62,.90),Vector2(13.60,1.04),Vector2(13.60,1.08),Vector2(12.62,.98)],.082],
			["b98a55",[Vector2(14.78,.62),Vector2(15.32,.50),Vector2(15.32,.58),Vector2(14.70,.86),Vector2(14.50,.86)],.082]]:
		var ring: Array = item[1]
		goods.tool.set_color(Color(item[0] as String))
		for i in range(1,ring.size()-1):
			var three := [ring[0],ring[i],ring[i+1]]
			for p: Vector2 in ([three[0],three[2],three[1]]):
				goods.tool.set_normal(wall.basis.z.normalized())
				goods.tool.add_vertex(wall*Vector3(p.x,p.y,item[2]))
	# 선반의 그릇과 병, 벽의 차림표
	for row in 2:
		goods.box(Vector3(13.02,1.28+row*.27,.086),Vector3(.78,.018,.012),"7a5638")
		for i in 9:
			var h: float = [.12,.09,.15,.10,.13][(i+row*2)%5]
			goods.box(Vector3(12.70+i*.082,1.29+row*.27+h*.5,.088),Vector3(.052,h,.012),["e9e4d6","b84a3a","3f6f8a","d9b25a","56704a"][(i*2+row)%5])
	for i in 5:
		goods.box(Vector3(13.70+i*.17,1.46,.084),Vector3(.10,.26,.004),"f2ead6")
		for k in 3:
			goods.box(Vector3(13.70+i*.17,1.52-k*.055,.088),Vector3(.018,.036,.003),"7a3a2c")
	# 의자 등받이와 갓등
	for i in 4:
		var x := 14.72+i*.17
		goods.box(Vector3(x,.42+i*.02,.088),Vector3(.10,.030,.010),"3b2a20")
		goods.box(Vector3(x,.27,.088),Vector3(.018,.28,.008),"3b2a20")
	for item: Array in [[13.28,1.72,.075],[14.10,1.76,.055],[14.92,1.72,.075]]:
		goods.ball(Vector3(item[0],item[1],.092),Vector3(item[2],item[2]*.9,.014),"f7dfa6")
		goods.box(Vector3(item[0],1.90,.088),Vector3(.008,.18,.004),"3b3a36")
	goods.ball(Vector3(13.44,1.16,.095),Vector3(.085,.10,.016),"c23a2c")
	goods.done("Eatery")
	add_child(goods)

# 붉은 팔각 살창 기둥, 물결 살창, 청록 셔터 세 짝
func relief_shop() -> void:
	const L := 8.32
	const R := 11.75
	b(8.92,3.85,.13,1.16,3.70,.26,MAUVE)
	b(8.92,1.0,.08,1.16,2.1,.16,"2#5d4a48")
	for y: float in [3.12,4.62]:
		for s: Array in [[.70,.44],[.60,.66],[.44,.86]]:
			b(8.92,y,.262,s[0],s[1],.02,LATTICE)
		for k in 5:
			b(8.92,y-.32+k*.16,.28,.46,.014,.01,"7f2f24")
			b(8.92-.22+k*.11,y,.28,.014,.62,.01,"7f2f24")
	var x := 9.50
	var w := R-x
	var m := (x+R)*.5
	b(m,4.92,.05,w,1.66,.10,OLIVE)
	b(m,2.50,.12,w,.74,.24,OLIVE)
	b(m,2.90,.15,w,.05,.30,"6e6b5b")
	b(m,3.58,.045,w,1.40,.05,"2b2721")
	for i in 15:
		var y := 2.98+i*.088
		b(m,y,.10,w-.06,.030,.05,"5e5647")
	# 살창 위쪽의 물결 테
	for i in 12:
		var t := (i+.5)/12.
		var drop := .11+.10*absf(sin(t*TAU))
		b(x+w*t,4.30-drop*.5,.14,w/12.+.01,drop,.05,"8b8064")
	b(m,3.62,.13,.06,1.36,.06,"8b8064")
	bar(Vector3(x+.05,3.42,.30),Vector3(R-.05,3.42,.30),.03,"7c745f")
	for i in 15:
		b(x+.08+i*(w-.16)/14.,3.18,.30,.022,.50,.022,"7c745f")
	for i in 3:
		shutter(x+.03+i*(w-.06)/3.,(w-.06)/3.,.0,2.02,TEAL,.10)
	b(m,.78,.14,w-.1,.07,.03,"b9b7ac")
	# 세로로 단 빈 간판
	b(8.20,4.10,.46,.16,1.95,.56,"9a94ab")
	b(8.20,4.10,.46,.17,1.70,.40,"a9a3b6")
	flag("鞄\nミ\nナ\nカ\nミ",8.20,4.10,.46,.085,.31,"c23a34",9)
	block("ミナカミ",R-.75,2.46,.248,.25,"ece8da",6)
	block("かばん",R-1.62,2.56,.248,.15,"b8433a",4)
	close("Relief_")

# 좁은 가게: 어두운 파란 셔터, 나무 간판, 작은 창, 갈색 널
func narrow_shop() -> void:
	const L := 5.35
	const R := 8.32
	var w := R-L
	var m := (L+R)*.5
	b(m,4.05,.04,w,3.40,.08,"2#8d897b")
	b(m,1.0,.03,w,2.1,.06,"2#77736a")
	for i in 3:
		shutter(L+.28+i*.86,.86,.0,1.92,"0#29424f",.09)
	b(m,2.30,.16,w-.1,.44,.10,"4#86663e")
	b(m+.55,2.83,.24,1.45,.54,.07,"8fb3a0")
	b(m-.1,3.52,.09,2.35,.86,.05,PANE)
	for i in 4:
		b(m-1.27+i*.78,3.52,.13,.05,.88,.05,"77746a")
	b(m-.1,3.05,.13,2.5,.07,.12,"9c988c")
	b(m-.1,4.02,.13,2.5,.09,.12,"9c988c")
	b(m-.1,4.82,.09,2.4,1.32,.05,"4#8a6a45")
	b(L-.02,3.85,.40,.13,3.1,.50,"6f9d80")
	raised("くだもの　日和",m,2.415,.222,.23,"efe8d6")
	paint("くだものの\n日和",m+.55,2.83,.282,.19,"28382f")
	flag("く\nだ\nも\nの\n日\n和",L-.02,3.85,.40,.065,.40,"1f4a38",6)
	close("Narrow_")

# 북쪽: 흰 세로살을 두른 2층과 셔터 한 짝
func screen_shop(w: float) -> void:
	b(w*.5,1.25,.04,w+.04,2.62,.08,"2#aaa698")
	b(w*.5,4.10,.05,w+.04,3.10,.10,"2#b7b3a6")
	shutter(.22,w-.52,.0,2.30,"0#b9b5aa",.10)
	b(w*.5,2.66,.15,w,.24,.14,"6e3b28")
	b(w*.5,3.42,.20,w-.12,.10,.24,"d2cfc4")
	b(w*.5,5.22,.20,w-.12,.12,.24,"d2cfc4")
	b(w*.5,4.32,.12,w-.16,1.72,.03,"8f8c82")
	var count := int((w-.2)/.125)
	for i in count+1:
		b(.10+i*(w-.2)/count,4.32,.24,.055,1.74,.10,"d2cfc4")
	b(w-.09,2.75,.20,.09,5.3,.09,"b5a98c")
	close("Screen_")
