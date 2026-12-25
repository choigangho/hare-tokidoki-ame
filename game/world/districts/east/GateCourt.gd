extends "res://world/districts/east/TempleWall.gd"
## 돌문 앞마당. 모래흙 바닥, 돌문 동쪽 담, 화단 떨기. N066·N069·N064 사진에서 읽었다. 높이와 자리는 추정이다.
## 바닥 높이는 tools/world/shrine_yard.py의 FRONT와 같다.
const YARD := [Vector2(271.35,192.5),Vector2(271.3,191.3),Vector2(273.3,190.1),Vector2(274.4,189.95),Vector2(278.95,191.35),Vector2(280.3,191.7),Vector2(283.2,196.7),Vector2(282.4,197.95),Vector2(277.25,196.25),Vector2(278.0,194.3),Vector2(272.33,192.18)]
# 돌단이 놓인 자리(돌문에서 잰 옆과 안쪽)
const GATE := Vector2(274.55,194.9)
const ACROSS := Vector2(.9375,.3481)

func lay(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	sand(height)
	shrubs()

# 돌문 동쪽 담. 다듬은 큰 돌을 석 줄 쌓고 회벽과 기와를 얹었다.
func east_wall(line: Array,top: Callable) -> void:
	wall = Transform3D.IDENTITY
	var face := pushed(line,.16)
	var tops := line.map(func(p: Vector2) -> float: return top.call(p))
	var stone := tops.map(func(y: float) -> float: return y-.16)
	var cut := CarvedWall.new(face,line.map(func(_p: Vector2) -> float: return 23.0),stone,-1.,.05,1107,.12)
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

# 모래와 잔돌이 섞인 바닥. 가장자리로 갈수록 이끼가 끼어 어둡다.
func sand(height: Callable) -> void:
	const STEP := .25
	var ring := PackedVector2Array(YARD)
	var level := {}
	var at := func(i: int,j: int) -> float:
		var key := Vector2i(i,j)
		if not level.has(key):
			var p := Vector2(270.+i*STEP,189.+j*STEP)
			# 돌단 밑은 돌단 바로 앞의 높이로 잇는다.
			var a := (p-GATE).dot(ACROSS)
			var b1 := (p-GATE).dot(Vector2(-ACROSS.y,ACROSS.x))
			var foot := p-Vector2(-ACROSS.y,ACROSS.x)*maxf(0.,b1+1.98) if a<3.0 else p
			var y: float = height.call(Vector2(foot.x,-foot.y))
			for k in 24:
				if is_finite(y) or p.x>276.8:
					break
				var near := foot+Vector2.from_angle(TAU*k/8.)*.35*(1+k/8)
				y = height.call(Vector2(near.x,-near.y))
			if is_finite(y):
				y = minf(y,23.46)
			# 걷지 못하는 화단은 고른 높이로 잇는다.
			level[key] = y if is_finite(y) else (lerpf(23.27,23.60,clampf((p.y-192.)/6.,0.,1.)) if p.x>276.8 else NAN)
			# 구운 흙이 비쳐 나오지 않게 돌단 옆은 그 위로 올린다.
			if p.x>275.6 and p.x<278.6 and p.y>191.9:
				level[key] = maxf(level[key],lerpf(23.16,23.36,clampf((p.y-192.)/1.4,0.,1.)))
		return level[key]
	var noise := FastNoiseLite.new()
	noise.seed = 66
	noise.frequency = .55
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 56:
		for j in 40:
			for q: Array in [[Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)],[Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]]:
				var tri := PackedVector2Array()
				var ys := []
				for k: Vector2i in q:
					tri.append(Vector2(270.+(i+k.x)*STEP,189.+(j+k.y)*STEP))
					ys.append(at.call(i+k.x,j+k.y))
				if ys.any(func(y: float) -> bool: return is_nan(y)) or ys.max()-ys.min()>.30:
					continue
				for piece_of: PackedVector2Array in Geometry2D.intersect_polygons(tri,ring):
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
						tool.add_vertex(Vector3(p.x,y+.045,-p.y))
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "CourtSand"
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
			(low if item[3]==0 else tall).append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*size),Vector3(p.x,23.46,-p.y)))
	HareBrush.scatter(self,"round",low)
	HareBrush.scatter(self,"evergreen",tall)
