extends "res://world/districts/east/HighStreet.gd"
## N297 본통 서쪽 어귀. 골함석 3층집, 갈색 널벽집과 모르타르집, 노란 점자 줄.
## N297 카메라를 다시 맞추고(눈높이 2.05 m) 벽을 정면으로 펴서 칸을 쟀다. 골함석집의 전체 높이는 N293·N264 사진에서 쟀다.
## 간판은 크기와 자리를 사진에 맞추고 상호는 지어냈다.
const TIN := "6#586a7e"
const FLASH := "465361"
const BOARD := "3#5d3b2b"
const MORTAR := "2#b39a6d"
const RIB := "6#a5a397"
const CLOTHS := "8f7f52"
const YELLOW := "d9a520"
const BLUE := "2f5f9e"
# 육교 계단과 골함석집 사이의 나무 전봇대
const POLE := Vector2(260.1,-84.36)
# 점자 줄: 남쪽 집 앞에서 어귀를 가로질러 북쪽 모퉁이로
const GUIDE := [[Vector2(244.6,-62.55),Vector2(256.4,-67.5)],[Vector2(256.4,-67.5),Vector2(254.0,-73.6)]]

# 곧게 선 막대는 바라볼 방향이 없어 따로 놓는다.
func span(a: Vector3,c: Vector3,w: float,h: float,tint: String) -> void:
	var d := c-a
	if Vector2(d.x,d.z).length()<.001:
		piece((a+c)*.5,Vector3(w,absf(d.y),h),tint,wall.basis)
	else:
		super.span(a,c,w,h,tint)

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	for house: Dictionary in world.houses:
		if house.id=="B2491":
			tin_tower(house)
		elif house.id=="B2492":
			tin_shed(house)
			road_pole(height)
		elif house.id=="B2559":
			south_row(house)
	guide(height)

func posts(height: Callable) -> PackedVector3Array:
	var feet := PackedVector3Array()
	wall = Transform3D.IDENTITY
	var tubes := {}
	for flat: Vector2 in [Vector2(259.35,-75.05),Vector2(255.3,-64.6),Vector2(252.0,-72.3)]:
		var foot := Vector3(flat.x,height.call(flat),flat.y)
		if not is_finite(foot.y):
			push_error("[town] 본통 어귀 기둥 자리의 바닥 높이 없음 "+str(flat))
			continue
		feet.append(foot)
		var north: bool = flat.y< -70.
		column(tubes,foot,3.28+5.3-foot.y,Vector3(-ALONG.y,0,ALONG.x)*(1. if north else -1.))
	# 가게 앞 깃발 둘
	for item: Array in [[Vector2(255.95,-73.62),"d9527d","f1ece4","荷\n物\n預\nり"],[Vector2(259.95,-75.25),"b5342c","f1ece4","両\n替"]]:
		var flat: Vector2 = item[0]
		var y: float = height.call(flat)
		if not is_finite(y):
			push_error("[town] 본통 어귀 깃발 자리의 바닥 높이 없음 "+str(flat))
			continue
		feet.append(banner(tubes,Vector3(flat.x,y,flat.y),item[1],item[2],item[3]))
	feet.append_array(arch(tubes,height))
	feet.append(Vector3(POLE.x,height.call(POLE),POLE.y))
	finish_tubes(tubes,12)
	close("MouthPosts_")
	return feet

func banner(tubes: Dictionary,foot: Vector3,cloth: String,ink: String,words: String) -> Vector3:
	var x := Vector3(ALONG.x,0,ALONG.y)
	var n := Vector3(-ALONG.y,0,ALONG.x)
	var turn := Basis(x,Vector3.UP,n)
	piece(foot+Vector3.UP*.10,Vector3(.26,.20,.26),"b8b3a5",turn)
	tube(tubes,foot+Vector3.UP*1.32,.014,2.44,"e4e2da")
	span(foot+Vector3.UP*2.50,foot+x*.62+Vector3.UP*2.50,.018,.018,"e4e2da")
	piece(foot+x*.32+Vector3.UP*1.62,Vector3(.58,1.72,.012),cloth,turn)
	piece(foot+x*.32+Vector3.UP*2.44,Vector3(.60,.06,.016),ink,turn)
	var glyphs := words.count("\n")+1
	letter(words,foot+x*.32+n*.012+Vector3.UP*1.62,minf(.40,1.12/glyphs),ink,atan2(n.x,n.z),40.)
	return foot

