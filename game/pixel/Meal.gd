extends RefCounted
## 라멘 한 그릇을 앉아서 시키고, 기다리고, 먹고, 돈을 놓고 나오기까지. 가게 満天丸(shops/Ramen.gd)가 하나 들고 다닌다.
## 화면 글자나 누름 안내는 없다. 바라보는 것이 조금 밝아지고 손이 마중 나가면 누를 수 있는 것이다.
##   E(또는 왼쪽 단추)   손이 마중 나간 것을 한다: 앉기, 차림표 짚기, 그릇 받기, 누르고 있으면 집어 먹기, 고추기름 치기, 물 마시기, 동전 놓기. 면을 다 건지면 국물을 마신다
##   오른쪽 단추        누르고 있으면 그릇을 들고 국물을 마신다
##   S                  누르고 있으면 일어선다. 앉은 채로 A, D 는 아무 일도 하지 않는다
## 손이 갈 데는 늘 하나다(choose). 잡히는 범위보다 놓치는 범위가 넓어서 경계에서 손이 오락가락하지 않는다.
## 오래 두면 면이 붇고 국물이 식는다. 튄 국물과 붉어진 국물은 옆자리와 주방이 본다.
const SEATS := {0:-1.55,2:-3.05}      # 내가 앉을 수 있는 자리(Guests.gd 의 차례)와 그 z. 자리마다 차림표, 고추기름, 물이 있다
var no := 2
var SEAT := Vector3(-.2,0,0)      # 아래는 모두 지금 앉을 자리의 것이다. 자리를 바꾸면 move_to() 가 통째로 옮긴다
var EYE := Vector3(-.27,1.43,0)
var PASS := Vector3(-1.235,1.25,0)     # 턱 위, 그릇이 나오는 자리
var HERE := Vector3(-.765,1.0,0)       # 상 위, 내 앞
var CUP := Vector3(-.96,1.,.12)        # 젓가락 통
var CHILI := Vector3(-.90,1.,.22)      # 고추기름. 그릇과 헷갈리지 않게 젓가락 통 왼편에 떼어 둔다
var WATER := Vector3(-.85,1.,.38)
var TRAY := Vector3(-.86,1.0,-.25)
var BOARD := Vector3(-1.065,1.,-.215)
var kits := {}            # 자리마다 {board, oil, cup, stool}
const PRICE := [800,900,700]
const WORD := ["쇼유","미소","시오"]
const HOME := Vector3(-1.74,0,-3.5)
const COOK := Vector3(-2.1,0,-1.2)
enum {FREE,SIT,PICK,WAIT,SERVED,TAKE,STICK,EAT,GIVE,BILL,DONE,STAND}
var shop: Node3D
var town: Control
var hands: Node3D
var bowl: Node3D
var state := FREE
var since := 0.           # 이 상태가 된 지
var ordered := -1         # 고른 것
var aim := -1             # 지금 짚은 차림
var board: Node3D
var tray: Node3D
var oil: Node3D
var cup: Node3D           # 물잔
var eye := Vector3.ZERO
var from := Vector3.ZERO
var from_turn := Vector2.ZERO
var look := Vector2.ZERO
var held := false
var held2 := false
var tap := false          # 이번 장에 눌렀나
var let := false
var press := false
var press2 := false
var bite := ""            # "" noodle top
var which := -1
var phase := 0
var clock := 0.           # 집는 동작의 시각
var tip := HERE+Vector3(0,.12,0)
var drink := 0.           # 그릇을 든 정도
var tilt := 0.
var gulp := 0.
var sip := 0.             # 물잔
var water := 1.
var shake := 0.           # 고추기름 병을 든 정도
var dash := 0
var chew := 0.
var eaten := 0
var paid := false
var task: Array = []      # 일꾼이 할 일
var cook_t := -1.
var pace := 1.
var did := {}
var stare := -1.
var nudge := 0.
var stool: Node3D
var busy_mate := false
var busy_chef := false
var asked := false
var slurps := 0
var nod := 0.
var focus := 0.
var wide := 0.
var reached := false      # 턱 위의 그릇에 손을 뻗었나
var mark := ""            # 지금 손이 가는 것: bowl chili water pass
var gulping := false      # E 로 국물을 마시는 중
var nod_t := -1.          # 주문을 받은 점원이 나를 보고 고개를 숙인 지
var fold := 0.            # 차림표를 눕혀 둔 정도
var node_mats := {}
var log_ := "--meal-log" in OS.get_cmdline_user_args()

func _init(shop_in: Node3D) -> void:
	shop = shop_in
	town = shop.town

func say_(what: String) -> void:
	if log_: print("밥 %.1f초 %s (장 %d)"%[town.clock,what,roundi((town.clock-31.)*30.)])

func go(s: int) -> void:
	state = s
	since = 0.
	say_(["나감","앉음","고름","기다림","나왔음","받음","젓가락","먹음","그릇 올림","계산","다 됨","일어섬"][s])

func ring(where: Vector3,title: String,db := 0.) -> void:
	if town.has_meta("ears"): town.get_meta("ears").ring(shop,where,title,db)

func mine_(title: String,db := 0.) -> void:
	if town.has_meta("ears"): town.get_meta("ears").own_(title,db)

# ---- 내 자리에 늘 있는 것
func furnish() -> void:
	hands = load("res://pixel/Hands.gd").new()
	shop.add_child(hands)
	hands.make(town,8)
	hands.floor_ = 1.07
	move_to(no)
	# 그릇이 처음 나올 때 멈칫하지 않게, 켜질 때 상 밑에 한 번 그려 셰이더를 데워 둔다
	var warm: Node3D = load("res://pixel/Bowl.gd").new()
	shop.add_child(warm)
	warm.position = HERE-Vector3(0,.6,0)
	warm.make(town,0)
	town.get_tree().create_timer(1.5).timeout.connect(func() -> void:
		warm.clear())
	for i: int in SEATS:
		move_to(i)
		board = Node3D.new()
		shop.add_child(board)
		shop.plate(board,"me_menu",Vector2(.344,.225),.008)
		lay_board()
		var kept: Node3D = town.stage      # piece() 는 지금 무대에 붙인다. 가게 안의 것이 되게 가게를 무대로 둔다
		town.stage = shop
		oil = shop.piece(CHILI,func() -> void:
			shop.lathe("mt_chili",Vector3.ZERO,[[0.,.026],[.055,.026],[.062,.018],[.075,.018],[.076,0.]],shop.BAR))
		cup = shop.piece(WATER,func() -> void: shop.ware("water",Vector3.ZERO))
		town.stage = kept
		for node in town.boards:
			if node.get_parent()==shop and node.position.distance_to(SEAT)<.05: stool = node
		kits[i] = {"board":board,"oil":oil,"cup":cup,"stool":stool}
	tray = load("res://pixel/Till.gd").new()
	tray.position = TRAY
	shop.add_child(tray)
	tray.make(shop)

