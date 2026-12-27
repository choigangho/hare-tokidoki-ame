extends HareStoryTroupe
## 끝. 깨어나니 아내와 아들 사이에 누워 있고, 위에는 판자가 얹혀 있다. 판자 틈의 빛이 삽질마다 하나씩 꺼진다.
## 누구의 눈: 묻힌 사람. 기억에 남을 것: 마지막 빛이 아들의 눈에 걸려 있다가 꺼지는 것. "숨 참기."(가는 길 터널의 놀이)
## 까만 동안에는 숨만 들린다. 아들은 참은 채로 내쉬지 않고, 아내의 숨이 느려지다 멎는다. 두 번 두드리는 순간 위로 자른다.
## 위: 옆으로 누운 아들의 얼굴과 같은 자리에 바닥에 귀를 댄 새 손님의 딸. 세상이 천천히 바로 선다.
## 안 보여 주는 것: 삽을 든 사람, 까만 다음의 땅속. 자르는 때: 세 사람이 멀어지고, 꽃병 옆의 노인이 고개를 돌려 아이를 본 뒤.
const O := Vector3(0,-30,0)
## 판자를 닫는 때
const SHUT := 7.4
## 아내 쪽으로, 아들 쪽으로 고개를 돌리는 때
const HER := 11.6
const HIM := 16.6
## 마지막 빛이 꺼지는 때
const LAST := 31.
const CUT := 48.
const WALK := 65.5
const LID := .56
const AWAKE := Vector3(0,0,-1)
## 틈의 자리와 막히는 때. 마지막은 눈 위의 틈이다.
const SLITS := [[.98,9.8],[.70,10.4],[-.30,13.6],[.42,15.4],[.20,20.],[-.02,28.2]]
const DESK := Vector3(-13.30,0,-16.25)
const EAR := Vector3(-10.72,.075,-16.55)
var foyer := HareStoryFoyer.new()
var pit := Node3D.new()
var plank: MeshInstance3D
var lumps: Array[Array] = []
var dust: Array[Array] = []
var lamps: Array[OmniLight3D] = []
var above: Array[Node] = []
var fill := 0.
var air: Environment

func set_stage() -> void:
	add_child(foyer)
	add_child(stage)
	length = 79.
	hollow()
	below()
	upstairs()
	shots = [[0.,wake],[CUT,ear],[WALK,gone]]
	var here := "res://story/scenes/buried/sound/"
	cues = [[0.,here+"den.ogg",-4.],[.2,here+"breath.ogg",-2.],[LAST-.2,here+"last.ogg",-2.],[SHUT-.9,"soil_fall",-14.],[SHUT+.5,"wood_knock",2.],
		[LAST+13.4,"cloth_soft",0.],[CUT-.7,here+"knock.ogg",0.],[CUT,here+"through.ogg",-3.],[CUT,here+"lobby.ogg",-7.],
		[CUT+13.,"wood_knock",-17.],[CUT+13.32,"wood_knock",-18.]]
	for row: Array in SLITS:
		cues.append([float(row[1])-.45,"dig_lift",-13.])
		cues.append([row[1],here+"soil%d.ogg" % (int(row[1])%2),-2.])
	for k in 3:
		cues.append([LAST+2.6+k*3.1,here+"soil%d.ogg" % (k%2),-7.-k*5.])
	for k in 9:
		cues.append([WALK+.3+k*.62,"step_concrete",-9.-k*1.6])

