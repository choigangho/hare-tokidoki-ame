extends "res://world/districts/east/CornerEast.gd"
## 신사 뒷길. N022 사진의 갈라진 시멘트 길, 덤불이 덮은 비탈과 시멘트 옹벽, 흰 널벽 집을 옮겼다.
## 사진의 길은 북동쪽으로 오르지만 마을의 돌계단은 북서쪽으로 오르므로 길의 모양은 그대로 둔다. 신사는 손대지 않는다.
## 자리는 tools/world/shrine_back.py와 같다.
const BANK_LINE := [Vector2(303.30,250.35),Vector2(302.80,252.0),Vector2(302.35,253.8),Vector2(301.95,255.5),Vector2(301.60,257.0),Vector2(301.05,258.8)]
const BANK_BACK := [Vector2(305.95,249.0),Vector2(305.4,251.1),Vector2(304.8,253.2),Vector2(304.25,255.3),Vector2(303.65,257.4),Vector2(303.15,259.4)]
const BANK_TOP := [26.75,27.0,27.05,27.1,27.25,27.6]
const PATH_MID := [Vector2(302.55,250.55),Vector2(301.95,251.9),Vector2(301.45,253.2),Vector2(301.0,254.5),Vector2(300.65,255.7),Vector2(300.42,256.66)]
# 받아 둔 메가스캔(HareScans). 하나라도 없으면 이 구간은 그린 재질로 선다.
const SCANS := ["concrete_wall","concrete_floor","mud_rocks","leaf_litter","forest_moss","curb_weeds","wild_grass"]
const LITTER := ["8a7347","a08a58","6d5a38","75713f"]

var scanned := HareScans.ready(SCANS)
var rough := FastNoiseLite.new()

