extends "res://world/districts/east/GateStone.gd"
## 학교 앞 갈림길에서 전망 계단 갈림까지 곧게 오르는 돌계단. N098·N067 사진에서 읽었다.
## 넓은 판석을 잇고 흰 모르타르로 메운 오래된 계단이다. 단 자리와 높이는 tools/world/roof_lane.py의 BEND·LEVELS에서 온다.
const ROAD := 27.67
const TOP_STEP := 33.55
const BLACK_IRON := "15191b"
## 계단을 오르내리는 사람이 짚는 곳은 칠이 벗겨져 조금 밝다.
const HAND_IRON := "2a2f31"
var road_wave: FastNoiseLite
## 바위 겉에 번진 이끼 얼룩 [가운데, 반지름, 색]. crag 가 점 색에 섞는다.
var blots := []
const LAWN := ["557a35","678c40","789a4a","8c9c54","5c7a3b"]
static var road_code: Shader
## 큰 계단의 단마다 앞턱에서 안쪽 끝까지 비스듬히 높아지는 정도. 넓은 참만 기운다(roof_lane.py RISE).
var rests := []

func build_stair(record: Dictionary,village: Node3D,height: Callable,curb := PackedVector3Array()) -> void:
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	# 아래 좌표는 모두 옮기기 전 것이다(SchoolTurn.gd). 다 지은 뒤 마지막에 옮긴다.
	level_of = func(flat: Vector2) -> float:
		var now := HareSchoolTurn.moved(Vector3(flat.x,0,flat.y))
		return height.call(Vector2(now.x,now.z))
	dice.seed = 98
	wall = Transform3D.IDENTITY
	gear = HareStreetProps.new()
	gear.name = "SchoolStairGear"
	add_child(gear)
	rests = record.rise
	treads(record.lips.slice(0,rests.size()))
	side_lane(record.lips.slice(rests.size()))
	school_ground(village)
	white_corner()
	tin_screen()
	wild_bank()
	for i: int in [0,1,4]:
		iron_rail(record.rails[i],i!=0)
	garden_corner()
	stair_pole()
	road_curb(curb)
	bike_pad()
	finish_tubes(tubes,14)
	finish_sprigs("SchoolStairLeaves")
	gear.finish()
	close("SchoolStair_")
	HareSchoolTurn.apply(self,["SchoolTin","SchoolTinFoot"])

# 돌과 줄눈과 닳은 시멘트와 바위에 함께 쓰는 거친 겉. 빛깔은 점 색이 정하고 그림에서는 알갱이와 요철만 가져온다.
# 두 끝을 [오르는 사람의 오른쪽, 왼쪽]으로 맞춘다. 굽기 때 .035 안쪽으로 들인 만큼 되돌린다.
func ends_of(lips: Array,widen := .03) -> Array:
	return lips.map(func(lip: Array) -> Array:
		var a := Vector2(lip[0],lip[1])
		var c := Vector2(lip[3],lip[4])
		var side := (c-a).normalized()*widen
		var out := Vector2(lip[6],lip[7])*.028
		a -= out
		c -= out
		return [c+side,a-side] if (c-a).dot(Vector2(lip[7],-lip[6]))>0. else [a-side,c+side])

