extends HareStructure
## 아침 시장으로 가는 풀밭. 낡은 나룻배 안에 흙을 채우고 원추리를 심었다.
const BED := Transform3D(Basis(Vector3.UP,.35),Vector3(218.45,2.53,10.35))
# 선미에서 뱃머리까지 길이, 반폭, 뱃전 높이.
const ROWS := [Vector3(-1.91,.478,.59),Vector3(-1.21,.625,.546),Vector3(-.34,.684,.524),
	Vector3(.49,.653,.541),Vector3(1.19,.52,.588),Vector3(1.74,.268,.682),Vector3(2.09,.032,.77)]
const OAK := "87583a"
const RIM := "e2d9be"
const BLUE := "387588"
const UNDER := "934538"
const SOIL := "513d32"
const BOARD := "87a49b"

static func blocked(at: Vector2) -> bool:
	var p := BED.affine_inverse()*Vector3(at.x,0,at.y)
	if p.x<ROWS[0].x-.23 or p.x>ROWS[-1].x+.23:
		return false
	for i in range(1,ROWS.size()):
		var a: Vector3 = ROWS[i-1]
		var b: Vector3 = ROWS[i]
		if p.x<=b.x or i==ROWS.size()-1:
			var f := clampf((p.x-a.x)/(b.x-a.x),0.,1.)
			return absf(p.z)<lerpf(a.y,b.y,f)+.2
	return false

func plank(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: String) -> void:
	mesh.set_color(Color(tint).srgb_to_linear())
	mesh.set_normal((b-a).cross(c-a).normalized())
	for v: Vector3 in [a,c,b,a,d,c]:
		mesh.add_vertex(v)

func build() -> void:
	transform = BED
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for row: Vector3 in ROWS:
		var x := row.x
		var w := row.y
		var h := row.z
		var cross_section := PackedVector3Array()
		for sign_z: float in [-1.,1.]:
			var z := sign_z*w
			cross_section.append_array([Vector3(x*.88,.086,z*.62),Vector3(x*.937,.294,z*.867),
				Vector3(x*.97,h-.131,z*.973),Vector3(x,h,z),Vector3(x,h,z*.917),Vector3(x*.964,.451,z*.875)])
		if not prev.is_empty():
			for start: int in [0,6]:
				for j in 5:
					var k := start+j
					plank(shell,prev[k],cross_section[k],cross_section[k+1],prev[k+1],[UNDER,RIM,BLUE,OAK,BOARD][j])
				span(prev[start+3],cross_section[start+3],.057,.041,OAK)
				span(prev[start+1],cross_section[start+1],.024,.028,BLUE)
			plank(shell,prev[0],cross_section[0],cross_section[6],prev[6],UNDER)
			plank(shell,prev[5],prev[11],cross_section[11],cross_section[5],SOIL)
		if row==ROWS[0] or row==ROWS[-1]:
			for j in 5:
				plank(shell,cross_section[j],cross_section[j+6],cross_section[j+7],cross_section[j+1],[UNDER,RIM,BLUE,OAK,BOARD][j])
			span(cross_section[3],cross_section[9],.057,.041,OAK)
		prev = cross_section
	var hull := MeshInstance3D.new()
	hull.mesh = shell.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = paint
	add_child(hull)
	# 용골 받침은 기울어진 땅 아래까지 묻는다.
	for x: float in [-1.19,.91]:
		piece(Vector3(x,-.008,0),Vector3(.23,.244,1.23),"726659")
	piece(Vector3(0,.083,0),Vector3(3.34,.061,.19),OAK)
	var leaves := HareBorder.new()
	leaves.rng.seed = 129
	# 뱃머리로 갈수록 좁아지는 흙 안쪽에만 잎의 뿌리를 놓는다.
	for i in range(1,ROWS.size()):
		var a: Vector3 = ROWS[i-1]
		var b: Vector3 = ROWS[i]
		for j in 12:
			var row := a.lerp(b,leaves.rng.randf())
			var z := row.y*leaves.rng.randf_range(-.72,.72)
			var root := Vector3(row.x*.964,.442,z)
			var tint := Color("43682e").lerp(Color("acb457"),leaves.rng.randf())
			for k in 13:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+i)
				leaves.leaf(root,axis,leaves.rng.randf_range(.14,.32),leaves.rng.randf_range(.1,.27),.035,tint)
	var foliage := MeshInstance3D.new()
	foliage.mesh = leaves.mesh_from_faces(.45,.022,.34)
	add_child(foliage)
	var roots := []
	for i in 12:
		var x := -1.53+i*.277
		roots.append(Vector3(x,.49,.235*cos(i*2.57)))
	add_child(preload("res://world/nature/Daylily.gd").new().bank([],roots))
	finish_parts()
	for part: GeometryInstance3D in get_children():
		part.visibility_range_end = 54.
		part.visibility_range_end_margin = 5.
