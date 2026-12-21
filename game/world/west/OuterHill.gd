extends RefCounted
## RD026에서 경계 밖 촬영점까지. 거리, 계곡 쪽과 산 쪽 위치, 높이(m).
## N218 이후 N183까지 직접 촬영이 없다. 폭은 임시로만 두고 표고와 방향을 잇는다.
const LINK := [
	[35.,4.32,5.26,-.14],[40.5,5.09,5.98,.13],[45.5,5.87,6.82,.64],
	[50.8,6.27,7.11,1.25],[55.7,6.25,7.08,2.17],[60.3,5.7,6.68,3.38],
	[63.9,4.85,5.86,4.05],[68.,4.39,5.36,3.91],[72.,4.46,5.51,3.51]
]
# N183 H000과 H180. 양쪽에 작물이 있는 낮은 담과 바깥쪽 철제 난간.
const PLOTS := [
	[75.1,5.09,6.01,3.09],[77.3,5.31,6.17,2.87],[78.7,5.4,6.23,2.71],
	[80.,5.48,6.32,2.54],[81.45,5.46,6.29,2.39],[83.4,5.23,6.05,2.17],
	[85.7,5.04,5.9,1.82],[88.1,5.42,6.26,1.33]
]
# N175 H270에서 내려다본 급한 사면, N174 H000의 콘크리트 옹벽.
const ENTRY := [94.25,-.24,1.38,-1.36]
# N174 H000·045의 위 난간과 H270의 나무 아래 길. 진행 방향의 양쪽 끝과 표고.
# 나무 뒤 굽이와 아래쪽 길의 끝은 사진에서 가린 부분을 보간했다.
const TURN := [
	[99.6,-.23,99.6,1.49,-3.71],
	[100.16,-.53,100.94,.65,-4.19],
	[100.26,-1.07,101.17,-1.07,-4.66],
	[100.73,-3.42,101.79,-3.42,-4.98],
	[101.02,-4.27,101.951,-4.27,-5.08],
	[101.12,-4.76,102.043,-4.76,-5.14],
	[101.21,-5.60,102.207,-5.60,-5.24],
	[101.24,-6.84,102.26,-5.714,-5.43],
	[102.96,-6.76,102.96,-5.836,-5.68],
	[104.7,-6.60,104.7,-5.72,-6.15],
	[107.1,-6.77,107.1,-5.86,-6.88],
	[109.3,-6.93,109.3,-5.98,-7.31],
	[111.2,-6.63,110.74,-5.82,-7.93],
	[112.2,-5.63,111.41,-5.07,-8.19]
]
const LOOK := 17.
const RAIL_HEIGHT := .82

