extends "res://world/buildings/RooftopHome.gd"
## B2341. 학교 서쪽 돌담 위 폭 1 m의 기초에 맞춰 두 통창 앞에 툇마루를 잇는다.
func build(boards: Texture2D) -> void:
	timber = boards
	var along := Vector3(-.60,0,-10.67).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(174.04,28.35,-168.49))
	piece(Vector3(5.34,.234,.847),Vector3(10.64,.14,.092),DARK)
	piece(Vector3(5.34,.243,.134),Vector3(10.64,.12,.094),DARK)
	for i in 13:
		var x := .18+.86*i
		piece(Vector3(x,.053,.842),Vector3(.154,.117,.155),"888379")
		piece(Vector3(x,.157,.842),Vector3(.097,.18,.102),DARK)
		piece(Vector3(x,.321,.479),Vector3(.068,.086,.928),ASH)
	for i in 8:
		piece(Vector3(5.34,.38,.066+i*.12),Vector3(10.66,.039,.114),ASH if i%3 else DARK)
	# 양쪽 끝은 막고 앞쪽에는 바람이 통하는 세로살을 둔다.
	for x: float in [.046,10.634]:
		piece(Vector3(x,.275,.48),Vector3(.053,.19,.957),DARK)
	for i in 115:
		piece(Vector3(.096+i*.092,.209,.908),Vector3(.054,.312,.038),ASH)
	var screens := preload("res://world/districts/hillside/TileFlight.gd").new()
	screens.begin_screens(self)
	screens.wall(Vector3.ZERO,Vector3.RIGHT)
	screens.screen(6.922,2.712,1.72)
	screens.screen(8.766,2.712,1.28)
	screens.finish_screens()
	var flowers := HareBorder.new().build(true)
	for item: Vector2 in [Vector2(.42,.64),Vector2(.91,.92),Vector2(1.59,.73),Vector2(9.86,.94)]:
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = Vector3(item.x,.399+.024*item.y,.559+.103*sin(item.x*6.))
		pot.scale = Vector3.ONE*item.y
		pot.rotation.y = item.x*7.
		add_child(pot)
	finish_parts()

# B2345. 계단에서 올려다보이는 쪽에 종을 건다. 현관을 오가는 폭은 비워 둔다.
func entry(boards: Texture2D) -> void:
	timber = boards
	var along := Vector3(-1.88,0,-2.93).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(175.01,27.25,-158.31))
	hood(1.49,2.46,2.62,.77)
	wind_bell(Vector3(2.568,2.06,.726))
	# 미닫이 위의 가로창과 목재 창살
	piece(Vector3(1.36,2.191,.048),Vector3(1.62,.337,.11),DARK)
	piece(Vector3(1.36,2.191,.108),Vector3(1.55,.268,.022),"697877")
	for i in 21:
		piece(Vector3(.62+.074*i,2.191,.127),Vector3(.019,.28,.029),DARK)
	piece(Vector3(1.36,2.191,.146),Vector3(1.6,.018,.015),DARK)
	# 우편함 위 사각등
	piece(Vector3(2.408,1.88,.062),Vector3(.143,.228,.128),"f1dbad")
	for h: float in [1.764,1.996]:
		piece(Vector3(2.408,h,.064),Vector3(.18,.025,.157),FRAME)
	for x: float in [2.343,2.473]:
		piece(Vector3(x,1.88,.127),Vector3(.017,.225,.015),FRAME)
	finish_parts()
