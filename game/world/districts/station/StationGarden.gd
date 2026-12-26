extends "res://world/buildings/Shop.gd"
## 역 남쪽. 기존 지하도 옆 벤치와 철길 사이의 시야를 비운다.
# 돌담 바깥의 벤치는 생선 가게와 자전거 보관소 사이로 물길이 보이는 곳에 둔다.
const SEAT := Vector3(154.36,3.264,-9.14)
const SIDE := Vector3(.727,0,-.6866)
const FACE := Vector3(.6866,0,.727)
const REST := SEAT+Vector3.UP*1.19
const VIEW := Vector3(161.0,4.08,10.51)
const CENTER := Vector3(106.18,4.18,23.10)
const POST := "564034"
const WOOD := "966347"
const GREEN := "35625a"
const TRIM := "c2d2b5"
const SHADE := "2e4844"
const ZINC := "828b81"
const TREES := [
	# 선로 철망과 산책로 사이의 긴 생울타리는 StationWalks.gd 의 hedge() 가 만든다.
	["kaki",76.51,3.41,26.23,.92,.14],["kusu",81.5,3.52,25.96,.94,2.32],
	["kaki",85.97,3.72,26.42,1.07,2.35],["kusu",89.18,3.85,26.13,.77,1.28],
	["kaki",96.44,4.04,26.07,.94,1.56],["kaki",99.7,3.91,26.33,.74,.08],
	["kusu",111.38,3.14,25.94,1.16,.34],["kaki",114.84,3.02,24.88,1.03,1.56],
	["kaki",115.55,3.65,15.36,.9,1.78],["kusu",109.18,4.06,11.62,.92,1.58],
	["kaki",128.36,3.24,11.93,.92,.73],["kaki",118.28,3.99,5.72,.8,-1.01],
	["shrub",83.64,3.54,25.87,.84,.5],["ajisai",85.4,3.66,25.54,1.24,-.4],
	["shrub",87.52,3.78,25.82,.86,2.84],["shrub",90.54,3.89,25.94,1.06,.93],
	["shrub",95.84,4.08,25.62,.78,.61],["ajisai",97.53,3.97,26.06,1.23,1.04],
	["shrub",102.81,3.94,26.43,1.06,1.45],["shrub",110.04,3.48,24.3,.97,2.16],
	["ajisai",110.78,3.45,22.6,1.36,-.15],["shrub",111.68,3.28,22.44,.86,1.18],
	["shrub",114.64,3.06,19.87,.9,.28],["ajisai",114.29,3.11,18.93,1.18,2.1],
	["shrub",115.98,3.09,18.34,1.07,2.01],["shrub",116.91,3.08,17.83,1.16,1.01],
	["shrub",132.,3.75,-6.,.79,.36],["kaki",137.,3.68,-10.,.81,1.9],
	["shrub",139.,4.08,-3.,.86,.51],["kusu",143.,4.13,-5.,.74,-1.3],
	["kaki",161.,3.61,-24.,.78,1.71],
	["shrub",112.04,4.06,11.48,.76,.45],["ajisai",110.29,4.06,12.08,1.16,.79]]
const TRACK := [Vector2(72.4,25.16),Vector2(85.,18.31),Vector2(110.,3.92),Vector2(126.,-4.91),
	Vector2(149.,-20.95),Vector2(160.,-28.57),Vector2(175.8,-39.48)]
const BANK := [Vector2(69.,27.45),Vector2(108.,27.45),Vector2(113.,26.29),Vector2(115.,26.29),Vector2(128.,13.98),Vector2(134.,8.26),
	Vector2(141.,1.68),Vector2(149.5,-6.32),Vector2(156.6,-12.8)]
