extends HareStoryFilm
## 밤 운전. 산길을 올라 오래된 터널을 지나고, 터널을 나와 갓길에 차를 세운다. 대사는 없다.
## 길과 터널은 story/road/Road.gd 에 있고 나중에 가족과 리조트로 갈 때도 쓴다.
## [시작, 그때의 자리 s, 빠르기 m/s]. 컷마다 필요한 데로 건너뛴다.
const RUN := [[0.,22.,13.],[6.5,120.,13.],[11.5,178.,13.],[16.,263.,13.],[19.3,366.,13.],[24.8,424.,13.],[29.8,436.,13.]]
const STOP := 5.6
var road := HareStoryRoad.new()
var slope := HareSlope.new()
var car := HareStoryCar.new()
var me := HareStoryPerson.make("husband")
var p: HareStoryActing
var beams: Array[SpotLight3D] = []
var tails := SpotLight3D.new()
var winks: Array[OmniLight3D] = []

func set_stage() -> void:
	# 차를 세우는 갓길의 비탈은 새벽 산 놀이에서 시체를 끌고 오르는 바로 그 비탈이다.
	road.wild = false
	add_child(road)
	add_child(slope)
	slope.transform = HareSlope.seat(road)
	slope.build()
	add_child(car)
	car.furnish()
	car.room.belt()
	# 앞 장면에서 사람을 친 차라 앞등이 하나만 켜진다.
	car.wreck()
	car.add_child(me)
	for x: float in [.60]:
		var beam := road.lamp(Vector3(x,.68,-2.24),Vector3(x*1.6,-.55,-30.),Color(1.,.93,.80),15.,34.,64.,.35,x>0.)
		beam.spot_attenuation = .8
		beam.light_specular = .22
		beam.reparent(car,false)
		beams.append(beam)
	tails.position = Vector3(0,.75,2.3)
	tails.light_color = Color(1.,.05,.02)
	tails.spot_range = 6.
	tails.spot_angle = 75.
	tails.rotation = Vector3(-.35,PI,0)
	tails.shadow_enabled = false
	car.add_child(tails)
	for z: float in [-2.25,2.35]:
		var one := OmniLight3D.new()
		one.position = Vector3(-.85,.75,z)
		one.light_color = Color(1.,.50,.10)
		one.omni_range = 5.
		car.add_child(one)
		winks.append(one)
	length = 41.3
	drive()
	film()
	sound()

static func gone(t: float) -> float:
	var row: Array = RUN[0]
	for one: Array in RUN:
		if one[0]<=t:
			row = one
	var k: float = t-row[0]
	if row==RUN[-1]:
		k = minf(k,STOP)
		return row[1]+row[2]*k*(1.-k/(2.*STOP))
	return row[1]+row[2]*k

static func pace(t: float) -> float:
	return 13.*(1.-clampf((t-RUN[-1][0])/STOP,0.,1.))

func inside(at: Vector3) -> Vector3:
	return car.global_transform*at

func turn_of(t: float) -> float:
	# 길이 굽는 만큼, 그리고 갓길로 들어설 때 운전대가 돈다.
	var s := gone(t)
	var way: float = HareStoryActing.curve(HareStoryRoad.BENDS,s)*22.
	if t>RUN[-1][0]:
		way += .9*sin(clampf((t-30.6)/3.6,0.,1.)*TAU)
	return way+.025*sin(t*1.9)+.015*sin(t*4.3)

func drive() -> void:
	p = HareStoryActing.new(me)
	p.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	p.path = [[0.,Vector3(.37,-.01,-.15),180.],[60.,Vector3(.37,-.01,-.15),180.]]
	p.look = [[0.,26.5,.01,func(t: float) -> Vector3: return inside(Vector3(.30+.10*sin(t*.7),1.02,-6.))],
		[26.5,28.3,.28,func(_t: float) -> Vector3: return inside(Vector3(.03,1.24,-.42))],
		[28.6,60.,.35,func(_t: float) -> Vector3: return inside(Vector3(.1,1.0,-6.))]]
	for one: Array in [["l",-1.],["r",1.]]:
		p.hold[one[0]] = [[-1.,99.,.01,func(t: float) -> Vector3:
			var g := car.room.grip_at(one[1]*1.25-turn_of(t))
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)]]
		p.grip[one[0]] = [[0.,.85]]

