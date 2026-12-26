extends "res://world/buildings/Shop.gd"
## 레몬밭 아래 과자점. 왼쪽 모서리를 원점으로 오른쪽이 오르막이다.
const BEAM := "503229"
const CEDAR := "946346"
const GLASS := "9daba0"
const GLOW := "ffdc92"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"wood":["503229","946346","80503b"],
	"cement":["77716a"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [GLOW,GLASS,PAPER]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .64 if tint==GLOW else .23
		mat.roughness = .24
	return mat

func build(house: Dictionary) -> void:
	var a: Array = house.poly[0]
	var b: Array = house.poly[-2]
	position = Vector3(a[0],house.z,-a[1])
	var axis := (Vector3(b[0],position.y,-b[1])-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	piece(Vector3(3.52,-.13,.076),Vector3(7,1.26,.15),"77716a")
	piece(Vector3(3.52,1.63,.055),Vector3(7,2.28,.1),BEAM)
	for i in 52:
		piece(Vector3(.1+i*.134,1.63,.115),Vector3(.129,2.26,.04),CEDAR if i%4 else "80503b")
	for x: float in [.17,1.91,3.73,5.02,6.89]:
		piece(Vector3(x,1.63,.18),Vector3(.125,2.28,.16),BEAM)
		span(Vector3(x,2.47,.22),Vector3(x,2.8,.62),.074,.074,BEAM)
	piece(Vector3(3.52,2.65,.18),Vector3(7,.21,.18),BEAM)
	# 지도 출입점의 낮은 돌 문턱과 두 짝 미닫이문
	piece(Vector3(2.82,.19,.28),Vector3(1.87,.63,.54),"aaa094")
	for x: float in [2.4,3.24]:
		piece(Vector3(x,1.53,.162),Vector3(.833,2.05,.05),BEAM)
		piece(Vector3(x,1.73,.193),Vector3(.73,1.42,.02),GLASS)
		for j in 9:
			piece(Vector3(x+.08*(j-4),1.5,.22),Vector3(.017,1.92,.032),CEDAR)
		for y: float in [.57,1,1.53,2.44]:
			piece(Vector3(x,y,.231),Vector3(.81,.054,.04),CEDAR)
		piece(Vector3(x+signf(2.82-x)*.33,1.42,.27),Vector3(.023,.29,.044),"dca962")
	curtain()
	showcase()
	for x: float in [4.37,5.96]:
		var width := 1.14 if x<5 else 1.72
		piece(Vector3(x,1.91,.16),Vector3(width,1.15,.035),PAPER)
		for j in range(1,roundi(width/.095)):
			piece(Vector3(x-width/2+j*.095,1.91,.2),Vector3(.023,1.15,.05),BEAM)
		for y: float in [1.34,1.57,2.24,2.48]:
			piece(Vector3(x,y,.21),Vector3(width,.044,.052),BEAM)
		piece(Vector3(x,1.28,.25),Vector3(width,.07,.28),CEDAR)
	piece(Vector3(5.96,1.91,.267),Vector3(1.28,.52,.07),BEAM)
	letter("御 菓 子 司",Vector3(5.96,2.052,.305),.09,PAPER)
	letter("坂 の 雫",Vector3(5.96,1.84,.305),.22,GLOW)
	# 과자점 돌출 간판은 높은 쪽에서도 머리 위에 둔다.
	for y: float in [3.26,4.19]:
		piece(Vector3(6.62,y,.54),Vector3(.086,.075,1.1),BEAM)
	piece(Vector3(6.62,3.73,.68),Vector3(.108,.88,.61),GLOW)
	for z: float in [.37,.99]:
		piece(Vector3(6.62,3.73,z),Vector3(.13,.88,.036),BEAM)
	for side: float in [-1,1]:
		letter("坂\nの\n雫",Vector3(6.62+side*.058,3.73,.68),.194,INK,side*PI/2)
	finish_parts()

func curtain() -> void:
	piece(Vector3(2.82,2.63,.4),Vector3(2,.035,.035),CEDAR)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/LemonCloth.gdshader")
	var panel := PlaneMesh.new()
	panel.orientation = PlaneMesh.FACE_Z
	panel.size = Vector2(.57,.71)
	panel.subdivide_width = 20
	panel.subdivide_depth = 10
	panel.material = fabric
	for i in 3:
		var cloth := MeshInstance3D.new()
		cloth.mesh = panel
		cloth.position = Vector3(2.82+(i-1)*.59,2.28,.4)
		cloth.set_instance_shader_parameter("section",float(i))
		add_child(cloth)

func showcase() -> void:
	piece(Vector3(1.04,1.6,.155),Vector3(1.61,1.72,.035),GLOW)
	for y: float in [.74,1.11,1.51,1.95,2.46]:
		piece(Vector3(1.04,y,.29),Vector3(1.61,.045,.265),BEAM)
	for x: float in [.26,1.82]:
		piece(Vector3(x,1.6,.39),Vector3(.04,1.76,.04),CEDAR)
	piece(Vector3(1.04,1.345,.39),Vector3(.04,1.21,.04),CEDAR)
	for i in 6:
		for j in 3:
			var at := Vector3(.42+(i%3)*.218+floorf(i/3.)*.8,.813+j*.095,.292)
			piece(at,Vector3(.204,.088,.187),[PAPER,"789172","e3ab42"][(i+j)%3])
			piece(at,Vector3(.039,.09,.191),PAPER)
	for y: float in [1.19,1.59]:
		for i in 10:
			var x := .365+(i%5)*.143+floorf(i/5.)*.79
			piece(Vector3(x,y,.292),Vector3(.13,.101,.157),PAPER if y<1.4 else "e3ab42")
			piece(Vector3(x,y,.374),Vector3(.045,.053,.01),"789172")
		for x: float in [.65,1.43]:
			piece(Vector3(x,y+.197,.19),Vector3(.57,.128,.025),PAPER)
			letter("檸檬ケーキ" if y>1.4 else "瀬戸の羊羹",Vector3(x,y+.197,.207),.084,INK)
	letter("季 節 の 菓 子",Vector3(1.04,2.21,.18),.145,INK)
