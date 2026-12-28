extends Node3D
## 움직임 시험장. 이야기와 생김새가 정해지기 전에 싸움·주행·일상의 손맛과 연출만 본다.
##   godot --path game res://pixel/move/Play.tscn
## 영상: tools/pixel/move.py film 이름. 키를 대신 눌러 주는 Pilot.gd 가 같은 놀이를 한다.
const KEYS := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"run":[KEY_SHIFT],"hit":[KEY_J],"sweep":[KEY_K],"rise":[KEY_I],"dodge":[KEY_SPACE],"use":[KEY_E],"view":[KEY_V],"fight":[KEY_F],"help":[KEY_H]}
const PAD := {"hit":JOY_BUTTON_X,"sweep":JOY_BUTTON_LEFT_SHOULDER,"rise":JOY_BUTTON_Y,"dodge":JOY_BUTTON_A,"use":JOY_BUTTON_B,"view":JOY_BUTTON_RIGHT_STICK,"run":JOY_BUTTON_RIGHT_SHOULDER,"fight":JOY_BUTTON_DPAD_UP}
const Foe := preload("res://pixel/move/Foe.gd")
var yard: Node3D
var fx: Node3D
var cam: Camera3D
var over: CanvasLayer
var ears: Node
var nagi: Node3D
var foes: Array[Node3D] = []
var turn: Node3D
var next_turn := 1.
var fighting := false
var riding := false
var clock := 0.
var plain := false           # 불꽃과 흔들림 없이(원본과 견줄 때)
var staged := false          # 놀이 대본이 자리를 정한 장면
var slow := 1.              # 느린 순간
var slow_for := 0.
var frozen := 0.
var dice := RandomNumberGenerator.new()
var beat := {}
var was := {}
var calm_cam := 0.
var pilot: Node
var veiled := true
var life: Node3D             # 일상
var scooter: Node3D
var loose: Node3D            # 부딪히면 날아가는 상자들
var first := false           # 1인칭
var span := Vector2.ZERO       # 영상을 나눠 찍을 때 이 사이만 그린다

func _ready() -> void:
	dice.seed = 11
	yard = preload("res://pixel/move/Yard.gd").new(); add_child(yard)
	fx = preload("res://pixel/move/Fx.gd").new(); add_child(fx)
	over = preload("res://pixel/move/Over.gd").new(); add_child(over)
	ears = preload("res://pixel/move/Ears.gd").new(); add_child(ears)
	cam = preload("res://pixel/move/Cam.gd").new(); cam.game = self; cam.near = .06; cam.set("far",700.); cam.fov = 60.; add_child(cam); cam.make_current()
	nagi = preload("res://pixel/move/Nagi.gd").new(); nagi.game = self; nagi.position = Vector3(0,0,6); nagi.yaw = PI; add_child(nagi)
	scooter = preload("res://pixel/move/Scooter.gd").new(); scooter.game = self; scooter.position = Vector3(4.2,0,3.2); scooter.yaw = -PI*.5; add_child(scooter)
	loose = preload("res://pixel/move/Loose.gd").new(); loose.game = self; add_child(loose)
	life = preload("res://pixel/move/Life.gd").new(); life.game = self; add_child(life)
	cam.yaw = 0.; cam.focus = nagi.position+Vector3(0,1.4,0)
	help(true)
	var args := OS.get_cmdline_user_args()
	if "--span" in args:
		var v: PackedFloat64Array = args[args.find("--span")+1].split_floats(",")
		span = Vector2(v[0],v[1])
	if "--poses" in args:
		poses.call_deferred(args[args.find("--poses")+1])
		return
	if "--kick" in args:
		kick_view.call_deferred()
		return
	if "--walk" in args:
		walk_view.call_deferred(args[args.find("--walk")+1])
		return
	if "--play" in args:
		pilot = preload("res://pixel/move/Pilot.gd").new(); pilot.game = self; add_child(pilot); pilot.begin(args[args.find("--play")+1])
	else: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## 한 동작을 때마다 세워 놓고 옆에서 본다(자세 고칠 때). move.py poses 이름:때,때,…
