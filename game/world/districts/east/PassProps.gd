extends Node3D
## 학교 뒤 타일 계단의 소품. N111·N102 사진에서 자리를 재고 모양은 tools/mesh/street_pass.py가 만든다.
## 석축에 붙는 관은 돌면을 재어 붙이므로 SchoolPass.gd가 벽을 세운 다음에 부른다.
## 돌기둥, 문패, 철판에는 글을 새기지 않았다. 난간에 묶은 철판의 그림과 마당 안쪽 기계 함의 옆면은 지어냈다.
const Pass := preload("res://world/districts/east/SchoolPass.gd")
const Tile := preload("res://world/districts/east/TileProps.gd")
const YARD_NET := [Vector3(241.92,23.6,-178.0),Vector3(242.36,23.6,-181.2),Vector3(242.95,23.6,-183.1),Vector3(243.05,23.6,-184.5),Vector3(242.45,23.6,-185.75),Vector3(240.95,23.6,-187.0)]
var level_of: Callable
# 북쪽 계단과 갈림길의 자리
var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/east/NorthSteps.json"))
var gear: HareStreetProps
var steel: HareStreetProps
var marks: HareMarks
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "PassClimbGear"
	add_child(gear)
	steel = HareStreetProps.new()
	steel.name = "PassRails"
	add_child(steel)
	marks = HareMarks.new(111)
	marks.name = "PassClimbMarks"
	marks.ground = height
	add_child(marks)
	rails()
	gate()
	yard_net()
	wall_drain()
	fork()
	gym_wall()
	door()
	gully()
	gear.finish()
	steel.finish()
	# 닳은 스테인리스
	for node in steel.get_children():
		var paint := (node as MeshInstance3D).material_override as StandardMaterial3D if node is MeshInstance3D else null
		if paint:
			paint.metallic = .45
			paint.roughness = .34
	marks.finish()

func facade(at: Vector3,along: Vector3) -> Transform3D:
	var axis := along.normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),at)

# 두 줄 난간. 점은 기둥 밑동이다.
func rail(points: Array) -> void:
	for i in points.size():
		var way: Vector3 = (points[mini(i+1,points.size()-1)] as Vector3)-points[maxi(i-1,0)]
		gear.put("school_rail_post",Transform3D(Basis(Vector3.UP,atan2(-way.z,way.x)),points[i]))
	for h: float in [.46,.90]:
		var line := []
		for p: Vector3 in points:
			line.append(p+Vector3.UP*h)
		steel.pipe(line,.0235,"b9b8b2",false,16)
		for i in points.size()-1:
			var a: Vector3 = line[i]
			var c: Vector3 = line[i+1]
			if a.distance_to(c)<1.2:
				continue
			var x := a.direction_to(c)
			var z := x.cross(Vector3.UP).normalized()
			gear.put("school_rail_joint",Transform3D(Basis(x,z.cross(x),z),a.lerp(c,.5 if h>.6 else .34)))

func rails() -> void:
	# 난간은 콘크리트 턱 위에 선다. 자리는 NorthSteps.json과 같다.
	var kerb: Array = plan.kerb
	var line := []
	for i in 5:
		line.append(up_at(kerb[0]).lerp(up_at(kerb[1]),(i+.12)/4.12))
	for i: int in [3,5,7,8,9,10,11]:
		line.append(up_at(kerb[i]))
	rail(line)
	rail((plan.landing_rail as Array).map(up_at))
	# 갈림 모퉁이 난간에 묶어 둔 철판
	var from: Vector3 = up_at(kerb[6])
	var to: Vector3 = up_at(kerb[8])
	var out := (to-from).slide(Vector3.UP).normalized().cross(Vector3.UP)
	gear.put("school_rust_sign",Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)),from.lerp(to,.3)+Vector3.UP*.14+out*.105))

static func up_at(p: Array) -> Vector3:
	return Vector3(p[0],p[2]-.02,-p[1])

func lane_level(north: float) -> float:
	for i in Pass.LANE.size()-1:
		var a: Vector3 = Pass.LANE[i]
		var c: Vector3 = Pass.LANE[i+1]
		if north<=-c.z:
			return lerpf(a.y,c.y,clampf((north+a.z)/(a.z-c.z),0.,1.))
	return (Pass.LANE[-1] as Vector3).y

