class_name HareRailway extends Node3D
## 역 쪽에서 오는 보통열차. 앞뒤 대차가 닿는 선로 두 점으로 각 칸의 방향을 잡는다.
const Sound := preload("res://world/railway/RailSound.gd")
const Car := preload("res://world/buildings/Local.gd")
const Parts := preload("res://world/buildings/Structure.gd")
const GUARD_X := 6.81
const GUARD_Z := 6.16
const GUARD_LENGTH := 3.76
const RailWalk := preload("res://world/districts/east/RailWalk.gd")
const SPEED := 11.5
const PERIOD := 108.
const CENTERS := [Vector3(190.13,3.69,-58.58),Vector3(304.37,4.97,-134.03)]
const ANGLES := [.62,.52]
const WIDTH := [4.52,1.52]
const DEPTH := [5.91,4.64]
const SIGNALS := [Vector3(182.764,5.946,-60.16),Vector3(189.929,5.999,-65.259),
	Vector3(189.732,5.844,-51.602),Vector3(197.76,5.817,-57.314)]
# 참배길 경보등의 렌즈 여섯: 옆, 높이, 돌린 각, 켜지는 차례. tools/mesh/street_avenue.py의 LAMPS와 같다.
const LAMPS := [[-.27,3.12,0.,0],[.27,3.12,0.,1],[-.27,2.46,-58.,0],[.27,2.46,-58.,1],[-.27,3.12,180.,1],[.27,3.12,180.,0]]
var cars: Array[Car] = []
var line := Curve3D.new()
var crossings := PackedFloat32Array()
var arms: Array[Node3D] = []
var lights: Array[Node3D] = []
var closed := [false,false]
var bells: Array[AudioStreamPlayer3D] = []
var motors: Array[AudioStreamPlayer3D] = []
var distance := 0.
var previous_distance := 0.
var elapsed := 0.
var blink := 0.

func build(world: Dictionary) -> void:
	for rail: Dictionary in world.rails:
		if rail.id=="w741234082":
			for i in range(rail.pts.size()-1,-1,-1):
				var p: Array = rail.pts[i]
				line.add_point(Vector3(p[0],p[2]+.41,-p[1]))
	line.bake_interval = .25
	for i in range(2):
		var car := Car.new()
		add_child(car)
		cars.append(car)
		car.build(i==0)
		crossings.append(line.get_closest_offset(CENTERS[i]))
		crossing(i)
	if DisplayServer.get_name()!="headless" and "--shot" not in OS.get_cmdline_user_args():
		var bell := Sound.loop(true)
		var wheels := Sound.loop(false)
		for j in range(2):
			bells.append(Sound.source(self,bell,CENTERS[j]+Vector3.UP*2.))
			motors.append(Sound.source(cars[j],wheels,Vector3.UP*.62))
	elapsed = (crossings[0]-112.)/SPEED
	advance(0.,Vector3.ZERO)

