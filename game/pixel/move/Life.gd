extends Node3D
## 일상: 문 여닫고 드나들기, 라멘 먹기, 물건 사기, 자판기, 동네 사람과 말하기, 고양이 쓰다듬기.
const Moves := preload("res://pixel/move/Moves.gd")
const Person := preload("res://pixel/move/Person.gd")
const SEAT := {"hip":[0,.6,0],"rot":[.12,0,0],"spine":[.3,0,0],"head":[.12,0,0],"lh":[.12,.1,.42],"rh":[-.14,.1,.4],"lf":[.13,.2,.36],"rf":[-.14,.2,.32],"lk":[.35,.3,1],"rk":[-.35,.3,1],"le":[.7,-.7,0],"re":[-.7,-.7,0],"fist":[.62],"air":[0]}
const CROUCH := {"hip":[0,.4,-.06],"rot":[.3,.1,0],"spine":[.35,0,0],"head":[-.3,0,0],"lh":[.2,-.42,.32],"rh":[-.2,-.3,.4],"lf":[.15,0,.24],"rf":[-.15,0,-.2],"rt":[.95,-.2,0],"lk":[.5,0,1],"rk":[-.5,0,1],"fist":[.15],"air":[0]}
var game: Node3D
var spots: Array[Dictionary] = []       # at, near, label, run
var doors: Array[Dictionary] = []
var people := {}
var cats: Array[Node3D] = []
var steps: Array = []
var clock := 0.
var line: Array = []
var talk_to: Node3D
var ask_e := false
var held_thing: Node3D
var purr: AudioStreamPlayer3D
var cat: Node3D
var cat_goal := Vector3.INF
var cat_love := 0.
var strips: Array[Node3D] = []
var strip_v: Array[float] = []
var bowl: Node3D
var noodle: MeshInstance3D
var sticks: Node3D
var chosen := -1
var room := Rect2()

func box(at: Vector3,size: Vector3,c: String,to: Node3D = self,turn := 0.) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.material_override = game.yard.color(c); m.position = at; m.rotation.y = turn; to.add_child(m)
	return m

func can(at: Vector3,r: float,h: float,c: String,to: Node3D = self,r2 := -1.) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = r if r2<0. else r2; b.bottom_radius = r; b.height = h; b.radial_segments = 20; m.mesh = b; m.material_override = game.yard.color(c); m.position = at; to.add_child(m)
	return m

func lamp(at: Vector3,c: String,e: float,r: float) -> void:
	var l := OmniLight3D.new(); l.position = at; l.light_color = Color(c); l.light_energy = e; l.omni_range = r; add_child(l)

func person(id: String,at: Vector3,turn: float,look: Dictionary,tall := 1.) -> Node3D:
	var p: Node3D = Person.new(); p.game = game; p.look = look; p.position = at; p.yaw = turn; p.size = tall; p.name = id; people[id] = p
	add_child(p)
	return p

func _ready() -> void:
	ramen(); store(); house(); street(); kitty()

# ── 라멘집 ──
func ramen() -> void:
	lamp(Vector3(8.2,2.5,-8.),"ffc98a",1.5,6.5); lamp(Vector3(8.2,2.3,-11.2),"ffd9a8",.9,4.5)
	box(Vector3(8.3,.52,-9.3),Vector3(4.4,1.04,.5),"8a5f3e"); box(Vector3(8.3,1.06,-9.25),Vector3(4.6,.06,.62),"b98a5a"); game.yard.wall(6.,-9.55,10.6,-9.05,1.1)
	box(Vector3(8.3,.45,-12.1),Vector3(4.6,.9,.6),"8f8c88"); can(Vector3(7.2,1.1,-12.),.26,.4,"b9b6b0"); can(Vector3(8.2,1.1,-12.),.26,.4,"b9b6b0")
	for i in 4:
		var x := 6.8+i*1.05
		can(Vector3(x,.46,-8.45),.17,.07,"a8423a"); can(Vector3(x,.22,-8.45),.035,.44,"6a6560")
	for i in 5: box(Vector3(6.4+i*.95,2.15,-12.45),Vector3(.5,.7,.03),"efe4cc")
	bowl = Node3D.new(); add_child(bowl); bowl.position = Vector3(8.7,1.12,-10.33)
	can(Vector3(0,.045,0),.055,.09,"f2ede2",bowl,.115); can(Vector3(0,.084,0),.1,.012,"d08a35",bowl)
	can(Vector3(.03,.093,.02),.026,.01,"f7f0ea",bowl); box(Vector3(-.04,.095,-.02),Vector3(.06,.012,.045),"9a5c44",bowl); box(Vector3(.045,.1,-.05),Vector3(.05,.05,.006),"2c3a30",bowl)
	noodle = can(Vector3.ZERO,.012,1.,"f0d79a"); noodle.visible = false
	sticks = Node3D.new(); add_child(sticks); sticks.visible = false
	for q: float in [-1.,1.]: var c := can(Vector3(.006*q,0,-.115),.0036,.23,"c99a62",sticks); c.rotation = Vector3(PI*.5,.03*q,0)
	var chef := person("사장",Vector3(8.7,0,-10.7),0.,{"shirt":"e9e4d8","pants":"3a3f52","apron":"23305a","hat":"f0ece0","short":true}); chef.still = true; chef.puppet.reach.r = [bowl.position+Vector3(-.12,.04,-.03),1.]; chef.puppet.reach.l = [bowl.position+Vector3(.12,.04,-.03),1.]
	# 천 넷
	for i in 4:
		var hook := Node3D.new(); hook.position = Vector3(7.56+i*.43,2.33,-5.42); add_child(hook); strips.append(hook); strip_v.append(0.)
		box(Vector3(0,-.28,0),Vector3(.41,.56,.012),"b8402e",hook)
	doors.append({"kind":"slide","at":Vector3(8.2,0,-5.6),"n":-1.,"wide":1.7,"open":0.,"gate":1,"leaf":[leaf(Vector3(7.78,1.17,-5.68),Vector3(.86,2.3,.04),"a97a4e",true),leaf(Vector3(8.62,1.17,-5.73),Vector3(.86,2.3,.04),"a97a4e",true)],"was":false})
	spots.append({"at":Vector3(8.9,0,-8.),"near":1.1,"label":"앉아서 먹기","run":eat})

