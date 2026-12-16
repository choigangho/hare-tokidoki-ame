extends "res://world/buildings/Shop.gd"
## 철길 맞은편 벽돌집 B2537. 보도 쪽에서 문턱까지 세 번 올라선다.
const AT := Vector3(348.54,5.,-130.86)
const OUT := Vector3(-.42405,0,-.9056)
const RIGHT := Vector3(-.9056,0,.42405)
const EDGE := "2d5555"
const TRIM := "80533e"
const BRASS := "bc9460"
const RISER := .16
const DEPTH := .79
const RUN := .305

static func floor_at(p: Vector2,ground: float) -> float:
	var offset := Vector3(p.x,0,p.y)-AT
	var x := offset.dot(RIGHT)
	var d := offset.dot(OUT)
	if d<.32 or x<.13 or x>3.84:
		return ground
	if d<DEPTH:
		return AT.y-.021
	if x>1.91 and x<3.81 and d<DEPTH+2.*RUN:
		return AT.y-.021-RISER*(1+floor((d-DEPTH)/RUN))
	return ground

func build() -> PackedVector3Array:
	var pots := PackedVector3Array()
	transform = Transform3D(Basis(RIGHT,Vector3.UP,OUT),AT)
	load_type()
	piece(Vector3(2.,3.017,.126),Vector3(3.05,.47,.055),EDGE)
	letter("凪 の 理 髪 店",Vector3(2.,3.024,.162),.279,PAPER,0,70.)
	for y: float in [2.81,3.22]:
		piece(Vector3(2.,y,.155),Vector3(3.,.014,.012),BRASS)
	for i in range(3):
		var h := -.021-RISER*i
		var w := 3.87 if i==0 else 1.92
		var x := 2. if i==0 else 2.86
		var d := DEPTH if i==0 else DEPTH+i*RUN
		piece(Vector3(x,h-.34,d*.5),Vector3(w,.65,d),"68645b")
		var cols := 16 if i==0 else 8
		var rows := 3 if i==0 else 1
		var depth := d/rows if i==0 else RUN
		for col in range(cols):
			var u := x-w*.5+w*(col+.5)/cols
			for row in range(rows):
				var tint := "a59380" if (col*3+row)%5 else "988573"
				piece(Vector3(u,h-.016,d-depth*(row+.5)),Vector3(w/cols-.005,.032,depth-.005),tint)
			piece(Vector3(u,h-.089,d+.002),Vector3(w/cols-.005,.134,.012),"94806e")
		piece(Vector3(x,h-.012,d-.041),Vector3(w,.025,.086),"c5bda6")
	for x: float in [.3,1.15,2.,2.85,3.7]:
		piece(Vector3(x,1.139,.105),Vector3(.056,2.302,.098),EDGE)
	for y: float in [.065,.665,2.013,2.223]:
		piece(Vector3(2.,y,.105),Vector3(3.46,.058,.098),EDGE)
	# 아래쪽 젖빛 유리의 가로무늬와 미닫이문 손잡이.
	for i in range(4):
		var x := .727+.85*i
		piece(Vector3(x,.364,.094),Vector3(.775,.521,.038),"97aeab")
		for y: float in [.756,.834]:
			piece(Vector3(x,y,.126),Vector3(.78,.031,.021),PAPER)
		if i>=2:
			piece(Vector3(x+(.327 if i==2 else -.327),1.052,.162),Vector3(.021,.32,.062),BRASS)
	letter("理",Vector3(.726,1.55,.169),.283,PAPER,0,27.)
	letter("容",Vector3(1.576,1.55,.169),.283,PAPER,0,27.)
	letter("BARBER",Vector3(.726,1.215,.169),.116,PAPER,0,27.)
	piece(Vector3(2.45,1.55,.136),Vector3(.362,.185,.04),TRIM)
	letter("営業中",Vector3(2.45,1.55,.166),.085,PAPER,0,15.)
	var tubes: Dictionary = {}
	for y: float in [.998,1.984]:
		span(Vector3(.16,y,0),Vector3(.16,y,.439),.068,.066,EDGE)
		tube(tubes,Vector3(.16,y,.439),.144,.11,EDGE)
		tube(tubes,Vector3(.16,y,.439),.15,.024,BRASS)
	var light := MeshInstance3D.new()
	var shell := CylinderMesh.new()
	shell.top_radius = .125
	shell.bottom_radius = .125
	shell.height = .893
	shell.radial_segments = 20
	shell.rings = 1
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/Barber.gdshader")
	shell.material = glass
	light.mesh = shell
	light.position = Vector3(.16,1.49,.439)
	add_child(light)
	var hydrangea := preload("res://world/buildings/Border.gd").new().build(true)
	for j in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = hydrangea
		pot.position = Vector3(.53+j*.57,-.021,.441)
		pot.scale = Vector3.ONE*(.758+.19*j)
		pot.rotation.y = 1.7*j
		add_child(pot)
		pots.append(pot.global_position)
	piece(Vector3(1.576,1.087,.149),Vector3(.493,.582,.026),TRIM)
	piece(Vector3(1.576,1.087,.165),Vector3(.463,.551,.011),PAPER)
	letter("営業時間",Vector3(1.576,1.264,.175),.079,INK,0,12.)
	letter("9:00 – 18:00",Vector3(1.576,1.104,.175),.057,INK,0,12.)
	letter("月曜 定休",Vector3(1.576,.935,.175),.064,"a0442e",0,12.)
	finish_tubes(tubes)
	finish_parts()
	return pots
