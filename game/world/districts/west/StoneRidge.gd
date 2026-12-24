extends "res://world/districts/west/RidgeLane.gd"
## 서쪽 능선의 큰 석축. N042·N039·N038·F125·N041 사진에서 읽었다. 높이와 집의 뒷면은 추정이다.
## 산책길이 다듬돌 석축의 모서리를 돌아, 왼쪽은 수레가 다니는 비탈이고 오른쪽은 닳은 돌턱을 박은 낮은 계단인 오르막이 된다.
## 석축 위에는 흰 콘크리트 처마를 두른 돌집, 오르막 건너편에는 블록담과 초록 골판을 댄 이층집, 골함석 울타리가 있다.
## 길과 담의 줄은 tools/world/stone_ridge.py와 같다. 난간·가로등·전봇대 같은 물건은 StoneGoods.gd가 놓는다.
const WAY_IN := [Vector2(55.75,228.95),Vector2(62.0,229.6),Vector2(66.0,230.1),Vector2(69.0,230.6),Vector2(71.0,231.6),Vector2(72.2,233.2),Vector2(72.25,234.4),Vector2(72.25,235.6)]
const WAY_OUT := [Vector2(56.25,225.6),Vector2(62.4,226.5),Vector2(66.4,227.0),Vector2(69.6,227.5),Vector2(72.3,228.2),Vector2(74.0,229.0),Vector2(76.1,230.2),Vector2(76.25,236.6)]
const CURVE := [Vector3(56.0,227.3,88.62),Vector3(62.2,228.05,89.95),Vector3(66.2,228.55,90.95),Vector3(69.3,229.05,91.75),Vector3(72.0,230.0,92.30),Vector3(73.9,232.2,92.60),Vector3(74.0,236.4,92.80)]
const CLIMB_L := [Vector2(72.25,235.6),Vector2(70.9,238.1),Vector2(69.75,240.15),Vector2(68.85,242.3),Vector2(68.5,244.45),Vector2(68.5,246.85),Vector2(69.0,248.3),Vector2(70.4,250.75),Vector2(72.0,253.45),Vector2(73.18,254.8)]
const CLIMB_R := [Vector2(75.75,237.4),Vector2(74.6,239.4),Vector2(73.65,240.85),Vector2(73.05,242.45),Vector2(72.85,244.05),Vector2(72.9,245.8),Vector2(73.2,246.9),Vector2(74.25,248.65),Vector2(75.74,250.4),Vector2(76.34,251.64)]
const LOW := 92.80
const HIGH := 100.43
const COUNT := 33
const RISER := .158
const RAMP := .39
const HOUSE := Vector3(73.75,0,-245.3)
const HOUSE_X := Vector3(.5398,0,.8418)
const TOP := 97.30
const WALL := [Vector2(56.4,243.2),Vector2(56.6,232.2),Vector2(71.3,234.6),Vector2(70.35,237.0),Vector2(69.1,239.6),Vector2(68.1,242.1),Vector2(67.8,244.5),Vector2(67.8,246.9),Vector2(68.3,248.5)]
const FENCE := [Vector2(76.25,236.6),Vector2(76.1,230.2)]
const CHERRY := [Vector2(59.9,226.5),Vector2(64.0,227.0),Vector2(67.9,227.5)]
const GRANITES := ["a2a6ac","959aa1","a8a9ab","8e939b","aca8a4","9b9ea2","8b9198","a6a29e","999fa7","a7a8ab","909499"]
static var clean_tin: Shader
## 오르막 바닥과 돌턱에 곱하는 빛깔
var flight_tone := Color.WHITE
const FRESH := ["4f7a34","6a9a44","3f6630","86ad55"]

