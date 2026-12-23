extends "res://world/districts/east/LaneShore.gd"
## 뒷골목이 바다 앞 도로로 나오는 어귀(N352·N361). 수국밭 자리에 사진의 세 건물을 세운다.
## 골목 폭 3.2 m와 도로 쪽 벽선은 기존 길 중심선과 보도 뒤끝에 맞췄고, 칸 치수는 N352·N361·N374·N378에서 읽은 추정값이다.
const EAST_TOP := Vector2(274.62,34.35)
const EAST_END := Vector2(277.45,22.50)
const SEA_END := Vector2(285.42,27.10)
const BACK_END := Vector2(282.17,32.73)
const SPLIT := Vector2(275.69,29.87)
const YARD_END := Vector2(280.30,36.10)
const WEST_END := Vector2(274.55,20.82)
const WEST_TOP := Vector2(272.03,31.25)
const BAKERY := [WEST_END,Vector2(267.88,16.97),Vector2(264.90,22.10),Vector2(267.00,30.20),WEST_TOP]
const GRADE := 2.12
const ORANGE := "orange"
const WHITE_TILE := "white_tile"
const LOAF := "loaf"
const STONE_FOOT := "pink_stone"
const PILLAR := "pillar"
const RED := "red"
const KERB := "kerb"
# 모서리에서 두 벽이 만나게 벽을 늘리는 비율: 꺾인 각도 절반의 탄젠트
const EAST_TURN := 1.34
const WEST_TURN := .75
const OLIVE := "olive"
var masonry_tool: SurfaceTool
const JOINT := "a9aaa4"
const IVORY := "d8d3c4"
const ALU := "c7c9c4"

func source(skin: String) -> Array:
	match skin:
		ORANGE:
			return ["p_mortar_spray",1.8,"dd8654"]
		WHITE_TILE:
			return ["p_mortar_spray",2.4,"f7f8f8"]
		LOAF:
			return ["p_mortar_spray",2.6,"f8f7f4"]
		STONE_FOOT:
			return ["p_conc_rough",.95,"a8937f"]
		PILLAR:
			return ["p_lithin",.9,"c4a594"]
		RED:
			return ["p_shikkui",3.2,"b0283a"]
		KERB:
			return ["p_conc_broom",1.6,"cfc8b8"]
		OLIVE:
			return ["p_shikkui",3.2,"68714a"]
	return super.source(skin)

# 골목이나 도로에서 볼 때 왼쪽 끝 a에서 오른쪽 끝 c까지의 벽
func line(a: Vector2,c: Vector2,z: float) -> float:
	var from := Vector3(a.x,z,-a.y)
	var axis := Vector3(c.x,z,-c.y)-from
	var x := axis.normalized()
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),from)
	return axis.length()

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	eatery(height)
	fish_lane(height)
	fish_front()
	bakery_lane(height)
	bakery_front(height)
	bakery_top()
	pave(height,[WEST_TOP+Vector2(-.75,3.2),WEST_TOP,WEST_END+Vector2(-.02,-.1)],[EAST_TOP+Vector2(-.05,.25),EAST_TOP,EAST_END],34.6,22.5,[Vector2(273.4,31.6),Vector2(275.7,24.0)],KERB,.03)
	apron(height)
	skins()

# --- 동쪽 ---------------------------------------------------------------

# 주황 미장의 작은 밥집. 위층은 검은 판벽이다.
func eatery(height: Callable) -> void:
	line(EAST_TOP,EAST_END,2.23)
	const TO := 4.62
	const TOP := 6.30
	clad(-.10,3.42,-.35,2.62,FACE,ORANGE)
	clad(3.42,TO,2.05,2.62,FACE,ORANGE)
	clad(-.10,TO,2.62,TOP,FACE,WOOD)
	# 둥글게 부푼 문기둥과 들어간 문
	rod(Vector3(3.40,-.30,.12),Vector3(3.40,2.60,.12),.17,"cb7848")
	quad([Vector3(3.42,-.35,FACE),Vector3(3.42,-.35,-.42),Vector3(3.42,2.05,-.42),Vector3(3.42,2.05,FACE)],[Vector2(0,.35),Vector2(.55,.35),Vector2(.55,-2.05),Vector2(0,-2.05)],ORANGE)
	b(3.84,1.0,-.44,.86,2.14,.05,"5c1622")
	b(3.66,1.22,-.405,.15,1.0,.02,"20262a")
	b(3.94,1.52,-.405,.30,.15,.012,"cfcabb")
	paint("支度中",3.94,1.52,-.395,.075,"3a3533")
	disc(Vector3(4.14,.96,-.39),.028,.05,"b8a878")
	b(3.84,-.10,-.14,.88,.16,.60,"8a857b")
	quad([Vector3(4.27,-.35,-.42),Vector3(4.27,-.35,FACE),Vector3(4.27,2.05,FACE),Vector3(4.27,2.05,-.42)],[Vector2(0,.35),Vector2(.55,.35),Vector2(.55,-2.05),Vector2(0,-2.05)],ORANGE)
	b(3.84,2.06,-.14,.9,.03,.60,"9b5432")
	# 처마처럼 나온 미장 턱
	b(2.0,2.64,.30,4.5,.10,.42,"cb7848")
	b(2.0,2.575,.26,4.5,.05,.32,"b5643a")
	# 세로 살 덧문
	for i in 22:
		b(.42+i*.082,1.36,.185,.046,1.26,.05,["3f2b22","4a3328","35241d"][i%3])
	for y: float in [.80,1.36,1.92]:
		b(1.28,y,.16,1.86,.05,.03,"30211b")
	b(1.86,1.16,.222,.26,.40,.006,"dedacd")
	b(1.86,1.24,.226,.18,.14,.006,"5a6a6c")
	# 둥근 등, 나무 간판, 칠판
	rod(Vector3(2.62,2.34,.14),Vector3(2.62,2.34,.26),.15,"e7e2d2")
	disc(Vector3(2.70,1.92,.155),.18,.04,"3d2c20")
	b(2.72,1.92,.155,.66,.25,.04,"3d2c20")
	b(2.72,1.92,.178,.60,.20,.012,"b59a62")
	paint("いそかぜ亭",2.72,1.92,.187,.105,"2b211b")
	b(2.78,1.18,.155,.46,.66,.04,"4b3a2c")
	b(2.78,1.18,.178,.40,.60,.012,"23302c")
	for i in 7:
		b(2.76+.02*(i%3),1.40-i*.072,.186,.30-.05*(i%3),.012,.004,"aeb6ac")
	b(3.22,1.86,.145,.05,.16,.012,"2f6b4e")
	# 위층: 실외기, 나팔 모양 등갓, 살창
	outdoor(2.42,2.86,.42,.86,.66)
	b(2.42,2.80,.36,1.0,.05,.44,"3c3733")
	disc(Vector3(3.38,3.02,.44),.24,.06,"8d8a7e")
	disc(Vector3(3.38,3.02,.48),.17,.05,"6b6a63")
	rod(Vector3(3.38,3.02,.14),Vector3(3.38,3.02,.42),.03,"4a4845")
	window(1.05,3.92,1.50,1.10,FACE,"33291f")
	for i in 9:
		b(.38+i*.168,3.92,.24,.03,1.16,.03,"2c231c")
	window(3.30,4.60,1.30,1.05,FACE,"33291f")
	b(2.2,5.62,.40,4.7,.05,.70,"4d4a46")
	rod(Vector3(-.10,5.60,.77),Vector3(TO+.05,5.56,.77),.045,"3a3531")
	b(2.2,TOP+.02,.10,4.7,.10,.30,"4d4a46")
	# 두 건물 사이의 골함석 조각과 전기 계량기
	clad(4.27,TO,-.35,2.05,FACE,ORANGE)
	b(4.50,1.0,.20,.26,2.4,.03,"8fa0a6")
	for i in 5:
		b(4.40+i*.05,1.0,.222,.014,2.4,.02,"a9b8bc")
	put("meter_box",4.46,1.62,.22,"b4bbbd")
	pipe([Vector3(4.56,6.2,.24),Vector3(4.56,2.7,.24),Vector3(4.44,2.4,.28),Vector3(4.44,1.84,.28)],.034,"b9bdb9")
	pipe([Vector3(4.46,1.42,.28),Vector3(4.46,.05,.28)],.020,"6b6f70")
	for k in 4:
		bar(Vector3(4.30+k*.05,2.72-k*.05,.30),Vector3(4.10+k*.12,2.44+k*.03,.42),.006,"2b2b2b")
		rod(Vector3(4.08+k*.10,2.70,.44),Vector3(4.08+k*.10,2.80,.44),.030,"d8d5c8")
	bicycle(1.35,.60,.05,"7fa3ad",height)
	# 뒤쪽 벽은 옆 건물 틈에서만 보인다.
	var w := line(BACK_END,YARD_END,2.10)
	clad(0.,w,-.4,TOP,.02,WOOD)
	roof([EAST_TOP,SPLIT,BACK_END,YARD_END],2.23+TOP,"5c5852")
	close("MouthEatery_")

