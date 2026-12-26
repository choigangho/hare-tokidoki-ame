extends "res://world/districts/west/SlopeHome.gd"
## 갈림길 석축 위의 붉은 판벽 집(B2284). N288 은 돌계단 쪽 앞면, N291·N292 는 골목 쪽 옆면을 본다.
## 구운 집은 주황색 세로 널이라 걷어 내고 다시 짓는다. 모서리와 창, 실외기, 녹슨 난간의 자리는 세 사진의 같은 점을 함께 풀어 쟀다.
## 골목에서 안 보이는 북쪽과 동쪽 면은 추정이다.
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
const CORNER := Vector2(95.65,-72.90)
const FRONT := Vector2(.391,.920)
const SOUTH := Vector2(.969,-.247)
const AXIS := Vector2(.9417,-.3365)
const WIDE := 1.96
const SIDE := 2.35
const SILL := 31.14
const BELT := 32.22
const TOP := 33.62
const STONE_TOP := 30.93
const RED := ["8c6061","855a5b","916566"]
const TRIM := "7d5152"
const CHARCOAL := "black_plaster"
const CREAM := "smooth_cabfa6"
const WHITE := "smooth_c9c7bf"
const ALUMI := "cdd3d8"
const RUST := "74433a"
const MORTAR_BAND := "smooth_77746f"
const SLAT := "29231f"
const RED_TILE := "tile_6b3a32"
# 담 윗선. 밑은 옛 석축의 발치와 같아 골목 폭은 그대로다.
const RIM := [Vector2(94.74,-74.70),Vector2(95.42,-72.78),Vector2(96.55,-72.99),Vector2(97.5,-73.05),Vector2(98.4,-73.12),Vector2(99.5,-73.27),Vector2(100.6,-73.48),Vector2(101.4,-73.78)]
const LEAN := .45
const GRAINS := {"painted_wood":["8c6061","855a5b","916566","7d5152","c9c5b8"],
	"wood":["29231f","39302a"],
	"painted":["cdd3d8","74433a","3a3b3e"],
	"brick":["8a4a3c"]}

func part_material(tint: String) -> Material:
	if tint==CHARCOAL:
		# 거칠게 뿌린 검은 회벽. 군데군데 겉이 벗겨져 결이 깊다.
		var rough := HarePartGrain.of("spray","54575a").duplicate() as ShaderMaterial
		rough.set_shader_parameter("dent_depth",2.6)
		rough.set_shader_parameter("shade",.75)
		return rough
	var grained := HarePartGrain.pick(GRAINS,tint)
	return grained if grained else super.part_material(tint)

func build(concrete: Texture2D) -> void:
	grain = concrete
	name = "RedHome"
	stone_foot()
	front()
	doorway()
	side()
	porch()
	body()
	railing()
	hip_roof()
	finish_parts()
	finish_tubes(pipes,12)

func front_frame() -> void:
	stand(CORNER-FRONT*WIDE,CORNER)

func side_frame() -> void:
	stand(CORNER,CORNER+SOUTH*SIDE)

