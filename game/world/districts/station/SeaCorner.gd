extends "res://world/districts/station/CornerBank.gd"
## 은행 골목 맞은편의 생선가게(浜凪)와 뒤의 비늘판 3층집(N382·N384·N377).
## 겨자빛 앞벽이 분홍 처마 위로 올라오고, 처마 밑은 뿌연 유리 미닫이와 띠창 아래 갈색 널벽, 줄무늬 차양의 가게다(N384 H135·H180). 뒤쪽 깊이는 추정이다.
const LEFT_FRONT := Vector2(168.20,1.38)
const RIGHT_FRONT := Vector2(163.38,6.62)
## 골목을 따라 이어지는 비늘벽집의 네 귀(N402 H045·H090). 앞면은 RIGHT_FRONT 에서 LANE_END_NEAR 까지 한 줄로 곧다.
const LANE_END_NEAR := Vector2(167.45,16.45)
const LANE_END_FAR := Vector2(173.45,12.20)
const HOUSE_BACK := Vector2(169.68,3.72)
const TOWER_FAR := Vector2(171.50,6.90)
const FLOOR := 2.93
const MUSTARD := "band_998b72"
const SIDING := "siding_c6cccb"
const DARK := "2b2520"
const SASHES := "coat_c5beaa"

## 골목 바닥과 같은 아스팔트. 마을이 건넨다.
var road: Material

func part_material(tint: String) -> Material:
	if tint.begins_with("band_"):
		var mat := super.part_material("chalk_"+tint.get_slice("_",1)) as ShaderMaterial
		mat.set_shader_parameter("block",Vector2(5.4,.30))
		mat.set_shader_parameter("soot",Color("5b5040"))
		mat.set_shader_parameter("grime",.62)
		return mat
	if tint.begins_with("oak_"):
		return HarePartGrain.of("old_wood",tint.get_slice("_",1))
	if tint.begins_with("coat_"):
		return HarePartGrain.of("painted",tint.get_slice("_",1))
	var skin := HareRowSkin.of(tint) if tint.begins_with("siding_") else null
	return skin if skin else super.part_material(tint)

func build(concrete: Texture2D) -> void:
	grain = concrete
	load_type()
	front_wall()
	stand(LEFT_FRONT,RIGHT_FRONT)
	cover()
	shop()
	papers()
	garland()
	goods()
	tower()
	back_lane()
	finish_parts()
	finish_tubes(pipes,14)

func front_wall() -> void:
	const TOP := 9.35
	stand(LEFT_FRONT,RIGHT_FRONT)
	var l := LEFT_FRONT.distance_to(RIGHT_FRONT)
	block(.0,l,5.75,TOP,-.22,.0,MUSTARD)
	block(-.05,l+.05,TOP,TOP+.09,-.28,.07,"57452f")
	block(-.02,.10,5.75,TOP,-.05,.06,"8b754c")
	# 벽 밑으로 빗물이 스며 어두워진 띠와 처마 이음 물받이
	block(.0,l,6.95,7.10,.0,.03,"6e5a3a")
	for x: float in [1.7,4.9]:
		block(x-.03,x+.03,5.8,TOP,.0,.025,"8b754c")
	stand(TOWER_FAR,LEFT_FRONT)
	block(.0,TOWER_FAR.distance_to(LEFT_FRONT),FLOOR-.2,TOP,-.22,.0,MUSTARD)
	var lid := SurfaceTool.new()
	lid.begin(Mesh.PRIMITIVE_TRIANGLES)
	lid.set_normal(Vector3.UP)
	for p: Vector2 in [LEFT_FRONT,TOWER_FAR,RIGHT_FRONT]:
		lid.add_vertex(Vector3(p.x,TOP-.12,p.y))
	var node := MeshInstance3D.new()
	node.mesh = lid.commit()
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color("6a675f")
	tar.roughness = .95
	tar.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = tar
	add_child(node)

## 상점가에서 이어지는 분홍 처마
func cover() -> void:
	const OUT := 2.58
	block(-1.35,7.42,6.10,6.22,-.05,OUT,"rib_93868c")
	block(-1.40,7.45,6.42,7.32,OUT-.02,OUT+.12,"rib_d3cbd4")
	for y: float in [6.40,7.36]:
		block(-1.42,7.48,y-.035,y+.035,OUT-.05,OUT+.16,"b7aa9f")
	block(7.33,7.47,6.42,7.32,-.65,OUT+.10,"rib_d3cbd4")
	block(-1.40,7.44,6.22,6.42,OUT-.20,OUT+.04,"968a8c")
	for i in 5:
		var x := -.9+2.05*i
		block(x-.05,x+.05,5.96,6.10,.0,OUT,"968a8c")
	# 과자점 줄의 처마(ShoreRow)와 이어 샛길 위도 덮는다.
	var near := home*Vector3(-1.38,6.90,OUT+.05)
	var far := Vector3(168.75,7.0,-2.91)
	# 골이 세로로 서도록 x 가 처마를 따라가게 놓는다.
	var along := (far-near).normalized()
	piece((near+far)*.5,Vector3(near.distance_to(far),.97,.13),"rib_d3cbd4",Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized())
	for y: float in [-.47,.47]:
		span(near+Vector3.UP*y,far+Vector3.UP*y,.20,.07,"b7aa9f")
	# 앞판 뒤에 바로 붙는 지붕판. 양쪽 처마와 겹쳐 사이로 하늘이 비치지 않는다.
	var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized()
	piece((near+far)*.5+Vector3(0,-.42,0)+turn.z*1.42,Vector3(near.distance_to(far)+.5,.07,2.9),"rib_93868c",turn)
	tailor_side()
	for x: float in [.6,3.6,6.0]:
		block(x-.62,x+.62,6.00,6.07,1.35,1.52,"f0ece0")

