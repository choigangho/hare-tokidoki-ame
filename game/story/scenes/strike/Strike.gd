extends HareStoryFilm
## 바닷가에서 접대를 마치고 돌아오는 밤. 터널을 나오자마자 사람을 친다. 신고하려다 술 때문에 못 하고, 싣고, 핏자국에 마시던 차를 붓고, 차를 돌려 터널로 되돌아간다.
## 누구의 눈: 뒷자리. 기억에 남을 것: 터널 속부터 멈춘 뒤까지 자르지 않는 한 컷. 터널 끝에 선 남자를 보는 사람이 먼저 알아보고,
## 그동안 아들의 음성 메시지는 아무것도 모르고 끝까지 나온다. 안 보여 주는 것: 부딪치는 순간의 얼굴.
## 좌표는 차가 멈춘 자리의 길 가운데가 원점이고 앞이 -Z 다. 바다에서 도시로 가므로 길 거리 s 는 거꾸로 준다(real 참고).
const STOP := -186.
## 멈춘 자리의 진짜 길 거리. 터널 어귀(160)에서 27m 나온 데다.
const REAL := 133.
const LANE := HareStoryRoad.LANE
const PACE := 13.
const HIT := 26.
const BRAKE := 2.49
## 휴대폰을 누르고, 뒷자리로 자르고, 와이퍼를 켜는 때
const PRESS := 9.4
const BACK := 16.4
const WIPE := 40.4
## 차에서 내린 뒤는 때(u)를 따로 센다. 연기는 끝까지 이어서 해 두고, 화면에는 EDIT 에 적은 동안만 차례로 나온다.
const DOWN := 44.4
const EDIT := [[28.,33.2],[33.4,37.],[37.,38.8],[40.4,42.4],[42.6,46.6],[46.6,50.7],[51.2,53.8],[57.9,61.],[62.,66.],[70.6,74.8],[75.2,82.6],[140.,148.2],[89.6,91.4],[94.3,96.3],[101.,109.6],[111.,127.]]
const OUT := 27.
## 트렁크 열기, 끌기 둘, 들어 올리기, 밀어 넣기, 삽 가지러 가기, 삽 넣기, 닫기, 마지막, 차 붓기, 차 돌리기
const OPEN := 57.5
const HAUL := 62.
const HAUL_CAR := 67.
const LIFT := 75.2
const TUCK := 83.2
const FETCH := 87.4
const STOW := 91.6
const SHUT := 94.3
const LAST := 96.4
const POUR := 101.
const TURN := 111.
const FINISH := 127.
## 트렁크 속 손이 소매를 잡는다.
const GRASP := 140.
## 남자가 걸어오다 멈춘 자리와 쓰러진 자리
const CRADLE := Vector3(.045,1.03,-.60)
const STOOD := Vector2(-200.,-1.95)
const FEET := Vector3(-1.5,.03,-9.2)
var road := HareStoryRoad.new()
var car := HareStoryCar.new()
var driver := HareStoryPerson.make("husband")
var me := HareStoryPerson.make("husband")
var man := HareStoryPerson.make("stranger")
var bundle := HareBundle.new()
var d: HareStoryActing
var p: HareStoryActing
var m: HareStoryActing
var b: HareStoryActing
var shovel: Node3D
var phone := Node3D.new()
var glow := OmniLight3D.new()
var beams: Array[SpotLight3D] = []
var tails := SpotLight3D.new()
var bounce := OmniLight3D.new()
var hurt := -1.
var boot := OmniLight3D.new()
var near := OmniLight3D.new()
var screen := StandardMaterial3D.new()
var typed := Label3D.new()
var air: Environment
## 계기판이 얼굴과 앞자리에 비치는 빛
var dash := OmniLight3D.new()
## 차 뒤에서 일하는 사람의 등과 손이 보이게 하는 옅은 빛
var behind := OmniLight3D.new()
var faces := {}
var showing := "?"
var trail: Array[HareStoryStain] = []
var pool: HareStoryStain
var tea := HareStoryStage.new()
var pouring: MeshInstance3D
var wetness: MeshInstance3D

func set_stage() -> void:
	# 등은 세계 좌표로 놓이므로 길을 먼저 짓고 나서 옮긴다.
	road.build()
	add_child(road)
	road.transform = (road.place(REAL)*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)).affine_inverse()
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
	near.position = Vector3(LANE-.70,1.40,1.98)
	near.light_color = Color(1.,.80,.58)
	near.light_energy = .9
	near.omni_range = 1.7
	add_child(near)
	# 앞등이 길과 옹벽에 되튄 빛. 차 옆과 뒤는 이것과 미등으로만 보인다.
	bounce.position = Vector3(-.6,1.5,-7.)
	bounce.light_color = Color(1.,.93,.82)
	bounce.light_energy = 1.1
	bounce.omni_range = 17.
	bounce.omni_attenuation = .7
	bounce.shadow_enabled = true
	add_child(bounce)
	air = road.air()
	dash.position = Vector3(.12,1.12,-.42)
	dash.light_color = Color(1.,.80,.56)
	dash.omni_range = 1.9
	dash.light_specular = 0.
	car.add_child(dash)
	behind.position = Vector3(1.6,2.6,6.4)
	behind.light_color = Color(.66,.76,1.)
	behind.light_energy = 1.5
	behind.omni_range = 9.
	behind.light_specular = .1
	add_child(behind)
	bus_stop()
	add_child(me)
	add_child(man)
	add_child(bundle)
	var tool := HareBodyShovel.new()
	shovel = tool.build()
	tool.free()
	add_child(shovel)
	make_phone()
	lay_in_trunk()
	blood()
	length = DOWN
	for part: Array in EDIT:
		length += part[1]-part[0]
	drive()
	walk()
	fall()
	film()
	sound()

func headlight(on: Node3D,x: float,power: float) -> SpotLight3D:
	var beam := road.lamp(Vector3(x,.68,-2.24),Vector3(x*1.6,-.55,-30.),Color(1.,.93,.80),power,34.,64.,.35,x>0.)
	beam.spot_attenuation = .8
	# 레트로 화면은 밝은 곳이 하얗게 뭉친다. 길에 비친 번쩍임만 줄인다.
	beam.light_specular = .22
	beam.reparent(on,false)
	beam.transform = Transform3D(Basis.looking_at(Vector3(x*.6,-1.23,-27.76)),Vector3(x,.68,-2.30))
	return beam

func make_phone() -> void:
	add_child(phone)
	for name_: String in ["lock","voice","pad"]:
		faces[name_] = load("res://story/scenes/strike/%s.png" % name_)
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_color = Color(.86,.86,.86)
	var shell := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.072,.150,.008)
	shell.mesh = box
	shell.position.z = -.0045
	shell.material_override = road.plain(Color(.02,.02,.022),.25)
	phone.add_child(shell)
	var front := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.066,.142)
	front.mesh = quad
	front.position.z = .0002
	front.material_override = screen
	phone.add_child(front)
	typed.font = HareFonts.of("PretendardJP-Medium.otf")
	typed.font_size = 96
	typed.pixel_size = .00020
	typed.outline_size = 0
	typed.position = Vector3(0,.044,.0012)
	typed.modulate = Color(1.6,1.6,1.65)
	phone.add_child(typed)
	glow.position = Vector3(0,.01,.05)
	glow.light_color = Color(.70,.80,1.)
	glow.light_energy = .11
	glow.omni_range = 1.1
	glow.omni_attenuation = 1.2
	phone.add_child(glow)

## 휴대폰에 띄울 것. 빈 이름이면 꺼진다.
func screen_on(name_: String,digits := "") -> void:
	typed.text = digits
	glow.visible = name_!=""
	if name_==showing:
		return
	showing = name_
	screen.albedo_texture = faces.get(name_)
	(phone.get_child(1) as Node3D).visible = name_!=""

