extends RefCounted
## 골목 양옆을 채우는 것: 차양, 간판, 배관, 전선, 빨래, 도랑, 화분과 상자. 벽만 밋밋하면 같은 폭도 넓어 보인다(2026-12-29 사용자).
## 골목 하나는 서쪽 벽 x0, 동쪽 벽 x1, 바닥 높이 y. 물건의 쪽 w 는 서쪽 벽 -1, 동쪽 벽 1.
## 걷는 길은 어디서나 60 cm 넘게 남긴다. 바닥에 놓는 것은 blocks 에 적힌다.
var town: Control
var lanes: RefCounted
var x0 := 0.
var x1 := 0.
var y := 0.

func _init(owner_in: Control,lanes_in: RefCounted) -> void:
	town = owner_in
	lanes = lanes_in

func lane(west: float,east: float,level: float) -> void:
	x0 = west
	x1 = east
	y = level

# 벽에서 안쪽으로 d 만큼 나온 자리
func off(w: float,d: float) -> float: return x0+d if w<0. else x1-d

func block(w: float,d: float,z0: float,z1: float) -> void:
	var a := off(w,-.1)
	var b := off(w,d)
	lanes.blocks.append([minf(a,b),maxf(a,b),z0,z1,y])

func ditch(w: float,z0: float,z1: float) -> void:
	var s: Vector2 = town.extent("cl_ditch")
	town.face("cl_ditch",Vector3(off(w,.04) if w<0. else off(w,.04+s.x),y+.022,z0),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,z1-z0))

# 골함석 차양. 벽 쪽이 높고 까치발이 받친다
func eave(w: float,z0: float,z1: float,high: float,deep := .75) -> void:
	var back := Vector3(off(w,.02),y+high,z0)
	var d := Vector3(-w*deep,-.24,0)
	town.face("cl_tin",back,Vector3.BACK,d.normalized(),Vector2(z1-z0,d.length()))
	town.face("hu_post",back+d+Vector3.UP*.02,Vector3.BACK,Vector3.DOWN,Vector2(z1-z0,.06))
	var n := maxi(2,roundi((z1-z0)/1.4)+1)
	for i in n:
		var z := lerpf(z0+.08,z1-.08,float(i)/(n-1))
		lanes.bar("hu_post",Vector3(back.x,back.y-.03,z),Vector3(back.x+d.x,back.y+d.y-.03,z),.045)
		lanes.bar("hu_post",Vector3(back.x,back.y-.62,z),Vector3(back.x+d.x*.72,back.y+d.y*.72-.03,z),.035)

# 벽을 타고 내려오는 관. run 이 있으면 꺾여서 벽을 따라간다
func pipe(w: float,z: float,high: float,run := 0.) -> void:
	var x := off(w,.07)
	lanes.bar("cl_pipe",Vector3(x,y,z),Vector3(x,y+high,z),.075)
	if run!=0.:
		lanes.bar("cl_pipe",Vector3(x,y+high,z),Vector3(x,y+high,z+run),.075)
	for h: float in [.5,high-.4]:
		town.crate("hu_post","hu_post",Vector3(x,y+h,z),.10,0.,true,Vector2(.10,.035))

func sign_at(n: int,w: float,z: float,high: float) -> void:
	var s: Vector2 = town.extent("cl_sign%d"%n)
	var x := off(w,.12+s.x*.5)
	town.crate("cl_sign%d"%n,"hu_post",Vector3(x,y+high,z),.10,0.,true)
	for h: float in [.05,s.y-.05]:
		lanes.bar("hu_post",Vector3(off(w,0.),y+high+h,z),Vector3(x,y+high+h,z),.03)

func plants(w: float,z: float,n := 1) -> void:
	for i in n:
		town.loose("plant%d"%((i+int(absf(z)*3.))%3),Vector3(off(w,.30),y,z+i*.52))
	block(w,.55,z-.3,z+.52*(n-1)+.3)