## 양재점의 샛길 쪽 옆벽(N384 H090·H135). 거친 돌벽을 매끈한 흰 회벽과 짙은 밑동으로 덮는다.
func tailor_side() -> void:
	const PLASTER := "smooth_cbc8be"
	const LOW_WALL := "smooth_3f4448"
	for run: Array in [[Vector2(170.43,-1.39),Vector2(171.19,.57)],[Vector2(171.19,.57),Vector2(179.30,-2.34)]]:
		stand(run[0],run[1])
		var l: float = (run[0] as Vector2).distance_to(run[1])
		block(-.04,l+.12,3.75,6.62,-.05,.13,PLASTER)
		block(-.04,l+.14,2.60,3.75,-.05,.15,LOW_WALL)
	stand(LEFT_FRONT,RIGHT_FRONT)

func shop() -> void:
	const TOP := FLOOR+2.06
	# 어두운 안쪽 벽과 바닥 턱
	block(.02,7.10,FLOOR-.1,5.80,-1.75,-1.65,DARK)
	block(.0,7.12,5.55,5.80,-1.7,-.02,DARK)
	for x: float in [.0,6.98]:
		block(x,x+.14,FLOOR-.1,5.80,-1.7,.03,"coat_8b7f68")
	block(.0,7.12,FLOOR-.12,FLOOR+.05,-1.7,.12,"8a857b")
	# 왼쪽의 뿌연 유리 미닫이. 가는 살이 바둑판처럼 지난다.
	block(.14,2.95,FLOOR+.05,TOP,-.10,-.085,"pane_7e837b")
	for i in 9:
		var x := .16+.3475*i
		var bold := .030 if i%2==0 else .014
		block(x-bold,x+bold,FLOOR+.05,TOP,-.11,-.03 if i%2==0 else -.06,SASHES)
	for k in 6:
		var y := FLOOR+.08+.391*k
		block(.14,2.95,y-.016,y+.016,-.11,-.055,SASHES)
	block(.14,2.95,FLOOR+.05,FLOOR+.13,-.11,-.03,SASHES)
	block(2.93,3.11,FLOOR,TOP,-.14,.05,SASHES)
	# 가운데의 띠창과 그 밑의 갈색 널벽, 앞으로 조금 내민 받침
	block(3.11,6.04,FLOOR+.86,TOP,-.10,-.085,"pane_5d635f")
	for i in 7:
		var x := 3.13+.4817*i
		block(x-.024,x+.024,FLOOR+.86,TOP,-.11,-.03,SASHES)
	for y: float in [FLOOR+.88,FLOOR+1.72,TOP]:
		block(3.11,6.04,y-.026,y+.026,-.11,-.03,SASHES)
	for i in 13:
		var x := 3.11+.2254*i
		block(x+.004,x+.2214,FLOOR+.05,FLOOR+.80,-.10,-.035-.008*(i%2),"oak_4e3a2d")
	block(3.08,6.10,FLOOR+.80,FLOOR+.86,-.10,.16,"oak_5d483a")
	# 오른쪽의 갈색 유리문과 좁은 옆유리
	for x: float in [6.06,6.78]:
		block(x-.035,x+.035,FLOOR+.03,TOP,-.13,.02,SASHES)
	block(6.10,6.74,FLOOR+.05,FLOOR+.86,-.10,-.05,"oak_42312a")
	block(6.17,6.67,FLOOR+.16,FLOOR+.76,-.05,-.04,"oak_4e3a2d")
	block(6.10,6.74,FLOOR+.86,TOP,-.10,-.09,"pane_3c403d")
	for x: float in [6.13,6.42,6.71]:
		block(x-.028,x+.028,FLOOR+.86,TOP,-.10,-.05,"oak_42312a")
	for y: float in [FLOOR+.89,FLOOR+1.45,TOP-.03]:
		block(6.10,6.74,y-.028,y+.028,-.10,-.05,"oak_42312a")
	block(6.65,6.69,FLOOR+.92,FLOOR+1.06,-.05,-.01,IRON)
	block(6.81,6.98,FLOOR+.05,TOP,-.10,-.09,"pane_6d736e")
	for y: float in [FLOOR+.86,FLOOR+1.45]:
		block(6.80,6.98,y-.02,y+.02,-.11,-.04,SASHES)
	# 차양 위로 보이는 들창과 그을린 널
	block(.14,6.98,TOP,5.72,-.12,-.08,"oak_40332a")
	for i in 5:
		var x := .30+1.36*i
		block(x,x+1.16,5.42,5.64,-.08,-.06,"pane_a49c86")
		block(x-.04,x,5.38,5.70,-.08,-.03,"oak_40332a")

