extends "res://world/nature/Glory.gd"
## B2557 큰길 쪽. 자전거 보관소와 집 사이의 길에서 보이는 세대들.
const STEEL := "687572"
const LIGHT := "b2b4a9"
const CEMENT := "a19f93"
const POT := "ae6d48"
# 보관소 뒤 기둥과 수국 사이를 굽어 양쪽 점포 앞까지 이어진다.
const PATH := [Vector2(-1.5,1.25),Vector2(.28,1.43),Vector2(7.38,1.43),Vector2(9.65,1.33),
		Vector2(10.56,.804),Vector2(11.96,.774),Vector2(13.15,1.43),Vector2(17.6,1.61),Vector2(22.96,1.93)]
var pipes := {}
var concrete: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CEMENT:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color = Color(.89,.89,.87)
	return mat

func furnish(house: Dictionary,walker: HareWalk,village: HareDistricts) -> void:
	var a: Array = house.poly[9]
	var b: Array = house.poly[8]
	position = Vector3(a[0],house.z,-float(a[1]))
	var along := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	concrete = village.surface_texture("Concrete048")
	var soil := village.materials.get("Soil") as ShaderMaterial
	if soil:
		var path := PackedVector2Array()
		for point: Vector2 in PATH:
			var world := to_global(Vector3(point.x,0,point.y))
			path.append(Vector2(world.x,world.z))
		soil.set_shader_parameter("flats_path",path)
	# 원래 장대가 있는 세 칸. 오른쪽 둘째 층에는 이미 빨래가 널려 있다.
	balcony(4.327,3.403)
	balcony(4.327,6.203)
	balcony(10.096,3.403)
	var quilt := preload("res://world/districts/school/GymBalcony.gd").new()
	add_child(quilt)
	quilt.position = Vector3(4.327,6.203,.164)
	quilt.rotation.y = PI
	quilt.drape(.241,1.39,1.109,.099,Color("e9ddc5"),Color("7b9394"))
	quilt.finish_parts()
	for x: float in [3.033,8.806]:
		downpipe(x)
	for x: float in [1.442,6.548,10.096]:
		vent(x,.188)
	shade_window(7.212)
	outdoor_unit(walker)
	plant_box(4.327,walker)
	wash_corner(walker)
	finish_parts()
	finish_tubes(pipes,12)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 73.
		node.visibility_range_end_margin = 5.

func balcony(x: float,h: float) -> void:
	piece(Vector3(x,h-.102,.531),Vector3(2.438,.198,1.118),CEMENT)
	piece(Vector3(x,h+.019,1.041),Vector3(2.43,.091,.101),STEEL)
	for y: float in [h+.162,h+1.034]:
		piece(Vector3(x,y,1.029),Vector3(2.376,.046,.054),FRAME)
		for sign_x: float in [-1.,1.]:
			piece(Vector3(x+sign_x*1.158,y,.517),Vector3(.047,.047,1.061),FRAME)
	for sign_x: float in [-1.,1.]:
		var side := x+sign_x*1.158
		piece(Vector3(side,h+.55,.055),Vector3(.046,1.065,.065),FRAME)
		for i in 7:
			piece(Vector3(side,h+.596,.178+i*.121),Vector3(.019,.873,.018),STEEL)
		span(Vector3(x+sign_x*.894,h-.591,.017),Vector3(x+sign_x*.894,h-.193,.864),.061,.067,STEEL)
	for j in 21:
		var post := j%10==0
		var w := .047 if post else .017
		piece(Vector3(x+(j-10)*.1158,h+(.52 if post else .59),1.028),Vector3(w,1.04 if post else .866,w),FRAME if post else STEEL)

func downpipe(x: float) -> void:
	tube(pipes,Vector3(x,4.456,.104),.052,8.978,STEEL)
	piece(Vector3(x,8.89,.081),Vector3(.186,.198,.204),STEEL)
	for i in 6:
		var at := Vector3(x,.343+i*1.593,.104)
		tube(pipes,at,.066,.052,FRAME)
		piece(at-Vector3.BACK*.075,Vector3(.075,.054,.098),FRAME)
	piece(Vector3(x,.021,.135),Vector3(.253,.079,.296),CEMENT)
	piece(Vector3(x,.062,.138),Vector3(.177,.01,.198),FRAME)

func vent(x: float,y: float) -> void:
	piece(Vector3(x,y,.022),Vector3(.523,.172,.047),FRAME)
	for i in 5:
		piece(Vector3(x,y-.059+i*.03,.053),Vector3(.497,.013,.033),LIGHT,Basis(Vector3.RIGHT,.34))

