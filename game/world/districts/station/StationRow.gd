extends "res://world/buildings/Shop.gd"
## 역 북쪽 골목. 기존 차양과 문턱을 기준으로 집마다 장식 깊이를 제한한다.
const WALNUT := "53372b"
const CEDAR := "946444"
const NAVY := "304754"
const CREAM := "f1dcb2"
const VERMILION := "b63e2b"
const HOUSES := {"B2315":1,"B2320":2,"B2321":2,"B2322":1,"B2324":1,"B2400":3,"B2401":3,"B2403":3,
		"B2406":1,"B2410":1,"B2411":3}
const DYES := ["934539","b38a48","466e66","506d8d","73566b","233955"]
var rounds := {}

func part_material(tint: String) -> Material:
	if tint in DYES:
		var fabric := ShaderMaterial.new()
		fabric.shader = preload("res://shaders/DyedFabric.gdshader")
		fabric.set_shader_parameter("dye",Color(tint))
		return fabric
	if tint in [WALNUT,CEDAR]:
		return joinery(tint)
	return super.part_material(tint)

func build(house: Dictionary,wood: Texture2D,edges: PackedVector2Array) -> void:
	var index: int = HOUSES[house.id]
	var a: Array = house.poly[index]
	var b: Array = house.poly[index-1]
	name = "StationRow"+str(house.id)
	position = Vector3(a[0],house.z+.45,-a[1])
	var right := position.direction_to(Vector3(b[0],position.y,-b[1]))
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	timber = wood
	load_type()
	match house.id:
		"B2320","B2321":
			var cases := preload("res://world/districts/station/StationCases.gd").new()
			add_child(cases)
			cases.fit(house.id=="B2321",timber,typeface,edges)
		"B2315","B2322":
			home(house.id=="B2315",edges)
		"B2403":
			var toys := preload("res://world/districts/station/PaperToys.gd").new()
			add_child(toys)
			toys.fit(timber,typeface,edges)
		"B2406","B2410","B2411":
			var street := preload("res://world/districts/station/StudioStreet.gd").new()
			add_child(street)
			street.fit(house.id,timber,typeface,edges)
		"B2324": shutter()
		"B2400": paper_lights()
		"B2401":
			cloth()
			for x: float in [.29,4.38]:
				var p := to_global(Vector3(x,0,.39))
				edges.append(Vector2(p.x,p.z))
	finish_parts()
	finish_tubes(rounds,20)
	for child in get_children():
		if child is GeometryInstance3D and not child is Label3D:
			child.visibility_range_end = 67.

func shutter() -> void:
	var painting := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(3.94,1.96)
	painting.mesh = panel
	painting.position = Vector3(2.18,1.035,.061)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ShutterSea.gdshader")
	painting.material_override = mat
	add_child(painting)
	piece(Vector3(2.46,3.06,.086),Vector3(4.32,.72,.15),"456469")
	for y: float in [2.76,3.36]:
		piece(Vector3(2.46,y,.17),Vector3(4.22,.016,.012),CREAM)
	letter("汐 見 船 具 店",Vector3(2.46,3.06,.176),.39,CREAM)
	piece(Vector3(4.72,1.34,.132),Vector3(.34,.145,.02),NAVY)
	letter("定休日",Vector3(4.72,1.34,.146),.079,PAPER,0.,14.)

