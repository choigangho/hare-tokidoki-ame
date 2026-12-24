extends RefCounted
## N148 교정 아래. 서쪽 석축을 따라 비스듬히 구획하고 동쪽 목욕탕 샛길은 비운다.
const AREA := Rect2(178.25,-147.1,11.5,13.1)
const EAST := 188.48
const APRON := .87
const LENGTH := 12.3
const EDGE := 178.8
const FALL := .108
const PAINT := "d7d5c9"

# N148·149. 돌담 너머 녹나무는 맞은편 지붕이 보이게, 입구 감나무는 통로 밖으로 다듬는다.
# 나무 모두 뿌리와 줄기 충돌 위치는 유지한다.
static func canopy(p: Vector3,extent: Vector3) -> Vector3:
	if p.distance_squared_to(Vector3(187.218,20.989,-127.154))<.01:
		return extent*Vector3(.47,.37,.47)
	if p.distance_squared_to(Vector3(189.287,20.647,-142.876))<.01:
		return extent*Vector3(.42,.80,.68)
	# N150과 N148에서 모두 교사 창이 보이도록 운동장 가장자리 녹나무의 크기를 조정한다.
	if p.distance_squared_to(Vector3(187.938,23.372,-171.205))<.01:
		return extent*Vector3(.32,.29,.32)
	# 운동장 쪽의 감나무는 낮은 수관만 남겨 학교에서 건너편 시야를 연다.
	if p.distance_squared_to(Vector3(181.142,23.421,-182.299))<.01:
		return extent*Vector3(.52,.48,.52)
	return extent

static func west(t: float) -> float:
	return EDGE+.34*t

static func surface(x: float,t: float) -> Vector3:
	return Vector3(x,21.55-FALL*t,-146.7+t)

static func floor_at(p: Vector2,base: float) -> float:
	var t := p.y+146.7
	if t<0. or t>LENGTH or p.x<west(t) or p.x>EAST+APRON:
		return base
	if p.x>EAST:
		if not is_finite(base):
			return base
		return surface(p.x,t).y-apron_drop(t)*(p.x-EAST)/APRON
	var center := .24+2.35*clampi(floori((t-.24)/2.35),0,4)+1.175
	var stop := absf(p.x-west(center)-.99)<.078 and absf(absf(t-center)-.61)<.26
	return surface(p.x,t).y+(.113 if stop else 0.)

# 감나무 옆에서 흙길이 더 빨리 내려가므로 진입부를 경사면으로 잇는다.
static func apron_drop(t: float) -> float:
	return minf(.46,minf(.042+.067*t,.21+.067*(LENGTH-t)))

const LAST := 10.815

static func blocked(p: Vector2) -> bool:
	return absf(p.x-west(LAST)-2.69)<2.15 and absf(p.y+146.7-LAST)<1.045

# N148·149. 경사와 충돌선은 유지하고 반사경 고정 높이에 맞춰 원형 강관을 잇는다.
static func overlook(hill: Node3D,path: PackedVector3Array) -> void:
	const ENAMEL := "b6bdbc"
	var pipes := {}
	for i in path.size():
		var p := path[i]
		hill.tube(pipes,p+Vector3.UP*.468,.032,.83,ENAMEL)
		hill.tube(pipes,p+Vector3.UP*.12,.052,.11,"747970")
		hill.tube(pipes,p+Vector3.UP*.884,.034,.018,ENAMEL)
		if i==0 or i==path.size()-1:
			hill.tube(pipes,p+Vector3.UP*.75,.034,.072,"cb893f")
		if i==0:
			continue
		var a := path[i-1]
		hill.span(a-Vector3.UP*.135,p-Vector3.UP*.135,.207,.406,"938e80")
		var axis := (p-a).normalized()
		var side := Vector3.UP.cross(axis).normalized()
		var frame := Basis(side,axis,side.cross(axis))
		for h: float in [.295,.575,.855]:
			var radius := .022 if h>.8 else .013
			var size_m := Vector3(radius,p.distance_to(a),radius)
			pipes[ENAMEL].append(Transform3D(frame*Basis.from_scale(size_m),a.lerp(p,.5)+Vector3.UP*h))
	hill.finish_tubes(pipes,10)

