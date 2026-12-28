extends "res://pixel/Shop.gd"
## 라멘집 満天丸. 그을린 삼나무 아래층에 2층 창이 앞으로 나온 집이고, 안은 앞뒤로 길쭉하다.
## 왼쪽은 거리로 창을 낸 주방과 긴 카운터, 오른쪽은 서랍 계단, 맨 안쪽은 좌식 자리다.
const WALK := [Vector2(-26.9,1.2),Vector2(-26.85,4.),Vector2(-26.85,5.2),Vector2(-27.3,6.2),Vector2(-27.3,8.4),Vector2(-27.3,6.2),Vector2(-26.85,5.),Vector2(-26.85,3.2),Vector2(-26.9,1.),Vector2(-30.,0.)]
# 앞면 그림에서 문이 난 자리(m): 왼쪽 끝, 위, 너비, 높이, 그리고 방의 깊이
const DOOR := [2.4375,5.,1.625,2.,7.4]
const LEFT := -3.1       # 주방 바깥벽
const RIGHT := 1.6
const BAR := -.55        # 카운터 앞판
const BACK := -4.95      # 주방이 끝나고 좌식 자리가 시작되는 곳
const WIRE := Vector2(-1.22,1.90)      # 주문표를 거는 줄(x, 높이)
const TURN := 11.        # 주문 하나가 도는 시간(초)
var chef: MeshInstance3D
var slips: Array[Node3D] = []
var front_: Node3D
var big_lamp: Node3D
var welcome: MeshInstance3D
var order: MeshInstance3D
var aye: MeshInstance3D

func inside(p: Vector3) -> bool:
	if p.z>-1.25:
		return p.x>-.45 and p.x<1.0 and p.z>-1.3
	return p.z>BACK-.05 and p.x>.12 and p.x<(1.15 if p.z>-2.5 else .72)

const DRIP := [-2.72,-.62,.88]
const DROP_EVERY := [3.1,4.7,2.6]
var clock_: Node3D
var lid: Node3D
var blade: Node3D
var bell: Node3D
var strip: Node3D
var drops: Array[Node3D] = []
var splashes: Array = []
var moths: Array = []

