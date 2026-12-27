class_name HareBareHands extends HareTrek
## 사람들이 떠난 신사 마당. 뿌리 틈에서 기어 나와 갓 메운 자리를 맨손으로 판다. 세 번 파면 두 사람이 나오고, 그때는 등 뒤에 사람들이 서 있다.
## 켜기: Godot --path game res://story/below/Dig.tscn
## 한 번 누르면 세 번씩 긁어낸다. [메워진 정도, 안내]
const TURNS := [[.7,"맨손으로 파기"],[.36,"더 깊이 파기"],[.03,"마저 파기"]]
var shrine := HareShrine.new()
var mother: HareStoryPerson
var child: HareStoryPerson
var digging := false
var turns := 0
var stroking := false
## 손을 뗐다가 다시 눌러야 다음 동작으로 친다.
var ready_key := false
var crowd: Array[HareWalker] = []
var spade: HareRough
var shoe: HareRough
var lid: StaticBody3D

func build() -> void:
	air.background_color = Color.BLACK
	air.fog_light_color = Color(.035,.032,.03)
	air.fog_density = .02
	air.ambient_light_color = Color(.55,.58,.66)
	air.ambient_light_energy = .22
	add_child(shrine)
	shrine.fill = 1.
	lid = StaticBody3D.new()
	lid.set_meta("surface","dirt")
	var hull := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(HareShrine.PIT.x+.4,1.2,HareShrine.PIT.z+.4)
	hull.shape = block
	hull.position.y = -.5
	lid.add_child(hull)
	add_child(lid)
	mother = laid("mother",Vector3(.12,-.96,-.27),PI/2.)
	child = laid("child",Vector3(-.1,-.96,.33),-PI/2.)
	# 배와 다리 위에 덜 걷힌 흙. 몸은 이어져 보인다.
	hump(form,Vector3(.42,-.98,-.3),.32,.3,"soil")
	hump(form,Vector3(-.5,-.98,.3),.22,.24,"soil")

# 반듯이 누운 몸. 머리가 way 쪽을 본다.
func laid(who: String,at: Vector3,way: float) -> HareStoryPerson:
	var one := HareStoryPerson.make(who)
	add_child(one)
	one.player.play("Idle_Loop")
	one.player.seek(0.,true)
	one.face(0.,1.)
	var tall := 1.7*one.scale.x
	var small := one.scale
	one.basis = Basis(Vector3.UP,way)*Basis(Vector3.RIGHT,-PI/2.)
	one.scale = small
	one.set_every("mud",.95)
	one.position = at+one.basis.y.normalized()*-tall*.5+Vector3.UP*.08
	return one

func prepare() -> void:
	torch.visible = false
	halo.visible = false
	for who: String in ["boss","staff","officer"]:
		crowd.append(HareWalker.new(self,who,who=="boss"))
	spade = piece(Vector3(0,-6.,0),func(into: HareRough) -> void:
		into.stick("wood",Vector3(0,.3,0),Vector3(0,1.2,0),.035,.035,false)
		into.box("iron",Vector3(-.12,0,-.015),Vector3(.12,.32,.015),false))
	stages = [
		{"name":"nest","goal":"뿌리를 젖히고 마당으로 나간다","why":"다들 갔다. 아내와 하루가 저 흙 밑에 있다","at":HareShrine.NEST+Vector3.UP*.04,"yaw":0.,"beacon":Vector3(0,.7,7.7)},
		{"name":"mound","goal":"아내와 하루를 파낸다","why":"묻은 지 얼마 안 됐다","at":HareShrine.OUT+Vector3.UP*.04,"yaw":0.,"beacon":Vector3(0,.5,0),"ready":shrine.clear_way},
	]
	zone(Vector3(-3,-.2,5.),Vector3(3,3,7.5),func() -> void: reach("mound"))
	thing(Vector3(0,.7,7.8),"뿌리 젖히기",part_roots,1.7,func() -> bool: return stage==0 and shrine.bars.visible)
	thing(Vector3(0,.15,0),TURNS[0][1],kneel,2.2,func() -> bool: return stage==1 and not digging)

func part_roots() -> void:
	body.sound.play_made("tear",.6,1.3)
	work(1.3,func(t: float) -> void:
		var wide := .06+.22*smoothstep(.2,.9,t)
		body.figure.grasp = [Vector3(-wide,.72,7.72),Vector3(wide,.72,7.72)]
		shrine.bars.scale.x = 1.+1.6*smoothstep(.2,1.,t),shrine.clear_way,.5)

# 가장자리에 무릎을 꿇는다. 다 팔 때까지 일어서지 않는다.
func kneel() -> void:
	digging = true
	beacon = Vector3.INF
	var from := body.global_position
	var side := signf(from.z) if absf(from.z)>.3 else 1.
	var to := Vector3(clampf(from.x,-.5,.5),.02,side*1.18)
	var goal_yaw := 0. if side>0. else PI
	var turn := wrapf(goal_yaw-body.look.x,-PI,PI)
	var start := body.look
	stroking = true
	work(.9,func(t: float) -> void:
		var k := smoothstep(0.,1.,t)
		body.global_position = from.lerp(to,k)
		body.look = start.lerp(Vector2(start.x+turn,-.95),k),dig_on,.5)

