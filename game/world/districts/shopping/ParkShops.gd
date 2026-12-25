extends "res://world/buildings/Shop.gd"
## 風待ち商店의 물건. 왼쪽 벽 모서리가 원점, 길 쪽이 +Z, 바닥은 y -.45다. 집은 west/ParkRow.gd가 짓는다.
const WALNUT := "593829"
const BOARD := "966448"
const IVORY := "faeac0"
const RED := "ab3e2f"
const BLUE := "275465"
const RIM := "97978a"
var tubes := {}

func part_material(tint: String) -> Material:
	if tint in [BOARD,WALNUT]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [IVORY,"ffbc56","638980"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .34
	if tint in [RIM,"638980"]:
		mat.roughness = .29
	return mat

## 녹슨 함석집 1층의 과자 가게. 왼쪽 진열장, 가운데 미닫이, 오른쪽 빙수 매대. 폭 4.4 m.
func stall(wood: Texture2D) -> void:
	timber = wood
	name = "CandyStall"
	load_type()
	const MINT := "6f8f7c"
	const PALE := "9db3a2"
	piece(Vector3(2.2,1.0,.03),Vector3(4.44,2.85,.06),"33302a")
	rack(.86,1)
	counter(3.52)
	for x: float in [.86,3.52]:
		piece(Vector3(x,.055,.27),Vector3(1.66,1.05,.44),MINT)
		for k in 9:
			piece(Vector3(x-.72+.18*k,.055,.496),Vector3(.014,.98,.012),"4d6757")
		piece(Vector3(x,.589,.34),Vector3(1.72,.07,.54),BOARD)
		piece(Vector3(x,2.06,.28),Vector3(1.66,.11,.36),PALE)
	for x: float in [.04,1.72,2.66,4.38]:
		piece(Vector3(x,.98,.40),Vector3(.085,2.86,.20),MINT)
	# 풀빛 칠을 한 유리 미닫이 두 짝
	for k in 2:
		var x := 1.96+.46*k
		piece(Vector3(x,.76,.20+.05*k),Vector3(.47,2.40,.045),PALE)
		for y: float in [.98,1.60]:
			piece(Vector3(x,y,.226+.05*k),Vector3(.36,.54,.012),"2f3b3a")
		piece(Vector3(x,.12,.226+.05*k),Vector3(.36,.86,.012),MINT)
	for k in 5:  # 문에 붙인 손글씨 쪽지
		piece(Vector3(1.86+.17*k,1.05+.27*(k*2%3),.288),Vector3(.11,.16,.004),[PAPER,IVORY,"d7cfb4"][k%3],Basis(Vector3.BACK,.05*sin(k*5.)))
	ice_flag()
	finish_parts()
	finish_tubes(tubes,16)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 73.

func rack(x: float,bay: int) -> void:
	var colors := [RED,"d58b30","638980","c05e45",PAPER,"51718b"]
	for j in 3:
		var shelf := .644+j*.443
		piece(Vector3(x,shelf,.299),Vector3(1.56,.049,.33),BOARD)
		piece(Vector3(x,shelf,.47),Vector3(1.56,.036,.019),WALNUT)
		for i in 8:
			var at := Vector3(x+(i-3.5)*.185,shelf+.024,.307)
			var tint: String = colors[((i>>1)+3*j+bay)%6]
			if j==1 and bay==1:
				# 라무네 병. 가운데를 잘록하게 좁히고 종이 띠를 감는다.
				for row in [[.084,.049,.168],[.18,.031,.033],[.213,.041,.046],[.255,.022,.049]]:
					tube(tubes,at+Vector3.UP*float(row[0]),row[1],row[2],"638980")
				tube(tubes,at+Vector3.UP*.075,.051,.081,IVORY)
				tube(tubes,at+Vector3.UP*.286,.03,.024,BLUE)
			elif j==0:
				tube(tubes,at+Vector3.UP*.136,.079,.265,tint)
				tube(tubes,at+Vector3.UP*.28,.083,.033,RED)
				piece(at+Vector3(0,.14,.079),Vector3(.11,.078,.007),PAPER)
				piece(at+Vector3(0,.145,.084),Vector3(.061,.028,.005),RED if i%2 else BLUE)
				tube(tubes,at+Vector3.UP*.307,.029,.025,RED)
			else:
				var h := .213+.038*((i+bay)%3)
				piece(at+Vector3.UP*h*.5,Vector3(.155,h,.122),tint)
				piece(at+Vector3(0,.137,.063),Vector3(.142,.066,.006),IVORY)
				piece(at+Vector3(0,h-.022,.063),Vector3(.15,.012,.006),RED)
		var tag := Vector3(x+.273*(1-2*((j+bay)%2)),shelf+.034,.479)
		piece(tag,Vector3(.228,.097,.019),BLUE)
		letter(["五十円","八十円","百円"][j],tag+Vector3.BACK*.013,.059,IVORY,0.,8.)
	piece(Vector3(x,1.31,.506),Vector3(.034,1.41,.036),RIM)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.55,1.4)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.47,.68,.71,.115)
	glass.roughness = .17
	quad.material = glass
	pane.mesh = quad
	pane.position = Vector3(x,1.33,.504)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)