## 유리 안쪽에 붙은 종이. 글은 가까이서만 읽힌다.
func papers() -> void:
	var turn := atan2(home.basis.z.x,home.basis.z.z)
	for sheet: Array in [[.62,1.34,.20,.15,"e4d6b0",""],[1.42,1.28,.17,.24,"2f6fae","本日入荷"],[2.10,1.22,.20,.24,"3b6d9c",""],[2.56,1.50,.16,.12,"d9d4c0",""],
			[3.22,1.02,.36,.60,"dfddd0",""],[3.70,1.02,.36,.60,"d5d3c6",""],[4.18,1.06,.34,.56,"e3e1d5","朝どれ"],[4.68,1.02,.36,.60,"d9d7cb",""],[5.62,1.10,.22,.44,"e8e4d8","一尾 八百円"]]:
		var x: float = sheet[0]
		var y := FLOOR+float(sheet[1])
		var w: float = sheet[2]
		var h: float = sheet[3]
		block(x,x+w,y,y+h,-.085,-.081,sheet[4])
		if sheet[5]:
			letter(sheet[5],home*Vector3(x+w*.5,y+h*.62,-.078),w*.20,"f3efe2" if sheet[4]=="2f6fae" else "2f2a27",turn,20.)
	# 샛길 쪽 처마에 매단 검은 간판
	block(-2.15,-1.05,5.52,5.88,1.15,1.21,"coat_2a2220")
	block(-2.18,-1.02,5.49,5.91,1.14,1.155,"oak_40332a")
	for x: float in [-2.0,-1.2]:
		tube(pipes,home*Vector3(x,5.99,1.18),.010,.22,IRON)
	letter("浜凪 鮮魚店",home*Vector3(-1.60,5.70,1.216),.165,"d9b46a",turn,60.)

## 가게 문 위의 붉고 노란 줄무늬 차양 두 폭과 처마 끝에 늘어진 누런 천
func garland() -> void:
	const RED := "plain_9a4334"
	const GOLD := "plain_c9b27c"
	for part: Array in [[.05,2.92],[3.10,7.06]]:
		var from: float = part[0]
		var to: float = part[1]
		var n := roundi((to-from)/.205)
		var w := (to-from)/n
		for i in n:
			var x := from+(i+.5)*w
			var tint := GOLD if i%2 else RED
			piece(home*Vector3(x,5.33,.13),Vector3(w,.018,.42),tint,home.basis*Basis(Vector3.RIGHT,.42))
			block(x-w*.5,x+w*.5,5.08,5.245,.316,.328,tint)
			# 끝이 둥글게 내려온 물결
			tube(pipes,Vector3.ZERO,1.,1.,tint)
			pipes[tint][-1] = Transform3D(home.basis*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(w*.48,.012,w*.48)),home*Vector3(x,5.082,.322))
		span(home*Vector3(from,5.25,.33),home*Vector3(to,5.25,.33),.022,.022,"8b8a83")
	# 처마 끝의 누런 천. 오른쪽 셋째 폭부터 붉은 줄이 섞인다.
	var count := 34
	for i in count:
		var w := 6.1/count
		var x := .95+(i+.5)*w
		var sag := .05*sin(i*.55)
		var tint := RED if i>23 and i%4<2 else "plain_d6c694"
		block(x-w*.5,x+w*.5,5.80+sag,6.02,1.12,1.135,tint)
		piece(home*Vector3(x,5.80+sag,1.1275),Vector3(w*.70,w*.70,.013),tint,home.basis*Basis(Vector3.BACK,PI*.25))

## 널벽 앞의 긴 의자와 문가의 작은 통
func goods() -> void:
	block(3.62,5.36,FLOOR+.36,FLOOR+.41,.20,.56,"oak_5d483a")
	for z: float in [.22,.52]:
		block(3.66,5.32,FLOOR+.16,FLOOR+.36,z,z+.025,"oak_4e3a2d")
	for x: float in [3.70,5.22]:
		for z: float in [.22,.49]:
			block(x,x+.06,FLOOR,FLOOR+.36,z,z+.06,"oak_42312a")
	tube(pipes,home*Vector3(.10,FLOOR+.15,.28),.12,.30,"4d6470")
	tube(pipes,home*Vector3(5.98,FLOOR+.62,.12),.055,.42,"b9b6aa")