func switchback(scene,crossing) -> void:
	var a := TURN[0]
	for i in range(1,TURN.size()):
		var b: Array = TURN[i]
		var l := p(a[0],a[1])
		var r := p(a[2],a[3])
		var end_l := p(b[0],b[1])
		var end_r := p(b[2],b[3])
		var z: float = a[4]
		var h: float = b[4]
		scene.strip(l,r,end_r,end_l,z,h,"736e65" if i<8 else "91856b")
		scene.wall(l,end_l,z,h,.015,SOIL)
		scene.wall(r,end_r,z,h,.02,SOIL)
		var foot := (end_l+end_r)*.5
		route.append(foot)
		var under := (l+r)*.5
		scene.beam(under,foot,-26.,h-.25,1.13,SOIL)
		for dh in [.43,RAIL_HEIGHT]:
			scene.rail(r,end_r,z+dh,h+dh,WHITE)
		scene.block(end_r,Vector2(.038,.038),h,h+RAIL_HEIGHT,WHITE)
		if i<3:
			for dh in [.44,.87]:
				scene.rail(l,end_l,z+dh,h+dh,WHITE)
			scene.block(end_l,Vector2(.043,.043),h,h+.87,WHITE)
		if i>=2 and i<=7:
			scene.quad(scene.xyz(l,z),scene.xyz(end_l,h),scene.xyz(end_l-axis*2.2,h+2.33),scene.xyz(l-axis*2.2,z+2.33),"948574")
			scene.quad(scene.xyz(r,z),scene.xyz(end_r,h),scene.xyz(end_r+axis*5.,h-4.),scene.xyz(r+axis*5.,z-4.),"73784d")
			scene.quad(scene.xyz(l-axis*2.2,z+2.33),scene.xyz(end_l-axis*2.2,h+2.33),scene.xyz(end_l-axis*2.2,-11.),scene.xyz(l-axis*2.2,-11.),"877962")
		if i==1:
			scene.quad(scene.xyz(r,z),scene.xyz(end_r,h),scene.xyz(end_r,-9.),scene.xyz(r,-9.),"797552")
		if i>=8:
			scene.quad(scene.xyz(l,z),scene.xyz(end_l,h),scene.xyz(end_l-inward*10.,h-7.),scene.xyz(l-inward*10.,z-7.),"6e784d")
			crossing.shrub(scene,end_l-inward*1.03,h-.42)
			crossing.shrub(scene,end_r+inward*1.13,h-.58)
		a = b
	route[-1] = route[-1].lerp(route[-2],.31)
	tree(scene,p(104.96,-3.38),-7.29)
	scene.beam(p(99.,-4.7),p(98.56,-2.42),-16.,-3.45,1.61,"787454")
	for k in 4:
		crossing.shrub(scene,p(97.94+.16*k,-5.31+k*.91),-3.32+.17*k)
	tree(scene,p(105.86,-2.02),-8.37)
	tree(scene,p(114.27,-3.52),-10.32)
	for j in 6:
		crossing.shrub(scene,p(103.79+.62*j,-4.49+.46*j),-5.67+.21*j)
	scene.beam(p(103.,-4.8),p(113.8,-4.8),-29.,-8.52,7.2,"687651")
	# 45도 측면에서 보이는 윗길의 석축 아래와 맞은편 비탈.
	scene.beam(p(95.,10.),p(113.,10.),-35.,-3.97,16.,"70794f")
	scene.beam(p(100.3,2.36),p(108.,2.36),-22.,-4.74,4.7,"768156")
	scene.beam(p(110.,-1.),p(110.,10.),-26.,-7.4,11.,"748350")
	for j in 6:
		crossing.shrub(scene,p(101.67+.64*j,.94+.5*j),-4.12+.24*j)
		crossing.shrub(scene,p(101.73+.98*j,5.5+.26*j),-2.72+.13*j)
	for j in 3:
		var home := p(103.74+j*1.4,10.+j*4.)
		scene.beam(home-axis*2.,home+axis*2.,-12.,-1.8+j*.53,3.35,"b7af9e")
		scene.beam(home-axis*2.23,home+axis*2.23,-1.8+j*.53,-1.54+j*.53,3.74,"655f5c")

const BANK := [
	[96.1,-.51,1.13,-2.29],[97.94,-.32,1.31,-3.21],
	[TURN[0][0],TURN[0][1],TURN[0][3],TURN[0][4]]
]
const WHITE := "e1e0d4"
const SOIL := "83815b"
var route: Array[Vector2] = []
var base: Vector2
var axis: Vector2
var inward: Vector2

func p(s: float,t: float) -> Vector2:
	return base+axis*s+inward*t

