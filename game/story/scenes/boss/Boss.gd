extends HareStoryTroupe
## 사장이 나온다. 정원에서 구근을 심던 그 노인이다. 직원의 허리가 먼저 접히고, "사장님"이라는 말은 맨 나중에 나온다.
## 기억에 남을 것: 노인이 내 소매의 흙을 털어 주고 두 번 토닥이는 손. 정원에서 흙을 토닥이던 손짓과 소리 그대로다.
## 누구의 눈: 아내와 나. 안 보여 주는 것: 놀라는 내 얼굴. 소리: 직원이 말을 멈추면 장화 소리만 남는다.
## 자르는 때: 대리석에 노인이 남긴 흙 자국을 지배인이 무릎 꿇고 지우며 따라가는 것을 보고.
const DOOR := Vector3(0,0,-20.6)
const STAND := Vector3(-11.35,0,-16.2)
const COME := 6.4
const SLEEVE := 15.2
const PAT := 21.6
const FACE := 25.
const WIDE := 34.
## 문에서 노인이 서는 자리까지
const STOP := 11.30
var foyer := HareStoryFoyer.new()
## [자국, 보이는 때, 지워지는 때]
var prints: Array[Array] = []
var crumbs: Array[Array] = []
var cloth: MeshInstance3D
var way := (STAND-DOOR).normalized()
var turn := rad_to_deg(atan2(way.x,way.z))
## 주인공이 돌아선 뒤의 방향. 앞(+Z)이 노인 쪽, 오른팔이 -X
var back := Basis(Vector3.UP,deg_to_rad(turn+180.))

func set_stage() -> void:
	add_child(foyer)
	add_child(stage)
	length = 45.
	family()
	desk()
	old_man()
	trail()
	say(.8,2.9,"staff","규정상 저희가 보여 드릴 수가")
	say(11.6,13.6,"mother","아까 정원 할아버지네.")
	say(16.4,18.9,"boss","산 쪽으로 갔다 오셨나 봐요.")
	say(23.,24.,"father","…예?")
	say(FACE+1.2,FACE+3.8,"boss","애는 금방 나와요. 다들 그래.")
	say(FACE+5.2,FACE+6.2,"boss","보여 드려.")
	say(FACE+6.9,FACE+8.3,"keeper","네, 사장님.")
	shots = [
		[0.,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-10.42,1.52,-15.50),"to":Vector3(-13.1,1.27,-16.32),"fov":36.,"blur":0.,"shake":.35,"dark":1.-fade(t,0.,.5)}],
		# 안내대 안쪽에서. 두 사람의 어깨 사이로 멀리서 걸어온다.
		[COME,func(_t: float,k: float) -> Dictionary: return {"eye":STAND+back*Vector3(-.68,1.52,-2.15).lerp(Vector3(-.68,1.48,-1.95),k),"to":STAND+back*Vector3(-.38,1.16,2.),"fov":40.,"blur":0.,"shake":.15}],
		[SLEEVE,func(_t: float,k: float) -> Dictionary: return {"eye":STAND+back*Vector3(-.84,1.20,.40).lerp(Vector3(-.76,1.18,.40),k),"to":STAND+back*Vector3(-.14,1.10,.36),"fov":35.,"blur":0.,"shake":.15}],
		[FACE,func(_t: float,k: float) -> Dictionary: return {"eye":STAND+back*Vector3(-.38,1.55,-.32),"to":STAND+back*Vector3(-.02,1.37,.80),"fov":lerpf(37.,34.,k),"blur":0.,"shake":.15}],
		[WIDE,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-4.6,.62,-17.0),"to":Vector3(-10.4,.72,-16.9),"fov":48.,"blur":0.,"shake":.08,"dark":float(t>length-.08)}]]
	var here := "res://story/scenes/boss/sound/"
	cues = [[0.,here+"hall.ogg",-2.],[24.,here+"hall.ogg",-2.],[SLEEVE+.5,"cloth_soft",0.],[19.2,"rub_hard",-14.],[19.9,"crumbs",-4.],[PAT,"pat",-3.]]
	for k in 12:
		cues.append([3.9+k*.93,"step_soft",-9.+k*.7])
	for k in 9:
		cues.append([WIDE+.4+k*.93,"step_soft",-3.-k*1.3])
	for k in 4:
		cues.append([WIDE+4.+k*1.6,"cloth_soft",-2.])

