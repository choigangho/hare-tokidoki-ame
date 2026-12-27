extends HareStoryFilm
## 밤 산길에서 사람을 친다. 졸다가 굽은 길에서 삽을 짚고 선 남자를 치고, 내려서 확인하고, 신고하려다 술 때문에 못 하고,
## 다른 차가 오자 급히 트렁크에 싣는다. 대사는 없다. 이어서 scenes/drive 의 밤 운전과 터널로 넘어간다.
## 좌표는 차가 멈춘 자리의 길 가운데가 원점이고 앞이 -Z 다(길 거리 s 로는 STOP).
const STOP := -186.
const LANE := HareStoryRoad.LANE
## [시작, 그때의 자리 s, 빠르기]. 마지막 줄에서 HIT 에 치고 그때부터 멈춘다.
const RUN := [[0.,-322.,13.],[6.,-318.,13.],[13.,-252.,13.]]
const HIT := 16.83
const BRAKE := 2.49
const OUT := 27.
const LOAD := 62.3
## 남자가 서 있던 자리와 쓰러진 자리
const STOOD := Vector2(-200.,-1.95)
const FEET := Vector3(-1.5,.03,-9.2)
## 마주 오는 차가 곁을 지나는 때
const PASS := 69.
var road := HareStoryRoad.new()
var car := HareStoryCar.new()
var other: Node3D
var driver := HareStoryPerson.make("husband")
var me := HareStoryPerson.make("husband")
var man := HareStoryPerson.make("stranger")
var bundle := HareBundle.new()
var d: HareStoryActing
var p: HareStoryActing
var m: HareStoryActing
var shovel: Node3D
var phone := Node3D.new()
var glow := OmniLight3D.new()
var beams: Array[SpotLight3D] = []
var others: Array[SpotLight3D] = []
var tails := SpotLight3D.new()
var flares: Array[MeshInstance3D] = []
var coming := SpotLight3D.new()
var hurt := -1.
var boot := OmniLight3D.new()

func set_stage() -> void:
	road.transform = road.place(STOP).affine_inverse()
	add_child(road)
	add_child(car)
	car.furnish()
	car.room.belt()
	car.add_child(driver)
	for x: float in [-.60,.60]:
		beams.append(headlight(car,x,15.))
	tails.position = Vector3(0,.75,2.3)
	tails.light_color = Color(1.,.05,.02)
	tails.spot_range = 6.
	tails.spot_angle = 75.
	tails.rotation = Vector3(-.35,PI,0)
	tails.shadow_enabled = false
	car.add_child(tails)
	# 뚜껑을 열면 켜지는 짐칸의 작은 등
	boot.position = Vector3(-.50,.86,1.25)
	boot.light_color = Color(1.,.82,.58)
	boot.light_energy = .8
	boot.omni_range = 1.6
	boot.shadow_enabled = true
	car.add_child(boot)
	other = load("res://world/roads/CityCar.gd").new()
	other.make("wagon",Color("8b8f90"))
	add_child(other)
	for x: float in [-.6,.6]:
		others.append(headlight(other,x,16.))
	for x: float in [-.6,.6]:
		for one: Array in [[-2.26,Color(1.,.95,.86),26.],[2.26,Color(1.,.04,.02),3.]]:
			var bulb := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = .075
			ball.height = .13
			bulb.mesh = ball
			bulb.material_override = road.plain(one[1],.5,0.,one[2])
			bulb.position = Vector3(x,.70,one[0])
			other.add_child(bulb)
		var shine := MeshInstance3D.new()
		var card := QuadMesh.new()
		shine.mesh = card
		var halo := StandardMaterial3D.new()
		var fade := GradientTexture2D.new()
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(.5,.5)
		fade.fill_to = Vector2(.5,0.)
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color(1,1,1),Color(.30,.29,.27),Color(.05,.05,.045),Color(0,0,0)])
		fade.gradient.offsets = PackedFloat32Array([0.,.14,.45,1.])
		halo.albedo_texture = fade
		halo.albedo_color = Color(2.6,2.4,2.1)
		halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		halo.billboard_keep_scale = true
		shine.material_override = halo
		shine.position = Vector3(x,.70,-2.4)
		other.add_child(shine)
		flares.append(shine)
	coming.light_color = Color(1.,.95,.86)
	coming.spot_range = 90.
	coming.spot_angle = 30.
	coming.spot_attenuation = .5
	coming.shadow_enabled = true
	coming.shadow_blur = 1.4
	coming.light_volumetric_fog_energy = .2
	add_child(coming)
	add_child(me)
	add_child(man)
	add_child(bundle)
	var tool := HareBodyShovel.new()
	shovel = tool.build()
	tool.free()
	add_child(shovel)
	make_phone()
	lay_in_trunk()
	length = 73.6
	drive()
	walk()
	fall()
	film()
	sound()

