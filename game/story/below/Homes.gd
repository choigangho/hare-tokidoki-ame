class_name HareBelowHomes extends RefCounted
## 카사네 마을의 집과 살림. 진흙이 천천히 밀려와 반쯤 채운 집을 파내고 버팀목을 대 놓았다.
## 이발소, 마을회관, 구멍가게, 인부 쉼터, 수문, 사장의 옛집. 저마다 만지면 일어나는 일이 하나씩 있다.
const COFFEE := Vector3(11.7,.2,-5.4)
## 사장이 앉는 자리. 등이 문 쪽이다.
const SEAT := Vector3(-15.2,-1.75,-10.6)
const HOUSE := -1.75
const TOP := HareBelow.TOP
const LAND := HareBelow.LAND
var b: HareBelow
var form: HareRough

func _init(into: HareBelow) -> void:
	b = into
	form = into.form

func build() -> void:
	barber()
	hall()
	shop()
	rest_room()
	boss_house()
	floodgate()
	yard()
	street()

func sign_board(at: Vector3,yaw: float,wide: float,high: float,text: String,tall: float,kind := "white",ink := Color(.12,.13,.14)) -> void:
	var turn := Basis(Vector3.UP,yaw)
	form.slab(kind,Transform3D(turn,at),Vector3(wide,high,.05),false)
	b.words(text,Transform3D(turn,at+turn*Vector3(0,0,.03)),tall,ink)

func prop(at: Vector3,tall: float,arm := .5,along := 0.) -> void:
	var way := Vector3(cos(along),0,sin(along))*arm
	form.stick("wood",at,at+Vector3(.03,tall,0),.1,.1)
	form.stick("wood",at+Vector3.UP*(tall-.06)-way,at+Vector3.UP*(tall-.04)+way,.1,.1,false)

func bulb(at: Vector3,far: float,power: float,tint := Color(1.,.80,.52)) -> void:
	b.lamp(at-Vector3.UP*.12,far,power,tint)
	var glow := MeshInstance3D.new()
	var round_one := SphereMesh.new()
	round_one.radius = .05
	round_one.height = .1
	round_one.radial_segments = 6
	round_one.rings = 4
	glow.mesh = round_one
	glow.material_override = shining(tint)
	glow.position = at
	b.add_child(glow)
	form.stick("black",at+Vector3.UP*.04,at+Vector3.UP*.5,.012,.012,false)

