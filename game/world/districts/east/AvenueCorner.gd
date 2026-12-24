extends "res://world/districts/east/AvenueShops.gd"
## 건널목 건너편 샛길 모퉁이. N190·N187·N186·N182·N184 사진에서 읽었다. 높이와 깊이는 추정이다.
## 주차 칸과 흰 가드레일, 전봇대다. 설계 사무소·신문 보급소·검은 널벽 박공집·점자 블록은 CornerBlocks.gd가 짓는다.
## 동쪽 유료 주차장(うしお不動産 관리)과 그 뒤 벽돌색 5층 건물은 N181·N177·N173에서 읽었다.
## 옛 B2522·B2533·B2534를 헐고 B2532의 앞쪽과 B2521의 북쪽 날개는 새 벽으로 감싼다. 벽 제거는 tools/world/avenue_corner.py가 맡는다.
var gear: HareStreetProps

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	gear = HareStreetProps.new()
	gear.name = "CornerGear"
	add_child(gear)
	yard()
	yard_lip(height)
	parking(height)
	brick_tower()
	wall = Transform3D.IDENTITY
	road_mark()
	pavement_marks(height)
	road_poles(height)
	gear.finish()
	close("CornerSmall_")
	# 설계 사무소와 신문 보급소, 선로 건너 석축은 깎은 부재로 따로 짓는다.
	var blocks := preload("res://world/districts/east/CornerBlocks.gd").new()
	blocks.name = "CornerBlocks"
	add_child(blocks)
	blocks.build(_world,village,height)
	feet.append_array(blocks.feet)