func leaf(at: Vector3,size: Vector3,c: String,glass := false) -> Node3D:
	var n := Node3D.new(); n.position = at; add_child(n)
	if not glass: box(Vector3.ZERO,size,c,n); return n
	for x: float in [-1.,1.]: box(Vector3(x*(size.x*.5-.03),0,0),Vector3(.06,size.y,size.z),c,n)
	for y: float in [-.5,-.1,.5]: box(Vector3(0,y*(size.y-.06),0),Vector3(size.x-.1,.06,size.z),c,n)
	var g := box(Vector3(0,0,0),Vector3(size.x-.08,size.y-.08,.008),c,n); var m := StandardMaterial3D.new(); m.albedo_color = Color(.95,.85,.7,.28); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .1; g.material_override = m
	return n

# ── 편의점 ──
func store() -> void:
	lamp(Vector3(-14,2.6,-8.2),"eef2ff",1.5,6.5); lamp(Vector3(-14,2.6,-11.2),"eef2ff",.9,4.)
	var tones := ["c97a5a","7a9ab0","d0b060","8aa878","b0899a"]
	for x: float in [-15.7]:
		box(Vector3(x,.75,-9.),Vector3(.5,1.5,2.8),"cfcac2"); game.yard.wall(x-.25,-10.4,x+.25,-7.6,1.5)
		for k in 3:
			for i in 9: box(Vector3(x+.27,.36+k*.42,-10.2+i*.3),Vector3(.12,.22,.17),tones[(i*3+k)%5]); box(Vector3(x-.27,.36+k*.42,-10.2+i*.3),Vector3(.12,.22,.17),tones[(i+k*2)%5])
	box(Vector3(-14.,1.05,-12.2),Vector3(4.6,2.1,.5),"b9c3cc")
	for i in 14: can(Vector3(-16.+i*.3,1.3,-11.92),.05,.17,tones[i%5])
	box(Vector3(-12.45,.5,-8.2),Vector3(.55,1.,2.4),"d5cfc4"); game.yard.wall(-12.75,-9.4,-12.15,-7.,1.); box(Vector3(-12.45,1.13,-8.6),Vector3(.32,.26,.3),"5a5a62")
	var c := person("점원",Vector3(-11.75,0,-8.05),-PI*.5,{"shirt":"5f86a0","pants":"3c3a40","hair":"4a342c","bun":true}); c.still = true
	doors.append({"kind":"auto","at":Vector3(-14.,0,-5.6),"n":-1.,"wide":1.4,"open":0.,"gate":0,"leaf":[leaf(Vector3(-14.36,1.17,-5.68),Vector3(.7,2.3,.04),"b8bcc0",true),leaf(Vector3(-13.64,1.17,-5.68),Vector3(.7,2.3,.04),"b8bcc0",true)],"was":false})
	spots.append({"at":Vector3(-14.95,0,-9.),"near":1.0,"label":"집어 들기","run":take_item})
	spots.append({"at":Vector3(-13.2,0,-8.05),"near":1.0,"label":"계산하기","run":pay,"if":func() -> bool: return held_thing!=null})

