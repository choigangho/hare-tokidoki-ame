extends "res://world/districts/west/SchoolStair.gd"
## 전망 계단 갈림과 그 아래 석축 모서리. N060·N067 사진에서 읽었다.
## 계단 자리와 단 높이는 hill.json의 LN023·LN036·ridge_forks에서 온다. 나무 뒤 바위의 깊이는 추정이다.
## 석축 줄은 SchoolFork.buttress의 받침과 같다. 북쪽으로 가며 오른쪽이 길이다.
const CORNER := [Vector2(163.78,190.76),Vector2(164.78,191.65),Vector2(165.60,192.86),Vector2(166.20,193.55),Vector2(165.43,195.58),Vector2(164.65,197.06)]
const CORNER_LOW := [35.80,35.30,34.20,33.55,34.30,35.20]
## 제본소 뒤로 오르는 샛계단. 위에서 아래로 [길 쪽 끝, 석축 쪽 끝]
const SIDE_STEPS := [[164.206,191.177,164.907,189.665],[164.593,191.522,165.341,189.884],[164.871,191.827,165.682,190.056],[165.080,192.124,166.030,190.128],
	[165.258,192.376,166.335,190.140],[165.447,192.645,166.612,190.150],[165.590,192.944,166.861,190.160],[165.830,192.998,167.121,190.170],
	[166.164,192.825,167.456,190.031],[166.498,192.644,167.762,189.983],[166.824,192.501,167.817,190.446],[167.213,192.261,167.824,190.964],[167.547,192.124,167.883,191.390]]
const FERN := ["6f9a48","86b055","5c8640","9cc06a","4f7838"]
const WOODS := ["35562a","446a33","2b4a22","517a3c","3d612c"]
const RUST_PINK := "96605a"
const Landing := preload("res://world/districts/west/SchoolLanding.gd")

var view_lips := []

func build_top(hill: HareHill,village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 60
	wall = Transform3D.IDENTITY
	gear = HareStreetProps.new()
	gear.name = "LookoutGear"
	add_child(gear)
	old_steps(hill.fork_flight.lips)
	corner_wall()
	view_steps(hill.view_flight.lips)
	fork_floor_skin(village)
	view_lips = hill.view_flight.lips
	rock_face(view_lips)
	yellow_gable()
	retile(village,PackedVector2Array([Vector2(165.9,193.7),Vector2(162.3,190.6),Vector2(154.1,199.5),Vector2(156.7,201.6),Vector2(158.1,200.1),Vector2(160.3,202.2)]),38.,"LookoutTilesLow",Color(.33,.37,.43))
	retile(village,PackedVector2Array([Vector2(163.8,208.8),Vector2(164.1,205.6),Vector2(167.4,202.8),Vector2(172.4,208.0),Vector2(172.3,215.5),Vector2(167.6,213.1)]),37.,"LookoutTilesHigh",Color(.30,.335,.39))
	for side: float in [-1.,1.]:
		var top: Transform3D = Landing.gable_face()
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var luck := RandomNumberGenerator.new()
		luck.seed = 70+int(side)
		var q := [Vector3.ZERO,Vector3(side*2.16,-1.11,0),Vector3(side*2.16,-1.11,3.1),Vector3(0,0,3.1)].map(func(v: Vector3) -> Vector3: return top*v)
		var n: Vector3 = (q[1]-q[0]).cross(q[2]-q[0]).normalized()
		tile_plane(tool,n if n.y>0. else -n,[[q[0],q[1],q[2]],[q[0],q[2],q[3]]],luck,Color(.33,.37,.43))
		tool.generate_normals()
		tiled(tool,"LookoutGableTiles",.56)
	asphalt_patch()
	cables()
	rock_steps()
	round_rock()
	deep_wood()
	path_edges(hill.view_rail)
	landing_curb()
	cast_lamp(Landing.LAMP)
	# 전봇대에 붙은 좁은 밤색 표지와 그 위의 낡은 흰 딱지
	for q: Array in [[1.02,.34,.10,"7d4a38"],[1.62,.13,.09,"c9cbca"]]:
		piece(Landing.POST+Vector3(-.055,q[0],.112),Vector3(q[2],q[1],.012),q[3],Basis(Vector3.UP,-.45))
	drain(hill.view_drain)
	rough_edges(hill.get_meta("rough_edges",[]))
	board_sign()
	net_run(hill.view_net)
	rusty_loft()
	finish_tubes(tubes,14)
	finish_sprigs("LookoutLeaves")
	gear.finish()
	close("LookoutStair_")

# 윗참에서 석축 모서리까지 이어지는 큰 계단과, 석축 옆으로 갈라지는 샛계단
func old_steps(lips: Array) -> void:
	stone_flight(lips,levels_of(lips,33.55),1,.40,["767b78","6a706c","82857f","616763","7b7d76"],"LookoutFlight",2301)
	var side := []
	for i in SIDE_STEPS.size():
		var q: Array = SIDE_STEPS[i]
		var y := 35.87-i*2.37/14.
		var along := Vector2(q[2]-q[0],q[3]-q[1]).normalized()
		var up := Vector2(along.y,-along.x)
		if up.x>0.:
			up = -up
		side.append([q[0],q[1],y,q[2],q[3],y,up.x,up.y])
	stone_flight(side,levels_of(side,33.67),1,.12,["6d6f73","616367","797a7d","595b5f"],"LookoutSide",7401)
	# 돌 틈의 잔풀. 석축 밑과 난간 쪽 구석에만 돋는다.
	for set_of: Array in [lips,side]:
		var ends := ends_of(set_of)
		for i in range(2,set_of.size()):
			for k: int in [0,1]:
				if dice.randf()<.55:
					continue
				var p: Vector2 = (ends[i-1][k] as Vector2).lerp(ends[i-1][1-k],dice.randf_range(.02,.06))
				for n in dice.randi_range(2,6):
					sprig(Vector3(p.x+dice.randf_range(-.07,.07),float(set_of[i][2])+.02,-p.y+dice.randf_range(-.05,.05)),Vector3(dice.randf_range(-.5,.5),dice.randf_range(.5,1.),dice.randf_range(-.5,.5)),dice.randf_range(-.8,.8),dice.randf_range(.16,.42),LAWN[n%5])

# 크기가 제각각인 누런 돌을 흰 모르타르로 메운 석축. 모서리에는 길게 다듬은 돌이 물린다.
func corner_wall() -> void:
	var line := shift(CORNER,.115)
	var tops := CORNER.map(func(_p: Vector2) -> float: return 37.03)
	var face := CarvedWall.new(line,CORNER_LOW,tops,-1.,.06,6731,.25)
	face.tones = ["d9d0b8","c9b78f","cfc6ae","bfb292","cdc2a6","bdb9ad","d8d3c4","b8a987","c8c5ba"]
	face.mud = Color(.92,.90,.85)
	face.roundness = .55
	face.mortar = .9
	face.shade = Vector2(.80,1.06)
	face.drip = .22
	face.sway = Vector2(.05,2.2)
	face.quoin = Vector3(.44,.62,.40)
	face.rubble(.33,.225,[],.017,.036)
	face.backing()
	face_up(face,"LookoutCornerStones")
	stone_skin("LookoutCornerStones")
	# 석축 위 윗집 툇마루의 검게 바랜 널. 밑돌보다 조금 물러나 선다.
	var back := shift(CORNER,-.02)
	const WOOD := ["3d3530","463c35","352e2a","4e443b","3a332f"]
	for i in range(2,back.size()):
		var a: Vector2 = back[i-1]
		var c: Vector2 = back[i]
		var n := maxi(1,roundi(a.distance_to(c)/.155))
		var turn := Basis(Vector3.UP,atan2(c.y-a.y,c.x-a.x))
		for k in n:
			var q := a.lerp(c,(k+.5)/n)
			var tall := .92+dice.randf_range(-.008,.008)
			board(Transform3D(turn,Vector3(q.x,37.10+tall*.5,-q.y)),Vector3(a.distance_to(c)/n-.006,tall,.028),"w#"+WOOD[dice.randi()%5])
		for h: float in [37.10,38.03]:
			span(Vector3(a.x,h,-a.y),Vector3(c.x,h,-c.y),.075,.07,"332c28")

# 전망대로 오르는 닳은 시멘트 계단. 사진에서는 검게 물들고 모서리만 희다.
func view_steps(lips: Array) -> void:
	var steps := WornSteps.new(3660)
	steps.wander = .025
	steps.grime = .85
	var ends := ends_of(lips,.05)
	for i in range(1,lips.size()):
		steps.step(ends[i],ends[i-1],lips[i+1][2] if i<lips.size()-1 else 41.02,lips[i][2])
	var node := MeshInstance3D.new()
	node.name = "LookoutViewSteps"
	node.mesh = steps.mesh()
	var skin := grit_skin(1.3,.42,.06,.45,"worn_cement",.42)
	skin.set_shader_parameter("tint",Color(.62,.63,.65))
	node.material_override = skin
	add_child(node)

# 난간 밑동을 받친 거친 돌턱. 돌마다 길이와 높이가 조금씩 다르고 사이가 패였다.
func rough_edges(paths: Array) -> void:
	for n in paths.size():
		var line: Array = Array(paths[n])
		var long := 0.
		for i in line.size()-1:
			long += (line[i] as Vector3).distance_to(line[i+1])
		var wave := FastNoiseLite.new()
		wave.seed = 6700+n
		wave.frequency = 1.
		crag("LookoutRoughEdge%d"%n,maxi(8,roundi(long/.05)),16,func(u: float,v: float) -> Vector3:
			var p := along_line(line,u)
			var way := along_line(line,minf(1.,u+.02))-along_line(line,maxf(0.,u-.02))
			var right := Vector3(-way.z,0,way.x).normalized()
			var s := u*long/.46
			var seam := smoothstep(0.,.10,absf(s-roundf(s)))
			var tall := (.055+.05*wave.get_noise_1d(floorf(s+.5)*7.3))*seam-.03*(1.-seam)
			var a := v*PI
			return p+right*cos(a)*(.115+.012*seam)+Vector3.UP*(tall if v>.2 and v<.8 else lerpf(-.42,tall,minf(v,1.-v)/.2)),
		func(_u: float,v: float) -> Vector3: return Vector3.UP,6700+n,Color(.33,.33,.31),.16,false,grit_skin(1.3,.9,.2,1.2,"granite",.7))

# 갈림의 층계참은 골재가 드러난 시멘트 하나로 잇고, 북쪽 길은 흙이다.
func fork_floor_skin(village: Node3D) -> void:
	var landing := floor_cover(village,AABB(Vector3(157.5,40.55,-207.75),Vector3(7,1.2,5.65)),"LookoutLanding",func(v: Vector3) -> bool: return (v.z<-203.2 or v.x<160.4) and v.z>-208.1)
	landing.material_override = cement_road(false,Color(.57,.60,.62))
	var path := floor_cover(village,AABB(Vector3(156.5,40.9,-227.),Vector3(12,2.6,19.25)),"LookoutPath",func(v: Vector3) -> bool: return v.z<-209.4 or v.x>160.35,-.05)
	path.material_override = HareScans.skin("dirt_path",2.,"8e8f92") if HareScans.ready(["dirt_path"]) else tinted(Color(.56,.49,.40),0.)
	if path.material_override is StandardMaterial3D:
		path.material_override.uv1_triplanar = true
		path.material_override.uv1_world_triplanar = true
		path.material_override.uv1_scale = Vector3.ONE/2.
		path.material_override.normal_scale = 1.5

# 점들을 거리에 맞춰 잇는 부드러운 줄
func along_line(points: Array,t: float) -> Vector3:
	var k := t*(points.size()-1)
	var i := clampi(floori(k),0,points.size()-2)
	return (points[i] as Vector3).cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],k-i)

