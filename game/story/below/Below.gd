class_name HareBelow extends HareTrek
## 리조트 밑의 카사네 마을. 둥근 관 끝에서 어느 집 마당으로 나온다. 골목은 고리로 이어지고 집은 아무 순서로나 들어간다.
## 가운데 공터의 구덩이 셋을 보면 사람이 오고, 이불방에 누워 숨으면 옆자리가 아내다. 그 뒤로 위쪽 문 둘이 열려 신사로 가는 길도 둘이 된다.
## 켜기: Godot --path game res://story/below/Below.tscn (-- --from=2 는 셋째 토막부터). 집과 살림은 Homes.gd, 이불방은 Tomb.gd.
const TOP := 1.2
const COURT := .5
const LAND := -1.9
const LOW := -2.8
const WET := -2.
## 신사의 자리. 뿌리 틈이 남쪽(+Z)을 본다.
const YARD := Vector3(-8.4,TOP,-38.)
const TOMB := Vector3(-5.2,COURT+.2,-15.2)
const GATE_E := Vector3(11.2,1.02,-20.4)
const GATE_W := Vector3(-11.4,TOP,-22.7)
const GATE_N := Vector3(.2,.56,-18.4)
const HOLE := Vector3(-8.4,TOP,-24.8)
const CREW := ["staff","officer"]
## 어디로 들어왔나. basement 면 직원 층 철문의 계단에서 시작한다.
var part := ""
## 관으로 넘어온 몸의 상태
var carry := {}
var pipe := HareStoryPipe.new()
var burrow: HareBurrow
var tomb: HareTombRoom
var shrine: HareShrine
var gates := {}
var crew: Array[HareWalker] = []
var hunter: HareWalker
var boss: HareWalker
var wife: HareWalker
var beside: HareStoryPerson
## 5년 전 2시 14분. 처음부터 뒤에 지어 두었다가 이불 속에 누웠을 때 한 번 튼다.
var that_night: HareStoryFilm
var glass := SubViewportContainer.new()
var seen_night := false
## 내가 지나온 자리. 아내와 쫓는 사람이 이 자리를 밟고 온다.
var trail: Array[Vector3] = []
var with_wife := false
var hiding := false
var hunted := false
var met := false
var talks := 0
var talk_next := 0.
var chair: HareRough
var chair_turn := 0.
var chair_goal := 0.
var spade: HareRough
var hung := []
## 아내가 좁은 틈으로 먼저 빠져나갔는가, 나는 걸렸는가
var gone_out := false
var stuck := false

# --- 짓기 ---

func build() -> void:
	air.background_color = Color.BLACK
	air.fog_light_color = Color(.055,.05,.045)
	air.fog_density = .024
	air.ambient_light_color = Color(.60,.60,.66)
	air.ambient_light_energy = .42
	pipe.wall = true
	add_child(pipe)
	burrow = HareBurrow.new(form)
	lanes()
	HareBelowHomes.new(self).build()
	burrow.build()
	tags()
	tomb = HareTombRoom.new()
	tomb.position = TOMB
	add_child(tomb)
	shrine = HareShrine.new()
	shrine.back = true
	shrine.position = YARD
	add_child(shrine)
	form.box("wood",Vector3(10.2,.7,-20.46),Vector3(10.6,3.4,-20.34))
	form.box("wood",Vector3(11.8,.7,-20.46),Vector3(12.2,3.4,-20.34))
	that_night = (load("res://story/scenes/tomb/Tomb.tscn") as PackedScene).instantiate()
	that_night.build_ahead()
	gate("east",GATE_E,1.2,0.)
	gate("west",GATE_W,1.2,0.)
	gate("north",GATE_N,1.2,0.)

func dig(x0: float,z0: float,x1: float,z1: float,y: Variant,tall: float,look: Array,rough := 0.,steps := false) -> void:
	burrow.dig(Vector2(x0,z0),Vector2(x1,z1),y if y is Callable else HareBurrow.flat(y),tall,look,rough,steps)

