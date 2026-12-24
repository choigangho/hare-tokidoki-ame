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
const RUST_PINK := "6d4341"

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
	dirt_risers()
	round_rock()
	deep_wood()
	path_edges(hill.view_rail)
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

# 갈림의 층계참은 골재가 드러난 시멘트 하나로 잇고, 북쪽 길은 흙이다.
func fork_floor_skin(village: Node3D) -> void:
	var landing := floor_cover(village,AABB(Vector3(157.5,40.55,-207.75),Vector3(7,1.2,5.65)),"LookoutLanding",func(v: Vector3) -> bool: return v.z<-203.2 or v.x<160.4)
	landing.material_override = cement_road(false,Color(.66,.67,.67))
	var path := floor_cover(village,AABB(Vector3(156.5,40.9,-227.),Vector3(12,2.6,19.25)),"LookoutPath",Callable(),-.05)
	path.material_override = HareScans.skin("dirt_path",2.,"8e8f92") if HareScans.ready(["dirt_path"]) else tinted(Color(.56,.49,.40),0.)
	if path.material_override is StandardMaterial3D:
		path.material_override.uv1_triplanar = true
		path.material_override.uv1_world_triplanar = true
		path.material_override.uv1_scale = Vector3.ONE/2.
		path.material_override.normal_scale = 1.5

# 가로 across칸, 세로 up칸으로 나눈 바위 겉. at(u, v)는 자리만 돌려주고, 튀어나온 결과 갈라진 틈은 여기서 새긴다.
# push(u, v)는 그 자리에서 바위가 자라는 쪽이다.
func crag(title: String,across: int,up: int,at: Callable,push: Callable,seed_index: int,tone: Color,rough := 1.,turned := false) -> void:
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
	node.material_override = grit_skin(1.9,1.1,.9,1.6,"stained_rock",.95)
	add_child(node)

# 점들을 거리에 맞춰 잇는 부드러운 줄
func along_line(points: Array,t: float) -> Vector3:
	var k := t*(points.size()-1)
	var i := clampi(floori(k),0,points.size()-2)
	return (points[i] as Vector3).cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],k-i)

# 계단 오른쪽은 물자국이 흐른 한 덩어리 바위벽이고, 왼쪽은 아래 지붕까지 비스듬히 흘러내린 너럭바위다.
func rock_face(lips: Array) -> void:
	const STONE := Color(.52,.51,.49)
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
		var back := .10*rise+.42*rise*rise+over*1.9
		return along_line(foot,u)+Vector3.UP*(h*rise+over*.35-1.1*smoothstep(.75,1.,over))+inward.call(u)*back,
		func(u: float,v: float) -> Vector3: return -(inward.call(u) as Vector3)*(1.-smoothstep(.70,.85,v))+Vector3.UP*.5*smoothstep(.70,.85,v),6010,STONE,.85,true)
	# 왼쪽 너럭바위
	var edge := []
	for i in range(45,17,-3):
		var lip: Array = lips[i]
		var end := 1 if float(lip[4])>float(lip[1]) else 4
		edge.append(Vector3(lip[end-1],lip[2]+.07,-float(lip[end])-inset(lip[end-1])+.03))
	crag("LookoutSlab",100,22,func(u: float,v: float) -> Vector3:
		var p := along_line(edge,u)
		return p+Vector3(-.12*v,swell(p.x,v)-.10*v-1.75*pow(v,1.7),2.6*v),
		func(_u: float,v: float) -> Vector3: return Vector3(0,.75,.45)*smoothstep(0.,.16,v),6080,STONE*1.05,.85)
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
	bulk_rock(Vector3(157.75,41.95,-210.25),Vector3(1.22,1.30,1.55),6060,Color(.36,.34,.32),60)
	bulk_rock(Vector3(157.95,41.55,-212.2),Vector3(.72,.80,.80),6061,Color(.34,.33,.31),36)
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
	# 회색 물받이 함
	var y: float = level_of.call(Vector2(159.25,-209.0))
	if is_finite(y):
		b(158.98,y+.13,-208.78,.62,.26,.42,"s#8d8f8c")
		b(158.98,y+.262,-208.78,.52,.01,.32,"2f3a2c")

# 가로등 둘레는 분홍 녹이 슨 쇠 난간이고, 흙길 가에는 무릎 높이의 흰 울타리와 삭은 함석이 선다.
func path_edges(points: Array) -> void:
	var line := []
	for row: Array in points:
		line.append(Vector3(row[0],row[2],-row[1]))
	var iron := line.filter(func(v: Vector3) -> bool: return v.z>-208.6)
	var low := line.filter(func(v: Vector3) -> bool: return v.z<=-208.2)
	for h: float in [.42,.84]:
		gear.pipe(iron.map(func(v: Vector3) -> Vector3: return v+Vector3.UP*h),.021,RUST_PINK,false)
	for i in range(0,iron.size(),2):
		tube(tubes,iron[i]+Vector3.UP*.40,.021,.90,RUST_PINK)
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

# 흙길의 낮은 단은 밟혀 무너진 흙턱이고, 군데군데 납작한 돌이 박혀 있다.
func dirt_risers() -> void:
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[158.66,207.75,41.21,161.67,207.99],[158.84,208.30,41.38,161.20,208.81],[159.02,208.90,41.54,160.93,209.30],[158.98,209.42,41.71,160.72,209.78],[158.95,209.93,41.88,160.54,210.26]]:
		var a := Vector2(q[0],q[1])
		var c := Vector2(q[3],q[4])
		for k in 3:
			var p := a.lerp(c,(k+dice.randf_range(.2,.8))/3.)
			bulk_rock(Vector3(p.x,float(q[2])-.055,-p.y-.02),Vector3(dice.randf_range(.12,.24),.055,.10),int(6200+q[1]*10+k),Color(.27,.25,.22),18)
		for k in 26:
			var t := dice.randf()
			t = .5+(t-.5)*absf(t-.5)*2.
			var p := a.lerp(c,t if dice.randf()<.3 else roundf(t)+(.5-t)*.35)
			tuft(blades,Vector3(p.x,float(q[2])-.03,-p.y+.03),dice.randf_range(.07,.2),0.)
	blade_mesh(blades,"LookoutRiserGrass")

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
	span(spot.call(-.25,41.585,.93),spot.call(wide+.25,41.585,.93),.05,.09,"7a3f34")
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
