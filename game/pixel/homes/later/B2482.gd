extends "res://pixel/homes/Home.gd"
## 광장에서 학교 쪽으로 오르는 좁은 길 어귀의 서예 교실 夕坂書道教室. 그을린 널벽에 붉은 갈색 기와를 얹은 좁고 긴 이층집이다.
## 남쪽 끝은 광장 위의 돌 축대에 서서 큰 창으로 상점가와 바다를 보고, 북쪽은 오르는 길에 반쯤 묻혔다. 교실은 B2482_room.gd 가 짓는다.
## 자리는 집 안쪽 좌표다: +x 남쪽(광장), +z 서쪽(길), y 0 이 현관 앞. 길은 북쪽 끝에서 1.1 m 높고 남쪽 끝에서 0.9 m 낮다.
const AT := Vector3(-6.58,10.05,-73.42)
const TURN := Basis(Vector3(0,0,1),Vector3.UP,Vector3(-1,0,0))
const E := 5.08      # 집 길이의 반
const D := 4.55      # 집 깊이
const EAVE := 5.75

func build(village: RefCounted,_spec: Dictionary) -> void:
	tile = "bs_tile"
	knob = "bs_round"
	dark = "bs_dark"
	wood = "bs_wood"
	begin(village,Transform3D(TURN,AT))
	terrace()
	body()
	roofs()
	front()
	flanks()
	garden()
	finish("res://pixel/homes/B2482_room.gd")

