extends MeshInstance3D
## N344~N359 철망 발치의 마른 풀. 겨울 사진처럼 불그스레한 짚빛 포기가 철망 안팎에 엉킨다.
const STRAW := ["b48d55","9c7040","c8a86f","8a6038","a39a5c","7c7f46"]
var tool := SurfaceTool.new()
var dice := RandomNumberGenerator.new()
var count := 0

func blade(foot: Vector3,lean: Vector3,high: float,wide: float,color: Color) -> void:
	var side := Vector3(lean.z,0,-lean.x).normalized()*wide
	var facing := lean.normalized().slerp(Vector3.UP,.5)
	for k in 4:
		var t := k/3.
		var at := foot+Vector3.UP*high*(t-.22*t*t)+lean*t*t
		for s: float in [-.5,.5]:
			tool.set_color(color.lerp(color.lightened(.18),t))
			tool.set_normal(facing)
			tool.add_vertex(at+side*s*(1.-.88*t))
		if k:
			for n: int in [-2,-1,0,0,-1,1]:
				tool.add_index(count+n)
		count += 2

## line 은 [x, 철망의 z, 바닥 높이] 목록. 이 노드의 부모 기준이다.
func build(line: PackedVector3Array) -> void:
	name = "DryVerge"
	dice.seed = 357
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in line:
		for clump in 2:
			if dice.randf()<.22:
				continue
			var heart := Vector3(p.x+dice.randf_range(-.14,.14),p.y-.02,p.z+dice.randf_range(-.16,.62))
			var tall := dice.randf_range(.20,.46)*(1.25 if heart.z>p.z+.1 else .72)
			var tone := Color(STRAW[dice.randi()%STRAW.size()])
			for i in 15:
				var turn := dice.randf()*TAU
				var out := Vector3(cos(turn),0,sin(turn))
				var high := tall*dice.randf_range(.55,1.15)
				blade(heart+out*dice.randf_range(0.,.07),out*high*dice.randf_range(.25,.95),high,dice.randf_range(.006,.011),
						tone.lerp(Color(STRAW[dice.randi()%STRAW.size()]),.35*dice.randf()))
	mesh = tool.commit()
	var straw := StandardMaterial3D.new()
	straw.vertex_color_use_as_albedo = true
	straw.vertex_color_is_srgb = true
	straw.cull_mode = BaseMaterial3D.CULL_DISABLED
	straw.roughness = .9
	material_override = straw