# 막차가 서는 도시 쪽 정류장. 남자는 여기서 내렸다.
func bus_stop() -> void:
	var here := Node3D.new()
	add_child(here)
	here.position = Vector3(-3.42,0,-11.4)
	var steel := road.plain(Color(.40,.42,.42),.5,.3)
	var white := road.plain(Color(.70,.70,.66),.7)
	var rows := [[Vector3(0,1.5,0),Vector3(.06,3.,.06),steel],[Vector3(0,.06,0),Vector3(.44,.12,.44),road.plain(Color(.30,.30,.29),.95)],[Vector3(0,1.42,.05),Vector3(.40,.58,.03),white],[Vector3(.26,2.98,0),Vector3(.62,.05,.10),steel],[Vector3(.44,2.945,0),Vector3(.26,.03,.09),road.plain(Color(.80,.95,.92),.5,0.,7.)]]
	for k in 7:
		rows.append([Vector3(-.02,1.62-k*.065,.067),Vector3(.30-.05*float(k%3),.018,.004),road.plain(Color(.12,.13,.15),.9)])
	for row: Array in rows:
		road.box(row[0],row[1],row[2]).reparent(here,false)
	var plate := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = .25
	disc.bottom_radius = .25
	disc.height = .03
	plate.mesh = disc
	plate.rotation.x = PI*.5
	plate.position = Vector3(0,2.25,.05)
	plate.material_override = road.plain(Color(.62,.12,.09),.6)
	here.add_child(plate)
	var bar := road.box(Vector3(0,2.25,.07),Vector3(.44,.13,.01),white)
	bar.reparent(here,false)
	var light := road.lamp(Vector3(-2.98,2.92,-11.4),Vector3(-1.7,0,-10.6),Color(.74,.95,.92),7.5,66.,8.5,.5,true)
	light.reparent(self,false)
	light.transform = road.transform*light.transform

func blood() -> void:
	pool = HareStoryStain.pool(1.5,3.)
	pool.position = Vector3(-2.02,.035,-10.55)
	add_child(pool)
	var line: Array[Vector3] = [Vector3(-1.75,.034,-10.7),Vector3(-1.30,.036,-7.9),Vector3(-.28,.040,-2.4),Vector3(-.12,.040,1.6),Vector3(-.75,.040,3.7)]
	for k in line.size()-1:
		var one := HareStoryStain.drag(line[k],line[k+1]+(line[k+1]-line[k]).normalized()*.25,.46,k*3.+2.)
		trail.append(one)
		add_child(one)
	var burst := HareStoryStain.drops(2.6,5.)
	burst.position = Vector3(-1.7,.036,-7.6)
	add_child(burst)
	trail.append(burst)
	add_child(tea)
	tea.visible = false
	# 마시던 녹차 한 병. 병목에서 가는 물줄기가 떨어진다.
	var green := road.plain(Color(.10,.30,.10),.25)
	for row: Array in [[Vector3(0,-.09,0),Vector3(.062,.15,.062),green],[Vector3(0,-.09,0),Vector3(.065,.07,.065),road.plain(Color(.72,.76,.60),.6)],[Vector3(0,.005,0),Vector3(.028,.05,.028),green]]:
		road.box(row[0],row[1],row[2]).reparent(tea,false)
	pouring = road.box(Vector3.ZERO,Vector3(.012,1.,.012),road.plain(Color(.62,.66,.52),.1,0.,.25))
	pouring.reparent(self,false)
	wetness = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1.,1.)
	wetness.mesh = sheet
	wetness.material_override = road.plain(Color(.050,.016,.012),.08)
	add_child(wetness)

# 새벽 산에서 트렁크를 열었을 때와 같은 자세
func lay_in_trunk() -> void:
	var lying := Transform3D(Basis.IDENTITY,Vector3(LANE,.02,0))*Transform3D(Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK),Vector3(-1.19,.59,1.2))
	bundle.build(lying)
	bundle.still(true)
	settle_in(0.)
	b = HareStoryActing.new(bundle.who)
	bundle.who.die()
	bundle.who.bleed(["head","temple","mouth","chest","shoulder"])

## 짐칸에 누운 자세. out 은 턱 쪽으로 덜 들어간 만큼
var laid := -1.
func settle_in(out: float) -> void:
	if laid==out:
		return
	laid = out
	var lying := Transform3D(Basis.IDENTITY,Vector3(LANE,.02,out))*Transform3D(Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK),Vector3(-1.19,.59,1.2))
	bundle.fold(lying,1.5,1.)
	bundle.arms(lying,1.15,.9,.5)

# ---------------------------------------------------------------- 차
static func clock(t: float) -> float:
	var left := t-DOWN
	if left<0.:
		return minf(OUT-.01,left+OUT)
	for part: Array in EDIT:
		if left<part[1]-part[0]:
			return part[0]+left
		left -= part[1]-part[0]
	return EDIT[-1][1]

static func gone(t: float) -> float:
	if t<HIT:
		return STOP-PACE*BRAKE*.5-PACE*(HIT-t)
	var k := minf(t-HIT,BRAKE)
	return STOP-PACE*(BRAKE-k)*(BRAKE-k)/(2.*BRAKE)

static func real(s: float) -> float:
	return REAL-(s-STOP)

func at(s: float,x: float,y := 0.) -> Vector3:
	return road.transform*road.spot(real(s),-x,y)

func inside(v: Vector3) -> Vector3:
	return car.global_transform*v

func sway(t: float) -> float:
	# 졸음에 차가 천천히 차로를 벗어났다 돌아온다.
	return (.42*sin(t*1.05)+.10*sin(t*2.3))*(1.-smoothstep(HIT-2.2,HIT-.6,t))

func turn_of(t: float) -> float:
	var way: float = -HareStoryActing.curve(HareStoryRoad.BENDS,real(gone(t)))*22.
	if t>=HIT:
		return way-.55*smoothstep(0.,.18,t-HIT)*(1.-smoothstep(.5,1.6,t-HIT))
	return way+.10*cos(t*1.05)+.02*sin(t*4.3)

## 좁은 길에서 앞뒤로 움직여 차를 돌린다. [TURN 부터의 때, x, z, 각도]
const ROUND := [[0.,-1.45,0.,0.],[.8,-1.45,0.,0.],[3.6,.95,-4.1,-56.],[4.3,.95,-4.1,-56.],[6.9,-.75,-3.3,-112.],[7.6,-.75,-3.3,-112.],[10.2,1.25,-.6,-166.],[11.6,1.45,5.,-180.],[13.6,1.45,24.,-180.],[17.5,1.45,70.,-180.]]
func round_trip(t: float) -> Transform3D:
	var k := t-TURN
	var i := 0
	while i<ROUND.size()-2 and k>=ROUND[i+1][0]:
		i += 1
	var a: Array = ROUND[i]
	var b: Array = ROUND[i+1]
	var w := clampf((k-a[0])/(b[0]-a[0]),0.,1.)
	w = lerpf(w,HareStoryActing.ease_in(w),1. if i<6 else 0.) if i<8 else w
	return Transform3D(Basis(Vector3.UP,deg_to_rad(lerpf(a[3],b[3],w))),Vector3(lerpf(a[1],b[1],w),.02,lerpf(a[2],b[2],w)))