func headlight(on: Node3D,x: float,power: float) -> SpotLight3D:
	var beam := road.lamp(Vector3(x,.68,-2.24),Vector3(x*1.6,-.55,-30.),Color(1.,.93,.80),power,34.,64.,.35,x>0.)
	beam.spot_attenuation = .8
	beam.reparent(on,false)
	beam.transform = Transform3D(Basis.looking_at(Vector3(x*.6,-1.23,-27.76)),Vector3(x,.68,-2.30))
	return beam

func make_phone() -> void:
	# 켜진 화면에 110 과 거는 단추만 있다.
	add_child(phone)
	for row: Array in [[Vector3(.072,.150,.008),Vector3(0,0,-.0045),road.plain(Color(.02,.02,.022),.25)],[Vector3(.066,.142,.0006),Vector3.ZERO,road.plain(Color(.050,.058,.075),.3,0.,1.)]]:
		var part := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = row[0]
		part.mesh = mesh
		part.position = row[1]
		part.material_override = row[2]
		phone.add_child(part)
	var digits := Label3D.new()
	digits.text = "110"
	digits.font = HareFonts.of("PretendardJP-Medium.otf")
	digits.font_size = 96
	digits.pixel_size = .00024
	digits.outline_size = 0
	digits.position = Vector3(0,.032,.0012)
	digits.modulate = Color(1.6,1.6,1.65)
	phone.add_child(digits)
	var call_ := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = .0095
	disc.bottom_radius = .0095
	disc.height = .0006
	call_.mesh = disc
	call_.rotation.x = PI*.5
	call_.position = Vector3(0,-.043,.0008)
	call_.material_override = road.plain(Color(.06,.62,.20),.4,0.,1.6)
	phone.add_child(call_)
	glow.position = Vector3(0,.01,.05)
	glow.light_color = Color(.70,.80,1.)
	glow.light_energy = .11
	glow.omni_range = 1.1
	glow.omni_attenuation = 1.2
	phone.add_child(glow)

# 새벽 산에서 트렁크를 열었을 때와 같은 자세
func lay_in_trunk() -> void:
	var lying := Transform3D(Basis.IDENTITY,Vector3(LANE,.02,0))*Transform3D(Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK),Vector3(-1.19,.59,1.2))
	bundle.build(lying)
	bundle.still(true)
	bundle.fold(lying,1.5,1.)
	bundle.arms(lying,1.15,.9,.5)

# ---------------------------------------------------------------- 차
static func gone(t: float) -> float:
	var row: Array = RUN[0]
	for one: Array in RUN:
		if one[0]<=t:
			row = one
	if t<HIT:
		return row[1]+row[2]*(t-row[0])
	var k := minf(t-HIT,BRAKE)
	return STOP-13.*(BRAKE-k)*(BRAKE-k)/(2.*BRAKE)

func at(s: float,x: float,y := 0.) -> Vector3:
	return road.transform*road.spot(s,x,y)

func inside(v: Vector3) -> Vector3:
	return car.global_transform*v

func sway(t: float) -> float:
	# 졸음에 차가 천천히 차로를 벗어났다 돌아온다.
	return (.42*sin(t*1.05)+.10*sin(t*2.3))*(1.-smoothstep(HIT-2.2,HIT-.6,t))

func turn_of(t: float) -> float:
	var way: float = HareStoryActing.curve(HareStoryRoad.BENDS,gone(t))*22.
	if t>=HIT:
		return way-.55*smoothstep(0.,.18,t-HIT)*(1.-smoothstep(.5,1.6,t-HIT))
	return way+.10*cos(t*1.05)+.02*sin(t*4.3)