# 계단 오른쪽은 물자국이 흐른 한 덩어리 바위벽이고, 왼쪽은 아래 지붕까지 비스듬히 흘러내린 너럭바위다.
func rock_face(lips: Array) -> void:
	const STONE := Color(.455,.47,.485)
	blots = [[Vector3(157.05,43.15,-206.3),.34,Color(.47,.40,.27)],[Vector3(157.55,42.95,-206.5),.20,Color(.48,.38,.18)],[Vector3(156.5,43.75,-206.3),.30,Color(.54,.55,.53)]]
	# 구운 축대의 앞면을 한 뼘 앞에서 덮는다. [동서, 남북, 바닥 높이]
	var foot := [Vector3(157.1,41.9,-211.4),Vector3(157.5,41.6,-210.),Vector3(157.85,41.2,-208.6),Vector3(158.12,40.9,-207.5),Vector3(157.92,40.83,-206.85),Vector3(157.68,40.88,-206.38)]
	for i in range(lips.size()-2,8,-2):
		# 맨 아래 몇 단은 안내판보다 동쪽이라, 넣으면 벽이 되돌아 꺾인다.
		var at := north_end(lips[i],.03)-Vector3.UP*.12
		if at.x<157.8:
			foot.append(at)
	var tall := func(u: float) -> float: return lerpf(1.1,2.75,smoothstep(.06,.34,u))*(1.+.10*sin(u*21.))-.5*smoothstep(.6,1.,u)
	var inward := func(u: float) -> Vector3:
		var way := along_line(foot,minf(1.,u+.02))-along_line(foot,maxf(0.,u-.02))
		var n := Vector3(-way.z,0,way.x).normalized()
		return n if n.dot(Vector3(-.5,0,-1))>0. else -n
	crag("LookoutCliff",150,26,func(u: float,v: float) -> Vector3:
		var h: float = tall.call(u)
		# 위로 갈수록 뒤로 눕고 꼭대기는 비탈로 넘어간다.
		var rise := minf(v/.74,1.)
		var over := maxf(0.,v-.74)/.26
		var back := .03*rise+.10*rise*rise+over*1.9
		return along_line(foot,u)+Vector3.UP*(h*rise+over*.35-1.1*smoothstep(.75,1.,over))+inward.call(u)*back,
		func(u: float,v: float) -> Vector3: return -(inward.call(u) as Vector3)*(1.-smoothstep(.70,.85,v))+Vector3.UP*.5*smoothstep(.70,.85,v),6010,STONE,.50,true)
	blots = []
	# 왼쪽 너럭바위. 철망 턱에서 아랫집 지붕까지 한 장으로 흘러내리고, 아래 끝은 참 모서리에서 둥글게 끝난다.
	var edge := [Vector3(160.18,40.80,-203.86),Vector3(159.75,40.98,-203.70),Vector3(159.30,41.12,-203.62)]
	for i in range(45,15,-3):
		var lip: Array = lips[i]
		var end := 1 if float(lip[4])>float(lip[1]) else 4
		edge.append(Vector3(lip[end-1],lip[2]+.0,-float(lip[end])-.02))
	var drop := func(s: float) -> float: return .05*s+.11*s*s+1.5*pow(maxf(0.,s-1.75),1.5)
	crag("LookoutSlab",150,34,func(u: float,v: float) -> Vector3:
		var p := along_line(edge,u)
		var s := 2.9*v
		return p+Vector3(-.16*s,-float(drop.call(s)),s),
		func(_u: float,v: float) -> Vector3: return Vector3(0,.8,.4)*smoothstep(0.,.12,v),6080,Color(.36,.365,.36),.42,false,grit_skin(1.4,1.25,.75,1.5,"granite",.95))
	# 바위 위에서 쏟아지는 잎과 그 뒤로 빽빽한 숲
	for i in 64:
		var u := i/63.
		var top: Vector3 = along_line(foot,u)+Vector3.UP*float(tall.call(u))+(inward.call(u) as Vector3)*.45
		leaf_mass(top+Vector3(dice.randf_range(-.2,.2),.12,0),Vector3(.38,.28,.34),24,FERN,.4,.8)
		if dice.randf()<.45:
			var fall := dice.randf_range(.35,.95)
			leaf_mass(top-(inward.call(u) as Vector3)*.38-Vector3.UP*fall*.55,Vector3(.16,fall*.6,.12),int(26*fall)+8,FERN,.3,.6)
		for k in 3:
			var at := top+(inward.call(u) as Vector3)*(.9+.95*k)+Vector3(dice.randf_range(-.3,.3),.55+.62*k+dice.randf_range(-.2,.35),0)
			leaf_mass(at,Vector3(.62,.60,.60),34,WOODS,.8,1.5)
	for i in 26:
		var u := dice.randf()
		var v := dice.randf_range(.25,1.)
		var p := along_line(edge,u)+Vector3(-.46*v,.02-float(drop.call(2.9*v)),2.9*v)
		leaf_mass(p,Vector3(.24,.10,.20),12,FERN,.25,.5)