func bicycle(x: float,z: float,turn: float,tint: String,height: Callable) -> void:
	put("bike_city",x,stand(x,z,height)+.02,z,tint,turn)

# 큰 흰 타일의 줄눈
func joints(x0: float,x1: float,y0: float,y1: float,z: float,holes: Array) -> void:
	var across := roundi((x1-x0)/.42)
	var up := roundi((y1-y0)/.30)
	for i in across+1:
		var x := lerpf(x0,x1,float(i)/across)
		segment(x,y0,x,y1,z,holes)
	for j in up+1:
		var y := lerpf(y0,y1,float(j)/up)
		segment(x0,y,x1,y,z,holes)

func segment(xa: float,ya: float,xb: float,yb: float,z: float,holes: Array) -> void:
	var upright := is_equal_approx(xa,xb)
	var marks := [ya if upright else xa,yb if upright else xb]
	for hole: Rect2 in holes:
		var at := xa if upright else ya
		var lo := hole.position.x if upright else hole.position.y
		var hi := hole.end.x if upright else hole.end.y
		if at>lo and at<hi:
			marks.append(hole.position.y if upright else hole.position.x)
			marks.append(hole.end.y if upright else hole.end.x)
	marks.sort()
	for i in range(0,marks.size()-1,2):
		var a: float = marks[i]
		var c: float = marks[i+1]
		if c-a<.02:
			continue
		if upright:
			b(xa,(a+c)*.5,z,.022,c-a,.008,JOINT)
		else:
			b((a+c)*.5,ya,z,c-a,.022,.008,JOINT)

# 팽팽하게 당긴 천막. from_corner·to_corner는 이웃 천막과 맞대는 끝이 앞으로 나온 만큼 더 나가는 비율이다.
func canopy(x0: float,x1: float,low_edge: float,high_edge: float,out: float,skin: String,hem: String,shade: String,from_corner:=0.,to_corner:=0.) -> void:
	var deep := out-FACE
	var long := Vector2(deep,high_edge-low_edge).length()
	var lo0 := x0-from_corner*out
	var lo1 := x1+to_corner*out
	var hi0 := x0-from_corner*(FACE+.02)
	var hi1 := x1+to_corner*(FACE+.02)
	quad([Vector3(lo0,low_edge,out),Vector3(lo1,low_edge,out),Vector3(hi1,high_edge,FACE+.02),Vector3(hi0,high_edge,FACE+.02)],[Vector2(lo0,long),Vector2(lo1,long),Vector2(hi1,0),Vector2(hi0,0)],skin)
	if from_corner==0.:
		quad([Vector3(x0,low_edge,FACE),Vector3(x0,low_edge,out),Vector3(x0,high_edge,FACE+.03),Vector3(x0,high_edge,FACE)],[Vector2(0,0),Vector2(deep,0),Vector2(.03,1),Vector2(0,1)],skin)
	if to_corner==0.:
		quad([Vector3(x1,low_edge,out),Vector3(x1,low_edge,FACE),Vector3(x1,high_edge,FACE),Vector3(x1,high_edge,FACE+.03)],[Vector2(0,0),Vector2(deep,0),Vector2(deep,1),Vector2(deep-.03,1)],skin)
	# 천 안쪽
	quad([Vector3(lo1,low_edge-.005,out-.01),Vector3(lo0,low_edge-.005,out-.01),Vector3(hi0,high_edge-.01,FACE+.005),Vector3(hi1,high_edge-.01,FACE+.005)],[Vector2(lo1,long),Vector2(lo0,long),Vector2(hi0,0),Vector2(hi1,0)],skin)
	b((lo0+lo1)*.5,low_edge-.05,out-.005,lo1-lo0,.12,.012,hem)
	rod(Vector3(lo0+.10*from_corner,low_edge-.02,out-.05),Vector3(lo1-.10*to_corner,low_edge-.02,out-.05),.020,"b9bcb8")
	var tilt := wall.basis*Basis(Vector3.RIGHT,atan2(high_edge-low_edge,deep))
	var count := maxi(1,roundi((x1-x0)/1.55))
	for i in range(1,count):
		var x := lerpf(x0,x1,float(i)/count)
		piece(wall*Vector3(x,(low_edge+high_edge)*.5+.004,(FACE+out)*.5+.004),Vector3(.030,.008,long),shade,tilt)
	for i in range(1 if from_corner>0. else 0,count if to_corner>0. else count+1):
		var x := lerpf(x0+.05,x1-.05,float(i)/count)
		bar(Vector3(x,low_edge-.02,FACE+.02),Vector3(x,low_edge-.03,out-.05),.022,"9da19e")