func build() -> void:
	tall = 2.75
	stride = 3.6
	still = true
	var n := int(deep/.07)
	var w := RIGHT-LEFT
	town.face("rm_kitchen",Vector3(LEFT,tall,0),Vector3.FORWARD,Vector3.DOWN,Vector2(-BACK,tall),Vector2.ZERO,null,Vector2i(70,1))
	town.face("rm_right",Vector3(RIGHT,tall,-deep),Vector3.BACK,Vector3.DOWN,Vector2(deep,tall),Vector2.ZERO,null,Vector2i(n,1))
	town.face("rm_kitchen_end",Vector3(LEFT,tall,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(1.9,tall))
	town.face("rm_part",Vector3(-1.2,tall,BACK),Vector3.FORWARD,Vector3.DOWN,Vector2(deep+BACK,tall),Vector2.ZERO,null,Vector2i(35,1))
	town.face("rm_nook",Vector3(-1.2,tall,-deep),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,tall))
	town.face("rm_floor",Vector3(LEFT,.02,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	town.face("rm_ceil",Vector3(LEFT,tall,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	for z: float in [-.9,-2.1,-3.3,-4.5]:
		box("rm_beam","rm_beam",Vector3((LEFT+RIGHT)*.5,tall-.17,z),.12,0.,0.,Vector2(w,.17))
	bar()
	kitchen()
	aisle()
	nook()
	worn()

# 앞뒤로 긴 카운터. 앞에서 보면 손님이 한 사람처럼 겹쳐 있다가 걸어 들어갈수록 하나씩 떨어져 나온다.
func bar() -> void:
	var z0 := -.9
	var long := -.12-BACK+z0
	town.face("rm_counter",Vector3(BAR,1.,z0-long),Vector3.BACK,Vector3.DOWN,Vector2(long,1.),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_counter",Vector3(BAR-.8,1.,z0),Vector3.RIGHT,Vector3.DOWN,Vector2(.8,1.))
	town.face("rm_countertop",Vector3(BAR,1.,z0-long),Vector3.BACK,Vector3.LEFT,Vector2(long,.56),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.56,1.25,z0-long),Vector3.BACK,Vector3.DOWN,Vector2(long,.25),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.56,1.25,z0-long),Vector3.BACK,Vector3.LEFT,Vector2(long,.25),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.81,1.25,z0),Vector3.RIGHT,Vector3.DOWN,Vector2(.25,.25))
	for k: Array in [["rm_set",-1.32],["rm_beer",-1.72],["rm_glass",-1.98],["rm_pitcher",-2.22],["rm_glass",-2.72],["rm_set",-2.98],["rm_glass",-3.48],["rm_beer",-3.72],["rm_glass",-4.12],["rm_set",-4.42]]:
		small(k[0],Vector3(BAR-.34+.07*sin(k[1]*9.),1.,k[1]))
	for z: float in [-1.12,-4.35]:
		small("rm_bowl",Vector3(BAR-.68,1.25,z))
	var seats := [-1.55,-2.3,-3.05,-3.8,-4.5]
	for z: float in seats:
		thing("rm_stool",Vector3(-.2,0,z),.05)
	for k: Array in [["suit_eat",0,.1],["grandpa_sit",1,.0],["girl_eat",3,.5],["worker_drink",4,.3]]:
		person(k[0],Vector3(-.22,.19,seats[k[1]]),-PI*.5,k[2])
	for k in 4:
		hang(Vector3(BAR-.22,1.98,-1.35-k*1.05),"ffc690",.80,2.9,k==1)
	# 천장 밑으로 내린 차림표
	for i in 13:
		var tag := thing("rm_tag%d"%i,Vector3(RIGHT-.05,2.05,-.62-i*.17),.03,true)
		tag.rotation.y = -PI*.5
		tag.visible = i<10 and i%2==0

# 상 위의 물건은 손에 잡히는 크기로 줄여 놓는다.
func small(title: String,at: Vector3) -> void:
	thing(title,at,.05).scale = Vector3.ONE*{"rm_beer":.52,"rm_bowl":.62,"rm_pitcher":.68,"rm_set":.70,"plant0":.55}.get(title,1.)

func kitchen() -> void:
	# 거리로 난 창 바로 뒤가 솥이다. 면을 터는 모습이 밖에서 보인다.
	box("rm_stove","rm_steel",Vector3(-2.38,0,-.62),.5,0.,0.,Vector2(1.25,.875))
	for k in 2:
		var at := Vector3(-2.66+k*.55,.875,-.62)
		box("in_pot","rm_steel",at,.42,0.,.04,Vector2(.44,.30))
		var quad := PlaneMesh.new()
		quad.size = Vector2(.4,.4)
		var pool := MeshInstance3D.new()
		pool.mesh = quad
		pool.material_override = ShaderMaterial.new()
		pool.material_override.shader = load("res://pixel/boil.gdshader")
		pool.position = at+Vector3(0,.31,0)
		add_child(pool)
		steam(at+Vector3(0,.3,.05),Vector2(.95,1.35),.62,k*2.+1.)
	chef = person("chef_toss",Vector3(-2.1,.0,-1.2),0.,0.)
	welcome = voice("welcome",Vector3(-1.05,1.62,-3.4))
	order = voice("order",Vector3(-1.05,1.62,-3.4))
	aye = voice("aye",Vector3(-1.12,1.60,-1.5))
	greeter = person("mate_note",Vector3(-1.74,0,-3.5),PI*.5,0.)
	box("rm_stove","rm_steel",Vector3(LEFT+.32,0,-2.6),.6,PI*.5,0.,Vector2(1.25,.875))
	box("in_pot","rm_steel",Vector3(LEFT+.34,.875,-2.4),.42,0.,.04,Vector2(.44,.30))
	steam(Vector3(LEFT+.34,1.17,-2.4),Vector2(.8,1.1),.5,7.)
	box("rm_fridge","rm_ticket_side",Vector3(-2.68,0,BACK+.34),.6,0.,.0)
	# 주문표를 거는 줄과 양 끝의 받침
	for z: float in [-.98,-4.2]:
		box("rm_beam","rm_beam",Vector3(WIRE.x,WIRE.y-.02,z),.05,0.,0.,Vector2(.05,tall-WIRE.y))
	town.face("metal",Vector3(WIRE.x,WIRE.y+.012,-4.2),Vector3.BACK,Vector3.DOWN,Vector2(3.22,.012),Vector2.ZERO,null,Vector2i(46,1))
	for i in 5:
		var slip := thing("rm_slip%d"%(i%4),Vector3(WIRE.x,WIRE.y-.2,-1.5),.0)
		slip.scale = Vector3.ONE*.7
		slips.append(slip)
	town.lamp(Vector3(-2.2,2.35,-1.5),"f4ead8",.62,3.2)
	town.lamp(Vector3(-2.1,2.35,-3.6),"f0e4d0",.36,3.2)

func aisle() -> void:
	# 서랍 계단: 통로 쪽 옆면과 디딤판, 앞판. 2층 음악다방으로 오른다.
	var step := .4375
	var z0 := -2.65
	var x := .95
	town.face("rm_tansu",Vector3(x,2.1875,z0-step*5.),Vector3.BACK,Vector3.DOWN,Vector2(step*5.,2.1875),Vector2.ZERO,null,Vector2i(30,1))
	for i in 5:
		var top := step*(i+1)
		town.face("rm_ledge",Vector3(x,top,z0-step*(i+1)),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-x,step),Vector2.ZERO,null,Vector2i(1,6))
		town.face("rm_beam",Vector3(x,top,z0-step*i),Vector3.RIGHT,Vector3.DOWN,Vector2(RIGHT-x,step))
	small("plant0",Vector3(1.29,step,z0-step*.5))
	small("rm_pitcher",Vector3(1.25,step*3.,z0-step*2.5))
	# 들머리: 우산통, 식권 기계, 텔레비전
	thing("rm_umbrellas",Vector3(1.32,0,-.4),.05)
	box("rm_ticket","rm_ticket_side",Vector3(1.32,0,-1.35),.5,-PI*.5,.03)
	box("rm_beam","rm_beam",Vector3(1.0,2.08,BACK+.12),.4,0.,.0,Vector2(.72,.04))
	var tv := thing("rm_tv0",Vector3(.98,2.12,BACK+.26),.04,true)
	tv.rotation.y = -.25
	var reel: Array = []
	for i in 8:
		reel.append("rm_tv%d"%i)
	for i in 5:
		reel.append("rm_tv7" if i%2 else "rm_tv0")
	town.frames[tv] = [reel,6.]
	town.lamp(Vector3(.9,2.2,BACK+.7),"b8c890",.3,2.)
	town.lamp(Vector3(.4,2.3,-.8),"ffb070",.42,3.)

func nook() -> void:
	# 한 단 올린 좌식 자리. 창호로 저녁 해가 든다.
	var high_ := .38
	town.face("rm_tatami",Vector3(-1.2,high_,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(2.8,deep+BACK-.12),Vector2.ZERO,null,Vector2i(1,33))
	town.face("rm_ledge",Vector3(-1.2,high_,BACK-.12),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,.12))
	town.face("rm_counter",Vector3(-1.2,high_-.12,BACK-.13),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,high_-.12),Vector2(0,.5))
	box("rm_beam","rm_beam",Vector3(.2,2.32,BACK-.12),.1,0.,.0,Vector2(2.8,.16))
	box("rm_ledge","rm_ledge",Vector3(.15,high_+.30,-6.2),.72,0.,.02,Vector2(1.15,.05))
	for x: float in [-.35,.65]:
		box("rm_beam","rm_beam",Vector3(x,high_,-6.2),.5,0.,.02,Vector2(.06,.3))
	small("rm_bowl",Vector3(-.12,high_+.35,-6.1))
	small("rm_beer",Vector3(.3,high_+.35,-6.25))
	small("rm_glass",Vector3(.52,high_+.35,-6.05))
	steam(Vector3(-.12,high_+.46,-6.1),Vector2(.4,.5),.45,11.)
	person("student_talk",Vector3(-.72,-.02,-6.25),PI*.5,.2)
	person("aunt_talk",Vector3(1.05,-.02,-6.3),-PI*.5,.6)
	for x: float in [.0,.3]:
		thing("rm_shoes",Vector3(x+.1,.02,BACK+.06),.03)
	hang(Vector3(.15,2.,-6.2),"ffc27a",.9,3.2)
	town.lamp(Vector3(-.3,1.5,-deep+.45),"ffb050",1.2,3.6)

