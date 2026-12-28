extends "res://pixel/move/Fighter.gd"
## 나기. 누르는 대로 이어지는 공격, 흘리기, 피하기, 젓가락 다리.
const CHAIN := ["straight","hook","round","twofeet"]
const Bout := preload("res://pixel/move/Bout.gd")
const CALM := ["tap"]
var calm := true               # 가드를 내리고 걸어가며 싸운다
var bout: RefCounted            # 주고받는 합(Bout.gd)
var rival: Node3D             # 밀어내고 다시 걸어가는 상대
var side_on := Vector3.RIGHT
var link := 0
var linger := 0.
var want := ""
var fresh := 0.
var parry := 0.
var counter := 0.
var safe := 0.
var dodge := Vector3.ZERO
var rising: Node3D
var visor: StandardMaterial3D
var buckle: StandardMaterial3D
var apron: Node3D
var cine := {}
var foot := 0.
var last_step := 0
var carry := Vector3.ZERO    # 스쿠터에서 뛰어내릴 때 남은 빠르기
var plain := false            # 변신 전(일상)
var gear: Array[Node3D] = []
var tint := {}

func _ready() -> void:
	good = true; hp = 1e9
	super()
	suit()

func lump(mesh: Mesh,at: Vector3,m: Material,bone: String,turn := Vector3.ZERO,by := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = at; n.rotation = turn; n.scale = by
	puppet.wear(bone,n); gear.append(n)
	return n

func suit() -> void:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = .48
	var white := Color("efe9dc"); var navy := Color("1c2545"); var black := Color("17171c")
	puppet.dress(func(p: Vector3) -> Color:
		var x := absf(p.x)
		if x>.72: return black
		if x>.52: return navy
		if p.y>1.5 and x<.2: return white
		if p.y>.93 and p.y<1.34 and x>.085 and x<.3: return navy
		if p.y<.47: return navy if p.y>.075 else white
		return white,m)
	var bowl := SurfaceTool.new(); bowl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := [[0.,.118],[.045,.12],[.05,.102],[.09,.092],[.135,.066],[.172,.028],[.198,-.012],[.206,-.022],[.196,-.024]]
	for i in 29:
		for q: Array in side:
			var a := TAU*i/28.
			bowl.set_uv(Vector2(i/28.,q[1])); bowl.add_vertex(Vector3(cos(a)*q[0],q[1],sin(a)*q[0]))
	for i in 28:
		for k in side.size()-1:
			var a := i*side.size()+k; var b := a+side.size()
			for v in [a,b,a+1,b,b+1,a+1]: bowl.add_index(v)
	bowl.generate_normals()
	var clay := StandardMaterial3D.new(); clay.albedo_color = Color("f4efe4"); clay.roughness = .22; clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	lump(bowl.commit(),Vector3(0,1.775,.0),clay,"Head",Vector3(-.06,0,0))
	var ring := TorusMesh.new(); ring.inner_radius = .188; ring.outer_radius = .2; ring.rings = 28; ring.ring_segments = 6
	var blue := flat(navy); lump(ring,Vector3(0,1.768,.0),blue,"Head",Vector3(-.06,0,0))
	var shell := SphereMesh.new(); shell.radius = .128; shell.height = .29
	lump(shell,Vector3(0,1.665,.018),flat(white),"Head")
	visor = flat(Color("e08a28")); visor.emission_enabled = true; visor.emission = Color("ff9a2e"); visor.emission_energy_multiplier = 1.3; visor.roughness = .12
	var pane := SphereMesh.new(); pane.radius = .124; pane.height = .15
	lump(pane,Vector3(0,1.692,.032),visor,"Head",Vector3.ZERO,Vector3(.97,1.,1.))
	var curl := SphereMesh.new(); curl.radius = .046; curl.height = .092; curl.radial_segments = 8; curl.rings = 5
	var hair := flat(Color("2c2220"))
	var dice := RandomNumberGenerator.new(); dice.seed = 5
	for i in 34:
		var a := lerpf(-1.75,1.75,dice.randf()); var y := dice.randf_range(1.575,1.755)
		lump(curl,Vector3(-sin(a)*.137,y,-cos(a)*.13+.0),hair,"Head",Vector3.ZERO,Vector3.ONE*dice.randf_range(.75,1.2))
	var belt := CylinderMesh.new(); belt.top_radius = .152; belt.bottom_radius = .158; belt.height = .055; belt.cap_top = false; belt.cap_bottom = false
	lump(belt,Vector3(0,1.02,-.0),flat(Color("c08a3a")),"pelvis",Vector3.ZERO,Vector3(1.12,1,.92))
	var disk := CylinderMesh.new(); disk.top_radius = .062; disk.bottom_radius = .068; disk.height = .035
	lump(disk,Vector3(0,1.02,.15),clay,"pelvis",Vector3(PI*.5,0,0))
	buckle = visor.duplicate()
	var eye := CylinderMesh.new(); eye.top_radius = .044; eye.bottom_radius = .044; eye.height = .04
	lump(eye,Vector3(0,1.02,.152),buckle,"pelvis",Vector3(PI*.5,0,0))
	broth()
	apron = preload("res://pixel/move/Apron.gd").new(); apron.body = self; game.add_child(apron)

static func flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .6
	return m

## 오른쪽 허리 육수통에서 오른다리 바깥을 타고 발꿈치까지 내려가는 길. 평소엔 남색, 마무리 때만 호박색으로 찬다.
var flow: Array[MeshInstance3D] = []
var full_flow: StandardMaterial3D
var dry: StandardMaterial3D
const ROAD := [[-.165,1.0,-.02],[-.198,.9,-.01],[-.196,.74,.0],[-.17,.56,.0],[-.158,.48,-.012],[-.16,.36,-.03],[-.142,.2,-.045],[-.128,.1,-.06],[-.118,.035,-.095]]
func broth() -> void:
	dry = flat(Color("1c2545")); full_flow = flat(Color("f07a14")); full_flow.emission_enabled = true; full_flow.emission = Color("ff6a08"); full_flow.emission_energy_multiplier = 1.7
	var tank := CylinderMesh.new(); tank.top_radius = .03; tank.bottom_radius = .033; tank.height = .11
	lump(tank,Vector3(-.178,1.05,-.03),visor,"pelvis")
	for i in 40:
		var x := i/39.*(ROAD.size()-1.001); var k := int(x)
		var a := Vector3(ROAD[k][0],ROAD[k][1],ROAD[k][2]); var b := Vector3(ROAD[k+1][0],ROAD[k+1][1],ROAD[k+1][2])
		var bit := BoxMesh.new(); bit.size = Vector3(.016,.034,.022)
		var at := a.lerp(b,x-k)
		var n := lump(bit,at,dry,"pelvis" if at.y>.93 else ("thigh_r" if at.y>.5 else ("calf_r" if at.y>.09 else "foot_r")))
		var up := (a-b).normalized(); n.basis = Basis(Vector3.UP.cross(up).normalized(),Vector3.UP.angle_to(up)) if up.dot(Vector3.UP)<.999 else Basis()
		flow.append(n)
func pour(x: float) -> void:
	for i in flow.size(): flow[i].material_override = full_flow if i<x*flow.size() else dry

## 기울인 쪽에서 가장 때리기 좋은 상대
func pick(reach := 4.2) -> Node3D:
	var way: Vector3 = game.stick()
	var best: Node3D = null; var score := INF
	for f: Node3D in game.foes:
		if f.beaten or f.state in ["lie","out"]: continue
		var d: Vector3 = f.position-position; d.y = 0.
		if d.length()>reach: continue
		var s := d.length()
		if way.length()>.2: s += (1.-way.normalized().dot(d.normalized()))*3.4
		else: s += (1.-ahead().dot(d.normalized()))*1.1
		if f==rival: s -= 3.
		if f.spent(): s += 4.
		if s<score: score = s; best = f
	return best

func ask(what: String) -> void:
	want = what; fresh = .28

func live(delta: float) -> void:
	if carry!=Vector3.ZERO: position += carry*delta; carry = carry.move_toward(Vector3.ZERO,delta*9.)
	fresh -= delta; linger -= delta; parry -= delta; counter -= delta; safe -= delta
	if fresh<0.: want = ""
	if visor: visor.emission_energy_multiplier = lerpf(visor.emission_energy_multiplier,1.3+(1.6 if counter>0. else 0.),1.-exp(-delta*10.))
	if state=="cine": cine.run.call(delta); return
	if state=="roll":
		t += delta
		speed.x = dodge.x*(6.4*maxf(0.,1.-t/.62)); speed.z = dodge.z*(6.4*maxf(0.,1.-t/.62))
		if t>.5: state = "free"
		if t>.3 and want in ["hit","rise","sweep"]: state = "free"
	if state=="air": return airborne(delta)
	var open: bool = state=="free" or (state=="act" and t>=move.free) or (state=="act" and want in ["dodge","sweep"] and good and t<.07) or (state=="act" and want=="dodge" and t>float(move.get("hits",[[0.]])[0][0] if move.get("hits",[]).size() else 0.)+.05)
	if want!="" and open and not game.riding: start()
	if state=="free": roam(delta)

func start() -> void:
	var what := want
	want = ""
	var way: Vector3 = game.stick()
	match what:
		"hit":
			target = pick()
			if rising and is_instance_valid(rising) and rising.state=="fly" and rising.position.distance_to(position)<4.5: return leap()
			var fast := Vector2(speed.x,speed.z).length()>4.6
			if calm and target and target.state in ["free","act"] and target.position.distance_to(position)<(3.4 if target.big else 2.8):
				var held: bool = counter>0. and not target.big
				var off := absf(angle_difference(yaw,atan2(target.position.x-position.x,target.position.z-position.z)))
				var many: int = game.foes.filter(func(f: Node3D) -> bool: return f!=target and not f.beaten and not f.big and f.position.distance_to(position)<9.).size()
				var act := "grip" if held else Bout.choose(target,off>1.9,many)
				return Bout.new().begin(game,target,act,Bout.said(act).get("start",0.))
			if counter>0. and target: aim(way); counter = 0.; return play("palm",.04)
			if fast: aim(way); link = 0; return play("twofeet",.05)
			if linger<=0.: link = 0
			if calm:
				aim(way); play(CALM[link],.05); link = (link+1)%CALM.size(); linger = 1.6; game.sound("whoosh",position,-8.,.85); return
			aim(way)
			play(CHAIN[link],.05)
			link = (link+1)%CHAIN.size(); linger = 1.
			game.sound("whoosh",position,-9.,1.+link*.06)
		"rise":
			if calm: return
			target = pick(); aim(way); link = 0; play("rise",.05); game.sound("whoosh",position,-7.,.85)
		"sweep":
			target = game.threat(); var yaw0 := yaw
			if target: yaw = atan2(target.position.x-position.x,target.position.z-position.z)
			if calm and target and absf(angle_difference(yaw0,yaw))>1.9 and target.position.distance_to(position)<2.7: yaw = yaw0; return Bout.new().begin(game,target,"heavy" if target.big else "blind",3.7 if target.big else 1.02)
			parry = .24; play("catch" if calm else "sweep",.03)
		"dodge":
			dodge = way.normalized() if way.length()>.2 else -ahead()
			state = "roll"; t = 0.; safe = .42
			if way.length()>.2: yaw = atan2(dodge.x,dodge.z)
			puppet.use("Roll",.06,2.1,true,.12); game.sound("cloth",position,-6.)
			game.fx.dust(position,4,1.,.4)
		"grab": 
			var f: Node3D = game.opened()
			if calm and game.last_one(): finisher(game.last_one())
			elif f and not calm: chopsticks(f)

func aim(way: Vector3) -> void:
	if target: yaw = atan2(target.position.x-position.x,target.position.z-position.z)
	elif way.length()>.2: yaw = atan2(way.x,way.z)

func roam(delta: float) -> void:
	var way: Vector3 = game.stick()
	var fast: bool = game.held("run")
	var top := 0. if way.length()<.15 else ((5.6 if fast else (3.6 if game.fighting and not calm else 1.12 if game.fighting else 1.45))*minf(1.,way.length()))
	var v := way.normalized()*top if way.length()>.15 else Vector3.ZERO
	var k := 1.-exp(-delta*(11. if top>0. else 14.))
	speed.x = lerpf(speed.x,v.x,k); speed.z = lerpf(speed.z,v.z,k)
	var s := Vector2(speed.x,speed.z).length()
	if top>0.:
		var was := yaw
		yaw = lerp_angle(yaw,atan2(way.x,way.z),1.-exp(-delta*(6. if calm and game.fighting else 11.)))
		puppet.lean = puppet.lean.lerp(Vector3(.015*maxf(0.,s-2.),0,clampf(angle_difference(was,yaw)/maxf(delta,.001)*-.035*s*.2,-.3,.3)),1.-exp(-delta*8.))
	else: puppet.lean = puppet.lean.lerp(Vector3.ZERO,1.-exp(-delta*8.))
	if s<.25:
		if game.fighting and not calm:
			var f := pick(9.)
			if f: face(f.position,delta,7.)
			if not puppet.keyed: puppet.hold(.18)
			puppet.pose = Moves.still(Moves.GUARD)
			var b := sin(game.clock*3.4)
			puppet.pose[1] += b*.014-.01; puppet.pose[13] += b*.014; puppet.pose[16] += b*.01
		else: puppet.use("Idle_Loop",.25)
	elif s<2.5: puppet.walk(s)
	elif s<4.6: puppet.use("Jog_Fwd_Loop",.18,s/3.7)
	else: puppet.use("Sprint_Loop",.18,s/6.2)
	steps(delta,s)

func steps(delta: float,s: float) -> void:
	if s<.4: return
	foot += delta*s/(puppet.pace if s<2.5 else (1.25 if s<4.6 else 1.75))
	if int(foot)!=last_step:
		last_step = int(foot)
		game.sound("step",position,-22.+minf(s,6.)*1.6+(9. if calm and game.fighting else 0.),game.dice.randf_range(.9,1.1))
		if s>4.: game.fx.dust(position-ahead()*.2,2,.5,.28)

## 띄운 상대를 따라 뛰어올라 두 번 때리고 내리찍는다
func leap() -> void:
	target = rising
	state = "air"; link = 0; t = 0.
	speed = Vector3.ZERO
	game.fx.dust(position,8,2.,.5); game.fx.ring(position+Vector3(0,.05,0),2.2,.3,Color(.9,.8,.7))
	game.sound("jump",position,-4.)
	blow("air1")

func blow(name: String) -> void:
	title = name; move = Moves.LIST[name]; t = 0.; fired = 0
	puppet.extra = Vector3.ZERO
	puppet.hold(.05)
	Moves.sample(Moves.baked(name),0.,puppet.pose)

func airborne(delta: float) -> void:
	t += delta
	Moves.sample(Moves.baked(title),t,puppet.pose)
	if link<3 and is_instance_valid(target) and target.state=="fly":
		# 상대 곁에 붙어 떠 있는다
		var side: Vector3 = position-target.position; side.y = 0.
		side = side.normalized() if side.length()>.05 else -ahead()
		var want_at: Vector3 = target.position+side*(.85 if title!="axe" else .7)+Vector3(0,.12 if title!="axe" else .75,0)
		position = position.lerp(want_at,1.-exp(-delta*26.))
		yaw = atan2(-side.x,-side.z)
		if game.odd(.03): game.fx.ghost(puppet)
		speed = Vector3(0,1.2,0)
	else:
		speed.y -= 20.*delta
		position += Vector3(0,speed.y*delta,0)
	var hits: Array = move.hits
	while fired<hits.size() and t>=hits[fired][0]:
		game.strike(self,hits[fired]); fired += 1
		if title=="axe": link = 3; speed = Vector3(0,-9.,0)
	if link<3 and t>=move.free:
		if want=="hit" or title=="air1":
			if want=="hit":
				want = ""; link += 1; blow(["air1","air2","axe"][link]); game.sound("whoosh",position,-8.,1.1)
			elif t>.5: link = 3
		elif t>.45: link = 3
	var y := floor_y()
	if link>=3 and position.y<=y+.02:
		position.y = y
		state = "free"; speed = Vector3.ZERO; rising = null
		land()

func land() -> void:
	play("land",.05)
	game.fx.dust(position,8,2.,.5); game.sound("thud",position,-9.,1.3)

func grounded(delta: float) -> void:
	if state!="air": super(delta)

func trail(delta: float) -> void:
	if state=="air":
		var h: float = move.hits[0][0]
		if t>h-.1 and t<h+.12: game.fx.streak("n"+move.trail,puppet.spot(move.trail),Color(1.,.62,.2),.13)
	else: super(delta)
	if state=="act" and title in ["twofeet","palm","rider"] and t>.1 and t<.36 and stop<=0. and game.odd(.028): game.fx.ghost(puppet)

func take(kind: String,way: Vector3,_pain: float,hold: float) -> void:
	hp = 1e9
	if game.riding: return
	super(kind,way,0.,hold)

const REACH := 1.03                     # 발등이 옆머리에 얹히는 거리
const KICK := 5.05-Bout.INSTEP
# ── 마무리 차기: 등을 보이고 서서 젓가락을 가른다. 육수가 다리로 내려가고, 달려드는 것을 보지 않고 찬다 ──
func finisher(f: Node3D) -> void:
	target = f; state = "cine"; f.state = "cine"
	for w: Node3D in [self,f]: w.stop = 0.; w.speed = Vector3.ZERO; w.knock = Vector3.ZERO; w.puppet.extra = Vector3.ZERO; w.puppet.lean = Vector3.ZERO
	var u := position-f.position; u.y = 0.; u = u.normalized() if u.length()>.1 else -ahead()
	# 벽에 닿지 않는 쪽으로 걸어 나온다
	var way := u
	for i in 12:
		way = u.rotated(Vector3.UP,(i+1)/2*.5*(1. if i%2==0 else -1.))
		var ok := true
		for k in range(1,9):
			var p: Vector3 = position+way*k*.7
			if game.yard.push(p,.5)[1]!=Vector3.ZERO: ok = false
		if ok: break
	var turn0 := yaw; var turn1 := atan2(way.x,way.z); var from := position
	var stand := position+way*2.7
	var foe0: Vector3 = f.position
	var side := way.cross(Vector3.UP)          # 나아가는 쪽의 오른쪽
	var c := {"t":0.,"done":{}}
	var once := func(name: String) -> bool:
		if c.done.has(name): return false
		c.done[name] = true; return true
	f.puppet.hold(.12); f.move = {}; f.face(position,1.)
	game.film_finish(self,f,stand,way,side)
	cine = {"run":func(delta: float) -> void:
		c.t += delta
		var x: float = c.t
		if x<2.:                              # 등을 돌리고 걸어 나온다. 뒤에서 상대가 일어선다
			var e := clampf(x/1.75,0.,1.)
			position = from.lerp(stand,e); position.y = floor_y()
			yaw = lerp_angle(turn0,turn1,smoothstep(0.,.35,x))
			if x<1.75: puppet.walk(1.54); steps(delta,1.54)
			else:
				if not puppet.keyed: puppet.hold(.25)
				puppet.pose = Moves.still(Moves.REST)
			var q := Moves.HURT.duplicate(true); var g := smoothstep(.7,1.9,x)
			q.hip = [0,lerpf(.52,.83,g),0]; q.rot = [lerpf(.6,.1,g),0,0]; q.spine = [lerpf(.6,.15,g),0,0]; q.head = [lerpf(.4,-.15,g),0,0]; q.lh = [.25,-.45,.25]; q.rh = [-.25,-.45,.25]
			f.puppet.pose = Moves.still(q)
		elif x<4.05:                          # 쿵, 쿵, 세 번째에 쏟아진다
			var p := Moves.REST.duplicate(true)
			var h := smoothstep(2.,2.18,x)*(1.-smoothstep(2.5,2.8,x))
			p.rh = [lerpf(-.25,-.02,h),lerpf(-.52,-.44,h),lerpf(.03,.27,h)]; p.lh = [lerpf(.25,.05,h),lerpf(-.52,-.44,h),lerpf(.03,.27,h)]
			if x>2.42: p.rh[0] -= .1*h; p.lh[0] += .1*h
			puppet.pose = Moves.still(p)
			if x>2.42 and once.call("snap"): game.sound("clack",heart(),3.,.9); game.fx.flash(puppet.spot("pelvis")+way*.2,.7); buckle.emission_energy_multiplier = 5.
			if x>2.7 and once.call("a"): game.sound("thud",heart(),0.,.7); game.shake(.16)
			if x>3.02 and once.call("b"): game.sound("thud",heart(),1.,.7); game.shake(.2)
			if x>3.34 and once.call("c"): game.sound("slam",heart(),-6.,.6); game.shake(.28); game.sound("pour",heart(),0.); game.over.punch(.4)
			var wet: float = .1*smoothstep(2.7,2.85,x)+.3*smoothstep(3.02,3.2,x)+.6*smoothstep(3.36,3.95,x)
			pour(wet)
			if x>2.7 and game.odd(.05): game.fx.burst(flow[clampi(int(wet*39),0,39)].global_position,side,2,1.6,Color(1.,.66,.22),.5,.02)
			if x>3.95 and once.call("heel"): game.fx.ring(position+Vector3(0,.04,0),1.8,.4); game.fx.dust(position,6,1.6,.4)
			f.position = foe0; f.face(position,delta,9.); f.puppet.pose = Moves.still(Moves.GUARD)
		elif x<5.02:                          # 달려든다. 나기는 그대로 서 있다
			if once.call("rush"): c.from = f.position; game.sound("cloth",f.position,0.,.7); f.plate.emission_energy_multiplier = 3.
			var e := clampf((x-4.05)/.95,0.,1.)
			var goal := position-way*REACH*maxf(1.,f.size*.9)
			f.position = c.from.lerp(goal,e*e*.5+e*.5); f.position.y = f.floor_y(); f.face(position,delta,20.)
			if x<4.72: f.puppet.use("Sprint_Loop",.12,1.05/f.size)
			else:
				if not f.puppet.keyed: f.puppet.hold(.08)
				lunge((x-4.72)/.3,f.puppet.pose)
			puppet.pose = Moves.still(Moves.REST)
			if x>KICK:
				yaw = turn1+Bout.kick(x-KICK,puppet.pose)
				if once.call("slow"): game.slowly(.4,.5); game.sound("whoosh",position,-3.,.5)
				if x>KICK+.34 and once.call("go"): game.slowly(1.,0.); game.fx.dust(position,8,1.4,.5); game.sound("whoosh",position,2.,.8)
				if x>KICK+.44: game.fx.streak("fin",puppet.spot("foot_r"),Color(1.,.62,.16),.24)
		else:
			var k := x-5.02
			if k<1.02: yaw = turn1+Bout.kick(x-KICK,puppet.pose)
			if k>.36 and once.call("plant"): game.sound("thud",position,-3.,1.2); game.fx.dust(position,8,1.8,.5); game.shake(.14)
			if k<.24: game.fx.streak("fin",puppet.spot("foot_r"),Color(1.,.62,.16),.24)
			if k>.03 and once.call("hit"):
				var at: Vector3 = f.puppet.spot("Head")
				f.puppet.hold(.03); game.over.impact(3.); game.freeze(.26); game.shake(.9); game.fx.flash(at,2.6); game.fx.ring(at,4.,.4,Color(1.,.7,.3),way); game.fx.burst(at,-way+side*.6,50,10.)
				game.sound("hit_big",at,5.,.75); game.sound("slam",at,0.,.8); game.slowly(.55,.22)
			if k>.03 and k<1.75:               # 맞은 채로 굳는다. 아무 소리도 없다
				f.puppet.pose = Moves.still(reel(k)); f.position -= way*delta*6.5*exp(-k*3.4)
				if k<.7 and game.odd(.06): game.fx.dust(f.position,2,.9,.4)
				f.plate.emission_energy_multiplier = smoothstep(.7,1.7,k)*6.; f.jolt = smoothstep(.8,1.7,k)*.7; f.puppet.position = Vector3(sin(x*71.),0,cos(x*53.))*.05*f.jolt
			if k>1.2: pour(1.-smoothstep(1.3,1.9,k)); buckle.emission_energy_multiplier = lerpf(5.,1.3,smoothstep(1.3,1.9,k))
			if k>1.75 and once.call("burst"):
				game.blown(f)
			if k>1.02:                         # 몸을 세우며 다시 등을 돌리고, 팔을 내린 채 걸어간다
				yaw = turn1+deg_to_rad(lerpf(218.,360.,smoothstep(1.02,2.1,k)))
				puppet.walk(1.1,.4); position += way*1.1*delta*smoothstep(1.7,2.2,k); position.y = floor_y(); steps(delta,1.1)
			if k>3.7: pour(0.); state = "free"; speed = way*1.1}

## 덩치가 몸을 던지듯 숙이며 주먹을 뻗는다(x 0~1). 그래서 머리가 발등 높이로 내려온다
func lunge(x: float,into: PackedFloat32Array) -> void:
	Moves.sample(Moves.baked("swing"),lerpf(.3,.56,x),into)
	var low := smoothstep(.2,1.,x)
	into[1] -= .13*low; into[3] += .36*low; into[6] += .28*low; into[9] -= .4*low

## 발등에 옆머리를 맞고 제 오른쪽으로 꺾인 채 굳는다
func reel(k: float) -> Dictionary:
	var q := Moves.HURT.duplicate(true); var g := smoothstep(.0,.14,k)
	q.head = [lerpf(-.45,-.1,g),-.3-.45*g,.2+.35*g]; q.rot = [lerpf(.42,-.05,g),-.25*g,.22*g]; q.spine = [lerpf(.38,-.1,g),-.15*g,.2*g]; q.hip = [-.1*g,lerpf(.7,.8,g),lerpf(.06,-.08,g)]; q.lh = [.42,-.2,.0]; q.rh = [-.42,-.3,.1]; q.lf = [.17,0,.2]; q.rf = [-.17,0,-.36]
	return q

# ── 젓가락 다리: 두 다리로 목을 집고, 나사처럼 돌아, 메다꽂는다 ──
func chopsticks(f: Node3D) -> void:
	target = f
	state = "cine"; f.state = "cine"
	stop = 0.; f.stop = 0.; f.speed = Vector3.ZERO; f.knock = Vector3.ZERO; speed = Vector3.ZERO; knock = Vector3.ZERO
	puppet.hold(.05); f.puppet.hold(.08); f.puppet.extra = Vector3.ZERO; puppet.extra = Vector3.ZERO
	var from := position
	var u := position-f.position; u.y = 0.
	u = u.normalized() if u.length()>.1 else ahead()*-1.
	var a0 := atan2(u.x,u.z)
	var k: float = f.size
	var base: Vector3 = f.position
	var neck: float = 1.5*k
	var c := {"t":0.,"done":{}}
	var once := func(name: String) -> bool:
		if c.done.has(name): return false
		c.done[name] = true
		return true
	game.film_grab(self,f,u)
	var grip := {"tip":[-1.5,0,0],"air":[1],"head":[.5,0,0],"spine":[.12,0,0],"lh":[.5,.16,-.02],"rh":[-.5,.16,-.02],"lf":[.42,-.66,.05],"rf":[-.42,-.66,-.05],"lk":[.6,0,1],"rk":[-.6,0,1],"lt":[-.5,0,0],"rt":[-.5,0,0],"fist":[.2],"hip":[0,1.,0]}
	var held := {"hip":[0,.86,0],"spine":[.1,0,0],"head":[0,0,.25],"lh":[.2,.02,.2],"rh":[-.2,.02,.2],"lf":[.22,0,.1],"rf":[-.22,0,-.12],"le":[1,-.3,0],"re":[-1,-.3,0],"fist":[.3]}
	cine = {"run":func(delta: float) -> void:
		c.t += delta
		var x: float = c.t
		var p := grip.duplicate(true); var q := held.duplicate(true)
		var ang := a0; var far := .74; var high := neck
		if x<.3:                                   # 뛰어올라 다리를 벌린다
			var e := Moves.bend("out",x/.3)
			position = from.lerp(base+u*far,e); position.y = lerpf(from.y,base.y,e)
			p.hip = [0,lerpf(.7,high,e)+sin(e*PI)*.12,0]
			p.tip = [lerpf(.3,-1.5,Moves.bend("io",x/.3)),0,0]
			var o := sin(minf(1.,x/.24)*PI*.5)
			p.lf = [lerpf(.1,.46,o),lerpf(-.4,-.68,o),lerpf(.3,0,o)]; p.rf = [-p.lf[0],p.lf[1],p.lf[2]]
			q = Moves.HURT.duplicate(true); q.head = [-.3,0,0]; q.hip = [0,.85,-.04]; q.lh = [.4,-.1,.3]; q.rh = [-.4,-.1,.3]
			if game.odd(.035): game.fx.ghost(puppet)
		else:
			if once.call("clamp"):
				game.freeze(.13); game.shake(.35); game.sound("clack",f.puppet.spot("Head"),2.); game.sound("hit",position,-6.,1.3)
				var at: Vector3 = f.puppet.spot("neck_01")
				game.fx.flash(at,1.5); game.fx.burst(at,Vector3.UP,26,5.); game.over.punch(.5)
			var shut := Moves.bend("snap",clampf((x-.28)/.06,0.,1.))
			var s := clampf((x-.38)/.86,0.,1.)
			var turn := pow(s,1.55)*TAU*2.25
			ang = a0+turn
			var fast := sin(s*PI)
			p.lf = [lerpf(.46,.085,shut),-.8,.03]; p.rf = [lerpf(-.46,-.085,shut),-.8,-.03]
			p.rot = [0,turn*1.35,0]                 # 나사처럼 제 몸도 돈다
			p.spine = [.1-.35*fast,0,0]
			p.lh = [lerpf(.5,.2,fast),lerpf(.16,.5,fast),-.02]; p.rh = [-p.lh[0],p.lh[1],-.02]
			high = neck-.12*s-.18*fast*s
			q.hip = [0,lerpf(.86,.72,s),0]; q.head = [.2,0,.4*sin(turn)]; q.spine = [.25*s,0,.2*sin(turn)]
			q.lh = [lerpf(.2,.62,s),lerpf(.02,-.05,s),.1]; q.rh = [-q.lh[0],q.lh[1],.1]
			var w := turn*2.
			q.lf = [.2,maxf(0.,sin(w))*.14,.1*cos(w)]; q.rf = [-.2,maxf(0.,-sin(w))*.14,-.1*cos(w)]
			var d := Vector3(sin(ang),0,cos(ang))
			if x<1.24:
				position = base+d*far; position.y = base.y
				p.hip = [0,high,0]
				f.yaw = ang; f.position = base+d*.06*s
				if game.odd(.03): game.fx.ghost(puppet,Color(1.,.6,.2),.24)
				game.fx.streak("spin",puppet.spot("Head"),Color(1.,.6,.2),.2)
				game.fx.streak("spin2",puppet.spot("hand_l"),Color(1.,.75,.4),.09)
				if game.odd(.045): game.fx.burst(puppet.spot("pelvis"),d+Vector3(0,.3,0),3,6.,Color(1.,.66,.22),.4)
				if game.odd(.09): game.fx.dust(base,3,2.6,.5); game.sound("whoosh",base,-10.+s*5.,.8+s*.6)
			else:                                   # 메다꽂는다
				if once.call("throw"): c.dir = d; c.ang = ang; game.sound("whoosh",base,2.,.7)
				d = c.dir
				var y := clampf((x-1.24)/.26,0.,1.)
				var e := Moves.bend("in",y)
				if x<1.5:
					# 상대: 머리부터 넘어간다
					f.yaw = c.ang
					f.position = base+d*1.7*e
					q = {"tip":[lerpf(.2,4.73,e),0,0],"air":[1],"hip":[0,lerpf(.8,.16,e)+sin(y*PI)*.75,0],"lf":[.2,-.72,.2],"rf":[-.25,-.6,.35],"lh":[.5,.3,.1],"rh":[-.5,.3,.1],"spine":[.3,0,0],"head":[.4,0,0]}
					# 나기: 다리로 끌어 내리며 뒤로 돈다
					position = base+d*lerpf(.74,3.3,Moves.bend("out",y)); position.y = base.y
					p.hip = [0,lerpf(high,.75,e)+sin(y*PI)*.35,0]
					p.tip = [lerpf(-1.5,-6.1,Moves.bend("io",y)),0,0]; p.rot = [0,0,0]
					p.lf = [.1,lerpf(-.8,-.45,y),lerpf(0,.3,y)]; p.rf = [-.1,p.lf[1],p.lf[2]]; p.spine = [.6*y,0,0]
				else:
					if once.call("slam"):
						f.state = "lie"; f.position = base+d*1.7; f.lying = 2.; f.puppet.hold(.04); f.puppet.pose = Moves.still(Moves.LIE)
						f.hp -= 90.; f.beaten = f.hp<=0.; if f.beaten: f.lying = 1e9
						f.yaw = c.ang
						game.slammed(f.position,self,f)
						puppet.hold(.08)
					var z := clampf((x-1.5)/.5,0.,1.)
					position = base+d*lerpf(3.3,4.5,Moves.bend("out",z))
					yaw = c.ang+PI
					p = {"tip":[0,0,0],"air":[0],"hip":[0,lerpf(.5,.56,z),-.05],"rot":[.55,-.3,0],"spine":[.5,0,0],"head":[-.85,.2,0],"lf":[.3,0,.28],"rf":[-.42,0,-.4],"rt":[.75,-.5,0],"lt":[0,.4,0],"lh":[.14,-.62,.42],"rh":[-.62,.12,-.25],"fist":[.15],"lk":[.4,0,1],"rk":[-.9,0,.7]}
					if z<1. and game.odd(.03): game.fx.dust(position,2,.8,.35)
					if x>2.35:
						state = "free"; puppet.hold(.35); puppet.pose = Moves.still(Moves.GUARD); position.y = floor_y(); return
		if x<1.5: yaw = (c.ang if c.has("ang") else ang)+PI
		puppet.pose = Moves.still(p)
		if f.state=="cine": f.puppet.pose = Moves.still(q)}

## 1인칭으로 볼 때 머리에 쓴 것을 감춘다
func show_head(on: bool) -> void:
	for g in gear:
		if g.get_parent().get_parent().bone_name=="Head": g.visible = on