# 긴 화강암을 이어 놓은 계단. 돌마다 앞턱과 높이가 조금씩 다르고, 돌 사이와 디딤판 안쪽은 모르타르로 메웠다.
# lime은 메운 자국이 드러나는 정도(0이면 어두운 흙), hue는 돌 빛깔들이다.
func stone_flight(lips: Array,levels: Array,start: int,lime: float,hue: Array,title: String,seed_index: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_index
	var wave := FastNoiseLite.new()
	wave.seed = seed_index
	wave.frequency = 1.
	var ends := ends_of(lips)
	var stones := SurfaceTool.new()
	stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	var filler := SurfaceTool.new()
	filler.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(start,lips.size()):
		var high: float = levels[i]
		var low: float = levels[i+1]+(float(rests[i+1]) if i+1<rests.size() else 0.)
		if high-low>.45 or high-low<.03:
			continue
		slabs(stones,filler,ends[i],ends[i-1],low,high,lime,hue,luck,wave,float(rests[i]) if i<rests.size() else 0.)
	for pair: Array in [[stones,"Stones",grit_skin(1.1,.7,.10,1.1,"step_granite",.85)],[filler,"Lime",grit_skin(.55,.95,0.,.8)]]:
		var tool: SurfaceTool = pair[0]
		tool.index()
		tool.generate_normals()
		tool.generate_tangents()
		var node := MeshInstance3D.new()
		node.name = title+pair[1]
		node.mesh = tool.commit()
		node.material_override = pair[2]
		add_child(node)

# front, back은 [오른쪽 끝, 왼쪽 끝]
func slabs(stones: SurfaceTool,filler: SurfaceTool,front: Array,back: Array,low: float,high: float,lime: float,hue: Array,luck: RandomNumberGenerator,wave: FastNoiseLite,rise := 0.) -> void:
	var wide := (front[0] as Vector2).distance_to(front[1])
	var ahead: Vector2 = ((back[0] as Vector2)+back[1]-front[0]-front[1])*.5
	var deep := ahead.length()
	ahead /= deep
	# t는 옆으로 잰 거리, d는 앞턱에서 안쪽으로 잰 거리다.
	var at_spot := func(t: float,d: float,y: float) -> Vector3:
		var p := (front[0] as Vector2).lerp(front[1],t/wide)
		if d>0.:
			p = p.lerp((back[0] as Vector2).lerp(back[1],t/wide),d/deep)
		else:
			p += ahead*d
		return Vector3(p.x,y+rise*clampf(d/deep,0.,1.),-p.y)
	var shift := Vector2(luck.randf(),luck.randf())*5.
	# 바탕 모르타르
	var paste := Color(.95,.95,.93).lerp(Color(.33,.32,.28),1.-lime)
	var cols := maxi(4,roundi(wide/.14))
	var rows := [[.002,low-.02],[.004,high-.018],[.022,high+.010]]
	for k in range(1,maxi(2,ceili(deep/.14))+1):
		rows.append([deep*k/maxi(2,ceili(deep/.14)),high+.013])
	for k in cols:
		for j in rows.size()-1:
			var quad_of := []
			for q: Vector2i in [Vector2i(k,j),Vector2i(k+1,j),Vector2i(k+1,j+1),Vector2i(k,j+1)]:
				var t := wide*q.x/cols
				var row: Array = rows[q.y]
				var v: Vector3 = at_spot.call(t,row[0],row[1]+.005*wave.get_noise_2d(t*5.+shift.x*9.,row[0]*5.))
				var dark := clampf(.80+.42*wave.get_noise_2d(v.x*2.1+7.,v.z*2.1)+.25*wave.get_noise_2d(v.x*11.,v.z*11.),.35,1.1)
				if q.y<2:
					dark *= .9
				quad_of.append([v,paste*dark,Vector2(t,row[0]-row[1])+shift])
			for q: int in [0,2,1,0,3,2]:
				filler.set_color(quad_of[q][1])
				filler.set_uv(quad_of[q][2])
				filler.add_vertex(quad_of[q][0])
	# 앞줄은 긴 돌, 참처럼 깊으면 뒤에 넓은 판석을 한두 줄 더 놓는다.
	var courses := [[0.,deep]]
	if deep>.62:
		var parts := maxi(2,roundi(deep/.62))
		courses = [[0.,.34]]
		# 널담 앞 참들은 앞턱만 돌이고 안쪽은 골재가 드러난 시멘트다(N067 315도).
		for k in (0 if low>34. else parts-1):
			courses.append([.34+(deep-.34)*k/(parts-1),.34+(deep-.34)*(k+1)/(parts-1)])
	# 넓은 참은 앞턱 돌 뒤로 큰 판 두어 장만 깔렸다(N098 180도).
	if rise>.2:
		courses = [[0.,.34],[.34,deep]]
	for c in courses.size():
		var t := 0.
		while t<wide-.02:
			var long := luck.randf_range(.55,1.15) if rise<.2 or c==0 else luck.randf_range(.72,.98)
			if wide-t-long<.38:
				long = wide-t
			var gap := luck.randf_range(.010,.022)+.034*lime*luck.randf()
			var rear := luck.randf_range(.012,.030)+.12*lime*pow(luck.randf(),1.3)
			var box := Rect2(t+(gap if t>0. else 0.),courses[c][0]+(gap if c>0 else 0.),0,0)
			box.end = Vector2(t+long-(gap if t+long<wide-.02 else 0.),courses[c][1]-rear)
			slab(stones,at_spot,box,c==0,low,high,Color(hue[luck.randi()%hue.size()])*luck.randf_range(.86,1.10),luck,wave,wide)
			t += long

func slab(tool: SurfaceTool,at_spot: Callable,box: Rect2,face: bool,low: float,high: float,tone: Color,luck: RandomNumberGenerator,wave: FastNoiseLite,wide: float) -> void:
	var jut := luck.randf_range(-.014,.012) if face else 0.
	var lift := .017+luck.randf_range(-.003,.005)
	var shift := Vector2(luck.randf(),luck.randf())*7.
	var seed_at := luck.randf()*90.
	var cols := maxi(3,roundi(box.size.x/.075))
	# [안쪽 거리, 높이, 때]. 앞턱은 손가락 한 마디만큼만 둥글다.
	var d0 := box.position.y
	var d1 := box.end.y
	var rows := []
	if face:
		rows = [[-.004,low+.004,.32],[-.008,lerpf(low,high,.5),.24],[-.006,high+lift-.015,.20],[.001,high+lift-.004,-.02],[.018,high+lift,-.05]]
		d0 = .018
	else:
		rows = [[d0-.004,high-.004,.3],[d0+.004,high+lift-.004,.12],[d0+.016,high+lift,.05]]
	var n := maxi(2,roundi((d1-d0)/.085))
	for k in range(1,n+1):
		rows.append([lerpf(d0,d1-.012,float(k)/n),high+lift,.05+.30*pow(float(k)/n,3.)])
	rows.append([d1,high-.004,.5])
	var last := rows.size()-1
	var grid := []
	for k in cols+3:
		# 양 끝 한 줄씩은 줄눈으로 내려가는 모서리다.
		var t := box.position.x+box.size.x*clampf(float(k-1)/cols,0.,1.)
		if k==1:
			t += .010
		elif k==cols+1:
			t -= .010
		var side := k==0 or k==cols+2
		var line := []
		for j in rows.size():
			var row: Array = rows[j]
			var d: float = row[0]
			var y: float = row[1]
			var rough := wave.get_noise_2d(t*4.+seed_at,d*4.+y*3.)
			var fine := wave.get_noise_2d(t*17.+seed_at,d*17.+y*13.)
			var chip := .016*smoothstep(.30,.60,wave.get_noise_2d(t*7.+seed_at*3.,y*2.))
			if d<.03 and face:
				d += jut*(1.-maxf(0.,d)/.03)+.005*rough+.002*fine+(chip if j>=2 else 0.)
				if j in [2,3,4]:
					y -= chip*.5
			elif j==last:
				d += .014*rough
			y += .003*rough+.0012*fine
			if side:
				y = minf(y,high-.004)
				if d<.03 and face:
					d += .010
			var v: Vector3 = at_spot.call(clampf(t,0.,wide),d,y)
			# 가장자리와 챌면은 물때가 짙고 밟는 데는 희다.
			var soot := clampf(float(row[2])+.55*wave.get_noise_2d(v.x*1.7+40.,v.z*1.7+y)+.35*wave.get_noise_2d(v.x*6.,v.z*6.+y*6.),0.,.72)
			var edge := maxf(0.,1.-minf(t,wide-t)/.20)
			soot = clampf(soot+.30*edge,0.,.78)
			var hue := tone.lerp(Color(.24,.235,.20),soot)
			var green := clampf((soot-.42)*1.3*(.5+wave.get_noise_2d(v.x*2.+9.,v.z*2.)),0.,.45)
			line.append([v,hue.lerp(Color(.30,.34,.18),green),Vector2(t,d-y)+shift])
		grid.append(line)
	for k in grid.size()-1:
		for j in last:
			tool.set_smooth_group(0 if face and j<2 else 1)
			for q: Vector2i in [Vector2i(k,j),Vector2i(k+1,j+1),Vector2i(k+1,j),Vector2i(k,j),Vector2i(k,j+1),Vector2i(k+1,j+1)]:
				var row: Array = grid[q.x][q.y]
				tool.set_color(row[1])
				tool.set_uv(row[2])
				tool.add_vertex(row[0])

func levels_of(lips: Array,last: float) -> Array:
	var some := lips.map(func(lip: Array) -> float: return lip[2])
	some.append(last)
	return some

func treads(lips: Array) -> void:
	const GRANITE := ["7f827f","737673","8a8c87","696c6b","827f77"]
	var main := lips
	# 윗참의 세 칸을 첫 단 위에 잇는다. 제본소 모서리에서 널담까지 비스듬히 열린다.
	var bay := [[Vector2(167.52,192.41),Vector2(167.52,190.32)],[Vector2(168.92,192.41),Vector2(168.36,190.28)]]
	stone_flight(main,levels_of(main,ROAD),1,.95,GRANITE,"SchoolStair",9801)
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first: Array = ends_of(main)[0]
	var lime := SurfaceTool.new()
	lime.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luck := RandomNumberGenerator.new()
	luck.seed = 9803
	var wave := FastNoiseLite.new()
	wave.seed = 9803
	wave.frequency = 1.
	slabs(top,lime,first,bay[1],lips[1][2],TOP_STEP,.6,GRANITE,luck,wave)
	slabs(top,lime,bay[1],bay[0],TOP_STEP-.02,TOP_STEP,.6,GRANITE,luck,wave)
	for pair: Array in [[top,"Stones",grit_skin(1.1,.7,.10,1.1,"step_granite",.85)],[lime,"Lime",grit_skin(.55,.95,0.,.8)]]:
		pair[0].generate_normals()
		pair[0].generate_tangents()
		var node := MeshInstance3D.new()
		node.name = "SchoolTop"+pair[1]
		node.mesh = pair[0].commit()
		node.material_override = pair[2]
		add_child(node)
	# 디딤판 안쪽 구석의 잔풀
	var ends := ends_of(main)
	for i in range(1,main.size()):
		for side: int in [0,1]:
			var corner: Vector2 = (ends[i-1][side] as Vector2).lerp(ends[i-1][1-side],luck.randf_range(.02,.05))+(ends[i][0]-ends[i-1][0])*.12
			for k in luck.randi_range(0,4):
				sprig(Vector3(corner.x+luck.randf_range(-.06,.06),lips[i][2]+.03+rests[i],-corner.y+luck.randf_range(-.04,.04)),Vector3(luck.randf_range(-.5,.5),luck.randf_range(.5,1.),luck.randf_range(-.5,.5)),luck.randf_range(-.8,.8),luck.randf_range(.16,.36),LAWN[k%5])

# 흰 집과 비탈 사이로 오르는 낮은 샛길 계단. 얇게 바른 디딤판이 어두운 챌면 앞으로 조금 나와 있다(N098 135도).
func side_lane(lips: Array) -> void:
	var ends := ends_of(lips,.05)
	var wave := FastNoiseLite.new()
	wave.seed = 9828
	wave.frequency = 1.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,lips.size()):
		lane_tread(tool,wave,ends[i],ends[i-1],lips[i+1][2] if i<lips.size()-1 else 27.62,lips[i][2],i)
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "SchoolLaneSteps"
	node.mesh = tool.commit()
	node.material_override = worn_skin(Color(.86,.865,.86))
	add_child(node)

func lane_tread(tool: SurfaceTool,wave: FastNoiseLite,front: Array,back: Array,low: float,high: float,turn: int) -> void:
	var wide := (front[0] as Vector2).distance_to(front[1])
	var ahead: Vector2 = ((back[0] as Vector2)+back[1]-front[0]-front[1])*.5
	var deep := ahead.length()
	ahead /= deep
	var top := high+.024
	var cols := maxi(8,roundi(wide/.05))
	var grid := []
	for k in cols+1:
		var t := float(k)/cols
		var a := (front[0] as Vector2).lerp(front[1],t)
		var c := (back[0] as Vector2).lerp(back[1],t)
		# 앞턱은 완만하게 휘고 드문드문 이가 빠졌다.
		var sway := .030*wave.get_noise_2d(t*wide*1.1+turn*7.,turn*3.)+.006*wave.get_noise_2d(t*wide*9.,turn*5.)
		var chip := .030*smoothstep(.30,.55,wave.get_noise_2d(t*wide*4.+turn*11.,40.))
		var thick := .046+.012*wave.get_noise_2d(t*wide*3.,turn*9.+20.)
		var sag := .007*(1.-pow(absf(t*2.-1.),2.5))
		var side := maxf(0.,1.-minf(t,1.-t)*wide/.16)
		var row := []
		for q: Array in [[-.016,low-.01,.50],[-.014,top-thick-.012,.56],[-.044+chip*.5,top-thick,.42],[-.050+chip,top-.010-chip*.3,.22],[-.040+chip,top-.001-chip*.2,-.02],[.01+chip,top-sag,.0],[deep*.55,top-sag+.002,.06],[deep-.03,top,.26],[deep+.036,top+.002,.66]]:
			var p := a+ahead*(float(q[0])+minf(sway,.0)*(1. if q[0]>-.02 and q[1]>top-.03 or q[0]<-.02 else .15)) if q[0]<.12 else a.lerp(c,float(q[0])/deep)
			var y: float = q[1]+(.003*wave.get_noise_2d(p.x*6.,p.y*6.) if q[1]>top-.03 else 0.)
			var blot := smoothstep(.0,.4,wave.get_noise_2d(p.x*1.6+5.,p.y*1.6))
			var dark := clampf(float(q[2])+.24*blot+.16*wave.get_noise_2d(p.x*7.,p.y*7.+y*4.)+.40*side,0.,.86)
			var moss := clampf((dark-.42)*1.3*(.5+wave.get_noise_2d(p.x*2.+30.,p.y*2.)),0.,.5)
			row.append([Vector3(p.x,y,-p.y),Color(1.-dark,1.-dark*.99,1.-dark*.96).lerp(Color(.32,.38,.19),moss),Vector2(t*wide+turn*1.3,float(q[0])-(q[1]-high))])
		grid.append(row)
	for k in cols:
		for j in 8:
			tool.set_smooth_group(0 if j<1 else 1 if j<2 else 2 if j<4 else 3)
			for q: Array in [grid[k][j],grid[k+1][j],grid[k+1][j+1],grid[k][j],grid[k+1][j+1],grid[k][j+1]]:
				tool.set_color(q[1])
				tool.set_uv(q[2])
				tool.add_vertex(q[0])

