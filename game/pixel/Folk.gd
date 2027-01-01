extends RefCounted
## 가게 사람들의 반응과 말. 혼잣말을 하고, 서로 이야기하고, 내가 다가가 바라보면 하던 일을 마저 하고 돌아보며 말을 건넨다.
## 대화 화면도 안내 글자도 없다. 물러나거나 눈을 돌리면 말이 옅어지며 멎고, 다시 다가가면 멎은 데서 잇는다. E 는 다음 말을 재촉할 뿐이다.
## 가게는 people 에 사람마다 한 벌씩 적어 add() 로 맡기고 tick() 을 부른다. 본보기는 shops/Ramen.gd, 대사는 shops/ramen_talk.json.
## 돌아보는 동작은 여섯 장에 돌아보고, 여덟 장은 말하고, 한 장은 가만히, 한 장은 눈을 깜박인다(tools/pixel/own/manten.py 의 meet).
const TURN_TIME := .6
const FPS := 10.
class One:
	var name := ""
	var node: MeshInstance3D
	var base := ""            # 하던 동작
	var ways: Array = []      # 돌아보는 동작 [거리 쪽, 안쪽]. 비면 손을 놓지 않고 말만 한다
	var rest: Array = []      # 하던 일을 멈춰도 되는 때(동작의 0~1) [부터, 까지]
	var swing := 0.           # 목과 허리로 모자랄 때 걸상째 돌아앉는 한도(라디안). 음수면 서서 몸을 돌린다
	var still := ""            # ways 가 없는 사람이 손을 멈춘 동작
	var toward := 0.          # 이번에 돌아앉을 만큼
	var bowl: Node3D          # 돌아보는 동안 상에 내려놓는 것
	var tall := 1.3           # 말이 뜨는 높이
	var reach := 1.9          # 말을 걸 수 있는 거리
	var lines: Array = []
	var next := 0
	var home := 0.
	var turn := 0.            # 돌아본 정도 0~1
	var side := 1.
	var gaze := Vector3.INF   # 나 말고 다른 사람을 볼 때 그 자리
	var late := -1.           # 이때부터 돌아본다
	var until := -1.          # 이때까지 나를 본다
	var talking := false      # 나와 말하는 중
	var live: RefCounted      # 지금 떠 있는 말풍선
	var wait := 0.            # 다음 말까지의 숨
	var drawn := 0.           # 내가 바라본 지 얼마나 되었나
	var staged := false       # 몸까지 다른 장면이 움직이는 중(Meal.gd)
	var led := false          # 정해진 장면이 이 사람의 말을 이끄는 중
	var hums: Array = []      # 혼잣말. 앞에 ~ 를 붙이면 가까이 가야 읽힌다
	var hum := 5.             # 다음 혼잣말까지
	var seen := -99.          # 마지막으로 힐끗 본 때
	var stood := 0.           # 내가 곁에 머문 시간
	var queue: Array = []     # 이어서 할 말
var shop: Node3D
var town: Control
var all: Dictionary = {}
var chats: Array = []
var chat := -1
var step := 0
var pause := 9.               # 다음 이야기까지
var held := false
var quiet := false            # 내가 앉아 먹는 동안에는 아무도 말을 걸거나 떠들지 않는다(Meal.gd)
var busy_until := -1.         # 내가 누군가와 말하는 동안에는 서로 이야기를 걸지 않는다

func _init(shop_in: Node3D,book: String) -> void:
	shop = shop_in
	town = shop.town
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book))
	chats = notes.chats
	set_meta("talk",notes.talk)
	set_meta("hums",notes.hums)

func add(name: String,node: MeshInstance3D,ways: Array,rest: Array,more := {}) -> One:
	var one := One.new()
	one.name = name
	one.node = node
	one.base = node.get_meta("clip")
	one.ways = ways
	one.rest = rest
	one.home = node.get_meta("heading")
	one.lines = get_meta("talk").get(name,[])
	for k: String in more:
		one.set(k,more[k])
	one.hums = get_meta("hums").get(name,[])
	one.hum = 4.+all.size()*3.7
	town.voices().watch(node,Vector3(0,one.tall-.21,0),one.reach)
	all[name] = one
	return one

# ---- 말. 말풍선은 거리에 하나뿐인 Speech.gd 가 띄운다
func bubble(words: String,one: One,now: float,more := {}) -> float:
	var speech: Node3D = town.voices()
	if live(one) and one.live.to=="me" and more.get("to","")!="me": one.queue.push_front(one.live.words)      # 멎어 있던 말은 나중에 다시
	var set_ := {"mouth":Vector3(0,one.tall-.21,0),"head":.21,"look":one.name,"loud":.75,"to":"other"}
	set_.merge(more,true)
	one.live = speech.say(words,one.node,set_,now)
	if set_.loud>1.2 and set_.to=="all": startle(one,now,speech.air.power)
	return one.live.stay+.15

