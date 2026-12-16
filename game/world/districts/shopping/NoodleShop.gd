extends "res://world/buildings/Shop.gd"
## B2297.3. 언덕을 내려오며 격자창 너머로 먼저 불빛이 보이고, 문을 지나면 항구가 열린다.
const DARK := "432d25"
const CEDAR := "86533a"
const LIGHT := "ffd698"
const RUST := "b94429"
const METAL := "465a5b"

func part_material(tint: String) -> Material:
	if timber and tint in [CEDAR,DARK]:
		return joinery(tint)
	if tint==LIGHT:
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://shaders/SoupGlass.gdshader")
		glass.set_shader_parameter("origin",position)
		glass.set_shader_parameter("along",basis.x)
		glass.set_shader_parameter("grain",timber)
		return glass
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==RUST:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .65
	return mat

func build() -> void:
	position = Vector3(39.38,23.9,-84.02)
	var along := Vector3(-6.7,0,8.21).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	load_type()
	# 높은 쪽 창 아래는 골목 바닥보다 한 뼘 위까지 판벽을 남긴다.
	for i in 3:
		var x := .75+i*1.03
		var bottom := 1.28-.22*i
		var h := 2.22-bottom
		var y := bottom+h*.5
		piece(Vector3(x,y,.071),Vector3(1.03,h,.038),DARK)
		piece(Vector3(x,y,.092),Vector3(.95,h-.089,.012),LIGHT)
		for j in 9:
			piece(Vector3(x+(j-4)*.103,y,.117),Vector3(.019,h,.044),CEDAR)
		for level: float in [bottom+.02,1.72,2.04,2.20]:
			piece(Vector3(x,level,.137),Vector3(1.03,.038,.021),DARK)
		piece(Vector3(x,bottom-.037,.103),Vector3(1.034,.064,.166),CEDAR)
	for i in 4:
		var bottom := .79-.22*i
		piece(Vector3(.235+i*1.03,(2.46+bottom)*.5,.107),Vector3(.071,2.46-bottom,.094),DARK)
	piece(Vector3(1.782,2.338,.104),Vector3(3.21,.184,.11),CEDAR)
	letter("中 華 そ ば　 坂 の 舟",Vector3(1.78,2.34,.162),.137,PAPER)
	entrance()
	awning()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 68.

func entrance() -> void:
	# 벽에서 24 cm 안쪽은 비보행 영역이다. 내리막에 드러나는 문턱 옆면은 길 아래로 내린다.
	piece(Vector3(4.35,-.178,.115),Vector3(1.59,.436,.226),"877f72")
	for i in 5:
		piece(Vector3(3.716+i*.317,.048,.118),Vector3(.312,.023,.233),"aaa393")
	for depth: float in [.068,.12]:
		piece(Vector3(4.35,.064,depth),Vector3(1.46,.012,.013),METAL)
	for x: float in [3.99,4.72]:
		piece(Vector3(x,1.04,.052),Vector3(.72,1.94,.039),DARK)
		piece(Vector3(x,1.29,.078),Vector3(.64,1.25,.018),"857467")
		for i in 7:
			piece(Vector3(x+.084*(i-3),1.04,.095),Vector3(.021,1.88,.028),CEDAR)
		for y: float in [.14,.68,1.03,1.91]:
			piece(Vector3(x,y,.114),Vector3(.69,.052,.027),CEDAR)
		piece(Vector3(x+signf(4.35-x)*.29,1,.154),Vector3(.025,.25,.063),"b89156")
	piece(Vector3(4.35,2.065,.168),Vector3(1.62,.035,.038),CEDAR)
	for x: float in [3.61,5.09]:
		piece(Vector3(x,2.073,.098),Vector3(.042,.055,.19),DARK)
	for i in 4:
		var mesh := QuadMesh.new()
		mesh.size = Vector2(.341,.616)
		mesh.subdivide_width = 14
		mesh.subdivide_depth = 10
		var dye := ShaderMaterial.new()
		dye.shader = preload("res://shaders/DyedCloth.gdshader")
		dye.set_shader_parameter("panel",float(i))
		mesh.material = dye
		var cloth := MeshInstance3D.new()
		cloth.mesh = mesh
		cloth.position = Vector3(4.35+(i-1.5)*.352,1.762,.193)
		cloth.extra_cull_margin = .19
		cloth.visibility_range_end = 68.
		add_child(cloth)
	# 처마 끝 두 면에 등 글씨가 보여 오르막에서도 입구가 보인다.
	var center := Vector3(5.218,2.015,.26)
	piece(center,Vector3(.212,.444,.215),RUST)
	for s: float in [-1,1]:
		piece(center+Vector3(0,s*.236,0),Vector3(.25,.036,.25),DARK)
		for z: float in [-.109,.109]:
			piece(center+Vector3(s*.107,0,z),Vector3(.014,.45,.014),DARK)
		letter("そ\nば",center+Vector3(s*.109,0,0),.111,PAPER,s*PI/2)
	piece(center+Vector3(0,.325,0),Vector3(.016,.15,.016),DARK)
	letter("麺",center+Vector3(0,0,.11),.143,PAPER)

func awning() -> void:
	# 옆 가게는 닫힌 셔터 위에 빛바랜 철제 차양을 걸친다.
	piece(Vector3(7.95,2.556,.481),Vector3(5.09,.036,.995),METAL,Basis(Vector3.RIGHT,.226))
	piece(Vector3(7.95,2.394,.965),Vector3(5.102,.114,.04),METAL)
	piece(Vector3(7.95,2.345,.971),Vector3(5.12,.019,.049),"93a398")
	for i in 15:
		piece(Vector3(5.434+i*.36,2.58,.481),Vector3(.018,.025,.99),METAL,Basis(Vector3.RIGHT,.226))
	for x: float in [5.49,7.11,8.73,10.39]:
		span(Vector3(x,2.606,.013),Vector3(x,2.394,.963),.039,.052,METAL)
		span(Vector3(x,2.11,.024),Vector3(x,2.426,.759),.028,.035,METAL)
