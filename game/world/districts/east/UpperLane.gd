extends "res://world/districts/east/HillTerrace.gd"
## 참배 돌계단에서 동쪽으로 빠지는 집 앞길과 그 위 골목. N137·N127·N118·N113·N109·N105 사진에서 읽었다.
## 옛 집 B2505의 앞벽과 동쪽 박공벽에 새 벽을 덧대고, 집 앞길(높이 14.35m)에서 위 골목까지 돌단 열한 개를 놓는다.
## x는 돌계단 쪽 모서리에서 동쪽으로, z는 언덕 아래쪽으로 잰다. 바닥 자리는 tools/world/upper_lane.py와 같다. 치수는 추정이다.
const HOUSE_AT := Vector3(297.5,0,-156.4)
const HOUSE_AXIS := Vector3(.9024,0,-.4309)
const PATH_Y := 14.35
const BLACK_BRICK := "5#25272c"
const GREY_BRICK := "5#6b706f"
const RUSTY := "6#7a5138"
const BROWN_SHEET := "6#5d3d2e"
const GABLE_PINK := "2#b98874"
const POST_RED := "5d3027"
const LANE_LINE := [Vector3(313.54,18.72,-184.32),Vector3(314.32,18.36,-181.4),Vector3(314.73,18.19,-179.94),Vector3(315.24,17.91,-178.52),Vector3(315.74,17.49,-177.09),
	Vector3(316.25,17.12,-175.67),Vector3(316.75,16.81,-174.24),Vector3(317.26,16.54,-172.82),Vector3(317.9,16.42,-171.75)]

