extends "res://world/buildings/Shop.gd"
## 북쪽 역길의 두 가게. 철제 셔터는 닫은 채로 옆 창 너머에 견본을 둔다.
const INK_BLUE := "23444a"
const WOOD := "794f34"
const DARK := "4d3025"
const HONEY := "c88b4e"
const MILK := "faeac9"
const RED := "a83625"
const MINT := "468b79"
const BRASS := "bb905b"
const MELON := "52a969"
var pipes := {}

func part_material(tint: String) -> Material:
	if tint in [WOOD,DARK]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [MELON,RED,MINT]:
		mat.roughness = .19
	return mat

func fit(cafe: bool,wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	var a := 5.123 if cafe else 3.984
	var b := 9.375 if cafe else 7.095
	var x := (a+b)*.5
	var w := b-a
	var color := INK_BLUE if cafe else DARK
	for u: float in [a,b]:
		var point := to_global(Vector3(u,0,.553))
		edges.append(Vector2(point.x,point.z))
		piece(Vector3(u,1.107,.313),Vector3(.072,2.202,.544),color)
	piece(Vector3(x,1.113,.143),Vector3(w,2.199,.035),"463128" if cafe else "624b32")
	piece(Vector3(x,.167,.323),Vector3(w,.376,.529),color)
	# 진열창은 얕은 기초보다 앞으로 나와서 하중을 받는 삼각 철물을 붙인다.
	for j in 4:
		var xx := a+.154+(w-.308)*j/3.
		piece(Vector3(xx,-.048,.309),Vector3(.058,.054,.547),color)
		span(Vector3(xx,-.327,.044),Vector3(xx,-.067,.508),.057,.044,color)
	for j in range(1,8):
		piece(Vector3(a+j*w/8.,.169,.593),Vector3(.015,.314,.018),BRASS if cafe else WOOD)
	for xx: float in [a+.37,b-.37]:
		piece(Vector3(xx,2.651,.397),Vector3(.084,.067,.799),color)
	for y: float in [.355,1.68,2.124]:
		piece(Vector3(x,y,.339),Vector3(w+.062,.059,.536),color)
		piece(Vector3(x,y,.612),Vector3(w+.062,.014,.012),BRASS)
	for i in 9:
		piece(Vector3(a+w*(i+.5)/9.,1.907,.568),Vector3(.027,.413,.042),color)
	for i in 2:
		var bulb := SpotLight3D.new()
		bulb.position = Vector3(a+w*(i+.5)*.5,1.61,.518)
		bulb.rotation.x = -1.217
		bulb.spot_angle = 68.
		bulb.spot_range = 1.9
		bulb.light_color = Color("ffe3ae")
		bulb.light_energy = .24
		bulb.distance_fade_enabled = true
		bulb.distance_fade_begin = 13.
		bulb.distance_fade_length = 5.
		add_child(bulb)
	if cafe:
		tea(x)
	else:
		lunch(x)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.49,.65,.69,.112)
	glass.roughness = .13
	var plane := QuadMesh.new()
	plane.size = Vector2(w,1.759)
	var pane := MeshInstance3D.new()
	pane.mesh = plane
	pane.position = Vector3(x,1.237,.565)
	pane.material_override = glass
	add_child(pane)
	finish_tubes(pipes,20)
	finish_parts()
	for child in get_children():
		if child is GeometryInstance3D and not child is Label3D:
			child.visibility_range_end = 64.

func lunch(x: float) -> void:
	piece(Vector3(x,2.696,.798),Vector3(3.218,.473,.136),DARK)
	letter("浜 路　お 弁 当",Vector3(x,2.706,.876),.278,MILK)
	# 문 위 쪽빛 천 세 폭.
	piece(Vector3(3.14,2.073,.208),Vector3(1.143,.033,.034),WOOD)
	for side: float in [-.49,.49]:
		piece(Vector3(3.14+side,2.073,.115),Vector3(.037,.041,.229),WOOD)
	for j in 3:
		var strip := Vector3(2.822+.318*j,1.872,.211)
		piece(strip,Vector3(.308,.401,.014),INK_BLUE)
		piece(strip+Vector3(0,-.153,.009),Vector3(.305,.012,.008),MILK)
		letter("弁当屋"[j],strip+Vector3(0,.011,.011),.189,MILK,0.,23.)
	# 셔터 앞의 가느다란 목제 차림표와 바랜 영업시간.
	piece(Vector3(1.46,1.169,.105),Vector3(1.96,.757,.083),WOOD)
	piece(Vector3(1.46,1.169,.15),Vector3(1.88,.689,.022),INK_BLUE)
	letter("仕 出 し　・　折 詰",Vector3(1.46,1.293,.169),.151,PAPER)
	letter("朝六時より　売切れ次第終了",Vector3(1.46,1.039,.17),.093,"f4d49a",0.,23.)
	for u: float in [.652,2.268]:
		for h: float in [.914,1.416]:
			tube(pipes,Vector3(u,h,.166),.014,.021,DARK,0.,PI*.5)
	# 나무 도시락 위로 띠지를 돌리고 첫 줄 뒤에 한 단 더 쌓는다.
	for i in 3:
		var cx := x+(i-1)*.958
		var hue: String = [RED,INK_BLUE,MINT][i]
		for j in 2:
			var y := .413+j*.337
			piece(Vector3(cx,y,.345),Vector3(.87,.055,.376),WOOD)
			for k in 3:
				for level in (2 if (k+j+i)%3==0 else 1):
					var at := Vector3(cx+(k-1)*.271,y+.083+.112*level,.37)
					piece(at,Vector3(.254,.102,.209),HONEY)
					piece(at+Vector3.UP*.041,Vector3(.263,.028,.216),PAPER)
					piece(at,Vector3(.107,.114,.221),hue)
					piece(at+Vector3.BACK*.113,Vector3(.076,.053,.009),MILK)
					for stripe in 3:
						piece(at+Vector3(0,.014-stripe*.012,.119),Vector3(.048 if stripe==0 else .029,.005,.004),hue)
					if level==0 and (k+j+i)%3!=0:
						for tip: float in [-.031,-.018]:
							piece(at+Vector3(0,.062,tip),Vector3(.237,.009,.011),MILK)
			for side: float in [-1.,1.]:
				piece(Vector3(cx+side*.41,y-.163,.255),Vector3(.033,.297,.043),DARK)
		piece(Vector3(cx,1.326,.183),Vector3(.67,.457,.048),"d5c698")
		piece(Vector3(cx,1.491,.211),Vector3(.626,.051,.013),hue)
		letter(["穴子めし","幕の内","たこ飯"][i],Vector3(cx,1.309,.217),.117,INK,0.,16.)
		letter(["九〇〇円","七五〇円","八〇〇円"][i],Vector3(cx,1.176,.217),.065,RED,0.,9.)

