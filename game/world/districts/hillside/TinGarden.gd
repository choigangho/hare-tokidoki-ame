extends "res://world/buildings/Structure.gd"
## B1948. 계단 쪽 화단은 좁아지는 비탈을 따라가고 창 아래 배수 통로는 비워 둔다.
const CENTER := Vector3(84.91,0,-200.08)
const AXIS := Vector3(1.71,0,-1.61)
const RIM := "99917e"
const PIPE := "757875"
const SOIL := "554434"
const CLIP := "434c4b"
var stone: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if stone and tint in [RIM,"797367"]:
		mat.albedo_texture = stone
		mat.albedo_color *= Color(1.31,1.31,1.31)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func build(concrete: Texture2D) -> void:
	stone = concrete
	position = Vector3(86.05,0,-199.27)
	var axis := Vector3(5.64,0,8.66).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var blooms := preload("res://world/buildings/Border.gd").new().build(true,false)
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	# 위쪽 길이 낮은 통로 위로 튀어나와 있는 부분을 받친다.
	piece(Vector3(.775,73.71,1.074),Vector3(.89,1.866,.283),"797367")
	# 디딤돌 옆 경계석은 좁아지는 흙띠와 같은 방향으로 꺾는다.
	var rim := PackedVector3Array([Vector3(1.17,74.569,1.449),Vector3(1.87,74.385,1.655),
		Vector3(2.74,73.974,1.517),Vector3(3.56,73.654,1.386),Vector3(4.2,73.351,1.196),
		Vector3(4.67,73.176,1.078)])
	for j in range(1,rim.size()):
		var a := rim[j-1]
		var b := rim[j]
		var run := b-a
		var side := run.cross(Vector3.UP).normalized()
		piece((a+b)*.5-Vector3.UP*.42,Vector3(.156,.827,run.length()+.018),"797367",Basis(side,Vector3.UP,-run.normalized()))
		span(a,b,.163,.057,RIM)
	for row: Vector4 in [Vector4(1.2,1.91,1.475,74.46),Vector4(1.91,2.62,1.529,74.113),
			Vector4(2.62,3.28,1.449,73.833),Vector4(3.28,3.9,1.302,73.588)]:
		var width := row.y-row.x
		var depth := row.z-.942
		var top := row.w
		var mid := Vector3((row.x+row.y)*.5,top,(row.z+.942)*.5)
		var h := top-72.59
		piece(mid-Vector3.UP*(h+.07)*.5,Vector3(width,h-.07,depth),"797367")
		piece(mid-Vector3.UP*.048,Vector3(width-.006,.096,depth+.027),RIM)
		piece(mid+Vector3.UP*.001,Vector3(width-.105,.01,depth-.108),SOIL)
		for i in range(3):
			var plant := MeshInstance3D.new()
			var flower := i==1 and row.x<3.28
			plant.mesh = blooms if flower else grass
			plant.position = mid+Vector3((i-1)*width*.32,-.004,.03*cos(i+top))
			plant.scale = Vector3.ONE*((.63+.14*cos(row.x*4.)) if flower else .68)
			plant.rotation.y = top*7.+i
			plant.visibility_range_end = 45.
			add_child(plant)
	# 외벽의 짧은 환기구 아래와 문 위 차양을 피해 선홈통을 내린다.
	var pipe := Vector3(3.28,75.83,.085)
	piece(pipe,Vector3(.082,5.98,.082),PIPE)
	piece(Vector3(3.28,78.83,.052),Vector3(.185,.147,.182),CLIP)
	for h: float in [73.13,74.76,76.52,78.51]:
		piece(Vector3(3.28,h,.073),Vector3(.123,.046,.159),CLIP)
	span(Vector3(3.28,72.93,.081),Vector3(3.28,72.856,.221),.083,.083,PIPE)
	for i in range(5):
		piece(Vector3(2.633,75.62+.038*i,.142),Vector3(.174,.013,.021),CLIP)
	piece(Vector3(5.914,74.975,.272),Vector3(.301,.144,.085),CLIP)
	piece(Vector3(5.914,74.901,.272),Vector3(.478,.07,.112),CLIP)
	piece(Vector3(5.914,74.86,.272),Vector3(.422,.029,.092),"f0e1b4")
	shed()
	finish_parts()

# B1945. 위쪽 굽이의 계단을 피해 처마를 줄이고 비탈 아래까지 기단을 내린다.
func shed() -> void:
	var frame := HareStructure.new()
	add_child(frame)
	var along := AXIS.normalized()
	frame.global_transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),CENTER)
	var wood := "654f3f"
	frame.piece(Vector3(0,73.85,0),Vector3(1.87,3.14,1.47),"797367")
	frame.piece(Vector3(0,75.43,0),Vector3(1.92,.112,1.52),RIM)
	frame.piece(Vector3(0,76.38,0),Vector3(1.81,1.82,1.41),"423b33")
	for side: float in [-1.,1.]:
		for i in range(10):
			var z := .63-i*.14
			var h := 1.905-z*.16
			frame.piece(Vector3(.915*side,75.48+h*.5,z),Vector3(.042,h,.133),wood)
		for end: float in [-1.,1.]:
			var h := 1.91-end*.113
			frame.piece(Vector3(.89*side,75.48+h*.5,.693*end),Vector3(.104,h,.101),CLIP)
		frame.piece(Vector3(.414*side,76.32,.735+.023*side),Vector3(.824,1.65,.045),wood)
		for i in range(9):
			frame.piece(Vector3(.414*side+(i-4)*.089,76.32,.77+.023*side),Vector3(.047,1.61,.036),"856854")
		frame.piece(Vector3(.1*side,76.29,.801+.023*side),Vector3(.037,.19,.033),CLIP)
		frame.piece(Vector3(0,77.32-side*.11,.688*side),Vector3(1.942,.139,.1),CLIP)
	var tilt := Basis(Vector3.RIGHT,.16)
	frame.piece(Vector3(0,77.42,0),Vector3(2.14,.085,1.86),"546764",tilt)
	for i in range(9):
		frame.piece(Vector3((i-4)*.246,77.47,0),Vector3(.023,.033,1.86),"73827c",tilt)
	# 아래쪽 문턱과 기단 사이의 발판
	for i in range(4):
		var top := 75.31-i*.18
		frame.piece(Vector3(-.42,(top+73.6)*.5,.89+.237*i),Vector3(.94,top-73.6,.247),RIM)
	frame.finish_parts()

static func blocked(at: Vector2) -> bool:
	var offset := at-Vector2(CENTER.x,CENTER.z)
	if offset.length_squared()>5.:
		return false
	var axis := Vector2(AXIS.x,AXIS.z).normalized()
	var x := axis.dot(offset)
	var z := axis.cross(offset)
	return (absf(x)<1.17 and absf(z)<1.) or (absf(x+.42)<.69 and z>=1. and z<1.89)