# 앉을 자리를 바꾼다. 손이 가는 데와 그릇이 나오는 데가 모두 그 자리 앞으로 온다
func move_to(i: int) -> void:
	var dz: float = SEATS[i]-SEAT.z
	SEAT.z += dz
	EYE.z += dz
	PASS.z += dz
	HERE.z += dz
	CUP.z += dz
	CHILI.z += dz
	WATER.z += dz
	TRAY.z += dz
	BOARD.z += dz
	no = i
	if not kits.has(i): return
	if stool:
		glow(stool,0.)
		stool.visible = true
	board = kits[i].board
	oil = kits[i].oil
	cup = kits[i].cup
	stool = kits[i].stool
	tray.move_to(TRAY)

# 바라보는 것을 조금 밝힌다
func glow(node: Node3D,much: float) -> void:
	if not node: return
	var list: Array = [node] if node is MeshInstance3D else node.get_children()
	for child: Node in list:
		if not child is MeshInstance3D: continue
		if not node_mats.has(child):
			if much<.01: continue
			var m: ShaderMaterial = child.material_override.duplicate()
			child.material_override = m
			node_mats[child] = 0.
		node_mats[child] = lerpf(node_mats[child],much,.2)
		child.material_override.set_shader_parameter("tint",Vector3.ONE*(1.+.38*node_mats[child]))

# ---- 보는 쪽
func ray() -> Vector3: return shop.global_basis.inverse()*(-town.eye.global_basis.z)
func at_() -> Vector3: return shop.to_local(town.eye.global_position)

func hit(y: float) -> Vector3:      # 눈길이 그 높이의 판에 닿는 자리
	var d := ray()
	var e := at_()
	if d.y>-.02: return Vector3(-9,y,0)
	return e+d*((y-e.y)/d.y)

func near_(p: Vector3,r: float) -> bool:      # 눈길이 p 곁을 지나나
	var d := ray()
	var e := at_()
	var t := (p-e).dot(d)
	return t>0. and (e+d*t).distance_to(p)<r

# ---- 늘 하는 일. 걷기 대신 앉은 몸을 움직인다(Street.gd 의 body)
func drive(delta: float) -> void:
	var want := EYE
	var d := Vector2(wrapf(town.turn.x-base(),-PI,PI),town.turn.y)
	if state not in [SIT,STAND]:
		town.turn.x = base()+clampf(d.x,-1.9,1.9)
		town.turn.y = clampf(town.turn.y,-1.15,.7)
		if state==EAT or state==STICK: want = Vector3(-.66,1.345,SEAT.z) if phase>=3 and bite else Vector3(-.50,1.33,SEAT.z)
		elif state in [PICK,WAIT] : want = Vector3(-.30,1.45,SEAT.z)
		elif state==TAKE: want = Vector3(-.56,1.50,SEAT.z).lerp(Vector3(-.50,1.33,SEAT.z),smoothstep(.5,1.3,since))
		elif state==GIVE: want = Vector3(-.50,1.33,SEAT.z).lerp(Vector3(-.56,1.50,SEAT.z),smoothstep(.1,.8,since))
		elif state==SERVED: want = Vector3(-.58,1.53,SEAT.z) if reached else Vector3(-.42,1.50,SEAT.z)
		elif state==BILL: want = Vector3(-.36,1.42,SEAT.z-.03)
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): want += Vector3(-.10,-.03,0)
		want = want.lerp(EYE+Vector3(.06,.03,0),smoothstep(.7,1.4,absf(d.x)))      # 옆을 볼 때는 등을 편다
		want += Vector3(.05,.05,0)*drink
		want.y += .0035*sin(town.clock*1.5)+.004*sin(chew*11.)*minf(chew,1.)
		want.z += -.02*sin(d.x)
	if state==SIT:
		var u := smoothstep(0.,1.,since/1.05)
		eye = from.lerp(want,u)+Vector3(0,.05*sin(u*PI),0)
		town.turn = Vector2(lerp_angle(from_turn.x,base(),u),lerpf(from_turn.y,-.30,u))
		if since>1.05: go(PICK)
	elif state==STAND:
		var u := smoothstep(0.,1.,since/.9)
		eye = from.lerp(Vector3(.42,1.6,SEAT.z+.05),u)
		if since>.9:
			town.body = null
			town.eye.fov = wide
			focus = 0.
			town.going = Vector3.ZERO
			if shop.guests: shop.guests.left(paid or ordered<0)
			if paid or ordered<0: reset()
			go(FREE)
	else:
		eye = eye.lerp(want,1.-exp(-delta*5.))
	town.eye.global_position = shop.to_global(eye)
	nod = lerpf(nod,-.24 if state==EAT and bite and phase>=3 else 0.,1.-exp(-delta*7.))
	town.eye.rotation = Vector3(town.turn.y+nod,town.turn.x,0)
	if wide==0.: wide = town.eye.fov
	var close := state in [STICK,EAT] or state==BILL and tray.visible
	focus = lerpf(focus,1. if close and absf(d.x)<.8 and town.turn.y<-.35 else 0.,1.-exp(-delta*2.6))
	town.eye.fov = lerpf(wide,50.,focus)      # 들여다보면 눈앞의 것만 크게 들어온다

func base() -> float: return PI*.5+shop.global_rotation.y