func move_car(t: float) -> void:
	var s := gone(t)
	var here := road.transform*road.place(s)
	here.origin = at(s,LANE+sway(t),.02+(.006*sin(s*.9)+.004*sin(s*2.3))*float(t<HIT+BRAKE))
	var k := t-HIT
	var dip := 0.
	var kick := 0.
	if k>=0.:
		# 부딪치며 덜컥하고, 앞으로 숙였다가 멈추면서 되돌아온다.
		dip = .030*smoothstep(0.,.25,k)*(1.-smoothstep(BRAKE-.12,BRAKE+.12,k))-.010*sin(clampf((k-BRAKE)/.55,0.,1.)*PI)
		kick = .028*exp(-k*7.)*sin(k*38.)
	here.basis = here.basis*Basis.from_euler(Vector3(-dip-kick,.42*.08*cos(t*1.05)*float(k<0.)*(1.-smoothstep(HIT-2.2,HIT-.6,t)),kick*.8+.0018*sin(s*.5)))
	car.transform = here
	var now := 1. if k>=0. else 0.
	if now!=hurt:
		hurt = now
		car.wreck(now)
	beams[0].visible = k<0.
	var brake := smoothstep(.03,.10,k)*(1.-smoothstep(OUT-4.,OUT-3.9,t))
	car.lights(6.,.9+2.6*brake,0.)
	tails.light_energy = .7+1.8*brake
	car.room.steer(turn_of(t))
	car.room.dials(13.*3.6*clampf(1.-k/BRAKE,0.,1.) if k>=0. else 47.,1.)
	var opened := 0.
	if t>=57.3 and t<LOAD+4.6:
		opened = 1.-pow(clampf((t-(LOAD+3.3))/.45,0.,1.),2.)
	car.open_trunk(opened)
	boot.visible = opened>.05
	other.visible = t>40.
	for beam in others:
		beam.visible = other.visible
	if other.visible:
		var far := STOP+(PASS-t)*12.
		var there := road.transform*road.place(far)
		there.origin = at(far,1.45,.02)
		there.basis = there.basis*Basis(Vector3.UP,PI)
		other.transform = there
		var gap := absf((PASS-t)*12.)
		for one in flares:
			one.visible = t<PASS and t>52.9
			one.scale = Vector3.ONE*(.55+gap*.022)
	# 아직 먼 차의 불빛은 등의 거리 줄임만으로는 닿지 않아 따로 비춘다.
	coming.visible = t>52.9 and t<PASS-2.2
	if coming.visible:
		coming.light_energy = lerpf(.6,5.,pow(clampf((t-52.9)/12.,0.,1.),1.5))*(1.-smoothstep(PASS-3.4,PASS-2.2,t))
		coming.look_at_from_position(at(STOP+minf((PASS-t)*12.,46.),1.45,.75),Vector3(-.8,1.,-3.))
	# 등 뒤의 앞등이 만든 그림자가 길에 선 다른 사람처럼 보여서 이 컷만 끈다.
	beams[1].shadow_enabled = t<52.6 or t>=55.1

# ---------------------------------------------------------------- 운전석의 주인공
func drive() -> void:
	d = HareStoryActing.new(driver)
	d.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	d.path = [[0.,Vector3(.37,-.01,-.15),180.],[90.,Vector3(.37,-.01,-.15),180.]]
	# 고개가 스르르 떨어졌다가 화들짝 든다. 두 번째에는 드는 것이 늦다.
	d.bend = {
		"neck_01":[[6.,Vector3(4,0,0)],[8.2,Vector3(5,0,2)],[10.4,Vector3(19,0,6)],[10.62,Vector3(-3,0,0)],[11.6,Vector3(3,0,0)],[13.3,Vector3(6,0,2)],[15.7,Vector3(22,0,7)],[16.42,Vector3(23,0,7)],[16.62,Vector3(-5,0,0)],[HIT,Vector3(-5,0,0)],[HIT+.14,Vector3(24,0,0)],[HIT+.5,Vector3(8,0,0)],[HIT+2.4,Vector3(10,0,0)],[HIT+2.75,Vector3(-5,0,0)],[21.,Vector3(4,0,0)]],
		"Head":[[6.,Vector3(2,0,0)],[10.4,Vector3(14,0,4)],[10.62,Vector3(-2,0,0)],[13.3,Vector3(3,0,0)],[15.7,Vector3(16,0,5)],[16.42,Vector3(16,0,5)],[16.62,Vector3(-3,0,0)],[HIT,Vector3(-3,0,0)],[HIT+.16,Vector3(16,0,0)],[HIT+.6,Vector3(2,0,0)]],
		"spine_01":[[HIT-.02,Vector3.ZERO],[HIT+.16,Vector3(13,0,0)],[HIT+2.3,Vector3(9,0,0)],[HIT+2.8,Vector3(-2,0,0)],[21.5,Vector3(0,0,0)],[24.5,Vector3(5,0,0)]],
		"spine_03":[[HIT-.02,Vector3.ZERO],[HIT+.16,Vector3(10,0,0)],[HIT+2.3,Vector3(5,0,0)],[HIT+2.8,Vector3(0,0,0)],[24.5,Vector3(4,0,0)]]}
	for one: Array in [["l",-1.],["r",1.]]:
		d.hold[one[0]] = [[-1.,99.,.01,func(t: float) -> Vector3:
			var g := car.room.grip_at(one[1]*1.25-turn_of(t))
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)]]
		d.grip[one[0]] = [[0.,.85]]