func poses(said: String) -> void:
	set_process(false); help(false)
	var name := said.split(":")[0]; var times := said.split(":")[1].split_floats(",")
	var from := 0. if said.split(":").size()<3 else float(said.split(":")[2])
	nagi.visible = false; nagi.apron.visible = false; life.visible = false
	for i in times.size():
		var n: Node3D = Foe.new() if name in ["swing","boot","smash","face_l","face_r","gut","reel","rise_up"] else preload("res://pixel/move/Nagi.gd").new()
		n.game = self; add_child(n); n.position = Vector3((i-(times.size()-1)*.5)*1.75,0,2.); n.yaw = PI*.5+from; n.rotation.y = n.yaw
		n.puppet.hold(0.); nagi.Moves.sample(nagi.Moves.baked(name),times[i],n.puppet.pose); n.puppet.fade = 0.; n.puppet.tick(0.)
		if n.get("apron"):
			for k in 40: n.apron.tick(.016)
	cam.position = Vector3(0,1.2,2.+times.size()*1.02+1.5); cam.fov = 48.; cam.basis = Basis()
	yard.get_children().filter(func(c: Node) -> bool: return c is DirectionalLight3D)[0].rotation_degrees = Vector3(-35,30,0)
	await get_tree().create_timer(.2).timeout
	get_tree().quit()

## 마무리 차기만 옆, 위, 뒤에서 느리게 본다. move.py kick 나올파일.mp4
func kick_view() -> void:
	set_process(false); help(false); over.visible = false; nagi.visible = false; nagi.apron.visible = false; life.visible = false
	var n: Node3D = preload("res://pixel/move/Nagi.gd").new(); var f: Node3D = Foe.new(); f.big = true
	for w: Node3D in [n,f]: w.game = self; add_child(w); w.set_process(false); w.puppet.hold(0.)
	var here := Vector3(0,0,2); var gap: float = nagi.REACH*maxf(1.,f.size*.9)
	var sheet := Label.new(); sheet.add_theme_font_override("font",over.keys.get_theme_font("font")); sheet.add_theme_font_size_override("font_size",26); sheet.position = Vector2(24,18)
	sheet.add_theme_color_override("font_outline_color",Color(.1,.08,.12)); sheet.add_theme_constant_override("outline_size",8)
	var top := CanvasLayer.new(); add_child(top); top.add_child(sheet)
	yard.get_children().filter(func(c: Node) -> bool: return c is DirectionalLight3D)[0].rotation_degrees = Vector3(-48,-60,0)
	# 이름, 눈 자리, 보는 곳, 화각, 빠르기, 맞는 순간에 멈추는 시간
	var mid := here+Vector3(0,1.05,-gap*.5)
	for v: Array in [["옆에서, 느리게",mid+Vector3(-3.9,.15,.2),mid,42.,.2,1.],["위에서, 느리게",mid+Vector3(-.02,4.6,.01),mid,42.,.2,1.],["상대 맞은편에서, 느리게",mid+Vector3(1.5,1.,3.4),mid,42.,.2,1.],["닿는 자리",here+Vector3(.5,2.5,2.4),here+Vector3(.08,1.6,-gap+.3),17.,.07,1.4],["옆에서, 실제 빠르기",mid+Vector3(-3.9,.15,.2),mid,42.,1.,.2],["옆에서, 실제 빠르기",mid+Vector3(-3.9,.15,.2),mid,42.,1.,.2]]:
		sheet.text = v[0]; cam.fov = v[3]; cam.look_at_from_position(v[1],v[2],Vector3.UP if absf(v[1].y-v[2].y)<3. else Vector3.FORWARD)
		var x := -.12 if v[4]>.1 else .42
		var hold: float = v[5]; var end := 1.15 if v[4]>.1 else .66
		n.position = here; f.position = here-Vector3(0,0,gap)
		for i in 60: kick_at(n,f,x,0.016)
		while x<end:
			await get_tree().process_frame
			var d := 1./30.
			if x>=nagi.Bout.INSTEP+.012 and hold>0.: hold -= d; kick_at(n,f,x,.0); continue
			x += d*v[4]; kick_at(n,f,x,d*v[4])
		for i in 8: await get_tree().process_frame
	get_tree().quit()

