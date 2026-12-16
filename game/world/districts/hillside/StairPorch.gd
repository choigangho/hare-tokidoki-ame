extends "res://world/buildings/Shop.gd"
## LN136 B2350. 미닫이 가운데가 원점이고 +X는 계단을 내려가는 쪽이다.
const DARK := "434643"
const POST := "614533"
const RAIL := "856446"
const STONE := "77746d"
const TRIM := "b2aa98"
const TILE := ["aaa295","a49b8c","b1a895","a69e91"]
var rock: Material
var concrete: Texture2D
const TOP := .023

func floor_at(at: Vector2,ground: float) -> float:
	var delta := Vector3(at.x,position.y,at.y)-position
	var across := delta.dot(basis.x)
	var depth := delta.dot(basis.z)
	if depth<0. or depth>.745-.023*across or across<-.89 or across>2.79:
		return ground
	if depth<.36 or across<-.66 or across>.83:
		return -INF
	return position.y+TOP

func part_material(tint: String) -> Material:
	if tint==STONE:
		return rock
	if tint in [POST,RAIL]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in TILE or tint==TRIM:
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.42,1.42,1.42)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func build(house: Dictionary,wood: Texture2D,grain: Texture2D,wall: Material) -> void:
	timber = wood
	concrete = grain
	rock = wall
	var a: Array = house.poly[2]
	var b: Array = house.poly[1]
	var axis := Vector3(float(b[0])-a[0],0.,float(a[1])-b[1]).normalized()
	var door: Array = house.door.at
	position = Vector3(door[0],house.z,-float(door[1]))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	# 계단 테두리가 외벽에서 77→69 cm로 좁아진다. 판 아래는 아래편 돌담까지 채운다.
	var angle := Basis(Vector3.UP,.023)
	piece(Vector3(.92,-1.47,.346),Vector3(3.75,2.88,.714),STONE,angle)
	piece(Vector3(.92,-.053,.355),Vector3(3.75,.122,.738),TRIM,angle)
	# 위쪽 경사판의 열린 마구리. 52 cm 높이 차를 판과 같은 기울기로 받친다.
	var slope := Basis(Vector3.BACK,-.54)
	piece(Vector3(-1.24,.234,.36),Vector3(.54,.472,.757),STONE)
	piece(Vector3(-1.227,.602,.365),Vector3(.605,.096,.771),TRIM,slope)
	piece(Vector3(-1.006,.261,.364),Vector3(.106,.526,.768),TRIM)
	for i in range(12):
		var x := -.773+i*.308
		var depth := .738-.023*x
		for j in range(3):
			piece(Vector3(x,TOP-.011,(j+.5)*depth/3.),Vector3(.302,.022,depth/3.-.005),TILE[(i*5+j*3+floori(i/3.))%4])
	# 화분 앞의 낮은 쇠난간. 마지막 단으로 갈수록 집터와 계단의 높이 차가 커진다.
	for x: float in [.959,1.798,2.637]:
		var lip := .656-.023*x
		piece(Vector3(x,.311,lip),Vector3(.029,.62,.029),DARK)
		piece(Vector3(x,.048,lip),Vector3(.071,.055,.071),DARK)
	for h: float in [.157,.593]:
		piece(Vector3(1.798,h,.615),Vector3(1.71,.035,.034),DARK,angle)
		piece(Vector3(2.637,h,.306),Vector3(.031,.035,.602),DARK)
	# 2.45 m에 놓인 기존 얕은 차양 밑에 서까래와 빗물받이를 잇는다.
	piece(Vector3(0,2.279,.311),Vector3(2.07,.066,.696),DARK,Basis(Vector3.RIGHT,.117))
	piece(Vector3(0,2.201,.646),Vector3(2.088,.075,.049),RAIL)
	piece(Vector3(0,2.151,.656),Vector3(2.136,.043,.071),DARK)
	for i in range(7):
		piece(Vector3((i-3)*.31,2.226,.304),Vector3(.042,.054,.616),POST,Basis(Vector3.RIGHT,.117))
	for x: float in [-.862,.862]:
		piece(Vector3(x,1.395,.06),Vector3(.082,1.662,.112),POST)
		span(Vector3(x,1.91,.074),Vector3(x,2.182,.514),.052,.048,RAIL)
		piece(Vector3(x,2.175,.309),Vector3(.078,.063,.612),POST)
	piece(Vector3(0,2.168,.279),Vector3(.32,.066,.156),DARK)
	piece(Vector3(0,2.12,.279),Vector3(.265,.062,.141),"f6e8c9")
	# 오른쪽 창 아래 우편함과 호출 단추.
	piece(Vector3(1.119,1.198,.102),Vector3(.366,.281,.203),"843b30")
	piece(Vector3(1.119,1.338,.112),Vector3(.392,.032,.236),"66352e",Basis(Vector3.RIGHT,.13))
	piece(Vector3(1.119,1.269,.206),Vector3(.313,.032,.013),"392f28")
	piece(Vector3(1.119,1.29,.219),Vector3(.331,.025,.044),"bd7053")
	piece(Vector3(1.119,1.177,.209),Vector3(.146,.049,.012),"d0c5a7")
	piece(Vector3(.86,1.33,.126),Vector3(.088,.162,.04),DARK)
	piece(Vector3(.86,1.304,.149),Vector3(.048,.037,.012),"b3ac99")
	for j in range(4):
		piece(Vector3(.86,1.352+.01*j,.15),Vector3(.062,.004,.008),"948775")
	finish_parts()
