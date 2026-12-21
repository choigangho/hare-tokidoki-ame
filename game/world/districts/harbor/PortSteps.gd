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

func build(concrete: Texture2D) -> Array:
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
	var rail := []
	for p: Vector2 in [Vector2(.32,.501),Vector2(1.14,1.052),Vector2(1.96,1.605),Vector2(2.61,1.605)]:
		var foot := transform*Vector3(p.x,p.y,.466)
		rail.append([foot.x,-foot.z,foot.y])
	piece(Vector3(2.364,1.52,.466),Vector3(.802,.17,.146),STONE)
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