func stone_foot() -> void:
	# 볕 드는 앞쪽은 모르타르를 두껍게 발랐고, 골목 안쪽은 돌이 드러난다.
	var face := CarvedWall.new(RIM.map(func(p: Vector2) -> Vector2: return Vector2(p.x,-p.y)),RIM.map(func(p: Vector2) -> float: return 30.1 if p.y< -74.5 else 28.7),RIM.map(func(_p: Vector2) -> float: return STONE_TOP),-1.,LEAN,288,.12)
	face.tones = ["b3ada5","a59e97","bdb6ac","9a938d","b0a08c","aaa49e","a08f86","b8b2aa","958f8b","aea08f"]
	face.mud = Color("9c9992")
	face.plaster = Color("a9a8a2")
	face.mortar = 1.
	face.roundness = .55
	face.ragged = .016
	face.chip = .018
	face.sunned = .08
	face.drip = .12
	face.shade = Vector2(.80,1.12)
	face.loose = Vector2(.34,.30)
	face.smear = func(q: Vector2) -> float: return lerpf(.30,.80,1.-smoothstep(2.4,5.,q.x))
	face.diamonds(.205,.014,.038,.29,[])
	face.backing()
	var maker := preload("res://world/districts/east/GateStone.gd").new()
	var node := MeshInstance3D.new()
	node.name = "RedHomeStones"
	node.mesh = face.mesh()
	node.material_override = maker.grit_skin(.55,.75,.06,1.1,"step_granite",.55)
	maker.free()
	node.visibility_range_end = 160.
	add_child(node)
	side_frame()
	# 돌 뒤를 채우는 속과 마당
	for i in range(1,RIM.size()-1):
		var a: Vector2 = RIM[i]
		var b: Vector2 = RIM[i+1]
		stand(a,b)
		block(-.05,a.distance_to(b)+.05,28.6,STONE_TOP-.02,-1.6,-.10,MORTAR_BAND)
		block(-.02,a.distance_to(b)+.02,STONE_TOP-.03,STONE_TOP+.03,-1.6,-.02,MORTAR_BAND)
	stand(RIM[0],RIM[1])
	block(.0,(RIM[0] as Vector2).distance_to(RIM[1]),28.9,STONE_TOP-.02,-1.6,-.10,MORTAR_BAND)
	# 판벽 밑의 시멘트 띠
	front_frame()
	block(.0,WIDE+.03,STONE_TOP-.05,SILL-.02,-.3,.03,MORTAR_BAND)
	side_frame()
	block(-.03,SIDE,STONE_TOP-.05,SILL-.02,-.3,.03,MORTAR_BAND)

## 위 판이 아래 판을 덮는 비늘판. 판마다 아래 끝이 1.5cm쯤 들린다.
func boards(x0: float,x1: float,y0: float,y1: float,holes := []) -> void:
	var count := roundi((y1-y0)/.155)
	var tall := (y1-y0)/count
	for i in count:
		var y := y0+tall*(i+.5)
		var runs := [[x0,x1]]
		for hole: Rect2 in holes:
			if y+tall*.4>hole.position.y and y-tall*.4<hole.end.y:
				runs = [[x0,hole.position.x],[hole.end.x,x1]]
		for run: Array in runs:
			piece(home*Vector3((run[0]+run[1])*.5,y,.016),Vector3(run[1]-run[0],tall+.014,.02),RED[(i*2+i/3)%3],home.basis*Basis(Vector3.RIGHT,-.10))
	block(x0-.02,x1+.02,y0-.035,y0+.02,-.05,.055,TRIM)

## 붉은 나무틀 속의 흰 알루미늄 창과 앞에 매단 창살
func framed_window(x0: float,x1: float,low: float,high: float) -> void:
	for x: float in [x0-.035,x1+.035]:
		block(x-.035,x+.035,low-.07,high+.10,-.05,.05,TRIM)
	block(x0-.07,x1+.07,high,high+.08,-.05,.06,TRIM)
	block(x0-.07,x1+.07,low-.07,low,-.05,.06,TRIM)
	block(x0,x1,low,high,-.07,-.05,"pane_8d979c")
	var mid := lerpf(x0,x1,.485)
	var bar := lerpf(low,high,.735)
	# 안쪽의 흰 커튼
	block(x0+.03,x1-.03,low+.03,bar-.02,-.05,-.046,"pane_b3bbbd")
	for i in 11:
		var x := lerpf(mid+.05,x1-.05,i/10.)
		block(x-.008,x+.008,low+.03,bar-.02,-.047,-.043,"pane_a3acaf")
	for x: float in [x0+.018,mid,x1-.018]:
		block(x-.02,x+.02,low,high,-.06,.025,ALUMI)
	for y: float in [low+.018,bar,high-.018]:
		block(x0,x1,y-.02,y+.02,-.06,.025,ALUMI)
	# 창 앞의 낮은 난간. 아래로 갈수록 조금 나온다.
	var a := x0-.13
	var b := x1+.04
	for y: float in [low-.02,low+.40]:
		block(a,b,y-.014,y+.014,.13,.165,ALUMI)
		for x: float in [a,b]:
			block(x-.012,x+.012,y-.012,y+.012,.0,.16,ALUMI)
	block(a,b,low+.395,low+.42,.12,.175,ALUMI)
	for i in 13:
		var x := lerpf(a+.01,b-.01,i/12.)
		block(x-.006,x+.006,low-.05,low+.40,.142,.154,ALUMI)
	block(a+.05,b,low-.075,low-.05,.0,.15,TRIM)

