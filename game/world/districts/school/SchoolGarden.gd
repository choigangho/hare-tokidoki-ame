class_name HareSchoolGarden extends "res://world/nature/Glory.gd"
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
	if p.x< -6.5 or p.x>31. or p.y< -10. or p.y>21.:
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
	shade()
	bars()
	finish_vines()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 63.

# B2118 뒤쪽 좁은 집터. 긴 변은 계단과 평행하고 꽃은 길 쪽을 본다.
func build_side_yard() -> void:
	position = Vector3(349.14,20.69,-230.21)
	rotation.y = 1.32
	leaves.rng.seed = 2118
	piece(Vector3(0,-.147,0),Vector3(3.19,.48,.68),SOIL)
	# 길 쪽 모서리에서 땅이 반 미터 내려가므로 판 밑을 두 줄의 기초석으로 받친다.
	for i in range(6):
		for j in range(2):
			piece(Vector3(-1.335+.534*i,-.473-.183*j,0),Vector3(.527,.18,.755),SHADOW if (i+j)%3 else "7e827f")
	for side: float in [-1.,1.]:
		for i in range(4):
			var h := .06-.145*i
			piece(Vector3(0,h,side*.35),Vector3(3.26,.14,.038),RIM if i==0 else CEDAR)
			piece(Vector3(side*1.61,h,0),Vector3(.039,.14,.66),CEDAR)
		for x: float in [-1.54,-.48,.48,1.54]:
			piece(Vector3(x,-.21,side*.39),Vector3(.064,.79,.064),WOOD)
			for h: float in [.05,-.227]:
				piece(Vector3(x,h,side*.427),Vector3(.022,.021,.013),FRAME)
		piece(Vector3(0,.13,side*.354),Vector3(3.29,.025,.066),WOOD)
	# 대나무 지주에 나팔꽃을 올리고 햇볕 드는 앞줄에 키가 다른 해바라기를 심는다.
	for i in range(5):
		var x := -.02+i*.36
		var root := Vector3(x,.085,-.17)
		piece(root+Vector3.UP*.78,Vector3(.029,1.61,.029),WOOD)
		climb(root,leaves.rng.randf_range(.81,1.54),0.,i)
	for h: float in [.52,1.,1.53]:
		piece(Vector3(.70,h,-.174),Vector3(1.65,.019,.019),WOOD)
	for i in range(5):
		var base := Vector3(-1.41+i*.351,.089,.13 if i%2 else -.076)
		sunflower(base,[1.05,1.38,1.77,1.21,1.58][i])
	for i in range(16):
		var root := Vector3(-1.5+i*.2,.092,.24)
		for j in range(10):
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+i)
			leaves.leaf(root,axis,leaves.rng.randf_range(.12,.34),.16,.033,Color("6b8e38"))
		pin(root,.24,.014)
	finish_vines()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 51.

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

# 운동장 끝. 등받이에서 바다가 보이는 쪽으로 84 cm 앞에 앉기 영역을 둔다.
const ARBOR := Vector3(216.15,23.066,-164.5)
const SEA_REST := ARBOR+Vector3(.05,1.33,0)
const SEA_VIEW := Vector3(223.5,23.28,-144.)

static func by_arbor(eye: Vector3) -> bool:
	var p := eye-ARBOR
	return absf(p.x)<1.18 and absf(p.y-1.56)<.24 and p.z>.56 and p.z<1.35