func build_back(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 22
	gear = HareStreetProps.new()
	gear.name = "BackGear"
	add_child(gear)
	cracked_path()
	bank_wall()
	terrace_stones()
	hill_mouth()
	close("BackBank_")
	# 붉은 함석집의 사거리 쪽 옆면
	frame(Vector3(348.75,0,-256.19),Vector3(-.007,0,1.))
	tin_side()
	close("BackSide_")
	wall = Transform3D.IDENTITY
	under_steps()
	bamboo()
	thicket()
	if scanned:
		undergrowth()
	finish_cards("BackLeaves",70.,{"5d7f3b":"leaf","76964c":"leaf","4b6b31":"leaf"})
	finish_tubes(tubes,8)
	gear.finish()
	close("BackSmall_")

func path_y(p: Vector2) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else 26.05

# 길 가운뎃선의 i번째 점에서 길을 가로지르는 방향
func across(i: int) -> Vector2:
	var u: Vector2 = (PATH_MID[mini(i+1,PATH_MID.size()-1)] as Vector2)-PATH_MID[maxi(i-1,0)]
	return Vector2(-u.y,u.x).normalized()

func cracked_path() -> void:
	var skin := gen("p_conc_pebbled",1.2,true,"c4c4c1")
	var cells := []
	var run := 0.
	for i in PATH_MID.size()-1:
		var a: Vector2 = PATH_MID[i]
		var c: Vector2 = PATH_MID[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)
		var ya := path_y(a)+.058
		var yc := path_y(c)+.058
		var long := a.distance_to(c)
		# 꺾이는 자리에서 벌어지지 않게 두 토막이 같은 끝선을 쓴다.
		var na := across(i)*.98
		var nc := across(i+1)*.98
		cells.append([[Vector3(a.x+na.x,ya,-a.y-na.y),Vector3(c.x+nc.x,yc,-c.y-nc.y),Vector3(c.x-nc.x,yc,-c.y+nc.y),Vector3(a.x-na.x,ya,-a.y+na.y)],
			[Vector2(run,0),Vector2(run+long,0),Vector2(run+long,1.96),Vector2(run,1.96)]])
		run += long
		# 옹벽 밑의 물길과 서쪽 가장자리의 이끼 낀 턱
		span(Vector3(a.x-n.x*1.04,ya+.004,-a.y+n.y*1.04),Vector3(c.x-n.x*1.04,yc+.004,-c.y+n.y*1.04),.16,.012,"2e2f2a")
		span(Vector3(a.x-n.x*.92,ya-.02,-a.y+n.y*.92),Vector3(c.x-n.x*.92,yc-.02,-c.y+n.y*.92),.09,.12,"s#8a867b")
		span(Vector3(a.x+n.x*1.0,ya-.03,-a.y-n.y*1.0),Vector3(c.x+n.x*1.0,yc-.03,-c.y-n.y*1.0),.16,.14,"s#7b7768")
	if scanned:
		scan_path()
	else:
		sheet(cells,skin,"BackPath")
	# 갈라진 금
	for i in 9:
		var m: Vector2 = (PATH_MID[i%5] as Vector2).lerp(PATH_MID[i%5+1],dice.randf())+Vector2(dice.randf_range(-.6,.6),0)
		var way := Vector2.from_angle(dice.randf_range(-.5,.9))
		for k in 5:
			var next := m+way.rotated(dice.randf_range(-.6,.6))*.24
			if not scanned:
				span(Vector3(m.x,path_y(m)+.063,-m.y),Vector3(next.x,path_y(next)+.063,-next.y),.012,.004,"2b2924")
			m = next

func bank_wall() -> void:
	var skin := gen("p_bank_mortar",3.0,true)
	var low := BANK_LINE.map(func(p: Vector2) -> float: return 25.6 if p.y<256. else 26.0)
	if scanned:
		scan_bank()
	else:
		strip_sheet(BANK_LINE,low,BANK_TOP,1.,.16,skin,"BackWall")
	for i in BANK_LINE.size()-1:
		var a: Vector2 = BANK_LINE[i]
		var c: Vector2 = BANK_LINE[i+1]
		if not scanned:
			span(Vector3(a.x+.10,BANK_TOP[i]+.02,-a.y),Vector3(c.x+.10,BANK_TOP[i+1]+.02,-c.y),.20,.05,"s#6f6d62")
		var b0: Vector2 = BANK_BACK[i]
		var b1: Vector2 = BANK_BACK[i+1]
		var y := minf(BANK_TOP[i],BANK_TOP[i+1])
		var edge := Vector2(.30 if scanned else .05,0)
		prism([a+edge,a.lerp(b0,.5),c.lerp(b1,.5),c+edge],24.6,y-.02,"s#5a5638")
		prism([a.lerp(b0,.5),b0,b1,c.lerp(b1,.5)],24.6,y+.28,"s#55512f")
	# 흙 위에 쌓인 댓잎과 옹벽을 넘어 늘어진 풀
	for i in 1100:
		var t := dice.randf()*4.98
		var k := int(t)
		var deep := dice.randf_range(.03,.62)
		var p: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),deep)
		var y: float = minf(BANK_TOP[k],BANK_TOP[k+1])+(.30 if deep>.5 else 0.)
		if scanned:
			y = bank_at(t/5.,.5+deep*.5).y
		card(Vector3(p.x,y+dice.randf_range(0.,.03),-p.y),Vector3(.019,.105,.006)*dice.randf_range(.8,1.2)*(.62 if scanned else 1.),LITTER[i%4],Basis.from_euler(Vector3(PI*.5+dice.randf_range(-.35,.35),dice.randf()*TAU,0)))
	for i in 0 if scanned else 15:
		var t := dice.randf()*4.98
		var k := int(t)
		var p: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k)
		var y: float = lerpf(BANK_TOP[k],BANK_TOP[k+1],t-k)
		var long := dice.randf_range(.18,.55)
		for j in int(long*70.):
			var f := dice.randf()
			card(Vector3(p.x-.03-.05*dice.randf(),y+.07-long*f,-p.y+dice.randf_range(-.13,.13)*(1.-f*.6)),Vector3(.032,.060,.006),["5d7f3b","76964c","4b6b31"][j%3],Basis.from_euler(Vector3(dice.randf_range(-.5,.5),-PI*.5+dice.randf_range(-.8,.8),dice.randf_range(2.4,3.8))))
	# 돌계단 갈림길 밑으로 땅이 비치던 틈
	prism([Vector2(299.2,260.2),Vector2(300.4,259.0),Vector2(301.6,259.2),Vector2(302.9,262.2),Vector2(301.9,267.6),Vector2(299.2,267.6)],23.0,26.5,"s#55512f")

