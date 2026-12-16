extends "res://world/buildings/Shop.gd"
## B2256 아래층 다섯 칸. 서쪽 집 모서리에서 삼거리로 갈수록 +X, 돌담 난간은 +Z.
const ORIGIN := Vector3(7.06,32.17,-121.14)
const AXIS := Vector3(18.39,0,13.32)
const IRON := "485452"
const WOOD := "8c6643"
const DARK := "594032"
const VERMILION := "ac4534"
const BLUE := "344f63"
var tubes := {}

static func blocked(at: Vector2,feet: float) -> bool:
	if absf(feet-ORIGIN.y)>.95:
		return false
	var delta := at-Vector2(ORIGIN.x,ORIGIN.z)
	var axis := Vector2(AXIS.x,AXIS.z).normalized()
	var x := delta.dot(axis)
	var depth := delta.dot(Vector2(-axis.y,axis.x))
	if x<-.1 or x>22.71 or depth<0. or depth>.736:
		return false
	if x>11.91 and x<12.59:
		return true
	if x<13.63 and fposmod(x+.19,4.542)<3.41:
		return true
	return depth<.457

func part_material(tint: String) -> Material:
	if timber and tint in [WOOD,DARK]:
		return joinery(tint)
	return super.part_material(tint)

func build(boards: Texture2D) -> void:
	timber = boards
	var along := AXIS.normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),ORIGIN)
	load_type()
	shutter(15.445,false)
	shutter(19.986,true)
	for i in range(3):
		timber_shop(i)
	fan_rack()
	tea_tins()
	noodles()
	retaining_wall()
	finish_tubes(tubes,24)
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 55.
		child.visibility_range_end_margin = 5.

func shutter(x: float,soda: bool) -> void:
	var node := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.231,2.204)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/SlopeShutter.gdshader")
	mat.set_shader_parameter("soda",soda)
	sheet.material = mat
	node.mesh = sheet
	node.position = Vector3(x,1.165,.078)
	add_child(node)
	var nameplate := "坂の上サイダー" if soda else "こよみ文具店"
	letter(nameplate,Vector3(x,1.885,.086),.267,PAPER if soda else BLUE)
	for side: float in [-1,1]:
		piece(Vector3(x+side*1.64,1.16,.079),Vector3(.066,2.27,.069),IRON)
		piece(Vector3(x+side*1.341,.166,.091),Vector3(.186,.046,.033),IRON)
		piece(Vector3(x+side*1.341,.169,.11),Vector3(.128,.019,.007),INK)
		span(Vector3(x+side*1.58,2.69,.084),Vector3(x+side*1.58,2.404,.899),.032,.044,IRON)
	piece(Vector3(x,.056,.08),Vector3(3.248,.069,.071),IRON)
	piece(Vector3(x,.146,.099),Vector3(.138,.152,.04),"99978b")
	tube(tubes,Vector3(x,.17,.125),.024,.012,INK,0,PI*.5)
	piece(Vector3(x+.451,2.363,.953),Vector3(4.51,.18,.036),VERMILION if soda else BLUE)
	piece(Vector3(x+.451,2.295,.975),Vector3(4.51,.012,.011),PAPER)
	letter(nameplate,Vector3(x+.451,2.388,.977),.106,PAPER)