# 벽돌 문기둥, 안쪽으로 열어 둔 연두색 문짝, 하늘색 철망
func gate() -> void:
	for p: Vector2 in [Vector2(243.25,171.5),Vector2(243.45,173.75)]:
		var foot := Vector3(p.x,lane_level(p.y),-p.y)
		gear.put("school_brick_pillar",Transform3D(Basis(Vector3.UP,.09),foot))
		# 문패는 길에서 올라오는 쪽 기둥에만 있다.
		if p.y<173.:
			gear.put("school_name_plate",Transform3D(Basis(Vector3.UP,.09-PI*.5),foot)*Transform3D(Basis.IDENTITY,Vector3(0,0,.232)))
		feet.append(foot)
		marks.put("stain",foot,Vector3.UP,Vector2(.9,.9),.7)
	for item: Array in [[Vector3(243.55,Pass.YARD_LEVEL,-171.62),Vector3(.93,0,.36)],[Vector3(243.72,Pass.YARD_LEVEL,-173.82),Vector3(.80,0,-.60)]]:
		var hinge: Vector3 = item[0]
		var way: Vector3 = (item[1] as Vector3).normalized()
		gear.put("school_gate_leaf",facade(hinge+Vector3.UP*.05,way))
		for i in 3:
			feet.append(hinge+way*(.15+i*.38))
		marks.put("rust",hinge+way*.95,Vector3.UP,Vector2(.35,.35),.7)
	var nets: Array[Transform3D] = []
	panel(nets,"school_blue_frame",Vector3(243.52,18.50,-169.95),Vector3(243.30,18.50,-171.22),1.3,1.15)
	panel(nets,"school_blue_frame",Vector3(243.47,18.71,-174.0),Vector3(243.54,18.78,-175.05),1.3,1.15)
	net(nets,"PassGateNet",Vector3(.16,.33,.31))

# 철망 틀 한 칸. a에서 c로 가며 서쪽이나 길 쪽을 앞면으로 둔다.
func panel(nets: Array[Transform3D],key: String,a: Vector3,c: Vector3,wide: float,tall: float) -> void:
	var along := c-a
	var out := along.cross(Vector3.UP).normalized()
	gear.put(key,Transform3D(Basis(along/wide,Vector3.UP,out),(a+c)*.5))
	nets.append(Transform3D(Basis(along,Vector3.UP*(tall-.10),out),(a+c)*.5+Vector3.UP*(tall*.5+.03)))

func net(panels: Array[Transform3D],title: String,paint: Vector3) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	mat.set_shader_parameter("paint",paint)
	var sheet := QuadMesh.new()
	sheet.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = sheet
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 담 위의 청록 철망, 동백 울타리, 볼록거울, 마당 안쪽의 기계(N102 h225~h315)
func yard_net() -> void:
	var nets: Array[Transform3D] = []
	for k in YARD_NET.size()-1:
		var a: Vector3 = YARD_NET[k+1]
		var c: Vector3 = YARD_NET[k]
		var count := maxi(1,roundi(a.distance_to(c)/1.6))
		for i in count:
			panel(nets,"school_teal_frame",a.lerp(c,float(i)/count),a.lerp(c,float(i+1)/count),1.6,1.30)
	net(nets,"PassYardNet",Vector3(.13,.27,.25))
	gear.put("school_teal_post",Transform3D(Basis(Vector3.UP,PI*.5),YARD_NET[0]))
	var hedge := []
	for item: Array in [[Vector3(241.25,23.38,-178.75),1.3,.62],[Vector3(241.95,23.38,-182.35),1.70,1.12],[Vector3(242.10,23.38,-184.05),1.95,1.22],[Vector3(241.45,23.38,-185.55),1.75,.92]]:
		hedge.append(Transform3D(Basis(Vector3.UP,item[1]).scaled(Vector3.ONE*(item[2] as float)),item[0]))
	# N099 사진의 철망 뒤 나무에는 진분홍 꽃이 드문드문 피어 있다.
	HareFlowers.stand(self,"camellia",hedge,0,60.,6.,15.)
	gear.put("school_curve_mirror",Transform3D(Basis(Vector3.UP,.10),Vector3(242.62,23.62,-181.95)))
	gear.put("ac_blocks",Transform3D(Basis(Vector3.UP,PI*.5),Vector3(240.15,23.2,-181.55)))
	gear.put("ac_round",Transform3D(Basis(Vector3.UP,PI*.5),Vector3(240.15,23.275,-181.55)))
	gear.put("school_yard_cabinet",Transform3D(Basis(Vector3.UP,PI*.5+.17),Vector3(240.45,23.2,-179.35)))

