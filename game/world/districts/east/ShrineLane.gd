extends "res://world/districts/east/SchoolPass.gd"
## 참배 돌계단 위에서 동쪽으로 갈라지는 골목. N096·N091·N086 사진에서 읽었다. 높이와 물건 자리는 추정이다.
## 북쪽은 꽃이 늘어진 석축과 블록담, 남쪽은 녹슨 함석지붕을 인 낮은 집의 뒷벽이고, 끝에서 여섯 단이 윗마당 문으로 오른다.
## s는 널벽 집의 북서 모서리에서 동쪽, 벽 좌표의 z는 남쪽이다. 바닥 자리는 tools/world/shrine_lane.py와 같다.
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
const FORK_AT := Vector3(285.14,0,-181.28)
const FORK_X := Vector3(.91,0,-.4147)
const BACK_X := Vector3(-.91,0,.4147)
const WALL_D := -2.26
const WALL_END := 13.0
const TERRACE := 21.42
const BLOCK_TOP := 22.62
const FOOT_S := 13.25
const STEP_RUN := .28
const STEP_COUNT := 6
const LANDING := 20.30
const GATE_S := 16.45
const EAVE_Y := 21.34
const BLUE := "2f5f9c"
const PVC := "ded9c6"
const CREAM_GATE := "a3937c"
const WOOD_FRAME := "5b4028"
const LEAF_TINTS := ["3c5a2a","4d7034","2f4a24","5d7f3e"]
var dice := RandomNumberGenerator.new()