func build(scene,crossing,first: Array) -> void:
	base = crossing.center
	axis = -crossing.east
	inward = crossing.north
	route.clear()
	var a := first
	for b in LINK+PLOTS+BANK:
		if b==BANK[0]:
			fork(scene,crossing)
			a = ENTRY
		var l := p(a[0],a[1])
		var r := p(a[0],a[2])
		var end_l := p(b[0],b[1])
		var end_r := p(b[0],b[2])
		var outside := -inward
		var z: float = a[3]
		var h: float = b[3]
		scene.strip(l,r,end_r,end_l,z,h,"847665" if b[0]<92. else "786f61")
		scene.wall(l,end_l,z,h,.065,"9d9582")
		scene.beam((l+r)*.5,(end_l+end_r)*.5,-26.,minf(z,h)-.32,1.6,SOIL)
		var hill := 1.63 if b[0]<72. else (.36 if b[0]<92. else .15)
		var bank := 3.75 if b[0]>92. else .24
		var lip := 2.26 if b[0]>92. else .20
		scene.wall(r,end_r,z,h,hill,"a99985" if b[0]<72. else "a59f84")
		var high := r+inward*lip
		var high_end := end_r+inward*lip
		scene.quad(scene.xyz(r,z+hill),scene.xyz(end_r,h+hill),scene.xyz(high_end,h+hill+bank),scene.xyz(high,z+hill+bank),"978b78" if b[0]>92. else SOIL)
		if b[0]==99.6:
			scene.quad(scene.xyz(end_r,h),scene.xyz(high_end,h+hill+bank),scene.xyz(high_end,-12.),scene.xyz(end_r,-12.),"908570")
			scene.quad(scene.xyz(high_end,h+hill+bank),scene.xyz(high_end+inward*13.,h+hill+bank+4.),scene.xyz(high_end+inward*13.,-12.),scene.xyz(high_end,-12.),"758052")
		scene.quad(scene.xyz(high,z+hill+bank),scene.xyz(high_end,h+hill+bank),scene.xyz(high_end+inward*13.,h+hill+bank+4.),scene.xyz(high+inward*13.,z+hill+bank+4.),"727d50")
		scene.quad(scene.xyz(l,z-.12),scene.xyz(end_l,h-.12),scene.xyz(end_l-inward*15.,h-11.),scene.xyz(l-inward*15.,z-11.),"767952")
		var level := .14 if b[0]>=77.3 and b[0]<86. else .88
		if b[0]==77.3:
			scene.block(l,Vector2(.043,.043),z,z+.88,WHITE)
		for dh in [level*.5,level]:
			scene.rail(l,end_l,z+dh,h+dh,WHITE)
		var count := ceili(l.distance_to(end_l)/1.74)
		if b[0]>94. and b[0]<100.:
			for dh in [.44,.87]:
				scene.rail(r,end_r,z+dh,h+dh,WHITE)
			scene.block(end_r,Vector2(.042,.042),h,h+.87,WHITE)
		for j in count:
			var f := float(j)/count
			var v := lerpf(z,h,f)
			scene.block(l.lerp(end_l,f),Vector2(.043,.043),v,v+level,WHITE)
			var bush := l.lerp(end_l,f)+outside*(1.57+.44*absf(sin(b[0])))
			if b[0]<94.:
				crossing.shrub(scene,bush,v-.84+.42*sin(a[0]+j))
			crossing.shrub(scene,bush+outside*1.66,v-1.84+.33*cos(b[0]*1.7))
			crossing.shrub(scene,high.lerp(high_end,f)+inward*1.62,v+hill+bank+.24*sin(a[0]))
			if b[0]>72. and b[0]<84.:
				var plant := high.lerp(high_end,f)+inward*.56
				scene.block(plant,Vector2(.037,.037),v+.35,v+1.3,"697438")
				var head := SphereMesh.new()
				head.radial_segments = 7
				head.rings = 3
				scene.mesh(head,"d7b34e",scene.xyz(plant,v+1.31)).scale = Vector3(.16,.2,.18)
		if b[0]<71.:
			tree(scene,end_l+outside*3.35,h-2.14)
		if b[0]>81. and b[0]<86.:
			tree(scene,end_r+inward*2.1,h+.46)
		route.append((end_l+end_r)*.5)
		a = b
	switchback(scene,crossing)
	for v in [[76.32,4.57,2.97],[86.7,7.68,1.52]]:
		var pole := CylinderMesh.new()
		pole.top_radius = .076
		pole.bottom_radius = .12
		pole.height = 7.6
		scene.mesh(pole,"8a9288",scene.xyz(p(v[0],v[1]),v[2]+3.73))
	scene.rail(p(76.32,4.57),p(86.7,7.68),9.85,7.91,"525356")
	skyline(scene)

