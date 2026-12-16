class_name HareRailGarden extends "res://world/buildings/Structure.gd"
## 선로 쪽 두 집의 좁은 뒷문과 실외기 밑 화단.
const FRAME := "55483d"
const STEEL := "515858"
const STONE := "a7a294"

func build() -> void:
	var along := Vector3(-.38,0,-1.47).normalized()
	var front := along.cross(Vector3.UP)
	var axes := Basis(along,Vector3.UP,front)
	var door := Vector3(194.98,5.05,-79.705)
	piece(door+front*.04+Vector3.UP*.985,Vector3(.87,1.97,.075),FRAME,axes)
	piece(door+front*.087+Vector3.UP*1.359,Vector3(.742,1.057,.024),"949c94",axes)
	for i in range(7):
		var center := door+along*((i-3)*.104)
		piece(center+front*.101+Vector3.UP*1.36,Vector3(.022,1.075,.028),FRAME,axes)
		piece(center+front*.082+Vector3.UP*.426,Vector3(.098,.727,.029),"795e48",axes)
	for h: float in [.82,1.36,1.9]:
		piece(door+front*.115+Vector3.UP*h,Vector3(.758,.037,.031),FRAME,axes)
	piece(door+front*.136+along*.312+Vector3.UP*.853,Vector3(.034,.235,.05),"b5b4a9",axes)
	piece(door+front*.182,Vector3(.95,.093,.362),STONE,axes)
	piece(door+front*.285+Vector3.UP*2.102,Vector3(1.21,.067,.646),STEEL,axes*Basis(Vector3.RIGHT,.14))
	for side: float in [-.505,.505]:
		var anchor := door+along*side
		span(anchor+Vector3.UP*1.843,anchor+front*.459+Vector3.UP*2.052,.043,.043,STEEL)
	# 담장은 안쪽 배수관을 피해서 흙둑에 물린다.
	for x: float in [194.85,196.46]:
		piece(Vector3(x,5.91,-80.69),Vector3(.085,1.88,.084),FRAME)
	for i in range(18):
		piece(Vector3(194.924+i*.094,5.971,-80.63),Vector3(.087,1.68,.037),["745742","82634d",FRAME][i%3])
	for h: float in [5.3,6.55]:
		piece(Vector3(195.67,h,-80.677),Vector3(1.78,.074,.052),FRAME)
	piece(Vector3(195.67,6.862,-80.66),Vector3(1.81,.065,.178),STEEL)
	# 흙단이 끊기는 옆면은 뒷문에서 산 쪽으로 높아지는 콘크리트로 받친다.
	for i in range(6):
		var top := 5.16+i*.454+(.138 if i==0 else 0.0)
		var center := Vector3(196.073-i*.102,(top+4.44)*.5,-79.718-i*.427)
		piece(center,Vector3(.219,top-4.44,.428),"635e54")
	piece(Vector3(195.04,6.16,-82.03),Vector3(1.38,3.65,.61),"635e54")
	finish_parts()
	foot_bed()
	shop_bank()

func foot_bed() -> void:
	var right := Vector3(18.60,0,-4.66).normalized()
	var axes := Basis(right,Vector3.UP,right.cross(Vector3.UP))
	var foot := Vector3(210.38,0,-85.50)
	for row in [[1.2,-1.51,.79,1.33,6.86],[1.96,-1.011,.76,.796,7.245]]:
		var p := foot+axes*Vector3(row[0],row[4],row[1])
		var width: float = row[2]
		var depth: float = row[3]
		piece(p-Vector3.UP*.71,Vector3(width,1.38,depth),"827b70",axes)
		piece(p-Vector3.UP*.018,Vector3(width-.08,.036,depth-.08),"564334",axes)
		for sign_side: float in [-1,1]:
			piece(p+axes.x*(width-.067)*sign_side*.5,Vector3(.073,.099,depth),STONE,axes)
			piece(p+axes.z*(depth-.067)*sign_side*.5,Vector3(width-.14,.099,.073),STONE,axes)
		for i in range(3):
			var bush := MeshInstance3D.new()
			bush.mesh = preload("res://world/buildings/Border.gd").new().build(i==1,false)
			bush.position = p+axes.z*(i-1)*depth*.264+axes.x*(i%2-.5)*.224
			bush.rotation.y = i*1.91
			bush.scale = Vector3.ONE*(.87 if i==1 else 1.11)
			add_child(bush)
	finish_parts()

