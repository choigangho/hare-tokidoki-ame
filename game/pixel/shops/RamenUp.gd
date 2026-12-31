extends RefCounted
## 라멘집 2층의 뼈대: 지붕 밑까지 트인 천장, 뚫린 자리, 높낮이. 손과 자는 Ramen.gd 의 것을 쓴다(s).
## 지붕은 겉(Hull.gd)의 기와와 같은 맞배다. 용마루가 거리와 나란하고 가운데(z -3.7)가 가장 높다.
const L := -3.1
const R := 3.1
const F := 3.5
const D := 7.4
const EAVE := 6.80       # 앞뒤 벽에서 지붕널의 높이
const RIDGE := 7.86
const MID := -3.7
var s: Node3D
var town: Control

func _init(shop: Node3D) -> void:
	s = shop
	town = shop.town

func roof_y(z: float) -> float: return lerpf(RIDGE,EAVE,absf(z-MID)/-MID)

func log_(a: Vector3,b: Vector3,r: float,bend := 0.,n := 7) -> void:      # 휜 통나무
	for i in n:
		var u := float(i)/n
		var v := float(i+1)/n
		s.roll_("mu_beam",a.lerp(b,u)+Vector3.UP*bend*sin(u*PI),a.lerp(b,v+.004)+Vector3.UP*bend*sin(v*PI),r,false)

func post(x: float,z: float,y0: float,y1: float,w := .13) -> void:      # 결이 위아래로 선 기둥
	for k: Array in [[Vector3.RIGHT,Vector3.BACK],[Vector3.FORWARD,Vector3.RIGHT],[Vector3.LEFT,Vector3.FORWARD],[Vector3.BACK,Vector3.LEFT]]:
		town.face("mu_pillar",Vector3(x,y1,z)+(k[1]-k[0])*w*.5,k[0],Vector3.DOWN,Vector2(w,y1-y0),Vector2(fposmod(x*.7+z*.3+k[0].x*.11,.18),0.))
	town.face("mu_pillar",Vector3(x-w*.5,y0,z+w*.5),Vector3.RIGHT,Vector3.FORWARD,Vector2(w,w))

func bar_x(x0: float,x1: float,y: float,z: float,h := .14,w := .11,t := "mu_beam") -> void:
	s.block(t,Vector3(x0,y,z-w*.5),Vector3.RIGHT,Vector3.BACK,Vector3(x1-x0,h,w))

func bar_z(z0: float,z1: float,y: float,x: float,h := .14,w := .11,t := "mu_beam") -> void:
	s.block(t,Vector3(x-w*.5,y,z0),Vector3.RIGHT,Vector3.BACK,Vector3(w,h,z1-z0))

# 바닥판. sides 는 보이는 옆면(F 앞, B 뒤, L, R)
func deck(x0: float,x1: float,z0: float,z1: float,y: float,down := 0.,sides := "") -> void:
	town.face("mu_floor",Vector3(x0,y,z0),Vector3.RIGHT,Vector3.BACK,Vector2(x1-x0,z1-z0),Vector2(x0+4.,z0+9.))
	if "F" in sides: town.face("mu_beam",Vector3(x0,y,z1),Vector3.RIGHT,Vector3.DOWN,Vector2(x1-x0,down))
	if "B" in sides: town.face("mu_beam",Vector3(x1,y,z0),Vector3.LEFT,Vector3.DOWN,Vector2(x1-x0,down))
	if "L" in sides: town.face("mu_beam",Vector3(x0,y,z0),Vector3.BACK,Vector3.DOWN,Vector2(z1-z0,down))
	if "R" in sides: town.face("mu_beam",Vector3(x1,y,z1),Vector3.FORWARD,Vector3.DOWN,Vector2(z1-z0,down))

func gable(x: float,way: float) -> void:
	for k: Array in [[0.,MID],[MID,-D]]:
		var a := Vector3(x,6.2,k[0])
		var b := Vector3(x,6.2,k[1])
		var c := Vector3(x,roof_y(k[1]),k[1])
		var d := Vector3(x,roof_y(k[0]),k[0])
		var n := Vector3(way,0,0)
		var v := [a,b,c,d].map(func(p: Vector3) -> Array: return [p,n,Vector2(-p.z/3.,(7.95-p.y)/3.75),Vector3.FORWARD*way])
		s.quad("mu_soot",v if way>0. else [v[1],v[0],v[3],v[2]])