## 골목 쪽으로 길게 놓인 옅은 비늘판 3층집(N402 H045·H090, N391 H090·H135). 1층은 낡은 널판을 두른 식당이고
## 큰길 쪽 끝에 비스듬한 지붕의 계단실이 솟는다. 뒤쪽 깊이는 추정이다.
const EAVE := 12.2
const STAIR := 1.55
const PLANK_TOP := 5.98
const PLANK := "oak_40332b"
func tower() -> void:
	const PEAK := 15.2
	const LOW := 13.1
	stand(HOUSE_BACK,RIGHT_FRONT)
	var depth := HOUSE_BACK.distance_to(RIGHT_FRONT)
	block(.0,depth,FLOOR-.3,EAVE,-.25,.0,SIDING)
	stair_top(depth,LOW,PEAK)
	var frame := home
	home = Transform3D(home.basis,home*Vector3(0,0,.13))
	pair_window(Rect2(.35,11.3,1.35,1.15))
	home = frame
	stand(LANE_END_NEAR,LANE_END_FAR)
	block(.0,LANE_END_NEAR.distance_to(LANE_END_FAR),FLOOR-.5,EAVE,-.25,.0,SIDING)
	for run: Array in [[LANE_END_FAR,TOWER_FAR],[TOWER_FAR,HOUSE_BACK]]:
		stand(run[0],run[1])
		block(.0,(run[0] as Vector2).distance_to(run[1]),FLOOR-.5,EAVE,-.25,.0,SIDING)
	stand(RIGHT_FRONT,LANE_END_NEAR)
	var l := RIGHT_FRONT.distance_to(LANE_END_NEAR)
	var holes := [Rect2(.75,7.0,.72,1.05),Rect2(3.75,6.95,.80,1.10),Rect2(6.70,7.0,2.9,1.12),
		Rect2(.75,9.65,.75,1.05),Rect2(3.5,9.55,1.7,1.35),Rect2(7.3,9.55,1.7,1.35)]
	wall(.0,l,PLANK_TOP+.08,EAVE,-.25,.0,holes,SIDING)
	for i in holes.size():
		if i in [2,4,5]:
			wide_window(holes[i],4 if i==2 else 2)
		else:
			louver(holes[i])
	# 판을 잇는 세로 줄과 3층, 2층 창 위로 길게 내민 얇은 처마
	for x: float in [2.95,6.05]:
		block(x-.022,x+.022,PLANK_TOP+.08,EAVE,-.02,.014,"coat_b9bebd")
	for eave: Array in [[5.6,l,8.62],[2.9,l,11.45]]:
		block(eave[0],eave[1],eave[2],float(eave[2])+.06,.0,.42,"coat_5b524b")
	block(.0,l+.05,PLANK_TOP,PLANK_TOP+.08,-.05,.06,"coat_2f2e30")
	lid_over()
	# 옥상의 난간과 계단실에 붙은 유리 방
	for y: float in [EAVE+.48,EAVE+.92]:
		span(home*Vector3(3.3,y,-.12),home*Vector3(l-.1,y,-.12),.045,.045,"coat_6a4338")
	for i in 8:
		var x := 3.3+(l-3.4)*i/7.
		block(x-.022,x+.022,EAVE,EAVE+.92,-.142,-.098,"coat_6a4338")
	block(STAIR,3.2,EAVE,14.35,-2.6,-.30,"pane_55524c")
	for x: float in [STAIR+.03,2.38,3.17]:
		block(x-.04,x+.04,EAVE,14.4,-.33,-.25,"coat_6a4338")
	for y: float in [EAVE+.05,13.3,14.38]:
		block(STAIR,3.24,y-.04,y+.04,-2.64,-.25,"coat_6a4338")
	# 앞 모서리의 푸른 잿빛 기둥
	block(-.44,-.03,FLOOR-.3,9.45,-.30,.12,"coat_8d98a3")
	block(-.31,-.20,FLOOR+1.42,FLOOR+1.60,.12,.125,DARK)
	restaurant(l)
	lane_floor(l)

