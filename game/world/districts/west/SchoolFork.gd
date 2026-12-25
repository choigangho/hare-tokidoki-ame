extends RefCounted
## N098 학교 길. 두 계단 사이 좁은 삼각형에 낮은 돌과 덩굴이 붙어 있다.
const PIPE := "171b1c"
const ROSE := "96605a"

static func handrail(hill: HareHill,edge: PackedVector3Array,on_steps := false,shared_start := false,tint := PIPE) -> void:
	hill.wall_boundary(edge)
	# 윗참의 마지막 한 단에 기둥 두 개가 몰리지 않게 양 끝 사이를 고르게 나눈다.
	var upper := on_steps and edge[0].y>33.
	var landing := upper and edge[-1].z < -197.
	var bays := maxi(1,roundi((edge.size()-1)/4.))
	var posts := {}
	for i in edge.size():
		var p := edge[i]
		var support := i>0 if shared_start else (i%3==0 or i==edge.size()-1)
		if upper:
			var bay := roundi(float(i)*bays/(edge.size()-1))
			support = i==roundi(float(bay)*(edge.size()-1)/bays)
		if landing:
			support = i in [0,2,4,5]
		if support:
			if landing:
				hill.tube(posts,p-Vector3.UP*.148,.043,.46,"353b3d")
				hill.tube(posts,p+Vector3.UP*.38,.031,.044,"414746")
			hill.tube(posts,p+Vector3.UP*.415,.021 if upper else .028,.93,tint)
			hill.tube(posts,p+Vector3.UP*.085,.052,.09,"424440")
			# 단코 위에 걸친 기둥은 아래 단 앞판까지 매입한다.
			if on_steps:
				hill.tube(posts,p-Vector3.UP*.083,.034,.26,tint)
			hill.tube(posts,p+Vector3.UP*.868,.029 if upper else .042,.056,tint)
			if upper:
				hill.tube(posts,p+Vector3.UP*.897,.022,.008,"58605c")
		if i>0:
			for h: float in [.39,.85]:
				var width := .022 if upper and h<.5 else .034
				if landing or (not on_steps and p.z < -192.6):
					var d := p-edge[i-1]
					hill.tube(posts,p-d*.5+Vector3.UP*h,.019 if h>.5 else .014,d.length()+.009,
						tint,atan2(-d.x,d.y),asin(d.normalized().z))
				else:
					hill.span(edge[i-1]+Vector3.UP*h,p+Vector3.UP*h,width,width,tint)
	hill.finish_tubes(posts,14 if upper else 9)

# N098 180·225도. 전봇대 뒤 격자창과 맞배를 계단 옆 돌기단에 얹는다.
# 뒤쪽 길이는 기존 셔터와 제본소 옆문을 가리지 않는 범위에서 추정했다.
static func lane_gable(hill: HareHill) -> void:
	var face := Vector3(173.48,29.61,-189.86)
	var east := face+Vector3(.86,0,0)
	for level: float in [28.15,29.85]:
		var corner := Vector3(east.x,level,east.z)
		hill.wall_boundary(PackedVector3Array([corner+Vector3(-1.72,0,1.18),corner+Vector3.BACK*1.18,corner+Vector3.FORWARD*1.54]))
	if DisplayServer.get_name()=="headless":
		return
	hill.piece(face+Vector3(0,-1.24,-.77),Vector3(1.81,2.47,1.54),"ridge_stone")
	hill.piece(face+Vector3(0,.005,-.77),Vector3(1.86,.105,1.62),"817e74")
	hill.piece(face+Vector3(0,.87,-.77),Vector3(1.72,1.65,1.54),"school_oak")
	for x: float in [-.831,.831]:
		hill.piece(face+Vector3(x,.9,.035),Vector3(.128,1.73,.124),"4e3830")
	for i in 14:
		var x := (i-6.5)*.125
		var h := .58-.45*absf(x)
		hill.piece(face+Vector3(x,1.68+h*.5,-.77),Vector3(.124,h,1.544),"50382f" if i%3 else "644738")
	hill.piece(face+Vector3(0,.79,.026),Vector3(1.36,1.28,.04),"332d27")
	for i in 16:
		hill.piece(face+Vector3((i-7.5)*.087,.80,.068),Vector3(.032,1.28,.055),"806c51")
	for h: float in [.16,.67,1.42,1.69]:
		hill.piece(face+Vector3(0,h,.092),Vector3(1.72,.079,.083),"634a37")
	for z: float in [-.08,-1.22,-1.46]:
		hill.piece(east+Vector3(.032,.88,z),Vector3(.075,1.72,.093),"604637")
	hill.piece(east+Vector3(.034,.99,-.68),Vector3(.058,.86,.88),"333534")
	for y: float in [.53,1.45]:
		hill.piece(east+Vector3(.071,y,-.68),Vector3(.16,.083,1.01),"806346")
	for i in 9:
		hill.piece(east+Vector3(.082,.99,-1.08+.10*i),Vector3(.057,.87,.033),"886a51")
	# 기왓골이 처마와 나란히 끊기지 않게 양쪽 사면의 좌표를 맞춘다.
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	roof.set_material(preload("res://world/districts/west/LookoutBend.gd").tiles())
	var peak := face+Vector3(0,2.35,.31)
	var back := Vector3.FORWARD*2.02
	var pipes := {}
	for side: float in [-1.,1.]:
		var last := peak
		for j in range(1,6):
			var t := j*.2
			var next := peak+Vector3(1.12*side*t,-.56*t+.052*t*t,0)
			for v: Vector3 in [last,next,next+back,last,next+back,last+back]:
				roof.set_uv(Vector2(peak.z-v.z,absf(peak.x-v.x)*1.1)*.86)
				roof.set_normal(Vector3(side*.46,1,0).normalized())
				roof.add_vertex(v)
			hill.span(last-Vector3.UP*.065,next-Vector3.UP*.065,.116,.13,"48332a")
			last = next
		hill.span(last-Vector3.UP*.052,last+back-Vector3.UP*.052,.105,.112,"443b35")
		hill.piece((peak+last+back)*.5-Vector3.UP*.089,Vector3(1.22,.061,1.997),"463930",Basis(Vector3.BACK,-side*.426))
		for i in 11:
			hill.tube(pipes,last+Vector3(0,.005,-.095-.182*i),.049,.154,"535255",side*1.18)
	hill.span(peak,peak+back,.15,.124,"494853")
	hill.span(peak+Vector3.UP*.082,peak+back+Vector3.UP*.082,.104,.061,"616066")
	roof.generate_tangents()
	var cover := MeshInstance3D.new()
	cover.mesh = roof.commit()
	hill.add_child(cover)
	# 격자창 위 짧은 덧지붕과 받침목.
	hill.piece(face+Vector3(0,1.593,.213),Vector3(1.96,.074,.57),"514d4b",Basis(Vector3.RIGHT,.21))
	for j in 13:
		var x := (j-6)*.15
		hill.tube(pipes,face+Vector3(x,1.636,.21),.047,.58,"5c5956",0,1.78)
		hill.span(face+Vector3(x,1.51,.02),face+Vector3(x,1.425,.461),.048,.06,"5d4133")
	# 빗물은 처마에서 담 위 화단 안쪽 집수관으로 내린다.
	var outlet := east+Vector3(.163,1.94,-.096)
	hill.span(outlet,outlet+Vector3(.096,.092,0),.079,.078,"58483a")
	hill.tube(pipes,outlet-Vector3.UP*.966,.038,1.99,"574d42")
	for h: float in [.37,1.38]:
		var clamp_at := outlet-Vector3.UP*h
		hill.tube(pipes,clamp_at,.047,.044,"817971")
		hill.piece(clamp_at-Vector3.RIGHT*.071,Vector3(.132,.029,.039),"514f4b")
	hill.finish_tubes(pipes,9)
	var marks := HareMarks.new(98189)
	hill.add_child(marks)
	var base := Vector3(174.386,27.64,-191.39)
	marks.strip("foot",PackedVector3Array([base,base+Vector3.BACK*1.52]),Vector3.RIGHT,.6,.88)
	marks.finish()

# N098 교정 옆 비탈. 뿌리는 지형 삼각면에 묻고 피난계단과 길 사이에 잎을 겹친다.
static func school_verge(hill: HareHill) -> void:
	# 샛길 위 수국 옆 비탈에 심어 셔터 앞 길은 비우고 굽이 너머로 수관만 내민다.
	for row: Array in [[170.83,29.98,-180.91,.164,.465,.83],[179.,24.81,-195.,.193,.387,1.91],[179.5,24.44,-197.,.163,.304,-.43]]:
		hill.farm_trees.append(Vector2(row[0],row[2]))
		hill.tile_beds.append(["kusu",row[0],row[1],row[2],Vector3(row[3],row[4],row[3]),row[5]])
	for i in 6:
		var y: float = [25.71,25.74,25.9,26.23,26.09,26.18][i]
		hill.tile_beds.append(["shrub",178.5,y-.14,-193.-i,.56+.22*sin(i*1.72),i*2.43])
	# 셔터 앞 단과 길의 배수로 사이를 비우고 격자창 집 옆면만 연장한다.
	var edge := Vector3(174.81,27.63,-188.08)
	hill.wall_boundary(PackedVector3Array([edge-Vector3.RIGHT*.54,edge,edge+Vector3.FORWARD*2.66]))
	if DisplayServer.get_name()=="headless":
		return
	hill.piece(edge+Vector3(-.322,.92,-1.33),Vector3(.644,2.09,2.66),"ridge_stone")
	for i in 5:
		hill.piece(edge+Vector3(-.31,2.,-.266-.532*i),Vector3(.671,.097,.528),"827d71")
	for i in 4:
		hill.piece(edge+Vector3(-.096,2.31,-.07-.84*i),Vector3(.072,.68,.073),"483d36")
	for i in 7:
		hill.piece(edge+Vector3(-.052,2.107+.081*i,-1.33),Vector3(.028,.071,2.64),"625d58" if i%3 else "554e4a")
	hill.piece(edge+Vector3(-.084,2.666,-1.33),Vector3(.127,.04,2.69),"413e39")
	hill.piece(edge+Vector3(-.39,2.05,-1.33),Vector3(.48,.034,2.55),"483d31")
	var marks := HareMarks.new(98195)
	hill.add_child(marks)
	marks.strip("foot",PackedVector3Array([edge,edge+Vector3.FORWARD*2.66]),Vector3.RIGHT,.65,.89)
	marks.put("drip",edge+Vector3(.002,1.93,-.51),Vector3.RIGHT,Vector2(.76,1.62),.82)
	marks.finish()