# 지붕틀: 지붕널, 서까래, 도리, 대들보. sky 는 천창 [x0, x1, z0, z1]
func roof(sky := []) -> void:
	var n := 2 if sky.is_empty() else 5
	var xs := [L,R] if n==2 else [L,sky[0],sky[1],R]
	for side: Array in [[0.,MID],[MID,-D]]:
		var zs := [side[0],side[1]]
		if not sky.is_empty() and sky[3]<=side[0] and sky[2]>=side[1]: zs = [side[0],sky[3],sky[2],side[1]]
		for i in xs.size()-1:
			for j in zs.size()-1:
				if zs.size()==4 and i==1 and j==1: continue
				var p := func(x: float,z: float) -> Vector3: return Vector3(x,roof_y(z),z)
				s.sheet_("rm_ceil",p.call(xs[i+1],zs[j]),p.call(xs[i],zs[j]),p.call(xs[i],zs[j+1]),p.call(xs[i+1],zs[j+1]))
	for i in 15:      # 서까래
		var x := L+.10+i*(R-L-.2)/14.
		if not sky.is_empty() and x>sky[0] and x<sky[1]:
			s.rod(Vector3(x,roof_y(0)-.04,0),Vector3(x,roof_y(sky[3])-.04,sky[3]),.06,"mu_beam")
			s.rod(Vector3(x,roof_y(sky[2])-.04,sky[2]),Vector3(x,roof_y(MID)-.04,MID),.06,"mu_beam")
		else:
			s.rod(Vector3(x,roof_y(0)-.04,0),Vector3(x,roof_y(MID)-.04,MID),.06,"mu_beam")
		s.rod(Vector3(x,roof_y(MID)-.04,MID),Vector3(x,roof_y(-D)-.04,-D),.06,"mu_beam")
	for z: float in [-.10,-1.3,-2.5,MID,-4.9,-6.1,-D+.1]:
		bar_x(L,R,roof_y(z)-.21,z,.14,.12)

func truss(y := 6.02,at := [-.68,1.45]) -> void:
	log_(Vector3(L,y,MID),Vector3(R,y,MID),.17,.13)      # 소 등처럼 휜 큰 들보
	for x: float in at:
		var top: float = y+.13*sin((x-L)/(R-L)*PI)+.24
		log_(Vector3(x,y+.22,0),Vector3(x,top,MID),.115,.03,5)
		log_(Vector3(x,top,MID),Vector3(x,y+.22,-D),.115,.03,5)
	for x: float in at:
		for z: float in [-1.3,-2.5,MID,-4.9,-6.1]:
			post(x,z,y+.25,roof_y(z)-.2,.10)
	bar_x(L,R,roof_y(MID)-.75,MID,.10,.045)

func walls(back := F) -> void:
	s.wall_("mu_plaster",Vector2(L,0),Vector2(L,-D),F-.75,6.2)
	s.wall_("mu_plaster",Vector2(R,-D),Vector2(R,0),2.75,6.2)
	s.wall_("mu_plaster",Vector2(L,-D),Vector2(R,-D),F,6.85)
	s.wall_("mu_plaster",Vector2(R,-.05),Vector2(L,-.05),F-.75,6.85,[[R-2.85,R-2.15,4.87,5.69],[R-.72,R+2.75,4.22,5.90]])
	gable(L,1.)
	gable(R,-1.)
	for x: float in [L+.06,R-.06]:
		for z: float in [-.1,-1.55,-4.75,-D+.07]:
			post(x,z,F if z>-1.7 or z<-4.7 or x<0. else 3.5,roof_y(z)-.2)
	for z: float in [-.12,-D+.06]:
		bar_x(L,R,6.05,z,.16,.12)
	for x: float in [L+.03,R-.03]: bar_z(-D,0.,6.08,x,.15,.07)

func window(y: float,seats: Array,chair := .0) -> void:      # 내민 창: 창틀 안쪽, 천장, 상이 되는 바닥
	var a := -2.78
	var b := .75
	var w := b-a
	town.face("mu_bay_in",Vector3(b,5.93,.555),Vector3.LEFT,Vector3.DOWN,Vector2(w,1.75))
	town.face("mu_bay_side",Vector3(a+.03,5.93,.56),Vector3.FORWARD,Vector3.DOWN,Vector2(.62,1.75))
	town.face("mu_bay_side",Vector3(b-.03,5.93,-.06),Vector3.BACK,Vector3.DOWN,Vector2(.62,1.75))
	town.face("rm_ceil",Vector3(a,5.90,-.05),Vector3.RIGHT,Vector3.BACK,Vector2(w,.62))
	s.block("rm_countertop",Vector3(a+.03,4.185,-.36),Vector3.RIGHT,Vector3.BACK,Vector3(w-.06,.035,.91))
	s.block("mu_frame",Vector3(a+.03,4.09,-.10),Vector3.RIGHT,Vector3.BACK,Vector3(w-.06,.095,.05))
	for x: float in [a+.10,-1.,b-.12]:
		s.rod(Vector3(x,y+.12,-.08),Vector3(x,4.14,-.30),.05,"mu_frame")
	for i in seats.size():
		var x := a+.42+i*(w-.84)/maxf(seats.size()-1,1.)
		if chair>0.:
			stool(Vector3(x,y,-.58),chair)
		else:
			s.chair_(Vector3(x,y,-.60 if seats[i][0] else -.44),0.)
		if seats[i][0]:
			town.actor(seats[i][0],Vector3(x,y+(chair-.45 if chair>0. else 0.),-.60),0.,seats[i][1])
			s.ware("water",Vector3(x+.2,4.22,-.16))

func stool(at: Vector3,h: float) -> void:
	s.block("mu_vinyl",at+Vector3(-.16,h-.05,-.16),Vector3.RIGHT,Vector3.BACK,Vector3(.32,.05,.32))
	for x: float in [-.13,.13]:
		for z: float in [-.13,.13]:
			s.rod(at+Vector3(x*1.2,0,z*1.2),at+Vector3(x,h-.05,z),.034,"mu_frame")
	for x: float in [-.145,.145]:
		s.rod(at+Vector3(x,.24,-.145),at+Vector3(x,.24,.145),.022,"mu_frame")
		s.rod(at+Vector3(-.145,.24,x),at+Vector3(.145,.24,x),.022,"mu_frame")