# 주문을 부르면 가장 가까운 손님 하나가 고개를 든다
func startle(from: One,now: float,power: float) -> void:
	if power<=0.: return
	var mouth := shop.to_local(from.node.global_position)+Vector3(0,1.5,0)
	var near: One = null
	var best := 2.6
	for one: One in all.values():
		var far := mouth.distance_to(shop.to_local(one.node.global_position))
		if one==from or not one.ways or one.swing<0. or one.talking or one.until>now or far>best: continue
		best = far
		near = one
	if not near: return
	near.gaze = mouth
	near.side = side_to(near,mouth)
	near.late = now+.35
	near.until = near.late+1.5

func live(one: One) -> bool: return one.live!=null and one.live in town.voices().all

# 말을 걸면 그 사람들끼리 하던 이야기는 거기서 끊긴다
func hush(one: One) -> void:
	if chat>=0:
		for k: Array in chats[chat]:
			if k[0]==one.name:
				chat = -1
				pause = 14.
				return

func side_to(one: One,to: Vector3) -> float:
	# 몸의 왼편(+)인지 오른편(-)인지
	var way := to-shop.to_local(one.node.global_position)
	return 1. if way.dot(Basis(Vector3.UP,one.home)*Vector3.RIGHT)>=0. else -1.

# ---- 늘 하는 일. at 은 가게 기준의 내 눈
func tick(delta: float,at: Vector3,inside: bool) -> void:
	var now: float = town.clock
	notice(delta,at,inside,now)
	var hush_: bool = quiet or not town.voices().allowed()      # 말은 쉬어도 힐끗 보는 것은 남는다
	if not hush_:
		hum(delta,at,inside,now)
		gossip(delta,at,inside,now)
	for one: One in all.values():
		if hush_: one.talking = false
		else: converse(one,delta,inside,now)
		act(one,delta,at,now)
	held = Input.is_physical_key_pressed(KEY_E)

# 들어선 사람을 한 번 힐끗 보고, 곁에 오래 서 있으면 다시 돌아본다
func notice(delta: float,at: Vector3,inside: bool,now: float) -> void:
	for one: One in all.values():
		var far := (shop.to_local(one.node.global_position)-at)*Vector3(1,0,1)
		var close := far.length()
		one.stood = one.stood+delta if inside and close<1.5 else 0.
		if not one.ways or one.until>now or not inside or now<busy_until:
			continue
		if close<(2.6 if one.seen<0. else 1.5) and now-one.seen>(0. if one.seen<0. else 16.) and (one.seen<0. or one.stood>2.2):
			one.seen = now
			one.until = now+1.7
			one.side = side_to(one,at)

# 혼잣말. 한 번에 한 사람만, 옅고 작게
func hum(delta: float,at: Vector3,inside: bool,now: float) -> void:
	for one: One in all.values():
		if not inside or not one.hums or one.talking or one.led: continue
		one.hum -= delta
		if one.hum>0. or live(one) or now<busy_until or chat>=0: continue
		if shop.to_local(one.node.global_position).distance_to(at)>5.5: continue
		var words: String = one.hums.pop_front()
		one.hums.append(words)
		one.hum = 15.+5.*fposmod(one.home*7.3+now,1.)
		bubble(words.trim_prefix("~"),one,now,{"loud":0.,"to":"self","mood":"hide" if words.begins_with("~") else ""})
		for other: One in all.values(): other.hum = maxf(other.hum,3.5)
		return

# 내가 마음을 기울인 만큼 이어지는 말. 시작과 끝을 가르는 순간이 없다
func converse(one: One,delta: float,inside: bool,now: float) -> void:
	if one.staged: return
	var mind: float = town.voices().mind(one.node) if inside else 0.
	for other: One in all.values():      # 한 번에 한 사람하고만
		if other!=one and other.talking and town.voices().mind(other.node)>mind*.8: mind = 0.
	one.drawn = one.drawn+delta if mind>.45 else 0.
	if one.drawn>.5 and not one.talking and one.lines:      # 둘러보다 스친 눈길에는 말을 걸지 않는다
		one.talking = true
		one.gaze = Vector3.INF
		one.wait = maxf(one.wait,.2)
		hush(one)
	if not one.talking: return
	if mind<.02:
		one.talking = false
		return
	if mind>.2:
		one.until = now+.7
		busy_until = now+1.5
	if one.led or live(one) and town.voices().age(one.live,now)<one.live.stay-.25: return
	one.wait -= delta*smoothstep(.2,.6,mind)
	if Input.is_physical_key_pressed(KEY_E) and not held: one.wait = 0.
	if one.wait>0. or mind<.4 or one.ways and one.turn<1.: return
	if not one.queue:
		one.queue.append_array(Array((one.lines[one.next] as String).split("|")))
		one.next = (one.next+1)%one.lines.size()
	var words: String = one.queue.pop_front()
	var hide := words.begins_with("~")
	words = words.trim_prefix("~")
	if hide and one.queue: one.queue[0] = "~"+one.queue[0]      # 숨기는 말은 뒷줄까지 이어진다
	bubble(words,one,now,{"to":"me","loud":.5,"mood":"hide"} if hide else {"to":"me","loud":1.})
	one.wait = .15 if one.queue else 20. if one.next==0 else 2.2

