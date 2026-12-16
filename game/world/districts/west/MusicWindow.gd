extends "res://world/buildings/Shop.gd"
## B2306. 공원 피아노 교실에서 서쪽 큰길을 따라오면 보이는 두 진열창.
const AREA := Rect2(36.9,-17.8,16.5,9.1)
const START := Vector3(48.95,3.266,-15.87)
const AXIS := Vector3(-.89740142,0,.44121502)
const FACE := Vector3(-.44121502,0,-.89740142)
const FRAME := Basis(AXIS,Vector3.UP,FACE)
const SIDE := Vector3(52.35,3.052,-8.79)
const ALONG := Vector3(-.432905,0,-.901439)
const OUT := Vector3(.901439,0,-.432905)
const WALNUT := "623e2c"
const BLUE := "264d50"
const BRASS := "cc9c56"
const BLACK := "282323"
const LACQUER := "462c26"
const CEMENT := "9d9686"
const PALETTE := ["b95e40","508687","deba71","7c4651","8eac99"]
const TREADS := [Rect2(.21,0,11.04,.94),Rect2(1.22,.94,10.03,.91),
	Rect2(1.22,1.85,10.03,.33),Rect2(2.58,2.18,7.44,.33),Rect2(11.25,.94,.34,1.24),
	Rect2(.88,.94,.34,.88),Rect2(.54,.94,.34,.74)]
const LEVELS := [0,0,1,2,1,1,2]
const RISE := .181
var pipes := {}
var concrete: Texture2D
var white_keys := 0
var black_keys := 0

static func local(at: Vector2) -> Vector2:
	var d := Vector3(at.x,0,at.y)-START
	return Vector2(d.dot(AXIS),d.dot(FACE))

static func height(at: Vector2,ground: float) -> float:
	var p := local(at)
	for i in TREADS.size():
		if TREADS[i].has_point(p):
			return START.y-LEVELS[i]*RISE
	return ground

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-SIDE
	if d.dot(ALONG)>.31 and d.dot(ALONG)<3.53 and absf(d.dot(OUT)-.335)<.393:
		return true
	var p := local(at)
	if p.x<.04 or p.x>11.36 or p.y<0.:
		return false
	if p.x>3.61 and p.x<5.23:
		return p.y<.51
	return p.y<1.068

func part_material(tint: String) -> Material:
	if tint==WALNUT:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CEMENT:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.41,1.41,1.41)
	elif tint==LACQUER or tint==BRASS:
		mat.roughness = .23
		mat.metallic = .42 if tint==BRASS else .08
	return mat

func build(wood: Texture2D,cement: Texture2D) -> void:
	transform = Transform3D(FRAME,START)
	timber = wood
	concrete = cement
	load_type()
	for i in TREADS.size():
		var slab: Rect2 = TREADS[i]
		var mid := slab.get_center()
		var y := -float(LEVELS[i])*RISE
		piece(Vector3(mid.x,y-.341,mid.y),Vector3(slab.size.x,.682,slab.size.y),CEMENT)
		if i>=4:
			for j in 3:
				var edge := slab.end.x-.043-j*.018 if i==4 else slab.position.x+.043+j*.018
				piece(Vector3(edge,y+.001,mid.y),Vector3(.008,.003,slab.size.y-.112),"706e66")
		elif i>0:
			for j in 3:
				piece(Vector3(mid.x,y+.001,slab.end.y-.042-.018*j),Vector3(slab.size.x-.078,.003,.008),"706e66")
	for x: float in [2.84,8.52]:
		piece(Vector3(x,2.704,.784),Vector3(5.24,.413,.204),BLUE)
		for h: float in [2.52,2.888]:
			piece(Vector3(x,h,.889),Vector3(5.208,.013,.009),BRASS)
	letter("夕 凪 楽 器 店",Vector3(2.84,2.704,.898),.321,PAPER)
	letter("弦 楽 器　・　楽 譜　・　調 律",Vector3(8.52,2.704,.898),.197,PAPER)
	cabinet(.26,3.47)
	cabinet(5.92,11.105)
	entrance()
	upright(Vector3(1.86,.381,.156))
	notice()
	blade()
	side_window()
	scores()
	var strings := preload("res://world/districts/west/Strings.gd").new()
	add_child(strings)
	strings.display()
	finish_tubes(pipes,16)
	finish_parts()
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 48. if node is Label3D else 65.
		node.visibility_range_end_margin = 4.

