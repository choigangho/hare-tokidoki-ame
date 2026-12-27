extends HareStoryTroupe
## 신사. 뿌리 틈에 댄 눈에서 한 번도 나가지 않는다. 자르지 않는다.
## 누구의 눈: 숨어 있는 그. 기억에 남을 것: 붙잡힌 아내가 틈 속의 눈을 알아보고 "아무도 없어요"라고 한다.
## 안 보여 주는 것: 구덩이 속. 아무도 까닭을 말하지 않는다. 일하는 사람들은 내일 조식 이야기를 한다.
## 사장은 정원에서와 똑같은 말을 하고 똑같이 두 번 토닥인다. 자르는 때: 불이 다 꺼지고 참던 숨이 터질 때.
## 아내가 뛰어나온 뒤로 불이 꺼지기 전까지 W 나 E 를 누르면 뛰어나간 것이다. finished("run"), 끝까지 숨으면 finished("hide").
const RUSH := 31.
const HELD := 35.4
const SEEN := 46.5
const DOWN := 61.
const FIRST_DIG := 65.
const LAST_DIG := 85.
const PAT := 90.2
const OFF := 97.
const END := 104.
var shrine := HareShrine.new()
var tools: Array[Node3D] = []
var clods: Array[MeshInstance3D] = []
var small: Node3D
var power: Array[float] = []
## 일꾼마다 [이름, 자리, 흙더미 쪽 각도, 구덩이 쪽 각도, 첫 삽, 한 삽의 길이]
const CREW := [["officer",Vector3(.95,0,1.42),118.,226.,FIRST_DIG,3.5],["staff",Vector3(1.42,0,-1.18),58.,-52.,FIRST_DIG+.9,3.2]]

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.62,.58,.66),.32)
	add_child(shrine)
	for one in shrine.lights:
		power.append(one.light_energy)
	length = END
	var tool := HareBodyShovel.new()
	for i in 2:
		tools.append(tool.build())
		add_child(tools[i])
		clods.append(stage.box(Vector3.ZERO,Vector3(.17,.10,.15),stage.plain(Color(.17,.11,.07),1.)))
	tool.free()
	for i in 2:
		worker(i)
	fetch_child()
	old_man()
	wife()
	catch_her()
	say(2.6,4.4,"officer","조식 몇 시부터랬지?")
	say(5.,6.3,"staff","여섯 시 반이요.")
	say(7.,8.8,"officer","오믈렛은 줄 서던데.")
	say(9.5,11.3,"staff","일찍 가면 금방 줘요.")
	say(14.8,16.2,"staff","살살. 애 깨요.")
	say(24.6,26.2,"staff","사장님, 애 아버지는요?")
	say(27.4,29.6,"boss","올 거야. 다들 와.")
	say(RUSH+1.4,RUSH+2.8,"mother","하루야!")
	say(HELD+.3,HELD+1.5,"officer","어어, 잠깐만요.")
	say(42.4,44.8,"boss","셋을 같이 묻으면 괜찮아.")
	say(SEEN+1.8,SEEN+3.3,"officer","저기 누구 있어요?")
	say(SEEN+5.2,SEEN+7.,"mother","…아무도 없어요.")
	say(SEEN+7.8,SEEN+9.3,"mother","저 혼자 왔어요.")
	say(57.4,59.2,"mother","애 옆에 갈게요.")
	say(92.2,94.,"officer","여섯 시 반에 로비에서 봐.")
	say(94.6,95.5,"staff","네.")
	shots = [[0.,peep]]
	var here := "res://story/scenes/shrine/sound/"
	cues = [[0.,here+"den.ogg",-10.],[30.,here+"den.ogg",-10.],[60.,here+"den.ogg",-10.],[90.,here+"den.ogg",-10.],[0.,here+"breath.ogg",-3.],[14.2,here+"pull.ogg",-3.],[17.1,here+"drop.ogg",0.],[22.05,here+"shoe.ogg",0.],
		[HELD,"cloth",1.],[HELD+.5,"cloth",1.],[HELD+1.3,"cloth",0.],[HELD+2.2,"cloth",-1.],[HELD+3.2,"cloth",-2.],[DOWN+1.3,here+"drop.ogg",-5.],[PAT,"pat",0.],[OFF,here+"off.ogg",0.],[OFF+1.1,here+"off.ogg",1.],[OFF+4.4,here+"burst.ogg",2.]]
	for i in 2:
		for t: float in digs(i):
			var at: Vector3 = CREW[i][1]
			cues.append([t+.42,here+"stab%d.ogg" % (int(t*3.)%2),0.,at])
			cues.append([t+CREW[i][5]*.60,here+"soil%d.ogg" % (int(t*5.)%2),1.,Vector3.ZERO])
	for k in 8:
		cues.append([RUSH+.1+k*.30,"step_dirt",-4.+k*.9])
	for k in 9:
		cues.append([36.6+k*.62,"step_dirt",-9.+k*.7])
	for k in 5:
		cues.append([86.+k*.5,"step_dirt",-6.])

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
	a.clips = [[-1.,"Idle_Loop",0.,1.,.1],[11.8,"Walk_Loop",.2,.7,.3],[13.2,"Idle_Loop",.3,1.,.3],[22.6,"Walk_Loop",.2,.7,.3],[24.1,"Idle_Loop",0.,1.,.3]]
	a.path = [[0.,home,-20.],[11.8,home,-20.],[12.2,home,-92.],[13.4,by,-92.],[14.2,by,-92.],[16.4,by+Vector3(.72,0,-.02),-92.,1],[17.6,by+Vector3(.72,0,-.02),-92.],[18.4,by+Vector3(.72,0,-.02),-60.],[19.6,by+Vector3(.10,0,.05),-60.,1],[22.4,by+Vector3(.10,0,.05),-80.],[22.8,by+Vector3(.10,0,.05),90.],[24.,home,100.],[24.5,home,118.]]+a.path.slice(2)
	a.plant = [[11.7,1.],[11.9,0.],[13.3,0.],[13.5,1.],[22.5,1.],[22.7,0.],[24.,0.],[24.3,1.]]
	var turn := Basis(Vector3.UP,deg_to_rad(-92.))
	for side: Array in [["l",.13],["r",-.13]]:
		var rows: Array = [[0.,home+Basis(Vector3.UP,deg_to_rad(-20.))*Vector3(side[1],0,0),-20.],[11.9,by+turn*Vector3(side[1],0,.02),-92.]]
		for k in 3:
			rows.append([14.75+k*.7+(.35 if side[0]=="r" else 0.),by+Vector3(.24*(k+1),0,-.02)+turn*Vector3(side[1],0,.02),-92.])
		rows.append([19.1 if side[0]=="l" else 18.75,by+Vector3(.10,0,.05)+turn*Vector3(side[1],0,.05),-75.])
		rows.append([22.65,home+Basis(Vector3.UP,deg_to_rad(172.))*Vector3(.17*signf(side[1]),0,0),172.])
		a.steps[side[0]] = rows
	var stoop := [[13.2,Vector3(6,0,0)],[14.1,Vector3(52,0,0)],[16.6,Vector3(50,0,0)],[17.5,Vector3(10,0,0)],[19.4,Vector3(10,0,0)],[20.5,Vector3(62,0,0)],[20.9,Vector3(62,0,0)],[21.7,Vector3(8,0,0)]]
	a.bend.spine_01 = stoop+a.bend.spine_01
	a.bend.spine_03 = [[13.2,Vector3.ZERO],[14.1,Vector3(18,0,0)],[16.6,Vector3(18,0,0)],[17.5,Vector3.ZERO],[19.4,Vector3.ZERO],[20.5,Vector3(20,0,0)],[21.7,Vector3.ZERO]]+a.bend.spine_03
	a.sink = [[13.2,Vector3(0,-.03,0)],[14.1,Vector3(0,-.22,0)],[16.6,Vector3(0,-.20,0)],[17.4,Vector3(0,-.03,0)],[19.4,Vector3(0,-.03,0)],[20.5,Vector3(0,-.34,0)],[20.9,Vector3(0,-.34,0)],[21.7,Vector3(0,-.03,0)]]
	# 삽은 그동안 흙더미에 꽂아 둔다.
	var dig_r: Array = a.hold.r
	var dig_l: Array = a.hold.l
	a.hold.r = [[-1.,11.5,.3,dig_r[0][3]],[13.5,17.1,.4,func(_t: float) -> Vector3: return wrists(.05)],[19.8,21.9,.4,func(_t: float) -> Vector3: return shoe_at(_t)+Vector3(0,.06,0)],[24.,OFF-1.,.4,dig_r[0][3]]]
	a.hold.l = [[-1.,11.5,.3,dig_l[0][3]],[13.5,17.1,.4,func(_t: float) -> Vector3: return wrists(-.05)],[24.,OFF-1.,.4,dig_l[0][3]]]