# ── 여닫이문 집 ──
func house() -> void:
	lamp(Vector3(-9.2,2.5,8.4),"ffcf9a",1.3,6.)
	var hinge := Node3D.new(); hinge.position = Vector3(-9.67,1.17,5.68); add_child(hinge); box(Vector3(.47,0,0),Vector3(.92,2.3,.05),"7a5236",hinge); can(Vector3(.84,-.1,-.06),.03,.05,"d8c890",hinge).rotation.x = PI*.5
	doors.append({"kind":"push","at":Vector3(-9.2,0,5.6),"n":1.,"wide":.95,"open":0.,"gate":2,"leaf":[hinge],"was":false})
	box(Vector3(-9.3,.38,9.4),Vector3(1.4,.06,.9),"9a7048"); game.yard.wall(-10.,8.95,-8.6,9.85,.42); box(Vector3(-9.3,.18,9.4),Vector3(1.1,.36,.6),"7c5838")
	box(Vector3(-11.3,.9,9.),Vector3(.5,1.8,2.6),"80603f"); game.yard.wall(-11.6,7.7,-11.,10.3,1.8)
	var g := person("할머니",Vector3(-8.1,0,8.),PI,{"shirt":"9a8aa0","pants":"5a5560","hair":"c9c6c2","bun":true,"skirt":"6a5a6e"},.9); g.still = true

# ── 길 위 사람들과 자판기 ──
func street() -> void:
	person("아주머니",Vector3(-3.2,0,-6.6),.4,{"shirt":"c08a78","pants":"6a5a60","skirt":"6d6a80","hair":"3a2a26","bun":true},.94)
	box(Vector3(-.75,1.05,.05),Vector3(.26,.3,.13),"d8c8a0",people["아주머니"].puppet.wear("hand_l",Node3D.new())).position = Vector3(.86,1.2,-.05)
	var kid := person("꼬마",Vector3(2.4,0,-8.5),2.6,{"shirt":"d0a040","pants":"44566a","short":true,"hat":"c0503a"},.7); kid.path.assign([Vector3(3.6,0,-11.),Vector3(-3.4,0,-10.6),Vector3(-2.,0,-12.6),Vector3(4.,0,-8.4)]); kid.pace = 1.5
	var a := person("회사원",Vector3(-24.,0,-4.9),PI*.5,{"shirt":"5a6272","pants":"3a3e4a"}); a.path.assign([Vector3(-4.,0,-4.85),Vector3(24.,0,-4.8),Vector3(24.,0,-5.),Vector3(-24.,0,-4.95)]); a.pace = 1.3
	var b := person("학생",Vector3(20.,0,4.85),-PI*.5,{"shirt":"f0ece4","pants":"2c3450","skirt":"2c3450","hair":"1f1a1c"},.95); b.path.assign([Vector3(-24.,0,4.9),Vector3(-24.,0,4.75),Vector3(24.,0,4.8),Vector3(24.,0,4.95)])
	for id: String in ["아주머니","꼬마"]: spots.append({"who":people[id],"near":2.3,"label":"말 걸기","run":func() -> void: speak(id)})
	spots.append({"at":Vector3(-19.6,0,-5.3),"near":1.,"label":"음료 뽑기","run":vend})

func kitty() -> void:
	cat = preload("res://world/animals/Cat.gd").new(); add_child(cat); cat.dress("고등어",2.); cat.position = Vector3(-7.4,0,-5.05); cat.rotation.y = 2.4; cat.stay("sit"); cats.append(cat)
	purr = AudioStreamPlayer3D.new(); var s: AudioStreamOggVorbis = game.ears.fetch("res://assets/audio/animals/purr.ogg"); 
	if s: s.loop = true; purr.stream = s
	purr.volume_db = 2.; purr.unit_size = 4.; cat.add_child(purr)
	spots.append({"who":cat,"near":1.9,"label":"쓰다듬기","run":pet})

# ── 차례대로 하는 동작 ──
## 한 걸음 = [길이(초, -1 은 E 를 누를 때까지), 시작할 때, 하는 동안(0~1, 초)]
func go(list: Array) -> void:
	steps = list; clock = 0.
	var n: Node3D = game.nagi
	n.state = "cine"; n.speed = Vector3.ZERO; n.puppet.lean = Vector3.ZERO
	n.cine = {"run":func(d: float) -> void: advance(d)}
	game.over.tip("")
	begin()

func begin() -> void:
	clock = 0.; ask_e = false
	if steps.size() and steps[0][1]: steps[0][1].call()

