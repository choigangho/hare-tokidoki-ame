extends "res://world/districts/east/PassClimb.gd"
## 신사 위 사거리 서쪽 참의 갈림길. N012·N010 사진에서 읽었다. 높이와 집의 뒷면은 추정이다.
## 블록 옹벽 위에 주황 발을 친 이층집, 돌계단 동쪽에 갈색 골함석 울타리와 모임지붕집, 남쪽은 난간 아래로 낮은 기와지붕과 바다가 보인다.
## 담의 줄은 tools/world/shrine_fork.py와 같다.
const BLOCK_LINE := [Vector2(282.25,271.0),Vector2(280.7,270.55),Vector2(278.65,269.5),Vector2(276.7,267.6),Vector2(275.,265.7),Vector2(273.2,263.6),Vector2(271.,262.4),Vector2(268.3,263.5),Vector2(267.05,263.95),Vector2(266.9,265.6)]
const BLOCK_HIGH := [38.75,38.85,38.90,38.92,38.95,38.95,38.95,39.0,39.15,39.5]
## 돌계단 동쪽에서 사거리 쪽으로 단단이 내려가는 블록담
const STEP_LINE := [Vector2(284.52,272.9),Vector2(284.6,270.6),Vector2(286.2,268.75),Vector2(288.0,267.5),Vector2(290.0,266.95),Vector2(292.8,265.05)]
const STEP_HIGH := [38.75,38.05,37.25,36.35,35.3]
const STEP_LOW := [36.5,35.9,35.0,33.9,32.4]
## 남쪽 낭떠러지의 흰 난간이 선 턱의 윗면
const RAIL := [Vector3(281.2,36.70,-265.85),Vector3(282.9,36.62,-266.75),Vector3(284.4,36.55,-267.05),Vector3(285.75,35.25,-265.75),Vector3(287.1,35.05,-264.92),Vector3(289.1,33.95,-264.25),Vector3(289.85,33.80,-263.85),Vector3(291.5,32.90,-262.95),Vector3(293.1,32.05,-262.1)]
const ShrineMarks := preload("res://world/districts/east/ShrineMarks.gd")
const WornSteps := preload("res://world/districts/east/WornSteps.gd")
const DARK_WOOD := "w#3f2f26"

