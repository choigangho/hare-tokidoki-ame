extends "res://world/districts/east/TempleWall.gd"
## 돌문 앞마당. 모래흙 바닥, 돌문 동쪽 담, 화단 떨기. N066·N069·N064 사진에서 읽었다. 높이와 자리는 추정이다.
## 바닥 높이는 tools/world/shrine_yard.py의 fore와 같다. a는 돌문 가운데에서 동쪽, b는 안쪽이다.
const YARD := [[-3.1,-.95],[-3.1,-5.5],[-1.95,-5.5],[2.9,-5.5],[5.45,-5.5],[5.6,-4.4],[9.2,-2.6],[9.4,.5],[2.05,.2],[2.05,-1.0]]
const INNER := [Vector2(255.6,206.5),Vector2(255.6,196.8),Vector2(269.0,196.8),Vector2(268.9,200.82),Vector2(271.08,202.12),Vector2(274.08,203.62),Vector2(276.75,205.05),Vector2(277.08,208.72),Vector2(276.53,210.43),Vector2(280.0,211.63),Vector2(287.8,213.4),Vector2(291.0,219.2),Vector2(287.6,221.4),Vector2(279.0,216.2),Vector2(270.2,212.9),Vector2(263.8,214.3),Vector2(259.4,209.6)]
const INNER_EAST := [Vector2(285.6,213.2),Vector2(290.6,213.3),Vector2(291.2,211.6),Vector2(291.9,206.6),Vector2(296.6,206.6),Vector2(300.6,208.6),Vector2(303.6,211.6),Vector2(304.4,216.4),Vector2(304.0,220.6),Vector2(300.2,219.9),Vector2(296.6,218.6),Vector2(292.6,218.6),Vector2(291.4,220.6),Vector2(287.0,219.4)]
# 돌단이 놓인 자리(돌문에서 잰 옆과 안쪽)
const GATE := Vector2(274.202,195.8375)
const ACROSS := Vector2(.9375,.3481)