func tea(x: float) -> void:
	var painting := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(3.386,1.982)
	painting.mesh = panel
	painting.position = Vector3(1.946,1.044,.068)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/SodaShutter.gdshader")
	painting.material_override = mat
	add_child(painting)
	letter("純 喫 茶",Vector3(2.592,1.164,.082),.139,RED)
	letter("み な も",Vector3(2.592,.944,.082),.193,INK_BLUE)
	piece(Vector3(x,2.717,.791),Vector3(3.837,.439,.147),INK_BLUE)
	letter("珈 琲　と　ク リ ー ム ソ ー ダ",Vector3(x,2.722,.876),.177,MILK)
	piece(Vector3(4.28,1.486,.142),Vector3(.371,.124,.02),PAPER)
	letter("準備中",Vector3(4.28,1.486,.158),.079,INK,0.,10.)
	for j in 10:
		var u := x+(j-4.5)*.411
		var fabric := MINT if j%2 else "e1c892"
		piece(Vector3(u,1.535,.469),Vector3(.409,.247,.026),fabric)
		tube(pipes,Vector3(u,1.416,.469),.204,.027,fabric,0.,PI*.5)
	for i in 5:
		var cx := x+(i-2)*.777
		var base := Vector3(cx,.387,.331)
		tube(pipes,base+Vector3.UP*.051,.213,.101,DARK)
		tube(pipes,base+Vector3.UP*.107,.22,.021,BRASS)
		if i%2==0:
			float_glass(base+Vector3.UP*.119,[MELON,"","4d93a9","","d78239"][i])
		else:
			pudding(base+Vector3.UP*.119)
		piece(base+Vector3(0,.055,.213),Vector3(.289,.088,.02),PAPER)
		letter(["メロン","プリン","ラムネ","プリン","みかん"][i],base+Vector3(0,.055,.227),.052,INK,0.,8.)

func scoop(p: Vector3,r: float,tint: String) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = 2*r
	ball.radial_segments = 16
	ball.rings = 8
	ball.material = part_material(tint)
	var fruit := MeshInstance3D.new()
	fruit.position = p
	fruit.mesh = ball
	add_child(fruit)

func float_glass(p: Vector3,tint: String) -> void:
	tube(pipes,p+Vector3.UP*.013,.09,.025,PAPER)
	tube(pipes,p+Vector3.UP*.081,.022,.143,PAPER)
	taper(p+Vector3.UP*.284,.068,.112,.299,tint)
	for i in 3:
		var a := p+Vector3(-.025+.008*i,.179,.066)
		span(a,a+Vector3(-.014,.211,.031),.003,.003,"aed2bc")
	tube(pipes,p+Vector3.UP*.434,.116,.019,MILK)
	scoop(p+Vector3(-.018,.473,0),.091,MILK)
	scoop(p+Vector3(-.075,.549,.04),.028,RED)
	span(p+Vector3(-.074,.564,.04),p+Vector3(-.049,.627,.027),.005,.005,DARK)
	span(p+Vector3(.08,.416,0),p+Vector3(.149,.616,-.025),.013,.013,RED)

func pudding(p: Vector3) -> void:
	tube(pipes,p+Vector3.UP*.018,.182,.036,MILK)
	taper(p+Vector3.UP*.127,.131,.097,.186,"e7ad4c")
	for i in 12:
		var angle := float(i)*TAU/12.
		var radial := Vector3(cos(angle),0,sin(angle))
		var axis := Basis(Vector3.UP,-angle)*Basis(Vector3.BACK,.171)
		piece(p+Vector3.UP*.127+radial*.111,Vector3(.014,.176,.027),"e7ad4c",axis)
	tube(pipes,p+Vector3.UP*.23,.098,.023,"8c411c")
	scoop(p+Vector3.UP*.265,.046,MILK)
	scoop(p+Vector3(.027,.304,.009),.024,RED)

func taper(at: Vector3,bottom: float,top: float,h: float,tint: String) -> void:
	var model := CylinderMesh.new()
	model.bottom_radius = bottom
	model.top_radius = top
	model.height = h
	model.radial_segments = 32
	model.rings = 1
	model.material = part_material(tint)
	var node := MeshInstance3D.new()
	node.mesh = model
	node.position = at
	add_child(node)