func front() -> void:
	front_frame()
	var hole := Rect2(.305,31.94,1.28,1.06)
	wall(.0,WIDE,SILL-.05,TOP,-.18,.0,[hole],CHARCOAL)
	boards(.0,WIDE,SILL,BELT,[Rect2(.25,31.87,1.39,.6)])
	block(1.655,WIDE+.03,BELT,BELT+.035,-.02,.045,TRIM)
	framed_window(.305,1.585,31.94,33.0)
	# 검은 벽과 크림색 벽 사이의 흰 모서리 살
	block(-.06,.0,SILL,TOP,-.5,.03,"c9c5b8")
	block(WIDE-.03,WIDE+.03,BELT+.04,TOP,-.03,.03,"c9c5b8")
	# 계량기
	block(-.10,.06,32.02,32.24,.03,.14,"8b9190")
	block(-.08,.04,32.10,32.20,.14,.146,"3a3b3e")
	block(.08,.17,31.96,32.22,.02,.09,"a9aca8")

## 한 걸음 물러난 두 짝 미닫이문과 얕은 차양. 문 앞까지 콘크리트 바닥이 이어진다.
func doorway() -> void:
	front_frame()
	const BACK := -.5
	const DOOR := 1.68
	block(-DOOR-1.1,.0,30.4,30.965,BACK-.2,.75,"smooth_6c6862")
	block(-DOOR,.0,30.96,32.62,BACK-.09,BACK-.05,SLAT)
	for i in 34:
		var x := -DOOR+.03+i*.049
		block(x-.014,x+.014,30.99,32.58,BACK-.05,BACK-.03,"39302a")
	for x: float in [-DOOR,-DOOR*.5,-.02]:
		block(x-.035,x+.035,30.96,32.62,BACK-.06,BACK+.0,SLAT)
	for y: float in [30.985,32.60]:
		block(-DOOR,.0,y-.03,y+.03,BACK-.06,BACK+.01,SLAT)
	block(-DOOR-2.2,.05,32.63,TOP,BACK-.2,BACK,CREAM)
	block(-DOOR-2.2,-DOOR-.03,30.9,32.63,BACK-.2,BACK,CREAM)
	block(-DOOR-.10,-DOOR-.03,30.95,TOP,BACK-.02,BACK+.04,SLAT)
	# 차양. 앞이 6cm 낮고 앞 끝은 붉은 널이다.
	var lean := home.basis*Basis(Vector3.RIGHT,.09)
	piece(home*Vector3(-DOOR*.5-.05,32.71,BACK+.40),Vector3(DOOR+.22,.05,.84),CREAM,lean)
	piece(home*Vector3(-DOOR*.5-.05,32.752,BACK+.40),Vector3(DOOR+.28,.025,.90),"8c6061",lean)
	block(-DOOR-.19,.08,32.64,32.72,BACK+.80,BACK+.83,"8c6061")
	for x: float in [-DOOR-.02,-.10]:
		span(home*Vector3(x,32.35,BACK+.02),home*Vector3(x,32.66,BACK+.55),.04,.05,SLAT)
	# 계단 왼쪽 석축에서 문까지 이어지는 검은 회벽 담
	for ends: Array in [[Vector2(93.27,-74.80),Vector2(94.10,-76.62)]]:
		stand(ends[1],ends[0])
		var l: float = ends[0].distance_to(ends[1])
		block(-.1,l+.1,30.2,32.32,-.02,.16,"smooth_6b6b69")
		block(-.12,l+.12,32.32,32.38,-.07,.21,"4a4d4f")