func cabinet(a: float,b: float) -> void:
	var x := (a+b)*.5
	var w := b-a
	piece(Vector3(x,1.37,.095),Vector3(w,2.23,.05),"473a31")
	piece(Vector3(x,.186,.413),Vector3(w,.372,.824),WALNUT)
	for h: float in [.343,2.396]:
		piece(Vector3(x,h,.438),Vector3(w+.058,.075,.856),WALNUT)
		piece(Vector3(x,h,.873),Vector3(w+.032,.014,.009),BRASS)
	for u: float in [a,b]:
		piece(Vector3(u,1.39,.446),Vector3(.069,2.2,.819),WALNUT)
	for j in 7:
		piece(Vector3(a+w*(j+.5)/7.,2.205,.795),Vector3(.028,.312,.066),WALNUT)
	piece(Vector3(x,2.045,.806),Vector3(w,.052,.082),WALNUT)
	piece(Vector3(x,2.328,.399),Vector3(w*.86,.06,.093),"f7dfaa")
	var count := 2 if w<4. else 3
	for i in count:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(a+w*(i+.5)/count,2.286,.753)
		lamp.rotation.x = -1.18
		lamp.spot_angle = 64.
		lamp.spot_range = 2.53
		lamp.light_color = Color("ffe1ab")
		lamp.light_energy = 2.42
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 15.
		lamp.distance_fade_length = 7.
		add_child(lamp)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w,1.979)
	pane.mesh = quad
	pane.position = Vector3(x,1.37,.819)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/StudioPane.gdshader")
	glass.set_shader_parameter("grain",concrete)
	pane.material_override = glass
	add_child(pane)

func entrance() -> void:
	piece(Vector3(4.437,1.232,.135),Vector3(1.894,2.466,.052),BLUE)
	for x: float in [3.523,4.436,5.349]:
		piece(Vector3(x,1.22,.209),Vector3(.081,2.443,.109),WALNUT)
	for h: float in [.054,.531,2.056,2.417]:
		piece(Vector3(4.436,h,.226),Vector3(1.889,.078,.085),WALNUT)
	for j in 12:
		piece(Vector3(3.611+j*.15,.295,.186),Vector3(.132,.414,.038),WALNUT)
	for x: float in [4.306,4.566]:
		piece(Vector3(x,1.129,.294),Vector3(.043,.374,.046),BRASS)
		for y: float in [.969,1.289]:
			piece(Vector3(x,y,.225),Vector3(.04,.036,.131),BRASS)
	piece(Vector3(4.902,1.583,.175),Vector3(.482,.196,.02),PAPER)
	letter("本日休業",Vector3(4.902,1.583,.19),.089,INK,0.,9.)
	for h: float in [.39,2.37]:
		piece(Vector3(5.64,h,.472),Vector3(.55,.043,.724),WALNUT)
	piece(Vector3(5.405,1.354,.458),Vector3(.07,2.26,.68),WALNUT)
	piece(Vector3(5.64,1.37,.762),Vector3(.53,2.38,.109),WALNUT)
	letter("ピ\nア\nノ\n教\n室",Vector3(5.64,1.416,.827),.214,PAPER,0.,30.)

