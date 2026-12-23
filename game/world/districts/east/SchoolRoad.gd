extends "res://world/districts/east/SchoolFront.gd"
## 학교 앞 큰 계단 밑의 찻길. N172 사진을 기준으로 읽고 N169·N179·N180·N189에서 이어지는 모양을 확인했다.
## 북쪽은 큰 계단을 받치는 자연석 석축과 화강암 갓돌, 물때 낀 콘크리트 담이고
## 남쪽은 흰 집 밑의 옥색 옹벽과 차고 옆 창고, 검은 난간이다. 거리와 높이는 사진 방위로 잰 추정이다.
## 석축 밑변과 낮은 옹벽의 자리는 tools/world/school_road.py와 같다.
const StoneFace := preload("res://world/districts/east/StoneFace.gd")
# 밑변(x, 길 높이, z)과 갓돌 밑(x, 높이, z)
const STONE_FEET := [Vector3(227.95,12.42,-130.80),Vector3(229.5,12.15,-130.42),Vector3(231.6,11.79,-129.98),Vector3(233.5,11.49,-129.80),Vector3(236.4,11.15,-129.76),Vector3(238.95,11.10,-129.74)]
const STONE_TOPS := [Vector3(227.95,14.30,-131.08),Vector3(229.5,14.20,-130.70),Vector3(231.6,14.12,-130.26),Vector3(233.7,14.08,-130.03),Vector3(236.4,12.96,-129.93),Vector3(238.95,11.86,-129.80)]
const CURB_FEET := [Vector3(234.04,11.24,-125.99),Vector3(231.9,11.56,-125.85),Vector3(229.4,11.99,-126.45),Vector3(227.4,12.31,-126.75)]
const CURB_TOPS := [12.72,12.80,12.86,12.90]
# N172 사진의 돌은 물기 먹은 잿빛이라 공통 색보다 어둡다.
const STONE_TONES := ["6b6863","767368","615f5b","7d7970","6f6a5d","595751","736f67","68665f"]
const TEAL := "2#7f9c9f"
const TEAL_CAP := "2#93adae"
const DOOR_BROWN := "4a3b30"
const RAIL := "26282b"