# 흰 널벽 집 옆 오르막길의 어귀. 실측 표고대로 아래 길에서 바로 갈라져 오른다(tools/world/hill_path.py의 MOUTH와 같다).
const MOUTH := [[Vector2(300.35,258.9),Vector2(301.55,258.75),27.42],[Vector2(300.55,261.4),Vector2(301.85,261.3),27.62],
	[Vector2(300.75,263.9),Vector2(302.15,263.5),27.86],[Vector2(300.95,266.3),Vector2(302.6,265.8),28.10],[Vector2(301.45,268.95),Vector2(303.05,267.15),28.56]]

# 왼쪽 비탈의 옹벽. 가로, 세로, 윗변 높이
const MOUTH_BANK := [Vector3(299.75,260.6,28.9),Vector3(300.35,262.4,30.2),Vector3(300.55,264.4,31.15),Vector3(300.62,266.4,31.2),Vector3(300.85,268.0,31.6),Vector3(301.5,269.2,32.6)]

# 사진처럼 옹벽 위와 낯에 엉킨 마른 풀, 조릿대, 발치의 잡초. 앞마당에는 둥근 떨기 셋.
func mouth_green(line: Array,top: Array) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 2023
	var at := func(t: float) -> Vector3:
		var k := mini(int(t*24.),23)
		var p: Vector2 = (line[k] as Vector2).lerp(line[k+1],t*24.-k)
		return Vector3(p.x,lerpf(top[k],top[k+1],t*24.-k),-p.y)
	var face := Vector3(.97,0,.2)
	if scanned:
		var grass: Array[Transform3D] = []
		var weeds: Array[Transform3D] = []
		for i in 170:
			var p: Vector3 = at.call((i+luck.randf())/170.)
			grass.append(Transform3D((Basis(Vector3(0,0,-1),luck.randf_range(.1,.8))*Basis(Vector3.UP,luck.randf()*TAU)).scaled(Vector3.ONE*luck.randf_range(.8,1.5)),p-face*luck.randf_range(0.,.18)-Vector3(0,.04,0)))
		HareScans.scatter(self,"wild_grass",grass,60.,12.,"d2cd9a")
		for i in 300:
			var p: Vector3 = at.call(luck.randf())
			var low := luck.randf()<.4
			p.y = 27.75 if low else lerpf(28.1,p.y,luck.randf())
			var lean := Basis(Vector3(0,0,-1),luck.randf_range(.1,.4) if low else luck.randf_range(.7,1.2))
			weeds.append(Transform3D((lean*Basis(Vector3.UP,luck.randf()*TAU)).scaled(Vector3.ONE*luck.randf_range(.6,1.3)),p+face*.04))
		HareScans.scatter(self,"curb_weeds",weeds,40.,9.,"c3cc92",[0,3,5,9,16,19])
	var sasa: Array[Transform3D] = []
	for i in 150:
		var p: Vector3 = at.call(luck.randf_range(.12,1.))
		sasa.append(Transform3D((Basis(Vector3(0,0,-1),luck.randf_range(.1,.7))*Basis(Vector3.UP,luck.randf()*TAU)).scaled(Vector3.ONE*luck.randf_range(.5,1.1)),p-face*luck.randf_range(.02,.25)-Vector3(0,.05,0)))
	HareBrush.scatter(self,"sasa",sasa)
	# 옹벽 낯을 덮고 늘어진 마른 대와, 그 위 비탈에 선 마른 덤불
	var dry: Array[Transform3D] = []
	for i in 130:
		var p: Vector3 = at.call(luck.randf_range(.10,1.))
		p.y = lerpf(p.y,28.6,luck.randf()*luck.randf())
		dry.append(Transform3D((Basis(Vector3(0,0,-1),luck.randf_range(1.3,2.5))*Basis(Vector3.UP,luck.randf()*TAU)).scaled(Vector3.ONE*luck.randf_range(.30,.62)),p-face*.06))
	HareBrush.scatter(self,"dry",dry)
	var leaves: Array[Transform3D] = []
	for ball: Array in [[Vector3(303.6,28.35,-263.5),.85],[Vector3(304.6,28.1,-262.75),.70],[Vector3(303.2,28.0,-262.85),.55],
			[Vector3(300.2,33.9,-269.9),.95],[Vector3(301.2,33.7,-270.9),1.05],[Vector3(302.3,33.6,-272.3),1.10]]:
		for i in int(ball[1]*ball[1]*380.):
			var out := Vector3(luck.randfn(),luck.randfn()*.9+.2,luck.randfn()).normalized()
			var side := out.cross(Vector3.FORWARD if absf(out.z)<.9 else Vector3.RIGHT).normalized()
			leaves.append(Transform3D((Basis(side,out,side.cross(out))*Basis(Vector3.UP,luck.randf()*TAU)).scaled_local(Vector3.ONE*luck.randf_range(.7,1.1)),(ball[0] as Vector3)+out*ball[1]*luck.randf_range(.45,.85)))
	HareBrush.scatter(self,"evergreen",leaves)

