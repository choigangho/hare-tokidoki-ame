class_name HareBelow extends HareTrek
## 놀이방 숨은 통로 아래. 묻힌 집 거실 → 파낸 골목 → 물길 → 물에 잠긴 사장의 옛집 → 비탈을 도로 올라 → 신사 뒤 나무 밑동.
## 길은 하나뿐이고 좁다. 퍼즐은 둘이다. 물막이 판으로 물 빼기, 꺼진 방바닥에 미닫이문 걸치기. 켜기: Godot --path game res://story/below/Below.tscn (-- --from=4 는 다섯째 토막부터)
const LOW := -16.6
## 물 높이. 물막이 판을 하나 내릴 때마다 한 뼘 넘게 낮아지고, 빠지는 구멍까지 열면 발목에 온다.
const WET := -15.45
const SINK := .36
const DRY := -16.45
## 물이 들어오는 두 자리(벽 아래 가운데)와 빠지는 자리
const SPOUTS := [Vector3(11.2,LOW+1.75,-47.8),Vector3(6.,LOW+1.75,-46.6)]
const PLUG := Vector3(10.4,LOW,-53.98)
const LANE := -10.16
const TOP := -7.36
const HALF := .27
## 신사의 자리. 반대로 돌려 놓아 뿌리 틈이 이쪽을 본다.
const YARD := Vector3(-6.4,TOP,-8.8)
var patience := 150.
var burrow: HareBurrow
var drain := PackedVector3Array()
var ball: MeshInstance3D
var seeker: HareSeeker
var falls := 0
var pool: MeshInstance3D
var boards: Array[HareRough] = []
var shut := [false,false]
var streams: Array[MeshInstance3D] = []
var duck: HareRough
var level_now := WET
var level_goal := WET
var panel: HareRough
var carried := false
var bridged := false
var drained := false
var door: HareRough
var chest: HareRough
var pushes := 0
var shrine: HareShrine

func build() -> void:
	air.background_color = Color.BLACK
	air.fog_light_color = Color(.035,.032,.03)
	air.fog_density = .03
	air.ambient_light_color = Color(.55,.58,.66)
	air.ambient_light_energy = .17
	burrow = HareBurrow.new(form)
	first_house()
	alley()
	water_way()
	sunken_house()
	way_up()
	old_house()
	last_climb()
	burrow.build()
	shrine = HareShrine.new()
	shrine.back = true
	shrine.fill = 0.
	shrine.transform = Transform3D(Basis(Vector3.UP,PI),YARD)
	add_child(shrine)

func room_of(low: Vector2,high: Vector2,y: float,tall: float,look: Array,rough := 0.) -> void:
	burrow.dig(low,high,HareBurrow.flat(y),tall,look,rough)

# --- 1. 통로 끝과 묻힌 집 ---

func first_house() -> void:
	var fall := func(_x: float,z: float) -> float: return maxf(0.,z)*.14
	burrow.dig(Vector2(-.4,3.2),Vector2(.4,6.4),fall,.86,["vinyl","vinyl","vinyl"])
	burrow.dig(Vector2(-.4,0),Vector2(.4,3.2),fall,.86,["concrete","concrete","concrete"])
	room_of(Vector2(-.4,-.4),Vector2(.4,0),0.,.86,["concrete","concrete","concrete"])
	room_of(Vector2(-2.8,-4.4),Vector2(2.,-.4),0.,2.4,["mat","wall","dark"])
	room_of(Vector2(.8,-4.8),Vector2(1.6,-4.4),0.,1.85,["wood","dark","dark"])
	# 장롱, 낮은 상, 텔레비전, 뒤집힌 방석
	form.box("dark",Vector3(-2.75,0,-3.4),Vector3(-2.2,1.8,-1.8))
	form.slab("wood",Transform3D(Basis(Vector3.FORWARD,.5),Vector3(-1.2,.32,-3.2)),Vector3(1.,.05,.7))
	form.box("wood",Vector3(-1.9,0,-4.35),Vector3(-1.2,.5,-3.95))
	form.box("black",Vector3(-1.85,.5,-4.3),Vector3(-1.25,.98,-4.))
	form.slab("cloth",Transform3D(Basis(Vector3.UP,.4),Vector3(.3,.04,-2.9)),Vector3(.5,.07,.5))
	# 벽에서 터져 들어온 흙
	for i in range(5):
		form.slab("soil",Transform3D(Basis.from_euler(Vector3(.5,i*.9,.4)),Vector3(1.75,.1+.12*(i%3),-2.9+i*.42)),Vector3(.6,.4,.5))
	# 작은 신발 자국이 문까지 가는 사이 큰 장화 자국으로 바뀐다.
	for i in range(11):
		var u := i/10.
		var small := i<6
		var at := Vector3(lerpf(0.,1.2,smoothstep(0.,1.,u)),.004,lerpf(-.6,-4.5,u))+Vector3(.07 if i%2 else -.07,0,0)*(1. if small else 1.6)
		form.slab("soil",Transform3D(Basis(Vector3.UP,-.3),at),Vector3(.055,.006,.14) if small else Vector3(.11,.007,.29),false)

# --- 2. 파낸 골목 ---

