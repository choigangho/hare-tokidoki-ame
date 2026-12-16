extends "res://world/buildings/Shop.gd"
## B2256의 위층 현관을 원점으로 잡는다. 길 끝이 +X, 비탈 쪽이 +Z.
const AT := Vector3(29.10903,34.08,-114.27598)
const OUT := Vector3(.58648086,0,-.80996311)
const ASH := "856042"
const DARK := "544335"
const FRAME := "464e4c"
const TIN := "657f7c"
const CLAY := "b56548"
var tubes := {}

func part_material(tint: String) -> Material:
	if timber and tint in [ASH,DARK]:
		return joinery(tint)
	return super.part_material(tint)

func build(boards: Texture2D) -> void:
	timber = boards
	transform = Transform3D(Basis(Vector3.UP.cross(OUT),Vector3.UP,OUT),AT)
	# 1층 지붕 끝에 달린 위층 문 뒤를 벽까지 잇고, 창은 뒤쪽 외벽에 고정한다.
	piece(Vector3(.432,1.65,-.377),Vector3(2.051,1.365,.695),DARK)
	for j in range(24):
		piece(Vector3(-.542+.085*j,1.655,-.024),Vector3(.082,1.296,.014),ASH)
	for j in range(8):
		piece(Vector3(1.46,1.655,-.073-.085*j),Vector3(.028,1.296,.081),ASH)
	for x: float in [-.57,1.437]:
		piece(Vector3(x,1.157,-.014),Vector3(.071,2.314,.052),DARK)
	piece(Vector3(.445,2.386,-.36),Vector3(2.11,.061,.703),TIN)
	for i in range(11):
		piece(Vector3(.497+i*.085,.514,-.019),Vector3(.082,1.028,.02),ASH)
	hood(.23,2.35,2.51,.65)
	# 초인종과 우편함 옆 외등
	piece(Vector3(.601,1.313,.007),Vector3(.105,.178,.083),FRAME)
	piece(Vector3(.601,1.281,.053),Vector3(.061,.046,.017),"d6cbb0")
	for i in range(4):
		piece(Vector3(.601,1.34+i*.011,.049),Vector3(.065,.004,.009),DARK)
	piece(Vector3(.827,1.981,.052),Vector3(.162,.232,.17),FRAME)
	piece(Vector3(.827,1.98,.142),Vector3(.132,.197,.119),"f5deb4")
	piece(Vector3(.827,2.104,.106),Vector3(.209,.04,.235),TIN)
	for i in range(3):
		piece(Vector3(.827,1.915+i*.064,.203),Vector3(.148,.009,.012),FRAME)
	# 계단 쪽에서 먼저 보이는 차양 끝 풍경.
	wind_bell(Vector3(-.783,1.995,.492))
	# 반 층 올라온 길과 눈높이가 맞닿아 있는 작은 창에는 젖빛 유리를 쓴다.
	for i in range(4):
		var x: float = [2.77,5.24,7.61,10.45][i]
		var pane := preload("res://world/buildings/AlleyWindow.gd").new()
		add_child(pane.build("B2256",0,0,i,Vector3(x,1.964,-.767+.002*x),Vector3.BACK))
	hood(4.,2.866,4.89,1.044,-.705)
	hood(7.61,2.866,2.024,.535,-.7)
	vines()
	# 빗물이 벽면을 타고 아래층으로 내려가는 선홈통
	var x_pipe := 8.922
	var low := Vector3(x_pipe,1.186,.085)
	var high := Vector3(x_pipe,1.63,-.578)
	var elbow := Vector3(x_pipe,3.044,-.578)
	tube(tubes,low-Vector3.UP*1.79,.047,3.58,TIN)
	tube(tubes,high.lerp(elbow,.5),.047,elbow.y-high.y,TIN)
	for ends: Array in [[low,high],[elbow,Vector3(x_pipe,3.294,-.105)]]:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		tube(tubes,a.lerp(b,.5),.046,a.distance_to(b)+.052,TIN,0.,atan2(b.z-a.z,b.y-a.y))
	for h: float in [-1.87,-.42,.76,1.18,1.64,2.24,3.035]:
		var z := low.z if h<1.5 else high.z
		tube(tubes,Vector3(x_pipe,h,z),.054,.067,FRAME)
		if not is_equal_approx(h,1.18):
			piece(Vector3(x_pipe,h,z-.087),Vector3(.04,.043,.169),FRAME)
	ledge()
	finish_parts()
	finish_tubes(tubes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 47.
		node.visibility_range_end_margin = 4.

func wind_bell(knot_at: Vector3) -> void:
	var chime := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(chime)
	chime.position = knot_at-chime.KNOT
	chime.bell()
	chime.finish_parts()
	chime.finish_tubes(chime.tubes)

func hood(x: float,h: float,w: float,d: float,back := -.035) -> void:
	var tilt := Basis(Vector3.RIGHT,.153)
	var at := Vector3(x,h,d*.5+back)
	piece(at,Vector3(w,.046,d+.024),TIN,tilt)
	piece(at+tilt*Vector3(0,-.046,d*.5),Vector3(w+.02,.071,.042),FRAME,tilt)
	var count := ceili(w/.43)
	for j in range(count+1):
		piece(at+tilt*Vector3(w*(float(j)/count-.5),.027,0),Vector3(.016,.02,d+.024),TIN,tilt)
		if j==0 or j==count or j*2==count:
			var side := (w*.5-.103)*(2.*j/count-1.)
			var foot := at+tilt*Vector3(side,-.054,-d*.5)
			var tip := foot+tilt*Vector3.BACK*d
			span(foot,tip,.053,.059,DARK)
			span(foot-Vector3.UP*.251,tip-tilt*Vector3.BACK*.082,.037,.043,ASH)
			piece(foot+Vector3(0,-.11,.011),Vector3(.065,.32,.064),DARK)

func vines() -> void:
	var vine := preload("res://world/nature/Glory.gd").new()
	add_child(vine)
	vine.leaves.rng.seed = 2256
	vine.position.z = -.07
	for i in range(2):
		var x := 4.73+1.02*i
		vine.shelf(x,.684,1.016)
		piece(Vector3(x,.835,.179),Vector3(.967,.247,.31),CLAY)
		piece(Vector3(x,.949,.179),Vector3(.998,.045,.339),"d79c76")
		piece(Vector3(x,.975,.179),Vector3(.911,.019,.274),"493927")
	for i in range(10):
		var x := 4.32+.203*i
		span(Vector3(x,.973,.285),Vector3(x,2.781,.21),.006,.006,"cbb997")
		vine.climb(Vector3(x,.973,.355),1.69-.87*pow(sin(PI*i/9.),4.)+.105*sin(i*2.54),.041,i)
	for j in range(4):
		piece(Vector3(5.24,1.21+j*.426,.275-.018*j),Vector3(2.038,.012,.013),ASH)
	vine.finish_vines()
	vine.finish_parts()

# 1층 지붕 윗면은 문턱에서 1.07 m 위다. 화분이 비탈 쪽으로 떨어지지 않게 턱을 댄다.
func ledge() -> void:
	for x: float in [6.77,8.39]:
		piece(Vector3(x,1.174,-.088),Vector3(.024,.214,.034),FRAME)
		piece(Vector3(x,1.264,-.397),Vector3(.024,.026,.691),FRAME)
	piece(Vector3(7.58,1.265,-.088),Vector3(1.65,.024,.031),TIN)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	var herb := preload("res://world/buildings/Border.gd").new()
	herb.rng.seed = 2256
	herb.pot()
	for i in range(29):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.39996*i)
		var tint := Color("98b257").lerp(Color("24634d"),herb.rng.randf())
		herb.leaf(Vector3.UP*.267,axis,herb.rng.randf_range(.23,.49),herb.rng.randf_range(.12,.34),.032,tint)
	var leaves := herb.mesh_from_faces(.304,.02,.48)
	for i in range(4):
		var pot := MeshInstance3D.new()
		pot.mesh = flowers if i==1 else leaves
		var factor: float = [.57,.81,.68,.48][i]
		pot.scale = Vector3.ONE*factor
		pot.rotation.y = 1.541*i
		pot.position = Vector3(7.042+.35*i,1.07+.025*factor,-.31+.024*cos(i*3.))
		add_child(pot)
