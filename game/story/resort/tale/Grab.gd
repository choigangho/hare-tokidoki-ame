class_name HareResortGrab extends RefCounted
## 불 꺼진 볼풀을 건너는데 공 밑에 누운 직원이 발목을 잡는다. 뿌리치면 통까지 기어서 따라온다.
## 그는 몸이 지나간 자리를 그대로 밟는다. 붙잡히면 볼풀 앞에서 다시 한다.
const EDGE := Vector3(3.3,.05,4.7)
const LOW := HarePlayroom.PIT
var t: HareResortTale
var man: HareTaleMate
var face: OmniLight3D
## 0 숨어 있음, 1 잡음, 2 쫓음, 3 끝
var state := 0
var trail: Array[Vector3] = []
var walked := 0.
var pulls := 0
var since := 0.
var spoke := 0.
var rustle := 0.
var lines := ["손님.","방에서 기다리셔야죠.","거기 좁아요, 손님."]

func _init(tale: HareResortTale) -> void:
	t = tale
	man = t.mate("keeper","grabber")
	man.hide()

func here() -> Vector3:
	return t.body.global_position-t.ROOM

func step(dt: float) -> void:
	var p := here()
	match state:
		0:
			if p.x>LOW.position.x+.5 and p.x<LOW.end.x-.2 and p.z<2.35 and p.z>.4 and p.y<.5:
				take(p)
		1:
			hold_on(dt)
		2:
			follow(dt,p)

func take(p: Vector3) -> void:
	state = 1
	pulls = 0
	since = t.clock
	var back := Vector3(sin(t.body.look.x),0,cos(t.body.look.x))
	var at := t.ROOM+p+back*.72
	at.x = clampf(at.x,LOW.position.x+.35,LOW.end.x-.35)
	at.z = minf(at.z,LOW.end.y-.4)
	at.y = HareResort.KIDS+.05
	man.stand(at,rad_to_deg(atan2(-back.x,-back.z)),"Crouch_Idle_Loop")
	# 공을 헤치고 솟는다.
	man.acting.path = [[t.clock,at-Vector3(0,1.05,0),man.yaw()],[t.clock+.35,at-Vector3(0,.7,0),man.yaw()],[t.clock+1.5,at,man.yaw()]]
	man.acting.bend = {"spine_01":[[0.,Vector3(22,0,0)]],"neck_01":[[0.,Vector3(-34,0,0)]]}
	man.watch(func() -> Vector3: return t.body.camera.global_position)
	man.acting.hold.r = [[-1.,1e9,.01,func(_n: float) -> Vector3: return t.body.global_position+Vector3(0,.13,0)]]
	t.body.busy = 1e6
	t.goal = "발을 뺀다"
	t.why = ""
	t.beacon = Vector3.INF
	for i in 5:
		HareStoryBank.play(t,"ball",5.-i,t.body.global_position,.8+i*.08)
	HareStoryBank.play(t,"ball_burst",0.,at)
	HareStoryBank.play(t,"breath_in",6.)
	t.body.kick_speed += Vector2(3.,1.)
	# 누군지 첫눈에 보이게 얼굴을 비추고 먼저 말을 건다.
	if not is_instance_valid(face):
		face = t.resort.lamp(at,1.7,1.5,Color(1.,.86,.7))
		t.things.append(face)
	face.visible = true
	t.murmur("지배인","손님. 영업 끝났습니다.")

func hold_on(dt: float) -> void:
	# 놀라 내려다본다.
	var turned := t.clock-since
	face.global_position = man.acting.spot("Head")+(t.body.camera.global_position-man.acting.spot("Head")).normalized()*.42+Vector3(0,.12,0)
	if turned<.7:
		var way := man.at()-t.body.global_position
		t.body.look.x = lerp_angle(t.body.look.x,atan2(-way.x,-way.z),dt*7.)
		t.body.look.y = lerpf(t.body.look.y,-.68,dt*7.)
	t.guide.hint = "E  발을 뺀다"
	if turned>.5 and t.body.tapped(KEY_E):
		pulls += 1
		t.body.kick_speed += Vector2(1.6,.8*(1. if pulls%2 else -1.))
		HareStoryBank.play(t,"ball",3.,t.body.global_position)
		HareStoryBank.play(t,"cloth",4.)
	if pulls>=4:
		loose()
	elif turned>7.:
		caught()

