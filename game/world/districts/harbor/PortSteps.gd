extends "res://world/buildings/Structure.gd"
## B2284. 도로에서 첫 단의 옆으로 들어가 여덟 단을 올라가는 목조집.
const BASE := Vector3(93.615,29.6,-73.331)
const AXIS := Vector3(.93995,0,-.341313)
const OUT := Vector3(.341313,0,.93995)
const RISE := 1.45/8.
const RUN := .27
const METAL := "525852"
const STONE := "817869"
# 차도 옆 옹벽 사이에 비어 있던 부분. 덮개와 보행면은 같은 경사를 쓴다.
const COVER := Vector3(101.48,29.805,-72.10)
const EDGE := Vector3(.963,.074,-.270)
const SIDE := Vector3(.270,0,.963)
var cement: Texture2D

func part_material(tint: String) -> Material:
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
		mat.albedo_color *= Color(1.5,1.5,1.5)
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
	if x>=-.235 and x<=.36 and z>=.45 and z<=.95:
		return BASE.y
	if x>=-.23 and x<.27 and z>=-.24 and z<.45:
		return BASE.y+RISE
	return -INF

func build(concrete: Texture2D) -> PackedVector3Array:
	cement = concrete
	transform = Transform3D(Basis(AXIS,Vector3.UP,OUT),BASE)
	var axes := basis.inverse()*Basis(EDGE,Vector3.UP,SIDE)
	piece(to_local(COVER-Vector3.UP*.47),Vector3(2.18,.898,1.07),STONE,axes)
	for i in range(-2,3):
		piece(to_local(COVER+EDGE*(i*.426)-Vector3.UP*.054),Vector3(.421,.108,1.016),STONE,axes)
		for side: float in [-.26,-.17]:
			piece(to_local(COVER+EDGE*(i*.426)+SIDE*side),Vector3(.118,.005,.023),METAL,axes)
	piece(Vector3(.06,-.254,.725),Vector3(.68,.508,.576),STONE)
	piece(Vector3(.009,RISE-.344,0),Vector3(.52,.68,.9),STONE)
	for i in 8:
		var y := (i+1)*RISE
		for dx: float in [.046,.076]:
			piece(Vector3(i*RUN+dx,y+.002,0),Vector3(.012,.006,.768),METAL)
	# 바깥쪽 옹벽 윗선과 난간이 같은 경사를 따른다.
	var edge := Basis(Vector3(1,RISE/RUN,0),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.10,-.154,.466),Vector3(1.74,2.358,.142),STONE,edge)
	piece(Vector3(2.365,.46,.466),Vector3(.80,1.96,.142),STONE)
	# 도로 쪽으로 퍼지는 기초는 길 가장자리 경사에 맞춰 흙비탈을 덮는다.
	var toe := Basis(Vector3(1,.215,.168),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.23,-.158,.566),Vector3(1.72,.802,.38),STONE,toe)
	var rail := PackedVector3Array()
	var pipes := {}
	var last := Vector3.ZERO
	for p: Vector2 in [Vector2(.32,.501),Vector2(1.14,1.052),Vector2(1.96,1.605),Vector2(2.61,1.605)]:
		var base := Vector3(p.x,p.y,.444)
		rail.append(transform*base)
		tube(pipes,base+Vector3.UP*.417,.019,.86,"4a4645")
		tube(pipes,base+Vector3.UP*.022,.055,.044,"4a4645")
		if not last.is_zero_approx():
			var delta := base-last
			for h: float in [.56,.85]:
				tube(pipes,(base+last)*.5+Vector3.UP*h,.019,delta.length()+.024,"4a4645",-delta.angle_to(Vector3.UP))
		last = base
	# 계단참 안쪽의 접이식 손수레. 가운데 보행선과 문 앞을 비운다.
	for side: float in [-1.,1.]:
		var z := -1.07+side*.193
		tube(pipes,Vector3(2.29,1.61,z),.155,.051,"363636",0.,PI*.5)
		tube(pipes,Vector3(2.29,1.61,z),.104,.056,"858687",0.,PI*.5)
		tube(pipes,Vector3(2.29,1.61,z),.041,.068,"414748",0.,PI*.5)
		span(Vector3(2.29,1.61,z),Vector3(2.075,2.42,z),.027,.027,"babdc0")
		span(Vector3(1.91,1.47,z),Vector3(2.31,2.17,z),.024,.024,"90969a")
		span(Vector3(2.075,2.42,z),Vector3(1.94,2.49,z),.027,.027,"babdc0")
	tube(pipes,Vector3(1.94,2.49,-1.07),.018,.412,"babdc0",0.,PI*.5)
	piece(Vector3(2.106,1.882,-1.07),Vector3(.266,.556,.357),"324870",Basis(Vector3.BACK,.19))
	piece(Vector3(2.048,2.152,-1.07),Vector3(.296,.06,.373),"233553",Basis(Vector3.BACK,.19))
	finish_tubes(pipes)
	piece(Vector3(2.364,1.52,.466),Vector3(.802,.17,.146),STONE)
	# N288 계단 옆에 바짝 붙은 덧칸. 아래는 거친 기초, 위는 겹쳐 댄 붉은 판재.
	piece(Vector3(2.18,.57,1.037),Vector3(1.86,2.24,.83),STONE)
	piece(Vector3(2.18,3.09,1.052),Vector3(1.86,2.82,.796),"65382f")
	for i in 17:
		var y := 1.76+i*.16
		var tint: String = ["904c42","86443b","99534a","904c42","86443b"][i%5]
		piece(Vector3(2.18,y,.627),Vector3(1.86,.169,.043),tint,Basis(Vector3.RIGHT,.12))
		piece(Vector3(1.225,y,1.043),Vector3(.041,.169,.838),tint,Basis(Vector3.BACK,-.12))
		for x: float in [1.33,1.96,2.76]:
			piece(Vector3(x,y-.039,.594),Vector3(.011,.011,.009),METAL)
	piece(Vector3(1.209,3.048,.597),Vector3(.069,2.76,.068),"65382f")
	piece(Vector3(2.19,4.498,1.011),Vector3(2.13,.095,1.31),METAL,Basis(Vector3.RIGHT,-.132))
	piece(Vector3(2.18,4.399,.358),Vector3(2.16,.144,.068),"65382f")
	piece(Vector3(2.16,3.644,.566),Vector3(1.61,.994,.084),"342e2c")
	piece(Vector3(2.16,3.644,.518),Vector3(1.52,.903,.016),"465056")
	for i in 14:
		piece(Vector3(1.405+i*.116,3.64,.473),Vector3(.027,.966,.049),METAL)
	for h: float in [3.156,4.143]:
		piece(Vector3(2.16,h,.477),Vector3(1.629,.044,.132),METAL)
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
	finish_parts()
	return rail
