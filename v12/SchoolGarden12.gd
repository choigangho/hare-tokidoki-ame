class_name SchoolGarden12 extends "res://Glory12.gd"
## 학교 서쪽 관찰원. 중심은 두 화단 사이의 흙길, 관측함의 문은 북쪽이다.
const ORIGIN := Vector3(188.,23.41,-182.)
const SEAT := ORIGIN+Vector3(0,.005,8.8)
const REST := SEAT+Vector3(.25,1.33,.04)
const VIEW := ORIGIN+Vector3(1.5,1.,1.28)
const WHITE := "e6e4d7"
const SHADOW := "8b9897"
const CEDAR := "885737"
const RIM := "a67a53"
var obstacles: Array[Rect2] = []

static func by_seat(eye: Vector3) -> bool:
	var p := eye-SEAT
	return absf(p.x)<1.18 and absf(p.y-1.56)<.24 and p.z<-.52 and p.z> -1.34

func block(center: Vector2,extent: Vector2) -> void:
	obstacles.append(Rect2(center-extent*.5,extent).grow(.25))

func blocked(at: Vector2) -> bool:
	var p := at-Vector2(ORIGIN.x,ORIGIN.z)
	if absf(p.x)>6.5 or absf(p.y)>10.:
		return false
	for rect in obstacles:
		if rect.has_point(p):
			return true
	return false

func build_garden() -> void:
	position = ORIGIN
	leaves.rng.seed = 182188
	weather_box(Vector3(5.,-.04,1.3))
	bench(SEAT-ORIGIN)
	plot(1.28,true)
	plot(-1.28,false)
	finish_vines()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 63.

func weather_box(at: Vector3) -> void:
	block(Vector2(at.x,at.z),Vector2(.94,.81))
	for x: float in [-.38,.38]:
		for z: float in [-.32,.32]:
			piece(at+Vector3(x,.015,z),Vector3(.178,.28,.178),SHADOW)
			piece(at+Vector3(x,.887,z),Vector3(.067,1.61,.067),WHITE)
		for side: float in [-1,1]:
			span(at+Vector3(x,.26,side*.31),at+Vector3(x,.96,-side*.31),.031,.047,WHITE)
	piece(at+Vector3(0,1.36,0),Vector3(.68,.67,.56),FRAME)
	for h: float in [1.,1.71]:
		piece(at+Vector3(0,h,0),Vector3(.9,.076,.775),WHITE)
	for sign_side: float in [-1.,1.]:
		for j in range(11):
			var y := 1.063+j*.058
			piece(at+Vector3(0,y,sign_side*.325),Vector3(.708,.021,.096),WHITE,Basis(Vector3.RIGHT,.61*sign_side))
			piece(at+Vector3(sign_side*.382,y,0),Vector3(.095,.021,.591),WHITE,Basis(Vector3.BACK,-.61*sign_side))
		piece(at+Vector3(.38*sign_side,.539,0),Vector3(.048,.055,.66),WHITE)
		piece(at+Vector3(.17*sign_side,1.77,0),Vector3(.064,.08,.64),SHADOW)
		span(at+Vector3(-.35,.29,.29*sign_side),at+Vector3(.35,.94,.29*sign_side),.032,.045,WHITE)
	piece(at+Vector3(0,1.811,0),Vector3(1.02,.05,.92),WHITE)
	piece(at+Vector3(0,1.849,0),Vector3(1.05,.032,.96),SHADOW)
	piece(at+Vector3(0,1.874,0),Vector3(1.052,.026,.965),WHITE)
	piece(at+Vector3(0,1.364,-.383),Vector3(.042,.64,.04),WHITE)
	piece(at+Vector3(.043,1.355,-.411),Vector3(.119,.051,.024),FRAME)
	for h: float in [1.13,1.61]:
		piece(at+Vector3(-.35,h,-.389),Vector3(.092,.053,.018),SHADOW)
	# 관찰 기록용 발판
	for i in range(2):
		piece(at+Vector3(0,.12+.17*i,-.984+.32*i),Vector3(.84,.054,.306),RIM)
		for x: float in [-.32,.32]:
			piece(at+Vector3(x,.085*i,-.984+.32*i),Vector3(.069,.222+.17*i,.22),CEDAR)
	block(Vector2(at.x,at.z-.827),Vector2(.84,.63))

