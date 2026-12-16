extends "res://world/buildings/Shop.gd"
## LN022 마지막 층계참에서 보이는 B2071 미닫이와 비탈 밭.
const POST := "624636"
const SLAT := "936c4e"
const EDGE := "a89d89"
const STONE := "665e51"
const BED := "645037"
const ZINC := "455557"
var masonry: Material
var grain: Texture2D

func part_material(tint: String) -> Material:
	if tint==STONE:
		return masonry
	if tint in [POST,SLAT]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==EDGE or tint==BED:
		mat.albedo_texture = grain
		mat.albedo_color *= Color(1.43,1.43,1.43)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func terrace(a: Vector2,b: Vector2,width: float,h: float) -> void:
	var p := Vector3(a.x,h,-a.y)
	var q := Vector3(b.x,h,-b.y)
	span(p-Vector3.UP*2.07,q-Vector3.UP*2.07,width,4.,STONE)
	span(p-Vector3.UP*.04,q-Vector3.UP*.04,width+.012,.08,BED)

func banks() -> void:
	# 양쪽 계단을 놓으며 잘라낸 흙의 열린 단면 뒤를 아래부터 받친다.
	terrace(Vector2(270.81,288.21),Vector2(277.59,288.21),2.52,44.21)
	terrace(Vector2(271.02,289.93),Vector2(277.28,289.93),2.47,45.44)
	terrace(Vector2(270.12,287.75),Vector2(271.75,287.75),1.71,46.32)
	terrace(Vector2(271.02,292.5),Vector2(277.2,292.5),3.62,46.08)
	terrace(Vector2(272.31,287.86),Vector2(274.52,288.69),.83,46.08)
	terrace(Vector2(271.03,290.51),Vector2(274.06,291.50),.98,47.22)
	terrace(Vector2(273.10,291.53),Vector2(273.10,294.78),1.42,47.39)
	terrace(Vector2(276.22,290.76),Vector2(276.83,293.89),.72,46.59)
	terrace(Vector2(273.71,294.48),Vector2(276.51,294.48),1.08,47.28)
	# 1층 마당에서 내려가는 쪽 담. 기존 부지의 톱니 모양 끝을 덮는다.
	var end := Vector3(271.08,47.99,-287.66)
	var start := Vector3(267.24,47.99,-286.89)
	span(start-Vector3.UP*1.67,end-Vector3.UP*1.67,.38,3.62,STONE)
	span(start+Vector3.UP*.16,end+Vector3.UP*.16,.392,.081,EDGE)
	for i in 5:
		piece(start.lerp(end,i*.25)+Vector3.UP*.525,Vector3(.04,.668,.04),ZINC)
	for h: float in [.34,.835]:
		span(start+Vector3.UP*h,end+Vector3.UP*h,.042,.043,ZINC)
	span(end-Vector3.UP*1.64,Vector3(271.08,46.35,-288.52),.28,3.58,STONE)
	span(end+Vector3.UP*.16,Vector3(271.08,48.15,-288.52),.29,.082,EDGE)

func gate() -> void:
	for z: float in [-288.61,-289.36,-290.11]:
		piece(Vector3(271.136,48.105,z),Vector3(.098,1.157,.097),POST)
		piece(Vector3(271.136,48.697,z),Vector3(.131,.051,.129),ZINC)
	for i in 24:
		piece(Vector3(271.147,48.174,-288.649-i*.062),Vector3(.04,.857,.046),SLAT)
	for h: float in [47.82,48.51]:
		piece(Vector3(271.104,h,-289.36),Vector3(.061,.077,1.493),POST)
	piece(Vector3(271.207,48.227,-289.284),Vector3(.046,.181,.034),ZINC)
	piece(Vector3(271.223,48.414,-288.821),Vector3(.204,.288,.369),"924637")
	piece(Vector3(271.219,48.574,-288.821),Vector3(.254,.044,.408),"733b30",Basis(Vector3.BACK,-.113))
	piece(Vector3(271.332,48.493,-288.821),Vector3(.021,.033,.306),"312e26")
	piece(Vector3(271.331,48.381,-288.821),Vector3(.012,.055,.152),PAPER)
	for i in 3:
		piece(Vector3(271.008-i*.275,47.36+i*.153,-289.36),Vector3(.281,.666,1.52),EDGE)
	for i in 6:
		piece(Vector3(270.01-.304*i,48.014,-289.54-.316*i),Vector3(.692,.048,.426),EDGE,Basis(Vector3.UP,-.77))

func porch() -> void:
	var origin := Vector3(267.8878,48.,-291.448)
	# 축은 문을 바라볼 때 오른쪽과 집 바깥 방향.
	var frame := Basis(Vector3(-.18897,0,-.98198),Vector3.UP,Vector3(.98198,0,-.18897))
	piece(origin+frame*Vector3(0,.043,.355),Vector3(1.936,.098,.79),EDGE,frame)
	piece(origin+frame*Vector3(0,2.299,.412),Vector3(2.147,.09,.951),ZINC,frame*Basis(Vector3.RIGHT,.14))
	piece(origin+frame*Vector3(0,2.19,.867),Vector3(2.178,.103,.068),POST,frame)
	for i in 7:
		piece(origin+frame*Vector3((i-3)*.317,2.233,.416),Vector3(.056,.058,.858),SLAT,frame*Basis(Vector3.RIGHT,.14))
	for x: float in [-.887,.887]:
		piece(origin+frame*Vector3(x,1.107,.075),Vector3(.089,2.13,.122),POST,frame)
		span(origin+frame*Vector3(x,1.815,.091),origin+frame*Vector3(x,2.173,.654),.061,.056,POST)
	piece(origin+frame*Vector3(0,2.159,.273),Vector3(.316,.081,.153),PAPER,frame)

func garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2071
	var pots := preload("res://world/buildings/Border.gd").new().build(true)
	for p: Vector3 in [Vector3(268.51,48.02,-290.26),Vector3(268.86,48.02,-289.95),Vector3(268.09,48,-292.72)]:
		var flower := MeshInstance3D.new()
		flower.mesh = pots
		add_child(flower)
		flower.position = p
		flower.rotation.y = rng.randf_range(0,TAU)
		flower.scale = Vector3.ONE*rng.randf_range(.84,1.12)
		flower.visibility_range_end = 48.
	# 담 바깥으로 튀어나온 옛 포장 끝은 낮은 꽃상자로 덮는다.
	piece(Vector3(271.342,45.917,-287.47),Vector3(2.5,4.20,.864),STONE)
	piece(Vector3(271.342,48.069,-287.47),Vector3(2.5,.112,.864),BED)
	for sign_z: float in [-1.,1.]:
		piece(Vector3(271.342,48.084,-287.47+.41*sign_z),Vector3(2.5,.239,.077),POST)
		piece(Vector3(271.342+1.22*sign_z,48.084,-287.47),Vector3(.076,.239,.822),POST)
	var grass := preload("res://world/buildings/Border.gd").new()
	grass.rng.seed = 108
	for j in 3:
		var at := Vector3(269.52+j*.945,47.938,-292.46)
		piece(at-Vector3.UP*.147,Vector3(.897,.326,2.545),BED)
		for side: float in [-1.,1.]:
			piece(at+Vector3(side*.443,-.126,0),Vector3(.041,.39,2.59),SLAT)
			piece(at+Vector3(0,-.126,side*1.267),Vector3(.886,.39,.045),POST)
		for k in 10:
			var root := at+Vector3(.179 if k%2==0 else -.179,.015,.49*((k >> 1)-2))
			for i in 17:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4+k)
				var tint := Color("41623d").lerp(Color("a2b64f"),rng.randf())
				grass.leaf(root,axis,rng.randf_range(.16,.33),rng.randf_range(.108,.235),.058,tint)
	var patch := MeshInstance3D.new()
	add_child(patch)
	patch.mesh = grass.mesh_from_faces()
	patch.visibility_range_end = 52.

func verge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 410108
	var bloom := preload("res://world/buildings/Border.gd").new().build(true,false)
	# 담 바깥으로 튀어나온 옛 포장 끝은 낮은 꽃상자로 덮는다.
	piece(Vector3(271.342,45.917,-287.47),Vector3(2.5,4.20,.864),STONE)
	piece(Vector3(271.342,48.069,-287.47),Vector3(2.5,.112,.864),BED)
	for sign_z: float in [-1.,1.]:
		piece(Vector3(271.342,48.084,-287.47+.41*sign_z),Vector3(2.5,.239,.077),POST)
		piece(Vector3(271.342+1.22*sign_z,48.084,-287.47),Vector3(.076,.239,.822),POST)
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	var clumps: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	# 돌담 틈과 계단 바깥 흙 위에서만 자라게 한다.
	for row: Array in [
		[Vector3(270.32,48.125,-287.51),Vector3(272.4,48.125,-287.49),.21,34],
		[Vector3(273.18,47.22,-291.04),Vector3(273.88,47.22,-291.41),.19,15],
		[Vector3(273.58,47.39,-291.73),Vector3(273.57,47.39,-293.99),.162,33],
		[Vector3(272.47,46.08,-287.93),Vector3(274.39,46.08,-288.62),.27,28],
		[Vector3(276.27,46.59,-290.94),Vector3(276.74,46.59,-293.76),.172,29],
		[Vector3(270.18,46.32,-287.99),Vector3(271.56,46.32,-288.14),.193,20],
		[Vector3(273.67,47.28,-294.64),Vector3(276.39,47.28,-294.83),.104,24]]:
		var a: Vector3 = row[0]
		var b: Vector3 = row[1]
		var side := a.direction_to(b).cross(Vector3.UP)
		var reach: float = row[2]
		var count: int = row[3]
		for i in count:
			var root := a.lerp(b,(i+rng.randf())/count)+side*rng.randf_range(-reach,reach)-Vector3.UP*.017
			var size_m := rng.randf_range(.69,1.12)
			var axes := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size_m)
			if i%7==2:
				flowers.append(Transform3D(axes,root))
			else:
				clumps.append(Transform3D(axes,root))
	for flowering: bool in [false,true]:
		var items := flowers if flowering else clumps
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = bloom if flowering else grass
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.visibility_range_end = 49.
		add_child(node)

func build(wood: Texture2D,rock: Material,concrete: Texture2D) -> void:
	timber = wood
	masonry = rock
	grain = concrete
	banks()
	gate()
	porch()
	garden()
	verge()
	finish_parts()