func advance(d: float) -> void:
	clock += d
	if steps.is_empty(): return finish()
	var s: Array = steps[0]
	if s.size()>2 and s[2]: s[2].call(clampf(clock/maxf(s[0],.001),0.,1.) if s[0]>0. else clock,d)
	if s[0]==-2.:
		if s[3].call() or clock>6.: next_step()
		return
	if (s[0]>=0. and clock>=s[0]) or (s[0]<0. and ask_e and clock>.25):
		if s[0]<0. and not game.over.full(): game.over.shown = 999.; ask_e = false; return
		next_step()

func next_step() -> void:
	steps.pop_front()
	if steps.is_empty(): finish()
	else: begin()

func finish() -> void:
	var n: Node3D = game.nagi
	n.state = "free"; n.puppet.reach.r[1] = 0.; n.puppet.reach.l[1] = 0.; n.puppet.use("Idle_Loop",.3); n.puppet.gaze = Vector3.INF
	game.over.quiet(); release()

func release() -> void:
	if game.cam.shots.size(): game.cam.shots.clear(); game.cam.back = 0.; game.cam.inside = 1.; game.cam.away = 3.; game.cam.focus = game.nagi.position+Vector3(0,1.35,0)
	game.over.band_to = 0.

func shot(run: Callable) -> void:
	game.cam.shots.clear(); game.cam.shot(1e6,run,true); game.over.band_to = .8

## 걸어가서 서기
func walk_to(p: Vector3,turn: float) -> Array:
	var from := {}
	return [clampf(game.nagi.position.distance_to(p)/1.3,.25,2.4),func() -> void: from.p = game.nagi.position; from.y = game.nagi.yaw; game.nagi.puppet.use("Walk_Loop",.2,1.),func(x: float,_d: float) -> void:
		var n: Node3D = game.nagi; n.position = from.p.lerp(p,x)
		var way := atan2(p.x-from.p.x,p.z-from.p.z)
		n.yaw = lerp_angle(lerp_angle(from.y,way,minf(1.,x*4.)),turn,smoothstep(.6,1.,x)) if from.p.distance_to(p)>.3 else lerp_angle(from.y,turn,x)
		if x>.9: n.puppet.use("Idle_Loop",.2)]

func nagi_say(text: String) -> Array: return say("나기",text,game.nagi)

func say(who: String,text: String,body: Node3D) -> Array:
	return [-1.,func() -> void:
		game.over.talk(who,text)
		var n: Node3D = game.nagi
		var o: Node3D = talk_to if talk_to else body
		if o==n: return
		n.puppet.use("Idle_Talking_Loop" if body==n else "Idle_Loop",.35)
		if o is Person: o.puppet.use("Idle_Talking_Loop" if body!=n else "Idle_Loop",.35)
		var a: Node3D = n if body!=n else o; var b: Node3D = body       # a 의 어깨 너머로 b 를 본다
		var d := b.position-a.position; d.y = 0.; d = d.normalized(); var side := d.cross(Vector3.UP)*(1. if body==n else -1.)
		var ha = 1.62*a.size; var hb = 1.6*b.size
		shot(func(x: float) -> Array:
			var t: float = x*1e6
			return [a.position-d*(.62+t*.012)+side*.46+Vector3(0,ha+.05,0),b.position+side*.12+Vector3(0,hb,0),40.]),null]

func speak(id: String) -> void:
	var p: Node3D = people[id]; talk_to = p
	var n: Node3D = game.nagi
	var d := n.position-p.position; d.y = 0.
	p.talk(true)
	var stand: Vector3 = p.position+d.normalized()*1.25
	var list := [walk_to(stand,atan2(-d.x,-d.z)),[0.,func() -> void: n.puppet.gaze = p.position+Vector3(0,1.58*p.size,0),null]]
	if id=="아주머니":
		list += [say(id,"어, 배달 총각. 오늘은 걸어 다니네?",p),nagi_say("스쿠터는 저기 세워 놨어요."),say(id,"아까 고양이가 거기 안장에서 자고 있더라.",p)]
		list.append([-1.,func() -> void:
			game.over.talk("나기","J  깨우셨어요?          K  그냥 두셨죠?"); game.over.shown = 999.; chosen = -1,func(_x: float,_d: float) -> void:
			ask_e = false
			if chosen>=0 and clock>.3:
				steps.insert(1,say(id,"깨우려다 내가 졌어. 눈을 이렇게 뜨는데 어떡해." if chosen==0 else "그럼. 그 얼굴을 어떻게 깨워.",p)); ask_e = true])
	else:
		list += [say(id,"형, 가면 스쿠터 알아?",p),nagi_say("...모르는데."),say(id,"어제 요 앞에서 봤어. 막 날아다녔어!",p),nagi_say("그래? 해 지기 전에 들어가."),say(id,"근데 형, 목소리가 똑같다.",p)]
	list.append([1.,func() -> void: game.over.quiet(); release(); p.talk(false); p.nod = .9; n.puppet.use("Idle_Loop",.3); n.puppet.gaze = Vector3.INF; talk_to = null,func(x: float,_d: float) -> void: n.puppet.lean = Vector3(sin(x*PI)*.4,0,0)])
	go(list)