# 어귀 한가운데에 세운 파란 아치 표지
func arch(tubes: Dictionary,height: Callable) -> PackedVector3Array:
	var flat := Vector2(252.9,-72.15)
	var y: float = height.call(flat)
	if not is_finite(y):
		push_error("[town] 본통 어귀 아치 자리의 바닥 높이 없음")
		return PackedVector3Array()
	var foot := Vector3(flat.x,y,flat.y)
	var x := Vector3(.78,0,-.62)
	var n := Vector3(.62,0,.78)
	var last := foot-x*.36+Vector3.UP*.04
	for i in 13:
		var t := PI*i/12.
		var q := foot-x*.36*cos(t)+Vector3.UP*(.55+.38*sin(t))
		span(last,q,.045,.045,BLUE)
		last = q
	span(last,foot+x*.36+Vector3.UP*.04,.045,.045,BLUE)
	for side: float in [-.36,.36]:
		span(foot+x*side-n*.26+Vector3.UP*.03,foot+x*side+n*.26+Vector3.UP*.03,.05,.05,BLUE)
	var turn := Basis(x,Vector3.UP,x.cross(Vector3.UP))
	piece(foot+Vector3.UP*.60,Vector3(.60,.36,.02),"e9e5d8",turn)
	piece(foot+Vector3.UP*.50,Vector3(.60,.14,.026),"c4552f",turn)
	return PackedVector3Array([foot-x*.36,foot,foot+x*.36])

func guide(height: Callable) -> void:
	for run: Array in GUIDE:
		var a: Vector2 = run[0]
		var c: Vector2 = run[1]
		var count := roundi(a.distance_to(c)/.3)
		var dir := (c-a).normalized()
		var turn := Basis(Vector3(dir.x,0,dir.y),Vector3.UP,Vector3(-dir.y,0,dir.x))
		for i in count:
			var flat := a+dir*(.15+i*.3)
			var y: float = height.call(flat)
			if not is_finite(y):
				continue
			var at := Vector3(flat.x,y+.016,flat.y)
			piece(at,Vector3(.292,.012,.292),YELLOW if i%5 else "cb9b24",turn)
			for k in 4:
				piece(at+turn.z*(-.108+k*.072)+Vector3.UP*.008,Vector3(.27,.008,.028),"e2b437",turn)
	close("Guide_")

# --- 골함석 3층집 --------------------------------------------------------

func sash(x: float,y: float,w: float,h: float,inside: String,panes:=2,frame:="8d8e86") -> void:
	b(x,y,.075,w+.12,h+.12,.05,frame)
	b(x,y,.095,w,h,.03,inside)
	for i in panes+1:
		b(x-w*.5+w*i/panes,y,.12,.045,h,.045,frame)
	for k: float in [-.5,.5]:
		b(x,y+k*h,.12,w+.04,.045,.05,frame)

func hooded(x: float,y: float,w: float,h: float) -> void:
	sash(x,y,w,h,PANE,2,"4d5459")
	# 유리 안쪽에 반쯤 내린 누런 가리개
	b(x-w*.24,y+h*.12,.115,w*.42,h*.70,.006,"6f6b58")
	b(x+w*.25,y+h*.28,.115,w*.40,h*.36,.006,"5f5d50")
	b(x,y+h*.5+.17,.21,w+.34,.04,.36,FLASH)
	b(x,y-h*.5-.08,.13,w+.16,.04,.14,FLASH)

