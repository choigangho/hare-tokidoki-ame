extends "res://world/buildings/Shop.gd"
## 해안도로의 작은 대합실. 바다 쪽을 바라보는 벤치에 비닐우산 한 자루가 남았다.
const BUS := "265671"
const IVORY := "f3eedc"
const PAINT := "66786f"

func foot(pair: Array) -> Vector3:
	return Vector3(pair[0],0,pair[1])

func build(data: Dictionary) -> void:
	load_type()
	var hut := foot(data.shelter)
	prop("busstop_shelter",hut,1.)
	prop("bicycle",foot(data.bike)+Vector3.UP*.017,1.)
	prop("postbox_round",foot(data.post),1.)
	prop("umbrella_vinyl_closed",hut+Vector3(-.94,.495,-.33),1.,Basis(Vector3.BACK,-PI/2))
	# 골함석 지붕의 끝단과 노선도 옆의 바랜 행사 안내.
	piece(hut+Vector3(0,2.137,.928),Vector3(2.73,.091,.051),PAINT)
	piece(hut+Vector3(0,2.141,.956),Vector3(1.12,.174,.021),IVORY)
	letter("朝 霧 港　待 合 所",hut+Vector3(0,2.144,.97),.099,BUS)
	piece(hut+Vector3(-.52,1.22,-.617),Vector3(.48,.676,.016),PAPER)
	piece(hut+Vector3(-.52,1.215,-.606),Vector3(.423,.30,.011),"608d9c")
	letter("港 の 朝 市",hut+Vector3(-.52,1.452,-.598),.073,INK)
	letter("日曜　朝七時",hut+Vector3(-.52,.988,-.598),.058,INK)
	for i in range(4):
		var a := hut+Vector3(-.689+i*.078,1.133,-.596)
		span(a,a+Vector3(.148,.146,0),.014,.014,IVORY)
	signpost(foot(data.pole))
	for pair: Vector2 in [Vector2(-12.9,-3.2),Vector2(5.5,13.65)]:
		var a := Vector3(pair.x,0,-8.436)
		var b := Vector3(pair.y,0,-8.436)
		for j in range(6):
			piece(a.lerp(b,j*.2)+Vector3.UP*.47,Vector3(.052,.87,.052),PAINT)
		for y: float in [.42,.89]:
			span(a+Vector3.UP*y,b+Vector3.UP*y,.055,.053,PAINT)
	finish_parts()

func disc(at: Vector3,r: float,thick: float,tint: String,vertical: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 32
	cylinder.rings = 1
	cylinder.top_radius = r
	cylinder.bottom_radius = r
	cylinder.height = thick
	cylinder.material = part_material(tint)
	var node := MeshInstance3D.new()
	node.mesh = cylinder
	node.position = at
	if vertical:
		node.rotation.x = PI/2
	add_child(node)

func signpost(at: Vector3) -> void:
	disc(at+Vector3.UP*.078,.241,.156,"878682",false)
	disc(at+Vector3.UP*1.14,.033,2.13,IVORY,false)
	disc(at+Vector3.UP*2.027,.31,.066,BUS,true)
	piece(at+Vector3.UP*1.28,Vector3(.474,.744,.081),BUS)
	for side: int in [-1,1]:
		var face := Vector3.BACK*side
		var angle := PI if side<0 else 0.
		var center := at+Vector3.UP*2.027+face*.042
		disc(center,.285,.022,IVORY,true)
		piece(center+Vector3.UP*.128+face*.013,Vector3(.51,.094,.009),BUS)
		letter("朝霧町営バス",center+Vector3.UP*.128+face*.02,.057,IVORY,angle)
		letter("朝霧港",center-Vector3.UP*.023+face*.016,.127,INK,angle)
		letter("あさぎりこう",center-Vector3.UP*.149+face*.016,.042,BUS,angle)
		var board := at+Vector3.UP*1.253+face*.046
		piece(board,Vector3(.431,.638,.014),IVORY)
		letter("駅前ゆき　時刻表",board+Vector3.UP*.266+face*.011,.04,BUS,angle)
		var morning := ["06　15","07　10 40","08　10 40","09　05","10　05","11　05","12　05"]
		var evening := ["13　05","14　05","15　05","16　05","17　10 40","18　10 40","19　15"]
		for j in range(7):
			var line := board+Vector3.UP*(.225-j*.075)
			piece(line+face*.009,Vector3(.42,.002,.004),"96a59f")
			var row := line-Vector3.UP*.037+face*.016
			letter(morning[j],row-Vector3.RIGHT*side*.104,.037,INK,angle)
			letter(evening[j],row+Vector3.RIGHT*side*.104,.037,INK,angle)
