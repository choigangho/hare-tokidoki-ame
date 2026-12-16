extends "res://Structure12.gd"
## B2280 북쪽. 윗집에서 내려다보이는 2층 벽은 아랫층보다 0.8 m 물러나 있다.
const ZINC := "8a9089"
const DARK := "474643"
const OAK := "644d3b"
const CLIP := "508282"
var panes := SurfaceTool.new()
var cloth := SurfaceTool.new()
var cloth_vertices := 0
var pipes := {}

const STONE := "70685f"
var concrete: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE and concrete:
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.55,1.55,1.55)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func build(glass: Material,stone: Texture2D) -> void:
	concrete = stone
	var west := Vector3(-9.098,0,.265).normalized()
	basis = Basis(west,Vector3.UP,west.cross(Vector3.UP))
	position = Vector3(82.345,39.9,-103.09)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	window(1.54,1.48,.84,.75,.31,true)
	window(3.64,1.24,1.69,1.22,.64,false)
	window(7.02,1.14,2.37,1.87,.43,false)
	finish_windows(glass)
	# 한 층 아래 옥상의 턱 위에 난간을 올린다. 전선이 내려오는 자리는 비운다.
	for h: float in [.315,.991]:
		piece(Vector3(6.69,h,.806),Vector3(4.84,.041,.043),DARK)
		for x: float in [4.28,9.09]:
			piece(Vector3(x,h,.416),Vector3(.043,.041,.799),DARK)
	for i in 33:
		var x := 4.28+4.81*i/32.
		var thick := .041 if i%8==0 else .016
		piece(Vector3(x,.577,.806),Vector3(thick,.85,thick),DARK)
	for x: float in [4.28,9.09]:
		piece(Vector3(x,.156,.424),Vector3(.051,.32,.066),DARK)
		for j in range(5):
			piece(Vector3(x,.652,.039+j*.155),Vector3(.019,.685,.019),DARK)
	# 장대 받침은 처마 밑에 고정한다.
	for x: float in [6.02,8.75]:
		piece(Vector3(x,2.275,.295),Vector3(.042,.052,.59),ZINC)
		span(Vector3(x,2.028,0),Vector3(x,2.264,.492),.033,.037,DARK)
		piece(Vector3(x,2.188,.525),Vector3(.035,.199,.032),ZINC)
	tube(pipes,Vector3(7.34,2.094,.525),.019,3.34,ZINC,PI/2.)
	towel(6.35,.49,.86,Color("bcc7c4"),Color("3b6579"))
	towel(6.95,.52,.76,Color("efe4cf"),Color("a35648"))
	towel(7.98,1.17,1.01,Color("829ba3"),Color("eee4c6"))
	finish_cloth()
	# 2층 물받이에서 모서리를 감싸고 내려가는 선홈통.
	tube(pipes,Vector3(8.94,1.16,.094),.046,2.36,ZINC)
	span(Vector3(8.94,2.32,.094),Vector3(8.94,2.469,.386),.08,.082,ZINC)
	for h: float in [.34,1.82]:
		piece(Vector3(8.94,h,.068),Vector3(.109,.042,.163),DARK)
	# 비탈길과 아래층 문 앞 두 단 사이의 흙 틈. 돌마다 길의 횡단 경사를 따른다.
	for i in 3:
		var center := Vector3(69.18,36.586+.060*i,-99.166-.293*i)
		piece(to_local(center),Vector3(.923,.32,.282),STONE,basis.inverse()*Basis(Vector3.RIGHT,.202))
	# 원래 포장 끝이 갈라진 삼각형 틈에 빗물받이를 묻는다.
	var slope := Basis(Vector3.RIGHT,.158)
	var drain := Vector3(69.04,36.983,-100.30)
	var axes := basis.inverse()*slope
	piece(to_local(drain-Vector3.UP*.099),Vector3(.51,.161,.86),DARK,axes)
	for i in 19:
		piece(to_local(drain+slope*Vector3(0.,-.012,(i-9)*.045)),Vector3(.50,.028,.018),ZINC,axes)
	for i in [-1.,0.,1.]:
		piece(to_local(drain+Vector3(i*.242,-.011,0)),Vector3(.021,.034,.86),ZINC,axes)
	finish_tubes(pipes)
	finish_parts()
	for child: GeometryInstance3D in get_children():
		child.visibility_range_end = 65.
		child.visibility_range_end_margin = 6.

func window(x: float,h: float,w: float,rise: float,seed: float,frost: bool) -> void:
	piece(Vector3(x,h,.029),Vector3(w+.12,rise+.13,.079),OAK)
	for side: int in [-1,1]:
		piece(Vector3(x+side*w*.5,h,.092),Vector3(.052,rise+.08,.065),DARK)
		piece(Vector3(x,h+side*rise*.5,.092),Vector3(w,.048,.065),DARK)
	piece(Vector3(x,h-rise*.5-.054,.106),Vector3(w+.19,.055,.23),ZINC)
	piece(Vector3(x,h,.118),Vector3(.043,rise,.042),DARK)
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		panes.set_uv(uv+Vector2(4. if frost else 0.,0.))
		panes.set_normal(Vector3.BACK)
		panes.set_color(Color(seed,w/6.,rise/4.))
		panes.add_vertex(Vector3(x+(uv.x-.5)*w,h+(uv.y-.5)*rise,.087))

# 수건 윗부분은 장대를 반 바퀴 감고, 집게 아래에서만 바람에 흔들린다.
func towel(x: float,w: float,drop: float,tint: Color,thread: Color) -> void:
	const U := 20
	const V := 26
	var first := cloth_vertices
	cloth_vertices += (U+1)*(V+1)
	for j in range(V+1):
		var bend := clampf((j-6)/6.,0.,1.)*PI
		var hang := maxf(0.,(j-12)/14.)
		var back := maxf(0.,(6-j)/6.)
		for i in range(U+1):
			var u := float(i)/U
			var wave := sin(17.*u+x)+.31*sin(41.*u+hang)
			var y := 2.094+.025*sin(bend)-drop*hang-.35*back+.016*wave*hang
			var z := .525-.025*cos(bend)+hang*(.036+.031*wave)-.028*back
			cloth.set_color((thread if j in [V-4,V-2] else tint).srgb_to_linear())
			cloth.set_uv(Vector2(.119*hang*hang+.027*back*back,0))
			cloth.add_vertex(Vector3(x+(u-.5)*w,y,z))
			if i>0 and j>0:
				var k := first+j*(U+1)+i
				for index: int in [k-U-2,k-U-1,k,k-U-2,k,k-1]:
					cloth.add_index(index)
	for side: int in [-1,1]:
		piece(Vector3(x+side*w*.41,2.121,.526),Vector3(.026,.089,.066),CLIP)

func finish_windows(glass: Material) -> void:
	var glazing := MeshInstance3D.new()
	glazing.mesh = panes.commit()
	glazing.material_override = glass
	add_child(glazing)

func finish_cloth() -> void:
	cloth.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = cloth.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://Petals12.gdshader")
	panel.material_override = mat
	panel.extra_cull_margin = .24
	add_child(panel)
