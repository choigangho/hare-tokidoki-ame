extends "res://world/districts/east/LaneMouth.gd"
## 해안도로의 흰 5층 상가(N374·N378·N364). 1층은 기둥만 세워 비우고 안쪽에 입구와 셔터를 둔다.
## 자리와 깊이는 tools/world/sea_tower.py와 같은 값을 쓴다. 뒤쪽 집이 있어 깊이는 사진의 절반쯤이다.
const FRONT_WEST := Vector2(287.058,27.769)
const FRONT_EAST := Vector2(295.732,31.643)
const REAR_WEST := Vector2(284.326,33.887)
const REAR_EAST := Vector2(293.0,37.76)
const STREET := 2.32
const DECK := .13
const SOFFIT := 3.42
const CROWN := 12.62
const TOP_ROOF := 16.0
const CHALK := "chalk"
const SPANDREL := "spandrel"
const BROWN_TILE := "brown_floor"
const BRONZE := "5d4a3c"
const BAND := "7b4a3a"
const BLIND := "b9b6a8"

func source(skin: String) -> Array:
	match skin:
		CHALK:
			return ["p_mortar_spray",2.6,"f6f8fa"]
		SPANDREL:
			return ["p_spandrel",1.6,"e9e8e2"]
		BROWN_TILE:
			return ["paving",.80,"8f7461"]
	return super.source(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	front(height)
	sides()
	alley(height)
	skins()

# 갈색 틀 창. 안쪽은 크림색 블라인드가 대부분 내려와 있다.
func glazing(x0: float,x1: float,y0: float,y1: float,count: int,z: float,seed_index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_index
	var x := (x0+x1)*.5
	var y := (y0+y1)*.5
	b(x,y,z+.01,x1-x0+.12,y1-y0+.12,.07,BRONZE)
	b(x,y,z+.045,x1-x0,y1-y0,.02,"4b5553")
	var step := (x1-x0)/count
	for i in count:
		var fall: float = (y1-y0)*[1.,1.,.72,.86][rng.randi()%4]
		b(x0+(i+.5)*step,y1-fall*.5,z+.053,step-.05,fall-.04,.012,BLIND if rng.randf()>.2 else "a5a99c")
	for i in range(1,count):
		b(x0+i*step,y,z+.07,.055,y1-y0,.04,BRONZE)
	b(x,y0-.09,z+.08,x1-x0+.22,.05,.16,"a9a69c")

func front(height: Callable) -> void:
	var w := line(FRONT_WEST,FRONT_EAST,STREET)
	# 2층에서 4층까지의 흰 벽
	clad(-FACE,w+FACE,SOFFIT-.10,CROWN,FACE,CHALK)
	b(w*.5,SOFFIT-.09,FACE-.04,w+FACE*2.,.12,.12,"77695b")
	for y: float in [6.55,9.55]:
		b(w*.5,y,FACE+.003,w+FACE*2.,.022,.012,"bdbab1")
	for y: float in [4.95,7.92]:
		glazing(.55,3.75,y,y+1.36,4,FACE,int(y*10.))
		glazing(4.50,6.10,y,y+1.36,2,FACE,int(y*10.)+1)
		glazing(7.05,8.65,y,y+1.36,2,FACE,int(y*10.)+2)
	glazing(.45,w-.45,10.62,12.12,9,FACE,104)
	b(3.30,5.30,FACE+.085,.74,.52,.02,"f0eee8")
	b(3.30,5.45,FACE+.098,.74,.20,.01,"b8362f")
	b(3.30,5.20,FACE+.098,.74,.18,.01,"2f4b86")
	paint("入居者募集",3.30,5.45,FACE+.106,.105,"f4f0e6")
	# 꼭대기 층은 뒤로 물러난 테라스
	b(w*.5,CROWN+.45,FACE-.08,w+FACE*2.,.90,.18,"e6e4dd")
	b(w*.5,CROWN+.96,FACE-.08,w+FACE*2.+.06,.16,.26,BAND)
	b(w*.5,CROWN-.02,FACE-.05,w+FACE*2.+.04,.14,.22,BAND)
	clad(-FACE,w+FACE,CROWN,TOP_ROOF,-1.55,CHALK)
	glazing(1.0,4.6,CROWN+.75,CROWN+2.45,4,-1.55,51)
	glazing(5.4,8.6,CROWN+.75,CROWN+2.45,3,-1.55,52)
	for x: float in [.05,3.2,6.35,w-.05]:
		b(x,(CROWN+TOP_ROOF)*.5+.2,FACE-.16,.30,TOP_ROOF-CROWN-.3,.30,"e8e6df")
	b(w*.5,TOP_ROOF+.12,-.70,w+FACE*2.+.20,.24,2.0,"e3e1da")
	b(w*.5,TOP_ROOF+.14,FACE+.17,w+FACE*2.+.24,.34,.10,BAND)
	b(w*.5,CROWN-.03,-.75,w,.10,1.6,"b7b3a8")
	# 기둥 층. 천장, 갈색 타일 바닥, 물러난 벽
	b(w*.5,SOFFIT-.02,-1.6,w,.08,3.3,"d8d3c5")
	for x: float in [1.1,2.6,5.4,7.4]:
		b(x,SOFFIT-.075,-.62,.9,.03,.16,"efece0")
	quad([Vector3(-.05,DECK,.22),Vector3(w+.05,DECK,.22),Vector3(w+.05,DECK,-3.2),Vector3(-.05,DECK,-3.2)],[Vector2(0,3.4),Vector2(w,3.4),Vector2(w,0),Vector2(0,0)],BROWN_TILE)
	clad(-.05,w+.05,-.40,DECK,.22,BROWN_TILE)
	clad(-.05,3.35,DECK,SOFFIT,-3.1,LOAF)
	quad([Vector3(3.35,DECK,-3.1),Vector3(3.35,DECK,-1.0),Vector3(3.35,SOFFIT,-1.0),Vector3(3.35,SOFFIT,-3.1)],[Vector2(0,0),Vector2(2.1,0),Vector2(2.1,-3.3),Vector2(0,-3.3)],LOAF)
	clad(3.35,8.45,DECK,SOFFIT,-1.0,LOAF)
	shutter(3.62,4.62,DECK,2.78,"0#cbc2a8",-.94)
	b(5.95,1.62,-.905,.92,.62,.02,"f1efe8")
	b(5.95,1.80,-.892,.92,.24,.01,"b8362f")
	b(5.95,1.50,-.892,.92,.20,.01,"2f4b86")
	paint("テナント募集",5.95,1.80,-.884,.115,"f4f0e6")
	paint("帆待ちビル管理室",5.95,1.50,-.884,.082,"f4f0e6")
	# 동쪽 흰 벽기둥과 서쪽 갈색 기둥
	bay(8.45,w+FACE,-.40,SOFFIT,-1.0,FACE,CHALK)
	b(9.02,.20,FACE+.01,1.20,.62,.05,"9b8b7b")
	b(.30,SOFFIT*.5,-.12,.36,SOFFIT,.36,"4c3a31")
	b(.30,.22,-.12,.42,.18,.42,"6b5a4d")
	# 유리문과 우편함
	b(2.05,1.32,-3.04,1.30,2.36,.08,BRONZE)
	for x: float in [1.74,2.36]:
		b(x,1.30,-2.99,.52,2.14,.02,"9db0a2")
		b(x,1.18,-2.97,.52,.05,.02,BRONZE)
	b(2.05,2.66,-3.02,1.0,.18,.05,"efe9d6")
	paint("帆待ちビル",2.05,2.66,-2.985,.115,"4a3a2e")
	b(.78,1.55,-3.0,.62,.62,.16,"a7aaa6")
	for i in 6:
		b(.60+(i%3)*.18,1.68-(i/3)*.26,-2.91,.15,.20,.01,"c6c9c4")
	b(3.30,1.62,-2.0,.06,.42,.34,"8c918f")
	# 손잡이, 원뿔 표지, 턱에 놓은 철판
	for z: float in [-.70,.05]:
		rod(Vector3(3.62,DECK,z),Vector3(3.62,1.02,z),.022,"a9adab")
	rod(Vector3(3.62,1.02,-.72),Vector3(3.62,1.02,.07),.022,"a9adab")
	for i in 6:
		rod(Vector3(.52,DECK+.02+i*.09,.02),Vector3(.52,DECK+.115+i*.09,.02),.135-i*.020,"d2452f" if i!=3 else "efe8dc")
	b(.52,DECK+.015,.02,.36,.03,.36,"c03d2a")
	var lean_plate := Basis(wall.basis.x,.27)
	for item: Array in [[2.0,1.5,"5b473d"],[3.7,1.6,"bdb8aa"],[5.7,1.7,"5b473d"]]:
		piece(wall*Vector3(item[0],.060,.46),Vector3(item[1],.022,.50),item[2],lean_plate*wall.basis)
	for at: Vector2 in [Vector2(.30,-.12),Vector2(3.62,.0),Vector2(3.62,-.70)]:
		stand(at.x,at.y,height)
	close("TowerFront_")

func sides() -> void:
	# 서쪽 옆벽. 앞쪽 1층은 기둥만 있어 뚫려 있다.
	var w := line(REAR_WEST,FRONT_WEST,STREET)
	clad(-FACE,w+FACE,SOFFIT-.10,CROWN,FACE,SPANDREL)
	clad(-FACE,w-3.1,-.40,SOFFIT-.10,FACE,SPANDREL)
	clad(-FACE,w-1.55,CROWN,TOP_ROOF,FACE,SPANDREL)
	b(w*.5,SOFFIT-.09,FACE-.04,w+FACE,.12,.12,"77695b")
	for y: float in [4.95,7.92,10.75]:
		glazing(4.55,5.75,y,y+1.25,2,FACE,int(y*10.)+7)
		glazing(1.55,2.35,y+.25,y+1.15,1,FACE,int(y*10.)+8)
		outdoor(6.30,y-.35,.34,.62,.50)
	glazing(2.0,3.4,CROWN+1.0,CROWN+2.2,2,FACE,131)
	b(w*.5+.1,CROWN+.45,FACE-.08,w+FACE*2.,.90,.18,"e6e4dd")
	b(w*.5+.1,CROWN+.96,FACE-.08,w+FACE*2.,.16,.26,BAND)
	b(w*.5,TOP_ROOF+.14,FACE+.07,w+.5,.34,.12,BAND)
	pipe([Vector3(3.3,TOP_ROOF,.22),Vector3(3.3,-.2,.22)],.05,"d6d4cc")
	for x: float in [2.4,2.9]:
		b(x,1.35,.24,.34,.46,.18,"b9bcb8")
	# 바닥 앞쪽 옆면
	clad(w-3.2,w+.22,-.40,DECK,.05,BROWN_TILE)
	close("TowerWest_")
	w = line(FRONT_EAST,REAR_EAST,STREET)
	clad(-FACE,w+FACE,-.40,CROWN,FACE,CHALK)
	clad(1.55,w+FACE,CROWN,TOP_ROOF,FACE,CHALK)
	b(w*.5-.1,CROWN+.45,FACE-.08,w+FACE*2.,.90,.18,"e6e4dd")
	b(w*.5-.1,CROWN+.96,FACE-.08,w+FACE*2.,.16,.26,BAND)
	b(w*.5,TOP_ROOF+.14,FACE+.07,w+.5,.34,.12,BAND)
	for y: float in [4.95,7.92,10.75]:
		glazing(.85,2.05,y,y+1.30,2,FACE,int(y*10.)+17)
		glazing(3.35,4.85,y,y+1.15,2,FACE,int(y*10.)+18)
		glazing(5.55,5.95,y,y+1.15,1,FACE,int(y*10.)+19)
	glazing(3.35,4.65,CROWN+1.2,CROWN+2.3,2,FACE,140)
	pipe([Vector3(.7,CROWN,.22),Vector3(.7,-.2,.22)],.05,"d6d4cc")
	close("TowerEast_")
	w = line(REAR_EAST,REAR_WEST,STREET)
	clad(-FACE,w+FACE,-.40,TOP_ROOF,FACE,CHALK)
	for y: float in [1.4,4.9,7.9,10.9]:
		for x: float in [1.8,4.6,7.4]:
			window(x,y+.6,1.1,1.0,FACE,BRONZE)
	b(w*.5,TOP_ROOF+.14,FACE+.03,w+.4,.34,.10,BAND)
	roof([FRONT_WEST,FRONT_EAST,REAR_EAST,REAR_WEST],STREET+TOP_ROOF+.05,"a9a79f")
	# 옥상 난간과 물탱크
	line(FRONT_WEST,FRONT_EAST,STREET)
	for i in 20:
		b(.05+i*.495,TOP_ROOF+.72,-.25,.03,.90,.03,"c9cac5")
	for y: float in [.72,1.16]:
		b(4.75,TOP_ROOF+y,-.25,9.5,.035,.035,"c9cac5")
	b(2.6,TOP_ROOF+1.15,-4.6,3.4,2.2,2.6,"dfddd6")
	b(2.6,TOP_ROOF+2.30,-4.6,3.6,.16,2.8,BAND)
	b(7.2,TOP_ROOF+.95,-4.4,1.5,1.3,1.5,"c5cdce")
	close("TowerRoof_")

# 생선 가게와 이 건물 사이. 안쪽은 낮은 철문으로 막혀 있다.
func alley(height: Callable) -> void:
	var w := line(Vector2(285.55,26.95),Vector2(287.00,27.70),STREET)
	quad([Vector3(-.2,.012,.1),Vector3(w+.1,.012,.1),Vector3(w+.35,.012,-7.2),Vector3(-.45,.012,-7.2)],[Vector2(0,0),Vector2(1.7,0),Vector2(1.7,-7.3),Vector2(0,-7.3)],KERB)
	for i in 11:
		b(-.02+i*.155,.62,-4.6,.028,1.05,.028,"5a5f5c")
	for y: float in [.14,1.14]:
		b(.76,y,-4.6,1.62,.04,.04,"5a5f5c")
	for x: float in [.1,.55,1.0,1.45]:
		stand(x,-4.6,height)
	close("TowerAlley_")
