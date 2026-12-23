extends "res://world/districts/east/SchoolPass.gd"
## 선로 북쪽 언덕 위. N164·N158·N168·N173·N181 사진에서 읽었다. 높이와 깊이는 추정이다.
## 앞면만 희게 세운 널벽 아파트(坂の上アパート, 이야기의 비탈 위 아파트), 검은 널벽 이층집 두 채, 벽돌 기단의 작은 박공집이다.
## 아파트는 옛 자리(B2509)와 아래 길에서 위 골목으로 빠지는 구조를 지키고 겉모습만 사진에 맞췄다.
## 옛 B2506·B2508·B2509·B2512·B2513·B2514를 헌다. 벽 제거는 tools/world/hill_terrace.py가 맡는다. y는 해발 높이다.
const BLACK_WOOD := "4#2f2a27"
const BLACK_PLAIN := "2#3a3330"
const WHITE_SHEET := "6#d9dad6"
const WHITE_BOARD := "2#d3d2cb"
const PINK_WALL := "2#8f8475"
const BRICK_BASE := "2#6d4c3e"
const COTTAGE := "2#cdc3ab"
const ROOF_RIB := "4a4e52"
const RAIL_DARK := "2f2b29"
const FLAT := 8.65
const ROW := 7.40
var earth: Material