func family() -> void:
	var p := cast("father",STAND,-90.)
	p.path = [[0.,STAND,-90.],[7.4,STAND,-90.],[8.6,STAND,turn+180.,1]]
	p.plant = [[0.,1.]]
	feet(p,0.,STAND,-90.)
	p.steps.l.append([8.3,STAND+back*Vector3(.11,0,.03),turn+188.])
	p.steps.r.append([7.9,STAND+back*Vector3(-.11,0,-.04),turn+172.])
	p.bend = {"spine_01":[[0.,Vector3(9,0,0)],[7.4,Vector3(9,0,0)],[8.4,Vector3(1,0,0)]]}
	p.hold.r = [[0.,7.2,.4,func(_t: float) -> Vector3: return Vector3(-12.02,1.10,-16.42)],[SLEEVE+.6,WIDE-.02,.7,func(t: float) -> Transform3D: return flat(wrist(t),-1.,Vector3(.25,-.25,1.))],
		[WIDE,99.,.01,func(t: float) -> Vector3: return STAND+back*Vector3(-.20,.92,.14).lerp(Vector3(-.10,1.14,.33),fade(t,WIDE+5.,1.4))]]
	p.hold.l = [[0.,7.2,.4,func(_t: float) -> Vector3: return Vector3(-12.02,1.10,-15.92)]]
	p.grip.r = [[0.,.1],[7.6,.45]]
	p.grip.l = [[0.,.1],[7.6,.5]]
	p.look = [[0.,7.,.01,func(_t: float) -> Vector3: return spot("staff")],[7.4,SLEEVE,.4,func(_t: float) -> Vector3: return spot("boss")],[SLEEVE+.1,FACE-1.,.4,func(t: float) -> Vector3: return wrist(t)],[FACE-.9,WIDE,.3,func(_t: float) -> Vector3: return spot("boss")],
		[WIDE+.01,99.,.4,func(t: float) -> Vector3: return spot("boss").lerp(STAND+back*Vector3(-.10,1.1,.33),fade(t,WIDE+4.6,.9))]]
	var at := STAND+Vector3(-.12,0,1.15)
	var m := cast("mother",at,-100.,"Idle_Loop",.9)
	m.plant = [[0.,1.]]
	feet(m,0.,at,-100.,.06)
	m.path = [[0.,at,-100.],[6.6,at,-100.],[7.8,at,130.,1]]
	m.steps.l.append([7.6,at+Vector3(-.04,0,-.05),136.])
	m.steps.r.append([7.2,at+Vector3(.06,0,.07),124.])
	for one: Array in [["l",1.],["r",-1.]]:
		m.hold[one[0]] = [[-1.,99.,.01,func(_t: float) -> Vector3: return m.spot("spine_03")+m.person.global_basis.orthonormalized()*Vector3(one[1]*.035,-.10,.20)]]
		m.grip[one[0]] = [[0.,.9]]
	m.look = [[0.,6.4,.01,func(_t: float) -> Vector3: return spot("staff")],[6.8,99.,.4,func(_t: float) -> Vector3: return spot("boss")]]

# 직원과 지배인. 말하다 말고 등 뒤를 보고, 허리를 접어 끝까지 펴지 않는다.
func desk() -> void:
	var at := Vector3(-13.30,0,-16.25)
	var s := cast("staff",at,90.,"Idle_Loop",.3)
	s.plant = [[0.,1.]]
	feet(s,0.,at,90.,.07)
	s.look = [[0.,2.9,.01,func(_t: float) -> Vector3: return spot("father")],[3.1,4.3,.18,func(_t: float) -> Vector3: return Vector3(-4.,1.4,-19.)]]
	s.bend = {"spine_01":[[2.9,Vector3(7,0,0)],[3.2,Vector3(-3,0,0)],[4.2,Vector3(-3,0,0)],[5.,Vector3(46,0,0)]],"spine_03":[[4.2,Vector3.ZERO],[5.,Vector3(20,0,0)]],"Head":[[4.2,Vector3.ZERO],[5.,Vector3(14,0,0)]]}
	var spot_ := Vector3(-11.75,0,-17.95)
	var k := cast("keeper",spot_,40.,"Idle_Loop",.6)
	feet(k,0.,spot_,40.,.08)
	k.plant = [[0.,1.],[WIDE-.01,1.],[WIDE,0.]]
	k.bend = {"spine_01":[[4.5,Vector3.ZERO],[5.4,Vector3(40,0,0)],[WIDE-.01,Vector3(40,0,0)],[WIDE,Vector3(34,0,0)]],"spine_03":[[4.5,Vector3.ZERO],[5.4,Vector3(18,0,0)]],"Head":[[4.5,Vector3.ZERO],[5.4,Vector3(8,0,0)]]}
	# 자국마다 옮겨 앉으며 제 손수건으로 닦는다.
	k.clips = [[-1.,"Idle_Loop",.6,1.,.1],[WIDE,"Crouch_Idle_Loop",.0,1.,.01]]
	k.path = [[0.,spot_,40.],[WIDE-.01,spot_,40.]]
	for i in 7:
		var here := STAND-way*(.95+i*.62)+way.cross(Vector3.UP)*-.52
		k.path.append([WIDE+i*1.5,here,turn+90.])
		k.path.append([WIDE+i*1.5+1.1,here,turn+90.])
	k.hold.r = [[WIDE,99.,.01,func(t: float) -> Vector3: return k.place(t)*Vector3(-.10+.09*sin(t*7.5),.07,.52)]]
	k.hold.l = [[WIDE,99.,.01,func(t: float) -> Vector3: return k.place(t)*Vector3(.24,.10,.40)]]
	k.grip.r = [[0.,.3]]