static func shining(tint: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.albedo_color = tint
	return made

func pane(at: Vector3,size: Vector3,tint: Color) -> void:
	var made := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = size
	made.mesh = block
	made.material_override = shining(tint)
	made.position = at
	b.add_child(made)

# --- 관이 나오는 마당 ---

func yard() -> void:
	# 툇마루와 진흙에 밀려 부서진 미닫이, 처마
	form.box("dark",Vector3(-2.5,.3,-4.),Vector3(-2.38,.38,-1.6),false)
	form.slab("paper",Transform3D(Basis.from_euler(Vector3(.1,PI*.5,.28)),Vector3(-3.05,1.15,-3.2)),Vector3(.85,1.6,.04),false)
	form.slab("dark",Transform3D(Basis.from_euler(Vector3(0,PI*.5,-.2)),Vector3(-2.98,1.2,-2.2)),Vector3(.8,1.5,.05),false)
	b.hump(form,Vector3(-3.1,.3,-1.9),.75,1.1,"clay")
	form.slab("tile",Transform3D(Basis(Vector3.BACK,-.32),Vector3(-2.5,2.35,-2.8)),Vector3(1.5,.1,2.7),false)
	for i in range(4):
		form.stick("wood",Vector3(-3.1,2.45,-3.9+i*.75),Vector3(-1.9,2.12,-3.9+i*.75),.06,.08,false)
	# 널어 둔 채 묻힌 빨래와 세발자전거, 화분, 물 받는 통
	for x: float in [-1.7,.0]:
		form.stick("wood",Vector3(x,0,-4.35),Vector3(x+.04,1.75,-4.35),.05,.05,false)
	form.stick("iron",Vector3(-1.9,1.72,-4.35),Vector3(.2,1.7,-4.35),.03,.03,false)
	for one: Array in [[-1.45,"white",.55],[-.95,"cloth",.75],[-.45,"mat",.45]]:
		form.slab(one[1],Transform3D(Basis(Vector3.UP,.08),Vector3(one[0],1.7-one[2]*.5,-4.34)),Vector3(.38,one[2],.015),false)
	form.root("red",PackedVector3Array([Vector3(1.75,.2,-3.95),Vector3(1.95,.42,-3.8),Vector3(2.2,.2,-3.6)]),PackedFloat32Array([.035,.03,.035]),false)
	form.stick("red",Vector3(1.75,.42,-3.95),Vector3(1.72,.62,-3.97),.03,.03,false)
	form.stick("black",Vector3(1.58,.62,-4.05),Vector3(1.88,.62,-3.89),.03,.03,false)
	for p: Vector2 in [Vector2(1.72,-3.97),Vector2(2.1,-3.44),Vector2(2.3,-3.74)]:
		form.slab("black",Transform3D(Basis(Vector3.UP,.5),Vector3(p.x,.13,p.y)),Vector3(.25,.25,.04),false)
	form.box("iron",Vector3(2.05,0,-1.3),Vector3(2.6,.55,-.75))
	form.box("black",Vector3(2.1,.5,-1.25),Vector3(2.55,.56,-.8),false)
	for i in range(4):
		form.root("tile",PackedVector3Array([Vector3(-1.9+i*.34,0,-.75),Vector3(-1.9+i*.34,.2,-.75)]),PackedFloat32Array([.08,.12]),false)
	b.hump(form,Vector3(2.7,-.05,-2.6),.8,1.5,"clay")
	prop(Vector3(-1.95,0,-1.1),2.6,.5)
	prop(Vector3(1.75,0,-4.55),2.6,.6)
	# 대문. 문짝 하나는 진흙에 반쯤 묻혔다.
	form.box("dark",Vector3(.28,0,-5.),Vector3(.42,2.1,-4.86))
	form.box("dark",Vector3(1.58,0,-5.),Vector3(1.72,2.1,-4.86))
	form.box("dark",Vector3(.2,2.02,-5.05),Vector3(1.8,2.16,-4.8),false)
	# 신발 자국. 작은 것이 앞서고 여자 구두가 뒤따른다.
	for i in range(12):
		var z := -.8-i*.36
		form.slab("moss",Transform3D(Basis(Vector3.UP,.1*sin(i*2.)),Vector3(.25+i*.055+(.07 if i%2 else -.07),.012,z)),Vector3(.06,.008,.15),false)
		form.slab("black",Transform3D(Basis(Vector3.UP,.1*sin(i*2.)),Vector3(.55+i*.04+(.08 if i%2 else -.08),.012,z-.15)),Vector3(.075,.008,.2),false)
	bulb(Vector3(-.6,2.3,-2.8),5.5,.8)

# --- 골목에 비어져 나온 동네 ---

func street() -> void:
	for one: Array in [[Vector3(-3.6,-.05,-9.5),2.35],[Vector3(3.2,0,-8.1),2.35],[Vector3(8.2,.1,-9.9),2.3],[Vector3(10.5,.35,-12.4),2.3],[Vector3(11.9,.8,-18.4),2.3],[Vector3(.5,.2,-11.2),2.3],[Vector3(-1.9,.5,-17.2),3.],[Vector3(4.2,.5,-13.1),3.],[Vector3(6.,1.2,-23.3),2.4],[Vector3(-6.,1.2,-23.3),2.4],[Vector3(-7.4,-.9,-9.5),2.5]]:
		prop(one[0],one[1],.55,.2*one[0].x)
	# 흙 사이로 드러난 집들의 앞면. [왼쪽 아래, 보는 쪽 각도, 너비, 불빛]
	for one: Array in [[Vector3(-4.,0,-9.5),0.,1.8,false],[Vector3(5.7,.1,-9.9),0.,2.2,true],[Vector3(3.15,.05,-8.08),PI,1.2,false],[Vector3(10.5,.3,-11.2),PI*.5,1.6,false],[Vector3(11.9,.55,-15.6),-PI*.5,1.9,true],[Vector3(10.5,.85,-18.),PI*.5,1.5,false],
			[Vector3(-6.6,-.65,-9.5),0.,1.6,true],[Vector3(8.2,TOP,-24.7),0.,2.2,false],[Vector3(5.1,TOP,-23.3),PI,2.,true],[Vector3(-3.2,TOP,-23.3),PI,2.2,false],[Vector3(-6.2,TOP,-24.7),0.,1.8,true],[Vector3(.5,.1,-10.),PI*.5,1.3,false],[Vector3(-10.9,LAND-.9,-15.2),-PI*.5,1.2,false]]:
		front(one[0],one[1],one[2],one[3])
	# 기와 처마들
	for one: Array in [[Vector3(-6.4,1.9,-8.25),.42,2.6,0.],[Vector3(4.8,2.25,-8.15),.4,2.2,0.],[Vector3(10.6,2.5,-12.4),.35,2.4,PI*.5],[Vector3(8.6,2.2,-8.6),.35,2.2,0.],[Vector3(-.6,TOP+2.1,-24.9),-.4,3.,0.]]:
		form.slab("tile",Transform3D(Basis(Vector3.UP,one[3])*Basis(Vector3.RIGHT,one[1]),one[0]),Vector3(one[2],.09,.9),false)
	# 우체통, 기운 전봇대, 자전거 한 대, 담장, 돌로 쌓은 축대
	form.box("red",Vector3(-1.5,0,-9.98),Vector3(-1.05,1.2,-9.58))
	form.box("black",Vector3(-1.42,.9,-9.58),Vector3(-1.13,.95,-9.56),false)
	form.root("concrete",PackedVector3Array([Vector3(-2.3,-.3,-9.62),Vector3(-2.2,1.4,-9.6),Vector3(-2.,2.8,-9.5)]),PackedFloat32Array([.17,.16,.15]))
	form.box("stone",Vector3(2.6,0,-9.75),Vector3(4.8,1.15,-9.55))
	form.box("stone",Vector3(-10.6,LAND-.2,-9.75),Vector3(-7.8,-.2,-9.5))
	for x: float in [6.35,7.25]:
		form.root("black",PackedVector3Array([Vector3(x-.3,.4,-9.852),Vector3(x-.2,.68,-9.85),Vector3(x,.76,-9.38),Vector3(x+.2,.68,-9.85),Vector3(x+.3,.4,-9.852),Vector3(x+.2,.16,-9.854),Vector3(x,.1,-9.855),Vector3(x-.2,.16,-9.854),Vector3(x-.3,.4,-9.852)]),PackedFloat32Array([.018,.018,.018,.018,.018,.018,.018,.018,.018]),false)
	form.stick("iron",Vector3(6.35,.42,-9.852),Vector3(6.95,.72,-9.85),.03,.03,false)
	form.stick("iron",Vector3(6.75,.35,-9.852),Vector3(6.6,.88,-9.85),.03,.03,false)
	form.box("black",Vector3(6.48,.88,-9.858),Vector3(6.72,.94,-9.33),false)
	# 방향을 알려 주는 회사 팻말
	sign_board(Vector3(2.5,1.6,-9.62),0.,.8,.44,"↑ 공터   → 쉼터\n← 수문",.105,"yellow")
	sign_board(Vector3(11.95,1.55,-10.6),-PI*.5,.6,.36,"윗골목 ↑\n구멍가게",.09,"yellow")
	sign_board(Vector3(3.6,TOP+1.65,-24.74),0.,.9,.34,"← 신사   관계자만",.11,"yellow")
	# 윗골목의 옛 신사 길 표시: 돌등 둘과 붉은 기둥 토막
	for x: float in [-10.6,-6.6]:
		form.box("stone",Vector3(x-.2,TOP,-24.75),Vector3(x+.2,TOP+.2,-24.4))
		form.box("stone",Vector3(x-.08,TOP+.2,-24.65),Vector3(x+.08,TOP+.8,-24.5))
		form.box("stone",Vector3(x-.24,TOP+.8,-24.8),Vector3(x+.24,TOP+1.2,-24.34))
	form.root("red",PackedVector3Array([Vector3(5.4,TOP+.1,-25.8),Vector3(7.5,TOP+.5,-25.3)]),PackedFloat32Array([.13,.13]),false)
	b.hump(form,Vector3(7.3,TOP,-25.9),.7,.9,"clay")
	for one: Array in [[Vector3(-2.4,2.2,-8.7),4.5,.7],[Vector3(.9,2.1,-7.),3.5,.5],[Vector3(3.8,2.2,-8.6),4.6,.7],[Vector3(8.6,2.3,-9.),4.6,.6],[Vector3(11.,2.4,-12.8),4.6,.65],[Vector3(11.3,3.,-18.),4.8,.65],[Vector3(1.,2.3,-11.2),4.,.55],[Vector3(8.,TOP+2.2,-23.8),5.,.6],[Vector3(2.,TOP+2.1,-23.9),5.,.7],[Vector3(-4.6,TOP+2.2,-23.8),5.,.6],[Vector3(-9.6,TOP+2.1,-23.8),4.6,.7],[Vector3(-7.6,1.,-8.6),4.6,.6],[Vector3(-11.2,.2,-9.2),4.4,.6],[Vector3(-11.4,-.1,-13.),5.,.6],[Vector3(-11.3,1.8,-18.4),5.,.6]]:
		bulb(one[0],one[1],one[2])


# 회벽과 널판 밑단, 살창. 반쯤 흙에 묻혀 있고 몇 집은 안쪽에 인부의 등이 켜져 있다.
func front(at: Vector3,yaw: float,wide: float,lit: bool) -> void:
	var turn := Basis(Vector3.UP,yaw)
	var put := func(kind: String,low: Vector3,high: Vector3,solid := false) -> void:
		form.slab(kind,Transform3D(turn,at+turn*((low+high)*.5)),high-low,solid)
	put.call("wall",Vector3(0,-.4,-.12),Vector3(wide,2.15,.02),true)
	put.call("dark",Vector3(0,-.4,.02),Vector3(wide,.62,.05))
	for x: float in [0.,wide-.1]:
		put.call("wood",Vector3(x,-.4,.02),Vector3(x+.1,2.2,.09))
	put.call("wood",Vector3(-.08,2.05,0.),Vector3(wide+.08,2.2,.1))
	var a := wide*.24
	var b_ := wide*.8
	put.call("wood",Vector3(a-.05,.8,.02),Vector3(b_+.05,.87,.08))
	put.call("wood",Vector3(a-.05,1.6,.02),Vector3(b_+.05,1.67,.08))
	if lit:
		var glow := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(b_-a,.75,.01)
		glow.mesh = sheet
		glow.material_override = shining(Color(.62,.46,.24))
		glow.transform = Transform3D(turn,at+turn*Vector3((a+b_)*.5,1.24,.03))
		b.add_child(glow)
		b.lamp(at+turn*Vector3((a+b_)*.5,1.25,.35),2.4,.45,Color(1.,.76,.42))
	else:
		put.call("black",Vector3(a,.87,.02),Vector3(b_,1.6,.03))
	var count := int((b_-a)/.12)
	for i in range(count+1):
		var x := lerpf(a,b_,i/float(count))
		if not lit and (i*5+int(wide*10.))%7==0:
			continue
		put.call("dark",Vector3(x-.012,.85,.03),Vector3(x+.012,1.62,.06))
	b.hump(form,at+turn*Vector3(wide*.95,-.1,.0),.42,.75,"clay",false)

# --- 이발소 ---

func barber() -> void:
	b.dig(3.6,-7.2,7.6,-3.6,.15,2.35,["vinyl","wall","dark"])
	b.dig(4.4,-8.,5.2,-7.2,.1,1.95,["concrete","dark","dark"])
	b.dig(3.2,-5.6,3.6,-4.4,.45,1.4,["wood","wood","wood"])
	b.dig(6.4,-4.4,7.6,-3.6,.4,1.9,["wood","wall","dark"])
	# 삼색 기둥, 거울과 선반, 세면대, 기다리는 의자
	for i in range(6):
		form.box(["red","white","black"][i%3],Vector3(4.18,.9+i*.13,-8.18),Vector3(4.32,1.03+i*.13,-8.04),false)
	form.box("iron",Vector3(4.15,.82,-8.2),Vector3(4.35,.9,-8.02),false)
	pane(Vector3(6.,1.45,-3.63-.8+.42),Vector3(.02,.02,.02),Color.BLACK)
	form.box("dark",Vector3(4.2,.85,-3.72),Vector3(6.2,1.95,-3.62),false)
	form.box("iron",Vector3(4.26,.92,-3.74),Vector3(5.16,1.88,-3.71),false)
	form.box("iron",Vector3(5.24,.92,-3.74),Vector3(6.14,1.88,-3.71),false)
	form.box("white",Vector3(4.2,.72,-4.05),Vector3(6.2,.82,-3.62))
	for i in range(5):
		form.root(["white","red","moss","yellow","white"][i],PackedVector3Array([Vector3(4.35+i*.17,.82,-3.8),Vector3(4.35+i*.17,.98+.03*(i%2),-3.8)]),PackedFloat32Array([.03,.022]),false)
	form.box("dark",Vector3(7.1,.15,-6.8),Vector3(7.5,.55,-4.9))
	form.box("cloth",Vector3(7.12,.55,-6.75),Vector3(7.48,.62,-4.95),false)
	sign_board(Vector3(3.65,1.55,-6.2),PI*.5,.7,.85,"이발\n\n어른   1800엔\n아이   1200엔\n면도    900엔\n\n화요일 쉽니다",.075)
	b.hump(form,Vector3(3.7,.1,-4.9),.95,1.35,"clay")
	b.hump(form,Vector3(7.5,.1,-3.7),.75,1.1,"clay")
	prop(Vector3(6.7,.15,-7.05),2.3,.5)
	bulb(Vector3(5.4,2.1,-5.6),5.2,.85,Color(.86,.92,.84))

func chair() -> void:
	b.chair = b.piece(Vector3(5.2,.15,-4.95),func(into: HareRough) -> void:
		into.root("iron",PackedVector3Array([Vector3.ZERO,Vector3(0,.1,0),Vector3(0,.42,0)]),PackedFloat32Array([.3,.1,.08]),false)
		into.box("red",Vector3(-.27,.42,-.27),Vector3(.27,.56,.27))
		into.slab("red",Transform3D(Basis(Vector3.RIGHT,.16),Vector3(0,.92,.31)),Vector3(.5,.8,.12))
		into.box("red",Vector3(-.15,1.28,.34),Vector3(.15,1.5,.44),false)
		for x: float in [-.33,.33]:
			into.box("white",Vector3(x-.05,.68,-.25),Vector3(x+.05,.75,.25),false)
			into.box("iron",Vector3(x-.03,.42,.14),Vector3(x+.03,.68,.2),false)
		into.box("iron",Vector3(-.2,.12,-.62),Vector3(.2,.17,-.35),false))

# --- 마을회관 ---

func hall() -> void:
	b.dig(-8.8,-7.2,-3.6,-3.6,-.1,2.6,["wood","wall","dark"])
	b.dig(-5.2,-8.,-4.4,-7.2,-.08,1.95,["concrete","dark","dark"])
	# 한 단 높은 자리(다다미)와 물건 넣는 구석
	b.dig(-8.8,-5.6,-6.4,-3.6,.18,2.3,["mat","wall","dark"])
	b.dig(-9.2,-5.2,-8.8,-4.,.5,1.5,["wood","wood","wood"])
	# 긴 상과 방석, 접는 의자, 칠판, 전화 받던 책상
	form.box("wood",Vector3(-8.2,.46,-5.1),Vector3(-6.7,.5,-4.4))
	for p: Vector2 in [Vector2(-8.12,-5.04),Vector2(-6.82,-5.04),Vector2(-8.12,-4.5),Vector2(-6.82,-4.5)]:
		form.box("wood",Vector3(p.x,.18,p.y),Vector3(p.x+.05,.46,p.y+.05),false)
	for p: Vector2 in [Vector2(-8.,-3.95),Vector2(-7.1,-3.9),Vector2(-7.6,-5.4)]:
		form.slab("cloth",Transform3D(Basis(Vector3.UP,p.x),Vector3(p.x,.21,p.y)),Vector3(.5,.06,.5),false)
	form.box("moss",Vector3(-6.2,.75,-3.68),Vector3(-4.6,1.75,-3.62),false)
	b.words("8월 12일 태풍 대비\n\n수문 당번  미나세\n대피  회관 → 신사\n노인 먼저",Transform3D(Basis(Vector3.UP,PI),Vector3(-5.4,1.27,-3.69)),.1,Color(.86,.86,.78))
	form.box("wood",Vector3(-4.3,-.1,-5.9),Vector3(-3.7,.62,-4.5))
	form.box("black",Vector3(-4.15,.62,-5.5),Vector3(-3.85,.72,-5.2),false)
	form.stick("black",Vector3(-4.12,.77,-5.52),Vector3(-4.12,.77,-5.2),.06,.05,false)
	form.box("iron",Vector3(-4.2,.62,-5.05),Vector3(-3.85,.71,-4.75),false)
	pane(Vector3(-4.21,.67,-4.84),Vector3(.01,.02,.02),Color(1.,.2,.12))
	for i in range(3):
		form.slab("iron",Transform3D(Basis.from_euler(Vector3(.2,.1*i,.12)),Vector3(-6.05+i*.1,.38,-7.0+i*.05)),Vector3(.42,.85,.03),false)
	b.hump(form,Vector3(-8.7,-.1,-6.9),1.15,1.8,"clay")
	b.hump(form,Vector3(-4.,-.1,-3.7),.7,.9,"clay")
	prop(Vector3(-6.5,-.1,-6.),2.5,.7)
	sign_board(Vector3(-4.05,1.5,-8.16),PI,.3,.95,"카\n사\n네\n마\n을\n회\n관",.1,"wood",Color(.05,.04,.04))
	bulb(Vector3(-6.2,2.2,-5.2),5.6,.8)

# --- 구멍가게 ---

func shop() -> void:
	b.dig(6.4,-16.4,10.,-12.4,.45,2.3,["concrete","wall","dark"])
	b.dig(10.,-14.8,10.4,-14.,.5,1.95,["concrete","dark","dark"])
	b.dig(5.6,-15.6,6.4,-13.2,.7,1.9,["mat","wood","dark"])
	b.dig(8.,-16.8,9.6,-16.4,.75,1.4,["wood","wood","wood"])
	# 과자 진열대와 유리병, 아이스크림 통, 뽑기 기계, 계산대의 장부
	for y: float in [.45,.85,1.2]:
		form.box("wood",Vector3(7.,y+.18,-12.95),Vector3(9.6,y+.23,-12.45))
		for i in range(9):
			var x := 7.12+i*.28
			if (i*7+int(y*10.))%4==0:
				continue
			form.slab(["red","yellow","white","cloth","moss"][(i+int(y*9.))%5],Transform3D(Basis(Vector3.UP,.3*sin(i*3.)),Vector3(x,y+.31,-12.7)),Vector3(.17,.15,.12),false)
	form.box("white",Vector3(6.5,.45,-16.3),Vector3(7.6,1.2,-15.7))
	form.box("red",Vector3(6.5,1.08,-15.72),Vector3(7.6,1.18,-15.69),false)
	form.box("wood",Vector3(6.6,.45,-14.9),Vector3(7.1,1.15,-13.6))
	form.box("paper",Vector3(6.72,1.15,-14.5),Vector3(6.98,1.18,-14.15),false)
	form.box("red",Vector3(9.35,.45,-15.75),Vector3(9.85,.95,-15.3))
	form.box("white",Vector3(9.38,.95,-15.72),Vector3(9.82,1.4,-15.33),false)
	form.box("red",Vector3(9.35,1.4,-15.75),Vector3(9.85,1.48,-15.3),false)
	for i in range(8):
		form.root(["red","yellow","white","moss"][i%4],PackedVector3Array([Vector3(9.45+(i%4)*.1,1.+floorf(i/4.)*.13,-15.32),Vector3(9.45+(i%4)*.1,1.08+floorf(i/4.)*.13,-15.32)]),PackedFloat32Array([.045,.045]),false)
	form.stick("iron",Vector3(9.6,.78,-15.3),Vector3(9.6,.78,-15.22),.12,.04,false)
	for i in range(4):
		form.slab(["yellow","white","red","white"][i],Transform3D(Basis(Vector3.UP,PI*.5),Vector3(6.44,1.75,-15.4+i*.5)),Vector3(.32,.46,.01),false)
	b.hump(form,Vector3(8.6,.4,-16.6),.95,1.2,"clay")
	b.hump(form,Vector3(5.9,.65,-13.4),.7,1.,"clay")
	prop(Vector3(8.4,.45,-14.4),2.2,.6)
	sign_board(Vector3(10.34,2.12,-13.5),PI*.5,1.,.3,"과자  담배",.16,"red",Color(.9,.86,.72))
	bulb(Vector3(8.2,2.3,-14.8),5.2,.8)

# --- 인부 쉼터와 철문으로 오르는 계단 ---

func rest_room() -> void:
	b.dig(8.4,-7.6,12.,-3.6,.2,2.4,["concrete","clay","dark"],.12)
	b.dig(9.2,-8.4,10.,-7.6,.2,2.,["concrete","dark","dark"])
	b.dig(10.8,-3.6,12.,1.2,func(_x: float,z: float) -> float: return .2+.2*clampf(floorf((z+3.6)/.4+.001)+1.,0.,12.),2.4,["concrete","concrete","concrete"],0.,true)
	b.dig(10.8,1.2,12.,2.4,2.6,2.4,["concrete","concrete","concrete"])
	form.box("iron",Vector3(10.95,2.6,2.3),Vector3(11.85,4.7,2.42))
	form.box("yellow",Vector3(10.95,3.5,2.27),Vector3(11.85,3.62,2.3),false)
	# 자판기, 긴 의자, 안전모 걸이, 일지가 놓인 책상, 난로
	var v := COFFEE
	form.box("red",Vector3(v.x-.3,.2,v.z-.5),Vector3(v.x+.3,1.95,v.z+.5))
	pane(Vector3(v.x-.31,1.38,v.z),Vector3(.02,.66,.8),Color(.9,.92,.84))
	for i in range(10):
		form.box(["white","yellow","black","red"][i%4],Vector3(v.x-.345,1.13+floorf(i/5.)*.3,v.z-.34+(i%5)*.15),Vector3(v.x-.32,1.33+floorf(i/5.)*.3,v.z-.25+(i%5)*.15),false)
	form.box("black",Vector3(v.x-.33,.42,v.z-.3),Vector3(v.x-.3,.66,v.z+.3),false)
	form.box("wood",Vector3(8.45,.55,-6.9),Vector3(8.85,.62,-4.6))
	for z: float in [-6.8,-4.75]:
		form.box("iron",Vector3(8.5,.2,z),Vector3(8.8,.55,z+.06),false)
	form.box("wood",Vector3(9.,.2,-4.15),Vector3(10.4,.88,-3.65))
	form.slab("white",Transform3D(Basis(Vector3.UP,.2),Vector3(9.55,.9,-3.9)),Vector3(.22,.02,.3),false)
	form.root("white",PackedVector3Array([Vector3(10.1,.88,-3.9),Vector3(10.1,.97,-3.9)]),PackedFloat32Array([.035,.04]),false)
	for i in range(4):
		form.root("yellow",PackedVector3Array([Vector3(8.5,1.62,-6.7+i*.5),Vector3(8.56,1.74,-6.7+i*.5),Vector3(8.58,1.8,-6.7+i*.5)]),PackedFloat32Array([.15,.12,.04]),false)
	form.root("iron",PackedVector3Array([Vector3(10.4,.2,-6.),Vector3(10.4,.62,-6.),Vector3(10.4,.66,-6.)]),PackedFloat32Array([.2,.2,.12]))
	sign_board(Vector3(10.3,1.6,-7.56),0.,.95,.62,"안전제일\n\n조식권은 본인만\n땅속에서 뛰지 말 것",.085)
	bulb(Vector3(10.,2.3,-5.6),5.4,.8,Color(.9,.94,1.))
	bulb(Vector3(11.4,4.6,1.4),3.8,.6,Color(.9,.94,1.))

# --- 사장의 옛집. 여기만 말끔하게 치워 놓았다. ---

func boss_house() -> void:
	var y := HOUSE
	b.dig(-18.,-13.2,-12.4,-8.,y,2.35,["mat","wall","dark"])
	b.dig(-12.4,-9.2,-12.,-8.4,y-.05,1.95,["wood","dark","dark"])
	b.dig(-17.6,-13.6,-16.8,-13.2,y-.05,1.9,["wood","dark","dark"])
	b.dig(-18.,-16.4,-14.4,-13.6,y-.2,2.3,["wood","wall","dark"])
	b.dig(-18.4,-11.6,-18.,-9.6,y+.15,1.9,["wood","wood","dark"])
	b.dig(-14.,-13.6,-12.8,-13.2,y+.4,1.5,["wood","wood","wood"])
	# 딸의 밥상
	var t := Vector3(-15.2,y,-11.35)
	form.box("wood",t+Vector3(-.5,.3,-.35),t+Vector3(.5,.35,.35))
	for x: float in [-.45,.4]:
		for z: float in [-.3,.25]:
			form.box("wood",t+Vector3(x,0,z),t+Vector3(x+.05,.3,z+.05),false)
	form.root("red",PackedVector3Array([t+Vector3(-.18,.35,.02),t+Vector3(-.18,.42,.02)]),PackedFloat32Array([.035,.065]),false)
	form.root("white",PackedVector3Array([t+Vector3(-.18,.42,.02),t+Vector3(-.18,.47,.02)]),PackedFloat32Array([.055,.02]),false)
	form.root("white",PackedVector3Array([t+Vector3(.12,.35,.08),t+Vector3(.12,.41,.08)]),PackedFloat32Array([.03,.06]),false)
	form.slab("yellow",Transform3D(Basis.IDENTITY,t+Vector3(.02,.37,-.18)),Vector3(.22,.03,.09),false)
	form.stick("red",t+Vector3(-.05,.36,.24),t+Vector3(.12,.36,.25),.01,.01,false)
	form.slab("cloth",Transform3D(Basis(Vector3.UP,.1),t+Vector3(0,.035,.75)),Vector3(.52,.07,.52),false)
	form.slab("red",Transform3D(Basis(Vector3.UP,.1),t+Vector3(0,.035,-.7)),Vector3(.42,.07,.42),false)
	# 키를 잰 기둥, 장롱, 사진, 벽시계, 아이 책가방
	form.box("dark",Vector3(-16.72,y,-13.18),Vector3(-16.56,y+2.35,-13.02))
	for h: float in [.74,.86,.97,1.09,1.2,1.31]:
		form.box("white",Vector3(-16.71,y+h,-13.02),Vector3(-16.57,y+h+.012,-13.01),false)
	form.box("dark",Vector3(-17.95,y,-9.85),Vector3(-17.4,y+1.75,-8.1))
	form.box("wood",Vector3(-15.8,y,-8.5),Vector3(-14.4,y+.75,-8.05))
	form.box("dark",Vector3(-15.35,y+.75,-8.25),Vector3(-14.95,y+1.2,-8.2),false)
	form.box("white",Vector3(-15.31,y+.79,-8.255),Vector3(-14.99,y+1.16,-8.24),false)
	form.slab("red",Transform3D(Basis(Vector3.UP,.4),Vector3(-14.1,y+.17,-12.9)),Vector3(.28,.34,.18),false)
	# 부엌: 김이 오르는 주전자
	form.box("iron",Vector3(-17.9,y-.2,-16.35),Vector3(-15.2,y+.6,-15.8))
	form.root("yellow",PackedVector3Array([Vector3(-16.,y+.6,-16.1),Vector3(-16.,y+.72,-16.1),Vector3(-16.,y+.8,-16.1)]),PackedFloat32Array([.11,.13,.05]),false)
	form.box("white",Vector3(-14.95,y-.2,-16.3),Vector3(-14.45,y+1.4,-15.7))
	form.box("dark",Vector3(-17.98,y+1.1,-16.3),Vector3(-15.2,y+1.6,-16.),false)
	bulb(Vector3(-15.2,y+2.,-10.9),5.6,1.1,Color(1.,.74,.42))
	bulb(Vector3(-16.4,y+1.9,-14.9),4.,.7)

# --- 수문 ---

func floodgate() -> void:
	var y := -2.7
	form.box("iron",Vector3(-9.72,y,-14.7),Vector3(-9.6,y+1.7,-13.3))
	for z: float in [-14.4,-14.,-13.6]:
		form.box("iron",Vector3(-9.8,y,z-.04),Vector3(-9.7,y+1.7,z+.04),false)
	form.stick("iron",Vector3(-9.95,y+1.7,-14.),Vector3(-9.95,y+2.6,-14.),.06,.06,false)
	var hub := Vector3(-10.05,y+1.35,-14.)
	var ring := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in range(13):
		var a := i*TAU/12.
		ring.append(hub+Vector3(0,cos(a),sin(a))*.33)
		thick.append(.022)
	form.root("red",ring,thick,false)
	for i in range(3):
		var a := i*TAU/3.
		form.stick("red",hub,hub+Vector3(0,cos(a),sin(a))*.33,.03,.03,false)
	# 쇠사슬과 자물쇠
	form.root("iron",PackedVector3Array([hub+Vector3(-.02,.3,.1),hub+Vector3(-.05,.05,.2),hub+Vector3(-.04,-.35,.05)]),PackedFloat32Array([.02,.02,.02]),false)
	form.box("yellow",hub+Vector3(-.09,-.42,-.02),hub+Vector3(-.02,-.28,.12),false)
	sign_board(Vector3(-10.4,y+1.65,-13.22),PI,.7,.5,"배수로 수문\n비 오는 날 꼭 열 것\n카사네 마을회",.075)

# --- 만지면 일어나는 일 ---

func things_to_touch() -> void:
	chair()
	b.water(Vector3(-12.05,-3.4,-18.),Vector3(-9.6,HareBelow.WET,-9.6))
	b.spade = b.piece(Vector3(-12.75,HOUSE+.02,-10.2),func(into: HareRough) -> void:
		into.stick("wood",Vector3(0,.25,0),Vector3(0,1.15,0),.035,.035,false)
		into.box("iron",Vector3(-.015,0,-.1),Vector3(.015,.3,.1),false)
		into.stick("wood",Vector3(0,1.15,-.07),Vector3(0,1.15,.07),.03,.03,false))
	HareStoryBank.loop(b,"bed_vend",COFFEE,0.,1.6)
	HareStoryBank.loop(b,"bed_feast",Vector3(0,3.5,2.),-4.,4.)
	var spun := [0]
	b.thing(Vector3(5.2,1.,-4.95),"의자 돌려 보기",func() -> void:
		spun[0] += 1
		HareStoryBank.play(b,"creak",5.,Vector3(5.2,.6,-4.95))
		b.chair_goal += PI*.75
		if spun[0]==1:
			b.say("아직 돌아가네.")
		elif spun[0]==2:
			b.say("앉은 데만 먼지가 없다."),1.7)
	b.look_at_it(Vector3(5.2,1.4,-3.74),"거울 보기","흙투성이다. 이런 얼굴로 애를 찾았네.",Callable(),1.6)
	b.thing(Vector3(-4.,.75,-4.9),"전화 녹음 듣기",calls,1.6)
	b.thing(Vector3(-7.45,.55,-4.75),"상 위의 종이 보기",func() -> void:
		b.tell.found("petition","리조트 반대 서명","카사네 마을에 리조트를 짓는 것에 반대합니다.\n\n예순여섯 집 가운데 예순여섯 집.\n\n(맨 끝 줄, 다른 펜으로)\n모리베 씨는 우리 마을 사람이니 말하면 알아들을 것이다.","paper"),1.7)
	b.look_at_it(Vector3(-5.4,1.3,-3.7),"칠판 보기","대피는 신사로. …다들 신사로 가던 중이었나.",Callable(),1.9)
	b.thing(Vector3(6.85,1.2,-14.3),"외상 장부 보기",func() -> void:
		b.tell.found("tab_book","구멍가게 외상 장부","7월\n\n치사  소다 하나, 뽑기 둘\n이발소 겐  풍선껌\n미도리네 쌍둥이  아이스크림 둘(반씩 나눠 먹음)\n\n8월\n\n치사  소다 하나. 아빠가 토요일에 갚는다고 함\n\n(그 뒤로는 비어 있다)","note"),1.7)
	var drawn := [0]
	b.thing(Vector3(9.6,.95,-15.3),"뽑기 돌리기",func() -> void:
		drawn[0] += 1
		b.chirp([[520,.03],[0,.05],[430,.03],[0,.05],[470,.03]],-20.)
		HareStoryBank.play(b,"trunk",-6.,Vector3(9.6,.8,-15.3),1.8)
		if drawn[0]==1:
			b.say("안에 동전이 끼어 있었네. …고무 공룡.")
			HareStoryBag.mark("toy_dino")
		else:
			b.say("이제 안 나온다."),1.5)
	b.thing(COFFEE+Vector3(-.4,.9,0),"커피 뽑기",func() -> void:
		b.chirp([[1320,.08]],-20.)
		await b.wait(.7)
		HareStoryBank.play(b,"trunk",-2.,COFFEE+Vector3(-.3,.4,0),1.5)
		b.say("따뜻하다. 방금 채웠나 본데." if not HareStoryBag.did("coffee") else "두 개는 됐다.")
		HareStoryBag.mark("coffee"),1.7)
	b.thing(Vector3(9.55,.95,-3.9),"작업 일지 보기",func() -> void:
		b.tell.found("work_log","작업 일지","억지로 데려가면 흔적이 남는다.\n아이가 들어가면 어머니가 가고, 아버지가 간다.\n부르지 않아도 온다.\n\n8월  하라다 셋. 석 달 갔음.\n11월 29일 02:14  셋. 구덩이는 낮에 파 둘 것.\n\n(아래에 볼펜으로)  야간수당 언제 나오나요?","paper"),1.7)
	b.look_at_it(Vector3(11.4,3.6,2.3),"철문 보기","이쪽에는 손잡이가 없다.",Callable(),1.7)
	b.look_at_it(Vector3(-10.05,-1.35,-14.),"수문 손잡이 보기","모리베 토건 자물쇠다. 그날 밤 물을 가둔 게 그 할아버지였어.",Callable(),1.8)
	b.look_at_it(Vector3(-16.64,HOUSE+1.05,-13.),"기둥의 눈금 보기","아홉 살에서 끝난다.",Callable(),1.6)
	b.thing(Vector3(-15.2,HOUSE+.45,-11.35),"밥상 보기",func() -> void: b.say("밥에서 김이 난다. 매일 차리는구나."),1.6,func() -> bool: return not b.boss.here())
	b.look_at_it(Vector3(-15.15,HOUSE+1.,-8.25),"사진 보기","젊은 할아버지와 여자아이. 신사 앞이다.",Callable(),1.6)
	b.thing(Vector3(-12.75,HOUSE+.95,-10.2),"벽의 삽 집어 들기",b.raise_spade,1.6,func() -> bool: return b.boss.here() and b.boss.idle=="Sitting_Idle_Loop")

# 회관 전화에 남은 그날 밤의 목소리
func calls() -> void:
	if b.said.has("calls"):
		return
	b.said.calls = true
	b.chirp([[980,.18],[0,.1]],-20.)
	await b.wait(.5)
	for line: Array in [["8월 12일, 한 시 사십 분.","녹음"],["시청이죠? 카사네 마을인데요. 수문이 잠겨 있어요.","녹음"],["담당자가 퇴근했습니다.","녹음"],["8월 12일, 두 시 육 분.","녹음"],["산에서 소리가 나요. 사람 좀 보내 주세요.","녹음"],["아침에 다시 거시겠어요?","녹음"]]:
		b.say(line[0],0.,line[1])
	await b.tell.quiet()
	b.chirp([[980,.4]],-20.)
	b.think("그 뒤로는 없다.")