## 걸음만 앞이나 옆에서 본다. 옆에서는 왼쪽이 옛 걸음, 오른쪽이 지금 걸음. move.py walk:front, walk:side
func walk_view(from: String) -> void:
	set_process(false); help(false); over.visible = false; nagi.visible = false; nagi.apron.visible = false; life.visible = false
	var them := []
	for i in (1 if from=="front" else 2):
		var n: Node3D = preload("res://pixel/move/Nagi.gd").new(); n.game = self; add_child(n); n.set_process(false); n.yaw = 0.; n.rotation.y = 0.; them.append(n); n.position = Vector3(0,0,-9.+i*1.7)
	yard.get_children().filter(func(c: Node) -> bool: return c is DirectionalLight3D)[0].rotation_degrees = Vector3(-48,-60,0)
	var v := 1.12 if from=="side" else .662      # 앞에서는 견줄 장면에 맞춰 한 걸음을 1초로
	for k in 200:
		await get_tree().process_frame
		for i in them.size():
			var n: Node3D = them[i]
			if i==0 and them.size()==2: n.puppet.use("Walk_Loop",0.,v/1.42)
			else: n.puppet.walk(1.12,0.); n.puppet.rate *= v/1.12
			if k==0 and from=="front": n.puppet.at = .5
			n.position.z += v/30.; n.puppet.tick(1./30.); n.apron.tick(1./30.)
		var p: Vector3 = them[0].position
		if from=="front": cam.fov = 17.; cam.look_at_from_position(p+Vector3(-.6,1.15,8.),p+Vector3(0,.93,0))
		else: cam.fov = 30.; cam.look_at_from_position(p+Vector3(-5.6,1.2,.85),p+Vector3(0,.93,.85))
	get_tree().quit()

func kick_at(n: Node3D,f: Node3D,x: float,d: float) -> void:
	n.yaw = nagi.Bout.kick(maxf(x,0.),n.puppet.pose); n.rotation.y = n.yaw; f.rotation.y = 0.
	var k: float = x-nagi.Bout.INSTEP
	if k<.012: nagi.lunge(clampf((k+.3)/.3,0.,1.),f.puppet.pose)
	else: f.puppet.pose = nagi.Moves.still(nagi.reel(k))
	for w: Node3D in [n,f]: w.puppet.fade = 0.; w.puppet.tick(0.)
	n.pour(1.); if d>0.: n.apron.tick(d)

func help(on: bool) -> void:
	over.keys.text = "WASD 걷기 · Shift 달리기 · 마우스 둘러보기 · E 말 걸기, 앉기, 타기\nF 상대 부르기 · J·왼쪽 단추 때리기(등 뒤, 여럿, 덩치에 따라 합이 달라짐) · K·오른쪽 단추 잡아 치우기\n걸어가는 동안에는 저절로 비켜 감 · 혼자 남은 상대가 비틀거리면 E 마무리 차기\nSpace 구르기, 스쿠터에서는 미끄러뜨리기 · V 시점 · H 안내 접기" if on else ""

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		cam.yaw -= e.relative.x*.0032; cam.pitch = clampf(cam.pitch-e.relative.y*.0026,-1.1,.5); calm_cam = 1.2
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not pilot: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index==MOUSE_BUTTON_LEFT: act("hit")
		elif e.button_index==MOUSE_BUTTON_RIGHT: act("sweep")
	if e is InputEventKey and e.pressed and e.physical_keycode==KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func held(name: String) -> bool:
	for k: int in KEYS[name]:
		if Input.is_physical_key_pressed(k): return true
	return PAD.has(name) and Input.is_joy_button_pressed(0,PAD[name])

func raw() -> Vector2:
	var v := Vector2(float(held("right"))-float(held("left")),float(held("down"))-float(held("up")))
	var j := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	return (v if v.length()>.1 else (j if j.length()>.2 else Vector2.ZERO)).limit_length(1.)

## 화면에서 민 쪽을 세계의 방향으로
func stick() -> Vector3:
	var v := raw()
	return Vector3(v.x,0,v.y).rotated(Vector3.UP,cam.yaw)

func act(what: String) -> void:
	if life.press(what): return
	if what=="help": help(over.keys.text==""); return
	if what=="fight": return call_foes()
	if what=="use" and (opened() or (nagi.calm and last_one())) and not riding: nagi.ask("grab"); return
	if what=="view": first = not first; return
	if riding or scooter.state in ["mount","leave"]: scooter.act(what); return
	if what=="use" and nagi.state=="free" and scooter.near(nagi.position): scooter.mount(nagi); return
	if what=="use" and nagi.state=="free":
		var s: Dictionary = life.here()
		if s.size(): s.run.call(); return
	if what in ["hit","sweep","rise","dodge"] and not riding: nagi.ask(what)

