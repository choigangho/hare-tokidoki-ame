extends "res://world/buildings/Structure.gd"
## B2284. 도로에서 첫 단의 옆으로 들어가 열두 단을 올라가는 목조집.
const BASE := Vector3(94.459,29.6,-72.585)
const AXIS := Vector3(-.104528,0,-.994522)
const OUT := Vector3(.994522,0,-.104528)
const COUNT := 12
const RISE := 1.344/COUNT
const RUN := .191
const LENGTH := COUNT*RUN
const METAL := "525852"
const STONE := "817869"
# 차도 옆 옹벽 사이에 비어 있던 부분. 덮개와 보행면은 같은 경사를 쓴다.
const COVER := Vector3(101.48,29.805-preload("res://world/districts/hillside/F6Section.gd").DROP,-72.10)
const EDGE := Vector3(.963,.074,-.270)
const SIDE := Vector3(.270,0,.963)
var cement: Texture2D
var tread := ShaderMaterial.new()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted":["525852","babdc0","343234","465056"],
	"painted_wood":["302927","403637"],
	"wood":["342e2c"],
	"cement":["938e80"],
	"pane":["9fa9ac"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="lamp":
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("ffdfa0")
		glass.emission_enabled = true
		glass.emission = Color("ffb653")
		glass.emission_energy_multiplier = 2.6
		return glass
	if tint=="tread":
		return tread
	if tint in ["904c42","86443b","99534a","65382f","4a4645"]:
		var old := ShaderMaterial.new()
		old.shader = preload("res://shaders/Patina.gdshader")
		old.set_shader_parameter("grain",cement)
		old.set_shader_parameter("noise_tex",cement)
		old.set_shader_parameter("surface_type",4 if tint=="4a4645" else 2)
		old.set_shader_parameter("paint",Color(tint))
		return old
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE and cement:
		mat.albedo_texture = cement
		mat.albedo_color *= Color(1.24,1.24,1.24)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

static func floor_at(at: Vector2) -> float:
	if at.x>100.:
		var q := Vector3(at.x,COVER.y,at.y)-COVER
		var dx := q.dot(EDGE)
		if absf(dx)<1.055 and absf(q.dot(SIDE))<.497:
			return COVER.y+dx*EDGE.y
		return -INF
	var d := Vector3(at.x,0,at.y)-BASE
	var x := d.dot(AXIS)
	var z := d.dot(OUT)
	if (x>=-.6 and x<0. and absf(z)<1.) or (x>=0. and x<=.36 and z>=.45 and z<=1.02):
		return BASE.y
	if x>=0. and x<LENGTH and z>=-.308 and z<.45:
		return BASE.y+RISE*clampi(floori(x/RUN)+1,1,COUNT)
	if x>=LENGTH and x<=2.88 and z>=-.89 and z<.46:
		return BASE.y+COUNT*RISE
	return -INF

func build(concrete: Texture2D,rock: Texture2D) -> PackedVector3Array:
	tread.shader = preload("res://shaders/ForkTread.gdshader")
	tread.set_shader_parameter("rock",rock)
	tread.set_shader_parameter("cement",concrete)
	cement = concrete
	transform = Transform3D(Basis(AXIS,Vector3.UP,OUT),BASE)
	var axes := basis.inverse()*Basis(EDGE,Vector3.UP,SIDE)
	piece(to_local(COVER-Vector3.UP*.47),Vector3(2.18,.898,1.07),STONE,axes)
	for i in range(-2,3):
		piece(to_local(COVER+EDGE*(i*.426)-Vector3.UP*.054),Vector3(.421,.108,1.016),STONE,axes)
		for side: float in [-.26,-.17]:
			piece(to_local(COVER+EDGE*(i*.426)+SIDE*side),Vector3(.118,.005,.023),METAL,axes)
	piece(Vector3(.06,-.254,.725),Vector3(.68,.508,.576),STONE)
	piece(Vector3(-.3,-.262,0),Vector3(.60,.518,1.7),STONE)
	for i in COUNT:
		var y := (i+1)*RISE
		piece(Vector3((i+.5)*RUN,y-.96,.083),Vector3(.913,1.92,RUN+.001),"tread",Basis(Vector3.UP,-PI*.5))
	piece(Vector3(2.157,.339,-.499),Vector3(.272,2.01,.439),STONE)
	piece(Vector3(2.586,.339,-.491),Vector3(.588,2.01,1.92),STONE)
	# 바깥쪽 옹벽 윗선과 난간이 같은 경사를 따른다.
	var edge := Basis(Vector3(1,RISE/RUN,0),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.10,-.154,.535),Vector3(1.74,2.358,.142),STONE,edge)
	piece(Vector3(2.43,.354,.535),Vector3(.80,1.96,.142),STONE)
	# 도로 쪽으로 퍼지는 기초는 길 가장자리 경사에 맞춰 흙비탈을 덮는다.
	var toe := Basis(Vector3(1,.215,.168),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.23,-.158,.566),Vector3(1.72,.802,.38),STONE,toe)
	var rail := PackedVector3Array()
	var pipes := {}
	var last := Vector3.ZERO
	for i in [0,3,6,9,11]:
		var base := Vector3(.052+i*RUN,(i+1)*RISE,.286)
		rail.append(transform*base)
		tube(pipes,base+Vector3.UP*.303,.012,.613,"343234")
		tube(pipes,base+Vector3.UP*.016,.041,.032,"4a4645")
		if not last.is_zero_approx():
			var delta := base-last
			for side: float in [0.,.284]:
				if side>0. and i==3:
					continue
				tube(pipes,(base+last)*.5+Vector3(0,.61,side),.014,delta.length()+.012,"babdc0" if side>0. else "343234",-delta.angle_to(Vector3.UP))
		last = base
	# 벽이 시작되는 지점부터 보조 손잡이를 고정한다.
	for x: float in [.58,1.12,1.93]:
		span(Vector3(x,.75+x*RISE/RUN,.57),Vector3(x,.75+x*RISE/RUN,.68),.024,.024,"4a4645")
	# 계단참 안쪽의 접이식 손수레. 가운데 보행선과 문 앞을 비운다.
	for side: float in [-1.,1.]:
		var z := -.478+side*.193
		tube(pipes,Vector3(2.369,1.504,z),.155,.051,"363636",0.,PI*.5)
		tube(pipes,Vector3(2.369,1.504,z),.104,.056,"858687",0.,PI*.5)
		tube(pipes,Vector3(2.369,1.504,z),.041,.068,"414748",0.,PI*.5)
		span(Vector3(2.369,1.504,z),Vector3(1.967,2.42,z),.027,.027,"babdc0")
		span(Vector3(2.287,1.364,z),Vector3(2.17,2.17,z),.024,.024,"90969a")
		span(Vector3(1.967,2.42,z),Vector3(1.815,2.49,z),.027,.027,"babdc0")
	tube(pipes,Vector3(1.815,2.49,-.478),.018,.412,"babdc0",0.,PI*.5)
	piece(Vector3(2.028,1.882,-.478),Vector3(.266,.556,.357),"324870",Basis(Vector3.BACK,.19))
	piece(Vector3(1.97,2.152,-.478),Vector3(.296,.06,.373),"233553",Basis(Vector3.BACK,.19))
	# 처마 밑 등과 세로 살, 문 옆으로 내려오는 전선관.
	var hook := Vector3(2.41,3.73,-.04)
	tube(pipes,hook-Vector3.UP*.166,.009,.34,"423936")
	var lamp := hook-Vector3.UP*.466
	tube(pipes,lamp,.091,.26,"lamp")
	for side: float in [-1.,1.]:
		tube(pipes,lamp+Vector3.UP*.139*side,.115,.025,"493935")
	for i in 8:
		tube(pipes,lamp+Vector3.RIGHT.rotated(Vector3.UP,i*PI*.25)*.094,.005,.268,"533d32")
	var glow := OmniLight3D.new()
	glow.position = lamp-Vector3.UP*.18
	glow.light_color = Color("ffb862")
	glow.light_energy = 1.12
	glow.omni_range = 1.85
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 12.
	add_child(glow)
	for i in 2:
		var last_wire := hook+Vector3(.11,0.,-.06*i)
		for j in range(1,17):
			var t := j/16.
			var wire := hook+Vector3(.11+.45*t,-.18*sin(t*PI),-.06*i-1.32*t)
			span(last_wire,wire,.012,.012,"322e29")
			last_wire = wire
	finish_tubes(pipes)
	piece(Vector3(2.364,1.52,.544),Vector3(.802,.17,.146),STONE)
	# N288 계단 옆에 바짝 붙은 덧칸. 아래는 거친 기초, 위는 겹쳐 댄 붉은 판재.
	piece(Vector3(1.821,.489,1.011),Vector3(2.575,2.14,.771),STONE)
	piece(Vector3(1.81,1.533,.621),Vector3(2.60,.058,.094),"938e80")
	piece(Vector3(1.146,2.99,1.052),Vector3(1.738,2.86,.796),"65382f")
	# 판벽이 끝난 뒤 현관까지는 어두운 문설주와 세로 살이 이어진다.
	piece(Vector3(2.555,2.94,1.052),Vector3(1.092,2.89,.86),"302927")
	for i in 16:
		piece(Vector3(2.042+i*.068,2.92,.58),Vector3(.039,2.81,.073),"403637")
	piece(Vector3(2.002,2.954,.572),Vector3(.062,2.82,.093),"55382e")
	for i in 17:
		var y := 1.638+i*.16
		var tint: String = ["904c42","86443b","99534a","904c42","86443b"][i%5]
		piece(Vector3(1.146,y,.627),Vector3(1.738,.169,.043),tint,Basis(Vector3.RIGHT,.12))
		piece(Vector3(.259,y,1.043),Vector3(.041,.169,.838),tint,Basis(Vector3.BACK,-.12))
		for x: float in [.68,1.33,1.96]:
			piece(Vector3(x,y-.039,.594),Vector3(.011,.011,.009),METAL)
	piece(Vector3(.239,2.932,.597),Vector3(.069,2.76,.068),"65382f")
	piece(Vector3(1.82,4.418,1.011),Vector3(2.86,.095,1.31),METAL,Basis(Vector3.RIGHT,-.132))
	piece(Vector3(1.82,4.319,.358),Vector3(2.86,.144,.068),"65382f")
	piece(Vector3(1.123,2.69,.566),Vector3(1.314,.994,.084),"342e2c")
	piece(Vector3(1.123,2.69,.518),Vector3(1.24,.903,.016),"9fa9ac")
	for x: float in [.517,1.123,1.729]:
		piece(Vector3(x,2.68,.491),Vector3(.026,.927,.032),"babdc0")
	for h: float in [2.23,2.98,3.15]:
		piece(Vector3(1.123,h,.494),Vector3(1.24,.035,.031),"babdc0")
	for i in 11:
		piece(Vector3(.542+i*.116,2.409,.438),Vector3(.014,.351,.019),"b5b2a4")
	for h: float in [2.24,2.58]:
		piece(Vector3(1.123,h,.442),Vector3(1.325,.024,.066),"babdc0")
		for x: float in [.49,1.756]:
			piece(Vector3(x,h,.484),Vector3(.023,.024,.123),"babdc0")
	for h: float in [1.794,2.65]:
		piece(Vector3(3.016,h,.145),Vector3(.088,.071,.081),METAL)
	piece(Vector3(3.009,2.177,.145),Vector3(.04,.994,.038),METAL)
	piece(Vector3(2.986,2.485,.145),Vector3(.127,.249,.193),"7b827c")
	piece(Vector3(2.914,2.529,.145),Vector3(.017,.074,.127),METAL)
	# 미닫이문 위의 얕은 차양과 받침쇠.
	piece(Vector3(2.65,3.814,-.725),Vector3(.911,.064,1.942),METAL,Basis(Vector3.BACK,.125))
	piece(Vector3(2.209,3.751,-.725),Vector3(.061,.107,1.958),"76695a")
	for z: float in [-1.51,.06]:
		span(Vector3(3.057,3.402,z),Vector3(2.316,3.741,z),.036,.044,METAL)
	piece(Vector3(2.971,3.62,-.725),Vector3(.133,.088,.352),"e5d9bc")
	# N291에서 보이는 목조집 측면. 축대를 따라 창과 철책이 이어진다.
	piece(Vector3(1.46,.36,2.22),Vector3(1.74,2.36,1.69),STONE)
	piece(Vector3(1.54,2.99,2.22),Vector3(1.66,2.86,1.68),"65382f")
	for j in 17:
		piece(Vector3(.694,1.638+j*.16,2.24),Vector3(.039,.169,1.65),"904c42" if j%2 else "86443b",Basis(Vector3.BACK,-.12))
	piece(Vector3(.666,2.71,2.31),Vector3(.085,1.43,1.10),"465056")
	for i in 9:
		piece(Vector3(.6,2.71,1.81+i*.125),Vector3(.042,1.49,.029),"babdc0")
	for h: float in [1.99,3.42]:
		piece(Vector3(.597,h,2.31),Vector3(.061,.053,1.14),"babdc0")
	piece(Vector3(.41,3.52,2.31),Vector3(.62,.067,1.33),"938e80",Basis(Vector3.BACK,.21))
	for j in 12:
		piece(Vector3(.48,1.91,1.52+j*.135),Vector3(.026,.73,.024),"86443b")
	piece(Vector3(.48,2.275,2.26),Vector3(.041,.038,1.56),"86443b")
	finish_parts()
	return rail
