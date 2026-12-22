extends "res://world/districts/east/HighStreet.gd"
## N297 본통 서쪽 어귀. 골함석 3층집, 갈색 널벽집과 모르타르집, 노란 점자 줄.
## 칸과 높이는 N297 수평 사진, 골함석집의 전체 높이는 N293·N264 사진에서 쟀다. 간판은 크기와 자리만 맞추고 글자는 비운다.
const TIN := "6#59626a"
const FLASH := "4a5258"
const BOARD := "3#74462f"
const MORTAR := "2#b39a6d"
const RIB := "6#a5a397"
const CLOTHS := "8f7f52"
const YELLOW := "d9a520"
const BLUE := "2f5f9e"
# 육교 계단과 골함석집 사이의 나무 전봇대
const POLE := Vector2(260.1,-84.36)
# 점자 줄: 남쪽 집 앞에서 어귀를 가로질러 북쪽 모퉁이로
const GUIDE := [[Vector2(254.35,-65.0),Vector2(256.75,-66.0)],[Vector2(256.75,-66.0),Vector2(254.45,-72.35)]]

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
	for flat: Vector2 in [Vector2(259.62,-74.72),Vector2(257.25,-65.62),Vector2(253.95,-71.75)]:
		var foot := Vector3(flat.x,height.call(flat),flat.y)
		if not is_finite(foot.y):
			push_error("[town] 본통 어귀 기둥 자리의 바닥 높이 없음 "+str(flat))
			continue
		feet.append(foot)
		var north: bool = flat.y< -70.
		column(tubes,foot,3.28+5.3-foot.y,Vector3(-ALONG.y,0,ALONG.x)*(1. if north else -1.))
	# 가게 앞 깃발 둘
	for item: Array in [[Vector2(256.55,-73.35),"d9527d","f1ece4"],[Vector2(260.35,-75.0),"b5342c","f1ece4"]]:
		var flat: Vector2 = item[0]
		var y: float = height.call(flat)
		if not is_finite(y):
			push_error("[town] 본통 어귀 깃발 자리의 바닥 높이 없음 "+str(flat))
			continue
		feet.append(banner(tubes,Vector3(flat.x,y,flat.y),item[1],item[2]))
	feet.append_array(arch(tubes,height))
	feet.append(Vector3(POLE.x,height.call(POLE),POLE.y))
	finish_tubes(tubes,12)
	close("MouthPosts_")
	return feet

func banner(tubes: Dictionary,foot: Vector3,cloth: String,ink: String) -> Vector3:
	var x := Vector3(ALONG.x,0,ALONG.y)
	var n := Vector3(-ALONG.y,0,ALONG.x)
	var turn := Basis(x,Vector3.UP,n)
	piece(foot+Vector3.UP*.10,Vector3(.26,.20,.26),"b8b3a5",turn)
	tube(tubes,foot+Vector3.UP*1.32,.014,2.44,"e4e2da")
	span(foot+Vector3.UP*2.50,foot+x*.62+Vector3.UP*2.50,.018,.018,"e4e2da")
	piece(foot+x*.32+Vector3.UP*1.62,Vector3(.58,1.72,.012),cloth,turn)
	piece(foot+x*.32+Vector3.UP*2.44,Vector3(.60,.06,.016),ink,turn)
	piece(foot+x*.32+Vector3.UP*1.06,Vector3(.46,.44,.018),ink,turn)
	return foot

# 어귀 한가운데에 세운 파란 아치 표지
func arch(tubes: Dictionary,height: Callable) -> PackedVector3Array:
	var flat := Vector2(254.12,-70.55)
	var y: float = height.call(flat)
	if not is_finite(y):
		push_error("[town] 본통 어귀 아치 자리의 바닥 높이 없음")
		return PackedVector3Array()
	var foot := Vector3(flat.x,y,flat.y)
	var x := Vector3(ALONG.y,0,-ALONG.x)
	var n := Vector3(ALONG.x,0,ALONG.y)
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