# ---------------------------------------------------------------- 아래
func hollow() -> void:
	pit.position = O
	stage.add_child(pit)
	var dirt := stage.surface("p_soil",1.,Color(.30,.21,.15)) if ResourceLoader.exists("res://assets/textures/p_soil.jpg") else stage.plain(Color(.17,.115,.08),1.)
	var wood := stage.plain(Color(.27,.19,.12),.9)
	var put := func(at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
		var one := stage.box(at,size,mat)
		one.reparent(pit,false)
		return one
	put.call(Vector3(0,-.1,.5),Vector3(2.6,.2,3.),dirt)
	for x: float in [-1.02,1.02]:
		put.call(Vector3(x,.30,.5),Vector3(.2,.70,3.),dirt)
	for z: float in [-.62,1.72]:
		put.call(Vector3(0,.30,z),Vector3(2.4,.70,.2),dirt)
	# 판자. 틈마다 끊긴다. 얼굴 위의 것은 나중에 밀어 닫는다.
	var edges := [-.62]
	for row: Array in [[-.30],[-.02],[.20],[.42],[.70],[.98]]:
		edges.append(row[0])
	edges.append(1.72)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in edges.size()-1:
		var a: float = edges[i]+(.026 if i==2 else .013)
		var b: float = edges[i+1]-(.026 if i==1 else .013)
		var one: MeshInstance3D = put.call(Vector3(rng.randf_range(-.03,.03),LID+rng.randf_range(0,.008),(a+b)*.5),Vector3(2.3,.030,b-a),wood)
		one.rotation.y = rng.randf_range(-.008,.008)
		if i==1:
			plank = one
			plank.set_meta("home",one.position)
	# 위의 굴 천장. 틈으로 보이는 밝은 데
	put.call(Vector3(0,3.4,.4),Vector3(9,.1,9),stage.plain(Color(.42,.27,.15),1.,0.,.32))
	var soil := stage.plain(Color(.13,.085,.055),1.)
	for i in SLITS.size():
		for k in 26:
			var x := lerpf(-1.05,1.05,(k+.5)/26.)
			var one: MeshInstance3D = put.call(Vector3.ZERO,Vector3(.105,.05,.075)*rng.randf_range(.9,1.25),soil)
			one.rotation = Vector3(rng.randf_range(-.3,.3),rng.randf()*TAU,rng.randf_range(-.3,.3))
			# 마지막 틈은 아내 쪽부터 아들 쪽으로 닫힌다. 아들의 눈 위가 끝이다.
			var when: float = float(SLITS[i][1])+rng.randf()*.22
			if i==SLITS.size()-1:
				when = lerpf(28.2,29.5,(x+1.05)/.85) if x<-.2 else (LAST if x<.22 else lerpf(30.2,29.5,(x-.22)/.83))
			lumps.append([one,when,Vector3(x,LID+.046,SLITS[i][0])])
		# 틈으로 새는 흙
		for k in 14:
			var one: MeshInstance3D = put.call(Vector3.ZERO,Vector3.ONE*rng.randf_range(.004,.011),soil)
			dust.append([one,float(SLITS[i][1])+rng.randf()*.7,Vector3(rng.randf_range(-.8,.8),LID-.03,float(SLITS[i][0])+rng.randf_range(-.01,.01))])
	# 등 둘. 마주 보는 얼굴에 틈의 빛이 한 줄씩 걸린다.
	for x: float in [1.5,-1.5]:
		var one := stage.bulb(O+Vector3(x,2.3,.23),Color(1.,.76,.48),15.,6.,true)
		one.shadow_bias = .015
		lamps.append(one)

func below() -> void:
	var m := cast("mother",O,0.)
	m.bend = {"Head":[[0.,Vector3(0,52,0)],[HER+2.2,Vector3(0,52,0)],[HER+3.4,Vector3(-10,66,0)],[HIM+3.,Vector3(-10,66,0)],[HIM+5.,Vector3(0,40,0)]]}
	var c := cast("child",O,0.)
	c.bend = {"Head":[[0.,Vector3(0,-6,0)],[HIM+.9,Vector3(0,-6,0)],[HIM+1.9,Vector3(0,-64,0)]]}
	# 구덩이 가에서 굽어보는 경찰
	var f := cast("officer",O+Vector3(-.10,.62,-.74),0.)
	f.sink = [[0.,Vector3(0,-.46,-.05)],[6.,Vector3(0,-.46,-.05)],[7.,Vector3.ZERO]]
	f.bend = {"spine_01":[[0.,Vector3(30,0,0)],[5.9,Vector3(34,0,0)],[6.9,Vector3(8,0,0)]],"spine_03":[[0.,Vector3(24,0,0)],[5.9,Vector3(24,0,0)],[6.9,Vector3(6,0,0)]],"Head":[[0.,Vector3(22,0,6)],[5.4,Vector3(22,0,6)],[6.,Vector3(6,40,0)]]}
	say(3.6,5.1,"officer","어. 눈 떴는데요.")
	say(5.7,6.6,"boss","괜찮아.")
	say(HIM+2.4,HIM+4.2,"child","아빠. 여기 터널이야?")
	say(HIM+5.4,HIM+6.8,"father","…응. 터널이야.")
	say(HIM+7.8,HIM+9.,"child","숨 참기 해?")
	say(HIM+9.8,HIM+11.2,"father","…응. 숨 참기.")

## 누운 눈. 위 → 아내 → 아들
func wake(t: float,_k: float) -> Dictionary:
	var eye := O+Vector3(0,.17,0)
	var way := Vector3(-.03,1.,-.24).lerp(Vector3(.03,1.,.10),fade(t,6.4,1.6))
	way = way.slerp(Vector3(-.96,.16,-.02),fade(t,HER,1.5))
	if t>HIM-1.:
		way = Vector3(-.96,.16,-.02).slerp(Vector3(.05,1.,.05).normalized(),fade(t,HIM-.5,1.)).slerp(Vector3(.98,.05,-.02).normalized(),fade(t,HIM+.3,1.1))
	# 눈꺼풀. 한 번 감겼다가 뜬다.
	var lids := 1.-fade(t,2.1,1.1)*(1.-.8*exp(-pow((t-3.3)/.12,2.)))
	return {"eye":eye,"to":eye+way*.42,"fov":58.,"blur":0.,"shake":.35,"up":AWAKE,"dark":maxf(lids,float(t>=LAST+.06))}

# ---------------------------------------------------------------- 위
func upstairs() -> void:
	var g := cast("guest_girl",EAR,90.)
	g.bend = {"Head":[[0.,Vector3(0,0,14)]]}
	var tapping := func(t: float) -> Vector3:
		return upright("guest_girl",EAR+Vector3(.17,.055-.045*taps(t),-.02))
	g.hold.r = [[CUT-1.,length,.01,tapping]]
	g.grip.r = [[0.,.75]]
	var d := cast("guest_young",Vector3(-11.42,0,-16.35),-90.)
	feet(d,0.,Vector3(-11.42,0,-16.35),-90.,.09)
	d.path = [[0.,Vector3(-11.42,0,-16.35),-90.],[WALK-.02,Vector3(-11.42,0,-16.35),-90.],[WALK,Vector3(-8.6,0,-14.0),74.],[WALK+13.5,Vector3(6.6,0,-9.6),74.]]
	var m := cast("guest_lady",Vector3(-11.35,0,-15.45),-104.)
	feet(m,0.,Vector3(-11.35,0,-15.45),-104.,.07)
	m.path = [[0.,Vector3(-11.35,0,-15.45),-104.],[WALK-.02,Vector3(-11.35,0,-15.45),-104.],[WALK,Vector3(-8.2,0,-12.9),74.],[WALK+13.5,Vector3(7.,0,-8.5),74.]]
	g.path = [[0.,EAR,90.],[WALK-.02,EAR,90.],[WALK,Vector3(-8.3,0,-13.45),74.],[WALK+13.5,Vector3(6.8,0,-9.05),74.]]
	for one: HareStoryActing in [d,m,g]:
		one.clips = [[-1.,"Idle_Loop",.2,1.,.1],[WALK,"Walk_Loop",.0 if one==d else .37,.86 if one!=g else 1.15,.01]]
		one.plant = [[0.,1.],[WALK-.02,1.],[WALK,0.]]
	var s := cast("staff",DESK,90.,"Idle_Loop",.3)
	feet(s,0.,DESK,90.,.07)
	s.path = [[0.,DESK,90.],[CUT-.1,Vector3(-11.75,0,-17.25),70.],[length,Vector3(-11.75,0,-17.25),70.]]
	s.plant = [[0.,0.],[CUT,0.]]
	# 꽃병 옆의 정원사. 지나가는 아이 쪽으로 고개만 따라간다.
	var b := cast("boss",Vector3(-1.15,0,-12.75),62.)
	b.look = [[WALK+3.,99.,1.2,func(_t: float) -> Vector3: return spot("guest_girl")]]
	say(CUT+1.7,CUT+3.5,"guest_girl","아빠, 밑에서 소리 나.")
	say(CUT+5.,CUT+6.1,"staff","배관입니다.")
	say(CUT+7.6,CUT+9.,"staff","세 분이시죠?")
	say(CUT+9.8,CUT+11.2,"guest_young","네. 셋이요.")
	say(CUT+16.,CUT+16.9,"guest_young","가자.")

func taps(t: float) -> float:
	return maxf(exp(-pow((t-CUT-13.02)/.07,2.)),exp(-pow((t-CUT-13.34)/.07,2.)))

func ear(t: float,_k: float) -> Dictionary:
	# 아들의 얼굴과 같은 구도로 시작해 바로 선다.
	var turn := fade(t,CUT+3.6,3.2)
	var eye := Vector3(EAR.x+.50,.10,EAR.z-.03).lerp(Vector3(EAR.x+1.05,.13,EAR.z+.22),turn)
	return {"eye":eye,"to":Vector3(EAR.x,.09,EAR.z-.02).lerp(Vector3(EAR.x,.30,EAR.z+.12),turn),"fov":44.,"blur":0.,"shake":.12,"up":AWAKE.slerp(Vector3.UP,turn)}

func gone(t: float,_k: float) -> Dictionary:
	return {"eye":Vector3(-11.2,.34,-13.5),"to":Vector3(-4.,.92,-12.35),"fov":42.,"blur":0.,"shake":.08,"dark":float(t>length-.1)}

# ---------------------------------------------------------------- 매 순간
## 누인 몸의 손이 갈 자리를 서 있을 때의 자리로 바꾼다.
var laid := {}
func upright(who: String,at: Vector3) -> Vector3:
	if not laid.has(who):
		return at
	return laid[who][0]*((laid[who][1] as Transform3D).affine_inverse()*at)

## 자세를 잡은 몸을 통째로 눕힌다. 머리가 at 에 온다.
func lay(who: String,turn: Basis,at: Vector3) -> void:
	var one: HareStoryPerson = people[who].person
	var stood := one.global_transform
	one.global_transform = Transform3D(turn.scaled_local(Vector3.ONE*float(HareStoryPerson.LOOKS[who].tall)),at)
	one.global_position += at-spot(who)
	laid[who] = [stood,one.global_transform]

func act(t: float) -> void:
	var low := t<CUT
	if above.is_empty():
		for one in foyer.find_children("*","WorldEnvironment",true,false):
			air = (one as WorldEnvironment).environment
			fill = air.ambient_light_energy
		above = foyer.find_children("*","DirectionalLight3D",true,false)
	for one: Node3D in above:
		one.visible = not low
	air.ambient_light_energy = .06 if low else fill
	air.background_mode = Environment.BG_COLOR if low else Environment.BG_SKY
	air.background_color = Color.BLACK
	pit.visible = low
	for one in lamps:
		one.visible = low
	for name_: String in people:
		people[name_].person.visible = (name_ in ["mother","child"] or name_=="officer" and t<SHUT+1.5) if low else not name_ in ["mother","child","officer"]
	pose_all(t)
	if low:
		var flat := Basis(Vector3.RIGHT,Vector3(0,0,-1),Vector3.UP)
		lay("mother",flat,O+Vector3(-.46,.10,.02))
		lay("child",flat,O+Vector3(.40,.10,.02))
		# 참는 동안은 눈을 감지 않는다. 빛이 꺼질 때까지 본다.
		if t>HIM+11.4:
			people.child.person.face(0.,0.)
	elif t<WALK:
		lay("guest_girl",Basis(Vector3.DOWN,Vector3(0,0,-1),Vector3.RIGHT),EAR)
	var home: Vector3 = plank.get_meta("home")
	plank.position = home+Vector3(0,.034,-.42).lerp(Vector3.ZERO,fade(t,SHUT-.7,1.2))
	for row: Array in lumps:
		var k: float = t-row[1]
		var one: MeshInstance3D = row[0]
		one.visible = k>-.3
		one.position = (row[2] as Vector3)+Vector3(0,4.9*k*k if k<0. else 0.,0)
	for row: Array in dust:
		var k: float = t-row[1]
		var one: MeshInstance3D = row[0]
		one.visible = k>0. and k<.33
		one.position = (row[2] as Vector3)-Vector3(0,4.9*k*k,0)
