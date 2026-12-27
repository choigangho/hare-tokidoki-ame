extends HareStoryTroupe
## 신사. 뿌리 틈에 댄 눈에서 한 번도 나가지 않는다. 자르지 않는다.
## 누구의 눈: 숨어 있는 그. 기억에 남을 것: 붙잡힌 아내가 틈 속의 눈을 알아보고 "아무도 없어요"라고 한다.
## 안 보여 주는 것: 구덩이 속. 아무도 까닭을 말하지 않는다. 일하는 사람들은 내일 조식 이야기를 한다.
## 사장은 정원에서와 똑같은 말을 하고 똑같이 두 번 토닥인다. 자르는 때: 불이 다 꺼지고 참던 숨이 터질 때.
## 아내가 뛰어나온 뒤로 불이 꺼지기 전까지 W 나 E 를 누르면 뛰어나간 것이다. finished("run"), 끝까지 숨으면 finished("hide").
const RUSH := 25.
const HELD := 29.4
const SEEN := 37.8
const DOWN := 50.6
const FIRST_DIG := 53.4
const LAST_DIG := 63.4
const PAT := 68.6
const OFF := 73.6
const END := 79.
const GLOW := .55
var shrine := HareShrine.new()
var tools: Array[Node3D] = []
var clods: Array[MeshInstance3D] = []
var small: Node3D
## 던진 흙 [조각, 떨어지는 때, 등에 붙는 자리]
var dirt: Array[Array] = []
var power: Array[float] = []
## 일꾼마다 [이름, 자리, 흙더미 쪽 각도, 구덩이 쪽 각도, 첫 삽, 한 삽의 길이]
const CREW := [["officer",Vector3(.95,0,1.42),118.,226.,FIRST_DIG,2.9],["staff",Vector3(1.42,0,-1.18),58.,-52.,FIRST_DIG+.9,2.7]]

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.66,.60,.62),GLOW)
	add_child(shrine)
	for one in shrine.lights:
		power.append(one.light_energy*1.7)
	length = END
	var tool := HareBodyShovel.new()
	for i in 2:
		tools.append(tool.build())
		add_child(tools[i])
		clods.append(stage.box(Vector3.ZERO,Vector3(.17,.10,.15),stage.plain(Color(.17,.11,.07),1.)))
	tool.free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 2:
		for from: float in digs(i):
			for k in 14:
				var one := stage.box(Vector3.ZERO,Vector3(1.2,.8,1.)*dice.randf_range(.04,.10),stage.plain(Color(.20,.12,.07),1.),dice.randf()*TAU)
				dirt.append([one,from+CREW[i][5]*.74+dice.randf_range(-.05,.12),Vector3(dice.randf_range(-.17,.17),dice.randf_range(-.10,.26),dice.randf_range(.07,.13)),i])
	for i in 2:
		worker(i)
	fetch_child()
	old_man()
	wife()
	catch_her()
	say(1.6,3.3,"officer","내일 조식 몇 시부터지?")
	say(3.7,5.4,"staff","조식이요? 여섯 시 반이요.")
	say(5.8,7.4,"officer","오믈렛은 줄 서던데.")
	say(8.,9.7,"staff","아침 일찍 가면 줄 없어요.")
	say(10.8,12.2,"staff","살살. 애 깨요.")
	say(18.4,20.,"staff","사장님, 애 아버지는요?")
	say(21.6,23.8,"boss","올 거야. 다들 와.")
	say(RUSH+1.4,RUSH+2.8,"mother","하루야!")
	say(HELD+.3,HELD+1.5,"officer","어어, 잠깐만요.")
	say(33.8,36.2,"boss","셋을 같이 묻으면 괜찮아.")
	say(SEEN+1.8,SEEN+3.3,"officer","저기 누구 있어요?")
	say(SEEN+5.2,SEEN+7.,"mother","…아무도 없어요.")
	say(SEEN+7.2,SEEN+8.6,"mother","저 혼자 왔어요.")
	say(47.,48.8,"mother","애 옆에 갈게요.")
	say(PAT+1.8,PAT+3.6,"officer","이따 조식 때 봐.")
	say(PAT+3.8,PAT+4.6,"staff","네.")
	shots = [[0.,peep]]
	var here := "res://story/scenes/shrine/sound/"
	cues = [[0.,here+"den.ogg",-10.],[30.,here+"den.ogg",-10.],[60.,here+"den.ogg",-10.],[0.,here+"breath.ogg",-3.],[10.,here+"pull.ogg",-3.],[12.9,here+"drop.ogg",0.],[17.85,here+"shoe.ogg",0.],
		[HELD,"cloth",1.],[HELD+.5,"cloth",1.],[HELD+1.3,"cloth",0.],[HELD+2.2,"cloth",-1.],[HELD+3.2,"cloth",-2.],[DOWN+1.8,here+"drop.ogg",-5.],[PAT,"pat",0.],[OFF,here+"off.ogg",0.],[OFF+1.1,here+"off.ogg",1.],[OFF+4.4,here+"burst.ogg",2.]]
	for i in 2:
		for t: float in digs(i):
			var at: Vector3 = CREW[i][1]
			cues.append([t+.42,here+"stab%d.ogg" % (int(t*3.)%2),0.,at])
			cues.append([t+CREW[i][5]*.60,here+"soil%d.ogg" % (int(t*5.)%2),1.,Vector3.ZERO])
	for k in 8:
		cues.append([RUSH+.1+k*.30,"step_dirt",-4.+k*.9])
	for k in 9:
		cues.append([28.6+k*.62,"step_dirt",-9.+k*.7])
	for k in 5:
		cues.append([64.4+k*.5,"step_dirt",-6.])