func lanes() -> void:
	var look := ["soil","clay","soil"]
	var by_x := func(a: float,b: float,ya: float,yb: float) -> Callable: return func(x: float,_z: float) -> float: return lerpf(ya,yb,clampf((x-a)/(b-a),0.,1.))
	var by_z := func(a: float,b: float,ya: float,yb: float) -> Callable: return func(_x: float,z: float) -> float: return lerpf(ya,yb,clampf((z-a)/(b-a),0.,1.))
	# 관이 나오는 집 마당
	dig(-2.4,-4.8,2.8,-.4,0.,2.7,["soil","wall","soil"],.12)
	dig(-3.2,-4.,-2.4,-1.6,.36,2.2,["wood","wood","dark"])
	dig(2.4,-4.8,2.8,-3.2,0.,2.7,look,.4)
	burrow.pass_through(Vector2(-1.2,-.4),Vector2(1.2,0.))
	form.box("wall",Vector3(-1.25,2.36,-.42),Vector3(1.25,2.8,-.3))
	dig(.4,-8.,1.6,-4.8,0.,2.3,look,.45)
	# 네거리와 서쪽 내리막
	dig(-4.4,-9.6,2.,-8.,0.,2.4,look,.5)
	dig(-2.,-10.,-.4,-9.6,0.,1.9,look,.4)
	dig(-10.8,-9.6,-4.4,-8.,by_x.call(-10.8,-4.4,LAND,0.),2.5,look,.5)
	dig(-12.,-9.6,-10.8,-8.,LAND,2.5,look,.4)
	# 물골목. 고인 물을 허리까지 적시며 지난다.
	dig(-12.,-12.,-10.8,-9.6,by_z.call(-12.,-9.6,LOW,LAND),2.6,["concrete","clay","soil"],.4)
	dig(-12.,-16.,-10.8,-12.,LOW,3.1,["concrete","stone","soil"],.3)
	dig(-10.8,-14.8,-9.6,-13.2,LOW+.1,2.7,["concrete","concrete","concrete"])
	dig(-12.,-23.2,-10.8,-16.,func(_x: float,z: float) -> float: return TOP-.222*clampf(floorf((z+23.2)/.4+.001)+1.,0.,18.),2.6,["stone","clay","soil"],.35,true)
	# 가운데 길과 공터
	dig(.4,-12.8,2.,-9.6,by_z.call(-12.8,-9.6,COURT,0.),2.3,look,.45)
	dig(-2.,-18.,4.4,-12.8,COURT,3.1,look,.6)
	dig(4.4,-16.4,5.2,-14.,COURT+.1,2.,look,.4)
	for one: Array in PITS:
		var r: Rect2 = one[0]
		dig(r.position.x,r.position.y,r.end.x,r.end.y,COURT-float(one[1]),3.1+float(one[1]),look,.25)
	dig(-2.4,-15.2,-2.,-14.4,COURT+.1,1.85,["wood","dark","dark"])
	burrow.pass_through(Vector2(-2.8,-15.2),Vector2(-2.4,-14.4))
	dig(-.4,-23.2,.8,-18.,by_z.call(-23.2,-18.,TOP,COURT),2.3,look,.4)
	# 동쪽 골목. 두 번 꺾인다.
	dig(2.,-9.6,5.6,-8.,by_x.call(2.,5.6,0.,.1),2.4,look,.5)
	dig(5.2,-10.,12.,-8.4,by_x.call(5.2,10.,.1,.2),2.4,look,.5)
	dig(10.4,-16.,12.,-10.,by_z.call(-16.,-10.,.66,.2),2.3,look,.5)
	dig(10.4,-23.2,12.,-16.,by_z.call(-22.8,-16.,TOP,.66),2.3,look,.5)
	# 신사 앞 윗골목
	dig(-12.,-24.8,12.,-23.2,TOP,2.5,look,.5)
	dig(-3.2,-25.6,2.4,-24.8,TOP,2.3,look,.45)
	dig(5.2,-26.,7.6,-24.8,TOP+.1,1.9,look,.4)
	# 나무뿌리 밑 구멍. 기어서만 지난다.
	dig(-8.8,-28.,-8.,-24.8,TOP,.9,["soil","soil","bark"],.14)
	dig(-9.2,-25.6,-7.6,-24.8,TOP,1.2,["soil","bark","bark"],.2)
	burrow.pass_through(Vector2(-8.8,-28.4),Vector2(-8.,-28.))
	# 구멍 천장 위는 꽉 찬 흙이다. 위로 기어오를 데가 없다.
	form.box("soil",Vector3(-10.,TOP+1.3,-28.4),Vector3(-6.8,TOP+4.,-24.9))
	for i in range(8):
		var z := -25.5-i*.34
		form.root("bark",PackedVector3Array([Vector3(-9.0,TOP+.1,z),Vector3(-8.75,TOP+.7,z-.1),Vector3(-8.35,TOP+.93,z),Vector3(-7.95,TOP+.66,z+.08),Vector3(-7.82,TOP+.1,z)]),PackedFloat32Array([.07,.05,.05,.05,.08]),false)
	for i in range(6):
		var x := -10.2+i*.72
		form.root("bark",PackedVector3Array([Vector3(x,TOP+2.6,-24.7),Vector3(x+.1*sin(i*3.),TOP+1.5,-24.6),Vector3(lerpf(x,-8.4+signf(x+8.4)*.75,.6),TOP+.8,-24.58),Vector3(-8.4+signf(x+8.35)*(.62+.2*absf(x+8.4)),TOP-.05,-24.5)]),PackedFloat32Array([.2,.16,.13,.1]),false)