func steps(x0: float,x1: float,z: float,y: float,rise: float,n: int,run := .26) -> void:      # z 에서 뒤로 오르는 단. 마지막 단은 바닥판
	for i in n-1:
		s.block("mu_tread",Vector3(x0,y,z-run*(i+1)),Vector3.RIGHT,Vector3.BACK,Vector3(x1-x0,rise*(i+1),run))

func lamp(x: float,y: float,z: float,e: float,shadow := false) -> void:      # 지붕틀에서 길게 내린 등. y 는 갓의 밑
	var node := Node3D.new()
	var hi := roof_y(z)-.12
	node.position = Vector3(x,hi,z)
	s.up_.add_child(node)
	town.stage = node
	var kept: Dictionary = town.bins
	town.bins = {}
	s.rod(Vector3(0,y-hi+.28,0),Vector3.ZERO,.012,"metal")
	town.pack()
	town.bins = kept
	town.loose("rm_lamp",Vector3(0,y-hi,0))
	town.lamp(Vector3(0,y-hi-.08,.03),"ffc690",e*1.3,3.6,shadow)
	for child in node.get_children():
		if child is GeometryInstance3D: child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = s.up_
	s.lamps_up.append(node)

func lattice(a: Vector3,b: Vector3,h: float,gap := .085) -> void:      # 세로살 칸막이
	var u := Vector3.UP
	s.rod(a+u*h,b+u*h,.05,"mu_frame")
	s.rod(a+u*.06,b+u*.06,.05,"mu_frame")
	s.rod(a+u*h*.62,b+u*h*.62,.022,"mu_frame")
	var n := int(a.distance_to(b)/gap)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		s.rod(p,p+u*h,.022 if i%n else .07,"mu_frame")

func build(kind: String) -> void:
	walls()
	call("plan_"+kind)

# ㄱ. 굴뚝 마당: 주방 위를 지붕까지 튼 옛집의 불집(火袋). 난간에 붙은 상에서 주방이 내려다보인다.
# 바닥은 한 높이고(쟁반을 들고 계단을 오르내리지 않게), 점원 둘이 승강기에서 모든 자리까지 막힘없이 간다(사용자 2026-12-31)
const HOLE := [-3.1,-.75,-4.75,-1.55]      # 1층 천장도 같은 자리를 비운다(Ramen.gd 의 build)
const LIFT := Vector3(-1.95,F+.92,-4.42)      # 음식 승강기. 1층 승강기(뒷벽 -4.93)의 바로 위
func plan_a() -> void:
	roof([-2.5,-1.2,-2.35,-1.45])
	truss()
	deck(L,R,-1.55,0.,F,.75,"B")
	deck(-.75,2.25,-4.75,-1.55,F,.75,"L")
	deck(L,R,-D,-4.75,F,.75,"F")
	town.face("mu_floor",Vector3(2.25,F,-1.9),Vector3.RIGHT,Vector3.BACK,Vector2(.85,.36),Vector2(6.25,7.1))
	town.face("mu_beam",Vector3(2.25,F,-1.9),Vector3.FORWARD,Vector3.DOWN,Vector2(2.8,.75))
	town.face("mu_beam",Vector3(R,F,-1.9),Vector3.LEFT,Vector3.DOWN,Vector2(.85,.75))
	# 불집의 벽은 주방에서 지붕까지 하나로 이어지고 김에 그을었다
	town.face("mu_soot",Vector3(L+.012,6.2,-1.55),Vector3.FORWARD,Vector3.DOWN,Vector2(3.2,3.45))
	for z: float in [-1.60,-3.12,-4.70]: post(L+.05,z,2.75,roof_y(z)-.2,.14)
	for y: float in [F-.10,5.35]: bar_z(-4.70,-1.6,y,L+.05,.13,.07)
	for k: Array in [[-.75,-1.55],[-.75,-4.70]]: post(k[0],k[1],F-.74,6.2,.19)
	bar_z(-4.70,-1.55,F-.30,-.75,.30,.16)
	# 허리판
	for k: Array in [[Vector2(L+.02,0),Vector2(L+.02,-1.52)],[Vector2(L+.02,-4.8),Vector2(L+.02,-D)],[Vector2(L,-D+.02),Vector2(R,-D+.02)],[Vector2(R-.02,-D),Vector2(R-.02,-4.7)],[Vector2(R-.02,-1.9),Vector2(R-.02,0)],[Vector2(R,-.07),Vector2(.72,-.07)]]:
		s.wall_("mu_dado",k[0],k[1],F,F+.9375)
	s.wall_("mu_dado",Vector2(.72,-.07),Vector2(L,-.07),F,4.16)
	# 난간, 그리고 거기 붙은 좁은 상
	s.rail_(Vector3(-.75,F,-1.65),Vector3(-.75,F,-4.60))
	s.rail_(Vector3(L+.12,F,-1.55),Vector3(-.85,F,-1.55))
	s.rail_(Vector3(L+.12,F,-4.72),Vector3(-2.36,F,-4.72))
	s.rail_(Vector3(-1.54,F,-4.72),Vector3(-.85,F,-4.72))
	s.rail_(Vector3(2.25,F,-1.9),Vector3(2.25,F,-4.68))
	s.rail_(Vector3(2.25,F,-1.9),Vector3(R-.05,F,-1.9))
	s.block("mu_desk",Vector3(-.34,F+.70,-4.55),Vector3.BACK,Vector3.LEFT,Vector3(2.85,.035,.40))
	for z: float in [-1.8,-3.1,-4.4]: s.rod(Vector3(-.70,F+.42,z),Vector3(-.42,F+.70,z),.045,"mu_frame")
	var i := 0
	for k: Array in [["mu_clerk_noodle",.7],["mu_painter_broth",.1],["mu_elder_broth",.3],["mu_nurse_noodle",.6]]:
		var z := -1.98-.74*i
		s.chair_(Vector3(-.10,F,z),-PI*.5)
		town.actor(k[0],Vector3(-.10,F,z),-PI*.5,k[1])
		s.ware("water",Vector3(-.50,F+.735,z+.24))
		i += 1
	s.ware("set",Vector3(-.60,F+.735,-2.36))
	s.ware("set",Vector3(-.60,F+.735,-3.84))
	s.ware("beer",Vector3(-.56,F+.735,-3.10))
	s.plate_("mu_gyoza",Vector3(-.52,F+.735,-2.98),PI*.5)
	window(F,[["mu_teacher_gaze",.1],["mu_guest_gaze",.4],["mu_lady_gaze",.0],["mu_student_dig",.2]])
	s.ware("bowl2",Vector3(-2.36,4.22,-.12))
	s.plate_("mu_gyoza",Vector3(.30,4.22,-.16),0.)
	s.ware("set",Vector3(-1.02,4.22,.18))
	town.loose("plant0",Vector3(-2.52,4.22,.36)).scale = Vector3.ONE*.55
	s.board_(Vector3(1.86,F,-2.42),0.,[[0,-1,"mu_worker_noodle",.3],[0,1,"mu_mate_laugh",.1]],2,.62,false)
	s.board_(Vector3(-2.20,F,-6.52),0.,[[1,1,"mu_boy_noodle",.0],[1,-1,"mu_girl_laugh",.2],[-1,1,"mu_father_noodle",.4],[-1,-1,"mu_mother_dig",.3]],1)
	s.board_(Vector3(-.28,F,-6.52),0.,[[-1,-1,"mu_wife_chat",.4],[1,1,"mu_captain_broth",.6],[1,-1,"mu_driver_noodle",.5]],2)
	# 솥 위 후드의 연통이 그대로 지붕을 뚫는다
	s.block("rm_duct",Vector3(L+.26,2.75,-2.88),Vector3.RIGHT,Vector3.BACK,Vector3(.30,roof_y(-2.7)-2.75,.36))
	for y: float in [3.6,4.7,5.8,6.9]: s.block("mt_iron",Vector3(L+.245,y,-2.895),Vector3.RIGHT,Vector3.BACK,Vector3(.33,.05,.39))
	lift()
	goods()
	keepsakes()
	for k: Array in [[-2.2,F+1.62,-6.52,.75,false],[-.28,F+1.62,-6.52,.85,true],[1.86,F+1.62,-2.42,.75,false],[-.28,F+1.70,-2.35,.6,false],[-.28,F+1.70,-3.83,.7,true],[-1.0,F+1.72,-.55,.7,false],[2.2,F+1.72,-5.9,.55,false]]: lamp(k[0],k[1],k[2],k[3],k[4])
	lights()

