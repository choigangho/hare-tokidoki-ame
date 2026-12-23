extends "res://world/districts/east/AvenueBacks.gd"
## 흰 3층집 동쪽의 큰길 가게 셋. N199·N207·N215·N220 사진에서 읽었다. 높이와 깊이는 추정이다.
## 옛 B2494·B2518·B2519를 헐고 같은 집터에 세운다. 벽 제거는 tools/world/avenue_shops.py가 맡는다.
const HOUSES := ["B2494","B2518","B2519"]
const PUTTY := "2#a8a296"
const PALE := "2#e2ddcd"
const CHALK := "2#e9e9e4"
const SOOT := "2#6e6a62"
const YELLOW := "f4e04c"
const BLUE := "2c6fa6"

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	pharmacy()
	sports()
	narrow()
	wall = Transform3D.IDENTITY
	# 서쪽 난간(106번)에 이어 약국 앞까지, 주차 틈을 두고 운동구점과 좁은 집 앞까지.
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var last := 106
	while last<avenue.line.size()-2 and avenue.lane(last,-2).x<296.2:
		last += 1
	railing(106.,last,height)
	kerb_rail([Vector2(300.0,111.35),Vector2(309.3,115.8)],height)
	line_pole(Vector2(310.3,115.95),height)
	white_bank()
	close("AvenueShop_")

# 서쪽·동쪽 앞 모서리(지도 동·북)로 앞면을 잡고 뒤로 depth만큼 덩어리를 세운다.
func lot(west: Vector2,east: Vector2,ground: float,high: float,depth: float,tint: String) -> float:
	var w := face({"poly":[[west.x,west.y],[east.x,east.y]]},0,ground)
	low()
	var at := func(x: float,z: float) -> Vector2:
		var p := wall*Vector3(x,0,z)
		return Vector2(p.x,-p.z)
	prism([at.call(w,0.),at.call(0.,0.),at.call(0.,-depth),at.call(w,-depth)],ground-.8,ground+high,tint)
	return w

# 약국 뒷벽: 움푹한 위층의 큰 간판, 실외기 넷, 회색 판벽 아래층
func pharmacy() -> void:
	const HIGH := 6.35
	var w := lot(Vector2(292.30,104.02),Vector2(295.77,105.70),4.02,HIGH,4.1,PUTTY)
	# 양옆 기둥과 처마 보가 앞으로 나와 위층이 깊어 보인다.
	for x: float in [.11,w-.11]:
		b(x,HIGH*.5,.16,.22,HIGH,.32,"8f897d")
	b(w*.5,HIGH-.13,.19,w,.26,.38,"8f897d")
	b(w*.5,HIGH+.03,.10,w+.10,.06,.60,"6f6a60")
	b(w*.5,5.52,.05,w-.44,1.0,.06,"8a8274")
	b(w*.5,4.95,.14,w-.44,.12,.22,"5f5a52")
	b(w*.5,4.02,.10,w-.50,1.66,.10,"dfe4df")
	b(w*.5,4.02,.155,w-.50,.58,.02,BLUE)
	block("すべての医療機関の",w*.5,4.58,.17,.27,BLUE,5)
	block("処方せん受付ます",w*.5,4.02,.18,.36,"f0f2ee",8)
	block("しらなみ薬局",w*.5,3.46,.17,.29,BLUE,6)
	b(w*.5,2.60,.26,w-.40,.10,.52,"57534c")
	for i in 4:
		fan(.58+i*(w-1.16)/3.,2.95,.34)
	b(w*.5,1.25,.04,w-.44,2.5,.06,"8e918d")
	for i in 7:
		b(.30+i*(w-.60)/6.,1.25,.075,.02,2.46,.012,"787b77")
	b(1.0,2.22,.09,.76,.16,.05,"4b4d4b")
	b(w-1.35,1.02,.09,.86,2.02,.05,"9b9d99")
	b(w-1.52,1.42,.12,.40,.72,.02,"3b4043")
	b(w-.99,1.00,.13,.05,.14,.05,"c5c4bd")
	b(w-.04,3.0,.36,.09,6.0,.09,"7e4b3e")
	# 운동구점 쪽 옆벽은 붉은 갈색 골판이고 지붕이 두 번 꺾인다(N193).
	for i in 24:
		var z := -.10-i*.17
		var high := HIGH+.10-.62*absf(fposmod(-z,2.05)-1.025)
		b(-.05,high*.5,z,.08,high,.172,["6b4631","64402d","714b36"][(i*7)%3])
	for i in 4:
		var low_end := Vector3(-.08,HIGH-.50,-2.05*(i>>1)-(0. if i%2==0 else 2.05))
		bar(low_end,Vector3(-.08,HIGH+.14,-2.05*(i>>1)-1.025),.13,"4a4743")
	b(-.10,2.1,-1.5,.03,.32,.9,"d8d5ca")
	b(w*.5,.08,.10,w,.20,.18,"77736a")
	solid(w)
	close("Pharmacy_")

