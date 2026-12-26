extends "res://world/districts/east/TilePath.gd"
## 통로(북 155~176)는 고정한 길이다. docs/world/lane_lock.md 를 보고, 사용자 허락 없이 바꾸지 않는다.
## 학교 건물 밑 통로와 북쪽 타일 계단. N116·N111·N102 사진에서 읽었다.
## 서쪽 높은 석축, 교사를 받치는 콘크리트 보와 기둥, 체육관 앞마당과 문, 돌담 모퉁이에서 갈라지는 두 길이다.
## 난간, 문기둥, 철망, 거울 같은 소품은 PassProps.gd가 놓는다.
## 바닥 자리와 높이는 tools/world/school_pass.py와 같다. 기둥 굵기, 담 높이, 마당 깊이는 사진 비례로 추정했다.
# 길 폭과 방향은 여섯 지점 사진의 타일 줄눈을 한 장씩 따라가며 쟀다. 가운데 여덟 단 자리는 단의 발치를 잇는 비탈로 적었다.
const LANE := [Vector3(241.34,14.84,-155.2),Vector3(241.19,15.30,-158.),Vector3(241.07,15.79,-161.),Vector3(241.12,16.28,-164.),
	Vector3(241.45,16.83,-167.4),Vector3(241.72,17.87,-169.3),Vector3(241.74,18.046,-169.62),Vector3(242.1,18.38,-171.2),Vector3(242.3,18.62,-173.),
	Vector3(242.35,18.75,-174.6),Vector3(242.35,18.80,-176.4)]
# 통로 가운데 여덟 단(N129·N116·N111)
const CLIMB_FOOT := Vector2(241.7,167.4)
const CLIMB_COUNT := 8
const CLIMB_RUN := .2786
const CLIMB_LOW := 16.83
const CLIMB_RISE := .1525
const CLIMB_HEAD := 169.35
const WEST_LINE := [Vector2(240.23,155.2),Vector2(240.25,158.),Vector2(240.27,161.),Vector2(240.40,164.),Vector2(240.57,167.),Vector2(240.86,170.),
	Vector2(241.62,173.),Vector2(241.66,175.4),Vector2(241.55,178.5),Vector2(241.8,181.64),Vector2(241.62,183.),Vector2(240.85,185.2)]
const EAST_LINE := [Vector2(242.15,157.),Vector2(241.92,160.),Vector2(241.85,163.),Vector2(242.05,166.),Vector2(242.45,167.6),Vector2(243.05,169.75)]
const NORTH_LINE := [Vector2(243.95,184.05),Vector2(246.1,184.75),Vector2(248.3,185.45),Vector2(249.94,186.1),Vector2(252.24,187.1),Vector2(255.0,188.3)]
const ROAD_LINE := [Vector2(243.95,184.05),Vector2(243.25,185.95),Vector2(243.3,188.),Vector2(243.35,189.5),Vector2(242.4,192.4),Vector2(241.8,194.4)]
const GULLY_LINE := [Vector2(243.45,175.),Vector2(244.0,178.3),Vector2(244.6,181.2),Vector2(244.95,181.75),Vector2(248.93,183.1),Vector2(252.6,184.55)]
# 이보다 북쪽의 서쪽 석축은 계단 옆 밝은 돌이다.
const STAIR_WALL := 171.5
const STAIR_FOOT := Vector2(242.35,176.4)
const STAIR_UP := Vector2(.1644,.9864)
const STAIR_SIDE := Vector2(.9864,-.1644)
const STAIR_COUNT := 17
const STAIR_RUN := .30
const STAIR_LOW := 18.80
const STAIR_TOP := 21.60
const FORK_FOOT := Vector2(242.75,183.3)
const FORK_UP := Vector2(-.3401,.9404)
const RAMP_FOOT := Vector2(244.5,182.85)
const RAMP_UP := Vector2(.9526,.3043)
const YARD_LEVEL := 18.05
const GYM_FLOOR := 18.70
const DOOR_AT := Vector3(245.3,0,-170.26)
const DOOR_X := Vector3(-.9648,0,.263)
const CONCRETE := "s#6f6b62"
const DARK_CONCRETE := "pass_concrete"
const SLATE_STONE := ["47494b","3d3f40","4c4b4a","424547","525150","36393b","494745","3f4244","504e4c"]
# 통로 쪽에서 갈색으로 묵은 돌(N129·N154)
const RUST_STONE := ["5b524a","524b45","635a51","4d4742","5f574f","574f49","4a4541","675e55"]
const GYM_BEIGE := "2#a8947c"
const CREAM_STEEL := "cfc5a4"
const PALE_GREEN := "8fb59a"
const FENCE_GREEN := "3f8273"
const RAIL_STEEL := "b4b8b8"
const GALVANIZED := "9da2a2"
const StoneFace := preload("res://world/districts/east/StoneFace.gd")
const TracedWall := preload("res://world/districts/east/TracedWall.gd")
# 사진에서 재어 쌓은 석축의 돌빛과 거칠기
const SOUTH_FOOT := [Vector2(241.28,149.58),Vector2(241.22,150.47),Vector2(241.15,151.33),Vector2(241.0,152.2),Vector2(240.82,153.13),Vector2(240.58,154.1),Vector2(240.44,155.17)]
const TRACED := {"base":"777673","rough":.030,"gap":.006,"worn":.020,"joint":"1f1c18","sunk":.055,"uneven":.026,"tilt":.09,"fine":.035,"old":.7,"pits":1.,"vivid":1.6,"hue":1.15}
var fences: Array[Transform3D] = []
var tan_rubble: ShaderMaterial

func part_material(tint: String) -> Material:
	if tint==DARK_CONCRETE:
		var damp := HarePassMarks.damp_concrete()
		return damp if damp!=null else super.part_material("s#55565a")
	return tan_rubble if tint=="tan_rubble" else super.part_material(tint)