# 장화 신은 노인. 뒷짐을 지고 온다.
func old_man() -> void:
	var halt := DOOR+way*STOP
	var b := cast("boss",DOOR,turn,"Walk_Loop",.2)
	b.clips = [[-1.,"Walk_Loop",.2,.62,.1],[14.2,"Idle_Loop",0.,.7,.5],[WIDE,"Walk_Loop",.3,.62,.01]]
	b.path = [[3.4,DOOR+way*3.6,turn],[13.6,halt-way*.45,turn],[14.6,halt,turn,1],[WIDE-.01,halt,turn],[WIDE,halt-way*.5,turn+180.],[length,halt-way*9.,turn+184.]]
	b.plant = [[14.1,0.],[14.6,1.],[WIDE-.01,1.],[WIDE,0.]]
	feet(b,0.,halt,turn,.13)
	b.bend = {"spine_01":[[14.6,Vector3(4,0,0)],[15.6,Vector3(20,0,0)],[FACE-1.2,Vector3(20,0,0)],[FACE-.4,Vector3(4,0,0)]]}
	b.look = [[0.,SLEEVE-.6,.3,func(_t: float) -> Vector3: return spot("father")],[SLEEVE-.5,FACE-1.,.4,func(t: float) -> Vector3: return wrist(t)],[FACE-.8,FACE+4.6,.4,func(_t: float) -> Vector3: return spot("father")],[FACE+4.8,WIDE-.02,.4,func(_t: float) -> Vector3: return spot("keeper")]]
	b.hold.l = [[SLEEVE+.1,FACE-.7,.6,func(t: float) -> Transform3D: return flat(wrist(t)+back*Vector3(.03,-.085,.13),1.,Vector3(-.25,0,-1.),true)]]
	b.hold.r = [[SLEEVE+1.6,FACE-.9,.6,func(t: float) -> Transform3D: return flat(brush(t),-1.,Vector3(.12,.16,-1.))]]
	b.grip.l = [[0.,.6],[SLEEVE,.6],[SLEEVE+.8,.45],[FACE,.6]]
	b.grip.r = [[0.,.6],[SLEEVE+1.4,.6],[SLEEVE+2.,.06],[FACE,.6]]

func taps(t: float) -> float:
	return maxf(exp(-pow((t-PAT)/.10,2.)),exp(-pow((t-PAT-.44)/.10,2.)))

## 노인이 받쳐 든 내 오른 손목
func wrist(t: float) -> Vector3:
	return STAND+back*Vector3(-.20,.90,.20).lerp(Vector3(-.15,1.06,.33),fade(t,SLEEVE+.7,1.1)-fade(t,FACE-.9,.9))+Vector3(0,-.012*taps(t),0)

## 소매 위의 손. 세 번 쓸어 털고, 멈췄다가, 두 번 토닥인다.
func brush(t: float) -> Vector3:
	var sweep := (sin((t-18.9)*TAU/.62-PI*.5)*.5+.5)*fade(t,18.8,.1)*(1.-fade(t,20.7,.2))
	return wrist(t)+back*Vector3(-.03,.160-.06*taps(t)-.045*fade(t,18.6,.3)*(1.-fade(t,20.8,.3))+.03*(1.-sweep),.15-.11*(1.-sweep))