func build_fork(village: Node3D,height: Callable) -> void:
	start(village,height,"ForkGear",1200)
	worn_steps()
	block_bank()
	close("ForkBank_")
	east_side()
	close("ForkEast_")
	blind_house()
	close("ForkBlind_")
	back_yard()
	close("ForkYard_")
	hut()
	close("ForkBrown_")
	roofs_below()
	close("ForkLow_")
	wall = Transform3D.IDENTITY
	seams()
	tar_band(height)
	guard_pipes()
	fork_green()
	finish_cards("ForkLeaves",70.)
	finish_masses("ForkGreen")
	finish_sprigs("ForkSprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("ForkSmall_")
	ShrineMarks.build(self,height,BIG_STONES,BIG_TOP)

func block_skin(tint: String) -> StandardMaterial3D:
	return gen("p_split_block",1.6,true,tint)

# --- 닳은 계단 --------------------------------------------------------------

func worn_steps() -> void:
	var steps := WornSteps.new(41)
	steps.grime = .5
	# 북쪽 능선으로 오르는 돌계단(shrine_rise.py)
	steps.run([Vector2(284.30,269.42),Vector2(282.53,269.16)],36.61,[
		[Vector2(284.37,270.06),Vector2(282.53,269.88),0,36.64],[Vector2(284.20,273.68),Vector2(282.32,273.04),9,38.17],
		[Vector2(282.14,277.47),Vector2(280.32,276.47),9,39.72],[Vector2(281.49,278.68),Vector2(279.66,277.68),3,40.27],
		[Vector2(280.46,280.58),Vector2(278.59,279.62),2,40.54],[Vector2(279.91,281.66),Vector2(278.03,280.72),0,40.59],
		[Vector2(278.04,285.77),Vector2(276.09,284.91),18,43.75],[Vector2(277.73,286.46),Vector2(275.78,285.60),0,43.75]])
	# 사거리로 내려가는 부채꼴 계단(four_steps.py의 west)
	steps.run([Vector2(295.45,265.21),Vector2(295.45,263.24)],31.74,[
		[Vector2(293.18,264.35),Vector2(293.18,262.16),0,31.97],[Vector2(290.72,266.02),Vector2(289.73,263.96),11,33.91],
		[Vector2(289.91,266.35),Vector2(289.03,264.36),0,33.95],[Vector2(288.09,266.93),Vector2(287.04,265.02),7,35.08],
		[Vector2(286.76,267.88),Vector2(285.68,265.86),0,35.18],[Vector2(284.30,269.42),Vector2(284.30,267.16),8,36.55],
		[Vector2(283.1,269.32),Vector2(283.1,267.24),0,36.61]])
	# 사거리 참과 남쪽 신사 뒷길, 동쪽과 북쪽으로 갈라지는 계단
	steps.run([Vector2(297.85,263.24),Vector2(295.45,263.24)],31.74,[[Vector2(297.85,265.21),Vector2(295.45,265.21),0,31.74]])
	steps.run([Vector2(295.45,263.24),Vector2(297.85,263.24)],31.74,[
		[Vector2(298.29,259.06),Vector2(300.64,259.06),24,27.55],[Vector2(298.58,258.55),Vector2(300.86,258.55),0,27.55],
		[Vector2(299.28,256.73),Vector2(301.40,256.73),7,26.43]])
	steps.run([Vector2(297.85,263.24),Vector2(297.85,265.21)],31.74,[
		[Vector2(298.51,263.73),Vector2(298.51,265.77),0,31.74],[Vector2(301.44,266.05),Vector2(301.44,268.35),8,30.46],
		[Vector2(302.82,267.34),Vector2(301.56,268.89),0,30.32]])
	steps.run([Vector2(297.85,265.21),Vector2(295.45,265.21)],31.74,[[Vector2(296.59,267.99),Vector2(294.5,267.99),10,33.34]])
	var node := MeshInstance3D.new()
	node.name = "ForkWornSteps"
	node.mesh = steps.mesh()
	var skin := gen("p_conc_pebbled",1.2,true)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.2
	skin.albedo_color = Color(.74,.74,.72)
	node.material_override = skin
	add_child(node)

# --- 서쪽 옹벽 --------------------------------------------------------------

func block_bank() -> void:
	var low := BLOCK_LINE.map(func(p: Vector2) -> float: return up_y(p.x)-.4)
	var face := CarvedWall.new(BLOCK_LINE,low,BLOCK_HIGH,1.,.16,31,.62)
	face.tones = ["a6a294","9c988b","aea998","928f84","a19c8c","989587"]
	face.mud = Color(.30,.29,.25)
	face.backing()
	face.drip = .5
	face.courses(.405,.20,.006,.016)
	face_up(face,"ForkBlocks")
	for i in BLOCK_LINE.size()-1:
		var a: Vector2 = BLOCK_LINE[i]
		var c: Vector2 = BLOCK_LINE[i+1]
		var n := Vector2((c-a).y,-(c-a).x).normalized()
		span(Vector3(a.x+n.x*.1,BLOCK_HIGH[i]+.05,-a.y-n.y*.1),Vector3(c.x+n.x*.1,BLOCK_HIGH[i+1]+.05,-c.y-n.y*.1),.34,.12,"s#706c61")
	# 옹벽 위로 비스듬히 오르는 콘크리트와 집터
	var up := [Vector2(281.55,273.45),Vector2(281.19,273.82),Vector2(278.9,272.3),Vector2(276.61,270.77),Vector2(274.2,268.9),Vector2(271.6,267.0),Vector2(269.2,266.0),Vector2(267.9,265.4),Vector2(267.4,265.8),Vector2(267.3,265.9)]
	var cells := []
	for i in BLOCK_LINE.size()-1:
		var q := [BLOCK_LINE[i],BLOCK_LINE[i+1],up[i+1],up[i]]
		cells.append([[Vector3(q[0].x,BLOCK_HIGH[i]+.02,-q[0].y),Vector3(q[1].x,BLOCK_HIGH[i+1]+.02,-q[1].y),Vector3(q[2].x,39.75,-q[2].y),Vector3(q[3].x,39.75,-q[3].y)],q])
	sheet(cells,gen("p_conc_rough",2.6,true,"bdb6a4"),"ForkSlope")
	# 집과 뒷마당이 앉는 단. 가장자리는 이웃 땅속까지 내린다.
	prism([Vector2(281.2,273.8),Vector2(276.61,270.77),Vector2(271.6,267.0),Vector2(267.4,265.3),Vector2(261.9,274.2),Vector2(268.9,279.3),Vector2(275.8,283.6),Vector2(277.9,278.9)],34.5,39.76,"s#7b7768")
	# 돌계단 서쪽에 쌓은 누런 막돌담과 그 위를 채운 흙
	var rise := [Vector2(282.38,270.7),Vector2(282.24,273.0),Vector2(281.35,274.75),Vector2(280.75,275.85)]
	var rise_high := [38.75,39.45,39.95,40.2]
	var stones := CarvedWall.new(rise,[36.4,37.5,38.6,39.2],rise_high,-1.,.10,47,.32)
	stones.tones = ["cdb993","bfab88","d2c19f","b3a58c","c4b394","aba08c"]
	stones.backing()
	stones.fill(.36,[],.010,.060)
	face_up(stones,"ForkRise")
	var hold := [Vector2(281.5,271.0),Vector2(281.0,273.7),Vector2(280.45,274.75),Vector2(280.0,275.6)]
	var hold_high := [38.85,39.72,39.76,39.95]
	var fill := []
	for i in 3:
		var q := [rise[i],rise[i+1],hold[i+1],hold[i]]
		fill.append([[Vector3(q[0].x,rise_high[i]+.01,-q[0].y),Vector3(q[1].x,rise_high[i+1]+.01,-q[1].y),Vector3(q[2].x,hold_high[i+1],-q[2].y),Vector3(q[3].x,hold_high[i],-q[3].y)],q])
	sheet(fill,bright("p_soil_weedy",2.2,Color(.95,1.15,.75)),"ForkRiseSoil")

# --- 돌계단 동쪽 ------------------------------------------------------------

func east_side() -> void:
	# 갈색 골함석 울타리
	var line := [Vector2(283.95,272.9),Vector2(283.05,275.2),Vector2(281.95,277.6)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var turn := turn_of(line[i],line[i+1])
		for k in 3:
			var p := (line[i] as Vector2).lerp(line[i+1],(k+.5)/3.)
			var foot := lerpf(37.75,40.55,(p.y-272.9)/4.7)
			# 비탈을 따라 윗면이 기울게 비튼다.
			var skew := Basis(turn.x+Vector3.UP*.60,turn.y,turn.z)
			tin_sheet(tool,Vector3(p.x,foot-.60,-p.y)+turn.z*.010*(k%2),skew,.92,2.5,Color("96594a"))
			piece(Vector3(p.x,foot+1.91,-p.y)+turn.z*.02,Vector3(.88,.05,.07),"6b4636",skew)
			piece(Vector3(p.x,foot+.65,-p.y)+turn.z*.05,Vector3(.88,.06,.05),"w#5d4033",skew)
			piece(Vector3(p.x,foot-.62,-p.y)+turn.z*.10,Vector3(.88,1.6,.24),"s#837e70",turn)
	tin_up(tool,"ForkTin")
	piece(Vector3(283.98,38.75,-272.85),Vector3(.09,2.9,.09),"5d4033")
	# 단단이 내려가는 블록담
	for i in STEP_LINE.size()-1:
		var a: Vector2 = STEP_LINE[i]
		var c: Vector2 = STEP_LINE[i+1]
		var turn := turn_of(a,c)
		var parts := maxi(1,roundi(a.distance_to(c)/1.22))
		for k in parts:
			var p := a.lerp(c,float(k)/parts)
			var q := a.lerp(c,float(k+1)/parts)
			var fall: float = (STEP_HIGH[i+1]-STEP_HIGH[i] if i<4 else -1.0)
			var top := snappedf(STEP_HIGH[i]+fall*(k+.5)/parts,.20)
			var low: float = STEP_LOW[i]-1.0
			for side: float in [-1.,1.]:
				var off := Vector2(turn.z.x,-turn.z.z)*.062*side
				var face := CarvedWall.new([p+off,q+off],[low,low],[top,top],-side,0.,60+i*7+k,.46)
				face.tones = ["a9a698","a19e90","aeab9d","a5a294","9c9a8d"]
				face.rise = top-low-1.3
				face.mud = Color(.45,.44,.39)
				face.drip = .34
				face.courses(p.distance_to(q)/3.,.20,.003,.006)
				face_up(face,"ForkEastBlocks","p_conc_pebbled",1.2)
			var mid := (p+q)*.5
			piece(Vector3(mid.x,(top+low)*.5-.01,-mid.y),Vector3(p.distance_to(q)-.004,top-low-.02,.098),"s#45423a",turn)
			# 구멍을 낸 덮개 블록
			for m in 3:
				var r := p.lerp(q,(m+.5)/3.)
				var long := p.distance_to(q)/3.-.012
				for side: float in [-1.,1.]:
					piece(Vector3(r.x,top+.045,-r.y)+turn.z*side*.057,Vector3(long,.09,.030),"s#6b695f",turn)
				for x: float in [-.5,-.17,.17,.5]:
					piece(Vector3(r.x,top+.045,-r.y)+turn.x*x*(long-.03),Vector3(.030,.088,.10),"s#625f56",turn)
	# 계단과 담 사이의 시멘트 턱
	span(Vector3(284.46,36.28,-268.95),Vector3(284.30,37.86,-272.7),.26,.50,"7b776c")
	# 계단과 갈색 집 사이의 흙
	var inner := [Vector3(284.35,36.35,-270.0),Vector3(284.15,37.5,-272.8),Vector3(283.15,38.7,-275.1),Vector3(281.95,39.95,-277.7),Vector3(280.6,40.9,-280.4)]
	var outer := [Vector3(286.4,36.5,-271.2),Vector3(287.1,37.3,-273.3),Vector3(285.4,37.9,-275.6),Vector3(283.7,38.9,-278.4),Vector3(282.6,40.2,-281.2)]
	var cells := []
	for i in 4:
		var cell := [inner[i],inner[i+1],outer[i+1],outer[i]]
		cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,bright("p_soil_weedy",2.2,Color(.95,1.15,.75)),"ForkSideSoil")
	# 앞뜰의 흙
	prism([Vector2(284.6,270.6),Vector2(284.6,273.6),Vector2(287.2,273.0),Vector2(291.6,268.9),Vector2(292.7,265.3),Vector2(290.,267.05),Vector2(288.,267.6),Vector2(286.2,268.85)],31.0,34.6,"s#4f5a35")
	prism([Vector2(284.62,270.9),Vector2(284.5,275.6),Vector2(287.4,273.0),Vector2(288.4,270.4),Vector2(286.3,269.3)],33.0,36.6,"s#4f5a35")

# --- 주황 발을 친 이층집 ----------------------------------------------------

const BLIND_A := Vector3(276.61,0,-270.77)
const BLIND_X := Vector3(.832,0,-.555)

func blind_house() -> void:
	const W := 5.5
	const D := 5.8
	frame(BLIND_A,BLIND_X)
	# 아래층은 거친 콘크리트, 위층은 조금 튀어나온 흰 벽
	prism([at(0,-D),at(W,-D),at(W,0),at(0,0)],39.2,42.05,"2#c6bfae")
	prism([at(-.05,-D),at(W,-D),at(W,.02),at(-.05,.02)],42.05,44.95,"2#d9d3c4")
	b(W*.5,42.08,.10,W+.15,.16,.30,DARK_WOOD)
	b(1.55,41.0,.02,1.5,1.0,.10,"2#a59e8d")
	b(3.1,40.75,.03,.75,1.5,.08,"2#8f8878")
	# 녹슨 문 둘과 그 위의 판자
	b(4.72,41.0,.05,1.05,2.35,.06,"r#8a4f30")
	b(4.72,43.1,.06,1.05,1.75,.06,"w#8a5a38")
	for x: float in [4.18,5.26]:
		b(x,42.2,.07,.07,5.0,.08,DARK_WOOD)
	# 위층의 긴 창과 난간. 발과 빨래, 실외기는 LaneGoods.gd 가 단다.
	b(2.0,43.45,.03,3.55,1.75,.05,"33383a")
	for x: float in [.25,1.12,2.0,2.88,3.75]:
		b(x,43.45,.08,.055,1.75,.06,DARK_WOOD)
	b(2.0,44.34,.10,3.7,.09,.12,DARK_WOOD)
	b(2.0,42.55,.10,3.7,.09,.14,DARK_WOOD)
	for i in 14:
		b(.25+i*.27,42.72,.42,.025,.62,.025,"b9b6aa")
	b(2.0,43.03,.42,3.65,.05,.05,"b9b6aa")
	b(2.0,42.40,.42,3.65,.05,.05,"b9b6aa")
	for i in 5:
		b(.25+i*.875,42.40,.24,.05,.05,.40,"8f8c82")
	# 동쪽 옆벽과 원래의 미닫이. x는 북으로
	frame(BLIND_A+BLIND_X*W,Vector3(-.5553,0,-.8317))
	b(3.62,41.38,.03,1.75,2.20,.05,"3b2d25")
	for i in 2:
		b(3.22+i*.80,41.36,.06,.76,2.02,.04,"6b4a35")
		b(3.22+i*.80,41.75,.085,.62,1.10,.02,"9aa39c")
		for k in 5:
			b(2.97+i*.80+k*.125,41.75,.10,.022,1.10,.02,"5a3d2c")
	b(3.62,42.62,.42,2.3,.07,.90,"6e5a48")
	timber_window(1.35,41.2,1.0,.9)
	timber_window(4.4,43.5,1.5,1.0)
	timber_window(1.6,43.5,1.3,1.0)
	hang("meter_box",2.35,41.6,.05)
	pipe_at([Vector3(5.6,44.8,.10),Vector3(5.6,39.9,.10)],.036,PVC)
	# 모임지붕 위에 작은 박공을 얹은 기와
	frame(BLIND_A,BLIND_X)
	hip_tiles(-.85,W+.85,-D-.85,.90,1.35,W-1.35,-D+1.55,-1.55,44.92,46.10)
	gable_roof(W*.5,1.15,46.95,46.18,-D+.95,-.95,"70777b","4a3a2e")
	b(W*.5,46.35,-1.55,2.1,.62,.06,"2#cfc9ba")
	for i in 13:
		b(-.55+i*.55,44.86,.42,.06,.09,.94,"4a3a2e")

# --- 서쪽 뒷마당의 포도 시렁과 낮은 집 --------------------------------------

func back_yard() -> void:
	frame(Vector3(263.7,0,-271.6),Vector3(.80,0,.60))
	prism([at(0,-4.6),at(6.4,-4.6),at(6.4,0),at(0,0)],39.2,42.0,"2#cbc4b2")
	hip_tiles(-.6,7.0,-5.2,.7,2.1,4.3,-2.3,-2.3,41.95,43.65)
	b(3.2,43.72,-2.3,2.5,.18,.24,"33373a")
	timber_window(1.6,41.0,1.5,1.0)
	timber_window(4.4,40.9,1.7,1.2)
	b(3.2,41.72,.36,6.6,.05,.75,"6d6258")
	wall = Transform3D.IDENTITY
	for x in 3:
		for y in 2:
			var foot := Vector3(271.7+x*1.75-y*1.2,39.7,-268.9-x*1.25-y*1.7)
			piece(foot+Vector3.UP*1.05,Vector3(.08,2.1,.08),"6b5a48")
	for k in 6:
		var from := Vector3(271.3-k*.25,41.82,-268.6-k*.36)
		span(from,from+Vector3(4.2,0,-3.0),.05,.05,"7b6a55")

# --- 갈색 모임지붕집 --------------------------------------------------------

func hut() -> void:
	const W := 6.2
	frame(Vector3(283.35,0,-278.0),Vector3(.613,0,.790))
	prism([at(-1.0,-14.),at(W+.2,-14.),at(W+.2,-7.),at(-1.0,-7.)],32.0,37.4,"s#5f5f48")
	# 석축 기단과 몸체. z는 돌계단 쪽
	prism([at(0,-7.6),at(W,-7.6),at(W,0),at(0,0)],33.0,37.62,"rubble")
	prism([at(.05,-7.5),at(W-.05,-7.5),at(W-.05,-.05),at(.05,-.05)],37.6,40.42,"n#6b4238")
	timber_window(3.9,39.25,1.0,.75)
	b(1.6,38.65,-.02,.85,1.95,.06,"w#6b4a35")
	hip_tiles(-.80,W+.80,-8.35,.80,2.3,W-2.3,-5.6,-2.0,40.35,42.05,Color(.36,.255,.20))
	gable_roof(W*.5,.95,42.75,42.05,-6.0,-1.55,"8f5b45","6b4636")
	pipe_at([Vector3(-.7,40.30,.88),Vector3(W+.7,40.24,.88)],.036,"8f928e")
	pipe_at([Vector3(W+.6,40.2,.86),Vector3(W-.05,39.9,.08),Vector3(W-.05,37.6,.08)],.032,"8f928e")
	# 남동쪽 앞면: 긴 살창과 낮은 툇마루 난간. x는 동쪽으로
	frame(wall*Vector3(W,0,0),Vector3(.790,0,-.613))
	b(3.7,38.95,.0,6.2,2.05,.06,"2c2a28")
	for i in 7:
		b(.65+i*1.02,38.95,.05,.08,2.1,.08,DARK_WOOD)
	for i in 6:
		b(1.16+i*1.02,39.15,.03,.86,1.45,.02,"d8d3c4" if i%3!=1 else "8c9896")
		for k in 3:
			b(1.16+i*1.02,38.75+k*.42,.05,.88,.03,.02,"4a372c")
	b(3.7,40.05,.06,6.4,.10,.12,DARK_WOOD)
	b(3.7,37.75,.42,6.6,.12,.86,DARK_WOOD)
	for i in 23:
		b(.48+i*.295,38.18,.80,.035,.72,.035,"4a372c")
	b(3.7,38.55,.80,6.6,.06,.07,"4a372c")
	for i in 5:
		b(.5+i*1.6,36.6,.78,.12,2.2,.12,DARK_WOOD)
	# 북동쪽 아래의 낮은 별채. 원래의 옆문 자리를 그대로 쓴다.
	frame(Vector3(302.08,0,-281.87),Vector3(-.643,0,-.766))
	prism([at(-3.2,-8.),at(6.6,-8.),at(6.6,.9),at(-3.2,.9)],30.0,34.86,"s#6b6a55")
	prism([at(-1.7,-6.6),at(3.9,-6.6),at(3.9,-.04),at(-1.7,-.04)],31.5,37.55,"2#cfc8b8")
	b(.0,35.95,.0,1.1,2.1,.05,"5b4335")
	b(.0,36.25,.03,.80,1.2,.02,"9aa39c")
	timber_window(2.3,36.1,1.3,.9)
	hip_tiles(-2.3,4.5,-7.2,.65,.4,1.8,-4.6,-1.9,37.5,38.95)
	b(1.1,39.02,-3.25,1.7,.17,2.9,"33373a")
	wall = Transform3D.IDENTITY

## 두 줄 사이를 흙으로 잇는다. right는 left를 따라 걸을 때 오른쪽에 있는 줄이다.
func soil_strip(left: Array,right: Array,title: String,skin: Material = null) -> void:
	var cells := []
	for i in left.size()-1:
		var cell := [left[i],left[i+1],right[i+1],right[i]]
		cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,skin if skin else bright("p_soil_weedy",2.2,Color(.95,1.15,.75)),title)

