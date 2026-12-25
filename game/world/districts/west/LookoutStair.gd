extends "res://world/districts/west/SchoolStair.gd"
## 전망 계단 갈림과 그 아래 석축 모서리. N060·N067 사진에서 읽었다.
## 계단 자리와 단 높이는 hill.json의 LN023·LN036·ridge_forks에서 온다. 나무 뒤 바위의 깊이는 추정이다.
## 석축 줄은 SchoolFork.buttress의 받침과 같다. 북쪽으로 가며 오른쪽이 길이다.
const CORNER := [Vector2(163.78,190.76),Vector2(164.78,191.65),Vector2(165.94,192.62),Vector2(166.26,193.56),Vector2(165.82,194.22),Vector2(165.43,195.58),Vector2(164.65,197.06)]
const CORNER_LOW := [35.80,35.30,34.20,33.60,33.95,34.45,35.20]
## 제본소 뒤로 오르는 샛계단. 위에서 아래로 [길 쪽 끝, 석축 쪽 끝]
const SIDE_STEPS := [[164.206,191.177,164.907,189.665],[164.593,191.522,165.341,189.884],[164.871,191.827,165.682,190.056],[165.080,192.124,166.030,190.128],
	[165.258,192.376,166.335,190.140],[165.447,192.645,166.612,190.150],[165.590,192.944,166.861,190.160],[165.830,192.998,167.121,190.170],
	[166.164,192.825,167.456,190.031],[166.498,192.644,167.762,189.983],[166.824,192.501,167.817,190.446],[167.213,192.261,167.824,190.964],[167.547,192.124,167.883,191.390]]
const FERN := ["6f9a48","86b055","5c8640","9cc06a","4f7838"]
const WOODS := ["48722f","5b8a3c","3c6228","6c9c48","557f36"]
const RUST_PINK := "7a4a4a"
const Landing := preload("res://world/districts/west/SchoolLanding.gd")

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
	rock_face(hill.view_flight.lips)
	entry_eave()
	rock_steps()
	round_rock()
	deep_wood()
	path_edges(hill.view_rail)
	landing_curb()
	cast_lamp(Landing.LAMP)
	# 전봇대에 두른 밤색 표지와 그 위의 낡은 흰 딱지
	tube(tubes,Landing.POST+Vector3.UP*.95,.1215,.56,"6b3a34")
	for q: Array in [[1.52,.22],[2.45,.16]]:
		tube(tubes,Landing.POST+Vector3.UP*float(q[0]),.1205,q[1],"b9bcbd")
	bank_wall()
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
	stone_flight(lips,levels_of(lips,33.55),1,.55,["76787d","6b6e74","808286","62656a","7a7977"],"LookoutFlight",2301)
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
	face.tones = ["d9cdaf","c3b18c","cfc3a6","b7a988","c9bc9c","bcb6a6","d6cfbd","ad9d7c"]
	face.mud = Color(.92,.90,.85)
	face.roundness = .55
	face.mortar = .9
	face.shade = Vector2(.80,1.06)
	face.drip = .22
	face.sway = Vector2(.05,2.2)
	face.ashlar(.46,.30,.030,.034)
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

# 사진의 아래쪽 단은 구운 단보다 좁다. 비탈 쪽 끝을 반 걸음 들이고 그 자리에 바위를 앉힌다.
static func inset(x: float) -> float:
	return .52*smoothstep(150.2,153.,x)*(1.-smoothstep(158.9,160.,x))

func narrowed(lips: Array) -> Array:
	var some := lips.duplicate(true)
	for lip: Array in some:
		var at := 1 if float(lip[1])<float(lip[4]) else 4
		lip[at] += inset(lip[at-1])
	return some