func upright(base: Vector3) -> void:
	# A0부터 C8까지. 흰건반 52개 사이에 검은건반 36개를 올린다.
	piece(base+Vector3(0,.621,.167),Vector3(1.506,1.219,.318),LACQUER)
	piece(base+Vector3(0,1.234,.178),Vector3(1.566,.047,.371),BLACK)
	piece(base+Vector3(0,.956,.341),Vector3(1.391,.35,.061),BLACK)
	piece(base+Vector3(0,.672,.438),Vector3(1.514,.058,.397),LACQUER)
	piece(base+Vector3(0,.79,.382),Vector3(1.362,.013,.014),BRASS)
	for side: float in [-1.,1.]:
		var x := side*.706
		piece(base+Vector3(x,.335,.538),Vector3(.075,.659,.083),BLACK)
		piece(base+Vector3(x,.049,.333),Vector3(.115,.082,.607),LACQUER)
		piece(base+Vector3(x,.73,.493),Vector3(.113,.091,.284),LACQUER)
		piece(base+Vector3(x,.075,.538),Vector3(.084,.015,.092),BRASS)
	for i in 52:
		var x := (i-25.5)*.024
		piece(base+Vector3(x,.716,.506),Vector3(.023,.031,.223),PAPER)
		white_keys += 1
		if i<51 and i%7 in [0,2,3,5,6]:
			piece(base+Vector3(x+.012,.742,.467),Vector3(.013,.024,.139),BLACK)
			black_keys += 1
	for i in 3:
		piece(base+Vector3((i-1)*.064,.072,.4),Vector3(.032,.023,.171),BRASS,Basis(Vector3.RIGHT,.16))
	piece(base+Vector3(0,.833,.398),Vector3(.686,.023,.078),LACQUER)
	for side: float in [-1.,1.]:
		var page := base+Vector3(.111*side,.995,.39)
		piece(page,Vector3(.219,.289,.011),PAPER)
		for staff in 4:
			for j in 5:
				piece(page+Vector3(0,.093-staff*.061-j*.006,.007),Vector3(.178,.0018,.002),INK)
			for k in 8:
				var note := page+Vector3((k-3.5)*.021,.078-staff*.061+.014*sin(k*1.75+staff+side),.009)
				piece(note,Vector3(.007,.006,.002),INK)
				piece(note+Vector3(.003,.01,0),Vector3(.002,.021,.002),INK)

func scores() -> void:
	for i in 3:
		var y := .419+i*.455
		piece(Vector3(9.85,y,.414),Vector3(2.32,.045,.54),WALNUT)
		piece(Vector3(9.85,y+.043,.639),Vector3(2.32,.069,.029),BRASS)
		for j in 7:
			var p := Vector3(8.9+j*.311,y+.213,.558)
			var frame := Basis(Vector3.RIGHT,-.19)
			piece(p,Vector3(.269,.362,.039),PALETTE[(i*3+j)%5],frame)
			piece(p+frame*Vector3(0,.077,.024),Vector3(.211,.057,.01),PAPER,frame)
			for k in 5:
				piece(p+frame*Vector3(0,-.054+.011*k,.026),Vector3(.168,.003,.008),INK,frame)
			for k in 4:
				piece(p+frame*Vector3((k-1.5)*.04,-.031+.015*sin(k+j+i),.029),Vector3(.012,.012,.006),INK,frame)
	for x: float in [8.671,11.011]:
		piece(Vector3(x,1.067,.387),Vector3(.057,1.38,.522),WALNUT)

