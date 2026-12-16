extends "res://world/buildings/Shop.gd"
## B2380. 도로의 높은 쪽에서 두 단 올라 목욕탕 지붕 너머 해협을 보는 자리.
const MASONRY := "797873"
const WOOD := "735139"
const RIM := "996e48"
const FRAME := "423d38"
const TEAL := "305955"
const GLASS := "747f7f"
const EDGE := 1.346
const BOXES := [6.065,7.27,9.671]
const START := .66
const END := 10.272
var stone: Material

func part_material(tint: String) -> Material:
	if tint==MASONRY:
		return stone
	if tint in [WOOD,RIM]:
		return joinery(tint)
	if tint==GLASS:
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://shaders/BathGlass.gdshader")
		return glass
	return super.part_material(tint)

func build(house: Dictionary,wood: Texture2D,rock: Material) -> Array:
	timber = wood
	stone = rock
	var a: Array = house.poly[5]
	var b: Array = house.poly[4]
	var axis := Vector3(float(b[0])-a[0],0.,float(a[1])-b[1]).normalized()
	position = Vector3(a[0],21.73,-float(a[1]))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	# 기초 앞뒤를 감싸고, 낮은 쪽 끝은 흙 비탈과 만나는 모서리까지 묻는다.
	piece(Vector3(5.47,-1.38,1.412),Vector3(9.89,2.44,.121),MASONRY)
	piece(Vector3(10.39,-1.38,.69),Vector3(.132,2.44,1.542),MASONRY)
	piece(Vector3(5.47,-.101,1.399),Vector3(9.91,.154,.179),"a19b8e")
	piece(Vector3(10.37,-.101,.653),Vector3(.191,.154,1.50),"a19b8e")
	for i in 65:
		piece(Vector3(.61+i*.15,-.011,.707),Vector3(.147,.039,1.413),WOOD if i%7 else RIM)
	guard(Vector3(START,0,EDGE),Vector3(END,0,EDGE),8)
	guard(Vector3(END,0,EDGE),Vector3(END,0,.106),1)
	front()
	var bank := garden()
	finish_parts()
	return bank

func guard(a: Vector3,b: Vector3,count: int) -> void:
	for i in range(count+1):
		var p := a.lerp(b,float(i)/count)
		if i>0 or a.x==START:
			piece(p+Vector3.UP*.465,Vector3(.056,.941,.056),TEAL)
			piece(p+Vector3.UP*.029,Vector3(.124,.058,.122),FRAME)
		if i==count:
			break
		var q := a.lerp(b,float(i+1)/count)
		for j in range(1,10):
			piece(p.lerp(q,j*.1)+Vector3.UP*.469,Vector3(.018,.724,.018),TEAL)
	for h: float in [.114,.819]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.034,.036,TEAL)
	span(a+Vector3.UP*.943,b+Vector3.UP*.943,.091,.057,RIM)

func front() -> void:
	# 원래 통유리의 세로살 두 칸 사이에 놋쇠 손잡이가 달린 유리문을 낸다.
	var x := 2.961
	piece(Vector3(x,1.037,.073),Vector3(1.864,2.058,.062),FRAME)
	for side: int in [-1,1]:
		var u := x+side*.444
		piece(Vector3(u,1.014,.115),Vector3(.861,1.963,.048),WOOD)
		piece(Vector3(u,1.207,.143),Vector3(.747,1.45,.026),GLASS)
		for j in 5:
			piece(Vector3(u+(j-2)*.151,.247,.147),Vector3(.146,.324,.019),RIM)
		piece(Vector3(u,1.579,.173),Vector3(.781,.029,.029),WOOD)
		for h: float in [.848,1.168]:
			piece(Vector3(u-side*.373,h,.19),Vector3(.024,.029,.117),"b89154")
		piece(Vector3(u-side*.373,1.009,.241),Vector3(.029,.346,.03),"b89154")
	piece(Vector3(x,.026,.139),Vector3(1.885,.046,.205),FRAME)
	# 미닫이 옆 오늘의 메뉴와 입구 쪽 작은 잔 그림.
	piece(Vector3(1.588,1.339,.087),Vector3(.499,.701,.051),WOOD)
	piece(Vector3(1.588,1.339,.116),Vector3(.446,.648,.015),TEAL)
	letter("珈 琲\n\nレモン水\nトースト",Vector3(1.588,1.326,.127),.079,PAPER)
	var pipes := {}
	tube(pipes,Vector3(6.95,1.363,.082),.235,.017,TEAL,0.,PI/2)
	tube(pipes,Vector3(7.065,1.354,.098),.046,.014,PAPER,0.,PI/2)
	tube(pipes,Vector3(7.065,1.354,.107),.025,.014,TEAL,0.,PI/2)
	piece(Vector3(6.95,1.343,.121),Vector3(.208,.109,.017),PAPER)
	piece(Vector3(6.95,1.269,.121),Vector3(.269,.018,.017),PAPER)
	for j in 3:
		piece(Vector3(6.903+.047*j,1.449,.121),Vector3(.009,.053,.015),PAPER,Basis(Vector3.BACK,-.27))
	finish_tubes(pipes,24)
	# 차양 앞면과 양방향 돌출 간판.
	piece(Vector3(5.17,2.267,.884),Vector3(9.887,.249,.055),TEAL)
	piece(Vector3(5.17,2.164,.915),Vector3(9.89,.013,.009),PAPER)
	letter("喫 茶　潮 風",Vector3(x,2.282,.919),.161,PAPER)
	piece(Vector3(9.807,2.921,.63),Vector3(.065,.058,1.299),FRAME)
	piece(Vector3(9.807,2.581,1.064),Vector3(.103,.672,.401),WOOD)
	for side: int in [-1,1]:
		piece(Vector3(9.807+side*.056,2.581,1.064),Vector3(.016,.621,.353),PAPER)
		letter("潮\n風",Vector3(9.807+side*.069,2.581,1.064),.208,TEAL,side*PI/2)