func _process(delta: float) -> void:
	delta = minf(delta,.05)
	clock += delta
	if pilot: pilot.tick(delta)
	if span.y>0.:
		get_viewport().disable_3d = clock<span.x-.1
		if clock>span.y+.15: get_tree().quit(); return
	for k: String in KEYS:
		var on := held(k)
		if on and not was.get(k,false): act(k)
		was[k] = on
	var look := Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if look.length()>.18: cam.yaw -= look.x*delta*2.8; cam.pitch = clampf(cam.pitch-look.y*delta*1.8,-1.1,.5); calm_cam = 1.2
	slow_for -= delta
	if slow_for<=0.: slow = move_toward(slow,1.,delta*6.)
	frozen = maxf(0.,frozen-delta)
	var d := 0. if frozen>0. else delta*slow
	for k: String in beat: beat[k] -= d
	over.calm_to = 1. if slow<.6 and slow_for>0. and cam.shots.is_empty() else (.55 if nagi.bout and nagi.bout.hushed() else 0.)      # 마무리에서는 호박색이 바래지 않게
	order(d)
	if nagi.state!="ride": nagi.step(d)
	scooter.tick(d)
	loose.tick(d)
	life.tick(d)
	nagi.show_head(not (first and riding))
	var hush: bool = nagi.bout and nagi.bout.hushed()      # 멈춘 시간: 맞붙은 둘만 움직인다
	for f in foes: if f.state!="out": f.step(d if not hush or f.state=="cine" or f==nagi.bout.f else d*.03)
	apart()
	nagi.apron.tick(d)
	fx.tick(d,delta,cam.position)
	if cam.shots.is_empty()!=veiled: veiled = cam.shots.is_empty(); Foe.veil(veiled)
	cam.tick(d,delta)
	for f in foes: f.puppet.visible = f.state=="cine" or cam.shots.is_empty() or cam.position.distance_to(f.position+Vector3(0,1.,0))>2.3
	over.tick(delta)
	near_tip()
	if fighting:
		over.tip("E  마무리 차기" if nagi.calm and last_one() else ("E  두 다리로 집기" if opened() and not nagi.rival and not nagi.calm else ""))
		if foes.all(func(f: Node3D) -> bool: return f.beaten and f.state in ["lie","out"]): fighting = false; over.tip(""); yard.shut(false)

func near_tip() -> void:
	if fighting: return
	if nagi.state!="free" or riding: return
	var s: Dictionary = life.here()
	over.tip("E  타기" if scooter.near(nagi.position) else ("E  "+s.label if s.size() else ""))

## 한 프레임에 여러 번 부르지 않게 박자를 센다
func odd(every: float) -> bool:
	var key := str(every)
	if beat.get(key,0.)>0.: return false
	beat[key] = every
	return true

func sound(name: String,at := Vector3.INF,db := 0.,pitch := 1.) -> void: ears.play(name,at,db,pitch)
func freeze(x: float) -> void: frozen = maxf(frozen,x)
func shake(x: float) -> void: cam.trauma = minf(1.,maxf(cam.trauma,x)+x*.2)
func slowly(rate: float,life_: float) -> void: slow = rate; slow_for = life_

func call_foes(many := 5,chief := true) -> void:
	for f in foes: if f.state=="out" or f.beaten: f.queue_free()
	foes = foes.filter(func(f: Node3D) -> bool: return not f.beaten)
	if foes.size()>3: return
	for i in many:
		var f: Node3D = Foe.new(); f.game = self; f.big = chief and i==many-1
		var a: float = nagi.yaw+lerpf(-1.2,1.2,i/maxf(1.,many-1.))
		var r := 5.5+(i%2)*1.4
		if riding: a = scooter.way+(i%2-.5)*.09*(0. if chief and i==many-1 else 1.); r = 13.+i*5.      # 달리는 길 앞에 늘어선다
		f.position = nagi.position+Vector3(sin(a),0,cos(a))*r
		f.position.y = yard.ground(f.position,nagi.position.y+1.)
		f.yaw = a+PI; f.wait = 1.+i*.8
		add_child(f); foes.append(f)
		fx.dust(f.position,10,1.6,.7,Color("5b566e"),1.2)
	yard.shut(true)
	fighting = true; next_turn = 1.3

## 한 번에 한 명씩 덤비게 차례를 준다
func order(d: float) -> void:
	if not fighting: return
	next_turn -= d
	if nagi.rival and not (is_instance_valid(nagi.rival) and not nagi.rival.beaten): nagi.rival = null
	if nagi.rival: next_turn = maxf(next_turn,.7)
	if turn and (not is_instance_valid(turn) or turn.beaten or turn.state in ["lie","fly","cine","out"]): turn = null
	if turn or next_turn>0. or nagi.state=="cine": return
	var best: Node3D = null
	for f in foes:
		if f.state=="free" and not f.beaten and f.wait<=0. and (not best or f.wait<best.wait): best = f
	if best: turn = best; next_turn = dice.randf_range(1.1,2.)