## 블록담 밑의 비스듬한 시멘트 턱. 계단 쪽으로 이끼 낀 물길이 나고, 때운 판 몇 장이 얹혀 있다.
func kerb_side() -> void:
	var wall_side := [Vector3(284.75,36.95,-270.65),Vector3(285.7,36.55,-269.5),Vector3(286.9,35.75,-268.5),Vector3(287.9,35.25,-267.75),Vector3(288.7,34.65,-267.45),Vector3(290.1,33.75,-267.1),Vector3(291.3,33.4,-266.3)]
	var step_side := [Vector3(284.3,36.35,-269.0),Vector3(285.2,36.02,-268.6),Vector3(286.4,35.24,-267.8),Vector3(287.4,34.9,-267.15),Vector3(288.3,34.65,-266.6),Vector3(289.9,33.75,-266.1),Vector3(290.9,33.4,-265.6)]
	var wet := []
	for i in 6:
		for k in 5:
			var cell := []
			var tone := []
			for corner: Vector2 in [Vector2(k,0),Vector2(k+1,0),Vector2(k+1,1),Vector2(k,1)]:
				var t := corner.x/5.
				var a: Vector3 = (wall_side[i] as Vector3).lerp(wall_side[i+1],t)
				var c: Vector3 = (step_side[i] as Vector3).lerp(step_side[i+1],t)
				var edge := .72+.07*sin((i*5+corner.x)*1.9)
				cell.append(a.lerp(c,edge if corner.y<.5 else .97)+Vector3.UP*.032)
				tone.append(Color(.27,.31,.17) if corner.y<.5 else Color(.17,.18,.14))
			wet.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z)),tone])
	var damp := gen("p_conc_pebbled",1.2,true)
	damp.vertex_color_use_as_albedo = true
	sheet(wet,damp,"ForkGutter")
	for i in 4:
		var s := .35+i*1.45
		var j := int(s)
		var a: Vector3 = (wall_side[j] as Vector3).lerp(wall_side[j+1],s-j)
		var c: Vector3 = (step_side[j] as Vector3).lerp(step_side[j+1],s-j)
		var on: Vector3 = (wall_side[j+1]-wall_side[j]).normalized()
		var up: Vector3 = on.cross((c-a).normalized())
		up = up if up.y>0. else -up
		var axes := Basis(on,up.normalized(),on.cross(up.normalized())).rotated(up.normalized(),dice.randf_range(-.07,.07))
		piece(a.lerp(c,.30+.22*dice.randf())+up.normalized()*.012,Vector3(.30+.16*dice.randf(),.022,.17+.08*dice.randf()),["s#5b5a54","s#53524c","s#625f58"][i%3],axes)