func build_stone(village: Node3D,height: Callable) -> void:
	start(village,height,"StoneGear",1313)
	way_paving()
	climb_steps()
	great_wall()
	close("StoneWall_")
	stone_hall()
	close("StoneHall_")
	block_wall()
	close("StoneBlocks_")
	striped_house()
	close("StoneHouse_")
	tin_side()
	close("StoneTin_")
	white_flats()
	close("StoneFlats_")
	wall = Transform3D.IDENTITY
	way_marks(height)
	way_green()
	finish_cards("StoneLeaves",70.)
	finish_masses("StoneGreen")
	finish_sprigs("StoneSprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("StoneSmall_")
	for i in CHERRY.size():
		feet.append(Vector3(CHERRY[i].x,way_level(CHERRY[i]),-CHERRY[i].y))

func way_level(p: Vector2) -> float:
	var best := INF
	var level := 0.
	for i in CURVE.size()-1:
		var a := Vector2(CURVE[i].x,CURVE[i].y)
		var c := Vector2(CURVE[i+1].x,CURVE[i+1].y)
		var t := clampf((p-a).dot(c-a)/(c-a).length_squared(),0.,1.)
		var far := p.distance_to(a.lerp(c,t))
		if far<best:
			best = far
			level = lerpf(CURVE[i].z,CURVE[i+1].z,t)
	return level

## 오르막 가운데 길이의 비율 t에서 왼쪽 끝과 오른쪽 끝
func climb_at(t: float) -> Array:
	return pair_at(CLIMB_L,CLIMB_R,t)

static func pair_at(left: Array,right: Array,t: float) -> Array:
	var runs := [0.]
	for i in left.size()-1:
		runs.append(runs[-1]+(((left[i] as Vector2)+right[i])*.5).distance_to(((left[i+1] as Vector2)+right[i+1])*.5))
	var s: float = clampf(t,0.,1.)*runs[-1]
	for i in left.size()-1:
		if s<=runs[i+1] or i==left.size()-2:
			var f: float = (s-runs[i])/(runs[i+1]-runs[i])
			return [(left[i] as Vector2).lerp(left[i+1],f),(right[i] as Vector2).lerp(right[i+1],f)]
	return []

func ground_at(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,-p.y)

# --- 길 --------------------------------------------------------------------

func way_paving() -> void:
	var level := func(p: Vector2) -> float: return way_level(p)
	var pale := floor_skin(Color(.88,.88,.85))
	sheet(floor_cells(WAY_IN.slice(0,5),WAY_OUT.slice(0,5),level),pale,"StoneWay")
	sheet(floor_cells(WAY_IN.slice(4),WAY_OUT.slice(4),level),floor_skin(Color(.70,.71,.70)),"StoneApron")
	# 오르막 첫 단과 빈터 사이의 세모난 자리
	sheet(floor_cells([Vector2(72.25,235.6),Vector2(72.25,235.6)],[Vector2(76.25,236.6),Vector2(75.75,237.4)],level,false),floor_skin(Color(.70,.71,.70)),"StoneApronEnd")
	# 산책길의 이음매
	for i in 9:
		var t := (i+.7)/9.5
		var a := Vector2(55.9,229.0).lerp(Vector2(69.,230.6),t)
		var c := Vector2(56.4,225.65).lerp(Vector2(69.6,227.5),t)
		span(ground_at(a,way_level(a)+.002),ground_at(c,way_level(c)+.002),.014,.008,"6e6a5e")
	# 길 양쪽의 콘크리트 턱
	for side: Array in [[WAY_IN,.09,.16,.15,"s#a7a294"],[WAY_OUT.slice(0,7),-.07,.12,.13,"s#a09b8d"]]:
		var line: Array = side[0]
		for i in line.size()-1:
			var a: Vector2 = line[i]
			var c: Vector2 = line[i+1]
			var n: Vector2 = Vector2(-(c-a).y,(c-a).x).normalized()*float(side[1])
			var parts := maxi(1,roundi(a.distance_to(c)/1.2))
			for k in parts:
				var p: Vector2 = a.lerp(c,float(k)/parts)+n
				var q: Vector2 = a.lerp(c,float(k+1)/parts)+n
				span(ground_at(p,way_level(p)+side[3]*.5-.07),ground_at(q,way_level(q)+side[3]*.5-.07),side[2],side[3]+.14,side[4])

## 왼쪽은 수레 비탈, 오른쪽은 돌턱을 박은 계단인 오르막. cuts_at은 길이의 비율로 적은 단 코의 자리다.
func stone_flight(left: Array,right: Array,low: float,high: float,cuts_at: Array,title: String) -> void:
	var ramp := []
	var tread := []
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 39
	noise.frequency = .8
	var count := cuts_at.size()-1
	var each := (high-low)/count
	var dim := func(p: Vector2,more: float) -> Color:
		var d := clampf(.10+.26*noise.get_noise_2d(p.x,p.y)+.12*noise.get_noise_2d(p.x*6.,p.y*6.)+more,0.,.65)
		return Color(1.-d,1.-d*.98,1.-d*.93)
	for i in count:
		var y0 := low+i*each
		var y1 := y0+each
		for k in 2:
			var a := pair_at(left,right,lerpf(cuts_at[i],cuts_at[i+1],k*.5))
			var c := pair_at(left,right,lerpf(cuts_at[i],cuts_at[i+1],(k+1)*.5))
			for j in 5:
				var p := []
				var tones := []
				for q: Vector2 in [Vector2(0,j),Vector2(1,j),Vector2(1,j+1),Vector2(0,j+1)]:
					var row: Array = a if q.x==0. else c
					var at: Vector2 = (row[0] as Vector2).lerp(row[1],RAMP*q.y/5.)
					p.append(ground_at(at,lerpf(y0,y1,(k+q.x)*.5)))
					tones.append(dim.call(at,.30*pow(absf(q.y/2.5-1.),4.)))
				ramp.append([p,p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,-v.z)),tones])
		var a := pair_at(left,right,cuts_at[i])
		var c := pair_at(left,right,cuts_at[i+1])
		var deep: float = ((a[0] as Vector2)+a[1]).distance_to((c[0] as Vector2)+c[1])*.5
		var from := .10/deep
		for j in 8:
			var p := []
			var tones := []
			for q: Vector2 in [Vector2(from,j),Vector2(1.+.07/deep,j),Vector2(1.+.07/deep,j+1),Vector2(from,j+1)]:
				var u := lerpf(RAMP,1.,q.y/8.)
				var at: Vector2 = (a[0] as Vector2).lerp(a[1],u).lerp((c[0] as Vector2).lerp(c[1],u),q.x)
				p.append(ground_at(at,lerpf(y0+RISER,y1,minf(q.x,1.))-(.022 if q.x<.5 else .006)))
				tones.append(dim.call(at,.34*pow(minf(q.x,1.),6.)+.25*pow(q.y/8.,8.)))
			tread.append([p,p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,-v.z)),tones])
		# 비탈 쪽으로 드러난 옆면
		var m0: Vector2 = (a[0] as Vector2).lerp(a[1],RAMP)
		var m1: Vector2 = (c[0] as Vector2).lerp(c[1],RAMP)
		var side := [ground_at(m0,y0-.05),ground_at(m0,y0+RISER-.01),ground_at(m1,y1),ground_at(m1,y1-.05)]
		ramp.append([side,[Vector2(0,0),Vector2(0,.2),Vector2(.6,.1),Vector2(.6,0)],[Color(.5,.49,.45),Color(.7,.69,.65),Color(.6,.59,.55),Color(.5,.49,.45)]])
		# 앞턱에 박은 화강암. 두세 토막이고 토막마다 조금씩 어긋난다.
		var cuts := [RAMP]
		var pieces_of := 2+dice.randi()%2
		for k in range(1,pieces_of):
			cuts.append(lerpf(RAMP,.96,(k+dice.randf_range(-.22,.22))/pieces_of))
		cuts.append(.998)
		var ahead: Vector2 = (((c[0] as Vector2)+c[1])-((a[0] as Vector2)+a[1])).normalized()
		# 토막 사이로 속이 비치지 않게 뒤를 막는다.
		var b0: Vector2 = (a[0] as Vector2).lerp(a[1],RAMP)+ahead*.05
		var b1: Vector2 = (a[1] as Vector2)+ahead*.05
		ramp.append([[ground_at(b0,y0-.06),ground_at(b0,y0+RISER-.015),ground_at(b1,y0+RISER-.015),ground_at(b1,y0-.06)],[Vector2(0,0),Vector2(0,.2),Vector2(1,.2),Vector2(1,0)],[Color(.3,.28,.25),Color(.3,.28,.25),Color(.3,.28,.25),Color(.3,.28,.25)]])
		# 뒤막이와 디딤판 사이를 덮는다. 비면 이음 위쪽으로 하늘빛이 샌다.
		var b2 := b0+ahead*.09
		var b3 := b1+ahead*.09
		ramp.append([[ground_at(b0,y0+RISER-.016),ground_at(b2,y0+RISER-.03),ground_at(b3,y0+RISER-.03),ground_at(b1,y0+RISER-.016)],[Vector2(0,0),Vector2(0,.1),Vector2(1,.1),Vector2(1,0)],[Color(.3,.28,.25),Color(.3,.28,.25),Color(.3,.28,.25),Color(.3,.28,.25)]])
		for k in cuts.size()-1:
			var p0: Vector2 = (a[0] as Vector2).lerp(a[1],cuts[k]+.003)
			var p1: Vector2 = (a[0] as Vector2).lerp(a[1],cuts[k+1]-.003)
			kerb_stone(kerb,noise,p0,p1,ahead,y0-.06,y0+RISER+dice.randf_range(-.008,.010),.17+dice.randf_range(0.,.035))
	sheet(ramp,floor_skin(Color(.60,.61,.61)*flight_tone),title+"Ramp")
	sheet(tread,floor_skin(Color(.69,.70,.69)*flight_tone),title+"Treads")
	stones_up(kerb,title+"Kerbs")

func climb_steps() -> void:
	stone_flight(CLIMB_L,CLIMB_R,LOW,HIGH,range(COUNT+1).map(func(i: int) -> float: return float(i)/COUNT),"Stone")
	# 첫 단 밑과 빈터의 이음매, 비탈과 계단 사이에 바른 검은 줄
	span(ground_at(CLIMB_L[0],LOW-.075),ground_at(CLIMB_R[0],LOW-.066),.13,.12,"s#66655f")
	for i in 90:
		var a := climb_at(i/90.)
		var c := climb_at((i+1)/90.)
		var u := RAMP-.018+.006*sin(i*1.9)
		var v := RAMP-.018+.006*sin((i+1)*1.9)
		span(ground_at((a[0] as Vector2).lerp(a[1],u),lerpf(LOW,HIGH,i/90.)-.002),ground_at((c[0] as Vector2).lerp(c[1],v),lerpf(LOW,HIGH,(i+1)/90.)-.002),.055+.02*sin(i*2.7),.016,"s#3b3a37")
	# 비탈과 석축 사이의 턱과 도랑, 블록담 밑의 턱
	for i in 40:
		var a := climb_at(i/40.)
		var c := climb_at((i+1)/40.)
		var y0 := lerpf(LOW,HIGH,i/40.)
		var y1 := lerpf(LOW,HIGH,(i+1)/40.)
		var n: Vector2 = ((a[0] as Vector2)-a[1]).normalized()
		var m: Vector2 = ((c[0] as Vector2)-c[1]).normalized()
		span(ground_at(a[0]+n*.08,y0-.02),ground_at(c[0]+m*.08,y1-.02),.20,.30,"s#9a968b")
		span(ground_at(a[0]+n*.38,y0-.24),ground_at(c[0]+m*.38,y1-.24),.44,.10,"s#4c4a40")
		if i<37:
			span(ground_at(a[1]+n*.07,y0+.09),ground_at(c[1]+m*.07,y1+.09),.15,.34,"s#8b877c")

