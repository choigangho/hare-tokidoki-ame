extends "res://world/buildings/Shop.gd"
## 대기소 기둥 간격은 3m. 바닷가 쪽이 +Z다.
const POST := "426268"
const TRIM := "e4dcc1"
const BLUE := "24596a"
const WOOD := "a47148"
const EDGE := "78938d"
const DARK := "3b4645"
const RUST := "ac5334"
var pipes := {}
var fruit := MultiMesh.new()
var seats := PackedVector3Array()

func part_material(tint: String) -> Material:
	if tint==WOOD and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(east: bool) -> void:
	load_type()
	if not east:
		prepare_fruit()
	var paint := BLUE if east else RUST
	for i in 6:
		var x := i*3.
		for side: float in [-1.,1.]:
			var base := Vector3(x,0,side*2.)
			piece(base+Vector3.UP*.088,Vector3(.325,.212,.325),"88837a")
			piece(base+Vector3.UP*1.605,Vector3(.145,3.07,.145),POST)
			piece(base+Vector3.UP*.22,Vector3(.197,.08,.197),DARK)
			piece(base+Vector3.UP*1.55,Vector3(.15,.18,.15),TRIM)
			span(base+Vector3.UP*2.46,Vector3(x,3.05,side*1.42),.073,.092,POST)
		piece(Vector3(x,3.114,0),Vector3(.15,.208,5.17),DARK)
		piece(Vector3(x,3.02,0),Vector3(.194,.03,5.18),POST)
	for side: float in [-1.,1.]:
		piece(Vector3(7.5,3.31,side*2.69),Vector3(16.,.268,.132),TRIM)
		piece(Vector3(7.5,3.25,side*2.764),Vector3(16.,.094,.024),paint)
		piece(Vector3(7.5,3.131,side*1.98),Vector3(15.65,.16,.094),POST)
		piece(Vector3(7.5,2.84,side*1.97),Vector3(15.,.033,.033),EDGE)
	piece(Vector3(7.5,3.34,0),Vector3(15.98,.228,5.29),POST)
	for i in 42:
		piece(Vector3(-.39+i*.384,3.46,0),Vector3(.032,.057,5.39),EDGE)
	for x: float in [-.46,15.46]:
		piece(Vector3(x,3.31,0),Vector3(.09,.274,5.53),TRIM)
		piece(Vector3(x+(-.05 if x<0 else .05),3.25,0),Vector3(.018,.094,5.53),paint)
	for i in 5:
		var x := i*3.+1.5
		if i%2==0:
			piece(Vector3(x,3.16,0),Vector3(1.36,.122,.245),EDGE)
			piece(Vector3(x,3.08,0),Vector3(1.24,.051,.173),TRIM)
		if east:
			waiting_bay(x,i)
		else:
			market_bay(x,i)
	if east:
		wayfinding()
	else:
		piece(Vector3(7.48,2.68,2.08),Vector3(6.4,.62,.11),TRIM)
		letter("朝 霧 港　朝 市",Vector3(7.48,2.68,2.15),.44,INK)
	for x: float in [.133,14.867]:
		tube(pipes,Vector3(x,1.56,-2.115),.048,3.12,EDGE)
		for y: float in [.43,2.44]:
			piece(Vector3(x,y,-2.095),Vector3(.134,.042,.194),DARK)
	finish_parts()
	finish_tubes(pipes)

