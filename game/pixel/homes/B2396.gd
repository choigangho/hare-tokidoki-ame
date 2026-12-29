extends RefCounted
## 육교를 건너면 처음 만나는 집. 둥근 막돌 석축 위에 선 흰 회벽의 이층 기와집이다(본편의 담 위 흰 이층집 자리).
## 대문을 지나 돌계단을 오르면 마당이고, 현관으로 들어가 다다미방과 툇마루까지 걸어갈 수 있다. 방 안은 B2396_room.gd 가 짓는다.
## 자리는 모두 집 안쪽 좌표다: +x 북쪽(비탈 위), +z 길 쪽, y 0 이 마당. 길은 마당보다 2.2 m 쯤 낮고 북쪽으로 오른다.
const AT := Vector3(-24.39,9.55,-52.5)
const TURN := Basis(Vector3(-.32254,0,-.94655),Vector3.UP,Vector3(.94655,0,-.32254))
const F := .45      # 마루 높이
var town: Control
var hull: RefCounted
var stage: Node3D

func build(village: RefCounted,_spec: Dictionary) -> void:
	town = village.town
	hull = village.hull
	stage = Node3D.new()
	stage.transform = Transform3D(TURN,AT)
	town.stage.add_child(stage)
	var kept: Node3D = town.stage
	town.stage = stage
	ground()
	fence()
	gate()
	garage()
	body()
	roofs()
	front()
	flanks()
	yard()
	town.pack()
	town.stage = kept
	var room := Node3D.new()
	room.set_script(load("res://pixel/homes/B2396_room.gd"))
	room.open_home(town,stage.transform)
	town.shops.append(room)

# ---- 손

func bit(title: String,at: Vector3,s: Vector3,turned := 0.,flank := "") -> void:
	town.crate(title,flank if flank else title,at,s.z,turned,true,Vector2(s.x,s.y))