func cases(w: float,z: float) -> void:
	town.crate("cl_cases","cl_cases",Vector3(off(w,.24),y,z),.36,-w*PI*.5,true)
	block(w,.5,z-.3,z+.3)

func boxes(w: float,z: float) -> void:
	var s: Vector2 = town.extent("crate")
	for i in 2:
		town.crate("crate","crate",Vector3(off(w,.24+.02*i),y+s.y*i,z+.05*i),.38,-w*PI*.5+.12*i,true)
	block(w,.52,z-.32,z+.32)

func pail(w: float,z: float) -> void:
	town.loose("cl_pail",Vector3(off(w,.26),y,z))
	block(w,.45,z-.28,z+.28)

func unit(w: float,z: float,high: float) -> void:
	var s: Vector2 = town.extent("aircon")
	town.crate("aircon","metal",Vector3(off(w,.24),y+high,z),.32,-w*PI*.5)
	for q: float in [-s.x*.32,s.x*.32]:
		lanes.bar("hu_post",Vector3(off(w,0.),y+high-.03,z+q),Vector3(off(w,.44),y+high-.03,z+q),.04)
		lanes.bar("hu_post",Vector3(off(w,0.),y+high-.32,z+q),Vector3(off(w,.40),y+high-.04,z+q),.03)
	lanes.bar("cl_pipe",Vector3(off(w,.05),y+high+.1,z+s.x*.6),Vector3(off(w,.05),y+.1,z+s.x*.6),.035)

# 골목을 가로지른 장대와 빨래
func wash(n: int,z: float,high: float) -> void:
	var s: Vector2 = town.extent("cl_wash%d"%n)
	var wide := minf(s.x,x1-x0-.1)
	town.face("cl_wash%d"%n,Vector3((x0+x1-wide)*.5,y+high,z),Vector3.RIGHT,Vector3.DOWN,Vector2(wide,s.y))
	lanes.bar("hu_post",Vector3(x0,y+high-.05,z),Vector3(x1,y+high-.05,z),.035)

# 벽에서 벽으로 늘어진 전선. 줄마다 [서쪽 z, 서쪽 높이, 동쪽 z, 동쪽 높이]
func wires(list: Array) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in list:
		town.wire(tool,Vector3(x0,y+k[1],k[0]),Vector3(x1,y+k[3],k[2]),.12+.04*absf(k[0]-k[2]))
	lanes.strand(tool)

