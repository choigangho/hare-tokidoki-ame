extends "res://world/districts/east/CornerEast.gd"
## 신사 뒷길. N022 사진의 갈라진 시멘트 길, 덤불이 덮은 비탈과 시멘트 옹벽, 흰 널벽 집을 옮겼다.
## 사진의 길은 북동쪽으로 오르지만 마을의 돌계단은 북서쪽으로 오르므로 길의 모양은 그대로 둔다. 신사는 손대지 않는다.
## 자리는 tools/world/shrine_back.py와 같다.
const BANK_LINE := [Vector2(303.30,250.35),Vector2(302.80,252.0),Vector2(302.35,253.8),Vector2(301.95,255.5),Vector2(301.60,257.0),Vector2(301.05,258.8)]
const BANK_BACK := [Vector2(305.95,249.0),Vector2(305.4,251.1),Vector2(304.8,253.2),Vector2(304.25,255.3),Vector2(303.65,257.4),Vector2(303.15,259.4)]
const BANK_TOP := [26.75,27.0,27.05,27.1,27.25,27.6]
const PATH_MID := [Vector2(302.55,250.55),Vector2(301.95,251.9),Vector2(301.45,253.2),Vector2(301.0,254.5),Vector2(300.65,255.7),Vector2(300.42,256.66)]
const END_LINE := [Vector2(346.6,258.25),Vector2(347.35,258.5),Vector2(347.95,259.3),Vector2(347.75,260.6),Vector2(347.35,262.2)]
# 받아 둔 메가스캔(HareScans). 하나라도 없으면 이 구간은 그린 재질로 선다.
const SCANS := ["concrete_wall","concrete_floor","mud_rocks","leaf_litter","forest_moss","fern_lady","fern_beech","elder","dead_shrub","curb_weeds","wild_grass","bilberry"]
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
	close("BackBank_")
	frame(Vector3(303.08,0,-259.77),Vector3(.276,0,.961))
	white_gable()
	close("BackGable_")
	# 붉은 함석집의 사거리 쪽 옆면
	frame(Vector3(348.75,0,-256.19),Vector3(-.007,0,1.))
	tin_side()
	close("BackSide_")
	wall = Transform3D.IDENTITY
	wall_end()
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

# 비탈의 고사리와 마른 떨기, 덤불 사이의 큰 잎, 벽 틈과 길가의 풀
func undergrowth() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 2022
	var spot := func(u: float,v: float,size: float,tip: float) -> Transform3D:
		var turn := Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3.ONE*size)
		return Transform3D(Basis.from_euler(Vector3(luck.randf_range(-tip,tip),0,luck.randf_range(-tip,tip)))*turn,bank_at(u,v)-Vector3(0,.02,0))
	for item: Array in [["fern_lady",12,.60,.80,.38,.60,"c4c79a"],["fern_beech",16,.57,.80,.45,.80,"c4c79a"],["dead_shrub",34,.54,.95,.6,1.5,"d9c39a"],["wild_grass",34,.53,.80,.7,1.3,"d2cd9a"]]:
		var spots: Array[Transform3D] = []
		for i in item[1]:
			spots.append(spot.call((i+luck.randf())/item[1],luck.randf_range(item[2],item[3]),luck.randf_range(item[4],item[5]),.22))
		HareScans.scatter(self,item[0],spots,60.,12.,item[6],[0,1,4,5,6] if item[0]=="fern_lady" else [])
	var big: Array[Transform3D] = []
	for i in 9:
		big.append(spot.call((i+luck.randf_range(.2,.8))/9.,luck.randf_range(.74,.92),luck.randf_range(.75,1.10),.12))
	HareScans.scatter(self,"elder",big,70.,10.,"b7bd92",[0,2,3,5],.05)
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
		[[Vector2(289.85,259.78),Vector2(290.72,259.57),Vector2(291.68,259.62),Vector2(293.59,259.71),Vector2(294.54,259.755),Vector2(295.01,259.78)],[30.7,29.9,28.7,28.7,28.7,28.7],[32.25,32.25,32.07,32.0,31.70,31.55]]]:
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

