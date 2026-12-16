extends "res://world/buildings/RooftopHome.gd"
## B2333. 원래 두 단은 문 왼쪽의 좁은 유리 앞에서 끝난다. 참을 문 너머까지 잇는다.
const CORNER := Vector3(126.19,49.3,-160.63)
const SIDE := Vector3(-.655,0,-.756)
const BED := Vector3(126.56,49.3,-156.96)
const JOINT := "564f46"
var entry := Transform3D.IDENTITY
var garden := Transform3D.IDENTITY

func build(boards: Texture2D) -> void:
	timber = boards
	var along := SIDE.normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),CORNER)
	entry = transform.affine_inverse()
	var axis := Vector3(-.28,0,-3.56).normalized()
	var side_wall := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),BED)
	garden = side_wall.affine_inverse()
	landing()
	hood(.958,2.337,2.02,.853,-.015)
	# 현관등과 우편함 옆 초인종
	piece(Vector3(1.547,1.87,.067),Vector3(.178,.25,.149),FRAME)
	piece(Vector3(1.547,1.874,.147),Vector3(.136,.19,.054),"eedbb1")
	for i in 3:
		piece(Vector3(1.547,1.814+.06*i,.177),Vector3(.151,.011,.012),FRAME)
	piece(Vector3(1.555,1.394,.047),Vector3(.096,.143,.077),FRAME)
	piece(Vector3(1.555,1.366,.09),Vector3(.053,.037,.015),"d6caa6")
	for x: float in [.048,1.426]:
		piece(Vector3(x,1.081,.052),Vector3(.068,2.105,.102),DARK)
	piece(Vector3(.737,2.082,.052),Vector3(1.44,.098,.115),ASH)
	var flowers := MeshInstance3D.new()
	flowers.mesh = HareBorder.new().build(true)
	flowers.position = Vector3(1.99,.024,.352)
	flowers.rotation.y = 2.64
	add_child(flowers)
	finish_parts()
	var bed := HareGlory.new()
	add_child(bed)
	bed.transform = entry*side_wall
	trellis(bed)
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 54.
		child.visibility_range_end_margin = 5.

func landing() -> void:
	# 유약을 바르지 않은 작은 타일. 기존 계단의 코 두 줄과 참의 앞선을 유지한다.
	piece(Vector3(.56,-.017,.454),Vector3(2.13,.063,.9),JOINT)
	for row in 6:
		for col in 14:
			var tint: String = ["ae8267","a67c65","b38a70","a67c65","ab8166"][(col*7+row*3+row*col)%5]
			piece(Vector3(-.422+.151*col,.019,.079+.149*row),Vector3(.147,.016,.145),tint)
	for j in 2:
		var z := 1.03+.27*j
		var y := -.22*j
		piece(Vector3(.002,y-.103,z),Vector3(.906,.212,.273),JOINT)
		for col in 6:
			var x := -.373+.15*col
			piece(Vector3(x,y+.009,z),Vector3(.147,.019,.271),"a88066")
			piece(Vector3(x,y-.103,z+.137),Vector3(.147,.208,.011),"8b6550")
		for k in 3:
			piece(Vector3(.002,y+.019,z+.073+.019*k),Vector3(.897,.003,.007),JOINT)
	# 참 옆 단차를 가리는 낮은 턱과 물끊기.
	piece(Vector3(1.037,-.179,.881),Vector3(1.17,.372,.062),"867769")
	piece(Vector3(1.037,.048,.884),Vector3(1.17,.044,.063),"b5a08a")

func trellis(bed: HareGlory) -> void:
	# 벽 뒤쪽의 좁은 집터. 창 가운데를 비우고 양옆에서 줄기가 자란다.
	bed.leaves.rng.seed = 2333
	for x: float in [.598,2.763]:
		bed.piece(Vector3(x,.14,.407),Vector3(.879,.316,.376),CLAY)
		bed.piece(Vector3(x,.287,.407),Vector3(.906,.052,.41),"d69973")
		bed.piece(Vector3(x,.315,.407),Vector3(.825,.017,.343),bed.SOIL)
		for dx: float in [-.39,.39]:
			bed.span(Vector3(x+dx,.307,.497),Vector3(x+dx,2.6,.266),.031,.031,ASH)
			bed.span(Vector3(x+dx,2.55,-.015),Vector3(x+dx,2.55,.267),.036,.038,FRAME)
		for i in 5:
			var root := Vector3(x-.34+i*.17,.323,.501)
			bed.span(root,root+Vector3(0,2.23,-.223),.006,.006,"cbb997")
			bed.climb(root,1.69+.47*cos(i*1.7+x),.1,i)
		for j in 5:
			bed.piece(Vector3(x,.558+.494*j,.477-.0494*j),Vector3(.855,.021,.018),ASH)
	bed.finish_vines()
	bed.finish_parts()

func floor_at(at: Vector2,ground: float) -> float:
	var world := Vector3(at.x,0,at.y)
	var p := entry*world
	if p.x>-.5 and p.x<1.625 and p.z>.333 and p.z<.904:
		return CORNER.y+.027
	if absf(p.x)<.449 and p.z>=.904 and p.z<1.436:
		return CORNER.y+.019-(.22 if p.z>=1.165 else 0.)
	if Vector2(p.x-1.99,p.z-.352).length_squared()<.4*.4:
		return -INF
	var q := garden*world
	if q.x>-.06 and q.x<3.41 and q.z>-.03 and q.z<.8:
		return -INF
	return ground
