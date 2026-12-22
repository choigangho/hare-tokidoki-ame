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
		"B2315":
			position.y = 3.115
			station_diner(edges)
			west_upper_storeys()
		"B2322":
			home(edges)
		"B2403":
			position.y = 3.43
			var toys := preload("res://world/districts/station/PaperToys.gd").new()
			add_child(toys)
			toys.fit(timber,typeface,edges)
		"B2406","B2410","B2411":
			if house.id in ["B2406","B2410"]:
				position.y = 3.47 if house.id=="B2406" else 3.54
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

func home(edges: PackedVector2Array) -> void:
	var x := 3.365
	var depth := .344
	for u: float in [x-1.06,x+1.06]:
		var foot := to_global(Vector3(u,0,depth))
		edges.append(Vector2(foot.x,foot.z))
	var pots := HareBorder.new().build(true)
	for i in 3:
		var pot := MeshInstance3D.new()
		pot.mesh = pots
		pot.position = Vector3(x+(i-1.)*.51,-.45,depth*.53)
		pot.scale = Vector3.ONE*(.56+.078*cos(i*3.44))
		pot.rotation.y = i*2.17
		add_child(pot)
	for i in 19:
		piece(Vector3(x,2.095-i*.031,.191+i*.002),Vector3(1.843,.027,.019),CEDAR if i%3 else "b9976b")
	for offset: float in [-.801,-.371,.371,.801]:
		span(Vector3(x+offset,2.112,.199),Vector3(x+offset,1.519,.237),.014,.012,WALNUT)
	for side: float in [-.782,.782]:
		piece(Vector3(x+side,2.114,.099),Vector3(.038,.036,.232),NAVY)
	piece(Vector3(x,1.51,.231),Vector3(1.89,.042,.046),WALNUT)

