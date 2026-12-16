extends "res://world/buildings/RooftopHome.gd"
## B2335. 부채꼴 계단 안쪽의 좁은 문 앞은 계단 경계를 따라 점점 깊어진다.
const ROOT := Vector3(121.54,44.2,-140.71)
const STONE := "948b7a"
const LIP := .039
const JOINT := "675c50"
var inverse := Transform3D.IDENTITY

func depth(x: float) -> float:
	return minf(.974,.462+.2*x+maxf(x-.47,0.)*.303)

func build(boards: Texture2D) -> void:
	timber = boards
	var axis := Vector3(-2.64,0,-5.).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),ROOT)
	inverse = transform.affine_inverse()
	landing()
	hood(1.339,2.36,2.515,.815)
	for x: float in [.504,2.211]:
		piece(Vector3(x,1.053,.077),Vector3(.064,2.055,.151),DARK)
	piece(Vector3(1.359,2.066,.072),Vector3(1.809,.093,.164),ASH)
	# 길을 내려올 때 보이는 현관등과 작은 누름단추
	piece(Vector3(.315,1.764,.062),Vector3(.168,.287,.132),FRAME)
	piece(Vector3(.315,1.764,.151),Vector3(.148,.254,.104),"f3dfaf")
	for j in 5:
		piece(Vector3(.315,1.647+.058*j,.207),Vector3(.157,.012,.011),DARK)
	piece(Vector3(.315,1.25,.055),Vector3(.092,.156,.071),FRAME)
	tube(tubes,Vector3(.315,1.221,.098),.019,.018,"d5c09a",0.,PI*.5)
	# 옆 창의 아래 절반은 오르막에서 눈높이에 걸린다.
	for y: float in [1.324,1.864]:
		piece(Vector3(3.665,y,.128),Vector3(1.897,.044,.049),DARK)
		for x: float in [2.75,4.58]:
			piece(Vector3(x,y,.056),Vector3(.045,.048,.118),FRAME)
	for i in 23:
		piece(Vector3(2.754+.083*i,1.594,.166),Vector3(.026,.657,.038),ASH)
	var chime := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(chime)
	chime.position = Vector3(2.288,1.986,.638)-chime.KNOT
	chime.bell()
	chime.finish_parts()
	chime.finish_tubes(chime.tubes)
	finish_parts()
	finish_tubes(tubes)
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 49.
		child.visibility_range_end_margin = 4.

func landing() -> void:
	# 마지막 타일은 네 꼭짓점을 따로 잡아 계단 쪽 모서리만 비스듬히 자른다.
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	tiles.set_smooth_group(-1)
	for i in 13:
		var x := .2+.18*i
		var d := depth(x)
		var end := Basis(Vector3(1,0,(depth(x+.09)-depth(x-.09))/.18),Vector3.UP,Vector3.BACK)
		piece(Vector3(x,-.082,d-.168),Vector3(.18,.212,.342),JOINT,end)
		piece(Vector3(x,-.085,(d-.18)*.5),Vector3(.18,.21,d-.18),JOINT)
		var rows := floori((d-.13)/.158)
		for j in rows:
			var shade: String = ["897366","9a7f6e","8a7161","917769"][(i*3+j+i*j)%4]
			piece(Vector3(x,LIP-.008,.08+.158*j),Vector3(.176,.016,.154),shade)
		var edge := .158*rows+.003
		var a := Vector3(x-.088,LIP,edge)
		var b := Vector3(x+.088,LIP,edge)
		var c := Vector3(b.x,LIP,depth(b.x)-.003)
		var d1 := Vector3(a.x,LIP,depth(a.x)-.003)
		var drop := Vector3.DOWN*.021
		for v: Vector3 in [a,b,c,a,c,d1,d1,c,c+drop,d1,c+drop,d1+drop]:
			tiles.add_vertex(v)
	tiles.generate_normals()
	var rim := MeshInstance3D.new()
	rim.mesh = tiles.commit()
	rim.material_override = part_material("937764")
	add_child(rim)
	# 계단의 안쪽 돌 모서리를 감싸며 위쪽 턱까지 맞닿는 갓돌.
	var slope := Basis(Vector3(1,.576,.6),Vector3.UP,Vector3.BACK)
	piece(Vector3(.978,.266,.818),Vector3(.58,.067,.105),STONE,slope)
	piece(Vector3(.978,.067,.818),Vector3(.58,.338,.085),"82786b",slope)
	piece(Vector3(1.36,.049,.161),Vector3(1.729,.024,.092),FRAME)
	for i in 2:
		piece(Vector3(1.36,.064,.136+i*.043),Vector3(1.715,.008,.01),"c7b997")
	# 4번째 단 옆부터 흙이 올라오는 곳의 낮은 콘크리트 턱.
	span(Vector3(1.264,.43,.992),Vector3(2.335,.726,.992),.12,.061,STONE)
	for i in 6:
		var x := 1.353+.178*i
		var h := .43+.276*(x-1.264)
		piece(Vector3(x,h-.415,.992),Vector3(.179,.81,.09),"82786b",Basis(Vector3(1,.276,0),Vector3.UP,Vector3.BACK))

func floor_at(at: Vector2,ground: float) -> float:
	var p := inverse*Vector3(at.x,0,at.y)
	if p.x>.11 and p.x<2.45 and p.z>.344 and p.z<depth(p.x)-.014:
		if p.x>1.19 and p.z>.823:
			return -INF
		return ROOT.y+LIP
	return ground