func apart() -> void:
	var all: Array[Node3D] = [nagi]
	all.append_array(foes)
	for id: String in life.people: all.append(life.people[id])
	for i in all.size():
		for j in range(i+1,all.size()):
			var a := all[i]; var b := all[j]
			if a.state in ["cine","lie","fly","out","air"] or b.state in ["cine","lie","fly","out","air"]: continue
			var d := b.position-a.position; d.y = 0.
			var need: float = (a.wide*a.size+b.wide*b.size)*.95
			if d.length()<need and d.length()>.001:
				var k := d.normalized()*(need-d.length())
				if i==0:
					if j>foes.size(): a.position -= k      # 동네 사람은 밀지 않고 내가 비켜 간다
					else: b.position += k*.8; a.position -= k*.2
				else: b.position += k*.5; a.position -= k*.5

func threat() -> Node3D:
	var best: Node3D = null; var far := 5.
	for f in foes:
		var d: float = f.position.distance_to(nagi.position)
		if f.state=="act" and f.move.has("warn") and d<far: best = f; far = d
	return best if best else nagi.pick()

## 혼자 남아 지친 상대. 마무리 차기로 끝낼 수 있다.
func last_one() -> Node3D:
	if nagi.state in ["cine","air"]: return null
	var left := foes.filter(func(f: Node3D) -> bool: return not f.beaten)
	if left.size()!=1: return null
	var f: Node3D = left[0]
	return f if f.state in ["free","act"] and f.hp<=f.full*.55 and f.position.distance_to(nagi.position)<5. else null

func opened() -> Node3D:
	if nagi.state in ["cine","air"]: return null
	for f in foes: if f.open>0. and not f.beaten and f.state!="fly" and f.state!="lie" and f.position.distance_to(nagi.position)<4.2: return f
	return null

func warn(f: Node3D) -> void:
	var at: Vector3 = f.puppet.spot(f.move.trail)
	fx.flash(at,.9,Color(1.,.95,.85)); sound("glint",at,-10.)

## 때린 순간. h = [때, 거리, 옆 각도, 모양, 아픔, 멈칫, 흔들림, 높이]
func strike(who: Node3D,h: Array) -> void:
	if who!=nagi:
		var d := nagi.position-who.position
		if absf(d.y)>1.2 or Vector2(d.x,d.z).length()>h[1]*maxf(1.,who.size*.95) or absf(angle_difference(who.yaw,atan2(d.x,d.z)))>h[2]:
			if who.big: ground_hit(who.position+who.ahead()*1.1,1.)
			return
		if nagi.parry>0.:
			parried(who); return
		if nagi.calm and not who.big and nagi.state=="free" and stick().length()>.2:      # 걷던 채로 상체만 비켜 지나 보낸다
			nagi.play("slip",.05); nagi.safe = .3; who.position += who.ahead()*.5; who.open = 1.2; who.stop = .12; slowly(.35,.3)
			sound("whoosh",nagi.position,-3.,.6); return
		if nagi.safe>0. or nagi.state in ["cine","air"]:
			if nagi.safe>.12: slowly(.3,.35); sound("whoosh",nagi.position,-2.,.6); fx.ghost(nagi.puppet,Color(.6,.75,1.),.5)
			return
		var way := Vector3(d.x,0,d.z).normalized()
		nagi.take("hurt" if not who.big else "blow",way,0.,h[5])
		who.stop = h[5]
		fx.flash(nagi.heart(),.9,Color(.9,.9,1.)); shake(h[6]); sound("hit",nagi.position,-2.,.85)
		return
	var hit := false
	for f in foes:
		if f.beaten and f.state!="fly" or f.state in ["out","cine"] or f.state=="lie" and h[3]!="slam": continue
		var d: Vector3 = f.position-nagi.position
		var flat := Vector2(d.x,d.z).length()
		var near: bool = f==nagi.target
		if flat>h[1]*maxf(1.,f.size*.9) or absf(d.y)>1.9 or (flat>.5 and absf(angle_difference(nagi.yaw,atan2(d.x,d.z)))>h[2]): continue
		if (h[3] in ["juggle","slam"] or nagi.move.get("only",false)) and not near: continue
		var way = Vector3(d.x,0,d.z).normalized() if flat>.1 else nagi.ahead()
		if h[3]=="blow" and not nagi.move.get("only",false): way = nagi.ahead()
		var last: bool = f.hp<=h[4]
		var hold: float = h[5]*(1.35 if last else 1.)
		f.take(h[3],way,h[4],hold)
		nagi.stop = maxf(nagi.stop,hold)
		if h[3]=="launch" and f.state=="fly": nagi.rising = f
		var at: Vector3 = f.position+Vector3(0,h[7]*f.size,0)-way*.22
		if h[3] in ["juggle","slam"]: at = f.heart()
		var heavy: bool = h[3] in ["blow","slam","launch","spin_l"]
		fx.flash(at,1.9 if heavy else 1.05)
		fx.burst(at,way+Vector3(0,.35,0),30 if heavy else 12,9. if heavy else 6.)
		if heavy: fx.ring(at,2.6 if not nagi.calm else 1.5,.3,Color(1.,.72,.35),way); over.punch(0. if nagi.calm else (1. if h[3]!="spin_l" else .6)); cam.kick = -7.
		shake(h[6])
		sound("hit_big" if heavy else "hit",at,0. if heavy else -3.,dice.randf_range(.94,1.08))
		if h[3]=="blow": over.impact(2.)
		hit = true
	if hit and nagi.calm and h[3]=="blow": slowly(.3,.22)
	if hit and h[3]=="blow" and foes.all(func(f: Node3D) -> bool: return f.beaten): slowly(.18,.7)