func eyelids(t: float) -> float:
	if t>=16.45:
		return 0.
	var down: float = HareStoryActing.curve([[6.,.28],[7.6,.35],[8.2,.95],[8.7,.40],[9.4,.55],[10.0,1.],[10.45,1.],[10.6,0.],[11.7,.18],[13.2,.45],[14.6,1.],[16.42,1.]],t)
	return down

# ---------------------------------------------------------------- 내린 주인공
func walk() -> void:
	p = HareStoryActing.new(me)
	p.clips = [[-1.,"Walk_Loop",0.,.80,.1],[32.3,"Idle_Loop",.2,.9,.5],[33.4,"Fixing_Kneeling",.95,.12,.01],[42.5,"Idle_Loop",0.,1.,.01],[57.3,"Walk_Loop",0.,-.78,.01],[LOAD,"Idle_Loop",0.,1.,.01]]
	p.path = [[OUT,Vector3(-.25,.03,-3.2),183.],[32.2,Vector3(-.95,.03,-8.5),190.],[32.8,Vector3(-.98,.03,-8.66),196.,1],[33.39,Vector3(-.98,.03,-8.66),196.],[33.4,Vector3(-1.42,.03,-10.12),-86.],[42.49,Vector3(-1.42,.03,-10.12),-86.],
		[42.5,Vector3(-.75,.03,-9.7),120.],[53.0,Vector3(-.75,.03,-9.7),120.],[54.0,Vector3(-.75,.03,-9.7),168.,1],[57.29,Vector3(-.75,.03,-9.7),168.],
		[57.3,Vector3(-.12,.03,-1.6),180.],[LOAD-.01,Vector3(-.12,.03,2.75),180.],[LOAD,Vector3(LANE+.05,.03,2.74),180.],[80.,Vector3(LANE+.05,.03,2.74),180.]]
	p.plant = [[32.3,0.],[32.6,1.],[33.38,1.],[33.4,0.],[42.49,0.],[42.5,1.],[57.29,1.],[57.3,0.],[LOAD-.01,0.],[LOAD,1.]]
	p.steps.l = [[0.,Vector3(-1.08,.03,-8.70),192.],[42.4,Vector3(-.71,.03,-9.82),128.],[53.7,Vector3(-.86,.03,-9.72),172.],[LOAD-.1,Vector3(LANE-.05,.03,2.88),186.]]
	p.steps.r = [[0.,Vector3(-.87,.03,-8.62),202.],[42.4,Vector3(-.83,.03,-9.62),112.],[53.4,Vector3(-.64,.03,-9.68),162.],[LOAD-.1,Vector3(LANE+.16,.03,2.84),174.]]
	p.sink = [[57.29,Vector3.ZERO],[57.3,Vector3(0,-.10,0)],[LOAD-.01,Vector3(0,-.10,0)],[LOAD,Vector3(0,-.05,0)]]
	p.bend = {
		"spine_01":[[OUT,Vector3(3,0,0)],[33.39,Vector3(9,0,0)],[33.4,Vector3(4,0,0)],[39.8,Vector3(5,0,0)],[40.5,Vector3(-9,0,0)],[42.49,Vector3(-9,0,0)],[42.5,Vector3(5,0,0)],[52.,Vector3(8,0,0)],[53.6,Vector3(0,0,0)],[57.29,Vector3(4,0,0)],[57.3,Vector3(34,0,0)],[LOAD-.01,Vector3(34,0,0)],[LOAD,Vector3(22,0,0)],[LOAD+1.6,Vector3(22,0,0)],[LOAD+2.6,Vector3(8,0,0)],[LOAD+3.4,Vector3(8,0,0)],[LOAD+4.,Vector3(24,0,0)]],
		"spine_03":[[42.49,Vector3.ZERO],[42.5,Vector3(5,0,0)],[53.6,Vector3.ZERO],[57.29,Vector3.ZERO],[57.3,Vector3(14,0,0)],[LOAD-.01,Vector3(14,0,0)],[LOAD,Vector3(9,0,0)],[LOAD+2.6,Vector3(4,0,0)],[LOAD+4.,Vector3(12,0,0)]]}
	p.look = [[OUT,57.3,.01,func(t: float) -> Vector3: return gaze(t)],[LOAD,LOAD+3.,.01,func(_t: float) -> Vector3: return Vector3(LANE,.45,1.6)],
		[PASS-1.4,PASS+1.2,.5,func(_t: float) -> Vector3: return Vector3(1.2,.9,1.2)],[PASS+1.8,90.,.7,func(_t: float) -> Vector3: return Vector3(LANE,.8,1.6)]]
	p.hold.r = [[33.4,42.49,.01,func(t: float) -> Vector3: return touch(t,.18)],
		[42.5,52.6,.01,func(t: float) -> Transform3D: return hand_with_phone(t)],
		[57.3,LOAD-.01,.01,func(t: float) -> Vector3: return grab(t,.13)],
		[LOAD,LOAD+1.2,.01,func(t: float) -> Vector3: return Vector3(LANE+.30,.76+.02*sin(t*5.),2.02+.05*sin(t*3.))],
		[LOAD+1.3,LOAD+2.6,.2,func(t: float) -> Vector3: return along_shovel(t,.80)],
		[LOAD+2.8,90.,.3,func(_t: float) -> Vector3: return lid_edge(.20)]]
	p.hold.l = [[33.4,42.49,.01,func(t: float) -> Vector3: return touch(t,-.10)],
		[48.3,50.9,.45,func(t: float) -> Transform3D: return cupped(t)],
		[57.3,LOAD-.01,.01,func(t: float) -> Vector3: return grab(t,-.13)],
		[LOAD,LOAD+1.2,.01,func(t: float) -> Vector3: return Vector3(LANE-.18,.74+.02*sin(t*5.+1.),2.0+.05*sin(t*3.))],
		[LOAD+1.3,LOAD+2.6,.2,func(t: float) -> Vector3: return along_shovel(t,.38)],
		[LOAD+2.8,90.,.3,func(_t: float) -> Vector3: return lid_edge(-.24)]]
	p.grip.r = [[OUT,.45],[33.4,.25],[42.4,.3],[42.5,.34],[52.6,.45],[57.2,.5],[57.3,1.],[LOAD-.01,1.],[LOAD,.3],[LOAD+1.3,.9],[LOAD+2.7,.4],[LOAD+4.,.15]]
	p.grip.l = [[OUT,.45],[33.4,.3],[42.5,.45],[48.4,.50],[51.,.4],[57.2,.5],[57.3,1.],[LOAD-.01,1.],[LOAD,.3],[LOAD+1.3,.9],[LOAD+2.7,.4],[LOAD+4.,.15]]