# 가까이 가야 보이는 것들
func worn() -> void:
	town.face("rm_steps",Vector3(-.12,.027,-2.05),Vector3.RIGHT,Vector3.BACK,Vector2(.5625,1.875))
	thing("rm_ash",Vector3(BAR-.13,1.,-2.08),0.)
	steam(Vector3(BAR-.15,1.05,-2.08),Vector2(.16,.55),.34,21.,"dcd6cc")
	box("rm_clock","rm_beam",Vector3(-1.5,1.62,BACK+.05),.09)
	clock_ = pivot(Vector3(-1.5,1.62+.30,BACK+.105),self,LAYER,"rm_pend",.2)
	lid = thing("rm_lid",Vector3(LEFT+.34,1.17,-2.38),0.)

# 위 끝이 매인 물건. 매단 자리를 축으로 흔들린다.
func pivot(at: Vector3,under: Node3D,layer: int,title: String,h: float) -> Node3D:
	var node := Node3D.new()
	node.position = at
	under.add_child(node)
	var kept: Node3D = town.stage
	town.stage = node
	var skin: MeshInstance3D = town.loose(title,Vector3(0,-h,0),false)
	skin.layers = layer
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if layer==LAYER:
		skins.append(skin)
	town.stage = kept
	return node

func small_life() -> void:
	# 환풍기는 천천히 돌고, 처마 끝에서는 낮에 온 비가 아직 한 방울씩 듣는다.
	town.crate("rm_vent","metal",Vector3(.72,4.3,.03),.06)
	blade = Node3D.new()
	blade.position = Vector3(.72,4.58,.075)
	front_.add_child(blade)
	town.stage = blade
	town.loose("rm_blade",Vector3(0,-.219,0),false)
	town.stage = front_
	town.loose("rm_grill",Vector3(.72,4.3,.10),false)
	bell = pivot(Vector3(1.02,2.27,.86),front_,1,"rm_furin",.156)
	strip = pivot(Vector3(0,-.13,.002),bell,1,"rm_strip",.344)
	strip.scale = Vector3.ONE*.58
	for i in 3:
		drops.append(town.loose("rm_drop",Vector3.ZERO))
		var set_: Array[Node3D] = []
		for k in 3:
			set_.append(town.loose("rm_splash%d"%k,Vector3(DRIP[i],.01,1.02)))
		splashes.append(set_)
	for i in 2:
		moths.append([town.loose("rm_moth0",Vector3.ZERO),town.loose("rm_moth1",Vector3.ZERO)])