func stones_up(tool: SurfaceTool,title: String) -> void:
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	var skin := gen("p_stone_grain",1.3,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	node.material_override = skin
	# 낮은 돌이라 제 그림자가 앞면에 줄무늬로 앉는 것이 더 눈에 띈다.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 땅에 반쯤 묻힌 막돌. 공을 찌그러뜨려 면마다 다르게 깎는다.
func field_stone(tool: SurfaceTool,at_of: Vector3,half: Vector3,tint: String) -> void:
	var tone := Color(tint)
	var cuts := []
	for i in 7:
		cuts.append([Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized(),dice.randf_range(.62,.92)])
	var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.3,.3))
	var shift := Vector2(dice.randf(),dice.randf())*3.
	var point := func(i: int,j: int) -> Array:
		var a := TAU*i/12.
		var h := PI*j/7.
		var p := Vector3(cos(a)*sin(h),cos(h),sin(a)*sin(h))
		for c: Array in cuts:
			var over: float = p.dot(c[0])-c[1]
			if over>0.:
				p -= c[0]*over
		var dirt := clampf(.72+.35*p.y,.45,1.05)
		return [at_of+turn*(p*half),Color(tone.r*dirt,tone.g*dirt,tone.b*dirt*.97),shift+Vector2(a*.12,h*.12)]
	for i in 12:
		for j in 7:
			for q: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var v: Array = point.call(i+q.x,j+q.y)
				tool.set_color(v[1])
				tool.set_uv(v[2])
				tool.add_vertex(v[0])

# 앞면과 모서리가 닳은 긴 돌 한 토막. 윗면은 조금 우묵하고 앞이 들쭉날쭉하다.
func kerb_stone(tool: SurfaceTool,noise: FastNoiseLite,a: Vector2,c: Vector2,ahead: Vector2,low: float,high: float,deep: float) -> void:
	var cols := maxi(3,roundi(a.distance_to(c)/.11))
	var tone := Color(["9b9d9e","a5a5a3","909395","a9a6a1","979897"][dice.randi()%5] as String)*flight_tone
	var shift := Vector2(dice.randf(),dice.randf())*3.
	var rows := []
	for k in cols+1:
		var t := float(k)/cols
		var p := a.lerp(c,t)
		var jut := .030*noise.get_noise_2d(p.x*3.,p.y*3.+high)
		var chip := .022*maxf(0.,noise.get_noise_2d(p.x*8.+20.,p.y*8.))+(.012 if k==0 or k==cols else 0.)
		var row := []
		var last := Vector2(-.012,low)
		var around := 0.
		for q: Array in [[-.012,low,.60],[-.014,lerpf(low,high,.6),.80],[-.011+chip*.3,high-.020-chip*.5,.94],[.002+chip*.8,high-.005-chip*.3,1.04],[.03+chip,high-.001,1.02],[deep*.7,high-.003,1.],[deep,high-.012,.70],[deep+.006,high-.06,.5]]:
			var at: Vector2 = p+ahead*(float(q[0])+jut)
			around += last.distance_to(Vector2(q[0],q[1]))
			last = Vector2(q[0],q[1])
			var dirt: float = clampf(.9+.35*noise.get_noise_2d(at.x*2.,at.y*2.+high),.6,1.1)*q[2]
			row.append([ground_at(at,q[1]),Color(tone.r*dirt,tone.g*dirt,tone.b*dirt*.98),shift+Vector2(t*a.distance_to(c),around)])
		rows.append(row)
	for k in cols:
		for j in 7:
			for q: Array in [rows[k][j],rows[k][j+1],rows[k+1][j+1],rows[k][j],rows[k+1][j+1],rows[k+1][j]]:
				tool.set_color(q[1])
				tool.set_uv(q[2])
				tool.add_vertex(q[0])
	for k: int in [0,cols]:
		for j in range(1,6):
			var tri := [rows[k][0],rows[k][j],rows[k][j+1]]
			if k==0:
				tri.reverse()
			for q: Array in tri:
				tool.set_color(q[1]*Color(.7,.7,.7))
				tool.set_uv(q[2])
				tool.add_vertex(q[0])

# --- 석축 ------------------------------------------------------------------

func foot_level(p: Vector2) -> float:
	var best := INF
	var level := 0.
	for i in 41:
		var a: Vector2 = climb_at(i/40.)[0]
		if p.distance_to(a)<best:
			best = p.distance_to(a)
			level = lerpf(LOW,HIGH,i/40.)
	return way_level(p) if p.y<235.4 else level

func great_wall() -> void:
	var low := [88.6,88.0]
	for i in range(2,WALL.size()):
		low.append(minf(foot_level(WALL[i])-.5,TOP-.5))
	# 두 면이 모서리에서 물리게 한 줄로 쌓는다.
	west_face(WALL[0],WALL[1],WALL[2],88.6,low[1],TOP,.62,4140,"StoneWest")
	var face := CarvedWall.new(WALL.slice(1),low.slice(1),WALL.slice(1).map(func(_p: Vector2) -> float: return TOP),-1.,.62,4139,.26,[WALL[0]])
	face.tones = GRANITES
	face.roundness = .55
	face.sunned = .10
	face.drip = .25
	face.backing()
	face.ashlar(.66,.36,.007,.042)
	face_up(face,"StoneGreatWall","p_stone_grain",1.3)
	# 석축 속과 윗마당
	prism([Vector2(56.65,243.2),Vector2(66.4,243.2),Vector2(66.4,248.6),Vector2(68.15,248.6),Vector2(67.6,246.9),Vector2(67.6,244.5),Vector2(67.9,242.0),Vector2(68.9,239.5),Vector2(70.15,236.9),Vector2(71.0,234.8),Vector2(56.85,232.5)],87.6,TOP-.02,"s#aaa79c")
	# 돌집 둘레의 마당
	var flat := func(p: Vector2) -> float: return TOP+.006+.004*sin(p.x*1.3+p.y)
	sheet(floor_cells([Vector2(66.0,234.0),Vector2(66.45,237.0),Vector2(66.9,239.6),Vector2(67.3,242.0),Vector2(67.55,244.0)],[Vector2(71.05,234.75),Vector2(70.15,237.0),Vector2(68.9,239.55),Vector2(67.92,242.05),Vector2(67.62,244.5)],flat),floor_skin(Color(.66,.67,.65)),"StoneYard")
	sheet(floor_cells([Vector2(57.0,248.5),Vector2(68.0,248.5)],[Vector2(57.0,243.6),Vector2(67.6,243.9)],flat),floor_skin(Color(.62,.63,.60)),"StoneYardNorth")
	# 난간을 세운 흰 턱
	var crown := [Vector2(66.6,233.95),Vector2(71.05,234.75),Vector2(70.15,237.0),Vector2(68.9,239.55),Vector2(67.92,242.05),Vector2(67.62,244.5),Vector2(67.62,246.9),Vector2(68.1,248.4)]
	for i in crown.size()-1:
		var a: Vector2 = crown[i]
		var c: Vector2 = crown[i+1]
		span(ground_at(a,TOP+.11),ground_at(c,TOP+.11),.20,.26,"s#cfccc2")
		# 검은 쇠난간과 붉게 칠한 손잡이
		var parts := maxi(1,roundi(a.distance_to(c)/1.35))
		for k in parts:
			var p := a.lerp(c,float(k)/parts)
			var q := a.lerp(c,float(k+1)/parts)
			piece(ground_at(p,TOP+.78),Vector3(.045,1.10,.045),"26262a")
			span(ground_at(p,TOP+1.34),ground_at(q,TOP+1.34),.055,.040,"7d3b2c")
			for y: float in [.36,1.18]:
				span(ground_at(p,TOP+y),ground_at(q,TOP+y),.030,.022,"26262a")
			var bars := roundi(p.distance_to(q)/.125)
			for m in range(1,bars):
				piece(ground_at(p.lerp(q,float(m)/bars),TOP+.77),Vector3(.014,.80,.014),"26262a")