func paper_lights() -> void:
	# 두 환기창 사이에 걸어 낮은 눈높이에서도 처마가 간판을 가리지 않는다.
	piece(Vector3(3.02,3.53,.106),Vector3(1.79,.63,.176),WALNUT)
	piece(Vector3(3.02,3.53,.203),Vector3(1.72,.54,.027),CEDAR)
	letter("小波提灯店",Vector3(2.91,3.53,.226),.267,CREAM)
	piece(Vector3(3.74,3.53,.226),Vector3(.19,.21,.018),VERMILION)
	letter("灯",Vector3(3.74,3.53,.241),.136,PAPER,0.,26.)
	# 셋째 단 앞의 옹벽 갓이 비치던 부분을 덮는 계단 코.
	for j in 4:
		var depth := .3*(j+1)+(.048 if j==2 else 0.)
		piece(Vector3(3.024,.004-.1794*j,depth-.018),Vector3(5.96,.024,.115),"ada294")
	piece(Vector3(3.024,-.448,.929),Vector3(5.96,.18,.057),"ad9982")
	# 1층 나무 벽에서 돌출된 선반과 처마 밑 등걸이.
	piece(Vector3(3.02,2.13,.44),Vector3(5.88,.13,.91),WALNUT)
	piece(Vector3(3.02,2.21,.46),Vector3(6.03,.06,.996),"536461",Basis(Vector3.RIGHT,.06))
	piece(Vector3(3.02,2.094,.892),Vector3(6.,.165,.084),CEDAR)
	for x: float in [.23,3.67,5.84]:
		span(Vector3(x,1.61,.04),Vector3(x,2.11,.79),.06,.068,WALNUT)
		piece(Vector3(x,1.82,.066),Vector3(.095,.53,.116),CEDAR)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item: Array in [[.68,1.40,.225,.61,0],[1.26,1.55,.20,.42,1],[1.91,1.30,.29,.82,2],
			[2.56,1.55,.196,.42,1],[3.13,1.38,.223,.61,0],[5.39,1.43,.24,.72,1]]:
		lantern(surface,Vector3(item[0],item[1],.525),item[2],item[3],item[4])
	var lights := MeshInstance3D.new()
	lights.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PaperLight.gdshader")
	lights.material_override = mat
	add_child(lights)
	for x: float in [3.78,4.57,5.33]:
		piece(Vector3(x,1.01,.126),Vector3(.061,1.99,.055),CEDAR)
	for j in 3:
		var x := 3.995+.417*j
		piece(Vector3(x,1.699,.23),Vector3(.399,.672,.024),NAVY)
		letter(["提","灯","屋"][j],Vector3(x,1.699,.251),.217,PAPER,0.,28.)
	piece(Vector3(4.41,2.03,.225),Vector3(1.43,.042,.062),CEDAR)
	piece(Vector3(4.46,.94,.18),Vector3(.026,.27,.093),"ba9761")

func lantern(s: SurfaceTool,at: Vector3,r: float,h: float,style: int) -> void:
	var top := at.y+h*.5
	tube(rounds,Vector3(at.x,(top+2.09)*.5,at.z),.008,2.09-top,INK)
	for sign_y: float in [-1.,1.]:
		tube(rounds,at+Vector3.UP*sign_y*h*.5,r*.45,.047,INK)
		tube(rounds,at+Vector3.UP*sign_y*(h*.5+.016),r*.47,.012,"352e2b")
	# 무늬 번호는 정점 색에 담는다.
	for j in 16:
		for i in 24:
			for corner: int in [0,2,1,1,2,3]:
				var t := (j+(corner>>1))/16.
				var angle := TAU*(i+(corner%2))/24.
				var out := Vector3(sin(angle),0,cos(angle))
				var profile := 1.-.59*pow(absf(2.*t-1.),3.)
				var slope := 3.54*r/h*(2.*t-1.)*absf(2.*t-1.)
				s.set_normal((out+Vector3.UP*slope).normalized())
				s.set_color(Color(style*.5,h,0.))
				s.set_uv(Vector2((i+(corner%2))/24.,t))
				s.add_vertex(at+out*r*profile+Vector3.UP*(t-.5)*h)

