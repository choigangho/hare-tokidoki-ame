extends "res://world/buildings/Shop.gd"
## 역 남쪽 횡단보도 건너편. 기존 집 B2424의 유리문과 B2425의 닫힌 셔터를 남긴다.
const BASE := Vector3(183.795,2.96,-15.52)
const RIGHT := Vector3(-.672436,0,.740156)
const FACE := Vector3(-RIGHT.z,0,RIGHT.x)
const BEAM := "51392c"
const CEDAR := "926042"
const BLUE := "29465a"
const STONE := "999183"
const BRASS := "b39260"
const MORTAR := "cbcac5"
const CREAM := "d2c19c"
const GLASS := "363c42"
const CURTAIN := "a9aaa3"
const RAIL := "6d6f6c"
# N388·N379. 처마 밑은 옅은 자줏빛 골판이고 도리와 보도 같은 칠이다.
const SOFFIT := "93868c"
const PURLIN := "968a8c"
const TRUSS := "6f6665"
const COLUMNS := [-7.1,-2.55,2.57,7.71,12.94,18.94]
var pipes := {}
var cement: Texture2D

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["8d877a","6f695d","a39c8b","b7aa9f"],
	"wood":["3a322c","24201d","6d5c4c","2c2521","4f3a2e","4a3f38","6a3329","5b2c24","453a33"],
	"stone":["999183"],
	"glazed":["3a424c"],
	"painted":["b4b8b7",PURLIN,TRUSS,"b3a49b","4c211d","4b463d","2e2f30","46685f","b9bab5","8f9291"]}

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-BASE
	var x := d.dot(RIGHT)
	var z := d.dot(FACE)
	if absf(z-2.52)<.37:
		for col: float in COLUMNS:
			if absf(x-col)<.37:
				return true
	# 찻집 계산대와 입간판, 셔터, 양재점 앞면
	if x>7.6 and x<19.6 and z>0. and z<(1.72 if x<10.2 else 1.42):
		return true
	if z<-.1:
		return false
	if x< -3.12:
		# 자전거 두 대가 선 통유리 앞
		return x> -6.95 and z<.97
	return (absf(x)<3.12 and z<.62) or (absf(x)<1.26 and z<1.29) or (absf(x)>1.49 and absf(x)<2.91 and z<.94)

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint in [BEAM,CEDAR]:
		return joinery(tint)
	if tint.begins_with("rib_") or tint=="soffit":
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color(SOFFIT if tint=="soffit" else tint.trim_prefix("rib_")))
		tin.set_shader_parameter("pitch",.11 if tint=="soffit" else .17)
		tin.set_shader_parameter("under",tint=="soffit")
		return tin
	if tint.begins_with("lap_"):
		return super.part_material(tint.trim_prefix("lap_"))
	var skin := HareRowSkin.of(tint)
	if skin:
		return skin
	if tint in [GLASS,CURTAIN]:
		return HarePartGrain.of("pane",tint)
	if tint in [MORTAR,CREAM,"d6cfb8","bcc2c6","dadfe3"] and cement:
		var wall := super.part_material(tint) as StandardMaterial3D
		wall.albedo_texture = cement
		wall.albedo_color = Color(tint)*Color(1.30,1.36,1.50)
		wall.uv1_triplanar = true
		wall.uv1_world_triplanar = true
		wall.uv1_scale = Vector3.ONE*.31
		return wall
	return super.part_material(tint)

