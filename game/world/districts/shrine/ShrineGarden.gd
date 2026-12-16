extends "res://world/buildings/Structure.gd"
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
	mat.shader = preload("res://shaders/Patina.gdshader")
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
	# 앞마당 자갈막이 돌은 중앙 계단 폭을 비운다.
	for side: float in [-1.,1.]:
		for i in range(11):
			piece(Vector3(side*(1.76+.91*i),-.118,-1.516),Vector3(.9,.274,.161),ROCK if i%3 else DARK)
	hall()
	litter()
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

func hall() -> void:
	# 예배당 뒤는 가운데 복도가 들어오는 두 칸을 비워 두고 양옆에 덧문을 단다.
	for side: float in [-1.,1.]:
		for i in range(3):
			var x := side*(2.+2.75*i)
			piece(Vector3(x,2.76,-14.58),Vector3(.225,4.12,.22),BEAM)
			piece(Vector3(x,.83,-14.58),Vector3(.26,.26,.27),CAP)
			for k in range(3):
				piece(Vector3(x,4.20+k*.17,-14.71-k*.13),Vector3(.39+.28*k,.146,.54+.22*k),WOOD if k==1 else BEAM)
		for i in range(2):
			var x := side*(3.375+2.75*i)
			for k in range(12):
				piece(Vector3(x,1.05+k*.23,-14.52),Vector3(2.55,.222,.066),WOOD)
			piece(Vector3(x,2.97,-14.57),Vector3(2.22,1.33,.13),BEAM)
			for k in range(-8,9):
				piece(Vector3(x+.123*k,2.97,-14.66),Vector3(.044,1.29,.085),WOOD)
			for h: float in [2.30,2.91,3.65]:
				piece(Vector3(x,h,-14.71),Vector3(2.32,.084,.128),WOOD)
			piece(Vector3(x,3.79,-14.78),Vector3(2.45,.082,.52),CAP,Basis(Vector3.RIGHT,-.18))
		for h: float in [.95,2.21,3.76,4.13,4.7]:
			piece(Vector3(side*4.76,h,-14.60),Vector3(5.82,.156,.185),BEAM)
		for k in range(21):
			piece(Vector3(side*(1.96+k*.315),4.73,-15.05),Vector3(.11,.13,1.03),WOOD)
		piece(Vector3(side*5.15,4.89,-15.51),Vector3(6.72,.19,.17),BEAM)
		# 복도 양쪽 판재와 수직살.
		for k in range(15):
			piece(Vector3(side*2.036,1.01+k*.22,-16.),Vector3(.086,.21,3.),WOOD)
		for k in range(3):
			piece(Vector3(side*2.103,2.65,-14.65-k*1.35),Vector3(.16,3.57,.145),BEAM)
		for h: float in [1.04,2.23,3.86,4.36]:
			piece(Vector3(side*2.09,h,-16.07),Vector3(.19,.16,3.18),BEAM)
		# 본전 동판 이음매.
		for k in range(15):
			span(Vector3(0,6.67,-16.61-k*.55),Vector3(side*3.99,4.882,-16.61-k*.55),.039,.046,"52695d")
		# 예배당 옆의 닫힌 판문과 처마 밑 환기창.
		for bay in range(4):
			var d := 6.66+2.22*bay
			for k in range(12):
				piece(Vector3(side*7.622,2.14,-d+.164*(k-5.5)),Vector3(.058,2.38,.159),WOOD if k%6 else BEAM)
			for h: float in [1.12,2.97]:
				piece(Vector3(side*7.663,h,-d),Vector3(.064,.09,2.02),BEAM)
			for k in range(-7,8):
				piece(Vector3(side*7.68,3.99,-d+.123*k),Vector3(.083,.89,.043),WOOD)

func litter() -> void:
	# 나무 그늘 중심으로 마른 잎과 자갈을 흩고 주 동선은 쓸어 둔다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 208612
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := PackedColorArray([Color("885b33"),Color("b08443"),Color("796336"),Color("766e62"),Color("978d79")])
	for center: Vector2 in [Vector2(10,26.8),Vector2(15.5,28.2),Vector2(18.3,24.4),Vector2(16,18.6),
			Vector2(10.1,18.9),Vector2(7.7,23.6),Vector2(5.2,2.48),Vector2(-3.8,3.4)]:
		for i in range(86):
			var x := rng.randfn(center.x,1.38)
			var d := rng.randfn(center.y,1.15)
			if center.y<5.:
				if d<1.61 or d>4.96 or absf(x)<1.3 or absf(x)>7.6:
					continue
			elif x<6.25 or x>19.5 or d<17.5 or d>28.46 or absf(d-20.75)<.69 or (absf(x-13.53)<.58 and d<26.36):
				continue
			var p := Vector3(x,.006,-d)
			var axis := Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(0.,TAU))
			var a := axis*rng.randf_range(.026,.071)
			var b := axis.cross(Vector3.UP)*rng.randf_range(.012,.024)
			var peak := p+Vector3.UP*rng.randf_range(.008,.022)
			var rim := [p+a,p+b,p-a,p-b]
			var tint := colors[rng.randi_range(0,colors.size()-1)]
			for k in range(4):
				var u: Vector3 = rim[k]
				var v: Vector3 = rim[(k+1)%4]
				mesh.set_color(tint.srgb_to_linear())
				mesh.set_normal((v-peak).cross(u-peak).normalized())
				mesh.add_vertex(peak)
				mesh.add_vertex(u)
				mesh.add_vertex(v)
	var scatter := MeshInstance3D.new()
	scatter.mesh = mesh.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .92
	scatter.material_override = mat
	scatter.visibility_range_end = 34.
	scatter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scatter)
