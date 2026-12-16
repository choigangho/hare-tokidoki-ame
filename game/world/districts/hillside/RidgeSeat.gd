extends "res://world/buildings/Shop.gd"
## 능선 끝의 등받이 낮은 나무 의자. 남쪽 수로 사이로 보이는 건너편 선착장을 향한다.
const CENTER := Vector3(397.66,28.413,-264.53)
const SIDE := Vector3(.98058,0,-.196116)
const FACE := Vector3(.196116,0,.98058)
const REST := CENTER+Vector3.UP*1.26+FACE*.079
const VIEW := REST+FACE*28.-SIDE*8.3-Vector3.UP*2.28
const BOARDS := ["9a704f","b0865c","89654c","a87c53"]
const IRON := "455b58"

static func by_seat(eye: Vector3) -> bool:
	var d := eye-CENTER
	return absf(d.y-1.56)<.26 and absf(d.dot(SIDE))<1.12 and d.dot(FACE)>.24 and d.dot(FACE)<1.49

static func blocked(p: Vector2) -> bool:
	var d := Vector3(p.x,0,p.y)-CENTER
	return absf(d.dot(SIDE))<1.04 and absf(d.dot(FACE))<.47

func part_material(tint: String) -> Material:
	if timber and tint in BOARDS:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	transform = Transform3D(Basis(SIDE,Vector3.UP,FACE),CENTER)
	for j in range(4):
		piece(Vector3(0,.426,.122*j-.183),Vector3(1.65,.056,.107),BOARDS[j])
	for j in range(2):
		piece(Vector3(0,.62+j*.151,-.245-j*.028),Vector3(1.65,.126,.043),BOARDS[3-j],Basis(Vector3.RIGHT,-.18))
	for x: float in [-.645,.645]:
		piece(Vector3(x,.075,0),Vector3(.235,.15,.52),"948e83")
		piece(Vector3(x,.27,0),Vector3(.094,.264,.345),IRON)
		piece(Vector3(x,.376,0),Vector3(.115,.048,.49),IRON)
		span(Vector3(x,.37,-.224),Vector3(x,.823,-.318),.058,.048,IRON)
		for j in range(4):
			piece(Vector3(x,.455,.122*j-.183),Vector3(.016,.005,.016),"5c5246")
		for j in range(2):
			piece(Vector3(x,.62+j*.151,-.221-j*.028),Vector3(.02,.02,.011),IRON)
	finish_parts()

# 굽이의 안쪽과 바깥쪽 길이가 다르므로 판마다 네 귀퉁이를 따로 구한다.
func decking(planks: Array) -> void:
	var board := SurfaceTool.new()
	board.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: Array[PackedVector3Array] = []
	for row: Array in planks:
		var a := Vector3(row[0],row[4]+.013,-row[1])
		var b := Vector3(row[2],row[4]+.013,-row[3])
		var across := a.direction_to(b)
		sides.append(PackedVector3Array([a+across*.16,b-across*.16]))
	for i in range(sides.size()):
		var corners := PackedVector3Array()
		for j in range(2):
			var center := sides[i][j]
			var before := sides[i-1][j] if i>0 else 2.*center-sides[1][j]
			var after := sides[i+1][j] if i<sides.size()-1 else 2.*center-before
			corners.append(center.lerp(before,.47))
			corners.append(center.lerp(after,.47))
		var length := corners[0].distance_to(corners[2])
		var u := fmod(i*.437,1.)
		for k in [0,2,1,1,2,3]:
			board.set_normal(Vector3.UP)
			board.set_uv(Vector2(u+(length*.56 if k>1 else 0.),i*.135+(k%2)*.127))
			board.add_vertex(to_local(corners[k]))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = timber
	mat.albedo_color = Color("bba994") if timber==null else Color("decebb")
	mat.roughness = .88
	board.set_material(mat)
	var floorboards := MeshInstance3D.new()
	floorboards.mesh = board.commit()
	add_child(floorboards)