func side() -> void:
	side_frame()
	var vent := Rect2(.90,31.17,.42,.20)
	var hole := Rect2(.35,31.94,1.45,1.06)
	wall(.0,SIDE,SILL-.05,TOP,-.18,.0,[vent,hole],CHARCOAL)
	boards(.0,SIDE,SILL,BELT,[vent])
	block(.0,SIDE,BELT,BELT+.035,-.02,.045,TRIM)
	framed_window(.35,1.80,31.94,33.0)
	block(-.03,.03,BELT+.04,TOP,-.03,.03,"c9c5b8")
	# 마루 밑 바람구멍과 붉은 살
	block(vent.position.x,vent.end.x,vent.position.y,vent.end.y,-.12,-.10,"242021")
	for y: float in [vent.position.y,vent.end.y]:
		block(vent.position.x-.03,vent.end.x+.03,y-.02,y+.02,-.02,.05,TRIM)
	for i in 6:
		var x := lerpf(vent.position.x,vent.end.x,i/5.)
		block(x-.014,x+.014,vent.position.y,vent.end.y,-.05,.03,TRIM)
	# 벽에 댄 붉은 띳장과 글 없는 초록 동네 표지
	block(.66,.71,SILL,31.95,.03,.055,TRIM)
	block(.42,.52,31.28,31.86,.045,.055,"7d9277")
	# 실외기는 벽돌 턱 위에 놓였다.
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("ac_round",Transform3D(home.basis*Basis.from_scale(Vector3.ONE*.62),home*Vector3(2.0,31.0,.09)),"d4d3cb")
	gear.finish()
	tube(pipes,home*Vector3(SIDE+.03,32.2,.05),.026,2.3,"b9bdbb")
	span(home*Vector3(2.35,31.40,.10),home*Vector3(SIDE+.03,31.75,.05),.04,.04,"b9bdbb")

## 옆면 동쪽의 바랜 흰 툇마루. 마루 밑은 비어 어둡고, 위는 골판 차양이 덮는다.
func porch() -> void:
	var a := CORNER+SOUTH*SIDE
	stand(a+Vector2(.02,.0),a+Vector2(.02,.0)+AXIS*3.75)
	const L := 3.75
	const WHITEWOOD := "c9c5b8"
	block(.0,L,30.9,31.32,-1.15,-1.1,"242021")
	block(.0,L,31.34,31.40,-1.1,-.02,WHITEWOOD)
	block(.0,L,31.22,31.35,-.06,-.02,WHITEWOOD)
	for i in 4:
		var x := lerpf(.05,L-.05,i/3.)
		block(x-.045,x+.045,30.92,33.05,-.10,-.01,WHITEWOOD)
	for y: float in [31.55,31.72,31.89,32.06]:
		block(.0,L,y-.045,y+.045,-.05,-.02,WHITEWOOD)
	# 안쪽 미닫이 유리문
	block(.0,L,31.38,TOP,-1.2,-1.12,WHITE)
	for i in 3:
		var x := .15+i*1.18
		block(x,x+1.08,31.42,33.05,-1.13,-1.10,"pane_5f747c")
		for u: float in [x,x+.54,x+1.08]:
			block(u-.02,u+.02,31.42,33.05,-1.12,-1.07,ALUMI)
		for y: float in [31.44,33.04]:
			block(x,x+1.08,y-.02,y+.02,-1.12,-1.07,ALUMI)
		block(x+.05,x+.42,31.46,33.02,-1.10,-1.095,"pane_7fa09c")
	var lean := home.basis*Basis(Vector3.RIGHT,.24)
	for i in 38:
		piece(home*Vector3(-.10+.105*i,33.10+(.006 if i%2 else 0.),-.42),Vector3(.066,.012,1.75),"7c908a" if i%2 else "6f847f",lean)
	for x: float in [.05,1.25,2.45,L-.05]:
		piece(home*Vector3(x,33.05,-.42),Vector3(.05,.07,1.72),WHITEWOOD,lean)
	block(-.12,L+.12,32.84,32.90,.36,.42,WHITEWOOD)