## 계단실. 골목 쪽이 높고 뒤로 가며 비스듬히 낮아진다. home 은 큰길 쪽 옆벽이다.
func stair_top(depth: float,low: float,peak: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := [Vector2(.0,EAVE),Vector2(depth,EAVE),Vector2(depth,peak),Vector2(.0,low)]
	var way := home.basis.inverse()*Vector3((LANE_END_NEAR-RIGHT_FRONT).normalized().x,0.,(LANE_END_NEAR-RIGHT_FRONT).normalized().y)*STAIR
	var front := near.map(func(p: Vector2) -> Vector3: return home*Vector3(p.x,p.y,0.))
	var back := near.map(func(p: Vector2) -> Vector3: return home*(Vector3(p.x,p.y,0.)+way))
	var middle := Vector3.ZERO
	for i in 4:
		middle += (front[i]+back[i])*.125
	var faces := [front,back]
	for i in 4:
		faces.append([front[i],front[(i+1)%4],back[(i+1)%4],back[i]])
	for f: Array in faces:
		var n: Vector3 = (f[1]-f[0]).cross(f[2]-f[0]).normalized()
		var flip: bool = n.dot((f[0]+f[2])*.5-middle)<0.
		if flip:
			n = -n
		for k: int in ([0,1,2,0,2,3] if flip else [0,2,1,0,3,2]):
			tool.set_normal(n)
			tool.add_vertex(f[k])
	var node := MeshInstance3D.new()
	node.name = "StairTop"
	node.mesh = tool.commit()
	node.material_override = part_material(SIDING)
	add_child(node)
	span(front[2]+Vector3.UP*.04,front[3]+Vector3.UP*.04,.16,.07,"coat_8d9191")

func lid_over() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var ring := [RIGHT_FRONT,HOUSE_BACK,TOWER_FAR,LANE_END_FAR,LANE_END_NEAR]
	for i in range(1,4):
		for p: Vector2 in [ring[0],ring[i],ring[i+1]]:
			tool.add_vertex(Vector3(p.x,EAVE-.05,p.y))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color("77756f")
	tar.roughness = .95
	tar.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = tar
	add_child(node)

## 유리 살을 겹친 좁은 들창
## 골목 안쪽에 이어 선 흰 집들(N402 H135·H180, N416 H135). 걷는 길에서는 골목 너머로만 보인다. 깊이는 추정이다.
const INNER := Vector2(170.35,22.75)
const INNER_WAY := Vector2(.355,.935)
func back_lane() -> void:
	const WALL_A := "smooth_c2c0b8"
	const WALL_B := "smooth_b4b7b8"
	const RAIL := "coat_4a4644"
	const FOOT_Y := 2.35
	var deep := Vector2(INNER_WAY.y,-INNER_WAY.x)
	var a := INNER
	var b := INNER+INNER_WAY*6.6
	var c := INNER+INNER_WAY*18.8
	# 모퉁이의 4층집. 가로 골목 쪽 1층은 내린 셔터, 위는 난간 달린 넓은 창이다.
	stand(a+deep*6.4,a)
	var wide := [Rect2(1.5,6.15,3.4,1.25),Rect2(1.5,9.05,3.4,1.25)]
	var gate := Rect2(1.7,FOOT_Y,3.5,2.75)
	wall(.0,6.4,FOOT_Y,11.6,-.25,.0,wide+[gate],WALL_A)
	block(gate.position.x,gate.end.x,FOOT_Y,gate.end.y,-.20,-.12,"rib_7f8894")
	block(gate.position.x-.1,gate.end.x+.1,gate.end.y,gate.end.y+.26,-.05,.22,"coat_5b5f63")
	for hole: Rect2 in wide:
		wide_window(hole,4)
		lane_rail(hole,RAIL)
	block(.0,6.4,8.42,8.47,-.02,.02,"coat_a09e96")
	stand(a,b)
	var holes := [Rect2(1.6,6.2,1.35,1.2),Rect2(4.4,6.5,.95,.8),Rect2(1.6,9.1,1.35,1.2),Rect2(4.4,9.2,.6,1.1)]
	var doors := [Rect2(.7,FOOT_Y,1.6,2.35),Rect2(3.9,FOOT_Y,.95,2.2)]
	wall(.0,6.6,FOOT_Y,11.6,-.25,.0,holes+doors,WALL_A)
	for i in 4:
		wide_window(holes[i],3 if i%2==0 else 1)
		if i%2==0:
			lane_rail(holes[i],RAIL)
	for door: Rect2 in doors:
		block(door.position.x,door.end.x,FOOT_Y,door.end.y,-.18,-.12,"coat_3b3a3a")
		block(door.position.x+.12,door.end.x-.12,FOOT_Y+1.0,door.end.y-.15,-.12,-.11,"pane_4c555a")
		block(door.position.x-.1,door.end.x+.1,door.end.y+.04,door.end.y+.09,.0,.45,"coat_5b5f63")
	tube(pipes,home*Vector3(6.35,7.,.07),.045,9.2,"a9a79f")
	# 물러난 4층과 검게 젖은 옥상 턱
	block(.9,6.6,11.6,14.0,-5.6,-1.2,"smooth_a3a098")
	block(.0,6.6,11.5,11.6,-6.4,-.02,"8f8c84")
	block(1.5,3.3,12.35,13.5,-1.2,-1.17,PANE)
	for y: float in [11.98,12.38]:
		span(home*Vector3(.05,y,-.12),home*Vector3(6.55,y,-.12),.04,.04,RAIL)
	for i in 8:
		block(.05+.925*i,.09+.925*i,11.6,12.4,-.14,-.10,RAIL)
	# 띠창이 이어진 5층 사무실과 그 앞에 내민 차양
	stand(b,c)
	var bands := []
	for level in 5:
		bands.append(Rect2(.6,3.6+2.85*level if level else 3.5,10.9,1.45))
	wall(.0,12.2,FOOT_Y,17.2,-.25,.0,bands,WALL_B)
	for hole: Rect2 in bands:
		block(hole.position.x,hole.end.x,hole.position.y,hole.end.y,-.16,-.12,"pane_46535c")
		for i in 9:
			var x := lerpf(hole.position.x+.025,hole.end.x-.025,i/8.)
			block(x-.026,x+.026,hole.position.y,hole.end.y,-.12,.025,"coat_a9aeb0")
		for y: float in [hole.position.y+.02,hole.position.y+.5,hole.end.y-.02]:
			block(hole.position.x,hole.end.x,y-.03,y+.03,-.12,.03,"coat_a9aeb0")
	block(.0,12.2,5.35,5.48,-.05,.95,"smooth_a9a9a4")
	block(-.03,12.23,17.2,17.35,-.3,.08,"8f918c")
	stand(b+deep*6.4,b)
	block(.0,6.4,11.4,17.2,-.25,.0,WALL_B)
	stand(c,c+deep*6.4)
	block(.0,6.4,FOOT_Y,17.2,-.25,.0,WALL_B)
	stand(c+deep*6.4,a+deep*6.4)
	block(.0,18.8,FOOT_Y,11.6,-.25,.0,WALL_A)
	block(.0,12.2,11.6,17.2,-.25,.0,WALL_B)
	block(.0,12.2,17.1,17.2,-6.4,.0,"8f918c")
	# 집 앞의 화분들
	stand(a,b)
	var spots := []
	for i in 6:
		var x: float = [.15,.5,2.7,3.1,3.5,5.3][i]
		block(x-.15,x+.15,FOOT_Y+.1,FOOT_Y+.44,.18,.48,["7b5a45","8a8780","6d5140"][i%3])
		spots.append(Vector3(x,FOOT_Y+.42,.33))
	bush(spots,1.4)
	# 벽 밑까지 이어지는 아스팔트
	var out := -deep
	tar([a+deep*6.5-INNER_WAY*2.4,a+out*1.9-INNER_WAY*2.4,c+out*1.9,c+deep*.1,a+deep*.1,a+deep*6.5],[2.50,2.50,2.50,2.64,2.64,2.64])

func lane_rail(hole: Rect2,tint: String) -> void:
	var x0 := hole.position.x-.08
	var x1 := hole.end.x+.08
	for y: float in [hole.position.y-.06,hole.position.y+.48]:
		span(home*Vector3(x0,y,.26),home*Vector3(x1,y,.26),.03,.03,tint)
	var many := int((x1-x0)/.16)
	for i in many+1:
		var x := lerpf(x0,x1,float(i)/many)
		block(x-.008,x+.008,hole.position.y-.06,hole.position.y+.48,.252,.268,tint)
	for x: float in [x0,x1]:
		block(x-.014,x+.014,hole.position.y+.45,hole.position.y+.49,.0,.27,tint)

## 바깥 가장자리는 길바닥 밑으로 살짝 숨겨 이음새가 보이지 않게 한다.
func tar(ring: Array,heights: Array) -> void:
	var points := PackedVector2Array(ring)
	var order := Geometry2D.triangulate_polygon(points)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		tool.set_normal(Vector3.UP)
		tool.set_color(Color(.0963,.0963,.1011))
		tool.set_uv(Vector2(3.,-512.))
		tool.add_vertex(Vector3(points[i].x,heights[i],points[i].y))
	for i in range(0,order.size(),3):
		var flip := (points[order[i+1]]-points[order[i]]).cross(points[order[i+2]]-points[order[i]])<0.
		for n: int in ([0,2,1] if flip else [0,1,2]):
			tool.add_index(order[i+n])
	var node := MeshInstance3D.new()
	node.name = "BackTar"
	node.mesh = tool.commit()
	node.material_override = road
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func louver(hole: Rect2) -> void:
	var a := hole.position
	var b := hole.end
	block(a.x,b.x,a.y,b.y,-.16,-.12,"pane_2c3c4c")
	for i in 9:
		var y := lerpf(a.y,b.y,(i+.5)/9.)
		piece(home*Vector3((a.x+b.x)*.5,y,-.085),Vector3(b.x-a.x,.010,.085),"pane_4a6076",home.basis*Basis(Vector3.RIGHT,.9))
	for x: float in [a.x+.02,b.x-.02]:
		block(x-.035,x+.035,a.y-.03,b.y+.03,-.14,.03,"coat_c9ccca")
	for y: float in [a.y+.005,b.y-.005]:
		block(a.x,b.x,y-.03,y+.03,-.14,.03,"coat_c9ccca")

func wide_window(hole: Rect2,across: int) -> void:
	var a := hole.position
	var b := hole.end
	block(a.x,b.x,a.y,b.y,-.16,-.12,"pane_39434a")
	# 안쪽에 반쯤 드리운 커튼
	block(a.x+.06,lerpf(a.x,b.x,.48),a.y+.05,b.y-.05,-.12,-.115,"d2d2ca")
	for i in across+1:
		var x := lerpf(a.x+.025,b.x-.025,float(i)/across)
		block(x-.026,x+.026,a.y,b.y,-.12,.025,"coat_c9ccca")
	for y: float in [a.y+.02,b.y-.02]:
		block(a.x-.02,b.x+.02,y-.035,y+.035,-.12,.04,"coat_c9ccca")
	if across==2:
		# 3층 창의 낮은 난간
		for y: float in [a.y+.12,a.y+.46]:
			span(home*Vector3(a.x-.05,y,.20),home*Vector3(b.x+.05,y,.20),.025,.025,"coat_4a4644")
		for i in 9:
			var x := lerpf(a.x-.04,b.x+.04,i/8.)
			block(x-.008,x+.008,a.y+.12,a.y+.46,.192,.208,"coat_4a4644")
		for x: float in [a.x-.04,b.x+.04]:
			block(x-.012,x+.012,a.y+.44,a.y+.47,.0,.21,"coat_4a4644")

## 낡은 널판을 두른 1층 식당. 상호는 지어냈다.
func restaurant(l: float) -> void:
	const HEAD := FLOOR+2.32
	var gaps := [Rect2(.72,FLOOR+.05,.44,2.0),Rect2(3.38,FLOOR+.42,2.05,HEAD-FLOOR-.42),Rect2(6.02,FLOOR,3.5,HEAD-FLOOR)]
	wall(.0,l,FLOOR-.45,FLOOR+.10,-.25,.03,[Rect2(6.02,FLOOR,3.5,.5)],"smooth_9a9b98")
	# 널은 모두 같은 나무다. 사이마다 어두운 틈을 둔다.
	wall(.0,l,FLOOR+.10,PLANK_TOP,-.25,-.02,gaps,DARK)
	var n := roundi(l/.19)
	for i in n:
		var from := l*i/n+.004
		var to := l*(i+1)/n-.004
		var low := FLOOR+.10
		for gap: Rect2 in gaps:
			if to>gap.position.x and from<gap.end.x:
				var mid := (from+to)*.5
				if mid<gap.position.x:
					to = minf(to,gap.position.x)
				elif mid>gap.end.x:
					from = maxf(from,gap.end.x)
				else:
					if gap.position.y>low+.1:
						block(from,to,low,gap.position.y,-.02,.022,PLANK)
					low = gap.end.y
		block(from,to,low,PLANK_TOP,-.02,.022,PLANK)
	# 왼쪽의 뿌연 유리문
	block(.72,1.16,FLOOR+.05,FLOOR+2.05,-.12,-.10,"pane_b9beb6")
	for x: float in [.74,1.14]:
		block(x-.03,x+.03,FLOOR+.05,FLOOR+2.08,-.12,.03,"oak_42312a")
	block(.70,1.18,FLOOR+1.02,FLOOR+1.10,-.11,-.05,"oak_42312a")
	# 큰 유리창과 어귀
	block(3.38,5.43,FLOOR+.42,HEAD,-.90,-.86,"241d19")
	block(6.02,9.52,FLOOR,HEAD,-1.60,-1.56,"241d19")
	block(3.38,5.43,FLOOR+.42,HEAD,-.10,-.09,"pane_252b2d")
	block(7.42,9.52,FLOOR+.02,HEAD,-.62,-.61,"pane_252b2d")
	block(6.02,9.52,FLOOR-.30,FLOOR,-1.6,.02,"smooth_8d8e8c")
	for x: float in [3.41,4.40,5.40]:
		block(x-.03,x+.03,FLOOR+.42,HEAD,-.12,-.02,"oak_3b2c24")
	for y: float in [FLOOR+.45,HEAD-.03]:
		block(3.38,5.43,y-.035,y+.035,-.12,.03,"oak_3b2c24")
	for x: float in [6.05,9.49]:
		block(x-.04,x+.04,FLOOR,HEAD,-1.6,.02,"oak_3b2c24")
	for x: float in [7.42,8.46,9.44]:
		block(x-.035,x+.035,FLOOR,HEAD,-.66,-.56,"oak_3b2c24")
	block(6.02,9.52,HEAD-.05,HEAD+.02,-1.6,.02,"oak_3b2c24")
	# 붉은 나무문
	block(6.36,7.36,FLOOR+.03,HEAD-.05,-.66,-.61,"oak_6b3f2c")
	block(6.05,6.36,FLOOR,HEAD,-.66,-.61,"oak_42312a")
	for x: float in [6.52,6.95]:
		block(x,x+.27,FLOOR+.95,FLOOR+2.0,-.61,-.60,"pane_2f383d")
	for x: float in [6.50,6.93]:
		block(x,x+.31,FLOOR+.20,FLOOR+.80,-.61,-.59,"oak_5b3525")
	block(7.27,7.30,FLOOR+.95,FLOOR+1.25,-.61,-.55,IRON)
	# 분필로 쓴 차림표
	var turn := atan2(home.basis.z.x,home.basis.z.z)
	for board: Array in [[1.72,2.46,FLOOR+1.15,FLOOR+1.95,"石窯ピザ\nマルゲリータ\nしらすとレモン\nきのこ",.082],[1.80,2.44,FLOOR+.52,FLOOR+1.08,"珈琲\nレモネード\n麦酒",.078],[2.66,3.16,FLOOR+1.12,FLOOR+1.95,"お持ち帰り\n出来ます",.082],[5.50,5.94,FLOOR+.55,FLOOR+2.0,"本日の\n石窯\nー\n昼 十一時\n夜 五時",.085]]:
		block(board[0],board[1],board[2],board[3],.022,.045,"coat_262b2c")
		letter(board[4],home*Vector3((float(board[0])+float(board[1]))*.5,(float(board[2])+float(board[3]))*.5,.049),board[5],"d8d8d0",turn,26.)
	piece(home*Vector3(2.1,FLOOR+2.12,.17),Vector3(.92,.02,.34),"coat_8b8f90",home.basis*Basis(Vector3.RIGHT,.5))
	block(2.72,2.90,FLOOR+.35,FLOOR+.92,.022,.10,"coat_6f7577")
	# 간판. 도톰한 흰 글자와 레몬 한 조각
	raised("SHIOBE",7.45,5.62,.36)
	raised("PIZZA",7.45,5.33,.15)
	for part: Array in [[6.40,7.02],[7.88,8.50]]:
		block(part[0],part[1],5.30,5.36,.022,.06,"coat_e3e3dd")
	for ring: Array in [[.24,.05,"coat_c79a2e"],[.20,.06,"coat_e8dcae"],[.17,.066,"coat_d8b23c"]]:
		tube(pipes,Vector3.ZERO,1.,1.,ring[2])
		pipes[ring[2]][-1] = Transform3D(home.basis*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(ring[0],ring[1],ring[0])),home*Vector3(5.92,5.52,.05))
	for k in 4:
		piece(home*Vector3(5.92,5.52,.085),Vector3(.33,.014,.006),"coat_e8dcae",home.basis*Basis(Vector3.BACK,k*PI*.25))
	# 널로 짠 화분과 디딤돌, 문가의 흰 화분
	for box: Array in [[3.25,5.72],[8.25,9.95]]:
		planter(box[0],box[1])
	block(5.95,8.20,2.45,FLOOR-.02,.02,.66,"smooth_9a9b98")
	tube(pipes,home*Vector3(5.86,FLOOR+.02,.86),.13,.30,"coat_d9d9d3")
	bush([Vector3(5.86,FLOOR+.16,.86)],1.5)
	tube(pipes,home*Vector3(.62,FLOOR+.10,.25),.13,.34,"oak_5d483a")
	# 벽 밑 배수로의 붉은 띠
	for i in 6:
		var a := l*i/6.
		var b := l*(i+1)/6.
		span(home*Vector3(a,lane_height(a)+.082,.80),home*Vector3(b,lane_height(b)+.082,.80),.20,.05,"smooth_33201e")