# --- 공터의 구덩이 셋 ---

## [자리, 깊이, 이름표]
const PITS := [[Rect2(2.8,-17.2,1.2,2.4),.95,"나"],[Rect2(1.2,-17.2,.8,1.6),.75,"아내"],[Rect2(1.2,-14.8,.8,1.2),.6,"아들"]]

func tags() -> void:
	for one: Array in PITS:
		var r: Rect2 = one[0]
		var at := Vector3(r.position.x-.12,COURT,r.end.y+.12)
		form.stick("wood",at,at+Vector3.UP*.72,.05,.05,false)
		form.box("white",at+Vector3(-.19,.52,.03),at+Vector3(.19,.78,.05),false)
		words(one[2],Transform3D(Basis.IDENTITY,at+Vector3(0,.65,.06)),.13)
	# 파낸 흙과, 흙에 꽂아 둔 삽 두 자루
	hump(form,Vector3(4.6,COURT-.05,-13.5),.75,.8,"soil")
	hump(form,Vector3(.3,COURT-.05,-17.5),.5,.45,"soil")
	hump(form,Vector3(4.7,COURT,-16.9),.6,.9,"soil")
	for x: float in [4.3,4.62]:
		form.stick("wood",Vector3(x,COURT+.35,-13.6),Vector3(x-.1,COURT+1.35,-13.9),.035,.035,false)
		form.box("iron",Vector3(x-.1,COURT+.1,-13.6),Vector3(x+.1,COURT+.42,-13.57),false)
	lamp(Vector3(1.6,COURT+2.5,-15.4),7.,1.1,Color(1.,.86,.62))
	form.box("white",Vector3(1.5,COURT+2.62,-15.5),Vector3(1.7,COURT+2.76,-15.3),false)

# --- 위쪽 문 셋. 처음에는 저쪽에서 빗장이 걸려 있다. ---

func gate(name_of: String,at: Vector3,wide: float,_turn: float) -> void:
	var made := piece(at+Vector3(-wide*.5,0,0),func(into: HareRough) -> void:
		for i in range(5):
			into.box("wood",Vector3(i*wide/5.+.01,.02,-.03),Vector3((i+1)*wide/5.-.01,2.05-.06*(i%2),.02),i==0)
		into.box("wood",Vector3(0,0,-.05),Vector3(wide,2.3,.03))
		for y: float in [.45,1.5]:
			into.box("dark",Vector3(0,y,.03),Vector3(wide,y+.12,.07),false))
	gates[name_of] = {"at":at,"door":made,"open":false}
	thing(at+Vector3(0,1.1,.1),"문 밀기",func() -> void:
		body.sound.play_made("board",.5,.7)
		say("저쪽에서 빗장을 걸었다."),1.6,func() -> bool: return not gates[name_of].open and body.global_position.z>at.z)

func swing(name_of: String,open_it: bool,quick := false) -> void:
	var one: Dictionary = gates[name_of]
	one.open = open_it
	var goal := 1.5 if open_it else 0.
	if quick:
		one.door.rotation.y = goal
		return
	HareStoryBank.play(self,"creak",4.,one.at+Vector3.UP)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(one.door,"rotation:y",goal,1.1)
	if not open_it:
		await get_tree().create_timer(1.1,false,true).timeout
		HareStoryBank.play(self,"wood_knock",4.,one.at+Vector3.UP)

# --- 차례 ---

