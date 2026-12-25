class_name HareDye extends "res://world/buildings/Shop.gd"
## 비탈 윗길에 닿은 염색집 뒷면. 건물 모서리에서 오르막을 따라 잰 거리, 길 높이, 벽과의 간격.
const EDGE := [[0.,26.53,.40],[1.79,26.70,.63],[3.10,26.77,.79],[4.37,26.86,.96],
	[5.25,26.94,1.07],[6.13,27.03,1.18],[6.80,27.11,1.26],[7.36,27.24,1.24],
	[8.25,27.40,1.15],[9.80,27.68,.99],[11.24,27.92,.83],[12.37,28.11,.71]]
const TIMBER := "664938"
const BLACK := "372f2a"
const SILL := "927660"
const ZINC := "586964"
const BLUE := "254665"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted":["777d85","858990","898c92","586964"],
	"cement":["908879","aea390"],
	"plaster":["463d34"],
	"old_wood":["372f2a","664938","211d1b"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build(house: Dictionary) -> void:
	var origin: Array = house.poly[5]
	var end: Array = house.poly[4]
	position = Vector3(origin[0],0,-origin[1])
	var along := (Vector3(end[0],0,-end[1])-position).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	apron()
	# N240·243·249에서는 천 대신 닫힌 갈색 뒷벽과 좁은 세로 창이 보인다.
	piece(Vector3(6.17,27.44,.026),Vector3(12.34,2.94,.074),"463d34")
	for x: float in [3.91,8.19]:
		piece(Vector3(x,28.12,.082),Vector3(.59,.731,.036),"211d1b")
		for i in 6:
			piece(Vector3(x-.271+i*.1084,28.12,.119),Vector3(.033,.76,.056),TIMBER)
		for h: float in [27.738,28.503]:
			piece(Vector3(x,h,.122),Vector3(.702,.054,.148),BLACK)
	piece(Vector3(6.17,28.77,.217),Vector3(12.51,.118,.398),BLACK)
	for i in range(1,EDGE.size()):
		var a: Array = EDGE[i-1]
		var b: Array = EDGE[i]
		sheet(Vector3(a[0],a[1],a[2]),Vector3(b[0],b[1],b[2]))
	finish_parts()
	# 공방 이름과 쪽빛 천은 바다 쪽 아래층에서 보이게 한다.
	var lower := HareDye.new()
	add_child(lower)
	var from_sea := Vector3(7.94,0,-7.33).normalized()
	lower.global_transform = Transform3D(Basis(from_sea,Vector3.UP,from_sea.cross(Vector3.UP)),Vector3(133.33,-5.92,-85.34))
	lower.drying_rack()

const START := Vector2(136.88,-99.74)
const ALONG := Vector2(-9.16,8.32)
const INSET := .235

static func blocked(at: Vector2) -> bool:
	var axis := ALONG.normalized()
	var offset := at-START
	var x := axis.dot(offset)
	var pt := Vector2(x,Vector2(-axis.y,axis.x).dot(offset)+INSET)
	for i in range(1,EDGE.size()):
		var a: Array = EDGE[i-1]
		var b: Array = EDGE[i]
		if x<a[0]-.23 or x>b[0]+.23:
			continue
		var near := Geometry2D.get_closest_point_to_segment(pt,Vector2(a[0],a[2]),Vector2(b[0],b[2]))
		if near.distance_to(pt)<.234:
			return true
	return false

func sheet(a: Vector3,b: Vector3) -> void:
	var delta := b-a
	var x := Vector3(delta.x,0.,delta.z).normalized()
	var frame := Basis(x,Vector3.UP,x.cross(Vector3.UP))
	var count := ceili(delta.length()/.057)
	for j in count:
		var at := a.lerp(b,(j+.5)/count)+Vector3(0.,.518,-INSET)
		piece(at,Vector3(.063,.949,.028),"777d85",frame)
		piece(at+frame.z*.018,Vector3(.026,.949,.027),"858990",frame)
		if j%7==1:
			piece(at+Vector3.UP*.38+frame.z*.036,Vector3(.019,.018,.01),"614739",frame)
	span(a+Vector3(0.,.997,-INSET),b+Vector3(0.,.997,-INSET),.055,.026,"898c92")

func drying_rack() -> void:
	# 바다 쪽 집터의 바닥은 이 좌표에서 27.47 m. 창과 세로 간판 사이에 출입문을 둔다.
	piece(Vector3(2.15,28.54,.105),Vector3(1.035,2.15,.228),BLACK)
	piece(Vector3(2.15,28.506,.232),Vector3(.878,2.02,.048),TIMBER)
	piece(Vector3(2.15,28.903,.261),Vector3(.772,1.075,.028),"555d60")
	for j in 5:
		piece(Vector3(1.84+.155*j,28.903,.283),Vector3(.027,1.079,.038),SILL)
	piece(Vector3(2.456,28.38,.308),Vector3(.035,.303,.089),ZINC)
	piece(Vector3(2.15,29.67,.253),Vector3(1.18,.069,.58),ZINC,Basis(Vector3.RIGHT,.13))
	# 物干し(건조대) 받침쇠와 대나무 장대
	for x: float in [3.22,6.93]:
		span(Vector3(x,29.49,.05),Vector3(x,29.49,.63),.039,.044,ZINC)
		span(Vector3(x,29.04,.047),Vector3(x,29.48,.49),.029,.03,ZINC)
		piece(Vector3(x,29.31,.064),Vector3(.074,.56,.065),ZINC)
	piece(Vector3(5.06,29.542,.526),Vector3(4.26,.048,.05),"b89b69")
	piece(Vector3(2.89,28.49,.237),Vector3(.325,1.28,.055),BLUE)
	load_type()
	letter("波\n音\n染\n房",Vector3(2.89,28.49,.27),.21,PAPER)
	for y: float in [28.,28.98]:
		piece(Vector3(2.89,y,.10),Vector3(.12,.058,.27),BLACK)
	for i in range(5):
		for shift: float in [-.19,.19]:
			piece(Vector3(3.67+.706*i+shift,29.55,.55),Vector3(.033,.122,.092),SILL)
	finish_parts()
	fabric()

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for pt: Vector3 in [a,b,c,a,c,d]:
		st.add_vertex(pt)

func apron() -> void:
	# 길의 실제 꺾임마다 배수로 바깥 모서리를 공유한다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector3.DOWN*1.1
	for i in range(1,EDGE.size()):
		var a: Array = EDGE[i-1]
		var b: Array = EDGE[i]
		var p := Vector3(a[0],a[1],a[2])
		var q := Vector3(b[0],b[1],b[2])
		var l := p+Vector3(0,.055,.043)
		var r := q+Vector3(0,.055,.043)
		var u := Vector3(l.x,l.y,-.04)
		var v := Vector3(r.x,r.y,-.04)
		quad(st,u,v,r,l)
		quad(st,l,r,r+down,l+down)
		if i==1:
			quad(st,u,l,l+down,u+down)
		if i==EDGE.size()-1:
			quad(st,r,v,v+down,r+down)
		span(p+Vector3(0,.061,-.095),q+Vector3(0,.061,-.095),.118,.017,BLACK)
		span(p+Vector3(0,.079,-.178),q+Vector3(0,.079,-.178),.062,.055,"aea390")
		for j in range(ceili((q.x-p.x)/.063)):
			var c := p.lerp(q,(j+.5)/ceili((q.x-p.x)/.063))
			piece(c+Vector3(0,.074,-.095),Vector3(.021,.015,.134),ZINC)

	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = part_material("908879")
	add_child(node)

func fabric() -> void:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = Vector2(.592,1.86)
	mesh.subdivide_width = 17
	mesh.subdivide_depth = 30
	var cotton := ShaderMaterial.new()
	cotton.shader = preload("res://shaders/Indigo.gdshader")
	mesh.material = cotton
	for i in range(5):
		var cloth := MeshInstance3D.new()
		cloth.mesh = mesh
		cloth.position = Vector3(3.67+.706*i,28.61,.57)
		cloth.set_instance_shader_parameter("panel",float(i))
		cloth.extra_cull_margin = .32
		cloth.visibility_range_end = 80.
		add_child(cloth)