func build_lane(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "LaneGear"
	add_child(gear)
	frame(HOUSE_AT,HOUSE_AXIS)
	front_path()
	cream_part()
	rusty_part()
	veranda()
	brown_part()
	close("LaneHouse_")
	east_gable()
	close("LaneGable_")
	wall = Transform3D.IDENTITY
	path_stones()
	block_wall()
	paving_bits(height)
	poles(height)
	mesh_panels()
	finish_tubes(tubes,12)
	gear.finish()
	close("LaneSmall_")

# 집 앞의 좁은 시멘트 길과 아래쪽 옹벽, 휜 쇠관 난간
func front_path() -> void:
	for i in 10:
		b(-.3+i*1.86+.93,PATH_Y-.10,.98,1.85,.22,1.36,["s#87837a","s#7e7a71","s#8d897f"][i%3])
	for i in 4:
		b(-1.55+i*.35+.10,13.64+i*.18-.12,.98,.62,.27,1.34,["s#8f8b81","s#837f75"][i%2])
	b(8.4,PATH_Y-3.9,1.72,19.9,7.8,.24,"s#6b675d")
	# 아파트 바깥 계단(HillTerrace.gd)이 올라오는 1.3m는 턱과 난간을 끊는다.
	b(7.27,PATH_Y+.06,1.72,17.64,.14,.30,"s#85817a")
	b(17.91,PATH_Y+.06,1.72,.88,.14,.30,"s#85817a")
	# 벽 밑의 턱과 배수 홈
	b(8.6,PATH_Y+.05,.26,18.0,.16,.20,"s#77736a")
	var prev := Vector3.ZERO
	for i in 14:
		var x := -.2+i*1.36
		var top := Vector3(x,PATH_Y+.86+.05*sin(i*2.3),1.72+.05*sin(i*1.3))
		bar(Vector3(x,PATH_Y+.05,1.72),top,.045,"8c8b84" if i%3 else "74553f")
		if i>0 and i!=13:
			bar(prev,top,.045,"9a9992")
			bar(prev-Vector3.UP*.42,top-Vector3.UP*.44,.036,"8c8b84")
		prev = top
	# 난간에 기대 둔 대나무와 막대
	for i in 5:
		bar(Vector3(3.1+i*.5,PATH_Y+.03,1.42),Vector3(4.6+i*.62,PATH_Y+1.05+.05*i,1.66),.028,["8d8a5a","a39d6c","6f6b52"][i%3])
	# 위 골목으로 오르는 돌단
	for i in 11:
		var y := PATH_Y+.17*(i+1)
		b(18.3+i*.40+.22,y-.40,.80,.46,.80,1.14,["s#8d897f","s#827e74","s#96928a"][i%3])
		b(18.3+i*.40+.03,y-.02,.80,.07,.05,1.16,"s#a29e94")
	for i in 11:
		b(18.3+i*.40+.22,PATH_Y+.17*i-1.6,.80,.44,3.0,1.10,"s#6b675d")
	bar(Vector3(18.2,PATH_Y+.95,1.40),Vector3(22.5,PATH_Y+2.72,1.40),.045,"b9bab4")
	for i in 5:
		var x := 18.2+i*1.07
		var y := PATH_Y+maxf(0.,(x-18.3)*.425)
		b(x,y+.45,1.40,.045,.95,.045,"b9bab4")
	# 돌단 북쪽, 골목 밑을 받치는 벽
	prism([at(19.75,.20),at(22.9,.20),at(23.1,-1.7),at(21.6,-2.2),at(19.8,-.1)],12.6,16.15,"s#6f6b61")
	# 돌단 아래쪽의 낮은 함석지붕
	piece(wall*Vector3(20.4,15.45,2.05),Vector3(4.6,.05,1.15),"6#5c4334",wall.basis*Basis(Vector3.BACK,.36)*Basis(Vector3.RIGHT,.18))

# 집 앞길을 받치는 석축. 아파트 옆 빈터에서 올려다보인다.
func path_stones() -> void:
	var axis := Vector2(HOUSE_AXIS.x,-HOUSE_AXIS.z)
	var line := []
	for i in 9:
		line.append(Vector2(HOUSE_AT.x,-HOUSE_AT.z)+axis*lerpf(1.6,18.2,i/8.)+Vector2(axis.y,-axis.x)*1.98)
	stones(line,func(_p: Vector2) -> float: return 8.7,func(_p: Vector2) -> float: return PATH_Y-.22,1.,.05,"")

# 크림색 벽과 네 짝 알루미늄 창. 서쪽 끝은 검은 유약 벽돌이다(N137).
func cream_part() -> void:
	b(2.9,16.05,.10,5.9,3.45,.14,"2#c9bd9c")
	b(.62,15.05,.19,1.15,1.45,.05,BLACK_BRICK)
	b(.62,15.80,.20,1.2,.05,.07,"9a968c")
	pane(1.55,5.25,14.95,16.65,.17,4,"b9bbb8")
	for i in 4:
		b(2.01+i*.925,15.80,.19,.80,1.58,.01,["8c9a8f","6f7b7c","68736f","93a095"][i])
	b(3.40,15.80,.235,3.7,.05,.05,"b9bbb8")
	b(2.45,16.05,.205,.46,.70,.02,"e3e4e1")
	for side: float in [-1.,1.]:
		b(2.45+side*.30,16.18,.205,.18,.42,.02,"d6d8d6")
	b(2.45,16.48,.215,.30,.03,.03,"8a8d8c")
	b(5.0,14.78,.18,.34,.16,.03,"3a3a38")
	hang("ac_slat",5.35,14.42,.42)
	b(2.9,17.82,.38,6.2,.12,.72,"7f6b57")
	pipe_at([Vector3(5.55,17.7,.62),Vector3(5.55,17.3,.26),Vector3(5.55,14.5,.26)],.045,"c4c0b2")

# 녹슨 함석을 얹은 낮은 채. 집 몸체가 들어간 자리를 메운다.
func rusty_part() -> void:
	prism([at(5.9,.05),at(10.7,.05),at(10.7,-1.85),at(5.9,-1.85)],13.9,16.55,"2#8f8574")
	piece(wall*Vector3(8.3,16.82,-.55),Vector3(5.0,.05,2.7),RUSTY,wall.basis*Basis(Vector3.RIGHT,.20))
	for i in 9:
		piece(wall*Vector3(6.0+i*.57,16.86,-.55),Vector3(.05,.04,2.7),"5f3e2b",wall.basis*Basis(Vector3.RIGHT,.20))
	for item: Array in [[6.75,1.35,"74808a"],[8.35,1.45,"6a4a36"],[9.95,1.25,"6a4a36"]]:
		pane(item[0]-item[1]*.5,item[0]+item[1]*.5,15.05,16.05,.10,3,item[2])
		b(item[0],15.55,.125,item[1]-.14,.88,.01,"7e8b8d")
	b(8.3,14.72,.10,4.8,.62,.08,"4#6b4b3a")
	hang("vent_hood",9.1,16.2,.12)
	hang("meter_dial",7.55,15.4,.12)
	pane_life("RustyOdds",[[6.75,1.35,15.05,16.05,61,""],[8.35,1.45,15.05,16.05,63,"c9b28a"],[9.95,1.25,15.05,16.05,65,""]],.132)

# 세 짝 창마다 젖빛 유리와 창가 살림, 커튼을 넣는다. 항목은 가운데, 폭, 아래, 위, 씨앗, 커튼 색(추정).
func pane_life(title: String,items: Array,z: float) -> void:
	var odds := HareHouseOdds.new(wall)
	for item: Array in items:
		var half: float = item[1]*.5
		var part: float = (item[1]-.06)/3.
		for i in 3:
			var x: float = item[0]-half+.03+i*part
			odds.frost(x+.03,x+part-.03,item[2]+.04,item[3]-.04,z,1,item[4]*7+i,item[5] if i!=1 else "")
	odds.done(title)
	add_child(odds)

# 붉은 갈색 나무 기둥의 툇마루와 살만 남은 비가림(N127 서쪽)
func veranda() -> void:
	b(12.05,16.1,.06,2.7,3.5,.12,"2#b3a78e")
	pane(10.95,13.15,14.95,16.35,.12,3,"8f8d86")
	pane_life("VerandaOdds",[[12.05,2.2,14.95,16.35,67,"b9c2b0"]],.137)
	b(12.05,14.72,.52,2.6,.10,.62,"6b3d30")
	for x: float in [10.85,12.05,13.25]:
		b(x,15.65,.86,.12,2.6,.12,POST_RED)
		b(x,14.62,.86,.16,.5,.16,"s#8a867b")
	b(12.05,16.92,.86,2.9,.14,.12,POST_RED)
	for i in 7:
		b(10.85+i*.40,17.02,.75,.06,.06,1.35,"6f4a35")
	b(12.05,17.08,.90,2.7,.03,1.0,"a9927a")

# 갈색 벽과 알루미늄 문, 회색 벽돌 타일. 길 위로 지붕이 걸린다.
func brown_part() -> void:
	b(16.55,16.1,.08,6.3,3.5,.14,"2#7d624c")
	b(14.05,15.10,.17,1.15,1.55,.05,GREY_BRICK)
	b(17.15,15.10,.17,1.15,1.55,.05,GREY_BRICK)
	b(15.6,15.45,.16,1.96,2.25,.05,"8e9290")
	for i in 2:
		b(15.13+i*.94,15.42,.195,.82,2.08,.02,"9da39b")
		for k in 4:
			b(14.86+i*.94+k*.18,15.42,.215,.028,2.0,.02,"c9c6b6")
	b(15.6,16.62,.17,1.96,.30,.03,"6d7774")
	pane(18.0,19.2,15.35,16.25,.17,2,"8f8d86")
	pane_life("BrownOdds",[[18.6,1.2,15.35,16.25,69,""]],.187)
	b(14.05,16.05,.21,.44,.20,.08,"a4442f")
	hang("ac_round",18.55,14.42,.40)
	pipe_at([Vector3(13.45,17.6,.24),Vector3(13.45,14.5,.24)],.045,"c4c0b2")
	# 길을 덮는 어두운 함석지붕과 기둥, 초록 장대
	piece(wall*Vector3(16.0,17.42,.98),Vector3(4.5,.06,2.0),"3a322c",wall.basis*Basis(Vector3.RIGHT,.10))
	piece(wall*Vector3(16.0,17.49,.98),Vector3(4.6,.04,2.1),"6#6a5a4e",wall.basis*Basis(Vector3.RIGHT,.10))
	for x: float in [13.95,18.05]:
		bar(Vector3(x,PATH_Y,1.60),Vector3(x,17.35,1.66),.07,"6b4a38")
		b(x,PATH_Y+.08,1.60,.24,.16,.24,"s#8a867b")
	for y: float in [15.75,16.45]:
		bar(Vector3(13.75,y,1.80),Vector3(16.02,y+.05,1.80),.035,"4b9a80")
	bar(Vector3(15.95,PATH_Y+.1,1.76),Vector3(15.95,17.2,1.76),.05,"6b4a38")
	hang("hang_towels",14.95,16.45,1.80)

# 골목에서 보이는 분홍 박공벽과 그 앞의 갈색 골판(N109·N105)
func east_gable() -> void:
	frame(Vector3(317.72,0,-167.85),Vector3(-3.7,0,-7.4)/8.273)
	const W := 8.27
	const EAVE := 20.35
	const PEAK := 21.95
	b(W*.5,18.1,.10,W+.1,4.6,.14,GABLE_PINK)
	for k in 8:
		var t := (k+.5)/8.
		b(W*.5,lerpf(EAVE,PEAK,t),.10,W*(1.-t),(PEAK-EAVE)/8.+.01,.14,GABLE_PINK)
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan((PEAK-EAVE)/(W*.5)))
		var center := Vector3(W*.5+side*W*.27,(EAVE+PEAK)*.5+.10,.34)
		piece(wall*center,Vector3(W*.58,.10,.62),TILE,turn)
		piece(wall*(center+Vector3(0,-.09,.24)),Vector3(W*.58,.14,.06),"6b4c39",turn)
	b(W*.5,21.35,.19,.62,.18,.03,"4a4038")
	for x: float in [2.75,5.5]:
		b(x,18.4,.18,.014,3.9,.01,"a87a67")
	# 붉은 창틀의 작은 창
	pane(.95,2.05,18.75,19.65,.18,2,"7d4a3a")
	b(1.5,19.80,.42,1.4,.05,.55,"6a5a4c")
	# 갈색 골판 헛간과 회색 함석지붕. 골목 쪽으로 낮게 붙는다.
	b(4.9,16.95,.26,5.6,2.0,.20,BROWN_SHEET)
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*.34)
		piece(wall*Vector3(4.9+side*1.48,18.42,.36),Vector3(3.15,.06,.80),"6#7f8a90",turn)
		piece(wall*Vector3(4.9+side*1.48,18.36,.74),Vector3(3.15,.16,.05),"3b3836",turn)
	# 지붕 기울기를 따라 잘게 나눠 벽 위 끝이 계단처럼 보이지 않게 한다.
	for i in 28:
		var x := 2.2+i*.2
		var high := 18.88-absf(x-4.9)*.354
		b(x,(17.9+high)*.5,.26,.202,high-17.9,.20,BROWN_SHEET)
	hang("meter_dial",7.95,17.6,.18)
	# 넓은 벽: 두 번째 창과 빨래 받침, 환기구, 덧바른 자국과 실금(추정)
	pane(4.75,5.95,19.25,20.05,.18,2,"7d4a3a")
	b(5.35,20.20,.42,1.5,.05,.55,"6a5a4c")
	for x: float in [4.70,6.00]:
		b(x,20.12,.30,.05,.12,.30,"5a4a3e")
	var odds := HareHouseOdds.new(wall)
	odds.frost(1.0,2.0,18.80,19.60,.198,2,51)
	odds.frost(4.80,5.90,19.30,20.0,.198,2,53,"d8c9a2")
	for i in 7:
		odds.box(Vector3(4.80+i*.183,19.62,.30),Vector3(.022,.86,.022),"5a3a2c")
	for y: float in [19.24,20.0]:
		odds.box(Vector3(5.35,y,.30),Vector3(1.24,.03,.03),"5a3a2c")
	odds.crack(Vector3(3.55,21.10,.175),Vector2(.2,-1.),1.9,56,"7a5546")
	odds.crack(Vector3(3.80,20.05,.175),Vector2(.9,-.5),.7,57,"7a5546")
	odds.crack(Vector3(6.85,20.15,.175),Vector2(-.15,-1.),1.3,58,"7a5546")
	odds.patch(Vector3(3.15,19.35,.174),Vector2(.72,.50),59,"bd8e7a")
	odds.patch(Vector3(7.25,19.10,.174),Vector2(.55,.80),60,"b4836f")
	odds.done("GableOdds")
	add_child(odds)
	hang("vent_hood",2.55,20.05,.17)
	hang("vent_round",6.55,19.75,.17)
	gear.pipe([wall*Vector3(.18,20.30,.24),wall*Vector3(.18,17.2,.24)],.045,"6a4a3e")
	gear.pipe([wall*Vector3(7.95,17.95,.20),wall*Vector3(7.95,19.9,.20),wall*Vector3(6.65,20.55,.20)],.014,"4a4038",false)