func timber_shop(i: int) -> void:
	var x := 4.542*i
	var door: float = [3.77,8.225,12.88][i]
	var width: float = [.92,1.097,.88][i]
	var title: String = ["手しごと　涼風堂","お茶の　葉音","坂のそば処　夕凪"][i]
	var ink: String = [BLUE,"466451",VERMILION][i]
	# 기존 세로살 안쪽에 골유리를 넣고 낮은 창턱과 위아래 가로살을 잇는다.
	var pane := MeshInstance3D.new()
	var glass := QuadMesh.new()
	glass.size = Vector2(2.72,1.525)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/BathGlass.gdshader")
	glass.material = mat
	pane.mesh = glass
	pane.position = Vector3(x+1.626,1.214,.124)
	add_child(pane)
	for h: float in [.46,1.953]:
		piece(Vector3(x+1.626,h,.311),Vector3(2.81,.052,.058),WOOD)
	for j in range(3):
		var px := x+.19+j*1.416
		piece(Vector3(px,1.203,.312),Vector3(.057,1.64,.057),DARK)
	piece(Vector3(x+1.612,2.19,.19),Vector3(1.988,.33,.096),DARK)
	piece(Vector3(x+1.612,2.19,.246),Vector3(1.919,.279,.023),ink)
	letter(title,Vector3(x+1.612,2.19,.263),.171,PAPER)
	for dx: float in [-.84,.84]:
		span(Vector3(x+1.612+dx,2.315,.179),Vector3(x+1.612+dx,2.434,.197),.021,.023,IRON)
	# 처마 아래 짧은 천. 양 옆 걸쇠 사이에 대나무 봉을 끼운다.
	tube(tubes,Vector3(door,2.035,.184),.019,width+.131,WOOD,PI/2)
	for side: float in [-1.,1.]:
		piece(Vector3(door+side*width*.511,2.016,.102),Vector3(.026,.035,.212),IRON)
	var count := 3 if i==2 else 4
	for j in range(count):
		var fabric := QuadMesh.new()
		fabric.size = Vector2(width/count-.006,.693)
		fabric.subdivide_width = 8
		fabric.subdivide_depth = 10
		var dye := ShaderMaterial.new()
		dye.shader = preload("res://shaders/DyedCloth.gdshader")
		dye.set_shader_parameter("panel",float(j))
		dye.set_shader_parameter("sweets",i==2)
		dye.set_shader_parameter("tea",i==1)
		fabric.material = dye
		var strip := MeshInstance3D.new()
		strip.mesh = fabric
		strip.position = Vector3(door+width*((j+.5)/count-.5),1.681,.19)
		strip.extra_cull_margin = .16
		add_child(strip)
	# 문 왼쪽의 작은 영업패
	# 처마 기둥과 문설주. 기존 푸른 천이 바람에 걷힌 새 천 아래로 비치지 않게 한다.
	piece(Vector3(x+.021,1.202,.088),Vector3(.147,2.33,.127),DARK)
	piece(Vector3(door,1.013,.106),Vector3(width+.042,1.943,.022),DARK)
	for slat in range(9):
		piece(Vector3(door+width*(slat-4)/9.,.756,.124),Vector3(.028,1.316,.02),WOOD)
	piece(Vector3(door-width*.364,.914,.151),Vector3(.037,.273,.051),INK)
	piece(Vector3(door,.051,.106),Vector3(width+.094,.092,.218),IRON)
	var plate := Vector3(door-width*.5-.121,1.09,.114)
	piece(plate,Vector3(.156,.397,.059),WOOD)
	letter("準\n備\n中" if i==2 else "営\n業\n中",plate+Vector3.BACK*.033,.084,PAPER)

func shelf(x: float,h: float,w: float) -> void:
	piece(Vector3(x,h,.411),Vector3(w,.035,.222),WOOD)
	for sign_x: float in [-1.,1.]:
		var px := x+sign_x*(w*.5-.087)
		span(Vector3(px,h-.19,.318),Vector3(px,h-.018,.492),.025,.026,IRON)
		piece(Vector3(px,h-.101,.32),Vector3(.033,.22,.045),IRON)

func fan_rack() -> void:
	# 둥근 부채에 대나무 살과 물결, 저녁 해를 그린다.
	for row in range(2):
		var y := .77+row*.581
		piece(Vector3(1.597,y-.153,.368),Vector3(2.31,.048,.108),WOOD)
		for j in range(5):
			var center := Vector3(.691+j*.45,y+.094,.443)
			var tilt := Basis(Vector3.BACK,.114*sin(2.1*j+row))
			var dye: String = [PAPER,"b4d5c9","e8bb84",BLUE][(j+row*2)%4]
			piece(center+tilt*Vector3(0,-.185,-.018),Vector3(.027,.301,.016),WOOD,tilt)
			tube(tubes,center,.177,.012,dye,0.,PI*.5)
			for rib in range(-6,7):
				var angle := rib*.109
				var end := Vector3(sin(2.*angle),cos(2.*angle),0)*.174
				var start := center+tilt*Vector3(0,-.18,.008)
				var tip := center+tilt*end+Vector3.BACK*.008
				var slant := atan2(start.x-tip.x,tip.y-start.y)
				piece((start+tip)*.5,Vector3(.002,start.distance_to(tip),.002),"c99c62",Basis(Vector3.BACK,slant))
			tube(tubes,center+tilt*Vector3(.038,.041,.012),.051,.004,PAPER if dye==BLUE else VERMILION,0.,PI*.5)
			for k in range(3):
				piece(center+tilt*Vector3(.014*sin(j+k),-.019-k*.019,.013),Vector3(.235-.041*k,.008,.005),PAPER if dye==BLUE else BLUE,tilt)

func tea_tins() -> void:
	for row in range(2):
		var h := .688+row*.452
		shelf(6.108,h,2.34)
		for j in range(8):
			var x := 5.152+j*.273
			var color: String = ["466451",VERMILION,BLUE,"ac884e"][(j/2+row)%4]
			var at := Vector3(x,h+.166,.407)
			tube(tubes,at,.097,.292,color)
			tube(tubes,at+Vector3.UP*.139,.101,.036,"c2a474")
			tube(tubes,at-Vector3.UP*.14,.098,.014,DARK)
			var tag := at+Vector3.BACK*.096
			piece(tag,Vector3(.073,.167,.006),PAPER)
			letter(["新\n茶","煎\n茶","抹\n茶","番\n茶"][(j/2+row)%4],tag+Vector3.BACK*.005,.052,INK)

