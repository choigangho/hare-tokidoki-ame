extends HareStoryTroupe
## 휴가 가는 낮. 시체를 묻으러 갔던 바로 그 길을 가족과 지난다. 컷은 scenes/drive 의 밤 운전과 하나하나 짝이다.
## 누구의 눈: 밤에 이 차를 지켜본 그 카메라. 기억에 남을 것: 밤에 트렁크가 쿵 하던 그 얼굴 컷에서, 이번에는 아들이 신발 한 짝을 들어 올린다.
## 안 보여 주는 것: 신발이 누구 것인지(죽은 남자가 품고 다니던 딸의 신). 자르는 때: 섰던 갓길을 지나친 뒤, 측량 말뚝만 한참 본 다음.
## [시작, 그때의 자리 s, 빠르기 m/s]
const RUN := [[0.,23.,13.],[33.6,403.,11.],[39.,450.,12.]]
const FACE := 10.
const SHOE := 15.
const OUTSIDE := 29.
const OFF := 31.3
const BEHIND := 33.6
const BAY := 39.
var road := HareStoryRoad.new()
var slope := HareSlope.new()
var car := HareStoryCar.new()
var found: Node3D

func set_stage() -> void:
	stage = road
	road.sky = false
	road.wild = false
	road.build()
	add_child(road)
	road.day(Color(1.,.93,.80),4.6,Vector3(-.95,.9,0))
	var air: Environment = road.get_child(-2).environment
	air.ambient_light_color = Color(.78,.82,.84)
	air.ambient_light_energy = .85
	air.tonemap_exposure = 1.3
	air.fog_density = .0016
	# 밤에는 안 보이던 갓길 옆 도랑 자리를 메운다.
	road.sweep(func(_s: float) -> Array: return [Vector2(-10.2,-.13),Vector2(-4.2,-.10)],428.,508.,4.,road.plain(Color(.20,.19,.17),1.))
	add_child(slope)
	slope.transform = HareSlope.seat(road)
	slope.build()
	# 산놀이의 먼 산줄기는 터널 속을 가로지른다. 여기서는 길의 산등성이만 쓴다.
	for hill: Node in slope.get_children():
		if hill.is_in_group("far_hills"):
			hill.visible = false
	stakes()
	add_child(car)
	car.furnish()
	car.room.belt()
	length = 51.6
	var p := cast("father",Vector3(.37,-.01,-.15),180.,"Driving_Loop")
	p.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	p.look = [[0.,16.2,.01,func(t: float) -> Vector3: return inside(Vector3(.3+.08*sin(t*.7),1.04,-6.))],
		# 밤처럼 뒷거울만 본다.
		[16.3,20.,.25,func(_t: float) -> Vector3: return inside(Vector3(.03,1.24,-.42))],[20.4,99.,.4,func(_t: float) -> Vector3: return inside(Vector3(.2,1.0,-6.))]]
	p.bend = {"spine_03":[[SHOE+.8,Vector3.ZERO],[SHOE+1.2,Vector3(-4,0,0)],[OUTSIDE+3.,Vector3(-3,0,0)],[OUTSIDE+4.,Vector3(2,0,0)]]}
	for one: Array in [["l",-1.],["r",1.]]:
		p.hold[one[0]] = [[-1.,99.,.01,func(t: float) -> Vector3:
			var g := car.room.grip_at(one[1]*1.25-turn_of(t))
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)]]
		p.grip[one[0]] = [[0.,.85]]
	var m := cast("mother",Vector3(-.37,.02,-.10),180.,"Sitting_Idle_Loop")
	m.look = [[0.,5.6,.01,func(_t: float) -> Vector3: return inside(Vector3(-.4,1.,-5.))],[5.8,8.,.35,func(_t: float) -> Vector3: return p.spot("Head")],[8.3,17.6,.4,func(_t: float) -> Vector3: return inside(Vector3(-.4,1.,-5.))],
		[18.,19.6,.35,func(_t: float) -> Vector3: return inside(Vector3(-.02,1.0,.6))],[19.8,22.,.3,func(_t: float) -> Vector3: return inside(Vector3(-.26,.86,-.85))],
		[22.4,99.,.5,func(_t: float) -> Vector3: return p.spot("Head")]]
	# 신발을 받아 들고 본다. 굴을 나와서는 그 손으로 라디오를 끈다.
	m.hold.l = [[18.4,30.2,.5,func(t: float) -> Vector3: return inside(Vector3(-.16,.95,.16).lerp(Vector3(-.20,.93,-.40),fade(t,19.3,.7)))]]
	m.hold.r = [[OFF-.6,OFF+.3,.4,func(_t: float) -> Vector3: return inside(Vector3(-.06,.84,-.62))]]
	m.grip.l = [[18.,.2],[19.2,.6]]
	var c := cast("child",Vector3(0,.24,.62),180.,"Sitting_Idle_Loop",.6)
	c.path = [[0.,Vector3(.33,.24,.60),180.],[FACE-.01,Vector3(.33,.24,.60),180.],[FACE,Vector3(0,.24,.62),180.]]
	c.look = [[0.,SHOE-.6,.01,func(t: float) -> Vector3: return inside(Vector3(.25*sin(t*.9),1.05,-3.))],[SHOE-.4,SHOE+.6,.3,func(_t: float) -> Vector3: return inside(Vector3(.10,.25,.25))],
		[SHOE+.8,SHOE+1.7,.25,func(_t: float) -> Vector3: return c.spot("hand_r")],[SHOE+1.9,20.,.3,func(_t: float) -> Vector3: return p.spot("Head")],[20.3,99.,.4,func(_t: float) -> Vector3: return m.spot("Head")]]
	c.bend = {"spine_01":[[SHOE-.6,Vector3.ZERO],[SHOE,Vector3(38,0,0)],[SHOE+.5,Vector3(38,0,0)],[SHOE+1.1,Vector3(4,0,0)]]}
	c.hold.r = [[SHOE-.4,20.,.4,func(t: float) -> Vector3: return inside(Vector3(.10,.48,.30).lerp(Vector3(.06,1.00,.30),fade(t,SHOE+.4,.6)).lerp(Vector3(-.13,.97,.22),fade(t,18.4,.6)))]]
	c.grip.r = [[SHOE,.1],[SHOE+.3,.7],[19.2,.7],[19.6,.2]]
	for one: HareStoryActing in [p,m,c]:
		one.person.reparent(car,false)
	found = shoe_of("child")
	for part: MeshInstance3D in found.get_children():
		part.material_override = road.plain(Color(.52,.27,.32),.9)
	for i in 5:
		road.box(Vector3(.03-.014*i,.012+.006*(i%3),-.06+.045*i),Vector3(.034,.022,.042),road.plain(Color(.17,.12,.08),1.),i*.7).reparent(found,false)
	found.reparent(car,false)
	say(1.6,3.4,"child","아빠, 사슴 어디다 묻었어?")
	say(4.4,5.3,"mother","사슴을?")
	say(5.8,7.2,"child","아빠가 묻어 줬댔어.")
	say(8.,9.2,"father","…그냥 길가에.")
	say(9.5,11.,"child","터널이다! 숨 참기!")
	say(SHOE+1.3,SHOE+3.2,"child","아빠, 이거 누구 신발이야?")
	say(19.8,21.,"mother","여자애 거네.")
	say(22.4,24.8,"father","…부장님 딸 거겠지. 전에 태워 줬어.")
	say(26.4,28.2,"mother","부장님 딸 대학생이야.")
	say(34.2,35.6,"mother","여기 처음이라며.")
	say(36.6,37.4,"father","…응.")
	say(37.7,38.9,"mother","내비도 안 켰네.")
	shots = [
		# 밤에 혼자 터널로 들어가던 그 뒷자리. 밤과 달리 옆자리가 찼다.
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.16,1.22,1.02).lerp(Vector3(-.15,1.215,.94),k)),"to":inside(Vector3(.03,1.03,-1.6)),"fov":52.,"blur":0.,"shake":.4,"dark":1.-fade(t,0.,1.2)}],
		# 밤의 그 얼굴. 여기서 물러나면 뒤에 아들이 있다.
		[FACE,func(t: float,_k: float) -> Dictionary:
			var back := fade(t,SHOE-1.2,2.6)-.55*fade(t,22.,6.)
			return {"eye":inside(Vector3(.02,1.14,-.62).lerp(Vector3(.02,1.19,-.98),back)),"to":inside(Vector3(.36,1.14,.12).lerp(Vector3(.05,1.04,.26),back)),"fov":lerpf(41.,57.,back),"blur":0.,"shake":.4}],
		[BEHIND,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.75,1.18,5.6).lerp(Vector3(-.60,1.10,5.0),k)),"to":inside(Vector3(.05,.82,1.6)),"fov":40.,"blur":0.,"shake":.7}],
		# 밤에 차가 들어와 섰던 갓길
		[BAY,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(486.,-3.1,1.0).lerp(road.spot(485.2,-3.2,1.05),k),"to":road.spot(462.,-3.7,1.25),"fov":31.,"blur":0.,"shake":.12,"dark":float(t>length-.5)}]]
	var here := "res://story/scenes/family/sound/"
	cues = [[0.,here+"ride.ogg",0.],[FACE+.3,"breath_in",0.],[SHOE-.4,"cloth",-1.],[SHOE+.6,"cloth_soft",0.],[18.8,"cloth_soft",0.],[BAY,here+"bay.ogg",0.]]