func build_pass(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	# 절 담 밑의 볕에 바랜 황갈색 막돌(N102)
	tan_rubble = rubble.duplicate()
	var sunned := Shader.new()
	sunned.code = HareSwap.text(tan_rubble.shader.code,["	ROUGHNESS = .95;","	ALBEDO *= vec3(1.44,1.25,1.0);\n	ROUGHNESS = .95;"])
	tan_rubble.shader = sunned
	level_of = height
	surface_from = village
	gear = HareStreetProps.new()
	gear.name = "PassGear"
	add_child(gear)
	lane_paving()
	west_stones(village)
	east_ledge(village)
	stair_walls(village)
	close("PassWall_")
	overpass()
	close("PassBeam_")
	tile_stairs(village)
	forks(village)
	close("PassSteps_")
	gully(village)
	close("PassTop_")
	yard_front()
	close("PassYard_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	gear.finish()
	mesh_panels()
	close("PassSmall_")
	HarePassMarks.build(self,village,lane_height)
	HareSchoolEnd.raise(self,village)

func turn_of(a: Vector2,c: Vector2) -> Basis:
	var u := (c-a).normalized()
	var axis := Vector3(u.x,0,-u.y)
	return Basis(axis,Vector3.UP,axis.cross(Vector3.UP))

func spot(origin: Vector2,up: Vector2,s: float,d: float,y: float) -> Vector3:
	# up에서 오른쪽으로 d
	var p := origin+up*s+Vector2(up.y,-up.x)*d
	return Vector3(p.x,y,-p.y)

func lane_at(run: float) -> Vector3:
	for i in LANE.size()-1:
		var a: Vector3 = LANE[i]
		var c: Vector3 = LANE[i+1]
		var long := Vector2(c.x-a.x,c.z-a.z).length()
		if run<=long or i==LANE.size()-2:
			return a.lerp(c,run/long)
		run -= long
	return LANE[-1]

func lane_height(north: float) -> float:
	for i in LANE.size()-1:
		if north<=-LANE[i+1].z:
			return lerpf(LANE[i].y,LANE[i+1].y,clampf((north+LANE[i].z)/(LANE[i].z-LANE[i+1].z),0.,1.))
	return LANE[-1].y

# 기울어진 네모판 하나. 줄눈은 오르는 방향을 따른다.
func tile_quad(rows: Array,origin: Vector2,up: Vector2,s0: float,s1: float,d0: float,d1: float,y0: float,y1: float) -> void:
	rows.append([[spot(origin,up,s0,d0,y0),Vector2(s0,d0)],[spot(origin,up,s1,d0,y1),Vector2(s1,d0)],
		[spot(origin,up,s1,d1,y1),Vector2(s1,d1)],[spot(origin,up,s0,d1,y0),Vector2(s0,d1)]])

func line_x(line: Array,north: float) -> float:
	for i in line.size()-1:
		if north<=line[i+1].y:
			return lerpf(line[i].x,line[i+1].x,clampf((north-line[i].y)/(line[i+1].y-line[i].y),0.,1.))
	return line[-1].x

func lane_paving() -> void:
	var cells := []
	# 어귀 타일 길(TilePath.gd)의 끝에서 줄눈을 이어받는다. 여덟 단 자리는 비우고 위턱에서 다시 잇는다.
	var joint := route_at(ROUTE.size()-1.)
	var run := 0.
	for i in ROUTE.size()-1:
		run += (ROUTE[i] as Vector2).distance_to(ROUTE[i+1])
	var stops := []
	for i in 15:
		stops.append(lerpf(155.28,CLIMB_FOOT.y+.03,i/14.))
	for i in 9:
		stops.append(lerpf(CLIMB_HEAD+.26,176.5,i/8.))
	for i in stops.size()-1:
		if i==14:
			continue
		var cell := []
		for n: float in [stops[i],stops[i+1]]:
			var y := lane_height(n)+.018
			# 양끝은 돌면 밑으로 조금 넣어 틈이 비치지 않게 한다.
			var left := line_x(WEST_LINE,n)-.35
			var right := line_x(EAST_LINE,n)+.30 if n<169.75 else lerpf(243.05,243.6,clampf((n-169.75)/6.4,0.,1.))
			# 줄눈은 서쪽 석축과 나란히 간다.
			var at := joint.x-line_x(WEST_LINE,joint.y)+.35
			cell.append([Vector3(left,y,-n),Vector2(run+n-joint.y,at)*TILE_FIT])
			cell.append([Vector3(right,y,-n),Vector2(run+n-joint.y,at-(right-left))*TILE_FIT])
		cells.append([cell[0],cell[2],cell[3],cell[1]])
	HareLaneTiles.lay(self,cells.slice(0,14),grain,"PassPaving",HareLaneTiles.COARSE)
	HareLaneTiles.lay(self,cells.slice(14),grain,"PassPavingUp",HareLaneTiles.COARSE)
	climb()

# 통로 가운데의 여덟 단. 좌우 끝은 두 석축 속으로 들어간다. 위턱 뒤의 길바닥은 마지막 디딤판에 바로 닿는다.
func climb() -> void:
	const HALF := 1.25
	step_blocks(CLIMB_FOOT,Vector2.DOWN,CLIMB_COUNT,CLIMB_RUN,CLIMB_LOW,CLIMB_RISE,HALF)
	HareTileSteps.flight(self,surface_from,CLIMB_FOOT,Vector2.DOWN,CLIMB_COUNT,CLIMB_RUN,CLIMB_LOW,CLIMB_RISE,HALF,"ClimbSteps",.112)
	# 위쪽 길의 마당 쪽 옆면. 길이 마당보다 높아 콘크리트 턱이 드러난다.
	for i in 14:
		var a := lerpf(169.5,176.5,i/14.)
		var c := lerpf(169.5,176.5,(i+1)/14.)
		var edge := lerpf(243.05,243.6,clampf((a-169.75)/6.4,0.,1.))
		prism([Vector2(edge-.5,a),Vector2(edge+.06,a),Vector2(edge+.08,c),Vector2(edge-.5,c)],17.4,lane_height(a)+.012,"s#75716a")

func grate(p: Vector3,up: Vector2,size: Vector2,rise := 0.) -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(up.y,-up.x))*Basis(Vector3.RIGHT,atan2(rise,.8))
	piece(p,Vector3(size.x,.02,size.y),"26282a",turn)
	for i in int(size.x/.05):
		piece(p+turn*Vector3(-size.x*.5+.03+i*.05,.012,0),Vector3(.018,.014,size.y),"565a5c",turn)

# 막돌 벽. 줄을 1.1m 안팎으로 나누어 아래로 갈수록 조금 나오게 쌓는다.
func stones(line: Array,low: Callable,top: Callable,facing: float,lean: float,cap: String,kind := "rubble") -> void:
	for k in line.size()-1:
		var from: Vector2 = line[k]
		var to: Vector2 = line[k+1]
		var turn := turn_of(from,to)
		var count := maxi(1,roundi(from.distance_to(to)/1.1))
		for i in count:
			var a := from.lerp(to,float(i)/count)
			var c := from.lerp(to,float(i+1)/count)
			var m := (a+c)*.5
			var y0: float = low.call(m)-.45
			var y1: float = top.call(m)
			var tilt := turn*Basis(Vector3.RIGHT,-lean*facing)
			piece(Vector3(m.x,(y0+y1)*.5,-m.y),Vector3(a.distance_to(c)+.14,y1-y0,.46),kind,tilt)
			if cap!="":
				piece(Vector3(m.x,y1+.14,-m.y)-turn.z*facing*(lean*(y1-y0)*.5),Vector3(a.distance_to(c)+.04,.34,.40),cap,turn)

func pass_low(p: Vector2) -> float:
	if p.y<STAIR_FOOT.y:
		return lane_height(p.y)
	return minf(STAIR_TOP,STAIR_LOW+(p.y-STAIR_FOOT.y)/5.1*(STAIR_TOP-STAIR_LOW))

# 남쪽 끝은 난간이 선 낮은 단이고, 159m 언저리에서 곡선을 그리며 교사 높이로 솟는다(N129).
func west_top(p: Vector2) -> float:
	return lerpf(19.05,22.85,smoothstep(157.9,160.,p.y))

# N129. 돌 하나하나를 따로 놓은 석축면. 위로 갈수록 LEAN만큼 뒤로 눕는다.
func west_stones(village: Node3D) -> void:
	const LEAN_WEST := .115
	var line: Array[Vector2] = []
	for i in WEST_LINE.size()-1:
		var a: Vector2 = WEST_LINE[i]
		var c: Vector2 = WEST_LINE[i+1]
		var count := maxi(1,ceili(a.distance_to(c)/(.45 if a.y<160.5 else 1.2)))
		for k in count:
			line.append(a.lerp(c,float(k)/count))
	line.append(WEST_LINE[-1])
	var bases := []
	var tops := []
	for i in line.size():
		var p := line[i]
		var u := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var inward := Vector3(-u.y,0,-u.x)
		var y0 := pass_low(p)
		var y1 := west_top(p)
		# 갈림길 모퉁이에서는 돌면을 세우고 조금 내어 뒤의 흙이 비어져 나오지 않게 한다.
		var upright := smoothstep(180.2,182.4,p.y)
		var face := Vector3(p.x,0,-p.y)-inward*.20*upright
		bases.append(face+Vector3.UP*y0)
		tops.append(face+Vector3.UP*y1+inward*LEAN_WEST*(y1-y0)*(1.-upright))
		if i==0:
			continue
		# 갓돌과 벽 속
		var from: Vector3 = tops[i-1]
		var to: Vector3 = tops[i]
		var n := maxi(1,roundi(from.distance_to(to)/.75))
		for k in n:
			if p.y>STAIR_WALL:
				break
			span(from.lerp(to,float(k)/n)+inward*.16+Vector3.UP*.07,from.lerp(to,(k+.985)/n)+inward*.16+Vector3.UP*.07,.36,.15,["s#7d7870","s#736e66","s#87827a"][(i+k)%3])
		var core: Vector3 = (from+to+bases[i-1]+bases[i])*.25+inward*.34
		var low: float = minf((bases[i-1] as Vector3).y,(bases[i] as Vector3).y)-.4
		var high := minf(from.y,to.y)
		var flat := (to-from).slide(Vector3.UP).normalized()
		core.y = (low+high)*.5
		piece(core,Vector3(Vector2(to.x-from.x,to.z-from.z).length()+.14,high-low,.42),"s#5f5a52",Basis(flat,Vector3.UP,flat.cross(Vector3.UP))*Basis(Vector3.RIGHT,-LEAN_WEST))
	var cut := line.find_custom(func(p: Vector2) -> bool: return p.y>STAIR_WALL)
	var fork := line.find_custom(func(p: Vector2) -> bool: return p.y>180.9)
	# 통로 안에서 두 돌빛이 섞이며 바뀐다.
	var blend := line.find_custom(func(p: Vector2) -> bool: return p.y>167.5)
	# 통로 쪽은 돌의 모양과 자리를 N136·N129 사진에서 하나씩 재어 쌓는다.
	# 타일 골목(TilePath.gd)의 벽과 한 면으로 이어지도록 남쪽 여섯 점부터 시작해 기울기를 서서히 바꾼다.
	var footing := []
	var heads := []
	var crest := []
	var run := []
	for p: Vector2 in SOUTH_FOOT:
		footing.append(Vector3(p.x,14.84-(155.2-p.y)*.2,-p.y))
		heads.append(Vector3(p.x-.075*(22.85-footing[-1].y),22.85,-p.y))
		crest.append(16.7+(p.y-135.)*.095)
		run.append(p.y)
	for i in blend+1:
		var foot: Vector3 = bases[i]
		var head := foot.lerp(tops[i],(22.85-foot.y)/(tops[i].y-foot.y))
		var near := 1.-smoothstep(155.2,157.4,line[i].y)
		footing.append(foot+Vector3.RIGHT*.20*near)
		heads.append(head+Vector3.RIGHT*(.20+.03*(22.85-foot.y))*near)
		crest.append(tops[i].y)
		run.append(line[i].y)
	TracedWall.build(self,"passage",footing,heads,run,"PassStoneWest",TRACED.merged({"crest":crest}))
	# 계단 옆은 볕에 바랜 밝은 화강암, 갈림길 쪽은 더 큰 회색 돌이다(N111 h315, N102 h270).
	for i in range(cut,line.size()):
		tops[i] = (bases[i] as Vector3).lerp(tops[i],(22.80-bases[i].y)/(tops[i].y-bases[i].y))
	StoneFace.wall(self,village,bases.slice(blend,fork+1),tops.slice(blend,fork+1),1.,.36,HareTileSteps.PALE,"StepStoneWest",111,1.,.7,{"laid":-39.,"plain":true,"fade":2.2,"from":StoneFace.OLD,"mortar":"6e6f69","swell":.5})
	StoneFace.wall(self,village,bases.slice(fork),tops.slice(fork),1.,.62,HareTileSteps.BLUE,"ForkStoneWest",102,1.,.5,{"plain":true})
	var nodes := []
	for i in range(cut,line.size()):
		var u := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var out := Vector3(u.y,0,u.x)
		nodes.append([Vector3(tops[i].x,0,tops[i].z)-out*.20,out,22.80,23.20])
	HareAlleyWall.build(self,nodes,1.05)
	StoneFace.weeds(self,bases,tops,1.,90,129)
	# 교사 높이로 솟은 석축 뒤를 채운다. 뒤로 누운 돌면보다 앞으로 나오지 않게 물린다.
	for i in range(1,3):
		var a: Vector2 = WEST_LINE[i]+Vector2(-1.08,2.2 if i==1 else 0.)
		var c: Vector2 = WEST_LINE[i+1]+Vector2(-1.08,0)
		prism([a,c,c+Vector2(-1.6,0),a+Vector2(-1.6,0)],18.4,22.86,"s#6f6a5c")
	# 낮은 단 위의 회색 난간 울타리
	fence_line([Vector2(239.5,154.9),Vector2(239.53,156.5)],[19.2,19.2],1.0,GALVANIZED)
	prism([Vector2(239.75,154.6),Vector2(239.7,158.4),Vector2(238.0,158.4),Vector2(238.0,154.6)],15.,18.98,"s#6f6a5c")
	# 콘크리트 턱과 벽 사이를 흙으로 채운다. 밖은 교사 옆 마당이다.
	for i in range(3,9):
		var a: Vector2 = WEST_LINE[i]
		var c: Vector2 = WEST_LINE[i+1]
		# 뒤로 누운 돌면보다 앞으로 나오지 않게 기운 만큼 물린다.
		var ia := Vector2(-LEAN_WEST*(west_top(a)-pass_low(a))-.22,0)
		var ic := Vector2(-LEAN_WEST*(west_top(c)-pass_low(c))-.22,0)
		prism([a+ia,c+ic,c+Vector2(-2.3,0),a+Vector2(-2.3,0)],20.5,23.12,"s#6f6a5c")

# 곧은 굵은 관. joints는 이음매 자리(0~1)다.
func drain_pipe(foot: Vector3,head: Vector3,r: float,joints: Array,tint:="d5d6d0") -> void:
	var way := (head-foot).normalized()
	var side := way.cross(Vector3.BACK).normalized()
	var ring := func(a: Vector3,c: Vector3,wide: float,color: String) -> void:
		if not tubes.has(color):
			tubes[color] = []
		tubes[color].append(Transform3D(Basis(side*wide,c-a,side.cross(way)*wide),(a+c)*.5))
	ring.call(foot,head,r,tint)
	for t: float in joints:
		var p := foot.lerp(head,t)
		ring.call(p-way*.07,p+way*.07,r*1.14,tint)
		ring.call(p+way*.075,p+way*.10,r*1.05,"4c4a46")
	feet.append(foot)

# 체육관 쪽: 자연석 기단, 얇은 콘크리트 턱, 회색 철망(N129)
func east_ledge(village: Node3D) -> void:
	const TOP := 19.5
	const LEAN_EAST := .075
	# 어귀의 굽은 담(SchoolFront.gd)까지 같은 돌로 잇는다.
	var line: Array[Vector2] = [Vector2(247.62,154.69),Vector2(245.95,153.87),Vector2(244.5,153.42),Vector2(243.2,153.65),Vector2(242.5,154.4),Vector2(242.24,155.5),Vector2(242.17,156.2)]
	for i in EAST_LINE.size()-1:
		line.append(EAST_LINE[i])
		line.append(((EAST_LINE[i] as Vector2)+EAST_LINE[i+1])*.5)
	line.append(EAST_LINE[-1])
	var bases := []
	var tops := []
	for i in line.size():
		var p := line[i]
		var u := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var y0 := lane_height(p.y)
		var y1 := TOP-.40
		bases.append(Vector3(p.x,y0,-p.y))
		tops.append((bases[i] as Vector3)+Vector3(u.y,0,u.x)*lerpf(.022,LEAN_EAST,smoothstep(157.,159.5,p.y))*(y1-y0)+Vector3.UP*(y1-y0))
	# 골목 쪽은 짙은 잿빛이고(N138) 통로로 돌아들면 갈색으로 묵었다(N129).
	# 모퉁이를 돌면 네모에 가까운 큰 돌을 비스듬히 끼웠다(N129 h45).
	var bend := line.find_custom(func(p: Vector2) -> bool: return p.y>157.2)
	StoneFace.wall(self,village,bases.slice(0,bend+1),tops.slice(0,bend+1),-1.,.24,StoneFace.RUST,"PassStoneEast",130,1.,1.,
		{"plain":true,"fade":6.,"from":SLATE_STONE,"crag":[1.2,99.],"swell":.3,"mortar":"2e2d2b"})
	StoneFace.wall(self,village,bases.slice(bend),tops.slice(bend),-1.,.31,RUST_STONE,"PassStoneEastInner",131,1.,1.,
		{"plain":true,"laid":-34.,"swell":.4,"crag":[.7,7.],"mortar":"2a2824"})
	StoneFace.weeds(self,bases,tops,-1.,26,130)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	for i in tops.size()-1:
		StoneFace.cement(st,tops[i]+Vector3(.12,-.02,0),tops[i+1]+Vector3(.12,-.02,0),.42,.26,rng,"8b8474","3f3b2f",.9)
	StoneFace.cement_done(st,self,village,"PassParapet")
	for k in EAST_LINE.size()-1:
		var a: Vector2 = EAST_LINE[k]
		var c: Vector2 = EAST_LINE[k+1]
		var turn := turn_of(a,c)
		var m := (a+c)*.5
		piece(Vector3(m.x+.40,(TOP+14.8)*.5-.05,-m.y),Vector3(a.distance_to(c)+.05,TOP-14.8,.30),"s#5f5a52",turn)
		# 턱 안쪽 바닥
		var back := 246.2-(m.y-160.)*.262
		prism([a+Vector2(.5,0),Vector2(back+.3,a.y),Vector2(back-.2,c.y),c+Vector2(.5,0)],17.6,18.80,"s#77736a")

# 체육관 옆 낮은 마당의 돌면(N102 h090, N111 h045). 신사 담 모퉁이는 TempleWall.gd가 만든다.
func stair_walls(village: Node3D) -> void:
	# 도랑 쪽
	var feet_line := []
	var tops_line := []
	var low_line := HareTileSteps.offset_line(GULLY_LINE,.30)
	for i in GULLY_LINE.size():
		var p: Vector2 = GULLY_LINE[i]
		var y1 := gully_top(p.y) if p.y<181.3 and p.x<244.7 else lerpf(21.62,22.50,clampf((p.x-244.7)/4.,0.,1.))
		feet_line.append(Vector3(low_line[i].x,17.95,-low_line[i].y))
		tops_line.append(Vector3(low_line[i].x,maxf(y1+.02,18.05),-low_line[i].y)-Vector3(0,0,.0))
	StoneFace.wall(self,village,feet_line,tops_line,1.,.30,StoneFace.RUST,"GullyStone",112,1.,.8,{"laid":-30.,"plain":true})
	# 교사 벽선에서 석축으로 흘러내린 콘크리트
	var skirt_feet := []
	var skirt_tops := []
	# 통로 쪽 옆면을 돌면까지 막는다.
	var end := line_x(WEST_LINE,173.6)
	skirt_feet.append(Vector3(end-.115*(19.75-lane_height(173.6))-.05,19.75,-173.6))
	skirt_tops.append(Vector3(end-.115*(23.5-lane_height(173.6))-.05,23.5,-173.6))
	for item: Array in [[173.6,19.75],[174.4,20.35],[175.3,21.05],[176.3,21.9],[177.4,22.75]]:
		var n: float = item[0]
		var y: float = item[1]
		var x := line_x(WEST_LINE,n)
		skirt_feet.append(Vector3(x-.115*(y-lane_height(n))+.075,y,-n))
		skirt_tops.append(Vector3(maxf(244.2-.2911*(n-166.1)+.18,x-.2),23.5,-n))
	HareTileSteps.skirt(self,village,skirt_feet,skirt_tops,"PassSkirt")

# 계단 오른쪽 턱의 윗선. 발치 앞에서는 길 높이다.
func gully_top(north: float) -> float:
	return STAIR_LOW+maxf(0.,north-STAIR_FOOT.y)/4.9*(STAIR_TOP-STAIR_LOW)-.06

func fence_line(line: Array,base: Array,tall: float,tint: String) -> void:
	for k in line.size()-1:
		var from: Vector2 = line[k]
		var to: Vector2 = line[k+1]
		var count := maxi(1,roundi(from.distance_to(to)/1.6))
		for i in count+1:
			var p := from.lerp(to,float(i)/count)
			var y := lerpf(base[k],base[k+1],float(i)/count)
			piece(Vector3(p.x,y+tall*.5,-p.y),Vector3(.05,tall,.05),tint)
			if i==count:
				break
			var q := from.lerp(to,float(i+1)/count)
			var next := lerpf(base[k],base[k+1],float(i+1)/count)
			var g := Vector3(p.x,y,-p.y)
			var h := Vector3(q.x,next,-q.y)
			for up: float in [.10,tall-.02]:
				span(g+Vector3.UP*up,h+Vector3.UP*up,.034,.034,tint)
			fences.append(Transform3D(Basis(h-g,Vector3.UP*(tall-.1),(h-g).cross(Vector3.UP).normalized()),(g+h)*.5+Vector3.UP*(tall*.5+.04)))

func mesh_panels() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	var quad_mesh := QuadMesh.new()
	quad_mesh.material = mat
	var batch := MultiMesh.new()
	batch.mesh = quad_mesh
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = fences.size()
	for i in fences.size():
		batch.set_instance_transform(i,fences[i])
	var node := MultiMeshInstance3D.new()
	node.name = "PassMesh"
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 교사를 받치는 바닥판과 보, 기둥. 교사 동쪽 벽선은 (244.2,166.1)에서 서북쪽으로 간다.
func overpass() -> void:
	var corner := Vector2(244.2,166.1)
	var north := Vector2(-.2795,.9601)
	var west := Vector2(-.9615,-.2747)
	prism([corner,corner+north*11.8,corner+north*11.8+Vector2(-1.4,0),corner+west*5.6],22.75,23.32,DARK_CONCRETE)
	var beam := func(a: Vector2,c: Vector2,low: float,high: float,thick: float) -> void:
		var m := (a+c)*.5
		piece(Vector3(m.x,(low+high)*.5,-m.y),Vector3(a.distance_to(c),high-low,thick),DARK_CONCRETE,turn_of(a,c))
	# 바깥 두 면의 깊은 보와 안쪽의 가로 보
	beam.call(corner+west*5.4,corner-west*.10,21.75,23.62,.42)
	# 북쪽 끝은 석축 앞에 늘어지지 않게 계단 발치에서 얕아진다.
	beam.call(corner-north*.1,corner+north*9.2,21.55,23.62,.40)
	beam.call(corner+north*9.2,corner+north*11.6,22.95,23.62,.40)
	for s: float in [3.4,6.8]:
		var a := corner+north*s
		beam.call(a,a+west*(5.0-s*.28),22.1,22.8,.34)
	# 길가의 굵은 기둥. 모양은 PassMarks.gd가 만든다.
	var turn := Basis(Vector3.UP,.10)
	for s: float in [-.38,0.,.38]:
		feet.append(HarePassMarks.PILLAR+Basis(Vector3.UP,HarePassMarks.PILLAR_TURN)*Vector3(0,0,s)+Vector3.UP*18.1)
	# 체육관 모퉁이 쪽 기둥
	piece(Vector3(243.62,20.3,-169.2),Vector3(.42,3.4,.42),DARK_CONCRETE,turn)

# 화강암 코를 붙인 타일 계단과 오른쪽의 두 줄 손잡이
func tile_stairs(village: Node3D) -> void:
	var rows := []
	step_blocks(STAIR_FOOT,STAIR_UP,STAIR_COUNT,STAIR_RUN,STAIR_LOW,(STAIR_TOP-STAIR_LOW)/STAIR_COUNT,1.30)
	HareTileSteps.flight(self,village,STAIR_FOOT,STAIR_UP,STAIR_COUNT,STAIR_RUN,STAIR_LOW,(STAIR_TOP-STAIR_LOW)/STAIR_COUNT,1.30,"PassSteps")
	# 갈림 바닥
	var y := STAIR_TOP+.012
	var cross := [Vector2(241.95,181.58),Vector2(241.72,182.2),Vector2(241.78,182.95),Vector2(243.69,183.64),Vector2(244.17,183.95),Vector2(244.85,181.8),Vector2(244.4,181.2)]
	for i in range(1,cross.size()-1):
		var cell := []
		for k: int in [0,i,i+1,i+1]:
			cell.append([Vector3(cross[k].x,y,-cross[k].y),cross[k]])
		rows.append(cell)
	prism([Vector2(241.55,181.3),Vector2(241.5,183.1),Vector2(243.4,184.15),Vector2(244.35,184.1),Vector2(245.05,181.9),Vector2(244.6,181.0)],20.4,STAIR_TOP,DARK_CONCRETE)
	prism([Vector2(240.55,184.6),Vector2(240.5,187.5),Vector2(243.15,187.5),Vector2(243.1,185.3)],21.4,22.60,DARK_CONCRETE)
	HareLaneTiles.lay(self,rows,grain,"PassStairTiles",HareLaneTiles.COARSE)
	# 계단 오른쪽 콘크리트 갓과 손잡이
	var low := spot(STAIR_FOOT,STAIR_UP,-.25,1.38,STAIR_LOW+.10)
	var high := spot(STAIR_FOOT,STAIR_UP,5.25,1.38,STAIR_TOP+.12)
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chance := RandomNumberGenerator.new()
	chance.seed = 111
	StoneFace.cement(kerb,low-Vector3.UP*.40,high-Vector3.UP*.40,.62,.27,chance,"8e8a80","4a463c",.55)
	StoneFace.cement_done(kerb,self,village,"StepKerb")
	for i in 18:
		var p := low.lerp(high,i/17.)
		feet.append(Vector3(p.x,p.y,p.z))

# 타일 단 속을 채우는 콘크리트
func step_blocks(origin: Vector2,up: Vector2,count: int,run: float,low: float,rise: float,half: float) -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(up.y,-up.x))
	for i in count:
		piece(spot(origin,up,(i+.5)*run+.06,0.,low+rise*(i+1)-.45),Vector3(half*2.-.01,.88,run+.06),"s#57534c",turn)

