extends HareStructure
## B2432. 현관 쪽 모서리에서 꽃집 샛길 방향으로 x가 증가하고 보도 쪽은 -z.
const AREA := Rect2(195.,-43.,19.,16.)
const STONE := "a09888"
const POST := "51493d"
const RAIL := "686f69"
const BOARDS := ["79634d","725b46","876e54"]
const SIDE := Rect2(-2.54,-1.94,1.68,4.5)
const ENTRY := Rect2(.215,0.,1.94,2.58)
## B2432 외벽의 45×95 mm 타일. 햇빛에서 붉은 갈색, 발코니 안쪽은 한 단 어둡다.
const BRICK := "7f6053"
const DARK := "6b5047"
var cement: Texture2D
var timber: Texture2D
var pipes := {}
var canopy_post: Vector3

func part_material(tint: String) -> Material:
	if tint in BOARDS or tint==POST:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/Joinery.gdshader")
		mat.set_shader_parameter("paint",Color(tint))
		mat.set_shader_parameter("timber",timber)
		return mat
	if tint in [BRICK,DARK]:
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://shaders/WallTile.gdshader")
		tile.set_shader_parameter("paint",Color(tint))
		tile.set_shader_parameter("grime",cement)
		return tile
	var material := super.part_material(tint) as StandardMaterial3D
	if tint in [STONE,"896151","684a40"]:
		material.albedo_texture = cement
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.albedo_color = Color(.82,.82,.79) if tint==STONE else Color(tint)*1.44
	return material

func local_point(at: Vector2) -> Vector2:
	var p := to_local(Vector3(at.x,position.y,at.y))
	return Vector2(p.x,-p.z)

func floor_at(at: Vector2) -> float:
	var xy := local_point(at)
	if SIDE.has_point(xy):
		return position.y+side_level(xy.y)
	if not ENTRY.has_point(xy):
		return NAN
	return position.y+(.014 if xy.y<1.72 else -.003)

func blocked(at: Vector2) -> bool:
	var xy := local_point(at)
	if Rect2(-1.026,-.13,1.398,2.385).has_point(xy):
		return true
	return xy.x>1.925 and xy.x<19.12 and xy.y>-.12 and xy.y<fence_depth(clampf(xy.x,2.25,18.81))+.29

func fence_depth(x: float) -> float:
	return 2.23+.036*(x-2.25)