# N165 H090, H180, H315. 석축 아래 포장 길에서 밭 사이로 분기한다.
func fork(scene,crossing) -> void:
	var start := p(88.1,5.42)
	scene.block(start,Vector2(.043,.043),1.33,2.21,WHITE)
	var stop := p(89.44,5.42)
	var a := start
	var b := p(88.1,6.26)
	var z := 1.33
	var branch: Array[Vector2] = []
	for row in [[89.44,5.42,6.26,1.33],[91.,5.47,6.19,1.31],[93.,5.77,6.52,1.25],
			[95.,6.44,7.26,1.13],[97.,7.48,8.33,1.04],[98.7,9.04,10.13,.91]]:
		var c := p(row[0],row[1])
		var d := p(row[0],row[2])
		var h: float = row[3]
		scene.strip(a,b,d,c,z,h,"68676a")
		scene.wall(b,d,z,h,1.83,"aa9d87")
		scene.quad(scene.xyz(b,z+1.83),scene.xyz(d,h+1.83),scene.xyz(d+inward*9.,h+2.6),scene.xyz(b+inward*9.,z+2.6),SOIL)
		if c!=stop:
			scene.wall(a,c,z,h,.06,"acaa95")
			scene.quad(scene.xyz(a,z),scene.xyz(c,h),scene.xyz(c-inward*3.2,h-2.4),scene.xyz(a-inward*3.2,z-2.4),"738250")
			crossing.shrub(scene,c-inward*1.14,h-.67)
		branch.append((c+d)*.5)
		a = c
		b = d
		z = h
	branch[-1] = branch[-1].lerp(branch[-2],.31)
	route.append_array(branch)
	branch.reverse()
	route.append_array(branch)
	route.append(p(88.77,5.84))
	scene.beam(p(89.85,8.43),p(94.12,8.82),3.,6.2,4.05,"c2b8a2")
	scene.beam(p(89.57,8.43),p(94.39,8.82),6.2,6.38,4.47,"6b706f")
	tree(scene,p(99.,12.),.6)
	tree(scene,p(86.2,8.45),1.18)
	scene.block(p(87.1,6.54),Vector2(.16,.16),1.21,7.66,"897d6b")
	tree(scene,p(101.,9.),-.6)
	# N165 → N175. 두 가장자리의 굽이를 따로 기록한다.
	a = start
	b = stop
	z = 1.33
	for row in [[88.09,4.26,89.34,4.36,.95],[88.18,2.94,89.68,3.46,.49],
			[88.68,1.56,90.27,2.83,.08],[90.08,.76,90.97,2.45,-.35],
			[91.86,.39,92.11,2.11,-.89],[ENTRY[0],ENTRY[1],ENTRY[0],ENTRY[2],ENTRY[3]]]:
		var c := p(row[0],row[1])
		var d := p(row[2],row[3])
		var h: float = row[4]
		scene.strip(a,b,d,c,z,h,"998c78")
		scene.wall(a,c,z,h,.03,SOIL)
		scene.wall(b,d,z,h,.08,SOIL)
		if row[0]>88.5:
			for dh in [.46,.86]:
				scene.rail(a,c,z+dh,h+dh,WHITE)
			scene.block(a,Vector2(.044,.044),z,z+.86,WHITE)
		else:
			crossing.shrub(scene,c-axis*1.1,h-.32)
		var edge := (d-c).normalized()
		scene.quad(scene.xyz(b,z),scene.xyz(d,h),scene.xyz(d+edge*2.,h+.93),scene.xyz(b+edge*2.,z+.93),SOIL)
		scene.quad(scene.xyz(a,z),scene.xyz(c,h),scene.xyz(c-edge*6.,h-6.),scene.xyz(a-edge*6.,z-6.),"657551")
		crossing.shrub(scene,d+edge*1.09,h+.19)
		route.append((c+d)*.5)
		a = c
		b = d
		z = h
	scene.block(p(ENTRY[0],ENTRY[2]),Vector2(.042,.042),ENTRY[3],ENTRY[3]+.87,WHITE)
	scene.block(p(93.68,-.26),Vector2(.14,.14),-1.68,5.51,"497369")
	scene.beam(p(92.3,1.97),p(93.08,1.97),-.43,.18,.05,"b7bcb6")
	for s in [92.38,93.]:
		scene.block(p(s,1.97),Vector2(.04,.04),-1.17,-.42,WHITE)

func tree(scene,spot: Vector2,z: float) -> void:
	scene.block(spot,Vector2(.21,.24),z-2.1,z+4.54,"665341")
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 5
	scene.mesh(ball,"4f6244",scene.xyz(spot,z+4.01)).scale = Vector3(5.31,4.69,5.25)