func small_moves() -> void:
	var t := floorf(town.clock*15.)/15.
	clock_.rotation.z = .30*sin(t*PI*2.)
	blade.rotation.z = -t*3.4-.5*sin(t*.6)
	var gust := .5+.5*sin(t*.53)*sin(t*.31+1.)
	bell.rotation.z = (.05+.10*gust)*sin(t*2.3)
	strip.rotation.z = (.10+.35*gust)*sin(t*2.9-.6)
	# 솥뚜껑은 김이 차면 들썩이다가 한 번 내려앉아 쉰다.
	var push := smoothstep(.35,.7,sin(t*.9))
	lid.position.y = 1.17+.014*push*absf(sin(t*17.))
	for i in 3:
		var p := fposmod(town.clock+i*1.37,DROP_EVERY[i])
		var fall := .5*9.8*p*p
		drops[i].visible = fall<2.3
		drops[i].position = Vector3(DRIP[i],2.32-fall,1.02)
		var after := int((p-.685)*15.)
		for k in 3:
			splashes[i][k].visible = p>=.685 and after==k
	for i in 2:
		var u := t*(1.9+i*.6)+i*2.4
		var at := Vector3(-.4+.24*sin(u)+.07*sin(u*3.7),3.62+.12*sin(u*1.6+i)+.04*sin(u*5.),.56+.13*cos(u*1.2))
		var beat := int(town.clock*15.+i)%2
		for k in 2:
			moths[i][k].position = at
			moths[i][k].visible = k==beat

func curtains() -> void:
	curtain("rm_noren",1.6875,.625,2.03,3)

