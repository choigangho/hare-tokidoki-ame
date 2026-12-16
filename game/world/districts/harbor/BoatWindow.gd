extends "res://world/buildings/Shop.gd"
## B2253 비탈 아래 진열창. 길 건너에서 내려다보면 두 선반의 배가 겹치지 않는다.
const ROOT := Vector3(5.57,19.65,-74.11)
const ALONG := Vector3(5.59,0,-8.16)/sqrt(5.59*5.59+8.16*8.16)
const OUT := Vector3(-ALONG.z,0,ALONG.x)
const FRAME := Basis(ALONG,Vector3.UP,OUT)
const AREA := Rect2(3.6,-82.6,9.89,11.1)
const WOOD := "80553e"
const SEA := "34585b"
const SKY := "8da8a3"
const OXIDE := "a64c36"
const BRASS := "bd9553"
const START := 1.038
const RUN := .264
const RISE := .142
const LEFT := 6.14
const RIGHT := 7.34

static func local_at(flat: Vector2) -> Vector2:
	var d := Vector3(flat.x,ROOT.y,flat.y)-ROOT
	return Vector2(d.dot(ALONG),d.dot(OUT))

static func floor_at(flat: Vector2,ground: float) -> float:
	var p := local_at(flat)
	# 철책과 창살 사이의 좁은 보도는 흙 경계의 아래쪽 표본이 섞이지 않게 한다.
	if p.x>=-.52 and p.x<3.23 and p.y>=.59 and p.y<=.96:
		return ROOT.y
	if p.x>=LEFT and p.x<=RIGHT and p.y>=START and p.y<START+3.*RUN:
		return ROOT.y+RISE*(1.+floorf((p.y-START)/RUN))
	if p.x>=5.23 and p.x<=9.61 and p.y>=.51 and p.y<1.04:
		return ROOT.y
	return ground

static func blocked(flat: Vector2) -> bool:
	var p := local_at(flat)
	if p.x>=3.23 and p.x<4.71 and p.y<.67 and p.y>=0.:
		return true
	if p.distance_squared_to(Vector2(4.86,.73))<.33*.33:
		return true
	if p.x>=5.18 and p.x<9.83 and p.y<.512 and p.y>-.12:
		return true
	# 차도와 단 아래에서 계단 옆으로 들어가지 않게 한다.
	if p.y>START+.032 and p.y<1.88:
		return absf(p.x-LEFT)<.15 or absf(p.x-RIGHT)<.15
	return false

func part_material(tint: String) -> Material:
	if tint==WOOD and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(hill: Node3D,wood: Texture2D) -> void:
	timber = wood
	transform = Transform3D(FRAME,ROOT)
	load_type()
	for i in 3:
		var h := RISE*(i+1)
		var p := Vector3((LEFT+RIGHT)*.5,h,START+RUN*(i+.5))
		hill.piece(transform*(p-Vector3.UP*(h+.235)*.5),Vector3(RIGHT-LEFT,h+.235,RUN+.002),"938e80",FRAME)
		for j in 2:
			piece(p+Vector3(0,.001,-.106+.019*j),Vector3(1.096,.004,.008),INK)
	for side: float in [LEFT,RIGHT]:
		# 옆면은 수직으로 끝내고, 손잡이와 같은 기울기의 갓돌만 위에 올린다.
		for i in 3:
			var h := RISE*(i+1)
			var p := Vector3(side,(h-.234)*.5,START+RUN*(i+.5))
			hill.piece(transform*p,Vector3(.093,h+.234,RUN+.006),"938e80",FRAME)
		hill.span(transform*Vector3(side,.167,START),transform*Vector3(side,.627,1.893),.112,.092,"9d9586")
	var a_post := Vector3(RIGHT,.216,1.13)
	var b_post := Vector3(RIGHT,.571,1.79)
	for base: Vector3 in [a_post,b_post]:
		piece(base+Vector3.UP*.385,Vector3(.034,.79,.034),SEA)
		piece(base+Vector3.UP*.073,Vector3(.073,.054,.073),SEA)
	span(a_post+Vector3(0,.742,-.081),b_post+Vector3(0,.837,.095),.049,.045,WOOD)
	# 도로 윗면과 거의 같은 경사로 가장자리를 마감한다.
	for pair: Vector2 in [Vector2(4.24,LEFT),Vector2(RIGHT,9.93)]:
		var a := Vector3(pair.x,.135*pair.x-.414,1.36+.062*pair.x)
		var b := Vector3(pair.y,.135*pair.y-.414,1.36+.062*pair.y)
		hill.span(transform*a,transform*b,.152,.109,"9d9586")
		# 도로 쪽 모서리에서 지면까지 덮는다. 양 끝의 단면은 경사와 무관하게 수직이다.
		var depth := 1.26 if pair.x==RIGHT else .68
		var along := (b-a)/(pair.y-pair.x)
		var axes := Basis(along,Vector3.UP,Vector3(-along.z,0,1.).normalized())
		var center := (a+b)*.5-Vector3.UP*(depth*.5+.027)
		hill.piece(transform*center,Vector3(pair.y-pair.x,depth,.143),"938e80",FRAME*axes)
	hill.piece(transform*Vector3(9.865,.29,1.918),Vector3(.199,1.32,.349),"938e80",FRAME)
	indigo_door(hill)
	# 도로 아래 기초와 이웃집 기단의 사선 틈을 닫는 낮은 받침돌.
	hill.piece(transform*Vector3(9.564,-.141,1.813),Vector3(.748,.601,.322),"938e80",FRAME)
	casework()
	ferry(Vector3(6.15,1.13,.222),1.,OXIDE)
	ferry(Vector3(7.49,1.13,.222),.71,SEA)
	sailboat(Vector3(6.35,1.81,.222),.93)
	sailboat(Vector3(7.61,1.81,.222),.67)
	finish_parts()

