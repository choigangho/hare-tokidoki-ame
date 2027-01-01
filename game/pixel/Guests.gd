extends RefCounted
## 라멘집에 드나드는 손님과 줄. 다 먹은 사람은 일어나 나가고, 자리가 없으면 처마 밑에서 기다리고, 비면 점원이 말 없이 손짓해 들인다.
## 나도 같은 줄에 선다. 처마 밑 줄 끝에 서 있으면 온 차례대로 불리고, 부른 자리는 내가 앉을 때까지 비워 둔다.
## 그림은 tools/pixel/own/line.py. 가게의 live() 가 tick() 을 부르고, Meal.gd 가 open_() 으로 앉을 수 있는 자리를 묻는다.
const SEATS := [-1.55,-2.3,-3.05,-3.8,-4.5]
const SPOT := [Vector3(-1.10,0,.62),Vector3(-1.72,0,.66),Vector3(-2.34,0,.62)]      # 처마 밑. 창으로 주방이 보인다
const DOOR := [Vector3(.02,0,1.15),Vector3(.10,0,-.55)]
const PANE := Vector3(-1.58,0,-.56)      # 창 안쪽, 줄 선 사람이 보이는 데
const WALK := 2.4
const FAR := 19.
const ME := "나"
enum {OUT,COME,LINE,IN,SIT,HUNGRY,EAT,UP,LEAVE}
class Guest:
	var name := ""
	var node: MeshInstance3D
	var eats := ""           # 먹는 동작
	var state := OUT
	var t := 0.              # 이 상태가 된 지
	var seat := -1
	var came := 0.           # 줄에 선 때
	var path: Array[Vector3] = []
	var stuck := 0.
	var side := 1.           # 어느 쪽에서 왔나
	var one: RefCounted      # Folk 의 사람(고개를 돌려 나를 보는 이). 없을 수도 있다
	var dish: Node3D         # 먹고 간 그릇
var shop: Node3D
var town: Control
var all: Array[Guest] = []
var held := ["","할아버지","","학생","일꾼"]      # 자리마다 앉았거나 부른 사람
var mine := -1               # 내가 앉은 자리
var queued := -1.            # 내가 줄에 선 때. 안 섰으면 음수
var promised := 0.           # 나를 부르고 지난 시간
var now := 0.
var pause := 7.              # 다음 사람이 일어날 때까지
var calling := -1.           # 점원이 손짓하는 시각
var called: Guest            # 손짓을 기다리는 사람
var job: Guest               # 점원이 그릇을 내주거나 치우는 손님
var job_t := 0.
var job_z := 0.
var giving := false
var glim: OmniLight3D
var visits := 0              # 내가 먹고 간 횟수
var been := 0.               # 내가 들어와 있은 시간
var next := 24.              # 다음 손님이 올 때까지
var log_ := "--meal-log" in OS.get_cmdline_user_args()

func _init(shop_in: Node3D) -> void:
	shop = shop_in
	town = shop.town
	var kept: Node3D = town.stage
	town.stage = shop
	for k: Array in [["suit","suit_eat"],["coat","ln_coat_eat"],["student","ln_student_eat"]]:
		var g := Guest.new()
		g.name = k[0]
		g.eats = k[1]
		if k[0]=="suit":
			for node in town.cast:
				if shop.is_ancestor_of(node) and node.get_meta("clip")=="suit_eat": g.node = node
			g.state = EAT
			g.t = 90.
			g.seat = 0
			held[0] = "suit"
		else:
			g.node = town.actor("ln_%s_go"%k[0],Vector3(0,-9,0),0.)
			g.node.visible = false
		g.dish = shop.piece(Vector3(shop.BAR-.14,1.,0),func() -> void:      # 국물만 조금 남은 그릇
			shop.dish(Vector3.ZERO,1.)
			shop.top("mt_soup0",Vector3(0,.040,0),.074))
		g.dish.visible = false
		all.append(g)
	var layers_: int = town.lamp_layers
	town.lamp_layers = shop.LAYER|7
	glim = town.lamp(Vector3(-1.45,1.75,-.12),"ffcf98",0.,1.3)      # 창가로 온 점원의 얼굴을 비춘다
	town.lamp_layers = layers_
	town.stage = kept
	if "--full" in OS.get_cmdline_user_args():      # 시험: 자리가 다 차고 한 사람이 기다리는 데서 시작한다
		visits = 1
		var coat := guest("coat")
		coat.seat = 2
		held[2] = "coat"
		coat.node.visible = true
		go(coat,EAT)
		coat.t = 60.
		var student := guest("student")
		student.node.visible = true
		student.node.position = SPOT[0]
		go(student,LINE)

