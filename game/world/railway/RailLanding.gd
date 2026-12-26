extends "res://world/buildings/Structure.gd"
## LN094 윗집. 계단을 오르는 방향이 -Z, 높이는 해발 기준.
const ROCK := "797873"
const EDGE := "89877c"
const ZINC := "465353"
const WOOD := "594234"
var masonry: Material

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["89877c"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return masonry if tint == ROCK else super.part_material(tint)

func build(stone: Material) -> Array:
	masonry = stone
	var right := Vector3(18.60,0,-4.66).normalized()
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	position = Vector3(210.38,0,-85.50)
	terrace(13.24,13.93,11.96)
	terrace(13.93,14.68,12.57)
	terrace(14.68,19.035,13.193)
	# 아래 두 단은 흙을 채운 화단. 계단 쪽과 아래쪽만 갓돌이 보인다.
	for bed: Vector3 in [Vector3(-1.46,11.96,-13.625),Vector3(-1.46,12.57,-14.35)]:
		piece(bed,Vector3(.864,.045,.546),"514334")
	finish_parts()
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.position = Vector3(-.74,13.193,-16.9)
	vines.rotation.y = PI*.5
	vines.leaves.rng.seed = 23832
	vines.trough(-1.13,-.32,1.04,HareBorder.new().build(false,false))
	vines.trough(.15,-.29,1.31,HareBorder.new().build(true,false))
	vines.spill(-1.24,.0,0.,8,1.41)
	vines.spill(-.61,.0,0.,4,.39)
	vines.spill(.34,.0,0.,9,.77)
	vines.finish_bank()
	entrance()
	var gate_row := GateRow.new()
	gate_row.name = "UpperGateRow"
	add_child(gate_row)
	gate_row.build()
	var plants: Array = []
	for row: Array in [
			["shrub",-1.56,12.46,-14.34,.56,.55],["sedge",-1.17,12.55,-14.25,.68,.75],
			["ajisai",-1.41,11.88,-13.58,.61,1.8],["sedge",-1.79,11.94,-13.45,.7,2.5],
			["shrub",-1.82,11.05,-13.06,.68,-.3],["sedge",-1.24,11.03,-12.96,.87,1.2],
			["sedge",-1.56,10.95,-12.68,.78,.3],["sedge",-1.24,10.7,-12.46,.51,2.1]]:
		var at := to_global(Vector3(row[1],row[2],row[3]))
		plants.append([row[0],at.x,at.y,at.z,row[4],row[5]])
	return plants

func terrace(a: float,b: float,h: float) -> void:
	piece(Vector3(-1.34,(h+9.9)*.5,-(a+b)*.5),Vector3(1.14,h-10.08,b-a),ROCK)
	var n := ceili((b-a)/.92)
	var length_m := (b-a)/n
	for i in n:
		piece(Vector3(-1.32,h-.054,-a-length_m*(i+.5)),Vector3(1.16,.108,length_m-.006),EDGE)

func entrance() -> void:
	# 문 앞 발판과 같은 법선. 계단 중심선에서 약 2도 돌아선다.
	var porch := HareStructure.new()
	add_child(porch)
	var front := Vector3(.977834,0,-.209382).normalized()
	porch.global_transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(203.99535,13.15,-104.79328))
	porch.piece(Vector3(0,-.094,.057),Vector3(1.69,.198,.184),EDGE)
	porch.piece(Vector3(0,2.348,.41),Vector3(2.22,.058,.92),ZINC,Basis(Vector3.RIGHT,.13))
	porch.piece(Vector3(0,2.275,.861),Vector3(2.24,.084,.046),ZINC)
	porch.piece(Vector3(0,2.253,.656),Vector3(2.18,.083,.072),WOOD)
	for x: float in [-.944,.944]:
		porch.piece(Vector3(x,2.089,.049),Vector3(.073,.59,.093),WOOD)
		porch.span(Vector3(x,1.838,.073),Vector3(x,2.249,.64),.057,.068,WOOD)
	for i in 9:
		porch.span(Vector3((i-4)*.26,2.353,.025),Vector3((i-4)*.26,2.248,.838),.046,.052,WOOD)
	porch.finish_parts()

