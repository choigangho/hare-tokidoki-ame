extends HareStructure
## 식당과 공동주택 사이에서 녹나무 남쪽으로 굽어 나오는 흙길.
const PATH := [Vector2(230.63,-55.35),Vector2(231.37,-52.1),Vector2(232.56,-49.65),
		Vector2(233.60,-47.1),Vector2(234.38,-44.5),Vector2(235.,-42.8),Vector2(236.36,-39.8),
		Vector2(237.67,-37.3),Vector2(239.25,-35.39),Vector2(241,-35.1),Vector2(244.5,-33.8),
		Vector2(246.4,-33.91),Vector2(249,-32.8),Vector2(251.35,-31.16),Vector2(253,-30),
		Vector2(254.36,-28.24)]

# 비탈 아래에서 정류장 뒤 철책의 서쪽 끝을 돌아 보도에 붙는다.
const BANK := [PATH[-1],Vector2(255.,-26.94),Vector2(255.,-25.34),Vector2(255.,-21.86),
		Vector2(255.63,-20.49),Vector2(257.54,-18.66),Vector2(259.36,-17.52),
		Vector2(260.91,-16.32),Vector2(262.38,-14.43),Vector2(263.46,-13.31),
		Vector2(264.23,-12.45),Vector2(265.48,-13.02)]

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
		soil.set_shader_parameter("bank_path",PackedVector2Array(BANK))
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
	# 계단 입구는 비우고, 밧줄과 충돌선이 같은 두 줄의 기둥을 따른다.
	walker.shade_edge = rope([Vector2(249.,-26.41),Vector2(250.1,-26.41),
			Vector2(252.07,-26.41),Vector2(254.04,-26.41)],walker,plants)
	walker.shade_east = rope([Vector2(256.01,-26.41),Vector2(257.87,-26.54),
			Vector2(258.18,-28.43),Vector2(258.46,-30.32),Vector2(258.23,-32.21)],walker,plants)
	for i in range(23):
		var angle := i*2.4
		var p := Vector2(253.124,-31.528)+Vector2.from_angle(angle)*(.56+.24*sin(i*3.5))
		var y := walker.height_at(p)
		if is_finite(y):
			plants.append(["fern" if i%4==0 else "sedge",p.x,y-.035,p.y,.44+.18*sin(angle),angle])
	bank_flowers(plants,walker)
	vine_bed(walker)
	village.plant_groups(plants)
	finish_parts()

func rope(points: Array,walker: HareWalk,plants: Array) -> PackedVector2Array:
	var edge_line := PackedVector2Array()
	var previous := Vector3.ZERO
	for edge: Vector2 in points:
		var h := walker.height_at(edge)
		if not is_finite(h):
			continue
		var post := Vector3(edge.x,h,edge.y)
		piece(post+Vector3.UP*.18,Vector3(.105,.93,.105),CEMENT)
		piece(post+Vector3.UP*.53,Vector3(.112,.052,.112),IRON)
		edge_line.append(edge)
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
	return edge_line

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

func bank_flowers(plants: Array,walker: HareWalk) -> void:
	# 길 가장자리에서 바깥으로 갈수록 큰 포기를 섞는다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2561
	# 계단 옆 급경사는 보행 지도에서 빠지므로 양쪽 실제 흙 높이를 따른다.
	var roots := []
	for i in range(9):
		var west: float = [2.54,2.67,2.83,3.10,3.36,3.56,3.74,3.82,3.88][i]
		var east: float = [2.49,2.56,2.64,2.85,3.06,3.30,3.55,3.67,3.79][i]
		for j in range(5):
			var n := 22.+.5*i+.065*j
			var x := rng.randf_range(.93,1.34)
			plants.append(["sedge" if j%3 else "fern",255.-x,west-.04,-n,rng.randf_range(.48,.91),i+j])
			plants.append(["meadow" if j%3 else "foxtail",255.+x,east-.045,-n,rng.randf_range(.54,1.08),i-j])
		if i<4 or i==7:
			roots.append(Vector3(253.92,west,-22.-.5*i))
		if i>3:
			roots.append(Vector3(256.07,east,-22.-.5*i))
	for p: Vector3 in [Vector3(259.5,2.59,-20.5),Vector3(260.5,2.53,-20.),Vector3(261.5,2.44,-19.75),
			Vector3(257.,2.36,-15.),Vector3(257.43,2.37,-14.94),Vector3(258.,2.38,-14.5)]:
		plants.append(["ajisai",p.x,p.y-.06,p.z,rng.randf_range(.56,.93),rng.randf()*TAU])
		walker.pots.append(p)
	add_child(preload("res://world/nature/Daylily.gd").new().bank(plants,roots))
	for i in range(4,BANK.size()-1):
		var a: Vector2 = BANK[i-1]
		var b: Vector2 = BANK[i]
		var across := a.direction_to(b).orthogonal()
		for side: float in [-1.,1.]:
			var center := a.lerp(b,rng.randf())+across*side*rng.randf_range(1.24,2.05)
			for j in range(19):
				var p := center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.04,1.05)
				if (p-a).dot(across)*side<.86 or p.y> -13.9 or p.x>263.13:
					continue
				var h := walker.height_at(p)
				if not is_finite(h):
					continue
				var kind: String = ["meadow","sedge","foxtail","meadow","fern"][j%5]
				plants.append([kind,p.x,h-.046,p.y,rng.randf_range(.48,1.14),rng.randf()*TAU])

func vine_bed(walker: HareWalk) -> void:
	var bed := HareGlory.new()
	bed.position = Vector3(255.08,2.38,-15.15)
	bed.rotation.y = 2.*PI/3.
	add_child(bed)
	bed.leaves.rng.seed = 2561
	bed.piece(Vector3(0,.04,0),Vector3(3.39,.21,.55),bed.SOIL)
	for side: float in [-1.,1.]:
		bed.piece(Vector3(0,.03,side*.295),Vector3(3.5,.31,.046),bed.WOOD)
		bed.piece(Vector3(side*1.71,.03,0),Vector3(.056,.31,.56),bed.WOOD)
	for i in range(5):
		var x := (i-2)*.82
		bed.span(Vector3(x,-.06,.13),Vector3(x,1.72,-.05),.041,.041,bed.WOOD)
		for side: float in [-1.,1.]:
			walker.pots.append(bed.to_global(Vector3(x+side*.185,.07,.1)))
	for i in range(4):
		bed.piece(Vector3(0,.46+.39*i,.08-.039*i),Vector3(3.5,.026,.026),bed.WOOD)
	for i in range(14):
		var x := -1.56+i*.24
		bed.span(Vector3(x,.14,.11),Vector3(x,1.64,-.04),.009,.009,"c5b897")
		bed.climb(Vector3(x,.14,.12),1.09+.4*cos(i*.67),.1,i)
	bed.finish_vines()
	bed.finish_parts()
