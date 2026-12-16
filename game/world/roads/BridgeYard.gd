class_name HareBridgeYard extends "res://world/buildings/Structure.gd"
## B2490 육교 쪽 옆마당. 가게 모서리에서 뒤쪽으로 x, 길 쪽으로 z.
const OAK := "654c3a"
const RIM := "958e7f"
const ALLOY := "595954"
const BORDER := preload("res://world/buildings/Border.gd")

func build() -> void:
	position = Vector3(243.68,0,-111.01)
	var axis := Vector3(-2.50,0,-3.42).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	service_window()
	gate()
	bank()
	finish_parts()

func service_window() -> void:
	# 환풍구 아래의 반투명 부엌창. 양쪽 창짝은 레일 하나만큼 앞뒤로 띄운다.
	piece(Vector3(2.06,10.985,.041),Vector3(2.014,1.014,.106),ALLOY)
	for i in range(2):
		var z := .105+.029*i
		var x := 1.588+.944*i
		piece(Vector3(x,10.985,z),Vector3(.908,.904,.021),["92a19d","829391"][i])
		for side: float in [-1,1]:
			piece(Vector3(x+side*.467,10.985,z),Vector3(.038,.948,.045),ALLOY)
			piece(Vector3(x,10.985+side*.456,z+.015),Vector3(.918,.04,.043),ALLOY)
	piece(Vector3(2.06,10.465,.129),Vector3(2.094,.065,.258),RIM)
	for h: float in [10.615,11.247]:
		piece(Vector3(2.06,h,.219),Vector3(2.128,.047,.038),OAK)
	for i in range(17):
		piece(Vector3(1.084+i*.122,10.926,.25),Vector3(.027,.78,.038),OAK)
	piece(Vector3(2.06,11.639,.242),Vector3(2.303,.056,.52),ALLOY,Basis(Vector3.RIGHT,.147))
	for x: float in [1.123,2.997]:
		span(Vector3(x,11.384,.054),Vector3(x,11.587,.39),.035,.035,ALLOY)
	# 계량기 덮개와 인입관
	piece(Vector3(.575,10.68,.105),Vector3(.298,.418,.176),"aaa99d")
	piece(Vector3(.575,10.742,.198),Vector3(.185,.092,.024),"43494a")
	piece(Vector3(.575,10.746,.213),Vector3(.117,.031,.012),"a7afa5")
	for x: float in [.516,.631]:
		piece(Vector3(x,9.788,.071),Vector3(.039,1.386,.041),ALLOY)
		for y: float in [9.61,10.3]:
			piece(Vector3(x,y,.054),Vector3(.074,.038,.112),RIM)

func gate() -> void:
	# 낮은 판자 울타리. 문 옆 땅이 약 30 cm 높아서 받침을 한 번 꺾는다.
	piece(Vector3(.102,9.206,1.316),Vector3(.123,.488,.635),"837f73")
	piece(Vector3(.099,9.449,1.284),Vector3(.142,.067,.556),RIM)
	for i in range(12):
		piece(Vector3(.164,9.928,.092+i*.076),Vector3(.038,1.096,.07),[OAK,"795743","805f48"][i%3])
	for h: float in [9.497,10.196]:
		piece(Vector3(.195,h,.51),Vector3(.052,.069,.973),OAK)
	for z: float in [.055,.97]:
		piece(Vector3(.176,9.818,z),Vector3(.082,1.51,.082),OAK)
	piece(Vector3(.166,10.528,.51),Vector3(.103,.062,1.031),ALLOY)
	piece(Vector3(.124,9.854,.827),Vector3(.046,.166,.035),ALLOY)
	for i in range(5):
		var x := .345+i*.424
		piece(Vector3(x,9.393,.977),Vector3(.419,.773,.145),"7f7a70")
		piece(Vector3(x,9.802,.977),Vector3(.424,.084,.183),RIM)
		for j in range(5):
			piece(Vector3(x+(j-2)*.084,10.138,.964),Vector3(.057,.64,.039),OAK)
	for h: float in [9.92,10.377]:
		piece(Vector3(1.194,h,.929),Vector3(2.121,.047,.054),ALLOY)
	piece(Vector3(1.194,10.481,.956),Vector3(2.184,.055,.114),ALLOY)

func bank() -> void:
	# 돌담 윗선의 실제 꺾임마다 흙과 안쪽 경계석을 함께 기울인다.
	var profile := [Vector2(.096,9.375),Vector2(1.78,9.537),Vector2(2.29,9.644),
		Vector2(2.8,9.924),Vector2(3.3,10.454),Vector2(3.81,11.024),
		Vector2(4.32,11.504),Vector2(4.83,11.534),Vector2(5.28,11.602)]
	var grasses: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2490
	for i in range(1,profile.size()):
		var a: Vector2 = profile[i-1]
		var b: Vector2 = profile[i]
		var mid := (a+b)*.5
		var tilt := Basis(Vector3.BACK,(b-a).angle())
		var width := a.distance_to(b)
		if i<4:
			piece(Vector3(mid.x,mid.y-.074,1.31),Vector3(width+.047,.164,.606),"66513c",tilt)
		piece(Vector3(mid.x,mid.y+.023,1.022),Vector3(width+.039,.109,.122),RIM,tilt)
		if i<4:
			piece(Vector3(mid.x,mid.y-.281,1.554),Vector3(width+.044,.62,.147),"837f73",tilt)
			piece(Vector3(mid.x,mid.y+.044,1.554),Vector3(width+.033,.074,.166),RIM,tilt)
		var count := ceili(width/.13)
		for j in range(count):
			var pos := a.lerp(b,(j+.5)/count)
			var d := rng.randf_range(1.15,1.445)
			var flower := (i==1 and j in [3,4,10]) or (i==3 and j==1) or (i==6 and j in [2,4]) or (i==8 and j==0)
			var h := pos.y-.012
			if i>=4:
				h -= .06+(d-1.)*smoothstep(2.84,4.32,pos.x)*.78
			var spin := Basis(Vector3.UP,rng.randf_range(0,TAU))
			var plant := Transform3D(spin.scaled(Vector3.ONE*rng.randf_range(.71,1.18)),Vector3(pos.x,h,d))
			if flower:
				flowers.append(plant)
			else:
				grasses.append(plant)
	plant_group(grasses,false)
	plant_group(flowers,true)

func plant_group(items: Array[Transform3D],bloom: bool) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BORDER.new().build(bloom,false)
	batch.instance_count = items.size()
	for i in range(items.size()):
		batch.set_instance_transform(i,items[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	add_child(node)
