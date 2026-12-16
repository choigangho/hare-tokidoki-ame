extends "res://world/buildings/Shop.gd"
## B2307. 벽 앞쪽 약 50 cm 안에 나무 진열장과 풍경을 둔다.
const DARK := "543d30"
const WOOD := "915d3c"
const OCEAN := "2b535a"
const CERAMIC := ["b74730","d9c9a3","538483","c4a469","425e70"]
const TAG := ["ede0bc","659893","c76e52","d9c393","7696ad"]
var tubes := {}
var paper := SurfaceTool.new()

func part_material(tint: String) -> Material:
	if tint in [WOOD,DARK]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in CERAMIC:
		mat.roughness = .19
	return mat

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	var axis := Vector3(-9.08,0,4.51).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	position = Vector3(26.17,3.25,-.05)+axis*5.34
	# 다섯 칸 중 오른쪽 한 칸은 가게 이름과 영업 팻말에 쓴다.
	piece(Vector3(2.27,1.585,.116),Vector3(4.63,2.35,.119),"48362b")
	for j in 32:
		piece(Vector3(.073+j*.142,1.60,.188),Vector3(.138,2.245,.032),WOOD if j%5 else "865537")
	for j in 6:
		piece(Vector3(.903*j,1.518,.292),Vector3(.067,2.345,.266),DARK)
	for h: float in [.465,.856,1.334,2.49,2.737]:
		piece(Vector3(2.26,h,.309),Vector3(4.626,.059,.342),DARK)
		piece(Vector3(2.26,h+.029,.311),Vector3(4.635,.012,.352),WOOD)
	for j in 5:
		var x := .451+j*.903
		piece(Vector3(x,.655,.404),Vector3(.827,.338,.045),OCEAN)
		piece(Vector3(x,.718,.437),Vector3(.157,.031,.039),"b49867")
		for k in 7:
			piece(Vector3(x+(k-3)*.117,2.613,.407),Vector3(.024,.219,.031),WOOD)
	piece(Vector3(2.267,.224,.25),Vector3(4.54,.449,.323),DARK)
	for j in 6:
		piece(Vector3(.903*j,.223,.4),Vector3(.066,.45,.062),WOOD)
	paper.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bay in 4:
		for j in 3:
			var index := bay*3+j
			var x := .187+bay*.903+j*.267
			chime(x,2.228-.22*absf(sin(index*1.91)),index)
			var tint: String = CERAMIC[(index+2)%5]
			var base := Vector3(x,.897,.338)
			tube(tubes,base,.095,.023,DARK)
			tube(tubes,base+Vector3.UP*.044,.061,.076,tint)
			tube(tubes,base+Vector3.UP*.094,.086,.047,tint)
			tube(tubes,base+Vector3.UP*.119,.088,.012,PAPER)
			tube(tubes,base+Vector3.UP*.125,.073,.006,"403d34")
	paper.generate_normals()
	var slips := MeshInstance3D.new()
	slips.mesh = paper.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Petals.gdshader")
	slips.material_override = mat
	slips.extra_cull_margin = .17
	add_child(slips)
	piece(Vector3(4.06,1.915,.275),Vector3(.663,1.044,.088),OCEAN)
	letter("風 鈴",Vector3(4.06,2.156,.327),.188,PAPER)
	letter("汐 待 堂",Vector3(4.06,1.777,.327),.126,PAPER)
	piece(Vector3(4.06,1.986,.328),Vector3(.417,.006,.008),PAPER)
	piece(Vector3(4.06,1.064,.29),Vector3(.485,.231,.045),WOOD)
	letter("支度中",Vector3(4.06,1.069,.316),.105,PAPER)
	# 골목 입구에서 보이는 작은 돌출 간판.
	for y: float in [2.4,2.891]:
		piece(Vector3(4.651,y,.423),Vector3(.043,.044,.869),DARK)
	piece(Vector3(4.651,2.64,.586),Vector3(.066,.453,.461),OCEAN)
	for s: float in [-1.,1.]:
		letter("風鈴",Vector3(4.651+s*.037,2.645,.586),.149,PAPER,s*PI*.5)
	finish_tubes(tubes,18)
	finish_parts()
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 42.

func chime(x: float,h: float,index: int) -> void:
	var tint: String = CERAMIC[index%5]
	var root := Vector3(x,h,.347)
	tube(tubes,root+Vector3.UP*((2.467-h)*.5),.003,2.467-h,DARK)
	tube(tubes,root+Vector3.UP*.095,.026,.039,"ae9564")
	for j in 8:
		var y := .012*j
		var r := .081*sqrt(1.-pow(y/.099,2))
		tube(tubes,root+Vector3.UP*y,r,.014,PAPER if j==2 else tint)
	tube(tubes,root,.085,.013,tint)
	tube(tubes,root-Vector3.UP*.037,.004,.078,DARK)
	tube(tubes,root-Vector3.UP*.078,.015,.039,"ab854f")
	var length_m := .32+.098*cos(index*1.33)
	for i in 10:
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var t := (i+uv.y)/10.
			var bend := t*t
			var turn := sin(1.31*index+t*2.4)*.52
			var across := Vector3(cos(turn),0,sin(turn))
			var center := root+Vector3(.035*bend*sin(index),-.09-length_m*t,.054*bend)
			paper.set_color(Color(PAPER if i==8 else TAG[(index*3)%5]).srgb_to_linear())
			paper.set_uv(Vector2(.094*bend,0))
			paper.add_vertex(center+across*((uv.x-.5)*.083))