func waiting_bay(x: float,index: int) -> void:
	# 허리 높이의 바람막이는 판 사이를 띄우고, 위쪽은 바다가 보이도록 비운다.
	for k in 7:
		piece(Vector3(x,.185+k*.144,-2.),Vector3(2.86,.136,.066),EDGE)
	piece(Vector3(x,1.156,-2.),Vector3(2.95,.065,.132),TRIM)
	for dx: float in [-1.,1.]:
		piece(Vector3(x+dx,.585,-2.046),Vector3(.052,1.128,.034),POST)
	if index==2:
		board(Vector3(x,1.735,-1.87))
		return
	seats.append(Vector3(x,1.26,-1.46))
	for k in 4:
		piece(Vector3(x,.43,-1.746+k*.121),Vector3(2.49,.06,.111),WOOD)
	for k in 3:
		piece(Vector3(x,.638+k*.136,-1.773-k*.026),Vector3(2.49,.126,.049),WOOD,Basis(Vector3.RIGHT,-.185))
	for side: float in [-1.,1.]:
		var a := x+side*.96
		piece(Vector3(a,.052,-1.563),Vector3(.143,.112,.545),DARK)
		piece(Vector3(a,.26,-1.564),Vector3(.085,.378,.349),POST)
		piece(Vector3(a,.397,-1.557),Vector3(.105,.052,.526),DARK)
		span(Vector3(a,.365,-1.78),Vector3(a,.953,-1.894),.055,.05,POST)
		for k in 4:
			tube(pipes,Vector3(a,.46,-1.746+k*.121),.009,.004,DARK)

func board(at: Vector3) -> void:
	for x: float in [-.86,.86]:
		piece(at+Vector3(x,-.862,0),Vector3(.073,1.77,.08),POST)
	piece(at,Vector3(2.12,1.18,.098),BLUE)
	piece(at+Vector3(0,-.088,.054),Vector3(2.04,.943,.019),TRIM)
	letter("連 絡 船　運 航 案 内",at+Vector3(0,.48,.056),.138,TRIM,0.,32.)
	letter("朝霧港",at+Vector3(-.61,.222,.074),.115,INK,0.,24.)
	letter("汐見島",at+Vector3(.61,.222,.074),.115,INK,0.,24.)
	piece(at+Vector3(0,.22,.071),Vector3(.611,.021,.009),BLUE)
	for side: float in [-1.,1.]:
		tube(pipes,at+Vector3(.317*side,.22,.081),.047,.016,RUST,0.,PI/2)
	for i in range(4):
		var y := .097-i*.146
		piece(at+Vector3(0,y,.068),Vector3(1.88,.008,.005),POST)
		letter(["始発　六時三十分","日中　十五分間隔","最終　二十時三十分","運賃は船内でお支払いください"][i],
				at+Vector3(0,y-.071,.08),.072 if i<3 else .058,INK,0.,14.)

func wayfinding() -> void:
	for x: float in [-.15,15.15]:
		var side := -1. if x<0 else 1.
		piece(Vector3(x,2.65,0),Vector3(.099,.556,2.375),BLUE)
		for d: float in [-.76,.76]:
			piece(Vector3(x,2.97,d),Vector3(.047,.22,.047),POST)
		letter("汐見島 ゆき",Vector3(x+.055*side,2.66,0),.274,TRIM,side*PI/2)
	piece(Vector3(7.5,2.58,-2.09),Vector3(5.7,.628,.092),BLUE)
	letter("朝霧港　連絡船のりば",Vector3(7.5,2.59,-2.145),.339,TRIM,PI)

func market_bay(x: float,index: int) -> void:
	piece(Vector3(x,.453,-1.42),Vector3(2.83,.94,1.02),POST)
	piece(Vector3(x,.947,-1.42),Vector3(2.9,.084,1.14),WOOD)
	for k in 5:
		piece(Vector3(x,.159+k*.177,-.887),Vector3(2.79,.158,.062),WOOD)
	for j in 3:
		var p := Vector3(x+.829*(j-1),.997,-1.32)
		if index in [1,2,4]:
			fruit_tray(p,index,j)
			continue
		if index==3 and j==1:
			scale_pan(p)
			continue
		var h := .222 if (j+index)%2 else .366
		piece(p+Vector3.UP*h*.5,Vector3(.761,h,.56),TRIM if j==1 else BLUE)
		piece(p+Vector3.UP*h,Vector3(.782,.043,.592),EDGE)
	for side: float in [-1.,1.]:
		for j in 6:
			var at := Vector3(x+(j-2.5)*.48,2.68,side*1.991)
			piece(at,Vector3(.464,.534 if j%3 else .492,.019),RUST if index%2 else BLUE)
			piece(at-Vector3.UP*.18,Vector3(.466,.038,.025),TRIM)