# 샛길 아래 비스듬한 수로. 포장면에 투영한 덮개 위에 쇠살과 교체 철판을 얹는다.
static func fork_grate(hill: HareHill) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var a := Vector3(175.296,27.651,-183.375)
	var b := Vector3(174.68,27.662,-183.967)
	var along := a.direction_to(b)
	var side := along.cross(Vector3.UP).normalized()
	var frame := Basis(side,side.cross(along),-along)
	var mid := (a+b)*.5
	var length := a.distance_to(b)
	hill.piece(mid-Vector3.UP*.008,Vector3(.37,.021,length),"252723",frame)
	for sign_x: float in [-1.,1.]:
		hill.piece(mid+side*.18*sign_x,Vector3(.018,.021,length),"686965",frame)
		hill.piece(mid+side*.071*sign_x,Vector3(.008,.014,length),"737672",frame)
	for i in 31:
		var at := a.lerp(b,(i+.5)/31.)
		hill.piece(at+Vector3.UP*.005,Vector3(.35,.012,.008),"878986" if i%6 else "6e706c",frame)
	# 꺾이는 곳에서 강판을 쇠살과 직선 덮개 양쪽에 맞춰 자른다.
	var plate := Vector3(174.62,27.672,-184.205)
	var axis := Basis(Vector3.RIGHT,.03)
	var edge := PackedVector3Array([b+side*.188,b-side*.188,
		Vector3(174.416,0,-183.962),Vector3(174.438,0,-184.428),Vector3(174.811,0,-184.428)])
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	cap.set_material(hill.part_material("68483d"))
	for i in edge.size():
		var v := edge[i]
		v.y = plate.y+.03*(plate.z-v.z)
		edge[i] = v
	for i in edge.size():
		var u := edge[i]
		var v := edge[(i+1)%edge.size()]
		var drop := Vector3.DOWN*.022
		for vertex: Vector3 in [plate,u,v,u,u+drop,v,v,u+drop,v+drop]:
			cap.add_vertex(vertex)
	cap.generate_normals()
	var lid := MeshInstance3D.new()
	lid.mesh = cap.commit()
	hill.add_child(lid)
	var marks := HareMarks.new(98025)
	hill.add_child(marks)
	for i in 9:
		var at := plate+axis*Vector3(.121*cos(2.4*i),.006,.153*sin(i*2.4))
		marks.put("stain",at,axis.y,Vector2(.13,.146),.67,i*.71,Color("3a2924"))
	marks.finish()

static func bank(hill: HareHill) -> void:
	fork_grate(hill)
	lane_gable(hill)
	school_verge(hill)
	white_house(hill)
	# 왼쪽 샛길과 오른쪽 부채꼴 첫 단 사이에서 길 쪽으로 낮아진다.
	var rim := PackedVector3Array([Vector3(171.38,29.23,-183.35),Vector3(172.65,29.18,-183.35),
		Vector3(173.38,28.69,-183.34),Vector3(174.16,28.54,-183.33),
		Vector3(174.19,28.61,-184.92),Vector3(173.27,28.83,-185.32),
		Vector3(172.46,29.1,-185.8),Vector3(171.02,29.24,-185.82)])
	var wall := PackedVector3Array()
	# 바위와 옹벽, 풀과 나무는 SchoolStair.gd가 놓는다.
	for p in rim:
		wall.append(Vector3(p.x,27.86,p.z))
	hill.wall_boundary(wall)

# 샛길 옆 옹벽 모서리의 막는 선. 함석담과 옹벽은 SchoolStair.gd에 있다.
static func screen_wall(hill: HareHill,_edge: PackedVector3Array) -> void:
	hill.wall_boundary(PackedVector3Array([Vector3(171.15,29.5,-183.21),Vector3(172.87,29.2,-183.21),
		Vector3(172.87,29.2,-184.31)]))

# N067. 학교 쪽 옛 널담은 계단 바깥을 따라 돌고 손잡이는 그 안쪽을 지난다.
# B1967. 원래 짧은 다리는 문틀보다 남쪽에서 끝났다. 널담 안에서 돌아서 현관으로 간다.
const PORCH := Rect2(162.99,-207.74,1.08,2.42)
const PORCH_Y := 39.81

# 사진의 계단 가장자리는 턱이 없이 디딤돌 옆에 거친 시멘트가 한 뼘 드러날 뿐이다.
static func low_edge(hill: HareHill,path: PackedVector3Array) -> void:
	if DisplayServer.get_name()=="headless":
		return
	# 겉모습은 거친 돌로 LookoutStair.gd rough_edges()가 쌓는다. 여기서는 속을 채운다.
	for i in range(1,path.size()):
		hill.span(path[i-1]-Vector3.UP*.20,path[i]-Vector3.UP*.20,.12,.34,"6c675d")
	hill.set_meta("rough_edges",hill.get_meta("rough_edges",[])+[path])

static func school_entry(hill: HareHill,edge: PackedVector3Array) -> void:
	var upper := edge.slice(0,4)
	var lower := edge.slice(6)
	var door_side := PackedVector3Array([upper[-1],Vector3(163.01,PORCH_Y,-206.02),
		Vector3(163.01,PORCH_Y,-206.89),Vector3(163.01,PORCH_Y,-207.69),Vector3(163.87,PORCH_Y,-207.69)])
	var foot := PackedVector3Array([lower[0],Vector3(164.015,PORCH_Y,-205.17),
		Vector3(164.015,PORCH_Y,-205.88)])
	# 참의 둥근 난간 끝에서 끊기지 않게 잇는다.
	handrail(hill,PackedVector3Array([Vector3(162.14,41.04,-204.75)])+upper,false,false,ROSE)
	# 위쪽만 분홍이고 노란 집을 지나면 검은 난간이다(N062 45도, N067 0도).
	var turn := 0
	while turn<lower.size()-2 and lower[turn].z < -200.9:
		turn += 1
	handrail(hill,lower.slice(0,turn+1),false,false,ROSE)
	handrail(hill,lower.slice(turn),false,true)
	handrail(hill,door_side,false,true,"4b4a46")
	handrail(hill,foot,false,true,"4b4a46")
	low_edge(hill,upper)
	low_edge(hill,lower)
	hill.wall_boundary(PackedVector3Array([Vector3(164.04,PORCH_Y,-205.64),Vector3(163.83,PORCH_Y,-207.71)]))
	# 계단이 사진처럼 좁아져 벌어진 자리. 난간 사이 틈에서 윗문 앞 마루까지 다리를 잇는다.
	var start := Vector3(162.86,PORCH_Y,-203.16)
	var end := Vector3(163.50,PORCH_Y,-205.62)
	var out := start.direction_to(end)
	var walk := Basis(Vector3.UP.cross(out),Vector3.UP,out)
	# 마루 규칙은 벽에서 32cm 떨어진 곳부터 발을 받친다.
	hill.bridges.append({"origin":start-out*.32,"axis":walk,"left":-.40,"right":.40,"depth":start.distance_to(end)+.32})
	if DisplayServer.get_name()=="headless":
		return
	var middle := PORCH.get_center()
	hill.piece((start+end)*.5+out*.12-Vector3.UP*.085,Vector3(.78,.15,start.distance_to(end)-.24),"6b675f",walk)
	hill.piece(Vector3(middle.x,PORCH_Y-.095,middle.y),Vector3(PORCH.size.x,.19,PORCH.size.y),"6b675f")
	# 모서리의 기둥은 옛 다리 끝이 아닌 새 받침에 고정한다.
	hill.piece(Vector3(163.99,39.707,-205.215),Vector3(.164,.19,.279),"746e65")
	hill.piece(Vector3(163.024,39.846,-206.81),Vector3(.085,.072,1.83),"786f63")
	for at: Vector3 in [door_side[1],door_side[2],door_side[3],foot[1],foot[2]]:
		hill.piece(at+Vector3.UP*.042,Vector3(.11,.084,.11),"565553")
	for z: float in [-206.23,-207.38]:
		hill.span(Vector3(163.05,39.68,z),Vector3(163.99,38.78,z),.087,.087,"554e44")
		hill.piece(Vector3(163.54,39.59,z),Vector3(1.04,.11,.094),"554e44")
	for i in 6:
		hill.piece(Vector3(163.51,39.813,-205.62-i*.35),Vector3(.98,.008,.012),"605d54")

