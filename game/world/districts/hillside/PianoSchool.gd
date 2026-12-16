extends "res://world/buildings/Shop.gd"
## 첫 굽이의 B2291. 현관은 서향이고 아랫길 가게의 차양 바로 위가 남쪽 창이다.
const WOOD := "82533b"
const MINT := "466862"
const BRASS := "b78c4f"
const GLASS := "506573"

func part_material(tint: String) -> Material:
	if tint==WOOD and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(boards: Texture2D) -> void:
	timber = boards
	load_type()
	position = Vector3(-2.13,6.03,-42.85)
	rotation.y = -atan2(.22,2.83)-PI*.5
	# 물매를 둔 얕은 현관 지붕과 양쪽 까치발.
	var slope := Basis(Vector3.RIGHT,.118)
	piece(Vector3(-1.13,2.39,.35),Vector3(2.16,.085,.87),WOOD,slope)
	piece(Vector3(-1.13,2.45,.36),Vector3(2.24,.039,.912),MINT,slope)
	piece(Vector3(-1.13,2.353,.806),Vector3(2.24,.112,.04),MINT)
	for x: float in [-2.,-.26]:
		piece(Vector3(x,2.29,.352),Vector3(.063,.08,.736),WOOD)
		span(Vector3(x,1.92,0),Vector3(x,2.28,.527),.048,.051,WOOD)
	# 현관 우편함 위의 작은 유백등.
	var light := Vector3(-1.886,1.814,.178)
	var tubes := {}
	piece(light+Vector3(0,.137,-.103),Vector3(.036,.038,.226),BRASS)
	tube(tubes,light+Vector3.UP*.091,.053,.097,BRASS)
	tube(tubes,light+Vector3.UP*.056,.119,.023,MINT)
	tube(tubes,light,.075,.118,PAPER)
	tube(tubes,light-Vector3.UP*.062,.079,.015,BRASS)
	finish_tubes(tubes)
	# 현관 지붕 위 건반 표찰.
	var center := Vector3(-1.14,2.708,.072)
	piece(center,Vector3(1.54,.42,.16),WOOD)
	piece(center+Vector3(0,0,.084),Vector3(1.48,.36,.018),MINT)
	letter("夕凪 練習室",center+Vector3(.21,.005,.098),.156,PAPER)
	for i in 7:
		var key := center+Vector3(-.61+.051*i,0,.103)
		piece(key,Vector3(.048,.191,.015),PAPER)
		if i in [0,1,3,4,5]:
			piece(key+Vector3(.025,.038,.012),Vector3(.029,.12,.018),INK)
	for x: float in [-.702,.702]:
		piece(center+Vector3(x,0,.098),Vector3(.016,.016,.012),BRASS)
	# 아래에서 올려다 보이는 남쪽 미닫이 창. 얇은 속커튼을 두 짝 사이로 조금 연다.
	for i in 2:
		var mid := Vector3(.046,1.532,-1.23-1.81*i)
		piece(mid,Vector3(.129,1.335,1.7),WOOD)
		for side: float in [-1.,1.]:
			var pane := mid+Vector3(.069,0,side*.405)
			piece(pane,Vector3(.022,1.216,.771),GLASS)
			for j in 6:
				piece(pane+Vector3(.013,.02,side*(.324-.092*j)),Vector3(.012,1.17,.092),"a8afaa" if j%2 else "c4c2b4")
			piece(pane+Vector3(.03,.25,0),Vector3(.031,.03,.793),INK)
		piece(mid+Vector3(.072,-.675,0),Vector3(.24,.061,1.782),MINT)
		piece(mid+Vector3(.082,.704,0),Vector3(.352,.062,1.824),MINT,Basis(Vector3.BACK,-.102))
	# 난간 안쪽 화분대는 아래 가게의 차양과 현관참 사이의 높이차를 가린다.
	var planter := Vector3(1.12,0,.78)
	for x: float in [-.17,.17]:
		piece(planter+Vector3(x,.19,0),Vector3(.044,.38,.944),WOOD)
	piece(planter+Vector3(0,.195,0),Vector3(.319,.33,.902),INK)
	for z: float in [-.45,.45]:
		for j in 3:
			piece(planter+Vector3(0,.079+j*.12,z),Vector3(.36,.11,.025),WOOD)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true,false)
	for i in 4:
		var plant := MeshInstance3D.new()
		plant.mesh = flowers
		plant.position = planter+Vector3(.042*sin(i*3.8),.354,.32-i*.213)
		plant.rotation.y = i*2.37
		plant.scale = Vector3.ONE*(.87+.19*sin(i*4.6))
		add_child(plant)
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	add_child(ivy)
	ivy.rotation.y = PI*.5
	ivy.position = planter+Vector3(.28,.765,0)
	ivy.leaves.rng.seed = 2291
	ivy.trailing(0,0,.84,1.17)
	ivy.finish_vines()
	ivy.finish_parts()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 55.
		child.visibility_range_end_margin = 5.