func pet() -> void:
	var n: Node3D = game.nagi
	var d: Vector3 = cat.position-n.position; d.y = 0.
	var turn := atan2(d.x,d.z)
	var hand := {"p":Vector3.ZERO}
	var spot: Vector3 = n.position
	if d.length()<1.2: spot = cat.position-d.normalized()*1.25
	var s := d.normalized().cross(Vector3.UP)
	if absf(spot.z+s.z*2.5)>absf(spot.z-s.z*2.5): s = -s      # 길 쪽에서 본다(벽 속에 눈이 들어가지 않게)
	go([walk_to(spot,turn),
		[.55,func() -> void: n.puppet.hold(.45); n.puppet.pose = Moves.still(CROUCH); game.sound("cloth",n.position,-8.); shot(func(x: float) -> Array: return [spot+s*(2.5-x*4e4)+d.normalized()*.75+Vector3(0,.72,0),spot+d.normalized()*.42+Vector3(0,.55,0),44.]),null],
		# 손을 내밀고 기다린다. 고양이가 와서 냄새를 맡는다
		[-2.,func() -> void: cat_goal = spot+n.ahead()*.82; game.sound("meow",cat.position,-2.),func(x: float,_d: float) -> void:
			hand.p = spot+n.ahead()*.6+Vector3(0,.24,0)+s*.02; n.puppet.reach.r = [hand.p,smoothstep(0.,.7,x)],func() -> bool: return clock>1. and cat_goal==Vector3.INF],
		[1.3,null,func(x: float,_d: float) -> void: n.puppet.reach.r = [hand.p+n.ahead()*.05*x,1.]],
		[4.2,func() -> void: cat_goal = Vector3.INF; cat.head_for("sit"); purr.play(),func(x: float,_d: float) -> void:
			var k: float = sin(x*4.2*3.2)
			var head: Vector3 = cat.skeleton.global_transform*cat.skeleton.get_bone_global_pose(cat.skeleton.find_bone("head" if cat.skeleton.find_bone("head")>=0 else "Head")).origin
			var back: Vector3 = cat.global_position+Vector3(0,.2,0)+cat.global_basis.z*.12
			n.puppet.reach.r = [hand.p.lerp(head.lerp(back,.5-.5*k)+Vector3(0,.075+.02*absf(k),0),smoothstep(0.,.12,x)),1.]
			cat.squint = maxf(cat.squint,.45)],
		[.6,func() -> void: n.puppet.use("Idle_Loop",.5); release(); cat_love = 14.,func(x: float,_d: float) -> void: n.puppet.reach.r[1] = 1.-x]])

func vend() -> void:
	var n: Node3D = game.nagi; var c := {}
	go([walk_to(Vector3(-19.6,0,-5.1),PI),
		[.7,func() -> void: shot(func(_x: float) -> Array: return [Vector3(-18.2,1.5,-4.1),Vector3(-19.65,1.15,-5.7),46.]),func(x: float,_d: float) -> void: n.puppet.reach.r = [Vector3(-19.72,1.32,-5.8),sin(clampf(x*1.2,0.,1.)*PI*.5)]],
		[.5,func() -> void: game.sound("clack",n.position,-8.,1.5),func(x: float,_d: float) -> void: n.puppet.reach.r[1] = 1.-x],
		[.9,func() -> void: game.sound("thud",n.position,-7.,1.5); n.puppet.hold(.4); n.puppet.pose = Moves.still(CROUCH),func(x: float,_d: float) -> void: n.puppet.reach.r = [Vector3(-19.6,.4,-5.76),smoothstep(.2,.8,x)]],
		[.6,func() -> void:
			c.can = can(Vector3(-.85,1.43,.0),.031,.12,"b8583a",n.puppet.wear("hand_r",Node3D.new())); c.can.rotation.x = PI*.5; n.puppet.use("Idle_Loop",.5),func(x: float,_d: float) -> void: n.puppet.reach.r[1] = 1.-x],
		[.5,func() -> void: game.sound("clack",n.position,-12.,2.2),func(x: float,_d: float) -> void: n.puppet.reach.l = [n.puppet.spot("hand_r")+Vector3(0,.06,0),sin(x*PI)]],
		[2.2,null,func(x: float,_d: float) -> void:
			var up := smoothstep(0.,.25,x)*(1.-smoothstep(.8,1.,x)); n.puppet.reach.r = [n.puppet.whole("Head")*Vector3(-.05,.02,.17),up]; n.puppet.lean = Vector3(-.16*up,0,0)],
		[.3,func() -> void: c.can.queue_free(); release(),null]])