func move_car(t: float) -> void:
	var s := gone(t)
	var u := clock(t)
	var here := road.transform*road.place(real(s))*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	here.origin = at(s,LANE+sway(t),.02+(.006*sin(s*.9)+.004*sin(s*2.3))*float(t<HIT+BRAKE))
	var k := t-HIT
	var dip := 0.
	var kick := 0.
	if k>=0.:
		# 부딪치며 덜컥하고, 앞으로 숙였다가 멈추면서 되돌아온다.
		dip = .030*smoothstep(0.,.25,k)*(1.-smoothstep(BRAKE-.12,BRAKE+.12,k))-.010*sin(clampf((k-BRAKE)/.55,0.,1.)*PI)
		kick = .028*exp(-k*7.)*sin(k*38.)
	here.basis = here.basis*Basis.from_euler(Vector3(-dip-kick,.42*.08*cos(t*1.05)*float(k<0.)*(1.-smoothstep(HIT-2.2,HIT-.6,t)),kick*.8+.0018*sin(s*.5)))
	if u>=TURN and u<GRASP:
		here = round_trip(u)
	car.transform = here
	var now := 1. if k>=0. else 0.
	if now!=hurt:
		hurt = now
		car.wreck(now)
	car.blood(now,(t-WIPE)/.75,t>WIPE+1.5,clampf((k-1.)/11.,0.,1.))
	beams[0].visible = k<0.
	var brake := smoothstep(.03,.10,k)*(1.-smoothstep(DOWN-4.,DOWN-3.9,t))
	if u>=TURN and u<GRASP:
		brake = float(u<TURN+.8 or (u>TURN+3.3 and u<TURN+4.3) or (u>TURN+6.6 and u<TURN+7.6))
	car.lights(6.,.9+2.6*brake,0.)
	tails.light_energy = .7+1.8*brake
	car.room.steer(turn_of(t))
	car.room.dials(PACE*3.6*clampf(1.-k/BRAKE,0.,1.) if k>=0. else 47.,1.)
	var opened := 0.
	if u>=GRASP:
		opened = 1.
	elif u>=OPEN and u<LAST:
		opened = HareStoryActing.ease_in((u-(OPEN+.9))/1.3)-pow(clampf((u-(SHUT+1.2))/.5,0.,1.),2.)
	car.open_trunk(opened)
	boot.visible = opened>.05
	# 실을 때는 열린 뚜껑 안쪽의 등이 위에서 비춘다.
	boot.position = Vector3(-.50,.86,1.25) if u<HAUL or (u>=SHUT and u<LAST) else Vector3(-.10,1.42,1.62)
	boot.omni_range = 2.6 if u<HAUL else 2.2
	boot.light_energy = 1.6 if u<HAUL else 2.4
	near.visible = u>=GRASP
	# 부딪힌 뒤로는 눈이 어둠에 익는다.
	air.ambient_light_energy = lerpf(.20,.52,smoothstep(1.,4.,k))
	dash.light_energy = lerpf(.06,.34,smoothstep(.4,3.,k))
	dash.visible = u<OUT
	behind.visible = u>=HAUL_CAR and u<LAST
	bounce.visible = (u>=OPEN and u<TURN) or u>=GRASP

# ---------------------------------------------------------------- 운전석의 주인공
func drive() -> void:
	d = HareStoryActing.new(driver)
	d.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	d.path = [[0.,Vector3(.37,-.01,-.15),180.],[90.,Vector3(.37,-.01,-.15),180.]]
	# 휴대폰을 누르고 잠깐 웃었다가, 고개가 스르르 떨어진다. 화들짝 들고, 다시 떨어져서는 들지 않는다.
	d.bend = {
		"neck_01":[[8.,Vector3(4,0,0)],[9.,Vector3(5,-8,0)],[10.2,Vector3(3,-4,0)],[13.,Vector3(5,0,2)],[15.6,Vector3(17,0,6)],[15.85,Vector3(-3,0,0)],[17.,Vector3(3,0,0)],[19.4,Vector3(8,0,3)],[21.6,Vector3(24,0,9)],[HIT,Vector3(25,0,10)],[HIT+.14,Vector3(34,0,0)],[HIT+.6,Vector3(6,0,0)],[HIT+2.4,Vector3(10,0,0)],[HIT+2.75,Vector3(-5,0,0)],[31.,Vector3(2,0,0)],[36.,Vector3(5,0,0)]],
		"Head":[[8.,Vector3(2,0,0)],[13.,Vector3(3,0,0)],[15.6,Vector3(13,0,4)],[15.85,Vector3(-2,0,0)],[19.4,Vector3(4,0,2)],[21.6,Vector3(18,0,8)],[HIT,Vector3(18,0,8)],[HIT+.16,Vector3(24,0,0)],[HIT+.7,Vector3(2,0,0)]],
		"spine_01":[[HIT-.02,Vector3.ZERO],[HIT+.16,Vector3(13,0,0)],[HIT+2.3,Vector3(9,0,0)],[HIT+2.8,Vector3(-2,0,0)],[33.,Vector3(0,0,0)],[38.,Vector3(4,0,0)]],
		"spine_03":[[HIT-.02,Vector3.ZERO],[HIT+.16,Vector3(10,0,0)],[HIT+2.3,Vector3(5,0,0)],[HIT+2.8,Vector3(0,0,0)],[38.,Vector3(4,0,0)]]}
	for one: Array in [["l",-1.],["r",1.]]:
		var at_wheel := func(t: float) -> Vector3:
			var g := car.room.grip_at(one[1]*1.25-turn_of(t))
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)
		d.hold[one[0]] = [[-1.,99.,.01,at_wheel]]
		d.grip[one[0]] = [[0.,.85]]
	d.hold.l.append([PRESS-.45,PRESS+.25,.4,func(_t: float) -> Vector3: return inside(CRADLE+Vector3(.02,-.02,.13))])
	d.grip.l = [[PRESS-.9,.85],[PRESS-.3,.35],[PRESS+.4,.35],[PRESS+.9,.85]]
	# 와이퍼 손잡이는 운전대 왼쪽
	d.hold.l.append([WIPE-.25,WIPE+.15,.35,func(_t: float) -> Vector3: return inside(HareStoryCabin.HUB+Vector3(-.17,.0,-.02))])

func eyelids(t: float) -> float:
	return HareStoryActing.curve([[6.,.28],[9.,.1],[11.6,.2],[12.6,.45],[13.4,.95],[13.8,.4],[14.6,1.],[15.65,1.],[15.8,0.],[17.,.2],[18.6,.6],[19.6,1.],[HIT+.1,1.],[HIT+.3,0.]],t)