func say_(words: String) -> void:
	if log_: print("밥 ",snappedf(town.clock,.1)," 손님 ",words)

func guest(name: String) -> Guest:
	for g in all:
		if g.name==name: return g
	return null

# 내가 앉아도 되는 자리인가
func open_(i: int) -> bool: return clean(i) and (held[i]=="" and not line() or held[i]==ME)

func clean(i: int) -> bool: return not all.any(func(g: Guest) -> bool: return g.dish.visible and absf(g.dish.position.z-SEATS[i])<.1)      # 앞사람 그릇이 치워졌나

func working() -> bool: return calling>=0. or job!=null

func full() -> bool: return "" not in held

# 줄에 선 차례
func line() -> Array[Guest]:
	var out: Array[Guest] = []
	for g in all:
		if g.state==LINE or g.state==COME and g.came>0.: out.append(g)
	out.sort_custom(func(a: Guest,b: Guest) -> bool: return a.came<b.came)
	return out

func sat(i: int) -> void:      # 내가 앉았다
	for k in held.size():
		if held[k]==ME: held[k] = ""
	held[i] = ME
	mine = i
	queued = -1.
	promised = 0.

func left(ate: bool) -> void:      # 내가 일어섰다
	if mine<0: return
	if ate:
		visits += 1
		held[mine] = ""
		pause = maxf(pause,5.)
	mine = -1

# ---- 늘 하는 일. at 은 가게 기준의 내 눈
func tick(delta: float,at: Vector3,meal: RefCounted) -> void:
	now += delta
	pause -= delta
	var inside := at.z<-.3
	been = been+delta if inside and mine<0 else 0.
	me(delta,at,meal.ordered>=0 and not meal.paid)
	come(delta,at)
	finish(at)
	invite(meal)
	errand(delta,meal,at)
	for g in all: act(g,delta,at)
	var by_door := false
	for g in all:
		if g.state in [IN,LEAVE] and absf(g.node.position.x)<1.3 and absf(g.node.position.z)<1.7: by_door = true
	if by_door: shop.hold = 1.
	elif shop.hold==1. and get_meta("door",false): shop.hold = -1.
	set_meta("door",by_door)

# 처마 밑 줄 끝에 서면 줄을 선 것이다. 멀리 벗어나면 차례를 잃는다
func me(delta: float,at: Vector3,eating: bool) -> void:
	if mine>=0 or eating: return
	var under := at.z>.15 and at.z<1.75 and at.x>-3.6 and at.x<-.75
	if queued<0. and under and (full() or line()):
		queued = now
		say_("나도 줄에 섬")
	elif queued>=0. and not under and at.z>-.3 and ME not in held and (at.z>2.6 or absf(at.x)>4.6):
		queued = -1.
		say_("내가 줄에서 나감")
	if ME in held:
		promised += delta
		if promised>45. and at.z>-.3:      # 불러도 안 오면 다음 사람
			held[held.find(ME)] = ""
			queued = -1.
			promised = 0.