## 참 바로 위 비탈길을 가로질러 아스팔트로 때운 띠. 걷는 땅을 그대로 따라 덮는다.
func tar_band(height: Callable) -> void:
	var cells := []
	for i in 14:
		for k in 5:
			var cell := []
			for corner: Vector2 in [Vector2(i,k),Vector2(i+1,k),Vector2(i+1,k+1),Vector2(i,k+1)]:
				var t := corner.x/14.
				var up_edge := Vector2(281.55,269.95).lerp(Vector2(282.95,267.25),t)
				var low_edge := Vector2(282.45,269.80).lerp(Vector2(283.75,267.30),t)
				var u := (low_edge-up_edge).normalized()
				up_edge += u*(.10*sin(corner.x*1.7)+.05*sin(corner.x*4.1))
				low_edge += u*(.08*sin(corner.x*2.3+1.)+.05*sin(corner.x*5.3))
				var p := up_edge.lerp(low_edge,corner.y/5.)
				var y: float = height.call(Vector2(p.x,-p.y))
				if not is_finite(y):
					y = up_y(p.x)
				cell.append(Vector3(p.x,y+.034,-p.y))
			cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,bright("p_asphalt_fine",1.4,Color(.52,.52,.54)),"ForkTar")

## 옛 집터와 옹벽을 걷은 자리에서 계단·담 옆으로 바다가 비치던 틈
func seams() -> void:
	# 사거리로 내려가는 계단의 북쪽. 블록담 밑까지
	soil_strip([Vector3(284.75,36.95,-270.65),Vector3(285.7,36.55,-269.5),Vector3(286.9,35.75,-268.5),Vector3(287.9,35.25,-267.75),Vector3(288.7,34.65,-267.45),Vector3(290.1,33.75,-267.1),Vector3(291.3,33.4,-266.3),Vector3(293.0,31.95,-265.1),Vector3(295.1,31.74,-265.05)],
		[Vector3(284.3,36.35,-269.0),Vector3(285.2,36.02,-268.6),Vector3(286.4,35.24,-267.8),Vector3(287.4,34.9,-267.15),Vector3(288.3,34.65,-266.6),Vector3(289.9,33.75,-266.1),Vector3(290.9,33.4,-265.6),Vector3(293.2,31.8,-264.2),Vector3(294.4,31.70,-264.5)],"ForkSeamNorth",bright("p_conc_pebbled",1.2,Color(.50,.51,.49)))
	kerb_side()
	# 같은 계단의 남쪽. 둔덕의 윗자락에 묻는다.
	soil_strip([Vector3(280.9,36.3,-266.2),Vector3(283.0,36.3,-267.45),Vector3(284.4,36.2,-267.3),Vector3(284.9,35.75,-266.95),Vector3(285.6,35.15,-266.3),Vector3(286.5,34.9,-265.7),Vector3(287.5,34.65,-265.2),Vector3(289.1,33.7,-264.65),Vector3(290.2,33.4,-264.1),Vector3(293.2,31.75,-262.5)],
		[Vector3(281.1,35.9,-264.9),Vector3(283.0,35.7,-265.7),Vector3(284.6,34.85,-265.5),Vector3(285.3,34.5,-265.2),Vector3(285.7,34.2,-264.9),Vector3(286.2,34.0,-264.6),Vector3(287.1,33.6,-264.1),Vector3(288.6,33.1,-263.5),Vector3(289.7,32.7,-262.9),Vector3(292.6,31.3,-261.3)],"ForkSeamSouth")
	# 위로 오르는 돌계단의 동쪽과 서쪽
	var east := [Vector3(282.49,39.2,-276.58),Vector3(280.87,40.15,-279.58),Vector3(279.39,41.05,-282.52),Vector3(278.77,42.1,-283.89),Vector3(278.14,43.15,-285.27),Vector3(277.32,44.05,-286.99),Vector3(276.71,45.1,-288.12),Vector3(276.09,46.2,-289.2)]
	var west := [Vector3(280.42,39.5,-276.53),Vector3(278.13,40.35,-280.77),Vector3(277.49,41.4,-282.17),Vector3(276.84,42.45,-283.56),Vector3(276.2,43.45,-284.96),Vector3(275.49,44.4,-286.77),Vector3(275.02,45.5,-288.12),Vector3(274.6,46.3,-289.2)]
	var out := Vector3(.92,-.05,-.40)
	soil_strip(east.map(func(p: Vector3) -> Vector3: return p-out*.15),east.map(func(p: Vector3) -> Vector3: return p+out),"ForkSeamEast")
	soil_strip(west.map(func(p: Vector3) -> Vector3: return p-Vector3(out.x,-out.y,out.z)),west.map(func(p: Vector3) -> Vector3: return p+out*.15),"ForkSeamWest")
	# 갈색 집의 동쪽 뒤, 포도 시렁 옆, 옹벽 뒤와 모서리
	prism([Vector2(289.0,275.0),Vector2(294.3,279.2),Vector2(297.0,275.9),Vector2(294.6,274.0),Vector2(291.5,271.8)],31.0,34.7,"s#5f5f48")
	prism([Vector2(294.5,285.6),Vector2(297.2,287.9),Vector2(298.3,286.6),Vector2(295.6,284.5)],33.0,36.5,"s#5f5f48")
	prism([Vector2(265.3,266.0),Vector2(266.3,267.0),Vector2(267.3,266.6),Vector2(267.3,263.9),Vector2(266.2,264.6)],35.0,38.2,"s#5f5f48")
	prism([Vector2(266.9,265.6),Vector2(269.9,266.9),Vector2(270.,266.),Vector2(267.8,265.1)],36.0,39.7,"s#7b7768")
	prism([Vector2(280.3,270.8),Vector2(281.6,270.8),Vector2(281.6,269.9),Vector2(280.3,269.9)],34.0,36.5,"s#5f5f48")