func hill_mouth() -> void:
	var skin := gen("p_conc_pebbled",1.2,true,"c4c4c1")
	var cells := []
	var run := 0.
	for i in MOUTH.size()-1:
		var a: Array = MOUTH[i]
		var c: Array = MOUTH[i+1]
		var long := (a[0] as Vector2).distance_to(c[0])
		var up := .03 if i<MOUTH.size()-2 else .012
		cells.append([[Vector3(a[1].x,a[2]+.03,-a[1].y),Vector3(c[1].x,c[2]+up,-c[1].y),Vector3(c[0].x,c[2]+up,-c[0].y),Vector3(a[0].x,a[2]+.03,-a[0].y)],
			[Vector2(run,0),Vector2(run+long,0),Vector2(run+long,1.4),Vector2(run,1.4)]])
		run += long
		prism([a[0],a[1],c[1],c[0]],25.4,minf(a[2],c[2])-.02,"s#7b7768")
		# 길섶의 흙. 옹벽 발치까지 이어 틈으로 하늘이 비치지 않게 한다.
		prism([(a[0] as Vector2)-Vector2(.75,0),a[0],c[0],(c[0] as Vector2)-Vector2(.75,0)],25.4,minf(a[2],c[2])+.03,"s#5f5a42")
		# 사진처럼 시멘트를 이어 친 금
		span(Vector3(c[0].x,c[2]+up+.002,-c[0].y),Vector3(c[1].x,c[2]+up+.002,-c[1].y),.014,.004,"3a3833")
	# 낮춘 옛 길과 만나는 이음매 밑
	prism([Vector2(301.3,268.6),Vector2(303.1,266.9),Vector2(303.7,267.7),Vector2(301.9,269.5)],25.4,28.50,"s#7b7768")
	sheet(turned(cells),skin,"HillMouth")
	# 돌계단 쉼터 쪽을 받치는 벗겨진 시멘트 옹벽. 옛 단이 내려서던 자리를 막는다. 윗선은 비탈을 따라 고르게 오른다.
	var line := []
	var top := []
	for i in 25:
		var t := i/24.*(MOUTH_BANK.size()-1)
		var k := mini(int(t),MOUTH_BANK.size()-2)
		var p: Vector3 = (MOUTH_BANK[k] as Vector3).lerp(MOUTH_BANK[k+1],t-k)
		line.append(Vector2(p.x,p.y))
		top.append(p.z)
	strip_sheet(line,line.map(func(_p: Vector2) -> float: return 26.6),top,1.,.10,gen("p_bank_mortar",3.0,true),"HillMouthWall")
	mouth_green(line,top)
	# 쉼터 끝의 쇠난간
	for y: float in [31.62,32.02]:
		gear.pipe([Vector3(300.42,y,-264.5),Vector3(300.50,y,-266.4),Vector3(300.72,y,-268.0)],.022,"8f948f")
	for p: Vector3 in [Vector3(300.42,31.2,-264.5),Vector3(300.50,31.2,-266.4),Vector3(300.72,31.2,-268.0)]:
		gear.pipe([p,p+Vector3.UP*.84],.024,"8f948f")