# 전망대로 오르는 닳은 시멘트 계단. 사진에서는 검게 물들고 모서리만 희다.
func view_steps(source: Array) -> void:
	var lips := narrowed(source)
	var steps := WornSteps.new(3660)
	steps.wander = .025
	steps.grime = .85
	var ends := ends_of(lips,.05)
	for i in range(1,lips.size()):
		steps.step(ends[i],ends[i-1],lips[i+1][2] if i<lips.size()-1 else 41.18,lips[i][2])
	var node := MeshInstance3D.new()
	node.name = "LookoutViewSteps"
	node.mesh = steps.mesh()
	node.material_override = worn_skin(Color(.64,.655,.67))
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
		func(_u: float,v: float) -> Vector3: return Vector3.UP,6700+n,Color(.44,.43,.40),.16,false,grit_skin(1.3,.9,.2,1.2,"granite",.7))

# 갈림의 층계참은 골재가 드러난 시멘트 하나로 잇고, 북쪽 길은 흙이다.
func fork_floor_skin(village: Node3D) -> void:
	var landing := floor_cover(village,AABB(Vector3(157.5,40.55,-207.75),Vector3(7,1.2,5.65)),"LookoutLanding",func(v: Vector3) -> bool: return (v.z<-203.2 or v.x<160.4) and v.z>-208.1)
	landing.material_override = cement_road(false,Color(.58,.59,.60))
	var path := floor_cover(village,AABB(Vector3(156.5,40.9,-227.),Vector3(12,2.6,19.25)),"LookoutPath",func(v: Vector3) -> bool: return v.z<-210.1 or v.x>160.35,-.05)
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
	blots = [[Vector3(157.05,43.15,-206.75),.34,Color(.50,.37,.15)],[Vector3(157.55,42.95,-206.95),.20,Color(.48,.38,.18)],[Vector3(156.5,43.75,-206.75),.30,Color(.54,.55,.53)]]
	# 구운 축대의 앞면을 한 뼘 앞에서 덮는다. [동서, 남북, 바닥 높이]
	var foot := []
	for q: Array in [[158.80,208.25,40.95],[158.52,207.62,40.95],[158.2,207.08,40.97],[157.6,206.58,41.15],[157.,206.24,41.65],[156.,206.04,42.15],[155.,205.97,42.7],[154.,205.70,43.1],[153.,205.37,43.45],
			[152.,205.10,43.85],[150.5,204.90,44.55],[149.,204.78,45.2],[148.,204.62,45.65],[147.,204.27,46.1],[146.,203.89,46.4],[145.,203.52,46.75],[144.,203.12,47.1]]:
		# 참이 길어진 만큼 낮아진 단 옆에서도 바위 밑이 뜨지 않게 한다.
		var low := float(q[2])
		for lip: Array in lips:
			if absf(maxf(lip[0],lip[3])-float(q[0]))<.4:
				low = minf(low,float(lip[2])-.1)
		foot.append(Vector3(q[0],low-.12,-float(q[1])))
	var tall := func(u: float) -> float: return lerpf(2.0,2.85,smoothstep(0.,.16,u))*(1.+.10*sin(u*21.))-.5*smoothstep(.6,1.,u)
	var inward := func(u: float) -> Vector3:
		var way := along_line(foot,minf(1.,u+.02))-along_line(foot,maxf(0.,u-.02))
		var n := Vector3(-way.z,0,way.x).normalized()
		return n if n.z<0. else -n
	crag("LookoutCliff",150,26,func(u: float,v: float) -> Vector3:
		var h: float = tall.call(u)
		# 위로 갈수록 뒤로 눕고 꼭대기는 비탈로 넘어간다.
		var rise := minf(v/.74,1.)
		var over := maxf(0.,v-.74)/.26
		var back := .10*rise+.42*rise*rise+over*1.9+.34*smoothstep(157.1,156.7,along_line(foot,u).x)
		return along_line(foot,u)+Vector3.UP*(h*rise+over*.35-1.1*smoothstep(.75,1.,over))+inward.call(u)*back,
		func(u: float,v: float) -> Vector3: return -(inward.call(u) as Vector3)*(1.-smoothstep(.70,.85,v))+Vector3.UP*.5*smoothstep(.70,.85,v),6010,STONE,.85,true)
	blots = []
	# 왼쪽 너럭바위
	var edge := []
	for i in range(45,17,-3):
		var lip: Array = lips[i]
		var end := 1 if float(lip[4])>float(lip[1]) else 4
		edge.append(Vector3(lip[end-1],lip[2]+.07,-float(lip[end])-inset(lip[end-1])+.03))
	crag("LookoutSlab",100,22,func(u: float,v: float) -> Vector3:
		var p := along_line(edge,u)
		return p+Vector3(-.12*v,swell(p.x,v)-.10*v-1.75*pow(v,1.7),2.6*v),
		func(_u: float,v: float) -> Vector3: return Vector3(0,.75,.45)*smoothstep(0.,.16,v),6080,STONE*.92,.85)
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
		var p := along_line(edge,u)+Vector3(0,.02+swell(along_line(edge,u).x,v)-.10*v-1.75*pow(v,1.7),2.6*v)
		leaf_mass(p,Vector3(.24,.10,.20),12,FERN,.25,.5)