# 벽면 좌표의 볼록한 윤곽을 앞에서 뒤로 밀어낸 덩어리
func extrude(points: Array,front: float,back: float,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	# 엔진은 시계 방향으로 감긴 면을 앞으로 본다. 법선과 감는 방향이 어긋나면 검게 얼룩진다.
	var put := func(p: Array,normal: Vector3) -> void:
		var turned: Array = p if (p[1]-p[0]).cross(p[2]-p[0]).dot(normal)<0. else [p[0],p[2],p[1]]
		st.set_normal(normal)
		for v: Vector3 in turned:
			st.add_vertex(v)
	for z: float in [front,back]:
		for i in range(1,n-1):
			put.call([0,i,i+1].map(func(k: int) -> Vector3: return Vector3(points[k].x,points[k].y,z)),Vector3.BACK if z==front else Vector3.FORWARD)
	for i in n:
		var a: Vector2 = points[i]
		var c: Vector2 = points[(i+1)%n]
		var u := (c-a).normalized()
		var side := Vector3(u.y,-u.x,0)
		var q := [Vector3(a.x,a.y,front),Vector3(c.x,c.y,front),Vector3(c.x,c.y,back),Vector3(a.x,a.y,back)]
		put.call([q[0],q[1],q[2]],side)
		put.call([q[0],q[2],q[3]],side)
	var mat := part_material(tint).duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.name = "Extruded"
	body.mesh = st.commit()
	body.material_override = mat
	body.transform = wall
	add_child(body)

# 주차 칸 북쪽 테두리와 차도 사이의 콘크리트 턱받이. 솟아 보이던 맨땅을 덮고 길 높이로 완만하게 내려간다.
func yard_lip(height: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var cells := []
	for i in 25:
		var x := lerpf(309.75,314.0,i/24.)
		var row := []
		# 가운데가 길 쪽으로 가장 넓다.
		var reach := .10+.82*pow(sin(PI*clampf((x-309.6)/4.5,0.,1.)),.5)
		for j in 7:
			var y := lerpf(113.42,113.50+reach,j/6.)
			var h: float = height.call(Vector2(x,-y))
			h = h if is_finite(h) else 4.05
			row.append(Vector3(x,maxf(h+.018,[4.158,4.158,4.158,4.158,4.150,4.115][j]) if j<6 else h+.004,-y))
		cells.append(row)
	for i in 24:
		for j in 6:
			for k: Array in [[i,j],[i,j+1],[i+1,j+1],[i,j],[i+1,j+1],[i+1,j]]:
				var p: Vector3 = cells[k[0]][k[1]]
				st.set_uv(Vector2(p.x,-p.z))
				st.add_vertex(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color(.74,.76,.76)
	mat.uv1_scale = Vector3.ONE*.6
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lip := MeshInstance3D.new()
	lip.name = "ParkingLip"
	lip.mesh = st.commit()
	lip.material_override = mat
	add_child(lip)

# 박공집 앞 주차 칸과 珠算 교실 건물의 갈색 골판 옆벽
func yard() -> void:
	var lot_edge := [Vector2(307.85,112.15),Vector2(310.72,107.55),Vector2(314.85,109.45),Vector2(313.05,113.55),Vector2(310.6,113.6)]
	var level := func(p: Vector2) -> float: return lerpf(3.86,4.14,clampf((p.y-107.6)/5.6,0.,1.))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(1,lot_edge.size()-1):
		for k: int in [0,i,i+1]:
			var p: Vector2 = lot_edge[k]
			st.set_uv(p)
			st.add_vertex(Vector3(p.x,level.call(p)+.015,-p.y))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color(.40,.39,.37)
	mat.uv1_scale = Vector3.ONE*.6
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var floor_plate := MeshInstance3D.new()
	floor_plate.name = "ParkingLot"
	floor_plate.mesh = st.commit()
	floor_plate.material_override = mat
	add_child(floor_plate)
	for i in lot_edge.size():
		var p: Vector2 = lot_edge[i]
		var q: Vector2 = lot_edge[(i+1)%lot_edge.size()]
		if i in [0,1]:
			continue
		span(Vector3(p.x,level.call(p)-.10,-p.y),Vector3(q.x,level.call(q)-.10,-q.y),.14,.24,"8f8b80")
	face({"poly":[[310.62,107.62],[314.80,109.50]]},0,3.98)
	low()
	for p: Vector3 in [Vector3(1.7,0,1.2),Vector3(3.0,0,1.2),Vector3(1.7,0,2.4),Vector3(3.0,0,2.4),Vector3(1.7,0,3.7),Vector3(3.0,0,3.7),Vector3(2.35,0,3.9),Vector3(2.35,0,1.0)]:
		feet.append(wall*p)
	close("CornerYard_")

# 베이지색 건물 동쪽의 유료 주차장. 동쪽 끝은 구릿빛 삼층집(BronzeRow.gd)의 옆벽이다.
const LOT := [Vector2(333.75,124.1),Vector2(344.72,129.05),Vector2(347.72,122.75),Vector2(347.65,121.05),Vector2(344.7,119.0),Vector2(339.7,116.7),Vector2(336.2,118.9)]
const LOT_LEVEL := 4.50
func parking(height: Callable) -> void:
	prism(LOT,3.4,LOT_LEVEL,"2#5b5954")
	var w := face({"poly":[[LOT[0].x,LOT[0].y],[LOT[1].x,LOT[1].y]]},0,LOT_LEVEL)
	low()
	b(w*.5,-.03,.12,w,.10,.30,"8a867b")
	for i in 2:
		b(2.6*i+.9,.012,-3.6,.10,.012,4.2,"d3d2ca")
	for p: Vector3 in [Vector3(1.9,0,-1.6),Vector3(1.9,0,-3.4),Vector3(2.5,0,-2.5),Vector3(1.4,0,-2.5)]:
		feet.append(wall*p)
	# 아래의 칸과 안내판은 옛 동쪽 끝에서 x를 잰다. z는 길 쪽이다.
	face({"poly":[[LOT[0].x,LOT[0].y],[340.9,127.3]]},0,LOT_LEVEL)
	low()
	for i in 3:
		b(2.6*i+1.1,.012,-6.0,.10,.012,4.2,"d3d2ca")
	b(3.7,.012,-3.9,5.4,.012,.10,"d3d2ca")
	for p: Vector3 in [Vector3(2.4,0,-4.6),Vector3(2.0,0,-5.4),Vector3(2.8,0,-5.4),Vector3(2.4,0,-6.6),Vector3(5.0,0,-4.7),Vector3(4.6,0,-5.5),Vector3(5.4,0,-5.5),Vector3(4.3,0,-1.6),Vector3(4.9,0,-1.2),Vector3(4.9,0,-2.0),Vector3(5.7,0,-1.2),Vector3(5.7,0,-2.0),Vector3(6.6,0,-1.6)]:
		feet.append(wall*p)
	# 파란 안내판
	for x: float in [6.15,7.45]:
		b(x,1.2,-3.35,.07,2.4,.07,"8d9192")
		feet.append(wall*Vector3(x,0,-3.35))
	b(6.8,2.35,-3.30,2.0,1.35,.05,"234a93")
	b(6.8,2.35,-3.33,2.06,1.41,.04,"d9dcdc")
	block("月極駐車場",6.8,2.72,-3.26,.32,"f0f1ee",6)
	block("うしお不動産",6.8,2.28,-3.26,.27,"f0f1ee",5)
	block("空きあり",6.8,1.90,-3.26,.20,"f3d35a",4)
	close("ParkingLot_")
	# 뒤쪽 끝의 낮은 담과 옆 건물의 갈색 골판 창고
	face({"poly":[[LOT[6].x,LOT[6].y],[LOT[5].x,LOT[5].y]]},0,LOT_LEVEL)
	low()
	b(2.0,.55,-.05,4.2,1.1,.14,"2#8c877b")
	face({"poly":[[LOT[5].x,LOT[5].y],[LOT[4].x,LOT[4].y]]},0,LOT_LEVEL)
	low()
	# 짙은 회색 가로살을 댄 차고 앞면. 아래는 비어 어둡다.
	b(2.7,2.1,-.26,5.5,4.2,.06,"202224")
	for i in 7:
		b(.08+i*.88,2.1,-.17,.10,4.2,.12,"53575a")
	for i in 26:
		b(2.7,1.75+i*.092,-.19,5.4,.045,.03,["45494c","3d4144","4c5053"][i%3])
	for y: float in [1.68,2.92,4.15]:
		b(2.7,y,-.14,5.5,.09,.08,"5b5f62")
	b(2.7,4.25,-.20,5.7,.10,.30,"3a3d40")
	for i in 16:
		feet.append(wall*Vector3(i*.36,0,-.1))
	close("ParkingWall_")

# 주차장 뒤로 보이는 벽돌색 5층 건물. 방위를 네 지점에서 맞췄고 높이는 추정이다.
func brick_tower() -> void:
	const CLAY := "2#733a2c"
	const HIGH := 15.6
	var foot := [Vector2(345.1,119.9),Vector2(352.0,123.0),Vector2(354.4,116.9),Vector2(347.4,114.0)]
	var w := face({"poly":[[foot[0].x,foot[0].y],[foot[1].x,foot[1].y]]},0,3.9)
	low()
	const DEEP := 6.4
	extrude([Vector2(0,0),Vector2(w,0),Vector2(w,HIGH-2.6),Vector2(w-2.2,HIGH),Vector2(0,HIGH)],0.,-DEEP,CLAY)
	extrude([Vector2(2.1,HIGH),Vector2(5.0,HIGH),Vector2(5.0,HIGH+2.5),Vector2(2.1,HIGH+2.5)],-1.2,-4.6,CLAY)
	b(3.55,HIGH+2.56,-2.9,3.1,.12,3.7,"8a4a38")
	b((w-2.2)*.5,HIGH+.05,-DEEP*.5,w-2.2,.14,DEEP+.16,"8a4a38")
	for k in 6:
		b(w*.5,2.4+k*2.55,.02,w,.10,.06,"8e4833")
	for k in 5:
		var y := 3.9+k*2.35
		for x: float in [1.2,3.4,5.6]:
			if x>5. and k==4:
				continue
			pane(x-.45,x+.45,y,y+1.05,.02,2,"6b4438")
	# 서쪽 옆면의 창과 배관
	var side := face({"poly":[[foot[3].x,foot[3].y],[foot[0].x,foot[0].y]]},0,3.9)
	low()
	for k in 5:
		var y := 3.9+k*2.35
		for x: float in [1.4,3.6]:
			pane(x-.40,x+.40,y,y+.95,.03,2,"6b4438")
	for x: float in [side-.5,.4]:
		b(x,HIGH*.45,.09,.10,HIGH*.88,.10,"8e4833")
	for i in 9:
		b(2.4+i*.32,HIGH-.6+.9,-1.0,.03,.9,.03,"6b5f58")
	b(3.7,HIGH+.75,-1.0,2.7,.04,.04,"6b5f58")
	close("BrickTower_")

# 남쪽 차로의 주황색 속도 숫자. 서쪽으로 오는 차가 읽는다.
func road_mark() -> void:
	var road := get_parent().get_children().filter(func(n: Node) -> bool: return n.get_script()==preload("res://world/roads/EastAvenue.gd"))
	if road.is_empty():
		return
	var at: Vector3 = road[0].point_at(40,-1.55)
	var ahead: Vector3 = (road[0].line[40]-road[0].line[41]).normalized()
	letter("40",at,.95,"b58a42")
	var sign := get_child(-1) as Label3D
	sign.font = gothic
	sign.outline_size = 5
	sign.outline_modulate = sign.modulate
	sign.transform = Transform3D(Basis(ahead.cross(Vector3.UP).normalized()*.80,ahead*3.0,Vector3.UP),at+Vector3.UP*.03)

# 진입판과 맨홀 뚜껑. 노란 점자 블록은 CornerBlocks.gd에 있다.
func pavement_marks(height: Callable) -> void:
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var turn := Basis(Vector3(u.x,0,-u.y),Vector3.UP,Vector3(u.y,0,u.x))
	# 신문 보급소 앞의 밝은 콘크리트 진입판
	for i in 4:
		for j in 2:
			var p := ground_at(base+u*(17.9+i*1.2)+n*(-5.32-j*1.26),height)
			piece(p+Vector3.UP*.002,Vector3(1.19,.03,1.25),["8f8b82","99958b","858178"][(i+j)%3],turn)
	for item: Array in [[8.9,-5.55,"manhole_plain"],[8.1,-5.15,"lid_hydrant"],[17.2,-5.5,"manhole_plain"]]:
		var p := ground_at(base+u*item[0]+n*item[1],height)
		gear.put(item[2],Transform3D(turn,p+Vector3.UP*.006))

# 남쪽 보도의 전봇대 둘. 샛길 모퉁이의 큰 전봇대(AvenueShops.gd line_pole)에서 전선이 이어진다.
func road_poles(height: Callable) -> void:
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var turn := Basis(Vector3.UP,atan2(u.x,-u.y))
	var frames: Array[Transform3D] = []
	for t: float in [24.4,44.6]:
		var foot := ground_at(base+u*t+n*-4.92,height)
		frames.append(Transform3D(turn,foot))
		feet.append(foot)
	gear.put("pole",frames[0])
	gear.put("pole_trans",frames[0])
	gear.put("pole",frames[1])
	gear.link(frames[0],frames[1])
	var old := ground_at(Vector2(310.3,115.95),height)
	var across := Vector3(-n.x,0,n.y)
	var points: Array = HareStreetProps.ANCHORS["pole"]
	var tops := [[-.90,11.92],[-.45,11.92],[.90,11.92],[-.76,9.46],[-.40,9.46],[.76,9.46],[.30,6.62],[.30,6.17],[-.30,5.77]]
	for i in points.size():
		var item: Array = points[i]
		var end: Vector3 = frames[0]*(item[0] as Vector3)
		gear.wire(old+across*float(tops[i][0])+Vector3.UP*float(tops[i][1]),end,.45+.08*(i%3),item[1])

