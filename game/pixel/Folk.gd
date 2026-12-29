extends RefCounted
## 가게 사람들의 반응과 말. 다가서면 하던 일을 마저 하고 나를 돌아보고, 서로 이야기하고, 말을 걸면(E) 대답한다.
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
	var until := -1.          # 이때까지 나를 본다
	var saying := -1.         # 말하기 시작한 때
	var stop_ := -1.          # 말이 끝나는 때
	var seen := -99.          # 마지막으로 힐끗 본 때
	var stood := 0.           # 내가 곁에 머문 시간
	var queue: Array = []     # [그림 이름, 글자 수, 시작할 때]
var shop: Node3D
var town: Control
var all: Dictionary = {}
var chats: Array = []
var chat := -1
var step := 0
var pause := 9.               # 다음 이야기까지
var said: Dictionary = {}     # 떠 있는 말: 마디 → [시작, 머묾, 사람]
var held := false
var aimed: One
var hint: Label
var busy_until := -1.         # 내가 누군가와 말하는 동안에는 서로 이야기를 걸지 않는다
var asks: Array = []          # 영상에서 말을 거는 때

func _init(shop_in: Node3D,book: String) -> void:
	shop = shop_in
	town = shop.town
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book))
	chats = notes.chats
	set_meta("talk",notes.talk)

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
	all[name] = one
	return one

# ---- 말
func bubble(line: String,one: One,now: float,near_: bool) -> float:
	for node: MeshInstance3D in said.keys():
		if said[node][2]==one:
			drop(node)
	var letters: float = town.note("say")[line][2]
	var stay := .9+letters*.13
	var at := place(one)
	var node: MeshInstance3D = shop.voice(line,at)
	var quad: QuadMesh = node.mesh
	# 가까울수록 작게 띄우고, 화면 밖으로 잘리지 않게 옆으로 민다
	var seen: Vector3 = town.eye.global_transform.affine_inverse()*node.global_position
	var far := maxf(-seen.z,.5)
	quad.size *= clampf(far/3.,.36,1.)
	var shift := quad.size.x*(.22 if near_ else .5)-.03
	quad.center_offset = Vector3(shift,quad.size.y*.5,0)
	node.sorting_offset = 2.
	said[node] = [now,stay,one,shift]
	hold(node)
	one.saying = now
	one.stop_ = now+stay-.5
	return stay+.25

# 떠 있는 동안 고개를 돌리거나 다가서도 끝이 화면 밖으로 잘리지 않게 붙잡는다
func hold(node: MeshInstance3D) -> void:
	var quad: QuadMesh = node.mesh
	var p: Vector3 = town.eye.global_transform.affine_inverse()*node.global_position
	var flat := Vector2(p.x,p.z)
	if p.z>-.3:
		return
	var k: float = tan(deg_to_rad(town.eye.fov*.5))*town.size.x/town.size.y*.95
	var r := Vector2(-flat.y,flat.x)/flat.length()      # 말풍선이 누운 쪽. 화면 가장자리에서는 끝이 내게 더 가깝다
	var w := quad.size.x*.5
	var shift: float = said[node][3]
	if r.x+r.y*k>.05:
		shift = minf(shift,(-p.z*k-p.x)/(r.x+r.y*k)-w)
	if r.x-r.y*k>.05:
		shift = maxf(shift,(p.z*k-p.x)/(r.x-r.y*k)+w)
	quad.center_offset.x = shift

func place(one: One) -> Vector3: return shop.to_local(one.node.global_position)+Vector3(0,one.tall,0)

func drop(node: MeshInstance3D) -> void:
	said.erase(node)
	town.boards.erase(node)
	node.queue_free()

func speak(one: One,now: float) -> void:
	var i := mini(one.next,one.lines.size()-1)
	one.next = (one.next+1)%one.lines.size()
	one.queue.clear()
	var parts: PackedStringArray = one.lines[i].split("|")
	for j in parts.size():
		one.queue.append("t_%s_%d_%d"%[one.name,i,j])
	one.until = now+60.
	busy_until = now+60.
	hush(one)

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
	for node: MeshInstance3D in said.keys():
		var t: float = now-said[node][0]
		if t>said[node][1]+.5 or t<0.:
			drop(node)
		else:
			hold(node)
			shop.utter(node,t,said[node][1])
	notice(delta,at,inside,now)
	aim(at,inside,now)
	gossip(delta,at,inside,now)
	for one: One in all.values():
		act(one,delta,at,now)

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

func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.keycode = KEY_E
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func aim(at: Vector3,inside: bool,now: float) -> void:
	aimed = null
	var best := .90
	if inside:
		for one: One in all.values():
			var to := place(one)-Vector3(0,.12,0)-at
			if to.length()>one.reach:
				continue
			var hit: float = (shop.global_basis*to).normalized().dot(-town.eye.global_basis.z)
			if hit>best:
				best = hit
				aimed = one
	if asks and now>=asks[0]:      # 영상에서도 진짜 키를 눌러 말을 건다
		key(true)
		asks.pop_front()
	elif held:
		if town.filming:
			key(false)
	var press := Input.is_physical_key_pressed(KEY_E)
	if press and not held and aimed and not aimed.queue and now>aimed.stop_+.2:
		speak(aimed,now)
	held = press
	if not hint:
		hint = Label.new()
		hint.text = "E  말 걸기"
		var letters := FontFile.new()
		letters.load_dynamic_font("res://assets/fonts/GowunBatang-Regular.ttf")
		hint.add_theme_font_override("font",letters)
		hint.add_theme_color_override("font_color",Color("e8d2a6"))
		hint.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
		hint.add_theme_constant_override("shadow_offset_y",2)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.set_anchors_preset(Control.PRESET_FULL_RECT)
		hint.anchor_top = .86
		hint.modulate.a = 0.
		town.add_child(hint)
	hint.add_theme_font_size_override("font_size",int(town.size.y*.036))
	var show := aimed!=null and not aimed.queue and now>aimed.stop_+.5
	hint.modulate.a = move_toward(hint.modulate.a,.9 if show else 0.,1./12.)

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
	pause = bubble("c_%d_%d"%[chat,step],one,now,false)+.35
	step += 1

func act(one: One,delta: float,at: Vector3,now: float) -> void:
	# 쌓인 말을 차례로. 돌아보는 사람은 다 돌아본 다음에 입을 연다
	if one.queue and now>one.stop_+.55 and (not one.ways or one.turn>=1.):
		var wait := bubble(one.queue.pop_front(),one,now,true)
		if not one.queue:
			one.until = now+wait+.6
			busy_until = now+wait+1.5
	if not one.ways:
		return
	var look := one.until>now
	if look and one.turn<=0.:
		if one.queue:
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
		if now<one.stop_ and now>=one.saying+.2:
			k = 6+int((now-one.saying)*FPS)%8
		else:
			k = 15 if fposmod(now+one.home,3.1)<.13 else 14
	var fps: float = town.people.clips[title][2]
	town.play(one.node,title,(k+.5)/fps)
	var ease_ := smoothstep(0.,1.,one.turn)
	var goal := one.home+one.side*one.toward
	if one.swing<0.:      # 서 있는 사람은 내 쪽으로 몸을 돌린다
		var way := at-shop.to_local(one.node.global_position)
		goal = one.home+clampf(wrapf(atan2(way.x,way.z)-one.home,-PI,PI),one.swing,-one.swing)
	one.node.set_meta("heading",lerpf(one.home,goal,ease_))
