class_name HareBirds extends Node3D
## 마을의 작은 새들. 땅에서 쪼고 총총거리다가 사람이 다가오면 전깃줄·난간·나뭇가지로 날아오르고, 멀어지면 돌아온다.
const Bird := preload("res://world/animals/Bird.gd")
const Footing := preload("res://world/animals/Footing.gd")
const Walk := preload("res://player/Walk.gd")
const NEAR := 62.
enum {STAND,HOP,AIR}
## 감나무(TR_kaki) 가지 위에서 발을 디딜 수 있는 곳. 나무 크기 1일 때의 자리다.
const BOUGHS := [Vector3(.604,3.789,.905),Vector3(-.219,3.961,-1.086),Vector3(-.528,2.57,.017),Vector3(-.936,3.522,1.167)]
## 겁내는 거리, 나는 빠르기, 땅에서 옮겨 다니는 빠르기와 한 번에 가는 거리, 한 마리가 우는 사이(초)
const HABITS := {
	"sparrow":{"shy":3.4,"speed":6.2,"pace":.42,"reach":.9,"gap":.17,"talk":[2.5,10.]},
	"pigeon":{"shy":2.1,"speed":7.,"pace":.38,"reach":1.6,"gap":.34,"talk":[6.,20.]},
	"gull":{"shy":4.2,"speed":6.6,"pace":.4,"reach":1.6,"gap":.75,"talk":[10.,32.]},
	"wagtail":{"shy":3.,"speed":6.,"pace":.85,"reach":2.6,"gap":.3,"talk":[5.,16.]},
	"whiteeye":{"shy":2.4,"speed":5.4,"pace":.3,"reach":.6,"gap":.2,"talk":[]},
	"swallow":{"shy":3.,"speed":9.,"pace":.2,"reach":.5,"gap":.24,"talk":[5.,20.]}}
## 맴도는 새: 중심(항구는 부두 기준), 반지름, 각속도, 위아래 폭
const LOOPS := [
	["gull","quay",Vector3(3.,9.5,31.),Vector2(21.,13.),.31,2.1,3],
	["swallow","quay",Vector3(-2.,2.9,27.),Vector2(13.,6.),.72,1.5,3],
	["swallow","",Vector3(189.,40.5,-184.),Vector2(10.,8.),.85,1.6,3]]

class One extends RefCounted:
	var bird: HareBird
	var state := STAND
	var spot := Vector3.ZERO
	var high := false           # 줄·난간·가지에 앉아 있다
	var from := Vector3.ZERO
	var bend := PackedVector3Array()
	var clock := 0.
	var span := 1.
	var wait := 0.
	var flee := -1.             # 0보다 크면 그만큼 뒤에 날아오른다
	var landing := 0.           # 내려앉아 바라볼 방향
	var talk := 0.              # 다음에 울 때까지
	var bold := 0.              # 막 옮겨 앉은 높은 자리에서 버티는 시간

const Voices := preload("res://world/animals/Voices.gd")
var voices: Voices
var walker: Walk
var flocks: Array[Dictionary] = []
var loops: Array[Dictionary] = []
var roofs: Array[Dictionary] = []
var seconds := 0.
var howl := 12.                 # 갈매기가 다시 길게 울 수 있는 때
var rng := RandomNumberGenerator.new()