func garden() -> Array:
	# 화분을 난간 밖에 걸고, 담쟁이가 갓돌에서 석축을 따라 내려오게 한다.
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.leaves.rng.seed = 2380
	var herbs := HareBorder.new().build(false,false)
	var blooms := HareBorder.new().build(true,false)
	for x: float in BOXES:
		for s: float in [-.418,.418]:
			piece(Vector3(x+s,.236,1.51),Vector3(.03,.446,.039),FRAME)
			piece(Vector3(x+s,.013,1.461),Vector3(.053,.034,.263),FRAME)
			piece(Vector3(x+s,.447,1.46),Vector3(.03,.034,.244),FRAME)
		vines.trough(x,1.538,1.026,herbs if x>8. else blooms)
		vines.spill(x,1.545,0.,8,.718+.44*sin(x))
	vines.finish_bank()
	# 석축 위 굴곡이 심해서 각 뿌리의 높이를 지형 삼각형에서 따로 쟀다.
	# x와 z는 가게 기준, y는 해발 높이.
	const ROOTS := [
		Vector3(10.71,21.300,0.92),Vector3(11.16,20.973,1.08),Vector3(11.61,21.084,0.94),
		Vector3(12.07,21.056,1.01),Vector3(12.52,20.931,1.23),Vector3(12.97,20.961,1.14),
		Vector3(13.42,20.964,1.11),Vector3(13.87,20.687,1.35),Vector3(14.33,20.643,1.34),
		Vector3(14.78,20.644,1.23),Vector3(15.23,20.364,1.44),Vector3(15.68,20.200,1.54),
		Vector3(16.13,20.303,1.39),Vector3(16.59,20.179,1.52),Vector3(17.04,20.000,1.71),
		Vector3(17.49,20.104,1.58),Vector3(17.94,20.089,1.61),Vector3(18.39,19.843,1.84),
		Vector3(18.85,19.892,1.78),Vector3(19.30,19.934,1.71),Vector3(19.60,20.268,1.43),
		Vector3(20.20,20.631,1.23),Vector3(20.86,20.288,1.70),Vector3(21.35,20.290,2.18),
		Vector3(21.90,20.762,2.20),Vector3(22.38,20.979,2.40),Vector3(22.82,21.344,2.91),
		Vector3(23.38,21.410,2.86),Vector3(23.99,21.436,3.22),Vector3(24.34,21.384,3.01),
		Vector3(24.82,21.263,3.48),Vector3(25.13,21.064,3.61),Vector3(25.63,20.593,3.67),
		Vector3(26.03,20.201,4.02)]
	var bank := []
	for j in ROOTS.size():
		var site := to_global(ROOTS[j]-Vector3.UP*(position.y+.13))
		bank.append(["ajisai" if j%5 in [0,1] else "shrub",site.x,site.y,site.z,.58+.128*sin(j*1.32),j*1.95])
	return bank

func blocked(at: Vector2) -> bool:
	var p := to_local(Vector3(at.x,position.y,at.y))
	var d := Vector2(p.x,p.z)
	if p.z>EDGE:
		for x: float in BOXES:
			var nearest := Vector2(clampf(p.x,x-.513,x+.513),1.687)
			if d.distance_squared_to(nearest)<.224*.224:
				return true
	var corner := Vector2(END,EDGE)
	return d.distance_squared_to(d.clamp(Vector2(START,EDGE),corner))<.285*.285 or \
			d.distance_squared_to(d.clamp(Vector2(END,.106),corner))<.285*.285
