extends RefCounted
## 비탈을 뒤덮은 칡덩굴. 잎 하나하나가 세 장으로 갈라진 넓은 잎이고, 다섯 잎을 한 포기로 묶어 덩굴 위에 흩는다.
## 잎맥을 따라 접히고 끝이 처져, 가까이서 봐도 그림 한 장처럼 보이지 않는다.
const GREENS := ["54842f","648f37","44722c","7aa042","38602a","5c8a3a"]
const CELL := 7.
var dice := RandomNumberGenerator.new()
var skin: ShaderMaterial
var clumps: Array[Mesh] = []
var spots := {}

func _init(seed_of: int) -> void:
	dice.seed = seed_of
	skin = ShaderMaterial.new()
	skin.shader = preload("res://shaders/Kudzu.gdshader")
	for i in 4:
		clumps.append(clump())

# 넓은 달걀꼴 잎 한 장. at은 잎자루 끝, way는 잎끝 방향, up은 잎이 보는 쪽이다.
func leaflet(tool: SurfaceTool,at: Vector3,way: Vector3,up: Vector3,long: float,tone: Color) -> void:
	const HALF := [0.,.40,.47,.36,.15,0.]
	const RUN := [0.,.16,.40,.66,.88,1.]
	var side := way.cross(up).normalized()
	var ribs := []
	for i in RUN.size():
		var t: float = RUN[i]
		var mid := at+way*long*t-up*long*.30*t*t
		var wide: float = HALF[i]*long
		ribs.append([mid-side*wide+up*wide*.28,mid,mid+side*wide+up*wide*.28,t])
	for i in RUN.size()-1:
		var a: Array = ribs[i]
		var c: Array = ribs[i+1]
		for half in 2:
			var u0 := .5 if half else 0.
			var quad := [[a[half],u0,a[3]],[c[half],u0,c[3]],[a[half+1],u0+.5,a[3]],[a[half+1],u0+.5,a[3]],[c[half],u0,c[3]],[c[half+1],u0+.5,c[3]]]
			for q: Array in quad:
				# 법선을 잎 무리 바깥으로 모아 볕이 고르게 든다.
				tool.set_normal((up+side*((float(q[1])-.5)*.9)+(q[0] as Vector3)*.8).normalized())
				tool.set_color(tone)
				tool.set_uv(Vector2(q[1],q[2]))
				tool.add_vertex(q[0])

func clump() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k*2.399+dice.randf()
		var r := .05+.20*sqrt((k+.5)/5.)
		var foot := Vector3(cos(a)*r,dice.randf_range(-.03,.09),sin(a)*r)
		var up := (Vector3.UP*1.25+Vector3(cos(a),0,sin(a))*dice.randf_range(.15,.95)).normalized()
		var way := Vector3(cos(a),0,sin(a))
		way = (way-up*way.dot(up)).normalized().rotated(up,dice.randf_range(-.8,.8))
		var long := dice.randf_range(.125,.19)
		var tone := Color(1,1,1)*dice.randf_range(.76,1.08)
		tone.a = 1.
		leaflet(tool,foot+way*.05,way,up,long,tone)
		for s: float in [-1.,1.]:
			leaflet(tool,foot,way.rotated(up,s*1.35),up,long*.86,tone*.96)
	return tool.commit()

func put(at: Vector3,out: Vector3,size: float,tint := "") -> void:
	var cell := Vector3i(floori(at.x/CELL),floori(at.z/CELL),dice.randi()%clumps.size())
	if not spots.has(cell):
		spots[cell] = []
	var turn := Basis(Quaternion(Vector3.UP,out.normalized()))*Basis(Vector3.UP,dice.randf()*TAU)
	spots[cell].append([Transform3D(turn.scaled(Vector3.ONE*size),at),Color(tint if tint else GREENS[dice.randi()%GREENS.size()])])

func finish(to: Node3D,title: String,far := 90.) -> void:
	for cell: Vector3i in spots:
		var items: Array = spots[cell]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = clumps[cell.z]
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i][0])
			batch.set_instance_color(i,items[i][1])
		var node := MultiMeshInstance3D.new()
		node.name = title
		node.multimesh = batch
		node.material_override = skin
		node.visibility_range_end = far
		to.add_child(node)
	spots.clear()