# 1층에서 올라온 통. 뒤쪽 통로로 문이 열리고 점원이 거기서 받는다
func lift() -> void:
	var node := Node3D.new()
	node.position = Vector3(LIFT.x,0,LIFT.z)
	node.rotation.y = PI
	s.up_.add_child(node)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.stage = node
	s.block("mu_stick",Vector3(-.36,2.75,-.34),Vector3.RIGHT,Vector3.BACK,Vector3(.72,LIFT.y-2.75,.34))
	s.hatch(Vector3(0,LIFT.y,-.33),Vector2(.72,.98),.33)
	s.block("mu_stick",Vector3(-.36,LIFT.y+.98,-.34),Vector3.RIGHT,Vector3.BACK,Vector3(.72,.16,.34))
	town.face("mu_stick",Vector3(.36,LIFT.y+1.14,-.345),Vector3.LEFT,Vector3.DOWN,Vector2(.72,LIFT.y+1.14-2.75))
	for x: float in [-.34,.34]: s.rod(Vector3(x,LIFT.y+1.1,-.17),Vector3(x,roof_y(LIFT.z)-.1,-.17),.03)
	town.pack()
	town.stage = s.up_
	town.bins = kept
	s.lift_.append(s.piece(Vector3(LIFT.x,LIFT.y+.12,LIFT.z+.17),func() -> void:
		s.dish(Vector3.ZERO)
		s.top("mt_soup0",Vector3(0,.066,0),.098)))
	town.actor("mu_maid_carry",Vector3(LIFT.x+.07,F,-5.28),0.,0.)

	# 서빙대: 승강기 곁, 난간 위에 얹은 선반. 쟁반을 여기서 채운다
	s.block("mu_desk",Vector3(-1.55,F+.93,-4.84),Vector3.RIGHT,Vector3.BACK,Vector3(.68,.03,.42))
	for x: float in [-1.45,-.97]: s.rod(Vector3(x,F+.62,-4.72),Vector3(x,F+.93,-4.48),.035,"mu_frame")
	s.ware("plates",Vector3(-1.42,F+.96,-4.56))
	s.ware("jug",Vector3(-1.22,F+.96,-4.55))
	s.stack(Vector3(-1.0,F+.96,-4.56),4)
	for k in 4: s.ware("water",Vector3(-1.44+k*.09,F+.96,-4.74))
	waiter = town.actor("mu_waiter_serve",Vector3(-1.0,F,-5.30),0.,0.)

