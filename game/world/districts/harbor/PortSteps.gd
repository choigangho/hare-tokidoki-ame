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
const STONE := "77756f"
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
		span(Vector3(x,.75+x*RISE/RUN,.57),Vector3(x,.75+x*RISE/RUN,1.0),.024,.024,"4a4645")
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
	finish_tubes(pipes)
	piece(Vector3(2.364,1.52,.544),Vector3(.802,.17,.146),STONE)
	# 계단 옆의 붉은 판벽 집은 west/RedHome.gd 가 짓는다.
	piece(Vector3(1.0,-.17,.67),Vector3(2.0,2.2,.16),STONE,Basis(Vector3(1,RISE/RUN,0),Vector3.UP,Vector3.BACK))
	finish_parts()
	return rail