func counter(x: float) -> void:
	for i in 4:
		var row := Vector3(x-.566+i*.206,1.69,.163)
		piece(row,Vector3(.173,.62,.016),IVORY)
		letter(["い\nち\nご","レ\nモ\nン","み\nぞ\nれ","抹\n茶"][i],row+Vector3(0,.051,.013),.102,RED if i==0 else INK)
		# 메뉴 순서대로 놓은 시럽병. 눌러 쓰는 꼭지는 매대 앞으로 향한다.
		var jar := Vector3(row.x,.629,.274)
		var syrup: String = ["af2525","ffbc56","96b9c6","526737"][i]
		tube(tubes,jar+Vector3.UP*.141,.072,.282,syrup)
		tube(tubes,jar+Vector3.UP*.279,.062,.047,syrup)
		tube(tubes,jar+Vector3.UP*.314,.033,.041,INK)
		tube(tubes,jar+Vector3.UP*.354,.011,.058,RIM)
		piece(jar+Vector3(0,.388,.037),Vector3(.036,.019,.116),PAPER)
		piece(jar+Vector3(0,.373,.088),Vector3(.031,.032,.018),PAPER)
		piece(jar+Vector3(0,.133,.071),Vector3(.095,.092,.009),PAPER)
		piece(jar+Vector3(0,.133,.077),Vector3(.043,.043,.008),syrup,Basis(Vector3.BACK,PI*.25))
	for i in 6:
		var cup := Vector3(x+.127,.682+i*.024,.456)
		tube(tubes,cup,.057,.106,PAPER)
		tube(tubes,cup+Vector3.UP*.047,.062,.014,BLUE)
	# 손으로 돌리는 옛 빙삭기. 받침 위에 그릇, 뒤에는 주철 바퀴.
	var base := Vector3(x+.445,.659,.35)
	piece(base,Vector3(.416,.066,.31),BLUE)
	for side: float in [-1,1]:
		piece(base+Vector3.RIGHT*.17*side+Vector3.UP*.34,Vector3(.035,.68,.049),BLUE)
	for h: float in [.318,.664]:
		tube(tubes,base+Vector3.UP*h,.191,.038,BLUE)
	tube(tubes,base+Vector3.UP*.111,.096,.13,IVORY)
	tube(tubes,base+Vector3.UP*.487,.022,.32,RIM)
	tube(tubes,base+Vector3.UP*.398,.137,.046,RIM)
	var hub := base+Vector3(.224,.611,0)
	tube(tubes,hub,.039,.179,RIM,PI*.5)
	for i in 24:
		var arm := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/24.)
		var tip := hub+arm*.181
		span(tip,hub+arm.rotated(Vector3.RIGHT,TAU/24.)*.181,.019,.019,BLUE)
		if i%4==0:
			piece((hub+tip)*.5,Vector3(.014,.181,.014),BLUE,Basis(Vector3.RIGHT,i*TAU/24.))
	tube(tubes,hub+Vector3(.052,.166,0),.02,.11,BOARD,PI*.5)

func ice_flag() -> void:
	tube(tubes,Vector3(.64,2.262,.874),.016,.691,WALNUT,PI/2.)
	for x: float in [.37,.91]:
		span(Vector3(x,2.26,.874),Vector3(x,2.44,.69),.016,.016,RIM)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/IceFlag.gdshader")
	var panel := PlaneMesh.new()
	panel.orientation = PlaneMesh.FACE_Z
	panel.size = Vector2(.56,.74)
	panel.subdivide_width = 20
	panel.subdivide_depth = 20
	panel.material = fabric
	var flag := MeshInstance3D.new()
	flag.mesh = panel
	flag.position = Vector3(.64,1.89,.874)
	add_child(flag)
	letter("氷",Vector3(.64,1.999,.88),.371,RED)