# 이층집 서쪽 박공. 흰 가로 널과 층 사이의 기와 눈썹지붕. x는 북쪽 끝에서 남쪽으로
func white_gable() -> void:
	const L := 11.58
	var boards := gen("p_wood_lap",2.2,true,"f4f2ea")
	sheet([[[Vector3(0,28.5,.10),Vector3(L,28.5,.10),Vector3(L,31.35,.10),Vector3(0,31.35,.10)],[Vector2(0,0),Vector2(L,0),Vector2(L,-2.85),Vector2(0,-2.85)]]],boards,"BackBoards")
	b(L*.5,29.9,.04,L,2.8,.08,"2#e6e3d8")
	b(L*.5,27.2,.04,L,2.7,.09,"2#d8d3c4")
	b(L*.5,26.35,.07,L,1.0,.10,"6#57463a")
	var turn := wall.basis*Basis(Vector3.RIGHT,.42)
	piece(wall*Vector3(L*.5,28.55,.42),Vector3(L+.3,.07,1.0),"4a3b30",turn)
	piece(wall*Vector3(L*.5,28.62,.42),Vector3(L+.3,.05,1.02),"43474b",turn)
	for i in 45:
		piece(wall*Vector3(-.12+i*.266,28.67,.42),Vector3(.075,.055,1.04),["3f4347","4b4f52","393d40"][(i*5)%3],turn)
	b(L*.5,28.86,.14,L+.3,.14,.16,"34383b")
	for x: float in [2.2,5.8,9.4]:
		tin_window(x,30.05,.10,1.45,.95)
	for x: float in [2.2,7.6]:
		grid_window(x,27.55,1.5,1.0,4,.10)
	for x: float in [0.05,L-.05]:
		b(x,28.8,.12,.12,5.3,.10,"e9e6dc")
	b(L*.5,31.38,.14,L,.14,.08,"cfcabd")

func tin_side() -> void:
	const L := 4.3
	b(L*.5,24.2,.05,L,4.4,.10,"6#5b5d5e")
	b(L*.5,27.0,.05,L,1.25,.10,"r#aeb2ae")
	piece(wall*Vector3(L*.5,26.38,.22),Vector3(L+.05,.05,.62),"6#7f8a90",wall.basis*Basis(Vector3.RIGHT,.24))
	b(L*.5,26.28,.52,L+.05,.10,.05,"4c4e50")
	tin_window(2.1,24.7,.10,1.3,.8)

# 동쪽 석축이 사거리 계단에서 꺾여 들어가는 끝
func wall_end() -> void:
	granite(END_LINE,[23.35,23.3,23.3,23.6,24.6],[25.12,25.15,25.2,25.55,26.2],-1.,.08,4,"BackEndStones")
	for i in END_LINE.size()-1:
		var top := [25.22,25.25,25.30,25.65,26.3]
		span(Vector3(END_LINE[i].x,top[i],-END_LINE[i].y),Vector3(END_LINE[i+1].x,top[i+1],-END_LINE[i+1].y),.30,.16,"s#a29e92")
	prism([Vector2(345.35,258.35),Vector2(346.6,258.5),Vector2(347.25,258.75),Vector2(347.85,259.35),Vector2(347.65,260.6),Vector2(347.25,262.2),Vector2(345.0,261.8)],21.4,25.10,"s#5a5638")
	prism([Vector2(347.0,258.2),Vector2(348.6,257.9),Vector2(348.9,259.0),Vector2(348.45,260.9),Vector2(347.5,260.9)],21.4,23.46,"s#87837a")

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