func parried(who: Node3D) -> void:
	who.play("reel",.04); who.stop = .1; who.open = 2.2; who.plate.emission_energy_multiplier = 1.5
	who.position += who.ahead()*.25
	nagi.stop = .1; nagi.counter = 1.1; nagi.safe = .5
	turn = null; next_turn = 2.4
	var at: Vector3 = nagi.puppet.spot("hand_l")
	fx.flash(at,1.6,Color(1.,.9,.7)); fx.ring(at,1.9,.4,Color(1.,.85,.6),(cam.position-at).normalized()); fx.burst(at,Vector3.UP+who.ahead(),22,6.)
	shake(.3); slowly(.22,.42); sound("parry",at,0.); cam.kick = -10.

func ground_hit(at: Vector3,k: float) -> void:
	at.y = yard.ground(at,at.y+.5)
	fx.ring(at+Vector3(0,.06,0),4.*k,.4,Color(.95,.85,.72)); fx.dust(at,int(14*k),3.4*k,.8); fx.crack(at,2.4*k)
	shake(.6*k); sound("slam",at,-3.,1.1)

func landed(f: Node3D,hard: float) -> void:
	if hard>12.: 
		ground_hit(f.position,1.3); over.punch(.7); freeze(.05)
	else: fx.dust(f.position,6,1.8,.5); shake(.16); sound("thud",f.position,-4.)
	# 떨어진 데 있던 상대도 휘청
	for o in foes:
		if o!=f and hard>12. and not o.beaten and o.state in ["free","act"] and o.position.distance_to(f.position)<2.6: o.take("gut",(o.position-f.position).normalized(),4.,.05)

func crashed(f: Node3D,n: Vector3,v: float) -> void:
	var at: Vector3 = f.position+Vector3(0,.9,0)-n*.3
	if yard.solid(f.position-n*.6): fx.crack(at,2.2,n); fx.burst(at,n,16,6.,Color("a89a8c"),.8,.06)      # 보이지 않는 경계나 바다 쪽에는 금이 가지 않는다
	fx.dust(at,14,2.4,.7)
	shake(.5); sound("slam",at,-1.,1.25)

func slammed(at: Vector3,_n: Node3D,f: Node3D) -> void:
	over.impact(2.); freeze(.16); over.punch(1.); shake(1.); cam.kick = -12.
	fx.crack(at,5.); fx.ring(at+Vector3(0,.08,0),8.,.5); fx.ring(at+Vector3(0,.3,0),5.,.35,Color(1.,.9,.7)); fx.dust(at,40,6.,1.1); fx.burst(at,Vector3.UP,70,10.,Color("b3a494"),.7,.08); fx.burst(at,Vector3.UP,40,9.)
	sound("slam",at,5.,.8); sound("hit_big",at,2.,.8)
	slowly(.3,.35)
	for o in foes:
		if o!=f and not o.beaten and o.state!="lie":
			var d := o.position-at; d.y = 0.
			if d.length()<5.5: o.take("blow" if d.length()<3.4 else "gut",d.normalized(),20.,.02); o.weight = o.weight

