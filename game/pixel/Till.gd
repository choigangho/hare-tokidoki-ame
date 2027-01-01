extends Node3D
## 계산대의 돈 접시. 계산 창 없이 내 손으로 한 닢씩 놓는다. 어느 가게든 하나 만들어 쓴다:
##   var till = load("res://pixel/Till.gd").new(); shop.add_child(till); till.make(shop); till.ask(800)   접시를 내민다
##   장마다 till.lay(hands, 눈길이 닿은 자리(가게 좌표), 눌렀나, 누르고 있나) 를 부르면 손이 따라가고, 다 놓으면 참을 준다
##   till.sweep(0~1) 로 접시째 거두고 till.close() 로 치운다. 접시의 긴 쪽이 z 다
const SIZE := Vector2(.12,.18)
var shop: Node3D
var town: Control
var due: Array = []       # 놓을 동전. 오백과 백
var laid := 0
var coins: Array = []
var busy := -1.           # 이번 닢을 놓기 시작한 시각
var held: Node3D          # 손끝의 동전
var put := Vector2.ZERO
var put_y := .0115
var poised := -1.          # 다음 닢을 쥐고 기다리기 시작한 시각
var home := Vector3.ZERO

func make(shop_in: Node3D) -> void:
	shop = shop_in
	town = shop.town
	home = position
	shop.plate(self,"me_tray",Vector2(SIZE.y,SIZE.x),.010,true)
	visible = false

func ring(title: String,db := 0.) -> void:
	if town.has_meta("ears"): town.get_meta("ears").ring(shop,home,title,db)

func ask(price: int) -> void:
	due.clear()
	for i in price/500: due.append("5")
	for i in price%500/100: due.append("1")
	laid = 0
	position = home
	visible = true
	ring("tick",4.)

func move_to(p: Vector3) -> void:
	home = p
	position = p

func over(g: Vector3) -> bool: return absf(g.x-home.x)<SIZE.x*.5+.06 and absf(g.z-home.z)<SIZE.y*.5+.06

# 한 닢을 놓는 차례(초): 집은 동전을 내려 → 접시에 대고 → 손끝을 떼고 → 몸 쪽으로 가져가 다음 닢을 꺼내 온다
const DOWN := .34
const REST := .12
const LIFT := .24
const FETCH := .42
func lay(hands: Node3D,g: Vector3,tap: bool,press := false) -> bool:
	var now: float = town.clock
	var all := DOWN+REST+LIFT+FETCH
	var t := now-busy if busy>=0. else 99.
	if laid<due.size() and over(g) and t>=all:      # 접시를 보면 첫 닢을 쥔 손이 위에 와 있다
		put = Vector2(-.016+.032*(laid%2),.052-.026*laid)+Vector2(clampf(g.x-home.x,-.05,.05),clampf(g.z-home.z,-.08,.08))*.12      # 겹치지 않게 차례로 늘어놓는다
		if not held: held = mint(due[laid])
		if poised<0.: poised = now
		if tap or press and now-poised>.25:
			busy = now
			t = 0.
			poised = -1.
			put_y = .0115+.0017*stacked(put)
	else: poised = -1.
	var spot := home+Vector3(put.x,0,put.y)
	var high := Vector3(.012,.062,0)
	var mine := Vector3(.19,.075,.02)      # 몸 쪽. 다음 닢을 꺼내 오는 데
	if t<all or held:
		var p := high
		var open := 0.
		if t<DOWN: p = high.lerp(Vector3(0,put_y+.004,0),smoothstep(0.,1.,t/DOWN))
		elif t<DOWN+REST:
			p = Vector3(0,put_y+.004,0)
			open = smoothstep(.3,1.,(t-DOWN)/REST)
		elif t<DOWN+REST+LIFT:
			p = Vector3(0,put_y+.004,0).lerp(Vector3(.06,.072,.005),smoothstep(0.,1.,(t-DOWN-REST)/LIFT))
			open = 1.
		elif t<all:
			var u := (t-DOWN-REST-LIFT)/FETCH
			p = Vector3(.06,.072,.005).lerp(mine,smoothstep(0.,.5,u)).lerp(high,smoothstep(.5,1.,u))
			open = 1.-smoothstep(.35,.5,u)
			if u>.5 and not held and laid<due.size(): held = mint(due[laid])
		if t<all or laid<due.size(): hands.reach("coin",spot+p,open,30.)
	if held and t>=DOWN and t<DOWN+REST:      # 닿았다
		held.transform = Transform3D(Basis(Vector3.UP,held.get_meta("yaw")),Vector3(put.x,put_y,put.y))
		held.set_meta("rest",put_y)
		held.set_meta("born",now)
		held.visible = true
		coins.append(held)
		held = null
		laid += 1
		ring("coin")
	elif held:      # 손끝에 물려 있다. 내려가며 눕는다
		var flat := smoothstep(.35,1.,t/DOWN) if t<DOWN else 0.
		held.visible = hands.hands.coin.node.visible
		held.transform = Transform3D(Basis(Vector3.UP,held.get_meta("yaw")*flat)*Basis(Vector3.BACK,-1.05*(1.-flat)),shop.to_local(hands.to_global(hands.where("coin")))-position)
	for c: Node3D in coins:      # 손끝을 떼면 조금 떨다 눕는다
		var age: float = now-c.get_meta("born")
		var a := exp(-maxf(age,0.)*11.)*.16
		c.rotation = Vector3(a*sin(age*46.),c.get_meta("yaw"),a*cos(age*46.))
		c.position.y = c.get_meta("rest")+.011*a
	return laid>=due.size() and t>DOWN+REST+LIFT+.35

func stacked(q: Vector2) -> int: return coins.filter(func(c: Node3D) -> bool: return Vector2(c.position.x,c.position.z).distance_to(q)<.020).size()

func mint(kind: String) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var r := .0265 if kind=="5" else .0226
	var title := "me_coin"+kind
	var kept: Node3D = town.stage
	var bins: Dictionary = town.bins
	town.stage = node
	town.bins = {}
	town.face(title,Vector3(-r*.5,.0018,r*.5),Vector3.FORWARD,Vector3.RIGHT,Vector2(r,r),Vector2.ZERO,null,Vector2i.ONE,true)
	for i in 16:
		var a := TAU*i/16.
		var b := TAU*(i+1)/16.
		town.face(title+"e",Vector3(cos(a),0,sin(a))*r*.5+Vector3.UP*.0018,Vector3(cos(b)-cos(a),0,sin(b)-sin(a)).normalized(),Vector3.DOWN,Vector2(r*PI/16.,.0018))
	town.pack()
	for child in node.get_children(): child.layers = 8
	town.stage = kept
	town.bins = bins
	node.visible = false
	node.set_meta("yaw",.5+laid*.9)
	return node

# 접시를 to 로 거둔다. u 0~1
func sweep(u: float,to: Vector3) -> void: position = home.lerp(to,u)+Vector3(0,.18*sin(u*PI),0)

func close() -> void:
	for c: Node3D in coins: c.queue_free()
	coins.clear()
	if held: held.queue_free()
	held = null
	busy = -1.
	laid = 0
	visible = false