# 골목 동쪽의 블록 담. 아래는 막돌이고 북쪽으로 갈수록 두 번 높아진다.
func block_wall() -> void:
	var line := []
	for i in LANE_LINE.size():
		var a: Vector3 = LANE_LINE[maxi(i-1,0)]
		var c: Vector3 = LANE_LINE[mini(i+1,LANE_LINE.size()-1)]
		var u := (c-a)*Vector3(1,0,1)
		u = u.normalized()
		var side := u.cross(Vector3.UP)*-1.
		line.append((LANE_LINE[i] as Vector3)+side*1.42)
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i+1]
		var turn := turn_of(Vector2(a.x,-a.z),Vector2(c.x,-c.z))
		var long := Vector2(c.x-a.x,c.z-a.z).length()
		var mid := (a+c)*.5
		var base := minf(a.y,c.y)-.25
		var top := 19.25 if i>=4 else (19.85 if i>=2 else 20.40)
		var rows := maxi(1,roundi((top-base)/.20))
		piece(Vector3(mid.x,(base+top)*.5,mid.z),Vector3(long+.05,top-base,.15),"4a4842",turn)
		var cols := maxi(1,roundi(long/.40))
		for r in rows:
			for k in cols:
				var x := (k+.5)*long/cols-long*.5
				piece(Vector3(mid.x,base+(r+.5)*(top-base)/rows,mid.z)+turn*Vector3(x,0,0),Vector3(long/cols-.012,(top-base)/rows-.012,.175),["4d4e49","474843","55564f","43443f"][(r*3+k*5+i)%4],turn)
		piece(Vector3(mid.x,top+.04,mid.z),Vector3(long+.05,.08,.22),"67645c",turn)