func voice(words: String,loud := 1.,who: Node3D = null,tall := 1.45) -> void:
	if not town.voices().allowed(): return
	var w: Node3D = who if who else shop.greeter
	town.voices().say(words,w,{"mouth":Vector3(0,tall,0),"head":.21,"look":"chef" if w==shop.chef else "mate","loud":loud,"to":"me"},town.clock)
	say_("말: "+words)

# 주문을 부르고 만드는 동안 점원과 주방장은 이 장면의 것이다
func lend(name: String,on: bool) -> void:
	if not shop.folk: return
	var one: RefCounted = shop.folk.all[name]
	one.staged = on
	one.led = on
	if on:
		one.talking = false
		one.turn = 0.
		one.until = -1.
	if name=="mate": busy_mate = on
	else: busy_chef = on
	if not on:
		var node: Node3D = one.node
		node.set_meta("heading",one.home)

func tick(delta: float) -> void:
	if not hands: furnish()
	since += delta
	if shop.folk: shop.folk.quiet = state!=FREE
	press = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E)
	if not press or state!=EAT: gulping = false
	press2 = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or gulping
	tap = press and not held
	let = held and not press
	held = press
	held2 = press2
	chew = maxf(0.,chew-delta)
	choose()
	match state:
		FREE: afoot(delta)
		PICK: pick(delta)
		WAIT,SERVED: wait(delta)
		TAKE: take(delta)
		STICK: stick(delta)
		EAT: eat(delta)
		GIVE: give(delta)
		BILL: bill(delta)
	if state not in [FREE,SIT,STAND]:
		if state!=EAT or not bite: sides(delta)
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			nudge += delta
			if nudge>.40 and state not in [TAKE,GIVE,STICK] and not bite and drink<.05: rise()
		else: nudge = 0.
	elif state!=FREE: nudge = 0.
	heard(delta)
	work(delta)
	if bowl:
		bowl.tick(delta)
	if stool: stool.visible = state==FREE or state==STAND and since>.5
	var e := at_()
	hands.tick(delta,e,Vector3(0,0,-1) if state!=FREE else shop.global_basis.inverse()*town.eye.global_basis.x,Vector3(-1,0,0))

func rise() -> void:
	from = eye
	nudge = 0.
	ring(SEAT,"creak",-4.)
	go(STAND)

func reset() -> void:
	if bowl:
		bowl.clear()
		bowl = null
	tray.close()
	ordered = -1
	paid = false
	asked = false
	board.visible = true
	fold = 0.
	nod_t = -1.
	lay_board()
	did.clear()
	cook_t = -1.
	water = 1.
	eaten = 0
	slurps = 0
	dash = 0
	if shop.slips: shop.order_word = ""
	lend("mate",false)
	lend("chef",false)
	shop.greeter.position = HOME
	shop.chef.position = COOK

# ---- 서 있을 때: 빈 걸상을 보고 누르거나, 걸상 쪽으로 걸어 들어가면 앉는다
func afoot(delta: float) -> void:
	var p := at_()
	if ordered>=0 and not paid:
		if did.has("served") and p.z>-1.9 and not asked:      # 돈을 안 내고 나서면 한 번 부른다
			asked = true
			if shop.folk:      # 말 대신 점원과 주방장이 돌아본다
				for who: String in ["mate","chef"]: shop.folk.all[who].until = town.clock+3.
			voice("손님, 계산이요!",1.1)
		if p.z>3.:
			reset()
			if shop.guests: shop.guests.left(true)
	var seen := false
	for i: int in SEATS:      # 빈자리 가운데 보고 있는 것. 시켜 둔 것이 있으면 그 자리뿐이다
		if ordered>=0 and not paid and i!=no or shop.guests and not shop.guests.open_(i): continue
		var z: float = SEATS[i]
		var close := p.y<2.2 and p.x>-.1 and p.x<1.5 and Vector2(p.x-SEAT.x,p.z-z).length()<1.75
		if close and (near_(Vector3(SEAT.x,.55,z),.34) or near_(Vector3(HERE.x,HERE.y,z),.45) or near_(Vector3(PASS.x,PASS.y,z),.4)):
			if i!=no:
				move_to(i)
				nudge = 0.
			seen = true
			break
	glow(stool,1. if seen else 0.)
	var push := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	nudge = nudge+delta if seen and push and p.x<.36 and absf(p.z-SEAT.z)<.55 and ray().x<-.5 else 0.
	if seen and tap or nudge>.35:
		sit()

func sit() -> void:
	if shop.guests: shop.guests.sat(no)
	from = at_()
	from_turn = town.turn
	eye = from
	town.body = self
	tip = HERE+Vector3(.1,.16,-.12)
	ring(SEAT,"creak",-2.)
	mine_("cloth_soft",1.)
	town.foresee(["mate_bow"],shop.to_global(HOME),[to_me()+shop.global_rotation.y])
	nudge = 0.
	go(SIT)

# ---- 고르기
func pick(_delta: float) -> void:
	if ordered>=0:      # 일어섰다가 다시 앉은 것
		if paid: return
		go(WAIT if not bowl or not did.has("served") else EAT if bowl.position.distance_to(HERE)<.1 and did.has("sticks") else SERVED)
		return
	var n := board.transform.basis.z
	var e := at_()
	var d := ray()
	var t := (board.position+n*.009-e).dot(n)/d.dot(n)
	var q := board.transform.affine_inverse()*(e+d*t)
	var on := t>0. and absf(q.x)<.19 and q.y>-.02 and q.y<.25
	aim = clampi(int((q.x+.172)/.344*3.),0,2) if on else -1
	glow(board,.5 if on else .0)
	if on:
		var f := e+d*t+n*(.006 if press else .028)
		hands.reach("point",f,1. if press else .7,22.)
		if tap:
			ordered = aim
			ring(BOARD,"tick",6.)
			say_("주문 "+WORD[ordered])
			go(WAIT)
			nod_t = 0.
			var turn: float = shop.global_rotation.y
			town.foresee(["me_mate_side","me_mate_lay","me_mate_dip","me_mate_pour"],shop.to_global(Vector3(-1.72,0,SEAT.z)),[turn+PI*.5,turn-PI*.5])
			town.foresee(["me_chef_carry","me_chef_tip","me_chef_top","me_chef_give"],shop.to_global(Vector3(-1.72,0,SEAT.z)),[turn+PI*.5])