func tin_tower(house: Dictionary) -> void:
	const TOP := 11.0
	const Z := 3.2
	# 본통 쪽
	var w := face(house,0,Z)
	b(w*.5,(TOP+2.62)*.5,.03,w+.06,TOP-2.62,.06,TIN)
	b(.26,1.24,.03,.58,2.80,.06,TIN)
	b((w+3.45)*.5+.02,1.24,.03,w-3.45+.04,2.80,.06,TIN)
	b(2.10,2.72,.12,3.10,.40,.16,"565d60")
	b(2.10,2.94,.12,3.14,.05,.18,FLASH)
	raised("しおみ荷物預り",2.12,2.72,.215,.22,"d8d3c2")
	# 표 파는 기계가 놓인 어두운 칸
	b(1.30,1.24,.012,1.50,2.78,.02,"191a1a")
	b(1.90,1.30,.05,.20,2.40,.02,"b09a35")
	b(1.46,1.10,.17,.68,1.80,.30,"d3cfc0")
	b(1.36,1.54,.325,.36,.44,.012,"2c4a5c")
	b(1.46,1.90,.325,.60,.12,.012,"7fa0b4")
	for i in 6:
		b(1.24+(i%3)*.13,1.20-.12*(i/3),.325,.09,.07,.012,["9aa39a","c9b36a","b5bdb6"][i%3])
	b(1.68,1.30,.325,.12,.44,.012,"8d8f89")
	b(1.44,.54,.325,.44,.16,.012,"3c3d3c")
	shutter(2.05,1.40,.0,2.12,"0#6d6555",.05)
	# 2층: 갈색 가림 창살과 누렇게 바랜 넓은 창
	sash(2.12,5.25,1.80,1.50,"7a6a42",3)
	b(2.12,5.25,.114,1.78,.03,.03,"8d8e86")
	b(.61,5.92,.30,1.14,.06,.54,"352620")
	b(.61,4.38,.30,1.14,.06,.54,"352620")
	b(.61,5.15,.10,1.08,1.54,.02,"211a17")
	for i in 12:
		b(.07+i*.098,5.15,.55,.048,1.58,.03,"4a342a")
	for i in 5:
		b(.045,5.15,.10+i*.11,.03,1.58,.05,"4a342a")
		b(1.175,5.15,.10+i*.11,.03,1.58,.05,"4a342a")
	hooded(2.75,8.85,1.10,.92)
	bar(Vector3(w-.18,.1,.13),Vector3(w-.18,TOP,.13),.07,"5f676c")
	close("TinFront_")
	# 도로 쪽. 골함석이 땅까지 내려온다(N268 H090·H135).
	w = face(house,1,Z)
	b(w*.5,(TOP-.45)*.5,.05,w+.10,TOP+.45,.10,TIN)
	b(w*.5,2.72,.105,w+.10,.025,.02,FLASH)
	for y: float in [1.12,2.10]:
		b(w-.62,y,.105,.72,.02,.02,FLASH)
	for x: float in [w-.98,w-.26]:
		b(x,.98,.105,.018,2.24,.02,FLASH)
	b(w-.36,1.06,.13,.05,.16,.05,"8a9094")
	b(.42,.62,.13,.14,.10,.07,"c3c6c4")
	for y: float in [5.45,8.75]:
		hooded(w-.98,y,.86,1.05)
	bar(Vector3(.05,4.05,.09),Vector3(w,4.05,.09),.035,FLASH)
	b(.62,4.32,.12,.34,.20,.16,"8a9094")
	close("TinRoad_")
	w = face(house,2,Z)
	b(w*.5,(TOP-.45)*.5,.05,w+.10,TOP+.45,.10,TIN)
	b(w*.5,2.72,.105,w+.08,.025,.02,FLASH)
	bar(Vector3(0,4.05,.13),Vector3(w,4.02,.13),.045,FLASH)
	bar(Vector3(.12,3.86,.12),Vector3(w,3.90,.12),.022,"2f3336")
	# 계량기와 배관, 포개 둔 검은 상자
	b(w*.70,1.72,.17,.24,.36,.16,"4b545b")
	b(w*.70,1.78,.255,.13,.13,.012,"8b979c")
	bar(Vector3(w*.70,1.92,.12),Vector3(w*.70,4.02,.12),.022,FLASH)
	bar(Vector3(w*.46,.15,.12),Vector3(w*.46,1.72,.12),.028,FLASH)
	for i in 7:
		b(w*.26,.06+i*.075,.34,.62,.062,.40,"24282b")
		b(w*.26,.06+i*.075,.545,.50,.022,.012,"15181a")
	b(.62,1.62,.112,.40,.16,.012,"d2c7a8")
	paint("霧屋倉庫",.62,1.62,.122,.080,"3b3a36")
	for y: float in [5.75,8.95]:
		hooded(w*.5,y,1.05,.62)
	close("TinNorth_")
	w = face(house,3,Z)
	b(w*.5,(TOP+2.6)*.5,.03,w+.06,TOP-2.6,.06,TIN)
	close("TinEast_")
	# 지붕 바닥과 비어 있는 철틀
	var tip: Array[Vector3] = []
	for i in 4:
		tip.append(Vector3(house.poly[i][0],Z+TOP,-float(house.poly[i][1])))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in [0,1,2,0,2,3]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(tip[k])
	var node := MeshInstance3D.new()
	node.name = "TinRoof"
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6b6f6e")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	add_child(node)
	wall = Transform3D.IDENTITY
	var up := Vector3.UP*1.55
	for i in 4:
		var p := tip[i]
		var q := tip[(i+1)%4]
		span(p,p+up,.07,.07,"77828a")
		span(p+up,q+up,.07,.07,"77828a")
		span(p+up*.5,q+up*.5,.04,.04,"77828a")
		span(p+Vector3.UP*.04,q+Vector3.UP*.04,.14,.10,FLASH)
		for k in range(1,5):
			var m := p.lerp(q,k/5.)
			span(m,m+up,.04,.04,"77828a")
	for k in range(1,6):
		span(tip[0].lerp(tip[1],k/6.)+up,tip[3].lerp(tip[2],k/6.)+up,.045,.045,"77828a")
	for k in range(1,5):
		span(tip[1].lerp(tip[2],k/5.)+up,tip[0].lerp(tip[3],k/5.)+up,.04,.04,"77828a")
	close("TinFrame_")

