extends "res://world/districts/west/BankFork.gd"
## 학교 아래 골목의 흰 박공집과 블록담 두른 마당. N159·N155·N163 사진에서 읽었다. 옛 축대는 tools/world/school_yard.py가 걷는다.
## wall의 x는 흰 집 길가 벽을 따라 북쪽, y는 높이, z는 길 쪽이다. 마당 안쪽과 별채의 깊이는 사진에 가려 추정으로 이었다.
const FACE := .45
const SOUTH := -1.91
const NORTH := 4.93
const RIDGE := Vector2(2.2,20.78)
const GABLE_FALL := .52
const DEEP := -6.3
const WALL_TOP := 17.34
const SOIL := 17.02
const OLD_WOOD := ["3f342b","4a3d32","352b24"]
const ORANGE_BOARD := ["4#a17953","4#9b734e","4#a77f58","4#956e4b"]
const BLOCK_OLD := ["bcb6a6","b4ad9d","c2bcad","aca595"]
const DRY := ["a8955c","8f7f4c","b7a672","7c7440","6d7a3c"]
const BANK := preload("res://world/districts/west/SchoolLaneBank.gd")
var beds := PackedVector2Array()

## 밑이 앞으로 나오는 거리가 자리마다 다른 담. 굽이를 돌며 비탈진 면이 선다.
class LeaningWall extends CarvedWall:
	var leans: Array[float] = []
	func code_of() -> Array:
		return [CarvedWall,load("res://world/districts/west/SchoolYard.gd")]
	func spot(q: Vector2,lift: float) -> Vector3:
		var i := part(q.x)
		var f := clampf((q.x-ends[i])/(ends[i+1]-ends[i]),0.,1.)
		lean = lerpf(leans[i],leans[i+1],f)
		return super.spot(q,lift)

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"old_wood":["37291f","352b24","4a3d32","3f342b"],
	"pane":["2c302e","39423f"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build_yard(village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 159
	bump = FastNoiseLite.new()
	bump.seed = 1590
	bump.frequency = 1.
	gear = HareStreetProps.new()
	gear.name = "SchoolYardGear"
	add_child(gear)
	var home: Transform3D = BANK.house_frame()
	home.origin -= home.basis.z*.49
	home.origin.y = 0.
	wall = home
	plaster()
	timbers()
	white_roof()
	lattice_box()
	tin_lean()
	glass_annex()
	orange_side()
	close("SchoolYardHome_")
	yard_soil()
	yard_walls()
	lane_stones()
	yard_green()
	close("SchoolYardGarden_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,14)
	finish_sprigs("SchoolYardLeaves")
	gear.finish()

func eave(u: float) -> float:
	return RIDGE.y-absf(u-RIDGE.x)*GABLE_FALL

func plan(u: float,d: float) -> Vector2:
	var p := wall*Vector3(u,0.,d)
	return Vector2(p.x,-p.z)

# --- 흰 박공집 ------------------------------------------------------------------

func plaster() -> void:
	var skin := stucco("e9e4d8",0.,.42,4.6,.5)
	var cells := []
	var line := [SOUTH,-1.41,-.73,RIDGE.x,NORTH]
	for i in line.size()-1:
		var a: float = line[i]
		var c: float = line[i+1]
		cells.append([[Vector3(a,15.7,FACE),Vector3(a,eave(a),FACE),Vector3(c,eave(c),FACE),Vector3(c,15.7,FACE)],
			[Vector2(a,-.9),Vector2(a,eave(a)-16.6),Vector2(c,eave(c)-16.6),Vector2(c,-.9)]])
	# 마당 쪽 옆벽과 뒷벽
	for q: Array in [[Vector2(SOUTH,DEEP),Vector2(SOUTH,FACE)],[Vector2(NORTH,DEEP),Vector2(SOUTH,DEEP)]]:
		var a: Vector2 = q[0]
		var c: Vector2 = q[1]
		var long := a.distance_to(c)
		cells.append([[Vector3(a.x,15.7,a.y),Vector3(a.x,eave(a.x),a.y),Vector3(c.x,eave(c.x),c.y),Vector3(c.x,15.7,c.y)],
			[Vector2(0,-.9),Vector2(0,eave(a.x)-16.6),Vector2(long,eave(c.x)-16.6),Vector2(long,-.9)]])
	cells.append([[Vector3(NORTH,eave(NORTH),DEEP),Vector3(RIDGE.x,RIDGE.y,DEEP),Vector3(SOUTH,eave(SOUTH),DEEP),Vector3(SOUTH,eave(SOUTH),DEEP)],
		[Vector2(0,2.),Vector2(2.7,3.4),Vector2(6.8,1.5),Vector2(6.8,1.5)]])
	sheet(cells,skin,"SchoolYardPlaster")
	# 벽 밑에 바른 회색 시멘트. 위 가장자리만 살짝 도드라진다.
	b((SOUTH+NORTH)*.5,16.5,FACE+.004,NORTH-SOUTH,1.64,.022,"s#88847a")
	b(SOUTH-.004,16.5,(DEEP+FACE)*.5,.022,1.64,FACE-DEEP,"s#88847a")
	# 남쪽 모서리의 잿빛 판
	b((SOUTH-1.41)*.5,17.97,FACE+.012,.5,1.30,.022,"s#7f776a")
	# 모서리를 둥글린 작은 통풍구
	b(.04,18.24,FACE+.004,.32,.17,.018,"14110f")
	b(.04,18.24,FACE+.004,.25,.215,.018,"14110f")
	for side: float in [-1.,1.]:
		b(.04+side*.175,18.24,FACE+.012,.022,.19,.024,"s#b9b2a2")
		b(.04,18.24+side*.12,FACE+.012,.27,.022,.024,"s#b9b2a2")

func timbers() -> void:
	# 휜 통나무 들보 둘. 아래 것은 지붕 밑까지, 위 것은 북쪽 박공을 가로지른다.
	var log_at := func(from: float,to: float,y: float,sag: float,thick: float) -> void:
		var last := Vector3(from,y,FACE+.03)
		for k in range(1,9):
			var t := k/8.
			var p := Vector3(lerpf(from,to,t),y+sag*sin(t*PI)+.012*sin(k*2.1),FACE+.03)
			piece(wall*((last+p)*.5),Vector3(last.distance_to(p)+.02,thick*(1.+.10*sin(k*1.7)),.10),OLD_WOOD[k%3],wall.basis*Basis(Vector3.BACK,atan2(p.y-last.y,p.x-last.x)))
			last = p
	log_at.call(-2.05,.62,18.72,.075,.13)
	log_at.call(.45,NORTH,19.16,.03,.12)
	log_at.call(.75,3.75,19.86,.05,.11)
	for q: Array in [[-1.41,17.34,18.70,.075],[-.73,17.34,18.74,.075],[-.47,18.82,19.36,.10],[RIDGE.x,19.92,20.70,.10],[3.9,17.34,19.1,.07],[SOUTH+.03,17.3,18.6,.07]]:
		b(q[0],(q[1]+q[2])*.5,FACE+.022,q[3],q[2]-q[1],.045,OLD_WOOD[1])
	# 처마 밑으로 삐져나온 도리 끝
	for u: float in [SOUTH+.1,-.47,RIDGE.x,3.6]:
		tube(tubes,wall*Vector3(u,eave(u)-.10,FACE+.16),.065,.62,"3d2f25",0.,PI*.5)
	# 비스듬히 내려오는 흰 홈통
	pipe_at([Vector3(.02,19.52,FACE+.42),Vector3(.10,19.30,FACE+.14),Vector3(.24,18.0,FACE+.12),Vector3(.43,16.42,FACE+.12)],.047,"d9dad4")
	for y: float in [19.0,17.5]:
		b(.13 if y>18. else .30,y,FACE+.07,.12,.03,.14,"c3c4bd")

func white_roof() -> void:
	# 지붕 밑 널과 서까래, 그 위의 기와. 길 쪽으로 반 미터 남짓 내민다.
	const OUT := FACE+.56
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var foot: float = SOUTH-.50 if side<0. else NORTH-.02
		var run := absf(foot-RIDGE.x)
		var fall := Vector3(side,-GABLE_FALL,0.).normalized()
		var long := run*sqrt(1.+GABLE_FALL*GABLE_FALL)
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan(GABLE_FALL))
		var mid := Vector3((foot+RIDGE.x)*.5,RIDGE.y-GABLE_FALL*run*.5,0.)
		piece(wall*(mid+Vector3(0,.035,(DEEP-.3+OUT)*.5)),Vector3(long,.03,OUT-DEEP+.3),"4#573f2e",turn)
		for k in 7:
			piece(wall*(mid+Vector3(0,-.012,OUT-.05-k*.36)),Vector3(long,.065,.05),OLD_WOOD[k%3],turn)
		# 박공 끝에 댄 널
		piece(wall*(mid+Vector3(0,.02,OUT)),Vector3(long+.03,.15,.03),OLD_WOOD[2],turn)
		pantiles(tool,wall*(Vector3(RIDGE.x,RIDGE.y+.065,DEEP-.34)),wall.basis.z,wall.basis*fall,OUT-DEEP+.38,long+.05,7,PackedVector2Array(),Color(.235,.235,.232),.45,.34)
		# 박공 가장자리의 수키와와 처마 끝 막새
		var tiles := roundi(long/.235)
		for k in tiles:
			var p := Vector3(RIDGE.x,RIDGE.y+.115,OUT+.01)+fall*(k+.5)*long/tiles
			piece(wall*p,Vector3(.235,.055,.15),"3f4041" if k%3 else "4a4a49",turn*Basis(Vector3.BACK,.05*side))
			piece(wall*(p+Vector3(0,-.075,.065)),Vector3(.225,.13,.02),"454646",turn)
	tiled(tool,"SchoolYardTiles",.6)
	# 용마루: 납작한 기와 두 켜와 둥근 마루
	var span_z := OUT-DEEP+.34
	b(RIDGE.x,RIDGE.y+.15,(OUT+DEEP-.3)*.5,.30,.05,span_z,"47484a")
	b(RIDGE.x,RIDGE.y+.20,(OUT+DEEP-.3)*.5,.25,.05,span_z-.02,"3c3d3f")
	for k in 24:
		tube(tubes,wall*Vector3(RIDGE.x,RIDGE.y+.235,OUT-.14-k*span_z/24.),.085,span_z/24.-.012,"4c4d4e" if k%4 else "424345",0.,PI*.5)
	tube(tubes,wall*Vector3(RIDGE.x,RIDGE.y+.23,OUT+.0),.12,.06,"3b3c3e",0.,PI*.5)
	# 남쪽 처마 홈통과 모서리를 타고 내리는 관
	pipe_at([Vector3(SOUTH-.56,eave(SOUTH-.5)+.0,OUT-.02),Vector3(SOUTH-.56,eave(SOUTH-.5)-.04,DEEP)],.05,"8f8c84")
	pipe_at([Vector3(SOUTH-.56,eave(SOUTH-.5)-.05,FACE-.05),Vector3(SOUTH-.10,eave(SOUTH)-.45,FACE-.08),Vector3(SOUTH-.08,16.9,FACE-.08)],.032,"a9a69c")

# 길로 내민 나무살 창(出格子)과 그 위의 널 차양
func lattice_box() -> void:
	const L := .52
	const R := 2.72
	const LOW := 16.98
	const HIGH := 18.84
	const Z := FACE+.40
	var mid := (L+R)*.5
	var wide := R-L
	b(mid,17.18,(FACE+Z)*.5,wide,.40,.36,"s#8d887c")
	b(mid,LOW,(FACE+Z)*.5,wide+.10,.06,.44,OLD_WOOD[0])
	b(mid,18.10,Z-.10,wide,1.44,.03,"2c302e")
	# 살 뒤의 미닫이. 유리는 어둡고 틀만 비친다.
	for k in 5:
		b(L+.05+k*(wide-.1)/4.,18.10,Z-.075,.04,1.42,.03,OLD_WOOD[1])
	for y: float in [17.44,17.86,18.30,18.74]:
		b(mid,y,Z-.075,wide,.028,.028,OLD_WOOD[1])
	for q: Array in [[L-.04,.12],[R+.04,.09]]:
		b(q[0],17.82,Z-.04,q[1],2.02,.11,"4a392d")
		b(q[0],18.05,(FACE+Z)*.5,.05,1.6,.36,"s#cfc8b8" if q[0]>1. else "4f4033")
	var bars := 17
	for k in bars:
		var u := L+.09+k*(wide-.18)/(bars-1)
		b(u,18.05+.006*sin(k*2.3),Z+.035,.038,1.50,.045,OLD_WOOD[k%3])
	for y: float in [17.40,17.80,18.42,18.76]:
		b(mid,y,Z+.002,wide,.05,.035,OLD_WOOD[2])
	# 차양: 처진 널 한 장, 받친 서까래, 앞을 누른 굵은 나무
	var tilt := Basis(Vector3.RIGHT,.24)
	b(mid,HIGH+.04,Z,wide+.2,.10,.12,OLD_WOOD[0])
	for k in 5:
		piece(wall*Vector3(mid,19.075-.024*k*1.02+.012,FACE+.08+.155*k),Vector3(wide+.75+.02*sin(k*3.),.022,.17),["5b4f42","4e4338","665a4b"][k%3],wall.basis*tilt)
	for k in 7:
		piece(wall*Vector3(L-.22+k*(wide+.44)/6.,18.985,FACE+.36),Vector3(.045,.055,.74),OLD_WOOD[k%3],wall.basis*tilt)
	b(mid,18.925,FACE+.73,wide+.78,.075,.05,OLD_WOOD[2])
	# 북쪽 흰 벽에 달린 계량기와 전선, 집 앞의 흰 통
	rounded(4.25,18.62,FACE+.08,.20,.30,.14,.02,"8d918c",.5)
	b(4.25,18.68,FACE+.155,.12,.10,.01,"343a38")
	pipe_at([Vector3(4.25,18.78,FACE+.05),Vector3(4.27,19.1,FACE+.05),Vector3(4.86,19.5,FACE+.10)],.010,"2a2a29")
	const y0 := 16.86
	tube(tubes,wall*Vector3(3.15,y0+.17,FACE+.28),.135,.34,"dcdcd6")
	tube(tubes,wall*Vector3(3.15,y0+.35,FACE+.28),.145,.035,"cfcfc8")
	# 상자 밑의 굄돌
	for k in 9:
		tea_boulder(wall*Vector3(L+.1+k*.30,16.62+.035*k,FACE+.20+.06*sin(k*2.)),Vector3(.19,.13,.15)*(.85+.25*sin(k*4.1)),700+k,["8d877b","7d776c","99917f"][k%3])

# 벽과 블록담 사이를 덮은 물결 함석. 위 장은 잿빛, 아래 장은 붉게 녹슬었다.
func tin_lean() -> void:
	const L := -1.95
	const R := -.25
	var up := Transform3D(Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK),Vector3(R,17.52,FACE+.03))
	ribbed(wall*up,box_poly(0.,0.,.36,R-L),[0.],ribbed_skin("8a8375",.052,.35,.0,1.,.45),func(_x: float,_r: int) -> float: return .30,"SchoolYardTin",[],.052,.008)
	var out := Vector3(0.,-.17,.46).normalized()
	var lay := Transform3D(Basis(-out,Vector3.LEFT,(-out).cross(Vector3.LEFT)),Vector3(R+.03,17.385,FACE+.49))
	ribbed(wall*lay,box_poly(0.,0.,.48,R-L+.08),[0.],ribbed_skin("6e3022",.064,.2,.0,1.,.45),func(_x: float,_r: int) -> float: return .78,"SchoolYardRust",[],.064,.010)

# 마당 깊숙이 붙은 유리문 별채
func glass_annex() -> void:
	const A := -4.15
	const Z := -2.55
	const LONG := 3.7
	var wide := SOUTH-A
	b((A+SOUTH)*.5,17.10,Z-.06,wide,.30,.14,"s#8a867c")
	b((A+SOUTH)*.5,19.0,Z-.05,wide+.1,.16,.14,OLD_WOOD[0])
	b((A+SOUTH)*.5,18.1,Z-.10,wide,1.8,.03,"39423f")
	for k in 5:
		b(A+k*wide/4.,18.1,Z-.04,.055,1.78,.06,OLD_WOOD[2])
	for k in 8:
		b(A+(k+.5)*wide/8.,18.25,Z-.05,.022,1.4,.03,OLD_WOOD[1])
	for y: float in [17.32,17.62,18.08,18.52,18.93]:
		b((A+SOUTH)*.5,y,Z-.045,wide,.035,.04,OLD_WOOD[1])
	b(A,18.05,Z-LONG*.5,.06,2.1,LONG,"4#5b4a3b")
	b((A+SOUTH)*.5,18.05,Z-LONG,wide,2.1,.06,"4#5b4a3b")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector3(-1.,-.34,0.).normalized()
	pantiles(tool,wall*Vector3(SOUTH,19.88,Z-LONG-.2),wall.basis.z,wall.basis*down,LONG+.75,(wide+.55)*1.056,7,PackedVector2Array(),Color(.215,.222,.228),.45,.3)
	tiled(tool,"SchoolYardAnnexTiles",.6)
	piece(wall*Vector3((SOUTH+A-.5)*.5,19.42,Z-LONG*.5+.18),Vector3((wide+.55)*1.056,.03,LONG+.72),"4#4a382b",wall.basis*Basis(Vector3.BACK,atan(.34)))

# 헐린 남쪽 채가 붙어 있던 주황 널집의 옆벽
func orange_side() -> void:
	var step := .182
	for k in 50:
		var d := .34-(k+.5)*step
		var high := 23.17+.0705*minf(d,0.)
		b(NORTH+.045,(high+15.9)*.5,d,.05,high-15.9,step-.012,ORANGE_BOARD[(k*7+k/5)%4])
	b(NORTH+.075,19.5,-4.38,.04,7.,9.4,"37291f")
	for y: float in [20.55,22.5]:
		b(NORTH+.012,y,-4.3,.03,.05,9.2,"3b2f27")

# --- 마당 ----------------------------------------------------------------------

func yard_soil() -> void:
	beds = PackedVector2Array([plan(SOUTH+.05,FACE+.35),Vector2(217.4,139.9),Vector2(218.84,136.55),Vector2(218.95,135.45),Vector2(217.15,134.36),Vector2(212.3,131.98),Vector2(209.9,131.75),Vector2(207.05,139.24),plan(NORTH,-9.2),plan(NORTH,DEEP+.05),plan(SOUTH+.05,DEEP+.05)])
	ground_sheet(beds,func(p: Vector2) -> float:
		return SOIL+.05*wide_noise(at_world(p,0),1.3)+.02*wide_noise(at_world(p,0),5.),
	func(v: Vector3) -> Color:
		var tone := .30*(1.+.45*wide_noise(v,1.1))
		return Color(tone*1.12,tone*1.0,tone*.72),
	"SchoolYardSoil",grit_skin(1.2,.8,0.,1.2,"granite",.5),.22)

func old_blocks(points: Array,low: float,highs: Array,seed_index: int) -> void:
	for back: bool in [false,true]:
		var side := []
		for i in points.size():
			side.append((points[i] as Vector2)+edge_out(points,i)*(-.06 if back else .06))
		var tops := highs.duplicate()
		if back:
			side.reverse()
			tops.reverse()
		var face := CarvedWall.new(side,side.map(func(_p: Vector2) -> float: return low),tops,-1.,0.,seed_index,.12)
		face.tones = BLOCK_OLD
		face.shade = Vector2(.94,1.04)
		face.mud = Color(.40,.385,.345)
		face.flat = true
		face.bond = 0.
		face.mortar = .55
		face.drip = .38
		face.courses(.395,.195,.006,.004)
		face.backing()
		var title := "SchoolYardBlocks%d_%d"%[seed_index,int(back)]
		face_up(face,title)
		(get_node(title) as MeshInstance3D).material_override = grit_skin(.30,.45,.75,.5)
	var cells := []
	var run := 0.
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var c: Vector2 = points[i+1]
		var way := (c-a).normalized()
		var turn := Basis(Vector3(way.x,0,-way.y),Vector3.UP,Vector3(way.x,0,-way.y).cross(Vector3.UP))
		var high: float = minf(highs[i],highs[i+1])
		piece(at_world((a+c)*.5,(low+high)*.5-.02),Vector3(a.distance_to(c),high-low-.03,.085),"s#a59d8b",turn)
		var foot := []
		for q: Vector2 in [a,c]:
			foot.append(q+edge_out(points,points.find(q))*.082)
		var s0 := run
		run += a.distance_to(c)
		cells.append([[at_world(foot[0],13.2),at_world(foot[0],low+.37),at_world(foot[1],low+.37),at_world(foot[1],13.2)],
			[Vector2(s0,0.),Vector2(s0,low-12.83),Vector2(run,low-12.83),Vector2(run,0.)]])
		# 블록 밑의 시멘트 벽. 길이 내려갈수록 많이 드러난다.
		var out := Vector2(way.y,-way.x)
		piece(at_world((a+c)*.5+out*.004,(low+.36+13.2)*.5),Vector3(a.distance_to(c)+.02,low+.36-13.2,.150),"s#a39b89",turn)
	var keep := wall
	wall = Transform3D.IDENTITY
	sheet(cells,stucco("aaa28f",0.,.8,low-12.83,.8),"SchoolYardFoot%d"%seed_index)
	wall = keep

func yard_walls() -> void:
	var line := []
	for p: Vector3 in BANK.WEST:
		line.append(Vector2(p.x,-p.z))
	# 북쪽 끝은 함석 밑에서 끊긴다.
	line[0] = (line[0] as Vector2).lerp(line[1],.17)
	var tops := line.map(func(_p: Vector2) -> float: return WALL_TOP)
	old_blocks(line,15.78,tops,1591)
	old_blocks([line[-1],Vector2(214.8,133.15),Vector2(212.3,131.95)],15.78,[WALL_TOP,WALL_TOP,WALL_TOP],1592)
	old_blocks([Vector2(212.3,131.95),Vector2(209.95,131.72)],16.4,[18.0,18.0],1593)
	# 윗집 터를 받친 돌담
	stone_run([Vector2(210.02,131.7),Vector2(207.16,139.24),Vector2(205.1,144.6)],[16.8,16.8,16.8],[20.05,20.05,20.05],"SchoolYardBack",1594,.42)

# 골목 동쪽의 높은 석축. 네모난 화강암을 마름모로 세워 비스듬히 물렸다.
func lane_stones() -> void:
	var line := []
	var low := []
	var high := []
	var leans: Array[float] = []
	for v: Vector4 in BANK.LINE:
		var base := Vector2(v.x,-v.z)
		var top: Vector3 = BANK.crest_of(v)
		line.append(Vector2(top.x,-top.z))
		leans.append(base.distance_to(line[-1])*.94)
		low.append(v.y-.18)
		high.append(v.w-.075)
	for i in line.size():
		line[i] = (line[i] as Vector2)+edge_out(BANK.LINE.map(func(v: Vector4) -> Vector2: return Vector2(v.x,-v.z)),i)*.055
	var face := LeaningWall.new(line,low,high,-1.,.5,1595,.42)
	face.leans = leans
	face.tones = ["a9a7a2","9c9a96","b3afa8","a39c92","8f8d89","b0a596","a8aaab"]
	face.mud = Color(.20,.19,.165)
	face.roundness = .45
	face.chip = .016
	face.ragged = .008
	face.loose = Vector2(.36,.33)
	face.shade = Vector2(.76,1.12)
	face.drip = .35
	face.mortar = .25
	face.backing()
	face.diamonds(.33,.009,.030)
	face_up(face,"SchoolLaneStones")
	stone_skin("SchoolLaneStones")

func yard_green() -> void:
	# 전정해 줄기만 남은 나무. 담쟁이가 감고 꼭대기에만 잎이 있다.
	var foot := at_world(Vector2(215.55,137.05),SOIL-.1)
	var last := foot
	for k in range(1,9):
		var p := foot+Vector3(.09*sin(k*1.3),.46*k,.07*cos(k*1.1))
		span(last,p,.27-.012*k,.27-.012*k,"54432f" if k%2 else "4b3b2a")
		leaf_mass(p,Vector3(.17,.26,.17),26,["4d5a2c","6b6a34","5b4a2a","77703d"],.14,.28)
		last = p
	for k in 7:
		var a := k*2.4
		leaf_mass(last+Vector3(.42*cos(a),.12+.16*(k%4),.42*sin(a)),Vector3(.36,.34,.36),70,["6f7d38","5a6e30","868440","4a5c2a"],.20,.38)
	span(last+Vector3(0,-1.1,0),last+Vector3(.62,-.86,.18),.10,.10,"4b3b2a")
	# 담 위로 넘어온 떨기와 감나무
	for q: Array in [[Vector2(217.9,137.6),.55],[Vector2(217.3,138.5),.42],[Vector2(218.2,136.6),.5],[Vector2(216.4,134.6),.62],[Vector2(214.9,133.8),.6]]:
		var at := at_world(q[0],SOIL+.45)
		for k in 6:
			var a := k*2.4
			var tip := at+Vector3(.34*cos(a),.12+.17*k,.34*sin(a))
			span(at-Vector3.UP*.5,tip,.022,.022,"57472f")
			leaf_mass(tip,Vector3.ONE*float(q[1])*.62,58,["47632b","5a7734","6c8a3e","3b5426"],.18,.34)
	var trunk := at_world(Vector2(214.6,135.4),SOIL-.1)
	span(trunk,trunk+Vector3(.05,1.5,.03),.17,.17,"4d4133")
	for k in 11:
		var a := k*2.4
		var knee := trunk+Vector3(.05,1.45+.08*k,.03)
		var tip := knee+Vector3((.7+.05*k)*cos(a),.75+.09*(k%5),(.7+.05*k)*sin(a))
		span(knee,tip,.05,.05,"544738")
		leaf_mass(tip,Vector3(.5,.42,.5),64,["6d7f36","8c8a3a","a3843a","566c2e","b06f34"],.26,.44)
	# 마른 풀
	for i in 2600:
		var p := Vector2(dice.randf_range(206.,219.),dice.randf_range(131.8,143.))
		if not Geometry2D.is_point_in_polygon(p,beds) or wide_noise(at_world(p,3.),.9)<-.14:
			continue
		sprig(at_world(p,SOIL+dice.randf_range(.0,.10)),Vector3(dice.randf_range(-.4,.4),1.,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.16,.34),DRY[i%5])
	# 담 안쪽 턱에 늘어놓은 빈 화분과 푸른 비닐
	for k in 9:
		var p := Vector2(217.35,139.55).lerp(Vector2(218.25,137.35),k/8.)-Vector2(.34+.10*(k%2),.12)
		var r := .085+.02*sin(k*2.7)
		tube(tubes,at_world(p,WALL_TOP-.02+r*.3),r,.20,["6d4a36","4a4640","7b553f","57524a"][k%4])
		tube(tubes,at_world(p,WALL_TOP+.08+r*.3),r*1.10,.03,["76513c","524d46","845c45","5f5a51"][k%4])
	for k in 7:
		var p := Vector2(217.05,139.75)+Vector2(.10*cos(k*2.4),.13*sin(k*2.4))
		rounded_world(at_world(p,WALL_TOP+.10+.03*(k%3)),Vector3(.17,.08,.15),["56789a","6b88a4","486a8c"][k%3],k*1.1)

func rounded_world(p: Vector3,size_of: Vector3,tint: String,spin: float) -> void:
	piece(p,size_of,tint,Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,.35*sin(spin*3.)))