func act(t: float) -> void:
	var s := gone(t)
	var side := HareStoryRoad.LANE
	var yaw := 0.
	if t>=RUN[-1][0]:
		var k := clampf((s-444.)/28.,0.,1.)
		side = lerpf(side,HareStoryRoad.PARK.y,HareStoryActing.ease_in(k))
		yaw = 6.*k*(1.-k)*(HareStoryRoad.LANE-HareStoryRoad.PARK.y)/28.
	var here := road.place(s)
	here.origin = road.spot(s,side,.02+.006*sin(s*.9)+.004*sin(s*2.3))
	var dip := .010*clampf((t-30.3)/1.,0.,1.)*(1.-clampf((t-35.3)/.35,0.,1.))
	here.basis = here.basis*Basis(Vector3.UP,yaw)*Basis.from_euler(Vector3(-dip+.0012*sin(s*.7),0,.0018*sin(s*.5)))
	car.transform = here
	road.tend(s if t<16. or t>=19.3 else 286.)
	var on := 1.-smoothstep(36.9,36.96,t)
	var brake := smoothstep(30.2,30.4,t)*(1.-smoothstep(36.3,36.4,t))
	car.lights(6.*on,(.9+2.6*brake)*on,0.)
	for beam in beams:
		beam.visible = on>0.
	tails.light_energy = (.7+1.8*brake)*on
	var wink := float(t>30.1 and t<35.9 and fposmod(t-30.1,.72)<.38)
	car.lights(6.*on,(.9+2.6*brake)*on,wink*3.)
	for one in winks:
		one.visible = wink>0.
		one.light_energy = .8
	car.room.steer(turn_of(t))
	car.room.dials(pace(t)*3.6,on)
	p.pose(t)
	var beat := fposmod(t,3.7)
	me.face(0.,clampf(1.-absf(beat-3.5)/.09,0.,1.))

func film() -> void:
	shots = [
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(87.,2.75,.62),"to":car.global_transform*Vector3(0,.8,0) if t>.1 else road.spot(30.,-1.4,.8),"fov":lerpf(34.,42.,k),"blur":0.,"shake":.5,"dark":1.-HareStoryActing.ease_in(t/1.4)}],
		[6.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.24,1.10,-.60).lerp(Vector3(-.20,1.11,-.56),k)),"to":inside(Vector3(.34,1.13,.12)),"fov":44.,"focus":.95,"blur":.05,"shake":.4}],
		[11.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.03,1.185,.60).lerp(Vector3(-.02,1.18,.54),k)),"to":inside(Vector3(.12,1.02,-1.6)),"fov":50.,"focus":4.,"blur":.02,"shake":.4}],
		# 철문은 여기서 한 번, 차가 지나가는 화면 한쪽에만 보인다.
		[16.,func(_t: float,k: float) -> Dictionary: return {"eye":road.spot(279.5,-3.72,HareStoryRoad.WALK+1.30),"to":road.spot(296.,-1.9+.1*k,HareStoryRoad.WALK+.75),"fov":44.,"blur":.0,"shake":.25}],
		[19.3,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.75,1.18,5.6).lerp(Vector3(-.60,1.10,5.0),k)),"to":inside(Vector3(.05,.82,1.6)),"fov":40.,"blur":0.,"shake":.7}],
		[24.8,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(.10,1.13,-.62).lerp(Vector3(.12,1.13,-.58),k)),"to":inside(Vector3(.37,1.14,.12)),"fov":38.,"focus":.82,"blur":.05,"shake":.4}],
		[29.8,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(486.,-3.1,1.0).lerp(road.spot(485.2,-3.2,1.05),k),"to":road.spot(462.,-3.7,1.25),"fov":31.,"blur":0.,"shake":.25,"dark":HareStoryActing.ease_in((t-39.3)/1.6)}]]

func sound() -> void:
	var here := "res://story/scenes/drive/sound/"
	cues = [[0.,here+"pass.ogg",2.],[6.5,here+"cabin.ogg",0.],[16.,here+"left.ogg",1.],[19.3,here+"chase.ogg",-1.],[24.8,here+"dark.ogg",-1.],[26.05,here+"trunk.ogg",1.],[29.8,here+"stop.ogg",2.]]