func alley() -> void:
	var look := ["soil","clay","soil"]
	room_of(Vector2(.4,-13.2),Vector2(1.6,-4.8),0.,2.3,look,.5)
	room_of(Vector2(1.6,-13.2),Vector2(9.6,-12.),0.,2.3,look,.5)
	room_of(Vector2(8.4,-17.6),Vector2(9.6,-13.2),0.,2.3,look,.5)
	room_of(Vector2(-1.2,-9.2),Vector2(.4,-8.),0.,1.9,look,.35)
	room_of(Vector2(5.2,-12.),Vector2(6.4,-10.4),0.,1.9,look,.35)
	room_of(Vector2(3.2,-12.),Vector2(4.,-11.6),0.,2.,["concrete","clay","soil"])
	burrow.pass_through(Vector2(8.4,-18.),Vector2(9.6,-17.6))
	# 흙에서 비어져 나온 옛 동네: 담, 처마, 우체통, 전봇대, 문패 없는 대문
	form.box("stone",Vector3(1.56,0,-7.6),Vector3(1.85,1.3,-5.2))
	form.slab("tile",Transform3D(Basis(Vector3.FORWARD,-.45),Vector3(.55,2.15,-6.6)),Vector3(1.,.1,2.2))
	form.box("red",Vector3(1.5,0,-10.9),Vector3(1.85,1.15,-10.5))
	form.box("black",Vector3(1.48,.82,-10.82),Vector3(1.51,.87,-10.58),false)
	form.root("concrete",PackedVector3Array([Vector3(.52,-.2,-12.9),Vector3(.55,2.6,-12.95)]),PackedFloat32Array([.17,.15]))
	form.box("wood",Vector3(6.9,0,-12.1),Vector3(8.1,1.9,-11.95))
	form.box("dark",Vector3(6.8,1.9,-12.2),Vector3(8.2,2.05,-11.9))
	form.slab("tile",Transform3D(Basis(Vector3.RIGHT,-.4),Vector3(2.6,2.2,-13.1)),Vector3(2.4,.1,.9))
	form.box("iron",Vector3(9.5,0,-15.4),Vector3(9.56,2.3,-15.34))
	form.box("iron",Vector3(9.5,0,-15.),Vector3(9.56,2.3,-14.94))
	for i in range(7):
		form.box("iron",Vector3(9.5,.3+i*.3,-15.4),Vector3(9.54,.33+i*.3,-14.94))
	# 땅속에서도 불이 들어온 자판기
	form.box("red",Vector3(3.24,0,-12.05),Vector3(3.96,1.75,-11.62))
	var glow := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(.58,.6,.02)
	glow.mesh = pane
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(.85,.9,.8)
	glow.material_override = lit
	glow.position = Vector3(3.6,1.25,-12.06)
	add_child(glow)
	HareStoryBank.loop(self,"bed_vend",Vector3(3.6,.7,-12.1),0.,1.6)
	# 위층 연회장 음악이 통로를 타고 내려온다. 안으로 들어갈수록 멀어진다.
	HareStoryBank.loop(self,"bed_feast",Vector3(0,1.5,6.),-4.,3.)
	for i in range(8):
		form.box(["white","yellow","black"][i%3],Vector3(3.37+(i%4)*.13,1.02+floorf(i/4.)*.27,-12.1),Vector3(3.44+(i%4)*.13,1.19+floorf(i/4.)*.27,-12.065),false)
	lamp(Vector3(3.6,1.3,-12.5),3.,.9,Color(.8,.9,.8))
	lamp(Vector3(1.,2.,-5.6),3.4,.5)
	lamp(Vector3(9.,2.,-16.2),4.,.7)

# --- 3. 물길 ---

func water_way() -> void:
	var a := Vector3(9.,0,-17.6)
	var knots := PackedVector3Array([Vector3(9,.4,-17.4),Vector3(9,-1.05,-20.2),Vector3(9.8,-2.4,-22.8),Vector3(11.2,-3.9,-25.4),Vector3(11.,-5.4,-28.2),Vector3(9.2,-6.9,-30.8),
			Vector3(7.6,-8.4,-33.4),Vector3(7.6,-9.9,-36.2),Vector3(8.8,-11.4,-38.8),Vector3(9.2,-12.9,-41.4),Vector3(8.8,-14.1,-43.8),Vector3(8.8,-14.9,-45.6),Vector3(8.8,-15.5,-47.)])
	for i in range(1,knots.size()-2):
		for k in range(10):
			drain.append(knots[i].cubic_interpolate(knots[i+1],knots[i-1],knots[i+2],k/10.))
	drain.append(knots[-2])
	# 골목 바닥이 물받이로 모인다.
	var m := drain[0]
	form.quad("moss",a+Vector3(-.6,0,0),m+Vector3(-HALF,0,0),m+Vector3(HALF,0,0),a+Vector3(.6,0,0))
	form.quad("concrete",a+Vector3(-.6,2.4,0),m+Vector3(-HALF,1.5,0),m+Vector3(-HALF,0,0),a+Vector3(-.6,0,0))
	form.quad("concrete",m+Vector3(HALF,1.5,0),a+Vector3(.6,2.4,0),a+Vector3(.6,0,0),m+Vector3(HALF,0,0))
	form.quad("soil",a+Vector3(.6,2.4,0),m+Vector3(HALF,1.5,0),m+Vector3(-HALF,1.5,0),a+Vector3(-.6,2.4,0))
	var before := PackedVector3Array()
	var gone := 0.
	for i in range(drain.size()):
		var ahead := drain[mini(i+1,drain.size()-1)]-drain[maxi(i-1,0)]
		var side := Vector3(-ahead.z,0,ahead.x).normalized()
		var row := PackedVector3Array()
		for q: Vector2 in [Vector2(-1,1.5),Vector2(-1,.16),Vector2(-.62,0),Vector2(.62,0),Vector2(1,.16),Vector2(1,1.5)]:
			row.append(drain[i]+side*q.x*HALF+Vector3.UP*q.y)
		if not before.is_empty():
			for k in range(5):
				form.quad("moss" if k in [1,2,3] else "concrete",before[k],row[k],row[k+1],before[k+1])
			form.quad("concrete",before[0],before[5],row[5],row[0])
			var drop := Vector3.UP*.8
			if lidded(i):
				form.quad("concrete",before[0]-drop,before[5]-drop,row[5]-drop,row[0]-drop)
				if not lidded(i-1):
					form.quad("concrete",before[0],before[5],before[5]-drop,before[0]-drop)
			elif lidded(i-1):
				form.quad("concrete",before[5],before[0],before[0]-drop,before[5]-drop)
			# 토막을 이은 자리. 빠르기를 눈으로 느끼게 한다.
			gone += drain[i].distance_to(drain[i-1])
			if gone>.75:
				gone = 0.
				var on := ahead.normalized()*.03
				for k in range(5):
					var lift := (drain[i]+Vector3.UP*.7-(row[k]+row[k+1])*.5).normalized()*.004
					form.quad("black",row[k]+lift,row[k]+on+lift,row[k+1]+on+lift,row[k+1]+lift,false)
		before = row
	for i in [8,34,62,88]:
		lamp(drain[i]+Vector3.UP*1.3,3.2,.55,Color(.6,.75,.7))