# 긴 참 옆에서는 바위가 바닥보다 높이 솟는다. 구운 비탈의 풀밭도 그 밑에 묻힌다.
static func swell(x: float,v: float) -> float:
	return .78*smoothstep(150.5,154.2,x)*(1.-smoothstep(157.2,158.9,x))*smoothstep(.02,.24,v)*(1.-.35*smoothstep(.6,1.,v))

# 바위벽과 흙길 위 비탈을 덮은 늘푸른 숲. 겹겹이 뭉친 잎으로 풀밭과 하늘이 새지 않게 한다.
# 비탈 높이는 구운 땅에서 6 m 간격으로 읽어 옮겼고, 나무 자리와 키는 추정이다.
const SHADE := ["2f4f24","3c6228","48722f","284420","557f36"]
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
	for plot: Array in [[139.5,208.8,17.4,13.4,46,90],[126.5,207.0,13.,14.,26,30],[125.,196.,5.5,11.,14,16],[131.,203.6,7.,4.,9,10],[141.,223.,30.,30.,120,130]]:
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
	var tall := dice.randf_range(2.4,5.6)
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
	bulk_rock(Vector3(157.75,41.95,-210.25),Vector3(1.22,1.30,1.55),6060,Color(.33,.34,.355),60)
	bulk_rock(Vector3(157.95,41.55,-212.2),Vector3(.72,.80,.80),6061,Color(.32,.33,.34),36)
	for i in 30:
		var a := i*2.4
		var out := sqrt(i/30.)
		leaf_mass(Vector3(156.9+1.2*out*cos(a),43.2+.25*sin(i*1.7),-211.0+1.9*out*sin(a)),Vector3(.36,.30,.36),26,FERN,.4,.85)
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
const ROCK_STEPS := [[158.66,207.75,41.21,161.67,207.99],[158.84,208.30,41.38,161.20,208.81],[159.02,208.90,41.54,160.93,209.30],[158.98,209.42,41.71,160.72,209.78],[158.95,209.93,41.88,160.54,210.26]]
func rock_steps() -> void:
	var steps := WornSteps.new(6200)
	steps.wander = .055
	steps.grime = .55
	var ends := []
	for q: Array in ROCK_STEPS+[[158.95,210.75,42.,160.42,210.95]]:
		var a := Vector2(q[0],q[1])
		var c := Vector2(q[3],q[4])
		# 바위 밑으로 조금 들어가게 끊는다.
		ends.append([a.lerp(c,clampf((160.42-a.x)/(c.x-a.x),0.,1.)),a.lerp(c,clampf((158.72-a.x)/(c.x-a.x),0.,1.))])
	for i in ROCK_STEPS.size():
		steps.step(ends[i],ends[i+1],ROCK_STEPS[i-1][2] if i else 41.02,ROCK_STEPS[i][2]+.012)
	var node := MeshInstance3D.new()
	node.name = "LookoutRockSteps"
	node.mesh = steps.mesh()
	node.material_override = worn_skin(Color(.60,.61,.62))
	add_child(node)
	# 계단을 오른쪽에서 누르고 앉은 길쭉한 바위와 발치의 잔돌
	low_dome(Vector3(161.08,41.05,-209.62),Vector3(.86,1.34,1.66),6070)
	for i in 5:
		bulk_rock(Vector3(158.74+.04*sin(i*2.),41.30+.17*i,-208.05-.5*i),Vector3(.16,.20,.27),6075+i,Color(.35,.36,.37),20)
	for i in 34:
		var a := i*2.4
		var out := sqrt(i/34.)
		leaf_mass(Vector3(161.75+.85*out*cos(a),41.15+.35*absf(sin(i*1.7)),-208.75+.75*out*sin(a)),Vector3(.26,.22,.26),18,FERN,.35,.7)
	for i in 14:
		leaf_mass(Vector3(158.55-.1*sin(i*3.),41.5+.19*(i%7),-207.95-.2*i),Vector3(.20,.26,.22),20,FERN,.35,.7)

