extends "res://world/districts/west/LookoutStair.gd"
## 전망 계단을 끝까지 오른 굽이. N070·N080 사진에서 읽었다. 자리와 높이는 BrowLine.gd에 있다.
## 격자 틀 비탈 위쪽과 나무 뒤, 집 뒷벽은 사진에 가려 추정으로 이었다.
const Line := preload("res://world/districts/west/BrowLine.gd")
const FRAME_FROM := 8.0
const FRAME_TO := 13.25
const FRAME_COLUMNS := 6
const FRAME_ROW := .70
## 비탈의 단면. [바닥에서 높이, 안쪽으로 들어간 거리]
const BROW_FACE := [[-.6,-.24],[0.,0.],[.75,.30],[1.36,.58],[1.72,.86],[2.2,1.32],[3.2,2.30],[4.12,3.30],[5.2,4.42]]
const FRAME_BEAM := .062
const FRAME_PROUD := .105
## 난간 밖 구운 땅의 높이. 동서 138, 남북 192에서 2m 간격
const BROW_LOW := [[50.11,49.2,47.17,45.35,43.92,42.39],[49.74,49.28,47.44,45.58,44.15,42.61],[49.6,49.19,47.96,46.05,44.52,42.61],[49.5,48.95,47.97,46.89,45.09,43.59],[49.5,48.95,48.00,47.26,45.92,44.73]]
const BROW_LITTER := ["6b5844","7d6a52","57493a","8d7a60","4d4136"]
const BROW_WIDE := ["376b2b","4e8638","41782f","2a5824","63994a"]
## 물길 옆 나무는 볕을 받아 훨씬 밝다.
const BROW_LIGHT := ["5f9a45","78b358","6aa64c","4d8639","8cc067"]
const BROW_DARK := ["284a22","315a29","1f3d1c","3c6a30","2a5024"]

