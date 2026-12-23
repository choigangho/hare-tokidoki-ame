extends "res://world/districts/east/HighStreet.gd"
## 육교 동쪽 큰길에서 보이는 본통 북쪽 집들의 뒷면과 보도 난간. N247·N230·N241·N226 사진에서 쟀다.
## 카메라는 집터 모서리 방향으로 맞췄다(N247 눈높이 약 2.0 m, N230 약 1.65 m, 추정).
const CREAM := "2#c9c09f"
const MAUVE := "2#a8948b"
const BEIGE := "2#c6b7a6"
const WHITE_TILE := "1#cfcdc6"
const ALU := "b9bab3"
const RUST := "6f5244"
const BLACK := "2b2b2b"
const KERB := "a29f94"
# 검은 난간. 사이는 사람이 드나드는 틈과 전봇대 자리다.
const RAILS := [[78.6,83.5],[88.6,93.2],[94.2,106.]]
var feet := PackedVector3Array()

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	var homes := {}
	for house: Dictionary in world.houses:
		if house.id in ["B2495","B2497","B2499","B2493"]:
			homes[house.id] = house
	cream_house(homes.B2495)
	brown_house(homes.B2497)
	tea_back(homes.B2499,homes.B2497)
	white_block(homes.B2493)
	wall = Transform3D.IDENTITY
	for run: Array in RAILS:
		railing(run[0],run[1],height)
	pole(93.7,height)
	anchors(height)
	speed_mark(105.5,height)
	close("AvenueRail_")