func crossing(i: int) -> void:
	var basis_rail := Basis(Vector3.UP,ANGLES[i])
	var stand := Parts.new()
	add_child(stand)
	stand.transform = Transform3D(basis_rail,CENTERS[i])
	for j in range(2):
		var lights_pair := Node3D.new()
		lights.append(lights_pair)
		stand.add_child(lights_pair)
	for sign_side: float in [-1.,1.]:
		var x: float = WIDTH[i]*sign_side
		var foot := Vector3(x,0,DEPTH[i]*sign_side)
		if i==1:
			foot.y -= .32*sign_side
		var north_gate := i==0 and sign_side<0.
		if i==1:
			# 참배길 쪽은 차단봉 받침이 따로 있어 경보등 기둥만 세운다. 큰길 쪽 것은 동쪽 차도로 조금 돌아선다.
			warning_post(i,stand,Transform3D(Basis(Vector3.UP,.5 if sign_side>0. else 0.),foot+Vector3.UP*.20))
		else:
			stand.piece(foot+Vector3.UP*.41,Vector3(.32,1.46,.28),"e27c28" if north_gate else "cfa641")
			stand.piece(foot+Vector3.UP*1.098,Vector3(.36,.17,.32),"414640")
		if north_gate:
			for k in 4:
				stand.piece(foot+Vector3(0,.21+.221*k,-.145),Vector3(.35,.094,.014),"302e2b",Basis(Vector3.BACK,.52))
		var arm := Parts.new()
		stand.add_child(arm)
		arms.append(arm)
		arm.position = foot+Vector3(0,1.,-.18*sign_side)
		var count := 22
		var step: float = (WIDTH[i]*2-.18)/count
		if i==1:
			# 참배길 건널목의 차단봉은 RailWalk.gd의 받침에서 길 폭만큼 내려온다.
			arm.position = stand.transform.affine_inverse()*(RailWalk.gate_feet()[0 if sign_side<0. else 1]+Vector3.UP*1.02)
			arm.rotation.y = atan2(RailWalk.AXIS.y,RailWalk.AXIS.x)-ANGLES[i]
			var pole := MeshInstance3D.new()
			pole.mesh = HareStreetProps.mesh("avenue_gate_arm")
			pole.transform = Transform3D(Basis(Vector3.UP,0. if sign_side<0. else PI),Vector3(0,0,-.25*sign_side))
			arm.add_child(pole)
			count = 0
		for k in range(count):
			arm.piece(Vector3(-sign_side*(k+.5)*step,0,0),Vector3(step,.087,.081),"efbf36" if k%2==0 else "2a302e")
		arm.finish_parts()
	if i==0:
		for side: float in [-1.,1.]:
			var mid := Vector3(side*GUARD_X,-.07,GUARD_Z)
			stand.piece(mid+Vector3.DOWN*.23,Vector3(GUARD_LENGTH+.23,.22,.25),"ce9432")
			for dx: float in [-.87,.87]:
				stand.piece(mid+Vector3(dx,.07,0),Vector3(.09,.64,.09),"565552")
			stand.piece(mid+Vector3.UP*.236,Vector3(GUARD_LENGTH,.35,.14),"eac263")
			for k in 11:
				stand.piece(mid+Vector3((k-5)*.329,.236,0),Vector3(.159,.354,.156),"302e29",Basis(Vector3.BACK,-side*.51))
		for point: Vector3 in SIGNALS:
			var signal_at := stand.to_local(point)
			if point==SIGNALS[0]:
				# 경보기만 통로 위의 가로대 끝으로 뺀다. 차단봉 축과 열리는 폭은 그대로 둔다.
				var mount := signal_at
				signal_at += basis_rail.inverse()*Vector3(.42,.09,-1.38)
				stand.span(mount,signal_at,.073,.081,"363735")
				stand.span(mount-Vector3.UP*.65,signal_at,.055,.065,"363735")
				var lenses := {}
				for side: float in [-1.,1.]:
					stand.piece(signal_at+Vector3(side*.38,0,.105),Vector3(.34,.36,.095),"292426")
					stand.tube(lenses,signal_at+Vector3(side*.38,0,.043),.121,.036,"672828",0.,PI*.5)
				stand.finish_tubes(lenses,20)
			beacon(i,signal_at,.38)
			# 남쪽 두 곳은 기존 철도 모델에 교차판이 있어 점멸등만 맞춘다.
			if point==SIGNALS[2] or point==SIGNALS[3]:
				continue
			# 역 북쪽에서 선로 양편 경보등의 위치를 알리는 주황색 교차판.
			stand.piece(signal_at+Vector3.UP*.43,Vector3(.079,.83,.079),"514d43")
			for tilt: float in [-.65,.65]:
				var axes := Basis(Vector3.UP,-1.64)*Basis(Vector3.BACK,tilt)
				stand.piece(signal_at+Vector3.UP*.85,Vector3(1.28,.148,.075),"df8c2f",axes)
	stand.finish_parts()

func warning_post(i: int,stand: Node3D,at: Transform3D) -> void:
	var post := HareStreetProps.new()
	stand.add_child(post)
	post.put("avenue_crossing_light",at)
	post.finish()
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("ff381d")
	var lens := SphereMesh.new()
	lens.radius = .106
	lens.height = .212
	lens.radial_segments = 20
	lens.rings = 8
	for item: Array in LAMPS:
		var lamp := MeshInstance3D.new()
		lamp.mesh = lens
		lamp.material_override = red
		lamp.transform = at*Transform3D(Basis(Vector3.UP,deg_to_rad(item[2])),Vector3(item[0],item[1],0))*Transform3D(Basis.from_scale(Vector3(1,1,.42)),Vector3(0,0,.082))
		lights[2*i+int(item[3])].add_child(lamp)