func pulled(t: float) -> Vector3:
	# 한 걸음마다 조금씩 끌려오고, 턱에서 아래로 사라진다.
	var x := .76*HareStoryActing.ease_in((t-14.3)/2.1)
	var down := HareStoryActing.ease_in((t-16.7)/.5)
	return LIE+Vector3(x,-1.0*down,-1.0*HareStoryActing.ease_in((t-16.35)/.55))

func wrists(side: float) -> Vector3:
	var t := now_
	return pulled(minf(t,16.6))+Vector3(.98,.34,side)

func shoe_at(t: float) -> Vector3:
	var floor_ := Vector3(-.42,0,1.58)
	if t<20.8:
		return floor_
	var hand := (people.officer as HareStoryActing).spot("middle_01_r")
	if t<21.75:
		return floor_.lerp(hand-Vector3(0,.09,0),fade(t,20.8,.3))
	var k := (t-21.75)/.42
	return Vector3(-.10,.85,1.20).lerp(Vector3(-.2,-.8,.1),k)+Vector3(0,.35*sin(clampf(k,0.,1.)*PI),0)

# 노인: 비석 앞에 서 있다가, 붙잡힌 아내 앞으로 돌아와 서고, 다 메우면 앉아서 두 번 토닥인다.
const FACE_HER := Vector3(-1.10,0,1.22)
const KNEEL := Vector3(-.28,0,-1.02)
func old_man() -> void:
	var b := cast("boss",Vector3(-.95,0,-1.75),18.,"Idle_Loop",.4)
	b.clips = [[-1.,"Idle_Loop",.4,.7,.1],[36.4,"Walk_Loop",.1,.60,.5],[41.4,"Idle_Loop",0.,.7,.4],[85.2,"Walk_Loop",.1,.75,.4],[87.8,"Idle_Loop",0.,.4,.4],[93.2,"Walk_Loop",.2,.6,.6],[95.8,"Idle_Loop",.2,.7,.5]]
	b.path = [[36.4,Vector3(-.95,0,-1.75),18.],[37.,Vector3(-1.25,0,-1.5),-40.],[39.4,Vector3(-1.85,0,.2),-6.],[41.5,FACE_HER,60.,1],[56.,FACE_HER,60.],[59.6,FACE_HER,60.],[60.6,FACE_HER+Vector3(-.25,0,.1),80.,1],[85.2,FACE_HER+Vector3(-.25,0,.1),80.],[85.7,FACE_HER+Vector3(-.3,0,-.1),190.],[86.9,Vector3(-1.45,0,-.6),160.],[87.8,KNEEL,8.,1],[93.,KNEEL,8.],[93.5,KNEEL,-70.],[95.8,Vector3(-1.7,0,.2),-20.,1]]
	b.plant = [[36.3,1.],[36.6,0.],[41.3,0.],[41.7,1.],[60.,1.],[85.1,1.],[85.4,0.],[87.7,0.],[88.,1.],[93.1,1.],[93.4,0.],[95.7,0.],[96.,1.]]
	feet(b,0.,Vector3(-.95,0,-1.75),18.,.09)
	feet(b,41.2,FACE_HER,60.,.09)
	feet(b,60.2,FACE_HER+Vector3(-.25,0,.1),80.,.09)
	feet(b,87.6,KNEEL,8.,.12)
	b.sink = [[87.9,Vector3.ZERO],[89.1,Vector3(0,-.42,-.10)],[91.8,Vector3(0,-.42,-.10)],[92.9,Vector3.ZERO]]
	b.bend = {"spine_01":[[41.,Vector3(5,0,0)],[42.2,Vector3(16,0,0)],[45.4,Vector3(16,0,0)],[46.4,Vector3(5,0,0)],[87.9,Vector3(5,0,0)],[89.1,Vector3(40,0,0)],[91.8,Vector3(40,0,0)],[92.9,Vector3(5,0,0)]],
		"spine_03":[[87.9,Vector3.ZERO],[89.1,Vector3(18,0,0)],[91.8,Vector3(18,0,0)],[92.9,Vector3.ZERO]]}
	b.look = [[0.,26.6,.4,func(_t: float) -> Vector3: return Vector3(0,-.6,0)],[27.,30.2,.5,func(_t: float) -> Vector3: return spot("staff")],[RUSH+1.,85.4,.5,func(t: float) -> Vector3: return spot("mother") if t<DOWN+1. else Vector3(0,-.5,0)],[88.,92.6,.5,func(_t: float) -> Vector3: return Vector3(-.2,.1,.3)]]
	# 정원에서와 같은 손. 여기서는 손목이 구덩이 쪽으로 눕는다.
	for one: Array in [["l",1.],["r",-1.]]:
		b.hold[one[0]] = [[88.6,91.6,.5,func(t: float) -> Vector3: return KNEEL+Vector3(one[1]*.12,.34-.085*taps(t),.60)]]
		b.grip[one[0]] = [[0.,.4],[88.6,.4],[89.,.0],[91.8,.0],[92.4,.4]]