## 뛰어나갈 수 있는 동안. 눌려 있던 키가 아니라 새로 누른 것만 받는다.
var pressed := true
func _process(delta: float) -> void:
	super(delta)
	var push := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_E) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)<-.6 or Input.is_joy_button_pressed(0,JOY_BUTTON_X)
	if push and not pressed and not over and now>RUSH+1. and now<OFF:
		over = true
		finished.emit("run")
	pressed = push

func done() -> void:
	finished.emit("hide")

func digs(i: int) -> Array:
	var out := []
	var t: float = CREW[i][4]
	while t<LAST_DIG-CREW[i][5]:
		out.append(t)
		t += CREW[i][5]
	return out

# 한 삽: 찌르고, 뜨고, 몸을 돌려 던지고, 돌아온다. 삽 끝과 자루 끝은 몸 기준 자리다.
const STROKE := [[0.,Vector3(.02,.42,.86),Vector3(-.10,1.04,.16)],[.12,Vector3(.02,.13,1.0),Vector3(-.10,1.02,.30)],[.22,Vector3(.02,.07,1.04),Vector3(-.10,.86,.26)],[.40,Vector3(.04,.52,.95),Vector3(-.12,.90,.10)],[.54,Vector3(.0,.55,1.0),Vector3(-.10,.95,.12)],[.62,Vector3(-.02,.50,1.22),Vector3(-.08,1.02,.32)],[.78,Vector3(.02,.42,1.0),Vector3(-.10,1.02,.20)],[1.,Vector3(.02,.42,.86),Vector3(-.10,1.04,.16)]]
const REST := [Vector3(.05,.02,.52),Vector3(.02,1.12,.30)]

func stroke(i: int,t: float) -> float:
	for from: float in digs(i):
		if t>=from and t<from+CREW[i][5]:
			return (t-from)/CREW[i][5]
	return -1.

func shaft(i: int,t: float) -> Array:
	var k := stroke(i,t)
	if k<0.:
		var next := 0.
		for from: float in digs(i):
			next = maxf(next,1.-fade(absf(from-t),0.,.5)) if from>t else next
		return [REST[0].lerp(STROKE[0][1],next),REST[1].lerp(STROKE[0][2],next)]
	var n := 0
	while n<STROKE.size()-2 and k>=STROKE[n+1][0]:
		n += 1
	var w := HareStoryActing.ease_in((k-STROKE[n][0])/(STROKE[n+1][0]-STROKE[n][0]))
	return [(STROKE[n][1] as Vector3).lerp(STROKE[n+1][1],w),(STROKE[n][2] as Vector3).lerp(STROKE[n+1][2],w)]

func on_shaft(i: int,t: float,along: float) -> Vector3:
	var pair := shaft(i,t)
	var a: HareStoryActing = people[CREW[i][0]]
	return a.place(t)*((pair[1] as Vector3).lerp(pair[0],along))