# 한 사람씩 온다. 내가 서서 자리를 고르는 동안에는 마지막 빈자리를 채우지 않는다
func come(delta: float,at: Vector3) -> void:
	next -= delta
	if next>0.: return
	if mine<0 and visits==0 or mine<0 and held.count("")<2 and at.z<1. and not full(): return
	if line().size()>=2: return
	for g in all:
		if g.state!=OUT or g.t<20.: continue
		g.side = -1. if at.x>0. else 1.
		g.node.position = Vector3(FAR*g.side,0,2.5)
		g.came = now
		g.node.visible = true
		go(g,COME)
		next = 26.
		return

# 다 먹은 사람이 일어난다. 기다리는 사람이 있으면 오래 앉아 있지 않는다
func finish(at: Vector3) -> void:
	if pause>0. or job: return
	var waiting := queued>=0. and ME not in held
	var best: Guest = null
	for g in all:
		if g.state in [UP]: return
		if g.state!=EAT: continue
		var enough := 14. if waiting else 40. if line() else 170.
		if g.name=="suit" and visits==0 and mine<0: enough = 0. if been>2.5 else INF      # 처음 들어가 둘러볼 때 한 사람이 일어난다
		if g.t>enough and (not best or g.t>best.t): best = g
	if best:
		if best.one and best.one.turn>0.:      # 나를 보던 중이면 눈을 거둔 다음에 일어난다
			best.one.until = -1.
			best.one.talking = false
			best.one.drawn = -3.
			return
		pause = 11.
		go(best,UP)

# 빈자리가 나면 먼저 온 사람을 부른다
func invite(meal: RefCounted) -> void:
	if calling>=0. or pause>6. or job: return
	var i := -1
	for k in held.size():
		if held[k]=="" and clean(k):
			i = k
			break
	if i<0: return
	var first: Guest = null
	for g in line():
		if g.state==LINE: first = g; break
	var me_first := queued>=0. and (not first or queued<first.came) and ME not in held
	if not first and not me_first: return
	if meal.busy_mate:      # 점원이 바쁘면 눈치껏 들어간다
		if me_first: return
	else:
		calling = 0.
	if me_first:
		held[i] = ME
		promised = 0.
		say_("나를 부름 %d"%i)
	else:
		held[i] = first.name
		first.seat = i
		first.came = 0.
		if calling==0.: called = first
		else: enter(first)

func enter(first: Guest) -> void:
	var i := first.seat
	first.path = [Vector3(-.85,0,1.05),DOOR[0],DOOR[1],Vector3(.46,0,-1.1),Vector3(.44,0,SEATS[i]),Vector3(.27,0,SEATS[i])]
	go(first,IN)