# 바닥 모양대로 세운 덩어리. 점은 위에서 보아 시계 방향(지도 동·북)이다.
func prism(points: Array,low: float,high: float,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var a := Vector3(points[i].x,0,-points[i].y)
		var c := Vector3(points[(i+1)%n].x,0,-points[(i+1)%n].y)
		st.set_normal((c-a).cross(Vector3.UP).normalized()*-1.)
		var q := [a+Vector3.UP*low,a+Vector3.UP*high,c+Vector3.UP*high,c+Vector3.UP*low]
		for k: int in [0,2,1,0,3,2]:
			st.add_vertex(q[k])
	st.set_normal(Vector3.UP)
	for i in range(1,n-1):
		for k: int in [0,i,i+1]:
			st.add_vertex(Vector3(points[k].x,high,-points[k].y))
	var mat := part_material(tint).duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = mat
	body.name = "Block"
	add_child(body)

func pane(x0: float,x1: float,low: float,high: float,z: float,sheets: int,tint:=ALU) -> void:
	var m := (x0+x1)*.5
	var y := (low+high)*.5
	b(m,y,z,x1-x0,high-low,.03,"5d6462")
	for i in sheets+1:
		b(lerpf(x0,x1,float(i)/sheets),y,z+.03,.05,high-low+.05,.05,tint)
	for at: float in [low,high]:
		b(m,at,z+.03,x1-x0+.05,.05,.06,tint)
	b(m,low-.05,z+.06,x1-x0+.12,.04,.14,"8d8977")

# 유리에 비치는 커튼. 짝마다 조금씩 덜 닫히고 주름이 진다.
func curtain(x0: float,x1: float,low: float,high: float,z: float,sheets: int,tint: String,seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var one := (x1-x0)/sheets
	for i in sheets:
		var from := x0+one*i+.03
		var wide := (one-.06)*(1. if rng.randf()<.6 else rng.randf_range(.55,.85))
		if i%2==1:
			from += one-.06-wide
		var folds := maxi(3,roundi(wide/.085))
		for k in folds:
			var tone := Color(tint).darkened(.07*float(k%2)+rng.randf()*.07)
			b(from+(k+.5)*wide/folds,(low+high)*.5+.01,z+.020,wide/folds+.002,high-low-.05,.006,tone.to_html(false))

# 크림색 2층집: 위층 긴 창 셋, 아래층 문과 작은 창, 바닥 환기창
func cream_house(house: Dictionary) -> void:
	var w := face(house,3,3.70)
	b(w*.5,2.80,.07,w+.10,5.72,.16,CREAM)
	b(w*.5,5.68,.16,w+.24,.10,.42,"a9a893")
	b(w*.5,2.46,.17,w+.08,.05,.05,"a09878")
	pane(.10,1.67,3.58,4.50,.16,2)
	pane(1.84,3.57,3.58,4.50,.16,2)
	pane(3.76,4.52,3.62,4.50,.16,1)
	pane(.10,1.66,1.52,2.06,.16,2)
	pane(2.52,3.26,1.30,2.08,.16,2)
	pane(4.74,5.38,1.54,2.06,.16,2)
	pane(1.80,2.25,.32,.82,.16,2,BLACK)
	curtain(.10,1.67,3.58,4.50,.16,2,"8c8f88",41)
	curtain(1.84,3.57,3.58,4.50,.16,2,"8c8f88",42)
	for x: float in [.42,2.66]:
		b(x,2.28,.19,.24,.14,.09,"3a3936")
	b(3.95,1.06,.165,.80,1.92,.05,"98968c")
	b(3.95,1.44,.195,.62,.92,.03,PANE)
	b(3.95,.10,.32,.90,.16,.34,"9b9788")
	b(-.03,2.75,.20,.09,5.5,.09,"7a6a5c")
	close("CreamBack_")

# 갈색 3층집: 흰 아래층 셔터 둘, 층마다 둥근 띠와 넓은 창
func brown_house(house: Dictionary) -> void:
	var p: Array = house.poly
	var east := Vector2(p[3][0],p[3][1])
	var west := Vector2(p[2][0],p[2][1])
	var inner_west := west+(Vector2(p[1][0],p[1][1])-west).normalized()*6.4
	var inner_east := east+(Vector2(p[4][0],p[4][1])-east).normalized()*6.4
	var w := face(house,2,3.75)
	prism([west,east,inner_east,inner_west],3.4,15.6,MAUVE)
	west_gable(inner_west,west)
	b(w*.5,6.0,.06,w+.04,12.1,.12,MAUVE)
	b(w*.5,1.42,.10,w+.02,2.86,.18,WHITE_TILE)
	shutter(.74,2.40,.0,2.40,"0#bdbcb4",.20)
	shutter(4.16,1.22,.0,2.40,"0#b5b2a6",.20)
	for y: float in [3.22,6.62,9.72]:
		for k in 5:
			var t := (k-2)/2.
			b(w*.5,y+t*.26,.13+.13*sqrt(maxf(0.,1.-t*t)),w+.04,.135,.16,"96827a")
		b(w*.5,y-.34,.17,w+.04,.03,.02,"6f5c55")
	b(w*.5,12.0,.08,w+.10,.16,.26,"7d6a63")
	for y: float in [4.05,7.05]:
		var high := y+(2.15 if y<5 else 2.25)
		b(w*.5,(y+high)*.5,.13,4.90,high-y,.03,"7c8a86" if y<5 else "5b666a")
		for i in 6:
			b(.60+i*.97,(y+high)*.5,.16,.06,high-y,.06,"54504b")
		for at: float in [y,y+.72,high]:
			b(w*.5,at,.16,4.92,.05,.06,"54504b")
		curtain(.60,5.45,y+.76,high-.02,.128,5,"858c8b",int(y))
	for x: float in [.20,w-.18]:
		b(x,7.6,.16,.36,8.8,.16,"9f8b83")
	b(w-.04,5.9,.26,.09,11.6,.09,"54433b")
	b(5.66,1.30,.26,.24,.34,.16,"5a5c57")
	# 깃발 광고는 글자 없이 색만 둔다.
	b(w-1.0,1.30,.95,.05,2.5,.05,"d8d5cc")
	b(w-1.30,1.55,.95,.56,1.75,.02,"d2889c")
	cooler(1.30,5.75,.33)
	close("BrownBack_")
	# 차고 앞에 비스듬히 선 노란 보호 막대
	var tubes := {}
	for x: float in [-.55,.45]:
		var foot := wall*Vector3(x,.12,2.55)
		tube(tubes,foot+Vector3.UP*.72,.075,1.6,"d8a81f",.24)
		feet.append(foot)
	finish_tubes(tubes,14)

# 베이지 집: 긴 뒷벽과 지붕이 한 단 높은 차고. 초록 글자는 지어낸 찻집 이름 小瀬茶舗다.
func tea_back(house: Dictionary,neighbor: Dictionary) -> void:
	var w := face(house,2,3.93)
	b(w*.5,3.62,.07,w+.04,7.36,.16,BEIGE)
	b(w*.5,7.30,.08,w+.10,.08,.26,"95877a")
	pane(.55,2.25,2.86,4.10,.16,2)
	pane(3.92,6.60,2.86,4.14,.16,4)
	curtain(.55,2.25,2.86,4.10,.16,2,"8f9490",31)
	curtain(3.92,6.60,2.86,4.14,.16,4,"8f9490",32)
	# 미장 이음매
	for x: float in [2.42,4.72,7.02]:
		b(x,5.0,.153,.014,4.5,.006,"a08f80")
	b(w*.5,4.75,.153,w,.014,.006,"a08f80")
	for item: Array in [[1.40,2.10,4.36],[5.26,3.10,4.40]]:
		b(item[0],item[2],.28,item[1],.07,.36,"5d4a38")
	b(w*.5+.2,2.12,.24,w-.5,.07,.26,"5d4a38")
	for item: Array in [[.82,2.70],[2.96,4.30],[5.56,6.40],[6.68,7.50]]:
		pane(item[0],item[1],1.18,1.84,.16,2)
		var count := roundi((item[1]-item[0])/.11)
		for i in count+1:
			b(lerpf(item[0],item[1],float(i)/count),1.51,.25,.02,.74,.02,"77776f")
	b(4.77,.93,.17,.74,1.84,.05,"d9d6cb")
	b(4.77,1.36,.20,.18,.50,.02,PANE)
	b(4.05,3.05-.62,.18,.22,.16,.08,"4a3a30")
	cooler(6.98,2.72,.32)
	# 물받이 깔때기에서 꺾여 내려오는 홈통
	b(.62,5.62,.26,.24,.20,.20,"4a352d")
	bar(Vector3(.62,5.55,.24),Vector3(.62,5.30,.24),.085,"5b3f34")
	bar(Vector3(.62,5.32,.24),Vector3(.15,5.04,.20),.085,"5b3f34")
	b(.14,2.5,.20,.085,5.0,.085,"5b3f34")
	for y: float in [.6,2.3,4.0]:
		b(.14,y,.18,.13,.04,.11,"4a352d")
	bar(Vector3(5.20,.92,.19),Vector3(w-.1,.92,.19),.05,"cdc2b1")
	bar(Vector3(6.98,2.70,.19),Vector3(6.98,2.20,.19),.045,"d8d4c8")
	place_prop("meter_box",Vector3(5.28,1.62,.16))
	place_prop("vent_round",Vector3(7.72,1.9,.16))
	b(.62,.42,.17,.72,.42,.03,"35322e")
	for i in 7:
		b(.62,.25+i*.055,.19,.72,.012,.012,"5b564f")
	block("茶・茶道具",2.35,6.22,.17,.40,"35513b",9)
	for i in 4:
		block("小瀬茶舗"[i],3.75+i*.92,5.55,.17,.64,"35513b",12)
	greenery(w)
	close("TeaBack_")
	# 옆집과의 틈을 채우는 차고
	var a := Vector2(house.poly[2][0],house.poly[2][1])
	var c := Vector2(neighbor.poly[3][0],neighbor.poly[3][1])+Vector2(.02,.02)
	face({"poly":[[c.x,c.y],[a.x,a.y]]},0,3.88)
	w = a.distance_to(c)
	prism([c,a,Vector2(280.55,91.95),Vector2(277.05,90.55)],3.5,11.75,BEIGE)
	b(w*.5,3.90,.05,w+.02,7.94,.10,BEIGE)
	b(w*.5,7.86,.06,w+.08,.08,.24,"95877a")
	pane(1.26,2.60,3.46,4.44,.11,2)
	b(1.94,4.74,.24,1.80,.07,.36,"5d4a38")
	b(w*.5,2.60,.14,w,.07,.14,"5d4a38")
	shutter(1.0,2.10,.0,2.20,"0#777b7c",.13)
	block("茶",1.95,5.75,.12,1.05,"2f5a3a",12)
	close("Garage_")
	for i in 11:
		var p := a.lerp(c,i/10.)
		feet.append(Vector3(p.x,3.88,-p.y)+wall.basis.z*-.25)

# 육교 너머로 보이는 4층집 옆벽. 큰길 쪽이 한 단 높고 끝에 어두운 갓을 씌웠다(N268 H045).
func west_gable(from: Vector2,to: Vector2) -> void:
	var saved := wall
	face({"poly":[[from.x,from.y],[to.x,to.y]]},0,3.4)
	var w := from.distance_to(to)
	const TINT := "2#75695f"
	b(w*.5,6.1,.03,w+.04,12.2,.06,TINT)
	b(w*.5,12.22,.02,w+.10,.07,.20,"3f3b39")
	var x := w*.21 if (wall*Vector3(0,0,0)).distance_to(Vector3(to.x,3.4,-to.y))<1. else w*.79
	b(x,12.85,-.45,w*.40,1.20,.90,TINT)
	b(x,13.48,-.45,w*.40+.10,.07,1.0,"3f3b39")
	b(w*.5,11.1,.17,.62,.46,.26,"a5a49d")
	wall = saved

# 찻집 벽 밑에 드문드문 선 화분과 물통(N230 H135)
func greenery(w: float) -> void:
	for item: Array in [["planter_empty",1.45,.0,"ffffff"],["pot_shrub",2.35,.5,"5a6a8c"],["bucket",2.86,.0,"4a6fae"],
			["bucket_zinc",3.22,.9,"ffffff"],["bucket_zinc",3.56,.2,"d6dcdc"],["bucket",3.90,1.4,"dfe3e4"],
			["pot_camellia",5.50,.3,"5a6a8c"],["pot_jade",5.86,.0,"ffffff"],["pot_shrub",6.30,1.9,"4d5870"],["pot_geranium",6.80,.7,"5a6a8c"],
			["pot_camellia",7.25,2.2,"4d5870"],["pot_shrub",7.80,.9,"5a6a8c"]]:
		if item[1]>w-.2:
			continue
		var at := Vector3(item[1],.02,.48)
		place_prop(item[0],at,item[2],item[3])
		feet.append(wall*at)
	# 담을 타고 올라간 마른 줄기와 잎 몇 장
	var rng := RandomNumberGenerator.new()
	rng.seed = 226
	for x: float in [2.30,6.35]:
		var from := Vector3(x,.75,.42)
		for i in 5:
			var to := from+Vector3(rng.randf_range(-.12,.14),.26,-.03)
			bar(from,to,.014,"6a5242")
			for k in 3:
				piece(wall*(to+Vector3(rng.randfn(0.,.08),rng.randfn(0.,.07),.02)),Vector3(.08,.05,.01),
					["566b38","7a5a34","6b7d42"][rng.randi()%3],wall.basis*Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf()*3.)))
			from = to