# ---------------------------------------------------------------- 내린 주인공
func walk() -> void:
	p = HareStoryActing.new(me)
	p.clips = [[-1.,"Walk_Loop",0.,.80,.1],[32.3,"Idle_Loop",.2,.9,.5],[33.4,"Fixing_Kneeling",.95,.12,.01],[42.5,"Idle_Loop",0.,1.,.01]]
	p.path = [[OUT,Vector3(-.25,.03,-3.2),183.],[32.2,Vector3(-.95,.03,-8.5),190.],[32.8,Vector3(-.98,.03,-8.66),196.,1],[33.39,Vector3(-.98,.03,-8.66),196.],[33.4,Vector3(-1.42,.03,-10.12),-86.],[42.49,Vector3(-1.42,.03,-10.12),-86.],
		[42.5,Vector3(-.75,.03,-9.7),120.],[52.59,Vector3(-.75,.03,-9.7),120.],[52.6,Vector3(-.80,.03,-9.5),232.],[OPEN-.01,Vector3(-.80,.03,-9.5),232.],[OPEN,Vector3(LANE+.04,.03,2.92),180.],[HAUL-.01,Vector3(LANE+.04,.03,2.92),180.]]
	p.plant = [[32.3,0.],[32.6,1.],[33.38,1.],[33.4,0.],[42.49,0.],[42.5,1.]]
	p.steps.l = [[0.,Vector3(-1.08,.03,-8.70),192.],[42.4,Vector3(-.71,.03,-9.82),128.],[52.55,Vector3(-.76,.03,-9.62),240.],[OPEN-.005,Vector3(LANE-.07,.03,2.96),186.]]
	p.steps.r = [[0.,Vector3(-.87,.03,-8.62),202.],[42.4,Vector3(-.83,.03,-9.62),112.],[52.55,Vector3(-.88,.03,-9.38),224.],[OPEN-.005,Vector3(LANE+.15,.03,2.93),174.]]
	haul(HAUL,Vector3(-1.30,.03,-8.45),[.35,1.35,2.35,3.30,4.25])
	# 차 옆에서는 한 번 멈춰 숨을 고른다.
	haul(HAUL_CAR,Vector3(-.10,.03,-.55),[.30,1.25,2.20,4.35,5.30,6.25,7.20])
	stand(LIFT,Vector3(LANE+.50,.03,3.02),200.)
	for row: Array in [["l",LIFT+1.1,Vector3(LANE+.36,.03,2.86),196.],["r",LIFT+3.5,Vector3(LANE+.66,.03,3.20),206.],["l",LIFT+6.,Vector3(LANE+.33,.03,2.78),190.]]:
		p.steps[row[0]].append([row[1],row[2],row[3]])
	stand(TUCK,Vector3(LANE+.05,.03,2.74),180.)
	# 삽 앞에 두 걸음 와서 허리를 굽힌다.
	stand(FETCH,Vector3(-1.05,.03,-6.95),160.)
	p.steps.r.append([FETCH+.55,Vector3(-.80,.03,-7.52),158.])
	p.steps.l.append([FETCH+1.10,Vector3(-.66,.03,-8.24),160.])
	p.steps.r.append([FETCH+1.55,Vector3(-.93,.03,-8.14),170.])
	p.path.pop_back()
	p.path.append_array([[FETCH+1.5,Vector3(-.80,.03,-8.14),165.,1],[STOW-.01,Vector3(-.80,.03,-8.14),165.]])
	stand(STOW,Vector3(LANE+.05,.03,2.74),180.)
	# 끌린 자국 옆에 서서 마시던 차를 붓는다.
	stand(POUR,Vector3(-.74,.03,-7.7),252.)
	for row: Array in [["r",POUR+3.4,Vector3(-.80,.03,-8.52),250.],["l",POUR+4.1,Vector3(-.86,.03,-8.28),256.]]:
		p.steps[row[0]].append([row[1],row[2],row[3]])
	p.path.append_array([[POUR+3.1,Vector3(-.74,.03,-7.7),252.],[POUR+4.3,Vector3(-.83,.03,-8.38),252.,1],[POUR+20.,Vector3(-.83,.03,-8.38),252.]])
	stand(GRASP,Vector3(LANE-.02,.03,2.60),180.)
	p.sink = [[HAUL-.01,Vector3.ZERO],[HAUL,Vector3(0,-.13,0)],[LIFT-.01,Vector3(0,-.13,0)],[LIFT,Vector3(0,-.14,0)],[LIFT+1.2,Vector3(0,-.20,0)],[LIFT+2.2,Vector3(0,-.08,0)],[LIFT+3.6,Vector3(0,-.18,0)],[LIFT+5.,Vector3(0,-.04,0)],[TUCK-.01,Vector3(0,-.04,0)],[TUCK,Vector3(0,-.05,0)],[FETCH-.01,Vector3(0,-.05,0)],[FETCH,Vector3.ZERO],[FETCH+1.6,Vector3(0,-.02,0)],[FETCH+2.4,Vector3(0,-.62,.06)],[FETCH+2.8,Vector3(0,-.62,.06)],[FETCH+3.8,Vector3.ZERO],[TURN,Vector3.ZERO],[GRASP,Vector3(0,-.10,0)]]
	p.bend = {
		"spine_01":[[OUT,Vector3(3,0,0)],[33.39,Vector3(9,0,0)],[33.4,Vector3(4,0,0)],[39.8,Vector3(5,0,0)],[40.5,Vector3(-9,0,0)],[42.49,Vector3(-9,0,0)],[42.5,Vector3(5,0,0)],[52.,Vector3(8,0,0)],[OPEN-.01,Vector3(9,0,0)],[OPEN,Vector3(10,0,0)],[OPEN+2.2,Vector3(2,0,0)],[HAUL-.01,Vector3(5,0,0)],[HAUL,Vector3(36,0,0)],[LIFT-.01,Vector3(36,0,0)],[LIFT,Vector3(38,0,0)],[TUCK-.01,Vector3(20,0,0)],[TUCK,Vector3(22,0,0)],[TUCK+2.4,Vector3(20,0,0)],[TUCK+3.4,Vector3(6,0,0)],[FETCH,Vector3(6,0,0)],[FETCH+1.6,Vector3(14,0,0)],[FETCH+2.4,Vector3(64,0,0)],[FETCH+2.8,Vector3(64,0,0)],[FETCH+3.8,Vector3(8,0,0)],[STOW-.01,Vector3(8,0,0)],[STOW,Vector3(12,0,0)],[STOW+1.8,Vector3(20,0,0)],[SHUT-.01,Vector3(10,0,0)],[SHUT,Vector3(6,0,0)],[SHUT+1.2,Vector3(6,0,0)],[SHUT+1.8,Vector3(24,0,0)],[LAST+2.,Vector3(25,0,0)],[LAST+3.1,Vector3(6,0,0)],[POUR-.01,Vector3(6,0,0)],[POUR,Vector3(13,0,0)],[TURN,Vector3(13,0,0)],[GRASP,Vector3(50,0,0)]],
		"spine_03":[[42.49,Vector3.ZERO],[42.5,Vector3(5,0,0)],[OPEN,Vector3(4,0,0)],[HAUL-.01,Vector3.ZERO],[HAUL,Vector3(15,0,0)],[LIFT,Vector3(15,0,0)],[TUCK,Vector3(9,0,0)],[TUCK+3.4,Vector3(3,0,0)],[FETCH+1.6,Vector3(6,0,0)],[FETCH+2.4,Vector3(24,-14,0)],[FETCH+3.8,Vector3(3,0,0)],[SHUT+1.2,Vector3(4,0,0)],[SHUT+1.8,Vector3(12,0,0)],[LAST+2.,Vector3(13,0,0)],[LAST+3.1,Vector3.ZERO]],
		"Head":[[LAST-.01,Vector3.ZERO],[LAST,Vector3(16,0,0)],[LAST+2.,Vector3(18,0,0)],[LAST+3.1,Vector3.ZERO]]}
	p.look = [[OUT,OPEN,.01,func(t: float) -> Vector3: return gaze(t)],[OPEN,HAUL-.02,.01,func(t: float) -> Vector3: return Vector3(LANE,.72,1.9).lerp(Vector3(-1.2,.7,-4.),HareStoryActing.ease_in((t-(OPEN+3.2))/.6))],
		[TUCK,TUCK+3.2,.01,func(_t: float) -> Vector3: return Vector3(LANE,.45,1.6)],[FETCH,STOW-.02,.01,func(_t: float) -> Vector3: return shovel.global_position+Vector3(0,.1,.3)],[STOW,SHUT+1.1,.01,func(_t: float) -> Vector3: return Vector3(LANE,.5,1.7)],
		[LAST+2.6,POUR-.02,.7,func(_t: float) -> Vector3: return Vector3(.6,.05,-1.)],[POUR,TURN,.01,func(t: float) -> Vector3: return fallen(t)],[GRASP,GRASP+9.,.01,func(_t: float) -> Vector3: return p.spot("hand_l")]]
	p.hold.r = [[33.4,42.49,.01,func(t: float) -> Vector3: return touch(t,.18)],
		[42.5,OPEN-.02,.01,func(t: float) -> Transform3D: return hand_with_phone(t)],
		[OPEN+.6,OPEN+2.2,.25,func(_t: float) -> Vector3: return lid_edge(.18)],
		[HAUL,LIFT-.02,.01,func(t: float) -> Vector3: return grab(t,.13)],
		[LIFT,TUCK-.02,.01,func(_t: float) -> Vector3: return m.spot("spine_03")+Vector3(.20,.02,.05)],
		[TUCK,TUCK+2.6,.01,func(t: float) -> Vector3: return Vector3(LANE+.30,.78+.02*sin(t*3.),2.06-.10*shoved(t))],
		[FETCH+1.9,STOW-.02,.45,func(t: float) -> Vector3: return lifted(t)*Vector3(0,GRIP,0)+Vector3(.01,.035,.02)],
		[STOW,STOW+2.1,.01,func(t: float) -> Vector3: return along_shovel(t,.80)],
		[SHUT+.2,LAST+2.6,.35,func(_t: float) -> Vector3: return lid_edge(.20)],
		[POUR,TURN,.01,func(t: float) -> Vector3: return bottle(t).origin],
		[GRASP+2.2,GRASP+7.2,.3,func(t: float) -> Vector3: return peeling(t)]]
	p.hold.l = [[33.4,42.49,.01,func(t: float) -> Vector3: return touch(t,-.10)],
		[48.3,50.9,.45,func(t: float) -> Transform3D: return cupped(t)],
		[HAUL,LIFT-.02,.01,func(t: float) -> Vector3: return grab(t,-.13)],
		[LIFT,TUCK-.02,.01,func(_t: float) -> Vector3: return m.spot("spine_03")+Vector3(-.12,.02,.10)],
		[TUCK,TUCK+2.6,.01,func(t: float) -> Vector3: return Vector3(LANE-.18,.76+.02*sin(t*3.+1.),2.04-.10*shoved(t))],
		[STOW,STOW+2.1,.01,func(t: float) -> Vector3: return along_shovel(t,.38)],
		[SHUT+.2,LAST+2.6,.35,func(_t: float) -> Vector3: return lid_edge(-.24)],
		[GRASP,GRASP+9.,.01,func(t: float) -> Vector3: return caught(t)]]
	p.grip.r = [[OUT,.45],[33.4,.25],[42.4,.3],[42.5,.34],[52.6,.45],[OPEN,.5],[HAUL-.01,.5],[HAUL,1.],[LIFT-.01,1.],[LIFT,.7],[TUCK,.3],[FETCH,.4],[FETCH+2.2,.4],[FETCH+2.6,1.],[STOW,.9],[STOW+2.2,.4],[SHUT+1.6,.15],[LAST+3.,.4],[POUR,.75]]
	p.grip.l = [[OUT,.45],[33.4,.3],[42.5,.45],[48.4,.50],[51.,.4],[HAUL-.01,.5],[HAUL,1.],[LIFT-.01,1.],[LIFT,.7],[TUCK,.3],[FETCH,.4],[STOW,.9],[STOW+2.2,.4],[SHUT+1.6,.15],[LAST+3.,.4]]