func lidded(i: int) -> bool:
	return i>18 and i<32 or i>48 and i<58 or i>74 and i<84

# --- 4. 물에 잠긴 집 ---

func sunken_house() -> void:
	room_of(Vector2(6.,-49.6),Vector2(11.2,-45.6),LOW,2.9,["mat","wall","dark"])
	room_of(Vector2(8.,-50.),Vector2(8.8,-49.6),LOW,2.,["wood","dark","dark"])
	room_of(Vector2(6.,-54.),Vector2(11.2,-50.),LOW,2.9,["wood","wall","dark"])
	room_of(Vector2(5.6,-52.4),Vector2(6.,-51.6),LOW,2.2,["wood","dark","dark"])
	burrow.pass_through(Vector2(8.4,-45.6),Vector2(9.2,-45.2))
	var z := -45.6
	form.box("wall",Vector3(8.4,LOW,z),Vector3(9.2,-14.9,z+.3))
	form.box("wall",Vector3(8.4,-14.9,z),Vector3(8.8-HALF,LOW+2.9,z+.3))
	form.box("wall",Vector3(8.8+HALF,-14.9,z),Vector3(9.2,LOW+2.9,z+.3))
	form.box("wall",Vector3(8.4,-14.9+1.18,z),Vector3(9.2,LOW+2.95,z+.3))
	# 물 위로 나온 것들
	form.box("dark",Vector3(6.05,LOW,-48.6),Vector3(6.6,LOW+1.75,-47.))
	form.box("wood",Vector3(10.6,LOW,-49.5),Vector3(11.15,LOW+.62,-48.6))
	form.box("iron",Vector3(6.6,LOW,-53.95),Vector3(9.4,LOW+.95,-53.35))
	form.box("white",Vector3(9.6,LOW,-53.95),Vector3(10.2,LOW+1.7,-53.35))
	form.box("wood",Vector3(7.,LOW+1.7,-53.95),Vector3(9.,LOW+2.3,-53.6))
	lamp(Vector3(8.8,-14.3,-46.8),6.5,.7,Color(.6,.8,.78))
	lamp(Vector3(9.8,-14.4,-51.6),6.,.75,Color(.6,.8,.78))
	# 물이 빠져야 드러나는 것: 액자(젊은 남자와 여자아이, 할머니)와 키를 잰 기둥
	form.box("dark",Vector3(11.13,LOW+.68,-49.45),Vector3(11.18,LOW+1.2,-48.65),false)
	form.box("white",Vector3(11.12,LOW+.72,-49.41),Vector3(11.135,LOW+1.16,-48.69),false)
	for one: Array in [[-49.2,.36,.1],[-48.98,.24,.075],[-48.81,.3,.09]]:
		form.box("black",Vector3(11.105,LOW+.72,one[0]-one[2]*.7),Vector3(11.125,LOW+.62+one[1],one[0]+one[2]*.7),false)
		form.box("wood",Vector3(11.103,LOW+.62+one[1],one[0]-.04),Vector3(11.125,LOW+.72+one[1],one[0]+.04),false)
	form.box("wood",Vector3(7.88,LOW,-49.66),Vector3(8.02,LOW+2.9,-49.52))
	for i in range(7):
		form.box("black",Vector3(7.9,LOW+.5+i*.075,-49.525),Vector3(7.99,LOW+.508+i*.075,-49.505),false)
	# 물막이 판이 오르내리는 틀과 구멍
	for i in range(2):
		var at: Vector3 = SPOUTS[i]
		var into := -1. if i==0 else 1.
		form.box("black",at+Vector3(minf(0.,into*.02),0,-.3),at+Vector3(maxf(0.,into*.02),.4,.3),false)
		for side: float in [-.36,.36]:
			form.box("dark",Vector3(minf(at.x,at.x+into*.1),at.y-.1,at.z+side-.05),Vector3(maxf(at.x,at.x+into*.1),LOW+2.9,at.z+side+.05))
	form.box("black",PLUG+Vector3(-.28,.02,0),PLUG+Vector3(.28,.45,.02),false)
	for side: float in [-.34,.34]:
		form.box("dark",PLUG+Vector3(side-.05,0,0),PLUG+Vector3(side+.05,1.6,.1))
	# 오르는 계단과 위층 방. 방 가운데 바닥이 아래로 꺼졌다.
	burrow.dig(Vector2(1.6,-52.4),Vector2(5.6,-51.2),func(x: float,_z: float) -> float: return LOW+.28*clampf(floorf((5.6-x)/.4+.001)+1.,0.,10.),2.9,["wood","wall","dark"],0.,true)
	room_of(Vector2(-2.8,-54.),Vector2(1.6,-50.),-13.8,2.3,["mat","wall","dark"])
	burrow.dig(Vector2(-1.6,-54.),Vector2(0.,-50.),HareBurrow.flat(-16.2),4.7,["soil","wall","dark"])
	room_of(Vector2(-3.2,-52.4),Vector2(-2.8,-51.6),-13.52,1.75,["wood","wood","wood"])
	# 차려진 채로 남은 밥상
	form.box("wood",Vector3(.35,-13.52,-53.7),Vector3(1.35,-13.47,-52.9))
	for q: Vector2 in [Vector2(.4,-53.65),Vector2(1.25,-53.65),Vector2(.4,-53.),Vector2(1.25,-53.)]:
		form.box("wood",Vector3(q.x,-13.8,q.y),Vector3(q.x+.05,-13.52,q.y+.05))
	for q: Vector2 in [Vector2(.55,-53.5),Vector2(1.1,-53.5),Vector2(.85,-53.1)]:
		form.box("white",Vector3(q.x-.06,-13.47,q.y-.06),Vector3(q.x+.06,-13.4,q.y+.06),false)
		form.box("dark",Vector3(q.x+.09,-13.47,q.y-.1),Vector3(q.x+.1,-13.462,q.y+.1),false)
	form.box("cloth",Vector3(.6,-13.8,-52.7),Vector3(1.05,-13.74,-52.3))
	# 꺼진 데로 부러져 내린 마루
	for i in range(6):
		form.slab("wood",Transform3D(Basis.from_euler(Vector3(.3*sin(i*2.),i*.8,.6)),Vector3(-.9+.1*i,-16.05,-53.5+i*.6)),Vector3(1.1,.05,.16),false)
	form.box("dark",Vector3(-2.75,-13.8,-53.9),Vector3(-2.2,-12.2,-53.1))
	lamp(Vector3(-1.,-12.,-51.8),4.5,.5)