func build(wood: Texture2D,concrete: Texture2D = null) -> void:
	timber = wood
	cement = concrete
	load_type()
	transform = Transform3D(Basis(RIGHT,Vector3.UP,FACE),BASE)
	# 보도에서 54cm 높은 미닫이. 맨 위 디딤판이 문턱까지 들어간다.
	for i in 3:
		piece(Vector3(0,.09*(i+1),.891-.341*i),Vector3(1.98,.18*(i+1),.35),STONE)
	piece(Vector3(0,.544,.18),Vector3(1.92,.017,.276),BRASS)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.91,.40,.13),Vector3(1.86,.46,.36),BEAM)
		for i in 14:
			piece(Vector3(side*(1.04+i*.131),1.63,.124),Vector3(.034,2.09,.069),CEDAR)
		for y: float in [.67,1.15,2.61]:
			piece(Vector3(side*1.92,y,.166),Vector3(1.88,.064,.059),BEAM)
		for x: float in [.956,2.84]:
			piece(Vector3(side*x,1.55,.18),Vector3(.122,2.59,.172),BEAM)
			piece(Vector3(side*x,.204,.18),Vector3(.159,.445,.203),STONE)
		piece(Vector3(side*.47,.79,.095),Vector3(.92,.43,.071),CEDAR)
		piece(Vector3(side*.044,1.65,.109),Vector3(.062,2.21,.086),BEAM)
		piece(Vector3(side*.11,1.4,.16),Vector3(.028,.29,.033),BRASS)
		span(Vector3(side*2.84,2.35,.21),Vector3(side*2.84,2.77,.82),.07,.074,BEAM)
	piece(Vector3(0,2.736,.475),Vector3(5.95,.112,.81),BEAM)
	tube(pipes,Vector3(0,2.6,.76),.025,2.54,CEDAR,PI/2)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.2,2.637,.76),Vector3(.044,.116,.065),BRASS)
	# 남색 천 사이로 문살이 보이는 다섯 폭 가림막.
	for i in 5:
		var x := (i-2)*.453
		var drop := sin(i*1.9)*.017
		piece(Vector3(x,2.222+drop,.76),Vector3(.438,.739,.019),BLUE,Basis(Vector3.RIGHT,drop*4.))
		for j in 2:
			piece(Vector3(x-.15+j*.3,2.589,.76),Vector3(.066,.098,.068),BLUE)
		if i in [0,4]:
			tube(pipes,Vector3(x,2.24,.79),.134,.013,PAPER,0,PI/2)
			tube(pipes,Vector3(x+.035,2.263,.8),.106,.013,BLUE,0,PI/2)
		else:
			letter(["汐","月","堂"][i-1],Vector3(x,2.23,.804),.271,PAPER)
	piece(Vector3(0,4.32,.118),Vector3(4.59,.91,.236),BEAM)
	piece(Vector3(0,4.32,.241),Vector3(4.4,.762,.046),CEDAR)
	letter("御菓子司　 汐 月 堂",Vector3(0,4.32,.275),.407,PAPER)
	for i in 3:
		var x := (i-1)*1.63
		span(Vector3(x,4.88,0),Vector3(x,4.88,.58),.031,.031,BEAM)
		tube(pipes,Vector3(x,4.799,.58),.123,.104,BEAM)
		tube(pipes,Vector3(x,4.74,.58),.091,.026,PAPER)
	# 처마 옆 돌출 간판은 보도를 따라 걸을 때 양쪽에서 보인다.
	for y: float in [2.95,4.09]:
		piece(Vector3(-2.91,y,.61),Vector3(.065,.063,1.29),BEAM)
	piece(Vector3(-2.91,3.52,.99),Vector3(.162,1.103,.55),BLUE)
	for side: float in [-1.,1.]:
		for j in 3:
			letter(["汐","月","堂"][j],Vector3(-2.91+.085*side,3.83-.31*j,.99),.245,PAPER,side*PI/2,39.)
	# 벽 끝의 빗물관과 문 옆 화분
	tube(pipes,Vector3(-3.97,3.09,.358),.052,6.21,"676863")
	for i in 4:
		tube(pipes,Vector3(-3.97,.59+1.66*i,.358),.066,.055,BEAM)
		piece(Vector3(-3.97,.59+1.66*i,-.03),Vector3(.042,.05,.776),BEAM)
	span(Vector3(-3.97,6.17,.358),Vector3(-3.97,6.4,-.16),.104,.104,"676863")
	var leaves := preload("res://world/buildings/Border.gd").new()
	leaves.rng.seed = 642
	for i in 34:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		leaves.leaf(Vector3.UP*.26+axis*.042,axis,leaves.rng.randf_range(.21,.44),.22,.031,Color("718f41"))
	leaves.pot()
	var foliage := leaves.mesh_from_faces(.305,.024,.46)
	for xy: Vector2 in [Vector2(-2.48,0),Vector2(-1.98,0),Vector2(2.34,0)]:
		var pot := MeshInstance3D.new()
		pot.mesh = foliage
		pot.position = Vector3(xy.x,xy.y,.42 if xy.y>0. else .56)
		pot.rotation.y = xy.x*7.
		pot.scale = Vector3.ONE*(.93+.18*sin(xy.x*6.))
		pot.visibility_range_end = 55.
		add_child(pot)
	station_front()
	arcade()
	finish_parts()
	finish_tubes(pipes)

func closed_shop(wood: Texture2D,font: FontFile) -> void:
	timber = wood
	typeface = font
	var axis := Vector3(-4.64,0,4.84).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(179.34,2.96,-10.75))
	piece(Vector3(0,4.22,.083),Vector3(5.09,.76,.196),"46685f")
	letter("帆 布 ・ 船 具",Vector3(0,4.22,.197),.39,PAPER)
	for i in 2:
		piece(Vector3(0,3.915+i*.61,.19),Vector3(4.96,.026,.02),BRASS)
	for i in 4:
		piece(Vector3(2.77,.068*(i+1),1.225-i*.337),Vector3(.96,.136*(i+1),.34),STONE)
	for i in 2:
		piece(Vector3(-.367,.62+i*2.14,.146),Vector3(5.32,.061,.085),"565758")
	finish_parts()

# 알루미늄 창 한 틀. 젖빛 커튼을 친 짝과 어두운 짝이 섞인다.
func sash(at: Vector3,extent: Vector2,panes: int,shut: int,metal := "b9bab5") -> void:
	piece(at,Vector3(extent.x+.10,extent.y+.10,.09),"8f9291" if metal=="b9bab5" else metal)
	var unit := extent.x/panes
	for i in panes:
		var x := at.x+(i-(panes-1)*.5)*unit
		var out := .052+.022*(i%2)
		piece(Vector3(x,at.y,at.z+out-.012),Vector3(unit-.05,extent.y-.07,.02),CURTAIN if (shut>>i)%2 else GLASS)
		for side: float in [-.5,.5]:
			piece(Vector3(x+side*(unit-.012),at.y,at.z+out),Vector3(.038,extent.y,.034),metal)
			piece(Vector3(x,at.y+side*(extent.y-.036),at.z+out),Vector3(unit,.036,.034),metal)
	piece(at+Vector3(0,-extent.y*.5-.075,.07),Vector3(extent.x+.20,.05,.17),"a6a49b")

# 옥상 가장자리의 가는 쇠 난간
func roof_rail(a: Vector3,b: Vector3) -> void:
	var n := maxi(2,roundi(a.distance_to(b)/1.25))
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		tube(pipes,p+Vector3.UP*.44,.017,.88,RAIL)
	for h: float in [.46,.88]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.03,.03,RAIL)

