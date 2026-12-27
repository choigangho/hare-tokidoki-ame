extends HareStoryTroupe
## 묻고 돌아온 새벽. 복도 끝에 놓인 카메라 하나로 끝까지 지켜보고, 마지막에 신발만 한 번 본다.
## 누구의 눈: 자는 집. 안 보여 주는 것: 씻는 손과 얼굴(그림자와 물소리만). 자르는 때: 불을 끄고 대답한 뒤.
## 현관은 z 0~1.4(바닥이 한 단 낮다), 복도는 -Z 쪽, 세면실 문은 복도 +X 벽의 z -3.1~-2.2 이다.
const LOW := -.16
const SINK := Vector3(1.48,.80,-2.06)
const MAN := Vector3(1.48,0,-2.68)
const LAMP := 20.6
const DARK := 51.6
const SHOES := 56.6
var door := Node3D.new()
var lamp: SpotLight3D
var room: OmniLight3D
var spill: OmniLight3D
var dawn: SpotLight3D
var morning: OmniLight3D
var pane: StandardMaterial3D
var pair := Node3D.new()

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.36,.46,.70),.075)
	build()
	length = 62.
	var p := cast("husband",Vector3(0,LOW,2.6),180.)
	p.clips = [[-1.,"Idle_Loop",0.,.8,.1],[5.2,"Walk_Loop",.2,.55,.3],[7.2,"Idle_Loop",0.,.8,.4],[14.6,"Walk_Loop",.1,.62,.4],[20.,"Idle_Loop",0.,.8,.4],[49.2,"Walk_Loop",.3,.55,.4],[51.,"Idle_Loop",.4,.8,.4]]
	p.path = [[5.2,Vector3(.05,LOW,2.25),180.],[7.2,Vector3(.05,LOW,.72),180.,1],[14.6,Vector3(.05,LOW,.60),180.],[15.4,Vector3(.05,0,-.25),180.],[18.0,Vector3(.10,0,-2.35),180.],[18.7,Vector3(.42,0,-2.66),110.],[20.2,MAN,0.,1],
		[49.2,MAN,0.],[49.9,MAN,-70.],[51.1,Vector3(1.02,0,-2.66),-90.,1]]
	p.plant = [[7.0,0.],[7.4,1.],[14.4,1.],[14.7,0.],[20.1,0.],[20.4,1.],[49.,1.],[49.3,0.]]
	feet(p,0.,Vector3(.05,LOW,.66),180.)
	feet(p,16.,MAN,0.)
	# 들어와서 한참 귀를 기울이고, 몸을 굽혀 신을 벗는다.
	p.bend = {"spine_01":[[9.6,Vector3(4,0,0)],[11.4,Vector3(46,0,0)],[13.6,Vector3(44,0,0)],[14.6,Vector3(5,0,0)],[21.,Vector3(5,0,0)],[21.8,Vector3(24,0,0)],[32.6,Vector3(24,0,0)],[33.4,Vector3(10,0,0)]],
		"spine_03":[[9.6,Vector3.ZERO],[11.4,Vector3(24,0,0)],[13.6,Vector3(24,0,0)],[14.6,Vector3.ZERO],[21.,Vector3.ZERO],[21.8,Vector3(12,0,0)],[32.6,Vector3(12,0,0)],[33.4,Vector3(6,0,0)]],
		"Head":[[7.4,Vector3.ZERO],[8.2,Vector3(0,24,0)],[9.4,Vector3(0,24,0)],[10.,Vector3.ZERO],[32.4,Vector3(10,0,0)],[33.,Vector3(-2,0,0)],[35.4,Vector3(0,0,0)],[36.,Vector3(0,-48,0)]]}
	p.sink = [[10.,Vector3.ZERO],[11.6,Vector3(0,-.20,-.04)],[13.6,Vector3(0,-.20,-.04)],[14.6,Vector3.ZERO]]
	for one: Array in [["l",-1.],["r",1.]]:
		p.hold[one[0]] = [[11.3,13.5,.5,func(_t: float) -> Vector3: return Vector3(.05-one[1]*.09,LOW+.16,.62)],[21.2,34.6,.5,func(t: float) -> Vector3: return wash(t,one[1])]]
		p.grip[one[0]] = [[0.,.45]]
	# 불을 끄러 온 손
	p.hold.l.append([50.6,52.2,.6,func(_t: float) -> Vector3: return Vector3(.80,1.18,-2.10)])
	var c := cast("child",Vector3(-.55,0,-5.3),0.,"Walk_Loop",.4)
	c.clips = [[-1.,"Walk_Loop",.4,.55,.1],[30.9,"Idle_Loop",.7,.9,.4]]
	c.path = [[27.6,Vector3(-.42,0,-5.5),0.],[30.6,Vector3(-.34,0,-3.08),0.],[31.3,Vector3(-.26,0,-2.88),66.,1]]
	c.plant = [[30.8,0.],[31.3,1.]]
	feet(c,0.,Vector3(-.26,0,-2.88),66.,.07)
	c.look = [[31.,70.,.5,func(t: float) -> Vector3: return Vector3(1.8,1.45,-2.66).lerp(Vector3(1.8,.95,-2.66),fade(t,40.6,.7)-fade(t,43.4,.8))]]
	# 졸려서 한 손으로 눈을 비빈다.
	c.hold.l = [[31.4,34.4,.5,func(t: float) -> Vector3: return c.spot("Head")+Vector3(.075,.035+.010*sin(t*8.),.085)]]
	c.grip.l = [[0.,.7]]
	c.grip.r = [[0.,.5]]
	say(32.,33.1,"child","아빠?")
	say(36.4,37.8,"husband","…왜 깼어.")
	say(39.,40.3,"child","쉬 마려워.")
	say(41.6,43.,"child","손에 흙 묻었어.")
	say(44.8,46.5,"husband","어. 화분 옮겼어.")
	say(47.5,48.5,"child","밤에?")
	say(53.2,54.8,"husband","…어. 밤에.")
	shots = [
		[0.,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-.30,1.02,-5.25),"to":Vector3(-.02,.98,0.),"fov":44.,"blur":0.,"shake":0.,"dark":1.-fade(t,.6,2.4)}],
		[SHOES,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(.07,.40,-.58),"to":Vector3(.075,LOW+.02,.33),"fov":38.,"blur":0.,"shake":0.,"dark":float(t>length-.08)}]]
	var here := "res://story/scenes/home/sound/"
	var step := "res://assets/audio/sfx/step_%s_%d.ogg"
	cues = [[0.,here+"room.ogg",-14.],[30.,here+"room.ogg",-14.],[3.2,here+"key.ogg",-10.],[4.5,here+"door.ogg",-9.],[8.3,here+"shut.ogg",-12.],[11.6,here+"cloth.ogg",-12.],
		[LAMP,here+"click.ogg",-9.],[21.4,here+"water.ogg",-8.],[34.7,here+"drip.ogg",-10.],[DARK,here+"click.ogg",-9.]]
	for row: Array in [[5.5,"concrete",-14.],[6.2,"concrete",-15.],[7.,"concrete",-17.],[15.4,"wood",-15.],[16.2,"wood",-14.],[17.,"wood",-13.],[17.8,"wood",-14.],[18.7,"wood",-17.],[28.,"wood",-18.],[28.8,"wood",-17.],[29.6,"wood",-17.],[30.5,"wood",-18.],[49.9,"wood",-18.],[50.7,"wood",-18.]]:
		cues.append([row[0],step % [row[1],int(row[0]*3.)%4],row[2]])

