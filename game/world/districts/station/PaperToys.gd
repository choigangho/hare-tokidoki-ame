extends "res://world/buildings/Shop.gd"
## 염색집 옆 종이 장난감 가게. 길에 면한 두 창에 바람개비와 육각연을 건다.
const TEAK := "744532"
const BARK := "482f26"
const INDIGO := "253e4b"
const BAMBOO := "cfa264"
const VERMILION := "ce442e"
const DYES := ["e83726","1b988d","f4a11f","3758a4","e56d78"]
var poles := {}

func part_material(tint: String) -> Material:
	if tint in [TEAK,BARK]:
		return joinery(tint)
	return super.part_material(tint)

func fit(wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	# N344에서 보이는 상부는 밝은 회벽과 목재 창틀로 잇는다.
	piece(Vector3(4.43,4.04,.19),Vector3(8.81,3.21,.17),"d9cdb6")
	for x: float in [2.21,6.64]:
		piece(Vector3(x,4.06,.31),Vector3(2.68,1.55,.12),BARK)
		for i in 4:
			piece(Vector3(x+(i-1.5)*.657,4.06,.395),Vector3(.615,1.42,.064),"495251")
		piece(Vector3(x,4.91,.49),Vector3(2.96,.085,.56),"46474a",Basis(Vector3.RIGHT,.15))
	for x: float in [2.215,6.64]:
		for side: float in [-1.,1.]:
			var end := x+1.9*side
			var at := to_global(Vector3(end,0,.61))
			edges.append(Vector2(at.x,at.z))
			piece(Vector3(end,1.15,.317),Vector3(.092,2.23,.569),TEAK)
			span(Vector3(end,1.847,.061),Vector3(end,2.238,.716),.045,.05,BARK)
		piece(Vector3(x,1.15,.146),Vector3(3.77,2.22,.054),INDIGO)
		piece(Vector3(x,.198,.321),Vector3(3.86,.4,.58),BARK)
		piece(Vector3(x,.409,.35),Vector3(3.94,.052,.664),TEAK)
		piece(Vector3(x,2.244,.4),Vector3(4.03,.089,.803),BARK)
		piece(Vector3(x,2.307,.424),Vector3(4.11,.042,.883),"526565",Basis(Vector3.RIGHT,.066))
		for u: float in [-1.61,0.,1.61]:
			piece(Vector3(x+u,-.143,.081),Vector3(.098,.312,.135),BARK)
			span(Vector3(x+u,-.256,.101),Vector3(x+u,-.034,.532),.065,.067,TEAK)
			piece(Vector3(x+u,-.029,.335),Vector3(.091,.062,.57),BARK)
		for j in 13:
			piece(Vector3(x+(j-6)*.281,.208,.615),Vector3(.032,.353,.025),TEAK)
	for x: float in [2.66,6.188]:
		piece(Vector3(x,2.636,.445),Vector3(.074,.076,.87),BARK)
		span(Vector3(x,2.66,.125),Vector3(x,2.917,.857),.053,.046,TEAK)
	piece(Vector3(4.424,2.734,.932),Vector3(4.59,.578,.222),BARK)
	piece(Vector3(4.424,2.734,1.058),Vector3(4.5,.498,.043),PAPER)
	letter("紙 玩 具　か ざ ぐ る ま",Vector3(4.42,2.74,1.09),.263,INDIGO)
	for x: float in [2.39,6.46]:
		tube(poles,Vector3(x,2.739,1.088),.092,.015,VERMILION,0.,PI*.5)
	wheels()
	for j in 3:
		kite(j,Vector3(5.47+1.17*j,1.253+.136*(j%2),.413))
	# 접어 둔 작은 연은 종이띠로 묶어 맨 아래 선반에 포갠다.
	for j in 3:
		var x := 5.47+1.17*j
		for k in range(3+j%2):
			var y := .459+.044*k
			var turn := Basis(Vector3.UP,.035*sin(5*j+k*2))
			var pos := Vector3(x,y,.411)
			piece(pos,Vector3(.652,.039,.283),[VERMILION,PAPER,BAMBOO][(j+k)%3],turn)
			for side: float in [-.195,.195]:
				piece(pos+turn*Vector3(side,0,0),Vector3(.054,.042,.29),PAPER,turn)
		piece(Vector3(x,.309,.651),Vector3(.473,.135,.024),PAPER)
		letter(["朝の海","つばめ","富士山"][j],Vector3(x,.31,.668),.081,INK,0.,12.)
	finish_parts()
	finish_tubes(poles,16)
	for node in get_children():
		if node is GeometryInstance3D and not node is Label3D:
			node.visibility_range_end = 57.

func wheels() -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 정사각형의 각 귀를 축 앞으로 말아 붙인다. 접힌 면도 양면으로 보인다.
	for i in 4:
		var turn := Basis(Vector3.BACK,PI*.5*i)
		for k in 16:
			for j: int in [0,1,2]:
				var t := float(k+j)/16.
				var v := Vector3.ZERO
				if j==2:
					t = .5
				else:
					v = Vector3(.7,.7,0).bezier_interpolate(Vector3(.23,.76,-.05),
							Vector3(-.98,.65,.6),Vector3(0,0,.38),t)
				sheet.set_uv(Vector2(i%2,t))
				sheet.add_vertex(turn*v)
	sheet.generate_normals()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = sheet.commit()
	batch.instance_count = 12
	for i in batch.instance_count:
		var j := i%6
		var r := .231 if i<6 else .169
		var x := .687+.603*j+(.052 if i>=6 else 0.)
		var y := (1.557 if i<6 else .832)+.09*sin(2.45*i)
		var z := .298 if i<6 else .495
		var hub := Vector3(x,y,z)
		tube(poles,Vector3(x,(y+.43)*.5,z-.053),.012,y-.43,BAMBOO)
		tube(poles,Vector3(x,.493,z-.053),.059,.118,TEAK)
		tube(poles,hub+Vector3(0,0,.017),.009,.164,BAMBOO,0.,PI*.5)
		tube(poles,hub+Vector3(0,0,.103),.023,.021,VERMILION,0.,PI*.5)
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*r),hub))
		var dye := Color(DYES[(i*3)%5]).srgb_to_linear()
		dye.a = x*.285+.1*sin(i*3.)
		batch.set_instance_custom_data(i,dye)
	var rotor := MultiMeshInstance3D.new()
	rotor.name = "Pinwheels"
	rotor.multimesh = batch
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Pinwheel.gdshader")
	rotor.material_override = mat
	add_child(rotor)