## wires 는 [시작, 끝, 처짐], rails 는 [시작, 끝] 의 목록이다.
func build(town_walker: Walk,houses: Array,wires: Array,dock: Node3D) -> void:
	walker = town_walker
	rng.seed = 20260614
	for house: Dictionary in houses:
		var outline := PackedVector2Array()
		for p: Array in house.poly:
			outline.append(Vector2(p[0],-p[1]))
		roofs.append({"line":outline,"top":float(house.z)+8.5})
	var lines := strung(wires)
	flock("sparrow",7,Vector2(-4.2,-14.),3.2,lines,17.)
	flock("sparrow",5,Vector2(188.,-177.),2.8,lines,19.)
	flock("pigeon",5,Vector2(156.5,-9.6),3.2,lines,20.)
	flock("wagtail",1,Vector2(111.7,14.84),6.,PackedVector4Array(),0.)
	flock("swallow",4,Vector2(220.,-127.),0.,lines,9.)
	flock("whiteeye",3,Vector2(116.5,12.),0.,boughs([[115.55,3.65,15.36,.9,1.78],[118.28,3.99,5.72,.8,-1.01],[128.36,3.24,11.93,.92,.73]]),15.)
	flock("whiteeye",2,Vector2(210.8,-129.3),0.,boughs([[210.8,16.12,-129.3,.82,1.63]]),4.)
	if dock:
		var rail := railing(dock)
		var pier := dock.to_global(Vector3(8.,0,10.))
		flock("gull",3,Vector2(pier.x,pier.z),0.,rail,34.)
		flock("wagtail",1,Vector2(pier.x,pier.z),5.,rail,24.)
		var front := dock.to_global(Vector3(-9.,0,8.6))
		flock("pigeon",3,Vector2(front.x,front.z),3.,rail,24.)
	for row: Array in LOOPS:
		if row[1]=="quay" and dock==null:
			continue
		var center: Vector3 = dock.to_global(row[2]) if row[1]=="quay" else row[2]
		var turn: float = dock.global_rotation.y if row[1]=="quay" else 0.
		for i in int(row[6]):
			var bird := hatch(row[0])
			loops.append({"bird":bird,"center":center,"turn":turn,"radii":row[3],"rate":row[4]*(1.-.06*i),"sway":row[5],"kind":row[0],"talk":rng.randf_range(1.,9.),"seed":i*2.17+loops.size()*.61})
	sample_loops(0.)

func hatch(kind: String) -> Bird:
	var bird := Bird.new()
	bird.name = "%s%d"%[kind.capitalize(),get_child_count()]
	add_child(bird)
	bird.dress(kind)
	bird.scale *= rng.randf_range(.95,1.05)
	bird.player.seek(rng.randf()*bird.player.current_animation_length)
	return bird

func flock(kind: String,many: int,home: Vector2,radius: float,seats: PackedVector4Array,far: float) -> void:
	var habit: Dictionary = HABITS[kind]
	var ground := PackedVector3Array()
	if radius>0.:
		# 바라는 곳에 바닥이 없으면 6 m 안에서 가장 가까운 바닥으로 옮긴다
		var start := Footing.spots(walker,home,6.,.3,1)
		if start.is_empty():
			push_error("[town] 새 자리에 바닥이 없음 "+kind+str(home))
			return
		home = Vector2(start[0].x,start[0].z)
		ground = Footing.spots(walker,home,radius,maxf(.42,radius/6.),130)
	var high := PackedVector4Array()
	var center := Vector3(home.x,ground[0].y if not ground.is_empty() else -INF,home.y)
	for seat in seats:
		var at := Vector3(seat.x,seat.y,seat.z)
		if Vector2(at.x,at.z).distance_to(home)>far or under_roof(at):
			continue
		if ground.is_empty() or clear(arc(center,at)):
			high.append(seat)
	var group := {"kind":kind,"habit":habit,"home":home,"ground":ground,"seats":high,"birds":[] as Array[One],"calm":0.,"near":false}
	flocks.append(group)
	for i in many:
		var one := One.new()
		one.bird = hatch(kind)
		one.high = ground.is_empty()
		var seat := pick(group,one.high,Vector3.INF)
		if seat.w==INF:
			push_error("[town] 새가 앉을 자리가 모자람 "+kind+str(home))
			one.bird.queue_free()
			break
		group.birds.append(one)
		settle(one,Vector3(seat.x,seat.y,seat.z),seat.w if one.high else rng.randf()*TAU)
		one.wait = rng.randf_range(.5,5.)
		if not habit.talk.is_empty():
			one.talk = rng.randf_range(0.,habit.talk[1])

## 자리 하나를 고른다. w 는 바라볼 방향이고 자리가 없으면 INF 다. away 가 있으면 거기서 먼 곳을 고르고, 없으면 그중 가장 먼 곳이다.
func pick(group: Dictionary,high: bool,away: Vector3) -> Vector4:
	var best := Vector4(0,0,0,INF)
	var most := 0.
	var count: int = group.seats.size() if high else group.ground.size()
	for attempt in 60:
		if count==0:
			break
		var i := rng.randi()%count
		var seat: Vector4
		if high:
			seat = group.seats[i]
			if rng.randf()<.5:
				seat.w += PI
		else:
			var p: Vector3 = group.ground[i]
			seat = Vector4(p.x,p.y,p.z,rng.randf()*TAU)
		var at := Vector3(seat.x,seat.y,seat.z)
		if not vacant(at,group.habit.gap):
			continue
		if not away.is_finite() or at.distance_to(away)>=float(group.habit.shy)+1.5:
			return seat
		if at.distance_to(away)>most:
			most = at.distance_to(away)
			best = seat
	return best

