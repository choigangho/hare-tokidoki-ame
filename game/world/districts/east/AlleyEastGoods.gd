extends Node3D
## 학교 동쪽 골목(N130·N126·N120·N117)의 소품. 자리는 사진에서 재고 모양은 tools/mesh/street_gakko.py가 만든다.
## 집 앞면의 자는 AlleyRow.gd와 같다. x는 서쪽, z는 골목 쪽이다. 문패와 글은 지어냈다.
const ROW_AT := Vector3(285.5,0,-165.6)
const ROW_X := Vector3(-.9581,0,.2864)
const BAY := 1.8
var level_of: Callable
var gear: HareStreetProps
var marks: HareMarks
var row: Transform3D
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	level_of = height
	var axis := ROW_X.normalized()
	row = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),ROW_AT)
	gear = HareStreetProps.new()
	gear.name = "AlleyEastGear"
	add_child(gear)
	marks = HareMarks.new(117)
	marks.name = "AlleyEastMarks"
	marks.ground = height
	add_child(marks)
	grey_house()
	orange_house()
	white_shed()
	school_side()
	overhead()
	contact()
	gear.finish()
	marks.finish()

# 옹벽 위의 철망. SchoolFront.gd가 칸마다 기둥 자리 둘(옹벽 윗면)과 틀 이름을 넘긴다. 골목 쪽은 하늘색, 운동장 모퉁이는 녹슨 것, 참배길 쪽은 흰 기둥이다.
static func fence(parent: Node3D,spans: Array,key := "SchoolFence") -> void:
	var rails := HareStreetProps.new()
	rails.name = key+"Rails"
	parent.add_child(rails)
	var nets: Array[Transform3D] = []
	for item: Array in spans:
		var a: Vector3 = item[0]
		var c: Vector3 = item[1]
		var along := (c-a).normalized()
		var turn := Basis(along*(a.distance_to(c)/BAY),Vector3.UP,along.cross(Vector3.UP).normalized())
		rails.put(item[2],Transform3D(turn,(a+c)*.5))
		nets.append(Transform3D(Basis(c-a,Vector3.UP*1.03,turn.z),(a+c)*.5+Vector3.UP*.71))
	# 줄 끝 기둥. 자리는 한 칸의 왼쪽 끝과 같다.
	var last: Array = spans[-1]
	var way: Vector3 = (last[1]-last[0]).normalized()
	rails.put(last[2]+"_post",Transform3D(Basis(way,Vector3.UP,way.cross(Vector3.UP).normalized()),last[1]+way*BAY*.5))
	rails.finish()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	mat.set_shader_parameter("paint",Vector3(.062,.175,.165) if key=="SchoolFence" else Vector3(.115,.165,.165))
	mat.set_shader_parameter("gauge",1.55)
	var sheet := QuadMesh.new()
	sheet.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = sheet
	batch.instance_count = nets.size()
	for i in nets.size():
		batch.set_instance_transform(i,nets[i])
	var node := MultiMeshInstance3D.new()
	node.name = key+"Mesh"
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func hang(key: String,x: float,y: float,z: float,yaw := 0.,tint := "ffffff") -> void:
	gear.put(key,row*Transform3D(Basis(Vector3.UP,yaw),Vector3(x,y,z)),tint)

# 골목 바닥에 놓는다.
func stand(key: String,x: float,z: float,yaw := 0.,lift := 0.) -> Vector3:
	var at := row*Vector3(x,0,z)
	var y: float = level_of.call(Vector2(at.x,at.z))
	if not is_finite(y):
		y = 17.9
	at.y = y+lift
	gear.put(key,Transform3D(row.basis*Basis(Vector3.UP,yaw),at))
	# 오래 놓인 물건 둘레에 앉은 때
	var size := HareStreetProps.bounds(key).size
	if lift<.05 and size.x<1.6 and size.z<1.2:
		marks.put("stain",at+Vector3.UP*.006,Vector3.UP,Vector2(size.x+.34,maxf(size.z,.12)+.34),.55,0.,Color("2b2923"))
	return at

# 벽과 바닥이 만나는 자리: 빗물에 튄 흙과 구석의 이끼, 쓸려 온 먼지(N126·N120)
func contact() -> void:
	var out := row.basis.z
	for item: Array in [["foot",8.3,15.0,.012,.55,.95],["moss",12.9,15.0,.016,.20,.8],["foot",19.3,20.6,-.150,.50,.7],["foot",21.75,23.5,-.150,.45,.55],["moss",19.3,20.6,-.146,.22,.9],["foot",.0,7.9,.012,.45,.8]]:
		var line := PackedVector3Array()
		var count := maxi(2,ceili((float(item[2])-float(item[1]))/.5))
		for i in count+1:
			var p := row*Vector3(lerpf(item[1],item[2],float(i)/count),0,item[3])
			var y: float = level_of.call(Vector2(p.x+out.x*.35,p.z+out.z*.35))
			p.y = (y if is_finite(y) else 17.9)+.01
			line.append(p)
		marks.strip(item[0],line,out,item[4],item[5])

# 처마 홈통. 1 m 토막을 길이에 맞게 늘여 잇는다. y는 홈통 바닥이다.
func gutter(key: String,x0: float,x1: float,y: float,z: float,tall := 1.) -> void:
	var count := maxi(1,roundi(x1-x0))
	var step := (x1-x0)/count
	for i in count:
		gear.put(key,row*Transform3D(Basis.from_scale(Vector3(step,tall,tall)),Vector3(x0+(i+.5)*step,y,z)))

