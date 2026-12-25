extends "res://world/districts/east/SchoolPass.gd"
## 참배 돌계단 위에서 동쪽으로 갈라지는 골목. N096·N091·N086 사진에서 읽었다. 높이와 물건 자리는 추정이다.
## 북쪽은 꽃이 늘어진 석축과 블록담, 남쪽은 녹슨 함석지붕을 인 낮은 집의 뒷벽이고, 끝에서 여섯 단이 윗마당 문으로 오른다.
## s는 널벽 집의 북서 모서리에서 동쪽, 벽 좌표의 z는 남쪽이다. 바닥 자리는 tools/world/shrine_lane.py와 같다.
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
const FORK_AT := Vector3(285.14,0,-181.28)
const FORK_X := Vector3(.91,0,-.4147)
const BACK_X := Vector3(-.91,0,.4147)
const WALL_D := -2.26
const WALL_END := 12.1
const TERRACE := 21.42
const BLOCK_TOP := 22.62
const FOOT_S := 10.75
const STEP_RUN := .26
const STEP_COUNT := 6
const LANDING := 20.30
const GATE_S := 13.45
const EAVE_Y := 21.34
const BLUE := "264c7d"
const PVC := "ded9c6"
const CREAM_GATE := "7b7368"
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

# 스캔한 요철을 입힌다. 스캔의 평균색으로 나누어 색은 점 색 그대로 두고 얼룩과 요철만 가져온다. 파일이 없으면 그린 결로 남는다.
const SCAN_MEAN := {"step_granite":Color(0.214,0.187,0.159),
	"pitted_concrete":Color(0.284,0.256,0.224),
	"worn_cement":Color(0.163,0.154,0.140),
	"concrete_wall":Color(0.295,0.290,0.270),
	"rough_concrete":Color(0.278,0.217,0.163),
	"dark_asphalt":Color(0.139,0.128,0.111),
	"mortar_block_wall":Color(0.233,0.209,0.174),
	"pale_mortar_wall":Color(0.324,0.237,0.158),
	"brown_planks":Color(0.121,0.097,0.074),
	"rust_panel":Color(0.393,0.352,0.294),
	"red_corrugated":Color(0.154,0.051,0.023),
	"aggregate":Color(0.217,0.194,0.184),
	"spray_mortar":Color(0.366,0.224,0.057),
	"pebbledash":Color(0.213,0.188,0.161),
	"granite":Color(0.301,0.273,0.247),
	"moss_grit":Color(0.160,0.125,0.074),
	"rough_concrete_dark":Color(0.183,0.143,0.101)}
func scan_over(node: Node,key: String,size: float,depth := 1.,tint := "ffffff") -> void:
	var skin := scan_skin(key,size,depth,tint)
	if skin:
		(node as MeshInstance3D).material_override = skin

func scan_skin(key: String,size: float,depth := 1.,tint := "ffffff") -> StandardMaterial3D:
	if not HareScans.ready([key]):
		return null
	var skin := HareScans.skin(key,size)
	var mean: Color = SCAN_MEAN[key]
	var want := Color(tint).srgb_to_linear()
	skin.albedo_color = Color(want.r/mean.r,want.g/mean.g,want.b/mean.b).linear_to_srgb()
	skin.normal_scale = depth
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	return skin

# "w#색"은 비바람에 삭은 시멘트. 스캔이 있으면 자잘한 구멍과 골재가 보이고, 없으면 그린 결로 선다.
func part_material(tint: String) -> Material:
	if tint.begins_with("w#"):
		var skin := scan_skin("aggregate",1.1,1.2,tint.get_slice("#",1))
		if not skin:
			return super.part_material("s#"+tint.get_slice("#",1))
		skin.uv1_triplanar = true
		skin.uv1_world_triplanar = true
		skin.uv1_scale = Vector3.ONE/1.1
		return skin
	return super.part_material(tint)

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
func pantiles(tool: SurfaceTool,from: Vector3,along: Vector3,down: Vector3,wide: float,long: float,parts: int,keep := PackedVector2Array(),shade := Color(.215,.232,.258),groove := 0.,vary := .26) -> void:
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
			var tone := .99-vary*.5+vary*(seed_at-floorf(seed_at))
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
	# 어귀(s<0)는 GateHouse.gd의 길바닥이 이어진다.
	var from := .0
	while from<GATE_S-.01:
		var to := minf(from+.42,GATE_S)
		var y0 := lane_y(from)+.012
		var y1 := lane_y(to)+.012
		var a := Vector3(from,y0,south.call(from))
		var c := Vector3(to,y1,south.call(to))
		var d := Vector3(to,y1,north.call(to))
		var e := Vector3(from,y0,north.call(from))
		cells.append([[a,c,d,e],[Vector2(a.x,a.z),Vector2(c.x,c.z),Vector2(d.x,d.z),Vector2(e.x,e.z)]])
		from = to
	sheet(cells,gen("p_mortar_old",2.2,true,"8b8c89"),"LanePaving")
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
	prism([Vector2(281.9,184.8),Vector2(284.7,184.8),Vector2(285.3,180.2),Vector2(283.4,179.2),Vector2(280.9,180.2)],17.6,18.30,"s#6b6860")
	# 어귀의 이음턱