func raised(words: String,x: float,y: float,tall: float) -> void:
	var text := TextMesh.new()
	text.font = HareFonts.of(HareFonts.GOTHIC)
	text.font_size = 64
	text.pixel_size = tall/46.
	text.depth = .045
	text.text = words
	text.curve_step = 1.
	var node := MeshInstance3D.new()
	node.name = "SignLetters"
	node.mesh = text
	node.material_override = part_material("coat_e3e3dd")
	node.transform = Transform3D(home.basis,home*Vector3(x,y,.045))
	node.visibility_range_end = 70.
	add_child(node)

func planter(x0: float,x1: float) -> void:
	const TOP := 3.24
	for k in 3:
		var y := 2.55+.232*k
		block(x0,x1,y,y+.222,.60,.635,"oak_7a7c79")
		for x: float in [x0,x1-.035]:
			block(x,x+.035,y,y+.222,.08,.60,"oak_7a7c79")
	block(x0+.03,x1-.03,2.55,TOP-.09,.05,.60,"smooth_4b3d31")
	var spots := []
	var n := roundi((x1-x0)/.34)
	for i in n:
		spots.append(Vector3(x0+.2+(x1-x0-.4)*i/maxf(1.,n-1.),TOP-.10,.33+.08*sin(i*2.3)))
	bush(spots,1.9)