# 서북쪽 짧은 단과 동쪽 타일 비탈
func forks(village: Node3D) -> void:
	var rows := []
	step_blocks(FORK_FOOT,FORK_UP,6,.36,STAIR_TOP,.165,1.02)
	HareTileSteps.flight(self,village,FORK_FOOT,FORK_UP,6,.36,STAIR_TOP,.165,1.02,"ForkSteps")
	for i in 4:
		tile_quad(rows,FORK_FOOT,FORK_UP,2.12+i*.5,2.12+(i+1)*.5,-1.05,1.0,lerpf(22.605,22.925,i/4.),lerpf(22.605,22.925,(i+1)/4.))
	# 서쪽 담까지 넓어지는 자리
	for i in 3:
		tile_quad(rows,FORK_FOOT,FORK_UP,2.12+i*.75,2.12+(i+1)*.75,-1.75,-1.05,lerpf(22.60,22.92,i/3.),lerpf(22.60,22.92,(i+1)/3.))
	HareLaneTiles.lay(self,rows,grain,"PassForkTiles",HareLaneTiles.COARSE)
	rows = []
	for i in 9:
		tile_quad(rows,RAMP_FOOT,RAMP_UP,i*.5,(i+1)*.5,-1.14,1.10,lerpf(21.765,22.60,minf(1.,i*.5/4.35)),lerpf(21.765,22.60,minf(1.,(i+1)*.5/4.35)))
	HareLaneTiles.lay(self,rows,grain,"PassRampTiles",HareLaneTiles.COARSE)
	var turn := turn_of(Vector2.ZERO,Vector2(RAMP_UP.y,-RAMP_UP.x))
	piece(spot(RAMP_FOOT,RAMP_UP,.02,0.,21.68),Vector3(2.24,.17,.10),"s#8b877d",turn)
	for k in 2:
		var s := 2.2+k*2.3
		piece(spot(RAMP_FOOT,RAMP_UP,s,0.,20.9+k*.35),Vector3(2.2,1.2,2.4),DARK_CONCRETE,turn)
	# 비탈 왼쪽의 좁은 콘크리트 도랑턱
	span(spot(RAMP_FOOT,RAMP_UP,-.1,-1.2,21.84),spot(RAMP_FOOT,RAMP_UP,4.4,-1.2,22.68),.16,.22,CONCRETE)
	for s: float in [.9,1.4,1.9,2.4,2.9]:
		feet.append(spot(FORK_FOOT,FORK_UP,s,.98,22.2))