func worker(i: int) -> void:
	var name_: String = CREW[i][0]
	var at: Vector3 = CREW[i][1]
	var heap: float = CREW[i][2]
	var hole: float = CREW[i][3]
	var a := cast(name_,at,heap,"Idle_Loop",i*.8)
	a.plant = [[0.,1.]]
	a.path = [[0.,at,-20. if i==0 else 20.],[CREW[i][4]-1.,at,-20. if i==0 else 20.],[CREW[i][4]-.1,at,heap]]
	var low := []
	var chest := []
	for t: float in digs(i):
		var d: float = CREW[i][5]
		a.path.append_array([[t,at,heap],[t+d*.40,at,heap],[t+d*.58,at,hole],[t+d*.66,at,hole],[t+d*.94,at,heap]])
		low.append_array([[t,Vector3(14,0,0)],[t+d*.22,Vector3(40,0,0)],[t+d*.42,Vector3(24,0,0)],[t+d*.62,Vector3(20,0,0)],[t+d*.98,Vector3(14,0,0)]])
		chest.append_array([[t,Vector3(6,0,0)],[t+d*.22,Vector3(16,0,0)],[t+d*.42,Vector3(8,0,0)],[t+d*.98,Vector3(6,0,0)]])
	a.path.append_array([[LAST_DIG+.6,at,hole],[OFF-3.2,at,hole]])
	low.append([LAST_DIG+1.,Vector3(6,0,0)])
	a.bend = {"spine_01":low,"spine_03":chest}
	a.sink = [[0.,Vector3(0,-.03,0)]]
	# 두 발은 흙더미와 구덩이 사이를 보고 넓게 딛는다.
	var mid := rad_to_deg(lerp_angle(deg_to_rad(heap),deg_to_rad(hole),.5))
	feet(a,0.,at,mid,.17)
	a.hold.r = [[-1.,OFF-1.,.4,func(t: float) -> Vector3: return on_shaft(i,t,.08)]]
	a.hold.l = [[-1.,OFF-1.,.4,func(t: float) -> Vector3: return on_shaft(i,t,.52)]]
	a.grip.r = [[0.,.95]]
	a.grip.l = [[0.,.95]]

# 경찰이 아이의 두 손목을 끌어 구덩이에 넣고, 남은 신 한 짝을 집어 던진다.
const LIE := Vector3(-.95,.02,1.55)
func fetch_child() -> void:
	var c := cast("child",LIE,90.,"Death01",2.3)
	c.clips = [[-1.,"Death01",2.3,0.,.1]]
	small = shoe_of("child")
	var a: HareStoryActing = people.officer
	var home: Vector3 = CREW[0][1]
	var by := Vector3(-.15,0,1.45)
	a.clips = [[-1.,"Idle_Loop",0.,1.,.1],[7.6,"Walk_Loop",.2,.7,.3],[9.,"Idle_Loop",.3,1.,.3],[18.4,"Walk_Loop",.2,.7,.3],[19.9,"Idle_Loop",0.,1.,.3]]
	a.path = [[0.,home,-20.],[7.6,home,-20.],[8.,home,-92.],[9.2,by,-92.],[10.,by,-92.],[12.2,by+Vector3(.72,0,-.02),-92.,1],[13.4,by+Vector3(.72,0,-.02),-92.],[14.2,by+Vector3(.72,0,-.02),-60.],[15.4,by+Vector3(.10,0,.05),-60.,1],[18.2,by+Vector3(.10,0,.05),-80.],[18.6,by+Vector3(.10,0,.05),90.],[19.8,home,100.],[20.3,home,118.]]+a.path.slice(2)
	a.plant = [[7.5,1.],[7.7,0.],[9.1,0.],[9.3,1.],[18.3,1.],[18.5,0.],[19.8,0.],[20.1,1.]]
	var turn := Basis(Vector3.UP,deg_to_rad(-92.))
	for side: Array in [["l",.13],["r",-.13]]:
		var rows: Array = [[0.,home+Basis(Vector3.UP,deg_to_rad(-20.))*Vector3(side[1],0,0),-20.],[7.7,by+turn*Vector3(side[1],0,.02),-92.]]
		for k in 3:
			rows.append([10.55+k*.7+(.35 if side[0]=="r" else 0.),by+Vector3(.24*(k+1),0,-.02)+turn*Vector3(side[1],0,.02),-92.])
		rows.append([14.9 if side[0]=="l" else 14.55,by+Vector3(.10,0,.05)+turn*Vector3(side[1],0,.05),-75.])
		rows.append([18.45,home+Basis(Vector3.UP,deg_to_rad(172.))*Vector3(.17*signf(side[1]),0,0),172.])
		a.steps[side[0]] = rows
	var stoop := [[9.,Vector3(6,0,0)],[9.9,Vector3(52,0,0)],[12.4,Vector3(50,0,0)],[13.3,Vector3(10,0,0)],[15.2,Vector3(10,0,0)],[16.3,Vector3(62,0,0)],[16.7,Vector3(62,0,0)],[17.5,Vector3(8,0,0)]]
	a.bend.spine_01 = stoop+a.bend.spine_01
	a.bend.spine_03 = [[9.,Vector3.ZERO],[9.9,Vector3(18,0,0)],[12.4,Vector3(18,0,0)],[13.3,Vector3.ZERO],[15.2,Vector3.ZERO],[16.3,Vector3(20,0,0)],[17.5,Vector3.ZERO]]+a.bend.spine_03
	a.sink = [[9.,Vector3(0,-.03,0)],[9.9,Vector3(0,-.22,0)],[12.4,Vector3(0,-.20,0)],[13.2,Vector3(0,-.03,0)],[15.2,Vector3(0,-.03,0)],[16.3,Vector3(0,-.34,0)],[16.7,Vector3(0,-.34,0)],[17.5,Vector3(0,-.03,0)]]
	# 삽은 그동안 흙더미에 꽂아 둔다.
	var dig_r: Array = a.hold.r
	var dig_l: Array = a.hold.l
	a.hold.r = [[-1.,7.3,.3,dig_r[0][3]],[9.3,12.9,.4,func(_t: float) -> Vector3: return wrists(.05)],[15.6,17.7,.4,func(_t: float) -> Vector3: return shoe_at(_t)+Vector3(0,.06,0)],[19.8,OFF-1.,.4,dig_r[0][3]]]
	a.hold.l = [[-1.,7.3,.3,dig_l[0][3]],[9.3,12.9,.4,func(_t: float) -> Vector3: return wrists(-.05)],[19.8,OFF-1.,.4,dig_l[0][3]]]

