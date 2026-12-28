extends Node3D
## 나기의 배달 스쿠터. 기울여 돌고, 미끄러뜨리고, 뜀판에서 뜬다. 달리는 채로 발을 내밀어 차거나 뛰어내리며 두 발로 찬다.
## 앞은 +Z. 바닥에 닿는 가운데가 원점이다.
const Moves := preload("res://pixel/move/Moves.gd")
const SIT := {"hip":[0,.83,-.17],"rot":[.1,0,0],"spine":[.22,0,0],"head":[-.25,0,0],"lh":[.26,-.3,.4],"rh":[-.26,-.3,.4],"lf":[.15,.235,.22],"rf":[-.15,.235,.22],"lk":[.35,0,1],"rk":[-.35,0,1],"le":[.9,-.4,-.4],"re":[-.9,-.4,-.4],"fist":[.85],"air":[0]}
var game: Node3D
var v := 0.                 # 앞으로 가는 빠르기
var yaw := 0.
var way := 0.               # 실제로 나아가는 쪽(미끄러질 때 yaw 와 다르다)
var steer := 0.
var lean := 0.
var tilt := 0.              # 앞뒤 기울기
var vy := 0.
var on := true              # 바닥에 닿아 있나
var air := 0.
var drift := 0.             # 미끄러지는 방향(-1,1), 0 은 아님
var charge := 0.
var boost := 0.
var squat := 0.
var squat_v := 0.
var bob := 0.
var kick := 0.
var kick_side := 1.
var rider: Node3D
var state := "stand"        # stand mount ride leave slide
var t := 0.
var from := Transform3D()
var body := Node3D.new()
var handle := Node3D.new()
var wheels: Array[Node3D] = []
var swing := Node3D.new()   # 뒤에 매달린 배달통
var swing_a := 0.; var swing_v := 0.
var grips: Array[Node3D] = []
var light: SpotLight3D
var tail: StandardMaterial3D
var spin := 0.
var fallen := 0.
var marks: Array = []
var last_v := 0.
var wheelie := 0.
var leap_ready := false