## 소리(pat)의 두 박자와 같은 0.44초 사이
func taps(t: float) -> float:
	return maxf(exp(-pow((t-PAT)/.10,2.)),exp(-pow((t-PAT-.44)/.10,2.)))

# 아내: 왼쪽 골목에서 뛰어나와 구덩이에 엎어지고, 끌려 일어나고, 틈을 본다. 마지막에는 제 발로 내려간다.
const EDGE := Vector3(-.34,0,1.18)
func wife() -> void:
	var m := cast("mother",Vector3(-5.6,0,3.6),112.,"Jog_Fwd_Loop",.1)
	m.clips = [[-1.,"Jog_Fwd_Loop",.1,1.05,.1],[RUSH+2.4,"Idle_Loop",0.,.5,.3],[DOWN,"Walk_Loop",.2,.6,.3],[DOWN+1.,"Idle_Loop",0.,.5,.3]]
	m.path = [[RUSH,Vector3(-5.6,0,3.6),112.],[RUSH+2.2,EDGE+Vector3(-.18,0,.12),114.],[RUSH+2.6,EDGE,176.,1],[HELD+.2,EDGE,176.],[HELD+1.,EDGE+Vector3(-.10,0,.46),150.,1],[41.4,EDGE+Vector3(-.10,0,.46),150.],[42.4,EDGE+Vector3(-.10,0,.46),-100.,1],[SEEN-.9,EDGE+Vector3(-.10,0,.46),-100.],[SEEN+.4,EDGE+Vector3(-.10,0,.46),-12.,1],[56.6,EDGE+Vector3(-.10,0,.46),-12.],[57.6,EDGE+Vector3(-.10,0,.46),-80.,1],[DOWN-1.,EDGE+Vector3(-.10,0,.46),-80.],[DOWN,EDGE+Vector3(-.08,0,.36),-180.,1],[DOWN+.9,EDGE+Vector3(.02,0,-.30),-180.],[DOWN+1.5,Vector3(-.45,-1.,.38),-180.],[99.,Vector3(-.45,-1.,.38),-180.]]
	m.plant = [[0.,0.],[RUSH+2.2,0.],[RUSH+2.6,1.],[DOWN-.2,1.],[DOWN,0.]]
	feet(m,0.,EDGE,176.,.12)
	feet(m,HELD+.6,EDGE+Vector3(-.10,0,.46),150.,.10)
	feet(m,42.,EDGE+Vector3(-.10,0,.46),-100.,.07)
	feet(m,SEEN,EDGE+Vector3(-.10,0,.46),-12.,.07)
	feet(m,57.2,EDGE+Vector3(-.10,0,.46),-80.,.07)
	feet(m,DOWN-.6,EDGE+Vector3(-.08,0,.36),-180.,.07)
	m.sink = [[RUSH+2.3,Vector3.ZERO],[RUSH+2.9,Vector3(0,-.44,0)],[HELD+.2,Vector3(0,-.44,0)],[HELD+.8,Vector3.ZERO],[DOWN+1.,Vector3.ZERO],[DOWN+2.4,Vector3(0,-.55,0)]]
	m.bend = {"spine_01":[[RUSH+2.2,Vector3(8,0,0)],[RUSH+2.8,Vector3(58,0,0)],[HELD,Vector3(58,0,0)],[HELD+.7,Vector3(-6,0,0)],[HELD+1.4,Vector3(22,14,0)],[HELD+2.2,Vector3(-4,-16,0)],[HELD+3.,Vector3(18,10,0)],[HELD+4.2,Vector3(10,0,0)],[45.,Vector3(10,0,0)],[SEEN+.4,Vector3(3,0,0)],[DOWN+1.,Vector3(3,0,0)],[DOWN+2.4,Vector3(40,0,0)]],
		"Head":[[SEEN+3.4,Vector3.ZERO],[SEEN+3.8,Vector3(0,13,0)],[SEEN+4.2,Vector3(0,-13,0)],[SEEN+4.6,Vector3(0,9,0)],[SEEN+5.,Vector3.ZERO]]}
	m.look = [[RUSH,41.8,.3,func(_t: float) -> Vector3: return Vector3(-.2,-.8,.2)],[42.2,45.2,.4,func(_t: float) -> Vector3: return spot("boss")],
		# 틈 속의 눈. 묻는 소리가 나도 한참 거두지 않는다. 고개를 아주 조금 젓는다.
		[SEEN-.4,SEEN+5.2,.5,func(_t: float) -> Vector3: return HareShrine.PEEP],[SEEN+5.4,57.,.4,func(_t: float) -> Vector3: return spot("officer")],[57.4,DOWN-.8,.4,func(_t: float) -> Vector3: return spot("boss")],[DOWN-.5,99.,.4,func(_t: float) -> Vector3: return Vector3(.3,-1.,.1)]]
	m.hold.l = [[RUSH+2.3,HELD+.1,.35,func(t: float) -> Vector3: return Vector3(-.25,-.38+.05*sin(t*9.),.55)]]
	m.hold.r = [[RUSH+2.3,HELD+.1,.35,func(t: float) -> Vector3: return Vector3(-.62,-.36+.05*sin(t*8.+1.),.55)]]