# 계단·비탈과 체육관 북쪽 벽 사이의 낮은 바닥
func gully(village: Node3D) -> void:
	prism([Vector2(243.4,175.),Vector2(244.0,178.3),Vector2(244.85,178.6),Vector2(243.9,175.)],17.3,18.0,"s#6f6b62")
	prism([Vector2(244.0,178.2),Vector2(244.6,181.2),Vector2(245.0,181.8),Vector2(245.6,178.7),Vector2(244.85,178.4)],17.3,18.35,"s#6f6b62")
	prism([Vector2(245.0,178.5),Vector2(244.9,181.8),Vector2(248.93,183.2),Vector2(252.6,184.3),Vector2(252.6,180.5)],17.3,18.42,"s#7a4f49")
	var ground := func(_p: Vector2) -> float: return 18.3
	var top := func(p: Vector2) -> float:
		if p.y<181.3 and p.x<244.7:
			return gully_top(p.y)
		return lerpf(21.62,22.50,clampf((p.x-244.7)/4.,0.,1.))
	var inner := func(p: Vector2) -> float: return top.call(p)-.35
	stones(GULLY_LINE,ground,inner,1.,.04,"s#6d695f","s#4d483f")
	# 비탈 바깥쪽 철판 가림과 손잡이
	var from := spot(RAMP_FOOT,RAMP_UP,.05,1.22,21.90)
	var to := spot(RAMP_FOOT,RAMP_UP,4.3,1.22,22.75)
	var panel := SurfaceTool.new()
	panel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chance := RandomNumberGenerator.new()
	chance.seed = 102
	StoneFace.cement(panel,from-Vector3.UP*.45,to-Vector3.UP*.45,1.0,.15,chance,"8a8478","4a4539",.5)
	# 계단 옆 턱의 끝과 비탈 판 사이를 잇는다.
	var kerb_end := spot(STAIR_FOOT,STAIR_UP,5.20,1.38,STAIR_TOP-.28)
	StoneFace.cement(panel,kerb_end,from-Vector3.UP*.45,.80,.22,chance,"8a8478","4a4539",.5)
	StoneFace.cement_done(panel,self,village,"RampPanel")
	for i in 12:
		feet.append(from.lerp(to,i/11.))
	for i in 9:
		feet.append(to+Vector3(3.2,.02,-1.12)*(i/8.))