func kite(index: int,at: Vector3) -> void:
	var shade := [VERMILION,"238478","365d89"][index] as String
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(0,.634),Vector2(.468,.349),Vector2(.468,-.349),
			Vector2(0,-.634),Vector2(-.468,-.349),Vector2(-.468,.349)]
	for i in 6:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i+1)%6]
		for p: Vector2 in [a,b,Vector2.ZERO]:
			cloth.set_uv(p)
			cloth.add_vertex(Vector3(p.x,p.y,-absf(p.x)*.155))
		if a.x==b.x:
			piece(at+Vector3(a.x,0,-absf(a.x)*.155),Vector3(.012,.704,.012),BAMBOO)
			continue
		span(at+Vector3(a.x,a.y,-absf(a.x)*.155),at+Vector3(b.x,b.y,-absf(b.x)*.155),.012,.012,BAMBOO)
	var face := MeshInstance3D.new()
	face.mesh = cloth.commit()
	face.position = at
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PaperKite.gdshader")
	mat.set_shader_parameter("ink",Color(shade))
	mat.set_shader_parameter("pattern",index)
	face.material_override = mat
	add_child(face)
	for y: float in [-.349,.349]:
		for side: float in [-1.,1.]:
			span(at+Vector3(0,y,-.012),at+Vector3(.468*side,y,-.084),.013,.013,BAMBOO)
	var length := 2.22-at.y-.63
	tube(poles,at+Vector3(0,.63+length*.5,0),.003,length,PAPER)