func notice() -> void:
	# 피아노 교실과 같은 이름을 쓴 작은 발표회 안내.
	var at := Vector3(.645,1.395,.145)
	piece(at,Vector3(.512,.724,.03),PAPER)
	piece(at+Vector3.UP*.058+Vector3.BACK*.018,Vector3(.465,.411,.008),"a85638")
	letter("夕凪",at+Vector3(0,.134,.029),.118,PAPER,0.,12.)
	letter("ピアノ発表会",at+Vector3(0,-.056,.029),.061,PAPER,0.,10.)
	for j in 9:
		piece(at+Vector3((j-4)*.043,-.243,.02),Vector3(.038,.112,.011),BLACK)
	for j in [0,1,3,4,5,7]:
		piece(at+Vector3((j-3.5)*.043,-.225,.029),Vector3(.024,.071,.011),PAPER)
	var stool := Vector3(2.99,.836,.414)
	piece(stool,Vector3(.547,.064,.347),"743627")
	for x: float in [-.218,.218]:
		for z: float in [-.114,.114]:
			piece(stool+Vector3(x,-.24,z),Vector3(.042,.439,.042),LACQUER)

func blade() -> void:
	# 차도 양쪽에서 읽히는 돌출 간판. 맨 아래에 한 옥타브를 새긴다.
	for h: float in [3.26,5.023]:
		piece(Vector3(.275,h,.604),Vector3(.064,.062,1.218),BLACK)
	var c := Vector3(.275,4.136,.895)
	piece(c,Vector3(.164,1.934,.727),BLUE)
	for side: float in [-1.,1.]:
		var at := c+Vector3.RIGHT*side*.088
		piece(at,Vector3(.019,1.853,.665),PAPER)
		letter("楽\n器\n店",at+Vector3(side*.014,.173,0),.293,BLUE,side*PI*.5,48.)
		for j in 7:
			piece(at+Vector3(.014*side,-.665,-side*(j-3)*.076),Vector3(.009,.311,.071),BLUE)
		for j in [0,1,3,4,5]:
			piece(at+Vector3(.021*side,-.596,-side*(j-2.5)*.076),Vector3(.011,.185,.042),PAPER)

func side_window() -> void:
	# 자전거 보관소 쪽 창. 계량기와 화분 사이를 피해 오전 햇빛을 가리는 나팔꽃을 기른다.
	var vines := HareGlory.new()
	add_child(vines)
	vines.global_transform = Transform3D(Basis(ALONG,Vector3.UP,OUT),SIDE)
	vines.leaves.rng.seed = 2306
	for i in 3:
		var x := .991+i*.924
		vines.piece(Vector3(x,.117,.328),Vector3(.887,.246,.363),"975440")
		vines.piece(Vector3(x,.222,.328),Vector3(.914,.056,.394),"bf8460")
		vines.piece(Vector3(x,.252,.328),Vector3(.837,.012,.335),vines.SOIL)
	for x: float in [.609,1.917,3.228]:
		vines.span(Vector3(x,.193,.476),Vector3(x,2.523,.256),.028,.029,vines.WOOD)
		vines.piece(Vector3(x,2.522,.129),Vector3(.041,.042,.301),vines.FRAME)
	for i in 7:
		vines.piece(Vector3(1.917,.377+i*.356,.46-i*.034),Vector3(2.731,.017,.016),vines.WOOD)
	for i in 12:
		var start := Vector3(.671+i*.225,.243,.464)
		vines.span(start,start+Vector3(0,2.287,-.211),.008,.008,PAPER)
		vines.climb(start,1.64+.597*sin(i*1.95)+.11*cos(i*.78),.094,i)
	vines.finish_vines()
	vines.finish_parts()
	for i in 2:
		var panel := HareGlory.new()
		add_child(panel)
		panel.global_transform = Transform3D(Basis(ALONG,Vector3.UP,OUT),SIDE+Vector3.UP*(.085+i*2.8))
		for j in 2:
			var x := 4.937+j*1.916
			panel.span(Vector3(x,1.937,.026),Vector3(x,2.624,.618),.038,.03,panel.FRAME)
		panel.piece(Vector3(5.895,2.665,.31),Vector3(2.08,.056,.692),BLUE,Basis(Vector3.RIGHT,.128))
		panel.piece(Vector3(5.895,2.568,.645),Vector3(2.083,.13,.03),BLUE)
		panel.finish_parts()