static func ridge(hill: HareHill,edge: PackedVector3Array) -> void:
	# N067 315도. 두 참에서 널담이 길 안으로 휘어 들어온다. 양 끝의 갈림과 현관은 유지한다.
	for i in edge.size():
		var z := -edge[i].z
		var inset := smoothstep(192.65,194.24,z)*(1.-smoothstep(198.5,201.2,z))
		edge[i].x -= inset*(.39+.13*smoothstep(196.,198.,z))
	school_entry(hill,edge)
	var ends := PackedVector3Array()
	for i in edge.size():
		var axis := edge[mini(i+1,edge.size()-1)]-edge[maxi(0,i-1)]
		ends.append(edge[i]+Vector3.UP.cross(axis).normalized()*.16)
	# 널담이 함석집 앞에서 한 번 꺾여 아래 계단 난간의 바깥으로 이어진다.
	var corner := PackedVector3Array([ends[-1],Vector3(169.26,33.62,-192.11),
		Vector3(169.58,33.45,-191.84),Vector3(170.25,32.88,-191.37),
		Vector3(170.93,32.27,-190.92),Vector3(171.60,31.66,-190.47),
		Vector3(172.04,31.26,-190.17),Vector3(172.59,31.06,-189.74)])
	hill.wall_boundary(corner)
	# N067 90·135도. 판자 안쪽 함의 앞면은 층계참을 향하고 아래 손잡이 밖에 놓인다.
	var box := Vector3(169.02,33.31,-191.82)
	upper_case(hill)
	hill.wall_boundary(PackedVector3Array([box+Vector3(-.115,0,-.16),box+Vector3(-.115,0,.16)]))
	if DisplayServer.get_name()=="headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 67023
	# 옛 직각 참이 빠진 자리. 널담 아래를 함석집 기단까지 석축으로 받친다.
	for i in range(1,corner.size()):
		var a := corner[i-1]
		var b := corner[i]
		var axis := (b-a)*Vector3(1,0,1)
		var basis := Basis.looking_at(axis)
		var n := ceili(axis.length()/.33)
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var base := Vector3(p.x,(p.y+26.9)*.5,p.z)-basis.x*.32
			hill.piece(base,Vector3(.73,p.y-26.9,axis.length()/n+.044),"school_rock",basis)
	# 아래 공터에서 함석집 처마 밑으로 바다가 비치던 틈까지 기단을 잇는다.
	hill.piece(Vector3(171.76,28.61,-190.86),Vector3(1.24,3.74,.65),"ridge_stone")
	ends.append_array(corner.slice(1))
	# 꺾인 널담과 옛 기단 사이의 삼각 틈 두 곳. 보행면 아래에서 석축을 잇는다.
	hill.piece(Vector3(168.99,29.92,-192.58),Vector3(1.20,5.93,1.12),"school_rock")
	hill.piece(Vector3(169.64,29.76,-191.65),Vector3(.88,5.69,.91),"school_rock")
	hill.piece(Vector3(169.93,29.70,-192.64),Vector3(1.44,5.43,1.49),"school_rock")
	# 널담 밖의 함석집과 잘라 낸 단 끝 사이를 지붕보다 낮은 기단으로 잇는다.
	hill.piece(Vector3(169.81,31.86,-193.69),Vector3(.42,3.19,1.89),"school_rock")
	landing_case(hill,box)
	for i in range(7,ends.size()):
		var a := ends[i-1]
		var b := ends[i]
		var flat := (b-a)*Vector3(1,0,1)
		var weathered := i>=edge.size()-1 or a.z> -197.5
		var n := maxi(1,roundi(flat.length()/(.074 if weathered else .080)))
		var upper := .80
		var basis := Basis.looking_at(flat)
		for h: float in [.23,upper]:
			hill.span(a+Vector3.UP*h-basis.x*.066,b+Vector3.UP*h-basis.x*.066,.036,.054,"3f3833")
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var height := rng.randf_range(1.16,1.26)
			if weathered:
				height -= .10
			var extra := .61 if i>=edge.size() else .0
			var size := Vector3(.032,height+extra,flat.length()/n-(rng.randf_range(.016,.034) if weathered else .013))
			var wood: String = ["school_oak","school_grey","school_ash"][rng.randi_range(0,2)]
			if weathered:
				wood = ["school_pale","school_silver","school_pale","school_grey"][rng.randi_range(0,3)]
			var board := basis*Basis(Vector3.RIGHT,rng.randf_range(-.034,.034))
			var center := p+Vector3.UP*((height-extra)*.5-.22)-basis.x*.033
			hill.piece(center,size,wood,board)
			if p.z> -195.:
				for y: float in [.23,upper]:
					var pin := center+board.y*(p.y+y-center.y)+board.x*.018
					hill.piece(pin,Vector3(.009,.015,.015),"453e37",board)

# 315도에서 보이는 윗참의 작은 함. 아랫길 함과 달리 정면은 내려가는 쪽을 향한다.
static func upper_case(hill: HareHill) -> void:
	var pose := Transform3D(Basis(Vector3.UP,-.29).scaled(Vector3(.86,.93,.86)),Vector3(167.81,34.38,-195.62))
	var rim := PackedVector3Array()
	for corner: Vector2 in [Vector2(-.16,-.14),Vector2(-.16,.14),Vector2(.16,.14),Vector2(.16,-.14),Vector2(-.16,-.14)]:
		rim.append(pose*Vector3(corner.x,0,corner.y))
	hill.wall_boundary(rim)
	if DisplayServer.get_name()=="headless":
		return
	var frame := pose.basis
	var marks := HareMarks.new(67315)
	hill.add_child(marks)
	marks.put("stain",pose*Vector3(.02,.004,.12),Vector3.UP,Vector2(.46,.32),.85)
	marks.put("rust",pose*Vector3(-.09,.332,.126),frame.z.normalized(),Vector2(.092,.173),.78)
	marks.finish()
	hill.piece(pose*Vector3(0,.116,0),Vector3(.331,.244,.286),"633e37",frame)
	hill.piece(pose*Vector3(0,.30,0),Vector3(.294,.154,.245),"8b5350",frame)
	hill.piece(pose*Vector3(0,.483,0),Vector3(.318,.28,.258),"535c64",frame)
	hill.piece(pose*Vector3(0,.49,.132),Vector3(.255,.224,.01),"384349",frame)
	for i in 6:
		hill.piece(pose*Vector3(-.118+.047*i,.49,.142),Vector3(.008,.221,.011),"77828c",frame)
		hill.piece(pose*Vector3(0,.39+.04*i,.142),Vector3(.249,.008,.011),"77828c",frame)
	for side: float in [-1.,1.]:
		hill.piece(pose*Vector3(.086*side,.642,0),Vector3(.19,.022,.31),"69737b",frame*Basis(Vector3.BACK,-side*.31))
		hill.piece(pose*Vector3(.056*side,.526,.153),Vector3(.14,.018,.013),"8b999f",frame*Basis(Vector3.BACK,-side*.64))
		hill.piece(pose*Vector3(.122*side,.446,.152),Vector3(.012,.111,.012),"8b999f",frame)
	hill.piece(pose*Vector3(0,.674,0),Vector3(.028,.021,.323),"76838c",frame)


# N067 널담 앞 함. 양쪽으로 접은 쇠판과 창살, 바닥 가까운 붉은 판을 나눠 둔다.
static func landing_case(hill: HareHill,box: Vector3) -> void:
	hill.piece(box+Vector3.DOWN*.095,Vector3(.188,.193,.30),"54483e")
	hill.piece(box+Vector3.UP*.31,Vector3(.215,.63,.333),"8f4843")
	hill.piece(box+Vector3.UP*.45,Vector3(.228,.35,.345),"758186")
	hill.piece(box+Vector3(-.118,.448,0),Vector3(.012,.281,.285),"374447")
	for i in 6:
		hill.piece(box+Vector3(-.129,.448,.1275-.051*i),Vector3(.011,.30,.009),"919899")
		hill.piece(box+Vector3(-.13,.575-.051*i,0),Vector3(.012,.009,.30),"959b99")
	hill.piece(box+Vector3(-.14,.443,0),Vector3(.012,.042,.13),"c5beac")
	for side: float in [-1.,1.]:
		hill.piece(box+Vector3(.253+.022*side,.355,.115*side),Vector3(.326+.044*side,.054,.035),"48413b")
		hill.piece(box+Vector3(0,.664,.094*side),Vector3(.287,.012,.218),"8c979e",Basis(Vector3.RIGHT,.47*side))
		hill.piece(box+Vector3(0,.606,.19*side),Vector3(.29,.029,.012),"68747b")
		hill.piece(box+Vector3(-.132,.25,.14*side),Vector3(.035,.064,.019),"574a42")
		hill.piece(box+Vector3(0,.27,.172*side),Vector3(.213,.014,.009),"613734")
	hill.piece(box+Vector3.UP*.714,Vector3(.295,.015,.023),"717a7e")
	# 함 아래 빗물 자국과 층계참을 가로지르는 불규칙한 보수선.
	var marks := HareMarks.new(67023)
	hill.add_child(marks)
	var seam := PackedVector3Array([Vector3(167.82,33.55,-191.67),Vector3(167.89,33.55,-191.39),
		Vector3(167.866,33.55,-191.26),Vector3(168.025,33.55,-190.85),Vector3(168.01,33.55,-190.71),
		Vector3(168.087,33.55,-190.41)])
	for i in range(1,seam.size()):
		var a := seam[i-1]
		var b := seam[i]
		var d := a.direction_to(b)
		marks.put("patch",a.lerp(b,.5),Vector3.UP,Vector2(.035+.009*sin(i),a.distance_to(b)+.10),.36,atan2(-d.x,-d.z),Color("87837a"))
	marks.put("crack",Vector3(168.1,33.55,-191.24),Vector3.UP,Vector2(.22,.29),1.25,.5)
	marks.put("stain",box+Vector3(-.112,.127,0),Vector3.LEFT,Vector2(.26,.2),.82)
	marks.put("lichen",Vector3(167.95,33.55,-191.55),Vector3.UP,Vector2(.22,.3),.9,.3,Color("666258"))
	marks.finish()