# 보는 곳이 옮겨 가는 차례
func gaze(t: float) -> Vector3:
	var lying := FEET+Vector3(-.75,.2,-1.1)
	if t<42.5:
		# 얼굴을 보다가 삽으로 눈이 간다.
		return (m.spot("Head") if t>33.4 else lying).lerp(shovel.global_position,HareStoryActing.ease_in((t-37.6)/.5)*(1.-HareStoryActing.ease_in((t-39.2)/.4)))
	var screen := phone.global_position
	var up := Vector3(-.4,2.2,-60.)
	if t<53.:
		return screen
	if t<55.3:
		return screen.lerp(up,HareStoryActing.ease_in((t-53.)/.45))
	return up.lerp(lying+Vector3(0,1.25,0),HareStoryActing.ease_in((t-55.3)/.35)).lerp(Vector3(-1.2,.9,0.),HareStoryActing.ease_in((t-56.3)/.4))

func touch(t: float,far: float) -> Vector3:
	var chest := m.spot("spine_03")+Vector3(.10,.14,0)-Vector3(.35,0,.94)*(far-.04)
	var shake := Vector3(-.02,.012,0)*sin(t*13.)*(HareStoryActing.ease_in((t-35.2)/.3)-HareStoryActing.ease_in((t-36.4)/.3))
	var back := HareStoryActing.ease_in((t-39.9)/.4)
	return (chest+shake+Vector3(0,.16*(1.-HareStoryActing.ease_in((t-34.)/.7)),0)).lerp(Vector3(-1.66,.50,-10.12-far*.8),back)

func ahead() -> Vector3:
	return me.global_transform.basis.z.normalized()

func hand_with_phone(t: float) -> Transform3D:
	var f := ahead()
	var side := Vector3.UP.cross(f)
	# 걸려다 만다: 엄지가 닿을 듯하다가, 숨을 맡아 본 뒤 천천히 내린다.
	var low := HareStoryActing.ease_in((t-51.3)/1.2)
	var spot := me.global_position+f*(.40-.08*low)-side*(.06+.10*low)+Vector3.UP*(1.17-.32*low)
	spot += Vector3(sin(t*29.),sin(t*33.+1.),sin(t*25.))*.0013
	var palm := (-f*.86+Vector3.UP*.50+side*.10).normalized()
	return Transform3D(facing(palm,(Vector3.UP+side*.22).normalized()),spot)

