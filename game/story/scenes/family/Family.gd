extends HareStoryTroupe
## 휴가 가는 낮. 시체를 묻으러 갔던 바로 그 길을 가족과 지난다. 구도는 scenes/drive 의 밤 운전과 하나하나 짝이다.
## 누구의 눈: 밤에 이 차를 지켜본 그 카메라. 안 보여 주는 것: 그가 무엇을 생각하는지. 소리: 굴에서는 모두 숨을 참아 바퀴 소리만 남는다.
## 자르는 때: 밤에 차를 세웠던 갓길에 차가 서지 않고 지나간 뒤, 빈 갓길을 한참 본 다음.
## [시작, 그때의 자리 s, 빠르기 m/s]
const RUN := [[0.,22.,13.],[6.5,62.,10.],[20.5,134.,13.],[25.,192.,13.],[33.,292.,13.],[47.4,453.,12.]]
const BACK := 25.
const FACE := 33.
const OUTSIDE := 41.31
const BAY := 47.4
var road := HareStoryRoad.new()
var car := HareStoryCar.new()

func set_stage() -> void:
	stage = road
	road.sky = false
	add_child(road)
	road.day(Color(1.,.95,.86),2.6,Vector3(-.70,.9,0))
	add_child(car)
	car.furnish()
	car.room.belt()
	length = 60.
	var p := cast("father",Vector3(.37,-.01,-.15),180.,"Driving_Loop")
	p.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	p.look = [[0.,99.,.01,func(t: float) -> Vector3: return inside(Vector3(.3+.08*sin(t*.7),1.04,-6.))]]
	# 나와서도 한참 뒤에야 숨을 놓는다.
	p.bend = {"spine_03":[[33.,Vector3(-3,0,0)],[46.3,Vector3(-4,0,0)],[47.3,Vector3(4,0,0)]],"Head":[[46.3,Vector3.ZERO],[47.3,Vector3(5,0,0)]]}
	for one: Array in [["l",-1.],["r",1.]]:
		p.hold[one[0]] = [[-1.,99.,.01,func(t: float) -> Vector3:
			var g := car.room.grip_at(one[1]*1.25-turn_of(t))
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)]]
		p.grip[one[0]] = [[0.,.85]]
	var m := cast("mother",Vector3(-.37,.02,-.10),180.,"Sitting_Idle_Loop")
	m.look = [[0.,12.4,.01,func(_t: float) -> Vector3: return inside(Vector3(-.4,1.,-5.))],[12.6,16.4,.35,func(_t: float) -> Vector3: return inside(Vector3(-.02,1.10,.6))],
		[16.8,43.,.4,func(_t: float) -> Vector3: return inside(Vector3(-.4,1.,-5.))],[43.3,99.,.4,func(_t: float) -> Vector3: return p.spot("Head")]]
	# 아이는 가운데 자리에 앉았다가, 굴에서는 뒷자리에 무릎을 꿇고 뒤를 본다.
	var c := cast("child",Vector3(0,.24,.62),180.,"Sitting_Idle_Loop",.6)
	c.path = [[0.,Vector3(0,.24,.62),180.],[20.49,Vector3(0,.24,.62),180.],[20.5,Vector3(-.36,.22,.60),180.],[BACK-.01,Vector3(-.36,.22,.60),180.],[BACK,Vector3(-.16,.40,.70),0.],[FACE-.01,Vector3(-.16,.40,.70),0.],[FACE,Vector3(0,.24,.62),180.],[99.,Vector3(0,.24,.62),180.]]
	c.look = [[0.,BACK-.01,.01,func(t: float) -> Vector3: return inside(Vector3(.25*sin(t*.9),1.05,-3.))],[BACK,FACE-.01,.01,func(_t: float) -> Vector3: return inside(Vector3(-.10,1.10,6.))],[FACE,99.,.01,func(_t: float) -> Vector3: return inside(Vector3(.1,1.05,-3.))]]
	for one: Array in [["l",1.],["r",-1.]]:
		c.hold[one[0]] = [[BACK,FACE-.01,.01,func(_t: float) -> Vector3: return c.spot("Head")+car.global_basis*Vector3(one[1]*.085,.02,.075)]]
		c.grip[one[0]] = [[0.,.3]]
	for one: HareStoryActing in [p,m,c]:
		one.person.reparent(car,false)
	say(7.6,8.9,"child","몇 밤 자?")
	say(9.3,10.4,"mother","두 밤.")
	say(11.4,13.4,"child","사슴 또 나오면 어떡해?")
	say(14.,16.2,"mother","아빠가 이제 천천히 간대.")
	say(17.4,18.4,"father","…응.")
	say(21.2,23.,"child","터널이다! 숨 참기!")
	say(23.4,24.6,"mother","또 시작이다.")
	say(41.9,43.4,"child","푸하! 이겼다!")
	say(44.6,46.6,"mother","아빠 아직도 참고 있네.")
	shots = [
		# 밤의 첫 장면과 같은 자리, 같은 화각
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(87.,2.75,.62),"to":car.global_transform*Vector3(0,.8,0) if t>.1 else road.spot(30.,-1.4,.8),"fov":lerpf(34.,42.,k),"blur":0.,"shake":.5,"dark":1.-fade(t,0.,1.4)}],
		# 셋이 한 화면에. 자르지 않는다.
		[6.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.02,1.20,-.98)),"to":inside(Vector3(0,1.03,.3)),"fov":lerpf(62.,59.,k),"blur":0.,"shake":.5}],
		# 밤에 혼자 터널로 들어가던 뒷자리
		[20.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(.08,1.22,1.00).lerp(Vector3(.07,1.21,.92),k)),"to":inside(Vector3(.0,1.04,-1.6)),"fov":56.,"blur":0.,"shake":.4}],
		# 밤에 트렁크를 뒤쫓던 자리. 지금은 뒷유리에 볼을 부풀린 아이가 있다.
		[BACK,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.75,1.18,5.6).lerp(Vector3(-.42,1.14,4.3),k)),"to":inside(Vector3(-.05,.90,1.6)),"fov":40.,"blur":0.,"shake":.7}],
		[FACE,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(.10,1.13,-.62)),"to":inside(Vector3(.37,1.14,.12)),"fov":lerpf(42.,34.,fade(t,FACE,8.)),"blur":0.,"shake":.35}],
		# 밤에 차가 들어와 섰던 갓길
		[BAY,func(t: float,_k: float) -> Dictionary: return {"eye":road.spot(486.,-3.1,1.0),"to":road.spot(462.,-3.7,1.25),"fov":31.,"blur":0.,"shake":.12,"dark":float(t>length-.08)}]]
	var kept := "res://story/scenes/drive/sound/"
	var here := "res://story/scenes/family/sound/"
	cues = [[0.,kept+"pass.ogg",0.],[6.5,here+"cabin.ogg",-5.],[25.,here+"hold.ogg",-5.],[OUTSIDE-.05,here+"out.ogg",-5.],[BAY,here+"bay.ogg",-3.]]