func build_lane(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 96
	gear = HareStreetProps.new()
	gear.name = "ShrineLaneGear"
	add_child(gear)
	frame(FORK_AT,FORK_X)
	pavement()
	north_stones()
	block_wall()
	upper_steps()
	close("LaneWall_")
	flowers()
	var shapes := {}
	for tint: String in cards:
		shapes[tint] = "leaf" if tint in LEAF_TINTS else "flower"
	finish_cards("LanePetals",75.,shapes)
	tin_roof()
	# 남쪽 집의 뒷벽. x는 동쪽 끝(s=10)에서 서쪽으로 잰다.
	frame(FORK_AT+FORK_X*10.,BACK_X)
	back_wall()
	east_shed()
	close("LaneHouse_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	gear.finish()

func lane_y(s: float) -> float:
	const AT_S := [-3.4,0.,10.,13.,16.4]
	const AT_Y := [18.72,19.00,19.42,19.46,19.52]
	for i in 4:
		if s<=AT_S[i+1]:
			return lerpf(AT_Y[i],AT_Y[i+1],(s-AT_S[i])/(AT_S[i+1]-AT_S[i]))
	return AT_Y[4]

func gen(key: String,size: float,normal: bool,tint := "ffffff") -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	for channel: String in (["Color","NormalGL"] if normal else ["Color"]):
		var picture := HarePictures.gen(key,channel)
		if not picture:
			push_error("[town] 골목 재질 없음 "+key)
			return mat
		if channel=="Color":
			mat.albedo_texture = picture
		else:
			mat.normal_enabled = true
			mat.normal_texture = picture
	mat.albedo_color = Color(tint)
	mat.roughness = .9
	mat.uv1_scale = Vector3(1./size,1./size,1.)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

# 둘레를 오려 낸 돌 재질
func cutout(key: String,tint: String,depth: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Cutout.gdshader")
	mat.set_shader_parameter("skin",HarePictures.gen(key,"Color"))
	mat.set_shader_parameter("dents",HarePictures.gen(key,"NormalGL"))
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("dent_depth",depth)
	return mat

# 다 쌓은 면을 돌결 재질로 세운다.
func face_up(face: CarvedWall,title: String,key := "p_stone_grain",size := 1.6) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = face.mesh()
	var skin := gen(key,size,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.normal_scale = 1.3
	node.material_override = skin
	add_child(node)

# 네모판의 앞뒤를 뒤집는다. 뒷면이 밖을 보면 햇빛이 닿을 자리에도 그늘이 진다.
func turned(cells: Array) -> Array:
	return cells.map(func(cell: Array) -> Array: return cell.map(func(row: Array) -> Array: return [row[1],row[0],row[3],row[2]]))

# 네모판들을 한 메시로. 줄마다 점 넷과 미터 단위 UV 넷이다.
# 칸마다 네 점과 그림 자리를 준다. 세 번째로 점마다의 색을 주면 재질 색에 곱한다.
func sheet(cells: Array,mat: Material,title: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Array in cells:
		for k: int in [0,1,2,0,2,3]:
			if cell.size()>2:
				tool.set_color(cell[2][k])
			tool.set_uv(cell[1][k])
			tool.add_vertex(wall*(cell[0][k] as Vector3))
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(node)

# 물결진 기와를 한 장씩 겹쳐 인 지붕면. 용마루 끝점에서 along과 down으로 뻗는다.
# keep을 주면 그 모양(along, down 거리) 안의 기와만 인다.
# groove는 골과 겹친 자리를 어둡게 하는 정도다. 해가 안 드는 지붕에서도 물결이 보인다.
func pantiles(tool: SurfaceTool,from: Vector3,along: Vector3,down: Vector3,wide: float,long: float,parts: int,keep := PackedVector2Array(),shade := Color(.215,.232,.258),groove := 0.) -> void:
	var up := down.cross(along).normalized()
	if up.y<0.:
		up = -up
	var columns := int(round(wide/.265))
	var rows := int(round(long/.235))
	var w := wide/columns
	var h := long/rows
	var rises := []
	var leans := []
	var dips := []
	for j in parts+1:
		var t := float(j)/parts
		rises.append(.021*(1.-cos(TAU*(t-.30)))+.007*(1.-t))
		dips.append(1.-groove*(.62*(1.-(1.-cos(TAU*(t-.30)))*.5)-.10))
		leans.append(.021*TAU*sin(TAU*(t-.30))/w)
	for r in rows:
		for c in columns:
			var seed_at := sin(r*12.99+c*78.23)*43758.5
			var tone := .86+.26*(seed_at-floorf(seed_at))
			var tint := func(f: float) -> Color: return Color(shade.r*tone*f,shade.g*tone*f,shade.b*tone*f)
			var lift := .026+.006*sin(seed_at)
			for j in parts:
				var x0 := (c+float(j)/parts)*w
				var x1 := (c+float(j+1)/parts)*w
				if keep and not Geometry2D.is_point_in_polygon(Vector2((x0+x1)*.5,(r+.5)*h),keep):
					continue
				var n0 := (up-along*float(leans[j])-down*.10).normalized()
				var n1 := (up-along*float(leans[j+1])-down*.10).normalized()
				var a := from+along*x0+down*r*h+up*float(rises[j])
				var b0 := from+along*x1+down*r*h+up*float(rises[j+1])
				var c0 := b0+down*h+up*lift
				var d := a+down*h+up*lift
				var f0: float = dips[j]
				var f1: float = dips[j+1]
				var top := 1.-.32*groove
				tile_face(tool,[a,b0,c0,d],[n0,n1,n1,n0],up,[tint.call(f0*top),tint.call(f1*top),tint.call(f1),tint.call(f0)])
				tile_face(tool,[d,c0,c0-up*(lift+.012),d-up*(lift+.012)],[down,down,down,down],down,[tint.call(f0),tint.call(f1),tint.call(f1*(1.-.55*groove)),tint.call(f0*(1.-.55*groove))])

func tile_face(tool: SurfaceTool,at: Array,normals: Array,out: Vector3,tints: Array) -> void:
	var order := [0,1,2,0,2,3]
	if ((at[1]-at[0]) as Vector3).cross(at[2]-at[0]).dot(out)>0.:
		order = [0,2,1,0,3,2]
	for k: int in order:
		tool.set_color(tints[k])
		tool.set_normal(normals[k])
		tool.add_vertex(at[k])

func tiled(tool: SurfaceTool,title: String,rough := .55) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = rough
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)

# 골목 바닥. 가운데는 거친 포장, 남쪽 벽 밑은 이끼 낀 시멘트 턱이다.
func pavement() -> void:
	var cells := []
	var south := func(s: float) -> float: return -.02 if s<9.9 else lerpf(.10,1.35,clampf((s-9.9)/6.5,0.,1.))
	var north := func(s: float) -> float: return -2.52 if s> -2.6 else -2.42
	var from := -3.40
	while from<16.40:
		var to := minf(from+.42,16.42)
		var y0 := lane_y(from)+.012
		var y1 := lane_y(to)+.012
		var a := Vector3(from,y0,south.call(from))
		var c := Vector3(to,y1,south.call(to))
		var d := Vector3(to,y1,north.call(to))
		var e := Vector3(from,y0,north.call(from))
		cells.append([[a,c,d,e],[Vector2(a.x,a.z),Vector2(c.x,c.z),Vector2(d.x,d.z),Vector2(e.x,e.z)]])
		from = to
	# 어귀에서 찻길로 비스듬히 내려간다.
	var rim := [[Vector3(-1.28,lane_y(-1.28)+.012,-.02),Vector3(-1.28,18.53,1.0)],[Vector3(-3.38,18.74,-.02),Vector3(-4.1,18.53,.9)],[Vector3(-3.38,18.74,-2.42),Vector3(-4.5,18.55,-2.5)]]
	for i in 2:
		var q := [rim[i][1],rim[i][0],rim[i+1][0],rim[i+1][1]]
		cells.append([q,q.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,gen("p_mortar_old",2.2,true,"9c978b"),"LanePaving")
	# 벽 밑 턱과 물길, 쇠 덮개
	for i in 20:
		var s := .25+i*.5
		b(s,lane_y(s)+.02,-.33,.49,.10,.64,["s#6b685c","s#605e52","s#73705f"][i%3])
		b(s,lane_y(s)+.018,-.72,.50,.02,.12,"4a4942")
	for s: float in [4.6,7.4]:
		var p := wall*Vector3(s,lane_y(s)+.045,-.72)
		grate(p,Vector2(-.4147,.91),Vector2(1.0,.20))
	# 헐린 집터와 어귀의 틈. 비워 두면 땅 밑이 비쳐 보인다.
	prism([Vector2(301.0,186.6),Vector2(304.4,187.7),Vector2(308.2,178.0),Vector2(306.9,177.2),Vector2(298.0,173.7)],15.8,19.0,"s#6b6860")
	prism([Vector2(281.9,184.8),Vector2(284.7,184.8),Vector2(285.3,180.2),Vector2(283.4,179.2),Vector2(280.9,180.2)],17.6,18.56,"s#6b6860")
	# 어귀의 이음턱

func flat(points: Array) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return at(p.x,p.y))

func north_stones() -> void:
	var foot := func(p: Vector2) -> float: return lane_y((p.x-FORK_AT.x)*.91+(p.y+FORK_AT.z)*.4147)
	var top := func(_p: Vector2) -> float: return TERRACE
	stones(flat([Vector2(.32,WALL_D),Vector2(3.5,WALL_D),Vector2(6.7,WALL_D),Vector2(9.9,WALL_D),Vector2(WALL_END,WALL_D)]),foot,top,1.,.06,"")
	var cells := []
	for i in 13:
		var s0 := .20+i*.99
		var s1 := s0+.99
		var z0 := WALL_D+.36
		var z1 := WALL_D+.255
		cells.append([[Vector3(s0,lane_y(s0)-.05,z0),Vector3(s1,lane_y(s1)-.05,z0),Vector3(s1,TERRACE,z1),Vector3(s0,TERRACE,z1)],
			[Vector2(s0,-lane_y(s0)),Vector2(s1,-lane_y(s1)),Vector2(s1,-TERRACE),Vector2(s0,-TERRACE)]])
	var skin := gen("p_stone_rubble",2.7,true,"dedde4")
	skin.normal_scale = 1.1
	sheet(cells,skin,"LaneStones")
	# 모퉁이를 돌아 돌계단 쪽으로, 동쪽 끝은 윗마당 쪽으로 꺾인다.
	stones(flat([Vector2(-.30,-4.6),Vector2(-.10,-3.4),Vector2(.32,WALL_D)]),func(_p: Vector2) -> float: return 19.6,top,1.,.05,"")
	stones(flat([Vector2(WALL_END,WALL_D),Vector2(WALL_END+.05,-3.4),Vector2(WALL_END-.05,-4.4)]),func(_p: Vector2) -> float: return 20.2,top,1.,.02,"")
	for i in 5:
		var long: float = [.62,.42][i%2]
		b(WALL_END+.20-long*.5,lane_y(WALL_END)+.20+i*.40,WALL_D-.04,long,.39,.56,["s#9b9184","s#8f867a","s#a39a8c"][i%3])

# 부채꼴 구멍을 낸 블록담과 덮개
func block_wall() -> void:
	var skin := gen("p_block_cmu",3.0,true,"e6e8ec")
	var line := [Vector2(-.24,-4.6),Vector2(-.06,-3.4),Vector2(.30,WALL_D-.10),Vector2(WALL_END+.10,WALL_D-.10),Vector2(WALL_END+.12,-4.4)]
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*.075
		var long := a.distance_to(c)
		for side: float in [-1.,1.]:
			var p := a+n*side
			var q := c+n*side
			cells.append([[Vector3(p.x,TERRACE-.10,p.y),Vector3(p.x,BLOCK_TOP,p.y),Vector3(q.x,BLOCK_TOP,q.y),Vector3(q.x,TERRACE-.10,q.y)],
				[Vector2(run,.1),Vector2(run,-1.2),Vector2(run+long,-1.2),Vector2(run+long,.1)]])
		bar(Vector3(a.x,BLOCK_TOP+.03,a.y),Vector3(c.x,BLOCK_TOP+.03,c.y),.20,"s#a09a8c")
		run += long
	b(WALL_END+.10,(TERRACE+BLOCK_TOP)*.5,WALL_D-.10,.17,BLOCK_TOP-TERRACE+.1,.16,"s#a39d8f")
	sheet(cells,skin,"LaneBlocks")
	# 회칠한 아랫단
	b(6.65,TERRACE+.05,WALL_D-.01,12.7,.20,.10,"s#aaa597")
	for i in 6:
		var s := 1.5+i*2.1
		var y := TERRACE+.72
		b(s,y,WALL_D-.025,.40,.26,.03,"s#b5b0a2")
		for k in 4:
			var angle := PI*(.14+.24*k)
			var p := Vector3(s+cos(angle)*.115,y-.075+sin(angle)*.125,WALL_D-.005)
			piece(wall*p,Vector3(.058,.095,.012),"23241f",wall.basis*Basis(Vector3.BACK,angle-PI*.5))
		b(s,y-.095,WALL_D-.005,.07,.045,.012,"23241f")

# --- 윗마당으로 오르는 여섯 단 ---------------------------------------------

func upper_steps() -> void:
	var foot := lane_y(FOOT_S)
	var rise := (LANDING-foot)/STEP_COUNT
	for k in range(1,STEP_COUNT+1):
		var y := foot+rise*k
		var s0 := FOOT_S+(k-1)*STEP_RUN
		var s1 := s0+STEP_RUN if k<STEP_COUNT else GATE_S+.10
		b((s0+s1)*.5,y-.60,-1.55,s1-s0,1.20,1.36,["s#8b877b","s#827e73"][k%2])
		b((s0+s1)*.5,y-.012,-1.55,s1-s0+.02,.05,1.38,"s#99958a")
	# 골목 쪽 턱과 북쪽 블록담
	b(15.2,lane_y(15.2)+.20,-.84,2.5,1.45,.16,"s#77736a")
	var skin := gen("p_block_cmu",3.0,true,"e0e3e8")
	var cells := []
	for z: float in [-2.30,-2.42]:
		cells.append([[Vector3(13.1,19.2,z),Vector3(13.1,21.72,z),Vector3(16.6,21.72,z),Vector3(16.6,19.2,z)],[Vector2(0,0),Vector2(0,-2.5),Vector2(3.5,-2.5),Vector2(3.5,0)]])
	sheet(cells,skin,"LaneStepWall")
	b(14.85,21.76,-2.36,3.6,.09,.24,"dcd8cb")
	b(14.85,19.95,-2.24,3.4,.70,.12,"s#a09b8e")
	# 한쪽을 조금 열어 둔 세로살 문
	for z: float in [-.94,-2.18]:
		b(GATE_S,21.0,z,.10,1.55,.10,CREAM_GATE)
	var hinge := Vector3(GATE_S+.02,LANDING+.10,-2.10)
	var way := Vector3(.90,0,.42)
	for h: float in [.04,1.24]:
		bar(hinge+Vector3.UP*h,hinge+way*1.10+Vector3.UP*h,.055,CREAM_GATE)
	for i in 11:
		var p := hinge+way*(.05+i*.105)
		b(p.x,p.y+.64,p.z,.028,1.2,.028,CREAM_GATE)
	# 파란 손잡이
	var low := Vector3(FOOT_S-.05,foot,-.90)
	var high := Vector3(FOOT_S+STEP_COUNT*STEP_RUN,LANDING,-.90)
	for t: float in [0.,.5,1.]:
		var p := low.lerp(high,t)
		pipe_at([p,p+Vector3.UP*.92],.022,BLUE)
	for h: float in [.45,.92]:
		pipe_at([low+Vector3.UP*h,high+Vector3.UP*h,high+Vector3(1.2,h,0)],.022,BLUE)
	pipe_at([high+Vector3(1.2,0,0),high+Vector3(1.2,.92,0)],.022,BLUE)
	for s: float in [13.4,14.0,14.6,15.2,15.8,16.3]:
		feet.append(wall*Vector3(s,LANDING,-.88))

# --- 석축에 늘어진 꽃 -------------------------------------------------------

# 벽에 붙은 반쪽 타원 덩어리. 안쪽은 짙은 잎, 겉은 잎과 꽃을 흩는다.
func clump(s: float,y: float,wide: float,tall: float,deep: float,count: int,bloom: Array,share: float,cores: Array) -> void:
	var center := Vector3(s,y,WALL_D+.28)
	cores.append(wall*Transform3D(Basis.from_scale(Vector3(wide*.86,tall*.86,deep*.66)),center))
	for i in int(count*1.9):
		var a := dice.randf()*TAU
		var r := sqrt(dice.randf())
		var rag := 1.+.16*sin(a*5.+s*3.)+.09*sin(a*11.)
		var x := cos(a)*r*rag
		var h := sin(a)*r*rag
		var out := sqrt(maxf(0.,1.-r*r))
		var p := center+Vector3(x*wide,h*tall,out*deep+dice.randf_range(-.03,.05))
		var turn := wall.basis*Basis.from_euler(Vector3(dice.randf_range(-1.1,.3),dice.randf_range(-1.,1.),dice.randf()*TAU))
		if dice.randf()<share*(1.-.35*r):
			# 꽃은 벽 바깥을 보고 조금씩 기운다.
			var look := wall.basis*Basis.from_euler(Vector3(dice.randf_range(-.8,.2),dice.randf_range(-.6,.6),dice.randf()*TAU))
			var size := dice.randf_range(.028,.042)
			card(wall*(p+Vector3(0,0,.03)),Vector3(size,size,.008),bloom[i%bloom.size()],look)
		else:
			card(wall*p,Vector3(.032,.052,.006),LEAF_TINTS[i%4],turn)

func flowers() -> void:
	var cores := []
	var white := ["eeeee6","f6f5ef","dcdccf"]
	# 돌 틈의 짙은 덩굴 잎
	for bed: Array in [[1.9,19.65,.42,.42,.24,650],[6.7,20.35,.60,.75,.28,1100],[8.0,20.15,1.00,.85,.28,1700],[9.3,19.80,.50,.55,.24,800],[11.6,20.45,.36,.55,.24,750],[4.8,19.35,.60,.35,.22,700],[10.35,19.95,.80,.55,.26,1300],[6.4,19.50,.75,.38,.22,800],[3.3,20.70,1.30,.60,.24,1500]]:
		clump(bed[0],bed[1],bed[2],bed[3],bed[4],bed[5],white,.0,cores)
	# 석축 머리에서 늘어진 소국. 사진처럼 골목 안쪽은 보라, 어귀로 나올수록 크림빛과 흰빛이다.
	var beds := {}
	for q: Array in [[.85,20.95,3,1.0],[1.65,20.60,3,.85],[2.15,21.42,1,1.15],[3.05,21.48,1,1.2],[3.95,21.36,1,1.1],[4.75,21.30,1,.95],[3.5,20.95,2,.9],[5.5,21.10,3,1.05],[6.15,20.75,3,.85],[7.35,20.95,3,1.0],[7.95,20.85,0,1.2],[8.65,20.95,0,1.1],[8.2,20.40,0,1.0],[9.45,20.95,0,1.1],[10.35,21.05,0,1.15],[10.9,20.60,0,.9]]:
		if not beds.has(q[2]):
			beds[q[2]] = []
		var turn := Basis(Vector3.UP,.18*sin(q[0]*5.)).scaled(Vector3.ONE*q[3])
		beds[q[2]].append(wall*Transform3D(turn,Vector3(q[0],q[1],WALL_D+.31)))
	for look: int in beds:
		HareFlowers.stand(self,"mum",beds[look],look,60.,6.,17.)
	for k in 26:
		clump(dice.randf_range(.8,12.4),dice.randf_range(19.3,21.3),dice.randf_range(.08,.18),dice.randf_range(.10,.26),.10,60,white,.0,cores)
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 12
	ball.rings = 6
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = ball
	batch.instance_count = cores.size()
	for i in cores.size():
		batch.set_instance_transform(i,cores[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("24351b")
	mat.roughness = 1.
	var node := MultiMeshInstance3D.new()
	node.name = "LaneIvy"
	node.multimesh = batch
	node.material_override = mat
	add_child(node)

# --- 남쪽의 낮은 집 ---------------------------------------------------------

# 골목 쪽 지붕면을 덮은 녹슨 골함석
func tin_roof() -> void:
	const RIDGE := 24.62
	var low := Vector3(0,EAVE_Y+.10,-.62)
	var high := Vector3(0,RIDGE,5.80)
	var skin := gen("p_tin_rust",2.6,true,"b98f80")
	var cells := []
	for i in 11:
		var s0 := -.64+i
		var s1 := minf(s0+1.,10.25)
		cells.append([[Vector3(s0,low.y,low.z),Vector3(s0,high.y,high.z),Vector3(s1,high.y,high.z),Vector3(s1,low.y,low.z)],[Vector2(s0,0),Vector2(s0,-7.2),Vector2(s1,-7.2),Vector2(s1,0)]])
	sheet(cells,skin,"LaneTin")
	var n := 84
	for i in n:
		var s := -.62+(i+.5)*10.85/n
		bar(Vector3(s,low.y+.012,low.z),Vector3(s,high.y+.012,high.z),.042,["6d3527","7c4433","5f2f25","85503c","77604f"][(i*7+i/9)%5])
	b(4.8,EAVE_Y+.02,-.60,10.8,.07,.05,WOOD_FRAME)
	# 홈통과 받침
	pipe_at([Vector3(-.6,EAVE_Y-.03,-.69),Vector3(10.2,EAVE_Y-.07,-.69)],.036,PVC)
	pipe_at([Vector3(10.1,EAVE_Y-.08,-.70),Vector3(10.1,EAVE_Y-.30,-.20),Vector3(10.1,19.25,-.14)],.034,PVC)
	pipe_at([Vector3(-.12,EAVE_Y-.05,-.70),Vector3(-.10,EAVE_Y-.35,-.16),Vector3(-.10,18.95,-.12)],.034,"8f928e")

func back_wall() -> void:
	# x = 10 - s. 서쪽 모퉁이는 갈색 골함석, 가운데는 낡은 회반죽과 판자, 동쪽은 회색 회벽이다.
	b(8.68,20.1,.05,2.68,2.6,.08,"6#94653a")
	b(3.72,20.1,.03,7.26,2.6,.06,"2#8f8870")
	b(.05,20.1,.05,.12,2.6,.10,PVC)
	timber_window(8.35,20.28,1.10,.72)
	# 모퉁이의 하수관
	pipe_at([Vector3(9.95,19.62,.14),Vector3(8.75,19.56,.14),Vector3(8.62,19.52,.20),Vector3(8.62,19.05,.22)],.045,PVC)
	pipe_at([Vector3(9.7,19.30,.16),Vector3(8.95,19.25,.16),Vector3(8.95,18.95,.20)],.045,PVC)
	# 갓을 쓴 배기관
	vent(7.22,.52,22.35)
	hang("meter_box",7.05,20.55,.06)
	# 가운데: 작은 창, 발, 나무 격자, 온수기, 세탁기
	timber_window(5.95,20.55,.86,.62)
	for i in 22:
		b(5.05,20.00+i*.042,.12,.62,.030,.02,["9c7a4e","8a6a42"][i%2])
	b(5.05,20.96,.12,.68,.05,.05,WOOD_FRAME)
	for i in 9:
		b(4.02+i*.105,20.72,.13,.035,.60,.035,WOOD_FRAME)
	b(4.44,20.72,.07,.95,.58,.03,"3a3a34")
	timber_window(3.25,20.45,.66,.86)
	hang("heater",2.72,19.62,.06,"e8e6dd")
	hang("heater_old",6.55,19.95,.06,"dcdacf")
	b(4.05,19.52,.34,.58,.90,.52,"e4e4e0")
	b(4.05,19.99,.34,.60,.04,.54,"cfd2d2")
	b(5.8,19.35,.10,1.6,.66,.05,"4#6f6656")
	b(3.0,19.45,.09,.95,.52,.05,"4#7b6a52")
	pipe_at([Vector3(6.9,19.72,.13),Vector3(4.7,19.62,.13),Vector3(4.7,19.05,.14)],.030,PVC)
	pipe_at([Vector3(3.05,19.66,.12),Vector3(3.05,19.10,.13)],.022,PVC)
	pipe_at([Vector3(6.2,21.20,.10),Vector3(2.2,21.16,.10)],.020,"8c8a80")
	# 물길 옆 작은 콘크리트 기둥
	b(6.35,19.30,.46,.12,.75,.12,"s#7b776c")
	b(5.3,19.22,.44,.10,.55,.10,"s#7b776c")
	# 출입문과 옆 벽
	b(1.02,20.10,.09,1.08,2.05,.05,"3b2b22")
	b(1.02,20.55,.12,.88,.92,.02,"2b2927")
	b(1.02,19.60,.12,.88,.72,.02,"5a3526")
	for x: float in [.52,1.52]:
		b(x,20.10,.13,.06,2.05,.05,"8f8a7c")
	b(1.85,20.15,.08,.55,1.95,.03,"77705f")
	b(1.42,20.92,.14,.26,.20,.02,"e6e4da")
	# 지붕 위로 엇갈려 솟은 배기관 둘
	vent(1.75,.62,24.3,.55)
	vent(1.30,.66,24.9,-.10)
	var ride := wall*Transform3D(Basis(Vector3.UP,.12),Vector3(1.05,lane_y(8.95)+.07,.52))
	gear.put("bike_city",ride,"d9dcdc")
	for x: float in [.5,1.2,1.75,4.05,7.22]:
		feet.append(wall*Vector3(x,19.,.45))
	hang("bucket",6.75,lane_y(3.2)+.07,.42)
	hang("pot_shrub",7.75,lane_y(2.2)+.07,.40)
	hang("broom_set",2.35,lane_y(7.6)+.07,.24)

func timber_window(x: float,y: float,w: float,h: float) -> void:
	b(x,y,.10,w+.12,h+.12,.05,WOOD_FRAME)
	b(x,y,.13,w,h,.02,"3d4643")
	b(x-w*.25,y,.135,w*.46,h*.94,.02,"66706a")
	for off: float in [-.5,0.,.5]:
		b(x+off*w,y,.15,.045,h,.03,"6d4d31")
	b(x,y-h*.5-.07,.16,w+.20,.04,.10,WOOD_FRAME)

# 처마 앞을 지나 솟는 굵은 관과 둥근 갓. lean은 위로 갈수록 기우는 폭이다.
func vent(x: float,z: float,top: float,lean := 0.) -> void:
	var foot := Vector3(x,lane_y(10.-x)+.05,z)
	var tip := Vector3(x+lean,top,z+.05)
	if absf(lean)<.01:
		tip = Vector3(x,top,z)
	pipe_at([foot,foot.lerp(tip,.55)],.050,"b9a184")
	pipe_at([foot.lerp(tip,.55),tip],.050,"d8d3c4")
	tube(tubes,wall*(tip+Vector3.UP*.02),.085,.10,"8a7a63")
	tube(tubes,wall*(tip+Vector3.UP*.10),.12,.05,"6f5f4c")
	for h: float in [.35,.62]:
		var p := foot.lerp(tip,h)
		tube(tubes,wall*p,.058,.05,"8b7355")

# 집 동쪽에 이어 붙은 낮은 채. 회벽과 붉은 함석지붕, 그 위로 녹슨 다락
func east_shed() -> void:
	frame(FORK_AT,FORK_X)
	const E := 21.30
	var front := func(s: float) -> float: return lerpf(.55,1.62,clampf((s-10.2)/6.8,0.,1.))
	prism([at(10.15,front.call(10.15)),at(17.0,front.call(17.0)),at(17.0,2.0),at(10.15,2.0)],18.6,E+.1,"2#a8a596")
	var cells := []
	for i in 7:
		var s0 := 10.0+i
		var s1 := s0+1.0
		cells.append([[Vector3(s0,E,front.call(s0)-.45),Vector3(s0,E+1.0,2.75),Vector3(s1,E+1.0,2.75),Vector3(s1,E,front.call(s1)-.45)],[Vector2(s0,0),Vector2(s0,-2.6),Vector2(s1,-2.6),Vector2(s1,0)]])
	sheet(cells,gen("p_tin_rust",2.6,true,"b06a5c"),"LaneShedTin")
	for i in 54:
		var s := 10.05+i*.13
		bar(Vector3(s,E+.012,front.call(s)-.45),Vector3(s,E+1.012,2.75),.040,["7a2f28","8a3a30","6a2a24"][i%3])
	pipe_at([Vector3(10.1,E-.05,front.call(10.1)-.50),Vector3(17.0,E-.08,front.call(17.0)-.50)],.045,PVC)
	# 창과 온수기, 실외기
	for item: Array in [[12.4,20.35],[15.2,20.35]]:
		var s: float = item[0]
		var y: float = item[1]
		b(s,y,front.call(s)-.03,1.0,.95,.12,"8f8c80")
		b(s,y,front.call(s)-.08,.86,.82,.10,"3b4240")
		for i in 6:
			b(s-.40+i*.16,y,front.call(s)-.16,.022,.92,.022,"d3d1c8")
	var turn := Basis(Vector3.UP,PI+.155)
	gear.put("heater",wall*Transform3D(turn,Vector3(13.45,19.75,front.call(13.45)-.02)),"e8e6dd")
	gear.put("ac_slat",wall*Transform3D(turn,Vector3(14.2,lane_y(14.2)+.02,front.call(14.2)-.30)),"dedcd2")
	# 뒤채 위층을 감싼 녹슨 골함석
	b(13.9,23.2,1.76,6.75,1.80,.06,"6#7f6450")
	b(10.52,23.2,5.2,.06,1.85,6.9,"6#7f6450")
	for s: float in [12.2,15.2]:
		b(s,22.8,1.70,1.85,1.18,.08,"b9b4a4")
		b(s,22.8,1.67,1.68,1.0,.06,"39413f")
		b(s,22.8,1.64,.05,1.0,.04,"c9c5b8")

# 잔가지를 색별로 모아 두었다가 한 번에 놓는다. 그림자는 네 가지에 하나만 드리운다.
var sprigs := {}
func sprig(at: Vector3,out: Vector3,spin: float,size: float,tint: String) -> void:
	if not sprigs.has(tint):
		sprigs[tint] = []
	var turn := Basis.looking_at(-out.normalized(),Vector3(.01,1,.02))*Basis(Vector3.BACK,spin)
	sprigs[tint].append(Transform3D(turn.scaled(Vector3.ONE*size),at))

func finish_sprigs(label: String) -> void:
	var some: Array[Transform3D] = []
	for tint: String in sprigs:
		var items: Array[Transform3D] = []
		items.assign(sprigs[tint])
		sprig_batch(sprig_mesh(tint),items,label,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for i in range(0,items.size(),4):
			some.append(items[i])
	if some:
		sprig_batch(sprig_mesh("4a7038"),some,label+"Shade",GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	sprigs.clear()

func sprig_batch(mesh: Mesh,items: Array[Transform3D],label: String,shadow: GeometryInstance3D.ShadowCastingSetting) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = items.size()
	for i in items.size():
		batch.set_instance_transform(i,items[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.cast_shadow = shadow
	node.visibility_range_end = 70.
	add_child(node)

# 가운데가 바깥으로 살짝 접힌 잔가지 한 장. 법선을 덤불 바깥으로 모아 종이처럼 각지지 않게 한다.
func sprig_mesh(tint: String) -> Mesh:
	const HALF := .17
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.,1.]:
		for q: Vector2 in [Vector2(0,-1),Vector2(0,1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(1,-1)]:
			tool.set_normal(Vector3(q.x*s*.45,q.y*.3,1.).normalized())
			tool.set_uv(Vector2(.5+q.x*s*.5,.5-q.y*.5))
			tool.add_vertex(Vector3(q.x*s*HALF,q.y*HALF,-.05*q.x-.03*q.y*q.y))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Sprig.gdshader")
	mat.set_shader_parameter("foliage",HarePictures.gen("p_sprig","Color"))
	mat.set_shader_parameter("tint",Color(tint))
	tool.set_material(mat)
	return tool.commit()