# 두 길 사이 주택 기초의 꺾인 모서리. 바깥면만 따라 붙여 양쪽 계단 폭을 보존한다.
static func buttress(hill: HareHill) -> void:
	# LN074 제본소 뒤 계단. 지붕과 계단 사이로 떨어지는 가장자리를 따라간다.
	var edge := PackedVector3Array([Vector3(163.68,35.88,-189.35),Vector3(164.45,35.87,-189.64),
		Vector3(165.53,35.36,-190.23),Vector3(166.26,34.85,-190.68),
		Vector3(167.03,34.35,-191.01),Vector3(167.44,34.01,-191.11)])
	hill.wall_boundary(edge)
	if DisplayServer.get_name()!="headless":
		var posts := {}
		for i in edge.size():
			hill.tube(posts,edge[i]+Vector3.UP*.334,.029,1.038,"544c42")
			if i>0:
				hill.span(edge[i-1]+Vector3.UP*.845,edge[i]+Vector3.UP*.845,.035,.033,"8d9b9a")
				hill.span(edge[i-1]+Vector3.UP*.33,edge[i]+Vector3.UP*.33,.029,.03,"584d43")
		hill.finish_tubes(posts,10)
		stair_boards(hill,edge)
		folded_roof(hill)
		upper_tiles(hill)
		landing_house(hill)
		# N067 북서쪽. 널담과 기와집 사이 비탈에서 전선 아래로 자란 두 그루.
		hill.tile_beds.append(["kusu",166.18,36.32,-201.82,Vector3(.108,.295,.101),1.36])
		hill.tile_beds.append(["kusu",165.43,37.14,-202.53,Vector3(.111,.264,.10),-.73])
		upper_window(hill)
		trailing_vines(hill)
	var trace := PackedVector2Array([Vector2(163.78,-190.76),Vector2(164.78,-191.65),
		Vector2(165.94,-192.62),
		Vector2(166.26,-193.56),Vector2(165.82,-194.22),Vector2(165.43,-195.58),Vector2(164.65,-197.06)])
	for i in range(1,trace.size()):
		var a := trace[i-1]
		var b := trace[i]
		var base := a.lerp(b,.5)
		var dir := Vector3(b.x-a.x,0,b.y-a.y)
		var frame := Basis.looking_at(dir)
		hill.piece(Vector3(base.x,35.23,base.y),Vector3(.193,3.67,dir.length()+.064),"school_rock",frame)
		# 윗집 아래로 튀어나온 덮개돌은 줄눈을 기준으로 쪼개 놓는다.
		var count := maxi(1,roundi(dir.length()/.42))
		for j in count:
			var at := a.lerp(b,(j+.5)/count)
			var reach := .30+.05*sin(j*4.+i)
			hill.piece(Vector3(at.x,37.06,at.y),Vector3(reach,.075,dir.length()/count-.012),"school_rock",
				frame*Basis(Vector3.RIGHT,.036*sin(j+i*3.)))
	# LN023 쪽에서는 손잡이가 석축 모서리에 바짝 붙어 오르고 빗물관 아래를 비운다.
	handrail(hill,PackedVector3Array([Vector3(166.42,33.88,-193.13),Vector3(166.48,34.21,-193.64),
		Vector3(166.08,34.38,-194.33),Vector3(165.82,34.38,-195.19),
		Vector3(165.37,35.21,-196.33),Vector3(165.03,35.38,-197.09)]),true)

	if DisplayServer.get_name()!="headless":
		stair_wear(hill,trace)
	# 제본소 뒤 창을 따라가는 검은 쇠창살.
	var pipes := {}
	var left := Vector3(165.05,37.29,-191.59)
	var right := Vector3(165.85,37.29,-192.27)
	for y: float in [0.,.46]:
		hill.span(left+Vector3.UP*y,right+Vector3.UP*y,.026,.026,PIPE)
	for j in 11:
		var at := left.lerp(right,j/10.)
		hill.tube(pipes,at+Vector3.UP*.23,.009,.46,PIPE)
		if j%5==0:
			hill.span(at,at+Vector3(-.26,0,-.29),.023,.025,PIPE)
	var bottom := Vector3(165.61,35.18,-192.02)
	var top := Vector3(165.81,36.96,-192.18)
	var drain := bottom.direction_to(top)
	hill.tube(pipes,(bottom+top)*.5,.034,top.distance_to(bottom),"c2c1b9",atan2(-drain.x,drain.y),asin(drain.z))
	for h: float in [.15,.94,1.53]:
		var ring := bottom.lerp(top,h/(top.y-bottom.y))
		hill.tube(pipes,ring,.042,.033,"5b5851",atan2(-drain.x,drain.y),asin(drain.z))
		hill.piece(ring+Vector3(-.07,0,-.065),Vector3(.032,.034,.15),"5b5851")
	hill.span(top,Vector3(165.36,37.26,-192.20),.068,.068,"b1b4b0")
	# 석축 모서리에서 윗길 배수관을 내려보낸다. 발판 위로 지나가는 이음쇠도 벽에 붙인다.
	var run := PackedVector3Array([Vector3(163.78,35.96,-190.76),Vector3(164.9,35.67,-191.53),
		bottom,Vector3(166.04,34.85,-192.49),Vector3(166.53,34.46,-192.62),Vector3(167.18,33.93,-192.30),Vector3(167.32,33.53,-192.28)])
	hill.wall_boundary(run)
	for i in range(1,run.size()):
		var a := run[i-1]
		var b := run[i]
		var axis := (b-a).normalized()
		var roll := atan2(-axis.x,axis.y)
		var pitch := asin(axis.z)
		# 끝을 계단 옆에 묻고 관 아래로 드러나던 단 측면을 받친다.
		if i>=2:
			var flat := (b-a)*Vector3(1,0,1)
			var frame := Basis.looking_at(flat)
			# 수직 옆면을 유지한 채 윗면만 관 경사와 나란하게 기울인다.
			var width := .34 if i<5 else .29
			var at := (a+b)*.5-frame.x*(width*.5-.107)
			frame.z = (a-b)/flat.length()
			hill.piece(at-Vector3.UP*.519,Vector3(width*.72,.94,flat.length()+.092),"45443f",frame)
			var offset := Vector3(.035,.026,-.085)
			hill.tube(pipes,(a+b)*.5+offset,.021,a.distance_to(b)+.018,"a7a598",roll,pitch)
		hill.tube(pipes,(a+b)*.5,.056,a.distance_to(b)+.024,"604a42",roll,pitch)
		hill.tube(pipes,b,.068,.093,"493b35",roll,pitch)
		hill.tube(pipes,(a+b)*.5,.062,.034,"80796b",roll,pitch)
		hill.span((a+b)*.5,(a+b)*.5+Vector3(-.14,0,-.12),.03,.035,"53504a")
	hill.finish_tubes(pipes,10)