# N382 H270·N377 H270. 보도를 따라 이어지는 낮은 풀 둔덕. 돌계단 양옆에서 끊긴다.
const MOUNDS := [[Vector2(128.,13.98),Vector2(134.,8.26),Vector2(141.,1.68),Vector2(145.92,-2.95)],[Vector2(148.88,-5.74),Vector2(149.5,-6.32),Vector2(156.6,-12.8)]]
const MOUND_AREA := Rect2(125.,-16.,34.,33.)
var soil: Material
var masonry: Material
var tubes := {}
var bounds: Array[PackedVector2Array] = []
var posts := PackedVector3Array()
var paving := PackedVector3Array()
# 구운 보행 지도에 줄기 자국만 남은 옛 감나무(사진 N368 에는 없어 심지 않는다)
const OLD_PERSIMMON := Vector3(166.489,3.48,-25.619)
const TRUNKS := [Vector2(126.022,5.586),Vector2(112.421,6.514),Vector2(120.473,16.584),Vector2(93.23,16.33),
	Vector2(134.848,-5.833),Vector2(152.124,-18.434),
	Vector2(141.127,-14.871),Vector2(146.72,-9.825),Vector2(174.,-32.)]

# 흙길 셰이더와 왕복 검사가 같은 굽이를 사용한다.
const TRAIL := [Vector2(131.,1.41),Vector2(134.,-.25),Vector2(137.9,-5.),Vector2(142.8,-9.76),
	Vector2(147.8,-12.96),Vector2(154.4,-15.96),Vector2(160.,-20.46),Vector2(165.4,-23.62),
	Vector2(167.93,-27.04),Vector2(169.98,-27.83),Vector2(171.97,-26.03)]
const ORIGIN := Vector3(171.97,2.96,-26.03)
const UPHILL := Vector3(-.7429,0,-.6694)
const ALONG := Vector3(.6694,0,-.7429)

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["8b8577","a89d89","aca899"],
	"painted":["373936","35625a"]}

static func step_height(flat: Vector2) -> float:
	var delta := Vector3(flat.x,0,flat.y)-ORIGIN
	var d := delta.dot(UPHILL)
	if absf(delta.dot(ALONG))>.97 or d<-.53 or d>1.35:
		return -INF
	return 3.117 if d<-.155 else (3.274 if d<.22 else 3.431)

func exit_steps() -> void:
	var axes := Basis(-ALONG,Vector3.UP,UPHILL)
	for row: Array in [[-.53,-.155,3.117],[-.155,.22,3.274],[.22,1.35,3.431]]:
		var a: float = row[0]
		var b: float = row[1]
		var h: float = row[2]
		var at := ORIGIN+Vector3.UP*(h-ORIGIN.y)
		piece(at+UPHILL*(a+b)*.5-Vector3.UP*.334,Vector3(1.95,.668,b-a),"a89d89",axes)
		for i in 3:
			piece(at+UPHILL*(a+.046+.026*i),Vector3(1.86,.006,.012),POST,axes)
	for sign_side: float in [-1.,1.]:
		var side := ORIGIN+ALONG*sign_side*.934
		var last := Vector3.ZERO
		for q: Vector2 in [Vector2(-.37,.157),Vector2(.40,.471),Vector2(1.27,.471)]:
			var base := side+UPHILL*q.x+Vector3.UP*q.y
			var cap := base+Vector3.UP*.79
			piece(base+Vector3.UP*.39,Vector3(.044,.81,.044),GREEN,axes)
			piece(base+Vector3.UP*.028,Vector3(.088,.06,.088),ZINC,axes)
			if last!=Vector3.ZERO:
				span(last,cap,.047,.047,GREEN)
			last = cap


func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint==WOOD or tint==POST:
		return joinery(tint)
	if tint=="stone":
		return masonry
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint=="fbe3ac":
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.65
	return mat

static func by_seat(eye: Vector3) -> bool:
	var d := eye-SEAT
	return absf(d.y-1.56)<.28 and absf(d.dot(SIDE))<1.08 and d.dot(FACE)>.39 and d.dot(FACE)<1.46