func film_grab(n: Node3D,f: Node3D,u: Vector3) -> void:
	over.band_to = 1.
	var base: Vector3 = f.position
	var side := u.cross(Vector3.UP).normalized()
	if side.dot(cam.position-base)<0.: side = -side
	cam.shots.clear()
	# 옆에서 낮게: 뛰어들어 집는다 → 바로 앞: 딱 → 돌아가는 나사 → 땅바닥에서 메다꽂기
	cam.shot(.27,func(x: float) -> Array: return [base+side*3.1+u*(1.5-x*.4)+Vector3(0,.55,0),base+u*.7*(1.-x*.5)+Vector3(0,1.25+x*.15,0),48.,.06])
	cam.shot(.16,func(_x: float) -> Array: return [base+side*1.25+u*.55+Vector3(0,1.75,0),f.puppet.spot("neck_01")+u*.12,46.,-.18])
	cam.shot(.82,func(x: float) -> Array:
		var a := x*1.1
		return [base+(side*cos(a)+u*sin(a))*(3.4-x*.5)+Vector3(0,.4+x*.9,0),base+Vector3(0,1.35-x*.15,0),56.+x*8.,.05+x*.14])
	cam.shot(.62,func(x: float) -> Array:
		var d := Vector3(sin(n.yaw),0,cos(n.yaw))*-1.
		var s := d.cross(Vector3.UP)
		return [base+d*2.6+s*(4.3-x*.3)+Vector3(0,.35,0),base+d*(1.4+x*.6)+Vector3(0,.75-x*.2,0),52.,-.05])
	get_tree().create_timer(2.6).timeout.connect(func() -> void: over.band_to = 0.)

## 마무리에 맞은 상대가 터진다
func blown(f: Node3D) -> void:
	var at: Vector3 = f.heart()
	f.beaten = true; f.state = "out"; f.visible = false; f.hp = 0.
	over.impact(2.); shake(.9); fx.flash(at,5.); fx.ring(at,9.,.6,Color(1.,.68,.3),(cam.position-at).normalized()); fx.ring(f.position+Vector3(0,.08,0),9.,.6)
	fx.burst(at,Vector3.UP,90,12.); fx.burst(at,Vector3.UP,50,8.,Color("4a4660"),1.,.08); fx.dust(at,50,6.,1.3,Color("d8a066"),1.6); fx.crack(f.position,3.5)
	sound("slam",at,6.,.65); sound("hit_big",at,3.,.6)

func film_finish(n: Node3D,f: Node3D,stand: Vector3,way: Vector3,side: Vector3) -> void:
	over.band_to = 1.; cam.shots.clear()
	# 앞에서 물러나며: 걸어 나오는 나기와 뒤에서 일어서는 상대
	cam.shot(2.,func(x: float) -> Array: return [stand+way*(2.5-x*.25)-side*.75+Vector3(0,1.12,0),n.position*.75+f.position*.25+Vector3(0,1.3,0),40.,.03])
	# 허리: 젓가락을 가른다
	cam.shot(.95,func(x: float) -> Array: return [stand+way*(1.15-x*.1)+side*.5+Vector3(0,1.08,0),stand+Vector3(0,1.04,0),38.,-.05])
	# 오른쪽 뒤: 육수를 따라 내려간다
	cam.shot(1.1,func(x: float) -> Array:
		var y := lerpf(1.0,.74,smoothstep(.02,.3,x))-.62*smoothstep(.38,.92,x)
		return [stand+side*1.15-way*.75+Vector3(0,y+.22,0),stand+side*.1+Vector3(0,y,0),42.,.06])
	# 낮게 앞에서: 달려든다
	cam.shot(.48,func(x: float) -> Array: return [stand+way*(2.1-x*.2)+side*.95+Vector3(0,.42,0),stand-way*.9+Vector3(0,1.2,0),50.,-.07])
	# 옆에서: 웅크리고, 돌고, 발등이 크게 휘둘려 들어오고, 내려서는 것을 한눈에
	cam.shot(1.66,func(x: float) -> Array: return [stand+side*3.5+way*(.5-x*.5)+Vector3(0,.8,0),stand-way*(.45+x*.35)+Vector3(0,1.12,0),47.,-.04])
	# 앞에서: 걸어오고, 뒤에서 터진다
	cam.shot(2.53,func(x: float) -> Array: return [stand+way*(5.3+x*.7)-side*.55+Vector3(0,.62,0),stand+way*1.2+Vector3(0,1.25,0),36.,.02])
	get_tree().create_timer(9.6).timeout.connect(func() -> void: over.band_to = 0.)