# 참 북쪽을 두르는 낮은 시멘트 턱과 그 위의 바랜 붉은 난간
func landing_curb() -> void:
	var line: Array = Landing.CURB
	sweep(shift(line,0.),41.02,[[-.10,-.35],[-.10,.15],[-.085,.175],[.085,.175],[.10,.15],[.10,-.02]],worn_skin(Color(.66,.67,.68)),"LookoutCurb",Color(.60,.60,.58),.012)
	var pts := []
	for k in 25:
		var t := k/24.*(line.size()-1)
		var i := mini(int(t),line.size()-2)
		var p: Vector2 = (line[i] as Vector2).cubic_interpolate(line[i+1],line[maxi(0,i-1)],line[mini(line.size()-1,i+2)],t-i)
		pts.append(Vector3(p.x,41.19,-p.y))
	for h: float in [.31,.62]:
		gear.pipe(pts.map(func(v: Vector3) -> Vector3: return v+Vector3.UP*h),.021,RUST_PINK,false)
	for k in range(0,25,6):
		tube(tubes,pts[k]+Vector3.UP*.31,.022,.64,RUST_PINK)
		tube(tubes,pts[k]+Vector3.UP*.012,.045,.024,"6f3d36")
	# 물길 끝을 덮은 녹슨 철판
	piece(Vector3(158.62,41.215,-206.62),Vector3(.62,.018,.52),"m#38261f",Basis(Vector3.UP,.42))

# 골이 진 주물 밑동에 가는 기둥을 꽂은 가로등. 갓은 구리빛이고 그 밑에 둥근 유리가 달렸다.
func cast_lamp(foot: Vector3) -> void:
	const HUE := "9a5a50"
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [높이, 반지름, 골 깊이]
	var shape := [[-.05,.205,0.],[.10,.205,0.],[.115,.19,0.],[.13,.185,0.],[.15,.205,0.],[.21,.205,0.],[.235,.178,0.],[.25,.172,.014],[.62,.150,.014],[.64,.150,0.],[.66,.166,0.],[.70,.166,0.],[.72,.142,0.],[.735,.136,.011],[1.16,.112,.011],[1.18,.112,0.],[1.20,.128,0.],[1.235,.128,0.],[1.26,.098,0.],[1.30,.080,0.],[1.34,.056,0.],[3.30,.050,0.],[3.31,.064,0.],[3.36,.064,0.],[3.37,.046,0.],[3.62,.040,0.]]
	const ROUND := 72
	for i in ROUND:
		for j in shape.size()-1:
			for q: Array in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var row: Array = shape[q[1]]
				var a: float = TAU*(q[0]%ROUND)/ROUND
				var r: float = row[1]-row[2]*absf(sin(a*9.))
				var worn := .86+.14*sin(a*3.+float(row[0])*2.)
				tool.set_color((Color(HUE)*worn).lerp(Color("5b3a33"),.55 if row[2]==0. and row[0]<.2 else 0.))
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
	var head := foot+Vector3(-.17,3.70,.10)
	gear.pipe([foot+Vector3.UP*3.58,foot+Vector3(-.03,3.74,.02),head+Vector3.UP*.10],.022,HUE,false)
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