# --- 난간 아래의 기와지붕 ---------------------------------------------------

## 옛집 현관길이 떠 있던 자리. 난간 턱 밑에서 신사 뒷길 석축(ShrineBack.gd terrace_stones) 윗면까지 풀 비탈로 채운다.
func lower_bank() -> void:
	var high := [Vector3(286.6,34.2,-265.2),Vector3(288.4,33.35,-264.35),Vector3(289.85,33.0,-263.75),Vector3(291.5,32.1,-262.85),Vector3(293.2,31.5,-261.95),Vector3(295.02,31.40,-261.6)]
	var low := [Vector3(286.7,30.8,-262.2),Vector3(288.2,30.0,-260.5),Vector3(289.85,32.13,-259.86),Vector3(291.65,31.95,-259.70),Vector3(293.55,31.88,-259.79),Vector3(295.02,31.43,-259.86)]
	# 석축의 갓돌과 채운 흙
	var crest := [Vector3(289.85,32.22,-259.90),Vector3(290.72,32.22,-259.69),Vector3(291.68,32.04,-259.74),Vector3(293.59,31.97,-259.83),Vector3(294.54,31.67,-259.87),Vector3(295.01,31.52,-259.90)]
	for i in 5:
		span(crest[i],crest[i+1],.17,.10,["s#7d7869","s#736e60"][i%2])
	prism([Vector2(289.95,259.95),Vector2(294.9,259.95),Vector2(294.9,261.4),Vector2(289.95,261.4)],28.4,31.28,"s#8d8778")
	var cells := []
	for i in 5:
		for k in 3:
			var cell := []
			for q: Array in [[i,k],[i+1,k],[i+1,k+1],[i,k+1]]:
				var p: Vector3 = (high[q[0]] as Vector3).lerp(low[q[0]],q[1]/3.)
				cell.append(p+Vector3.UP*([0.,.22,.12,0.][q[1]]+(.10*sin(q[0]*2.3) if q[1] in [1,2] else 0.)))
			cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,bright("p_soil_weedy",2.2,Color(.95,1.15,.75)),"ForkLowerBank")
	for q: Array in [[Vector3(288.6,32.4,-262.8),Vector3(.8,.5,.6)],[Vector3(290.8,32.35,-261.4),Vector3(.9,.55,.65)],[Vector3(292.9,31.75,-260.7),Vector3(.7,.5,.6)]]:
		bush(q[0],q[1],700,["5f8f38","75a545","4b7630","3b6128"])

