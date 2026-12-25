extends "res://world/districts/west/ParkRow.gd"
## N365. 돌계단 어귀의 흰 3층집과 그 서쪽 낮은 가게 세 채, 거친 회벽 4층의 옆벽.
## 옛 집은 tools/world/step_corner.py가 걷는다. 앞면은 남쪽을 보고, 뒤쪽 깊이와 차고 안은 추정이다.
const LEFT := 45.03
const BASE := 2.65
const LINE := -25.42
const COATS := {
	"lime_white":["dirty_plaster",2.8,"e9e9e6","f6f6f4",Vector2(.14,.42),.08,"f0f0ed"],
	"gable_grey":["dirty_plaster",2.2,"bdbab0","dad8ce",Vector2(.14,.42),.26,"cbc8be"],
	"foot_grey":["worn_cement",1.4,"827d72","a8a294",Vector2(.09,.26),.4,"958f82"],
	"pale_pink":["spray_mortar",2.6,"c5a797","d6bcad",Vector2(.14,.36),.36,"cfb3a3",.3],
	"cream_front":["spray_mortar",2.4,"b9ae95","d2c9b2",Vector2(.14,.36),.5,"c7bda5",.35],
	"blue_plate":["worn_cement",.9,"8a765c","a2c0cc",Vector2(.05,.15),.3,"98b5c1"],
	"yard_grey":["worn_cement",2.2,"55544f","76746e",Vector2(.09,.26),.6,"74716a"],
	"bank_soil":["dirty_plaster",1.2,"4b4334","6e634d",Vector2(.14,.42),.6,"5c5240"],
	"stair_grey":["worn_cement",1.5,"6b665a","989181",Vector2(.09,.26),.7,"85806f"]}

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const STEP_CORNER_GRAINS := {"cement":["a7a396"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(STEP_CORNER_GRAINS,tint)
	if grained:
		return grained
	if COATS.has(tint):
		return wall_coat(COATS[tint])
	return super.part_material(tint)

func build(edges: PackedVector2Array,wood: Texture2D) -> void:
	name = "StepCorner"
	timber = wood
	load_type()
	add_child(gear)
	white_front()
	white_side()
	garage()
	noodle_shop()
	cream_shop()
	pink_shop()
	tower_side()
	stone_steps()
	finish_parts()
	finish_tubes(pipes,14)
	gear.finish()
	# 문 앞 화분과 푸른 철판, 우편함 진열대와 돌계단 어귀를 피해 걷는다.
	for line: Array in [[-11.9,-7.5,.12],[-7.4,-3.5,.34],[-3.4,.0,.36],[.0,4.05,.06]]:
		edges.append(Vector2(LEFT+line[0],LINE+line[2]))
		edges.append(Vector2(LEFT+line[1],LINE+line[2]))

func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(LEFT+x,BASE+y,LINE+z)

## 흰 집의 골목 쪽 벽에 붙인 상자. deep 은 앞면에서 안쪽으로 잰 거리, out 은 벽에서 나온 거리다.
func flank(d0: float,d1: float,y0: float,y1: float,o0: float,o1: float,tint: String) -> void:
	block(4.0+o0,4.0+o1,y0,y1,-d1,-d0,tint)

func white_front() -> void:
	const W := "lime_white"
	const FRAME := "a9aca8"
	block(.0,3.86,2.77,9.44,-.30,.0,W)
	block(-.03,4.03,9.44,9.52,-8.24,.04,"a7a396")
	# 왼쪽 벽과 작은 구멍, 가운데 기둥
	block(.0,.59,-.1,2.77,-.28,.0,W)
	block(.59,1.22,-.1,.59,-.28,.0,W)
	block(.59,1.22,1.98,2.60,-.28,-.08,W)
	block(1.22,1.60,-.1,2.77,-.28,.0,W)
	block(.0,1.60,-.12,.42,.0,.014,"foot_grey")
	block(3.57,4.0,.62,2.77,-.40,.0,W)
	block(3.55,4.02,-.2,.62,-.42,.02,"foot_grey")
	for y0: float in [4.03,7.13]:
		# 위에 좁은 살창을 얹은 네 짝 창과 낮은 쇠난간
		block(.76,3.27,y0-.08,y0+1.90,-.12,-.02,"3c3f3f")
		for i in 4:
			var a: float = [.81,1.28,1.95,2.62][i]
			var b: float = [1.28,1.95,2.62,3.22][i]
			block(a+.02,b-.02,y0+.02,y0+1.34,-.02,.0,"8f8d84" if i in [1,2] else "7f8b90")
			block(a+.02,b-.02,y0+1.42,y0+1.80,-.02,.0,"8a8f8c" if i%2 else "747d80")
			block(a-.022,a+.022,y0,y0+1.84,-.02,.035,FRAME)
			if i in [1,2] or y0<5.:
				for k in 7:
					var x := lerpf(a+.05,b-.05,(k+.5)/7.)
					block(x-.026,x+.026,y0+.05,y0+1.32,.0,.006+.004*(k%2),["c3beb0","b2ad9f","cbc6b9"][(k+i)%3])
		block(3.20,3.244,y0,y0+1.84,-.02,.035,FRAME)
		for y: float in [y0,y0+1.38,y0+1.83]:
			block(.79,3.24,y-.022,y+.022,-.02,.04,FRAME)
		block(.62,3.38,y0-.16,y0-.09,-.02,.24,"6f6c66")
		balustrade(.60,3.40,y0-.05,y0+.46,.21,.155,"4a4a4a")
		for x: float in [.60,3.40]:
			block(x-.014,x+.014,y0+.44,y0+.47,.0,.22,"4a4a4a")
	# 벽에 눌러앉은 금과 고친 자국
	for row: Array in [[.2,3.05,1.9,3.12],[1.9,3.12,3.4,2.95],[2.4,3.45,2.5,3.05],[.9,6.55,2.2,6.62]]:
		span(at(row[0],row[1],.001),at(row[2],row[3],.001),.006,.004,"b7b2a6")

func white_side() -> void:
	const G := "gable_grey"
	flank(.0,8.2,2.70,9.44,-3.85,.0,G)
	flank(.42,8.2,-.2,2.70,-.16,.0,G)
	block(.0,3.84,-.2,2.70,-8.2,-3.0,G)
	block(.0,.15,-.2,2.77,-3.0,-.28,"lime_white")
	# 층마다 두른 시멘트 띠와 세로 이음
	for y: float in [2.80,5.98,9.05]:
		flank(.0,8.2,y-.05,y+.05,.0,.05,"b3afa3")
	for d: float in [2.02,4.05,6.2]:
		flank(d-.012,d+.012,2.85,9.0,-.002,.004,"aaa69a")
	# 창. 앞쪽 둘은 바깥에 낮은 난간이 있다.
	for row: Array in [[2.30,3.20,7.10,8.50,true],[2.30,3.15,4.20,5.50,false],[4.40,6.00,7.35,8.35,true],[5.25,6.70,4.45,5.30,false],[.78,1.66,1.42,2.36,false]]:
		flank(row[0]-.05,row[1]+.05,row[2]-.05,row[3]+.05,-.05,.012,"5a5c5a")
		var mid: float = (row[0]+row[1])*.5
		flank(row[0],mid,row[2],row[3],.012,.02,"6d7d80")
		flank(mid,row[1],row[2],row[3],.012,.028,"556367")
		flank(mid-.02,mid+.02,row[2],row[3],.012,.045,"a9aca8")
		flank(row[0]-.10,row[1]+.10,row[3]+.05,row[3]+.11,.0,.16,"8d8674")
		flank(row[0]-.08,row[1]+.08,row[2]-.11,row[2]-.05,.0,.10,"8d8674")
		if row[4]:
			for y: float in [row[2],row[2]+.42]:
				flank(row[0]-.08,row[1]+.08,y-.015,y+.015,.17,.20,"4a4a4a")
			for k in ceili((row[1]-row[0]+.16)/.14):
				flank(row[0]-.07+.14*k,row[0]-.052+.14*k,row[2],row[2]+.42,.175,.193,"4a4a4a")
	for k in 5:
		flank(.80,1.64,1.44+.062*k,1.49+.062*k,.03,.036,"a9b8ad")
	# 물받이 관과 전깃줄 관, 계량기
	gear.pipe([at(4.07,9.2,-.18),at(4.07,.50,-.18),at(4.14,.40,-.12)],.040,"d2cfc4")
	gear.pipe([at(4.05,6.0,-.50),at(4.05,5.4,-.44),at(4.05,3.4,-.44),at(4.05,2.9,-.30),at(3.7,2.70,.04),at(2.9,2.72,.05)],.026,"c9c5b6")
	gear.pipe([at(4.05,6.9,-.92),at(4.05,3.45,-.92)],.020,"bdb8a8")
	gear.pipe([at(4.05,2.62,-.55),at(4.05,.45,-.55)],.018,"bdb8a8")
	gear.pipe([at(4.08,9.3,-8.0),at(4.08,.6,-8.0)],.045,"4b5a66")
	for k in 4:
		gear.pipe([at(4.05,2.98-.07*k,-1.05),at(4.06,2.86-.055*k,-3.2),at(4.05,2.84-.05*k,-6.4)],.014,"4c4a45")
	flank(.54,1.04,3.0,3.32,.0,.16,"8f8d84")
	flank(.30,.58,2.60,2.92,.0,.14,"9b978b")
	for row: Array in [[.23,.62,2.10,2.55],[.23,.60,1.62,2.04]]:
		flank(row[0],row[1],row[2],row[3],.0,.17,"8b877b")
		flank(row[0]+.09,row[1]-.09,row[2]+.12,row[3]-.10,.17,.176,"3d4346")
	flank(.62,.84,1.66,1.96,.0,.13,"a3a196")

func garage() -> void:
	# 푸른 철판을 비스듬히 깐 어귀와 하얗게 칠한 안쪽
	block(.15,3.86,.10,.20,-3.0,-.05,"8a8d8a")
	block(.15,3.86,.20,2.77,-3.0,-2.9,"dcdad3")
	# 회색 문은 왼쪽 벽에, 실외기 둘은 안쪽 구석에 있다.
	block(.15,.17,.46,1.94,-2.12,-.92,"6e6c66")
	block(.17,.185,.50,1.90,-2.07,-.97,"9a968c")
	block(.185,.24,1.12,1.18,-1.10,-1.04,"3a3a3a")
	block(.15,3.86,2.72,2.77,-3.0,-.28,"c9c7c0")
	for k in 4:
		var x := 1.36+.62*k
		piece(at(x+.305,.115,.20),Vector3(.60,.018,.72),"blue_plate",Basis(Vector3.RIGHT,.30))
	piece(at(3.95,.03,.42),Vector3(.52,.014,.42),"7f6044",Basis(Vector3.UP,.2))
	gear.put("ac_slat",Transform3D(Basis(Vector3.UP,.25),at(.88,.20,-2.55)))
	gear.put("ac_round",Transform3D(Basis(Vector3.UP,.25),at(.88,1.02,-2.55)))
	block(.40,1.36,.96,1.01,-2.86,-2.25,"8a8a84")
	for x: float in [.44,1.32]:
		pole(x,.2,.98,-2.28,.018,"8a8a84")

func noodle_shop() -> void:
	# 낡은 나무 2층 가게. 흰 간판이 길게 얹혔다.
	block(-3.44,-.22,-.2,5.0,-8.4,-.12,"cream_front")
	block(-.24,.0,-.2,5.14,-.5,.06,"foot_grey")
	block(-3.46,-.20,4.40,4.50,-.1,.42,"5a4636")
	block(-3.40,-.42,4.50,5.10,.30,.38,"dcdad2")
	letter("お食事処  とまり木",at(-1.9,4.80,.386),.30,"33302c")
	block(-3.20,-1.52,2.85,4.22,-.12,-.06,"4a3a2d")
	for i in 3:
		var x := -3.14+.55*i
		block(x,x+.51,2.93,3.72,-.06,-.045,"8d8f86" if i!=1 else "797d77")
		block(x,x+.51,3.80,4.14,-.06,-.045,"6e7470")
		block(x-.03,x+.01,2.88,4.20,-.06,-.01,"58432f")
	block(-3.2,-1.52,3.73,3.79,-.06,-.01,"58432f")
	block(-1.46,-.40,2.90,2.95,-.1,.52,"7a4c33")
	gear.put("ac_round",Transform3D(Basis(),at(-.94,2.95,.22)))
	piece(at(-1.85,2.50,.20),Vector3(3.36,.04,.62),"brown_tin",Basis(Vector3.RIGHT,.22))
	block(-3.46,-.22,2.34,2.44,-.1,.02,"5a4636")
	block(-3.40,-.24,.0,2.36,-.12,-.06,"3f3025")
	# 살창, 무릎벽, 격자 유리문
	block(-3.16,-1.66,1.18,1.92,-.06,-.03,"c0b48f")
	for k in 9:
		block(-3.16+.186*k,-3.13+.186*k,1.18,1.92,-.03,-.005,"4a3728")
	for k in 4:
		block(-3.16,-1.66,1.18+.24*k,1.205+.24*k,-.03,-.008,"4a3728")
	block(-2.30,-1.98,1.12,1.88,-.005,.01,"b98a3c")
	block(-3.20,-1.62,.0,1.12,-.06,.0,"8f8a6c")
	for x0: float in [-1.52,-.90]:
		block(x0,x0+.60,.06,2.02,-.06,-.02,"3a2c21")
		for i in 3:
			for k in 5:
				block(x0+.05+.175*i,x0+.20+.175*i,.42+.31*k,.69+.31*k,-.02,-.012,["4e5650","5d655c","454c48"][(i+k*2)%3])
	block(-.62,-.44,1.18,1.52,-.012,.0,"d8d5c6")
	pole(-.36,.3,3.0,.06,.024,"b9b4a4")
	block(-3.46,-.05,-.12,.05,-.1,.24,"apron")
	for row: Array in [["pot_geranium",-3.05,.16],["pot_jade",-2.62,.20],["pot_shrub",-2.2,.14],["pot_geranium",-1.86,.22],["pot_shrub",-1.18,.24],["pot_geranium",-.82,.20],["pot_aloe",-.50,.26]]:
		gear.put(row[0],Transform3D(Basis(Vector3.UP,row[1]*5.),at(row[1],.05,row[2])))

func cream_shop() -> void:
	block(-7.42,-3.46,-.2,4.42,-7.6,.0,"cream_front")
	block(-7.44,-3.44,4.42,4.50,-7.6,.10,"8d8672")
	sash(-6.75,-5.05,3.05,4.02,.0,["천","7e8a8c","천"],"8f918b")
	balustrade(-6.8,-5.0,2.98,3.36,.18,.12,"8c8f8c")
	block(-5.0,-3.62,2.88,4.02,.36,.44,"d9dad5")
	for x: float in [-4.8,-3.85]:
		block(x-.015,x+.015,3.95,3.98,.0,.36,"6a6a66")
	block(-7.42,-3.46,2.16,2.30,.0,.16,"7b5b45")
	block(-7.20,-3.66,.05,2.14,.0,.03,"3d3027")
	for i in 5:
		var x := -7.14+.70*i
		block(x,x+.64,.62,1.98,.03,.045,["58605a","4c534e","656c63"][i%3])
		block(x,x+.64,.10,.56,.03,.05,"5b4636")
		block(x-.05,x,.05,2.1,.03,.06,"4a3829")
	block(-5.32,-5.16,1.2,1.55,.045,.052,"dcd9cc")
	block(-7.44,-3.44,-.12,.045,.0,.30,"apron")
	for row: Array in [["pot_shrub",-6.7,.2],["pot_geranium",-6.1,.24],["pot_ivy",-5.5,.18],["pot_shrub",-4.7,.2],["pot_jade",-4.2,.24]]:
		gear.put(row[0],Transform3D(Basis(Vector3.UP,row[1]*3.),at(row[1],.045,row[2])))

func pink_shop() -> void:
	block(-11.88,-7.44,2.32,4.46,-7.0,.0,"pale_pink")
	block(-11.88,-7.44,-.2,2.32,-7.0,-.10,"foot_grey")
	block(-11.92,-7.42,4.46,4.54,-7.0,.08,"8a6f60")
	block(-11.90,-11.62,-.1,4.46,-.1,.05,"brown_tin")
	block(-11.88,-7.44,2.18,2.34,-.1,.14,"55504a")
	block(-11.62,-8.36,.03,2.06,-.10,-.05,"slat_c6c5bd")
	block(-11.70,-8.28,2.04,2.18,-.1,.0,"6e6a62")
	for x: float in [-11.64,-8.34]:
		block(x-.05,x+.05,.0,2.06,-.1,.0,"6e6a62")
	block(-8.28,-7.46,.0,2.18,-.10,-.02,"5b5650")
	block(-11.9,-7.44,-.12,.04,-.1,.26,"apron")
	block(-11.9,-7.44,-.03,.034,.26,.62,"worn_plate")

## 거친 회벽 4층의 동쪽 옆벽. 골판 외장과 엑스 자 창살이 낮은 지붕들 위로 드러난다.
func tower_side() -> void:
	const X := 33.12-LEFT
	const TOP := 11.82
	block(X,X+.05,-.2,TOP-.02,-9.98,-.62,"siding_b3a784")
	for d: float in [2.6,5.7]:
		for y: float in [4.9,7.4,9.7]:
			block(X+.05,X+.09,y-.05,y+1.05,-d-1.35,-d+.05,"b9b8ae")
			block(X+.09,X+.10,y,y+1.0,-d-1.30,-d-.67,"6f7d80")
			block(X+.09,X+.105,y,y+1.0,-d-.63,-d,"5c696d")
			for s: float in [-1.,1.]:
				piece(at(X+.12,y+.5,-d-.65),Vector3(.014,.03,1.60),"cfccbf",Basis(Vector3.RIGHT,s*.65))
	gear.pipe([at(X+.12,TOP-.1,-.95),at(X+.12,7.4,-.95),at(X+.12,7.3,-1.3)],.045,"d6d3c8")
	for y: float in [TOP+.40,TOP+.72,TOP+1.08]:
		tube(pipes,at(X-.02,y,-5.3),.02,9.4,"d1d3cf",0.,PI*.5)
	for k in 14:
		pole(X-.02,TOP,TOP+1.10,-.62-.72*k,.022,"d1d3cf")

func stone_steps() -> void:
	const S := "stair_grey"
	const Gate := preload("res://world/districts/west/StepGate.gd")
	const X0 := Gate.LEFT
	const X1 := Gate.RIGHT
	const Z := Gate.FOOT
	const Rise := preload("res://world/districts/west/QuayRise.gd")
	const RISE := Rise.RISE
	const RUN := Rise.RUN
	const COUNT := Rise.COUNT
	# 계단 앞 땅
	for k in 4:
		var x := 4.02+1.16*k
		block(x,x+1.16,-.5,Gate.ground(x+.58),-2.9,-.30,"yard_grey")
	block(4.02,8.66,-.5,.03,-8.6,-2.8,"yard_grey")
	# 계단 왼쪽의 돌 축대와 그 위 비탈, 오른쪽 사무실 쪽 좁은 흙
	block(4.02,6.36,-.2,2.05,-3.3,-2.95,"tile_7d7666")
	var bank := Vector2(7.1,3.55)
	var lean := Basis(Vector3.RIGHT,bank.angle())
	piece(at(5.19,2.02+bank.y*.5,-3.28-bank.x*.5)-lean.y*.7,Vector3(2.34,1.4,bank.length()),"bank_soil",lean)
	for k in 4:
		block(4.02,6.36,-.2,1.1+.88*k,-10.38,-3.3-1.76*k,"bank_soil")
	block(8.26,8.66,-.2,.9,-3.7,-2.5,"bank_soil")
	for k in 6:
		block(8.26,8.66,-.2,1.1+.76*k,-4.82-1.12*k,-3.7-1.12*k,"bank_soil")
	# 비탈을 덮은 마른 덤불과 조릿대. 아래쪽은 낮게, 위로 갈수록 우거진다.
	const BUSH := ["hill_dry_bush","lane_sasa_clump","hill_dry_bush","hill_red_bush","lane_sasa_clump"]
	for i in 30:
		var run := .25+6.5*(i/30.)
		var x := 4.32+1.52*fposmod(i*.618,1.)
		var size := .62+.42*run/6.5+.12*sin(i*2.3)
		gear.put(BUSH[i%5],Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*size),at(x,2.0+.5*run,-3.28-run)))
	# 어귀의 두 돌기둥
	for x: float in [6.34,8.32]:
		block(x-.20,x+.20,.0,2.36,Z-.34,Z+.04,S)
		block(x-.24,x+.24,2.36,2.45,Z-.38,Z+.08,"8f897b")
		block(x-.16,x+.16,2.45,2.51,Z-.30,Z+.0,"8f897b")
	for k in COUNT:
		var y := .58+RISE*k
		var z := Z-RUN*k
		block(X0-.04,X1+.12,-.2,y,z-RUN,z,S)
		block(X0-.04,X1+.12,y-.028,y+.004,z-.05,z+.018,"a29b8b")
	# 돌기둥 앞의 낮은 단
	block(6.1,8.6,-.1,.40,Z-.1,Z+.36,S)
	block(5.9,8.62,-.2,.205,Z-.1,Z+.86,"foot_grey")
	var slope := atan2(RISE,RUN)
	var long := Vector2(RISE,RUN).length()*(COUNT-1)
	for x: float in [X0-.14,X1+.22]:
		var turn := Basis(Vector3.RIGHT,slope)
		var mid := at(x,.58+RISE*(COUNT-1)*.5+.10,Z-.3-RUN*(COUNT-1)*.5)
		piece(mid,Vector3(.18,1.0,long),S,turn)
		piece(mid+turn*Vector3(0,.53,0),Vector3(.25,.07,long),"8f897b",turn)
	block(8.22,8.42,1.30,1.86,Z+.04,Z+.055,"3a4a78")
	block(8.25,8.39,1.34,1.82,Z+.055,Z+.06,"d8d8d0")
	# 노란 안내판과 푸른 천을 씌운 벽돌
	block(6.70,7.22,.92,1.40,Z+.16,Z+.18,"a5823a")
	block(6.76,6.94,1.08,1.24,Z+.18,Z+.186,"3a3f3a")
	block(7.00,7.14,1.16,1.34,Z+.18,Z+.186,"c9c6b8")
	for x: float in [6.72,7.20]:
		pole(x,.40,1.42,Z+.15,.012,"6a5a3a")
		block(x-.09,x+.09,.40,.52,Z+.08,Z+.24,"4a5f8c")
	# 사진엽서를 끼운 나무 진열대. 칸이 서로 엇갈린다.
	piece(at(5.52,2.08,Z-.06),Vector3(.98,.035,.62),"6e6a5d",Basis(Vector3.RIGHT,.12))
	const CARDS := ["4d5f86","b9b4a4","66789c","8c6a55","43587f","8b989b","a59c86","55697f"]
	for i in 2:
		for k in 4:
			var x := 5.10+.44*i
			var y := .52+.36*k+(.08 if i else .0)
			block(x-.02,x+.40,y-.02,y+.32,Z-.10,Z+.02,"4b3527")
			block(x+.02,x+.36,y+.02,y+.28,Z+.02,Z+.026,"d2cec0")
			for j in 2:
				block(x+.035+.165*j,x+.175+.165*j,y+.04,y+.26,Z+.026,Z+.03,CARDS[(i*3+k*2+j*5)%8])
	for x: float in [5.10,5.94]:
		pole(x,-.1,2.05,Z-.06,.022,"5b5a55")
	# 녹슨 강관 기둥과 삭은 애자
	pole(5.34,-.1,4.6,-.56,.042,"8a6a50")
	pole(5.34,3.0,4.62,-.56,.044,"8f4a2c")
	for k in 3:
		pole(5.34,4.10+.13*k,4.14+.13*k,-.56,.085,"8f4a2c")
	# 전봇대 밑의 노랑 검정 세로줄 띠
	for k in 20:
		var turn := Basis(Vector3.UP,TAU*k/20.)
		piece(at(5.14,.92,.13)+turn*Vector3(0,0,.160),Vector3(.052,.56,.012),"c39a2b" if k%2 else "2b2a27",turn)
	# 돌계단 앞 흙에 돋은 풀
	for i in 34:
		var near := i%3==0
		var x := 5.42+.058*i+.09*sin(i*2.7) if not near else 5.0+.055*i+.12*sin(i*4.1)
		var z := -1.62+.30*sin(i*1.3) if not near else -.95+.27*sin(i*2.1)
		gear.put("lane_tuft",Transform3D(Basis(Vector3.UP,i*1.9).scaled(Vector3.ONE*(.62+.13*(i%4))),at(x,Gate.ground(x),z)))
