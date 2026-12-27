class_name HareWalker extends RefCounted
## 땅을 디디며 걷는 사람 하나. 점들을 차례로 지나거나, 앞사람이 지나간 자리를 그대로 밟고 따라온다. 매 순간 step(dt) 을 부른다.
var mate: HareTaleMate
var home: HareTrek
var pos := Vector3.ZERO
var yaw := 0.
var pace := 0.
var points: Array[Vector3] = []
var lamp: SpotLight3D
## 손전등이 비추는 자리. 비우면 앞을 비춘다.
var aim := Vector3.INF
var surface := "dirt"
var walked := 0.
var idle := "Idle_Loop"
var arrived := Callable()

func _init(into: HareTrek,who: String,with_lamp := false) -> void:
	home = into
	mate = HareTaleMate.new(into,who)
	if with_lamp:
		lamp = SpotLight3D.new()
		lamp.light_color = Color(.92,.96,1.)
		lamp.light_energy = 5.
		lamp.spot_range = 13.
		lamp.spot_angle = 24.
		lamp.shadow_enabled = true
		lamp.visible = false
		into.add_child(lamp)

func stand(at: Vector3,turn := 0.,clip := "Idle_Loop") -> void:
	pos = at
	yaw = turn
	idle = clip
	points.clear()
	pace = 0.
	aim = Vector3.INF
	mate.stand(at,rad_to_deg(turn),clip)
	if lamp:
		lamp.visible = true

func gone() -> void:
	points.clear()
	mate.hide()
	if lamp:
		lamp.visible = false

func here() -> bool:
	return mate.who.visible

func go(way: Array,speed := 1.35,then := Callable()) -> void:
	points.assign(way)
	pace = speed
	arrived = then

func eyes() -> Vector3:
	return pos+Vector3.UP*1.55*mate.who.scale.y

func step(dt: float) -> void:
	if not here():
		return
	var moving := not points.is_empty()
	var left := pace*dt
	while left>0. and not points.is_empty():
		var by := (points[0]-pos)*Vector3(1,0,1)
		var far := by.length()
		if far<=left:
			pos = Vector3(points[0].x,pos.y,points[0].z)
			left -= far
			points.pop_front()
			continue
		pos += by/far*left
		yaw = lerp_angle(yaw,atan2(by.x,by.z),1.-exp(-9.*dt))
		left = 0.
	if moving:
		var found := home.body.ray(pos+Vector3.UP*.9,pos+Vector3.DOWN*1.6)
		if found:
			pos.y = lerpf(pos.y,found.position.y,1.-exp(-14.*dt))
		walked += pace*dt
		if walked>(.68 if pace<2.4 else 1.05):
			walked = 0.
			HareStoryBank.play(home,"step_"+surface,-7. if pace<2.4 else 0.,pos)
	mate.now += dt
	var clip := idle if not moving else ("Jog_Fwd_Loop" if pace>2.4 else "Walk_Loop")
	mate.play(clip,clampf(pace/(3.1 if pace>2.4 else 1.3),.7,1.6) if moving else 1.,.22)
	if mate.acting.clips.size()>3:
		mate.acting.clips = mate.acting.clips.slice(-2)
	mate.acting.path = [[mate.now,pos,rad_to_deg(yaw)]]
	mate.acting.pose(mate.now)
	if lamp:
		var way := Vector3(sin(yaw),0,cos(yaw))
		lamp.global_position = pos+Vector3.UP*1.18+way*.32+Vector3(way.z,0,-way.x)*-.18
		var to := aim if aim.is_finite() else pos+way*6.+Vector3.UP*.35
		var goal := Basis.looking_at(to-lamp.global_position).get_rotation_quaternion()
		lamp.quaternion = lamp.quaternion.slerp(goal,1.-exp(-5.*dt))
	if moving and points.is_empty() and arrived.is_valid():
		var what := arrived
		arrived = Callable()
		what.call()