func pulled(t: float) -> Vector3:
	# 한 걸음마다 조금씩 끌려오고, 턱에서 아래로 사라진다.
	var x := .76*HareStoryActing.ease_in((t-10.1)/2.1)
	var down := HareStoryActing.ease_in((t-12.5)/.5)
	return LIE+Vector3(x,-1.0*down,-1.0*HareStoryActing.ease_in((t-12.15)/.55))

func wrists(side: float) -> Vector3:
	var t := now_
	return pulled(minf(t,12.4))+Vector3(.98,.34,side)

func shoe_at(t: float) -> Vector3:
	var floor_ := Vector3(-.42,0,1.58)
	if t<16.6:
		return floor_
	var hand := (people.officer as HareStoryActing).spot("middle_01_r")
	if t<17.55:
		return floor_.lerp(hand-Vector3(0,.09,0),fade(t,16.6,.3))
	var k := (t-17.55)/.42
	return Vector3(-.10,.85,1.20).lerp(Vector3(-.2,-.8,.1),k)+Vector3(0,.35*sin(clampf(k,0.,1.)*PI),0)

# 노인: 비석 앞에 서 있다가, 붙잡힌 아내 앞으로 돌아와 서고, 다 메우면 앉아서 두 번 토닥인다.
const FACE_HER := Vector3(-1.14,0,1.92)
const KNEEL := Vector3(-.28,0,-1.02)
func old_man() -> void:
	var b := cast("boss",Vector3(-.95,0,-1.75),18.,"Idle_Loop",.4)
	b.clips = [[-1.,"Idle_Loop",.4,.7,.1],[28.4,"Walk_Loop",.1,.60,.5],[33.4,"Idle_Loop",0.,.7,.4],[62.5,"Walk_Loop",.1,.75,.4],[66.2,"Idle_Loop",0.,.4,.4],[71.6,"Walk_Loop",.2,.6,.6],[74.2,"Idle_Loop",.2,.7,.5]]
	b.path = [[28.4,Vector3(-.95,0,-1.75),18.],[29.,Vector3(-1.25,0,-1.5),-40.],[31.4,Vector3(-1.85,0,.2),-6.],[33.5,FACE_HER,60.,1],[45.6,FACE_HER,60.],[49.2,FACE_HER,60.],[50.2,FACE_HER+Vector3(-.25,0,.1),80.,1],[62.4,FACE_HER+Vector3(-.25,0,.1),80.],[62.9,FACE_HER+Vector3(-.3,0,-.1),190.],[65.3,Vector3(-1.45,0,-.6),160.],[66.2,KNEEL,8.,1],[71.4,KNEEL,8.],[71.9,KNEEL,-70.],[74.2,Vector3(-1.7,0,.2),-20.,1]]
	b.plant = [[28.3,1.],[28.6,0.],[33.3,0.],[33.7,1.],[49.6,1.],[62.4,1.],[62.7,0.],[66.1,0.],[66.4,1.],[71.5,1.],[71.8,0.],[74.1,0.],[74.4,1.]]
	feet(b,0.,Vector3(-.95,0,-1.75),18.,.09)
	feet(b,33.2,FACE_HER,60.,.09)
	feet(b,49.8,FACE_HER+Vector3(-.25,0,.1),80.,.09)
	feet(b,66.,KNEEL,8.,.12)
	feet(b,73.6,Vector3(-1.7,0,.2),-20.,.09)
	b.sink = [[66.3,Vector3.ZERO],[67.5,Vector3(0,-.42,-.10)],[70.2,Vector3(0,-.42,-.10)],[71.3,Vector3.ZERO]]
	b.bend = {"spine_01":[[33.,Vector3(5,0,0)],[34.2,Vector3(16,0,0)],[36.6,Vector3(16,0,0)],[37.7,Vector3(5,0,0)],[66.3,Vector3(5,0,0)],[67.5,Vector3(40,0,0)],[70.2,Vector3(40,0,0)],[71.3,Vector3(5,0,0)]],
		"spine_03":[[66.3,Vector3.ZERO],[67.5,Vector3(18,0,0)],[70.2,Vector3(18,0,0)],[71.3,Vector3.ZERO]]}
	b.look = [[0.,21.2,.4,func(_t: float) -> Vector3: return Vector3(0,-.6,0)],[21.6,24.6,.5,func(_t: float) -> Vector3: return spot("staff")],[RUSH+1.,63.8,.5,func(t: float) -> Vector3: return spot("mother") if t<DOWN+1. else Vector3(0,-.5,0)],[66.4,71.,.5,func(_t: float) -> Vector3: return Vector3(-.2,.1,.3)]]
	# 정원에서와 같은 손. 여기서는 손목이 구덩이 쪽으로 눕는다.
	for one: Array in [["l",1.],["r",-1.]]:
		b.hold[one[0]] = [[67.,70.,.5,func(t: float) -> Vector3: return KNEEL+Vector3(one[1]*.12,.34-.085*taps(t),.60)]]
		b.grip[one[0]] = [[0.,.4],[67.,.4],[67.4,.0],[70.2,.0],[70.8,.4]]