static func gone(t: float) -> float:
	var row: Array = RUN[0]
	for one: Array in RUN:
		if one[0]<=t:
			row = one
	return row[1]+row[2]*(t-row[0])

func inside(at: Vector3) -> Vector3:
	return car.global_transform*at

func turn_of(t: float) -> float:
	return HareStoryActing.curve(HareStoryRoad.BENDS,gone(t))*22.+.025*sin(t*1.9)+.015*sin(t*4.3)

func act(t: float) -> void:
	var s := gone(t)
	var here := road.place(s)
	here.origin = road.spot(s,HareStoryRoad.LANE,.02+.006*sin(s*.9)+.004*sin(s*2.3))
	here.basis = here.basis*Basis.from_euler(Vector3(.0012*sin(s*.7),0,.0018*sin(s*.5)))
	car.transform = here
	road.tend(s,0.,70.)
	var deep := s>HareStoryRoad.MOUTH.x-10. and s<HareStoryRoad.MOUTH.y
	car.lights(6. if deep else 0.,.9 if deep else 0.,0.)
	car.room.steer(turn_of(t))
	car.room.dials(46.,1.)
	pose_all(t)
	# 굴에서는 아무도 눈을 깜빡이지 않는다. 아이만 지고, 그는 나와서도 숨을 안 쉰다.
	if t>BACK and t<OUTSIDE:
		people.child.person.face(0.,0.)
	if t>FACE and t<46.2:
		people.father.person.face(0.,0.)
