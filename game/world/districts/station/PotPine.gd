extends Node3D
## N326 찻집 앞의 가꾼 삼나무. 기운 줄기에서 뻗은 가지 끝마다 납작한 잎 층이 하나씩 얹힌다. 원점은 뿌리.
# 잎 층의 가운데, 가로와 세로 반지름, 잔가지 수
const PADS := [[Vector3(.52,2.42,.06),.80,.42,760],[Vector3(-.16,2.16,.10),.56,.38,500],[Vector3(-.62,1.46,.05),.50,.34,460],
	[Vector3(-.52,1.02,.16),.36,.26,300],[Vector3(.98,1.74,.10),.56,.36,480],[Vector3(1.08,1.14,.16),.50,.32,430]]
const TRUNK := [Vector3(0,-.05,0),Vector3(-.03,.38,.02),Vector3(.05,.82,.0),Vector3(.20,1.22,.04),Vector3(.30,1.70,.0),Vector3(.33,2.10,.05),Vector3(.42,2.36,.05)]
var dice := RandomNumberGenerator.new()

func limb(tool: SurfaceTool,points: Array,r0: float,r1: float) -> void:
	const SIDES := 9
	var ring := []
	for i in points.size():
		var a: Vector3 = points[maxi(0,i-1)]
		var b: Vector3 = points[mini(points.size()-1,i+1)]
		var axis := a.direction_to(b)
		var u := axis.cross(Vector3.BACK if absf(axis.z)<.8 else Vector3.RIGHT).normalized()
		var v := axis.cross(u)
		var r := lerpf(r0,r1,float(i)/(points.size()-1))
		var row := []
		for k in SIDES:
			var t := TAU*k/SIDES
			# 껍질의 골과 옹이
			var bump := 1.+.09*sin(k*2.6+i*1.9)+.06*sin(k*5.1-i*3.3)
			row.append(points[i]+(u*cos(t)+v*sin(t))*r*bump)
		ring.append(row)
	for i in points.size()-1:
		for k in SIDES:
			var n := (k+1)%SIDES
			for p: Vector3 in [ring[i][k],ring[i+1][k],ring[i][n],ring[i][n],ring[i+1][k],ring[i+1][n]]:
				tool.set_smooth_group(0)
				tool.add_vertex(p)

## 바늘잎이 두 줄로 돋은 잔가지. +X 로 뻗는다.
func twig() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 34:
		var x := .006+.0056*i
		var side := -1. if i%2 else 1.
		var length := .042*(1.-.55*absf(i/33.-.35))
		var lift := .012*sin(i*2.4)
		var tip := Vector3(x+length*.55,lift+.008,side*length)
		tool.set_normal(Vector3(.1,1.,side*.35).normalized())
		for p: Vector3 in [Vector3(x-.0032,0,0),Vector3(x+.0032,0,0),tip]:
			tool.add_vertex(p)
	return tool.commit()

func build() -> void:
	dice.seed = 326
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := []
	for i in TRUNK.size()-1:
		for k in 4:
			fine.append(TRUNK[i].lerp(TRUNK[i+1],k/4.))
	fine.append(TRUNK[-1])
	limb(tool,fine,.095,.035)
	for pad: Array in PADS:
		var heart: Vector3 = pad[0]
		var from: Vector3 = fine[0]
		for p: Vector3 in fine:
			if absf(p.y-(heart.y-.16))<absf(from.y-(heart.y-.16)):
				from = p
		var mid := from.lerp(heart,.5)+Vector3.UP*.05
		limb(tool,[from,from.lerp(mid,.5),mid,mid.lerp(heart,.5)-Vector3.UP*.02,heart-Vector3.UP*.05],.034,.012)
	tool.index()
	tool.generate_normals()
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("463c33")
	bark.roughness = .95
	var wood := MeshInstance3D.new()
	wood.mesh = tool.commit()
	wood.material_override = bark
	add_child(wood)
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	for pad: Array in PADS:
		for i: int in pad[3]:
			var t := dice.randf()*TAU
			var r := sqrt(dice.randf())
			var out := Vector3(cos(t)*pad[1],0,sin(t)*pad[2])
			var at: Vector3 = pad[0]+out*r+Vector3.UP*(.09*(1.-r*r)+dice.randf_range(-.13,.08))
			var way := (out.normalized()+Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.28,.12)-.25*r,dice.randf_range(-.5,.5))).normalized()
			var side := way.cross(Vector3.UP).normalized()
			var size := dice.randf_range(.75,1.35)
			places.append(Transform3D(Basis(way,side.cross(way),side)*size,at-way*.08))
			tints.append(Color("2a4c2a").lerp(Color("558a48"),clampf(r*.55+dice.randf_range(-.1,.4),0.,1.)))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = twig()
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i,places[i])
		batch.set_instance_color(i,tints[i])
	var needles := StandardMaterial3D.new()
	needles.vertex_color_use_as_albedo = true
	needles.vertex_color_is_srgb = true
	needles.roughness = .8
	needles.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = batch
	leaves.material_override = needles
	add_child(leaves)