func prepare() -> void:
	hang_glass()
	for i in range(2):
		crew.append(HareWalker.new(self,CREW[i],true))
	hunter = HareWalker.new(self,"keeper",true)
	boss = HareWalker.new(self,"boss",true)
	wife = HareWalker.new(self,"mother")
	for i: int in [0,1,4]:
		tomb.lay(i,["guest_lady2","bucho","clerk"][[0,1,4].find(i)])
	beside = tomb.lay(3,"mother",false)
	HareBelowHomes.new(self).things_to_touch()
	var out := YARD+HareShrine.NEST
	stages = [
		{"name":"tube","goal":"관 끝까지 기어간다","why":"아내와 하루가 이 안으로 들어갔다","at":Vector3(0,.05,1.6),"yaw":0.},
		{"name":"yard","goal":"아내와 하루를 찾는다","why":"누가 여기에 골목을 파 놓았다","at":Vector3(0,.05,-1.4),"yaw":0.},
		{"name":"court","goal":"아내와 하루를 찾는다","why":"애는 벌써 신사에 있다고 했다","at":Vector3(1.,COURT+.05,-12.4),"yaw":0.},
		{"name":"hide","goal":"이불방에 숨는다","why":"아까 그 사람들이 돌아온다","at":Vector3(-1.,COURT+.05,-14.2),"yaw":PI*.5,"beacon":TOMB+Vector3(2.9,1.,.4),"ready":seen_pits},
		{"name":"out","goal":"신사로 간다","why":"두 시 십사 분 전에 하루를 데려와야 한다","at":TOMB+Vector3(2.1,.05,.6),"yaw":-PI*.5,"ready":joined},
		{"name":"chase","goal":"뿌리 밑 구멍으로 들어간다","why":"어른 하나 겨우 들어가는 데라 못 따라온다","at":Vector3(.2,TOP+.05,-23.8),"yaw":PI*.5,"beacon":HOLE+Vector3(0,.5,-.2),"ready":all_open},
		{"name":"peep","goal":"아내를 따라간다","why":"하루가 바로 저 너머에 있다","at":out+Vector3(0,.05,.1),"yaw":0.,"beacon":YARD+HareShrine.CRACK,"ready":safe},
	]
	zone(Vector3(-3.2,-.3,-4.8),Vector3(2.8,2.6,-.9),enter_yard)
	zone(Vector3(-2.,COURT-1.5,-18.),Vector3(4.4,COURT+2.5,-13.4),func() -> void:
		if stage<3:
			reach("court")
			talk_next = clock+7.)
	zone(Vector3(-12.,TOP-.3,-24.8),Vector3(12.,TOP+2.,-23.),func() -> void:
		if with_wife:
			say("저 뿌리 밑. 들어가는 거 봤어.",0.,"아내"))
	zone(Vector3(-9.2,TOP-.2,-27.9),Vector3(-7.6,TOP+1.,-25.05),func() -> void:
		safe()
		reach("peep"))
	zone(out+Vector3(-.8,-.2,-.6),out+Vector3(.8,2.,.6),func() -> void:
		reach("peep")
		slip_out()
		body.stand_as_fits(HareBody.Pose.STAND))
	thing(YARD+HareShrine.PEEP+Vector3(0,0,-.1),"틈으로 내다보기",peep,1.5,func() -> bool: return stage==6 and stuck)
	thing(YARD+HareShrine.CRACK,"좁은 틈으로 나가기",wedge,1.7,func() -> bool: return stage==6 and gone_out and not stuck)
	thing(TOMB+Vector3(HareTombRoom.BEDS[2],.25,HareTombRoom.HEAD+.8),"이불 사이에 눕기",lie_down,3.,func() -> bool: return stage==3 and not hiding).slack = 1.
	var pit := func(i: int) -> Vector3:
		var r: Rect2 = PITS[i][0]
		return Vector3(r.get_center().x,COURT+.1,r.get_center().y)
	# 구덩이에 빠져 있을 때는 E 가 올라오는 데 쓰인다.
	var dry := func() -> bool: return body.global_position.y>COURT-.3
	for one: Array in [[1,"아내의 구덩이 보기","'아내'라고 적혀 있다. 키까지 맞춰 팠다."],[2,"작은 구덩이 보기","'아들'… 하루 키만 하다."],[0,"큰 구덩이 보기","'나'. 내 것이 제일 크네."]]:
		thing(pit.call(one[0]),one[1],func() -> void:
			say(one[2])
			count_pit(),2.6,dry)
	if part=="basement" and carry.is_empty() and checkpoint=="":
		stages[0].at = Vector3(11.4,2.65,1.8)
		stages[0].yaw = 0.
		stages[0].goal = "계단을 내려간다"

func jump(i: int) -> void:
	trail.clear()
	super(i)
	if carry.is_empty() or i>0:
		return
	pipe.put(body,carry)

## 관으로 되올라갔다가 다시 내려왔을 때
func back(carried: Dictionary) -> void:
	pipe.put(body,carried)

# --- 1. 마당 ---

func enter_yard() -> void:
	reach("yard")
	body.stand_as_fits(HareBody.Pose.STAND)
	if crew[0].here():
		return
	# 담 너머로 둘이 지나간다.
	crew[0].stand(Vector3(-5.2,0,-8.4),PI*.5)
	crew[1].stand(Vector3(-6.3,0,-8.8),PI*.5)
	var way := [Vector3(1.,0,-8.6),Vector3(5.4,0,-8.7),Vector3(9.8,0,-9.),Vector3(11.,0,-10.2),Vector3(11.,0,-15.6),Vector3(11.2,0,-16.6),Vector3(11.2,0,-22.)]
	for one in crew:
		one.go(way,1.5)
	await wait(1.4)
	say("두 시 십사 분 맞춰. 애는 벌써 신사에 있어.",0.,"담 너머")
	say("애 엄마는요?",0.,"담 너머")
	say("찾는 중이래. 나갈 데도 없는데 뭐.",0.,"담 너머")
	await wait(9.)
	if stage==1:
		why = "애는 벌써 신사에 있다고 했다"

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds,false,true).timeout