# N359. 기존 B2315 앞면의 작은 덮밥집. 입구와 셔터 사이에 목재 기둥을 둔다.
func station_diner(edges: PackedVector2Array) -> void:
	for x: float in [.12,6.65]:
		var foot := to_global(Vector3(x,0,1.09))
		edges.append(Vector2(foot.x,foot.z))
	# 옆 건물과 맞닿는 윗층 아래로 출입구를 뒤로 물린다.
	piece(Vector3(7.73,4.72,.04),Vector3(2.10,4.02,.48),"a17e58")
	piece(Vector3(7.73,2.74,.09),Vector3(2.09,.19,.79),WALNUT)
	piece(Vector3(7.65,1.29,-.55),Vector3(2.12,2.82,.12),"332720")
	for x: float in [6.78,8.40]:
		piece(Vector3(x,1.34,.32),Vector3(.11,2.78,.16),WALNUT)
	piece(Vector3(3.36,3.24,.09),Vector3(6.71,6.68,.38),"b18b6d")
	piece(Vector3(3.4,.028,.58),Vector3(6.62,.24,1.17),"a19682")
	for x: float in [.15,3.32,6.55]:
		piece(Vector3(x,1.56,.81),Vector3(.14,2.86,.16),WALNUT)
		piece(Vector3(x,.22,.81),Vector3(.18,.22,.19),"72665a")
	piece(Vector3(1.73,1.46,.33),Vector3(2.93,2.62,.11),"8c8378")
	for j in 44:
		piece(Vector3(1.73,.24+.056*j,.403),Vector3(2.91,.013,.017),"5d5954")
	for j in 33:
		piece(Vector3(.27+j*.091,2.48,.723),Vector3(.091,.057,.97),"86624c" if j%3 else "aa815b",Basis(Vector3.RIGHT,.4))
	piece(Vector3(1.77,.55,.81),Vector3(2.72,.105,.49),CEDAR)
	for x: float in [.53,2.97]:
		piece(Vector3(x,.345,.81),Vector3(.087,.415,.44),WALNUT)
	piece(Vector3(4.94,1.46,.32),Vector3(3.05,2.71,.08),"392820")
	for j in 17:
		piece(Vector3(3.55+j*.17,1.24,.394),Vector3(.163,2.14,.071),CEDAR if j%4 else "794432")
	for x: float in [3.48,4.68,5.76,6.32]:
		piece(Vector3(x,1.29,.46),Vector3(.095,2.27,.084),WALNUT)
	# 옛 기단보다 앞에 문지방과 하단 널판을 맞춘다.
	piece(Vector3(4.91,.177,.715),Vector3(3.12,.093,.49),WALNUT)
	for j in 14:
		if j<3 or j>7:
			piece(Vector3(3.58+.2*j,.474,.925),Vector3(.194,.54,.057),"774130" if j%3 else "653826")
	# 문짝은 중간 턱 없이 문지방까지 이어진다.
	piece(Vector3(4.58,1.28,.912),Vector3(1.12,2.18,.13),"41271e")
	piece(Vector3(4.58,1.25,.99),Vector3(.932,2.06,.06),"883f29")
	for j in 6:
		piece(Vector3(4.20+j*.152,1.25,1.024),Vector3(.007,2.05,.009),"5d3020")
	piece(Vector3(4.58,1.58,1.039),Vector3(.56,.60,.04),"4d3025")
	piece(Vector3(4.58,1.58,1.062),Vector3(.469,.506,.015),"293634")
	piece(Vector3(4.22,1.09,1.061),Vector3(.045,.21,.08),"b89553")
	for y: float in [2.39,2.86]:
		piece(Vector3(4.96,y,.54),Vector3(3.22,.18,.46),WALNUT)
	piece(Vector3(3.36,3.1,.81),Vector3(6.95,.15,1.25),WALNUT,Basis(Vector3.RIGHT,.21))
	for j in 38:
		tube(rounds,Vector3(.024+j*.18,3.209,.81),.086,1.31,"413e3a" if j%3 else "524c46",0.,PI*.5+.21)
		tube(rounds,Vector3(.024+j*.18,3.066,1.46),.071,.04,"433d38",0.,PI*.5)
	piece(Vector3(4.96,4.49,.38),Vector3(2.76,2.08,.16),WALNUT)
	piece(Vector3(4.96,4.49,.48),Vector3(2.41,1.94,.055),"372d25")
	piece(Vector3(5.16,3.94,1.04),Vector3(2.99,1.21,.18),"41342a")
	piece(Vector3(5.16,3.94,1.144),Vector3(2.9,1.12,.047),"b01d2a")
	letter("汐待ち丼",Vector3(5.16,3.99,1.18),.48,"fff5df")
	letter("駅 裏 食 堂",Vector3(5.16,3.56,1.18),.145,"f9e6c2")
	for x: float in [4.02,6.23]:
		span(Vector3(x,4.84,.46),Vector3(x,4.72,1.41),.042,.04,"5c352c")
		tube(rounds,Vector3(x,4.65,1.41),.105,.136,"843933")
		tube(rounds,Vector3(x,4.57,1.41),.099,.028,"f4d59c")
	for j in 2:
		piece(Vector3(1.7,3.83+j*.86,.44),Vector3(2.46,.73,.11),"dfd6c3")
		letter("朝の定食" if j else "魚 と ごはん",Vector3(1.7,3.84+j*.86,.52),.25,"43392d")
	# 냉음료 자판기. 캔과 선택 단추는 한 줄씩 따로 둔다.
	piece(Vector3(5.923,1.07,.754),Vector3(.836,1.84,.63),"dedcce")
	piece(Vector3(5.923,1.55,1.08),Vector3(.754,.66,.039),"434a51")
	for j in 3:
		for i in 7:
			var x := 5.63+i*.098
			var y := 1.36+j*.205
			tube(rounds,Vector3(x,y,1.109),.037,.13,["b4773e","497d88","bbb698","a74131"][(i+2*j)%4])
			piece(Vector3(x,y-.087,1.123),Vector3(.063,.024,.028),"ece2c4")
	letter("朝しずく",Vector3(5.923,1.10,1.09),.123,"ae3b32")
	piece(Vector3(5.923,.447,1.082),Vector3(.55,.22,.05),"343637")
	for j in 7:
		piece(Vector3(5.64+.092*j,.257,1.08),Vector3(.045,.112,.019),"a24f3d")

	for k in 5:
		var y := .67+.026*k
		piece(Vector3(5.92,y,1.081),Vector3(.73-.096*k,.016,.023),"b95a45")
	for j in 2:
		piece(Vector3(5.24,.573,.841),Vector3(.39-.057*j,.82+j*.03,.36),"85877c" if j else "c1c1b1")
	piece(Vector3(5.24,.829,1.034),Vector3(.24,.14,.013),"4c554e")
	for k in 5:
		piece(Vector3(.486+k*1.29,.008,1.37),Vector3(1.267,.045,.363),"87533c" if k%2 else "795141")
	# 2층의 오래된 간판과 돌출 배기 덕트.
	piece(Vector3(3.42,5.88,.49),Vector3(6.26,1.19,.225),"865544")
	piece(Vector3(3.42,5.88,.616),Vector3(6.15,1.08,.048),"ded4bd")
	letter("汐待ち丼　魚と季節のごはん",Vector3(3.4,5.89,.649),.343,"604234")
	for k in 24:
		var h := .052+.25*absf(sin(6.72*k))
		piece(Vector3(.46+k*.253,6.405-h*.5,.651),Vector3(.023,h,.012),"a57051")
	piece(Vector3(.22,3.9,.698),Vector3(.42,3.55,.46),"814538")
	piece(Vector3(.22,5.72,.87),Vector3(.44,.37,.76),"674437",Basis(Vector3.RIGHT,.34))

# 식당 서쪽 B2314와 B2312. 사진에서 보이는 층수에 맞추고 뒤쪽 깊이는 기존 필지를 따른다.
func west_upper_storeys() -> void:
	var axes := basis.inverse()
	for i in 2:
		var x := 69.37 if i==0 else 63.37
		var z := -27.74 if i==0 else -28.12
		var w := 5.98 if i==0 else 4.88
		var h := 11.95 if i==0 else 12.72
		var base := to_local(Vector3(x,3.14,z))
		var tint := "bb936b" if i==0 else "ddd2b9"
		piece(base+axes*Vector3(0,(h+3.)*.5,-2.91),Vector3(w,h-3.,5.82),tint,axes)
		piece(base+axes*Vector3(0,h,-2.91),Vector3(w+.14,.16,6.05),"706b63",axes)
		for k in 3:
			var y := 4.61+k*(h-3.)/3.
			piece(base+axes*Vector3(0,y-1.31,.079),Vector3(w,.24,.17),"ac572f" if i else "947355",axes)
			for j in 2:
				var cx := w*(j-.5)*.484
				var win := base+axes*Vector3(cx,y,.103)
				piece(win,Vector3(w*.384,1.61,.16),"6a5c4c",axes)
				piece(win+axes.z*.09,Vector3(w*.355,1.44,.024),"475353" if (k+j)%2 else "575857",axes)
				piece(win+axes.z*.12,Vector3(.062,1.48,.07),"aaa497",axes)
				piece(win+axes*Vector3(0,-.81,.08),Vector3(w*.4,.082,.25),"d4cbb9",axes)
		if i==0:
			for k in 44:
				piece(base+axes*Vector3(0,3.14+.197*k,.007),Vector3(w,.012,.013),"976f50",axes)