func blocked(at: Vector2) -> bool:
	var seat_offset := Vector3(at.x,0,at.y)-SEAT
	if absf(seat_offset.dot(SIDE))<.896 and absf(seat_offset.dot(FACE))<.478:
		return true
	var delta := Vector3(at.x,0,at.y)-ORIGIN
	if absf(absf(delta.dot(ALONG))-.934)<.22 and delta.dot(UPHILL)>-.55 and delta.dot(UPHILL)<1.47:
		return true
	if absf(at.x-103.37)<.47 and absf(at.y-24.29)<.78:
		return true
	if at.x>103.41 and at.x<108.95 and at.y>22.06 and at.y<26.53:
		return true
	for trunk: Vector2 in TRUNKS:
		if at.distance_squared_to(trunk)<.34:
			return true
	for tree: Array in TREES:
		if at.distance_squared_to(Vector2(tree[1],tree[3]))<(.41 if tree[0]=="kusu" else .185):
			return true
	for path in bounds:
		for i in range(1,path.size()):
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i]))<.1024:
				return true
	return false

func build(wood: Texture2D,stone: Material,height_at: Callable,cement: Texture2D) -> void:
	timber = wood
	masonry = stone
	load_type()
	edge(TRACK,false,height_at)
	edge(BANK.slice(0,5),true,height_at,cement)
	mounds(height_at)
	lawn_steps()
	# 차도 쪽 난간은 StationWalks.gd 의 station_side() 가 보도와 함께 세운다.
	var bench := preload("res://world/railway/TrainSeat.gd").new()
	add_child(bench)
	bench.build()
	bench.transform = Transform3D(Basis(SIDE,Vector3.UP,FACE),SEAT)
	for i in 3:
		piece(SEAT+SIDE*((i-1)*.58)-Vector3.UP*.145,Vector3(.574,.29,.732),"928d82",bench.basis)
	flower_bank(height_at)
	exit_steps()
	kiosk()
	finish_parts()
	finish_tubes(tubes,12)

