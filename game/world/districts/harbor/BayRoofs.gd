extends "res://world/buildings/Structure.gd"
## 해협 계단 아래 두 옥상. 북서 모서리를 기준으로 외벽을 따라 설비를 놓는다.
var frame := Transform3D.IDENTITY
var pipes := {}
var aerial := preload("res://world/roads/WireSpan.gd").new()

func block(at: Vector3,extent: Vector3,tint: String) -> void:
	piece(frame*at,extent,tint,frame.basis)

func build() -> void:
	frame = Transform3D(Basis(Vector3.UP,.338),Vector3(119.91,12.60,-56.))
	stairwell(Vector3(4.18,0,10.05))
	condenser(Vector3(1.18,0,3.35))
	condenser(Vector3(1.18,0,4.62))
	block(Vector3(1.19,.12,7.53),Vector3(.21,.22,5.86),"97988f")
	block(Vector3(2.,.12,10.39),Vector3(1.6,.22,.14),"97988f")
	antenna(Vector3(4.55,2.45,10.4))
	frame = Transform3D(Basis(Vector3.UP,.376),Vector3(131.78,12.60,-52.32))
	condenser(Vector3(9.93,0,5.62))
	block(Vector3(10.86,.11,5.61),Vector3(1.45,.2,.17),"97988f")
	antenna(Vector3(2.49,0,3.74))
	# 능선 아래 B2280. 경사진 금속 지붕의 서로 다른 면에 받침을 고정한다.
	frame = Transform3D(Basis.IDENTITY,Vector3(76.4,43.49,-99.7))
	antenna(Vector3.ZERO,[Vector3(-1.,-.31,0),Vector3(1.,.05,0),Vector3(0,-.27,-1.),Vector3(0,-.01,1.)])
	finish_parts()
	finish_tubes(pipes,18)
	aerial.finish(self)

func stairwell(at: Vector3) -> void:
	block(at+Vector3.UP*1.17,Vector3(2.54,2.38,3.46),"bcb9ab")
	block(at+Vector3.UP*2.37,Vector3(2.78,.15,3.7),"767b78")
	block(at+Vector3.UP*2.46,Vector3(2.82,.045,3.74),"97988f")
	block(at+Vector3(.36,1.05,-1.74),Vector3(.99,2.1,.11),"494f4c")
	block(at+Vector3(.36,1.04,-1.8),Vector3(.88,1.99,.04),"758583")
	block(at+Vector3(.69,1.01,-1.84),Vector3(.042,.24,.074),"d3d2c5")
	block(at+Vector3(.36,.066,-1.95),Vector3(1.19,.132,.47),"97988f")
	block(at+Vector3(-.68,1.59,-1.75),Vector3(.55,.5,.07),"494f4c")
	for i in 6:
		block(at+Vector3(-.68,1.4+i*.074,-1.81),Vector3(.59,.035,.13),"97988f")

func condenser(at: Vector3) -> void:
	for side: float in [-1.,1.]:
		block(at+Vector3(.32*side,.086,0),Vector3(.17,.19,1.03),"97988f")
		block(at+Vector3(.45*side,.68,0),Vector3(.034,.8,.8),"494f4c")
	block(at+Vector3.UP*.68,Vector3(.9,1.,.91),"d3d2c5")
	block(at+Vector3(0,.7,-.46),Vector3(.76,.75,.036),"494f4c")
	for i in 9:
		block(at+Vector3(0,.37+.08*i,-.49),Vector3(.77,.026,.05),"97988f")
	tube(pipes,frame*(at+Vector3.UP*1.19),.365,.06,"494f4c")
	tube(pipes,frame*(at+Vector3.UP*1.23),.107,.04,"97988f")
	for i in range(-4,5):
		var dx := i*.08
		block(at+Vector3(dx,1.223,0),Vector3(.019,.018,2.*sqrt(.135-dx*dx)),"97988f")

func antenna(at: Vector3,feet: Array = []) -> void:
	var tip := frame*(at+Vector3.UP*2.54)
	aerial.segment(frame*at,tip,.038)
	var across := Vector3(.83,0,.56).normalized()
	var along := Vector3.UP.cross(across)
	aerial.segment(tip-along*.45,tip+along*.97,.031)
	for i in 9:
		var p := tip+along*(i*.17-.43)
		var arm := across*(.39-i*.018)
		aerial.segment(p-arm,p+arm,.017)
	if feet.is_empty():
		for i in 3:
			feet.append(Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.)*.94)
	for delta: Vector3 in feet:
		var foot := at+delta
		block(foot+Vector3.UP*.06,Vector3(.24,.14,.24),"767b78")
		aerial.segment(frame*(foot+Vector3.UP*.12),tip-Vector3.UP*.82,.009)