func roofs_below() -> void:
	# 집터의 흙
	prism([Vector2(272.0,254.6),Vector2(272.0,258.6),Vector2(283.2,266.2),Vector2(290.9,259.2),Vector2(285.4,252.4),Vector2(277.1,250.2)],23.5,29.2,"s#5f5f48")
	lower_bank()
	# 길에서 지붕 쪽으로 내려가는 둔덕
	var high := [Vector3(270.8,36.7,-259.2),Vector3(275.2,36.5,-260.7),Vector3(278.2,36.35,-263.5),Vector3(280.2,36.2,-265.2),Vector3(282.7,36.1,-266.3),Vector3(285.2,34.7,-265.7),Vector3(288.4,33.3,-264.0)]
	var low := [Vector3(272.2,30.6,-253.6),Vector3(277.4,30.2,-255.2),Vector3(280.4,30.0,-257.6),Vector3(282.4,29.8,-259.8),Vector3(284.4,29.8,-261.6),Vector3(286.6,29.8,-262.9),Vector3(288.8,29.8,-261.9)]
	var cells := []
	for i in 6:
		for k in 3:
			var cell := []
			for q: Array in [[i,k],[i+1,k],[i+1,k+1],[i,k+1]]:
				var p: Vector3 = (high[q[0]] as Vector3).lerp(low[q[0]],q[1]/3.)
				cell.append(p+Vector3.UP*(.35 if q[1] in [1,2] else 0.))
			cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
	sheet(cells,bright("p_soil_weedy",2.2,Color(.95,1.15,.75)),"ForkMound")
	# 두 겹 지붕의 낮은 집. x는 동쪽, z는 남쪽
	frame(Vector3(285.1,0,-254.6),Vector3(.80,0,-.60))
	prism([at(0,-5.6),at(6.4,-5.6),at(6.4,0),at(0,0)],29.0,33.75,"2#d9d5c8")
	hip_tiles(-.75,7.15,-6.3,.75,1.3,5.1,-4.4,-1.2,33.55,34.70)
	prism([at(1.35,-4.35),at(5.05,-4.35),at(5.05,-1.25),at(1.35,-1.25)],34.5,35.75,"2#dedacd")
	hip_tiles(.55,5.85,-5.1,-.5,1.9,4.5,-3.6,-2.0,35.62,36.40)
	gable_roof(3.2,1.15,37.12,36.42,-3.95,-1.65,"70777b","4a3a2e")
	for x: float in [1.4,4.6]:
		timber_window(x,32.2,1.5,1.0)
	# 서쪽의 흰 창고
	frame(Vector3(280.4,0,-250.7),Vector3(.80,0,-.60))
	prism([at(.4,-5.6),at(4.9,-5.6),at(4.9,0),at(.4,0)],28.6,34.55,"2#e6e3d9")
	b(2.65,29.9,.03,4.6,2.0,.05,"w#3c342d")
	gable_roof(2.65,2.25,36.25,34.75,-6.1,.55,"70777b","d8d4c8")
	for i in 3:
		b(1.1+i*1.55,33.2,.03,.5,.6,.05,"3a3d3c")
	wall = Transform3D.IDENTITY