func step(dt: float) -> void:
	for one in crowd:
		one.step(dt)
	if not digging or over:
		return
	body.busy = maxf(body.busy,.2)
	body.bend = move_toward(body.bend,1.,dt*3.)
	if stroking:
		return
	guide.hint = "E  "+str(TURNS[turns][1])
	if Input.is_physical_key_pressed(KEY_E):
		if ready_key:
			dig_on()
	else:
		ready_key = true


func dig_on() -> void:
	stroking = true
	ready_key = false
	guide.hint = ""
	var from := shrine.fill
	var to: float = TURNS[turns][0]
	if turns==1:
		come()
	for i in range(3):
		await stroke(lerpf(from,to,i/3.),lerpf(from,to,(i+1)/3.),1.1-.12*turns)
		if not is_inside_tree() or over:
			return
	body.figure.grasp = []
	turns += 1
	match turns:
		1:
			say("하루야. 아빠 왔어.",0.,"나")
			stroking = false
		2:
			HareStoryBank.play(self,"cloth",0.,Vector3(0,-.4,0))
			# 흙 위로 작은 신발 코가 나와 있다.
			shoe = piece(Vector3(-.42,-.57,.3),func(into: HareRough) -> void:
				into.root("red",PackedVector3Array([Vector3(0,-.1,0),Vector3(.01,.02,0),Vector3(.0,.09,.01)]),PackedFloat32Array([.05,.05,.035]),false)
				into.box("white",Vector3(-.065,-.1,-.045),Vector3(-.04,.09,.045),false))
			shoe.scale = Vector3.ONE*1.5
			say("…신발. 하루 거다.",0.,"나")
			stroking = false
		3:
			found()

func stroke(from: float,to: float,quick: float) -> void:
	var ahead := -signf(body.global_position.z)
	var at := Vector3(body.global_position.x*.6,0,-ahead*.42)
	body.sound.play_made("dig_hand",.6,1.)
	body.busy = quick+.2
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		shrine.fill = lerpf(from,to,smoothstep(.2,.9,t))
		at.y = maxf(-.62,-HareShrine.PIT.y+HareShrine.PIT.y*shrine.fill+.1)
		scrape(at,t,.13)
		body.look.y = lerpf(body.look.y,-1.05-.1*sin(t*TAU*2.),.1),0.,1.,quick)
	await tween.finished

# 등 뒤로 셋이 걸어와 선다. 등불이 흙을 비춰 손 밑이 밝아진다.
func come() -> void:
	var side := signf(body.global_position.z)
	for i in range(3):
		crowd[i].stand(Vector3(6.4+i*.7,0,side*(4.2+i*.5)),-PI*.5)
		crowd[i].go([Vector3([0.,-.95,1.][i],0,side*[3.,3.3,3.4][i])],1.25,func() -> void: crowd[i].yaw = PI if side>0. else 0.)
	crowd[0].aim = Vector3(0,-.3,0)

func found() -> void:
	goal = ""
	why = ""
	body.busy = 60.
	hush_air(1.)
	shoe.visible = false
	child.face(0.,0.)
	await pause(1.2)
	say("…아빠?",0.,"하루")
	await tell.quiet()
	await pause(.8)
	say("다 파셨어요?",0.,"뒤에서")
	await pause(.9)
	# 고개가 천천히 돌아간다.
	digging = false
	var side := signf(body.global_position.z)
	var way := (crowd[0].eyes()-body.now.origin)
	var goal_look := Vector2(body.look.x+wrapf(atan2(-way.x,-way.z)-body.look.x,-PI,PI),.2)
	crowd[0].aim = Vector3(body.global_position.x,.5,side*.9)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(body,"look",goal_look,1.7).set_trans(Tween.TRANS_SINE)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(body,"bend",.35,1.7)
	await pause(2.2)
	say("올 줄 알았어. 다들 와.",0.,"사장")
	await tell.quiet()
	# 옆에 선 직원의 삽이 올라갔다가 내려온다.
	var hand := crowd[1].pos+Vector3(.35,.95,-side*.35)
	var swing := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var up := Transform3D(Basis(Vector3.RIGHT,side*.5),hand+Vector3(0,.45,0))
	var low := Transform3D(Basis(Vector3.RIGHT,-side*2.),body.now.origin+Vector3(0,.12,side*.5))
	spade.global_transform = Transform3D(Basis(Vector3.RIGHT,PI),hand+Vector3.UP*.3)
	swing.tween_method(func(t: float) -> void: spade.global_transform = Transform3D(Basis(Vector3.RIGHT,PI),hand+Vector3.UP*.3).interpolate_with(up,smoothstep(0.,1.,t)),0.,1.,.9)
	swing.tween_method(func(t: float) -> void: spade.global_transform = up.interpolate_with(low,t*t),0.,1.,.22)
	await swing.finished
	HareStoryBank.play(self,"fall",4.)
	body.sense.hit(Vector3(0,-.4,.6),Vector3(.6,0,.3),1.)
	finish()

func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds,false,true).timeout

func room() -> AABB:
	return AABB(Vector3(-8,-1.3,-9),Vector3(16,7,19))