# 점원의 손짓, 그릇 내주기, 빈 그릇 치우기. 내 일을 보는 동안에는 하지 않는다
func errand(delta: float,meal: RefCounted,at: Vector3) -> void:
	var mate: MeshInstance3D = shop.greeter
	if calling>=0.:      # 창가로 와서 유리를 두 번 두드리고, 손짓한 뒤 빈자리를 가리킨다
		if calling==0.: meal.lend("mate",true)
		var was_ := calling
		calling += delta
		var keep_: float = meal.cook_t
		meal.cook_t = calling
		if calling<WALK: meal.walk(mate,meal.HOME,PANE,0.,WALK,"me_mate_side",0.)
		elif calling<WALK+2.6:
			var u := calling-WALK
			var to: Vector3 = (at if ME in held and not called else SPOT[0])-PANE
			var facing := clampf(atan2(to.x,to.z),-1.,.6)
			glim.light_energy = 1.6*smoothstep(0.,.3,u)*(1.-smoothstep(2.2,2.6,u))
			for k: float in [.25,.45]:
				if was_-WALK<k and u>=k: meal.ring(PANE+Vector3(0,1.3,.5),"tick",7.)
			meal.pose(mate,PANE,facing,"ln_mate_call",clampf(u-.5,0.,1.95))
			if u>.9 and called:
				enter(called)
				called = null
		elif calling<WALK*2.+2.6: meal.walk(mate,PANE,meal.HOME,WALK+2.6,WALK*2.+2.6,"me_mate_side")
		else:
			calling = -1.
			mate.position = meal.HOME
			meal.lend("mate",false)
		meal.cook_t = keep_
		return
	if not job:
		if meal.busy_mate: return
		for g in all:
			if g.state==HUNGRY and g.t>9. or g.dish.visible and g.t>1.5 and g.state in [LEAVE,OUT]: job = g; break
		if not job: return
		job_t = 0.
		job_z = SEATS[job.seat] if job.state==HUNGRY else job.dish.position.z
		giving = job.state==HUNGRY
		meal.lend("mate",true)
	var was := job_t
	job_t += delta
	var z := job_z      # 치우는 동안 손님은 이미 자리를 떠났으니 처음 잡은 자리를 끝까지 쓴다
	var to := Vector3(-1.72,0,z)
	var far: float = maxf(.25,absf(z-meal.HOME.z)/1.1)
	var keep: float = meal.cook_t
	meal.cook_t = job_t
	if job_t<far: meal.walk(mate,meal.HOME,to,0.,far,"me_mate_side")
	elif job_t<far+1.25:
		var u := job_t-far
		meal.pose(mate,to,PI*.5,"me_mate_lay",u if giving else maxf(0.,1.25-u))
		if was-far<.5 and u>=.5:
			if giving:
				meal.ring(Vector3(-1.2,1.2,z),"bowl",-3.)
				go(job,EAT)
			else:
				meal.ring(Vector3(-1.2,1.2,z),"bowl",-6.)
				job.dish.visible = false
	elif job_t<far*2.+1.25: meal.walk(mate,to,meal.HOME,far+1.25,far*2.+1.25,"me_mate_side")
	else:
		mate.position = meal.HOME
		job = null
		meal.cook_t = keep
		meal.lend("mate",false)
		return
	meal.cook_t = keep

# ---- 한 사람의 몸
func go(g: Guest,s: int) -> void:
	g.state = s
	g.t = 0.
	g.stuck = 0.
	say_(g.name+" "+["멀어짐","옴","줄","들어옴","앉음","기다림","먹음","일어섬","나감"][s])
	if g.name=="suit" and shop.folk:
		g.one = shop.folk.all.suit
		g.one.staged = s!=EAT
		g.one.turn = 0.
		g.one.until = -1.
		g.one.talking = false
		g.node.remove_meta("face")
		if g.one.bowl: g.one.bowl.visible = false
	var seated := Vector3(-.22,.19,SEATS[g.seat]) if g.seat>=0 else Vector3.ZERO
	match s:
		EAT:
			g.node.position = seated
			g.node.set_meta("heading",-PI*.5)
			g.node.set_meta("start",fposmod(-town.clock*town.people.clips[g.eats][2]/town.people.clips[g.eats][0],1.))
			if g.one:
				g.one.home = -PI*.5
				g.one.node.set_meta("heading",-PI*.5)
				g.one.bowl.position.z = SEATS[g.seat]
			town.play(g.node,g.eats)
		IN: ready(g,["go"],[PI*.5,PI,0.,-PI*.5])
		SIT: g.remove_meta("soon")
		UP:
			ready(g,["go"],[PI*.5,0.])
			g.dish.position.z = SEATS[g.seat]
			g.dish.visible = true
		LEAVE:
			held[g.seat] = ""
			g.came = 0.
			g.side = -g.side
			g.path = [Vector3(.50,0,SEATS[g.seat]+.2),Vector3(.50,0,-1.),DOOR[1],DOOR[0],Vector3(.35*g.side,0,2.1),Vector3(3.5*g.side,0,2.5),Vector3(FAR*g.side,0,2.5)]
			g.seat = -1
		OUT: g.node.visible = false

