class_name HareBareHands extends HareTrek
## 사람들이 떠난 신사 마당. 뿌리 틈에서 기어 나와 갓 메운 자리를 맨손으로 판다. 두 사람을 확인하면 끝난다.
## 켜기: Godot --path game res://story/below/Dig.tscn
const STROKES := 11
var shrine := HareShrine.new()
var mother: HareStoryPerson
var child: HareStoryPerson
var digging := false
var strokes := 0
var stroking := false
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
	one.position = at+one.basis.y.normalized()*-tall*.5+Vector3.UP*.08
	return one

func prepare() -> void:
	torch.visible = false
	halo.visible = false
	stages = [
		{"name":"nest","goal":"뿌리를 젖히고 마당으로 나간다","at":HareShrine.NEST+Vector3.UP*.04,"yaw":0.,"beacon":Vector3(0,.7,7.7)},
		{"name":"mound","goal":"묻은 자리를 판다","at":HareShrine.OUT+Vector3.UP*.04,"yaw":0.,"beacon":Vector3(0,.5,0),"ready":shrine.clear_way},
	]
	zone(Vector3(-3,-.2,5.),Vector3(3,3,7.5),func() -> void: reach("mound"))
	thing(Vector3(0,.7,7.8),"뿌리 젖히기",part_roots,1.7,func() -> bool: return stage==0 and shrine.bars.visible)
	thing(Vector3(0,.15,0),"맨손으로 파기",kneel,2.2,func() -> bool: return stage==1 and not digging)

func part_roots() -> void:
	body.sound.play_made("tear",.6,1.3)
	work(1.3,func(t: float) -> void:
		var wide := .06+.22*smoothstep(.2,.9,t)
		body.figure.grasp = [Vector3(-wide,.72,7.72),Vector3(wide,.72,7.72)]
		shrine.bars.scale.x = 1.+1.6*smoothstep(.2,1.,t),func() -> void:
		shrine.clear_way()
		goal = "몸을 낮춰(C) 마당으로 나간다",.5)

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
		body.look = start.lerp(Vector2(start.x+turn,-.95),k),func() -> void: stroking = false,.5)

func step(dt: float) -> void:
	if not digging or over:
		return
	body.busy = maxf(body.busy,.2)
	body.bend = move_toward(body.bend,1.,dt*3.)
	if stroking:
		return
	guide.hint = "E 누르고 있기  파기"
	if Input.is_physical_key_pressed(KEY_E):
		stroke()

func stroke() -> void:
	stroking = true
	guide.hint = ""
	strokes += 1
	var from := shrine.fill
	var to := maxf(0.,1.-strokes/float(STROKES))
	var ahead := -signf(body.global_position.z)
	var at := Vector3(body.global_position.x*.6,0,-ahead*.42)
	var quick := lerpf(1.25,.85,strokes/float(STROKES))
	body.sound.play_made("tear",.45,dice.randf_range(.8,1.2))
	body.busy = quick+.2
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		shrine.fill = lerpf(from,to,smoothstep(.2,.9,t))
		at.y = maxf(-.62,-HareShrine.PIT.y+HareShrine.PIT.y*shrine.fill+.1)
		scrape(at,t,.13)
		body.look.y = lerpf(body.look.y,-1.05-.1*sin(t*TAU*2.),.1),0.,1.,quick)
	tween.tween_callback(func() -> void:
		stroking = false
		body.figure.grasp = []
		if strokes==6:
			say("…")
		if strokes>=STROKES:
			found())

func found() -> void:
	stroking = true
	goal = ""
	body.busy = 20.
	await get_tree().create_timer(3.2,false,true).timeout
	finish()

func room() -> AABB:
	return AABB(Vector3(-8,-1.3,-9),Vector3(16,7,19))