func bush(spots: Array,tall: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = HareBorder.new().build(false,false)
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*2.39)*Basis.from_scale(Vector3(tall*.8,tall*(1.+.25*sin(i*1.9)),tall*.8)),home*(spots[i] as Vector3)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_end = 60.
	add_child(node)

## 집 앞까지 이어진 골목 바닥. 구운 땅은 여기가 풀밭이라 얇은 아스팔트로 덮는다. 높이는 구운 바닥에서 쟀다.
func lane_height(x: float) -> float:
	return lerpf(2.735,2.572,clampf(x/10.6,0.,1.))

func lane_floor(l: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 12
	for i in N+1:
		var x := lerpf(-.3,l+1.3,float(i)/N)
		for row: Array in [[-.05,.105],[1.55,.085],[LANE_WIDE,.004]]:
			var p := home*Vector3(x,lane_height(x)+float(row[1]),row[0])
			tool.set_normal(Vector3.UP)
			# 구운 골목 바닥과 같은 색과 표시값
			tool.set_color(Color(.0963,.0963,.1011))
			tool.set_uv(Vector2(3.,-512.))
			tool.add_vertex(p)
	for i in N:
		for k in 2:
			var a := i*3+k
			for n: int in [a,a+3,a+1,a+1,a+3,a+4]:
				tool.add_index(n)
	var node := MeshInstance3D.new()
	node.name = "LaneTar"
	node.mesh = tool.commit()
	node.material_override = road
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
const LANE_WIDE := 2.45

## 비늘벽집과 그 앞 화분. 걷는 쪽에서 묻는다.
static func blocked(at: Vector2) -> bool:
	var ring := PackedVector2Array([RIGHT_FRONT,HOUSE_BACK,TOWER_FAR,LANE_END_FAR,LANE_END_NEAR])
	if Geometry2D.is_point_in_polygon(at,ring):
		return true
	for i in 5:
		if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,ring[i],ring[(i+1)%5]))<.28*.28:
			return true
	var way := (LANE_END_NEAR-RIGHT_FRONT).normalized()
	var x := (at-RIGHT_FRONT).dot(way)
	var out := (at-RIGHT_FRONT).dot(Vector2(-way.y,way.x))
	return out>0. and out<.90 and ((x>3.0 and x<6.1) or (x>8.0 and x<10.2))

func pair_window(hole: Rect2) -> void:
	var x0 := hole.position.x
	var x1 := hole.end.x
	var y0 := hole.position.y
	var y1 := hole.end.y
	block(x0,x1,y0,y1,-.14,-.10,"pane_39434a")
	block(x0+.05,lerpf(x0,x1,.48),y0+(y1-y0)*.35,y1-.04,-.10,-.09,"d9d8cf")
	for x: float in [x0+.025,(x0+x1)*.5,x1-.025]:
		block(x-.028,x+.028,y0,y1,-.11,.03,"b7bab8")
	for y: float in [y0+.025,y1-.32,y1-.025]:
		block(x0,x1,y-.025,y+.025,-.11,.03,"b7bab8")
	block(x0-.06,x1+.06,y0-.06,y0,-.05,.08,"a7abaa")