func flat(points: Array) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return at(p.x,p.y))

func north_stones() -> void:
	var foot := func(p: Vector2) -> float: return lane_y((p.x-FORK_AT.x)*.91+(p.y+FORK_AT.z)*.4147)
	var top := func(_p: Vector2) -> float: return TERRACE
	stones(flat([Vector2(.32,WALL_D),Vector2(3.5,WALL_D),Vector2(6.7,WALL_D),Vector2(9.9,WALL_D),Vector2(WALL_END,WALL_D)]),foot,top,1.,.06,"")
	# N096·N091 사진의 큰 화강암. 어귀 모퉁이를 돌아 돌계단 쪽까지 한 면으로 쌓는다.
	var line := flat([Vector2(-.55,-4.6),Vector2(-.35,-3.4),Vector2(.10,WALL_D+.26),Vector2(3.5,WALL_D+.26),Vector2(6.7,WALL_D+.26),Vector2(9.9,WALL_D+.26),Vector2(WALL_END,WALL_D+.26)])
	var low := [19.15,19.0,lane_y(.1)-.12,lane_y(3.5)-.12,lane_y(6.7)-.12,lane_y(9.9)-.12,lane_y(WALL_END)-.12]
	var face := CarvedWall.new(line,low,line.map(func(_p: Vector2) -> float: return TERRACE),-1.,.10,96,.22)
	face.tones = ["c1c5cd","ccd0d7","b1b7bf","d3d9dc","bdbec0","c8cacb","acb1bb"]
	face.drip = .22
	face.roundness = .35
	face.backing()
	face.fill(.74,[],.009,.022)
	face_up(face,"LaneStones")
	if HareScans.ready(["granite"]):
		var grit := HareScans.skin("granite",.9)
		grit.albedo_color = Color(1.46,1.44,1.40)
		grit.vertex_color_use_as_albedo = true
		grit.vertex_color_is_srgb = true
		grit.normal_scale = 1.4
		(get_child(-1) as MeshInstance3D).material_override = grit
	# 모퉁이를 돌아 돌계단 쪽으로, 동쪽 끝은 윗마당 쪽으로 꺾인다.
	stones(flat([Vector2(-.30,-4.6),Vector2(-.10,-3.4),Vector2(.32,WALL_D)]),func(_p: Vector2) -> float: return 19.6,top,1.,.05,"")
	for i in 5:
		var long: float = [.62,.42][i%2]
		b(WALL_END+.20-long*.5,lane_y(WALL_END)+.20+i*.40,WALL_D-.04,long,.39,.56,["s#9b9184","s#8f867a","s#a39a8c"][i%3])

# 부채꼴 구멍을 낸 블록담과 덮개
func block_wall() -> void:
	var skin := gen("p_block_cmu",3.0,true,"e6e8ec")
	var line := [Vector2(-.24,-4.6),Vector2(-.06,-3.4),Vector2(.30,WALL_D-.10),Vector2(WALL_END+.02,WALL_D-.10)]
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
	sheet(cells,skin,"LaneBlocks")
	# 회칠한 아랫단
	b(6.2,TERRACE+.05,WALL_D-.01,11.8,.20,.10,"s#aaa597")
	for i in 6:
		var s := 1.5+i*1.95
		var y := TERRACE+.72
		b(s,y,WALL_D-.025,.40,.26,.03,"s#b5b0a2")
		for k in 4:
			var angle := PI*(.14+.24*k)
			var p := Vector3(s+cos(angle)*.115,y-.075+sin(angle)*.125,WALL_D-.005)
			piece(wall*p,Vector3(.058,.095,.012),"23241f",wall.basis*Basis(Vector3.BACK,angle-PI*.5))
		b(s,y-.095,WALL_D-.005,.07,.045,.012,"23241f")

