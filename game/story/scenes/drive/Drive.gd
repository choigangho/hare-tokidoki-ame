extends HareStoryFilm
## 밤 운전. 산길을 올라 오래된 터널을 지나고, 인도의 철문을 스쳐, 터널을 나와 갓길에 차를 세운다. 대사는 없다.
## 길과 터널은 story/road/Road.gd 에 있고 나중에 가족과 리조트로 갈 때도 쓴다.
## [시작, 그때의 자리 s, 빠르기 m/s]. 컷마다 필요한 데로 건너뛴다.
const RUN := [[0.,22.,13.],[6.5,120.,13.],[11.5,178.,13.],[16.,256.5,13.],[20.5,291.,13.],[26.,366.,13.],[31.5,424.,13.],[36.5,436.,13.]]
const STOP := 5.6
const PARK := -5.35
var road := HareStoryRoad.new()
var car := HareStoryCar.new()
var me := HareStoryPerson.make("husband")
var p: HareStoryActing
var beams: Array[SpotLight3D] = []
var tails := SpotLight3D.new()
var winks: Array[OmniLight3D] = []

func set_stage() -> void:
	add_child(road)
	add_child(car)
	car.furnish()
	car.room.belt()
	car.add_child(me)
	for x: float in [-.60,.60]:
		var beam := road.lamp(Vector3(x,.68,-2.24),Vector3(x*1.6,-.55,-30.),Color(1.,.93,.80),15.,34.,64.,.35,x>0.)
		beam.spot_attenuation = .8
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
	length = 48.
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
		way += .9*sin(clampf((t-37.3)/3.6,0.,1.)*TAU)
	return way+.025*sin(t*1.9)+.015*sin(t*4.3)

func drive() -> void:
	p = HareStoryActing.new(me)
	p.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	p.path = [[0.,Vector3(.37,-.01,-.15),180.],[60.,Vector3(.37,-.01,-.15),180.]]
	p.look = [[0.,33.2,.01,func(t: float) -> Vector3: return inside(Vector3(.30+.10*sin(t*.7),1.02,-6.))],
		[33.2,35.0,.28,func(_t: float) -> Vector3: return inside(Vector3(.03,1.24,-.42))],
		[35.3,60.,.35,func(_t: float) -> Vector3: return inside(Vector3(.1,1.0,-6.))]]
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
		side = lerpf(side,PARK,HareStoryActing.ease_in(k))
		yaw = 6.*k*(1.-k)*(HareStoryRoad.LANE-PARK)/28.
	var here := road.place(s)
	here.origin = road.spot(s,side,.02+.006*sin(s*.9)+.004*sin(s*2.3))
	var dip := .010*clampf((t-37.)/1.,0.,1.)*(1.-clampf((t-42.)/.35,0.,1.))
	here.basis = here.basis*Basis(Vector3.UP,yaw)*Basis.from_euler(Vector3(-dip+.0012*sin(s*.7),0,.0018*sin(s*.5)))
	car.transform = here
	road.tend(s if t<20.5 or t>=26. else 286.)
	var on := 1.-smoothstep(43.6,43.66,t)
	var brake := smoothstep(36.9,37.1,t)*(1.-smoothstep(43.0,43.1,t))
	car.lights(6.*on,(.9+2.6*brake)*on,0.)
	for beam in beams:
		beam.visible = on>0.
	tails.light_energy = (.7+1.8*brake)*on
	var wink := float(t>36.8 and t<42.6 and fposmod(t-36.8,.72)<.38)
	car.lights(6.*on,(.9+2.6*brake)*on,wink*3.)
	for one in winks:
		one.visible = wink>0.
		one.light_energy = .8
	car.room.steer(turn_of(t))
	car.room.dials(pace(t)*3.6,on)
	p.pose(t)
	var beat := fposmod(t,3.7)
	me.face(0.,clampf(1.-absf(beat-3.5)/.09,0.,1.))

# 스쳐 가는 철문을 눈으로 좇다가 뒷자리 창에서 놓친다.
func pass_by() -> Vector3:
	var at := car.global_transform.affine_inverse()*road.spot(HareStoryRoad.DOOR,HareStoryRoad.WALL.x,HareStoryRoad.WALK+1.0)
	var way := clampf(atan2(at.z-.10,.22-at.x),deg_to_rad(-52.),deg_to_rad(22.))
	return Vector3(.22-4.*cos(way),1.24,.10+4.*sin(way))

func film() -> void:
	shots = [
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(87.,2.75,.62),"to":car.global_transform*Vector3(0,.8,0) if t>.1 else road.spot(30.,-1.4,.8),"fov":lerpf(34.,42.,k),"blur":0.,"shake":.5,"dark":1.-HareStoryActing.ease_in(t/1.4)}],
		[6.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.24,1.10,-.60).lerp(Vector3(-.20,1.11,-.56),k)),"to":inside(Vector3(.34,1.13,.12)),"fov":44.,"focus":.95,"blur":.05,"shake":.4}],
		[11.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.03,1.185,.60).lerp(Vector3(-.02,1.18,.54),k)),"to":inside(Vector3(.12,1.02,-1.6)),"fov":50.,"focus":4.,"blur":.02,"shake":.4}],
		[16.,func(_t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(.22,1.20,.10)),"to":inside(pass_by()),"fov":44.,"focus":4.,"blur":.02,"shake":.5}],
		[20.5,func(_t: float,k: float) -> Dictionary: return {"eye":road.spot(281.6,-3.72,HareStoryRoad.WALK+1.22),"to":road.spot(290.,-3.95+.1*k,HareStoryRoad.WALK+.98),"fov":44.,"focus":5.,"blur":.0,"shake":.25}],
		[26.,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.75,1.18,5.6).lerp(Vector3(-.60,1.10,5.0),k)),"to":inside(Vector3(.05,.82,1.6)),"fov":40.,"blur":0.,"shake":.7}],
		[31.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(.10,1.13,-.62).lerp(Vector3(.12,1.13,-.58),k)),"to":inside(Vector3(.37,1.14,.12)),"fov":38.,"focus":.82,"blur":.05,"shake":.4}],
		[36.5,func(t: float,k: float) -> Dictionary: return {"eye":road.spot(486.,-3.1,1.0).lerp(road.spot(485.2,-3.2,1.05),k),"to":road.spot(462.,-3.7,1.25),"fov":31.,"blur":0.,"shake":.25,"dark":HareStoryActing.ease_in((t-46.)/1.6)}]]

func sound() -> void:
	var here := "res://story/scenes/drive/sound/"
	cues = [[0.,here+"pass.ogg",2.],[6.5,here+"cabin.ogg",0.],[20.5,here+"left.ogg",1.],[26.,here+"chase.ogg",-1.],[31.5,here+"dark.ogg",-1.],[32.75,here+"trunk.ogg",1.],[36.5,here+"stop.ogg",2.]]
