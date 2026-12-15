extends "res://Structure12.gd"
## 두 번째 문에서 본전 쪽이 -Z. shrine.py의 마당 좌표를 쓴다.
const WOOD := "865e42"
const BEAM := "503a2e"
const CAP := "55545a"
const ROCK := "807e79"
const PALE := "898883"
const DARK := "68665d"
var grain := {}
var granite := SurfaceTool.new()

func part_material(tint: String) -> Material:
	if not grain.has(tint):
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://Patina12.gdshader")
	mat.set_shader_parameter("grain",grain[tint])
	mat.set_shader_parameter("noise_tex",grain[ROCK])
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("surface_type",2 if tint in [WOOD,BEAM] else 3)
	return mat

func build(village: Node) -> void:
	position = Vector3(290.0306,25.9,-222.741)
	rotation.y = atan2(.3785,.9256)
	for tint: String in [ROCK,PALE,DARK,WOOD,BEAM]:
		grain[tint] = village.surface_texture("Wood098" if tint in [WOOD,BEAM] else "Concrete048")
	# 골목 쪽 하단은 경사 아래까지 내려 뜨는 틈을 가린다.
	screen(19.71,16.93,19.71,19.46,.85)
	screen(19.71,22.04,19.71,31.16,.85)
	screen(19.71,31.16,9.48,31.16,2.65)
	screen(9.48,31.16,9.48,28.71,2.65)
	screen(9.48,28.71,6.03,28.71,2.22)
	screen(6.03,28.71,6.03,17.22,1.63)
	screen(6.03,17.22,19.71,17.22,.84)
	piece(Vector3(20.52,-.14,-20.75),Vector3(1.6,.44,2.54),ROCK)
	for i in range(14):
		var x := 19.3-.825*i
		piece(Vector3(x,-.098,-20.75),Vector3(.814,.24,1.32),PALE if i%4 else ROCK)
	for i in range(6):
		piece(Vector3(13.53,-.1,-21.81-.818*i),Vector3(1.06,.235,.8),ROCK)
	granite.begin(Mesh.PRIMITIVE_TRIANGLES)
	for site: Vector2 in [Vector2(8,22.4),Vector2(15.8,26.7)]:
		lantern(Vector3(site.x,0,-site.y))
	var stone := MeshInstance3D.new()
	stone.mesh = granite.commit()
	stone.material_override = part_material(ROCK)
	add_child(stone)
	sanctuary()
	finish_parts()

func screen(x: float,d: float,x2: float,d2: float,top: float) -> void:
	var a := Vector3(x,0,-d)
	var b := Vector3(x2,0,-d2)
	var width := a.distance_to(b)
	var n := ceili(width/1.72)
	var base := minf(.34,top-.52)
	span(a+Vector3.UP*(base-1.)*.5,b+Vector3.UP*(base-1.)*.5,.31,base+1.,DARK)
	span(a+Vector3.UP*base,b+Vector3.UP*base,.36,.09,ROCK)
	for i in range(n+1):
		piece(a.lerp(b,float(i)/n)+Vector3.UP*top*.5,Vector3(.15,top,.15),BEAM)
	for h: float in [base+.16,top-.14]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.094,.09,BEAM)
	var count := ceili(width/.135)
	for i in range(count):
		var p := a.lerp(b,(i+.5)/count)+Vector3.UP*(base+top)*.5
		piece(p,Vector3(.09,top-base-.06,.09),WOOD if i%7 else BEAM)
	var over := (b-a).normalized()*.092
	span(a-over+Vector3.UP*top,b+over+Vector3.UP*top,.22,.085,CAP)

func lantern(p: Vector3) -> void:
	# 팔각 받침과 위로 휘어 오르는 갓, 둥근 꼭지의 단면을 함께 돌린다.
	var profile := PackedVector2Array([Vector2(.47,-.1),Vector2(.47,.16),Vector2(.38,.23),
			Vector2(.28,.25),Vector2(.23,.32),Vector2(.16,.35),Vector2(.138,1.01),
			Vector2(.21,1.04),Vector2(.24,1.11),Vector2(.36,1.16),Vector2(.36,1.26),
			Vector2(0,1.26),Vector2(0,1.73),Vector2(.52,1.73),Vector2(.54,1.79),
			Vector2(.34,1.84),Vector2(.18,1.94),Vector2(.105,2.02),Vector2(.145,2.08),
			Vector2(.12,2.17),Vector2(0,2.31)])
	for k in range(8):
		var a := Vector3.RIGHT.rotated(Vector3.UP,(k+.5)*PI/4.)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(k+1.5)*PI/4.)
		for j in range(1,profile.size()):
			var low := profile[j-1]
			var high := profile[j]
			var u := p+Vector3.UP*low.y+a*low.x
			var v := p+Vector3.UP*low.y+b*low.x
			var w := p+Vector3.UP*high.y+b*high.x
			var t := p+Vector3.UP*high.y+a*high.x
			if low.x>0:
				face(u,w,v)
			if high.x>0:
				face(u,t,w)
	for i in [-.16,.16]:
		for j in [-.16,.16]:
			piece(p+Vector3(i,1.49,j),Vector3(.085,.48,.085),PALE)
	for side: float in [-.145,.145]:
		for bar: float in [-.075,0.,.075]:
			piece(p+Vector3(bar,1.49,side),Vector3(.014,.48,.014),BEAM)
			piece(p+Vector3(side,1.49,bar),Vector3(.014,.48,.014),BEAM)
		piece(p+Vector3(0,1.52,side),Vector3(.28,.017,.017),BEAM)
		piece(p+Vector3(side,1.52,0),Vector3(.017,.017,.28),BEAM)

func face(a: Vector3,b: Vector3,c: Vector3) -> void:
	granite.set_normal((c-a).cross(b-a).normalized())
	granite.add_vertex(a)
	granite.add_vertex(b)
	granite.add_vertex(c)

func sanctuary() -> void:
	for i in range(16):
		piece(Vector3(3.012,1.47+.207*i,-20.5),Vector3(.044,.2,6.),WOOD)
		piece(Vector3(0,1.47+.207*i,-23.51),Vector3(6.,.2,.044),WOOD)
	for i in range(5):
		piece(Vector3(3.05,3.05,-17.5-1.5*i),Vector3(.18,3.52,.18),BEAM)
		piece(Vector3(-3+1.5*i,3.05,-23.55),Vector3(.18,3.52,.18),BEAM)
	for h: float in [1.41,2.1,4.23,4.65]:
		piece(Vector3(3.06,h,-20.5),Vector3(.145,.13,6.46),BEAM)
		piece(Vector3(0,h,-23.56),Vector3(6.46,.13,.145),BEAM)
	for i in range(23):
		piece(Vector3(3.51,4.78,-16.7-i*.345),Vector3(.88,.11,.11),WOOD,Basis(Vector3.BACK,-.414))
	for side: float in [-1.,1.]:
		span(Vector3(0,6.49,-24.49),Vector3(side*4,4.73,-24.49),.15,.18,BEAM)
		piece(Vector3(side*3.98,4.72,-20.5),Vector3(.13,.16,8.11),BEAM)
	piece(Vector3(0,6.54,-20.5),Vector3(.28,.21,8.36),CAP)
