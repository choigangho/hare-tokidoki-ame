extends "res://world/districts/school/SchoolGarden.gd"
## LN136 붉은 기와집. 돌담 위 긴 밭은 집 뒤쪽 등고선과 나란하다.
const BED := Vector3(97.54,43.14,-115.46)
const ALONG := Vector3(.70710678,0,-.70710678)
const DOWN := Vector3(.70710678,0,.70710678)
const CORNER := Vector3(110.1,39.95,-113.71)
const END := Vector3(105.12,39.95,-118.57)
const ROCK := "726c63"
const LIP := "aca18d"
const POT := "ad6545"
var stone: Material
var cement: Texture2D

static func in_beds(at: Vector2) -> bool:
	var delta := Vector3(at.x,0.,at.y)-BED
	var x := delta.dot(ALONG)
	var z := delta.dot(DOWN)
	return (absf(x)<3. and absf(z)<1.65) or (x>3.49 and x<9.1 and z>.82 and z<2.53)

func part_material(tint: String) -> Material:
	if tint==ROCK:
		return stone
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [SOIL,LIP,CEDAR,RIM]:
		mat.albedo_texture = cement
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.36,1.36,1.36)
	return mat

func terrace(blockwork: Material,texture: Texture2D) -> void:
	stone = blockwork
	cement = texture
	transform = Transform3D(Basis(ALONG,Vector3.UP,DOWN),BED)
	leaves.rng.seed = 2282
	plot(.74,false)
	# 윗줄은 키가 낮은 잎채소와 꽃 몇 포기. 기존 감나무와 관목 사이를 비운다.
	var center := Vector3(.32,.04,-.81)
	piece(center,Vector3(4.21,.35,.88),SOIL)
	for side: float in [-1.,1.]:
		piece(center+Vector3(0,.045,side*.451),Vector3(4.3,.32,.053),CEDAR)
		piece(center+Vector3(side*2.12,.045,0),Vector3(.052,.32,.86),RIM)
		for j in range(5):
			piece(center+Vector3(j-2,.053,side*.492),Vector3(.064,.44,.062),WOOD)
	for i in range(10):
		for j in range(2):
			var root := center+Vector3(-1.84+i*.407,.17,j*.39-.19)
			var green := Color("40663b").lerp(Color("93ab49"),leaves.rng.randf())
			for k in range(18):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+i)
				leaves.leaf(root,axis,.245-k*.009,.064+k*.014,.061,green)
			pin(root,.29,.015)
	for x: float in [-1.56,-.97,-.63,2.03]:
		sunflower(center+Vector3(x,.17,-.29),leaves.rng.randf_range(.98,1.45))
	finish_vines()
	finish_parts()
	var house := HareGlory.new()
	add_child(house)
	var axis := CORNER.direction_to(END)
	house.global_transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	front(house)
	retaining()
	finish_parts()

# 두 집 높이가 4.4 m 달라지는 모서리. 계단 바깥선(x+북=225.6) 안에서 돌을 돌려 쌓는다.
func retaining() -> void:
	var corner := Vector3(112.47,39.95,-112.35)
	var axis := Vector3(-.70710678,0,-.70710678)
	var local_frame := global_transform.affine_inverse()*Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),corner)
	piece(local_frame*Vector3(1.44,-2.62,-.44),Vector3(4.06,5.21,1.41),ROCK,local_frame.basis)
	piece(local_frame*Vector3(1.44,-.034,-.44),Vector3(4.11,.093,1.47),LIP,local_frame.basis)
	piece(local_frame*Vector3(.17,-2.62,-1.91),Vector3(1.5,5.21,1.56),ROCK,local_frame.basis)
	piece(local_frame*Vector3(.17,-.034,-1.935),Vector3(1.55,.093,1.52),LIP,local_frame.basis)
	inn_veranda(local_frame)
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	add_child(ivy)
	ivy.transform = local_frame
	ivy.leaves.rng.seed = 2282136
	for j in range(25):
		var x := -.48+.108*j
		var drop := .37+.68*pow(cos(j*.28),2)+ivy.leaves.rng.randf_range(.0,.46)
		ivy.tendril(ivy,Vector3(x,-.034,.33),drop,j*1.7,true)
	ivy.finish_bank()
	# 텃밭에서 계단을 내려다보는 가장자리. 돌 안쪽에 흙을 담고 수국을 심는다.
	var flowers := Foliage.new().build(true,false)
	var herbs := Foliage.new().build(false,false)
	for j in range(6):
		var along := 4.16+j*.77
		var level := -.05 if j<4 else -.085
		piece(Vector3(along,level-.15,1.28),Vector3(.768,.47,.32),ROCK)
		piece(Vector3(along,level+.109,1.28),Vector3(.768,.075,.36),LIP)
		sprout(herbs,Vector3(along,level-.07,.923),1.17+j*.043,1.87*j)
	# 긴 돌띠를 계단 쪽으로 꺾어 첫 단 옆의 삼각형 흙면을 받친다.
	piece(Vector3(8.64,-.74,1.564),Vector3(.51,1.49,.87),ROCK)
	piece(Vector3(8.65,.029,1.565),Vector3(.501,.094,.91),LIP)
	var overhang := preload("res://world/nature/BankPlants.gd").new()
	add_child(overhang)
	overhang.position = Vector3(8.931,.061,2.039)
	overhang.rotation.y = PI*.5
	overhang.leaves.rng.seed = 13692
	for j in range(10):
		overhang.tendril(overhang,Vector3(j*.099,-.013,0),.51+.42*sin(j*.34),j*2.3,true)
	overhang.finish_bank()
	# 윗밭 모서리의 급경사 위에 작은 단을 내려가며 쌓는다.
	for i in range(4):
		var at := Vector3(105.02+.36*i,43.18-.417*i,-119.73+.36*i)
		var step := global_transform.affine_inverse()*Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),at)
		piece(step*Vector3(0,-1.76,.10),Vector3(.52,3.49,.875),ROCK,step.basis)
		piece(step*Vector3(0,-.026,.10),Vector3(.505,.095,.904),LIP,step.basis)
		piece(step*Vector3(0,.025,.08),Vector3(.404,.054,.744),SOIL,step.basis)
		for side: float in [-1.,1.]:
			sprout(herbs if i==3 or side<0 else flowers,step*Vector3(0,.044,.08+side*.169),.77+.11*i,2.3*i+side)