func prepare_fruit() -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.radius = .05
	mesh.height = .10
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/MarketFruit.gdshader")
	mesh.material = skin
	fruit.transform_format = MultiMesh.TRANSFORM_3D
	fruit.use_colors = true
	fruit.mesh = mesh
	fruit.instance_count = 9*(6*4+5*3)
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = fruit
	batch.visibility_range_end = 58.
	add_child(batch)

func fruit_tray(p: Vector3,bay: int,j: int) -> void:
	var kind := 0 if bay==1 else (1 if bay==2 else 2)
	var crate := BLUE if kind==1 else WOOD
	piece(p+Vector3.UP*.06,Vector3(.74,.131,.533),crate)
	piece(p+Vector3.UP*.127,Vector3(.701,.016,.501),"534530")
	for side: float in [-1.,1.]:
		piece(p+Vector3(.369*side,.141,0),Vector3(.028,.161,.565),crate)
		piece(p+Vector3(0,.115,.267*side),Vector3(.725,.135,.026),crate)
		for end: float in [-1.,1.]:
			piece(p+Vector3(.345*end,.133,.242*side),Vector3(.036,.218,.037),crate)
	var rng := RandomNumberGenerator.new()
	rng.seed = 719*bay+j
	var color := Color(["f78e16","95bd30","f2ca24"][kind])
	var start := (3*kind+j)*39
	for layer in 2:
		for row in 4-layer:
			for col in 6-layer:
				var offset := Vector3((col-2.5+layer*.5)*.112,.18+layer*.078,(row-1.5+layer*.5)*.116)
				offset += Vector3(rng.randf_range(-.007,.007),rng.randf_range(-.006,.006),rng.randf_range(-.009,.009))
				var axis := Basis(Vector3.UP,rng.randf_range(-.5,.5))*Basis(Vector3.RIGHT,rng.randf_range(-.7,1.24))
				var shape := Vector3(1.21,.91,.94) if kind==2 else Vector3(1.09,.98,1.09)
				fruit.set_instance_transform(start,Transform3D(axis*Basis.from_scale(shape*rng.randf_range(.92,1.05)),p+offset))
				fruit.set_instance_color(start,color.lerp(Color("de6f19") if kind==0 else Color("78a53d"),rng.randf_range(.02,.32)).srgb_to_linear())
				start += 1
	if j==1:
		piece(p+Vector3(0,.119,.293),Vector3(.553,.23,.023),PAPER)
		letter(["甘 夏","青みかん","島レモン"][kind],p+Vector3(0,.16,.308),.086,INK,0.,16.)
		letter(["一袋  350円","一袋  300円","三個  200円"][kind],p+Vector3(0,.062,.308),.062,RUST,0.,14.)

func scale_pan(p: Vector3) -> void:
	piece(p+Vector3.UP*.044,Vector3(.361,.094,.365),POST)
	tube(pipes,p+Vector3.UP*.233,.186,.246,POST,0.,PI/2)
	tube(pipes,p+Vector3(0,.233,.128),.162,.019,TRIM,0.,PI/2)
	for k in 25:
		var angle := TAU*k/25.
		var axis := Basis(Vector3.BACK,angle)
		piece(p+Vector3(0,.233,.14)+axis.y*.134,Vector3(.006,.03 if k%5==0 else .016,.005),INK,axis)
	span(p+Vector3(0,.233,.147),p+Vector3(.007,.366,.147),.009,.01,RUST)
	tube(pipes,p+Vector3(0,.233,.156),.017,.018,DARK,0.,PI/2)
	tube(pipes,p+Vector3.UP*.451,.049,.106,EDGE)
	piece(p+Vector3.UP*.511,Vector3(.488,.033,.383),EDGE)