# 앞면이 둥근 망인 실외기
func fan(x: float,y: float,z: float) -> void:
	b(x,y,z,.72,.60,.30,"d6d3c7")
	var turn := Basis(wall.basis.x,wall.basis.z,-wall.basis.y)
	var tubes := {}
	for item: Array in [[.235,.012,"4a4c4a"],[.17,.018,"7d7f7a"],[.06,.026,"33363a"]]:
		if not tubes.has(item[2]):
			tubes[item[2]] = []
		tubes[item[2]].append(Transform3D(turn*Basis.from_scale(Vector3(item[0],item[1],item[0])),wall*Vector3(x-.07,y,z+.155)))
	finish_tubes(tubes,20)

# 흰 3층 운동구점: 2층까지 내려온 노란 차양, 희게 새로 칠한 옆벽
func sports() -> void:
	const HIGH := 10.9
	const DEEP := 6.6
	var w := lot(Vector2(299.90,108.36),Vector2(304.05,110.29),4.12,HIGH,DEEP,PALE)
	# 옆벽 앞쪽은 희게 칠했고 뒤쪽은 누런 옛 벽이다.
	for item: Array in [[-1.75,3.5,HIGH-.3,CHALK],[-5.1,3.1,HIGH-.9,"2#d8cda0"]]:
		b(w+.03,item[2]*.5,item[0],.07,item[2],item[1],item[3])
	for y: float in [3.0,5.9]:
		b(w+.075,y,-1.75,.02,.035,3.5,"b3b2ab")
	b(w+.10,HIGH*.5,-3.52,.09,HIGH-.6,.09,"b9b3a0")
	# 지붕 난간벽은 뒤로 갈수록 한 단씩 낮다.
	b(w*.5,HIGH+.05,.02,w+.12,.10,.24,"6d675d")
	b(w*.5,HIGH+.34,-2.4,w*.55,.68,2.2,PALE)
	b(w*.5,HIGH+.71,-2.4,w*.55+.12,.07,2.32,"6d5a4d")
	b(w+.02,HIGH+.02,-DEEP*.5,.18,.08,DEEP,"8d8779")
	for x: float in [.10,w-.10]:
		b(x,HIGH*.5,.10,.20,HIGH,.20,"cfc8b4")
	b(w-.02,HIGH*.5+.7,.26,.10,HIGH+1.4,.10,"d5d2c8")
	pane(1.05,3.10,7.70,8.95,.05,3,"8c8b85")
	b(w-.55,8.85,.06,.16,.30,.05,"4c4a46")
	awning(w)
	# 유리 미닫이 가게 앞. 안은 어둡고 진열대만 비친다.
	b(w*.5,1.22,.03,w-.36,2.40,.05,"262b2d")
	for i in 5:
		b(.50+i*(w-1.35)/4.,1.18,.10,.06,2.32,.07,"a7a8a2")
	for y: float in [.10,2.02,2.36]:
		b((w-.35)*.5,y,.10,w-1.29,.06,.07,"a7a8a2")
	b(.90,1.30,.075,.62,.86,.02,"b04a42")
	b(.90,1.30,.09,.48,.30,.02,"d9d6ca")
	b(w-.42,1.22,.09,.50,2.44,.12,"b7b09d")
	b(w-.42,1.75,.24,.36,.86,.20,"cdc9b8")
	for i in 4:
		b(w-.50+(i%2)*.17,1.58+(i>>1)*.36,.345,.12,.24,.02,"8a8b84")
	# 자판기 대신 우산꽂이와 빈 통만 둔다.
	b(w-.35,.22,.48,.34,.44,.34,"b3b1a8")
	b(w*.5,.06,.12,w,.16,.22,"8b877c")
	sports_odds()
	solid(w)
	side_solid(w,3.9)
	close("Sports_")

