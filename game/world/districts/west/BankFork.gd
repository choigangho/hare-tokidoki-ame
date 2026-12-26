extends "res://world/districts/west/VineLane.gd"
## 덩굴 둑 갈림길. N178·N171·N167 세 사진에서 함께 읽었다. 자리와 높이는 BankFork.json이고
## tools/world/bank_fork.py가 같은 값으로 바닥을 굽는다. 함석 창고의 깊이와 담 뒤의 땅은 사진에 가려 추정으로 이었다.
const STONE_GREY := ["8b8375","7d7669","726c60","948b7c","69645a","857a69","7f7564"]
const STAIR_HUE := [Color(.33,.32,.295),Color(.28,.275,.25),Color(.37,.36,.33),Color(.30,.295,.26)]
const WHITE_PIPE := "d9dcd8"
const SEDGE := ["2f5a26","3e6d2e","284f22","4b7a38","35622a"]
const SIDING := ["3a2820","442f26","35251e","4b352a"]
const KUDZU_TINTS := ["2f5421","3a6327","26471b","47732f","20401a","345a24"]
const CHERRY_LIGHT := ["4a7d35","5f9443","6fa04a","56863a","8fb058"]
const FALLEN := ["c8763a","b35a2a","d99a55","9a4f28","a8703c","8a5a34"]
const QUOIN_GREY := ["6a675f","74706a","5d5b54","7c776c","656860"]
const BLOCK_CREAM := ["c4bda8","b8b09c","cdc5b0","aea794","bfb59d"]
const YARD_TOP := 44.2
const RUBBLE_LINE := [Vector2(116.75,135.32),Vector2(118.9,136.12),Vector2(120.95,137.02),Vector2(123.05,138.1),Vector2(124.1,138.62)]
const QUOIN_LINE := [Vector2(124.1,138.62),Vector2(124.93,139.02),Vector2(124.92,139.8),Vector2(123.98,142.05),Vector2(122.97,144.42)]
var fork: Dictionary
var floor_poly := PackedVector2Array()
var bank_zone := PackedVector2Array()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const BANK_FORK_GRAINS := {"old_wood":["5a3327","63382a","6e4030","7a4936","4b372a"],
	"plaster":["a08d66"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(BANK_FORK_GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build_bank(village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	fork = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/BankFork.json"))
	for q: Array in fork.floor:
		floor_poly.append(Vector2(q[0],q[1]))
	for q: Array in fork.zone:
		bank_zone.append(Vector2(q[0],q[1]))
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 178
	wall = Transform3D.IDENTITY
	bump = FastNoiseLite.new()
	bump.seed = 1780
	bump.frequency = 1.
	vines = Kudzu.new(17801)
	gear = HareStreetProps.new()
	gear.name = "BankForkGear"
	add_child(gear)
	bank_floor()
	bank_steps()
	bank_soil()
	masonry()
	upper_house()
	bank_retainer()
	block_walls()
	bank_rails()
	garden_shed()
	bank_goods()
	bank_cherry()
	vine_trunk()
	bank_kudzu()
	sea_thicket()
	lower_house()
	umbrella_sedge()
	bank_litter()
	vines.finish(self,"BankKudzu")
	finish_tubes(tubes,14)
	finish_sprigs("BankForkLeaves")
	gear.finish()
	close("BankFork_")

static func at_world(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,-p.y)

func soil_y(p: Vector2) -> float:
	var g: Dictionary = fork.ground
	var u := clampf((p.x-g.origin[0])/g.step,0.,(g.rows[0] as Array).size()-1.001)
	var v := clampf((p.y-g.origin[1])/g.step,0.,(g.rows as Array).size()-1.001)
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(g.rows[j][i],g.rows[j][i+1],u-i),lerpf(g.rows[j+1][i],g.rows[j+1][i+1],u-i),v-j)

func on_floor(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p,floor_poly)

## [가장 가까운 자리의 높이, 따라간 거리, 가운데에서 벗어난 비율]
func along_path(row: Dictionary,p: Vector2) -> Vector3:
	var best := INF
	var out := Vector3.ZERO
	var run := 0.
	for i in (row.axis as Array).size()-1:
		var a: Array = row.axis[i]
		var b: Array = row.axis[i+1]
		var from := Vector2(a[0],a[1])
		var way := Vector2(b[0],b[1])-from
		var t := clampf((p-from).dot(way)/way.length_squared(),0.,1.)
		var far := p.distance_to(from+way*t)
		if far<best:
			best = far
			out = Vector3(lerpf(a[2],b[2],t),run+way.length()*t,signf(way.cross(p-from))*far/lerpf(row.half[i],row.half[i+1],t))
		run += way.length()
	return out

func ribbon_of(row: Dictionary,widen: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n: int = (row.axis as Array).size()
	for i in n:
		var a: Array = row.axis[maxi(i-1,0)]
		var b: Array = row.axis[mini(i+1,n-1)]
		var way := Vector2(b[0]-a[0],b[1]-a[1]).normalized()
		var at := Vector2(row.axis[i][0],row.axis[i][1])
		var side: Vector2 = Vector2(-way.y,way.x)*(float(row.half[i])+widen)
		left.append(at+side)
		right.append(at-side)
	right.reverse()
	left.append_array(right)
	return left

static func flat_poly(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in points:
		out.append(Vector2(q[0],q[1]))
	return out

# --- 바닥 ----------------------------------------------------------------------

## 다각형을 잘게 나눠 높이와 빛깔을 점마다 준다.
func ground_sheet(shape: PackedVector2Array,rise_at: Callable,hue_at: Callable,title: String,skin: Material,cell := .11) -> void:
	var box := Rect2(shape[0],Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var seen := {}
	for j in ceili(box.size.y/cell):
		for i in ceili(box.size.x/cell):
			var c := box.position+Vector2(i,j)*cell
			var tile := PackedVector2Array([c,c+Vector2(cell,0),c+Vector2(cell,cell),c+Vector2(0,cell)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(tile,shape):
				var order := Geometry2D.triangulate_polygon(part)
				for k in range(0,order.size(),3):
					var tri := [part[order[k]],part[order[k+1]],part[order[k+2]]]
					if (tri[1]-tri[0]).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						# 이웃한 칸이 나눠 쓰는 점은 한 번만 계산한다.
						if not seen.has(p):
							var v := at_world(p,rise_at.call(p))
							seen[p] = [v,hue_at.call(v)]
						var spot: Array = seen[p]
						tool.set_color(spot[1])
						tool.set_uv(p)
						tool.add_vertex(spot[0])
	mould(tool,title,skin)

func bank_floor() -> void:
	var worn := grit_skin(1.3,.6,.1,.9,"worn_cement",.5)
	# 둑 밑 길: 가운데는 밟혀 드러난 시멘트, 가장자리는 흙과 삭은 잎이다.
	var way: Dictionary = fork.path
	ground_sheet(ribbon_of(way,.12),func(p: Vector2) -> float:
		var q := along_path(way,p)
		return q.x+roll(at_world(p,q.x))+.05*smoothstep(.72,1.2,absf(q.z)),
	func(v: Vector3) -> Color:
		var q := along_path(way,Vector2(v.x,-v.z))
		var tone := .30*(1.+.35*wide_noise(v,.9)+.16*wide_noise(v,5.))
		return Color(tone*1.02,tone,tone*.95).lerp(Color(.17,.125,.085),smoothstep(.35,.9,absf(q.z)+.45*wide_noise(v,1.6))),
	"BankPath",worn)
	for q: Array in fork.aprons:
		ground_sheet(flat_poly(q),func(p: Vector2) -> float:
			var y := along_path(way,p).x
			return y+roll(at_world(p,y))-.004,
		func(v: Vector3) -> Color:
			var tone := .30*(1.+.35*wide_noise(v,.9)+.16*wide_noise(v,5.))
			return Color(tone*1.02,tone,tone*.95),
		"BankApron",worn)
	# 고갯길: 바랜 시멘트 위에 아스팔트를 띠로 덧발랐다. 덧바른 자리는 조금 솟는다.
	var ridge: Dictionary = fork.west
	var tar := func(p: Vector2) -> float:
		var q := along_path(ridge,p)
		return smoothstep(.02,.12,q.z+.28+.20*sin(q.y*1.3)+.35*wide_noise(at_world(p,0),1.2))
	ground_sheet(ribbon_of(ridge,.12),func(p: Vector2) -> float:
		var q := along_path(ridge,p)
		return q.x+roll(at_world(p,q.x))-.012+.016*float(tar.call(p)),
	func(v: Vector3) -> Color:
		var p := Vector2(v.x,-v.z)
		var tone := .47*(1.+.22*wide_noise(v,.8)+.10*wide_noise(v,6.))
		var edge := smoothstep(.75,1.05,absf(along_path(ridge,p).z)+.25*wide_noise(v,2.))
		return Color(tone,tone*.985,tone*.94).lerp(Color(.155,.155,.16)*(1.+.4*wide_noise(v,3.)),tar.call(p)).lerp(Color(.19,.15,.10),edge*.8),
	"RidgeRoad",worn)
	var upper_end := Vector2(fork.upper.top[0],fork.upper.top[1])
	var beyond := Vector2(124.35,146.7)-upper_end
	for q: Array in [["landing",fork.landing_level,.43],["crest",-1.,.40],["yard",fork.yard_level,.33]]:
		var flat: float = q[1]
		var light: float = q[2]
		ground_sheet(flat_poly(fork[q[0]]),func(p: Vector2) -> float:
			var y := flat if flat>0. else float(fork.upper.top[2])+.45*clampf((p-upper_end).dot(beyond)/beyond.length_squared(),0.,1.)
			return y+roll(at_world(p,y)),
		func(v: Vector3) -> Color:
			var tone := light*(1.+.28*wide_noise(v,.8)+.12*wide_noise(v,5.))
			return Color(tone*1.01,tone,tone*.95).lerp(Color(.18,.15,.10),.65*smoothstep(.12,.5,wide_noise(v+Vector3.ONE*21.,1.1))),
		"Bank"+str(q[0]).capitalize(),worn)

## 닳은 돌계단. 위에서부터 코를 늘어놓아 stone_flight에 넘긴다.
func bank_steps(flights := ["upper","lower","gate"],seed_index := 1670) -> void:
	for name_of: String in flights:
		var q: Dictionary = fork[name_of]
		var foot := Vector2(q.foot[0],q.foot[1])
		var top := Vector2(q.top[0],q.top[1])
		var way := (top-foot).normalized()
		var right := Vector2(way.y,-way.x)
		var count: int = q.count
		var lips := []
		var levels := []
		for i in range(count,-1,-1):
			# i번째 단의 앞턱. 맨 위 줄은 참 안쪽으로 물린 가짜 코다.
			var at := foot.lerp(top,float(i)/count)
			var wander := .03*sin(i*2.1)
			var a := at+right*(float(q.half)+.04)+way*wander
			var c := at-right*(float(q.half)+.04)-way*wander*.7
			var h := lerpf(q.foot[2],q.top[2],minf(i+1.,count)/count)
			lips.append([a.x,a.y,h,c.x,c.y,h,way.x,way.y])
			levels.append(h)
		levels.append(q.foot[2])
		stone_flight(lips,levels,1,.34,STAIR_HUE,"Bank"+name_of.capitalize(),seed_index)
		seed_index += 1

## 석축 바로 앞뒤의 흙은 앞쪽 높이로 눌러 돌 밑동을 뚫지 않게 한다.
func under_wall(p: Vector2) -> float:
	var y := soil_y(p)
	for line: Array in [RUBBLE_LINE,QUOIN_LINE]:
		for i in line.size()-1:
			var way: Vector2 = (line[i+1]-line[i]).normalized()
			var near := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			if p.distance_to(near)<.42 and (p-near).dot(Vector2(way.y,-way.x))>-.28:
				y = minf(y,soil_y(near+Vector2(way.y,-way.x)*.5))
	return y

## 둑과 담 뒤의 흙. 옛 길을 걷어 낸 자리를 빈틈없이 덮는다.
func bank_soil() -> void:
	ground_sheet(bank_zone,func(p: Vector2) -> float:
		return under_wall(p)-(.16 if on_floor(p) else 0.)+.03*wide_noise(at_world(p,0),2.),
	func(v: Vector3) -> Color:
		var up := smoothstep(43.8,44.1,v.y)
		var tone := lerpf(.15,.30,up)*(1.+.5*wide_noise(v,1.7))
		return Color(tone*1.05,tone*.98,tone*lerpf(.62,.82,up)),
	"BankSoil",grit_skin(1.2,.8,0.,1.2,"granite",.5),.24)

# --- 석축과 담 ------------------------------------------------------------------

func stone_run(line: Array,low: Array,high: Array,title: String,seed_index: int,size: float,big := false) -> void:
	var face := CarvedWall.new(line,low,high,-1.,.12,seed_index,.45)
	face.tones = QUOIN_GREY if big else STONE_GREY
	face.mud = Color(.35,.34,.31) if big else Color(.62,.60,.54)
	face.roundness = .40
	face.mortar = .92
	face.sunned = .10
	face.drip = .8 if big else .5
	if big:
		face.ashlar(.62,.46,.012,.018)
	else:
		face.mixed(size,[],.016,.016)
	face.backing()
	face_up(face,title)
	stone_skin(title)

func masonry() -> void:
	# 고갯길 옆 막돌 석축. 줄눈을 메워 바른 갈색과 회색의 돌이다.
	stone_run(RUBBLE_LINE,
		[42.1,41.75,41.4,41.0,40.8],[44.2,44.2,44.2,44.2,44.2],"BankRubble",1781,.34)
	# 갈림길 모서리와 돌계단 옆은 크게 다듬은 돌이다.
	stone_run(QUOIN_LINE,
		[40.8,40.8,40.8,42.2,43.6],[44.2,44.2,44.2,44.32,44.9],"BankQuoins",1782,.5,true)
	joint_weeds()

## 석축 줄눈과 밑동에 뿌리내린 풀. 블록담 바로 밑의 한 포기는 어깨만큼 자랐다.
func joint_weeds() -> void:
	for k in 34:
		var t := dice.randf()*2.9
		var i := int(t)
		var a: Vector2 = QUOIN_LINE[i+1] if i else RUBBLE_LINE[-2]
		var b: Vector2 = QUOIN_LINE[i+2] if i else QUOIN_LINE[1]
		var p := a.lerp(b,t-i)
		var out := Vector2((b-a).y,-(b-a).x).normalized()
		var foot := soil_y(p+out*.3) if i else 41.2
		var high := pow(dice.randf(),1.7)
		var y := lerpf(foot+.05,44.05,high)
		var at := at_world(p+out*(.03+.12*(44.2-y)),y)
		var size := lerpf(.22,.09,high)
		leaf_mass(at,Vector3(size,size*.8,size),22,LAWN if k%3 else HEDGE,.18,.36)
	leaf_mass(at_world(Vector2(123.72,138.30),44.02),Vector3(.26,.34,.22),190,HEDGE,.18,.34)

## 둑 밑동을 받친 울퉁불퉁한 시멘트 옹벽. 아래 길을 따라오다 돌계단 왼쪽으로 돌아 올라간다.
func bank_retainer() -> void:
	# [자리, 윗면 높이]
	var line := [[Vector2(124.62,133.56),40.62],[Vector2(125.45,134.36),40.95],[Vector2(126.25,135.02),41.12],[Vector2(126.88,135.42),41.20],[Vector2(127.02,135.72),41.26],[Vector2(126.62,136.58),41.42],[Vector2(126.12,137.32),41.52]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i][0]
		var b: Vector2 = line[i+1][0]
		var cols := ceili(a.distance_to(b)/.045)
		for k in cols:
			var strips := []
			for e in 2:
				var t := float(k+e)/cols
				var before: Vector2 = line[maxi(i-1,0)][0]
				var after: Vector2 = line[mini(i+2,line.size()-1)][0]
				var way := (a-before).normalized().lerp((b-a).normalized(),minf(1.,.5+t)) if t<.5 else (b-a).normalized().lerp((after-b).normalized(),t-.5)
				var out := Vector2(way.y,-way.x).normalized()
				var top: float = lerpf(line[i][1],line[i+1][1],t)
				var strip := []
				for j in 25:
					var p := a.lerp(b,t)
					var y := lerpf(39.95,top,minf(j,20)/20.)
					var lean := .10*(top-y)
					var back := maxf(0.,j-20)*.09
					var v := at_world(p+out*(lean-back),y)
					# 비스듬한 켜와 떨어져 나간 자리가 겹친 거친 겉
					var bed := v.y*2.6+(v.x+v.z)*.35+.8*wide_noise(v,.9)
					bed -= floorf(bed)
					var lump := .10*wide_noise(v,1.3)+.05*(smoothstep(0.,.12,bed)*(1.-.6*bed)-.4)+.035*wide_noise(v,4.)+.016*wide_noise(v,11.)
					strip.append(at_world(p+out*(lean-back+lump),y+(.05*wide_noise(v,1.3) if j>16 else 0.)))
				strips.append(strip)
			for j in 24:
				for q: Vector2i in [Vector2i(0,j),Vector2i(1,j+1),Vector2i(1,j),Vector2i(0,j),Vector2i(0,j+1),Vector2i(1,j+1)]:
					var v: Vector3 = strips[q.x][q.y]
					var crack := smoothstep(0.,.05,absf(wide_noise(v*Vector3(1.,.6,1.)+Vector3.ONE*40.,1.9)))
					var tone := .36*lerpf(.35,1.,crack)*(1.+.55*wide_noise(v,1.1)+.35*wide_noise(v,5.)+.3*wide_noise(v,13.))
					var moss := smoothstep(.1,.5,wide_noise(v+Vector3.ONE*9.,1.5)+.015*q.y)
					tool.set_color(Color(tone,tone*.985,tone*.94).lerp(Color(.13,.16,.08),moss*.7))
					tool.set_uv(Vector2(run+v.x,v.y))
					tool.add_vertex(v)
		run += a.distance_to(b)
		# 윗면을 넘어온 덩굴이 군데군데 벽 앞으로 늘어진다.
		for k in 26:
			var t := dice.randf()
			var p := a.lerp(b,t)
			var out := Vector2((b-a).y,-(b-a).x).normalized()
			if wide_noise(at_world(p,0),.9)<-.12:
				continue
			var drop := dice.randf()*.45
			vines.put(at_world(p+out*(.05+.12*drop),lerpf(line[i][1],line[i+1][1],t)-drop),Vector3(out.x,.45,-out.y),dice.randf_range(.36,.62),KUDZU_TINTS[dice.randi()%6])
	mould(tool,"BankRetainer",grit_skin(1.6,1.2,.8,1.6,"stained_rock",.95))

## 반듯한 시멘트 블록담. 꺾이는 자리도 한 줄로 이어 쌓고 앞뒤로 같은 줄눈이 보인다. highs는 점마다의 윗면이다.
func block_line(points: Array,low: float,highs: Array,seed_index: int,cap := true) -> void:
	for back: bool in [false,true]:
		var side := []
		for i in points.size():
			side.append((points[i] as Vector2)+edge_out(points,i)*(-.06 if back else .06))
		var tops := highs.duplicate()
		if back:
			side.reverse()
			tops.reverse()
		var face := CarvedWall.new(side,side.map(func(_p: Vector2) -> float: return low),tops,-1.,0.,seed_index,.35)
		face.tones = BLOCK_CREAM
		face.mud = Color(.36,.35,.31)
		face.flat = true
		face.mortar = .7
		face.drip = .5
		face.sunned = .12
		face.courses(.40,.20,.005,.006)
		face.backing()
		var title := "BankBlocks%d_%d"%[seed_index,int(back)]
		face_up(face,title)
		stone_skin(title)
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var way := (b-a).normalized()
		var turn := Basis(Vector3(way.x,0,-way.y),Vector3.UP,Vector3(way.x,0,-way.y).cross(Vector3.UP))
		var high: float = minf(highs[i],highs[i+1])
		piece(at_world((a+b)*.5,(low+high)*.5-.02),Vector3(a.distance_to(b),high-low-.04,.09),"s#a39d8d",turn)
		if cap:
			piece(at_world((a+b)*.5,high+.018),Vector3(a.distance_to(b)+.03,.055,.165),"s#a8a291",turn)
	if not cap:
		# 갓이 없는 담은 맨 윗줄 위를 시멘트로 얇게 문질러 마감했다.
		sweep(points,highs[0],[[.062,-.02],[.058,.012],[-.058,.014],[-.062,-.02]],cement_skin(),"BankBlockTop%d"%seed_index,Color(.52,.50,.45),.004)

func block_walls() -> void:
	# 석축 위에 다섯 줄. 앞은 고갯길 쪽으로 조금 돌아가 회벽과 만난다.
	block_line([Vector2(123.3,138.38),Vector2(124.80,139.14),Vector2(124.78,139.8),Vector2(122.86,144.42)],44.2,[45.2,45.2,45.2,45.2],2001,false)
	# 돌계단 바깥쪽 담은 한두 줄씩 층을 두고 낮아진다.
	var line := [Vector2(125.55,143.25),Vector2(126.02,142.35),Vector2(126.50,141.55),Vector2(127.02,140.80),Vector2(127.52,140.05),Vector2(127.98,139.25),Vector2(128.40,138.35),Vector2(128.72,137.45)]
	var tops := [44.7,44.05,43.4,42.95,42.5,42.15,41.85]
	for i in line.size()-1:
		block_line([line[i],line[i+1]],minf(soil_y(line[i]),soil_y(line[i+1]))-.5,[tops[i],tops[i]],2010+i)
	# 마당 담과 굵은 문기둥. 길을 따라 둥글게 돈다.
	var yard := [Vector2(129.55,137.0),Vector2(130.2,137.18),Vector2(130.85,137.62),Vector2(131.35,138.12),Vector2(131.75,138.62)]
	for i in yard.size()-1:
		block_line([yard[i],yard[i+1]],40.0,[41.42-.05*i,41.42-.05*i],2030+i)
	var post := []
	for a: float in [0.,PI*.5,PI,PI*1.5,TAU]:
		post.append(Vector2(129.42,136.98)+Vector2.from_angle(a-.54)*.29)
	var stack := CarvedWall.new(post,[39.95,39.95,39.95,39.95,39.95],[41.69,41.69,41.69,41.69,41.69],-1.,0.,2050,.4)
	stack.tones = BLOCK_CREAM
	stack.mud = Color(.40,.39,.35)
	stack.flat = true
	stack.mortar = .8
	stack.drip = .6
	stack.courses(.41,.20,.005,.006)
	stack.backing()
	face_up(stack,"BankGatePost")
	stone_skin("BankGatePost")
	piece(at_world(Vector2(129.42,136.98),41.72),Vector3(.48,.07,.48),"s#8f8a7b",Basis(Vector3.UP,.25))
	# 녹슨 철문 한 짝. 안쪽으로 열려 있다.
	var hinge := at_world(Vector2(128.80,137.35),40.42)
	var swing := Vector3(.52,0,-.18)
	for y: float in [.05,.55,1.22]:
		gear.pipe([hinge+Vector3.UP*y,hinge+swing+Vector3.UP*y],.018,"55291f",false)
	for k in 6:
		gear.pipe([hinge+swing*k/5.+Vector3.UP*.03,hinge+swing*k/5.+Vector3.UP*1.24],.020 if k%5==0 else .009,"5a2c21",false)
	piece(hinge+swing*.5+Vector3.UP*.40,Vector3(.5,.24,.012),"4f261d",Basis(swing.normalized(),Vector3.UP,swing.normalized().cross(Vector3.UP)))

# --- 난간과 물건 ------------------------------------------------------------------

func pipe_rail(points: Array,posts: Array,tall: float,low_bar: float) -> void:
	for y: float in [tall,low_bar]:
		gear.pipe(points.map(func(p: Vector3) -> Vector3: return p+Vector3.UP*y),.024,WHITE_PIPE,false)
	for i: int in posts:
		var p: Vector3 = points[i]
		gear.pipe([p+Vector3.DOWN*.12,p+Vector3.UP*tall],.026,WHITE_PIPE,false)
		piece(p+Vector3.UP*.02,Vector3(.10,.05,.10),"s#8b8678")
		# 밑동과 이음매에서 녹이 배어난다.
		piece(p+Vector3.UP*.06,Vector3(.056,.07,.056),"8a4e32")

func bank_rails() -> void:
	# 돌계단 오른쪽의 흰 두 줄 관. 계단 따라 내려와 갈림길에서 끝난다.
	var q: Dictionary = fork.upper
	var foot := Vector2(q.foot[0],q.foot[1])
	var top := Vector2(q.top[0],q.top[1])
	var way := (top-foot).normalized()
	var side := Vector2(way.y,-way.x)*(float(q.half)+.10)
	var line := []
	for k in 6:
		var t := lerpf(1.0,-.05,k/5.)
		line.append(at_world(foot.lerp(top,t)+side,lerpf(q.foot[2],q.top[2],clampf(t,0.,1.))+.10))
	pipe_rail(line,[0,2,4,5],.90,.48)
	# 위쪽 끝은 비탈 쪽으로 한 번 꺾인다.
	var bend: Vector3 = line[0]
	pipe_rail([bend,bend+Vector3(.75,.05,-.32)],[1],.90,.48)
	# 아래 계단 오른쪽 담 옆에 누운 가는 배수관
	gear.pipe([at_world(Vector2(127.75,138.45),41.62),at_world(Vector2(128.62,136.75),40.52)],.035,"b9b6ab",false)
	# 바다 쪽 흰 난간. 동쪽으로 이어지는 옛 난간과 만난다.
	var sea := []
	for p: Vector2 in [Vector2(130.25,135.72),Vector2(131.1,136.28),Vector2(131.95,136.92),Vector2(132.75,137.66),Vector2(133.55,138.38),Vector2(134.35,139.05)]:
		sea.append(at_world(p,along_path(fork.path,p).x+.03))
	pipe_rail(sea,[0,1,2,3,4,5],.82,.42)
	# 문 앞 짧은 흰 창살문
	var post := at_world(Vector2(123.02,144.92),45.0)
	for k in 7:
		var p := post+Vector3(.02,0,-.13*k)
		gear.pipe([p+Vector3.UP*.04,p+Vector3.UP*1.25],.012 if k%6 else .024,WHITE_PIPE,false)
	for y: float in [.12,1.12]:
		gear.pipe([post+Vector3.UP*y,post+Vector3(.02,y,-.78)],.015,WHITE_PIPE,false)

func bank_goods() -> void:
	# 회색 전주와 비스듬히 선 노란 표지 기둥
	var foot := Vector2(121.9,135.15)
	gear.pipe([at_world(foot,soil_y(foot)-.3),at_world(foot,soil_y(foot)+6.8)],.085,"9da3a4",false)
	var mark := Vector2(124.72,136.72)
	var root := at_world(mark,soil_y(mark)-.2)
	var tip := root+Vector3(-.30,1.75,-.12)
	gear.pipe([root,tip],.042,"d9ad3a",false)
	gear.pipe([tip,tip+(tip-root).normalized()*.05],.044,"2e2d2a",false)
	# 마당의 초록 물통
	var tub := at_world(Vector2(130.75,138.55),40.42)
	gear.pipe([tub,tub+Vector3.UP*.40],.21,"2f8f72",false)
	gear.pipe([tub+Vector3.UP*.38,tub+Vector3.UP*.42],.225,"3aa283",false)

# --- 집과 창고 -------------------------------------------------------------------

## 석축 위 낮은 집의 길 쪽 벽. 검붉은 널과 흰 격자창, 창 앞의 작은 난간이 있다.
func upper_house() -> void:
	var a := Vector2(113.15,133.97)
	var b := Vector2(121.52,138.45)
	var way := (b-a).normalized()
	var east := Vector3(way.x,0,-way.y)
	var out := east.cross(Vector3.UP)
	var face := Transform3D(Basis(east,Vector3.UP,out),at_world(a,YARD_TOP))
	var wide := a.distance_to(b)
	var holes := [[1.0,1.55],[3.5,1.55],[6.3,1.75]]
	var x := 0.
	var i := 0
	while x<wide-.02:
		var w := minf(.145+.02*sin(i*2.7),wide-x)
		var open := false
		for h: Array in holes:
			open = open or (x+w*.5>h[0] and x+w*.5<h[0]+h[1])
		var tint: String = SIDING[(i*7+i/3)%4]
		var lift := .034+.005*sin(i*1.9)
		for part: Array in ([[.05,.82],[1.98,2.62]] if open else [[.05,2.62]]):
			piece(face*Vector3(x+w*.5,(part[0]+part[1])*.5,lift),Vector3(w-.008,part[1]-part[0],.022),tint,face.basis)
		x += w
		i += 1
	piece(face*Vector3(wide*.5,.03,.05),Vector3(wide,.10,.08),"s#8e897b",face.basis)
	for h: Array in holes:
		var mid: float = h[0]+h[1]*.5
		piece(face*Vector3(mid,1.40,.020),Vector3(h[1],1.16,.01),"3f4a4c",face.basis)
		for y: float in [.84,1.40,1.96]:
			piece(face*Vector3(mid,y,.055),Vector3(h[1]+.06,.045,.05),"dcd8cb",face.basis)
		for k in 5:
			piece(face*Vector3(h[0]+h[1]*k/4.,1.40,.055),Vector3(.045 if k%2==0 else .022,1.14,.045),"dcd8cb",face.basis)
		# 빨래를 걸던 얕은 난간
		for y: float in [.80,1.22]:
			gear.pipe([face*Vector3(h[0]-.05,y,.30),face*Vector3(h[0]+h[1]+.05,y,.30)],.012,"cfcfc6",false)
		for k in 12:
			gear.pipe([face*Vector3(h[0]+h[1]*k/11.,.80,.30),face*Vector3(h[0]+h[1]*k/11.,1.22,.30)],.006,"cfcfc6",false)
		for u: float in [h[0]-.05,h[0]+h[1]+.05]:
			gear.pipe([face*Vector3(u,.80,.03),face*Vector3(u,.80,.30)],.012,"cfcfc6",false)

## 담 안쪽의 낮은 함석 창고. 물결 지붕의 골마다 벚나무 잎이 쌓였다.
func garden_shed() -> void:
	var way := Vector2(130.40,139.40).direction_to(Vector2(126.10,143.40))
	var along := Vector3(way.x,0,-way.y)
	var out := along.cross(Vector3.UP)
	var face := Transform3D(Basis(along,Vector3.UP,out),at_world(Vector2(128.55,139.85),40.74))
	const LONG := 1.75
	const DEEP := .86
	for q: Array in [[Vector3(LONG*.5,.65,0),Vector3(LONG,2.5,.03)],[Vector3(LONG*.5,.65,DEEP),Vector3(LONG,2.5,.03)],[Vector3(0,.65,DEEP*.5),Vector3(.03,2.5,DEEP)],[Vector3(LONG,.65,DEEP*.5),Vector3(.03,2.5,DEEP)]]:
		piece(face*(q[0] as Vector3),q[1],"s#dfe2df",face.basis)
	# 바깥벽은 흰 성형판을 세로로 이어 붙였다. 판 사이는 얇게 패고 이음마다 밑으로 때가 흘렀다.
	for k in 7:
		var u := LONG*k/6.
		for v: float in [-.017,DEEP+.017]:
			piece(face*Vector3(u,.65,v),Vector3(.010,2.5,.006),"8d928f",face.basis)
			piece(face*Vector3(u+.012,.65,v),Vector3(.012,2.5,.010),"s#e6e9e6",face.basis)
	for k in 4:
		for u: float in [-.017,LONG+.017]:
			piece(face*Vector3(u,.65,DEEP*k/3.),Vector3(.006,2.5,.010),"8d928f",face.basis)
	var slope := func(u: float,v: float) -> Vector3:
		return face*Vector3(u,2.02-.13*v/DEEP+.013*cos(u/.076*TAU),v)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NU := 200
	for i in NU:
		for j in 6:
			for q: Vector2i in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var u := lerpf(-.08,LONG+.08,float(q.x)/NU)
				var p: Vector3 = slope.call(u,lerpf(-.08,DEEP+.08,q.y/6.))
				var tone := .52*(1.+.3*wide_noise(p,2.))*(.72+.28*cos(u/.076*TAU))
				tool.set_color(Color(tone,tone*.96,tone*.86))
				tool.set_uv(Vector2(p.x,p.z))
				tool.add_vertex(p)
	mould(tool,"BankShedRoof",grit_skin(.8,.4,.1,.7,"worn_cement",.4))
	# 둘레의 푸른 잿빛 덮개와 볼트 띠
	for q: Array in [[-.10,-.10,LONG+.10,-.10],[-.10,DEEP+.10,LONG+.10,DEEP+.10],[-.10,-.10,-.10,DEEP+.10],[LONG+.10,-.10,LONG+.10,DEEP+.10]]:
		span(slope.call(q[0],q[1])+Vector3.DOWN*.02,slope.call(q[2],q[3])+Vector3.DOWN*.02,.06,.09,"5c7486")
	for v: float in [.3,.66]:
		span(slope.call(-.05,v)+Vector3.UP*.022,slope.call(LONG+.05,v)+Vector3.UP*.022,.035,.012,"c9c5b6")
	for i in 900:
		var u := roundf(dice.randf_range(0.,LONG)/.076+.5)*.076-.038
		sprig(slope.call(u,dice.randf_range(0.,DEEP))+Vector3.UP*.018,Vector3(dice.randf_range(-.3,.3),1.,dice.randf_range(-.3,.3)),dice.randf()*TAU,dice.randf_range(.11,.21),FALLEN[i%6])

# --- 나무와 덩굴 ------------------------------------------------------------------

## 담 안에서 길 위로 퍼진 벚나무. 밑동부터 셋으로 갈라진다.
func bank_cherry() -> void:
	var root := Vector2(129.15,138.55)
	var foot := at_world(root,soil_y(root)-.15)
	# [밑동 굵기, 마디들]
	var limbs := [
		[.135,[Vector3(.05,1.0,.02),Vector3(.12,2.2,-.05),Vector3(.0,3.6,-.2),Vector3(-.3,5.1,-.3),Vector3(-.6,6.3,-.1)]],
		[.120,[Vector3(-.20,1.1,-.08),Vector3(-.5,2.4,-.28),Vector3(-1.0,3.8,-.6),Vector3(-1.8,4.9,-1.0),Vector3(-2.8,5.6,-1.2)]],
		[.105,[Vector3(.30,.9,.15),Vector3(.75,2.0,.45),Vector3(1.3,3.2,.8),Vector3(2.1,4.2,1.1),Vector3(3.0,4.9,1.3)]],
		[.080,[Vector3(-.10,1.1,.25),Vector3(-.4,2.5,.7),Vector3(-1.0,3.8,1.3),Vector3(-1.8,4.8,2.0),Vector3(-2.7,5.3,2.7)]],
		[.075,[Vector3(.12,1.4,-.22),Vector3(.45,2.8,-.7),Vector3(1.0,4.2,-1.3),Vector3(1.7,5.2,-1.9),Vector3(2.4,5.7,-2.4)]],
		[.070,[Vector3(.08,1.6,.18),Vector3(.25,3.2,.6),Vector3(.45,4.7,1.2),Vector3(.6,5.8,1.7),Vector3(.7,6.4,2.0)]]]
	for limb: Array in limbs:
		var line := [foot]
		for q: Vector3 in limb[1]:
			line.append(foot+q)
		bark_limb(line,limb[0],float(limb[0])*.26)
		for k in 18:
			var t := .36+.64*k/17.
			var from := along_line(line,t)
			var a := k*2.4+float(limb[0])*70.
			var long := lerpf(1.9,1.15,t)
			var tip := from+Vector3(cos(a)*long,dice.randf_range(.0,.5),sin(a)*long)
			# 계단을 오르는 사람의 눈앞에는 잔가지를 두지 않는다.
			if tip.y<44.5 and Vector2(tip.x,-tip.z).distance_to(Vector2(126.4,138.6))<1.9:
				continue
			var branch := [from,from.lerp(tip,.4)+Vector3(.05*sin(a*3.),.12,.05*cos(a*2.)),from.lerp(tip,.75)+Vector3(-.06*cos(a),.05,.05),tip+Vector3.DOWN*.10]
			cherry_twigs(branch,long)

## 가지 하나와 거기서 갈라진 잔가지들. 잎은 모두 잔가지에 붙어 끝으로 갈수록 촘촘하다.
func cherry_twigs(branch: Array,long: float) -> void:
	gear.pipe(branch,.011,"453c33",false)
	for k in 9:
		var t := .22+.78*k/8.
		var from := along_line(branch,t)
		var a := k*2.4+from.x*3.
		var reach := long*lerpf(.50,.30,t)
		var tip := from+Vector3(cos(a)*reach,dice.randf_range(-.10,.30),sin(a)*reach)
		var twig := [from,from.lerp(tip,.5)+Vector3.UP*.05,tip]
		gear.pipe(twig,.0045,"4a4136",false)
		for i in 38:
			var s := sqrt(dice.randf_range(.03,1.))
			var out := Vector3(dice.randf_range(-1.,1.),dice.randf_range(-.8,.6),dice.randf_range(-1.,1.))
			sprig(along_line(twig,s)+out*.19,out+Vector3(0,.9,0),dice.randf()*TAU,dice.randf_range(.26,.46),CHERRY_LIGHT[dice.randi()%CHERRY_LIGHT.size()])

## 둑 아래의 마른 나무. 줄기를 덩굴이 끝까지 감고 올라갔다.
func vine_trunk() -> void:
	var root := Vector2(126.55,132.75)
	var foot := at_world(root,soil_y(root)-.2)
	var line := [foot,foot+Vector3(.04,1.4,.02),foot+Vector3(-.05,2.8,-.06),foot+Vector3(.05,4.2,.0),foot+Vector3(-.12,5.4,.08)]
	bark_limb(line,.085,.045)
	bark_limb([line[3],line[3]+Vector3(-.5,.5,.3),line[3]+Vector3(-1.2,.7,.5)],.035,.014)
	for i in 700:
		var t := dice.randf()
		var a := dice.randf()*TAU
		var p := along_line(line,t)+Vector3(cos(a),0,sin(a))*dice.randf_range(.08,.24)
		vines.put(p,Vector3(cos(a),.5,sin(a)),dice.randf_range(.26,.46),KUDZU_TINTS[dice.randi()%6])

func bank_kudzu() -> void:
	# 고갯길과 아래 길 사이의 둑, 바다 쪽 비탈. 길과 바닷가 전망은 비운다.
	var bank := Rect2(116.6,131.0,18.,12.)
	var placed := 0
	var tries := 0
	while placed<6400 and tries<80000:
		tries += 1
		var p := bank.position+Vector2(dice.randf(),dice.randf())*bank.size
		if not Geometry2D.is_point_in_polygon(p,bank_zone) or on_floor(p):
			continue
		var near := false
		for a: float in [0.,PI*.5,PI,PI*1.5]:
			near = near or on_floor(p+Vector2.from_angle(a)*.17)
		# 담 안쪽 마당과 석축 위에는 덩굴이 없다.
		if near or p.y>138.3 or (p.x>127.2 and p.y>136.7):
			continue
		var e := .2
		var out := Vector3(soil_y(p-Vector2(e,0))-soil_y(p+Vector2(e,0)),2.*e,soil_y(p+Vector2(0,e))-soil_y(p-Vector2(0,e))).normalized()
		var mound := .08+.42*maxf(0.,.35+wide_noise(at_world(p,0),.55))
		# 두 길 사이 둑은 덤불이 눈높이 가까이 부풀고, 길가로 가면서 낮아진다.
		if p.y>133.7 and p.x<127.0:
			var room := 1.
			for a: float in [0.,PI*.25,PI*.5,PI*.75,PI,PI*1.25,PI*1.5,PI*1.75]:
				for r: float in [.35,.7]:
					if on_floor(p+Vector2.from_angle(a)*r):
						room = minf(room,r-.15)
			mound = .10+room*(.62+.62*maxf(0.,.45+wide_noise(at_world(p,0),.75)))
		vines.put(at_world(p,soil_y(p)+mound*sqrt(dice.randf())),out+Vector3(dice.randf_range(-.4,.4),.3,dice.randf_range(-.4,.4)),dice.randf_range(.42,.80),KUDZU_TINTS[dice.randi()%6])
		# 칡 사이로 잔잎 덤불이 고개를 내민다.
		if placed%26==0:
			var size := dice.randf_range(.28,.5)*minf(1.,.4+mound)
			leaf_mass(at_world(p,soil_y(p)+mound*.75),Vector3(size,size*.8,size),80,HEDGE,.24,.44)
		placed += 1

## 길 아래 비탈에 무리 지은 시페루스. 곧은 줄기 끝에서 가는 잎이 우산살처럼 퍼진다.
func umbrella_sedge() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	var tries := 0
	while made<330 and tries<6000:
		tries += 1
		var p := Vector2(dice.randf_range(125.4,131.4),dice.randf_range(131.4,135.6))
		if on_floor(p) or on_floor(p+Vector2(-.12,.16)) or p.y>along_axis_y(p.x)-.25:
			continue
		var tall := dice.randf_range(.65,1.25)
		var foot := at_world(p,soil_y(p)-.05)
		var head := foot+Vector3(dice.randf_range(-.18,.18),tall,dice.randf_range(-.18,.18))
		var tone := Color(SEDGE[made%5]).srgb_to_linear()
		var side := Vector3(.006,0,.004)
		for v: Vector3 in [foot-side,foot+side,head+side,foot-side,head+side,head-side]:
			tool.set_color(tone*.7)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(v)
		var spokes := dice.randi_range(12,17)
		for k in spokes:
			var a := TAU*k/spokes+dice.randf()*.3
			var ray := Vector3(cos(a),0,sin(a))
			var long := dice.randf_range(.20,.34)
			var mid := head+ray*long*.55+Vector3.UP*.05
			var tip := head+ray*long+Vector3.DOWN*dice.randf_range(.02,.10)
			var across := ray.cross(Vector3.UP)*.009
			for v: Vector3 in [head,mid-across,mid+across,mid+across,mid-across,tip]:
				tool.set_color(tone*dice.randf_range(.8,1.15))
				tool.set_normal((Vector3.UP+ray*.3).normalized())
				tool.add_vertex(v)
		made += 1
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .65
	skin.backlight_enabled = true
	skin.backlight = Color(.07,.11,.03)
	var node := MeshInstance3D.new()
	node.name = "BankSedge"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

## 그 자리의 동서 위치에서 아래 길 가운데의 남북 자리
func along_axis_y(x: float) -> float:
	var axis: Array = fork.path.axis
	for i in range(1,axis.size()-1):
		if x<axis[i+1][0]:
			return lerpf(axis[i][1],axis[i+1][1],clampf(inverse_lerp(axis[i][0],axis[i+1][0],x),0.,1.))
	return axis[-1][1]

func bank_litter() -> void:
	# 갈색 가랑잎은 단의 안쪽 구석과 길 양 가장자리에 쓸려 쌓이고, 한가운데에는 드문드문 떨어져 있다.
	for i in 26000:
		var p := Vector2(dice.randf_range(124.,133.),dice.randf_range(132.5,144.8))
		if not on_floor(p):
			continue
		var y := float(level_of.call(Vector2(p.x,-p.y)))
		if not is_finite(y):
			continue
		var nook := 0.
		for a: float in [0.,PI*.25,PI*.5,PI*.75,PI,PI*1.25,PI*1.5,PI*1.75]:
			var q := p+Vector2.from_angle(a)*.13
			if not on_floor(q):
				nook = maxf(nook,.75)
				continue
			var next := float(level_of.call(Vector2(q.x,-q.y)))
			if is_finite(next) and next-y>.08:
				nook = 1.
		nook *= smoothstep(-.35,.25,wide_noise(at_world(p,0),1.1))
		if dice.randf()>.03+.9*nook:
			continue
		sprig(at_world(p,y+.022+.035*nook*dice.randf()),Vector3(dice.randf_range(-.35,.35),1.,dice.randf_range(-.35,.35)),dice.randf()*TAU,dice.randf_range(.15,.29),FALLEN[i%6])

## 길 아래 비탈을 뒤덮은 덤불과 칡. 멀리 바다가 보이게 낮게 둔다.
func sea_thicket() -> void:
	var west := flat_poly(fork.thicket)
	var made := 0
	var tries := 0
	while made<215 and tries<7000:
		tries += 1
		var p := Vector2(dice.randf_range(117.,137.5),dice.randf_range(126.5,137.5))
		var inland := Geometry2D.is_point_in_polygon(p,west)
		if not inland and (p.x<125.4 or p.y>along_axis_y(p.x)-1.35 or p.x<126.6 and p.y<131.6):
			continue
		var open := false
		for a in 9:
			var reach := .75 if a<8 else 0.
			open = open or is_finite(float(level_of.call(Vector2(p.x,-p.y)+Vector2.from_angle(a*PI*.25)*reach)))
		if open:
			continue
		var y := soil_y(p)
		# 서쪽은 사람 키를 넘게 우거지고, 바다 쪽은 낮다.
		var size := dice.randf_range(.8,1.35) if inland else dice.randf_range(.5,.95)
		leaf_mass(at_world(p,y+size*(.55 if inland else .35)),Vector3(size,size*(.95 if inland else .62),size),130 if inland else 90,HEDGE if made%3 else GOLD,.16,.34)
		for k in 7:
			var q := p+Vector2.from_angle(dice.randf()*TAU)*dice.randf()*.8
			vines.put(at_world(q,soil_y(q)+size*(1.2 if inland else .6)),Vector3(dice.randf_range(-.4,.4),1.,dice.randf_range(-.4,.4)),dice.randf_range(.5,.85),KUDZU_TINTS[k%6])
		made += 1

## 담 안쪽의 낮은 집. 아래는 붉은 갈색 널, 위는 황토벽이고 붉은 기와 차양이 낮게 둘러 있다.
func lower_house() -> void:
	for side: Array in [[Vector2(126.10,143.40),Vector2(130.40,139.40),0.],[Vector2(130.40,139.40),Vector2(136.30,146.60),2.35]]:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var way := (b-a).normalized()
		var along := Vector3(way.x,0,-way.y)
		var out := along.cross(Vector3.UP)
		var face := Transform3D(Basis(along,Vector3.UP,out),at_world(a,40.5))
		var wide := a.distance_to(b)
		var from: float = side[2]
		var x := from
		var i := 0
		while x<wide-.02:
			var w := minf(.13+.015*sin(i*2.3),wide-x)
			piece(face*Vector3(x+w*.5,1.12,.030+.004*sin(i*1.7)),Vector3(w-.007,2.24,.022),["6e4030","63382a","7a4936","5a3327"][(i*5+i/4)%4],face.basis)
			x += w
			i += 1
		piece(face*Vector3((from+wide)*.5,2.46,.022),Vector3(wide-from,.44,.02),"a08d66",face.basis)
		if from>0.:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var down := (Vector3.DOWN*.42+out).normalized()
		pantiles(tool,face*Vector3(-.15,2.78,.03),along,down,wide+.3,.62,6,PackedVector2Array(),Color(.40,.205,.105),0.,.34)
		tiled(tool,"BankRedTiles",.62)
		((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		piece(face*Vector3(wide*.5,2.60,.34),Vector3(wide+.3,.03,.64),"4b372a",face.basis*Basis(Vector3.RIGHT,.40))