# --- 2. 구덩이와 이불방 ---

func count_pit() -> void:
	talks += 1
	if talks>=2:
		talk_next = minf(talk_next,clock+2.4)

func seen_pits() -> void:
	swing("east",true,true)
	wait_there()

func wait_there() -> void:
	crew[0].stand(Vector3(1.3,0,-8.8),PI*.6)
	crew[1].stand(Vector3(2.1,0,-8.3),-PI*.6)
	talk_next = clock+5.

# 구덩이를 보고 있으면 아까 그 둘이 네거리로 돌아온다. 담배를 피우느라 한참 거기 서 있다.
func they_return() -> void:
	reach("hide")
	swing("east",true,true)
	crew[0].stand(Vector3(3.6,.05,-8.6),-PI*.5)
	crew[1].stand(Vector3(4.6,.05,-8.4),-PI*.5)
	crew[0].go([Vector3(1.3,0,-8.8)],1.3,func() -> void: crew[0].yaw = PI*.6)
	crew[1].go([Vector3(2.1,0,-8.3)],1.3,func() -> void: crew[1].yaw = -PI*.6)
	crew[0].aim = Vector3(1.,.6,-12.6)
	say("…셋이면 월요일까진…",0.,"골목 쪽")
	say("애 아빠는요?",0.,"골목 쪽")
	say("…제 발로 온대.",0.,"골목 쪽")
	think("이쪽으로 온다.")
	talk_next = clock+16.

const IDLE_TALK := [["한 대만 피우고 가죠.","골목 쪽"],["여기 금연이야.","골목 쪽"],["땅속인데요?","골목 쪽"],["사장님이 냄새 싫어하셔.","골목 쪽"]]

func lie_down() -> void:
	hiding = true
	goal = ""
	why = ""
	beacon = Vector3.INF
	torch.visible = false
	halo.visible = false
	body.busy = 999.
	body.velocity = Vector3.ZERO
	HareStoryBank.play(self,"cloth",2.)
	body.peer_at = tomb.eye(2)
	var from := body.look
	var turn := wrapf(PI-from.x,-PI,PI)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		if not hiding:
			return
		var k := smoothstep(0.,1.,t)
		body.peer = k
		body.look = from.lerp(Vector2(from.x+turn,.35),k)
		body.figure.visible = k<.4,0.,1.,1.6)
	await tween.finished
	if not hiding:
		return
	body.global_position = TOMB+Vector3(HareTombRoom.BEDS[2],.05,.9)
	hush_air(.6)
	await remember()
	if not hiding:
		return
	think("움직이지 마.")
	await sweep()

# 그날 밤은 따로 된 세계라 같은 화면 위에 유리처럼 겹쳐 둔다. 레트로 화면(-10층) 밑이다.
func hang_glass() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -11
	add_child(layer)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	view.positional_shadow_atlas_size = 1024
	glass.stretch = true
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.visible = false
	layer.add_child(glass)
	that_night.process_mode = Node.PROCESS_MODE_DISABLED
	glass.add_child(view)
	view.add_child(that_night)
	# 어두워졌다 밝아지는 대신 지금의 방과 겹쳐 넘어간다.
	that_night.black.visible = false

func remember() -> void:
	if seen_night:
		return
	seen_night = true
	var view: SubViewport = glass.get_child(0)
	view.scaling_3d_scale = get_viewport().scaling_3d_scale
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	that_night.process_mode = Node.PROCESS_MODE_INHERIT
	glass.modulate.a = 0.
	glass.visible = true
	create_tween().tween_property(glass,"modulate:a",1.,1.8)
	while hiding and not that_night.over:
		await get_tree().process_frame
	if hiding:
		var back_to := create_tween()
		back_to.tween_property(glass,"modulate:a",0.,1.6)
		await back_to.finished
	put_away()

func put_away() -> void:
	glass.visible = false
	if is_instance_valid(that_night):
		that_night.queue_free()