# 물길 바로 뒤에서 비탈을 받치는 시멘트 옹벽. 아래 끝은 두툼한 받침 덩어리로 끝난다. 두께와 윗선은 추정이다.
func bank_wall() -> void:
	var foot := []
	for q: Array in [[156.75,206.16,41.45],[156.,206.05,41.6],[155.,205.93,42.],[154.,205.70,42.6],[153.,205.22,43.],[152.,204.92,43.4],[150.5,204.80,44.],[149.,204.70,44.7],[148.,204.52,45.1],[147.,204.18,45.6]]:
		foot.append(Vector3(q[0],q[2]-.15,-q[1]))
	var inward := Vector3(.16,0,-1.).normalized()
	var skin := grit_skin(1.7,.8,.75,1.0,"worn_cement",.95)
	crag("LookoutBankWall",110,24,func(u: float,v: float) -> Vector3:
		var p := along_line(foot,u)
		var rise := minf(v/.82,1.)
		var over := maxf(0.,v-.82)/.18
		var tall := 1.72+.22*sin(u*5.)+.12*sin(u*17.)
		return p+Vector3.UP*tall*rise+inward*(.10*rise+.55*over),
		func(_u: float,v: float) -> Vector3: return -inward*(1.-smoothstep(.78,.86,v))+Vector3.UP*.4*smoothstep(.78,.86,v),6090,Color(.54,.555,.56),.10,true,skin)
	# 받침 덩어리: 앞면과 두 옆면을 한 줄로 두른다.
	var ring := [Vector3(156.86,41.3,-207.0),Vector3(156.80,41.3,-206.02),Vector3(156.30,41.3,-205.985),Vector3(155.72,41.3,-205.93),Vector3(155.66,41.3,-206.5)]
	crag("LookoutBankBlock",44,20,func(u: float,v: float) -> Vector3:
		var k := u*(ring.size()-1)
		var i := clampi(floori(k),0,ring.size()-2)
		var p: Vector3 = (ring[i] as Vector3).lerp(ring[i+1],k-i)
		var over := maxf(0.,v-.85)/.15
		return (p+Vector3.UP*(2.25*minf(v/.85,1.)+.12*sin(u*4.)*v)).lerp(Vector3(156.25,43.6,-206.7),over*.8),
		func(_u: float,_v: float) -> Vector3: return Vector3(0,0,1.),6091,Color(.62,.64,.65),.08,true,skin)
	# 옹벽과 바위 사이 흙은 덩굴과 관목으로 덮는다.
	for i in 90:
		var u := (i%45+.5)/45.
		var top := along_line(foot,u)+Vector3.UP*(1.85+.30*(i/45))+inward*(.55+.75*(i/45))
		leaf_mass(top,Vector3(.30,.26,.36),30,WOODS if i%3 else FERN,.5,1.1)
	for i in 30:
		var u := dice.randf()
		var top := along_line(foot,u)+Vector3.UP*1.78+inward*.35
		var fall := dice.randf_range(.1,.7) if i%4==0 else .1
		leaf_mass(top-Vector3.UP*fall*.4,Vector3(.26,.14+fall*.5,.2),16+int(20*fall),FERN,.3,.6)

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
	for title: String in ["LookoutCliff","LookoutBankWall","LookoutBankBlock"]:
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
	var frame := Basis(Vector3.UP,.55)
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
	var eye := Vector3(157.65,43.3,-205.01)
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
		piece(p+Vector3.UP*.01,Vector3(.20,.05,.20),"s#9b988f")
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
		span(a,c,.11,.20,"s#7f7d75")