func build_road(village: Node3D,height: Callable,home: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	StoneFace.wall(self,village,STONE_FEET,STONE_TOPS,1.,.33,STONE_TONES,"SchoolStone",172)
	StoneFace.weeds(self,STONE_FEET,STONE_TOPS,1.,22,172)
	coping(village)
	stone_parapet(village)
	close("SchoolStoneCap_")
	soil(village)
	low_wall(village)
	house_ledge(village,home)
	close("SchoolLow_")
	wall = Transform3D.IDENTITY
	black_rail()
	gutter(village)
	road_cracks()
	signs()
	pines([[Vector3(230.55,14.05,-131.55),1.25],[Vector3(228.75,14.15,-131.75),.95]])
	round_bush(Vector3(238.35,19.95,-156.75),.78)
	finish_tubes(tubes,12)
	close("SchoolRoadSmall_")
	HareStepsMarks.build(self,home,CURB_FEET,CURB_TOPS,height)

# 갓돌 윗면을 따라가는 점. t는 0~1로 칸 안의 자리다.
func crest(i: int,t: float) -> Vector3:
	return (STONE_TOPS[i] as Vector3).lerp(STONE_TOPS[i+1],t)

# 붉은 기가 도는 화강암 갓돌. 길이와 앞뒤 자리가 돌마다 조금씩 다르고 앞으로 6cm 나온다.
func coping(village: Node3D) -> void:
	const TONES := ["94807a","8a7973","9c8a82","857872"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in STONE_TOPS.size()-1:
		var a := crest(i,0.)
		var c := crest(i,1.)
		var inward := Vector3.UP.cross((c-a).slide(Vector3.UP)).normalized()
		var n := maxi(1,roundi(a.distance_to(c)/.95))
		for k in n:
			var shift := inward*rng.randf_range(.135,.165)+Vector3.UP*rng.randf_range(-.008,.010)
			StoneFace.cement(st,a.lerp(c,float(k)/n)+shift,a.lerp(c,(k+.985)/n)+shift,.17,.42,rng,TONES[rng.randi()%4],"5d5347")
	StoneFace.cement_done(st,self,village,"SchoolCoping",true)

# 콘크리트 담과 기둥. 계단 옆에서는 담이 계단을 따라 내려가고 기둥은 곧게 선다.
func stone_parapet(village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	var posts := []
	for i in STONE_TOPS.size()-1:
		var a := crest(i,0.)
		var c := crest(i,1.)
		var inward := Vector3.UP.cross((c-a).slide(Vector3.UP)).normalized()
		var lift := inward*.17+Vector3.UP*.165
		var high := .92 if i<3 else .66
		StoneFace.cement(st,a+lift,c+lift,high,.17,rng,"7f796a","3f3b2f",.95)
		if i==0:
			posts.append([a+lift,.99])
		posts.append([a.lerp(c,.5)+lift,high+.07])
		posts.append([c+lift,(high if i!=2 else .92)+.07])
	for row: Array in posts:
		var p: Vector3 = row[0]
		StoneFace.cement(st,p-Vector3(.13,.1,0),p+Vector3(.13,-.1,0),(row[1] as float)+.1,.30,rng,"857f70","3f3b2f",.9)
	StoneFace.cement_done(st,self,village,"SchoolParapet")

# 석축 뒤의 흙과 화단. 계단 쪽은 갓돌 뒤를 시멘트로 메운다.
func soil(village: Node3D) -> void:
	prism([Vector2(227.95,131.22),Vector2(229.5,130.84),Vector2(231.6,130.42),Vector2(231.8,130.40),Vector2(231.8,132.4),Vector2(230.9,131.9),Vector2(229.4,132.0),Vector2(227.95,131.75)],10.8,14.13,"4b4233")
	prism([Vector2(231.7,130.40),Vector2(233.6,130.2),Vector2(233.6,130.6),Vector2(231.7,130.6)],10.8,14.02,"s#7b776c")
	var last := STONE_TOPS.size()-1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 239
	for i in range(3,last):
		var a := crest(i,0.)+Vector3(0,-.775,-.30)
		var c := crest(i,1.)+Vector3(0,-.775,-.30)
		StoneFace.cement(st,a,c,.95,.28,rng,"6f6a5e","3b382f",.35)
	StoneFace.cement_done(st,self,village,"SchoolStairBack")
	# 석축이 끝나는 자리의 마구리 돌 세 켜
	var ends := SurfaceTool.new()
	ends.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in [[11.02,.40],[11.42,.38],[11.81,.38]]:
		StoneFace.block(ends,Transform3D(Basis(Vector3.UP,rng.randf_range(-.03,.03)),Vector3(239.02,row[0],-130.0)),Vector3(.27,row[1],.62),Color(["a39d95","aca59b","99948d"][rng.randi()%3]),rng,.022)
	StoneFace.blocks_done(ends,self,village,"SchoolStoneEnd")

# 아스팔트의 실금(N172 h315). 길을 비스듬히 건너는 굵은 금 하나와 잔금 몇 가닥이다. 자리는 추정이다.
func road_cracks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	for item: Array in [[Vector2(231.2,-129.2),Vector2(-.75,.66),3.1,.010],[Vector2(230.9,-129.6),Vector2(-.96,.12),3.0,.010],[Vector2(229.4,-129.4),Vector2(-.8,.6),1.6,.007],[Vector2(233.6,-128.7),Vector2(-.85,.5),2.4,.008],[Vector2(232.4,-127.9),Vector2(.5,.85),1.0,.006],[Vector2(228.6,-129.0),Vector2(-.2,.95),1.7,.007]]:
		var last: Vector2 = item[0]
		var n := int((item[2] as float)/.06)
		for i in n:
			var next := last+(item[1] as Vector2).rotated(rng.randf_range(-.95,.95))*.06
			var side := (next-last).orthogonal().normalized()*(item[3] as float)*rng.randf_range(.5,1.1)*(1.-.6*i/n)
			var pts := []
			for p: Vector2 in [last-side,last+side,next+side,next-side]:
				var y: float = level_of.call(p)
				if is_finite(y):
					pts.append(Vector3(p.x,y+.05,p.y))
			if pts.size()==4:
				for k: int in [0,2,1,0,3,2]:
					st.set_normal(Vector3.UP)
					st.add_vertex(pts[k])
			last = next
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("121314")
	mat.roughness = 1.
	mat.metallic_specular = 0.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "RoadCracks"
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 30.
	add_child(node)

# --- 흰 집 쪽 -------------------------------------------------------------

func low_wall(village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in CURB_FEET.size()-1:
		var a: Vector3 = CURB_FEET[i]
		var c: Vector3 = CURB_FEET[i+1]
		var back := Vector3.UP.cross((a-c).slide(Vector3.UP)).normalized()
		if back.z<0.:
			back = -back
		# 윗변이 거의 수평이라 짧게 끊어 높이를 맞춘다.
		var n := ceili(a.distance_to(c)/.8)
		for k in n:
			var p := a.lerp(c,float(k)/n)
			var q := a.lerp(c,(k+1.)/n)
			var low := minf(p.y,q.y)-.25
			var top := lerpf(CURB_TOPS[i],CURB_TOPS[i+1],(k+.5)/n)
			p.y = low
			q.y = low
			StoneFace.cement(st,p+back*.10,q+back*.10,top-low,.20,rng,"6b8386","3f4b40")
	StoneFace.cement_done(st,self,village,"SchoolLowWall")

# 꺾은선을 길이에 맞춰 고르게 나눈 점들
func even(line: Array,count: int) -> Array:
	var run := [0.]
	for i in range(1,line.size()):
		run.append(run[-1]+(line[i] as Vector3).distance_to(line[i-1]))
	var out := []
	var at := 1
	for k in count+1:
		var d: float = run[-1]*k/count
		while at<line.size()-1 and run[at]<d:
			at += 1
		out.append((line[at-1] as Vector3).lerp(line[at],clampf((d-run[at-1])/(run[at]-run[at-1]),0.,1.)))
	return out

# 두 꺾은선 사이를 메우는 손으로 바른 시멘트 바닥. rough(u,v)는 울퉁불퉁한 정도(m)다.
func mortar_floor(st: SurfaceTool,near: Array,far: Array,rows: int,rough: Callable,tone: Color,dirt: Color,way:=Vector3.UP) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 172
	noise.frequency = 2.2
	noise.fractal_octaves = 4
	var n := near.size()-1
	var grid := []
	for i in n+1:
		var line := []
		for j in rows+1:
			var v := float(j)/rows
			var p: Vector3 = (near[i] as Vector3).lerp(far[i],v)
			var bump := noise.get_noise_2d(p.x*2.,p.z*2.)
			p.y += bump*(rough.call(float(i)/n,v) as float)
			# 앞뒤 가장자리와 우묵한 데에 때가 고인다.
			var shade := clampf(.28-.35*bump+.55*smoothstep(.10,0.,v)+.45*smoothstep(.90,1.,v),0.,1.)
			line.append([p,tone.lerp(dirt,shade*.75)])
		grid.append(line)
	for i in n:
		for j in rows:
			var q := [grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1]]
			var up: bool = (q[1][0]-q[0][0]).cross(q[2][0]-q[0][0]).dot(way)<0.
			for k: int in ([0,1,2,0,2,3] if up else [0,2,1,0,3,2]):
				st.set_smooth_group(0)
				st.set_color(q[k][1])
				st.set_uv(Vector2.ZERO)
				st.add_vertex(q[k][0])

# 흰 집의 바깥 바닥, 차고 옆 창고와 가스 계량기. 좌표는 PlazaHouse.gd의 집 틀(s, o)이다.
# N172 h180처럼 앞은 비스듬한 시멘트 바닥이고, 집 모서리에 거칠게 덧바른 덩어리가 끊긴 뒤로는 우묵하다.
func house_ledge(village: Node3D,home: Transform3D) -> void:
	wall = home
	var spot := func(s: float,o: float) -> Vector2:
		var p := home*Vector3(s,0,o)
		return Vector2(p.x,-p.z)
	var front := []
	for p: Vector3 in CURB_FEET:
		front.append(Vector2(p.x,-p.z-.12))
	# 안으로 꺾인 점에서 시작해야 윗면이 담 밖으로 나오지 않는다.
	prism([front[1],front[2],front[3],spot.call(26.2,-13.6),spot.call(22.5,-13.6),spot.call(19.2,-8.0),front[0]],10.6,12.56,"2#625f52")
	# 땅 조각이 비어 바다가 비치던 두 곳을 풀빛 흙으로 받친다.
	prism([Vector2(227.75,127.30),Vector2(227.55,126.35),Vector2(226.3,126.0),Vector2(225.9,127.5),Vector2(226.9,128.1)],10.6,12.26,"2#4a4a30")
	prism([Vector2(223.6,124.6),Vector2(223.4,120.4),Vector2(218.6,120.4),Vector2(218.8,124.6)],10.6,12.40,"2#4a4a30")
	var rim := func(i: int,t: float) -> Vector3:
		var p: Vector3 = (CURB_FEET[i] as Vector3).lerp(CURB_FEET[i+1],t)
		return Vector3(p.x,lerpf(CURB_TOPS[i],CURB_TOPS[i+1],t)+.012,p.z-.025)
	var tone := Color("788a8d")
	var dirt := Color("4b5650")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := even([rim.call(0,0.),rim.call(0,1.),rim.call(1,.30)],44)
	var far := even([home*Vector3(20.62,13.10,-4.55),home*Vector3(20.43,13.16,-5.2),home*Vector3(20.43,13.18,-8.38),home*Vector3(22.0,13.10,-8.38)],44)
	mortar_floor(st,near,far,30,func(u: float,v: float) -> float: return .004+.13*smoothstep(.62,.92,u)*smoothstep(.45,.75,v),tone,dirt)
	# 바닥이 담 앞으로 내민 얇은 턱
	var lip := []
	for p: Vector3 in near:
		lip.append(p+Vector3(0,-.055,.01))
	mortar_floor(st,lip,near,2,func(_u: float,_v: float) -> float: return 0.,dirt,dirt,Vector3.FORWARD)
	# 끊긴 자리의 거친 옆면
	var from: Vector3 = near[-1]
	var to: Vector3 = far[-1]
	var edge := []
	var root := []
	for k in 25:
		var p := from.lerp(to,k/24.)
		edge.append(p+Vector3(-.02,0,0))
		root.append(Vector3(p.x+.10+.07*sin(k*1.9)*k/24.,12.54,p.z))
	mortar_floor(st,root,edge,8,func(_u: float,v: float) -> float: return .10*sin(v*PI),tone.lerp(dirt,.35),dirt,Vector3.LEFT)
	# 끊긴 뒤의 우묵한 바닥
	var pit := even([rim.call(1,.28)-Vector3(0,.20,-.18),rim.call(1,1.)-Vector3(0,.20,-.18),rim.call(2,1.)-Vector3(0,.16,-.18)],36)
	var house := even([home*Vector3(21.9,12.70,-8.84),home*Vector3(23.36,12.70,-8.84),home*Vector3(23.40,12.70,-8.33),home*Vector3(24.40,12.70,-8.33),home*Vector3(25.0,12.72,-10.2)],36)
	mortar_floor(st,pit,house,16,func(_u: float,_v: float) -> float: return .07,tone.lerp(dirt,.45),dirt)
	st.index()
	st.generate_normals()
	StoneFace.cement_done(st,self,village,"SchoolLedge")
	# 창고: 길 쪽 모서리를 비스듬히 자르고 그 면에 갈색 문을 달았다. 뒷벽은 현관 밑을 따라 집 모서리까지 간다.
	prism([spot.call(20.02,-3.02),spot.call(20.80,-4.16),spot.call(20.44,-4.95),spot.call(20.44,-5.68),spot.call(19.4,-5.68),spot.call(19.4,-3.02)],10.6,13.40,TEAL)
	prism([spot.call(20.02,-2.92),spot.call(20.92,-4.18),spot.call(20.52,-5.0),spot.call(20.52,-5.72),spot.call(19.4,-5.72),spot.call(19.4,-2.92)],13.38,13.44,TEAL_CAP)
	b(20.36,12.6,-6.70,.16,2.02,2.06,TEAL)
	b(20.36,13.62,-6.70,.21,.045,2.10,TEAL_CAP)
	b(20.36,12.5,-8.06,.16,1.96,.68,TEAL)
	b(20.36,13.49,-8.06,.21,.045,.68,TEAL_CAP)
	var from_door := home*Vector3(20.80,0,-4.16)
	var to_door := home*Vector3(20.02,0,-3.02)
	var x := (from_door-to_door).normalized()
	wall = Transform3D(Basis(-x,Vector3.UP,(-x).cross(Vector3.UP)),from_door)
	if wall.basis.z.dot(home.basis.x)<0.:
		wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),to_door)
	var step := road_at(Vector2(from_door.x,-from_door.z)+Vector2(.3,.5))
	if is_nan(step):
		step = 11.25
	b(.69,step+1.02,.012,.86,1.78,.03,DOOR_BROWN)
	for y: float in [step+.55,step+1.42]:
		b(.69,y,.028,.62,.62,.012,"55453a")
		for edge_y: float in [-.32,.32]:
			b(.69,y+edge_y,.033,.68,.03,.02,"3f3228")
		for edge_x: float in [-.32,.32]:
			b(.69+edge_x,y,.033,.03,.66,.02,"3f3228")
	for side: float in [.23,1.15]:
		b(side,step+1.02,.02,.06,1.86,.05,"3a2f27")
	b(.69,step+1.95,.02,.98,.06,.05,"3a2f27")
	b(1.02,step+.98,.05,.04,.10,.04,"b8b2a0")
	# 계량기와 배관은 뒷벽의 창고 쪽 끝에 붙는다.
	x = home.basis.z*-1.
	wall = Transform3D(Basis(x,Vector3.UP,home.basis.x),home*Vector3(20.44,0,-5.0))
	b(.62,13.40,.13,.20,.30,.15,"b9bab2")
	b(.62,13.40,.21,.17,.02,.01,"8f918a")
	b(.62,13.47,.208,.12,.08,.012,"3a3f3f")
	b(.62,13.31,.208,.07,.05,.01,"e4e3da")
	wall = home
	for pipe: Array in [[-5.55,13.10,13.62],[-5.69,13.55,13.62],[-5.83,13.12,13.62]]:
		rod(home*Vector3(20.55,pipe[1],pipe[0]),home*Vector3(20.55,pipe[2],pipe[0]),.016,"b3aa98")
	rod(home*Vector3(20.55,13.61,-5.55),home*Vector3(20.55,13.61,-5.83),.016,"b3aa98")
	rod(home*Vector3(20.55,13.13,-5.55),home*Vector3(20.62,13.11,-4.95),.028,"9fa6a0")
	# 빗물관 발과 집 밑을 따라 눕힌 흰 배수관
	rod(home*Vector3(21.62,13.32,-8.31),home*Vector3(21.62,13.13,-8.31),.062,"9c958a")
	rod(home*Vector3(21.62,13.16,-8.31),home*Vector3(21.76,13.14,-8.17),.060,"9c958a")
	rod(home*Vector3(21.80,12.98,-8.02),home*Vector3(24.05,12.90,-7.98),.050,"cfcdc4")
	rod(home*Vector3(23.02,12.94,-8.0),home*Vector3(23.14,12.936,-8.0),.060,"bdbbb2")
	rod(home*Vector3(24.05,12.92,-7.98),home*Vector3(24.05,12.66,-7.98),.052,"cfcdc4")

# 세 줄 검은 관 난간. 기둥 윗부분에 주황·노랑 띠를 감았다.
func black_rail() -> void:
	var line := []
	for i in CURB_FEET.size():
		var p: Vector3 = CURB_FEET[i]
		line.append(p+Vector3(0,0,-.22))
	line[0] = (line[0] as Vector3).lerp(line[1],.28)
	line[3] = (line[3] as Vector3).lerp(line[2],.05)
	var k := 0
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i+1]
		for h: float in [.34,.62,.90]:
			rod(a+Vector3.UP*h,c+Vector3.UP*h,.026,RAIL)
		var n := maxi(1,roundi(a.distance_to(c)/1.55))
		for j in range(0 if i==0 else 1,n+1):
			var p := a.lerp(c,float(j)/n)
			tube(tubes,p+Vector3.UP*.46,.040,1.0,RAIL)
			tube(tubes,p+Vector3.UP*.965,.043,.03,"3b3e42")
			tube(tubes,p+Vector3.UP*.80,.042,.10,"d9742c" if k%2 else "d6a534")
			tube(tubes,p+Vector3.UP*.02,.075,.04,"4a4c4e")
			feet.append(p)
			k += 1

