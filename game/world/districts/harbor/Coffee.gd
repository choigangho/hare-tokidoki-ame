extends "res://world/buildings/Shop.gd"
## B2254. 초록 구리판 집 아래, 길 쪽 창과 안쪽 선반 사이를 실제 깊이로 둔다.
const OAK := "956446"
const WALNUT := "54362d"
const TEAL := "365e55"
const BRASS := "b18a50"
const BEAN := "372524"
const AMBER := "ffcc80"
const CREAM := "d2b891"
const GREEN := "657c52"
const BASE := Vector3(15.09,20.1,-83.66)
const UPHILL := Vector3(6.08,0,-8.53)/sqrt(6.08*6.08+8.53*8.53)
const FRONT := Vector3(-UPHILL.z,0,UPHILL.x)
const FRAME := Basis(UPHILL,Vector3.UP,FRONT)
var tubes := {}

func part_material(tint: String) -> Material:
	if timber and tint in [OAK,WALNUT]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==AMBER or tint==CREAM or tint==PAPER:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.75 if tint==AMBER else .17
	if tint==BRASS:
		mat.metallic = .51
		mat.roughness = .37
	return mat

func build() -> void:
	position = BASE
	basis = FRAME
	load_type()
	frontage()
	room()
	upper()
	shop_sign()
	finish_parts()
	finish_tubes(tubes,14)

func frontage() -> void:
	# 창 아래 판벽과 문지방은 높은 쪽 길보다 위에 둔다.
	piece(Vector3(2.62,.72,-.03),Vector3(5.24,1.53,.15),INK)
	piece(Vector3(2.04,1.825,-.036),Vector3(3.73,.74,.124),WALNUT)
	for i in 32:
		piece(Vector3(.282+i*.111,1.832,.04),Vector3(.105,.72,.044),OAK)
	for x: float in [.125,5.097]:
		piece(Vector3(x,2.84,0),Vector3(.27,3.96,.17),CREAM)
	for x: float in [.30,1.48,2.66,3.84,4.91]:
		piece(Vector3(x,2.71,.048),Vector3(.081,2.55,.119),WALNUT)
	for y: float in [2.185,3.48,3.916]:
		piece(Vector3(2.07,y,.065),Vector3(3.61,.065,.103),WALNUT)
	for i in 12:
		piece(Vector3(.446+i*.295,3.7,.058),Vector3(.019,.416,.034),OAK)
	piece(Vector3(2.07,2.143,.067),Vector3(3.76,.073,.30),OAK)
	# 한 장의 유리를 통과해 안쪽 가구와 등갓을 볼 수 있다.
	var pane := MeshInstance3D.new()
	var glass := QuadMesh.new()
	glass.size = Vector2(4.61,1.731)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.38,.51,.56,.135)
	mat.roughness = .15
	glass.material = mat
	pane.mesh = glass
	pane.position = Vector3(2.604,3.044,.017)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	piece(Vector3(4.375,1.271,.058),Vector3(1.138,.433,.32),"8f867b")
	piece(Vector3(4.375,1.853,.014),Vector3(.997,.736,.084),TEAL)
	for x: float in [3.935,4.811]:
		piece(Vector3(x,2.703,.049),Vector3(.092,2.41,.075),TEAL)
	for y: float in [1.58,2.219,3.535,3.861]:
		piece(Vector3(4.375,y,.057),Vector3(.967,.091,.063),TEAL)
	for y: float in [2.367,2.673]:
		piece(Vector3(4.697,y,.127),Vector3(.028,.03,.092),BRASS)
	tube(tubes,Vector3(4.697,2.52,.167),.016,.347,BRASS)
	letter("珈 琲",Vector3(4.38,3.065,.026),.131,PAPER)
	piece(Vector3(2.62,4.347,.015),Vector3(5.28,.861,.152),TEAL)
	for y: float in [4.046,4.684]:
		piece(Vector3(2.62,y,.102),Vector3(5.25,.035,.038),BRASS)
	letter("喫 茶　 舟 窓",Vector3(2.62,4.379,.101),.334,PAPER)
	# 차양은 높은 쪽 길 위로도 2 m 이상 띄운다.
	piece(Vector3(2.62,4.019,.393),Vector3(5.34,.045,.862),TEAL,Basis(Vector3.RIGHT,.151))
	piece(Vector3(2.62,3.868,.818),Vector3(5.34,.186,.026),TEAL)
	piece(Vector3(2.62,3.797,.824),Vector3(5.34,.024,.03),CREAM)
	for x: float in [.21,1.48,2.66,3.84,5.05]:
		span(Vector3(x,3.764,.07),Vector3(x,3.928,.773),.025,.027,BRASS)