# 불빛이 하나씩 얼굴을 훑는다. 문 쪽에서부터 센다.
func sweep() -> void:
	var door := TOMB+Vector3(2.3,0,.4)
	crew[0].go([Vector3(1.,0,-9.4),Vector3(1.,0,-13.2),Vector3(-1.4,0,-14.7),door+Vector3(-.5,0,-.1)],1.7)
	crew[1].go([Vector3(1.4,0,-9.2),Vector3(1.,0,-13.6),Vector3(-1.2,0,-14.8)],1.6)
	crew[0].aim = Vector3.INF
	while hiding and not crew[0].points.is_empty():
		await get_tree().physics_frame
	if not is_inside_tree() or not hiding:
		return
	crew[0].yaw = -PI*.6
	crew[0].surface = "mat"
	var face := func(i: int) -> Vector3: return TOMB+Vector3(HareTombRoom.BEDS[i],.24,HareTombRoom.HEAD)
	crew[0].aim = face.call(4)
	say("몇이었지?",0.,"문가")
	await wait(2.2)
	for one: Array in [[4,"하나."],[3,"둘."],[2,"셋…"],[1,"넷."],[0,"다섯."]]:
		if not hiding:
			return
		crew[0].aim = face.call(one[0])
		await wait(.7)
		say(one[1],1.2,"문가")
		await wait(3. if one[0]==2 else 1.2)
	say("다섯 맞아?",0.,"문가")
	say("넷 아니었어요?",0.,"문 밖")
	say("…네가 다시 셀래?",0.,"문가")
	say("아뇨. 다섯 맞네요.",0.,"문 밖")
	await tell.quiet()
	if not hiding:
		return
	crew[0].aim = Vector3.INF
	crew[0].surface = "dirt"
	crew[0].go([Vector3(-1.4,0,-14.8),Vector3(-.6,0,-17.),Vector3(.2,0,-18.),Vector3(.2,0,-22.6)],1.6)
	crew[1].go([Vector3(-.6,0,-17.),Vector3(.2,0,-18.),Vector3(.2,0,-22.6)],1.6)
	swing("north",true)
	while hiding and not crew[0].points.is_empty():
		await get_tree().physics_frame
	if not hiding:
		return
	swing("north",false)
	for one in crew:
		one.gone()
	await wait(2.2)
	var mouth: Vector3 = face.call(3)
	HareStoryBank.play(self,"breath_near",-4.,mouth)
	breathe(1.)
	await wait(2.8)
	if not hiding:
		return
	HareStoryBank.play(self,"breath_near",6.,mouth)
	breathe(1.6)
	think("…옆에서 숨을 쉰다.")
	# 고개가 저절로 옆으로 돈다.
	var turned := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	turned.tween_property(body,"look",Vector2(PI+1.25,.02),1.5).set_trans(Tween.TRANS_SINE)
	await wait(2.6)
	if not hiding:
		return
	beside.face(0.,0.)
	await wait(1.)
	for line: Array in [["나야. 소리 내지 마.","아내"],["…당신이었어?","나"],["하루가 신사에 있대.","아내"],["아빠도 올 거라고 했어, 저 사람들이.","아내"]]:
		say(line[0],0.,line[1])
	await tell.quiet()
	if not hiding:
		return
	rise()

func breathe(much: float) -> void:
	var cover := tomb.covers[3]
	var tween := create_tween()
	tween.tween_property(cover,"scale:y",1.+.09*much,1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(cover,"scale:y",1.,1.3).set_trans(Tween.TRANS_SINE)

func rise() -> void:
	HareStoryBank.play(self,"cloth",2.)
	joined()
	wife.stand(TOMB+Vector3(1.75,0,.55),-PI*.5)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		body.peer = 1.-smoothstep(0.,1.,t)
		body.look.y = lerpf(body.look.y,0.,.05)
		body.figure.visible = t>.6,0.,1.,1.4)
	await tween.finished
	body.busy = 0.
	reach("out")
	say("그 사람들이 들어온 문은 안 잠갔을 거야.",0.,"아내")

func joined() -> void:
	hiding = false
	with_wife = true
	beside.visible = false
	lit = not dim()
	body.peer = 0.
	body.figure.visible = true
	open_air(3.)
	for one in crew:
		one.gone()
	# 네거리에서 사장이 혼자 옛집으로 간다.
	boss.stand(Vector3(.2,0,-8.6),-PI*.5)
	gates.north.open = false
	swing("east",true,true)
	swing("west",true,true)
	(tomb.covers[3] as Node3D).scale.y = .55
	if not wife.here():
		wife.stand(TOMB+Vector3(1.4,0,.5),-PI*.5)

func all_open() -> void:
	met = true

# --- 3. 사장 ---

func boss_walks() -> void:
	met = true
	boss.go([Vector3(-4.4,0,-8.6),Vector3(-10.6,LAND,-8.6),Vector3(-11.6,LAND,-8.8),Vector3(-12.6,LAND,-8.8),Vector3(-14.2,LAND,-9.4)],1.05,sit_down)
	say("저 할아버지… 혼자네.",0.,"아내")
	await wait(5.)
	say("문도 안 잠그고 들어가네.",0.,"나")

func sit_down() -> void:
	boss.stand(HareBelowHomes.SEAT,PI,"Sitting_Idle_Loop")
	boss.lamp.visible = false