# 점원 자리에서 나를 보는 쪽
func to_me() -> float: return atan2(SEAT.x-HOME.x,SEAT.z-HOME.z)

# 주문이 들어갔다는 것을 말 없이 보인다: 점원이 내 쪽으로 돌아 고개를 숙이고, 그동안 내 차림표는 상에 탁 눕는다. 그다음에야 받아 적는다
const NOD := 1.7
func heard(delta: float) -> void:
	if ordered<0: return
	if fold<1.:
		fold = minf(1.,fold+delta/.34) if nod_t<0. or nod_t>.22 else 0.
		lay_board()
		if fold>=1.: ring(BOARD,"bowl",-4.)
	if nod_t<0.: return
	if nod_t==0.:
		if shop.guests and shop.guests.working(): return      # 다른 손님 일을 마치고 온다
		lend("mate",true)
	nod_t += delta
	pose(shop.greeter,HOME,lerp_angle(PI*.5,to_me(),smoothstep(0.,.25,nod_t)*(1.-smoothstep(NOD-.25,NOD,nod_t))),"mate_bow",maxf(0.,nod_t-.12))
	if nod_t>=NOD:
		nod_t = -1.
		lend("mate",false)
		did.clear()
		cook_t = 0.
		shop.take_order(WORD[ordered])
		ring(HOME+Vector3(0,1.2,0),"page",2.)

func lay_board() -> void:      # 밑변이 내 쪽으로 미끄러지며 뒤로 눕는다
	board.transform = Transform3D(Basis(Vector3.UP,PI*.5)*Basis(Vector3.RIGHT,lerpf(-.20,-PI*.5,fold*fold)),BOARD+Vector3(.20*smoothstep(0.,1.,fold),.003*fold,0))

func once(name: String,when: float) -> bool:
	if cook_t>=when and not did.has(name):
		did[name] = true
		return true
	return false

func span(a: float,b: float) -> bool: return cook_t>=a and cook_t<b

# a 에서 b 로 걸음. 걷는 동안 몸은 가는 쪽을 본다
func walk(node: MeshInstance3D,a: Vector3,b: Vector3,t0: float,t1: float,clip: String,end_heading := PI*.5) -> void:
	var u := clampf((cook_t-t0)/(t1-t0),0.,1.)
	node.position = a.lerp(b,u*u*(3.-2.*u)*.5+u*.5)
	var way := b-a
	var h := atan2(way.x,way.z)
	node.set_meta("heading",lerp_angle(h,end_heading,smoothstep(.75,1.,u)) if u>.2 else lerp_angle(node.get_meta("heading"),h,.25))
	town.play(node,clip,(cook_t-t0)/pace)

