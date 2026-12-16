extends "res://world/buildings/Shop.gd"
## 서쪽 아랫길. 옹벽 위 작은 지장보살과 꽃 두 송이, 물잔.
const WOOD := "77503a"
const BEAM := "50392d"
const TILE := "494e52"
const ROCK := "aba79c"
const CLOTH := "bb372d"
var carving := SurfaceTool.new()
var tubes: Dictionary = {}
var stone: Material

func part_material(tint: String) -> Material:
	if tint==WOOD or tint==BEAM:
		return joinery(tint)
	if tint=="bank":
		return stone
	return super.part_material(tint)

# 조각의 같은 돌빛 안에서도 아래 면은 약간 어둡다. 잔부재는 한 표면에 모은다.
func oval(at: Vector3,radii: Vector3,tint: String,roll:=0.,pitch:=0.) -> void:
	var axes := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	var shape := SphereMesh.new()
	shape.radial_segments = 24 if radii.x>.1 else 12
	shape.rings = 14 if radii.x>.1 else 6
	var arrays := shape.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var color := Color(tint).srgb_to_linear()
	color.a = 1. if tint==ROCK else 0.
	for i in indices:
		var n := (axes*(normals[i]/radii)).normalized()
		carving.set_normal(n)
		carving.set_color(color.darkened(.12*(1.-n.y)))
		carving.add_vertex(at+axes*(verts[i]*2.*radii))

func build(wood: Texture2D,wall: Material,grain: Texture2D) -> void:
	position = Vector3(-21.065,46.69,-163.17)
	rotation.y = -2.399
	timber = wood
	stone = wall
	carving.begin(Mesh.PRIMITIVE_TRIANGLES)
	piece(Vector3(0,-.66,0),Vector3(1.53,1.32,1.14),"bank")
	piece(Vector3(0,.044,0),Vector3(1.57,.102,1.18),ROCK)
	piece(Vector3(0,.155,-.07),Vector3(1.33,.122,.83),BEAM)
	for i in 11:
		piece(Vector3((i-5)*.117,.69,-.395),Vector3(.114,.99,.04),WOOD)
	for s: float in [-1.,1.]:
		for z: float in [-.35,.256]:
			piece(Vector3(.573*s,.67,z),Vector3(.083,1.14,.083),WOOD)
			piece(Vector3(.573*s,1.16,z),Vector3(.139,.08,.12),BEAM)
		piece(Vector3(s*.58,1.24,0),Vector3(.105,.094,1.12),BEAM)
		var slope := Basis(Vector3.BACK,-s*.406)
		piece(Vector3(s*.405,1.416,0),Vector3(.906,.094,1.22),TILE,slope)
		for i in 10:
			var p := Vector3(s*.405,1.464,i*.127-.57)
			tube(tubes,p,.03,.913,TILE,PI*.5-s*.406)
		for z: float in [-.616,.616]:
			piece(Vector3(s*.395,1.375,z),Vector3(.93,.087,.052),WOOD,slope)
	tube(tubes,Vector3(0,1.657,0),.068,1.32,TILE,0,PI*.5)
	piece(Vector3(0,1.234,.263),Vector3(1.44,.122,.084),WOOD)
	piece(Vector3(0,1.407,0),Vector3(.078,.32,1.13),BEAM)
	piece(Vector3(0,.259,-.033),Vector3(.66,.093,.512),ROCK)
	oval(Vector3(0,.345,-.035),Vector3(.296,.087,.223),ROCK)
	oval(Vector3(0,.573,-.043),Vector3(.202,.276,.164),ROCK)
	oval(Vector3(0,.899,-.026),Vector3(.179,.191,.167),ROCK)
	oval(Vector3(0,.684,.083),Vector3(.174,.139,.077),CLOTH,0,-.32)
	oval(Vector3(0,.766,.008),Vector3(.182,.041,.15),CLOTH)
	for s: float in [-1.,1.]:
		oval(Vector3(.169*s,.866,-.006),Vector3(.033,.061,.037),ROCK)
		oval(Vector3(.065*s,.884,.128),Vector3(.028,.005,.005),"4a4840",s*.07)
		oval(Vector3(.135*s,.536,.089),Vector3(.082,.138,.087),ROCK,-s*.78)
		oval(Vector3(.025*s,.618,.191),Vector3(.025,.079,.039),ROCK,s*.12)
		var vase := Vector3(s*.473,.215,.074)
		tube(tubes,vase+Vector3.UP*.09,.05,.18,"536667")
		tube(tubes,vase+Vector3.UP*.177,.059,.019,"708482")
		tube(tubes,vase+Vector3.UP*.284,.005,.21,"65754a")
		oval(vase+Vector3(0,.302,0),Vector3(.024,.068,.014),"65754a",s*.82)
		for j in 9:
			var t := j*TAU/9.
			oval(vase+Vector3(sin(t)*.032,.401+cos(t)*.032,0),Vector3(.014,.028,.012),"fff0cd",-t)
		oval(vase+Vector3(0,.401,.009),Vector3(.022,.022,.018),"e3a03a")
	oval(Vector3(0,.855,.141),Vector3(.014,.019,.012),ROCK)
	for j in range(-3,4):
		var x := j*.0065
		oval(Vector3(x,.818+x*x*11.,.126),Vector3(.005,.0024,.003),"625949",x*15.)
	oval(Vector3(0,.949,.137),Vector3(.008,.008,.006),"d6ccaa")
	tube(tubes,Vector3(0,.151,.444),.053,.108,"e7e2cf")
	for y: float in [.17,.186]:
		tube(tubes,Vector3(0,y,.444),.0538,.004,"405f7a")
	tube(tubes,Vector3(0,.206,.444),.044,.003,"81939b")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Carving.gdshader")
	if grain:
		mat.set_shader_parameter("grain",grain)
	carving.set_material(mat)
	carving.index()
	var figure := MeshInstance3D.new()
	figure.mesh = carving.commit()
	add_child(figure)
	carving.clear()
	finish_parts()
	finish_tubes(tubes,16)