static func build(hill: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	var path := "res://assets/textures/cc0/Asphalt031/Asphalt031_1K-JPG_Color.jpg"
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img:
			img.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color("a4a5a7") if mat.albedo_texture else Color("575754")
	mat.roughness = .87
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	paving.set_material(mat)
	var corners := [surface(EDGE,0),surface(EAST,0),surface(EAST,LENGTH),surface(west(LENGTH),LENGTH)]
	for i in [0,1,2,0,2,3]:
		var p: Vector3 = corners[i]
		paving.set_uv(Vector2(p.x,p.z)/4.)
		paving.add_vertex(p)
	for i in 24:
		var t := LENGTH*i/24.
		var edge: Array[Vector3] = []
		for at: float in [t,t+LENGTH/24.]:
			var start := surface(EAST,at)
			edge.append(start)
			edge.append(start+Vector3(APRON,-apron_drop(at),0))
		# 흙길의 국소 굴곡에 맞춰 진입면 밑의 노출된 단면을 막는다.
		edge.append(edge[1]-Vector3.UP*.54)
		edge.append(edge[3]-Vector3.UP*.54)
		for j in [0,1,2,1,3,2,1,4,3,4,5,3]:
			var vertex := edge[j]
			paving.set_uv(Vector2(vertex.x,vertex.z)/4.)
			paving.add_vertex(vertex)
	paving.generate_normals()
	var asphalt := MeshInstance3D.new()
	asphalt.mesh = paving.commit()
	hill.add_child(asphalt)
	for i in [0,2]:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i+1]
		hill.span(a-Vector3.UP*.22,b-Vector3.UP*.22,.055,.436,"817e74")
	compact(hill)
	fork_bay(hill)
	var wall := PackedVector3Array()
	var frame := Basis(Vector3(.34,0,1).normalized(),Vector3.UP,Vector3(-1,0,.34).normalized())
	for i in 10:
		var t := LENGTH*i/10.
		var base := surface(west(t),t)
		wall.append(base)
		var mid := t+LENGTH/20.
		var foot := surface(west(mid),mid)+frame.z*.13
		var top := 24.43-.67*(1.-smoothstep(0.,3.,mid))+.48*smoothstep(2.,5.,mid)-.19*smoothstep(9.,12.,mid)
		hill.piece(Vector3(foot.x,(top+foot.y-.32)*.5,foot.z),Vector3(1.305,top-foot.y+.32,.29),"ridge_stone",frame)
		hill.piece(Vector3(foot.x,top,foot.z),Vector3(1.303,.086,.32),"817e74",frame)
		# 담 위 빈틈을 풀과 옹벽 윗면으로 마감한다.
		var back := Vector3(foot.x,(top+foot.y-.41)*.5,foot.z)+frame.z*.79
		hill.piece(back,Vector3(1.315,top-foot.y+.32,1.33),"ridge_stone",frame)
		if i%3!=2:
			var plant := foot+frame.z*.36
			hill.tile_beds.append(["shrub",plant.x,top-.19,plant.z,.46+.22*sin(i),i*2.4])
		# 빗물이 모이는 줄눈을 따라 몇 군데만 돌 틈의 잎이 길게 내려온다.
		if i in [0,3,4,8]:
			var count := 7 if i==4 else 4
			for j in count:
				var root := foot-frame.z*.153+frame.x*(.29*sin(i+j*.63))
				var y := top-.12-.145*j
				hill.tile_beds.append(["fern",root.x,y,root.z,1.01-.054*j+.17*cos(i+j),i+2.43*j])
	wall.append(surface(west(LENGTH),LENGTH))
	hill.wall_boundary(wall)
	for i in 6:
		var t := .24+2.35*i
		for offset: float in [-.074,.074]:
			var a := surface(west(t)+.44,t+offset)+Vector3.UP*.009
			hill.span(a,a+Vector3.RIGHT*4.56,.062,.009,PAINT)
		var end := surface(west(t)+5.,t)+Vector3.UP*.009
		hill.span(end+Vector3(0,FALL,-1)*.11,end+Vector3(0,-FALL,1)*.11,.067,.01,PAINT)
		if i<5:
			var stop := surface(west(t+1.175)+.99,t+1.175)
			for dz: float in [-.61,.61]:
				hill.piece(stop+Vector3(0,.053-FALL*dz,dz),Vector3(.155,.12,.52),"9d9586",Basis(Vector3.RIGHT,atan(FALL)))

# 마지막 칸의 작은 차. 기울어진 바닥에 바퀴 네 개를 붙인다.
static func compact(hill: Node3D) -> void:
	var frame := Basis(Vector3.RIGHT,atan(FALL))
	var at := surface(west(LAST)+2.69,LAST)
	hatchback(hill,at,frame,"282f35")

