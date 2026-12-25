class_name HareFallenLeaves extends Node3D
## 바람과 발길에 밀려 구석에 몰린 낙엽. 어디에 얼마나 쌓이는지(0~1)를 돌려주는 함수 하나를
## 밑에 까는 삭은 층(bed)과 위에 얹는 잎(scatter)이 함께 읽는다. 끝에 finish() 를 한 번 부른다.
## 공통 인자
## - where(a, b) -> Vector2: 구역 좌표를 마을 좌표(동, 북)로 바꾼다. 길이면 거리와 옆자리.
## - heap(a, b) -> float: 쌓인 정도. 벽 밑은 높고 발길이 닿는 가운데는 0 에 가깝게, 폭과 끊김은 느린 잡음으로 흔든다.
## - level(마을 좌표) -> float: 눈에 보이는 바닥 높이. 놓지 않을 곳은 NAN. 걷는 높이만 주면 굴곡에 묻히기 쉽다.
## 본보기는 districts/west/ShadeFork.gd 의 lane_heap·stair_heap·dead_leaves.
const CELL := 5.
var luck := RandomNumberGenerator.new()
var patchy := FastNoiseLite.new()
var forms: Array[Mesh] = []
var lots := {}

func _init(seed_value := 1) -> void:
	name = "FallenLeaves"
	luck.seed = seed_value
	patchy.seed = seed_value
	patchy.frequency = 1.4
	forms = shapes()

## 온전한 잎 넷과 부서진 조각 둘. 길이는 1 이라 놓을 때 크기를 곱한다. Sow.gd 도 같은 잎을 쓴다.
static var made: Array[Mesh] = []
static func shapes() -> Array[Mesh]:
	if made.is_empty():
		# 휜 정도, 맥에서 접힌 정도, 남은 길이
		for row: Array in [[.25,.35,1.],[.9,.8,1.],[-.5,1.5,1.],[1.7,.5,1.],[.3,.6,.55],[.5,.25,.35]]:
			made.append(curled_leaf(row[0],row[1],row[2]))
	return made

## 0 은 젖어 삭은 잎, 1 은 희게 마른 잎
static func shade(dry: float) -> Color:
	return Color("3c2c22").lerp(Color("7d5f45"),smoothstep(0.,.45,dry)).lerp(Color("c2aa88"),smoothstep(.45,1.,dry))

static func paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .82
	mat.metallic_specular = .28
	mat.backlight_enabled = true
	mat.backlight = Color(.10,.06,.03)
	return mat