func cupped(_t: float) -> Transform3D:
	# 손을 오므려 입에 대고 숨을 내쉰다.
	var f := ahead()
	var side := Vector3.UP.cross(f)
	var mouth := p.spot("Head")+Vector3(0,.02,0)+f*.10
	var turn := facing((-f+Vector3.UP*.1).normalized(),(Vector3.UP*.85-side*.5).normalized())
	turn.x = -turn.x
	turn.z = -turn.z
	return Transform3D(turn,mouth+f*.070+side*.095-Vector3.UP*.195)

static func facing(palm: Vector3,up: Vector3) -> Basis:
	up = (up-palm*up.dot(palm)).normalized()
	return Basis(-palm,up,(-palm).cross(up))

func grab(t: float,side: float) -> Vector3:
	return p.place(t).origin+Vector3(side,.60+.02*sin(t*9.),-.40-.03*sin(t*4.5))

func lid_edge(side: float) -> Vector3:
	return car.lid.global_transform*Vector3(side,.02 if now_shut else -.20,.60 if now_shut else .70)

var now_shut := false

# ---------------------------------------------------------------- 남자
func fall() -> void:
	m = HareStoryActing.new(man)
	var there := at(STOOD.x,STOOD.y,.03)
	m.clips = [[-1.,"Idle_Loop",.4,.8,.1],[HIT,"Death01",2.3,0.,.01]]
	m.path = [[0.,there,52.],[HIT-.01,there,52.],[HIT,FEET,35.],[90.,FEET,35.]]
	m.bend = {"spine_01":[[HIT-.01,Vector3(13,0,0)],[HIT,Vector3.ZERO]],"spine_03":[[HIT-.01,Vector3(9,0,0)],[HIT,Vector3.ZERO]],
		"Head":[[16.1,Vector3(10,0,0)],[16.45,Vector3(-4,0,0)],[HIT-.01,Vector3(-4,0,0)],[HIT,Vector3(-16,24,8)]]}
	m.look = [[16.05,HIT,.22,func(t: float) -> Vector3: return car.global_transform*Vector3(.2,1.,-2.)]]
	# 두 손으로 삽자루 끝을 짚고 서 있다가 불빛에 한 팔을 든다.
	m.hold.r = [[-1.,HIT,.01,func(_t: float) -> Vector3: return stand_shovel()*Vector3(0,1.10,.02)]]
	m.hold.l = [[-1.,16.3,.2,func(_t: float) -> Vector3: return stand_shovel()*Vector3(.02,1.13,-.03)],[16.35,HIT,.2,func(_t: float) -> Vector3: return m.spot("Head")+(car.global_position-m.spot("Head")).normalized()*.26+Vector3(0,.05,0)]]
	m.grip.r = [[HIT-.01,.8],[HIT,.35]]
	m.grip.l = [[16.2,.8],[16.4,.15],[HIT,.30]]

func stand_shovel() -> Transform3D:
	var base := Transform3D(Basis(Vector3.UP,deg_to_rad(52.)),at(STOOD.x,STOOD.y,.03))
	return base*Transform3D(Basis(Vector3.RIGHT,-.10)*Basis(Vector3.UP,PI),Vector3(0,0,.40))

const REST_SPOT := Vector3(-.35,.045,-8.90)
func film_shovel(t: float) -> void:
	# 날 끝이 원점, 자루가 +Y
	shovel.visible = t<57.3 or t>LOAD+1.2
	if t<HIT:
		shovel.transform = stand_shovel()
		return
	if t<57.3:
		# 아스팔트를 긁으며 돌다가 멈춘다.
		var k := t-17.5
		var left := exp(-maxf(k,0.)*1.9)
		var turn := -.95+left*7.
		var flat := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,PI*.5)
		var hop := .05*absf(sin(k*11.))*left*left
		shovel.transform = Transform3D(flat*Basis(Vector3.UP,.12+left*.5*sin(k*9.)),REST_SPOT+Vector3(-.5,0,7.6)*left+Vector3(0,hop,0))
		return
	shovel.transform = put_in(t)

## 짐칸 속 삽: 날은 머리 쪽 바닥, 손잡이는 정강이 위. 차 기준
const TRUNK_SHOVEL := [Vector3(.50,.42,1.83),Vector3(-.50,.71,1.99)]
func put_in(t: float) -> Transform3D:
	var k := HareStoryActing.ease_in((t-(LOAD+1.35))/1.15)
	var low: Vector3 = car.global_transform*TRUNK_SHOVEL[0]
	var high: Vector3 = car.global_transform*TRUNK_SHOVEL[1]
	var from_low := Vector3(LANE+.42,.98,2.34)
	var from_high := Vector3(LANE-.52,1.16,2.44)
	low = from_low.lerp(low,k)
	high = from_high.lerp(high,k)
	var y := (high-low).normalized()
	var z := (Vector3.UP-y*y.y).normalized()
	return Transform3D(Basis(y.cross(z),y,z),low)