# ---- 만드는 차례. 점원이 적고(0) → 줄에 집고 → 그릇을 놓고 → 국물을 두 번 붓고, 주방장이 면을 털어 담고 고명을 얹어 내민다
const LAY := 4.3
const DIP1 := 6.3
const POUR1 := 7.9
const DIP2 := 9.9
const POUR2 := 11.5
const CARRY := 13.4
const TIP := 15.4
const DRESS := 17.9
const PUSH_ := 23.3
func work(delta: float) -> void:
	if cook_t<0.: return
	if state==BILL or did.has("bill"):
		return
	pace = 1.      # 문 옆자리는 국물 솥에서 멀다. 점원이 오가는 동안만 차례를 늦춰 걸음이 미끄러지지 않게 한다
	if SEAT.z>-2.:
		for leg: Vector3 in [Vector3(3.7,LAY,.38),Vector3(LAY+1.27,DIP1,.45),Vector3(DIP1+1.3,POUR1+.1,.28),Vector3(POUR1+1.55,DIP2,.30),Vector3(DIP2+1.3,POUR2+.1,.28)]:
			if cook_t>=leg.x and cook_t<leg.y: pace = leg.z
	cook_t += delta*pace
	var mate: MeshInstance3D = shop.greeter
	var chef: MeshInstance3D = shop.chef
	var t := cook_t
	var stand := Vector3(-1.72,0,SEAT.z)
	var pot := Vector3(-2.12,0,-3.20)
	var wait_ := Vector3(-1.78,0,minf(HOME.z,SEAT.z-.93))      # 주방장이 지나가게 비켜서는 데
	if once("mate",0.): lend("mate",true)
	# 점원
	if t<3.7:      # 적고 집는 것은 가게의 orders() 가 한다
		pass
	elif t<LAY: walk(mate,HOME,stand,3.7,LAY,"me_mate_side")
	elif t<LAY+1.27:
		mate.position = stand
		mate.set_meta("heading",PI*.5)
		town.play(mate,"me_mate_lay",t-LAY)
	elif t<DIP1: walk(mate,stand,pot,LAY+1.27,DIP1,"me_mate_side",-PI*.5)
	elif t<DIP1+1.3: pose(mate,pot,-PI*.5,"me_mate_dip",t-DIP1)
	elif t<POUR1+.1: turn(mate,pot,stand,DIP1+1.3,POUR1+.1)
	elif t<POUR1+1.55: pose(mate,stand,PI*.5,"me_mate_pour",t-POUR1-.1)
	elif t<DIP2: walk(mate,stand,pot,POUR1+1.55,DIP2,"me_mate_side",-PI*.5)
	elif t<DIP2+1.3: pose(mate,pot,-PI*.5,"me_mate_dip",t-DIP2)
	elif t<POUR2+.1: turn(mate,pot,stand,DIP2+1.3,POUR2+.1)
	elif t<POUR2+1.6: pose(mate,stand,PI*.5,"me_mate_pour",t-POUR2-.1)
	elif t<CARRY+.9: walk(mate,stand,wait_,POUR2+1.6,CARRY+.9,"me_mate_side")
	elif t<PUSH_+3.: pose(mate,wait_,PI*.5,"mate_wipe",-1.)
	elif t<PUSH_+4.2: walk(mate,wait_,HOME,PUSH_+3.,PUSH_+4.2,"me_mate_side")
	elif once("mate_back",PUSH_+4.2):
		mate.position = HOME
		lend("mate",false)
	if once("lay",LAY+.56):
		bowl = load("res://pixel/Bowl.gd").new()
		shop.add_child(bowl)
		bowl.position = PASS
		bowl.rotation.y = .6
		bowl.make(town,ordered)
		ring(PASS,"bowl",-1.)
	if once("dip1",DIP1+.45) or once("dip2",DIP2+.45): ring(shop.STOCK+Vector3(0,.6,0),"plunge",-9.)
	if t>POUR1+.55 and t<POUR2+1.3 and bowl:
		if once("pour1",POUR1+.55) or once("pour2",POUR2+.55):
			ring(PASS,"pour",-3.)
			bowl.ripple(Vector3(.01,0,0),1.2)
		if t<POUR1+1.2: bowl.pour(.5*smoothstep(POUR1+.55,POUR1+1.2,t))
		elif t>POUR2+.55: bowl.pour(.5+.5*smoothstep(POUR2+.55,POUR2+1.2,t))
		if span(POUR1+.55,POUR1+1.15) or span(POUR2+.55,POUR2+1.15):
			if fmod(t,.12)<delta: bowl.ripple(Vector3(.02*sin(t*9.),0,.02*cos(t*7.)),.8)
	# 주방장
	var mid := Vector3(-2.14,0,maxf(-2.6,SEAT.z-.35))
	var by := Vector3(-1.74,0,SEAT.z)
	if once("chef",CARRY-.3): lend("chef",true)
	if t>=CARRY and t<TIP:
		if t<CARRY+1.3: walk(chef,COOK,mid,CARRY,CARRY+1.3,"me_chef_carry")
		else: walk(chef,mid,by,CARRY+1.3,TIP,"me_chef_carry")
	elif t>=TIP and t<TIP+2.18: pose(chef,by,PI*.5,"me_chef_tip",t-TIP)
	elif t>=TIP+2.18 and t<DRESS: pose(chef,by,PI*.5,"me_chef_top",0.)
	elif t>=DRESS and t<PUSH_: pose(chef,by,PI*.5,"me_chef_top",fposmod(t-DRESS,2.))
	elif t>=PUSH_ and t<PUSH_+1.8: pose(chef,by,PI*.5,"me_chef_give",t-PUSH_)
	elif t>=PUSH_+1.8 and t<PUSH_+4.4: walk(chef,by,COOK,PUSH_+1.8,PUSH_+4.4,"chef_walk" if town.people.clips.has("chef_walk") else "me_chef_carry",0.)
	elif once("chef_back",PUSH_+4.4):
		chef.position = COOK
		lend("chef",false)
	for k in 2:
		if once("flick%d"%k,TIP+.20+.33*k): ring(PASS+Vector3(-.2,.2,0),"flick",2.)
	if once("noodle",TIP+1.25):
		bowl.noodles()
		bowl.splash(6,.55)
		bowl.ripple(Vector3.ZERO,2.)
		ring(PASS,"plop",-2.)
	if bowl:
		if did.has("noodle") and t<PUSH_ and bowl.soup<bowl.FULL: bowl.soup = move_toward(bowl.soup,bowl.FULL,delta*.03)
		var n: int = bowl.TOPS[ordered].size()
		for i in n:
			if once("top%d"%i,DRESS+.55+5.*i/n):
				bowl.topping(i)
				ring(PASS,"plop",-9.)
	if t>=PUSH_+.35 and t<PUSH_+.95 and bowl and state==WAIT: bowl.position = PASS+Vector3(.035,0,0)*smoothstep(PUSH_+.35,PUSH_+.9,t)
	if once("slide",PUSH_+.35): ring(PASS,"bowl",-6.)
	if once("word",PUSH_+.7): voice("%s, 나왔습니다."%WORD[ordered],1.,chef,1.57)
	if once("served",PUSH_+.95) and state==WAIT: go(SERVED)

func pose(node: MeshInstance3D,p: Vector3,h: float,clip: String,t: float) -> void:
	node.position = p
	node.set_meta("heading",h)
	town.play(node,clip,t)

# 국자를 든 채 돌아선다
func turn(node: MeshInstance3D,a: Vector3,b: Vector3,t0: float,t1: float) -> void:
	if pace<1.:      # 먼 자리로는 걸어간다
		walk(node,a,b,t0,t1,"me_mate_side")
		return
	var u := smoothstep(t0,t1,cook_t)
	pose(node,a.lerp(b,u),lerpf(-PI*.5,PI*.5,u) ,"me_mate_dip",1.25)

# ---- 기다리는 동안과 나온 그릇
func wait(_delta: float) -> void:
	glow(board,0.)
	if ordered>=0 and since>3. and board.visible and state==SERVED: board.visible = false
	if state!=SERVED:
		if did.has("served") and bowl: go(SERVED)
		return
	var seen := mark=="bowl"
	reached = seen
	if seen:
		near_bowl()
	if seen and tap:
		from = bowl.position
		go(TAKE)

# 두 손이 그릇의 양옆 테두리를 잡는다. 오른손은 −z, 왼손은 +z
func carry(shut: float,quick := 40.) -> void:
	hands.hold("bowl_r",held_bowl(),shut,quick,.05)
	hands.hold("bowl_l",held_bowl(),shut,quick,.05)

# 그릇은 제 축으로 돌려 놓았을 수 있다. 손은 그릇의 기울기만 따른다
func held_bowl() -> Transform3D: return Transform3D(Basis(Vector3.BACK,-tilt),bowl.position)

# 누르면 들게 된다는 뜻으로 두 손이 그릇 곁에 마중 나가 있다
func near_bowl() -> void:
	hands.hold("bowl_r",Transform3D(Basis.IDENTITY,bowl.position+Vector3(.012,.0,-.010)),.5,9.)
	hands.hold("bowl_l",Transform3D(Basis.IDENTITY,bowl.position+Vector3(.012,.0,.010)),.5,9.)