# N354·N371·N348. 북동쪽부터 올리브색 골판 4층(B2427), 과자점 위의 낮은 흰 2층(B2424)이다.
func station_front() -> void:
	const L := -11.0
	const R := -3.58
	const TOP := 10.9
	const DARK := "4a463d"
	var mid := (L+R)*.5
	var wide := R-L
	piece(Vector3(mid,(TOP+3.4)*.5,-2.75),Vector3(wide,TOP-3.4,5.7),"rib_938e80")
	piece(Vector3(mid,TOP+.05,-2.75),Vector3(wide+.14,.12,5.84),"6f695d")
	# 층마다 지나는 얇은 띠와 맨 윗줄의 이음
	for y: float in [6.55,8.05,9.95]:
		piece(Vector3(mid,y,.115),Vector3(wide+.02,.075,.05),DARK)
	sash(Vector3(mid-.15,9.05,.12),Vector2(4.9,.86),6,0,"4b463d")
	sash(Vector3(mid+.95,5.35,.12),Vector2(3.9,.95),4,0b0100)
	sash(Vector3(L+.95,5.25,.12),Vector2(1.15,.80),2,2)
	# 창 위의 접힌 초록 차양
	piece(Vector3(mid+.95,6.02,.42),Vector3(4.25,.10,.55),"2f4a3f",Basis(Vector3.RIGHT,.32))
	piece(Vector3(mid+.95,5.90,.68),Vector3(4.25,.20,.03),"27402f")
	piece(Vector3(L+.95,7.35,.17),Vector3(.62,.42,.10),"6f695d")
	# 옆 낮은 집 쪽으로 비스듬히 내려가는 누런 계단벽과 난간
	stair_wall(Vector3(R,6.6,-.22),Vector2(3.2,TOP-.05-6.6),.5,3.6)
	roof_rail(Vector3(R+.1,TOP-.02,-.34),Vector3(R+3.2,TOP-3.75,-.34))
	roof_rail(Vector3(L+.12,TOP+.1,-.05),Vector3(R-.12,TOP+.1,-.05))
	var mast := Vector3(L+2.4,TOP+.1,-2.9)
	tube(pipes,mast+Vector3.UP*.95,.018,1.9,RAIL)
	for h: float in [1.35,1.8]:
		span(mast+Vector3(-.55,h,0),mast+Vector3(.55,h,0),.018,.018,RAIL)
		for i in 7:
			var x := -.5+i/6.
			span(mast+Vector3(x,h,-.28),mast+Vector3(x,h,.28),.010,.010,RAIL)
	for x: float in [L+.22,R-.18]:
		tube(pipes,Vector3(x,7.2,.17),.042,7.0,"8b8a83")
		for i in 4:
			tube(pipes,Vector3(x,4.6+1.7*i,.17),.053,.05,RAIL)
	# 낮은 흰 집. 앞벽이 지붕보다 조금 높고 가장자리에 도드라진 테가 있다.
	const ROOF := 7.45
	const COAT := "d6cfb8"
	# 앞벽은 구운 옛 집의 박공 판(z .35)을 덮을 만큼 앞에 선다.
	piece(Vector3(-.27,(ROOF+4.93)*.5,-3.77),Vector3(6.46,ROOF-4.93,8.32),COAT)
	piece(Vector3(-.27,ROOF+.04,-3.77),Vector3(6.6,.12,8.46),"a39c8b")
	for side: float in [-1.,1.]:
		piece(Vector3(-.27+side*3.10,6.15,.45),Vector3(.26,2.6,.14),COAT)
	piece(Vector3(-.27,7.28,.45),Vector3(6.46,.30,.14),COAT)
	piece(Vector3(-.27,5.05,.45),Vector3(6.46,.22,.14),COAT)
	piece(Vector3(2.60,ROOF+.22,.31),Vector3(.72,.42,.36),"c9b995")
	tube(pipes,Vector3(2.98,5.9,.56),.040,3.0,"8b8068")
	ground_glass(L,R)

# 위로 갈수록 좁아지는 계단벽. at 은 앞면 왼쪽 아래, low 는 오른쪽 끝에 남는 높이.
func stair_wall(at: Vector3,extent: Vector2,low: float,deep: float) -> void:
	var a := [Vector3.ZERO,Vector3(extent.x,0,0),Vector3(extent.x,low,0),Vector3(0,extent.y,0)]
	var back := Vector3(0,0,-deep)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in [[a[0],a[1],a[2],a[3]],[a[3],a[2],a[2]+back,a[3]+back],[a[1],a[1]+back,a[2]+back,a[2]],
			[a[1]+back,a[0]+back,a[3]+back,a[2]+back]]:
		for i: int in [0,2,1,0,3,2]:
			tool.add_vertex(at+face[i])
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material(CREAM)
	add_child(node)
	# 빗면을 덮은 얇은 갓과 물끊기
	span(at+a[3]+Vector3(-.02,.03,.03),at+a[2]+Vector3(.04,.03,.03),.20,.07,"a39c8b")