# N226 찻집 옆의 흰 3층집: 층마다 창 두 짝과 살 난간, 옥상 난간과 유리 지붕
func white_block(house: Dictionary) -> void:
	const WHITEWASH := "2#d3d2ca"
	const FRAME := "8c8b85"
	const HIGH := 10.45
	var ground := 3.95
	var w := face(house,4,ground)
	# 구워 둔 벽과 가게 앞장식을 덮을 만큼 앞으로 낸다.
	const OUT := .63
	var corner := func(x: float,z: float) -> Vector2:
		var p := wall*Vector3(x,0,z)
		return Vector2(p.x,-p.z)
	prism([corner.call(w,OUT),corner.call(0.,OUT),corner.call(0.,-6.),corner.call(w,-6.)],3.4,ground+HIGH,WHITEWASH)
	b(w*.5,HIGH+.03,OUT-.05,w+.06,.09,.20,"b8b3a5")
	var z := OUT+.03
	b(w-.16,HIGH*.5,z,.34,HIGH,.10,"cbc5b5")
	# 찻집과의 틈으로 나온 옛 지붕 모서리를 덮는 기둥
	b(w+.13,HIGH*.5,OUT-.33,.28,HIGH,.66,WHITEWASH)
	# 약국과의 좁은 틈. 구워 둔 옆벽의 처마와 계량기가 비어져 나오지 않게 채운다. 사진에서도 두 집은 맞붙어 있다.
	b(-.31,HIGH*.5,OUT-.34-2.9,.64,HIGH,5.8,WHITEWASH)
	for y: float in [3.55,6.95]:
		b(w*.5,y,z,w-.05,.03,.03,"aca696")
	for y: float in [4.55,7.95]:
		for x0: float in [.35,3.45]:
			pane(x0,x0+2.75,y,y+1.05,z,4,FRAME)
			curtain(x0,x0+2.75,y,y+1.05,z,4,"85796a" if x0<1. else "8f8e87",int(y*10.+x0))
			# 창 아랫도리를 막은 쇠 난간
			for i in 19:
				b(x0+i*2.75/18.,y+.14,z+.17,.018,.50,.018,"564a43")
			for at: float in [y-.10,y+.40]:
				b(x0+1.375,at,z+.17,2.86,.03,.035,"564a43")
			for x: float in [x0-.03,x0+2.78]:
				b(x,y+.40,z+.09,.025,.025,.17,"564a43")
				b(x,y-.10,z+.09,.025,.025,.17,"564a43")
	# 아래층의 살창 둘, 문, 실외기, 우편함
	for item: Array in [[.25,3.30],[4.65,6.15]]:
		pane(item[0],item[1],1.38,2.25,z,3,FRAME)
		var count := roundi((item[1]-item[0])/.12)
		for i in count+1:
			b(lerpf(item[0],item[1],float(i)/count),1.81,z+.09,.022,.95,.022,"8f8f8a")
	b(4.05,1.05,z,.80,2.08,.05,"a7a69e")
	b(4.05,1.42,z+.03,.58,1.05,.02,PANE)
	b(4.05,.06,z+.20,1.0,.14,.42,"98958a")
	cooler(2.55,3.10,z+.18)
	# 살창에 드리운 발, 도장이 벗겨진 자국, 전기선과 계량기
	b(1.55,1.80,z+.115,.92,.86,.02,"5b4c47")
	b(2.40,1.80,z+.115,.50,.86,.02,"8c6f50")
	b(5.05,.42,z+.02,.50,.62,.05,"8f8f8a")
	b(5.05,.42,z+.05,.42,.54,.02,"2f3130")
	for i in 6:
		b(4.87+i*.072,.42,z+.065,.012,.54,.01,"6b6d6b")
	place_prop("meter_box",Vector3(5.42,1.22,z))
	place_prop("vent_round",Vector3(4.70,2.62,z))
	place_prop("vent_round",Vector3(.55,2.72,z))
	for run: Array in [[Vector3(5.42,1.62,z+.03),Vector3(5.42,2.75,z+.03)],[Vector3(5.42,2.75,z+.03),Vector3(3.05,2.75,z+.03)],
			[Vector3(5.42,.85,z+.03),Vector3(5.42,.10,z+.03)],[Vector3(3.10,3.0,z+.03),Vector3(3.35,3.0,z+.03)],
			[Vector3(3.35,3.0,z+.03),Vector3(3.35,1.0,z+.03)],[Vector3(3.35,1.0,z+.03),Vector3(.30,1.0,z+.03)]]:
		bar(run[0],run[1],.035,"c9c7be")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2493
	for i in 9:
		var from := Vector3(rng.randf_range(.4,w-.6),rng.randf_range(1.,9.8),z-.026)
		for k in 5:
			var to := from+Vector3(rng.randf_range(-.10,.10),-rng.randf_range(.10,.26),0.)
			bar(from,to,.008,"9b978c")
			from = to
	b(w-.40,HIGH*.5,z+.09,.07,HIGH-.4,.07,"8c6f61")
	# 옥상 난간
	var rail := "4b5257"
	for run: Array in [[Vector3(.08,HIGH,OUT-.12),Vector3(w-.08,HIGH,OUT-.12)],[Vector3(w-.08,HIGH,OUT-.12),Vector3(w-.08,HIGH,-5.8)],[Vector3(.08,HIGH,OUT-.12),Vector3(.08,HIGH,-5.8)]]:
		var from: Vector3 = wall*(run[0] as Vector3)
		var to: Vector3 = wall*(run[1] as Vector3)
		var count := ceili(from.distance_to(to)/1.35)
		for i in count+1:
			piece(from.lerp(to,float(i)/count)+Vector3.UP*.42,Vector3(.05,.84,.05),rail)
		for h: float in [.45,.84]:
			span(from+Vector3.UP*h,to+Vector3.UP*h,.05,.05,rail)
	# 옥상 뒤쪽의 비스듬한 골판 지붕
	for i in 6:
		b(w-2.4+i*.42,HIGH+1.35,-3.1,.05,.05,2.4,rail)
	piece(wall*Vector3(w-1.35,HIGH+1.42,-3.1),Vector3(2.5,.03,2.5),"8d9691",wall.basis*Basis(Vector3.RIGHT,.22))
	for x: float in [w-2.5,w-.2]:
		b(x,HIGH+.7,-2.0,.05,1.4,.05,rail)
		b(x,HIGH+.7,-4.2,.05,1.4,.05,rail)
	close("WhiteBlock_")
	for i in 18:
		feet.append(wall*Vector3(w*i/17.,0,OUT-.2))