func take(_delta: float) -> void:
	board.visible = false
	var u := smoothstep(.22,1.25,since)
	var p := from.lerp(HERE,u)
	p.y = lerpf(from.y,HERE.y,smoothstep(.45,1.,u))+.055*sin(clampf(u*1.25,0.,1.)*PI)
	bowl.position = p
	if since>.25 and fmod(since,.25)<_delta: bowl.ripple(Vector3(.05*sin(since*8.),0,.05),.35)
	carry(1.)
	if since<.05: ring(from,"bowl",-10.)
	if since>1.3:
		ring(HERE,"bowl",-2.)
		if did.has("sticks"): go(EAT)
		else: go(STICK)

# 통에서 젓가락을 뽑아 둘로 쪼갠다
func stick(_delta: float) -> void:
	var t := since
	if t<.15: carry(0.)
	elif t<.30: hands.reach("stick",HERE+Vector3(.06,.27,-.10),.9,14.)      # 그릇 위로 넘겨 뻗는다
	elif t<.62: hands.reach("stick",CUP+Vector3(.02,.19,0),.9,11.)
	elif t<1.15: hands.reach("stick",HERE+Vector3(.10,.20,-.02),1.,9.)
	else: hands.reach("stick",HERE+Vector3(.08,.15,-.03),maxf(0.,1.-(t-1.15)*9.),14.)
	if t>.52 and not did.has("pull"): did["pull"] = true; ring(CUP,"tick",4.)
	if t>1.15 and not did.has("sticks"): did["sticks"] = true; mine_("snap",-2.)
	if t>1.5:
		tip = hands.where("stick")
		go(EAT)

# ---- 먹기
func eat(delta: float) -> void:
	if press2 and not bite and mark not in ["water","chili"] and sip<=0. and shake<=0. or drink>.001:
		sup(delta)
		if drink>.001: return
	# 젓가락은 눈길이 닿은 데 위에서 기다린다
	var g := hit(HERE.y+maxf(bowl.soup,.035))-bowl.position
	g.y = 0.
	var over := mark=="bowl"
	if sip>0. or shake>0.: return      # 왼손이 다른 것을 들고 있다
	if bite=="":
		if mark=="pass":      # 다 먹고 턱을 보면 그릇을 올려 놓는다
			near_bowl()
			if tap:
				from = bowl.position
				go(GIVE)
			return
		if over:
			var q := Vector2(g.x,g.z).limit_length(.078)
			tip = tip.lerp(bowl.position+Vector3(q.x,.115,q.y),1.-exp(-delta*14.))
			hands.reach("stick",tip,.15,40.)
			hands.hold("bowl_l",held_bowl(),1.,12.,.05)
			if tap or press and since>.4 and chew<.05: grab(Vector3(q.x,0,q.y))
		elif not looking_side():
			tip = tip.lerp(bowl.position+Vector3(.12,.13,-.10),1.-exp(-delta*6.))
			hands.reach("stick",tip,.6,30.)
		return
	clock += delta
	bitten(delta,over,g)

func grab(q: Vector3) -> void:
	var p: Transform3D = bowl.transform.affine_inverse()
	var local := p.basis*q
	which = bowl.nearest_top(local)
	bite = "top" if which>=0 else "noodle"
	if bite=="noodle": which = bowl.nearest_bundle(local)
	if which<0:      # 건질 것이 없다. 국물만 휘젓는다
		bite = ""
		bowl.ripple(local,.8)
		since = 0.
		gulping = bowl.left()==0      # 면이 없으면 그대로 그릇을 든다
		return
	clock = 0.
	phase = 0
	from = tip

func mouth() -> Vector3:
	var b: Basis = shop.global_basis.inverse()*town.eye.global_basis
	return at_()-b.z*.168-b.y*.082

func bitten(delta: float,_over: bool,g: Vector3) -> void:
	var place: Vector3
	if bite=="top": place = bowl.transform*bowl.tops[which].node.position
	else: place = bowl.transform*Vector3(bowl.strands[which].at.x*.9,bowl.strands[which].y,bowl.strands[which].at.y*.9)
	var t := clock
	var shut := 0.
	var swing := Vector3(g.x,0,g.z).limit_length(.12)*.35
	match phase:
		0:      # 담근다
			tip = from.lerp(place+Vector3(0,.004,0),smoothstep(0.,.20,t))
			shut = .15
			if t>.13 and not did.has("dip"): did["dip"] = true; bowl.ripple(bowl.transform.affine_inverse()*place,1.1); ring(place,"dip",-7.)
			if t>.22: phase = 1; clock = 0.
		1:      # 집는다
			tip = place+Vector3(0,.004,0)
			shut = smoothstep(0.,.13,t)
			if t>.15:
				phase = 2
				clock = 0.
				did.erase("dip")
				from = tip
				if bite=="noodle": bowl.lift(which)
				else: bowl.tops[which]["held"] = true
		2:      # 들어 올린다. 한 번 누르면 입까지 간다
			shut = 1.
			var long := .62 if bite=="noodle" else .34
			var u := smoothstep(0.,long,t)
			var high := bowl.position+Vector3(.05,.195 if bite=="noodle" else .15,0)+swing
			tip = from.lerp(high,u)+Vector3(0,0,.004*sin(t*9.))
			if bite=="noodle" and fmod(t,.14)<delta and t<.5: bowl.ripple(bowl.transform.affine_inverse()*place,.6)
			if t>long+.10: phase = 3; clock = 0.; from = tip
		3:      # 입으로
			shut = 1.
			tip = from.lerp(mouth(),smoothstep(0.,.34,t))
			if t>.34:
				phase = 4
				clock = 0.
				if bite=="noodle":
					slurps += 1
					mine_("slurp",3.)
				else: mine_("bite",-5.)
		4:      # 먹는다. 면은 누르고 있는 만큼 세게 빨아들인다
			shut = 1.
			tip = tip.lerp(mouth(),1.-exp(-delta*16.))
			if bite=="noodle":
				var hard := 1.25 if press else .7
				if clock>.25 and not did.has("fleck") and press:
					did["fleck"] = true
					bowl.splash(3,1.)
					stare_at_me()
				if t*hard>.82: swallow(); return
			else:
				var top: Dictionary = bowl.tops[which]
				if t>.16: swallow(); return
	var pull := 0.
	if bite=="noodle" and phase==4: pull = clampf(t*(1.25 if press else .7)/.82,0.,.97)
	hands.reach("stick",tip,shut,60.,.26 if phase>=3 else 0.)
	if phase<3: hands.hold("bowl_l",held_bowl(),1.,14.,.05)
	if bite=="noodle": bowl.sway(delta,tip,Vector3(0,0,1),pull,1. if press else .6)
	elif phase>=2: hang_top()

