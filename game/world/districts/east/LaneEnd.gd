extends "res://world/districts/east/UpperLane.gd"
## 위 골목 동쪽 끝. N108·N106·N104·N101 사진에서 읽었다. 높이와 자리는 추정이다.
## 키 높은 막돌 석축, 화강암 다섯 단 위의 기와 대문(이름 없음, 열리지 않음), 위가 콘크리트인 석축, 크림색 이층 창고집, 종려나무다.
## 석축 가운데 선과 대문 자리는 tools/world/upper_lane.py와 같다.
const WALL_WEST := [Vector2(323.4,171.95),Vector2(326.0,172.95),Vector2(328.0,174.05),Vector2(330.0,175.1),Vector2(332.0,176.15),Vector2(334.0,177.15),Vector2(335.75,178.05)]
const WALL_EAST := [Vector2(338.80,179.45),Vector2(340.4,180.42),Vector2(342.1,181.10),Vector2(343.1,181.40)]
const LEVELS := [Vector2(322.,16.32),Vector2(326.,16.05),Vector2(330.,15.55),Vector2(334.,15.15),Vector2(338.,14.87),Vector2(340.,14.75),Vector2(342.,14.45),Vector2(343.4,14.2)]
const GATE_AT := Vector3(335.95,0,-178.0)
const GATE_X := Vector3(.888,0,-.46)

