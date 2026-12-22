class_name HareSwarm extends Node3D
## 잠자리와 나비. 잠자리는 허공에 멈췄다가 쏜살같이 옮겨 가고, 나비는 팔랑거리며 떠돌다 가끔 내려앉는다.
const Model := preload("res://world/animals/Model.gd")
const Footing := preload("res://world/animals/Footing.gd")
const Walk := preload("res://player/Walk.gd")
const NEAR := 26.
## 종류, 마릿수, 가운데, 떠도는 반지름
const SITES := [
	["reddragon",6,Vector2(-4.2,-12.),4.5],["bluefly",3,Vector2(-12.,-14.),3.5],
	["whitefly",3,Vector2(188.,-179.),4.5],["bluedragon",3,Vector2(188.5,-176.),4.5],
	["bluefly",3,Vector2(111.7,15.),4.5],["swallowfly",2,Vector2(119.,10.6),4.5],
	["whitefly",2,Vector2(228.,-11.),4.],["reddragon",4,Vector2(229.,-10.),4.],
	["bluedragon",2,Vector2(193.,-32.),3.5],["swallowfly",1,Vector2(212.,-125.),4.]]
var walker: Walk
var bugs: Array[Dictionary] = []
var fields: Array[PackedVector3Array] = []
var rng := RandomNumberGenerator.new()

func build(town_walker: Walk) -> void:
	walker = town_walker
	rng.seed = 20260703
	for row: Array in SITES:
		var start := Footing.spots(walker,row[2],6.,.3,1)
		if start.is_empty():
			push_error("[town] 곤충이 날 자리가 없음 "+str(row))
			continue
		var field := Footing.spots(walker,Vector2(start[0].x,start[0].z),row[3],.6,90)
		fields.append(field)
		for i in int(row[1]):
			release(row[0],fields.size()-1)

func release(kind: String,field: int) -> void:
	var body := Model.fetch("insect_"+kind)
	var look: Dictionary = body.get_meta("look")
	body.name = "%s%d"%[kind.capitalize().replace(" ",""),bugs.size()]
	add_child(body)
	body.scale = Vector3.ONE*float(look.size)*rng.randf_range(.92,1.08)
	var dragon: bool = look.kind=="dragon"
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Insect.gdshader")
	paint.set_shader_parameter("glassy",dragon)
	if kind=="bluedragon":
		paint.set_shader_parameter("spot",Color("33302c"))
	for part in ["Body","Wings"]:
		var node := body.find_child(part,true,false) as MeshInstance3D
		node.material_override = paint
		node.extra_cull_margin = .1
		node.visibility_range_end = NEAR
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bug := {"body":body,"paint":paint,"dragon":dragon,"field":field,"from":Vector3.ZERO,"to":Vector3.ZERO,
		"clock":0.,"span":1.,"wait":rng.randf_range(0.,3.),"sat":false,"beat":rng.randf()*TAU,"seed":rng.randf()*50.,"lift":.1,"swing":.5}
	bugs.append(bug)
	bug.to = somewhere(bug)
	bug.from = bug.to
	bug.clock = 1.
	body.position = bug.to

func somewhere(bug: Dictionary) -> Vector3:
	var field := fields[bug.field]
	var at := field[rng.randi()%field.size()]
	bug.sat = rng.randf()<.16
	if bug.sat:
		return at+Vector3.UP*.012
	return at+Vector3.UP*(rng.randf_range(.8,2.5) if bug.dragon else rng.randf_range(.35,1.7))

func _process(delta: float) -> void:
	if walker==null:
		return
	for bug in bugs:
		var body: Node3D = bug.body
		var near := body.position.distance_to(walker.eye)<NEAR+3.
		body.visible = near
		if near:
			drift(bug,delta)

func drift(bug: Dictionary,delta: float) -> void:
	var body: Node3D = bug.body
	var dragon: bool = bug.dragon
	bug.clock += delta
	var t: float = minf(1.,bug.clock/bug.span)
	var close := body.position.distance_to(walker.eye-Vector3.UP*.5)<.9
	var resting: bool = t>=1. and bug.sat
	if t>=1.:
		bug.wait -= delta
		if bug.wait<0. or close:
			leave(bug)
			t = 0.
			resting = false
	var went := smoothstep(0.,1.,t) if dragon else t
	var at: Vector3 = (bug.from as Vector3).lerp(bug.to,went)
	var way: Vector3 = bug.to-bug.from
	var now: float = bug.clock+bug.seed
	if not resting:
		# 떠날 때와 앉을 때는 흔들림이 없다
		var loose := smoothstep(0.,.15,t)*(1.-smoothstep(.85,1.,t)) if bug.sat else 1.
		if dragon:
			at += Vector3(sin(now*1.7),.6*sin(now*2.3+1.),cos(now*1.4))*.035*loose
		else:
			at += Vector3(.16*sin(now*2.1)+.07*sin(now*5.3),.10*sin(now*6.1)+.07*sin(now*2.7),.16*cos(now*1.7))*loose
		# 두 자리 사이에 턱이 있으면 그 위로 넘어간다
		var ground := walker.height_at(Vector2(at.x,at.z))
		if is_finite(ground):
			at.y = maxf(at.y,ground+.05)
	var step := at-body.position
	body.position = body.position.lerp(at,1.-exp(-14.*delta))
	if not resting:
		var below := walker.height_at(Vector2(body.position.x,body.position.z))
		if is_finite(below):
			body.position.y = maxf(body.position.y,below+.01)
	if not resting and (not dragon or t<1.):
		var heading := way if dragon else step
		if Vector2(heading.x,heading.z).length()>(.05 if dragon else .002):
			var yaw := lerp_angle(body.rotation.y,atan2(-heading.x,-heading.z),1.-exp(-(9. if dragon else 5.)*delta))
			body.rotation.y = yaw
	# 앉은 잠자리는 날개를 펴고, 앉은 나비는 접어 세운다
	var lift: float = (-.12 if dragon else 1.38) if resting else (.08 if dragon else .42)
	var swing: float = (0. if dragon else .1) if resting else (.42 if dragon else .95)
	bug.lift = lerpf(bug.lift,lift,1.-exp(-9.*delta))
	bug.swing = lerpf(bug.swing,swing,1.-exp(-9.*delta))
	bug.beat = fposmod(bug.beat+delta*((1.4 if resting else (150. if dragon else 52.))),TAU)
	var paint: ShaderMaterial = bug.paint
	paint.set_shader_parameter("phase",bug.beat)
	paint.set_shader_parameter("lift",bug.lift)
	paint.set_shader_parameter("swing",bug.swing)

func leave(bug: Dictionary) -> void:
	bug.from = bug.body.position
	for attempt in 8:
		bug.to = somewhere(bug)
		if bug.to.distance_to(walker.eye-Vector3.UP*.5)<1.3:
			continue
		if Footing.open(walker,bug.from-Vector3.UP*(bug.from.y-walker.height_at(Vector2(bug.from.x,bug.from.z))),bug.to,.3,.4):
			break
	bug.clock = 0.
	bug.span = maxf(.3,bug.from.distance_to(bug.to)/(3.4 if bug.dragon else .75))
	bug.wait = rng.randf_range(4.,11.) if bug.sat else (rng.randf_range(.5,3.) if bug.dragon else 0.)