# --- 5. 비탈을 도로 오르는 길 ---

func way_up() -> void:
	var look := ["stone","clay","soil"]
	room_of(Vector2(-6.4,-52.4),Vector2(-3.2,-51.2),-13.52,2.3,look,.45)
	burrow.dig(Vector2(-6.4,-51.2),Vector2(-5.2,-45.2),func(_x: float,z: float) -> float:
		var n := floorf((z+51.2)/.4+.001)+1.
		n = maxf(n,0.)
		return -13.52+.28*(n if n<=6. else (6. if n<=9. else minf(n-3.,12.))),3.,look,.4,true)
	room_of(Vector2(-6.4,-45.2),Vector2(-5.2,-41.2),LANE,2.3,look,.45)
	room_of(Vector2(-6.4,-42.),Vector2(-5.2,-41.2),LANE,2.3,look)
	room_of(Vector2(-6.,-41.2),Vector2(-5.6,-40.),LANE,2.1,["soil","stone","soil"])
	# 틈으로 몸이 저절로 모이게 비스듬한 돌 두 장
	for x: float in [-6.4,-5.2]:
		var near := Vector3(-5.8+signf(x+5.8)*.2,LANE,-41.2)
		var far := Vector3(x,LANE,-41.9)
		if x<-5.8:
			form.quad("stone",near+Vector3.UP*2.3,far+Vector3.UP*2.3,far,near)
		else:
			form.quad("stone",far+Vector3.UP*2.3,near+Vector3.UP*2.3,near,far)
	form.box("stone",Vector3(-5.35,LANE-3.,-50.8),Vector3(-5.1,LANE+.6,-46.))
	form.slab("tile",Transform3D(Basis(Vector3.FORWARD,.45),Vector3(-6.3,LANE+2.1,-43.6)),Vector3(1.,.1,2.4))
	form.box("wood",Vector3(-6.5,LANE,-44.6),Vector3(-6.3,LANE+1.6,-43.7))
	lamp(Vector3(-5.8,LANE+1.9,-44.4),4.2,.6)
	lamp(Vector3(-5.8,-11.6,-49.6),4.,.5)

# --- 6. 사장의 옛집 ---

