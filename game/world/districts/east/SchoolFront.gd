extends "res://world/districts/east/ShrineSteps.gd"
## 참배 돌계단 꼭대기에서 학교 쪽 계단까지의 길. N110·N107·N103 사진에서 읽었다.
## 동쪽 갈색 널벽 단층집, 서쪽 돌 옹벽과 철망·등나무 시렁, 둥근 지붕 체육관의 앞면, 화강암 계단과 돌기둥.
## 자리는 tools/world/school_front.py와 같다. 뒤쪽 모습과 체육관 지붕의 안쪽은 추정이다.
const HOUSE_AT := Vector3(285.14,0,-181.28)
const HOUSE_X := Vector3(.41472,0,.90995)
const GYM_AT := Vector3(274.6,0,-167.2)
const GYM_X := Vector3(-.2627,0,-.9649)
const GYM_LONG := 18.66
const GYM_EAVE := 28.5
const GYM_CROWN := 32.3
const CREAM_STEEL := "6#cbc8ba"
const CREAM_WALL := "2#9a9a95"
const RAIL_BLACK := "2c2f33"
const WALL_LINE := [Vector2(243.2,157.0),Vector2(243.35,155.2),Vector2(243.75,154.1),Vector2(244.5,153.75),Vector2(245.9,154.2),Vector2(247.8,155.0),Vector2(250.1,155.9),Vector2(252.4,156.9),Vector2(254.5,157.9),Vector2(256.75,159.2),Vector2(258.95,160.6),Vector2(261.35,161.35),Vector2(271.1,164.08),Vector2(276.0,165.5),Vector2(280.6,166.98),Vector2(283.0,167.95),Vector2(283.75,168.75),
	Vector2(283.3,170.6),Vector2(281.9,173.2),Vector2(280.35,175.4),Vector2(279.3,176.75)]
const REST_LINE := [Vector2(278.75,178.35),Vector2(277.1,181.3),Vector2(276.3,182.75)]
# 운동장 쇠문 기둥의 가운데
const GATE := [Vector2(279.52,176.62),Vector2(278.80,177.95)]
const Stones := preload("res://world/districts/east/StoneFace.gd")
# 묵은 잿빛에 갈색이 섞인 거친 돌(N139·N138·N128)
const SLATE := ["62615f","55544f","6b6661","5d5d5e","75706a","4c4c4b","666059","585856","706a63"]
var level_of: Callable
var ground_skin: Node3D
var rubble: Material
# 계단 가운데 손잡이가 지나는 단. HillGoods.gd가 관을 세운다.
var rail_line := []

func part_material(tint: String) -> Material:
	if tint=="rubble" and rubble:
		return rubble
	return super.part_material("8a8172" if tint=="rubble" else tint)