func room() -> void:
	piece(Vector3(2.6,3.,-3.23),Vector3(5.2,3.65,.16),CREAM)
	for x: float in [.09,5.14]:
		piece(Vector3(x,3.,-1.56),Vector3(.15,3.63,3.21),WALNUT)
	for y: float in [1.44,4.46]:
		piece(Vector3(2.61,y,-1.58),Vector3(5.13,.12,3.26),OAK)
	# 카운터 아래 네 자리와 안쪽 컵 선반.
	piece(Vector3(2.04,1.92,-1.74),Vector3(3.49,.88,.68),WALNUT)
	piece(Vector3(2.04,2.394,-1.66),Vector3(3.57,.078,1.04),OAK)
	for i in 4:
		var x := .71+i*.875
		tube(tubes,Vector3(x,1.805,-.729),.038,.61,INK)
		tube(tubes,Vector3(x,1.515,-.729),.213,.035,INK)
		tube(tubes,Vector3(x,2.133,-.729),.201,.096,"81392c")
		tube(tubes,Vector3(x,1.982,-.729),.123,.024,BRASS)
	for x: float in [.36,1.47,2.58,3.69]:
		piece(Vector3(x,2.97,-3.014),Vector3(.052,1.71,.28),WALNUT)
	for j in 5:
		var y := 2.226+j*.39
		piece(Vector3(2.024,y,-2.984),Vector3(3.41,.052,.322),OAK)
		if j==4:
			break
		for i in 12:
			var x := .557+.258*i+.077*floori(i/4.)
			if j==2 or (j==0 and i>6):
				var h := .156+.041*((i*7)%4)
				tube(tubes,Vector3(x,y+.028+h*.5,-2.978),.089,h,BEAN)
				tube(tubes,Vector3(x,y+.038+h,-2.978),.092,.028,BRASS)
				piece(Vector3(x,y+.119,-2.889),Vector3(.099,.055,.013),PAPER)
			elif (i+j*3)%7!=0:
				cup(Vector3(x,y+.026,-2.916),PAPER if i%3 else GREEN)
	for i in 3:
		var x := .88+i*1.164
		tube(tubes,Vector3(x,3.978,-1.493),.009,.874,BEAN)
		tube(tubes,Vector3(x,3.555,-1.493),.049,.147,BRASS)
		tube(tubes,Vector3(x,3.407,-1.493),.157,.205,TEAL)
		tube(tubes,Vector3(x,3.301,-1.493),.163,.019,BRASS)
		tube(tubes,Vector3(x,3.273,-1.493),.134,.051,AMBER)
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(x,3.236,-1.493)
		lamp.rotation.x = -PI*.5
		lamp.light_color = Color("ffc079")
		lamp.light_energy = 2.6
		lamp.spot_angle = 48.
		lamp.spot_range = 1.48
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 9.
		lamp.distance_fade_length = 5.
		add_child(lamp)
		if i!=1:
			cup(Vector3(x-.09,2.433,-1.291),PAPER)
	# 펼쳐 둔 책과 책갈피.
	for side: float in [-1.,1.]:
		var leaf := Vector3(2.04+side*.095,2.446,-1.387+side*.021)
		piece(leaf,Vector3(.19,.025,.263),CREAM,Basis(Vector3.UP,-.213))
	piece(Vector3(2.079,2.461,-1.423),Vector3(.016,.004,.316),"943c31",Basis(Vector3.UP,-.213))
	piece(Vector3(4.416,2.76,-3.104),Vector3(1.035,2.51,.085),WALNUT)
	for i in 7:
		piece(Vector3(4.06+.118*i,3.187,-3.041),Vector3(.105,.932,.03),TEAL)
	piece(Vector3(4.405,3.687,-3.027),Vector3(.934,.052,.073),OAK)

func cup(at: Vector3,tint: String) -> void:
	tube(tubes,at+Vector3.UP*.011,.084,.021,tint)
	tube(tubes,at+Vector3.UP*.067,.055,.089,tint)
	tube(tubes,at+Vector3.UP*.112,.048,.003,BEAN)
	for i in 6:
		var a := PI*(i+.5)/6.
		tube(tubes,at+Vector3(.049+.038*sin(a),.071+.032*cos(a),0),.007,.022,tint,PI*.5-a)

func upper() -> void:
	# 옆집 창은 오르막에서 차례로 높아진다.
	piece(Vector3(7.858,2.345,-.028),Vector3(5.25,4.89,.13),WALNUT)
	for i in 42:
		var x := 5.305+i*.124
		piece(Vector3(x,3.09,.051),Vector3(.118,3.36,.051),OAK if i%4 else WALNUT)
	for x: float in [5.315,7.071,8.682,10.413]:
		piece(Vector3(x,3.1,.075),Vector3(.119,3.37,.098),WALNUT)
	piece(Vector3(7.858,4.715,.073),Vector3(5.258,.125,.124),WALNUT)
	for i in 3:
		var h: float = [3.185,3.709,4.24][i]
		var window := preload("res://world/buildings/AlleyWindow.gd").new().build("B2254",0,0,i,Vector3(6.224+i*1.659,h-.26,.021),Vector3.BACK)
		add_child(window)