func skyline(scene) -> void:
	# N183 H000·N175 H270 바깥 굽이의 원경. 오를 수 있는 지면과 구분한다.
	var ridge := [[-174.,11.],[-109.,19.],[-72.,8.],[-49.,12.],[-26.,18.],
		[-4.,13.],[18.,9.],[44.,15.],[128.,4.]]
	for i in range(1,ridge.size()):
		var a: Array = ridge[i-1]
		var b: Array = ridge[i]
		var s := p(202.,a[0])
		var t := p(202.,b[0])
		scene.quad(scene.xyz(s,-40.),scene.xyz(t,-40.),scene.xyz(t,b[1]),scene.xyz(s,a[1]),"899fa2")
	scene.beam(p(140.,-8.),p(140.,45.),-45.,-18.,61.,"89988a")
	scene.beam(p(109.,-120.),p(109.,-16.),-48.,-19.,180.,"87928a")
	for i in range(1,ridge.size()):
		var a: Array = ridge[i-1]
		var b: Array = ridge[i]
		var s := p(87.+a[0],-101.)
		var t := p(87.+b[0],-101.)
		scene.quad(scene.xyz(s,-42.),scene.xyz(t,-42.),scene.xyz(t,b[1]),scene.xyz(s,a[1]),"899fa2")
	for row in [[78.,-24.,-5.,6.],[89.,-27.,-5.1,4.],[97.,-31.,-6.,5.],
			[84.,-36.,-2.,6.],[94.,-45.,-1.5,7.],[103.,-40.,-3.,8.],
			[115.,-17.2,-10.94,4.5],[123.,-13.5,-7.65,5.4],[122.,-18.,-6.12,6.1],[118.,-3.7,-3.46,5.1],[120.,-11.,-7.9,6.7],[125.,-2.,-5.1,7.1],
			[129.,-17.,-8.5,10.2],[141.,-7.,-6.4,8.8],[143.,-21.,-4.1,7.9],
			[156.,-12.,-5.2,14.],[160.,-30.,-2.2,12.]]:
		var point := p(row[0],row[1])
		scene.beam(point-axis*3.,point+axis*3.,-21.,row[2],row[3],"c3b6a4")
		scene.beam(point-axis*3.26,point+axis*3.26,row[2],row[2]+.46,row[3]+.48,"69737a")

# 한 촬영점에서 H000·045·270 난간 윗선의 수평 위치를 비교한다.
func rail_check(scene) -> int:
	var errors := 0
	for heading in [0,45,270]:
		var view := overlook(heading)
		var eye: Vector3 = scene.xyz(view[0],view[2]+scene.EYE)
		var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-view[1]),0.)).inverse()
		var samples: Array = {
			0: [[600,245],[500,269],[400,298],[320,325],[253,351],[200,377]],
			45: [[600,84],[500,79],[400,76],[320,72],[253,70],[200,79]],
			270: [[600,271],[550,268],[500,266],[455,281],[415,296]]
		}[heading]
		var line: Array[Vector2] = []
		for i in (range(10,6,-1) if heading==270 else range(1,7)):
			var row: Array = TURN[i]
			var ray: Vector3 = inv*(scene.xyz(p(row[2],row[3]),row[4]+RAIL_HEIGHT)-eye)
			if ray.z>=0.:
				return 1
			line.append(Vector2(320,320)+Vector2(ray.x,-ray.y)*320./(-ray.z))
		var peak := 0.
		for sample in samples:
			var found := false
			for i in range(1,line.size()):
				var a := line[i-1]
				var b := line[i]
				if a.y<=sample[0] and b.y>=sample[0]:
					var x := lerpf(a.x,b.x,inverse_lerp(a.y,b.y,sample[0]))
					peak = maxf(peak,absf(x-sample[1]))
					found = true
					break
			if not found:
				errors += 1
		print("N174 H%03d rail peak %.1f px" % [heading,peak])
		if peak>15.:
			errors += 1
	return errors

func overlook(heading: int) -> Array:
	return [p(102.,TURN[6][1]),LOOK+heading,TURN[6][4],"N174_%03d" % heading]

func views() -> Array:
	var shots := [[p(88.77,5.84),197.,1.33,"N165_180"],[p(88.77,5.84),294.,1.33,"N165_315"],
		[p(88.77,5.84),109.,1.33,"N165_090"],[p(80.,5.89),288.,2.54,"N183_000"],[p(80.,5.89),118.,2.54,"N183_180"],
		[p(ENTRY[0],1.07),284.,ENTRY[3],"N175_270"]]
	for heading in [0,45,90,270,315]:
		shots.append(overlook(heading))
	shots.append([p(100.55,.06),187.,-4.19,"hill_elbow"])
	shots.append([p(109.3,-6.455),324.,-7.31,"hill_end"])
	return shots