func shade() -> void:
	var center := ARBOR-ORIGIN
	bench(center,-1.)
	for side: float in [-1.,1.]:
		var x := 1.74*side
		for z: float in [-.84,1.24]:
			var foot := center+Vector3(x,0,z)
			block(Vector2(foot.x,foot.z),Vector2(.27,.27))
			piece(foot,Vector3(.27,.32,.27),SHADOW)
			piece(foot+Vector3.UP*1.23,Vector3(.105,2.41,.105),GREEN)
			span(foot+Vector3.UP*1.89,foot+Vector3(-side*.49,2.37,0),.058,.057,GREEN)
		piece(center+Vector3(0,2.4,side*1.04+.2),Vector3(4.12,.133,.11),GREEN)
		climb(center+Vector3(x,.08,.26-side*1.04),2.43,0.,5 if side>0. else 8)
	for i in range(15):
		piece(center+Vector3((i-7)*.276,2.497,.2),Vector3(.059,.085,2.88),RIM)
	# 덩굴은 두 기둥에서 출발해 살 위로 뻗는다. 중앙에는 햇빛이 드는 틈을 둔다.
	var rng := leaves.rng
	for i in range(10):
		var sign_x := 1. if i%2 else -1.
		var root := center+Vector3(1.74*sign_x,2.52,.26-sign_x*1.04)
		var end := center+Vector3(sign_x*rng.randf_range(-.86,.39),2.55,-1.12+.29*i)
		var last := root
		for j in range(1,22):
			var t := j/21.
			var p := root.lerp(end,t)+Vector3(.089*sin(t*13.+i),.047*sin(8.*t+i),.18*sin(t*5.))
			span(last,p,.018,.018,CEDAR)
			last = p
			for side: float in [-1.,1.]:
				var tip := p+Vector3(.05*side,.034,.115*side)
				span(p,tip,.008,.008,GREEN)
				var tint := Color("355b2b").lerp(Color("96af48"),rng.randf())
				leaves.leaf(tip,Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU),.096,.245,.081,tint)
				pin(tip,.26,.018)
				if j%3==0:
					heart(tip,.18,tint,side,.65*side)
					if j%9==0 and i%3==0:
						bloom(tip,Vector3(.2,-.86,.68).normalized(),i)

	# 햇빛을 받는 바깥 살에서만 가는 줄기가 늘어진다.
	for i in range(18):
		var side := 1. if i%2 else -1.
		var x := side*rng.randf_range(.65,1.83)
		var last := center+Vector3(1.74*side,2.53,.26-side*1.04)
		var edge := center+Vector3(x,2.56,1.61 if side<0 else -1.19)
		span(last,edge,.016,.016,GREEN)
		last = edge
		for j in range(9):
			var tip := edge+Vector3(.104*sin(i+j*.52),-.053*j,-side*(.051+.021*j))
			span(last,tip,.008,.008,GREEN)
			last = tip
			heart(tip,rng.randf_range(.11,.19),Color("4a7632").lerp(Color("8daa43"),rng.randf()),1. if j%2 else -1.,sin(i+j))
			if j==5 and i%3!=0:
				bloom(tip,Vector3(.45*sin(i),-.33,-side).normalized(),i%9)

func bars() -> void:
	var start := Vector3(198.,23.36,-162.15)-ORIGIN
	block(Vector2(start.x+2.82,start.z),Vector2(5.79,.23))
	var tubes: Dictionary = {}
	for i in range(5):
		var base := start+Vector3(1.41*i,-.014*i,0)
		var high := .96+.139*mini(i,3)
		var paint := "5d9389" if i<3 else "be7351"
		piece(base-Vector3.UP*.034,Vector3(.19,.143,.19),SHADOW)
		tube(tubes,base+Vector3.UP*(high*.5),.04,high+.134,paint)
		tube(tubes,base+Vector3.UP*(high+.071),.042,.024,FRAME)
		if i<4:
			var grip := base+Vector3.UP*high
			tube(tubes,grip+Vector3.RIGHT*.705,.015,1.41,"b2b5ae",PI/2)
			for offset: float in [0.,1.41]:
				var mount := grip+Vector3.RIGHT*offset
				tube(tubes,mount,.05,.071,paint)
				tube(tubes,mount+Vector3.BACK*.05,.012,.022,FRAME,0.,PI/2)
	finish_tubes(tubes)