func old_house() -> void:
	var look := ["mat","wall","dark"]
	room_of(Vector2(-8.4,-40.),Vector2(-3.6,-36.4),LANE,2.4,look)
	room_of(Vector2(-5.2,-36.4),Vector2(-4.4,-36.),LANE,1.85,["wood","dark","dark"])
	room_of(Vector2(-8.4,-36.),Vector2(-3.6,-32.),LANE,2.4,["wood","wall","dark"])
	room_of(Vector2(-6.8,-32.),Vector2(-6.,-31.6),LANE,1.85,["wood","dark","dark"])
	form.box("wood",Vector3(-7.,LANE+.28,-38.9),Vector3(-5.9,LANE+.33,-38.1))
	for x: float in [-6.95,-5.99]:
		form.box("wood",Vector3(x,LANE,-38.85),Vector3(x+.05,LANE+.28,-38.15))
	form.box("cloth",Vector3(-6.7,LANE,-37.8),Vector3(-6.2,LANE+.08,-37.3))
	form.box("dark",Vector3(-4.2,LANE,-39.9),Vector3(-3.65,LANE+1.6,-38.6))
	form.box("iron",Vector3(-8.35,LANE,-35.9),Vector3(-7.8,LANE+.85,-33.6))
	form.box("white",Vector3(-4.2,LANE,-35.4),Vector3(-3.65,LANE+1.5,-34.8))
	lamp(Vector3(-6.,LANE+2.,-38.2),4.6,.6)
	lamp(Vector3(-6.,LANE+2.,-34.),4.4,.45)

# --- 7. 신사 뒤로 ---

func last_climb() -> void:
	burrow.dig(Vector2(-7.2,-31.6),Vector2(-6.,-24.),func(_x: float,z: float) -> float:
		return LANE+.28*clampf(floorf((z+31.6)/.4+.001)-3.,0.,10.),3.,["stone","clay","soil"],.4,true)
	room_of(Vector2(-6.8,-24.),Vector2(-6.,-18.4),TOP,.88,["soil","soil","bark"],.16)
	burrow.pass_through(Vector2(-6.8,-18.4),Vector2(-6.,-18.))
	for i in range(9):
		var z := -23.6+i*.6
		form.root("bark",PackedVector3Array([Vector3(-6.95,TOP+.2+.07*(i%3),z),Vector3(-6.4,TOP+.86,z+.12),Vector3(-5.85,TOP+.3,z+.05)]),PackedFloat32Array([.05,.04,.045]),false)
	lamp(Vector3(-6.4,TOP+1.6,-25.4),4.,.5)

func prepare() -> void:
	ball = MeshInstance3D.new()
	var round_one := SphereMesh.new()
	round_one.radius = .035
	round_one.height = .07
	round_one.radial_segments = 8
	round_one.rings = 5
	ball.mesh = round_one
	ball.material_override = HareRough.coat(HareRough.LOOKS.red)
	ball.position = Vector3(.45,.036,-1.8)
	add_child(ball)
	seeker = HareSeeker.new()
	seeker.body = body
	seeker.way = PackedVector3Array([Vector3(1.,0,-5.7),Vector3(1.,0,-12.6),Vector3(9.,0,-12.6),Vector3(9.,0,-16.)])
	add_child(seeker)
	seeker.caught.connect(found_out)
	seeker.turned = func(way: float) -> void:
		say("여기도 없네. …못 찾겠다." if way>0. else "어디 있니?",0.,"경찰")
	pool = water(Vector3(6.,LOW,-54.),Vector3(11.2,WET,-45.6))
	sluices()
	add_child(HareBodyHold.ladder(Vector3(-.06,-16.2,-50.8),Vector3.LEFT,2.4,Vector3(.7,-13.8,-50.8)))
	panel = piece(Vector3(1.53,-13.8,-50.9),func(into: HareRough) -> void:
		into.box("paper",Vector3(-.95,-.012,-.36),Vector3(.95,.008,.36))
		for z: float in [-.38,0.,.38]:
			into.box("dark",Vector3(-.98,-.025,z-.025),Vector3(.98,.022,z+.025))
		for x: float in [-.96,-.32,.32,.96]:
			into.box("dark",Vector3(x-.025,-.025,-.4),Vector3(x+.025,.022,.4)))
	lean_panel()
	door = piece(Vector3(5.97,LOW,-52.4),func(into: HareRough) -> void:
		into.box("wood",Vector3(-.05,0,0),Vector3(0,2.2,.8))
		into.box("iron",Vector3(0,.92,.66),Vector3(.05,.98,.74)))
	chest = piece(Vector3(-6.4,LANE,-32.32),func(into: HareRough) -> void:
		into.box("dark",Vector3(-.55,0,-.27),Vector3(.55,1.95,.27))
		for y: float in [.35,.7,1.05]:
			into.box("iron",Vector3(-.12,y,-.29),Vector3(.12,y+.03,-.27),false))
	var out := seat(HareShrine.NEST)
	stages = [
		{"name":"tube","goal":"통로 끝까지 기어간다","at":Vector3(0,.86,5.5),"yaw":0.},
		{"name":"house","goal":"아이가 지나간 자리를 따라간다","at":Vector3(0,.03,-1.),"yaw":0.},
		{"name":"hide","goal":"들키지 않고 골목을 지나간다","at":Vector3(1.2,.03,-3.8),"yaw":0.,"ready":hide_again},
		{"name":"drain","goal":"물길로 내려간다","at":Vector3(9.,.05,-16.6),"yaw":0.,"beacon":Vector3(9.,.4,-18.),"ready":func() -> void: seeker.stop()},
		{"name":"flood","goal":"물 찬 집에서 나갈 데를 찾는다","at":Vector3(8.8,LOW+.05,-47.4),"yaw":0.,"beacon":Vector3(6.1,LOW+1.2,-52.)},
		{"name":"up","goal":"계단을 올라 창으로 나간다","at":Vector3(6.5,LOW+.05,-52.),"yaw":PI/2.,"ready":dry_out},
		{"name":"lane","goal":"위로 올라간다","at":Vector3(-4.2,-13.47,-51.8),"yaw":PI/2.,"ready":func() -> void:
			carried = true
			lay_panel()},
		{"name":"old","goal":"집을 지나 위로 간다","at":Vector3(-5.8,LANE+.05,-39.2),"yaw":PI},
		{"name":"roots","goal":"불빛 쪽으로 기어간다","at":Vector3(-6.6,LANE+.05,-31.),"yaw":PI,"ready":clear_chest},
		{"name":"peep","goal":"틈으로 내다본다","at":out+Vector3(0,.05,0),"yaw":PI,"beacon":seat(HareShrine.PEEP)},
	]
	things_to_touch()
	zone(Vector3(-2.8,-.2,-4.4),Vector3(2.,2.,-.75),func() -> void:
		reach("house")
		body.stand_as_fits(HareBody.Pose.STAND))
	zone(Vector3(.4,-.2,-6.),Vector3(1.6,2.,-4.7),func() -> void:
		reach("hide")
		seeker.start()
		say("…아흔여덟, 아흔아홉, 백. 이제 찾는다.",0.,"경찰"))
	zone(Vector3(8.4,-.5,-18.),Vector3(9.6,2.,-16.2),func() -> void: reach("drain"))
	zone(Vector3(6.,LOW-.2,-49.6),Vector3(11.2,LOW+1.8,-45.7),func() -> void:
		reach("flood")
		seeker.stop()
		think("물이 허리까지 찼네."))
	zone(Vector3(-6.4,-14.,-52.4),Vector3(-3.2,-11.,-51.),func() -> void:
		reach("lane")
		think("집 위에 또 집이 있어."))
	zone(Vector3(-8.4,LANE-.2,-40.),Vector3(-3.6,LANE+2.,-36.4),func() -> void: reach("old"))
	zone(Vector3(-7.2,LANE-.2,-31.6),Vector3(-6.,LANE+3.,-29.),func() -> void: reach("roots"))
	zone(Vector3(-6.8,TOP-.2,-24.),Vector3(-6.,TOP+1.,-22.),func() -> void: say("하나, 둘.",0.,"멀리서"))
	zone(out+Vector3(-.8,-.2,-.6),out+Vector3(.8,2.,.6),func() -> void:
		reach("peep")
		body.stand_as_fits(HareBody.Pose.STAND))