# 경찰이 삽을 놓고 뒤에서 두 팔을 잡는다.
func catch_her() -> void:
	var a: HareStoryActing = people.officer
	var home: Vector3 = CREW[0][1]
	var by := Vector3(.05,0,1.86)
	var free := HELD-1.
	a.clips.append_array([[free,"Walk_Loop",.2,1.1,.2],[HELD,"Idle_Loop",.3,.8,.3],[DOWN+.6,"Walk_Loop",.2,.7,.3],[DOWN+2.,"Idle_Loop",0.,1.,.3]])
	var later: Array = a.path.filter(func(row: Array) -> bool: return row[0]>FIRST_DIG-.2)
	a.path = a.path.filter(func(row: Array) -> bool: return row[0]<=26.)+[[free,home,118.],[HELD,by,-104.,1],[SEEN+1.4,by,-104.],[SEEN+2.2,by,-60.],[SEEN+7.,by,-60.],[SEEN+7.8,by,-104.],[DOWN+.6,by,-104.],[DOWN+1.,by,60.],[DOWN+2.,home,80.],[DOWN+2.6,home,118.]]+later
	a.plant.append_array([[free-.1,1.],[free+.1,0.],[HELD-.1,0.],[HELD+.2,1.],[DOWN+.5,1.],[DOWN+.7,0.],[DOWN+1.9,0.],[DOWN+2.2,1.]])
	feet(a,HELD-.1,by,-104.,.17)
	feet(a,DOWN+2.,home,172.,.17)
	a.bend.spine_01 = a.bend.spine_01.filter(func(row: Array) -> bool: return row[0]<30.)+[[HELD-.4,Vector3(8,0,0)],[HELD+.2,Vector3(26,0,0)],[HELD+.9,Vector3(8,0,0)],[HELD+1.5,Vector3(16,-8,0)],[HELD+2.3,Vector3(8,8,0)],[HELD+3.2,Vector3(12,0,0)],[DOWN,Vector3(9,0,0)]]+a.bend.spine_01.filter(func(row: Array) -> bool: return row[0]>FIRST_DIG-.2)
	a.look.append_array([[RUSH+1.,HELD+6.,.3,func(_t: float) -> Vector3: return spot("mother")],[SEEN+1.4,SEEN+7.,.4,func(_t: float) -> Vector3: return HareShrine.PEEP],[SEEN+7.4,DOWN+.6,.4,func(_t: float) -> Vector3: return spot("mother")]])
	var work: Array = [a.hold.r[-1][3],a.hold.l[-1][3]]
	a.hold.r[-1][1] = free-.2
	a.hold.l[-1][1] = free-.2
	a.hold.r.append_array([[HELD-.2,DOWN-.7,.3,func(_t: float) -> Vector3: return spot("mother","lowerarm_l")+Vector3(.05,.05,.05)],[FIRST_DIG-1.6,OFF-1.,.5,work[0]]])
	a.hold.l.append_array([[HELD-.2,DOWN-.7,.3,func(_t: float) -> Vector3: return spot("mother","upperarm_r")+Vector3(.04,.06,.06)],[FIRST_DIG-1.6,OFF-1.,.5,work[1]]])