# 운동구점 진열창(추정): 유니폼, 공, 세워 둔 방망이와 라켓. 상표는 없다.
func sports_odds() -> void:
	var odds := HareHouseOdds.new(wall)
	for i in 3:
		odds.box(Vector3(.90+i*.807,.42,.085),Vector3(.72,.03,.10),"8a7458")
		odds.box(Vector3(.90+i*.807,.28,.075),Vector3(.72,.26,.04),"5f5140")
	# 첫 칸: 포스터 아래의 공 상자
	for i in 5:
		odds.ball(Vector3(.62+i*.14,.50,.10),Vector3(.036,.036,.036),"ece8da")
	for i in 4:
		odds.ball(Vector3(.69+i*.14,.565,.10),Vector3(.036,.036,.036),"d6d94a" if i%2 else "ece8da")
	# 둘째 칸: 등번호 유니폼과 축구공, 농구공
	odds.rod(Vector3(1.38,1.86,.09),Vector3(2.04,1.86,.09),.010,.010,"a9aba6",6)
	odds.cloth(Vector3(1.71,1.02,.075),Vector2(.62,.78),HareShopDisplay.SHIRT,"e6e4da",.045)
	odds.ball(Vector3(1.52,.55,.12),Vector3(.11,.11,.10),"e9e7de","33363a")
	odds.ball(Vector3(1.86,.56,.12),Vector3(.12,.12,.10),"b8683a","4a2f22")
	# 셋째 칸: 방망이 셋과 라켓 둘
	for i in 3:
		odds.rod(Vector3(2.30+i*.10,.44,.12),Vector3(2.27+i*.11,.80,.09),.012,.014,"c9a56a" if i!=1 else "8f9496",8)
		odds.rod(Vector3(2.27+i*.11,.80,.09),Vector3(2.25+i*.115,1.28,.085),.014,.032,"c9a56a" if i!=1 else "8f9496",10)
	for item: Array in [[2.68,"2c6fa6"],[2.72,"b23a30"]]:
		var x: float = item[0]
		var y := 1.12 if item[1]=="2c6fa6" else .82
		for k in 14:
			var a := TAU*k/14.
			var c := TAU*(k+1)/14.
			odds.rod(Vector3(x+cos(a)*.10,y+sin(a)*.135,.10),Vector3(x+cos(c)*.10,y+sin(c)*.135,.10),.009,.009,item[1],5)
		for k in 5:
			odds.box(Vector3(x-.064+k*.032,y,.10),Vector3(.003,.23,.003),"d9d8ce")
			odds.box(Vector3(x,y-.09+k*.045,.10),Vector3(.18,.003,.003),"d9d8ce")
		odds.rod(Vector3(x,y-.135,.10),Vector3(x,y-.38,.10),.011,.015,"2f3032",6)
	# 넷째 칸은 드나드는 문: 손잡이와 여는 시간 종이
	odds.box(Vector3(3.02,1.05,.145),Vector3(.035,.34,.02),"c4c2b8")
	odds.paper(Vector3(3.36,1.46,.066),Vector2(.30,.40),97,"efeadb",.45)
	odds.done("SportsOdds")
	add_child(odds)
	block("練習球\n入荷",.90,1.30,.106,.115,"b04a42",4)
	block("9",1.71,1.42,.135,.30,"2c4f7a",7)