## 손이 놓지 않는다. 한 번 당겨 보고, 손가락을 하나씩 편다.
const PEEL := [3.3,4.2,5.0,5.8]
func caught(t: float) -> Vector3:
	var k := t-GRASP
	var pull := HareStoryActing.ease_in((k-.2)/.5)*.10+HareStoryActing.ease_in((k-1.3)/.25)*.06-HareStoryActing.ease_in((k-1.8)/.4)*.05
	var free := HareStoryActing.ease_in((k-6.5)/.3)
	return Vector3(LANE+.06-.10*free,.86+pull*.6+.22*free+.003*sin(k*31.),1.78+pull*.5+.30*free)

func clutch(t: float) -> void:
	bundle._process(0.)
	var k := t-GRASP
	var hold_ := HareStoryActing.ease_in((k+.1)/.25)
	var fall_ := HareStoryActing.ease_in((k-6.4)/.5)
	var wrist := p.spot("hand_l").lerp(p.spot("lowerarm_l"),.22)
	var goal := wrist+Vector3(-.005,.045,-.105)
	b.reach("upperarm_r","lowerarm_r","hand_r",goal.lerp(Vector3(LANE+.12,.80,1.42),fall_),hold_)
	# 편 손가락은 도로 오므라들다 만다.
	for i in 4:
		var shut := .95*(1.-HareStoryActing.ease_in((k-PEEL[i])/.3))+.22*HareStoryActing.ease_in((k-PEEL[i]-.5)/.4)
		for joint in 3:
			b.curl("%s_0%d_r" % [["index","middle","ring","pinky"][i],joint+1],Vector3.BACK,deg_to_rad([58.,72.,48.][joint])*shut)
	b.bones.force_update_all_bone_transforms()

func peeling(t: float) -> Vector3:
	var k := t-GRASP
	var on := b.spot("middle_02_r")
	var i := 0
	while i<3 and k>PEEL[i]+.45:
		i += 1
	var pick := b.spot(["index_02_r","middle_02_r","ring_02_r","pinky_02_r"][i])+Vector3(.03,.05,.03)
	return pick.lerp(on+Vector3(.25,.20,.2),1.-HareStoryActing.ease_in((k-2.3)/.7)+HareStoryActing.ease_in((k-6.4)/.3))

## 새 컷에서 그 자리에 선 채로 시작한다.
func stand(t: float,spot: Vector3,yaw: float) -> void:
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	p.path.append_array([[t-.01,p.path[-1][1],p.path[-1][2]],[t,spot,yaw],[t+.02,spot,yaw]])
	p.steps.l.append([t-.005,spot+turn*Vector3(.12,0,.03),yaw+6.])
	p.steps.r.append([t-.005,spot+turn*Vector3(-.12,0,-.02),yaw-6.])

## 뒷걸음으로 한 번에 한 발씩 끈다. beats 는 발을 딛는 때이고, 디딜 때마다 몸이 따라온다.
func haul(t: float,from: Vector3,beats: Array) -> void:
	stand(t,from,180.)
	var here := from
	for k in beats.size():
		var side := "l" if k%2==0 else "r"
		var next := here+Vector3(0,0,.42)
		p.steps[side].append([t+beats[k],next+Vector3(-.13 if side=="l" else .13,0,.24),186. if side=="l" else 174.])
		p.path.append_array([[t+beats[k]-.12,here,180.],[t+beats[k]+.62,next,180.,1]])
		here = next

# 보는 곳이 옮겨 가는 차례
func gaze(t: float) -> Vector3:
	var lying := FEET+Vector3(-.75,.2,-1.1)
	if t<42.5:
		# 얼굴을 보다가 삽으로 눈이 간다.
		return (m.spot("Head") if t>33.4 else lying).lerp(shovel.global_position,HareStoryActing.ease_in((t-37.6)/.5)*(1.-HareStoryActing.ease_in((t-39.2)/.4)))
	if t<52.6:
		return phone.global_position
	return phone.global_position.lerp(lying+Vector3(0,.3,0),HareStoryActing.ease_in((t-54.6)/.7))

# 짐칸 속 몸을 안으로 미는 정도. 두 번에 나눠 민다.
func shoved(t: float) -> float:
	return .55*HareStoryActing.ease_in((t-(TUCK+.3))/.8)+.45*HareStoryActing.ease_in((t-(TUCK+1.6))/.8)

func touch(t: float,far: float) -> Vector3:
	var chest := m.spot("spine_03")+Vector3(.10,.14,0)-Vector3(.35,0,.94)*(far-.04)
	var shake := Vector3(-.02,.012,0)*sin(t*13.)*(HareStoryActing.ease_in((t-35.2)/.3)-HareStoryActing.ease_in((t-36.4)/.3))
	var back := HareStoryActing.ease_in((t-39.9)/.4)
	return (chest+shake+Vector3(0,.16*(1.-HareStoryActing.ease_in((t-34.)/.7)),0)).lerp(Vector3(-1.66,.50,-10.12-far*.8),back)

## 병을 기울여 붓는다. 다 쏟은 뒤 두 번 턴다.
func bottle(t: float) -> Transform3D:
	var k := t-POUR
	var base := p.place(t)
	var tip := HareStoryActing.ease_in((k-.5)/.7)
	var shake := .05*sin(maxf(k-7.3,0.)*17.)*float(k>7.3 and k<8.6)
	var spot := base*Vector3(-.20,1.02-.06*tip+shake,.40)
	return Transform3D(base.basis*Basis(Vector3.RIGHT,lerpf(.25,2.35,tip)),spot)