func bench(at: Vector3) -> void:
	block(Vector2(at.x,at.z),Vector2(2.4,.65))
	for x: float in [-.91,.91]:
		for z: float in [-.206,.206]:
			piece(at+Vector3(x,.157,z),Vector3(.086,.47,.086),GREEN)
			piece(at+Vector3(x,0,z),Vector3(.16,.17,.16),SHADOW)
		piece(at+Vector3(x,.368,0),Vector3(.09,.067,.599),GREEN)
		span(at+Vector3(x,.28,.201),at+Vector3(x,.91,.338),.061,.053,GREEN)
	for i in range(5):
		piece(at+Vector3(0,.431,(i-2)*.114),Vector3(2.4,.061,.105),RIM if i%2 else CEDAR)
	for i in range(2):
		piece(at+Vector3(0,.641+i*.17,.239+i*.037),Vector3(2.4,.151,.047),RIM,Basis(Vector3.RIGHT,.215))
		for x: float in [-.91,.91]:
			piece(at+Vector3(x,.641+i*.17,.212+i*.037),Vector3(.017,.017,.011),FRAME)

func plot(z: float,tall: bool) -> void:
	block(Vector2(0,z),Vector2(5.42,1.08))
	piece(Vector3(0,-.04,z),Vector3(5.38,.44,1.032),SOIL)
	for side: float in [-1,1]:
		for i in range(2):
			piece(Vector3(0,.03+i*.143,z+side*.521),Vector3(5.4,.136,.045),RIM if i else CEDAR)
			piece(Vector3(side*2.683,.03+i*.143,z),Vector3(.044,.136,1.005),CEDAR)
		for x: float in [-2.64,-1.32,0,1.32,2.64]:
			piece(Vector3(x,.072,z+side*.576),Vector3(.071,.421,.069),WOOD)
	for i in range(11):
		var x := -2.37+i*.47
		if tall:
			sunflower(Vector3(x,.17,z+leaves.rng.randf_range(-.19,.22)),leaves.rng.randf_range(1.14,1.85))
		else:
			var base := Vector3(x,.179,z+.09)
			var height := leaves.rng.randf_range(.66,1.24)
			piece(base+Vector3.UP*.615,Vector3(.021,1.39,.021),WOOD)
			climb(base,height,0.,i)
		for j in range(3):
			var root := Vector3(x+.14*j-.14,.17,z-.32)
			for k in range(11):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+i)
				leaves.leaf(root,axis,leaves.rng.randf_range(.13,.32),.16,.033,Color("6b8e38"))
			pin(root,.24,.014)
	if not tall:
		for y: float in [.63,1.07,1.4]:
			piece(Vector3(-.02,y,z+.093),Vector3(4.97,.009,.008),WOOD)