func vacant(at: Vector3,gap: float) -> bool:
	for group in flocks:
		for one: One in group.birds:
			if one.spot.distance_to(at)<maxf(gap,group.habit.gap):
				return false
	return true

func settle(one: One,at: Vector3,yaw: float) -> void:
	one.spot = at
	one.state = STAND
	one.bird.position = at
	turn_to(one.bird,Basis(Vector3.UP,yaw))
	one.bird.play("idle",.12)

func turn_to(bird: Bird,facing: Basis) -> void:
	var size := bird.scale
	bird.basis = facing.orthonormalized()*Basis.from_scale(size)

# 앉을 곳 ---------------------------------------------------------------

## 전깃줄에서 기둥 가까운 곳을 뺀 가운데 부분. w 는 줄에 직각으로 앉는 방향이다.
static func strung(wires: Array) -> PackedVector4Array:
	var seats := PackedVector4Array()
	for wire: Array in wires:
		var a: Vector3 = wire[0]
		var b: Vector3 = wire[1]
		var yaw := atan2(b.x-a.x,b.z-a.z)+PI*.5
		var n := floori(a.distance_to(b)/.31)
		for i in range(ceili(n*.14),floori(n*.86)):
			var t := float(i)/n
			var at := a.lerp(b,t)-Vector3.UP*(4.*float(wire[2])*t*(1.-t)-float(wire[3])*.5)
			seats.append(Vector4(at.x,at.y,at.z,yaw))
	return seats

static func railing(dock: Node3D) -> PackedVector4Array:
	var seats := PackedVector4Array()
	for rail: Array in dock.rails:
		var a := dock.to_global(rail[0])
		var b := dock.to_global(rail[1])
		var yaw := atan2(b.x-a.x,b.z-a.z)+PI*.5
		var n := floori(a.distance_to(b)/.4)
		for i in range(1,n):
			var at := a.lerp(b,float(i)/n)
			seats.append(Vector4(at.x,at.y,at.z,yaw))
	return seats

static func boughs(trees: Array) -> PackedVector4Array:
	var seats := PackedVector4Array()
	for tree: Array in trees:
		var frame := Transform3D(Basis(Vector3.UP,tree[4]).scaled(Vector3.ONE*float(tree[3])),Vector3(tree[0],tree[1],tree[2]))
		for bough: Vector3 in BOUGHS:
			var at := frame*bough
			seats.append(Vector4(at.x,at.y,at.z,atan2(tree[0]-at.x,tree[2]-at.z)))
	return seats

func under_roof(at: Vector3) -> bool:
	for roof in roofs:
		if at.y<roof.top and Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),roof.line):
			return true
	return false

# 날기 -------------------------------------------------------------------

## 위로 박차고 올라 조금 높은 데서 내려앉는 굽은 길
static func arc(a: Vector3,b: Vector3) -> PackedVector3Array:
	var far := a.distance_to(b)
	var flat := Vector3(b.x-a.x,0,b.z-a.z)
	var up := clampf(far*.28,.25,2.6)
	return PackedVector3Array([a,a+flat*.12+Vector3.UP*(up+maxf(0.,b.y-a.y)*.75),b-flat*.3+Vector3.UP*up*.7,b])

func clear(bend: PackedVector3Array) -> bool:
	for i in range(1,24):
		if under_roof(bend[0].bezier_interpolate(bend[1],bend[2],bend[3],i/24.)):
			return false
	return true

func launch(group: Dictionary,one: One,high: bool,away: Vector3) -> bool:
	for attempt in 6:
		var seat := pick(group,high,away)
		if seat.w==INF:
			return false
		var at := Vector3(seat.x,seat.y,seat.z)
		var bend := arc(one.bird.position,at)
		if not clear(bend):
			continue
		one.bend = bend
		one.spot = at
		one.landing = seat.w
		one.high = high
		one.state = AIR
		one.clock = 0.
		one.span = maxf(.35,(bend[0].distance_to(bend[1])+bend[1].distance_to(bend[2])+bend[2].distance_to(bend[3]))/float(group.habit.speed))
		one.bird.play("fly",.08)
		flutter(group,one)
		return true
	return false