func put(title: String,at: Vector3,right: Vector3,scaled := 1.,thick := .07,frame := "bw_dark") -> void:      # 벽에 단 창. at 은 아래 가운데
	var s: Vector2 = town.extent(title)*scaled
	var n := right.cross(Vector3.UP)
	town.face(title,at+Vector3.UP*s.y-right*s.x*.5+n*thick,right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	var turned := atan2(n.x,n.z)
	for k: Array in [[-s.x*.5,.05,s.y,0.],[s.x*.5,.05,s.y,0.],[0.,s.x+.10,.05,s.y],[0.,s.x+.16,.05,-.05]]:
		town.crate(frame,frame,at+right*k[0]+Vector3.UP*k[3]+n*(thick*.5),thick+.05,turned,false,Vector2(k[1],k[2]))

# 구멍이 있는 벽. at 은 왼쪽 아래(밖에서 볼 때), holes 는 [왼쪽, 오른쪽, 아래, 위]
func wall(title: String,at: Vector3,right: Vector3,size_in: Vector2,holes := []) -> void:
	var cuts := [0.,size_in.x]
	for h: Array in holes:
		cuts.append_array([h[0],h[1]])
	cuts.sort()
	for i in cuts.size()-1:
		var a: float = cuts[i]
		var b: float = cuts[i+1]
		if b-a<.001:
			continue
		var spans := [[0.,size_in.y]]
		for h: Array in holes:
			if h[0]<=a+.001 and h[1]>=b-.001:
				spans = [[0.,h[2]],[h[3],size_in.y]]
		for s: Array in spans:
			if s[1]-s[0]>.001:
				town.face(title,at+right*a+Vector3.UP*s[1],right,Vector3.DOWN,Vector2(b-a,s[1]-s[0]),Vector2(a,size_in.y-s[1]))

# 두께가 있는 기와 한 판. 처마의 두 끝과 용마루의 두 끝
func tiles(e0: Vector3,e1: Vector3,r1: Vector3,r0: Vector3) -> void:
	var x := (e1-e0).normalized()
	var y := ((r0+r1)*.5-(e0+e1)*.5)
	y = (y-x*y.dot(x)).normalized()
	hull.corner("bw_tile",[e0,e1,r1,r0],x,y)
	var d := Vector3.DOWN*.13
	hull.corner("bw_dark",[e0+d,e1+d,r1+d,r0+d],x,y)
	for k: Array in [[e0,e1],[e1,r1],[r0,e0]]:
		var a: Vector3 = k[0]
		var b: Vector3 = k[1]
		hull.corner("bw_wood",[a,b,b+d,a+d],(b-a).normalized(),Vector3.UP)
	var n := int(e0.distance_to(e1)/.26)      # 처마 끝의 둥근 막새
	var out := Vector3(-y.x,0,-y.z).normalized()
	for i in n:
		var p := e0.lerp(e1,(i+.5)/n)+out*.015+Vector3.UP*.02
		var right := Vector3.UP.cross(out)
		town.face("bw_round",p-right*.065+Vector3.UP*.065,right,Vector3.DOWN,Vector2(.13,.13),Vector2.ZERO,null,Vector2i.ONE,true)

func ridge(a: Vector3,b: Vector3,w := .26,h := .22) -> void:
	hull.beam(a+Vector3.UP*h*.4,b+Vector3.UP*h*.4,w)
	for k: Array in [[a,b],[b,a]]:      # 귀면 기와 자리
		var d: Vector3 = (k[0]-k[1]).normalized()
		bit("bw_tile",k[0]+Vector3.DOWN*.06,Vector3(.30,.40,.12),atan2(d.x,d.z))

# 담 위에 얹은 작은 기와. p 에서 q 로
func cap(p: Vector3,q: Vector3,w := .42) -> void:
	var x := (q-p).normalized()
	var n := x.cross(Vector3.UP)
	for s: float in [-1.,1.]:
		hull.corner("bw_tile",[p+n*w*.5*s,q+n*w*.5*s,q+Vector3.UP*.13,p+Vector3.UP*.13],x,(Vector3.UP*.13-n*w*.5*s).normalized())
		hull.corner("bw_dark",[p+n*w*.5*s,q+n*w*.5*s,q+n*w*.5*s+Vector3.DOWN*.05,p+n*w*.5*s+Vector3.DOWN*.05],x,Vector3.UP)
	hull.beam(p+Vector3.UP*.15,q+Vector3.UP*.15,.10)

func lay(title: String,at: Vector3,turned := 0.,big := 1.) -> void:
	var s: Vector2 = town.extent(title)*big
	var b := Basis(Vector3.UP,turned)
	town.face(title,at-b.x*s.x*.5-b.z*s.y*.5,b.x,b.z,s,Vector2.ZERO,null,Vector2i.ONE,true)

# ---- 땅과 담

func ground() -> void:
	for r: Array in [[-5.3,.9,-13.4,3.4],[.9,13.3,-13.4,0.],[2.6,7.5,0.,3.4],[12.1,13.3,0.,3.4]]:
		town.face("bw_sand",Vector3(r[0],0,r[2]),Vector3.RIGHT,Vector3.BACK,Vector2(r[1]-r[0],r[3]-r[2]),Vector2(r[0]+6.,r[2]+14.))

func fence() -> void:
	# 길 쪽 석축. 대문과 차고 자리를 비운다
	for k: Array in [[-5.35,.80],[2.70,7.4],[12.2,13.4]]:
		var w: float = k[1]-k[0]
		town.face("bw_stone",Vector3(k[0],.02,3.45),Vector3.RIGHT,Vector3(0,-1,.05).normalized(),Vector2(w,3.4),Vector2(k[0]+6.,0))
		bit("bw_step",Vector3((k[0]+k[1])*.5,0,3.36),Vector3(w,.09,.28))
		bit("bw_fence",Vector3((k[0]+k[1])*.5,.09,3.34),Vector3(w,.92,.16))
		cap(Vector3(k[0]-.05,1.02,3.34),Vector3(k[1]+.05,1.02,3.34))
	# 주차장 쪽의 높은 석축과 낮은 담. 툇마루에서 바다가 보이게 낮다
	town.face("bw_stone",Vector3(-5.35,.02,-13.4),Vector3.BACK,Vector3(-.05,-1,0).normalized(),Vector2(16.85,5.6))
	bit("bw_step",Vector3(-5.27,0,-4.97),Vector3(16.85,.09,.28),PI*.5)
	bit("bw_fence",Vector3(-5.24,.09,-4.97),Vector3(16.8,.55,.16),PI*.5)
	cap(Vector3(-5.24,.65,-13.4),Vector3(-5.24,.65,3.45))
	for i in 13:      # 모서리는 긴 돌을 엇갈려 쌓는다
		var a := Vector3(-5.35-.0215*i-.04,.02-.43*i,3.45+.0215*i+.04)
		var down := Vector3(-.05,-1.,.05)
		var long: float = [.84,.94,.76][i%3]
		var x: float = long if i%2 else .48
		var z: float = .48 if i%2 else long
		var title := "bw_quoin%d"%(i*2%3)
		town.face(title,a,Vector3.RIGHT,down,Vector2(x,.43),Vector2.ZERO,null,Vector2i.ONE,true)
		town.face(title,a+Vector3.FORWARD*z,Vector3.BACK,down,Vector2(z,.43),Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("bw_stone",a+Vector3.RIGHT*x,Vector3.FORWARD,down,Vector2(.08,.43))
		town.face("bw_stone",a+Vector3(.08,0,-z),Vector3.LEFT,down,Vector2(.08,.43))
	# 북쪽과 뒤는 블록 담
	town.face("al_block",Vector3(13.4,1.35,3.4),Vector3.FORWARD,Vector3.DOWN,Vector2(16.8,2.6))
	town.face("al_block",Vector3(13.28,1.35,-13.4),Vector3.BACK,Vector3.DOWN,Vector2(16.8,1.4))
	bit("hu_conc",Vector3(13.34,1.35,-5.),Vector3(16.9,.06,.18),PI*.5)
	bit("al_block",Vector3(4.,-.6,-13.4),Vector3(18.7,2.1,.12))

func gate() -> void:
	for i in 12:      # 돌계단
		var y := -2.25+.1875*(i+1)
		var z := 3.11-.25*i
		town.face("bw_step",Vector3(.9,y,z),Vector3.RIGHT,Vector3.DOWN,Vector2(1.7,.24),Vector2(i*.83,i*.31))
		town.face("bw_step",Vector3(.9,y,z-.30),Vector3.RIGHT,Vector3.BACK,Vector2(1.7,.30),Vector2(i*1.21+.4,i*.47))
	for k: Array in [[.9,Vector3.FORWARD],[2.6,Vector3.BACK]]:
		town.face("bw_stone",Vector3(k[0],.03,3.4 if k[0]<1. else 0.),k[1],Vector3.DOWN,Vector2(3.4,2.4))
		bit("bw_step",Vector3(k[0]+(-.12 if k[0]<1. else .12),0,1.65),Vector3(3.3,.10,.26),PI*.5)
	for x: float in [.85,2.65]:
		bit("bw_dark",Vector3(x,-2.35,3.38),Vector3(.19,2.42,.24))
		bit("bw_dark",Vector3(x,-2.35,2.62),Vector3(.12,2.25,.12))
	bit("bw_dark",Vector3(1.75,-.12,3.30),Vector3(2.35,.17,.13))
	bit("bw_dark",Vector3(1.75,.06,3.0),Vector3(2.2,.10,.10))
	for x: float in [.75,1.4,2.1,2.75]:
		bit("bw_wood",Vector3(x,.13,3.12),Vector3(.08,.09,1.15))
	tiles(Vector3(.40,.22,3.86),Vector3(3.10,.22,3.86),Vector3(3.10,.58,3.10),Vector3(.40,.58,3.10))
	tiles(Vector3(3.10,.22,2.34),Vector3(.40,.22,2.34),Vector3(.40,.58,3.10),Vector3(3.10,.58,3.10))
	ridge(Vector3(.40,.60,3.10),Vector3(3.10,.60,3.10),.18,.16)
	# 안으로 열어 둔 두 문짝
	for x: float in [.98,2.52]:
		bit("bw_gate",Vector3(x,-2.05,2.80),Vector3(.75,1.75,.05),PI*.5)
	town.crate("bw_name","bw_wood",Vector3(.85,-.92,3.52),.03)
	town.crate("bw_post","bw_post",Vector3(3.06,-1.0,3.60),.16)
	town.loose("al_lamp",Vector3(1.75,-.78,3.12)).scale = Vector3.ONE*.72
	town.lamp(Vector3(1.75,-.5,3.5),"ffb45e",1.2,4.2)

func garage() -> void:
	const L := 7.5
	const R := 12.1
	town.face("hu_conc",Vector3(L,1.,3.3),Vector3.FORWARD,Vector3.DOWN,Vector2(3.3,2.7))
	town.face("hu_conc",Vector3(R,1.,0.),Vector3.BACK,Vector3.DOWN,Vector2(3.3,2.7))
	town.face("hu_conc",Vector3(L,1.,.02),Vector3.RIGHT,Vector3.DOWN,Vector2(R-L,2.7))
	town.face("hu_conc",Vector3(L,.92,.0),Vector3.RIGHT,Vector3.BACK,Vector2(R-L,3.4))
	town.face("hu_conc",Vector3(L,-1.40,0.),Vector3.RIGHT,Vector3.BACK,Vector2(R-L,3.5))
	bit("hu_conc",Vector3((L+R)*.5,.93,1.70),Vector3(R-L+.3,.22,3.7))
	for x: float in [L-.02,R+.02]:
		bit("hu_conc",Vector3(x,-1.9,3.40),Vector3(.24,2.9,.24))
	# 반쯤 올린 셔터
	town.face("bw_shutter",Vector3(L+.1,.94,3.28),Vector3.RIGHT,Vector3.DOWN,Vector2(R-L-.2,.74))
	bit("metal",Vector3((L+R)*.5,.17,3.28),Vector3(R-L-.2,.05,.05))
	town.loose("bw_moped",Vector3(9.2,-1.40,1.7),false).rotation.y = -.35
	for k: Array in [["crate",11.3,-1.4,.7,.1],["crate",11.25,-1.08,.7,-.1],["crate",10.6,-1.4,.5,.3]]:
		town.crate(k[0],k[0],Vector3(k[1],k[2],k[3]),.36,k[4],true)
	bit("bw_wood",Vector3(8.6,-.1,.18),Vector3(1.9,.04,.30))
	for i in 5:
		town.loose(["cl_pail","bags","plant1","cl_pail","plant2"][i],Vector3(7.9+i*.36,-.06,.2)).scale = Vector3.ONE*.55
	town.lamp(Vector3(9.8,.55,1.6),"ffc67a",1.6,4.6)
	# 차고 지붕의 화분과 난간
	for x: float in [L,8.65,9.8,10.95,R]:
		bit("bw_dark",Vector3(x,1.15,3.40),Vector3(.07,.72,.07))
	for y: float in [1.42,1.80]:
		bit("bw_dark",Vector3((L+R)*.5,y,3.40),Vector3(R-L+.1,.06,.05))
	for i in 7:
		town.loose("plant%d"%(i%3),Vector3(7.85+i*.63,1.15,2.95-.25*(i%2)))

# ---- 몸채

func body() -> void:
	# 이층 몸채. 앞벽에는 현관, 남쪽 벽에는 다다미방으로 트인 자리
	wall("bw_wall",Vector3(1.,0,-2.4),Vector3.RIGHT,Vector2(9.6,5.80),[[.3,2.1,.15,2.20]])
	wall("bw_wall",Vector3(10.6,0,-2.4),Vector3.FORWARD,Vector2(8.,5.80))
	wall("bw_wall",Vector3(10.6,0,-10.4),Vector3.LEFT,Vector2(9.6,5.80))
	wall("bw_wall",Vector3(1.,0,-10.4),Vector3.BACK,Vector2(8.,5.80),[[2.8,7.4,0.,2.80]])
	for x: float in [1.,10.6]:
		var d := Vector3.BACK if x<2. else Vector3.FORWARD
		hull.corner("bw_wall",[Vector3(x,5.8,-10.4),Vector3(x,5.8,-2.4),Vector3(x,7.62,-6.4)],d,Vector3.UP)
		var s := -1. if x<2. else 1.
		bit("bw_case",Vector3(x+s*.03,6.35,-6.4),Vector3(.62,.62,.05),PI*.5)      # 박공의 살창
	# 물기를 막는 밑단과 층을 가르는 띠
	for k: Array in [[Vector3(5.85+1.,0,-2.37),Vector3(7.5,.40,.08),0.],[Vector3(10.62,0,-6.4),Vector3(8.,.40,.08),PI*.5]]:
		bit("hu_conc",k[0],k[1],k[2])
	for x: float in [1.02,10.58]:      # 모서리 기둥
		bit("bw_dark",Vector3(x,0 if x>2. else 2.9,-2.38),Vector3(.13,5.8 if x>2. else 2.9,.13))
	# 다다미방 날개
	wall("bw_wall",Vector3(-3.2,0,-3.),Vector3.RIGHT,Vector2(4.2,2.90),[[1.3,3.3,1.0,2.15]])
	wall("bw_wall",Vector3(1.,0,-7.6),Vector3.LEFT,Vector2(4.2,2.90))
	wall("bw_wall",Vector3(-3.2,0,-7.6),Vector3.BACK,Vector2(4.6,2.90),[[.3,4.3,.40,2.45]])
	hull.corner("bw_wall",[Vector3(-3.2,2.9,-7.6),Vector3(-3.2,2.9,-3.),Vector3(-3.2,4.02,-5.3)],Vector3.BACK,Vector3.UP)
	bit("bw_case",Vector3(-3.23,3.12,-5.3),Vector3(.44,.44,.05),PI*.5)
	for z: float in [-7.58,-3.02]:
		bit("bw_dark",Vector3(-3.2,0,z),Vector3(.14,2.9,.14))
	# 들창의 가는 살
	for i in 13:
		bit("bw_dark",Vector3(-1.9+i*2./12.,1.0,-2.95),Vector3(.045,1.15,.05))
	for y: float in [.95,1.56,2.14]:
		bit("bw_dark",Vector3(-.9,y,-2.93),Vector3(2.16,.06,.08))

func roofs() -> void:
	# 큰 지붕
	tiles(Vector3(.42,5.52,-1.62),Vector3(11.18,5.52,-1.62),Vector3(11.18,7.70,-6.4),Vector3(.42,7.70,-6.4))
	tiles(Vector3(11.18,5.52,-11.18),Vector3(.42,5.52,-11.18),Vector3(.42,7.70,-6.4),Vector3(11.18,7.70,-6.4))
	ridge(Vector3(.42,7.72,-6.4),Vector3(11.18,7.72,-6.4))
	# 날개 지붕. 몸채 벽에 닿는다
	tiles(Vector3(-3.72,2.72,-2.42),Vector3(1.,2.72,-2.42),Vector3(1.,4.12,-5.3),Vector3(-3.72,4.12,-5.3))
	tiles(Vector3(1.,2.72,-8.18),Vector3(-3.72,2.72,-8.18),Vector3(-3.72,4.12,-5.3),Vector3(1.,4.12,-5.3))
	ridge(Vector3(-3.72,4.14,-5.3),Vector3(.95,4.14,-5.3),.22,.18)
	# 툇마루 위의 차양 지붕
	tiles(Vector3(-4.30,2.36,-7.75),Vector3(-4.30,2.36,-2.85),Vector3(-3.2,2.70,-2.85),Vector3(-3.2,2.70,-7.75))
	for z: float in [-7.4,-5.3,-3.2]:
		bit("bw_dark",Vector3(-4.12,.05,z),Vector3(.10,2.25,.10))
		bit("bw_step",Vector3(-4.12,-.02,z),Vector3(.26,.10,.26))
	bit("bw_dark",Vector3(-4.12,2.24,-5.3),Vector3(4.6,.12,.09),PI*.5)
	# 아래층 앞을 가로지르는 눈썹지붕
	tiles(Vector3(3.65,2.70,-1.50),Vector3(10.95,2.70,-1.50),Vector3(10.95,3.06,-2.42),Vector3(3.65,3.06,-2.42))
	# 현관 지붕. 박공이 길을 본다
	tiles(Vector3(.62,2.52,-2.42),Vector3(.62,2.52,-.72),Vector3(2.2,3.28,-.72),Vector3(2.2,3.28,-2.42))
	tiles(Vector3(3.78,2.52,-.72),Vector3(3.78,2.52,-2.42),Vector3(2.2,3.28,-2.42),Vector3(2.2,3.28,-.72))
	ridge(Vector3(2.2,3.30,-.72),Vector3(2.2,3.30,-2.40),.18,.16)
	hull.corner("bw_wood",[Vector3(1.0,2.55,-.95),Vector3(3.4,2.55,-.95),Vector3(2.2,3.13,-.95)],Vector3.RIGHT,Vector3.UP)
	for x: float in [1.02,3.38]:
		bit("bw_dark",Vector3(x,.12,-.95),Vector3(.13,2.35,.13))
		bit("bw_step",Vector3(x,0,-.95),Vector3(.28,.16,.28))
		bit("bw_dark",Vector3(x,2.36,-1.65),Vector3(.11,.13,1.5))
	bit("bw_dark",Vector3(2.2,2.40,-.95),Vector3(2.7,.16,.12))
	# 물받이와 내림통
	for k: Array in [[Vector3(5.8,5.36,-1.56),10.7,0.]]:
		bit("metal",k[0],Vector3(k[1],.09,.11),k[2])
	for k: Array in [[10.45,5.4,-2.30],[1.14,5.4,-2.30]]:
		bit("metal",Vector3(k[0],0. if k[0]>5. else 3.4,k[2]),Vector3(.07,5.4 if k[0]>5. else 2.,.07))

func front() -> void:
	var r := Vector3.RIGHT
	bit("bw_step",Vector3(2.2,0,-1.55),Vector3(2.6,.15,1.55))      # 현관 앞 디딤
	# 위층: 창 둘과 빨래 너는 자리
	put("bw_win",Vector3(2.35,3.95,-2.4),r)
	put("bw_win",Vector3(9.05,3.95,-2.4),r)
	bit("bw_case",Vector3(7.72,3.86,-2.35),Vector3(.62,1.45,.10))
	put("bw_win",Vector3(5.6,3.55,-2.4),r,1.2)
	bit("bw_wood",Vector3(5.6,3.24,-1.86),Vector3(3.5,.07,1.15))
	for x: float in [3.92,4.76,5.6,6.44,7.28]:
		bit("bw_dark",Vector3(x,3.0,-1.32),Vector3(.07,1.22,.07))
	for i in 24:
		bit("bw_dark",Vector3(3.99+i*.14,3.31,-1.32),Vector3(.03,.80,.03))
	bit("bw_dark",Vector3(5.6,4.14,-1.32),Vector3(3.55,.07,.10))
	for x: float in [3.92,7.28]:
		bit("bw_dark",Vector3(x,4.14,-1.86),Vector3(.07,.07,1.1))
	town.crate("bw_futon","bw_futon",Vector3(6.35,3.36,-1.24),.05)
	bit("bw_futon",Vector3(6.35,4.20,-1.33),Vector3(1.75,.06,.24))
	# 아래층: 돌출창과 부엌 창
	bit("bw_dark",Vector3(5.35,.82,-2.16),Vector3(2.0,.08,.56))
	bit("bw_tile",Vector3(5.35,2.30,-2.14),Vector3(2.1,.09,.66))
	for x: float in [4.42,6.28]:
		town.face("bw_wood",Vector3(x,2.30,-1.94 if x<5. else -2.4),Vector3.FORWARD if x<5. else Vector3.BACK,Vector3.DOWN,Vector2(.46,1.42))
	put("bw_bay",Vector3(5.35,.90,-2.),r)
	put("bw_kitchen",Vector3(8.7,1.45,-2.4),r)
	bit("hu_fan",Vector3(10.0,1.75,-2.25),Vector3(.36,.36,.28))
	town.crate("hu_meter","metal",Vector3(3.85,1.35,-2.33),.12)
	# 현관 안쪽 등과 문 옆의 화분, 우산
	town.lamp(Vector3(2.2,2.15,-1.2),"ffc987",1.5,4.8)
	bit("bw_hood",Vector3(2.2,2.20,-1.5),Vector3(.34,.14,.34))
	for k: Array in [["plant0",3.6,-.75],["plant2",3.75,-1.4],["plant1",.75,-.7],["bw_bush0",4.6,-1.1],["bw_bush1",6.6,-1.05]]:
		town.loose(k[0],Vector3(k[1],.0,k[2]))
	town.loose("bike_b",Vector3(3.95,0,-1.75),false).rotation.y = .2
	town.lamp(Vector3(5.4,1.5,-1.),"ffcf8c",.9,3.4)
	town.lamp(Vector3(2.1,4.3,-.7),"ffbf74",.6,3.)

func flanks() -> void:
	put("bw_win",Vector3(.98,4.35,-6.4),Vector3.BACK)
	put("hu_win",Vector3(10.6,3.9,-4.6),Vector3.FORWARD)
	put("hu_bath",Vector3(10.6,1.6,-7.6),Vector3.FORWARD)
	put("hu_wing",Vector3(10.6,3.9,-8.4),Vector3.FORWARD)
	for x: float in [3.,8.]:
		put("hu_win" if x<5. else "hu_wing",Vector3(x,3.9,-10.4),Vector3.LEFT)
		put("hu_slit",Vector3(x+.6,1.3,-10.4),Vector3.LEFT)
	town.crate("aircon","metal",Vector3(10.9,.06,-4.),.32,PI*.5)
	for i in 2:      # 가스통
		bit("metal",Vector3(10.85,.03,-5.6-.42*i),Vector3(.32,1.15,.32))
	# 툇마루: 마루널, 유리문, 디딤돌
	for i in 5:
		bit("bw_wood",Vector3(-3.32-i*.115,F-.06,-5.3),Vector3(4.2,.05,.105),PI*.5)
	bit("bw_dark",Vector3(-3.86,F-.10,-5.3),Vector3(4.2,.10,.06),PI*.5)
	for z: float in [-7.3,-5.9,-4.7,-3.3]:
		bit("bw_dark",Vector3(-3.8,0,z),Vector3(.09,F-.08,.09))
	bit("bw_step",Vector3(-4.25,0,-5.8),Vector3(1.1,.20,.46),PI*.5)
	for i in 4:
		var z := -6.8+i*1.
		if i==1:      # 한 짝은 옆으로 밀어 두었다
			z += .92
		bit("bw_glass",Vector3(-3.17+(.05 if i%2 else 0.),F-.02,z),Vector3(1.,2.0,.035),-PI*.5)
	bit("bw_dark",Vector3(-3.17,2.42,-5.3),Vector3(4.1,.08,.12),PI*.5)

func yard() -> void:
	town.loose("bw_pine",Vector3(-3.5,-.05,1.35))
	town.loose("bw_pine2",Vector3(4.6,-.05,2.75))
	for k: Array in [[0,-1.9,2.7,1.],[1,-.5,2.75,.9],[0,.25,1.9,.7],[1,3.1,1.0,.75],[0,3.2,2.3,.9],[1,-4.6,-1.0,.9],[0,6.7,2.8,1.],[1,-4.7,-8.6,1.1]]:
		town.loose("bw_bush%d"%k[0],Vector3(k[1],-.03,k[2])).scale = Vector3.ONE*k[3]
	town.loose("al_toro",Vector3(-2.2,0,1.3))
	town.lamp(Vector3(-2.1,1.1,1.6),"ffb860",.7,2.6)
	town.loose("ch_basin",Vector3(-4.6,0,-3.4))
	for k: Array in [[1.75,-.35,.1,1.25],[.7,-1.0,.5,1.1],[-.2,-1.45,1.1,1.2],[-1.2,-1.75,.2,1.1],[-2.2,-1.9,.8,1.2],[-3.2,-2.2,.4,1.1],[-4.2,-2.9,1.2,1.2],[-4.4,-3.9,.3,1.1],[-4.35,-4.8,.9,1.1]]:
		lay("ch_stone",Vector3(k[0],.025,k[1]),k[2],k[3])
	# 빨랫대
	for x: float in [3.7,7.0]:
		bit("bw_dark",Vector3(x,0,1.35),Vector3(.07,2.05,.07))
		bit("bw_dark",Vector3(x,1.92,1.35),Vector3(.05,.06,.5))
	for z: float in [1.16,1.54]:
		bit("bw_wood",Vector3(5.35,1.98,z),Vector3(3.7,.035,.035))
	for k: Array in [[0,4.65,1.16],[1,6.05,1.54],[2,6.55,1.16],[2,4.3,1.54]]:
		town.crate("bw_wash%d"%k[0],"bw_wash%d"%k[0],Vector3(k[1],1.97-town.extent("bw_wash%d"%k[0]).y,k[2]),.02,0.,true)
