extends "res://world/districts/hillside/BendMirror.gd"
## N149. 비탈 남쪽 난간의 바깥 면에 고정해 기존 난간 충돌선 안에 둔다.
const RAIL := Vector3(182.20,23.824,-150.085)

func attach(player: Camera3D) -> void:
	eye = player
	position = RAIL+Vector3(-.12,0,.21)
	rotation.y = -2.86
	scale = Vector3.ONE*.615
	# 사진에서 주황색 관은 난간 위쪽에서 한 번 꺾여 거울 뒤로 이어진다.
	var foot := transform.affine_inverse()*(RAIL+Vector3(.033,0,.087))
	var path := PackedVector3Array([foot+Vector3.UP*.065,foot+Vector3.UP*1.52,
		foot*.91+Vector3.UP*1.62,foot*.73+Vector3.UP*1.71,foot*.12+Vector3.UP*1.91,
		Vector3(0,2.,0),Vector3(0,2.79,0)])
	for i in range(1,path.size()):
		var delta := path[i]-path[i-1]
		cylinder((path[i]+path[i-1])*.5,.039,delta.length()+.017,ORANGE)
		get_child(-1).quaternion = Quaternion(Vector3.UP,delta.normalized())
	for rail_height: float in [.295,.855]:
		var h := rail_height/scale.y
		var clamp_at := foot+Vector3.UP*h
		cylinder(clamp_at,.049,.063,"747970")
		span(clamp_at,transform.affine_inverse()*RAIL+Vector3.UP*h,.054,.057,"777d79")
	for h: float in [2.38,2.66]:
		cylinder(Vector3(0,h,0),.049,.048,"787e79")
		piece(Vector3(0,h,.11),Vector3(.048,.056,.23),"727774")
	finish_parts()
	build_lens(.095)

# N163 삼거리. 돌담의 굽은 면에서 거울까지 뻗은 짧은 팔.
func junction(player: Camera3D) -> void:
	var bend := preload("res://world/districts/hillside/BendMirror.gd").new()
	get_parent().add_child(bend)
	bend.eye = player
	bend.scale = Vector3.ONE*.76
	bend.rotation.y = -1.17
	bend.position = Vector3(221.8,16.42,-136.83)-Vector3.UP*2.52*bend.scale.y
	for h: float in [2.37,2.67]:
		bend.piece(Vector3(0,h,-.16),Vector3(.075,.066,.54),ORANGE)
	bend.cylinder(Vector3.UP*2.52,.041,.43,ORANGE)
	bend.finish_parts()
	bend.build_lens(.22)
	var pole := preload("res://world/districts/hillside/BendMirror.gd").new()
	get_parent().add_child(pole)
	pole.eye = player
	pole.scale = Vector3.ONE*.76
	pole.rotation.y = 1.94
	pole.position = preload("res://world/districts/west/SchoolLaneBank.gd").POLE+Vector3.UP*(2.46-2.52*.76)
	for h: float in [2.37,2.67]:
		pole.piece(Vector3(0,h,.138),Vector3(.079,.066,.235),ORANGE)
	pole.finish_parts()
	pole.build_lens(.17)