# ---- 축대와 앞마당
func terrace() -> void:
	for r: Array in [[.28,2.65,-.05,1.82],[2.65,3.65,-.05,2.32],[3.65,5.2,-.05,2.92]]:
		town.face("bw_sand",Vector3(r[0],0,r[2]),Vector3.RIGHT,Vector3.BACK,Vector2(r[1]-r[0],r[3]-r[2]),Vector2(r[0]+6.,r[2]+14.))
	town.face("bw_sand",Vector3(5.1,0,-4.7),Vector3.RIGHT,Vector3.BACK,Vector2(1.25,7.6),Vector2(3.,2.))
	town.face("bs_stone",Vector3(6.36,.02,2.94),Vector3.FORWARD,Vector3(.05,-1,0),Vector2(7.7,2.3))
	var line := [Vector3(2.2,.02,1.80),Vector3(3.62,.02,2.36),Vector3(4.4,.02,2.94),Vector3(6.36,.02,2.94)]
	for i in 3:
		var way: Vector3 = line[i+1]-line[i]
		town.face("bs_stone",line[i],way.normalized(),Vector3.DOWN,Vector2(way.length(),2.3),Vector2(i*1.7,0))
		bit("bw_step",(line[i]+line[i+1])*.5+Vector3(0,-.02,-.10),Vector3(way.length()+.08,.12,.26),-atan2(way.z,way.x))
	bit("bw_step",Vector3(6.25,0,-.88),Vector3(7.7,.10,.26),PI*.5)
	for i in 6:      # 축대의 모서리돌
		var a := Vector3(6.40,.02-.40*i,2.98)
		var long: float = [.70,.80,.62][i%3]
		var x: float = long if i%2 else .40
		var z: float = .40 if i%2 else long
		town.face("bw_quoin%d"%(i%3),a+Vector3.LEFT*x,Vector3.RIGHT,Vector3.DOWN,Vector2(x,.40),Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("bw_quoin%d"%(i%3),a,Vector3.FORWARD,Vector3.DOWN,Vector2(z,.40),Vector2.ZERO,null,Vector2i.ONE,true)
	# 축대 끝의 나무 난간
	for z: float in [2.74,1.5,.2,-1.1,-2.4,-3.7,-4.6]:
		bit(dark,Vector3(6.22,.08,z),Vector3(.08,.82,.08))
	for x: float in [5.3,4.45]:
		bit(dark,Vector3(x,.08,2.76),Vector3(.08,.82,.08))
	for y: float in [.46,.84]:
		bit(wood,Vector3(6.22,y,-.94),Vector3(7.4,.06,.05),PI*.5)
		bit(wood,Vector3(5.32,y,2.76),Vector3(1.82,.06,.05))

# ---- 몸채
func body() -> void:
	var windows := [[.58,2.38,1.40,2.32],[2.88,4.68,1.40,2.32],[5.53,7.33,0.,2.10],[8.10,9.50,1.05,2.25]]
	wall("bs_board",Vector3(-E,0,0),Vector3.RIGHT,Vector2(E*2.,EAVE),windows)
	wall("bs_board",Vector3(E,0,0),Vector3.FORWARD,Vector2(D,EAVE),[[.85,3.70,1.0,2.35]])
	wall("bs_board",Vector3(E,-.4,-D),Vector3.LEFT,Vector2(E*2.,EAVE+.4))
	wall("bs_board",Vector3(-E,0,-D),Vector3.BACK,Vector2(D,EAVE))
	for x: float in [-E,E]:
		hull.corner("bs_board",[Vector3(x,EAVE,-D),Vector3(x,EAVE,0),Vector3(x,7.0,-D*.5)],Vector3.BACK if x<0. else Vector3.FORWARD,Vector3.UP)
		bit("bw_case",Vector3(x+signf(x)*.03,6.0,-D*.5),Vector3(.55,.50,.05),PI*.5)
	# 길에 묻힌 쪽은 돌 밑단이 한 단씩 높다
	for k: Array in [[-5.14,-2.62,1.24],[-2.62,.30,.74],[2.40,5.14,.26]]:
		var w: float = k[1]-k[0]
		bit("bs_stone",Vector3((k[0]+k[1])*.5,-.5,-.02),Vector3(w,k[2]+.5,.20))
		bit("bw_step",Vector3((k[0]+k[1])*.5,k[2],0),Vector3(w,.05,.22))
	bit("bs_stone",Vector3(E-.02,-.3,-D*.5),Vector3(D+.1,.56,.20),PI*.5)
	bit("bs_stone",Vector3(-E+.02,-.3,-D*.5),Vector3(D+.1,1.9,.20),PI*.5)
	# 널을 누르는 세로대, 모서리 기둥, 층을 가르는 띠
	for i in 11:
		var x := -E+i*E*.2
		if i in [0,10]:
			bit(dark,Vector3(x,0,0),Vector3(.15,EAVE,.15))
		else:
			bit(dark,Vector3(x,2.86,.02),Vector3(.05,EAVE-2.86,.035))
	for z: float in [-D,-D*.75,-D*.5,-D*.25]:
		bit(dark,Vector3(E+.02,2.7,z),Vector3(.035 if z>-D else .15,EAVE-2.7,.05 if z>-D else .15))
	bit(dark,Vector3(0,2.72,.02),Vector3(E*2.,.14,.08))
	bit(dark,Vector3(E+.02,2.72,-D*.5),Vector3(D,.14,.08),PI*.5)

func roofs() -> void:
	var m := -D*.5
	tiles(Vector3(-E-.5,EAVE-.12,.62),Vector3(E+.5,EAVE-.12,.62),Vector3(E+.5,7.12,m),Vector3(-E-.5,7.12,m))
	tiles(Vector3(E+.5,EAVE-.12,-D-.62),Vector3(-E-.5,EAVE-.12,-D-.62),Vector3(-E-.5,7.12,m),Vector3(E+.5,7.12,m))
	ridge(Vector3(-E-.5,7.14,m),Vector3(E+.5,7.14,m))
	for i in 15:      # 처마 밑의 서까래
		bit(wood,Vector3(-E+i*E*2./14.,EAVE-.16,.30),Vector3(.06,.08,.62))
	# 아래층 앞의 눈썹지붕과 남쪽 창 위의 차양
	tiles(Vector3(-2.45,2.44,.80),Vector3(E+.28,2.44,.80),Vector3(E+.28,2.80,0),Vector3(-2.45,2.80,0))
	for x: float in [-2.2,-.6,2.75,4.95]:
		bit(dark,Vector3(x,2.36,.36),Vector3(.07,.09,.72))
	tiles(Vector3(E+.72,2.46,-.35),Vector3(E+.72,2.46,-D+.35),Vector3(E,2.78,-D+.35),Vector3(E,2.78,-.35))
	bit("metal",Vector3(0,EAVE-.26,.68),Vector3(E*2.+.9,.09,.10))
	bit("metal",Vector3(-E+.22,1.2,.12),Vector3(.07,EAVE-1.4,.07))

# ---- 앞면
func bars(x0: float,x1: float,y0: float,y1: float,n: int) -> void:
	for i in n:
		bit(dark,Vector3(lerpf(x0,x1,(i+.5)/n),y0,.10),Vector3(.035,y1-y0,.045))
	for y: float in [y0-.04,(y0+y1)*.5,y1-.02]:
		bit(wood,Vector3((x0+x1)*.5,y,.10),Vector3(x1-x0+.10,.06,.09))
	for x: float in [x0,x1]:
		bit(wood,Vector3(x,y0-.04,.07),Vector3(.06,y1-y0+.08,.16))

func front() -> void:
	bars(-4.5,-2.7,1.40,2.32,13)
	bars(-2.2,-.4,1.40,2.32,13)
	bars(3.02,4.42,1.05,2.25,9)
	# 현관: 문틀, 문턱, 간판, 알림 종이, 등
	for x: float in [.40,2.30]:
		bit(wood,Vector3(x,0,.0),Vector3(.11,2.18,.20))
	bit(wood,Vector3(1.35,2.10,.0),Vector3(2.0,.12,.20))
	bit("bw_step",Vector3(1.35,-.02,.42),Vector3(2.2,.07,.80))
	town.crate("bs_sign",wood,Vector3(.10,.30,.14),.05)
	town.crate("bs_bill","bw_dark",Vector3(2.63,1.18,.06),.03)
	town.loose("al_lamp",Vector3(2.62,1.72,.40)).scale = Vector3.ONE*.55
	town.lamp(Vector3(1.6,2.05,.75),"ffc27a",1.4,4.2)
	# 이층: 창 둘과 난간, 처마에 매단 곶감
	for x: float in [-2.55,2.35]:
		put("bs_win",Vector3(x,3.60,0),Vector3.RIGHT)
		bit(wood,Vector3(x,3.50,.22),Vector3(2.3,.05,.34))
		for i in 12:
			bit(dark,Vector3(x-1.10+i*.2,3.55,.36),Vector3(.03,.50,.03))
		bit(wood,Vector3(x,4.05,.36),Vector3(2.35,.05,.06))
		town.lamp(Vector3(x,4.1,.9),"ffb868",.5,2.4)
	bit(wood,Vector3(-.12,5.30,.40),Vector3(1.7,.04,.04))
	for i in 7:
		town.loose("bs_kaki",Vector3(-.84+i*.24,4.06+.03*(i%3),.40))
	bit("bw_case",Vector3(4.15,3.55,.05),Vector3(.62,1.40,.10))
	town.crate("hu_meter","metal",Vector3(-.12,1.55,.08),.12)

func flanks() -> void:
	# 남쪽의 큰 창틀. 유리 너머가 교실이다
	for z: float in [-.85,-1.80,-2.75,-3.70]:
		bit(wood,Vector3(E+.02,1.0,z),Vector3(.07,1.35,.10),PI*.5)
	for y: float in [.95,1.72,2.30]:
		bit(wood,Vector3(E+.03,y,-2.275),Vector3(2.95,.06 if y<2. else .08,.10),PI*.5)
	put("bs_win",Vector3(E,3.60,-D*.5),Vector3.FORWARD)
	bit(wood,Vector3(E+.20,3.50,-D*.5),Vector3(2.3,.05,.34),PI*.5)
	for i in 12:
		bit(dark,Vector3(E+.34,3.55,-D*.5-1.10+i*.2),Vector3(.03,.50,.03))
	bit(wood,Vector3(E+.34,4.05,-D*.5),Vector3(2.35,.05,.06),PI*.5)
	town.lamp(Vector3(E+.9,4.0,-D*.5),"ffb868",.6,2.8)
	town.lamp(Vector3(E+.9,1.6,-D*.5),"ffcf90",.9,3.2)
	# 북쪽과 뒤
	put("hu_win",Vector3(-E,3.8,-D*.5),Vector3.BACK)
	put("hu_bath",Vector3(-E,2.0,-1.3),Vector3.BACK)
	for x: float in [-2.6,2.2]:
		put("hu_win" if x<0. else "hu_wing",Vector3(x,3.8,-D),Vector3.LEFT)
	town.face("hu_tin",Vector3(1.6,2.6,-D-.03),Vector3.LEFT,Vector3.DOWN,Vector2(4.4,1.8))

func garden() -> void:
	town.loose("bs_bamboo",Vector3(5.55,0,2.15))
	town.loose("bs_bamboo",Vector3(4.75,0,2.35)).scale = Vector3(1.,.82,1.)
	for k: Array in [["bw_bush0",3.9,1.9,.8],["bw_bush1",5.75,.7,.75],["bw_bush0",-.15,.95,.55],["bw_bush1",5.85,-3.9,.8]]:
		town.loose(k[0],Vector3(k[1],-.03,k[2])).scale = Vector3.ONE*k[3]
	for k: Array in [["plant0",2.75,.55],["plant2",3.15,.42],["plant1",3.55,.55],["plant2",5.6,-1.0],["plant0",5.65,-1.7]]:
		town.loose(k[0],Vector3(k[1],0,k[2]))
	# 아이들이 타고 온 자전거와 긴 의자
	town.loose("bike_b",Vector3(4.05,0,1.15),false).rotation.y = .12
	bit(wood,Vector3(5.45,.38,-2.6),Vector3(1.5,.05,.34),PI*.5)
	for z: float in [-3.2,-2.0]:
		bit(dark,Vector3(5.45,0,z),Vector3(.07,.38,.30))