# 점 색이 없는 시멘트 면
func tinted(tint: Color,grit_streak: float) -> ShaderMaterial:
	var mat := grit_skin(1.0,.8,grit_streak,1.2,"aggregate",.9)
	mat.set_shader_parameter("tint",tint)
	return mat

# WornSteps의 점 색은 1에 가까워 밝기를 따로 누른다.
func worn_skin(tint: Color) -> ShaderMaterial:
	var mat := grit_skin(1.5,.75,.10,.85,"worn_cement",.75)
	mat.set_shader_parameter("tint",tint)
	return mat

# 검게 칠한 쇠 난간. 기둥 머리는 둥글고 아래쪽 가로대가 촘촘하다.
func iron_rail(points: Array,double: bool) -> void:
	var line := []
	for row: Array in points:
		line.append(Vector3(row[0],row[2]+.02,-row[1]))
	var heights := [.86,.60,.34] if double else [.84,.46]
	# 단마다 꺾이지 않게 기둥 자리만 잇는다.
	var posts := []
	var count := maxi(1,roundi((line.size()-1)/4.))
	for k in count+1:
		posts.append(line[roundi(float(k)*(line.size()-1)/count)])
	for p: Vector3 in posts:
		tube(tubes,p+Vector3.UP*.40,.030,1.02,BLACK_IRON)
		disc_cap(p+Vector3.UP*.92)
		tube(tubes,p+Vector3.UP*.03,.052,.05,"3a3b38")
	for i in posts.size()-1:
		for h: float in heights:
			gear.pipe([posts[i]+Vector3.UP*h,posts[i+1]+Vector3.UP*h],.021 if h>.8 else .016,HAND_IRON if h>.8 else BLACK_IRON,false)

func disc_cap(at_top: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = .040
	shape.height = .080
	shape.radial_segments = 14
	shape.rings = 7
	ball.mesh = shape
	ball.material_override = part_material(BLACK_IRON)
	ball.position = at_top
	add_child(ball)

# 계단 오른쪽 발치의 쇠 전봇대. 밑은 녹이 났고 흰 안내판은 지명 없이 비운다(N098 180·225도).
func stair_pole() -> void:
	var foot := Vector3(174.98,27.6,-187.72)
	tube(tubes,foot+Vector3.UP*1.10,.066,2.2,"6d3f2c")
	tube(tubes,foot+Vector3.UP*4.6,.060,4.9,"a9b0b4")
	for h: float in [.86,1.32,2.2]:
		tube(tubes,foot+Vector3.UP*h,.075,.035,"8b9194")
	var turn := Basis(Vector3.UP,.90)
	piece(foot+Vector3.UP*3.0+turn.z*.09,Vector3(.52,.68,.024),"m#e9ebe9",turn)
	for h: float in [2.76,3.24]:
		piece(foot+Vector3.UP*h+turn.z*.05,Vector3(.10,.03,.10),"8b9194",turn)
	piece(foot+Vector3.UP*1.05+turn.z*.08,Vector3(.15,.24,.07),"c08a2a",turn)
	# 길 쪽으로 뻗은 등
	# 기둥과 멀어 따로 옮겨지면 떨어지므로 기둥이 옮겨질 자리에서 거꾸로 잡는다.
	var beside := func(off: Vector3) -> Vector3: return HareSchoolTurn.before(HareSchoolTurn.moved(foot)+HareSchoolTurn.turn_at(foot)*off)
	span(foot+Vector3.UP*5.9,beside.call(Vector3(-.10,6.15,.55)),.04,.04,"a9b0b4")
	piece(beside.call(Vector3(-.12,6.17,.86)),Vector3(.17,.09,.62),"m#cfd3d3",Basis(Vector3.UP,.18))

# 오른쪽 격자문 집 앞의 세모난 화단. 계단 옆면은 막돌이고 위에 둥근 관목이 덮는다.
func garden_corner() -> void:
	var rim := [Vector2(172.76,189.80),Vector2(173.30,189.15),Vector2(173.72,188.72),Vector2(174.12,188.36),Vector2(174.42,188.25),Vector2(174.78,188.22)]
	var tops := [30.58,30.36,30.06,29.86,29.70,29.62]
	var face := CarvedWall.new(rim,rim.map(func(_p: Vector2) -> float: return 27.4),tops,-1.,.05,9817,.3)
	face.tones = ["a9a698","b7b2a0","9b998e","aeaa9b","c0b9a4"]
	face.roundness = .8
	face.mortar = .6
	face.fill(.34,[4],.010,.040)
	face.backing()
	face_up(face,"SchoolGardenStones")
	stone_skin("SchoolGardenStones")
	var soil := []
	for i in rim.size()-1:
		var a: Vector2 = rim[i]
		var c: Vector2 = rim[i+1]
		var q := [Vector3(a.x,tops[i]-.03,-a.y),Vector3(c.x,tops[i+1]-.03,-c.y),Vector3(c.x,tops[i+1]+.02,-189.86),Vector3(a.x,tops[i]+.02,-189.86)]
		soil.append([q,q.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z))])
	sheet(soil,gen("p_soil_weedy",1.3,true),"SchoolGardenSoil")
	# 전봇대 뒤 둥글게 다듬은 관목
	for clump: Array in [[Vector3(174.15,30.05,-188.92),Vector3(.62,.62,.50),420],[Vector3(173.45,30.45,-189.42),Vector3(.50,.46,.34),240],[Vector3(174.55,29.85,-189.4),Vector3(.30,.40,.36),110]]:
		round_bush(clump[0],clump[1],clump[2])

func round_bush(center: Vector3,size: Vector3,count: int) -> void:
	for i in 7:
		var a := i*2.4
		span(center-Vector3(0,size.y*.95,0),center+Vector3(cos(a)*size.x*.5,size.y*.2,sin(a)*size.z*.5),.018,.018,"4b3c2c")
	leaf_mass(center,size,count*2,["355c27","4b7a30","2b4c20","6a9440"],.45,.8)

# --- 길바닥 -----------------------------------------------------------------

# 학교 앞길의 아스팔트 위에 오래된 시멘트를 덮는다. 구운 길의 삼각형을 그대로 쓰므로 길 폭과 비탈은 바뀌지 않는다.
# 사진처럼 집 쪽으로 밝은 띠가 따라가고, 군데군데 둥글게 덧바른 자국과 검은 얼룩이 있다.
func school_ground(village: Node3D) -> void:
	var node := floor_cover(village,AABB(Vector3(173,26.6,-214),Vector3(13,1.4,54)),"SchoolGround",
		# 계단 맨 아래 단도 길바닥 재질이라 겉이 돌 위를 덮는다.
		func(p: Vector3) -> bool: return (p.y<27.8 or p.x>176. or absf(p.z+186.)>2.) and not (p.y>27.74 and p.x<175.3 and -p.z<183.4),.7,true)
	node.material_override = cement_road(true,Color(.80,.80,.80))
	worn_ground(node)

