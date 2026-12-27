class_name HareSeeker extends Node3D
## 손전등을 들고 골목을 오가며 찾는 사람. 앞을 비추는 쪽만 본다. 옆으로 비켜 숨으면 지나친다.
signal caught
const WALK := 1.25
var body: HareBody
var way := PackedVector3Array()
var person: HareStoryPerson
var light: SpotLight3D
var gone := 0.
var heading := -1.
var pause := 0.
var seen := 0.
var awake := false
## 여러 번 들키면 눈이 어두워진다.
var dim := 1.
var turned := Callable()

func _ready() -> void:
	person = HareStoryPerson.make("officer")
	add_child(person)
	light = SpotLight3D.new()
	light.light_color = Color(.9,.95,1.)
	light.light_energy = 6.
	light.spot_range = 12.
	light.spot_angle = 26.
	light.shadow_enabled = true
	light.position = Vector3(.2,1.15,.3)
	light.rotation = Vector3(-.08,PI,0)
	add_child(light)
	person.player.play("Walk_Loop")
	stop()

func length() -> float:
	var sum := 0.
	for i in range(way.size()-1):
		sum += way[i].distance_to(way[i+1])
	return sum

func at(s: float) -> Array:
	for i in range(way.size()-1):
		var part := way[i].distance_to(way[i+1])
		if s<=part or i==way.size()-2:
			return [way[i].lerp(way[i+1],clampf(s/part,0.,1.)),(way[i+1]-way[i]).normalized()]
		s -= part
	return []

func start() -> void:
	awake = true
	visible = true
	gone = length()
	heading = -1.
	pause = 1.
	seen = 0.
	stand(1.)

func stop() -> void:
	awake = false
	visible = false

func stand(dt: float) -> void:
	var spot := at(gone)
	global_position = spot[0]
	var goal: Vector3 = spot[1]*heading
	rotation.y = lerp_angle(rotation.y,atan2(goal.x,goal.z),1.-exp(-5.*dt) if dt<1. else 1.)

func _physics_process(dt: float) -> void:
	if not awake:
		return
	if pause>0.:
		pause -= dt
		# 멈춰 서서 둘러본다.
		rotation.y += sin(pause*2.2)*dt*.6
		person.player.current_animation = "Idle_Loop"
	else:
		person.player.current_animation = "Walk_Loop"
		gone += heading*WALK*dt
		if gone<=0. or gone>=length():
			gone = clampf(gone,0.,length())
			heading = -heading
			pause = 6. if gone<=0. else 2.6
			if turned.is_valid():
				turned.call(heading)
		stand(dt)
	person.player.advance(dt)
	watch(dt)

func watch(dt: float) -> void:
	var eye := global_position+Vector3.UP*1.5
	var chest := body.global_position+Vector3.UP*minf(body.tall()*.7,1.1)
	var by := chest-eye
	var far := by.length()
	var front := global_basis.z
	var sight := (7.5 if body.pose==HareBody.Pose.STAND else 5.)*dim
	var clear := far<sight and front.dot(by.normalized())>.6 or far<.75
	if clear:
		var ask := PhysicsRayQueryParameters3D.create(eye,chest,1,[body.get_rid()])
		clear = get_world_3d().direct_space_state.intersect_ray(ask).is_empty()
	seen = clampf(seen+(dt*(1.6 if far<4. else 1.) if clear else -dt),0.,1.)
	if seen>.75:
		seen = 0.
		awake = false
		caught.emit()