# 나르는 점원: 서빙대에서 쟁반을 채워 창가 쪽을 한 바퀴, 다시 채워 안쪽을 한 바퀴. 서는 곳마다 내려놓고 빈 그릇을 거둔다
# [거쳐 갈 자리들, 서서 보는 쪽]. 0 은 거리 쪽(+z), PI/2 는 +x
var waiter: MeshInstance3D
const SHELF := Vector2(-1.0,-5.26)
const ROUND := [
	[[Vector2(.95,-5.22),Vector2(1.08,-2.42)],PI*.5],      # 두 사람 상
	[[Vector2(.80,-1.22),Vector2(-.50,-1.22)],PI],      # 난간 상의 거리 쪽 끝
	[[Vector2(-1.01,-.90)],0.],      # 창가, 두 의자 사이
	[[Vector2(-.50,-1.15),Vector2(.80,-1.22),Vector2(.95,-5.22),SHELF],0.],
	[[Vector2(-.50,-5.03)],0.],      # 난간 상의 안쪽 끝
	[[Vector2(-1.10,-5.45),Vector2(-1.28,-6.36)],PI*.5],      # 네 사람 상 둘의 사이에서 오른쪽
	[[Vector2(-1.20,-6.36)],-PI*.5],      # 돌아서 왼쪽
	[[SHELF],0.]]
const PACE := 1.03       # 걸음 그림의 발이 미끄러지지 않는 빠르기(m/s)
const STAND := 4.      # 한 자리에 서는 시간. 내려놓고 거두는 그림의 길이

func along(line: Array,d: float) -> Vector2:
	for i in line.size()-1:
		var l: float = line[i].distance_to(line[i+1])
		if d<=l: return line[i].lerp(line[i+1],maxf(d,0.)/l)
		d -= l
	return line[-1]

func serve(clock: float) -> void:
	var legs := []
	var from := SHELF
	var whole := 0.
	for k: Array in ROUND:
		var line: Array = [from]+k[0]
		var l := 0.
		for i in line.size()-1: l += line[i].distance_to(line[i+1])
		legs.append([line,l])
		whole += STAND+l/PACE
		from = line[-1]
	var t := fposmod(clock-33.4,whole)
	var n := 0
	while n<legs.size()-1 and t>=STAND+legs[n][1]/PACE:
		t -= STAND+legs[n][1]/PACE
		n += 1
	var line: Array = legs[n][0]
	var at := maxf(t-STAND,0.)*PACE
	var ahead := along(line,at+.3)-along(line,at-.3)      # 모퉁이에서는 앞뒤 한 걸음을 이은 쪽을 본다
	var walk := atan2(ahead.x,ahead.y)
	var old: Array = legs[n-1][0]
	var came: Vector2 = old[-1]-old[-2]
	var look: float = ROUND[n-1][1]
	var turn := walk
	if t<STAND: turn = lerp_angle(lerp_angle(atan2(came.x,came.y),look,smoothstep(0.,.35,t)),walk,smoothstep(STAND-.3,STAND,t))
	var p := along(line,at)
	waiter.position = Vector3(p.x,F,p.y)
	waiter.set_meta("heading",turn)
	if t<STAND: town.play(waiter,"mu_waiter_serve",t)
	else: town.play(waiter,"mu_waiter_walk",t-STAND)

func goods() -> void:
	# 올라서면 맞은편: 그릇장과 물
	s.block("mu_frame",Vector3(1.40,F,-D+.03),Vector3.RIGHT,Vector3.BACK,Vector3(1.45,.86,.40))
	s.block("mu_desk",Vector3(1.38,F+.86,-D+.03),Vector3.RIGHT,Vector3.BACK,Vector3(1.49,.03,.43))
	for i in 4: s.stack(Vector3(1.58+i*.27,F+.89,-D+.24),[5,7,4,6][i])
	s.ware("jug",Vector3(2.70,F+.89,-D+.24))
	s.block("mu_frame",Vector3(R-.98,F,-.42),Vector3.RIGHT,Vector3.BACK,Vector3(.90,.74,.34))
	s.block("mu_desk",Vector3(R-1.0,F+.74,-.43),Vector3.RIGHT,Vector3.BACK,Vector3(.94,.03,.37))
	s.ware("jug",Vector3(R-.80,F+.77,-.25))
	for i in 7: s.ware("water",Vector3(R-.56+(i%4)*.085,F+.77,-.30+.09*(i/4)))
	# 불집의 벽에 건 붓글씨 차림표. 난간 자리에서 마주 보인다
	for i in 6: town.crate("mu_menu%d"%i,"mt_white",Vector3(L+.10,F+.95,(-1.88-i*.31 if i<2 else -3.32-(i-2)*.31)),.006,PI*.5)
	# 계단 위의 높은 벽: 처음 문을 열던 날의 사진과 시계
	s.block("mu_frame",Vector3(R-.03,F+1.10,-3.75),Vector3.BACK,Vector3.LEFT,Vector3(1.10,.72,.025))
	town.face("mu_photo",Vector3(R-.06,F+1.80,-3.73),Vector3.BACK,Vector3.DOWN,Vector2(1.06,.68),Vector2.ZERO,null,Vector2i.ONE,true)
	town.crate("rm_clock","rm_beam",Vector3(R-.05,F+1.45,-5.7),.09,-PI*.5)
	town.face("rm_nook",Vector3(1.42,F+2.45,-D+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.4,1.40),Vector2(.28,.45))
	town.face("rm_nook",Vector3(-1.75,F+2.45,-D+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.4,1.20),Vector2(.28,.45))
	# 천창: 살과 유리
	for x: float in [-2.5,-2.07,-1.63,-1.2]: s.rod(Vector3(x,roof_y(-1.45)+.01,-1.45),Vector3(x,roof_y(-2.35)+.01,-2.35),.045,"mu_frame")
	for z: float in [-1.45,-1.9,-2.35]: s.rod(Vector3(-2.5,roof_y(z)+.01,z),Vector3(-1.2,roof_y(z)+.01,z),.045,"mu_frame")