## 올리브색 집 1층. 흰 벽돌 턱 위에 넓은 유리창과 유리문이 있는 빈 가게다.
func ground_glass(left: float,right: float) -> void:
	const FRAME := "2c2521"
	const PLASTER := "dadfe3"
	var gear := HareStreetProps.new()
	add_child(gear)
	piece(Vector3((left+right)*.5,1.70,.03),Vector3(right-left,3.5,.14),"3a322c")
	piece(Vector3((left+right)*.5,3.17,.14),Vector3(right-left-.2,.52,.10),FRAME)
	# 왼쪽의 흰 벽과 낮은 창 밑 벽, 벽에 남은 옛 등 걸이
	piece(Vector3(left+.80,1.52,.13),Vector3(1.44,2.84,.10),PLASTER)
	piece(Vector3(left+2.08,.58,.18),Vector3(1.18,.96,.20),PLASTER)
	# 희게 칠한 벽돌의 가는 줄눈(N348 H135·H180)
	for wall: Array in [[left+.80,1.44,.12,2.92,.182],[left+2.08,1.18,.12,1.04,.282]]:
		for row in int((float(wall[3])-float(wall[2]))/.10):
			var y := float(wall[2])+.10*row
			piece(Vector3(wall[0],y,wall[4]),Vector3(wall[1],.008,.004),"b4b8b7")
			for k in int(float(wall[1])/.22):
				piece(Vector3(float(wall[0])-float(wall[1])*.5+.06+.22*k+.11*(row%2),y+.05,wall[4]),Vector3(.008,.10,.004),"b4b8b7")
	piece(Vector3(left+1.30,.05,.24),Vector3(2.60,.10,.34),"8f897c")
	span(Vector3(left+.86,2.93,.21),Vector3(left+.86,2.42,.21),.022,.022,"3c3a37")
	span(Vector3(left+.74,2.42,.21),Vector3(left+.90,2.42,.21),.022,.022,"3c3a37")
	# 안이 들여다보이는 좁은 통유리
	var x := left+2.08
	piece(Vector3(x,1.98,.11),Vector3(1.06,1.72,.04),"6d6a5e")
	piece(Vector3(x,2.62,.134),Vector3(1.04,.40,.008),"38342e")
	piece(Vector3(x,1.40,.134),Vector3(1.04,.46,.008),"4a4437")
	frame(Vector3(x,1.98,.18),Vector2(1.12,1.80),FRAME)
	# 검은 틀의 유리문
	x = left+3.18
	piece(Vector3(x,1.42,.11),Vector3(.94,2.70,.04),"6d6a5e")
	piece(Vector3(x,.72,.134),Vector3(.92,.70,.006),"3a352d")
	for lamp: float in [-.16,.18]:
		tube(pipes,Vector3(x+lamp,2.30,.145),.045,.012,"ffe2a0",0,PI/2)
	frame(Vector3(x,1.42,.18),Vector2(1.0,2.76),FRAME)
	piece(Vector3(x,.24,.19),Vector3(.86,.32,.05),FRAME)
	piece(Vector3(x,2.52,.19),Vector3(.94,.06,.06),FRAME)
	tube(pipes,Vector3(x+.34,1.22,.235),.014,.46,BRASS)
	piece(Vector3(x-.05,1.82,.205),Vector3(.20,.15,.008),"e8e0cc")
	# 찻상이 보이는 큰 통유리. 밝은 안쪽 벽에 액자 두 점, 매단 등과 나무 의자가 있다.
	var from := left+3.74
	var to := right-.42
	var wide := to-from
	x = (from+to)*.5
	piece(Vector3(x,1.74,.105),Vector3(wide,2.16,.03),"6d6a5e")
	piece(Vector3(from+.52,1.60,.122),Vector3(.98,1.90,.008),"25211d")
	piece(Vector3(x,2.62,.124),Vector3(wide,.38,.012),"38342e")
	piece(Vector3(x,.86,.124),Vector3(wide,.30,.012),"2a2521")
	for item: Array in [[1.62,1.86,.26,.62],[2.52,1.98,.74,.40]]:
		piece(Vector3(from+item[0],item[1],.130),Vector3(item[2],item[3],.016),"221d19")
		piece(Vector3(from+item[0],item[1],.140),Vector3(float(item[2])-.09,float(item[3])-.09,.004),"8a7a5c")
	span(Vector3(from+.98,2.80,.150),Vector3(from+.98,2.16,.150),.010,.010,"191715")
	tube(pipes,Vector3(from+.98,2.12,.150),.13,.10,"e9c37c")
	tube(pipes,Vector3(from+.98,2.05,.150),.10,.05,"ffe2a0")
	piece(Vector3(from+.92,1.04,.150),Vector3(1.24,.05,.05),"7a5233")
	for k in 2:
		piece(Vector3(from+.42+.98*k,.88,.150),Vector3(.045,.30,.04),"5b3c26")
	piece(Vector3(from+.26,1.22,.150),Vector3(.25,.34,.035),"a87443")
	for k in 2:
		piece(Vector3(from+1.92+.72*k,1.00,.150),Vector3(.42,.44,.035),"2b2320")
	frame(Vector3(x,1.74,.18),Vector2(wide,2.24),FRAME)
	piece(Vector3(x,.34,.17),Vector3(wide,.62,.16),PLASTER)
	piece(Vector3(x,.665,.20),Vector3(wide+.04,.04,.20),"8d8576")
	# 옆 가게와의 사이에 모인 빗물관과 회벽 기둥
	piece(Vector3(right-.20,1.70,.16),Vector3(.34,3.44,.16),PLASTER)
	for k in 2:
		tube(pipes,Vector3(right-.02+.13*k,1.72,.30),.046,3.40,["cdbf9f","a99d87"][k])
	# 매단 상자 간판
	span(Vector3(left+2.0,3.42,.30),Vector3(left+2.0,3.42,1.2),.05,.05,RAIL)
	piece(Vector3(left+2.0,3.06,.80),Vector3(.16,.44,.92),"d9d5c8")
	for y: float in [2.84,3.28]:
		piece(Vector3(left+2.0,y,.80),Vector3(.18,.025,.94),"8f897c")
	for spot: Array in [[-6.02,.52,.14,"d9dcdc"],[-4.55,.60,-.08,"3b4348"]]:
		gear.put("bike_city",Transform3D(Basis(Vector3.UP,float(spot[2])),Vector3(spot[0],.02,spot[1])),spot[3])
	gear.finish()

## 네 변만 있는 창틀
func frame(at: Vector3,extent: Vector2,tint: String) -> void:
	for side: float in [-.5,.5]:
		piece(at+Vector3(side*(extent.x-.07),0,0),Vector3(.07,extent.y,.10),tint)
		piece(at+Vector3(0,side*(extent.y-.07),0),Vector3(extent.x,.07,.10),tint)