## 소리(pat)의 두 박자와 같은 0.44초 사이
func taps(t: float) -> float:
	return maxf(exp(-pow((t-PAT)/.10,2.)),exp(-pow((t-PAT-.44)/.10,2.)))

# 아내: 왼쪽 골목에서 뛰어나와 구덩이에 엎어지고, 끌려 일어나고, 틈을 본다. 마지막에는 제 발로 내려간다.
const PIT_AT := Vector3(-.35,-1.,.20)
const EDGE := Vector3(-.34,0,1.18)
## 끌려 나와 붙들려 서는 자리. 틈에 한 걸음 더 가깝다.
const STAND := Vector3(-.48,0,2.36)
func wife() -> void:
	var m := cast("mother",Vector3(-5.6,0,3.6),112.,"Jog_Fwd_Loop",.1)
	m.clips = [[-1.,"Jog_Fwd_Loop",.1,1.05,.1],[RUSH+2.4,"Idle_Loop",0.,.5,.3],[DOWN-.3,"Walk_Loop",.2,.8,.3],[DOWN+1.6,"Idle_Loop",0.,.5,.3]]
	m.path = [[RUSH,Vector3(-5.6,0,3.6),112.],[RUSH+2.2,EDGE+Vector3(-.18,0,.12),114.],[RUSH+2.6,EDGE,176.,1],[HELD+.3,EDGE,176.],[HELD+1.,EDGE.lerp(STAND,.35),168.],[HELD+1.4,EDGE.lerp(STAND,.45),172.],[HELD+2.2,STAND,160.,1],[33.4,STAND,160.],[34.4,STAND,-100.,1],[SEEN-.9,STAND,-100.],[SEEN+.4,STAND,-12.,1],[46.2,STAND,-12.],[47.2,STAND,-80.,1],[DOWN-1.,STAND,-80.],[DOWN-.3,STAND,-180.,1],[DOWN+1.4,EDGE+Vector3(.02,0,-.30),-180.],[DOWN+1.9,PIT_AT,-180.],[99.,PIT_AT,-180.]]
	m.plant = [[0.,0.],[RUSH+2.2,0.],[RUSH+2.6,1.],[DOWN-.5,1.],[DOWN-.3,0.]]
	feet(m,0.,EDGE,176.,.12)
	feet(m,HELD+.7,EDGE.lerp(STAND,.45),168.,.12)
	feet(m,HELD+1.7,STAND,160.,.10)
	feet(m,34.,STAND,-100.,.07)
	feet(m,SEEN,STAND,-12.,.07)
	feet(m,46.8,STAND,-80.,.07)
	feet(m,DOWN-.7,STAND,-180.,.07)
	# 구덩이 안에 무릎을 꿇고 앉아 흙을 그대로 맞다가, 천천히 눕는다.
	m.sink = [[RUSH+2.3,Vector3.ZERO],[RUSH+2.9,Vector3(0,-.44,0)],[HELD+.2,Vector3(0,-.44,0)],[HELD+1.,Vector3(0,-.12,0)],[HELD+2.2,Vector3.ZERO],[DOWN+1.7,Vector3.ZERO],[DOWN+2.4,Vector3(0,-.16,0)],[FIRST_DIG+5.6,Vector3(0,-.18,0)],[FIRST_DIG+7.4,Vector3(0,-1.,0)]]
	m.bend = {"spine_01":[[RUSH+2.2,Vector3(8,0,0)],[RUSH+2.8,Vector3(58,0,0)],[HELD,Vector3(58,0,0)],[HELD+.5,Vector3(44,0,0)],[HELD+1.,Vector3(34,12,0)],[HELD+1.4,Vector3(42,-6,0)],[HELD+1.9,Vector3(20,-14,0)],[HELD+2.5,Vector3(34,8,0)],[HELD+3.2,Vector3(14,0,0)],[HELD+4.2,Vector3(10,0,0)],[37.,Vector3(10,0,0)],[SEEN+.4,Vector3(3,0,0)],[DOWN+1.4,Vector3(3,0,0)],[DOWN+2.4,Vector3(16,0,0)],[FIRST_DIG+5.6,Vector3(22,0,0)],[FIRST_DIG+7.,Vector3(60,0,0)]],
		"Head":[[SEEN+3.4,Vector3.ZERO],[SEEN+3.8,Vector3(0,13,0)],[SEEN+4.2,Vector3(0,-13,0)],[SEEN+4.6,Vector3(0,9,0)],[SEEN+5.,Vector3.ZERO]]}
	m.look = [[RUSH,33.8,.3,func(_t: float) -> Vector3: return Vector3(-.2,-.8,.2)],[34.2,37.2,.4,func(_t: float) -> Vector3: return spot("boss")],
		# 틈 속의 눈. 묻는 소리가 나도 한참 거두지 않는다. 고개를 아주 조금 젓는다.
		[SEEN-.4,SEEN+5.2,.5,func(_t: float) -> Vector3: return HareShrine.PEEP],[SEEN+5.4,46.6,.4,func(_t: float) -> Vector3: return spot("officer")],[47.,DOWN-.8,.4,func(_t: float) -> Vector3: return spot("boss")],[DOWN-.5,99.,.4,func(_t: float) -> Vector3: return Vector3(.3,-1.,.1)]]
	m.hold.l = [[RUSH+2.3,HELD+.1,.35,func(t: float) -> Vector3: return Vector3(-.25,-.38+.05*sin(t*9.),.55)]]
	m.hold.r = [[HELD+.4,HELD+2.3,.3,func(_t: float) -> Vector3: return Vector3(-.95,.95,1.25)],[RUSH+2.3,HELD+.1,.35,func(t: float) -> Vector3: return Vector3(-.62,-.36+.05*sin(t*8.+1.),.55)]]

