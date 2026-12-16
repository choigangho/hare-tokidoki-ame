extends "res://world/nature/Glory.gd"
## B2557. 현관 쪽 모서리에서 -X가 골목 안쪽, +Z가 빵집 방향.
const CEDAR := "795039"
const IRON := "494847"

func furnish(house: Dictionary,walker: HareWalk) -> void:
	var a: Array = house.poly[9]
	var b: Array = house.poly[0]
	position = Vector3(a[0],house.z,-float(a[1]))
	var axis := (position-Vector3(b[0],position.y,-float(b[1]))).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	entrance()
	shade(-7.175)
	garden(-12.91,walker)
	for x: float in [-4.3,-9.99,-15.78,-18.64]:
		piece(Vector3(x,.24,.017),Vector3(.53,.16,.04),IRON)
		for j in range(5):
			piece(Vector3(x,.18+j*.03,.041),Vector3(.49,.012,.018),"918b80")
	for x: float in [-15.78,-18.64]:
		for y: float in [1.32,1.72]:
			piece(Vector3(x,y,.18),Vector3(1.78,.029,.038),GREEN)
			for dx: float in [-.86,.86]:
				piece(Vector3(x+dx,y,.09),Vector3(.024,.024,.19),GREEN)
		for j in range(15):
			piece(Vector3(x+(j-7)*.122,1.52,.18),Vector3(.016,.4,.017),GREEN)
	end_gate()
	courtyard()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 45.

func entrance() -> void:
	piece(Vector3(-1.19,2.31,.365),Vector3(1.97,.066,.78),GREEN,Basis(Vector3.RIGHT,.12))
	piece(Vector3(-1.19,2.244,.754),Vector3(2.,.088,.055),IRON)
	for x: float in [-.4,-1.956]:
		span(Vector3(x,1.951,.025),Vector3(x,2.236,.63),.027,.032,IRON)
		piece(Vector3(x,2.027,.023),Vector3(.055,.214,.039),IRON)
	piece(Vector3(-1.1,2.222,.29),Vector3(.32,.113,.17),IRON)
	piece(Vector3(-1.1,2.153,.29),Vector3(.28,.047,.142),"e3dcc3")
	piece(Vector3(-1.17,-.022,.223),Vector3(1.48,.066,.417),IRON)
	for i in range(7):
		for j in range(2):
			piece(Vector3(-.54-i*.21,.016,.119+j*.205),Vector3(.205,.021,.199),"867469" if (i+j)%3 else "948275")

func shade(x: float) -> void:
	for dx: float in [-.78,.78]:
		piece(Vector3(x+dx,2.546,.104),Vector3(.038,.054,.226),IRON)
	piece(Vector3(x,2.53,.193),Vector3(1.96,.046,.049),CEDAR)
	for i in range(2):
		var middle := x+(i-.5)*.913
		var rows := 48 if i==0 else 32
		var low := 2.51-.022*rows
		for j in range(rows):
			piece(Vector3(middle,2.498-j*.022,.188),Vector3(.899,.019,.015),["b79461","c2a370","ae8c58"][(j*7+i+j/4)%3])
		piece(Vector3(middle,low,.191),Vector3(.915,.055,.06),WOOD)
		for j in range(5):
			piece(Vector3(middle+(j-2)*.198,(2.54+low)*.5,.201),Vector3(.008,2.54-low,.009),IRON)

func garden(x: float,walker: HareWalk) -> void:
	leaves.rng.seed = 2557
	for dx: float in [-.51,.51]:
		for foot: float in [-.32,.32]:
			piece(Vector3(x+dx+foot,.04,.225),Vector3(.15,.109,.294),"86817a")
		piece(Vector3(x+dx,.211,.223),Vector3(.942,.243,.311),"97583b")
		piece(Vector3(x+dx,.33,.223),Vector3(.981,.065,.35),"be7c50")
		piece(Vector3(x+dx,.363,.223),Vector3(.915,.01,.29),SOIL)
		for j in range(3):
			walker.pots.append(to_global(Vector3(x+dx+(j-1)*.32,0,.247)))
	for dx: float in [-.93,.93]:
		span(Vector3(x+dx,.36,.324),Vector3(x+dx,2.68,.174),.028,.029,GREEN)
		piece(Vector3(x+dx,2.68,.092),Vector3(.048,.04,.19),IRON)
	for i in range(8):
		piece(Vector3(x,.54+i*.304,.312-i*.0197),Vector3(1.9,.013,.012),WOOD)
	for i in range(10):
		var px := x+(i-4.5)*.2
		span(Vector3(px,.36,.324),Vector3(px,2.68,.174),.007,.007,WOOD)
		climb(Vector3(px,.364,.324),leaves.rng.randf_range(1.72,2.31)*(.51 if i in [3,4,5] else 1.),.065,i)
	finish_vines()

# 지도 끝의 두 주택 사이. 골목의 마지막 보행점에서 약 30cm 뒤에 둔다.
func end_gate() -> void:
	for z: float in [.094,1.568]:
		piece(Vector3(-21.35,.635,z),Vector3(.117,1.34,.117),CEDAR)
		piece(Vector3(-21.35,.103,z),Vector3(.154,.26,.154),"86817a")
		piece(Vector3(-21.35,1.315,z),Vector3(.135,.037,.135),IRON)
	for h: float in [.204,1.023]:
		piece(Vector3(-21.385,h,.83),Vector3(.063,.076,1.368),CEDAR)
	for i in range(17):
		piece(Vector3(-21.331,.605,.193+i*.08),Vector3(.04,1.068,.053),[WOOD,"946344",CEDAR][i%3])
	piece(Vector3(-21.34,1.156,.83),Vector3(.115,.048,1.37),CEDAR)
	for h: float in [.204,1.023]:
		piece(Vector3(-21.302,h,.247),Vector3(.028,.044,.351),IRON)
	piece(Vector3(-21.298,.925,1.48),Vector3(.039,.06,.26),IRON)
	piece(Vector3(-21.27,.965,1.402),Vector3(.033,.11,.03),GREEN)

# 문 너머에서 항구가 내려다보이는 틈은 열어 둔다.
func courtyard() -> void:
	for i in range(5):
		var x := -23.04-i*.719
		piece(Vector3(x,.51,.096),Vector3(.074,1.12,.072),CEDAR)
		piece(Vector3(x,1.078,.096),Vector3(.088,.032,.089),IRON)
	for j in range(6):
		piece(Vector3(-24.48,.356+j*.12,.141),Vector3(2.94,.091,.025),WOOD if j%2 else CEDAR)
	piece(Vector3(-24.48,.098,.122),Vector3(3.02,.288,.229),"86817a")
	piece(Vector3(-24.48,.246,.119),Vector3(3.045,.044,.253),"aca698")
	var flowers := Foliage.new()
	flowers.rng.seed = 221
	var pot := flowers.build(true)
	for i in range(4):
		var plant := MeshInstance3D.new()
		var scale_m: float = [.96,.75,1.04,.86][i]
		plant.mesh = pot
		plant.position = Vector3(-23.18-.476*i,.022*scale_m,.49)
		plant.rotation.y = 2.4*i
		plant.scale = Vector3.ONE*scale_m
		plant.visibility_range_end = 33.
		add_child(plant)