## 안채. 길에서는 툇마루 너머와 동쪽 끝만 보인다.
func body() -> void:
	var from := CORNER+SOUTH*SIDE-Vector2(.3365,.9417)*1.2
	var to := from+AXIS*7.1
	var north := -Vector2(.3365,.9417)
	stand(from-AXIS*.3,to)
	var l := (from-AXIS*.3).distance_to(to)
	wall(4.0,l,30.4,TOP,-.2,.0,[Rect2(4.9,31.75,1.6,1.25)],WHITE)
	framed_window(4.9,6.5,31.75,33.0)
	stand(to,to+north*6.6)
	block(.0,6.6,30.4,TOP,-.2,.0,WHITE)
	stand(to+north*6.6,to+north*6.6-AXIS*9.3)
	block(.0,9.3,30.4,TOP,-.2,.0,WHITE)
	stand(to+north*6.6-AXIS*9.3,CORNER-FRONT*(WIDE+3.6))
	block(.0,(to+north*6.6-AXIS*9.3).distance_to(CORNER-FRONT*(WIDE+3.6)),30.4,TOP,-.2,.0,CREAM)

## 담 위의 녹슨 쇠난간. 가는 봉 둘씩을 둥글게 잇고, 밑 띠에는 말린 꽃살이 달렸다.
func railing() -> void:
	const LOW := 30.99
	const MID := 31.27
	const HOOP := 31.58
	var s := 0.
	for i in range(2,RIM.size()-1):
		var a: Vector2 = RIM[i]
		var b: Vector2 = RIM[i+1]
		stand(a,b)
		var l := a.distance_to(b)
		for y: float in [LOW,MID,MID+.17]:
			block(-.01,l+.01,y-.009,y+.009,-.10,-.08,RUST)
		var pairs := maxi(1,roundi(l/.25))
		var gap := l/pairs
		for j in pairs:
			var mid := gap*(j+.5)
			var r := gap*.25
			for x: float in [mid-r,mid+r]:
				block(x-.007,x+.007,LOW,HOOP,-.097,-.083,RUST)
			var last := Vector3(mid-r,HOOP,-.09)
			for k in range(1,8):
				var turn := PI*k/7.
				var next := Vector3(mid-r*cos(turn),HOOP+r*sin(turn),-.09)
				span(home*last,home*next,.014,.014,RUST)
				last = next
		# 밑 띠에 등을 맞댄 말린 살 한 쌍
		for side_: float in [-1.,1.]:
			var c := Vector3(l*.55+side_*.05,LOW-.045,-.06)
			var prev := c+Vector3(-side_*.05,.045,0)
			for k in range(1,11):
				var turn := PI*.5+PI*1.55*k/10.
				var next := c+Vector3(-side_*.036*cos(turn+PI),.036*sin(turn),0)
				if k>1:
					span(home*prev,home*next,.011,.011,RUST)
				prev = next
		# 난간 뒤의 낮은 벽돌 턱과 그 위에 덮은 모르타르
		var bricks := maxi(1,roundi(l/.225))
		for j in bricks:
			block(l*j/bricks+.005,l*(j+1.)/bricks-.005,STONE_TOP+.03,STONE_TOP+.095,-.32,-.20,"8a4a3c")
		block(.0,l*.7,STONE_TOP+.09,STONE_TOP+.115,-.34,-.19,MORTAR_BAND)
		s += l
	# 난간 첫머리에서 벽으로 돌아가는 살
	var head: Vector2 = RIM[2]
	var frame := Transform3D(Basis.IDENTITY,Vector3(head.x,0,head.y))
	for y: float in [LOW,MID+.17]:
		span(frame*Vector3(.0,y,-.09),frame*Vector3(-.02,y+.02,-.17),.017,.017,RUST)
	span(frame*Vector3(.0,MID+.45,-.09),frame*Vector3(.75,MID,-.12),.016,.016,RUST)