func fallen(t: float) -> Vector3:
	var mouth := bottle(t)*Vector3(0,.03,0)
	return Vector3(mouth.x-.02,.04,mouth.z-.03)

func pour(t: float) -> void:
	tea.visible = t>=POUR and t<TURN
	pouring.visible = t>POUR+1.1 and t<POUR+7.
	wetness.visible = t>POUR+1.2 and t<GRASP
	if tea.visible:
		tea.transform = bottle(t)
	if pouring.visible:
		var from := bottle(t)*Vector3(0,.03,0)
		var to := fallen(t)
		var thin := 1.-.6*smoothstep(POUR+5.,POUR+7.,t)
		pouring.transform = Transform3D(Basis(Vector3(thin,0,0),to-from,Vector3(0,0,thin)),(from+to)*.5)
	if wetness.visible:
		# 물은 비탈 아래(도시 쪽)로 흐른다.
		var k := smoothstep(POUR+1.2,POUR+9.,t)
		wetness.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(.16+.22*k,1.,.3+2.6*k)),Vector3(-1.42,.0445,-8.0-1.25*k))

func ahead() -> Vector3:
	return me.global_transform.basis.z.normalized()

func hand_with_phone(t: float) -> Transform3D:
	var f := ahead()
	var side := Vector3.UP.cross(f)
	# 걸려다 만다: 엄지가 닿을 듯하다가, 숨을 맡아 본 뒤 천천히 내린다.
	var low := HareStoryActing.ease_in((t-54.0)/1.0)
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
	return p.place(t).origin+Vector3(side,.60+.006*sin(t*9.),-.40)

func lid_edge(side: float) -> Vector3:
	return car.lid.global_transform*Vector3(side,.02 if now_shut else -.20,.60 if now_shut else .70)

var now_shut := false

# ---------------------------------------------------------------- 남자
func fall() -> void:
	m = HareStoryActing.new(man)
	m.clips = [[-1.,"Walk_Loop",.4,.62,.1],[HIT-1.1,"Idle_Loop",.4,.8,.3],[HIT,"Death01",2.3,0.,.01]]
	m.path = [[0.,at(STOOD.x+8.5,STOOD.y,.03),0.],[HIT-11.,at(STOOD.x+8.5,STOOD.y,.03),0.],[HIT-.8,at(STOOD.x,STOOD.y,.03),0.],[HIT-.01,at(STOOD.x,STOOD.y,.03),0.],[HIT,FEET,35.],[200.,FEET,35.]]
	m.bend = {"spine_01":[[HIT-1.1,Vector3(6,0,0)],[HIT-.8,Vector3(-4,0,0)],[HIT,Vector3.ZERO]],
		"Head":[[HIT-1.1,Vector3(12,0,0)],[HIT-.8,Vector3(-4,0,0)],[HIT-.01,Vector3(-4,0,0)],[HIT,Vector3(-16,24,8)]]}
	m.look = [[HIT-1.1,HIT,.22,func(_t: float) -> Vector3: return car.global_transform*Vector3(.2,1.,-2.)]]
	# 새로 산 삽을 어깨에 메고 온다. 불빛에 한 팔을 든다.
	m.hold.r = [[-1.,HIT,.01,func(_t: float) -> Vector3: return stand_shovel()*Vector3(0,1.02,.0)]]
	m.hold.l = [[HIT-.95,HIT,.25,func(_t: float) -> Vector3: return m.spot("Head")+(car.global_position-m.spot("Head")).normalized()*.26+Vector3(0,.05,0)]]
	m.grip.r = [[HIT-.01,.9],[HIT,.35]]
	m.grip.l = [[HIT-1.,.4],[HIT-.8,.1],[HIT,.30]]

## 부딪친 남자가 앞유리를 구르고 앞으로 날아가 눕는다.
func thrown(t: float) -> void:
	var k := clampf((t-HIT)/1.25,0.,1.)
	if k>=1.:
		return
	var from := at(STOOD.x,STOOD.y)
	var far := 1.-pow(1.-k,1.7)
	var spin := Basis(Vector3.UP,deg_to_rad(35.))*Basis(Vector3(1,.3,0).normalized(),-TAU*(1.-far)*1.0)
	man.transform = Transform3D(spin.scaled(Vector3.ONE*man.scale.x),from.lerp(FEET,far)+Vector3(0,1.55*sin(PI*pow(k,.7)),0))

func stand_shovel() -> Transform3D:
	var base := man.global_transform.orthonormalized()
	var hand := base*Vector3(-.15,1.13+.012*sin(now*7.),.27)
	var back := (base.basis*Vector3(-.10,.42,-.90)).normalized()
	var y := -back
	var z := (Vector3.UP-y*y.y).normalized()
	return Transform3D(Basis(y.cross(z),y,z),hand+back*1.02)

const REST_SPOT := Vector3(-.35,.045,-8.90)
func film_shovel(t: float) -> void:
	# 날 끝이 원점, 자루가 +Y
	shovel.visible = t<OPEN or (t>=FETCH and t<LAST)
	if t<HIT:
		shovel.transform = stand_shovel()
		return
	if t<STOW:
		if t>=FETCH:
			shovel.transform = lifted(t)
			return
		# 아스팔트를 긁으며 돌다가 멈춘다.
		var k := t-(HIT+.67)
		var left := exp(-maxf(k,0.)*1.9)
		var turn := -.95+left*7.
		var flat := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,PI*.5)
		var hop := .05*absf(sin(k*11.))*left*left
		shovel.transform = Transform3D(flat*Basis(Vector3.UP,.12+left*.5*sin(k*9.)),REST_SPOT+Vector3(-.5,0,9.)*left+Vector3(0,hop,0))
		return
	shovel.transform = put_in(t)

func lying_shovel() -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-.95)*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,.12),REST_SPOT)

# 손잡이 쪽을 쥐고 들어 올려 날이 아래로 늘어진다.
const GRIP := .86
func lifted(t: float) -> Transform3D:
	var low := lying_shovel()
	var k := HareStoryActing.ease_in((t-(FETCH+2.75))/1.2)
	var along := low.basis.y.slerp(Vector3(-.12,.90,.34).normalized(),k)
	var face := (low.basis.z-along*low.basis.z.dot(along)).normalized()
	var hand := (low*Vector3(0,GRIP,0)).lerp(Vector3(-1.02,.84,-8.12),k)
	return Transform3D(Basis(along.cross(face),along,face),hand-along*GRIP)

## 짐칸 속 삽: 날은 머리 쪽 바닥, 손잡이는 정강이 위. 차 기준
const TRUNK_SHOVEL := [Vector3(.50,.42,1.83),Vector3(-.50,.71,1.99)]
func put_in(t: float) -> Transform3D:
	var k := HareStoryActing.ease_in((t-(STOW+.35))/1.6)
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
	man.transform = Transform3D(tilt.scaled(Vector3.ONE*man.scale.x),Vector3(lead.x+.02*sin(lead.z*3.),.03,lead.z-2.02))
	for side: String in ["l","r"]:
		m.reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,grab(t,.12 if side=="l" else -.12)+Vector3(0,-.03,-.06),1.)
	m.bones.force_update_all_bone_transforms()

# 트렁크 턱에 등을 기대 놓고, 숨을 고르고, 윗몸을 걸치고, 다리를 접어 넣는다. 화면에는 다리만 보인다.
# [때, 자리, 윗몸이 들린 각도, 넓적다리, 종아리(도)]
const HEAVE := [[0.,Vector3(0,.03,4.42),14.,0.,0.],[1.0,Vector3(0,.03,4.42),14.,0.,0.],[2.1,Vector3(0,-.42,3.80),42.,-38.,12.],[3.3,Vector3(0,-.40,3.82),40.,-37.,12.],
	[4.6,Vector3(0,.66,3.10),6.,62.,14.],[5.7,Vector3(0,.65,3.10),6.,64.,12.],[7.1,Vector3(0,.72,2.75),4.,-60.,70.],[9.,Vector3(0,.72,2.75),4.,-60.,70.]]