func build_front(record: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	level_of = height
	ground_skin = village
	rubble = village.finish("Masonry")
	frame(HOUSE_AT,HOUSE_X)
	back_house()
	close("SchoolHouse_")
	frame(GYM_AT,GYM_X)
	gym_wall()
	gym_roof()
	gym_stairs()
	close("SchoolGym_")
	wall = Transform3D.IDENTITY
	school_wall()
	# 골목 바닥. 옹벽을 따라 갈색 집 앞(N128)까지 간다.
	HareAlleyFloor.build(self,WALL_LINE.slice(3,11),road_at)
	close("SchoolYard_")
	# 손잡이가 지나는 자리. 가운데에서 오른쪽으로 40 cm다(school_front.py RAIL).
	for lip: Array in record.lips.slice(1):
		var way := Vector2(lip[3]-lip[0],lip[4]-lip[1]).normalized()
		rail_line.append([lip[0]+way.x*2.35,lip[1]+way.y*2.35,lip[2]])
	upper_house()
	wall = Transform3D.IDENTITY
	gate_top()
	big_pole()
	finish_tubes(tubes,12)
	close("SchoolSteps_")

# 갈색 집 뒤에 붙은 두 층 집과 집터 바닥. 길에서는 지붕 끝만 보인다. 앞의 갈색 집은 GateHouse.gd가 짓는다.
func back_house() -> void:
	prism([at(.5,-.2),at(11.3,-.2),at(11.2,-18.0),at(1.5,-18.0),at(.5,-9.6)],15.5,19.05,"s#6b6860")
	prism([at(1.8,-10.6),at(8.6,-10.6),at(8.6,-17.2),at(1.8,-17.2)],18.6,23.3,"2#b3a994")
	gable_roof(5.2,3.4,24.8,23.3,-17.6,-10.3,TILE,FASCIA)
	prism([at(5.0,-10.6),at(5.4,-10.6),at(5.4,-17.2),at(5.0,-17.2)],23.3,24.75,"2#b3a994")
	for z: float in [-12.2,-15.2]:
		for y: float in [20.2,22.4]:
			b(1.77,y,z,.05,1.05,1.7,ALU)
			b(1.74,y,z,.04,.92,1.56,PANE)

# --- 체육관 --------------------------------------------------------------

func arch(x: float) -> float:
	var t := clampf(absf(x-GYM_LONG*.5)/(GYM_LONG*.5),0.,1.)
	return GYM_EAVE+(GYM_CROWN-GYM_EAVE)*sqrt(maxf(0.,1.-pow(t,2.2)))

func gym_wall() -> void:
	var n := 48
	for i in n:
		var x := (i+.5)*GYM_LONG/n
		var high := minf(arch(x-GYM_LONG/n*.5),arch(x+GYM_LONG/n*.5))
		b(x,(24.2+high)*.5,.32,GYM_LONG/n+.002,high-24.2,.14,CREAM_STEEL)
		# 붉은 지붕 끝단
		bar(Vector3(x-GYM_LONG/n*.5,arch(x-GYM_LONG/n*.5)+.03,.42),Vector3(x+GYM_LONG/n*.5,arch(x+GYM_LONG/n*.5)+.03,.42),.16,"8d4a3a")
	b(GYM_LONG*.5,21.4,.30,GYM_LONG,5.7,.16,CREAM_WALL)
	b(GYM_LONG*.5,24.16,.42,GYM_LONG,.20,.30,"b9b4a4")
	# 꼭대기의 긴 환기창
	b(GYM_LONG*.5+.4,30.9,.41,4.4,.62,.04,"4b4e4e")
	for i in 5:
		b(GYM_LONG*.5-1.4+i*.9,30.9,.44,.05,.62,.03,"8c8b82")
	for x: float in [.12,GYM_LONG-.12]:
		b(x,24.0,.44,.26,9.4,.24,CREAM_WALL)
	# 발코니
	b(10.5,24.28,1.02,14.6,.16,1.35,"a2a29c")
	b(10.5,24.12,1.60,14.6,.22,.14,"8d8d87")
	for y: float in [24.75,25.35]:
		bar(Vector3(3.3,y,1.62),Vector3(17.8,y,1.62),.035,RAIL_BLACK)
	for i in 60:
		b(3.3+i*.2458,24.86,1.62,.018,.98,.018,RAIL_BLACK)
	bar(Vector3(3.3,25.9,.46),Vector3(9.0,25.9,.46),.03,"5b5a52")
	bar(Vector3(9.0,25.55,.46),Vector3(17.6,25.55,.46),.03,"5b5a52")
	# 아래층: 창, 붉은 두 짝 문, 낮은 단
	pane(5.9,8.1,20.75,22.3,.39,2)
	b(7.0,21.5,.42,2.0,1.35,.01,"8d9391")
	b(10.2,20.45,.40,2.35,3.0,.05,"9a9584")
	for x: float in [9.65,10.75]:
		b(x,20.32,.44,1.02,2.55,.05,"6d3a33")
		b(x,20.95,.475,.72,.62,.02,"39443f")
		b(x+(.36 if x<10. else -.36),20.05,.49,.05,.24,.05,"c4bfae")
	b(10.2,22.35,.70,2.9,.10,.75,"a2a29c")
	for i in 3:
		b(9.2,18.95-.16*i,1.1+.4*i,7.0,.18,.8,"s#8c8d89")
	for x: float in [14.2,16.5]:
		pane(x-.9,x+.9,20.3,21.7,.39,2,"8d9490")
		for k in 5:
			b(x-.72+k*.36,21.0,.47,.03,1.3,.02,"dedbd0")
	for x: float in [8.75,12.4]:
		bar(Vector3(x,18.8,.45),Vector3(x,24.1,.45),.09,"c4bfae")
	b(12.9,19.3,1.0,.55,.9,.5,"7fa6c4")

func gym_roof() -> void:
	const DEEP := 25.7
	# 서쪽 벽은 남쪽 절반이 3.4 m 더 나와 있다.
	const LONG := 29.1
	var n := 22
	for i in n:
		var x0 := GYM_LONG*i/n
		var x1 := GYM_LONG*(i+1)/n
		var a := Vector3(x0,arch(x0)+.02,-DEEP*.5+.3)
		var c := Vector3(x1,arch(x1)+.02,-DEEP*.5+.3)
		var turn := wall.basis*Basis(Vector3.BACK,atan2(c.y-a.y,c.x-a.x))
		var deep := DEEP
		piece(wall*((a+c)*.5+Vector3(0,0,(DEEP-deep)*.5)),Vector3(a.distance_to(c)+.03,.12,deep+.5),"6#7b817d",turn)
	# 뒤쪽 마구리와 옆벽의 윗부분
	for i in 24:
		var x := (i+.5)*GYM_LONG/24.
		b(x,(26.4+arch(x))*.5-.05,-DEEP+.1,GYM_LONG/24.+.002,arch(x)-26.4,.14,CREAM_STEEL)
	for x: float in [.05,GYM_LONG-.05]:
		b(x,27.6,-DEEP*.5,.14,2.0,DEEP,CREAM_STEEL)
	# 서쪽 별채는 둥근 지붕이 덮지 않는 평지붕이다(N111·N102).
	b(5.35,27.06,-(LONG+DEEP)*.5,10.9,.14,LONG-DEEP+.1,"s#77746c")
	b(5.35,27.20,-LONG+.06,10.9,.34,.16,"2#8f8569")
	for x: float in [-.02,10.72]:
		b(x,27.20,-(LONG+DEEP)*.5,.16,.34,LONG-DEEP+.1,"2#8f8569")

# 남쪽 끝 참에서 마당으로 내려오는 바깥 계단
func gym_stairs() -> void:
	b(-.45,24.28,1.55,1.9,.16,2.0,"a2a29c")
	for y: float in [24.8,25.35]:
		bar(Vector3(-1.4,y,2.5),Vector3(.5,y,2.5),.035,RAIL_BLACK)
		bar(Vector3(-1.4,y,.6),Vector3(-1.4,y,2.5),.035,RAIL_BLACK)
	for i in 8:
		b(-1.38+i*.25,24.86,2.5,.018,1.0,.018,RAIL_BLACK)
	const STEPS := 28
	for i in STEPS:
		var t := (i+.5)/STEPS
		var x := .5+t*6.0
		var y := 24.3-t*5.5
		b(x,y-.10,1.95,.24,.20,1.05,"a9a494")
	for z: float in [1.42,2.48]:
		bar(Vector3(.4,24.02,z),Vector3(6.5,18.45,z),.26,"b9b4a4")
		for h: float in [.55,1.05]:
			bar(Vector3(.5,24.3+h,z),Vector3(6.5,18.8+h,z),.035,RAIL_BLACK)
		for i in 25:
			var x := .5+i*.25
			b(x,24.3-(x-.5)*.917+.55,z,.018,1.0,.018,RAIL_BLACK)
	# 계단 밑을 막은 칠한 벽
	for i in 10:
		var x := .55+i*.36
		var high := 23.8-(x-.5)*.917
		b(x,(18.3+high)*.5,1.95,.37,high-18.3,.9,"2#b7bfc4")

# --- 학교 쪽 옹벽과 철망 --------------------------------------------------

func road_at(p: Vector2) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else NAN

func school_wall() -> void:
	# 마당 흙
	prism([Vector2(270.6,164.5),Vector2(276.,165.8),Vector2(280.5,167.1),Vector2(282.9,168.1),Vector2(283.55,168.8),Vector2(283.1,170.5),
		Vector2(281.7,173.1),Vector2(280.15,175.3),Vector2(279.1,176.7),Vector2(278.6,178.3),Vector2(276.9,181.4),Vector2(276.1,182.8),Vector2(275.3,183.0),Vector2(270.6,185.),Vector2(274.4,167.6)],17.0,18.78,"s#686258")
	prism([Vector2(270.6,164.5),Vector2(276.,165.8),Vector2(280.5,167.1),Vector2(282.9,168.1),Vector2(283.55,168.8),Vector2(283.1,170.5),Vector2(281.9,172.8),Vector2(273.3,172.6),Vector2(274.4,167.6)],17.0,19.28,"s#686258")
	run_wall(WALL_LINE,true)
	run_wall(REST_LINE,false)
	# 시멘트 문기둥. 쇠문은 HillGoods.gd가 두 기둥 사이에 단다.
	for p: Vector2 in GATE:
		var y := 18.45
		piece(Vector3(p.x,y+.72,-p.y),Vector3(.42,1.75,.42),"s#5b5c5a",Basis(Vector3.UP,-.34))
		piece(Vector3(p.x,y+1.62,-p.y),Vector3(.44,.07,.44),"s#6b6c69",Basis(Vector3.UP,-.34))
		feet.append(Vector3(p.x,y,-p.y))

# 골목 쪽은 사람 키만큼 높고 문 쪽으로 갈수록 낮아진다(N117·N110·N107).
func wall_top(p: Vector2) -> float:
	return lerpf(19.55,18.92,smoothstep(168.5,176.2,p.y))

func run_wall(line: Array,rough: bool) -> void:
	var rails := []
	# 길 높이를 못 읽는 곳은 바로 앞 칸의 높이를 쓴다. 첫 칸은 골목 서쪽 어귀다.
	var known := 14.5 if rough else 18.5
	var bases := []
	var tops := []
	# 골목 동쪽 구간(10~14번 칸)의 돌면은 AlleyEast.gd에서 쌓는다. 모퉁이를 돌아서는 다시 여기서 쌓는다.
	var corner_bases := []
	var corner_tops := []
	# 돌 위의 콘크리트 턱이 지나는 자리(AlleyWall.gd)
	var parapet := []
	for k in line.size()-1:
		var from: Vector2 = line[k]
		var to: Vector2 = line[k+1]
		var length := from.distance_to(to)
		var u := (to-from)/length
		# 길은 진행 방향의 오른쪽(동·남)이다.
		var out := Vector2(u.y,-u.x)
		var x_axis := Vector3(u.x,0,-u.y)
		var turn := Basis(x_axis,Vector3.UP,x_axis.cross(Vector3.UP))
		var count := maxi(1,roundi(length/1.7))
		for i in count:
			var a := from.lerp(to,float(i)/count)
			var c := from.lerp(to,float(i+1)/count)
			var mid := (a+c)*.5
			var road := road_at(mid+out*.75)
			if is_nan(road):
				road = known
			known = road
			var top := wall_top(mid) if rough else 18.98
			var step := a.distance_to(c)
			var center := Vector3(mid.x,0,-mid.y)
			# 위는 거푸집 콘크리트, 아래는 거친 돌
			# 서쪽 골목은 벽이 높아 콘크리트 띠도 넓게 보인다.
			var seam := clampf(road+3.05,maxf(road+.06,top-1.45),maxf(road+.06,top-.52)) if rough else road-.1
			if not rough or k<4:
				piece(center+Vector3.UP*(seam+top)*.5,Vector3(step+.02,top-seam,.24),"s#5b5a55",turn)
				piece(center+Vector3.UP*(top+.02),Vector3(step+.02,.05,.28),"s#858279",turn)
			if rough:
				# 벽 속. 앞면의 거친 돌은 아래에서 하나씩 쌓는다.
				var face := Vector3(out.x,0,-out.y)
				piece(center-face*.02+Vector3.UP*(road-.25+seam)*.5,Vector3(step+.05,seam-road+.25,.28),"rubble",turn)
				if k>3:
					piece(center-face*.05+Vector3.UP*(seam+top)*.5,Vector3(step+.02,top-seam-.06,.12),"s#5b5a55",turn)
					parapet.append([center,face,seam,top+.045])
				var last := k==line.size()-2 and i==count-1
				# 어귀 쪽 다섯 칸은 SchoolPass.gd의 석축이 덮는다. 그 뒤로 조금 물려 잇는다.
				for end: Vector2 in [] if k<5 or (k>=10 and k<15) else ([a,c] if last else ([a-u*.35,a] if bases.is_empty() else [a])):
					(bases if k<10 else corner_bases).append(Vector3(end.x,road-.08,-end.y)+face*.225)
					(tops if k<10 else corner_tops).append(Vector3(end.x,seam+.02,-end.y)+face*.175)
				if k==9 and i==count-1:
					bases.append(Vector3(c.x,road-.08,-c.y)+face*.225)
					tops.append(Vector3(c.x,seam+.02,-c.y)+face*.175)
			# 철망은 AlleyEastGoods.gd가 틀을 이어 붙인다.
			var g := Vector3(a.x,top,-a.y)
			var h := Vector3(c.x,top,-c.y)
			rails.append([g+Vector3.UP*.045,h+Vector3.UP*.045,"hill_fence" if not rough or k>15 else ("gakko_fence_rust" if k>12 else "gakko_fence")])
			var points := ceili(step/.35)
			for j in points:
				var q := a.lerp(c,float(j)/points)
				feet.append(Vector3(q.x,road,-q.y))
	if rough:
		var tail: Vector2 = line[-1]
		var ends: Array = parapet[-1].duplicate()
		ends[0] = Vector3(tail.x,0,-tail.y)
		parapet.append(ends)
		HareAlleyWall.build(self,parapet,.86,1.)
		Stones.wall(self,ground_skin,bases,tops,1.,.30,SLATE,"SchoolStoneFace",139,1.,1.)
		Stones.wall(self,ground_skin,corner_bases,corner_tops,1.,.40,["6a625b","5c5650","756b62","625e59","6e6157","545049"],"SchoolCornerStones",140,1.,.9,{"laid":-1.,"plain":true})
	preload("res://world/districts/east/AlleyEastGoods.gd").fence(self,rails,"SchoolFence" if rough else "SchoolRest")

# --- 학교 쪽 계단 ---------------------------------------------------------

# 계단 오른쪽 위의 크림색 집. 몸체와 지붕은 기존 집을 쓴다.
func upper_house() -> void:
	frame(Vector3(281.1,0,-193.6),Vector3(3.3,0,8.5)/9.118)
	# 계단 쪽은 작은 살창 하나뿐인 누런 회벽이다. 처마 밑에 도리 끝이 나와 있다.
	b(4.56,24.27,.06,9.2,5.44,.12,"2#8c7f62")
	for i in 5:
		b(5.6+i*.12,25.9,.15,.045,.42,.04,"3a3029")
	b(5.84,25.9,.13,.62,.46,.02,"5b5142")
	for h: float in [25.76,26.04]:
		b(5.84,h,.15,.62,.045,.045,"3a3029")
	bar(Vector3(9.0,21.6,.18),Vector3(9.0,26.6,.18),.08,"4b3a30")

# 계단 꼭대기 길 건너의 돌문. 몸체는 ShrineYard.gd가 짓고 여기서는 막는 자리만 적는다.
func gate_top() -> void:
	var x := Vector3(.9375,0,-.3481)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(274.55,0,-194.9))
	for side: float in [-1.,1.]:
		for z: float in [-.5,0.,.5]:
			feet.append(wall*Vector3(side*1.9,23.5,z))
	wall = Transform3D.IDENTITY