## 날갯소리. 비둘기가 떼로 놀라면 우르르 나는 소리를 한 번 내고, 나머지는 한 마리씩 낸다.
func flutter(group: Dictionary,one: One) -> void:
	if voices==null:
		return
	var at := one.bird.position
	if group.kind=="pigeon" and group.calm<1.5:
		if seconds-float(group.get("rush",-9.))>3. and group.birds.size()>2:
			group["rush"] = seconds
			voices.say("flock",at)
		return
	if group.kind in ["pigeon","gull"]:
		voices.say("wing",at)
	else:
		voices.say("flit",at,3. if group.calm<1.5 else -3.)

## 평소의 울음. 막 놀란 무리는 잠시 조용하다가 다시 재잘거린다.
func chatter(group: Dictionary,one: One) -> void:
	var span: Array = group.habit.talk
	one.talk = rng.randf_range(span[0],span[1])
	if voices==null or (group.calm<4. and group.kind!="gull"):
		return
	# 참새는 한 마리가 두세 번 이어 짹짹거리기도 한다
	if group.kind=="sparrow" and rng.randf()<.45:
		one.talk = rng.randf_range(.16,.5)
	voices.say(group.kind,one.bird.position+Vector3.UP*.1)

func soar(one: One,delta: float) -> void:
	one.clock += delta
	var t := minf(1.,one.clock/one.span)
	# 떠날 때는 천천히, 앉기 직전에도 늦춘다
	var ease_t := lerpf(t,smoothstep(0.,1.,t),.7)
	var at := one.bend[0].bezier_interpolate(one.bend[1],one.bend[2],one.bend[3],ease_t)
	var way := one.bend[0].bezier_derivative(one.bend[1],one.bend[2],one.bend[3],clampf(ease_t,.02,.98))
	one.bird.position = at
	var level := Vector3(way.x,0,way.z)
	if level.length()>.05:
		var pitch := clampf(atan2(way.y,level.length()),-.5,.75)
		# 내려앉을 때는 몸을 세운다
		pitch = lerpf(pitch,.45,smoothstep(.78,.95,t))
		var facing := Basis(Vector3.UP,atan2(-level.x,-level.z))*Basis(Vector3.RIGHT,pitch)
		var now := one.bird.basis.orthonormalized()
		turn_to(one.bird,now.slerp(facing,1.-exp(-11.*delta)))
	if t>=1.:
		var yaw := one.landing
		if not one.high:
			yaw = one.bird.basis.orthonormalized().get_euler().y
		settle(one,one.spot,yaw)
		one.wait = rng.randf_range(1.,5.)
		one.bold = 7. if one.high else 0.

# 하루 --------------------------------------------------------------------

func _process(delta: float) -> void:
	if walker==null:
		return
	seconds += delta
	sample_loops(seconds)
	var foot := walker.eye-Vector3.UP*walker.EYE
	for group in flocks:
		var home := Vector3(group.home.x,foot.y,group.home.y)
		var near := home.distance_to(foot)<NEAR
		if near!=group.near or not near:
			group.near = near
			for one: One in group.birds:
				one.bird.set_awake(near)
				one.bird.visible = near
		if near:
			live(group,foot,delta)

func live(group: Dictionary,foot: Vector3,delta: float) -> void:
	var habit: Dictionary = group.habit
	group.calm += delta
	var closest := INF
	for one: One in group.birds:
		if one.state!=AIR:
			closest = minf(closest,one.bird.position.distance_to(foot))
	if closest<float(habit.shy):
		group.calm = 0.
		for one: One in group.birds:
			# 한 마리가 놀라면 곁의 새들도 조금씩 늦게 따라 난다. 높이 앉은 새는 바로 밑이 아니면 버틴다
			var gap := one.bird.position.distance_to(foot)
			if one.state!=AIR and one.flee<0. and one.bold<=0. and gap<float(habit.shy)*(1. if one.high else 1.9):
				one.flee = .02+maxf(0.,gap-closest)*.12+rng.randf()*.22
	for one: One in group.birds:
		one.bold -= delta
		one.talk -= delta
		if one.talk<0. and not habit.talk.is_empty():
			chatter(group,one)
		if one.state==AIR:
			soar(one,delta)
			continue
		if one.flee>=0.:
			one.flee -= delta
			if one.flee<0.:
				if not launch(group,one,not group.seats.is_empty(),foot):
					launch(group,one,false,foot)
			continue
		if one.state==HOP:
			hop(one,habit,delta)
			continue
		one.wait -= delta
		if one.wait<0.:
			choose(group,one,foot)