## 네 귀가 모인 붉은 기와지붕. 골마다 둥근 기와를 얹는다.
func hip_roof() -> void:
	const EAVE := 33.50
	const HIGH := 35.40
	const LONG := 10.7
	const DEEP := 8.9
	var out := Vector2(.3365,.9417)
	var sw := CORNER-AXIS*.50+out*.42
	var se := sw+AXIS*LONG
	var ne := se-out*DEEP
	var nw := sw-out*DEEP
	var half := DEEP*.5
	var fall := (HIGH-EAVE)/half
	var tilt := atan(fall)
	for side_: Array in [[sw,se],[se,ne],[ne,nw],[nw,sw]]:
		var a: Vector2 = side_[0]
		var b: Vector2 = side_[1]
		stand(a,b)
		var l := a.distance_to(b)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var soffit := SurfaceTool.new()
		soffit.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := [Vector3(0,EAVE,0),Vector3(half,HIGH,-half),Vector3(l-half,HIGH,-half),Vector3(l,EAVE,0)]
		tool.set_normal((home.basis*Vector3(0,cos(tilt),sin(tilt))).normalized())
		for j: int in [0,1,2,0,2,3]:
			tool.add_vertex(home*(ring[j]+Vector3.UP*.05))
		soffit.set_normal((home.basis*Vector3(0,-cos(tilt),-sin(tilt))).normalized())
		for j: int in [0,2,1,0,3,2]:
			soffit.add_vertex(home*(ring[j] as Vector3))
		for pair: Array in [[tool,RED_TILE],[soffit,"b3ab98"]]:
			var node := MeshInstance3D.new()
			node.mesh = (pair[0] as SurfaceTool).commit()
			node.material_override = part_material(pair[1])
			add_child(node)
		var slope := home.basis*Basis(Vector3.RIGHT,tilt)
		var count := roundi(l/.27)
		for i in count:
			var x := l*(i+.5)/count
			var reach := minf(half,minf(x,l-x))
			if reach<.1:
				continue
			if not pipes.has(RED_TILE):
				pipes[RED_TILE] = []
			pipes[RED_TILE].append(Transform3D(slope*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.058,reach/cos(tilt)+.03,.058)),home*Vector3(x,EAVE+fall*reach*.5+.055,-reach*.5)))
		var rows := roundi(half/.26)
		for i in rows:
			var z := half*(i+.5)/rows
			piece(home*Vector3(l*.5,EAVE+fall*z+.06,-z),Vector3(l-2.*z,.02,half/rows/cos(tilt)*1.04),RED_TILE,home.basis*Basis(Vector3.RIGHT,tilt-.07))
		# 처마 끝의 홈통과 서까래
		block(.0,l,EAVE-.03,EAVE+.03,-.03,.0,"8b8573")
		if not pipes.has("5a5d5c"):
			pipes["5a5d5c"] = []
		pipes["5a5d5c"].append(Transform3D(home.basis*Basis(Vector3.BACK,PI*.5)*Basis.from_scale(Vector3(.05,l+.06,.05)),home*Vector3(l*.5,EAVE-.01,.05)))
		for i in roundi(l/.42):
			var x := .25+i*.42
			if x>l-.25:
				break
			piece(home*Vector3(x,EAVE+fall*.30-.045,-.30),Vector3(.05,.06,.62),"b3ab98",slope)
	# 귀마루와 용마루
	var ridge := [Vector2(sw+AXIS*half-out*half),Vector2(se-AXIS*half-out*half)]
	var line := func(p: Vector2,y: float) -> Vector3: return Vector3(p.x,y,p.y)
	for pair: Array in [[sw,ridge[0]],[nw,ridge[0]],[se,ridge[1]],[ne,ridge[1]]]:
		span(line.call(pair[0],EAVE+.12),line.call(pair[1],HIGH+.12),.20,.14,"5a332d")
	span(line.call(ridge[0],HIGH+.16),line.call(ridge[1],HIGH+.16),.24,.24,"5a332d")