# 옹벽과 그 위 비탈을 이은 면. u는 옹벽을 따라, v는 절반까지 옹벽을 오르고 나머지는 비탈 안쪽으로 든다.
# 벽은 원래 면보다 안으로만 패이므로 길 폭은 그대로다.
func bank_at(u: float,v: float) -> Vector3:
	var t := clampf(u,0.,1.)*4.9999
	var k := int(t)
	var a: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k)
	var c: Vector2 = (BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k)
	# 흘러내린 흙이 덮어 옹벽 위 끝은 반듯한 줄이 아니다.
	var crest := (rough.get_noise_2d(a.x*50.,a.y*50.)*.09+rough.get_noise_2d(a.x*190.,a.y*190.)*.03)*smoothstep(.30,.48,v)
	var top: float = lerpf(BANK_TOP[k],BANK_TOP[k+1],t-k)+crest
	var out := (a-c).normalized()
	if v<.5:
		var f := v*2.
		var y := lerpf(25.6 if a.y<256. else 26.0,top,f)
		var pit := bare(u,y)*.055+.030*(rough.get_noise_3d(a.x*70.,y*70.,a.y*70.)*.5+.5)+.10*pow(f,7.)
		var p := a+out*(.16*(1.-f)-pit)
		return Vector3(p.x,y,-p.y)
	var d := v*2.-1.
	var p := (a-out*.13).lerp(c,d)
	var lump := rough.get_noise_2d(p.x*34.,p.y*34.)*.05+rough.get_noise_2d(p.x*110.,p.y*110.)*.018
	return Vector3(p.x,top+.34*smoothstep(.04,.60,d)+lump*smoothstep(0.,.10,d),-p.y)

# 시멘트가 떨어져 흙과 잔돌이 드러난 정도. 사진처럼 가운데가 많이 벗겨지고 양 끝은 시멘트가 남았다.
func bare(u: float,y: float) -> float:
	var middle := smoothstep(.10,.42,u)*(1.-smoothstep(.86,1.,u))
	return smoothstep(.36,.62,middle*.62+rough.get_noise_2d(u*8.6*28.,y*28.)*.55+.10)

func scan_bank() -> void:
	rough.seed = 22
	rough.frequency = .02
	var mat := HareScans.blend([["concrete_wall",2.,"d6d7d0"],["mud_rocks",1.3,"fdf8ee",.72,1.9],["leaf_litter",.62,"fffbdc",.42,3.],["forest_moss",1.4,"d8d4b0",.8,1.2]])
	var at := func(u: float,v: float) -> Array:
		var p := bank_at(u,v)
		var run := u*8.75
		var soil := bare(u,p.y)
		if v<.5:
			var damp := smoothstep(.86,1.,v*2.)*.75+smoothstep(26.55,26.0,p.y)*.55
			return [p,Vector2(run,-p.y),Color(soil,smoothstep(.80,1.,v*2.)*(.62+rough.get_noise_2d(run*55.,p.y*55.)*.6),damp*(.5+rough.get_noise_2d(run*40.,p.y*40.)))]
		var d := v*2.-1.
		return [p,Vector2(run,-p.y-d*2.7),Color(1.,.62+.33*smoothstep(0.,.12,d)+rough.get_noise_2d(p.x*30.,p.z*30.)*.5,.18+rough.get_noise_2d(p.x*22.+90.,p.z*22.)*.9)]
	mat.set_shader_parameter("chip",1.)
	mat.set_shader_parameter("stain",.8)
	mat.set_shader_parameter("crack",.8)
	HareScans.patch(self,"BackBankScan",175,84,at,mat)