# 좁은 건물(추정): 교실 문에 붙인 시간표, 창 안의 커다란 주판, 위층 커튼
func abacus_odds(w: float) -> void:
	var odds := HareHouseOdds.new(wall)
	odds.paper(Vector3(.64,1.42,.095),Vector2(.40,.54),98,"efeadb",.50)
	odds.paper(Vector3(.64,.98,.095),Vector2(.30,.22),99,"e9d98c",.60)
	odds.box(Vector3(1.05,1.05,.125),Vector3(.03,.30,.02),"b9b7ae")
	# 창 안에 세운 주판: 테, 가름대, 알
	var left := 2.02
	var wide := w-.42-left
	for y: float in [1.22,1.52,1.84]:
		odds.box(Vector3(left+wide*.5,y,.105),Vector3(wide,.030,.03),"6a3f28")
	for x: float in [left,left+wide]:
		odds.box(Vector3(x,1.53,.105),Vector3(.035,.65,.03),"6a3f28")
	for i in 11:
		var x := left+wide*(i+.5)/11.
		odds.box(Vector3(x,1.53,.096),Vector3(.006,.60,.004),"c9b48a")
		for k in 5:
			var y: float = [1.265,1.315,1.365,1.43,1.72][k]+(.05 if (i*3+k)%4==0 and k==3 else 0.)
			odds.ball(Vector3(x,y,.104),Vector3(wide/26.,.021,.018),"a4622f")
	odds.box(Vector3(left+wide*.77,1.06,.096),Vector3(wide*.40,.17,.006),"efe6b8")
	for y: float in [2.83,5.73]:
		for i in 3:
			var x0 := .45+(w-.9)*i/3.+.04
			var x1 := .45+(w-.9)*(i+1)/3.-.04
			odds.frost(x0,x1,y+.30,y+2.0,.068,1,int(y*10.)+i,("c9c2a8" if y<4. else "a9b4ae") if i!=1 else "")
	odds.done("AbacusOdds")
	add_child(odds)
	block("生徒募集",left+wide*.77,1.06,.104,.090,"b23a30",4)
	block("教室は二階",.64,1.61,.101,.055,"2f6b60",3)

# 비스듬한 노란 차양. 옆 삼각면까지 막힌 상자꼴이다.
func awning(w: float) -> void:
	const TOP := 6.05
	const LOW := 2.62
	const OUT := 1.02
	var x0 := .16
	var x1 := w-.16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(x0,TOP,.14),Vector3(x1,TOP,.14),Vector3(x1,LOW+.34,OUT),Vector3(x0,LOW+.34,OUT),
		Vector3(x1,LOW,OUT),Vector3(x0,LOW,OUT),Vector3(x1,LOW,.10),Vector3(x0,LOW,.10)]
	for quad: Array in [[0,1,2,3],[3,2,4,5],[5,4,6,7]]:
		var n: Vector3 = (p[quad[1]]-p[quad[0]]).cross(p[quad[2]]-p[quad[0]]).normalized()*-1.
		st.set_normal(n)
		for k: int in [0,1,2,0,2,3]:
			st.add_vertex(p[quad[k]])
	for side: Array in [[1,6,4,2],[0,3,5,7]]:
		st.set_normal(Vector3.RIGHT if side[0]==1 else Vector3.LEFT)
		for k: int in [0,1,2,0,2,3]:
			st.add_vertex(p[side[k]])
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(YELLOW)
	cloth.roughness = .72
	# 얇은 천이라 뒤에서 드는 빛이 조금 비친다.
	cloth.emission_enabled = true
	cloth.emission = Color(YELLOW)*.10
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = cloth
	body.transform = wall
	body.name = "Awning"
	add_child(body)
	# 천 이음매와 아랫단
	for i in range(1,4):
		var x := lerpf(x0,x1,i/4.)
		bar(Vector3(x,TOP,.15),Vector3(x,LOW+.34,OUT+.01),.018,"c9b63b")
	b(w*.5,LOW+.34,OUT+.005,x1-x0,.02,.02,"b7a535")
	# 글자는 천 기울기를 따라 눕힌다.
	var keep := wall
	var tilt := atan2(OUT-.14,TOP-LOW-.34)
	wall = keep*Transform3D(Basis(Vector3.RIGHT,-tilt),Vector3(0,TOP,.14))
	for item: Array in [["みさき運動具店",1.0,.46,BLUE,8],["スポーツ用品",2.05,.26,"45545c",5],["野球・テニス・卓球",2.62,.23,"45545c",4]]:
		var words: Label3D = block(item[0],w*.5,-item[1],.03,item[2],item[3],item[4])
		words.global_basis = wall.basis.orthonormalized() if words.is_inside_tree() else words.basis
	wall = keep