func rod(a: Vector3,c: Vector3,r: float,tint: String) -> void:
	var way := (c-a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	if not tubes.has(tint):
		tubes[tint] = []
	tubes[tint].append(Transform3D(Basis(side*r,way*a.distance_to(c),side.cross(way)*r),(a+c)*.5))

# 난간 밑 ㄴ자 경계석과 쇠살 덮개. 꺾이는 데서 돌끼리 이가 맞게 자르고 아래는 길에 묻는다.
func gutter(village: Node3D) -> void:
	const TONES := ["75746f","6b6a65","7d7c76","716e66"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := []
	for i in CURB_FEET.size():
		var before: Vector3 = CURB_FEET[maxi(i-1,0)]
		var after: Vector3 = CURB_FEET[mini(i+1,CURB_FEET.size()-1)]
		var here: Vector3 = CURB_FEET[i]
		var a := (here-before).slide(Vector3.UP).normalized() if i else (after-here).slide(Vector3.UP).normalized()
		var c := (after-here).slide(Vector3.UP).normalized() if i<CURB_FEET.size()-1 else a
		var side := (a+c).normalized().cross(Vector3.UP)
		if side.z>0.:
			side = -side
		out.append(side/maxf(.5,(a+c).normalized().dot(a)))
	var n := 0
	for i in CURB_FEET.size()-1:
		var a: Vector3 = CURB_FEET[i]
		var c: Vector3 = CURB_FEET[i+1]
		var count := roundi(a.distance_to(c)/.61)
		for k in count:
			var t0 := (k+.008)/count
			var t1 := (k+.992)/count
			var p := a.lerp(c,t0)
			var q := a.lerp(c,t1)
			var sp: Vector3 = (out[i] as Vector3).lerp(out[i+1],t0)
			var sq: Vector3 = (out[i] as Vector3).lerp(out[i+1],t1)
			if n in [3,4,5]:
				# 쇠살: 틀 하나에 살을 촘촘히 끼운다.
				span(p.lerp(q,.5)+sp*.42-(q-p)*.5+Vector3.UP*.0,p.lerp(q,.5)+sp*.42+(q-p)*.5,.40,.05,"24282a")
				for edge: float in [.23,.61]:
					span(p+sp*edge+Vector3.UP*.022,q+sq*edge+Vector3.UP*.022,.022,.03,"5f686b")
				for bar_at in 24:
					var t := (bar_at+.5)/24.
					var m := p.lerp(q,t)
					var s := sp.lerp(sq,t)
					span(m+s*.24+Vector3.UP*.026,m+s*.60+Vector3.UP*.026,.009,.022,"6d7477")
			else:
				# 눈에 보이는 아스팔트는 발 높이보다 5cm쯤 도톰하다.
				var tall := [p+sp*.17,q+sq*.17,q+sq*.41,p+sp*.41]
				var flat := [p+sp*.40,q+sq*.40,q+sq*.67,p+sp*.67]
				for m in 4:
					for quad: Array in [tall,flat]:
						var spot: Vector3 = quad[m]
						var y: float = level_of.call(Vector2(spot.x,spot.z))
						if is_finite(y):
							quad[m].y = clampf(y+.045,spot.y-.05,spot.y+.12)
				slab(st,tall,.09,Color(TONES[rng.randi()%4]),rng)
				slab(st,flat,.036,Color(TONES[rng.randi()%4]),rng)
			n += 1
	StoneFace.cement_done(st,self,village,"SchoolGutter")

# 모를 죽인 경계석 한 장. 네 점은 길 높이, lift는 그 위로 나온 높이다.
func slab(st: SurfaceTool,at: Array,lift: float,tone: Color,rng: RandomNumberGenerator) -> void:
	var middle: Vector3 = (at[0]+at[1]+at[2]+at[3])*.25
	var tilt := Vector3.UP*(lift+rng.randf_range(-.004,.004))
	var rings := [[],[],[]]
	for p: Vector3 in at:
		var inward := (middle-p).slide(Vector3.UP).normalized()
		rings[0].append(p+Vector3.DOWN*.25)
		rings[1].append(p+tilt-Vector3.UP*.016)
		rings[2].append(p+tilt+inward*.022)
	var face := func(q: Array,shade: Color) -> void:
		var up: Vector3 = (q[2]-q[0]).cross(q[1]-q[0]).normalized()
		var flip: bool = up.dot((q[0]+q[2])*.5-middle-Vector3.DOWN*.12)<0.
		st.set_normal(-up if flip else up)
		st.set_uv(Vector2.ZERO)
		st.set_color(shade)
		for k: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
			st.add_vertex(q[k])
	for r in 2:
		for i in 4:
			var j := (i+1)%4
			face.call([rings[r][i],rings[r][j],rings[r+1][j],rings[r+1][i]],tone.darkened(.28-.18*r))
	face.call(rings[2],tone)

# 석축 끝의 표지 기둥. 자전거·보행자 표지는 그림만 두고 글은 넣지 않는다.
func signs() -> void:
	var foot := Vector3(238.45,11.09,-129.42)
	var y := road_at(Vector2(foot.x,-foot.z))
	if not is_nan(y):
		foot.y = y
	tube(tubes,foot+Vector3.UP*1.45,.030,2.95,"a7aaa8")
	tube(tubes,foot+Vector3.UP*.02,.09,.05,"7b7a74")
	for row: Array in [[2.70,"2f63a6"],[2.18,"2f63a6"],[1.68,"d8dad6"]]:
		for side: float in [0.,1.]:
			var at := foot+Vector3(.040+.012*side,row[0],0)
			if not tubes.has(row[1] if side else "9a9d9b"):
				tubes[row[1] if side else "9a9d9b"] = []
			tubes[row[1] if side else "9a9d9b"].append(Transform3D(Basis(Vector3(0,0,.21),Vector3(.012,0,0),Vector3(0,.21,0)),at))
	piece(foot+Vector3(.062,2.74,0),Vector3(.006,.16,.07),"eef0ee")
	piece(foot+Vector3(.062,2.20,0),Vector3(.006,.05,.24),"eef0ee")
	feet.append(foot)

# 학교 옆길 낮은 단 위의 둥글게 깎은 나무(N129)
func round_bush(at: Vector3,r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 156
	tube(tubes,at-Vector3.UP*r*1.15,.05,r*.9,"57483a")
	var ball := SphereMesh.new()
	ball.radius = r*.90
	ball.height = r*1.72
	ball.radial_segments = 20
	ball.rings = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2f4a24")
	mat.roughness = 1.
	var node := MeshInstance3D.new()
	node.name = "RoundBush"
	node.mesh = ball
	node.position = at
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	needles(leaf_shade(150,.13),[Transform3D(Basis.from_scale(Vector3.ONE*r*.95),at)],"2f4a24",true)
	# 상자 잎 대신 솔잎과 같은 가벼운 다발을 겉에 두른다.
	var tufts := {"3f6230":[],"4b7038":[],"36562b":[],"6b8a48":[]}
	for i in 900:
		var out := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var side := out.cross(Vector3(rng.randfn(),rng.randfn(),rng.randfn())).normalized()
		tufts[tufts.keys()[i%4]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3(1.9,1.,1.9)*rng.randf_range(.075,.11)),at+out*r*rng.randf_range(.84,.93)))
	for tint: String in tufts:
		needles(needle_tuft(),tufts[tint],tint,false)