func paint(c: String,rough := .45,glow := 0.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = rough
	if glow>0.: m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = glow
	return m

func part(mesh: Mesh,at: Vector3,m: Material,to: Node3D = body,turn := Vector3.ZERO,by := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = at; n.rotation = turn; n.scale = by; to.add_child(n)
	return n

func box(size: Vector3) -> BoxMesh: var b := BoxMesh.new(); b.size = size; return b
func ball(r: float,h := 0.) -> SphereMesh: var b := SphereMesh.new(); b.radius = r; b.height = h if h>0. else r*2.; return b
func rod(r: float,h: float,r2 := -1.) -> CylinderMesh: var b := CylinderMesh.new(); b.top_radius = r if r2<0. else r2; b.bottom_radius = r; b.height = h; b.radial_segments = 16; return b
func pill(r: float,h: float) -> CapsuleMesh: var b := CapsuleMesh.new(); b.radius = r; b.height = h; return b

func _ready() -> void:
	add_child(body)
	var white := paint("efe9dc",.3); var navy := paint("1c2545",.4); var dark := paint("26252b",.7); var steel := paint("b8b4ae",.3); steel.metallic = .5
	# 몸통: 뒤덮개, 앞가리개, 발판, 안장
	part(pill(.17,.78),Vector3(0,.52,-.38),white,body,Vector3(PI*.5-.12,0,0),Vector3(1.05,1,1.15))
	part(box(Vector3(.36,.05,.42)),Vector3(0,.255,.16),dark)
	part(box(Vector3(.12,.2,.5)),Vector3(0,.3,.05),white)
	part(pill(.17,.62),Vector3(0,.62,.44),white,body,Vector3(-.3,0,0),Vector3(1.35,1,.3))
	part(pill(.13,.62),Vector3(0,.735,-.3),navy,body,Vector3(PI*.5+.03,0,0),Vector3(1.25,1,.55))
	part(rod(.05,.5),Vector3(-.17,.3,-.5),steel,body,Vector3(PI*.5+.1,0,0))
	part(box(Vector3(.3,.04,.42)),Vector3(0,.74,-.72),steel)
	# 손잡이와 앞바퀴
	handle.position = Vector3(0,.94,.42); body.add_child(handle)
	part(rod(.022,.66),Vector3(0,.05,-.04),steel,handle,Vector3(0,0,PI*.5))
	for s: float in [-1.,1.]:
		part(rod(.03,.13),Vector3(.31*s,.05,-.06),dark,handle,Vector3(0,0,PI*.5))
		var g := Node3D.new(); g.position = Vector3(.29*s,.075,-.09); handle.add_child(g); grips.append(g)
		part(rod(.012,.16),Vector3(.24*s,.14,.0),steel,handle,Vector3(0,0,-.5*s)); part(ball(.06),Vector3(.28*s,.23,.0),navy,handle,Vector3.ZERO,Vector3(1,.75,.25))
		part(rod(.018,.72),Vector3(.075*s,-.32,.13),steel,handle,Vector3(-.3,0,0))
	part(ball(.115),Vector3(0,.0,.1),white,handle,Vector3.ZERO,Vector3(1.1,1,.9))
	part(ball(.085),Vector3(0,.0,.155),paint("ffe9b8",.2,2.2),handle,Vector3.ZERO,Vector3(1,1,.6))
	part(pill(.075,.36),Vector3(0,-.41,.235),white,handle,Vector3(PI*.5,0,0),Vector3(1.,1,.55))
	for w: Array in [[handle,Vector3(0,-.68,.23)],[body,Vector3(0,.26,-.58)]]:
		var hub := Node3D.new(); hub.position = w[1]; w[0].add_child(hub); wheels.append(hub)
		var tyre := TorusMesh.new(); tyre.inner_radius = .16; tyre.outer_radius = .265; tyre.rings = 28; tyre.ring_segments = 10
		part(tyre,Vector3.ZERO,dark,hub,Vector3(0,0,PI*.5)); part(rod(.165,.05),Vector3.ZERO,steel,hub,Vector3(0,0,PI*.5))
		for k in 5: part(box(Vector3(.06,.03,.3)),Vector3.ZERO,dark,hub,Vector3(k*PI/5.,0,0))
	# 뒤에 매단 배달통(흔들림)
	part(rod(.018,.62),Vector3(.14,1.04,-.74),steel); part(rod(.018,.62),Vector3(-.14,1.04,-.74),steel); part(rod(.02,.3),Vector3(0,1.35,-.74),steel,body,Vector3(0,0,PI*.5))
	swing.position = Vector3(0,1.34,-.74); body.add_child(swing)
	part(box(Vector3(.34,.4,.32)),Vector3(0,-.33,0),white,swing)
	part(box(Vector3(.36,.035,.34)),Vector3(0,-.125,0),navy,swing); part(box(Vector3(.36,.035,.34)),Vector3(0,-.535,0),navy,swing)
	part(rod(.012,.13),Vector3(0,-.06,0),steel,swing)
	var seal := QuadMesh.new(); seal.size = Vector2(.24,.24)
	var sm := paint("ffffff",.6); sm.albedo_texture = load("res://pixel/move/apron.png") if ResourceLoader.exists("res://pixel/move/apron.png") else ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://pixel/move/apron.png")))
	part(seal,Vector3(0,-.33,-.163),sm,swing,Vector3(0,PI,0))
	tail = paint("c0302a",.3,.8); part(ball(.05),Vector3(0,.63,-.77),tail,body,Vector3.ZERO,Vector3(1.6,.7,.5))
	light = SpotLight3D.new(); light.light_color = Color("ffe2a8"); light.light_energy = 2.2; light.spot_range = 16.; light.spot_angle = 27.; light.position = Vector3(0,.0,.2); light.rotation = Vector3(-.12,PI,0); light.visible = false; handle.add_child(light)
	way = yaw

func ahead() -> Vector3: return Vector3(sin(yaw),0,cos(yaw))
func near(p: Vector3) -> bool: return state in ["stand","down"] and position.distance_to(p)<1.9

func mount(who: Node3D) -> void:
	rider = who; t = 0.
	from = who.transform
	state = "mount"; who.state = "ride"; who.puppet.hold(.16); who.speed = Vector3.ZERO
	who.puppet.lean = Vector3.ZERO
	game.sound("cloth",position,-4.)

func leave() -> void:
	if state!="ride": return
	if absf(v)>6.5 or not on: return bail()
	state = "leave"; t = 0.

## 달리다 뛰어내리며 두 발로 찬다. 스쿠터는 옆으로 누워 미끄러진다.
func bail() -> void:
	state = "slide"; t = 0.
	var n := rider; rider = null
	game.riding = false; light.visible = false
	n.transform = Transform3D(Basis(Vector3.UP,yaw),position+Vector3(0,.0,0)); n.yaw = way; n.position.y = position.y
	n.puppet.reach.l[1] = 0.; n.puppet.reach.r[1] = 0.
	n.target = n.pick(9.)
	n.aim(Vector3(sin(way),0,cos(way)))
	n.play("rider",.08); n.speed = Vector3.ZERO
	n.carry = Vector3(sin(n.yaw),0,cos(n.yaw))*clampf(v*.55,3.,11.) if not n.target else Vector3.ZERO
	game.sound("jump",position,0.); game.cam.kick = 8.; game.over.punch(.5)

func ease_in(x: float) -> float: return x*x*(3.-2.*x)

func tick(d: float) -> void:
	t += d
	var gas := 0.; var turn := 0.; var slip := false
	if state=="ride":
		var s: Vector2 = game.raw()
		gas = -s.y; turn = -s.x; slip = game.held("dodge")
	if state in ["stand","down"]: settle(d); return
	if state=="mount":
		var x := clampf(t/.75,0.,1.)
		fallen = move_toward(fallen,0.,d*2.4)
		if x>=1. and fallen<=0.:
			state = "ride"; game.riding = true; light.visible = true; way = yaw; v = 0.; game.sound("start",position,-4.); game.over.tip("")
	drive(d,gas,turn,slip)
	pose(d)

func settle(d: float) -> void:
	game.ears.hum("engine",-80.,1.)
	v = 0.
	place(d)

func drive(d: float,gas: float,turn: float,slip: bool) -> void:
	if d<=0.: return
	var top := 17.5 if not game.held("run") else 21.
	boost = maxf(0.,boost-d)
	if boost>0.: top += 7.
	if state=="slide":
		v = move_toward(v,0.,d*9.); fallen = move_toward(fallen,1.,d*3.4)
		if on and v>1.: game.fx.burst(position+Vector3(0,.1,0),-ahead()+Vector3(0,.4,0),2,5.,Color(1.,.75,.4),.4,.02)
		if v<=.1: state = "down"
	elif on:
		if gas>0.: v = move_toward(v,top,d*(9.5 if v<8. else 5.5)*gas*(1. if boost<=0. else 3.))
		elif gas<0.: v = move_toward(v,-2.4,d*(17. if v>0. else 4.))
		else: v = move_toward(v,0.,d*2.6)
		if v>top: v = move_toward(v,top,d*7.)
	steer = lerpf(steer,turn,1.-exp(-d*(7. if absf(turn)>.1 else 10.)))
	# 미끄러뜨리기
	if drift==0. and slip and on and v>7. and absf(turn)>.3:
		drift = signf(turn); charge = 0.; squat_v = -1.6; game.sound("whoosh",position,-10.,.8)
	if drift!=0. and (not slip or v<5. or state!="ride"):
		if charge>.55: fire(clampf(charge*.7,.5,1.3))
		drift = 0.
	var rate: float
	if drift!=0.:
		charge += d
		rate = drift*1.75+steer*1.05
		v = move_toward(v,12.5,d*4.) if v>12.5 else v
	else: rate = steer*lerpf(2.7,1.28,clampf(absf(v)/18.,0.,1.))*clampf(v/3.,-1.,1.)
	if on or drift!=0.: yaw += rate*d
	else: yaw += steer*1.1*d
	var hold := 14. if drift==0. else 3.3
	way = lerp_angle(way,yaw,1.-exp(-d*hold)) if on else way
	var go := Vector3(sin(way),0,cos(way))*v
	position += go*d
	# 벽
	var hit: Array = game.yard.push(position,.42)
	if hit[1]!=Vector3.ZERO:
		var n: Vector3 = hit[1]
		position = hit[0]
		var into := -go.normalized().dot(n)*signf(v)
		if absf(v)>1. and into>.05:
			var slide := go-n*go.dot(n)
			if into>.72:
				if absf(v)>7.: game.shake(.55); game.sound("slam",position,-6.,1.4); game.fx.dust(position+ahead()*.6,10,1.8,.5); squat_v = -3.; tilt -= .25
				v *= -.18; drift = 0.
			else:
				if absf(v)>5. and game.odd(.12): game.shake(.22); game.sound("scrape",position,-8.); game.fx.burst(position-n*.4+Vector3(0,.4,0),slide.normalized()*-1.,8,5.,Color(1.,.8,.45),.4,.02)
				var to := atan2(slide.x,slide.z)
				way = to if v>0. else way; yaw = lerp_angle(yaw,to,.5); v *= 1.-into*.35
	place(d)
	effects(d,gas)

func fire(x: float) -> void:
	boost = x; v += 4.; wheelie = 1.; game.cam.kick = 10.; game.over.punch(.75); game.sound("burst",position,-2.)
	game.fx.burst(position-ahead()*.7+Vector3(0,.3,0),-ahead(),26,8.,Color(1.,.62,.2),.35)

func place(d: float) -> void:
	var g: float = game.yard.ground(position,position.y+.25)
	var was := position.y
	if on and state!="stand":
		var drop := position.y-g
		var fall := vy*d
		if drop>maxf(.14,-fall+.1) and absf(v)>3.:
			on = false; air = 0.; vy = clampf(vy,-6.,9.)
			if vy>1.4 and v>12. and drop>1.2 and not game.first: game.film_jump()
		else: vy = lerpf(vy,(g-was)/maxf(d,.001),.35) if d>0. else vy; position.y = g
	if not on:
		air += d
		vy -= 17.*d
		position.y += vy*d
		if position.y<=g:
			var slam := -vy
			position.y = g; on = true; vy = 0.
			squat_v = -clampf(slam*.55,.8,4.6)
			game.sound("thud",position,clampf(slam-10.,-14.,0.),1.1); game.fx.dust(position,int(clampf(slam*1.6,3,16)),slam*.28,.5)
			if slam>5.: game.shake(clampf(slam*.055,.2,.7)); if air>.6: game.over.punch(.4)
	if state=="stand": position.y = g; on = true
	# 용수철
	squat_v += (-squat*190.-squat_v*13.)*d; squat = clampf(squat+squat_v*d,-.13,.08)
	wheelie = move_toward(wheelie,0.,d*1.7)
	# 앞뒤 바퀴 높이로 기울기
	var f := ahead()
	var hf: float = game.yard.ground(position+f*.62,position.y+.35); var hr: float = game.yard.ground(position-f*.58,position.y+.35)
	var want := atan2(hr-hf,1.2) if on and absf(hf-hr)<1.1 else clampf(-vy*.055,-.4,.42)
	tilt = lerpf(tilt,want,1.-exp(-d*(16. if on else 3.5)))
	var push := clampf((v-last_v)/maxf(d,.001)*.006,-.07,.05); last_v = v
	bob = lerpf(bob,push,1.-exp(-d*7.))
	# 돌 때 눕는 정도: 빠를수록, 급할수록
	var lay := clampf((steer*.62+drift*.3)*clampf(v/9.,0.,1.2),-.8,.8)
	if state=="stand": lay = .0
	lean = lerpf(lean,lay,1.-exp(-d*8.))
	rotation = Vector3.ZERO
	basis = Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt-bob-wheelie*wheelie*.34)
	body.basis = Basis(Vector3.BACK,-lean+(fallen*1.35)+(.16 if state=="stand" else 0.))
	body.position = Vector3(0,squat*.7,0)
	handle.rotation = Vector3(0,clampf(steer*lerpf(.6,.12,clampf(v/12.,0.,1.))-drift*.42,-.7,.7),0)
	spin += v*d/.26
	wheels[0].rotation.x = spin; wheels[1].rotation.x = spin
	# 배달통은 늘 바로 서려고 흔들린다
	swing_v += (-(swing_a+lean*.0)*46.-swing_v*3.2+(steer*v*.55+squat_v*1.2)*.9)*d; swing_a = clampf(swing_a+swing_v*d,-.6,.6)
	swing.rotation = Vector3(-tilt*.8+bob*4.,0,lean*.75+swing_a*.4)

func effects(d: float,gas: float) -> void:
	var back := position-ahead()*.55
	var s := absf(v)
	if on and drift!=0.:
		if game.odd(.03): game.fx.dust(back,2,.9,.55,Color("cfc3b4"))
		game.fx.streak("skid",back+Vector3(0,.03,0),Color(1.,.6,.2)*clampf(charge,.0,1.),.09)
		if charge>.55 and game.odd(.05): game.fx.burst(back+Vector3(0,.1,0),Vector3.UP-ahead(),3,4.5,Color(1.,.62,.2),.5,.024)
		skid(back)
	elif on and state=="ride" and gas<0. and v>4.: skid(back); if game.odd(.05): game.fx.dust(back,1,.6,.4)
	else: marks.clear()
	if boost>0.:
		game.over.punch(.45)
		game.fx.streak("pipe",position-ahead()*.8+Vector3(0,.32,0),Color(1.,.6,.2),.11)
		if game.odd(.04): game.fx.burst(position-ahead()*.8+Vector3(0,.32,0),-ahead(),3,6.,Color(1.,.62,.2),.25)
	elif s>16. and game.odd(.1): game.over.punch(clampf((s-16.)*.05,0.,.22))
	if on and s>9. and position.y<-5.5 and game.odd(.09): game.fx.dust(back,1,.5,.35)
	var rev := .55+s*.055+(.25 if gas>0. else 0.)+(.35 if not on else 0.)
	game.ears.hum("engine",(-15. if gas>0. else -20.) if state=="ride" else -80.,rev)
	game.ears.hum("wind",lerpf(-60.,-17.,clampf(s/20.,0.,1.)),.7+s*.02)
	game.ears.hum("skid",-15. if on and (drift!=0. or (gas<0. and v>5.)) else -80.,.9+s*.01)
	kick = maxf(0.,kick-d)
	# 부딪히는 상대
	for f: Node3D in game.foes:
		if f.beaten or f.state in ["fly","lie","out","cine"]: continue
		var to: Vector3 = f.position-position; to.y = 0.
		var side := ahead().cross(Vector3.UP).dot(to)
		var kicked: bool = kick>.12 and kick<.34 and to.length()<2.3 and signf(side)==-kick_side and absf(ahead().dot(to))<1.5
		if (to.length()<1. and s>5.) or kicked:
			var w := (Vector3(sin(way),0,cos(way))*.75+to.normalized()*.7).normalized()
			f.take("blow",w,24. if not kicked else 32.,.03); f.speed *= clampf(s/13.,.6,1.25)
			var at: Vector3 = f.position+Vector3(0,1.,0)
			game.fx.flash(at,1.9); game.fx.ring(at,2.6,.3,Color(1.,.72,.35),w); game.fx.burst(at,w,26,9.)
			game.shake(.45); game.freeze(.07); game.sound("hit_big",at,0.); game.over.punch(.8); v *= .93
			if kicked: game.slowly(.35,.22)

func skid(at: Vector3) -> void:
	if marks.size() and marks[-1].distance_to(at)<.28: return
	if marks.size():
		var a: Vector3 = marks[-1]; var m := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(.1,.004,a.distance_to(at)+.03)
		m.mesh = q; m.material_override = game.yard.color("3a3638"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.fx.add_child(m); m.position = (a+at)*.5+Vector3(0,.022,0)
		if (at-a).length()>.02: m.basis = Basis.looking_at((at-a).normalized(),Vector3.UP)
		game.fx.add(m,9.,func(x: float) -> void: m.transparency = clampf(x*4.-3.,0.,1.))
	marks.append(at)

func act(what: String) -> void:
	if state!="ride": return
	if what=="hit":
		kick = .42
		var best: Node3D = null; var far := 6.
		for f: Node3D in game.foes:
			var l: float = f.position.distance_to(position)
			if not f.beaten and l<far: far = l; best = f
		if best: kick_side = -signf(ahead().cross(Vector3.UP).dot(best.position-position))
		game.sound("whoosh",position,-6.)
	if what=="use": leave()

## 탄 사람의 자세와 자리
func pose(d: float) -> void:
	if not rider: return
	var n := rider
	var seat := global_transform*body.transform
	var p := SIT.duplicate(true)
	var hang := clampf(lean,-.7,.7)
	p.hip = [-hang*.0-hang*.1,.83+squat*.5-(.05 if v>15. else 0.),-.17]
	p.rot = [.1+clampf(v*.007,0.,.14)-bob*2.,0,hang*.28]
	p.spine = [.22+clampf(v*.008,0.,.18)-bob*3.+(.25 if not on else 0.),steer*.12,hang*.2]
	p.head = [-.28-clampf(v*.012,0.,.24),steer*.35+drift*.2,hang*.35]
	if absf(drift)>0.:       # 안쪽 발을 내려 버틴다
		var l := "l" if drift>0. else "r"
		p[l+"f"] = [.42*drift,.12+absf(lean)*.18,.42]; p[l+"k"] = [.9*drift,.2,1]
	elif not on: p.hip[1] += .1; p.hip[2] -= .06      # 뜨면 엉덩이를 든다
	elif v<1.2 and state=="ride": p.lf = [.3,.0,.06]      # 멈추면 한 발을 딛는다
	if kick>0.:
		var x := 1.-kick/.42; var o := sin(clampf(x*1.25,0.,1.)*PI)
		var l := "l" if kick_side>0. else "r"
		p[l+"f"] = [lerpf(.15,.95,o)*kick_side,lerpf(.235,.85,o),lerpf(.22,.2,o)]; p[l+"k"] = [.8*kick_side,.5,.6]; p.rot[2] += .28*o*kick_side; p.head[1] += .7*o*kick_side; p[l+"t"] = [-.3*o,.9*o*kick_side,0]
		if o>.6: game.fx.streak("kick",n.puppet.spot("foot_"+l),Color(1.,.62,.2),.12)
	var w := 1.
	if state=="mount":
		var x := clampf(t/.6,0.,1.); var e := ease_in(x)
		seat = Transform3D(from.basis.orthonormalized().slerp(seat.basis.orthonormalized(),e),from.origin.lerp(seat.origin,e)+Vector3(0,sin(x*PI)*.12,0))
		p.rf = [lerpf(-.15,-.15,e)-sin(x*PI)*.2,.235*e+sin(x*PI)*.85,.22*e-sin(x*PI)*.45]; p.lf = [.15+.12*(1.-e),.235*clampf((x-.6)*2.5,0.,1.),.22*e]
		p.hip = [lerpf(.1,0.,e),lerpf(.88,.83,e),-.17*e]; w = e
	if state=="leave":
		var x := clampf(t/.55,0.,1.); var e := ease_in(x)
		var out := Transform3D(Basis(Vector3.UP,yaw),position+Vector3(cos(yaw),0,-sin(yaw))*.75)
		out.origin.y = game.yard.ground(out.origin,position.y+.5)
		seat = Transform3D(seat.basis.orthonormalized().slerp(out.basis,e),seat.origin.lerp(out.origin,e))
		p.rf = [-.12-sin(x*PI)*.1,.235*(1.-e)+sin(x*PI)*.85,.1-sin(x*PI)*.5]; p.lf = [.12,.0,.05]; p.hip = [0,lerpf(.83,.9,e),-.17*(1.-e)]; w = 1.-e
		p.rot = [.1*(1.-e),0,0]; p.spine = [.2*(1.-e),0,0]; p.lh = [.26,-.45,.1]; p.rh = [-.26,-.45,.1]
		if x>=1.:
			state = "stand"; game.riding = false; light.visible = false; rider = null
			n.position = out.origin; n.yaw = yaw; n.rotation = Vector3(0,yaw,0); n.state = "free"; n.puppet.reach.l[1] = 0.; n.puppet.reach.r[1] = 0.; n.puppet.use("Idle_Loop",.25)
			game.ears.hum("engine",-80.,1.); game.ears.hum("wind",-80.,1.); game.ears.hum("skid",-80.,1.); way = yaw
			return
	n.transform = seat; n.position = seat.origin; n.yaw = yaw
	n.puppet.position = Vector3.ZERO
	n.puppet.pose = Moves.still(p)
	n.puppet.reach.l = [grips[1].global_position,w*.98]; n.puppet.reach.r = [grips[0].global_position,w*.98]
	n.puppet.tick(d)