# 석축의 서쪽 면은 매끈한 콘크리트이고, 모서리 돌만 줄마다 길고 짧게 물려 들어온다.
func west_face(from: Vector2,to: Vector2,beyond: Vector2,low_from: float,low: float,peak: float,slant: float,seed_of: int,title: String) -> void:
	var stones := CarvedWall.new([from,to],[low_from,low],[peak,peak],-1.,slant,seed_of,.26,[null,beyond])
	stones.tones = GRANITES
	stones.roundness = .55
	stones.sunned = .10
	stones.drip = .25
	var long: float = stones.ends[-1]
	var cells := []
	var stain := FastNoiseLite.new()
	stain.seed = 43
	stain.frequency = .6
	var y := low
	var j := 0
	while y<peak:
		var top := y+.36*(1.+.22*sin(j*2.3+1.)+.10*sin(j*5.1))
		if peak-top<.18:
			top = peak
		var wide: float = [.42,.96,.58,1.12,.40,.82][j%6]
		stones.stone(PackedVector2Array([Vector2(long-wide+.007,y+.007),Vector2(long,y+.007),Vector2(long,top-.007),Vector2(long-wide+.007,top-.007)]),.040)
		var edge := long-wide
		var cols := 24
		for k in cols:
			var points := []
			var uvs := []
			var tones := []
			for q: Vector2 in [Vector2(float(k)/cols*edge,y),Vector2(float(k)/cols*edge,top),Vector2(float(k+1)/cols*edge,top),Vector2(float(k+1)/cols*edge,y)]:
				points.append(stones.spot(q,.022))
				uvs.append(q)
				var d := .86+.16*stain.get_noise_2d(q.x*1.2,q.y*.8)+.16*stain.get_noise_2d(q.x*5.,q.y*.35)-.32*(1.-smoothstep(.2,2.2,q.y-low-.6+1.2*stain.get_noise_2d(q.x*2.,3.)))
				# 거푸집 이음 자리
				if absf(fposmod(q.y-88.,1.8)-.9)<.20:
					d -= .05
				tones.append(Color(d,d*.985,d*.94))
			cells.append([points,uvs,tones])
		y = top
		j += 1
	stones.backing()
	face_up(stones,title+"Quoins","p_stone_grain",1.3)
	sheet(cells,floor_skin(Color(.86,.84,.78),"p_conc_pebbled",1.5),title+"Face")

# --- 석축 위의 돌집 -----------------------------------------------------------

func stone_hall() -> void:
	const W := 9.6
	const D := 10.2
	const EAVE := 100.95
	var u := Vector3(.9869,0,-.1611)
	var from := Vector3(56.85,0,-232.52)
	frame(from,u)
	var stone_face := func(origin: Vector3,x: Vector3,wide: float,low: float,seed_of: int,title: String) -> void:
		var a := Vector2(origin.x,-origin.z)
		var c := a+Vector2(x.x,-x.z)*wide
		var face := CarvedWall.new([a,c],[low,low],[EAVE,EAVE],-1.,0.,seed_of,.06)
		face.tones = ["b9b6b3","afaba8","c1bdb9","aaa6a3","b6b0ac","bdb9b5","a5a2a0"]
		face.mud = Color(.50,.46,.39)
		face.roundness = .3
		face.rise = 0.
		face.backing()
		face.ashlar(.62,.31,.005,.018)
		face_up(face,title,"p_stone_grain",1.2)
	var hall := wall
	stone_face.call(hall.origin,u,W,TOP-.1,71,"StoneHallSouth")
	prism([at(.1,-.1),at(W-.1,-.1),at(W-.1,-D+.1),at(.1,-D+.1)],TOP-.2,EAVE,"s#b3a896")
	# 서쪽 옆면
	var stone_edge := hall*Vector3(0,0,-D)
	var corner := hall.origin
	var ahead := hall*Vector3(2.,0,0)
	wall = Transform3D.IDENTITY
	west_face(Vector2(stone_edge.x,-stone_edge.z),Vector2(corner.x,-corner.z),Vector2(ahead.x,-ahead.z),TOP-.1,TOP-.1,EAVE,0.,72,"StoneHallWest")
	# 정상 쪽에서 내려다보이는 북쪽
	stone_face.call(hall*Vector3(W,0,-D),-u,W,TOP-.1,75,"StoneHallNorth")
	# 문이 난 동쪽 앞면. x는 남쪽 모서리에서 북쪽
	frame(hall*Vector3(W,0,0),-hall.basis.z)
	stone_face.call(wall.origin,wall.basis.x,3.1,TOP-.1,73,"StoneHallEastA")
	stone_face.call(wall*Vector3(6.5,0,0),wall.basis.x,D-6.5,TOP-.1,74,"StoneHallEastB")
	for x: float in [3.3,6.3]:
		b(x,(TOP+EAVE)*.5,.18,.42,EAVE-TOP,.62,"s#e3e0d7")
	b(4.8,(TOP+EAVE)*.5,-.02,2.7,EAVE-TOP,.10,"s#dad7cd")
	b(4.8,TOP+1.12,.05,1.75,2.24,.05,"2d2c2a")
	for k in 2:
		b(4.37+k*.86,TOP+1.12,.09,.80,2.16,.04,"4c4a45")
		b(4.37+k*.86,TOP+1.24,.115,.60,1.70,.012,"3f4b4c")
		b(4.37+k*.86+(.33 if k==0 else -.33),TOP+1.1,.14,.025,.40,.04,"b8b4a8")
	b(4.8,TOP+2.42,.22,2.5,.14,.44,"s#d8d5ca")
	# 붉은 갈색 살창 둘
	for x: float in [4.05,5.55]:
		b(x,TOP+3.02,.05,.98,.62,.03,"2a1f1c")
		for k in 7:
			b(x-.45+k*.15,TOP+3.02,.08,.035,.62,.035,"7a392c")
		for k in 4:
			b(x,TOP+2.75+k*.18,.085,.98,.030,.035,"7a392c")
	# 처마: 밖으로 뻗은 보와 두꺼운 흰 판
	wall = hall
	const OUT := 1.25
	b(W*.5,EAVE+.42,-D*.5,W+OUT*2.,.24,D+OUT*2.,"s#e6e4dc")
	for q: Array in [[W*.5,OUT-.06,W+OUT*2.,.12],[W*.5,-D-OUT+.06,W+OUT*2.,.12],[-OUT+.06,-D*.5,.12,D+OUT*2.],[W+OUT-.06,-D*.5,.12,D+OUT*2.]]:
		b(q[0],EAVE+.40,q[1],q[2],.44,q[3],"s#efede6")
	for k in 7:
		b(.35+k*(W-.7)/6.,EAVE+.14,-D*.5,.26,.34,D+OUT*2.-.5,"s#dcd9cf")
	for k in 7:
		b(W*.5,EAVE+.13,-.35-k*(D-.7)/6.,W+OUT*2.-.5,.32,.26,"s#dcd9cf")
	b(W*.5,EAVE+.60,-D*.5,W+OUT,.14,D+OUT,"s#c3c1b8")
	b(W*.5,EAVE+.74,-D*.5,W-1.2,.16,D-1.2,"s#b5b3aa")
	wall = Transform3D.IDENTITY

# --- 블록담과 이층집 -----------------------------------------------------------