# --- 남쪽: 갈색 널벽집, 모르타르집, 세로 살 가림벽 --------------------------

func south_row(house: Dictionary) -> void:
	var w := face(house,2,3.08)
	var top := 6.75
	# 갈색 널벽집
	var m := 3.0
	b(m*.5,(top+3.6)*.5,.07,m,top-3.6,.14,BOARD)
	b(m*.5,3.18,.10,m,.92,.12,RIB)
	b(m*.5,3.67,.13,m+.02,.05,.20,"5a3a2b")
	b(m*.5,2.58,.10,m,.24,.14,"2#b8a888")
	b(m*.5,1.24,.04,m,2.52,.08,"2#a89a7e")
	b(m*.5,.34,.055,m,.72,.09,"5#7d4a38")
	shutter(.12,1.05,.05,2.20,STEEL,.09)
	b(1.52,2.26,.09,.36,.32,.04,PANE)
	for i in 4:
		b(1.40+i*.08,2.26,.12,.022,.32,.02,"8f918b")
	shutter(1.80,1.05,.05,2.20,"0#8d877a",.09)
	window(1.42,5.40,2.80,1.40,4)
	b(1.20,6.52,.18,2.60,.42,.06,"5f2f33")
	paint("はなむら洋裁",1.20,6.52,.215,.27,"c9a873")
	# 모르타르집: 넓은 창과 검은 간판
	var x0 := m
	var x1 := w
	var c := (x0+x1)*.5
	var ww := x1-x0
	b(c,(top+2.6)*.5,.06,ww,top-2.6,.12,MORTAR)
	b(c,1.30,.03,ww,2.64,.06,"2#8d7c60")
	window(4.62,5.30,2.95,1.44,3)
	b(4.72,4.00,.19,3.20,.88,.12,"2a2725")
	paint("音楽喫茶　坂のうた",4.60,4.10,.256,.29,"ddd2bd")
	paint("２Ｆ",6.08,3.72,.256,.16,"c9874a")
	b(4.90,3.05,.23,3.66,.86,.12,"343230")
	paint("中華そば　満天丸",4.86,3.06,.296,.42,"ece6d8")
	b(7.06,3.06,.21,.62,.80,.12,"b3a78f")
	paint("貸し\n稽古場",7.06,3.06,.276,.17,"4a4038")
	for x: float in [3.05,6.75]:
		bar(Vector3(x,3.86,.12),Vector3(x+.25,4.02,.62),.022,IRON)
		b(x+.25,4.02,.64,.14,.08,.14,IRON)
	b(6.86,5.92,.26,.52,.34,.34,"5d594f")
	bar(Vector3(7.25,.2,.17),Vector3(7.27,6.6,.17),.05,"8a7f69")
	# 라멘집 문간: 붉은 안쪽 벽과 짧은 천
	b(4.78,1.24,.07,3.16,2.46,.02,"5b2019")
	b(4.78,1.06,.10,2.96,2.10,.02,"3a2a22")
	for i in 5:
		b(3.32+i*.73,1.06,.125,.05,2.10,.04,"6d4a35")
	b(4.78,1.92,.13,2.96,.04,.03,"6d4a35")
	for i in 7:
		b(3.60+i*.40,2.18,.20,.38,.46,.012,"a4342a" if i%2 else "8f2b24")
		if i%2:
			paint(["中","華","丸"][i/2],3.60+i*.40,2.18,.21,.24,"ece6d8")
	b(4.78,2.44,.20,3.10,.03,.03,"8a6b4a")
	shutter(6.42,.94,.05,2.36,STEEL,.075)
	for x: float in [.05,m]:
		bar(Vector3(x,.05,.18),Vector3(x,top,.18),.07,"7d786b")
	b(w*.5,top-.04,.16,w+.10,.10,.30,"4b4a45")
	close("SouthRow_")