func wash(t: float,side: float) -> Vector3:
	# 아이가 부르면 손이 멈추고, 물만 조금 더 흐른다.
	var busy := 1.-fade(t,32.1,.15)
	return SINK+Vector3(-side*.03,.17+side*.016+.012*sin(t*5.3)*busy,-.14+side*sin(t*7.5)*.045*busy)

func build() -> void:
	var wall := stage.plain(Color(.50,.48,.43),.95)
	var wood := stage.plain(Color(.30,.21,.14),.38)
	var tile := stage.plain(Color(.30,.29,.28),.7)
	var white := stage.plain(Color(.74,.75,.74),.4)
	var dark := stage.plain(Color(.20,.13,.09),.5)
	stage.box(Vector3(0,-.05,-2.9),Vector3(1.6,.1,5.8),wood)
	stage.box(Vector3(0,LOW-.05,.72),Vector3(1.6,.1,1.44),tile)
	stage.box(Vector3(0,-.085,-.02),Vector3(1.6,.15,.06),dark)
	stage.box(Vector3(-.85,1.2,-2.2),Vector3(.1,2.8,7.4),wall)
	stage.box(Vector3(.85,1.2,-.35),Vector3(.1,2.8,3.7),wall)
	stage.box(Vector3(.85,1.2,-4.5),Vector3(.1,2.8,2.8),wall)
	stage.box(Vector3(.85,2.35,-2.65),Vector3(.1,.7,.9),wall)
	stage.box(Vector3(.9,2.45,-2.2),Vector3(4.,.1,7.4),wall)
	stage.box(Vector3(0,1.2,-5.85),Vector3(1.8,2.8,.1),wall)
	# 문틀, 걸레받이, 안방 문
	for z: float in [-3.12,-2.18]:
		stage.box(Vector3(.82,1.,z),Vector3(.13,2.04,.05),dark)
	stage.box(Vector3(.82,2.02,-2.65),Vector3(.13,.05,.99),dark)
	for x: float in [-.79,.79]:
		stage.box(Vector3(x,.04,-1.1),Vector3(.02,.08,2.1),dark)
	stage.box(Vector3(-.79,1.,-1.35),Vector3(.03,2.,.84),stage.plain(Color(.30,.22,.15),.5))
	stage.box(Vector3(-.76,.98,-1.66),Vector3(.04,.03,.10),stage.plain(Color(.5,.5,.48),.3,.8))
	# 벽에 걸린 달력과 아이 그림, 구석의 세발자전거 대신 장화
	stage.box(Vector3(-.795,1.38,-.25),Vector3(.01,.42,.30),stage.plain(Color(.62,.60,.55),.9))
	stage.box(Vector3(.795,1.15,-1.1),Vector3(.01,.21,.29),stage.plain(Color(.60,.58,.50),.9))
	stage.box(Vector3(-.60,.32,.80),Vector3(.36,.96,1.1),stage.plain(Color(.34,.26,.18),.5))
	# 젖빛 유리를 낀 현관문. 들어오기 전에 유리에 먼저 비친다.
	for x: float in [-.68,.68]:
		stage.box(Vector3(x*1.02,1.,1.45),Vector3(.44,2.5,.16),wall)
	stage.box(Vector3(0,2.14,1.45),Vector3(1.2,.62,.16),wall)
	door.position = Vector3(-.52,LOW,1.45)
	stage.add_child(door)
	var iron := stage.plain(Color(.12,.12,.12),.5)
	pane = stage.plain(Color(.42,.56,.80),.7,0.,.30)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color.a = .62
	for row: Array in [[Vector3(.04,1.02,0),Vector3(.08,2.04,.05),iron],[Vector3(1.,1.02,0),Vector3(.08,2.04,.05),iron],[Vector3(.52,.25,0),Vector3(.9,.50,.05),iron],[Vector3(.52,2.,0),Vector3(.9,.08,.05),iron],
		[Vector3(.52,1.22,0),Vector3(.9,.04,.05),iron],[Vector3(.36,1.22,0),Vector3(.025,1.5,.05),iron],[Vector3(.68,1.22,0),Vector3(.025,1.5,.05),iron],[Vector3(.52,1.22,0),Vector3(.9,1.5,.012),pane],[Vector3(.94,.98,-.05),Vector3(.03,.22,.05),stage.plain(Color(.5,.5,.48),.3,.8)]]:
		stage.box(row[0],row[1],row[2]).reparent(door,false)
	# 나란히 벗어 둔 아이와 아내의 신
	shoes_of("child",Vector3(-.27,LOW,.33),4.)
	shoes_of("mother",Vector3(.44,LOW,.31),-2.)
	# 그 사이에 똑바로 맞춰 놓은 남자의 구두. 둘레에 흙이 떨어져 있다.
	stage.add_child(pair)
	shoes_of("husband",Vector3(.075,LOW,.30)).reparent(pair)
	var soil := stage.plain(Color(.14,.085,.045),1.)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		var a := rng.randf()*TAU
		var r := sqrt(rng.randf())
		var big := rng.randf_range(.004,.016)
		var bit := stage.box(Vector3(.075+cos(a)*r*.19,LOW+big*.3,.32+sin(a)*r*.24),Vector3(big,big*.7,big*1.2),soil,a)
		bit.reparent(pair,false)
	for x: float in [-.012,.162]:
		for i in 9:
			var lump := stage.box(Vector3(x+rng.randf_range(-.042,.042),LOW+rng.randf_range(.006,.030),.31+rng.randf_range(-.14,.14)),Vector3(.022,.014,.030)*rng.randf_range(.6,1.2),soil,rng.randf()*TAU)
			lump.reparent(pair,false)
	# 밖은 푸르스름한 새벽
	stage.box(Vector3(0,1.5,6.),Vector3(12,8,.1),stage.plain(Color(.10,.15,.26),1.,0.,1.5))
	dawn = stage.lamp(Vector3(.5,2.3,4.6),Vector3(-.1,0,-2.4),Color(.50,.66,1.),7.,26.,11.,0.)
	morning = stage.bulb(Vector3(.1,.75,-.35),Color(.62,.74,1.),.30,1.8)
	# 세면실
	stage.box(Vector3(2.15,-.04,-2.65),Vector3(2.55,.1,1.9),stage.plain(Color(.45,.48,.47),.5))
	stage.box(Vector3(2.15,1.2,-3.62),Vector3(2.55,2.8,.1),white)
	stage.box(Vector3(2.15,1.2,-1.68),Vector3(2.55,2.8,.1),white)
	stage.box(Vector3(3.45,1.2,-2.65),Vector3(.1,2.8,2.0),white)
	stage.box(SINK+Vector3(.05,-.42,.08),Vector3(.9,.78,.46),stage.plain(Color(.60,.58,.54),.5))
	# 벽에 비치는 그림자는 문 쪽으로만 비추는 등이 만든다.
	lamp = stage.lamp(Vector3(3.34,1.74,-2.46),Vector3(-.8,1.20,-2.66),Color(1.,.86,.62),9.,30.,8.,0.)
	lamp.light_size = 0.
	lamp.shadow_blur = .6
	room = stage.bulb(Vector3(2.2,1.95,-2.62),Color(1.,.86,.62),.7,2.2)
	spill = stage.bulb(Vector3(.70,1.25,-2.62),Color(1.,.80,.55),.32,1.7)

func act(t: float) -> void:
	door.rotation.y = -1.25*(fade(t,4.5,1.1)-fade(t,7.4,1.2))
	pair.visible = t>13.4
	people.husband.person.visible = t<SHOES
	people.child.person.visible = t>27.5 and t<SHOES
	lamp.visible = t>LAMP and t<DARK
	room.visible = lamp.visible
	spill.visible = lamp.visible
	if lamp.visible:
		lamp.light_energy = 9.*(1. if t>LAMP+.22 else (.5 if fposmod(t*14.,1.)<.5 else .0))
	# 마지막에는 그사이 날이 조금 더 밝았다.
	dawn.light_energy = 11. if t>=SHOES else 7.
	morning.visible = t>=SHOES
	pose_all(t)