# 자전거를 대는 턱과 가로등 받침. 상자 겉을 닳은 시멘트로 덮는다.
func bike_pad() -> void:
	var skin := grit_skin(1.2,1.0,.35,1.1,"aggregate",.95)
	for q: Array in [[AABB(Vector3(177.055,27.25,-186.49),Vector3(1.77,.545,3.42)),.030],[AABB(Vector3(177.53,27.70,-186.32),Vector3(.48,.245,.48)),.024]]:
		var box: AABB = q[0]
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		# 윗면과 길 쪽, 양 끝 옆면을 한 장으로 접는다. 모서리는 둥글게 닳았다.
		var nx := maxi(4,ceili(box.size.x/.07))
		var nz := maxi(4,ceili(box.size.z/.07))
		var spot := func(i: int,j: int) -> Array:
			var x := clampf(float(i-1)/(nx-2),0.,1.)*box.size.x
			var z := clampf(float(j-1)/(nz-2),0.,1.)*box.size.z
			var rim := minf(minf(x,box.size.x-x),minf(z,box.size.z-z))
			var side := i==0 or j==0 or i==nx or j==nz
			var p := box.position+Vector3(x,box.size.y,z)
			var h: float = .006*road_wave.get_noise_2d(p.x*22.,p.z*22.)+.004-q[1]*(1.-smoothstep(0.,.05,rim))*(.7+.8*road_wave.get_noise_2d(p.x*31.,p.z*31.))
			var tone := .44*(1.+.30*road_wave.get_noise_2d(p.x*14.,p.z*14.)+.22*road_wave.get_noise_2d(p.x*60.+9.,p.z*60.))
			if side:
				p.y = box.position.y
				tone *= .55
			else:
				p.y += h
			return [p,Color(tone,tone*.99,tone*.95)]
		for i in nx:
			for j in nz:
				for c: Array in [[i,j],[i+1,j],[i,j+1],[i,j+1],[i+1,j],[i+1,j+1]]:
					var v: Array = spot.call(c[0],c[1])
					tool.set_color(v[1])
					tool.set_uv(Vector2(v[0].x,v[0].z))
					tool.add_vertex(v[0])
		tool.generate_normals()
		tool.index()
		tool.generate_tangents()
		var node := MeshInstance3D.new()
		node.name = "SchoolPad"
		node.mesh = tool.commit()
		node.material_override = skin
		add_child(node)