var now_ := 0.

# 뿌리 틈에 댄 눈. 숨에 따라 조금 오르내린다. 아내가 뛰어들 때 앞으로 쏠리고, 눈이 마주치면 멎는다.
func peep(t: float,_k: float) -> Dictionary:
	var lean := fade(t,RUSH+1.,1.)-fade(t,64.,5.)
	var held := fade(t,SEEN-.4,.5)-fade(t,SEEN+10.,2.)
	var fast := fade(t,RUSH+1.,1.)-.6*fade(t,66.,8.)
	var breath := sin(t*2.35+fast*sin(t*.9))*(1.-held)*(1.+fast)
	var eye := HareShrine.PEEP+Vector3(.03-.03*lean,-.02+.007*breath,-.10*lean)
	return {"eye":eye,"to":Vector3(-.05-.06*lean,.58+.02*breath,0.).lerp(Vector3(-.30,1.12,1.6),held),"fov":37.-2.*lean-12.*held,"blur":0.,"shake":.10+.12*fast*(1.-held),"dark":maxf(1.-fade(t,.4,2.),float(t>length-.08))}

func act(t: float) -> void:
	now_ = t
	shrine.bars.visible = true
	pose_all(t)
	var c: HareStoryActing = people.child
	c.person.visible = t<17.4
	if c.person.visible:
		# 등을 대고 누워 두 손목이 끌린다. 머리가 경찰 쪽(+X)
		var at := pulled(t)
		var up := (fade(t,13.9,.4)-fade(t,16.7,.3))*deg_to_rad(11.)
		c.person.transform = Transform3D((Basis(Vector3.UP,-PI*.5)*Basis(Vector3.RIGHT,up)).scaled(Vector3.ONE*c.person.scale.x),at)
		if t>13.8 and t<16.9:
			for side: String in ["l","r"]:
				c.reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,wrists(-.05 if side=="l" else .05)+Vector3(-.04,-.03,0),fade(t,13.8,.4))
			c.bones.force_update_all_bone_transforms()
	small.visible = t>15.2 and t<22.2
	small.transform = Transform3D(Basis(Vector3.UP,1.1)*Basis(Vector3.BACK,.0 if t>20.9 else 1.35)*Basis(Vector3.RIGHT,maxf(t-21.75,0.)*9.),shoe_at(t)+Vector3(0,.0 if t>20.9 else .04,0)).scaled_local(Vector3.ONE*.66)
	for i in 2:
		var pair := shaft(i,t)
		var on: Transform3D = (people[CREW[i][0]] as HareStoryActing).place(t)
		var low: Vector3 = on*pair[0]
		var high: Vector3 = on*pair[1]
		if i==0 and (t>11.4 and t<24.2 or t>HELD-1.2 and t<FIRST_DIG-1.2):
			low = Vector3(1.95,.30,.95)
			high = Vector3(2.12,1.36,1.10)
		var y := (high-low).normalized()
		var z := (Vector3.UP-y*y.y).normalized()
		tools[i].global_transform = Transform3D(Basis(y.cross(z),y,z),low)
		var k := stroke(i,t)
		clods[i].visible = k>.20 and k<.74
		var fly := clampf((k-.60)/.14,0.,1.)
		clods[i].position = (low+y*.14+z*.05).lerp(Vector3(.35 if i==0 else .5,-.7*(1.-shrine.fill),.2 if i==0 else -.2),fly)+Vector3(0,.16*sin(fly*PI),0)
		clods[i].rotation = Vector3(fly*2.,i,fly)
	shrine.fill = .92*clampf((t-FIRST_DIG-1.5)/(LAST_DIG-FIRST_DIG-1.5),0.,1.)+.08*fade(t,LAST_DIG,3.)
	# 돌등부터 하나씩, 작업등이 마지막이다.
	for i in power.size():
		var out: float = [OFF-1.6,OFF-.9,OFF,OFF+1.1,OFF+1.1][i]
		shrine.lights[i].light_energy = power[i]*(1.-float(t>=out))*(1.+.05*sin(t*7.+i*2.)*float(i<3))
	stage.get_child(0).environment.ambient_light_energy = lerpf(.32,.012,fade(t,OFF+1.05,.1))
	people.mother.person.visible = t>RUSH-.1 and t<DOWN+4.
	for name_ in ["officer","staff","boss"]:
		people[name_].person.visible = t<OFF+1.1
