extends "res://world/buildings/Structure.gd"
## LN012 위 B2263의 좁은 외부 통로. 집의 긴 벽을 기준으로 보도와 석축을 평행하게 맞춘다.
const ORIGIN := Vector3(60.93,46.4,-135.55)
const IRON := "4d5753"
const EDGE := "797e76"
var stone: ShaderMaterial
var patches := {}

func part_material(tint: String) -> Material:
	return stone if tint=="stone" else super.part_material(tint)

func build(masonry: ShaderMaterial) -> void:
	stone = masonry.duplicate()
	var along := Vector3(10.05,0,6.52).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),ORIGIN)
	# 집터 격자가 돌담 밖으로 톱니처럼 나오던 곳. 윗단은 흙띠 속까지 내려 받친다.
	piece(Vector3(6.54,-1.03,.52),Vector3(13.48,2.01,1.032),"stone")
	piece(Vector3(6.54,-.059,.61),Vector3(13.51,.102,.882),"706b5f")
	for i in range(9):
		var x := -.19+1.497*(i+.5)
		piece(Vector3(x,-.026,.533),Vector3(1.49,.098,1.065),"aba292")
	entrance()
	for i in range(10):
		var x := .02+1.45*i
		piece(Vector3(x,.478,.956),Vector3(.043,.927,.043),IRON)
		piece(Vector3(x,.053,.956),Vector3(.096,.071,.097),EDGE)
		if i==9:
			break
		for j in range(1,11):
			piece(Vector3(x+1.45*j/11.,.523,.956),Vector3(.013,.788,.016),IRON)
	for h: float in [.133,.901]:
		piece(Vector3(6.545,h,.956),Vector3(13.10,.036,.039),IRON)
	piece(Vector3(6.545,.944,.956),Vector3(13.15,.037,.059),EDGE)
	# 모서리에서 돌려 계단 쪽으로 열린 좁은 옹벽 위도 막는다.
	var start := Vector3(.02,0,.956)
	var end := to_local(Vector3(59.49,46.4,-134.82))
	piece(end+Vector3.UP*.48,Vector3(.043,.95,.043),IRON)
	for h: float in [.133,.901,.944]:
		span(start+Vector3.UP*h,end+Vector3.UP*h,.041,.038,IRON if h<.94 else EDGE)
	for i in range(1,8):
		piece(start.lerp(end,i/8.)+Vector3.UP*.523,Vector3(.016,.788,.016),IRON)
	# 석축 앞면과 같은 접선으로 첫 물빼기 관을 투영한다. 간격은 벽을 따라 잰 거리다.
	var first := to_global(Vector3(1.12,-1.174,1.036))
	stone.set_shader_parameter("outlets",Vector3(first.dot(along),first.y,2.14))
	var pipes := {}
	for i in range(6):
		var x := 1.12+i*2.14
		tube(pipes,Vector3(x,-1.174,1.047),.045,.047,"888477",0,PI/2)
		tube(pipes,Vector3(x,-1.174,1.072),.032,.005,"343431",0,PI/2)
	finish_parts()
	finish_tubes(pipes)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for x: float in [1.36,1.82,2.21,7.83,8.31,10.81]:
		plant(flowers,Vector3(x,.043,.67),.8+.14*sin(x*5.))
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	for group: Vector3 in [Vector3(1.14,44.94,5),Vector3(2.96,44.85,3),Vector3(4.77,44.78,6),
			Vector3(6.27,44.81,3),Vector3(7.74,44.78,5),Vector3(10.27,44.69,5),Vector3(11.36,44.7,3)]:
		for j in range(int(group.z)):
			var x := group.x+.132*j
			plant(grass,Vector3(x,group.y-ORIGIN.y-.037,1.087),.49+.25*sin(28.*x))
	for mesh: Mesh in patches:
		var transforms: Array = patches[mesh]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = transforms.size()
		for i in range(transforms.size()):
			batch.set_instance_transform(i,transforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	patches.clear()
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 76.
		item.visibility_range_end_margin = 6.

func plant(mesh: Mesh,at: Vector3,factor: float) -> void:
	if not patches.has(mesh):
		patches[mesh] = []
	patches[mesh].append(Transform3D(Basis(Vector3.UP,at.x*14.).scaled(Vector3.ONE*factor),at))

func entrance() -> void:
	# 현관은 긴 벽과 직각에서 약간 틀어져 있어 문틀 양끝을 기준으로 차양을 맞춘다.
	var sill := Vector3(-.073,0,-1.359)
	var frame := Basis(Vector3.UP,.029)
	var pitch := frame*Basis(Vector3.BACK,.114)
	var center := sill+frame*Vector3(-.372,2.262,0)
	piece(center,Vector3(.941,.064,2.096),"706356",pitch)
	piece(center+pitch*Vector3(-.445,-.03,0),Vector3(.041,.113,2.136),IRON,pitch)
	for i in range(7):
		piece(center+pitch*Vector3(0,.039,(i-3)*.326),Vector3(.932,.021,.021),IRON,pitch)
	for side: float in [-.85,.85]:
		var base := sill+frame*Vector3(.025,2.067,side)
		piece(base,Vector3(.077,.396,.047),IRON,frame)
		span(base-Vector3.UP*.158,center+pitch*Vector3(-.292,-.056,side),.036,.041,IRON)
	# 문 옆 젖빛 현관등과 덮개.
	piece(sill+frame*Vector3(.006,1.736,1.099),Vector3(.119,.319,.172),IRON,frame)
	piece(sill+frame*Vector3(-.061,1.736,1.099),Vector3(.093,.249,.143),"e2d9b6",frame)
	for h: float in [1.66,1.812]:
		piece(sill+frame*Vector3(-.111,h,1.099),Vector3(.015,.013,.153),IRON,frame)
	# 통로 끝의 낮은 쪽문. 닫힌 문 너머는 보행 지도에서도 집터로 남는다.
	piece(Vector3(.02,.49,.066),Vector3(.05,.976,.042),IRON)
	for h: float in [.129,.899]:
		piece(Vector3(.02,h,.507),Vector3(.038,.054,.807),IRON)
	for i in range(9):
		piece(Vector3(.023,.508,.161+.086*i),Vector3(.022,.722,.056),"75604b")
	for h: float in [.218,.816]:
		piece(Vector3(-.003,h,.107),Vector3(.037,.072,.093),EDGE)
	piece(Vector3(-.012,.789,.834),Vector3(.056,.049,.132),IRON)