# 여관 별채의 반대편. 공용 계단 난간보다 안쪽, 기존 담쟁이 돌담 위에만 세운다.
func inn_veranda(frame: Transform3D) -> void:
	var guard := HareStructure.new()
	add_child(guard)
	guard.transform = frame
	for h: float in [.206,.765]:
		guard.piece(Vector3(1.444,h,.115),Vector3(3.922,.063,.055),"593e32")
	guard.piece(Vector3(1.444,.823,.115),Vector3(3.96,.058,.107),WOOD)
	for i in 5:
		var x := -.482+i*.963
		guard.piece(Vector3(x,.415,.115),Vector3(.073,.812,.074),"593e32")
		guard.piece(Vector3(x,.066,.115),Vector3(.104,.137,.105),FRAME)
		if i==4:
			break
		for j in 7:
			guard.piece(Vector3(x+.12*(j+1),.486,.125),Vector3(.03,.517,.028),CEDAR)
	# 모서리에서 벽을 향해 돌아가는 두 토막은 서로 길이가 다르다.
	for i in 2:
		var x := -.482 if i==0 else 3.37
		var length_m := 1.354 if i==0 else .884
		for h: float in [.206,.765,.823]:
			guard.piece(Vector3(x,h,.115-length_m*.5),Vector3(.058,.053,length_m),WOOD if h>.8 else "593e32")
		guard.piece(Vector3(x,.419,.115-length_m),Vector3(.071,.831,.077),"593e32")
		var count := ceili(length_m/.125)
		for j in range(1,count):
			guard.piece(Vector3(x,.486,.115-length_m*j/count),Vector3(.028,.52,.032),CEDAR)
	guard.finish_parts()
	var hedge := Foliage.new().build(false,false)
	for i in 6:
		var x := -.215+i*.407
		guarded_bed(frame,hedge,x,i)

func guarded_bed(frame: Transform3D,hedge: Mesh,x: float,i: int) -> void:
	var p := frame*Vector3(x,.133,-.214)
	piece(p,Vector3(.401,.244,.378),RIM,frame.basis)
	piece(p+Vector3.UP*.113,Vector3(.398,.047,.42),CEDAR,frame.basis)
	piece(p+Vector3.UP*.139,Vector3(.387,.012,.348),SOIL,frame.basis)
	sprout(hedge,p+Vector3.UP*.116,.81+.28*cos(i*1.2),i*1.68)

func sprout(mesh: Mesh,root: Vector3,factor: float,turn: float) -> void:
	var plant := MeshInstance3D.new()
	plant.mesh = mesh
	plant.position = root
	plant.rotation.y = turn
	plant.scale = Vector3.ONE*factor
	plant.visibility_range_end = 48.
	add_child(plant)


func front(house: HareGlory) -> void:
	# 아래쪽 집터의 얇은 포장판을 받치고 계단 쪽 돌축대까지 연결한다.
	var frame := global_transform.affine_inverse()*house.global_transform
	piece(frame*Vector3(3.47,-2.28,.39),Vector3(6.96,4.5,.98),ROCK,frame.basis)
	piece(frame*Vector3(3.47,-.077,.43),Vector3(7.,.132,1.01),LIP,frame.basis)
	finish_parts()
	house.leaves.rng.seed = 136
	# 작은 젖빛 창의 세로살과 창턱, 큰 창의 깊은 차양.
	for y: float in [1.97,2.68]:
		house.piece(Vector3(1.69,y,.123),Vector3(.98,.034,.048),FRAME)
		for x: float in [1.25,2.13]:
			house.piece(Vector3(x,y,.064),Vector3(.043,.042,.121),FRAME)
	for j in range(8):
		house.piece(Vector3(1.284+.116*j,2.325,.128),Vector3(.017,.71,.018),GREEN)
	house.piece(Vector3(5.19,2.84,.201),Vector3(1.97,.061,.435),FRAME,Basis(Vector3.RIGHT,.13))
	for x: float in [4.39,5.99]:
		house.span(Vector3(x,2.58,.035),Vector3(x,2.79,.36),.032,.035,WOOD)
	house.shelf(5.19,1.334,1.87)
	for x: float in [4.76,5.62]:
		house.piece(Vector3(x,1.453,.262),Vector3(.812,.184,.308),POT)
		house.piece(Vector3(x,1.546,.262),Vector3(.85,.042,.347),"cf8761")
		house.piece(Vector3(x,1.571,.262),Vector3(.791,.012,.293),SOIL)
		for i in range(4):
			var root := Vector3(x-.294+i*.197,1.566,.28)
			house.climb(root,house.leaves.rng.randf_range(.26,.47),.02,i)
	house.finish_vines()
	house.finish_parts()