func cloth() -> void:
	# 2층 창을 가리지 않게 차양 끝에 상호를 쓰고, 길 쪽 진열창은 낮게 둔다.
	piece(Vector3(2.335,2.334,.876),Vector3(4.17,.277,.038),NAVY)
	letter("朝 凪 染 物 店",Vector3(2.335,2.334,.907),.194,PAPER)
	for x: float in [.32,2.33,4.35]:
		piece(Vector3(x,1.07,.141),Vector3(.056,2.14,.083),WALNUT)
	for y: float in [.06,.94,1.99]:
		piece(Vector3(2.335,y,.17),Vector3(4.08,.065,.18),CEDAR)
	for x: float in [.32,2.33,4.35]:
		piece(Vector3(x,.49,.254),Vector3(.054,.91,.251),WALNUT)
	for y: float in [.06,.94]:
		piece(Vector3(2.335,y,.293),Vector3(4.10,.068,.195),CEDAR)
	piece(Vector3(2.335,.16,.367),Vector3(4.07,.145,.027),WALNUT)
	for j in 2:
		var center := 1.32+j*2.02
		piece(Vector3(center,.498,.129),Vector3(1.96,.831,.04),INK)
		for i in 8:
			var base := Vector3(center+(i-3.5)*.225,.09,.24)
			var h := .58+.07*((i+3*j)%4)
			tube(rounds,base+Vector3.UP*h*.5,.096,h,DYES[(i+j*2)%6])
			tube(rounds,base+Vector3.UP*(h+.002),.047,.007,"806650")
			tube(rounds,base+Vector3.UP*(h+.007),.029,.005,INK)
			for y: float in [.14,.17,h-.056]:
				tube(rounds,base+Vector3.UP*y,.098,.014,PAPER)
			if i%3==0:
				tube(rounds,base+Vector3.UP*.335,.098,.105,PAPER)
		for i in 3:
			var x := center+(i-1)*.515
			var h := .68 if i==1 else .52
			piece(Vector3(x,1.96-h*.5,.157),Vector3(.47,h,.028),DYES[(i+3*j)%6])
			for n in 3:
				piece(Vector3(x,2.-h+.025*n,.176),Vector3(.47,.009,.014),CREAM)

func home(west: bool,edges: PackedVector2Array) -> void:
	var x := 5.022 if west else 3.365
	var depth := .47 if west else .344
	for u: float in [x-1.06,x+1.06]:
		var foot := to_global(Vector3(u,0,depth))
		edges.append(Vector2(foot.x,foot.z))
	var pots := HareBorder.new().build(true)
	for i in (4 if west else 3):
		var pot := MeshInstance3D.new()
		pot.mesh = pots
		pot.position = Vector3(x+(i-(1.5 if west else 1.))*.51,-.45,depth*.53)
		pot.scale = Vector3.ONE*((.73 if west else .56)+.078*cos(i*3.44))
		pot.rotation.y = i*2.17
		add_child(pot)
	if west:
		# 수국 옆 작은 욕실 창의 빗물받이와 거실 창 아래의 창살.
		for cx: float in [1.675,x]:
			var w := 1.134 if cx<2. else 2.048
			var h := 2.066 if cx<2. else 2.14
			piece(Vector3(cx,h,.242),Vector3(w,.052,.521),NAVY,Basis(Vector3.RIGHT,.136))
			for side: float in [-.42,.42]:
				var a := Vector3(cx+side*w,h-.305,.043)
				span(a,a+Vector3(0,.238,.39),.032,.028,WALNUT)
		for y: float in [.79,1.29]:
			piece(Vector3(x,y,.242),Vector3(1.914,.039,.043),NAVY)
			for side: float in [-.902,.902]:
				piece(Vector3(x+side,y,.119),Vector3(.04,.037,.26),NAVY)
		for j in 14:
			piece(Vector3(x-.826+j*.127,1.042,.24),Vector3(.024,.51,.024),CEDAR)
		var laundry := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
		add_child(laundry)
		laundry.position = Vector3(3.311,2.758,.054)
		laundry.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		laundry.towel(1.028,.516,.891,Color("f5dec1"),Color("7c8782"))
		laundry.towel(1.631,.447,.748,Color("8faea9"),Color("e1e5d5"))
		laundry.towel(2.297,.624,.978,Color("e7e3ce"),Color("bb7659"))
		laundry.finish_cloth()
		laundry.finish_parts()
		tube(rounds,Vector3(x,4.852,.579),.019,2.741,"96948b",PI*.5)
		for side: float in [-1.116,1.116]:
			var p := Vector3(x+side,4.813,.022)
			span(p,p+Vector3.BACK*.621,.038,.052,NAVY)
			span(p-Vector3.UP*.346,p+Vector3.BACK*.469,.031,.032,NAVY)
	else:
		for i in 19:
			piece(Vector3(x,2.095-i*.031,.191+i*.002),Vector3(1.843,.027,.019),CEDAR if i%3 else "b9976b")
		for offset: float in [-.801,-.371,.371,.801]:
			span(Vector3(x+offset,2.112,.199),Vector3(x+offset,1.519,.237),.014,.012,WALNUT)
		for side: float in [-.782,.782]:
			piece(Vector3(x+side,2.114,.099),Vector3(.038,.036,.232),NAVY)
		piece(Vector3(x,1.51,.231),Vector3(1.89,.042,.046),WALNUT)