func raise_spade() -> void:
	over = true
	goal = ""
	why = ""
	beacon = Vector3.INF
	hush_air(.2)
	HareStoryBank.play(self,"creak",2.)
	body.busy = 99.
	var from := spade.global_transform
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		var eye := body.now
		var way := Vector3(-sin(body.look.x),0,-cos(body.look.x))
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		var up := smoothstep(.35,.95,t)
		var hold := body.global_position+way*lerpf(.42,.34,up)+Vector3.UP*lerpf(1.05,1.86,up)+side*(lerpf(.1,.3,up)+.3*sin(up*PI))
		var axis := (Vector3.UP*lerpf(.55,1.,up)-way*lerpf(-.5,.55,up)).normalized()
		var to := Transform3D(Basis(axis.cross(way).normalized(),-axis,axis.cross(way).normalized().cross(-axis)),hold+axis*.55)
		spade.global_transform = from.interpolate_with(to,smoothstep(0.,.35,t))
		body.figure.grasp = [hold+axis*.18,hold-axis*.2]
		if eye.origin.is_finite():
			watch(boss.eyes()),0.,1.,3.2)
	await wait(1.7)
	say("…왔나.",0.,"사장")
	await tween.finished
	await wait(.5)
	finished.emit("boss")

func watch(p: Vector3) -> void:
	var by := p-body.now.origin
	body.look.x = lerp_angle(body.look.x,atan2(-by.x,-by.z),.12)
	body.look.y = lerpf(body.look.y,atan2(by.y,Vector2(by.x,by.z).length()),.12)

# --- 4. 한 번뿐인 쫓김 ---

func hunt() -> void:
	hunted = true
	var east := body.global_position.x>HOLE.x+1.5 and body.global_position.z<-23.
	if east:
		swing("north",true)
		hunter.stand(Vector3(maxf(body.global_position.x+6.5,.2),TOP,-23.8) if stage==5 else Vector3(.2,TOP-.3,-20.),PI)
	else:
		hunter.stand(Vector3(-11.4,LOW+1.2,-15.),PI)
	reach("chase")
	say("거기 누구야!",0.,"뒤에서")
	say("뛰어!",0.,"아내")
	hush_air(.4)
	hunter.aim = Vector3.INF
	trail.clear()
	wife.go([Vector3(HOLE.x,TOP,HOLE.z+.5),HOLE+Vector3(0,0,-.2)],5.4,func() -> void: wife.gone())

func caught() -> void:
	hunted = false
	body.sense.hit(Vector3(0,.2,.6),Vector3(.5,0,.2),.8)
	HareStoryBank.play(self,"fall",3.)
	say("잡았다.",1.2,"뒤에서")
	hunter.stand(hunter.pos,hunter.yaw)
	body.busy = 1.2
	await wait(1.)
	wife.stand(Vector3(-1.2,TOP,-23.8),-PI*.5)
	hunter.gone()
	stage = 4
	jump(5)

func safe() -> void:
	hunted = true
	with_wife = false
	if not gone_out:
		wife.stand(YARD+HareShrine.NEST+Vector3(-.34,0,-.3),PI)
	if hunter.here():
		hunter.go([HOLE+Vector3(0,0,.7)],2.2,func() -> void:
			hunter.aim = HOLE+Vector3(0,.3,-3.)
			say("…쥐새끼들 같으니. 그 끝은 신사야.",0.,"구멍 밖"))

# 아내가 뿌리 틈으로 하루를 보고, 옆의 좁은 틈으로 먼저 빠져나간다.
func slip_out() -> void:
	if gone_out:
		return
	var out := YARD+HareShrine.NEST
	wife.stand(out+Vector3(-.34,0,-.3),PI)
	say("하루야…",0.,"아내")
	await wait(1.3)
	HareStoryBank.play(self,"cloth",3.,YARD+HareShrine.CRACK)
	wife.go([out+Vector3(-.5,0,0),out+Vector3(-1.7,0,0),out+Vector3(-1.75,0,-.8)],.75,func() -> void: wife.gone())
	await wait(1.9)
	gone_out = true

# 따라 들어가려다 어깨가 걸린다. 손과 눈만 저쪽으로 넘어간다.
func wedge() -> void:
	gone_out = true
	var from := body.global_position
	var mouth := YARD+HareShrine.CRACK
	var bumped := [0]
	work(3.2,func(t: float) -> void:
		var by := mouth+Vector3(-.6,.3,0)-body.now.origin
		body.look = Vector2(lerp_angle(body.look.x,atan2(-by.x,-by.z),.1),lerpf(body.look.y,-.05,.1))
		var push := smoothstep(.08,.25,t)-.35*smoothstep(.36,.44,t)+.35*smoothstep(.5,.58,t)-smoothstep(.8,1.,t)
		body.global_position = from.lerp(Vector3(mouth.x+.34,from.y,mouth.z),clampf(push,0.,1.))
		body.figure.grasp = [mouth+Vector3(-.28*push,.18,.06),mouth+Vector3(-.4*push,-.05,-.05)]
		for k in range(2):
			if t>[.24,.57][k] and bumped[0]==k:
				bumped[0] = k+1
				body.sound.thud("wood",.5)
				HareStoryBank.play(self,"cloth",2.)
				body.sense.hit(Vector3(0,0,.4),Vector3(.1,0,.45*(1-2*k)),.5),func() -> void:
		stuck = true
		goal = "틈으로 내다본다"
		why = "어깨가 걸려 못 나간다"
		beacon = YARD+HareShrine.PEEP)