# 벽에 거는 납작한 것. rect 는 모음 그림에서 오릴 자리(1/32 m), at 은 한가운데, out 은 벽에서 나오는 쪽, tilt 는 비스듬한 정도
func hang(art: String,rect: Rect2,at: Vector3,out: Vector3,tilt := 0.,deep := .006,flank := "mt_white",grow := 1.) -> void:
	var size := rect.size/32.*grow
	var r := Vector3.UP.cross(out).rotated(out,tilt)
	var d := Vector3.DOWN.rotated(out,tilt)
	var o := at-r*size.x*.5-d*size.y*.5
	town.face(art,o+out*deep,r*grow,d*grow,rect.size/32.,rect.position/32.)
	if deep<.003: return      # 붙인 딱지는 두께가 없다
	town.face("mu_pillar",o+out*.001+r*.007+d*.012,r,d,size)      # 벽에 진 얇은 그늘
	town.face(flank,o,r,out,Vector2(size.x,deep))
	town.face(flank,o+d*size.y+out*deep,r,-out,Vector2(size.x,deep))
	town.face(flank,o,out,d,Vector2(deep,size.y))
	town.face(flank,o+r*size.x+out*deep,-out,d,Vector2(deep,size.y))

func card(n: int,at: Vector3,out: Vector3,tilt := 0.) -> void: hang("mu_shiki",Rect2(n%4*8,n/4*9,8,9),at+out*.004,out,tilt,.006,"mt_white",1.2)      # 멀리서도 보이게 큰 색지(가로 30cm)

# 손님이 남기고 간 것과 받은 것(사용자 2026-12-31 "벽이 허전"). 세 군데에만 모으고 나머지 벽은 비운다. 그림은 nikai.py 의 keepsakes()
func keepsakes() -> void:
	var b := -D+.022      # 뒷벽, 두 창 사이. 가운데의 바랜 것부터 바깥으로 늘었다
	for k: Array in [[8,.55,1.69,.0],[0,.88,1.71,.015],[1,.53,2.07,-.02],[12,.21,1.67,.02],[3,.87,2.09,.0],[11,.20,2.05,.0],[6,1.21,1.73,-.12],[2,1.21,2.11,.02],[14,.57,1.31,-.02],[13,-.13,2.09,.03],[16,.24,1.29,.04],[4,-.14,1.70,-.01],[15,.90,1.33,.0]]:
		card(k[0],Vector3(k[1],F+k[2],b),Vector3.BACK,k[3])
	hang("mu_prize",Rect2(9,5,11,8),Vector3(.54,F+2.40,b),Vector3.BACK,0.,.025,"mu_frame")
	s.block("mu_frame",Vector3(1.10,F+1.17,-D+.02),Vector3.RIGHT,Vector3.BACK,Vector3(.29,.025,.17))      # 고양이 선반
	for i in 3: town.face("wd_neko",Vector3(1.16,F+1.195+.24,-D+.135-i*.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.176,.24),Vector2.ZERO,null,Vector2i.ONE,true)
	var w := R-.022      # 계단 쪽 벽: 받은 상과 해마다의 딱지, 기둥 너머에 기사와 사진
	hang("mu_prize",Rect2(0,0,9,12),Vector3(w,F+1.80,-4.38),Vector3.LEFT,0.,.03,"mu_frame")
	for k: Array in [[0,-4.24,1.47],[1,-4.40,1.49],[2,-4.56,1.46],[3,-4.31,1.31],[4,-4.48,1.32]]:
		hang("mu_prize",Rect2(9+k[0]*5,0,4.8,4.8),Vector3(w,F+k[2],k[1]),Vector3.LEFT,.0,.0015)
	hang("mu_prize",Rect2(27,5,9,12),Vector3(w,F+1.74,-5.02),Vector3.LEFT,.0,.02,"mu_frame")
	hang("mu_prize",Rect2(20,5,7,5.6),Vector3(w,F+1.86,-5.33),Vector3.LEFT,.03,.02,"mu_frame")
	card(5,Vector3(w,F+1.35,-5.03),Vector3.LEFT,.02)
	card(9,Vector3(w,F+1.42,-5.35),Vector3.LEFT,-.09)
	var l := L+.022      # 승강기 뒤쪽 벽
	hang("mu_prize",Rect2(36,5,8,13),Vector3(l,F+1.62,-5.35),Vector3.RIGHT,0.,.006)
	card(10,Vector3(l,F+1.72,-6.27),Vector3.RIGHT,.0)
	card(7,Vector3(l,F+1.69,-6.62),Vector3.RIGHT,.05)