func bench(at: Vector3,facing:=1.) -> void:
	block(Vector2(at.x,at.z),Vector2(2.4,.65))
	for x: float in [-.91,.91]:
		for z: float in [-.206,.206]:
			piece(at+Vector3(x,.157,z),Vector3(.086,.47,.086),GREEN)
			piece(at+Vector3(x,0,z),Vector3(.16,.17,.16),SHADOW)
		piece(at+Vector3(x,.368,0),Vector3(.09,.067,.599),GREEN)
		span(at+Vector3(x,.28,.201*facing),at+Vector3(x,.91,.338*facing),.061,.053,GREEN)
	for i in range(5):
		piece(at+Vector3(0,.431,(i-2)*.114),Vector3(2.4,.061,.105),RIM if i%2 else CEDAR)
	for i in range(2):
		piece(at+Vector3(0,.641+i*.17,(.239+i*.037)*facing),Vector3(2.4,.151,.047),RIM,Basis(Vector3.RIGHT,.215*facing))
		for x: float in [-.91,.91]:
			piece(at+Vector3(x,.641+i*.17,(.212+i*.037)*facing),Vector3(.017,.017,.011),FRAME)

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
	var grass := preload("res://world/buildings/Border.gd").new()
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
					# 다른 화단의 난수 순서를 지키면서 운동장 쪽 풀잎만 비운다.
					var blade_length := length_m*rng.randf_range(.57,1.2)
					if p.y<=9. or (p.y<=15.5 and p.x<=1.65):
						grass.leaf(at,dir,blade_length,.19,.013,tint)
	# 낮은 울타리 안쪽의 수국. 서쪽 흙길 입구와 녹나무 밑은 비운다.
	var bloom := preload("res://world/buildings/Border.gd").new().build(true,false)
	var bush := preload("res://world/buildings/Border.gd").new().build(false,false)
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
	# B2345 돌담 위와 계단 안쪽의 경사진 흙에 뿌리를 묻는다.
	for spot: Vector4 in [Vector4(175.48,27.25,-157.84,1.14),Vector4(175.76,27.25,-158.33,.86),
			Vector4(175.29,27.25,-158.72,1.28),Vector4(174.65,27.21,-160.875,.89),
			Vector4(174.65,27.34,-161.25,1.17),Vector4(174.85,27.3,-161.625,.78),
			Vector4(175.25,27.69,-163.125,1.33),Vector4(175.5,27.63,-163.5,.94),
			Vector4(175.25,27.87,-163.875,1.16),Vector4(175.5,27.71,-164.25,1.06)]:
		var plant := MeshInstance3D.new()
		plant.mesh = bloom if spot.w>1.1 else bush
		plant.position = Vector3(spot.x,spot.y-.055,spot.z)-ORIGIN
		plant.rotation.y = spot.z*5.
		plant.scale = Vector3.ONE*spot.w
		plant.visibility_range_end = 44.
		add_child(plant)
	# 기둥 바깥과 철봉 뒤쪽은 발에 덜 밟힌 풀을 남긴다.
	for i in range(86):
		var p := Vector2(rng.randf_range(197.1,204.4),rng.randf_range(-160.69,-159.8))
		if i>=38:
			p = Vector2(216.15,-164.5)+Vector2(1.74 if i%2 else -1.74,1.24 if i%4<2 else -.84)
			p += Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(.22,.43)
		var y: float = height_at.call(p)
		if not is_finite(y):
			continue
		var at := Vector3(p.x,y-.038,p.y)-ORIGIN
		for j in range(13):
			var tint := Color("456632").lerp(Color("a4a54c"),rng.randf())
			grass.leaf(at,Vector3.RIGHT.rotated(Vector3.UP,j*2.4+i),rng.randf_range(.09,.29),.15,.012,tint)
	var patch_mesh := MeshInstance3D.new()
	patch_mesh.mesh = grass.mesh_from_faces()
	patch_mesh.visibility_range_end = 42.
	add_child(patch_mesh)

# LN059의 낮은 돌담 위. 운동장 화단과 같은 꽃을 쓰되 별도 묶음으로 그린다.
func gym_verge(height_at: Callable) -> void:
	position = Vector3(272.,18.56,-164.)
	var rng := leaves.rng
	rng.seed = 5908
	var along := Vector2(1.,-.28).normalized()
	var uphill := along.orthogonal()
	for i in range(90):
		var distance_m := -.03+i*.186
		var axis := Vector2(263.8,-160.9)+along*distance_m
		var p := axis+uphill*rng.randf_range(1.33,1.83)
		var h: float = height_at.call(p)
		if not is_finite(h) or h<18.37 or h>18.9:
			continue
		var base := Vector3(p.x,h-.063,p.y)-position
		if i in [14,17,19,22,53,56,59,61,65,72,75]:
			sunflower(base,rng.randf_range(.87,1.57))
		if (i>26 and i<39) or i%6==1:
			continue
		for j in range(3):
			var root := base+Vector3(rng.randf_range(-.11,.11),-.024,rng.randf_range(-.11,.11))
			for k in range(12):
				var dir := Vector3.RIGHT.rotated(Vector3.UP,2.4*k+i)
				var color := Color("40532b").lerp(Color("96a540"),rng.randf())
				leaves.leaf(root,dir,rng.randf_range(.13,.41),.189,.019,color)
			pin(root,.28,.021)
	finish_vines()
	finish_parts()
	for child in get_children():
		child.visibility_range_end = 49.