# 흙길의 잦은 굽이에만 수국을 모아 두고 열차 쪽은 군데군데 비워 둔다.
func flower_bank(height_at: Callable) -> void:
	var bloom := preload("res://world/buildings/Border.gd").new().build(true,false)
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	var patches := [[],[]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 674
	for pair: Array in [[Vector2(129.7,-4.8),Vector2(133.6,-7.36)],
			[Vector2(137.6,-1.54),Vector2(143.1,-6.61)],
			[Vector2(142.14,-14.2),Vector2(144.82,-16.19)],
			[Vector2(150.78,-10.12),Vector2(152.44,-12.98)],
			[Vector2(155.41,-20.87),Vector2(160.22,-23.83)],
			[Vector2(164.17,-25.91),Vector2(165.44,-27.6)],
			[Vector2(146.48,-2.54),Vector2(151.62,-7.18)],
			[Vector2(151.81,-7.13),Vector2(153.28,-8.54)],
			[Vector2(155.64,-10.64),Vector2(156.72,-11.96)],
			[Vector2(170.18,-29.84),Vector2(172.71,-31.5)]]:
		var start: Vector2 = pair[0]
		var end: Vector2 = pair[1]
		var count := ceili(start.distance_to(end)/.48)
		for j in count:
			var xy := start.lerp(end,float(j)/count)+Vector2.from_angle(j*2.4)*.18
			var h: float = height_at.call(xy)
			if not is_finite(h) or h<3.12:
				continue
			# 정류장 둘레 사진(N355·N368)에는 꽃이 없다.
			var k := 1 if rng.randf()<.38 or xy.x>150. else 0
			if xy.x>146. and xy.y> -12.:
				continue
			var axes := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.03,1.63))
			patches[k].append(Transform3D(axes,Vector3(xy.x,h-.055,xy.y)))
	for k in 2:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = bloom if k==0 else grass
		batch.instance_count = patches[k].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,patches[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.visibility_range_end = 54.
		add_child(node)

# 돌담과 갓돌은 굽이마다 앞뒤 토막이 같은 수직 단면을 공유한다.
# 비탈에 맞춰 상자 전체를 회전하면 경사가 달라지는 곳에서 틈이 벌어진다.
func bank_mesh(path: PackedVector3Array,cement: Texture2D) -> void:
	var rock := masonry.duplicate() as ShaderMaterial
	rock.set_shader_parameter("along_path",true)
	var cap := StandardMaterial3D.new()
	cap.albedo_texture = cement
	cap.albedo_color = Color("a69e90")*1.34
	cap.uv1_triplanar = true
	cap.uv1_world_triplanar = true
	cap.uv1_scale = Vector3.ONE*.76
	cap.roughness = .93
	var mesh := ArrayMesh.new()
	for layer in 2:
		var form := PackedVector2Array([Vector2(.16,-.925),Vector2(.16,.552),Vector2(-.16,.552),Vector2(-.16,-.925)])
		if layer==1:
			form = PackedVector2Array([Vector2(.185,.552),Vector2(.185,.645),Vector2(.173,.657),
				Vector2(-.173,.657),Vector2(-.185,.645),Vector2(-.185,.552)])
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(rock if layer==0 else cap)
		var previous := PackedVector3Array()
		var length_at := 0.
		for i in path.size():
			var at := path[i]
			var before := path[maxi(i-1,0)]
			var after := path[mini(i+1,path.size()-1)]
			var left := (at-before).cross(Vector3.UP).normalized()
			var right := (after-at).cross(Vector3.UP).normalized()
			var miter := (left+right).normalized()
			miter /= maxf(.5,miter.dot(right if i<path.size()-1 else left))
			var section := PackedVector3Array()
			for p in form:
				section.append(at+miter*p.x+Vector3.UP*p.y)
			var end := length_at+(at-before).cross(Vector3.UP).length()
			if i>0:
				for j in form.size():
					var k := (j+1)%form.size()
					bank_triangle(builder,previous[j],previous[k],section[k],Vector3(length_at,length_at,end),true)
					bank_triangle(builder,previous[j],section[k],section[j],Vector3(length_at,end,end),true)
			if i==0 or i==path.size()-1:
				for j in range(1,form.size()-1):
					var k := j+1
					bank_triangle(builder,section[0],section[k if i==0 else j],section[j if i==0 else k])
			previous = section
			length_at = end
		builder.commit(mesh)
	var bank := MeshInstance3D.new()
	bank.name = "StationBankEast" if has_node("StationBank") else "StationBank"
	bank.mesh = mesh
	add_child(bank)

func bank_triangle(builder: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,distances:=Vector3.ZERO,side:=false) -> void:
	var normal := (c-a).cross(b-a).normalized()
	builder.set_normal(normal)
	var points := [a,b,c]
	for j in 3:
		builder.set_uv(Vector2(distances[j],1. if side else 0.))
		builder.add_vertex(points[j])

func edge(points: Array,wall: bool,height_at: Callable,cement: Texture2D=null) -> void:
	var first := posts.size()
	var previous := Vector3.ZERO
	var line := PackedVector2Array()
	for j in range(1,points.size()):
		var a: Vector2 = points[j-1]
		var b: Vector2 = points[j]
		var count := ceili(a.distance_to(b)/1.72)
		for i in range(0 if j==1 else 1,count+1):
			var flat := a.lerp(b,float(i)/count)
			var h: float = height_at.call(flat)
			if not is_finite(h):
				push_error("[town] 남쪽 경계 지면 누락 %s"%flat)
				continue
			var p := Vector3(flat.x,h,flat.y)
			posts.append(p)
			if not wall:
				if not line.is_empty():
					span(previous-Vector3.UP*.087,p-Vector3.UP*.087,.16,.44,"8b8577")
					for y: float in [.36,.64,.97]:
						span(previous+Vector3.UP*y,p+Vector3.UP*y,.038,.041,GREEN)
				piece(p+Vector3.UP*.52,Vector3(.067,.99,.067),GREEN)
				piece(p+Vector3.UP*.131,Vector3(.122,.13,.122),ZINC)
			previous = p
			line.append(flat)
	bounds.append(line)
	if wall:
		bank_mesh(posts.slice(first),cement)

# 창을 북쪽으로 내고, 뒤와 옆은 겹쳐 댄 판벽으로 막는다.
func kiosk() -> void:
	var p := CENTER
	piece(p+Vector3(0,-.371,1.32),Vector3(5.03,.62,3.95),"stone")
	piece(p+Vector3(0,-.032,1.32),Vector3(5.09,.064,4.01),"988e7e")
	piece(p+Vector3(0,1.36,3.05),Vector3(4.91,2.8,.14),POST)
	piece(p+Vector3(0,1.06,2.935),Vector3(4.73,2.12,.11),SHADE)
	piece(p+Vector3(0,2.71,1.5),Vector3(4.92,.14,3.14),POST)
	piece(p+Vector3(0,.82,-.04),Vector3(4.88,.14,.59),WOOD)
	piece(p+Vector3(0,.38,.12),Vector3(4.8,.76,.12),POST)
	for i in 30:
		piece(p+Vector3((i-14.5)*.16,.38,.044),Vector3(.147,.741,.041),WOOD)
	for side: float in [-1.,1.]:
		piece(p+Vector3(side*2.39,1.37,1.54),Vector3(.13,2.74,3.1),POST)
		for i in 16:
			piece(p+Vector3(side*2.463,.079+i*.17,1.54),Vector3(.034,.163,3.1),WOOD)
		for z: float in [0.,1.53,3.05]:
			piece(p+Vector3(side*2.43,1.39,z),Vector3(.148,2.82,.131),POST)
		piece(p+Vector3(side*2.49,1.57,1.45),Vector3(.062,1.27,1.84),SHADE)
		for i in 11:
			piece(p+Vector3(side*2.537,1.57,.57+i*.176),Vector3(.052,1.27,.036),WOOD)
		for y: float in [.94,1.93,2.2]:
			piece(p+Vector3(side*2.542,y,1.45),Vector3(.071,.052,1.89),POST)
		span(p+Vector3(side*2.36,1.73,-.06),p+Vector3(side*2.36,2.26,-.98),.046,.046,GREEN)
	# 뒤쪽 배달문과 들창, 빗물받이
	for i in 29:
		piece(p+Vector3((i-14)*.165,1.34,3.14),Vector3(.157,2.68,.046),WOOD)
	piece(p+Vector3(1.44,1.073,3.185),Vector3(.954,2.146,.068),POST)
	piece(p+Vector3(1.44,1.55,3.227),Vector3(.78,.92,.022),SHADE)
	piece(p+Vector3(1.78,.9,3.247),Vector3(.047,.266,.067),ZINC)
	piece(p+Vector3(-.84,1.75,3.192),Vector3(2.17,.72,.053),SHADE)
	for i in 8:
		piece(p+Vector3(-1.9+i*.302,1.75,3.24),Vector3(.044,.75,.055),POST)
	for y: float in [1.39,2.11]:
		piece(p+Vector3(-.84,y,3.24),Vector3(2.19,.052,.069),POST)
	piece(p+Vector3(0,2.701,3.374),Vector3(5.41,.118,.127),ZINC)
	tube(tubes,p+Vector3(-2.374,1.27,3.34),.048,2.8,ZINC)
	# 한쪽으로 기운 지붕과 돌출 차양.
	var tilt := Basis(Vector3.RIGHT,.11)
	piece(p+Vector3(0,2.97,1.46),Vector3(5.37,.164,3.83),GREEN,tilt)
	for i in 17:
		piece(p+Vector3((i-8)*.323,3.059,1.46),Vector3(.025,.043,3.83),SHADE,tilt)
	piece(p+Vector3(0,2.68,1.53),Vector3(4.99,.48,3.14),POST)
	piece(p+Vector3(0,2.82,-.096),Vector3(4.94,.615,.125),GREEN)
	letter("み な と 花 店",p+Vector3(0,2.84,-.164),.351,PAPER,PI,43.)
	for i in 17:
		var x := (i-8)*.302
		var tint := TRIM if i%3==0 else GREEN
		piece(p+Vector3(x,2.397,-.61),Vector3(.303,.054,1.24),tint,Basis(Vector3.RIGHT,-.221))
		piece(p+Vector3(x,2.175,-1.211),Vector3(.302,.181,.03),tint)
	for j in 3:
		piece(p+Vector3(0,.78+j*.53,2.65),Vector3(4.75,.05,.51),WOOD)
		for i in 10:
			var at := p+Vector3((i-4.5)*.441,.815+j*.53,2.62)
			tube(tubes,at+Vector3.UP*.122,.135,.244,["9b6645",TRIM,ZINC][(i+j)%3])
			tube(tubes,at+Vector3.UP*.246,.149,.038,POST)
	for x: float in [-1.79,1.79]:
		piece(p+Vector3(x,1.59,.19),Vector3(1.05,1.41,.05),SHADE)
		for i in 5:
			piece(p+Vector3(x+(i-2)*.254,1.6,.151),Vector3(.032,1.44,.048),WOOD)
		piece(p+Vector3(x,1.96,.143),Vector3(1.05,.038,.039),WOOD)
	for x: float in [-.94,.94]:
		var light := p+Vector3(x,2.16,.69)
		tube(tubes,light+Vector3.UP*.24,.008,.52,POST)
		tube(tubes,light,.151,.05,GREEN)
		tube(tubes,light-Vector3.UP*.043,.101,.046,"fbe3ac")
	for i in 8:
		bouquet(p+Vector3((i-3.5)*.476,.89,-.06),i)
	for side: float in [-1.,1.]:
		for i in 3:
			bouquet(p+Vector3(side*(1.19+.456*i),.0,-.426),i+(4 if side>0 else 7))
	for j in 3:
		var label := p+Vector3((j-1)*1.44,.98,-.284)
		piece(label+Vector3(0,-.046,.009),Vector3(.015,.127,.021),POST)
		piece(label,Vector3(.328,.151,.012),PAPER)
		letter(["季節の花","あじさい","ひまわり"][j],label+Vector3.FORWARD*.009,.063,INK,PI,9.)
	# 창 옆 선반의 작은 양철 물뿌리개
	var can := p+Vector3(-2.808,.25,1.19)
	tube(tubes,can,.164,.31,GREEN)
	tube(tubes,can+Vector3.UP*.154,.17,.022,ZINC)
	tube(tubes,can+Vector3.UP*.163,.15,.012,SHADE)
	span(can+Vector3.FORWARD*.116,can+Vector3(0,.261,-.51),.048,.048,GREEN)
	tube(tubes,can+Vector3(0,.263,-.513),.064,.065,ZINC,0.,-.99)
	for j in 12:
		var a := PI*j/12.
		var b := PI*(j+1)/12.
		span(can+Vector3(0,.147+.21*sin(a),.154*cos(a)),can+Vector3(0,.147+.21*sin(b),.154*cos(b)),.022,.022,GREEN)
	piece(can-Vector3.UP*.205,Vector3(.488,.10,1.15),WOOD)
	for z: float in [-.42,.42]:
		piece(can+Vector3(0,-.52,z),Vector3(.125,.62,.12),POST)
	piece(p+Vector3(0,.54,-.054),Vector3(1.02,.37,.045),SHADE)
	letter("季節の花束",p+Vector3(0,.54,-.082),.148,PAPER,PI,16.)

func bouquet(at: Vector3,index: int) -> void:
	var tint: String = [ZINC,GREEN,"a27452"][index%3]
	tube(tubes,at+Vector3.UP*.154,.143,.308,tint)
	tube(tubes,at+Vector3.UP*.294,.155,.042,TRIM)
	tube(tubes,at+Vector3.UP*.313,.131,.012,SHADE)
	var leaves := preload("res://world/buildings/Border.gd").new()
	leaves.rng.seed = index+182
	for j in 21:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.4*j)
		leaves.leaf(axis*.045,axis,leaves.rng.randf_range(.17,.37),leaves.rng.randf_range(.06,.21),.034,Color("56824c"))
	for j in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.094*j+index)
		if index in [1,5,6,9]:
			sunflower(leaves,axis*.13+Vector3.UP*(.53+.123*cos(index+j*2.)),j)
		else:
			leaves.flower(axis*.123+Vector3.UP*(.34+.074*sin(index+j*2.)),Color(["f4db8d","e9897b","f9e8d7","90a6d9","d998b6"][index%5]))
	var plant := MeshInstance3D.new()
	plant.position = at+Vector3.UP*.3
	if at.y<CENTER.y+.1:
		# 아래 진열대 꽃은 창턱보다 낮게 잘라 잎과 꽃잎이 선반을 뚫지 않게 한다.
		plant.scale = Vector3(.83,.605,.83)
	plant.mesh = leaves.mesh_from_faces(.01,.013,.39)
	plant.visibility_range_end = 33.
	add_child(plant)