# ---- 앞으로 나온 건물. 방과 달리 멀리서도 언제나 서 있고 접히지 않는다.
func outside() -> void:
	front_ = Node3D.new()
	front_.transform = transform
	town.street.add_child(front_)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.stage = front_
	town.lamp_layers = 7
	eaves(-3.35,1.30,2.80,.98,.44)
	town.crate("rm_sign","rm_beam",Vector3(-.4,2.95,.09),.12)
	for x: float in [-.4]:       # 간판을 비추는 등 하나
		town.face("metal",Vector3(x-.012,3.86,.10),Vector3.BACK,Vector3.DOWN,Vector2(.42,.025))
		town.crate("metal","metal",Vector3(x,3.76,.50),.12,0.,false,Vector2(.16,.09))
		town.lamp(Vector3(x,3.62,.5),"ffd2a0",.34,1.8)
	town.face("rm_side",Vector3(1.75,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(7.59,7.))
	bay()
	# 연통과 거기서 나는 김
	town.crate("rm_duct","rm_duct",Vector3(-3.03,3.05,.2),.3,0.,false,Vector2(.3,3.35))
	town.crate("metal","metal",Vector3(-3.03,6.42,.2),.46,0.,false,Vector2(.46,.05))
	puff(Vector3(-3.03,6.36,.45),Vector2(1.,1.3),.5,3.)
	# 창에 단 널: 갓 만 한 그릇을 여기로 내준다
	town.crate("rm_ledge","rm_ledge",Vector3(-2.34,.94,.18),.38,0.,false,Vector2(1.5,.05))
	for x: float in [-2.9,-1.8]:
		town.crate("rm_beam","rm_beam",Vector3(x,.68,.12),.2,0.,false,Vector2(.05,.26))
	town.loose("rm_bowl",Vector3(-2.72,.99,.2)).scale = Vector3.ONE*.7
	puff(Vector3(-2.72,1.1,.22),Vector2(.4,.5),.5,2.)
	town.loose("rm_set",Vector3(-2.1,.99,.2)).scale = Vector3.ONE*.7
	puff(Vector3(-2.35,1.7,.25),Vector2(1.3,1.5),.42,8.)
	town.lamp(Vector3(-2.35,1.7,.7),"ffb25c",1.1,3.2)
	town.lamp(Vector3(.1,1.5,.9),"ffb870",.30,2.6)
	# 커다란 붉은 등
	big_lamp = Node3D.new()
	big_lamp.position = Vector3(-1.2,2.44,.42)
	big_lamp.scale = Vector3.ONE*.62
	front_.add_child(big_lamp)
	town.stage = big_lamp
	town.loose("rm_chochin",Vector3(0,-1.24,0))
	town.stage = front_
	small_life()
	town.lamp(Vector3(-1.25,1.8,1.),"ff8a5c",.16,1.8)
	town.pack()
	town.bins = kept

func puff(at: Vector3,size_in: Vector2,thick: float,seed_in: float) -> void:
	# 바깥에 피는 김. 노을빛을 받아 금빛이다.
	steam(at,size_in,thick,seed_in,"ffcf9a")
	var node := get_child(get_child_count()-1)
	remove_child(node)
	front_.add_child(node)

# 기와를 얹은 처마: 윗면, 처마 끝 막새, 서까래가 보이는 밑면, 양 끝 널
func eaves(x0: float,x1: float,y: float,out: float,drop: float) -> void:
	var slope := Vector3(0,-drop,out)
	var w := x1-x0
	town.face("rm_tile",Vector3(x0,y,0),Vector3.RIGHT,slope.normalized(),Vector2(w,slope.length()))
	town.face("rm_tile_end",slope+Vector3(x0,y+.05,.012),Vector3.RIGHT,Vector3.DOWN,Vector2(w,.156))
	town.face("rm_eave",Vector3(x0,y-.12,0),Vector3.RIGHT,slope.normalized(),Vector2(w,slope.length()))
	town.face("rm_beam",slope+Vector3(x0,y-.02,-.01),Vector3.RIGHT,Vector3.DOWN,Vector2(w,.11))
	for x: float in [x0,x1]:
		town.face("rm_beam",Vector3(x,y,0),slope.normalized(),Vector3.DOWN,Vector2(slope.length(),.14))
	town.crate("rm_tile","rm_tile",Vector3((x0+x1)*.5,y-.02,.05),.14,0.,false,Vector2(w,.12))
	for x: float in [x0+.3,(x0+x1)*.5+.32,x1-.25]:      # 처마를 받치는 까치발
		var leg := Vector3(0,.55,.62)
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x+.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),Vector3.RIGHT,leg.normalized(),Vector2(.08,leg.length()))