func block_wall() -> void:
	# 울타리와 문 사이의 넓은 기둥
	var post := [Vector2(76.25,236.6),Vector2(75.78,237.35)]
	block_run(post,92.0,95.05,901)
	# 계단을 따라 한 단씩 높아지는 담
	var t := .055
	var k := 0
	while t<.90:
		var next := minf(t+.0545,.905)
		var a: Vector2 = climb_at(t)[1]
		var c: Vector2 = climb_at(next)[1]
		var level := lerpf(LOW,HIGH,(t+next)*.5)
		block_run([a,c],level-.9,snappedf(level+1.42,.2)+.02,902+k)
		# 가시철사를 걸었던 쇠막대
		if k%2==0:
			piece(ground_at(a+Vector2(.07,0),snappedf(level+1.42,.2)+.28),Vector3(.014,.56,.014),"5a4a40")
		t = next
		k += 1

func block_run(line: Array,low: float,high: float,seed_of: int) -> void:
	# 바깥이 가는 방향의 오른쪽이 되게 위에서 아래로 쌓는다.
	line = [line[1],line[0]]
	var face := CarvedWall.new(line,[low,low],[high,high],-1.,0.,seed_of,.30)
	face.tones = ["a4a9b0","9da3aa","aaaeb4","999fa6","a2a6ab"]
	face.mud = Color(.44,.43,.40)
	face.drip = .55
	face.rise = .9
	face.chamfer = .0035
	face.flat = true
	face.shade = Vector2(.93,1.05)
	face.backing()
	face.courses(.40,.20,.0032,.0022)
	face_up(face,"StoneBlockRun","p_mortar_old",1.7)
	var a: Vector2 = line[0]
	var c: Vector2 = line[1]
	var u := (c-a).normalized()
	var n := Vector2(u.y,-u.x)
	var m := (a+c)*.5-n*.069
	piece(ground_at(m,(low+high)*.5+.004),Vector3(.135,high-low+.008,a.distance_to(c)-.004),"s#8c8c86",Basis.looking_at(Vector3(u.x,0,-u.y)))

func striped_house() -> void:
	const W := 7.8
	const L := 6.3
	const YARD := 93.2
	const EAVE := 99.55
	const PEAK := 100.75
	const MID := 3.7
	var cream := bright("p_mortar_old",2.8,Color(.93,.91,.85))
	var green := "5d8a66"
	# 서쪽 박공면. x는 북쪽 모서리에서 남쪽, 밖은 오르막 쪽이다.
	frame(HOUSE,HOUSE_X)
	var front := wall
	prism([at(.03,-.03),at(W-.03,-.03),at(W-.03,-L+.03),at(.03,-L+.03)],92.4,EAVE,"2#cfc4aa")
	panel(2.9,W,92.6,EAVE,0.,cream,"StoneHouseFront")
	gable_face(.0,W,EAVE-.02,EAVE,PEAK,.0,cream,"StoneHouseGable")
	# 마당 바닥과 북쪽 흙막이
	prism([Vector2(76.2,236.7),Vector2(75.85,237.4),Vector2(74.7,239.4),Vector2(73.8,240.85),Vector2(73.2,242.45),Vector2(73.0,244.05),Vector2(73.05,245.8),Vector2(73.35,246.9),Vector2(74.3,248.4),Vector2(79.2,248.8),Vector2(83.8,242.4),Vector2(80.8,236.8)],91.6,YARD,"s#8f8b80")
	prism([Vector2(73.75,247.75),Vector2(73.9,248.5),Vector2(79.6,249.3),Vector2(79.9,248.8)],92.4,98.7,"s#8d897d")
	# 초록 골판을 댄 왼쪽
	var tin := SurfaceTool.new()
	tin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := wall.basis*Basis(Vector3.UP,PI)
	for k in 4:
		tin_sheet(tin,wall*Vector3(.37+k*.73,92.7,.035+.004*(k%2)),way,.745,EAVE-92.7,Color(green).lightened(.05*(k%3)))
	tin_up(tin,"StoneHouseTin")
	# 흰 살을 층층이 내민 창 상자
	b(1.55,97.85,.20,1.24,2.62,.36,"4b4f4c")
	for k in 9:
		b(1.55,96.62+k*.305,.26,1.46,.075,.56,"a8a599")
		b(1.55,96.70+k*.305,.50,1.40,.10,.03,"98958a")
	for x: float in [.88,2.22]:
		b(x,97.85,.25,.06,2.66,.50,"a19e92")
	b(1.55,99.28,.27,1.60,.07,.62,"b9b5a8")
	# 이층 큰 창: 나무 창살과 검게 바랜 차양
	sash(5.25,98.25,.03,2.05,1.45,"4d3a2e",2,"cfd0c6")
	for k in 3:
		b(5.25,97.75+k*.36,.085,2.0,.022,.02,"5d4738")
	for k in 7:
		b(4.36+k*.297,98.25,.080,.020,1.42,.018,"5d4738")
	piece(wall*Vector3(5.25,99.16,.32),Vector3(2.45,.045,.72),"w#4a3a2f",wall.basis*Basis(Vector3.RIGHT,.30))
	for x: float in [4.15,5.25,6.35]:
		bar(Vector3(x,98.92,.03),Vector3(x,99.08,.58),.045,"4a3a2f")
	# 문간: 초록 기와를 얹은 작은 채
	b(4.75,94.35,.42,2.5,2.9,.84,"2#d3c8ae")
	b(4.55,94.25,.86,.95,2.05,.04,"4c4034")
	for k in 6:
		b(4.17+k*.152,94.25,.89,.03,2.0,.025,"6d5a48")
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moss := Color(.25,.41,.29)
	pantiles(tiles,wall*Vector3(3.25,96.32,.0),wall.basis.x,wall.basis*Vector3(0,-.36,1.).normalized(),3.05,1.32,6,PackedVector2Array(),moss,.7)
	b(4.75,95.86,.60,2.95,.05,1.25,"c9bfa6")
	b(4.75,96.34,.05,3.05,.14,.16,"3f6a4b")
	# 큰 지붕. 용마루는 동서로 뻗는다.
	for side: float in [-1.,1.]:
		var half := MID+.62 if side<0. else W-MID+.62
		var fall := (PEAK-EAVE)/(MID if side<0. else W-MID)
		var down := Vector3(side,-fall,0).normalized()
		var long := half*sqrt(1.+fall*fall)
		var start_at := wall*Vector3(MID,PEAK+.12,.75) if side>0. else wall*Vector3(MID,PEAK+.12,-L-.6)
		pantiles(tiles,start_at,wall.basis*Vector3(0,0,-1.) if side>0. else wall.basis*Vector3(0,0,1.),wall.basis*down,L+1.35,long,8,PackedVector2Array(),Color(.33,.35,.33),.6)
		var mid_of := Vector3(MID,PEAK+.02,0)+down*long*.5
		piece(wall*Vector3(mid_of.x,mid_of.y,-L*.5+.07),Vector3(long,.07,L+1.32),"cfc8b4",wall.basis*Basis(Vector3.BACK,-side*atan(fall)))
		# 박공 끝의 초록 갓기와
		var edge := Vector3(MID,PEAK+.14,.76)
		for k in int(long/.26):
			piece(wall*(edge+down*(k+.5)*.26),Vector3(.275,.13,.22),["4d7f5b","467453","558863"][k%3],wall.basis*Basis(Vector3.BACK,-side*atan(fall)))
		piece(wall*(Vector3(MID,PEAK-.06,.70)+down*long*.5),Vector3(long,.18,.04),"d8d1bd",wall.basis*Basis(Vector3.BACK,-side*atan(fall)))
	b(MID,PEAK+.22,-L*.5+.07,.30,.20,L+1.4,"447050")
	tiled(tiles,"StoneHouseTiles",.75)
	pipe_at([Vector3(3.0,99.35,.10),Vector3(3.0,96.4,.10),Vector3(3.0,93.3,.10)],.036,"8fa594")
	pipe_at([Vector3(6.9,96.9,.05),Vector3(6.9,93.6,.05)],.018,"b9b4a6")
	hang("meter_box",6.75,95.5,.04)
	# 남쪽 옆면. x는 길 쪽 모서리에서 동쪽
	frame(front*Vector3(W,0,0),-front.basis.z)
	panel(0,L,92.6,EAVE,.0,cream,"StoneHouseSouth")
	sash(3.7,98.2,.03,3.3,1.5,"4d3a2e",4,"cfd0c6")
	b(3.7,99.12,.28,3.7,.05,.60,"8a8578")
	b(3.7,97.30,.30,3.5,.06,.60,"9a9486")
	for k in 15:
		b(2.05+k*.236,97.62,.56,.022,.62,.022,"6a675e")
	b(3.7,97.94,.56,3.5,.035,.035,"6a675e")
	sash(1.9,94.9,.03,1.5,1.0,"5a4a3d")
	sash(4.8,94.9,.03,1.5,1.0,"5a4a3d")
	b(3.2,96.15,.24,5.6,.05,.52,"4e7a5b")
	gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(.95,96.75,.12)),"d9d4c4")
	b(.95,96.68,.24,.95,.05,.42,"8c887c")
	pipe_at([Vector3(.12,99.4,.08),Vector3(.12,93.4,.08)],.036,"b9b4a6")
	# 뒤쪽 두 면
	frame(front*Vector3(0,0,-L),front.basis.z)
	panel(0,L,92.6,EAVE,.0,cream,"StoneHouseNorth")
	sash(3.,98.2,.03,1.5,1.0,"5a4a3d")
	frame(front*Vector3(W,0,-L),-front.basis.x)
	panel(0,W,88.,EAVE,.0,cream,"StoneHouseEast")
	gable_face(0,W,EAVE-.02,EAVE,PEAK,.0,cream,"StoneHouseEastGable")
	for x: float in [2.2,5.4]:
		sash(x,98.1,.03,1.6,1.1,"5a4a3d")
		sash(x,95.0,.03,1.6,1.1,"5a4a3d")
	wall = Transform3D.IDENTITY