func sunflower(mesh: HareBorder,tip: Vector3,index: int) -> void:
	var leaf := Color("64732d")
	var stem := Vector3.RIGHT*.007
	mesh.face(-stem,stem,tip+stem,leaf,leaf)
	mesh.face(-stem,tip+stem,tip-stem,leaf,leaf)
	var frame := Basis(Vector3.UP,(index-1)*.48)*Basis(Vector3.RIGHT,.32)
	var core := Color("623420")
	for i in 19:
		var a := frame*Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/19.)
		var b := frame*Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/19.)
		var outer := tip+(a+b)*(.062+.006*sin(i*5.))
		var left := tip+a*.085
		var right := tip+b*.085
		mesh.face(tip-frame.z*.016,tip+a*.05,tip+b*.05,core,Color("8a5017"))
		mesh.face(tip+a*.05,left,right,Color("ec8e19"),Color("ffd34a"))
		mesh.face(tip+a*.05,right,tip+b*.05,Color("ec8e19"),Color("ffb721"))
		mesh.face(left,right,outer,Color("ffd34a"),Color("ffe77c"))

## 둔덕이 땅에서 솟은 높이. 보도 쪽은 가파르고 산책로 쪽은 완만하다.
static func mound_rise(at: Vector2) -> float:
	var best := 0.
	for i in MOUNDS.size():
		var line: Array = MOUNDS[i]
		for k in range(1,line.size()):
			var a: Vector2 = line[k-1]
			var b: Vector2 = line[k]
			var way := (b-a).normalized()
			var gone := (at-a).dot(way)
			var over := maxf(-gone,gone-a.distance_to(b))
			var open_end: bool = (gone<0. and i==0 and k==1) or (gone>0. and i==1 and k==line.size()-1)
			var fade := 1.-smoothstep(0.,1.4 if open_end else .35,over)
			var meets_steps: bool = (gone>0. and i==0 and k==line.size()-1) or (gone<0. and i==1 and k==1)
			if meets_steps and over>.02:
				fade = 0.
			var d := (at-a).dot(Vector2(way.y,-way.x))
			if d*Vector2(way.y,-way.x).dot(Vector2(FACE.x,FACE.z))>0.:
				d = -absf(d)
			else:
				d = absf(d)
			best = maxf(best,fade*(smoothstep(-1.05,-.10,d) if d<0. else 1.-smoothstep(.25,2.1,d)))
	return .56*best