static func hatchback(hill: Node3D,at: Vector3,frame: Basis,paint: String,tall := false) -> void:
	const GLASS := "394853"
	hill.piece(at+frame.y*.53,Vector3(3.78,.55,1.62),paint,frame)
	hill.piece(at+frame.y*.815-frame.x*.28,Vector3(3.18,.105,1.6),paint,frame)
	hill.piece(at+frame.y*1.066-frame.x*.31,Vector3(2.34,.52,1.49),GLASS,frame)
	hill.piece(at+frame.y*1.374-frame.x*.37,Vector3(2.26,.106,1.52),paint,frame)
	for side: float in [-1.,1.]:
		var bumper := at+frame.x*1.894*side
		hill.piece(bumper+frame.y*.397,Vector3(.06,.146,1.55),"3b4044",frame)
		hill.piece(bumper+frame.y*.545,Vector3(.03,.15,.31),"cfccb6",frame)
		for sign_z: float in [-1.,1.]:
			hill.piece(bumper+frame*Vector3(0,.687,sign_z*.573),Vector3(.037,.117,.19 if tall and side<0 else .37),"bcbeb7" if side>0 else "933932",frame)
		for x: float in [-1.44,-.31,.78]:
			hill.piece(at+frame*Vector3(x,1.1,side*.747),Vector3(.081,.505,.034),paint,frame)
		hill.piece(at+frame*Vector3(.77,.975,side*.84),Vector3(.17,.11,.225),paint,frame)
		for x: float in [-1.18,1.19]:
			var axle := at+frame*Vector3(x,.29,side*.759)
			for hub in [false,true]:
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = .168 if hub else .29
				cylinder.bottom_radius = cylinder.top_radius
				cylinder.height = .026 if hub else .192
				cylinder.radial_segments = 16
				cylinder.material = hill.part_material("848789" if hub else "191b1c")
				var wheel := MeshInstance3D.new()
				wheel.mesh = cylinder
				wheel.transform = Transform3D(frame*Basis(Vector3.RIGHT,PI*.5),axle+frame.z*side*(.104 if hub else 0.))
				hill.add_child(wheel)
	hill.piece(at+frame*Vector3(1.064,1.07,0),Vector3(.725,.065,1.51),GLASS,frame*Basis(Vector3.BACK,-.82))

# N180 삼거리. 갈라지는 두 길 중 높은 쪽의 주차칸을 바깥으로 내어 보행로를 남긴다.
const BAY_RECT := Rect2(215.,-133.,6.1,6.3)
const FORK_AT := Vector2(221.62,-134.11)
const UPHILL := Vector2(-.793107,.609082)
const SIDE := Vector2(.609082,.793107)
const GRADE := .166

static func bay_at(s: float,d: float) -> Vector3:
	var pos := FORK_AT+UPHILL*s+SIDE*d
	return Vector3(pos.x,14.515+(s-5.5)*GRADE,pos.y)

static func bay_floor(at: Vector2,base: float) -> float:
	var s := (at-FORK_AT).dot(UPHILL)
	var d := (at-FORK_AT).dot(SIDE)
	if s<3.25 or s>7.75 or d<.32 or d>2.53:return base
	return bay_at(s,d).y

static func car_at(at: Vector2,height: float) -> bool:
	var delta := at-FORK_AT
	var s := delta.dot(UPHILL)
	return absf(s-5.5)<2.12 and absf(delta.dot(SIDE)-1.42)<1.04 and absf(height-bay_at(s,0).y)<1.1