func window(x: float,y: float,w: float,h: float,panes: int) -> void:
	b(x,y,.15,w+.12,h+.12,.05,"c9c3b2")
	b(x,y,.17,w,h,.03,CLOTHS)
	for i in panes+1:
		b(x-w*.5+w*i/panes,y,.195,.045,h,.04,"b9b5a8")
	b(x,y-h*.5-.07,.22,w+.18,.05,.16,"8d887b")

# 골함석집 동쪽의 낮은 집. 큰길 쪽 벽만 N268 H045·H090 사진에서 읽었다.
func tin_shed(house: Dictionary) -> void:
	const TOP := 5.2
	var w := face(house,3,3.35)
	b(w*.5+.35,TOP*.5-.1,.03,w-.66,TOP+.2,.06,TIN)
	# 동쪽 모서리에는 누렇게 바랜 옛 벽이 남아 있다.
	b(.35,TOP*.5-.1,.035,.74,TOP+.2,.07,MORTAR)
	b(w*.5,TOP+.02,.12,w+.16,.26,.24,"3#6b5541")
	b(w*.5,TOP+.17,.16,w+.22,.05,.34,"33363a")
	coffee(1.38,2.5)
	# 옛 간판 틀에 단 霧屋 판
	b(2.72,3.72,.36,3.50,1.30,.04,"d9c79f")
	b(2.72,3.72,.355,3.60,1.40,.03,"4a3429")
	paint("霧 屋 珈 琲",2.72,3.90,.386,.56,"3a2c24")
	paint("自家焙煎　中古カメラ",2.72,3.34,.386,.23,"6b3d2b")
	for y: float in [2.82,4.62]:
		bar(Vector3(.10,y,.34),Vector3(4.55,y,.34),.05,"dfe1de")
	for x: float in [.10,1.05,2.10,3.35,4.55]:
		b(x,3.72,.34,.05,1.85,.05,"dfe1de")
	for x: float in [.10,2.10,4.55]:
		for y: float in [2.82,4.62]:
			bar(Vector3(x,y,.06),Vector3(x,y,.34),.04,"b9bcb8")
	# 처마에서 내려오는 물받이 관
	bar(Vector3(.82,5.02,.10),Vector3(1.25,5.02,.10),.10,"cfd2ce")
	bar(Vector3(.82,0,.10),Vector3(.82,5.0,.10),.09,"5f6970")
	cooler(4.2,4.95,.24)
	b(4.72,1.75,.13,.34,.42,.18,"3f474c")
	bar(Vector3(4.72,1.95,.10),Vector3(4.72,5.0,.10),.03,"33383b")
	for x: float in [.38,.66]:
		b(x,.50,.24,.25,1.0,.25,"a8aca9")
		b(x,1.04,.24,.12,.09,.12,"7d8380")
	close("TinShed_")