# 길가 차양과 그 아래 가게 앞
func arcade() -> void:
	# 보행선과 골목 입구를 피해서 바깥쪽에만 기둥을 둔다.
	piece(Vector3(6.1,3.64,1.19),Vector3(26.7,.18,3.04),"soffit")
	piece(Vector3(6.1,4.06,2.66),Vector3(26.7,1.05,.14),"rib_d3cbd4")
	for h: float in [3.53,4.59]:
		piece(Vector3(6.1,h,2.68),Vector3(26.76,.065,.2),"b7aa9f")
	for col: float in COLUMNS:
		tube(pipes,Vector3(col,1.69,2.52),.060,3.75,"b3a49b")
		tube(pipes,Vector3(col,.081,2.52),.114,.46,"928578")
	for i in 9:
		var x := -7.11+3.29*i
		piece(Vector3(x,3.48,1.29),Vector3(.075,.13,2.64),PURLIN)
		if i%3==0:
			piece(Vector3(x+1.5,3.51,1.49),Vector3(1.31,.07,.21),"cfc8b8")
	# 점포별로 높이가 달라지는 벽과 옥탑. 기존 셔터 앞은 얕은 진열창으로 쓴다.
	# 갈색 골판집, 창 없는 회색 골판집, 검은 지붕의 흰 집(N355·N368)
	for section in [[6.16,6.35,7.30,"rib_80644a"],[11.39,4.11,7.20,"bcc2c6"],[16.11,5.33,6.72,"dadfe3"]]:
		var mid: float = section[0]
		var w: float = section[1]
		var high: float = section[2]
		# 앞의 두 집은 구운 옛 지붕의 박공 판(z .54)보다 앞에 선다.
		var fore := 0. if mid>14. else .33
		piece(Vector3(mid,(high+3.6)*.5,-1.46+fore*.5),Vector3(w,high-3.6,3.47+fore),section[3])
		piece(Vector3(mid,high,-1.46+fore*.5),Vector3(w+.07,.118 if w>6. else .06,(3.68 if w>6. else 3.52)+fore),"6d5c4c" if w>6. else "a39c8b")
		if w<5.:
			continue
		if w>6.:
			for y: float in [6.24,7.24]:
				piece(Vector3(mid,y,.30+fore),Vector3(w,.05,.06),"5a4230")
			sash(Vector3(mid-.35,5.72,.30+fore),Vector2(4.2,.86),5,0b01000)
			continue
		for j in 2:
			var at := Vector3(mid+(j-.5)*w*.44,5.17,.313)
			piece(at,Vector3(w*.35,.93,.12),"b3aa98")
			piece(at+Vector3.BACK*.08,Vector3(w*.33,.8,.065),"4a4742")
			piece(at+Vector3.BACK*.126,Vector3(.038,.82,.038),"c6bdaa")
	# 윗단은 아랫단과 앞면이 거의 나란하고, 얇은 지붕이 서쪽으로 조금 오른다.
	# 윗단은 푸른 잿빛 골판이고 가장자리를 짙은 테로 둘렀다(N379 H135).
	piece(Vector3(16.11,7.48,-1.50),Vector3(5.27,1.60,3.36),"rib_8b949b")
	for x: float in [13.50,18.72]:
		piece(Vector3(x,7.48,.19),Vector3(.09,1.60,.05),"2e2f30")
	piece(Vector3(16.11,8.37,-1.45),Vector3(5.75,.08,3.98),"2e2f30",Basis(Vector3.BACK,.035))
	for y: float in [5.75,6.24]:
		piece(Vector3(16.11,y,.281 if y<6.7 else .186),Vector3(5.2,.010,.010),"a39c8b")
	sail_front()
	maroon_front()
	rafters()
	tired_front()

# N376. 널벽에 나무 현판을 건 붉은 살문 가게. 왼쪽 창에는 천 가방, 오른쪽에는 내린 흰 가리개와 긴 의자가 있다.
func sail_front() -> void:
	const L := 3.62
	const R := 7.98
	const SOOT := "24201d"
	const RED := "7a3a30"
	const SASH := "6e4130"
	piece(Vector3((L+R)*.5,1.70,.10),Vector3(R-L,3.44,.10),SOOT)
	# 문 위의 비늘 널. 널마다 아랫단이 조금 나온다.
	for k in 8:
		piece(Vector3((L+R)*.5,2.20+.165*k,.205),Vector3(R-L,.175,.022),["8b7055","84694f","92775a"][(k*5)%3],Basis(Vector3.RIGHT,-.09))
	piece(Vector3((L+R)*.5,2.075,.24),Vector3(R-L,.09,.14),SOOT)
	plaque(Vector3(5.62,2.62,.30))
	# 왼쪽 창: 살 셋에 등이 켜진 진열칸, 밑에는 무늬 천을 둘렀다.
	piece(Vector3(4.31,1.56,.17),Vector3(1.24,.92,.03),"a98d63")
	for k in 2:
		piece(Vector3(4.31,1.20+.44*k,.235),Vector3(1.22,.025,.13),CEDAR)
		for n in 6:
			var high := .24+.08*sin(n*2.3+k)
			var at := Vector3(3.80+.203*n,1.215+.44*k+high*.5,.245)
			piece(at,Vector3(.155,high,.07),["d8c7a0","4d5f68","a9553a","c9a45c","6d7a5b"][(n*2+k)%5])
			span(at+Vector3(-.045,high*.5,0),at+Vector3(-.030,high*.5+.07,0),.012,.012,"6b4a34")
			span(at+Vector3(.045,high*.5,0),at+Vector3(.030,high*.5+.07,0),.012,.012,"6b4a34")
			span(at+Vector3(-.032,high*.5+.07,0),at+Vector3(.032,high*.5+.07,0),.012,.012,"6b4a34")
	for k in 4:
		piece(Vector3(3.70+.407*k,1.56,.31),Vector3(.045,.96,.05),SASH)
	for y: float in [1.10,2.02]:
		piece(Vector3(4.31,y,.31),Vector3(1.27,.05,.06),SASH)
	for n in 5:
		piece(Vector3(3.84+.23*n,1.165,.345),Vector3(.13,.07,.006),"ece6d6")
	piece(Vector3(4.31,.83,.24),Vector3(1.26,.42,.03),"d9dcc2")
	for n in 9:
		piece(Vector3(3.76+.138*n,.83+.05*sin(n*1.9),.257),Vector3(.055,.20+.10*absf(sin(n*2.7)),.004),["6f8f5a","3b3a34","b9b089"][n%3])
	# 가운데 붉은 살문 두 짝
	for side: float in [-1.,1.]:
		var mid := 5.62+side*.335
		piece(Vector3(mid,1.05,.22),Vector3(.655,1.96,.02),"31261f")
		piece(Vector3(mid,.30,.255),Vector3(.655,.46,.05),RED)
		for y: float in [.55,1.32,2.0]:
			piece(Vector3(mid,y,.26),Vector3(.655,.055,.055),RED)
		for x: float in [-.305,.305]:
			piece(Vector3(mid+x,1.05,.26),Vector3(.055,1.98,.06),RED)
		for n in 7:
			piece(Vector3(mid-.228+.076*n,1.27,.255),Vector3(.018,1.42,.028),RED)
		piece(Vector3(5.62+side*.075,1.12,.295),Vector3(.022,.16,.012),BRASS)
	for x: float in [4.965,6.275]:
		piece(Vector3(x,1.04,.25),Vector3(.07,2.02,.13),SOOT)
	# 오른쪽 창: 안에서 내린 흰 가리개에 옅은 꽃 그림
	piece(Vector3(7.12,1.62,.205),Vector3(1.56,.78,.03),"dedccf")
	for k in 9:
		piece(Vector3(7.12,1.27+.085*k,.222),Vector3(1.56,.006,.004),"b9b6a8")
	for k in 17:
		var at := Vector3(6.44+.42*absf(sin(k*1.31)),1.97-.30*absf(cos(k*2.17)),.224)
		tube(pipes,at,.022+.010*(k%3),.004,["d99a90","e3b6a6","c98579"][k%3],0,PI/2)
	for x: float in [6.35,7.12,7.89]:
		piece(Vector3(x,1.62,.25),Vector3(.045,.84,.05),SOOT)
	for y: float in [1.22,2.02]:
		piece(Vector3(7.12,y,.25),Vector3(1.58,.05,.06),SOOT)
	piece(Vector3(6.44,1.06,.265),Vector3(.16,.22,.008),"e8e2d0")
	piece(Vector3(7.14,.47,.44),Vector3(1.52,.05,.28),"5d3a2b")
	for x: float in [6.46,7.14,7.82]:
		for z: float in [.34,.54]:
			piece(Vector3(x,.23,z),Vector3(.045,.46,.045),"5d3a2b")
	# 가게 사이에 모인 옛 처마 기둥과 물받이
	for spot: Array in [[3.24,.42,.062,"b9aa92"],[3.42,.30,.050,"cfc3ae"],[3.55,.45,.040,"a29a8b"],[8.06,.44,.055,"8c8378"]]:
		tube(pipes,Vector3(spot[0],1.75,spot[1]),spot[2],3.5,spot[3])
		tube(pipes,Vector3(spot[0],.10,spot[1]),float(spot[2])*1.35,.20,"7f7a70")