func build_brow(hill: HareHill,village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 80
	wall = Transform3D.IDENTITY
	gear = HareStreetProps.new()
	gear.name = "BrowGear"
	add_child(gear)
	brow_floor(village)
	brow_steps(hill.view_flight.lips[0])
	drain(Line.side(func(s: float) -> float: return Line.foot(s)-.19,22.8,Line.LAMP.x+.31,.35))
	grid_slope()
	smooth_ends()
	corner_bank()
	lamp_foot()
	old_net(hill.brow_net)
	rock_below()
	lane_tree()
	brow_wood()
	tin_house()
	finish_tubes(tubes,14)
	finish_sprigs("BrowLeaves")
	gear.finish()
	close("LookoutBrow_")

# --- 바닥 ----------------------------------------------------------------------

# 검게 바랜 시멘트 길. 바깥 끝은 바위 위에 두툼하게 드러난다.
func brow_floor(village: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := [Line.FROM]
	var risers := Line.risers()
	while float(cuts[-1])<Line.TO-.02:
		var next := minf(float(cuts[-1])+.22,Line.TO)
		for r: float in risers:
			if r>float(cuts[-1])+.001 and r<next:
				next = r
		cuts.append(next)
	var wave := FastNoiseLite.new()
	wave.seed = 41
	wave.frequency = .8
	const PARTS := 14
	for i in cuts.size()-1:
		var s0: float = cuts[i]
		var s1: float = cuts[i+1]
		var rows := []
		for s: float in [s0,s1]:
			var y := Line.floor_level(s0+.001 if s==s0 else s1-.001)
			var row := []
			for k in PARTS+1:
				var d := lerpf(Line.net(s)-.11,Line.foot(s)-.03,float(k)/PARTS)
				var p := Line.spot(s,d)
				p.y = y+.010*wave.get_noise_2d(p.x*1.7,p.z*1.7)
				row.append(p)
			rows.append(row)
		for k in PARTS:
			for p: Vector3 in [rows[0][k],rows[1][k],rows[0][k+1],rows[0][k+1],rows[1][k],rows[1][k+1]]:
				tool.set_uv(Vector2(p.x,p.z))
				tool.add_vertex(p)
		# 바깥 옆면
		var a: Vector3 = rows[0][0]
		var c: Vector3 = rows[1][0]
		for p: Vector3 in [a,a+Vector3.DOWN*.95,c,c,a+Vector3.DOWN*.95,c+Vector3.DOWN*.95]:
			tool.set_uv(Vector2(p.x+p.z,p.y))
			tool.add_vertex(p)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "BrowFloor"
	node.mesh = tool.commit()
	node.material_override = cement_road(false,Color(.62,.65,.68))
	add_child(node)
	# 계단 맨 위 참과 집 쪽으로 넓어지는 바닥도 같은 빛깔로 덮는다.
	for box: AABB in [AABB(Vector3(137.6,48.6,-201.9),Vector3(3.3,.8,6.4)),AABB(Vector3(124.2,51.6,-186.6),Vector3(9.6,3.1,9.2))]:
		floor_cover(village,box,"BrowApron").material_override = node.material_override

# 닳은 시멘트 단. 가운데가 패고 앞턱 이가 빠졌다.
func brow_steps(top: Array) -> void:
	var steps := WornSteps.new(8070)
	steps.wander = .035
	steps.grime = .85
	var risers := Line.risers()
	for i in risers.size():
		var s: float = risers[i]
		var next := s+Line.GOING if i>=Line.LOW.size() else s+.42
		var left := Line.net(s)-.06
		var right := Line.rim(s)+.10
		if absf(s-Line.TREE.x)<.7:
			right = Line.TREE.y-.10
		var turn := .10 if i<Line.LOW.size() else .06*sin(i*2.3)
		var ends := []
		for q: Array in [[s-turn,right],[s+turn,left],[next-turn,right],[next+turn,left]]:
			var p := Line.spot(q[0],q[1])
			ends.append(Vector2(p.x,-p.z))
		steps.step([ends[0],ends[1]],[ends[2],ends[3]],Line.floor_level(s-.02)-.03,Line.floor_level(s+.02)+.012)
	# 전망 계단의 맨 윗단
	var back_right := Line.spot(.1,1.22)
	var back_left := Line.spot(.1,Line.net(.1)-.04)
	steps.step([Vector2(float(top[3])+.045,float(top[4])-.16),Vector2(float(top[0])+.045,float(top[1])+.02)],[Vector2(back_right.x,-back_right.z),Vector2(back_left.x,-back_left.z)],float(top[2])-.17,float(top[2])+.03)
	var node := MeshInstance3D.new()
	node.name = "BrowSteps"
	node.mesh = steps.mesh()
	node.material_override = worn_skin(Color(.62,.64,.66))
	add_child(node)
	# 바닥을 비스듬히 가르는 낮은 턱
	var last := Vector3.INF
	for i in 9:
		var t := i/8.
		var p := Line.spot(lerpf(14.6,11.4,t),lerpf(-.75,.70,t))+Vector3.UP*.022
		if last!=Vector3.INF:
			span(last,p,.16+.03*sin(i*3.),.03,"s#454543")
		last = p

# --- 비탈 ----------------------------------------------------------------------

func inset_at(y: float) -> float:
	for i in BROW_FACE.size()-1:
		if y<=BROW_FACE[i+1][0] or i==BROW_FACE.size()-2:
			return lerpf(BROW_FACE[i][1],BROW_FACE[i+1][1],(y-BROW_FACE[i][0])/(BROW_FACE[i+1][0]-BROW_FACE[i][0]))
	return 0.

func on_face(s: float,y: float,out: float) -> Vector3:
	var p := Line.spot(s,Line.foot(s)+inset_at(y))
	var tilt := (inset_at(y+.1)-inset_at(y-.1))/.2
	p.y = Line.along(s).y+y
	return p+(-Line.right_of(s)+Vector3.UP*tilt).normalized()*out

# 가로틀의 높이. 길보다 덜 기울어 아래쪽으로 갈수록 한 줄이 더 드러난다.
func rail_height(s: float,k: float) -> float:
	var level := Line.along(FRAME_TO).y+.42-(FRAME_TO-s)*.13+(k-1.)*FRAME_ROW
	return level-Line.along(s).y

# 가로세로로 튀어나온 시멘트 틀. 칸 안은 거칠고, 틀 밑에는 물때가 흐른다.
func grid_slope() -> void:
	var wave := FastNoiseLite.new()
	wave.seed = 700
	wave.frequency = 1.
	const ROWS := 7
	const FIRST := -1
	var wide := (FRAME_TO-FRAME_FROM)/FRAME_COLUMNS
	# 한 칸을 나누는 자리 [칸에서의 위치, 틀 여부]
	var ways := []
	for count in 2:
		var pitch: float = [wide,.70][count]
		var b := FRAME_BEAM/pitch
		ways.append([[-b,1.],[-b+.014/pitch,1.],[0.,1.],[b-.014/pitch,1.],[b,1.],[b+.016/pitch,0.],[b+.034/pitch,0.],[b+.11/pitch,0.],[.30,0.],[.42,0.],[.54,0.],[.66,0.],[.78,0.],[1.-b-.11/pitch,0.],[1.-b-.034/pitch,0.],[1.-b-.016/pitch,0.]])
	var us := []
	for c in FRAME_COLUMNS+1:
		for q: Array in ways[0]:
			if c==FRAME_COLUMNS and float(q[0])>FRAME_BEAM/wide+.001:
				continue
			us.append([c+float(q[0]),q[1]])
	var vs := []
	for r in range(FIRST,ROWS+1):
		for q: Array in ways[1]:
			if r==ROWS and float(q[0])>FRAME_BEAM/.70+.001:
				continue
			vs.append([r+float(q[0]),q[1]])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in vs:
		for u: Array in us:
			var s: float = FRAME_FROM+float(u[0])*wide
			var y := rail_height(s,v[0])+.018*wave.get_noise_2d(s*1.1,float(v[0])*.7)
			var frame := maxf(u[1],v[1])
			var toe := 1.-smoothstep(.20,.27,y)
			var at := on_face(s,y,0.)
			var rough := .012*wave.get_noise_3dv(at*3.)+.005*wave.get_noise_3dv(at*11.)
			var lift := lerpf(rough*1.6,FRAME_PROUD+rough*.6,maxf(frame,toe))
			# 칸 가운데는 배가 조금 부르다.
			if frame<.5:
				var f := Vector2(fposmod(u[0],1.),fposmod(v[0],1.))
				lift += .030*sin(f.x*PI)*sin(f.y*PI)
			var p := on_face(s,y,lift)
			# 물때. 틀 바로 밑이 희고, 그 아래로 검게 흐른다.
			var hang := fposmod(float(v[0]),1.)
			var drip := clampf(.5+1.1*wave.get_noise_3dv(Vector3(s*5.,y*.5,9.)),0.,1.)
			var blot := clampf(.45+.9*wave.get_noise_3dv(at*.8+Vector3.ONE*30.),0.,1.)
			var tone := lerpf(.47,.35,blot)*lerpf(1.,.80,drip*smoothstep(1.,.2,hang)*(1.-frame))
			if frame>.5:
				tone = lerpf(.54,.44,blot)
			elif hang>.72:
				tone = lerpf(tone,.56,.55*smoothstep(.45,.75,drip))
			var hue := Color(tone*.98,tone*.995,tone*.99)
			hue = hue.lerp(Color(.27,.29,.19),.38*smoothstep(.15,.5,wave.get_noise_3dv(at*1.3+Vector3.ONE*60.)))
			tool.set_color(hue)
			tool.set_uv(Vector2(s,y))
			tool.add_vertex(p)
	var across := us.size()
	for j in vs.size()-1:
		for i in across-1:
			var k := j*across+i
			for n: int in [k,k+across,k+1,k+1,k+across,k+across+1]:
				tool.add_index(n)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "BrowGrid"
	node.mesh = tool.commit()
	node.material_override = grit_skin(1.5,1.0,.75,1.1,"worn_cement",.95)
	add_child(node)
	# 칸 밑틀에 쌓인 낙엽. 위쪽 왼편 칸에 많다.
	for r in range(1,ROWS):
		for c in FRAME_COLUMNS:
			var share := clampf(.10+.13*(r-1)+.07*(c-3),0.,1.)
			if dice.randf()>share:
				continue
			for n in int(dice.randf_range(14,34)):
				var s := FRAME_FROM+(c+dice.randf_range(.13,.87))*wide
				var y := rail_height(s,r)+FRAME_BEAM*.8+dice.randf_range(0.,.10)
				sprig(on_face(s,y,.035+dice.randf_range(0.,.04)),Vector3(dice.randf_range(-.4,.4),1.,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.16,.34),BROW_LITTER[n%5])
	# 왼쪽 끝 틀 밖으로 흘러내린 낙엽 띠
	for i in 260:
		var y := dice.randf_range(1.2,4.0)
		var s := FRAME_TO+dice.randf_range(.10,.10+.09*y)
		sprig(on_face(s,y,.10+dice.randf_range(0.,.05)),Vector3(dice.randf_range(-.4,.4),1.,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.18,.38),BROW_LITTER[i%5])
	# 칸 틈에 돋은 잔풀
	for q: Array in [[2,3.1,.24],[4,2.1,.20],[1,1.1,.22],[5,1.12,.20],[3,.12,.18],[3,4.1,.16]]:
		var s := FRAME_FROM+(float(q[0])+.55)*wide
		var at := on_face(s,rail_height(s,q[1])+.10,.10)
		leaf_mass(at,Vector3(q[2],.13,q[2])*.6,16,["7fb04e","94c45c","6a9c42"],.22,.42)

# 격자 양옆의 매끈한 시멘트. 오른쪽은 가로등 뒤로 둥글게 돌고, 왼쪽은 금 간 옹벽이 계단을 따라 오른다.
func smooth_ends() -> void:
	var skin := grit_skin(1.8,.7,.85,1.0,"worn_cement",.95)
	crag("BrowTurn",80,30,func(u: float,v: float) -> Vector3:
		var s := lerpf(-.1,FRAME_FROM+.02,u)
		var tall := lerpf(2.6,4.0,smoothstep(.35,.95,u))
		var y := -.15+v*tall
		# 계단 쪽은 거의 곧은 옹벽이고, 격자에 가까울수록 비탈로 눕는다.
		var steep := on_face(s,y,.03+.10*smoothstep(.75,1.,u))
		var upright := Line.spot(s,Line.foot(s)+.10*v+1.5*maxf(0.,v-.8))
		upright.y = Line.along(s).y+y-.6*maxf(0.,v-.8)
		return upright.lerp(steep,smoothstep(FRAME_FROM-3.1,FRAME_FROM-.6,s)),
		func(u: float,v: float) -> Vector3: return -Line.right_of(lerpf(0.,FRAME_FROM,u))+Vector3.UP*.4*v,7001,Color(.47,.47,.455),.22,true,skin)
	var cement := func(u: float,v: float) -> Vector3:
		var s := lerpf(FRAME_TO,23.5,u)
		var tall := 2.35+.12*sin(s*1.7)-.35*smoothstep(18.7,22.6,s)
		var rise := minf(v/.62,1.)
		var over := maxf(0.,v-.62)/.38
		var back := .22*rise+2.2*over
		# 격자와 맞닿는 데서는 비탈에 맞춰 눕는다.
		var lean := 1.-smoothstep(FRAME_TO,FRAME_TO+1.1,s)
		var y := tall*rise+over*.55
		var p := Line.spot(s,Line.foot(s)+lerpf(back,inset_at(y+over*1.2)-.06,lean))
		p.y = Line.floor_level(s)-.2+y+lean*over*1.2
		return p
	crag("BrowCement",170,34,cement,func(u: float,v: float) -> Vector3: return -Line.right_of(lerpf(FRAME_TO,23.5,u))*(1.-smoothstep(.6,.7,v))+Vector3.UP*.4*smoothstep(.6,.7,v),7002,Color(.55,.555,.54),.12,true,skin)
	# 갈라진 틈과 떨어져 나간 자리
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for run: Array in [[.18,.10,.20,.58],[.30,.05,.27,.34],[.27,.34,.36,.60],[.27,.34,.20,.40],[.44,.12,.50,.55],[.66,.08,.62,.58]]:
		var line := []
		for i in 15:
			var t := i/14.
			var v := lerpf(run[1],run[3],t)
			line.append((cement.call(lerpf(run[0],run[2],t)+.006*sin(i*2.7+float(run[0])*40.),v) as Vector3)-Line.right_of(18.)*.018)
		wire(tool,line,.007)
	var node := MeshInstance3D.new()
	node.name = "BrowCracks"
	node.mesh = tool.commit()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("2b2924")
	black.roughness = 1.
	node.material_override = black
	add_child(node)

# 가로등 뒤에서 계단 왼쪽을 따라 내려가는 시멘트 옹벽. 아래 끝은 LookoutStair의 바위벽과 겹친다.
# 그 위로 나무가 길 쪽으로 쏟아져 비탈이 보이지 않는다.
func corner_bank() -> void:
	var foot_line := []
	for q: Array in [[137.96,196.96,49.3],[138.57,197.98,49.2],[139.01,198.44,49.1],[139.68,198.89,48.95],[140.65,199.71,48.5],[142.15,201.07,47.8],[143.34,202.03,47.3],[144.52,202.74,46.8],[145.41,203.34,46.5]]:
		foot_line.append(Vector3(q[0],q[2]-.25,-float(q[1])))
	var inward := func(u: float) -> Vector3:
		var way := along_line(foot_line,minf(1.,u+.03))-along_line(foot_line,maxf(0.,u-.03))
		return Vector3(way.z,0,-way.x).normalized()
	crag("BrowBank",90,24,func(u: float,v: float) -> Vector3:
		var rise := minf(v/.72,1.)
		var over := maxf(0.,v-.72)/.28
		return along_line(foot_line,u)+Vector3.UP*((2.15+.14*sin(u*14.))*rise+.35*over)+(inward.call(u) as Vector3)*(.12*rise+1.3*over),
		func(u: float,v: float) -> Vector3: return -(inward.call(u) as Vector3)*(1.-smoothstep(.70,.80,v))+Vector3.UP*.4*smoothstep(.70,.80,v),7004,Color(.37,.385,.40),.16,true,grit_skin(1.8,.7,.85,1.0,"worn_cement",.95))
	for i in 150:
		var u := fposmod(i*.618,1.)
		var back := .15+3.6*fposmod((i+.5)/150.*7.,1.)
		var at := along_line(foot_line,u)+(inward.call(u) as Vector3)*back+Vector3.UP*(2.25+.62*back)
		leaf_mass(at,Vector3(.62,.52,.62),36,WOODS if i%3 else BROW_DARK,.7,1.45)
	for i in 34:
		var u := i/33.
		var out := .25+.75*dice.randf()
		leaf_mass(along_line(foot_line,u)-(inward.call(u) as Vector3)*out+Vector3.UP*(2.5+.5*dice.randf()+.45*out),Vector3(.60,.30,.60),34,BROW_WIDE if i%2 else WOODS,.7,1.35)
	for i in 44:
		var u := fposmod(i*.618,1.)
		var at := along_line(foot_line,u)+(inward.call(u) as Vector3)*(1.4+3.2*dice.randf())+Vector3.UP*2.6
		var crown := at+Vector3.UP*dice.randf_range(2.6,5.8)-(inward.call(u) as Vector3)*dice.randf_range(.3,1.5)
		span(at,crown,.10,.10,"2b2a22")
		for k in 4:
			leaf_mass(crown+Vector3(cos(k*1.6+i),.3-.3*k,sin(k*1.6+i))*.95,Vector3(1.1,.75,1.1),46,BROW_DARK if k%2 else WOODS,1.0,1.8)

# 물길 끝의 시멘트 받침과 붉은 주물 가로등
func lamp_foot() -> void:
	var at := Line.spot(Line.LAMP.x,Line.LAMP.y)
	var axes := Basis(Line.right_of(Line.LAMP.x),Vector3.UP,Line.right_of(Line.LAMP.x).cross(Vector3.UP))
	piece(at+Vector3.UP*.08,Vector3(.50,.60,.58),"s#4a4b4b",axes)
	piece(at+axes.z*.30+axes.x*.05+Vector3.UP*.02,Vector3(.24,.22,.03),"15140f",axes)
	piece(at-axes.z*.30+axes.x*.05+Vector3.UP*.02,Vector3(.24,.22,.03),"15140f",axes)
	cast_lamp(at+Vector3.UP*.40,-Line.right_of(Line.LAMP.x)*.36)

# --- 철망 ----------------------------------------------------------------------

# 하늘색이 바랜 마름모 철망. 위 가로대는 붉은 녹이 드러났고 철망은 군데군데 배가 부르다.
func old_net(path: PackedVector3Array) -> void:
	const TALL := 1.12
	const CELL := .076
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("6f9f9f")
	steel.roughness = .62
	var feet := [path[0]]
	for i in range(1,path.size()):
		if path[i].distance_to(feet[-1])>1.75 or i==path.size()-1:
			feet.append(path[i])
	for k in feet.size():
		var p: Vector3 = feet[k]
		piece(p+Vector3.UP*TALL*.5,Vector3(.042,TALL,.042),"m#"+("7fa9a8" if k%3 else "8a5a4c"))
		piece(p+Vector3.UP*.02,Vector3(.16,.07,.16),"s#7b7972")
		if k==0:
			continue
		var a: Vector3 = feet[k-1]
		span(a+Vector3.UP*TALL,p+Vector3.UP*TALL,.046,.040,"m#"+["7d5850","856058","74524c"][k%3])
		span(a+Vector3.UP*.07,p+Vector3.UP*.07,.016,.016,"m#7fa9a8")
		var long := a.distance_to(p)
		var way := (p-a).normalized()
		var side := Vector3(-way.z,0,way.x).normalized()
		var tall := TALL-.09
		var puff := .035*sin(k*2.1)
		var spot := func(q: Vector2) -> Vector3: return a.lerp(p,q.x/long)+Vector3.UP*(.07+q.y)+side*puff*sin(PI*q.x/long)*sin(PI*q.y/tall)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(1,ceili((long+tall)/CELL)):
			var c := i*CELL
			var from := Vector2(maxf(0.,c-tall),minf(c,tall))
			var to := Vector2(minf(c,long),maxf(0.,c-long))
			var one := []
			var two := []
			for j in 5:
				var q := from.lerp(to,j/4.)
				one.append(spot.call(q))
				two.append(spot.call(Vector2(long-q.x,q.y)))
			wire(tool,one,.0018)
			wire(tool,two,.0018)
		var node := MeshInstance3D.new()
		node.name = "BrowNet%d"%k
		node.mesh = tool.commit()
		node.material_override = steel
		node.visibility_range_end = 40.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# --- 바위와 나무 ---------------------------------------------------------------

# 길 바깥으로 흘러내린 맨바위. 풀밭이던 비탈을 한 켜 덮고, 가장자리는 덩굴이 먹어 들어온다.
func rock_below() -> void:
	const DROP := [[0.,.18],[.3,.22],[2.4,.78],[4.4,2.15],[6.2,3.45],[7.6,4.7]]
	var at := func(u: float,v: float) -> Vector3:
		var s := lerpf(.7,16.6,u)
		var out := 7.2*v
		var fall := 0.
		for i in DROP.size()-1:
			if out>=DROP[i][0]:
				fall = lerpf(DROP[i][1],DROP[i+1][1],minf(1.,(out-DROP[i][0])/(DROP[i+1][0]-DROP[i][0])))
		var p := Line.along(s)+Line.right_of(s)*(Line.net(s)-.02-out)
		p.y = Line.floor_level(s)-fall
		return p
	crag("BrowRock",140,58,at,func(_u: float,v: float) -> Vector3: return Vector3(.35,.85,0)*smoothstep(0.,.10,v),7003,Color(.255,.265,.28),.42,false)
	# 계단 난간 밖으로 이어지는 아래쪽
	const NET := [Vector2(138.4,192.7),Vector2(140.,196.),Vector2(141.4,197.6),Vector2(142.8,199.05),Vector2(144.4,200.12),Vector2(146.3,201.),Vector2(148.6,201.66)]
	var low := func(u: float,v: float) -> Vector3:
		# 가운데에서는 위쪽 바위 밑으로 더 들어가 두 장 사이가 벌어지지 않는다.
		var x := lerpf(139.7-1.35*smoothstep(.12,.45,v),148.6,u)-.5*v
		# 난간 밑선(ridge_forks.SEA_BEND 와 계단 끝)을 따라 조금 밖에서 시작한다.
		var rim := 192.2
		for i in NET.size()-1:
			if x>=NET[i].x:
				rim = lerpf(NET[i].y,NET[i+1].y,clampf((x-NET[i].x)/(NET[i+1].x-NET[i].x),0.,1.))
		var north := lerpf(rim-.12,minf(193.4,rim-2.2),v)
		var at_x := clampf((x-138.)/2.,0.,4.99)
		var at_n := clampf((north-192.)/2.,0.,3.99)
		var i := int(at_x)
		var j := int(at_n)
		var y := lerpf(lerpf(BROW_LOW[j][i],BROW_LOW[j][i+1],at_x-i),lerpf(BROW_LOW[j+1][i],BROW_LOW[j+1][i+1],at_x-i),at_n-j)
		return Vector3(x,y+.22+.45*exp(-pow((x-146.6)/1.6,2.)-pow(v/.35,2.))-.55*(1.-smoothstep(.04,.24,v))*(1.-smoothstep(.02,.16,u)),-north)
	crag("BrowRockLow",80,60,low,func(_u: float,v: float) -> Vector3: return Vector3(.3,.85,0)*smoothstep(0.,.06,v),7005,Color(.255,.265,.28),.42,false)
	for i in 40:
		leaf_mass((low.call(dice.randf_range(.2,1.),dice.randf()) as Vector3)+Vector3.UP*.08,Vector3(.42,.16,.42),22,FERN if i%3 else WOODS,.35,.8)
	for i in 150:
		var u := dice.randf()
		var v := 1.-absf(dice.randf()-dice.randf())*(.35+.55*smoothstep(.55,1.,u))
		leaf_mass((at.call(u,v) as Vector3)+Vector3.UP*.08,Vector3(.42,.16,.42),22,FERN if i%3 else WOODS,.35,.8)
	# 집 앞의 우거진 떨기
	for i in 150:
		# 집 모서리(s 15.3)부터는 벽과 철망 사이의 좁은 틈에만 난다.
		var s := dice.randf_range(14.0,18.6)
		var d := Line.net(s)-dice.randf_range(.45,lerpf(2.5,.75,smoothstep(14.6,15.6,s)))
		var p := Line.spot(s,d)+Vector3.UP*dice.randf_range(-.9,lerpf(.25,.50,smoothstep(14.,15.4,s)))
		leaf_mass(p,Vector3(.52,.46,.52),38,BROW_LIGHT if i%2 else BROW_WIDE,.6,1.2)

# 물길 옆에 홀로 선 가는 나무. 큰 잎을 단 가지가 길 위로 늘어진다.
func lane_tree() -> void:
	const BARK := "5d5346"
	var foot := Line.spot(Line.TREE.x,Line.TREE.y)
	var left := -Line.right_of(Line.TREE.x)
	var ahead := (Line.along(Line.TREE.x+.5)-Line.along(Line.TREE.x-.5)).normalized()
	var trunk := [foot+Vector3.DOWN*.1,foot+Vector3.UP*.8+left*.03,foot+Vector3.UP*1.6-left*.04,foot+Vector3.UP*2.5+left*.06,foot+Vector3.UP*3.5+left*.22]
	gear.pipe(trunk,.052,BARK,false)
	gear.pipe([trunk[2],trunk[2]+Vector3.UP*.9-left*.35-ahead*.1,trunk[2]+Vector3.UP*2.1-left*.7],.032,BARK,false)
	# [시작 높이, 옆, 앞뒤, 끝 높이]
	for q: Array in [[2.1,1.5,-.9,2.35],[2.3,1.9,.3,2.75],[2.6,1.2,-1.5,2.7],[3.0,1.6,.9,3.6],[3.3,.5,-1.7,3.7],[2.2,-.9,-1.2,2.3],[2.9,-1.2,.4,3.5],[3.4,.2,1.2,4.4],[3.4,.9,-.3,4.5],[3.2,2.2,-.6,4.0],[3.4,-.8,-.9,4.6],[2.8,1.9,-1.6,3.3],[3.4,1.5,.4,5.0]]:
		var from := foot+Vector3.UP*float(q[0])+left*.06
		var tip := foot+left*float(q[1])+ahead*float(q[2])+Vector3.UP*float(q[3])
		var knee := from.lerp(tip,.5)+Vector3.UP*.28
		gear.pipe([from,knee,tip],.013,BARK,false)
		for i in 150:
			var t := dice.randf_range(.25,1.05)
			var p := from.lerp(knee,t*2.) if t<.5 else knee.lerp(tip,t*2.-1.)
			p += Vector3(dice.randf_range(-.32,.32),dice.randf_range(-.26,.16),dice.randf_range(-.32,.32))
			sprig(p,Vector3(dice.randf_range(-.6,.6),.7,dice.randf_range(-.6,.6)),dice.randf()*TAU,dice.randf_range(.45,.85),BROW_LIGHT[i%5])
	# 밑동의 흙과 낙엽, 잔풀
	bulk_rock(foot+Vector3.DOWN*.10,Vector3(.30,.085,.36),7010,Color(.24,.20,.14),24)
	for i in 60:
		var a := i*2.4
		var r := .34*sqrt(i/60.)
		sprig(foot+Vector3(cos(a)*r,.045,sin(a)*r),Vector3(dice.randf_range(-.3,.3),1.,dice.randf_range(-.3,.3)),dice.randf()*TAU,dice.randf_range(.14,.30),BROW_LITTER[i%5] if i%3 else LAWN[i%5])
	# 계단과 물길 구석에 쓸려 모인 낙엽
	for i in 260:
		var s := dice.randf_range(6.,21.6)
		var near := dice.randf()
		var d := Line.net(s)+.1+.55*near*near if i%3 else Line.rim(s)-.05-.4*near*near
		sprig(Line.spot(s,d)+Vector3.UP*.022,Vector3(dice.randf_range(-.2,.2),1.,dice.randf_range(-.2,.2)),dice.randf()*TAU,dice.randf_range(.12,.26),BROW_LITTER[i%5])

# 비탈 위의 짙은 숲. 옛 풀밭과 돌단이 보이지 않게 겹겹이 채운다.
func brow_wood() -> void:
	var ground := func(s: float,d: float) -> Vector3:
		var p := Line.along(s)+Line.right_of(s)*d
		p.y += .85*(d-.4) if d>1.4 else 0.
		return p
	# 비탈 어깨를 덮은 덩굴과 떨기
	for i in 210:
		var s := -.5+24.1*fposmod(i*.618,1.)
		var framed := s>FRAME_FROM-1.2 and s<FRAME_TO+.6
		var d := Line.foot(s)+(4.25 if framed else 1.0)+dice.randf_range(0.,2.2)
		var p: Vector3 = ground.call(s,d)
		if framed:
			p.y = Line.along(s).y+5.0+(d-Line.foot(s)-4.2)*.85
		leaf_mass(p+Vector3.UP*(.12 if framed else .75),Vector3(.62,.40,.62),36,WOODS if i%3 else BROW_WIDE,.6,1.25)
	# 굽이 모서리. 옛 돌단이 남은 자리라 더 두껍게 덮는다.
	for i in 90:
		var s := -.6+7.8*fposmod(i*.618,1.)
		var d := (2.3 if s<4. else 4.6)+4.2*fposmod((i+.5)/90.*5.,1.)
		var p: Vector3 = ground.call(clampf(s,0.,22.6),d)
		leaf_mass(p+Vector3.UP*(.55+.75*(1.-smoothstep(1.5,4.5,s))),Vector3(.75,.55,.75),40,WOODS if i%3 else BROW_DARK,.7,1.5)
	# 옹벽 너머로 늘어진 덩굴
	for i in 34:
		var s := dice.randf_range(FRAME_TO+1.,23.2)
		var p := Line.spot(s,Line.foot(s)+.28)+Vector3.UP*(2.2-.35*smoothstep(18.7,22.6,s))
		leaf_mass(p,Vector3(.40,.20,.34),24,BROW_DARK if i%2 else WOODS,.5,1.0)
	for i in 74:
		var s := -2.+28.*fposmod(i*.618+.3,1.)
		var d := 5.2+5.6*fposmod((i+.5)/74.*3.,1.)
		var p: Vector3 = ground.call(clampf(s,-.1,23.6),d)
		var tall := dice.randf_range(2.6,5.4)
		var crown := p+Vector3.UP*tall
		var lean := -Line.right_of(clampf(s,0.,22.6))*dice.randf_range(.2,1.1)
		span(p-Vector3.UP*.3,crown+lean*.5,.14,.14,"2b2a22")
		for k in 5:
			var a := k*2.4+i
			var tip := crown+lean+Vector3(1.15*cos(a),.55-.42*k,1.15*sin(a))
			span(crown-Vector3.UP*tall*.35,tip,.05,.05,"2f2e25")
			leaf_mass(tip,Vector3(1.2,.80,1.2),50,BROW_DARK if k%2 else WOODS,1.0,1.9)

	# 길 위로 솟은 숲. 줄기는 보이지 않고 잎 덩이가 층층이 쏟아져 하늘을 가린다.
	for i in 46:
		var s := -1.+26.*fposmod(i*.618+.15,1.)
		var corner := s<7.2
		var d := dice.randf_range(2.,4.2) if corner else dice.randf_range(6.4,8.6)
		var p: Vector3 = ground.call(clampf(s,-.1,23.6),d)
		var tall := dice.randf_range(6.,8.4) if corner else dice.randf_range(4.2,6.6)
		for k in 9:
			var up := (k+.6)/9.
			var a := k*2.4+i
			var reach := 1.5*sqrt(sin(PI*clampf(up,.12,.95)))
			leaf_mass(p+Vector3(cos(a)*reach,tall*up+.4,sin(a)*reach),Vector3(1.05,.60,1.05),46,[BROW_WIDE,WOODS,BROW_DARK][(k+i)%3],.9,1.7)

# --- 흰 골함석 집 ---------------------------------------------------------------

## 지붕마루의 자리(앞면 왼쪽 끝에서)와 높이. 벽 머리는 tools/world/lookout_fork.py 가 여기에 맞춰 낮춘다.
const ROOF_MID := 2.45
const ROOF_PEAK := 56.75
const LANE_FALL := .355
const SEA_FALL := .255

# 비탈 아래 집의 두 면을 흰 세로 골함석으로 두르고, 앞면 창 아래에 주황 기와 눈썹지붕을 단다.
func tin_house() -> void:
	const TIN := "ccd3da"
	var corner := Vector3(133.82,0,-182.32)
	var gable_end := Vector3(136.95,0,-178.55)
	var back_end := Vector3(124.29,0,-173.63)
	var skin := ribbed_skin(TIN,.105,.55,.0,.6,.25)
	var age := func(x: float,_r: int) -> float: return .12+.08*sin(x*3.1)
	# 앞면(박공). x는 오른쪽 모서리에서 왼쪽으로
	var u := gable_end.direction_to(corner)
	var out := u.cross(Vector3.UP).normalized()
	if out.dot(Vector3(.77,0,-.64))<0.:
		out = -out
	var wide := gable_end.distance_to(corner)
	var face := Transform3D(Basis(u,Vector3.UP,out),gable_end+out*.17)
	if face.basis.determinant()<0.:
		u = -u
		face = Transform3D(Basis(u,Vector3.UP,out),corner+out*.17)
	var hole := Rect2(1.18,53.90,1.34,.90)
	ribbed(face,PackedVector2Array([Vector2(-.06,50.75),Vector2(wide+.06,50.75),Vector2(wide+.06,55.80),Vector2(ROOF_MID,56.67),Vector2(-.06,55.78)]),[50.75,53.4],skin,age,"BrowTinGable",[hole],.105,.011)
	# 옆면
	var u2 := back_end.direction_to(corner)
	var out2 := u2.cross(Vector3.UP).normalized()
	if out2.dot(Vector3(-.67,0,-.74))<0.:
		out2 = -out2
	var long := back_end.distance_to(corner)
	var from := back_end
	if Basis(u2,Vector3.UP,out2).determinant()<0.:
		u2 = -u2
		from = corner
	# 위 갈림길에서 보이는 창 두 짝은 남긴다. 모서리에서 잰 거리다(Hill.gd fan_window).
	var holes := []
	for q: Array in [[7.20,54.46,1.73,1.18],[10.87,54.86,.83,.68]]:
		var x: float = q[0] if from==corner else long-float(q[0])-float(q[2])
		holes.append(Rect2(x,q[1],q[2],q[3]))
	ribbed(Transform3D(Basis(u2,Vector3.UP,out2),from+out2*.05),box_poly(-.05,50.75,long+.05,55.80),[50.75,53.4],skin,age,"BrowTinSide",holes,.105,.011)
	piece(corner+out*.13+out2*.04+Vector3.UP*53.28,Vector3(.10,5.06,.10),"m#c4c6c3",face.basis)
	# 창과 검은 난간
	var spot := func(x: float,y: float,z: float) -> Vector3: return face*Vector3(x,y,z)
	var axes := face.basis
	var mid := hole.get_center()
	piece(spot.call(mid.x,mid.y,-.03),Vector3(hole.size.x,hole.size.y,.02),"m#36424a",axes)
	for x: float in [hole.position.x,mid.x-.02,mid.x+.03,hole.end.x]:
		piece(spot.call(x,mid.y,.012),Vector3(.045,hole.size.y+.05,.05),"m#4a4c4c",axes)
	for y: float in [hole.position.y,hole.end.y]:
		piece(spot.call(mid.x,y,.012),Vector3(hole.size.x+.05,.045,.06),"m#4a4c4c",axes)
	piece(spot.call(2.05,hole.end.y+.14,.20),Vector3(2.3,.035,.46),"5c4b40",axes*Basis(Vector3.RIGHT,.22))
	for y: float in [.06,.34]:
		piece(spot.call(mid.x,hole.position.y+y,.22),Vector3(hole.size.x+.14,.026,.026),"m#2f2c2b",axes)
	for k in 3:
		piece(spot.call(hole.position.x-.05+(hole.size.x+.1)*k/2.,hole.position.y+.19,.22),Vector3(.016,.30,.016),"m#2f2c2b",axes)
	for x: float in [hole.position.x-.05,hole.end.x+.05]:
		piece(spot.call(x,hole.position.y+.20,.11),Vector3(.026,.026,.24),"m#2f2c2b",axes)
	# 주황 기와 눈썹지붕
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 오른쪽 모서리까지 가지 않고 한 걸음 못 미쳐 끝난다.
	var down := (out*.945-Vector3.UP*.33).normalized()
	var edge := func(z: float) -> float: return 53.46-z*.33/.945
	pantiles(tool,spot.call(.25,53.46,.0),u,down,3.83,1.30,4,PackedVector2Array(),Color(.80,.37,.135),.6)
	tiled(tool,"BrowOrangeTiles",.8)
	span(spot.call(.25,53.50,.04),spot.call(4.08,53.50,.04),.16,.12,"a9502b")
	span(spot.call(.27,edge.call(1.2)-.07,1.2),spot.call(4.06,edge.call(1.2)-.07,1.2),.05,.10,"d2cfc6")
	for n in 8:
		var x := .29+3.75*n/7.
		span(spot.call(x,edge.call(.02)-.07,.02),spot.call(x,edge.call(1.18)-.07,1.18),.045,.06,"4a3a30")
	# 그 옆 모서리에 덧댄 낮은 함석
	piece(spot.call(4.52,53.06,.27),Vector3(.90,.03,.56),"6d4032",axes*Basis(Vector3.RIGHT,.30))
	span(spot.call(4.08,52.96,.54),spot.call(4.97,52.96,.54),.04,.07,"54443a")
	tin_roof(gable_end,-u2 if from==back_end else u2,out2,long)

# 주황 기와 맞배지붕. 앞면 박공은 두 쪽이 같고, 뒤로 넓어지는 바다 쪽은 조금 더 눕는다.
func tin_roof(from: Vector3,back: Vector3,lane: Vector3,long: float) -> void:
	var at := func(s: float,l: float,y: float) -> Vector3: return from+lane*s+back*l+Vector3.UP*y
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [방향, 기울기, 벽에서 내민 끝, 앞, 뒤]
	for q: Array in [[1.,LANE_FALL,5.32,-.38,long+.35],[-1.,LANE_FALL,-.42,-.38,.62],[-1.,SEA_FALL,-1.50,.62,long+.35]]:
		var run := absf(float(q[2])-ROOF_MID)
		var fall: float = q[1]
		var down := (lane*float(q[0])-Vector3.UP*fall).normalized()
		var deep := run*sqrt(1.+fall*fall)
		var far: float = q[4]-q[3]
		pantiles(tool,at.call(ROOF_MID,q[3],ROOF_PEAK),back,down,far,deep,4,PackedVector2Array(),Color(.80,.37,.135),.6)
		var up := down.cross(back).normalized()
		if up.y<0.:
			up = -up
		var middle: Vector3 = at.call((ROOF_MID+float(q[2]))*.5,(q[3]+q[4])*.5,ROOF_PEAK-run*fall*.5)
		piece(middle-up*.045,Vector3(far,.05,deep),"5b4a3e",Basis(back,up,back.cross(up)))
		var low := ROOF_PEAK-run*fall
		span(at.call(q[2],q[3],low-.07),at.call(q[2],q[4],low-.07),.05,.11,"54443a")
		for l: float in ([q[3],q[4]] if far>2. else [q[3]]):
			span(at.call(ROOF_MID,l,ROOF_PEAK-.07),at.call(q[2],l,low-.07),.05,.17,"54443a")
	tiled(tool,"BrowTinRoof",.8)
	# 지붕마루와 앞뒤 끝의 막음 기와
	span(at.call(ROOF_MID,-.40,ROOF_PEAK+.06),at.call(ROOF_MID,long+.37,ROOF_PEAK+.06),.20,.13,"a04a28")
	for l: float in [-.40,long+.37]:
		piece(at.call(ROOF_MID,l,ROOF_PEAK+.12),Vector3(.10,.20,.24),"94442a",Basis(back,Vector3.UP,back.cross(Vector3.UP)))