# 어두운 좁은 3층집: 층마다 깊은 발코니와 난간, 2층 간판
func narrow() -> void:
	const HIGH := 9.1
	var w := lot(Vector2(304.42,110.46),Vector2(307.72,112.02),4.14,HIGH,6.2,SOOT)
	for x: float in [.09,w-.09]:
		b(x,HIGH*.5,.30,.18,HIGH,.60,"8d887c")
	for y: float in [2.72,5.62,HIGH-.12]:
		b(w*.5,y,.30,w,.22,.62,"7b766b")
	for y: float in [2.83,5.73]:
		b(w*.5,y+1.35,.02,w-.36,2.5,.04,"33353a")
		pane(.45,w-.45,y+.25,y+2.05,.05,3,"77766f")
		for i in 15:
			b(.24+i*(w-.48)/14.,y+.48,.55,.022,.92,.022,"35373a")
		b(w*.5,y+.95,.55,w-.36,.05,.05,"35373a")
	b(w*.5,5.02,.64,w-.24,.72,.08,"dfe2da")
	block("灯台そろばん教室",w*.5,5.10,.69,.31,"2f6b60",7)
	block("二階",w*.5,4.80,.69,.17,"555b58",5)
	b(w*.5,1.32,.04,w-.36,2.6,.05,"3d3a36")
	pane(.32,1.62,.12,2.12,.07,2,"5a4a3f")
	pane(1.90,w-.30,.95,2.12,.07,2,"5a4a3f")
	b(w-.75,.42,.32,.74,.62,.30,"cfcbbd")
	b(w*.5,.06,.20,w,.16,.42,"77736a")
	b(.04,HIGH*.5,.64,.08,HIGH-.4,.08,"5b554c")
	abacus_odds(w)
	solid(w)
	close("Narrow_")

# 앞면을 따라 걷기 판정을 둔다.
func solid(w: float) -> void:
	var count := ceili(w/.35)
	for i in count+1:
		feet.append(wall*Vector3(w*i/count,0,-.12))

func side_solid(w: float,deep: float) -> void:
	var count := ceili(deep/.35)
	for i in count+1:
		feet.append(wall*Vector3(w-.12,0,-deep*i/count))

func ground_at(p: Vector2,height: Callable) -> Vector3:
	var y: float = height.call(Vector2(p.x,-p.y))
	return Vector3(p.x,y if is_finite(y) else 4.12,-p.y)

# 가게 앞 검은 보행 난간
func kerb_rail(path: Array,height: Callable) -> void:
	for k in path.size()-1:
		var from: Vector2 = path[k]
		var to: Vector2 = path[k+1]
		var count := maxi(1,roundi(from.distance_to(to)/1.9))
		var prev := Vector3.ZERO
		for i in count+1:
			var p := ground_at(from.lerp(to,float(i)/count),height)
			piece(p+Vector3.UP*.52,Vector3(.07,.90,.07),BLACK)
			piece(p+Vector3.UP*.98,Vector3(.085,.05,.085),BLACK)
			if i>0:
				for h: float in [.42,.66,.90]:
					span(prev+Vector3.UP*h,p+Vector3.UP*h,.045,.055,BLACK)
				var steps := ceili(prev.distance_to(p)/.4)
				for s in steps+1:
					feet.append(prev.lerp(p,float(s)/steps))
			prev = p