func along_shovel(t: float,far: float) -> Vector3:
	return put_in(t)*Vector3(0,far,0)+Vector3(0,.05,.05)

func drag(t: float) -> void:
	# 두 손목을 잡혀 등으로 끌린다. 윗몸은 조금 들리고 발뒤꿈치가 바닥을 긁는다.
	var lead := p.place(t).origin
	var tilt := Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,deg_to_rad(10.))
	man.transform = Transform3D(tilt.scaled(Vector3.ONE*man.scale.x),Vector3(lead.x,.03,lead.z-2.02)+Vector3(.02*sin(t*2.2),0,.02*sin(t*4.5)))
	for side: String in ["l","r"]:
		m.reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,grab(t,.12 if side=="l" else -.12)+Vector3(0,-.03,-.06),1.)
	m.bones.force_update_all_bone_transforms()

# ---------------------------------------------------------------- 그 순간의 모습
func act(t: float) -> void:
	now_shut = t>LOAD+3.75
	move_car(t)
	road.tend(gone(t))
	driver.visible = t<OUT
	me.visible = t>=OUT
	if driver.visible:
		d.pose(t)
		driver.face(.10 if t>HIT else .06*eyelids(t),maxf(eyelids(t),1. if t>HIT+3. and fposmod(t,4.1)<.10 else 0.))
	man.visible = (t>13. and t<HIT) or (t>=22.5 and t<LOAD)
	if man.visible:
		m.pose(t)
		man.face(.14 if t>HIT else 0.,.35 if t>HIT else 0.)
	film_shovel(t)
	if me.visible:
		p.pose(t)
		if t<57.3 and t>=42.5:
			hold_phone(t)
			p.pose(t)
		me.face(.16 if t>48.7 and t<50.2 else .08,1. if fposmod(t,3.9)<.10 or fposmod(t,5.7)<.10 else 0.)
	if t>=57.3 and t<LOAD:
		drag(t)
	phone.visible = t>=42.5 and t<57.3
	if phone.visible:
		hold_phone(t)
	bundle.visible = t>=LOAD
	# 앞으로 던져 넣은 몸을 안쪽으로 밀어 넣는다.
	bundle.who.position = Vector3(0,0,.10*(1.-HareStoryActing.ease_in((t-LOAD)/1.1)))

func hold_phone(t: float) -> void:
	var h := p.frame("hand_r")
	var palm := -h.basis.x
	var up := h.basis.y
	phone.transform = Transform3D(Basis(up.cross(palm),up,palm),h.origin+up*.120+palm*.034)
	glow.visible = t<54.4