# 기운 천 위의 글자
func cloth_words(words: String,x: float,share: float,low_edge: float,high_edge: float,out: float,metres: float,tint: String,weight:=5) -> void:
	var lean := atan2(out-FACE,high_edge-low_edge)
	block(words,0,0,0,metres,tint,weight)
	var label := get_child(-1) as Label3D
	label.transform = wall*Transform3D(Basis(Vector3.RIGHT,-lean),Vector3(x,lerpf(low_edge,high_edge,share),lerpf(out,FACE+.02,share)))
	label.position += label.basis.z.normalized()*.014

# 생선 가게 골목 쪽(N352 H090, N361 H045·H090)
func fish_lane(height: Callable) -> void:
	line(EAST_TOP,EAST_END,GRADE)
	const FROM := 4.62
	const TOP := 6.62
	const LILAC := "aaa6a4"
	var w := EAST_TOP.distance_to(EAST_END)
	clad(FROM,w+FACE*EAST_TURN,2.20,TOP,FACE,WHITE_TILE)
	joints(FROM+.02,w-.01,2.42,TOP-.10,FACE+.006,[Rect2(7.70,3.55,1.32,.62),Rect2(6.60,2.3,.80,4.3)])
	b((FROM+w)*.5,TOP+.02,.06,w-FROM+.1,.10,.24,"b6b6b0")
	# 우묵한 뒷문
	clad(FROM,5.10,-.35,2.24,FACE,WHITE_TILE)
	quad([Vector3(5.10,-.35,FACE),Vector3(5.10,-.35,-.62),Vector3(5.10,2.24,-.62),Vector3(5.10,2.24,FACE)],[Vector2(0,.35),Vector2(.75,.35),Vector2(.75,-2.24),Vector2(0,-2.24)],WHITE_TILE)
	clad(5.10,6.60,-.35,2.24,-.62,WHITE_TILE)
	quad([Vector3(6.60,-.35,-.62),Vector3(6.60,-.35,FACE),Vector3(6.60,2.24,FACE),Vector3(6.60,2.24,-.62)],[Vector2(0,.35),Vector2(.75,.35),Vector2(.75,-2.24),Vector2(0,-2.24)],WHITE_TILE)
	b(5.85,2.26,-.25,1.52,.05,.76,"c3c2bd")
	b(6.02,1.12,-.585,.84,1.92,.05,LILAC)
	b(6.06,1.42,-.55,.34,.42,.02,"2a3032")
	b(6.02,1.98,-.55,.76,.20,.02,"39454a")
	b(6.02,1.86,-.55,.88,.05,.04,"8e8b8a")
	b(6.04,.98,-.55,.32,.05,.02,"c9cac6")
	disc(Vector3(5.70,1.04,-.54),.030,.06,"d5d5d0")
	b(5.36,1.18,-.59,.10,.16,.03,"3b3f41")
	rod(Vector3(5.34,1.92,-.61),Vector3(5.34,1.92,-.53),.075,"efece0")
	# 분홍 타일 디딤과 파란 깔개
	b(5.78,.075,.06,1.98,.19,1.36,"b98b88")
	b(5.78,.05,.745,2.0,.22,.03,"8f5f5e")
	for i in 14:
		b(4.86+i*.142,.171,.06,.006,.004,1.34,"9c7371")
	for i in 9:
		b(5.78,.171,-.55+i*.15,1.96,.004,.006,"9c7371")
	for i in 2:
		b(5.30+i*.30,.180,.42,.25,.016,.40,"3f8199")
	feet.append(wall*Vector3(4.95,0,.30))
	# 위를 지나는 굵은 흰 관과 계량기 둘
	pipe([Vector3(FROM+.05,2.44,.22),Vector3(6.70,2.36,.24)],.045,"d9dad6")
	b(4.92,1.90,.24,.20,.26,.16,"c4c8c6")
	disc(Vector3(4.92,1.96,.325),.075,.012,"e6e6df")
	pipe([Vector3(4.92,2.04,.24),Vector3(4.92,2.34,.24)],.018,"b9bcb8")
	put("meter_box",4.90,1.28,FACE+.02,"8a9193",0.,.82)
	# 함석 굴뚝: 가운데는 곧고 아래는 비스듬히 좁아진다.
	b(7.00,4.65,.36,.72,3.7,.46,"7d8486")
	for y: float in [3.0,4.1,5.2,6.3]:
		b(7.00,y,.36,.76,.05,.50,"6b7274")
	b(7.00,2.62,.35,.66,.52,.42,"767d7f")
	b(7.00,2.28,.32,.54,.26,.36,"6f7678")
	piece(wall*Vector3(7.0,3.55,.595),Vector3(.98,.02,.02),"8e9597",wall.basis*Basis(Vector3.BACK,.72))
	pipe([Vector3(6.56,6.4,.20),Vector3(6.56,2.5,.20)],.050,"6f7678")
	# 갤러리문
	clad(6.60,7.72,-.35,2.24,FACE,WHITE_TILE)
	b(7.16,.98,.15,.84,1.96,.05,"b4b4ae")
	for i in 2:
		var x := 6.955+i*.41
		b(x,.98,.185,.38,1.86,.03,"c0c0ba")
		for k in 25:
			b(x,.17+k*.066,.206,.31,.030,.016,"8f918c")
		b(x,1.02,.21,.33,.06,.02,"c0c0ba")
	disc(Vector3(7.13,1.0,.22),.028,.05,"77797a")
	fishmonger(height)
	clad(11.44,w+FACE*EAST_TURN,-.35,2.30,FACE,WHITE_TILE)
	quad([Vector3(11.44,-.35,.02),Vector3(11.44,-.35,FACE),Vector3(11.44,2.3,FACE),Vector3(11.44,2.3,.02)],[Vector2(0,.35),Vector2(.1,.35),Vector2(.1,-2.3),Vector2(0,-2.3)],WHITE_TILE)
	canopy(7.52,w,1.86,2.80,.52,RED,"8f2030","8c1f2f",0.,1.33)
	cloth_words("魚しず",8.75,.44,1.86,2.80,.52,.36,"f3efe6",7)
	cloth_words("惣菜・干もの・焼き穴子",10.95,.72,1.86,2.80,.52,.15,"f3efe6",4)
	cloth_words("磯部鮮魚店",10.95,.32,1.86,2.80,.52,.34,"f3efe6",7)
	# 2층 가로창
	window(8.36,3.86,1.16,.46,FACE,ALU)
	b(8.08,3.86,.195,.52,.42,.006,"9fb0b2")
	close("MouthFish_")