# 2층 창은 앞으로 60cm 나온다.
func bay() -> void:
	var c := Vector3(-1.62,4.18,0)
	var s := Vector2(2.3125,1.75)
	var out := .6
	town.face("rm_bay",c+Vector3(-s.x*.5,s.y,out),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("rm_bay_side",c+Vector3(-s.x*.5,s.y,0),Vector3.BACK,Vector3.DOWN,Vector2(out,s.y))
	town.face("rm_bay_side",c+Vector3(s.x*.5,s.y,out),Vector3.FORWARD,Vector3.DOWN,Vector2(out,s.y))
	town.face("rm_eave",c+Vector3(-s.x*.5,0,0),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,out))
	for x: float in [-1.,0.,1.]:
		town.crate("rm_beam","rm_beam",c+Vector3(x,-.13,out*.5+.04),out+.08,0.,false,Vector2(.12,.13))
	var y := c.y+s.y+.26
	var slope := Vector3(0,-.30,out+.28)
	town.face("rm_tile",Vector3(c.x-s.x*.5-.15,y,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.face("rm_tile_end",slope+Vector3(c.x-s.x*.5-.15,y+.05,.01),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x+.3,.156))
	town.face("rm_eave",Vector3(c.x-s.x*.5-.15,y-.1,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.crate("rm_uta","rm_beam",Vector3(.62,6.02,.08),.1)
	town.loose("plant0",c+Vector3(-.75,.42,out+.12)).scale = Vector3.ONE*.6

# ---- 움직임
func live(_delta: float,_at: Vector3) -> void:
	orders()
	small_moves()
	var t := floorf(town.clock*15.)/15.
	big_lamp.rotation.z = .035*sin(t*1.1)+.012*sin(t*2.9)

# 점원이 받아 적고 → 줄에 집어 톡 밀고 → 주문표가 주방장 앞까지 미끄러져 가고 → 주방장이 떼어 본다.
func orders() -> void:
	var t: float = fposmod(town.clock+3.,TURN)
	var lap := floori((town.clock+3.)/TURN)
	var since: float = town.clock-said
	if said>=0. and since<1.6:
		town.play(greeter,"mate_bow",since)
	elif t<2.:
		town.play(greeter,"mate_note",t)
	elif t<3.66:
		town.play(greeter,"mate_pin",t-2.)
	else:
		town.play(greeter,"mate_wipe")
	# 점원이 밀어 보내며 주문을 부르고, 주방장이 떼어 보며 받는다. 손님을 맞는 동안에는 부르지 않는다.
	utter(welcome,since-.3 if said>=0. else -1.,2.)
	utter(order,t-3.1 if said<0. or since>3.2 else -1.,2.)
	var cook := t-6.2
	utter(aye,cook-1.2,1.3)
	var busy := cook>-.3 and cook<2.45
	town.play(chef,"chef_pluck" if cook>0. and cook<2.18 else "chef_toss",cook if cook>0. and cook<2.18 else -1.)
	chef.set_meta("heading",PI*.5*(smoothstep(-.3,0.,cook)*(1.-smoothstep(2.18,2.45,cook))) if busy else 0.)
	# 줄에는 늘 석 장이 밀려 있고, 맨 앞 장이 떨어지면 한 칸씩 당겨진다.
	for i in slips.size():
		var slip := slips[i]
		var turn_ := posmod(i-lap,slips.size())
		var shown := turn_<4 and not (turn_==3 and t<2.9) and not (turn_==0 and t>6.85)
		slip.visible = shown
		if not shown:
			continue
		var pull := smoothstep(7.1,7.5,t)
		var z := -1.42-.15*(turn_-pull)
		var sway := .05*sin(town.clock*2.1+i*1.7)
		if turn_==3:
			var go := clampf((t-3.2)/1.25,0.,1.)
			go = go*go*(3.-2.*go)
			z = lerpf(-3.42,z,go)
			sway += .75*sin(go*PI)*(1. if go<.8 else -.6)+.35*exp(-maxf(t-4.45,0.)*2.4)*sin((t-4.45)*13.)*float(t>4.45)
		else:
			sway += .30*exp(-maxf(t-4.42-.05*(3-turn_),0.)*3.)*sin((t-4.42)*14.)*float(t>4.42)+.25*exp(-maxf(t-7.5,0.)*3.)*sin((t-7.5)*13.)*float(t>7.5)
		slip.position.z = z+sway*.12
		slip.position.y = WIRE.y-.2+absf(sway)*.03
		slip.set_meta("sway",sway)