# 옹벽 위 덤불. 잔잎을 그린 잔가지 판(p_sprig)을 둥글게 두른다. 길 쪽으로는 옹벽 윗면을 넘지 않는다.
const SPRIGS := [["4a7038","5a8444","6b9450","3f6032"],["7aac4a","93c257","a9d266","689442"]]
var clumps: Array[Transform3D] = []
func thicket() -> void:
	# 옹벽 선을 따라 잰 자리, 안쪽 깊이, 가운데 높이, 크기, 색(0 짙은 상록수, 1 둥근 철쭉)
	for q: Array in [[.25,.66,27.95,Vector3(.85,.95,.75),0],[.85,.80,28.35,Vector3(.95,1.35,.90),0],[1.30,.58,27.75,Vector3(.70,.75,.70),0],
		[1.95,.76,28.30,Vector3(.95,1.30,.95),0],[2.55,.36,27.52,Vector3(.60,.50,.62),1],[2.95,.72,28.15,Vector3(.90,1.15,.85),0],
		[3.55,.62,27.85,Vector3(.75,.85,.75),0],[4.05,.78,28.10,Vector3(.85,1.05,.80),0],[4.60,.60,27.90,Vector3(.70,.75,.65),1]]:
		var k := int(q[0])
		var t: float = q[0]-k
		var p := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t),q[1])
		var center := Vector3(p.x,q[2],-p.y)
		var extent: Vector3 = q[3]
		# 스캔한 철쭉은 잎 사이가 트여 어두운 속이 비치므로 속을 넣지 않는다.
		if not (scanned and q[4]==1):
			clumps.append(Transform3D(Basis.from_scale(extent*(.42 if scanned else .60)),center))
		if scanned:
			leafy(center,extent,(BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).x+.05,q[4])
			continue
		for i in int(1500.*(extent.x*extent.y+extent.y*extent.z+extent.z*extent.x)/3.):
			var out := Vector3(dice.randfn(),dice.randfn()+.25,dice.randfn()).normalized()
			var rag := 1.+.13*sin(out.x*6.+center.z*3.)+.11*sin(out.z*8.+out.y*5.)
			var at := center+out*extent*rag*dice.randf_range(.62,1.0)
			var edge := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).x+.05
			if at.x<edge or at.y<27.05:
				continue
			var face := out+Vector3(dice.randf_range(-.6,.6),dice.randf_range(-.2,.9),dice.randf_range(-.6,.6))
			sprig(at,face,dice.randf()*TAU,dice.randf_range(.75,1.25),SPRIGS[q[4]][dice.randi()%4])
	# 덤불 사이로 비스듬히 선 마른 대
	for i in 120 if scanned else 46:
		var t := dice.randf()*4.9
		var k := int(t)
		var p := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),dice.randf_range(.35,.8))
		var root := Vector3(p.x,27.1,-p.y)
		span(root,root+Vector3(dice.randf_range(-.25,.3),dice.randf_range(.9,1.9),dice.randf_range(-.7,.7)),.011,.011,["a08a58","8a7347","b59f6c"][i%3])
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 7
	var core := StandardMaterial3D.new()
	core.albedo_color = Color("131d0e")
	core.roughness = 1.
	ball.material = core
	sprig_batch(ball,clumps,"BackThicketCore",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	finish_sprigs("BackThicket")
	if scanned:
		HareScans.scatter(self,"bilberry",bushes[0],70.,14.,"b3f7bc",[0,1,4,5],.03,2)
		HareScans.scatter(self,"bilberry",bushes[1],70.,14.,"c6ff9c",[0,1,4,5],.03,1,2.)

# 스캔한 떨기를 덤불 겉에 밖을 보게 둘러 심는다. 길 쪽으로는 옹벽 윗면을 넘지 않는다.
var bushes: Array = [[] as Array[Transform3D],[] as Array[Transform3D]]
func leafy(center: Vector3,extent: Vector3,edge: float,kind: int) -> void:
	var count := int((extent.x*extent.y+extent.y*extent.z+extent.z*extent.x)*34.)
	for i in count:
		# 고르게 퍼지는 나선 자리
		var y := 1.-1.55*(i+.5)/count
		var turn := i*2.39996+center.z
		var out := Vector3(cos(turn)*sqrt(1.-y*y),y,sin(turn)*sqrt(1.-y*y))
		var at := center+out*extent*dice.randf_range(.58,.84)
		var up := (out+Vector3(0,.45,0)).normalized()
		at.x = maxf(at.x,edge+.12-minf(out.x*.25,0.))
		if at.y<27.0:
			continue
		var side := up.cross(Vector3.FORWARD if absf(up.z)<.9 else Vector3.RIGHT).normalized()
		var size := dice.randf_range(.75,1.15)*(.72 if kind==1 else 1.)
		(bushes[kind] as Array[Transform3D]).append(Transform3D((Basis(side,up,side.cross(up))*Basis(Vector3.UP,dice.randf()*TAU)).scaled_local(Vector3.ONE*size),at))