# 막돌 석축 위에 크림색 흙벽과 기와를 얹은 담
func plaster_wall(line: Array,low: Callable,top: Callable,facing: float) -> void:
	stones(line,low,top,facing,.07,"","s#5b5243")
	var feet_line := []
	var tops_line := []
	for p: Vector2 in line:
		var y0: float = low.call(p)
		var y1: float = top.call(p)
		var out := turn_of(line[0],line[1]).z*facing
		feet_line.append(Vector3(p.x,y0,-p.y)+out*(.24+.035*(y1-y0)))
		tops_line.append(Vector3(p.x,y1,-p.y)+out*(.24-.035*(y1-y0)))
	StoneFace.weeds(self,feet_line,tops_line,facing,14,102)
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var turn := turn_of(a,c)
		var m := (a+c)*.5
		var y: float = top.call(m)
		var shift := turn.z*-facing*.17
		var long := a.distance_to(c)
		piece(Vector3(m.x,y+.42,-m.y)+shift,Vector3(long+.10,.92,.30),"2#e0d5b8",turn)
		piece(Vector3(m.x,y-.02,-m.y)+shift,Vector3(long+.12,.10,.40),"s#5d5950",turn)
		piece(Vector3(m.x,y+.91,-m.y)+shift,Vector3(long+.12,.07,.62),"3b2f27",turn)
		for s: float in [-1.,1.]:
			var slant := turn*Basis(Vector3.RIGHT,s*.42)
			piece(Vector3(m.x,y+1.03,-m.y)+shift+turn.z*s*.20,Vector3(long+.14,.05,.46),TILE,slant)
		var tiles := int(long/.24)
		for j in tiles:
			var p := a.lerp(c,(j+.5)/tiles)
			for s: float in [-1.,1.]:
				var slant := turn*Basis(Vector3.RIGHT,s*.42)
				piece(Vector3(p.x,y+1.075,-p.y)+shift+turn.z*s*.20,Vector3(.075,.05,.47),"4a4e52",slant)
		piece(Vector3(m.x,y+1.17,-m.y)+shift,Vector3(long+.14,.13,.17),"33373a",turn)