# 문을 연 생선 가게(N360, 2025년 사진). 유리 진열대와 냉장고, 나무문 앞 의자들.
func fishmonger(height: Callable) -> void:
	const CHERRY := "8f4c28"
	const DEEP := "743a1d"
	const STEEL := "b7bab7"
	var rng := RandomNumberGenerator.new()
	rng.seed = 360
	b(9.60,1.0,.12,3.84,2.2,.04,"2b2622")
	b(7.76,1.0,.20,.10,2.2,.16,"8b857a")
	b(9.60,1.99,.22,3.8,.20,.12,DEEP)
	# 진열대 뒤 창과 물건
	b(8.72,1.56,.15,1.72,.72,.02,"4a534e")
	for x: float in [7.90,8.46,9.02,9.56]:
		b(x,1.56,.17,.05,.74,.04,"a9aaa3")
	b(8.72,1.24,.26,1.74,.04,.24,STEEL)
	for i in 12:
		var h := rng.randf_range(.09,.24)
		b(7.98+i*.135,1.26+h*.5,.27+rng.randf()*.05,rng.randf_range(.07,.12),h,.08,["a43b30","d8cdb2","71543a","c9893f","e6e2d6"][i%5])
	b(8.12,1.56,.20,.26,.20,.012,"d9bd84")
	paint("本日の魚",8.12,1.58,.21,.050,"4a2f1d")
	# 유리 진열대
	b(8.49,.23,.42,1.02,.50,.56,STEEL)
	b(8.49,.03,.43,.98,.10,.56,"4a4d4b")
	b(8.49,.79,.40,1.00,.62,.50,"cfd8d6")
	b(8.49,1.12,.41,1.06,.05,.58,"c9ccc8")
	for y: float in [.50,.80]:
		b(8.49,y,.66,.98,.02,.03,"8f9694")
		for i in 6:
			b(8.08+i*.165,y+.045,.665,.14,.055,.02,"eceee9")
			b(8.08+i*.165,y+.085,.668,.11,.035,.02,["9fb2b8","c77a5e","8197a1","d9b59a"][rng.randi()%4])
	for x: float in [7.99,8.49,8.99]:
		b(x,.80,.675,.020,.62,.02,STEEL)
	# 흰 냉장고
	b(9.37,.61,.42,.62,1.20,.54,"e2e3df")
	for side: float in [-.145,.145]:
		b(9.37+side,.72,.695,.26,.84,.012,"8d9d9b")
		for k in 3:
			b(9.37+side,.42+k*.27,.703,.24,.014,.008,"dfe3e0")
			for i in 3:
				b(9.37+side+(i-1)*.075,.485+k*.27,.703,.055,.11,.006,["c9533f","e7d9a7","5b7f6b","dad8cf"][rng.randi()%4])
	b(9.37,.13,.695,.50,.14,.012,"55595a")
	b(9.37,1.17,.695,.58,.07,.012,"c4473a")
	# 나무문 세 짝
	b(10.58,1.0,.17,1.76,2.10,.06,CHERRY)
	for i in 3:
		var x := 9.99+i*.585
		b(x,1.27,.205,.44,1.12,.015,"6b5f4e")
		b(x,1.63,.212,.42,.30,.006,"8d7c60")
		b(x,1.02,.212,.40,.05,.006,"b98a55")
		b(x+.08,.90,.212,.05,.20,.006,"5a3b26")
		b(x,.38,.207,.42,.48,.02,DEEP)
		b(x-.29,1.0,.215,.05,2.0,.03,DEEP)
		disc(Vector3(x-.06,1.66,.218),.045,.006,"f0dca8")
	b(10.24,1.02,.235,.035,.34,.04,"3a3029")
	b(9.99,1.32,.216,.20,.26,.006,"e8e4d8")
	# 바닥 깔개의 물고기
	b(10.02,.030,.98,.78,.014,.60,"d6d3c9")
	for i in 11:
		var t := (i-5)/5.
		b(9.98+t*.24,.040,.98,.050,.006,.36*sqrt(maxf(.06,1.-t*t)),"26272a")
	b(10.29,.040,.98,.05,.006,.24,"26272a")
	b(10.24,.040,.98,.07,.006,.10,"26272a")
	b(9.80,.044,.93,.03,.006,.03,"d6d3c9")
	# OPEN 판, 칠판을 올린 걸상 둘, 차림판, 의자 둘
	b(10.56,.12,.66,.30,.17,.03,"211d1a")
	block("OPEN",10.56,.12,.678,.085,"efe9da",3)
	for i in 2:
		var x := 10.86+i*.36
		b(x,.44,.42,.30,.045,.28,["8a5a38","9c3f38"][i])
		for lx: float in [-.11,.11]:
			for lz: float in [-.10,.10]:
				b(x+lx,.21,.42+lz,.03,.43,.03,"6e452b")
		b(x,.62,.36,.24,.30,.02,"5d3d28")
		b(x,.62,.372,.20,.25,.01,"242b29")
		for k in 4:
			b(x-.01,.70-k*.05,.379,.13-.02*(k%2),.010,.004,"b9c0b6")
	b(11.56,.62,.27,.44,.92,.03,"7a5233")
	b(11.56,.64,.288,.38,.80,.012,"d8cfae")
	for i in 6:
		b(11.47+(i%2)*.18,.90-(i/2)*.22,.297,.15,.13,.006,["a86a45","c3a05f","7f8c72"][i%3])
	for i in 2:
		var x := 11.30+i*.58
		b(x,.45,.66,.40,.045,.38,"c9b49b")
		b(x,.45,.66,.42,.025,.40,"3b3634")
		b(x,.74,.46,.40,.16,.025,"8a5f3c")
		for lx: float in [-.18,.18]:
			bar(Vector3(x+lx,0.,.84),Vector3(x+lx,.44,.80),.022,"2f2d2c")
			bar(Vector3(x+lx,0.,.44),Vector3(x+lx,.82,.45),.022,"2f2d2c")
	b(12.02,1.18,.23,.20,.30,.16,"2b3436")
	b(12.02,1.24,.315,.13,.03,.006,"8fa39f")
	for at: Vector2 in [Vector2(8.25,.42),Vector2(8.75,.42),Vector2(9.37,.42),Vector2(11.04,.42),Vector2(11.30,.60),Vector2(11.88,.60)]:
		stand(at.x,at.y,height)