func shop_bank() -> void:
	# B2490 돌담과 비탈 사이의 노출된 절단면을 낮은 화단으로 잇는다.
	var right := Vector3(8.57,0,-6.22).normalized()
	var axes := Basis(right,Vector3.UP,right.cross(Vector3.UP))
	var root := Vector3(235.11,0,-104.79)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true,false)
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	for row in [[-1.35,.46,1.24,.97,8.52],[-1.72,-.62,.89,1.24,8.81],[-1.83,-1.88,1.03,1.32,9.17]]:
		var p := root+axes*Vector3(row[0],row[4],row[1])
		var width: float = row[2]
		var depth: float = row[3]
		piece(p-Vector3.UP*.58,Vector3(width,1.12,depth),"726c61",axes)
		piece(p-Vector3.UP*.017,Vector3(width-.08,.034,depth-.08),"564334",axes)
		for side: float in [-1,1]:
			piece(p+axes.x*(width-.08)*side*.5,Vector3(.085,.122,depth),STONE,axes)
			piece(p+axes.z*(depth-.08)*side*.5,Vector3(width-.16,.122,.082),STONE,axes)
		for i in range(6):
			var bush := MeshInstance3D.new()
			bush.mesh = flowers if i==2 or i==5 else grass
			bush.position = p+axes.z*(i%3-1)*depth*.27+axes.x*(floori(i/3.0)-.5)*width*.43
			bush.rotation.y = i*2.4
			bush.scale = Vector3.ONE*(1.04+.23*sin(i+width))
			add_child(bush)
	finish_parts()
	shutter(root+Vector3.UP*9.55,axes)

func shutter(at: Vector3,axes: Basis) -> void:
	var shop := preload("res://world/buildings/Shop.gd").new()
	add_child(shop)
	shop.transform = Transform3D(axes,at)
	shop.load_type()
	# 두 폭의 셔터를 받치는 중간 기둥과 아랫단의 손잡이.
	for x: float in [5.47,7.492,9.514]:
		shop.piece(Vector3(x,1.117,.084),Vector3(.076,2.234,.072),"666968")
		shop.piece(Vector3(x,1.117,.127),Vector3(.048,2.234,.018),"92948b")
	for x: float in [6.48,8.504]:
		shop.piece(Vector3(x,.047,.067),Vector3(1.953,.092,.097),"626360")
		shop.piece(Vector3(x,.096,.112),Vector3(1.953,.017,.037),"989990")
		shop.piece(Vector3(x,.548,.085),Vector3(.102,.082,.03),"68695f")
		shop.piece(Vector3(x,.548,.102),Vector3(.01,.03,.01),"333636")
		for dx: float in [-.49,.49]:
			shop.piece(Vector3(x+dx,.365,.085),Vector3(.18,.065,.028),"86897e")
			shop.piece(Vector3(x+dx,.36,.103),Vector3(.144,.033,.012),"424541")
			shop.piece(Vector3(x+dx,.389,.11),Vector3(.174,.013,.032),"adada1")
	# 셔터 가까이에서만 읽히는 작은 휴업 안내판.
	for dx: float in [-.164,.164]:
		shop.span(Vector3(7.492,1.823,.144),Vector3(7.492+dx,1.591,.156),.008,.008,FRAME)
	shop.piece(Vector3(7.492,1.823,.146),Vector3(.027,.027,.042),STEEL)
	shop.piece(Vector3(7.492,1.466,.158),Vector3(.538,.266,.032),FRAME)
	shop.piece(Vector3(7.492,1.466,.177),Vector3(.495,.223,.009),shop.PAPER)
	shop.letter("本日休業",Vector3(7.492,1.466,.186),.097,"963b2b",0,18.)
	shop.finish_parts()