# --- 골함석 울타리와 헛간 --------------------------------------------------------

func tin_side() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in FENCE.size()-1:
		var a: Vector2 = FENCE[i]
		var c: Vector2 = FENCE[i+1]
		var u := (c-a).normalized()
		var n := Vector2(u.y,-u.x)
		# 길(서쪽)을 보는 앞면
		var out := Vector3(n.x,0,-n.y)
		if out.x>0.:
			out = -out
		var way := Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
		var parts := roundi(a.distance_to(c)/.78)
		for k in parts:
			var p := a.lerp(c,(k+.5)/parts)
			var low := way_level(p)-.10-.06*(k%3)
			tin_sheet(tool,ground_at(p,low)+out*(.003*(k%2)),way,a.distance_to(c)/parts+.05,94.98-low,Color(["8f9190","979894","8a8d8d"][(k+i)%3]))
			if k%2==0:
				piece(ground_at(p,93.6)-out*.07,Vector3(.07,2.7,.07),"w#6b5a49",way)
		for y: float in [93.3,94.6]:
			span(ground_at(a,y)-out*.045,ground_at(c,y)-out*.045,.05,.07,"w#6b5a49")
		# 밑을 받친 돌
		var sill := SurfaceTool.new()
		sill.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rough := FastNoiseLite.new()
		rough.seed = 11
		rough.frequency = .8
		var front := Vector2(out.x,-out.z)
		var count := roundi(a.distance_to(c)/.62)
		for k in count:
			var from := a.lerp(c,(k+.01)/count)+front*(.15+.03*sin(k*3.7))
			var to := a.lerp(c,(k+.97)/count)+front*(.15+.03*sin(k*3.7+.8))
			var level := way_level(from.lerp(to,.5))
			kerb_stone(sill,rough,from,to,-front,level-.10,level+.10+.04*sin(k*2.1),.30)
		stones_up(sill,"StoneSill")
	# 울타리 너머로 윗부분만 보이는 헛간
	frame(Vector3(79.3,0,-236.3),Vector3(.23,0,.973))
	prism([at(.02,-.02),at(5.4,-.02),at(5.4,-3.6),at(.02,-3.6)],90.6,96.9,"2#a9b0ae")
	for k in 7:
		tin_sheet(tool,wall*Vector3(.4+k*.77,92.4,.03),wall.basis*Basis(Vector3.UP,PI),.80,4.5,Color(["7c898d","838f92","758287"][k%3]))
	var side := wall
	frame(side*Vector3(5.4,0,0),-side.basis.z)
	for k in 5:
		tin_sheet(tool,wall*Vector3(.4+k*.75,91.4,.03),wall.basis*Basis(Vector3.UP,PI),.78,5.5,Color("7b888b"))
	wall = side
	piece(wall*Vector3(2.7,97.02,-1.8),Vector3(6.0,.06,4.3),"8f8a80",wall.basis*Basis(Vector3.RIGHT,-.05))
	piece(wall*Vector3(2.7,97.12,.36),Vector3(6.0,.09,.05),"4a3830",wall.basis)
	pipe_at([Vector3(4.2,96.9,-.9),Vector3(4.2,98.3,-.9)],.055,"86746a")
	b(4.2,98.36,-.9,.20,.10,.20,"77675e")
	tin_up(tool,"StoneTin")
	wall = Transform3D.IDENTITY

# 집 뒤로 솟은 흰 아파트
func white_flats() -> void:
	const W := 8.4
	const D := 8.0
	const FLOOR := 2.85
	const BASE := 95.4
	frame(Vector3(88.6,0,-240.6),Vector3(.94,0,-.342))
	var south := wall
	prism([at(0,0),at(W,0),at(W,-D),at(0,-D)],84.0,BASE+FLOOR*4.+.5,"2#c6c6c1")
	for face in 2:
		wall = south if face==0 else Transform3D(Basis(south.basis.z,Vector3.UP,-south.basis.x),south*Vector3(0,0,-D))
		var wide := W if face==0 else D
		for f in 4:
			var y := BASE+f*FLOOR
			for x: float in [wide*.27,wide*.73]:
				sash(x,y+1.45,.03,2.2,1.6,"9aa0a0",2)
			if face==0:
				b(wide*.5,y+.10,.62,wide-.3,.16,1.24,"c2c1bb")
				b(wide*.5,y+.62,1.20,wide-.3,.95,.08,"cfcec8")
				for x: float in [.2,wide*.5,wide-.2]:
					b(x,y+1.45,.62,.10,2.6,1.22,"c9c8c2")
			b(wide*.5,y+.02,.012,wide,.05,.02,"c9c8c0")
	wall = south
	b(W*.5,BASE+FLOOR*4.+.58,-D*.5,W+.2,.16,D+.2,"d4d3cc")
	b(2.4,BASE+FLOOR*4.+1.6,-D*.6,2.4,2.0,2.4,"dcdbd4")
	wall = Transform3D.IDENTITY

# --- 때와 금 ------------------------------------------------------------------