# --- 흰 난간 --------------------------------------------------

func guard_pipes() -> void:
	# 남쪽 낭떠러지의 흰 가드 파이프. 부채꼴 계단을 따라 내려간다.
	var rail := RAIL
	for h: float in [.30,.56,.82]:
		gear.pipe(rail.map(func(p: Vector3) -> Vector3: return p+Vector3.UP*h),.028,"e6e8e6",false)
	for i in rail.size():
		gear.pipe([rail[i]-Vector3.UP*.35,rail[i]+Vector3.UP*.82],.032,"dfe1df",false)
	# 옹벽 모서리와 돌계단 사이의 시멘트 바닥
	var apron := [Vector2(281.2,269.6),Vector2(281.2,270.95),Vector2(282.62,271.1),Vector2(282.62,269.2)]
	sheet([[apron.map(func(p: Vector2) -> Vector3: return Vector3(p.x,36.635,-p.y)),apron]],bright("p_conc_pebbled",1.2,Color(.80,.78,.72)),"ForkApron")
	# 돌계단 참과 비탈길 사이의 세모난 틈
	prism([Vector2(281.9,266.6),Vector2(282.2,267.6),Vector2(284.4,267.5),Vector2(284.5,266.95),Vector2(282.9,266.65)],35.2,36.575,"8f8b80")
	# 난간 밑의 콘크리트 턱
	for i in rail.size()-1:
		span(rail[i]-Vector3.UP*1.15,rail[i+1]-Vector3.UP*1.15,.26,2.35,["s#868174","s#7c776a"][i%2])
	for i in 2:
		var a: Vector3 = rail[i]
		var c: Vector3 = rail[i+1]
		for k in 4:
			feet.append(a.lerp(c,k/4.)+Vector3(-.05,0,.12))