func scan_path() -> void:
	var mat := HareScans.blend([["concrete_floor",2.,"f2f5f6",.7,1.25],["mud_rocks",1.3,"f4efe6",.65,1.8],["leaf_litter",.62,"fffbdc",.42,3.],["forest_moss",1.4,"ccc8a4",.8,1.]])
	var at := func(u: float,v: float) -> Array:
		var t := u*4.9999
		var k := int(t)
		var m: Vector2 = (PATH_MID[k] as Vector2).lerp(PATH_MID[k+1],t-k)
		var n := across(k).lerp(across(k+1),t-k)
		var p := m+n*lerpf(.98,-.98,v)
		var y := lerpf(path_y(PATH_MID[k]),path_y(PATH_MID[k+1]),t-k)+.058
		# 옹벽 밑에는 흘러내린 흙과 잎이, 바깥 턱에는 이끼가 모인다.
		var foot := smoothstep(.72,1.,v)
		var rim := smoothstep(.20,0.,v)
		var stir := rough.get_noise_2d(p.x*36.,p.y*36.)
		return [Vector3(p.x,y,-p.y),Vector2(u*6.5,v*1.96),Color(foot*.75+stir*.45,foot*.55+stir*.5,rim*.62+foot*.25+stir*.4)]
	mat.set_shader_parameter("stain",.35)
	mat.set_shader_parameter("crack",1.)
	HareScans.patch(self,"BackPathScan",110,34,at,mat)

# 스캔한 풀. 사진에 고사리나 딱총나무는 없어 심지 않는다.
func undergrowth() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 2022
	var spot := func(u: float,v: float,size: float,tip: float) -> Transform3D:
		var turn := Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3.ONE*size)
		return Transform3D(Basis.from_euler(Vector3(luck.randf_range(-tip,tip),0,luck.randf_range(-tip,tip)))*turn,bank_at(u,v)-Vector3(0,.02,0))
	var grass: Array[Transform3D] = []
	for i in 30:
		grass.append(spot.call((i+luck.randf())/30.,luck.randf_range(.53,.80),luck.randf_range(.7,1.3),.22))
	HareScans.scatter(self,"wild_grass",grass,60.,12.,"d2cd9a")
	# 벽에서 옆으로 돋아 아래로 숙인 풀
	var tufts: Array[Transform3D] = []
	for i in 26:
		var u := luck.randf_range(.04,.97)
		var v := luck.randf_range(.20,.49)
		var lean := Basis(Vector3(0,0,1),luck.randf_range(.7,1.2))*Basis(Vector3.UP,luck.randf()*TAU)
		tufts.append(Transform3D(lean.scaled(Vector3.ONE*luck.randf_range(.6,1.2)),bank_at(u,v)))
	HareScans.scatter(self,"curb_weeds",tufts,40.,9.,"c3cc92",[0,3,5,9,16,19])
	# 옹벽 발치
	var low: Array[Transform3D] = []
	for i in 22:
		var t := luck.randf()*4.98
		var k := int(t)
		var m: Vector2 = (PATH_MID[k] as Vector2).lerp(PATH_MID[k+1],t-k)-across(k)*luck.randf_range(.84,.96)
		low.append(Transform3D(Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3.ONE*luck.randf_range(.5,1.)),Vector3(m.x,path_y(m)+.05,-m.y)))
	HareScans.scatter(self,"curb_weeds",low,40.,9.,"c3cc92",[0,5,6,9,12])