## 옹이 진 두꺼운 널에 새긴 현판. 양 끝을 덧대고 위에 작은 처마를 얹는다.
func plaque(at: Vector3) -> void:
	piece(at,Vector3(1.92,.52,.07),"5e4027")
	piece(at+Vector3(0,0,.03),Vector3(1.74,.40,.04),"7b5a36")
	for side: float in [-1.,1.]:
		piece(at+Vector3(side*.95,0,.02),Vector3(.10,.62,.12),"49301e")
		piece(at+Vector3(side*.95,-.33,.02),Vector3(.15,.05,.14),"49301e")
	for y: float in [-.27,.27]:
		piece(at+Vector3(0,y,.02),Vector3(1.98,.06,.11),"49301e")
	letter("潮路 帆布店",at+Vector3(0,0,.055),.29,"1d1611")

## 처마 밑면의 어두운 골판 아래로 지나는 도리와 벽 쪽의 성근 철골. 매단 간판은 옆에서 읽힌다.
func rafters() -> void:
	for z: float in [.62,1.72]:
		piece(Vector3(6.1,3.49,z),Vector3(26.6,.09,.06),PURLIN)
	piece(Vector3(6.1,3.27,.62),Vector3(26.6,.035,.035),PURLIN)
	# 차도 쪽 앞판 뒤로 숨은 철골보. 처마 밑에 서면 삼각 살이 줄지어 보인다(N388 H45·H225).
	for y: float in [3.29,3.50]:
		piece(Vector3(6.1,y,2.50),Vector3(26.6,.045,.05),TRUSS)
	for i in 60:
		var x := -7.1+.44*i
		span(Vector3(x,3.30,2.50),Vector3(x+.22,3.49,2.50),.022,.022,TRUSS)
		span(Vector3(x+.22,3.49,2.50),Vector3(x+.44,3.30,2.50),.022,.022,TRUSS)
	for i in 88:
		var x := -7.1+.30*i
		span(Vector3(x,3.28,.62),Vector3(x+.15,3.46,.62),.014,.014,PURLIN)
		span(Vector3(x+.15,3.46,.62),Vector3(x+.30,3.28,.62),.014,.014,PURLIN)
	for item: Array in [[-1.9,"汐月堂","6e2f28"],[4.75,"帆布","33302b"],[8.95,"波音","54463a"]]:
		var x: float = item[0]
		piece(Vector3(x,3.10,1.52),Vector3(.16,.44,.72),"d9d5c8")
		for y: float in [2.88,3.32]:
			piece(Vector3(x,y,1.52),Vector3(.18,.025,.74),"8f897c")
		for z: float in [1.28,1.76]:
			tube(pipes,Vector3(x,3.43,z),.010,.22,RAIL)
		for side: float in [-1.,1.]:
			letter(item[1],Vector3(x+side*.084,3.10,1.52),.20,item[2],side*PI/2,42.)