func casework() -> void:
	piece(Vector3(7.41,1.538,.058),Vector3(4.38,2.354,.062),SEA)
	piece(Vector3(6.735,1.693,.105),Vector3(2.858,1.655,.022),SKY)
	for y: float in [1.19,2.029]:
		coast(y)
		piece(Vector3(6.735,y-.148,.129),Vector3(2.85,.296,.009),"638d90")
	for x: float in [5.27,8.204,9.58]:
		piece(Vector3(x,1.586,.177),Vector3(.105,2.299,.28),WOOD)
	for h: float in [.872,1.742,2.555]:
		piece(Vector3(6.741,h,.183),Vector3(2.963,.06,.267),WOOD)
	for i in 23:
		piece(Vector3(5.392+i*.122,.657,.265),Vector3(.113,.38,.051),WOOD)
	piece(Vector3(7.018,1.709,.307),Vector3(.022,1.647,.034),INK)
	piece(Vector3(7.414,2.755,.173),Vector3(4.511,.328,.352),SEA)
	letter("船 の 模 型　　汐 見 堂",Vector3(7.413,2.756,.354),.178,PAPER)
	# 계단보다 위쪽에 닫힌 미닫이문과 문지방을 둔다.
	piece(Vector3(8.882,1.488,.163),Vector3(1.247,2.146,.061),WOOD)
	piece(Vector3(8.882,1.758,.201),Vector3(1.106,1.45,.023),"607b7c")
	for j in 9:
		piece(Vector3(8.394+j*.122,1.757,.224),Vector3(.026,1.481,.032),WOOD)
	piece(Vector3(8.882,.996,.224),Vector3(1.135,.057,.045),WOOD)
	piece(Vector3(8.435,1.37,.255),Vector3(.035,.318,.056),BRASS)
	piece(Vector3(8.882,.207,.182),Vector3(1.315,.422,.399),INK)
	piece(Vector3(8.882,.105,.379),Vector3(1.315,.232,.243),"938e80")
	var pane := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.842,1.654)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.52,.70,.76,.139)
	mat.roughness = .18
	mesh.material = mat
	pane.mesh = mesh
	pane.position = Vector3(6.737,1.708,.305)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)

# 선반 뒤 색지에 겹친 섬의 능선. 두 수평선은 배의 크기에 맞춰 그린다.
func coast(y: float) -> void:
	var shape := ImmediateMesh.new()
	for layer in 2:
		shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,part_material("749698" if layer==0 else "527877"))
		for j in 65:
			var x := j*2.846/64.
			var t := x+layer*.52+y*3.
			var h := .068+.055*cos(t*5.)+.013*sin(t*12.)+.005*cos(t*44.)-.044*layer
			var z := .119+.004*layer
			shape.surface_set_normal(Vector3.BACK)
			shape.surface_add_vertex(Vector3(5.312+x,y-.013,z))
			shape.surface_add_vertex(Vector3(5.312+x,y+maxf(-.008,h),z))
		shape.surface_end()
	var cutout := MeshInstance3D.new()
	cutout.mesh = shape
	cutout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cutout)

func hull(p: Vector3,s: float,tint: String) -> void:
	piece(p,Vector3(1.,.113,.145)*s,tint)
	for side: float in [-1.,1.]:
		span(p+Vector3(side*.45,0,0)*s,p+Vector3(side*.59,.088,0)*s,.135*s,.082*s,tint)
	piece(p+Vector3.UP*.087*s,Vector3(1.162,.047,.15)*s,PAPER)