# --- 풀 --------------------------------------------------------------------

## N012 사진의 난간 둘레. 턱을 넘어 길로 번진 풀, 위쪽 난간을 감고 오르는 덩굴, 참의 때운 아스팔트
func rail_weeds() -> void:
	var grass := ["6f9a40","8aac4e","55803a","a0a856"]
	for i in RAIL.size()-1:
		var a: Vector3 = RAIL[i]
		var c: Vector3 = RAIL[i+1]
		var out := (c-a).cross(Vector3.UP).normalized()
		var count := roundi(a.distance_to(c)*(20. if i<3 else 9.))
		for k in count:
			var p := a.lerp(c,dice.randf())
			# 바깥쪽에 많고, 몇 포기는 턱 안쪽 길가로 넘어온다.
			p += out*(dice.randf_range(.10,.34) if dice.randf()<.66 else -dice.randf_range(.14,.30))
			var high := dice.randf_range(.10,.26)
			for m in 13:
				var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.08,.75))
				card(p+Vector3(dice.randfn()*.03,.02,dice.randfn()*.03)+turn.y*high*.45,Vector3(.009,high,.003),grass[(k+m)%4],turn)
	# 덩굴은 윗참 쪽 세 칸에만. 아래로 갈수록 성글다.
	for i in 3:
		var a: Vector3 = RAIL[i]
		var c: Vector3 = RAIL[i+1]
		var out := (c-a).cross(Vector3.UP).normalized()
		for k in [1500,1200,650][i]:
			var t := dice.randf()
			var clump := .5+.5*sin(t*9.+i*2.1)
			if dice.randf()>.25+.75*clump:
				continue
			var h := .86*pow(dice.randf(),.75)*(.55+.45*clump)
			card(a.lerp(c,t)+Vector3.UP*h+out*(dice.randfn()*.09+.03),Vector3(.040,.058,.004)*dice.randf_range(.7,1.35),LEAF[k%5],Basis.from_euler(Vector3(dice.randf_range(-1.,.5),dice.randf()*TAU,dice.randf_range(-.6,.6))))
	# 배수관을 묻고 때운 자국. 참을 비스듬히 가로지른다.
	var near := []
	var far := []
	for k in 9:
		var t := k/8.
		var p := Vector2(281.9,267.25).lerp(Vector2(283.9,268.75),t)
		var side := Vector2(-.6,.8)
		near.append(p-side*(.26+.05*sin(k*2.3)))
		far.append(p+side*(.30+.06*sin(k*1.7+1.)))
	var cells := []
	for k in 8:
		var q := [near[k],far[k],far[k+1],near[k+1]]
		cells.append([q.map(func(p: Vector2) -> Vector3: return Vector3(p.x,level_of.call(Vector2(p.x,-p.y))+.045,-p.y)),q])
	sheet(cells,bright("p_asphalt_fine",1.7,Color(.95,.93,.90)),"ForkPatch")


func fork_green() -> void:
	var fresh := ["5f8f38","75a545","8bb955","4b7630","3b6128"]
	var dark := ["35582a","44702f","2c4a24","578238"]
	# 옹벽 위에서 늘어진 풀과 포도 시렁
	for q: Array in [[Vector3(277.4,39.35,-269.0),Vector3(1.0,.42,.55)],[Vector3(275.2,39.4,-266.9),Vector3(1.1,.5,.6)],[Vector3(272.9,39.5,-264.7),Vector3(.9,.55,.6)],[Vector3(279.6,39.25,-270.6),Vector3(.7,.30,.4)]]:
		bush(q[0],q[1],1000,fresh)
	for i in 7:
		bush(Vector3(271.6+i*.62,41.98+.12*sin(i*2.),-269.4-i*.46),Vector3(.75,.24,.95),620,LEAF)
	# 앞뜰 덤불. 계단 쪽 담 위로 조금 넘친다.
	for q: Array in [[Vector3(285.7,37.0,-271.3),Vector3(1.05,.95,.95)],[Vector3(287.0,36.2,-269.9),Vector3(1.15,1.0,.9)],[Vector3(289.0,35.2,-268.6),Vector3(1.2,.95,.8)],[Vector3(291.2,34.4,-267.4),Vector3(1.1,.85,.8)],[Vector3(286.6,37.3,-272.6),Vector3(.95,.8,.7)]]:
		bush(q[0],q[1],1900,dark if q[0].x<287.5 and q[0].y>36.8 else fresh)
	rail_weeds()
	# 남쪽 난간 밖의 무성한 풀
	for q: Array in [[Vector3(281.4,36.1,-264.9),Vector3(1.0,.75,.6)],[Vector3(283.0,35.9,-265.7),Vector3(.9,.7,.55)],[Vector3(279.2,35.8,-262.9),Vector3(1.0,.8,.7)],[Vector3(284.6,35.6,-265.9),Vector3(.7,.75,.5)],[Vector3(277.7,36.3,-261.9),Vector3(1.0,.8,.7)],[Vector3(286.2,34.4,-264.6),Vector3(.9,.6,.5)]]:
		bush(q[0],q[1],1500,fresh)