func beam_of(at: Vector3,to: Vector3,tint: String,power: float,angle: float,fog: float,shadow := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.transform = Transform3D(Basis.IDENTITY,at).looking_at(to,Vector3.BACK if absf((to-at).normalized().y)>.9 else Vector3.UP)
	l.light_color = Color(tint)
	l.light_energy = power
	l.spot_range = at.distance_to(to)+3.
	l.spot_angle = angle
	l.spot_attenuation = .5
	l.light_cull_mask = 16
	l.shadow_enabled = shadow
	l.shadow_caster_mask = 16
	l.shadow_bias = .03
	l.light_volumetric_fog_energy = fog
	s.up_.add_child(l)
	return l

func lights() -> void:
	beam_of(Vector3(-1.9,1.5,-3.0),Vector3(-1.75,7.,-3.05),"ffb46a",9.,50.,1.6)      # 밑에서 올라오는 주방 불빛
	beam_of(Vector3(-1.85,8.6,-1.5),Vector3(-1.75,3.,-3.2),"9db8e0",1.9,20.,2.6)       # 천창으로 드는 하늘빛
	town.lamp_layers = 16
	for k: Array in [[Vector3(.4,6.35,-2.1),2.3],[Vector3(.2,6.45,-5.2),1.9],[Vector3(2.2,6.35,-3.2),1.4]]: town.lamp(k[0],"ff9a52",k[1],3.6)      # 갓 위로 새어 지붕틀에 번진 빛
	town.lamp(Vector3(2.1,F+1.5,-D+.6),"ffb050",.9,3.)
	town.lamp(Vector3(-1.0,F+1.4,-D+.5),"ffb050",.6,2.6)
	town.lamp(Vector3(2.7,F+1.5,-3.4),"ffc890",.6,3.)
	for k: Array in [[Vector3(-2.0,2.7,-2.5),Vector2(1.7,3.8),.24,3.],[Vector3(-1.7,2.9,-3.6),Vector2(1.4,3.4),.20,9.]]:      # 솥에서 지붕까지 오르는 김
		s.steam(k[0],k[1],k[2],k[3])

# ㄴ. 층층 다락: 창가는 두 단 내려가고 뒤는 다락으로 올라간다
func plan_b() -> void:
	roof()
	truss(6.1,[-1.2,1.45])
	var low := F-.36
	var hi := F+1.26
	deck(L,1.0,-1.9,0.,low)
	deck(1.0,R,-1.9,0.,F,.36,"L")
	deck(L,2.25,-4.75,-1.9,F,.36,"F")
	town.face("mu_floor",Vector3(2.25,F,-D),Vector3.RIGHT,Vector3.BACK,Vector2(.85,D-4.7),Vector2(0,0))
	deck(1.2,2.25,-D,-4.75,F)
	deck(L,1.2,-D,-5.0,hi,1.26,"FR")
	bar_x(L,1.2,hi-.18,-4.97,.18,.12)
	s.block("mu_tread",Vector3(-.4,low,-1.9),Vector3.RIGHT,Vector3.BACK,Vector3(1.2,.18,.28))
	steps(.35,1.15,-3.44,F,.18,7,.26)
	for x: float in [-2.6,-1.6,-.6]: post(x,-4.97,F,hi,.10)
	lattice(Vector3(L+.05,F,-4.95),Vector3(.25,F,-4.95),1.06)
	s.rail_(Vector3(L+.05,hi,-5.02),Vector3(.30,hi,-5.02))
	s.rail_(Vector3(1.17,hi,-5.02),Vector3(1.17,hi,-D+.1))
	s.rail_(Vector3(2.25,F,-1.9),Vector3(2.25,F,-4.68))
	s.rail_(Vector3(2.25,F,-1.9),Vector3(R-.05,F,-1.9))
	window(low,[["mu_teacher_gaze",.1],["mu_guest_gaze",.4],["",0.],["mu_student_dig",.2]],.76)
	s.board_(Vector3(-2.3,F,-2.75),0.,[[1,1,"mu_boy_noodle",.0],[1,-1,"mu_girl_laugh",.2]],1)
	s.board_(Vector3(-.75,F,-2.75),0.,[[-1,1,"mu_painter_broth",.1],[1,-1,"mu_driver_noodle",.5]],2)
	s.board_(Vector3(1.75,F,-2.75),0.,[[0,-1,"mu_driver_noodle",.3]],3,.62,false)
	s.board_(Vector3(-2.3,hi,-6.1),0.,[[-1,-1,"mu_wife_chat",.4],[1,-1,"mu_captain_broth",.6]],1)
	s.board_(Vector3(-.4,hi,-6.1),0.,[[1,-1,"mu_clerk_noodle",.7],[-1,-1,"mu_nurse_noodle",.6]],2)
	for k: Array in [[-2.3,5.3,-2.75,.8,true],[-.75,5.3,-2.75,.8,false],[1.75,5.3,-2.75,.7,false],[-2.3,6.2,-6.1,.6,false],[-.4,6.2,-6.1,.7,true],[-1.0,5.35,-.8,.8,false]]: lamp(k[0],k[1],k[2],k[3],k[4])

# ㄷ. 칸칸이 나뉜 옛 여관: 낮은 천장의 칸 사이로 복도가 꺾여 창까지 간다
func plan_c() -> void:
	roof()
	truss(6.25,[-.9,1.3])
	town.face("mu_floor",Vector3(L,F,-D),Vector3.RIGHT,Vector3.BACK,Vector2(5.35,D))
	town.face("mu_floor",Vector3(2.25,F,-D),Vector3.RIGHT,Vector3.BACK,Vector2(.85,2.7))
	town.face("mu_floor",Vector3(2.25,F,-1.9),Vector3.RIGHT,Vector3.BACK,Vector2(.85,1.9))
	# 왼쪽 칸 셋(무릎 높이로 올린 마루)과 뒤의 칸 하나, 그 위의 낮은 반자
	for i in 3:
		var z0 := -1.45-(i+1)*1.62
		var x1 := [-.95,-.95,-.95][i] as float
		deck(L,x1,z0,z0+1.62,F+.18,.18,"FRB")
		lattice(Vector3(L+.05,F+.18,z0+1.60),Vector3(x1,F+.18,z0+1.60),1.55)
		for z: float in [z0+.02,z0+1.60]: post(x1,z,F,5.75,.10)
		s.board_(Vector3(-2.1,F+.18,z0+.81),0.,[[[1,1,"mu_boy_noodle",.0],[-1,-1,"mu_girl_laugh",.2]],[[1,-1,"mu_painter_broth",.1],[1,1,"mu_driver_noodle",.5]],[[-1,-1,"mu_wife_chat",.4],[1,1,"mu_nurse_noodle",.6]]][i],i+1,1.1)
		bar_z(z0,z0+1.62,5.62,x1,.14,.10)
		lamp(-2.1,5.05,z0+.81,.7,i==0)
	lattice(Vector3(L+.05,F+.18,-6.31),Vector3(-.95,F+.18,-6.31),1.55)
	town.face("rm_ceil",Vector3(L,5.76,-6.31),Vector3.RIGHT,Vector3.BACK,Vector2(2.2,4.86))
	town.face("rm_ceil",Vector3(-.9,5.76,-6.31),Vector3.LEFT,Vector3.BACK,Vector2(2.2,4.86))
	# 오른쪽: 계단 앞을 막아 복도를 꺾는 칸
	lattice(Vector3(.35,F,-4.6),Vector3(2.2,F,-4.6),1.7)
	lattice(Vector3(.35,F,-3.0),Vector3(.35,F,-4.6),1.7)
	lattice(Vector3(.35,F,-1.55),Vector3(2.2,F,-1.55),1.7)
	for k: Array in [[.35,-4.6],[.35,-1.55],[2.2,-1.55],[.35,-3.0]]: post(k[0],k[1],F,5.75,.10)
	bar_x(.35,2.25,5.62,-4.6,.14,.10)
	bar_x(.35,2.25,5.62,-1.55,.14,.10)
	bar_z(-4.6,-1.55,5.62,.35,.14,.10)
	s.board_(Vector3(1.35,F,-2.35),0.,[[1,-1,"mu_driver_noodle",.3]],3)
	s.board_(Vector3(1.35,F,-3.75),0.,[[-1,1,"mu_captain_broth",.6]],1)
	s.board_(Vector3(.2,F,-6.45),0.,[[-1,-1,"mu_clerk_noodle",.7]],2)
	s.rail_(Vector3(2.25,F,-1.9),Vector3(2.25,F,-4.68))
	s.rail_(Vector3(2.25,F,-1.9),Vector3(R-.05,F,-1.9))
	window(F,[["mu_teacher_gaze",.1],["mu_guest_gaze",.4],["",0.],["mu_student_dig",.2]])
	for k: Array in [[1.35,5.05,-2.35,.7,false],[1.35,5.05,-3.75,.7,false],[.2,5.3,-6.45,.8,true],[-1.0,5.35,-.6,.7,false]]: lamp(k[0],k[1],k[2],k[3],k[4])

# 구조만 보는 그림: 결을 지우고 재료마다 한 가지 색으로
func clay(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child not in town.cast and child not in town.boards and child.material_override is ShaderMaterial and child.name.begins_with("rm_lamp")==false and child.mesh is ArrayMesh:
			var m := StandardMaterial3D.new()
			var tone := "c9c2b6"
			for k: Array in [["mu_floor","b08f68"],["mu_beam","5f4536"],["mu_frame","7a5638"],["mu_plaster","d9ceb8"],["rm_ceil","8d7358"],["mu_desk","c79a5e"],["rm_countertop","c79a5e"],["mu_tread","a5835a"],["mu_vinyl","a8433a"],["mu_dado","9a7a58"],["yt_","8f9aa2"]]:
				if String(child.name).begins_with(k[0]): tone = k[1]
			m.albedo_color = Color(tone)
			m.roughness = 1.
			if "mu_bay" not in String(child.name) and "metal" not in String(child.name): child.material_override = m
		clay(child)