# 경찰이 삽을 놓고 뒤에서 두 팔을 잡는다.
func catch_her() -> void:
	var a: HareStoryActing = people.officer
	var home: Vector3 = CREW[0][1]
	var from := Vector3(.05,0,1.86)
	var by := STAND+Vector3(.49,0,.22)
	var free := HELD-1.
	a.clips.append_array([[free,"Walk_Loop",.2,1.1,.2],[HELD,"Idle_Loop",.3,.8,.3],[DOWN+.6,"Walk_Loop",.2,.7,.3],[DOWN+2.,"Idle_Loop",0.,1.,.3]])
	var later: Array = a.path.filter(func(row: Array) -> bool: return row[0]>FIRST_DIG-.2)
	a.path = a.path.filter(func(row: Array) -> bool: return row[0]<=21.)+[[free,home,118.],[HELD,from,-104.,1],[HELD+.3,from,-104.],[HELD+1.,from.lerp(by,.35),-112.],[HELD+1.4,from.lerp(by,.45),-108.],[HELD+2.2,by,-104.,1],[SEEN+1.4,by,-104.],[SEEN+2.2,by,-60.],[SEEN+7.,by,-60.],[SEEN+7.8,by,-104.],[DOWN+.6,by,-104.],[DOWN+1.,by,60.],[DOWN+2.,home,80.],[DOWN+2.6,home,118.]]+later
	a.plant.append_array([[free-.1,1.],[free+.1,0.],[HELD-.1,0.],[HELD+.2,1.],[DOWN+.5,1.],[DOWN+.7,0.],[DOWN+1.9,0.],[DOWN+2.2,1.]])
	feet(a,HELD-.1,from,-104.,.17)
	feet(a,HELD+.6,from.lerp(by,.5),-108.,.20)
	feet(a,HELD+1.6,by,-104.,.17)
	feet(a,DOWN+2.,home,172.,.17)
	a.bend.spine_01 = a.bend.spine_01.filter(func(row: Array) -> bool: return row[0]<24.)+[[HELD-.4,Vector3(8,0,0)],[HELD+.2,Vector3(26,0,0)],[HELD+.9,Vector3(-12,0,0)],[HELD+1.3,Vector3(2,0,0)],[HELD+1.7,Vector3(-10,0,0)],[HELD+2.3,Vector3(8,8,0)],[HELD+3.2,Vector3(12,0,0)],[DOWN,Vector3(9,0,0)]]+a.bend.spine_01.filter(func(row: Array) -> bool: return row[0]>FIRST_DIG-.2)
	a.look.append_array([[RUSH+1.,HELD+6.,.3,func(_t: float) -> Vector3: return spot("mother")],[SEEN+1.4,SEEN+7.,.4,func(_t: float) -> Vector3: return HareShrine.PEEP],[SEEN+7.4,DOWN+.6,.4,func(_t: float) -> Vector3: return spot("mother")]])
	var work: Array = [a.hold.r[-1][3],a.hold.l[-1][3]]
	a.hold.r[-1][1] = free-.2
	a.hold.l[-1][1] = free-.2
	a.hold.r.append_array([[HELD-.2,DOWN-.7,.3,func(_t: float) -> Vector3: return spot("mother","lowerarm_l")+Vector3(.05,.05,.05)],[FIRST_DIG-1.6,OFF-1.,.5,work[0]]])
	a.hold.l.append_array([[HELD-.2,DOWN-.7,.3,func(_t: float) -> Vector3: return spot("mother","upperarm_r")+Vector3(.04,.06,.06)],[FIRST_DIG-1.6,OFF-1.,.5,work[1]]])