## 구운 보행 지도에 옛 나무 밑동만 하게 빈 자리. 지금은 둔덕의 풀밭이라 양옆 높이로 잇는다.
static func mound_ground(at: Vector2,height_at: Callable) -> float:
	var h: float = height_at.call(at)
	if is_finite(h) or absf(at.x-144.44)>.6 or absf(at.y+2.56)>.6:
		return h
	return lerpf(height_at.call(Vector2(143.75,at.y)),height_at.call(Vector2(145.15,at.y)),(at.x-143.75)/1.4)

func mounds(height_at: Callable) -> void:
	if not soil:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	const STEP := .25
	var cols := roundi(MOUND_AREA.size.x/STEP)
	var rows := roundi(MOUND_AREA.size.y/STEP)
	var spots := {}
	for i in cols+1:
		for k in rows+1:
			var at := MOUND_AREA.position+Vector2(i,k)*STEP
			var rise := mound_rise(at)
			var h := mound_ground(at,height_at)
			if is_finite(h) and not is_finite(lawn_height(at)):
				spots[Vector2i(i,k)] = Vector4(at.x,h+rise+(.012 if rise>.004 else -.03),at.y,rise)
	for i in cols:
		for k in rows:
			var keys := [Vector2i(i,k),Vector2i(i+1,k),Vector2i(i,k+1),Vector2i(i+1,k+1)]
			if keys.any(func(q: Vector2i) -> bool: return not spots.has(q)) or keys.all(func(q: Vector2i) -> bool: return (spots[q] as Vector4).w<.004):
				continue
			for n: int in [0,1,2,1,3,2]:
				var p: Vector4 = spots[keys[n]]
				tool.set_color(Color(.14198,.16364,.07593))
				tool.set_uv(Vector2(p.x,p.z)*.5)
				tool.add_vertex(Vector3(p.x,p.y,p.z))
	tool.index()
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "TurfMounds"
	node.mesh = tool.commit()
	node.material_override = soil
	add_child(node)