func north_end(lip: Array,out: float) -> Vector3:
	var end := 0 if float(lip[1])>float(lip[4]) else 3
	return Vector3(lip[end],lip[2],-float(lip[end+1])-out)

# 바위벽과 흙길 위 비탈을 덮은 늘푸른 숲. 겹겹이 뭉친 잎으로 풀밭과 하늘이 새지 않게 한다.
# 비탈 높이는 구운 땅에서 6 m 간격으로 읽어 옮겼고, 나무 자리와 키는 추정이다.
const SHADE := ["213a1c","2b4a22","35562a","1c3218","3d612c"]
const SLOPE_FROM := Vector2(126,198)
const SLOPE := [
	[60.0,55.0,50.0,47.0,41.0,40.0,39.0,38.0,36.0],
	[61.0,58.0,52.0,48.0,46.0,44.0,41.0,38.6,36.0],
	[62.0,58.2,55.0,52.6,49.8,46.5,41.3,38.6,36.0],
	[63.3,60.1,56.5,52.0,48.6,44.8,41.2,38.6,36.0],
	[64.8,60.8,56.1,52.2,49.0,46.1,41.3,39.6,37.0],
	[64.8,60.9,58.1,53.5,50.2,47.2,43.1,40.6,38.0],
	[67.0,63.0,59.5,55.6,52.5,49.2,46.6,42.4,40.0],
	[72.0,67.0,61.6,58.0,54.0,50.4,48.4,45.9,42.0],
	[72.0,67.0,63.5,61.2,56.0,53.8,51.5,48.5,44.3],
	[74.0,71.0,66.3,62.3,59.1,56.6,54.6,50.3,47.3]]

func slope_height(x: float,north: float) -> float:
	var at := (Vector2(x,north)-SLOPE_FROM)/6.
	var i := clampi(floori(at.x),0,SLOPE[0].size()-2)
	var j := clampi(floori(at.y),0,SLOPE.size()-2)
	var u := clampf(at.x-i,0,1)
	return lerpf(lerpf(SLOPE[j][i],SLOPE[j][i+1],u),lerpf(SLOPE[j+1][i],SLOPE[j+1][i+1],u),clampf(at.y-j,0,1))

func deep_wood() -> void:
	# [서쪽 끝, 남쪽 끝, 폭, 깊이, 나무 수, 덤불 수]
	for plot: Array in [[139.5,208.8,17.4,13.4,46,90],[149.5,206.9,7.2,5.2,22,44],[150.5,209.5,6.4,14.,44,60],[147.,221.,14.,13.,40,40],[126.5,207.0,13.,14.,26,30],[125.,196.,5.5,11.,14,16],[131.,203.6,7.,4.,9,10],[141.,223.,30.,30.,120,130]]:
		for i in plot[4]:
			var spot := seat(plot,i,.2)
			if clear_of_lane(spot):
				evergreen(spot,i)
		for i in plot[5]:
			var spot := seat(plot,i,.63)
			if clear_of_lane(spot):
				leaf_mass(Vector3(spot.x,slope_height(spot.x,spot.y)+.35,-spot.y),Vector3(.85,.5,.85),24,SHADE,.7,1.4)

func seat(plot: Array,i: int,shift: float) -> Vector2:
	return Vector2(plot[0]+plot[2]*fposmod(i*.618+shift,1.),plot[1]+plot[3]*fposmod((i+.5)/float(plot[4])+shift,1.))

# 흙길과 그 끝의 윗길, 길 동쪽 집들 자리는 비운다.
func clear_of_lane(spot: Vector2) -> bool:
	if spot.y<222.:
		return spot.x<157.
	return spot.x<157.+maxf(0,spot.y-224.)*.55

func evergreen(spot: Vector2,i: int) -> void:
	var tall := dice.randf_range(2.4,5.6)+(1.6 if spot.x>150. and spot.y>211. else 0.)
	var foot := Vector3(spot.x,slope_height(spot.x,spot.y)-.3,-spot.y)
	var crown := foot+Vector3.UP*(tall+.3)
	var lean := Vector3(dice.randf_range(-.5,.6),0,dice.randf_range(-.2,.6))
	span(foot,crown+lean*.6,.13,.13,"3f362b")
	for k in 4:
		var a := k*2.4+i
		var at := crown+lean+Vector3(1.05*cos(a),-.35*k+.5,1.05*sin(a))
		span(crown-Vector3.UP*tall*.35,at,.05,.05,"463b2f")
		leaf_mass(at,Vector3(1.15,.78,1.15),46,SHADE if k%2 else WOODS,1.0,1.9)

# N060 0·45도. 흙길 왼쪽에서 배를 내민 큰 둥근 바위
func round_rock() -> void:
	bulk_rock(Vector3(156.85,41.35,-209.6),Vector3(1.15,1.45,1.6),6060,Color(.33,.34,.355),60)
	bulk_rock(Vector3(157.45,41.55,-211.5),Vector3(.72,.80,.80),6061,Color(.32,.33,.34),36)
	for i in 30:
		var a := i*2.4
		var out := sqrt(i/30.)
		leaf_mass(Vector3(156.4+1.2*out*cos(a),43.2+.25*sin(i*1.7),-210.2+1.9*out*sin(a)),Vector3(.36,.30,.36),26,FERN,.4,.85)
	# 돌계단 왼쪽 비탈을 덮은 덩굴
	for i in 60:
		var t := fposmod(i*.618,1.)
		var up := (i%5)*.24
		leaf_mass(Vector3(158.0-.30*up,41.25+.95*t+up,-207.1-2.7*t),Vector3(.24,.24,.30),22,WOODS if i%3 else FERN,.45,.95)
	# 흙길 가의 풀
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 900:
		var north := dice.randf_range(208.9,222.)
		var left := i%2==0
		var x := (158.75 if left else 161.0)+(north-209.)*(.03 if left else -.05)+dice.randf_range(-.25,.25)+(.0 if north<214. else (north-214.)*.10)
		var y: float = level_of.call(Vector2(x,-north))
		if is_finite(y) and absf(y-42.)<1.3:
			tuft(blades,Vector3(x,y,-north),dice.randf_range(.10,.32),0.)
	blade_mesh(blades,"LookoutPathGrass")

