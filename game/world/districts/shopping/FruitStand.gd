extends "res://world/buildings/Shop.gd"
## 과수원 돌단 아래, 좁은 길을 향해 선 무인 판매대.
const BOARD := "996943"
const EDGE := "c19159"
const POST := "75503a"
const PAINT := "476e68"
const ORIGIN := Vector3(143.95,27.18,-111.41)
const SIDE := Vector3(.6,0,.8)
const FRONT := Vector3(-.8,0,.6)

static func blocks(at: Vector2) -> bool:
	var d := at-Vector2(ORIGIN.x,ORIGIN.z)
	return d.length_squared()<1.4 and absf(d.dot(Vector2(.6,.8)))<.91 and absf(d.dot(Vector2(-.8,.6)))<.54

func build() -> void:
	position = ORIGIN
	basis = Basis(SIDE,Vector3.UP,FRONT)
	load_type()
	for x: float in [-.56,.56]:
		piece(Vector3(x,.56,-.21),Vector3(.068,2.86,.068),POST)
		piece(Vector3(x,-.06,.21),Vector3(.063,1.66,.063),POST)
		piece(Vector3(x,.722,0),Vector3(.065,.09,.59),BOARD)
		span(Vector3(x,1.60,-.21),Vector3(x,1.88,.19),.045,.05,BOARD)
		span(Vector3(x,2.01,-.36),Vector3(x,1.86,.42),.054,.065,POST)
	span(Vector3(-.56,.36,-.21),Vector3(.56,.11,-.21),.065,.085,POST)
	for j in range(5):
		piece(Vector3(0,.79,-.24+j*.12),Vector3(1.31,.045,.116),BOARD)
	var pitch := Basis(Vector3.RIGHT,.19)
	for j in range(13):
		var roof := Vector3((j-6)*.115,1.983,.035)
		piece(roof,Vector3(.116,.031,.846),PAINT,pitch)
		piece(roof+Vector3(.054,.018,0),Vector3(.013,.028,.845),PAINT,pitch)
	piece(Vector3(0,1.59,-.156),Vector3(1.21,.254,.04),PAPER)
	letter("朝 摘 み レ モ ン",Vector3(0,1.59,-.132),.128,PAINT)
	for j in range(3):
		piece(Vector3(0,1.06+j*.125,-.245),Vector3(1.16,.118,.025),BOARD)
	for x: float in [-.33,.105]:
		piece(Vector3(x,.84,0),Vector3(.414,.047,.445),POST)
		for side: float in [-1,1]:
			piece(Vector3(x+side*.196,.90,0),Vector3(.02,.144,.44),EDGE)
			for y: float in [.866,.928]:
				piece(Vector3(x,y,.221*side),Vector3(.413,.053,.018),EDGE)
	piece(Vector3(-.115,.796,.309),Vector3(.43,.121,.015),PAPER)
	letter("１個  ５０円",Vector3(-.115,.796,.32),.072,INK)
	piece(Vector3(.477,.941,.03),Vector3(.22,.255,.214),PAINT)
	piece(Vector3(.477,1.077,.03),Vector3(.24,.028,.234),PAINT)
	piece(Vector3(.477,1.092,.03),Vector3(.093,.004,.013),INK)
	letter("料金箱",Vector3(.477,.982,.14),.052,PAPER)
	finish_parts()
	fruit()
	# 비탈을 따라 기둥 옆과 석축 갓 사이에 풀을 심는다.
	var grass := preload("res://world/buildings/Border.gd").new().build(false)
	for root: Vector3 in [Vector3(-1.18,.18,.28),Vector3(-.95,.15,.25),Vector3(-.44,.28,-.39),Vector3(.27,-.11,.18),Vector3(.72,-.24,.2),Vector3(1.17,-.46,.29)]:
		var tuft := MeshInstance3D.new()
		tuft.mesh = grass
		tuft.position = root
		tuft.rotation.y = root.x*12.
		tuft.visibility_range_end = 36.
		add_child(tuft)

func fruit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 119
	var fruit_mesh := SphereMesh.new()
	fruit_mesh.radial_segments = 10
	fruit_mesh.rings = 6
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .67
	fruit_mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = fruit_mesh
	batch.instance_count = 48
	var k := 0
	for x: float in [-.33,.105]:
		for layer in range(2):
			for i in range(4-layer):
				for j in range(4-layer):
					if layer and i==2 and j==2:
						continue
					var at := Vector3(x+(i-1.5+.5*layer)*.091,.905+layer*.061,(j-1.5+.5*layer)*.099)
					at += Vector3(rng.randf_range(-.006,.006),rng.randf_range(-.004,.005),rng.randf_range(-.005,.005))
					var rot := Basis(Vector3.UP,rng.randf_range(-.5,.5))*Basis(Vector3.RIGHT,rng.randf_range(1.22,1.84))
					batch.set_instance_transform(k,Transform3D(rot.scaled_local(Vector3(.085,.055,.085)),at))
					batch.set_instance_color(k,Color("f4ab14").lerp(Color("a7bc26"),rng.randf()))
					k+=1
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_end = 48
	add_child(node)