func peep() -> void:
	goal = ""
	why = ""
	beacon = Vector3.INF
	torch.visible = false
	halo.visible = false
	hunter.gone()
	body.busy = 30.
	body.peer_at = YARD+HareShrine.PEEP
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(body,"peer",1.,1.2)
	tween.parallel().tween_property(body,"look",Vector2(body.look.x+wrapf(-body.look.x,-PI,PI),-.06),1.2)
	await tween.finished
	await wait(1.6)
	finish()

# --- 매 순간 ---

func dim() -> bool:
	return not hiding

func step(dt: float) -> void:
	var here := body.global_position
	for one in crew:
		one.step(dt)
	hunter.step(dt)
	wife.step(dt)
	boss.step(dt)
	chair_turn = lerp_angle(chair_turn,chair_goal,1.-exp(-1.6*dt))
	chair.rotation.y = chair_turn
	if pipe.inside(body.middle()) and pipe.along(body.middle())<pipe.middle()-.3 and not over:
		over = true
		carry = pipe.hold(body)
		finished.emit("back")
		return
	if trail.is_empty() or trail[-1].distance_to(here)>.35:
		trail.append(here)
		if trail.size()>80:
			trail.pop_front()
	if over:
		return
	match stage:
		1:
			# 앞서가는 둘을 바짝 따라가면 걸음을 재촉한다.
			for one in crew:
				if one.here():
					one.pace = 2.3 if one.pos.distance_to(here)<4.5 else 1.5
					if one.points.is_empty():
						if one==crew[0]:
							HareStoryBank.play(self,"wood_knock",2.,GATE_E+Vector3.UP)
						one.gone()
		2:
			if clock>talk_next:
				they_return()
		3:
			if not hiding:
				if clock>talk_next and tell.queue.is_empty():
					var line: Array = IDLE_TALK[int(talk_next)%IDLE_TALK.size()]
					say(line[0],0.,line[1])
					talk_next = clock+9.
				if here.z>-11.4 and here.x<3.:
					grabbed()
		4:
			if not met and here.distance_to(Vector3(1.,0,-9.6))<2.6:
				boss_walks()
			if not hunted and (here.z<-23. and here.x<.2 or here.x<-10. and here.z<-19.4):
				hunt()
	if hunted and stage==5 and here.z<-24.7 and absf(here.x-HOLE.x)<.95:
		safe()
		reach("peep")
	if hunted and stage==5 and hunter.here():
		# 바로 뒤까지 붙지만 구멍 앞에서는 한 걸음 늦는다.
		hunter.pace = 4. if hunter.pos.distance_to(here)>3. else 3.1
		if hunter.pos.distance_to(here)<.85 and body.busy<=0.:
			caught()
		elif trail.is_empty():
			pass
		elif hunter.points.size()<2:
			hunter.go([trail[maxi(0,trail.size()-3)] if hunter.pos.distance_to(here)>2. else here],hunter.pace if hunter.pace>0. else 4.)
	elif with_wife and wife.here() and not hunted:
		follow()

# 아내는 내가 지나온 자리를 밟고 두 걸음 뒤에서 온다.
func follow() -> void:
	var far := wife.pos.distance_to(body.global_position)
	if far<1.7 or trail.is_empty():
		wife.points.clear()
		return
	var from := 0
	var least := INF
	for i in range(trail.size()):
		var d := trail[i].distance_to(wife.pos)
		if d<=least:
			least = d
			from = i
	var way := trail.slice(mini(from+1,trail.size()-1))
	wife.points.assign(way)
	wife.pace = clampf(1.2+(far-1.7)*1.6,1.3,5.6)

# 숨지 않고 그 사람들 쪽으로 나갔다.
func grabbed() -> void:
	hiding = false
	say("어, 여기 있네.",1.4,"골목 쪽")
	body.sense.hit(Vector3(0,.2,.6),Vector3(.5,0,.2),.8)
	stage = 2
	jump(3)
	wait_there()

func room() -> AABB:
	return AABB(Vector3(-19,-6.,-48),Vector3(36,16.,66))