func build_hill(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	earth = village.finish("Soil")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "HillGear"
	add_child(gear)
	grounds()
	apartment()
	apartment_rear()
	timber_row()
	cottage()
	wall = Transform3D.IDENTITY
	bank_foot()
	stair_ivy()
	mesh_panels()
	finish_tubes(tubes,12)
	gear.finish()
	close("HillSmall_")

# 헐린 집터와 위 골목 옹벽 밑의 빈틈을 메우는 땅
func grounds() -> void:
	turf([Vector2(313.4,144.6),Vector2(325.6,151.0),Vector2(321.0,160.0),Vector2(306.4,158.6)],7.0,8.60)
	turf([Vector2(306.4,158.0),Vector2(321.5,159.5),Vector2(321.6,166.2),Vector2(313.2,162.4)],7.0,8.60)
	turf([Vector2(324.3,152.0),Vector2(345.6,158.8),Vector2(341.6,169.4),Vector2(320.6,160.2)],6.0,7.32)
	turf([Vector2(321.0,160.0),Vector2(342.0,169.0),Vector2(338.8,175.6),Vector2(319.6,166.6)],6.0,7.32)
	# 서쪽 빈터와 맞닿는 자리. 지형이 끊긴 틈으로 바다가 비치지 않게 낮은 흙을 깐다.
	turf([Vector2(301.4,157.2),Vector2(306.8,160.4),Vector2(308.0,157.0),Vector2(304.2,154.2)],6.6,9.12)
	turf([Vector2(306.0,159.9),Vector2(314.2,163.2),Vector2(315.0,158.0),Vector2(314.4,145.1),Vector2(312.7,144.2),Vector2(309.6,149.8),Vector2(306.6,156.0)],6.6,8.59)
	# 지붕 뒤에서 골목 옹벽까지의 풀 턱
	turf([Vector2(314.0,162.0),Vector2(321.4,165.6),Vector2(320.6,167.4),Vector2(313.0,164.8)],8.0,12.2)
	turf([Vector2(320.8,165.5),Vector2(338.7,174.3),Vector2(337.9,176.0),Vector2(320.2,167.4)],7.0,11.8)

# 옆 풀밭과 같은 흙으로 덮은 덩어리
func turf(points: Array,low: float,high: float) -> void:
	# 흙 재질은 뒷면을 그리지 않는다. 위에서 보아 시계 방향으로 맞춘다.
	var area := 0.
	for i in points.size():
		area += (points[i-1] as Vector2).cross(points[i])
	if area>0.:
		points.reverse()
	prism(points,low,high,"s#625d49")
	if earth:
		(get_child(-1) as MeshInstance3D).material_override = earth

# 창 하나. 틀과 나눔살, 안쪽 커튼을 함께 놓는다.
func sash(x: float,low: float,high: float,w: float,z: float,sheets: int,frame_tint := "b7b8b2",cloth := "9aa09c") -> void:
	pane(x-w*.5,x+w*.5,low,high,z,sheets,frame_tint)
	b(x,(low+high)*.5,z+.022,w-.12,high-low-.12,.008,cloth)

# 앞채. x는 서쪽에서 동쪽, z는 선로 쪽이다. 앞면은 흰 판을 지붕보다 높이 세웠다.
func apartment() -> void:
	frame(Vector3(320.2,0,-149.4),Vector3(4.7,0,-2.2)/5.189)
	const W := 5.19
	const DEEP := 7.8
	const EAVE := 14.6
	const TOP := 17.9
	prism([at(0,0),at(W,0),at(W,-DEEP),at(0,-DEEP)],7.6,EAVE,BLACK_WOOD)
	for z: float in [-.02,-DEEP+.05]:
		extrude_gable(W,EAVE,16.2,z)
	gable_roof(W*.5,W*.5,16.2,EAVE,-DEEP-.3,-.10,TILE,"4a3b32")
	# 흰 앞판
	b(W*.5,(8.4+TOP)*.5,.10,W+.24,TOP-8.4,.20,WHITE_BOARD)
	b(W*.5,16.55,.215,W+.26,2.6,.03,WHITE_SHEET)
	b(W*.5,TOP+.03,.10,W+.34,.08,.34,"8d918f")
	b(W*.5,15.2,.30,W+.30,.10,.42,"a9aba6")
	b(W*.5,11.95,.27,W+.26,.12,.34,"a9aba6")
	b(W*.5,8.35,.16,W+.3,.55,.40,"s#77736a")
	# 위층: 넓은 창과 흰 난간
	sash(1.75,12.65,14.65,2.5,.215,4,"c9cac5","8a938f")
	sash(4.35,13.05,14.55,1.05,.215,2,"c9cac5","a7aca6")
	for i in 19:
		b(.32+i*.16,12.75,.72,.022,.86,.022,"c5c7c4")
	for y: float in [12.34,13.18]:
		b(1.76,y,.72,3.05,.045,.045,"c5c7c4")
	for x: float in [.26,3.26]:
		b(x,12.75,.48,.04,.86,.50,"c5c7c4")
	b(1.76,12.24,.48,3.1,.08,.62,"9b9d98")
	# 아래층: 살을 댄 창, 동쪽으로 튀어나온 칸
	sash(1.55,9.75,11.25,2.0,.215,3,"5b5f5e","78827f")
	for i in 13:
		b(.62+i*.155,10.5,.30,.02,1.56,.02,"4b4e4d")
	b(4.32,10.15,.52,1.55,3.3,.70,WHITE_BOARD)
	b(4.32,11.86,.54,1.72,.10,.86,"9b9d98")
	sash(4.32,10.2,11.45,1.15,.88,2,"c9cac5","b6b9b0")
	b(5.12,10.6,.52,.02,1.2,.40,"58625f")
	hang("ac_slat",2.95,8.95,.42)
	hang("ac_slat",3.30,12.42,.44)
	hang("meter_dial",3.15,10.4,.22)
	pipe_at([Vector3(3.42,15.1,.28),Vector3(3.42,8.6,.28)],.045,"b9bbb5")
	b(.62,11.55,.22,1.0,.26,.03,"e2e1d8")
	letter("坂の上アパート",wall*Vector3(.62,11.55,.245),.125,"4a4a46",atan2(wall.basis.z.x,wall.basis.z.z),16.)
	# 서쪽 옆벽의 작은 창들과 지붕 위 안테나
	for item: Array in [[-1.6,13.2],[-4.6,13.2],[-2.6,10.2],[-5.6,10.2]]:
		b(-.05,item[1],item[0],.06,.95,1.15,"6f7672")
		b(-.09,item[1],item[0],.03,1.02,.05,"b7b8b2")
		for s: float in [-.5,.5]:
			b(-.07,item[1]+s*.98,item[0],.10,.06,1.22,"8f918b")
	b(2.2,18.9,-.5,.035,2.0,.035,"8d918f")
	for i in 5:
		b(2.2,19.3+i*.13,-.5,.62-.07*i,.018,.018,"8d918f")
	close("Apartment_")

# 박공 벽 삼각형
func extrude_gable(w: float,eave: float,peak: float,z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for p: Vector3 in [Vector3(0,eave,z),Vector3(w*.5,peak,z),Vector3(w,eave,z)]:
		st.add_vertex(p)
	var mat := part_material(BLACK_WOOD).duplicate() as ShaderMaterial
	var body := MeshInstance3D.new()
	body.name = "Gable"
	body.mesh = st.commit()
	body.material_override = mat
	body.transform = wall
	add_child(body)
	# 뒤에서 보아도 비지 않게 얇은 판을 겹친다.
	for k in 5:
		var t := (k+.5)/5.
		b(w*.5,lerpf(eave,peak,t),z-.03,w*(1.-t),(peak-eave)/5.,.03,"3a3330")

# 뒤채. 아래 두 층은 검은 널벽, 맨 위층은 회갈색 벽이고 위 골목 높이에 문이 있다.
func apartment_rear() -> void:
	frame(Vector3(316.8,0,-156.45),Vector3(6.8,0,-3.35)/7.581)
	const W := 7.58
	const DEEP := 5.85
	prism([at(0,0),at(W,0),at(W,-DEEP),at(0,-DEEP)],7.6,14.55,BLACK_WOOD)
	prism([at(.1,-.1),at(W-.1,-.1),at(W-.1,-DEEP+.1),at(.1,-DEEP+.1)],14.5,18.9,PINK_WALL)
	b(W*.5,14.55,-DEEP*.5,W+.1,.14,DEEP+.1,"4a3b32")
	ridge_roof(-.35,W+.35,.45,-DEEP-.45,18.8,20.25,TILE,ROOF_RIB)
	for x: float in [.06,W-.06]:
		for k in 5:
			var t := (k+.5)/5.
			b(x,lerpf(18.8,20.2,t),-DEEP*.5,.10,.31,DEEP*(1.-t),PINK_WALL)
	sash(6.45,15.35,16.85,1.5,-.08,2,"b7b8b2","9aa09c")
	sash(6.45,12.2,13.6,1.5,.03,3)
	sash(6.45,9.3,10.8,1.3,.03,2)
	# 동쪽 옆면: 층마다 창
	for item: Array in [[-1.6,12.9],[-4.1,12.9],[-1.6,10.0],[-4.1,10.0],[-2.8,16.1]]:
		b(W+.03,item[1],item[0],.06,1.1,1.35,"6f7672")
		b(W+.07,item[1],item[0],.03,1.16,.05,"b7b8b2")
		for s: float in [-.57,.57]:
			b(W+.05,item[1]+s,item[0],.10,.06,1.42,"8f918b")
	# 위 골목으로 나가는 문과 초록 창의 작은 다락(N118)
	b(6.3,17.22,-DEEP-.02,.98,2.0,.08,"4d5b57")
	b(6.3,17.4,-DEEP-.07,.62,1.0,.02,"8f9a94")
	b(2.6,16.6,-DEEP+.05,1.5,1.0,.10,"58625f")
	close("ApartmentRear_")
	outer_stairs()

# 서쪽 옆벽의 외복도와 철계단. 빈터에서 열일곱 단을 올라 2층 복도를 지나고, 다시 열네 단을 올라 위쪽 집 앞길(UpperLane.gd)로 나간다.
# 이야기에서 두 사람이 지나가는 공용 계단이다. x는 북쪽 끝에서 선로 쪽으로, z는 벽에서 바깥으로 잰다. 걷는 자리는 tools/world/hill_terrace.py와 같다.
const STAIR_AT := Vector3(314.3,0,-161.6)
const STAIR_AXIS := Vector3(5.9,0,12.2)
const DECK_Y := 11.87
const YARD_Y := 8.70
const TOP_Y := 14.35
const LOW_X := 9.6
const LOW_RUN := .23
const LOW_STEPS := 17
const HIGH_X := .95
const HIGH_RUN := .25
const HIGH_STEPS := 14
const EDGE_Z := 1.28

func outer_stairs() -> void:
	frame(STAIR_AT,STAIR_AXIS/STAIR_AXIS.length())
	const LONG := 13.55
	const PLATE := "6b6f6d"
	const TREAD := "5f6361"
	var turn_x := HIGH_X+(HIGH_STEPS-1)*HIGH_RUN
	# 빈터 쪽 시멘트 바닥
	b(7.9,YARD_Y-.10,1.65,13.4,.20,3.7,"s#7d796f")
	# 2층 복도 바닥과 받침, 위층 참
	b((turn_x+LOW_X)*.5,DECK_Y-.05,.66,LOW_X-turn_x,.10,1.26,PLATE)
	b((turn_x+LOW_X)*.5,DECK_Y-.17,EDGE_Z,LOW_X-turn_x,.16,.08,RAIL_DARK)
	b(.06,TOP_Y-.05,.66,1.78,.10,1.26,PLATE)
	b(.06,TOP_Y-.17,EDGE_Z,1.78,.16,.08,RAIL_DARK)
	b(HIGH_X-.04,TOP_Y-.17,.66,.08,.16,1.26,RAIL_DARK)
	# 아래 계단과 위 계단. 디딤판 앞에 닳은 논슬립을 댄다.
	var step := func(x: float,y: float,run: float) -> void:
		b(x+run*.5,y-.02,.66,run+.03,.04,1.14,TREAD)
		b(x+run-.015,y-.045,.66,.03,.09,1.14,"4f5351")
		b(x+run-.03,y+.003,.66,.045,.008,1.10,"8b8c86")
	for i in LOW_STEPS-1:
		step.call(LOW_X+i*LOW_RUN,lerpf(DECK_Y,YARD_Y,(i+1.)/LOW_STEPS),LOW_RUN)
	for i in HIGH_STEPS-1:
		step.call(HIGH_X+i*HIGH_RUN,lerpf(TOP_Y,DECK_Y,(i+1.)/HIGH_STEPS),HIGH_RUN)
	var low_end := LOW_X+(LOW_STEPS-1)*LOW_RUN
	for z: float in [.07,EDGE_Z-.03]:
		bar(Vector3(LOW_X-.05,DECK_Y-.14,z),Vector3(low_end+.05,YARD_Y+.05,z),.10,RAIL_DARK)
		bar(Vector3(HIGH_X-.02,TOP_Y-.14,z),Vector3(turn_x+.05,DECK_Y-.10,z),.10,RAIL_DARK)
	# 바깥쪽 난간. 참과 복도, 두 계단이 한 줄로 이어진다.
	var line := [Vector2(-.80,TOP_Y),Vector2(HIGH_X,TOP_Y),Vector2(turn_x,DECK_Y+.10),Vector2(LOW_X,DECK_Y),Vector2(low_end,YARD_Y+.12)]
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		for h: float in [.12,.98]:
			bar(Vector3(a.x,a.y+h,EDGE_Z),Vector3(c.x,c.y+h,EDGE_Z),.045,RAIL_DARK)
		var count := int((c.x-a.x)/.14)
		for k in count:
			var t := (k+.5)/count
			b(lerpf(a.x,c.x,t),lerpf(a.y,c.y,t)+.55,EDGE_Z,.016,.86,.016,RAIL_DARK)
	b(low_end,YARD_Y+.55,EDGE_Z,.06,1.1,.06,RAIL_DARK)
	# 벽 쪽 손잡이
	bar(Vector3(LOW_X+.1,DECK_Y+.80,.09),Vector3(low_end-.35,YARD_Y+1.10,.09),.04,"7b6a58")
	bar(Vector3(HIGH_X,TOP_Y+.82,.09),Vector3(turn_x,DECK_Y+.92,.09),.04,"7b6a58")
	# 기둥
	for x: float in [turn_x+.05,6.0,7.8,LOW_X-.05]:
		b(x,(YARD_Y+14.40)*.5,EDGE_Z+.05,.08,14.40-YARD_Y,.08,RAIL_DARK)
	for x: float in [HIGH_X-.05,2.55]:
		var top := TOP_Y-.1 if x<1. else 12.95
		b(x,(YARD_Y+top)*.5,EDGE_Z+.02,.08,top-YARD_Y,.08,RAIL_DARK)
	# 복도 위의 골판 지붕
	b((turn_x+LOW_X)*.5+.12,14.42,.78,LOW_X-turn_x+.35,.05,1.66,"6#7a7d7b")
	b((turn_x+LOW_X)*.5+.12,14.36,1.55,LOW_X-turn_x+.35,.09,.05,RAIL_DARK)
	b(6.1,14.30,.42,.62,.06,.13,"dfe0d6")
	# 2층 문 둘과 창
	for x: float in [5.15,7.25]:
		b(x,DECK_Y+1.00,.06,.90,2.0,.06,"5c5148")
		b(x,DECK_Y+1.42,.095,.52,.62,.02,"8f9a94")
		b(x+.33,DECK_Y+.98,.105,.04,.12,.04,"b9bbb5")
		b(x,DECK_Y+2.12,.10,1.0,.05,.18,"6b6f6d")
		hang("meter_dial",x-.72,DECK_Y+1.55,.06)
		hang("umbrella",x+.62,DECK_Y,.06)
	# 난간 바깥 받침대에 건 빨래
	for x: float in [4.7,6.95,9.2]:
		bar(Vector3(x,13.62,EDGE_Z+.02),Vector3(x,13.62,EDGE_Z+.42),.03,"8b8c86")
	bar(Vector3(4.5,13.60,EDGE_Z+.36),Vector3(9.4,13.60,EDGE_Z+.36),.03,"b9bbb5")
	hang("hang_sheet",5.5,13.60,EDGE_Z+.36)
	hang("hang_shirts",7.1,13.60,EDGE_Z+.36)
	hang("hang_towels",8.5,13.60,EDGE_Z+.36)
	# 아래층 문과 복도 밑에 둔 물건
	for x: float in [2.2,5.0]:
		b(x,YARD_Y+1.0,.05,.84,2.0,.05,"5c5148")
		b(x,YARD_Y+1.42,.085,.50,.60,.02,"8f9a94")
		hang("meter_dial",x+.75,10.3,.06)
	hang("ac_blocks",6.35,YARD_Y,.12)
	hang("ac_round",6.35,YARD_Y+.075,.12,"e8dfc8")
	hang("bike_city",8.2,YARD_Y,.75,"4a6a7a")
	hang("crate",3.5,YARD_Y,.40)
	hang("crate_empty",3.5,YARD_Y+.31,.40)
	# 빈터 남쪽 끝, 선로로 떨어지는 석축 위의 낮은 쇠관 난간
	for i in 6:
		b(14.62,YARD_Y+.45,-.10+i*.72,.05,1.0,.05,"8c8b84")
	for h: float in [.45,.93]:
		bar(Vector3(14.62,YARD_Y+h,-.12),Vector3(14.62,YARD_Y+h,3.52),.045,"9a9992")
	close("ApartmentStair_")

# 검은 널벽 이층집 두 채. 동쪽 채가 한 단 뒤로 물러나 높다.
func timber_row() -> void:
	frame(Vector3(323.75,0,-159.95),Vector3(17.35,0,-8.85)/19.477)
	for item: Array in [[.15,10.9,0.,13.0,14.75],[11.2,19.3,-.9,13.5,15.2]]:
		var x0: float = item[0]
		var x1: float = item[1]
		var z: float = item[2]
		var eave: float = item[3]
		prism([at(x0,z),at(x1,z),at(x1,-6.1),at(x0,-6.1)],6.6,eave,BLACK_WOOD)
		ridge_roof(x0-.35,x1+.35,z+.75,-6.7,eave,item[4],TILE if x0<5. else "36465a",ROOF_RIB if x0<5. else "43556b")
		for x: float in [x0+.06,x1-.06]:
			for k in 5:
				var t := (k+.5)/5.
				b(x,lerpf(eave,item[4]-.08,t),(z-6.1)*.5,.10,.37,(z+6.1)*(1.-t),BLACK_PLAIN)
		b((x0+x1)*.5,7.35,z+.06,x1-x0,.5,.16,"s#77736a")
		# 아래층 처마와 위층 난간
		shed_roof(x0-.2,x1+.2,z+1.15,z,9.95,10.4,TILE,ROOF_RIB)
		var long := x1-x0
		var bays := int(long/2.6)
		for i in bays:
			var x := x0+long*(i+.5)/bays
			sash(x,10.95,12.55,long/bays-.75,z+.03,4 if i%2 else 3,["8f8a7e","b7b8b2"][i%2],["9ba29d","7d8683","b2b0a4"][i%3])
			sash(x,7.95,9.65,long/bays-.9,z+.03,4,"6b5a4a",["8f9893","6f7774"][i%2])
			b(x-long/bays*.5+.18,11.2,z+.10,.12,4.6,.12,"423832")
		for y: float in [10.72,11.22]:
			b((x0+x1)*.5,y,z+.62,long-.3,.05,.05,"4a3d34")
		for i in int(long/.19):
			b(x0+.2+i*.19,10.95,z+.62,.028,.56,.028,"4a3d34")
		b((x0+x1)*.5,10.62,z+.36,long-.2,.07,.62,"4a3d34")
		b((x0+x1)*.5,eave-.10,z+.72,long+.6,.10,.10,"4a3c34")
		pipe_at([Vector3(x0+.1,eave-.15,z+.66),Vector3(x0+.1,10.5,z+.16),Vector3(x0+.1,7.4,z+.16)],.04,"6d6a63")
	hang("ac_round",3.9,7.50,.32)
	hang("ac_slat",15.2,7.50,-.55)
	hang("hang_sheet",8.6,12.0,.75)
	close("TimberRow_")

# 벽돌 기단의 작은 단층 박공집
func cottage() -> void:
	frame(Vector3(337.25,0,-156.1),Vector3(7.3,0,-3.5)/8.096)
	const W := 6.9
	const DEEP := 7.4
	const EAVE := 10.35
	const PEAK := 12.35
	prism([at(0,0),at(W,0),at(W,-DEEP),at(0,-DEEP)],6.6,EAVE,COTTAGE)
	b(W*.5,8.0,.04,W+.06,1.25,.10,BRICK_BASE)
	for side: float in [-.03,W+.03]:
		b(side,8.35,-DEEP*.5,.08,1.95,DEEP,BRICK_BASE)
	for i in 16:
		for x: float in [-.075,W+.075]:
			b(x,7.45+i*.115,-DEEP*.5,.012,.014,DEEP,"6d4235")
	for k in 8:
		var t := (k+.5)/8.
		b(W*.5,lerpf(EAVE,PEAK,t),-.04,W*(1.-t)+.10,(PEAK-EAVE)/8.+.01,.10,COTTAGE)
		b(W*.5,lerpf(EAVE,PEAK,t),-DEEP+.05,W*(1.-t),(PEAK-EAVE)/8.+.01,.10,COTTAGE)
	gable_roof(W*.5,W*.5,PEAK,EAVE,-DEEP-.35,.55,"3f4a45","6b5a49")
	b(W*.5,11.55,.03,.7,.42,.05,"7d7a70")
	b(W*.5,9.35,.05,3.6,1.75,.06,"5a5148")
	sash(W*.5,8.55,10.15,3.4,.09,4,"8f8a7e","a4aaa3")
	b(W*.5,10.42,.30,4.0,.08,.70,"4a4e4c")
	for i in 21:
		b(W*.5-1.8+i*.18,8.55,.62,.02,.62,.02,"b9bbb5")
	for y: float in [8.26,8.86]:
		b(W*.5,y,.62,3.7,.04,.04,"b9bbb5")
	sash(.85,8.9,9.8,.8,.09,2,"8f8a7e","8d9791")
	hang("gas_pair",W-.6,7.35,.40)
	b(3.6,7.28,1.3,8.2,.22,2.6,"s#77736a")
	close("Cottage_")

# 선로 가의 어두운 석축. 콘크리트 블록 옹벽(AvenueCorner.gd) 동쪽 끝에서 이어진다.
func bank_foot() -> void:
	var walk := preload("res://world/districts/east/RailWalk.gd")
	var o: Vector2 = walk.ORIGIN
	var u: Vector2 = walk.AXIS
	var n := Vector2(-u.y,u.x)
	var line := []
	for i in 14:
		var t := lerpf(33.2,65.,i/13.)
		line.append(o+u*t+n*(18.55+.10*sin(i*1.7)))
	var top_at := func(p: Vector2) -> float:
		var t: float = (p-o).dot(u)
		return lerpf(8.35,7.05,smoothstep(39.,47.,t))+.10*sin(t*1.3)
	stones(line,func(_p: Vector2) -> float: return 4.95,top_at,1.,.10,"")
	for i in 13:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var high: float = minf(top_at.call(a),top_at.call(c))
		prism([a,a+n*2.7,c+n*2.7,c],4.4,high+.05,"s#5d5745")
	# 석축 위로 넘쳐 자란 덤불
	var border := preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in 46:
		var t := 33.6+i*.69
		var p := o+u*t+n*(18.75+.35*sin(i*2.3))
		plant(border,Vector3(p.x,float(top_at.call(p))-.05,-p.y),1.25+.45*sin(i*1.9))

# 참배 돌계단 동쪽 낮은 담의 바깥면을 덮는 담쟁이. 빈터에서 맨 콘크리트만 보이던 자리다.
# 점은 담 바깥 윗모서리(동, 높이, 남)로, ShrineSteps.gd parapet과 같은 디딤돌 끝에서 얻었다.
const IVY_EDGE := [Vector3(302.32,7.69,-143.05),Vector3(301.45,8.71,-144.84),Vector3(300.23,9.73,-147.37),Vector3(299.27,10.75,-149.36),Vector3(298.45,11.77,-151.05),Vector3(297.67,12.78,-152.66)]
# 담을 따라 잰 자리, 폭, 늘어지는 길이
const IVY := [[1.2,1.1,.5],[3.1,1.9,.85],[5.0,.8,.55],[6.6,2.3,1.05],[8.7,1.2,.7],[10.2,1.3,1.0]]

func stair_ivy() -> void:
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	ivy.name = "StairIvy"
	add_child(ivy)
	var rng: RandomNumberGenerator = ivy.leaves.rng
	rng.seed = 16473
	var from := 0.
	for i in range(1,IVY_EDGE.size()):
		var a: Vector3 = IVY_EDGE[i-1]
		var c: Vector3 = IVY_EDGE[i]
		var along := (a-c)*Vector3(1,0,1)
		var width := along.length()
		along = along.normalized()
		# x는 담을 따라, z는 바깥(빈터 쪽)
		var axes := Basis(along,Vector3.UP,along.cross(Vector3.UP))
		if axes.z.x<0.:
			axes = Basis(-along,Vector3.UP,-axes.z)
		var count := ceili(width/.10)
		for k in count:
			var t := (k+.5)/count
			for patch: Array in IVY:
				var u: float = absf(from+t*width-patch[0])*2./patch[1]
				if u<1.:
					ivy.tendril(ivy,a.lerp(c,t)-Vector3.UP*.02,patch[2]*(1.-.65*u*u)*rng.randf_range(.5,1.25),rng.randf()*TAU,true,axes)
		from += width
	ivy.finish_bank()