func ferry(at: Vector3,s: float,tint: String) -> void:
	var p := at-Vector3.UP*(.195-.08*s)
	for side: float in [-1.,1.]:
		piece(Vector3(at.x+side*.286*s,.948,at.z),Vector3(.055,.043,.117)*Vector3(s,1.,s),WOOD)
	hull(p,s,tint)
	piece(p+Vector3.UP*.18*s,Vector3(.834,.156,.142)*s,PAPER)
	for j in 9:
		piece(p+Vector3(-.35+j*.086,.191,.074)*s,Vector3(.061,.06,.009)*s,SEA)
	piece(p+Vector3.UP*.271*s,Vector3(.927,.034,.177)*s,tint)
	piece(p+Vector3(.233,.333,0)*s,Vector3(.237,.09,.113)*s,PAPER)
	for i in 3:
		piece(p+Vector3(.165+.068*i,.336,.058)*s,Vector3(.056,.045,.011)*s,INK)
	piece(p+Vector3(-.207,.356,0)*s,Vector3(.116,.145,.11)*s,INK,Basis(Vector3.BACK,.17))
	piece(p+Vector3(-.214,.389,.056)*s,Vector3(.118,.043,.01)*s,OXIDE,Basis(Vector3.BACK,.17))
	piece(p+Vector3(.05,.415,0)*s,Vector3(.011,.27,.011)*s,INK)
	piece(p+Vector3(.118,.51,0)*s,Vector3(.128,.057,.019)*s,OXIDE)
	# 2층 갑판 난간과 선수 쪽 작은 창.
	piece(p+Vector3(-.118,.346,.069)*s,Vector3(.638,.009,.01)*s,PAPER)
	for j in 8:
		piece(p+Vector3(-.431+.089*j,.311,.069)*s,Vector3(.009,.072,.009)*s,PAPER)
	for j in 5:
		piece(p+Vector3(.044+.075*j,.018,.074)*s,Vector3(.031,.022,.006)*s,INK)
	piece(Vector3(at.x,.919,at.z),Vector3(1.04*s,.039,.161),BRASS)

func sailboat(at: Vector3,s: float) -> void:
	var p := at+Vector3.UP*(.056*s-.019)
	hull(p,s,INK)
	piece(Vector3(p.x,1.783,p.z),Vector3(1.06*s,.026,.146),BRASS)
	for side: float in [-1.,1.]:
		span(p+Vector3(0,.68,0)*s,p+Vector3(.562*side,.109,0)*s,.006,.006,WOOD)
	piece(p+Vector3.UP*.146*s,Vector3(1.005,.012,.012)*s,WOOD)
	piece(p+Vector3.UP*.373*s,Vector3(.02,.64,.021)*s,WOOD)
	for side: float in [-1.,1.]:
		var sail := ImmediateMesh.new()
		sail.surface_begin(Mesh.PRIMITIVE_TRIANGLES,part_material(PAPER if side<0 else OXIDE))
		var foot := Vector3(.028*side,.154,0)*s
		var peak := Vector3(.028*side,.65 if side<0 else .538,0)*s
		var tip := Vector3(.474*side,.154,0)*s
		sail.surface_set_normal(Vector3.BACK)
		sail.surface_add_vertex(foot)
		sail.surface_add_vertex(peak if side>0 else tip)
		sail.surface_add_vertex(tip if side>0 else peak)
		sail.surface_end()
		var panel := MeshInstance3D.new()
		panel.mesh = sail
		panel.position = p
		add_child(panel)

# 남색 문가리개 뒤의 판벽에 미닫이 틀을 대고 비탈에서 올라서는 돌을 놓는다.
func indigo_door(hill: Node3D) -> void:
	var x := 3.985
	piece(Vector3(x,1.399,.052),Vector3(1.438,1.916,.022),INK)
	for side: float in [-1.,1.]:
		var at := Vector3(x+side*.344,1.16,.07)
		piece(at,Vector3(.662,1.335,.016),"756c58")
		for i in 8:
			piece(at+Vector3((i-3.5)*.082,0,.013),Vector3(.017,1.331,.01),WOOD)
		for y: float in [.531,.837,1.537,1.78]:
			piece(Vector3(at.x,y,.082),Vector3(.672,.044,.014),WOOD)
		piece(Vector3(x+side*.69,1.402,.064),Vector3(.048,1.872,.04),WOOD)
	piece(Vector3(x,1.157,.081),Vector3(.046,1.39,.021),WOOD)
	piece(Vector3(x+.553,1.262,.103),Vector3(.031,.199,.043),BRASS)
	for i in 3:
		var h := .106+.169*i
		var p := Vector3(x,(h-.195)*.5,.514-.196*i)
		hill.piece(transform*p,Vector3(1.379,h+.195,.202),"938e80",FRAME)
	piece(Vector3(x,.456,.086),Vector3(1.361,.034,.082),WOOD)