# ---------------------------------------------------------------- 카메라
func film() -> void:
	shots = [
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":at(-262.,2.75,.70),"to":inside(Vector3(0,.8,0)),"fov":lerpf(30.,40.,k),"blur":0.,"shake":.4,"dark":1.-HareStoryActing.ease_in(t/1.4)}],
		[6.,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.16,1.11,-.60).lerp(Vector3(-.10,1.11,-.55),k)),"to":inside(Vector3(.36,1.12,.12)),"fov":40.,"focus":.88,"blur":.05,"shake":.4}],
		[13.,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.03,1.185,.60).lerp(Vector3(-.02,1.18,.50),k)),"to":inside(Vector3(.10,1.03,-1.6)),"fov":46.,"focus":5.,"blur":.02,"shake":.4}],
		[HIT,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(-.12,1.12,-.56))+Vector3(.4,1.,.3)*.030*exp(-(t-HIT)*5.)*sin((t-HIT)*70.),"to":inside(Vector3(.35,1.08,.08)),"fov":50.,"focus":.85,"blur":.04,"shake":2.}],
		[17.5,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-.50,.17,-9.75),"to":Vector3(-1.15,.42,-2.).lerp(Vector3(-1.10,.40,-2.),k),"fov":36.,"focus":2.6,"blur":.02,"shake":.35}],
		[22.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.02,1.25,.50).lerp(Vector3(-.02,1.25,.42),k)),"to":inside(Vector3(.02,1.02,-1.6)),"fov":44.,"focus":7.,"blur":.02,"shake":.25}],
		[OUT,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-3.05,.30,-12.7).lerp(Vector3(-2.95,.30,-12.6),k),"to":Vector3(-1.25,.85,-6.),"fov":38.,"focus":3.4,"blur":.02,"shake":.3}],
		[33.4,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-3.55,.72,-8.75).lerp(Vector3(-3.45,.70,-8.85),k),"to":Vector3(-1.75,.62,-10.1),"fov":36.,"focus":2.2,"blur":.03,"shake":.3}],
		[37.0,func(_t: float,k: float) -> Dictionary: return {"eye":m.spot("hand_r")+Vector3(-.30,.34,.34).lerp(Vector3(-.28,.31,.31),k),"to":m.spot("middle_01_r"),"fov":30.,"focus":.52,"blur":.05,"shake":.3}],
		[38.8,func(_t: float,k: float) -> Dictionary: return {"eye":REST_SPOT+Vector3(.45,.42,-.50).lerp(Vector3(.40,.38,-.46),k),"to":REST_SPOT+Vector3(-.12,0,.10),"fov":36.,"focus":.75,"blur":.05,"shake":.3}],
		[40.3,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-3.35,.80,-9.0),"to":Vector3(-1.65,.66,-10.1),"fov":32.,"focus":2.,"blur":.03,"shake":.5}],
		[42.5,func(_t: float,k: float) -> Dictionary:
			var f := ahead()
			var side := Vector3.UP.cross(f)
			return {"eye":me.global_position+Vector3.UP*1.60-f*(.20-.03*k)-side*.36+Vector3.UP*.06,"to":phone.global_position+Vector3.UP*.02,"fov":30.,"focus":.62,"blur":.06,"shake":.4}],
		[46.6,func(_t: float,k: float) -> Dictionary:
			var f := ahead()
			var side := Vector3.UP.cross(f)
			return {"eye":me.global_position+Vector3.UP*lerpf(1.36,1.38,k)+f*1.15+side*.28,"to":p.spot("Head")+Vector3(0,.01,0),"fov":31.,"focus":1.12,"blur":.05,"shake":.4}],
		[52.6,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-.40,1.30,-6.0).lerp(Vector3(-.42,1.31,-6.3),k),"to":Vector3(.25,1.36,-20.),"fov":36.,"focus":3.,"blur":.0,"shake":.3}],
		[55.1,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-.95,1.44,-11.2).lerp(Vector3(-.92,1.44,-11.1),k),"to":p.spot("Head")+Vector3(0,.0,0),"fov":32.,"focus":1.45,"blur":.04,"shake":.6}],
		[57.3,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.55,.36,4.9).lerp(Vector3(1.45,.36,4.8),k),"to":Vector3(-.25,.62,.6),"fov":40.,"focus":3.4,"blur":.02,"shake":.8}],
		[LOAD,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(LANE+1.02,1.62,3.05).lerp(Vector3(LANE+.98,1.58,3.0),k),"to":Vector3(LANE+.02,.62,1.75),"fov":38.,"focus":2.1,"blur":.03,"shake":.5}],
		[LOAD+2.65,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(-.50,.76,1.07)),"to":inside(Vector3(.14,1.02,2.7)),"fov":70.,"focus":1.4,"blur":.01,"shake":.2,"dark":HareStoryActing.ease_in((t-(LOAD+3.72))/.06)}],
		[LOAD+4.6,func(t: float,k: float) -> Dictionary: return {"eye":Vector3(3.35,1.22,-2.6).lerp(Vector3(3.35,1.22,-2.2),k),"to":Vector3(-1.15,.95,1.9),"fov":38.,"blur":0.,"shake":.3,"dark":HareStoryActing.ease_in((t-71.9)/1.4)}]]

func sound() -> void:
	var here := "res://story/scenes/strike/sound/"
	var kept := "res://story/scenes/parking/sound/"
	var step := "res://assets/audio/sfx/step_concrete_%d.ogg"
	cues = [[0.,kept+"night.ogg",-26.],[0.,here+"come.ogg",1.],[6.,here+"doze.ogg",0.],[HIT,here+"hit.ogg",2.],[19.35,here+"idle_in.ogg",-2.],[OUT-.1,here+"idle.ogg",-4.],
		[25.9,kept+"latch.ogg",-9.],[33.5,kept+"cloth.ogg",-6.],[39.9,kept+"cloth.ogg",-7.],[42.6,kept+"cloth.ogg",-13.],[48.7,here+"breath.ogg",-9.],[53.,here+"other.ogg",1.],[55.2,kept+"cloth.ogg",-12.],
		[57.3,kept+"drag.ogg",-4.],[LOAD+.05,kept+"fall.ogg",-6.],[LOAD+.3,kept+"cloth.ogg",-3.],[LOAD+2.3,here+"shovel.ogg",-3.],[LOAD+3.72,kept+"lid.ogg",2.]]
	for k in 9:
		cues.append([OUT+.35+k*.57,step % (k%4),-9.+k*.5])
	for k in 5:
		cues.append([57.5+k*.9,step % ((k+3)%4),-9.])