func way_marks(height: Callable) -> void:
	var marks := HareMarks.new(1313)
	marks.name = "StoneMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)+.02
	add_child(marks)
	# 흰 처마와 크림색 벽의 물때
	var way := HOUSE_X
	var west := Vector3(-way.z,0,way.x)
	var from := HOUSE+west*.015
	marks.strip("cap",PackedVector3Array([from+way*2.95+Vector3.UP*99.9,from+way*5.3+Vector3.UP*99.9,from+way*7.75+Vector3.UP*99.5]),west,.9,.8)
	for q: Array in [[3.5,98.6,1.1],[7.2,98.3,1.2],[4.3,97.4,.7],[6.2,97.4,.8]]:
		marks.put("drip",from+way*q[0]+Vector3.UP*q[1],west,Vector2(.42,q[2]),.9)
	marks.put("crack",from+way*7.0+Vector3.UP*97.2,west,Vector2(1.,1.4),.7,.4)
	# 블록담 윗단에서 흘러내린 검은 때
	var t := .055
	while t<.90:
		var next := minf(t+.0545,.905)
		var a: Vector2 = climb_at(t)[1]
		var c: Vector2 = climb_at(next)[1]
		var u := (c-a).normalized()
		var out := Vector3(-u.y,0,-u.x)
		var top := snappedf(lerpf(LOW,HIGH,(t+next)*.5)+1.42,.2)+.01
		marks.strip("cap",PackedVector3Array([ground_at(a,top)+out*.012,ground_at(c,top)+out*.012]),out,.55,.85)
		t = next
	# 길바닥의 땜질과 갈라진 금, 나무 밑의 얼룩
	for q: Array in [[74.2,-232.0,1.9,1.3,.4],[75.4,-235.2,1.4,1.0,1.1],[71.2,-229.9,1.5,1.1,.1],[64.2,-228.3,1.4,.9,.2]]:
		marks.put("stain",Vector3(q[0],92.,q[1]),Vector3.UP,Vector2(q[2],q[3]),.6,q[4],Color("a3a19a"))
	for q: Array in [[60.6,-227.4,1.2,1.],[66.6,-228.2,1.3,1.],[72.3,-229.2,1.5,1.2],[73.2,-234.6,1.2,1.4],[75.2,-231.6,1.2,1.],[58.2,-228.6,1.1,.7]]:
		marks.put("stain",Vector3(q[0],92.,q[1]),Vector3.UP,Vector2(q[2],q[3]),.75,q[0],Color("4a463a"))
	for q: Array in [[73.6,-231.2,1.5,.5],[75.0,-233.6,1.4,1.9],[70.2,-229.4,1.3,2.6],[65.2,-229.0,1.2,.3],[61.4,-227.9,1.2,1.7],[71.0,-239.4,1.2,.2],[70.0,-243.5,1.2,1.4],[70.2,-247.6,1.2,.8]]:
		marks.put("crack",Vector3(q[0],96.,q[1]),Vector3.UP,Vector2(q[2],q[2]),1.,q[3])
	marks.finish()

# --- 풀과 덩굴 -----------------------------------------------------------------

func way_green() -> void:
	# 길과 석축 사이의 흙
	var inner := [Vector2(55.75,232.0),Vector2(62.0,232.55),Vector2(66.0,233.2),Vector2(69.0,233.7),Vector2(70.9,234.0),Vector2(71.75,234.4),Vector2(71.75,235.3)]
	var edge := [WAY_IN[0]+Vector2(0,.1),WAY_IN[1]+Vector2(0,.1),WAY_IN[2]+Vector2(0,.1),WAY_IN[3]+Vector2(-.05,.1),WAY_IN[4]+Vector2(-.1,.1),WAY_IN[5]+Vector2(-.12,0),WAY_IN[7]+Vector2(-.12,0)]
	var lump := FastNoiseLite.new()
	lump.seed = 8
	lump.frequency = .7
	var soil := func(p: Vector2) -> float:
		var far := INF
		for i in edge.size()-1:
			far = minf(far,p.distance_to(Geometry2D.get_closest_point_to_segment(p,edge[i],edge[i+1])))
		return way_level(p)+.04+.17*minf(far,2.4)+.10*lump.get_noise_2d(p.x*2.,p.y*2.)*minf(far*2.,1.)
	sheet(floor_cells(inner,edge,soil,false),floor_skin(Color(1.02,1.02,1.0),"p_soil_weedy",1.5),"StoneSoil")
	# 흙에 박힌 막돌
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 46:
		var t := dice.randf()
		var k := mini(int(t*6.),5)
		var p: Vector2 = (edge[k] as Vector2).lerp(edge[k+1],t*6.-k).lerp((inner[k] as Vector2).lerp(inner[k+1],t*6.-k),dice.randf_range(.04,.75))
		var r := dice.randf_range(.07,.24)
		field_stone(rocks,ground_at(p,soil.call(p)+r*.08),Vector3(r*.95,r*.55,r*.72),["8f8a80","7c786f","a09a8c"][i%3])
	stones_up(rocks,"StoneRocks")
	# 석축 발치의 흙을 덮고 벽 쪽으로 갈수록 두꺼워지는 넓은 잎 덩굴
	for q: Array in [[64.4,1.5,520],[67.2,1.4,560],[69.4,1.1,420],[61.2,.9,190],[58.3,.9,200]]:
		for i in int(q[2]):
			var x: float = q[0]+dice.randfn()*q[1]*.55
			var back := 232.2+(x-56.6)*.1633-.62
			var u := pow(dice.randf(),1.6)
			var p := Vector2(x,back-u*1.75)
			var thick := (1.-u)*(.30+.20*sin(x*2.3))
			sprig(ground_at(p,soil.call(p)+.05+thick*dice.randf()),Vector3(dice.randf_range(-.5,.5),dice.randf_range(.5,1.3),dice.randf_range(.1,.9)),dice.randf()*TAU,dice.randf_range(.45,.80),leafy(FRESH))
	# 마른 잎과 잔돌
	for i in 700:
		var t := dice.randf()*6.
		var k := mini(int(t),5)
		var p: Vector2 = (edge[k] as Vector2).lerp(edge[k+1],t-k).lerp((inner[k] as Vector2).lerp(inner[k+1],t-k),dice.randf_range(.02,.85))
		card(ground_at(p,soil.call(p)+.012),Vector3(dice.randf_range(.02,.045),.002,dice.randf_range(.03,.06)),["6b5236","83684a","57422d","8f7b58"][i%4],Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.4,.4)))
	var south := Vector3(.161,0,.987)
	for q: Array in [[64.8,233.1,1.5,1.2],[68.0,233.7,2.1,1.3],[70.4,234.1,1.7,.7],[59.8,232.4,1.0,.8]]:
		for i in 260:
			var up: float = pow(dice.randf(),1.5)*q[2]
			var x: float = q[0]+dice.randfn()*q[3]*.42*(1.-.5*up/q[2])
			var y: float = way_level(Vector2(x,q[1]))+.35+up
			var out := .62*(1.-clampf((y-88.)/(TOP-88.),0.,1.))+.07
			sprig(Vector3(x,y,-(232.2+(x-56.6)*.1633))+south*out,south+Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.1,.6),dice.randf_range(-.3,.3)),PI+dice.randf_range(-.9,.9),dice.randf_range(.30,.62),leafy(FRESH))
	# 난간 너머 비탈을 덮은 덤불. 앞줄은 낮고 뒤로 갈수록 크다.
	var brink := WAY_OUT.slice(0,7)+[Vector2(79.5,231.8)]
	var runs := [0.]
	for i in brink.size()-1:
		runs.append(runs[-1]+(brink[i] as Vector2).distance_to(brink[i+1]))
	var beyond := func(s_at: float,far: float) -> Vector2:
		var k := 0
		while k<brink.size()-2 and runs[k+1]<s_at:
			k += 1
		var u: Vector2 = ((brink[k+1] as Vector2)-brink[k]).normalized()
		return brink[k]+u*(s_at-runs[k])+Vector2(u.y,-u.x)*far
	# 울타리 쪽으로 갈수록 바깥 흙이 길보다 높다.
	var mound := func(x: float,far: float) -> float: return .84*smoothstep(69.5,75.5,x)*smoothstep(0.,1.1,far)
	var bank := []
	for i in 48:
		for k in 3:
			var corners := []
			for q: Vector2 in [Vector2(i,k),Vector2(i+1,k),Vector2(i+1,k+1),Vector2(i,k+1)]:
				var root_of: Vector2 = beyond.call(runs[-1]*q.x/48.,.12)
				corners.append(ground_at(beyond.call(runs[-1]*q.x/48.,.12+q.y*.55),way_level(root_of)-.03+mound.call(root_of.x,.12+q.y*.55)-.05*q.y*q.y*(1.-smoothstep(69.,73.,root_of.x))+.04*sin(q.x*1.7)*q.y))
			bank.append([corners,corners.map(func(v: Vector3) -> Vector2: return Vector2(v.x,-v.z)),[Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE]])
	sheet(bank,floor_skin(Color(.55,.56,.47),"p_soil_weedy",1.5),"StoneBrink")
	for q: Array in [[.45,.02,.30,64],[.85,.34,.46,50],[1.25,.22,.55,44],[1.6,.08,.75,32],[3.0,-.15,1.1,22],[4.6,-.5,1.4,17]]:
		for i in int(q[3]):
			var s_at: float = runs[-1]*(i+.5+dice.randf_range(-.3,.3))/q[3]
			var p: Vector2 = beyond.call(s_at,q[0]*dice.randf_range(.85,1.15))
			if p.distance_to(Vector2(76.4,227.0))<.8:
				continue
			if q[0]<.5 and p.x<70.5:
				continue
			var big: float = q[2]*dice.randf_range(.75,1.25)
			shrub(ground_at(p,way_level(beyond.call(s_at,0.))+q[1]+mound.call(p.x,q[0]*.8)),Vector3(big*1.05,big*.72,big*.85),2200,[["44682f","567f3a","385a29","6b9546"],["4f7434","628a3e","3f632c","7a9c4a"],["3c6034","4c7440","31522c","5d8550"]][i%3],1.05)
	# 블록 기둥 위로 넘어온 덩굴과 윗마당 뒤의 나무
	for i in 420:
		var p := Vector3(76.35+clampf(dice.randfn(),-1.5,1.5)*.32,95.10+minf(absf(dice.randfn()),1.4)*.17,-236.95+clampf(dice.randfn(),-1.5,1.5)*.40)
		sprig(p,Vector3(dice.randf_range(-1.,.4),dice.randf_range(.1,1.2),dice.randf_range(-.3,.9)),PI+dice.randf_range(-1.1,1.1),dice.randf_range(.35,.65),leafy(FRESH))
	for q: Array in [[Vector3(67.9,96.9,-249.2),Vector3(.8,.9,.55)],[Vector3(66.6,97.4,-249.5),Vector3(1.2,1.3,.8)],[Vector3(65.0,97.0,-249.4),Vector3(1.3,1.4,.8)],[Vector3(63.2,96.2,-249.2),Vector3(1.4,1.4,.8)],[Vector3(61.3,95.2,-249.),Vector3(1.4,1.4,.8)]]:
		shrub(q[0],q[1],2800,["4a7332","5b8a3c","3b5e2b"],1.0)
	# 석축 남쪽 면에 붙은 마른 담쟁이. 밑동에서 갈라져 오르며 끝으로 갈수록 성기다.
	for q: Array in [[61.4,90.6,1.7,5],[59.9,90.4,1.3,4],[57.5,89.6,1.9,6]]:
		creeper(on_face,Vector3(.161,0,.987),Vector2(q[0],q[1]),q[2],int(q[3]),.16,["7d3a2a","95502f","6a2f26","8a6a35","5f6d33"])
	# 돌 틈과 턱 밑의 잡초
	for i in 60:
		var t := dice.randf()
		var row := climb_at(t)
		var u: float = [.02,.93,RAMP][i%3]+dice.randf_range(-.012,.012)
		var p: Vector2 = (row[0] as Vector2).lerp(row[1],u)
		tuft(ground_at(p,lerpf(LOW,HIGH,t)+(.05 if i%3==1 else .0)))
	for i in 46:
		var k := dice.randi()%5
		var line: Array = WAY_IN if i%2 else WAY_OUT
		var p: Vector2 = (line[k] as Vector2).lerp(line[k+1],dice.randf())
		tuft(ground_at(p,way_level(p)))