# LN074 마지막 계단의 때와 낙엽. 석축의 돌과 디딤돌은 LookoutStair.gd가 놓는다.
static func stair_wear(hill: HareHill,trace: PackedVector2Array) -> void:
	var marks := HareMarks.new(74067)
	marks.name = "SchoolStairMarks"
	hill.add_child(marks)
	var lips: Array[Vector4] = [
		Vector4(164.206,-191.177,164.907,-189.665),Vector4(164.593,-191.522,165.341,-189.884),
		Vector4(164.871,-191.827,165.682,-190.056),Vector4(165.080,-192.124,166.030,-190.128),
		Vector4(165.258,-192.376,166.335,-190.140),Vector4(165.447,-192.645,166.612,-190.150),
		Vector4(165.590,-192.944,166.861,-190.160),Vector4(165.830,-192.998,167.121,-190.170),
		Vector4(166.164,-192.825,167.456,-190.031),Vector4(166.498,-192.644,167.762,-189.983),
		Vector4(166.824,-192.501,167.817,-190.446),Vector4(167.213,-192.261,167.824,-190.964),
		Vector4(167.547,-192.124,167.883,-191.390)]
	for i in lips.size():
		var q := lips[i]
		var y := 35.87-i*2.37/14.
		var a := Vector3(q.x,y,q.y)
		var b := Vector3(q.z,y,q.w)
		var across := (b-a).normalized()
		var down := Vector3.UP.cross(across)
		var line := PackedVector3Array([a,b])
		marks.strip("cap",line,down,.16,marks.rng.randf_range(.33,.68))
		marks.strip("dust",line,Vector3.UP,.117,.54,-down,Color("969590"))
		var at := a.lerp(b,marks.rng.randf_range(.37,.62))
		if i%3!=1:
			marks.put("stain",at-Vector3.UP*.084,down,Vector2(.47,.148),.43)
		marks.put("lichen",at-down*.104,Vector3.UP,Vector2(.174,.52),.74,atan2(-across.x,-across.z))
		# 발길이 닿는 가운데는 골재가 드러나고 물이 남는 모서리만 검게 물든다.
		for j in 5:
			var spot := a.lerp(b,(j+marks.rng.randf_range(.36,.64))*.2)
			var pale := j in [1,2,3]
			var hue := Color("858683") if pale else Color("292f26")
			var width := a.distance_to(b)*marks.rng.randf_range(.12,.23)
			var wear := marks.rng.randf_range(.18,.66)
			marks.put("lichen",spot-Vector3.UP*.082,down,Vector2(width,.154),wear,0.,hue)
			marks.put("lichen",spot-down*.084,Vector3.UP,Vector2(.155,width),wear,atan2(-across.x,-across.z),hue)
		if i in [4,7,10]:
			marks.put("leaves",a.lerp(b,.28)-down*.092,Vector3.UP,Vector2(.16,.34),1.,atan2(-across.x,-across.z))
		if i in [3,6,9,11]:
			marks.put("crack",at-Vector3.UP*.083,down,Vector2(.34,.16),1.5)
	# 석축 윗돌에서 흐르는 빗물과 처마 아래 그늘.
	var levels := PackedFloat32Array([35.86,35.48,34.39,33.89,34.12,34.64,35.39])
	for i in range(1,trace.size()):
		var a := Vector3(trace[i-1].x,37.02,trace[i-1].y)
		var b := Vector3(trace[i].x,37.02,trace[i].y)
		var face := (b-a).cross(Vector3.UP).normalized()
		var offset := face*.097
		var foot_a := a+offset
		var foot_b := b+offset
		foot_a.y = levels[i-1]
		foot_b.y = levels[i]
		marks.strip("foot",PackedVector3Array([foot_a,foot_b]),face,.88,.97)
		marks.put("lichen",foot_a.lerp(foot_b,.43)+Vector3.UP*.32,face,Vector2(.46,.55),.76,0.,Color("47482d"))
		marks.strip("cap",PackedVector3Array([a+offset,b+offset]),face,.56,.63)
		marks.put("drip",a.lerp(b,.48)+offset,face,Vector2(a.distance_to(b)*.78,1.6),.5)
	marks.finish()

# N067 225도. 손잡이 밖의 널판이 아래 기와와 계단 옆면 사이를 막는다.
static func stair_boards(hill: HareHill,edge: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 67074
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		var flat := (b-a)*Vector3(1,0,1)
		var basis := Basis.looking_at(flat)
		var n := roundi(flat.length()/.095)
		for j in n:
			var tip := a.lerp(b,(j+.5)/n)+basis.x*.051+Vector3.UP*rng.randf_range(.73,.81)
			var wood: String = ["school_oak","school_silver","school_silver","school_grey"][rng.randi_range(0,3)]
			hill.piece(tip-Vector3.UP*.584,Vector3(.031,1.168,flat.length()/n-.009),wood,
				basis*Basis(Vector3.RIGHT,rng.randf_range(-.023,.023)))
			hill.piece(tip-basis.x*.019-Vector3.UP*.114,Vector3(.012,.016,.016),"96918a",basis)
		hill.span(a+Vector3.UP*.685,b+Vector3.UP*.685,.038,.043,"51483f")

static func surface(tint: String) -> Material:
	var mat := StandardMaterial3D.new()
	if tint=="school_white":
		mat.albedo_texture = HarePictures.gen("p_plaster_smooth","Color")
		mat.normal_enabled = true
		mat.normal_texture = HarePictures.gen("p_plaster_smooth","NormalGL")
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.41
		return mat
	var rock := tint=="school_rock"
	var key := "p_stone_ishigaki" if rock else "p_wood_vertical"
	mat.albedo_texture = HarePictures.gen(key,"Color")
	mat.normal_enabled = true
	mat.normal_texture = HarePictures.gen(key,"NormalGL")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*.54 if rock else Vector3(.32,.67,.32)
	mat.albedo_color = Color(1.48,1.41,1.27) if rock else Color("676366" if tint=="school_oak" else "514d50")
	if tint in ["school_silver","school_grey"]:
		mat.albedo_color = Color("828d96" if tint=="school_silver" else "707a83")
	elif tint in ["school_pale","school_tan"]:
		mat.albedo_color = Color(.62,.64,.65) if tint=="school_pale" else Color(.78,.66,.56)
	# 볕에 바랜 널. 스캔한 회색 널이 있으면 그 결을 쓴다.
	if not rock and HareScans.ready(["grey_planks"]):
		mat.albedo_texture = HareScans.picture("grey_planks","Color")
		mat.normal_texture = HareScans.picture("grey_planks","NormalGL")
		mat.normal_scale = 1.6
		mat.uv1_scale = Vector3.ONE*.5
		mat.albedo_color = Color({"school_silver":"b3bcc6","school_grey":"939ca8","school_oak":"7b7f87"}.get(tint,"8b919a"))
		if tint in ["school_pale","school_tan"]:
			mat.albedo_color = Color(.69,.72,.77) if tint=="school_pale" else Color(.90,.79,.70)
	return mat

# N067. 제본소 아래 출입구와 분리된 윗집의 박공면. 벽 두 모서리 사이에 창을 맞춘다.
static func upper_window(hill: HareHill) -> void:
	var a := Vector3(169.48,35.55,-186.79)
	var b := Vector3(168.08,35.55,-189.39)
	var along := (b-a).normalized()
	var frame := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var origin := a.lerp(b,.435)
	hill.piece(origin+frame.z*.033,Vector3(1.54,1.45,.08),"443f39",frame)
	for side: float in [-1.,1.]:
		hill.piece(origin+frame*Vector3(side*.368,0,.085),Vector3(.703,1.302,.025),"696960" if side<0 else "586167",frame)
		for h: float in [-.688,.688]:
			hill.piece(origin+frame*Vector3(side*.38,h,.109),Vector3(.76,.053,.05),"c4baa7",frame)
	for x: float in [-.742,0.,.742]:
		hill.piece(origin+frame*Vector3(x,0,.112),Vector3(.058,1.394,.056),"c8bda7",frame)
	var slope := frame*Basis(Vector3.RIGHT,.19)
	hill.piece(origin+frame*Vector3(0,.797,.278),Vector3(1.88,.065,.61),"716d5d",slope)
	hill.piece(origin+frame*Vector3(0,.746,.554),Vector3(1.89,.064,.054),"52483e",slope)
	for y: float in [-.662,-.182]:
		hill.piece(origin+frame*Vector3(0,y,.235),Vector3(1.556,.032,.05),"69685b",frame)
		for x: float in [-.746,.746]:
			hill.piece(origin+frame*Vector3(x,y,.12),Vector3(.046,.039,.24),"69685b",frame)
	for i in 13:
		hill.piece(origin+frame*Vector3((i-6)*.124,-.422,.235),Vector3(.018,.48,.018),"938d7c",frame)
	# 처마 아래 환기구와 회벽 줄눈은 박공 끝에서 옆면까지 돌아간다.
	var vent := a.lerp(b,.5)+frame*Vector3(0,1.509,.02)
	hill.piece(vent,Vector3(.264,.18,.041),"423d32",frame)
	for i in 3:
		hill.piece(vent+frame*Vector3(0,.058-i*.057,.033),Vector3(.28,.019,.033),"807662",frame)
	for h: float in [-.94,.71]:
		hill.piece(b+frame*Vector3(0,h,-1.86),Vector3(.014,.012,3.72),"938b7b",frame)
	var pipes := {}
	var pipe := b+frame*Vector3(.062,0,-.052)
	var hopper := b+frame*Vector3(.668,.76,.117)
	hill.tube(pipes,pipe-Vector3.UP*.48,.037,1.91,"c0beb1")
	for h: float in [-1.13,-.15,.36]:
		hill.tube(pipes,pipe+Vector3.UP*h,.046,.044,"797567")
		hill.span(pipe+Vector3.UP*h,b+frame*Vector3(-.02,h,-.052),.026,.038,"777362")
	hill.finish_tubes(pipes,10)
	hill.span(pipe+Vector3.UP*.43,hopper,.057,.057,"c0beb1")
	hill.piece(hopper,Vector3(.145,.129,.163),"b6b5a6",frame)

# 두 골목의 높이차로 드러난 옆벽에서 자라서 낮은 지붕 쪽으로 처진다.
# 큰 잎 한 장 자리에 잔잎 넷을 흩어 빽빽한 덤불로 보이게 한다.
static func small_leaf(vine: Object,at: Vector3,size: float,color: Color,side: float,turn: float) -> void:
	var rng: RandomNumberGenerator = vine.leaves.rng
	for k in 4:
		var off := Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.8,.8),rng.randf_range(-1.,1.))*size*.95
		vine.heart(at+off,size*rng.randf_range(.36,.56),color.darkened(rng.randf()*.28),side+rng.randf_range(-.6,.6),turn+rng.randf_range(-.9,.9))