func shade_window(x: float) -> void:
	# 1층은 통로로 내밀지 않도록 창턱과 벽 사이에 고정한다.
	for y: float in [1.301,1.737]:
		piece(Vector3(x,y,.181),Vector3(1.871,.036,.047),STEEL)
		for dx: float in [-.901,.901]:
			piece(Vector3(x+dx,y,.092),Vector3(.037,.035,.206),STEEL)
	for i in 17:
		piece(Vector3(x+(i-8)*.111,1.514,.178),Vector3(.016,.437,.017),STEEL)
	piece(Vector3(x,2.621,.238),Vector3(2.105,.046,.518),GREEN,Basis(Vector3.RIGHT,.183))
	piece(Vector3(x,2.553,.486),Vector3(2.122,.066,.042),FRAME)
	for side: float in [-.95,.95]:
		span(Vector3(x+side,2.325,.01),Vector3(x+side,2.535,.401),.023,.023,FRAME)
	# 마루 끝을 가리는 갈대발. 윗부분을 둘둘 말아 묶은 한쪽만 짧다.
	for i in 2:
		var center := x-.442+i*.884
		var rows := 19 if i==0 else 31
		for j in rows:
			piece(Vector3(center,2.495-j*.022,.308),Vector3(.866,.019,.015),WOOD if j%4==0 else "b29a69")
		for j in 5:
			piece(Vector3(center+(j-2)*.186,2.511-rows*.011,.318),Vector3(.008,.076+rows*.022,.011),FRAME)
		tube(pipes,Vector3(center,2.49-rows*.022,.313),.031,.879,WOOD,PI*.5)

func plant_box(x: float,walker: HareWalk) -> void:
	leaves.rng.seed = 25571
	for dx: float in [-.43,.43]:
		var center := Vector3(x+dx,.184,.211)
		piece(center,Vector3(.782,.327,.32),POT)
		piece(center+Vector3.UP*.158,Vector3(.818,.072,.367),"be835f")
		piece(center+Vector3.UP*.197,Vector3(.744,.017,.296),SOIL)
		for sign_x: float in [-1.,1.]:
			piece(center+Vector3(.243*sign_x,-.163,0),Vector3(.151,.096,.299),CEMENT)
		for j in 3:
			walker.pots.append(to_global(center+Vector3(.265*(j-1),-.184,0)))
	for dx: float in [-.824,.824]:
		span(Vector3(x+dx,.36,.336),Vector3(x+dx,2.621,.119),.025,.027,WOOD)
		piece(Vector3(x+dx,2.594,.06),Vector3(.043,.047,.148),GREEN)
	for j in 7:
		piece(Vector3(x,.489+j*.334,.329-j*.032),Vector3(1.703,.012,.015),GREEN)
	for i in 8:
		var px := x+(i-3.5)*.204
		span(Vector3(px,.372,.333),Vector3(px,2.498,.136),.007,.009,GREEN)
		climb(Vector3(px,.38,.334),leaves.rng.randf_range(1.79,2.134)*(1.-.42*sin(i*PI/7)),.093,i)
	finish_vines()

func wash_corner(walker: HareWalk) -> void:
	# 계량기 왼쪽으로 1.21m 들어간 벽. 앞 통로와 가장 가까운 수도 받침도 벽 모서리 안쪽이다.
	var p := Vector3(12.94,-.045,-.854)
	piece(p,Vector3(.873,.19,.642),CEMENT)
	piece(p+Vector3.UP*.1,Vector3(.761,.027,.536),FRAME)
	for sign_side: float in [-1.,1.]:
		piece(p+Vector3(.404*sign_side,.138,0),Vector3(.072,.133,.671),CEMENT)
		piece(p+Vector3(0,.138,.299*sign_side),Vector3(.76,.133,.071),CEMENT)
		walker.pots.append(to_global(p+Vector3(.257*sign_side,0,.119)))
	tube(pipes,p+Vector3(.218,.119,.037),.069,.014,STEEL)
	for i in 5:
		piece(p+Vector3(.218+(i-2)*.02,.128,.037),Vector3(.008,.005,.083),FRAME)
	piece(p+Vector3(0,.564,-.26),Vector3(.095,1.117,.097),GREEN)
	piece(p+Vector3(0,1.121,-.26),Vector3(.115,.049,.111),STEEL)
	tube(pipes,p+Vector3(0,.898,-.125),.026,.236,LIGHT,0.,PI*.5)
	tube(pipes,p+Vector3(0,.906,-.104),.042,.079,LIGHT)
	tube(pipes,p+Vector3(0,.964,-.104),.016,.081,LIGHT)
	tube(pipes,p+Vector3(0,1.007,-.104),.019,.123,LIGHT,PI*.5)
	tube(pipes,p+Vector3(0,.865,-.018),.029,.095,LIGHT)
	# 벽 걸이에 감아 둔 호스.
	var hook := p+Vector3(-.614,.747,-.212)
	piece(hook+Vector3(0,.193,-.024),Vector3(.102,.088,.259),STEEL)
	for i in 72:
		var angle := i*TAU/24.
		var a := hook+Vector3(.196*cos(angle),.237*sin(angle),.0015*i)
		var b := hook+Vector3(.196*cos(angle+TAU/24.),.237*sin(angle+TAU/24.),.0015*(i+1))
		span(a,b,.024,.024,"537d73")
	span(hook+Vector3(.196,0,.108),hook+Vector3(.199,-.463,.137),.024,.024,"537d73")
	tube(pipes,hook+Vector3(.199,-.468,.137),.022,.073,LIGHT)