# N224·225. 기존 현관으로 꺾이는 참과 N206의 손잡이 사이를 잇는다.
static func at_gate(flat: Vector2) -> bool:
	var delta := flat-Vector2(210.38,-85.50)
	var right := Vector2(18.6,-4.66).normalized()
	var x := delta.dot(right)
	var t := delta.dot(Vector2(right.y,-right.x))
	return (x<-.496 and x> -1.8 and t>20.63 and t<22.98) or (x>.49 and x<1.92 and t>19.55 and t<23.936)

class GateRow extends HareStructure:
	func part_material(tint: String) -> Material:
		var mat := super.part_material(tint) as StandardMaterial3D
		if tint in ["aca6a1","b7aea0"]:
			var local := "res://assets/fab/ConcreteBlock/T_ugsifevlw_1K_B.jpg"
			var cc0 := "res://assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg"
			for source: String in ([local,cc0] if tint=="aca6a1" else [cc0]):
				if FileAccess.file_exists(source):
					var img := Image.load_from_file(ProjectSettings.globalize_path(source))
					if img and not img.is_empty():
						img.generate_mipmaps()
						mat.albedo_texture = ImageTexture.create_from_image(img)
						break
			mat.albedo_color = Color("f9f8ff" if tint=="aca6a1" else "dde6fb")
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE*.48
			mat.uv1_world_triplanar = true
		return mat

	func build() -> void:
		# 문짝은 수평으로 놓고 바닥 경사는 문지방 아래 돌에 흡수한다.
		piece(Vector3(-1.095,14.144,-21.836),Vector3(.734,2.751,2.066),"302421")
		piece(Vector3(-.726,13.002,-21.841),Vector3(.134,.386,2.094),"6c645c")
		piece(Vector3(-.736,14.064,-20.769),Vector3(.153,1.792,.159),"342828")
		piece(Vector3(-.737,15.129,-20.769),Vector3(.152,.339,.159),"d4d0c8")
		for j in 4:
			var t := 21.086+j*.501
			var x := -.701+.012*(j%2)
			piece(Vector3(x,14.183,-t),Vector3(.043,1.956,.492),"211e20")
			for k in 8:
				piece(Vector3(x+.028,14.188,-t-.174+k*.05),Vector3(.017,1.832,.013),"999691")
			for d: float in [-.229,.229]:
				piece(Vector3(x+.043,14.187,-t+d),Vector3(.062,1.994,.042),"96613e")
			for h: float in [13.244,14.109,15.128]:
				piece(Vector3(x+.044,h,-t),Vector3(.058,.102,.468),"a36b42")
		piece(Vector3(-.61,14.005,-21.84),Vector3(.031,.142,.028),"bd9f75")
		piece(Vector3(-.714,15.326,-21.837),Vector3(.17,.314,2.118),"302925")
		piece(Vector3(-.958,15.554,-21.833),Vector3(1.12,.092,2.159),"26252a",Basis(Vector3.BACK,-.181))
		piece(Vector3(-.396,15.429,-21.833),Vector3(.077,.107,2.204),"302d2e")
		# 계단 쪽 담은 4단, 안쪽은 녹슨 철문을 두 기둥 사이로 물린다.
		piece(Vector3(.809,13.017,-21.19),Vector3(.262,.701,2.91),"615953")
		piece(Vector3(.807,13.787,-21.19),Vector3(.177,.853,2.898),"655f5f")
		for row in 4:
			for i in 7:
				piece(Vector3(.799,13.471+row*.211,-19.953-i*.412),Vector3(.196,.194,.398),"aca6a1")
				# 블록의 얕은 소용돌이 두 개를 서로 반대 방향으로 돌린다.
				for sign_x: float in [-1.,1.]:
					var prev := Vector3(.7,13.471+row*.211,-19.953-i*.412)
					for k in range(1,14):
						var angle := k*.562
						var radius := .093-.0056*k
						var next := Vector3(.7,13.471+row*.211+sign_x*sin(angle)*radius*.81,
								-19.953-i*.412+sign_x*(.093-cos(angle)*radius))
						span(prev,next,.009,.009,"928b84")
						prev = next
		for i in 7:
			piece(Vector3(.795,14.258,-19.953-i*.412),Vector3(.271,.098,.409),"9d9891")
		for t: float in [22.735,23.765]:
			piece(Vector3(.781,13.674,-t),Vector3(.236,1.379,.215),"aca6a1")
			piece(Vector3(.781,14.391,-t),Vector3(.297,.066,.27),"615a55")
		for j in 9:
			piece(Vector3(.821,13.69,-22.89-.09*j),Vector3(.028,.967,.023),"4a3630")
		for h: float in [13.395,14.147]:
			piece(Vector3(.821,h,-23.25),Vector3(.045,.046,.886),"633c2e")
		piece(Vector3(1.523,14.467,-21.248),Vector3(.884,3.212,2.84),"443c3b")
		piece(Vector3(1.038,15.103,-21.547),Vector3(.116,.686,1.204),"aba69c")
		for side: float in [-.288,.288]:
			piece(Vector3(.969,15.103,-21.547+side),Vector3(.029,.63,.544),"596574")
		piece(Vector3(.98,14.73,-21.547),Vector3(.167,.057,1.25),"433a38")
		piece(Vector3(1.255,16.085,-21.262),Vector3(1.418,.124,3.027),"312b2c",Basis(Vector3.BACK,.14))
		piece(Vector3(1.411,14.589,-23.255),Vector3(.46,2.85,1.241),"2d2323")
		for j in 14:
			piece(Vector3(1.156,14.257,-22.794-.071*j),Vector3(.058,1.928,.026),"594636")
		piece(Vector3(1.195,15.416,-23.256),Vector3(1.042,.093,1.189),"322c2a")
		# N206 쪽에 이어진 진한 널벽의 윗부분은 흰 회벽이다.
		piece(Vector3(-.828,15.069,-23.657),Vector3(.133,.671,1.638),"d4d0c8")
		for h: float in [14.731,15.427]:
			piece(Vector3(-.779,h,-23.657),Vector3(.112,.067,1.713),"32272a")
		for t: float in [22.885,24.412]:
			piece(Vector3(-.769,15.074,-t),Vector3(.109,.692,.051),"2c2424")
		for j in 18:
			piece(Vector3(-.836-.005*j,14.28,-22.906-j*.089),Vector3(.089,.883,.087),"36282a" if j%3 else "413234")
		piece(Vector3(.989,14.8,-22.678),Vector3(.065,2.236,.067),"453633")
		piece(Vector3(1.038,15.345,-23.229),Vector3(.072,.102,1.436),"423639")
		piece(Vector3(1.126,14.965,-23.829),Vector3(.192,2.894,.273),"6b6260")
		piece(Vector3(1.079,15.897,-23.2),Vector3(.125,.632,1.12),"494443")
		for i in 2:
			piece(Vector3(1.009,15.896,-22.938-i*.537),Vector3(.024,.572,.511),"64707b")
		# 구운 도로의 단면을 따라 얇은 콘크리트 덧면과 양쪽 물길을 잇는다.
		var sections := [Vector2(19.25,12.81),Vector2(20.02,12.81),Vector2(20.47,12.847),Vector2(20.85,12.887),Vector2(21.15,12.924),
			Vector2(21.96,13.048),Vector2(22.28,13.102),Vector2(22.92,13.225),
			Vector2(23.2,13.28),Vector2(23.6,13.373),Vector2(23.9,13.445),Vector2(24.2,13.522)]
		for i in range(1,sections.size()):
			var a: Vector2 = sections[i-1]
			var b: Vector2 = sections[i]
			var slope := Basis(Vector3.RIGHT,(b-a).angle())
			var mid := Vector3(-.035,(a.y+b.y)*.5-.008,-(a.x+b.x)*.5)
			piece(mid,Vector3(1.062,.037,a.distance_to(b)+.001),"b7aea0",slope)
			for side: float in [-.583,.583]:
				piece(mid+Vector3(side,-.006,0),Vector3(.122,.036,a.distance_to(b)),"645f5a",slope)
		piece(Vector3(-.128,13.379,-23.54),Vector3(.425,.013,.334),"322e30",Basis(Vector3.RIGHT,.23))
		finish_parts()