# 선로 쪽 보도에 걸친 콘크리트 받침 둘. 동쪽 것에는 전차선 기둥이 선다(Tracks.gd의 MAST).
func anchors(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	for item: Array in [[99.8,1.55],[90.3,1.85]]:
		var t: float = item[0]
		var k := floori(t)
		var out: Vector3 = avenue.sides[k]
		var along := out.cross(Vector3.UP).normalized()
		var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP))
		var at: Vector3 = avenue.line[k].lerp(avenue.line[k+1],t-k)+out*(8.22 if t>95. else 8.40)
		var long: float = item[1]
		piece(at+Vector3.UP*.60,Vector3(long,1.45,1.06),"2#77746b",turn)
		piece(at+Vector3.UP*1.335,Vector3(long+.012,.03,1.072),"2#827f76",turn)
		piece(at+Vector3.UP*.10,Vector3(long+.02,.42,1.08),"2#55524a",turn)
		var count := ceili(long/.35)
		for i in count+1:
			for d: float in [-.35,.1]:
				feet.append(at+along*(long*i/count-long*.5)+out*d)

# 동쪽으로 가는 차로의 제한 속도 글자
func speed_mark(t: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var k := floori(t)
	var at := (avenue.lane(k,0)+avenue.lane(k,2)-avenue.sides[k]*.8)*.5
	var ahead := (avenue.line[k+1]-avenue.line[k]).normalized()
	if ahead.x<0.:
		ahead = -ahead
	letter("40",at,1.5,"cf963e")
	var sign := get_child(-1) as Label3D
	sign.font = gothic
	sign.outline_size = 9
	sign.outline_modulate = sign.modulate
	var right := ahead.cross(Vector3.UP).normalized()
	sign.transform = Transform3D(Basis(right*.80,ahead*4.2,Vector3.UP),at+Vector3.UP*.03)

func railing(from: float,to: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var count := maxi(1,roundi((to-from)*.86/1.9))
	var prev := Vector3.ZERO
	for i in count+1:
		var t := lerpf(from,to,float(i)/count)
		var k := floori(t)
		var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
		var y: float = height.call(Vector2(q.x,q.z))
		var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
		piece(p+Vector3.UP*.52,Vector3(.07,.84,.07),BLACK)
		piece(p+Vector3.UP*.96,Vector3(.085,.05,.085),BLACK)
		if i>0:
			span(prev+Vector3.UP*.07,p+Vector3.UP*.07,.24,.16,KERB)
			for h: float in [.40,.64,.88]:
				span(prev+Vector3.UP*h,p+Vector3.UP*h,.045,.055,BLACK)
			var steps := ceili(prev.distance_to(p)/.4)
			for s in steps+1:
				feet.append(prev.lerp(p,float(s)/steps))
		prev = p

# N230의 전봇대. 노랑·검정 띠는 있고 번호판과 광고는 뺐다. 전선은 아직 없다.
func pole(t: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var k := floori(t)
	var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
	var y: float = height.call(Vector2(q.x,q.z))
	var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
	var masts := {}
	tube(masts,p+Vector3.UP*4.6,.17,9.2,"8f928f")
	tube(masts,p+Vector3.UP*1.05,.178,.66,"25262a")
	for i in 8:
		var turn := Basis(Vector3.UP,TAU*i/8.)
		piece(p+Vector3.UP*1.05+turn*Vector3(0,0,.178),Vector3(.045,.56,.012),"d59a2c",turn)
	for h: float in [2.6,5.4,7.6]:
		tube(masts,p+Vector3.UP*h,.182,.06,"6f726f")
	finish_tubes(masts,16)
	# 차가 오는 동쪽을 보는 주차 금지·보행자 표지와 노란 현수막(N215 H225). 현수막 글은 지어냈다.
	var east := (avenue.lane(k+1,-2)-avenue.lane(k,-2)).normalized()
	if east.x<0.:
		east = -east
	east = Vector3(east.x,0,east.z).normalized()
	wall = Transform3D(Basis(Vector3.UP.cross(east),Vector3.UP,east),p)
	var road := signf((avenue.sides[k] as Vector3).dot(wall.basis.x))
	b(-road*.12,3.35,.20,.36,1.9,.012,"dfb52e")
	for i in 4:
		block("交通安全"[i],-road*.12,4.01-i*.44,.212,.27,"a8322b",3)
	for h: float in [2.42,4.28]:
		b(-road*.06,h,.19,.46,.03,.03,"6f726f")
	const RED := "a8262c"
	const BLUE := "234f96"
	for h: float in [3.55,2.90]:
		disc(Vector3(road*.44,h,.17),.30,.02,"8d908f")
		b(road*.20,h,.14,.40,.04,.04,"6f726f")
	disc(Vector3(road*.44,3.55,.186),.298,.012,RED)
	disc(Vector3(road*.44,3.55,.194),.235,.010,BLUE)
	bar(Vector3(road*.44-.17,3.72,.202),Vector3(road*.44+.17,3.38,.202),.05,RED)
	disc(Vector3(road*.44,2.90,.186),.298,.012,"e8e8e4")
	disc(Vector3(road*.44,2.90,.194),.275,.010,BLUE)
	walker(Vector3(road*.44-.08,2.90,.202),.34)
	walker(Vector3(road*.44+.10,2.86,.202),.24)
	# 길 쪽에 붙은 번호표
	for h: float in [3.5,3.12]:
		b(road*.176,h,0.,.012,.32,.09,"dfe1dc")
	wall = Transform3D.IDENTITY
	for s in 3:
		feet.append(p)