func eat() -> void:
	var n: Node3D = game.nagi; var chef: Node3D = people["사장"]; var seat := Vector3(8.95,0,-8.27)
	var top := Vector3(8.95,1.09,-9.13)
	go([walk_to(Vector3(8.95,0,-8.05),PI),
		[1.25,func() -> void: n.puppet.use("Sitting_Enter",.2,1.05); n.apron.visible = false; chef.puppet.gaze = n.position+Vector3(0,1.3,0); game.sound("cloth",n.position,-9.); shot(func(x: float) -> Array: return [Vector3(6.75-x*3e4,1.62,-8.35),Vector3(8.75,1.12,-9.05),46.]),func(x: float,_d: float) -> void: n.position = Vector3(8.95,0,-8.05).lerp(seat,x)+Vector3(0,.05*x,0)],
		say_plain("사장","왔냐."),
		[1.1,func() -> void: n.puppet.use("Sitting_Idle_Loop",.3); game.over.quiet(); game.sound("clack",top,-12.,.8),func(x: float,_d: float) -> void:
			var e := x*x*(3.-2.*x); bowl.position = Vector3(8.7,1.12,-10.33).lerp(top,e)+Vector3(0,sin(e*PI)*.12,0); chef.puppet.reach.r = [bowl.position+Vector3(-.12,.04,-.03),1.-smoothstep(.85,1.,x)*.2]; chef.puppet.reach.l = [bowl.position+Vector3(.12,.04,-.03),1.-smoothstep(.85,1.,x)*.2]],
		say_plain("사장","불기 전에 먹어."),
		[6.6,func() -> void: game.over.quiet(); n.puppet.hold(.3); n.puppet.pose = Moves.still(SEAT); sticks.visible = true; noodle.visible = true; chef.puppet.reach.r[1] = 0.; chef.puppet.reach.l[1] = 0.; shot(func(x: float) -> Array: return [Vector3(9.95+x*3e4,1.42,-9.72),Vector3(8.93,1.22,-8.72),40.]),func(x: float,d: float) -> void:
			# 집어 올려 불고, 후루룩
			var q := fmod(x*3.,1.); var mouth: Vector3 = n.puppet.whole("Head")*Vector3(0.,.05,.12)
			var up := smoothstep(.12,.4,q)*(1.-smoothstep(.86,1.,q)); var sip := smoothstep(.5,.85,q)
			# 젓가락 끝은 그릇에서 입 앞까지, 손은 오른쪽 아래에서 따라간다. 면은 끝에서 곧게 늘어진다
			var tip := (top+Vector3(.0,.1,.0)).lerp(mouth+Vector3(.0,-.03,-.03),up)+Vector3(0,.05*sin(up*PI),0)
			var hand: Vector3 = (top+Vector3(.07,.24,.1)).lerp(mouth+Vector3(.13,-.07,-.09),up)
			n.puppet.reach.r = [hand,1.]; n.puppet.reach.l = [top+Vector3(-.12,.05,.05),smoothstep(0.,.08,x)]
			n.puppet.lean = Vector3(.1*up,0,0)
			sticks.position = tip; sticks.look_at(hand+(hand-tip).normalized()*.05+Vector3(0,.03,0),Vector3.UP)
			var l := minf(.17,tip.y-top.y-.07)*(1.-sip); noodle.visible = q<.86 and l>.012
			noodle.position = tip-Vector3(0,l*.5,0); noodle.scale = Vector3(1,maxf(l,.01),1)
			if q>.5 and q<.53 and game.odd(.4): game.sound("slurp",mouth,-4.)
			if game.odd(.09): game.fx.dust(top+Vector3(0,.12,0),1,.04,.07,Color(1,.95,.88,.22),.7)],
		[.7,func() -> void: n.puppet.use("Sitting_Idle_Loop",.4); sticks.visible = false; noodle.visible = false; eaten(); game.sound("clack",top,-8.,1.1),func(x: float,_d: float) -> void:
			n.puppet.reach.r[1] = 1.-x; n.puppet.lean = Vector3(.3*(1.-x),0,0); n.puppet.reach.l[1] = 1.-x],
		nagi_plain("잘 먹었습니다."),
		say_plain("사장","그릇은 거기 두고. 배달 있다."),
		[1.05,func() -> void: game.over.quiet(); release(); n.puppet.use("Sitting_Exit",.2,1.); n.apron.visible = true,func(x: float,_d: float) -> void: n.position = seat.lerp(Vector3(8.95,0,-7.9),x)]])

func eaten() -> void:
	for k in [2,3,4]: bowl.get_child(k).visible = false

