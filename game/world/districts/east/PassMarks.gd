class_name HarePassMarks
## 학교 밑 타일 길(N154·N136·N129·N116)의 자국과 통로 기둥. 짙은 물때는 통로의 보와 기둥, 체육관 쪽 담에 있고 줄 하나하나의 자리는 추정이다.
const Stones := preload("res://world/districts/east/StoneFace.gd")
const SOOT := Color("3a352c")
## 교사와 나란히 선 굵은 기둥. 길 쪽 면이 여덟 단 위턱의 오른쪽 끝에 닿는다(N116).
const PILLAR := Vector3(242.87,0,-170.07)
const PILLAR_TURN := .2833

static func build(parent: Node3D,village: Node3D,floor_at: Callable) -> void:
	pillar(parent,village,PILLAR,17.98,22.3)
	var marks := HareMarks.new(136)
	marks.name = "PassMarks"
	parent.add_child(marks)
	beams(marks)
	alley_wall(marks)
	marks.finish()

# 비에 젖고 그을린 잿빛 콘크리트(N111). 얼룩과 요철은 스캔에서 가져오고, 스캔이 없으면 null.
static func damp_concrete() -> ShaderMaterial:
	if not HareScans.ready(["rough_concrete_dark"]):
		return null
	var damp := HareScans.wall("rough_concrete_dark",3.4,"3f4244","5c5f62",Vector2(.08,.25))
	damp.set_shader_parameter("relief",.45)
	damp.set_shader_parameter("stain",.1)
	return damp

# 길가의 굵은 기둥(N116). 귀가 둥글고 밑동에 시멘트를 두툼하게 덧발랐다.
static func pillar(parent: Node3D,village: Node3D,at: Vector3,low: float,high: float) -> void:
	const HALF := Vector2(.44,.60)
	const ROUND := .17
	var turn := Basis(Vector3.UP,PILLAR_TURN)
	var blots := FastNoiseLite.new()
	blots.seed = 116
	blots.frequency = .9
	blots.fractal_octaves = 4
	var ring := []
	for k in 4:
		var hub: Vector2 = Vector2(HALF.x-ROUND,HALF.y-ROUND)*[Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)][k]
		for i in 6:
			ring.append([hub,Vector2.from_angle((k+i/5.)*PI*.5)])
	# 긴 면은 잘게 나눠 물때가 번질 자리를 만든다.
	var line := []
	for i in ring.size():
		var a: Array = ring[i]
		var c: Array = ring[(i+1)%ring.size()]
		var from: Vector2 = a[0]+a[1]*ROUND
		var to: Vector2 = c[0]+c[1]*ROUND
		var n := maxi(1,ceili(from.distance_to(to)/.14))
		for j in n:
			line.append([from.lerp(to,float(j)/n),(a[1] as Vector2).lerp(c[1],float(j)/n).normalized()])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili((high-low)/.14)
	var grid := []
	for r in count+1:
		var y := lerpf(low-.10,high,float(r)/count)
		var row := []
		for i in line.size():
			var p: Vector2 = line[i][0]
			var out: Vector2 = line[i][1]
			var skirt := .30+.12*blots.get_noise_2d(i*.35,7.)
			var flare := .11*pow(clampf(1.-(y-low)/skirt,0.,1.),1.6)
			p += out*(flare+.004*blots.get_noise_3d(p.x*4.,y*4.,p.y*4.))
			var spot := at+turn*Vector3(p.x,0,p.y)+Vector3.UP*y
			var stain := .5+.9*blots.get_noise_3d(p.x*2.2,y*.45,p.y*2.2)
			var shade := Color("676c72").lerp(Color("3b3e41"),clampf(stain,0.,1.)*.75)
			shade = shade.lerp(Color("34312b"),smoothstep(high-1.6,high,y)*.6)
			if y-low<skirt:
				shade = shade.lerp(Color("757a80"),.55)
			row.append([spot,turn*Vector3(out.x,.12*signf(flare),out.y).normalized(),shade])
		grid.append(row)
	for r in count:
		for i in line.size():
			var j := (i+1)%line.size()
			for v: Array in [grid[r][i],grid[r][j],grid[r+1][j],grid[r][i],grid[r+1][j],grid[r+1][i]]:
				st.set_normal(v[1])
				st.set_color(v[2])
				st.set_uv(Vector2(v[0].x+v[0].z,v[0].y))
				st.add_vertex(v[0])
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "PassPillar"
	node.mesh = st.commit()
	var damp := damp_concrete()
	node.material_override = damp if damp!=null else Stones.skin(village,"Concrete048",1.45,1.6,1.8)
	node.visibility_range_end = 120.
	parent.add_child(node)

# 통로를 받치는 보의 남쪽 면과 길 쪽 면에 번진 물때
static func beams(marks: HareMarks) -> void:
	var corner := Vector2(244.2,166.1)
	var north := Vector2(-.2795,.9601)
	var west := Vector2(-.9615,-.2747)
	var south_out := Vector3(-north.x,0,north.y)
	var from := corner-north*.225
	var rim := PackedVector3Array()
	for i in 9:
		var p := from+west*lerpf(.1,5.2,i/8.)
		rim.append(Vector3(p.x,23.58,-p.y))
	marks.strip("cap",rim,south_out,1.25,1.3)
	for item: Array in [[.7,.7,1.5],[1.6,.5,1.2],[2.5,.8,1.6],[3.5,.6,1.3],[4.5,.7,1.5]]:
		var p: Vector2 = from+west*item[0]
		marks.put("drip",Vector3(p.x,23.55,-p.y),south_out,Vector2(item[1],item[2]),1.1,0.,SOOT)

# 골목 어귀 흰 벽 집(N136 h135)의 처마 밑과 창 밑 물때, 벽 밑에 튄 흙
static func alley_wall(marks: HareMarks) -> void:
	var x_way := Vector3(-.9294,0,.3688).normalized()
	var wall := Transform3D(Basis(x_way,Vector3.UP,x_way.cross(Vector3.UP)),Vector3(253.7,0,-154.9))
	var out := wall.basis.z
	var low := PackedVector3Array()
	var rim := PackedVector3Array()
	for i in 9:
		var x := lerpf(6.98,10.9,i/8.)
		low.append(wall*Vector3(x,lerpf(14.80,14.66,i/8.),.035))
		rim.append(wall*Vector3(x,17.36,.035))
	marks.strip("cap",rim,out,.95,.9)
	marks.strip("foot",low,out,.62,1.1)
	for item: Array in [[7.25,16.24,.45,1.1,.8],[8.35,16.10,.40,.9,.6],[9.55,16.10,.50,1.2,.8],[10.45,16.24,.45,1.3,.9]]:
		marks.put("drip",wall*Vector3(item[0],item[1],.035),out,Vector2(item[2],item[3]),item[4],0.,SOOT)