func beacon(i: int,at: Vector3,spacing: float) -> void:
	for j in range(2):
		var lamp := MeshInstance3D.new()
		var lens := SphereMesh.new()
		lens.radius = .108
		lens.height = .216
		lens.radial_segments = 12
		lens.rings = 6
		lamp.mesh = lens
		lamp.position = at+Vector3.RIGHT*spacing*(2*j-1)
		var red := StandardMaterial3D.new()
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		red.albedo_color = Color("ff381d")
		lamp.material_override = red
		lights[2*i+j].add_child(lamp)

func inside(i: int,point: Vector3) -> bool:
	if point.distance_squared_to(CENTERS[i])>115.:
		return false
	var local: Vector3 = (point-CENTERS[i]).rotated(Vector3.UP,-ANGLES[i])
	return absf(local.x)<WIDTH[i]+.42 and absf(local.z)<DEPTH[i]+.15

func blocks(at: Vector2) -> bool:
	# N314 남쪽 양옆 보호판은 차단기가 열렸을 때도 남는다.
	var rel := at-Vector2(CENTERS[0].x,CENTERS[0].z)
	if rel.length_squared()<130.:
		var local := rel.rotated(ANGLES[0])
		if absf(absf(local.x)-GUARD_X)<GUARD_LENGTH*.5+.2 and absf(local.y-GUARD_Z)<.33:
			return true
	for i in range(2):
		if closed[i] and inside(i,Vector3(at.x,CENTERS[i].y,at.y)):
			return true
	return false

func advance(dt: float,eye: Vector3) -> void:
	elapsed = fmod(elapsed+dt,PERIOD)
	blink += dt
	var next := elapsed*SPEED
	for i in range(2):
		var gap := crossings[i]-next
		var approach := gap<86. and gap> -48.
		var occupied := inside(i,eye)
		closed[i] = approach and not occupied and gap<67.
		if occupied and gap<68. and gap>0.:
			next = crossings[i]-68.
			elapsed = next/SPEED
		if not bells.is_empty() and approach!=bells[i].playing:
			if approach:
				bells[i].play()
			else:
				bells[i].stop()
		var amount := (1.-smoothstep(43.,67.,gap))*(1.-smoothstep(40.,48.,-gap)) if closed[i] else 0.
		for j in range(2):
			lights[2*i+j].visible = approach and j==int(blink*2.6)%2
			var arm := arms[2*i+j]
			arm.rotation.z = (1.-amount)*(1.514 if j==0 else -1.514)
	var rolling := next>distance and dt>0.
	# 시간 재설정과 주기 끝에서는 맵 전체를 가로지르는 보간을 생략한다.
	previous_distance = distance if rolling and next-distance<=dt*SPEED+.001 else next
	distance = next
	for i in range(2):
		var at := distance-(Car.LENGTH+.36)*i
		var car := cars[i]
		car.visible = at>10. and at<line.get_baked_length()-10.
		if not motors.is_empty():
			var audible := car.visible and rolling
			if audible and not motors[i].playing:
				motors[i].play(.47*i)
			elif not audible and motors[i].playing:
				motors[i].stop()
	if dt==0.:
		present_cars(1.)

# 대차를 이은 직선이 곡선 선로에서 벗어나지 않도록 거리만 보간한다.
func present_cars(fraction: float) -> void:
	var front := lerpf(previous_distance,distance,fraction)
	for i in cars.size():
		var car := cars[i]
		if not car.visible:
			continue
		var at := front-(Car.LENGTH+.36)*i
		var a := line.sample_baked(at-6.09)
		var b := line.sample_baked(at+6.09)
		var along := a.direction_to(b)
		var side := along.cross(Vector3.UP).normalized()
		car.transform = Transform3D(Basis(along,side.cross(along),side),(a+b)*.5)