# 난간 밑의 낮은 시멘트 턱. 모서리가 군데군데 떨어지고 밑에는 검은 물때와 이끼가 앉았다.
func road_curb(path: PackedVector3Array) -> void:
	if path.size()<2:
		return
	var wave := FastNoiseLite.new()
	wave.seed = 412
	wave.frequency = 1.
	const RIM := [[-.112,-.42],[-.116,-.10],[-.112,.09],[-.098,.150],[-.070,.170],[.0,.176],[.070,.170],[.098,.150],[.112,.09],[.116,-.42]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.
	for k in path.size()-1:
		var a := path[k]
		var b := path[k+1]
		var way := (b-a).slide(Vector3.UP).normalized()
		a -= way*.10
		b += way*.10
		var out := way.cross(Vector3.UP)
		var count := maxi(1,ceili(a.distance_to(b)/.07))
		var rows := []
		for i in count+1:
			var s := run+a.distance_to(b)*i/count
			var row := []
			for j in RIM.size():
				var q: Array = RIM[j]
				var sway := .010*wave.get_noise_2d(s*2.7,j*2.)
				var drop := 0.
				if j in [2,3,4,6,7,8]:
					drop = .050*smoothstep(.22,.42,wave.get_noise_2d(s*2.1,40. if j<5 else 80.))*(1. if j in [3,7] else .5)
				var v: Vector3 = a.lerp(b,float(i)/count)+out*(q[0]-signf(q[0])*(drop*.8-sway))+Vector3.UP*(q[1]-drop+.006*wave.get_noise_2d(s*1.4,9.))
				var low := smoothstep(.10,-.12,q[1]+.10*wave.get_noise_2d(s*3.,21.))
				var tone := (.40+.10*wave.get_noise_2d(s*1.7,j*.5)+.08*wave.get_noise_2d(s*8.,j*3.))*(1.-.45*low)*(1.+4.*drop)
				row.append([v,Color(tone,tone*(.99+.03*low),tone*(.95-.10*low))])
			rows.append(row)
		for i in count:
			for j in RIM.size()-1:
				for q: Array in [rows[i][j],rows[i+1][j],rows[i][j+1],rows[i][j+1],rows[i+1][j],rows[i+1][j+1]]:
					tool.set_color(q[1])
					tool.set_uv(Vector2(q[0].z,q[0].y+q[0].x))
					tool.add_vertex(q[0])
		run += a.distance_to(b)
	tool.generate_normals()
	tool.index()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "SchoolCurb"
	node.mesh = tool.commit()
	node.material_override = grit_skin(1.3,1.0,.6,1.1,"worn_cement",.95)
	add_child(node)

# 덧바른 시멘트 자국 [x, 북, 반지름 x, 반지름 북]. 앞 넷은 N098 270도 사진에서 잰 자리다.
const DABS := [[176.36,186.84,.27,.42],[176.10,187.62,.33,.25],[176.46,189.05,.24,.20],[177.04,186.60,.055,.16],
	[176.70,191.9,.30,.22],[176.05,195.1,.34,.28],[176.9,198.0,.25,.36],[176.2,180.4,.30,.42],[175.95,176.2,.42,.26],[176.7,172.3,.26,.38],[176.3,167.6,.35,.30],[178.1,203.6,.36,.30],[180.3,206.6,.30,.40]]
# 자전거 앞에 검게 때운 아스팔트
const TARS := [[176.92,183.75,.26,.40],[176.62,182.75,.17,.46],[176.55,178.3,.22,.55]]

static func house_side(n: float) -> float:
	if n<183.:
		return lerpf(175.85,175.02,clampf((n-162.)/21.,0.,1.))
	if n<196.:
		return lerpf(175.02,175.45,(n-183.)/13.)
	return 175.45+.95*maxf(0.,n-197.5)

# 자리마다 [띠, 덧바른 자국, 검은 때움]까지의 거리. 안쪽이 양수다.
func ground_marks(x: float,n: float) -> Vector3:
	var off := x-house_side(n)
	var edge := .62+.13*sin(n*.5)+.30*smoothstep(189.5,187.2,n)*smoothstep(183.6,185.4,n)+.05*road_wave.get_noise_1d(n*22.)
	var marks := Vector3(minf(edge-off,off+.03),-.5,-.5)
	for k in 2:
		for q: Array in [DABS,TARS][k]:
			if absf(x-q[0])<1.2 and absf(n-q[1])<1.4:
				var d := Vector2((x-q[0])/q[2],(n-q[1])/q[3])
				var far := d.length()-1.-.24*road_wave.get_noise_2d(d.normalized().x*13.+q[1]*7.,d.normalized().y*13.)
				marks[k+1] = maxf(marks[k+1],-far*minf(q[2],q[3]))
	return marks

# 오래 눌리고 꺼진 길의 완만한 굴곡에, 덧바른 데마다 얇은 턱을 더한 높이
func ground_height(x: float,n: float) -> float:
	var m := ground_marks(x,n)
	var h := .020+.014*road_wave.get_noise_2d(x*9.,n*6.)+.007*road_wave.get_noise_2d(x*31.+90.,n*31.)
	var fresh := maxf(smoothstep(-.02,.02,m.x)*.75,smoothstep(-.02,.02,m.y))
	h += .012*fresh+.009*smoothstep(-.025,.02,m.z)
	return maxf(h,.006)

# 구운 길을 잘게 나누고 굴곡과 때운 턱을 세운다. 긴 변의 가운데만 나누므로 이웃 삼각형과 틈이 없다.
func worn_ground(node: MeshInstance3D) -> void:
	road_wave = FastNoiseLite.new()
	road_wave.seed = 9827
	road_wave.frequency = .1
	# 한곳만 찍을 때는 먼 길이 빈 채 켜진다.
	if not node.mesh or node.mesh.get_surface_count()==0:
		return
	var rows := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = rows[Mesh.ARRAY_VERTEX]
	var stack: Array[PackedVector3Array] = []
	for i in range(0,points.size(),3):
		stack.append(PackedVector3Array([points[i],points[i+1],points[i+2]]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var known := {}
	var count := 0
	while not stack.is_empty():
		var t: PackedVector3Array = stack.pop_back()
		var longest := 0
		var size := 0.
		for k in 3:
			var span := t[k].distance_squared_to(t[(k+1)%3])
			if span>size:
				size = span
				longest = k
		# 사진 자리 둘레만 곱게 나눈다.
		var mid := (t[longest]+t[(longest+1)%3])*.5
		var limit := .11 if mid.z< -181. and mid.z> -192. else .22
		if size>limit*limit:
			var c := t[(longest+2)%3]
			stack.append(PackedVector3Array([t[longest],mid,c]))
			stack.append(PackedVector3Array([mid,t[(longest+1)%3],c]))
			continue
		for v: Vector3 in t:
			var key := Vector3i((v*500.).round())
			if not known.has(key):
				var x := v.x
				var n := -v.z
				var h := ground_height(x,n)
				var m := ground_marks(x,n)
				tool.set_normal(Vector3(h-ground_height(x+.04,n),.04,ground_height(x,n+.04)-h).normalized())
				tool.set_tangent(Plane(1,0,0,1))
				tool.set_color(Color(clampf(.5+m.x,0.,1.),clampf(.5+m.y,0.,1.),clampf(.5+m.z,0.,1.)))
				tool.set_uv(Vector2(x,v.z))
				tool.add_vertex(v+Vector3.UP*(h-.016))
				known[key] = count
				count += 1
			tool.add_index(known[key])
	node.mesh = tool.commit()

# 상자 안의 길바닥 가운데 위를 보는 삼각형만 살짝 띄워 한 장으로 모은다.
func floor_cover(village: Node3D,box: AABB,title: String,keep := Callable(),steep := .7,turned_back := false) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Node in village.find_children("*","MeshInstance3D",true,false):
		# 길과 땅에 같은 이름이 있어 이름으로는 고를 수 없다. 길바닥 재질로 찾는다.
		var skin := (part as MeshInstance3D).material_override as ShaderMaterial
		if not skin or skin.shader.resource_path!="res://shaders/Ground.gdshader" or skin.get_shader_parameter("soil"):
			continue
		var mesh: Mesh = (part as MeshInstance3D).mesh
		if not mesh.get_aabb().intersects(box.grow(4.) if turned_back else box):
			continue
		for surface in mesh.get_surface_count():
			var rows := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = rows[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = rows[Mesh.ARRAY_INDEX] if rows[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
			for i in range(0,order.size(),3):
				var a := points[order[i]]
				var b := points[order[i+1]]
				var c := points[order[i+2]]
				if turned_back:
					# 구운 길은 이미 새 자리에 있다.
					a = HareSchoolTurn.before(a)
					b = HareSchoolTurn.before(b)
					c = HareSchoolTurn.before(c)
				var mid := (a+b+c)/3.
				if not box.has_point(mid):
					continue
				var up := (c-a).cross(b-a)
				if up.y<up.length()*steep or up.length()<.00001 or (keep.is_valid() and not keep.call(mid)):
					continue
				up = up.normalized()
				for v: Vector3 in [a,b,c]:
					tool.set_normal(up)
					tool.set_tangent(Plane(1,0,0,1))
					tool.set_uv(Vector2(v.x,v.z))
					tool.add_vertex(v+(Vector3.UP if steep>.5 else (Vector3.UP+up).normalized())*.016)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# lane이면 학교 앞길 구간만 칠하고 집 쪽에 덧바른 띠를 둔다. tint는 바닥 전체의 밝기다.
func cement_road(lane: bool,tint: Color) -> ShaderMaterial:
	if not road_code:
		road_code = Shader.new()
		road_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform bool lane = true;
uniform vec3 tint : source_color = vec3(1.);
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broom : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pits : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
varying vec3 slab_up;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
// 크기와 빛깔이 제각각인 잔돌. x는 돌이 드러난 정도, y는 돌마다 다른 밝기다.
vec2 pebble(vec2 p) {
	p = mat2(vec2(.81,.587),vec2(-.587,.81))*p;
	vec2 c = floor(p);
	float best = 9.;
	float tone = .5;
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) {
		vec2 g = c+vec2(float(x),float(y));
		vec2 d = p-g-vec2(hash(g+1.7),hash(g+9.2));
		float turn = 6.283*hash(g+4.4);
		d = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*d;
		float far = length(d*vec2(1.,1.25+.5*hash(g+6.1)))/(.20+.42*pow(hash(g+3.3),2.));
		if (far<best) { best = far; tone = hash(g+12.6); }
	}
	return vec2(1.-smoothstep(.72,1.06,best),tone);
}
// 같은 그림을 두 방향과 크기로 얼룩지게 섞어 되풀이가 보이지 않게 한다.
vec3 loose(sampler2D t,vec2 p,float size,float pick) {
	vec2 q = mat2(vec2(.454,.891),vec2(-.891,.454))*p;
	return mix(texture(t,p/size).rgb,texture(t,q/(size*1.43)+.37).rgb,pick);
}
float cloud(vec2 p) { return noise(p)*.5+noise(p*2.3+5.)*.3+noise(p*5.1+9.)*.2; }
// 집 쪽 길 끝선
float house_side(float n) {
	if (n<183.) return mix(175.85,175.02,clamp((n-162.)/21.,0.,1.));
	if (n<196.) return mix(175.02,175.45,(n-183.)/13.);
	return 175.45+.95*max(0.,n-197.5);
}
void vertex() { pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; slab_up = NORMAL; }
void fragment() {
	vec2 p = vec2(pos.x,-pos.z);
	float ends = min(smoothstep(162.,165.,p.y+2.4*(cloud(p*.9)-.5)),1.-smoothstep(209.5,212.5,p.y+2.4*(cloud(p*.9)-.5)));
	if (lane && ends<.5) discard;
	float px = max(fwidth(p.x),fwidth(p.y));
	float pick = smoothstep(.36,.64,noise(p*1.7+40.));
	float grit = loose(skin,p,1.15,pick).r/max(textureLod(skin,p/1.15,7.).r,.05);
	float fine = texture(skin,p.yx/.41).g/max(textureLod(skin,p.yx/.41,7.).g,.05);
	float broad = cloud(p*.7);
	// 골재가 드러난 옛 바탕
	vec3 col = mix(vec3(.150,.150,.143),vec3(.255,.250,.235),smoothstep(.25,.70,broad));
	col *= mix(1.,grit,.75)*mix(1.,fine,.6);
	// 물이 고이는 자리의 검은 때와 흙빛
	col = mix(col,col*vec3(.42,.42,.40),smoothstep(.54,.72,cloud(p*vec2(1.1,.45)+30.))*.8);
	col = mix(col,vec3(.24,.19,.125)*mix(1.,fine,.7),smoothstep(.60,.78,cloud(p*.8+60.))*.55);
	// 집을 따라가는 덧바른 띠. 가로로 빗질했고 몇 미터마다 끊어 발랐다.
	float off = p.x-house_side(p.y);
	float edge = .62+.13*sin(p.y*.5)+.10*(noise(vec2(p.y*1.7,3.))-.5);
	float strip = (1.-smoothstep(edge-.004,edge+.006+px,off))*smoothstep(.02,.05,off+.05*noise(p*3.));
	// 학교 앞길은 점 색에 띠와 때운 자국까지의 거리가 들어 있다.
	float fray = .030*(noise(p*11.)-.5)+.020*(noise(p*37.)-.5);
	float tar = 0.;
	if (lane) {
		strip = smoothstep(-.003-px*.5,.003+px*.5,COLOR.r-.5+fray);
		tar = smoothstep(-.003-px*.5,.003+px*.5,COLOR.b-.5+fray);
	}
	if (!lane) strip = 0.;
	// 둥글게 덧바른 자국
	float dabs = 0.;
	vec2 cell = floor(p/vec2(1.7,2.3));
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) {
		vec2 g = cell+vec2(float(x),float(y));
		if (hash(g+2.)>.36) continue;
		vec2 c = (g+.25+.5*vec2(hash(g),hash(g+8.)))*vec2(1.7,2.3);
		vec2 d = (p-c)*vec2(1.,.62);
		float r = .20+.24*hash(g+4.)+.10*(noise(p*3.4)-.5)+.03*(noise(p*13.)-.5);
		dabs = max(dabs,1.-smoothstep(r-.004,r+.006+px,length(d)));
	}
	if (!lane) dabs = 0.;
	if (lane) dabs = smoothstep(-.003-px*.5,.003+px*.5,COLOR.g-.5+fray);
	float patchy = max(strip,dabs);
	float comb = texture(broom,p/.9).r/max(textureLod(broom,p/.9,7.).r,.05);
	vec3 fresh = mix(vec3(.285,.287,.278),vec3(.365,.363,.348),cloud(p*1.4+12.))*mix(1.,comb,.8)*mix(1.,fine,.35);
	float joint = 1.-smoothstep(.004,.010+px,abs(fract(p.y/2.7+.05*noise(p*2.))-.5)*2.7);
	fresh *= 1.-.45*joint*strip;
	col = mix(col,fresh,patchy*.92);
	// 비탈에서 미끄러지지 않게 가로로 그은 홈
	float along = p.y+.022*noise(p*vec2(2.2,1.))+.010*noise(p*vec2(9.,3.));
	float comb_px = 1.-smoothstep(.25,.62,px/.036);
	float groove = lane ? strip*comb_px*smoothstep(.10,.55,noise(vec2(p.x*3.,p.y*26.))) : 0.;
	float wave_in = sin(along*TAU/.036);
	col *= 1.-.40*groove*smoothstep(.15,.95,wave_in);
	// 옛 바탕에서 튀어나온 잔돌. 밝은 돌과 검은 틈이 섞인다.
	if (lane) {
		float near_in = 1.-smoothstep(.35,1.1,px*96.);
		vec2 big = pebble(p*34.);
		vec2 small = pebble(p*83.+7.);
		float sown = smoothstep(.30,.62,cloud(p*2.6+17.));
		big.x *= sown;
		float stone = max(big.x,small.x);
		float shade = big.x>small.x ? big.y : small.y;
		float bare = (1.-patchy)*near_in;
		col = mix(col,mix(vec3(.19,.185,.175),vec3(.47,.455,.42),shade)*mix(1.,fine,.4),stone*.60*bare);
		col *= 1.-.30*(1.-stone)*bare;
		// 검게 때운 아스팔트
		vec3 pitch = mix(vec3(.085,.082,.088),vec3(.135,.13,.137),noise(p*90.)*near_in)*mix(1.,fine,.5);
		col = mix(col,pitch,tar);
		// 때운 자리 둘레의 가는 그늘
		float rim_in = max(max(1.-abs(COLOR.g-.5+fray)/.014,1.-abs(COLOR.b-.5+fray)/.014),(1.-abs(COLOR.r-.5+fray)/.012)*.8);
		col *= 1.-.42*clamp(rim_in,0.,1.)*(1.-smoothstep(.006,.02,px));
	}
	// 실금
	float c1 = abs(noise(p*1.35+80.)-.5);
	col *= 1.-.55*(1.-smoothstep(.002,.007+px*.8,c1))*(1.-patchy*.7)*smoothstep(.4,.6,noise(p*.6+3.));
	ALBEDO = col*tint;
	ROUGHNESS = mix(.90,.95,patchy);
	SPECULAR = .3;
	// 덧바른 데는 곱고, 옛 바탕은 자갈이 드러나 오돌토돌하다. 덧바른 가장자리는 조금 솟았다.
	vec2 bumps = (loose(pits,pos.xz,.95,pick).rg*2.-1.)*mix(lane ? 1.75 : 1.15,.28,max(patchy,tar*.6))+(texture(pits,pos.zx/2.3).rg*2.-1.)*.35;
	vec2 rim = lane ? vec2(0.) : vec2(dFdx(patchy),dFdy(patchy));
	bumps.y += groove*.55*cos(along*TAU/.036);
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bumps.x,0.,-bumps.y,0.)).xyz-vec3(rim.x,-rim.y,0.)*.35);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = road_code
	mat.set_shader_parameter("skin",HareScans.picture("aggregate","Color") if HareScans.ready(["aggregate"]) else HarePictures.gen("p_conc_pebbled","Color"))
	mat.set_shader_parameter("broom",HarePictures.gen("p_conc_broom","Color"))
	mat.set_shader_parameter("pits",HareScans.picture("mud_rocks","NormalGL") if HareScans.ready(["mud_rocks"]) else HarePictures.gen("p_conc_pebbled","NormalGL"))
	mat.set_shader_parameter("lane",lane)
	mat.set_shader_parameter("tint",tint)
	return mat

# --- 갈림길 남쪽 -------------------------------------------------------------

# 흰 집의 때 탄 회벽과 시멘트 블록 기단
func white_corner() -> void:
	const EAST := 174.482
	const NORTH := 181.972
	var east_wall := [Vector3(EAST,29.0,-179.36),Vector3(EAST,29.0,-NORTH),Vector3(EAST,33.55,-NORTH),Vector3(EAST,33.55,-179.36)]
	var north_wall := [Vector3(EAST,29.0,-NORTH),Vector3(171.95,29.0,-NORTH),Vector3(171.95,33.9,-NORTH),Vector3(EAST,33.55,-NORTH)]
	var flat_uv := [Vector2(0,0),Vector2(2.6,0),Vector2(2.6,4.6),Vector2(0,4.6)]
	sheet(turned([[east_wall,flat_uv],[north_wall,flat_uv]]),stucco("ebe2c8",0.,.12,1.,.2),"SchoolWhiteWalls")
	var line := [Vector2(174.73,179.30),Vector2(174.73,182.12),Vector2(173.70,182.12)]
	var blocks := CarvedWall.new(line,[27.3,27.3,27.3],[29.03,29.03,29.03],-1.,.0,9845,.15)
	blocks.tones = ["c9c5b4","b7b3a4","d2cab2","a9a89d","c2bca6"]
	blocks.mud = Color(.42,.41,.37)
	blocks.flat = true
	blocks.mortar = .7
	blocks.drip = .45
	blocks.courses(.40,.20,.005,.006)
	blocks.backing()
	face_up(blocks,"SchoolHouseBlocks")
	stone_skin("SchoolHouseBlocks")
	sweep(line,29.03,[[.05,-.02],[.055,.06],[.035,.085],[-.30,.10]],cement_skin(),"SchoolHouseCoping",Color(.42,.41,.38))
	# 블록 밑동에 돋은 풀
	for i in 26:
		var north := dice.randf_range(179.5,182.1)
		sprig(Vector3(174.79,27.66+dice.randf_range(0.,.10),-north),Vector3(dice.randf_range(.3,1.),dice.randf_range(.5,1.),dice.randf_range(-.6,.6)),dice.randf_range(-.8,.8),dice.randf_range(.3,.6),LAWN[i%5])

# 샛길 왼쪽의 물결 함석. 하늘빛 칠 사이로 붉은 녹이 길게 흘렀고 밑은 삭아 들쭉날쭉하다.
func tin_screen() -> void:
	# 흰 집 벽은 옮긴 뒤 곧은 판이라 함석도 옮긴 자리에서 바로 세운다. 두 벽 끝을 지나는 선에서 길 쪽으로 조금 띄운다.
	var from := HareSchoolTurn.moved(Vector3(174.482,0,-181.972))
	var to := HareSchoolTurn.moved(Vector3(171.95,0,-181.972))
	var way := (to-from).normalized()
	var out := Vector3(-way.z,0,way.x)
	if out.z>0.:
		out = -out
	var start := from-way*.10+out*.075
	const LONG := 2.76
	var foot := func(s: float) -> float: return 28.02+.60*s
	var peak := func(s: float) -> float: return 31.12+.10*s
	var face := Transform3D(Basis(way,Vector3.UP,way.cross(Vector3.UP)),start)
	var poly := PackedVector2Array([Vector2(0.,foot.call(0.)+.42),Vector2(LONG,foot.call(LONG)+.30),Vector2(LONG,peak.call(LONG)),Vector2(0.,peak.call(0.))])
	ribbed(face,poly,[28.2],ribbed_skin("93a5a6",.076,.82,.1,1.,.45),func(x: float,_r: int) -> float: return .50+.16*sin(x*5.1),"SchoolTin")
	var mortar := []
	for i in 6:
		var s0 := LONG*i/6.
		var s1 := LONG*(i+1)/6.
		var a := start+way*s0+out*.02
		var b := start+way*s1+out*.02
		mortar.append([[a+Vector3.UP*27.4,b+Vector3.UP*27.4,b+Vector3.UP*(foot.call(s1)+.42),a+Vector3.UP*(foot.call(s0)+.50)],
			[Vector2(-s0,-27.4),Vector2(-s1,-27.4),Vector2(-s1,-foot.call(s1)-.42),Vector2(-s0,-foot.call(s0)-.50)]])
	sheet(mortar,gen("p_bank_mortar",1.7,true,"d8d4ca"),"SchoolTinFoot")
	for s: float in [0.,LONG]:
		pipe_at([start+way*s+out*.03+Vector3.UP*(foot.call(s)+.2),start+way*s+out*.03+Vector3.UP*(peak.call(s)+.03)].map(HareSchoolTurn.before),.020,"6b4531")
	pipe_at([start+out*.03+Vector3.UP*(peak.call(0.)-.09),start+way*LONG+out*.03+Vector3.UP*(peak.call(LONG)-.09)].map(HareSchoolTurn.before),.016,"6b4531")

# 샛길과 주계단 사이의 비탈. 둥근 바위가 길로 배를 내밀고, 그 위 풀밭 끝에 물때 앉은 옹벽과 나무가 선다.
func wild_bank() -> void:
	var stair := [Vector2(171.30,187.92),Vector2(172.44,186.88),Vector2(173.30,186.10),Vector2(174.30,185.16)]
	lane_kerb()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wave := FastNoiseLite.new()
	wave.seed = 985
	wave.frequency = .9
	var height_of := func(p: Vector2) -> float:
		var y := lerpf(28.18,29.98,smoothstep(174.25,172.55,p.x))+.12*wave.get_noise_2d(p.x*2.,p.y*2.)
		# 계단 쪽은 배수로처럼 꺼진다.
		var k := clampf((p.x-171.30)/3.,0.,1.)
		var line_n := lerpf(187.92,185.16,k)
		var near := line_n-p.y
		# 샛길 쪽은 낮은 시멘트 담 위까지 흙이 차 있고, 담 앞은 이끼 낀 골이다.
		y = maxf(y,lerpf(lane_step(p.x)+.30,y,clampf((p.y-183.9)/1.1,0.,1.))) if p.y>183.62 else lane_step(minf(p.x,173.9))-.62
		return minf(y,lerpf(30.7,27.75,k)+.95*smoothstep(.10,.75,near))
	const N := 22
	var spots := []
	for i in N+1:
		var row := []
		var x := lerpf(171.0,174.22,float(i)/N)
		var far := lerpf(188.05,185.12,clampf((x-171.30)/3.,0.,1.))
		for j in N+1:
			var p := Vector2(x,lerpf(183.24,far,float(j)/N))
			row.append(Vector3(p.x,height_of.call(p),-p.y))
		spots.append(row)
	for i in N:
		for j in N:
			for q: Vector2i in [Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i+1,j),Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
				var v: Vector3 = spots[q.x][q.y]
				tool.set_uv(Vector2(v.x,v.z))
				tool.add_vertex(v)
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var soil := MeshInstance3D.new()
	soil.name = "SchoolBankSoil"
	soil.mesh = tool.commit()
	var skin := gen("p_soil_weedy",1.4,true,"b9cf8e")
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	soil.material_override = skin
	add_child(soil)
	# 물때가 흘러내린 옹벽
	var line := [Vector2(171.10,183.16),Vector2(172.95,183.16),Vector2(172.93,184.40),Vector2(172.10,185.55),Vector2(171.10,185.95)]
	var screen := CarvedWall.new(line,[28.6,28.6,28.6,28.9,29.2],[31.62,31.60,31.58,31.3,30.9],-1.,.0,9847,.35)
	screen.tones = ["a3a096","98958b","aeaa9f","8f8c83","a19c8e"]
	screen.mud = Color(.36,.34,.29)
	screen.flat = true
	screen.mortar = .25
	screen.drip = .8
	screen.courses(1.35,.52,.004,.004)
	screen.backing()
	face_up(screen,"SchoolRetain")
	stone_skin("SchoolRetain")
	sweep(line,31.58,[[.03,-.10],[.035,.0],[.0,.03],[-.34,.04]],cement_skin(),"SchoolRetainTop",Color(.36,.35,.32))
	# 풀. 바위 위로 늘어지고 옹벽 밑에서는 키가 크다.
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1500:
		var x := dice.randf_range(171.9,174.30)
		var far := lerpf(187.6,185.0,clampf((x-171.30)/3.,0.,1.))
		var p := Vector2(x,dice.randf_range(183.72,far))
		if x<172.95 and p.y<185.2:
			continue
		var thick := wave.get_noise_2d(p.x*1.6+30.,p.y*1.6)
		var y: float = height_of.call(Vector2(minf(p.x,174.2),p.y))
		tuft(blades,Vector3(p.x,y-.02,-p.y),(.16+.22*smoothstep(-.3,.5,thick))*dice.randf_range(.7,1.4),.35 if x>174. else 0.)
		if i%4==0 and thick>-.1:
			sprig(Vector3(p.x,y+dice.randf_range(0.,.10),-p.y),Vector3(dice.randf_range(-.2,.8),dice.randf_range(.5,1.2),dice.randf_range(-.5,.5)),dice.randf_range(-.9,.9),dice.randf_range(.35,.8),LAWN[i%5])
	blade_mesh(blades,"SchoolBankGrass")
	# 풀 사이로 낮게 퍼진 덤불. 옹벽 밑과 나무 둘레가 짙다.
	for i in 70:
		var x := dice.randf_range(172.2,174.15)
		var p := Vector2(x,dice.randf_range(183.5,lerpf(187.2,184.9,clampf((x-171.30)/3.,0.,1.))))
		if x<173.0 and p.y<185.3:
			continue
		leaf_mass(Vector3(p.x,height_of.call(p)+.10,-p.y),Vector3(.24,.15,.24),18,["5c8640","6f9a48","4b7236","86b055"],.28,.55)
	bank_tree(Vector3(172.95,29.6,-185.45))

# 샛길 계단의 단코를 이은 높이
func lane_step(x: float) -> float:
	return 27.80+(175.24-x)*.655

# 샛길 계단에 붙은 낮은 시멘트 턱, 그 옆의 이끼 낀 골, 풀 비탈을 받친 거친 시멘트 담(N098 90도).
func lane_kerb() -> void:
	const KERB := [Vector2(183.09,-.30),Vector2(183.10,-.03),Vector2(183.14,.005),Vector2(183.30,.0),Vector2(183.335,-.045),Vector2(183.35,-3.)]
	crag("SchoolLaneKerb",72,20,func(u: float,v: float) -> Vector3:
		var k := minf(v*5.,4.999)
		var q: Vector2 = KERB[int(k)].lerp(KERB[int(k)+1],k-int(k))
		var x := lerpf(172.80,175.30,u)
		return Vector3(x,maxf(27.30,lane_step(x)+q.y),-q.x),
	func(_u: float,v: float) -> Vector3: return Vector3(0,1,-.2)*smoothstep(0.,.25,v),9831,Color(.52,.505,.46),.10,false,grit_skin(1.2,.8,.4,1.,"worn_cement",.7))
	crag("SchoolLaneGutter",60,8,func(u: float,v: float) -> Vector3:
		var x := lerpf(172.80,173.98,u)
		return Vector3(x,lane_step(x)-.13+.05*absf(v-.5),-lerpf(183.32,183.70,v)),
	func(_u: float,_v: float) -> Vector3: return Vector3.UP,9833,Color(.15,.15,.09),.30)
	# 골의 아래 끝을 막은 이끼 낀 시멘트
	piece(Vector3(173.68,27.72,-183.52),Vector3(.40,.90,.40),"s#6d6a55")
	crag("SchoolLaneGutterEnd",24,40,func(u: float,v: float) -> Vector3:
		var climb := minf(v/.8,1.)
		var over := maxf(0.,v-.8)/.2
		return Vector3(174.24-.05*climb-.40*over-.05*absf(u-.5),lerpf(27.20,28.46+.05*absf(u-.5),climb)+.03*sin(over*PI*.5),-lerpf(183.28,183.80,u)),
	func(_u: float,v: float) -> Vector3: return Vector3(1,0,0).lerp(Vector3.UP,smoothstep(.72,.88,v)),9834,Color(.47,.455,.40),.22)
	# [동, 북, 윗면이 샛길 단코보다 높은 만큼]
	const FACE := [Vector3(172.80,183.62,.46),Vector3(173.45,183.60,.40),Vector3(174.06,183.63,.36),Vector3(174.25,183.76,.32),Vector3(174.29,184.35,.12),Vector3(174.25,185.08,-.16)]
	crag("SchoolLaneBank",96,26,func(u: float,v: float) -> Vector3:
		var k := minf(u*5.,4.999)
		var q: Vector3 = FACE[int(k)].lerp(FACE[int(k)+1],k-int(k))
		var way: Vector3 = FACE[int(k)+1]-FACE[int(k)]
		var out := Vector2(way.y,-way.x).normalized()
		var top := lane_step(q.x)+q.z
		var climb := minf(v/.78,1.)
		var back := .10*climb+.34*maxf(0.,v-.78)/.22
		return Vector3(q.x-out.x*back,lerpf(27.30,top,climb)-.05*maxf(0.,v-.78)/.22,-(q.y-out.y*back)),
	func(u: float,v: float) -> Vector3: return Vector3(0,0,1).lerp(Vector3(1,0,0),smoothstep(.45,.70,u)).lerp(Vector3.UP,smoothstep(.72,.85,v)),9832,Color(.50,.485,.44),.34)
	# 턱과 단 사이, 골, 담 위로 돋은 풀. 골에는 마른 잎이 섞인다.
	for i in 520:
		var x := dice.randf_range(172.85,175.15)
		var part := i%4
		var north: float = [183.12,183.52,183.50,183.80][part]+dice.randf_range(-.10,.10)
		var y: float = lane_step(x)+[.05,-.06,-.05,.42][part]
		if part==0 and sin(x*6.3)+.5*sin(x*14.)<.45 or part>0 and x>174.12:
			continue
		var brown := part==2 and i%3
		sprig(Vector3(x,maxf(y,27.44)+dice.randf_range(0.,.07),-north),Vector3(dice.randf_range(-.4,.5),1.,dice.randf_range(-.4,.8)),dice.randf()*TAU,dice.randf_range(.22,.46),["6a4a2e","7d5a36","4d3a26"][i%3] if brown else LAWN[i%5])
	# 담 위에서 앞으로 늘어진 풀 무더기
	for i in 9:
		var t := i/8.
		var x := lerpf(172.95,174.15,t)
		leaf_mass(Vector3(x,lane_step(x)+.38-.06*t,-183.70),Vector3(.20,.16,.15),34,["5c8640","6f9a48","4b7236","86b055"],.26,.48)

# 가로 across칸, 세로 up칸으로 나눈 바위 겉. at(u, v)는 자리만 돌려주고, 튀어나온 결과 갈라진 틈은 여기서 새긴다.
# push(u, v)는 그 자리에서 바위가 자라는 쪽이다.
func crag(title: String,across: int,up: int,at: Callable,push: Callable,seed_index: int,tone: Color,rough := 1.,turned := false,skin: Material = null) -> void:
	var wave := FastNoiseLite.new()
	wave.seed = seed_index
	wave.frequency = 1.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in up+1:
		for i in across+1:
			var u := float(i)/across
			var v := float(j)/up
			var p: Vector3 = at.call(u,v)
			# 큰 배부름, 비스듬히 갈라진 켜, 잔 요철을 겹친다.
			var big := wave.get_noise_3dv(p*.55)
			var tilt := p.y*1.15+p.x*.42-p.z*.25+.55*wave.get_noise_3dv(p*.6+Vector3.ONE*20.)
			var bed := tilt-floorf(tilt)
			var ledge := smoothstep(0.,.10,bed)*(1.-.55*bed)
			var split := smoothstep(0.,.045,absf(wave.get_noise_3dv(p*Vector3(.85,.35,.85)+Vector3.ONE*50.)))
			var fine := wave.get_noise_3dv(p*3.1)*.055+wave.get_noise_3dv(p*8.)*.022
			var hold := minf(minf(u,1.-u)*across*.34,1.)
			p += (push.call(u,v) as Vector3)*(big*.42+(ledge-.5)*.24-(1.-split)*.12+fine)*rough*hold
			var film := clampf(.35+.8*wave.get_noise_3dv(p*Vector3(1.3,.35,1.3)+Vector3.ONE*9.)+.25*(1.-ledge),0.,1.)
			var hue := tone.lerp(tone*.55,film).lerp(tone*.35,.8*(1.-split))
			hue = hue.lerp(Color(.27,.30,.18),.45*smoothstep(.15,.5,wave.get_noise_3dv(p*1.1+Vector3.ONE*70.)))
			for blot: Array in blots:
				var reach := p.distance_to(blot[0])/float(blot[1])+.55*wave.get_noise_3dv(p*4.+Vector3.ONE*30.)
				hue = hue.lerp(blot[2],.85*(1.-smoothstep(.45,1.,reach)))
			tool.set_color(hue)
			tool.set_uv(Vector2(p.x,p.y))
			tool.add_vertex(p)
	for j in up:
		for i in across:
			var k := j*(across+1)+i
			for n: int in ([k,k+1,k+across+1,k+1,k+across+2,k+across+1] if turned else [k,k+across+1,k+1,k+1,k+across+1,k+across+2]):
				tool.add_index(n)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin if skin else grit_skin(1.9,1.1,.9,1.6,"stained_rock",.95)
	add_child(node)

# 옹벽 앞에 선 상록수. 밑동에서 여러 갈래로 갈라지고 잎이 촘촘하다.
func bank_tree(foot: Vector3) -> void:
	for i in 6:
		var a := i*2.4
		var tip := foot+Vector3(.55*cos(a)+.1,1.7+.5*sin(i*1.9),.45*sin(a))
		var knee := foot.lerp(tip,.45)+Vector3(.08*sin(a),.12,.08*cos(a))
		span(foot-Vector3.UP*.25,knee,.055,.055,"4f4334")
		span(knee,tip,.032,.032,"5b4d3b")
	# 잎은 덩어리로 뭉치지 않고 가지마다 따로 퍼져 사이로 뒤가 비친다.
	for i in 92:
		var a := i*2.4
		var up := dice.randf()
		var out := (1.30-.62*up)*sqrt(dice.randf()+.10)
		var tip := foot+Vector3(out*cos(a)+.12,.45+3.0*up,out*.9*sin(a))
		span(foot+Vector3(0,.35+1.6*up,0),tip,.012,.012,"5b4d3b")
		leaf_mass(tip,Vector3(.36,.30,.34),34,["6a9148","80a954","567d3e","96bb63","739a4c"],.42,.74)

# 휘어진 풀잎 한 포기. hang이 크면 아래로 늘어진다.
func tuft(tool: SurfaceTool,foot: Vector3,tall: float,hang: float) -> void:
	for k in 7:
		var a := dice.randf()*TAU
		var lean := Vector3(cos(a),0,sin(a))
		var side := Vector3(-lean.z,0,lean.x)*dice.randf_range(.004,.008)
		var root := foot+lean*dice.randf_range(0.,.05)
		var h := tall*dice.randf_range(.6,1.15)
		var bend := dice.randf_range(.2,.7)*h
		var tint := Color(LAWN[dice.randi()%LAWN.size()])*dice.randf_range(.75,1.1)
		var pts := []
		for j in 4:
			var t := j/3.
			pts.append(root+lean*bend*t*t+Vector3(hang*h*t,h*(t-hang*2.*t*t-.25*t*t),0))
		for j in 3:
			var w0 := side*(1.-j/3.)
			var w1 := side*(1.-(j+1)/3.)
			for q: Array in [[pts[j]-w0,j],[pts[j]+w0,j],[pts[j+1]+w1,j+1],[pts[j]-w0,j],[pts[j+1]+w1,j+1],[pts[j+1]-w1,j+1]]:
				tool.set_color(tint*(.75+.22*float(q[1])))
				tool.set_normal((Vector3.UP+lean*.3).normalized())
				tool.add_vertex(q[0])

func blade_mesh(tool: SurfaceTool,title: String) -> void:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .85
	skin.backlight_enabled = true
	skin.backlight = Color(.25,.32,.10)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	node.visibility_range_end = 60.
	add_child(node)

func leaf_mass(center: Vector3,size: Vector3,count: int,tints: Array,small: float,big: float) -> void:
	for i in count:
		var up := dice.randf_range(-.8,1.)
		var a := dice.randf()*TAU
		var out := Vector3(sqrt(1.-up*up)*cos(a),up,sqrt(1.-up*up)*sin(a))
		sprig(center+out*size*(.45+.60*sqrt(dice.randf())),out+Vector3(0,.25,0),dice.randf_range(-1.2,1.2),dice.randf_range(small,big),tints[i%tints.size()])

# 비에 씻긴 큰 바위. 공을 여러 겹으로 우그러뜨리고 위는 희게, 배 밑은 물때로 검게 물들인다.
func bulk_rock(center: Vector3,size: Vector3,seed_index: int,pale := Color(.60,.58,.52),fine := 44) -> void:
	var wave := FastNoiseLite.new()
	wave.seed = seed_index
	wave.frequency = 1.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid := []
	var rows := fine/2
	for i in fine+1:
		var line := []
		for j in rows+1:
			var a := TAU*(i%fine)/fine
			var b := PI*j/rows
			var out := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
			# 모난 데가 남도록 공을 조금 네모지게 한다.
			var boxy := out/pow(pow(absf(out.x),3.)+pow(absf(out.y),3.)+pow(absf(out.z),3.),.333)
			var q := center+boxy*size
			var swell := .24*wave.get_noise_3dv(q*.9)+.12*absf(wave.get_noise_3dv(q*2.2))+.045*wave.get_noise_3dv(q*6.)+.018*wave.get_noise_3dv(q*17.)
			var crack := smoothstep(.0,.05,absf(wave.get_noise_3dv(q*Vector3(.7,1.3,.7)+Vector3.ONE*40.)))
			q += out*(swell-.035*(1.-crack))*minf(1.,size.x*1.6)
			var film := clampf(.55-.55*out.y+.7*wave.get_noise_2d(q.x*3.+q.z*3.,q.y*.5)+.4*wave.get_noise_3dv(q*1.8+Vector3.ONE*9.),0.,1.)
			var tone := pale.lerp(Color(.36,.35,.31),film*.9).lerp(Color(.20,.19,.16),.7*(1.-crack))
			line.append([q,tone,Vector2(a/TAU*size.x*6.,q.y)])
		grid.append(line)
	for i in fine:
		for j in rows:
			for q: Vector2i in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var row: Array = grid[q.x][q.y]
				tool.set_color(row[1])
				tool.set_uv(row[2])
				tool.add_vertex(row[0])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "SchoolRock"
	node.mesh = tool.commit()
	node.material_override = grit_skin(1.9,1.1,.9,1.6,"stained_rock",.95)
	add_child(node)