# 바다 쪽 흰 앞면(N374 H315, N378 H000)
func fish_front() -> void:
	var w := line(EAST_END,SEA_END,GRADE)
	const TOP := 6.62
	const LIFT := .20
	clad(-FACE*EAST_TURN,w+FACE,-.35,TOP,FACE,WHITE_TILE)
	joints(.02,w-.02,3.18,TOP-.10,FACE+.006,[Rect2(2.95,4.12,2.2,1.6),Rect2(6.45,3.98,1.95,1.75)])
	b(w*.5,TOP+.02,.06,w+.2,.10,.24,"b6b6b0")
	# 넓은 나무 틀 창. 안쪽에 진열이 비친다.
	b(4.15,1.38+LIFT,.15,4.70,1.06,.06,"5b3422")
	b(4.15,1.38+LIFT,.19,4.54,.94,.02,"38474a")
	for x: float in [1.86,2.62,4.68,6.44]:
		b(x,1.38+LIFT,.205,.08,1.0,.05,"6d4028")
	b(4.15,.84+LIFT,.24,4.86,.08,.18,"6d4028")
	var rng := RandomNumberGenerator.new()
	rng.seed = 374
	for i in 16:
		var h := rng.randf_range(.12,.34)
		b(2.8+i*.225,.92+LIFT+h*.5,.206,rng.randf_range(.10,.18),h,.008,["a8533f","c9b48a","7f8d84","b98a56"][i%4])
	disc(Vector3(.98,1.30+LIFT,.16),.27,.03,"46392e")
	disc(Vector3(.98,1.30+LIFT,.18),.22,.03,"8a7a5c")
	block("魚",.98,1.30+LIFT,.20,.22,"2c241d",5)
	paint("いそべの台所",.98,1.70+LIFT,.15,.10,"55483a")
	# 벽돌 띠와 화분
	for i in 22:
		b(1.75+i*.245,.02+LIFT,.24,.235,.12,.22,["8f5a45","a06a52","7f4e3d"][i%3])
	for item: Array in [[1.35,.30],[1.78,.36],[6.55,.34],[6.95,.30]]:
		put("pot_geranium" if item[1]>.32 else "pot_shrub",item[0],.04+LIFT,.42,"ffffff",item[0]*2.3,.80 if item[1]>.32 else .52)
	# 오른쪽 셔터와 계량기
	b(7.72,1.12+LIFT,.14,1.36,2.24,.04,SHADE)
	shutter(7.06,1.32,LIFT-.02,1.66+LIFT,"0#c2bfb4",.17)
	b(7.72,1.78+LIFT,.31,1.4,.20,.03,"9a958c")
	put("meter_box",8.72,1.60+LIFT,FACE+.02,"efe9da")
	pipe([Vector3(8.72,1.38+LIFT,.22),Vector3(8.72,.1,.22)],.022,"b9b6aa")
	pipe([Vector3(9.02,6.4,.22),Vector3(9.02,.1,.22)],.046,"cfcdc4")
	canopy(0.,8.62,1.86,2.80,.52,RED,"8f2030","8c1f2f",1.33,0.)
	cloth_words("惣菜・焼き穴子・干もの",3.7,.74,1.86,2.80,.52,.19,"f3efe6",4)
	cloth_words("鮮魚卸　磯部鮮魚店",3.7,.34,1.86,2.80,.52,.32,"f3efe6",7)
	# 2층 창. 오른쪽은 액자처럼 나왔다.
	window(4.05,4.92,2.0,1.42,FACE,ALU)
	for x: float in [3.38,4.72]:
		b(x,4.92,.20,.62,1.36,.008,"c9c3b4")
	b(7.42,4.86,.24,1.78,1.58,.30,"cfd0cb")
	b(7.42,4.86,.395,1.56,1.34,.012,"3f4b4e")
	b(7.42,4.86,.41,.05,1.34,.02,"dcdcd6")
	b(7.02,4.66,.402,.70,.90,.008,"8d938a")
	b(7.42,5.70,.34,1.98,.06,.44,"8f918c")
	close("MouthFront_")
	w = line(SEA_END,BACK_END,GRADE)
	clad(-FACE,w+FACE,-.35,TOP,FACE,WHITE_TILE)
	window(2.2,4.7,1.2,1.0,FACE,ALU)
	window(4.6,1.7,.8,.7,FACE,ALU)
	w = line(BACK_END,SPLIT,GRADE)
	clad(0.,w,-.35,TOP,.0,WHITE_TILE)
	roof([EAST_END,SEA_END,BACK_END,SPLIT],GRADE+TOP,"a5a49c")
	close("MouthSide_")