func lift(t: float) -> void:
	var k := t-LIFT
	var i := 0
	while i<HEAVE.size()-2 and k>=HEAVE[i+1][0]:
		i += 1
	var w := HareStoryActing.ease_in((k-HEAVE[i][0])/(HEAVE[i+1][0]-HEAVE[i][0]))
	var a: Array = HEAVE[i]
	var b: Array = HEAVE[i+1]
	man.transform = Transform3D(Basis(Vector3.RIGHT,deg_to_rad(lerpf(a[2],b[2],w))).scaled(Vector3.ONE*man.scale.x),Vector3(LANE,0,0)+(a[1] as Vector3).lerp(b[1],w))
	for side: String in ["l","r"]:
		m.twist(m.id["thigh_"+side],Basis(Vector3.RIGHT,deg_to_rad(lerpf(a[3],b[3],w)+(4. if side=="l" else 0.))))
		m.twist(m.id["calf_"+side],Basis(Vector3.RIGHT,deg_to_rad(lerpf(a[4],b[4],w))))
	m.bones.force_update_all_bone_transforms()

# ---------------------------------------------------------------- 그 순간의 모습
func act(t: float) -> void:
	var u := clock(t)
	var out := u>=OUT
	now_shut = u>SHUT+1.6 or u<OPEN+.9
	move_car(t)
	road.tend(clampf(real(gone(t)),HareStoryRoad.FROM,480.))
	driver.visible = not out or (u>=TURN and u<GRASP)
	if driver.visible:
		d.pose(t)
		driver.face(.10 if t>HIT else .06*eyelids(t),maxf(eyelids(t),1. if t>HIT+3. and fposmod(t,4.1)<.10 else 0.))
	if out:
		get_down(u)
	else:
		me.visible = false
		bundle.visible = false
		man.visible = t>14.
		if man.visible:
			m.pose(t)
			film_shovel(t)
			if t>=HIT:
				thrown(t)
			else:
				m.pose(t)
		shovel.visible = man.visible
		phone.transform = car.global_transform*Transform3D(Basis(Vector3.UP,.12)*Basis(Vector3.RIGHT,-.30),CRADLE)
		screen_on("lock" if t<PRESS else ("voice" if t<39.2 else ""))
	for k in trail.size():
		trail[k].visible = out
	pool.visible = t>HIT+1.2
	pool.grow = .25+.75*smoothstep(HIT+1.2,HIT+36.,t)
	tail_of(u)
	pour(u)
	if t>=HIT and not bloody:
		bloody = true
		man.die()
		man.bleed(["head","temple","mouth","chest","shoulder"])
	elif t<HIT and bloody:
		bloody = false

var bloody := false
var stained := -1

## 끌고 가는 만큼 자국이 길어진다.
func tail_of(u: float) -> void:
	for row: Array in [[0,HAUL+.6,HAUL+3.4],[1,HAUL+2.6,HAUL_CAR+3.],[2,HAUL_CAR+2.6,HAUL_CAR+6.4],[3,HAUL_CAR+5.8,LIFT+1.]]:
		trail[row[0]].grow = -.2+1.3*clampf((u-row[1])/(row[2]-row[1]),0.,1.)
	# 가슴을 짚은 뒤로 손에 피가 묻는다.
	var much := 0 if u<34.6 else (1 if u<HAUL else 2)
	if much!=stained:
		stained = much
		me.bleed([[],["hand_l","hand_r"],["hand_l","hand_r","cuff_l","cuff_r","belly","knees"]][much])

func get_down(u: float) -> void:
	me.visible = u<TURN or u>=GRASP
	man.visible = u<OPEN or (u>=HAUL and u<TUCK)
	if man.visible:
		m.pose(u)
	film_shovel(u)
	if u>=LIFT and u<TUCK:
		lift(u)
	if me.visible:
		p.pose(u)
		if u<OPEN and u>=42.5:
			hold_phone(u)
			p.pose(u)
		me.face(.16 if (u>48.7 and u<50.2) or (u>HAUL and u<LAST) or u>=GRASP else .08,1. if fposmod(u,3.9)<.10 or fposmod(u,5.7)<.10 else 0.)
	if u>=HAUL and u<LIFT:
		drag(u)
	phone.visible = u<30. or (u>=42.5 and u<OPEN)
	if phone.visible and u>=42.5:
		hold_phone(u)
	bundle.visible = (u>=TUCK and u<LAST) or u>=GRASP
	bundle.who.position = Vector3(0,0,.13*(1.-shoved(u)) if u<GRASP else 0.)
	settle_in(.27 if u>=GRASP else 0.)
	bundle.set_process(u<GRASP)
	if u>=GRASP:
		clutch(u)
		p.pose(u)
		clutch(u)

func hold_phone(t: float) -> void:
	var h := p.frame("hand_r")
	var palm := -h.basis.x
	var up := h.basis.y
	phone.transform = Transform3D(Basis(up.cross(palm),up,palm),h.origin+up*.138+palm*.034)
	# 119 를 누르고, 걸지 못하고, 한 자씩 지운다. 다 지우면 가족사진이 남는다.
	var digits := ""
	for row: Array in [[44.0,"1"],[44.5,"11"],[45.3,"119"],[51.5,"11"],[52.0,"1"],[52.5,""]]:
		if t>=row[0]:
			digits = row[1]
	screen_on("" if t>56.2 else ("lock" if t<43.3 or t>=52.9 else "pad"),digits)