# 손님끼리 주고받는 말. 내가 아무와도 말하지 않을 때만 이어진다
func gossip(delta: float,_at: Vector3,inside: bool,now: float) -> void:
	if not inside or now<busy_until:
		return
	pause -= delta
	if pause>0.:
		return
	if chat<0:
		chat = get_meta("told",-1)+1
		if chat>=chats.size():
			chat = 0
		set_meta("told",chat)
		step = 0
	var row: Array = chats[chat]
	if step>=row.size():
		chat = -1
		pause = 11.
		return
	var one: One = all[row[step][0]]
	var other: One = all[row[(step+1)%row.size()][0]]
	# 마주 앉은 사람은 이미 서로 보고 있다
	if one.ways.size()>1 and one.until<now and one.turn<.05:
		one.gaze = shop.to_local(other.node.global_position)
		one.side = side_to(one,one.gaze)
		one.until = now+2.4
	pause = bubble(row[step][1],one,now)+.35
	step += 1

func act(one: One,delta: float,at: Vector3,now: float) -> void:
	if one.staged: return
	if not one.ways and one.swing<0.:      # 돌아보는 그림이 없는 사람은 손을 멈추고 몸을 돌린다
		one.turn = move_toward(one.turn,1. if one.until>now else 0.,delta/.7)
		var to := at-shop.to_local(one.node.global_position)
		one.node.set_meta("heading",one.home+clampf(wrapf(atan2(to.x,to.z)-one.home,-PI,PI),one.swing,-one.swing)*smoothstep(0.,1.,one.turn))
		if one.turn>.15: town.play(one.node,one.still,.1+.28*float(fposmod(now,2.4)<.9))
		return
	if not one.ways:
		return
	var look := one.until>now and now>=one.late
	if look and one.turn<=0.:
		if one.talking:
			one.side = side_to(one,at)
		# 하던 한 입은 마저 먹는다
		var clip: Array = town.people.clips[one.base]
		var u: float = fposmod(now*clip[2]/clip[0]+one.node.get_meta("start"),1.)
		if one.rest and not (u>=one.rest[0] or u<=one.rest[1]):
			return
		var need := shop.to_local(town.eye.global_position)-shop.to_local(one.node.global_position)
		if one.gaze!=Vector3.INF:
			need = one.gaze-shop.to_local(one.node.global_position)
		one.toward = clampf(absf(wrapf(atan2(need.x,need.z)-one.home,-PI,PI))-1.5,0.,maxf(one.swing,0.))
	var was := one.turn
	one.turn = move_toward(one.turn,1. if look else 0.,delta/TURN_TIME)
	if one.bowl:
		var down := one.turn*5.99>=2.
		if down and not one.bowl.visible and town.has_meta("ears"):
			town.get_meta("ears").ring(shop,one.bowl.position,"bowl",-3.)
		one.bowl.visible = down
	if one.turn<=0.:
		one.node.remove_meta("face")
		if was>0.:
			one.gaze = Vector3.INF
			var c: Array = town.people.clips[one.base]
			one.node.set_meta("start",fposmod(-now*c[2]/c[0],1.))      # 하던 동작을 처음부터 다시
			one.node.set_meta("heading",one.home)
			town.play(one.node,one.base)
		return
	var title: String = one.ways[0] if one.side>0. or one.ways.size()<2 else one.ways[1]
	var k := int(one.turn*5.99)
	if one.turn>=1.:
		var said: float = town.voices().age(one.live,now) if live(one) else 99.
		if said>.2 and said<one.live.talk if live(one) else false:
			k = 6+int(said*FPS)%8
		else:
			k = 15 if fposmod(now+one.home,3.1)<.13 else 14
	var fps: float = town.people.clips[title][2]
	town.play(one.node,title,(k+.5)/fps)
	var ease_ := smoothstep(0.,1.,one.turn)
	var seen: Vector3 = (shop.to_global(one.gaze) if one.gaze!=Vector3.INF else town.eye.global_position)-one.node.global_position
	one.node.set_meta("face",lerp_angle(one.home+shop.global_rotation.y,atan2(seen.x,seen.z),ease_))      # 말풍선이 기우는 쪽
	var goal := one.home+one.side*one.toward
	if one.swing<0.:      # 서 있는 사람은 내 쪽으로 몸을 돌린다
		var way := (one.gaze if one.gaze!=Vector3.INF else at)-shop.to_local(one.node.global_position)
		goal = one.home+clampf(wrapf(atan2(way.x,way.z)-one.home,-PI,PI),one.swing,-one.swing)
	one.node.set_meta("heading",lerpf(one.home,goal,ease_))