# 평지붕. 위에서도 비어 보이지 않게 덮는다.
func roof(corners: Array,y: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := PackedVector2Array(corners)
	var ids := Geometry2D.triangulate_polygon(flat)
	for i in range(0,ids.size(),3):
		var tri := [flat[ids[i]],flat[ids[i+1]],flat[ids[i+2]]]
		# 북쪽을 -z로 뒤집으므로 위에서 시계 방향이 되게 맞춘다.
		if (tri[1]-tri[0]).cross(tri[2]-tri[0])>0.:
			tri.reverse()
		for p: Vector2 in tri:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(p.x,y,-p.y))
	var mat := part_material(tint)
	(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(mat)
	var node := MeshInstance3D.new()
	node.name = "MouthRoof"
	node.mesh = tool.commit()
	add_child(node)

# --- 서쪽 ---------------------------------------------------------------

# 창틀이 가는 네 칸 창
func panes(x: float,y: float,w: float,h: float,count: int) -> void:
	b(x,y,.15,w+.10,h+.10,.05,ALU)
	b(x,y,.18,w,h,.02,"47565b")
	for i in range(1,count):
		b(x-w*.5+w*i/count,y,.20,.05,h,.03,ALU)
	b(x,y-h*.12,.198,w,.04,.026,ALU)
	b(x+w*(.5-.5/count),y+h*.1,.192,w/count-.06,h*.72,.004,"8d8573")
	b(x,y-h*.5-.07,.22,w+.2,.05,.18,"b5a57f")

func railing(x: float,y: float,w: float,high: float) -> void:
	var count := roundi(w/.125)
	for i in count+1:
		b(x-w*.5+w*i/count,y+high*.5,.36,.022,high,.022,"e2e2dc")
	for v: float in [.03,high]:
		b(x,y+v,.36,w+.06,.04,.04,"e2e2dc")
	for side: float in [-.5,.5]:
		b(x+side*w,y+high,.25,.03,.03,.24,"e2e2dc")

# 4층 크림색 건물의 골목 쪽(N352 H225·H270, N361 H270)
func bakery_lane(height: Callable) -> void:
	var w := line(WEST_END,WEST_TOP,GRADE)
	const TOP := 11.60
	clad(-FACE*WEST_TURN,5.72,.48,TOP,FACE,LOAF)
	clad(-(FACE+.01)*WEST_TURN,.26,.50,2.10,FACE+.01,PILLAR)
	clad(5.72,w+.10,-.35,TOP,FACE,LOAF)
	clad(-.19*WEST_TURN,5.72,-.35,.50,.19,STONE_FOOT)
	stones(-.14,5.72,.0,.49,.19,361)
	b(2.80,.52,.19,5.90,.06,.16,"cfc0a4")
	# 진열창 둘과 골진 기둥
	b(1.08,1.27,.15,1.60,1.50,.05,IVORY)
	b(1.08,1.27,.185,1.48,1.38,.02,"cfcabb")
	tree_mark(Vector3(1.10,1.44,.205),.16)
	block("麦ふね製パン",1.10,1.18,.206,.115,"2f6b45",4)
	notices(.44,1.72,.64,.98,361)
	bay(1.90,2.44,.52,2.10,FACE,.17,PILLAR)
	b(4.05,1.27,.15,3.16,1.50,.05,IVORY)
	b(4.05,1.27,.185,3.04,1.38,.02,"2f3a3d")
	for x: float in [3.52,4.62]:
		b(x,1.27,.205,.06,1.40,.04,IVORY)
	b(5.09,1.28,.21,.86,.035,.02,IVORY)
	notices(2.62,3.42,.66,1.66,352)
	b(3.98,1.50,.20,.52,.72,.006,"c8a24d")
	b(3.98,1.60,.204,.44,.34,.006,"f0e3c0")
	for i in 3:
		disc(Vector3(3.85+i*.13,1.57+.045*(i%2),.209),.075,.004,"9a5a2c")
		disc(Vector3(3.84+i*.13,1.585+.045*(i%2),.212),.052,.004,"c98a48")
	paint("くるみパン",3.98,1.80,.206,.075,"5a2f1c")
	paint("毎週水・土曜日\n十時ごろ焼き上がり",3.98,1.30,.206,.042,"4b3a2c")
	bay(5.62,5.76,.52,2.10,FACE,.17,PILLAR)
	# 천막, 초록 띠, 난간 창
	canopy(0.,6.02,1.88,2.66,.60,OLIVE,"59613f","555d3d",.75,0.)
	b(2.9,2.84,.21,5.98,.28,.20,"5f7049")
	b(2.9,3.0,.23,6.02,.05,.26,"d9d9d2")
	for level_up: float in [0.,2.75,5.50]:
		panes(2.02,4.08+level_up,1.46,1.70,2)
		railing(2.02,3.10+level_up,1.70,.82)
		panes(4.42,4.08+level_up,2.40,1.70,3)
		railing(4.42,3.10+level_up,2.62,.82)
		panes(7.70,4.34+level_up,3.10,1.20,3)
		if level_up>0.:
			b(w*.5,3.18+level_up,.17,w,.12,.10,"b99a63")
	# 온수기, 우편함, 노란 배관
	put("heater",6.86,.72,FACE+.02)
	disc(Vector3(6.76,2.12,.18),.09,.10,"77797a")
	b(7.42,1.92,.18,.18,.26,.10,"d3c39c")
	b(7.42,1.52,.18,.16,.20,.10,"d3c39c")
	b(7.36,.98,.20,.20,.32,.14,"44677c")
	b(7.36,1.18,.19,.22,.10,.10,"b98464")
	const DUCT := "cdb98a"
	pipe([Vector3(6.20,.62,.22),Vector3(7.72,.40,.22)],.034,DUCT)
	pipe([Vector3(6.32,-.02,.24),Vector3(6.32,1.12,.24),Vector3(6.54,1.12,.26)],.034,DUCT)
	pipe([Vector3(7.12,1.12,.26),Vector3(7.26,1.12,.24),Vector3(7.26,2.02,.24)],.034,DUCT)
	pipe([Vector3(6.02,6.0,.20),Vector3(6.02,.36,.20)],.045,DUCT)
	pipe([Vector3(7.70,11.3,.21),Vector3(7.70,.0,.21)],.050,DUCT)
	for x: float in [7.20,7.56]:
		put("meter_gas",x,-.04,FACE+.02,"f2ede0",0.,.86)
	b(6.10,.28,.20,.24,.50,.02,"e2dfd2")
	paint("駐輪ご遠慮\nください",6.10,.32,.214,.060,"4a5a6a")
	# 초록 문
	const FLOOR_UP := .08
	b(8.30,1.10+FLOOR_UP,.16,1.02,2.20,.06,"1f6b3c")
	b(8.30,.98+FLOOR_UP,.20,.86,1.88,.03,"2a8a4d")
	for y: float in [.52,1.40]:
		b(8.30,y+FLOOR_UP,.219,.66,.70,.012,"247c44")
	b(8.30,2.10+FLOOR_UP,.20,.92,.05,.05,"1f6b3c")
	b(8.26,1.46+FLOOR_UP,.232,.40,.50,.008,"e4dcc4")
	tree_mark(Vector3(8.26,1.42+FLOOR_UP,.238),.10)
	paint("麦ふね製パン",8.26,1.60+FLOOR_UP,.238,.050,"4b3a2c")
	b(7.92,.94+FLOOR_UP,.24,.05,.20,.05,"c9cac6")
	# 열린 계단 입구
	b(9.18,1.08+FLOOR_UP,.12,.74,2.16,.04,"241f1c")
	for i in 5:
		b(9.18,.10+FLOOR_UP+i*.19,.150-.004*i,.58,.03,.012,"6f695f")
	b(9.18,1.96+FLOOR_UP,.16,.66,.28,.02,"5b6a6d")
	for x: float in [8.86,9.52]:
		b(x,1.08+FLOOR_UP,.19,.10,2.20,.12,"dcd9e0")
	b(9.18,2.20+FLOOR_UP,.19,.76,.08,.12,"dcd9e0")
	b(8.90,1.20+FLOOR_UP,.26,.16,.24,.012,"8a3b6b")
	paint("立入\n禁止",8.90,1.20+FLOOR_UP,.270,.065,"f0e6ee")
	b(8.66,-.02,.42,1.92,.18,.62,"8d8a81")
	feet.append(wall*Vector3(7.95,0,.42))
	feet.append(wall*Vector3(8.66,0,.42))
	feet.append(wall*Vector3(9.37,0,.42))
	disc(Vector3(8.72,2.42,.24),.07,.10,"b9bcb8")
	disc(Vector3(8.92,2.42,.24),.07,.10,"b9bcb8")
	# 전기 계량기 넷과 위로 모이는 관
	b(10.02,2.52,.24,.52,.34,.22,"cbb98e")
	for i in 2:
		for j in 2:
			var at := Vector3(9.86+i*.32+j*.03,2.04-j*.52,.26)
			put("meter_box",at.x,at.y,.15,"ead9b2")
	for i in 5:
		pipe([Vector3(9.78+i*.11,9.0-i*.9,.21),Vector3(9.78+i*.11,2.66,.21)],.030,DUCT)
	for i in 2:
		pipe([Vector3(9.92+i*.2,1.30,.22),Vector3(9.92+i*.2,.0,.22)],.036,DUCT)
	pipe([Vector3(7.80,2.72,.20),Vector3(8.40,2.90,.20),Vector3(9.70,2.80,.20)],.026,DUCT)
	pipe([Vector3(6.10,3.62,.20),Vector3(9.70,3.30,.20)],.034,DUCT)
	pipe([Vector3(7.90,3.90,.20),Vector3(9.60,3.72,.20)],.040,DUCT)
	bicycle(6.75,.62,-.06,"b03a34",height)
	put("scooter",1.05,stand(1.05,.52,height),.52,"c3c8cb",PI+.10)
	stand(.45,.50,height)
	stand(1.65,.50,height)
	ivy(w,height)
	close("MouthBakery_")

# 모서리가 둥근 막돌을 켜마다 크기를 달리해 붙인 벽. 돌 사이로 줄눈이 보인다.
func stones(x0: float,x1: float,y0: float,y1: float,z: float,seed_index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_index
	if not masonry_tool:
		masonry_tool = SurfaceTool.new()
		masonry_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := y0
	while y<y1-.03:
		var high := rng.randf_range(.10,.185)
		if y1-y-high<.08:
			high = y1-y
		var x := x0
		while x<x1-.02:
			var w := minf(rng.randf_range(.13,.38),x1-x)
			if x1-x-w<.08:
				w = x1-x
			var tint := Color(["d9ae8e","e4c3a2","c99a7c","dcb898","cfa68c","e8cfb4","b98f78","cdb193"][rng.randi()%8])
			# 넓은 켜의 짧은 돌은 가끔 위아래 둘로 나눈다.
			if high>.14 and w<.26 and rng.randf()<.5:
				pebble(x,y,w,high*.5,z,tint,rng)
				pebble(x,y+high*.5,w,high*.5,z,tint.lerp(Color("e8d3bb"),.4),rng)
			else:
				pebble(x,y,w,high,z,tint,rng)
			x += w
		y += high

func pebble(x: float,y: float,w: float,h: float,z: float,tint: Color,rng: RandomNumberGenerator) -> void:
	const SIDES := 14
	var middle := Vector3(x+w*.5,y+h*.5,z)
	var half := Vector2(w,h)*.5-Vector2.ONE*.002
	var out := rng.randf_range(.030,.055)
	var rings := []
	for ring: Array in [[1.,0.],[.96,.55],[.80,.92]]:
		var points := []
		for k in SIDES:
			var angle := TAU*k/SIDES
			var c := cos(angle)
			var s := sin(angle)
			var wobble: float = 1.-.07*absf(sin(angle*2.5+x*31.+y*17.))
			points.append(middle+Vector3(signf(c)*pow(absf(c),.32)*half.x*ring[0]*wobble,signf(s)*pow(absf(s),.32)*half.y*ring[0]*wobble,out*ring[1]))
		rings.append(points)
	masonry_tool.set_smooth_group(0)
	var faces := []
	for r in 2:
		for k in SIDES:
			var n := (k+1)%SIDES
			faces.append_array([rings[r][k],rings[r+1][n],rings[r][n],rings[r][k],rings[r+1][k],rings[r+1][n]])
	var top := middle+Vector3(rng.randf_range(-.2,.2)*half.x,rng.randf_range(-.2,.2)*half.y,out)
	for k in SIDES:
		faces.append_array([rings[2][k],top,rings[2][(k+1)%SIDES]])
	for p: Vector3 in faces:
		masonry_tool.set_color(tint)
		masonry_tool.add_vertex(wall*p)

func skins() -> void:
	if masonry_tool:
		painted_mesh(masonry_tool,"MouthStones")
		masonry_tool = null
	super.skins()

func tree_mark(at: Vector3,r: float) -> void:
	for k: Array in [[0.,.35,.62],[-.55,.0,.50],[.55,.0,.50],[0.,.0,.60]]:
		disc(at+Vector3(k[0]*r,k[1]*r+r*.4,0),r*k[2],.004,"2f7a4b")
	b(at.x,at.y-r*.32,at.z,r*.22,r*.6,.004,"2f7a4b")

# 유리에 붙인 지어낸 동네 안내지. 크기와 기울기가 조금씩 다르다.
func notices(x0: float,x1: float,y0: float,y1: float,seed_index: int) -> void:
	const CELLS := [Vector2i(0,1),Vector2i(2,2),Vector2i(1,2),Vector2i(4,3),Vector2i(4,4),Vector2i(5,2),Vector2i(3,2),Vector2i(1,1),Vector2i(1,4)]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_index
	var across := roundi((x1-x0)/.25)
	var up := maxi(1,roundi((y1-y0)/.33))
	for j in up:
		for i in across:
			if up>1 and rng.randf()<.18:
				continue
			var x := lerpf(x0,x1,(i+.5)/across)+rng.randf_range(-.025,.025)
			var y := lerpf(y0,y1,(j+.5)/up)+rng.randf_range(-.03,.03)
			var w := rng.randf_range(.15,.215)
			flyer(x,y,.199+.0015*((i+j)%3),w,w*1.41,CELLS[(i*2+j*5+seed_index)%CELLS.size()],rng.randf_range(-.035,.035))

# 배관을 타고 오르는 담쟁이. 북쪽 이웃과의 틈을 덮는다.
func ivy(w: float,height: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 352
	for i in 520:
		var up := rng.randf()
		var y := up*up*4.2
		var spread := .52*(1.-up*.45)
		var x := w-.06-absf(rng.randfn())*spread*.52
		if x<9.62:
			continue
		var tilt := wall.basis*Basis.from_euler(Vector3(rng.randf_range(-.7,.5),rng.randf_range(-.7,.7),rng.randf()*TAU))
		var size := rng.randf_range(.05,.10)
		piece(wall*Vector3(x,y,.16+rng.randf()*.20*(1.-up*.5)),Vector3(size,size*.92,.004),["3f5f3c","557a4c","2f4a30","7f9477"][i%4],tilt)
	stand(w-.35,.30,height)

# 도로 쪽 앞면(N378 H315)
func bakery_front(height: Callable) -> void:
	var w := line(BAKERY[1],WEST_END,GRADE)
	const TOP := 11.60
	const LIFT := .20
	clad(-FACE,w+FACE*WEST_TURN,-.35,TOP,FACE,LOAF)
	clad(7.40,w+(FACE+.01)*WEST_TURN,.82,2.10,FACE+.01,PILLAR)
	# 정류장 지붕에 가리지 않게 문을 동쪽으로 조금 옮겼다.
	b(2.72,.90+LIFT,.15,.92,1.90,.05,"cfc4a6")
	b(2.72,.90+LIFT,.185,.74,1.74,.02,"3b4442")
	b(2.72,1.34+LIFT,.20,.26,.16,.006,"e9e6da")
	b(2.42,1.02+LIFT,.215,.03,.44,.05,"b9b9b2")
	b(3.52,1.36+LIFT,.155,.58,.66,.03,"c9b08a")
	tree_mark(Vector3(3.52,1.40+LIFT,.176),.13)
	paint("麦ふね製パン",3.52,1.16+LIFT,.176,.070,"3f3327")
	b(5.42,1.26+LIFT,.15,2.90,1.16,.05,IVORY)
	b(5.42,1.26+LIFT,.185,2.78,1.04,.02,"37464a")
	for x: float in [4.92,5.92]:
		b(x,1.26+LIFT,.205,.05,1.06,.04,IVORY)
	notices(4.12,6.70,.80+LIFT,1.22+LIFT,378)
	clad(3.95,w+.19*WEST_TURN,-.35,.62+LIFT,.19,STONE_FOOT)
	stones(3.95,w+.14,.16,.62+LIFT,.19,378)
	b(5.87,.65+LIFT,.20,3.72,.07,.18,"cfc0a4")
	bay(6.92,7.40,.66+LIFT,2.10,FACE,.18,PILLAR)
	canopy(-.02,w,1.88,2.66,.60,OLIVE,"59613f","555d3d",0.,.75)
	cloth_words("麦ふね製パン",3.30,.45,1.88,2.66,.60,.32,"f1ecdc",7)
	b(w*.5,2.84,.21,w,.28,.20,"5f7049")
	b(w*.5,3.0,.23,w+.04,.05,.26,"d9d9d2")
	for level_up: float in [0.,2.75,5.50]:
		panes(3.55,4.14+level_up,3.90,1.72,4)
		railing(3.55,3.16+level_up,4.10,.84)
		b(w*.5,5.42+level_up,.30,w,.16,.34,"ddd6c4")
	outdoor(6.36,3.14,.40,.80,.62)
	# 처마 없는 세로 물받이와 모서리 석물
	pipe([Vector3(7.52,11.3,.22),Vector3(7.52,.1,.22)],.050,"d9ccaa")
	b(7.24,.34,.44,.42,.68,.38,"8f5f45")
	b(7.24,.70,.44,.46,.08,.42,"b7a68c")
	b(7.24,1.12,.44,.26,.76,.20,"55595a")
	feet.append(wall*Vector3(7.24,.2,.44))
	close("MouthSea_")
	for i in range(1,4):
		var long := line(BAKERY[i+1],BAKERY[i],GRADE)
		clad(-FACE,long+FACE,-.35,TOP,FACE,LOAF)
		if i<3:
			for level_up: float in [0.,2.75,5.50]:
				window(long*.35,4.5+level_up,1.3,1.1,FACE,ALU)
				window(long*.72,4.6+level_up,.8,.8,FACE,ALU)
	close("MouthRear_")

func bakery_top() -> void:
	const TOP := 11.60
	roof(BAKERY,GRADE+TOP-.12,"a8a393")
	for i in BAKERY.size():
		var w := line(BAKERY[(i+1)%5] if i>0 else BAKERY[1],BAKERY[i] if i>0 else BAKERY[0],GRADE+TOP)
		b(w*.5,.02,.04,w+.2,.14,.30,"d9c79c")
		for k in roundi(w/1.1)+1:
			b(k*w/roundi(w/1.1),.55,-.10,.035,1.0,.035,"c9cac4")
		for y: float in [.35,.70,1.05]:
			b(w*.5,y,-.10,w,.035,.035,"c9cac4")
	close("MouthTop_")

# --- 바닥 ---------------------------------------------------------------

# 비스듬한 도로 끝까지 판석을 채운다.
func apron(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var cache := {}
	for i in 5:
		var a := WEST_END.lerp(EAST_END,i/5.)
		var c := WEST_END.lerp(EAST_END,(i+1)/5.)
		var row := []
		# 윗변은 앞 구간이 끝난 y 22.5
		for p: Vector2 in [a,c,Vector2(lerpf(274.14,277.45,(i+1)/5.),22.5),Vector2(lerpf(274.14,277.45,i/5.),22.5)]:
			row.append(Vector3(p.x,level(Vector2(p.x,-p.y),height,cache)+.052,-p.y))
		quad(row,[a,c,Vector2(row[2].x,22.5),Vector2(row[3].x,22.5)],SLAB)
