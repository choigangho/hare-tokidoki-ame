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
			"B2500": lit_row(face(house,0,3.22))
			"B2526": board_front(face(house,0,3.20))
			"B2527":
				face(house,4,3.12)
				proud()
				tile_shop()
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
