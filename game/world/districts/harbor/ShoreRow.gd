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
const COLUMNS := [-7.1,-2.55,2.57,7.71,12.94,18.94]
var pipes := {}
var cement: Texture2D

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
		return x> -9.1 and z<.97 and (x< -7.35 or x> -4.96)
	return (absf(x)<3.12 and z<.62) or (absf(x)<1.26 and z<1.29) or (absf(x)>1.49 and absf(x)<2.91 and z<.94)

func part_material(tint: String) -> Material:
	if tint in [BEAM,CEDAR]:
		return joinery(tint)
	if tint.begins_with("rib_") or tint=="soffit":
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color("55473f" if tint=="soffit" else tint.trim_prefix("rib_")))
		tin.set_shader_parameter("pitch",.11 if tint=="soffit" else .17)
		tin.set_shader_parameter("under",tint=="soffit")
		return tin
	if tint.begins_with("lap_"):
		return super.part_material(tint.trim_prefix("lap_"))
	var skin := HareRowSkin.of(tint)
	if skin:
		return skin
	if tint in [GLASS,CURTAIN]:
		var pane := super.part_material(tint) as StandardMaterial3D
		pane.roughness = .16
		return pane
	if tint in [MORTAR,CREAM,"d6cfb8"] and cement:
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
func sash(at: Vector3,extent: Vector2,panes: int,shut: int) -> void:
	piece(at,Vector3(extent.x+.10,extent.y+.10,.09),"8f9291")
	var unit := extent.x/panes
	for i in panes:
		var x := at.x+(i-(panes-1)*.5)*unit
		var out := .052+.022*(i%2)
		piece(Vector3(x,at.y,at.z+out-.012),Vector3(unit-.05,extent.y-.07,.02),CURTAIN if (shut>>i)%2 else GLASS)
		for side: float in [-.5,.5]:
			piece(Vector3(x+side*(unit-.012),at.y,at.z+out),Vector3(.038,extent.y,.034),"b9bab5")
			piece(Vector3(x,at.y+side*(extent.y-.036),at.z+out),Vector3(unit,.036,.034),"b9bab5")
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
	piece(Vector3(mid,(TOP+3.4)*.5,-2.75),Vector3(wide,TOP-3.4,5.7),"rib_a3956c")
	piece(Vector3(mid,TOP+.05,-2.75),Vector3(wide+.14,.12,5.84),"6f695d")
	# 층마다 지나는 얇은 띠와 맨 윗줄의 이음
	for y: float in [6.55,8.05,9.95]:
		piece(Vector3(mid,y,.115),Vector3(wide+.02,.075,.05),DARK)
	sash(Vector3(mid-.15,9.05,.12),Vector2(4.6,.86),5,0b00100)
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
	piece(Vector3(-.27,(ROOF+4.93)*.5,-3.9),Vector3(6.46,ROOF-4.93,8.06),COAT)
	piece(Vector3(-.27,ROOF+.04,-3.9),Vector3(6.6,.12,8.2),"a39c8b")
	for side: float in [-1.,1.]:
		piece(Vector3(-.27+side*3.10,6.15,.19),Vector3(.26,2.6,.14),COAT)
	piece(Vector3(-.27,7.28,.19),Vector3(6.46,.30,.14),COAT)
	piece(Vector3(-.27,5.05,.19),Vector3(6.46,.22,.14),COAT)
	piece(Vector3(2.60,ROOF+.22,.05),Vector3(.72,.42,.36),"c9b995")
	tube(pipes,Vector3(2.98,5.9,.25),.040,3.0,"8b8068")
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
	var gear := HareStreetProps.new()
	add_child(gear)
	piece(Vector3((left+right)*.5,1.70,.03),Vector3(right-left,3.5,.14),"e1ddd0")
	piece(Vector3((left+right)*.5,3.10,.13),Vector3(right-left-.2,.50,.10),"3c342d")
	piece(Vector3(left+1.15,1.95,.12),Vector3(1.2,1.25,.05),"slat_c9c5b8")
	var from := left+2.15
	var to := right-.35
	piece(Vector3((from+to)*.5,1.60,.10),Vector3(to-from,2.72,.06),"2b2b29")
	for i in 4:
		var w := (to-from)/4.
		var x := from+w*(i+.5)
		var door := i==1
		var low := .14 if door else .74
		piece(Vector3(x,(low+2.80)*.5,.145),Vector3(w-.09,2.80-low,.03),GLASS)
		if not door:
			piece(Vector3(x,.42,.16),Vector3(w,.60,.12),"e9e5da")
			for row in 4:
				piece(Vector3(x,.20+.15*row,.222),Vector3(w,.012,.008),"b9b4a6")
			piece(Vector3(x,.75,.19),Vector3(w,.05,.18),"cfcabd")
		else:
			piece(Vector3(x+w*.3,1.25,.18),Vector3(.03,.55,.03),"b9bab5")
	# 안쪽 선반과 전등이 유리 너머로 비친다.
	for i in 3:
		piece(Vector3(to-1.2-.5*i,1.98,.163),Vector3(.38,.13,.006),"e8cf96")
	span(Vector3(to-1.3,3.42,.30),Vector3(to-1.3,3.42,1.2),.05,.05,RAIL)
	piece(Vector3(to-1.3,3.06,.75),Vector3(.09,.46,1.0),"dcd8cc")
	for spot: Array in [[-8.35,.45,.16,"d9dcdc"],[-4.25,.46,-.10,"3b4348"]]:
		gear.put("bike_city",Transform3D(Basis(Vector3.UP,PI*.5+float(spot[2])),Vector3(spot[0],.02,spot[1])),spot[3])
	gear.finish()