func say_plain(who: String,text: String) -> Array: return [-1.,func() -> void: game.over.talk(who,text),null]
func nagi_plain(text: String) -> Array: return say_plain("나기",text)

func take_item() -> void:
	var n: Node3D = game.nagi; var at := Vector3(-15.36,1.2,n.position.z)
	if held_thing: held_thing.queue_free()
	go([walk_to(Vector3(-14.86,0,clampf(n.position.z,-10.,-8.)),-PI*.5),
		[.5,null,func(x: float,_d: float) -> void: at.z = n.position.z-.1; n.puppet.reach.r = [at,smoothstep(0.,1.,x)]],
		[.5,func() -> void:
			var h := Node3D.new(); n.puppet.wear("hand_r",h); held_thing = box(Vector3(-.85,1.41,.02),Vector3(.13,.19,.1),"d0b060",h); game.sound("cloth",at,-14.,1.4),func(x: float,_d: float) -> void: n.puppet.reach.r = [at.lerp(n.position+n.ahead()*.3+Vector3(0,1.15,0),x),1.]],
		[.7,null,func(x: float,_d: float) -> void: n.puppet.gaze = n.puppet.spot("hand_r"); n.puppet.reach.r[1] = 1.-smoothstep(.4,1.,x)]])

func pay() -> void:
	var n: Node3D = game.nagi; var c: Node3D = people["점원"]; var top := Vector3(-12.52,1.08,-8.05); var got := {}
	talk_to = c
	go([walk_to(Vector3(-13.15,0,-8.05),PI*.5),
		[.55,func() -> void: shot(func(x: float) -> Array: return [Vector3(-13.9+x*2e4,1.6,-6.5),Vector3(-12.5,1.22,-8.15),48.]),func(x: float,_d: float) -> void: n.puppet.reach.r = [top,x]],
		[.5,func() -> void: held_thing.queue_free(); held_thing = null; got.b = box(top+Vector3(0,.03,0),Vector3(.13,.19,.1),"d0b060"); game.sound("clack",top,-12.),func(x: float,_d: float) -> void: n.puppet.reach.r[1] = 1.-x],
		[.6,func() -> void: game.sound("beep",top,-8.),func(x: float,_d: float) -> void: c.puppet.reach.r = [top+Vector3(.05,.06,0),sin(x*PI)]; got.b.position = top+Vector3(.06*sin(x*PI),.03+.08*sin(x*PI),0)],
		say_plain("점원","봉투 드릴까요?"),nagi_plain("그냥 들고 갈게요."),
		[.5,func() -> void: game.over.quiet(),func(x: float,_d: float) -> void: n.puppet.reach.r = [top,x]],
		[.6,func() -> void:
			got.b.queue_free(); var h := Node3D.new(); n.puppet.wear("hand_r",h); held_thing = box(Vector3(-.85,1.41,.02),Vector3(.13,.19,.1),"d0b060",h); c.nod = .9; release(); talk_to = null,func(x: float,_d: float) -> void: n.puppet.reach.r[1] = 1.-x],
		[.1,func() -> void: spend(),null]])

func spend() -> void: held_thing.queue_free(); held_thing = null

func choosing() -> bool: return steps.size()>0 and steps[0][0]<0. and steps[0].size()>2 and steps[0][2]!=null

func press(what: String) -> bool:
	if game.nagi.state=="cine" and steps.size():
		if what=="use": ask_e = true
		if what=="hit": chosen = 0
		if what=="sweep": chosen = 1
		return true
	return false

func here() -> Dictionary:
	if game.fighting or game.riding or game.nagi.state!="free": return {}
	var best := {}; var score := INF
	for s in spots:
		if s.has("if") and not s["if"].call(): continue
		var at: Vector3 = s.who.position if s.has("who") else s.at
		var d = at-game.nagi.position; var l := Vector2(d.x,d.z).length()
		if l<s.near and absf(d.y)<1. and l-(d.normalized().dot(game.nagi.ahead()))*.5<score: score = l-(d.normalized().dot(game.nagi.ahead()))*.5; best = s
	return best

func inside(p: Vector3) -> bool: return (p.z<-5.7 and p.z>-12.6 and ((p.x>5.5 and p.x<11.) or (p.x>-17. and p.x<-11.))) or (p.z>5.7 and p.z<12.6 and p.x>-12. and p.x<-6.5)

func tick(d: float) -> void:
	for id: String in people: people[id].step(d)
	open_doors(d)
	cat_life(d)