func build_end(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "EndGear"
	add_child(gear)
	high_walls()
	close("EndWall_")
	gate_house()
	close("EndGate_")
	storehouse()
	close("EndStore_")
	wall = Transform3D.IDENTITY
	tall_palm(Vector3(343.4,12.3,-174.5))
	poles_on()
	finish_tubes(tubes,12)
	gear.finish()
	close("EndSmall_")

func lane_level(p: Vector2) -> float:
	for i in range(1,LEVELS.size()):
		if p.x<=LEVELS[i].x:
			return lerpf(LEVELS[i-1].y,LEVELS[i].y,clampf((p.x-LEVELS[i-1].x)/(LEVELS[i].x-LEVELS[i-1].x),0.,1.))
	return LEVELS[-1].y

func high_walls() -> void:
	stones(WALL_WEST,lane_level,func(p: Vector2) -> float: return lane_level(p)+lerpf(1.75,2.25,smoothstep(323.,328.,p.x)),1.,.06,"")
	stones(WALL_EAST,lane_level,func(p: Vector2) -> float: return lane_level(p)+1.95,1.,.05,"")
	# 석축 뒤를 덤불 밑까지 채우는 흙
	for i in WALL_WEST.size()-1:
		var a: Vector2 = WALL_WEST[i]
		var c: Vector2 = WALL_WEST[i+1]
		var n := Vector2(-.46,.888)*1.7
		prism([a,a+n,c+n,c],14.6,minf(lane_level(a),lane_level(c))+1.85,"s#5f5b45")
	for i in WALL_EAST.size()-1:
		var a: Vector2 = WALL_EAST[i]
		var c: Vector2 = WALL_EAST[i+1]
		var turn := turn_of(a,c)
		var m := (a+c)*.5
		var y := lane_level(m)
		piece(Vector3(m.x,y+2.28,-m.y),Vector3(a.distance_to(c)+.05,.78,.34),"s#8b8980",turn)
		piece(Vector3(m.x,y+2.70,-m.y),Vector3(a.distance_to(c)+.06,.07,.40),"s#9a978d",turn)
		var n := Vector2(-.46,.888)*1.4
		prism([a,a+n,c+n,c],14.0,y+2.3,"s#5f5b45")
		if i>1:
			continue
		# 벽 밑의 붉은 타일
		var out := turn.z*.62
		var count := int(a.distance_to(c)/.28)
		for k in count:
			for j in 2:
				var p := a.lerp(c,(k+.5)/count)
				piece(Vector3(p.x,lane_level(p)+.02,-p.y)+out+turn.z*(j*.28-.14),Vector3(.265,.03,.265),["64403a","5b3833","6d463e"][(k+j)%3],turn)
	# 석축 앞으로 내려오는 물받이 관과 물구멍. HillEnd.gd의 새 돌면보다 앞에 있어야 끝까지 보인다.
	var pipe := WALL_EAST[1] as Vector2
	gear.pipe([Vector3(pipe.x,lane_level(pipe)+1.9,-pipe.y+.44),Vector3(pipe.x+.02,lane_level(pipe)+.04,-pipe.y+.60)],.04,"8d9190")
	for i in 6:
		var p := (WALL_WEST[i] as Vector2).lerp(WALL_WEST[i+1],.5)
		piece(Vector3(p.x,lane_level(p)+.62,-p.y+.27),Vector3(.09,.09,.10),"23211e")

# 화강암 계단과 기와를 얹은 살문
func gate_house() -> void:
	frame(GATE_AT,GATE_X)
	const W := 3.05
	const GROUND := 14.93
	for i in 5:
		var y := GROUND+.155*(i+1)
		b(W*.5,y-.45,-.22-i*.33,W-.36,.90,.36,["s#8f8c84","s#99968d","s#86837b"][i%3])
		b(W*.5,y-.02,-.055-i*.33,W-.34,.045,.05,"s#aaa79d")
	b(W*.5,15.24,-2.6,W-.3,.95,1.9,"s#8b887f")
	# 양쪽 디딤돌 옆벽
	for x: float in [.05,W-.05]:
		b(x,16.0,-1.15,.30,2.5,2.5,"rubble")
		b(x,17.28,-1.15,.36,.10,2.55,"s#8b8980")
	b(W-.34,14.98,.16,.34,.30,.70,"s#8f8c84")
	const FLOOR := 15.705
	const Z := -2.35
	for x: float in [.42,W-.42]:
		b(x,FLOOR+1.12,Z,.17,2.26,.17,"4a3123")
		b(x,FLOOR+1.0,Z-.02,.52,2.0,.10,"4#3f2b20")
	b(W*.5,FLOOR+2.20,Z,W-.5,.16,.20,"4a3123")
	b(W*.5,FLOOR+2.02,Z+.03,W-1.0,.10,.10,"6b4a33")
	# 살을 촘촘히 댄 미닫이 두 짝
	b(W*.5,FLOOR+1.0,Z-.06,W-1.02,1.94,.03,"1e1a17")
	for i in 23:
		b(.55+i*.088,FLOOR+1.0,Z,.032,1.92,.04,"4e3425")
	for y: float in [.08,.62,1.32,1.92]:
		b(W*.5,FLOOR+y,Z+.02,W-1.0,.05,.04,"432c1f")
	b(W*.5+.03,FLOOR+1.0,Z+.03,.06,1.94,.05,"3c281c")
	b(W-.62,FLOOR+1.55,Z+.11,.14,.24,.03,"dcd9cd")
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.RIGHT,side*.42)
		piece(wall*Vector3(W*.5,FLOOR+2.60,Z+side*.44),Vector3(W+.75,.09,1.02),TILE,turn)
		piece(wall*Vector3(W*.5,FLOOR+2.52,Z+side*.44),Vector3(W+.65,.05,.98),"5a3e2c",turn)
		for i in 15:
			piece(wall*Vector3(-.30+i*.26,FLOOR+2.665,Z+side*.44),Vector3(.09,.05,1.02),ROOF_RIB,turn)
	b(W*.5,FLOOR+2.87,Z,W+.8,.18,.24,"33373a")
	gear.put("pot_pine",wall*Transform3D(Basis.IDENTITY,Vector3(W-.62,FLOOR,-1.75)))
	for i in 10:
		feet.append(wall*Vector3(W*i/9.,0,Z+.25)+Vector3.UP*FLOOR)
	# 문 안쪽으로 보이는 담과 나무
	b(W*.5,16.6,-3.75,W+2.4,2.6,.12,"2#8f8878")