# 길가 차양과 그 아래 가게 앞
func arcade() -> void:
	# 보행선과 골목 입구를 피해서 바깥쪽에만 기둥을 둔다.
	piece(Vector3(6.1,3.64,1.19),Vector3(26.7,.18,3.04),"soffit")
	piece(Vector3(6.1,4.06,2.66),Vector3(26.7,1.05,.14),"rib_d9cdd1")
	for h: float in [3.53,4.59]:
		piece(Vector3(6.1,h,2.68),Vector3(26.76,.065,.2),"b7aa9f")
	for col: float in COLUMNS:
		tube(pipes,Vector3(col,1.69,2.52),.060,3.75,"b3a49b")
		tube(pipes,Vector3(col,.081,2.52),.114,.46,"928578")
	for i in 9:
		var x := -7.11+3.29*i
		piece(Vector3(x,3.48,1.29),Vector3(.114,.15,2.64),BEAM)
		if i%3==0:
			piece(Vector3(x+1.5,3.51,1.49),Vector3(1.31,.07,.21),"cfc8b8")
	# 점포별로 높이가 달라지는 벽과 옥탑. 기존 셔터 앞은 얕은 진열창으로 쓴다.
	# 갈색 판벽집, 창 없는 회색 골판집, 검은 지붕의 흰 집(N355·N368)
	for section in [[6.16,6.35,7.30,"lap_8a5a35"],[11.39,4.11,7.55,"rib_a7a8a3"],[16.11,5.33,6.83,"rib_d5d6d2"]]:
		var mid: float = section[0]
		var w: float = section[1]
		var high: float = section[2]
		piece(Vector3(mid,(high+3.5)*.5,-1.46),Vector3(w,high-3.5,3.47),section[3])
		piece(Vector3(mid,high,-1.46),Vector3(w+.07,.118,3.68),"6d5c4c")
		if w<5.:
			continue
		if w>6.:
			for y: float in [6.38,6.71,7.04]:
				piece(Vector3(mid,y,.30),Vector3(w,.27,.05),"94613a")
				piece(Vector3(mid,y-.15,.31),Vector3(w,.03,.06),"5a3822")
			sash(Vector3(mid-.35,5.72,.30),Vector2(4.2,.86),5,0b01000)
			continue
		for j in 2:
			var at := Vector3(mid+(j-.5)*w*.44,5.17,.313)
			piece(at,Vector3(w*.35,.93,.12),"b3aa98")
			piece(at+Vector3.BACK*.08,Vector3(w*.33,.8,.065),"4a4742")
			piece(at+Vector3.BACK*.126,Vector3(.038,.82,.038),"c6bdaa")
	piece(Vector3(15.95,7.51,-1.79),Vector3(4.59,1.66,2.96),"rib_d5d6d2")
	piece(Vector3(15.95,8.39,-1.79),Vector3(4.97,.16,3.49),"2e2f30")
	sail_front()
	tired_front()

func sail_front() -> void:
	const X := 5.8
	const WIDE := 4.42
	piece(Vector3(X,1.66,.234),Vector3(WIDE,2.28,.125),"493b31")
	for j in 3:
		var mid := X+(j-1)*WIDE/3.
		piece(Vector3(mid,1.73,.315),Vector3(WIDE/3.-.09,1.83,.068),"705441")
		for k in 3:
			piece(Vector3(mid,.9+.46*k,.397),Vector3(1.4,.047,.21),CEDAR)
			for n in 5:
				var height := .21+.12*sin(n+2*k+j)
				piece(Vector3(mid+(n-2)*.242,.93+.46*k+height*.5,.403),Vector3(.196,height,.14),["c8944f","b45931","e2c596"][(n+k+j)%3])
	for offset: float in [-1.,1.]:
		piece(Vector3(X+offset,3.32,1.64),Vector3(.035,.42,.035),BEAM)
	piece(Vector3(X,2.97,1.64),Vector3(WIDE,.47,.15),BEAM)
	letter("潮路 帆布店",Vector3(X,2.98,1.726),.31,"f8e5bb")

