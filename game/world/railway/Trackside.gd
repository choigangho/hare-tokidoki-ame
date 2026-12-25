class_name HareTrackside extends "res://world/buildings/Structure.gd"
## B2397 선로 쪽. 벽을 따라 x가 커지고 길 쪽이 +z다.
const FRAME := "493a35"
const FRONT := 1.29
const RUN := .235
const RISE := .16
const BASE := 6.47

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"brick":["a9614d","945e54","925747","864d40","9b655c","ae6b54","89513f","633f36","724c3b","a77565","b87e69","8b5749","a16b5b"],
	"cement":["413634","837f78","bcb3a0","777671","cebbae"],
	"plaster":["d69970","dddcd4","ede9de","e4e1d9","eae9e2","a49e93"],
	"painted":["493a35","514f4c"],
	"painted_wood":["eeeae1"],
	"glazed":["756960","84786c"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build(house: Dictionary) -> void:
	var a: Array = house.poly[1]
	var b: Array = house.poly[0]
	position = Vector3(a[0],house.z+.45,-float(a[1]))
	var axis := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var length_m := Vector2(b[0]-a[0],b[1]-a[1]).length()
	brick_face(0.,.54)
	brick_face(2.12,8.95)
	entrance()
	for x: float in [4.23,5.65,7.31]:
		arched_glass(x)
	porch(length_m)
	drain(length_m)
	for j in 9:
		piece(Vector3(8.95+j*.81,3.98,.974),Vector3(.014,3.4,.012),"a19c91")
	for y: float in [2.63,3.27,4.81,5.48]:
		piece(Vector3(length_m*.5,y,.974),Vector3(length_m,.016,.012),"aaa698")
	# N305·N307에서 보이는 흰 상부와 가로창. 벽돌 상단에 맞춘다.
	var mid := length_m*.5
	piece(Vector3(mid,3.98,.39),Vector3(length_m,3.47,1.16),"dddcd4")
	piece(Vector3(mid,5.74,.37),Vector3(length_m+.15,.14,1.37),"a49e93")
	# N286 선로 건너편에서 아치창과 오른쪽 기둥을 기준으로 읽은 두 창과 세로창.
	for x: float in [3.94,9.45]:
		piece(Vector3(x,4.22,1.),Vector3(3.69,1.59,.079),"837f78")
		for j in 4:
			var center := Vector3(x+(j-1.5)*.9,4.22,1.055)
			piece(center,Vector3(.843,1.48,.034),"35404a" if j%3 else "48515a")
			piece(center+Vector3(.423,0,.027),Vector3(.034,1.5,.04),"aaa698")
		piece(Vector3(x,3.43,1.04),Vector3(3.76,.059,.149),"b7b2a8")
	piece(Vector3(12.84,4.22,1.),Vector3(.468,1.59,.079),"837f78")
	piece(Vector3(12.84,4.22,1.052),Vector3(.384,1.48,.036),"444d55")
	finish_parts()

func brick_face(left: float,right: float) -> void:
	var palette := ["945e54","925747","864d40","9b655c","a9614d"]
	var mid := (left+right)*.5
	piece(Vector3(mid,-1.53,.52),Vector3(right-left,1.,1.04),"d69970")
	piece(Vector3(mid,.61,.51),Vector3(right-left,3.28,1.02),"413634")
	for k in ceili((right-left)/.081):
		var width := (right-left)/ceili((right-left)/.081)
		piece(Vector3(left+(k+.5)*width,2.134,1.061),Vector3(width-.007,.22,.024),palette[(k*3)%5])
	for j in 40:
		var start := left-.126*(j%2)
		var i := 0
		while start<right:
			var a := maxf(left,start)
			var b := minf(right,start+.252)
			if b-a>.012:
				piece(Vector3((a+b)*.5,-.989+j*.082,1.033),Vector3(b-a-.008,.072,.04),palette[(i*7+j*13+i*j)%5])
			start += .252
			i += 1

func arched_glass(x: float) -> void:
	piece(Vector3(x,.48,1.066),Vector3(.60,2.06,.037),FRAME)
	piece(Vector3(x,.485,1.089),Vector3(.52,1.99,.016),"afc8d0")
	piece(Vector3(x,1.32,1.101),Vector3(.52,.39,.014),"596a7e")
	for j in 18:
		var h := (j+.5)/18.
		var w := sqrt(1.-h*h)
		piece(Vector3(x,1.51+.30*h,1.066),Vector3(.60*w,.018,.037),FRAME)
		piece(Vector3(x,1.51+.26*h,1.091),Vector3(.52*w,.016,.017),"596a7e")
	piece(Vector3(x,-.55,1.079),Vector3(.65,.052,.087),"79665a")

func entrance() -> void:
	piece(Vector3(1.33,1.94,.55),Vector3(1.58,.62,1.1),"89513f")
	for j in 18:
		var t := (j-8.5)/9.
		piece(Vector3(1.33+t*.79,1.63-.14*t*t,.56),Vector3(.085,.23,1.12),"ae6b54",Basis(Vector3.BACK,-.33*t))
	piece(Vector3(1.33,.24,.19),Vector3(1.58,2.74,.14),FRAME)
	for i in 28:
		piece(Vector3(.917,-1.04+.092*i,.268),Vector3(.75,.084,.02),"633f36" if i%3 else "724c3b")
	var door_x := 1.678
	piece(Vector3(door_x,.16,.27),Vector3(.65,2.39,.034),"97a6ad")
	piece(Vector3(door_x,.04,.31),Vector3(.03,.55,.036),"baa78c")
	# 315도에서 보이는 현관 옆 유리와 벽돌 세로띠.
	piece(Vector3(.554,.22,.651),Vector3(.033,2.15,.755),FRAME)
	for z: float in [.477,.824]:
		piece(Vector3(.58,.22,z),Vector3(.023,2.02,.318),"c6d1cf")
	for j in 40:
		piece(Vector3(2.24,-.989+j*.082,1.075),Vector3(.23,.073,.087),"a77565" if j%3 else "b87e69")
	for j in 6:
		for k in 6:
			piece(Vector3(.54+(k+.5)*.263,1.87+j*.068,1.11),Vector3(.255,.059,.043),"a16b5b")
	for j in 4:
		piece(Vector3(.552,-.976+j*.08,.66),Vector3(.031,.074,.73),"8b5749")
	var lamps := {}
	for x: float in [.31,2.36]:
		piece(Vector3(x,1.34,1.12),Vector3(.08,.29,.18),FRAME)
		tube(lamps,Vector3(x,1.35,1.23),.078,.14,"dfd4ba")
		for y: float in [1.26,1.44]:
			tube(lamps,Vector3(x,y,1.23),.106,.052,"332c29")
	finish_tubes(lamps)
	for j in 4:
		var z := FRONT-j*RUN
		var y := BASE-position.y+RISE*(j+1)
		piece(Vector3(1.33,y-.25,(z+.22)*.5),Vector3(1.58,.49,z-.22),"cebbae")
		for k in 16:
			var x := .54+(k+.5)*1.58/16.
			piece(Vector3(x,y-.008,z-RUN*.5),Vector3(.095,.016,RUN-.004),"756960")
			piece(Vector3(x,y-.08,z),Vector3(.095,.151,.01),"84786c")

func porch(end: float) -> void:
	var mid := (end+8.95)*.5
	var w := end-8.95
	piece(Vector3(mid,.48,.19),Vector3(w,3.34,.3),"ede9de")
	for x: float in [9.67,10.8]:
		piece(Vector3(x,.53,.367),Vector3(1.1,1.82,.05),"b7b5ab")
		piece(Vector3(x,.35,.403),Vector3(1.,1.36,.033),"6b7476")
		piece(Vector3(x,1.24,.403),Vector3(1.,.3,.033),"545f65")
	piece(Vector3(mid,2.15,.49),Vector3(w,.22,.98),"e4e1d9")
	for j in 2:
		piece(Vector3(mid,-1.37+j*.19,.72-j*.17),Vector3(w,.76,1.44-j*.34),"bcb3a0")
	# N251에서 본 끝칸은 작은 고창과 벽돌 기둥 사이로 뒤벽이 보인다.
	piece(Vector3(11.22,.57,.88),Vector3(.34,3.13,.44),"eae9e2")
	piece(Vector3(11.86,.29,.38),Vector3(.7,1.84,.06),"876349")
	piece(Vector3(11.86,.33,.42),Vector3(.59,1.61,.04),"b4a594")
	for x: float in [12.90,13.42]:
		piece(Vector3(x,.77,.38),Vector3(.52,.43,.06),"a19c91")
		piece(Vector3(x,.77,.42),Vector3(.466,.369,.03),"444d55")
	piece(Vector3(12.48,1.42,.41),Vector3(.29,.17,.14),"837f78")
	piece(Vector3(12.48,1.34,.49),Vector3(.34,.06,.15),"514f4c")
	# 벽돌 모서리의 안쪽 마감과 흰 기둥 옆 문선.
	piece(Vector3(8.962,.59,.681),Vector3(.021,3.25,.683),"ede9de")
	piece(Vector3(12.24,.29,.442),Vector3(.072,1.87,.105),"876349")
	var jamb := end-1.82
	piece(Vector3(end-.86,.53,.63),Vector3(1.72,3.24,.76),"ede9de")
	piece(Vector3(end-.86,-.81,.64),Vector3(1.72,.37,.78),"777671")
	piece(Vector3(jamb,.59,.98),Vector3(.32,3.06,.24),"514f4c")
	for i in 35:
		piece(Vector3(jamb,-.88+.086*i,.99),Vector3(.332,.079,.249),["ae796b","a6705e","ad7b70","936455"][i%4])
	piece(Vector3(jamb,2.105,.99),Vector3(.357,.068,.267),"a19c91")
	for i in 8:
		piece(Vector3(end-.19,2.29+.048*i,.997),Vector3(.35,.022,.065),"837f78")
	for bay: Vector2 in [Vector2(8.95,11.22),Vector2(11.22,jamb)]:
		var width := (bay.y-bay.x)/3.
		for j in 3:
			var x := bay.x+width*j
			piece(Vector3(x+width*.5,-.63,.87),Vector3(width,.39,.12),"eeeae1")
			span(Vector3(x,-.12,.87),Vector3(x+width*.5,-.45,.87),.06,.068,"eeeae1")
			span(Vector3(x+width*.5,-.45,.87),Vector3(x+width,-.12,.87),.06,.068,"eeeae1")
			piece(Vector3(x+width,-.28,.87),Vector3(.055,.35,.12),"eeeae1")
		piece(Vector3((bay.x+bay.y)*.5,-.09,.87),Vector3(width*3.,.077,.14),"eeeae1")

	# 바퀴가 건물 모서리에 닿지 않도록 세워 둔 두 개의 녹색 콘.
	var cone := CylinderMesh.new()
	cone.top_radius = .026
	cone.bottom_radius = .15
	cone.height = .63
	cone.radial_segments = 12
	cone.material = part_material("09935d")
	# 측구 덮개와 마당 사이로 하늘이 비치지 않게 포장 밑면을 잇는다.
	piece(Vector3(end+.86,-1.08,.84),Vector3(2.,.25,1.72),"514f4c")
	for z: float in [.35,.81]:
		var bottom := Vector3(end+.23,-.85,z)
		piece(bottom,Vector3(.37,.045,.37),"125f49")
		var marker := MeshInstance3D.new()
		marker.mesh = cone
		marker.position = bottom+Vector3.UP*.33
		add_child(marker)

func floor_at(flat: Vector2) -> float:
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if p.x>.72 and p.x<1.94 and p.z>=.44 and p.z<=FRONT:
		return BASE+RISE*(1+clampi(floori((FRONT-p.z)/RUN),0,3))
	return NAN

func blocked(flat: Vector2) -> bool:
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if p.x>.72 and p.x<1.94:
		return p.z>=-.2 and p.z<.44
	if p.x>15.46 and p.x<16.07 and p.z>.06 and p.z<1.1:
		return true
	return p.x>-.14 and p.x<15.65 and p.z>=-.2 and p.z<(1.57 if p.x>8.95 else 1.28)

func drain(length_m: float) -> void:
	# 비탈의 경사가 완만해지는 곳마다 측구 덮개 기울기를 바꾼다.
	var grades := [Vector2(0.,6.39),Vector2(3.,6.63),Vector2(5.,6.76),Vector2(9.,6.99),Vector2(12.,7.12),Vector2(length_m,7.31)]
	for i in range(1,grades.size()):
		var a: Vector2 = grades[i-1]
		var b: Vector2 = grades[i]
		var count := roundi((b.x-a.x)/.49)
		for j in count:
			var v := a.lerp(b,(j+.5)/count)
			var rot := Basis(Vector3.BACK,(b-a).angle())
			piece(Vector3(v.x,v.y-position.y-.035,1.35),Vector3(a.distance_to(b)/count-.009,.127,.62),"837f78" if j%3 else "777671",rot)
			piece(Vector3(v.x,v.y-position.y+.029,1.596),Vector3(.092,.009,.029),"484645",rot)

# 학교 진입로의 기존 충돌선을 따라 은회색 방호판을 얹는다.
static func guard(rail: HareStructure,a: Vector3,b: Vector3,i: int) -> bool:
	if b.x<191. or b.x>229.8 or b.z> -69. or b.z< -98.:
		return false
	if i%2==0:
		rail.piece(b+Vector3.UP*.35,Vector3(.092,.77,.092),"a7a9a4")
		rail.piece(b+Vector3.UP*.05,Vector3(.18,.13,.18),"777671")
	rail.span(a+Vector3.UP*.61,b+Vector3.UP*.61,.073,.255,"adb1af")
	# 전봇대와 학교 진입로 옆 이음에 빗물이 흐른 자국과 볼트가 남았다.
	if (b.x>205. and b.x<209.) or b.x>223.:
		var normal := a.direction_to(b).cross(Vector3.DOWN).normalized()
		var face := normal*.041
		for j in (12 if b.x>223. else 5):
			var center := a.lerp(b,.95-(.006 if b.x>223. else .013)*j*j-.042*sin(i*3.7+j))+face
			var length_m := .011+.069*pow(absf(sin(1.71*i+4.49*j)),3.)
			rail.piece(center+Vector3.UP*(.715-length_m*.5),Vector3(.019,length_m,.012),"956145",Basis.looking_at(normal))
		for y: float in [.556,.684]:
			rail.piece(a.lerp(b,.94)+face+Vector3.UP*y,Vector3(.032,.032,.032),"6b5140")
	for y: float in [.5,.72]:
		rail.span(a+Vector3.UP*y,b+Vector3.UP*y,.105,.045,"c4c6c2")
	return true
