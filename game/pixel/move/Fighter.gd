extends Node3D
## 나기와 상대가 함께 쓰는 몸: 자리·속도, 동작 틀기, 맞고 날아가고 눕고 일어나기.
const Puppet := preload("res://pixel/move/Puppet.gd")
const Moves := preload("res://pixel/move/Moves.gd")
var game: Node3D
var puppet: Node3D
var speed := Vector3.ZERO
var yaw := 0.
var size := 1.
var wide := .34
var state := "free"        # free act down fly lie up cine out
var move := {}
var title := ""
var t := 0.
var fired := 0
var target: Node3D
var hp := 60.
var full := 60.
var stop := 0.             # 멈칫(히트스톱)
var jolt := 0.
var tumble := Vector3.ZERO
var bounced := 0
var lying := 0.
var weight := 1.
var beaten := false
var good := false          # 나기 편
var floats := 0.
var knock := Vector3.ZERO

func _ready() -> void:
	puppet = Puppet.new()
	add_child(puppet)
	puppet.scale = Vector3.ONE*size

func ahead() -> Vector3: return Vector3(sin(yaw),0,cos(yaw))
func heart() -> Vector3: return puppet.spot("spine_03")
func floor_y() -> float: return game.yard.ground(position,position.y+.3)
func busy() -> bool: return state!="free"
func face(to: Vector3,delta: float,quick := 12.) -> void:
	var d := to-position
	if Vector2(d.x,d.z).length()>.05: yaw = lerp_angle(yaw,atan2(d.x,d.z),1.-exp(-delta*quick))

func play(name: String,blend := .06) -> void:
	title = name
	move = Moves.LIST[name]
	t = 0.
	fired = 0
	state = "act"
	puppet.extra = Vector3.ZERO
	puppet.hold(blend)
	Moves.sample(Moves.baked(name),0.,puppet.pose)

func step(delta: float) -> void:
	stop = maxf(0.,stop-delta)
	jolt = maxf(0.,jolt-delta*3.)
	if stop>0.: delta = 0.
	if state=="act": acting(delta)
	elif state=="fly": flying(delta)
	elif state=="lie":
		lying -= delta
		if lying<=0. and not beaten: play("rise_up",.05); state = "act"
	live(delta)
	if state!="cine":
		if state!="fly":
			position += (speed+knock)*delta
			knock *= exp(-delta*7.)
			grounded(delta)
		var r: Array = game.yard.push(position,wide*size)
		if r[1]!=Vector3.ZERO: bumped(r[1])
		position = r[0]
	rotation.y = yaw
	puppet.position = Vector3(sin(jolt*71.),0,cos(jolt*53.))*.045*jolt if stop>0. else Vector3.ZERO
	puppet.tick(delta)
	trail(delta)

func live(_delta: float) -> void: pass
func bumped(_n: Vector3) -> void: pass

func grounded(delta: float) -> void:
	var y: float = floor_y()
	if position.y>y+.06 and state=="free": speed.y -= 20.*delta
	else: speed.y = 0.; position.y = lerpf(position.y,y,1.-exp(-delta*22.))

func acting(delta: float) -> void:
	var was := t
	t += delta
	Moves.sample(Moves.baked(title),t,puppet.pose)
	var push := 0.
	for g: Array in move.get("go",[]):
		var a := clampf((was-g[0])/(g[1]-g[0]),0.,1.); var b := clampf((t-g[0])/(g[1]-g[0]),0.,1.)
		var far: float = g[2]
		if far>0. and target and is_instance_valid(target) and not target.beaten:      # 상대에게 딱 닿을 만큼만 다가간다
			var gap := Vector2(target.position.x-position.x,target.position.z-position.z).length()
			var left := gap-float(move.gap)*maxf(1.,target.size)
			if b>a and b<=1.: push += clampf(left,-.4,far*(3.4 if good else 1.6))*((b-a)/maxf(1.-a,.001))
		else: push += far*(b-a)
	if push!=0.: position += ahead()*push
	speed.x = 0.; speed.z = 0.
	var hits: Array = move.get("hits",[])
	while fired<hits.size() and t>=hits[fired][0]:
		game.strike(self,hits[fired])
		fired += 1
	if t>=move.long:
		done()

func done() -> void:
	state = "free"
	yaw += puppet.pose[4]*0.

func trail(_delta: float) -> void:
	if state!="act" or not move.has("trail"): return
	var hits: Array = move.hits
	if hits.is_empty() or t<hits[0][0]-.1 or t>hits[0][0]+.14: return
	var tint := Color(1.,.62,.2) if good else Color(.62,.68,.9)*.7
	if move.trail=="feet":
		for f: String in ["foot_l","foot_r"]: game.fx.streak("%d%s"%[get_instance_id(),f],puppet.spot(f),tint,.12)
	else: game.fx.streak("%d%s"%[get_instance_id(),move.trail],puppet.spot(move.trail),tint,.13 if good else .08)

## 맞았다. way 는 밀리는 쪽.
func take(kind: String,way: Vector3,pain: float,hold: float) -> void:
	hp -= pain
	stop = hold; jolt = 1.
	var air := state=="fly" or position.y>floor_y()+.4
	var last := hp<=0.
	yaw = atan2(-way.x,-way.z)
	knock = Vector3.ZERO
	speed = Vector3.ZERO
	if kind in ["face_l","face_r","gut","hurt","reel"] and last: kind = "blow"
	if kind in ["face_l","face_r","gut","hurt","reel"] and air: kind = "juggle"
	match kind:
		"face_l","face_r","gut","hurt","reel":
			play(kind,.03); knock = way*2.6/weight
		"spin_l": fly(way*3.4/weight+Vector3(0,3.4,0),Vector3(-1.,-11.,0),0.)
		"launch": fly(way*.7+Vector3(0,8.6,0),Vector3(-2.2,0,0),.0); floats = .5
		"juggle": fly(way*1.1+Vector3(0,3.1,0),Vector3(-3.,2.5,0),0.); floats = .45
		"blow": fly(way*13./weight+Vector3(0,3.6,0),Vector3(-2.4,0,0),0.)
		"slam": fly(way*2.5+Vector3(0,-17.,0),Vector3(-2.,0,0),0.); floats = 0.
	if last: beaten = true

func fly(v: Vector3,spin: Vector3,_x: float) -> void:
	if state!="fly": puppet.extra = Vector3.ZERO
	state = "fly"
	speed = v
	tumble = spin
	bounced = 0
	puppet.hold(.07)
	puppet.pose = Moves.still(Moves.FLY)
	position.y += .02

func flying(delta: float) -> void:
	floats = maxf(0.,floats-delta)
	speed.y -= (9. if floats>0. else 21.)*delta
	position += speed*delta
	puppet.extra += tumble*delta
	var y := floor_y()
	if position.y<y-.55*size and speed.y<0.:
		var hard := -speed.y
		position.y = y-.55*size
		if bounced==0 and hard>4.:
			bounced = 1
			speed = Vector3(speed.x*.55,hard*(.42 if hard>12. else .3),speed.z*.55)
			tumble *= .5
			game.landed(self,hard)
		else:
			state = "lie"
			lying = 1.1 if not beaten else 1e9
			knock = Vector3(speed.x,0,speed.z)*.8
			speed = Vector3.ZERO
			position.y = y
			puppet.hold(.16)
			puppet.extra = Vector3.ZERO
			puppet.pose = Moves.still(Moves.LIE)
			game.fx.dust(position,5,1.6,.5)