# 부챗살로 벌어진 솔잎 한 다발. 뿌리는 원점이고 길이는 1이다.
func needle_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var turn := Basis(Vector3.UP,TAU*i/7.+.4*sin(i*2.3))*Basis(Vector3.RIGHT,.30+.62*fmod(i*.618,1.))
		for q: Vector3 in [Vector3(-.055,0,0),Vector3(.055,0,0),Vector3(0,.8+.2*sin(i*1.7),0)]:
			st.set_normal((turn*Vector3.UP+Vector3.UP).normalized())
			st.add_vertex(turn*q)
	return st.commit()

# 잎 다발 속을 채우고 그림자를 드리우는 어두운 흩은 잎. 둥근 뭉치와 달리 바닥에 동그란 점이 지지 않는다.
func leaf_shade(count: int,size: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in count:
		var out := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*pow(rng.randf(),.42)
		var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.8,.8))
		var long := size*rng.randf_range(.9,1.7)
		for q: Vector3 in [Vector3(-size*.45,0,-long*.4),Vector3(size*.45,0,-long*.4),Vector3(0,0,long)]:
			st.add_vertex(out+turn*q)
	return st.commit()

func needles(mesh: Mesh,spots: Array,tint: String,shadow: bool) -> void:
	if spots.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i,spots[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 1.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MultiMeshInstance3D.new()
	node.name = "Needles"
	node.multimesh = many
	node.material_override = mat
	node.visibility_range_end = 160. if shadow else 90.
	# 그림자는 leaf_shade가 대신 드리운다.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 계단 왼쪽의 흰 콘크리트 전봇대
# 전봇대 몸과 변압기는 HillGoods.gd가 세우고 여기서는 가로대와 전선만 건다.
func big_pole() -> void:
	var foot := Vector3(275.75,18.4,-182.95)
	var across := Vector3(.95,0,.3).normalized()
	var turn := Basis(across,Vector3.UP,across.cross(Vector3.UP))
	for h: float in [10.3,11.2]:
		piece(foot+Vector3.UP*h,Vector3(1.9,.08,.09),"74746d",turn)
		for s: float in [-.82,-.4,.4,.82]:
			piece(foot+across*s+Vector3.UP*(h+.12),Vector3(.07,.16,.07),"d8d5ca",turn)
			hang_wire(foot+across*s+Vector3.UP*(h+.2),Vector3(287.3,28.3+(h-10.3)*.6,-164.)+across*s*.8,.6)
	feet.append(foot)