func seat(p: Vector3) -> Vector3:
	return Vector3(YARD.x-p.x,YARD.y+p.y,YARD.z-p.z)

func things_to_touch() -> void:
	var got: Array[Dictionary] = []
	got.append(thing(ball.position,"공 줍기",func() -> void:
		got[0].done = true
		ball.visible = false
		clip("bag_pick.ogg",.4,1.6)
		say("볼풀에 있던 공이다. …이리로 왔구나."),1.5))
	look_at_it(Vector3(-1.55,.75,-3.98),"텔레비전 보기","먼지에 손자국이 나 있다. 작다.",Callable(),1.5)
	look_at_it(Vector3(3.6,1.1,-12.1),"자판기 보기","땅속인데 불이 들어와 있다. 따뜻한 커피만 다 나갔네.",func() -> void: chirp([[660,.07],[880,.07]],-22.),1.3)
	look_at_it(Vector3(1.4,1.,-10.7),"우체통 보기","마지막으로 걷어 간 게 팔월이다.",Callable(),1.1)
	thing(Vector3(6.05,LOW+1.2,-52.),"문 밀기",push_door,1.5,func() -> bool: return stage==4)
	for i in range(2):
		var at: Vector3 = SPOUTS[i]
		var one: Array[Dictionary] = []
		one.append(thing(at+Vector3(-.1 if i==0 else .1,.1,0),"물막이 판 내리기",func() -> void: slide_board(i,one[0]),1.5,func() -> bool: return stage==4 and not drained))
	thing(PLUG+Vector3(0,1.1,.1),"물막이 판 들어 올리기",lift_plug,1.5,func() -> bool: return stage==4 and not drained)
	look_at_it(Vector3(11.1,LOW+.95,-49.),"사진 보기","사장님이다. 젊을 때네. 옆은 따님하고… 할머니인가.",Callable(),1.6)
	things[-1].when = func() -> bool: return level_now<LOW+.75
	look_at_it(Vector3(7.95,LOW+.75,-49.5),"기둥 보기","키를 잰 자국이다. 아홉 살에서 끝났다.",Callable(),1.4)
	things[-1].when = func() -> bool: return level_now<LOW+.75
	look_at_it(Vector3(.85,-13.4,-53.3),"밥상 보기","젓가락까지 놓여 있다. 아무도 몰랐던 거야.",Callable(),1.7)
	thing(Vector3(1.45,-12.9,-50.9),"미닫이문 떼기",take_panel,1.5,func() -> bool: return not carried and not bridged)
	thing(Vector3(-.5,-13.7,-52.),"문짝 걸치기",lay_panel_now,1.8,func() -> bool: return carried and not bridged)
	thing(Vector3(-6.4,LANE+1.1,-32.6),"장롱 밀기",push_chest,1.6,func() -> bool: return pushes<3)
	thing(seat(HareShrine.PEEP),"틈에 눈 대기",peep,1.5,func() -> bool: return stage==9)