# ---------------------------------------------------------------- 카메라
func film() -> void:
	shots = [
		# 나중에 되돌아와 차를 세울 갓길을 그냥 지나쳐 터널로 들어간다.
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":at(STOP+REAL-404.,1.9,.60),"to":inside(Vector3(0,.8,0)),"fov":lerpf(30.,44.,k),"blur":0.,"shake":.4,"dark":1.-HareStoryActing.ease_in(t/1.6)}],
		[6.5,func(_t: float,k: float) -> Dictionary: return {"eye":inside(Vector3(-.20,1.12,-.62).lerp(Vector3(-.12,1.12,-.56),k)),"to":inside(Vector3(.33,1.10,.10)),"fov":44.,"focus":.88,"blur":.05,"shake":.4}],
		# 여기서부터 차가 멈추고 와이퍼가 지나갈 때까지 자르지 않는다.
		[BACK,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(-.10,1.19,.66).lerp(Vector3(-.10,1.18,.50),HareStoryActing.ease_in((t-BACK)/24.)))+Vector3(.3,1.,.5)*.05*exp(-maxf(t-HIT,0.)*5.)*sin((t-HIT)*60.)*float(t>=HIT),"to":inside(Vector3(.03,1.015,-1.6)),"fov":52.,"blur":0.,"shake":.4 if t<HIT else .15}]]
	var later := [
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
		[50.9,func(_t: float,k: float) -> Dictionary:
			var f := ahead()
			var side := Vector3.UP.cross(f)
			return {"eye":me.global_position+Vector3.UP*1.60-f*(.12-.06*k)-side*.36+Vector3.UP*.04,"to":phone.global_position+Vector3.UP*.01,"fov":lerpf(27.,24.,k),"focus":.55,"blur":.06,"shake":.4}],
		[54.2,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.9,.95,-14.6).lerp(Vector3(1.75,.95,-14.3),k),"to":Vector3(-1.25,.95,-8.6),"fov":34.,"blur":0.,"shake":.2}],
		[OPEN,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(-.20,.52,1.07)),"to":inside(Vector3(.03,1.10,2.7)),"fov":62.,"focus":1.8,"blur":.01,"shake":.2,"dark":1.-HareStoryActing.ease_in((t-(OPEN+.95))/.2)}],
		[HAUL,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(.55,.42,-12.3).lerp(Vector3(.45,.42,-12.1),k),"to":Vector3(-1.05,.62,-7.6),"fov":36.,"focus":4.,"blur":.02,"shake":.5}],
		[HAUL_CAR,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.75,.42,5.2).lerp(Vector3(1.60,.42,5.0),k),"to":Vector3(-.35,.62,.8),"fov":40.,"focus":3.6,"blur":.02,"shake":.5}],
		[LIFT,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(.75,.30,5.7).lerp(Vector3(.65,.30,5.6),k),"to":Vector3(-1.25,.46,2.9),"fov":36.,"focus":3.2,"blur":.02,"shake":.4}],
		[TUCK,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(LANE+1.02,1.62,3.05).lerp(Vector3(LANE+.98,1.58,3.0),k),"to":Vector3(LANE+.02,.62,1.75),"fov":40.,"focus":2.,"blur":.02,"shake":.4}],
		[FETCH,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(.55,.30,-9.75).lerp(Vector3(.50,.32,-9.65),k),"to":Vector3(-.60,.34,-8.3),"fov":40.,"focus":1.6,"blur":.03,"shake":.3}],
		[STOW,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(LANE+1.02,1.62,3.05).lerp(Vector3(LANE+.98,1.58,3.0),k),"to":Vector3(LANE+.02,.62,1.75),"fov":40.,"focus":2.,"blur":.02,"shake":.4}],
		[SHUT,func(t: float,_k: float) -> Dictionary: return {"eye":inside(Vector3(-.50,.76,1.07)),"to":inside(Vector3(.14,1.02,2.7)),"fov":70.,"focus":1.4,"blur":.01,"shake":.2,"dark":HareStoryActing.ease_in((t-(SHUT+1.62))/.06)}],
		[LAST,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(3.0,1.35,6.2).lerp(Vector3(2.95,1.35,6.0),k),"to":Vector3(-.7,.80,.6),"fov":40.,"blur":0.,"shake":.2}],
		# 자리를 옮기지 않는 카메라 하나로 마지막까지. 작은 병 하나로 긴 자국을 지운다.
		[POUR,func(_t: float,_k: float) -> Dictionary: return stare()],
		[TURN,func(t: float,_k: float) -> Dictionary:
			var view := stare()
			view["dark"] = HareStoryActing.ease_in((t-(FINISH-1.3))/1.2)
			return view],
		[GRASP,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(LANE-.66,1.16,1.78).lerp(Vector3(LANE-.59,1.14,1.79),k),"to":Vector3(LANE+.03,.985,1.83),"fov":36.,"focus":.65,"blur":.03,"shake":.5}]]
	var from := DOWN
	for part: Array in EDIT:
		var view: Callable
		for row: Array in later:
			if row[0]<=part[0]+.001:
				view = row[1]
		var start := from
		shots.append([from,func(t: float,k: float) -> Dictionary: return view.call(part[0]+t-start,k)])
		from += part[1]-part[0]

static func stare() -> Dictionary:
	return {"eye":Vector3(.95,.62,-17.6),"to":Vector3(-.55,1.05,-4.),"fov":33.,"blur":0.,"shake":0.}

func sound() -> void:
	var here := "res://story/scenes/strike/sound/"
	var kept := "res://story/scenes/parking/sound/"
	var step := "res://assets/audio/sfx/step_concrete_%d.ogg"
	cues = [[0.,here+"ride.ogg",0.],[DOWN,here+"idle.ogg",-4.],[HIT,here+"hit.ogg",2.],[HIT+3.2,here+"idle_in.ogg",-2.],[PRESS,here+"tap.ogg",-8.],[WIPE,here+"wiper.ogg",-3.]]
	voicemail()
	# 내린 뒤
	var after := [
		[OUT-.9,kept+"latch.ogg",-9.],[33.5,"cloth",0.],[39.9,"cloth",-1.],[42.6,"cloth",-7.],[44.,here+"tap.ogg",-14.],[44.5,here+"tap.ogg",-14.],[45.3,here+"tap.ogg",-14.],[48.6,"breath_out",0.],[51.5,here+"tap.ogg",-16.],[52.,here+"tap.ogg",-16.],[52.5,here+"tap.ogg",-16.],[54.2,"cloth",-10.],
		[OPEN+.55,kept+"latch.ogg",-3.],[OPEN+1.2,"cloth",-8.],
		[LIFT+1.1,"cloth",0.],[LIFT+1.9,"fall",-7.],[LIFT+3.4,"cloth",0.],[LIFT+4.3,"fall",-4.],[LIFT+5.9,"cloth",0.],[LIFT+6.8,"fall",-5.],
		[TUCK+.3,"cloth",0.],[TUCK+1.6,"cloth",0.],[FETCH+2.65,here+"pick.ogg",-6.],[STOW+1.75,here+"shovel.ogg",-3.],[SHUT+1.62,kept+"lid.ogg",2.],[LAST+2.7,"cloth",-6.],
		[GRASP+.2,"cloth",-1.],[GRASP+1.3,"cloth",0.],[GRASP+2.1,"breath_dead",-6.],[PEEL[0]+GRASP,"cloth",-11.],[PEEL[1]+GRASP,"cloth",-11.],[PEEL[2]+GRASP,"cloth",-11.],[PEEL[3]+GRASP,"cloth",-9.],[GRASP+6.75,"fall",-8.],
		[POUR+1.1,here+"pour.ogg",-7.],[TURN-.9,kept+"latch.ogg",-10.],[TURN,here+"turn.ogg",0.]]
	for k in 9:
		after.append([OUT+.35+k*.57,step % (k%4),-9.+k*.5])
	# 한 발 디딜 때마다 옷과 뒤꿈치가 한 번씩 끌린다.
	for t: float in [HAUL+.35,HAUL+1.35,HAUL+2.35,HAUL+3.30,HAUL+4.25,HAUL_CAR+.30,HAUL_CAR+1.25,HAUL_CAR+2.20,HAUL_CAR+4.35,HAUL_CAR+5.30,HAUL_CAR+6.25,HAUL_CAR+7.20]:
		after.append([t,step % (int(t)%4),-10.])
		if t<LIFT-.5:
			after.append([t-.10,"cloth",0.])
	for t: float in [LIFT+3.5,LIFT+6.,FETCH+.55,FETCH+1.10,FETCH+1.55,POUR+3.4,POUR+4.1]:
		after.append([t,step % (int(t*2.)%4),-9.])
	var from := DOWN
	for part: Array in EDIT:
		for row: Array in after:
			if row[0]>=part[0]-.1 and row[0]<part[1]:
				cues.append([from+row[0]-part[0],row[1],row[2]])
		from += part[1]-part[0]
	for k in 2:
		cues.append([DOWN+k*56.,kept+"night.ogg",-26.])

## 집에서 온 음성 메시지. 차가 멈춘 뒤에도 그대로 나온다.
func voicemail() -> void:
	for row: Array in [[10.0,12.0,"전화","음성 메시지가 한 건 있습니다."],[12.6,13.9,"child","아빠. 나야."],[14.5,16.9,"child","나 아직 안 자. 엄마가 자래."],[17.6,19.6,"child","나 오늘 이 빠졌다. 아랫니."],
			[20.3,22.4,"child","아랫니는 지붕에 던져야 된대."],[23.1,25.7,"child","아빠 오면 같이 던질래. 안 자고 있을게."],[29.6,31.0,"child","…언제 와?"],[33.0,34.6,"child","아빠, 잘 자."],[36.2,38.8,"전화","메시지가 끝났습니다."]]:
		lines.append({"from":row[0],"to":row[1],"who":row[2],"text":row[3],"voice":""})