# 골목 바닥: 벽 밑의 검은 물길, 붉은 타일을 붙인 자리, 이음매
func paving_bits(height: Callable) -> void:
	var north := [Vector2(320.35,170.85),Vector2(322.3,171.05),Vector2(324.6,171.75),Vector2(327.0,172.85),Vector2(330.0,174.35),Vector2(333.0,175.85)]
	for i in north.size()-1:
		var from: Vector2 = north[i]
		var to: Vector2 = north[i+1]
		var n := maxi(1,roundi(from.distance_to(to)/.8))
		for k in n:
			var a := ground(from.lerp(to,float(k)/n),height)
			var c := ground(from.lerp(to,(k+1.)/n),height)
			if a.y>0. and c.y>0.:
				span(a+Vector3.UP*.008,c+Vector3.UP*.008,.34,.02,"3b3c3d")
	for item: Array in [[Vector2(320.55,170.35),.05],[Vector2(326.1,170.55),.45]]:
		var p := ground(item[0],height)
		if p.y<=0.:
			continue
		var turn := Basis(Vector3.UP,item[1])
		for i in 5:
			for j in 2:
				piece(p+turn*Vector3((i-2)*.27,.014,(j-.5)*.27),Vector3(.255,.024,.255),["9a4a3c","8d4237","a55444"][(i+j)%3],turn)