func open_doors(d: float) -> void:
	var n: Node3D = game.nagi
	for o in doors:
		var to: Vector3 = o.at-n.position; var off: float = (n.position.z-o.at.z)*o.n       # 안쪽이 +
		var near: bool = absf(to.x)<o.wide*.5+.45 and absf(off)<(2.3 if o.kind=="auto" else 1.05) and not game.riding
		var facing: bool = o.kind=="auto" or o.open>.3 or n.ahead().z*o.n*-signf(off)>.35
		var want := 1. if near and facing and not game.fighting else 0.
		if want>.5 and not o.was:
			o.was = true
			if o.kind=="slide": game.sound("slide",o.at,-3.); if off<0.: game.sound("bell",o.at,-9.)
			elif o.kind=="auto": game.sound("chime",o.at,-10.); people["점원"].nod = .9
			else: game.sound("creak",o.at,-5.)
			if off<0. and o.kind!="auto": game.over.tip("")
		if want<.5 and o.was and o.open<.05: o.was = false
		if want<.5 and o.open>.98: game.sound("slide" if o.kind!="push" else "creak",o.at,-9.,1.15)
		o.open = move_toward(o.open,want,d*(2.6 if o.kind!="auto" else 2.))
		var e: float = o.open*o.open*(3.-2.*o.open)
		if o.kind=="slide": o.leaf[1].position.x = 8.62-.82*e
		elif o.kind=="auto": o.leaf[0].position.x = -14.36-.62*e; o.leaf[1].position.x = -13.64+.62*e
		else: o.leaf[0].rotation.y = -1.75*e
		if o.kind=="slide": game.yard.gates[o.gate].rect = Rect2(7.35,-5.76,1.7 if e<.75 else .01,.16)
		game.yard.gates[o.gate].on = game.fighting or e<.7
		# 손을 대고 연다
		if o.kind!="auto" and n.state=="free":
			var k: float = clampf(1.-absf(o.open-.4)/.45,0.,1.) if want>.5 else 0.
			var knob: Vector3 = Vector3(8.98-.82*e,1.15,-5.6) if o.kind=="slide" else o.leaf[0].global_transform*Vector3(.84,-.1,-.08*signf(-off)*-1.)
			if near: n.puppet.reach.r = [knob,lerpf(n.puppet.reach.r[1],k,1.-exp(-d*16.))]
			elif to.length()<3.: n.puppet.reach.r[1] = move_toward(n.puppet.reach.r[1],0.,d*5.)
	# 천: 지나가는 머리와 어깨에 밀린다
	for i in strips.size():
		var s := strips[i]; var a: float = s.rotation.x
		var dz: float = n.position.z-s.position.z; var push := 0.
		if absf(n.position.x-s.position.x)<.42 and absf(dz)<.55: push = signf(-n.speed.z if absf(n.speed.z)>.2 else 0.)*(1.-absf(dz)/.55)*62.*(1.-absf(n.position.x-s.position.x)*1.2)
		strip_v[i] += (-a*34.-strip_v[i]*3.4+push+sin(game.clock*1.7+i)*.35)*d; s.rotation.x = clampf(a+strip_v[i]*d,-1.5,1.5)
	if n.state=="free" and absf(n.position.x-8.2)<.9 and absf(n.position.z+5.42)<.8: n.puppet.lean.x = lerpf(n.puppet.lean.x,.34,1.-exp(-d*12.))

func cat_life(d: float) -> void:
	var n: Node3D = game.nagi
	cat_love -= d
	var goal := cat_goal
	if goal==Vector3.INF and cat_love>0. and n.state=="free" and cat.position.distance_to(n.position)>1.6: goal = n.position-n.ahead()*.4+n.ahead().cross(Vector3.UP)*.8
	if game.fighting or (game.scooter.v>5. and cat.position.distance_to(game.scooter.position)<6.):
		goal = Vector3(-6.2,.44,-8.) ; cat_love = 0.
	if purr.playing and cat_love<=0. and n.state!="cine": purr.stop()
	if goal!=Vector3.INF:
		var to: Vector3 = goal-cat.position; to.y = 0.
		if to.length()>.12:
			cat.head_for("walk")
			if cat.now=="walk":
				var fast := 1.9 if game.fighting else (1.5 if to.length()>1.6 else 1.05)
				cat.rotation.y = lerp_angle(cat.rotation.y,atan2(-to.x,-to.z),1.-exp(-d*7.))
				cat.position += -cat.global_basis.z*cat.pace*fast*1.25*d; cat.player.speed_scale = fast*1.25
		else: cat_goal = Vector3.INF; cat.head_for("sit")
	elif cat.now=="walk": cat.head_for("sit"); cat.player.speed_scale = 1.
	cat.position.y = game.yard.ground(cat.position,cat.position.y+.5)
	cat.watch(n.puppet.spot("Head") if n.state!="cine" else n.puppet.spot("hand_r"),cat.position.distance_to(n.position)<4.,d)
