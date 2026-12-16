extends "res://world/buildings/Shop.gd"
## LN047의 B2262. +X는 오르막, +Z는 가게 밖. 지면보다 높은 두 쪽문을 함께 잇는다.
const BASE := Vector3(79.41,50.30,-136.60)
static var AXIS := Vector3(4.25,0,-7.04).normalized()

static func on_steps(point: Vector3) -> bool:
	var delta := point-BASE
	var u := delta.dot(AXIS)
	var d := delta.dot(AXIS.cross(Vector3.UP))
	return u>6.88 and u<8.37 and d>1.51 and d<3.47

const GREEN := "345856"
const METAL := "64665d"
const RED := "995344"
const CREAM := "e4d8b4"
const SLAB := "b5a994"
const WIDTH := 4.1115
var concrete: Texture2D
var boxes: Array[Rect2] = []
var levels := PackedFloat32Array()
var tubes := {}

func part_material(tint: String) -> Material:
	if tint==SLAB:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/RowPaving.gdshader")
		mat.set_shader_parameter("grain",concrete)
		return mat
	return super.part_material(tint)

func slab(x0: float,x1: float,d0: float,d1: float,h: float) -> void:
	var bounds := Rect2(x0,d0,x1-x0,d1-d0)
	boxes.append(bounds)
	levels.append(BASE.y+h)
	var c := bounds.get_center()
	piece(Vector3(c.x,h-.46,c.y),Vector3(x1-x0-.004,.92,d1-d0-.004),SLAB)
	piece(Vector3(c.x,h-.5,c.y),Vector3(x1-x0,.972,d1-d0),"69635c")

func local_point(at: Vector2) -> Vector2:
	var p := (Vector3(at.x,BASE.y,at.y)-BASE)*basis
	return Vector2(p.x,p.z)

func floor_at(at: Vector2,h: float) -> float:
	var p := local_point(at)
	for i in boxes.size():
		if boxes[i].has_point(p):
			return maxf(h,levels[i])
	return h

func blocked(at: Vector2) -> bool:
	if absf(at.x-83.)>5. or absf(at.y+139.)>6.:
		return false
	var p := local_point(at)
	if p.x>-.21 and p.x<8.42 and p.y>-.18 and p.y<.35:
		return true
	if p.x>-.15 and p.x<.48 and p.y>.14 and p.y<1.68:
		return true
	if p.x>0. and p.x<2.78 and absf(p.y-1.36)<.26:
		return true
	if p.x>7.85 and p.x<8.37 and p.y>1.52 and p.y<3.18:
		return true
	if p.x>4.46 and p.x<6.93 and p.y>1.31 and p.y<2.52:
		return true
	return false

func build(grit: Texture2D) -> void:
	var along := AXIS
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),BASE)
	concrete = grit
	load_type()
	# 출입구 바닥은 기초 위 45 cm. 옛 집터 계단이 끝나는 지점에 새 참을 댄다.
	for i in 3:
		slab(i*1.04,(i+1)*1.04,.012,1.445,.433)
	for i in 4:
		slab(3.12+i*1.27,3.12+(i+1)*1.27,.012,1.63,.453)
	slab(3.12,4.32,1.63,2.595,.458)
	slab(3.12,4.32,2.595,2.89,.526)
	slab(3.12,4.32,2.89,3.47,.624)
	for j in 5:
		slab(6.98,8.013,1.63+j*.321,1.63+(j+1)*.321,.611+.158*j)
	# 아래쪽 골목으로 떨어지는 모서리만 난간으로 막는다.
	for at: Vector2 in [Vector2(.065,.16),Vector2(.065,1.36),Vector2(1.29,1.36),Vector2(2.52,1.36)]:
		piece(Vector3(at.x,.865,at.y),Vector3(.042,.916,.042),GREEN)
		piece(Vector3(at.x,.463,at.y),Vector3(.118,.063,.118),METAL)
	for y: float in [.642,1.293]:
		piece(Vector3(1.293,y,1.36),Vector3(2.508,.043,.048),GREEN)
		piece(Vector3(.065,y,.736),Vector3(.046,.043,1.218),GREEN)
	for i in 15:
		piece(Vector3(.218+i*.153,.967,1.36),Vector3(.014,.658,.017),METAL)
	for side in 2:
		store(side)
	planters()
	handrail()
	umbrella_stand()
	finish_parts()
	finish_tubes(tubes)