# 기와 사이 좁은 윗방의 물결 함석 지붕. 붉은 칠이 벗겨져 녹이 넓게 번졌다.
func rusty_loft() -> void:
	# 너럭바위의 아래 끝을 받치는 큰 바위. 아랫집 지붕 옆까지 배를 내민다.
	bulk_rock(Vector3(158.65,40.12,-202.36),Vector3(1.10,1.50,.66),6095,Color(.36,.37,.38),72)
	for i in 10:
		leaf_mass(Vector3(157.7+.14*i,41.35-.05*i,-202.0+.12*sin(i*2.)),Vector3(.20,.12,.18),14,FERN,.25,.5)
	var slope := Basis(Vector3.UP,-.04)*Basis(Vector3.RIGHT,-.31)
	var pose := Transform3D(slope*Basis(Vector3.RIGHT,-PI*.5),Vector3(157.44,42.23,-199.91)+slope.y*.045)
	var tin := ribbed_skin("4a2a29",.076,.8,.05,.35,1.)
	tin.set_shader_parameter("rusty",.30)
	ribbed(pose,box_poly(-1.14,-1.45,1.14,1.45),[-1.45,0.02],tin,func(x: float,_r: int) -> float: return .13+.08*sin(x*4.3),"LookoutLoftTin")
	for x: float in [-.57,0.,.57]:
		piece(pose*Vector3(x,0,.016),Vector3(.045,2.88,.022),"4a3430",pose.basis)
	roof_mast(Vector3(158.2,43.7,-189.7))

# 아랫집 윗문. 흰 벽이던 박공을 누렇게 바랜 회벽으로 덮고, 그 아래에 기와 눈썹지붕을 달아 문을 가린다.
# 사진에는 문이 없고 큰 기와지붕만 보이지만 다리로 드나드는 길은 살린다. 벽 두께와 처마 길이는 추정이다.
func entry_eave() -> void:
	var a := Vector3(164.055,0,-205.62)
	var c := Vector3(163.745,0,-208.95)
	var u := a.direction_to(c)
	var out := u.cross(Vector3.UP)
	if out.x>0.:
		out = -out
	var wide := a.distance_to(c)
	var spot := func(x: float,y: float,z: float) -> Vector3: return a+u*x+out*z+Vector3.UP*y
	var gable := []
	var peak := 1.68
	for side: Array in [[.27,peak],[peak,3.02]]:
		var y0 := 41.95 if side[0]==.27 else 42.50
		var y1 := 42.50 if side[0]==.27 else 41.95
		var q := [spot.call(side[0],41.9,.035),spot.call(side[1],41.9,.035),spot.call(side[1],y1,.035),spot.call(side[0],y0,.035)]
		gable.append([q,[Vector2(side[0],0),Vector2(side[1],0),Vector2(side[1],y1-41.9),Vector2(side[0],y0-41.9)]])
	sheet(gable,stucco("dcc48e",0.,.35,.6,.6),"LookoutGable")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := (out*.92-Vector3.UP*.40).normalized()
	pantiles(tool,spot.call(-.25,42.02,.03),u,down,wide+.5,1.02,4,PackedVector2Array(),Color(.215,.225,.24),.85)
	tiled(tool,"LookoutEave",.85)
	span(spot.call(-.25,42.07,.05),spot.call(wide+.25,42.07,.05),.15,.13,"45474b")
	span(spot.call(-.25,41.585,.93),spot.call(wide+.25,41.585,.93),.05,.09,"4b3b34")
	for i in 9:
		var x := -.1+(wide+.2)*i/8.
		span(spot.call(x,41.94,.02),spot.call(x,41.56,.90),.045,.06,"4a3c32")
	for x: float in [.02,wide-.18]:
		span(spot.call(x,41.15,.03),spot.call(x,41.60,.80),.06,.06,"4a3c32")
	# 문 양옆의 바랜 널벽
	const WOOD := ["5a4d42","4f443b","665848","493e36","5f5347"]
	for part: Array in [[-.02,.44],[2.18,3.05]]:
		var n := roundi((float(part[1])-float(part[0]))/.12)
		for k in n:
			var x := lerpf(part[0],part[1],(k+.5)/n)
			var p: Vector3 = spot.call(x,40.45,.05)
			board(Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),p),Vector3(.114,2.95,.024),"w#"+WOOD[dice.randi()%5])

func board(pose: Transform3D,size: Vector3,tint: String) -> void:
	piece(pose.origin,size,tint,pose.basis)

# 아래 흰 집 용마루의 텔레비전 안테나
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
