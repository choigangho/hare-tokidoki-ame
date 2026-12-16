extends HareStructure
## 식당과 공동주택 사이에서 녹나무 남쪽으로 굽어 나오는 흙길.
const PATH := [Vector2(230.63,-55.35),Vector2(231.37,-52.1),Vector2(232.56,-49.65),
		Vector2(233.60,-47.1),Vector2(234.38,-44.5),Vector2(235.,-42.8),Vector2(236.36,-39.8),
		Vector2(237.67,-37.3),Vector2(239.25,-35.39),Vector2(241,-35.1),Vector2(244.5,-33.8),
		Vector2(246.4,-33.91),Vector2(249,-32.8),Vector2(251.35,-31.16),Vector2(253,-30),
		Vector2(254.36,-28.24)]

const SEAT := Vector3(251.28,3.86,-28.02)
const FRAME := Basis(Vector3.UP,.68)
const REST := SEAT+FRAME.z*.075+Vector3.UP*1.25
const VIEW := REST+Vector3(15.,-1.24,13.)
const IRON := "4c5b59"
const CEMENT := "99988d"
const TREAD := .33
const GARDEN := Rect2(233.56,-45.35,1.86,1.26)
const GROVE := Rect2(246.06,-34.42,1.15,.97)
var concrete: Texture2D
var wood: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CEMENT or tint in ["946c4c","a67e58"]:
		mat.albedo_texture = concrete if tint==CEMENT else wood
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color = Color(.91,.91,.87) if tint==CEMENT else Color(tint).lightened(.45)
	return mat

static func by_seat(eye: Vector3) -> bool:
	var local := (eye-SEAT)*FRAME
	return absf(local.x)<1.1 and absf(local.y-1.56)<.36 and local.z>.26 and local.z<1.22

static func floor_at(at: Vector2,h: float) -> float:
	if not is_finite(h):
		return h
	if GARDEN.has_point(at):
		return 3.32 if at.y>GARDEN.position.y+TREAD else 3.18
	if GROVE.has_point(at):
		return 3.26 if at.x>GROVE.position.x+TREAD else 3.15
	return h

func threshold(area: Rect2,side: bool) -> void:
	var frame := Basis(Vector3.UP,PI/2 if side else 0.)
	var origin := Vector3(area.position.x,0,area.end.y if side else area.position.y)
	var width := area.size.y if side else area.size.x
	var depth := area.size.x if side else area.size.y
	for i in range(3):
		for j in range(2):
			var top := ([3.15,3.26] if side else [3.18,3.32])[j] as float
			var length := TREAD if j==0 else depth-TREAD
			var at := Vector3(width*(i+.5)/3.,top-.225,length*.5+j*TREAD)
			piece(origin+frame*at,Vector3(width/3.-.006,.45,length-.004),CEMENT,frame)