func outdoor_unit(walker: HareWalk) -> void:
	var p := Vector3(7.492,0,.307)
	for dx: float in [-.286,0.,.286]:
		walker.pots.append(to_global(p+Vector3.RIGHT*dx))
		if dx!=0.:
			piece(p+Vector3(dx,.035,0),Vector3(.114,.13,.432),CEMENT)
			piece(p+Vector3(dx,.104,0),Vector3(.128,.021,.317),STEEL)
	piece(p+Vector3.UP*.401,Vector3(.839,.576,.335),LIGHT)
	piece(p+Vector3.UP*.692,Vector3(.862,.031,.354),"d3d2c7")
	var hub := p+Vector3(-.123,.401,.174)
	tube(pipes,hub,.239,.028,STEEL,0.,PI/2.)
	tube(pipes,hub+Vector3.BACK*.015,.22,.017,"32393a",0.,PI/2.)
	tube(pipes,hub+Vector3.BACK*.028,.054,.012,LIGHT,0.,PI/2.)
	for i in range(-8,9):
		var v := i*.025
		var w := 2.*sqrt(.222*.222-v*v)
		piece(hub+Vector3(0,v,.036),Vector3(w,.006,.007),LIGHT)
		if i%4==0:
			piece(hub+Vector3(v,0,.039),Vector3(.008,w,.009),LIGHT)
	for i in 6:
		piece(p+Vector3(.268,.316+.026*i,.171),Vector3(.157,.01,.014),STEEL)
	piece(p+Vector3(.263,.598,.171),Vector3(.176,.031,.016),GREEN)
	# 1층 창과 처마 옆을 비켜서 벽 고정 덮개를 타고 내려온다.
	piece(Vector3(8.351,1.239,.066),Vector3(.089,1.792,.107),LIGHT)
	piece(Vector3(8.351,2.141,.061),Vector3(.121,.164,.136),LIGHT)
	for h: float in [.576,1.69]:
		piece(Vector3(8.351,h,.062),Vector3(.134,.026,.139),STEEL)
	span(Vector3(8.353,.38,.067),Vector3(7.887,.314,.251),.066,.065,LIGHT)

# 보도 턱의 안쪽과 관목 그늘. 통로를 열어 두고 땅 높이가 바뀌는 곳은 피한다.
func verge(walker: HareWalk) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 25572
	var grass: Array = []
	for patch: Vector3 in [Vector3(12.83,4.59,1.08),Vector3(14.19,4.193,.87),
			Vector3(16.78,3.705,1.225),Vector3(18.71,3.19,.87),Vector3(20.81,2.572,.495),
			Vector3(17.23,.295,.842),Vector3(18.513,.299,.556),Vector3(14.098,-.612,.437)]:
		for i in 18:
			var dx := rng.randf_range(-patch.z,patch.z)
			var d := patch.y-.257*dx+rng.randf_range(-.353,.348)
			var p := to_global(Vector3(patch.x+dx,0,d))
			p.y = walker.grid_height(Vector2(p.x,p.z))
			if not is_finite(p.y) or p.y>3.135 or d>8.77-.262*(patch.x+dx):
				continue
			var height := rng.randf_range(.46,1.06)*(1.-.33*absf(dx)/patch.z)
			var kind := "meadow" if i%4 else "foxtail"
			if d<1.:
				kind = "fern" if i%3 else "sedge"
			grass.append([kind,p.x,p.y-.046,p.z,height,rng.randf()*TAU])
	return grass