func fill() -> void:
	# 샛길 1(찻집과 금붕어 가게 사이)
	lane(27.,30.,0.)
	ditch(-1.,-15.2,-3.5)
	eave(-1.,-8.2,-5.8,2.62,.85)
	eave(1.,-9.9,-8.0,2.62,.7)
	pipe(-1.,-5.2,4.1)
	pipe(1.,-5.0,3.3,-2.6)
	sign_at(1,1.,-4.3,2.4)
	sign_at(3,-1.,-4.9,2.6)
	cases(-1.,-8.9)
	pail(1.,-7.3)
	unit(-1.,-8.6,2.75)
	plants(1.,-10.6,2)
	wires([[-4.6,3.9,-7.,3.2],[-5.2,4.1,-9.4,3.3],[-8.8,3.6,-6.2,3.3],[-9.2,3.7,-9.0,3.4]])
	wash(0,-9.0,3.35)
	# 샛길 2(사진관과 정육점 사이)
	lane(45.4,48.5,0.)
	ditch(1.,-15.2,-3.5)
	eave(1.,-7.7,-5.8,2.65,.8)
	eave(-1.,-9.9,-7.9,2.75,.65)
	pipe(-1.,-5.75,5.2)
	pipe(1.,-9.3,5.0)
	sign_at(0,1.,-4.9,2.75)
	sign_at(2,-1.,-6.15,2.85)
	unit(-1.,-5.0,3.1)
	cases(1.,-9.6)
	boxes(-1.,-7.6)
	plants(-1.,-10.8,2)
	pail(-1.,-6.5)
	wires([[-4.2,4.6,-6.8,4.3],[-5.,4.9,-9.,4.6],[-8.6,4.4,-5.2,4.7],[-9.6,4.2,-8.8,4.1]])
	wash(1,-8.6,4.1)
	# 좁은 골목
	lane(25.4,27.2,0.)
	ditch(1.,4.5,12.)
	eave(-1.,7.9,9.3,2.6,.5)
	eave(1.,5.8,7.1,2.55,.5)
	eave(1.,9.0,10.8,2.6,.5)
	pipe(1.,5.4,4.6)
	pipe(-1.,10.6,4.6,-1.8)
	sign_at(1,-1.,6.2,2.5)
	pail(-1.,6.6)
	cases(-1.,10.2)
	wires([[5.,4.1,7.,3.6],[7.6,3.9,5.8,4.3],[9.,4.2,11.,3.8],[10.4,3.8,8.2,4.4]])
	wash(0,9.6,4.0)
	# 뒷골목 위쪽
	lane(-20.6,-16.6,0.)
	ditch(1.,4.6,17.1)
	eave(-1.,8.0,9.6,2.62,.8)
	eave(1.,8.8,10.2,2.55,.8)
	eave(-1.,12.6,14.2,2.75,.8)
	eave(1.,12.9,16.4,2.75,.8)
	pipe(1.,7.0,2.9)
	pipe(-1.,12.2,4.4)
	sign_at(2,-1.,11.7,2.6)
	sign_at(0,1.,12.6,2.6)
	boxes(1.,7.7)
	cases(1.,8.5)
	unit(1.,6.2,2.2)
	plants(1.,11.6,1)
	pail(-1.,10.8)
	cases(-1.,11.5)
	var b: Node3D = town.loose("bike_s",Vector3(off(-1.,.36),0,15.4),false)
	b.rotation.y = PI*.5
	block(-1.,.65,14.5,16.3)
	wires([[7.4,3.4,9.,2.9],[8.4,3.6,12.6,4.2],[12.4,4.2,9.4,3.0],[13.,4.4,15.4,4.6],[16.4,4.3,13.6,4.6]])
	wash(1,12.4,3.95)
	# 뒷골목 아래쪽
	lanes.lean_in()
	lane(lanes.INNER[0],lanes.INNER[1],-.80)
	ditch(-1.,18.8,44.8)
	eave(1.,21.5,24.3,2.7,.85)
	eave(-1.,20.5,22.6,2.7,.8)
	eave(1.,28.2,29.7,2.6,.7)
	pipe(-1.,24.6,4.2,1.8)
	pipe(1.,24.55,4.)
	sign_at(1,1.,24.7,2.3)
	boxes(1.,20.5)
	pail(1.,24.9)
	cases(-1.,25.2)
	plants(-1.,26.4,2)
	unit(1.,25.4,2.4)
	wires([[20.4,4.1,22.6,3.9],[22.8,4.1,19.8,4.0],[25.4,4.0,28.2,3.4],[29.,4.2,33.4,4.3],[34.2,4.2,38.6,4.1],[39.4,3.8,36.,4.3],[40.,3.7,43.4,4.1],[44.,3.0,41.2,4.0]])
	wash(0,23.4,3.7)
	eave(-1.,29.2,31.6,2.7,.6)
	eave(-1.,34.2,39.8,2.72,.7)
	eave(1.,32.8,38.9,2.85,.75)
	eave(1.,41.4,43.2,2.65,.6)
	eave(-1.,44.9,47.2,2.55,.55)
	pipe(-1.,33.75,4.0)
	pipe(1.,39.4,4.2,1.6)
	pipe(1.,32.45,3.4)
	unit(-1.,32.9,2.1)
	unit(1.,44.4,2.3)
	plants(-1.,29.0,1)
	plants(1.,44.0,1)
	cases(-1.,39.6)
	boxes(-1.,33.9)
	pail(1.,40.0)
	pail(-1.,42.9)
	wash(1,41.2,3.5)
	wash(0,32.2,3.6)
	lanes.lean_out()