func hang_top() -> void:
	var node: Node3D = bowl.tops[which].node
	node.global_transform = shop.global_transform*Transform3D(Basis(Vector3.UP,.3)*Basis(Vector3.BACK,-.5 if bowl.tops[which].title in ["pork","nori"] else -.15),tip+Vector3(-.012,-.006,0))

func swallow() -> void:
	if bite=="noodle":
		bowl.rope.visible = false
		eaten += 1
		chew = 1.3
		bowl.soup = maxf(.012,bowl.soup-.0009)
	else:
		var t: Dictionary = bowl.tops[which]
		t.bites -= 1
		t["held"] = false
		t.node.set_meta("fall",.06)
		chew = .9
		if t.bites<=0:
			t.gone = true
			t.node.visible = false
			eaten += 1
		else: nibble(t)
	say_("삼킴 %s, 남은 면 %d 국물 %.3f"%[bite,bowl.left(),bowl.soup])
	bite = ""
	since = 0.
	did.erase("fleck")

# 베어 문 자국. 큰 것은 이 자국대로, 모아 놓은 것은 몇 개씩 줄어든다
func nibble(t: Dictionary) -> void:
	if t.title in ["pork","egg","nori"]:
		var far: float = [.0,.036,.026,.018][clampi(t.all-t.bites,0,3)] if t.title!="egg" else .030
		var r := .024 if t.all-t.bites<2 else .030
		for child: GeometryInstance3D in t.node.get_children(): child.set_instance_shader_parameter("bite",Vector4(far,0.,.006,r))
	else:
		t.node.scale = Vector3.ONE*(.62+.38*t.bites/t.all)
		t.home = t.home.scaled_local(Vector3.ONE*.85)

# 크게 후루룩거리면 옆자리가 흘긋 본다
func stare_at_me() -> void:
	if not shop.folk or slurps%4!=1 or town.clock<stare: return
	stare = town.clock+22.
	var one: RefCounted = shop.folk.all["girl" if slurps%8==1 else "grandpa"]
	one.side = shop.folk.side_to(one,at_())
	one.gaze = Vector3.INF
	one.late = town.clock+.5
	one.until = town.clock+2.2
	say_("옆자리가 봄")

# ---- 국물 마시기. 두 손으로 들어 입에 대고 기울인다
func sup(delta: float) -> void:
	var b: Basis = shop.global_basis.inverse()*town.eye.global_basis
	drink = move_toward(drink,1. if press2 else 0.,delta/(.62 if press2 else .5))
	var u := smoothstep(0.,1.,drink)
	var need: float = atan((.078-bowl.soup)/.104)+.05
	tilt = lerpf(tilt,clampf(need,0.,1.22) if drink>=1. else .10*u,1.-exp(-delta*(3.2 if drink>=1. else 9.)))
	var lip: Vector3 = at_()-b.z*.135-b.y*.088      # 그릇의 이쪽 테두리가 닿는 자리
	var yaw: float = bowl.rotation.y
	var lean := Basis(Vector3.BACK,-tilt)      # 내 쪽(+x)이 낮아진다
	var near_rim := lean*Vector3(.104,.079,0)
	var goal: Vector3 = lip-near_rim
	bowl.transform = Transform3D(lean*Basis(Vector3.UP,yaw),HERE.lerp(goal,u)+Vector3(0,.03*sin(u*PI),0))
	carry(1.,60.)
	if drink>=1. and bowl.soup>FLOOR_ and tilt>need-.09:
		bowl.soup = maxf(FLOOR_,bowl.soup-delta*(.0085 if bowl.left()==0 else .0055))
		gulp -= delta
		if gulp<=0.:
			gulp = .62
			mine_("gulp",-4.)
			bowl.ripple(bowl.transform.basis.inverse()*Vector3(.08,0,0),1.)
		if bowl.soup<=FLOOR_:
			say_("다 비움")
			did["empty"] = true
	if drink<=0.:
		tilt = 0.
		bowl.transform = Transform3D(Basis(Vector3.UP,yaw),HERE)
		ring(HERE,"bowl",-4.)
		tip = HERE+Vector3(.12,.13,-.10)
const FLOOR_ := .0125

# ---- 곁의 것: 물잔과 고추기름
func looking_side() -> bool: return mark in ["water","chili"]

func off_(p: Vector3) -> float:      # 눈길이 p 에서 벗어난 거리
	var d := ray()
	var e := at_()
	var t := (p-e).dot(d)
	return (e+d*t).distance_to(p) if t>0. else 99.

# 손이 갈 것 하나를 고른다. 이미 가 있는 것은 범위를 넓게, 새것은 좁게 본다
func choose() -> void:
	if bite or sip>0. or shake>0. or drink>.001: return
	var list := {}
	if state==SERVED and bowl: list["bowl"] = off_(bowl.position+Vector3(0,.05,0))/.16
	if state==EAT:
		var g := hit(HERE.y+maxf(bowl.soup,.035))-bowl.position
		list["bowl"] = Vector2(g.x,g.z).length()/.135
		if eaten>0:      # 첫 입을 먹어야 곁의 것이 열린다
			list["chili"] = off_(CHILI+Vector3(0,.05,0))/.062
			if water>.05: list["water"] = off_(WATER+Vector3(0,.05,0))/.070
		if (bowl.left()<=2 or since>6.) and ray().y>-.55:      # 남겼어도 한참 손을 안 대면 돌려줄 수 있다
			list["pass"] = off_(PASS+Vector3(0,.03,0))/.20
	var best := ""
	var least := 1.
	for k: String in list:
		var far: float = list[k]*(.72 if k==mark else 1.)
		if far<least:
			least = far
			best = k
	mark = best