# N379·N388. 처마 밑의 낡은 앞면 셋: 유리문 찻집, 내린 셔터, 아래를 짙은 타일로 댄 회벽 양재점.
func tired_front() -> void:
	const F := 1.06
	const COAT := "white_coat"
	const TILE := "3a424c"
	const FRAME := "4f3a2e"
	piece(Vector3(13.6,1.70,F-.10),Vector3(11.4,3.62,.14),"8d877a")
	for x: float in [7.9,19.3]:
		piece(Vector3(x,1.70,F-.42),Vector3(.10,3.62,.86),COAT)
	# 찻집 7.95~10.7
	piece(Vector3(9.32,1.42,F),Vector3(2.75,2.62,.05),"2a2521")
	for i in 3:
		var x := 8.42+.91*i
		piece(Vector3(x,1.36,F+.05),Vector3(.80,2.36,.03),GLASS)
		for side: float in [-.44,.44]:
			piece(Vector3(x+side,1.36,F+.07),Vector3(.05,2.46,.06),"b9bab5")
		piece(Vector3(x,2.05,F+.08),Vector3(.86,.045,.05),"b9bab5")
		piece(Vector3(x,.17,F+.08),Vector3(.86,.10,.05),"b9bab5")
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
	# 내린 셔터 10.8~12.7
	piece(Vector3(10.78,1.70,F+.03),Vector3(.22,3.50,.20),COAT)
	piece(Vector3(11.78,1.42,F),Vector3(1.80,2.78,.05),"slat_cfcdc6")
	piece(Vector3(11.78,2.95,F+.08),Vector3(1.86,.30,.26),"b9b6ad")
	piece(Vector3(12.78,1.70,F+.03),Vector3(.22,3.50,.20),COAT)
	# 양재점 회벽 12.9~19.3
	piece(Vector3(16.1,2.16,F),Vector3(6.42,2.62,.10),COAT)
	piece(Vector3(16.1,.42,F+.02),Vector3(6.42,.86,.12),TILE)
	for row in 5:
		piece(Vector3(16.1,.16+.16*row,F+.083),Vector3(6.42,.008,.004),"23282e")
	for k in 21:
		piece(Vector3(13.05+.305*k,.42,F+.083),Vector3(.007,.84,.004),"23282e")
	piece(Vector3(16.1,.87,F+.05),Vector3(6.42,.05,.14),"2b3037")
	piece(Vector3(15.0,1.84,F+.06),Vector3(2.36,1.86,.07),FRAME)
	piece(Vector3(15.0,2.50,F+.09),Vector3(2.18,.42,.03),"1f2423")
	for side: float in [-1.,1.]:
		piece(Vector3(15.0+side*.55,1.60,F+.09),Vector3(1.04,1.22,.03),"62734a")
		piece(Vector3(15.0+side*.55,1.04,F+.108),Vector3(1.04,.14,.008),"d8d2c0")
	piece(Vector3(15.0,2.25,F+.11),Vector3(2.26,.05,.05),FRAME)
	piece(Vector3(15.0,1.62,F+.11),Vector3(.05,1.26,.05),FRAME)
	for i in 5:
		piece(Vector3(16.52+.26*(i%2),1.25+.34*floorf(i/2.),F+.055),Vector3(.21,.28,.006),["e8e3d4","d7c9a4","c7d0cf","e9e4d8","b9705a"][i])
	# 처마 밑으로 내려온 어두운 인방. 뒤에 남은 옛 차양을 가린다.
	piece(Vector3(15.9,3.22,F+.22),Vector3(6.9,.60,.56),"453a33")
	piece(Vector3(15.9,2.90,F+.30),Vector3(6.94,.05,.70),"6b5a4e")
	# 알루미늄 문 두 짝
	piece(Vector3(18.05,1.18,F+.05),Vector3(1.62,2.38,.08),FRAME)
	for side: float in [-1.,1.]:
		piece(Vector3(18.05+side*.38,1.55,F+.10),Vector3(.60,1.30,.03),"39403f")
		piece(Vector3(18.05+side*.38,.50,F+.10),Vector3(.60,.62,.03),"5d4738")
		piece(Vector3(18.05+side*.09,1.10,F+.13),Vector3(.03,.30,.04),"b9bab5")
	piece(Vector3(18.05,.03,F+.20),Vector3(1.8,.10,.34),"8e8a80")
	# 세로 널 걸상과 빗물관, 벽에 붙은 실외기
	for i in 13:
		piece(Vector3(13.35+.155*i,.24,F+.40),Vector3(.145,.36,.03),["7c4632","8f5a3d","6b3c2c"][(i*5)%3])
	piece(Vector3(14.28,.45,F+.26),Vector3(2.08,.05,.36),"8a6a4e")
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