# 체육관 앞마당: 벽돌 문기둥, 연두색 쇠문, 네 단 위의 유리문, 위층 작은 창 둘
func yard_front() -> void:
	prism([Vector2(243.0,169.7),Vector2(243.4,175.05),Vector2(245.75,175.1),Vector2(246.95,170.7)],17.3,YARD_LEVEL,"s#75716a")
	prism([Vector2(243.4,175.),Vector2(244.05,178.3),Vector2(244.85,178.6),Vector2(245.8,175.)],17.3,YARD_LEVEL+.002,"s#75716a")
	# 길에서 마당으로 내려서는 낮은 두 단
	prism([Vector2(243.2,171.75),Vector2(243.62,171.75),Vector2(243.62,173.45),Vector2(243.3,173.45)],17.5,18.39,"s#7b766c")
	prism([Vector2(243.6,171.75),Vector2(243.92,171.75),Vector2(243.92,173.45),Vector2(243.6,173.45)],17.5,18.22,"s#7b766c")
	# 문이 있는 면. x는 동쪽 끝에서 서쪽으로 잰다.
	frame(DOOR_AT,DOOR_X)
	# 학교 뼈대의 벽기둥(.17)이 비치지 않을 만큼 앞으로 낸다.
	b(0,20.05,.09,3.42,2.75,.20,GYM_BEIGE)
	b(0,22.75,.06,3.42,2.65,.12,"2#a59a80")
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet_face(face,Vector3(-1.74,21.44,.235),Vector3(1.74,21.44,.235),27.05)
	HareTileSteps.porch_face(self,face,grain,wall)
	b(0,21.38,.62,3.5,.16,1.25,"s#8f8673")
	b(0,21.27,.62,3.4,.06,1.2,"6d6455")
	for x: float in [-.35,.95]:
		b(x,22.95,.24,.52,.62,.04,"33424c")
		b(x,22.95,.265,.52,.03,.03,RAIL_STEEL)
		for s: float in [-1.,1.]:
			b(x+s*.27,22.95,.265,.04,.68,.05,RAIL_STEEL)
			b(x,22.95+s*.33,.265,.58,.04,.05,RAIL_STEEL)
	# 알루미늄 두 짝 문과 옆 유리, 위쪽 흐린 유리
	wall = wall.translated_local(Vector3(0,0,.10))
	b(0,19.95,.11,2.36,2.52,.03,"353a3a")
	b(0,20.86,.14,2.24,.56,.02,"555a54")
	for x: float in [-1.16,-.42,.42,1.16]:
		b(x,19.93,.16,.06,2.5,.07,RAIL_STEEL)
	for y: float in [18.76,20.55,21.18]:
		b(0,y,.16,2.38,.06,.07,RAIL_STEEL)
	b(0,19.93,.165,.05,1.24,.05,RAIL_STEEL)
	for x: float in [-.21,.21]:
		b(x,19.35,.15,.36,.06,.05,RAIL_STEEL)
		b(x,18.95,.14,.36,.34,.02,"6b7072")
		b(x,19.92,.13,.38,1.2,.015,"3c4542")
	for x: float in [-.79,.79]:
		b(x,19.65,.13,.68,1.7,.015,"3d4b48")
	b(-.79,19.95,.145,.30,.40,.01,"d8d6cc")
	b(1.42,20.15,.13,.17,.95,.03,"4b372b")
	wall = wall.translated_local(Vector3(0,0,-.10))
	var out := wall.basis.z
	letter("体 育 館",wall*Vector3(0,21.40,1.27),.13,"3f3a33",atan2(out.x,out.z),26.)
	# 네 단
	for i in 4:
		var y := GYM_FLOOR-(GYM_FLOOR-YARD_LEVEL)/4.*i
		var deep := .90+.30*i
		b(0,(17.5+y)*.5,deep*.5,2.75,y-17.5,deep,"s#7b766c")
		b(0,y-.012,deep-.04,2.77,.045,.10,"s#97938a")
	b(0,GYM_FLOOR+.012,.50,1.1,.02,.5,"3a3d3a")
	# 마당 동쪽 벽: 굽도리, 가로 관, 벽기둥
	# 북쪽 모서리에서 남쪽(문 쪽)으로 잰다.
	frame(Vector3(244.794,0,-178.521),Vector3(.26,0,.9656))
	b(4.05,18.34,.07,8.1,.75,.18,"s#7c776c")
	b(5.9,18.34,.165,.34,.12,.03,"2b2a27")
	yard_wall()