func build(house: Dictionary,wood: Texture2D,stone: Texture2D) -> void:
	var a: Array = house.poly[8]
	var b: Array = house.poly[9]
	position = Vector3(a[0],house.z,-float(a[1]))
	var along := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	cement = stone
	timber = wood
	entrance()
	side_path()
	fence()
	beds()
	balcony()
	covered_walk()
	frontage()
	finish_parts()
	finish_tubes(pipes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 145. if node is MultiMeshInstance3D else 74.
		node.visibility_range_end_margin = 5.

# 흙띠를 가로질러 안쪽 좁은 콘크리트 골목으로 이어지는 판석.
func side_level(d: float) -> float:
	return .075-.031*maxf(0.,d+.44)

func side_path() -> void:
	for j in 9:
		var d := SIDE.position.y+.25+j*.5
		var tilt := Basis(Vector3.RIGHT,-atan(.031) if j>=3 else 0.)
		var origin := Vector3(SIDE.position.x,side_level(d),-d)
		for i in 3:
			piece(origin+tilt*Vector3(.25+i*.5,-.091,0),Vector3(.495,.182,.496),STONE,tilt)
		# 가장자리의 폭 좁은 배수로와 두 군데 쇠살 덮개.
		var cover := origin+tilt*Vector3(1.59,0,0)
		if j in [2,7]:
			piece(cover+tilt*Vector3(0,-.103,0),Vector3(.177,.17,.5),POST,tilt)
			for k in 12:
				piece(cover+tilt*Vector3(0,-.009,(k-5.5)*.0415),Vector3(.174,.021,.018),RAIL,tilt)
		else:
			piece(cover+tilt*Vector3(0,-.092,0),Vector3(.173,.184,.491),STONE,tilt)
			for sign_z: float in [-1.,1.]:
				piece(cover+tilt*Vector3(0,.001,sign_z*.186),Vector3(.076,.003,.018),POST,tilt)

func entrance() -> void:
	for i in 3:
		for j in 6:
			var at := Vector3(ENTRY.position.x+(i+.5)*ENTRY.size.x/3.,-.104 if j<4 else -.121,-(j+.5)*.43)
			piece(at,Vector3(ENTRY.size.x/3.-.007,.236,.424),STONE)
	# 차양의 양 끝은 우편함과 계량기 사이에서 받친다.
	var slope := Basis(Vector3.RIGHT,-.156)
	var roof := Vector3(1.13,2.29,-.478)
	piece(roof,Vector3(2.124,.061,1.05),RAIL,slope)
	for i in 9:
		piece(roof+slope*Vector3((i-4)*.254,.039,0),Vector3(.018,.033,1.06),POST,slope)
	for x: float in [.236,2.12]:
		span(Vector3(x,2.318,0),Vector3(x,2.153,-.955),.061,.07,POST)
		span(Vector3(x,1.935,0),Vector3(x,2.205,-.62),.052,.057,POST)
	piece(Vector3(1.13,2.19,-.994),Vector3(2.17,.092,.064),POST)
	var pot := MeshInstance3D.new()
	pot.mesh = HareBorder.new().build(true)
	pot.position = Vector3(2.262,.378,-.56)
	pot.scale = Vector3.ONE*.73
	add_child(pot)

func fence() -> void:
	# 보도와 평행한 얕은 기초. 각 칸마다 바닥 높이를 따라 한 단씩 올린다.
	for i in 13:
		var x := 2.25+1.38*i
		var p := Vector3(x,.012+i*.008,-fence_depth(x))
		piece(p+Vector3.UP*.376,Vector3(.079,.904,.079),POST)
		piece(p+Vector3.UP*.834,Vector3(.091,.026,.091),RAIL)
		if i==11:
			continue # 자판기 앞 한 칸은 보도에서 열어 둔다.
		if i==12:
			for j in 3:
				piece(p+Vector3(0,.19+j*.23,1.39),Vector3(.046,.113,2.8),BOARDS[j])
			piece(p+Vector3(0,.36,2.62),Vector3(.084,.92,.084),POST)
			break
		var q := Vector3(x+1.38,p.y,-fence_depth(x+1.38))
		span(p-Vector3.UP*.108,q-Vector3.UP*.108,.144,.336,STONE)
		for j in 3:
			var shift := Vector3(0,.19+j*.23,-.049)
			span(p+shift,q+shift,.037,.112,BOARDS[(i+j)%3])
	# 입구 옆은 창을 가리지 않는 낮은 돌기둥과 작은 돌담.
	piece(Vector3(2.262,.152,-1.12),Vector3(.199,.451,2.22),STONE)
	piece(Vector3(2.262,.354,-2.17),Vector3(.236,.89,.23),STONE)
	piece(Vector3(2.262,.875,-2.17),Vector3(.289,.063,.284),STONE)

func beds() -> void:
	# 현관과 측구 사이에 남은 기초 끝은 작은 화단의 바닥으로 쓴다.
	piece(Vector3(-.33,-.01,-1.07),Vector3(.858,.262,1.81),"584838")
	for x: float in [-.783,.123]:
		piece(Vector3(x,.021,-1.07),Vector3(.096,.33,1.983),STONE)
	for z: float in [-.131,-2.008]:
		piece(Vector3(-.33,.021,z),Vector3(.833,.33,.096),STONE)
	var blooms: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	for i in 5:
		var pos := Vector3(-.33+.113*sin(i*4.),.111,-.42-.32*i)
		var batch := blooms if i in [0,1,4] else leaves
		batch.append(Transform3D(Basis(Vector3.UP,i*1.7)*1.13,pos))
	for i in 34:
		var x := 2.87+i*.465
		if absf(x-6.06)<.56 or x>17.35:
			continue
		var batch := blooms if i%11 in [0,1,2,6,7] else leaves
		var rot := Basis(Vector3.UP,i*2.39)*(1.45+.44*sin(i*1.37))
		var pos := Vector3(x,-.117+.054*sin((x-5.)*.37),-fence_depth(x)+.656+.098*sin(i*1.61))
		batch.append(Transform3D(rot,pos))
	plant_group(HareBorder.new().build(true,false),blooms)
	plant_group(HareBorder.new().build(false,false),leaves)
	for x: float in [5.698,17.243]:
		tube(pipes,Vector3(x,2.956,-.096),.051,6.07,RAIL)
		for h: float in [.36,1.81,3.32,4.97]:
			piece(Vector3(x,h,-.056),Vector3(.148,.051,.137),POST)
			tube(pipes,Vector3(x,h,-.096),.062,.04,POST)

func plant_group(mesh: Mesh,plants: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = plants.size()
	for i in plants.size():
		batch.set_instance_transform(i,plants[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	add_child(node)

# N312·N319. 현관과 마당은 살리고 도로에서 보이는 여섯 층의 발코니를 덧댄다.
# B2432 앞면 길이 20.07m. 안쪽 깊이와 뒷창 위치는 추정.
func balcony() -> void:
	const FRAME := "604d47"
	const PANE := "35373b"
	const STEP := 2.69
	var roof := 4.06+6.*STEP
	piece(Vector3(10.04,(roof+4.)*.5,4.66),Vector3(20.08,roof-4.,9.59),DARK)
	piece(Vector3(18.69,(roof+3.6)*.5,-.98),Vector3(2.8,roof-3.6,1.9),BRICK)
	# N307에서 햇빛을 받는 샛길 쪽 옆벽은 발코니보다 밝다.
	piece(Vector3(20.09,(roof+4.)*.5,3.77),Vector3(.036,roof-4.,11.4),"d5b39e")
	piece(Vector3(10.04,roof,3.72),Vector3(20.43,.29,11.72),BRICK)
	piece(Vector3(10.04,roof+.18,3.72),Vector3(20.5,.084,11.8),"b29887")
	for floor_id in 6:
		var y := 4.06+floor_id*STEP
		piece(Vector3(8.59,y,-1.02),Vector3(17.46,.23,2.18),BRICK)
		piece(Vector3(8.59,y+1.15,-2.045),Vector3(17.46,.07,.17),"c3b0a0")
		piece(Vector3(.018,y+STEP*.5,-.94),Vector3(.21,STEP,1.95),DARK)
		for bay in 4:
			var x := 2.15+4.31*bay
			piece(Vector3(x,y+.573,-2.015),Vector3(4.265,1.104,.125),BRICK)
			piece(Vector3(x,y+1.22,-.175),Vector3(2.51,2.18,.135),FRAME)
			piece(Vector3(x,y+1.22,-.252),Vector3(2.36,2.04,.046),PANE)
			piece(Vector3(x,y+1.22,-.292),Vector3(.046,2.06,.047),"b49c86")
			piece(Vector3(x+1.51,y+2.29,-.26),Vector3(.36,.203,.17),"c2af91")
			piece(Vector3(x,y+1.49,9.49),Vector3(1.57,1.04,.092),PANE)
			if bay:
				piece(Vector3(x-2.15,y+1.33,-.78),Vector3(.089,2.41,1.42),"c8af92")
		for side: float in [-.04,20.12]:
			for j in 3:
				piece(Vector3(side,y+1.53,1.42+j*3.),Vector3(.094,1.17,1.52),FRAME)
				piece(Vector3(side+(.055 if side>0 else -.055),y+1.53,1.42+j*3.),Vector3(.044,1.04,1.39),PANE)
	# 최상층 계단실은 외벽이 발코니 끝까지 나와 작은 창을 받친다.
	piece(Vector3(15.55,roof-1.33,-1.05),Vector3(5.53,2.65,2.08),BRICK)
	for j in 4:
		var pane := Vector3(13.46+1.36*j,roof-1.56,-2.134)
		piece(pane,Vector3(1.18,.64,.094),FRAME)
		piece(pane-Vector3.BACK*.062,Vector3(1.09,.54,.046),"787573")
		piece(pane-Vector3.BACK*.1,Vector3(.044,.54,.042),FRAME)

# 보행로와 샛길은 비우고 수국 울타리 기둥에서 보도 위로 내민다.
func covered_walk() -> void:
	# 서쪽 ShoreRow 차양과 끝만 겹치고 꽃집 앞은 기존 벽 기울기를 따른다.
	const LENGTH := 53.2
	const MID := 14.86
	const SKIN := "dacbc5"
	# 전봇대 뒤 이음에서 식당 쪽 앞판과 밑면이 한 단 낮아진다.
	const DROP := .76
	const JOINT := 30.06
	const TRIM := .34
	for east: bool in [false,true]:
		var start := JOINT if east else MID-LENGTH*.5
		var end := MID+LENGTH*.5 if east else JOINT
		var x := (start+end)*.5
		var drop := DROP if east else 0.
		piece(Vector3(x,3.78-drop,-2.48),Vector3(end-start,.177,4.51),"887971")
		var cut := TRIM if east else 0.
		piece(Vector3(x,4.09-drop-cut*.5,-4.73),Vector3(end-start,1.02-cut,.146),SKIN)
		for h: float in [3.58,4.6-cut]:
			piece(Vector3(x,h-drop,-4.73),Vector3(end-start,.065,.22),"b7aa9f")
	piece(Vector3(JOINT,3.42,-2.48),Vector3(.098,.83,4.51),"887971")
	# N303 샛길 쪽 끝막이와 빗물관. 보행 충돌은 큰길의 기둥 목록에 등록한다.
	var cap := Vector3(MID+LENGTH*.5,0,-4.67)
	canopy_post = to_global(cap)
	piece(cap+Vector3.UP*(4.079-DROP-TRIM*.5),Vector3(.067,1.04-TRIM,.33),SKIN)
	piece(cap+Vector3.UP*1.441,Vector3(.123,2.96,.139),"b6b3ac")
	piece(cap+Vector3(-.158,1.73,-.024),Vector3(.072,3.48,.079),"944232")
	for y: float in [.36,2.52,3.27]:
		piece(cap+Vector3(-.073,y,-.024),Vector3(.257,.036,.111),"827870")
	for j in 266:
		var x := -11.63+j*.2
		var cut := TRIM if x>=JOINT else 0.
		piece(Vector3(x,4.09-(DROP if x>=JOINT else 0.)-cut*.5,-4.814),Vector3(.023,.98-cut,.027),"bdada9")
	for j in 14:
		var x := -10.95+j*3.8
		var dy := DROP if x>=JOINT else 0.
		piece(Vector3(x,3.59-dy,-2.46),Vector3(.137,.21,4.33),"595550")
		piece(Vector3(x+1.23,3.642-dy,-3.48),Vector3(1.34,.082,.27),"efe6cf")
		if j>=10:
			span(Vector3(x,3.62-dy,-4.61),Vector3(x,4.92-dy,-.36),.053,.054,"625a53")
			piece(Vector3(x,4.37-dy,-.36),Vector3(.135,1.36,.118),"625a53")
	for j in range(0,13,3):
		var x := 2.25+1.38*j
		var z := -fence_depth(x)
		if j!=12:
			piece(Vector3(x,1.87,z),Vector3(.121,3.72,.121),"81766d")
		span(Vector3(x,2.78,z),Vector3(x,3.62,-4.58),.098,.1,"81766d")
	# 깊은 창틀과 유리문은 기존 화단 뒤 벽 쪽에만 둔다.
	for j in 5:
		var x := 4.12+j*3.25
		piece(Vector3(x,1.81,-.24),Vector3(3.25,3.54,.20),"54453e")
		piece(Vector3(x,1.64,-.366),Vector3(3.08,2.31,.064),"293537")
		piece(Vector3(x,2.98,-.39),Vector3(3.15,.24,.12),"907968")
		for k in 4:
			piece(Vector3(x+(k-1.5)*.998,1.62,-.423),Vector3(.049,2.37,.055),"ae9c85")
		piece(Vector3(x,1.02,-.412),Vector3(3.11,.052,.062),"79675a")

# 차양 아래 마지막 칸은 자판기 전면까지 기존 화단 경계 안에 둔다.
func frontage() -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("vending",Transform3D(Basis(Vector3.UP,PI),Vector3(18.11,.11,-2.27)),"284a96")
	for x: float in [4.1,7.65,8.87,11.96,14.01,15.21]:
		var crown := Basis(Vector3.UP,x).scaled(Vector3(1.56,2.7+.44*sin(x),1.56))
		gear.put("pot_shrub",Transform3D(crown,Vector3(x,.04,-1.32)))
	# N314. 골목 입구는 비워 두고 마지막 기둥을 변압기 지지대로 쓴다.
	var pole := Transform3D(Basis(Vector3.UP,PI*.5)*1.07,Vector3(18.81,.11,-fence_depth(18.81)))
	gear.put("pole",pole)
	gear.put("pole_trans",pole)
	var corner := to_local(Vector3(213.7,3.18,-49.35))
	for h: float in [5.78,6.15]:
		gear.wire(pole*Vector3(.22,h,0),corner+Vector3.UP*h,.09,.021)
	gear.finish()
	# 녹색 세로 깃발과 잎사귀 무늬
	var post := Vector3(17.13,.09,-2.72)
	tube(pipes,post+Vector3.UP*1.35,.021,2.7,"dbd8c9")
	piece(post+Vector3(.28,1.69,0),Vector3(.52,1.91,.026),"528642")
	for k in 4:
		var side := 1. if k%2 else -1.
		piece(post+Vector3(.28+.064*side,1.2+.33*k,-.021),Vector3(.118,.297,.02),"ebefca",Basis(Vector3.BACK,-side*.54))