## 손바닥을 아래(under 면 위)로 편 손. 방향은 주인공의 앞(+Z)이 노인 쪽인 자리로 적는다.
func flat(at: Vector3,side: float,ahead: Vector3,under := false) -> Transform3D:
	var fingers := (back*ahead).normalized()
	var x := (Vector3.UP-fingers*fingers.y).normalized()
	var hand := Basis(x,fingers,x.cross(fingers))
	if (side>0.)!=under:
		hand.x = -hand.x
		hand.z = -hand.z
	return Transform3D(hand,at)

func trail() -> void:
	# 장화 앞창과 굽이 따로 찍힌 흙 자국. 안쪽이 -X, 코가 +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector2(0,.062),Vector2(.047,.092),1.],[Vector2(.004,-.092),Vector2(.034,.040),1.]]:
		for k in 14:
			for a: float in [-1.,k,k+1.]:
				var on := Vector2(cos(a*TAU/14.),sin(a*TAU/14.)) if a>=0. else Vector2.ZERO
				var q: Vector2 = part[0]+on*(part[1] as Vector2)
				q.x -= .020*maxf(q.y,0.)*4.*maxf(on.x,0.)*.3
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x,0,q.y))
	var sole := st.commit()
	var side := way.cross(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# 올 때의 자국은 노인을 따라 생기고 지배인이 앞에서부터 지운다. 갈 때 또 생긴다.
	for i in 30:
		var going := i>=18
		var far := STOP-.1-(i-18)*.62-.7 if going else STOP-.1-i*.62
		var mat := stage.plain(Color(.17,.105,.06,.85),.95)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var node := MeshInstance3D.new()
		node.mesh = sole
		node.material_override = mat
		var left := -1. if i%2==0 else 1.
		var ahead := atan2(way.x,way.z)+(PI if going else 0.)
		node.transform = Transform3D(Basis(Vector3.UP,ahead-left*.16).scaled(Vector3(-left*1.05,1,1.05)),DOOR+way*far+side*(left*.11+(.30 if going else 0.))+Vector3(0,.004,0))
		stage.add_child(node)
		for k in 5:
			var big := rng.randf_range(.005,.016)
			var one := stage.box(Vector3(rng.randf_range(-.12,.12),big*.3,rng.randf_range(-.12,.12)),Vector3(big,big*.7,big),mat,rng.randf()*TAU)
			one.reparent(node,false)
		prints.append([node,WIDE+(i-18)*.62/.78+.9 if going else 3.4+maxf(far-3.6,0.)/.74,99. if going else WIDE+(i/1.)*1.5+1.])
	# 소매에 묻은 흙
	for i in 34:
		var big := rng.randf_range(.004,.012)
		var one := stage.box(Vector3.ZERO,Vector3(big,big*.6,big*1.2),stage.plain(Color(.16,.10,.06),1.),rng.randf()*TAU)
		var up := rng.randf_range(.06,.17)
		var over := rng.randf_range(-.045,.015)
		crumbs.append([one,Vector3(over-.01,.056+up*.44-absf(over)*.6,-up),19.1+rng.randf()*1.6])
	cloth = stage.box(Vector3.ZERO,Vector3(.15,.014,.18),stage.plain(Color(.86,.85,.80),.9))

func act(t: float) -> void:
	pose_all(t)
	(people.staff as HareStoryActing).person.visible = t<COME or t>=WIDE
	(people.keeper as HareStoryActing).person.visible = t<COME or t>=WIDE
	cloth.visible = t>=WIDE
	cloth.position = (people.keeper as HareStoryActing).spot("middle_01_r")+Vector3(0,-.05,0)
	cloth.position.y = .012
	for row: Array in prints:
		(row[0] as Node3D).visible = t>=row[1] and t<row[2]
	# 흙은 팔을 따라다니다가 쓸 때 떨어진다.
	var hand := wrist(t)
	for row: Array in crumbs:
		var one: MeshInstance3D = row[0]
		var k: float = maxf(t-float(row[2]),0.)
		one.visible = t>SLEEVE and k<.42
		one.position = hand+back*((row[1] as Vector3)+Vector3(-.12*k,0,.05*k))-Vector3(0,4.9*k*k,0)