static func gate_floor(at: Vector2,ground: float) -> float:
	var delta := Vector3(at.x,BASE.y,at.y)-BASE
	var x := delta.dot(UPHILL)
	var z := delta.dot(FRONT)
	if x> -1.12 and x<-.24 and z>=-.36 and z<=.01:
		return BASE.y+1.072
	return ground

static func bank(hill: Node3D) -> void:
	# B2254 위쪽 벽과 도로 사이를 채운다. 비탈을 따라 세 단으로 올라가는 돌 화단.
	for i in 3:
		var x := 11.015+1.148*i
		var h := 4.86+.727*i
		var center := BASE+UPHILL*x
		hill.piece(center-FRONT*.852+Vector3.UP*(h-1.47),Vector3(1.153,2.94,1.72),"ridge_stone",FRAME)
		hill.piece(center-FRONT*.85+Vector3.UP*(h+.018),Vector3(1.155,.087,1.79),"938e80",FRAME)
		hill.piece(center-FRONT*.855+Vector3.UP*(h+.07),Vector3(1.035,.063,1.52),"5d5140",FRAME)
		for sign_side: float in [-1.,1.]:
			hill.piece(center-FRONT*.85+Vector3.UP*(h+.106)+UPHILL*(.536*sign_side),Vector3(.071,.106,1.753),"9d9586",FRAME)
			hill.piece(center-FRONT*(.85+.823*sign_side)+Vector3.UP*(h+.106),Vector3(1.017,.106,.078),"9d9586",FRAME)
		for j in 3:
			var p := center+UPHILL*(.19*cos(i+j*4.))-FRONT*(.312+.533*j)+Vector3.UP*(h+.076)
			hill.tile_beds.append(["ajisai" if j==0 or i==j else "sedge",p.x,p.y,p.z,1.07+.15*sin(i*2.+j),i+j*1.38])
	hill.piece(BASE+FRAME*Vector3(11.76,4.62,-2.968),Vector3(2.66,3.21,2.568),"ridge_stone",FRAME)
	hill.piece(BASE+FRAME*Vector3(11.77,6.24,-2.97),Vector3(2.67,.098,2.602),"9d9586",FRAME)
	for i in 4:
		var p := BASE+FRAME*Vector3(10.99+.72*(i%2),6.22,-2.14-.75*floorf(i*.5))
		hill.tile_beds.append(["shrub",p.x,p.y,p.z,.56+.085*i,i*1.64])
	# 아래쪽 집 사이의 막힌 뒷마당. 문 안에서 비탈 아래 흙바닥으로 내려간다.
	var left := BASE+FRAME*Vector3(-1.3,1.063,-.543)
	var right := BASE+FRAME*Vector3(-.054,1.063,-.543)
	hill.garden_gate(left,right)
	hill.rails.append(PackedVector3Array([left,right]))
	hill.limits.append(Rect2(Vector2(left.x,left.z),Vector2.ZERO).expand(Vector2(right.x,right.z)).grow(.35))
	hill.piece(BASE+FRAME*Vector3(-.675,.25,-.187),Vector3(1.35,1.644,.394),"938e80",FRAME)
	for j in 8:
		var h := 1.108-.179*(j+1)
		var p := BASE+FRAME*Vector3(-.661,h,-.85-j*.265)
		hill.piece(p-Vector3.UP*.824,Vector3(1.269,1.648,.266),"938e80",FRAME)
		hill.piece(p-FRONT*.114,Vector3(1.265,.014,.036),"9d9586",FRAME)
	hill.span(left-Vector3.UP*.125,left+FRONT*.524-Vector3.UP*.125,.135,.475,"938e80")

func shop_sign() -> void:
	# 내리막에서도 보이는 돌출 간판. 두 방향에서 글자가 바로 읽히게 한다.
	for h: float in [5.53,6.57]:
		piece(Vector3(8.28,h,.402),Vector3(.048,.044,.832),INK)
		piece(Vector3(8.28,h,.042),Vector3(.161,.219,.092),INK)
	piece(Vector3(8.28,6.05,.542),Vector3(.153,1.27,.552),TEAL)
	for side: float in [-1.,1.]:
		piece(Vector3(8.28+side*.08,6.05,.542),Vector3(.015,1.19,.473),PAPER)
		for i in 2:
			letter(["珈","琲"][i],Vector3(8.28+side*.092,6.234-i*.367,.542),.315,TEAL,side*PI*.5)
		for y: float in [5.59,6.51]:
			piece(Vector3(8.28+side*.092,y,.542),Vector3(.009,.017,.35),BRASS)
	# 창 아래 작은 메뉴판.
	piece(Vector3(3.217,1.847,.092),Vector3(.81,.481,.059),WALNUT)
	piece(Vector3(3.217,1.847,.125),Vector3(.752,.424,.014),"34443b")
	letter("ブレンド",Vector3(3.217,1.935,.137),.102,PAPER)
	letter("レモンソーダ",Vector3(3.217,1.766,.137),.092,PAPER)