func sides(delta: float) -> void:
	var w := mark=="water" and water>.05 and shake<=0.
	if w and tap or sip>0.:
		sip = move_toward(sip,1. if press and w or press and sip>.3 else 0.,delta/.55)
		var u := smoothstep(0.,1.,sip)
		var b: Basis = shop.global_basis.inverse()*town.eye.global_basis
		cup.transform = Transform3D(Basis(Vector3.BACK,-.75*smoothstep(.6,1.,u)),WATER.lerp(at_()-b.z*.14-b.y*.15,u))
		hands.hold("cup_l",cup.transform*Transform3D(Basis.IDENTITY,Vector3(0,.045,0)),1.,50.,lerpf(.05,-.24,u))      # 마실 때는 팔꿈치를 몸에 붙인다
		if sip>=1.:
			gulp -= delta
			if gulp<=0.: gulp = .6; mine_("gulp",-6.); water -= .2
		if sip<=0.: ring(WATER,"tick",3.)
		return
	elif w: hands.reach("cup_l",WATER+Vector3(.04,.06,.05),0.,8.,.05)
	glow(cup,1. if w else 0.)
	var c := state==EAT and mark=="chili"
	glow(oil,1. if c else 0.)
	if c and tap and shake<=0.: shake = .001
	if shake>0.:      # 병을 들어 그릇 위에서 두어 번 턴다
		shake += delta
		var over := bowl.position+Vector3(-.075,.185,0)
		var u := smoothstep(0.,.35,shake)*(1.-smoothstep(1.05,1.45,shake))
		var tap_ := maxf(0.,sin((shake-.4)*TAU*2.6))*float(shake>.4 and shake<1.05)
		oil.transform = Transform3D(Basis(Vector3.BACK,-2.05*smoothstep(.2,.42,shake)*(1.-smoothstep(1.02,1.2,shake))),CHILI.lerp(over,u)+Vector3(0,-.02*tap_,0))
		hands.hold("cup_l",oil.transform*Transform3D(Basis(Vector3.UP,-.75),Vector3(0,.026,0)),1.,50.,.24)
		var k := int((shake-.4)*2.6)
		if shake>.45 and shake<1.05 and k!=dash%10:
			dash = (dash/10+1)*10+k
			bowl.red = minf(1.,bowl.red+.16)
			bowl.ripple(Vector3(bowl.dice.randf_range(-.04,.04),0,bowl.dice.randf_range(-.04,.04)),.7)
			ring(HERE,"tick",-2.)
			if bowl.red>.7 and not did.has("hot"):      # 이만큼 치는 손님은 주방장도 돌아본다
				did["hot"] = true
				if shop.folk and not busy_chef: shop.folk.all.chef.until = town.clock+2.6
				say_("주방장이 봄")
		if shake>1.5:
			shake = 0.
			oil.transform = Transform3D(Basis.IDENTITY,CHILI)
	elif c: hands.hold("cup_l",Transform3D(Basis(Vector3.UP,-.75),CHILI+Vector3(0,.04,.07)),0.,8.,.24)

# ---- 그릇을 턱에 올리면 다 먹었다는 뜻이다
func give(_delta: float) -> void:
	var u := smoothstep(.2,1.15,since)
	var p := HERE.lerp(PASS,u)
	p.y = lerpf(HERE.y,PASS.y,smoothstep(0.,.55,u))+.03*sin(u*PI)
	bowl.position = p
	carry(1.)
	if since>1.2:
		ring(PASS,"bowl",0.)
		go(BILL)
		did["bill"] = true
		cook_t = -1.
		lend("mate",true)
		lend("chef",false)
		shop.chef.position = COOK

# 점원이 돈 접시를 내고 → 내가 한 닢씩 놓고 → 거두며 인사한다
func bill(delta: float) -> void:
	var mate: MeshInstance3D = shop.greeter
	if shop.guests and shop.guests.working() and not did.has("came"):      # 다른 손님 일을 마치고 온다
		since = 0.
		return
	if not did.has("came"):
		did["came"] = true
		lend("mate",true)
	var t := since
	var stand := Vector3(-1.66,0,SEAT.z-.21)
	cook_t = t
	if not paid and not tray.visible:
		if t<.9: walk(mate,HOME,stand,0.,.9,"me_mate_side")
		else:
			pose(mate,stand,PI*.5,"me_mate_take",t-.9)
			if t>1.5:
				tray.ask(PRICE[ordered])
				if bowl.soup<=FLOOR_ and bowl.left()==0 and bowl.tops.all(func(a: Dictionary) -> bool: return a.gone): voice("깨끗이 드셨네요.",.8)
		cook_t = -1.
		return
	cook_t = -1.
	if not paid:
		if t<2.4: pose(mate,stand,PI*.5,"me_mate_take",t-.9)
		else: pose(mate,stand,PI*.5,"me_mate_side",0.)
		if tray.lay(hands,hit(TRAY.y+.012),tap,press):
			paid = true
			since = 0.
			say_("계산 끝")
	else:
		if t<1.6:
			pose(mate,stand,PI*.5,"me_mate_take",t)
			if t>.62:
				tray.sweep(smoothstep(.62,1.3,t),Vector3(-1.5,1.12,SEAT.z-.21))
			if t>.62 and not did.has("took"): did["took"] = true; ring(TRAY,"coin",-8.)
			if t>.95 and not did.has("bye"): did["bye"] = true; voice("감사합니다, 또 오세요.",1.)
		elif t<3.1:
			tray.close()
			pose(mate,stand,PI*.5,"mate_bow",t-1.6)
		elif t<4.4: pose(mate,stand.lerp(Vector3(-1.72,0,SEAT.z),smoothstep(3.1,3.5,t)),PI*.5,"me_mate_lay",maxf(0.,1.27-(t-3.1)))      # 빈 그릇을 거둔다
		elif bowl and bowl.visible:
			ring(PASS,"bowl",-5.)
			bowl.visible = false
			bowl.face_.visible = false
			bowl.soup = 0.
		elif t<5.4:
			cook_t = t
			walk(mate,Vector3(-1.72,0,SEAT.z),HOME,4.4,5.4,"me_mate_side")
			cook_t = -1.
		elif not did.has("home"):
			did["home"] = true
			mate.position = HOME
			lend("mate",false)
			go(DONE)