func noodles() -> void:
	# 메뉴판 양옆에 나무 못을 박고 작은 종이등을 매단다.
	for y: float in [.953,1.639]:
		piece(Vector3(10.722,y,.327),Vector3(1.258,.047,.046),DARK)
	for j in range(5):
		var x := 10.22+j*.254
		piece(Vector3(x,1.296,.36),Vector3(.218,.84,.041),WOOD)
		piece(Vector3(x,1.296,.384),Vector3(.202,.814,.011),"ebd2a1")
		tube(tubes,Vector3(x,1.639,.394),.012,.009,DARK,0.,PI*.5)
		letter(["冷\nや\nし","と\nろ\nろ","月\n見","か\nけ","ざ\nる"][j],Vector3(x,1.372,.393),.116,INK)
		letter(["八〇〇","八〇〇","七〇〇","六〇〇","六〇〇"][j],Vector3(x,1.019,.393),.05,VERMILION)
	var at := Vector3(12.291,1.683,.348)
	piece(at+Vector3.UP*.481,Vector3(.019,.494,.019),IRON)
	span(at+Vector3.UP*.704,at+Vector3(0,.704,.381),.037,.039,IRON)
	for i in range(-9,10):
		var r := .143*sqrt(1.-pow(i/10.6,4))
		tube(tubes,at+Vector3.UP*(i*.026),r,.026,VERMILION)
		tube(tubes,at+Vector3.UP*(i*.026+.012),r+.001,.002,DARK)
	for side: float in [-1.,1.]:
		tube(tubes,at+Vector3.UP*(side*.254),.112,.041,INK)
	letter("そ\nば",at+Vector3.BACK*.147,.138,PAPER)

func retaining_wall() -> void:
	# shop_walk.pads의 바깥 돌면은 깊이 2.10 m. 관 끝과 표지는 차도 밖 갓길 안에 둔다.
	var vines := preload("res://world/nature/BankPlants.gd").new()
	add_child(vines)
	vines.leaves.rng.seed = 22561
	for patch: Vector3 in [Vector3(3.18,.84,.92),Vector3(6.21,1.06,1.85),
			Vector3(7.24,.91,1.21),Vector3(13.97,.92,.79),Vector3(17.76,1.05,1.95),
			Vector3(18.81,.977,1.26)]:
		var x := patch.x
		var width := patch.y
		# 난간 하부 콘크리트 턱에 걸친 긴 화분과 받침쇠.
		for side: float in [-1.,1.]:
			var leg := x+side*width*.32
			piece(Vector3(leg,.051,2.068),Vector3(.035,.034,.245),IRON)
			piece(Vector3(leg,-.047,2.136),Vector3(.035,.225,.034),IRON)
			span(Vector3(leg,-.157,2.14),Vector3(leg,-.157,2.06),.035,.032,IRON)
		piece(Vector3(x,.158,2.086),Vector3(width-.036,.18,.193),"975f43")
		piece(Vector3(x,.239,2.086),Vector3(width,.038,.214),"bc7d55")
		piece(Vector3(x,.26,2.086),Vector3(width-.056,.01,.17),INK)
		var count := ceili(width/.092)
		for i in count:
			var t := (i+.5)/count
			var root := Vector3(x+(t-.5)*(width-.08),.29,2.186)
			var length_m := patch.z*(.49+.51*sin(PI*t))*vines.leaves.rng.randf_range(.67,1.16)
			vines.tendril(vines,root,length_m,vines.leaves.rng.randf()*TAU,true)
			vines.climb(root+Vector3(0,-.04,-.127),.12+.14*sin(t*PI),.19,i)
	vines.finish_bank()
	for i in 10:
		var x := 2.48+i*2.39
		var y := -.01-clampf(2.46+.064*(x-6.),2.46,3.16)
		tube(tubes,Vector3(x,y,2.118),.053,.071,"827d71",0.,PI*.5)
		tube(tubes,Vector3(x,y,2.155),.041,.005,"292723",0.,PI*.5)
	# 양쪽 계단에서 가게로 이어진다. 실제로 올라가는 방향으로 계단 그림을 뒤집는다.
	shop_plate(3.65,-1.51,-1.)
	shop_plate(21.64,-2.11,1.)

func shop_plate(x: float,y: float,direction: float) -> void:
	var at := Vector3(x,y,2.127)
	piece(at,Vector3(1.22,.408,.051),IRON)
	piece(at+Vector3.BACK*.028,Vector3(1.18,.373,.011),PAPER)
	for dx: float in [-.553,.553]:
		for dy: float in [-.151,.151]:
			tube(tubes,at+Vector3(dx,dy,.038),.012,.009,DARK,0.,PI*.5)
	letter("石垣小路",at+Vector3(-direction*.132,.047,.037),.15,BLUE)
	letter("そば ・ お茶 ・ 手しごと",at+Vector3(-direction*.132,-.089,.037),.06,BLUE)
	for i in 4:
		var h := .035+i*.041
		piece(at+Vector3(direction*(.249+.064*i),-.11+h*.5,.038),Vector3(.065,h,.006),VERMILION)
	var start := at+Vector3(direction*.223,.004,.039)
	var end := start+Vector3(direction*.185,.119,0.)
	span(start,end,.017,.017,VERMILION)
	span(end,end-Vector3(direction*.083,.002,0.),.017,.017,VERMILION)
	span(end,end-Vector3(direction*.027,.078,0.),.017,.017,VERMILION)