var now_ := 0.

# 뿌리 틈에 댄 눈. 숨에 따라 조금 오르내린다. 무서울수록 틈에 바짝 붙고, 보는 데가 좁아진다. 눈이 마주치면 멎는다.
## [때, 보는 자리, 화각, 틈에 붙은 정도]. 다음 줄로 넘어가는 데 1.3초가 걸린다.
const GAZE := [[-9.,Vector3(.35,.72,.6),29.,0.],[8.4,Vector3(-.30,.52,1.5),19.,.3],[13.2,Vector3(-.05,.55,1.4),17.,.4],[18.4,Vector3(.1,.95,-.6),21.,1.],
	[RUSH-.9,Vector3(-1.5,.75,1.6),33.,1.],[RUSH+1.8,Vector3(-.35,.55,1.3),18.,1.],[HELD+.2,Vector3(-.25,.85,1.9),19.,1.],[31.4,Vector3(-.60,1.05,2.1),20.,1.],[SEEN-.5,Vector3(-.40,1.28,2.36),12.5,1.],[SEEN+1.8,Vector3(-.28,1.24,2.36),14.5,1.],[46.6,Vector3(-.55,1.02,2.1),20.,1.],
	[DOWN-.3,Vector3(-.15,.62,1.),19.,1.],[FIRST_DIG-.6,Vector3(-.02,.36,.3),12.5,1.],[LAST_DIG-.6,Vector3(-.05,.60,-.3),18.,1.],[PAT-1.8,Vector3(-.22,.38,-.7),12.,1.],[PAT+1.4,Vector3(.05,.75,0.),23.,.8]]
func peep(t: float,_k: float) -> Dictionary:
	var to: Vector3 = GAZE[0][1]
	var fov: float = GAZE[0][2]
	var near: float = GAZE[0][3]
	for row: Array in GAZE.slice(1):
		var w := HareStoryActing.ease_in((t-row[0])/1.3)
		to = to.lerp(row[1],w)
		fov = lerpf(fov,row[2],w)
		near = lerpf(near,row[3],w)
	var held := fade(t,SEEN-.4,.5)-fade(t,SEEN+9.,2.)
	var fast := fade(t,RUSH+1.,1.)-.6*fade(t,FIRST_DIG+2.,8.)
	var breath := sin(t*2.35+fast*sin(t*.9))*(1.-held)*(1.+fast)
	var eye := HareShrine.PEEP+Vector3(.03-.03*near,-.02+.007*breath,-.34*near)
	return {"eye":eye,"to":to+Vector3(0,.02*breath,0),"fov":fov,"blur":0.,"shake":.10+.12*fast*(1.-held),"dark":maxf(1.-fade(t,.2,1.4),float(t>length-.08))}