# 체육관 서쪽 벽(N111): 분홍빛 도는 베이지 뿜칠 벽, 골강판 윗벽, 벽을 가로지르는 전선관과 네모 상자.
# 게시판은 이 게임의 것이라 그대로 두고, 위층 창 아래까지만 골강판을 댄다.
func yard_wall() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
#define PART_KIND 3
varying vec3 at;
uniform sampler2D grain: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1,0)),f.x),mix(dice(i+vec2(0,1)),dice(i+vec2(1,1)),f.x),f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	float broad = wash(at.xy*vec2(.9,.6))*.6+wash(at.xy*vec2(2.3,1.7)+7.)*.4;
	float thread = wash(vec2(at.x*17.,at.y*.8))*wash(vec2(at.x*3.7+3.,4.+at.y*.3));
	// 골강판 아랫단에서 흘러내린 물때, 전선관 밑의 옅은 줄, 바닥 가까이의 이끼
	float top = smoothstep(1.9,0.,22.86-at.y)*smoothstep(.16,.52,thread);
	float pipe = step(at.y,21.53)*smoothstep(.9,0.,21.53-at.y)*smoothstep(.22,.55,thread)*.6;
	float damp = smoothstep(.75,0.,at.y-18.70+broad*.35);
	vec3 col = mix(vec3(.352,.270,.196),vec3(.430,.342,.258),broad);
	col *= .86+.28*texture(grain,at.xy*.8).r;
	col = mix(col,vec3(.125,.105,.075),clamp(top+pipe,0.,1.)*.62);
	col = mix(col,vec3(.17,.17,.10),damp*.55);
	ALBEDO = col;
	ROUGHNESS = .94;
	SPECULAR = .2;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	# 학교 벽은 북쪽으로 갈수록 조금 물러난다. 줄마다 시작, 끝, 두 끝의 앞면이다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in [[-.02,.50,.140,.145],[.50,2.17,.035,.045],[2.17,2.47,.158,.160],[2.47,5.62,.050,.065],[5.62,5.92,.178,.180],[5.92,7.60,.070,.075],[7.60,8.12,.170,.175]]:
		sheet_face(st,Vector3(row[0],18.60,row[2]),Vector3(row[1],18.60,row[3]),22.92)
		if row[2]>.1:
			sheet_face(st,Vector3(row[0],18.60,.0),Vector3(row[0],18.60,row[2]),22.92)
			sheet_face(st,Vector3(row[1],18.60,row[3]),Vector3(row[1],18.60,.0),22.92)
	var face := MeshInstance3D.new()
	face.name = "GymYardWall"
	face.mesh = st.commit()
	face.material_override = mat
	face.transform = wall
	add_child(face)
	# 골강판: 넓은 골과 좁은 골이 번갈아 선다.
	b(4.05,25.62,.13,8.2,5.38,.14,CREAM_STEEL)
	for i in 38:
		b(.02+i*.2175,25.62,.21,.075,5.38,.03,CREAM_STEEL)
	b(4.05,22.90,.17,8.24,.07,.17,"776a55")
	# 네모 상자
	b(5.30,21.93,.18,.62,.86,.28,GYM_BEIGE)
	b(5.30,22.37,.19,.66,.04,.32,"8d7d66")

func sheet_face(st: SurfaceTool,a: Vector3,c: Vector3,top: float) -> void:
	var n := (c-a).cross(Vector3.UP).normalized()
	var up := Vector3(0,top-a.y,0)
	for v: Vector3 in [a,a+up,c+up,a,c+up,c]:
		st.set_normal(n)
		st.add_vertex(v)