# 사거리 계단 서쪽에 층층이 쌓인 석축. 구워 둔 담 앞면에 돌을 하나씩 입힌다.
func terrace_stones() -> void:
	for item: Array in [
		[[Vector2(291.3,259.79),Vector2(294.4,259.79),Vector2(297.64,259.79)],[25.7,25.7,25.7],[28.72,28.72,28.72]],
		[[Vector2(294.9,260.61),Vector2(297.10,260.61)],[28.5,28.5],[30.13,30.13]],
		[[Vector2(294.9,261.36),Vector2(296.75,261.36)],[29.9,29.9],[31.30,31.30]],
		[[Vector2(289.85,259.78),Vector2(290.72,259.57),Vector2(291.68,259.62),Vector2(293.59,259.71),Vector2(294.54,259.755),Vector2(295.01,259.78),Vector2(295.03,261.40)],[30.7,29.9,28.7,28.7,28.7,28.7,28.7],[32.25,32.25,32.07,32.0,31.70,31.55,31.45]]]:
		var face := CarvedWall.new(item[0],item[1],item[2],-1.,.05,hash(item[1]),.26)
		face.tones = ["cdc5b3","bdb6a6","d8cfbb","b3aea1","c5bba6","b8b3a7"]
		face.drip = .2
		face.backing()
		face.fill(.46,[],.008,.045)
		face_up(face,"BackTerraceStones")
		if HareScans.ready(["granite"]):
			# 돌 하나하나의 색은 그대로 두고 결만 스캔한 화강석으로 바꾼다. 어두운 스캔을 원래 결의 밝기로 올린다.
			var grit := HareScans.skin("granite",.7)
			grit.albedo_color = Color(1.33,1.36,1.36)
			grit.vertex_color_use_as_albedo = true
			grit.vertex_color_is_srgb = true
			grit.normal_scale = 1.4
			(get_child(-1) as MeshInstance3D).material_override = grit

func tin_side() -> void:
	const L := 4.3
	b(L*.5,23.75,.05,L,3.5,.10,"6#5b5d5e")
	tin_window(2.1,24.7,.10,1.3,.8)

# 신사 위로 오르는 계단들과 비탈 사이로 바다가 비치던 틈. 걷는 바닥보다 낮은 흙으로 받친다.
func under_steps() -> void:
	const SOIL_TINT := "s#55512f"
	for item: Array in [[298.,304.6,287.4,290.6,35.3],[299.,304.6,284.4,287.5,34.4],[300.,304.2,282.4,284.5,33.6],[303.9,307.5,277.4,282.2,31.0],[297.6,298.9,256.9,260.2,25.6],[296.5,298.4,267.3,268.8,30.6]]:
		prism([Vector2(item[0],item[2]),Vector2(item[1],item[2]),Vector2(item[1],item[3]),Vector2(item[0],item[3])],item[4]-5.,item[4],SOIL_TINT)
	prism([Vector2(295.2,289.0),Vector2(297.6,290.6),Vector2(298.1,289.8),Vector2(295.8,288.2)],33.,37.8,SOIL_TINT)

# 비탈 위로 기울어 선 대숲
func bamboo() -> void:
	for i in 30:
		var t := dice.randf()*4.6
		# 남쪽은 비운다. N037에서 흰 회벽집의 박공이 보인다.
		if t<2.2:
			continue
		var k := int(t)
		var foot: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),dice.randf_range(.45,.8))
		var root := Vector3(foot.x,27.1,-foot.y)
		var tall := dice.randf_range(2.6,4.6)
		var lean := Vector3(dice.randf_range(-.75,.1),0,dice.randf_range(-.3,.3))
		var mid := root+Vector3.UP*tall*.6+lean*.3
		var tip := root+Vector3.UP*tall+lean
		span(root,mid,.032,.032,["7d9a4a","93a657","6a8a3e"][i%3])
		span(mid,tip,.02,.02,["7d9a4a","93a657","6a8a3e"][i%3])
		for j in 95:
			var f := dice.randf_range(.30,1.05)
			var p := (root.lerp(mid,f/.6) if f<.6 else mid.lerp(tip,(f-.6)/.4))+Vector3(dice.randf_range(-.42,.42),dice.randf_range(-.2,.15),dice.randf_range(-.42,.42))
			card(p,Vector3(.028,.17,.006),["6f9440","88a951","557a33","a3b862"][j%4],Basis.from_euler(Vector3(dice.randf_range(-2.0,-.7),dice.randf()*TAU,0)))