## 다음에 할 일을 고른다.
func choose(group: Dictionary,one: One,foot: Vector3) -> void:
	var habit: Dictionary = group.habit
	one.wait = rng.randf_range(1.2,4.5)
	if one.high:
		if group.ground.is_empty():
			# 줄이나 가지에서 지내는 새는 가끔 자리를 옮긴다
			one.wait = rng.randf_range(4.,13.) if group.kind=="whiteeye" else rng.randf_range(9.,30.)
			launch(group,one,true,foot)
		elif group.calm>11. and Vector3(group.home.x,foot.y,group.home.y).distance_to(foot)>float(habit.shy)+3.:
			launch(group,one,false,foot)
		return
	var dice := rng.randf()
	if dice<.45:
		one.bird.play("peck",.15)
		one.wait = rng.randf_range(1.4,3.4)
	elif dice<.65:
		one.bird.play("idle",.15)
	else:
		for attempt in 8:
			var to: Vector3 = group.ground[rng.randi()%group.ground.size()]
			var far := to.distance_to(one.spot)
			if far<.12 or far>float(habit.reach) or not Footing.open(walker,one.spot,to,.1,.05):
				continue
			var held := one.spot
			one.spot = Vector3.INF
			if vacant(to,habit.gap):
				one.from = held
				one.spot = to
				one.state = HOP
				one.clock = 0.
				one.span = far/float(habit.pace)
				one.bird.play("move",.1)
				return
			one.spot = held

func hop(one: One,habit: Dictionary,delta: float) -> void:
	one.clock += delta
	var way := one.spot-one.from
	var yaw := lerp_angle(one.bird.basis.orthonormalized().get_euler().y,atan2(-way.x,-way.z),1.-exp(-12.*delta))
	turn_to(one.bird,Basis(Vector3.UP,yaw))
	var t := minf(1.,one.clock/one.span)
	var at := one.from.lerp(one.spot,t)
	var h := walker.height_at(Vector2(at.x,at.z))
	if is_finite(h) and absf(h-at.y)<.35:
		at.y = h
	one.bird.position = at
	if t>=1.:
		settle(one,one.spot,yaw)
		one.wait = rng.randf_range(.3,2.2)

# 맴도는 갈매기와 제비 --------------------------------------------------------

static func circuit(loop: Dictionary,t: float) -> Vector3:
	var s: float = loop.seed
	var a: float = t*loop.rate+s+.3*sin(.31*t+s)
	var radii: Vector2 = loop.radii
	var at := Vector3(radii.x*cos(a)+1.4*sin(.23*t+s),loop.sway*sin(.47*t+s*1.7),radii.y*sin(a)*(.82+.18*sin(.17*t+s)))
	return loop.center+at.rotated(Vector3.UP,loop.turn)

func sample_loops(t: float) -> void:
	for loop in loops:
		var bird: Bird = loop.bird
		var center := circuit(loop,t)
		if walker:
			var near := center.distance_to(walker.eye)<Bird.FAR*1.7
			bird.visible = near
			bird.set_awake(near)
			if not near:
				continue
		var before := circuit(loop,t-.1)
		var after := circuit(loop,t+.1)
		var pull := Vector3.UP*9.81+((before-center)+(after-center))/.01
		bird.position = center
		turn_to(bird,Basis.looking_at(after-before,pull))
		var beat := fposmod(t+loop.seed*3.1,2.3 if bird.kind=="swallow" else 7.4)<(1.1 if bird.kind=="swallow" else 2.6)
		bird.play("fly" if beat else "glide",.25)
		if voices and t>float(loop.talk):
			loop.talk = t+(rng.randf_range(7.,24.) if loop.kind=="gull" else rng.randf_range(4.,14.))
			# 길게 우는 소리는 하나뿐이라 드물게만 낸다
			var long: bool = loop.kind=="gull" and t>howl and rng.randf()<.3
			if long:
				howl = t+rng.randf_range(50.,110.)
			voices.say("gull_long" if long else loop.kind,center)