## 벽을 타고 부챗살로 오르는 담쟁이. face는 벽면 위의 (가로, 높이)를 자리로 바꾼다. fan이 크면 넓게 벌어진다.
func creeper(face: Callable,out: Vector3,root_of: Vector2,tall: float,stems: int,fan: float,tints: Array,lean := 0.,big := .28) -> void:
	for m in stems:
		var way: float = lean+(m-(stems-1)*.5)*fan+dice.randf_range(-.06,.06)
		var p := root_of+Vector2(dice.randf_range(-.15,.15)*(1.+stems*.1),0)
		var high := tall*dice.randf_range(.55,1.)
		var knots := maxi(8,roundi(high/.14))
		var last: Vector3 = face.call(p)
		for k in range(1,knots+1):
			p += Vector2(way+dice.randf_range(-.35,.35),1.)*high/knots
			var here: Vector3 = face.call(p)
			gear.pipe([last,here],.0055*(1.2-.9*k/knots),"5b4636",false,5)
			last = here
			for e in (5 if k<knots*.7 else 3):
				var leaf_at: Vector3 = face.call(p+Vector2(dice.randf_range(-.12,.12),dice.randf_range(-.07,.07)))
				sprig(leaf_at+out*.015,out+Vector3.UP*dice.randf_range(-.2,.5),dice.randf()*TAU,big*dice.randf_range(.7,1.3),leafy(tints))

## 큰 석축 남쪽 면의 자리. x는 동쪽, y는 높이이고 면은 위로 갈수록 뒤로 기운다.
func on_face(p: Vector2) -> Vector3:
	return Vector3(p.x,p.y,-(232.2+(p.x-56.6)*.1633))+Vector3(.161,0,.987)*(.62*(1.-clampf((p.y-88.)/9.3,0.,1.))+.055)

func tuft(at_of: Vector3) -> void:
	var high := dice.randf_range(.06,.19)
	for m in 9:
		var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.1,.85))
		card(at_of+turn.y*high*.45,Vector3(.009,high,.003),FRESH[m%4],turn)

# 새로 댄 회색 골함석. 못은 작고 녹은 아랫단과 겹친 자리에만 옅게 비친다.
func tin_shader() -> Shader:
	if not clean_tin:
		clean_tin = Shader.new()
		clean_tin.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float own;
void vertex() { own = UV2.x; }
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 q = UV;
	vec2 w = q+vec2(own*7.3,own*3.1);
	float near = 1.-smoothstep(.012,.04,fwidth(q.x));
	float fine = texture(grain,w*2.7).r-.37;
	float wash = texture(grain,w*vec2(1.7,.17)).r-.37;
	float broad = texture(grain,w*vec2(.45,.21)).r-.37;
	vec2 gap = vec2(.624,.90);
	vec2 cell = floor(q/gap);
	vec2 c = (q/gap-cell)*gap-vec2(.312,.70);
	float dice = hash(cell+floor(own*97.));
	float nail = 1.-smoothstep(.005,.010,length(c));
	float run = step(c.y,0.)*(1.-smoothstep(.002,.008,abs(c.x)))*(1.-smoothstep(.02,.05+.16*dice*dice,-c.y))*step(.55,dice);
	float stain = clamp(nail*.8+run*.35,0.,1.);
	stain = max(stain,(1.-smoothstep(.01,.12,q.y+wash*.35+broad*.3))*.55);
	stain = max(stain,(1.-smoothstep(.0,.012,q.x))*(.18+.8*max(wash,0.)));
	vec3 paint = COLOR.rgb*COLOR.rgb*(.98+.42*fine+.75*wash+.45*broad);
	paint = mix(paint,paint*vec3(.72,.70,.64),smoothstep(.9,.0,q.y+wash*2.)*.5);
	vec3 iron = mix(vec3(.050,.036,.028),vec3(.17,.090,.050),hash(cell+own*31.));
	float valley = .5+.5*cos(q.x/.052*6.28318);
	ALBEDO = mix(paint,iron,stain)*mix(1.,.70+.30*valley,near);
	ROUGHNESS = mix(.50,.90,stain);
	METALLIC = .15*(1.-stain);
}"""
	return clean_tin