# 다음 동작의 그림을 미리 읽어 둔다. 늦으면 선 채로 미끄러진다
func ready(g: Guest,clips: Array,ways: Array) -> void:
	var at: Vector3 = Vector3(.27,0,SEATS[g.seat]) if g.seat>=0 and g.state!=IN else g.node.position
	town.foresee(clips.map(func(k: String) -> String: return "ln_%s_%s"%[g.name,k]),shop.to_global(at),ways.map(func(h: float) -> float: return h+shop.global_rotation.y))

func act(g: Guest,delta: float,at: Vector3) -> void:
	g.t += delta
	var still: String = "ln_%s_wait"%g.name if g.name!="suit" else "ln_suit_rise"
	match g.state:
		COME,LINE:
			if g.state==COME and g.t<delta*1.5 and g.name!="suit": ready(g,["wait"],[PI*.5+.35])
			var k := line().find(g)
			if queued>=0. and queued<g.came: k += 1      # 내가 먼저면 한 자리 비켜 선다
			var to: Vector3 = SPOT[clampi(k,0,2)]
			if g.state==COME and absf(g.node.position.x-to.x)>1.2: to.z = 2.0
			if walk(g,to,delta,at,1.05 if g.state==COME else .7):
				if g.state==COME:
					g.came = now
					go(g,LINE)
				g.node.set_meta("heading",lerp_angle(g.node.get_meta("heading"),PI*.5+.35,1.-exp(-delta*5.)))
				if g.name=="suit": town.play(g.node,still,13.5/town.people.clips[still][2])
				else: town.play(g.node,still)
		IN,LEAVE:
			if g.state==IN and g.path.size()==2 and not g.has_meta("soon"):
				g.set_meta("soon",true)
				ready(g,["rise"],[-PI*.5])
			if g.path and walk(g,g.path[0],delta,at,1.0): g.path.pop_front()
			if not g.path: go(g,SIT if g.state==IN else OUT)
		SIT,UP:      # 일어서는 그림을 거꾸로 돌리면 앉는다
			var clip := "ln_%s_rise"%g.name
			var fps: float = town.people.clips[clip][2]
			var long := 14./fps
			var u := clampf(g.t/long,0.,.999)
			if g.state==SIT: u = .999-u
			var h := lerp_angle(g.node.get_meta("heading"),-PI*.5,1.-exp(-delta*9.))
			g.node.set_meta("heading",h)
			g.node.position = Vector3(-.22,.19,SEATS[g.seat]).lerp(Vector3(.27,0,SEATS[g.seat]),smoothstep(.42,.95,u))
			town.play(g.node,clip,u*long)
			if g.t>long: go(g,HUNGRY if g.state==SIT else LEAVE)
		HUNGRY: town.play(g.node,"ln_%s_rise"%g.name,.01)

# 한 걸음. 닿았으면 true. 내가 길을 막고 있으면 잠깐 섰다가 비켜 지나간다
func walk(g: Guest,to: Vector3,delta: float,at: Vector3,speed: float) -> bool:
	var p := g.node.position
	p.y = 0.
	var way := to-p
	if way.length()<.05: return true
	var d := way.normalized()
	var me_ := Vector3(at.x,0,at.z)-p
	var block := me_.length()<.85 and me_.dot(d)>.1
	for o in all:
		if o!=g and o.node.visible and o.state in [IN,LEAVE] and g.state in [IN,LEAVE]:
			var q := o.node.position-p
			if q.length()<.8 and q.dot(d)>.1 and o.state==LEAVE and g.state==IN: block = true
	g.stuck = g.stuck+delta if block else maxf(0.,g.stuck-delta*.5)
	if block and g.stuck<3.5:
		town.play(g.node,"ln_%s_rise"%g.name,13.5/11.)      # 반듯이 선 그림
		return false
	var step := minf(speed*delta,way.length())
	g.node.position = p+d*step
	g.node.set_meta("heading",lerp_angle(g.node.get_meta("heading"),atan2(d.x,d.z),1.-exp(-delta*8.)))
	town.play(g.node,"ln_%s_go"%g.name)
	return false