func road_pole(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var foot := Vector3(POLE.x,height.call(POLE),POLE.y)
	if not is_finite(foot.y):
		push_error("[town] 골함석집 옆 전봇대 자리의 바닥 높이 없음")
		return
	var tubes := {}
	for i in 5:
		tube(tubes,foot+Vector3.UP*(1.+i*2.),.15-i*.011,2.03,"544c43")
	finish_tubes(tubes,14)
	var top := foot+Vector3.UP*9.6
	piece(top,Vector3(.09,.09,1.3),"4b4640")
	# 서쪽 어귀 전봇대로 이어지는 전선
	var next := Vector3(248.95,3.1+10.35,-63.35)
	for k: float in [-.5,.0,.5]:
		var a := top+Vector3(0,.12,k)
		var c := next+Vector3(k,0,0)
		var last := a
		for i in range(1,13):
			var t := i/12.
			var q := a.lerp(c,t)-Vector3.UP*sin(PI*t)*.7
			span(last,q,.024,.024,"2a2b2c")
			last = q
	# 그 아래에 겹쳐 지나가는 굵은 통신선 두 가닥
	for item: Array in [[1.75,.050,.95],[2.35,.036,1.25]]:
		var a := top-Vector3.UP*(item[0] as float)
		var c := next-Vector3.UP*(3.4+(item[0] as float)*.5)
		var last := a
		for i in range(1,13):
			var t := i/12.
			var q := a.lerp(c,t)-Vector3.UP*sin(PI*t)*(item[2] as float)
			span(last,q,item[1],item[1],"232425")
			last = q
	close("RoadPole_")

# 霧屋의 길가 커피 창. 사진의 셔터 칸을 반쯤 걷어 올린 모습이다.
func coffee(x: float,w: float) -> void:
	const WOOD := "684836"
	const DARK := "392d26"
	const CREAM := "e6dcc4"
	var c := x+w*.5
	for side: float in [0.,w]:
		b(x+side,1.26,.095,.055,2.52,.075,"77756b")
	b(c,2.33,.075,w-.05,.38,.03,SHUTTER)
	b(c,2.15,.10,w-.06,.05,.05,"6e6d65")
	b(c,2.65,.12,w+.06,.27,.17,PIPE)
	for i in 11:
		b(x+w*(i+.5)/11,.42,.085,w/11-.012,.84,.05,WOOD if i%3 else "76543d")
	b(c,1.48,.065,w-.08,1.28,.02,"2f2620")
	# 안쪽 선반과 원두 통
	b(c,1.62,.10,w-.2,.03,.06,WOOD)
	for i in 9:
		b(x+.28+i*.243,1.71,.10,.13,.15,.05,["955738","836144","745341","4c5a4a"][i%4])
		b(x+.28+i*.243,1.80,.10,.10,.03,.05,"ae8655")
	for i in 5:
		b(x+w*i/4.,1.48,.155,.05,1.30,.05,DARK)
	b(c,.87,.25,w+.10,.06,.42,WOOD)
	b(c,.83,.45,w+.10,.10,.02,DARK)
	# 짧은 천과 차림표
	b(c,2.10,.21,w-.05,.025,.025,DARK)
	for i in 5:
		b(x+.25+i*.50,1.93,.21,.485,.32,.012,"345558")
	paint("喫　茶　・　珈　琲",c,1.93,.222,.17,CREAM)
	b(x+w-.34,1.28,.18,.44,.62,.03,"243737")
	paint("ブレンド\nアイス珈琲\nトースト",x+w-.34,1.28,.20,.075,CREAM)
	# 놓아 둔 잔과 원두 가는 기계
	var tubes := {}
	var saved := wall
	var at := func(px: float,py: float,pz: float) -> Vector3: return saved*Vector3(px,py,pz)
	wall = Transform3D.IDENTITY
	for item: Array in [[.42,CREAM],[.66,"b56646"]]:
		tube(tubes,at.call(x+item[0],.907,.30),.085,.014,CREAM)
		tube(tubes,at.call(x+item[0],.955,.30),.045,.08,item[1])
		tube(tubes,at.call(x+item[0],.996,.30),.038,.004,DARK)
	tube(tubes,at.call(x+1.05,1.0,.27),.07,.20,"745341")
	tube(tubes,at.call(x+1.05,1.13,.27),.085,.07,"ae8655")
	finish_tubes(tubes,16)
	wall = saved
	bar(Vector3(x+1.05,1.18,.27),Vector3(x+1.19,1.20,.27),.018,DARK)
	# 창 안에서 새어 나오는 등불
	var lamp := OmniLight3D.new()
	lamp.position = wall*Vector3(c,1.85,.55)
	lamp.light_color = Color("ffdc9c")
	lamp.light_energy = .8
	lamp.omni_range = 2.2
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 20.
	lamp.distance_fade_length = 8.
	add_child(lamp)
