class_name HareRailway extends Node3D
## 역 쪽에서 오는 보통전철. 앞뒤 대차가 닿는 선로 두 점으로 각 칸의 방향을 잡는다.
const Sound := preload("res://world/railway/RailSound.gd")
const Car := preload("res://world/buildings/Local.gd")
const RailWalk := preload("res://world/districts/east/RailWalk.gd")
const SPEED := 11.5
const PERIOD := 108.
const CENTERS := [Vector3(190.13,3.69,-58.58),Vector3(304.37,4.97,-134.03)]
const ANGLES := [.62,.52]
const WIDTH := [4.52,1.52]
const DEPTH := [5.91,4.64]
# 참배길 경보등의 렌즈 여섯: 옆, 높이, 돌린 각, 켜지는 차례. tools/mesh/street_avenue.py의 LAMPS와 같다.
const LAMPS := [[-.27,3.12,0.,0],[.27,3.12,0.,1],[-.27,2.46,-58.,0],[.27,2.46,-58.,1],[-.27,3.12,180.,1],[.27,3.12,180.,0]]
# 전차선의 높이. 선로를 따라 잰 거리와 레일 윗면에서의 높이로, 마을을 세워 놓고 잰 값이다.
const WIRE := [Vector2(0,5.04),Vector2(718,5.05),Vector2(740,5.15),Vector2(762,5.17),Vector2(770,5.0),Vector2(808,4.),Vector2(854,4.),Vector2(884,4.86),Vector2(942,4.87),Vector2(954,4.98),Vector2(966,4.86),Vector2(980,5.24),Vector2(992,4.82),Vector2(1006,4.59),Vector2(1036,4.64),Vector2(1048,4.8)]
var cars: Array[Car] = []
var line := Curve3D.new()
var crossings := PackedFloat32Array()
var arms: Array[Node3D] = []
var lights: Array[Node3D] = []
var big_arms: Array[Node3D] = []
var big_rest: Array[Basis] = []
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
			var route := HareCrossing.route(rail)
			route.reverse()
			for p in route:
				line.add_point(p)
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
	var stand := Node3D.new()
	add_child(stand)
	stand.transform = Transform3D(basis_rail,CENTERS[i])
	for j in range(2):
		var lights_pair := Node3D.new()
		lights.append(lights_pair)
		stand.add_child(lights_pair)
	if i==0:
		# 큰길 건널목의 봉 넷과 경보등 넷은 Crossing.gd 의 자리를 쓴다.
		big_arms = HareCrossing.moving(self,lights)
		for arm in big_arms:
			big_rest.append(arm.basis)
		arms.append_array(big_arms.slice(0,2))
		return
	for sign_side: float in [-1.,1.]:
		var x: float = WIDTH[i]*sign_side
		var foot := Vector3(x,-.32*sign_side,DEPTH[i]*sign_side)
		# 참배길 쪽은 차단봉 받침이 따로 있어 경보등 기둥만 세운다. 큰길 쪽 것은 동쪽 차도로 조금 돌아선다.
		warning_post(i,stand,Transform3D(Basis(Vector3.UP,.5 if sign_side>0. else 0.),foot+Vector3.UP*.20))
		var arm := Node3D.new()
		stand.add_child(arm)
		arms.append(arm)
		# 참배길 건널목의 차단봉은 RailWalk.gd의 받침에서 길 폭만큼 내려온다.
		arm.position = stand.transform.affine_inverse()*(RailWalk.gate_feet()[0 if sign_side<0. else 1]+Vector3.UP*1.02)
		arm.rotation.y = atan2(RailWalk.AXIS.y,RailWalk.AXIS.x)-ANGLES[i]
		var pole := MeshInstance3D.new()
		pole.mesh = HareStreetProps.mesh("avenue_gate_arm")
		pole.transform = Transform3D(Basis(Vector3.UP,0. if sign_side<0. else PI),Vector3(0,0,-.25*sign_side))
		arm.add_child(pole)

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

func inside(i: int,point: Vector3) -> bool:
	if point.distance_squared_to(CENTERS[i])>115.:
		return false
	var local: Vector3 = (point-CENTERS[i]).rotated(Vector3.UP,-ANGLES[i])
	return absf(local.x)<WIDTH[i]+.42 and absf(local.z)<DEPTH[i]+.15

func blocks(at: Vector2) -> bool:
	# N314 남쪽 양옆 보호판은 차단기가 열렸을 때도 남는다.
	if at.distance_squared_to(Vector2(CENTERS[0].x,CENTERS[0].z))<130. and HareCrossing.by_guard(at):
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
		if i==0:
			HareCrossing.swing(big_arms,big_rest,1.-amount)
		for j in range(2):
			lights[2*i+j].visible = approach and j==int(blink*2.6)%2
			if i==0:
				continue
			var arm := arms[2*i+j]
			arm.rotation.z = (1.-amount)*(1.514 if j==0 else -1.514)
	var rolling := next>distance and dt>0.
	# 시간 재설정과 주기 끝에서는 맵 전체를 가로지르는 보간을 생략한다.
	previous_distance = distance if rolling and next-distance<=dt*SPEED+.001 else next
	distance = next
	for i in range(2):
		var at := distance-Car.LENGTH*i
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
		var at := front-Car.LENGTH*i
		var a := line.sample_baked(at-Car.BOGIE)
		var b := line.sample_baked(at+Car.BOGIE)
		var along := a.direction_to(b)
		var side := along.cross(Vector3.UP).normalized()
		car.transform = Transform3D(Basis(along,side.cross(along),side),(a+b)*.5)
		car.roll(line,at)
		car.reach(wire_height(at+Car.PIVOT.x))

static func wire_height(at: float) -> float:
	for i in range(1,WIRE.size()):
		if at<WIRE[i].x:
			return lerpf(WIRE[i-1].y,WIRE[i].y,clampf(inverse_lerp(WIRE[i-1].x,WIRE[i].x,at),0.,1.))
	return WIRE[-1].y