static func trailing_vines(hill: HareHill) -> void:
	var vine := preload("res://world/nature/Glory.gd").new()
	hill.add_child(vine)
	var rng := vine.leaves.rng
	rng.seed = 67019
	for i in 23:
		var t := i/22.
		var root := Vector3(166.76-2.43*t,34.81+1.23*t+.17*sin(t*16.),-189.49+.81*t)
		var radius := rng.randf_range(.21,.43)
		var color := Color("41682e").lerp(Color("7da04a"),rng.randf())
		for k in 44:
			var theta := k*2.4
			var r := radius*sqrt(rng.randf())
			var at := root+Vector3(cos(theta)*r,rng.randf_range(-.21,.31),sin(theta)*r)
			small_leaf(vine,at,rng.randf_range(.067,.145),color.lightened(rng.randf()*.07),cos(theta),sin(theta))
		if i%2==0:
			var length := rng.randf_range(.74,1.61)
			for j in 22:
				var f := j/21.
				var at := root+Vector3(.1*sin(7.*f+i),-f*length,-.15-.04*f)
				small_leaf(vine,at,.136-.064*f,color,cos(j),sin(j)*.79)
	# 널담 바깥 덩굴은 아래로 처지고, 일부 새순만 손잡이 위로 올라온다.
	for i in 18:
		var t := i/17.
		var center := Vector3(167.27-2.64*t,34.95+1.48*t+.18*sin(14.*t)-.63*smoothstep(.71,1.,t),-190.25+1.09*t)
		var radius := rng.randf_range(.26,.47)
		var shade := Color("456f30").lerp(Color("86ad50"),rng.randf()*.67)
		for j in 60:
			var angle := 2.4*j
			var r := radius*sqrt(rng.randf())
			var at := center+Vector3(cos(angle)*r,rng.randf_range(-.44,.29),sin(angle)*r)
			small_leaf(vine,at,rng.randf_range(.052,.123),shade.lightened(.08*maxf(0.,at.y-center.y)),cos(angle),sin(angle))
	# 창 아래를 비우고 널담 뒤로 수풀의 높낮이를 나눈다.
	for i in 13:
		var t := i/12.
		var root := Vector3(167.56-2.56*t,34.26+.51*t,-189.97+.99*t)
		var crown := root+Vector3(.08*sin(i),.49+.67*t+.18*sin(i*1.17),-.035)
		# 낮은 처마 안쪽으로 들어가는 가지는 기와 밑에서 멈춘다.
		crown.y = minf(crown.y,35.87)
		hill.span(root,crown,.019,.017,"494632")
		for j in 6:
			var angle := 2.4*j+i
			var end := crown+Vector3(.29*cos(angle),.19*sin(angle*2.),.21*sin(angle))
			hill.span(root.lerp(crown,.55),end,.009,.01,"535036")
			var green := Color("203b21").lerp(Color("769843"),rng.randf_range(.12,.86))
			for k in 21:
				var d := sqrt(rng.randf())*.24
				var at := end+Vector3(d*cos(2.4*k),rng.randf_range(-.19,.21),d*sin(2.4*k))
				small_leaf(vine,at,rng.randf_range(.043,.094),green,cos(k),sin(k))
	# 낮은 지붕 모서리에서 계단 옆으로 흘러내리는 잎은 손잡이 뒤에 둔다.
	for i in 15:
		var start := Vector3(166.54+.111*i,34.52+.13*sin(i),-189.41-.053*i)
		var length := rng.randf_range(.37,1.34)
		for j in 31:
			var t := j/30.
			var at := start+Vector3(rng.randf_range(-.12,.12),-length*t,rng.randf_range(-.14,.07))
			var color := Color("4a7434").lerp(Color("84a94f"),rng.randf()*.72)
			small_leaf(vine,at,.141-.058*t,color,sin(j),cos(j)*.85)
	# 맨 아래 기둥 뒤로 늘어진 덩굴과 빗물관 밑 돌 틈에서 자란 작은 잎.
	for root: Vector3 in [Vector3(167.49,34.12,-190.75),Vector3(167.23,34.45,-190.62),
			Vector3(166.97,34.59,-190.45),Vector3(165.58,35.02,-191.91),
			Vector3(166.11,34.62,-192.39),Vector3(165.76,35.09,-192.08),
			Vector3(166.46,34.39,-192.46),Vector3(166.53,33.91,-192.87)]:
		var hedge := root.z > -191.
		var radius := .26 if hedge else .093
		for j in (108 if hedge else 26):
			var d := sqrt(rng.randf())*radius
			var at := root+Vector3(d*cos(j),radius*rng.randf_range(-.3,1.3),d*sin(j))
			if not hedge or j%3==0:
				hill.span(root-Vector3.UP*radius*.42,at,.004,.004,"475431")
			var color := Color("244220").lerp(Color("7b9439"),rng.randf())
			small_leaf(vine,at,radius*rng.randf_range(.23,.5),color,sin(j),cos(j))
	# 널담 바깥 비탈은 땅까지 덤불로 두툼하게 덮인다(N067 180도). 안쪽은 짙고 겉에 밝은 새잎이 난다.
	for row in 3:
		for i in 13:
			var t := i/12.
			var center := Vector3(168.02-2.35*t+.24*row,34.22+1.02*t-.46*row+.13*sin(i*1.9),-190.42+1.05*t+.27*row)
			var wide := Vector3(.42,.38,.40)*(1.+.22*sin(i*2.7+row))
			for j in 64:
				var up := rng.randf_range(-.7,1.)
				var a := rng.randf()*TAU
				var out := Vector3(sqrt(1.-up*up)*cos(a),up,sqrt(1.-up*up)*sin(a))
				var depth := .55+.5*sqrt(rng.randf())
				var hue := Color("27431f").lerp(Color("7ea14c"),clampf((depth-.75)*2.6+.25*up,0.,1.)*rng.randf_range(.5,1.))
				small_leaf(vine,center+out*wide*depth,rng.randf_range(.085,.15),hue,out.x+rng.randf_range(-.3,.3),out.z+rng.randf_range(-.3,.3))
	# 난간 끝기둥 옆의 돌단까지 넘어온 무더기
	for q: Vector4 in [Vector4(167.98,33.95,-190.42,.36),Vector4(167.72,33.92,-190.30,.34),Vector4(167.50,34.02,-190.16,.32),Vector4(168.12,33.50,-190.52,.34),Vector4(167.82,33.50,-190.48,.28)]:
		for j in 110:
			var up := rng.randf_range(-.8,1.)
			var a := rng.randf()*TAU
			var out := Vector3(sqrt(1.-up*up)*cos(a),up,sqrt(1.-up*up)*sin(a))
			var hue := Color("2b4822").lerp(Color("7a9d48"),clampf(.3+.6*up,0.,1.)*rng.randf())
			small_leaf(vine,Vector3(q.x,q.y,q.z)+out*q.w*(.6+.45*rng.randf()),rng.randf_range(.08,.14),hue,out.x,out.z)
	vine.finish_vines()

# N067 315도. 널담 너머 낮은 누런 집. 사진에 안 보이는 뒷벽은 윗집까지로 추정한다.
static func landing_house(hill: HareHill) -> void:
	var axis := Basis(Vector3.UP,-.515)
	var face := Transform3D(axis,Vector3(168.11,35.21,-200.49))
	var plaster := "e2c18a"
	var trim := "806247"
	# 윗집의 기와 내림마루와 낮은 처마가 만나는 곳의 접힌 빗물막이.
	var flashing := Basis(Vector3.RIGHT,.334)*Basis(Vector3.UP,-.03)
	for side: float in [-1.,1.]:
		var deck := flashing*Basis(Vector3.BACK,-side*.43)
		hill.piece(Vector3(167.36,38.93,-202.03)+flashing*Vector3(.105*side,-.05,-.34),
			Vector3(.249,.041,1.04),"666565",deck)
	hill.piece(Vector3(167.36,38.93,-202.03)+flashing*Vector3(0,.016,-.34),Vector3(.044,.037,1.05),"787778",flashing)
	hill.piece(face*Vector3(0,-.44,-1.13),Vector3(3.13,7.8,2.26),plaster,axis)
	# 계단 쪽의 낮은 처마와 좁은 창.
	for x: float in [-1.51,1.51]:
		hill.piece(face*Vector3(x,1.84,.006),Vector3(.076,3.19,.068),"bd9b6b",axis)
	for z: float in [-.73,-1.69]:
		hill.piece(face*Vector3(-1.579,2.12,z),Vector3(.067,.87,.75),trim,axis)
		hill.piece(face*Vector3(-1.617,2.12,z),Vector3(.019,.78,.64),"545958",axis)
		hill.piece(face*Vector3(-1.636,2.12,z),Vector3(.025,.79,.036),"b7aea1",axis)
	hill.piece(face*Vector3(.70,2.56,.043),Vector3(1.36,.82,.092),"806952",axis)
	hill.piece(face*Vector3(.70,2.56,.10),Vector3(1.25,.72,.036),"545965",axis)
	for x: float in [.105,.70,1.296]:
		hill.piece(face*Vector3(x,2.56,.132),Vector3(.04,.78,.035),"bab2a8",axis)
	hill.piece(face*Vector3(.70,3.04,.112),Vector3(1.46,.058,.237),"af8c61",axis)
	# 맞배 끝을 판벽 위에 닫고 기와 양 끝을 처마보다 약간 길게 낸다.
	for i in 14:
		var w := 3.13*(1.-(i+.5)/14.)
		hill.piece(face*Vector3(0,3.46+(i+.5)*.043,-1.13),Vector3(w,.044,2.26),plaster,axis)
	for side: float in [-1.,1.]:
		var pitch := axis*Basis(Vector3.BACK,-side*.373)
		hill.piece(face*Vector3(side*.935,3.72,-1.01),Vector3(2.04,.118,2.84),"645d51",pitch)
		hill.piece(face*Vector3(side*.935,3.65,.38),Vector3(2.04,.13,.104),trim,pitch)
		hill.piece(face*Vector3(side*.935,3.57,.288),Vector3(1.97,.068,.119),"d5b989",pitch)
		hill.piece(face*Vector3(side*1.84,3.302,-1.01),Vector3(.11,.117,2.88),trim,axis)
	hill.piece(face*Vector3(0,4.118,-1.01),Vector3(.14,.143,2.92),"554e47",axis)
	# 붉은 함석 차양 아래 세로살 문. 기둥은 계단 난간 밖에 세운다.
	hill.piece(face*Vector3(-.41,.20,.426),Vector3(1.82,3.28,.87),"523c32",axis)
	for i in 19:
		hill.piece(face*Vector3(-1.23+.091*i,.8,.879),Vector3(.043,1.99,.062),"957456",axis)
	for h: float in [.31,1.24,1.77]:
		hill.piece(face*Vector3(-.41,h,.916),Vector3(1.83,.044,.052),trim,axis)
	hill.piece(face*Vector3(.7,2.23,.157),Vector3(1.38,.049,.072),"504c43",axis)
	for i in 9:
		hill.piece(face*Vector3(.10+.15*i,2.38,.176),Vector3(.019,.29,.028),"61574a",axis)
	hill.piece(face*Vector3(.70,2.529,.177),Vector3(1.27,.026,.041),"544f44",axis)
	var slope := axis*Basis(Vector3.RIGHT,.145)
	hill.piece(face*Vector3(-.19,2.03,.59),Vector3(2.24,.084,1.26),"a94236",slope)
	hill.piece(face*Vector3(-.19,1.924,1.212),Vector3(2.28,.081,.055),"cb5039",axis)
	for i in 10:
		hill.piece(face*Vector3(-1.23+.23*i,2.073,.59),Vector3(.016,.019,1.25),"9c382a",slope)
	for x: float in [-1.24,-.38,.59]:
		hill.piece(face*Vector3(x,1.935,.59),Vector3(.075,.11,1.22),"513729",slope)


