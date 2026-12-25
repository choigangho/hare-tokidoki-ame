extends "res://world/buildings/Structure.gd"
## N152. B2377의 길 쪽 한 층. 현관은 남겨 두고 옆벽에 세로 널을 댄다.
const DARK := "483732"
const TRIM := "674535"
const SIDING := ["a47c55","9f7650","a98259","9b7450"]
var wood: Texture2D
var grain: Texture2D

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"old_wood":["483732","564e43","635751","474943","655446","765344"],
	"cement":["716c62"],
	"painted":["584640","624946","b6b4a7","ada494"],
	"pane":["66736a","4c5956","425354","2f3c3c"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint not in SIDING and tint!=TRIM:return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Patina.gdshader")
	mat.set_shader_parameter("grain",wood)
	mat.set_shader_parameter("noise_tex",grain)
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("surface_type",2)
	return mat

func build(hill: Node3D,timber: Texture2D) -> void:
	wood = timber
	grain = hill.aggregate
	position = Vector3(204.1261,0,-150.67618)
	rotation.y = .14789
	# 아래쪽은 축대 앞까지 벽을 내민다. 끝판을 집 쪽으로 접어 기초와 틈을 막는다.
	piece(Vector3(4.46,20.62,-.283),Vector3(6.9,3.93,.627),DARK)
	piece(Vector3(4.46,18.15,-.294),Vector3(6.91,1.57,.649),"716c62",Basis(Vector3(1.,-.15,0.),Vector3.UP,Vector3.BACK))
	for i in 43:
		var x := 1.1+.16*i
		var base := 19.43-.15*x
		var mid := (22.58+base)*.5
		piece(Vector3(x,mid,-.61),Vector3(.157,22.58-base,.037),SIDING[(i*17+floori(i/5.))%4])
		piece(Vector3(x-.077,mid,-.633),Vector3(.012,22.58-base,.015),TRIM)
	for x: float in [1.024,7.90]:
		piece(Vector3(x,20.45,-.31),Vector3(.054,4.26,.655),TRIM)
	for y: float in [19.47,20.03,22.56]:
		piece(Vector3(4.46,y,-.64),Vector3(6.91,.035,.043),TRIM)
	piece(Vector3(4.46,22.57,-.485),Vector3(7.12,.086,.992),"564e43",Basis(Vector3.RIGHT,-.15))
	for i in 42:
		piece(Vector3(1.02+i*.168,22.623,-.485),Vector3(.026,.028,.995),"635751",Basis(Vector3.RIGHT,-.15))
	sash(2.37,1.9,20.58,false)
	sash(5.09,2.21,20.47,true)
	var pipes := {}
	tube(pipes,Vector3(1.23,21.02,-.743),.052,3.46,"ada494")
	for y: float in [19.69,21.64,22.55]:
		tube(pipes,Vector3(1.23,y,-.743),.063,.061,"70645b")
	tube(pipes,Vector3(1.23,22.797,-.743),.072,.061,"70645b")
	# 반투명 창 뒤의 작은 환기구
	piece(Vector3(1.96,20.382,-.741),Vector3(.483,.357,.044),"afa392")
	tube(pipes,Vector3(1.96,20.382,-.77),.145,.024,DARK,0.,PI*.5)
	for j in 7:
		piece(Vector3(1.96,20.27+.037*j,-.79),Vector3(.296,.013,.016),"92877b")
	ledge(hill,pipes)
	east_side(hill)
	finish_tubes(pipes)
	finish_parts()

func sash(x: float,width: float,y: float,shade: bool) -> void:
	piece(Vector3(x,y,-0.668),Vector3(width+.1,1.19,.078),DARK)
	for side: float in [-1.,1.]:
		var at := x+side*width*.25
		piece(Vector3(at,y,-0.712),Vector3(width*.5-.053,1.055,.025),"4c5956" if side>0 else "66736a")
		piece(Vector3(at,y-.123,-0.738),Vector3(width*.5,.029,.03),TRIM)
		if shade and side>0:
			for i in 16:
				piece(Vector3(at,y-.49+.065*i,-0.761),Vector3(width*.5,.059,.039),"765344")
	for h: float in [-.57,.56]:
		piece(Vector3(x,y+h,-0.735),Vector3(width+.18,.061,.12),TRIM)
	piece(Vector3(x,y+.69,-0.848),Vector3(width+.36,.05,.49),"474943",Basis(Vector3.RIGHT,-.16))
	piece(Vector3(x,y+.643,-1.083),Vector3(width+.37,.073,.039),"655446")

# 길을 따라 내려가는 녹슨 난간과 창 밑 실외기. 첫 지주는 현관 바깥에 둔다.
func ledge(hill: Node3D,pipes: Dictionary) -> void:
	var edge := PackedVector3Array()
	var axis := Vector3(1.,-.195,0.)
	for i in 6:
		var pt := Vector3(1.53,19.31,-1.043)+axis*1.12*i
		edge.append(transform*pt)
		tube(pipes,pt+Vector3.UP*.394,.023,.962,DARK)
		for y: float in [.12,.49,.84]:
			tube(pipes,pt+Vector3.UP*y,.033,.042,"887064")
			if i<5:span(pt+Vector3.UP*y,pt+axis*1.12+Vector3.UP*y,.036,.035,DARK)
	edge.append(transform*Vector3(7.84,18.12,-.635))
	edge.append(transform*Vector3(7.91,18.12,0.))
	hill.wall_boundary(edge)
	for i in 35:
		var center := Vector3(1.61,19.31,-.963)+axis*.16*i
		piece(center+Vector3.UP*.08,Vector3(.157,.32,.034),"584640" if i%3 else "624946")
	var unit := Vector3(5.33,19.21,-.832)
	piece(unit,Vector3(.822,.642,.37),"b6b4a7")
	piece(unit+Vector3(-.078,0,-.193),Vector3(.53,.505,.023),"504f4b")
	for i in 15:
		piece(unit+Vector3(-.078,i*.034-.24,-.214),Vector3(.54,.016,.029),"a59f90")
	for dx: float in [-.299,.299]:
		piece(unit+Vector3(dx,-.343,0),Vector3(.052,.065,.52),TRIM)

# N155. 골목을 돌아 보이는 두 번째 벽. 아랫집의 격자와 구분하고 위층만 길 쪽으로 내민다.
func east_side(hill: Node3D) -> void:
	var face := transform.affine_inverse()*preload("res://world/districts/west/SchoolLaneBank.gd").house_frame()
	var wall := HareStructure.new()
	add_child(wall)
	wall.transform = face
	wall.piece(Vector3(7.44,2.12,.309),Vector3(4.96,2.61,.107),TRIM)
	wall.piece(Vector3(7.44,3.73,.542),Vector3(4.96,1.07,.213),DARK)
	wall.piece(Vector3(7.93,1.292,.426),Vector3(3.88,.246,.105),"80776a",Basis(Vector3(1.,.064,0),Vector3.UP,Vector3.BACK))
	for i in 31:
		var x := 5.04+i*.16
		piece(face*Vector3(x,2.23,.374),Vector3(.156,2.32,.044),SIDING[(i*7)%4],face.basis)
		piece(face*Vector3(x,3.73,.688),Vector3(.157,1.096,.059),SIDING[(i*9+floori(i/3.))%4],face.basis)
	wall.piece(Vector3(7.44,3.2,.49),Vector3(5.04,.094,.628),DARK)
	wall.piece(Vector3(7.44,3.88,.724),Vector3(4.97,.024,.021),TRIM)
	for x: float in [4.98,9.9]:
		wall.piece(Vector3(x,3.74,.452),Vector3(.075,1.09,.544),TRIM)
	wall.piece(Vector3(5.49,2.12,.413),Vector3(.92,2.05,.057),DARK)
	wall.piece(Vector3(5.49,1.52,.449),Vector3(.824,.741,.033),"815f46")
	wall.piece(Vector3(5.49,2.454,.449),Vector3(.824,1.039,.032),"2f3c3c")
	for i in 8:
		wall.piece(Vector3(5.13+.1*i,2.454,.491),Vector3(.026,1.04,.038),TRIM)
	wall.piece(Vector3(7.69,2.45,.411),Vector3(1.86,1.27,.069),DARK)
	for x: float in [7.25,8.13]:
		wall.piece(Vector3(x,2.45,.453),Vector3(.832,1.168,.03),"425354")
	# 창 앞 대발은 바람에 조금 휘어 있다.
	for i in 29:
		wall.piece(Vector3(7.19,3.155-.033*i,.558+.011*sin(i*.41)),Vector3(1.14,.03,.022),
			"a78452" if i%3 else "916b44")
	for dx: float in [-.48,-.18,.18,.48]:
		wall.piece(Vector3(7.19+dx,2.697,.585),Vector3(.009,.98,.012),TRIM)
	wall.piece(Vector3(8.18,3.544,.886),Vector3(.786,.558,.346),"bab9ab")
	wall.piece(Vector3(8.12,3.544,1.066),Vector3(.514,.439,.017),"535752")
	for i in 13:
		wall.piece(Vector3(8.12,3.34+i*.034,1.08),Vector3(.525,.014,.026),"aaa99d")
	for x: float in [7.89,8.47]:
		wall.piece(Vector3(x,3.241,.891),Vector3(.043,.058,.456),"72706a")
	for x: float in [5.01,5.99,6.7,8.68,9.84]:
		wall.piece(Vector3(x,2.19,.427),Vector3(.055,1.97,.047),TRIM)
	wall.piece(Vector3(5.49,2.72,.514),Vector3(.898,.039,.04),TRIM)
	wall.piece(Vector3(5.83,1.86,.517),Vector3(.028,.2,.036),"ad9871")
	wall.piece(Vector3(7.69,1.805,.481),Vector3(1.92,.073,.247),DARK)
	var pipes := {}
	wall.tube(pipes,Vector3(8.89,2.84,.56),.041,3.28,"bcb5aa")
	wall.tube(pipes,Vector3(8.89,2.12,.632),.096,.131,"918e81",0.,PI*.5)
	wall.tube(pipes,Vector3(8.89,2.12,.701),.076,.017,"514d43",0.,PI*.5)
	wall.piece(Vector3(8.89,2.12,.716),Vector3(.093,.049,.016),"cbc6aa")
	for y: float in [1.54,2.79,3.49,4.14]:
		wall.tube(pipes,Vector3(8.89,y,.56),.052,.035,"716962")
		wall.piece(Vector3(8.89,y,.456),Vector3(.043,.047,.206),DARK)
	wall.finish_tubes(pipes)
	wall.finish_parts()
	var cycle := preload("res://world/districts/station/CycleYard.gd").new()
	wall.add_child(cycle)
	cycle.position = Vector3(7.47,1.24,.75)
	cycle.rotation.z = .063
	cycle.bicycles([Vector3.ZERO],[-PI*.5])
	cycle.finish_parts()
	var ends := PackedVector3Array()
	for x: float in [-.79,0.,.79]:
		ends.append(cycle.to_global(Vector3(x,0.,.02)))
	hill.wall_boundary(ends)
