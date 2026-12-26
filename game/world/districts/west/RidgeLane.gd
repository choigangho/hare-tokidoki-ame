extends "res://world/districts/east/ShrineFork.gd"
## 학교 뒤 능선 골목. N027·N013 사진에서 읽었다. 높이와 집의 뒷면은 추정이다.
## 남쪽은 처마가 길 높이에 오는 긴 기와집, 북쪽은 막돌 석축과 바위, 닳은 바위 계단, 기와 문이 달린 나무 이층집이다.
## 길과 담의 줄은 tools/world/ridge_lane.py와 같다. 난간·전봇대·문짝 같은 물건은 RidgeGoods.gd가 놓는다.
const LANE_N := [Vector2(204.25,253.8),Vector2(206.6,255.4),Vector2(209.0,256.75),Vector2(210.6,257.9),Vector2(212.6,259.75),Vector2(213.9,260.85),Vector2(215.3,261.75),Vector2(218.75,263.75),Vector2(221.4,264.45),Vector2(224.6,265.45),Vector2(228.4,266.65),Vector2(232.2,267.95)]
const LANE_S := [Vector2(205.35,251.85),Vector2(207.7,253.1),Vector2(210.45,254.35),Vector2(210.9,256.45),Vector2(212.95,256.45),Vector2(214.4,257.95),Vector2(216.1,259.5),Vector2(219.2,261.1),Vector2(222.2,262.25),Vector2(225.4,263.35),Vector2(229.3,264.65),Vector2(232.8,265.7)]
const LANE_Y := [35.845,35.62,35.16,34.82,34.76,34.72,34.67,34.52,34.45,34.55,34.60,34.60]
const FOOT := [Vector2(218.6,263.5),Vector2(216.1,261.95)]
const FOOT_Y := 34.55
const RISE := [[Vector2(218.15,265.55),Vector2(215.15,264.35),9,36.18],[Vector2(215.35,268.3),Vector2(213.45,268.0),9,37.78]]
const STONES := [Vector2(204.4,254.35),Vector2(206.7,256.6),Vector2(209.5,258.1),Vector2(211.5,259.15),Vector2(213.35,260.75),Vector2(215.25,262.1)]
const STONES_TOP := [37.25,37.2,37.1,37.0,37.0,36.95]
const ROCK := [Vector2(214.8,261.75),Vector2(215.95,262.35),Vector2(215.5,263.4),Vector2(215.0,264.45),Vector2(214.2,266.2),Vector2(213.35,268.0)]
const ROCK_LOW := [34.2,34.2,35.0,35.7,36.5,37.3]
const ROCK_TOP := [36.95,37.15,37.45,37.70,37.95,38.05]
const PLANTER := [Vector2(219.75,265.35),Vector2(220.8,263.95),Vector2(224.6,265.45),Vector2(228.4,266.65),Vector2(232.1,267.95)]
const LEDGE := 35.72
const BED := 36.38
const LOW_BED := [Vector2(206.4,255.35),Vector2(209.0,256.8),Vector2(210.95,258.1),Vector2(211.3,258.95)]
const RIM := [Vector2(212.95,256.35),Vector2(214.6,258.1),Vector2(216.2,259.55),Vector2(218.2,260.6),Vector2(220.2,261.55),Vector2(222.4,262.3),Vector2(224.9,263.15),Vector2(227.4,264.05),Vector2(231.9,265.45)]
const GREENS := ["4f7a34","6a9a44","3f6630","86ad55"]

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"old_wood":["5a4736","6b5c4c"],
	"cement":["8a8577"],
	"painted":["70777b"],
	"plaster":["d5cfc0"],
	"pane":["1f2424"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build_ridge(village: Node3D,height: Callable) -> void:
	start(village,height,"RidgeGear",1827)
	ridge_paving()
	rock_steps()
	ridge_stones()
	boulder()
	planter_wall()
	close("RidgeWall_")
	long_house()
	close("RidgeLong_")
	white_house()
	close("RidgeWhite_")
	upper_house()
	close("RidgeUpper_")
	gate_house()
	close("RidgeGate_")
	end_house()
	close("RidgeEnd_")
	wall = Transform3D.IDENTITY
	ridge_marks(height)
	ridge_green()
	finish_cards("RidgeLeaves",70.)
	finish_masses("RidgeGreen")
	finish_sprigs("RidgeSprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("RidgeSmall_")

# 지금 틀(wall)의 벽면 한 장. 밖에서 보아 오른쪽이 x이고 그림은 미터 단위로 이어진다.
func panel(x0: float,x1: float,y0: float,y1: float,z: float,mat: Material,title: String) -> void:
	var cell := [Vector3(x0,y0,z),Vector3(x0,y1,z),Vector3(x1,y1,z),Vector3(x1,y0,z)]
	sheet([[cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,-p.y))]],mat,title)

## 세모꼴 박공벽
func gable_face(x0: float,x1: float,y0: float,y1: float,peak: float,z: float,mat: Material,title: String) -> void:
	var m := (x0+x1)*.5
	var cells := []
	for cell: Array in [[Vector3(x0,y0,z),Vector3(x0,y1,z),Vector3(m,peak,z),Vector3(m,y0,z)],[Vector3(m,y0,z),Vector3(m,peak,z),Vector3(x1,y1,z),Vector3(x1,y0,z)]]:
		cells.append([cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,-p.y))])
	sheet(cells,mat,title)

## 알루미늄 새시. 문틀, 엇갈린 두 짝, 방충망과 창턱까지 짠다.
func sash(x: float,y: float,z: float,w: float,h: float,tint := "3a3734",leaves := 2,cloth := "c9c6ba") -> void:
	b(x,y,z-.02,w,h,.04,"1f2424")
	for side: float in [-1.,1.]:
		b(x+side*(w*.5+.022),y,z+.02,.045,h+.09,.10,tint)
		b(x,y+side*(h*.5+.022),z+.02,w,.045,.10,tint)
	var each := w/leaves
	for i in leaves:
		var c := x-w*.5+(i+.5)*each
		var out := z+(.012 if i%2 else .034)
		b(c,y,out-.012,each-.02,h-.02,.008,"59655f" if (i+roundi(x*3.))%3 else cloth)
		for side: float in [-1.,1.]:
			b(c+side*(each*.5-.014),y,out,.032,h,.022,tint)
			b(c,y+side*(h*.5-.018),out,each,.036,.022,tint)
	b(x,y-h*.5-.06,z+.055,w+.16,.03,.16,tint)

# --- 길 --------------------------------------------------------------------

func lane_level(p: Vector2) -> float:
	var best := INF
	var level := 0.
	for i in LANE_Y.size()-1:
		var a: Vector2 = (LANE_N[i]+LANE_S[i])*.5
		var c: Vector2 = (LANE_N[i+1]+LANE_S[i+1])*.5
		var t := clampf((p-a).dot(c-a)/(c-a).length_squared(),0.,1.)
		var far := p.distance_to(a.lerp(c,t))
		if far<best:
			best = far
			level = lerpf(LANE_Y[i],LANE_Y[i+1],t)
	return level

## 잘게 나눈 바닥. 점마다 가장자리의 물때와 넓은 얼룩을 색으로 넣는다.
func floor_cells(left: Array,right: Array,level: Callable,edge := true) -> Array:
	var blot := FastNoiseLite.new()
	blot.seed = 27
	blot.frequency = .55
	var cells := []
	for i in left.size()-1:
		var parts := maxi(1,roundi((left[i] as Vector2).distance_to(left[i+1])/.45))
		for k in parts:
			for j in 6:
				var points := []
				var uvs := []
				var tones := []
				for q: Vector2 in [Vector2(k,j),Vector2(k+1,j),Vector2(k+1,j+1),Vector2(k,j+1)]:
					var t := q.x/parts
					var s := q.y/6.
					var p: Vector2 = (left[i] as Vector2).lerp(left[i+1],t).lerp((right[i] as Vector2).lerp(right[i+1],t),s)
					points.append(Vector3(p.x,level.call(p),-p.y))
					uvs.append(p)
					var dark := .10+.22*blot.get_noise_2d(p.x,p.y)+.12*blot.get_noise_2d(p.x*4.,p.y*4.)
					if edge:
						dark += .34*pow(absf(s*2.-1.),5.)
					dark = clampf(dark,0.,.6)
					tones.append(Color(1.-dark,1.-dark*.98,1.-dark*.93))
				cells.append([points,uvs,tones])
	return cells

func floor_skin(gain: Color,key := "p_conc_pebbled",size := 1.2) -> StandardMaterial3D:
	var skin := bright(key,size,gain)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.1
	return skin