# B1996. 계단에서 본 기와집은 맞배 앞에 한 번 더 기와를 내고 그 아래로 창이 보인다.
static func upper_tiles(hill: HareHill) -> void:
	var frame := Basis(Vector3.UP,-.515)
	var face := Transform3D(frame,Vector3(170.83,36.54,-197.56))
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	tiles.set_material(preload("res://world/districts/west/LookoutBend.gd").tiles())
	var ridge := face*Vector3(0,1.42,.035)
	for side: float in [-1.,1.]:
		var end := face*Vector3(side*3.16,-.045,.035)
		hill.span(ridge,end,.092,.112,"685545")
		hill.span(ridge+frame.z*.052,end+frame.z*.052,.037,.046,"96836b")
	hill.piece(ridge+Vector3.UP*.105,Vector3(.246,.25,.246),"514e48",frame)
	# 네 줄로 갈수록 기울기를 풀고 양 끝을 조금 들어 올린다.
	for i in 28:
		for j in 4:
			for v: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var t := (j+v.y)*.25
				var x := ((i+v.x)/14.-1.)*(2.69+.46*t)
				var y := .41-.67*t+.11*t*t+.18*pow(absf(x)/3.15,5.)
				tiles.set_normal((frame*Vector3(0,1,.67-.22*t)).normalized())
				tiles.set_uv(Vector2(x*.72,t*.71))
				tiles.add_vertex(face*Vector3(x,y,.19+t*.88))
	hill.piece(face*Vector3(0,-.085,.166),Vector3(5.32,.43,.78),"554436",frame)
	for i in 42:
		var x := (i-20.5)*.15
		var lift := .18*pow(absf(x)/3.15,5.)
		hill.span(face*Vector3(x,.041+lift,.74),face*Vector3(x,-.147+lift,1.09),.079,.068,"555452")
		hill.piece(face*Vector3(x,-.155+lift,1.1),Vector3(.105,.092,.038),"666563",frame)
		hill.piece(face*Vector3(x,-.241+lift,1.01),Vector3(.154,.105,.106),"483e36",frame)
	# 널담 너머로 보이는 낮은 맞배. 안쪽 길이는 본채 접점까지 추정했다.
	var peak := Vector3(170.58,35.28,-195.54)
	var back := -frame.z*2.12
	for side: float in [-1.,1.]:
		var foot := peak+frame.x*side*1.33-Vector3.UP*.62
		for v: Vector3 in [peak,foot,foot+back,peak,foot+back,peak+back]:
			tiles.set_uv(Vector2((v-peak).dot(frame.z),absf((v-peak).dot(frame.x)))*.86)
			tiles.set_normal((frame*Vector3(side*.466,1,0)).normalized())
			tiles.add_vertex(v)
		hill.span(peak-Vector3.UP*.07,foot-Vector3.UP*.07,.116,.132,"66503b")
		hill.span(foot,foot+back,.1,.11,"575454")
		hill.piece((peak+foot+back)*.5-Vector3.UP*.084,Vector3(1.46,.09,2.08),"514537",frame*Basis(Vector3.BACK,-side*.436))
	hill.span(peak,peak+back,.145,.145,"535352")
	for i in 19:
		var h := 2.32-absf(i-9)*.056
		hill.piece(peak+frame.x*(i-9)*.121+back*.48+Vector3.UP*(h*.5-2.51),Vector3(.12,h,1.72),"school_ash",frame)
	tiles.generate_tangents()
	var roof := MeshInstance3D.new()
	roof.mesh = tiles.commit()
	hill.add_child(roof)
	# 윗창과 처마 아래 세로 판벽.
	for i in 35:
		var x := (i-17)*.133
		hill.piece(face*Vector3(x,-1.54,-.241),Vector3(.132,2.69,.078),"school_tan" if i%4 else "school_pale",frame)
	var window := face*Vector3(-.65,-1.12,-.147)
	hill.piece(window,Vector3(1.08,.69,.123),"877d6c",frame)
	hill.piece(window+frame.z*.067,Vector3(.972,.571,.038),"495656",frame)
	hill.piece(window+frame.z*.096,Vector3(.037,.607,.032),"948977",frame)
	hill.piece(window-Vector3.UP*.339+frame.z*.079,Vector3(1.18,.067,.186),"635041",frame)


# B1997. 기존 박공을 바탕으로 능선과 나란한 얇은 함석 여섯 장을 겹쳐 덮는다.
static func folded_roof(hill: HareHill) -> void:
	var skin := preload("res://world/buildings/Border.gd").new()
	var peak_a := Vector3(171.851,34.499,-190.25)
	var peak_b := Vector3(172.122,34.551,-195.932)
	for side in 2:
		var foot_a := Vector3(169.846,33.80,-191.54) if side==0 else Vector3(174.25,33.65,-191.071)
		var foot_b := Vector3(169.95,33.80,-195.77) if side==0 else Vector3(174.75,33.65,-196.127)
		# 계단 쪽 처마의 꺾인 끝선과 그 안쪽에 물린 판벽. 출입구와 담은 그대로 둔다.
		var rake := peak_a-foot_a
		var across := Vector3(rake.x,0,rake.z)
		var axis := Basis.looking_at(across)
		var count := ceili(across.length()/.129)
		for j in count:
			var point := foot_a.lerp(peak_a,(j+.5)/count)-Vector3(0,0,.26)
			var height := point.y-32.16
			var wood: String = ["school_oak","school_oak","school_ash","school_oak","school_oak","school_oak","school_grey"][(j*j+side+floori(j*.33))%7]
			hill.piece(point-Vector3.UP*(height*.5+.018),Vector3(.049,height,across.length()/count+.001),wood,axis)
		# 박공 밑을 기와 뒤채까지 내려 막고, 끝판이 허공에 뜨지 않게 받침을 잇는다.
		var center := foot_a.lerp(peak_a,.5)
		center.y = 32.16
		hill.piece(center-Vector3.BACK*.26,Vector3(.136,.12,across.length()+.031),"504136",axis)
		hill.piece(center-Vector3(.0,1.01,.38),Vector3(.29,2.03,across.length()),"school_white",axis)
		if side==1:
			var light := center+Vector3(.0,.724,-.204)
			hill.piece(light,Vector3(.064,.68,1.17),"4a3730",axis)
			hill.piece(light-axis.x*.041,Vector3(.028,.558,1.06),"35454a",axis)
			for k in 7:
				hill.piece(light-axis.x*.076+axis.z*(k-3)*.17,Vector3(.046,.59,.023),"796657",axis)
			for h: float in [-.31,.31]:
				hill.piece(light+Vector3.UP*h-axis.x*.063,Vector3(.155,.065,1.21),"675043",axis)
			hill.piece(Vector3(174.09,31.72,-191.55),Vector3(.31,3.46,.65),"school_oak")
			hill.piece(Vector3(174.126,33.57,-191.69),Vector3(.265,.16,.846),"503e36")
		hill.span(foot_a-Vector3.UP*.068,peak_a-Vector3.UP*.068,.071,.117,"554739")
		hill.span(foot_a,peak_a,.083,.029,"868282")
		hill.span(foot_a-Vector3.UP*.115,peak_a-Vector3.UP*.115,.082,.024,"39312a")
		for i in 6:
			var a := foot_a.lerp(peak_a,i/6.)
			var b := foot_b.lerp(peak_b,i/6.)
			var c := foot_b.lerp(peak_b,(i+1)/6.)
			var d := foot_a.lerp(peak_a,(i+1)/6.)
			var color := Color("a39a99").darkened(.016*((i*5)%4))
			skin.face(a,b,c,color.darkened(.08),color)
			skin.face(a,c,d,color.darkened(.08),color)
			hill.span(a,b,.012,.012,"534c49")
			hill.span(a-Vector3.UP*.021,d-Vector3.UP*.021,.049,.06,"766c64")
		hill.span(foot_a-Vector3.UP*.04,foot_b-Vector3.UP*.04,.06,.092,"665d54")
	hill.span(peak_a,peak_b,.095,.055,"817978")
	var roof := MeshInstance3D.new()
	roof.mesh = skin.mesh_from_faces()
	var mat := roof.mesh.surface_get_material(0) as StandardMaterial3D
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*.42
	mat.albedo_texture = HarePictures.gen("p_paint_metal","Color")
	mat.roughness = .72
	mat.albedo_color = Color(.66,.717,.838)
	hill.add_child(roof)