# 회색 널벽 집(N117): 개수대와 배수관, 빨래 자루, 격자 뚜껑의 물병, 석판 문패
func grey_house() -> void:
	const EAVE := 20.35
	gutter("gakko_gutter_brown",-.2,8.05,EAVE-.01,.80,1.5)
	var sink := stand("gakko_sink",.96,.015)
	for x: float in [-.5,0.,.5]:
		feet.append(sink+row.basis*Vector3(x,0,.32))
	stand("gakko_sink_drain",2.28,.015)
	hang("gakko_cloth_bag",2.36,18.92,.015)
	hang("gakko_grate",3.15,17.985,.42,.05)
	hang("gakko_vent_post",7.10,17.92,.46)
	hang("gakko_slate_cats",4.80,19.05,.42)

# 둥근 까치발의 주황 집(N120·N117): 물받이 통 둘, 계량기판, 수건 걸린 관, 타일 벽의 밸브
func orange_house() -> void:
	const CEIL := 20.42
	gear.put("gakko_rainhead_brown",row*Transform3D(Basis.from_scale(Vector3(1.3,1.03,1.3)),Vector3(8.10,CEIL+.12,.10)))
	hang("gakko_rainhead_grey",15.20,CEIL-.02,.0)
	hang("gakko_ceiling_vent",9.85,CEIL-.02,.22)
	hang("gakko_red_post",11.08,18.70,-.27)
	hang("gakko_meter_stack",11.85,19.03,.0)
	stand("gakko_towel_pipe",11.84,.05)
	for x: float in [12.80,14.25]:
		hang("gakko_conduit",x,20.17,.0)
	hang("gakko_eave_lamp",12.85,20.36,.05)
	HareLamps.porch(self,row*Transform3D(Basis.IDENTITY,Vector3(12.85,20.36,.107)),Vector3(.42,.075,.078))
	hang("gakko_switch_cover",13.96,19.46,.0)
	hang("gakko_meter_loop",14.93,19.70,.0)
	hang("gakko_wire_knot",15.03,20.05,.0)
	stand("gakko_wall_valves",14.90,.05)
	var pipe := row*Transform3D(Basis.from_scale(Vector3(1,1.06,1)),Vector3(14.56,17.80,.66))
	gear.put("gakko_drop_pipe",pipe)
	feet.append(pipe.origin)
	stand("gakko_clay_dog",8.72,.42,.5)
	marks.put("rust",row*Vector3(13.35,20.10,.004),row.basis.z,Vector2(.12,.45),.7)

# 흰 널벽 별채(N126): 가스 계량기, 온수기, 매단 문패
func white_shed() -> void:
	const FACE := -.165
	const FLOOR := 17.78
	gutter("gakko_gutter_grey",19.2,23.6,19.84,.42)
	hang("gakko_drop_pipe",19.44,FLOOR-.15,.0)
	hang("gakko_gas_meter",19.76,FLOOR-.10,FACE)
	hang("gakko_heater",20.21,FLOOR-.12,FACE)
	hang("gakko_outlet_box",20.51,18.92,FACE)
	hang("gakko_name_oval",21.68,19.14,FACE)
	hang("gakko_meter_loop",21.98,19.16,FACE)
	for item: Array in [[19.94,17.95,.30],[20.40,18.35,.35]]:
		marks.put("rust",row*Vector3(item[0],item[1],FACE+.004),row.basis.z,Vector2(.14,item[2]),.7)

# 옹벽 안쪽의 녹슨 큰 기둥과 노란 버팀목, 윗면 틈의 풀, 계단 어귀의 돌 안내 기둥(N117)
func school_side() -> void:
	var front: Node3D = get_parent().get_node("SchoolFront")
	var top := func(x: float,n: float) -> Vector3:
		return Vector3(x,front.wall_top(Vector2(x,n)),-n)
	gear.put("gakko_net_pole",Transform3D(Basis(Vector3.UP,.3).scaled(Vector3(1.4,1.,1.4)),top.call(278.24,166.62)-Vector3.UP*.12))
	gear.put("gakko_yellow_brace",Transform3D(Basis(Vector3.UP,-1.05),top.call(279.22,166.69)-Vector3.UP*.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = 126
	var line: Array = front.WALL_LINE.slice(10,15)
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var out := (c-a).orthogonal().normalized()
		for i in int(a.distance_to(c)/2.3):
			var p := a.lerp(c,(i+rng.randf_range(.2,.8))/maxf(1.,int(a.distance_to(c)/2.3)))
			p += out*(.12 if out.y>0. else -.12)
			gear.put("gakko_wall_grass",Transform3D(Basis(Vector3.UP,.29).scaled(Vector3.ONE*rng.randf_range(.5,1.)),top.call(p.x,p.y)+Vector3.UP*.03))
	var foot := Vector3(284.22,0,-168.35)
	foot.y = level_of.call(Vector2(foot.x,foot.z))
	gear.put("gakko_guide_stone",Transform3D(Basis(Vector3.UP,-1.1),foot))
	feet.append(foot)

# 골목 위를 지나는 굵은 전선 다발(N130·N126·N120). 모퉁이 전봇대에서 체육관 서쪽 벽까지 건다. 서쪽 끝자리는 지어냈다.
func overhead() -> void:
	var from := Vector3(282.75,26.3,-169.4)
	var to := Vector3(246.15,24.6,-159.2)
	for item: Array in [[.0,.0,.75,.030],[.07,-.10,.82,.024],[-.06,-.16,.90,.020],[.02,-.42,1.15,.016],[.10,-.50,1.02,.014]]:
		var off := Vector3(item[0],item[1],item[0]*.5)
		gear.wire(from+off,to+off*.6,item[2],item[3])