## N354·N371. 과자점 앞의 자줏빛 널벽과 흰 붓글씨 간판. 문과 디딤판은 그대로 둔다.
func maroon_front() -> void:
	const WINE := "4c211d"
	const LATH := "6a3329"
	piece(Vector3(0,3.08,.86),Vector3(6.1,.62,.05),WINE)
	for y: float in [2.76,3.40]:
		piece(Vector3(0,y,.87),Vector3(6.14,.05,.08),"2d1715")
	letter("御菓子司　汐 月 堂",Vector3(0,3.08,.892),.42,"efe8d8")
	for side: float in [-1.,1.]:
		for k in 15:
			piece(Vector3(side*(1.02+.128*k),1.72,.176),Vector3(.082,1.96,.05),LATH if (k*3)%4 else "5b2c24")
		piece(Vector3(side*1.92,.86,.215),Vector3(1.86,.06,.07),"2d1715")
	# 과자 사진 액자와 값을 적은 칠판, 종이
	piece(Vector3(1.72,1.62,.225),Vector3(.74,.80,.03),"d8b98c")
	for k in 12:
		tube(pipes,Vector3(1.47+.165*(k%4),1.36+.26*floorf(k/4.),.243),.055+.012*(k%3),.008,["b04a44","e2c7a4","8a5b3a","d98f86","6f7a4a"][(k*2)%5],0,PI/2)
	piece(Vector3(2.52,1.86,.225),Vector3(.30,.40,.012),"eee5cd")
	piece(Vector3(2.52,1.36,.225),Vector3(.28,.36,.012),"d9a08e")
	for j in 4:
		piece(Vector3(2.52,1.74+.07*j,.232),Vector3(.21,.012,.003),"5a4b3f")
	piece(Vector3(-1.55,1.74,.225),Vector3(.36,.52,.012),"efe7d2")
	piece(Vector3(-2.05,1.70,.225),Vector3(.34,.46,.012),"b9463a")
	for j in 5:
		piece(Vector3(-1.55,1.56+.085*j,.232),Vector3(.25,.013,.003),"4a4038")
		if j<4:
			piece(Vector3(-2.05,1.57+.085*j,.232),Vector3(.23,.013,.003),"f1e3cc")
	# 문 옆의 작은 나무 걸상과 칠판
	piece(Vector3(1.86,.42,.62),Vector3(.52,.04,.34),"b98a55")
	for x: float in [1.64,2.08]:
		for z: float in [.49,.75]:
			piece(Vector3(x,.21,z),Vector3(.035,.42,.035),"a4763f")
	piece(Vector3(1.86,.66,.56),Vector3(.46,.40,.025),"2d3a34",Basis(Vector3.RIGHT,-.16))
	for y: float in [-.21,.21]:
		piece(Vector3(1.86,.66+y,.56-y*.16),Vector3(.50,.03,.04),"a4763f")
	for j in 3:
		piece(Vector3(1.84,.56+.09*j,.592-.015*j),Vector3(.32-.06*j,.018,.003),"dcd8c8",Basis(Vector3.RIGHT,-.16))
	# 노란 입간판
	piece(Vector3(2.66,.06,.60),Vector3(.36,.10,.40),"9a978e")
	piece(Vector3(2.66,.66,.60),Vector3(.16,1.10,.32),"e4e1d6")
	for side: float in [-1.,1.]:
		piece(Vector3(2.66+side*.082,.66,.60),Vector3(.006,.94,.26),"d8b03c")
		for j in 3:
			letter(["汐","月","堂"][j],Vector3(2.66+side*.088,.94-.28*j,.60),.20,"5a2a22",side*PI/2,36.)