# --- 윗마당으로 오르는 여섯 단 ---------------------------------------------

func upper_steps() -> void:
	const EDGE := -1.05
	const BACK := -2.24
	var foot := lane_y(FOOT_S)
	var rise := (LANDING-foot)/STEP_COUNT
	var top_s := FOOT_S+STEP_COUNT*STEP_RUN
	var mid := (EDGE+BACK)*.5
	var wide := EDGE-BACK
	for k in range(1,STEP_COUNT):
		var y := foot+rise*k
		var s0 := FOOT_S+(k-1)*STEP_RUN
		b(s0+STEP_RUN*.5,y-.60,mid,STEP_RUN,1.20,wide,["w#5f5d57","w#595751"][k%2])
		b(s0+STEP_RUN*.5-.012,y-.020,mid,STEP_RUN+.03,.045,wide+.03,["w#6d6b65","w#67655f"][k%2])
	# 계단참. 석축 끝을 돌아 윗마당 쪽으로 넓어진다.
	var s0 := top_s-STEP_RUN
	b((s0+GATE_S)*.5,LANDING-.60,mid,GATE_S-s0,1.20,wide,"w#5f5d57")
	b((s0+GATE_S)*.5,LANDING-.020,mid,GATE_S-s0+.03,.045,wide+.03,"w#6d6b65")
	prism([at(WALL_END+.12,BACK+.02),at(GATE_S,BACK+.02),at(GATE_S+.12,-3.66),at(WALL_END+.02,-3.62)],19.3,LANDING+.005,"w#6b6963")
	# 문 앞의 낮은 턱 하나
	b(12.62,LANDING+.08,-2.50,.62,.18,.34,"w#72706a")
	# 세로살 문. 집 쪽 짝은 닫혀 있고 담 쪽 짝은 공터 안으로 열려 담과 나란히 섰다.
	var pier := Vector3(GATE_S+.02,0,-2.42)
	var far := Vector3(12.36,0,-3.80)
	for p: Vector3 in [pier,far]:
		b(p.x,21.08,p.z,.14,1.72,.12,CREAM_GATE)
		b(p.x,21.96,p.z,.17,.04,.15,"6d665c")
	var hung := pier.lerp(far,.60)
	gate_leaf(hung,far,LANDING+.12)
	gate_leaf(pier+Vector3(.05,0,-.08),pier+Vector3(.02,0,-1.02),LANDING+.18)
	b(hung.x,LANDING+.36,hung.z,.05,.55,.05,"6f675a")
	# 우편함과 인터폰
	b(pier.x-.09,21.42,pier.z,.03,.18,.10,"b9b6ab")
	b(pier.x-.10,21.30,pier.z+.10,.09,.30,.22,"807a70")
	# 파란 손잡이. 계단참 끝에서 문 쪽으로 꺾인다.
	var low := Vector3(FOOT_S-.02,foot,EDGE-.06)
	var high := Vector3(top_s-.10,LANDING,EDGE-.06)
	var end := Vector3(GATE_S-.10,LANDING,EDGE-.06)
	var turn := Vector3(GATE_S-.10,LANDING,-1.92)
	for p: Vector3 in [low,low.lerp(high,.5),high,end,turn]:
		pipe_at([p,p+Vector3.UP*.86],.0165,BLUE)
	pipe_at([low+Vector3.UP*.70,low+Vector3(.03,.83,0),low+Vector3(.12,.93,0),high+Vector3.UP*.90,end+Vector3.UP*.90,turn+Vector3.UP*.90],.0165,BLUE)
	pipe_at([low+Vector3(0,.45,0),high+Vector3.UP*.45,end+Vector3.UP*.45,turn+Vector3.UP*.45],.0145,BLUE)
	# 칠이 벗겨져 녹이 드러난 자리
	for item: Array in [[low.lerp(high,.5),.02,.05],[high,.0,.06],[high,.41,.05],[end,.0,.045],[end,.43,.04],[turn,.44,.06],[low,.0,.07]]:
		var p: Vector3 = item[0]
		pipe_at([p+Vector3.UP*float(item[1]),p+Vector3.UP*(float(item[1])+float(item[2]))],.0172,"5b3d30")
	for s: float in [11.2,11.7,12.2,12.7,13.2]:
		feet.append(wall*Vector3(s,LANDING,EDGE+.02))