# --- 숨바꼭질 ---

func hide_again() -> void:
	seeker.start()

func found_out() -> void:
	falls += 1
	seeker.dim = maxf(.45,1.-falls*.2)
	say("거기 있었네.",2.,"경찰")
	body.busy = 3.
	body.sense.hit(Vector3(0,-.2,.3),Vector3(.2,0,0),.4)
	await veil(1.,.9)
	if over:
		return
	if stage==2:
		for one in zones:
			if (one.space as AABB).has_point(Vector3(1.,.2,-5.3)):
				one.done = true
		jump(2)
		think("벽이 파인 데로 비켜 서 있으면 지나가겠지.")
	await veil(0.,.6)

# --- 물 빼기 ---

func sluices() -> void:
	for i in range(2):
		var at: Vector3 = SPOUTS[i]
		var into := -1. if i==0 else 1.
		boards.append(piece(at+Vector3(into*.05,.46,0),func(one: HareRough) -> void:
			one.box("wood",Vector3(-.025,0,-.31),Vector3(.025,.46,.31))
			one.box("iron",Vector3(minf(0.,into*.08),.03,-.12),Vector3(maxf(0.,into*.08),.07,.12))))
		var stream := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(.1,1.,.5)
		stream.mesh = sheet
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(.34,.42,.42,.6)
		skin.albedo_texture = HareRough.print_of("board",.5)
		skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stream.material_override = skin
		stream.position = at+Vector3(into*.14,0,0)
		add_child(stream)
		streams.append(stream)
	boards.append(piece(PLUG+Vector3(0,.02,.05),func(one: HareRough) -> void:
		one.box("wood",Vector3(-.29,0,-.025),Vector3(.29,1.15,.025))
		one.box("iron",Vector3(-.12,1.02,.02),Vector3(.12,1.06,.1))))
	duck = piece(PLUG+Vector3(0,.2,.2),func(into: HareRough) -> void:
		into.box("yellow",Vector3(-.06,-.03,-.08),Vector3(.06,.05,.08),false)
		into.box("yellow",Vector3(-.04,.05,.01),Vector3(.04,.13,.09),false)
		into.box("red",Vector3(-.025,.07,.09),Vector3(.025,.09,.13),false)
		for s: float in [-1.,1.]:
			into.box("black",Vector3(s*.042-.004,.095,.055),Vector3(s*.042+.004,.11,.07),false))
	duck.visible = false

func measure() -> float:
	return DRY if drained else WET-SINK*(int(shut[0])+int(shut[1]))

func slide_board(i: int,one: Dictionary) -> void:
	var board := boards[i]
	var from := board.position.y
	var to: float = SPOUTS[i].y-.02 if not shut[i] else SPOUTS[i].y+.46
	var into := -1. if i==0 else 1.
	body.sound.play_made("board",.6,.6)
	work(1.4,func(t: float) -> void:
		board.position.y = lerpf(from,to,smoothstep(.15,.9,t))
		var grip := board.position+Vector3(into*.1,.05,0)
		body.figure.grasp = [grip-Vector3(0,0,.12*into),grip+Vector3(0,0,.12*into)],func() -> void:
		shut[i] = not shut[i]
		streams[i].visible = not shut[i]
		one.text = "물막이 판 올리기" if shut[i] else "물막이 판 내리기"
		level_goal = measure()
		body.sound.splash(.6)
		if shut[0] and shut[1]:
			say("이제 들어오는 물은 없다. 빠질 데가 있을 텐데.")
			goal = "물이 빠질 데를 찾는다"
			beacon = PLUG+Vector3(0,1.3,.2)
		elif shut[i]:
			say("물이 조금 줄었다."))

func lift_plug() -> void:
	var board := boards[2]
	var from := board.position.y
	var free: bool = shut[0] and shut[1]
	body.sound.play_made("board",.6,.5)
	work(1.8 if free else 1.2,func(t: float) -> void:
		board.position.y = from+(.62*smoothstep(.2,.95,t) if free else .012*absf(sin(t*15.)))
		var grip := board.position+Vector3(0,1.04,.1)
		body.figure.grasp = [grip-Vector3(.1,0,0),grip+Vector3(.1,0,0)],func() -> void:
		if not free:
			say("꿈쩍도 안 한다. 들어오는 물부터 막아야겠어.")
			goal = "들어오는 물을 막는다"
			beacon = Vector3.INF
			return
		duck.visible = true
		duck.position = PLUG+Vector3(0,level_now-LOW,.3)
		chirp([[1900,.05],[1500,.09]],-12.)
		say("…오리가 막고 있었네.")
		drained = true
		level_goal = measure()
		goal = "문을 다시 민다"
		beacon = Vector3(6.1,LOW+1.2,-52.)
		body.sound.splash(1.),.2)

func push_door() -> void:
	var grip := Vector3(6.02,LOW+1.15,-52.)
	if level_now<LOW+.3:
		body.sound.play_made("board",.5,.7)
		work(1.,func(t: float) -> void:
			body.figure.grasp = [grip+Vector3(0,.1,.16),grip+Vector3(0,.05,-.16)]
			door.rotation.y = -1.45*smoothstep(.2,1.,t),func() -> void: reach("up"))
		return
	clip("wood_close.ogg",.6,.7)
	work(1.4,func(t: float) -> void:
		body.figure.grasp = [grip+Vector3(0,.1,.16),grip+Vector3(0,.05,-.16)]
		door.position.x = 5.97-.012*sin(t*18.),func() -> void:
		say("안 밀린다. 물이 누르고 있어.")
		if not (shut[0] and shut[1]):
			goal = "들어오는 물을 막는다"
			beacon = Vector3.INF)