# 돌계단이 끝난 뒤 흙길 가의 무릎 높이 흰 울타리와 삭은 함석. 참의 쇠 난간은 landing_curb가 놓는다.
func path_edges(points: Array) -> void:
	var line := []
	for row: Array in points:
		line.append(Vector3(row[0],row[2],-row[1]))
	var low := line.filter(func(v: Vector3) -> bool: return v.z<=-211.)
	for i in low.size():
		if i<low.size()-1:
			for h: float in [.22,.46]:
				span(low[i]+Vector3.UP*h,low[i+1]+Vector3.UP*h,.018,.028,"a5a399")
			var bays := maxi(1,roundi((low[i] as Vector3).distance_to(low[i+1])/.55))
			for k in bays:
				var p: Vector3 = (low[i] as Vector3).lerp(low[i+1],float(k)/bays)
				b(p.x,p.y+.26,p.z,.034,.56,.034,"9d9b91")
	# 울타리 바깥의 녹슨 함석. 두 장마다 높이가 다르다.
	for i in low.size()-1:
		var a: Vector3 = low[i]
		var c: Vector3 = low[i+1]
		if a.z>-211.8 or a.z<-222.:
			continue
		var flat := Vector3(c.x-a.x,0,c.z-a.z)
		var u := flat.normalized()
		var out := u.cross(Vector3.UP)*.42
		var pose := Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(a.x,0,a.z)+out)
		var top := maxf(a.y,c.y)+.95+.16*sin(i*2.1)
		ribbed(pose,PackedVector2Array([Vector2(0,a.y-.25),Vector2(flat.length()+.02,c.y-.25),Vector2(flat.length()+.02,top),Vector2(0,top)]),[minf(a.y,c.y)-.3],
			ribbed_skin("b9b6ad" if i%4==1 else "8a4632",.076,.75,.1,1.,.6),func(x: float,_r: int) -> float: return .66+.25*sin(x*3.1+i),"LookoutTin%d"%i)

# 바위와 비탈 사이로 오르는 돌계단. 구운 단의 높이를 그대로 쓰고 폭만 사진처럼 좁힌다.
const ROCK_STEPS := [[158.2,207.05,41.21,159.62,207.38],[158.2,207.52,41.38,159.62,207.82],[158.2,208.0,41.54,159.62,208.26],[158.2,208.48,41.71,159.6,208.7],[158.2,208.94,41.88,159.58,209.1]]
func rock_steps() -> void:
	var steps := WornSteps.new(6200)
	steps.wander = .055
	steps.grime = .55
	var ends := []
	for q: Array in ROCK_STEPS+[[158.2,209.42,42.,159.58,209.52]]:
		var a := Vector2(q[0],q[1])
		var c := Vector2(q[3],q[4])
		# 바위 밑으로 조금 들어가게 끊는다.
		ends.append([c,a])
	for i in ROCK_STEPS.size():
		steps.step(ends[i],ends[i+1],ROCK_STEPS[i-1][2] if i else 41.02,ROCK_STEPS[i][2]+.012)
	var node := MeshInstance3D.new()
	node.name = "LookoutRockSteps"
	node.mesh = steps.mesh()
	node.material_override = worn_skin(Color(.60,.61,.62))
	add_child(node)
	# 계단을 오른쪽에서 누르고 앉은 길쭉한 바위와 발치의 잔돌
	low_dome(Vector3(160.5,41.0,-209.65),Vector3(1.05,1.72,1.95),6070)
	for i in 5:
		bulk_rock(Vector3(158.18+.04*sin(i*2.),41.30+.17*i,-207.35-.47*i),Vector3(.16,.20,.27),6075+i,Color(.35,.36,.37),20)
	for i in 34:
		var a := i*2.4
		var out := sqrt(i/34.)
		leaf_mass(Vector3(160.9+.8*out*cos(a),41.05+.30*absf(sin(i*1.7)),-207.75+.5*out*sin(a)),Vector3(.26,.22,.26),18,FERN,.35,.7)
	for i in 14:
		leaf_mass(Vector3(158.05-.1*sin(i*3.),41.5+.19*(i%7),-207.2-.2*i),Vector3(.20,.26,.22),20,FERN,.35,.7)

# 참 북쪽을 두르는 낮은 시멘트 턱과 그 위의 바랜 붉은 난간
func landing_curb() -> void:
	var line: Array = Landing.CURB
	sweep(shift(line,0.),41.02,[[-.10,-.35],[-.10,.15],[-.085,.175],[.085,.175],[.10,.15],[.10,-.02]],worn_skin(Color(.66,.67,.68)),"LookoutCurb",Color(.60,.60,.58),.012)
	var pts := []
	for k in 33:
		var t := k/32.*(line.size()-1)
		var i := mini(int(t),line.size()-2)
		var p: Vector2 = (line[i] as Vector2).cubic_interpolate(line[i+1],line[maxi(0,i-1)],line[mini(line.size()-1,i+2)],t-i)
		pts.append(Vector3(p.x,41.19,-p.y))
	for h: float in [.31,.62]:
		gear.pipe(pts.map(func(v: Vector3) -> Vector3: return v+Vector3.UP*h),.021,RUST_PINK,false)
	for k in range(0,33,6)+[32]:
		tube(tubes,pts[k]+Vector3.UP*.31,.022,.64,RUST_PINK)
		tube(tubes,pts[k]+Vector3.UP*.012,.045,.024,"6f3d36")
	# 물길 끝을 덮은 녹슨 철판
	piece(Vector3(159.12,41.055,-206.6),Vector3(.58,.018,.52),"m#38261f",Basis(Vector3.UP,.42))

# 골이 진 주물 밑동에 가는 기둥을 꽂은 가로등. 갓은 구리빛이고 그 밑에 둥근 유리가 달렸다.
func cast_lamp(foot: Vector3,lean := Vector3(-.17,0,.10)) -> void:
	const HUE := "9c6f69"
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [높이, 반지름, 골 깊이]
	var shape := [[.12,.20,0.],[.14,.206,0.],[.17,.208,0.],[.23,.196,0.],[.27,.170,0.],[.30,.166,0.],[.33,.176,0.],[.36,.170,0.],[.38,.150,.012],[.95,.128,.012],[.97,.128,0.],[.99,.142,0.],[1.03,.142,0.],[1.05,.122,0.],[1.07,.116,.010],[1.50,.098,.010],[1.52,.098,0.],[1.54,.122,0.],[1.60,.126,0.],[1.65,.112,0.],[1.70,.084,0.],[1.76,.060,0.],[1.80,.052,0.],[3.70,.048,0.],[3.71,.062,0.],[3.76,.062,0.],[3.77,.044,0.],[4.02,.038,0.]]
	const ROUND := 72
	for i in ROUND:
		for j in shape.size()-1:
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var row: Array = shape[q[1]]
				var a: float = TAU*(q[0]%ROUND)/ROUND
				var r: float = row[1]-row[2]*absf(sin(a*9.))
				var worn := .86+.14*sin(a*3.+float(row[0])*2.)
				tool.set_color((Color(HUE)*worn).lerp(Color("5b3a33"),.25 if row[2]==0. and row[0]<.2 else 0.))
				tool.set_uv(Vector2(a*.2,row[0]))
				tool.add_vertex(foot+Vector3(cos(a)*r,row[0],sin(a)*r))
	tool.index()
	tool.generate_normals()
	var paint_skin := StandardMaterial3D.new()
	paint_skin.vertex_color_use_as_albedo = true
	paint_skin.vertex_color_is_srgb = true
	paint_skin.roughness = .58
	var node := MeshInstance3D.new()
	node.name = "LookoutLampPost"
	node.mesh = tool.commit()
	node.material_override = paint_skin
	add_child(node)
	# 등은 기둥 끝에서 참 쪽으로 조금 나와 달린다.
	tube(tubes,foot+Vector3.UP*.045,.222,.17,"77736b")
	var head := foot+lean+Vector3.UP*4.10
	if lean.length()<.25:
		gear.pipe([foot+Vector3.UP*3.98,foot+lean*.18+Vector3.UP*4.14,head+Vector3.UP*.10],.022,HUE,false)
	else:
		# 목이 길게 휘어 길 위로 나온다.
		gear.pipe([foot+Vector3.UP*3.98,foot-lean*.08+Vector3.UP*4.14,foot+lean*.12+Vector3.UP*4.30,foot+lean*.55+Vector3.UP*4.37,head+Vector3.UP*.22,head+Vector3.UP*.12],.022,HUE,false)
	round_shell(head,[[.13,.03],[.12,.07],[.075,.10],[.065,.17],[.04,.215],[.0,.225],[-.012,.215],[.02,.15]],"7d5a40",.42,.55)
	var glass := round_shell(head,[[.02,.135],[-.05,.158],[-.12,.150],[-.19,.112],[-.235,.05],[-.245,.0]],"e9e6da",.12,0.)
	(glass.material_override as StandardMaterial3D).rim_enabled = true
	HareLamps.mark(self,head+Vector3.DOWN*.12,Vector3(.24,.20,.24))