func ground(p: Vector2,height: Callable) -> Vector3:
	var y: float = height.call(Vector2(p.x,-p.y))
	return Vector3(p.x,y if is_finite(y) else -99.,-p.y)

# 굽이와 골목을 따라가는 전봇대 셋과 전선, 볼록거울
func poles(height: Callable) -> void:
	var spots := [[Vector2(314.62,179.05),18.02,-1.25],[Vector2(322.35,168.75),16.28,-.62],[Vector2(334.6,174.25),15.08,-.48]]
	var frames: Array[Transform3D] = []
	for item: Array in spots:
		var p: Vector2 = item[0]
		frames.append(Transform3D(Basis(Vector3.UP,item[2]),Vector3(p.x,item[1],-p.y)))
		feet.append(Vector3(p.x,item[1],-p.y))
	for i in 3:
		gear.put("pole",frames[i])
	gear.put("pole_trans",frames[1])
	gear.link(frames[0],frames[1])
	gear.link(frames[1],frames[2])
	# 거울은 굽이를 마주 본다.
	gear.put("mirror",Transform3D(Basis(Vector3.UP,PI+.35),Vector3(321.55,16.33,-168.55)))
	feet.append(Vector3(321.55,16.33,-168.55))
	gear.put("scooter",Transform3D(Basis(Vector3.UP,1.12),Vector3(331.0,15.56,-172.95)),"e6e6e2")
	for x: float in [-.5,0.,.5]:
		feet.append(Vector3(331.0+x*.9,15.56,-172.95-x*.45))