# N098 45·90도. 함석담과 툇마루 사이 흰 집. 보이지 않는 뒤쪽 폭은 윗길을 남겨 추정.
static func white_house(hill: HareHill) -> void:
	var corner := Vector3(174.62,28.56,-181.96)
	var base := PackedVector3Array([corner,Vector3(174.62,28.56,-179.39),
		Vector3(171.97,29.36,-179.39),Vector3(171.97,29.36,-181.96),corner])
	hill.wall_boundary(base)
	hill.wall_boundary(PackedVector3Array([Vector3(174.81,27.57,-181.82),Vector3(174.81,27.57,-180.94)]))
	if DisplayServer.get_name()=="headless":
		return
	hill.piece(Vector3(173.295,27.89,-180.675),Vector3(2.65,2.24,2.57),"ridge_stone")
	hill.piece(Vector3(173.22,31.24,-180.675),Vector3(2.5,4.56,2.57),"school_white")
	# 교정 쪽으로 물을 흘리는 낮은 지붕. 처마 아래까지 벽 높이를 맞춘다.
	for i in 10:
		var height := .044*(9-i)
		hill.piece(Vector3(172.095+.25*i,33.49+height*.5,-180.675),Vector3(.25,.071+height,2.57),"school_white")
	var pitch := Basis(Vector3.BACK,-.174)
	hill.piece(Vector3(173.22,33.72,-180.675),Vector3(3.18,.095,3.05),"dbd5c5",pitch)
	hill.piece(Vector3(173.22,33.79,-180.675),Vector3(3.23,.066,3.09),"5b4940",pitch)
	hill.piece(Vector3(174.797,33.49,-180.675),Vector3(.104,.101,3.13),"53493d")
	for i in 3:
		var z := -181.04+.64*i
		hill.piece(Vector3(174.491,30.15,z),Vector3(.048,.814,.537),"494340")
		hill.piece(Vector3(174.519,30.15,z),Vector3(.018,.748,.464),"879495")
		hill.piece(Vector3(174.551,29.732,z),Vector3(.163,.044,.552),"ada99e")
		hill.piece(Vector3(174.531,30.15,z),Vector3(.031,.759,.022),"c5c4b9")
	for x: float in [172.48,173.21]:
		hill.piece(Vector3(x,32.1,-181.986),Vector3(.715,1.09,.068),"494440")
		hill.piece(Vector3(x,32.1,-182.025),Vector3(.63,1.,.018),"6a797d")
	hill.piece(Vector3(172.845,31.539,-182.042),Vector3(1.55,.066,.22),"a49c8c")
	# 전기함에서 내려오는 두 가닥과 흰 빗물받이.
	var pipes := {}
	hill.tube(pipes,Vector3(174.554,31.21,-180.72),.041,4.35,"c8c4b8")
	for y: float in [29.26,30.95,32.93]:
		hill.tube(pipes,Vector3(174.554,y,-180.72),.049,.043,"77756e")
	hill.span(Vector3(174.554,33.37,-180.72),Vector3(174.792,33.48,-180.72),.079,.079,"c8c4b8")
	var box := Vector3(174.553,30.1,-181.591)
	hill.piece(box,Vector3(.16,.66,.437),"999a91")
	hill.piece(box+Vector3.RIGHT*.088,Vector3(.031,.633,.408),"cdcabe")
	hill.piece(box+Vector3(.112,.046,.15),Vector3(.027,.087,.018),"494741")
	for dz: float in [-.105,.097]:
		hill.tube(pipes,box+Vector3(.006,-.696,dz),.021,.749,"c9c4b5")
		hill.tube(pipes,box+Vector3(.006,-.381,dz),.038,.095,"746d5f")
	hill.tube(pipes,Vector3(174.01,32.04,-182.033),.027,2.98,"423e38")
	for y: float in [30.86,32.33,33.41]:
		hill.piece(Vector3(174.01,y,-181.997),Vector3(.072,.032,.108),"645f55")
	hill.piece(Vector3(174.01,31.28,-182.063),Vector3(.148,.21,.119),"383635")
	hill.finish_tubes(pipes,10)
	var marks := HareMarks.new(2341098)
	hill.add_child(marks)
	marks.strip("foot",PackedVector3Array([Vector3(174.47,29.05,-181.94),Vector3(174.47,29.05,-179.4)]),Vector3.RIGHT,.38,.96)
	for z: float in [-181.72,-180.94,-180.66,-179.64]:
		marks.put("drip",Vector3(174.47,29.72,z),Vector3.RIGHT,Vector2(.26,.58),.59)
		marks.put("stain",Vector3(174.638,28.45+.14*sin(z*7.),z),Vector3.RIGHT,Vector2(.47+.11*sin(z*3.),.62),.61)
	marks.finish()
	# 사진의 동네 안내도는 실제 지명 없이 골목과 운동장만 표시한다.
	var board := Vector3(174.805,28.53,-181.38)
	for dz: float in [-.358,.358]:
		hill.piece(board+Vector3(0,-.577,dz),Vector3(.041,1.832,.041),"9c9e94")
	hill.piece(board,Vector3(.043,.64,.876),"6d746e")
	hill.piece(board+Vector3.RIGHT*.026,Vector3(.014,.603,.832),"d5d1bb")
	hill.piece(board+Vector3(.035,.205,0),Vector3(.01,.111,.8),"ccbc84")
	hill.piece(board+Vector3(.036,-.072,.2),Vector3(.012,.238,.235),"97ad99")
	for dz: float in [-.265,-.128,.028]:
		hill.piece(board+Vector3(.036,-.061,dz),Vector3(.011,.347,.012),"948879")
	for dy: float in [-.16,.037]:
		hill.piece(board+Vector3(.039,dy,-.143),Vector3(.008,.012,.422),"948879")

# B2232 옆문. 발판을 구울 때 사용한 난간의 첫 두 기둥으로 벽과 바깥 방향을 잡는다.
static func bindery_entry(hill: HareHill,guard: PackedVector3Array) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var front := guard[0].direction_to(guard[1])
	var along := Vector3.UP.cross(front)
	var axes := Basis(along,Vector3.UP,front)
	var origin := guard[0]+along*2.04-front*.082
	var sill := Transform3D(axes,origin)
	# 문 왼쪽의 뜬 회벽 아래와 계단 쪽 기단을 받치고 발판에는 낮은 물끊기를 댄다.
	hill.piece(sill*Vector3(-.51,.042,.008),Vector3(2.26,.115,.078),"797468",axes)
	hill.piece(sill*Vector3(0,.016,.073),Vector3(1.77,.032,.094),"999284",axes)
	hill.piece(sill*Vector3(-2.123,-1.16,.56),Vector3(.084,2.23,1.202),"ridge_stone",axes)
	hill.piece(sill*Vector3(-2.127,-.067,.563),Vector3(.106,.123,1.207),"8a867b",axes)
	# N067에서 내려다본 옅은 녹색 차양. 창 양끝에서 멈추고 문 위는 비운다.
	var roof := axes*Basis(Vector3.RIGHT,.23)
	hill.piece(sill*Vector3(-2.52,2.29,.246),Vector3(2.28,.048,.555),"758579",roof)
	hill.piece(sill*Vector3(-2.52,2.20,.515),Vector3(2.30,.063,.032),"52625d",axes)
	for i in 7:
		var x := -1.421-.366*i
		hill.piece(sill*Vector3(x,2.32,.249),Vector3(.018,.022,.553),"8b9887",roof)
	# 창 유리와 미닫이문에 닿지 않도록 창 양끝의 벽에 고정한다.
	for x: float in [-3.59,-1.46]:
		hill.piece(sill*Vector3(x,2.168,.034),Vector3(.059,.239,.051),"493e36",axes)
		hill.span(sill*Vector3(x,2.079,.047),sill*Vector3(x,2.218,.413),.034,.032,"534d43")
	var marks := HareMarks.new(2232114)
	hill.add_child(marks)
	for i in 5:
		var x := -1.52-.5*i
		marks.put("rust",sill*Vector3(x,2.23,.532),front,Vector2(.06+.028*(i%3),.058),1.64)
		marks.put("stain",sill*Vector3(x,2.272,.443),roof.y,Vector2(.33,.151),.83)
	for i in 4:
		var at := sill*Vector3(-2.183,-.125,.17+i*.262)
		marks.put("drip",at,-along,Vector2(.21,.5+.26*i),1.25)
	marks.put("stain",sill*Vector3(-1.43,0,.59),Vector3.UP,Vector2(.36,.68),.96)
	marks.put("crack",sill*Vector3(-.82,0,.47),Vector3.UP,Vector2(.29,.42),1.2)
	marks.finish()