## 뜀판에서 떴을 때: 옆에서 한 번 느리게
func film_jump() -> void:
	var s := scooter
	var side: Vector3 = s.ahead().cross(Vector3.UP)*(1. if s.position.x>0. else -1.)
	slowly(.38,.62); over.punch(.5)
	var a: Vector3 = s.position+s.ahead()*5.5+side*4.2+Vector3(0,-1.1,0)
	a.y = maxf(a.y,yard.ground(a)+.4)
	cam.shot(.36,func(_x: float) -> Array: return [a,s.position+Vector3(0,.9,0),56.,.04])

## 평소 눈이 볼 곳
func view(delta: float) -> Array:
	calm_cam -= delta
	if riding or scooter.state in ["mount","leave"]:
		var s: Node3D = scooter
		if calm_cam<0. and riding:
			cam.yaw = lerp_angle(cam.yaw,lerp_angle(s.way,s.yaw,.5)+PI,1.-exp(-delta*(4.2 if s.v>2. else 1.2)))
			cam.pitch = lerpf(cam.pitch,-.13-clampf(s.tilt,-.25,.3)*.8+(.0 if s.on else -.06),1.-exp(-delta*3.))
		cam.tip = lerpf(cam.tip,s.lean*-.12,1.-exp(-delta*5.))
		return [s.position+Vector3(0,1.12,0)+s.ahead()*clampf(s.v*.06,0.,1.1),3.5-clampf(s.v*.03,0.,.55)+(.8 if not s.on else 0.),62.+clampf(s.v,0.,24.)*.95]
	cam.tip = lerpf(cam.tip,0.,1.-exp(-delta*5.))
	var head: Vector3 = nagi.position+Vector3(0,1.35,0)
	if nagi.bout or nagi.rival and is_instance_valid(nagi.rival):      # 합과, 밀어낸 상대에게 걸어가는 동안은 옆에서 나란히 간다
		var it: Node3D = nagi.bout.f if nagi.bout else nagi.rival
		var to: Vector3 = it.position-nagi.position; to.y = 0.
		var far := clampf(to.length(),.9,4.2) if not (nagi.bout and nagi.bout.ending) else 1.6
		if calm_cam<0.:
			var a := atan2(nagi.side_on.x,nagi.side_on.z)-.3*signf(nagi.side_on.cross(to).y)
			cam.yaw = lerp_angle(cam.yaw,a,1.-exp(-delta*3.2)); cam.pitch = lerpf(cam.pitch,-.06,1.-exp(-delta*3.))
		return [nagi.position+to.normalized()*far*.48+Vector3(0,1.1*maxf(1.,it.size*.95),0),2.35+far*.55+(.5 if it.big else 0.),48. if slow>.6 else 43.,0.]
	if fighting:
		var mid := head; var many := 1.; var wide := 0.
		for f in foes:
			if f.beaten: continue
			var d := f.position-nagi.position
			if d.length()<8.: mid += (head+d)*(.45 if f==nagi.target else .15); many += (.45 if f==nagi.target else .15); wide = maxf(wide,d.length())
		mid /= many
		mid.y = lerpf(head.y,mid.y,.5)-.15
		# 손을 안 대면 등 뒤 비스듬한 쪽으로 천천히 돌아간다
		var t: Node3D = nagi.target if nagi.target and is_instance_valid(nagi.target) and not nagi.target.beaten else nagi.pick(8.)
		if t and calm_cam<0.:
			var d := nagi.position-t.position
			var a := atan2(d.x,d.z)
			var side: float = signf(angle_difference(a,cam.yaw))
			cam.yaw = lerp_angle(cam.yaw,a+side*.75,1.-exp(-delta*.9)); cam.pitch = lerpf(cam.pitch,-.13,1.-exp(-delta*1.2))
		if nagi.calm: return [mid,clampf(3.+wide*.2,3.4,4.4),50. if slow>.6 else 44.,.2]
		return [mid,clampf(2.7+wide*.22,3.1,4.2),56. if slow>.6 else 48.]
	if life.inside(nagi.position): return [head+Vector3(0,.12,0),2.3,66.,.35]
	return [head,3.3,58.,.28]