func ridge_paving() -> void:
	var level := func(p: Vector2) -> float: return lane_level(p)
	sheet(floor_cells(LANE_N,LANE_S,level),floor_skin(Color(.80,.80,.78)),"RidgePaving")
	# 흰 집 벽 밑까지 이어 바른 바닥과, 전봇대 뒤의 세모난 자리
	var tucked := func(p: Vector2) -> float: return lane_level(p)-.015
	sheet(floor_cells([Vector2(203.82,251.08),Vector2(205.27,251.98),Vector2(207.62,253.25),Vector2(210.36,254.50),Vector2(210.86,256.43)],[Vector2(203.5,249.3),Vector2(205.6,250.65),Vector2(207.6,252.1),Vector2(209.75,253.40),Vector2(210.86,254.2)],tucked,false),floor_skin(Color(.76,.76,.73)),"RidgeSide")
	sheet(floor_cells([Vector2(218.6,265.3),Vector2(219.75,265.4)],[Vector2(218.7,263.7),Vector2(221.0,264.3)],level,false),floor_skin(Color(.76,.75,.72)),"RidgeNook")
	# 서쪽 옛 길의 가장자리와 흰 집 사이. 오르막을 따라 벽 밑까지 바른다.
	var rise := func(p: Vector2) -> float:
		return lerpf(36.29,35.79,smoothstep(202.0,205.9,p.x))
	sheet(floor_cells([Vector2(201.05,249.75),Vector2(202.05,250.45),Vector2(202.85,251.0),Vector2(203.5,251.6),Vector2(205.75,252.6)],[Vector2(200.3,248.25),Vector2(201.6,248.95),Vector2(202.7,249.56),Vector2(203.6,250.06),Vector2(205.9,251.33)],rise,false),floor_skin(Color(.76,.76,.73)),"RidgeWest")
	# 낮은 화단 끝과 석축 발치 밑
	prism([Vector2(210.5,257.7),Vector2(212.0,258.95),Vector2(213.3,260.25),Vector2(213.2,260.9),Vector2(211.2,259.5),Vector2(210.3,258.5)],33.6,34.70,"s#6d6a5c")
	# 그 바닥이 아랫골목 계단과 만나는 옆면, 문과 전봇대 자리의 속
	var brink := []
	var under := []
	var crown := []
	for k in 13:
		var t := k/6.
		var p := Vector2(209.6,253.33).lerp(Vector2(210.87,254.18),t) if t<1. else Vector2(210.87,254.18).lerp(Vector2(210.87,256.45),t-1.)
		brink.append(p)
		under.append(31. if t<1. else lerpf(31.,33.4,t-1.))
		crown.append(lane_level(p)-.04)
	strip_sheet(brink,under,crown,-1.,.0,bright("p_conc_rough",2.0,Color(.80,.78,.72)),"RidgeSideFace")
	prism([Vector2(218.75,263.5),Vector2(218.15,265.5),Vector2(218.2,267.),Vector2(220.4,266.4),Vector2(221.,263.9)],32.5,34.40,"s#7b7768")
	prism([Vector2(218.3,265.5),Vector2(215.6,268.2),Vector2(216.4,270.9),Vector2(218.4,271.4),Vector2(220.3,265.45)],32.5,36.17,"s#8d887b")
	prism([Vector2(209.5,253.4),Vector2(209.0,255.2),Vector2(210.85,256.4),Vector2(210.85,254.22)],31.,34.74,"s#7b7768")
	var door := CarvedWall.new([Vector2(218.42,265.5),Vector2(219.85,265.32)],[34.2,34.2],[36.12,36.12],-1.,.05,83,.4)
	mortared(door,["b0a084","9f927b","bba883","958a76"])
	door.fill(.42,[],.014,.05)
	face_up(door,"RidgeDoorStones")
	# 난간 턱과 그 밑의 옹벽
	for i in RIM.size()-1:
		var a: Vector2 = RIM[i]
		var c: Vector2 = RIM[i+1]
		var u := (c-a).normalized()
		var n := Vector2(u.y,-u.x)
		span(Vector3(a.x,lane_level(a)-.02,-a.y),Vector3(c.x,lane_level(c)-.02,-c.y),.24,.14,["s#8b887d","s#838076","s#918e82"][i%3])
		strip_sheet([a+n*.10,c+n*.10],[31.9,31.9],[lane_level(a)-.05,lane_level(c)-.05],-1.,.10,bright("p_conc_streaked",2.4,Color(.62,.61,.57)),"RidgeRetain")
	# 솔로 쓸어 낸 가로 줄. 비탈인 서쪽과 계단 앞에만 있다.
	for q: Array in [[0,3,.17],[6,8,.16]]:
		for i in range(q[0],q[1]):
			var long: float = (LANE_N[i] as Vector2).distance_to(LANE_N[i+1])
			for k in int(long/q[2]):
				var t: float = (k+.5)*q[2]/long
				var a: Vector2 = (LANE_N[i] as Vector2).lerp(LANE_N[i+1],t)
				var c: Vector2 = (LANE_S[i] as Vector2).lerp(LANE_S[i+1],t)
				var from := a.lerp(c,.10)
				var to := a.lerp(c,.86)
				span(Vector3(from.x,lane_level(from)+.001,-from.y),Vector3(to.x,lane_level(to)+.001,-to.y),.012,.004,"77746b")

# --- 바위 계단 ---------------------------------------------------------------