func loose() -> void:
	state = 2
	face.visible = false
	t.guide.hint = ""
	t.body.busy = 0.
	t.goal = "통으로 도망친다"
	man.acting.hold.r = []
	trail = [man.at(),t.body.global_position]
	since = t.clock
	spoke = t.clock+.6
	walked = 0.

func follow(dt: float,p: Vector3) -> void:
	var foot := t.body.global_position
	if trail[-1].distance_to(foot)>.12:
		trail.append(foot)
	var pipe := t.resort.playroom.pipe
	if pipe.inside(t.body.middle()) and pipe.along(t.body.middle())>1.3:
		give_up()
		return
	# 놀이방 밖으로 달아나면 더 쫓지 않는다. 다시 들어오면 또 거기 있다.
	if p.z>9. or absf(p.y)>4.:
		state = 0
		man.hide()
		return
	if t.clock-since<.5:
		t.body.look.y = lerpf(t.body.look.y,-.05,dt*8.)
	# 공을 헤치고 일어나는 동안은 못 따라온다.
	if t.clock-since>1.3:
		# 가까우면 구멍에 걸려 더디고, 멀어지면 서두른다. 멈춰 서 있으면 잡힌다.
		var pace := lerpf(.38,1.7,clampf((man.at().distance_to(foot)-.8)/2.6,0.,1.))
		var left := pace*dt
		var at := trail[0]
		while left>0. and trail.size()>1:
			var gap := trail[1]-at
			if gap.length()<=left:
				left -= gap.length()
				trail.pop_front()
				at = trail[0]
			else:
				at += gap.normalized()*left
				trail[0] = at
				left = 0.
		walked += pace*dt
		var ahead := trail[mini(4,trail.size()-1)]-at
		var yaw := rad_to_deg(atan2(ahead.x,ahead.z)) if ahead.length()>.05 else man.yaw()
		yaw = rad_to_deg(lerp_angle(deg_to_rad(man.yaw()),deg_to_rad(yaw),minf(1.,dt*6.)))
		man.acting.path = [[man.now,at,yaw]]
		man.play("Crouch_Fwd_Loop",.95)
		rustle -= dt
		if rustle<0.:
			rustle = randf_range(.42,.62)
			HareStoryBank.play(t,"step_mat" if absf(at.z-t.ROOM.z)>3.8 or at.x<t.ROOM.x+2.4 else "ball",2.,at,.85)
	if t.clock>spoke:
		spoke = t.clock+4.6
		t.murmur("지배인",lines[0])
		lines.append(lines.pop_front())
	if t.clock-since>2.2 and man.at().distance_to(foot)<.5:
		caught()

func give_up() -> void:
	state = 3
	man.hide()
	# 통 어귀에 쭈그려 앉아 들여다본다. 들어오지는 않는다.
	man.stand(t.ROOM+Vector3(-6.6,.0,.95),180.,"Crouch_Idle_Loop")
	man.watch(func() -> Vector3: return t.body.camera.global_position)
	t.murmur("지배인","조심히 들어가십시오. 조식은 일곱 시부터입니다.")

func caught() -> void:
	state = -1
	face.visible = false
	t.body.busy = 1e6
	t.guide.hint = ""
	HareStoryBank.play(t,"fall",3.)
	HareStoryBank.play(t,"ball",4.)
	await t.dark(.12)
	man.hide()
	await t.after(.9)
	t.put(t.ROOM+EDGE,0.)
	t.goal = "놀이방의 통으로 들어간다"
	state = 0
	t.body.busy = 0.
	await t.bright(.5)