func store(side: int) -> void:
	var off := WIDTH*side
	var tint := GREEN if side==0 else RED
	var at := off+1.606
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.814,2.224)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/RainRow.gdshader")
	paint.set_shader_parameter("sunny",side==1)
	paint.set_shader_parameter("grain",concrete)
	sheet.material = paint
	var curtain := MeshInstance3D.new()
	curtain.mesh = sheet
	curtain.position = Vector3(at,1.576,.061)
	add_child(curtain)
	for x: float in [at-1.425,at+1.425]:
		piece(Vector3(x,1.572,.071),Vector3(.057,2.262,.088),METAL)
	piece(Vector3(at,.488,.079),Vector3(2.803,.057,.054),METAL)
	for x: float in [at-.78,at+.78]:
		piece(Vector3(x,.593,.087),Vector3(.173,.034,.048),INK)
	# 위층 벽은 돌출 간판 그림자가 드리워질 만큼만 여백을 둔다.
	var sign_x := off+3.862
	piece(Vector3(sign_x,4.15,.369),Vector3(.138,1.134,.536),tint)
	for sign_side: float in [-1.,1.]:
		piece(Vector3(sign_x+sign_side*.071,4.15,.369),Vector3(.011,1.067,.469),CREAM)
		var words := "か\nさ\n修\n理" if side==0 else "洋\n裁"
		letter(words,Vector3(sign_x+sign_side*.08,4.145,.369),.154 if side==0 else .208,tint,sign_side*PI*.5,43.)
	piece(Vector3(at,3.874,.072),Vector3(3.047,.643,.118),tint)
	for h: float in [3.598,4.151]:
		piece(Vector3(at,h,.135),Vector3(2.948,.017,.015),CREAM)
	letter("雨つぶ傘店" if side==0 else "つばめ洋裁室",Vector3(at,3.876,.149),.345,CREAM,0.,49.)
	# 차양 바깥으로 나온 기존 지지대의 끝을 감싼다.
	for x: float in [off+.25,off+3.86]:
		span(Vector3(x,2.53,.084),Vector3(x,2.838,.835),.029,.042,METAL)
	piece(Vector3(off+2.054,2.759,.963),Vector3(3.918,.036,.04),tint)
	for x: float in [at-1.455,at+1.455]:
		for y: float in [3.624,4.112]:
			tube(tubes,Vector3(x,y,.139),.014,.022,METAL,0.,PI*.5)
	var door := off+3.562
	piece(Vector3(door,.479,.129),Vector3(.73,.046,.237),METAL)
	piece(Vector3(door,1.425,.056),Vector3(.438,.213,.03),tint)
	letter("本日休業" if side==0 else "予 約 制",Vector3(door,1.426,.078),.081,PAPER,0.,11.)
	piece(Vector3(door,2.489,.118),Vector3(.438,.093,.181),METAL)
	piece(Vector3(door,2.463,.211),Vector3(.373,.057,.04),CREAM)

func planters() -> void:
	var vine := preload("res://world/nature/Glory.gd").new()
	add_child(vine)
	vine.leaves.rng.seed = 2262
	piece(Vector3(5.69,.414,1.934),Vector3(2.061,.854,.575),SLAB)
	piece(Vector3(5.69,.841,1.934),Vector3(1.954,.044,.459),"514134")
	for j in 3:
		var x := 4.815+.876*j
		piece(Vector3(x,1.31,1.765),Vector3(.037,1.133,.043),GREEN)
	for y: float in [.982,1.21,1.435,1.66,1.871]:
		piece(Vector3(5.69,y,1.775),Vector3(1.849,.019,.019),GREEN)
	for j in 8:
		vine.climb(Vector3(4.842+j*.242,.861,1.963),.851+.167*cos(j*1.79),.174,j)
	vine.finish_vines()
	vine.finish_parts()
	var meadow: Mesh = preload("res://world/nature/Understory.gd").new().meadow()
	var border: Mesh = preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in 8:
		var x := .36+.333*i
		var h: float = [-.25,-.201,-.155,-.117,-.086,-.057,-.014,.01][i]
		for j in 2:
			var plant := MeshInstance3D.new()
			plant.mesh = meadow if (i+j)%3==0 else border
			plant.position = Vector3(x+.069*j,h-.023,1.755+.37*j+.087*sin(i))
			plant.rotation.y = i*2.47+j
			plant.scale = Vector3.ONE*(.92+.24*cos(i*1.7+j))
			plant.visibility_range_end = 29.
			add_child(plant)

func handrail() -> void:
	var a := Vector3(7.977,1.376,1.652)
	var b := Vector3(7.977,1.976,3.03)
	for p: Vector3 in [a,b]:
		tube(tubes,p-Vector3.UP*.55,.026,1.135,GREEN)
		tube(tubes,p,.041,.054,METAL)
	span(a,b,.058,.047,GREEN)
	span(a-Vector3.UP*.37,b-Vector3.UP*.37,.028,.027,GREEN)

func umbrella_stand() -> void:
	# 가게 귀퉁이에 둔 빗물받이와 손잡이가 다른 접힌 장우산 두 자루.
	var center := Vector3(.237,.433,.668)
	piece(center+Vector3.UP*.039,Vector3(.265,.076,.446),GREEN)
	for s: float in [-1.,1.]:
		piece(center+Vector3(.118*s,.278,0.),Vector3(.024,.027,.441),GREEN)
		piece(center+Vector3(0.,.278,.207*s),Vector3(.258,.027,.024),GREEN)
		for z: float in [-.207,.207]:
			piece(center+Vector3(.118*s,.15,z),Vector3(.022,.292,.022),GREEN)
	for i in 2:
		var p := center+Vector3(.036-.066*i,.076,-.109+.205*i)
		var color := RED if i==0 else "394456"
		var h := .655+.062*i
		tube(tubes,p+Vector3.UP*h*.5,.009,h+.04,METAL)
		for j in 8:
			var aim := Vector3.RIGHT.rotated(Vector3.UP,j*PI*.25)
			span(p+aim*.009+Vector3.UP*.093,p+aim*.043+Vector3.UP*(h-.059+.018*sin(j*2.)),.033,.032,color)
		tube(tubes,p+Vector3.UP*.414,.047,.038,INK)
		var last := p+Vector3.UP*h
		for j in range(1,11):
			var t := PI*j/10.
			var point := p+Vector3(.049*(1.-cos(t)),h+.049*sin(t),0.)
			span(last,point,.017,.018,"9e704b")
			last = point
		piece(last-Vector3.UP*.017,Vector3(.017,.044,.018),"9e704b")