## 월요일이면 여기부터 깎는다. 갓길 안쪽에 측량 말뚝과 끈이 서 있다.
func stakes() -> void:
	var wood := road.plain(Color(.72,.60,.42),.9)
	var red := road.plain(Color(.86,.22,.12),.8)
	var tape := road.plain(Color(.92,.80,.16),.7)
	var last := Vector3.ZERO
	for i in 6:
		var at := road.spot(458.+i*4.,-6.9-.25*float(i%2),.0)
		road.box(at+Vector3(0,.42,0),Vector3(.05,.84,.05),wood,i*.4)
		road.box(at+Vector3(0,.80,0),Vector3(.056,.10,.056),red,i*.4)
		if i>0:
			var way := at-last
			var line := road.box((at+last)*.5+Vector3(0,.70,0),Vector3(.006,.045,way.length()),tape)
			line.transform.basis = Basis.looking_at(way)
		last = at

static func gone(t: float) -> float:
	var row: Array = RUN[0]
	for one: Array in RUN:
		if one[0]<=t:
			row = one
	# 갓길 앞에서 저도 모르게 발을 뗐다가 다시 밟는다.
	return row[1]+row[2]*(t-row[0])-(9.*fade(t,BAY+.3,3.) if t>=BAY else 0.)

func inside(at: Vector3) -> Vector3:
	return car.transform*at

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
	var slows := float(t>BAY+.6 and t<BAY+2.6)
	car.lights(6. if deep else 0.,.9 if deep else 2.6*slows,0.)
	car.room.steer(turn_of(t))
	car.room.dials(46.-22.*(fade(t,BAY+.3,1.5)-fade(t,BAY+1.8,1.5)),1.)
	pose_all(t)
	found.visible = t>SHOE+.3 and t<BEHIND
	var holder: HareStoryActing = people.child if t<19.3 else people.mother
	var palm := holder.spot("middle_01_r" if t<19.3 else "middle_01_l")
	found.transform = Transform3D(Basis.from_euler(Vector3(-.5,-.9+.5*sin(t*1.1),.25)),car.transform.affine_inverse()*palm+Vector3(0,.01,.0))
	# 신발을 본 뒤로 굴을 나올 때까지 눈을 깜빡이지 않는다. 밤에도 그랬다.
	if t>SHOE+1. and t<OUTSIDE+1.5:
		people.father.person.face(speaking("father",t),0.)
