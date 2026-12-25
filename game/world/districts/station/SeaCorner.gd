extends "res://world/districts/station/CornerBank.gd"
## 은행 골목 맞은편의 생선가게(浜凪)와 뒤의 비늘판 3층집(N382·N384·N377).
## 겨자빛 앞벽이 분홍 처마 위로 올라오고, 처마 밑은 뿌연 유리 미닫이와 띠창 아래 갈색 널벽, 줄무늬 차양의 가게다(N384 H135·H180). 뒤쪽 깊이는 추정이다.
const LEFT_FRONT := Vector2(168.20,1.38)
const RIGHT_FRONT := Vector2(163.38,6.62)
const TOWER_NEAR := Vector2(165.20,9.80)
const TOWER_FAR := Vector2(171.50,6.90)
const FLOOR := 2.93
const MUSTARD := "band_998b72"
const SIDING := "siding_c6cccb"
const DARK := "2b2520"
const SASHES := "coat_c5beaa"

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
	stand(RIGHT_FRONT,TOWER_NEAR)
	var side := RIGHT_FRONT.distance_to(TOWER_NEAR)
	block(.0,side,FLOOR-.2,TOP,-.22,.0,MUSTARD)
	block(-.05,side,TOP,TOP+.09,-.28,.07,"57452f")
	block(.0,side,FLOOR-.2,FLOOR+.75,.0,.05,"8d877a")
	# 골목 쪽으로 늘어뜨린 주황 줄무늬 천
	for i in 13:
		block(.18+.17*i,.35+.17*i,5.10+.03*sin(i*1.7),6.25,.10,.125,"d9772f" if i%2 else "efe0c2")
	span(home*Vector3(.12,6.27,.11),home*Vector3(2.46,6.27,.11),.035,.035,IRON)
	window(Rect2(1.1,4.0,1.3,.8),.05,2,[])
	tube(pipes,home*Vector3(3.2,5.9,.10),.045,6.4,"a99f8c")
	stand(TOWER_FAR,LEFT_FRONT)
	block(.0,TOWER_FAR.distance_to(LEFT_FRONT),FLOOR-.2,TOP,-.22,.0,MUSTARD)
	var lid := SurfaceTool.new()
	lid.begin(Mesh.PRIMITIVE_TRIANGLES)
	lid.set_normal(Vector3.UP)
	for p: Vector2 in [LEFT_FRONT,TOWER_FAR,TOWER_NEAR,LEFT_FRONT,TOWER_NEAR,RIGHT_FRONT]:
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
	block(-1.35,7.42,6.10,6.22,-.05,OUT,"rib_5a4a42")
	block(-1.40,7.45,6.42,7.32,OUT-.02,OUT+.12,"rib_d9cdd1")
	for y: float in [6.40,7.36]:
		block(-1.42,7.48,y-.035,y+.035,OUT-.05,OUT+.16,"b7aa9f")
	block(7.33,7.47,6.42,7.32,-.65,OUT+.10,"rib_d9cdd1")
	block(-1.40,7.44,6.22,6.42,OUT-.20,OUT+.04,"5a5049")
	for i in 5:
		var x := -.9+2.05*i
		block(x-.05,x+.05,5.96,6.10,.0,OUT,"5a5049")
	# 과자점 줄의 처마(ShoreRow)와 이어 샛길 위도 덮는다.
	var near := home*Vector3(-1.38,6.90,OUT+.05)
	var far := Vector3(168.75,7.0,-2.91)
	# 골이 세로로 서도록 x 가 처마를 따라가게 놓는다.
	var along := (far-near).normalized()
	piece((near+far)*.5,Vector3(near.distance_to(far),.97,.13),"rib_d9cdd1",Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized())
	for y: float in [-.47,.47]:
		span(near+Vector3.UP*y,far+Vector3.UP*y,.20,.07,"b7aa9f")
	# 앞판 뒤에 바로 붙는 지붕판. 양쪽 처마와 겹쳐 사이로 하늘이 비치지 않는다.
	var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized()
	piece((near+far)*.5+Vector3(0,-.42,0)+turn.z*1.42,Vector3(near.distance_to(far)+.5,.07,2.9),"rib_5a4a42",turn)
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

## 처마 뒤로 솟은 옅은 비늘판 3층집
func tower() -> void:
	const TOP := 15.3
	stand(TOWER_FAR,TOWER_NEAR)
	var l := TOWER_FAR.distance_to(TOWER_NEAR)
	var hole := Rect2(.42,11.75,2.25,1.45)
	wall(.0,l,FLOOR-.3,TOP,-.25,.0,[hole],SIDING)
	pair_window(hole)
	block(-.06,l+.06,TOP,TOP+.10,-.32,.07,"8d9191")
	for x: float in [.0,l*.52,l]:
		block(x-.035,x+.035,FLOOR,TOP,-.02,.022,"a9afae")
	var lane := Vector2(.355,.935).normalized()
	stand(TOWER_NEAR,TOWER_NEAR+lane*5.4)
	var holes := [Rect2(1.0,6.2,1.5,1.2),Rect2(1.0,9.0,1.5,1.2),Rect2(1.0,11.8,1.5,1.2),Rect2(3.5,9.0,.8,.9),Rect2(3.5,11.8,.8,.9)]
	wall(.0,5.4,FLOOR-.3,TOP,-.25,.0,holes,SIDING)
	for rect: Rect2 in holes:
		pair_window(rect)
	block(-.06,5.46,TOP,TOP+.10,-.32,.07,"8d9191")
	tube(pipes,home*Vector3(.35,9.0,.07),.045,12.4,"b9bdbb")
	block(2.9,4.5,FLOOR,FLOOR+2.1,.0,.05,"7a7f7d")
	stand(TOWER_FAR+lane*5.4,TOWER_FAR)
	block(.0,5.4,FLOOR-.3,TOP,-.25,.0,SIDING)
	stand(TOWER_NEAR+lane*5.4,TOWER_FAR+lane*5.4)
	block(.0,l,FLOOR-.3,TOP,-.25,.0,SIDING)
	stand(TOWER_FAR,TOWER_NEAR)
	block(.1,l-.1,TOP-.20,TOP-.10,-5.3,-.1,"8f908c")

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