func build(village: HareDistricts,walker: HareWalk) -> void:
	concrete = village.surface_texture("Concrete048")
	wood = village.surface_texture("Wood098")
	threshold(GARDEN,false)
	threshold(GROVE,true)
	var soil := village.materials.get("Soil") as ShaderMaterial
	if soil:
		soil.set_shader_parameter("tree_lane",PackedVector2Array(PATH))
	# 실외기의 두 받침발 아래로 비탈이 떨어지는 곳.
	var along := Vector3(-1.53,0,-5.14).normalized()
	var wall := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var base := Vector3(232.14,3.2,-32.95)+wall*Vector3(2.15,-.111,.235)
	piece(base,Vector3(1.05,.61,.49),CEMENT,wall)
	for side: float in [-.32,.32]:
		walker.pots.append(base+along*side)
	# B2561 옹벽 갓돌의 바깥 변. 흙에 묻히는 지점까지 윗면 경사를 그대로 잇는다.
	var start := Vector3(251.624,3.192,-20.987)
	var end := Vector3(250.952,3.442,-22.846)
	var run := end-start
	var inward := run.cross(Vector3.UP).normalized()*-1.
	var support := Basis(run.normalized(),Vector3.UP,inward)
	piece((start+end)*.5+inward*.083-Vector3.UP*.414,Vector3(run.length(),.81,.16),CEMENT,support)
	bench(walker)
	var plants := [["sedge",251.981,2.59,-21.116,.69,1.2],["fern",251.82,2.75,-21.562,.67,.5],
			["sedge",251.65,2.89,-22.03,.84,2.2],["meadow",251.48,3.16,-22.5,.7,1.74]]
	for i in range(48):
		var p := Vector2(232.9+.7*sin(i*2.4),-43.75+i*.101)
		if i>=27:
			p = Vector2(247.48+.24*sin(i*2.4),-32.76+(i-27)*.14)
		var y := walker.height_at(p)
		if is_finite(y):
			plants.append([["meadow","sedge","fern"][i%3],p.x,y-.035,p.y,.58+.23*cos(i*1.4),i*2.4])
	var previous := Vector3.ZERO
	# 둔덕 끝에 낮게 늘어진 밧줄. 기둥은 각 자리의 실제 보행면에 맞춘다.
	for edge: Vector2 in [Vector2(249.,-26.41),Vector2(250.1,-26.41),Vector2(252.07,-26.41),
			Vector2(254.04,-26.41),Vector2(256.01,-26.41),Vector2(257.87,-26.54),
			Vector2(258.18,-28.43),Vector2(258.46,-30.32),Vector2(258.23,-32.21)]:
		var h := walker.height_at(edge)
		if not is_finite(h):
			continue
		var post := Vector3(edge.x,h,edge.y)
		piece(post+Vector3.UP*.18,Vector3(.105,.93,.105),CEMENT)
		piece(post+Vector3.UP*.53,Vector3(.112,.052,.112),IRON)
		walker.shade_edge.append(edge)
		if previous!=Vector3.ZERO:
			var last := previous+Vector3.UP*.53
			for j in range(1,9):
				var t := j/8.
				var foot := previous.lerp(post,t)
				var knot := foot+Vector3.UP*(.53-.48*t*(1.-t))
				span(last,knot,.021,.021,"796a4d")
				last = knot
				var p := Vector2(foot.x,foot.z)+Vector2(sin(j*2.3),cos(j*4.1))*.23
				var y := walker.height_at(p)
				if is_finite(y):
					plants.append([["sedge","foxtail","meadow"][j%3],p.x,y-.04,p.y,.68+.24*sin(p.x*5.),j*2.4])
		previous = post
	for i in range(23):
		var angle := i*2.4
		var p := Vector2(253.124,-31.528)+Vector2.from_angle(angle)*(.56+.24*sin(i*3.5))
		var y := walker.height_at(p)
		if is_finite(y):
			plants.append(["fern" if i%4==0 else "sedge",p.x,y-.035,p.y,.44+.18*sin(angle),angle])
	village.plant_groups(plants)
	finish_parts()

func bench(walker: HareWalk) -> void:
	var frame := FRAME
	for side: float in [-.68,.68]:
		var foot := SEAT+frame.x*side
		piece(foot-Vector3.UP*.11,Vector3(.18,.6,.58),CEMENT,frame)
		piece(foot+Vector3.UP*.27,Vector3(.084,.24,.34),IRON,frame)
		piece(foot+Vector3.UP*.38,Vector3(.085,.064,.49),IRON,frame)
		span(foot-frame.z*.16+Vector3.UP*.38,foot-frame.z*.29+Vector3.UP*.91,.06,.045,IRON)
	for i in range(4):
		piece(SEAT+frame*Vector3(0,.435,(i-1.5)*.12),Vector3(1.85,.046,.109),"946c4c" if i%2 else "a67e58",frame)
	for i in range(2):
		piece(SEAT+frame*Vector3(0,.696+i*.155,-.194-i*.038),Vector3(1.85,.14,.042),"946c4c",frame.rotated(frame.x,-.24))
	for i in range(-2,3):
		walker.pots.append(SEAT+frame.x*i*.39)