## 부서진 잎과 흙이 깔린 층의 재질. slim 이 크면 침엽처럼 길쭉한 부스러기가 된다.
static func mould(fresh: String,rotten: String,slim: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LeafMould.gdshader")
	mat.set_shader_parameter("fresh",Color(fresh))
	mat.set_shader_parameter("rotten",Color(rotten))
	mat.set_shader_parameter("slim",slim)
	return mat

## 쌓인 정도를 점마다 적은 얇은 판. 잎 사이로 길바닥이 말끔하게 드러나지 않게 한다. cell 은 점 간격(m)이고 계단은 .05 쯤이 맞다.
func bed(title: String,where: Callable,heap: Callable,level: Callable,from: Vector2,to: Vector2,cell: float,mat: ShaderMaterial) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := ceili((to.x-from.x)/cell)
	var ny := ceili((to.y-from.y)/cell)
	var points: Array[Vector3] = []
	var amount := PackedFloat32Array()
	for i in nx+1:
		for k in ny+1:
			var q := Vector2(minf(from.x+i*cell,to.x),minf(from.y+k*cell,to.y))
			var p: Vector2 = where.call(q.x,q.y)
			points.append(Vector3(p.x,float(level.call(p))+.013,-p.y))
			amount.append(heap.call(q.x,q.y))
	for i in nx:
		for k in ny:
			var ids := [i*(ny+1)+k,i*(ny+1)+k+1,(i+1)*(ny+1)+k+1,(i+1)*(ny+1)+k]
			var low := INF
			var high := -INF
			var most := 0.
			var open := true
			for id: int in ids:
				low = minf(low,points[id].y)
				high = maxf(high,points[id].y)
				most = maxf(most,amount[id])
				open = open and is_finite(points[id].y)
			# 단이 지는 자리는 잇지 않는다.
			if not open or high-low>.07 or most<.02:
				continue
			for n: int in [0,1,2,0,2,3]:
				tool.set_color(Color(amount[ids[n]],0,0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(points[ids[n]])
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 60.
	add_child(node)

## 네모난 범위에 count 번 던져 쌓인 정도만큼만 남긴다. stray 는 빈 곳에 낱장이 남을 확률이다.
func scatter(count: int,where: Callable,heap: Callable,level: Callable,from: Vector2,to: Vector2,stray := .01) -> void:
	for i in count:
		var q := Vector2(luck.randf_range(from.x,to.x),luck.randf_range(from.y,to.y))
		var deep: float = heap.call(q.x,q.y)
		if luck.randf()>stray+pow(deep,1.65)*.95:
			continue
		var p: Vector2 = where.call(q.x,q.y)
		var y: float = level.call(p)
		if is_finite(y):
			lay(Vector3(p.x,y,-p.y),deep)

## 잎 한 장. 밑에 깔린 잎은 삭아서 짙고 납작하며, 위에 얹힌 잎은 희게 마르고 들려 있다.
func lay(floor_at: Vector3,deep: float) -> void:
	var rise := luck.randf()*deep
	var form := luck.randi()%4 if luck.randf()<.62 else 4+luck.randi()%2
	var size := clampf(exp(luck.randfn(-2.72,.34)),.028,.125)
	var tilt := Basis(Vector3(luck.randfn(),0.,luck.randfn()+.001).normalized(),absf(luck.randfn(0.,.16+.42*rise)))
	var at := floor_at+Vector3.UP*(.012+.050*rise*deep)
	var dry := clampf(.18+.75*rise+luck.randfn(0.,.24)+.7*patchy.get_noise_3dv(at),0.,1.)
	var tint := shade(dry)
	if luck.randf()<.05:
		tint = Color(["a8823a","8f8a45","9a5530"][luck.randi()%3])
	var key := Vector3i(form,floori(at.x/CELL),floori(at.z/CELL))
	lots.get_or_add(key,[]).append([Transform3D(tilt*Basis(Vector3.UP,luck.randf()*TAU)*size,at),tint])

func finish() -> void:
	var mat := paint()
	for key: Vector3i in lots:
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = true
		group.mesh = forms[key.x]
		group.instance_count = lots[key].size()
		for i in lots[key].size():
			group.set_instance_transform(i,lots[key][i][0])
			group.set_instance_color(i,lots[key][i][1])
		var node := MultiMeshInstance3D.new()
		node.name = "Leaves"
		node.multimesh = group
		node.material_override = mat
		node.visibility_range_end = 45.
		add_child(node,true)
	lots.clear()

## 길이 1 의 마른 잎. 가운데 맥에서 접히고 길이로 말린다. whole 이 1 보다 작으면 그만큼만 남은 부서진 조각이다.
static func curled_leaf(curl: float,fold: float,whole: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HALF := [.0,.13,.19,.16,.0]
	var rows := []
	for i in 5:
		var t := i/4.
		var wide: float = HALF[i]
		if t>whole:
			# 부서진 자리는 비스듬히 끊긴다.
			t = whole+.06*(i%2)
			wide = .13-.05*(i%2)
		var spine := Vector3(0,curl*.42*(t-.5)*(t-.5)*2.,t-.5)
		rows.append([spine+Vector3(-wide,wide*fold,0),spine,spine+Vector3(wide,wide*fold*1.25,0)])
	for i in 4:
		for k in 2:
			var quad := [rows[i][k],rows[i][k+1],rows[i+1][k+1],rows[i][k],rows[i+1][k+1],rows[i+1][k]]
			for n: int in 6:
				# 맥 둘레는 조금 옅고 가장자리는 짙게 마른다.
				var rim := absf((quad[n] as Vector3).x)/.19
				tool.set_color(Color.WHITE.lerp(Color(.62,.55,.50),rim*.8))
				tool.set_smooth_group(k)
				tool.add_vertex(quad[n])
	tool.generate_normals()
	return tool.commit()