func round_shell(at_top: Vector3,rows: Array,tint: String,rough: float,metal: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 32
	for i in ROUND:
		for j in rows.size()-1:
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var a: float = TAU*(q[0]%ROUND)/ROUND
				tool.add_vertex(at_top+Vector3(cos(a)*rows[q[1]][1],rows[q[1]][0],sin(a)*rows[q[1]][1]))
	tool.index()
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = rough
	mat.metallic = metal
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "LookoutLampHead"
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)
	return node

# 옹벽 밑을 따라 내려오는 시멘트 물길. 양쪽 턱은 고르지 않고 바닥은 검게 젖었다.
func drain(path: PackedVector3Array) -> void:
	var skin := worn_skin(Color(.62,.63,.62))
	var wave := FastNoiseLite.new()
	wave.seed = 77
	wave.frequency = 1.4
	for part: Array in [[-.155,-.055,.20,skin,1.],[.055,.150,.17,skin,1.],[-.06,.06,.055,skin,.32]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := []
		for i in path.size()-1:
			var n := maxi(1,roundi(path[i].distance_to(path[i+1])/.12))
			for k in n+(1 if i==path.size()-2 else 0):
				rows.append(path[i].lerp(path[i+1],float(k)/n))
		for i in rows.size():
			var way: Vector3 = rows[mini(i+2,rows.size()-1)]-rows[maxi(0,i-2)]
			var side := Vector3(-way.z,0,way.x).normalized()
			var p: Vector3 = rows[i]
			var lift: float = part[2]+.018*wave.get_noise_3dv(p)
			for q: Array in [[part[0]-.008,-.30],[part[0],lift-.02],[part[0]+.018,lift],[part[1]-.018,lift+.004],[part[1],lift-.018],[part[1]+.008,-.30]]:
				var tone: float = (.60+.10*wave.get_noise_3dv(p*2.+Vector3.UP*9.))*float(part[4])
				tool.set_color(Color(tone,tone*.98,tone*.94))
				tool.set_uv(Vector2(i*.12,q[0]))
				tool.add_vertex(p+side*(float(q[0])+.010*wave.get_noise_3dv(p*3.))+Vector3.UP*float(q[1]))
		for i in rows.size()-1:
			for j in 5:
				var k := i*6+j
				for n: int in [k,k+1,k+6,k+1,k+7,k+6]:
					tool.add_index(n)
		tool.generate_normals()
		var node := MeshInstance3D.new()
		node.name = "LookoutDrain"
		node.mesh = tool.commit()
		node.material_override = part[3]
		add_child(node)

# 비에 닳은 둥근 바위. 등은 매끈하고 비스듬한 금이 한 줄 간다.
func low_dome(foot: Vector3,size: Vector3,seed_index: int) -> void:
	crag("LookoutDome",96,26,func(u: float,v: float) -> Vector3:
		var a := -TAU*u
		var b := v*PI*.5
		# 길 쪽은 낮게 눕고 안쪽은 가파르다.
		var lean := .16*sin(b)
		return foot+Vector3(cos(a)*cos(b)*size.x+lean*.5,sin(b)*size.y,sin(a)*cos(b)*size.z-lean),
		func(u: float,v: float) -> Vector3: return Vector3(cos(-TAU*u)*(1.-v),v,sin(-TAU*u)*(1.-v)),seed_index,Color(.40,.405,.415),.30)

# 눈에서 뻗은 줄이 바위 겉에 처음 닿는 자리와 바깥 방향. 바위 겉은 요철이 있어 자리를 재서 붙인다.
func on_rock(eye: Vector3,way: Vector3) -> Array:
	var best := 99.
	var out := -way
	for title: String in ["LookoutCliff"]:
		var node := get_node_or_null(title) as MeshInstance3D
		if not node:
			continue
		var faces := node.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(eye,way,faces[i],faces[i+1],faces[i+2])
			if hit!=null and eye.distance_to(hit)<best:
				best = eye.distance_to(hit)
				out = (faces[i+2]-faces[i]).cross(faces[i+1]-faces[i]).normalized()
	return [eye+way*best,out if out.dot(way)<0. else -out] if best<9. else []

# 바위 앞의 흰 안내판 둘, 바위에 붙은 붉은 판과 거기서 늘어진 흰 밧줄. 글은 비워 둔다.
func board_sign() -> void:
	var spot: Vector3 = Landing.BOARD
	var frame := Basis(Vector3.UP,.21)
	for side: float in [-1.,1.]:
		piece(spot+frame.x*side*.24+Vector3.UP*.52,Vector3(.045,1.35,.045),"m#e4e6e6",frame)
	piece(spot+Vector3.UP*1.34+frame.z*.03,Vector3(.74,.50,.022),"m#eef0ee",frame)
	for y: float in [-.25,.25]:
		piece(spot+Vector3.UP*(1.34+y)+frame.z*.034,Vector3(.75,.016,.026),"m#c9ccca",frame)
	for x: float in [-.37,.37]:
		piece(spot+Vector3.UP*1.34+frame.x*x+frame.z*.034,Vector3(.016,.50,.026),"m#c9ccca",frame)
	piece(spot+Vector3.UP*.99+frame.z*.03,Vector3(.34,.12,.02),"m#dcdedb",frame)
	piece(spot+Vector3.UP*.80+frame.z*.03,Vector3(.34,.18,.02),"4c4846",frame)
	# 붉은 판과 밧줄은 참에 선 눈높이에서 보이는 방향으로 자리를 정한다.
	var eye := Vector3(157.65,43.3,-204.6)
	var toward := func(turn: float,lift: float) -> Vector3:
		return Vector3(sin(deg_to_rad(turn))*cos(deg_to_rad(lift)),sin(deg_to_rad(lift)),-cos(deg_to_rad(turn))*cos(deg_to_rad(lift)))
	var plaque: Array = on_rock(eye,toward.call(-47.,15.))
	if plaque:
		var out: Vector3 = plaque[1]
		var face := Vector3(out.x,0,out.z).normalized()
		var pose := Basis(Vector3.UP.cross(face),Vector3.UP,face)*Basis(Vector3.BACK,.07)
		var hold: Vector3 = plaque[0]+face*.05
		piece(hold,Vector3(.36,.40,.012),"m#a02f36",pose)
		for y: float in [.12,.05,-.02,-.09]:
			piece(hold+pose.y*y+pose.z*.008,Vector3(.26,.022,.004),"m#c98a8a",pose)
	for path: Array in [[[-44.,9.],[-36.,8.],[-24.,6.],[-12.,3.5],[-2.,2.]],[[-44.,8.],[-30.,5.],[-14.,2.5],[-2.,1.]],[[-44.,9.],[-43.6,0.],[-43.,-10.],[-42.5,-22.]]]:
		var cord := []
		for k in (path.size()-1)*4+1:
			var i := mini(k/4,path.size()-2)
			var turn := lerpf(path[i][0],path[i+1][0],k/4.-i)
			var way: Vector3 = toward.call(turn,lerpf(path[i][1],path[i+1][1],k/4.-i))
			var hit: Array = on_rock(eye,way)
			if hit:
				cord.append(hit[0]-way*.05)
		# 팽팽한 줄이라 바위가 들어간 데서는 앞뒤 점을 이은 선으로 뜬다.
		for pass_no in 6:
			for i in range(1,cord.size()-1):
				var mid: Vector3 = (cord[i-1]+cord[i+1])*.5
				if mid.distance_to(eye)<(cord[i] as Vector3).distance_to(eye):
					cord[i] = mid
		if cord.size()>1:
			gear.pipe(cord,.006,"a3a7aa",false)

# 참과 계단 왼쪽의 초록 철망. 마름모 철사를 가닥마다 놓는다.
func net_run(path: PackedVector3Array) -> void:
	const TALL := 1.52
	const GREEN := "2f8f7b"
	var last := path.size()-3
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("3d9a86")
	steel.roughness = .5
	# 세 단마다 기둥 하나. 긴 참은 가운데를 나눈다.
	var feet_at := []
	for i in range(0,last+1):
		if i%3==last%3:
			if feet_at.size() and (feet_at[-1] as Vector3).distance_to(path[i])>2.4:
				feet_at.append((feet_at[-1] as Vector3).lerp(path[i],.5))
			feet_at.append(path[i])
	for k in feet_at.size():
		var p: Vector3 = feet_at[k]
		var fat := .054 if k==feet_at.size()-1 else .036
		piece(p+Vector3.UP*TALL*.5,Vector3(fat,TALL+.06,fat),"m#"+GREEN)
		piece(p+Vector3.UP*.01,Vector3(.18,.05,.18),"s#77756e")
		if k==0:
			continue
		var a: Vector3 = feet_at[k-1]
		span(a+Vector3.UP*TALL,p+Vector3.UP*TALL,.030,.030,"m#"+GREEN)
		span(a+Vector3.UP*.10,p+Vector3.UP*.10,.018,.018,"m#"+GREEN)
		var long := a.distance_to(p)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tall := TALL-.11
		var spot := func(q: Vector2) -> Vector3: return a.lerp(p,q.x/long)+Vector3.UP*(.10+q.y)
		var n := ceili((long+tall)/.082)
		for i in range(1,n):
			var c := i*.082
			var from := Vector2(maxf(0.,c-tall),minf(c,tall))
			var to := Vector2(minf(c,long),maxf(0.,c-long))
			wire(tool,[spot.call(from),spot.call(to)],.0024)
			wire(tool,[spot.call(Vector2(long-from.x,from.y)),spot.call(Vector2(long-to.x,to.y))],.0024)
		var node := MeshInstance3D.new()
		node.name = "LookoutNet%d"%k
		node.mesh = tool.commit()
		node.material_override = steel
		node.visibility_range_end = 40.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	# 철망 발치의 낮은 시멘트 말뚝과 가로대
	for k in range(1,feet_at.size()):
		var a: Vector3 = feet_at[k-1]+Vector3(0,.05,.16)
		var c: Vector3 = feet_at[k]+Vector3(0,.05,.16)
		span(a,c,.11,.20,"s#5f5e59")

# 기와 사이 좁은 윗방의 물결 함석 지붕. 붉은 칠이 벗겨져 녹이 넓게 번졌다.
func rusty_loft() -> void:
	for i in 10:
		leaf_mass(Vector3(157.7+.14*i,41.2-.05*i,-202.3+.12*sin(i*2.)),Vector3(.20,.12,.18),14,FERN,.25,.5)
	var slope := Basis(Vector3.UP,Landing.LOFT_TURN)*Basis(Vector3.RIGHT,-Landing.LOFT_LEAN)
	var pose := Transform3D(slope*Basis(Vector3.RIGHT,-PI*.5),Landing.LOFT+slope.y*.045)
	var tin := ribbed_skin("4a2a29",.076,.8,.05,.35,1.)
	tin.set_shader_parameter("rusty",.30)
	ribbed(pose,box_poly(-1.04,-.96,1.04,.96),[-.96,0.02],tin,func(x: float,_r: int) -> float: return .13+.08*sin(x*4.3),"LookoutLoftTin")
	for x: float in [-.57,0.,.57]:
		piece(pose*Vector3(x,0,.016),Vector3(.045,1.90,.022),"4a3430",pose.basis)
	tube(tubes,Vector3(155.9,42.6,-192.8),.017,2.2,"8d9296")
	roof_mast(Vector3(155.9,43.6,-192.8))
	white_storey()

func board(pose: Transform3D,size: Vector3,tint: String) -> void:
	piece(pose.origin,size,tint,pose.basis)

# 아래 흰 집 용마루의 텔레비전 안테나
# 흰 이층집의 계단 쪽 창. 미닫이 두 짝과 낮은 창난간(N061 270도).
func white_storey() -> void:
	var u := Vector3(.645,0,.764).normalized()
	var out := Vector3(.764,0,-.645).normalized()
	var frame := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	var at := func(x: float,y: float,z: float) -> Vector3: return Vector3(153.01,y,-199.21)+u*x+out*z
	piece(at.call(3.95,42.36,.04),Vector3(3.5,1.12,.06),"6b5a48",frame)
	for i in 4:
		piece(at.call(2.64+.87*i,42.36,.075),Vector3(.80,1.0,.02),"m#7d8a8c",frame)
		piece(at.call(2.64+.87*i,42.36,.09),Vector3(.80,.03,.02),"5b4c3e",frame)
	piece(at.call(3.95,42.98,.16),Vector3(3.8,.05,.34),"5f534a",frame)
	piece(at.call(3.95,41.77,.12),Vector3(3.7,.06,.22),"8b8478",frame)
	for h: float in [.12,.34]:
		piece(at.call(3.95,41.80+h,.21),Vector3(3.6,.025,.025),"2e2f30",frame)
	for i in 25:
		piece(at.call(2.15+.15*i,41.97,.21),Vector3(.016,.34,.016),"2e2f30",frame)

func roof_mast(foot: Vector3) -> void:
	tube(tubes,foot+Vector3.UP*1.3,.017,2.6,"8d9296")
	var along := Vector3(.80,0,.60)
	var side := Vector3(-.60,0,.80)
	for row: Array in [[2.52,.62,9,.30],[2.12,.40,5,.46]]:
		var at := foot+Vector3.UP*float(row[0])
		span(at-along*row[1],at+along*row[1],.014,.014,"8d9296")
		for i in int(row[2]):
			var p := at+along*lerpf(-row[1],row[1],float(i)/(int(row[2])-1))
			span(p-side*row[3],p+side*row[3],.008,.008,"9aa0a3")
	for q: Vector2 in [Vector2(.9,.5),Vector2(-.7,.8),Vector2(-.3,-1.)]:
		span(foot+Vector3.UP*1.9,foot+Vector3(q.x,.0,q.y),.005,.005,"6d7276")

# 구운 기와지붕 위에 물결진 기와를 한 장씩 다시 인다. 면과 마루는 구운 지붕에서 그대로 읽는다.
# plan은 집터 [동서, 남북], low는 이 높이보다 낮은 지붕을 건너뛰는 선이다.
func retile(village: Node3D,plan: PackedVector2Array,low: float,title: String,tone: Color) -> void:
	var yard := Geometry2D.offset_polygon(plan,.85)[0]
	var planes := []
	for part: Node in village.find_children("Roof*","MeshInstance3D",true,false):
		var mesh: Mesh = (part as MeshInstance3D).mesh
		if not mesh:
			continue
		var shift_by := (part as MeshInstance3D).global_position
		for surface in mesh.get_surface_count():
			var rows := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = rows[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = rows[Mesh.ARRAY_INDEX] if rows[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
			for i in range(0,order.size(),3):
				var q := [points[order[i]]+shift_by,points[order[i+1]]+shift_by,points[order[i+2]]+shift_by]
				var mid: Vector3 = (q[0]+q[1]+q[2])/3.
				if mid.y<low or not Geometry2D.is_point_in_polygon(Vector2(mid.x,-mid.z),yard):
					continue
				var n: Vector3 = (q[2]-q[0]).cross(q[1]-q[0])
				if n.length()<.002:
					continue
				n = n.normalized()
				if n.y<.5 or n.y>.985:
					continue
				var home := -1
				for k in planes.size():
					if (planes[k][0] as Vector3).dot(n)>.9995 and absf(n.dot(q[0])-float(planes[k][1]))<.03:
						home = k
				if home<0:
					planes.append([n,n.dot(q[0]),[]])
					home = planes.size()-1
				planes[home][2].append(q)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(title)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane: Array in planes:
		tile_plane(tool,plane[0],plane[2],luck,tone)
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .56
	mat.metallic_specular = .42
	mat.normal_enabled = true
	mat.normal_texture = HareScans.picture("worn_cement","NormalGL") if HareScans.ready(["worn_cement"]) else null
	mat.normal_enabled = mat.normal_texture!=null
	mat.normal_scale = .5
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*1.6
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)
	# 두 면이 볼록하게 만나는 자리마다 마루를 얹는다.
	for i in planes.size():
		for j in i:
			var a: Array = planes[i]
			var c: Array = planes[j]
			var shared := []
			for tri: Array in a[2]:
				for v: Vector3 in tri:
					if absf((c[0] as Vector3).dot(v)-float(c[1]))<.02 and on_plane(c[2],v):
						shared.append(v)
			for tri: Array in c[2]:
				for v: Vector3 in tri:
					if absf((a[0] as Vector3).dot(v)-float(a[1]))<.02 and on_plane(a[2],v):
						shared.append(v)
			var far := [Vector3.ZERO,Vector3.ZERO]
			for v: Vector3 in shared:
				for w: Vector3 in shared:
					if v.distance_to(w)>(far[0] as Vector3).distance_to(far[1]):
						far = [v,w]
			var other: Vector3 = (c[2][0][0]+c[2][0][1]+c[2][0][2])/3.
			if (far[0] as Vector3).distance_to(far[1])>.5 and (a[0] as Vector3).dot(other)<float(a[1])-.02:
				ridge_caps(far[0],far[1],luck)

func on_plane(tris: Array,v: Vector3) -> bool:
	for tri: Array in tris:
		for k in 3:
			var p: Vector3 = Geometry3D.get_closest_point_to_segment(v,tri[k],tri[(k+1)%3])
			if p.distance_to(v)<.03:
				return true
	return false

func tile_plane(tool: SurfaceTool,n: Vector3,tris: Array,luck: RandomNumberGenerator,tone: Color) -> void:
	const WIDE := .272
	const LONG := .238
	const PARTS := 7
	var along := Vector3.UP.cross(n).normalized()
	var down := along.cross(n).normalized()
	if down.y>0.:
		down = -down
	var flat := []
	var low := Vector2(INF,INF)
	var high := -low
	for tri: Array in tris:
		var row := []
		for v: Vector3 in tri:
			var q := Vector2(v.dot(along),v.dot(down))
			row.append(q)
			low = low.min(q)
			high = high.max(q)
		flat.append(row)
	var base := n*n.dot(tris[0][0])
	# 처마 끝에서부터 위로 센다. 맨 밑장이 처마선에 맞는다.
	var rows := ceili((high.y-low.y)/LONG)
	for r in rows:
		var y1 := high.y-r*LONG
		var y0 := maxf(low.y,y1-LONG)
		var spans := []
		for tri: Array in flat:
			var hit := []
			for k in 3:
				var a: Vector2 = tri[k]
				var c: Vector2 = tri[(k+1)%3]
				var y := (y0+y1)*.5
				if (a.y<y)!=(c.y<y):
					hit.append(lerpf(a.x,c.x,(y-a.y)/(c.y-a.y)))
			if hit.size()==2:
				spans.append([minf(hit[0],hit[1]),maxf(hit[0],hit[1])])
		spans.sort_custom(func(a: Array,c: Array) -> bool: return a[0]<c[0])
		var joined := []
		for s: Array in spans:
			if joined and s[0]<joined[-1][1]+.03:
				joined[-1][1] = maxf(joined[-1][1],s[1])
			else:
				joined.append(s.duplicate())
		for s: Array in joined:
			for c in range(floori(s[0]/WIDE),ceili(s[1]/WIDE)):
				# 볕에 바랜 장과 새로 간 검은 장이 섞이고, 몇 장은 조금 비뚤다.
				var pick := luck.randf()
				var shade := tone*lerpf(.62,1.18,luck.randf())
				if pick>.90:
					shade = tone.lerp(Color(.50,.50,.47),.55)
				elif pick<.12:
					shade = tone*.42
				shade.a = 1.
				var tip := luck.randf_range(-.010,.012)
				var last := []
				for k in PARTS+1:
					var t := float(k)/PARTS
					var x := clampf((c+t)*WIDE,s[0],s[1])
					# 넓은 골과 좁은 등. 등은 이웃 장의 골을 덮는다.
					var wave := .052*pow(.5-.5*cos(TAU*(x/WIDE-floorf(x/WIDE)-.28)),1.7)
					var top := base+along*x+down*y0+n*(.050+wave)
					var toe := base+along*x+down*(y1+.035)+n*(.092+wave+tip*(t-.5))
					last.append([top,toe,toe-n*(.036+wave*.15)])
				for k in PARTS:
					var a: Array = last[k]
					var b2: Array = last[k+1]
					if (a[0] as Vector3).distance_to(b2[0])<.004:
						continue
					var groove := .55+.45*clampf(((a[0] as Vector3).dot(n)-n.dot(tris[0][0])-.05)/.04,0.,1.)
					for q: Array in [[a[0],.62],[b2[0],.62],[b2[1],1.],[a[0],.62],[b2[1],1.],[a[1],1.]]:
						tool.set_smooth_group(r*4096+c)
						tool.set_color(shade*float(q[1])*groove)
						tool.add_vertex(q[0])
					for q: Vector3 in [a[1],b2[1],b2[2],a[1],b2[2],a[2]]:
						tool.set_smooth_group(-1)
						tool.set_color(shade*.55)
						tool.add_vertex(q)

# 납작한 기와 세 켜 위에 둥근 마루기와를 이어 덮는다. 끝에는 귀면 대신 둥근 막새를 단다.
func ridge_caps(a: Vector3,c: Vector3,luck: RandomNumberGenerator) -> void:
	var way := a.direction_to(c)
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var long := a.distance_to(c)
	for k in 3:
		var y := .10+.036*k
		span(a+up*y,c+up*y,.27-.035*k,.030,["34373b","45484c","393c40"][k])
	var n := maxi(1,roundi(long/.29))
	for i in n:
		var p := a+way*(i+.5)*long/n+up*.215
		var tint: String = ["4a4d51","3b3e43","55585b","44474c"][luck.randi()%4]
		span(p-way*(long/n*.5+.004),p+way*(long/n*.5+.004),.125,.095,tint)
		span(p+way*long/n*.42,p+way*long/n*.52,.150,.118,"5f6264")

# B1967. 참을 마주 보는 누런 박공집. 박공 밑에 기와 처마가 두 켜 돌아간다(N062 0·45도).
# 사진에는 없는 윗문은 왼쪽 박공 밑에 그대로 두어 다리로 드나든다.
func yellow_gable() -> void:
	const TALL := 1.04
	const HUE := "e4c681"
	var a := Vector3(163.4,0,-207.68)
	var c := Vector3(167.0,0,-204.62)
	var u := a.direction_to(c)
	var out := Vector3(-u.z,0,u.x)
	var wide := a.distance_to(c)
	var spot := func(x: float,y: float,z: float) -> Vector3: return a+u*x+out*z+Vector3.UP*y
	var faces := []
	for q: Array in [[[1.06,38.2],[wide+.62,38.2],[wide+.62,41.37],[1.06,41.37]],[[0.,41.37],[wide*.5,41.37],[wide*.5,41.37+TALL],[0.,41.37]],[[wide*.5,41.37],[wide,41.37],[wide,41.37],[wide*.5,41.37+TALL]]]:
		faces.append([q.map(func(p: Array) -> Vector3: return spot.call(p[0],p[1],.035)),q.map(func(p: Array) -> Vector2: return Vector2(p[0],p[1]-37.9))])
	# 널담 갈림길에서 올려다보이는 옆벽(N067 0·315도)
	var flank := [[-.05,38.4],[-5.4,38.4],[-5.4,41.34],[-.05,41.34]]
	faces.append([flank.map(func(p: Array) -> Vector3: return spot.call(wide+.06,p[1],p[0])),flank.map(func(p: Array) -> Vector2: return Vector2(p[0],p[1]-37.9))])
	# 바깥이 앞면이 되도록 꼭짓점을 돌린다. 뒤집히면 벽 가운데가 그늘처럼 검어진다.
	for face: Array in faces:
		face[0].reverse()
		face[1].reverse()
	sheet(faces,stucco(HUE,0.,.16,4.5,.4),"LookoutGable")
	var turn := Basis(out,Vector3.UP,out.cross(Vector3.UP))
	piece(spot.call(wide+.09,40.35,-3.6),Vector3(1.72,1.02,.07),"6d655a",turn)
	for side: float in [-1.,1.]:
		piece(spot.call(wide+.13,40.35,-3.6+side*.41),Vector3(.76,.90,.02),"m#7d8a8c",turn)
	var tone := Color(.30,.335,.39)
	for row: Array in [[-.42,41.42,.86,.46],[1.12,40.67,.80,.50]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p: Vector3 = spot.call(row[0],row[1],.03)
		var q: Vector3 = spot.call(wide+.42,row[1],.03)
		var fall: Vector3 = out*float(row[2])-Vector3.UP*float(row[3])
		var n := u.cross(fall).normalized()
		if n.y<0.:
			n = -n
		var luck := RandomNumberGenerator.new()
		luck.seed = roundi(row[1]*100.)
		tile_plane(tool,n,[[p,q,q+fall],[p,q+fall,p+fall]],luck,tone)
		tool.generate_normals()
		tiled(tool,"LookoutEave",.56)
		span(p+Vector3.UP*.06,q+Vector3.UP*.06,.16,.10,"45474b")
		span(p+fall-Vector3.UP*.035,q+fall-Vector3.UP*.035,.05,.10,"b9a987")
		for i in 12:
			var s := p.lerp(q,i/11.)
			span(s-Vector3.UP*.06,s+fall*.94-Vector3.UP*.05,.045,.055,"9c8a6c")
	# 박공널과 바람구멍
	for side: float in [-1.,1.]:
		var foot: Vector3 = spot.call(wide*.5+side*(wide*.5+.30),41.37-.14,.34)
		var peak: Vector3 = spot.call(wide*.5,41.37+TALL+.0,.34)
		span(foot-Vector3.UP*.04,peak-Vector3.UP*.04,.045,.17,"cdbd93")
		span(foot+Vector3.UP*.07,peak+Vector3.UP*.07,.24,.07,"3d4044")
	piece(spot.call(wide*.5,41.90,.05),Vector3(.34,.20,.03),"4c4538",Basis(u,Vector3.UP,u.cross(Vector3.UP)))
	for i in 5:
		piece(spot.call(wide*.5-.14+.07*i,41.90,.07),Vector3(.022,.20,.02),"b7a780",Basis(u,Vector3.UP,u.cross(Vector3.UP)))
	piece(spot.call(wide*.5,42.52,.36),Vector3(.30,.30,.12),"34373b",Basis(u,Vector3.UP,u.cross(Vector3.UP)))
	# 아래 벽의 작은 창과 왼쪽 모서리의 홈통
	var frame := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	piece(spot.call(2.05,39.75,.06),Vector3(.95,.80,.05),"3a332e",frame)
	piece(spot.call(2.05,39.75,.085),Vector3(.84,.69,.02),"m#5b6c80",frame)
	piece(spot.call(2.05,39.75,.10),Vector3(.03,.69,.02),"3a332e",frame)
	tube(tubes,spot.call(1.16,39.9,.10),.032,2.6,"b9bcb4")

# 참 가운데에 덧댄 검은 아스팔트. 가장자리는 고르지 않다.
func asphalt_patch() -> void:
	for ring: Array in [[[159.42,207.18],[159.86,207.12],[160.05,206.45],[160.34,205.75],[160.05,205.56],[159.82,205.75],[159.62,206.28],[159.50,206.75]],
			[[159.82,205.72],[160.06,205.58],[160.30,204.95],[160.42,204.50],[160.22,204.44],[160.00,205.00]]]:
		var line := PackedVector2Array()
		for i in ring.size():
			var a := Vector2(ring[i][0],ring[i][1])
			var c := Vector2(ring[(i+1)%ring.size()][0],ring[(i+1)%ring.size()][1])
			for k in 5:
				line.append(a.lerp(c,k/5.)+Vector2(dice.randf_range(-.018,.018),dice.randf_range(-.018,.018)))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var order := Geometry2D.triangulate_polygon(line)
		for i in range(0,order.size(),3):
			var tri := [line[order[i]],line[order[i+1]],line[order[i+2]]]
			if (tri[1]-tri[0]).cross(tri[2]-tri[0])>0.:
				tri.reverse()
			for q: Vector2 in tri:
				var y: float = level_of.call(Vector2(q.x,-q.y))
				tool.set_normal(Vector3.UP)
				tool.set_tangent(Plane(1,0,0,1))
				tool.set_uv(q)
				tool.set_color(Color.WHITE)
				tool.add_vertex(Vector3(q.x,(y if is_finite(y) else 41.04)+.026,-q.y))
		var node := MeshInstance3D.new()
		node.name = "LookoutPatch"
		node.mesh = tool.commit()
		node.material_override = tinted(Color(.40,.415,.44),0.)
		add_child(node)

# 학교 쪽으로 내려가는 굵은 전선 묶음과 가는 전선. 나선으로 감은 조가선이 함께 간다.
func cables() -> void:
	const SCHOOL := preload("res://world/districts/school/SchoolLine.gd")
	var from: Vector3 = Landing.POST+Vector3.UP*4.35
	var to: Vector3 = SCHOOL.POSTS[2]+Vector3.UP*8.55
	var hang := func(a: Vector3,c: Vector3,drop: float,t: float) -> Vector3: return a.lerp(c,t)-Vector3.UP*(4.*drop*t*(1.-t))
	var thick := []
	var coil := []
	for i in 41:
		thick.append(hang.call(from,to,.35,i/40.))
	for i in 361:
		var t := i/360.
		var a := t*TAU*30.
		coil.append((hang.call(from,to,.35,t) as Vector3)+Vector3(cos(a)*.035,sin(a)*.05-.03,0))
	gear.pipe(thick,.016,"17181a",false)
	gear.pipe(coil,.0045,"1d1e20",false)
	for row: Array in [[8.70,8.70,.10],[8.45,8.40,-.35]]:
		var line := []
		for i in 25:
			line.append(hang.call(Landing.POST+Vector3(row[2],row[0],0),SCHOOL.POSTS[2]+Vector3(row[2],row[1],0),.30,i/24.))
		gear.pipe(line,.008,"26282a",false)