# 변압기를 단 큰 전봇대. N230 전봇대까지 전선 여섯 가닥을 건다.
func line_pole(at: Vector2,height: Callable) -> void:
	var foot := ground_at(at,height)
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var q := avenue.lane(93,-2).lerp(avenue.lane(94,-2),.7)
	var low_foot := ground_at(Vector2(q.x,-q.z),height)
	var along := (low_foot-foot)*Vector3(1,0,1)
	along = along.normalized()
	var across := along.cross(Vector3.UP)
	var turn := Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var masts := {}
	tube(masts,foot+Vector3.UP*5.9,.165,11.8,"8f8b80")
	for h: float in [2.4,5.2,6.6,8.0]:
		tube(masts,foot+Vector3.UP*h,.178,.06,"6f6c64")
	for side: float in [-.42,.42]:
		tube(masts,foot+across*side+along*.05+Vector3.UP*8.55,.21,.72,"a5a59d")
		tube(masts,foot+across*side+along*.05+Vector3.UP*8.95,.14,.10,"7d7d76")
	finish_tubes(masts,16)
	piece(foot+Vector3.UP*8.16,Vector3(1.4,.08,.10),"74746d",turn)
	for h: float in [10.4,11.2]:
		piece(foot+Vector3.UP*h,Vector3(1.9,.08,.09),"74746d",turn)
		for x: float in [-.82,-.42,.42,.82]:
			piece(foot+across*x+Vector3.UP*(h+.10),Vector3(.06,.14,.06),"d8d5ca",turn)
	piece(low_foot+Vector3.UP*8.9,Vector3(1.9,.08,.09),"74746d",turn)
	for i in 9:
		piece(foot+across*(.21 if i%2 else -.21)+Vector3.UP*(2.0+i*.42),Vector3(.14,.025,.025),"5f5e58",turn)
	for item: Array in [[-.82,11.34,9.0,.35],[.42,11.34,9.0,.35],[.82,11.34,9.0,.35],[-.42,10.54,8.95,.42],[.1,7.4,7.1,.55],[-.1,6.9,6.6,.60]]:
		var from: Vector3 = foot+across*item[0]+Vector3.UP*item[1]
		var to: Vector3 = low_foot+across*item[0]+Vector3.UP*item[2]
		var prev := from
		for i in range(1,17):
			var t := i/16.
			var p: Vector3 = from.lerp(to,t)-Vector3.UP*4.*float(item[3])*t*(1.-t)
			span(prev,p,.022,.022,"2a2b2c")
			prev = p
	for s in 3:
		feet.append(foot)

# 선로 북쪽 비탈 위의 흰 담(N207·N219·N220). 주차장 끝을 받치는 담으로 읽었다. 높이는 추정이다.
func white_bank() -> void:
	const TOP := 10.22
	var foot := [Vector2(258.6,117.2),Vector2(264.0,119.9),Vector2(270.0,122.8),Vector2(276.0,125.9),Vector2(279.8,128.3)]
	var back := Vector2(-1.25,2.45)
	for i in foot.size()-1:
		var a: Vector2 = foot[i]
		var c: Vector2 = foot[i+1]
		prism([a+back,c+back,c,a],6.4,TOP,"2#e4e1d8")
		prism([a+back,c+back,c,a],TOP-.03,TOP+.03,"2#8f8c83")
		var from := Vector3(a.x,TOP,-a.y)
		var to := Vector3(c.x,TOP,-c.y)
		span(from+Vector3.UP*.10,to+Vector3.UP*.10,.34,.24,"8f8c83")
		# 빗물 자국과 이음매
		var along := (to-from).normalized()
		var out := along.cross(Vector3.UP)
		var turn := Basis(along,Vector3.UP,out)
		var count := floori(from.distance_to(to)/1.6)
		for k in count:
			var at := from+along*(.8+k*1.6)+out*.012
			piece(at-Vector3.UP*1.8,Vector3(.025,3.6,.01),"b9b5aa",turn)
			var drop := .35+.5*absf(sin(k*2.3+i))
			piece(at+along*(.5*sin(k*1.7))-Vector3.UP*drop*.5,Vector3(.10+.08*absf(cos(k*3.1)),drop,.012),"cbc7bb",turn)