func act(t: float) -> void:
	now_ = t
	shrine.bars.visible = true
	pose_all(t)
	var c: HareStoryActing = people.child
	c.person.visible = t<13.2
	if c.person.visible:
		# 등을 대고 누워 두 손목이 끌린다. 머리가 경찰 쪽(+X)
		var at := pulled(t)
		var up := (fade(t,9.7,.4)-fade(t,12.5,.3))*deg_to_rad(11.)
		c.person.transform = Transform3D((Basis(Vector3.UP,-PI*.5)*Basis(Vector3.RIGHT,up)).scaled(Vector3.ONE*c.person.scale.x),at)
		if t>9.6 and t<12.7:
			for side: String in ["l","r"]:
				c.reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,wrists(-.05 if side=="l" else .05)+Vector3(-.04,-.03,0),fade(t,9.6,.4))
			c.bones.force_update_all_bone_transforms()
	small.visible = t>11. and t<18.
	small.transform = Transform3D(Basis(Vector3.UP,1.1)*Basis(Vector3.BACK,.0 if t>16.7 else 1.35)*Basis(Vector3.RIGHT,maxf(t-17.55,0.)*9.),shoe_at(t)+Vector3(0,.0 if t>16.7 else .04,0)).scaled_local(Vector3.ONE*.66)
	for i in 2:
		var pair := shaft(i,t)
		var on: Transform3D = (people[CREW[i][0]] as HareStoryActing).place(t)
		var low: Vector3 = on*pair[0]
		var high: Vector3 = on*pair[1]
		if i==0 and (t>7.2 and t<20. or t>HELD-1.2 and t<FIRST_DIG-1.2):
			low = Vector3(1.95,.30,.95)
			high = Vector3(2.12,1.36,1.10)
		var y := (high-low).normalized()
		var z := (Vector3.UP-y*y.y).normalized()
		tools[i].global_transform = Transform3D(Basis(y.cross(z),y,z),low)
		var k := stroke(i,t)
		clods[i].visible = k>.20 and k<.74
		var fly := clampf((k-.60)/.14,0.,1.)
		clods[i].position = (low+y*.14+z*.05).lerp(Vector3(.35 if i==0 else .5,-.7*(1.-shrine.fill),.2 if i==0 else -.2),fly)+Vector3(0,.16*sin(fly*PI),0)
		# 앉아 있는 동안은 등에 떨어진다.
		if t<FIRST_DIG+6.5:
			clods[i].position = (low+y*.14+z*.05).lerp(spot("mother","spine_03")+Vector3(0,.16,.05),fly)+Vector3(0,.22*sin(fly*PI),0)
		clods[i].rotation = Vector3(fly*2.,i,fly)
	var back := spot("mother","spine_03")
	for row: Array in dirt:
		var one: MeshInstance3D = row[0]
		var since: float = t-row[1]
		one.visible = since>0. and t<FIRST_DIG+7.6 and (row[1]<FIRST_DIG+6. or since<.5)
		# 절반은 등에 얹혀 남고 절반은 흘러내린다.
		var slip := 0. if int(row[2].x*1000.)%2==0 else 1.9*since*since
		one.position = back+row[2]+Vector3(row[2].x*.8*minf(since,.4)*signf(slip),-slip,.05*signf(slip))
	shrine.fill = .92*pow(clampf((t-FIRST_DIG-1.5)/(LAST_DIG-FIRST_DIG-1.5),0.,1.),.6)+.08*fade(t,LAST_DIG,3.)
	# 돌등부터 하나씩, 작업등이 마지막이다.
	for i in power.size():
		var out: float = [OFF-1.6,OFF-.9,OFF,OFF+1.1,OFF+1.1][i]
		shrine.lights[i].light_energy = power[i]*(1.-float(t>=out))*(1.+.05*sin(t*7.+i*2.)*float(i<3))
	stage.get_child(0).environment.ambient_light_energy = lerpf(GLOW,.012,fade(t,OFF+1.05,.1))
	people.mother.person.visible = t>RUSH-.1 and t<FIRST_DIG+7.6
	for name_ in ["officer","staff","boss"]:
		people[name_].person.visible = t<OFF+1.1