func sash(x: float,y: float,w: float,h: float,inside: String,panes:=2) -> void:
	b(x,y,.075,w+.12,h+.12,.05,"70726c")
	b(x,y,.095,w,h,.03,inside)
	for i in panes+1:
		b(x-w*.5+w*i/panes,y,.12,.045,h,.045,"8d8e86")
	for k: float in [-.5,.5]:
		b(x,y+k*h,.12,w+.04,.045,.05,"8d8e86")

func hooded(x: float,y: float,w: float,h: float) -> void:
	sash(x,y,w,h,"6f7c80")
	b(x,y+h*.5+.17,.21,w+.34,.04,.36,FLASH)
	b(x,y-h*.5-.08,.13,w+.16,.04,.14,FLASH)

func tin_tower(house: Dictionary) -> void:
	const TOP := 11.0
	const Z := 3.2
	# 본통 쪽
	var w := face(house,0,Z)
	b(w*.5,(TOP+2.62)*.5,.03,w+.06,TOP-2.62,.06,TIN)
	b(.27,1.24,.03,.60,2.80,.06,TIN)
	b(w-.22,1.24,.03,.50,2.80,.06,TIN)
	b(w*.5,2.86,.09,w+.10,.50,.10,"565d60")
	b(w*.5,3.13,.12,w+.14,.05,.18,FLASH)
	# 표 파는 기계가 놓인 어두운 칸
	b(1.10,1.24,.012,1.10,2.78,.02,"191a1a")
	b(1.52,1.30,.05,.12,2.40,.02,"b09a35")
	b(1.02,.98,.17,.74,1.84,.30,"d3cfc0")
	b(.90,1.42,.325,.40,.44,.012,"2c4a5c")
	b(.90,1.74,.325,.56,.12,.012,"7fa0b4")
	for i in 6:
		b(.78+(i%3)*.13,1.08-.12*(i/3),.325,.09,.07,.012,["9aa39a","c9b36a","b5bdb6"][i%3])
	b(1.26,1.18,.325,.12,.44,.012,"8d8f89")
	b(.98,.42,.325,.44,.16,.012,"3c3d3c")
	shutter(1.70,1.80,.0,2.48,STEEL,.075)
	# 2층: 갈색 가림 창살과 누렇게 바랜 넓은 창
	sash(2.62,5.92,1.72,1.50,CLOTHS,3)
	b(2.62,5.92,.114,1.70,.03,.03,"8d8e86")
	b(.66,6.02,.30,1.34,.06,.54,"352620")
	b(.66,5.30,.30,1.34,.06,.54,"352620")
	b(.66,5.66,.10,1.26,.70,.02,"211a17")
	for i in 12:
		b(.02+i*.1165,5.66,.55,.055,.74,.03,"4a342a")
	for i in 5:
		b(-.005,5.66,.10+i*.11,.03,.74,.05,"4a342a")
		b(1.325,5.66,.10+i*.11,.03,.74,.05,"4a342a")
	hooded(2.75,8.85,1.10,.92)
	bar(Vector3(w-.18,.1,.13),Vector3(w-.18,TOP,.13),.07,"5f676c")
	close("TinFront_")
	# 도로 쪽. 아래는 원래의 판화 진열장이다.
	w = face(house,1,Z)
	b(w*.5,(TOP+2.84)*.5,.03,w+.06,TOP-2.84,.06,TIN)
	b(w*.5,2.86,.10,w+.10,.05,.20,FLASH)
	for y: float in [5.45,8.75]:
		hooded(w-.98,y,.86,1.05)
	bar(Vector3(.05,4.05,.09),Vector3(w,4.05,.09),.035,FLASH)
	b(.62,4.32,.12,.34,.20,.16,"8a9094")
	close("TinRoad_")
	w = face(house,2,Z)
	b(w*.5,(TOP+2.84)*.5,.03,w+.06,TOP-2.84,.06,TIN)
	b(w*.5,2.86,.08,w+.08,.05,.16,FLASH)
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
	var m := 2.74
	b(m*.5,(top+3.5)*.5,.07,m,top-3.5,.14,BOARD)
	b(m*.5,3.22,.10,m,.66,.12,RIB)
	b(m*.5,3.57,.13,m+.02,.05,.20,"5a3a2b")
	b(m*.5,2.72,.06,m,.36,.12,"2#b8a888")
	b(m*.5,1.27,.04,m,2.58,.08,"2#a89a7e")
	b(m*.5,.34,.055,m,.72,.09,"5#9a4b30")
	shutter(.20,1.12,.05,2.30,STEEL,.09)
	b(1.86,1.88,.09,.62,.30,.04,PANE)
	for i in 6:
		b(1.60+i*.105,1.88,.12,.022,.30,.02,"8f918b")
	b(2.42,1.12,.09,.52,2.12,.05,"57483b")
	b(2.42,1.55,.12,.36,.80,.02,"7a8583")
	window(1.50,4.66,1.98,1.02,4)
	b(1.36,5.98,.18,1.92,.66,.06,"5f2f33")
	# 모르타르집: 넓은 창과 검은 간판 두 장
	var x0 := m
	var x1 := 5.92
	var c := (x0+x1)*.5
	var ww := x1-x0
	b(c,(top+2.6)*.5,.06,ww,top-2.6,.12,MORTAR)
	b(c,1.30,.03,ww,2.64,.06,"2#8d7c60")
	window(x0+1.30,4.86,2.16,1.14,2)
	b(x0+1.45,3.82,.19,2.66,.70,.12,"2a2725")
	b(x0+1.52,3.16,.23,2.86,.58,.12,"343230")
	for x: float in [x0+.5,x0+2.5]:
		bar(Vector3(x,4.30,.12),Vector3(x,4.42,.62),.022,IRON)
		b(x,4.38,.64,.12,.07,.14,IRON)
	b(x1-.34,5.62,.26,.30,.22,.34,"6e6a5e")
	# 라멘집 문간: 붉은 안쪽 벽과 짧은 천
	b(x0+1.28,1.24,.07,2.02,2.46,.02,"5b2019")
	b(x0+1.28,1.06,.10,1.86,2.10,.02,"3a2a22")
	for i in 4:
		b(x0+.36+i*.615,1.06,.125,.05,2.10,.04,"6d4a35")
	b(x0+1.28,1.92,.13,1.86,.04,.03,"6d4a35")
	for i in 5:
		b(x0+.52+i*.38,2.18,.20,.36,.46,.012,"a4342a" if i%2 else "8f2b24")
	b(x0+1.28,2.44,.20,2.02,.03,.03,"8a6b4a")
	shutter(x0+2.42,ww-2.48,.05,2.36,STEEL,.075)
	# 옆집의 세로 살 가림벽과 비스듬한 기둥
	var r := (x1+w)*.5
	var rw := w-x1
	b(r,(top+2.2)*.5,.05,rw,top-2.2,.10,"4#6a3324")
	b(r,1.10,.04,rw,2.24,.08,"2#d7d2c4")
	b(r,2.26,.12,rw,.10,.16,"4b3526")
	b(x1+.52,1.02,.09,.80,1.98,.03,"a98458")
	b(x1+.52,1.02,.11,.03,1.98,.02,"6d4a35")
	b(x1+.80,1.05,.13,.035,.30,.05,IRON)
	bar(Vector3(w-.12,.0,.20),Vector3(x1+.78,top-1.6,.20),.22,"a88f68")
	for x: float in [.05,m,x1]:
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
	shutter(1.38,2.5,.0,2.52,SHUTTER,.075)
	# 글자 없는 옛 간판 틀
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
	for k: float in [-.5,.5]:
		var a := top+Vector3(0,.12,k)
		var c := next+Vector3(k,0,0)
		var last := a
		for i in range(1,13):
			var t := i/12.
			var q := a.lerp(c,t)-Vector3.UP*sin(PI*t)*.7
			span(last,q,.024,.024,"2a2b2c")
			last = q
	close("RoadPole_")