static func fork_bay(hill: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	for path: String in ["res://assets/fab/DriedAsphalt/T_tkdhffqaw_1K_B.jpg","res://assets/textures/cc0/Asphalt031/Asphalt031_1K-JPG_Color.jpg"]:
		if not FileAccess.file_exists(path):continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img and not img.is_empty():
			img.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(img)
			break
	mat.albedo_color = Color("989ba4") if mat.albedo_texture else Color("464852")
	mat.roughness = .91
	var along := bay_at(4.,0.).direction_to(bay_at(5.,0.))
	var side := Vector3(SIDE.x,0,SIDE.y)
	var frame := Basis(along,along.cross(side),-side)
	var center := bay_at(5.5,1.425)
	var asphalt := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(4.5*sqrt(1.+GRADE*GRADE),.087,2.21)
	mesh.material = mat
	asphalt.mesh = mesh
	asphalt.transform = Transform3D(frame,center-Vector3.UP*.043)
	hill.add_child(asphalt)
	hill.piece(center-Vector3.UP*.96,Vector3(mesh.size.x,1.82,2.2),"ridge_stone",frame)
	for offset: float in [.43,2.41]:
		hill.span(bay_at(3.36,offset)+Vector3.UP*.012,bay_at(7.65,offset)+Vector3.UP*.012,.046,.008,"cac6b9")
	hatchback(hill,bay_at(5.5,1.42),frame,"839fa1",true)
	# 세로 후미등과 뒤창, 손잡이는 N180에 보이는 작은 차에만 단다.
	var car := bay_at(5.5,1.42)
	hill.piece(car+frame*Vector3(-1.866,1.384,0),Vector3(.203,.059,1.49),"719095",frame)
	hill.piece(car+frame*Vector3(-1.938,1.354,0),Vector3(.029,.034,.47),"982f2c",frame)
	hill.piece(car+frame*Vector3(-1.901,.318,0),Vector3(.115,.086,1.50),"516062",frame)
	hill.piece(car+frame*Vector3(-1.67,1.066,0),Vector3(.425,.509,1.475),"233239",frame)
	hill.piece(car+frame*Vector3(-1.702,1.36,0),Vector3(.463,.109,1.51),"829da0",frame)
	hill.piece(car+frame*Vector3(-1.894,.824,0),Vector3(.053,.083,1.47),"758e89",frame)
	hill.piece(car+frame*Vector3(-1.912,.702,0),Vector3(.034,.041,.42),"252d2f",frame)
	hill.piece(car+frame*Vector3(-1.891,.938,.112),Vector3(.024,.027,.63),"1f2829",frame*Basis(Vector3.RIGHT,.145))
	for side_sign: float in [-1.,1.]:
		hill.piece(car+frame*Vector3(-1.891,1.035,.684*side_sign),Vector3(.058,.58,.116),"ad312b",frame)
		hill.piece(car+frame*Vector3(-1.925,.906,.684*side_sign),Vector3(.014,.086,.113),"ebc8ac",frame)
		for x: float in [-1.51,-.4,.73]:
			hill.piece(car+frame*Vector3(x,.56,side_sign*.812),Vector3(.012,.46,.006),"4d6265",frame)
		hill.piece(car+frame*Vector3(-.31,.354,side_sign*.817),Vector3(1.84,.057,.027),"4d6265",frame)
		for x: float in [-1.17,-.081]:
			hill.piece(car+frame*Vector3(x,.734,side_sign*.819),Vector3(.203,.034,.03),"445859",frame)
	var pipes := {}
	for s: float in [3.33,7.67]:
		var end := bay_at(s,1.19)
		hill.porch_pots.append(end)
		hill.tube(pipes,end+Vector3.UP*.32,.061,.68,"c7802e")
		for y: float in [.48,.57]:
			hill.tube(pipes,end+Vector3.UP*y,.064,.037,"eee6d5")
	hill.finish_tubes(pipes,12)
	garden_wall(hill)

# 길 건너 화단의 석축과 네 단짜리 담. 수거대 쪽에서 짧게 꺾어 잇는다.
static func garden_wall(hill: Node3D) -> void:
	var line := PackedVector3Array([Vector3(217.18,14.15,-134.31),Vector3(218.06,14.09,-133.98)])
	for i in 6:
		line.append(bay_at(2.75+i*1.09,-1.285))
	hill.wall_boundary(line)
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		var axis := (b-a).slide(Vector3.UP)
		var width := axis.length()
		var inward := axis.cross(Vector3.UP).normalized()
		var frame := Basis((b-a)/width,Vector3.UP,inward)
		var center := (a+b)*.5
		hill.piece(center+inward*.207+Vector3.UP*.36,Vector3(width+.038,1.49,.58),"ridge_stone",frame)
		hill.piece(center+inward*.065+Vector3.UP*1.532,Vector3(width+.02,.876,.179),"736e64",frame)
		for row in 4:
			for col in 3:
				var p := a.lerp(b,(col+.5)/3.)+inward*.065+Vector3.UP*(1.212+.211*row)
				hill.piece(p,Vector3(width/3.-.009,.201,.213),"938e80" if (row+i+col)%5 else "817e74",frame)
		hill.piece(center+inward*.065+Vector3.UP*1.976,Vector3(width+.027,.055,.245),"817e74",frame)
