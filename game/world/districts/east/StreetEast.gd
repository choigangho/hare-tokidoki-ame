extends "res://world/districts/east/HighStreet.gd"
## N269·N265 둘레 본통 가게. 칸 나눔과 높이는 두 지점의 수평 사진 벽 밑선에서 쟀다(눈높이 1.5 m 가정).
## 간판은 크기와 자리만 두고 글자·문장·약국 표시는 비운다. 전단과 세워 둔 물건은 넣지 않았다.
const CREAM := "2#cfc7b3"
const OAK := "8a6136"
const BLANK := "dcdad2"
const DARKWOOD := "4c3527"
const SAGE := "4f8f78"
const WHITE_BAR := "cfccc2"

func build(world: Dictionary,village: Node3D,_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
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
	b(3.30,.98,.08,1.56,1.94,.03,PANE)
	for x: float in [2.52,3.30,4.08]:
		b(x,.98,.13,.07,1.96,.07,"aeb1ad")
	b(3.30,1.93,.13,1.62,.07,.07,"aeb1ad")
	shutter(4.18,2.54,.0,1.94,SHUTTER,.11)
	b(w*.5+.45,2.14,.34,w-1.45,.30,.58,"eceee6")
	b(w*.5+.45,1.97,.34,w-1.42,.04,.60,"9b9d97")
	b(3.45,2.60,.36,2.02,.58,.10,"e4e4da")
	for x: float in [2.02,4.92]:
		b(x,2.55,.35,.82,.48,.08,"4a8a66")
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
	close("Lit_")

# 북쪽 좁은 집: 큰 빈 간판 두른 앞면
func board_front(w: float) -> void:
	b(w*.5,1.0,.05,w+.04,2.2,.10,"2#a39a86")
	b(w*.5,4.30,.05,w+.04,2.4,.10,"6#b9b19c")
	b(w*.5,5.52,.08,w+.10,.08,.20,"8d8776")
	for i in 2:
		shutter(.34+i*1.58,1.58,.0,1.96,STEEL,.11)
	b(w*.5,2.72,.20,w-.10,1.38,.30,"d9d0ae")
	b(w*.5,2.40,.36,w-.12,.26,.02,"3f6ea6")
	b(w*.5,3.43,.21,w-.06,.05,.34,"a49c80")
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
	b(2.94,3.42,.12,1.62,1.20,.03,"a99c7e")
	b(2.94,3.42,.15,.05,1.20,.05,DARKWOOD)
	frame(2.94,3.42,2.04,1.64,.22,.20,DARKWOOD)
	for item: Array in [[1.22,1.36],[4.50,1.02]]:
		rails(item[0],3.66,item[1],1.56,.20,.085,.030,WHITE_BAR)
		b(item[0],2.83,.20,item[1]+.10,.12,.26,DARKWOOD)
		b(item[0],4.42,.18,item[1],.04,.06,WHITE_BAR)
	b(.52,3.10,.62,.46,.86,.86,"3f3029")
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
	close("Black_")