# 골목 끝의 크림색 이층 창고집(옛 B2515를 감쌈)
func storehouse() -> void:
	frame(Vector3(348.95,0,-181.65),Vector3(2.8,0,8.7)/9.14)
	const W := 9.3
	const DEEP := 6.3
	const EAVE := 17.1
	const PEAK := 18.9
	prism([at(-.1,.12),at(W,.12),at(W,-DEEP),at(-.1,-DEEP)],9.6,EAVE,"2#a5a39a")
	for k in 8:
		var t := (k+.5)/8.
		b(W*.5,lerpf(EAVE,PEAK,t),.10,W*(1.-t)+.1,(PEAK-EAVE)/8.+.01,.10,"6#8f8a74")
		b(W*.5,lerpf(EAVE,PEAK,t),-DEEP+.05,W*(1.-t),(PEAK-EAVE)/8.+.01,.10,"6#8f8a74")
	b(W*.5,16.75,.17,W+.1,.75,.05,"6#8f8a74")
	b(W*.5,16.36,.20,W+.14,.08,.12,"6f6558")
	gable_roof(W*.5,W*.5,PEAK,EAVE,-DEEP-.3,.5,"6a6d6c","7b6a56")
	b(W*.5,15.30,.36,W+.3,.22,.56,"s#8f8d84")
	# 검은 가림천을 친 입구와 셔터 상자, 옆의 살문
	b(2.55,14.05,.15,1.75,2.05,.06,"1f1e1c")
	for i in 12:
		b(1.76+i*.145,14.05,.19,.075,2.0,.04,["2a2927","1c1b1a","33312e"][i%3])
	b(2.55,15.16,.24,2.05,.20,.26,"8f918b")
	b(4.05,14.15,.17,.95,1.95,.05,"8d8f88")
	for i in 5:
		b(3.7+i*.175,14.15,.21,.03,1.9,.03,"b9b8ae")
	b(2.6,12.98,.34,2.4,.09,.42,"8a7a63")
	for i in 14:
		b(4.6,12.6+i*.31,.125,9.2,.012,.012,"7b7a73")
	pipe_at([Vector3(.7,13.35,.75),Vector3(4.6,12.55,.75),Vector3(7.8,11.75,.75)],.024,"9fa3a2")
	for x: float in [.7,2.65,4.6,6.2,7.8]:
		pipe_at([Vector3(x,13.35-(x-.7)*.225,.75),Vector3(x,12.1-(x-.7)*.225,.75)],.022,"9fa3a2")
	sash(6.6,13.55,14.75,1.5,.15,2)
	sash(7.6,15.55,16.25,1.2,.15,2)
	pipe_at([Vector3(5.35,17.0,.28),Vector3(5.35,13.0,.28)],.045,"b9b3a2")

# 골목 동쪽 끝 전봇대. UpperLane.gd의 셋째 전봇대와 잇는다.
func poles_on() -> void:
	var from := Transform3D(Basis(Vector3.UP,-.48),Vector3(334.6,15.08,-174.25))
	var to := Transform3D(Basis(Vector3.UP,-.30),Vector3(348.62,13.04,-182.18))
	gear.put("pole",to)
	gear.link(from,to)
	feet.append(to.origin)
	gear.put("scooter",Transform3D(Basis(Vector3.UP,1.25),Vector3(338.4,14.86,-176.35)),"3a3f45")
	for x: float in [-.45,0.,.45]:
		feet.append(Vector3(338.4+x*.9,14.86,-176.35-x*.4))
	gear.put("tarp",Transform3D(Basis(Vector3.UP,.5),Vector3(341.0,14.66,-177.45)),"4a86b4")
	feet.append(Vector3(341.0,14.66,-177.45))