func sunflower(base: Vector3,h: float) -> void:
	var rng := leaves.rng
	var stem := base+Vector3(rng.randf_range(-.11,.11),h,rng.randf_range(-.09,.09))
	span(base,stem,.026,.026,"60742d")
	for i in range(10):
		var foot := base.lerp(stem,.12+i*.082)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4+h)
		var tip := foot+axis*.15+Vector3.UP*.092
		span(foot,tip,.013,.013,"60742d")
		heart(tip,.23-.009*i,Color("598030"),signf(axis.x),axis.z)
	var face := Vector3(rng.randf_range(-.93,.18),rng.randf_range(-.38,.11),1.).normalized()
	var across := face.cross(Vector3.UP).normalized()
	var center := stem+face*.045
	var gold := Color("ffbd20").lerp(Color("ffe264"),rng.randf())
	for i in range(32):
		var a := across.rotated(face,TAU*i/32.)
		var b := across.rotated(face,TAU*(i+1)/32.)
		var mid := center+a*.104
		var width := face.cross(a)*.024
		var end := center+a*rng.randf_range(.144,.18)+face*(.021 if i%2 else -.017)
		leaves.face(stem,a*.071+center,b*.071+center,Color("48552b"),Color("718b32"))
		leaves.face(center+a*.06,mid-width,mid+width,Color("cb6512"),gold)
		leaves.face(mid-width,end,mid+width,gold,gold.lightened(.12))
		leaves.face(center+face*.023,center+a*.075,center+b*.075,Color("402217"),Color("905121"))
	pin(stem,.17,.009)

# 녹나무 아래는 드문드문, 길이 꺾이는 자리에는 키 큰 풀을 뭉쳐 심는다.
func verge(height_at: Callable) -> void:
	var grass := preload("res://Border12.gd").new()
	var rng := grass.rng
	rng.seed = 154188
	var path := PackedVector2Array([Vector2(-4.6,29),Vector2(.85,23.5),Vector2(1.45,17),Vector2(2.73,11),Vector2(3.54,2.38)])
	for i in range(1,path.size()):
		var a := path[i-1]
		var axis := path[i]-a
		var side := axis.orthogonal().normalized()
		for j in range(14):
			var along := rng.randf_range(.24,1.) if i==1 else rng.randf()
			var patch := a+axis*along+side*(1 if j%2 else -1)*rng.randf_range(.84,1.79)
			if patch.x<2. and patch.y<10.:
				continue
			for k in range(rng.randi_range(3,9)):
				var p := patch+Vector2(rng.randf_range(-.29,.29),rng.randf_range(-.29,.29))
				var y: float = height_at.call(p+Vector2(ORIGIN.x,ORIGIN.z))
				if not is_finite(y) or absf(y-ORIGIN.y)>.38:
					continue
				var at := Vector3(p.x,y-ORIGIN.y-.045,p.y)
				var length_m := rng.randf_range(.12,.37)
				for blade in range(13):
					var dir := Vector3.RIGHT.rotated(Vector3.UP,blade*2.4+k)
					var tint := Color("425728").lerp(Color("a4a54c"),rng.randf())
					grass.leaf(at,dir,length_m*rng.randf_range(.57,1.2),.19,.013,tint)
	# 낮은 울타리 안쪽의 수국. 서쪽 흙길 입구와 녹나무 밑은 비운다.
	var bloom := preload("res://Border12.gd").new().build(true,false)
	var bush := preload("res://Border12.gd").new().build(false,false)
	for point: Vector2 in [Vector2(181.48,-154.73),Vector2(181.95,-154.55),
			Vector2(186.69,-155.5),Vector2(187.16,-155.58),Vector2(187.64,-155.88),
			Vector2(188.31,-156.13),Vector2(189.04,-156.36),Vector2(191.23,-157.14),
			Vector2(191.78,-157.37),Vector2(194.44,-157.25),Vector2(195.19,-157.29)]:
		var ground_y: float = height_at.call(point)
		if not is_finite(ground_y):
			continue
		var plant := MeshInstance3D.new()
		plant.mesh = bloom if rng.randf()<.62 else bush
		plant.position = Vector3(point.x,ground_y-.043,point.y)-ORIGIN
		plant.rotation.y = rng.randf()*TAU
		plant.scale = Vector3.ONE*rng.randf_range(.94,1.61)
		plant.visibility_range_end = 44.
		add_child(plant)
	var patch_mesh := MeshInstance3D.new()
	patch_mesh.mesh = grass.mesh_from_faces()
	patch_mesh.visibility_range_end = 42.
	add_child(patch_mesh)