func level(y: float) -> void:
	level_now = y
	pool.position.y = y
	var space: AABB = pool.get_meta("pool")
	space.size.y = y-space.position.y
	pool.set_meta("pool",space)
	for one in streams:
		var top: float = SPOUTS[0].y+.3
		one.scale.y = top-y
		one.position.y = (top+y)*.5

func dry_out() -> void:
	drained = true
	level_goal = DRY
	level(DRY)
	for one in streams:
		one.visible = false
	door.rotation.y = -1.45

# --- 꺼진 방바닥 ---

func lean_panel() -> void:
	panel.transform = Transform3D(Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)*Basis(Vector3.BACK,.0),Vector3(1.5,-12.83,-50.9))

func take_panel() -> void:
	body.sound.play_made("board",.5,1.1)
	work(.9,func(_t: float) -> void:
		body.figure.grasp = [panel.position+Vector3(-.05,0,.25),panel.position+Vector3(-.05,0,-.25)],func() -> void:
		carried = true
		for hull: CollisionShape3D in panel.find_children("*","CollisionShape3D",true,false):
			hull.set_deferred("disabled",true)
		say("이거면 건너가겠는데."))

func lay_panel_now() -> void:
	var from := panel.global_transform
	var z := clampf(body.global_position.z,-52.6,-51.4)
	var to := Transform3D(Basis.IDENTITY,Vector3(-.8,-13.775,z))
	work(1.3,func(t: float) -> void:
		panel.global_transform = from.interpolate_with(to,smoothstep(0.,1.,t))
		var end := panel.global_transform*Vector3(.9,0,0)
		body.figure.grasp = [end+Vector3(0,0,.25),end+Vector3(0,0,-.25)],func() -> void:
		body.sound.thud("wood",.9)
		lay_panel(z),.25)

func lay_panel(z := -52.) -> void:
	bridged = true
	panel.global_transform = Transform3D(Basis.IDENTITY,Vector3(-.8,-13.775,z))
	for hull: CollisionShape3D in panel.find_children("*","CollisionShape3D",true,false):
		hull.set_deferred("disabled",false)

# --- 장롱 ---

func push_chest() -> void:
	var from := chest.position
	body.sound.thud("wood",.8)
	body.sound.play_made("board",.5,.6)
	work(1.5,func(t: float) -> void:
		chest.position.x = from.x+.42*smoothstep(.15,.9,t)
		var hold := Vector3(minf(chest.position.x-.3,body.global_position.x+.2),LANE+1.15,-32.6)
		body.figure.grasp = [hold+Vector3(.18,.1,0),hold+Vector3(-.18,0,0)],func() -> void:
		pushes += 1
		if pushes==1:
			say("뭐야, 쥐야?",0.,"벽 너머")
		elif pushes==2:
			say("쥐치고는 크지 않냐?",0.,"벽 너머")
		else:
			say("…큰 쥐겠지.",0.,"벽 너머")
			goal = "뒷문으로 나간다"
			beacon = Vector3(-6.4,LANE+1.2,-31.8),.15)

func clear_chest() -> void:
	pushes = 3
	chest.position.x = -5.14

# --- 내다보기 ---

func peep() -> void:
	goal = ""
	beacon = Vector3.INF
	torch.visible = false
	halo.visible = false
	body.busy = 30.
	body.peer_at = seat(HareShrine.PEEP)
	var tween := create_tween()
	tween.tween_property(body,"peer",1.,1.2)
	tween.parallel().tween_property(body,"look",Vector2(body.look.x+wrapf(PI-body.look.x,-PI,PI),-.06),1.2)
	await tween.finished
	await get_tree().create_timer(2.2,false,true).timeout
	await veil(1.,1.)
	finish()

func step(dt: float) -> void:
	if level_now!=level_goal:
		level(move_toward(level_now,level_goal,dt*(.3 if drained else .16)))
	if duck.visible:
		duck.position.y = level_now+.012*sin(clock*2.)
		duck.rotation.y = sin(clock*.5)*.8
		if duck.position.z<-50.8:
			duck.position.z += dt*.12
	if carried and not bridged:
		var eye := body.now
		var ahead := Vector3(-sin(body.look.x),0,-cos(body.look.x))
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		var at := body.global_position+ahead*.5+side*.12+Vector3.UP*.85
		panel.global_transform = panel.global_transform.interpolate_with(Transform3D(Basis(ahead,Vector3.UP.lerp(-side,.75).normalized(),ahead.cross(Vector3.UP.lerp(-side,.75).normalized())).orthonormalized(),at),1.-exp(-9.*dt))
		if body.busy<=0. and eye.origin.is_finite():
			body.figure.grasp = [at-side*.05+ahead*.1+Vector3.UP*.3,at+side*.05-ahead*.1-Vector3.UP*.1]
	elif body.busy<=0. and not body.figure.grasp.is_empty():
		body.figure.grasp = []

func room() -> AABB:
	return AABB(Vector3(-15,-17.,-55),Vector3(29,20.,63))