# 둥근 세로살을 댄 문 한 짝
func gate_leaf(a: Vector3,c: Vector3,low: float) -> void:
	for h: float in [.0,1.36]:
		bar(Vector3(a.x,low+h,a.z),Vector3(c.x,low+h,c.z),.05,CREAM_GATE)
	var count := ceili(a.distance_to(c)/.085)
	for i in count+1:
		var p := a.lerp(c,float(i)/count)
		pipe_at([Vector3(p.x,low+.02,p.z),Vector3(p.x,low+1.34,p.z)],.017,"96918a")

# --- 석축에 늘어진 꽃 -------------------------------------------------------

# 벽에 붙은 반쪽 타원 덩어리. 안쪽은 짙은 잎, 겉은 잎과 꽃을 흩는다.
func flowers() -> void:
	# 돌 틈의 짙은 덩굴 잎. [자리, 높이, 반 너비, 반 높이]
	var ivy := []
	for bed: Array in [[8.0,20.15,1.00,.85],[9.0,20.75,.50,.45],[9.60,20.95,.36,.50],[9.70,20.30,.34,.34],[10.62,20.50,.32,.42],[11.95,20.95,.28,.40],[6.4,19.55,.75,.38],[6.7,20.35,.60,.75],[4.8,19.35,.50,.28],[7.4,20.4,.6,.6]]:
		ivy.append(wall*Transform3D(Basis.from_scale(Vector3(bed[2]*2.1,bed[3]*2.1,1.1)),Vector3(bed[0],bed[1],WALL_D+.29)))
	for k in 11:
		ivy.append(wall*Transform3D(Basis.from_scale(Vector3(dice.randf_range(.16,.26),dice.randf_range(.34,.60),.55)),Vector3(dice.randf_range(.4,WALL_END-.2),dice.randf_range(19.5,21.3),WALL_D+.30)))
	HareFlowers.scatter(self,"creeper",ivy,60.,6.,17.)
	# N096·N091 사진에서 자리와 높이를 잰 꽃. 어귀는 크림빛 소국, 그 옆 4.5m 를 보라 떨기가 블록담까지 덮는다.
	var bushes := []
	for q: Array in [[2.30,21.32,.98],[3.62,21.36,1.06],[4.95,21.24,.95]]:
		bushes.append(wall*Transform3D(Basis(Vector3.UP,.12*sin(q[0]*7.)).scaled(Vector3.ONE*q[2]),Vector3(q[0],q[1],WALL_D+.28)))
	HareFlowers.stand(self,"lantana",bushes,0,60.,5.,14.)
	var beds := {}
	for q: Array in [[.62,21.08,3,.95],[1.08,21.20,3,.95],[.80,20.72,3,.80],[.80,20.10,0,.42],[1.62,20.22,0,.45],[2.05,20.25,0,.50],[6.35,21.00,3,.85],[7.15,20.85,3,1.0],[7.80,20.70,0,.85],[9.72,21.10,0,.70],[10.16,21.14,0,.55],[9.70,20.66,0,.42],[10.86,21.24,3,.50],[11.06,21.22,3,.50],[10.96,21.08,3,.46]]:
		if not beds.has(q[2]):
			beds[q[2]] = []
		var turn := Basis(Vector3.UP,.18*sin(q[0]*5.)).scaled(Vector3.ONE*q[3])
		beds[q[2]].append(wall*Transform3D(turn,Vector3(q[0],q[1],WALL_D+.31)))
	for look: int in beds:
		HareFlowers.stand(self,"mum",beds[look],look,60.,6.,17.)

# --- 남쪽의 낮은 집 ---------------------------------------------------------

# 골목 쪽 지붕면을 덮은 녹슨 골함석
func tin_roof() -> void:
	# 비탈은 GateHouse.gd가 한 장으로 덮는다. 여기서는 처마 끝 널과 홈통만 둔다.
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