func lay(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	sand()
	court_edge()
	inner_sand(height)
	shrubs()

# 돌문 동쪽 담. 다듬은 큰 돌을 석 줄 쌓고 회벽과 기와를 얹었다.
func east_wall(line: Array,top: Callable) -> void:
	wall = Transform3D.IDENTITY
	var face := pushed(line,.16)
	var tops := line.map(func(p: Vector2) -> float: return top.call(p))
	var stone := tops.map(func(y: float) -> float: return y-.16)
	var cut := CarvedWall.new(face,line.map(func(_p: Vector2) -> float: return 23.7),stone,-1.,.05,1107,.12)
	cut.tones = ["8d8676","7c7567","9a917f","726c60","89806e","a0937c"]
	cut.roundness = .35
	cut.mortar = .5
	cut.mud = Color(.26,.25,.22)
	cut.ragged = .006
	cut.chip = .012
	cut.ashlar(.74,.42,.006,.022)
	cut.backing()
	face_up(cut,"CourtStones")
	scan_over(get_child(-1),"step_granite",1.35,1.35)
	lime_top(line,tops,0)
	close("CourtWall_")

# 돌문 안마당 양옆의 낮은 석축. 다듬은 큰 돌 위에 길게 켠 갓돌을 얹었다(N063).
func low_wall(line: Array,top: float,seed_index: int) -> void:
	wall = Transform3D.IDENTITY
	var stone := line.map(func(_p: Vector2) -> float: return top-.15)
	var cut := CarvedWall.new(pushed(line,.17),line.map(func(_p: Vector2) -> float: return 23.9),stone,-1.,.05,seed_index,.10)
	cut.tones = ["7b766b","6d685e","88816f","655f55","747064"]
	cut.roundness = .35
	cut.mortar = .5
	cut.mud = Color(.27,.26,.23)
	cut.ragged = .006
	cut.chip = .012
	cut.ashlar(.66,.42,.006,.024)
	cut.backing()
	face_up(cut,"YardLowStones")
	scan_over(get_child(-1),"step_granite",1.35,1.35)
	for i in line.size()-1:
		var a := Vector3(line[i].x,top-.075,-line[i].y)
		var c := Vector3(line[i+1].x,top-.075,-line[i+1].y)
		var n := maxi(1,roundi(a.distance_to(c)/1.3))
		for k in n:
			span(a.lerp(c,float(k)/n),a.lerp(c,(k+.994)/n),.50,.15,["w#7d7a71","w#75726a","w#858279"][(i+k)%3])
	close("YardLowCap_")

# 모래와 잔돌이 섞인 바닥. 가장자리로 갈수록 이끼가 끼어 어둡다.
func sand() -> void:
	drape(YARD.map(func(q: Array) -> Vector2: return by_gate(q[0],q[1])),Vector2(270.,188.),Vector2i(62,48),fore,.012,"CourtSand")

func by_gate(a: float,b1: float) -> Vector2:
	return GATE+ACROSS*a+Vector2(-ACROSS.y,ACROSS.x)*b1

# 돌계단 머리에서 돌문 쪽으로 조금 오른다.
func fore(p: Vector2) -> float:
	return lerpf(24.10,24.18,clampf(((p-GATE).dot(Vector2(-ACROSS.y,ACROSS.x))+5.53)/3.78,0.,1.))

# 앞마당 서쪽 끝. 여섯 단의 머리에 긴 화강암 턱을 놓고, 낮은 돌담 끝에서 돌계단까지 막돌로 받친다(N069·N066).
func court_edge() -> void:
	var tints := ["s#6f6c64","s#67645c","s#76736a"]
	var marks := [-1.25,-2.45,-3.42,-4.5,-5.62]
	for k in 4:
		var a := by_gate(-3.25,marks[k])
		var c := by_gate(-3.25,marks[k+1]+.008)
		span(Vector3(a.x,fore(a)-.10,-a.y),Vector3(c.x,fore(c)-.10,-c.y),.30,.28,tints[k%3])
	var line := [by_gate(-3.36,-3.2),by_gate(-3.36,-4.5),by_gate(-3.40,-5.55),by_gate(-3.80,-6.3)]
	rubble_wall(line,[21.6,21.4,21.2,21.0],[23.90,23.88,23.86,23.5],0,3,1111)
	# 모래 밑을 채운다.
	for ring: Array in [[[-3.1,-1.0],[-3.1,-5.5],[2.0,-5.5],[2.0,-1.0]],[[2.0,.1],[2.0,-5.5],[5.45,-5.5],[5.6,-4.4],[5.6,.2]],[[5.6,.2],[5.6,-4.4],[9.2,-2.6],[9.4,.4]]]:
		prism(ring.map(func(q: Array) -> Vector2: return by_gate(q[0],q[1])),21.6,24.05,"s#6a6250")
	close("CourtEdge_")

# 돌문 안 마당에서 동쪽 문까지. 자리는 tools/world/shrine_yard.py의 WEST_COURT와 EAST_COURT를 잇고, 남서쪽은 소나무 밑까지 넓혔다.
func inner_sand(height: Callable) -> void:
	var ring: PackedVector2Array = Geometry2D.merge_polygons(PackedVector2Array(INNER),PackedVector2Array(INNER_EAST))[0]
	var level := func(p: Vector2) -> float:
		# 동쪽 문 밖 돌계단(GateStone.gd)으로는 넘어가지 않는다. 문간에는 판석이 깔려 있다.
		if (p-Vector2(302.45,219.0)).dot(Vector2(.743,.6693))>.10:
			return NAN
		var y: float = height.call(Vector2(p.x,-p.y))
		# 석축 끝처럼 설 수 없는 자리는 바로 옆 마당 높이로 잇는다.
		for k in 16:
			if is_finite(y):
				break
			var near := p+Vector2.from_angle(TAU*k/8.)*.3*(1+k/8)
			var beside: float = height.call(Vector2(near.x,-near.y))
			if beside>24.95:
				y = beside
		return y if y>24.7 else NAN
	drape(ring,Vector2(255.,196.),Vector2i(200,104),level,.020,"InnerSand")
	(get_child(-1).material_override as StandardMaterial3D).albedo_color *= 1.22

# 땅 높이를 따라 얇은 모래흙을 편다. rise는 자리의 높이, lift는 땅에서 띄우는 두께다.
func drape(outline: Array,from: Vector2,count: Vector2i,rise: Callable,lift: float,title: String) -> void:
	const STEP := .25
	var ring := PackedVector2Array(outline)
	var level := {}
	var at := func(i: int,j: int) -> float:
		var key := Vector2i(i,j)
		if not level.has(key):
			level[key] = rise.call(from+Vector2(i,j)*STEP)
		return level[key]
	var noise := FastNoiseLite.new()
	noise.seed = 66
	noise.frequency = .55
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count.x:
		for j in count.y:
			for q: Array in [[Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)],[Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]]:
				var tri := PackedVector2Array()
				for k: Vector2i in q:
					tri.append(from+Vector2(i+k.x,j+k.y)*STEP)
				var inside := Geometry2D.intersect_polygons(tri,ring)
				if inside.is_empty():
					continue
				var ys := q.map(func(k: Vector2i) -> float: return at.call(i+k.x,j+k.y))
				if ys.any(func(y: float) -> bool: return is_nan(y)) or ys.max()-ys.min()>.30:
					continue
				for piece_of: PackedVector2Array in inside:
					var order := Geometry2D.triangulate_polygon(piece_of)
					for n in order.size():
						var p := piece_of[order[n]]
						var u := barycentric(p,tri)
						var y: float = ys[0]*u.x+ys[1]*u.y+ys[2]*u.z
						var edge := INF
						for m in ring.size():
							edge = minf(edge,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ring[m],ring[(m+1)%ring.size()])))
						var tone := .92+.30*noise.get_noise_2d(p.x*2.,p.y*2.)
						var moss := clampf(.8-edge*1.1+noise.get_noise_2d(p.x*5.,p.y*5.),0.,1.)*.55
						tool.set_color(Color(.68,.665,.63).lerp(Color(.33,.35,.25),moss)*Color(tone,tone,tone))
						tool.set_uv(p)
						tool.set_normal(Vector3.UP)
						tool.add_vertex(Vector3(p.x,y+lift,-p.y))
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.visibility_range_end = 140.
	var skin: StandardMaterial3D
	if HareScans.ready(["yard_sand"]):
		skin = HareScans.skin("yard_sand",1.7)
		skin.albedo_color = Color(1.12,1.18,1.27)
		skin.normal_scale = 1.5
	else:
		skin = gen("p_stone_grain",1.4,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = skin
	add_child(node)

func barycentric(p: Vector2,t: PackedVector2Array) -> Vector3:
	var whole := (t[1]-t[0]).cross(t[2]-t[0])
	var v := (p-t[0]).cross(t[2]-t[0])/whole
	var w := (t[1]-t[0]).cross(p-t[0])/whole
	return Vector3(1.-v-w,v,w)

# 담 밑과 동쪽 가장자리의 떨기
func shrubs() -> void:
	dice.seed = 1108
	var low: Array[Transform3D] = []
	var tall: Array[Transform3D] = []
	for item: Array in [[Vector2(279.4,195.6),Vector2(282.4,196.9),34,0],[Vector2(280.7,192.4),Vector2(283.0,196.3),46,1],[Vector2(280.0,191.9),Vector2(281.6,193.4),22,0]]:
		for k in int(item[2]):
			var p: Vector2 = (item[0] as Vector2).lerp(item[1],(k+.5)/item[2])+Vector2(dice.randf_range(-.34,.34),dice.randf_range(-.34,.34))
			var size := dice.randf_range(.8,1.4) if item[3]==0 else dice.randf_range(1.3,2.3)
			(low if item[3]==0 else tall).append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*size),Vector3(p.x,24.12,-p.y)))
	HareBrush.scatter(self,"round",low)
	HareBrush.scatter(self,"evergreen",tall)