# 옹벽 위 덤불. N022 사진 차례로 북쪽은 잔잎 상록 떨기와 둥근 떨기, 가운데는 마른 대와 조릿대, 남쪽은 다시 짙은 떨기다.
# 사진만으로 종을 다 가릴 수는 없어 잎의 크기, 색, 모이는 모양을 맞췄다. 길 쪽으로는 옹벽 윗면을 넘지 않는다.
func thicket() -> void:
	var plants := {"evergreen": [] as Array[Transform3D],"round": [] as Array[Transform3D],"sasa": [] as Array[Transform3D],"dry": [] as Array[Transform3D]}
	var cores: Array[Transform3D] = []
	# 옹벽 선을 따라 잰 자리, 안쪽 깊이, 가운데 높이, 크기, 종류
	for q: Array in [[1.10,.72,27.10,Vector3(.60,.45,.60),"evergreen"],
		[3.75,.80,28.40,Vector3(.95,1.50,.90),"evergreen"],[4.35,.76,28.45,Vector3(1.05,1.60,.95),"evergreen"],[4.15,0.,27.40,Vector3(.60,.52,.66),"round"]]:
		var k := int(q[0])
		var t: float = q[0]-k
		var p := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t),q[1])
		var center := Vector3(p.x,q[2],-p.y)
		var extent: Vector3 = q[3]
		var trimmed: bool = q[4]=="round"
		if trimmed:
			center.x += .30
		else:
			cores.append(Transform3D(Basis.from_scale(extent*.45),center))
		var edge := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).x+.05
		var count := int((extent.x*extent.y+extent.y*extent.z+extent.z*extent.x)*(210. if trimmed else 78.))
		for i in count:
			# 고르게 퍼지는 나선 자리
			var y := 1.-(1.9 if trimmed else 1.6)*(i+.5)/count
			var turn := i*2.39996+center.z
			var out := Vector3(cos(turn)*sqrt(1.-y*y),y,sin(turn)*sqrt(1.-y*y))
			var rag := 1.+.10*sin(out.x*6.+center.z*3.)+.08*sin(out.z*8.+out.y*5.)
			var at := center+out*extent*(dice.randf_range(.72,.80) if trimmed else rag*dice.randf_range(.55,.80))
			# 둥근 떨기만 사진처럼 옹벽 끝에 걸친다. 길로는 한 뼘 남짓만 나온다.
			if not trimmed:
				at.x = maxf(at.x,edge+.10-minf(out.x*.32,0.))
			if at.y<(26.95 if trimmed else 27.0):
				continue
			var up := (out+Vector3(0,0. if trimmed else .35,0)).normalized()
			var side := up.cross(Vector3.FORWARD if absf(up.z)<.9 else Vector3.RIGHT).normalized()
			plants[q[4]].append(Transform3D((Basis(side,up,side.cross(up))*Basis(Vector3.UP,dice.randf()*TAU)).scaled_local(Vector3.ONE*dice.randf_range(.75,1.1)*(.46 if trimmed else 1.)),at))
	# 마른 대는 안쪽에 빽빽하고, 산 조릿대는 그 사이와 남쪽 끝에서 길 쪽으로 숙인다.
	for item: Array in [["dry",150,1.45,3.75,.48,.95],["sasa",80,1.2,3.0,.50,.95],["sasa",14,3.0,4.4,.30,.6]]:
		for i in item[1]:
			var t: float = lerpf(item[2],item[3],(i+dice.randf())/item[1])
			var deep := dice.randf_range(item[4],item[5])
			var foot := bank_at(t/5.,.5+deep*.5)
			var size := dice.randf_range(.8,1.15)*lerpf(.8,2.1,smoothstep(.45,.95,deep))
			if t<2.7:
				size *= .42
			var tip := Vector3(dice.randf_range(-.30,.12),0,dice.randf_range(-.25,.25))
			plants[item[0]].append(Transform3D((Basis.from_euler(Vector3(tip.z,0,-tip.x))*Basis(Vector3.UP,dice.randf()*TAU)).scaled(Vector3.ONE*size),foot-Vector3(0,.04,0)))
	for kind: String in plants:
		HareBrush.scatter(self,kind,plants[kind])
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 7
	var core := StandardMaterial3D.new()
	core.albedo_color = Color("131d0e")
	core.roughness = 1.
	ball.material = core
	sprig_batch(ball,cores,"BackThicketCore",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