func rock_steps() -> void:
	var steps := WornSteps.new(13)
	steps.wander = .06
	steps.grime = 1.5
	var rows := []
	for row: Array in RISE:
		rows.append([row[0],row[1],row[2],row[3]-WornSteps.LIFT])
	steps.run(FOOT,FOOT_Y-WornSteps.LIFT,rows)
	var node := MeshInstance3D.new()
	node.name = "RidgeSteps"
	node.mesh = steps.mesh()
	var skin := gen("p_conc_pebbled",1.0,true)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.5
	skin.albedo_color = Color(.62,.61,.575)
	node.material_override = skin
	add_child(node)
	# 짐수레가 오르내리게 단 위에 덧바른 좁은 비탈. 가로로 홈을 냈다.
	var cells := []
	var place := func(d: float,side: float) -> Vector3:
		var t := d/9.
		var r: Vector2 = (FOOT[0] as Vector2).lerp(RISE[0][0],t)
		var l: Vector2 = (FOOT[1] as Vector2).lerp(RISE[0][1],t)
		var p := l.lerp(r,.30+.10*t+side)
		return Vector3(p.x,lerpf(FOOT_Y,RISE[0][3],clampf(t+.075,0.,1.))+.045,-p.y)
	for k in 34:
		var d0 := -.3+k*.245
		var a: Vector3 = place.call(d0,-.085)
		var c: Vector3 = place.call(d0+.215,-.085)
		var e: Vector3 = place.call(d0+.215,.085)
		var f: Vector3 = place.call(d0,.085)
		var top := [a,c,e,f]
		cells.append([top,[Vector2(0,d0*.3),Vector2(0,d0*.3+.07),Vector2(.45,d0*.3+.07),Vector2(.45,d0*.3)]])
		var deep := Vector3.DOWN*.20
		cells.append([[a+deep,c+deep,c,a],[Vector2(0,0),Vector2(.07,0),Vector2(.07,.2),Vector2(0,.2)]])
		cells.append([[f,e,e+deep,f+deep],[Vector2(0,0),Vector2(.07,0),Vector2(.07,.2),Vector2(0,.2)]])
		cells.append([[f+deep,a+deep,a,f],[Vector2(0,0),Vector2(.45,0),Vector2(.45,.2),Vector2(0,.2)]])
		var next: Vector3 = place.call(d0+.245,-.085)
		var over: Vector3 = place.call(d0+.245,.085)
		var dip := Vector3.DOWN*.02
		cells.append([[c+dip,next+dip,over+dip,e+dip],[Vector2(0,0),Vector2(0,.01),Vector2(.45,.01),Vector2(.45,0)]])
	sheet(cells,bright("p_conc_pebbled",.8,Color(.66,.655,.63)),"RidgeRamp")
	# 계단 오른쪽을 받치는 낮은 옆담. 갓이 계단을 따라 오른다.
	var side := [Vector2(218.72,263.62),Vector2(218.62,264.35),Vector2(218.45,265.2)]
	var tops := [34.95,35.55,36.12]
	var face := CarvedWall.new(side,[34.2,34.3,34.4],tops,-1.,.06,77,.25)
	mortared(face,["cdb283","c2a06c","d8c6a0","b6a68a","c9b48c"])
	face.fill(.30,[],.013,.035)
	face_up(face,"RidgeSideStones")
	for i in 2:
		span(Vector3(side[i].x-.07,tops[i]+.02,-side[i].y),Vector3(side[i+1].x-.07,tops[i+1]+.02,-side[i+1].y),.22,.10,"s#8b8577")
	# 계단 끝에서 문까지 이어지는 물때 낀 담
	var fence := [Vector2(218.35,265.72),Vector2(217.0,267.05),Vector2(215.55,268.42)]
	var low := [35.9,36.7,37.4]
	var high := [37.62,37.95,38.50]
	strip_sheet(fence,low,high,1.,.0,bright("p_conc_streaked",1.7,Color(.70,.67,.61)),"RidgeFence")
	for i in 2:
		var a: Vector2 = fence[i]
		var c: Vector2 = fence[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		strip_sheet([a-n*.14,c-n*.14],[low[i],low[i+1]],[high[i],high[i+1]],-1.,.0,bright("p_conc_streaked",1.7,Color(.75,.72,.66)),"RidgeFenceBack")
		span(Vector3(a.x-n.x*.07,high[i]+.02,-a.y+n.y*.07),Vector3(c.x-n.x*.07,high[i+1]+.02,-c.y+n.y*.07),.20,.06,"s#8d887c")

# 밝은 줄눈을 두껍게 바른 막돌
func mortared(face: CarvedWall,tones: Array,mud := Color(.84,.78,.67)) -> void:
	face.tones = tones
	face.mud = mud
	face.roundness = .8
	face.mortar = .93
	face.backing()

# --- 석축과 바위 -------------------------------------------------------------

func ridge_stones() -> void:
	var low := STONES.map(func(p: Vector2) -> float: return lane_level(p)-.3)
	var face := CarvedWall.new(STONES,low,STONES_TOP,-1.,.30,271,.44)
	face.sunned = .3
	mortared(face,["c2b08c","b8a582","cdbd9b","b09f80","c6aa7c","bfb08f","a89b84","c9b48c","b8976c","bcae90","a39a86","c49a6c","8d8170"])
	face.fill(.40,[1],.014,.052)
	face_up(face,"RidgeStones")
	# 돌 위의 시멘트 띠와 블록 세 켜
	var inner := func(line: Array,off: float) -> Array:
		var row := []
		for i in line.size():
			var u: Vector2 = ((line[mini(i+1,line.size()-1)] as Vector2)-line[maxi(i-1,0)]).normalized()
			row.append((line[i] as Vector2)+Vector2(-u.y,u.x)*off)
		return row
	var back: Array = inner.call(STONES,.05)
	var base := STONES_TOP.map(func(h: float) -> float: return h-.02)
	var crown := STONES_TOP.map(func(h: float) -> float: return h+.60)
	var blocks := CarvedWall.new(back,base,crown,-1.,0.,272,.30)
	blocks.tones = ["e4e1d8","d6d3ca","ece9df","cdcac1","dcd9cf"]
	blocks.mud = Color(.42,.41,.38)
	blocks.drip = .45
	blocks.rise = 0.
	blocks.backing()
	blocks.courses(.40,.20,.004,.007)
	face_up(blocks,"RidgeBlocks","p_mortar_old",1.7)
	for i in back.size()-1:
		var a: Vector2 = back[i]
		var c: Vector2 = back[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()*.07
		span(Vector3(a.x+n.x*.2,STONES_TOP[i]-.01,-a.y-n.y*.2),Vector3(c.x+n.x*.2,STONES_TOP[i+1]-.01,-c.y-n.y*.2),.20,.09,"s#a8a294")
		span(Vector3(a.x+n.x,crown[i]+.02,-a.y-n.y),Vector3(c.x+n.x,crown[i+1]+.02,-c.y-n.y),.17,.05,"s#8d8a80")
		strip_sheet([a+n*2.2,c+n*2.2],[crown[i]-.5,crown[i+1]-.5],[crown[i],crown[i+1]],-1.,0.,bright("p_block_cmu",2.0,Color(.8,.8,.77)),"RidgeBlockBack")
	# 길가의 낮은 바위 화단
	var bed := CarvedWall.new(LOW_BED,LOW_BED.map(func(p: Vector2) -> float: return lane_level(p)-.25),[36.0,35.85,35.55,35.50],-1.,.12,273,.45)
	mortared(bed,["b8aa92","a79c88","c4b496","978c79","bba27a"])
	bed.fill(.46,[1],.016,.07)
	face_up(bed,"RidgeLowBed")
	# 석축 위 마당과 화단의 흙
	prism([STONES[0],Vector2(204.2,256.6),Vector2(206.8,259.4),Vector2(214.2,264.8),Vector2(212.7,267.7),ROCK[5],ROCK[4]+Vector2(-.5,0),ROCK[3]+Vector2(-.8,0),ROCK[2]+Vector2(-1.,-.4),STONES[5]+Vector2(-.1,.2),STONES[4]+Vector2(-.1,.2),STONES[3]+Vector2(-.1,.2),STONES[2]+Vector2(-.1,.2),STONES[1]+Vector2(-.1,.2)],33.6,37.45,"s#6d6a55")
	prism([LOW_BED[0],Vector2(206.4,256.3),STONES[2],Vector2(211.35,259.1),LOW_BED[3]+Vector2(-.08,0),LOW_BED[2]+Vector2(-.05,.1),LOW_BED[1]+Vector2(-.05,.1)],34.0,35.42,"s#3f3a28")

## 계단 왼쪽의 큰 바위. 앞면은 배가 부르고 위는 둥글게 넘어가며, 물때와 쇳물 자국을 점 색으로 넣는다.
func boulder() -> void:
	var shape := FastNoiseLite.new()
	shape.seed = 1313
	shape.frequency = .42
	shape.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.seed = 77
	fine.frequency = .8
	var total := 0.
	var ends := [0.]
	for i in ROCK.size()-1:
		total += (ROCK[i] as Vector2).distance_to(ROCK[i+1])
		ends.append(total)
	var columns := roundi(total/.055)
	const ROWS := 84
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(c: int,r: int) -> Array:
		var s := total*c/columns
		var i := 0
		while i<ROCK.size()-2 and s>ends[i+1]:
			i += 1
		var f: float = (s-ends[i])/(ends[i+1]-ends[i])
		var out := Vector2.ZERO
		# 꺾이는 자리가 둥글게 돌아가도록 앞뒤 선분의 방향을 섞는다.
		for k in 5:
			var w: float = clampf(s+(k-2)*.28,0.,total-.001)
			var j := 0
			while j<ROCK.size()-2 and w>ends[j+1]:
				j += 1
			var u: Vector2 = ((ROCK[j+1] as Vector2)-ROCK[j]).normalized()
			out += Vector2(u.y,-u.x)
		out = out.normalized()
		var low := lerpf(ROCK_LOW[i],ROCK_LOW[i+1],f)
		var top := lerpf(ROCK_TOP[i],ROCK_TOP[i+1],f)
		var v := float(r)/ROWS
		var reach := 0.
		var y := top
		if v<.72:
			var t := v/.72
			y = lerpf(low,top-.38,t)
			reach = .12+.10*sin(t*PI*.9)-.34*t
		else:
			var t := (v-.72)/.28
			reach = -.19-1.15*pow(t,1.35)
			y = top-.38+.38*sin(minf(t*2.1,1.)*PI*.5)
		var p := (ROCK[i] as Vector2).lerp(ROCK[i+1],f)+out*reach
		var q := Vector3(p.x,y,-p.y)
		var swell := .17*shape.get_noise_3dv(q*1.2)+.034*fine.get_noise_3dv(q*3.)+.012*fine.get_noise_3dv(q*9.)
		# 비스듬히 갈라진 긴 금 두 줄
		var crack := INF
		for line: Vector2 in [Vector2(1.15,.35),Vector2(4.6,-.55)]:
			crack = minf(crack,absf(s-line.x-(y-36.)*line.y-.10*shape.get_noise_2d(y*2.2,line.x*9.)))
		var open := 1.-smoothstep(.0,.035,crack)
		swell -= .030*open
		if v>.72:
			q.y += swell*.5
		q += Vector3(out.x,0,-out.y)*swell*(1. if v<.9 else (1.-v)*10.)
		# 위쪽은 비에 씻겨 누렇고, 배가 부른 앞면은 검은 때가 세로로 흘러내렸다.
		var run := fine.get_noise_2d(s*3.2,y*.35+50.)
		var film := smoothstep(-.28,.30,shape.get_noise_3dv(q*1.1+Vector3.ONE*31.)+.55*run+.30-.8*smoothstep(.62,.85,v))
		film *= .75+.25*smoothstep(.0,.6,s)
		var tone := Color(.80,.77,.69).lerp(Color(.40,.39,.355),film)
		tone = tone.lerp(Color(.80,.79,.74),.6*smoothstep(.12,.34,shape.get_noise_3dv(q*2.6+Vector3.ONE*77.))*(1.-smoothstep(.4,1.5,s)))
		var grain := 1.+.22*fine.get_noise_3dv(q*9.)
		tone = Color(tone.r*grain,tone.g*grain,tone.b*grain)
		tone = tone.lerp(Color(.17,.15,.12),.7*open+.30*(1.-smoothstep(.0,.08,v)))
		# 박힌 쇠에서 흘러내린 쇳물. 밑으로 갈수록 퍼지고 옅어진다.
		var fall := smoothstep(.10,.60,v)
		var wide := lerpf(.15,.055,fall)+.02*fine.get_noise_2d(y*6.,3.)
		var off := absf(s-2.75-.04*sin(y*4.))
		var under := smoothstep(.02,.40,v)*(1.-smoothstep(.55,.59,v))
		tone = tone.lerp(Color(.80,.62,.40),(1.-smoothstep(wide*.8,wide*2.4,off))*under*.7)
		tone = tone.lerp(Color(.82,.45,.22),(1.-smoothstep(wide*.4,wide,off))*under*.85)
		return [q,tone,Vector2(s,-y-maxf(0.,-reach-.06))]
	for c in columns:
		for r in ROWS:
			var a: Array = at.call(c,r)
			var d: Array = at.call(c+1,r)
			var e: Array = at.call(c+1,r+1)
			var g: Array = at.call(c,r+1)
			for q: Array in [a,e,d,a,g,e]:
				tool.set_color(q[1])
				tool.set_uv(q[2])
				tool.add_vertex(q[0])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "RidgeBoulder"
	node.mesh = tool.commit()
	var skin := gen("p_conc_pebbled",1.5,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.albedo_color = Color(1.25,1.24,1.24)
	skin.normal_scale = 1.9
	node.material_override = skin
	add_child(node)
	# 석축과 바위가 물리는 모서리의 거친 돌
	var knot := CarvedWall.new([Vector2(215.05,261.98),Vector2(215.55,262.22)],[36.2,36.4],[37.35,37.40],-1.,.10,29,.2)
	mortared(knot,["bda988","a99a83","c7b48f"])
	knot.fill(.42,[],.016,.09)
	face_up(knot,"RidgeKnot")
	# 바위를 따라 계단 꼭대기까지 오르는 블록담
	var line := [Vector2(214.05,264.25),Vector2(213.6,265.7),Vector2(212.75,267.75)]
	var blocks := CarvedWall.new(line,[37.35,37.5,37.7],[38.3,38.5,38.75],-1.,0.,281,.3)
	blocks.tones = ["b5b1a6","a9a59a","bdb9ad","a19d92"]
	blocks.drip = .4
	blocks.rise = 0.
	blocks.backing()
	blocks.courses(.42,.16,.006,.020)
	face_up(blocks,"RidgeUpperBlocks","p_conc_rough",1.4)
	for i in 2:
		span(Vector3(line[i].x-.06,[38.32,38.52][i],-line[i].y),Vector3(line[i+1].x-.06,[38.52,38.77][i],-line[i+1].y),.17,.05,"s#918d82")

# --- 전봇대 뒤의 화단 담 ------------------------------------------------------

func planter_wall() -> void:
	var face := CarvedWall.new(PLANTER,PLANTER.map(func(p: Vector2) -> float: return lane_level(p)-.3),PLANTER.map(func(_p: Vector2) -> float: return LEDGE),-1.,.14,519,.55)
	mortared(face,["a8967a","b7a385","978a75","c2b08e","8f8370","ab9a80"])
	face.fill(.62,[],.018,.085)
	face_up(face,"RidgePlanterStones")
	var blocks := CarvedWall.new(PLANTER,PLANTER.map(func(_p: Vector2) -> float: return LEDGE),PLANTER.map(func(_p: Vector2) -> float: return BED+.10),-1.,0.,520,.45)
	blocks.tones = ["a39f94","99958a","adaa9e","8f8b80","a8a498"]
	blocks.drip = .35
	blocks.rise = 0.
	blocks.backing()
	blocks.courses(.46,.152,.006,.028)
	face_up(blocks,"RidgePlanterBlocks")
	for i in PLANTER.size()-1:
		var a: Vector2 = PLANTER[i]
		var c: Vector2 = PLANTER[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*.06
		span(Vector3(a.x-n.x*.5,LEDGE-.01,-a.y+n.y*.5),Vector3(c.x-n.x*.5,LEDGE-.01,-c.y+n.y*.5),.20,.11,"s#8d887b")
		span(Vector3(a.x+n.x,BED+.12,-a.y-n.y),Vector3(c.x+n.x,BED+.12,-c.y-n.y),.17,.05,"s#8f8b80")
	prism([PLANTER[0]+Vector2(.05,.02),Vector2(219.9,266.2),Vector2(227.6,268.6),Vector2(231.9,269.8),PLANTER[4]+Vector2(-.05,.15),PLANTER[3]+Vector2(-.05,.12),PLANTER[2]+Vector2(-.05,.12),PLANTER[1]+Vector2(0,.12)],34.0,BED,"s#5a5338")

# --- 긴 기와집 ---------------------------------------------------------------

## 처마가 길 높이에 오는 단층집. x는 서쪽 끝에서 동쪽, z는 길 쪽 벽에서 남쪽이다.
func long_house() -> void:
	const L := 22.65
	const D := 9.2
	const RIDGE_Z := 4.35
	const RIDGE_Y := 37.12
	const FALL := .50
	const OUT := 1.25
	frame(Vector3(213.1,0,-256.2),Vector3(.9367,0,-.3502))
	prism([at(.05,D),at(.05,.05),at(L,.05),at(L,D)],29.2,34.75,"w#4a3a2c")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope := Vector2(1.,FALL).length()
	var shade := Color(.36,.355,.35)
	var cut := func(z: float) -> float: return (RIDGE_Z-z)*slope
	# 서쪽 끝은 길에 바짝 붙어 처마를 두 번 꺾어 잘랐다.
	pantiles(tool,wall*Vector3(-.55,RIDGE_Y,RIDGE_Z),wall.basis.x,wall.basis*Vector3(0,-FALL,-1.).normalized(),L+1.1,(RIDGE_Z+OUT)*slope,8,
		PackedVector2Array([Vector2(-1.,-1.),Vector2(L+2.,-1.),Vector2(L+2.,cut.call(-OUT)+1.),Vector2(3.15,cut.call(-OUT)+1.),Vector2(3.15,cut.call(-.78)),Vector2(1.85,cut.call(-.78)),Vector2(1.85,cut.call(-.12)),Vector2(-1.,cut.call(-.12))]),shade,.75)
	pantiles(tool,wall*Vector3(L+.55,RIDGE_Y,RIDGE_Z),-wall.basis.x,wall.basis*Vector3(0,-FALL,1.).normalized(),L+1.1,(D+.65-RIDGE_Z)*slope,4,PackedVector2Array(),shade,.75)
	tiled(tool,"RidgeLongTiles",.75)
	# 기와 밑의 널과 처마 끝
	var turn := Basis(Vector3.RIGHT,-atan(FALL))
	for q: Array in [[-.5,1.3,.12],[1.3,2.6,.78],[2.6,L+.5,OUT]]:
		var reach: float = RIDGE_Z+q[2]
		piece(wall*Vector3((q[0]+q[1])*.5,RIDGE_Y-FALL*reach*.5-.055,RIDGE_Z-reach*.5),Vector3(q[1]-q[0],.05,reach*slope-.03),"5a4736",wall.basis*turn)
		b((q[0]+q[1])*.5,RIDGE_Y-FALL*reach-.045,-q[2]+.015,q[1]-q[0],.09,.035,"8b8d8b")
	piece(wall*Vector3(L*.5,RIDGE_Y-FALL*(D+.65-RIDGE_Z)*.5-.055,(D+.65+RIDGE_Z)*.5),Vector3(L+1.,.05,(D+.65-RIDGE_Z)*slope),"5a4736",wall.basis*Basis(Vector3.RIGHT,atan(FALL)))
	# 용마루. 납작한 기와를 겹겹이 쌓고 옆면에 비늘 무늬를 낸 뒤 둥근 기와로 덮었다.
	for j in 6:
		b(L*.5,RIDGE_Y+.035+j*.052,RIDGE_Z,L+1.0,.040,.36-.018*j,["4d4542","5c4d47","443f3e"][j%3])
	b(L*.5,RIDGE_Y+.19,RIDGE_Z,L+.98,.30,.24,"3b3634")
	for k in 176:
		for j in 2:
			for side: float in [-1.,1.]:
				piece(wall*Vector3(-.42+(k+.5*j)*.132,RIDGE_Y+.115+j*.104,RIDGE_Z+side*.160),Vector3(.105,.030,.030),["6d5a52","5a4a45","7a665c"][(k+j)%3],wall.basis*Basis(Vector3.BACK,.55*(1. if k%2 else -1.)))
	for k in 80:
		var x := -.45+k*.297
		gear.pipe([wall*Vector3(x,RIDGE_Y+.37,RIDGE_Z),wall*Vector3(x+.285,RIDGE_Y+.362,RIDGE_Z)],.082,["5b5450","4e4946","665d57"][k%3],false,12)
		b(x+.012,RIDGE_Y+.45,RIDGE_Z,.035,.07,.05,"3f3b39")
	for x: float in [-.56,L+.56]:
		b(x,RIDGE_Y+.22,RIDGE_Z,.10,.52,.44,"3d3a39")
		b(x,RIDGE_Y+.50,RIDGE_Z,.09,.14,.24,"46413f")
	# 박공 가까이 두 줄로 덮은 둥근 기와
	for x: float in [.30,.74,L-.28]:
		for side: float in [-1.,1.]:
			var long: float = (RIDGE_Z+(.10 if side<0. else 0.)) if side<0. else D+.60-RIDGE_Z
			var count := roundi(long*slope/.305)
			for k in count:
				var z0 := long*k/count
				var z1 := long*(k+1.06)/count
				var wobble := .006*sin(k*2.7+x*9.)
				gear.pipe([wall*Vector3(x+wobble,RIDGE_Y-FALL*z0+.085,RIDGE_Z+side*z0),wall*Vector3(x-wobble,RIDGE_Y-FALL*z1+.095,RIDGE_Z+side*z1)],.078+.003*(k%2),["4f4b47","5a5550","46423f"][k%3],false,14)
	# 박공널과 서쪽 벽. 갈색 골함석을 댔다.
	for side: float in [-1.,1.]:
		var end := .12 if side<0. else D+.6-RIDGE_Z
		var from := Vector3(-.50,RIDGE_Y-.12,RIDGE_Z)
		var reach := (RIDGE_Z+.12) if side<0. else end
		bar(from,Vector3(-.50,RIDGE_Y-FALL*reach-.12,RIDGE_Z+side*reach),.11,"4b392b")
	var north := wall
	frame(north*Vector3(0,0,0),north.basis.z)
	var tin := SurfaceTool.new()
	tin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face_in := wall.basis*Basis(Vector3.UP,PI)
	for k in 12:
		var x := (k+.5)*D/12.
		var top := RIDGE_Y-.16-FALL*(absf(x-RIDGE_Z)+.40)
		tin_sheet(tin,wall*Vector3(x,32.3,.03+.010*(k%2)),face_in,D/12.+.05,top-32.3,Color(["8a6244","80583d","94694a"][k%3]))
	tin_up(tin,"RidgeLongTin")
	gable_face(0,2.*RIDGE_Z,33.,34.75,RIDGE_Y-.12,.012,part_material("w#5b4432"),"RidgeLongGable")
	sash(1.9,34.55,.07,1.15,.85,"8d8f8b")
	sash(5.6,34.4,.07,.9,.8,"8d8f8b")
	# 아래쪽 현관과 갈색 차양
	b(4.05,33.42,.06,1.60,2.05,.06,"2f2a26")
	for k in 2:
		b(3.65+k*.80,33.42,.10,.74,1.98,.03,"8a8f8c")
		b(3.65+k*.80,33.60,.118,.60,1.35,.01,"4a5552")
	piece(wall*Vector3(4.05,34.62,.48),Vector3(1.95,.025,.95),"6#6b4a3b",wall.basis*Basis(Vector3.RIGHT,.28))
	for x: float in [3.15,4.95]:
		bar(Vector3(x,34.25,.05),Vector3(x,34.50,.88),.03,"4a3c33")
	pipe_at([Vector3(.12,34.55,.09),Vector3(.12,32.5,.09)],.035,"9a938a")
	wall = north
	# 고갯길에서 보이는 동쪽 박공. 크림색 판을 세 장 이어 바르고 갈색 박공널을 댔다.
	frame(north*Vector3(L,0,D),-north.basis.z)
	var pale := bright("p_shikkui",2.4,Color(.97,.93,.84))
	var skin := []
	var edge := func(x: float) -> float: return RIDGE_Y-.20-FALL*absf(D-x-RIDGE_Z)
	var marks := [-.55,1.6,3.3,D-RIDGE_Z,6.6,8.2,D+.35]
	for i in marks.size()-1:
		var cell := [Vector3(marks[i],31.6,.10),Vector3(marks[i],edge.call(marks[i]),.10),Vector3(marks[i+1],edge.call(marks[i+1]),.10),Vector3(marks[i+1],31.6,.10)]
		skin.append([cell,cell.map(func(q: Vector3) -> Vector2: return Vector2(q.x,-q.y))])
	sheet(skin,pale,"RidgeLongEast")
	for x: float in [2.9,6.2]:
		b(x,33.3,.105,.05,3.4,.02,"b5ad9b")
	for side: float in [-1.,1.]:
		var far := RIDGE_Z+.9 if side>0. else D+.6-RIDGE_Z
		bar(Vector3(D-RIDGE_Z,RIDGE_Y-.12,.50),Vector3(D-RIDGE_Z+side*far,RIDGE_Y-FALL*far-.12,.50),.12,"5d4a3a")
	wall = north
	# 길 쪽 벽은 처마 밑 그늘에 있다. 널벽과 기둥, 낮은 창
	for k in 13:
		b(.9+k*1.78,33.6,-.02,.11,2.4,.10,"w#33271f")
	for k: int in [1,3,4,6,8,9,11]:
		b(1.79+k*1.78,33.7,-.02,1.3,.75,.05,"6b716b" if k%2 else "8f8a7d")
	b(L*.5,33.12,-.01,L,.06,.05,"w#33271f")
	# 처마 끝에 덧댄 갈색 골함석. 난간 바로 밑까지 내려온다.
	var shed := SurfaceTool.new()
	shed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 27:
		var x := 2.75+k*.735
		var tint := Color(["5f4335","563c2f","674a3b","5a4033"][k%4])
		if k>19 and k<23:
			tint = Color("8a564c")
		var tilt := wall.basis*Basis(Vector3.RIGHT,PI*.5-.27)*Basis(Vector3.BACK,.006*sin(k*2.1))
		tin_sheet(shed,wall*Vector3(x,34.00+.004*(k%2)+.012*sin(k*1.7),-1.99),tilt,.785,.98,tint)
	# 서쪽의 꺾인 처마 밑은 짧은 장을 세모지게 잇는다.
	for q: Array in [[.35,-.62,.62],[1.05,-.80,.80],[1.75,-1.35,.70],[2.30,-1.70,1.05]]:
		tin_sheet(shed,wall*Vector3(q[0],34.06+.01*q[0],q[1]),wall.basis*Basis(Vector3.RIGHT,PI*.5-.27),.72,q[2],Color("5c4133"))
	tin_up(shed,"RidgeShedTin")
	for k in 13:
		var x := 2.7+k*1.6
		bar(Vector3(x,33.95,-1.94),Vector3(x,34.20,-1.06),.05,"w#4a382b")
		b(x,33.2,-1.86,.07,1.8,.07,"w#4a382b")
	b(12.3,33.94,-1.90,19.6,.06,.06,"w#4a382b")
	# 처마 밑 마당 바닥
	prism([at(-.1,.1),at(1.4,-1.1),at(2.7,-2.2),at(L,-2.35),at(L,.1)],31.5,32.55,"s#6b675c")
	wall = Transform3D.IDENTITY

# --- 흰 이층집 ---------------------------------------------------------------

func white_house() -> void:
	const L := 11.6
	const D := 5.1
	const EAVE := 38.95
	var fresh := bright("p_lithin",1.6,Color(1.12,1.11,1.07))
	var aged := bright("p_mortar_old",3.2,Color(1.02,.97,.86))
	# x는 동쪽 모서리에서 서쪽으로, 밖은 길 쪽(북)이다.
	frame(Vector3(209.75,0,-253.45),Vector3(-.8746,0,.4848))
	prism([at(L-.03,-D+.03),at(L-.03,-.03),at(.03,-.03),at(.03,-D+.03)],29.6,EAVE,"2#cfc6b2")
	panel(0,L,32.6,EAVE,0.,aged,"RidgeWhiteLane")
	panel(0,L,35.0,35.55,.012,bright("p_conc_rough",2.,Color(.62,.60,.54)),"RidgeWhiteFoot")
	hip_tiles(-.80,L+.80,-D-.80,.80,2.5,L-2.5,-D*.5,-D*.5,EAVE-.02,40.55,Color(.33,.345,.36))
	b(L*.5,40.66,-D*.5,L-4.6,.20,.24,"3a3e42")
	for x: float in [2.3,L-2.3]:
		b(x,40.72,-D*.5,.14,.40,.34,"33373b")
	# 처마 밑을 막은 흰 판과 물받이
	b(L*.5,EAVE-.10,.0,L+1.45,.035,1.45,"d5cfc0")
	b(-.40,EAVE-.10,-D*.5,.75,.035,D+1.4,"d5cfc0")
	pipe_at([Vector3(-.85,EAVE-.02,.86),Vector3(L+.85,EAVE-.05,.86)],.05,"5b4b42")
	pipe_at([Vector3(-.85,EAVE-.02,.86),Vector3(-.85,EAVE-.05,-D-.8)],.05,"5b4b42")
	sash(7.8,37.4,.02,1.5,.85,"4a4643")
	hang("meter_box",.55,35.95,.05)
	pipe_at([Vector3(.75,35.75,.05),Vector3(1.6,35.32,.05),Vector3(4.6,35.42,.05)],.018,"d8d4c6")
	# 계단 쪽 앞면. x는 길 쪽 모서리에서 남쪽으로 재고, 밖에서 보아 오른쪽이 길 쪽이다.
	frame(wall*Vector3(0,0,-D),Vector3(-.4226,0,-.9063))
	panel(0,D,32.6,EAVE,.0,fresh,"RidgeWhiteFront")
	sash(D*.52,37.35,.03,2.25,1.12,"2d2b2a",4)
	b(D*.52,38.02,.12,2.5,.05,.24,"cfc9ba")
	# 창 앞의 검은 난간
	for y: float in [36.74,37.12]:
		b(D*.52,y,.22,2.45,.028,.028,"22211f")
	for k in 15:
		b(D*.52-1.19+k*.17,36.93,.22,.014,.40,.014,"22211f")
	for side: float in [-1.2,1.2]:
		b(D*.52+side,36.93,.12,.022,.42,.22,"22211f")
	# 아래층 차양과 미닫이
	piece(wall*Vector3(D*.5,35.94,.52),Vector3(D+.35,.05,1.12),"8f8073",wall.basis*Basis(Vector3.RIGHT,.22))
	for k in 6:
		piece(wall*Vector3(D*.5-2.4+k*.96,35.975,.52),Vector3(.025,.02,1.12),"776a5f",wall.basis*Basis(Vector3.RIGHT,.22))
	b(D*.5,35.76,1.03,D+.30,.12,.05,"d9d4c6")
	b(D*.5,35.80,.50,D+.25,.03,1.0,"c8c2b2")
	b(3.35,34.05,.03,1.75,2.15,.05,"26241f")
	for k in 2:
		b(2.93+k*.84,34.05,.07,.80,2.08,.035,"3a342e")
		for j in 9:
			b(2.60+k*.84+j*.083,34.10,.095,.018,1.9,.018,"4b433b")
	sash(1.15,34.35,.05,1.35,1.0,"3b3835")
	b(3.35,35.35,.16,.24,.16,.18,"d8d6cc")
	wall = Transform3D.IDENTITY

# --- 석축 위의 집 -------------------------------------------------------------

func upper_house() -> void:
	const EAVE := 40.75
	var cream := bright("p_siding_rib",1.4,Color(1.16,1.10,.90))
	var white := bright("p_wood_lap",1.8,Color(1.18,1.17,1.12))
	# x는 서쪽 모서리에서 동쪽, 밖은 길 쪽
	frame(Vector3(206.75,0,-258.95),Vector3(.8123,0,-.5833))
	prism([at(3.0,-6.3),at(8.7,-6.3),at(8.7,-.02),at(3.0,-.02)],36.6,EAVE,"2#b9ae96")
	prism([at(-1.6,-6.0),at(3.2,-6.0),at(3.2,.58),at(-1.6,.58)],36.6,43.1,"2#d8d4c8")
	# 서쪽의 흰 판벽 이층. 박공이 길을 본다.
	gable_face(-1.6,3.2,37.4,43.1,44.35,.60,white,"RidgeUpperGable")
	gable_roof(.8,2.4,44.42,43.17,-6.4,1.25,"70777b","d8d4c8")
	sash(.8,41.9,.64,1.5,1.05,"cfccc2",2)
	b(.8,42.62,.86,1.9,.05,.46,"c9c4b6")
	b(.8,40.25,.64,4.8,.10,.05,"c4bfb0")
	sash(.8,38.8,.64,1.9,1.45,"6e6a62",2)
	# 단층 본채: 어두운 미닫이, 크림색 판벽, 동쪽 끝의 창
	panel(3.2,5.0,37.4,EAVE,.0,part_material("w#3f3128"),"RidgeUpperWood")
	for k in 3:
		sash(3.72+k*.0+k*.62,38.55,.03,.56,1.75,"4a3a2d",1)
	panel(5.0,8.7,37.4,EAVE,.0,cream,"RidgeUpperCream")
	panel(6.9,8.7,39.5,EAVE,.015,part_material("w#5b4a38"),"RidgeUpperBoards")
	sash(7.85,40.02,.04,1.35,.72,"43362b")
	b(5.0,39.0,.03,.05,3.5,.05,"cfc7ae")
	b(6.9,39.0,.03,.05,3.5,.05,"cfc7ae")
	b(6.85,39.45,.04,3.6,.06,.06,"cfc7ae")
	pipe_at([Vector3(5.1,39.62,.10),Vector3(6.85,39.62,.10),Vector3(6.85,37.6,.10)],.030,"ddd6c0")
	# 물매가 낮은 함석지붕
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		tin_sheet(roof,wall*Vector3(3.35+k*.76,EAVE+.02+.006*(k%2),.72),wall.basis*Basis(Vector3.UP,0.)*Basis(Vector3.RIGHT,-PI*.5+.22),.81,3.95,Color(["6b5648","74604f","635042"][k%3]))
		tin_sheet(roof,wall*Vector3(3.35+k*.76,EAVE+.02+.006*(k%2),-6.95),wall.basis*Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-PI*.5+.22),.81,3.95,Color("6b5648"))
	# 위에서 내려다보이는 겉면
	for k in 8:
		for side: float in [-1.,1.]:
			var turn := wall.basis*Basis(Vector3.UP,PI if side>0. else 0.)*Basis(Vector3.RIGHT,PI*.5-.22)
			tin_sheet(roof,wall*Vector3(3.35+k*.76,EAVE+.05+.006*(k%2),.72 if side>0. else -6.95),turn,.81,3.95,Color(["6b5648","74604f","635042"][k%3]))
	tin_up(roof,"RidgeUpperTin")
	b(5.9,EAVE-.06,.68,6.1,.13,.04,"4b3b2f")
	for k in 11:
		b(3.1+k*.58,EAVE-.06,.35,.05,.08,.72,"5b4838")
	b(5.95,EAVE+.90,-3.12,6.0,.07,.34,"5b4a3e")
	# 계단 쪽 옆면. 검게 바랜 널벽
	frame(wall*Vector3(8.7,0,0),Vector3(-.5833,0,-.8123))
	gable_face(0,6.3,37.4,EAVE,EAVE+.80,.02,bright("p_wood_grey",1.6,Color(.62,.56,.50)),"RidgeUpperSide")
	sash(1.7,39.6,.05,1.1,.8,"43362b")
	b(4.4,38.75,.05,1.45,2.0,.05,"3c3028")
	for k in 2:
		b(4.05+k*.70,38.75,.08,.66,1.92,.03,"7d6f5c")
		b(4.05+k*.70,39.0,.10,.52,1.2,.01,"65706a")
	pipe_at([Vector3(.12,EAVE-.1,.10),Vector3(.12,37.6,.10)],.034,"a9a79d")
	wall = Transform3D.IDENTITY

# --- 기와 문과 나무 이층집 -----------------------------------------------------

func gate_house() -> void:
	const L := 7.75
	const D := 8.6
	const LOW := 38.75
	const EAVE := 41.35
	const PEAK := 43.95
	var plaster := bright("p_shikkui",2.2,Color(.60,.565,.50))
	var burnt := bright("p_yakisugi",1.5,Color(.62,.59,.56))
	# x는 문 쪽 모서리에서 동쪽, 밖은 길 쪽
	frame(Vector3(220.05,0,-265.75),Vector3(.9596,0,-.2815))
	var lane := wall
	prism([at(0,-D),at(L,-D),at(L,-.02),at(0,-.02)],36.0,LOW+.1,"2#a99f8c")
	prism([at(.35,-D+.3),at(L-.3,-D+.3),at(L-.3,-.62),at(.35,-.62)],LOW,EAVE,"2#a99f8c")
	# 아래층 길 쪽: 회벽 사이에 살창과 유리문
	panel(0,L,36.2,LOW,0.,plaster,"RidgeGateLower")
	for k in 6:
		b(.06+k*(L-.12)/5.,37.45,.02,.13,2.6,.10,"w#2a211b")
	for y: float in [36.42,38.30]:
		b(L*.5,y,.02,L,.13,.09,"w#2a211b")
	for x: float in [2.35,5.40]:
		sash(x,37.35,.03,1.30,1.15,"2e2620")
		for k in 8:
			b(x-.58+k*.166,37.35,.12,.028,1.15,.028,"w#2e241d")
	# 위층 길 쪽: 유리 덧문이 이어진 툇마루와 난간
	panel(.35,L-.3,LOW+.3,EAVE,-.60,burnt,"RidgeGateUpper")
	for k in 5:
		b(.42+k*(L-.8)/4.,40.05,-.57,.13,2.7,.12,"w#2a211b")
	for k in 3:
		sash(2.05+k*1.78,40.05,-.56,1.45,1.35,"2e2620",2,"d6cfbc")
	for y: float in [39.30,39.72]:
		b(4.1,y,-.18,6.6,.05,.05,"w#2e241d")
	for k in 23:
		b(.85+k*.295,39.48,-.18,.03,.45,.03,"w#2e241d")
	# 아래층 처마(서쪽과 남쪽)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dusk := Color(.29,.29,.29)
	var lean := Vector3(0,-.40,1.).normalized()
	pantiles(tool,wall*Vector3(-.85,LOW+.62,-.58),wall.basis.x,wall.basis*lean,L+1.5,1.55,6,PackedVector2Array([Vector2(0,0),Vector2(L+1.5,0),Vector2(L+1.5,2),Vector2(0,2)]),dusk,.8)
	piece(wall*Vector3(L*.5-.1,LOW+.29,.14),Vector3(L+1.45,.04,1.52),"w#38291f",wall.basis*Basis(Vector3.RIGHT,.38))
	for k in 19:
		piece(wall*Vector3(-.7+k*.48,LOW+.24,.14),Vector3(.05,.07,1.48),"w#3f3024",wall.basis*Basis(Vector3.RIGHT,.38))
	pipe_at([Vector3(-.85,LOW+.02,.90),Vector3(L+.65,LOW-.02,.90)],.05,"8f8a7e")
	pipe_at([Vector3(-.15,LOW+.0,.90),Vector3(-.05,LOW-.35,.16),Vector3(-.05,36.4,.12)],.04,"a9a598")
	# 위층 지붕. 용마루는 길과 나란하고 서쪽 끝은 팔작이다.
	hip_tiles(-.55,L+.6,-D-.45,.42,.75,L-.75,-D+1.9,-2.0,EAVE,42.55,dusk)
	var mid := -D*.5
	var reach := D*.5-1.75
	var drop := (PEAK-42.45)/reach
	for side: float in [-1.,1.]:
		var down := Vector3(0,-drop,side).normalized()
		var long := reach*sqrt(1.+drop*drop)+.1
		if side>0.:
			pantiles(tool,wall*Vector3(.25,PEAK,mid),wall.basis.x,wall.basis*down,L-.5,long,6,PackedVector2Array(),dusk,.8)
		else:
			pantiles(tool,wall*Vector3(L-.25,PEAK,mid),-wall.basis.x,wall.basis*down,L-.5,long,4,PackedVector2Array(),dusk,.8)
		piece(wall*Vector3(L*.5,(PEAK+42.45)*.5-.07,mid+side*reach*.5),Vector3(L-.55,.05,long),"w#38291f",wall.basis*Basis(Vector3.RIGHT,side*atan(drop)))
	for j in 4:
		b(L*.5,PEAK+.04+j*.055,mid,L-.45,.042,.30-.03*j,["3f4245","4a4d50"][j%2])
	b(L*.5,PEAK+.29,mid,L-.45,.09,.15,"3b3e41")
	for x: float in [.22,L-.22]:
		b(x,PEAK+.22,mid,.11,.44,.40,"34373a")
	# 서쪽 옆면. x는 북쪽에서 남쪽으로
	frame(lane*Vector3(0,0,-D),lane.basis.z)
	panel(0,D,36.2,LOW+.2,.0,plaster,"RidgeGateWestLow")
	for x: float in [.1,1.9,3.7,5.6,7.1,D-.08]:
		b(x,37.5,.03,.13,2.7,.09,"w#2a211b")
	# 검게 그을린 널벽과 그 위의 회벽 띠
	panel(.3,D-.6,LOW+.1,EAVE-.55,-.33,burnt,"RidgeGateBurnt")
	panel(.3,D-.6,EAVE-.55,EAVE+.05,-.32,plaster,"RidgeGateBand")
	for k in 7:
		b(.36+k*(D-1.)/6.,40.05,-.29,.12,2.6,.10,"w#2f2620")
	b(D*.5-.2,EAVE-.55,-.29,D-.9,.12,.08,"w#2f2620")
	b(D*.5-.2,39.9,-.29,D-.9,.10,.07,"w#2f2620")
	sash(5.6,40.0,-.28,1.3,1.0,"3b2f27",2)
	# 팔작 박공
	gable_face(D*.5-reach,D*.5+reach,42.4,42.45,PEAK-.12,-.52,burnt,"RidgeGateGable")
	for side: float in [-1.,1.]:
		bar(Vector3(D*.5,PEAK-.05,-.38),Vector3(D*.5+side*(reach+.10),42.38,-.38),.13,"w#33281f")
	for k in 5:
		b(D*.5-1.2+k*.6,42.95,-.49,.07,1.1,.05,"w#33281f")
	b(D*.5,42.75,-.47,reach*1.5,.10,.05,"w#33281f")
	# 원래 문 자리로 이어지는 뒷계단 위의 미닫이
	b(1.35,40.75,-.26,1.65,2.1,.06,"3a2d25")
	for k in 2:
		b(.98+k*.76,40.75,-.21,.72,1.98,.03,"463228")
		b(.98+k*.76,41.05,-.19,.56,1.05,.012,"9aa39c")
	# 문. x는 왼쪽 기둥에서 오른쪽 기둥, 밖은 계단 쪽
	frame(Vector3(218.45,0,-265.72),Vector3(.9865,0,.1636))
	b(0,37.05,0,.15,2.6,.15,"w#33271f")
	b(1.52,37.05,0,.15,2.6,.15,"w#33271f")
	b(-.55,36.9,-.02,.95,1.7,.10,"s#857d6e")
	panel(-1.02,-.08,36.05,37.75,.034,bright("p_conc_streaked",1.7,Color(.72,.69,.62)),"RidgeGateSide")
	b(.76,36.22,.0,1.7,.10,.42,"s#97917f")
	# 휜 통나무 들보
	var beam := []
	for k in 9:
		var t := k/8.
		beam.append(wall*Vector3(-1.05+t*3.4,38.16+.17*sin(t*PI),.02))
	gear.pipe(beam,.085,"4a3a2c",false,12)
	b(.70,38.42,0,3.7,.13,.14,"w#33271f")
	b(.70,38.05,-.03,1.42,.10,.10,"w#33271f")
	for x: float in [-.9,0.,.76,1.52,2.35]:
		b(x,38.50,0,.10,.10,1.55,"w#33271f")
	var gate := SurfaceTool.new()
	gate.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var down := Vector3(0,-.42,side).normalized()
		pantiles(gate,wall*(Vector3(-1.25,38.98,0) if side>0. else Vector3(2.75,38.98,0)),wall.basis.x*side,wall.basis*down,4.0,1.08,8,PackedVector2Array(),Color(.30,.30,.295),.8)
		piece(wall*Vector3(.75,38.75,side*.50),Vector3(3.95,.03,1.04),"w#3f3024",wall.basis*Basis(Vector3.RIGHT,side*.40))
		for k in 14:
			piece(wall*Vector3(-1.12+k*.29,38.70,side*.50),Vector3(.045,.06,1.02),"w#33271e",wall.basis*Basis(Vector3.RIGHT,side*.40))
	tiled(gate,"RidgeGateTiles",.7)
	for j in 4:
		b(.75,39.03+j*.048,0,4.05,.038,.25-.03*j,["45484a","515456"][j%2])
	gear.pipe([wall*Vector3(-1.28,39.24,0),wall*Vector3(2.78,39.24,0)],.07,"4a4c4e",false,12)
	for x: float in [-1.30,2.80]:
		b(x,39.10,0,.08,.36,.32,"393c3e")
	pipe_at([Vector3(-1.3,38.52,1.02),Vector3(2.8,38.48,1.02)],.045,"8f8a7e")
	tiled(tool,"RidgeGateHouseTiles",.75)
	wall = Transform3D.IDENTITY

# --- 길 끝의 이층집 ------------------------------------------------------------

## 길 동쪽 끝을 막아선 집. 왼쪽은 검은 널벽 위에 팔작지붕, 오른쪽은 회벽 이층이 앞으로 나왔다.
## 문은 사진에서 왼쪽 끝이지만 걸어 올라가는 세 단(BankEntry.gd)이 있는 가운데에 그대로 둔다.
func end_house() -> void:
	const L := 7.78
	const D := 4.02
	const EAVE := 41.55
	const BAY := 4.38
	const OUT := .30
	var dark := bright("p_yakisugi",1.5,Color(1.0,.84,.78))
	var render := bright("p_mortar_old",2.6,Color(.84,.78,.70))
	var dusk := Color(.34,.34,.345)
	# x는 북쪽 모서리에서 남쪽, 밖은 길 쪽(서)
	frame(Vector3(236.39,0,-270.02),Vector3(.3419,0,.9397))
	prism([at(.02,-D),at(BAY,-D),at(BAY,-.02),at(.02,-.02)],33.9,EAVE,"2#4d413c")
	prism([at(BAY,-D),at(L,-D),at(L,OUT-.02),at(BAY,OUT-.02)],33.9,41.05,"2#a59a8a")
	panel(0,BAY,38.2,EAVE,0.,dark,"RidgeEndDark")
	panel(0,BAY,34.0,38.2,0.,render,"RidgeEndLow")
	panel(BAY,L,34.0,41.05,OUT,render,"RidgeEndBay")
	var lane := wall
	# 옆면
	frame(lane*Vector3(L,0,OUT),-lane.basis.z)
	panel(0,D+OUT,34.0,41.05,.012,render,"RidgeEndSouth")
	sash(2.6,39.7,.04,1.2,.9,"6a655d")
	frame(lane*Vector3(BAY,0,0),lane.basis.z)
	panel(0,OUT,34.0,41.05,.0,render,"RidgeEndNotch")
	frame(lane*Vector3(0,0,-D),lane.basis.z)
	panel(0,D,38.2,EAVE,.012,dark,"RidgeEndNorth")
	panel(0,D,34.0,38.2,.012,render,"RidgeEndNorthLow")
	wall = lane
	# 검은 널벽을 누른 세로 띠와 홈통
	for k in 9:
		b(.10+k*.52,39.9,.012,.035,3.3,.02,"332a27")
	pipe_at([Vector3(.42,41.4,.34),Vector3(.42,41.1,.07),Vector3(.42,38.5,.07)],.032,"8c8a83")
	# 위층 지붕. 처마를 두른 뒤 가운데에 팔작 박공을 세웠다.
	hip_tiles(-.50,5.55,-D-.35,.52,.85,4.55,-D+.4,-.75,EAVE-.03,42.12,dusk)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const MID := 2.70
	const PEAK := 43.12
	var half := 1.95
	var drop := (PEAK-42.08)/half
	var long := half*sqrt(1.+drop*drop)+.12
	pantiles(tool,wall*Vector3(MID,PEAK,-.42),-wall.basis.z,wall.basis*Vector3(1,-drop,0).normalized(),D-.2,long,6,PackedVector2Array(),dusk,.8)
	pantiles(tool,wall*Vector3(MID,PEAK,-D-.22),wall.basis.z,wall.basis*Vector3(-1,-drop,0).normalized(),D-.2,long,6,PackedVector2Array(),dusk,.8)
	gable_face(MID-half,MID+half,42.06,42.08,PEAK-.08,-.66,dark,"RidgeEndGable")
	for side: float in [-1.,1.]:
		bar(Vector3(MID,PEAK-.07,-.45),Vector3(MID+side*(half+.10),PEAK-.07-drop*(half+.10),-.45),.14,"3a2e29")
	for j in 3:
		b(MID,PEAK+.03+j*.055,-D*.5-.3,.28-.04*j,.045,D-.2,["3f4245","4a4d50"][j%2])
	gear.pipe([wall*Vector3(MID,PEAK+.22,-.36),wall*Vector3(MID,PEAK+.22,-D-.2)],.075,"45484a",false,12)
	b(MID,PEAK+.12,-.36,.30,.28,.08,"34373a")
	# 회벽 이층의 지붕
	hip_tiles(BAY-.42,L+.48,-D-.3,OUT+.52,BAY+1.35,L-1.30,-1.85,-1.85,41.02,41.86,Color(.40,.405,.41))
	pipe_at([Vector3(BAY-.40,40.96,OUT+.57),Vector3(L+.46,40.93,OUT+.57)],.04,"7d7a73")
	pipe_at([Vector3(L-.10,40.93,OUT+.50),Vector3(L-.10,40.6,OUT+.06),Vector3(L-.10,34.6,OUT+.06)],.032,"8c8a83")
	# 위층 창과 좁은 차양, 앞에 내민 창살
	var out := wall
	wall = out*Transform3D(Basis.IDENTITY,Vector3(0,0,OUT))
	sash(6.05,39.70,.03,1.85,.86,"5a4a42",2,"dcd8cc")
	b(6.05,40.29,.20,2.15,.05,.42,"6b6460")
	for x: float in [5.1,7.0]:
		b(x,39.66,.14,.05,.98,.22,"5a4a42")
	for y: float in [39.22,39.42]:
		b(6.05,y,.24,1.95,.03,.03,"5a4a42")
	# 아래층의 넓은 창
	sash(6.25,37.05,.03,1.75,1.05,"4b3f38",2)
	b(6.25,37.72,.16,2.0,.05,.34,"6b6460")
	wall = out
	# 아래층 지붕 두 단. 문 위의 것이 한 뼘 높다.
	var low := SurfaceTool.new()
	low.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector3(0,-.42,1.).normalized()
	pantiles(low,wall*Vector3(-.35,38.42,0.),wall.basis.x,wall.basis*lean,2.35,1.02,6,PackedVector2Array(),dusk,.8)
	pantiles(low,wall*Vector3(1.85,38.74,0.),wall.basis.x,wall.basis*lean,2.56,1.10,6,PackedVector2Array(),dusk,.8)
	tiled(low,"RidgeEndLowTiles",.75)
	for q: Array in [[-.32,2.0,38.42,.94],[1.88,4.38,38.74,1.02]]:
		var turn := wall.basis*Basis(Vector3.RIGHT,atan(.42))
		piece(wall*Vector3((q[0]+q[1])*.5,q[2]-.42*q[3]*.5-.06,q[3]*.5),Vector3(q[1]-q[0],.04,q[3]*1.05),"w#4a3a30",turn)
		b((q[0]+q[1])*.5,q[2]+.05,.06,q[1]-q[0],.12,.14,"45484a")
		pipe_at([Vector3(q[0],q[2]-.45,q[3]+.03),Vector3(q[1],q[2]-.47,q[3]+.03)],.036,"8c8a83")
		b((q[0]+q[1])*.5,q[2]-.52,.08,q[1]-q[0],.10,.10,"w#4a3a30")
	# 왼쪽 미닫이창과 기둥, 걸레받이
	sash(1.55,36.55,.03,1.75,1.25,"6b5a4c",2,"cfc9b8")
	for x: float in [.07,2.75,4.31]:
		b(x,36.2,.02,.12,4.1,.06,"w#4f4036")
	b(L*.5,34.62,.02,L,.34,.05,"s#7f796d")
	b(6.08,34.62,OUT+.01,3.4,.34,.05,"s#7f796d")
	# 나무 미닫이문
	for k in 2:
		b(3.39+k*.66,35.72,.03+.03*k,.70,2.02,.035,"w#7a5a3c")
		b(3.39+k*.66,36.12,.05+.03*k,.52,.98,.012,"a8aca0")
		for j in 4:
			b(3.19+k*.66+j*.135,36.12,.06+.03*k,.018,.98,.014,"6a4c32")
	hang("meter_box",BAY+.35,36.0,OUT+.04)
	tiled(tool,"RidgeEndTiles",.8)
	wall = Transform3D.IDENTITY

# --- 때와 금 ------------------------------------------------------------------

func ridge_marks(height: Callable) -> void:
	var marks := HareMarks.new(1827)
	marks.name = "RidgeMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)+.02
	add_child(marks)
	var line := func(points: Array,levels: Array,off := .02) -> PackedVector3Array:
		var row := PackedVector3Array()
		for i in points.size():
			var u: Vector2 = ((points[mini(i+1,points.size()-1)] as Vector2)-points[maxi(i-1,0)]).normalized()
			var p: Vector2 = (points[i] as Vector2)+Vector2(u.y,-u.x)*off
			row.append(Vector3(p.x,levels[i],-p.y))
		return row
	# 블록담 갓 밑의 검은 물때
	var tops := STONES_TOP.map(func(h: float) -> float: return h+.59)
	marks.strip("cap",line.call(STONES,tops),Vector3(.5,0,.86),.42,1.2)
	marks.strip("cap",line.call(PLANTER.slice(1),[BED+.09,BED+.09,BED+.09,BED+.09],.05),Vector3(.35,0,.94),.38,1.3)
	# 흰 집의 길 쪽 벽: 처마 밑과 벽 밑, 갈라진 금
	var side := Vector3(.4848,0,.8746)*-1.
	var from := Vector3(209.75,0,-253.45)+side*.015
	var way := Vector3(-.8746,0,.4848)
	marks.strip("cap",PackedVector3Array([from+Vector3.UP*38.8,from+way*5.8+Vector3.UP*38.8,from+way*11.5+Vector3.UP*38.8]),side,.9,.8)
	marks.strip("foot",PackedVector3Array([from+Vector3.UP*35.55,from+way*5.8+Vector3.UP*35.55,from+way*11.5+Vector3.UP*35.75]),side,.6,1.2)
	for q: Array in [[2.2,36.9,.9],[5.4,37.6,1.1],[9.3,37.2,.8]]:
		marks.put("crack",from+way*q[0]+Vector3.UP*q[1],side,Vector2(q[2],q[2]*1.3),.7,q[0])
	for q: Array in [[7.1,36.95],[8.5,36.95]]:
		marks.put("drip",from+way*q[0]+Vector3.UP*q[1],side,Vector2(.4,.9),1.)
	# 길바닥: 이어 바른 땜질, 가로지른 금, 계단 밑에 고인 때
	for q: Array in [[211.6,-257.3,1.2,.9,.3],[214.6,-259.6,1.0,1.3,.9],[219.9,-262.9,1.3,.9,.2],[223.8,-264.2,1.1,.8,.3],[227.2,-265.2,1.4,.9,.3]]:
		marks.put("stain",Vector3(q[0],34.6,q[1]),Vector3.UP,Vector2(q[2],q[3]),.6,q[4],Color("a3a19a"))
	for q: Array in [[213.3,-259.4,.9,.7],[216.7,-262.1,1.0,.8],[210.4,-256.6,.8,1.1],[222.7,-264.6,.9,.5],[208.2,-255.4,.9,.8]]:
		marks.put("stain",Vector3(q[0],34.6,q[1]),Vector3.UP,Vector2(q[2],q[3]),.75,q[0],Color("4a463a"))
	for q: Array in [[212.4,-257.6,1.2,.5],[216.0,-260.9,1.3,1.4],[218.6,-262.3,1.4,2.3],[224.9,-264.6,1.2,.9],[229.4,-265.9,1.3,.2]]:
		marks.put("crack",Vector3(q[0],34.6,q[1]),Vector3.UP,Vector2(q[2],q[2]),1.,q[3])
	marks.finish()

# --- 풀과 나무 ----------------------------------------------------------------

# 밑까지 고르게 잎을 두른 덤불. 옆과 아래에서 봐도 속이 비치지 않는다.
func shrub(center: Vector3,extent: Vector3,count: int,tints: Array,size: float) -> void:
	masses.append(Transform3D(Basis.from_scale(extent*.50),center))
	for i in count/7:
		var out := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
		var rag := 1.+.15*sin(out.x*7.+center.x*3.)+.13*sin(out.z*9.+out.y*5.)
		var face := out+Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.2,.8),dice.randf_range(-.5,.5))
		sprig(center+out*extent*rag*dice.randf_range(.60,1.),face,dice.randf()*TAU,(.55+.45*size)*dice.randf_range(.75,1.2),leafy(tints))

func ridge_green() -> void:
	# 석축 서쪽 위를 덮은 큰 나무와 덤불. 뒤의 집을 가린다.
	for q: Array in [[Vector3(205.2,39.2,-257.3),Vector3(1.7,1.6,1.4)],[Vector3(203.4,40.4,-256.6),Vector3(1.8,1.9,1.5)],[Vector3(204.3,41.8,-257.9),Vector3(1.6,1.3,1.4)],[Vector3(206.3,38.4,-257.9),Vector3(.9,.8,.7)],[Vector3(202.4,38.6,-254.3),Vector3(1.5,1.4,.9)]]:
		bush(q[0],q[1],4200,["3f6230","4b7038","36562b","5b7d42"],1.1)
	drape(Vector3(204.6,37.9,-254.6),Vector3(207.0,37.85,-256.75),Vector3(.65,0,.76),1.0,3200,GREENS)
	# 화단의 덤불
	for i in 9:
		var t := (i+.5)/9.
		# 문 쪽은 붓꽃과 깃털잎(RidgeGoods.gd)이 보이게 비운다.
		if i<4 and i!=2:
			continue
		var a: Vector2 = (PLANTER[1] as Vector2).lerp(PLANTER[4],t)+Vector2(-.18,.55)
		bush(Vector3(a.x,BED+.32+.12*sin(i*2.3),-a.y),Vector3(.62,.42+.16*absf(sin(i*1.9)),.40),900,GREENS,.75)
	# 길 끝 집 앞의 손질하지 않은 둥근 나무 둘. 계단 양옆의 흙단에서 자란다.
	shrub(Vector3(236.15,35.75,-268.55),Vector3(.60,1.05,1.0),9500,["2f4a28","3a5a2e","274022","466a36"],.72)
	shrub(Vector3(237.55,35.55,-264.85),Vector3(.60,1.15,1.1),9500,["35522c","41622f","2b4526","4f7338"],.72)
	# 고갯길 서쪽 붉은 갓 담 너머를 채운 풀숲과 석축 위로 넘어온 나무
	for q: Array in [[Vector3(240.9,35.9,-262.3),Vector3(1.3,1.7,.8)],[Vector3(242.7,36.6,-263.3),Vector3(1.0,2.5,1.0)],[Vector3(241.7,38.2,-263.2),Vector3(1.2,1.3,.9)]]:
		shrub(q[0],q[1],5200,["4a7332","5b8a3c","3b5e2b","72a048"],1.15)
	for q: Array in [[247.6,37.95,-263.2,1.0],[249.8,38.45,-263.7,1.2],[252.2,38.75,-264.0,1.1],[254.5,39.4,-264.5,1.2]]:
		shrub(Vector3(q[0],q[1],q[2]),Vector3(1.35,.95*q[3],.75),2600,["3f6430","4f7838","33532a","628c44"],1.05)
	# 담 밑과 계단 틈의 잡초
	for line: Array in [[LANE_N,3,6,.10],[RIM,0,8,.12],[PLANTER,1,4,-.12]]:
		for i in range(line[1],line[2]):
			var a: Vector2 = line[0][i]
			var c: Vector2 = line[0][i+1]
			for k in roundi(a.distance_to(c)*1.6):
				var p: Vector2 = a.lerp(c,dice.randf())+Vector2((c-a).y,-(c-a).x).normalized()*(line[3]+dice.randfn()*.03)
				var high := dice.randf_range(.06,.20)
				for m in 9:
					var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.1,.85))
					card(Vector3(p.x,lane_level(p)+.01,-p.y)+turn.y*high*.45,Vector3(.009,high,.003),GREENS[(i+m)%4],turn)