# 교사 벽 밑의 콘크리트를 타고 내려와 돌면에 붙는 검은 관(N111 h270·h315)
func wall_drain() -> void:
	var ruler := Tile.new()
	# 돌면을 재는 함수는 형제 노드에서 벽을 찾는다.
	get_parent().add_child(ruler)
	var out := Vector3(.9864,0,.1644)
	var foot := Vector3(241.66,18.80,-175.42)
	var bend := Vector3(241.66,20.86,-175.10)
	var face := func(t: float) -> Vector3:
		var p := foot.lerp(bend,t)
		return ruler.stone("StepStoneWest",p+out*2.,-out,p-out*.4)
	var low: Vector3 = face.call(0.)
	var high: Vector3 = face.call(1.)
	var push := 0.
	for i in 25:
		push = maxf(push,((face.call(i/24.) as Vector3)-low.lerp(high,i/24.)).dot(out))
	var up := low.direction_to(high)
	var side := up.cross(out).normalized()
	gear.put("school_black_drain",Transform3D(Basis(side,up,side.cross(up)),low+out*(push-.03)))
	ruler.free()

# 갈림길의 돌기둥과 쇠 격자
func fork() -> void:
	var spots: Array = plan.marker
	var post := Vector3(spots[0],spots[2]-.02,-spots[1])
	gear.put("school_stone_marker",Transform3D(Basis(Vector3.UP,.45),post))
	feet.append(post)
	grate(Vector3(246.65,22.375,-181.40),Vector2(.869,.495),.145,0.)

func grate(p: Vector3,up: Vector2,rise: float,turn: float) -> void:
	var x := Vector3(up.y,0,up.x)
	var base := Basis(x,Vector3.UP,x.cross(Vector3.UP))*Basis(Vector3.RIGHT,atan2(rise,.8))
	gear.put("school_grate",Transform3D(base*Basis(Vector3.UP,turn),p))

# 체육관 서쪽 벽: 전선관, 모서리 홈통, 인입 애자
func gym_wall() -> void:
	var front := facade(Vector3(244.794,0,-178.521),Vector3(.26,0,.9656))
	for i in 4:
		gear.put("school_yard_conduit",front*Transform3D(Basis.IDENTITY,Vector3(1.0+i*1.95,21.55,.14)))
	gear.put("school_conduit_end",front*Transform3D(Basis.IDENTITY,Vector3(7.84,21.55,.16)))
	gear.put("school_gym_spout",front*Transform3D(Basis.IDENTITY,Vector3(-.06,Pass.YARD_LEVEL,.17)))
	HareWeatherSound.spout(self,front*Vector3(-.06,Pass.YARD_LEVEL+.10,.27))
	var hook := front*Transform3D(Basis.IDENTITY,Vector3(.24,22.55,.15))
	gear.put("school_insulator",hook)
	marks.put("rust",hook*Vector3(0,-.12,0),front.basis.z,Vector2(.16,.6),.8)
	var door_side := facade(Pass.DOOR_AT,Pass.DOOR_X)*Vector3(1.55,21.62,.35)
	for i in 2:
		gear.wire(hook*Vector3(-.13+.13*i,.05,.15),door_side+Vector3(0,-.05*i,0),.22+.08*i,.007)

# 출입구 옆: 접속 상자와 관, 바깥 모서리를 타고 내려오는 홈통
func door() -> void:
	var front := facade(Pass.DOOR_AT,Pass.DOOR_X)
	gear.put("school_door_wiring",front*Transform3D(Basis.IDENTITY,Vector3(1.40,21.18,.20)))
	gear.put("school_kink_spout",front*Transform3D(Basis.IDENTITY,Vector3(1.80,17.62,.06)))
	HareWeatherSound.spout(self,front*Vector3(1.80,17.72,.16))
	gear.pipe([front*Vector3(1.80,21.80,.15),front*Vector3(1.80,26.0,.15)],.05,"7f8795",true,16)

# 계단 아래 체육관 북쪽 벽 밑의 실외기와 흰 배관(N102 h135)
func gully() -> void:
	var front := facade(Vector3(248.0,18.42,-179.29),Vector3(-1.,0,.2694))
	for x: float in [2.35,-4.2]:
		gear.put("ac_blocks",front*Transform3D(Basis.IDENTITY,Vector3(x,0,.36)))
		gear.put("ac_round",front*Transform3D(Basis.IDENTITY,Vector3(x,.075,.36)))
	for i in 2:
		gear.pipe([front*Vector3(1.95,.30+.05*i,.20),front*Vector3(1.70,.13+.05*i,.07),front*Vector3(-3.6,.15+.05*i,.07),front*Vector3(-3.85,.32+.05*i,.20)],.016,"a5a297",true)