# N382 잔디 비탈. 기존 산책길과 벤치를 유지하고 담 사이로 다섯 단을 잇는다.
const LAWN := Vector3(147.4,3.25,-4.34)
const LAWN_AREA := Rect2(142.,-9.,8.,8.)
const LAWN_UP := Vector3(-.686,0,-.728)
const LAWN_SIDE := Vector3(.728,0,-.686)
const RISERS := [.148,.306,.451,.61,.758]
const EDGES := [-.18,.297,.802,1.28,1.785,2.95]

static func lawn_height(at: Vector2) -> float:
	var offset := Vector3(at.x,0,at.y)-LAWN
	if absf(offset.dot(LAWN_SIDE))>1.48:
		return -INF
	var depth := offset.dot(LAWN_UP)
	if depth< -1.12 or depth>3.86:
		return -INF
	if depth<EDGES[0]:
		return LAWN.y
	for i in RISERS.size():
		if depth<EDGES[i+1]:
			return LAWN.y+RISERS[i]
	return LAWN.y+RISERS[-1]

func lawn_steps() -> void:
	var axes := Basis(-LAWN_SIDE,Vector3.UP,LAWN_UP)
	for i in RISERS.size():
		var pos: Vector3 = LAWN+LAWN_UP*((EDGES[i]+EDGES[i+1])*.5)
		var h: float = RISERS[i]
		piece(pos+Vector3.UP*(h-.33),Vector3(3.25,.66,EDGES[i+1]-EDGES[i]),"aca899",axes)
		piece(LAWN+LAWN_UP*(EDGES[i]+.034)+Vector3.UP*(h-.016),Vector3(3.24,.036,.072),"dad4c4",axes)
	for sign_side: float in [-1.,1.]:
		var end := LAWN+LAWN_SIDE*sign_side*1.676
		span(end-LAWN_UP*.27,end+LAWN_UP*2.24+Vector3.UP*.77,.211,.54,"aaa89d")
		span(end+LAWN_UP*2.24+Vector3.UP*.77,end+LAWN_UP*2.94+Vector3.UP*.77,.211,.54,"aaa89d")
		bounds.append(PackedVector2Array([Vector2(end.x,end.z),Vector2(end.x,end.z)+Vector2(LAWN_UP.x,LAWN_UP.z)*2.94]))

# 보도와 동일한 중심선을 따라 발 높이를 판석 윗면에 맞춘다.
func paving_height(at: Vector2,ground: float) -> float:
	for i in range(1,paving.size()):
		var a := paving[i-1]
		var b := paving[i]
		var d := Vector2(b.x-a.x,b.z-a.z)
		var p := at-Vector2(a.x,a.z)
		var t := p.dot(d)/d.length_squared()
		if t>=0. and t<=1. and (p-d*t).length_squared()<2.4:
			return lerpf(a.y,b.y,t)
	return ground