# N379·N388. 처마 밑의 낡은 앞면 셋: 유리문 찻집, 내린 셔터, 아래를 짙은 타일로 댄 회벽 양재점.
func tired_front() -> void:
	const F := 1.06
	const COAT := "white_coat"
	const TILE := "3a424c"
	const FRAME := "4f3a2e"
	const PLAIN := "d6cfb8"
	piece(Vector3(13.6,1.70,F-.10),Vector3(11.4,3.62,.14),"8d877a")
	for x: float in [7.9,19.3]:
		piece(Vector3(x,1.70,F-.42),Vector3(.10,3.62,.86),PLAIN)
	# 찻집 7.95~10.7
	piece(Vector3(9.32,1.42,F),Vector3(2.75,2.62,.05),"2a2521")
	for i in 3:
		var x := 8.42+.91*i
		piece(Vector3(x,1.36,F+.05),Vector3(.80,2.36,.03),GLASS)
		for side: float in [-.44,.44]:
			piece(Vector3(x+side,1.36,F+.07),Vector3(.05,2.46,.06),"b9bab5")
		piece(Vector3(x,2.05,F+.08),Vector3(.86,.045,.05),"b9bab5")
		piece(Vector3(x,.17,F+.08),Vector3(.86,.10,.05),"b9bab5")
	# 유리 너머 어둑한 찻집 안의 진열대와 등
	for i in 3:
		var x := 8.42+.91*i
		piece(Vector3(x,1.02,F+.067),Vector3(.70,.05,.004),"6b4a32")
		piece(Vector3(x+.08,.62,F+.067),Vector3(.52,.72,.004),"4a3527")
		for k in 4:
			piece(Vector3(x-.24+.16*k,1.14+.02*(k%2),F+.068),Vector3(.09,.19+.04*(k%2),.004),["b9a98a","7f4a38","9aa38c","c9a35a"][(k+i)%4])
		tube(pipes,Vector3(x-.10+.16*i,1.82,F+.070),.07,.008,"f2cf8e",0,PI/2)
	piece(Vector3(9.32,2.93,F+.20),Vector3(2.85,.52,.50),"d8cdb0",Basis(Vector3.RIGHT,.20))
	letter("喫茶 　波 音",Vector3(9.32,2.90,F+.475),.23,"54463a")
	for i in 3:
		piece(Vector3(8.3+.32*i,1.62,F+.068),Vector3(.20,.27,.006),["c9b48c","a85a42","e3ddcc"][i])
	piece(Vector3(8.45,.50,F+.24),Vector3(.95,.98,.42),"7d5642")
	piece(Vector3(8.45,1.01,F+.25),Vector3(1.02,.05,.48),"a07a5c")
	for i in 5:
		piece(Vector3(8.10+.17*i,1.10,F+.24),Vector3(.09,.14+.04*(i%2),.09),["d9d4c6","6f8a74","c9a35a"][i%3])
	for side: float in [-1.,1.]:
		piece(Vector3(9.75,.42,F+.30+side*.10),Vector3(.44,.82,.025),"6a3328",Basis(Vector3.RIGHT,-.24*side))
	piece(Vector3(9.75,.46,F+.425),Vector3(.36,.60,.008),"26302b",Basis(Vector3.RIGHT,-.24))
	tube(pipes,Vector3(8.02,1.35,F+.42),.014,2.5,"d6d2c6")
	piece(Vector3(8.24,1.72,F+.42),Vector3(.42,1.62,.012),"221d1b")
	for j in 4:
		letter(["珈","琲","軽","食"][j],Vector3(8.24,2.30-.38*j,F+.430),.32,"ece5d4")
	piece(Vector3(9.10,.58,F+.36),Vector3(.62,.44,.44),"e6e4dc")
	piece(Vector3(9.10,.81,F+.36),Vector3(.66,.025,.48),"f0eee6")
	for x: float in [8.86,9.34]:
		piece(Vector3(x,.18,F+.36),Vector3(.04,.36,.36),"8a6a4e")
	for j in 3:
		piece(Vector3(8.93+.17*j,.92,F+.30),Vector3(.13,.18,.012),["e9d59a","8fb0b8","d9826a"][j],Basis(Vector3.RIGHT,-.25))
	# 내린 셔터 10.8~12.7
	piece(Vector3(10.78,1.70,F+.03),Vector3(.22,3.50,.20),COAT)
	piece(Vector3(11.78,1.42,F),Vector3(1.80,2.78,.05),"slat_cfcdc6")
	piece(Vector3(11.78,2.95,F+.08),Vector3(1.86,.30,.26),"b9b6ad")
	piece(Vector3(12.78,1.70,F+.03),Vector3(.22,3.50,.20),COAT)
	# 양재점 12.9~19.3. N379 사진의 차례대로 초록 가리개 창, 종이 붙은 작은 창, 나무틀 유리문이다.
	piece(Vector3(16.1,2.16,F),Vector3(6.42,2.62,.10),PLAIN)
	piece(Vector3(16.1,.42,F+.02),Vector3(6.42,.86,.12),TILE)
	for row in 5:
		piece(Vector3(16.1,.16+.16*row,F+.083),Vector3(6.42,.008,.004),"23282e")
	for k in 21:
		piece(Vector3(13.05+.305*k,.42,F+.083),Vector3(.007,.84,.004),"23282e")
	piece(Vector3(16.1,.87,F+.05),Vector3(6.42,.05,.14),"2b3037")
	const DARK := "24201d"
	piece(Vector3(14.95,1.95,F+.06),Vector3(1.90,2.02,.07),DARK)
	piece(Vector3(14.95,2.68,F+.09),Vector3(1.74,.38,.03),"1f2423")
	piece(Vector3(14.95,1.72,F+.09),Vector3(1.74,1.40,.03),"62734a")
	piece(Vector3(14.95,1.09,F+.108),Vector3(1.74,.12,.008),"d8d2c0")
	piece(Vector3(14.95,2.46,F+.11),Vector3(1.82,.05,.05),DARK)
	for side: float in [-.90,.90]:
		piece(Vector3(14.95+side,1.95,F+.11),Vector3(.06,2.02,.05),DARK)
	piece(Vector3(14.95,.95,F+.12),Vector3(2.0,.05,.14),"8e8a80")
	piece(Vector3(16.46,1.86,F+.06),Vector3(.72,1.00,.07),DARK)
	piece(Vector3(16.46,1.86,F+.09),Vector3(.60,.88,.03),"39403f")
	for k in 3:
		piece(Vector3(16.30+.17*k,1.80+.10*(k%2),F+.108),Vector3(.14,.42-.06*k,.004),["e8e3d4","d7c9a4","e9e4d8"][k])
	# 처마 밑까지 올라간 회벽. 뒤에 남은 옛 차양을 가린다.
	piece(Vector3(15.9,3.17,F+.32),Vector3(6.9,.70,.76),PLAIN)
	# 살을 나눈 유리문 두 짝과 위 채광창
	piece(Vector3(18.02,1.42,F+.05),Vector3(1.90,2.86,.08),FRAME)
	piece(Vector3(18.02,2.56,F+.10),Vector3(1.72,.40,.02),"39403f")
	for side: float in [-1.,1.]:
		piece(Vector3(18.02+side*.44,1.44,F+.10),Vector3(.70,1.52,.02),"39403f")
		piece(Vector3(18.02+side*.44,.40,F+.10),Vector3(.70,.44,.03),"5d4738")
		piece(Vector3(18.02+side*.44,1.12,F+.115),Vector3(.72,.045,.03),FRAME)
		piece(Vector3(18.02+side*.09,1.10,F+.13),Vector3(.03,.30,.04),"b9bab5")
	piece(Vector3(17.68,1.66,F+.114),Vector3(.30,.40,.004),"e8e3d4")
	piece(Vector3(18.02,.03,F+.20),Vector3(2.0,.10,.34),"8e8a80")
	# 셔터와 걸상 사이에 포개 둔 파란 상자(N379 H135)
	for k in 2:
		piece(Vector3(13.02+.03*k,.14+.25*k,F+.62),Vector3(.60,.23,.40),"3f78a0",Basis(Vector3.UP,.08*k))
		piece(Vector3(13.02+.03*k,.24+.25*k,F+.62),Vector3(.64,.035,.44),"4b86ad",Basis(Vector3.UP,.08*k))
	# 창 밑의 낮은 나무 걸상
	for i in 13:
		piece(Vector3(13.35+.155*i,.24,F+.40),Vector3(.145,.36,.03),"5b4030")
	piece(Vector3(14.28,.45,F+.26),Vector3(2.08,.05,.36),"6e543f")
	for x: float in [13.0,19.05]:
		tube(pipes,Vector3(x,1.72,F+.14),.048,3.5,"a8958c")
		for h: float in [.5,2.2]:
			tube(pipes,Vector3(x,h,F+.14),.058,.05,"7d6d65")
	# 처마에 매단 흰 간판
	for x: float in [16.9]:
		for dz: float in [-.42,.42]:
			tube(pipes,Vector3(x,3.36,F+1.0+dz),.012,.34,RAIL)
		piece(Vector3(x,3.02,F+1.0),Vector3(.07,.36,1.16),"dcd8cc")
		for side: float in [-1.,1.]:
			letter("凪原 洋裁室",Vector3(x+side*.04,3.02,F+1.0),.17,"3d3a36",side*PI/2,42.)
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("bike_city",Transform3D(Basis(Vector3.UP,.10),Vector3(11.75,.02,F+.32)),"3b4348")
	gear.finish()
