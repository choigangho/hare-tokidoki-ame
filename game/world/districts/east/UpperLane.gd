extends "res://world/districts/east/HillTerrace.gd"
## 참배 돌계단에서 동쪽으로 빠지는 집 앞길과 그 위 골목. N137·N127·N118·N113·N109·N105 사진에서 읽었다.
## 옛 집 B2505의 앞벽에 새 벽을 덧대고(동쪽 박공벽과 위 골목은 GableLane.gd), 집 앞길(높이 14.35m)에서 위 골목까지 돌단 열한 개를 놓는다.
## x는 돌계단 쪽 모서리에서 동쪽으로, z는 언덕 아래쪽으로 잰다. 바닥 자리는 tools/world/upper_lane.py와 같다. 치수는 추정이다.
const HOUSE_AT := Vector3(297.5,0,-156.4)
const HOUSE_AXIS := Vector3(.9024,0,-.4309)
const PATH_Y := 14.35
const BLACK_BRICK := "5#25272c"
const GREY_BRICK := "5#6b706f"
const RUSTY := "6#7a5138"
const POST_RED := "5d3027"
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
	wall = Transform3D.IDENTITY
	path_stones()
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

# 굽이와 골목을 따라가는 전봇대 둘과 전선, 볼록거울
func poles(_height: Callable) -> void:
	var spots := [[Vector2(322.35,168.75),16.28,-.62],[Vector2(334.6,174.25),15.08,-.48]]
	var frames: Array[Transform3D] = []
	for item: Array in spots:
		var p: Vector2 = item[0]
		frames.append(Transform3D(Basis(Vector3.UP,item[2]),Vector3(p.x,item[1],-p.y)))
		feet.append(Vector3(p.x,item[1],-p.y))
	for i in 2:
		gear.put("pole",frames[i])
	gear.put("pole_trans",frames[0])
	gear.link(frames[0],frames[1])
	# 거울은 굽이를 마주 본다.
	gear.put("mirror",Transform3D(Basis(Vector3.UP,PI+.35),Vector3(321.55,16.33,-168.55)))
	feet.append(Vector3(321.55,16.33,-168.55))
