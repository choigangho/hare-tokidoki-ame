extends "res://world/districts/east/HighStreet.gd"
## N269·N265 둘레 본통 가게. 칸 나눔과 높이는 두 지점의 수평 사진 벽 밑선에서 쟀다(눈높이 1.5 m 가정).
## 간판은 크기와 자리를 사진에 맞추고 상호는 모두 지어냈다.
const CREAM := "2#cfc7b3"
const OAK := "8a6136"
const BLANK := "dcdad2"
const DARKWOOD := "4c3527"
const SAGE := "4f8f78"
const WHITE_BAR := "cfccc2"
var feet := PackedVector3Array()

# 가게 앞에 세워 둔 물건의 보행 막힘
func stand(spots: Array) -> void:
	for at: Vector3 in spots:
		feet.append(wall*at)

func build(world: Dictionary,village: Node3D,_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	tall = 1.25
	for house: Dictionary in world.houses:
		match house.id:
			"B2499": lattice_row(face(house,0,3.24))
			"B2500": lit_row(face(house,0,3.22))
			"B2526": board_front(face(house,0,3.20))
			"B2501":
				face(house,4,3.24)
				proud()
				garden_shop()
				coffee_corner()
			"B2527":
				face(house,4,3.12)
				proud()
				tile_shop()
				green_window_shop()
			"B2529": black_shop(face(house,8,3.10))

# 2층의 옛 벽널이 11 cm 나와 있어 새 앞면을 그 앞에 세운다.
func proud() -> void:
	wall.origin += wall.basis.z*.045

func rails(x: float,y: float,w: float,h: float,z: float,step: float,thick: float,tint: String) -> void:
	var count := maxi(1,roundi(w/step))
	for i in count+1:
		b(x-w*.5+w*i/count,y,z,thick,h,.05,tint)

func frame(x: float,y: float,w: float,h: float,z: float,thick: float,tint: String) -> void:
	for side: float in [-1.,1.]:
		b(x+side*(w-thick)*.5,y,z,thick,h,.09,tint)
		b(x,y+side*(h-thick)*.5,z,w,thick,.09,tint)

# 북쪽: 나무 테 긴 간판과 세로 살창
func lattice_row(w: float) -> void:
	b(w*.5,1.0,.05,w+.04,2.2,.10,"2#8c8371")
	b(w*.5,4.10,.05,w+.04,3.3,.10,CREAM)
	for i in 7:
		b(w*.5,3.05+i*.40,.103,w,.014,.012,"8f8878")
	shutter(.35,2.72,.0,1.96,SHUTTER,.11)
	b(3.24,1.0,.16,.26,2.05,.20,"7d4f2a")
	for i in 3:
		shutter(3.42+i*1.56,1.56,.0,1.96,SHUTTER,.11)
	b(w*.5,2.42,.17,w-.28,.92,.26,OAK)
	b(1.64,2.42,.18,2.98,.94,.27,"80562b")
	for item: Array in [[.78,.88],[2.24,1.52],[4.28,1.78],[6.20,1.72],[7.62,.84]]:
		b(item[0],2.42,.32,item[1],.60,.02,BLANK)
	for item: Array in [[2.32,1.52],[5.78,2.36]]:
		b(item[0],3.86,.10,item[1],1.52,.03,"8f9490")
		rails(item[0],3.86,item[1],1.60,.21,.125,.032,DARKWOOD)
		for y: float in [3.10,3.36,3.62,4.40]:
			b(item[0],y,.19,item[1],.035,.03,DARKWOOD)
		b(item[0],4.70,.22,item[1]+.22,.09,.30,"3b2a20")
	b(3.80,3.62,.13,1.18,.52,.05,"6f5b40")
	b(.86,3.42,.13,.60,.62,.05,"7a5b3f")
	b(3.78,4.02,.50,.12,1.0,.62,"2f6b50")
	# 판 위쪽의 접은 모서리와 글자
	for item: Array in [[.78,.88],[2.24,1.52],[4.28,1.78],[6.20,1.72],[7.62,.84]]:
		for side: float in [-1.,1.]:
			bar(Vector3(item[0]+side*(item[1]*.5-.15),2.735,.333),Vector3(item[0]+side*(item[1]*.5+.02),2.565,.333),.075,OAK)
	for x: float in [.78,7.62]:
		for k in 3:
			b(x,2.50-k*.09,.333,.62,.022,.008,"4a3b2a")
	raised("茶道具と急須",2.24,2.40,.345,.215,"2f6b43")
	disc(Vector3(4.28,2.43,.335),.215,.012,"2a2724")
	disc(Vector3(4.28,2.43,.343),.185,.012,BLANK)
	paint("汀",4.28,2.43,.353,.26,"2a2724")
	raised("みぎわ園",6.20,2.40,.345,.33,"2f6b43")
	flag("茶",3.78,4.02,.62,.06,.46,"eef0e4",3)
	cooler(7.35,3.26,.32)
	low()
	# 새 차를 알리는 깃발과 문가의 화분
	b(7.55,.07,.52,.34,.14,.34,"2f72b0")
	b(7.55,1.15,.52,.022,2.1,.022,"dcdcd4")
	b(7.55,2.18,.72,.018,.018,.42,"dcdcd4")
	b(7.55,1.42,.73,.010,1.46,.38,"a9cf3e")
	flag("新茶",7.55,1.42,.73,.006,.30,"b5342c",5)
	(get_child(-1) as Label3D).text = "新\n茶"
	(get_child(-2) as Label3D).text = "新\n茶"
	palm(.16,.34,.62,"2d2d2c",11)
	palm(-.22,.30,.50,"33302d",12)
	close("Lattice_")

# 북쪽: 긴 창과 밝은 띠 간판, 유리문과 셔터
func lit_row(w: float) -> void:
	b(w*.5,1.0,.05,w+.04,2.2,.10,CREAM)
	b(w*.5,4.10,.05,w+.04,3.3,.10,CREAM)
	b(.72,.95,.11,.78,1.62,.03,"8d877a")
	b(1.62,1.05,.11,.80,1.70,.03,"8d877a")
	for item: Array in [[.55,1.35],[.92,1.35],[.72,.72],[1.45,1.45],[1.82,1.45],[1.62,.78]]:
		b(item[0],item[1],.13,.30,.42,.012,BLANK)
	# 문
	b(3.30,.98,.08,1.56,1.94,.03,"dfe6e2")
	for x: float in [2.52,4.08]:
		b(x,.98,.13,.07,1.96,.07,"aeb1ad")
	b(3.30,1.93,.13,1.62,.07,.07,"aeb1ad")
	shutter(4.18,2.54,.0,1.94,SHUTTER,.11)
	b(w*.5+.45,2.14,.34,w-1.45,.30,.58,"eceee6")
	b(w*.5+.45,1.97,.34,w-1.42,.04,.60,"9b9d97")
	b(3.45,2.60,.36,2.02,.58,.10,"e4e4da")
	# 2층 긴 창과 난간
	b(3.16,3.72,.10,3.90,1.10,.03,"7f8a8a")
	frame(3.16,3.72,3.98,1.18,.14,.06,"b7b9b3")
	for x: float in [2.18,3.16,4.14]:
		b(x,3.72,.14,.055,1.10,.06,"b7b9b3")
	rails(3.16,3.28,4.05,.62,.36,.10,.022,IRON)
	for y: float in [2.98,3.58]:
		b(3.16,y,.36,4.10,.035,.04,IRON)
	b(5.86,3.92,.10,.74,1.42,.03,PANE)
	frame(5.86,3.92,.82,1.50,.14,.07,IRON)
	rails(5.86,3.55,.70,.66,.17,.14,.025,IRON)
	cooler(5.98,2.92,.30)
	block("しらなみ薬局",3.45,2.60,.418,.30,"d9552e",6)
	drug_front(w)
	# 옆으로 내민 초록 십자
	for item: Array in [[.72,.25],[.25,.72]]:
		b(.62,3.30,.80,.13,item[1]+.07,item[0]+.07,"eef2ea")
		b(.62,3.30,.80,.15,item[1],item[0],"35b26a")
	b(.62,3.30,.28,.05,.05,.44,IRON)
	for item: Array in [[.55,1.35,"b4473b"],[.92,1.35,"3e4b57"],[.72,.72,"d8b24a"],[1.45,1.45,"55707f"],[1.82,1.45,"c06a4a"],[1.62,.78,"3f3d3c"]]:
		b(item[0],item[1]+.08,.138,.24,.18,.006,item[2])
		for k in 3:
			b(item[0],item[1]-.06-k*.045,.138,.22-k*.03,.014,.006,"77756d")
	close("Lit_")

func shine(from: Vector2,to: Vector2,z: float,tint: String,strength: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.emission_enabled = true
	mat.emission = Color(tint)
	mat.emission_energy_multiplier = strength
	var box := BoxMesh.new()
	box.size = Vector3(to.x-from.x,to.y-from.y,.012)
	box.material = mat
	var node := MeshInstance3D.new()
	node.name = "DrugLight"
	node.mesh = box
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((from.x+to.x)*.5,(from.y+to.y)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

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

# 북쪽 좁은 집: 큰 빈 간판 두른 앞면
func board_front(w: float) -> void:
	b(w*.5,1.0,.05,w+.04,2.2,.10,"2#a39a86")
	b(w*.5,4.30,.05,w+.04,2.4,.10,"6#b9b19c")
	b(w*.5,5.52,.08,w+.10,.08,.20,"8d8776")
	for i in 2:
		shutter(.34+i*1.58,1.58,.0,1.96,"0#a89c82",.11)
	b(w*.5,2.72,.20,w-.10,1.38,.30,"d9d0ae")
	for side: float in [-1.,1.]:
		b(w*.5+side*(w*.5-.42),2.36,.36,.72,.22,.02,"2f6bb0")
	block("めがねの ひので",w*.5,2.86,.365,.40,"2a5fae",9)
	block("検眼・修理",w*.5,2.36,.365,.21,"2a5fae",5)
	b(w*.5,3.43,.21,w-.06,.05,.34,"a49c80")
	var odds := HareShopDisplay.new(wall)
	odds.paper(Vector3(1.10,1.20,.132),Vector2(.34,.20),61,"eceae2",.62)
	odds.box(Vector3(2.72,.90,.132),Vector3(.30,.07,.014),"a9aaa4")
	odds.box(Vector3(2.72,.90,.141),Vector3(.24,.025,.006),"3a3b39")
	odds.done("GlassesNotes")
	add_child(odds)
	block("本日休業",1.10,1.24,.142,.055,"8a2f28",2)
	close("Board2_")

# 남쪽: 갈색 살무늬 간판과 흰 네 짝 창
func garden_shop() -> void:
	const L := .0
	const R := 2.80
	var m := (L+R)*.5
	var w := R-L
	b(m,1.0,.05,w,2.2,.10,"2#7f7565")
	b(m,4.05,.05,w,3.3,.10,CREAM)
	for i in 2:
		shutter(.16+i*1.24,1.24,.0,1.96,"0#584e44",.11)
	b(m,2.40,.17,w-.04,.80,.26,"5d3b29")
	b(m,2.40,.31,w-.30,.52,.02,"7d6a4c")
	for i in 9:
		var x := .22+i*.27
		bar(Vector3(x,2.16,.325),Vector3(x+.26,2.64,.325),.018,DARKWOOD)
		bar(Vector3(x+.26,2.16,.33),Vector3(x,2.64,.33),.018,DARKWOOD)
	b(1.86,3.34,.10,1.66,.72,.03,PANE)
	frame(1.86,3.34,1.74,.80,.15,.06,"dddcd4")
	for x: float in [1.43,1.86,2.29]:
		b(x,3.34,.15,.05,.74,.07,"dddcd4")
	for y: float in [3.92,5.42]:
		b(m,y,.12,w,.11,.08,"7b5a42")
	for x: float in [.06,.92,1.86,2.74]:
		b(x,4.66,.12,.10,1.42,.08,"9a7f62")
	b(.92,3.40,.12,.10,1.0,.08,"9a7f62")
	# 줄에 매단 둥근 이름표
	for i in 5:
		var x := .92+i*.27
		var y := 2.33+(.075 if i%2 else -.075)
		disc(Vector3(x,y,.36),.14,.018,"dccfb2")
		paint(["つ","き","あ","か","り"][i],x,y,.380,.17,"5a3b28")
	for x: float in [.42,2.52]:
		b(x,2.72,.40,.15,.22,.15,"2f2a26")
		b(x,2.86,.37,.05,.10,.12,"2f2a26")
	# 낭독회 벽보, 말풍선과 쪽지
	b(.62,1.06,.145,.80,1.34,.010,"dcd2e2")
	disc(Vector3(.62,1.28,.153),.24,.008,"e8b65a")
	b(.62,.98,.153,.62,.05,.006,"5a6f95")
	b(.62,.90,.155,.50,.03,.006,"7f92b3")
	block("月夜の朗読会",.62,.76,.166,.105,"352e44",3)
	block("四つの手紙",.62,.61,.166,.08,"352e44",2)
	b(1.62,1.48,.145,.38,.24,.010,"e8e4da")
	b(1.55,1.14,.145,.20,.26,.010,"e0c14c")
	b(1.78,1.14,.145,.18,.24,.010,"e8e6df")
	low()
	# 긴 의자
	b(.62,.38,.50,.86,.035,.28,"c9a878")
	for x: float in [.25,.99]:
		for z: float in [.40,.60]:
			b(x,.18,z,.04,.36,.04,"b8945f")
	# 붉은 나무 의자와 안내판
	const RED := "a5402f"
	for x: float in [1.42,1.86]:
		b(x,.22,.68,.045,.44,.045,RED)
		b(x,.56,.36,.045,1.12,.045,RED)
	for i in 5:
		b(1.64,.44,.40+i*.075,.46,.022,.06,RED)
	for y: float in [.62,.86,1.08]:
		b(1.64,y,.36,.42,.07,.022,RED)
	b(1.64,.73,.41,.34,.54,.016,"b98a55")
	b(1.64,.84,.421,.24,.20,.006,"eceae2")
	palm(2.34,.42,1.05,"dedbd1",21)
	palm(2.66,.46,1.40,"e2d9c4",22)
	stand([Vector3(.62,0,.48),Vector3(1.64,0,.50),Vector3(2.34,0,.42),Vector3(2.66,0,.46)])
	close("Garden_")

# 남쪽: 어두운 입구 위로 큰 빈 간판
func coffee_corner() -> void:
	const L := 2.80
	const R := 5.35
	var m := (L+R)*.5
	var w := R-L
	b(m,1.0,.04,w,2.2,.08,"2#36302b")
	b(m,4.05,.05,w,3.3,.10,"2#968e7e")
	shutter(L+.10,1.10,.0,1.94,"0#5e564b",.10)
	b(L+1.80,1.0,.09,.82,1.96,.03,"1d1a18")
	b(R-.36,.84,.24,.58,1.66,.40,"d3d2cb")
	b(R-.36,1.20,.45,.44,.62,.02,"8d9a9c")
	b(m,2.26,.36,w-.16,.46,.66,"2c2724")
	b(m,3.90,.42,w-.30,2.70,.50,"8f918c")
	b(m,3.90,.68,w-.46,2.50,.02,"cfccc3")
	block("喫茶＆軽食",m-.08,4.78,.695,.30,"e07a2c",7)
	block("波止場",m-.10,4.16,.695,.60,"2f9a55",12)
	block("２Ｆ 歌声ひろば",m-.10,3.52,.695,.21,"c8437f",5)
	block("お食事・ご宴会",m-.10,3.12,.695,.19,"3a63ab",5)
	block("H A T O B A",m+.16,2.28,.695,.24,"d9cfae",4)
	paint("喫茶",m-.86,2.28,.695,.19,"d9cfae")
	# 간판 옆의 전구 줄
	for i in 24:
		b(R-.20,2.62+i*.105,.72,.045,.045,.045,"e6cf62" if i%4 else "c9c4b0")
	b(R-.20,3.86,.70,.012,2.56,.012,"26352b")
	# 자동판매기 자리 옆의 계량기
	for x: float in [L+1.28,L+1.50]:
		b(x,1.72,.20,.17,.26,.16,"4c5152")
	close("Coffee_")

# 남쪽: 흰 타일 띠, 갈색 테 창과 흰 세로살
func tile_shop() -> void:
	const L := .30
	const R := 5.06
	var m := (L+R)*.5
	var w := R-L
	b(.10,2.8,.03,.44,5.8,.06,"2#6a645a")
	b(m,1.42,.05,w,2.98,.10,BRICK)
	b(m,4.35,.05,w,2.90,.10,"2#b5aa95")
	for i in 2:
		shutter(1.0+i*1.92,1.92,.0,2.0,SHUTTER,.11)
	b(2.94,3.68,.12,1.62,1.10,.03,"a99c7e")
	b(2.94,3.68,.15,.05,1.10,.05,DARKWOOD)
	frame(2.94,3.68,2.04,1.50,.22,.20,DARKWOOD)
	for item: Array in [[1.22,1.36],[4.50,1.02]]:
		rails(item[0],3.66,item[1],1.56,.20,.085,.030,WHITE_BAR)
		b(item[0],2.83,.20,item[1]+.10,.12,.26,DARKWOOD)
		b(item[0],4.42,.18,item[1],.04,.06,WHITE_BAR)
	b(.52,3.10,.62,.46,.86,.86,"3f3029")
	raised("千波",3.05,2.47,.120,.36,"2f2b28")
	block("染めと織りのきもの",2.10,2.74,.112,.13,"2f2b28",2)
	disc(Vector3(4.50,3.66,.245),.27,.03,"6b6761")
	disc(Vector3(4.50,3.66,.258),.22,.03,"c9c5b9")
	paint("千",4.50,3.66,.276,.28,"4a4641")
	flag("きもの\n千波",.52,3.10,.62,.235,.17,"d5cdb9",2)
	close("Tile_")

# 남쪽: 초록 박공 차양과 초록 창, 회색 셔터
func green_window_shop() -> void:
	const L := 5.06
	const R := 10.57
	var m := (L+R)*.5
	var w := R-L
	b(m,1.0,.05,w,2.2,.10,"2#857c6b")
	b(m,3.75,.05,w,3.5,.10,"2#968b75")
	for i in 5:
		shutter(L+.30+i*.97,.97,.0,1.96,"0#52565a",.10)
	for side: float in [-1.,1.]:
		var from := Vector3(m+side*(w*.5-.05),2.24,.30)
		var to := Vector3(m,2.74,.30)
		for k in 3:
			bar(from+Vector3.UP*(k-1)*.13,to+Vector3.UP*(k-1)*.13,.125,SAGE if k<2 else "3c705d")
	b(m,2.26,.40,1.30,.30,.06,"d7d0c8")
	b(m,2.07,.22,w-.1,.05,.30,"4a4d49")
	for x: float in [6.95,8.75]:
		b(x,3.66,.11,.72,1.30,.03,"33413d")
		frame(x,3.66,.84,1.42,.15,.08,SAGE)
		b(x,3.66,.15,.06,1.34,.06,SAGE)
		bar(Vector3(x,4.74,.12),Vector3(x,4.74,.16),.03,"3f8a5c")
		piece(wall*Vector3(x,4.44,.42),Vector3(1.02,.03,.86),"8b7a55",wall.basis*Basis(Vector3.RIGHT,.78))
		for side: float in [-.51,.51]:
			for k in 8:
				var out := .62*(k+.5)/8.
				b(x+side,4.72-k*.075,.11+out*.5,.025,.077,out,"3f9a5e")
	b(7.85,3.52,.11,.34,.86,.03,"33413d")
	frame(7.85,3.52,.44,.94,.14,.06,SAGE)
	b(7.85,4.03,.13,.32,.12,.07,SAGE)
	b(7.85,3.02,.22,.52,.10,.22,SAGE)
	cooler(9.95,3.36,.30)
	b(m,5.18,.14,w,.20,.18,"8f3f2e")
	b(5.30,3.78,.56,.16,1.90,.62,"d8d5cd")
	block("こまどり文具店",m,2.26,.436,.165,"b8433a",5)
	flag("こ\nま\nど\nり\n文\n具",5.30,3.78,.56,.085,.27,"2c4a9a",5)
	b(5.30,3.78,.56,.17,1.76,.02,"d8d5cd")
	low()
	palm(5.52,.44,.78,"e2dfd6",31)
	palm(5.92,.48,.72,"dcd8cc",32)
	var bike := Vector3(6.85,.0,.40)
	prop("bicycle",wall*bike,1.,wall.basis*Basis(Vector3.RIGHT,-.05),bike_finish())
	stand([Vector3(5.52,0,.44),Vector3(5.92,0,.48),bike-Vector3(.55,0,0),bike,bike+Vector3(.55,0,0)])
	close("Green_")

# 남쪽: 검은 아래층과 흰 빈 간판
func black_shop(w: float) -> void:
	b(w*.5,1.05,.05,w+.04,2.3,.10,"2#2b2a2b")
	b(w*.5,3.75,.05,w+.04,3.2,.10,"2#bdb7a8")
	b(w*.5+.35,1.0,.09,1.0,1.96,.03,"141313")
	frame(w*.5+.35,1.0,1.10,2.04,.13,.07,"3d3835")
	b(w*.5+.35,1.02,.12,.70,1.30,.02,"6d5b45")
	b(w*.5,2.78,.17,w-.06,1.30,.20,"dedbd2")
	b(w*.5,3.98,.10,1.90,.62,.03,"8f9a98")
	frame(w*.5,3.98,1.98,.70,.13,.05,OAK)
	rails(w*.5,3.98,1.90,.62,.14,.32,.03,OAK)
	b(w*.5,3.98,.14,1.90,.03,.04,OAK)
	raised("古書　灯火堂",w*.5,2.90,.285,minf(.40,(w-.4)/6.2),"3a3029")
	paint("買取いたします",w*.5,2.46,.282,.17,"8a4636")
	low()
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
		for x: float in [c-span_x*.44,c+span_x*.44]:
			for z: float in [.17,.45]:
				goods.rod(Vector3(x,0,z),Vector3(x,.70,z),.016,.016,"6a4a30",6)
		goods.box(Vector3(c,.52,.31),Vector3(span_x*.94,.02,.32),"8a6440")
		for z: float in [.155,.465]:
			goods.box(Vector3(c,.60,z),Vector3(span_x*.94,.16,.016),"a07a4e")
		goods.books(Vector3(c-span_x*.42,.53,.24),span_x*.84,.24,31,.12)
		goods.books(Vector3(c-span_x*.42,.53,.38),span_x*.84,.22,32,.12)
		goods.paper(Vector3(c,.60,.476),Vector2(minf(.26,span_x*.8),.13),5,"efe6cc",1.2)
		block("百円",c,.60,.488,.085,"8a2f28",4)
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
